#!/usr/bin/env python3
"""Compose editorial Arena & Silicio v1.2 store screenshots from raw Flutter captures.

Reads raw captures from store/raw_captures/:
  Phone:  01_studio.png, 02_camera_photo.png, 03_contrast_apca.png,
          04_preview_cvd.png, 05_export_bridge.png, 06_library.png
  Tablet: 07_tablet_dual.png, 08_tablet_inspect.png

Outputs (ALL strictly RGB PNG, zero alpha channel):
  - store/google-play/screenshots/es-419/phone/01.png..06.png       (1080x1920)
  - store/google-play/screenshots/en-US/phone/01.png..06.png        (1080x1920)
  - store/google-play/screenshots/es-419/tablet/01.png..02.png      (1920x1200)
  - store/google-play/screenshots/en-US/tablet/01.png..02.png       (1920x1200)
  - store/apple-app-store/screenshots/es-MX/iphone-6.7/01.png..06.png (1290x2796)
  - store/apple-app-store/screenshots/en-US/iphone-6.7/01.png..06.png (1290x2796)
  - store/apple-app-store/screenshots/es-MX/iphone-6.9/01.png..06.png (1320x2868)
  - store/apple-app-store/screenshots/en-US/iphone-6.9/01.png..06.png (1320x2868)
  - store/apple-app-store/screenshots/es-MX/ipad-13/01.png..02.png    (2048x2732)
  - store/apple-app-store/screenshots/en-US/ipad-13/01.png..02.png    (2048x2732)
"""

from __future__ import annotations

import argparse
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable

from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parents[2]
FONTS_DIR = REPO_ROOT / "mobile" / "assets" / "fonts"

FONT_OUTFIT_BLACK = FONTS_DIR / "Outfit-Black.ttf"
FONT_JAKARTA_REGULAR = FONTS_DIR / "PlusJakartaSans-Regular.ttf"
FONT_JAKARTA_SEMIBOLD = FONTS_DIR / "PlusJakartaSans-SemiBold.ttf"

# Arena & Silicio v1.2 palette
BG = (0x12, 0x11, 0x10)
SURFACE = (0x24, 0x20, 0x1B)
FRAME_MAT = (0x0A, 0x09, 0x08)
HAIRLINE = (0x2E, 0x2A, 0x24)
HAIRLINE_STRONG = (0x46, 0x3F, 0x35)
GRID_SUBTLE = (0x19, 0x17, 0x14)
SMOKE = (0xF4, 0xF1, 0xEA)
MUTED = (0xB5, 0xAE, 0xA3)
DIM = (0x7D, 0x76, 0x6C)
GOLD = (0xD4, 0xA3, 0x59)
COBALT = (0x25, 0x89, 0xBD)


@dataclass(frozen=True)
class SlideSpec:
    out_name: str
    raw_file: str
    badge: dict[str, str]
    headline: dict[str, str]
    subtitle: dict[str, str]


