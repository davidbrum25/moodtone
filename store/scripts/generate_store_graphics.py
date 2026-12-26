#!/usr/bin/env python3
"""Generate Arena & Silicio v1.2 store icons and Google Play feature graphic.

Outputs (all strictly RGB PNG, zero alpha channel):
  - store/google-play/assets/icon-512x512.png
  - store/google-play/assets/feature-graphic-1024x500.png
  - store/apple-app-store/assets/app-icon-1024x1024.png
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parents[2]
FONTS_DIR = REPO_ROOT / "mobile" / "assets" / "fonts"

FONT_OUTFIT_BLACK = FONTS_DIR / "Outfit-Black.ttf"
FONT_OUTFIT_BOLD = FONTS_DIR / "Outfit-Bold.ttf"
FONT_JAKARTA_REGULAR = FONTS_DIR / "PlusJakartaSans-Regular.ttf"
FONT_JAKARTA_SEMIBOLD = FONTS_DIR / "PlusJakartaSans-SemiBold.ttf"

# Arena & Silicio v1.2 palette
BG = (0x12, 0x11, 0x10)        # #121110 Negro Grafito
SAND = (0x24, 0x20, 0x1B)      # #24201B Gris Arena Oscura
ELEVATED = (0x1E, 0x1B, 0x17)  # #1E1B17 Elevated Surface
HAIRLINE = (0x2E, 0x2A, 0x24)  # #2E2A24 Hairline Border
GRID_SUBTLE = (0x1C, 0x1A, 0x16)
TICK = (0x44, 0x3D, 0x34)
SMOKE = (0xF4, 0xF1, 0xEA)     # #F4F1EA Blanco Humo
STONE = (0xDF, 0xD9, 0xCD)     # Warm muted bone for secondary swatch
MUTED = (0xB0, 0xA8, 0x9C)
DIM = (0x7D, 0x76, 0x6C)
GOLD = (0xD4, 0xA3, 0x59)      # #D4A359 Dorado Silíceo
GOLD_MUTED = (0x62, 0x4E, 0x2E)
COBALT = (0x25, 0x89, 0xBD)    # #2589BD Cobalto Industrial
COBALT_DEEP = (0x1B, 0x56, 0x75)


def blend(fg: tuple[int, int, int], bg: tuple[int, int, int], alpha: float) -> tuple[int, int, int]:
    return tuple(int(round(fg[i] * alpha + bg[i] * (1.0 - alpha))) for i in range(3))


def draw_tracked_text(
    draw: ImageDraw.ImageDraw,
    xy: tuple[float, float],
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: tuple[int, int, int],
    tracking: float = 0.0,
) -> float:
    """Draw text with explicit letter-spacing (tracking) in pixels. Returns total width."""
    x, y = xy
    for i, ch in enumerate(text):
        draw.text((x, y), ch, font=font, fill=fill)
        bbox = draw.textbbox((0, 0), ch, font=font)
        adv = font.getlength(ch)
        x += adv + (tracking if i < len(text) - 1 else 0.0)
    return x - xy[0]


def measure_tracked_text(
    draw: ImageDraw.ImageDraw,
    text: str,
    font: ImageFont.FreeTypeFont,
    tracking: float = 0.0,
) -> float:
    if not text:
        return 0.0
    total = sum(font.getlength(ch) for ch in text)
    return total + tracking * (len(text) - 1)


def draw_isotipo_monolith(
    draw: ImageDraw.ImageDraw,
    box_x: float,
    box_y: float,
    box_size: float,
    scale_px: int = 1,
) -> None:
    """Draw Moodtone's 4-column swatch monolith matching moodtone_isotipo.svg (viewBox 40x40)."""
    unit = box_size / 40.0

    def rect(vx: float, vy: float, vw: float, vh: float, fill: tuple[int, int, int], outline=None, ow: int = 0) -> None:
        x0 = round(box_x + vx * unit)
        y0 = round(box_y + vy * unit)
        x1 = round(box_x + (vx + vw) * unit)
        y1 = round(box_y + (vy + vh) * unit)
        if outline is not None and ow > 0:
            draw.rectangle([x0, y0, x1, y1], fill=fill, outline=outline, width=ow)
        else:
            draw.rectangle([x0, y0, x1, y1], fill=fill)

    # Col 1: Blanco Humo structural anchor (x=3, y=4, w=7, h=32)
    rect(3, 4, 7, 32, SMOKE)

    # Col 2: Dorado Silíceo + muted gold notch (x=12.5)
    rect(12.5, 4, 7, 24, GOLD)
    rect(12.5, 30.5, 7, 5.5, blend(GOLD, BG, 0.42))

    # Col 3: Cobalto Industrial + warm chalk base (x=22)
    rect(22, 4, 7, 17, COBALT)
    rect(22, 23.5, 7, 12.5, STONE)

    # Col 4: Gris Arena Oscura rail + calibration notch (x=31.5)
    rect(31.5, 4, 5.5, 32, SAND, outline=(0x3C, 0x36, 0x2E), ow=max(1, scale_px))
    rect(31.5, 13, 5.5, 14, GOLD)


