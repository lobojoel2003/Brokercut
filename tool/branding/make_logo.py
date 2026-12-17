#!/usr/bin/env python3
"""Generates the Brokercut mark as SVG files.

The mark is a pie with one slice pulled out: the broker's cut. The slice is
60 degrees, about 17%, a typical broker margin.

Usage: python3 tool/branding/make_logo.py <output-dir>
"""
import math
import sys
from pathlib import Path

ASPHALT = "#15171C"
AMBER = "#FFB21E"
CORAL = "#FF5B3A"


def mark(cx, cy, r, gap, pie=AMBER, slice_=CORAL):
    a0, a1 = math.radians(-90), math.radians(-30)  # slice from 12 to 2 o'clock
    mid = (a0 + a1) / 2
    dx, dy = gap * math.cos(mid), gap * math.sin(mid)
    # Centre the whole mark: shift opposite to the slice offset.
    cx -= dx / 2
    cy -= dy / 2

    def pt(a, ox=0, oy=0):
        return cx + ox + r * math.cos(a), cy + oy + r * math.sin(a)

    p1 = pt(a1)
    p0 = pt(a0)
    body = (
        f'<path d="M{cx:.2f},{cy:.2f} L{p1[0]:.2f},{p1[1]:.2f} '
        f'A{r},{r} 0 1 1 {p0[0]:.2f},{p0[1]:.2f} Z" fill="{pie}"/>'
    )
    s0 = pt(a0, dx, dy)
    s1 = pt(a1, dx, dy)
    cut = (
        f'<path d="M{cx + dx:.2f},{cy + dy:.2f} L{s0[0]:.2f},{s0[1]:.2f} '
        f'A{r},{r} 0 0 1 {s1[0]:.2f},{s1[1]:.2f} Z" fill="{slice_}"/>'
    )
    return body + cut


def svg(size, content, bg=None, rx=0):
    rect = f'<rect width="{size}" height="{size}" rx="{rx}" fill="{bg}"/>' if bg else ""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
        f'viewBox="0 0 {size} {size}">{rect}{content}</svg>\n'
    )


def main(out):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    # Rounded tile for README and stores.
    (out / "logo.svg").write_text(svg(1024, mark(512, 512, 300, 46), ASPHALT, 228))
    # Full-bleed square for iOS (the OS applies its own mask).
    (out / "icon-ios.svg").write_text(svg(1024, mark(512, 512, 300, 46), ASPHALT))
    # Android adaptive foreground (transparent). flutter_launcher_icons insets
    # it by 16%, which keeps the mark inside the 66dp safe zone.
    (out / "icon-foreground.svg").write_text(svg(1024, mark(512, 512, 340, 52)))
    # Android 13 themed icon: single colour silhouette.
    (out / "icon-monochrome.svg").write_text(
        svg(1024, mark(512, 512, 340, 52, "#FFFFFF", "#FFFFFF"))
    )
    # Mark alone for in-app use.
    (out / "mark.svg").write_text(svg(1024, mark(512, 512, 420, 64)))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/images/brand")
