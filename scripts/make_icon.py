#!/usr/bin/env python3
"""Generate macOS AppIcon.icns for ContextParade using local assets."""

import math
import os
import random
import shutil
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SPRITE_PATH = ROOT / "skins" / "01_christmas" / "sprite.png"
RES_DIR = ROOT / "resources"
ICON_PNG = RES_DIR / "AppIcon.png"
ICON_ICNS = RES_DIR / "AppIcon.icns"
ICONSET_DIR = ROOT / "build" / "AppIcon.iconset"


def rounded_rect_mask(size: int, pad: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle([pad, pad, size - pad, size - pad], radius=radius, fill=255)
    return mask


def make_master_icon() -> Image.Image:
    size = 1024
    pad = 100
    radius = 186

    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))

    # 1. Soft drop shadow under squircle
    shadow_mask = rounded_rect_mask(size, pad, radius)
    shadow = Image.new("RGBA", (size, size), (6, 12, 28, 120))
    shadow_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shadow_layer.paste(shadow, (0, 18), shadow_mask)
    shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(24))
    canvas = Image.alpha_composite(canvas, shadow_layer)

    # 2. Gradient card background (deep winter indigo -> midnight sky -> icy horizon)
    bg = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bg_draw = ImageDraw.Draw(bg)
    top_col = (15, 25, 58)
    mid_col = (24, 48, 96)
    bot_col = (34, 86, 138)
    inner_h = size - 2 * pad
    for y in range(pad, size - pad):
        t = (y - pad) / max(1, inner_h - 1)
        if t < 0.58:
            u = t / 0.58
            r = int(top_col[0] + (mid_col[0] - top_col[0]) * u)
            g = int(top_col[1] + (mid_col[1] - top_col[1]) * u)
            b = int(top_col[2] + (mid_col[2] - top_col[2]) * u)
        else:
            u = (t - 0.58) / 0.42
            r = int(mid_col[0] + (bot_col[0] - mid_col[0]) * u)
            g = int(mid_col[1] + (bot_col[1] - mid_col[1]) * u)
            b = int(mid_col[2] + (bot_col[2] - mid_col[2]) * u)
        bg_draw.line([(pad, y), (size - pad, y)], fill=(r, g, b, 255))

    # Subtle radial aurora glow behind sprite
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse([210, 210, 860, 740], fill=(95, 195, 255, 70))
    gdraw.ellipse([360, 490, 880, 860], fill=(255, 215, 130, 48))
    glow = glow.filter(ImageFilter.GaussianBlur(75))
    bg = Image.alpha_composite(bg, glow)

    # Crisp starry snow specks
    rng = random.Random(20261220)
    stars = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(stars)
    for _ in range(42):
        sx = rng.randint(pad + 36, size - pad - 36)
        sy = rng.randint(pad + 36, size - pad - 220)
        sr = rng.choice([2, 3, 4, 5])
        alpha = rng.randint(90, 210)
        sdraw.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=(235, 248, 255, alpha))
    bg = Image.alpha_composite(bg, stars)

    # 3. Progress track bar near bottom of icon
    track_y = 735
    track_h = 26
    track_x0 = pad + 72
    track_x1 = size - pad - 72
    progress_ratio = 0.72
    fill_x1 = int(track_x0 + (track_x1 - track_x0) * progress_ratio)

    track_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    tdraw = ImageDraw.Draw(track_layer)
    # Track rail background
    tdraw.rounded_rectangle(
        [track_x0, track_y - track_h // 2, track_x1, track_y + track_h // 2],
        radius=track_h // 2,
        fill=(255, 255, 255, 52),
    )
    # Glowing active rail
    glow_bar = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gb_draw = ImageDraw.Draw(glow_bar)
    gb_draw.rounded_rectangle(
        [track_x0, track_y - track_h // 2 - 4, fill_x1, track_y + track_h // 2 + 4],
        radius=track_h // 2 + 4,
        fill=(120, 220, 255, 165),
    )
    glow_bar = glow_bar.filter(ImageFilter.GaussianBlur(14))
    bg = Image.alpha_composite(bg, glow_bar)

    # Horizontal gradient fill bar
    bar_grad = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bar_draw = ImageDraw.Draw(bar_grad)
    span = max(1, fill_x1 - track_x0)
    for x in range(track_x0, fill_x1 + 1):
        u = (x - track_x0) / span
        r = int(95 + (245 - 95) * u)
        g = int(205 + (252 - 205) * u)
        b = int(255)
        bar_draw.line([(x, track_y - track_h // 2), (x, track_y + track_h // 2)], fill=(r, g, b, 255))
    bar_mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(bar_mask).rounded_rectangle(
        [track_x0, track_y - track_h // 2, fill_x1, track_y + track_h // 2],
        radius=track_h // 2,
        fill=255,
    )
    bg = Image.alpha_composite(bg, track_layer)
    bg.paste(bar_grad, (0, 0), bar_mask)

    # Bright leading tip orb on progress bar
    orb = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    odraw = ImageDraw.Draw(orb)
    odraw.ellipse([fill_x1 - 22, track_y - 22, fill_x1 + 22, track_y + 22], fill=(255, 255, 255, 230))
    orb = orb.filter(ImageFilter.GaussianBlur(5))
    bg = Image.alpha_composite(bg, orb)

    # 4. Hero sprite (Santa sleigh) positioned right above progress bar
    sprite = Image.open(SPRITE_PATH).convert("RGBA")
    bbox = sprite.getbbox()
    if bbox:
        sprite = sprite.crop(bbox)
    target_w = 680
    scale = target_w / sprite.width
    target_h = int(round(sprite.height * scale))
    sprite = sprite.resize((target_w, target_h), Image.Resampling.LANCZOS)

    sp_x = (size - target_w) // 2 + 6
    sp_y = track_y - target_h - 32

    # Soft shadow behind sprite
    sp_shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sp_alpha = sprite.getchannel("A")
    black_sp = Image.new("RGBA", sprite.size, (8, 16, 36, 115))
    sp_shadow.paste(black_sp, (sp_x, sp_y + 12), sp_alpha)
    sp_shadow = sp_shadow.filter(ImageFilter.GaussianBlur(14))
    bg = Image.alpha_composite(bg, sp_shadow)

    sp_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sp_layer.paste(sprite, (sp_x, sp_y), sprite)
    bg = Image.alpha_composite(bg, sp_layer)

    # 5. Subtle inner glass border
    border = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bdraw = ImageDraw.Draw(border)
    bdraw.rounded_rectangle(
        [pad + 2, pad + 2, size - pad - 2, size - pad - 2],
        radius=radius - 2,
        outline=(255, 255, 255, 58),
        width=4,
    )
    bg = Image.alpha_composite(bg, border)

    # Clip card to rounded squircle mask
    card = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    card.paste(bg, (0, 0), shadow_mask)
    canvas = Image.alpha_composite(canvas, card)
    return canvas


def build_icns():
    RES_DIR.mkdir(parents=True, exist_ok=True)
    if ICONSET_DIR.exists():
        shutil.rmtree(ICONSET_DIR)
    ICONSET_DIR.mkdir(parents=True, exist_ok=True)

    master = make_master_icon()
    master.save(ICON_PNG, format="PNG")
    print(f"Generated: {ICON_PNG}")

    sizes = [
        (16, "icon_16x16.png"),
        (32, "icon_16x16@2x.png"),
        (32, "icon_32x32.png"),
        (64, "icon_32x32@2x.png"),
        (128, "icon_128x128.png"),
        (256, "icon_128x128@2x.png"),
        (256, "icon_256x256.png"),
        (512, "icon_256x256@2x.png"),
        (512, "icon_512x512.png"),
        (1024, "icon_512x512@2x.png"),
    ]
    for px, name in sizes:
        out_path = ICONSET_DIR / name
        subprocess.run(
            ["sips", "-z", str(px), str(px), str(ICON_PNG), "--out", str(out_path)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

    subprocess.run(
        ["iconutil", "-c", "icns", str(ICONSET_DIR), "-o", str(ICON_ICNS)],
        check=True,
    )
    shutil.rmtree(ICONSET_DIR)
    print(f"Generated: {ICON_ICNS} ({ICON_ICNS.stat().st_size} bytes)")


if __name__ == "__main__":
    build_icns()
