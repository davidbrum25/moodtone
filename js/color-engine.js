// Canonical Moodtone Color Engine
// Direct port of Moodinfinite's color-utils.js & moodtone-node.js math
// extended with OKLCH/OKLab conversions, CVD simulation, smart extraction, and multi-format exporters.

export const MODES = Object.freeze([
  Object.freeze({ value: 'shades', labelKey: 'modeShades', label: 'Color Shades' }),
  Object.freeze({ value: 'tones', labelKey: 'modeTones', label: 'Color Tones' }),
  Object.freeze({ value: 'harmonies', labelKey: 'modeHarmonies', label: 'Analogous' }),
  Object.freeze({ value: 'complementary', labelKey: 'modeComplementary', label: 'Complementary' }),
  Object.freeze({ value: 'split-complementary', labelKey: 'modeSplitComplementary', label: 'Split-Comp' }),
  Object.freeze({ value: 'triadic', labelKey: 'modeTriadic', label: 'Triadic' }),
  Object.freeze({ value: 'tetradic', labelKey: 'modeTetradic', label: 'Tetradic' }),
  Object.freeze({ value: 'monochromatic', labelKey: 'modeMonochromatic', label: 'Monochromatic' }),
  Object.freeze({ value: 'tints', labelKey: 'modeTints', label: 'Tints & Shades' }),
]);

export const VALID_MODES = new Set(MODES.map((m) => m.value));

export const READABLE_CONTRAST = 4.6;

export function parseHexColor(hex) {
  if (typeof hex !== 'string' || !hex) return null;
  let h = hex.trim().replace('#', '');
  if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
  if (!/^[0-9a-fA-F]{6}$/.test(h)) return null;
  return [
    parseInt(h.slice(0, 2), 16),
    parseInt(h.slice(2, 4), 16),
    parseInt(h.slice(4, 6), 16),
  ];
}

export function normalizeHex(hex, fallback = '#D4A359') {
  const rgb = parseHexColor(hex);
  if (!rgb) return fallback.toUpperCase();
  return hexFromRgb(rgb).toUpperCase();
}

export function hexFromRgb(rgb) {
  return (
    '#' +
    rgb
      .map((n) => Math.max(0, Math.min(255, Math.round(n))).toString(16).padStart(2, '0'))
      .join('')
  );
}

export function wcagLinear(channel) {
  const c = channel / 255;
  return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
}

export function linearToSrgb(linear) {
  const c = Math.max(0, Math.min(1, linear));
  return c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055;
}

export function wcagLuminance(hex) {
  const rgb = parseHexColor(hex);
  if (!rgb) return 0;
  return wcagLinear(rgb[0]) * 0.2126 + wcagLinear(rgb[1]) * 0.7152 + wcagLinear(rgb[2]) * 0.0722;
}

export function wcagContrast(a, b) {
  const hi = Math.max(wcagLuminance(a), wcagLuminance(b));
  const lo = Math.min(wcagLuminance(a), wcagLuminance(b));
  return (hi + 0.05) / (lo + 0.05);
}

export function wcagTier(ratio) {
  const r = Number(ratio) || 0;
  if (r >= 7) return { tier: 'AAA', passNormal: true, passLarge: true };
  if (r >= 4.5) return { tier: 'AA', passNormal: true, passLarge: true };
  if (r >= 3) return { tier: 'AA Large', passNormal: false, passLarge: true };
  return { tier: 'Fail', passNormal: false, passLarge: false };
}

export function mixHex(a, b, t) {
  const A = parseHexColor(a);
  const B = parseHexColor(b);
  if (!A || !B) return a;
  return hexFromRgb(A.map((v, i) => v * (1 - t) + B[i] * t));
}

