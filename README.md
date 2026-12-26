<img src="icon.png" width="128" alt="Record Area icon">

# Record Area

A small Mac menu bar app. It draws green lines on your screen around the part that OBS records, so you can see where the
recording area starts and ends. The lines are just outside that part, so they are not in your video.

Built with Claude Code by [Vasko](https://www.youtube.com/@vaskodev). The whole story is in the video:
[Claude Built Me a Mac App in 48 Seconds](https://youtu.be/USPqmhzDp6c).

## What it does

- Finds all your displays, and each one has its own size and position.
- Sizes for 16:9, vertical and square video, or your own size in pixels.
- Shows the position and size to type in OBS.
- Mouse clicks go through the lines, and they stay on top on every desktop.

It needs **macOS 14 or newer**, and it runs on Apple chips and Intel.

## Run it

**Build it yourself (no warning from macOS).** You need Apple's command line tools. If you don't have them, run
`xcode-select --install` first.

```bash
./build.sh
```

This builds the app and puts it in your Applications folder.

**Or download the DMG** from the [Releases](../../releases) page and drag the app to Applications. macOS will not open it
the first time. Click **Done**, go to System Settings → Privacy & Security, scroll down and click **Open Anyway**.

## Is it safe?

Don't take my word for it. The code is three short Swift files. Ask your AI to read them, check that everything is fine, and
build the app for you.

The app doesn't use the internet, doesn't read your files and doesn't record your screen. It only draws thin windows and
saves your settings.

## Files

| File | What is in it |
|---|---|
| `main.swift` | the start, the menu bar icon and the lines |
| `Model.swift` | displays, sizes and the arithmetic |
| `Panel.swift` | the panel |
| `build.sh` | builds and installs the app |
| `dmg.sh` | makes the DMG |
| `icon.py`, `icon.png` | the icon |

## Licence

MIT
