# Horde brand

Horde's look is a fantasy war camp: crimson banners and burnished gold, standing for a horde of coding agents waiting for orders. The style is original. It uses no logos, characters, lettering or art from any existing game.

| File | What it is |
|---|---|
| `horde-mark.svg` | The mark: a crimson shield with gold chevrons advancing in ranks, which also reads as a terminal prompt (`>>>`) |
| `horde-lockup.svg` | The mark with "HORDE". The letters are drawn as paths, so the file needs no font |
| `horde-mark-512.png`, `horde-mark-128.png`, `horde-lockup.png` | Transparent PNG exports |
| `preview-background.jpg` | Background art for the social preview |
| `social-preview.jpg` | 1280×640 social preview for GitHub. It uses Palatino Bold for the tagline, as installed with macOS |

Colours: crimson `#8E1B1B` (shades `#A8262A` to `#6E1214`), gold `#D4A23A` (shades `#F6CF78` to `#9C6A18`), outline `#2A140C`.

## Regenerate

Edit the SVGs, then run this from the repo root (macOS 14 or later):

```sh
swift docs/brand/render.swift
```

The script redraws every PNG and the social preview from the SVGs and `preview-background.jpg`.

`preview-background.jpg` was made by the `image-generator` subagent of Antigravity (`agy`), then converted to JPEG. The brief:

> A painterly fantasy real-time-strategy style scene at dusk, seen from a high three-quarter angle like a strategy game's battlefield. A war camp spreads across a hillside: dozens of small tents and banners, each tent lit from inside by a soft glow, and many tiny hooded worker figures standing in loose ranks, all facing a single tall crimson war banner on the right side of the image. The feeling is a large, busy, loyal crew waiting for orders. Hand-painted fantasy game concept art, chunky and stylised, warm and readable. Colours: deep crimson (#8E1B1B), burnished gold (#D4A23A), charcoal stone (#2A2622), ember-orange dusk sky (#E07B39), with small cool green glints in the tents. Wide landscape, 2:1. Keep the left half darker and calmer, because a title is placed over it later. No text, letters or numbers; no logos or emblems from any existing game, company or franchise; no recognisable characters, races or units from any existing game; the figures are generic hooded workers; nothing that looks like a software screenshot.
