// Bidirectional bridge between Moodtone Studio and Moodinfinite Canvas
import { VALID_MODES, normalizeHex, parseHexColor } from './color-engine.js';

export const MOODTONE_BRIDGE_CHANNEL = 'brusan-moodtone-bridge';
export const DEFAULT_NODE_WIDTH = 660;
export const DEFAULT_NODE_HEIGHT = 360;

export function sanitizePalettePayload(raw) {
  if (!raw || typeof raw !== 'object') return null;
  const rawColors = Array.isArray(raw.colors) ? raw.colors : [];
  const colors = rawColors
    .map((c) => (typeof c === 'string' && parseHexColor(c) ? normalizeHex(c) : null))
    .filter(Boolean)
    .slice(0, 12);
  if (colors.length < 2) return null;

  const mode = typeof raw.mode === 'string' && VALID_MODES.has(raw.mode) ? raw.mode : 'shades';
  const baseColor =
    typeof raw.baseColor === 'string' && parseHexColor(raw.baseColor)
      ? normalizeHex(raw.baseColor)
      : colors[0];

  const rawLocks = Array.isArray(raw.lockedColors) ? raw.lockedColors : [];
  const lockedColors = colors.map((hex, i) => {
    const entry = rawLocks[i];
    if (typeof entry === 'string' && parseHexColor(entry)) {
      return normalizeHex(entry);
    }
    return null;
  });

  const name =
    typeof raw.name === 'string' && raw.name.trim()
      ? raw.name.trim().slice(0, 80)
      : '';

  return { name, mode, baseColor, colors, lockedColors };
}

export function buildMoodinfiniteNodeItem(palette) {
  const safe = sanitizePalettePayload(palette);
  if (!safe) return null;
  return {
    id: 'moodtone_' + Date.now() + '_' + Math.random().toString(36).slice(2, 7),
    type: 'moodtone',
    x: 0,
    y: 0,
    width: DEFAULT_NODE_WIDTH,
    height: DEFAULT_NODE_HEIGHT,
    rotation: 0,
    isPinned: false,
    opacity: 1,
    scaleX: 1,
    scaleY: 1,
    mode: safe.mode,
    baseColor: safe.baseColor,
    colors: safe.colors.slice(),
    lockedColors: safe.lockedColors.slice(),
  };
}

export function buildMoodinfiniteSwatchBoxes(palette) {
  const safe = sanitizePalettePayload(palette);
  if (!safe) return [];
  const size = 80;
  const gap = 16;
  const total = safe.colors.length * size + Math.max(0, safe.colors.length - 1) * gap;
  const startX = -Math.round(total / 2);
  const stamp = Date.now();
  return safe.colors.map((color, i) => ({
    id: `${stamp}-palette-swatch-${i}`,
    type: 'box',
    color,
    x: Math.round(startX + i * (size + gap)),
    y: -Math.round(size / 2),
    width: size,
    height: size,
    rotation: 0,
    isPinned: false,
    opacity: 1,
    scaleX: 1,
    scaleY: 1,
    style: 'fill',
    fromPalette: true,
  }));
}

export function buildMoodinfiniteClipboardPayload(palette, { as = 'node' } = {}) {
  const items =
    as === 'swatches'
      ? buildMoodinfiniteSwatchBoxes(palette)
      : [buildMoodinfiniteNodeItem(palette)].filter(Boolean);
  if (!items.length) return null;
  return {
    type: 'moodinfinite-items',
    source: 'moodtone-app',
    version: 1,
    placeAtViewportCenter: true,
    items,
  };
}

export function buildMoodtoneFilePayload(palette) {
  const safe = sanitizePalettePayload(palette);
  if (!safe) return null;
  return {
    type: 'moodtone-palette',
    version: 1,
    name: safe.name || 'Moodtone Palette',
    mode: safe.mode,
    baseColor: safe.baseColor,
    colors: safe.colors.slice(),
    lockedColors: safe.lockedColors.slice(),
    exportedAt: new Date().toISOString(),
  };
}

function bytesToBase64Url(bytes) {
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  const b64 = typeof btoa === 'function' ? btoa(binary) : Buffer.from(bytes).toString('base64');
  return b64.replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function base64UrlToBytes(b64url) {
  const clean = String(b64url || '').replace(/-/g, '+').replace(/_/g, '/');
  if (!/^[A-Za-z0-9+/]*={0,2}$/.test(clean)) return null;
  const padded = clean + '='.repeat((4 - (clean.length % 4)) % 4);
  if (typeof atob === 'function') {
    const binary = atob(padded);
    const out = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i++) out[i] = binary.charCodeAt(i);
    return out;
  }
  return new Uint8Array(Buffer.from(padded, 'base64'));
}

export function encodePaletteParam(palette) {
  const safe = sanitizePalettePayload(palette);
  if (!safe) return '';
  const compact = {
    n: safe.name || undefined,
    m: safe.mode,
    b: safe.baseColor,
    c: safe.colors,
    l: safe.lockedColors.some(Boolean) ? safe.lockedColors : undefined,
  };
  const json = JSON.stringify(compact);
  const bytes = new TextEncoder().encode(json);
  return bytesToBase64Url(bytes);
}

