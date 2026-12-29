<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# The Advocatra icon

**Ac**, actinium, number 89. One of the Parso element icons, beside V (Voxglass), Pt (Platterhead) and Fe (Cladiron), on the same
grid: caps from 288 to 720 on a canvas of 1024, stems of 90.7, superellipse curves, and corners of 10 and 8.

Actinium is a silvery metal that gives off a pale blue light in the dark. The letters go from silver to that blue, and
the light stands behind them on midnight blue. The light is hidden in the tinted looks, which have one color.

| Color | Display P3 |
| --- | --- |
| Letters, top to bottom | `0.965 0.985 1.000`, `0.745 0.890 0.995`, `0.420 0.710 0.965` |
| Background | `0.075 0.125 0.205` to `0.020 0.032 0.058` |
| Background, dark | `0.040 0.070 0.120` to `0.010 0.013 0.022` |
| Light | `0.360 0.680 0.980`, half as strong in the middle and gone at the edge |

`make-icon.py` draws everything from geometry: the Icon Composer file that Xcode builds, the pictures of the website, the
plain 1024 picture and the one-color letters. Change it there and run it again. No typeface or stock art is used. The drawing is by Claude,
an AI model made by Anthropic, at the owner's request.

App Store Connect takes the icon from the build. `advocatra-1024.png` is for press and print.
