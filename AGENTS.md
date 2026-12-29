# Working on baki

Start with [README.md](README.md), [DESIGN.md](DESIGN.md) and
[INTERACTION_RULES.md](INTERACTION_RULES.md). Keep the app offline and useful
at a glance. Preserve the Bengali wordmark, Neel default, optional original
palette, light and dark appearances, and Reduce Motion behavior.

## Code map

- `Packages/BakiCore` is a Swift 6 package for Linux, macOS and iOS. Keep it
  Foundation-only. Share its calendar math with any future WidgetKit target.
  Pass an explicit calendar and date in tests. Use local Gregorian years,
  Monday-first ISO weeks and calendar days for date ranges. Percentages use
  elapsed seconds, with “so far” and “left” adding to 100 at each precision.
- `main.swift` owns the menu bar, preferences and wake scheduling.
  `Almanac.swift` draws the AppKit panel and handles input. Keep animation,
  system preferences and application lifecycle out of BakiCore.
- `Wordmark.swift` supplies the artwork for the app and `Icon.swift`.
  See [packaging](packaging/README.md) for disk images.

## Verification

From the repository root on Linux or macOS with Swift 6 or later:

```sh
swift --version
swift test --package-path Packages/BakiCore
```

There are no external package dependencies. If Swift is missing, use the
[Swift installation guide](https://www.swift.org/install/linux/) during
environment setup. No app credentials or signing keys are needed.

On Apple silicon run `bash build.sh`. It compiles the same core sources
directly with Command Line Tools, signs the preview locally and runs
self-tests. With a Mac desktop and other copies closed, run
`./baki.app/Contents/MacOS/baki --smoke-test` for panel and menu interactions.
For layout changes check both appearances, the optional clock, decimal
precision and the longer week label on January 1, 2027.

GitHub Actions checks Linux and macOS, including an iOS Simulator SDK
type-check of the core. In a Linux cloud session report which checks ran
locally and which still need Apple hardware or CI. Keep local notes, build
products and credentials out of commits.
