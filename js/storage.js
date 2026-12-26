// Local persistence & curated Arena & Silicio designer palettes

const KEY_CURRENT = 'moodtone:current:v1';
const KEY_LIBRARY = 'moodtone:library:v1';
const KEY_PREFS = 'moodtone:prefs:v1';

export const CURATED_PRESETS = Object.freeze([
  Object.freeze({
    id: 'preset-arena-silicio',
    name: 'Arena & Silicio',
    tag: 'BRUSAN',
    mode: 'shades',
    baseColor: '#D4A359',
    colors: ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA'],
    lockedColors: [null, null, null, null, null],
  }),
  Object.freeze({
    id: 'preset-bauhaus',
    name: 'Bauhaus Archivo',
    tag: 'Editorial',
    mode: 'triadic',
    baseColor: '#C8422B',
    colors: ['#1A1917', '#C8422B', '#E5B24C', '#1F5673', '#EDE7DA'],
    lockedColors: [null, null, null, null, null],
  }),
  Object.freeze({
    id: 'preset-hormigon',
    name: 'Hormigón & Cobre',
    tag: 'Arquitectura',
    mode: 'tones',
    baseColor: '#B8734A',
    colors: ['#1C1E1F', '#4A4E50', '#8C8F8B', '#B8734A', '#E2DDD5'],
    lockedColors: [null, null, null, null, null],
  }),
  Object.freeze({
    id: 'preset-risografia',
    name: 'Risografía Editorial',
    tag: 'Impreso',
    mode: 'split-complementary',
    baseColor: '#0F6B66',
    colors: ['#0F6B66', '#E85D4A', '#F2B84B', '#233240', '#F5EFE2'],
    lockedColors: [null, null, null, null, null],
  }),
  Object.freeze({
    id: 'preset-kodak',
    name: 'Kodak 2383 Nocturno',
    tag: 'Cine',
    mode: 'complementary',
    baseColor: '#D98A3C',
    colors: ['#0E1B24', '#1F4257', '#3E7A8C', '#D98A3C', '#F2D2A9'],
    lockedColors: [null, null, null, null, null],
  }),
  Object.freeze({
    id: 'preset-botanica',
    name: 'Botánica Mineral',
    tag: 'Natural',
    mode: 'harmonies',
    baseColor: '#5B7052',
    colors: ['#1F261D', '#3E4F38', '#5B7052', '#A69D7E', '#EBE7DC'],
    lockedColors: [null, null, null, null, null],
  }),
  Object.freeze({
    id: 'preset-terracota',
    name: 'Terracota Río',
    tag: 'Litoral',
    mode: 'harmonies',
    baseColor: '#B55D3C',
    colors: ['#261813', '#6E3220', '#B55D3C', '#D99B66', '#F2E5D5'],
    lockedColors: [null, null, null, null, null],
  }),
  Object.freeze({
    id: 'preset-suiza',
    name: 'Suiza Monocromo',
    tag: 'Sistema',
    mode: 'monochromatic',
    baseColor: '#7A7670',
    colors: ['#0F0F0E', '#3A3835', '#7A7670', '#C2BDB4', '#F4F2EE'],
    lockedColors: [null, null, null, null, null],
  }),
]);

function readJson(key, fallback) {
  try {
    const raw = localStorage.getItem(key);
    return raw ? JSON.parse(raw) : fallback;
  } catch {
    return fallback;
  }
}

function writeJson(key, value) {
  try {
    localStorage.setItem(key, JSON.stringify(value));
    return true;
  } catch {
    return false;
  }
}

export function loadCurrentPalette() {
  const saved = readJson(KEY_CURRENT, null);
  if (!saved || !Array.isArray(saved.colors) || saved.colors.length < 2) return null;
  return saved;
}

export function saveCurrentPalette(palette) {
  return writeJson(KEY_CURRENT, {
    name: palette.name || 'Arena & Silicio',
    mode: palette.mode || 'shades',
    baseColor: palette.baseColor || '#D4A359',
    colors: palette.colors.slice(),
    lockedColors: palette.lockedColors.slice(),
  });
}

export function loadLibrary() {
  const list = readJson(KEY_LIBRARY, []);
  return Array.isArray(list) ? list.filter((it) => it && Array.isArray(it.colors) && it.colors.length >= 2) : [];
}

export function saveLibrary(list) {
  return writeJson(KEY_LIBRARY, list);
}

export function loadPrefs() {
  const raw = readJson(KEY_PREFS, null);
  return {
    lang: raw?.lang === 'en' ? 'en' : 'es',
    displayFormat: ['hex', 'oklch', 'hsl', 'rgb', 'cmyk'].includes(raw?.displayFormat)
      ? raw.displayFormat
      : 'oklch',
  };
}

export function savePrefs(prefs) {
  return writeJson(KEY_PREFS, prefs);
}
