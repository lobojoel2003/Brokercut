#!/usr/bin/env python3
"""Builds the README banner and thumbnails from the rendered screenshots.

    BROKERCUT_SCREENSHOTS=1 flutter test test/screenshots_test.dart
    python3 tool/screenshots/compose.py

Needs Pillow. Fonts come from the Flutter SDK (Roboto), found via `flutter`.
"""
import os
import shutil
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / "docs/images/screenshots"
OUT = ROOT / "docs/images"
ASPHALT = (21, 23, 28)
AMBER = (255, 178, 30)
CORAL = (255, 91, 58)
MUTED = (169, 174, 184)


def flutter_root() -> Path:
    env = os.environ.get("FLUTTER_ROOT")
    if env:
        return Path(env)
    exe = shutil.which("flutter")
    if not exe:
        raise SystemExit("flutter not found; set FLUTTER_ROOT")
    return Path(os.path.realpath(exe)).parents[1]


FONTS = flutter_root() / "bin/cache/artifacts/material_fonts"


def font(weight: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / f"Roboto-{weight}.ttf"), size)


def rounded(img: Image.Image, radius: int) -> Image.Image:
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, *img.size], radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def phone(name: str, height: int) -> Image.Image:
    """A screenshot in a slim black bezel with a soft shadow."""
    shot = Image.open(SHOTS / f"{name}.png").convert("RGB")
    width = round(shot.width * height / shot.height)
    shot = shot.resize((width, height), Image.LANCZOS)
    bezel = max(6, height // 70)
    radius = height // 16
    body = Image.new("RGBA", (width + 2 * bezel, height + 2 * bezel), (0, 0, 0, 0))
    ImageDraw.Draw(body).rounded_rectangle(
        [0, 0, body.width - 1, body.height - 1], radius + bezel, fill=(8, 9, 11, 255)
    )
    body.alpha_composite(rounded(shot, radius), (bezel, bezel))
    pad = height // 12
    canvas = Image.new("RGBA", (body.width + 2 * pad, body.height + 2 * pad), (0, 0, 0, 0))
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [pad, pad + pad // 3, pad + body.width, pad + body.height + pad // 3],
        radius + bezel,
        fill=(0, 0, 0, 110),
    )
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(pad // 2)))
    canvas.alpha_composite(body, (pad, pad))
    return canvas


def banner() -> None:
    w, h = 1800, 900
    img = Image.new("RGBA", (w, h), ASPHALT + (255,))
    # Soft amber glow behind the phones.
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([980, 120, 1700, 840], fill=AMBER + (46,))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(140)))

    mark = Image.open(ROOT / "assets/branding/mark.png").convert("RGBA").resize((120, 120), Image.LANCZOS)
    img.alpha_composite(mark, (110, 170))
    d = ImageDraw.Draw(img)
    d.text((110, 320), "Brokercut", font=font("Black", 104), fill=(255, 255, 255))
    d.text((114, 450), "See what your broker kept.", font=font("Bold", 50), fill=AMBER)
    body = font("Regular", 31)
    lines = [
        "Snap a rate confirmation. Send a records",
        "request under 49 CFR 371.3 in one tap.",
        "See the broker's share per load and lane.",
    ]
    for i, line in enumerate(lines):
        d.text((114, 540 + i * 46), line, font=body, fill=MUTED)
    d.text((114, 720), "Free & open source  ·  Android & iOS  ·  Data stays on your phone",
           font=font("Medium", 24), fill=(120, 126, 138))

    # (screenshot, height, centre x, top y); the middle phone is drawn last.
    phones = [
        ("04-load-detail", 620, 1060, 170),
        ("08-scorecard", 620, 1620, 170),
        ("02-loads", 740, 1340, 80),
    ]
    for name, height, x, y in phones:
        p = phone(name, height)
        img.alpha_composite(p, (x - p.width // 2, y - height // 12))
    img.convert("RGB").save(OUT / "banner.png", optimize=True)


def thumbnails() -> None:
    """Smaller copies for the README table (full size stays in screenshots/)."""
    small = OUT / "screenshots/small"
    small.mkdir(exist_ok=True)
    for f in sorted(SHOTS.glob("*.png")):
        im = Image.open(f).convert("RGB")
        im = im.resize((585, round(im.height * 585 / im.width)), Image.LANCZOS)
        rounded(im, 48).save(small / f.name, optimize=True)


if __name__ == "__main__":
    banner()
    thumbnails()
    print("Wrote banner.png and screenshots/small/")
