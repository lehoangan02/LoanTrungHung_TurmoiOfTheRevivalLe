---
name: cutscene-art
description: Drawing or changing cutscene art for this game (Loạn Trung Hưng). Use before drawing or editing any cutscene shot, character pose, hand, animal, boat or illustrated scene, and when An rejects or corrects one.
---

# Cutscene art

Written after the Hà Tiên shot, which An sent back many times. The full story is in [reflection.md](reflection.md). Paths in
code blocks are from the repo root.

**The main lesson:** the pictures were wrong before they were drawn. We placed flat shapes from words and numbers, then
checked them. Checking finds a stray shape; it does not turn an invented pose into a real one. So most of the work comes
before the first line of drawing code. Do the steps in order.

## 1. Say what is happening

Write three or four plain sentences: who is where, which way each one faces and moves, what each one wants, what they
stand, sit or float on, and what the place looks like. Read them as a story. If it sounds silly, fix it now.

- *Why:* the crocodile was put where there was space, so the hero walked into its mouth. An asked for it lower and to the
  right and we moved it without noticing. The first version of this river crossing had almost no water.
- If following a correction makes the story odd, do it and say so in the same message.

**History cutscenes hold nothing made up.** No invented speech, deeds or names. A person speaks only words a source gives,
with a link to the page, checked on the page itself and not from a search summary.

## 2. Look at a picture of each thing, large

For each pose, animal, object and place, open a real picture at full size and keep it on disk beside the draft.

- **A search result is not a reference.** Neither is a thumbnail, an article or a remembered rule.
  *Why:* our first search found old photos of men carried on someone's back through water, our exact scene. We zoomed into
  the thumbnails, opened none, and drew the arms from a sentence. An had to send pictures.
- **Match the view.** Same side, same angle, same action. A front view does not show where a side-view elbow goes.
- **Give each picture one job:** style, pose, or fact. *Why:* we took the hills from a style print and put them in the flat
  Mekong delta, and took a war boat from pictures of a royal procession.
- **No picture found?** Say so before drawing. Ask An, or make the thing small and plain. Do not try guess after guess:
  the boats went through sails, a barge, oars and sails again.

## 3. Set the pose as joints, and show An that first

1. On the reference, mark shoulder, elbow, wrist, hip, knee, ankle, and the direction of each hand. Take the positions
   from the picture. Use [human proportions](../../../Documents/Research/human-proportion.md) only to scale the figure; correct lengths did not
   fix a wrong pose.
2. **Start from the contacts.** Write what presses on what: "the rider's palm lies flat on the carrier's chest". Place those
   points first, then find arms that reach them.
3. Write the order from far to near **for each limb where it crosses another body**, and which part is hidden. One limb can
   be in front at the shoulder and hidden at the fingertips.
4. Draw this as lines and plain blobs, lay it over or beside the reference, and send An that one picture. Ask only "is the
   pose right?" before adding clothes, colour or motion.

- *Why:* the carrier's arm reached the wrong way for several full renders. Longer, thinner, sharper and softer versions of
  the same wrong arm all failed. An's four orange lines corrected its path in one go.

## 4. Build each body as one body

- A limb is one shape from shoulder to wrist, or hip to ankle. Do not add a patch to hide a join: patches became the "brown
  parts popping out" and the "bulge". If a join shows, the shapes or their order are wrong.
- Body parts under clothes or behind another person end where they are hidden. Do not leave their own outline showing.
- **Headscarf knot tails are drawn behind the head and headwear**, and are fixed to the head: no flapping or lag of their own.
- **Hands come last and follow the arm.** Work out which hand it is, whether we see its back or palm, and so where the thumb
  is. The hand carries on from the forearm with a small bend. Draw one outline for palm and fingers, cut lines between the
  fingers, and a thumb that grows from the palm.
- **If the hand has no room, move the arm.** *Why:* the rider's hand was redrawn again and again on a fixed arm, giving
  tubes, fists, a twist, then a claw. It worked when the elbow moved about 150 px and the forearm lay across the chest.
- Draw what the hand **does**, not how it is shaped. "Curled fingers" gave a claw. "Palm pressed flat, fingertips going round
  the far side and hidden" gave a hug.

- **Draw whole figures from far to near.** *Why:* a man at the back was added to the list last, so his hand lay on top of
  the man in front.
- **Every head has a neck that ends inside the collar.** *Why:* heads first floated, then a neck drawn as its own block
  stuck out past the jacket. Zoom in on each join, and check that eyes and mouth lie inside the face.

## 5. Look as a stranger

Before opening the code again, look at a zoomed crop and write what it shows: "a hand bent back on its own sleeve". Then
compare that with step 1. We know what each shape is meant to be, and that hides what it looks like.

- Do not only look for the change you just made. Look at the whole picture again.
- **A doubt you would write to An is a fault to fix, not a note to send.** *Why:* we wrote "that wrist bends sharply" and sent
  the picture anyway. An's reply was "this hand look twisted". Notes are for things we cannot know, such as a boat's shape.
