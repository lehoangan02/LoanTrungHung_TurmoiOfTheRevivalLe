---
name: walk-cycle
description: Drawing or animating a walking soldier, horse or elephant sprite for this game.
---

# Walk cycles

Written from the notes in `Documents/Research/history-notes.md` and general animation practice. **The board's videos have not
been watched**, so check this against them.

## People

Four key poses, then the same four with the legs swapped (eight frames; use the four for tiny sprites).

| Pose | Feet | Body |
| --- | --- | --- |
| Contact | Far apart, front heel down | Middle height |
| Down | Front foot flat, takes the weight | Lowest |
| Passing | Back leg swings past the standing one | Middle |
| Up | Standing leg pushes off | Highest |

Arms swing opposite to the legs. A man carrying a load (the plank wall, the hammock) bobs less and keeps both arms still.

## Elephants and horses

- An elephant moves a hind foot, then the front foot on the same side, then the other side. It always has at least two feet
  down, and it never gallops. Make it sway and step slowly.
- A horse at a gallop has a moment with all four feet off the ground. A walking horse does not.

## In the code

Step the frame by **distance travelled**, not by time, so the feet do not slide:
`local frame = math.floor(travelled / pixelsPerFrame) % frames`. See the elephant in `ElephantChargeLevel.lua`.
Draw frames as a horizontal strip with `Tools/Art/art.py`.
