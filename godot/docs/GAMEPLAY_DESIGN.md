# Gameplay design, 0.7.0

## Finding in 0.6.0
The five mandatory side wings were two activities: a valve manifold three times (ch1, ch2, ch4) and
"fetch three things past patrols" twice (ch3, ch5). The exit stayed locked until each was done.

## What the sources say, and what was done with it
| Principle | Source | Applied as |
|---|---|---|
| Introduce and train each concept, gate progress on understanding it | Portal developer commentary, chamber 01 (nicegamehints.com/guide/portal/chamber01) | Echo Archive: hold, then timing, then two echoes, then echo + light + threat. Each door gates the next |
| A puzzle needs a catch that breaks an assumption, then a revelation | Mark Brown, "What makes a good puzzle?" (as summarised by secondary sources) | Float: the second door has no bar, so a crate must be the stopper. Lamp: three eyes, two lamps |
| Tie each puzzle to a short-term narrative goal and background | Thomas Grip, "4-Layers" (frictionalgames.com) | Every room releases a named interlock and hides one optional story find |
| Tension comes from high-stakes decisions on partial information | Writing on Alien: Isolation (vgchartz.com/article/453434) | Lamp Ward: the tool that solves the puzzle is also the shelter |

This was a short, targeted review of secondary and primary web sources, not a study of the games themselves.

## Rules every new room follows
- The rules are visible before they are needed (a pre-lit eye, coloured plate and sill, painted currents).
- No soft locks: Float Works is checked exhaustively; the Echo airlock has a recall lever.
- Hints exist but are never volunteered (field radio, three steps).
- Failure is cheap: recall lever, re-record, or checkpoint at the door.

## Variety matrix
Minutes are estimates for a first playthrough. Nobody has timed a human player.

| Section | Identity | Main mechanics | Puzzle type | Exploration | Threats | Decisions | New mechanic | Carried forward | Minutes (guess) | Memorable moment | 0.7.0 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Prologue | Orientation | Walk, equip, test lamp, open hatch | Interact-and-learn | Portrait, work order | None | None | Move, lamp, wrench | - | 5-10 | The first look down the hatch | Unchanged |
| Ch1 Routine Blockage | Meet your own hand | Detachable hand, three valves, first pressure manifold | Routing and reasoning on a pipe diagram | Pip rescue, collectibles | First horror (lights out) | Open valves in what order | Remote hand, pipe network | Lamp, wrench | 20-30 | Lights die one by one | Unchanged |
| The Overflow | Vertical flood escape | Climb, swing bridge, jammed grating, bleed valves | Pressure against rising water | Little: it is a race | Rising water | Spend seconds on a bleed valve or keep climbing | Live water level | Wrench | 5-10 | Water at your heels at the last landing | Unchanged |
| Ch2 Water Has a Way | Restore the machines, then use the water | Hose, three turbines, lift; NEW Float Works | Fetch-and-repair; NEW push crates into currents, stop them with bars or with each other | Ledger; NEW Foreman's Tin (needs the second bar) | Ragpicker | Which crate goes first; go for the secret | Current as a tool; crate as stopper | Hand, valves | 25-40 | Your own crate bridge clicking into place | Side wing rebuilt |
| The Great Cistern | Drown or drain a cathedral | Three water heights, pontoons, sunken causeway | Spatial: one level, three maps | Drowned memorial | Deep water | Descend to the memorial or move on | Water height as a map | Water level | 10 | Reading your own name on the wall | Unchanged |
| Ch3 The City We Forgot | Listening | Tuner, signal box, Listener crossing, relay store | Sound discrimination, stealth | Photograph | Listener, knucklers, ragpicker | Walk the edge, start the fan, or throw a can | Sound as information | Lamp, cans | 25-35 | The photograph | Unchanged |
| Lantern Street | Be silent | Fuses from three alleys, bell cords | Noise management | Three alleys, any order | Blind Listener | Wade or go round; ring a bell or wait | Remote distraction | Cans, noise | 10-15 | Ringing a shop bell to pull it across the road | Unchanged |
| Ch4 The Quiet Plant | Confession and light | Hand duct, sealant, pipe order, Vale; NEW Lamp Ward | Ordered procedure; NEW two floodlights, four mirrors, three eyes | NEW Ward Ledger | Listener; NEW clickers that move only in the dark | Which mirror to move while it is also your shelter | Light routing; light as safe ground | Hand, lamp | 30-45 | The corridor you were standing in goes dark as you turn a mirror | Side wing rebuilt |
| The Press Line | Timing | Stamping presses on a belt, collapsing span | Rhythm, then observation (bright rivets) | Little | Presses, drop | When to commit | Moving floor | Stealth patience | 5-10 | The span giving way behind you | Unchanged (weakest section) |
| Ch5 The Thing Beneath | Cooperate with yourself | Timeline, three tasks; NEW Echo Archive | Deduction; NEW record a walk, replay it, choreograph two echoes, then echo + light + clickers | NEW Elly's Recording | Knucklers, Listener, ragpicker; NEW dark last hall | How long to pause; which plate each echo takes | Record and replay | Sealant, hand, light vs clickers | 35-55 | Waiting for your past self to open the door | Side wing rebuilt |
| The Relay Gallery | Two sides of the glass | Hand through hatch, live floors, scraper | Coordination between body and hand | Little | Electric floor, scraper | When to stall the scraper | Two positions, one mind | Remote hand | 10 | Stalling the scraper just in time | Unchanged |
| Ch6 What We Keep | Rescue and choose | Brace, lift, pull Vale, pressure, relay, barrier, decision | Three finale tasks in any order | Endings | Pressure jets | Task order; the ending | - | Wrench, tuner, sealant | 15-20 | The final choice | Unchanged |