- When reviewing someone else's drawing, compare it with the reference and An's words, not with their report or your brief.

## 6. When An says something is wrong

1. Say what An sees, in your own words, and which **earlier step** it came from: story, reference, pose, order or drawing.
2. Go back to that step. Do not reshape the named spot while everything round it stays fixed. "No elbow" meant the arm went
   the wrong way; we gave it a sharp corner.
3. Treat An's traced line as the path and the intent. If the exact points leave no room, move them and say so.
4. **Second rejection of the same part: stop.** Send two or three rough poses, or ask for a traced line or a photo of two
   people in the pose. Do not send a third polished render.
5. Do not turn the fix into a sentence that replaces the picture. Our old check said how piggyback arms go, and it was wrong
   twice.

## What code drawing cannot do well

Code is good at water, boats, plants, patterns, lettering and small or simple figures. It is poor at hands, two bodies
holding each other and turned bodies, because we type points without feeling the volume. The engine's author
says the same. For a large figure, choose in this order:

1. **Trace a pose An agreed to:** a photo An takes, or a picture whose licence allows it. Stock photos are for looking only.
2. **Pose two plain 3D dummies in Blender** and draw over the render, so what hides what is worked out for us. *Not tried yet.*
3. **Ask An for a few lines** over a rough. This worked.
4. **Change the shot** so the hard part is hidden or small: from behind, farther away, waist-deep in water.

If none is possible, tell An before drawing that the hands will be the weak point.

## Look where the player looks

Why each of these exists is in [reflection.md](reflection.md#second-round-the-court-the-maps-and-the-game).

- **Start from the screen.** Before choosing any size or layout, work out how many pixels the player's window draws, and how
  tall the smallest letter will be on it. File size comes second.
- **Judge the real thing.** For the talk in the game that is `love . review-story`, opened one picture at a time at full size,
  not a sheet of thumbnails. A map or page built another way for the web says nothing about the game. Judge motion by playing
  it; if you only saw stills, say so.
- **A check has no exceptions you have not looked at.** Anything left out of a check gets looked at by eye every time.
- **Tie joined things in the code:** one floor height for everything standing on it, one figure function that places head on
  neck and neck in collar, parts drawn far to near. Do not give two joined parts separate typed numbers.
- **One complaint, the whole kind.** Name the kind ("things that appear", "things that join", "names near names"), list every
  instance, fix them all, and tell An which you found.

## Final checks

These catch slips. If one finds a wrong pose, go back to step 3.

1. **Name every shape** in zoomed crops. Remove any you cannot name.
2. **Side by side:** drawing and reference in one image, same crop and size, looked at before sending.
3. **Hold test:** cover all but the two bodies and the hand. Is it clear who holds what?
4. **Overlaps:** zoom into each one. Nothing peeks out by mistake.
5. **Whole loop:** eight frames through the walk, zoomed. Count arms and legs. Look at the video at normal speed if you can;
   if you only saw stills, say so.
6. **Scale:** people, soldiers, boats and animals fit each other at their distance. Tails are about as long as the body.
7. **Ground:** everything sits in water or on land, and the land is right for the place.
8. **Story:** threats come from behind the way people walk, unless the story says they face them.
9. **Words:** text matches the scene, and sentences drawn separately are one normal space apart (`measureText(' ')`).
10. **Facts:** say which historical details are guesses. Search in Vietnamese and in the other side's language.

Tell An what you compared and what you saw. Do not write "matches" or "fixed" unless that comparison was made.

## Render

Needs `uv` and `ffmpeg`. Use any folder outside the repo for `ENGINE` and `OUT`.

```bash
git clone https://github.com/alchaincyf/huashu-art-motion "$ENGINE"          # 154 MB, checked at commit c781d1a
uv run --with playwright python -m playwright install chromium               # once

cd Tools/Drafts/hatien_film
sh render.sh "$ENGINE" --stills 3.0,5.4 --out "$OUT"                         # stills: use these while drawing
ffmpeg -y -i "$OUT/t005.40.png" -vf "crop=240:200:760:410,scale=960:-1" "$OUT/crop.png"   # zoom: width:height:x:y
sh render.sh "$ENGINE"                                                       # whole video, writes hatien.mp4
ffmpeg -y -ss 5.4 -i hatien.mp4 -frames:v 1 -q:v 3 ../../../Documents/Design/images/cutscene-ha-tien-frame.jpg

cd "$ENGINE/scripts"
uv run --no-project --script qa.py --project engine --film dongho --fps 30 --out "$OUT/qa"
```

After a scripted edit, make sure it applied before judging the picture: one failed edit left us looking at the old drawing.
`qa.py` finds technical faults only. It passed the first shot. The engine and the look are explained in
[the cutscene guide](../../../AgentDocs/Guides/cutscenes-in-love.md#the-1920x1080-shot).
