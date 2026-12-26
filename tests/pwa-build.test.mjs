import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { build } from '../scripts/build.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');

function readPngSize(filePath) {
  const buf = fs.readFileSync(filePath);
  assert.equal(buf[0], 0x89);
  assert.equal(buf.toString('ascii', 1, 4), 'PNG');
  return { width: buf.readUInt32BE(16), height: buf.readUInt32BE(20) };
}

test('pwa-build: builds hashed assets, valid manifest, scoped sw.js, strict CSP, and icon sizes', async () => {
  const res = await build();
  const distDir = res.distDir;
  assert.ok(fs.existsSync(path.join(distDir, 'index.html')));
  assert.ok(fs.existsSync(path.join(distDir, res.jsBundleRel.slice(2))));
  assert.ok(fs.existsSync(path.join(distDir, res.cssBundleRel.slice(2))));

  const html = fs.readFileSync(path.join(distDir, 'index.html'), 'utf8');
  assert.ok(html.includes(res.jsBundleRel));
  assert.ok(html.includes(res.cssBundleRel));
  // Strict CSP: zero inline scripts or inline event handlers
  assert.doesNotMatch(html, /<script(?![^>]*\bsrc=)[^>]*>/i);
  assert.doesNotMatch(html, /\son[a-z]+\s*=/i);

  const manifest = JSON.parse(fs.readFileSync(path.join(distDir, 'manifest.webmanifest'), 'utf8'));
  assert.equal(manifest.id, './');
  assert.equal(manifest.start_url, './');
  assert.equal(manifest.scope, './');
  assert.equal(manifest.display, 'standalone');
  assert.equal(manifest.background_color, '#121110');
  assert.equal(manifest.theme_color, '#121110');

  const sw = fs.readFileSync(path.join(distDir, 'sw.js'), 'utf8');
  assert.ok(sw.includes(res.cacheName));
  assert.ok(sw.includes(res.jsBundleRel));
  assert.ok(sw.includes(res.cssBundleRel));

  const headers = fs.readFileSync(path.join(distDir, '_headers'), 'utf8');
  assert.match(headers, /Content-Security-Policy:[^\n]*script-src 'self';/);
  assert.doesNotMatch(headers, /script-src[^;\n]*'unsafe-inline'/);

  assert.deepEqual(readPngSize(path.join(distDir, 'assets/icons/icon-192.png')), { width: 192, height: 192 });
  assert.deepEqual(readPngSize(path.join(distDir, 'assets/icons/icon-512.png')), { width: 512, height: 512 });
  assert.deepEqual(readPngSize(path.join(distDir, 'assets/icons/icon-maskable-192.png')), { width: 192, height: 192 });
  assert.deepEqual(readPngSize(path.join(distDir, 'assets/icons/icon-maskable-512.png')), { width: 512, height: 512 });
  assert.deepEqual(readPngSize(path.join(distDir, 'assets/icons/apple-touch-icon.png')), { width: 180, height: 180 });

  const privacyPath = path.join(distDir, 'privacy', 'index.html');
  assert.ok(fs.existsSync(privacyPath), 'dist/privacy/index.html should exist');
  const privacyHtml = fs.readFileSync(privacyPath, 'utf8');
  assert.ok(privacyHtml.includes('ar.brusan.moodtone'), 'privacy page must mention ar.brusan.moodtone');
  assert.ok(privacyHtml.includes('info.brusan@gmail.com'), 'privacy page must mention info.brusan@gmail.com');
  assert.doesNotMatch(privacyHtml, /<script(?![^>]*\bsrc=)[^>]*>/i);
  assert.doesNotMatch(privacyHtml, /\son[a-z]+\s*=/i);

  for (const excludedDir of ['mobile', 'store', '.github']) {
    assert.equal(
      fs.existsSync(path.join(distDir, excludedDir)),
      false,
      `dist/${excludedDir} must not exist`,
    );
  }
});
