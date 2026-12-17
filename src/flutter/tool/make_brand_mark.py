#!/usr/bin/env python3
"""Generate the Flutter and Android brand paths from assets/brand/glyph-mono.svg.

The single-stroke whale-tail is kept as cubic paths and sampled only for its
measured ink box and centroid. The accent point is optional; the redesigned
mark uses the line only.
"""
from __future__ import annotations

import argparse
import math
import re
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
BRAND = ROOT / "assets" / "brand"
OUT = ROOT / "lib" / "ui" / "shell" / "brand_glyph.g.dart"
ANDROID_RES = ROOT / "android/app/src/main/res"
ANDROID_OUT = ANDROID_RES / "values" / "brand_path.xml"
BRAND_DRAWABLES = (
    "ic_launcher_foreground.xml",
    "ic_launcher_frost_foreground.xml",
    "ic_launcher_ink_foreground.xml",
    "ic_launcher_night_foreground.xml",
    "ic_launcher_monochrome.xml",
    "ic_stat_dsh.xml",
)


def attrs(tag: str) -> dict[str, str]:
    return dict(re.findall(r'([\w-]+)="([^"]+)"', tag))


def optional_element(svg: str, name: str, ident: str) -> dict[str, str] | None:
    for tag in re.findall(rf"<{name}\b([^>]*)/>", svg):
        item = attrs(tag)
        if item.get("id") == ident:
            return item
    return None


def element(svg: str, name: str, ident: str) -> dict[str, str]:
    item = optional_element(svg, name, ident)
    if item is None:
        raise ValueError(f"missing {name}#{ident}")
    return item


def number(item: dict[str, str], key: str) -> float:
    return float(item[key])


def parse_path(d: str) -> list[tuple[str, list[float]]]:
    tokens = re.findall(r"[MCLZ]|-?\d+(?:\.\d+)?", d)
    arity = {"M": 2, "L": 2, "C": 6, "Z": 0}
    out: list[tuple[str, list[float]]] = []
    i = 0
    while i < len(tokens):
        cmd = tokens[i]
        assert cmd in arity, cmd
        i += 1
        n = arity[cmd]
        out.append((cmd, [float(v) for v in tokens[i : i + n]]))
        i += n
    assert out and out[0][0] == "M"
    return out


def dart_path(commands: list[tuple[str, list[float]]]) -> list[str]:
    method = {"M": "moveTo", "L": "lineTo", "C": "cubicTo", "Z": "close"}
    return [f"{method[cmd]}({', '.join(f'{x:g}' for x in values)})" for cmd, values in commands]


def sample(commands: list[tuple[str, list[float]]], steps: int = 48) -> list[tuple[float, float]]:
    points: list[tuple[float, float]] = []
    current = (0.0, 0.0)
    for cmd, v in commands:
        if cmd in ("M", "L"):
            current = (v[0], v[1])
            points.append(current)
        elif cmd == "C":
            p0, p1, p2, p3 = current, (v[0], v[1]), (v[2], v[3]), (v[4], v[5])
            for i in range(1, steps + 1):
                t = i / steps
                s = 1 - t
                points.append((
                    s**3 * p0[0] + 3 * s**2 * t * p1[0] + 3 * s * t**2 * p2[0] + t**3 * p3[0],
                    s**3 * p0[1] + 3 * s**2 * t * p1[1] + 3 * s * t**2 * p2[1] + t**3 * p3[1],
                ))
            current = p3
    return points


def rounded_rect_dart(item: dict[str, str]) -> str:
    x, y, w, h, r = (number(item, k) for k in ("x", "y", "width", "height", "rx"))
    return f"RRect.fromRectAndRadius(Rect.fromLTWH({x:g}, {y:g}, {w:g}, {h:g}), Radius.circular({r:g}))"


def emit(path: Path, text: str, *, check: bool) -> None:
    if path.exists() and path.read_text() == text:
        return
    if check:
        raise SystemExit(f"Outdated: {path.relative_to(ROOT)}; run tool/make_brand_mark.py")
    path.write_text(text)
    print(f"wrote {path.relative_to(ROOT)}")


