# Catcur for macOS: requirements

English translation of [Yêu cầu app Catcur cho macOS](https://claude.ai/artifact/PuRP1ZSTyq1gtx6bkaNUTB), dated 2026-12-31, translated 2027-01-01 from revision 40. See [design/design-spec.md](design/design-spec.md) for the visual design.

Catcur 1.0 is a menu bar app written in Swift and AppKit: a sticker cat that runs after the pointer over every app, using 15–25 MB of RAM and almost no CPU while asleep. A laser dot marks the exact click point, and the cat never stops on top of that point.

## Scope of version 1.0

Version 1.0 was planned with a single character and eleven behaviors, putting the effort into smooth motion.

| In 1.0 | Left for later |
| --- | --- |
| The Catcur cat, three more cats, their coats, and a laser pointer dot, drawn entirely in code | Custom colors |
| Follow, sit, loaf, sleep, swat, pounce, stalk, roll, purr, dizzy, idle actions | Yarn rolling, food, boxes |
| Menu bar: show/hide, size, laser dot, hide system cursor, shrink when a menu opens, sound, launch at login | Separate settings window |
| Multiple displays; hides itself when an app is fullscreen | Reactions to CPU, battery, music; reactions to typing beyond staying out of the way |
| macOS 14 or later, Apple silicon and Intel | Windows, accounts, paid licensing |

## Cat behavior

The cat has base states and groups of reactions. Any reaction wakes the cat if it is asleep.

```mermaid
stateDiagram-v2
    state "Base states" as Base {
        Follow: Follow the pointer
        Sit
        Sleep
        Follow --> Sit: arrived for 1.2 s
        Sit --> Follow: pointer moves away
        Sit --> Sleep: pointer still for 32 s
        Sleep --> Sit: pointer moves
    }
    state "Interrupting reactions" as React {
        Hunt: Swat, pounce, stalk (click or gentle laser movement)
        Roll: Roll (scroll)
        Shake: Purr, dizzy (gentle or hard shake)
    }
    Base --> React: pointer gesture
    React --> Base: action finished
```

The diagram is simplified: loafing sits between sitting and sleeping. The table below is authoritative.

The thresholds are starting values, kept together in one configuration file so they can be tuned during trials.

| Behavior | Condition | What the cat does | Duration |
| --- | --- | --- | --- |
| Follow | Cat is more than 60 pt from its standing spot beside the pointer, or the pointer enters the cat's shape | Turns its head to look first, then accelerates into a run; walks below 260 pt/s, maximum 950 pt/s; brakes gradually and stops at least 16 pt from the pointer | Looks for 0.12 s, runs until it arrives |
| Sit | Arrived for 1.2 s | Breathes, blinks; head and eyes follow the laser dot | Until the pointer moves away |
| Idle actions | Sitting, pointer still for more than 1.5 s | Randomly grooms, yawns or tilts its head, never the same one twice in a row | 1.7–3 s, 2.5–6 s apart |
| Loaf | Pointer still for 14 s | Tucks its legs in, eyes half closed | Until it sleeps or the pointer moves away |
| Sleep | Pointer still for 32 s | Curls up, breathes slowly; on waking, stretches and shakes its head | Stretch lasts 1.1 s |
| Swat | Left click while the cat is beside the pointer | Winds up, strikes fast, pulls back; repeated clicks alternate paws | 0.5 s |
| Pounce | Left click while the cat is more than 70 pt away | Crouches, leaps toward the pointer up to 340 pt, lands beside it and swats; if already running fast, pounces at once | Crouches for 0.32 s, flies for 0.4 s |
| Stalk | Sitting, pointer drifts gently for more than 130 pt in total near the cat | Crouches, wiggles its hips, pupils widen, then swats twice | 0.95 s, 6 s before it can repeat |
| Roll | Scroll | Curls into a ball, speed follows scroll strength, slows down and then uncurls | Starts slowing 0.35 s after the last scroll |
| Purr | At least 5 horizontal direction changes in 1.2 s, each 10–60 pt | Smiles with closed eyes, sways, hearts float up | 2.6 s |
| Dizzy | At least 4 horizontal direction changes in 0.7 s, each more than 60 pt | Spins and slows, flops into a sit, spiral eyes, shakes its head | 2.3 s, 7 s before it can repeat |

When several gestures arrive together, the priority order is dizzy, roll, pounce, swat, purr, stalk, then the base states.

### Quality of motion

The cat must have weight: every change of speed or pose has momentum, never an on/off switch.

- Step timing is based on distance travelled, so feet do not slide on the screen.
- Walking and running blend with speed, with no sudden pose change.
- The head turns first and the body follows on a spring. When running away, the head still turns slightly toward the viewer.
- When accelerating, the body lowers forward; when braking, it leans back and extends the front legs.
- The tail and ears have their own inertia and settle later than the body.
- On landing from a pounce, the body compresses and bounces back.
- Standing up and swatting transition quickly; loafing and sleeping transition slowly.

### Laser dot

The laser dot shows exactly which point will be clicked, even when the cat is nearby.

- The center of the dot matches the tip of the pointer arrow. The macOS system cursor stays visible by default.
- Shape: a 7 pt red core that brightens toward the center, with a glow that fades smoothly out to 22 pt and no hard edge. This size does not change with the cat's size.
- Motion: moving the pointer leaves a tapered light trail lasting 0.14 s. On click, the core contracts and a thin ring of light expands over 0.32 s. When still, the dot glows evenly without flickering. Reduce Motion turns the trail off.
- The dot is always drawn above the cat and never blocks clicks.
- The cat stands on the side it is approaching from. Near a screen edge it switches to the other side.
- When the cat sits, its eyes follow the dot, and it swats toward the dot on a click.
- The dot keeps following the pointer while the cat sleeps; it can be turned off in the menu.

### Hide system cursor

With this option on, the laser dot replaces the macOS cursor across the whole system.

- The dot is 1.4 times larger: a 10 pt core and a 31 pt glow.
- The screen must never be without both the cursor and the laser dot. The system cursor returns when the laser is turned off, the cat is hidden, the app quits, the app crashes or an app is fullscreen.
- The shortcut Control + Option + Command + C toggles the option quickly, in case the user cannot find the menu.
- Users lose the hints given by the cursor's shape, such as the I-beam for selecting text or the double arrow for resizing windows. The option is therefore off by default.
- macOS has no public API for a background app to hide the cursor. The app must use the undocumented `SetsCursorInBackground` property with `CGDisplayHideCursor`, so a macOS update could break the feature and the Mac App Store could reject the app.
- The system cursor may reappear when moving over the Dock, because the system always keeps control of the cursor there ([Apple engineer's reply](https://developer.apple.com/forums/thread/756199)).

### More cats and colors

Added 2027-01-01 at the user's request; the source document left other characters and recoloring for later.

- Four cats share one skeleton, so every behavior works for each: Luna (the original, the source document's Catcur cat), Mochi (chubby, small ears, short tail, bow tie), Cotton (long hair, plume tail) and a Siamese (slim, large ears, long thin tail).
- Each cat has four or five coats, and remembers the one last chosen for it. Luna in Midnight Blue stays the default.
- The menu bar icon and app icon stay the original cat.

### Stay clear of text

Added 2027-01-01 at the user's request; it is not in the source document.

- While the pointer shows the text cursor, the cat stands below the line the pointer is on, or above it at the bottom of the screen. A click there does not make it swat or pounce.
- After a key press the cat shrinks to 45% and moves off the line. It comes back when the pointer moves more than 8 pt or clicks.
- Both work without any permission. The app learns only how long ago a key was pressed, never which key, and does not know where the text cursor is.

### Stay out of screenshots

Added 2027-01-01 to fix window screenshots, which picked the cat's panels instead of the window under the pointer.

- While the system's screenshot tool is picking an area or a window, the cat and the laser dot leave the screen. They return when it closes.
- Detection: after a shortcut or a change of the pointer's shape, look for the `screencapture` overlay in `CGWindowListCopyWindowInfo`. This needs no permission.
- Screenshot tools from other developers are not detected.

### Shrink when a menu opens

When the user opens a context menu, a menu bar menu or a submenu, the cat shrinks and makes room for it.

- The cat shrinks to 45% of the selected size in about 0.2 s, then stands outside the edge of the menu and moves along with the highlighted item. If there is no room on the left of the menu, it goes to the right.
- While a menu is open, the cat ignores every gesture: no pouncing, stalking or rolling. Changed 2027-01-01 at the user's request: a left click still gets one tap, from where the cat stands beside the menu.
- When the menu closes, the cat returns to its previous size in about 0.3 s.
- Detection: after each click, read `CGWindowListCopyWindowInfo` to find a window at the menu layer and its position; repeat the read 10 times a second only while the menu is open. This does not read window names or contents, so it needs no screen recording permission.
- The cat panel sits below the menu layer and the laser panel above it. The cat therefore cannot cover a native menu even before it has finished shrinking.
- Limitation: menus drawn inside a web page or an app such as Figma or Google Docs are not system windows, so they cannot be detected.

## App features

All controls are in one native macOS menu in the menu bar. The app has no Dock icon and no settings window.

| Menu item (Vietnamese) | English label | Options | Default |
| --- | --- | --- | --- |
| Hiện mèo | Show Cat | On, off | On |
| Cho mèo ngủ | Put Cat to Sleep | On, off; when on, the cat sleeps in place and ignores every gesture | Off |
| Mèo | Cat | Luna, Mochi, Cotton, Siamese | Luna |
| Màu | Color | The coats of the chosen cat | The cat's first |
| Cỡ | Size | Nhỏ (Small) 64 pt, Vừa (Medium) 96 pt, Lớn (Large) 128 pt | Medium |
| Chấm laser | Laser Dot | On, off | On |
| Ẩn con trỏ gốc | Hide System Cursor | On, off; turning it on also turns on the laser dot, turning the laser off brings the system cursor back | Off |
| Tự thu nhỏ khi mở menu | Shrink When a Menu Opens | On, off | On |
| Âm thanh | Sound | On, off | Off |
| Mở cùng máy | Launch at Login | On, off | Off |
| Thoát | Quit | | |

The source gives only the Vietnamese labels; the English ones are proposed in this translation.

- First launch: the cat steps out from under the menu bar icon so the user learns where the controls are. There is no welcome screen.
- Choices are saved on the Mac and persist after a restart.
- Languages: Vietnamese and English, following the system language.
- When macOS has Reduce Motion on: no spinning or rolling, only walking and pose changes.
- The app makes no network connections and collects no data.

## Technical requirements

The cat lives in a small transparent window and moves with it. No fullscreen overlay is used, because at 4K each frame costs about 33 MB, compared with 0.64 MB for a 200×200 pt window on a 2x display.

| Area | Requirement |
| --- | --- |
| Language, UI | Swift, AppKit; no SwiftUI, no external libraries |
| Window | Borderless `NSPanel`, floating above normal windows, never taking focus, `ignoresMouseEvents = true` |
| Window size | 140, 200, 260 pt for Small, Medium, Large |
| Drawing | Core Graphics on the CPU, reusing two buffers; no Metal, no sprite images |
| Frame pacing | `CADisplayLink`, capped at 60 fps even on 120 Hz displays |
| Pointer position | Read `NSEvent.mouseLocation` every frame while the cat is active; wait for events while asleep |
| Clicks, scrolling | `NSEvent` global monitor, mouse events only |
| Multiple displays | The cat walks across displays and redraws at the correct 1x or 2x scale of the display it is on |
| Launch at login | `SMAppService` |
| System permissions | Requests none: no Accessibility, no screen recording, no microphone |
| Laser dot | Its own 128×128 pt panel, sized to hold the trail, above the cat panel; redraws only when the pointer moves or clicks and stops when still; follows the pointer every frame while it moves, at the display's refresh rate (up to 120 Hz) when the system cursor is hidden |

The cat is built from about 15 3D joints projected to 2D, so it can turn in any direction, but the result must look completely flat. The limbs blend into one continuous outline (smooth union on a 76×76 grid, then contour tracing), filled with a single midnight blue and a light purple border. No volumetric shading, no gradients, no lines inside the body.

Five points must be proven on a real Mac in the first step:

1. The global monitor receives all clicks and scrolls without any permission granted.
2. The panel disappears by itself in a fullscreen Space.
3. The laser dot lags the system cursor by at most two frames.
4. Cursor hiding works over common apps, and the cursor returns when the app is killed suddenly.
5. Context menus and menu bar menus are detected correctly in Finder, Safari, Chrome and VS Code.

## Performance targets

Version 1.0 ships only when it meets every target below on an M1 MacBook Air with the Medium cat.

| Target | Threshold | How to measure |
| --- | --- | --- |
| RAM | At most 25 MB after 1 hour | Memory column in Activity Monitor |
| CPU asleep | At most 0.3% of one core | 60-second average, Instruments |
| CPU sitting | At most 1.5% of one core | 60-second average, Instruments |
| CPU running | At most 5% of one core | 60-second average, Instruments |
| Time to draw one frame | At most 4 ms | Instruments, P95 |
| App size | At most 3 MB | Finder, after installing |

The frame rate drops with the state: 60 fps when moving or reacting, 15 fps when sitting, 5 fps when asleep. When the window is covered, the screen is locked or an app is fullscreen, the app stops drawing entirely.

These thresholds are design goals, not measurements. An AppKit app has a floor of about 10–15 MB, so RAM is unlikely to go below that.

## Implementation steps

The riskiest part comes first: the window and resource use, then the cat itself.

| Step | Work | Done when |
| --- | --- | --- |
| 1. Window | A circle follows the pointer in a transparent panel, with the laser dot at the arrow tip | Clicks pass through, it works on two displays, hides in fullscreen, and meets the RAM and CPU thresholds |
| 2. The cat | Skeleton, outline, standing, walking and running in every direction, with momentum and braking | No visible jump when changing direction; a frame draws in under 4 ms |
| 3. Reactions | The remaining behaviors in the behavior table | Thresholds and priority order match the behavior table |
| 4. App | Menu, sizes, sound, launch at login, two languages | Every choice persists after restarting the Mac |
| 5. Release | Signing, notarization, DMG packaging | Installs on a clean Mac without warnings |

## Open questions

- [ ] Ship as a DMG or through the Mac App Store? This document assumes a DMG; the Mac App Store might require dropping cursor hiding.
- [ ] Is 1.0 free or paid? This document assumes free.
- [ ] The name Catcur is close to Cat Cursor (catcursor.org), a similar app. Should the trademark be checked before release?
- [ ] Will the cat sounds be recorded or licensed?
- [ ] Is there an Apple Developer account for notarization yet?
