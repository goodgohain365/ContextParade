#!/usr/bin/env python3
"""
Render all ContextParade skins offscreen and compose README demo GIFs:
  - docs/demos/<skin_id>.gif       (individual skin demo cards)
  - docs/demos/all_skins_parade.gif (2x4 synchronized parade overview)
"""
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
BIN = ROOT / "bin" / "ContextParade"
TMP_FRAMES = ROOT / "tmp" / "demo_frames"
OUT_DIR = ROOT / "docs" / "demos"

BG_HEX = (24, 26, 36)        # Deep IDE dark slate (#181A24)
CARD_BG = (30, 33, 46)       # Card surface (#1E212E)
BORDER_COL = (52, 57, 78)    # Subtle border
LINE_COL = (66, 72, 96)      # Mock input-box top border
TEXT_MAIN = (232, 236, 248)
TEXT_SUB = (142, 150, 178)

FPS_MS = 65  # ~15.4 fps


def load_font(size: int, bold: bool = False):
    candidates = [
        "/System/Library/Fonts/SFNS.ttf",
        "/System/Library/Fonts/HelveticaNeue.ttc",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return ImageFont.load_default()


FONT_TITLE = load_font(12, bold=True)
FONT_BADGE = load_font(10, bold=False)
FONT_HEADER = load_font(15, bold=True)
FONT_SUB = load_font(11, bold=False)


def build_card_bg(card_w: int, card_h: int, title: str, tag: str) -> Image.Image:
    img = Image.new("RGBA", (card_w, card_h), BG_HEX + (255,))
    draw = ImageDraw.Draw(img)
    # Rounded card
    draw.rounded_rectangle(
        [2, 2, card_w - 3, card_h - 3],
        radius=10,
        fill=CARD_BG + (255,),
        outline=BORDER_COL + (255,),
        width=1,
    )
    # Header label
    draw.text((14, 8), title, fill=TEXT_MAIN + (255,), font=FONT_TITLE)
    tb = draw.textbbox((0, 0), tag, font=FONT_BADGE)
    tw = tb[2] - tb[0]
    draw.text((card_w - 14 - tw, 9), tag, fill=TEXT_SUB + (255,), font=FONT_BADGE)
    # Mock IDE input top rule right below the HUD track
    draw.line([(12, card_h - 9), (card_w - 12, card_h - 9)], fill=LINE_COL + (255,), width=1)
    return img


def save_gif(frames_rgb: list[Image.Image], path: Path, duration_ms: int = FPS_MS, colors: int = 192):
    # Quantize with a shared palette from a montage of key frames for clean colors & small size
    sample_indices = sorted(set([0, len(frames_rgb) // 3, len(frames_rgb) * 2 // 3, len(frames_rgb) - 4, len(frames_rgb) - 1]))
    w, h = frames_rgb[0].size
    montage = Image.new("RGB", (w, h * len(sample_indices)))
    for idx, fi in enumerate(sample_indices):
        montage.paste(frames_rgb[fi], (0, idx * h))
    palette_img = montage.quantize(colors=colors, method=Image.Quantize.MEDIANCUT)

    q_frames = [
        f.quantize(palette=palette_img, dither=Image.Dither.FLOYDSTEINBERG)
        for f in frames_rgb
    ]
    durations = [duration_ms] * len(q_frames)
    durations[-1] = 450  # brief pause on final celebration frame
    q_frames[0].save(
        path,
        save_all=True,
        append_images=q_frames[1:],
        duration=durations,
        loop=0,
        optimize=True,
        disposal=2,
    )


def main():
    if not BIN.exists():
        print(f"Building {BIN} first...", file=sys.stderr)
        subprocess.run(["bash", str(ROOT / "build.sh")], check=True)

    if TMP_FRAMES.exists():
        shutil.rmtree(TMP_FRAMES)
    TMP_FRAMES.mkdir(parents=True, exist_ok=True)
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    print("Exporting offscreen frames via ContextParade --export-demos ...", file=sys.stderr)
    subprocess.run([str(BIN), "--export-demos", str(TMP_FRAMES)], check=True)

    manifest = json.loads((TMP_FRAMES / "manifest.json").read_text(encoding="utf-8"))
    print(f"Found {len(manifest)} skins in manifest.", file=sys.stderr)

    # Individual card dimensions (1x display size, supersampled from 2x PNG)
    hud_w, hud_h = 480, 82
    card_w, card_h = 504, 108  # 12px side padding, 22px top header, 4px bottom margin
    all_skin_frames: list[list[Image.Image]] = []

    for idx, meta in enumerate(manifest, start=1):
        sid = meta["id"]
        title = f"{idx:02d} · {meta['nameEn']}"
        tag = sid
        skin_dir = TMP_FRAMES / sid
        pngs = sorted(skin_dir.glob("frame_*.png"))
        if not pngs:
            continue

        base = build_card_bg(card_w, card_h, title, tag)
        frames_rgb: list[Image.Image] = []
        for p in pngs:
            ov = Image.open(p).convert("RGBA")
            if ov.size != (hud_w, hud_h):
                ov = ov.resize((hud_w, hud_h), Image.Resampling.LANCZOS)
            canvas = base.copy()
            canvas.alpha_composite(ov, dest=(12, 22))
            frames_rgb.append(canvas.convert("RGB"))

        out_gif = OUT_DIR / f"{sid}.gif"
        save_gif(frames_rgb, out_gif, duration_ms=FPS_MS, colors=160)
        size_kb = out_gif.stat().st_size / 1024.0
        print(f"  wrote {out_gif.name} ({size_kb:.1f} KB, {len(frames_rgb)} frames)", file=sys.stderr)
        all_skin_frames.append(frames_rgb)

    # Compose 2x4 synchronized parade overview GIF (scaled slightly to keep <2MB)
    if len(all_skin_frames) == 8:
        cols, rows = 2, 4
        tile_w, tile_h = 420, 90
        pad = 10
        header_h = 38
        grid_w = cols * tile_w + (cols + 1) * pad
        grid_h = header_h + rows * tile_h + (rows + 1) * pad

        n_frames = min(len(f) for f in all_skin_frames)
        # Use every 2nd frame for overview (~24 frames @ 110ms) to stay crisp & lightweight
        grid_frames: list[Image.Image] = []
        for fi in range(0, n_frames, 2):
            sheet = Image.new("RGB", (grid_w, grid_h), BG_HEX)
            draw = ImageDraw.Draw(sheet)
            draw.text((pad + 4, 10), "ContextParade · 8 Built-in Animated Skins", fill=TEXT_MAIN, font=FONT_HEADER)
            sub = "macOS Native Floating Context HUD  ·  0% → 100%"
            sb = draw.textbbox((0, 0), sub, font=FONT_SUB)
            draw.text((grid_w - pad - 4 - (sb[2] - sb[0]), 13), sub, fill=TEXT_SUB, font=FONT_SUB)
            for s_idx in range(8):
                r, c = divmod(s_idx, cols)
                tile = all_skin_frames[s_idx][fi].resize((tile_w, tile_h), Image.Resampling.LANCZOS)
                x = pad + c * (tile_w + pad)
                y = header_h + pad + r * (tile_h + pad)
                sheet.paste(tile, (x, y))
            grid_frames.append(sheet)

        overview_path = OUT_DIR / "all_skins_parade.gif"
        save_gif(grid_frames, overview_path, duration_ms=115, colors=192)
        print(f"  wrote {overview_path.name} ({overview_path.stat().st_size / 1024.0:.1f} KB, {len(grid_frames)} frames)", file=sys.stderr)

    shutil.rmtree(TMP_FRAMES, ignore_errors=True)
    print("All demo GIFs generated successfully!", file=sys.stderr)


if __name__ == "__main__":
    main()