def sync_fin(svg: str, fin: dict[str, str]) -> str:
    def replace(match: re.Match[str]) -> str:
        tag = match[0]
        if attrs(tag).get("id") != "fin":
            return tag
        for key in ("d", "stroke-width"):
            tag = re.sub(rf'\b{key}="[^"]+"', lambda _: f'{key}="{fin[key]}"', tag)
        return tag

    element(svg, "path", "fin")  # Fail if the variant has no fin to synchronize.
    return re.sub(r"<path\b[^>]*/>", replace, svg)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="fail if a brand derivative is stale")
    check = parser.parse_args().check
    mono = (BRAND / "glyph-mono.svg").read_text()
    fin = element(mono, "path", "fin")
    dot = optional_element(mono, "circle", "accent")
    commands = parse_path(fin["d"])
    stroke = number(fin, "stroke-width")
    variants = {
        name: sync_fin((BRAND / name).read_text(), fin)
        for name in ("glyph-light.svg", "glyph-dark.svg", "tile.svg")
    }
    for name, svg in variants.items():
        circle = optional_element(svg, "circle", "accent")
        if dot is None:
            assert circle is None, name
        else:
            assert circle is not None and all(circle[k] == dot[k] for k in ("cx", "cy", "r")), name
    tile = element(variants["tile.svg"], "rect", "tile")

    points = sample(commands)
    half = stroke / 2
    left = min(p[0] for p in points) - half
    right = max(p[0] for p in points) + half
    top = min(p[1] for p in points) - half
    bottom = max(p[1] for p in points) + half

    segments = list(zip(points, points[1:]))
    length = sum(math.dist(a, b) for a, b in segments)
    mid_x = sum((a[0] + b[0]) / 2 * math.dist(a, b) for a, b in segments) / length
    mid_y = sum((a[1] + b[1]) / 2 * math.dist(a, b) for a, b in segments) / length
    if dot is not None:
        cx, cy, radius = (number(dot, k) for k in ("cx", "cy", "r"))
        left = min(left, cx - radius)
        right = max(right, cx + radius)
        top = min(top, cy - radius)
        bottom = max(bottom, cy + radius)
        stroke_area = length * stroke
        dot_area = math.pi * radius * radius
        total = stroke_area + dot_area
        centroid_x = (mid_x * stroke_area + cx * dot_area) / total
        centroid_y = (mid_y * stroke_area + cy * dot_area) / total
        bubble = f"Path()..addOval(Rect.fromCircle(center: Offset({cx:g}, {cy:g}), radius: {radius:g}))"
    else:
        centroid_x, centroid_y = mid_x, mid_y
        bubble = "Path()"

    path_lines = "\n    ..".join(dart_path(commands))
    dart = f'''import 'dart:ui' show Offset, Path, Radius, Rect, RRect;

// GENERATED by tool/make_brand_mark.py from assets/brand/glyph-mono.svg and tile.svg.
// Do not edit; change the master artwork and run the tool.
//
// Redrawn whale-tail line (anywhere-labs/dsh-desktop whale-cobalt.svg, MIT) in the launcher's 108 grid.
// It has no separate accent point; [bubble] is kept as an empty path for old call sites.

// dart format off

/// Paths and measurements of the brand mark (see `brand_mark.dart`).
abstract final class BrandGlyph {{
  /// The mark's ink box (stroke caps included).
  static const box = Rect.fromLTRB({left:.3f}, {top:.3f}, {right:.3f}, {bottom:.3f});

  /// Width / height of [box].
  static const aspect = {(right - left) / (bottom - top):.6f};

  /// Visual centre: the ink-weighted centroid, in the grid.
  static const centroid = Offset({centroid_x:.4f}, {centroid_y:.4f});

  /// Stroke width of the whale tail, in grid units.
  static const strokeWidth = {stroke:.3f};

  /// The tile: the 72-unit visible square of the launcher icon.
  static const tileBox = Rect.fromLTWH(18, 18, 72, 72);

  /// The single-stroke whale tail (paint with [strokeWidth], round caps and joins).
  static final Path body = Path()
    ..{path_lines};

  /// No separate accent point in the redesigned mark; kept empty for compatibility.
  static final Path bubble = {bubble};

  /// The tonal launcher tile.
  static final Path tile = Path()..addRRect({rounded_rect_dart(tile)});
}}
'''
    android = f'''<?xml version="1.0" encoding="utf-8"?>
<!-- GENERATED by tool/make_brand_mark.py from assets/brand/glyph-mono.svg. -->
<resources>
    <string name="brand_whale_tail_path" translatable="false">{escape(fin["d"])}</string>
</resources>
'''
    for name, svg in variants.items():
        emit(BRAND / name, svg, check=check)
    emit(OUT, dart, check=check)
    emit(ANDROID_OUT, android, check=check)
    for name in BRAND_DRAWABLES:
        path = ANDROID_RES / "drawable" / name
        text, count = re.subn(
            r'android:strokeWidth="[^"]+"',
            lambda _: f'android:strokeWidth="{fin["stroke-width"]}"',
            path.read_text(),
        )
        if count != 1 or 'android:pathData="@string/brand_whale_tail_path"' not in text:
            raise SystemExit(f"Unexpected brand drawable: {path.relative_to(ROOT)}")
        emit(path, text, check=check)


if __name__ == "__main__":
    main()
