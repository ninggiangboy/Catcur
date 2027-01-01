# Performance results

**Catcur does not meet the CPU targets yet.** Memory and app size pass; frame time is at the limit.

Measured 2027-01-01 with `scripts/measure.sh 60` on a MacBook Air M2, macOS 27.2.1, one Retina display, Medium size, local signature. The targets are defined for an M1 MacBook Air, which has not been tested.

| Target | Limit | Asleep | Sitting | Running | Result |
| --- | --- | --- | --- | --- | --- |
| CPU, one core | 0.3 / 1.5 / 5% | 1.8% | 6.1% | 25.4% | Fails all three |
| Draw one frame, P95 | 4 ms | 4.2 ms | 4.3 ms | 3.9 ms | At the limit |
| RAM | 25 MB | 17.0 MB | 17.3 MB | 17.7 MB | Passes on short runs |
| App size, universal | 3 MB | | | | 0.97 MB, passes |

Frames drawn were 5 fps asleep, 16.9 fps sitting and 60 fps running.

RAM was read after about one minute, not one hour. One earlier 60 s run read 24.8–25.4 MB. It did not repeat in runs of up to 200 s, and the cause is unknown.

CPU is read by the app itself with `getrusage`, over a scripted pointer. It leaves out the window server, as Activity Monitor's figure for the app does. Runs vary: running measured between 14% and 26%.

## Where the time goes

In a tight loop, where the processor runs at full clock, one running frame costs about 1.0 ms: 0.2 ms of geometry and 0.8 ms of Core Graphics rasterizing, mostly the many capsule fills and the rim stroke. In the app, the same frame takes about 4 ms, because short bursts of work run at a much lower clock.

The running target allows 0.83 ms per frame on average, including the laser dot and moving both windows. Drawing alone is already above that at full clock, so tuning the current design will not reach it.

Already tried:

| Change | Effect |
| --- | --- |
| Outline field evaluated 8 cells at a time, no exclusivity checks | Geometry from 0.31 to 0.20 ms |
| Laser dot rendered once and reused | Kept; effect not isolated |
| Idle actions at 15 fps instead of 30 | Sitting from about 22 to 17 fps |
| Merging same-color fills into one path | No gain, not kept |
| Flattening the outline into line segments | No gain, not kept |

## Ways forward

Each changes a requirement or the look, so none has been applied.

1. **Relax the CPU targets** to about what is measured now, for example 2% asleep, 7% sitting and 25% running.
2. **Lower the frame rates**, for example 30 fps running and 3 fps asleep. This saves about half of running and 40% of asleep, and motion is less smooth. It still misses the targets.
3. **Draw with Core Animation shape layers** (`CAShapeLayer`) so that rasterizing leaves the app's CPU. This is a rewrite of the renderer, moves work to the window server, and gives up the "Core Graphics on the CPU" requirement. The saving is not yet measured.
