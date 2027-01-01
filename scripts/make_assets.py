#!/usr/bin/env python3
"""
Infinite — asset generator.

Renders every image the app ships with, procedurally, so the repository carries
no third-party artwork and no binary blob you cannot regenerate:

  * tvOS app icon        (Obsidian ground + Interlock mark, all sizes, layered)
  * tvOS Top Shelf       (1920x720 and 2320x720, @1x/@2x)
  * demo posters & backs (8 posters 600x900, 6 backdrops 1600x900)

Usage:  python3 scripts/make_assets.py
Deps:   pillow, numpy
"""
from __future__ import annotations
import json, math, os, random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "Infinite" / "Resources" / "Assets.xcassets"
DEMO = ROOT / "Infinite" / "Resources" / "Demo"
BRAND = ASSETS / "App Icon & Top Shelf Image.brandassets"

SS = 3  # supersample factor for vector-ish drawing


# ── the mark ────────────────────────────────────────────────────────────────
def lemniscate_points(n: int = 720):
    """Bernoulli lemniscate, normalised into a 64 x 32 box like the SwiftUI Path."""
    pts = []
    for i in range(n + 1):
        t = i / n * 2 * math.pi
        d = 1 + math.sin(t) ** 2
        x = math.cos(t) / d
        y = math.sin(t) * math.cos(t) / d
        pts.append((x, y))
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    mx, Mx = min(xs), max(xs)
    my, My = min(ys), max(ys)
    sx = (Mx - mx)
    sy = (My - my)
    out = []
    for x, y in pts:
        out.append(((x - mx) / sx, (y - my) / sy))
    return out


MARK = lemniscate_points(1440)


def draw_mark(img: Image.Image, box, stroke_px: float, color, cap=True):
    """Draw the lemniscate centred in `box` = (x, y, w, h) as a true stroked path.

    Every segment is filled as a thick quad and every vertex gets a disc, so the
    stroke tiles perfectly — no gaps, no combing, no jaggies after downsampling.
    """
    x, y, w, h = box
    pts = [(x + px * w, y + py * h) for px, py in MARK]
    d = ImageDraw.Draw(img, "RGBA")
    r = max(0.75, stroke_px / 2.0)
    for i in range(len(pts) - 1):
        ax, ay = pts[i]
        bx, by = pts[i + 1]
        dx, dy = bx - ax, by - ay
        L = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / L * r, dx / L * r
        d.polygon([(ax + nx, ay + ny), (bx + nx, by + ny),
                   (bx - nx, by - ny), (ax - nx, ay - ny)], fill=color)
    for px, py in pts:
        d.ellipse([px - r, py - r, px + r, py + r], fill=color)
    return pts


def mark_layer(size, stroke_ratio, color, inset=0.62):
    w, h = size
    big = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    mw = w * SS * inset
    mh = mw / 2
    draw_mark(big, ((w * SS - mw) / 2, (h * SS - mh) / 2, mw, mh),
              stroke_px=max(2, mw * stroke_ratio), color=color)
    return big.resize((w, h), Image.LANCZOS)


