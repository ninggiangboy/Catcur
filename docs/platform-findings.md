# Platform findings

The five points the requirements ask to prove on a real Mac. Tested 2027-01-01 on a MacBook Air M2, macOS 27.2.1, one display. Tests that need real clicks, a second display or screen recording have not been run.

| Point | Result | Still to check |
| --- | --- | --- |
| 1. Clicks and scrolls arrive without permission | **Not verified.** The app installs the monitors and asks for nothing. | Click and scroll in another app on a Mac that has granted Catcur no permission |
| 2. The panel disappears in a fullscreen Space | **Passes** with a test window, after the fix below | Third-party fullscreen apps and videos; a second display |
| 3. The laser lags the cursor by at most two frames | **Not measured** | Screen recording, frame by frame |
| 4. The cursor hides and returns | **Partly passes.** Hidden while the app ran, visible again after `kill -9`, after `SIGTERM` and in a fullscreen Space | Over Finder, Safari, Chrome, VS Code and the Dock |
| 5. Menus are detected | **Partly verified.** An `NSMenu` context menu is on window layer 101, the layer the detector reads | Finder, Safari, Chrome, VS Code, submenus, Catcur's own menu |

## What was learned

- **Two buffers are not enough.** With two IOSurfaces drawn alternately, 2144 of 2165 draws went into a surface the window server still held, and the cat blinked out while moving (3 of 200 window captures were blank). `SurfaceView` now draws only into a free surface; the pool settled at 5, and 200 captures had no blank one. The requirements ask for two buffers; this is where the app differs.
- **A menu's window is larger than the menu.** On macOS 27.2 it has a transparent margin of 75 pt on every side (window size minus `NSMenu.size` is 150 in both directions). The detector removes it; without that the cat stood about 100 pt from the menu. macOS 26 is assumed to be the same, and 14 and 15 to have no margin; none of the three has been measured.
- **Fullscreen needs `.fullScreenNone`.** A panel from a menu bar app with `.canJoinAllSpaces` shows over fullscreen apps at both status bar and floating level. Leaving out `.fullScreenAuxiliary` is not enough.
- **A covered panel reports itself through `occlusionState`.** That is what stops drawing and brings the cursor back in fullscreen.
- **`SetsCursorInBackground` with `CGDisplayHideCursor` works on macOS 27.2.1** with a local signature. It has not been tried with the hardened runtime.
- `CGCursorIsVisible` still answers, and was used for the checks above.

## Window screenshots pick overlay panels

Measured 2027-01-01 on macOS 27.2.1 by running `screencapture -i -W` over a test window and reading the size of the captured image.

- The picker takes the topmost window under the pointer, even one with `ignoresMouseEvents`, and at any window level tried (102 to 2147483628).
- `sharingType = .none` is worse: the panel is still picked, and the capture then fails with "could not create image from window".
- A window drawn by a view is skipped where its pixels are transparent. A window whose content is a `CALayer` with an image or `IOSurface` is picked over its whole frame, which rules out leaving a transparent spot under the pointer.
- Cmd+Shift+4 starts a `screencapture` process with a full-screen window at layer 1498, and changes the pointer's shape. The app hides its panels while that window is on screen.
