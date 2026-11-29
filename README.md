<img src="assets/icon.svg" width="64" height="64" alt="">

# Reevu

A bullet journal for slow attention, for iPhone, iPad and Mac.
Write it down. Read it back. Do it again.

**[reevu.bnapier.dev](https://reevu.bnapier.dev)**

- **Today.** The day's tasks, events and notes, and a handwritten note at the
  end of the day. Swipe to change day.
- **This month, Future log, Week.** Every day of the month on one page, the next
  six months at a glance, and the week beside it on a wide screen.
- **Habits.** One square per day. Tap to fill it.
- **Index.** Your own lists: books, films, gifts, anything.
- **Paper, Light, Dark.** Three looks.
- **Private.** Saved on your device and synced through your own iCloud. No
  account, no server of ours.

Bullets: `•` task, `×` done, `—` note, `○` event, `›` moved to another day.
Tap a task to finish it. Hold any line to mark it important, highlight it,
move it to tomorrow or next month, or delete it. ⌘N writes a new entry.

The layout grows with the window: one column with tabs under 1024 points wide,
a side list from 1024, and the week panel from 1280.

## Build from source

You need Xcode 26 or later, [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`) and an Apple Development certificate.

```sh
./scripts/build.sh          # Mac: build, install to /Applications, launch
./scripts/build.sh ios      # iPhone Simulator
./scripts/build.sh ipad     # iPad Simulator
```

iCloud sync needs a signing profile, which Xcode downloads for you once you
sign in to Xcode (Settings > Accounts). Until then, build without sync:

```sh
NO_ICLOUD=1 ./scripts/build.sh
```

On first run the script writes your Team ID to `Config/Local.xcconfig`, which
is not committed. The Xcode project is generated from `project.yml`. Edit that,
not the project.

## Website

[reevu.bnapier.dev](https://reevu.bnapier.dev) is the plain HTML in `site/`,
hosted on Vercel (project `reevue`). There is no build step: open
`site/index.html` to preview it. To publish a change:

```sh
cd site && vercel deploy --prod
```

## Code

- `Reevu/App`: app start, window layout, which page is open
- `Reevu/Model`: the journal data (SwiftData, synced with iCloud) and days
- `Reevu/Theme`: the three color themes and the fonts
- `Reevu/UI`: bullets, rules, labels, tab bar, side list, week panel
- `Reevu/Screens`: Today, Month, Future, Week, Habits, Index, and the sheets

Fonts: [Manrope](https://github.com/googlefonts/manrope) and
[Caveat](https://github.com/googlefonts/caveat), both under the SIL Open Font
License (see `Reevu/Fonts`).

## License

MIT. See [LICENSE](LICENSE). The fonts keep their own license, the SIL Open
Font License.
