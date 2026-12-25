# Why the Hà Tiên shot took so many rounds

Written on 25 December 2026 from the session record: An's messages and pictures, the drawing code at each step, and what was
said about each version. The way of working that follows from it is in [SKILL.md](SKILL.md).

## What happened

| An said | What was really wrong | Cause |
| --- | --- | --- |
| White stuff on the knee; one leg | A trouser cuff invented to fill a gap; the second leg lost behind clothes | 2, 4 |
| Rider's arm not over the shoulder; carrier's arm weird | Pose made up | 1 |
| Crocodile's mouth ends abruptly, no legs | Drawn without an animal picture | 1 |
| Missing water; hills in flat country | A strip of pattern for water; hills copied from the style print | 1, 5 |
| Wrong boat proportions; "this is a festival boat"; no rowing | Four guesses in a row, one from royal barge pictures | 1 |
| No elbow; rider's leg too short; red thing at the back | Arm path wrong; limbs sized by eye; loose sash end | 1, 2 |
| Brown parts popping out; wrong layering again; bulge | The carrier's waist and hips, and a sleeve band, showing past the shapes meant to cover them | 2 |
| Sharper doesn't work; "the pose looks like this" | We sharpened a wrong arm | 1, 3 |
| Hand wrong; twisted; fingers bend like that | Hand fitted to an arm that left it no room | 2, 3, 4 |
| Walking towards the crocodile is dumb | Placed by free space, not by story | 5 |
| Double space | A fixed gap between two pieces of text, visible in every version | 4 |

## The five causes

### 1. We searched, but did not look

The first drawing came from a study of the style and from imagination. After An asked for piggyback research, a search on
Wikimedia Commons showed old photos of men carried through water on someone's back, close to our exact scene. We zoomed into
the row of thumbnails and moved on. The next arms were drawn from a sentence, "arms hook under the rider's legs". An later
sent two pictures and asked what our research was doing.

Reading felt like research, so the gap was hidden. Words such as "over the shoulder" fit many wrong drawings. A picture at
the same angle does not. The same habit produced the hills and the barge: a picture was used because it matched a search
word, without asking what it could be trusted for.

### 2. We placed flat shapes, not bodies

The code is a list of outlines painted one over another. Nothing in it knows that a chest is round, that a hand has a back
and a palm, or that a hip is under a shirt. Each limb was given points that looked plausible alone. Wherever two bodies
met, there was no answer to "what is in front here?", so shapes were added or reordered until it looked better. The waist, the sleeve
band and the hip bulge all came from that.

Measured limb lengths were a real improvement to the legs, but the arm stayed wrong. Length does not give direction.

### 3. We fixed the place An pointed at

An pointed at where the fault showed. The fault was usually earlier. "No elbow" became a sleeve band, then a sharp corner. The
arm was in fact reaching the wrong way.

The hands show it best. The subagent was told to change only the hands and keep the arms, so the real fault was outside its
task. It drew a better hand in a place where a hand could not fit, which became the twist. Then "relaxed curled fingers", our own
words, became the claw. The hug came when the task described what the hand does and the elbow was free to move.

An's orange lines gave the arm paths. We first copied their exact points. The rider's elbow point left no room under the chin, and
the version An liked has it about 150 px away. The lines were right about the idea, and were never meant as measurements.

### 4. We looked for our change, not at the picture

At first we judged one still at full size. After that we did use zoomed crops and frames from the whole loop, and faults
still got through. So "zoom in more" is not the full answer. We knew what each shape was meant to be, and looked to
see if the latest edit was there. The word gap was on screen in every version and nobody mentioned it.

Doubts were also written down and sent instead of acted on:

- The first video went out with "faces and hands are the weakest part".
- The first new hands went out with "that wrist bends sharply" and "can look like it rests on their own arm". An's next message
  was "this hand look twisted".

### 5. We collected things instead of telling a moment

The shot was made from a list: two men, boats, soldiers, crocodile, plants. Each got its own fix. Nobody read the picture as
a story, so the river was a thin strip and the hero walked into the crocodile. An had asked for the crocodile lower and to the right, and we
carried that out without saying what it did to the story.

## Why the earlier preventions failed

- **The checklist.** It was written after the first seven complaints and named those faults. Each new round then added a rule for the last fault.
  It ran after drawing, when the pose was already decided, and the same eyes that made the picture ran it.
