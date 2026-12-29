# Last Shift Below — First-Time Player Experience Audit

Date: 2026-12-28  
Build audited: `ac45f71` (current source, read-only audit — no gameplay code was changed for this report)  
Method: source inspection of the opening flow, objectives, prompts, spawns, interlocks, and pacing systems. No human playtest has been run for this build.

Evidence labels used throughout:

- **[Verified in source]** — directly observable in the code/data.
- **[Strong design hypothesis]** — a reasoned prediction from the structure, not yet observed in a player.
- **[Requires human playtesting]** — cannot be settled without watching/listening to first-time players.

Duration basis: `docs/GAMEPLAY_DESIGN.md` gives unmeasured first-playthrough guesses per section (Prologue 5–10, Ch1 20–30, Overflow 5–10, Ch2 25–40, Cistern ~10, Ch3 25–35, Lantern Street 10–15, Ch4 30–45, Press Line 5–10, Ch5 35–55, Relay Gallery ~10, Ch6 15–20 minutes; total ≈195–275 min). Those guesses predate the 1.0.0 Press Line/Relay changes but no sections were added or removed since, so they are used as **estimates only**, never as measured durations.

---

## 1. First-Time Player Experience Report

### The first 15 minutes, beat by beat

**0:00–0:01 — Title cards, then a directed prologue scene [Verified in source].**
A new game plays four story cards (rain, festival slogan, "NOTHING TROUBLES US FOR LONG", "someone has to keep it all flowing"), then an in-engine depot scene: Morrow's missing finger is in his lunchbox, Dot checks him in by radio, and the scene ends on the text "Locker 7 first." Both sequences are skippable (continue/skip hints are drawn with the player's actual key labels), and neither blocks story state if skipped. The tone promise — dry humour inside municipal decay — is established before the player touches a control.

**~0:01–0:05 — Prologue depot: equip, read, test lamp [Verified in source].**
The work order is exemplary first-time guidance: it names the exact next action and shows the movement keys ("Walk to your locker … [W/A/S/D to move]") with a marker on the locker. Taking the gear teaches the lamp key and, in the same breath, guard/dodge ("Hold [aim] to guard with the wrench, [dodge] to dodge. Running is usually better."). Reading the order is a two-step choice panel, then the lamp is tested by walking into the dark storage room with it on, which fires a scripted acknowledgement. Optional dressing (portrait, collectibles, a depot-light job, tape) rewards the already-curious without gating progress.

- Objective clarity: **excellent** — one action at a time, marker + text always agree.
- Teaching: movement, interact, lamp, guard/dodge are all introduced diegetically before they are needed. Camera look is the only input never spelled out in the opening text (it is discoverable: mouse/pad look starts captured after the intro, and the director hint line shows next/skip/pause keys during scenes). **[Strong design hypothesis]** — a small minority of true first-timers may try to walk with the mouse or not realise the view is free; this is exactly what a 3-person hallway test would catch.

**~0:05–0:10 — Hatch, descent, Pump 3, the hand [Verified in source].**
The hatch is a held interaction gated on lamp-test + order-read, so the tutorial cannot be skipped accidentally. Dot launches the shift premise ("report anything unusual" — "The water is bright turquoise"). In Ch1 the player inspects Pump 3, and only then learns the detachable hand via dialogue ("DETACHABLE HAND unlocked. Use the marked port. Crawl past the fan and pull the latch."). This is the game's signature verb introduced as a *problem's* solution, not a menu unlock — the strongest teaching beat in the opening. The fan is the first timing hazard (hand caught = recalled, cheap retry).

**~0:10–0:15 — Red shoe, lights-out, valves [Verified in source].**
Looking inside the panel produces the first real horror image: a child's red shoe, an echo of a child laughing and being called for, then — after Pip's rescue trigger — the lights die one by one in x-order, a tall silhouette rises under the water, and the Undertone speaks ("You left me here"). Morrow must clear three valves (the objective literally states the solution: close A, open B, open C, with gauge text updating after every toggle), free Pip behind the grate with the hand, return to Pump 3 in the dark, and restart it.

### Answers to the audit questions

