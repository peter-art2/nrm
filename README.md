# NRM

**NRM — Nyanyian Rohani Methodist for GMI Sola Gratia Sei Sengkol** (100% offline).

Offline-first Flutter app available as a standalone desktop/mobile Web PWA, Android APK, and Windows app.

## Web / PWA Build (GitHub Pages)

```powershell
flutter build web --release --no-web-resources-cdn --web-content-hash --base-href "/nrm/"
python scripts/build_sw.py
```

Deploy `build/web/` to the `gh-pages` branch and enable GitHub Pages on `gh-pages` / `(root)`.

## Scripts

- `scripts/generate_web_icons.py` — generates square PWA icons in `web/icons/` and `web/favicon.png`.
- `scripts/build_sw.py` — generates `build/web/sw.js` from `build/web/precache_manifest.json`.