def render_app_icon(size: int, out_path: Path) -> None:
    """Render square RGB app icon with full-bleed #121110 canvas and safe-zone monolith."""
    ss = 2  # supersample 2x for crisp hairline rendering
    w = h = size * ss
    img = Image.new("RGB", (w, h), BG)
    draw = ImageDraw.Draw(img)

    # Subtle architectural blueprint grid (full-bleed so OS masks never clip an outer border)
    step = w // 8
    for i in range(1, 8):
        pos = i * step
        draw.line([(pos, 0), (pos, h)], fill=GRID_SUBTLE, width=ss)
        draw.line([(0, pos), (w, pos)], fill=GRID_SUBTLE, width=ss)

    # Subtle centered calibration frame behind safe zone (dashed/hairline feel)
    pad = round(w * 0.145)
    draw.rectangle([pad, pad, w - pad, h - pad], outline=(0x21, 0x1E, 0x1A), width=ss)

    # Corner registration ticks at safe zone corners
    tick_len = round(w * 0.032)
    tick_w = max(2, round(ss * 1.5))
    corners = [
        (pad, pad, 1, 1),
        (w - pad, pad, -1, 1),
        (pad, h - pad, 1, -1),
        (w - pad, h - pad, -1, -1),
    ]
    for cx, cy, dx, dy in corners:
        draw.line([(cx, cy), (cx + dx * tick_len, cy)], fill=(0x4A, 0x42, 0x37), width=tick_w)
        draw.line([(cx, cy), (cx, cy + dy * tick_len)], fill=(0x4A, 0x42, 0x37), width=tick_w)

    # Monolith sized generously inside the 64% safe zone
    mono_size = w * 0.62
    mono_x = (w - mono_size) / 2.0
    mono_y = (h - mono_size) / 2.0
    draw_isotipo_monolith(draw, mono_x, mono_y, mono_size, scale_px=ss)

    # Single understated gold calibration pip above monolith right edge? Keep pure to isotipo SVG!
    final = img.resize((size, size), Image.Resampling.LANCZOS).convert("RGB")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    final.save(out_path, format="PNG", optimize=True)


