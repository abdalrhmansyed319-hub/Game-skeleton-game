# Game design research for Last Shift Below

## 1. Sources and how much of each I actually read
I did **not** read any of the four books in full. They are commercial works and I had no legitimate full copy.

| Source | Access in this pass |
|---|---|
| Koster, *A Theory of Fun* | Author's excerpt published by Game Developer (search extract), plus secondary summaries. **Not the book.** |
| Schell, *The Art of Game Design* | Secondary notes listing lenses and their questions. **Not the book.** |
| Swink, *Game Feel* | **Not the book.** The author's 2007 article "Game Feel: The Secret Ingredient" read in full (gamedeveloper.com/design/game-feel-the-secret-ingredient). |
| Dillon, *On the Way to Fun* | Publisher-permitted front matter (researchonline.jcu.edu.au/24328) and summaries of the 6-11 framework. **Not the chapters.** |
| Hunicke, LeBlanc, Zubek, *MDA* | Paper downloaded; large parts read (users.cs.northwestern.edu/~hunicke/MDA.pdf). |
| Ryan, Rigby, Przybylski 2006 (SDT) | Paper downloaded; abstract, measures and general discussion read (selfdeterminationtheory.org). |
| Flow | Jenova Chen's thesis *Flow in Games*, excerpts. Csikszentmihalyi's book was not read. |
| Sweetser & Wyeth 2005, *GameFlow* | Criteria table excerpts (dl.acm.org/doi/10.1145/1077246.1077253). |
| Lazzaro, *Four Keys* | Author's page and whitepaper excerpts from search. Direct PDF download failed (expired certificate). |

## 2. Principles, and what they mean for this game
"Source" is what the work says. "Here" is **my interpretation**.

| Principle (source) | Here |
|---|---|
| Mechanics create dynamics, which create the felt experience; change one and check the others (MDA). | Judge combat by the behaviour it produces, not by the number of verbs it has. |
| Fun comes from learning a pattern; it dies when the pattern is solved or unreadable (Koster). | A creature beaten by one unconditional action is solved on the first meeting. |
| Autonomy and competence each predict enjoyment and wish to keep playing; intuitive controls support both (SDT). | Offer several valid ways to make progress, and make success traceable to what the player did. |
| Flow needs clear goals, immediate feedback, control, and challenge near skill (Flow, GameFlow). | Failure must say what happened; difficulty modes must change something that matters. |
| Prefer letting players steer their own challenge over hidden adjustment (Chen). | Keep explicit difficulty modes; add no invisible dynamic difficulty. |
| Feel = input, response, context, polish, metaphor, rules (Swink). | A blow needs a reaction from the target, not only a sound. |
| Toy, meaningful choice, feedback, juiciness, interest curve (Schell lenses). | Ask "is there a dominant strategy?" of every encounter. |
| Hard, Easy, Serious and People fun (Lazzaro). | Serve Hard (openings), Easy (keepsakes), Serious (atmosphere). No multiplayer. |
| Emotions are reached through instincts: survival, curiosity, collecting, care (Dillon). | Survival tension needs real risk; collecting needs a visible set. |

## 3. Where the frameworks disagree
- **Fun vs. flow.** Koster separates learning-fun from flow, which can be comfortable exercise of mastery. A smooth fight that teaches nothing can be "in flow" and still be dull.
- **Hard Fun vs. anxiety.** Lazzaro values frustration that turns into triumph; flow models warn against anxiety. Resolution: punish mistakes cheaply (one health segment, checkpoints) but do punish them.
- **Competence vs. horror.** SDT rewards feeling capable; horror needs vulnerability. Resolution: capability through **reading the creature**, never through raw power. No new weapons, no damage numbers.
- **More feedback vs. immersion.** Juice can turn a quiet horror game into an arcade game. Keep effects short and material (brass sparks, cloth scraps), and obey the accessibility settings.

## 4. Framework for judging enjoyment here
1. **Decision:** does the situation have at least two reasonable responses, with different risks?
2. **Reading:** can the player see the cue before it matters?
3. **Consequence:** does ignoring the cue cost something?
4. **Response:** does the world visibly react within a few frames?
5. **Learning:** after failing, does the player know what to try?
6. **Pull:** is there a visible next thing to want?
7. **Identity:** does it keep the game a quiet, kind maintenance-worker horror?

## 5. Limits
The SDT studies did not test horror games. GameFlow was validated on strategy games. Lens and framework checklists are expert heuristics, not measurements. None of this replaces watching new players.