PHONE_SLIDES: tuple[SlideSpec, ...] = (
    SlideSpec(
        out_name="01.png",
        raw_file="01_studio.png",
        badge={"es": "01 · ESTUDIO OKLCH", "en": "01 · OKLCH STUDIO"},
        headline={"es": "9 armonías con\nprecisión perceptual", "en": "9 harmonies with\nperceptual precision"},
        subtitle={
            "es": "Bloqueá swatches, ajustá OKLCH/OKLab y explorá la escala tonal de 9 pasos.",
            "en": "Lock swatches, fine-tune OKLCH/OKLab, and explore 9-step tonal ramps.",
        },
    ),
    SlideSpec(
        out_name="02.png",
        raw_file="02_camera_photo.png",
        badge={"es": "02 · CÁMARA Y FOTOS", "en": "02 · CAMERA & PHOTO"},
        headline={"es": "Capturá el color\ndel mundo real", "en": "Capture color from\nthe real world"},
        subtitle={
            "es": "Cuentagotas en vivo, extracción local y pins arrastrables con lupa al píxel.",
            "en": "Live camera picker, on-device extraction, and draggable loupe pins.",
        },
    ),
    SlideSpec(
        out_name="03.png",
        raw_file="03_contrast_apca.png",
        badge={"es": "03 · ACCESIBILIDAD", "en": "03 · ACCESSIBILITY"},
        headline={"es": "Matriz WCAG 2.1\ny puntaje APCA Lc", "en": "WCAG 2.1 matrix\n& APCA Lc scores"},
        subtitle={
            "es": "Validá legibilidad real entre cada par antes de llevar tu diseño a producción.",
            "en": "Verify real readability across every pair before shipping to production.",
        },
    ),
    SlideSpec(
        out_name="04.png",
        raw_file="04_preview_cvd.png",
        badge={"es": "04 · VISTA Y DALTONISMO", "en": "04 · PREVIEW & CVD"},
        headline={"es": "Simulación editorial\ny matrices Viénot", "en": "Editorial preview\n& Viénot simulation"},
        subtitle={
            "es": "Probá tu sistema en interfaz real y detectá pares ambiguos de daltonismo.",
            "en": "Test live UI roles and catch colliding color-blind pairs automatically.",
        },
    ),
    SlideSpec(
        out_name="05.png",
        raw_file="05_export_bridge.png",
        badge={"es": "05 · EXPORTACIÓN PRO", "en": "05 · PRO EXPORTS"},
        headline={"es": "Tokens, .ASE y\npuente Moodinfinite", "en": "Tokens, .ASE &\nMoodinfinite bridge"},
        subtitle={
            "es": "Exportá PNG, SVG, .ase, CSS, Tailwind v4, W3C JSON, SCSS y Flutter offline.",
            "en": "Export PNG, SVG, .ase, CSS, Tailwind v4, W3C JSON, SCSS & Flutter offline.",
        },
    ),
    SlideSpec(
        out_name="06.png",
        raw_file="06_library.png",
        badge={"es": "06 · BIBLIOTECA LOCAL", "en": "06 · LOCAL LIBRARY"},
        headline={"es": "100% gratis, offline\ny sin seguimiento", "en": "100% free, offline\n& zero tracking"},
        subtitle={
            "es": "Guardá tus paletas, usá presets Arena & Silicio e importá JSON o HEX al instante.",
            "en": "Save palettes, apply Arena & Silicio presets, and import JSON or HEX instantly.",
        },
    ),
)

TABLET_SLIDES: tuple[SlideSpec, ...] = (
    SlideSpec(
        out_name="01.png",
        raw_file="07_tablet_dual.png",
        badge={"es": "01 · DOBLE PANEL", "en": "01 · DUAL-PANE STUDIO"},
        headline={
            "es": "Espacio editorial completo\nen tablets y plegables",
            "en": "Full editorial workspace\nfor tablets & large screens",
        },
        subtitle={
            "es": "Editá la paleta en vivo mientras auditás contraste, vista real y tokens al costado.",
            "en": "Edit live swatches while auditing contrast, previews, and tokens side by side.",
        },
    ),
    SlideSpec(
        out_name="02.png",
        raw_file="08_tablet_inspect.png",
        badge={"es": "02 · AUDITORÍA Y EXPORTACIÓN", "en": "02 · AUDIT & EXPORT"},
        headline={
            "es": "Precisión OKLCH, WCAG+APCA\ny exportación directa offline",
            "en": "OKLCH precision, WCAG+APCA\n& instant offline exports",
        },
        subtitle={
            "es": "Sin cuentas, sin anuncios y con sincronización directa hacia Moodinfinite.",
            "en": "Zero accounts, zero ads, and seamless handoff to Moodinfinite.",
        },
    ),
)


