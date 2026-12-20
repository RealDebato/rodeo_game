# Release kit – Laser De-Tumbling 0.1.0 (alpha)

Everything both stores ask for, generated from the project. Step-by-step guides:

- **Google Play** → [android/README.md](android/README.md): alpha = *closed testing* track
- **Apple** → [ios/README.md](ios/README.md): alpha = *TestFlight* (needs a Mac for the build step)
- **itch.io** (free, no store account fee) → [itch/README.md](itch/README.md): signed APK download

```
release/
├── README.md                  this overview
├── privacy_policy/index.html  required by both stores – fill in the placeholders, host publicly
├── android/
│   ├── upload/                signed .aab for the Play Console (git-ignored)
│   ├── store_listing/         title, short + full description (en-US, de-DE)
│   ├── release_notes/         "What's new" for the release (en-US, de-DE)
│   └── graphics/              512 px icon, 1024×500 feature graphic, 1920×1080 screenshots
├── itch/                      630×500 cover + guide for the free APK download on itch.io
└── ios/
    ├── build_on_mac.sh        archive + sign + upload on the Mac
    ├── ExportOptions.plist    distribution settings for the script
    ├── testflight/            beta description, "what to test", review notes
    ├── app_store/             name, subtitle, promo text, description, keywords (en-US, de-DE)
    └── screenshots/           iPhone 6.9" (2868×1320) and iPad 13" (2752×2064)
```

The folder has a `.gdignore`, so Godot neither imports it nor packs it into the game.

## Before the first submission: fill these in

| What | Where |
|---|---|
| Developer name, postal address, contact e-mail | `privacy_policy/index.html` (`[PLACEHOLDER]`s, both language sections) |
| Public URL of the privacy policy | Play Console *App content*, App Store Connect *App Privacy* + TestFlight *Test Information* |
| Support / contact e-mail (shown publicly) | Play *Store settings*, TestFlight feedback e-mail, App Store *Support URL* page |
| Apple Team ID | `tools\export_ios_project.ps1 -TeamId …` (written into `export_presets.cfg` once) |

**Hosting the privacy policy:** any public web page works. Free options: GitHub Pages (a small
*public* repository containing only `index.html`; Pages for private repos needs a paid plan),
Google Sites, or your own website. Hosting your own site in Germany may also require an
*Impressum*.

## Suggested order

1. Fill in and publish the privacy policy (both stores need the URL).
2. **Android** (no Mac needed, bundle is ready): create the developer account → create the app →
   App content → store listing → internal test for yourself → closed test (alpha) with ≥ 12 testers.
3. **iOS**: enroll in the Apple Developer Program → register the bundle ID → create the app in App
   Store Connect → export the Xcode project on Windows → build and upload on a Mac → TestFlight
   internal testers → external testers (Beta App Review).
4. Collect feedback, fix, and ship new builds (raise the build numbers, see below).

## Every new build

| | Android | iOS |
|---|---|---|
| Visible version | `application/config/version` in `project.godot` (both stores, numbers only: `0.1.1`) | same |
| Build number (must increase) | `version/code` in **both** Android release presets of `export_presets.cfg` | `application/version` in the `iOS` preset |
| Build | `tools\build_android.ps1 -Release -Aab` | `tools\export_ios_project.ps1` → Mac: `bash build_on_mac.sh` |

## Regenerate the graphics

After visual changes to the game, or to the icon artwork in `tools/export_icons.gd`:

```powershell
powershell -ExecutionPolicy Bypass -File tools\capture_store_assets.ps1
```

It renders the icons (headless), then opens a game window per store size and captures real
gameplay (don't click into the window while it runs). iPad screenshots are rendered at half size
and upscaled 2×, because Windows limits a window to the monitor's height.

## Known limitations of this alpha

- **Never run on iOS yet.** The iOS export was checked on Windows (valid Xcode project, icons, plist,
  privacy manifest); the first TestFlight build is the device test.
- Android device test of milestone 4 and the levels is still open (see README roadmap); the
  closed test covers it.
- No audio. Debris models are placeholders. The Play description has an "ALPHA VERSION" paragraph
  (remove it for production); the App Store description deliberately has none, because Apple
  rejects "beta"/"alpha" wording there. The alpha note lives in the TestFlight texts instead.
