# Mallow

Mallow is a placeholder name for a free, local-first baby tracker. It is for the
tired parent at 4am who wants to know when the last feed was, not another
account to create.

This repository holds both halves of the idea, built from one design system:

- **`site/`** — the marketing page: a sticky glass nav, a daylight hero, and
  one night-time section, "The Home Screen".
- **`app/`** — a working Android app (Flutter) that uses the same tokens, fonts
  and tone. Everything is stored on the phone. No account, no network, no
  analytics.

<p align="center">
  <img src="docs/web-desktop-day.png" width="49%" alt="Mallow marketing page, daylight hero at desktop width" />
  <img src="docs/web-desktop-night.png" width="49%" alt="Mallow marketing page, The Home Screen section at night" />
</p>

---

## Download the Android app

**Latest release:** [Mallow v1.0.0](https://github.com/prince-m2hgamerz/Mallow/releases/tag/v1.0.0)

| File | What it is |
| --- | --- |
| [`Mallow-1.0.0.apk`](https://github.com/prince-m2hgamerz/Mallow/releases/download/v1.0.0/Mallow-1.0.0.apk) | Signed release APK (universal), `app.mallow.baby`, version `1.0.0` (code `1`) |
| [`SHA256SUMS`](https://github.com/prince-m2hgamerz/Mallow/releases/download/v1.0.0/SHA256SUMS) | SHA-256 of the APK |

The same two files are committed under [`dist/`](dist/).

Verify the download before installing:

```bash
sha256sum -c SHA256SUMS
```

```powershell
Get-FileHash .\Mallow-1.0.0.apk -Algorithm SHA256
Get-Content .\SHA256SUMS
```

Android may ask you to allow installing unknown apps the first time you
sideload. Mallow is not on Google Play or the App Store; the store buttons on
the marketing page are visual placeholders.

### What the app does

| Tab | What you get |
| --- | --- |
| **Activity** | The home screen from the page: a dismissible AI intro card, a next-nap window (from 105–150 min after waking at 4 months), the latest feed, and quick-add cards for Sleep, Diaper (wet / soiled / both), Pump and Tummy time. |
| **History** | Every entry grouped by day, newest first, with a filter for each kind. Tap any entry to edit or delete it. |
| **Trends** | A plain 7-day bar chart for feeds, sleep, diapers, pump or tummy time, plus a daily average and honest stats such as the longest stretch or longest gap. |
| **Growth** | Weight, height and head size as tiles and a hand-drawn chart, with change since the previous reading and a list of measurements. |
| **Food** | A starting-solids readiness note, foods tried with the latest reaction and a common-allergen flag, and a safety note for any logged reaction. |

Logging is built for one hand: bottom sheets, pills and large tap targets.
Toasts say exactly what happened, e.g. "Feed logged: 120 mL."

<p align="center">
  <img src="docs/web-mobile-day.png" width="30%" alt="Mallow marketing page on a phone, daylight hero" />
  <img src="docs/web-mobile-night.png" width="30%" alt="Mallow marketing page on a phone, night section with pop-out card" />
  <img src="docs/app-activity.png" width="30%" alt="Mallow Android app, Activity tab" />
</p>

### Sample data

On very first launch the app seeds a fictional week for **Luz**, 4 months old,
with a caregiver "AP", so the Activity tab matches the phone on the marketing
page: a 120 mL feed 2h 10m ago, a 38m nap, a wet diaper, 90 mL pumped and 12m
of tummy time today. The seed is placed relative to the clock, so it reads the
same whenever you open it.

It is sample data for a placeholder name, not a real baby's record. To clear it:

- **Start fresh** (tap the avatar, top left) deletes every entry and the sample
  profile, then sets up your own baby.
- **Reset to sample data** brings Luz's demo week back.

### Privacy

- **No network code and no network permission.** The release APK requests no
  Android system permissions (the only entry is AndroidX's app-private
  `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`), and there is no `INTERNET`
  permission in the release manifest. (Debug builds get Flutter's usual
  `INTERNET` permission for hot reload; that manifest is not shipped.)
- **No analytics, ads, crash reporting or telemetry packages.** Dependencies are
  only `material_ui`, `shared_preferences` and `flutter_svg`.
- **Local storage only.** Entries and profile live in the app's private
  `SharedPreferences`. Android cloud backup and device-to-device transfer are
  disabled, so the data does not leave the phone that way either.
- Uninstalling the app deletes its data. There is no export yet, so starting
  fresh is permanent.

---

## Marketing page

The page is three parts and stops there: a sticky glass nav, the daylight hero,
and "The Home Screen" as night falls. As you scroll, the background crossfades
from paper to ink, the nav links switch to cream, a clock rail ticks along the
right edge (4:12am → 4:33am → 4:42am), and the Feed card pops out of the night
phone.

It is plain HTML, modern CSS and a small vanilla JS file. No frameworks, no
build step, no external requests: fonts are self-hosted (Figtree, Inter) and
every icon and doodle is original inline SVG.

Run it locally:

```bash
cd site
python -m http.server 4173
# open http://localhost:4173
```

Deploy by uploading the contents of [`site/`](site/) to any static host.

### Editing the page

`site/index.html` is generated from readable partials so the SVG doodle piles
stay out of the way:

```bash
python site-src/build_html.py
```

- `site-src/_sprite.html` — icon and doodle sprite symbols
- `site-src/_piles.html` — hero doodle piles
- `site-src/build_html.py` — assembles `site/index.html` around those partials

`site/styles.css`, `site/app.js` and `site/assets/` are edited directly.

### What was checked

Screenshots at 1440, 820, 390 and 360 px wide, including night scroll positions,
reduced-motion mode, no horizontal overflow, and no console or page errors.

---

## Build the Android app from source

Requirements: Flutter 3.50.3 (Dart 3.14.3), JDK 17, Android SDK.

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The APK is written to `app/build/app/outputs/flutter-apk/app-release.apk`.

### Tests

`flutter test` runs 54 tests:

- `test/format_test.dart` — calendar/age/duration formatting.
- `test/insights_test.dart` — nap windows, trends, growth deltas, food grouping
  and the sample week.
- `test/store_test.dart` — seeding, persistence round-trips, corrupt-data
  fallback, add/update/remove, AI card and nap dismissal, start fresh, reset.
- `test/widget_test.dart` — phone-size widget flows: tabs, logging every event
  kind, editing and deleting, AI card, growth validation, food reactions and
  allergens, trends filters, start fresh and a 320 px narrow smoke test.

### Release signing

Release builds read `app/android/key.properties` and sign with the Mallow
release keystore. Both files are gitignored and never committed:

```properties
storeFile=keystore/mallow-release.jks
storePassword=…
keyAlias=mallow
keyPassword=…
```

```bash
keytool -genkeypair -keystore app/android/keystore/mallow-release.jks \
  -storetype PKCS12 -alias mallow -keyalg RSA -keysize 4096 -validity 10000
```

If `key.properties` is missing, `flutter build apk --release` fails rather than
falling back to a debug key. Debug builds still work without it. The keystore
that signed `v1.0.0` is held locally by the maintainer; keep it safe, because
future updates to `app.mallow.baby` must be signed with the same key.

Before publishing, the APK was verified with `apksigner` and `aapt2` (v2 and v3
signatures valid, package `app.mallow.baby`, version `1.0.0`, no system
permissions, no `INTERNET`) and run on an Android 16 x86_64 emulator: all five
tabs, logging sheets, a logged feed, and persistence across force-stop.

### App icon and splash

The launcher mark is the same artwork as the web brand mark
(`app/assets/icons/mark.svg`). `app/tool/gen_android_icons.mjs` renders the
adaptive foreground, legacy and monochrome icons for every density into
`app/android/app/src/main/res/mipmap-*`. The splash is a vector drawable traced
from the same mark and sits on `#F6F7F4` paper. Previews are in
`app/tool/preview/`.

---

## Design system

Defined in [`design.md`](design.md) and mirrored in `app/lib/theme.dart`:

| Token | Value | Use |
| --- | --- | --- |
| `--ink` | `#1D1D1B` | Headlines, primary text, night background |
| `--ink-soft` | `#5A5B48` | Body copy |
| `--ink-muted` | `#55564B` | Eyebrows, second line of headlines |
| `--ink-faint` | `#76785E` | Captions |
| `--paper` | `#F6F7F4` | Page and app background |
| `--surface` | `#DBDBCF` | In-app cards |
| `--sunken` | `#E3E5D8` | Chips, nap pill |
| `--action` | `#45502B` | Olive in-app accents |
| `--accent` | `#FEE951` | Lemon — the only bright colour |

Figtree for display, Inter for body. Two-tone headlines, pill buttons,
hand-drawn outline doodles, no emoji, no gradients beyond paper-to-olive night,
no blue or pink. `prefers-reduced-motion` turns off the parallax, settle and
pop-out animations on the web; Android logs no motion beyond short fades.

## Project layout

```
Mallow/
├── design.md            design brief and tokens
├── site/                deployable static marketing page
│   ├── index.html       generated from site-src/
│   ├── styles.css
│   ├── app.js
│   └── assets/          favicon, Figtree + Inter woff2, licences
├── site-src/            page generator and SVG partials
├── app/                 Flutter Android app
│   ├── lib/             theme, store, insights, sheets, widgets, pages
│   ├── assets/          icons, doodles, fonts
│   ├── test/            unit and widget tests
│   ├── tool/            launcher icon renderer + previews
│   └── android/         Kotlin, manifest, resources, signing config
├── dist/                signed APK + SHA256SUMS
├── docs/                screenshots used in this README
└── .gitignore           ignores key.properties, keystore/, local.properties
```

## Credits and licences

- Figtree and Inter are used under the SIL Open Font License 1.1; licence
  texts are in `site/assets/fonts/` and `app/assets/fonts/`.
- All doodles, icons, the Mallow mark and the app screens are original SVG and
  code made for this project. No existing baby tracker's artwork was used.
- Sample data, "Luz" and "Mallow" itself are fictional placeholders.

---

## Sponsor & Support

<div align="center">
  <table>
    <tr>
      <td align="center">
        <h3>Support This Project</h3>
        <p>If you find <strong>Mallow</strong> helpful, consider supporting ongoing development!</p>
        <a href="https://paypal.me/m2hgamerz">
          <img src="https://img.shields.io/badge/Sponsor%20via%20PayPal-paypal.me%2Fm2hgamerz-00457C?style=for-the-badge&logo=paypal&logoColor=white" alt="Sponsor via PayPal" />
        </a>
      </td>
    </tr>
  </table>
</div>