def ground(size, top=(24, 24, 28), bottom=(8, 8, 10)):
    w, h = size
    a = np.zeros((h, w, 3), dtype=np.float32)
    for c in range(3):
        col = np.linspace(top[c], bottom[c], h, dtype=np.float32)[:, None]
        a[:, :, c] = col
    # soft radial glow behind the mark
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = w * 0.5, h * 0.52
    r = np.sqrt(((xx - cx) / (w * 0.62)) ** 2 + ((yy - cy) / (h * 0.62)) ** 2)
    glow = np.clip(1.0 - r, 0, 1) ** 2.2 * 26
    a += glow[:, :, None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGBA")


def save(img, path, quality=92):
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.suffix.lower() in (".jpg", ".jpeg"):
        img.convert("RGB").save(path, quality=quality, subsampling=1, optimize=True)
    else:
        img.save(path)
    print("  ", path.relative_to(ROOT), f"{path.stat().st_size/1024:.0f} KB")


# ── app icon (layered imagestack: Back = ground, Front = mark) ──────────────
def build_icon(size, store=False):
    ground_img = ground(size)
    if store:
        mark = mark_layer(size, 0.028, (255, 255, 255, 255), inset=0.56)
    else:
        mark = mark_layer(size, 0.030, (255, 255, 255, 255), inset=0.62)
    return ground_img, mark


def write_imagestack(name, layer_specs, sizes_with_scales, asset_size, role):
    """layer_specs = [(layerName, builder(size) -> Image, store_flag)]"""
    stack = BRAND / name
    stack.mkdir(parents=True, exist_ok=True)
    layers = []
    for layer_name, builder, store in layer_specs:
        layer = stack / layer_name
        layer.mkdir(parents=True, exist_ok=True)
        images = []
        for (w, h), scale in sizes_with_scales:
            fn = "Content" + ("" if scale == 1 else f"@{scale}x") + ".png"
            img = builder((w, h), store)
            save(img, layer / fn)
            images.append({"filename": fn, "idiom": "tv", "scale": f"{scale}x"})
        (layer / "Contents.json").write_text(json.dumps(
            {"images": images, "info": {"author": "xcode", "version": 1}}, indent=2))
        layers.append({"filename": layer_name, "idiom": "tv", "size": asset_size})
    (stack / "Contents.json").write_text(json.dumps(
        {"layers": layers, "info": {"author": "xcode", "version": 1}}, indent=2))


def build_icons():
    print("app icon")
    write_imagestack(
        "App Icon.imagestack",
        [("Back.imagestacklayer", lambda s, st: ground(s), False),
         ("Front.imagestacklayer", lambda s, st: mark_layer(s, 0.030, (255, 255, 255, 255), 0.62), False)],
        [((400, 240), 1), ((800, 480), 2)], "1280x768", "primary-app-icon")
    write_imagestack(
        "App Icon - App Store.imagestack",
        [("Back.imagestacklayer", lambda s, st: ground(s), True),
         ("Front.imagestacklayer", lambda s, st: mark_layer(s, 0.028, (255, 255, 255, 255), 0.56), True)],
        [((1280, 768), 1)], "1280x768", "primary-app-icon")

    (BRAND / "Contents.json").write_text(json.dumps({
        "assets": [
            {"filename": "App Icon.imagestack", "idiom": "tv",
             "role": "primary-app-icon", "size": "1280x768"},
            {"filename": "App Icon - App Store.imagestack", "idiom": "tv",
             "role": "primary-app-icon", "size": "1280x768"},
            {"filename": "Top Shelf Image.imageset", "idiom": "tv",
             "role": "top-shelf-image", "size": "1920x720"},
            {"filename": "Top Shelf Image Wide.imageset", "idiom": "tv",
             "role": "top-shelf-image-wide", "size": "2320x720"},
        ],
        "info": {"author": "xcode", "version": 1},
    }, indent=2))

    # the four icon colourways — exported for the brand sheet / App Store listing
    out = ROOT / "brand-export"
    for name, top, bottom, ink in [
        ("icon-obsidian", (26, 26, 30), (8, 8, 10), (255, 255, 255)),
        ("icon-gradient", (98, 62, 168), (34, 96, 120), (255, 255, 255)),
        ("icon-porcelain", (246, 246, 248), (222, 222, 228), (18, 18, 22)),
        ("icon-amber", (44, 32, 22), (14, 10, 8), (255, 178, 89)),
    ]:
        img = ground((1280, 768), top=top, bottom=bottom)
        img.alpha_composite(mark_layer((1280, 768), 0.028, (*ink, 255), 0.56))
        save(img, out / f"{name}.png")


# ── Top Shelf ───────────────────────────────────────────────────────────────
def build_topshelf():
    print("top shelf")

    def banner(size, store=False):
        w, h = size
        w2, h2 = w // 2, h // 2
        img = ground((w2, h2), top=(18, 20, 30), bottom=(6, 6, 8))
        a = np.asarray(img).astype(np.float32)
        yy, xx = np.mgrid[0:h2, 0:w2].astype(np.float32)
        # two sweeping "threads" like the brand sheet
        for phase, amp, tone in [(0.0, 0.30, (192, 139, 255)), (2.1, 0.24, (111, 214, 232))]:
            curve = h2 * (0.55 + amp * np.sin(xx / w2 * 3.4 + phase))
            band = np.exp(-((yy - curve) ** 2) / (2 * (h2 * 0.045) ** 2))
            for c in range(3):
                a[:, :, c] += band * (tone[c] * 0.32)
        img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGBA")
        # the mark, top-left, at 40 px inset on the 1920-wide canvas
        m = w2 / 1920
        draw_mark(img, (40 * m, 40 * m, 96 * m, 48 * m), max(2, 3 * m), (255, 255, 255, 235))
        return img.resize((w, h), Image.LANCZOS)

    for name, sizes, asset_size, role in [
        ("Top Shelf Image.imageset", [(1920, 720, 1), (3840, 1440, 2)], "1920x720", "top-shelf-image"),
        ("Top Shelf Image Wide.imageset", [(2320, 720, 1), (4640, 1440, 2)], "2320x720", "top-shelf-image-wide"),
    ]:
        d = BRAND / name
        d.mkdir(parents=True, exist_ok=True)
        imgs = []
        for w, h, scale in sizes:
            fn = "Content" + ("" if scale == 1 else f"@{scale}x") + ".png"
            save(banner((w, h)), d / fn)
            imgs.append({"filename": fn, "idiom": "tv", "scale": f"{scale}x"})
        (d / "Contents.json").write_text(json.dumps(
            {"images": imgs, "info": {"author": "xcode", "version": 1}}, indent=2))


# ── procedural demo artwork ─────────────────────────────────────────────────
PALETTES = [
    ("salt-iron", (26, 22, 30), (196, 128, 74), (12, 10, 14)),
    ("cascade", (18, 26, 38), (120, 158, 198), (8, 10, 14)),
    ("relay", (14, 18, 30), (86, 106, 168), (6, 8, 12)),
    ("outer-light", (30, 24, 20), (210, 176, 120), (10, 9, 10)),
    ("halcyon", (22, 30, 30), (120, 190, 176), (8, 12, 12)),
    ("quiet-orbit", (16, 16, 22), (150, 150, 170), (6, 6, 10)),
    ("north-of-nowhere", (24, 20, 28), (170, 130, 190), (9, 8, 12)),
    ("the-long-night", (12, 16, 24), (96, 128, 176), (5, 7, 11)),
]


def nebula(w, h, rng, p_albedo, p_light):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    a = np.zeros((h, w, 3), dtype=np.float32)
    horizon = h * rng.uniform(0.56, 0.74)

    # sky gradient
    t = np.clip(yy / horizon, 0, 1)[:, :, None]
    sky = np.array(p_albedo, dtype=np.float32)
    lit = np.array(p_light, dtype=np.float32)
    a += sky * (1 - t) + lit * 0.35 * (t ** 2)

    # sun / planet disc
    cx = w * rng.uniform(0.28, 0.72)
    cy = horizon * rng.uniform(0.30, 0.52)
    rad = min(w, h) * rng.uniform(0.16, 0.30)
    r = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    disc = (r < rad).astype(np.float32)
    a = a * (1 - disc[:, :, None]) + disc[:, :, None] * (lit * 1.25 + 26)
    # atmospheric halo
    halo = np.clip(1 - np.abs(r - rad) / (rad * 0.55), 0, 1) ** 3
    a += halo[:, :, None] * lit * 0.42

    # moons
    for _ in range(rng.integers(0, 3)):
        mx, my = w * rng.uniform(0.1, 0.9), horizon * rng.uniform(0.1, 0.8)
        mr = min(w, h) * rng.uniform(0.012, 0.035)
        m = np.clip(1 - (np.sqrt((xx - mx) ** 2 + (yy - my) ** 2) / mr) ** 2, 0, 1)
        a += m[:, :, None] * 140

    # ridge silhouettes (two layers)
    for layer, tone in [(0.13, 0.10), (0.0, 0.0)]:
        base = horizon + h * layer * 0.20
        amp = h * (0.06 + layer)
        f = rng.uniform(1.4, 3.2)
        ph = rng.uniform(0, 6)
        ridge = base + amp * np.sin(xx / w * f * 3.1 + ph) * np.sin(xx / w * 2.0 + ph * 0.7)
        mask = yy > ridge
        shade = np.float32(1 - tone) * 0.5
        a[mask] = a[mask] * shade

    # stars in the sky band
    stars = rng.random((h, w)) > 0.9986
    stars &= yy < horizon
    a[stars] = 255

    # grain
    a += rng.normal(0, 3.4, (h, w, 1))
    # vignette
    vx = (xx / w - 0.5) * 2
    vy = (yy / h - 0.5) * 2
    v = np.clip(1 - 0.55 * (vx ** 2 + vy ** 2) ** 0.9, 0.15, 1)[:, :, None]
    a *= v
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGB")


def build_demo():
    print("demo artwork")
    for i, (slug, c1, c2, c3) in enumerate(PALETTES):
        rng = np.random.default_rng(1000 + i)
        back = nebula(1600, 900, rng, c1, c2)
        save(back, DEMO / f"{slug}-back.jpg", quality=88)
        rng = np.random.default_rng(2000 + i)
        poster = nebula(600, 900, rng, c1, c2)
        # poster: heavier bottom gradient so the title block stays readable
        arr = np.asarray(poster).astype(np.float32)
        h = arr.shape[0]
        grad = np.linspace(1.0, 0.35, h, dtype=np.float32)[:, None, None]
        arr *= grad
        save(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)), DEMO / f"{slug}-poster.jpg", quality=88)
    # people portraits: backlit silhouettes — reads as intentional photography at
    # any size, needs no faces, and never looks like a broken image.
    names = ["ana", "tomas", "ines", "kaito", "mira", "dev", "sol", "ren"]
    glows = [(72, 86, 110), (96, 78, 62), (60, 78, 74), (84, 70, 96),
             (108, 92, 74), (66, 74, 92), (92, 86, 78), (74, 68, 84)]
    for i, n in enumerate(names):
        rng = np.random.default_rng(3000 + i)
        w = h = 600
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        glow = np.array(glows[i % len(glows)], dtype=np.float32)

        # background: a lit wall, brightest behind the shoulder line
        a = np.ones((h, w, 3), dtype=np.float32) * np.array([16, 16, 18], dtype=np.float32)
        pool = np.clip(1 - np.sqrt(((xx - w * 0.5) / (w * 0.62)) ** 2 +
                                   ((yy - h * 0.30) / (h * 0.46)) ** 2), 0, 1) ** 1.7
        a += pool[:, :, None] * (glow * 2.6)

        def blob(cx, cy, rx, ry, soft=0.03):
            d = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
            return np.clip((1 - d) / soft, 0, 1)

        cx = w * 0.5 + rng.uniform(-14, 14)
        head_y = h * 0.40
        head_rx, head_ry = w * 0.150, h * 0.180
        shoulders = blob(cx, h * 1.06, w * 0.47, h * 0.33)
        neck = blob(cx, head_y + head_ry * 1.05, w * 0.070, h * 0.10)
        head = blob(cx, head_y, head_rx, head_ry)
        hair = blob(cx, head_y - head_ry * 0.46, head_rx * 1.05, head_ry * 0.78)

        body = np.clip(shoulders + neck + head, 0, 1)
        body = np.maximum(body, np.clip(hair * 0.98, 0, 1) * (head > 0.02))
        # a whisper of fill light on the cheek so the head is not a pure hole
        fill = blob(cx - head_rx * 0.28, head_y + head_ry * 0.10, head_rx * 0.72, head_ry * 0.72, 0.35)
        ink = np.array([6, 6, 9], dtype=np.float32) + rng.uniform(0, 4)
        a = a * (1 - body[:, :, None] * 0.985) + body[:, :, None] * ink
        a += (body * fill)[:, :, None] * (glow * 0.30)

        # rim light: the bleeding edge of the silhouette, warmer and stronger on one side
        grown = np.maximum(np.clip(shoulders + neck + head, 0, 1),
                           np.clip(hair, 0, 1))
        inner = blob(cx, head_y, head_rx * 0.90, head_ry * 0.90) * 0
        rim = np.clip(blob(cx, head_y, head_rx * 1.045, head_ry * 1.045, 0.02)
                      - blob(cx, head_y, head_rx * 0.96, head_ry * 0.96, 0.02), 0, 1)
        rim += np.clip(blob(cx, h * 1.06, w * 0.485, h * 0.345, 0.02)
                       - blob(cx, h * 1.06, w * 0.455, h * 0.315, 0.02), 0, 1)
        side = np.clip(0.45 + (xx - cx) / (w * 0.9), 0.12, 1.0)
        a += (rim * side)[:, :, None] * (glow * 1.9 + 70)

        a += rng.normal(0, 1.8, (h, w, 1))
        v = np.clip(1 - 0.55 * (((xx / w - 0.5) * 2) ** 2 + ((yy / h - 0.5) * 2) ** 2) ** 1.2, 0.10, 1)
        a *= v[:, :, None]
        save(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), DEMO / f"person-{n}.jpg", quality=90)


def build_catalog_stub():
    (ASSETS / "Contents.json").write_text(json.dumps(
        {"info": {"author": "xcode", "version": 1}}, indent=2))
    accent = ASSETS / "AccentColor.colorset"
    accent.mkdir(parents=True, exist_ok=True)
    (accent / "Contents.json").write_text(json.dumps({
        "colors": [{"idiom": "universal",
                    "color": {"color-space": "srgb", "components": {
                        "red": "1.000", "green": "0.698", "blue": "0.349", "alpha": "1.000"}}}],
        "info": {"author": "xcode", "version": 1}}, indent=2))


if __name__ == "__main__":
    build_catalog_stub()
    build_icons()
    build_topshelf()
    build_demo()
    print("done")
