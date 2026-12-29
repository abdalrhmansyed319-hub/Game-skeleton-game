#!/usr/bin/env python3
"""Checkpointed Fish Audio batch generation for the game's English dialogue.

The script reads godot/docs/audio/audio_manifest.json and the voice IDs in
fish_audio_voices.json. It never prints the API key. MP3 is used because the
official SDK supports mp3, wav, pcm and opus, but not OGG directly.

Examples:
    python3 godot/tools/fish_audio_batch.py --dry-run --limit 5
    python3 godot/tools/fish_audio_batch.py --check
    python3 godot/tools/fish_audio_batch.py --verify-api
    python3 godot/tools/fish_audio_batch.py --limit 1
    python3 godot/tools/fish_audio_batch.py --resume --limit 5
    python3 godot/tools/fish_audio_batch.py --all

The state file is updated before and after every request. A failure stops the
batch. In particular, an uncertain network failure is never retried implicitly:
the API may already have billed or generated the clip.
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import sys
import tempfile
from typing import Optional

try:
    from fish_audio_tts import load_api_key_from_env_file
except ImportError:  # Support importing as godot.tools.fish_audio_batch.
    from .fish_audio_tts import load_api_key_from_env_file


REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_MANIFEST = REPO_ROOT / "godot/docs/audio/audio_manifest.json"
DEFAULT_VOICE_MAP = REPO_ROOT / "godot/tools/fish_audio_voices.json"
DEFAULT_OUTPUT_DIR = REPO_ROOT / "godot/assets/audio/voice"
DEFAULT_STATE_FILE = REPO_ROOT / "godot/docs/audio/.fish_audio_state.json"
DEFAULT_ENV_FILE = REPO_ROOT / ".env"
ENV_NAME = "FISH_API_KEY"
STATE_VERSION = 1


def read_json(path: Path):
    with path.open(encoding="utf-8") as handle:
        return json.load(handle)


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat()


def empty_state() -> dict:
    return {
        "version": STATE_VERSION,
        "completed": [],
        "failed": {},
        "in_progress": None,
        "last_success": None,
        "last_attempt": None,
        "last_error": None,
        "updated_at": utc_now(),
    }


def load_state(path: Path) -> dict:
    if not path.is_file():
        return empty_state()
    state = read_json(path)
    if state.get("version") != STATE_VERSION:
        raise ValueError(f"Unsupported checkpoint version in {path}")
    for key, default in empty_state().items():
        state.setdefault(key, default)
    if not isinstance(state["completed"], list) or not isinstance(state["failed"], dict):
        raise ValueError(f"Invalid checkpoint structure in {path}")
    return state


def save_state(path: Path, state: dict) -> None:
    state["updated_at"] = utc_now()
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=path.name + ".", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(state, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def load_configuration(manifest_path: Path, voice_map_path: Path):
    manifest = read_json(manifest_path)
    voice_map = read_json(voice_map_path)
    clips = manifest.get("voice_clips")
    profiles = voice_map.get("profiles", {})
    aliases = voice_map.get("aliases", {})
    if not isinstance(clips, list) or not isinstance(profiles, dict):
        raise ValueError("Invalid manifest or voice map")
    if manifest.get("language") != "en":
        raise ValueError("The dialogue manifest must be English (language=en)")

    resolved = {}
    for profile in profiles:
        reference_id = profiles[profile].get("reference_id", "")
        if not isinstance(reference_id, str) or len(reference_id) != 32:
            raise ValueError(f"Invalid reference_id for profile {profile}")
        if any(c not in "0123456789abcdef" for c in reference_id.lower()):
            raise ValueError(f"Invalid reference_id for profile {profile}")
        resolved[profile] = reference_id

    needed = set()
    seen_ids = set()
    for clip in clips:
        profile = aliases.get(clip.get("voice_profile"), clip.get("voice_profile"))
        needed.add(profile)
        if profile not in resolved:
            raise ValueError(f"No voice ID mapped for profile {profile!r}")
        clip_id = clip.get("id")
        if not clip_id or not clip.get("text"):
            raise ValueError("Every voice clip needs an id and text")
        if clip_id in seen_ids:
            raise ValueError(f"Duplicate clip ID: {clip_id}")
        seen_ids.add(clip_id)
        if (
            clip_id in {".", ".."}
            or Path(clip_id).name != clip_id
            or "/" in clip_id
            or "\\" in clip_id
        ):
            raise ValueError(f"Unsafe clip ID: {clip_id!r}")
    return clips, resolved, needed


def output_path(output_dir: Path, clip: dict) -> Path:
    # The SDK returns MP3 bytes; do not claim an OGG file was generated.
    return output_dir / f"{clip['id']}.mp3"


def has_audio(path: Path) -> bool:
    return path.is_file() and path.stat().st_size > 0


def select_clips(
    clips: list[dict],
    state: dict,
    output_dir: Path,
    *,
    profile: Optional[str],
    chapter: Optional[str],
) -> list[dict]:
    """Return uncompleted clips in manifest order, including blocked clips.

    Failed clips are deliberately not skipped. The caller must inspect the
    checkpoint before deciding whether an explicit resume is safe.
    """
    completed = set(state.get("completed", []))
    selected = []
    for clip in clips:
        clip_profile = clip.get("voice_profile")
        if profile and clip_profile != profile:
            continue
        if chapter and clip.get("chapter") != chapter:
            continue
        clip_id = clip["id"]
        if clip_id in completed or has_audio(output_path(output_dir, clip)):
            continue
        selected.append(clip)
    return selected


def error_details(error: BaseException) -> dict:
    """Return safe metadata, without exception text or request bodies.

    A 402 is explicitly retryable after credit is restored. A missing HTTP
    status, a timeout, or a 5xx response is uncertain because the request may
    have reached Fish Audio. Those failures require manual inspection.
    """
    status = getattr(error, "status", None)
    code = getattr(error, "error_code", None) or getattr(error, "reason", None)
    retryable = status == 402 or code in {
        "insufficient_credit",
        "credit_depleted",
        "no_credit",
    }
    uncertain = status is None or status >= 500 or status in {408, 429}
    if retryable:
        uncertain = False
    return {
        "type": type(error).__name__,
        "status": status,
        "code": code,
        "retryable": retryable,
        "uncertain": uncertain,
    }


def checkpoint_blocker(clip: dict, state: dict) -> Optional[dict]:
    clip_id = clip["id"]
    if state.get("in_progress") == clip_id:
        return {
            "type": "UncertainCheckpoint",
            "status": None,
            "code": "request_interrupted",
            "retryable": False,
            "uncertain": True,
        }
    return state.get("failed", {}).get(clip_id)


def reconcile_existing_audio(
    clips: list[dict], state: dict, output_dir: Path, state_file: Path
) -> None:
    """Recover a completed atomic write if the process stopped before state save."""
    changed = False
    for clip in clips:
        clip_id = clip["id"]
        if clip_id in state["completed"] or not has_audio(output_path(output_dir, clip)):
            continue
        state["completed"].append(clip_id)
        state["failed"].pop(clip_id, None)
        if state.get("in_progress") == clip_id:
            state["in_progress"] = None
        state["last_success"] = clip_id
        state["last_error"] = None
        changed = True
    if changed:
        save_state(state_file, state)


def write_audio_atomically(path: Path, audio: bytes) -> None:
    if not isinstance(audio, bytes) or not audio:
        raise ValueError("Fish Audio returned empty audio")
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=path.name + ".", dir=str(path.parent))
    try:
        with os.fdopen(fd, "wb") as handle:
            handle.write(audio)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def field(value, name, default=None):
    if isinstance(value, dict):
        return value.get(name, default)
    return getattr(value, name, default)


def verify_api(client, voices: dict, needed: set) -> int:
    """Verify the key, selected voice IDs, English support, and credit; no TTS."""
    for profile in sorted(needed):
        reference_id = voices[profile]
        voice = client.voices.get(reference_id)
        voice_type = field(voice, "type")
        voice_state = field(voice, "state")
        languages = field(voice, "languages", []) or []
        if voice_type != "tts":
            raise ValueError(f"Voice profile {profile} is not a TTS voice")
        if voice_state != "trained":
            raise ValueError(f"Voice profile {profile} is not trained (state={voice_state})")
        if languages and not any(str(language).lower().split("-")[0] == "en" for language in languages):
            raise ValueError(f"Voice profile {profile} does not list English support")
        title = field(voice, "title", "")
        print(
            f"  {profile}: {title or 'voice'} | type={voice_type} | "
            f"state={voice_state} | languages={', '.join(languages) or 'unspecified'}"
        )

    credits = client.account.get_credits()
    credit = field(credits, "credit")
    free_credit = field(credits, "has_free_credit", False)
    print(f"Fish Audio API key accepted; credit balance: {credit}; free credit: {free_credit}")
    if credit is not None and float(credit) <= 0 and not free_credit:
        print("No usable credit is available; no TTS request was made.", file=sys.stderr)
        return 1
    print("Fish Audio verification passed; no dialogue audio was generated.")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST)
    parser.add_argument("--voice-map", type=Path, default=DEFAULT_VOICE_MAP)
    parser.add_argument("--output-dir", type=Path, default=DEFAULT_OUTPUT_DIR)
    parser.add_argument("--state-file", type=Path, default=DEFAULT_STATE_FILE)
    parser.add_argument("--env-file", type=Path, default=DEFAULT_ENV_FILE)
    parser.add_argument("--profile", help="Only generate one manifest voice_profile.")
    parser.add_argument("--chapter", help="Only generate one manifest chapter.")
    parser.add_argument("--limit", type=int, help="Maximum new API calls; default: 1.")
    parser.add_argument("--all", action="store_true", help="Generate all pending clips (no limit).")
    parser.add_argument(
        "--resume",
        action="store_true",
        help="Retry a saved 402 after credit is restored; uncertain failures still require review.",
    )
    parser.add_argument("--model", help="Optional Fish Audio model; omit for the SDK default.")
    parser.add_argument("--dry-run", action="store_true", help="List pending clips without a key or network request.")
    parser.add_argument("--check", action="store_true", help="Validate key, SDK and mapping without network requests.")
    parser.add_argument(
        "--verify-api",
        action="store_true",
        help="Verify the key, credit and all selected voice IDs without generating TTS.",
    )
    return parser


def main(argv: Optional[list[str]] = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    limit = args.limit if args.limit is not None else 1
    if args.all and args.limit is not None:
        parser.error("--all cannot be combined with --limit")
    if limit < 1:
        parser.error("--limit must be at least 1")

    try:
        clips, voices, needed = load_configuration(args.manifest, args.voice_map)
        state = load_state(args.state_file)
    except (OSError, ValueError, json.JSONDecodeError) as error:
        parser.error(str(error))

    profile = args.profile
    if profile:
        aliases = read_json(args.voice_map).get("aliases", {})
        profile = next((p for p in needed if p == profile or aliases.get(p) == profile), profile)
        if profile not in needed:
            parser.error(f"Profile {profile!r} is not used by the manifest")

    pending = select_clips(
        clips,
        state,
        args.output_dir,
        profile=profile,
        chapter=args.chapter,
    )
    if not args.all:
        pending = pending[:limit]

    if args.dry_run:
        print(f"Dry run: {len(pending)} clip(s) would be requested; no API key or network used.")
        for clip in pending:
            print(f"  {clip['id']}  [{clip['voice_profile']}]")
        print(f"Checkpoint: {args.state_file}")
        return 0

    load_api_key_from_env_file(args.env_file)
    api_key = os.environ.get(ENV_NAME, "").strip()
    if not api_key:
        parser.error(f"{ENV_NAME} is not set; use .env or export it locally.")

    try:
        from fishaudio import FishAudio
    except ImportError:
        parser.error("Install the official SDK first: python3 -m pip install fish-audio-sdk")

    if args.check:
        print(f"Configuration OK: {len(clips)} clips, {len(needed)} voice profiles; key hidden.")
        return 0

    try:
        client = FishAudio(api_key=api_key)
    except Exception as error:
        details = error_details(error)
        message = (
            f"Fish Audio client initialization failed: {details['type']}"
            + (f" (HTTP {details['status']})" if details.get("status") else "")
            + (f" [{details['code']}]" if details.get("code") else "")
        )
        print(message)
        print(f"::error::{message}")
        return 1

    try:
        if args.verify_api:
            try:
                return verify_api(client, voices, needed)
            except Exception as error:
                details = error_details(error)
                message = (
                    f"Fish Audio verification failed: {details['type']}"
                    + (f" (HTTP {details['status']})" if details.get("status") else "")
                    + (f" [{details['code']}]" if details.get("code") else "")
                )
                print(message)
                # GitHub annotations provide a safe, retrievable diagnostic without logs.
                print(f"::error::{message}")
                return 1

        reconcile_existing_audio(clips, state, args.output_dir, args.state_file)
        pending = select_clips(
            clips,
            state,
            args.output_dir,
            profile=profile,
            chapter=args.chapter,
        )
        if not args.all:
            pending = pending[:limit]

        args.output_dir.mkdir(parents=True, exist_ok=True)
        print(
            f"Checkpoint: {len(state.get('completed', []))} completed; "
            f"last success={state.get('last_success')}; last attempt={state.get('last_attempt')}"
        )

        attempted = 0
        for clip in pending:
            clip_id = clip["id"]
            clip_profile = clip["voice_profile"]
            reference_id = voices[clip_profile]
            destination = output_path(args.output_dir, clip)
            if has_audio(destination):
                if clip_id not in state["completed"]:
                    state["completed"].append(clip_id)
                    state["failed"].pop(clip_id, None)
                    state["last_success"] = clip_id
                    save_state(args.state_file, state)
                continue

            blocker = checkpoint_blocker(clip, state)
            if blocker:
                can_resume = args.resume and blocker.get("retryable") and not blocker.get("uncertain")
                if not can_resume:
                    reason = "uncertain; manual review required" if blocker.get("uncertain") else "not retryable"
                    print(
                        f"Stopped at checkpoint {clip_id}: {blocker.get('type')} "
                        f"({reason}). No further request was made. Checkpoint: {args.state_file}",
                        file=sys.stderr,
                    )
                    return 1
                print(f"Resuming saved credit failure at {clip_id}; credit must have been restored.")

            attempted += 1
            state["in_progress"] = clip_id
            state["last_attempt"] = clip_id
            state["last_error"] = None
            save_state(args.state_file, state)
            print(f"[{attempted}/{len(pending)}] {clip_id} [{clip_profile}]")
            try:
                kwargs = {
                    "text": clip["text"],
                    "reference_id": reference_id,
                    "language": "en",
                    "format": "mp3",
                }
                if args.model:
                    kwargs["model"] = args.model
                audio = client.tts.convert(**kwargs)
                write_audio_atomically(destination, audio)
            except Exception as error:  # Stop before another paid request.
                details = error_details(error)
                state["failed"][clip_id] = details
                state["last_attempt"] = clip_id
                state["last_error"] = {"clip_id": clip_id, **details}
                state["in_progress"] = clip_id if details.get("uncertain") else None
                save_state(args.state_file, state)
                print(
                    f"Stopped at {clip_id}: {details['type']}"
                    + (f" (HTTP {details['status']})" if details.get("status") else "")
                    + ("; uncertain outcome, do not retry automatically" if details.get("uncertain") else "")
                    + f". Checkpoint saved to {args.state_file}",
                    file=sys.stderr,
                )
                return 1

            if clip_id not in state["completed"]:
                state["completed"].append(clip_id)
            state["failed"].pop(clip_id, None)
            state["in_progress"] = None
            state["last_success"] = clip_id
            state["last_error"] = None
            save_state(args.state_file, state)
            print(f"  Saved {destination}")
    finally:
        close = getattr(client, "close", None)
        if close:
            close()

    print(f"Batch finished: {len(state.get('completed', []))} completed; checkpoint={args.state_file}")
    return 0


if __name__ == "__main__":
    try:
        exit_code = main()
    except SystemExit as error:
        if error.code not in (0, 1, None):
            print(f"Fish Audio command failed with exit status {error.code}")
        raise
    except Exception as error:
        details = error_details(error)
        print(
            "Fish Audio command failed: "
            + details["type"]
            + (f" (HTTP {details['status']})" if details.get("status") else "")
            + (f" [{details['code']}]" if details.get("code") else "")
        )
        exit_code = 1
    sys.exit(exit_code)
