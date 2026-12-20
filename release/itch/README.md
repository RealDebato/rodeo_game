# itch.io – free alpha download

| File | Use |
|---|---|
| `cover_630x500.png` | *Cover image* (itch.io's recommended size) |
| `../android/upload/laser_detumbling-0.1.0.apk` | The download – tick the **Android** platform box (git-ignored; rebuild with `tools\build_android.ps1 -Release`) |
| `../android/store_listing/en-US/*.txt` | Short description and page description |
| `../android/graphics/screenshots/*.png` | Screenshots |

Project settings: kind **Downloadable**, release status **In development**, pricing **No payments**
(or *Donate*), genre *Simulation*. For a closed alpha set visibility to **Restricted** and share
the link; **Public** makes it findable.

Add install instructions to the page: *download the APK on the phone → allow "Install unknown apps"
for the browser when asked → open the file*. The APK is arm64 only (practically all phones since
~2017). A later Google Play version cannot update an itch.io install (Play re-signs the app), so
testers will have to uninstall first and lose their local highscores.

Regenerate the cover with `tools\capture_store_assets.ps1` (or only the cover:
`godot --path . --resolution 1260x1000 -s res://tools/capture_store_screenshots.gd -- --cover=release/itch/cover_630x500.png --graphic-size=630x500`).
