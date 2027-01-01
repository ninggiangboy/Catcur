# Catcur

A sticker cat that runs after the pointer over every app. A menu bar app for macOS 14 or later, on Apple silicon and Intel. It asks for no permissions and makes no network connections.

[See what it does](https://catcur.ninggiangboy.com/), or [try it in your browser](https://catcur.ninggiangboy.com/playground).

Version 0.1.1 is an early release. 1.0 waits on the CPU targets, which are not met ([results](docs/performance-results.md)), and on testing several behaviors on real hardware ([findings](docs/platform-findings.md)).

## Install

1. Download the `.dmg` from the [latest release](https://github.com/ninggiangboy/Catcur/releases/latest) and open it.
2. Drag **Catcur** onto the **Applications** folder.
3. Open Catcur from Applications. The app is not notarized by Apple, so macOS blocks it the first time: close the message, go to **System Settings → Privacy & Security**, and choose **Open Anyway** next to Catcur.

It has no Dock icon; look for the cat head in the menu bar.

## Use

Move the pointer and the cat follows. Click near it and it swats, click far away and it pounces. Scroll to make it roll, shake the pointer gently to make it purr, shake it hard to make it dizzy.

When the pointer is over text, or you start typing, the cat moves off the line so it does not cover what you write.

While you take a screenshot, the cat and the dot leave the screen, so that you can pick the window under them.

Pick one of four cats under **Cat** in the menu, and its coat under **Color**.

**Control + Option + Command + C** hides or shows the system cursor, in case you cannot find the menu.

## Known limits

- Hiding the system cursor relies on an undocumented macOS property, so a macOS update could break it. The cursor shape hints, such as the I-beam, are lost while it is hidden.
- The system cursor may reappear over the Dock.
- Text is recognized by the standard I-beam cursor. A page or app with its own text cursor, or an enlarged pointer, may not be recognized.
- Menus drawn inside a web page or an app such as Figma are not detected, and neither are menus opened from the keyboard.
- Only the macOS screenshot tool is recognized. With another one, picking a window may pick the cat's.
- There are no sounds yet; the Sound option is silent.

## Build

Requires Xcode.

```sh
swift test               # unit tests and parity with the design prototype
scripts/build-app.sh     # build/Catcur.app, signed for this Mac only
scripts/measure.sh       # CPU, memory and frame time; the cat appears on screen
scripts/release.sh       # universal DMG; see the script for signing and notarization
```

`scripts/export-reference-poses.sh` regenerates the test fixture after `docs/design/source/catcur.js` changes.

## Release

Set the version in `Resources/Info.plist`, run `scripts/release.sh`, and attach the DMG to a GitHub release tagged `v<version>`. The website links to the latest release, so only the version number in `site/index.html` needs changing.

## Website

`site/` is the landing page and the playground, static files with no build step. Publish it with:

```sh
cf deploy site
```

`cloudflare.config.ts` holds the Worker name and the domain. To preview locally, run `python3 -m http.server -d site` and open `/playground.html`.

`site/cat-art.js` and `site/cat-brain.js` are a port of `Sources/CatcurCore`. `swift test` compares the two, so a change to the drawing or the behavior has to be made in both.

## Layout

- `Sources/CatcurCore/`: poses, drawing, behavior and gestures. No AppKit; time is passed in.
- `Sources/Catcur/`: windows, input, menu and settings.
- `site/`: the website.
- `Sources/CatcurCore/Tuning.swift`: every behavior threshold.

[Requirements](docs/requirements.md) and [design spec](docs/design/design-spec.md).
