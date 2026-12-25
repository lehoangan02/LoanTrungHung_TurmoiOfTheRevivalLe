# Ball Drop: where the code is

The problems and ideas are in [ball-drop-feel.md](../Documents/Design/ball-drop-feel.md). These are the lines it used to link to.

- **Code:** [`trackBall`](../Game/Levels/BallDrop/BallDropLevel.lua)
- **Cause 1:** the turn is multiplied by the frame time, so it depends on how fast the game is running: [`CaluclateCrankValue`](../Game/Input/InputManager.lua#L175).
- **Cause 2:** the crank value only uses that a click happened, not how many. Several clicks in one frame count as one, so fast turns get lost: [`KY040:update`](../Game/Input/KY040.lua#L16).
- **Fixed:** one click turns the world 9° at any frame rate, every click counts, and holding `J` or `K` turns it 90° per second. The amount is `worldTurnPerCrank` in [`BallDropLevel.lua`](../Game/Levels/BallDrop/BallDropLevel.lua). It was chosen without trying a real knob.
- The [collision outlines](../Game/Levels/BallDrop/BallDropLevel.lua) and [FPS counter](../Game/Levels/BallDrop/BallDropLevel.lua) are still drawn over the art.
- Pressing `F` [blows up the ball](../Game/Levels/BallDrop/BallDropLevel.lua), which looks like a leftover test key.
- Crank rewind: how it works now ([`Rewind.lua`](../Game/Levels/BallDrop/Rewind.lua)):
