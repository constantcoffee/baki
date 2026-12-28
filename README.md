# বাকি · baki

**The year, so far.** A native macOS menu bar clock for seeing how much of the year has passed.

Baki means “what remains” in Bengali. The clock leaves that part to you.

<p align="center">
  <a href="screenshots/grid-inversion.mp4"><img src="screenshots/grid-inversion.gif" width="426" alt="baki switches from 64% elapsed to 36% remaining. The grid reverses around the orange date marker."></a>
</p>
<p align="center">Double-click the percentage to flip the year. <a href="screenshots/grid-inversion.mp4">Watch the four-second video</a></p>

<p align="center">
  <img src="screenshots/baki-light.png" width="48%" alt="Light appearance showing 98% elapsed, with the time beside the date">
  <img src="screenshots/baki-dark.png" width="48%" alt="Dark appearance showing 2% remaining, with the panel clock hidden">
</p>

## Time Travel

Click **Time Travel**, press **T**, or hold **Option** while hovering over the grid. See how far a date is from today in local calendar days. Exact multiples of seven days from two weeks onward appear as weeks. Click a day to pin it and use the arrow keys to explore. Escape returns to the live view.

<p align="center"><img src="screenshots/time-travel.png" width="426" alt="Time Travel highlights a date 43 days ago and enlarges the chosen week."></p>

## Using baki

The menu bar shows **Week 52 · 98%** on a late December evening. The percentage measures elapsed seconds in your local calendar year, displayed as completed whole percentage points by default. Weeks start on Monday and follow ISO numbering. When the ISO week belongs to another year, the panel names it. For example, January 1, 2027 falls in **Week 53 of 2026**.

Click the clock to open the year. Each column runs Monday to Sunday. The outlined orange mark stays on today in the live view and follows the reference date when exploring other years.

- Hover over the percentage for two decimal places. The remaining percentage appears in vermilion. Reopening the panel restores elapsed time.
- Double-click the heading or percentage, or press R, to highlight the remaining part of the year. The two figures add up to 100% at the selected precision. The menu bar always shows elapsed time.
- The gear menu lets you select zero, one or two decimal places under Year percentage. Use **Show time in panel** to show or hide the clock beside the date without changing the menu bar. The panel follows macOS appearance changes, including Auto.
- Hover or drag across the grid to inspect dates at the current local time. Click to pin one. The enlarged week beneath the grid offers seven larger targets.
- Hold a day for 350 ms, then drag to measure the gap in calendar days. Release to keep the range. Arrow keys adjust the endpoint.
- Scroll or press Page Up or Page Down to explore another year. February 29 moves to February 28 and returns in leap years. The menu bar stays live.
- At local midnight on January 1, an open live panel clears the grid in a short cascade. There is no notification or replay. Reduce Motion skips the cascade and the flip animation.
- Use ↑ and ↓ for a day or ← and → for a week. Press Escape or choose Today to reset.
- Use Copy date or ⌘C for YYYY-MM-DD. Settings offers additional formats, menu bar controls and Quit.

The app uses AppKit and a one-shot timer. With the default settings and panel closed, it wakes for the next percentage point or midnight. It pauses on display sleep. No account or network access is needed.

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