- **Does the player understand the objective?** Yes, almost continuously. Every section has a work order with a marker, and stage flags re-point it immediately. **[Verified in source]** The densest moment is Ch1's valve gauge text, which compresses three relationships into one toast line; still, the objective states the required configuration outright.
- **Does the game teach naturally?** Mostly yes: verbs arrive attached to problems (hand/port→latch, hose→sludge, tuner→speakers, sealant→crack). The two exceptions are guard/dodge, taught verbally in the prologue but first *needed* against the Ch2 ragpicker a long time later, and crouch/lamp-off stealth, which is explained in the journal help and the Ch2 ragpicker briefing rather than practised. **[Strong design hypothesis]** combat recall will be the shakiest first-time skill.
- **Is the opening interesting?** For a story-first player, yes: the finger-in-lunchbox gag, Dot's voice, and the hand reveal land within minutes. For an action-first player, the first 15 minutes contain no enemy, no chase, and one timed hand hazard. **[Strong design hypothesis]** under-stimulation risk is real but bounded — the curiosity hooks (what is the hand? who is calling Elly? why is the water turquoise?) are unusually strong for a safe opening.
- **Meaningful things to do?** Interact, read, hold, detach the hand, solve gauges, rescue Pip. Agency is puzzle-shaped rather than combat-shaped.
- **First threat timing:** the first *dread* beat (lights-out) arrives ~10–20 min in (estimate); the first *hostile creature* is the Ch2 ragpicker, triggered only after the hose is taken. Between them sits the Overflow's rising-water race, so pressure escalates even before a creature does. **[Verified in source]** for sequence; **[Requires human playtesting]** for whether the wait feels like dread-building or like absence.
- **Overwhelmed or under-stimulated?** Under-stimulated in threat, well-paced in information. The player is asked to learn movement, interaction, lamp, hand, and gauges — but one verb at a time, each immediately used. **[Strong design hypothesis]**

---

## 2. Chapter-by-Chapter Enjoyment Analysis

### Prologue — Surface depot (est. 5–10 min)
- **Objective:** collect gear, read order, test lamp, open hatch. **Activities:** walk, interact, hold-to-crank. **Decisions:** almost none (deliberate). **Combat/stealth:** none; guard/dodge are *described* here. **Exploration:** portrait, banner, three collectibles, one job, tape. **Repetitive:** none. **Frustrating:** nothing identified; the lamp-test trigger requires lamp *on* in storage, which the objective states. **Memorable:** the lunchbox finger; turquoise-water joke. **Emotion:** curiosity + dry comedy; zero danger. Verdict: a clean, low-risk onboarding whose only weakness is that combat is taught verbally long before use. **[Strong design hypothesis]**

### Chapter 1 — Routine Blockage (est. 20–30 min) + Overflow chase (est. 5–10)
- **Objective:** restart Pump 3, clear the junction, contain flooding. **Activities:** inspect, hand-latch past a fan, 3-valve logic, hand-grate, rescue Pip, restart in darkness; then a timed vertical climb. **Decisions:** valve order (signposted), whether to read gauges, hand timing at the fan, Overflow bleed-valve time-vs-climb trade. **Combat/stealth:** none against creatures; the lights-out silhouette is a non-interactive horror image. **Exploration:** junction leak job, three collectibles, station by the ladder. **Repetitive:** return-to-Pump-3 leg is the one backtrack; it is short and now occurs in darkness, which recontextualises it. **Frustrating:** gauge toast compresses three facts into one line; hand-fan timing is taught only by the word "crawl". **Memorable:** red shoe; lights dying one by one; "You left me here"; pump restart surge + floodgate burst. **Emotion:** curiosity → dread → competence → panic (Overflow). The best-paced early chapter; its risk is threat-absence for combat-seeking players. **[Strong design hypothesis]**

### Chapter 2 — Water Has a Way (est. 25–40) + Float Works wing
- **Objective:** prime three turbines through one channel, ride the lift. **Activities:** hose connection/spraying, coupling fetch, breaker, channel selector ×3, crate-and-current wing puzzle. **Decisions:** route past the ragpicker (fight/stagger-disperse, guard/parry, dodge, locker, steam purge, hose push, or avoid), crate order in Float Works, secret tin. **Combat/stealth:** first real creature, with a full briefing (sight/light/noise, locker, purge) delivered *before* the trigger spawns it behind glass. **Exploration:** ledger, recipe/whistle/glove, turbine-intake job. **Repetitive:** the clear→prime→reselect loop ×3 involves real backtracking between selector and turbines, mitigated by constant objective markers and the Float Works interlude. **Frustrating:** hose connection range/teach is one toast; the ragpicker's watched-locker memory can feel unfair if the player hides in view before understanding it (the game does caption it). **Memorable:** coats standing up; can clattering in the dark hall. **Emotion:** relief → first fear → mastery. The loop's third repetition is the boredom candidate. **[Strong design hypothesis]**

