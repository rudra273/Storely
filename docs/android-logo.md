# Storely logo

The app icon is the **yellow storefront on a gold tile** (chosen 8 Dec 2026,
Figma "Tinted · Alt B"). The design source is the Figma file
[Storely — App Logo](https://www.figma.com/design/QdrW8oSOgkbsqZWuxzJroA). The
repo master is [storely.svg](../assets/icon/android/storely.svg).

## Colours

| Part | Default | Dark | Clear (dark), in-app only |
| --- | --- | --- | --- |
| Tile | Gold gradient `#F2B630` → `#D99A12` | Dark gradient `#2C2C2E` → `#1A1A1C` | Grey gradient `#3A3A3C` → `#242426` |
| Storefront | Cream `#FFF0B8` | Cream `#FFF0B8` | White 30 % |
| Awning panels 1, 3, 5 | Sunshine `#FFD740` | Sunshine `#FFD740` | White 52 % |
| Awning panels 2, 4 | White `#FFFFFF` | White `#FFFFFF` | White 80 % |
| Scan mark | Gold `#D99A12` | Gold `#D99A12` | White 90 % |

No brown or terracotta anywhere in the logo. Gold on cream is 2.15 : 1, so the
scan mark stays readable. The Dark icon uses the same shop colours as the
default; only the tile changes.

## Where each version is used

| File | Use |
| --- | --- |
| `assets/icon/android/storely.svg` / `.png` | Default icon, full bleed. Android legacy icon, web, Windows, welcome screen (light theme). |
| `assets/icon/android/background.svg` / `.png` | Android adaptive icon background (gold gradient). |
| `assets/icon/android/foreground.svg` / `.png` | Android adaptive icon foreground (transparent storefront). |
| `assets/icon/apple/storefront.svg` / `.png` | iOS and macOS default appearance. |
| `assets/icon/apple/storefront-dark.svg` / `.png` | iOS dark appearance (transparent; iOS draws the dark tile). |
| `assets/icon/apple/storefront-tinted.svg` / `.png` | iOS tinted appearance (greyscale). |
| `assets/icon/android/splash-android12.svg` / `.png` | Android 12+ splash: on a gold circle (`#E6A821`) in light mode, dark circle (`#2C2C2E`) in dark mode. |
| `assets/icon/android/splash-legacy*.svg` / `.png` | Splash before Android 12, iOS and web: rounded Default and Dark tiles. |
| `assets/icon/app/storely-clear-dark.svg` / `.png` | Welcome screen logo in dark theme. |

Splash backgrounds are white in light mode and `#1C1C1E` in dark mode.

The icon follows Apple's app-icon guidance: a full-bleed square canvas (the
system masks the corners), few large shapes, no thin lines, and no baked-in
shadows or highlights. Android 12+ shows only the centre circle of the splash
image, so the splash art is scaled to 80 %.

## Regenerating

The PNGs are 1024 × 1024 renders of the SVGs. After changing an SVG, render it
(for example with headless Chrome at device scale 1 and a transparent default
background), then run:

```
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Reminder notifications use a simplified white storefront silhouette
(`ic_stat_reminder.xml`), so colour changes do not affect it.
