<h1><img src="screenshots/wordmark.svg" width="53" alt="বাকি"> baki</h1>

**The year, so far.** A native macOS menu bar clock for seeing how much of the year has passed.

বাকি (baki) means “what remains” in Bengali. Click the percentage to see how much of the year is left.

<p align="center">
  <a href="screenshots/grid-inversion.mp4"><img src="screenshots/grid-inversion.gif" width="426" alt="The grid flips from 64% so far in indigo to 36% left in madder. Today stays in place."></a>
</p>
<p align="center"><a href="screenshots/grid-inversion.mp4">Watch the four-second video</a></p>

Baki’s default palette, **নীল · Neel**, takes its name from the Bengali word for blue. Indigo marks the days behind you. Madder marks the days ahead. A brief bloom of color crosses the grid as you switch views, then settles into a single shade for each group.

<p align="center">
  <img src="screenshots/baki-light.png" width="48%" alt="Light appearance showing 98% elapsed, with the time beside the date">
  <img src="screenshots/baki-dark.png" width="48%" alt="Dark appearance showing 2% remaining, with the panel clock hidden">
</p>

## Explore the year

Hover over a date to enlarge its week. **Click a date** to pin it and see how far it is from today. To see that distance as you hover, turn on the clock with the curved arrow beside Copy date.

**Drag from one date to another** to count the calendar days between them. Release to keep the range. You can also click and drag in the enlarged week.

<p align="center">
  <img src="screenshots/pinned-date.png" width="48%" alt="November 14 is pinned, 43 days before December 27. Its week is enlarged below the grid.">
  <img src="screenshots/date-range.png" width="48%" alt="A highlighted range from November 14 to December 11 shows the dates are 27 days apart.">
</p>

Use ↑ and ↓ to move the pinned date or range endpoint by a day, or ← and → to move it by a week. Press Escape or choose Today to return to the live view.

## Using baki

The menu bar shows **Week 52 · 98%** on a late December evening. The percentage measures elapsed seconds in your local calendar year, displayed as completed whole percentage points by default. Weeks start on Monday and follow ISO numbering. When the ISO week belongs to another year, the panel names it. For example, January 1, 2027 falls in **Week 53 of 2026**.

Click the menu bar clock to open the year. Each column runs Monday to Sunday. The outlined date marker stays on today in the live view and follows the reference date when exploring other years.

- Click anywhere on the percentage or its label to switch between **so far** and **left**. You can also double-click the year or press R. The menu bar stays on elapsed time, and reopening the panel restores **so far**.
- Hover over the percentage for two decimal places. The two figures add up to 100% at the selected precision.
- In the gear menu, turn off **Use Neel colors** for the original ink and vermilion palette. Baki remembers your choice. Both palettes follow macOS appearance changes, including Auto.
- The gear menu lets you select zero, one or two decimal places under Year percentage. Use **Show time in panel** to show or hide the clock beside the date without changing the menu bar.
- Scroll or press Page Up or Page Down to explore another year. February 29 moves to February 28 and returns in leap years. The menu bar stays live.
- At local midnight on January 1, an open live panel clears the grid in a short cascade. There is no notification or replay. Reduce Motion skips the cascade and the flip animation.
- Use Copy date or ⌘C for YYYY-MM-DD. Settings offers additional formats, menu bar controls and Quit.

The app uses AppKit and a one-shot timer. With the default settings and panel closed, it wakes for the next percentage point or midnight. It pauses on display sleep. No account or network access is needed.

## Run locally

You'll need an **Apple silicon Mac running macOS 13 or later**. If you don't have the Xcode Command Line Tools, run `xcode-select --install` in Terminal first.

Quit any running copy of baki, then run these commands in Terminal.

```sh
git clone https://github.com/constantcoffee/baki.git
cd baki
bash build.sh && open baki.app
```

Look for the week and year percentage in your menu bar. Click them to open the calendar.

<details>
<summary>Build details and optional smoke test</summary>

The build script compiles and signs the app locally, then runs the built-in tests. To check that the panel and menus open correctly, quit baki and run this from the project folder.

```sh
./baki.app/Contents/MacOS/baki --smoke-test
```

</details>

The shared calendar engine runs on Linux and macOS with Swift 6. See [development and testing](AGENTS.md) for the package tests and Apple platform checks.

## Inside the icon

<img src="screenshots/baki-icon.png" width="128" alt="An ivory বাকি wordmark on indigo, with seven marks below it.">

The icon and calendar share a hand-drawn বাকি wordmark. Seven marks beneath it stand for a week. The little vermilion diamond reappears in the [disk image](packaging/README.md), woven into a border of 365 stitches.

## Acknowledgements

Thank you to **Leon Do** and **Randy M. Daniel** for [SubClock](https://betalist.com/startups/subclock), the Mac menu bar clock that inspired baki. SubClock made the menu bar feel personal by letting you choose which parts of the date and time to show and which typeface to use.

Leon & Randy, please give me a shout if you want me to take this down or adjust anything at all!

SubClock © 2020 Leon Do. All rights reserved.

## Design research

- [What to borrow for baki](DESIGN.md) links the references to decisions and edge cases.
- [Interaction rules](INTERACTION_RULES.md) is a reusable checklist for product reviews and coding agents.