## Where neighbours are still too alike
- Float Works (ch2) then The Great Cistern: both are water. Verbs differ (push and commit, against
  raise and walk), but this needs a playtest.
- Echo Archive (ch5) then The Relay Gallery: both are "be in two places". The Gallery should be
  redesigned around a different verb, or moved.
- The Press Line has one idea (timing). It is the next section to redesign: let scrap bales from a
  hopper jam a chosen press, so the player trades time for a safer run.

## Playtime: the honest position
The matrix guesses add up to about 3 to 5 hours, and the real figure may well be lower. It is not 8 to 12, and this update adds perhaps 20 to 45
minutes net. Reaching 8 hours means roughly tripling the content: new districts, art, audio, writing and
repeated sessions with real players. A workable order:
1. Playtest the three rooms with 5 people; fix what confuses or bores them.
2. Redesign the Press Line and Relay Gallery.
3. One new act per chapter, each a second stage of that chapter's mechanic (two-channel crate yards
   with sluice heights; moving floodlights; echoes that repeat actions, not only steps).
4. Reassess the target from measured playtimes, not estimates.

## Post-1.0.0 design update (2026-12-28)

The matrix above is the 0.7.0 plan and is now partly historical: the Press Line die-block/jam/belt
redesign and the Relay Gallery pad/routing redesign shipped in 1.0.0, so "weakest section" and the
Relay verb notes above no longer describe the build. Minute figures remain unmeasured guesses.

Design pillars that still hold, re-verified against current source:

- One verb is taught by a problem, then used immediately (hand/port → latch; hose → sludge;
  tuner → speakers; sealant → crack). The exception — guard/dodge taught in the Prologue but first
  needed in Ch2 — is now reinforced by a one-time, kind-aware reminder at the first enemy windup.
- Every threat has a tell (cone/caption/hum/flicker/sweep line); failure is cheap (checkpoint,
  −1 segment, respawn at last safe point). "Fair in code" is not the same as "feels fair" — both
  need playtests.
- Wings are mandatory interlocks but each is a different problem (manifold, crates/currents,
  patrolled vault, light routing, echo recording); completion now states the route release.
- Optional jobs pay 1 brass fitting (once each); the journal/workbench loop is: explore → salvage,
  secrets, jobs → fittings → station upgrades.
- The opening work order now also teaches camera look and the journal key (gear pickup line).

See `../SCIENCE_BASED_DESIGN_OVERHAUL.md` for the full audit, roadmap, and playtesting plan.