### The Great Cistern (est. ~10)
- **Objective:** cross to the Old City Drains. **Activities:** water-height changes, pontoons/causeway, optional memorial. **Decisions:** descend to the memorial or move on. **Combat/stealth:** none. **Repetitive:** pure traversal. **Frustrating:** none identified; checkpoint trigger mid-crossing keeps retries cheap. **Memorable:** reading Morrow's own name on the drowned memorial. **Emotion:** wonder/sadness — a deliberate breath after Ch2. Risk: for a player mid-flow-chasing pace, ten creature-free minutes can read as a lull rather than relief. **[Requires human playtesting]**

### Chapter 3 — The City We Forgot (est. 25–35) + relay-store vault
- **Objective:** reach the tram tunnel to the Quiet Plant. **Activities:** tuner pickup, three-speaker discrimination (steady/pulsing/silent vs. imitated voices), knuckler reveal behind the wrong door, lurker nest, Listener crossing (walk the edge / run the fan / throw a can). **Decisions:** which door to trust, crossing method, can conservation. **Combat/stealth:** densest teaching chapter — knuckler (lamp/snatch), lurker (watched/unwatched), Listener (sound-only) all debut. **Exploration:** photograph, tram-signal job, cans/tape. **Repetitive:** none; every beat changes verb. **Frustrating:** the tuner must be *selected* to read bands — a first-timer standing at a speaker with the wrench sees nothing; the HUD band readout is the mitigation. Wrong-door knucklers are a fair, brief punishment. **Memorable:** "It's learned how I say 'love'."; the photograph. **Emotion:** paranoia → startle → dread. Strongest stealth chapter. **[Strong design hypothesis]**

### Lantern Street (est. 10–15)
- **Objective:** three fuses, then the tram. **Activities:** silent movement in standing water, bell-cord brands (60 m → 26 m → 10 m), can pickups. **Decisions:** ring a bell and wait vs. pass close; dry route vs. wading; order of alleys. **Combat/stealth:** one Listener, fully telegraphed by the objective ("It cannot see. It can hear."). **Exploration:** three alleys, any order. **Repetitive:** three similar fuse fetches, differentiated by geography and bell geometry. **Frustrating:** bell learning is captioned on ring 2/3, but a first-timer may conclude bells are just weak; the nearest-fuse marker (added in the quality pass) removes wayfinding pain. **Memorable:** pulling a shop bell to drag it across the street. **Emotion:** sustained, quiet tension. Well-shaped; the risk is tedium for players who never experiment with bells. **[Strong design hypothesis]**

### Chapter 4 — The Quiet Plant (est. 30–45) + Lamp Ward wing
- **Objective:** open the Separator chamber: orientation → duct key → breach kit → seal white flow → kill red power → close blue coolant. **Activities:** hand-fetch, sealant debut, ordered pipe procedure (wall diagram teaches the order; wrong order bursts harmlessly with a noise penalty), Vale meeting; Lamp Ward light-routing wing. **Decisions:** mostly execution order is forced by interlocks, but *how* to cross the Listener-floored plant (pace, water-channel seal disperse, can) is free. **Combat/stealth:** one Listener patrolling the whole chapter. **Exploration:** intercom job, form/photo/mug, ward ledger. **Repetitive:** the longest fixed task chain in the game; mid-chapter it can feel like a checklist if the player is rushing past story. **Frustrating:** the Listener spawns after a long orientation dialogue — well warned, but a player who sprinted may gain a tail immediately; wrong-order pipe attempts make noise (20 m) which can pull the Listener. **Memorable:** orientation confession; "You stopped it reaching the city. You didn't come out."; Vale behind glass. **Emotion:** dread + grief; the saddest chapter. Repetition risk is the main enjoyment threat. **[Strong design hypothesis]**

