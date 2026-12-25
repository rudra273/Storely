# Design files

| Folder | What it is |
|---|---|
| [claude-designs/02-design-profile.md](claude-designs/02-design-profile.md) | The design guide behind `lib/theme/`: colour, type, spacing, components |
| [claude-designs/storely-ai-logo.svg](claude-designs/storely-ai-logo.svg) | The Storely AI mark |
| [logo-concepts](logo-concepts) | The approved app logo. See [the logo guide](../docs/android-logo.md) |
| [image-style](image-style) | 3D icons, banners, Biller and business cards, with their originals in `sheets/` |

The app's own copies are in `assets/pictures/`. The `build_*.py` scripts in `image-style`
make them from the originals; run `build_sheets.py` before `build_dark.py`.

Delete a mockup once it is built. Git history keeps it.
