#!/usr/bin/env python3
"""Generate speech locally with the official Fish Audio Python SDK.

The API key is read from FISH_API_KEY in the environment or a local .env file.
It is never printed or written to the output. No network request is made by --check.

Setup:
    python3 -m pip install fish-audio-sdk
    cp .env.example .env
    # Edit .env locally with your own key; do not commit it.
    python3 godot/tools/fish_audio_tts.py --check
    python3 godot/tools/fish_audio_tts.py "Hello, world!" --output output.mp3
"""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import sys
from typing import Optional


ENV_NAME = "FISH_API_KEY"
REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_ENV_FILE = REPO_ROOT / ".env"


def load_api_key_from_env_file(path: Path) -> None:
    """Load only FISH_API_KEY from a simple local KEY=VALUE file.

    Existing environment values take precedence. The key is never logged.
    """
    if not path.is_file():
        return
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[len("export ") :].lstrip()
        name, separator, value = line.partition("=")
        if not separator or name.strip() != ENV_NAME:
            continue
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "'\"":
            value = value[1:-1]
        os.environ.setdefault(ENV_NAME, value)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Generate speech with Fish Audio using a local environment key."
    )
    parser.add_argument("text", nargs="?", help="Text to synthesize.")
    parser.add_argument(
        "-o",
        "--output",
        default="fish_audio_output.mp3",
        help="Output audio path (default: fish_audio_output.mp3).",
    )
    parser.add_argument(
        "--model",
        help="Optional Fish Audio model name; omit to use the SDK default.",
    )
    parser.add_argument(
        "--env-file",
        type=Path,
        default=DEFAULT_ENV_FILE,
        help=f"Local env file to read (default: {DEFAULT_ENV_FILE}).",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Check configuration without making a network request or printing the key.",
    )
    return parser


def main(argv: Optional[list[str]] = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    load_api_key_from_env_file(args.env_file)
    api_key = os.environ.get(ENV_NAME, "").strip()

    if not api_key:
        parser.error(
            f"{ENV_NAME} is not set. Copy .env.example to .env locally or export {ENV_NAME}."
        )

    if args.check:
        print(f"{ENV_NAME} is configured; the key was not displayed.")
        return 0

    if not args.text:
        parser.error("Provide text to synthesize, or use --check.")

    try:
        from fishaudio import FishAudio
        from fishaudio.utils import save
    except ImportError:
        parser.error("Install the official SDK first: python3 -m pip install fish-audio-sdk")

    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    client = FishAudio(api_key=api_key)
    convert_kwargs = {"text": args.text}
    if args.model:
        convert_kwargs["model"] = args.model
    audio = client.tts.convert(**convert_kwargs)
    save(audio, str(output))
    print(f"Saved speech to {output}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
