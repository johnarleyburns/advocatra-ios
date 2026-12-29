#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-only
"""Draws the Advocatra icon: Ac, actinium, from geometry alone. No typeface is used.

It keeps the grid of the Parso element icons (V, Pt, Fe): 1024 canvas, caps from 288 to 720, stems of 90.7,
superellipses of n = 3, convex corners of 10 and concave ones of 8. The metal is silver, and the light is the pale
blue that actinium gives off in the dark.

    pip install shapely cairosvg pillow && python3 design/icon/make-icon.py
"""
import json
import math
import pathlib

import cairosvg
from PIL import Image
from shapely.affinity import translate
from shapely.geometry import Polygon, box
from shapely.ops import unary_union

ROOT = pathlib.Path(__file__).resolve().parents[2]
HERE = ROOT / "design/icon"
BUNDLE = ROOT / "Advocatra/Resources/AppIcon.icon"

TOP, BASE, X_TOP = 288.0, 720.0, 396.0
STEM, THIN, GAP = 90.7, 67.0, 20.0

# (stop, display-p3)
GLYPH = [(0.0, (0.965, 0.985, 1.0)), (0.5, (0.745, 0.890, 0.995)), (1.0, (0.420, 0.710, 0.965))]
BACK = [(0.075, 0.125, 0.205), (0.020, 0.032, 0.058)]
BACK_DARK = [(0.040, 0.070, 0.120), (0.010, 0.013, 0.022)]
GLOW = (0.36, 0.68, 0.98)


def superellipse(cx, cy, rx, ry, n=3.0, steps=360):
    points = []
    for i in range(steps):
        a = 2 * math.pi * i / steps
        c, s = math.cos(a), math.sin(a)
        points.append((cx + rx * math.copysign(abs(c) ** (2 / n), c), cy + ry * math.copysign(abs(s) ** (2 / n), s)))
    return Polygon(points)


def rounded(shape, convex=10.0, concave=8.0):
    shape = shape.buffer(-convex, quad_segs=16).buffer(convex, quad_segs=16)
    return shape.buffer(concave, quad_segs=16).buffer(-concave, quad_segs=16)


def cap_a(width=370.0, apex=106.0):
    """The V of Voxglass turned over, with a bar."""
    mid = width / 2
    outer = Polygon([(0, BASE), (mid - apex / 2, TOP), (mid + apex / 2, TOP), (width, BASE)])
    lean = (mid - apex / 2) / (BASE - TOP)
    across = STEM * math.hypot(1, lean)  # so that the leg is one stem thick

    def left(y):
        return (BASE - y) * lean + across

    crotch = BASE - (mid - across) / lean
    counter = Polygon([(left(BASE), BASE + 1), (mid, crotch), (width - left(BASE), BASE + 1)])
    bar = box(0, 584, width, 584 + THIN).intersection(outer)
    return rounded(unary_union([outer.difference(counter), bar]))


def small_c(width=256.0):
    """The bowl of the e of Cladiron, open on the right."""
    cx, cy, rx, ry = width / 2, (X_TOP + BASE) / 2, width / 2, (BASE - X_TOP) / 2
    ring = superellipse(cx, cy, rx, ry).difference(superellipse(cx, cy, rx - STEM, ry - THIN))
    opening = box(cx + 6, cy - 50, width + 10, cy + 50)
    return rounded(ring.difference(opening))


def glyph():
    a, c = cap_a(), small_c()
    c = translate(c, a.bounds[2] + GAP)
    both = unary_union([a, c])
    left, _, right, _ = both.bounds
    return translate(both, 512 - (left + right) / 2, 0)


def path(shape):
    out = []
    for part in getattr(shape, "geoms", [shape]):
        for ring in [part.exterior, *part.interiors]:
            points = list(ring.simplify(0.05).coords)[:-1]
            out.append("M" + " L".join(f"{x:.2f} {y:.2f}" for x, y in points) + " Z")
    return " ".join(out)


def srgb(p3):
    linear = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in p3]
    m = [[1.2249, -0.2247, 0.0], [-0.0420, 1.0419, 0.0], [-0.0197, -0.0786, 1.0979]]
    out = [min(1, max(0, sum(a * b for a, b in zip(row, linear)))) for row in m]
    return "#" + "".join(f"{round(255 * (12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055)):02X}" for c in out)


