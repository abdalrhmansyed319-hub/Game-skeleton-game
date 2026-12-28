# Development report (0.7.0)

- Replaced three repeated side wings (ch2, ch4 manifolds; ch5 vault) with the Float Works, Lamp Ward and
  Echo Archive. Design and matrix: `GAMEPLAY_DESIGN.md`.
- Pip can no longer steal the interact prompt from other objects.
- Story scenes are never placed inside a puzzle room.
- Saves from 0.6.0 in chapters 2, 4 and 5 restart at the chapter entrance with progress kept.
- Tests: Playthrough 500, Systems 41, Expansion 105, SetPieces 207, Wings2 105; no failures (headless).
- Not done: no human playtest; no windowed check on a GPU (layout renders used flat materials on a
  software renderer); no new art or audio; set pieces unchanged; Windows export not built.

---

# Development report (0.6.0)

## Source material

Work started from the delivered 0.5.0 project. The original game design document was still not part of it,
so scope was taken from the code, the in-game writing and the production brief.

## Added or rebuilt in 0.6.0

**Water**
- One continuous mesh per body of water, replacing per-cell planes. Flow is blended between cells and each
  vertex knows its distance to the bank.
- New shader: multi-scale waves, two-phase flow mapping, screen-space reflections, Fresnel, depth absorption,
  refraction, shoreline and contact foam, interactive ripple rings.
- Channel beds are sunk with stone banks, copings and waterline staining. Morrow wades; steps, splashes and
  drips disturb the surface.
- Water level is a gameplay variable in the Overflow and the Cistern.

**Five new locations (not grid-based)**
| Location | Placed after | Core play |
|---|---|---|
| The Overflow | Ch1 | Vertical flood escape with a swing bridge, jammed grating and bleed valves |
| The Great Cistern | Ch2 | Water-level puzzle: floating pontoons, sunken causeway, drowned memorial |
| Lantern Street | Ch3 | Sound stealth against a blind Listener; bell cords as remote distractions |
| The Press Line | Ch4 | Stamping presses on a conveyor, then a collapsing span |
| The Relay Gallery | Ch5 | The detached hand against live floors and a scraper, worked from two sides |

**Existing chapters**
- Open areas now have raised vaults with street light shafts, and district landmarks (sluice wheel, lantern
  strings, separator column, drowned bell).

**Story and characters**
- In-engine cinematic director (camera moves, letterbox, blocking, gestures, pause and skip). Directed
  scenes for every chapter opening, each set piece, the pump restart, the Vale confrontation, a final
  conversation before the choice, and a staged moment before each epilogue.
- Cutaways to Dot at her dispatch desk.
- Dot and Vale rebuilt with shoulder, elbow, hip and knee joints and movable eyes, brows and jaw.
- Gesture library, head look-at, expressions, talking and idle behaviour.
- The Undertone is far larger in the finale.

**Audio**
- Rushing water, splashes, creaking metal, press impacts, sluice rumble and shop bells. No music.

**Compatibility**
- Old saves load. Story state is still held in `Game.flags`; interludes are separate level ids
  (`i1`-`i5`) entered on the way to the next chapter.

## Not done

- **Length.** The new locations add play time, but nobody has timed a human playthrough. Expect it to be
  well short of the 4-6 hours the inherited README named as a target.
- **Chapters 1-6 layouts** are still grid-based underneath. Raised halls and landmarks break up the volumes,
  but the floor plans are unchanged.
- **Characters** are still jointed rigid parts, not skinned meshes. Morrow and the creatures were not
  remodelled. Animation is written in code.
- **Water** is a shader plus gameplay logic, not a fluid simulation. Reflections are screen-space, so
  off-screen objects do not appear in them.
- **Cinematics** have no recorded voice (optional system text-to-speech only) and no lip sync beyond jaw
  movement.
- No Windows or Linux executable is included.

## Suggested next steps

1. Play on real GPU hardware: frame rate (water reflections and volumetrics), brightness, mix, difficulty.
2. Time a full human playthrough.
3. Skinned character models and recorded voice.

---

## Previous report (0.5.0)

## Source material

The delivered archive held the previous build and its README, but **not the original game design
document** or its reference image. Scope and intent were taken from that README, the code, the in-game
writing and the production brief. Nothing here has been checked against the original design.

## Audit of the inherited build

It ran and its tests passed. The problems were presentation and depth: one checkerboard material on
nearly every surface, characters and props made of boxes and spheres, empty rooms, illustrated-card
cutscenes, synthesised background music (ruled out by the brief), a journal map that raised a script
error, and about an hour of content. The architecture (grid levels, flag-driven state) was sound and
was kept.

## Completed

**Art**
- Nine characters modelled with Blender Python as jointed glTF hierarchies with baked ambient occlusion.
- 82-piece kit: vault ribs, pipework, valves, gauges, pumps, turbines, gates, furniture, clutter,
  five hand tools and all 18 collectibles.
- Tileable tile, brick, block, plank and flagstone maps; a shader adding grime, damp streaks, mineral
  deposits, moss and puddles; a new water shader with refraction, foam and caustics.
- Per-district palettes and dressing, wall lamps, volumetric fog, drips and dust.
- Real-time 3D scenes behind the opening, epilogue and credit cards.
- Blinking, jaw movement while Morrow speaks, fuller walk and idle animation.

**Gameplay**
- Pressure manifolds (chapters 1, 2, 4): a solved pipe network with interacting valves, gauges, a wall
  diagram and seal bursts.
- Patrolled vaults (chapters 3, 5) with lockers to hide in.
- Sight now builds gradually, with an on-screen eye and visible view beams.
- Brass salvage and a workbench with five upgrades.
- 24 environmental story scenes with a conclusion for each district.
- Each of the five wings gates its chapter's exit.

**Audio and fixes**
- Music removed. Ambience per district, mood layers, distant water and iron, varied footsteps.
- Journal map error fixed.

## Not done

- **Length.** No human playthrough has been timed. It is very likely still well short of the 4–6 hours the
  inherited README named as the target.
- **Chapter 6 and the prologue** gained story scenes but no new mechanic.
- **Characters** use rigid jointed parts, not skinned meshes. Dot and Vale have no lip movement or
  expressions. Animation is written in code, not authored by an animator.
- **Art finish.** Procedural modelling and textures reach a consistent stylised look, short of hand-made
  commercial assets. Some indicators (current arrows, cracks, port frames, levers, collectible-job
  boxes, a few chapter-specific fixtures) are still simple geometry.
- **Layouts** are still grid-based; districts are not stacked vertically.
- **Voice acting** is absent (optional system text-to-speech only).
- **Audio** is synthesised; it is not a substitute for recorded foley.
- The hand does not climb grates and the hard hat never falls off. No motion-blur option.
- No prebuilt Windows or Linux executable. Console builds are not set up.

## Suggested next milestones

1. Play it on real hardware: performance, brightness, audio mix, difficulty, and how long it takes.
2. Compare against the original design document and list missing content.
3. Replace character models with skinned, authored versions, starting with Morrow, Dot and Vale.
4. Recorded foley and voice.
5. More chapter content, especially 6 and the prologue.