def render_feature_graphic(out_path: Path) -> None:
    """Render 1024x500 RGB Google Play Feature Graphic in Arena & Silicio v1.2 editorial style."""
    width, height = 1024, 500
    ss = 2
    w, h = width * ss, height * ss
    img = Image.new("RGB", (w, h), BG)
    draw = ImageDraw.Draw(img)

    # Subtle architectural blueprint grid
    grid_step = 64 * ss
    for gx in range(grid_step, w, grid_step):
        draw.line([(gx, 0), (gx, h)], fill=(0x19, 0x17, 0x14), width=ss)
    for gy in range(grid_step, h, grid_step):
        draw.line([(0, gy), (w, gy)], fill=(0x19, 0x17, 0x14), width=ss)

    # Outer editorial margin frame + registration ticks
    mx, my = 32 * ss, 28 * ss
    draw.rectangle([mx, my, w - mx, h - my], outline=(0x24, 0x20, 0x1B), width=ss)
    tl = 12 * ss
    for cx, cy, dx, dy in [
        (mx, my, 1, 1),
        (w - mx, my, -1, 1),
        (mx, h - my, 1, -1),
        (w - mx, h - my, -1, -1),
    ]:
        draw.line([(cx, cy), (cx + dx * tl, cy)], fill=TICK, width=2 * ss)
        draw.line([(cx, cy), (cx, cy + dy * tl)], fill=TICK, width=2 * ss)

    # Vertical divider separating editorial lockup and swatch monolith
    div_x = 582 * ss
    draw.line([(div_x, my), (div_x, h - my)], fill=(0x26, 0x22, 0x1D), width=ss)

    # Fonts (scaled for supersampling)
    f_eyebrow = ImageFont.truetype(str(FONT_JAKARTA_SEMIBOLD), 13 * ss)
    f_title = ImageFont.truetype(str(FONT_OUTFIT_BLACK), 92 * ss)
    f_tagline = ImageFont.truetype(str(FONT_JAKARTA_REGULAR), 23 * ss)
    f_specs = ImageFont.truetype(str(FONT_JAKARTA_SEMIBOLD), 11 * ss)
    f_footer = ImageFont.truetype(str(FONT_JAKARTA_SEMIBOLD), 10 * ss)
    f_swatch_idx = ImageFont.truetype(str(FONT_JAKARTA_SEMIBOLD), 10 * ss)
    f_swatch_hex = ImageFont.truetype(str(FONT_OUTFIT_BOLD), 11 * ss)
    f_swatch_oklch = ImageFont.truetype(str(FONT_JAKARTA_REGULAR), 9 * ss)

    # Left column origin
    lx = 62 * ss

    # Small square isotipo emblem inline in top bar above eyebrow? Keep clean editorial top bar.
    eyebrow_y = 92 * ss
    dot_size = 9 * ss
    draw.rectangle([lx, eyebrow_y + 3 * ss, lx + dot_size, eyebrow_y + 3 * ss + dot_size], fill=GOLD)
    draw_tracked_text(
        draw,
        (lx + 18 * ss, eyebrow_y),
        "BRUSAN · SISTEMA DE COLOR",
        f_eyebrow,
        GOLD,
        tracking=2.4 * ss,
    )

    # Hero wordmark: Moodtone
    title_y = 128 * ss
    draw_tracked_text(
        draw,
        (lx - 2 * ss, title_y),
        "Moodtone",
        f_title,
        SMOKE,
        tracking=-2.0 * ss,
    )

    # Tagline
    tagline_y = 246 * ss
    draw.text((lx, tagline_y), "Estudio de paletas para diseñadores", font=f_tagline, fill=MUTED)

    # Crisp 0px architectural accent bar + rule
    rule_y = 304 * ss
    draw.line([(lx, rule_y), (div_x - 36 * ss, rule_y)], fill=HAIRLINE, width=ss)
    draw.rectangle([lx, rule_y - 1 * ss, lx + 56 * ss, rule_y + 2 * ss], fill=GOLD)

    # Specs row with gold dot separators
    specs = ["9 ARMONÍAS", "OKLCH", "WCAG+APCA", "CÁMARA", ".ASE"]
    sx = lx
    sy = 330 * ss
    for i, item in enumerate(specs):
        sx += draw_tracked_text(draw, (sx, sy), item, f_specs, (0xC9, 0xC2, 0xB7), tracking=1.3 * ss)
        if i < len(specs) - 1:
            sep_gap = 10 * ss
            sx += sep_gap
            draw.rectangle([sx, sy + 5 * ss, sx + 3 * ss, sy + 8 * ss], fill=GOLD)
            sx += 3 * ss + sep_gap

    # Tiny isotipo + brand signature bottom-left
    draw_isotipo_monolith(draw, lx, 396 * ss, 36 * ss, scale_px=ss)
    draw_tracked_text(
        draw,
        (lx + 48 * ss, 408 * ss),
        "BRUSAN.AR/MOODTONE  ·  100% GRATIS & OFFLINE",
        f_footer,
        DIM,
        tracking=1.2 * ss,
    )

    # Right column: Editorial 5-swatch monolith (exact OKLCH values computed from js/color-engine.js)
    panel_x0 = div_x + 28 * ss
    panel_x1 = w - mx - 28 * ss
    panel_top_label_y = 58 * ss

    draw_tracked_text(
        draw,
        (panel_x0, panel_top_label_y),
        "ARENA & SILICIO",
        f_footer,
        MUTED,
        tracking=1.6 * ss,
    )
    right_lbl = "OKLCH · v1.0"
    rl_w = measure_tracked_text(draw, right_lbl, f_footer, tracking=1.2 * ss)
    draw_tracked_text(
        draw,
        (panel_x1 - rl_w, panel_top_label_y),
        right_lbl,
        f_footer,
        DIM,
        tracking=1.2 * ss,
    )

    swatches = [
        ("01", "#121110", (0x12, 0x11, 0x10), "L 18%", "C .003", "H 68°", SMOKE, (0x9C, 0x95, 0x8A)),
        ("02", "#24201B", (0x24, 0x20, 0x1B), "L 25%", "C .011", "H 73°", SMOKE, (0xB0, 0xA8, 0x9C)),
        ("03", "#D4A359", (0xD4, 0xA3, 0x59), "L 75%", "C .109", "H 76°", BG, (0x3D, 0x2F, 0x18)),
        ("04", "#2589BD", (0x25, 0x89, 0xBD), "L 60%", "C .118", "H 237°", SMOKE, (0xDC, 0xEE, 0xF7)),
        ("05", "#F4F1EA", (0xF4, 0xF1, 0xEA), "L 96%", "C .010", "H 87°", BG, (0x57, 0x51, 0x48)),
    ]

    mon_y0 = 86 * ss
    mon_y1 = 440 * ss
    total_w = panel_x1 - panel_x0
    col_w = total_w / len(swatches)

    for idx, (num, hx, rgb, l_txt, c_txt, h_txt, ink_hi, ink_lo) in enumerate(swatches):
        x0 = round(panel_x0 + idx * col_w)
        x1 = round(panel_x0 + (idx + 1) * col_w)
        draw.rectangle([x0, mon_y0, x1, mon_y1], fill=rgb)

        # Hairline divider between slabs
        if idx > 0:
            draw.line([(x0, mon_y0), (x0, mon_y1)], fill=(0x2E, 0x2A, 0x24), width=ss)

        # Top index marker
        pad_x = 8 * ss
        draw_tracked_text(draw, (x0 + pad_x, mon_y0 + 12 * ss), num, f_swatch_idx, ink_lo, tracking=0.8 * ss)

        # Bottom crisp HEX + OKLCH stacked metadata
        hex_w = draw.textlength(hx, font=f_swatch_hex)
        draw.text((x0 + (x1 - x0 - hex_w) / 2, mon_y1 - 80 * ss), hx, font=f_swatch_hex, fill=ink_hi)

        # Tiny separator rule inside slab
        rule_in_y = mon_y1 - 60 * ss
        draw.line([(x0 + pad_x, rule_in_y), (x1 - pad_x, rule_in_y)], fill=blend(ink_lo, rgb, 0.45), width=ss)

        for row_i, meta in enumerate((l_txt, c_txt, h_txt)):
            mw = draw.textlength(meta, font=f_swatch_oklch)
            draw.text((x0 + (x1 - x0 - mw) / 2, mon_y1 - (52 - row_i * 14) * ss), meta, font=f_swatch_oklch, fill=ink_lo)

    # Outer 1px hairline border around the entire 5-swatch monolith
    draw.rectangle([panel_x0, mon_y0, panel_x1, mon_y1], outline=(0x3A, 0x34, 0x2C), width=ss)

    final = img.resize((width, height), Image.Resampling.LANCZOS).convert("RGB")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    final.save(out_path, format="PNG", optimize=True)


def main() -> None:
    play_icon = REPO_ROOT / "store" / "google-play" / "assets" / "icon-512x512.png"
    play_feature = REPO_ROOT / "store" / "google-play" / "assets" / "feature-graphic-1024x500.png"
    apple_icon = REPO_ROOT / "store" / "apple-app-store" / "assets" / "app-icon-1024x1024.png"

    render_app_icon(512, play_icon)
    render_feature_graphic(play_feature)
    render_app_icon(1024, apple_icon)

    for path in (play_icon, play_feature, apple_icon):
        with Image.open(path) as im:
            print(f"Generated {path.relative_to(REPO_ROOT)}: {im.size[0]}x{im.size[1]} mode={im.mode}")


if __name__ == "__main__":
    main()