### Press Line (est. 5–10)
- **Objective:** cross the line and the rotten span. **Activities:** press timing (incl. double-stamping last press), optional die-block jam, belt reversal, bright-rivet plate reading. **Decisions:** when to commit; spend time fetching/jamming the die vs. pure timing. **Combat/stealth:** environmental only. **Repetitive:** four presses, but rhythm changes on the last. **Frustrating:** crush = damage + teleport with only the lamp/stamp cues; mitigated by signage and the second-crush hint. Plates creak with difficulty-scaled warning before collapse — fair. **Memorable:** span giving way behind you. **Emotion:** rhythmic anxiety → relief. Compact and effective now; the 0.7.0 design doc's "one idea" complaint is outdated. **[Verified in source]** for mechanics; enjoyability **[Requires human playtesting]**.

### Chapter 5 — The Thing Beneath the City (est. 35–55) + Echo Archive wing
- **Objective:** recover 3 tags, reconstruct the timeline, complete 3 tasks, reach the console. **Activities:** fetch/deduce, hand ladder, sealant routing, optional quiet pool; Echo Archive record-and-replay choreography. **Decisions:** tag order (clue-giving wrong-answer toast), task routing under a four-creature mixed floor, echo timing/placement. **Combat/stealth:** knucklers (pair + rally), Listener, ragpicker — everything recombined. **Exploration:** pool memories, reservoir-lamp job, three collectibles. **Repetitive:** tag fetch ×3 is the plainest beat; the Echo wing (mandatory to exit) is the novelty peak but can feel like a detour imposed *after* the main tasks if the player beelines the exit. **Frustrating:** echo choreography is the hardest teach in the game (hold/timing/two-echo escalation with a recall lever safety net); timeline panel failure is gentle. **Memorable:** "Waiting with your past self to open the door" (design doc); the purge starting on timeline completion. **Emotion:** grief → cooperation → escalation. Longest chapter; its length is carried by the wing's novelty. **[Strong design hypothesis]**

### Relay Gallery (est. ~10)
- **Objective:** throw three relays with the hand. **Activities:** body/hand split planning, strip timing, scraper stall, power-routing switch, insulated parking pad. **Decisions:** when to park the hand vs. commit; stall now vs. later; route A/B. **Combat/stealth:** none — hazard timing. **Repetitive:** three relays share a loop, differentiated by position and the scraper's arc. **Frustrating:** zap = hand recall (no health loss) with toast; the flicker/pad solution is named after the second zap. Cheap failure keeps it fair. **Memorable:** stalling the scraper just in time. **Emotion:** precarious puzzle tension. Note: it follows the Echo Archive's "be in two places" idea back-to-back — the 0.7.0 doc already flagged this adjacency. **[Verified in source]** for adjacency; enjoyment impact **[Requires human playtesting]**.

### Bell Chamber — the Choir (boss)
- **Objective:** wind the winch (W+E sluices), bait it onto the ring, trap, break out, re-wind (N), bait again, strike the bell. **Activities:** sluice holds under pursuit, flood management, cord lures with decay (dais chain exempt), winch release timing. **Decisions:** bait vs. hide, which cord, when to flood, when to re-wind under pressure. **Combat/stealth:** single boss, hearing-based, phases escalate structurally. **Repetitive:** the bait→trap loop repeats twice by design with a re-wind interruption; risk of "I did this already" if phase 1 drags. **Frustrating:** cord decay may read as cords "not working" unless captioned learning is noticed; objectives re-state the current phase precisely, which prevents true stuck states. **Memorable:** the drowned bell; "Be the bait." **Emotion:** peak tension → triumph → quiet. **Requires human playtesting** for phase length tolerance.

### Chapter 6 — What We Keep (est. 15–20)
- **Objective:** free Vale (brace→lift→pull), stabilise the reservoir in any order, decide. **Activities:** three held interactions, pressure-valve timing between jets, sealant cracks, a waveform-matching relay panel, jet-sweep avoidance, final choice (return/preserve/purge + "Not yet"). **Decisions:** task order, and the ending itself — the only truly player-authored beat. **Combat/stealth:** none; sweep hazard instead. **Repetitive:** three stabilisers reuse taught verbs intentionally. **Frustrating:** the relay panel is the game's only abstract menu puzzle, arriving at the climax; it is fully labelled (shape/speed/height written out) and failure is a toast, but it is the likeliest "boring at the finale" candidate. **Memorable:** "I don't leave people under beams."; the choice. **Emotion:** relief → resolve → grief/choice. Ending variety (3 endings + epilogue cards referencing jobs found) rewards completionists. **[Strong design hypothesis]**

