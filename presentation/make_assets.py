import math
import random
from pathlib import Path

import qrcode
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent / "assets"
OUT.mkdir(parents=True, exist_ok=True)


def rounded(src, dst, radius=28, border=(255, 255, 255, 36), border_width=3, crop_bottom=0):
    im = Image.open(src).convert("RGBA")
    if crop_bottom:
        im = im.crop((0, 0, im.width, im.height - crop_bottom))
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=radius, fill=255)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(im, (0, 0), mask)
    if border_width:
        d2 = ImageDraw.Draw(out)
        d2.rounded_rectangle(
            (border_width // 2, border_width // 2, w - 1 - border_width // 2, h - 1 - border_width // 2),
            radius=radius,
            outline=border,
            width=border_width,
        )
    out.save(dst)
    return out


def fan_chart(dst, width=2200, height=1500, paths=90, seed=7):
    rng = random.Random(seed)
    img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")

    # subtle grid
    for x in range(0, width, 220):
        draw.line([(x, 0), (x, height)], fill=(143, 227, 154, 12), width=1)
    for y in range(0, height, 180):
        draw.line([(0, y), (width, y)], fill=(143, 227, 154, 12), width=1)

    left, right = 40, width - 40
    top, bottom = 120, height - 120
    n = 80
    curves = []
    for _ in range(paths):
        start = bottom - rng.uniform(0, 80)
        drift = rng.uniform(-0.35, 1.0)
        vol = rng.uniform(0.6, 1.4)
        pts = []
        for i in range(n + 1):
            t = i / n
            base = start + (top + 80 - start) * (0.25 + 0.75 * t) * max(0.15, 0.55 + drift)
            wave = math.sin(t * math.pi * rng.uniform(0.7, 1.4) + rng.uniform(0, 6)) * 24 * vol
            noise = rng.gauss(0, 18 * vol) * (1 + t * 2)
            y = base + wave + noise
            y = max(top, min(bottom, y))
            pts.append((left + (right - left) * t, y))
        curves.append(pts)

    # P5/P95 band
    band_lo, band_hi = [], []
    for i in range(n + 1):
        ys = sorted(c[i][1] for c in curves)
        lo = ys[int(len(ys) * 0.05)]
        hi = ys[int(len(ys) * 0.95)]
        x = curves[0][i][0]
        band_lo.append((x, lo))
        band_hi.append((x, hi))
    polygon = band_lo + list(reversed(band_hi))
    draw.polygon(polygon, fill=(76, 217, 100, 30))

    for pts in curves:
        draw.line(pts, fill=(143, 227, 154, rng.randint(22, 55)), width=2, joint="curve")

    median = []
    for i in range(n + 1):
        ys = sorted(c[i][1] for c in curves)
        median.append((curves[0][i][0], ys[len(ys) // 2]))
    draw.line(median, fill=(108, 235, 128, 255), width=7, joint="curve")

    # endpoint glow
    ex, ey = median[-1]
    for r, a in [(34, 18), (24, 28), (14, 45)]:
        draw.ellipse((ex - r, ey - r, ex + r, ey + r), fill=(108, 235, 128, a))
    draw.ellipse((ex - 8, ey - 8, ex + 8, ey + 8), fill=(220, 255, 225, 255))

    img = img.filter(ImageFilter.GaussianBlur(0.3))
    img.save(dst)
    return img


def make_qr(dst, url="https://github.com/user569name/finhell"):
    qr = qrcode.QRCode(version=None, error_correction=qrcode.constants.ERROR_CORRECT_M, box_size=14, border=2)
    qr.add_data(url)
    qr.make(fit=True)
    img = qr.make_image(fill_color="#0E1712", back_color="white").convert("RGB")
    img = img.resize((640, 640), Image.Resampling.NEAREST)
    img.save(dst)
    return img


def maybe_rounded(src_name, dst_name, **kwargs):
    src = OUT / src_name
    if src.exists():
        rounded(src, OUT / dst_name, **kwargs)
    else:
        print("skip", src_name, "(source screenshot not present)")


fan_chart(OUT / "fan_hero.png")
make_qr(OUT / "qr_github.png")

maybe_rounded("calculators_hero.png", "calculators_hero_rounded.png", radius=32, border=(255, 255, 255, 40), border_width=4)
maybe_rounded("optimizer_clean.png", "optimizer_clean_rounded.png", radius=32, border=(255, 255, 255, 40), border_width=4)

print("assets done")
for p in sorted(OUT.glob("*.png")):
    print(p.name, Image.open(p).size)
