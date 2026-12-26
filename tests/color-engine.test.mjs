import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

import {
  MODES,
  buildAseBinary,
  buildCssTokens,
  buildSvgSwatchCard,
  buildTailwindV4Tokens,
  buildW3cTokensJson,
  findCvdCollisions,
  generatePalette,
  generateTonalRamp,
  getContrastTextColor,
  hexToCmyk,
  hexToHsl,
  hexToOklch,
  hexToRgb,
  hslToHex,
  interpolateOklabHex,
  oklchToHex,
  simulateCvd,
  wcagContrast,
  wcagTier,
} from '../js/color-engine.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const MOODINFINITE_COLOR_UTILS = path.resolve(__dirname, '../../moodinfinite/modules/color-utils.js');

test('color-engine: exact parity with Moodinfinite color-utils across all 9 modes and edge cases', async () => {
  assert.equal(MODES.length, 9);
  if (!fs.existsSync(MOODINFINITE_COLOR_UTILS)) return;
  const mi = await import(pathToFileURL(MOODINFINITE_COLOR_UTILS).href);
  const bases = ['#000000', '#ffffff', '#d4a359', '#2589bd', '#c8422b', '#7a7670', '#0f6b66'];
  const lockSets = [[], [null, '#121110', null, null, '#f4f1ea'], ['#2589bd', null, null, null, null]];

  for (const mode of MODES.map((m) => m.value)) {
    for (const base of bases) {
      for (const locks of lockSets) {
        const expected = mi.generatePalette(base, mode, locks.slice());
        const actual = generatePalette(base, mode, locks.slice());
        assert.deepEqual(
          actual.map((c) => c.toLowerCase()),
          expected.map((c) => c.toLowerCase()),
          `Parity mismatch for mode=${mode}, base=${base}, locks=${JSON.stringify(locks)}`,
        );
      }
      assert.equal(getContrastTextColor(base), mi.getContrastTextColor(base));
      assert.deepEqual(hexToHsl(base), mi.hexToHsl(base));
      assert.equal(hexToRgb(base), mi.hexToRgb(base));
      assert.equal(hexToCmyk(base), mi.hexToCmyk(base));
      assert.ok(Math.abs(wcagContrast(base, '#121110') - mi.wcagContrast(base, '#121110')) < 1e-6);
    }
  }
  assert.equal(hslToHex(36, 59, 59), mi.hslToHex(36, 59, 59));
});

test('color-engine: OKLCH round-trip, midpoint interpolation, and tonal ramp stay in sRGB gamut', () => {
  for (const hex of ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA', '#C8422B']) {
    const oklch = hexToOklch(hex);
    const back = oklchToHex(oklch.l, oklch.c, oklch.h);
    assert.match(back, /^#[0-9A-F]{6}$/);
    const dr = Math.abs(parseInt(hex.slice(1, 3), 16) - parseInt(back.slice(1, 3), 16));
    const dg = Math.abs(parseInt(hex.slice(3, 5), 16) - parseInt(back.slice(3, 5), 16));
    const db = Math.abs(parseInt(hex.slice(5, 7), 16) - parseInt(back.slice(5, 7), 16));
    assert.ok(Math.max(dr, dg, db) <= 2, `OKLCH round-trip drifted for ${hex} -> ${back}`);
  }

  const mid = interpolateOklabHex('#121110', '#F4F1EA', 0.5);
  assert.match(mid, /^#[0-9A-F]{6}$/);
  assert.ok(wcagContrast(mid, '#121110') > 1.5);
  assert.ok(wcagContrast(mid, '#F4F1EA') > 1.5);

  const ramp = generateTonalRamp('#D4A359', 9);
  assert.equal(ramp.length, 9);
  ramp.forEach((c) => assert.match(c, /^#[0-9A-F]{6}$/));
});

test('color-engine: WCAG tiers and CVD simulation behave accurately', () => {
  assert.equal(wcagTier(16.4).tier, 'AAA');
  assert.equal(wcagTier(4.9).tier, 'AA');
  assert.equal(wcagTier(3.2).tier, 'AA Large');
  assert.equal(wcagTier(2.1).tier, 'Fail');

  assert.equal(simulateCvd('#D4A359', 'normal'), '#D4A359');
  const gray = simulateCvd('#D4A359', 'achromatopsia');
  assert.equal(gray.slice(1, 3), gray.slice(3, 5));
  assert.equal(gray.slice(3, 5), gray.slice(5, 7));

  const collisions = findCvdCollisions(['#B83B28', '#5B7C30'], 'deuteranopia', 0.2);
  assert.ok(collisions.length >= 1, 'Expected red/green pair to collide under deuteranopia');
});

test('color-engine: exporters emit valid CSS, Tailwind v4, W3C JSON, SVG, and ASEF binary', () => {
  const palette = {
    name: 'Arena & Silicio',
    mode: 'shades',
    baseColor: '#D4A359',
    colors: ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA'],
  };

  const css = buildCssTokens(palette.colors, palette.name);
  assert.match(css, /:root\s*\{/);
  assert.match(css, /--color-3:\s*#D4A359;/);
  assert.match(css, /oklch\(/);

  const tw = buildTailwindV4Tokens(palette.colors, palette.name);
  assert.match(tw, /@theme\s*\{/);
  assert.match(tw, /--color-arena-silicio-3:\s*#d4a359;/);

  const w3c = JSON.parse(buildW3cTokensJson(palette.colors, palette.name));
  assert.equal(w3c['arena-silicio']['3'].$type, 'color');
  assert.equal(w3c['arena-silicio']['3'].$value, '#D4A359');

  const svg = buildSvgSwatchCard(palette);
  assert.match(svg, /^<svg\b/);
  assert.match(svg, /#D4A359/);
  assert.match(svg, /Arena &amp; Silicio/);

  const ase = buildAseBinary(palette.colors);
  assert.equal(String.fromCharCode(ase[0], ase[1], ase[2], ase[3]), 'ASEF');
  const view = new DataView(ase.buffer);
  assert.equal(view.getUint16(4, false), 1);
  assert.equal(view.getUint16(6, false), 0);
  assert.equal(view.getUint32(8, false), 5);
  // First block is 0x0001 color entry
  assert.equal(view.getUint16(12, false), 0x0001);
});
