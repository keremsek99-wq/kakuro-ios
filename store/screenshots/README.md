# App Store screenshots (direction D: street + stickers)

Six panels, 1320 x 2868 PNG (6.9 inch), rendered from `panels.dc.html`, the approved artboard on the design canvas.

```
python3 build.py [folder-with-full-size-ci-shots]   # writes prod.html and build/
python3 render.py                                   # writes out/OttosCounter_6.9_01..06.png
```

Without a folder, the bundled 644 px screens are upscaled (slightly soft up close).
With the `full/` folder of a `ci-screenshots*` branch (the build workflow puts full-size simulator shots there), the panels use those.
Needs Pillow, Playwright and Chrome (`CHROME` env var for its path). Fonts: Baloo 2 and Nunito (SIL OFL) from Fontsource.
