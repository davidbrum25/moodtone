// Moodtone Studio — Standalone Designer Palette Generator
import {
  MODES,
  VALID_MODES,
  buildAseBinary,
  buildCssTokens,
  buildScssTokens,
  buildSvgSwatchCard,
  buildTailwindV4Tokens,
  buildW3cTokensJson,
  findCvdCollisions,
  formatColorValue,
  formatOklch,
  generatePalette,
  generateTonalRamp,
  getContrastTextColor,
  hexToHsl,
  hexToOklch,
  hslToHex,
  interpolateOklabHex,
  isBaseSwatchIndex,
  normalizeHex,
  oklchToHex,
  parseHexColor,
  renderPalettePngCanvas,
  simulateCvd,
  slugifyName,
  wcagContrast,
  wcagTier,
} from './color-engine.js';

import {
  buildMoodinfiniteClipboardPayload,
  buildMoodtoneFilePayload,
  decodePaletteParam,
  encodePaletteParam,
  parseIncomingPaletteText,
  sendLiveToMoodinfinite,
} from './moodinfinite-bridge.js';

import {
  CURATED_PRESETS,
  loadCurrentPalette,
  loadLibrary,
  loadPrefs,
  saveCurrentPalette,
  saveLibrary,
  savePrefs,
} from './storage.js';

import { createTranslator } from './i18n.js';
import { ImageExtractor } from './image-extractor.js';

const MAX_COLORS = 12;
const MIN_COLORS = 2;
const MAX_HISTORY = 50;

let swatchUidCounter = 1;
const nextUid = () => `sw${swatchUidCounter++}`;

const prefs = loadPrefs();
const t = createTranslator(() => prefs.lang);

const state = {
  palette: {
    name: 'Arena & Silicio',
    mode: 'shades',
    baseColor: '#D4A359',
    colors: ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA'],
    lockedColors: [null, null, null, null, null],
  },
  swatchUids: [],
  history: [],
  historyIndex: -1,
  focusedIndex: 0,
  activeTab: 'contrast',
  contrastFilter: 'all',
  selectedPair: { fg: '#F4F1EA', bg: '#121110' },
  roleOffset: 0,
  cvdMode: 'deuteranopia',
  codeLang: 'css',
  tuningIndex: -1,
  library: loadLibrary(),
  deferredInstallPrompt: null,
};

let extractor = null;

const els = {};

function cacheElements() {
  els.nameInput = document.getElementById('palette-name-input');
  els.basePicker = document.getElementById('base-color-picker');
  els.baseHex = document.getElementById('base-hex-input');
  els.eyedropperBtn = document.getElementById('eyedropper-btn');
  els.modeSelect = document.getElementById('mode-select');
  els.generateBtn = document.getElementById('generate-btn');
  els.undoBtn = document.getElementById('undo-btn');
  els.redoBtn = document.getElementById('redo-btn');
  els.addSwatchBtn = document.getElementById('add-swatch-btn');
  els.reverseBtn = document.getElementById('reverse-btn');
  els.lockAllBtn = document.getElementById('lock-all-btn');
  els.formatSelect = document.getElementById('format-select');
  els.exportOpenBtn = document.getElementById('export-open-btn');
  els.libraryOpenBtn = document.getElementById('library-open-btn');
  els.shortcutsOpenBtn = document.getElementById('shortcuts-open-btn');
  els.langToggleBtn = document.getElementById('lang-toggle-btn');
  els.langToggleLabel = document.getElementById('lang-toggle-label');
  els.installBtn = document.getElementById('install-app-btn');
  els.miPopover = document.getElementById('mi-bridge-popover');
  els.miCopyNodeBtn = document.getElementById('mi-copy-node-btn');
  els.miCopyBoxesBtn = document.getElementById('mi-copy-boxes-btn');
  els.miSendLiveBtn = document.getElementById('mi-send-live-btn');
  els.miDownloadJsonBtn = document.getElementById('mi-download-json-btn');

  els.stage = document.getElementById('palette-stage');
  els.contrastMatrix = document.getElementById('contrast-matrix-container');
  els.contrastEmpty = document.getElementById('contrast-empty-msg');
  els.specimen = document.getElementById('contrast-specimen');
  els.specimenMeta = document.getElementById('specimen-pair-meta');
  els.specimenTier = document.getElementById('specimen-tier-chip');

  els.previewRoleStrip = document.getElementById('preview-role-strip');
  els.previewPoster = document.getElementById('preview-poster');
  els.previewUiCard = document.getElementById('preview-ui-card');
  els.previewAutoBtn = document.getElementById('preview-auto-btn');
  els.previewRotateBtn = document.getElementById('preview-rotate-btn');
  els.oklabRibbon = document.getElementById('oklab-ribbon');

  els.cvdOrig = document.getElementById('cvd-strip-original');
  els.cvdSim = document.getElementById('cvd-strip-simulated');
  els.cvdSimLabel = document.getElementById('cvd-sim-label');
  els.cvdStatus = document.getElementById('cvd-status');

  els.extractDropzone = document.getElementById('extract-dropzone');
  els.extractFileInput = document.getElementById('extract-file-input');
  els.extractWorkspace = document.getElementById('extract-workspace');
  els.extractCanvas = document.getElementById('extract-canvas');
  els.extractPins = document.getElementById('extract-pins-layer');
  els.extractPreviewRow = document.getElementById('extract-preview-row');
  els.extractCountSelect = document.getElementById('extract-count-select');
  els.extractApplyBtn = document.getElementById('extract-apply-btn');
  els.extractChangeBtn = document.getElementById('extract-change-btn');

  els.codeOutput = document.getElementById('code-output');
  els.codeCopyBtn = document.getElementById('code-copy-btn');
  els.codeDownloadBtn = document.getElementById('code-download-btn');

  els.tuneDialog = document.getElementById('tune-dialog');
  els.tuneBanner = document.getElementById('tune-swatch-banner');
  els.tuneHexBadge = document.getElementById('tune-swatch-hex-badge');
  els.tuneOklchBadge = document.getElementById('tune-swatch-oklch-badge');
  els.tuneHexInput = document.getElementById('tune-hex-input');
  els.tuneOklchL = document.getElementById('tune-oklch-l');
  els.tuneOklchC = document.getElementById('tune-oklch-c');
  els.tuneHslH = document.getElementById('tune-hsl-h');
  els.tuneHslS = document.getElementById('tune-hsl-s');
  els.tuneHslL = document.getElementById('tune-hsl-l');
  els.outOklchL = document.getElementById('out-oklch-l');
  els.outOklchC = document.getElementById('out-oklch-c');
  els.outHslH = document.getElementById('out-hsl-h');
  els.outHslS = document.getElementById('out-hsl-s');
  els.outHslL = document.getElementById('out-hsl-l');
  els.tuneRampStrip = document.getElementById('tune-ramp-strip');

  els.exportDialog = document.getElementById('export-dialog');
  els.libraryDialog = document.getElementById('library-dialog');
  els.librarySaveForm = document.getElementById('library-save-form');
  els.librarySaveInput = document.getElementById('library-save-input');
  els.librarySavedList = document.getElementById('library-saved-list');
  els.libraryPresetsList = document.getElementById('library-presets-list');
  els.libraryImportText = document.getElementById('library-import-text');
  els.libraryImportBtn = document.getElementById('library-import-btn');
  els.shortcutsDialog = document.getElementById('shortcuts-dialog');

  els.toastRegion = document.getElementById('toast-region');
  els.srAnnouncer = document.getElementById('sr-announcer');
  els.srAlert = document.getElementById('sr-alert');
}

// MWG Top-Layer Dialog Helpers (light-dismiss fallback + exit animations)
let supportsDisplayTransition;
function canTransitionDisplay() {
  if (supportsDisplayTransition !== undefined) return supportsDisplayTransition;
  if (!window.CSS?.supports?.('transition-behavior', 'allow-discrete') || !document.body) {
    return false;
  }
  const probe = document.createElement('div');
  probe.style.cssText = 'transition: display 1s allow-discrete !important; display: block;';
  document.body.appendChild(probe);
  getComputedStyle(probe).display;
  probe.style.display = 'none';
  supportsDisplayTransition = getComputedStyle(probe).display === 'block';
  probe.remove();
  return supportsDisplayTransition;
}

function supportsTopLayerExit() {
  return window.CSS?.supports?.('overlay', 'auto') && canTransitionDisplay();
}

