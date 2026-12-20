# Publishing on Google Play

Moved: the complete store release kit (bundle, listing texts, graphics, Play Console answers and
step-by-step guide) lives in [release/](../release/README.md):

- Google Play: [release/android/README.md](../release/android/README.md)
- Apple App Store / TestFlight: [release/ios/README.md](../release/ios/README.md)

Short version:

```powershell
powershell -ExecutionPolicy Bypass -File tools\create_release_keystore.ps1   # once, back it up
powershell -ExecutionPolicy Bypass -File tools\build_android.ps1 -Release -Aab   # Play bundle
powershell -ExecutionPolicy Bypass -File tools\build_android.ps1 -Release        # APK to share
```

Google Play only accepts the `.aab`; the release APK is for direct sharing (sideloading). Every
upload needs a higher `version/code` in `export_presets.cfg`. Installing a release build on a phone
that has the debug build fails ("signatures don't match"): uninstall the debug app first.