export function decodePaletteParam(encoded) {
  if (typeof encoded !== 'string' || !encoded.trim() || encoded.length > 4096) return null;
  try {
    const bytes = base64UrlToBytes(encoded.trim());
    if (!bytes) return null;
    const json = new TextDecoder().decode(bytes);
    const parsed = JSON.parse(json);
    if (!parsed || typeof parsed !== 'object') return null;
    return sanitizePalettePayload({
      name: parsed.n ?? parsed.name,
      mode: parsed.m ?? parsed.mode,
      baseColor: parsed.b ?? parsed.baseColor,
      colors: parsed.c ?? parsed.colors,
      lockedColors: parsed.l ?? parsed.lockedColors,
    });
  } catch {
    return null;
  }
}

export function parseIncomingPaletteText(text) {
  const raw = String(text || '').trim();
  if (!raw) return null;

  // 1. JSON formats: Moodinfinite clipboard, .moodtone.json, legacy, W3C Design Tokens
  if (raw.startsWith('{') || raw.startsWith('[')) {
    try {
      const data = JSON.parse(raw);

      if (data && data.type === 'moodinfinite-items' && Array.isArray(data.items)) {
        const mtNode = data.items.find((it) => it && it.type === 'moodtone' && Array.isArray(it.colors));
        if (mtNode) return sanitizePalettePayload(mtNode);
        const swatchBoxes = data.items
          .filter((it) => it && it.type === 'box' && typeof it.color === 'string' && parseHexColor(it.color))
          .map((it) => normalizeHex(it.color));
        if (swatchBoxes.length >= 2) {
          return sanitizePalettePayload({
            name: 'Desde Moodinfinite',
            mode: 'shades',
            baseColor: swatchBoxes[0],
            colors: swatchBoxes,
          });
        }
      }

      if (data && data.type === 'moodtone-palette') {
        return sanitizePalettePayload(data);
      }

      if (data && Array.isArray(data.colors)) {
        return sanitizePalettePayload(data);
      }

      if (Array.isArray(data)) {
        const list = data.filter((v) => typeof v === 'string' && parseHexColor(v));
        if (list.length >= 2) {
          return sanitizePalettePayload({ mode: 'shades', baseColor: list[0], colors: list });
        }
      }

      // W3C Design Tokens JSON walk (any object containing { $type: 'color', $value: '#...' })
      const tokenColors = [];
      const walkTokens = (obj) => {
        if (!obj || typeof obj !== 'object' || tokenColors.length >= 12) return;
        if (obj.$type === 'color' && typeof obj.$value === 'string' && parseHexColor(obj.$value)) {
          tokenColors.push(normalizeHex(obj.$value));
          return;
        }
        Object.values(obj).forEach((val) => {
          if (val && typeof val === 'object') walkTokens(val);
        });
      };
      walkTokens(data);
      if (tokenColors.length >= 2) {
        const topKey = Object.keys(data)[0];
        return sanitizePalettePayload({
          name: topKey && topKey !== 'palette' ? topKey : 'Design Tokens',
          mode: 'shades',
          baseColor: tokenColors[0],
          colors: tokenColors,
        });
      }
    } catch {
      // Fall through to plain hex extraction
    }
  }

  // 2. Plain text HEX list or CSS custom properties
  const matches = raw.match(/#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b/g);
  if (matches && matches.length >= 2) {
    const unique = [];
    matches.forEach((m) => {
      const hex = normalizeHex(m);
      if (unique.length < 12) unique.push(hex);
    });
    if (unique.length >= 2) {
      return sanitizePalettePayload({
        mode: 'shades',
        baseColor: unique[0],
        colors: unique,
      });
    }
  }

  return null;
}

export function resolveMoodinfiniteUrl(loc = typeof window !== 'undefined' ? window.location : null) {
  const host = String(loc?.hostname || '').toLowerCase();
  if (host === 'brusan.ar' || host.endsWith('.brusan-web.pages.dev')) {
    return `${loc.origin}/moodinfinite/`;
  }
  return 'https://moodinfinite.pages.dev/';
}

export function sendLiveToMoodinfinite(palette, { as = 'node', ackTimeoutMs = 280 } = {}) {
  const safe = sanitizePalettePayload(palette);
  if (!safe) return Promise.resolve({ delivered: 'none' });
  const encoded = encodePaletteParam(safe);
  const targetUrl = `${resolveMoodinfiniteUrl()}?importMoodtone=${encodeURIComponent(encoded)}&as=${encodeURIComponent(as)}`;

  const openTab = () => {
    if (typeof window !== 'undefined' && typeof window.open === 'function') {
      window.open(targetUrl, '_blank', 'noopener');
    }
    return { delivered: 'url', url: targetUrl };
  };

  if (typeof BroadcastChannel === 'undefined') {
    return Promise.resolve(openTab());
  }

  return new Promise((resolve) => {
    let settled = false;
    const msgId = `mt_${Date.now()}_${Math.random().toString(36).slice(2, 7)}`;
    let channel;
    try {
      channel = new BroadcastChannel(MOODTONE_BRIDGE_CHANNEL);
    } catch {
      resolve(openTab());
      return;
    }

    const cleanup = () => {
      try {
        channel.close();
      } catch {
        // ignore close failure
      }
    };

    const timer = setTimeout(() => {
      if (settled) return;
      settled = true;
      cleanup();
      resolve(openTab());
    }, ackTimeoutMs);

    channel.addEventListener('message', (ev) => {
      if (settled) return;
      const msg = ev?.data;
      if (msg && msg.type === 'moodtone:ack' && msg.id === msgId) {
        settled = true;
        clearTimeout(timer);
        cleanup();
        resolve({ delivered: 'channel', url: targetUrl });
      }
    });

    channel.postMessage({
      type: 'moodtone:send',
      id: msgId,
      as,
      payload: buildMoodtoneFilePayload(safe),
    });
  });
}
