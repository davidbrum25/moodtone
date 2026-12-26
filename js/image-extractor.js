// Interactive image palette extractor with draggable pixel-sampling pins
import {
  extractSmartPaletteFromImageData,
  getContrastTextColor,
  hexFromRgb,
} from './color-engine.js';

export class ImageExtractor {
  constructor({ canvas, pinsLayer, previewRow, onChange, onError }) {
    this.canvas = canvas;
    this.ctx = canvas ? canvas.getContext('2d', { willReadFrequently: true }) : null;
    this.pinsLayer = pinsLayer;
    this.previewRow = previewRow;
    this.onChange = onChange;
    this.onError = onError;

    this.hasImage = false;
    this.imageEl = null;
    this.imageData = null;
    this.mode = 'vibrant';
    this.count = 5;
    this.pins = []; // [{ hex, x, y }]
    this.draggingIdx = -1;
  }

  getColors() {
    return this.pins.map((p) => p.hex);
  }

  setMode(mode) {
    this.mode = mode === 'canonical' ? 'canonical' : 'vibrant';
    if (this.imageData) this.reextract();
  }

  setCount(count) {
    this.count = Math.max(3, Math.min(8, Number(count) || 5));
    if (this.imageData) this.reextract();
  }

  loadFile(file) {
    if (!file || !String(file.type || '').startsWith('image/')) {
      this.onError?.();
      return;
    }
    const url = URL.createObjectURL(file);
    const img = new Image();
    img.decoding = 'async';
    img.onload = () => {
      URL.revokeObjectURL(url);
      this.drawImage(img);
    };
    img.onerror = () => {
      URL.revokeObjectURL(url);
      this.onError?.();
    };
    img.src = url;
  }

  drawImage(img) {
    if (!this.canvas || !this.ctx) return;
    const maxW = 960;
    const maxH = 540;
    const natW = img.naturalWidth || img.width || 640;
    const natH = img.naturalHeight || img.height || 360;
    const scale = Math.min(1, maxW / natW, maxH / natH);
    const w = Math.max(1, Math.round(natW * scale));
    const h = Math.max(1, Math.round(natH * scale));
    this.canvas.width = w;
    this.canvas.height = h;
    this.ctx.drawImage(img, 0, 0, w, h);
    this.imageData = this.ctx.getImageData(0, 0, w, h);
    this.imageEl = img;
    this.hasImage = true;
    this.reextract();
  }

  reextract() {
    if (!this.imageData || !this.canvas) return;
    this.pins = extractSmartPaletteFromImageData(
      this.imageData,
      this.canvas.width,
      this.canvas.height,
      this.count,
      { mode: this.mode },
    );
    this.renderPins();
    this.renderPreviewRow();
    this.onChange?.(this.getColors());
  }

  sampleAt(normX, normY) {
    if (!this.imageData || !this.canvas) return '#D4A359';
    const x = Math.max(0, Math.min(this.canvas.width - 1, Math.round(normX * (this.canvas.width - 1))));
    const y = Math.max(0, Math.min(this.canvas.height - 1, Math.round(normY * (this.canvas.height - 1))));
    const idx = (y * this.canvas.width + x) * 4;
    const d = this.imageData.data;
    return hexFromRgb([d[idx], d[idx + 1], d[idx + 2]]).toUpperCase();
  }

  movePin(index, normX, normY) {
    const pin = this.pins[index];
    if (!pin) return;
    pin.x = Math.max(0.01, Math.min(0.99, normX));
    pin.y = Math.max(0.01, Math.min(0.99, normY));
    pin.hex = this.sampleAt(pin.x, pin.y);
    const btn = this.pinsLayer?.querySelector(`[data-pin-index="${index}"]`);
    if (btn) {
      btn.style.left = `${(pin.x * 100).toFixed(2)}%`;
      btn.style.top = `${(pin.y * 100).toFixed(2)}%`;
      btn.style.setProperty('--pin-color', pin.hex);
      btn.style.color = getContrastTextColor(pin.hex) === '#000000' ? '#121110' : '#F4F1EA';
      btn.setAttribute('aria-label', `${index + 1}: ${pin.hex}`);
    }
    this.renderPreviewRow();
    this.onChange?.(this.getColors());
  }

  renderPins() {
    if (!this.pinsLayer) return;
    this.pinsLayer.innerHTML = '';
    this.pins.forEach((pin, idx) => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'extractor-pin';
      btn.dataset.pinIndex = String(idx);
      btn.style.left = `${(pin.x * 100).toFixed(2)}%`;
      btn.style.top = `${(pin.y * 100).toFixed(2)}%`;
      btn.style.setProperty('--pin-color', pin.hex);
      btn.style.color = getContrastTextColor(pin.hex) === '#000000' ? '#121110' : '#F4F1EA';
      btn.textContent = String(idx + 1);
      btn.setAttribute('aria-label', `${idx + 1}: ${pin.hex}`);

      btn.addEventListener('pointerdown', (ev) => {
        ev.preventDefault();
        ev.stopPropagation();
        this.draggingIdx = idx;
        btn.setPointerCapture?.(ev.pointerId);
        const onMove = (moveEv) => {
          if (this.draggingIdx !== idx || !this.canvas) return;
          const rect = this.canvas.getBoundingClientRect();
          if (!rect.width || !rect.height) return;
          const nx = (moveEv.clientX - rect.left) / rect.width;
          const ny = (moveEv.clientY - rect.top) / rect.height;
          this.movePin(idx, nx, ny);
        };
        const onUp = () => {
          this.draggingIdx = -1;
          btn.removeEventListener('pointermove', onMove);
          btn.removeEventListener('pointerup', onUp);
          btn.removeEventListener('pointercancel', onUp);
        };
        btn.addEventListener('pointermove', onMove);
        btn.addEventListener('pointerup', onUp);
        btn.addEventListener('pointercancel', onUp);
      });

      btn.addEventListener('keydown', (ev) => {
        const step = ev.shiftKey ? 0.05 : 0.015;
        if (ev.key === 'ArrowLeft') { ev.preventDefault(); this.movePin(idx, pin.x - step, pin.y); }
        else if (ev.key === 'ArrowRight') { ev.preventDefault(); this.movePin(idx, pin.x + step, pin.y); }
        else if (ev.key === 'ArrowUp') { ev.preventDefault(); this.movePin(idx, pin.x, pin.y - step); }
        else if (ev.key === 'ArrowDown') { ev.preventDefault(); this.movePin(idx, pin.x, pin.y + step); }
      });

      this.pinsLayer.appendChild(btn);
    });
  }

  renderPreviewRow() {
    if (!this.previewRow) return;
    this.previewRow.innerHTML = '';
    this.pins.forEach((pin, idx) => {
      const chip = document.createElement('div');
      chip.className = 'extractor-chip';
      chip.style.backgroundColor = pin.hex;
      chip.style.color = getContrastTextColor(pin.hex) === '#000000' ? '#121110' : '#F4F1EA';
      const num = document.createElement('span');
      num.className = 'extractor-chip-num';
      num.textContent = String(idx + 1);
      const code = document.createElement('span');
      code.className = 'extractor-chip-hex';
      code.textContent = pin.hex;
      chip.append(num, code);
      this.previewRow.appendChild(chip);
    });
  }
}
