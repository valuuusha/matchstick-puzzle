const DIGIT_SEGMENTS = {
  0: ['t', 'tl', 'tr', 'bl', 'br', 'b'],
  1: ['tr', 'br'],
  2: ['t', 'tr', 'm', 'bl', 'b'],
  3: ['t', 'tr', 'm', 'br', 'b'],
  4: ['tl', 'tr', 'm', 'br'],
  5: ['t', 'tl', 'm', 'br', 'b'],
  6: ['t', 'tl', 'm', 'bl', 'br', 'b'],
  7: ['t', 'tr', 'br'],
  8: ['t', 'tl', 'tr', 'm', 'bl', 'br', 'b'],
  9: ['t', 'tl', 'tr', 'm', 'br', 'b'],
};

const DIGIT_STICKS = {};
for (const [d, segs] of Object.entries(DIGIT_SEGMENTS)) {
  DIGIT_STICKS[d] = segs.length;
}

const OP_STICKS = { '+': 1, '-': 1, '*': 2, '=': 2 };

/**
 * @param {number} digit
 * @param {number} w
 * @param {number} h
 */
function digitSVG(digit, w = 40, h = 60) {
  const segs = new Set(DIGIT_SEGMENTS[digit] || []);
  const sw = Math.max(3, w * 0.1);
  const gap = 5;

  const cy = h / 2;

  const segPaths = {
    t:  horizSeg(gap, 0, w - 2*gap, sw),
    m:  horizSeg(gap, cy - sw/2, w - 2*gap, sw),
    b:  horizSeg(gap, h - sw, w - 2*gap, sw),

    tl: vertSeg(0, gap, sw, cy - gap),
    bl: vertSeg(0, cy, sw, cy - gap),

    tr: vertSeg(w - sw, gap, sw, cy - gap),
    br: vertSeg(w - sw, cy, sw, cy - gap),
  };

  const paths = Object.entries(segPaths).map(([id, path]) => {
    const cls = segs.has(id) ? 'seg on' : 'seg off';
    return `<path class="${cls}" d="${path}"/>`;
  }).join('');

  return `<svg class="seg-svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${paths}</svg>`;
}

function horizSeg(x, y, w, h) {
  const r = h / 2;
  return `M${x+r},${y} h${w-2*r} q${r},0 ${r},${r} q0,${r} -${r},${r} h-${w-2*r} q-${r},0 -${r},-${r} q0,-${r} ${r},-${r} z`;
}

function vertSeg(x, y, w, h) {
  const r = w / 2;
  return `M${x},${y+r} q0,-${r} ${r},-${r} q${r},0 ${r},${r} v${h-2*r} q0,${r} -${r},${r} q-${r},0 -${r},-${r} z`;
}

function numberDisplay(num, digitW = 40, digitH = 60) {
  return String(Math.abs(num)).split('').map(d =>
    `<div class="digit-wrap">${digitSVG(parseInt(d), digitW, digitH)}</div>`
  ).join('');
}

function operatorDisplay(op) {
  const symbols = { '+': '+', '-': '−', '*': '×', '=': '=' };
  return `<div class="op-symbol">${symbols[op] || op}</div>`;
}

function eqDisplay() {
  return `<div class="eq-symbol">=</div>`;
}

function exprDisplay(a, op, b, c) {
  return numberDisplay(a) + operatorDisplay(op) + numberDisplay(b) + eqDisplay() + numberDisplay(c);
}

function countExprSticks(a, op, b, c) {
  const numSticks = n => String(Math.abs(n)).split('').reduce((s, d) => s + DIGIT_STICKS[d], 0);
  return numSticks(a) + OP_STICKS[op] + numSticks(b) + OP_STICKS['='] + numSticks(c);
}

function buildDigitsReference() {
  const container = document.getElementById('digitsReference');
  if (!container) return;
  let html = '';
  for (let d = 0; d <= 9; d++) {
    html += `
      <div class="ref-digit">
        ${digitSVG(d, 28, 44)}
        <div class="ref-label">${d}</div>
      </div>`;
  }
  container.innerHTML = html;
}

document.addEventListener('DOMContentLoaded', buildDigitsReference);
