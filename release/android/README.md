# Google Play – alpha release

Everything Google Play asks for, plus where to paste it. For the order of work across both stores see
[../README.md](../README.md).

## What is in this folder

| Path | Use in the Play Console |
|---|---|
| `upload/laser_detumbling-0.1.0-1.aab` | The signed app bundle → *Testing → Closed testing → Create release* (git-ignored, rebuild with the command below) |
| `store_listing/<lang>/title.txt` | *Store presence → Main store listing → App name* (≤ 30 characters) |
| `store_listing/<lang>/short_description.txt` | *Short description* (≤ 80) |
| `store_listing/<lang>/full_description.txt` | *Full description* (≤ 4000) |
| `release_notes/<lang>.txt` | *Release notes* of a release (≤ 500) |
| `graphics/icon_512.png` | *App icon* (512 × 512, no alpha) |
| `graphics/feature_graphic_1024x500.png` | *Feature graphic* (required) |
| `graphics/screenshots/*.png` | *Phone screenshots* (1920 × 1080; 2–8 allowed, 4+ needed for featuring). The same files work for *7-inch* and *10-inch tablet* screenshots |
| `../privacy_policy/index.html` | Host it publicly → *Policy → App content → Privacy policy* |

`en-US` is the default language; `de-DE` is an optional translation (*Store listing → Manage
translations → Add German*).

## Build

The release key (`%USERPROFILE%\.laser-detumbling\release.keystore`) already exists. **Back up that
folder** (password manager or offline drive). If Play App Signing is on (the default), losing it
only means requesting an upload-key reset, but it still costs days.

```powershell
powershell -ExecutionPolicy Bypass -File tools\build_android.ps1 -Release -Aab
Copy-Item build\android\laser_detumbling-release.aab release\android\upload\laser_detumbling-<version>-<code>.aab
```

**Every upload needs a higher version code.** Before the next build, increase `version/code` in
**both** Android release presets in `export_presets.cfg` (1 → 2 → 3 …). The visible version name comes
from `application/config/version` in `project.godot` (currently `0.1.0`).

## 1. One-time: developer account

1. Register at <https://play.google.com/console/signup>: one-time fee of 25 USD, identity
   verification with an official ID, and a verified phone number and e-mail address. Choose
   **Personal** (you as a private person) or **Organization** (needs a D-U-N-S number for the
   company).
2. **New personal accounts** have to run a **closed test with at least 12 testers who stay opted in
   for 14 days in a row** before they can apply for production access. That fits an alpha
   anyway: the closed test *is* the alpha. Organization accounts don't have this rule.
3. EU Digital Services Act: the Console asks whether you are a **trader**. If you declare trader
   status, your address and phone number are shown publicly on the store page. A free hobby game
   without monetisation is usually *not* a trader, but decide this yourself or get advice.

## 2. Create the app

*All apps → Create app*:

| Field | Value |
|---|---|
| App name | Laser De-Tumbling |
| Default language | English (United States) – en-US |
| App or game | Game |
| Free or paid | Free (can't be changed to paid later) |
| Declarations | Accept Developer Program Policies and US export laws |

When the first bundle is uploaded, Play asks about **Play App Signing**: accept the default
(Google-generated app signing key). Your keystore then serves as the *upload key*. The package
name `com.rodeogames.laserdetumbling` is fixed from that moment on.

## 3. App content (*Policy → App content*)

| Section | Answer |
|---|---|
| Privacy policy | URL of the hosted `privacy_policy/index.html` |
| Ads | **No**, my app does not contain ads |
| App access | **All functionality is available without special access** |
| Content rating | Start the IARC questionnaire: e-mail, category **Game**. Violence: **No** (only an unmanned rocket stage can explode, no characters). Fear, sexuality, language, controlled substances, gambling: **No**. Users interact / share content / share location: **No**. Digital purchases: **No**. Expected result: PEGI 3 / USK 0 / ESRB Everyone |
| Target audience | **13–15, 16–17, 18+** (leave under-13 groups unticked: otherwise the Families Policy applies, with extra requirements and review). "Could appeal to children": No |
| Data safety | Collects or shares any required user data types? **No**. The form then completes as *No data collected / No data shared*. Settings and highscores stay on the device and never leave it, so they don't count as collected |
| Advertising ID | **No**, the app doesn't use an advertising ID |
| Government app / Financial features / Health / News / COVID-19 | No / None |

## 4. Store listing (*Grow users → Store presence → Main store listing*)

Paste the texts from `store_listing/en-US/` and upload `graphics/`. Then *Store settings*:

- App category: **Game → Simulation**; tags e.g. *Simulation*, *Space*, *Physics*
- Contact details: e-mail is required and shown publicly (use a dedicated address); website optional

## 5. Alpha = closed testing

1. *Test and release → Testing → Closed testing*: the default track is named **Alpha**. Open it
   → *Countries / regions*: add your countries (e.g. all of them).
2. *Testers*: create an e-mail list with your testers' **Google account** addresses (at least 12
   for the production rule), or use a Google Group. Copy the **opt-in link** from the same page.
3. *Create new release* → upload the `.aab` → paste `release_notes/` → *Next* → *Save* → *Send for
   review*. The first review usually takes a few hours to a few days.
4. After approval, send the opt-in link: testers open it, accept, and install from Play.
   Installing can take a few hours after approval.
5. Optional, faster: *Internal testing* (up to 100 testers, available within minutes, no 14-day
   count). Use it for your own smoke test first.

**Pre-launch report** (*Testing → Pre-launch report*): Google runs every build on real devices.
Check it for crashes and screenshot problems before you widen the test.

## 6. Later: production

After the 14 days with 12+ testers, *Dashboard → Apply for production* (a short questionnaire about
the test), then *Production → Create release* with the same or a newer bundle.

## Checks done for this build (2026-12-20)

- Target SDK 36 (Godot 4.7.2); Play requires the current level for new apps. arm64-v8a + armeabi-v7a;
  16 KB page size compatible engine build.
- No permissions requested (`permissions/*` all off; sensors need none); cloud backup disabled.
- Adaptive launcher icon with background, foreground and monochrome (themed icon) layers.
- Version name 0.1.0, version code 1.