@dataclass(frozen=True)
class TargetSpec:
    rel_dir: str
    width: int
    height: int
    lang: str  # "es" or "en"
    slides: tuple[SlideSpec, ...]
    is_landscape: bool


TARGETS: tuple[TargetSpec, ...] = (
    TargetSpec("google-play/screenshots/es-419/phone", 1080, 1920, "es", PHONE_SLIDES, False),
    TargetSpec("google-play/screenshots/en-US/phone", 1080, 1920, "en", PHONE_SLIDES, False),
    TargetSpec("google-play/screenshots/es-419/tablet", 1920, 1200, "es", TABLET_SLIDES, True),
    TargetSpec("google-play/screenshots/en-US/tablet", 1920, 1200, "en", TABLET_SLIDES, True),
    TargetSpec("apple-app-store/screenshots/es-MX/iphone-6.7", 1290, 2796, "es", PHONE_SLIDES, False),
    TargetSpec("apple-app-store/screenshots/en-US/iphone-6.7", 1290, 2796, "en", PHONE_SLIDES, False),
    TargetSpec("apple-app-store/screenshots/es-MX/iphone-6.9", 1320, 2868, "es", PHONE_SLIDES, False),
    TargetSpec("apple-app-store/screenshots/en-US/iphone-6.9", 1320, 2868, "en", PHONE_SLIDES, False),
    TargetSpec("apple-app-store/screenshots/es-MX/ipad-13", 2048, 2732, "es", TABLET_SLIDES, False),
    TargetSpec("apple-app-store/screenshots/en-US/ipad-13", 2048, 2732, "en", TABLET_SLIDES, False),
)


def draw_tracked_text(
    draw: ImageDraw.ImageDraw,
    xy: tuple[float, float],
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: tuple[int, int, int],
    tracking: float = 0.0,
) -> float:
    x, y = xy
    for i, ch in enumerate(text):
        draw.text((x, y), ch, font=font, fill=fill)
        x += font.getlength(ch) + (tracking if i < len(text) - 1 else 0.0)
    return x - xy[0]


def wrap_text(text: str, font: ImageFont.FreeTypeFont, max_width: float) -> list[str]:
    """Respect explicit newlines and wrap any line that exceeds max_width."""
    out: list[str] = []
    for paragraph in text.split("\n"):
        words = paragraph.split()
        if not words:
            out.append("")
            continue
        cur = words[0]
        for word in words[1:]:
            candidate = f"{cur} {word}"
            if font.getlength(candidate) <= max_width:
                cur = candidate
            else:
                out.append(cur)
                cur = word
        out.append(cur)
    return out


