# বাকি · baki

**The year, so far.** A native macOS menu bar clock for seeing how much of the year has passed.

Baki means “what remains” in Bengali. The clock leaves that part to you.

## The first preview

The menu bar shows **Week 52 · 98.86%** on a late December evening. The percentage measures elapsed seconds in your local calendar year, truncated to hundredths. Weeks start on Monday and follow ISO numbering. Near New Year the panel includes the week’s year if it differs from the calendar year.

Click the clock to open the year. Each column runs Monday to Sunday. The outlined orange mark stays on today.

- Hover or drag across the grid to inspect dates at the current local time. Click to pin one.
- Use ↑ and ↓ for a day or ← and → for a week. Press Escape or choose Today to reset.
- Use Copy date or ⌘C for YYYY-MM-DD. Settings offers additional formats, menu bar controls and Quit.

The app uses AppKit and a one-shot timer. With the default settings and panel closed, it wakes for the next hundredth or midnight. It pauses on display sleep. No account or network access is needed.

## Run locally

On an Apple silicon Mac running macOS 13 or later, install the Apple command line developer tools. From this directory, run

```sh
bash build.sh
open "baki.app"
```

The build script compiles for arm64, ad hoc signs the local app and runs the calendar and timer tests. Quit any earlier copy first to avoid two clocks. This preview uses separate preferences from SubClock Native and leaves login items alone.

To verify AppKit startup and menu construction from a logged-in desktop, quit the running instance and run

```sh
"./baki.app/Contents/MacOS/baki" --smoke-test
```

## Design research

- [What to borrow for baki](DESIGN.md) links the references to decisions and edge cases.
- [Interaction rules](INTERACTION_RULES.md) is a reusable checklist for product reviews and coding agents.