async function closeDialogAnimated(dialog) {
  if (!dialog || !dialog.open) return;
  if (!supportsTopLayerExit()) {
    dialog.setAttribute('data-closing', '');
    const anims = dialog.getAnimations({ subtree: true });
    if (anims.length > 0) {
      await Promise.race([
        Promise.allSettled(anims.map((a) => a.finished)),
        new Promise((r) => setTimeout(r, 400)),
      ]);
    }
    if (!dialog.hasAttribute('data-closing')) return;
    dialog.removeAttribute('data-closing');
  }
  dialog.close();
}

function wireDialog(dialog) {
  if (!dialog) return;
  dialog.addEventListener('cancel', (ev) => {
    ev.preventDefault();
    void closeDialogAnimated(dialog);
  });
  if (!('closedBy' in HTMLDialogElement.prototype)) {
    dialog.addEventListener('click', (event) => {
      if (event.target !== dialog) return;
      const rect = dialog.getBoundingClientRect();
      const inside =
        rect.top <= event.clientY &&
        event.clientY <= rect.top + rect.height &&
        rect.left <= event.clientX &&
        event.clientX <= rect.left + rect.width;
      if (!inside) void closeDialogAnimated(dialog);
    });
  }
}

function showToast(message, isError = false) {
  if (isError && els.srAlert) {
    els.srAlert.textContent = message;
  } else if (els.srAnnouncer) {
    els.srAnnouncer.textContent = message;
  }
  if (!els.toastRegion) return;
  const el = document.createElement('div');
  el.className = isError ? 'toast is-error' : 'toast';
  el.textContent = message;
  els.toastRegion.appendChild(el);
  while (els.toastRegion.children.length > 3) {
    els.toastRegion.firstElementChild.remove();
  }
  setTimeout(() => {
    if (el.isConnected) el.remove();
  }, 2800);
}

async function copyText(text) {
  const str = String(text ?? '');
  if (!str) return false;
  if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
    try {
      await navigator.clipboard.writeText(str);
      return true;
    } catch {
      // fall through
    }
  }
  const ta = document.createElement('textarea');
  ta.value = str;
  ta.setAttribute('readonly', '');
  ta.style.cssText = 'position:fixed;inset-block-start:0;inset-inline-start:-9999px;opacity:0;';
  document.body.appendChild(ta);
  ta.select();
  try {
    return document.execCommand('copy');
  } catch {
    return false;
  } finally {
    ta.remove();
  }
}

