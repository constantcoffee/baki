# baki · The year, so far

Design proposal · December 2026

The clock answers one question at a glance. How much of this year has passed? Someone who never opens the panel should still get the whole benefit.

## What the references suggest

[Spotted in Prod](https://www.spottedinprod.com/) separates its Popular apps carousel from community favorites and usage. The favorites list in this review opened with [untitled], Family, Flighty, Retro and Cosmos. The observations below come from the collections, clip labels, sampled visuals and product documentation. Design choices and test targets are proposals for baki. The ranking alone does not explain why someone liked an app.

| Reference | Interaction worth studying | Decision for baki |
| --- | --- | --- |
| [Flighty · Live Activities](https://flighty.com/help/live-activities-widgets) | Progress stays visible outside the full app. | The menu bar always shows live time, even during inspection. |
| [Lumy · Mini scrollbar](https://www.spottedinprod.com/apps/lumy/497) and [Family · Price charts](https://www.spottedinprod.com/apps/family/76) | A small navigation surface and a chart both give position meaning. | Let the grid itself handle exploration. Avoid adding a separate timeline underneath. |
| [Any Distance · Stats](https://www.spottedinprod.com/apps/anydistance/4) and [Cash App · chart](https://www.spottedinprod.com/apps/cashapp/43) | Both clips pair a chart with scrubbing. | Drag for a temporary preview. Keep the readout in one place as the pointer moves. |
| [Retro · weekly journal](https://retro.app/ethos) and [Retrospective](https://www.spottedinprod.com/apps/retro/217) | A familiar weekly unit organizes a larger story. | Align each column to Monday through Sunday. Keep partial weeks at the edges. |
| [Bump · Scratch map](https://www.spottedinprod.com/apps/bump/40) | A physical reveal makes an abstract record tangible. | Let completed dates accumulate ink. The clock fills itself without any obligations or streaks. |
| [Family · Star actions](https://family.co/support/star-tokens-and-collectibles) | Actions live on the item they affect. | Offer Copy Date beside the inspected day, by context menu and with Command-C. |
| [Clocks · Picker tray](https://www.spottedinprod.com/apps/clocks/333), [One Year · Mode switcher](https://www.spottedinprod.com/apps/oneyear/120) and [untitled · Cover picker](https://www.spottedinprod.com/apps/untitled/534) | Appearance choices have a visual subject. | Preview a style on the actual date and percentage. Escape restores the original. |
| [One Year · Drag to plant](https://www.spottedinprod.com/apps/oneyear/129) and [Retro · Postcard](https://www.spottedinprod.com/apps/retro/547) | Expressive gestures fit an intentional act. | Reserve a Bengali date stamp for an optional click on the wordmark. No annual replay on open. |

## Next prototype

**Glance.** Use “Week 52 · 98.84%” as the reference layout. The percentage comes first in the visual hierarchy. Keep the week optional and use tabular digits. Let the date and year percentage follow the local Gregorian year. Label the ISO week-year in the expanded view whenever it differs. For example, January 1, 2027 belongs to week 53 of 2026.

**Open.** Show a warm ivory surface, ink type, a small বাকি stamp and lowercase baki wordmark. Put the year percentage above the grid. Give today a vermilion mark and an outline so it remains distinct in grayscale. Use real calendar weeks, including a possible 54th column. Keep the week and day secondary. Omit countdowns, streaks and idle animation.

**Explore.** The live marker remains fixed. The whole plot is a continuous target with gaps assigned to the nearest date. Hover shows a hollow cursor and a stable date readout. Drag from today to inspect other dates at the same local time of day. Label the preview time, clamp nonexistent local times forward within that date, and use the first occurrence of repeated times. Release or leave to return to live. A click without dragging pins the readout until Today, Escape or dismissal. Up and down move one day. Left and right move one week. Announce the selected date and percentage as one accessible value.

**Personalize.** Optionally switch the panel between Latin and Bengali figures. Show a preview before saving the choice. Preserve the original date, scale and selection. Right-clicking a date offers the same action as the visible copy control. Confirm in place after a successful copy.

## Release checks

- Compare January 1, February 29, December 31, both daylight-saving transitions, a time-zone change and wake from sleep. Include 2012 for a Monday-first leap year starting Sunday.
- Truncate the live percentage so 100% never appears prematurely. Use elapsed seconds divided by the actual span of the local calendar year. Schedule the next displayed hundredth, roughly every 53 minutes, or an earlier visible change.
- Sweep the grid in both directions, leave during a drag, press Escape mid-preview and reopen. The menu bar always stays live.
- Try monochrome, keyboard only, VoiceOver, Reduce Motion and the smallest supported menu bar. Ensure a missed day can be adjusted precisely.
- Compare the closed panel with the old version in Activity Monitor. A closed panel should produce no continuous frame updates.

## Prototype order

Start with the quiet menu bar and calendar. Test an ordinary pointer against a magnified week strip on hover. Keep magnification only if it helps people acquire a small target without hiding neighboring dates. Explore a print-inspired Bengali treatment after the basic inspection flow succeeds.