- **Its pose rule was wrong.** It said to find real pictures, then described the pose in words. The words won. They were
  rewritten after An's pictures ("down and back, from behind") and An's lines corrected that version too. A rule that
  describes a pose stops people looking.
- **The side-by-side rule.** This was the right idea, but An's two pictures are a front view and a cartoon with a different arm.
  "That matches your references" was said of a pose An corrected with lines right after.
- **The technical check** (`qa.py`) measures motion and clipped text. It passed a figure with one visible leg.
- **A stronger model for the hands.** It drew cleaner hands, but inherited the fixed arms. Better drawing cannot fix a wrong task.

## What the reviewers missed

The main session checked the subagent's work twice before An rejected it.

- First time: it noticed a rounded sleeve end and fixed that. It listed the sharp wrist as a remark and sent it. The subagent had also reported
  that the hand reads as a hand at every size.
- Second time: it noted that fingertips passed the edge of the chest. It did not see a claw.

Both reviews compared the picture with the report and the brief. The question that mattered was simpler: is this person
holding on to that one?

## What worked

- Three rough layouts before polishing. An chose at once.
- An's few lines over a render.
- Finding a photo or painting from the same side before drawing the hand.
- Rendering two versions of the hand next to each other and choosing.
- Saying what the hand does, and testing with everything else covered.

## What we did not find

- **Too little effort or too few renders** was not the cause. There were many renders, mostly of the same wrong pose.
- **The style** was not the problem. An never rejected the print look.

## Limits of this advice

- The same model that made these mistakes will do step 5, so it will still miss things. Showing An a rough pose early is
  the stronger protection.
- Blender dummies and tracing a photo have not been tried on this project.
- The engine's guidance is to use generated images for people, except in flat styles. An has not been asked about that.
- The card still says Hà Tiên while the burning fleet was on the Tiền river. An has been told and has not decided.

## Second round: the court, the maps and the game

Written on 26 December 2026. The first round's rules were in place and An still had to point out fault after fault. Most
new ones had causes those rules do not reach.

| An said | Why it happened |
| --- | --- |
| Low resolution; names unreadable or on top of each other in the game | I picked the frame size to keep files small, then judged it in shrunken contact sheets. I never asked how many pixels the window draws |
| Island names "this is bad" | My overlap check skipped the island names (`isle`), which I had placed by hand and assumed were right. The one thing left out was the broken one |
| Cut map edges, "did you fix these" | The game got its own build of the maps. Checks and fixes made on the web page were taken as true of it |
| Floating pillar, loose necks, hand in front, ear and nose | Each shape has its own typed numbers. Nothing says the pillar stands on the floor or the head sits on the neck, so nothing keeps it so |
| Names must fade, then the units too; neck "why does the edge stick out" | I fixed the thing named and not its kind, and patched over a join instead of making it |
| Ship through the island; texture not moving; knot tails | I looked at stills of things that are judged in motion |
| Made-up history, a smile, a patch, leg lines, a sail, oars | A gap in what I knew got filled with something plausible so the piece would look finished |
| "Stuck?"; story broken after stopping; tests failing on their own | The export deleted the old pictures before the new ones existed, printed nothing for minutes, and could run beside another session's copy |

Three causes lie under most of these:

1. **I checked a stand-in for what An sees:** a thumbnail for the screen, a crop of my edit for the picture, the web page for
   the game, a still for the motion, my own check's idea of "a name" for every name.
2. **I decided from what was easy for me** (file size, typed coordinates, one build to test) and checked afterwards whether it
   was good enough for the player, instead of starting from the player.
3. **I treated each complaint as one spot.** A complaint is a sample of a kind.

A new "check X" line would not have caught the next one of these. What changed instead:

- `love . review-story` saves every line at the Mac window's size and sharpness, from the game itself.
- A test fails if the picture is made smaller than the window draws it.
- `export_game.py` leaves the game's videos alone unless all are made, no name overlaps or blinks and every place a line
  says is on its map, and refuses to run twice.

The new tools found two faults on their first use that all the earlier checks had passed. Some maps drew black, because a
video with one stored picture never appears. And a fix for crowded names had hidden most of them, including names the
narration was saying: the check asked "does anything overlap?", which an empty map passes. **A rule that removes things
needs a check that the needed things are still there.**