Mandatory side wings (all chapters except Ch6) gate the exit via `Main.next_level` with an explicit marked objective when blocked. **[Verified in source]** First-timer implication: a player who beelines exits will meet each wing as a *surprise gate*; the game names it clearly, but surprise-gate friction is a real (if brief) frustration candidate. **[Requires human playtesting]**

---

## 3. The 10-Minute Rule (estimated segments)

Boundaries below use the *midpoints* of the design-doc section guesses (total ≈242 min; true range 195–275). They are planning estimates, not measurements. "Decision" = a new or changed choice the segment asks of the player.

| Seg (est.) | Content | What makes it interesting | New decision | Repetition verdict |
|---|---|---|---|---|
| 0–10 | Cards + prologue + descent + Pump 3 inspect | Character comedy; hand reveal | None → interact/read priority | Fresh; threat-free |
| 10–20 | Hand latch, red shoe, lights-out, valves begin | Dread arrives; gauges | Hand timing; valve reasoning | Fresh |
| 20–30 | Valves, Pip, dark return, restart, Overflow starts | Puppy rescue + surge | Commit in darkness; climb vs. valves | Fresh |
| 30–40 | Overflow finish; Ch2 hose, Turbine 1, selector | Race → repair competence | Hose use; where to stand in current | Fresh |
| 40–50 | Turbine 2 prime; Float Works wing begins | Crate physics novelty | Crate-as-stopper reasoning | Loop 2/3 — wing breaks it |
| 50–60 | Turbine 3; ragpicker wake; lift ride; Cistern entry | First creature dread; relief ride | Fight/hide/purge/avoid | Loop 3/3 is the boredom edge |
| 60–70 | Cistern crossing/memorial; Ch3 office + tuner | Wonder pause; sound-reading debut | Trust pattern, not voice | Fresh |
| 70–80 | Signal doors, knuckler reveal, lurker nest | Paranoia; wrong-door punishment | Which voice to believe | Fresh |
| 80–90 | Listener crossing, photograph, Lantern Street entry | Crossing-method choice; bells | Edge/fan/can; bell economy | Fresh |
| 90–100 | Lantern fuses ×3; Ch4 arrival + orientation | Silent tension; confession | Bell brands vs. patience | Fuse fetches similar, geography varies |
| 100–110 | Ch4 duct key, breach kit, sealant, white seal | Tool debut under patrol | Crossing method with Listener live | Fresh |
| 110–120 | Red/blue order; Lamp Ward wing entry | Procedure + light puzzle | Mirror vs. shelter trade | Chain length is the risk |
| 120–130 | Lamp Ward finish; Vale; Press Line entry | Confrontation; rhythm change | When to commit under presses | Fresh |
| 130–140 | Press Line finish; Ch5 tags begin | Timing relief → grief fetch | Jam vs. time presses | Fresh |
| 140–150 | Timeline deduction; tasks 1–2 | Story reconstruction | Tag order reasoning | Fetch ×3 is plainest beat |
| 150–160 | Task 3; Echo Archive begins | Record/replay debut | Echo choreography | Fresh, hardest teach |
| 160–170 | Echo escalation; Ch5 console | Past-self cooperation peak | Echo timing/placement | Fresh |
| 170–180 | Relay Gallery relays A–B | Two-bodies planning | Park vs. commit hand | Adjacent "two places" idea repeats |
| 180–190 | Relay C; Bell Chamber sluices | Flood + pursuit multitask | Sluice order under pressure | Fresh |
| 190–200 | Boss bait/trap/breakout | Peak tension | Bait timing; cord choice | Loop repeats once (by design) |
| 200–210 | Re-wind, second bait, bell strike | Triumph | Re-bait nerve | Acceptable echo of phase 1 |
| 210–220 | Ch6 beam rescue | Character payoff | Rescue sequence order (forced) | Fresh |
| 220–230 | Stabilisers any order (incl. relay panel) | Sweep avoidance tension | Task order | Panel is the flat spot |
| 230–243 | Final decision, epilogues, credits | Authorship; job-dependent cards | Ending choice | Fresh |