export function getContrastTextColor(hex) {
  if (typeof hex !== 'string' || !hex) return '#000000';
  let clean = hex.replace('#', '').trim();
  if (clean.length === 3) {
    clean = clean.split('').map((c) => c + c).join('');
  }
  if (!/^[0-9a-fA-F]{6}$/.test(clean)) return '#000000';
  const r = parseInt(clean.substring(0, 2), 16) / 255;
  const g = parseInt(clean.substring(2, 4), 16) / 255;
  const b = parseInt(clean.substring(4, 6), 16) / 255;
  const toLinear = (c) => (c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
  const L = 0.2126 * toLinear(r) + 0.7152 * toLinear(g) + 0.0722 * toLinear(b);
  const contrastWhite = 1.05 / (L + 0.05);
  const contrastBlack = (L + 0.05) / 0.05;
  return contrastBlack >= contrastWhite ? '#000000' : '#ffffff';
}

export function contrastInk(hex) {
  const lum = wcagLuminance(hex);
  const darkLum = wcagLuminance('#121110');
  const lightLum = wcagLuminance('#F4F1EA');
  const ratio = (a, b) => (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
  return ratio(lum, darkLum) >= ratio(lum, lightLum) ? '#121110' : '#F4F1EA';
}

export function readableFillPair(accent) {
  const source = parseHexColor(accent) ? accent : '#D4A359';
  const dark = '#121110';
  const light = '#F4F1EA';
  const darkRatio = wcagContrast(dark, source);
  const lightRatio = wcagContrast(light, source);
  const preferDark = darkRatio >= lightRatio;
  const ink = preferDark ? dark : light;
  if ((preferDark ? darkRatio : lightRatio) >= READABLE_CONTRAST) return { bg: source, fg: ink };
  const toward = preferDark ? '#ffffff' : '#000000';
  let lo = 0;
  let hi = 1;
  let bg = source;
  for (let i = 0; i < 20; i++) {
    const mid = (lo + hi) / 2;
    const next = mixHex(source, toward, mid);
    if (wcagContrast(ink, next) >= READABLE_CONTRAST) {
      bg = next;
      hi = mid;
    } else {
      lo = mid;
    }
  }
  let guard = 0;
  while (wcagContrast(ink, bg) < 4.55 && guard < 8) {
    hi = Math.min(1, hi + 0.02);
    bg = mixHex(source, toward, hi);
    guard += 1;
  }
  return { bg, fg: ink };
}

export function hexToHsl(hex) {
  if (typeof hex !== 'string') return { h: 0, s: 0, l: 0 };
  const result = /^#?([a-f\d]{2})([a-f\d]{2})([a-f\d]{2})$/i.exec(hex.trim());
  if (!result) return { h: 0, s: 0, l: 0 };
  const r = parseInt(result[1], 16) / 255;
  const g = parseInt(result[2], 16) / 255;
  const b = parseInt(result[3], 16) / 255;
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  let h;
  let s;
  const l = (max + min) / 2;
  if (max === min) {
    h = 0;
    s = 0;
  } else {
    const d = max - min;
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    switch (max) {
      case r:
        h = (g - b) / d + (g < b ? 6 : 0);
        break;
      case g:
        h = (b - r) / d + 2;
        break;
      default:
        h = (r - g) / d + 4;
        break;
    }
    h /= 6;
  }
  return { h: Math.round(h * 360), s: Math.round(s * 100), l: Math.round(l * 100) };
}

export function hslToHex(h, s, l) {
  l /= 100;
  const a = (s * Math.min(l, 1 - l)) / 100;
  const f = (n) => {
    const k = (n + h / 30) % 12;
    const color = l - a * Math.max(Math.min(k - 3, 9 - k, 1), -1);
    return Math.round(255 * color).toString(16).padStart(2, '0');
  };
  return `#${f(0)}${f(8)}${f(4)}`;
}

export function hexToRgb(hex) {
  if (typeof hex !== 'string') return '';
  const rgb = parseHexColor(hex);
  return rgb ? `${rgb[0]}, ${rgb[1]}, ${rgb[2]}` : '';
}

export function hexToCmyk(hex) {
  if (typeof hex !== 'string') return '';
  const rgb = parseHexColor(hex);
  if (!rgb) return '';
  const r = rgb[0] / 255;
  const g = rgb[1] / 255;
  const b = rgb[2] / 255;
  const k = 1 - Math.max(r, g, b);
  if (k === 1) return '0, 0, 0, 100';
  const c = Math.round(((1 - r - k) / (1 - k)) * 100);
  const m = Math.round(((1 - g - k) / (1 - k)) * 100);
  const y = Math.round(((1 - b - k) / (1 - k)) * 100);
  return `${c}, ${m}, ${y}, ${Math.round(k * 100)}`;
}

// OKLab / OKLCH (Björn Ottosson exact matrices)
export function linearRgbToOklab(r, g, b) {
  const l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b;
  const m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b;
  const s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b;

  const l_ = Math.cbrt(l);
  const m_ = Math.cbrt(m);
  const s_ = Math.cbrt(s);

  return {
    L: 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
    a: 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
    b: 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_,
  };
}

export function oklabToLinearRgb(L, a, b) {
  const l_ = L + 0.3963377774 * a + 0.2158037573 * b;
  const m_ = L - 0.1055613458 * a - 0.0638541728 * b;
  const s_ = L - 0.0894841775 * a - 1.2914855480 * b;

  const l = l_ * l_ * l_;
  const m = m_ * m_ * m_;
  const s = s_ * s_ * s_;

  return [
    +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
  ];
}

export function hexToOklab(hex) {
  const rgb = parseHexColor(hex);
  if (!rgb) return { L: 0, a: 0, b: 0 };
  return linearRgbToOklab(wcagLinear(rgb[0]), wcagLinear(rgb[1]), wcagLinear(rgb[2]));
}

export function oklabToHex(L, a, b) {
  const [r, g, bl] = oklabToLinearRgb(L, a, b);
  return hexFromRgb([
    linearToSrgb(r) * 255,
    linearToSrgb(g) * 255,
    linearToSrgb(bl) * 255,
  ]).toUpperCase();
}

export function hexToOklch(hex) {
  const { L, a, b } = hexToOklab(hex);
  const c = Math.hypot(a, b);
  let h = (Math.atan2(b, a) * 180) / Math.PI;
  if (h < 0) h += 360;
  if (c < 0.0005) h = 0;
  return {
    l: Number(Math.max(0, Math.min(1, L)).toFixed(3)),
    c: Number(c.toFixed(3)),
    h: Math.round(h) % 360,
  };
}

export function oklchToHex(l, c, h) {
  const clampedL = Math.max(0, Math.min(1, Number(l) || 0));
  let chroma = Math.max(0, Math.min(0.4, Number(c) || 0));
  const rad = ((Number(h) || 0) * Math.PI) / 180;
  const inGamut = (rgb) => rgb.every((v) => v >= -0.0005 && v <= 1.0005);

  let rgb = oklabToLinearRgb(clampedL, chroma * Math.cos(rad), chroma * Math.sin(rad));
  if (!inGamut(rgb)) {
    // Binary search chroma reduction to preserve hue & lightness cleanly in sRGB gamut
    let lo = 0;
    let hi = chroma;
    for (let i = 0; i < 16; i++) {
      const mid = (lo + hi) / 2;
      const test = oklabToLinearRgb(clampedL, mid * Math.cos(rad), mid * Math.sin(rad));
      if (inGamut(test)) {
        lo = mid;
        rgb = test;
      } else {
        hi = mid;
      }
    }
    rgb = oklabToLinearRgb(clampedL, lo * Math.cos(rad), lo * Math.sin(rad));
  }
  return hexFromRgb([
    linearToSrgb(rgb[0]) * 255,
    linearToSrgb(rgb[1]) * 255,
    linearToSrgb(rgb[2]) * 255,
  ]).toUpperCase();
}

export function formatOklch(hex) {
  const { l, c, h } = hexToOklch(hex);
  return `${Math.round(l * 100)}% ${c.toFixed(3)} ${h}°`;
}

export function interpolateOklabHex(hexA, hexB, t = 0.5) {
  const A = hexToOklab(hexA);
  const B = hexToOklab(hexB);
  return oklabToHex(
    A.L + (B.L - A.L) * t,
    A.a + (B.a - A.a) * t,
    A.b + (B.b - A.b) * t,
  );
}

export function oklabDistance(hexA, hexB) {
  const A = hexToOklab(hexA);
  const B = hexToOklab(hexB);
  return Math.hypot(A.L - B.L, A.a - B.a, A.b - B.b);
}

export function generateTonalRamp(hex, steps = 9) {
  const { c, h } = hexToOklch(hex);
  const out = [];
  const count = Math.max(3, Math.min(13, Math.round(steps)));
  const minL = 0.16;
  const maxL = 0.94;
  for (let i = 0; i < count; i++) {
    const t = count === 1 ? 0.5 : i / (count - 1);
    const L = minL + (maxL - minL) * t;
    // Slightly ease chroma near black/white extremes so ramps stay refined
    const bell = Math.sin(Math.PI * (0.12 + t * 0.76));
    out.push(oklchToHex(L, Math.max(0, c * bell), h));
  }
  return out;
}

// Color Vision Deficiency simulation (Viénot 1999 linear sRGB projection matrices)
const CVD_MATRICES = Object.freeze({
  protanopia: [
    0.152286, 1.052583, -0.204868,
    0.114503, 0.786281, 0.099216,
    -0.003882, -0.048116, 1.051998,
  ],
  deuteranopia: [
    0.367322, 0.860646, -0.227968,
    0.280085, 0.672501, 0.047413,
    -0.011820, 0.042940, 0.968881,
  ],
  tritanopia: [
    1.255528, -0.076749, -0.178779,
    -0.078411, 0.930809, 0.147602,
    0.004733, 0.691367, 0.303900,
  ],
});

export function simulateCvd(hex, type = 'normal') {
  const norm = normalizeHex(hex);
  if (!type || type === 'normal') return norm;
  const rgb = parseHexColor(norm);
  if (!rgb) return norm;
  const r = wcagLinear(rgb[0]);
  const g = wcagLinear(rgb[1]);
  const b = wcagLinear(rgb[2]);

  if (type === 'achromatopsia') {
    const lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    const v = linearToSrgb(lum) * 255;
    return hexFromRgb([v, v, v]).toUpperCase();
  }

  const m = CVD_MATRICES[type];
  if (!m) return norm;
  const nr = m[0] * r + m[1] * g + m[2] * b;
  const ng = m[3] * r + m[4] * g + m[5] * b;
  const nb = m[6] * r + m[7] * g + m[8] * b;
  return hexFromRgb([
    linearToSrgb(nr) * 255,
    linearToSrgb(ng) * 255,
    linearToSrgb(nb) * 255,
  ]).toUpperCase();
}

export function findCvdCollisions(colors, type = 'normal', threshold = 0.06) {
  if (!type || type === 'normal' || !Array.isArray(colors)) return [];
  const sim = colors.map((c) => simulateCvd(c, type));
  const pairs = [];
  for (let i = 0; i < sim.length; i++) {
    for (let j = i + 1; j < sim.length; j++) {
      const dist = oklabDistance(sim[i], sim[j]);
      if (dist < threshold) {
        pairs.push({ a: i, b: j, distance: Number(dist.toFixed(3)) });
      }
    }
  }
  return pairs;
}

// Exact Moodinfinite palette generator (preserved bit-for-bit)
export function generatePalette(baseHex, mode, lockedColors) {
  if (typeof baseHex !== 'string' || !baseHex.trim()) {
    baseHex = '#D4A359';
  } else {
    let cleanBase = baseHex.trim().replace(/^#/, '');
    if (cleanBase.length === 3) {
      cleanBase = cleanBase[0] + cleanBase[0] + cleanBase[1] + cleanBase[1] + cleanBase[2] + cleanBase[2];
    }
    baseHex = /^[0-9a-fA-F]{6}$/.test(cleanBase) ? ('#' + cleanBase) : '#D4A359';
  }
  const hsl = hexToHsl(baseHex);
  let colors = [];

  if (mode === 'shades') {
    const l = hsl.l;
    if (l === 0) {
      colors = [baseHex, hslToHex(hsl.h, hsl.s, 12), hslToHex(hsl.h, hsl.s, 25), hslToHex(hsl.h, hsl.s, 50), hslToHex(hsl.h, hsl.s, 75)];
    } else if (l === 100) {
      colors = [hslToHex(hsl.h, hsl.s, 25), hslToHex(hsl.h, hsl.s, 50), hslToHex(hsl.h, hsl.s, 75), hslToHex(hsl.h, hsl.s, 88), baseHex];
    } else {
      let l0, l1, l3, l4;
      if (l >= 45) {
        l1 = l - 20;
        l0 = l - 40;
      } else {
        l1 = Math.max(5, Math.round(l * 0.6));
        l0 = Math.max(0, Math.round(l * 0.25));
        if (l1 >= l) l1 = Math.max(3, l - 1);
        if (l0 >= l1) l0 = Math.max(0, l1 - 3);
      }
      if (l <= 55) {
        l3 = l + 20;
        l4 = l + 40;
      } else {
        l3 = Math.min(95, Math.round(l + (100 - l) * 0.4));
        l4 = Math.min(100, Math.round(l + (100 - l) * 0.75));
        if (l3 <= l) l3 = Math.min(97, l + 1);
        if (l4 <= l3) l4 = Math.min(100, l3 + 3);
      }
      colors = [
        hslToHex(hsl.h, hsl.s, l0),
        hslToHex(hsl.h, hsl.s, l1),
        baseHex,
        hslToHex(hsl.h, hsl.s, l3),
        hslToHex(hsl.h, hsl.s, l4),
      ];
    }
  } else if (mode === 'tones') {
    const s = hsl.s;
    if (s === 0) {
      colors = [baseHex, hslToHex(hsl.h, 15, hsl.l), hslToHex(hsl.h, 30, hsl.l), hslToHex(hsl.h, 55, hsl.l), hslToHex(hsl.h, 80, hsl.l)];
    } else if (s === 100) {
      colors = [hslToHex(hsl.h, 25, hsl.l), hslToHex(hsl.h, 50, hsl.l), hslToHex(hsl.h, 75, hsl.l), hslToHex(hsl.h, 88, hsl.l), baseHex];
    } else {
      let s0, s1, s3, s4;
      if (s >= 45) {
        s1 = s - 20;
        s0 = s - 40;
      } else {
        s1 = Math.max(5, Math.round(s * 0.6));
        s0 = Math.max(0, Math.round(s * 0.25));
        if (s1 >= s) s1 = Math.max(3, s - 1);
        if (s0 >= s1) s0 = Math.max(0, s1 - 3);
      }
      if (s <= 55) {
        s3 = s + 20;
        s4 = s + 40;
      } else {
        s3 = Math.min(95, Math.round(s + (100 - s) * 0.4));
        s4 = Math.min(100, Math.round(s + (100 - s) * 0.75));
        if (s3 <= s) s3 = Math.min(97, s + 1);
        if (s4 <= s3) s4 = Math.min(100, s3 + 3);
      }
      colors = [
        hslToHex(hsl.h, s0, hsl.l),
        hslToHex(hsl.h, s1, hsl.l),
        baseHex,
        hslToHex(hsl.h, s3, hsl.l),
        hslToHex(hsl.h, s4, hsl.l),
      ];
    }
  } else if (mode === 'harmonies') {
    colors = [
      hslToHex((hsl.h - 30 + 360) % 360, hsl.s, hsl.l),
      hslToHex((hsl.h - 15 + 360) % 360, hsl.s, hsl.l),
      baseHex,
      hslToHex((hsl.h + 15) % 360, hsl.s, hsl.l),
      hslToHex((hsl.h + 30) % 360, hsl.s, hsl.l),
    ];
  } else if (mode === 'complementary') {
    const comp = (hsl.h + 180) % 360;
    colors = [
      baseHex,
      hslToHex((hsl.h + 30) % 360, hsl.s, hsl.l),
      hslToHex((hsl.h + 90) % 360, hsl.s, hsl.l),
      hslToHex((hsl.h + 150) % 360, hsl.s, hsl.l),
      hslToHex(comp, hsl.s, hsl.l),
    ];
  } else if (mode === 'split-complementary') {
    const splitA = (hsl.h + 150) % 360;
    const splitB = (hsl.h + 210) % 360;
    colors = [
      hslToHex(splitA, hsl.s, Math.max(5, hsl.l - 15)),
      hslToHex(splitA, hsl.s, hsl.l),
      baseHex,
      hslToHex(splitB, hsl.s, hsl.l),
      hslToHex(splitB, hsl.s, Math.min(95, hsl.l + 15)),
    ];
  } else if (mode === 'triadic') {
    const t1 = (hsl.h + 120) % 360;
    const t2 = (hsl.h + 240) % 360;
    colors = [
      hslToHex(t2, hsl.s, hsl.l),
      hslToHex(t2, hsl.s, Math.min(95, hsl.l + 15)),
      baseHex,
      hslToHex(t1, hsl.s, Math.min(95, hsl.l + 15)),
      hslToHex(t1, hsl.s, hsl.l),
    ];
  } else if (mode === 'tetradic') {
    colors = [
      baseHex,
      hslToHex((hsl.h + 90) % 360, hsl.s, hsl.l),
      hslToHex((hsl.h + 180) % 360, hsl.s, hsl.l),
      hslToHex((hsl.h + 270) % 360, hsl.s, hsl.l),
      hslToHex((hsl.h + 45) % 360, hsl.s, Math.min(95, hsl.l + 10)),
    ];
  } else if (mode === 'monochromatic') {
    const l = hsl.l;
    const step = (offset, sDelta = 0) =>
      hslToHex(
        hsl.h,
        Math.max(8, Math.min(100, hsl.s + sDelta)),
        Math.max(8, Math.min(94, l + offset)),
      );
    colors = [
      step(-28, 6),
      step(-14, 3),
      baseHex,
      step(14, -4),
      step(28, -8),
    ];
  } else if (mode === 'tints') {
    colors = [
      mixHex(baseHex, '#121110', 0.45),
      mixHex(baseHex, '#121110', 0.2),
      baseHex,
      mixHex(baseHex, '#ffffff', 0.35),
      mixHex(baseHex, '#ffffff', 0.68),
    ];
  } else {
    return generatePalette(baseHex, 'shades', lockedColors);
  }

  for (let i = 0; i < colors.length - 1; i++) {
    if (colors[i].toLowerCase() === colors[i + 1].toLowerCase()) {
      const targetIdx = colors[i].toLowerCase() === baseHex.toLowerCase() ? i + 1 : i;
      const parsed = hexToHsl(colors[targetIdx]);
      const nudgedL = parsed.l > 50 ? Math.max(0, parsed.l - 4) : Math.min(100, parsed.l + 4);
      const nudged = hslToHex(parsed.h, parsed.s, nudgedL);
      if (nudged.toLowerCase() !== (targetIdx === i ? colors[i + 1] : colors[i]).toLowerCase()) {
        colors[targetIdx] = nudged;
      } else {
        const val = parseInt(colors[targetIdx].slice(1), 16);
        colors[targetIdx] = '#' + (val > 0 ? val - 0x010101 : 0x010101).toString(16).padStart(6, '0');
      }
    }
  }

  if (Array.isArray(lockedColors) && lockedColors.length) {
    lockedColors.forEach((lockedHex, i) => {
      if (typeof lockedHex === 'string' && lockedHex && i < colors.length) {
        colors[i] = lockedHex;
      }
    });
  }

  return colors;
}

export function isBaseSwatchIndex(palette, index) {
  const colors = Array.isArray(palette?.colors) ? palette.colors : [];
  const baseColor = String(palette?.baseColor || '#ffffff').toLowerCase();
  const mode = palette?.mode || 'shades';
  const firstMatch = colors.findIndex((c) => typeof c === 'string' && c.toLowerCase() === baseColor);
  if (firstMatch !== -1) return index === firstMatch;
  const bHsl = hexToHsl(baseColor);
  if (mode === 'shades') {
    if (bHsl.l === 0) return index === 0;
    if (bHsl.l === 100) return index === colors.length - 1;
    return index === 2;
  }
  if (mode === 'tones') {
    if (bHsl.s === 0) return index === 0;
    if (bHsl.s === 100) return index === colors.length - 1;
    return index === 2;
  }
  if (mode === 'complementary' || mode === 'tetradic') {
    return index === 0;
  }
  return index === 2;
}

// Canonical Moodinfinite image quantization
export function paletteFromImage(img, count = 5) {
  const want = count || 5;
  const size = 24;
  const sample = document.createElement('canvas');
  sample.width = size;
  sample.height = size;
  const g = sample.getContext('2d');
  g.drawImage(img, 0, 0, size, size);
  const data = g.getImageData(0, 0, size, size).data;
  const buckets = new Map();
  for (let i = 0; i < data.length; i += 4) {
    if (data[i + 3] < 128) continue;
    const quant = (v) => Math.min(255, Math.round(v / 16) * 16);
    const r = quant(data[i]);
    const gc = quant(data[i + 1]);
    const b = quant(data[i + 2]);
    const key = (r << 16) | (gc << 8) | b;
    buckets.set(key, (buckets.get(key) || 0) + 1);
  }
  return [...buckets.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, want)
    .map(([key]) => '#' + key.toString(16).padStart(6, '0').toUpperCase());
}

// Designer-grade extractor returning both hexes AND normalized (x, y) pin coords
export function extractSmartPaletteFromImageData(
  imageData,
  width,
  height,
  count = 5,
  { mode = 'vibrant' } = {},
) {
  const want = Math.max(2, Math.min(8, Math.round(count) || 5));
  const data = imageData.data;
  const totalPixels = width * height;
  const step = Math.max(1, Math.floor(Math.sqrt(totalPixels / 1800)));

  if (mode === 'canonical') {
    const buckets = new Map();
    for (let y = 0; y < height; y += step) {
      for (let x = 0; x < width; x += step) {
        const i = (y * width + x) * 4;
        if (data[i + 3] < 128) continue;
        const quant = (v) => Math.min(255, Math.round(v / 16) * 16);
        const r = quant(data[i]);
        const g = quant(data[i + 1]);
        const b = quant(data[i + 2]);
        const key = (r << 16) | (g << 8) | b;
        const prev = buckets.get(key);
        if (prev) {
          prev.count += 1;
        } else {
          buckets.set(key, {
            count: 1,
            hex: '#' + key.toString(16).padStart(6, '0').toUpperCase(),
            x: x / Math.max(1, width - 1),
            y: y / Math.max(1, height - 1),
          });
        }
      }
    }
    const sorted = [...buckets.values()].sort((a, b) => b.count - a.count).slice(0, want);
    return sorted.map((entry) => ({
      hex: entry.hex,
      x: Number(Math.max(0.04, Math.min(0.96, entry.x)).toFixed(4)),
      y: Number(Math.max(0.04, Math.min(0.96, entry.y)).toFixed(4)),
    }));
  }

  // Vibrant / perceptually diverse quantization using OKLab distance spacing
  const buckets = new Map();
  for (let y = 0; y < height; y += step) {
    for (let x = 0; x < width; x += step) {
      const i = (y * width + x) * 4;
      if (data[i + 3] < 128) continue;
      const r = data[i];
      const g = data[i + 1];
      const b = data[i + 2];
      const key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
      const prev = buckets.get(key);
      if (prev) {
        prev.count += 1;
        prev.sumR += r;
        prev.sumG += g;
        prev.sumB += b;
      } else {
        buckets.set(key, {
          count: 1,
          sumR: r,
          sumG: g,
          sumB: b,
          x: x / Math.max(1, width - 1),
          y: y / Math.max(1, height - 1),
        });
      }
    }
  }

  const candidates = [...buckets.values()].map((b) => {
    const r = Math.round(b.sumR / b.count);
    const g = Math.round(b.sumG / b.count);
    const bl = Math.round(b.sumB / b.count);
    const hex = hexFromRgb([r, g, bl]).toUpperCase();
    const lab = hexToOklab(hex);
    const chroma = Math.hypot(lab.a, lab.b);
    const score = b.count * (1 + chroma * 2.2);
    return { hex, lab, score, count: b.count, x: b.x, y: b.y };
  }).sort((a, b) => b.score - a.score);

  const picked = [];
  let minDist = 0.14;
  while (picked.length < want && minDist >= 0.02) {
    for (const cand of candidates) {
      if (picked.length >= want) break;
      if (picked.some((p) => p.hex === cand.hex)) continue;
      const farEnough = picked.every(
        (p) => Math.hypot(p.lab.L - cand.lab.L, p.lab.a - cand.lab.a, p.lab.b - cand.lab.b) >= minDist,
      );
      if (farEnough) picked.push(cand);
    }
    minDist -= 0.03;
  }

  if (picked.length < want) {
    for (const cand of candidates) {
      if (picked.length >= want) break;
      if (!picked.some((p) => p.hex === cand.hex)) picked.push(cand);
    }
  }

  return picked.map((entry) => ({
    hex: entry.hex,
    x: Number(Math.max(0.04, Math.min(0.96, entry.x)).toFixed(4)),
    y: Number(Math.max(0.04, Math.min(0.96, entry.y)).toFixed(4)),
  }));
}

export function formatColorValue(hex, format = 'hex') {
  const norm = normalizeHex(hex);
  switch (format) {
    case 'oklch':
      return formatOklch(norm);
    case 'hsl': {
      const h = hexToHsl(norm);
      return `${h.h}° ${h.s}% ${h.l}%`;
    }
    case 'rgb':
      return hexToRgb(norm);
    case 'cmyk':
      return hexToCmyk(norm);
    default:
      return norm;
  }
}

export function slugifyName(name = 'moodtone-palette') {
  return String(name || 'moodtone-palette')
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '') || 'moodtone-palette';
}

export function buildCssTokens(colors, name = 'moodtone') {
  const slug = slugifyName(name);
  const lines = [
    `/* ${String(name || 'Moodtone').trim()} — Generated by Moodtone · BRUSAN */`,
    ':root {',
  ];
  colors.forEach((c, idx) => {
    lines.push(`  --color-${idx + 1}: ${normalizeHex(c)};`);
  });
  lines.push('');
  colors.forEach((c, idx) => {
    lines.push(`  --${slug}-${idx + 1}: oklch(${formatOklch(c).replace(/°$/, '')});`);
  });
  lines.push('}');
  return lines.join('\n');
}

export function buildTailwindV4Tokens(colors, name = 'palette') {
  const slug = slugifyName(name);
  const lines = ['@theme {'];
  colors.forEach((c, idx) => {
    lines.push(`  --color-${slug}-${idx + 1}: ${normalizeHex(c).toLowerCase()};`);
  });
  lines.push('}\n');
  return lines.join('\n');
}

export function buildW3cTokensJson(colors, name = 'palette') {
  const slug = slugifyName(name);
  const group = {};
  colors.forEach((c, idx) => {
    const norm = normalizeHex(c);
    const { l, c: ch, h } = hexToOklch(norm);
    group[String(idx + 1)] = {
      $type: 'color',
      $value: norm,
      $extensions: {
        'ar.brusan.moodtone': {
          oklch: { l, c: ch, h },
          rgb: hexToRgb(norm),
          cmyk: hexToCmyk(norm),
        },
      },
    };
  });
  return JSON.stringify({ [slug]: group }, null, 2);
}

export function buildScssTokens(colors, name = 'palette') {
  const slug = slugifyName(name);
  const lines = [`// ${String(name || 'Moodtone').trim()} — Moodtone · BRUSAN`];
  colors.forEach((c, idx) => {
    lines.push(`$${slug}-${idx + 1}: ${normalizeHex(c)};`);
  });
  lines.push('');
  lines.push(`$${slug}: (`);
  colors.forEach((c, idx) => {
    lines.push(`  '${idx + 1}': $${slug}-${idx + 1},`);
  });
  lines.push(');');
  return lines.join('\n');
}

function escapeXml(str) {
  return String(str || '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&apos;');
}

export function buildSvgSwatchCard(palette) {
  const colors = Array.isArray(palette?.colors) ? palette.colors.map((c) => normalizeHex(c)) : [];
  const count = colors.length || 1;
  const w = 1600;
  const h = 900;
  const pad = 64;
  const headerH = 120;
  const footerH = 120;
  const stripY = headerH + 20;
  const stripH = h - stripY - footerH;
  const colW = (w - pad * 2) / count;
  const title = escapeXml(palette?.name || 'Moodtone Palette');
  const modeLabel = escapeXml(String(palette?.mode || 'shades').toUpperCase());

  const bars = colors
    .map((hex, i) => {
      const x = (pad + i * colW).toFixed(2);
      const ink = getContrastTextColor(hex) === '#000000' ? '#121110' : '#F4F1EA';
      const oklchStr = formatOklch(hex);
      return [
        `  <rect x="${x}" y="${stripY}" width="${colW.toFixed(2)}" height="${stripH}" fill="${hex}"/>`,
        `  <text x="${(pad + i * colW + colW / 2).toFixed(2)}" y="${stripY + stripH - 58}" text-anchor="middle" fill="${ink}" font-family="Outfit, sans-serif" font-size="30" font-weight="800" letter-spacing="-0.5">${hex}</text>`,
        `  <text x="${(pad + i * colW + colW / 2).toFixed(2)}" y="${stripY + stripH - 28}" text-anchor="middle" fill="${ink}" opacity="0.76" font-family="Plus Jakarta Sans, sans-serif" font-size="14" font-weight="600" letter-spacing="0.8">OKLCH ${oklchStr}</text>`,
      ].join('\n');
    })
    .join('\n');

  return [
    `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" fill="none">`,
    `  <rect width="${w}" height="${h}" fill="#121110"/>`,
    `  <rect x="${pad}" y="${pad}" width="10" height="10" fill="#D4A359"/>`,
    `  <text x="${pad + 22}" y="${pad + 10}" fill="#D4A359" font-family="Plus Jakarta Sans, sans-serif" font-size="14" font-weight="700" letter-spacing="2.4">MOODTONE · BRUSAN · ${modeLabel}</text>`,
    `  <text x="${pad}" y="${pad + 56}" fill="#F4F1EA" font-family="Outfit, sans-serif" font-size="42" font-weight="800" letter-spacing="-1">${title}</text>`,
    bars,
    `  <line x1="${pad}" y1="${h - footerH + 36}" x2="${w - pad}" y2="${h - footerH + 36}" stroke="#F4F1EA" stroke-opacity="0.14"/>`,
    `  <text x="${pad}" y="${h - 44}" fill="#F4F1EA" fill-opacity="0.62" font-family="Plus Jakarta Sans, sans-serif" font-size="15" font-weight="500" letter-spacing="1.2">${escapeXml(colors.join('   ·   '))}</text>`,
    `  <text x="${w - pad}" y="${h - 44}" text-anchor="end" fill="#F4F1EA" fill-opacity="0.55" font-family="Plus Jakarta Sans, sans-serif" font-size="14" font-weight="600" letter-spacing="1.8">BRUSAN.AR/MOODTONE</text>`,
    `</svg>`,
  ].join('\n');
}

// Exact Adobe Swatch Exchange (.ase v1.0 Big-Endian) binary generator
export function buildAseBinary(colors) {
  const list = Array.isArray(colors) ? colors.map((c) => normalizeHex(c)) : [];
  const chunks = [];
  let totalBytes = 12;

  list.forEach((cHex, idx) => {
    const name = `Swatch ${idx + 1}`;
    const nameLenWithNull = name.length + 1;
    const bodyLen = 2 + nameLenWithNull * 2 + 4 + 12 + 2;
    const blockBuf = new ArrayBuffer(6 + bodyLen);
    const view = new DataView(blockBuf);
    let off = 0;
    view.setUint16(off, 0x0001, false);
    off += 2;
    view.setUint32(off, bodyLen, false);
    off += 4;
    view.setUint16(off, nameLenWithNull, false);
    off += 2;
    for (let ci = 0; ci < name.length; ci++) {
      view.setUint16(off, name.charCodeAt(ci), false);
      off += 2;
    }
    view.setUint16(off, 0, false);
    off += 2;
    view.setUint8(off++, 0x52); // 'R'
    view.setUint8(off++, 0x47); // 'G'
    view.setUint8(off++, 0x42); // 'B'
    view.setUint8(off++, 0x20); // ' '
    const rgb = parseHexColor(cHex) || [0, 0, 0];
    view.setFloat32(off, rgb[0] / 255, false);
    off += 4;
    view.setFloat32(off, rgb[1] / 255, false);
    off += 4;
    view.setFloat32(off, rgb[2] / 255, false);
    off += 4;
    view.setUint16(off, 0, false);
    chunks.push(new Uint8Array(blockBuf));
    totalBytes += blockBuf.byteLength;
  });

  const out = new Uint8Array(totalBytes);
  const hdr = new DataView(out.buffer);
  out[0] = 0x41; // 'A'
  out[1] = 0x53; // 'S'
  out[2] = 0x45; // 'E'
  out[3] = 0x46; // 'F'
  hdr.setUint16(4, 1, false);
  hdr.setUint16(6, 0, false);
  hdr.setUint32(8, list.length, false);
  let cursor = 12;
  chunks.forEach((chunk) => {
    out.set(chunk, cursor);
    cursor += chunk.byteLength;
  });
  return out;
}

export function renderPalettePngCanvas(palette, { variant = 'specimen', width = 1920, height = 1080 } = {}) {
  const colors = Array.isArray(palette?.colors) ? palette.colors.map((c) => normalizeHex(c)) : ['#D4A359'];
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext('2d');
  if (!ctx) return canvas;

  if (variant === 'strip') {
    const barW = width / colors.length;
    colors.forEach((color, i) => {
      ctx.fillStyle = color;
      ctx.fillRect(i * barW, 0, barW + 1, height);
      ctx.fillStyle = getContrastTextColor(color);
      ctx.font = "800 42px 'Outfit', sans-serif";
      ctx.textAlign = 'center';
      ctx.fillText(color, i * barW + barW / 2, height - 72);
    });
    return canvas;
  }

  // Editorial Arena & Silicio Specimen Sheet (1920×1080)
  const pad = 80;
  ctx.fillStyle = '#121110';
  ctx.fillRect(0, 0, width, height);

  // Header metadata
  ctx.fillStyle = '#D4A359';
  ctx.fillRect(pad, 64, 10, 10);
  ctx.font = "700 16px 'Plus Jakarta Sans', sans-serif";
  ctx.textAlign = 'left';
  ctx.fillText(
    `MOODTONE · BRUSAN · ${String(palette?.mode || 'shades').toUpperCase()}`,
    pad + 24,
    75,
  );
  ctx.fillStyle = '#F4F1EA';
  ctx.font = "800 58px 'Outfit', sans-serif";
  ctx.fillText(String(palette?.name || 'Sin título').slice(0, 42), pad, 142);

  // Swatch blocks
  const stripY = 190;
  const stripH = 560;
  const innerW = width - pad * 2;
  const colW = innerW / colors.length;

  colors.forEach((hex, i) => {
    const sx = pad + i * colW;
    ctx.fillStyle = hex;
    ctx.fillRect(sx, stripY, colW, stripH);

    // Base marker
    if (isBaseSwatchIndex(palette, i)) {
      const ink = getContrastTextColor(hex) === '#000000' ? '#121110' : '#F4F1EA';
      ctx.fillStyle = ink;
      ctx.font = "700 15px 'Plus Jakarta Sans', sans-serif";
      ctx.textAlign = 'left';
      ctx.fillText('★ BASE', sx + 22, stripY + 36);
    }

    // Readout column below block
    const ty = stripY + stripH + 46;
    ctx.fillStyle = '#F4F1EA';
    ctx.font = "800 28px 'Outfit', sans-serif";
    ctx.textAlign = 'left';
    ctx.fillText(hex, sx + 4, ty);

    ctx.fillStyle = 'rgba(244, 241, 234, 0.68)';
    ctx.font = "500 15px 'Plus Jakarta Sans', sans-serif";
    const hsl = hexToHsl(hex);
    ctx.fillText(`RGB  ${hexToRgb(hex)}`, sx + 4, ty + 32);
    ctx.fillText(`HSL  ${hsl.h}° ${hsl.s}% ${hsl.l}%`, sx + 4, ty + 56);
    ctx.fillText(`OKLCH  ${formatOklch(hex)}`, sx + 4, ty + 80);
    ctx.fillText(`CMYK  ${hexToCmyk(hex)}`, sx + 4, ty + 104);

    const dRatio = wcagContrast(hex, '#121110').toFixed(1);
    const lRatio = wcagContrast(hex, '#F4F1EA').toFixed(1);
    ctx.fillStyle = '#D4A359';
    ctx.font = "700 14px 'Plus Jakarta Sans', sans-serif";
    ctx.fillText(`WCAG  D ${dRatio}  ·  L ${lRatio}`, sx + 4, ty + 134);
  });

  // Footer rule
  ctx.fillStyle = 'rgba(244, 241, 234, 0.14)';
  ctx.fillRect(pad, height - 92, innerW, 1);
  ctx.fillStyle = 'rgba(244, 241, 234, 0.55)';
  ctx.font = "600 16px 'Plus Jakarta Sans', sans-serif";
  ctx.textAlign = 'left';
  ctx.fillText('ARENA & SILICIO · SISTEMA DE COLOR', pad, height - 48);
  ctx.textAlign = 'right';
  ctx.fillText('BRUSAN.AR/MOODTONE', width - pad, height - 48);

  return canvas;
}
