# Catcur design spec

English summary of the design canvas [Thiết kế Catcur cho macOS](https://claude.ai/artifact/KnSJsNiPWgQbbww7UKh4xE), copied 2027-01-01. Behavior and thresholds are in [../requirements.md](../requirements.md), which wins where the prototype differs.

## Source files

`source/` holds unmodified copies. The artboards (`*.dc.html`) need Claude's canvas runtime, `support.js`, and do not render on their own. Open [preview.html](preview.html) in a browser instead: it runs the same `catcur.js`.

| File | Content |
| --- | --- |
| `Main.dc.html` | Interactive prototype |
| `NhanVat.dc.html` | Character, skeleton, 8 directions, colors |
| `DongTac.dc.html` | 12 actions |
| `Laser.dc.html` | Laser dot, normal and with the system cursor hidden |
| `Desktop.dc.html` | Menu bar menu on a Mac desktop |
| `Icon.dc.html` | App icon, menu bar icons, sizes on light, dark and busy backgrounds |
| `catcur.js` | Engine: `pose`, `draw`, `laser`, `live` (behavior), `board` (gallery) |
| `canvas.json` | Artboard layout |

## Character

A flat midnight blue cat with one continuous outline. Accent color appears only in the two different eyes, the red collar with its bell, and the purple tail tip. Everything is drawn from one 3D skeleton; no images.

| Part | Color | Part | Color |
| --- | --- | --- | --- |
| Body | `#2A2256` | Left eye | `#4FA3FF` |
| Outline | `#CDC2FF` | Right eye | `#3FD6A0` |
| Inner ear | `#46397F` | Pupil | `#1C1638` |
| Paw | `#3B3172` | Face lines | `#D9D0FF` |
| Tail tip | `#A08CFF` | Nose, open mouth | `#FF8FA8` |
| Collar, hearts | `#FF5A5F` | Bell | `#FFC83D` |
| Eye highlight | `#FFFFFF` | Dizzy stars | `#F6BE3B` |

The ground shadow is `rgba(35, 42, 59, 0.16)`.

## Other cats

Mochi, Cotton and the Siamese are not on the design canvas. Their shapes and coats are in `Sources/CatcurCore/CatDesign.swift`; `Catcur --render-cats <file.png>` draws them all on one sheet.

## Geometry

- Local axes: x forward, y to the cat's right, z up. Yaw 0 faces right, π/2 faces the viewer.
- Camera pitch is P = 0.42 rad. After yaw rotation, screen x = x and screen y = y·sin P − z·cos P. Depth is y·cos P + z·sin P; parts draw in ascending depth.
- Drawing scale is size ÷ 100: 0.64, 0.96 and 1.28 for 64, 96 and 128 pt.
- The standing spot is 50 × scale + 16 pt to the side of the pointer and 30 × scale below it.
- Limbs are capsules with two radii. The tail is 9 segments of 7.4 units; the head radius is 22.5.
- Outline: signed distance field on a 76×76 grid with 2.3-unit cells, smooth union radius 9 for the body and 12 for the tail, traced and smoothed with quadratic curves. The border extends 2.6 units outside the fill.

## Poses and motion

- Poses in `pose(name, t)`: `idle`, `walk`, `run`, `sit`, `loaf`, `sleep`, `swatL`, `swatR`, `stalk`, `pounce`, `roll`, `purr`, `dizzy`, `groom`, `yawn`, `tilt`, `stretch`.
- `RATE` sets how quickly the current pose approaches each target: swat 34, move and pounce 26, sit 9, loaf 4.5, sleep 3.5.
- Braking is 1700 pt/s². Walking blends into running around 260 pt/s. One stride covers (58 + 92 × run blend) × scale pt.
- Body heading, tail, ears and landing squash each run on their own spring; the constants are in `live`.

## Laser dot

| | Normal | System cursor hidden |
| --- | --- | --- |
| Scale | 1 | 1.4 |
| Core diameter | 7 pt | 10 pt |
| Glow diameter | 22 pt | 31 pt |

- Trail: 0.14 s, one tapered ribbon that fades toward its tail.
- Click: over 0.32 s the core shrinks by up to 20% and a ring grows from radius 5 to 14 pt while fading.
- Still: even glow, no flicker.

## Menu bar and icons

- Menu order: Show Cat, Put Cat to Sleep, separator, Cat (submenu), Color (submenu), Size (submenu), Laser Dot, Hide System Cursor, Shrink When a Menu Opens, Sound, separator, Launch at Login, separator, Quit (⌘Q). On items show a checkmark.
- Menu bar icon: an 18 pt cat head template image in three states: open eyes (showing), closed eyes (put to sleep), no eyes at 45% opacity (hidden). The SVG paths are in `Icon.dc.html`.
- App icon: the sitting cat facing forward, cropped at the chest, on `#A08CFF`, corner radius 22.5% of the width. Shown at 256, 128, 64 and 32 px.

## Differences from the requirements

- **Reduce Motion:** the prototype only removes spinning and the laser trail. The requirements allow only walking and pose changes, so running and pouncing go too.
- **Mouse buttons:** the prototype reacts to every button except the right one. The requirements say left click only.
- **Priority:** the prototype ignores scrolling and shaking during a pounce. Catcur keeps this: the 0.4 s leap finishes before dizzy or roll takes over, to avoid a mid-air jump.

## Details the requirements leave open

The app takes these from the prototype:

- Dizzy's 7 s cooldown counts from the end of the spell; stalk's 6 s counts from its start.
- Purr cannot repeat for 4 s.

A cat in the middle of an idle action counts as sitting, so it can still stalk.