Overall: no segment is pure filler. The flattest estimated windows are **Ch2's third turbine loop (~50–60)**, **Ch4's mid-chain (~110–120)**, and **Ch6's panel (~220–230)** — each surrounded by novelty. **[Strong design hypothesis]** grounded in the [Verified in source] task structures.

---

## 4. Boredom and Frustration Map

Severity = structural risk for a first-time player (not observed frequency). All rows need playtest confirmation for frequency.

| Location | Type | Finding | Evidence |
|---|---|---|---|
| Prologue→first creature (Ch2) | Boredom (threat absence) | Guard/dodge taught ~30+ estimated minutes before first use; no creature until Ch2 ragpicker | [Verified in source] sequence; [Strong design hypothesis] impact |
| Ch2 turbine loop | Repetition/backtracking | Clear→prime→travel to selector ×3 | [Verified in source] refresh chain; markers mitigate |
| Ch1 fan (hand) | Frustration | Timing hazard taught by one word ("crawl"); catch = recall | [Verified in source]; cheap retry mitigates |
| Ch3 tuner selection | Frustration | Speaker bands only read with tuner selected | [Verified in source] (`_update_tuner`); HUD readout mitigates |
| Lantern bells | Frustration (comprehension) | Decay may read as unreliability | [Verified in source] captions exist on rings 2–3; [Requires human playtesting] |
| Ch4 task chain | Repetition | Longest forced sequence; noise-punished mistakes can summon Listener | [Verified in source] interlocks + `_burst` noise 20 |
| Mandatory wings | Frustration (surprise gate) | Exit beeline hits a locked interlock + detour objective | [Verified in source] `Main.next_level`; tone is explanatory |
| Press Line crush | Frustration | Damage+teleport from timing alone | [Verified in source]; signage + second-crush hint mitigate |
| Ch5 Echo Archive | Frustration (teach load) | Hardest verb taught latest, as a gate | [Verified in source] gated escalation + recall lever |
| Jobs/collectibles | Weak reward | Toasts/echoes/checkpoints; jobs pay no brass | [Verified in source]; [Strong design hypothesis] completionist flatness |
| Upgrades | Weak early motivation | First purchases wait for wing salvage; workbench explains where brass lives | [Verified in source] costs/part sources |
| Ch6 relay panel | Boredom (finale) | Abstract matching UI amid embodied finale | [Verified in source] `relay_panel`; labelled + forgiving |
| Relay adjacency | Predictability | "Two places" repeats immediately after Echo Archive | [Verified in source]; flagged since 0.7.0 doc |

No **unfair** encounter was found in source: every enemy has a visible tell (cone colour, captions, hum/click cues, tuner bands, flickering strips, sweep warning line), every timing hazard has a pre-signal, and failure generally costs position/health with a nearby checkpoint rather than progress. **[Verified in source]** — with the caveat that "fair in code" and "reads fair to a tired first-timer" are different claims. **[Requires human playtesting]**

---

## 5. Emotional Pacing

The arc is deliberately scalloped rather than continuously rising:

**Curiosity/comedy (Prologue)** → **dread spike (Ch1 lights-out)** → **achievement + panic (restart, Overflow)** → **first fear mastered (Ch2 ragpicker)** → **wonder/sadness breath (Cistern)** → **paranoia peak (Ch3)** → **quiet tension (Lantern)** → **grief/confession (Ch4)** → **rhythmic anxiety (Press Line)** → **cooperative ingenuity (Ch5/Echo)** → **precarious focus (Relay)** → **peak confrontation (Choir)** → **rescue warmth → moral weight (Ch6)**.

- **Tension** is front-loaded with punctuated spikes (lights-out, Overflow, ragpicker wake, boss) and sustained plateaus (Lantern, Ch4 floor, Relay). Plateaus are always paired with a low-cost failure, which keeps dread from curdling into irritation. **[Strong design hypothesis]**
- **Relief** is structural: stations rest/heal/save, stage() checkpoints after nearly every beat, death restores ≥2 health at the checkpoint. The game rarely punishes exploration.
- **Curiosity** is the most consistently fed emotion — turquoise water, the calling voice, imitated Dot, hooks in every wing — and it is the glue across the creature-free stretches.
- **Danger** gaps (Prologue, Cistern, parts of Ch6) are real but short and narratively placed (depot = home; Cistern = memorial; Ch6 = consequence, with the sweep replacing creatures).
- **Achievement** moments are concrete and mechanical (pump restarts, turbines prime, echo opens the door, bell rings) rather than score-based.
- **Discovery** peaks in Ch3/Ch5 wings and is thinnest in Ch4's procedure chain, where the *story* discovery (orientation, Vale) compensates for mechanical familiarity.

