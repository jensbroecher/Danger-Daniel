"""Procedural Cardboard & Paper Craft Asset Generator for Paperfold Chronicles.

Generates seamless PBR cardboard/paper textures + normal maps, die-cut standee
sprites (with automatic cream/kraft cardboard border & dark-sepia ink outlines),
diorama background/foreground cutouts, and crafted cardboard HUD graphics.

Uses only Python stdlib + Pillow (PIL).
"""

from __future__ import annotations

import math
import os
import random
from pathlib import Path
from typing import Callable, List, Sequence, Tuple

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "textures"
SPR_DIR = ROOT / "assets" / "sprites"
UI_DIR = ROOT / "assets" / "ui"

for d in (TEX_DIR, SPR_DIR, UI_DIR):
    d.mkdir(parents=True, exist_ok=True)

# ---------------------------------------------------------------------------
# Palette (warm kraft cardboard, sepia ink, sage construction paper, brass)
# ---------------------------------------------------------------------------
INK = (44, 30, 20, 255)
INK_SOFT = (66, 46, 31, 255)
KRAFT_LIGHT = (212, 180, 134, 255)
KRAFT_MID = (189, 150, 104, 255)
KRAFT_DARK = (146, 110, 72, 255)
KRAFT_DEEP = (104, 76, 48, 255)
KRAFT_FLUTE = (48, 34, 22, 255)
DIE_CUT_CREAM = (228, 205, 168, 255)
DIE_CUT_EDGE = (108, 78, 50, 255)
MOSS_LIGHT = (126, 156, 86, 255)
MOSS_MID = (101, 132, 68, 255)
MOSS_DARK = (74, 102, 50, 255)
TAPE_COLOR = (236, 226, 200, 212)
GOLD_LIGHT = (242, 204, 92, 255)
GOLD_MID = (212, 166, 56, 255)
GOLD_DARK = (154, 110, 32, 255)
RED_PAPER = (196, 78, 62, 255)
RED_DARK = (142, 46, 36, 255)
SKIN = (242, 206, 174, 255)
SKIN_SHADE = (216, 176, 142, 255)
SAFARI_TAN = (204, 178, 128, 255)
SAFARI_SHADE = (168, 142, 96, 255)
SHORTS_OLIVE = (152, 132, 86, 255)
BOOT_BROWN = (112, 74, 46, 255)
PACK_BROWN = (138, 96, 62, 255)
STEEL_PAPER = (206, 212, 214, 255)
STEEL_SHADE = (148, 156, 162, 255)


def clamp(v: float, lo: float = 0.0, hi: float = 255.0) -> int:
    if v < lo:
        return int(lo)
    if v > hi:
        return int(hi)
    return int(v)


def height_to_normal(height_img: Image.Image, strength: float = 2.6) -> Image.Image:
    """Convert a grayscale L heightmap into a tangent-space RGB normal map (wrapping)."""
    w, h = height_img.size
    src = height_img.load()
    out = Image.new("RGB", (w, h), (128, 128, 255))
    dst = out.load()
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            dx = (src[xp, y] - src[xm, y]) * (strength / 255.0)
            dy = (src[x, yp] - src[x, ym]) * (strength / 255.0)
            nx = -dx
            ny = -dy
            nz = 1.0
            inv_len = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            dst[x, y] = (
                clamp((nx * inv_len * 0.5 + 0.5) * 255.0),
                clamp((ny * inv_len * 0.5 + 0.5) * 255.0),
                clamp((nz * inv_len * 0.5 + 0.5) * 255.0),
            )
    return out


def add_paper_grain(
    img: Image.Image,
    rng: random.Random,
    speckle_count: int = 1800,
    fiber_count: int = 140,
    tint_var: int = 10,
) -> Image.Image:
    """Overlay subtle wood-pulp speckles and short kraft fibers onto an RGBA image."""
    w, h = img.size
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for _ in range(speckle_count):
        x = rng.randint(0, w - 1)
        y = rng.randint(0, h - 1)
        r = rng.choice([0, 0, 1, 1, 1])
        if rng.random() < 0.65:
            c = (72, 48, 30, rng.randint(24, 64))
        else:
            c = (242, 224, 192, rng.randint(18, 48))
        if r == 0:
            od.point((x, y), fill=c)
        else:
            od.ellipse((x - r, y - r, x + r, y + r), fill=c)
    for _ in range(fiber_count):
        x = rng.randint(0, w - 1)
        y = rng.randint(0, h - 1)
        ang = rng.uniform(0, math.tau)
        ln = rng.uniform(4, 14)
        x2 = x + math.cos(ang) * ln
        y2 = y + math.sin(ang) * ln
        c = (94, 66, 42, rng.randint(20, 44)) if rng.random() < 0.7 else (238, 220, 188, rng.randint(18, 38))
        od.line((x, y, x2, y2), fill=c, width=1)
    # Mask grain strictly to existing alpha
    orig_a = img.split()[3]
    ov_a = ImageChops.multiply(overlay.split()[3], orig_a)
    overlay.putalpha(ov_a)
    return Image.alpha_composite(img, overlay)


def apply_marker_coloring(
    img: Image.Image,
    rng: random.Random,
    strength: float = 1.0,
) -> Image.Image:
    """Apply subtle hand-colored felt-tip pen / marker stroke texture to colored fills.

    Skips transparent pixels and dark ink outlines so linework stays crisp while
    greens, golds, blues, and tans show diagonal stroke bands, slight overlap
    darkening, and sparse warm kraft-paper show-through streaks.
    """
    if strength <= 0.01:
        return img
    out = img.convert("RGBA").copy()
    w, h = out.size
    px = out.load()

    # Periodic diagonal stroke axis (~32 degrees)
    ang = rng.uniform(0.46, 0.64)
    ca, sa = math.cos(ang), math.sin(ang)
    freq_a = rng.uniform(0.11, 0.16)
    freq_b = rng.uniform(0.032, 0.052)
    phase_a = rng.uniform(0.0, math.tau)
    phase_b = rng.uniform(0.0, math.tau)

    for y in range(h):
        sy = y * sa
        cy = y * ca
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 110:
                continue
            avg = (r + g + b) / 3.0
            # Keep dark sepia ink outlines & crisp white highlights clean
            if avg < 66.0 or avg > 246.0:
                continue
            # Slight color intensity mask so muted neutrals shift less than painted colors
            spread = max(r, g, b) - min(r, g, b)
            u = x * ca + sy
            v = -x * sa + cy
            # Diagonal felt-tip stroke bands + along-stroke pressure wobble
            band = math.sin(v * freq_a + phase_a + math.sin(u * freq_b + phase_b) * 0.9)
            overlap = math.sin(v * freq_a * 2.13 + phase_b) * 0.45
            # Imperfect slightly uneven pen lightness (-14..+14 scaled by strength)
            shade = 1.0 + (band * 0.055 + overlap * 0.038) * strength
            # Occasional subtle uncolored kraft show-through along dry marker streaks
            show_t = 0.0
            if spread > 18 and band > 0.78 and overlap > 0.18:
                show_t = min(0.28, (band - 0.78) * 1.15 * strength)
            nr = r * shade
            ng = g * shade
            nb = b * shade
            if show_t > 0.0:
                nr = nr * (1.0 - show_t) + 212.0 * show_t
                ng = ng * (1.0 - show_t) + 180.0 * show_t
                nb = nb * (1.0 - show_t) + 134.0 * show_t
            px[x, y] = (clamp(nr), clamp(ng), clamp(nb), a)
    return out


def apply_die_cut_border(
    img: Image.Image,
    border_px: int = 12,
    edge_px: int = 4,
    fill_color: Tuple[int, int, int, int] = DIE_CUT_CREAM,
    edge_color: Tuple[int, int, int, int] = DIE_CUT_EDGE,
    add_grain: bool = True,
    seed: int = 42,
    marker_strength: float = 0.85,
) -> Image.Image:
    """Wrap any transparent RGBA drawing in a crisp scissored cardboard border."""
    w, h = img.size
    alpha = img.split()[3]

    # Hand-colored felt-tip pen finish on the interior cutout artwork
    if marker_strength > 0.01:
        img = apply_marker_coloring(img, random.Random(seed + 777), strength=marker_strength)

    # Outer dark scissor edge
    outer_size = (border_px + edge_px) * 2 + 1
    outer_mask = alpha.filter(ImageFilter.MaxFilter(outer_size))
    outer_mask = outer_mask.filter(ImageFilter.GaussianBlur(0.8)).point(lambda p: 255 if p > 80 else 0)

    # Cream/kraft die-cut margin
    inner_size = border_px * 2 + 1
    inner_mask = alpha.filter(ImageFilter.MaxFilter(inner_size))
    inner_mask = inner_mask.filter(ImageFilter.GaussianBlur(0.8)).point(lambda p: 255 if p > 80 else 0)

    result = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    edge_layer = Image.new("RGBA", (w, h), edge_color)
    edge_layer.putalpha(outer_mask)
    result = Image.alpha_composite(result, edge_layer)

    fill_layer = Image.new("RGBA", (w, h), fill_color)
    fill_layer.putalpha(inner_mask)
    result = Image.alpha_composite(result, fill_layer)

    if add_grain:
        rng = random.Random(seed)
        result = add_paper_grain(result, rng, speckle_count=900, fiber_count=70)

    result = Image.alpha_composite(result, img)
    return result


def finish_sprite(
    hi_img: Image.Image,
    target_size: Tuple[int, int],
    border_px: int = 12,
    edge_px: int = 4,
    fill_color: Tuple[int, int, int, int] = DIE_CUT_CREAM,
    seed: int = 1,
    marker_strength: float = 0.85,
) -> Image.Image:
    if border_px > 0:
        hi_img = apply_die_cut_border(
            hi_img,
            border_px=border_px,
            edge_px=edge_px,
            fill_color=fill_color,
            seed=seed,
            marker_strength=marker_strength,
        )
    return hi_img.resize(target_size, Image.Resampling.LANCZOS)


