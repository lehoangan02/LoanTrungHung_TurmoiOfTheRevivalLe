---
name: boat-warfare
description: Designing or changing a top-down boat battle in this game (LÖVE, 240x240, crank). Use for Thị Nại or any other naval level.
---

# Boat warfare levels

The working example is `Game/Levels/ThiNai/ThiNaiLevel.lua`.

1. **Make position the puzzle.** Broadsides fire at right angles to the keel. Enemies fire only when you are off their sides,
   so bow and stern are safe. Without this rule a boat battle is two circles shooting each other.
2. **Crank is the tiller, never the throttle.** Turn rate 0.6 rad per radian of crank. Keep speed on two buttons, and let
   the boat back away.
3. **Warn before anything you cannot see coming.** Shore fire marks the water 1.4 s ahead.
4. **Show damage and weight.** Recoil on ramming, fire and fading on sinking, a wake behind a moving hull.
5. **Point at targets off the screen** with an arrow.
6. **Hulls are three circles** along the keel. It is cheap and good enough at this size.
7. **Check history first:** which side held which water, when the fight happened (day or night changes the whole look), and
   what each side's ships were. Say what is unknown, and do not invent flags.

Test each rule in `Tests/Cases/thinai.lua`: place ships by hand, fire, and check health.
