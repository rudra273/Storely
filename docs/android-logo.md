# Storely logo

The app icon is the **storefront with a scan mark on a Storely yellow tile**,
with a black and white awning (chosen 19 Dec 2026). It replaces the gold "Tinted · Alt B"
icon of 8 Dec 2026. The approved drawings are the three files in
[UI/logo-concepts/svg](../UI/logo-concepts/svg): light, dark and tinted. Every icon
file is built by [generate_icons.py](../assets/icon/generate_icons.py).

## Colours

| Part | Light (default) | Dark | Tinted (greyscale) |
| --- | --- | --- | --- |
| Tile | Yellow gradient `#FFD54A` → `#FFC21A` | Dark gradient `#2A2C33` → `#121317` | Grey gradient `#2B2B2B` → `#0A0A0A` |
| Storefront | Cream `#FFF1C2` | Dark grey `#3E4149` | `#4D4D4D` |
| Awning panels 1, 3, 5 | Ink `#16171B` | Yellow `#FFC21A` | `#FFFFFF` |
| Awning panels 2, 4 | White `#FFFFFF` | White `#FFFFFF` | `#8C8C8C` |
| Scan mark | Ink `#16171B` | Yellow `#FFC21A` | `#D9D9D9` |

The light and dark colours match the palette in `lib/theme/app_colors.dart`.

## Where each version is used

| File | Use |
| --- | --- |
| `assets/icon/android/storely.svg` / `.png` | Light icon, full bleed. Android legacy icon, web, Windows, welcome and login screens (light theme). |
| `assets/icon/android/background.svg` / `.png` | Android adaptive icon background (yellow gradient). |
| `assets/icon/android/foreground.svg` / `.png` | Android adaptive icon foreground (transparent storefront). |
| `assets/icon/apple/storefront.svg` / `.png` | iOS and macOS default appearance. |
| `assets/icon/apple/storefront-dark.svg` / `.png` | iOS dark appearance (transparent; iOS draws the dark tile). |
| `assets/icon/apple/storefront-tinted.svg` / `.png` | iOS tinted appearance (greyscale). |
| `assets/icon/android/splash-android12.svg` / `.png` | Android 12+ splash: on a yellow circle (`#FFC21A`) in light and dark mode. |
| `assets/icon/android/splash-legacy*.svg` / `.png` | Splash before Android 12, iOS and web: rounded light and dark tiles. |
| `assets/icon/app/storely-clear-dark.svg` / `.png` | Welcome and login screen logo in dark theme. |
| `assets/icon/storely.png` | 1254 px light icon for store listings. |
| `storelyweb/public/storely-icon.png`, `storely-icon-dark.png` | Web app logo in light and dark theme. The light one is also the browser tab icon. |

Splash backgrounds are white in light mode and `#0F1115` in dark mode.

The icon follows Apple's app-icon guidance: a full-bleed square canvas (the
system masks the corners), few large shapes, no thin lines, and no baked-in
shadows or highlights. Android 12+ shows only the centre circle of the splash
image, so the splash art is scaled to 80 %.

## Regenerating

Change the colours or shapes in `generate_icons.py`, not in the SVGs, then run:

```
python3 assets/icon/generate_icons.py
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

The script needs Pillow and Google Chrome (or Playwright's headless shell). It also
updates the web app logo when `storelyweb` sits beside this repo.

Reminder notifications use a simplified white storefront silhouette
(`ic_stat_reminder.xml`), so colour changes do not affect it.