# ---------------------------------------------------------------------------
# 1. Seamless 3D Cardboard & Paper Textures + Normal Maps
# ---------------------------------------------------------------------------
def gen_cardboard_face(size: int = 512, base: Tuple[int, int, int] = (189, 150, 104), name: str = "cardboard_face", glyph_strength: float = 0.0, dark: bool = False):
    rng = random.Random(101 if not dark else 202)
    img = Image.new("RGB", (size, size), base)
    hmap = Image.new("L", (size, size), 128)
    px = img.load()
    hx = hmap.load()

    rib_freq = 24.0 if not dark else 18.0
    for y in range(size):
        vy = y / size
        # Gentle mottled kraft variation (periodic!)
        wave_y = math.sin(vy * math.tau * 2.0) * 3.5 + math.cos(vy * math.tau * 5.0) * 1.8
        for x in range(size):
            vx = x / size
            rib = math.sin(vx * math.tau * rib_freq) * 0.5 + 0.5
            rib_val = (rib - 0.5) * (10.0 if not dark else 7.0)
            mottle = wave_y + math.sin((vx * 3.0 + vy * 2.0) * math.tau) * 3.0
            n = (rng.random() - 0.5) * (11.0 if not dark else 9.0)
            delta = rib_val + mottle + n
            px[x, y] = (
                clamp(base[0] + delta),
                clamp(base[1] + delta * 0.88),
                clamp(base[2] + delta * 0.72),
            )
            hx[x, y] = clamp(128 + rib_val * 2.4 + n * 1.3)

    d = ImageDraw.Draw(img)
    hd = ImageDraw.Draw(hmap)

    # Subtle kraft fibers & pulp flecks
    for _ in range(320):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        ang = rng.uniform(0, math.tau)
        ln = rng.uniform(6, 22)
        c = (clamp(base[0] - 32), clamp(base[1] - 28), clamp(base[2] - 22)) if rng.random() < 0.72 else (clamp(base[0] + 24), clamp(base[1] + 20), clamp(base[2] + 15))
        d.line((x, y, x + math.cos(ang) * ln, y + math.sin(ang) * ln), fill=c, width=1)
        hd.line((x, y, x + math.cos(ang) * ln, y + math.sin(ang) * ln), fill=112, width=1)

    for _ in range(2800):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        r = 1 if rng.random() < 0.3 else 0
        c = (clamp(base[0] - 48), clamp(base[1] - 42), clamp(base[2] - 32)) if rng.random() < 0.7 else (clamp(base[0] + 28), clamp(base[1] + 22), clamp(base[2] + 14))
        if r == 0:
            d.point((x, y), fill=c)
        else:
            d.ellipse((x, y, x + 1, y + 1), fill=c)

    # Subtle horizontal crease lines
    for cy in (128, 384):
        if rng.random() < 0.8:
            c = (clamp(base[0] - 20), clamp(base[1] - 18), clamp(base[2] - 14))
            d.line((0, cy, size, cy), fill=c, width=1)
            hd.line((0, cy, size, cy), fill=104, width=2)

    if glyph_strength > 0.0:
        # Carved Mayan / Aztec meander stone frieze pattern
        rows = 4
        cols = 4
        cw = size // cols
        rh = size // rows
        ink_col = (clamp(base[0] - 68), clamp(base[1] - 58), clamp(base[2] - 44))
        hi_col = (clamp(base[0] + 22), clamp(base[1] + 18), clamp(base[2] + 12))
        for ry in range(rows):
            y0 = ry * rh
            # Block seam
            d.line((0, y0, size, y0), fill=ink_col, width=4)
            d.line((0, y0 + 3, size, y0 + 3), fill=hi_col, width=2)
            hd.line((0, y0, size, y0), fill=64, width=5)
            for cx in range(cols):
                x0 = cx * cw
                offset_x = (cw // 2) if (ry % 2 == 1) else 0
                bx = (x0 + offset_x) % size
                d.line((bx, y0, bx, y0 + rh), fill=ink_col, width=3)
                hd.line((bx, y0, bx, y0 + rh), fill=72, width=4)
                # Geometric square spiral motif inside tile
                pad = 16
                x1, y1 = x0 + pad, y0 + pad
                x2, y2 = x0 + cw - pad, y0 + rh - pad
                pts = [
                    (x1, y2),
                    (x1, y1),
                    (x2, y1),
                    (x2, y2 - 14),
                    (x1 + 18, y2 - 14),
                    (x1 + 18, y1 + 18),
                    (x2 - 18, y1 + 18),
                    (x2 - 18, y2 - 32),
                    (x1 + 36, y2 - 32),
                ]
                if ry % 2 == 1:
                    pts = [(x0 + cw - (p[0] - x0), p[1]) for p in pts]
                d.line(pts, fill=ink_col, width=5, joint="curve")
                d.line([(p[0] + 2, p[1] + 2) for p in pts], fill=hi_col, width=2, joint="curve")
                hd.line(pts, fill=54, width=6, joint="curve")

    # Subtle hand-colored marker wash on carved stone frieze blocks
    if glyph_strength > 0.0 and not dark:
        rgba = apply_marker_coloring(img.convert("RGBA"), random.Random(707), strength=0.45)
        img = rgba.convert("RGB")
    img.save(TEX_DIR / f"{name}.png")
    height_to_normal(hmap, strength=3.0 if glyph_strength > 0 else 1.8).save(TEX_DIR / f"{name}_normal.png")


def gen_cardboard_edge():
    """Exposed corrugated cardboard edge with crisp sinusoidal wave flutes."""
    w, h = 512, 128
    img = Image.new("RGB", (w, h), (44, 30, 20))
    hmap = Image.new("L", (w, h), 36)
    d = ImageDraw.Draw(img)
    hd = ImageDraw.Draw(hmap)
    rng = random.Random(303)

    liner_h = 22
    # Top and bottom kraft liners
    for y in range(h):
        in_top = y < liner_h
        in_bot = y >= h - liner_h
        if in_top or in_bot:
            for x in range(w):
                n = (rng.random() - 0.5) * 14
                shade = 1.0 - (0.12 if y in (liner_h - 1, h - liner_h) else 0.0)
                c = (
                    clamp((198 + n) * shade),
                    clamp((160 + n * 0.85) * shade),
                    clamp((112 + n * 0.72) * shade),
                )
                img.putpixel((x, y), c)
                hmap.putpixel((x, y), 218)
        else:
            # Deep cavity inside corrugation
            depth = abs(y - h * 0.5) / (h * 0.5 - liner_h)
            base_v = 34 + depth * 18
            for x in range(w):
                n = (rng.random() - 0.5) * 6
                img.putpixel((x, y), (clamp(base_v + 12 + n), clamp(base_v + 4 + n * 0.7), clamp(base_v - 4 + n * 0.5)))

    # Crisp sinusoidal corrugation flutes (seamless across 512 px -> exact integer cycles)
    cycles = 16
    top_y = liner_h + 4
    bot_y = h - liner_h - 5
    mid_y = (top_y + bot_y) * 0.5
    amp = (bot_y - top_y) * 0.5

    wave_pts = []
    shadow_pts = []
    for x in range(-4, w + 6, 2):
        t = (x / w) * math.tau * cycles
        wy = mid_y + math.sin(t) * amp
        wave_pts.append((x, wy))
        shadow_pts.append((x + 3, wy + 3))

    # Recessed shadow under wave
    d.line(shadow_pts, fill=(24, 15, 10), width=11, joint="curve")
    # Dark outer kraft flute
    d.line(wave_pts, fill=(132, 94, 58), width=11, joint="curve")
    # Warm highlight ridge on wave
    d.line([(p[0], p[1] - 1) for p in wave_pts], fill=(204, 166, 118), width=6, joint="curve")
    d.line([(p[0], p[1] - 2) for p in wave_pts], fill=(224, 192, 146), width=2, joint="curve")

    hd.line(wave_pts, fill=232, width=12, joint="curve")

    # Crisp dark liner seam lines
    d.line((0, liner_h, w, liner_h), fill=(72, 48, 30), width=3)
    d.line((0, h - liner_h, w, h - liner_h), fill=(72, 48, 30), width=3)

    img.save(TEX_DIR / "cardboard_edge.png")
    height_to_normal(hmap, strength=4.2).save(TEX_DIR / "cardboard_edge_normal.png")


def gen_paper_moss():
    """Torn/cut sage-green construction paper moss overhang (horizontally seamless)."""
    w, h = 512, 192
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hmap = Image.new("L", (w, h), 90)
    d = ImageDraw.Draw(img)
    hd = ImageDraw.Draw(hmap)
    rng = random.Random(404)

    # Periodic jagged silhouette
    pts = [(0, 0)]
    steps = 32
    heights = [rng.uniform(48, 128) for _ in range(steps)]
    for i in range(steps + 1):
        x = (i / steps) * w
        y = heights[i % steps]
        # Extra sharp notch between some segments
        if i % 4 == 2:
            y = min(158, y + rng.uniform(14, 34))
        elif i % 5 == 0:
            y = max(34, y - rng.uniform(12, 22))
        pts.append((x, y))
    pts.append((w, 0))

    # Thin cream paper cut backing slightly below
    edge_pts = [(p[0], p[1] + 5 if p[1] > 0 else 0) for p in pts]
    d.polygon(edge_pts, fill=(198, 184, 148, 255))
    d.polygon(pts, fill=MOSS_MID)
    hd.polygon(pts, fill=190)

    # Layered lighter & darker construction paper leaf clumps
    for i in range(18):
        cx = (i / 18.0) * w + rng.uniform(-10, 10)
        cy = rng.uniform(12, 62)
        rx = rng.uniform(18, 42)
        ry = rng.uniform(14, 34)
        col = MOSS_LIGHT if i % 2 == 0 else MOSS_DARK
        for ox in (0, w, -w):
            d.ellipse((cx + ox - rx, cy - ry, cx + ox + rx, cy + ry), fill=col)
            hd.ellipse((cx + ox - rx, cy - ry, cx + ox + rx, cy + ry), fill=215 if i % 2 == 0 else 160)

    # Inked edge along bottom cut
    d.line(pts[1:-1], fill=(52, 70, 34, 230), width=4, joint="curve")
    img = apply_marker_coloring(img, random.Random(405), strength=0.55)
    img = add_paper_grain(img, rng, speckle_count=900, fiber_count=80)
    img.save(TEX_DIR / "paper_moss.png")
    height_to_normal(hmap, strength=2.4).save(TEX_DIR / "paper_moss_normal.png")


def gen_masking_tape():
    w, h = 256, 96
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(505)

    pts = []
    # Torn left edge
    for y in range(12, h - 10, 8):
        pts.append((10 + rng.uniform(-5, 6), y))
    # Top/right torn edge
    for y in range(h - 12, 10, -8):
        pts.append((w - 10 + rng.uniform(-6, 5), y))

    d.polygon(pts, fill=TAPE_COLOR)
    d.line(pts + [pts[0]], fill=(182, 168, 138, 190), width=2)
    # Subtle crinkle lines
    for _ in range(16):
        x = rng.randint(18, w - 18)
        d.line((x, 14, x + rng.randint(-14, 14), h - 14), fill=(252, 246, 228, 70), width=2)
    img = add_paper_grain(img, rng, speckle_count=300, fiber_count=25)
    img.save(TEX_DIR / "masking_tape.png")


# ---------------------------------------------------------------------------
# 2. Die-Cut Standee Sprites (Adventurer, Weapons, Enemies, Props)
# ---------------------------------------------------------------------------
def draw_adventurer(pose: str = "idle") -> Image.Image:
    """Draw the charming cardboard cutout explorer at 512x512 (supersampled 2x)."""
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Pose transforms
    lean = 0
    l_leg_ang = -8
    r_leg_ang = 8
    l_arm_ang = -12
    r_arm_ang = 12
    bob = 0

    if pose == "run_1":
        lean = 10
        l_leg_ang = -42
        r_leg_ang = 38
        l_arm_ang = 44
        r_arm_ang = -46
        bob = -14
    elif pose == "run_2":
        lean = 8
        l_leg_ang = 34
        r_leg_ang = -36
        l_arm_ang = -38
        r_arm_ang = 42
        bob = -6
    elif pose == "jump":
        lean = 6
        l_leg_ang = -48
        r_leg_ang = 30
        l_arm_ang = -52
        r_arm_ang = -64
        bob = -18
    elif pose == "slash":
        lean = 16
        l_leg_ang = -26
        r_leg_ang = 24
        l_arm_ang = -30
        r_arm_ang = -18
        bob = 4
    elif pose == "shoot":
        lean = 4
        l_leg_ang = -20
        r_leg_ang = 18
        l_arm_ang = -8
        r_arm_ang = 0
        bob = 4
    # Adventurer Vine-Hanging Pose (both hands gripping overhead liana!)
    elif pose == "vine_hang":
        lean = 4
        l_leg_ang = -30
        r_leg_ang = -12
        l_arm_ang = -152
        r_arm_ang = -168
        bob = 12
    elif pose == "ko":
        lean = -6
        l_leg_ang = -32
        r_leg_ang = 32
        l_arm_ang = -125
        r_arm_ang = 125
        bob = 6

    cx = 252 + lean
    hip_y = 326 + bob
    shoulder_y = 228 + bob
    head_y = 160 + bob

    def limb(x0, y0, length, width, angle_deg, color, outline=INK, boot=False, hand=False):
        ang = math.radians(angle_deg)
        x1 = x0 + math.sin(ang) * length
        y1 = y0 + math.cos(ang) * length
        d.line((x0, y0, x1, y1), fill=outline, width=width + 12)
        d.line((x0, y0, x1, y1), fill=color, width=width)
        d.ellipse((x0 - width / 2, y0 - width / 2, x0 + width / 2, y0 + width / 2), fill=color)
        d.ellipse((x1 - width / 2, y1 - width / 2, x1 + width / 2, y1 + width / 2), fill=color)
        if boot:
            bx, by = x1 + 8, y1 + 8
            d.rounded_rectangle((x1 - 22, y1 - 8, bx + 28, by + 22), radius=10, fill=BOOT_BROWN, outline=INK, width=7)
            d.line((x1 - 18, by + 15, bx + 24, by + 15), fill=(72, 46, 26, 255), width=6)
        if hand:
            d.ellipse((x1 - 17, y1 - 17, x1 + 17, y1 + 17), fill=SKIN, outline=INK, width=6)

    # Backpack behind torso
    d.rounded_rectangle((cx - 88, shoulder_y - 6, cx - 22, hip_y - 12), radius=18, fill=PACK_BROWN, outline=INK, width=8)
    d.rectangle((cx - 82, shoulder_y + 22, cx - 28, shoulder_y + 38), fill=(110, 74, 44, 255), outline=INK, width=5)
    # Bedroll on top of pack
    d.rounded_rectangle((cx - 88, shoulder_y - 26, cx - 32, shoulder_y + 4), radius=12, fill=(168, 146, 98, 255), outline=INK, width=6)

    # Back arm (left)
    if pose == "shoot":
        limb(cx - 22, shoulder_y + 14, 72, 26, 78, SAFARI_SHADE, hand=True)
    else:
        limb(cx - 26, shoulder_y + 14, 74, 26, l_arm_ang, SAFARI_SHADE, hand=True)

    # Back leg
    limb(cx - 18, hip_y + 8, 92, 30, l_leg_ang, SKIN_SHADE, boot=True)
    # Back short cuff
    ang = math.radians(l_leg_ang)
    d.line((cx - 18, hip_y + 4, cx - 18 + math.sin(ang) * 44, hip_y + 4 + math.cos(ang) * 44), fill=INK, width=48)
    d.line((cx - 18, hip_y + 4, cx - 18 + math.sin(ang) * 44, hip_y + 4 + math.cos(ang) * 44), fill=(128, 110, 72, 255), width=36)

    # Front leg
    limb(cx + 16, hip_y + 8, 92, 30, r_leg_ang, SKIN, boot=True)
    ang = math.radians(r_leg_ang)
    d.line((cx + 16, hip_y + 4, cx + 16 + math.sin(ang) * 46, hip_y + 4 + math.cos(ang) * 46), fill=INK, width=50)
    d.line((cx + 16, hip_y + 4, cx + 16 + math.sin(ang) * 46, hip_y + 4 + math.cos(ang) * 46), fill=SHORTS_OLIVE, width=38)

    # Shorts pelvis
    d.rounded_rectangle((cx - 42, hip_y - 26, cx + 44, hip_y + 24), radius=14, fill=SHORTS_OLIVE, outline=INK, width=8)

    # Torso safari shirt
    torso_pts = [(cx - 40, shoulder_y - 8), (cx + 42, shoulder_y - 8), (cx + 46, hip_y - 12), (cx - 44, hip_y - 12)]
    d.polygon(torso_pts, fill=SAFARI_TAN, outline=INK, width=8)
    # Shirt shading & pocket
    d.rectangle((cx - 40, shoulder_y, cx - 12, hip_y - 18), fill=SAFARI_SHADE)
    d.rounded_rectangle((cx + 2, shoulder_y + 28, cx + 30, shoulder_y + 56), radius=4, fill=(182, 156, 108, 255), outline=INK, width=5)
    # Leather belt + brass buckle
    d.rectangle((cx - 46, hip_y - 28, cx + 46, hip_y - 6), fill=BOOT_BROWN, outline=INK, width=6)
    d.rectangle((cx + 4, hip_y - 30, cx + 26, hip_y - 4), fill=GOLD_MID, outline=INK, width=5)
    # Backpack strap across chest
    d.line((cx - 24, shoulder_y - 6, cx + 30, hip_y - 24), fill=PACK_BROWN, width=16)
    d.line((cx - 24, shoulder_y - 6, cx + 30, hip_y - 24), fill=INK, width=3)

    # Neck
    d.rectangle((cx - 12, head_y + 22, cx + 16, shoulder_y + 6), fill=SKIN, outline=INK, width=6)

    # Head
    d.ellipse((cx - 46, head_y - 46, cx + 52, head_y + 48), fill=SKIN, outline=INK, width=8)
    # Ear
    d.ellipse((cx - 52, head_y - 6, cx - 32, head_y + 18), fill=SKIN_SHADE, outline=INK, width=6)
    # Hair tuft
    d.polygon([(cx - 42, head_y - 2), (cx - 46, head_y - 34), (cx + 12, head_y - 38), (cx - 22, head_y - 14)], fill=(96, 62, 36, 255), outline=INK, width=5)
    # Eye + eyebrow + cheerful smile (or X-eye & surprised O-mouth for KO!)
    if pose == "ko":
        d.line((cx + 15, head_y - 11, cx + 31, head_y + 7), fill=INK, width=6)
        d.line((cx + 31, head_y - 11, cx + 15, head_y + 7), fill=INK, width=6)
        d.line((cx + 10, head_y - 24, cx + 36, head_y - 16), fill=INK, width=5)
        d.ellipse((cx + 14, head_y + 10, cx + 32, head_y + 28), fill=(112, 48, 36, 255), outline=INK, width=5)
    else:
        d.ellipse((cx + 18, head_y - 8, cx + 30, head_y + 8), fill=INK)
        d.ellipse((cx + 22, head_y - 5, cx + 27, head_y + 0), fill=(255, 255, 255, 255))
        d.arc((cx + 10, head_y - 24, cx + 38, head_y - 10), start=200, end=340, fill=INK, width=5)
        d.arc((cx + 10, head_y + 8, cx + 38, head_y + 28), start=15, end=155, fill=INK, width=6)
        # Cheek blush
        d.ellipse((cx + 2, head_y + 8, cx + 16, head_y + 18), fill=(230, 148, 128, 140))

    # Iconic Pith Helmet! (popped slightly off head in KO pose!)
    hy = head_y - (16 if pose == "ko" else 0)
    hx_shift = -8 if pose == "ko" else 0
    d.pieslice((cx - 58 + hx_shift, hy - 98, cx + 60 + hx_shift, hy + 22), start=180, end=360, fill=(216, 190, 138, 255), outline=INK, width=8)
    # Helmet dome highlight & band
    d.arc((cx - 42 + hx_shift, hy - 88, cx + 38 + hx_shift, hy - 24), start=200, end=320, fill=(242, 224, 182, 255), width=8)
    d.rectangle((cx - 54 + hx_shift, hy - 44, cx + 56 + hx_shift, hy - 28), fill=BOOT_BROWN, outline=INK, width=6)
    # Wide brim
    d.ellipse((cx - 82 + hx_shift, hy - 40, cx + 86 + hx_shift, hy - 8), fill=(202, 174, 120, 255), outline=INK, width=8)
    d.ellipse((cx - 10 + hx_shift, hy - 102, cx + 14 + hx_shift, hy - 88), fill=(192, 162, 108, 255), outline=INK, width=6)

    # Front arm (right)
    if pose == "slash":
        limb(cx + 20, shoulder_y + 12, 74, 28, 95, SAFARI_TAN, hand=True)
    elif pose == "shoot":
        limb(cx + 18, shoulder_y + 12, 68, 28, 88, SAFARI_TAN, hand=True)
    else:
        limb(cx + 16, shoulder_y + 12, 72, 28, r_arm_ang, SAFARI_TAN, hand=True)
    # Short sleeve cuff
    d.ellipse((cx + 2, shoulder_y - 4, cx + 38, shoulder_y + 34), fill=SAFARI_TAN, outline=INK, width=6)

    return finish_sprite(img, (256, 256), border_px=14, edge_px=4, seed=10 + len(pose))


def draw_weapons_and_fx():
    # Machete
    m = Image.new("RGBA", (384, 192), (0, 0, 0, 0))
    d = ImageDraw.Draw(m)
    # Handle
    d.rounded_rectangle((28, 86, 118, 122), radius=12, fill=BOOT_BROWN, outline=INK, width=8)
    # Tape wrap
    for tx in (44, 68, 92):
        d.line((tx, 88, tx + 10, 120), fill=TAPE_COLOR[:3] + (255,), width=7)
    # Brass guard
    d.rounded_rectangle((112, 72, 130, 134), radius=6, fill=GOLD_MID, outline=INK, width=7)
    # Curved blade
    blade = [(126, 82), (288, 66), (344, 86), (326, 116), (126, 120)]
    d.polygon(blade, fill=STEEL_PAPER, outline=INK, width=8)
    d.polygon([(128, 102), (326, 102), (322, 114), (128, 116)], fill=STEEL_SHADE)
    d.line((138, 88, 286, 74), fill=(250, 252, 252, 255), width=6)
    finish_sprite(m, (192, 96), border_px=9, edge_px=3, seed=21).save(SPR_DIR / "weapon_machete.png")

    # Upgraded Wide Crescent Torn-Paper Slash Arc VFX (cream body + gleaming silver-foil edge + motion lines)
    s = Image.new("RGBA", (448, 448), (0, 0, 0, 0))
    sd = ImageDraw.Draw(s)
    outer = []
    mid = []
    inner = []
    for i in range(31):
        u = i / 30.0
        a = math.radians(-82.0 + u * 164.0)
        t = 1.0 - abs(u - 0.5) * 2.0
        r_out = 204.0 + t * 28.0
        thick = 94.0 * (t ** 0.62) + 6.0
        outer.append((96.0 + math.cos(a) * r_out, 224.0 + math.sin(a) * (r_out * 0.94)))
        mid.append((96.0 + math.cos(a) * (r_out - thick * 0.36), 224.0 + math.sin(a) * ((r_out - thick * 0.36) * 0.94)))
        inner.append((96.0 + math.cos(a) * (r_out - thick), 224.0 + math.sin(a) * ((r_out - thick) * 0.94)))
    arc_poly = outer + list(reversed(inner))
    sd.polygon(arc_poly, fill=(250, 244, 220, 248), outline=INK, width=5)
    # Gleaming silver-foil outer blade band
    foil_poly = outer + list(reversed(mid))
    sd.polygon(foil_poly, fill=(232, 244, 248, 255))
    sd.line(outer[1:-1], fill=(255, 255, 255, 255), width=9)
    # Dynamic sepia speed lines inside swoosh
    sd.line(mid[4:-4], fill=(162, 134, 98, 210), width=4)
    sd.line([(p[0] - 8, p[1]) for p in mid[8:-8]], fill=(120, 92, 62, 180), width=3)
    # Small paper spark glints along tip
    for gx, gy, gr in ((266, 98, 12), (298, 178, 15), (272, 336, 11)):
        sd.polygon([(gx, gy - gr), (gx + gr * 0.45, gy), (gx, gy + gr), (gx - gr * 0.45, gy)], fill=(255, 246, 198, 255), outline=INK, width=3)
    finish_sprite(s, (224, 224), border_px=0, seed=22).save(SPR_DIR / "vfx_slash_arc.png")

    # Cardboard Crossbow
    cb = Image.new("RGBA", (384, 224), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cb)
    # Stock
    cd.rounded_rectangle((36, 98, 284, 134), radius=10, fill=KRAFT_DARK, outline=INK, width=8)
    cd.polygon([(28, 134), (96, 128), (74, 178), (22, 168)], fill=BOOT_BROWN, outline=INK, width=8)
    # Prod / Bow limbs
    cd.polygon([(242, 32), (274, 42), (258, 186), (228, 196)], fill=KRAFT_LIGHT, outline=INK, width=8)
    cd.line((254, 40, 148, 114, 242, 188), fill=(232, 216, 186, 255), width=6)
    # Loaded bolt tip
    cd.line((138, 106, 336, 106), fill=BOOT_BROWN, width=10)
    cd.polygon([(318, 92), (358, 106), (318, 120)], fill=STEEL_PAPER, outline=INK, width=6)
    cd.polygon([(126, 94), (164, 106), (126, 118)], fill=RED_PAPER, outline=INK, width=5)
    finish_sprite(cb, (192, 112), border_px=9, edge_px=3, seed=23).save(SPR_DIR / "weapon_crossbow.png")

    # Brass / Kraft Flashlight
    fl = Image.new("RGBA", (256, 144), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fl)
    fd.rounded_rectangle((28, 48, 166, 98), radius=12, fill=KRAFT_DARK, outline=INK, width=8)
    fd.polygon([(156, 44), (218, 26), (218, 120), (156, 102)], fill=GOLD_MID, outline=INK, width=8)
    fd.ellipse((202, 28, 232, 118), fill=(255, 246, 186, 255), outline=INK, width=7)
    fd.rounded_rectangle((86, 36, 120, 52), radius=6, fill=RED_PAPER, outline=INK, width=5)
    finish_sprite(fl, (128, 72), border_px=8, edge_px=3, seed=24).save(SPR_DIR / "weapon_flashlight.png")

    # Recoverable Crossbow Bolt (horizontal pointing +X)
    b = Image.new("RGBA", (320, 128), (0, 0, 0, 0))
    bd = ImageDraw.Draw(b)
    # Wooden dowel shaft
    bd.rectangle((48, 55, 252, 73), fill=(182, 132, 78, 255), outline=INK, width=6)
    bd.line((54, 60, 246, 60), fill=(216, 174, 118, 255), width=4)
    # Red/cream paper fletching
    bd.polygon([(26, 34), (92, 54), (92, 62), (42, 62)], fill=RED_PAPER, outline=INK, width=5)
    bd.polygon([(26, 94), (92, 74), (92, 66), (42, 66)], fill=RED_PAPER, outline=INK, width=5)
    bd.line((44, 42, 82, 56), fill=DIE_CUT_CREAM, width=3)
    bd.line((44, 86, 82, 72), fill=DIE_CUT_CREAM, width=3)
    # Foil steel broadhead tip
    bd.polygon([(228, 36), (302, 64), (228, 92), (244, 64)], fill=STEEL_PAPER, outline=INK, width=6)
    bd.line((242, 46, 290, 64), fill=(252, 252, 252, 255), width=4)
    finish_sprite(b, (160, 64), border_px=9, edge_px=3, seed=25).save(SPR_DIR / "projectile_bolt.png")


def draw_spider(frame: int = 0) -> Image.Image:
    S = 440
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    body_y = 228 + (frame * 10 - 5)
    leg_shift = 22 if frame == 0 else -18

    # 8 Segmented cardboard legs (4 left, 4 right)
    for side in (-1, 1):
        for i in range(4):
            y0 = body_y + (i - 1.5) * 18
            x0 = 220 + side * 42
            knee_x = 220 + side * (98 + i * 24)
            knee_y = body_y - 68 + i * 22 + (leg_shift if i % 2 == 0 else -leg_shift) * 0.5
            foot_x = 220 + side * (128 + i * 22)
            foot_y = 362 - (i % 2) * (12 if frame == 0 else 0)
            pts = [(x0, y0), (knee_x, knee_y), (foot_x, foot_y)]
            d.line(pts, fill=INK, width=26, joint="curve")
            d.line(pts, fill=(108, 78, 54, 255), width=14, joint="curve")
            d.ellipse((knee_x - 10, knee_y - 10, knee_x + 10, knee_y + 10), fill=(138, 102, 72, 255), outline=INK, width=4)

    # Abdomen
    d.ellipse((118, body_y - 78, 266, body_y + 62), fill=(96, 68, 46, 255), outline=INK, width=9)
    d.ellipse((142, body_y - 52, 232, body_y + 12), fill=(128, 92, 62, 255))
    # Subtle chevron markings
    d.line((158, body_y - 26, 186, body_y - 44, 214, body_y - 26), fill=(198, 160, 110, 255), width=7)
    d.line((164, body_y - 4, 186, body_y - 20, 208, body_y - 4), fill=(198, 160, 110, 255), width=6)

    # Head / cephalothorax
    d.ellipse((202, body_y - 48, 318, body_y + 52), fill=(84, 58, 40, 255), outline=INK, width=9)
    # Expressive cardboard eyes
    for ex, ey, er in ((258, body_y - 10, 14), (288, body_y - 6, 11), (242, body_y + 6, 8)):
        d.ellipse((ex - er, ey - er, ex + er, ey + er), fill=(242, 224, 186, 255), outline=INK, width=4)
        d.ellipse((ex - er // 2 + 2, ey - er // 2, ex + er // 2 + 2, ey + er // 2), fill=INK)
    # Fangs
    d.polygon([(274, body_y + 34), (288, body_y + 72), (298, body_y + 34)], fill=DIE_CUT_CREAM, outline=INK, width=5)
    d.polygon([(246, body_y + 36), (258, body_y + 70), (268, body_y + 36)], fill=DIE_CUT_CREAM, outline=INK, width=5)

    # Legs connect directly into bottom kraft base tab
    d.rounded_rectangle((148, 356, 292, 378), radius=8, fill=KRAFT_DARK, outline=INK, width=6)
    return finish_sprite(img, (220, 220), border_px=13, edge_px=4, seed=31 + frame)


def draw_guardian(pose: str = "idle_1") -> Image.Image:
    """Cardboard cutout Mayan/Aztec temple guardian warrior."""
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    step = -14 if pose == "idle_1" else (14 if pose == "idle_2" else 24)
    blade_ang = 38 if pose == "idle_1" else (24 if pose == "idle_2" else 78)
    cx = 256

    # Feathered headdress behind head
    for i in range(-4, 5):
        ang = math.radians(i * 19 - 90)
        fx = cx + math.cos(ang) * 108
        fy = 160 + math.sin(ang) * 112
        col = MOSS_LIGHT if i % 2 == 0 else KRAFT_LIGHT
        d.line((cx, 160, fx, fy), fill=INK, width=30)
        d.line((cx, 160, fx, fy), fill=col, width=18)
        d.ellipse((fx - 12, fy - 12, fx + 12, fy + 12), fill=RED_PAPER if i % 3 == 0 else GOLD_MID, outline=INK, width=4)

    # Legs
    d.line((cx - 24, 326, cx - 28 - step, 434), fill=INK, width=36)
    d.line((cx - 24, 326, cx - 28 - step, 434), fill=KRAFT_DARK, width=22)
    d.line((cx + 22, 326, cx + 26 + step, 434), fill=INK, width=36)
    d.line((cx + 22, 326, cx + 26 + step, 434), fill=KRAFT_DARK, width=22)
    # Sandals
    d.rounded_rectangle((cx - 52 - step, 422, cx - 8 - step, 448), radius=8, fill=BOOT_BROWN, outline=INK, width=6)
    d.rounded_rectangle((cx + 6 + step, 422, cx + 52 + step, 448), radius=8, fill=BOOT_BROWN, outline=INK, width=6)

    # Tunic / skirt with carved zigzag border
    d.polygon([(cx - 48, 304), (cx + 48, 304), (cx + 60, 368), (cx - 60, 368)], fill=(166, 126, 82, 255), outline=INK, width=8)
    for zx in range(cx - 48, cx + 44, 22):
        d.line((zx, 344, zx + 11, 358, zx + 22, 344), fill=INK, width=5)

    # Torso chestplate
    d.rounded_rectangle((cx - 46, 212, cx + 46, 312), radius=14, fill=(182, 140, 92, 255), outline=INK, width=8)
    d.rounded_rectangle((cx - 28, 228, cx + 28, 286), radius=8, fill=KRAFT_DARK, outline=INK, width=5)
    # Sun medallion
    d.ellipse((cx - 18, 240, cx + 18, 276), fill=GOLD_MID, outline=INK, width=5)

    # Tribal mask head
    d.rounded_rectangle((cx - 48, 122, cx + 48, 220), radius=24, fill=KRAFT_LIGHT, outline=INK, width=8)
    d.rectangle((cx - 42, 134, cx + 42, 154), fill=(166, 118, 70, 255), outline=INK, width=5)
    # Eyes & fierce geometric mouth
    d.ellipse((cx - 28, 162, cx - 8, 182), fill=INK)
    d.ellipse((cx + 8, 162, cx + 28, 182), fill=INK)
    d.ellipse((cx - 21, 168, cx - 14, 175), fill=GOLD_LIGHT)
    d.ellipse((cx + 14, 168, cx + 21, 175), fill=GOLD_LIGHT)
    d.rounded_rectangle((cx - 22, 192, cx + 22, 208), radius=4, fill=INK)
    for tx in range(cx - 14, cx + 18, 10):
        d.line((tx, 194, tx, 206), fill=DIE_CUT_CREAM, width=3)

    # Weapon arm & jagged cardboard macuahuitl blade
    ax, ay = cx + 42, 236
    ba = math.radians(blade_ang)
    hx = ax + math.sin(ba) * 62
    hy = ay - math.cos(ba) * 62
    d.line((ax, ay, hx, hy), fill=INK, width=30)
    d.line((ax, ay, hx, hy), fill=KRAFT_DARK, width=18)

    tx = hx + math.sin(ba) * 108
    ty = hy - math.cos(ba) * 108
    # Blade paddle
    px = math.cos(ba) * 16
    py = math.sin(ba) * 16
    blade_poly = [(hx - px, hy - py), (hx + px, hy + py), (tx + px * 1.1, ty + py * 1.1), (tx - px * 1.1, ty - py * 1.1)]
    d.polygon(blade_poly, fill=BOOT_BROWN, outline=INK, width=7)
    # Obsidian/paper teeth along edges
    for t in (0.3, 0.55, 0.8):
        mx = hx + (tx - hx) * t
        my = hy + (ty - hy) * t
        for sgn in (-1, 1):
            bx = mx + px * sgn * 1.0
            by = my + py * sgn * 1.0
            ox = bx + px * sgn * 0.9
            oy = by + py * sgn * 0.9
            d.polygon([(bx - math.sin(ba) * 8, by + math.cos(ba) * 8), (ox, oy), (bx + math.sin(ba) * 8, by - math.cos(ba) * 8)], fill=(64, 58, 56, 255), outline=INK, width=4)

    # Small round shield on left arm
    d.ellipse((cx - 98, 224, cx - 22, 300), fill=KRAFT_MID, outline=INK, width=8)
    d.ellipse((cx - 80, 242, cx - 40, 282), fill=RED_PAPER, outline=INK, width=5)

    # Standee slot tab
    d.rounded_rectangle((cx - 72, 434, cx + 72, 456), radius=8, fill=KRAFT_DARK, outline=INK, width=6)
    return finish_sprite(img, (256, 256), border_px=13, edge_px=4, seed=41 + len(pose))


def draw_bat(frame: int = 0) -> Image.Image:
    """Charming warm kraft-cardboard cutout bat matching the Echoing Caverns reference."""
    S = 384
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    wing_y = -48 if frame == 0 else 28
    cy = 196
    # Scalloped kraft-cardboard bat wings with finger ribs
    for side in (-1, 1):
        pts = [
            (192 + side * 24, cy - 12),
            (192 + side * 78, cy + wing_y - 36),
            (192 + side * 164, cy + wing_y - 6),
            (192 + side * 142, cy + 32 + wing_y * 0.25),
            (192 + side * 112, cy + 16 + wing_y * 0.2),
            (192 + side * 86, cy + 44 + wing_y * 0.15),
            (192 + side * 56, cy + 28),
            (192 + side * 24, cy + 44),
        ]
        d.polygon(pts, fill=(176, 136, 92, 255), outline=INK, width=7)
        # Lighter inner wing membrane highlight
        d.polygon([
            (192 + side * 32, cy - 2),
            (192 + side * 76, cy + wing_y - 22),
            (192 + side * 140, cy + wing_y + 2),
            (192 + side * 84, cy + 28 + wing_y * 0.15),
        ], fill=(198, 160, 114, 255))
        # Inked wing finger ribs
        d.line((192 + side * 76, cy + wing_y - 28, 192 + side * 142, cy + 30 + wing_y * 0.25), fill=INK_SOFT, width=4)
        d.line((192 + side * 76, cy + wing_y - 28, 192 + side * 86, cy + 42 + wing_y * 0.15), fill=INK_SOFT, width=4)

    # Round fluffy kraft body
    d.ellipse((150, cy - 34, 234, cy + 54), fill=(154, 114, 74, 255), outline=INK, width=8)
    d.ellipse((166, cy - 6, 218, cy + 44), fill=(186, 148, 102, 255))
    # Cute head + big ears
    d.ellipse((158, cy - 64, 226, cy + 4), fill=(166, 124, 82, 255), outline=INK, width=7)
    d.polygon([(164, cy - 42), (154, cy - 88), (186, cy - 56)], fill=(166, 124, 82, 255), outline=INK, width=6)
    d.polygon([(220, cy - 42), (230, cy - 88), (198, cy - 56)], fill=(166, 124, 82, 255), outline=INK, width=6)
    # Big expressive eyes + cute fang grin
    for ex in (176, 208):
        d.ellipse((ex - 11, cy - 40, ex + 11, cy - 18), fill=DIE_CUT_CREAM, outline=INK, width=4)
        d.ellipse((ex - 5, cy - 34, ex + 5, cy - 24), fill=INK)
    d.arc((180, cy - 22, 204, cy - 8), start=10, end=170, fill=INK, width=4)
    d.polygon([(183, cy - 14), (186, cy - 5), (189, cy - 14)], fill=DIE_CUT_CREAM)
    d.polygon([(195, cy - 14), (198, cy - 5), (201, cy - 14)], fill=DIE_CUT_CREAM)
    # Tiny feet
    d.line((178, cy + 50, 174, cy + 68), fill=INK, width=8)
    d.line((206, cy + 50, 210, cy + 68), fill=INK, width=8)
    return finish_sprite(img, (192, 192), border_px=12, edge_px=4, seed=51 + frame)


def draw_beetle(frame: int = 0) -> Image.Image:
    """Armored kraft-cardboard cave beetle enemy with slotted base tab."""
    S = 400
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bob = -4 if frame == 0 else 4
    leg_off = 14 if frame == 0 else -12
    cy = 232 + bob

    # 6 jointed cardboard legs
    for i, lx in enumerate((148, 200, 252)):
        shift = leg_off if i % 2 == 0 else -leg_off
        pts = [(lx, cy + 28), (lx - 18 + shift * 0.5, cy + 62), (lx + shift, 336)]
        d.line(pts, fill=INK, width=22, joint="curve")
        d.line(pts, fill=(138, 102, 66, 255), width=11, joint="curve")

    # Curved beetle horn / antennae at right side
    d.arc((278, cy - 68, 342, cy + 16), start=220, end=20, fill=INK, width=10)
    d.line((290, cy - 12, 334, cy - 36), fill=INK, width=8)
    d.line((292, cy - 4, 338, cy - 10), fill=INK, width=7)

    # Rounded kraft shell / wing case
    d.pieslice((96, cy - 78, 294, cy + 92), start=180, end=360, fill=(154, 112, 70, 255), outline=INK, width=9)
    d.rounded_rectangle((96, cy - 6, 294, cy + 36), radius=14, fill=(128, 92, 56, 255), outline=INK, width=8)
    # Shell highlight & segment line
    d.arc((122, cy - 62, 260, cy + 32), start=200, end=325, fill=(214, 178, 128, 255), width=8)
    d.line((212, cy - 74, 212, cy + 34), fill=INK, width=7)
    d.line((136, cy - 52, 204, cy + 8), fill=(104, 74, 46, 255), width=5)

    # Head & glowing little eye
    d.ellipse((248, cy - 36, 308, cy + 28), fill=(122, 86, 52, 255), outline=INK, width=8)
    d.ellipse((274, cy - 16, 292, cy + 2), fill=DIE_CUT_CREAM, outline=INK, width=4)
    d.ellipse((280, cy - 11, 288, cy - 3), fill=INK)

    # Subtle kraft standee base tab connecting feet
    d.rounded_rectangle((124, 326, 284, 348), radius=7, fill=KRAFT_DARK, outline=INK, width=6)
    return finish_sprite(img, (220, 180), border_px=12, edge_px=4, seed=55 + frame)


def gen_paper_water():
    """Layered scalloped/wavy blue-slate construction paper water strip."""
    w, h = 512, 160
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(901)
    # Top wave silhouette (periodic)
    pts = [(0, h)]
    steps = 64
    for i in range(steps + 1):
        t = i / steps
        x = t * w
        y = 42 + math.sin(t * math.tau * 3.0) * 14 + math.sin(t * math.tau * 7.0) * 5
        pts.append((x, y))
    pts.append((w, h))
    # Cream cut-paper crest line
    crest = [(p[0], p[1] - 4) for p in pts[1:-1]]
    d.polygon([(0, h)] + crest + [(w, h)], fill=(198, 224, 222, 255))
    d.polygon(pts, fill=(84, 122, 128, 255))
    # Deeper wave layer inside
    pts2 = [(0, h)]
    for i in range(steps + 1):
        t = i / steps
        x = t * w
        y = 88 + math.cos(t * math.tau * 2.0 + 0.8) * 11
        pts2.append((x, y))
    pts2.append((w, h))
    d.line(pts2[1:-1], fill=(166, 204, 204, 220), width=4)
    d.polygon(pts2, fill=(60, 92, 98, 255))
    img = add_paper_grain(img, rng, speckle_count=900, fiber_count=70)
    img.save(TEX_DIR / "paper_water.png")


def draw_cavern_assets():
    """Concentric cave tunnel rings, stalactites, face shrine, kraft ferns, lantern, mushrooms, pulley."""
    # 3 concentric cut-cardboard cave archway rings (transparent open center!)
    specs = [
        ("diorama_cave_ring_outer.png", (166, 126, 84, 255), (120, 88, 56, 255), 0.36, 911),
        ("diorama_cave_ring_mid.png", (122, 90, 58, 255), (86, 62, 38, 255), 0.28, 912),
        ("diorama_cave_ring_deep.png", (76, 56, 38, 255), (50, 36, 24, 255), 0.21, 913),
    ]
    for filename, col, edge_col, hole_ratio, seed in specs:
        w, h = 640, 480
        rng = random.Random(seed)
        img = Image.new("RGBA", (w, h), col)
        d = ImageDraw.Draw(img)
        # Subtle radial cardboard crease lines
        for i in range(14):
            ang = (i / 14.0) * math.tau
            d.line((320, 260, 320 + math.cos(ang) * 420, 260 + math.sin(ang) * 380), fill=edge_col, width=3)
        img = add_paper_grain(img, rng, speckle_count=2000, fiber_count=120)

        # Cut out organic jagged cavern tunnel hole with stalactites along upper arch
        mask = Image.new("L", (w, h), 255)
        md = ImageDraw.Draw(mask)
        hole_pts = []
        rx = w * hole_ratio
        ry = h * (hole_ratio + 0.08)
        for i in range(36):
            t = i / 36.0
            ang = t * math.tau
            jag = rng.uniform(0.90, 1.10)
            # Add sharp hanging stalactites along upper half of hole!
            if 0.05 < math.sin(ang) < 0.0:
                pass
            px = 320 + math.cos(ang) * rx * jag
            py = 290 + math.sin(ang) * ry * jag
            if math.sin(ang) < -0.45 and i % 3 == 0:
                py += rng.uniform(22, 46)
            hole_pts.append((px, py))
        md.polygon(hole_pts, fill=0)

        # Draw crisp corrugated kraft edge ring around the cut hole
        d_edge = ImageDraw.Draw(img)
        d_edge.line(hole_pts + [hole_pts[0]], fill=(224, 198, 158, 255), width=9, joint="curve")
        d_edge.line(hole_pts + [hole_pts[0]], fill=INK, width=4, joint="curve")

        img.putalpha(mask)
        img.save(SPR_DIR / filename)

    # Upper ceiling stalactite strip
    st = Image.new("RGBA", (512, 220), (0, 0, 0, 0))
    sd = ImageDraw.Draw(st)
    rng = random.Random(920)
    pts = [(0, 0), (512, 0)]
    xs = [512, 468, 424, 382, 336, 290, 240, 196, 148, 102, 54, 0]
    for i, x in enumerate(xs):
        y = rng.randint(58, 196) if i % 2 == 1 else rng.randint(24, 62)
        pts.append((x, y))
    sd.polygon(pts, fill=KRAFT_MID, outline=INK, width=6)
    # Shadow facets inside spikes
    for i in range(1, len(xs) - 1, 2):
        tx, ty = xs[i], pts[2 + i][1]
        sd.polygon([(tx, ty), (xs[i - 1], 0), (tx, 0)], fill=KRAFT_DARK)
    st = add_paper_grain(st, rng, speckle_count=900, fiber_count=70)
    st.save(SPR_DIR / "diorama_stalactites.png")

    # Carved Stone-Face Mesoamerican Cave Shrine (right background hero piece!)
    ft = Image.new("RGBA", (480, 420), (0, 0, 0, 0))
    fd = ImageDraw.Draw(ft)
    # Base plinth & stepped platform
    fd.rectangle((16, 360, 464, 412), fill=KRAFT_MID, outline=INK, width=6)
    fd.rectangle((36, 326, 444, 364), fill=KRAFT_LIGHT, outline=INK, width=6)
    # Main temple lower body
    fd.rectangle((48, 186, 432, 328), fill=KRAFT_MID, outline=INK, width=6)
    fd.rectangle((28, 166, 452, 192), fill=KRAFT_LIGHT, outline=INK, width=6)
    # Recessed dark shrine doorway
    fd.rectangle((188, 224, 292, 328), fill=(44, 30, 20, 255), outline=INK, width=5)
    # Flanking carved glyph panels
    for px in (72, 316):
        fd.rectangle((px, 212, px + 92, 304), outline=INK_SOFT, width=4)
        fd.rectangle((px + 14, 226, px + 78, 290), fill=KRAFT_DARK, outline=INK, width=3)
        fd.ellipse((px + 30, 242, px + 62, 274), fill=KRAFT_LIGHT, outline=INK, width=3)
    # Upper sanctuary tier with carved stone FACE!
    fd.rectangle((132, 56, 348, 168), fill=KRAFT_MID, outline=INK, width=6)
    fd.rectangle((112, 32, 368, 60), fill=KRAFT_LIGHT, outline=INK, width=6)
    fd.rounded_rectangle((190, 70, 290, 156), radius=14, fill=KRAFT_LIGHT, outline=INK, width=6)
    # Face features
    fd.rounded_rectangle((206, 88, 232, 108), radius=4, fill=KRAFT_DARK, outline=INK, width=4)
    fd.rounded_rectangle((248, 88, 274, 108), radius=4, fill=KRAFT_DARK, outline=INK, width=4)
    fd.polygon([(240, 96), (228, 128), (252, 128)], fill=KRAFT_MID, outline=INK, width=4)
    fd.rounded_rectangle((212, 134, 268, 148), radius=4, fill=KRAFT_DARK, outline=INK, width=4)
    # Central front staircase
    for s in range(7):
        sy = 408 - s * 14
        sw = 138 - s * 8
        fd.rectangle((240 - sw / 2, sy - 14, 240 + sw / 2, sy), fill=KRAFT_LIGHT if s % 2 == 0 else KRAFT_DARK, outline=INK, width=3)
    fd.polygon([(164, 412), (192, 318), (206, 318), (186, 412)], fill=KRAFT_LIGHT, outline=INK, width=4)
    fd.polygon([(316, 412), (288, 318), (274, 318), (294, 412)], fill=KRAFT_LIGHT, outline=INK, width=4)
    ft = add_paper_grain(ft, random.Random(921), speckle_count=1800, fiber_count=120)
    ft.save(SPR_DIR / "diorama_face_temple.png")

    # Monochrome Kraft-Paper Cave Ferns
    kf = Image.new("RGBA", (320, 220), (0, 0, 0, 0))
    kd = ImageDraw.Draw(kf)
    for ang_deg, ln, col in ((-66, 154, KRAFT_DEEP), (-34, 182, KRAFT_DARK), (0, 194, KRAFT_MID), (34, 178, KRAFT_DARK), (66, 150, KRAFT_DEEP)):
        ang = math.radians(ang_deg - 90)
        x1 = 160 + math.cos(ang) * ln
        y1 = 208 + math.sin(ang) * ln
        px = -math.sin(ang) * 28
        py = math.cos(ang) * 28
        kd.polygon([
            (160 - px * 0.35, 208 - py * 0.35),
            (160 + (x1 - 160) * 0.55 - px, 208 + (y1 - 208) * 0.55 - py),
            (x1, y1),
            (160 + (x1 - 160) * 0.55 + px, 208 + (y1 - 208) * 0.55 + py),
            (160 + px * 0.35, 208 + py * 0.35),
        ], fill=col, outline=INK, width=5)
        kd.line((160, 208, x1, y1), fill=INK_SOFT, width=4)
    kf = add_paper_grain(kf, random.Random(922), speckle_count=700, fiber_count=55)
    kf.save(SPR_DIR / "diorama_kraft_ferns.png")

    # Hanging Warm Lantern Post
    lp = Image.new("RGBA", (220, 340), (0, 0, 0, 0))
    lpd = ImageDraw.Draw(lp)
    # Post & horizontal arm
    lpd.rounded_rectangle((46, 36, 78, 326), radius=6, fill=KRAFT_DARK, outline=INK, width=7)
    lpd.rounded_rectangle((42, 36, 168, 62), radius=6, fill=KRAFT_MID, outline=INK, width=7)
    lpd.polygon([(78, 108), (122, 62), (104, 62), (78, 90)], fill=KRAFT_DARK, outline=INK, width=5)
    # Hanging chain & warm brass lantern
    lpd.line((142, 62, 142, 98), fill=INK, width=6)
    lpd.polygon([(114, 112), (142, 92), (170, 112)], fill=BOOT_BROWN, outline=INK, width=6)
    lpd.polygon([(120, 112), (164, 112), (156, 178), (128, 178)], fill=(255, 232, 148, 255), outline=INK, width=6)
    lpd.line((142, 112, 142, 178), fill=BOOT_BROWN, width=4)
    lpd.ellipse((131, 130, 153, 156), fill=(255, 250, 224, 255))
    lpd.rounded_rectangle((116, 176, 168, 194), radius=5, fill=BOOT_BROWN, outline=INK, width=5)
    finish_sprite(lp, (192, 300), border_px=8, edge_px=3, seed=923).save(SPR_DIR / "prop_lantern_post.png")

    # Bioluminescent Glowing Paper Mushrooms (wide canvas so caps & die-cut borders never clip!)
    ms = Image.new("RGBA", (340, 280), (0, 0, 0, 0))
    msd = ImageDraw.Draw(ms)
    for sx, sy, w_cap, h_cap, tilt in ((122, 236, 74, 46, -12), (198, 240, 108, 66, 8), (154, 248, 52, 34, 16)):
        # Stem
        msd.rounded_rectangle((sx - w_cap * 0.16, sy - h_cap * 1.4, sx + w_cap * 0.16, sy), radius=8, fill=(214, 232, 214, 255), outline=INK, width=6)
        # Glowing mint-teal cap
        msd.pieslice((sx - w_cap, sy - h_cap * 2.1, sx + w_cap, sy - h_cap * 0.3), start=180, end=360, fill=(142, 226, 206, 255), outline=INK, width=6)
        # Cream spots
        msd.ellipse((sx - w_cap * 0.45, sy - h_cap * 1.72, sx - w_cap * 0.15, sy - h_cap * 1.42), fill=(238, 252, 246, 255))
        msd.ellipse((sx + w_cap * 0.12, sy - h_cap * 1.82, sx + w_cap * 0.38, sy - h_cap * 1.54), fill=(238, 252, 246, 255))
    finish_sprite(ms, (255, 210), border_px=9, edge_px=3, seed=924).save(SPR_DIR / "prop_glow_mushrooms.png")

    # Ceiling Pulley Wheel
    pw = Image.new("RGBA", (220, 240), (0, 0, 0, 0))
    pwd = ImageDraw.Draw(pw)
    # Mounting bracket
    pwd.rounded_rectangle((88, 12, 132, 126), radius=8, fill=KRAFT_DARK, outline=INK, width=7)
    # Grooved cardboard wheel
    pwd.ellipse((34, 62, 186, 214), fill=KRAFT_MID, outline=INK, width=8)
    pwd.ellipse((62, 90, 158, 186), fill=KRAFT_DARK, outline=INK, width=6)
    pwd.line((110, 66, 110, 210), fill=INK_SOFT, width=6)
    pwd.line((38, 138, 182, 138), fill=INK_SOFT, width=6)
    pwd.ellipse((94, 122, 126, 154), fill=GOLD_MID, outline=INK, width=5)
    finish_sprite(pw, (144, 160), border_px=8, edge_px=3, seed=925).save(SPR_DIR / "prop_pulley_wheel.png")


def draw_props_and_pickups():
    # Vine Barrier (tall tangled cardboard vines + green paper leaves)
    v = Image.new("RGBA", (384, 640), (0, 0, 0, 0))
    vd = ImageDraw.Draw(v)
    rng = random.Random(601)
    for strand in range(5):
        pts = []
        base_x = 76 + strand * 58
        for y in range(0, 641, 40):
            x = base_x + math.sin(y * 0.018 + strand * 1.3) * 28 + rng.uniform(-6, 6)
            pts.append((x, y))
        vd.line(pts, fill=INK, width=28, joint="curve")
        vd.line(pts, fill=(96, 114, 58, 255) if strand % 2 == 0 else KRAFT_DARK, width=16, joint="curve")
        for i in range(1, len(pts) - 1, 2):
            lx, ly = pts[i]
            ang = rng.uniform(-0.8, 0.8) + (0.0 if strand % 2 == 0 else 3.14)
            dx, dy = math.cos(ang) * 44, math.sin(ang) * 28
            leaf = [(lx, ly), (lx + dx * 0.5 - dy * 0.5, ly + dy * 0.5 + dx * 0.4), (lx + dx, ly + dy), (lx + dx * 0.5 + dy * 0.5, ly + dy * 0.5 - dx * 0.4)]
            vd.polygon(leaf, fill=MOSS_LIGHT if i % 4 == 1 else MOSS_MID, outline=INK, width=5)
    # Cross lianas
    for y_cross in (160, 340, 500):
        vd.line((32, y_cross - 24, 352, y_cross + 28), fill=INK, width=22)
        vd.line((32, y_cross - 24, 352, y_cross + 28), fill=MOSS_DARK, width=12)
    finish_sprite(v, (192, 320), border_px=10, edge_px=4, seed=61).save(SPR_DIR / "prop_vine_barrier.png")

    # Taped Cardboard Crate
    c = Image.new("RGBA", (320, 320), (0, 0, 0, 0))
    cd = ImageDraw.Draw(c)
    cd.rounded_rectangle((34, 34, 286, 286), radius=10, fill=KRAFT_MID, outline=INK, width=10)
    # Inner slats & diagonal brace
    cd.rectangle((62, 62, 258, 258), fill=KRAFT_LIGHT, outline=INK, width=7)
    cd.line((64, 64, 256, 256), fill=INK, width=28)
    cd.line((64, 64, 256, 256), fill=KRAFT_DARK, width=16)
    cd.line((256, 64, 64, 256), fill=INK, width=28)
    cd.line((256, 64, 64, 256), fill=KRAFT_MID, width=16)
    # Masking tape strips across top corner
    cd.polygon([(126, 24), (196, 24), (192, 86), (130, 86)], fill=TAPE_COLOR[:3] + (235,), outline=(168, 152, 120, 255), width=3)
    cd.polygon([(38, 206), (112, 268), (94, 286), (26, 226)], fill=TAPE_COLOR[:3] + (225,), outline=(168, 152, 120, 255), width=3)
    finish_sprite(c, (160, 160), border_px=10, edge_px=3, seed=62).save(SPR_DIR / "prop_crate.png")

    # Cardboard Gear Target Switch (bullseye for crossbow!)
    g = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    cx, cy = 192, 192
    teeth = 10
    pts = []
    for i in range(teeth * 4):
        a = (i / (teeth * 4)) * math.tau
        r = 154 if (i % 4 in (1, 2)) else 124
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    gd.polygon(pts, fill=KRAFT_DARK, outline=INK, width=8)
    gd.ellipse((cx - 102, cy - 102, cx + 102, cy + 102), fill=DIE_CUT_CREAM, outline=INK, width=8)
    gd.ellipse((cx - 78, cy - 78, cx + 78, cy + 78), fill=RED_PAPER, outline=INK, width=6)
    gd.ellipse((cx - 48, cy - 48, cx + 48, cy + 48), fill=DIE_CUT_CREAM, outline=INK, width=6)
    gd.ellipse((cx - 24, cy - 24, cx + 24, cy + 24), fill=GOLD_MID, outline=INK, width=6)
    finish_sprite(g, (192, 192), border_px=10, edge_px=3, seed=63).save(SPR_DIR / "prop_gear_switch.png")

    # Quiver Rack (holds spare expedition bolts)
    q = Image.new("RGBA", (320, 384), (0, 0, 0, 0))
    qd = ImageDraw.Draw(q)
    # Post & base
    qd.rounded_rectangle((144, 62, 176, 336), radius=6, fill=KRAFT_DARK, outline=INK, width=8)
    qd.rounded_rectangle((88, 326, 232, 354), radius=8, fill=BOOT_BROWN, outline=INK, width=8)
    # Leather/cardboard quiver barrel
    qd.polygon([(98, 176), (222, 176), (204, 306), (116, 306)], fill=PACK_BROWN, outline=INK, width=8)
    qd.rectangle((102, 206, 218, 224), fill=GOLD_MID, outline=INK, width=5)
    # Spare bolts peeking out
    for bx, ang in ((130, -14), (160, 0), (190, 14)):
        x2 = bx + math.sin(math.radians(ang)) * 78
        y2 = 176 - math.cos(math.radians(ang)) * 78
        qd.line((bx, 182, x2, y2), fill=INK, width=16)
        qd.line((bx, 182, x2, y2), fill=(196, 152, 94, 255), width=8)
        qd.polygon([(x2 - 12, y2 + 12), (x2, y2 - 16), (x2 + 12, y2 + 12)], fill=RED_PAPER, outline=INK, width=4)
    finish_sprite(q, (160, 192), border_px=10, edge_px=3, seed=64).save(SPR_DIR / "prop_quiver_rack.png")

    # Sun Coin
    coin = Image.new("RGBA", (192, 192), (0, 0, 0, 0))
    cod = ImageDraw.Draw(coin)
    cod.ellipse((24, 24, 168, 168), fill=GOLD_MID, outline=INK, width=9)
    cod.ellipse((42, 42, 150, 150), fill=GOLD_LIGHT, outline=GOLD_DARK, width=6)
    cod.rounded_rectangle((84, 58, 108, 134), radius=8, fill=GOLD_MID, outline=GOLD_DARK, width=5)
    cod.line((70, 62, 118, 46), fill=(255, 246, 206, 255), width=6)
    finish_sprite(coin, (96, 96), border_px=8, edge_px=3, seed=65).save(SPR_DIR / "pickup_coin.png")

    # Stitched Red-Paper Heart
    ht = Image.new("RGBA", (192, 192), (0, 0, 0, 0))
    hd = ImageDraw.Draw(ht)
    pts = []
    for i in range(48):
        t = (i / 48.0) * math.tau
        hx = 96 + 56 * (math.sin(t) ** 3)
        hy = 92 - (46 * math.cos(t) - 18 * math.cos(2 * t) - 7 * math.cos(3 * t) - 3 * math.cos(4 * t))
        pts.append((hx, hy))
    hd.polygon(pts, fill=RED_PAPER, outline=INK, width=8)
    hd.ellipse((54, 56, 84, 80), fill=(238, 134, 116, 220))
    finish_sprite(ht, (96, 96), border_px=8, edge_px=3, seed=66).save(SPR_DIR / "pickup_heart.png")

    # Golden Paper Sun Idol Trophy
    idol = Image.new("RGBA", (440, 520), (0, 0, 0, 0))
    idd = ImageDraw.Draw(idol)
    cx = 220
    # Sunburst rays behind head
    for i in range(11):
        ang = math.radians(-160 + i * 14)
        rx = cx + math.cos(ang) * 165
        ry = 195 + math.sin(ang) * 155
        idd.line((cx, 195, rx, ry), fill=INK, width=26)
        idd.line((cx, 195, rx, ry), fill=GOLD_LIGHT if i % 2 == 0 else GOLD_MID, width=14)
    # Stepped pedestal
    idd.rounded_rectangle((112, 392, 328, 456), radius=10, fill=GOLD_DARK, outline=INK, width=9)
    idd.rounded_rectangle((136, 356, 304, 398), radius=8, fill=GOLD_MID, outline=INK, width=8)
    # Idol body
    idd.rounded_rectangle((146, 240, 294, 362), radius=18, fill=GOLD_MID, outline=INK, width=9)
    idd.rounded_rectangle((176, 266, 264, 332), radius=8, fill=GOLD_LIGHT, outline=GOLD_DARK, width=6)
    # Turquoise paper gem
    idd.polygon([(cx, 276), (cx + 22, 300), (cx, 324), (cx - 22, 300)], fill=(72, 182, 168, 255), outline=INK, width=5)
    # Idol head
    idd.rounded_rectangle((136, 118, 304, 246), radius=28, fill=GOLD_LIGHT, outline=INK, width=9)
    # Crown bar
    idd.rounded_rectangle((124, 96, 316, 134), radius=10, fill=GOLD_MID, outline=INK, width=8)
    idd.ellipse((cx - 20, 100, cx + 20, 130), fill=RED_PAPER, outline=INK, width=5)
    # Eyes & carved mouth
    idd.ellipse((166, 158, 200, 192), fill=(72, 182, 168, 255), outline=INK, width=6)
    idd.ellipse((240, 158, 274, 192), fill=(72, 182, 168, 255), outline=INK, width=6)
    idd.rounded_rectangle((184, 204, 256, 228), radius=6, fill=GOLD_DARK, outline=INK, width=5)
    finish_sprite(idol, (220, 260), border_px=14, edge_px=4, seed=67).save(SPR_DIR / "pickup_idol.png")


# ---------------------------------------------------------------------------
# 3. Diorama Background & Foreground Cutouts
# ---------------------------------------------------------------------------
def draw_diorama_pieces():
    # Stepped Mayan Cardboard Pyramid (matching the reference screenshot!)
    p = Image.new("RGBA", (640, 520), (0, 0, 0, 0))
    pd = ImageDraw.Draw(p)
    base_y = 492
    tiers = 6
    for i in range(tiers):
        tw = 590 - i * 76
        th = 58
        x0 = 320 - tw // 2
        y1 = base_y - i * th
        y0 = y1 - th
        col = (196, 158, 112, 255) if i % 2 == 0 else (182, 144, 98, 255)
        pd.rectangle((x0, y0, x0 + tw, y1), fill=col, outline=INK, width=5)
        # Top kraft lip highlight
        pd.rectangle((x0, y0, x0 + tw, y0 + 10), fill=KRAFT_LIGHT, outline=INK, width=3)
        # Geometric frieze notches along tier face
        for nx in range(x0 + 16, x0 + tw - 24, 38):
            if abs((nx + 12) - 320) > 68:
                pd.rectangle((nx, y0 + 18, nx + 24, y1 - 12), outline=(120, 86, 54, 255), width=3)
                pd.line((nx + 6, y0 + 26, nx + 18, y0 + 26, nx + 18, y1 - 18), fill=(120, 86, 54, 255), width=3)

    # Top temple chamber
    pd.rectangle((236, 72, 404, 144), fill=(188, 150, 104, 255), outline=INK, width=5)
    pd.rectangle((222, 52, 418, 76), fill=KRAFT_LIGHT, outline=INK, width=5)
    pd.rectangle((290, 96, 350, 144), fill=(48, 34, 22, 255), outline=INK, width=4)

    # Central stepped staircase with balustrades
    stair_bot = base_y
    stair_top = 144
    for s in range(22):
        t = s / 22.0
        sy = stair_bot - t * (stair_bot - stair_top)
        sw = 114 - t * 34
        c = (212, 178, 132, 255) if s % 2 == 0 else (164, 126, 84, 255)
        pd.rectangle((320 - sw / 2, sy - 16, 320 + sw / 2, sy), fill=c, outline=INK, width=2)
    pd.polygon([(246, stair_bot), (274, stair_top), (290, stair_top), (272, stair_bot)], fill=KRAFT_LIGHT, outline=INK, width=4)
    pd.polygon([(394, stair_bot), (366, stair_top), (350, stair_top), (368, stair_bot)], fill=KRAFT_LIGHT, outline=INK, width=4)

    p = add_paper_grain(p, random.Random(701), speckle_count=2200, fiber_count=160)
    p.save(SPR_DIR / "diorama_pyramid.png")

    # Ruined Mayan Archway
    a = Image.new("RGBA", (360, 380), (0, 0, 0, 0))
    ad = ImageDraw.Draw(a)
    # Pillars & lintel
    ad.rectangle((56, 120, 124, 346), fill=KRAFT_MID, outline=INK, width=6)
    ad.rectangle((236, 120, 304, 346), fill=KRAFT_MID, outline=INK, width=6)
    ad.rectangle((34, 62, 326, 124), fill=KRAFT_LIGHT, outline=INK, width=6)
    ad.rectangle((54, 40, 306, 66), fill=KRAFT_DARK, outline=INK, width=5)
    # Steps
    ad.rectangle((32, 336, 328, 366), fill=KRAFT_LIGHT, outline=INK, width=5)
    ad.rectangle((14, 356, 346, 376), fill=KRAFT_MID, outline=INK, width=5)
    # Inner dark recess
    ad.rectangle((124, 124, 236, 336), fill=(62, 46, 32, 220))
    # Meander frieze carvings
    for gx in range(52, 290, 42):
        ad.rectangle((gx, 76, gx + 28, 108), outline=(112, 82, 52, 255), width=4)
        ad.rectangle((gx + 8, 84, gx + 20, 100), outline=(112, 82, 52, 255), width=3)
    # Tiny moss patch on lintel
    ad.polygon([(36, 62), (124, 62), (112, 86), (86, 74), (62, 90), (36, 76)], fill=MOSS_MID, outline=INK, width=3)
    a = add_paper_grain(a, random.Random(702), speckle_count=1200, fiber_count=90)
    a.save(SPR_DIR / "diorama_arch.png")

    # Ancient Cardboard Cogwheel
    g = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    cx, cy = 128, 128
    teeth = 12
    pts = []
    for i in range(teeth * 4):
        ang = (i / (teeth * 4)) * math.tau
        r = 116 if (i % 4 in (1, 2)) else 92
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    gd.polygon(pts, fill=KRAFT_DARK, outline=INK, width=5)
    gd.ellipse((cx - 70, cy - 70, cx + 70, cy + 70), fill=(0, 0, 0, 0), outline=INK, width=5)
    # Spokes
    for i in range(4):
        ang = i * math.pi * 0.5
        gd.line((cx - math.cos(ang) * 76, cy - math.sin(ang) * 76, cx + math.cos(ang) * 76, cy + math.sin(ang) * 76), fill=INK, width=22)
        gd.line((cx - math.cos(ang) * 76, cy - math.sin(ang) * 76, cx + math.cos(ang) * 76, cy + math.sin(ang) * 76), fill=KRAFT_DARK, width=14)
    gd.ellipse((cx - 28, cy - 28, cx + 28, cy + 28), fill=KRAFT_MID, outline=INK, width=5)
    gd.ellipse((cx - 10, cy - 10, cx + 10, cy + 10), fill=(52, 36, 24, 255))
    g = add_paper_grain(g, random.Random(703), speckle_count=800, fiber_count=60)
    g.save(SPR_DIR / "diorama_gear.png")

    # Diorama Jungle Trees (layered kraft trunk + sage-green paper foliage)
    for variant in (1, 2):
        t = Image.new("RGBA", (420, 640), (0, 0, 0, 0))
        td = ImageDraw.Draw(t)
        rng = random.Random(710 + variant)
        sway = -18 if variant == 1 else 22
        # Trunk
        trunk_pts = [
            (168, 636), (176 + sway // 2, 360), (154 + sway, 190),
            (116 + sway, 120), (144 + sway, 108), (190 + sway, 178),
            (226 + sway, 114), (258 + sway, 122), (222 + sway, 204),
            (238 + sway // 2, 380), (264, 636),
        ]
        td.polygon(trunk_pts, fill=KRAFT_DARK if variant == 1 else KRAFT_MID, outline=INK, width=6)
        # Bark lines
        for by in range(210, 600, 48):
            bx = 196 + rng.randint(-14, 14)
            td.line((bx, by, bx + rng.randint(-8, 8), by + 32), fill=INK_SOFT, width=4)
        # Layered foliage clusters (cardboard + sage green construction paper)
        clusters = [
            (130 + sway, 130, 96, 68, MOSS_DARK),
            (278 + sway, 142, 92, 66, MOSS_DARK),
            (204 + sway, 92, 118, 82, MOSS_MID if variant == 1 else KRAFT_LIGHT),
            (164 + sway, 112, 74, 52, MOSS_LIGHT),
            (248 + sway, 116, 68, 48, MOSS_LIGHT if variant == 1 else MOSS_MID),
        ]
        for cx, cy, rx, ry, col in clusters:
            td.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=col, outline=INK, width=6)
        t = add_paper_grain(t, rng, speckle_count=1600, fiber_count=120)
        t.save(SPR_DIR / f"diorama_tree_{variant}.png")

    # Foreground Proscenium Frame Trunk
    ft = Image.new("RGBA", (340, 760), (0, 0, 0, 0))
    ftd = ImageDraw.Draw(ft)
    ftd.polygon([(0, 0), (146, 0), (124, 240), (112, 520), (168, 760), (0, 760)], fill=KRAFT_DEEP, outline=INK, width=7)
    ftd.polygon([(112, 110), (318, 44), (332, 78), (124, 184)], fill=KRAFT_DARK, outline=INK, width=6)
    # Big corner leaves
    for lx, ly, rx, ry, col in (
        (162, 62, 118, 62, MOSS_DARK),
        (254, 96, 86, 46, MOSS_MID),
        (124, 20, 112, 54, MOSS_LIGHT),
        (110, 688, 128, 72, MOSS_DARK),
        (192, 724, 98, 52, MOSS_LIGHT),
    ):
        ftd.ellipse((lx - rx, ly - ry, lx + rx, ly + ry), fill=col, outline=INK, width=6)
    ft = add_paper_grain(ft, random.Random(720), speckle_count=1800, fiber_count=140)
    ft.save(SPR_DIR / "diorama_fg_trunk.png")

    # Hanging Canopy Vines
    hv = Image.new("RGBA", (512, 260), (0, 0, 0, 0))
    hvd = ImageDraw.Draw(hv)
    rng = random.Random(721)
    for vx, length in ((64, 196), (138, 148), (222, 224), (308, 134), (388, 210), (452, 162)):
        pts = [(vx + math.sin(y * 0.04 + vx) * 14, y) for y in range(0, length, 20)]
        hvd.line(pts, fill=INK, width=16, joint="curve")
        hvd.line(pts, fill=MOSS_DARK, width=8, joint="curve")
        for i in range(1, len(pts)):
            px, py = pts[i]
            sgn = -1 if i % 2 == 0 else 1
            hvd.ellipse((px + sgn * 4 - 16, py - 10, px + sgn * 4 + 16, py + 10), fill=MOSS_LIGHT if i % 3 == 0 else MOSS_MID, outline=INK, width=3)
    hv = add_paper_grain(hv, rng, speckle_count=600, fiber_count=50)
    hv.save(SPR_DIR / "diorama_hanging_vines.png")

    # Fern Cluster
    fn = Image.new("RGBA", (320, 200), (0, 0, 0, 0))
    fnd = ImageDraw.Draw(fn)
    for ang_deg, ln, col in ((-68, 142, MOSS_DARK), (-36, 168, MOSS_MID), (0, 178, MOSS_LIGHT), (36, 164, MOSS_MID), (68, 140, MOSS_DARK)):
        ang = math.radians(ang_deg - 90)
        x1 = 160 + math.cos(ang) * ln
        y1 = 188 + math.sin(ang) * ln
        px = -math.sin(ang) * 28
        py = math.cos(ang) * 28
        fnd.polygon([(160 - px * 0.4, 188 - py * 0.4), (160 + (x1 - 160) * 0.55 - px, 188 + (y1 - 188) * 0.55 - py), (x1, y1), (160 + (x1 - 160) * 0.55 + px, 188 + (y1 - 188) * 0.55 + py), (160 + px * 0.4, 188 + py * 0.4)], fill=col, outline=INK, width=5)
        fnd.line((160, 188, x1, y1), fill=INK_SOFT, width=4)
    fn = add_paper_grain(fn, random.Random(722), speckle_count=600, fiber_count=50)
    fn.save(SPR_DIR / "diorama_ferns.png")

    # Folded Cardboard Boulder
    rk = Image.new("RGBA", (220, 160), (0, 0, 0, 0))
    rkd = ImageDraw.Draw(rk)
    rkd.polygon([(18, 144), (36, 68), (94, 24), (162, 46), (202, 108), (194, 144)], fill=KRAFT_MID, outline=INK, width=7)
    rkd.polygon([(36, 68), (94, 24), (124, 92), (62, 114)], fill=KRAFT_LIGHT, outline=INK, width=4)
    rkd.polygon([(124, 92), (162, 46), (202, 108), (194, 144), (118, 144)], fill=KRAFT_DARK, outline=INK, width=4)
    rk = add_paper_grain(rk, random.Random(723), speckle_count=500, fiber_count=40)
    rk.save(SPR_DIR / "diorama_rock.png")


# ---------------------------------------------------------------------------
# 4. Crafted Cardboard HUD Assets
# ---------------------------------------------------------------------------
def draw_hud_assets():
    # Cardboard plaque strip (9-patch friendly!)
    st = Image.new("RGBA", (320, 88), (0, 0, 0, 0))
    sd = ImageDraw.Draw(st)
    # Shadow offset bottom edge (corrugated thickness illusion)
    sd.rounded_rectangle((6, 12, 314, 84), radius=8, fill=KRAFT_DEEP, outline=INK, width=4)
    sd.rounded_rectangle((4, 4, 312, 74), radius=8, fill=KRAFT_LIGHT, outline=INK, width=4)
    sd.line((10, 68, 306, 68), fill=(138, 104, 68, 255), width=3)
    # Subtle brass corner rivets
    for rx, ry in ((18, 18), (298, 18), (18, 60), (298, 60)):
        sd.ellipse((rx - 4, ry - 4, rx + 4, ry + 4), fill=KRAFT_DARK, outline=INK, width=2)
    st = add_paper_grain(st, random.Random(801), speckle_count=700, fiber_count=55)
    st.save(UI_DIR / "hud_strip.png")

    # Full Cardboard Heart Badge with Brass Brad Rivet (reference image style!)
    def make_heart(filled: bool) -> Image.Image:
        img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        pts = []
        for i in range(48):
            t = (i / 48.0) * math.tau
            hx = 64 + 48 * (math.sin(t) ** 3)
            hy = 62 - (39 * math.cos(t) - 15 * math.cos(2 * t) - 6 * math.cos(3 * t) - 2 * math.cos(4 * t))
            pts.append((hx, hy))
        if filled:
            d.polygon([(x, y + 6) for x, y in pts], fill=KRAFT_DEEP)
            d.polygon(pts, fill=(192, 118, 78, 255), outline=INK, width=7)
            inner_pts = [(64 + (x - 64) * 0.78, 62 + (y - 62) * 0.78) for x, y in pts]
            d.polygon(inner_pts, fill=(204, 86, 62, 255), outline=(112, 48, 32, 255), width=3)
            # Tiny brass brad rivet near center-top
            d.ellipse((55, 42, 73, 60), fill=GOLD_LIGHT, outline=INK, width=3)
            d.line((60, 51, 68, 51), fill=GOLD_DARK, width=2)
        else:
            d.polygon(pts, fill=(122, 92, 64, 210), outline=INK_SOFT, width=6)
            inner_pts = [(64 + (x - 64) * 0.78, 62 + (y - 62) * 0.78) for x, y in pts]
            d.polygon(inner_pts, fill=(88, 64, 44, 180))
        return add_paper_grain(img, random.Random(802 if filled else 803), speckle_count=180, fiber_count=16).resize((64, 64), Image.Resampling.LANCZOS)

    make_heart(True).save(UI_DIR / "hud_heart_full.png")
    make_heart(False).save(UI_DIR / "hud_heart_empty.png")

    # Coin Icon
    Image.open(SPR_DIR / "pickup_coin.png").resize((64, 64), Image.Resampling.LANCZOS).save(UI_DIR / "hud_icon_coin.png")

    # Bolt Icon (angled upward)
    bolt = Image.open(SPR_DIR / "projectile_bolt.png").rotate(35, expand=True, resample=Image.Resampling.BICUBIC)
    bolt.resize((64, 64), Image.Resampling.LANCZOS).save(UI_DIR / "hud_icon_bolt.png")

    # Machete Icon
    mach = Image.open(SPR_DIR / "weapon_machete.png").rotate(35, expand=True, resample=Image.Resampling.BICUBIC)
    mach.resize((64, 64), Image.Resampling.LANCZOS).save(UI_DIR / "hud_icon_machete.png")

    # Flashlight ON & OFF icons
    fl_base = Image.open(SPR_DIR / "weapon_flashlight.png").resize((64, 36), Image.Resampling.LANCZOS)
    fl_off = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    fl_off.alpha_composite(fl_base, (0, 14))
    fl_off.save(UI_DIR / "hud_icon_flashlight_off.png")

    fl_on = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    gd = ImageDraw.Draw(fl_on)
    gd.polygon([(46, 22), (64, 6), (64, 58), (46, 42)], fill=(255, 238, 152, 180))
    fl_on.alpha_composite(fl_base, (0, 14))
    fl_on.save(UI_DIR / "hud_icon_flashlight_on.png")


def draw_adventurer_crouch(pose: str = "crouch") -> Image.Image:
    """Draw the explorer crouching low or crawling on hands and knees (512x512 -> 256x256).

    Feet/knees/hands rest on y ~= 454 to match the exact ground line of draw_adventurer().
    """
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    if pose == "crouch":
        cx = 248
        # Low tucked kneeling posture (head sits ~y=296 -> well below 1.10m ceiling!)
        hip_x, hip_y = cx - 22, 404
        sh_x, sh_y = cx + 10, 344
        head_x, head_y = cx + 22, 296

        # Back leg tucked horizontally along ground
        d.line((hip_x - 8, hip_y + 10, hip_x - 62, 434), fill=INK, width=42)
        d.line((hip_x - 8, hip_y + 10, hip_x - 62, 434), fill=(128, 110, 72, 255), width=28)
        d.rounded_rectangle((hip_x - 94, 412, hip_x - 42, 452), radius=10, fill=BOOT_BROWN, outline=INK, width=7)

        # Back arm bracing near knee
        d.line((sh_x - 16, sh_y + 8, sh_x + 28, 404), fill=INK, width=32)
        d.line((sh_x - 16, sh_y + 8, sh_x + 28, 404), fill=SAFARI_SHADE, width=20)

        # Backpack snug behind hunched torso
        d.rounded_rectangle((hip_x - 62, sh_y - 24, hip_x + 6, hip_y + 2), radius=16, fill=PACK_BROWN, outline=INK, width=8)
        d.rounded_rectangle((hip_x - 56, sh_y - 38, hip_x - 4, sh_y - 12), radius=10, fill=(168, 146, 98, 255), outline=INK, width=6)

        # Front bent leg & planted boot
        d.line((hip_x + 14, hip_y, cx + 48, 396), fill=INK, width=44)
        d.line((hip_x + 14, hip_y, cx + 48, 396), fill=SHORTS_OLIVE, width=30)
        d.line((cx + 48, 396, cx + 46, 438), fill=INK, width=36)
        d.line((cx + 48, 396, cx + 46, 438), fill=SKIN, width=24)
        d.rounded_rectangle((cx + 26, 424, cx + 82, 452), radius=10, fill=BOOT_BROWN, outline=INK, width=7)

        # Hunched torso shirt + belt
        torso_pts = [(hip_x - 24, hip_y + 10), (sh_x - 28, sh_y - 12), (sh_x + 36, sh_y - 4), (hip_x + 42, hip_y + 6)]
        d.polygon(torso_pts, fill=SAFARI_TAN, outline=INK, width=8)
        d.line((hip_x - 22, hip_y - 4, hip_x + 40, hip_y - 6), fill=BOOT_BROWN, width=16)
        d.rectangle((hip_x + 10, hip_y - 16, hip_x + 28, hip_y + 6), fill=GOLD_MID, outline=INK, width=5)

        # Front arm resting forward on knee
        d.line((sh_x + 8, sh_y + 6, cx + 62, 412), fill=INK, width=34)
        d.line((sh_x + 8, sh_y + 6, cx + 62, 412), fill=SAFARI_TAN, width=22)
        d.ellipse((cx + 46, 396, cx + 78, 428), fill=SKIN, outline=INK, width=6)

        # Neck firmly attached from collar into head
        d.line((sh_x + 4, sh_y - 4, head_x - 2, head_y + 24), fill=INK, width=42)
        d.line((sh_x + 4, sh_y - 4, head_x - 2, head_y + 24), fill=SKIN, width=28)

        # Head + pith helmet looking ahead
        d.ellipse((head_x - 42, head_y - 40, head_x + 44, head_y + 42), fill=SKIN, outline=INK, width=8)
        d.ellipse((head_x - 46, head_y - 4, head_x - 28, head_y + 18), fill=SKIN_SHADE, outline=INK, width=6)
        d.ellipse((head_x + 14, head_y - 6, head_x + 26, head_y + 10), fill=INK)
        d.ellipse((head_x + 18, head_y - 3, head_x + 23, head_y + 2), fill=(255, 255, 255, 255))
        d.arc((head_x + 6, head_y + 8, head_x + 32, head_y + 24), start=15, end=155, fill=INK, width=5)
        d.pieslice((head_x - 54, head_y - 90, head_x + 56, head_y + 22), start=180, end=360, fill=(216, 190, 138, 255), outline=INK, width=8)
        d.rectangle((head_x - 50, head_y - 40, head_x + 52, head_y - 24), fill=BOOT_BROWN, outline=INK, width=6)
        d.ellipse((head_x - 76, head_y - 36, head_x + 78, head_y - 6), fill=(202, 174, 120, 255), outline=INK, width=8)
        d.ellipse((head_x - 10, head_y - 94, head_x + 12, head_y - 80), fill=(192, 162, 108, 255), outline=INK, width=6)
    else:
        # Crawling on hands and knees rightward (two alternating stride frames!)
        step = -20 if pose == "crawl_1" else 20
        hip_x, hip_y = 176, 392
        sh_x, sh_y = 286, 386
        head_x, head_y = 336, 352 + (-4 if pose == "crawl_1" else 4)

        # Back leg / knee
        b_knee_x = hip_x - 10 - step
        d.line((hip_x - 10, hip_y + 8, b_knee_x, 434), fill=INK, width=40)
        d.line((hip_x - 10, hip_y + 8, b_knee_x, 434), fill=(128, 110, 72, 255), width=26)
        d.line((b_knee_x, 434, b_knee_x - 56, 436), fill=INK, width=32)
        d.line((b_knee_x, 434, b_knee_x - 56, 436), fill=SKIN_SHADE, width=20)
        d.rounded_rectangle((b_knee_x - 86, 412, b_knee_x - 42, 452), radius=10, fill=BOOT_BROWN, outline=INK, width=7)

        # Back arm reaching forward
        b_hand_x = sh_x + 30 + step
        d.line((sh_x - 6, sh_y + 10, b_hand_x, 436), fill=INK, width=32)
        d.line((sh_x - 6, sh_y + 10, b_hand_x, 436), fill=SAFARI_SHADE, width=20)
        d.ellipse((b_hand_x - 14, 422, b_hand_x + 18, 452), fill=SKIN_SHADE, outline=INK, width=6)

        # Horizontal backpack strapped across back
        d.rounded_rectangle((hip_x - 6, sh_y - 68, sh_x - 18, sh_y - 16), radius=16, fill=PACK_BROWN, outline=INK, width=8)
        d.rounded_rectangle((hip_x - 24, sh_y - 60, hip_x + 10, sh_y - 18), radius=12, fill=(168, 146, 98, 255), outline=INK, width=6)

        # Horizontal torso safari shirt
        d.rounded_rectangle((hip_x - 24, sh_y - 26, sh_x + 26, hip_y + 24), radius=24, fill=SAFARI_TAN, outline=INK, width=8)
        # Belt stripe
        d.rectangle((hip_x + 12, sh_y - 22, hip_x + 30, hip_y + 22), fill=BOOT_BROWN, outline=INK, width=5)

        # Front leg / knee
        f_knee_x = hip_x + 10 + step
        d.line((hip_x + 4, hip_y + 8, f_knee_x, 434), fill=INK, width=42)
        d.line((hip_x + 4, hip_y + 8, f_knee_x, 434), fill=SHORTS_OLIVE, width=28)
        d.line((f_knee_x, 434, f_knee_x - 58, 438), fill=INK, width=34)
        d.line((f_knee_x, 434, f_knee_x - 58, 438), fill=SKIN, width=22)
        d.rounded_rectangle((f_knee_x - 88, 412, f_knee_x - 44, 452), radius=10, fill=BOOT_BROWN, outline=INK, width=7)

        # Front arm planted/reaching
        f_hand_x = sh_x + 22 - step
        d.line((sh_x + 8, sh_y + 10, f_hand_x, 436), fill=INK, width=34)
        d.line((sh_x + 8, sh_y + 10, f_hand_x, 436), fill=SAFARI_TAN, width=22)
        d.ellipse((f_hand_x - 16, 422, f_hand_x + 16, 452), fill=SKIN, outline=INK, width=6)

        # Neck bridge firmly connecting shoulders/collar into head
        d.line((sh_x + 10, sh_y - 6, head_x - 16, head_y + 6), fill=INK, width=44)
        d.line((sh_x + 10, sh_y - 6, head_x - 16, head_y + 6), fill=SKIN, width=30)
        # Safari shirt collar rim
        d.line((sh_x + 4, sh_y - 22, sh_x + 20, sh_y + 6), fill=SAFARI_SHADE, width=10)

        # Head + pith helmet looking forward!
        d.ellipse((head_x - 40, head_y - 38, head_x + 44, head_y + 42), fill=SKIN, outline=INK, width=8)
        d.ellipse((head_x + 14, head_y - 6, head_x + 26, head_y + 8), fill=INK)
        d.ellipse((head_x + 18, head_y - 3, head_x + 23, head_y + 2), fill=(255, 255, 255, 255))
        d.arc((head_x + 6, head_y + 8, head_x + 32, head_y + 24), start=15, end=155, fill=INK, width=5)
        d.pieslice((head_x - 52, head_y - 86, head_x + 56, head_y + 22), start=180, end=360, fill=(216, 190, 138, 255), outline=INK, width=8)
        d.rectangle((head_x - 48, head_y - 38, head_x + 52, head_y - 22), fill=BOOT_BROWN, outline=INK, width=6)
        d.ellipse((head_x - 74, head_y - 34, head_x + 76, head_y - 4), fill=(202, 174, 120, 255), outline=INK, width=8)
        d.ellipse((head_x - 10, head_y - 90, head_x + 12, head_y - 76), fill=(192, 162, 108, 255), outline=INK, width=6)

    return finish_sprite(img, (256, 256), border_px=13, edge_px=4, seed=70 + len(pose))


def draw_new_enemies_and_vine_assets():
    # Paired Green Paper Liana Leaves
    vl = Image.new("RGBA", (220, 140), (0, 0, 0, 0))
    vld = ImageDraw.Draw(vl)
    for side in (-1, 1):
        pts = [
            (110, 72),
            (110 + side * 42, 32),
            (110 + side * 94, 48),
            (110 + side * 56, 98),
        ]
        vld.polygon(pts, fill=MOSS_LIGHT if side > 0 else MOSS_MID, outline=INK, width=6)
        vld.line((110, 72, 110 + side * 82, 52), fill=INK_SOFT, width=4)
    finish_sprite(vl, (128, 82), border_px=7, edge_px=3, seed=941).save(SPR_DIR / "prop_vine_leaf.png")

    # Sharp Bamboo/Cardboard Blowdart Projectile (pointing +X)
    dp = Image.new("RGBA", (256, 96), (0, 0, 0, 0))
    dpd = ImageDraw.Draw(dp)
    # Shaft
    dpd.rectangle((56, 42, 198, 54), fill=(192, 148, 86, 255), outline=INK, width=5)
    # Bright orange-yellow feather tuft (high contrast!)
    dpd.polygon([(14, 24), (72, 42), (72, 54), (14, 72), (32, 48)], fill=(238, 152, 54, 255), outline=INK, width=5)
    dpd.line((24, 34, 62, 45), fill=(255, 224, 112, 255), width=4)
    dpd.line((24, 62, 62, 51), fill=(255, 224, 112, 255), width=4)
    # Sharp steel/dark-paper tip
    dpd.polygon([(188, 34), (242, 48), (188, 62)], fill=STEEL_PAPER, outline=INK, width=5)
    finish_sprite(dp, (128, 48), border_px=7, edge_px=3, seed=942).save(SPR_DIR / "projectile_dart.png")

    # Carved Tiki Blowdart Totem (idle & glowing firing telegraph)
    for state in ("idle", "fire"):
        t = Image.new("RGBA", (400, 580), (0, 0, 0, 0))
        td = ImageDraw.Draw(t)
        cx = 200
        # Base plinth
        td.rounded_rectangle((84, 492, 316, 540), radius=10, fill=KRAFT_DARK, outline=INK, width=8)
        # Main carved stacked body
        td.rounded_rectangle((106, 150, 294, 498), radius=18, fill=KRAFT_MID, outline=INK, width=9)
        # Horizontal tier seams & carved chevrons
        for ty in (284, 392):
            td.line((108, ty, 292, ty), fill=INK, width=7)
            for zx in range(122, 272, 32):
                td.line((zx, ty + 18, zx + 16, ty + 34, zx + 32, ty + 18), fill=INK_SOFT, width=5)
        # Crown feathers/carvings
        for fx, fh, col in ((128, 84, MOSS_MID), (174, 52, GOLD_MID), (226, 52, GOLD_MID), (272, 84, MOSS_MID)):
            td.rounded_rectangle((fx - 18, fh, fx + 18, 162), radius=10, fill=col, outline=INK, width=6)
        # Fierce eyes (glowing amber when firing!)
        eye_col = (255, 198, 62, 255) if state == "fire" else KRAFT_LIGHT
        td.rounded_rectangle((132, 188, 184, 224), radius=8, fill=eye_col, outline=INK, width=6)
        td.rounded_rectangle((216, 188, 268, 224), radius=8, fill=eye_col, outline=INK, width=6)
        td.ellipse((150, 198, 168, 216), fill=INK)
        td.ellipse((232, 198, 250, 216), fill=INK)
        # Recessed blowdart mouth port
        mouth_r = 28 if state == "fire" else 22
        td.ellipse((cx - mouth_r - 12, 336 - mouth_r, cx + mouth_r + 12, 336 + mouth_r), fill=(48, 32, 22, 255), outline=INK, width=7)
        if state == "fire":
            td.ellipse((cx - 18, 336 - 14, cx + 18, 336 + 14), fill=(255, 162, 54, 220))
        # Carved nose
        td.polygon([(cx, 222), (cx - 18, 282), (cx + 18, 282)], fill=KRAFT_LIGHT, outline=INK, width=6)
        finish_sprite(t, (220, 320), border_px=13, edge_px=4, seed=945 + len(state)).save(SPR_DIR / f"totem_{state}.png")

    # Snap-Paper Jungle Chomper Plant (closed & wide-open jaw!)
    for state in ("closed", "open"):
        c = Image.new("RGBA", (440, 440), (0, 0, 0, 0))
        cd = ImageDraw.Draw(c)
        # Leafy base sitting on floor
        for ang_deg, col in ((-55, MOSS_DARK), (55, MOSS_DARK), (-25, MOSS_MID), (25, MOSS_MID)):
            ang = math.radians(ang_deg)
            lx = 220 + math.sin(ang) * 118
            ly = 372 - math.cos(ang) * 28
            cd.polygon([(220, 386), (220 + math.sin(ang) * 58, 332), (lx, ly), (220 + math.sin(ang) * 52, 398)], fill=col, outline=INK, width=6)
        # Thick green curved stem
        cd.line((212, 382, 200, 260, 224, 186), fill=INK, width=38, joint="curve")
        cd.line((212, 382, 200, 260, 224, 186), fill=MOSS_MID, width=24, joint="curve")
        # Head bulb (facing right)
        if state == "closed":
            cd.ellipse((152, 114, 306, 250), fill=MOSS_MID, outline=INK, width=9)
            cd.pieslice((166, 128, 294, 236), start=-16, end=16, fill=RED_PAPER, outline=INK, width=5)
            # Jagged white teeth poking along seam
            cd.line((224, 182, 308, 182), fill=INK, width=7)
            for tx in (242, 264, 286):
                cd.polygon([(tx - 8, 182), (tx, 166), (tx + 8, 182)], fill=DIE_CUT_CREAM, outline=INK, width=3)
        else:
            # Upper & lower jaws wide open showing terracotta interior & jagged paper teeth!
            cd.pieslice((138, 72, 326, 260), start=190, end=342, fill=MOSS_MID, outline=INK, width=9)
            cd.pieslice((148, 86, 316, 246), start=205, end=340, fill=RED_PAPER, outline=INK, width=4)
            cd.pieslice((138, 108, 326, 296), start=18, end=170, fill=MOSS_MID, outline=INK, width=9)
            cd.pieslice((148, 122, 316, 282), start=20, end=155, fill=RED_PAPER, outline=INK, width=4)
            # White paper teeth
            for tx in (228, 258, 288):
                cd.polygon([(tx - 9, 148), (tx, 174), (tx + 9, 148)], fill=DIE_CUT_CREAM, outline=INK, width=3)
                cd.polygon([(tx - 9, 218), (tx, 192), (tx + 9, 218)], fill=DIE_CUT_CREAM, outline=INK, width=3)
        # Spiky paper leaf collar
        cd.polygon([(148, 210), (112, 192), (138, 238)], fill=MOSS_LIGHT, outline=INK, width=5)
        cd.rounded_rectangle((158, 376, 282, 396), radius=7, fill=KRAFT_DARK, outline=INK, width=6)
        finish_sprite(c, (240, 240), border_px=13, edge_px=4, seed=950 + len(state)).save(SPR_DIR / f"chomper_{state}.png")

    # Origami Jungle Hornet (2 crisp wing-beat frames)
    for frame in (0, 1):
        h = Image.new("RGBA", (380, 340), (0, 0, 0, 0))
        hd = ImageDraw.Draw(h)
        wy = -56 if frame == 0 else 18
        # Translucent cream folded paper wings
        for wx, w_end in ((162, 76), (206, 134)):
            pts = [(wx, 154), (w_end, 112 + wy), (w_end + 86, 86 + wy), (wx + 24, 154)]
            hd.polygon(pts, fill=(242, 236, 216, 220), outline=INK, width=6)
            hd.line((wx, 154, w_end + 42, 102 + wy), fill=INK_SOFT, width=3)
        # Stinger tail
        hd.polygon([(84, 192), (42, 206), (86, 208)], fill=INK)
        # Striped golden-amber origami abdomen
        hd.ellipse((80, 148, 212, 228), fill=GOLD_MID, outline=INK, width=8)
        for sx in (114, 146, 178):
            hd.rectangle((sx, 154, sx + 16, 222), fill=INK)
        # Thorax & head facing right
        hd.ellipse((194, 142, 266, 212), fill=(116, 82, 46, 255), outline=INK, width=8)
        hd.ellipse((248, 138, 314, 206), fill=GOLD_LIGHT, outline=INK, width=8)
        # Fierce eye & antennae
        hd.ellipse((276, 154, 298, 178), fill=INK)
        hd.ellipse((284, 158, 292, 166), fill=(255, 255, 255, 255))
        hd.line((290, 142, 316, 106), fill=INK, width=6)
        hd.line((274, 142, 296, 108), fill=INK, width=6)
        finish_sprite(h, (200, 180), border_px=11, edge_px=4, seed=960 + frame).save(SPR_DIR / f"hornet_{frame + 1}.png")


def draw_player_slide() -> Image.Image:
    """Dynamic leaning-back boot-first downhill jungle slide pose with attached neck."""
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Dust speed streaks behind boots
    for sy, sx1, sx2 in ((398, 92, 168), (422, 68, 152), (376, 118, 178)):
        d.line((sx1, sy, sx2, sy), fill=(214, 188, 146, 210), width=9)

    # Backpack tilted back behind torso
    d.rounded_rectangle((116, 240, 198, 344), radius=16, fill=PACK_BROWN, outline=INK, width=8)
    d.line((122, 276, 192, 276), fill=INK, width=6)

    # Trailing/bent back leg & extended front leg sliding forward-right
    d.line((220, 342, 314, 386, 368, 412), fill=INK, width=38, joint="curve")
    d.line((220, 342, 314, 386, 368, 412), fill=SHORTS_OLIVE, width=24, joint="curve")
    d.rounded_rectangle((358, 378, 418, 424), radius=10, fill=BOOT_BROWN, outline=INK, width=7)

    d.line((238, 354, 326, 366, 392, 366), fill=INK, width=38, joint="curve")
    d.line((238, 354, 326, 366, 392, 366), fill=SKIN_SHADE, width=24, joint="curve")
    d.rounded_rectangle((380, 330, 434, 386), radius=10, fill=BOOT_BROWN, outline=INK, width=7)

    # Leaning-back safari torso
    d.polygon([(164, 232), (242, 206), (288, 328), (208, 362)], fill=SAFARI_TAN, outline=INK, width=9)
    d.line((204, 336, 282, 306), fill=BOOT_BROWN, width=16)
    d.rectangle((236, 312, 258, 332), fill=GOLD_MID, outline=INK, width=4)

    # Bracing back arm & balancing front arm
    d.line((192, 248, 128, 358), fill=INK, width=32)
    d.line((192, 248, 128, 358), fill=SAFARI_SHADE, width=20)
    d.ellipse((112, 344, 146, 376), fill=SKIN, outline=INK, width=6)

    d.line((234, 224, 328, 226), fill=INK, width=32)
    d.line((234, 224, 328, 226), fill=SAFARI_TAN, width=20)
    d.ellipse((314, 210, 346, 242), fill=SKIN, outline=INK, width=6)

    # Attached neck bridge connecting collar to tilted head
    d.line((212, 214, 198, 178), fill=INK, width=46)
    d.line((212, 214, 198, 178), fill=SKIN, width=32)

    # Head + cheerful grinning face + slightly tilted pith helmet
    hx, hy = 196, 152
    d.ellipse((hx - 44, hy - 44, hx + 46, hy + 46), fill=SKIN, outline=INK, width=8)
    d.ellipse((hx + 14, hy - 8, hx + 26, hy + 8), fill=INK)
    d.ellipse((hx + 18, hy - 5, hx + 23, hy), fill=(255, 255, 255, 255))
    d.arc((hx + 6, hy + 8, hx + 32, hy + 26), start=10, end=155, fill=INK, width=6)
    d.pieslice((hx - 58, hy - 94, hx + 58, hy + 20), start=180, end=360, fill=(216, 190, 138, 255), outline=INK, width=8)
    d.rectangle((hx - 52, hy - 42, hx + 54, hy - 26), fill=BOOT_BROWN, outline=INK, width=6)
    d.ellipse((hx - 78, hy - 38, hx + 80, hy - 6), fill=(202, 174, 120, 255), outline=INK, width=8)

    return finish_sprite(img, (256, 256), border_px=13, edge_px=4, seed=79)


def draw_hornet_sting() -> Image.Image:
    """Aggressive diving hornet attack frame with tucked wings & glinting stinger!"""
    h = Image.new("RGBA", (420, 340), (0, 0, 0, 0))
    hd = ImageDraw.Draw(h)
    # Swept-back folded wings
    for wx, w_end in ((152, 68), (192, 108)):
        pts = [(wx, 150), (w_end, 118), (w_end + 66, 98), (wx + 24, 148)]
        hd.polygon(pts, fill=(242, 236, 216, 225), outline=INK, width=6)
    # Prominent elongated gleaming stinger curving forward-downward beneath abdomen
    hd.polygon([(112, 196), (34, 242), (124, 216)], fill=(198, 206, 214, 255), outline=INK, width=6)
    hd.line((44, 238, 104, 206), fill=(255, 252, 228, 255), width=4)
    # Striped amber abdomen tilted for attack
    hd.ellipse((98, 146, 232, 226), fill=GOLD_MID, outline=INK, width=8)
    for sx in (132, 166, 198):
        hd.rectangle((sx, 152, sx + 16, 220), fill=INK)
    # Thorax & angry head
    hd.ellipse((214, 138, 286, 210), fill=(116, 82, 46, 255), outline=INK, width=8)
    hd.ellipse((268, 134, 336, 204), fill=GOLD_LIGHT, outline=INK, width=8)
    # Fierce slanting red-amber eye brow
    hd.ellipse((296, 152, 320, 176), fill=(208, 62, 44, 255), outline=INK, width=4)
    hd.ellipse((306, 158, 314, 166), fill=INK)
    hd.line((286, 138, 326, 154), fill=INK, width=7)
    hd.line((312, 136, 344, 104), fill=INK, width=6)
    hd.line((294, 138, 324, 106), fill=INK, width=6)
    return finish_sprite(h, (220, 180), border_px=11, edge_px=4, seed=965)


def draw_blowdart_hunter(aiming: bool = False) -> Image.Image:
    """Cardboard masked jungle blowdart hunter with long bamboo blowpipe."""
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 220

    # Feathered leaf headdress
    for ang_deg, col in ((-52, MOSS_DARK), (-26, MOSS_LIGHT), (0, GOLD_MID), (26, MOSS_LIGHT), (52, MOSS_DARK)):
        ang = math.radians(ang_deg - 90)
        lx = cx + math.cos(ang) * 96
        ly = 166 + math.sin(ang) * 96
        d.line((cx, 168, lx, ly), fill=INK, width=28)
        d.line((cx, 168, lx, ly), fill=col, width=16)

    # Crouched legs
    d.line((cx - 26, 338, cx - 54, 434), fill=INK, width=36)
    d.line((cx - 26, 338, cx - 54, 434), fill=BOOT_BROWN, width=22)
    d.line((cx + 22, 338, cx + 56, 434), fill=INK, width=36)
    d.line((cx + 22, 338, cx + 56, 434), fill=BOOT_BROWN, width=22)
    d.rounded_rectangle((cx - 76, 422, cx - 28, 448), radius=8, fill=KRAFT_DEEP, outline=INK, width=6)
    d.rounded_rectangle((cx + 30, 422, cx + 80, 448), radius=8, fill=KRAFT_DEEP, outline=INK, width=6)

    # Leaf cloak / tunic
    d.polygon([(cx - 48, 232), (cx + 46, 232), (cx + 68, 366), (cx - 66, 366)], fill=MOSS_DARK, outline=INK, width=8)
    d.polygon([(cx - 44, 242), (cx + 44, 242), (cx + 34, 332), (cx - 34, 332)], fill=(158, 114, 72, 255), outline=INK, width=6)
    for zx in range(cx - 48, cx + 48, 24):
        d.polygon([(zx, 344), (zx + 12, 376), (zx + 24, 344)], fill=MOSS_MID, outline=INK, width=4)

    # Carved painted wooden mask head
    d.rounded_rectangle((cx - 42, 134, cx + 44, 230), radius=18, fill=(198, 132, 72, 255), outline=INK, width=8)
    # War paint stripes
    d.line((cx - 36, 198, cx + 38, 198), fill=RED_PAPER, width=8)
    d.line((cx - 36, 152, cx + 38, 152), fill=DIE_CUT_CREAM, width=6)
    eye_col = (255, 212, 68, 255) if aiming else DIE_CUT_CREAM
    d.ellipse((cx + 4, 162, cx + 30, 186), fill=eye_col, outline=INK, width=5)
    d.ellipse((cx + 14, 169, cx + 24, 179), fill=INK)

    # Arms raising long bamboo blowpipe to right (+X)
    pipe_y = 204 if aiming else 252
    d.line((cx - 12, 256, cx + 52, pipe_y + 6), fill=INK, width=28)
    d.line((cx - 12, 256, cx + 52, pipe_y + 6), fill=KRAFT_DARK, width=16)
    d.rounded_rectangle((cx + 18, pipe_y - 9, 444, pipe_y + 9), radius=5, fill=(168, 146, 82, 255), outline=INK, width=6)
    # Bamboo ring bands
    for bx in (cx + 76, cx + 132, cx + 188):
        d.line((bx, pipe_y - 9, bx, pipe_y + 9), fill=INK_SOFT, width=5)
    # Glowing amber warning glint when aiming!
    if aiming:
        d.ellipse((432, pipe_y - 20, 472, pipe_y + 20), fill=(255, 196, 64, 240), outline=INK, width=4)
        d.ellipse((444, pipe_y - 8, 460, pipe_y + 8), fill=(255, 250, 224, 255))

    return finish_sprite(img, (256, 256), border_px=13, edge_px=4, seed=971 + (1 if aiming else 0))


def draw_jeep_and_obstacles():
    # Off-road cardboard 4x4 Jeep (body without wheels so wheels spin!)
    j = Image.new("RGBA", (760, 480), (0, 0, 0, 0))
    jd = ImageDraw.Draw(j)

    # Spare tire mounted at rear
    jd.ellipse((52, 186, 134, 304), fill=(58, 52, 48, 255), outline=INK, width=10)
    jd.ellipse((74, 224, 112, 266), fill=KRAFT_LIGHT, outline=INK, width=6)

    # Roof luggage crate & rollbar
    jd.rounded_rectangle((176, 66, 368, 128), radius=10, fill=KRAFT_MID, outline=INK, width=8)
    jd.line((176, 66, 368, 128), fill=INK_SOFT, width=5)
    jd.line((368, 66, 176, 128), fill=INK_SOFT, width=5)
    jd.line((158, 220, 184, 126, 408, 126, 464, 214), fill=INK, width=22, joint="curve")
    jd.line((158, 220, 184, 126, 408, 126, 464, 214), fill=KRAFT_DARK, width=10, joint="curve")

    # Tinted paper windshield glass
    jd.polygon([(402, 134), (456, 214), (376, 214), (376, 134)], fill=(182, 218, 228, 200), outline=INK, width=7)

    # Main boxy olive/ochre off-road chassis
    body_pts = [(108, 214), (586, 214), (664, 232), (682, 294), (664, 344), (104, 344)]
    jd.polygon(body_pts, fill=(118, 134, 78, 255), outline=INK, width=11)
    # Warm ochre stripe accent
    jd.polygon([(112, 266), (674, 266), (676, 294), (108, 294)], fill=GOLD_MID, outline=INK, width=5)
    # Hood louvres & door seam
    jd.rectangle((268, 218, 412, 338), outline=INK, width=6)
    jd.rounded_rectangle((284, 242, 322, 258), radius=4, fill=BOOT_BROWN, outline=INK, width=4)
    for hx in (530, 560, 590):
        jd.line((hx, 228, hx, 256), fill=INK_SOFT, width=5)
    # Front bumper & warm headlight
    jd.rounded_rectangle((654, 298, 708, 342), radius=8, fill=KRAFT_DARK, outline=INK, width=8)
    jd.ellipse((646, 232, 686, 276), fill=(255, 240, 172, 255), outline=INK, width=7)
    # Wheel well arches
    for wx in (224, 548):
        jd.pieslice((wx - 88, 258, wx + 88, 434), start=180, end=360, fill=(44, 32, 24, 255), outline=INK, width=9)

    finish_sprite(j, (380, 240), border_px=13, edge_px=4, seed=980).save(SPR_DIR / "prop_offroad_jeep.png")

    # Separate Jeep Wheel (rotates during arrival!)
    wh = Image.new("RGBA", (180, 180), (0, 0, 0, 0))
    wd = ImageDraw.Draw(wh)
    wd.ellipse((14, 14, 166, 166), fill=(54, 48, 44, 255), outline=INK, width=10)
    # Chunky treads
    for i in range(12):
        ang = (i / 12.0) * math.tau
        tx = 90 + math.cos(ang) * 70
        ty = 90 + math.sin(ang) * 70
        wd.ellipse((tx - 9, ty - 9, tx + 9, ty + 9), fill=(44, 38, 34, 255))
    # Cardboard rim & cross spokes
    wd.ellipse((46, 46, 134, 134), fill=KRAFT_LIGHT, outline=INK, width=8)
    wd.line((54, 90, 126, 90), fill=INK, width=8)
    wd.line((90, 54, 90, 126), fill=INK, width=8)
    wd.ellipse((74, 74, 106, 106), fill=GOLD_MID, outline=INK, width=5)
    finish_sprite(wh, (76, 76), border_px=6, edge_px=3, seed=981).save(SPR_DIR / "prop_jeep_wheel.png")

    # Fallen Mossy Giant Trunk & Boulders roadblock
    ft = Image.new("RGBA", (640, 440), (0, 0, 0, 0))
    fd = ImageDraw.Draw(ft)
    # Back boulders
    fd.polygon([(120, 390), (156, 210), (262, 182), (344, 290), (318, 396)], fill=(154, 136, 114, 255), outline=INK, width=10)
    fd.polygon([(388, 396), (434, 198), (544, 216), (578, 390)], fill=(138, 120, 98, 255), outline=INK, width=10)
    # Giant fallen bark trunk across the road
    fd.rounded_rectangle((62, 238, 542, 394), radius=64, fill=(122, 86, 54, 255), outline=INK, width=11)
    # Cut log rings on front end
    fd.ellipse((426, 238, 558, 394), fill=KRAFT_LIGHT, outline=INK, width=10)
    fd.ellipse((450, 262, 534, 370), fill=None, outline=KRAFT_DARK, width=6)
    fd.ellipse((472, 286, 512, 346), fill=None, outline=KRAFT_DARK, width=5)
    # Bark grooves & green moss cap
    for by in (280, 326, 358):
        fd.line((96, by, 412, by + 6), fill=INK_SOFT, width=7)
    fd.pieslice((118, 196, 374, 304), start=175, end=365, fill=MOSS_MID, outline=INK, width=7)
    fd.pieslice((164, 182, 314, 262), start=180, end=360, fill=MOSS_LIGHT, outline=INK, width=5)
    # Broken leafy twigs
    fd.line((258, 208, 288, 112), fill=INK, width=18)
    fd.line((258, 208, 288, 112), fill=MOSS_DARK, width=8)
    fd.ellipse((248, 72, 336, 134), fill=MOSS_LIGHT, outline=INK, width=7)
    finish_sprite(ft, (320, 220), border_px=13, edge_px=4, seed=982).save(SPR_DIR / "prop_fallen_trunk.png")


def draw_raft_and_waterfall():
    # Lashed Cardboard Bamboo Raft
    rf = Image.new("RGBA", (680, 280), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rf)

    # Stern cargo crate & rope coil
    rd.rounded_rectangle((84, 72, 182, 168), radius=8, fill=KRAFT_MID, outline=INK, width=8)
    rd.line((88, 76, 178, 164), fill=INK_SOFT, width=6)
    rd.line((178, 76, 88, 164), fill=INK_SOFT, width=6)
    # Bamboo side rail
    rd.line((142, 118, 538, 118), fill=INK, width=18)
    rd.line((142, 118, 538, 118), fill=(186, 148, 86, 255), width=9)
    for rx in (198, 340, 488):
        rd.line((rx, 118, rx, 172), fill=INK, width=16)
        rd.line((rx, 118, rx, 172), fill=BOOT_BROWN, width=8)

    # Stacked main lashed bamboo logs curving up at the bow (+X)
    for ly, lcol in ((162, (194, 154, 92, 255)), (198, (168, 128, 72, 255)), (230, (142, 106, 58, 255))):
        rd.polygon([(46, ly - 16), (566, ly - 16), (636, ly - 44), (622, ly - 4), (566, ly + 18), (46, ly + 18)], fill=lcol, outline=INK, width=8)
        for bx in (152, 286, 424, 542):
            rd.line((bx, ly - 14, bx, ly + 16), fill=INK_SOFT, width=5)
    # Heavy twine rope lashings
    for lx in (134, 344, 526):
        rd.rounded_rectangle((lx - 14, 142, lx + 14, 248), radius=6, fill=(214, 188, 140, 255), outline=INK, width=6)
        rd.line((lx - 10, 176, lx + 10, 182), fill=INK_SOFT, width=4)
        rd.line((lx - 10, 208, lx + 10, 214), fill=INK_SOFT, width=4)

    finish_sprite(rf, (340, 140), border_px=11, edge_px=4, seed=985).save(SPR_DIR / "prop_raft.png")

    # Seamless Vertical Cascading Paper Waterfall Sheet
    w, h = 256, 512
    wf = Image.new("RGBA", (w, h), (96, 154, 172, 238))
    wd = ImageDraw.Draw(wf)
    rng = random.Random(986)
    for x_band in range(0, w, 24):
        col = (122, 178, 194, 240) if (x_band // 24) % 2 == 0 else (78, 132, 152, 240)
        wd.rectangle((x_band, 0, x_band + 24, h), fill=col)
    # Vertical cascading white/cream paper foam streaks (wrapped seamlessly)
    for _ in range(44):
        sx = rng.randint(12, w - 12)
        sy = rng.randint(0, h - 1)
        sh = rng.randint(48, 140)
        sw = rng.randint(5, 14)
        col = (232, 244, 246, 210) if rng.random() < 0.65 else (188, 224, 234, 195)
        for oy in (0, -h, h):
            wd.rounded_rectangle((sx, sy + oy, sx + sw, sy + oy + sh), radius=sw // 2, fill=col)
    wf = apply_marker_coloring(wf, random.Random(987), strength=0.45)
    wf = add_paper_grain(wf, rng, speckle_count=700, fiber_count=55)
    wf.save(SPR_DIR / "diorama_waterfall.png")


def draw_horizon_vista_assets():
    # Sunlit Marker-Colored Sky Horizon Gradient (full-bleed 1024x512)
    w, h = 1024, 512
    sky = Image.new("RGBA", (w, h), (186, 214, 222, 255))
    sd = ImageDraw.Draw(sky)
    top_col = (146, 188, 206)
    mid_col = (206, 222, 214)
    bot_col = (242, 214, 162)
    for y in range(h):
        t = y / float(h - 1)
        if t < 0.58:
            k = t / 0.58
            c = (
                clamp(top_col[0] + (mid_col[0] - top_col[0]) * k),
                clamp(top_col[1] + (mid_col[1] - top_col[1]) * k),
                clamp(top_col[2] + (mid_col[2] - top_col[2]) * k),
                255,
            )
        else:
            k = (t - 0.58) / 0.42
            c = (
                clamp(mid_col[0] + (bot_col[0] - mid_col[0]) * k),
                clamp(mid_col[1] + (bot_col[1] - mid_col[1]) * k),
                clamp(mid_col[2] + (bot_col[2] - mid_col[2]) * k),
                255,
            )
        sd.line((0, y, w, y), fill=c)
    sky = apply_marker_coloring(sky, random.Random(990), strength=0.38)
    sky = add_paper_grain(sky, random.Random(991), speckle_count=1600, fiber_count=120)
    sky.save(SPR_DIR / "diorama_sky_horizon.png")

    # Distant Blue-Sage Jungle Mountain Range + Far Pyramid Silhouette (seamless X!)
    mw, mh = 1024, 420
    mt = Image.new("RGBA", (mw, mh), (0, 0, 0, 0))
    md = ImageDraw.Draw(mt)
    pts = [(0, mh)]
    peaks = [(0, 228), (110, 152), (240, 206), (380, 118), (520, 198), (660, 134), (800, 184), (920, 148), (1024, 228)]
    pts.extend(peaks)
    pts.append((mw, mh))
    md.polygon(pts, fill=(134, 162, 154, 255), outline=(92, 116, 110, 255), width=5)
    # Distant stepped pyramid silhouette peeking over saddle
    py_pts = [(488, 196), (488, 174), (502, 174), (502, 152), (516, 152), (516, 132), (558, 132), (558, 152), (572, 152), (572, 174), (586, 174), (586, 196)]
    md.polygon(py_pts, fill=(152, 172, 154, 255), outline=(104, 122, 112, 255), width=4)
    # Gentle lighter mist ridge line
    md.polygon([(0, mh), (0, 290), (220, 240), (460, 276), (720, 228), (940, 274), (1024, 290), (1024, mh)], fill=(116, 146, 134, 255), outline=(82, 108, 98, 255), width=4)
    mt = apply_marker_coloring(mt, random.Random(992), strength=0.65)
    mt = add_paper_grain(mt, random.Random(993), speckle_count=1200, fiber_count=90)
    mt.save(SPR_DIR / "diorama_distant_mountains.png")

    # Mid-Distance Rolling Jungle Canopy Ridge (seamless X!)
    cw, ch = 1024, 340
    cn = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cn)
    rng = random.Random(994)
    cd.rectangle((0, 210, cw, ch), fill=(86, 118, 72, 255))
    for i in range(16):
        cx = (i / 16.0) * cw + rng.uniform(-14, 14)
        rx = rng.uniform(56, 92)
        ry = rng.uniform(62, 108)
        cy = rng.uniform(165, 225)
        col = (94, 128, 76, 255) if i % 2 == 0 else (76, 108, 64, 255)
        for ox in (0, cw, -cw):
            cd.ellipse((cx + ox - rx, cy - ry, cx + ox + rx, cy + ry), fill=col, outline=(52, 76, 42, 255), width=4)
    cn = apply_marker_coloring(cn, random.Random(995), strength=0.72)
    cn = add_paper_grain(cn, rng, speckle_count=1200, fiber_count=90)
    cn.save(SPR_DIR / "diorama_mid_canopy_ridge.png")

    # Continuous Tall Jungle Tree Trunk (wider canvas so zero clipped leaves, seamless branches!)
    tw, th = 420, 900
    tr = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    td = ImageDraw.Draw(tr)
    cx = tw // 2
    # Alternating side leafy boughs drawn first so bark meets trunk cleanly with zero gap
    for by, side, rx in ((130, 1, 74), (340, -1, 72), (560, 1, 68), (740, -1, 62)):
        bx0 = cx + side * 8
        bx1 = cx + side * (rx + 68)
        td.line((bx0, by + 26, bx1 - side * 26, by), fill=INK, width=26)
        td.line((bx0, by + 26, bx1 - side * 26, by), fill=(112, 78, 48, 255), width=14)
        ex0 = min(bx1 - rx - 18, bx1 + 18)
        ex1 = max(bx1 - rx - 18, bx1 + 18)
        if side < 0:
            ex0, ex1 = bx1 - 18, bx1 + rx + 18
        td.ellipse((ex0, by - 46, ex1, by + 34), fill=MOSS_MID if side > 0 else MOSS_DARK, outline=INK, width=6)
        td.ellipse((ex0 + 14, by - 36, ex1 - 18, by + 8), fill=MOSS_LIGHT)
    # Thick tapering bark column full height
    td.polygon([(cx - 66, th - 10), (cx - 40, 0), (cx + 40, 0), (cx + 66, th - 10)], fill=(124, 88, 56, 255), outline=INK, width=8)
    for bx in (cx - 26, cx + 4, cx + 26):
        td.line((bx, 18, bx + (bx - cx) * 0.25, th - 18), fill=INK_SOFT, width=4)
    tr = apply_marker_coloring(tr, random.Random(996), strength=0.78)
    tr = add_paper_grain(tr, random.Random(997), speckle_count=1000, fiber_count=75)
    tr.save(SPR_DIR / "diorama_tall_trunk.png")

    # Scissored Cream Paper Cloud
    cl = Image.new("RGBA", (320, 170), (0, 0, 0, 0))
    cld = ImageDraw.Draw(cl)
    for bx, by, rx, ry in ((92, 102, 58, 38), (160, 74, 68, 52), (228, 104, 56, 36)):
        cld.ellipse((bx - rx, by - ry, bx + rx, by + ry), fill=(246, 240, 224, 255))
    cld.rounded_rectangle((72, 92, 248, 140), radius=24, fill=(246, 240, 224, 255))
    cld.line((76, 136, 244, 136), fill=(208, 198, 176, 255), width=5)
    finish_sprite(cl, (280, 140), border_px=8, edge_px=3, fill_color=(236, 224, 198, 255), seed=998, marker_strength=0.25).save(SPR_DIR / "diorama_paper_cloud.png")

    # Golden Marker-Colored Paper Sun Cutout
    su = Image.new("RGBA", (260, 260), (0, 0, 0, 0))
    sud = ImageDraw.Draw(su)
    for i in range(12):
        ang = (i / 12.0) * math.tau
        p1 = (130 + math.cos(ang - 0.14) * 76, 130 + math.sin(ang - 0.14) * 76)
        p2 = (130 + math.cos(ang) * 116, 130 + math.sin(ang) * 116)
        p3 = (130 + math.cos(ang + 0.14) * 76, 130 + math.sin(ang + 0.14) * 76)
        sud.polygon([p1, p2, p3], fill=GOLD_LIGHT, outline=INK_SOFT, width=4)
    sud.ellipse((56, 56, 204, 204), fill=(252, 218, 108, 255), outline=INK_SOFT, width=6)
    sud.ellipse((78, 78, 182, 182), fill=(255, 238, 158, 255))
    finish_sprite(su, (220, 220), border_px=8, edge_px=3, seed=999, marker_strength=0.45).save(SPR_DIR / "diorama_paper_sun.png")


def draw_thought_bubble():
    """Scissored cream-paper cloud thought bubble with sepia ink & trailing dots."""
    w, h = 460, 250
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Trailing little thought circles pointing down toward Daniel's pith helmet
    d.ellipse((160, 200, 188, 226), fill=(250, 244, 228, 255), outline=INK, width=5)
    d.ellipse((184, 172, 220, 204), fill=(250, 244, 228, 255), outline=INK, width=5)

    # Scalloped cloud silhouette (base outline + clean filled cream interior)
    bumps = [
        (88, 118, 54, 46),
        (144, 84, 66, 44),
        (230, 74, 86, 44),
        (318, 86, 68, 44),
        (372, 120, 52, 46),
        (342, 154, 62, 38),
        (256, 160, 82, 38),
        (160, 158, 74, 38),
        (102, 150, 54, 36),
    ]
    for bx, by, rx, ry in bumps:
        d.ellipse((bx - rx - 5, by - ry - 5, bx + rx + 5, by + ry + 5), fill=INK)
    d.rounded_rectangle((72, 82, 388, 170), radius=34, fill=(252, 246, 232, 255))
    for bx, by, rx, ry in bumps:
        d.ellipse((bx - rx, by - ry, bx + rx, by + ry), fill=(252, 246, 232, 255))
    # Subtle warm pencil shadow rim along lower cloud belly
    d.arc((98, 134, 362, 186), start=12, end=168, fill=(214, 198, 168, 210), width=6)

    img = apply_die_cut_border(img, border_px=7, edge_px=3, fill_color=(232, 218, 190, 255), seed=1060, marker_strength=0.22)
    img.save(SPR_DIR / "ui_thought_bubble.png")


def draw_title_banner():
    """Crafted cardboard title emblem plaque for Danger Daniel: Secrets of Xochitlan."""
    w, h = 920, 340
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Tucked green paper jungle leaves behind upper corners
    for side in (-1, 1):
        cx = w // 2 + side * 384
        for dy, dx_off, col in ((-10, side * 40, MOSS_DARK), (26, side * 58, MOSS_MID)):
            pts = [
                (cx - side * 24, 108 + dy),
                (cx + dx_off, 48 + dy),
                (cx + dx_off + side * 28, 92 + dy),
                (cx - side * 8, 128 + dy),
            ]
            d.polygon(pts, fill=col, outline=INK, width=6)

    # Crossed machete + crossbow bolt emblem crest at top center
    crest_cx, crest_cy = w // 2, 62
    d.line((crest_cx - 88, crest_cy + 34, crest_cx + 88, crest_cy - 34), fill=INK, width=20)
    d.line((crest_cx - 88, crest_cy + 34, crest_cx + 88, crest_cy - 34), fill=STEEL_PAPER, width=10)
    d.line((crest_cx + 88, crest_cy + 34, crest_cx - 88, crest_cy - 34), fill=INK, width=18)
    d.line((crest_cx + 88, crest_cy + 34, crest_cx - 88, crest_cy - 34), fill=(196, 148, 86, 255), width=8)
    d.polygon([(crest_cx - 102, crest_cy - 38), (crest_cx - 72, crest_cy - 40), (crest_cx - 80, crest_cy - 14)], fill=GOLD_LIGHT, outline=INK, width=4)
    d.ellipse((crest_cx - 34, crest_cy - 34, crest_cx + 34, crest_cy + 34), fill=GOLD_MID, outline=INK, width=7)
    d.ellipse((crest_cx - 20, crest_cy - 20, crest_cx + 20, crest_cy + 20), fill=GOLD_LIGHT, outline=INK_SOFT, width=4)

    # Main hand-colored kraft cardboard plaque body
    d.rounded_rectangle((62, 82, w - 62, 248), radius=24, fill=KRAFT_LIGHT, outline=INK, width=9)
    # Recessed golden Mayan meander inner border frame
    d.rounded_rectangle((84, 102, w - 84, 228), radius=14, fill=(224, 194, 146, 255), outline=GOLD_DARK, width=6)
    for mx in range(114, w - 118, 42):
        d.line((mx, 108, mx + 20, 108, mx + 20, 118, mx + 10, 118), fill=(138, 98, 56, 210), width=4)
        d.line((mx, 222, mx + 20, 222, mx + 20, 212, mx + 10, 212), fill=(138, 98, 56, 210), width=4)

    # Corner brass rivets
    for rx, ry in ((98, 118), (w - 98, 118), (98, 214), (w - 98, 214)):
        d.ellipse((rx - 8, ry - 8, rx + 8, ry + 8), fill=GOLD_MID, outline=INK, width=4)

    # Darker kraft lower ribbon bar for subtitle ("SECRETS OF XOCHITLAN")
    d.polygon([(128, 232), (w - 128, 232), (w - 102, 266), (w - 128, 300), (128, 300), (102, 266)], fill=(96, 66, 40, 255), outline=INK, width=8)
    d.line((138, 242, w - 138, 242), fill=GOLD_MID, width=3)
    d.line((138, 290, w - 138, 290), fill=GOLD_MID, width=3)

    # Angled masking-tape strips holding the corners of the cardboard sign
    for tx, ty, ang_dir in ((78, 92, -1), (w - 78, 92, 1)):
        tape_pts = [
            (tx - 38, ty - 8 + ang_dir * 16),
            (tx + 38, ty - 8 - ang_dir * 16),
            (tx + 44, ty + 14 - ang_dir * 16),
            (tx - 32, ty + 14 + ang_dir * 16),
        ]
        d.polygon(tape_pts, fill=TAPE_COLOR, outline=(176, 160, 128, 210), width=2)

    img = apply_die_cut_border(img, border_px=10, edge_px=4, seed=1050, marker_strength=0.65)
    img.save(UI_DIR / "title_banner.png")


def draw_title_hero_daniel():
    """Heroic 3/4 cardboard standee cutout of Danger Daniel for the title screen.

    Distinct pose from in-game sprites: one boot planted on a mossy carved Mayan
    stone block, left hand tipping his pith helmet, right hand raising his curved
    machete diagonally toward the title banner, crossbow strapped behind shoulder.
    """
    W, H = 760, 920
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def draw_capsule(p0, p1, width, fill_col, outline_col=INK, outline_w=10):
        d.line((p0[0], p0[1], p1[0], p1[1]), fill=outline_col, width=width + outline_w * 2)
        r_out = width * 0.5 + outline_w
        d.ellipse((p0[0] - r_out, p0[1] - r_out, p0[0] + r_out, p0[1] + r_out), fill=outline_col)
        d.ellipse((p1[0] - r_out, p1[1] - r_out, p1[0] + r_out, p1[1] + r_out), fill=outline_col)
        d.line((p0[0], p0[1], p1[0], p1[1]), fill=fill_col, width=width)
        r_in = width * 0.5
        d.ellipse((p0[0] - r_in, p0[1] - r_in, p0[0] + r_in, p0[1] + r_in), fill=fill_col)
        d.ellipse((p1[0] - r_in, p1[1] - r_in, p1[0] + r_in, p1[1] + r_in), fill=fill_col)

    def draw_boot(ankle, toe_dir=1, scale=1.0):
        ax, ay = ankle
        s = scale
        if toe_dir >= 0:
            box = (ax - 30 * s, ay - 14 * s, ax + 68 * s, ay + 40 * s)
            sole_y = ay + 34 * s
            d.rounded_rectangle(box, radius=int(18 * s), fill=BOOT_BROWN, outline=INK, width=9)
            d.line((ax - 24 * s, sole_y, ax + 62 * s, sole_y), fill=(62, 38, 22, 255), width=10)
            # Boot highlight & laces
            d.line((ax + 8 * s, ay + 2 * s, ax + 44 * s, ay + 10 * s), fill=(154, 108, 68, 255), width=6)
            for lx in (ax + 12 * s, ax + 24 * s):
                d.line((lx, ay - 8 * s, lx + 4 * s, ay + 10 * s), fill=(226, 200, 152, 255), width=5)
        else:
            box = (ax - 60 * s, ay - 14 * s, ax + 34 * s, ay + 40 * s)
            sole_y = ay + 34 * s
            d.rounded_rectangle(box, radius=int(18 * s), fill=BOOT_BROWN, outline=INK, width=9)
            d.line((ax - 54 * s, sole_y, ax + 28 * s, sole_y), fill=(62, 38, 22, 255), width=10)
            d.line((ax - 38 * s, ay + 10 * s, ax - 4 * s, ay + 2 * s), fill=(154, 108, 68, 255), width=6)

    # 1. Crossbow strapped diagonally behind Daniel's backpack & left shoulder
    # Solid wooden stock
    d.line((300, 488, 178, 250), fill=INK, width=28)
    d.line((300, 488, 178, 250), fill=(124, 82, 46, 255), width=14)
    # Thick brass bow prod peeking clearly above left shoulder (polygon so outline wraps cleanly)
    prod_pts = []
    for i in range(13):
        t = i / 12.0
        ang = math.radians(196.0 + t * 136.0)
        prod_pts.append((196 + math.cos(ang) * 90, 272 + math.sin(ang) * 70))
    for i in range(12, -1, -1):
        t = i / 12.0
        ang = math.radians(196.0 + t * 136.0)
        prod_pts.append((196 + math.cos(ang) * 68, 272 + math.sin(ang) * 50))
    d.polygon(prod_pts, fill=GOLD_MID, outline=INK, width=7)
    # Crisp dark-twine bowstring connecting prod tips
    d.line((118, 250, 256, 232), fill=INK_SOFT, width=5)
    # Strapped bolt red fletching
    d.polygon([(164, 224), (186, 214), (192, 240), (170, 248)], fill=RED_PAPER, outline=INK, width=6)

    # 2. Expedition Backpack + rolled bedroll (viewer's left side)
    d.rounded_rectangle((196, 384, 314, 578), radius=26, fill=PACK_BROWN, outline=INK, width=10)
    d.rectangle((204, 444, 306, 468), fill=(108, 72, 42, 255), outline=INK, width=6)
    d.rounded_rectangle((222, 488, 288, 548), radius=10, fill=(122, 84, 52, 255), outline=INK, width=6)
    d.ellipse((248, 468, 264, 484), fill=GOLD_MID, outline=INK, width=4)
    # Rolled blanket/bedroll on top of backpack
    d.rounded_rectangle((194, 344, 302, 396), radius=20, fill=(172, 148, 98, 255), outline=INK, width=9)
    d.ellipse((194, 344, 234, 396), fill=(138, 114, 72, 255), outline=INK, width=7)
    d.arc((204, 356, 224, 384), start=0, end=290, fill=INK_SOFT, width=4)
    # Pack leather straps around bedroll
    d.line((242, 346, 242, 396), fill=BOOT_BROWN, width=12)
    d.line((276, 346, 276, 396), fill=BOOT_BROWN, width=12)

    # 3. Mossy Carved Mayan Stone Block (drawn under raised front boot)
    # Back top face (slight 2.5D bevel!)
    d.polygon([(378, 692), (576, 678), (602, 706), (392, 724)], fill=(196, 166, 122, 255), outline=INK, width=9)
    # Front stone block face
    d.polygon([(388, 718), (598, 702), (588, 842), (376, 856)], fill=KRAFT_DARK, outline=INK, width=10)
    # Side shaded face
    d.polygon([(332, 712), (378, 692), (388, 718), (376, 856), (324, 838)], fill=KRAFT_DEEP, outline=INK, width=10)
    # Carved Mayan meander spiral on front face
    sp_pts = [(420, 822), (420, 742), (558, 732), (554, 814), (456, 820), (456, 766), (522, 762), (520, 792), (484, 794)]
    d.line(sp_pts, fill=(96, 70, 44, 255), width=8, joint="curve")
    d.line([(p[0] + 3, p[1] + 3) for p in sp_pts], fill=(176, 142, 98, 200), width=3, joint="curve")
    # Small mossy paper tufts draped over the stone corner
    moss_pts = [(350, 716), (392, 696), (432, 704), (464, 692), (488, 712), (466, 738), (434, 724), (402, 748), (370, 732)]
    d.polygon(moss_pts, fill=MOSS_MID, outline=INK, width=7)
    d.polygon([(366, 716), (396, 704), (430, 712), (452, 700), (456, 718), (412, 726)], fill=MOSS_LIGHT)
    # Small fern/leaf peeking right side of stone
    d.polygon([(588, 774), (642, 736), (626, 782), (656, 788), (590, 812)], fill=MOSS_MID, outline=INK, width=7)

    # Lower earth shadow slab under standing boot for solid grounding
    d.ellipse((142, 818, 366, 868), fill=(116, 86, 56, 255), outline=INK, width=8)
    d.ellipse((160, 826, 344, 856), fill=MOSS_DARK)

    # 4. Back Leg (Daniel's right / viewer's left — planted solidly on ground)
    draw_capsule((286, 568), (244, 694), 46, SKIN_SHADE)
    draw_capsule((244, 694), (232, 800), 42, SKIN_SHADE)
    # Short cuff drawn OVER leg so no paper-doll seam shows
    draw_capsule((288, 562), (258, 668), 64, (128, 110, 72, 255))
    draw_boot((236, 800), toe_dir=-1, scale=1.08)

    # 5. Front Leg (Daniel's left / viewer's right — bent heroically onto stone block!)
    draw_capsule((368, 566), (484, 594), 48, SKIN)
    draw_capsule((484, 594), (492, 678), 44, SKIN)
    # Olive shorts cuff on raised thigh
    draw_capsule((362, 560), (458, 586), 68, SHORTS_OLIVE)
    draw_boot((492, 678), toe_dir=1, scale=1.12)

    # 6. Shorts pelvis + brass-buckled leather belt
    d.rounded_rectangle((258, 514, 412, 600), radius=24, fill=SHORTS_OLIVE, outline=INK, width=10)
    d.line((336, 558, 336, 598), fill=INK_SOFT, width=6)

    # 7. Safari Torso (slightly angled 3/4 right toward the title banner!)
    torso = [(258, 384), (416, 378), (410, 540), (262, 546)]
    d.polygon(torso, fill=SAFARI_TAN, outline=INK, width=10)
    # Subtle side shading
    d.polygon([(262, 388), (318, 384), (316, 538), (266, 540)], fill=SAFARI_SHADE)
    # Open V shirt collar flaps
    d.polygon([(312, 378), (368, 376), (344, 422)], fill=(182, 146, 112, 255), outline=INK, width=6)
    d.polygon([(310, 376), (344, 422), (294, 414)], fill=SAFARI_TAN, outline=INK, width=6)
    d.polygon([(370, 374), (344, 422), (392, 412)], fill=SAFARI_TAN, outline=INK, width=6)
    # Two buttoned safari chest pockets
    for px0, py0 in ((286, 434), (356, 430)):
        d.rounded_rectangle((px0, py0, px0 + 42, py0 + 46), radius=6, fill=(188, 160, 112, 255), outline=INK, width=6)
        d.line((px0 + 2, py0 + 16, px0 + 40, py0 + 16), fill=INK, width=5)
        d.ellipse((px0 + 18, py0 + 20, px0 + 24, py0 + 26), fill=BOOT_BROWN)
    # Diagonal leather backpack strap across chest + brass clasp
    d.line((282, 382, 392, 514), fill=INK, width=32)
    d.line((282, 382, 392, 514), fill=PACK_BROWN, width=18)
    d.rounded_rectangle((318, 428, 344, 456), radius=5, fill=GOLD_MID, outline=INK, width=5)
    # Leather belt + brass buckle + leather pouch on hip
    d.rectangle((256, 514, 414, 548), fill=BOOT_BROWN, outline=INK, width=8)
    d.rounded_rectangle((334, 510, 374, 552), radius=7, fill=GOLD_MID, outline=INK, width=7)
    d.rounded_rectangle((344, 520, 364, 542), radius=3, fill=GOLD_LIGHT)
    d.rounded_rectangle((242, 526, 290, 580), radius=10, fill=(134, 92, 54, 255), outline=INK, width=7)

    # 8. Neck — compact & firmly overlapping torso collar below & behind head ellipse above!
    d.rectangle((318, 332, 372, 404), fill=SKIN, outline=INK, width=9)
    # Soft chin shadow right under jaw
    d.rectangle((322, 346, 368, 368), fill=SKIN_SHADE)

    # 9. Head (large, expressive 3/4 portrait seated snugly on neck!)
    hx, hy = 348, 276
    # Ear (viewer's left side)
    d.ellipse((hx - 94, hy - 14, hx - 54, hy + 36), fill=SKIN_SHADE, outline=INK, width=9)
    d.arc((hx - 82, hy - 2, hx - 66, hy + 22), start=90, end=270, fill=INK_SOFT, width=5)
    # Main head oval
    d.ellipse((hx - 78, hy - 78, hx + 82, hy + 82), fill=SKIN, outline=INK, width=10)
    # Soft cheek shading on left side of face
    d.arc((hx - 70, hy - 64, hx + 56, hy + 72), start=112, end=244, fill=SKIN_SHADE, width=14)
    # Warm brown hair tufts peeking beneath the helmet brim
    d.polygon([(hx - 74, hy - 4), (hx - 80, hy - 48), (hx - 34, hy - 56), (hx - 48, hy - 16)], fill=(96, 62, 36, 255), outline=INK, width=7)
    d.polygon([(hx + 46, hy - 34), (hx + 76, hy - 44), (hx + 74, hy - 12)], fill=(96, 62, 36, 255), outline=INK, width=6)

    # Expressive 3/4 Eyes (bright, sparkling adventurer look!)
    for ex, er in ((hx + 6, 13), (hx + 52, 11)):
        ey = hy - 8
        d.ellipse((ex - er, ey - er - 4, ex + er, ey + er + 4), fill=INK)
        d.ellipse((ex - er * 0.15, ey - er * 0.72, ex + er * 0.65, ey - er * 0.05), fill=(255, 255, 255, 255))
        d.ellipse((ex - er * 0.55, ey + er * 0.18, ex - er * 0.15, ey + er * 0.52), fill=(255, 255, 255, 220))
    # Confident raised eyebrows
    d.arc((hx - 14, hy - 44, hx + 24, hy - 18), start=198, end=342, fill=INK, width=8)
    d.arc((hx + 34, hy - 46, hx + 68, hy - 20), start=195, end=345, fill=INK, width=7)
    # Small friendly nose curve
    d.arc((hx + 22, hy - 2, hx + 46, hy + 22), start=275, end=95, fill=INK_SOFT, width=6)
    # Rosy cheeks
    d.ellipse((hx - 28, hy + 18, hx + 0, hy + 36), fill=(232, 148, 128, 135))
    d.ellipse((hx + 48, hy + 14, hx + 72, hy + 30), fill=(232, 148, 128, 135))
    # Big confident adventure grin!
    d.arc((hx + 0, hy + 20, hx + 60, hy + 58), start=12, end=162, fill=INK, width=8)

    # 10. Iconic Pith Helmet (jauntily tilted slightly back-left!)
    ht_cx, ht_cy = hx - 4, hy - 48
    # Crown dome
    d.pieslice((ht_cx - 94, ht_cy - 108, ht_cx + 96, ht_cy + 80), start=180, end=360, fill=(216, 190, 138, 255), outline=INK, width=10)
    # Top button finial
    d.ellipse((ht_cx - 16, ht_cy - 118, ht_cx + 18, ht_cy - 90), fill=(192, 162, 108, 255), outline=INK, width=8)
    # Sunlit highlight arc
    d.arc((ht_cx - 72, ht_cy - 94, ht_cx + 66, ht_cy + 20), start=198, end=318, fill=(246, 228, 184, 255), width=12)
    # Brown leather hatband
    d.rounded_rectangle((ht_cx - 92, ht_cy - 28, ht_cx + 94, ht_cy - 2), radius=8, fill=BOOT_BROWN, outline=INK, width=8)
    # Small brass emblem pin on front-right hatband
    d.ellipse((ht_cx + 28, ht_cy - 24, ht_cx + 48, ht_cy - 4), fill=GOLD_LIGHT, outline=INK, width=5)
    # Wide pith helmet brim
    d.ellipse((ht_cx - 134, ht_cy - 22, ht_cx + 136, ht_cy + 36), fill=(202, 174, 120, 255), outline=INK, width=10)
    d.arc((ht_cx - 116, ht_cy - 12, ht_cx + 118, ht_cy + 28), start=14, end=166, fill=(166, 138, 92, 255), width=8)

    # 11. Left Arm (viewer's left) reaching up to tip the brim of his pith helmet!
    # Draw combined bare arm outline first, then fill, so elbow bends seamlessly!
    def draw_bent_arm(shoulder, elbow, wrist, arm_w, skin_col, sleeve_frac, sleeve_col):
        sw = arm_w + 16
        # Full sepia ink silhouette
        for p0, p1, w in ((shoulder, elbow, arm_w), (elbow, wrist, arm_w - 2)):
            r = w * 0.5 + 10
            d.line((p0[0], p0[1], p1[0], p1[1]), fill=INK, width=w + 20)
            d.ellipse((p0[0] - r, p0[1] - r, p0[0] + r, p0[1] + r), fill=INK)
            d.ellipse((p1[0] - r, p1[1] - r, p1[0] + r, p1[1] + r), fill=INK)
        # Continuous interior skin fill
        for p0, p1, w in ((shoulder, elbow, arm_w), (elbow, wrist, arm_w - 2)):
            r = w * 0.5
            d.line((p0[0], p0[1], p1[0], p1[1]), fill=skin_col, width=w)
            d.ellipse((p0[0] - r, p0[1] - r, p0[0] + r, p0[1] + r), fill=skin_col)
            d.ellipse((p1[0] - r, p1[1] - r, p1[0] + r, p1[1] + r), fill=skin_col)
        # Short safari sleeve cuff overlapping shoulder half of upper arm
        cx1 = shoulder[0] + (elbow[0] - shoulder[0]) * sleeve_frac
        cy1 = shoulder[1] + (elbow[1] - shoulder[1]) * sleeve_frac
        draw_capsule(shoulder, (cx1, cy1), sw, sleeve_col)

    draw_bent_arm((270, 404), (178, 368), (218, 232), 36, SKIN, 0.56, SAFARI_SHADE)
    # Left hand gripping the helmet brim!
    d.ellipse((194, 200, 252, 256), fill=SKIN, outline=INK, width=9)
    d.line((208, 218, 238, 216), fill=INK_SOFT, width=5)
    d.line((212, 232, 240, 230), fill=INK_SOFT, width=5)

    # 12. Right Arm (viewer's right) extended proudly holding curved machete!
    draw_bent_arm((400, 404), (508, 444), (566, 358), 38, SKIN, 0.56, SAFARI_TAN)

    # Gleaming Curved Machete held diagonally up-right toward the title banner!
    d.line((550, 386, 588, 326), fill=INK, width=32)
    d.line((550, 386, 588, 326), fill=BOOT_BROWN, width=18)
    for frac in (0.28, 0.56):
        tx = 550 + (588 - 550) * frac
        ty = 386 + (326 - 386) * frac
        d.line((tx - 9, ty - 6, tx + 9, ty + 6), fill=TAPE_COLOR[:3] + (255,), width=6)
    # Brass crossguard
    d.line((562, 306, 616, 340), fill=INK, width=20)
    d.line((562, 306, 616, 340), fill=GOLD_MID, width=10)
    # Sleek slightly curved silver-paper machete blade (tip cleanly inside canvas x<712, y>78!)
    blade_pts = [
        (580, 314),
        (626, 206),
        (686, 98),
        (704, 118),
        (676, 212),
        (660, 248),
        (606, 330),
    ]
    d.polygon(blade_pts, fill=STEEL_PAPER, outline=INK, width=10)
    d.polygon([(594, 320), (656, 242), (674, 208), (694, 118), (700, 122), (672, 218), (606, 328)], fill=STEEL_SHADE)
    d.line((592, 300, 676, 122), fill=(252, 254, 255, 255), width=7)
    # Little hand-drawn cream sparkle glint near machete tip
    sx, sy = 638, 108
    d.polygon([(sx, sy - 22), (sx + 6, sy - 6), (sx + 22, sy), (sx + 6, sy + 6), (sx, sy + 22), (sx - 6, sy + 6), (sx - 22, sy), (sx - 6, sy - 6)], fill=(255, 246, 198, 255), outline=INK_SOFT, width=4)

    # Right hand fingers wrapped securely around machete handle
    d.ellipse((540, 328, 598, 386), fill=SKIN, outline=INK, width=9)
    d.line((554, 344, 586, 354), fill=INK_SOFT, width=5)
    d.line((550, 360, 582, 370), fill=INK_SOFT, width=5)

    finish_sprite(img, (460, 560), border_px=18, edge_px=6, seed=1080, marker_strength=0.68).save(UI_DIR / "title_hero_daniel.png")


def draw_rolling_boulder() -> Image.Image:
    """Giant corrugated-cardboard carved Aztec Sun Boulder for STAGE 1-12 Temple Escape."""
    img = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = 512, 512
    r_outer = 432

    # Slightly faceted hand-cut stone-cardboard outer silhouette (20-sided irregular wheel)
    rng = random.Random(1201)
    pts = []
    for i in range(20):
        ang = (i / 20.0) * math.tau
        rad = r_outer + rng.uniform(-14, 12)
        pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
    d.polygon(pts, fill=(138, 114, 86, 255), outline=INK, width=14)

    # Inner recessed carved stone face
    d.ellipse((cx - 386, cy - 386, cx + 386, cy + 386), fill=(166, 138, 102, 255), outline=INK, width=10)
    # Warm sunlit top-left rim bevel & deep lower-right shadow crescent
    d.arc((cx - 368, cy - 368, cx + 368, cy + 368), start=190, end=315, fill=(214, 186, 142, 255), width=22)
    d.arc((cx - 368, cy - 368, cx + 368, cy + 368), start=15, end=135, fill=(104, 82, 58, 255), width=24)

    # 8 chunky radial sun-gear spokes (makes rolling spin super legible!)
    for i in range(8):
        ang = (i / 8.0) * math.tau
        a0 = ang - 0.16
        a1 = ang + 0.16
        r0, r1 = 225, 368
        spoke = [
            (cx + math.cos(a0) * r0, cy + math.sin(a0) * r0),
            (cx + math.cos(a0 * 0.995 + ang * 0.005) * r1, cy + math.sin(a0 * 0.995 + ang * 0.005) * r1),
            (cx + math.cos(a1 * 0.995 + ang * 0.005) * r1, cy + math.sin(a1 * 0.995 + ang * 0.005) * r1),
            (cx + math.cos(a1) * r0, cy + math.sin(a1) * r0),
        ]
        fill_col = (196, 158, 106, 255) if i % 2 == 0 else (146, 116, 82, 255)
        d.polygon(spoke, fill=fill_col, outline=INK, width=8)
        # Carved inner diamond notch on alternating spokes
        mx = cx + math.cos(ang) * 296
        my = cy + math.sin(ang) * 296
        if i % 2 == 0:
            d.ellipse((mx - 22, my - 22, mx + 22, my + 22), fill=GOLD_MID, outline=INK, width=6)
        else:
            d.ellipse((mx - 16, my - 16, mx + 16, my + 16), fill=(92, 70, 48, 255), outline=INK, width=5)

    # Carved inner sun ring
    d.ellipse((cx - 228, cy - 228, cx + 228, cy + 228), fill=(122, 96, 68, 255), outline=INK, width=10)
    d.ellipse((cx - 184, cy - 184, cx + 184, cy + 184), fill=GOLD_DARK, outline=INK, width=9)
    d.ellipse((cx - 146, cy - 146, cx + 146, cy + 146), fill=GOLD_MID, outline=INK, width=8)

    # Stylized menacing Mayan Sun Face in center medallion
    # Eyes
    for sx in (-48, 48):
        d.rounded_rectangle((cx + sx - 28, cy - 52, cx + sx + 28, cy - 12), radius=8, fill=INK)
        d.ellipse((cx + sx - 10, cy - 42, cx + sx + 10, cy - 22), fill=(252, 224, 128, 255))
    # Brow ridge
    d.line((cx - 82, cy - 66, cx - 12, cy - 48, cx + 12, cy - 48, cx + 82, cy - 66), fill=INK, width=12)
    # Angular nose & grimacing step-tooth mouth
    d.polygon([(cx, cy - 24), (cx + 18, cy + 14), (cx - 18, cy + 14)], fill=GOLD_DARK, outline=INK, width=7)
    d.rounded_rectangle((cx - 72, cy + 32, cx + 72, cy + 80), radius=10, fill=INK)
    for tx in (-50, -18, 14, 46):
        d.rectangle((cx + tx - 10, cy + 38, cx + tx + 10, cy + 56), fill=DIE_CUT_CREAM)
        d.rectangle((cx + tx - 10, cy + 60, cx + tx + 10, cy + 74), fill=DIE_CUT_CREAM)

    # Hand-drawn cracks & corrugated flute peeks + masking-tape patch for craft charm!
    cracks = [
        [(235, 290), (288, 326), (318, 378)],
        [(778, 330), (722, 362), (696, 405)],
        [(312, 742), (368, 694), (412, 672)],
        [(720, 725), (672, 668), (642, 646)],
    ]
    for crack in cracks:
        d.line(crack, fill=INK, width=8)

    # Masking tape cross-patch holding a cracked upper edge together
    tape_pts = [(338, 124), (452, 102), (464, 152), (350, 174)]
    d.polygon(tape_pts, fill=TAPE_COLOR, outline=INK_SOFT, width=5)

    # Moss tufts glued along two rim spots
    d.ellipse((690, 210, 774, 268), fill=MOSS_MID, outline=INK, width=7)
    d.ellipse((724, 240, 788, 286), fill=MOSS_LIGHT, outline=INK, width=6)
    d.ellipse((202, 640, 276, 706), fill=MOSS_DARK, outline=INK, width=7)

    return finish_sprite(img, (512, 512), border_px=16, edge_px=6, seed=1202, marker_strength=0.72)


def main():
    print("Generating cardboard textures & normal maps...")
    gen_cardboard_face(512, (192, 152, 106), "cardboard_face", glyph_strength=0.0, dark=False)
    gen_cardboard_face(512, (176, 138, 94), "temple_frieze", glyph_strength=1.0, dark=False)
    gen_cardboard_face(512, (74, 58, 46), "dark_cardboard", glyph_strength=0.8, dark=True)
    gen_cardboard_edge()
    gen_paper_moss()
    gen_paper_water()
    gen_masking_tape()

    print("Generating adventurer & weapon standee sprites...")
    for pose in ("idle", "run_1", "run_2", "jump", "slash", "shoot", "ko", "vine_hang"):
        draw_adventurer(pose).save(SPR_DIR / f"player_{pose}.png")
    for pose in ("crouch", "crawl_1", "crawl_2"):
        draw_adventurer_crouch(pose).save(SPR_DIR / f"player_{pose}.png")
    draw_player_slide().save(SPR_DIR / "player_slide.png")
    draw_weapons_and_fx()

    print("Generating enemy standees...")
    draw_spider(0).save(SPR_DIR / "spider_1.png")
    draw_spider(1).save(SPR_DIR / "spider_2.png")
    draw_guardian("idle_1").save(SPR_DIR / "guardian_1.png")
    draw_guardian("idle_2").save(SPR_DIR / "guardian_2.png")
    draw_guardian("attack").save(SPR_DIR / "guardian_attack.png")
    draw_bat(0).save(SPR_DIR / "bat_1.png")
    draw_bat(1).save(SPR_DIR / "bat_2.png")
    draw_beetle(0).save(SPR_DIR / "beetle_1.png")
    draw_beetle(1).save(SPR_DIR / "beetle_2.png")

    print("Generating props, pickups & diorama cutouts...")
    draw_props_and_pickups()
    draw_diorama_pieces()
    draw_cavern_assets()
    draw_new_enemies_and_vine_assets()
    draw_hornet_sting().save(SPR_DIR / "hornet_sting.png")
    draw_blowdart_hunter(False).save(SPR_DIR / "hunter_idle.png")
    draw_blowdart_hunter(True).save(SPR_DIR / "hunter_aim.png")
    draw_jeep_and_obstacles()
    draw_raft_and_waterfall()
    draw_horizon_vista_assets()
    draw_rolling_boulder().save(SPR_DIR / "hazard_rolling_boulder.png")

    print("Generating HUD assets...")
    draw_hud_assets()
    draw_title_banner()
    draw_title_hero_daniel()
    draw_thought_bubble()
    print("Done! All assets written to assets/.")


if __name__ == "__main__":
    main()
