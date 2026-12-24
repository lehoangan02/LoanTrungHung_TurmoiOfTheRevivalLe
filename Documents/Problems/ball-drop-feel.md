# Ball Drop is less fun to play than Lost Your Marbles

**Status:** open, nothing fixed yet
**Written:** 25 December 2026, against commit `f37b9c9`

Ball Drop takes its main idea, turning the crank to rotate the world, from *Lost Your Marbles* on the Playdate (see the [References board](https://app.milanote.com/1VA33K14Vt3ue4/references)). Ours is less pleasant to play. The two biggest causes are **the camera, which lags behind the ball**, and **the knob, which turns the world unevenly**.

## Problems, biggest first

### 1. The camera lags behind the ball

- **Lost Your Marbles:** the marble stays at one spot on screen during play, and the world turns around it.
- **Ball Drop:** in a straight fall, the ball left the 240×240 screen after 1.4 seconds.
- **Cause:** each second the camera closes only about 10% of the sideways gap and 50–80% of the vertical gap. It also follows the level's own up and down rather than the screen's, so once the world is turned on its side, the ball falls in the direction the camera follows most slowly.
- **Code:** [`trackBall`](../../Game/Levels/BallDrop/BallDropLevel.lua#L331)

### 2. The knob turns the world unevenly

- **Lost Your Marbles:** reviewers call the crank [natural](https://thegamehoard.com/2023/11/10/lost-your-marbles-playdate/) and say controlling it [feels amazing](https://www.pockettactics.com/playdate/review).
- **Ball Drop:** one click turns the world 4.3° at 60 fps, but 8.6° at 30 fps.
- **Cause 1:** the turn is multiplied by the frame time, so it depends on how fast the game is running: [`CaluclateCrankValue`](../../Game/Input/InputManager.lua#L170).
- **Cause 2:** the input code only remembers that a click happened, not how many. Several clicks in one frame count as one, so fast turns get lost: [`KY040:update`](../../Game/Input/KY040.lua#L14).
- **Related:** `J` and `K` are added twice, once directly and once through the crank value, so they turn the world at about 155° per second: [`controlEnvironment`](../../Game/Levels/BallDrop/BallDropLevel.lua#L373).

### 3. One mistake costs the whole level

- **Lost Your Marbles:** the reviews mention no way to die. A bad roll gives a different answer and the story carries on.
- **Ball Drop:** touching one spike explodes the ball and sends you back to the top. It takes about 4 seconds to play again: 0.8 for the explosion, then 3.0 to hold Retry and sit through the loading screen.
- **Code:** [`Ball.lua`](../../Game/Levels/BallDrop/Ball.lua#L35), [Retry](../../Game/Levels/BallDrop/BallDropLevel.lua#L159)

### 4. Nothing shows where to go

- **Lost Your Marbles:** a big arrow always points to the target, which is usually on screen.
- **Ball Drop:** there is no arrow or marker. Once the world has been turned a few times, it is hard to tell which way the exit is.

### 5. Hits have no impact

- **Lost Your Marbles:** the target cracks, throws off bits and takes several hits to break.
- **Ball Drop:** bouncing off a platform has no particles, shake or sound. The game plays no sound anywhere.

### 6. The level has long empty stretches and few slopes

- **Lost Your Marbles:** small arenas with slopes to roll down and build up speed.
- **Ball Drop:** a tall shaft with two groups of platforms. There is a gap of about 290 pixels between them, and about 390 pixels from the last platform to the finish line. Every fixed platform is a flat rectangle.

### Smaller things

- The [collision outlines](../../Game/Levels/BallDrop/BallDropLevel.lua#L423) and [FPS counter](../../Game/Levels/BallDrop/BallDropLevel.lua#L453) are still drawn over the art.
- Pressing `F` [blows up the ball](../../Game/Levels/BallDrop/BallDropLevel.lua#L229), which looks like a leftover test key.

## Suggested fixes, in order

- [ ] Lock the camera to the ball.
- [ ] Turn the world by a fixed angle per knob click, and count every click.
- [ ] Restart from a checkpoint, without the loading screen.
- [ ] Add an arrow pointing to the exit.
- [ ] Add a small shake, particles and sound when the ball hits something.
- [ ] Fill or shorten the empty stretches, and swap some flat platforms for slopes.
- [ ] Remove the collision outlines, FPS counter and `F` key.

The first two are small code changes and should help the most. The spikes are worth keeping: they set this level apart from Lost Your Marbles, and will feel fairer once the player can see what is coming.

## How this was checked

- **Ball Drop:** measured by running the real level with simulated keys at 60 frames per second in a 240×240 window. The 30 fps knob figure and the lost clicks come from the code, not from a real knob.
- **Lost Your Marbles:** two marble sections in [this gameplay video](https://www.youtube.com/watch?v=LPdSw27edzI), plus reviews from [The Game Hoard](https://thegamehoard.com/2023/11/10/lost-your-marbles-playdate/), [Shrunken Shrine](https://shrunkenshrine.com/2024/10/09/lost-your-marbles-playdate-s1-5/) and [Pocket Tactics](https://www.pockettactics.com/playdate/review). Later stages may differ.
- **Not checked:** neither game was played by hand, and nothing was tried on the Raspberry Pi. The order of the problems is a judgement, not a measurement.