function downloadBlob(filename, content, mimeType) {
  const blob =
    content instanceof Blob
      ? content
      : new Blob([content], { type: mimeType || 'text/plain;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

function svgEl(pathMarkup, cls = 'ui-icon') {
  return `<svg class="${cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="square" aria-hidden="true">${pathMarkup}</svg>`;
}

const ICONS = {
  tune: '<path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/>',
  lock: '<rect x="5" y="11" width="14" height="10"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
  unlock: '<rect x="5" y="11" width="14" height="10"/><path d="M8 11V7a4 4 0 0 1 7.6-1.7"/>',
  star: '<path d="m12 3 2.8 5.7 6.2.9-4.5 4.4 1.1 6.2L12 17.3 6.4 20.2l1.1-6.2L3 9.6l6.2-.9Z"/>',
  left: '<path d="m15 18-6-6 6-6"/>',
  right: '<path d="m9 18 6-6-6-6"/>',
  trash: '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  copy: '<rect x="9" y="9" width="11" height="11"/><path d="M5 15H4V4h11v1"/>',
};

function alignUids() {
  while (state.swatchUids.length < state.palette.colors.length) {
    state.swatchUids.push(nextUid());
  }
  if (state.swatchUids.length > state.palette.colors.length) {
    state.swatchUids.length = state.palette.colors.length;
  }
}

function alignLocks() {
  const len = state.palette.colors.length;
  if (!Array.isArray(state.palette.lockedColors)) state.palette.lockedColors = [];
  state.palette.lockedColors = state.palette.colors.map((_, i) =>
    typeof state.palette.lockedColors[i] === 'string' && state.palette.lockedColors[i]
      ? normalizeHex(state.palette.lockedColors[i])
      : null,
  );
  state.palette.lockedColors.length = len;
}

function cloneSnapshot() {
  return {
    name: state.palette.name,
    mode: state.palette.mode,
    baseColor: state.palette.baseColor,
    colors: state.palette.colors.slice(),
    lockedColors: state.palette.lockedColors.slice(),
  };
}

function commitHistory() {
  if (state.historyIndex < state.history.length - 1) {
    state.history = state.history.slice(0, state.historyIndex + 1);
  }
  state.history.push(cloneSnapshot());
  if (state.history.length > MAX_HISTORY) state.history.shift();
  state.historyIndex = state.history.length - 1;
  syncUndoRedo();
  saveCurrentPalette(state.palette);
}

function syncUndoRedo() {
  if (els.undoBtn) els.undoBtn.disabled = state.historyIndex <= 0;
  if (els.redoBtn) els.redoBtn.disabled = state.historyIndex >= state.history.length - 1;
}

function runWithViewTransition(fn) {
  const reduce = window.matchMedia?.('(prefers-reduced-motion: reduce)')?.matches;
  if (!reduce && typeof document.startViewTransition === 'function') {
    document.startViewTransition(fn);
  } else {
    fn();
  }
}

function renderModeOptions() {
  if (!els.modeSelect) return;
  const cur = state.palette.mode;
  els.modeSelect.innerHTML = '';
  MODES.forEach((m) => {
    const opt = document.createElement('option');
    opt.value = m.value;
    opt.textContent = t(m.labelKey);
    if (m.value === cur) opt.selected = true;
    els.modeSelect.appendChild(opt);
  });
}

function applyTranslations() {
  document.documentElement.lang = prefs.lang === 'en' ? 'en' : 'es';
  document.querySelectorAll('[data-i18n]').forEach((el) => {
    el.textContent = t(el.dataset.i18n);
  });
  document.querySelectorAll('[data-i18n-html]').forEach((el) => {
    el.innerHTML = t(el.dataset.i18nHtml);
  });
  document.querySelectorAll('[data-i18n-placeholder]').forEach((el) => {
    el.setAttribute('placeholder', t(el.dataset.i18nPlaceholder));
  });
  if (els.langToggleLabel) {
    els.langToggleLabel.textContent = prefs.lang === 'en' ? 'ES' : 'EN';
  }
  renderModeOptions();
  renderAll();
  renderLibrary();
}

function syncControls() {
  const base = normalizeHex(state.palette.baseColor);
  if (els.nameInput && document.activeElement !== els.nameInput) {
    els.nameInput.value = state.palette.name;
  }
  if (els.basePicker) els.basePicker.value = base.toLowerCase();
  if (els.baseHex && document.activeElement !== els.baseHex) {
    els.baseHex.value = base;
  }
  if (els.modeSelect) els.modeSelect.value = state.palette.mode;
  if (els.formatSelect) els.formatSelect.value = prefs.displayFormat;
  if (els.addSwatchBtn) els.addSwatchBtn.disabled = state.palette.colors.length >= MAX_COLORS;
  if (els.lockAllBtn) {
    const anyLocked = state.palette.lockedColors.some(Boolean);
    els.lockAllBtn.classList.toggle('is-active', anyLocked);
  }
  syncUndoRedo();
}

function flashSwatchCopy(colEl) {
  colEl.querySelectorAll('.swatch-copy-flash').forEach((n) => n.remove());
  const badge = document.createElement('span');
  badge.className = 'swatch-copy-flash';
  badge.textContent = t('toastCopiedHex');
  colEl.appendChild(badge);
  setTimeout(() => badge.remove(), 1150);
}

function renderStage() {
  if (!els.stage) return;
  alignUids();
  alignLocks();
  els.stage.innerHTML = '';

  const colors = state.palette.colors;
  colors.forEach((rawHex, i) => {
    const hex = normalizeHex(rawHex);
    const fg = getContrastTextColor(hex) === '#000000' ? '#121110' : '#F4F1EA';
    const isLocked = Boolean(state.palette.lockedColors[i]);
    const isBase = isBaseSwatchIndex(state.palette, i);

    const col = document.createElement('article');
    col.className = 'swatch-col' + (isLocked ? ' is-locked' : '');
    col.dataset.index = String(i);
    col.style.setProperty('--swatch-bg', hex);
    col.style.setProperty('--swatch-fg', fg);
    col.style.viewTransitionName = `swatch-${state.swatchUids[i]}`;
    col.draggable = true;
    col.setAttribute('aria-label', `${hex}${isBase ? ' (Base)' : ''}${isLocked ? ' (Locked)' : ''}`);

    // Top row: badges & index
    const top = document.createElement('div');
    top.className = 'swatch-top';
    const badges = document.createElement('div');
    badges.className = 'swatch-badges';
    if (isBase) {
      const b = document.createElement('span');
      b.className = 'swatch-badge';
      b.textContent = t('baseBadge');
      badges.appendChild(b);
    }
    if (isLocked) {
      const l = document.createElement('span');
      l.className = 'swatch-badge';
      l.textContent = t('lockedTag');
      badges.appendChild(l);
    }
    const idxTag = document.createElement('span');
    idxTag.className = 'swatch-drag-index';
    idxTag.textContent = String(i + 1).padStart(2, '0');
    top.append(badges, idxTag);

    // Center action rail
    const actions = document.createElement('div');
    actions.className = 'swatch-actions';

    const makeBtn = (iconHtml, label, onClick, { disabled = false, active = false } = {}) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'swatch-action-btn' + (active ? ' is-active' : '');
      b.title = label;
      b.setAttribute('aria-label', `${label} (${hex})`);
      b.disabled = disabled;
      b.innerHTML = svgEl(iconHtml);
      b.addEventListener('click', (ev) => {
        ev.stopPropagation();
        state.focusedIndex = i;
        onClick(ev);
      });
      return b;
    };

    const lockBtn = makeBtn(
      isLocked ? ICONS.lock : ICONS.unlock,
      isLocked ? t('unlockBtn') : t('lockBtn'),
      () => toggleLock(i),
      { active: isLocked },
    );
    const tuneBtn = makeBtn(ICONS.tune, t('tuneBtn'), () => openTuneDialog(i));
    const baseBtn = makeBtn(ICONS.star, t('setBaseBtn'), () => setBaseColor(hex), { active: isBase });
    const copyBtn = makeBtn(ICONS.copy, t('copyHexBtn'), async () => {
      const ok = await copyText(hex);
      if (ok) flashSwatchCopy(col);
      else showToast(t('toastCopyFail'), true);
    });
    const moveRow = document.createElement('div');
    moveRow.className = 'swatch-action-row';
    moveRow.append(
      makeBtn(ICONS.left, t('moveLeft'), () => moveSwatch(i, i - 1), { disabled: i === 0 }),
      makeBtn(ICONS.right, t('moveRight'), () => moveSwatch(i, i + 1), { disabled: i === colors.length - 1 }),
    );
    const removeBtn = makeBtn(ICONS.trash, t('removeBtn'), () => removeSwatch(i), {
      disabled: colors.length <= MIN_COLORS,
    });

    actions.append(lockBtn, tuneBtn, baseBtn, copyBtn, moveRow, removeBtn);

    // Bottom readout
    const meta = document.createElement('div');
    meta.className = 'swatch-meta';

    const hexBtn = document.createElement('button');
    hexBtn.type = 'button';
    hexBtn.className = 'swatch-hex-btn';
    hexBtn.textContent = hex;
    hexBtn.title = t('copyHexBtn');
    hexBtn.addEventListener('click', async (ev) => {
      ev.stopPropagation();
      state.focusedIndex = i;
      const ok = await copyText(hex);
      if (ok) {
        flashSwatchCopy(col);
        showToast(`${hex} · ${t('toastCopiedHex')}`);
      } else {
        showToast(t('toastCopyFail'), true);
      }
    });

    const sub = document.createElement('div');
    sub.className = 'swatch-subval';
    sub.textContent =
      prefs.displayFormat === 'hex'
        ? `OKLCH ${formatOklch(hex)}`
        : `${prefs.displayFormat.toUpperCase()} ${formatColorValue(hex, prefs.displayFormat)}`;

    const darkRatio = wcagContrast(hex, '#121110');
    const lightRatio = wcagContrast(hex, '#F4F1EA');
    const darkTier = wcagTier(darkRatio);
    const lightTier = wcagTier(lightRatio);

    const wcagRow = document.createElement('div');
    wcagRow.className = 'swatch-wcag-row';
    const dPill = document.createElement('span');
    dPill.className = 'swatch-wcag-pill';
    dPill.textContent = `● ${darkRatio.toFixed(1)} ${darkTier.tier}`;
    dPill.title = `${t('contrastDarkCol')} #121110: ${darkRatio.toFixed(2)}:1`;
    const lPill = document.createElement('span');
    lPill.className = 'swatch-wcag-pill';
    lPill.textContent = `○ ${lightRatio.toFixed(1)} ${lightTier.tier}`;
    lPill.title = `${t('contrastLightCol')} #F4F1EA: ${lightRatio.toFixed(2)}:1`;
    wcagRow.append(dPill, lPill);

    meta.append(hexBtn, sub, wcagRow);
    col.append(top, actions, meta);

    // Click column background to copy HEX
    col.addEventListener('click', async (ev) => {
      if (ev.target.closest('button')) return;
      state.focusedIndex = i;
      const ok = await copyText(hex);
      if (ok) flashSwatchCopy(col);
      else showToast(t('toastCopyFail'), true);
    });

    col.addEventListener('pointerenter', () => {
      state.focusedIndex = i;
    });

    // HTML5 drag & drop reorder
    col.addEventListener('dragstart', (ev) => {
      if (!ev.dataTransfer) return;
      ev.dataTransfer.setData('text/moodtone-index', String(i));
      ev.dataTransfer.effectAllowed = 'move';
      col.classList.add('is-dragging');
    });
    col.addEventListener('dragend', () => {
      col.classList.remove('is-dragging');
      els.stage.querySelectorAll('.is-drop-target').forEach((n) => n.classList.remove('is-drop-target'));
    });
    col.addEventListener('dragover', (ev) => {
      ev.preventDefault();
      if (ev.dataTransfer) ev.dataTransfer.dropEffect = 'move';
      col.classList.add('is-drop-target');
    });
    col.addEventListener('dragleave', () => {
      col.classList.remove('is-drop-target');
    });
    col.addEventListener('drop', (ev) => {
      ev.preventDefault();
      col.classList.remove('is-drop-target');
      const from = parseInt(ev.dataTransfer?.getData('text/moodtone-index') || '', 10);
      if (!Number.isNaN(from) && from !== i) moveSwatch(from, i);
    });

    els.stage.appendChild(col);

    // Seam midpoint insert button
    if (i < colors.length - 1 && colors.length < MAX_COLORS) {
      const seam = document.createElement('div');
      seam.className = 'swatch-seam';
      const seamBtn = document.createElement('button');
      seamBtn.type = 'button';
      seamBtn.className = 'swatch-seam-btn';
      seamBtn.title = t('insertMidTitle');
      seamBtn.setAttribute('aria-label', `${t('insertMidTitle')} (${i + 1}-${i + 2})`);
      seamBtn.innerHTML = svgEl(ICONS.plus, 'ui-icon ui-icon--sm');
      seamBtn.addEventListener('click', (ev) => {
        ev.stopPropagation();
        insertMidpoint(i);
      });
      seam.appendChild(seamBtn);
      els.stage.appendChild(seam);
    }
  });
}

function renderContrastMatrix() {
  if (!els.contrastMatrix) return;
  const colors = state.palette.colors.map((c) => normalizeHex(c));
  const cols = ['#121110', '#F4F1EA', ...colors];
  let passingCount = 0;

  const table = document.createElement('table');
  table.className = 'wcag-table';

  const thead = document.createElement('thead');
  const headRow = document.createElement('tr');
  const corner = document.createElement('th');
  corner.textContent = 'FG \\ BG';
  headRow.appendChild(corner);
  cols.forEach((bg, idx) => {
    const th = document.createElement('th');
    const dot = document.createElement('span');
    dot.className = 'wcag-head-swatch';
    dot.style.backgroundColor = bg;
    th.append(
      dot,
      document.createTextNode(idx === 0 ? t('contrastDarkCol') : idx === 1 ? t('contrastLightCol') : bg),
    );
    headRow.appendChild(th);
  });
  thead.appendChild(headRow);
  table.appendChild(thead);

  const tbody = document.createElement('tbody');
  colors.forEach((fg) => {
    const tr = document.createElement('tr');
    const rowTh = document.createElement('th');
    const dot = document.createElement('span');
    dot.className = 'wcag-head-swatch';
    dot.style.backgroundColor = fg;
    rowTh.append(dot, document.createTextNode(fg));
    tr.appendChild(rowTh);

    cols.forEach((bg) => {
      const td = document.createElement('td');
      if (fg.toLowerCase() === bg.toLowerCase()) {
        td.className = 'wcag-diag';
        td.textContent = '—';
        tr.appendChild(td);
        return;
      }
      const ratio = wcagContrast(fg, bg);
      const info = wcagTier(ratio);
      if (info.passNormal) passingCount += 1;

      const btn = document.createElement('button');
      btn.type = 'button';
      const isSelected = state.selectedPair.fg === fg && state.selectedPair.bg === bg;
      const dimmed = state.contrastFilter === 'pass' && !info.passNormal;
      btn.className =
        'wcag-cell-btn' +
        (isSelected ? ' is-selected' : '') +
        (dimmed ? ' is-dimmed' : '');
      btn.style.backgroundColor = bg;
      btn.style.color = fg;
      btn.setAttribute('aria-label', `${fg} on ${bg}: ${ratio.toFixed(2)}:1 ${info.tier}`);

      const rEl = document.createElement('span');
      rEl.className = 'wcag-cell-ratio';
      rEl.textContent = ratio.toFixed(1);
      const tEl = document.createElement('span');
      tEl.className = 'wcag-cell-tier';
      tEl.textContent = info.tier;
      btn.append(rEl, tEl);
      btn.addEventListener('click', () => {
        state.selectedPair = { fg, bg };
        renderContrastMatrix();
      });
      td.appendChild(btn);
      tr.appendChild(td);
    });
    tbody.appendChild(tr);
  });
  table.appendChild(tbody);

  els.contrastMatrix.innerHTML = '';
  els.contrastMatrix.appendChild(table);
  if (els.contrastEmpty) {
    els.contrastEmpty.hidden = !(state.contrastFilter === 'pass' && passingCount === 0);
  }

  // Sync live specimen
  if (els.specimen) {
    const { fg, bg } = state.selectedPair;
    const ratio = wcagContrast(fg, bg);
    const info = wcagTier(ratio);
    els.specimen.style.setProperty('--spec-bg', bg);
    els.specimen.style.setProperty('--spec-fg', fg);
    if (els.specimenMeta) {
      els.specimenMeta.textContent = `${fg} / ${bg} · ${ratio.toFixed(2)}:1 · ${info.tier}`;
    }
    if (els.specimenTier) {
      els.specimenTier.textContent = info.tier;
    }
  }
}

function resolvePreviewRoles() {
  const colors = state.palette.colors.map((c) => normalizeHex(c));
  const sorted = colors
    .map((hex) => ({ hex, l: hexToOklch(hex).l, c: hexToOklch(hex).c }))
    .sort((a, b) => a.l - b.l);
  const rotated = sorted.slice();
  if (state.roleOffset > 0 && rotated.length > 0) {
    const shift = state.roleOffset % rotated.length;
    for (let s = 0; s < shift; s++) rotated.push(rotated.shift());
  }
  const bg = rotated[0]?.hex || '#121110';
  const surface = rotated[Math.min(1, rotated.length - 1)]?.hex || '#24201B';
  const inkCandidate = rotated[rotated.length - 1]?.hex || '#F4F1EA';
  const ink = wcagContrast(inkCandidate, bg) >= 4.5 ? inkCandidate : (getContrastTextColor(bg) === '#000000' ? '#121110' : '#F4F1EA');
  const chromaRanked = [...rotated].sort((a, b) => b.c - a.c);
  const accent = chromaRanked[0]?.hex || '#D4A359';
  const secondary = chromaRanked.find((x) => x.hex !== accent)?.hex || rotated[Math.min(2, rotated.length - 1)]?.hex || '#2589BD';
  const onAccent = getContrastTextColor(accent) === '#000000' ? '#121110' : '#F4F1EA';
  return { bg, surface, accent, secondary, ink, onAccent };
}

function renderPreview() {
  const roles = resolvePreviewRoles();
  const defs = [
    { key: 'roleBg', hex: roles.bg },
    { key: 'roleSurface', hex: roles.surface },
    { key: 'roleAccent', hex: roles.accent },
    { key: 'roleSecondary', hex: roles.secondary },
    { key: 'roleInk', hex: roles.ink },
  ];
  if (els.previewRoleStrip) {
    els.previewRoleStrip.innerHTML = '';
    defs.forEach((d) => {
      const chip = document.createElement('div');
      chip.className = 'role-chip';
      const dot = document.createElement('span');
      dot.className = 'role-dot';
      dot.style.backgroundColor = d.hex;
      const copy = document.createElement('div');
      copy.className = 'role-copy';
      const sm = document.createElement('small');
      sm.textContent = t(d.key);
      const st = document.createElement('strong');
      st.textContent = d.hex;
      copy.append(sm, st);
      chip.append(dot, copy);
      els.previewRoleStrip.appendChild(chip);
    });
  }

  [els.previewPoster, els.previewUiCard].forEach((node) => {
    if (!node) return;
    node.style.setProperty('--pv-bg', roles.bg);
    node.style.setProperty('--pv-surface', roles.surface);
    node.style.setProperty('--pv-accent', roles.accent);
    node.style.setProperty('--pv-secondary', roles.secondary);
    node.style.setProperty('--pv-ink', roles.ink);
    node.style.setProperty('--pv-on-accent', roles.onAccent);
  });

  if (els.oklabRibbon) {
    const stops = state.palette.colors.map((c) => normalizeHex(c)).join(', ');
    els.oklabRibbon.style.background = `linear-gradient(to right var(--in-oklab), ${stops})`;
  }
}

function renderCvd() {
  if (!els.cvdOrig || !els.cvdSim) return;
  const colors = state.palette.colors.map((c) => normalizeHex(c));
  const fillStrip = (host, list) => {
    host.innerHTML = '';
    list.forEach((hex) => {
      const block = document.createElement('div');
      block.className = 'cvd-block';
      block.style.backgroundColor = hex;
      block.style.color = getContrastTextColor(hex) === '#000000' ? '#121110' : '#F4F1EA';
      block.textContent = hex;
      host.appendChild(block);
    });
  };
  const simulated = colors.map((c) => simulateCvd(c, state.cvdMode));
  fillStrip(els.cvdOrig, colors);
  fillStrip(els.cvdSim, simulated);
  if (els.cvdSimLabel) {
    els.cvdSimLabel.textContent = `${t('cvdSimulatedLabel')} · ${state.cvdMode.toUpperCase()}`;
  }
  if (els.cvdStatus) {
    const collisions = findCvdCollisions(colors, state.cvdMode);
    if (collisions.length > 0) {
      els.cvdStatus.classList.add('has-warning');
      const labels = collisions.slice(0, 5).map((p) => `#${p.a + 1} / #${p.b + 1}`);
      els.cvdStatus.textContent = `${t('cvdIssuesPrefix')} ${labels.join(', ')}.`;
    } else {
      els.cvdStatus.classList.remove('has-warning');
      els.cvdStatus.textContent = t('cvdNoIssues');
    }
  }
}

function getCodeSnippet() {
  const { colors, name } = state.palette;
  switch (state.codeLang) {
    case 'tailwind':
      return { text: buildTailwindV4Tokens(colors, name), ext: 'css', mime: 'text/css;charset=utf-8' };
    case 'w3c':
      return { text: buildW3cTokensJson(colors, name), ext: 'json', mime: 'application/json;charset=utf-8' };
    case 'scss':
      return { text: buildScssTokens(colors, name), ext: 'scss', mime: 'text/x-scss;charset=utf-8' };
    case 'moodinfinite':
      return {
        text: JSON.stringify(buildMoodinfiniteClipboardPayload(state.palette, { as: 'node' }), null, 2),
        ext: 'moodtone.json',
        mime: 'application/json;charset=utf-8',
      };
    default:
      return { text: buildCssTokens(colors, name), ext: 'css', mime: 'text/css;charset=utf-8' };
  }
}

function renderCode() {
  if (!els.codeOutput) return;
  els.codeOutput.textContent = getCodeSnippet().text;
}

function renderAll() {
  syncControls();
  renderStage();
  renderContrastMatrix();
  renderPreview();
  renderCvd();
  renderCode();
}

// Mutations
function regenerateFromBase(announce = false) {
  const locks = state.palette.lockedColors.slice();
  const prev = state.palette.colors.slice();
  const generated = generatePalette(state.palette.baseColor, state.palette.mode, locks);
  for (let i = generated.length; i < prev.length; i++) {
    generated.push(locks[i] || prev[i]);
  }
  runWithViewTransition(() => {
    state.palette.colors = generated.map((c) => normalizeHex(c));
    alignLocks();
    renderAll();
  });
  commitHistory();
  if (announce) showToast(t('toastGenerated'));
}

function randomizePalette() {
  const randomHex = '#' + Math.floor(Math.random() * 16777215).toString(16).padStart(6, '0').toUpperCase();
  state.palette.baseColor = randomHex;
  regenerateFromBase(true);
}

function setBaseColor(hex) {
  if (!parseHexColor(hex)) return;
  state.palette.baseColor = normalizeHex(hex);
  regenerateFromBase(false);
  showToast(t('toastBaseSet'));
}

function toggleLock(index) {
  if (index < 0 || index >= state.palette.colors.length) return;
  const hex = normalizeHex(state.palette.colors[index]);
  state.palette.lockedColors[index] = state.palette.lockedColors[index] ? null : hex;
  commitHistory();
  renderAll();
  showToast(state.palette.lockedColors[index] ? t('toastLocked') : t('toastUnlocked'));
}

function toggleAllLocks() {
  const anyLocked = state.palette.lockedColors.some(Boolean);
  state.palette.lockedColors = anyLocked
    ? state.palette.colors.map(() => null)
    : state.palette.colors.map((c) => normalizeHex(c));
  commitHistory();
  renderAll();
  showToast(anyLocked ? t('toastAllUnlocked') : t('toastAllLocked'));
}

function addSwatch() {
  if (state.palette.colors.length >= MAX_COLORS) {
    showToast(t('toastMaxColors'), true);
    return;
  }
  const last = state.palette.colors[state.palette.colors.length - 1] || state.palette.baseColor;
  const hsl = hexToHsl(last);
  const nextHex = normalizeHex(hslToHex((hsl.h + 28) % 360, Math.max(40, hsl.s), hsl.l));
  runWithViewTransition(() => {
    state.palette.colors.push(nextHex);
    state.palette.lockedColors.push(null);
    state.swatchUids.push(nextUid());
    renderAll();
  });
  commitHistory();
}

function insertMidpoint(index) {
  if (state.palette.colors.length >= MAX_COLORS) {
    showToast(t('toastMaxColors'), true);
    return;
  }
  const a = state.palette.colors[index];
  const b = state.palette.colors[index + 1];
  const mid = interpolateOklabHex(a, b, 0.5);
  runWithViewTransition(() => {
    state.palette.colors.splice(index + 1, 0, mid);
    state.palette.lockedColors.splice(index + 1, 0, null);
    state.swatchUids.splice(index + 1, 0, nextUid());
    renderAll();
  });
  commitHistory();
  showToast(t('toastMidInserted'));
}

function removeSwatch(index) {
  if (state.palette.colors.length <= MIN_COLORS) {
    showToast(t('toastMinColors'), true);
    return;
  }
  runWithViewTransition(() => {
    state.palette.colors.splice(index, 1);
    state.palette.lockedColors.splice(index, 1);
    state.swatchUids.splice(index, 1);
    state.focusedIndex = Math.min(state.palette.colors.length - 1, Math.max(0, state.focusedIndex));
    renderAll();
  });
  commitHistory();
}

function moveSwatch(from, to) {
  const len = state.palette.colors.length;
  if (from === to || from < 0 || to < 0 || from >= len || to >= len) return;
  runWithViewTransition(() => {
    const [c] = state.palette.colors.splice(from, 1);
    const [l] = state.palette.lockedColors.splice(from, 1);
    const [u] = state.swatchUids.splice(from, 1);
    state.palette.colors.splice(to, 0, c);
    state.palette.lockedColors.splice(to, 0, l || null);
    state.swatchUids.splice(to, 0, u);
    state.focusedIndex = to;
    renderAll();
  });
  commitHistory();
}

function reversePalette() {
  runWithViewTransition(() => {
    state.palette.colors.reverse();
    state.palette.lockedColors.reverse();
    state.swatchUids.reverse();
    renderAll();
  });
  commitHistory();
  showToast(t('toastReversed'));
}

function applyPaletteObject(next, toastMsg = '') {
  if (!next || !Array.isArray(next.colors) || next.colors.length < MIN_COLORS) return;
  runWithViewTransition(() => {
    state.palette = {
      name: next.name || state.palette.name || 'Moodtone Palette',
      mode: VALID_MODES.has(next.mode) ? next.mode : state.palette.mode,
      baseColor: normalizeHex(next.baseColor || next.colors[0]),
      colors: next.colors.slice(0, MAX_COLORS).map((c) => normalizeHex(c)),
      lockedColors: Array.isArray(next.lockedColors)
        ? next.lockedColors.slice(0, MAX_COLORS).map((l) => (l && parseHexColor(l) ? normalizeHex(l) : null))
        : next.colors.slice(0, MAX_COLORS).map(() => null),
    };
    state.swatchUids = state.palette.colors.map(() => nextUid());
    alignLocks();
    state.selectedPair = {
      fg: normalizeHex(state.palette.colors[state.palette.colors.length - 1]),
      bg: normalizeHex(state.palette.colors[0]),
    };
    renderAll();
  });
  commitHistory();
  if (toastMsg) showToast(toastMsg);
}

function stepHistory(delta) {
  const next = state.historyIndex + delta;
  if (next < 0 || next >= state.history.length) return;
  state.historyIndex = next;
  const snap = state.history[next];
  runWithViewTransition(() => {
    state.palette = {
      name: snap.name,
      mode: snap.mode,
      baseColor: snap.baseColor,
      colors: snap.colors.slice(),
      lockedColors: snap.lockedColors.slice(),
    };
    alignUids();
    renderAll();
  });
  saveCurrentPalette(state.palette);
}

// Fine-Tune Swatch Inspector
function syncTuneDialog(hex) {
  const norm = normalizeHex(hex);
  const fg = getContrastTextColor(norm) === '#000000' ? '#121110' : '#F4F1EA';
  const oklch = hexToOklch(norm);
  const hsl = hexToHsl(norm);

  if (els.tuneBanner) {
    els.tuneBanner.style.backgroundColor = norm;
    els.tuneBanner.style.color = fg;
  }
  if (els.tuneHexBadge) els.tuneHexBadge.textContent = norm;
  if (els.tuneOklchBadge) els.tuneOklchBadge.textContent = `OKLCH ${formatOklch(norm)}`;
  if (els.tuneHexInput && document.activeElement !== els.tuneHexInput) els.tuneHexInput.value = norm;
  if (els.tuneOklchL) els.tuneOklchL.value = String(Math.round(oklch.l * 100));
  if (els.outOklchL) els.outOklchL.textContent = `${Math.round(oklch.l * 100)}%`;
  if (els.tuneOklchC) els.tuneOklchC.value = String(oklch.c);
  if (els.outOklchC) els.outOklchC.textContent = oklch.c.toFixed(3);
  if (els.tuneHslH) els.tuneHslH.value = String(hsl.h);
  if (els.outHslH) els.outHslH.textContent = `${hsl.h}°`;
  if (els.tuneHslS) els.tuneHslS.value = String(hsl.s);
  if (els.outHslS) els.outHslS.textContent = `${hsl.s}%`;
  if (els.tuneHslL) els.tuneHslL.value = String(hsl.l);
  if (els.outHslL) els.outHslL.textContent = `${hsl.l}%`;

  if (els.tuneRampStrip) {
    els.tuneRampStrip.innerHTML = '';
    generateTonalRamp(norm, 9).forEach((stepHex) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'tune-ramp-btn';
      b.style.backgroundColor = stepHex;
      b.title = stepHex;
      b.setAttribute('aria-label', stepHex);
      b.addEventListener('click', () => {
        applyTunedHex(stepHex, true);
      });
      els.tuneRampStrip.appendChild(b);
    });
  }
}

function openTuneDialog(index) {
  state.tuningIndex = index;
  syncTuneDialog(state.palette.colors[index]);
  els.tuneDialog?.showModal();
}

function applyTunedHex(hex, commit = false) {
  if (state.tuningIndex < 0 || state.tuningIndex >= state.palette.colors.length) return;
  const norm = normalizeHex(hex);
  state.palette.colors[state.tuningIndex] = norm;
  if (state.palette.lockedColors[state.tuningIndex]) {
    state.palette.lockedColors[state.tuningIndex] = norm;
  }
  syncTuneDialog(norm);
  renderAll();
  if (commit) commitHistory();
}

// Library & Presets
function buildPaletteCard(entry, { isSaved = false } = {}) {
  const card = document.createElement('div');
  card.className = 'palette-card';

  const strip = document.createElement('div');
  strip.className = 'palette-card-strip';
  entry.colors.forEach((hex) => {
    const s = document.createElement('span');
    s.style.backgroundColor = hex;
    strip.appendChild(s);
  });

  const body = document.createElement('div');
  body.className = 'palette-card-body';

  const meta = document.createElement('div');
  meta.className = 'palette-card-meta';
  const title = document.createElement('strong');
  title.textContent = entry.name || 'Moodtone';
  const tag = document.createElement('small');
  tag.textContent = entry.tag || entry.mode || 'PALETTE';
  meta.append(title, tag);

  const actions = document.createElement('div');
  actions.className = 'palette-card-actions';

  const loadBtn = document.createElement('button');
  loadBtn.type = 'button';
  loadBtn.className = 'mini-text-btn';
  loadBtn.textContent = t('libraryLoad');
  loadBtn.addEventListener('click', () => {
    applyPaletteObject(entry, isSaved ? t('toastLoaded') : t('toastPresetApplied'));
    void closeDialogAnimated(els.libraryDialog);
  });
  actions.appendChild(loadBtn);

  if (isSaved) {
    const delBtn = document.createElement('button');
    delBtn.type = 'button';
    delBtn.className = 'mini-text-btn mini-text-btn--danger';
    delBtn.textContent = t('libraryDelete');
    delBtn.addEventListener('click', () => {
      state.library = state.library.filter((it) => it.id !== entry.id);
      saveLibrary(state.library);
      renderLibrary();
      showToast(t('toastDeleted'));
    });
    actions.appendChild(delBtn);
  }

  body.append(meta, actions);
  card.append(strip, body);
  return card;
}

function renderLibrary() {
  if (els.librarySavedList) {
    els.librarySavedList.innerHTML = '';
    if (!state.library.length) {
      const p = document.createElement('p');
      p.className = 'library-empty';
      p.textContent = t('libraryEmpty');
      els.librarySavedList.appendChild(p);
    } else {
      state.library.forEach((entry) => {
        els.librarySavedList.appendChild(buildPaletteCard(entry, { isSaved: true }));
      });
    }
  }
  if (els.libraryPresetsList) {
    els.libraryPresetsList.innerHTML = '';
    CURATED_PRESETS.forEach((preset) => {
      els.libraryPresetsList.appendChild(buildPaletteCard(preset, { isSaved: false }));
    });
  }
}

// Exporters & Moodinfinite Bridge Actions
function hideMiPopover() {
  try {
    els.miPopover?.hidePopover?.();
  } catch {
    // ignore if already closed
  }
}

async function copyMoodinfinite(as = 'node') {
  hideMiPopover();
  const payload = buildMoodinfiniteClipboardPayload(state.palette, { as });
  if (!payload) return;
  const ok = await copyText(JSON.stringify(payload));
  showToast(
    ok ? (as === 'swatches' ? t('toastCopiedMiBoxes') : t('toastCopiedMiNode')) : t('toastCopyFail'),
    !ok,
  );
}

async function sendToMoodinfinite() {
  hideMiPopover();
  const res = await sendLiveToMoodinfinite(state.palette, { as: 'node' });
  if (res.delivered === 'channel') {
    showToast(t('toastSentChannel'));
  } else if (res.delivered === 'url') {
    showToast(t('toastSentUrl'));
  }
}

function handleExport(kind) {
  const slug = slugifyName(state.palette.name);
  switch (kind) {
    case 'png-specimen': {
      const canvas = renderPalettePngCanvas(state.palette, { variant: 'specimen' });
      canvas.toBlob((blob) => {
        if (blob) {
          downloadBlob(`${slug}-specimen.png`, blob, 'image/png');
          showToast(t('toastFileDownloaded'));
        }
      }, 'image/png');
      break;
    }
    case 'png-strip': {
      const canvas = renderPalettePngCanvas(state.palette, { variant: 'strip' });
      canvas.toBlob((blob) => {
        if (blob) {
          downloadBlob(`${slug}-strip.png`, blob, 'image/png');
          showToast(t('toastFileDownloaded'));
        }
      }, 'image/png');
      break;
    }
    case 'svg':
      downloadBlob(`${slug}.svg`, buildSvgSwatchCard(state.palette), 'image/svg+xml;charset=utf-8');
      showToast(t('toastFileDownloaded'));
      break;
    case 'ase':
      downloadBlob(
        `${slug}.ase`,
        buildAseBinary(state.palette.colors),
        'application/octet-stream',
      );
      showToast(t('toastFileDownloaded'));
      break;
    case 'tailwind':
      downloadBlob(`${slug}-tailwind.css`, buildTailwindV4Tokens(state.palette.colors, slug), 'text/css;charset=utf-8');
      showToast(t('toastFileDownloaded'));
      break;
    case 'w3c':
      downloadBlob(`${slug}-tokens.json`, buildW3cTokensJson(state.palette.colors, slug), 'application/json;charset=utf-8');
      showToast(t('toastFileDownloaded'));
      break;
    case 'moodtone':
      downloadBlob(
        `${slug}.moodtone.json`,
        JSON.stringify(buildMoodtoneFilePayload(state.palette), null, 2),
        'application/json;charset=utf-8',
      );
      showToast(t('toastFileDownloaded'));
      break;
    default:
      break;
  }
}

function activateTab(tabId) {
  state.activeTab = tabId;
  document.querySelectorAll('.wb-tab').forEach((btn) => {
    const active = btn.dataset.tab === tabId;
    btn.classList.toggle('is-active', active);
    btn.setAttribute('aria-selected', String(active));
  });
  document.querySelectorAll('.wb-panel').forEach((panel) => {
    panel.hidden = panel.id !== `panel-${tabId}`;
  });
}

function bindEvents() {
  els.nameInput?.addEventListener('input', (ev) => {
    state.palette.name = ev.target.value;
    saveCurrentPalette(state.palette);
    renderCode();
  });

  els.basePicker?.addEventListener('input', (ev) => {
    state.palette.baseColor = normalizeHex(ev.target.value);
    if (els.baseHex) els.baseHex.value = state.palette.baseColor;
    const locks = state.palette.lockedColors.slice();
    const prev = state.palette.colors.slice();
    const generated = generatePalette(state.palette.baseColor, state.palette.mode, locks);
    for (let i = generated.length; i < prev.length; i++) generated.push(locks[i] || prev[i]);
    state.palette.colors = generated.map((c) => normalizeHex(c));
    alignLocks();
    renderAll();
  });
  els.basePicker?.addEventListener('change', () => commitHistory());

  els.baseHex?.addEventListener('change', (ev) => {
    if (parseHexColor(ev.target.value)) {
      setBaseColor(ev.target.value);
    } else {
      ev.target.value = normalizeHex(state.palette.baseColor);
    }
  });

  if (typeof window.EyeDropper === 'function' && els.eyedropperBtn) {
    els.eyedropperBtn.hidden = false;
    els.eyedropperBtn.addEventListener('click', async () => {
      try {
        const dropper = new window.EyeDropper();
        const res = await dropper.open();
        if (res?.sRGBHex) setBaseColor(res.sRGBHex);
      } catch {
        // user cancelled
      }
    });
  }

  els.modeSelect?.addEventListener('change', (ev) => {
    state.palette.mode = ev.target.value;
    regenerateFromBase(false);
  });

  els.formatSelect?.addEventListener('change', (ev) => {
    prefs.displayFormat = ev.target.value;
    savePrefs(prefs);
    renderStage();
  });

  els.generateBtn?.addEventListener('click', () => randomizePalette());
  els.undoBtn?.addEventListener('click', () => stepHistory(-1));
  els.redoBtn?.addEventListener('click', () => stepHistory(1));
  els.addSwatchBtn?.addEventListener('click', () => addSwatch());
  els.reverseBtn?.addEventListener('click', () => reversePalette());
  els.lockAllBtn?.addEventListener('click', () => toggleAllLocks());

  els.miCopyNodeBtn?.addEventListener('click', () => void copyMoodinfinite('node'));
  els.miCopyBoxesBtn?.addEventListener('click', () => void copyMoodinfinite('swatches'));
  els.miSendLiveBtn?.addEventListener('click', () => void sendToMoodinfinite());
  els.miDownloadJsonBtn?.addEventListener('click', () => {
    hideMiPopover();
    handleExport('moodtone');
  });

  els.exportOpenBtn?.addEventListener('click', () => els.exportDialog?.showModal());
  els.libraryOpenBtn?.addEventListener('click', () => {
    renderLibrary();
    els.libraryDialog?.showModal();
  });
  els.shortcutsOpenBtn?.addEventListener('click', () => els.shortcutsDialog?.showModal());

  els.langToggleBtn?.addEventListener('click', () => {
    prefs.lang = prefs.lang === 'en' ? 'es' : 'en';
    savePrefs(prefs);
    applyTranslations();
  });

  document.querySelectorAll('[data-dialog-close]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const dlg = document.getElementById(btn.dataset.dialogClose);
      void closeDialogAnimated(dlg);
    });
  });

  [els.tuneDialog, els.exportDialog, els.libraryDialog, els.shortcutsDialog].forEach(wireDialog);

  // Sync URL hash for shareable quick reload (no spam)
  els.tuneDialog?.addEventListener('close', () => {
    state.tuningIndex = -1;
  });

  // Tune sliders
  els.tuneHexInput?.addEventListener('change', (ev) => {
    if (parseHexColor(ev.target.value)) applyTunedHex(ev.target.value, true);
  });
  const handleOklchInput = (commit) => {
    const cur = hexToOklch(state.palette.colors[state.tuningIndex] || '#D4A359');
    const l = Number(els.tuneOklchL.value) / 100;
    const c = Number(els.tuneOklchC.value);
    applyTunedHex(oklchToHex(l, c, cur.h), commit);
  };
  els.tuneOklchL?.addEventListener('input', () => handleOklchInput(false));
  els.tuneOklchL?.addEventListener('change', () => handleOklchInput(true));
  els.tuneOklchC?.addEventListener('input', () => handleOklchInput(false));
  els.tuneOklchC?.addEventListener('change', () => handleOklchInput(true));

  const handleHslInput = (commit) => {
    const h = Number(els.tuneHslH.value);
    const s = Number(els.tuneHslS.value);
    const l = Number(els.tuneHslL.value);
    applyTunedHex(hslToHex(h, s, l), commit);
  };
  [els.tuneHslH, els.tuneHslS, els.tuneHslL].forEach((sl) => {
    sl?.addEventListener('input', () => handleHslInput(false));
    sl?.addEventListener('change', () => handleHslInput(true));
  });

  // Export dialog actions
  document.querySelectorAll('[data-export]').forEach((btn) => {
    btn.addEventListener('click', () => handleExport(btn.dataset.export));
  });
  document.querySelectorAll('[data-export-copy]').forEach((btn) => {
    btn.addEventListener('click', async () => {
      const kind = btn.dataset.exportCopy;
      if (kind === 'mi-node') {
        await copyMoodinfinite('node');
      } else if (kind === 'css') {
        const ok = await copyText(buildCssTokens(state.palette.colors, state.palette.name));
        showToast(ok ? t('toastCopiedCss') : t('toastCopyFail'), !ok);
      } else {
        const ok = await copyText(state.palette.colors.map((c) => normalizeHex(c)).join(', '));
        showToast(ok ? t('toastCopiedList') : t('toastCopyFail'), !ok);
      }
    });
  });

  // Library actions
  els.librarySaveForm?.addEventListener('submit', (ev) => {
    ev.preventDefault();
    const label = (els.librarySaveInput?.value || state.palette.name || 'Moodtone').trim().slice(0, 80);
    const entry = {
      id: `lib_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
      name: label,
      mode: state.palette.mode,
      baseColor: state.palette.baseColor,
      colors: state.palette.colors.slice(),
      lockedColors: state.palette.lockedColors.slice(),
      savedAt: new Date().toISOString(),
    };
    state.library.unshift(entry);
    saveLibrary(state.library);
    if (els.librarySaveInput) els.librarySaveInput.value = '';
    renderLibrary();
    showToast(t('toastSaved'));
  });

  els.libraryImportBtn?.addEventListener('click', () => {
    const parsed = parseIncomingPaletteText(els.libraryImportText?.value || '');
    if (!parsed) {
      showToast(t('toastImportError'), true);
      return;
    }
    applyPaletteObject(parsed, t('toastImported'));
    if (els.libraryImportText) els.libraryImportText.value = '';
    void closeDialogAnimated(els.libraryDialog);
  });

  // Workbench tabs
  document.querySelectorAll('.wb-tab').forEach((btn) => {
    btn.addEventListener('click', () => activateTab(btn.dataset.tab));
  });

  // Contrast filter
  document.querySelectorAll('[data-contrast-filter]').forEach((btn) => {
    btn.addEventListener('click', () => {
      state.contrastFilter = btn.dataset.contrastFilter;
      document.querySelectorAll('[data-contrast-filter]').forEach((other) => {
        const active = other === btn;
        other.classList.toggle('is-active', active);
        other.setAttribute('aria-pressed', String(active));
      });
      renderContrastMatrix();
    });
  });

  // Preview role buttons
  els.previewAutoBtn?.addEventListener('click', () => {
    state.roleOffset = 0;
    renderPreview();
  });
  els.previewRotateBtn?.addEventListener('click', () => {
    state.roleOffset = (state.roleOffset + 1) % Math.max(1, state.palette.colors.length);
    renderPreview();
  });

  // CVD pills
  document.querySelectorAll('[data-cvd]').forEach((btn) => {
    btn.addEventListener('click', () => {
      state.cvdMode = btn.dataset.cvd;
      document.querySelectorAll('[data-cvd]').forEach((other) => {
        const active = other === btn;
        other.classList.toggle('is-active', active);
        other.setAttribute('aria-pressed', String(active));
      });
      renderCvd();
    });
  });

  // Code format tabs
  document.querySelectorAll('[data-code-lang]').forEach((btn) => {
    btn.addEventListener('click', () => {
      state.codeLang = btn.dataset.codeLang;
      document.querySelectorAll('[data-code-lang]').forEach((other) => {
        const active = other === btn;
        other.classList.toggle('is-active', active);
        other.setAttribute('aria-pressed', String(active));
      });
      renderCode();
    });
  });

  els.codeCopyBtn?.addEventListener('click', async () => {
    const ok = await copyText(getCodeSnippet().text);
    showToast(ok ? t('toastCopiedCode') : t('toastCopyFail'), !ok);
  });

  els.codeDownloadBtn?.addEventListener('click', () => {
    const snippet = getCodeSnippet();
    const slug = slugifyName(state.palette.name);
    downloadBlob(`${slug}.${snippet.ext}`, snippet.text, snippet.mime);
    showToast(t('toastFileDownloaded'));
  });

  // Image extractor setup
  extractor = new ImageExtractor({
    canvas: els.extractCanvas,
    pinsLayer: els.extractPins,
    previewRow: els.extractPreviewRow,
    onChange: () => {},
    onError: () => showToast(t('toastImageError'), true),
  });

  const handleImageFile = (file) => {
    if (!file) return;
    extractor.loadFile(file);
    if (els.extractDropzone) els.extractDropzone.hidden = true;
    if (els.extractWorkspace) els.extractWorkspace.hidden = false;
    if (els.extractApplyBtn) els.extractApplyBtn.hidden = false;
    if (els.extractChangeBtn) els.extractChangeBtn.hidden = false;
    activateTab('extract');
  };

  els.extractDropzone?.addEventListener('click', () => els.extractFileInput?.click());
  els.extractChangeBtn?.addEventListener('click', () => els.extractFileInput?.click());
  els.extractFileInput?.addEventListener('change', (ev) => {
    const file = ev.target.files?.[0];
    if (file) handleImageFile(file);
    ev.target.value = '';
  });

  els.extractDropzone?.addEventListener('dragover', (ev) => {
    ev.preventDefault();
    els.extractDropzone.classList.add('is-dragover');
  });
  els.extractDropzone?.addEventListener('dragleave', () => {
    els.extractDropzone.classList.remove('is-dragover');
  });
  els.extractDropzone?.addEventListener('drop', (ev) => {
    ev.preventDefault();
    els.extractDropzone.classList.remove('is-dragover');
    const file = ev.dataTransfer?.files?.[0];
    if (file) handleImageFile(file);
  });

  document.querySelectorAll('[data-extract-mode]').forEach((btn) => {
    btn.addEventListener('click', () => {
      document.querySelectorAll('[data-extract-mode]').forEach((other) => {
        const active = other === btn;
        other.classList.toggle('is-active', active);
        other.setAttribute('aria-pressed', String(active));
      });
      extractor?.setMode(btn.dataset.extractMode);
    });
  });

  els.extractCountSelect?.addEventListener('change', (ev) => {
    extractor?.setCount(Number(ev.target.value));
  });

  els.extractApplyBtn?.addEventListener('click', () => {
    const cols = extractor?.getColors() || [];
    if (cols.length >= 2) {
      applyPaletteObject(
        {
          name: state.palette.name,
          mode: state.palette.mode,
          baseColor: cols[0],
          colors: cols,
          lockedColors: cols.map(() => null),
        },
        t('toastExtracted'),
      );
      window.scrollTo({ top: 0, behavior: 'smooth' });
    }
  });

  // Global paste handler (HEX, Moodinfinite JSON, W3C tokens, or image)
  window.addEventListener('paste', (ev) => {
    const tag = document.activeElement?.tagName;
    if (tag === 'INPUT' || tag === 'TEXTAREA') return;

    const items = Array.from(ev.clipboardData?.items || []);
    const imgItem = items.find((it) => it && it.type.startsWith('image/'));
    if (imgItem) {
      const file = imgItem.getAsFile();
      if (file) {
        ev.preventDefault();
        handleImageFile(file);
        return;
      }
    }

    const txt = ev.clipboardData?.getData('text/plain') || '';
    const parsed = parseIncomingPaletteText(txt);
    if (parsed) {
      ev.preventDefault();
      applyPaletteObject(parsed, t('toastImported'));
    }
  });

  // Global drag-and-drop JSON file import
  window.addEventListener('dragover', (ev) => {
    if (ev.target?.closest?.('#extract-dropzone')) return;
    ev.preventDefault();
  });
  window.addEventListener('drop', async (ev) => {
    if (ev.target?.closest?.('#extract-dropzone')) return;
    const file = ev.dataTransfer?.files?.[0];
    if (!file) return;
    ev.preventDefault();
    if (file.type.startsWith('image/')) {
      handleImageFile(file);
    } else if (/\.json$/i.test(file.name)) {
      const txt = await file.text();
      const parsed = parseIncomingPaletteText(txt);
      if (parsed) applyPaletteObject(parsed, t('toastImported'));
      else showToast(t('toastImportError'), true);
    }
  });

  // Global keyboard shortcuts
  window.addEventListener('keydown', (ev) => {
    const tag = document.activeElement?.tagName;
    if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT') return;
    if (document.querySelector('dialog[open]')) return;

    const key = ev.key.toLowerCase();
    const mod = ev.metaKey || ev.ctrlKey;

    if (mod && key === 'z' && !ev.shiftKey) {
      ev.preventDefault();
      stepHistory(-1);
      return;
    }
    if ((mod && key === 'y') || (mod && ev.shiftKey && key === 'z')) {
      ev.preventDefault();
      stepHistory(1);
      return;
    }
    if (mod || ev.altKey) return;

    if (ev.code === 'Space' || key === 'r') {
      ev.preventDefault();
      randomizePalette();
    } else if (key === 'l') {
      ev.preventDefault();
      toggleLock(state.focusedIndex);
    } else if (key === 'm') {
      ev.preventDefault();
      void copyMoodinfinite('node');
    } else if (key === 'c') {
      ev.preventDefault();
      void copyText(state.palette.colors.map((c) => normalizeHex(c)).join(', ')).then((ok) =>
        showToast(ok ? t('toastCopiedList') : t('toastCopyFail'), !ok),
      );
    } else if (ev.shiftKey && ev.key === 'ArrowLeft') {
      ev.preventDefault();
      moveSwatch(state.focusedIndex, state.focusedIndex - 1);
    } else if (ev.shiftKey && ev.key === 'ArrowRight') {
      ev.preventDefault();
      moveSwatch(state.focusedIndex, state.focusedIndex + 1);
    } else if (ev.key === '?') {
      ev.preventDefault();
      els.shortcutsDialog?.showModal();
    } else if (/^[1-9]$/.test(ev.key)) {
      const idx = parseInt(ev.key, 10) - 1;
      if (MODES[idx]) {
        state.palette.mode = MODES[idx].value;
        regenerateFromBase(false);
      }
    }
  });
}

function initPwa() {
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('./sw.js', { scope: './' }).catch(() => {});
    });
  }
  window.addEventListener('beforeinstallprompt', (ev) => {
    ev.preventDefault();
    state.deferredInstallPrompt = ev;
    if (els.installBtn) els.installBtn.hidden = false;
  });
  window.addEventListener('appinstalled', () => {
    state.deferredInstallPrompt = null;
    if (els.installBtn) els.installBtn.hidden = true;
    showToast(t('toastInstalled'));
  });
  els.installBtn?.addEventListener('click', async () => {
    if (!state.deferredInstallPrompt) return;
    try {
      await state.deferredInstallPrompt.prompt();
      const { outcome } = await state.deferredInstallPrompt.userChoice;
      state.deferredInstallPrompt = null;
      if (els.installBtn) els.installBtn.hidden = true;
      showToast(outcome === 'accepted' ? t('toastInstalled') : t('toastInstallCancel'));
    } catch {
      showToast(t('toastInstallCancel'));
    }
  });
}

function hydrateInitialPalette() {
  // 1. Check URL hash (#palette=...) from Moodinfinite "Open in Moodtone Studio"
  const hashMatch = /#palette=([^&]+)/.exec(window.location.hash || '');
  if (hashMatch) {
    const decoded = decodePaletteParam(decodeURIComponent(hashMatch[1]));
    if (decoded) {
      state.palette = {
        name: decoded.name || 'Desde Moodinfinite',
        mode: decoded.mode,
        baseColor: decoded.baseColor,
        colors: decoded.colors,
        lockedColors: decoded.lockedColors,
      };
      try {
        window.history.replaceState(null, '', window.location.pathname + window.location.search);
      } catch {
        // ignore history error
      }
      setTimeout(() => showToast(t('toastReceivedHash')), 200);
      return;
    }
  }

  // 2. Check PWA shortcut ?action=random
  const params = new URLSearchParams(window.location.search || '');
  if (params.get('action') === 'random') {
    const rand = '#' + Math.floor(Math.random() * 16777215).toString(16).padStart(6, '0').toUpperCase();
    state.palette = {
      name: 'Random · Moodtone',
      mode: 'harmonies',
      baseColor: rand,
      colors: generatePalette(rand, 'harmonies', []),
      lockedColors: [null, null, null, null, null],
    };
    try {
      window.history.replaceState(null, '', window.location.pathname);
    } catch {
      // ignore
    }
    return;
  }

  // 3. Saved session or Arena & Silicio default
  const saved = loadCurrentPalette();
  if (saved) {
    state.palette = {
      name: saved.name || 'Arena & Silicio',
      mode: VALID_MODES.has(saved.mode) ? saved.mode : 'shades',
      baseColor: normalizeHex(saved.baseColor || saved.colors[0]),
      colors: saved.colors.slice(0, MAX_COLORS).map((c) => normalizeHex(c)),
      lockedColors: Array.isArray(saved.lockedColors) ? saved.lockedColors : [],
    };
  }
}

function init() {
  cacheElements();
  hydrateInitialPalette();
  alignLocks();
  state.swatchUids = state.palette.colors.map(() => nextUid());
  state.selectedPair = {
    fg: normalizeHex(state.palette.colors[state.palette.colors.length - 1]),
    bg: normalizeHex(state.palette.colors[0]),
  };
  commitHistory();
  bindEvents();
  initPwa();
  applyTranslations();
  // Keep encodePaletteParam available for debugging / sharing
  window.__moodtoneEncode = () => encodePaletteParam(state.palette);
}

document.addEventListener('DOMContentLoaded', init);