def draw_background_grid(draw: ImageDraw.ImageDraw, w: int, h: int, pad_x: int, pad_y: int) -> None:
    step = max(80, min(w, h) // 10)
    for gx in range(step, w, step):
        draw.line([(gx, 0), (gx, h)], fill=GRID_SUBTLE, width=1)
    for gy in range(step, h, step):
        draw.line([(0, gy), (w, gy)], fill=GRID_SUBTLE, width=1)

    # Outer architectural registration corners
    tl = max(16, min(w, h) // 60)
    tw = max(2, min(w, h) // 520)
    for cx, cy, dx, dy in [
        (pad_x, pad_y, 1, 1),
        (w - pad_x, pad_y, -1, 1),
        (pad_x, h - pad_y, 1, -1),
        (w - pad_x, h - pad_y, -1, -1),
    ]:
        draw.line([(cx, cy), (cx + dx * tl, cy)], fill=HAIRLINE_STRONG, width=tw)
        draw.line([(cx, cy), (cx, cy + dy * tl)], fill=HAIRLINE_STRONG, width=tw)


def draw_footer(draw: ImageDraw.ImageDraw, w: int, h: int, pad_x: int, footer_y: int, font: ImageFont.FreeTypeFont) -> None:
    draw.line([(pad_x, footer_y), (w - pad_x, footer_y)], fill=HAIRLINE, width=max(1, h // 1100))

    label_y = footer_y + max(14, h // 90)
    tracking = max(1.2, w * 0.0016)
    draw_tracked_text(draw, (pad_x, label_y), "BRUSAN · MOODTONE", font, DIM, tracking=tracking)

    # 5 Arena & Silicio 0px swatch pips at bottom right
    pip_w = max(22, w // 42)
    pip_h = max(8, h // 180)
    gap = max(4, w // 220)
    swatches = [BG, SURFACE, GOLD, COBALT, SMOKE]
    total_w = len(swatches) * pip_w + (len(swatches) - 1) * gap
    sx = w - pad_x - total_w
    sy = label_y + max(2, (font.size - pip_h) // 2)
    for idx, rgb in enumerate(swatches):
        x0 = sx + idx * (pip_w + gap)
        outline = HAIRLINE_STRONG if idx == 0 else None
        draw.rectangle([x0, sy, x0 + pip_w, sy + pip_h], fill=rgb, outline=outline, width=1 if outline else 0)


def draw_framed_capture(
    canvas: Image.Image,
    draw: ImageDraw.ImageDraw,
    raw_img: Image.Image,
    box: tuple[int, int, int, int],
) -> None:
    """Scale raw_img proportionally with LANCZOS inside box and wrap in crisp 0px hairline frame."""
    bx0, by0, bx1, by1 = box
    mat_pad = max(6, min(bx1 - bx0, by1 - by0) // 90)
    max_w = max(1, (bx1 - bx0) - 2 * mat_pad)
    max_h = max(1, (by1 - by0) - 2 * mat_pad)

    rw, rh = raw_img.size
    scale = min(max_w / rw, max_h / rh)
    nw = max(1, int(round(rw * scale)))
    nh = max(1, int(round(rh * scale)))

    resized = raw_img.convert("RGB").resize((nw, nh), Image.Resampling.LANCZOS)

    px = bx0 + ((bx1 - bx0) - nw) // 2
    py = by0 + ((by1 - by0) - nh) // 2

    # Crisp 0px frame mat & hairline border (zero bevels or rounded glow blobs)
    fx0, fy0 = px - mat_pad, py - mat_pad
    fx1, fy1 = px + nw + mat_pad, py + nh + mat_pad
    draw.rectangle([fx0, fy0, fx1, fy1], fill=FRAME_MAT, outline=HAIRLINE_STRONG, width=max(1, min(canvas.size) // 600))
    canvas.paste(resized, (px, py))

    # Inner razor hairline right around the viewport image
    draw.rectangle([px - 1, py - 1, px + nw, py + nh], outline=(0x2B, 0x26, 0x20), width=1)

    # Subtle gold L-brackets on outer frame corners
    bl = max(16, min(canvas.size) // 55)
    bw = max(2, min(canvas.size) // 360)
    for cx, cy, dx, dy in [
        (fx0, fy0, 1, 1),
        (fx1, fy0, -1, 1),
        (fx0, fy1, 1, -1),
        (fx1, fy1, -1, -1),
    ]:
        draw.line([(cx, cy), (cx + dx * bl, cy)], fill=GOLD, width=bw)
        draw.line([(cx, cy), (cx, cy + dy * bl)], fill=GOLD, width=bw)


def compose_slide(target: TargetSpec, slide: SlideSpec, raw_img: Image.Image) -> Image.Image:
    w, h = target.width, target.height
    canvas = Image.new("RGB", (w, h), BG)
    draw = ImageDraw.Draw(canvas)

    pad_x = max(56, round(w * (0.048 if target.is_landscape else 0.068)))
    pad_y = max(44, round(h * (0.046 if target.is_landscape else 0.030)))
    draw_background_grid(draw, w, h, pad_x, pad_y)

    # Typography scales proportionally to canvas dimensions
    if target.is_landscape:
        # 1920x1200 tablet landscape: crisp top band with badge+headline on left and subtitle beside OR tight centered header
        f_badge = ImageFont.truetype(str(FONT_JAKARTA_SEMIBOLD), round(h * 0.020))
        f_head = ImageFont.truetype(str(FONT_OUTFIT_BLACK), round(h * 0.056))
        f_sub = ImageFont.truetype(str(FONT_JAKARTA_REGULAR), round(h * 0.024))
        f_foot = ImageFont.truetype(str(FONT_JAKARTA_SEMIBOLD), round(h * 0.016))

        top_y = pad_y + round(h * 0.020)
        sq = max(10, round(f_badge.size * 0.65))
        draw.rectangle([pad_x, top_y + 4, pad_x + sq, top_y + 4 + sq], fill=GOLD)
        draw_tracked_text(
            draw,
            (pad_x + sq + 14, top_y),
            slide.badge[target.lang],
            f_badge,
            GOLD,
            tracking=round(f_badge.size * 0.14),
        )

        # Headline left (~54% width), subtitle right (~40% width) for balanced editorial header
        head_y = top_y + f_badge.size + round(h * 0.018)
        head_max_w = (w - 2 * pad_x) * 0.56
        head_lines = wrap_text(slide.headline[target.lang], f_head, head_max_w)
        line_h = round(f_head.size * 1.08)
        for i, line in enumerate(head_lines):
            draw.text((pad_x, head_y + i * line_h), line, font=f_head, fill=SMOKE)

        sub_x = pad_x + round((w - 2 * pad_x) * 0.60)
        sub_max_w = (w - pad_x) - sub_x
        sub_lines = wrap_text(slide.subtitle[target.lang], f_sub, sub_max_w)
        sub_line_h = round(f_sub.size * 1.38)
        sub_y = head_y + max(0, (len(head_lines) * line_h - len(sub_lines) * sub_line_h) // 2)
        for i, line in enumerate(sub_lines):
            draw.text((sub_x, sub_y + i * sub_line_h), line, font=f_sub, fill=MUTED)

        header_bottom = head_y + len(head_lines) * line_h + round(h * 0.032)
        footer_y = h - pad_y - round(h * 0.050)
        draw_footer(draw, w, h, pad_x, footer_y, f_foot)

        capture_box = (pad_x, header_bottom, w - pad_x, footer_y - round(h * 0.028))
        draw_framed_capture(canvas, draw, raw_img, capture_box)
    else:
        # Portrait layouts (phone 9:16, iPhone 6.7/6.9, iPad 13 3:4)
        is_ipad = (w / h) > 0.62
        badge_sz = round(w * (0.017 if is_ipad else 0.024))
        head_sz = round(w * (0.054 if is_ipad else 0.072))
        sub_sz = round(w * (0.023 if is_ipad else 0.031))
        foot_sz = round(w * (0.013 if is_ipad else 0.019))

        f_badge = ImageFont.truetype(str(FONT_JAKARTA_SEMIBOLD), badge_sz)
        f_head = ImageFont.truetype(str(FONT_OUTFIT_BLACK), head_sz)
        f_sub = ImageFont.truetype(str(FONT_JAKARTA_REGULAR), sub_sz)
        f_foot = ImageFont.truetype(str(FONT_JAKARTA_SEMIBOLD), foot_sz)

        content_w = w - 2 * pad_x
        top_y = pad_y + round(h * (0.022 if is_ipad else 0.028))

        # Gold square + badge label
        sq = max(10, round(badge_sz * 0.62))
        draw.rectangle([pad_x, top_y + round(badge_sz * 0.22), pad_x + sq, top_y + round(badge_sz * 0.22) + sq], fill=GOLD)
        draw_tracked_text(
            draw,
            (pad_x + sq + round(badge_sz * 0.6), top_y),
            slide.badge[target.lang],
            f_badge,
            GOLD,
            tracking=round(badge_sz * 0.14),
        )

        # Headline
        head_y = top_y + badge_sz + round(h * 0.016)
        head_lines = wrap_text(slide.headline[target.lang], f_head, content_w)
        line_h = round(head_sz * 1.07)
        for i, line in enumerate(head_lines):
            draw.text((pad_x, head_y + i * line_h), line, font=f_head, fill=SMOKE)

        # Subtitle
        sub_y = head_y + len(head_lines) * line_h + round(h * 0.015)
        sub_lines = wrap_text(slide.subtitle[target.lang], f_sub, content_w)
        sub_line_h = round(sub_sz * 1.36)
        for i, line in enumerate(sub_lines):
            draw.text((pad_x, sub_y + i * sub_line_h), line, font=f_sub, fill=MUTED)

        # Crisp short accent rule under header
        rule_y = sub_y + len(sub_lines) * sub_line_h + round(h * 0.018)
        draw.line([(pad_x, rule_y), (w - pad_x, rule_y)], fill=HAIRLINE, width=max(1, h // 1500))
        draw.rectangle([pad_x, rule_y - 1, pad_x + round(w * 0.09), rule_y + 2], fill=GOLD)

        footer_y = h - pad_y - round(h * (0.044 if is_ipad else 0.046))
        draw_footer(draw, w, h, pad_x, footer_y, f_foot)

        box_pad_y = round(h * 0.022)
        capture_box = (pad_x, rule_y + box_pad_y, w - pad_x, footer_y - box_pad_y)
        draw_framed_capture(canvas, draw, raw_img, capture_box)

    return canvas.convert("RGB")


def iter_targets(only: list[str] | None) -> Iterable[TargetSpec]:
    if not only:
        yield from TARGETS
        return
    needles = [item.strip().lower() for item in only if item.strip()]
    for target in TARGETS:
        if any(n in target.rel_dir.lower() for n in needles):
            yield target


def main() -> int:
    parser = argparse.ArgumentParser(description="Compose Arena & Silicio store screenshots.")
    parser.add_argument(
        "--raw-dir",
        type=Path,
        default=REPO_ROOT / "store" / "raw_captures",
        help="Directory containing raw Flutter captures.",
    )
    parser.add_argument(
        "--only",
        nargs="*",
        default=None,
        help="Optional substring filters for target directories (e.g. phone ipad).",
    )
    parser.add_argument(
        "--skip-missing",
        action="store_true",
        help="Skip missing raw capture files instead of failing with exit code 1.",
    )
    args = parser.parse_args()

    raw_dir: Path = args.raw_dir
    if not raw_dir.is_dir():
        print(f"ERROR: raw captures directory not found: {raw_dir}", file=sys.stderr)
        return 1

    generated = 0
    missing: list[str] = []

    for target in iter_targets(args.only):
        out_dir = REPO_ROOT / "store" / target.rel_dir
        out_dir.mkdir(parents=True, exist_ok=True)
        for slide in target.slides:
            raw_path = raw_dir / slide.raw_file
            if not raw_path.is_file():
                msg = f"{target.rel_dir}/{slide.out_name} (missing {raw_path.name})"
                if args.skip_missing:
                    print(f"SKIP: {msg}")
                    continue
                missing.append(msg)
                continue

            with Image.open(raw_path) as raw_im:
                composed = compose_slide(target, slide, raw_im)
                out_path = out_dir / slide.out_name
                composed.save(out_path, format="PNG", optimize=True)
                generated += 1
                print(f"Wrote {out_path.relative_to(REPO_ROOT)}: {composed.size[0]}x{composed.size[1]} mode={composed.mode}")

    if missing:
        print(f"ERROR: {len(missing)} screenshot(s) missing raw captures:", file=sys.stderr)
        for item in missing:
            print(f"  - {item}", file=sys.stderr)
        return 1

    print(f"Done. Generated {generated} screenshot(s).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
