import test from 'node:test';
import assert from 'node:assert/strict';

import {
  buildMoodinfiniteClipboardPayload,
  buildMoodtoneFilePayload,
  decodePaletteParam,
  encodePaletteParam,
  parseIncomingPaletteText,
  resolveMoodinfiniteUrl,
  sanitizePalettePayload,
} from '../js/moodinfinite-bridge.js';

const SAMPLE = {
  name: 'Arena & Silicio',
  mode: 'triadic',
  baseColor: '#D4A359',
  colors: ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA'],
  lockedColors: [null, null, '#D4A359', null, null],
};

test('bridge: buildMoodinfiniteClipboardPayload produces canonical node and swatch box payloads', () => {
  const nodePayload = buildMoodinfiniteClipboardPayload(SAMPLE, { as: 'node' });
  assert.equal(nodePayload.type, 'moodinfinite-items');
  assert.equal(nodePayload.source, 'moodtone-app');
  assert.equal(nodePayload.placeAtViewportCenter, true);
  assert.equal(nodePayload.items.length, 1);
  const node = nodePayload.items[0];
  assert.equal(node.type, 'moodtone');
  assert.equal(node.width, 660);
  assert.equal(node.height, 360);
  assert.equal(node.mode, 'triadic');
  assert.deepEqual(node.colors, SAMPLE.colors);
  assert.deepEqual(node.lockedColors, SAMPLE.lockedColors);

  const boxPayload = buildMoodinfiniteClipboardPayload(SAMPLE, { as: 'swatches' });
  assert.equal(boxPayload.type, 'moodinfinite-items');
  assert.equal(boxPayload.items.length, 5);
  boxPayload.items.forEach((it, idx) => {
    assert.equal(it.type, 'box');
    assert.equal(it.style, 'fill');
    assert.equal(it.fromPalette, true);
    assert.equal(it.width, 80);
    assert.equal(it.height, 80);
    assert.equal(it.color, SAMPLE.colors[idx]);
  });
});

test('bridge: encodePaletteParam / decodePaletteParam round-trips cleanly and rejects invalid inputs', () => {
  const encoded = encodePaletteParam(SAMPLE);
  assert.ok(encoded.length > 0);
  assert.doesNotMatch(encoded, /[+/=]/, 'Expected URL-safe base64url');

  const decoded = decodePaletteParam(encoded);
  assert.deepEqual(decoded.colors, SAMPLE.colors);
  assert.equal(decoded.mode, 'triadic');
  assert.equal(decoded.baseColor, '#D4A359');
  assert.equal(decoded.name, 'Arena & Silicio');
  assert.deepEqual(decoded.lockedColors, SAMPLE.lockedColors);

  assert.equal(decodePaletteParam('not-valid-base64!!!'), null);
  assert.equal(decodePaletteParam(''), null);
  assert.equal(decodePaletteParam('a'.repeat(5000)), null);

  assert.equal(sanitizePalettePayload({ colors: ['#121110'] }), null);
  const cleaned = sanitizePalettePayload({
    name: 'x'.repeat(150),
    mode: 'evil-mode',
    baseColor: 'javascript:alert(1)',
    colors: ['#abc', '#121110', 'not-a-color', '#d4a359'],
  });
  assert.equal(cleaned.name.length, 80);
  assert.equal(cleaned.mode, 'shades');
  assert.equal(cleaned.baseColor, '#AABBCC');
  assert.deepEqual(cleaned.colors, ['#AABBCC', '#121110', '#D4A359']);
});

test('bridge: parseIncomingPaletteText parses Moodinfinite JSON, .moodtone.json, W3C JSON, and raw HEX', () => {
  const miJson = JSON.stringify(buildMoodinfiniteClipboardPayload(SAMPLE, { as: 'node' }));
  assert.deepEqual(parseIncomingPaletteText(miJson).colors, SAMPLE.colors);

  const miBoxesJson = JSON.stringify(buildMoodinfiniteClipboardPayload(SAMPLE, { as: 'swatches' }));
  assert.deepEqual(parseIncomingPaletteText(miBoxesJson).colors, SAMPLE.colors);

  const fileJson = JSON.stringify(buildMoodtoneFilePayload(SAMPLE));
  const parsedFile = parseIncomingPaletteText(fileJson);
  assert.equal(parsedFile.name, 'Arena & Silicio');
  assert.deepEqual(parsedFile.colors, SAMPLE.colors);

  const w3cJson = JSON.stringify({
    brand: {
      one: { $type: 'color', $value: '#121110' },
      two: { $type: 'color', $value: '#D4A359' },
      three: { $type: 'color', $value: '#2589BD' },
    },
  });
  const parsedW3c = parseIncomingPaletteText(w3cJson);
  assert.deepEqual(parsedW3c.colors, ['#121110', '#D4A359', '#2589BD']);

  const cssVars = ':root { --a: #121110; --b: #d4a359; --c: #f4f1ea; }';
  assert.deepEqual(parseIncomingPaletteText(cssVars).colors, ['#121110', '#D4A359', '#F4F1EA']);

  assert.equal(parseIncomingPaletteText('just plain words'), null);
});

test('bridge: resolveMoodinfiniteUrl selects same-origin proxy on brusan.ar', () => {
  assert.equal(
    resolveMoodinfiniteUrl({ hostname: 'brusan.ar', origin: 'https://brusan.ar' }),
    'https://brusan.ar/moodinfinite/',
  );
  assert.equal(
    resolveMoodinfiniteUrl({ hostname: 'feat.brusan-web.pages.dev', origin: 'https://feat.brusan-web.pages.dev' }),
    'https://feat.brusan-web.pages.dev/moodinfinite/',
  );
  assert.equal(
    resolveMoodinfiniteUrl({ hostname: 'moodtone.pages.dev', origin: 'https://moodtone.pages.dev' }),
    'https://moodinfinite.pages.dev/',
  );
});