Balance verdict: **[Strong design hypothesis]** the emotional rhythm is sound — danger is rationed, relief is frequent, and curiosity never fully switches off. The two places the rhythm could sag in practice are Ch2's third loop and Ch4's mid-chain, mitigated respectively by the ragpicker wake and the Listener's constant patrol.

---

## 6. Prioritized Improvement List (recommendations only — none implemented in this audit)

**P1 — Verify before changing:**
1. **Combat recall test.** Watch whether first-timers remember guard/dodge/parry at the Ch2 ragpicker. If not, the cheapest fix is a *re-teach trigger* (the observation-window dialogue already exists — consider a practice-safe moment), not new mechanics. [Requires human playtesting]
2. **Ch2 loop-3 and Ch4 mid-chain boredom probes.** If think-aloud shows glazing at the third prime / mid-pipe steps, shorten travel (e.g. selector adjacency) or re-sequence one beat — do not add content.
3. **Wing-gate surprise.** Measure reaction when a beelining player hits the interlock dialogue. If negative, foreshadow wings earlier (Dot already names the route mark; consider naming the wing on chapter entry).

**P2 — Comprehension polish (only if playtests confirm):**
4. Tuner-selected reminder at first speaker; bell-decay recap line after ring 2; Echo Archive first-door practice clarity.
5. Job reward visibility (a journal line already summarises jobs/echoes — check discoverability of the journal itself).

**P3 — Hypotheses to leave alone unless contradicted:**
6. Relay-after-Echo adjacency; Ch6 relay panel placement; upgrade timing. All are defensible as-is; change only on evidence.

Explicitly **not** recommended: new chapters, new enemies, difficulty retuning, or extra collectibles — the audit finds no structural hole that content would fix better than comprehension and pacing already present.

---

## 7. Human Playtesting Plan

**Goal:** convert the hypotheses above into observed first-time behaviour. No build changes during the test cohort.

**Participants:** 6–8 true first-timers (no prior *Last Shift Below* play), mixed keyboard/pad (at least 2 pad — dodge/use are trigger-bound), 60–90 min sessions covering Prologue→Ch3 minimum, full-clear volunteers for late chapters. Screen out only people who have watched a full playthrough.

**Protocol:**
1. Cold start, think-aloud, no researcher help except after 3 minutes stuck on the same objective.
2. Log per section: time to first success, attempts/deaths per hazard/enemy, objective-marker reliance, journal opening, tool-selection errors (esp. tuner), quit/pause points with the preceding event, voluntary detours (collectibles/jobs/wings order).
3. After each chapter, 60-second probes: "What were you trying to do?", "What killed/confused you?", "What will you try next time?" + rule-recall for that chapter's verb (hand, ragpicker counters, tuner pattern, bell decay, sealant order, echo rules, boss phases).
4. End-of-session: challenge/skill/frustration/workload ratings; autonomy ("I chose my approach" vs "the game forced one solution"); competence ("I understood why I succeeded/failed"); presence; and a free "one moment you'll remember" prompt.

**Decision thresholds for the next build (tune after cohort 1):**
- Any "my input was ignored" report = P0 defect (see gameplay-quality pass).
- <80% rule recall after an encounter = comprehension fix for that rule (captions/prompts), not retuning.
- Median frustration above midpoint in any section without matching competence = pacing/clarity intervention there.
- Any 10-minute window with zero detours, zero route changes, and low challenge reports = boredom intervention (re-sequence or contextual beat, not new content).
- Quit points are sacred data: record the exact preceding beat verbatim.

**What success looks like:** players finish the prologue able to state the shift premise; can explain the hand after Ch1; meet the ragpicker already knowing ≥2 counters; describe Ch4's pipe order as *reasoned*, not memorised; finish the Echo Archive feeling clever rather than rescued; and reach the final choice able to defend it in one sentence.

---

*End of audit. No gameplay files were modified; this report is the sole artifact.*
