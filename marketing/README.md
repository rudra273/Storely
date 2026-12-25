# Storely marketing images

## Google Play (`play-store/`)

| File | Play field | Size |
|---|---|---|
| `icon-512.png` | App icon | 512 × 512 |
| `feature-graphic-1024x500.png` | Feature graphic | 1024 × 500 |
| `phone-screenshots/1-…8-….png` | Phone screenshots, in this order | 1080 × 1920 |

The screenshots are the app's real screens, taken on 26 Dec 2026 (version 1.1.0) on an
emulator. The shop, customers, bills and GSTIN are made up, and no AI service was called:
the spoken items, the Analyst's sentence and the supplier bill are sample replies.
Upload them only with 1.1.0 or later, because they show Storely AI.

The text is in `play-store/listing.md`. The AI version (text and banner) is in
`play-store/ai-release/` and is only for the release built with `STORELY_AI=true` (1.1.0).

## Prompt for another image AI (feature graphic)

Attach `icon-512.png`, `phone-screenshots/2-voice-bill.png` and
`phone-screenshots/3-invoice.png`, then paste:

> Design a Google Play feature graphic, exactly 1024 × 500 pixels, landscape, PNG
> without transparency, for "Storely", a billing and stock app for Indian shop owners.
>
> Background: warm yellow gradient, #FFD54A at the top to #FFC21A at the bottom, with a
> very subtle flat pattern of shop shelves in a slightly darker yellow. Text and phone
> frames in near-black #16171B. White and cream #FFF1C2 as the only other colours.
>
> Left half: the attached app icon, unchanged, beside the word "Storely" in a bold modern
> sans-serif. Below it, the headline "Billing and stock for your shop", and one smaller
> line: "GST invoices, items and customer dues".
>
> Right half: two modern phones, slightly overlapping and tilted a few degrees, showing
> the two attached app screens. Keep the screens exactly as they are: do not redraw,
> rewrite or invent any interface or text.
>
> Clean, flat and premium, with soft shadows and plenty of empty space. Keep all text and
> the logo at least 60 pixels from every edge. No people, no other text, no prices, no
> star ratings, no awards, no "free" or "best", no Google Play badge, and no other logos.

Check the result before using it: spelling, the exact size, and that the app screens
were not changed. Use real app screens for the Play screenshots, not AI-made ones.
