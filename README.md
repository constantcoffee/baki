# বাকি · baki

**The year, so far.** A native macOS menu bar clock for seeing how much of the year has passed.

Baki means “what remains” in Bengali. The clock leaves that part to you.

## What runs today

This is the Swift/AppKit starting point for baki, originally built as SubClock Native 2. The app still carries that name. It shows a week number and year progress, draws a square for each day, and lets you copy dates and change the display. It schedules the next visible time change and pauses the timer when the display sleeps. It needs no account or network.

The public build uses its own preferences domain. The installed prototype and the proposed designs differ. The current build uses system weeks, a whole percentage in the menu bar, and a static grid. The [design brief](DESIGN.md) proposes ISO weeks, two decimal places and an interactive calendar.

## Run locally

On an Apple silicon Mac running macOS 13 or later, install the Apple command line developer tools. From this directory, run

```sh
bash build.sh
open "SubClock Native.app"
```

The build script compiles for arm64, ad hoc signs the local app and runs the calendar and timer tests. Quit any earlier copy first to avoid two clocks. Click the menu bar item to customize or quit.

To verify AppKit startup and menu construction from a logged-in desktop, quit the running instance and run

```sh
"./SubClock Native.app/Contents/MacOS/SubClockNative" --smoke-test
```

## Design research

- [What to borrow for baki](DESIGN.md) links the references to decisions and edge cases.
- [Interaction rules](INTERACTION_RULES.md) is a reusable checklist for product reviews and coding agents.
