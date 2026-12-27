# Mallow — Android app

Flutter source for the Mallow Android app. See the [root README](../README.md)
for the download, privacy notes, release signing and test details.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release   # needs android/key.properties + the Mallow keystore
```

- `lib/` — theme, local store, insights, pages, sheets and shared widgets
- `assets/` — original SVG icons/doodles and the Figtree/Inter fonts
- `android/` — manifest, adaptive icon and splash resources, signing config
- `tool/` — launcher icon renderer and previews
- `test/` — unit and phone-size widget tests
