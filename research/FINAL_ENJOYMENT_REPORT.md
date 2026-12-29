# Final enjoyment report

**No human has played these changes. I cannot say the game is now more fun.** What follows separates what was tested from what is predicted.

## 1. Original biggest weakness
Creature contact was solved by one action. A bot that ignored every telegraph and swung on sight beat a ragpicker 10 times out of 10 per mode, on Standard and Night Shift, with no damage. Guard, parry and dodge had no job.

A second cause sat underneath: Morrow's **own** wrench swing, dodge and footsteps emit noise, and that noise turned a chasing creature back to "investigating" with a new reaction pause. Fighting it made it forget it was fighting.

## 2. Most important improvements
| Change | Original problem | Principle | How tested |
|---|---|---|---|
| Openings: alerted ragpickers reel but do not fold; unaware, just-noticed, missed, blocked, parried and helpless ones do. Story keeps the old rule | Dominant strategy | Meaningful choice; learnable pattern | Unit checks and bots |
| Noise bug fixed; distant noises still lure | Fights reset themselves | Consistent rules | Two regression checks |
| A dodge through the strike overreaches it and readies the wrench | Dodging only avoided damage | Reward skill | Unit check, reading bot |
| Hit-stop, sparks, cloth scraps, camera kick, separate deflect sound; wider view when running | Weak contact; creatures just vanished | Response and polish | Particles spawn, animation resumes. **Look and sound unseen/unheard** |
| Death message names the cause and an answer | No learning from failure | Clear feedback | Hint table and one-shot read |
| Keepsake count on pickup; shift report between chapters; next upgrade | Effort barely acknowledged | Visible sets and near goals | Unit checks |

The ragpicker openings rule is taught by a message on the first deflection, and by one new line in the prologue.

## 3. How the core experience changed (prediction)
Before: walk up, click, click. After: notice the raised coats, make an opening (sneak up, sidestep the strike, or guard it), then answer. Running and hiding are unchanged.

Bot results (6 fights each, identical on Standard and Night Shift): swinging on sight **0/6 wins, 24 health lost**; reading the strike **6/6 wins, 0 lost**. The reading bot sees enemy state exactly. A person reads animation and sound, so this shows the rule works, not that it is fair.

## 4. Which chapters are affected
- **Ch2, Ch5 and the Ch3 vault** contain ragpickers: these gain the most.
- All chapters gain the death hints, shift reports and keepsake counts.
- Ch3's Listener, knucklers, lurker and the boss fight mechanics are unchanged apart from feedback. Ch1, the set pieces and puzzles play as before.

## 5. Problems that remain
- Only one creature type got deeper. Encounters are still mostly one creature at a time.
- Optional jobs are still "hold a button on a panel".
- Possible drag in Ch2 selector travel, Ch4 and Lantern Street; the final relay panel is abstract. All untested hypotheses.
- UICheck has one failure from before this work (mouse click at UI scale 1.2 in headless mode). Cine exceeded 400 s on the baseline and was not re-run. I did not establish whether either is a real bug.

## 6. What could still stop players enjoying it
The new rule may feel like the wrench is broken if the first message is missed. A player who only swings now loses every straight fight, which may be too harsh for some on Standard. The deflect window for a startled creature may be hard to notice. Hit-stop may read as stutter.

## 7. Technically verified
Clean clone, Godot 4.4.1 headless: import with no script errors; Playthrough 501 steps, Systems 43, Expansion 105, SetPieces 208, Wings2 105, Combat 81, Overhaul 59, Enjoyment 43, all with 0 failures; UICheck 213 with the 1 earlier failure. Overhaul had 6 failures at baseline; both causes were stale test fixtures (a wall in the sight line, and input read on the frame it was injected). No assertion was removed. Save format is unchanged.

## 8. Not verified
How it looks, sounds and feels with real hands; performance on real hardware (the new effects are short one-shot CPU particles, unmeasured); gamepad; Forward+ rendering; exported builds; every point about enjoyment.

## 9. Next steps
1. Watch 5-8 new players through Prologue to Ch3, without explaining anything. Record: do they understand the first deflection; how many deaths at the first ragpicker; do they find dodge or guard on their own; do they read the shift report; do they keep playing.
2. If many stall at the first ragpicker: lengthen the reaction pause, or let a third deflection stagger on Standard.
3. Tune hit-stop (0.09 s) and camera kick by feel.
4. Only then consider paired encounters, shorter walk-and-hold chains and the final panel.

## Honest assessment (predicted, out of 10, before -> after)
| Area | Before | After | Confidence |
|---|---|---|---|
| Core enjoyment | 6 | 6.5 | low |
| Game feel | 5 | 6 | low |
| Combat | 3 | 6 | medium on depth, low on enjoyment |
| Exploration | 6 | 6.5 | low |
| Pacing | 6 | 6 | unchanged |
| Difficulty | 4 | 6 | low: may now be too sharp for some |
| Progression | 4 | 5.5 | low |
| Emotional engagement | 7 | 7 | creatures may stay threatening longer |
| Overall | 6 | 6.5 | low |