HEAD = '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">'


def metal():
    stops = "".join(f'<stop offset="{at:.3f}" stop-color="{srgb(c)}"/>' for at, c in GLYPH)
    return f'<linearGradient id="metal" gradientUnits="userSpaceOnUse" x1="0" y1="{TOP}" x2="0" y2="{BASE}">{stops}</linearGradient>'


def light(strength):
    """Strongest behind the letters and gone before the edge."""
    c = srgb(GLOW)
    steps = "".join(
        f'<stop offset="{i / 10:.1f}" stop-color="{c}" stop-opacity="{strength * (1 - (i / 10) ** 1.2) ** 1.7:.4f}"/>' for i in range(11))
    return f'<radialGradient id="light" gradientUnits="userSpaceOnUse" cx="512" cy="528" r="500">{steps}</radialGradient>'


def back(colors):
    return (f'<linearGradient id="back" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{srgb(colors[0])}"/>'
            f'<stop offset="1" stop-color="{srgb(colors[1])}"/></linearGradient>')


def flat(d, colors, strength):
    """The same art as the layers, for the website and wherever a plain picture is asked for."""
    return (f'{HEAD}<defs>{metal()}{light(strength)}{back(colors)}</defs><rect width="1024" height="1024" fill="url(#back)"/>'
            f'<rect width="1024" height="1024" fill="url(#light)"/><path d="{d}" fill="url(#metal)" fill-rule="evenodd"/></svg>')


def png(svg, file, size):
    cairosvg.svg2png(svg.encode(), write_to=str(file), output_width=size, output_height=size)
    Image.open(file).convert("RGB").save(file, optimize=True)


def p3(c):
    return "display-p3:" + ",".join(f"{v:.5f}" for v in c) + ",1.00000"


def layer(name, **more):
    return {"image-name": f"{name}.svg", "name": name, "position": {"scale": 1, "translation-in-points": [0, 0]}, **more}


def recipe():
    fill = lambda colors: {"linear-gradient": [p3(c) for c in colors]}
    still = {"enabled": False, "value": 0}
    # A one-color icon has no use for a colored light behind it.
    unlit = [{"value": False}, {"appearance": "tinted", "value": True}]
    return {
        "fill-specializations": [{"value": fill(BACK)}, {"appearance": "dark", "value": fill(BACK_DARK)}],
        "groups": [
            {"name": "Glyph", "layers": [layer("glyph", glass=True, **{"fill-specializations": [{"appearance": "tinted", "value": "automatic"}]})],
             "shadow": {"kind": "layer-color", "opacity": 0.6}, "specular": True, "translucency": still},
            {"name": "Light", "layers": [layer("light", glass=False, **{"hidden-specializations": unlit})],
             "shadow": {"kind": "none", "opacity": 0.5}, "specular": False, "translucency": still},
        ],
        "supported-platforms": {"squares": "shared"},
    }


def main():
    shape = glyph()
    d = path(shape)
    assets = BUNDLE / "Assets"
    assets.mkdir(parents=True, exist_ok=True)
    (assets / "glyph.svg").write_text(f'{HEAD}<defs>{metal()}</defs><path d="{d}" fill="url(#metal)" fill-rule="evenodd"/></svg>\n')
    (assets / "light.svg").write_text(f'{HEAD}<defs>{light(0.5)}</defs><rect width="1024" height="1024" fill="url(#light)"/></svg>\n')
    (BUNDLE / "icon.json").write_text(json.dumps(recipe(), indent=2) + "\n")
    for ink in ("black", "white"):
        (HERE / f"advocatra-glyph-{ink}.svg").write_text(f'{HEAD}<path d="{d}" fill="{ink}" fill-rule="evenodd"/></svg>\n')
    art = flat(d, BACK, 0.5)
    png(art, HERE / "advocatra-1024.png", 1024)
    for size in (32, 180, 512):
        png(art, ROOT / f"site/assets/icon-{size}.png", size)
    left, top, right, bottom = shape.bounds
    reach = max(math.hypot(x - 512, y - 512) for g in getattr(shape, "geoms", [shape]) for x, y in g.exterior.coords)
    print(f"ink {left:.0f}..{right:.0f} x {top:.0f}..{bottom:.0f}, reach {reach:.0f}")


if __name__ == "__main__":
    main()
