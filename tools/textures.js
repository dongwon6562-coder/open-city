function rng(seed) {
  return () => {
    seed = seed + 0x6D2B79F5 | 0;
    let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}
// ---------- 텍스처 ----------
function canvasTex(w, h, draw, k = 1) { // k배로 크게 그린다
  const c = document.createElement('canvas'); c.width = w * k; c.height = h * k;
  const g = c.getContext('2d'); g.scale(k, k); draw(g, w, h);
  return c;
}
const LIT = ['#ffd98f', '#ffe7bb', '#ffc56b', '#cfe6ff', '#fff3d6'];


// 높이 그림(회색) → 노멀맵
function normalOf(c, k = 2) {
  const w = c.width, h = c.height, d = c.getContext('2d').getImageData(0, 0, w, h).data, o = document.createElement('canvas'); o.width = w; o.height = h;
  const g = o.getContext('2d'), im = g.createImageData(w, h), H = (x, y) => d[(((y + h) % h) * w + (x + w) % w) * 4] / 255;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const nx = (H(x - 1, y) - H(x + 1, y)) * k, ny = (H(x, y + 1) - H(x, y - 1)) * k, l = Math.hypot(nx, ny, 1), i = (y * w + x) * 4;
    im.data[i] = (nx / l * .5 + .5) * 255; im.data[i + 1] = (ny / l * .5 + .5) * 255; im.data[i + 2] = (1 / l * .5 + .5) * 255; im.data[i + 3] = 255;
  }
  g.putImageData(im, 0, 0); return o;
}
const half = c => { const o = document.createElement('canvas'); o.width = c.width / 2; o.height = c.height / 2; o.getContext('2d').drawImage(c, 0, 0, o.width, o.height); return o; };
function speckle(g, S, n, a, q) { for (let i = 0; i < n; i++) { const v = q() < .5 ? 0 : 255; g.fillStyle = `rgba(${v},${v},${v},${a * q()})`; const r = 1 + q() * 2; g.fillRect(q() * S, q() * S, r, r); } }
function stains(g, S, n, a, q) { for (let i = 0; i < n; i++) { const x = q() * S, y = q() * S, r = 30 + q() * 130, gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, `rgba(60,50,40,${a * q()})`); gr.addColorStop(1, 'rgba(60,50,40,0)'); g.fillStyle = gr; g.fillRect(x - r, y - r, r * 2, r * 2); } }

// 건물 벽: 색, 높이(노멀), 거칠기, 밤 불빛. 한 칸 128px = 창 하나
function facade(kind, seed) {
  const R = rng(seed), S = 1024, C = 128, win = [], K = kind;
  for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) win.push({ x: x * C, y: y * C, lit: R() < (K === 'glass' ? .3 : .36), col: LIT[R() * LIT.length | 0], s: R(), c: R(), u: R() });
  const [a, b, c, d] = { glass: [5, 7, 118, 96], office: [14, 26, 100, 72], brick: [32, 26, 64, 74], deco: [32, 12, 64, 80] }[K];
  const map = canvasTex(S, S, g => {
    const q = rng(seed + 9);
    g.fillStyle = { glass: '#b9c4c8', office: '#ebe6db', brick: '#e2d3c4', deco: '#ece4d2' }[K]; g.fillRect(0, 0, S, S);
    if (K === 'office') { g.fillStyle = 'rgba(80,70,60,.22)'; for (let y = 0; y < S; y += C) g.fillRect(0, y + 4, S, 3); for (let x = 0; x < S; x += C) g.fillRect(x, 0, 2, S); }
    stains(g, S, 26, .22, q); speckle(g, S, 9000, .07, q);
    for (const w of win) {
      const X = w.x + a, Y = w.y + b;
      if (K !== 'glass') { g.fillStyle = 'rgba(70,55,45,.16)'; g.fillRect(X - 2, Y + d, 7, C - b - d + 10); g.fillRect(X + c - 5, Y + d, 6, C - b - d + 4); } // 빗물 자국
      g.fillStyle = K === 'glass' ? '#4d5a62' : K === 'brick' ? '#f2ede2' : '#c9cbc8'; g.fillRect(X - 4, Y - 4, c + 8, d + 8);
      const gr = g.createLinearGradient(X, Y, X + c * .4, Y + d);
      const t = K === 'glass' ? [['#6f97ab', '#35586c'], ['#7ba6b5', '#3e6577'], ['#5f879d', '#2d4b5e']][w.s * 3 | 0] : [['#526a78', '#1d2a35'], ['#46596a', '#222f3a'], ['#5d7280', '#26333d']][w.s * 3 | 0];
      gr.addColorStop(0, t[0]); gr.addColorStop(1, t[1]); g.fillStyle = gr; g.fillRect(X, Y, c, d);
      // 안쪽: 커튼, 블라인드
      if (K !== 'glass') {
        if (w.c < .3) { g.fillStyle = `rgba(235,226,205,.5)`; const cw = c * (.16 + w.u * .22); g.fillRect(X, Y, cw, d); g.fillRect(X + c - cw, Y, cw, d); g.fillStyle = 'rgba(80,70,50,.18)'; for (let k = 0; k < cw; k += 6) { g.fillRect(X + k, Y, 2, d); g.fillRect(X + c - k, Y, 2, d); } }
        else if (w.c < .52) { const bh = d * (.25 + w.u * .7); g.fillStyle = 'rgba(224,222,212,.62)'; g.fillRect(X, Y, c, bh); g.fillStyle = 'rgba(60,60,60,.22)'; for (let k = 3; k < bh; k += 5) g.fillRect(X, Y + k, c, 1.5); }
      } else if (w.c < .25) { g.fillStyle = 'rgba(230,235,235,.16)'; g.fillRect(X, Y, c, d * w.u); }
      g.fillStyle = 'rgba(255,255,255,.1)'; g.beginPath(); g.moveTo(X + c * .1, Y + d); g.lineTo(X + c * .45, Y); g.lineTo(X + c * .62, Y); g.lineTo(X + c * .27, Y + d); g.fill();
      const sh = g.createLinearGradient(0, Y, 0, Y + 14); sh.addColorStop(0, 'rgba(0,0,0,.6)'); sh.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = sh; g.fillRect(X, Y, c, 14); g.fillStyle = 'rgba(0,0,0,.3)'; g.fillRect(X, Y, 4, d);
      g.fillStyle = K === 'glass' ? '#56636b' : K === 'brick' ? '#f2ede2' : '#d6d7d3';
      if (K === 'glass') g.fillRect(X + c / 2 - 2, Y, 4, d); else { g.fillRect(X + c / 2 - 3, Y, 6, d); g.fillRect(X, Y + d * (K === 'deco' ? .5 : .3), c, 4); }
      if (K === 'glass') { g.fillStyle = 'rgba(28,46,58,.85)'; g.fillRect(w.x, w.y + 108, C, 20); g.fillStyle = 'rgba(255,255,255,.14)'; g.fillRect(w.x, w.y + 108, C, 2); }
      if (K === 'brick' || K === 'office') { g.fillStyle = '#e9e3d6'; g.fillRect(X - 9, Y + d + 3, c + 18, 9); g.fillStyle = 'rgba(0,0,0,.34)'; g.fillRect(X - 9, Y + d + 12, c + 18, 5); }
      if (K === 'brick' && w.s > .74) { const x = X + c - 8, y = Y + d - 32; g.fillStyle = 'rgba(0,0,0,.3)'; g.fillRect(x + 4, y + 6, 40, 34); g.fillStyle = '#dfe1dd'; g.fillRect(x, y, 40, 34); g.fillStyle = '#7d8584'; g.beginPath(); g.arc(x + 16, y + 17, 12, 0, 7); g.fill(); g.fillStyle = '#aab1af'; for (let k = -10; k < 12; k += 5) g.fillRect(x + 5, y + 17 + k, 22, 1.5); }
      if (K === 'deco') { // 창 사이의 짙은 금속판과 위로 뻗은 돌기둥
        const m = g.createLinearGradient(0, Y + d, 0, w.y + C + b); m.addColorStop(0, '#5b5a52'); m.addColorStop(1, '#3f403c'); g.fillStyle = m; g.fillRect(X, Y + d + 4, c, C - d - 8); g.fillStyle = '#8d8568'; for (let k = 0; k < 5; k++) g.fillRect(X + 7 + k * 12, Y + d + 10, 3, C - d - 20);
        g.fillStyle = 'rgba(0,0,0,.22)'; g.fillRect(X - 6, w.y, 4, C); g.fillStyle = 'rgba(255,255,255,.3)'; g.fillRect(X + c + 3, w.y, 3, C); g.fillStyle = 'rgba(70,60,45,.25)'; g.fillRect(w.x, w.y, 2, C);
      }
    }
  }, 2);
  const hgt = canvasTex(S, S, g => {
    const q = rng(seed + 9); g.fillStyle = '#a0a0a0'; g.fillRect(0, 0, S, S);
    speckle(g, S, 9000, .05, q);
    if (K === 'office') { g.fillStyle = '#606060'; for (let y = 0; y < S; y += C) g.fillRect(0, y + 4, S, 3); }
    for (const w of win) {
      const X = w.x + a, Y = w.y + b;
      g.fillStyle = '#d0d0d0'; g.fillRect(X - 4, Y - 4, c + 8, d + 8); g.fillStyle = K === 'glass' ? '#707070' : '#404040'; g.fillRect(X, Y, c, d);
      g.fillStyle = '#b0b0b0'; g.fillRect(X + c / 2 - 3, Y, 6, d);
      if (K === 'brick' || K === 'office') { g.fillStyle = '#f4f4f4'; g.fillRect(X - 9, Y + d + 3, c + 18, 9); }
      if (K === 'brick' && w.s > .74) { const x = X + c - 8, y = Y + d - 32; g.fillStyle = '#fafafa'; g.fillRect(x, y, 40, 34); g.fillStyle = '#c0c0c0'; g.beginPath(); g.arc(x + 16, y + 17, 12, 0, 7); g.fill(); } // 실외기
      if (K === 'deco') { g.fillStyle = '#585858'; g.fillRect(X, Y + d + 4, c, C - d - 8); g.fillStyle = '#8a8a8a'; for (let k = 0; k < 5; k++) g.fillRect(X + 7 + k * 12, Y + d + 10, 3, C - d - 20); g.fillStyle = '#c4c4c4'; g.fillRect(w.x, w.y, 10, C); g.fillRect(w.x + C - 10, w.y, 10, C); }
    }
  }, 2);
  const rough = canvasTex(S, S, g => { g.fillStyle = '#e6e6e6'; g.fillRect(0, 0, S, S); for (const w of win) { const v = (K === 'glass' ? 24 : 40) + w.s * 30 | 0; g.fillStyle = `rgb(${v},${v},${v})`; g.fillRect(w.x + a, w.y + b, c, d); g.fillStyle = '#b0b0b0'; g.fillRect(w.x + a + c / 2 - 3, w.y + b, 6, d); } });
  const em = canvasTex(S, S, g => {
    g.fillStyle = '#000'; g.fillRect(0, 0, S, S);
    for (const w of win) if (w.lit) {
      const X = w.x + a, Y = w.y + b, gr = g.createLinearGradient(0, Y, 0, Y + d); g.globalAlpha = .45 + w.s * .55; gr.addColorStop(0, w.col); gr.addColorStop(1, '#a8743c'); g.fillStyle = gr; g.fillRect(X, Y, c, d);
      g.globalAlpha = 1; g.fillStyle = 'rgba(40,22,8,.55)'; if (w.u < .5) { g.fillRect(X + c * w.u, Y + d * .55, c * .3, d * .45); g.beginPath(); g.arc(X + c * (w.u + .15), Y + d * .46, 7, 0, 7); g.fill(); }
      if (w.c < .3) { g.fillStyle = 'rgba(90,50,20,.5)'; g.fillRect(X, Y, c * .22, d); g.fillRect(X + c * .78, Y, c * .22, d); }
      g.fillStyle = '#000'; g.fillRect(X + c / 2 - 3, Y, 6, d);
    }
  });
  return { map, h: hgt, r: rough, em: half(em) };
}

// 가게 8칸. 한 칸 5m x 3.7m
function shopTex() {
  const cols = ['#b23a2a', '#2f7d6b', '#c58a2a', '#355a8c', '#8c3f5a', '#5c7f3e', '#4a4f54', '#a8582c'];
  const inside = (g, x, k, night) => {
    const q = rng(k * 31 + 7), X = x + 12, W = 154, Y = 62, H = 150;
    const gr = g.createLinearGradient(0, Y, 0, Y + H); gr.addColorStop(0, night ? '#fff0cf' : '#5b6a6c'); gr.addColorStop(1, night ? '#c98f50' : '#2a3234'); g.fillStyle = gr; g.fillRect(X, Y, W, H); g.fillRect(x + 178, Y, 66, 188);
    g.fillStyle = night ? '#fffbe8' : '#aebabb'; for (let i = 0; i < 3; i++) g.fillRect(X + 14 + i * 48, Y + 10, 30, 4); // 천장 등
    const pc = ['#d9543c', '#e8b23a', '#3f8f7c', '#3f6ea8', '#f0e6d0', '#b04a70', '#7da04a'], al = night ? .85 : .55;
    if (k % 3 === 0) for (let r = 0; r < 4; r++) { g.fillStyle = night ? '#7a5632' : '#3a3f40'; g.fillRect(X + 4, Y + 58 + r * 24, W - 8, 3); for (let i = 0; i < 17; i++) { g.globalAlpha = al; g.fillStyle = pc[q() * 7 | 0]; const h = 9 + q() * 10; g.fillRect(X + 7 + i * 8.4, Y + 58 + r * 24 - h, 6.5, h); g.globalAlpha = 1; } }
    else if (k % 3 === 1) for (let i = 0; i < 3; i++) { const tx = X + 14 + i * 48; g.globalAlpha = al; g.fillStyle = '#6b4022'; g.fillRect(tx, Y + 104, 36, 5); g.fillRect(tx + 16, Y + 104, 4, 40); g.fillStyle = '#2f2a2a'; g.beginPath(); g.arc(tx + 6, Y + 76, 8, 0, 7); g.fill(); g.fillStyle = pc[q() * 7 | 0]; g.fillRect(tx - 5, Y + 84, 22, 34); g.globalAlpha = 1; g.fillStyle = night ? '#fff3c4' : '#8a9494'; g.beginPath(); g.moveTo(tx + 8, Y + 44); g.lineTo(tx + 28, Y + 44); g.lineTo(tx + 22, Y + 34); g.lineTo(tx + 14, Y + 34); g.fill(); }
    else { g.globalAlpha = al; for (let i = 0; i < 4; i++) { const mx = X + 20 + i * 37; g.fillStyle = pc[q() * 7 | 0]; g.beginPath(); g.moveTo(mx - 11, Y + 70); g.lineTo(mx + 11, Y + 70); g.lineTo(mx + 15, Y + 128); g.lineTo(mx - 15, Y + 128); g.fill(); g.fillStyle = '#c9a98a'; g.beginPath(); g.arc(mx, Y + 60, 8, 0, 7); g.fill(); } g.fillStyle = '#8c8578'; g.fillRect(X, Y + 134, W, 16); g.globalAlpha = 1; }
  };
  const draw = night => (g, W, H) => {
    g.fillStyle = night ? '#000' : '#8a8176'; g.fillRect(0, 0, W, H); const q = rng(3);
    for (let k = 0; k < 8; k++) {
      const x = k * 256;
      if (!night) { g.fillStyle = cols[k]; g.fillRect(x, 0, 256, H); g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(x, 0, 4, H); g.fillRect(x, 214, 170, 3); g.fillStyle = '#24282b'; g.fillRect(x + 6, 56, 244, 200); g.fillStyle = cols[k]; g.fillRect(x + 6, 216, 166, 40); }
      if (k === 5) { if (!night) { g.fillStyle = '#9ba3a4'; g.fillRect(x + 8, 40, 240, 216); for (let y = 44; y < 256; y += 9) { g.fillStyle = 'rgba(0,0,0,.24)'; g.fillRect(x + 8, y, 240, 3); g.fillStyle = 'rgba(255,255,255,.2)'; g.fillRect(x + 8, y + 3, 240, 2); } } continue; }
      inside(g, x, k, night);
      g.fillStyle = night ? '#000' : '#c9ccc9'; g.fillRect(x + 88, 62, 4, 150); g.fillRect(x + 172, 56, 5, 200); g.fillRect(x + 209, 62, 3, 190); if (!night) { g.fillStyle = '#e8e4d8'; g.fillRect(x + 214, 150, 3, 26); g.fillStyle = 'rgba(255,255,255,.13)'; g.beginPath(); g.moveTo(x + 20, 212); g.lineTo(x + 70, 62); g.lineTo(x + 105, 62); g.lineTo(x + 55, 212); g.fill(); }
      g.fillStyle = night ? 'rgba(255,230,180,.8)' : 'rgba(245,240,225,.85)'; g.fillRect(x + 186, 96, 18, 24); // 문에 붙은 안내
    }
    if (!night) speckle(g, W, 5000, .08, q);
  };
  const rough = canvasTex(1024, 128, g => { g.fillStyle = '#d8d8d8'; g.fillRect(0, 0, 1024, 128); for (let k = 0; k < 8; k++) if (k !== 5) { g.fillStyle = '#282828'; g.fillRect(k * 128 + 6, 31, 77, 75); g.fillRect(k * 128 + 89, 31, 33, 94); } });
  return { map: canvasTex(2048, 256, draw(false), 2), em: canvasTex(2048, 256, draw(true)), r: rough };
}
const awnTex = () => canvasTex(256, 256, g => { ['#c4402e', '#2f7d6b', '#d99a30', '#355a8c', '#8c3f5a', '#5c7f3e', '#5a5f63', '#c06a34'].forEach((c, k) => { for (let i = 0; i < 8; i++) { g.fillStyle = i % 2 ? '#efe8d8' : c; g.fillRect(i * 32, k * 32, 32, 32); } }); });
// 잎 덩어리 (알파)
const leafTex = (pine, seed) => canvasTex(256, 256, g => {
  const q = rng(seed);
  for (let i = 0; i < (pine ? 520 : 330); i++) {
    const r = Math.sqrt(q()) * 104, t = q() * 6.283, x = 128 + Math.cos(t) * r, y = 128 + Math.sin(t) * r, v = 150 + q() * 105 | 0, s = pine ? 5 + q() * 5 : 8 + q() * 8;
    g.save(); g.translate(x, y); g.rotate(pine ? t + (q() - .5) : q() * 6.3); g.fillStyle = `rgb(${v},${v},${v * .92 | 0})`; g.beginPath();
    if (pine) { g.rect(-s * 2.2, -1.2, s * 4.4, 2.6); } else { g.moveTo(0, s); g.quadraticCurveTo(-s * 1.1, 0, -s * .8, -s * .7); g.quadraticCurveTo(0, -s * .5, s * .8, -s * .7); g.quadraticCurveTo(s * 1.1, 0, 0, s); }
    g.fill(); g.restore();
  }
});
// 잔가지에 달린 잎: 사이사이 하늘이 보이게
const sprayTex = seed => canvasTex(512, 512, g => {
  const q = rng(seed), leaf = (x, y, a, s, v) => { g.save(); g.translate(x, y); g.rotate(a); const l = g.createLinearGradient(0, -s, 0, s), c = (k, y2) => `rgb(${v * k * (y2 ? 1.06 : .92) | 0},${v * k | 0},${v * k * .82 | 0})`; l.addColorStop(0, c(1.12, 1)); l.addColorStop(1, c(.78, 0)); g.fillStyle = l; g.beginPath(); g.moveTo(0, s); g.bezierCurveTo(-s * .75, s * .35, -s * .6, -s * .55, 0, -s * 1.1); g.bezierCurveTo(s * .6, -s * .55, s * .75, s * .35, 0, s); g.fill(); g.strokeStyle = 'rgba(40,40,20,.28)'; g.lineWidth = 1.4; g.beginPath(); g.moveTo(0, s); g.lineTo(0, -s * .8); g.stroke(); g.restore(); };
  const twig = (x, y, a, len, w, dep) => {
    const n = len / 13 | 0; for (let i = 0; i < n; i++) {
      const X = x + Math.cos(a) * 13, Y = y + Math.sin(a) * 13; g.strokeStyle = '#6b5a48'; g.lineWidth = w; g.beginPath(); g.moveTo(x, y); g.lineTo(X, Y); g.stroke(); x = X; y = Y; a += (q() - .5) * .34; w *= .93;
      if (dep < 2 && i > 0 && q() < .52) twig(x, y, a + (q() < .5 ? -1 : 1) * (.5 + q() * .5), len * (.45 + q() * .25), w * .7, dep + 1);
      if (dep || i > 2) for (const s of [-1, 1]) if (q() < .86) { const b = a + s * (.6 + q() * .7), L = 12 + q() * 9; leaf(x + Math.cos(b) * L, y + Math.sin(b) * L, b + Math.PI / 2, L * .92, 128 + q() * 110); }
    }
    leaf(x + Math.cos(a) * 14, y + Math.sin(a) * 14, a + Math.PI / 2, 15, 200);
  };
  for (const a of [-1.57, -2.25, -.9, -2.9, -.25]) twig(256, 330, a, 225 + q() * 40, 6, 0); twig(256, 330, 1.2, 120, 5, 1); twig(256, 330, 2.1, 120, 5, 1);
});
// 바닥에 흩어진 낙엽, 종이, 꽁초
const litterTex = () => canvasTex(512, 512, g => {
  const q = rng(77), C = ['#a8762c', '#8a5a26', '#b89440', '#6f5a2c', '#94702e', '#7d8038'];
  for (let i = 0; i < 74; i++) { const r = Math.sqrt(q()) * 235, t = q() * 6.283, s = 9 + q() * 11; g.save(); g.translate(256 + Math.cos(t) * r, 256 + Math.sin(t) * r); g.rotate(q() * 6.283); g.fillStyle = 'rgba(20,16,10,.95)'; g.scale(1, .5 + q() * .5); for (const o of [2, 0]) { g.fillStyle = o ? '#2c2517' : C[q() * 6 | 0]; g.beginPath(); g.moveTo(o, s + o); g.bezierCurveTo(-s * .8 + o, s * .3, -s * .6, -s * .6, o, -s * 1.1); g.bezierCurveTo(s * .6 + o, -s * .6, s * .8, s * .3, o, s + o); g.fill(); } g.restore(); }
  for (let i = 0; i < 7; i++) { g.save(); g.translate(60 + q() * 390, 60 + q() * 390); g.rotate(q() * 6.3); g.fillStyle = ['#cfc9ba', '#b9b4a6', '#d8d2c0'][i % 3]; if (i < 3) g.fillRect(-13, -9, 26, 18); else g.fillRect(-7, -1.8, 14, 3.6); g.restore(); }
});
const boardTex = () => canvasTex(512, 256, g => { // 입간판 넷
  const T = [['TODAY:', 'CHOWDER'], ['FRESH', 'COFFEE'], ['CUT', 'FLOWERS'], ['WALK-INS', 'WELCOME']], B = ['#23312b', '#3a2a22', '#e9dfc8', '#26364a'], K = ['#f2ead2', '#f0c477', '#5c7a45', '#f4ede0'];
  g.textAlign = 'center'; for (let k = 0; k < 4; k++) { const x = k * 128; g.fillStyle = '#7a5a3c'; g.fillRect(x, 0, 128, 256); g.fillStyle = B[k]; g.fillRect(x + 8, 8, 112, 240); g.fillStyle = K[k]; T[k].forEach((t, i) => { fit(g, t, k % 2 ? 0 : 1, 100, 34); g.fillText(t, x + 64, 72 + i * 50); }); g.fillRect(x + 28, 150, 72, 3); g.beginPath(); g.arc(x + 64, 196, 22, 0, 7); g.lineWidth = 4; g.strokeStyle = K[k]; g.stroke(); g.fillRect(x + 52, 192, 24, 8); }
});
const grassTex = () => canvasTex(512, 512, g => { const q = rng(21); g.fillStyle = '#dfe6cf'; g.fillRect(0, 0, 512, 512); for (let i = 0; i < 26000; i++) { const v = 150 + q() * 105 | 0; g.strokeStyle = `rgba(${v * .92 | 0},${v},${v * .7 | 0},.5)`; const x = q() * 512, y = q() * 512; g.beginPath(); g.moveTo(x, y); g.lineTo(x + q() * 5 - 2.5, y - 3 - q() * 6); g.stroke(); } });
const tuftTex = () => canvasTex(128, 128, g => { const q = rng(5); for (let i = 0; i < 46; i++) { const x = 18 + q() * 92, v = 140 + q() * 115 | 0; g.strokeStyle = `rgb(${v * .9 | 0},${v},${v * .6 | 0})`; g.lineWidth = 3; g.beginPath(); g.moveTo(x, 128); g.quadraticCurveTo(x, 80, x + (q() - .5) * 50, 20 + q() * 60); g.stroke(); } });
const asphaltSet = () => {
  const q = rng(4), S = 1024;
  const map = canvasTex(S, S, g => { g.fillStyle = '#56585b'; g.fillRect(0, 0, S, S); stains(g, S, 40, .3, q); for (let i = 0; i < 70000; i++) { const v = 50 + q() * 85 | 0; g.fillStyle = `rgba(${v},${v},${v + 3},.55)`; g.fillRect(q() * S, q() * S, 2, 2); } g.lineWidth = 2; for (let i = 0; i < 16; i++) { let x = q() * S, y = q() * S, t = q() * 6.3; g.strokeStyle = 'rgba(22,22,24,.6)'; g.beginPath(); g.moveTo(x, y); for (let k = 0; k < 14; k++) { t += (q() - .5) * 1.1; x += Math.cos(t) * 20; y += Math.sin(t) * 20; g.lineTo(x, y); } g.stroke(); } for (let i = 0; i < 3; i++) { g.fillStyle = 'rgba(34,35,38,.5)'; g.fillRect(q() * 800, q() * 800, 90 + q() * 130, 70 + q() * 80); } });
  const h = canvasTex(512, 512, g => { const p = rng(6); g.fillStyle = '#808080'; g.fillRect(0, 0, 512, 512); for (let i = 0; i < 42000; i++) { const v = p() * 255 | 0; g.fillStyle = `rgba(${v},${v},${v},.5)`; g.fillRect(p() * 512, p() * 512, 2, 2); } });
  return { map, n: normalOf(h, .9) };
};
const paveSet = () => {
  const S = 512, B = 32, q = rng(12), cells = []; for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) cells.push([x, y, q()]);
  const map = canvasTex(S, S, g => { g.fillStyle = '#7f786c'; g.fillRect(0, 0, S, S); for (const [x, y, v] of cells) { const c = 158 + v * 38 | 0; g.fillStyle = (x + (y >> 1) * 3) % 8 === 0 ? `rgb(${c - 10},${c - 48},${c - 66})` : `rgb(${c},${c - 5},${c - 17})`; g.fillRect(x * B + 1.5, y * B + 1.5, B - 3, B - 3); } stains(g, S, 14, .3, q); speckle(g, S, 5000, .1, q); });
  const h = canvasTex(S, S, g => { g.fillStyle = '#303030'; g.fillRect(0, 0, S, S); for (const [x, y, v] of cells) { const c = 150 + v * 60 | 0; g.fillStyle = `rgb(${c},${c},${c})`; g.fillRect(x * B + 2, y * B + 2, B - 4, B - 4); } });
  return { map, n: normalOf(h, 1.3) };
};
const roofTex = () => canvasTex(256, 256, g => { const q = rng(31); g.fillStyle = '#e4e4e0'; g.fillRect(0, 0, 256, 256); stains(g, 256, 14, .5, q); speckle(g, 256, 5000, .2, q); g.fillStyle = 'rgba(0,0,0,.16)'; g.fillRect(0, 0, 256, 2); g.fillRect(0, 0, 2, 256); });

const HS = ["ROSIE'S DINER", 'WAVE MART', 'STARLITE KARAOKE', 'BAY PHARMACY', 'BIG CLUCK CHICKEN', 'MOON ARCADE', 'FOGHORN COFFEE', "MILLER'S HARDWARE", 'WAVE HAIR SALON', 'SALT & RYE BAKERY', 'HARBOR DELI', 'GALAXY LAUNDROMAT', 'FIX-IT REPAIRS', 'GULL SEAFOOD', 'GREEN STEM FLORIST', "TONY'S PIZZA", 'MIDNIGHT COMICS', 'DOLPHIN OPTICAL', 'SMOKEHOUSE BBQ', 'PIER 9 GRILL', 'CORNER BOOKS', 'WINDY CYCLES', 'LUCKY LOTTO', 'BELFORD REALTY', 'HILLTOP BURGER', 'TIDEWATER BANK', 'SUNSET HOTEL', 'ANCHOR TAVERN'];
const VS = ['PIZZA', 'HOTEL', 'DRUGS', 'BAR', 'COFFEE', 'DINER', 'POOL', 'TATTOO', 'BOOKS', 'LOANS', 'GYM', 'DELI', 'CAFE', 'BBQ', 'LIQUOR', 'DENTAL'];
const FT = ['900 {}px "Liberation Sans"', '700 {}px "Liberation Serif"', '{}px "Black Han Sans"', 'italic 700 {}px "Liberation Serif"', 'italic 900 {}px "Liberation Sans"'];
const fit = (g, t, f, w, h) => { let s = h; do g.font = FT[f].replace('{}', s--); while (g.measureText(t).width > w && s > 14); }; // 칸에 맞는 글자 크기
const SC = [['#c93a2b', '#fff6e0'], ['#f0b429', '#3b1f12'], ['#1f6f63', '#f7f2dd'], ['#24457a', '#ffffff'], ['#f4efe2', '#b32b1e'], ['#7d2648', '#ffd8a8'], ['#1b1f27', '#6ff0d0'], ['#e8683c', '#fffdf4']];
function signTex() {
  return canvasTex(1024, 1024, g => {
    g.fillStyle = '#222'; g.fillRect(0, 0, 1024, 1024);
    g.textAlign = 'center'; g.textBaseline = 'middle';
    for (let k = 0; k < 32; k++) {
      const x = k % 4 * 256, y = (k / 4 | 0) * 64, c = k < 28 ? SC[(k * 5 + (k / 4 | 0)) % 8] : ['#f6f4ee', '#2d5f86'];
      g.fillStyle = c[0]; g.fillRect(x, y, 256, 64); g.fillStyle = c[1];
      if (k < 28) { g.fillRect(x + 5, y + 5, 246, 2); g.fillRect(x + 5, y + 57, 246, 2); }
      const t = k < 28 ? HS[k] : 'BLDG ' + 'ABCD'[k - 28]; fit(g, t, k * 3 % 5, 232, 42); g.fillText(t, x + 128, y + 34);
    }
    for (let k = 0; k < 16; k++) {
      const x = k * 64, c = SC[(k * 3 + 1) % 8], s = VS[k];
      for (let r = 0; r < 2; r++) {
        const y = 512 + r * 256, d = r ? SC[(k * 3 + 4) % 8] : c;
        g.fillStyle = d[0]; g.fillRect(x, y, 64, 256); g.fillStyle = d[1];
        const st = Math.min(48, 236 / s.length); g.font = `900 ${Math.min(46, st * 1.02) | 0}px "Liberation Sans"`;
        [...s].forEach((ch, i) => g.fillText(ch, x + 32, y + 129 + st * (i + .5 - s.length / 2)));
      }
    }
  });
}
// 도로 표지: 초록 거리 이름판 18개, 제한 속도, 주차 금지, 버스, 우편, 신문
const roadTex = () => canvasTex(512, 1024, g => {
  const A = ['SHORE DR', '1ST AVE', '2ND AVE', '3RD AVE', '4TH AVE', '5TH AVE', '6TH AVE', '7TH AVE', 'DOCK RD', 'NORTH ST', 'MAPLE ST', 'HILL ST', 'UNION ST', 'PARK ST', 'MARKET ST', 'CANNERY ST', 'PIER ST', 'SOUTH ST'];
  g.textAlign = 'center'; g.textBaseline = 'middle'; g.clearRect(0, 0, 512, 1024);
  A.forEach((t, k) => { const x = k % 2 * 256, y = (k >> 1) * 64; g.fillStyle = '#e8efe8'; g.fillRect(x, y, 256, 64); g.fillStyle = '#0d6b45'; g.fillRect(x + 4, y + 4, 248, 56); g.fillStyle = '#f4f8f2'; fit(g, t, 0, 226, 44); g.fillText(t, x + 128, y + 34); });
  const box = (x, c, f) => { g.fillStyle = f; g.beginPath(); g.roundRect(x, 580, 120, 156, 10); g.fill(); g.strokeStyle = c; g.lineWidth = 4; g.beginPath(); g.roundRect(x + 5, 585, 110, 146, 7); g.stroke(); g.fillStyle = c; }, T = (t, x, y, s) => { g.font = `900 ${s}px "Liberation Sans"`; g.fillText(t, x, y); };
  box(4, '#15181a', '#f3f3ee'); T('SPEED', 64, 610, 25); T('LIMIT', 64, 636, 25); T('30', 64, 690, 68);
  box(132, '#b3261e', '#f3f3ee'); T('NO', 192, 612, 32); T('PARKING', 192, 642, 20); T('8 AM TO', 192, 676, 20); T('6 PM', 192, 702, 22);
  box(260, '#f4f8f2', '#1d4f91'); T('BUS', 320, 620, 40); T('STOP', 320, 660, 34); T('ROUTE 9', 320, 706, 20);
  box(388, '#f4f8f2', '#0f1214'); T('ONE', 448, 636, 38); T('WAY', 448, 684, 38);
  g.fillStyle = '#23508f'; g.fillRect(0, 744, 256, 128); g.fillStyle = '#f2f4f2'; g.font = 'italic 900 58px "Liberation Sans"'; g.fillText('MAIL', 128, 798); g.fillStyle = '#c8372d'; g.fillRect(24, 838, 208, 8);
  g.fillStyle = '#e7e2d2'; g.fillRect(256, 744, 256, 128); g.fillStyle = '#1a1a1a'; g.font = '700 38px "Liberation Serif"'; g.fillText('The Bay Post', 384, 770, 236); g.fillRect(272, 794, 224, 3); g.fillStyle = '#8a8c88'; g.fillRect(272, 804, 104, 60); g.fillStyle = '#55564f'; for (let q = 0; q < 7; q++) g.fillRect(386, 804 + q * 9, 108 - q * 7 % 30, 4);
  ['HARBOR PARK', 'OLD MARKET'].forEach((t, i) => { const y = 876 + i * 64; g.fillStyle = '#121416'; g.fillRect(0, y, 256, 64); g.fillStyle = '#e8e8e4'; g.fillRect(0, y + 5, 256, 3); fit(g, t, 0, 168, 28); g.fillText(t, 100, y + 36); g.fillStyle = i ? '#c8a02c' : '#2f6fb0'; g.beginPath(); g.arc(220, y + 36, 20, 0, 7); g.fill(); g.fillStyle = '#fff'; g.font = '900 28px "Liberation Sans"'; g.fillText(i ? 'K' : '8', 220, y + 38); });
  g.fillStyle = '#16335f'; g.font = '900 34px "Liberation Sans"'; g.fillText('POLICE', 320, 945, 124); g.fillStyle = '#15171a'; g.font = '900 40px "Liberation Sans"'; g.fillText('TAXI', 448, 945); for (let q = 0; q < 32; q++) for (let r = 0; r < 2; r++) if ((q + r) % 2) g.fillRect(256 + q * 8, 976 + r * 8, 8, 8);
  g.fillStyle = '#c8372d'; g.fillRect(256, 876, 256, 40); g.fillStyle = '#fff3c4'; g.font = 'italic 900 30px "Liberation Sans"'; g.fillText('HOT DOGS  $3', 384, 898, 240);
});
// 비상계단과 울타리의 쇠살. 위 절반은 난간, 아래 절반은 발판
const railTex = () => canvasTex(128, 128, g => { g.fillStyle = '#fff'; for (let x = 4; x < 128; x += 16) g.fillRect(x, 0, 6, 64); g.fillRect(0, 0, 128, 8); g.fillRect(0, 54, 128, 7); for (let y = 66; y < 128; y += 10) g.fillRect(0, y, 128, 6); for (const x of [0, 61, 122]) g.fillRect(x, 64, 6, 64); });
// 차에 비치는 거리: R 벽 밝기, G 켜진 창, B 건물이 있는 곳
const streetTex = () => canvasTex(1024, 128, g => { const q = rng(41); g.fillStyle = '#000'; g.fillRect(0, 0, 1024, 128); for (let x = 0; x < 1024;) { const w = Math.min(26 + q() * 60 | 0, 1024 - x), h = q() < .16 ? 0 : 34 + q() * q() * 94, v = 90 + q() * 130 | 0; if (h) { g.fillStyle = `rgb(${v},0,255)`; g.fillRect(x, 128 - h, w, h); for (let yy = 128 - h + 5; yy < 116; yy += 8) for (let xx = x + 3; xx < x + w - 5; xx += 8) { g.fillStyle = `rgb(${v * .35 | 0},${q() < .4 ? 150 + q() * 105 | 0 : 0},255)`; g.fillRect(xx, yy, 5, 5); } } x += w; } });
const out = {}, put = (n, c) => out[n] = c.toDataURL('image/png');
for (const [k, s] of [['glass', 3], ['office', 5], ['brick', 7], ['deco', 9]]) { const t = facade(k, s); put(k, t.map); put(k + '_h', t.h); put(k + '_r', t.r); put(k + '_em', t.em); }
const sh = shopTex(); put('shop', sh.map); put('shop_em', sh.em); put('shop_r', sh.r); put('awning', awnTex()); put('leaf', sprayTex(11)); put('litter', litterTex()); put('board', boardTex()); put('needle', leafTex(1, 3)); put('grass', grassTex()); put('tuft', tuftTex()); put('roof', roofTex());
const as = asphaltSet(), pv = paveSet(); put('asphalt', as.map); put('asphalt_n', as.n); put('pave', pv.map); put('pave_n', pv.n); put('sign', signTex()); put('road', roadTex()); put('rail', railTex()); put('street', streetTex());
put('metal', canvasTex(64, 64, g => { for (let x = 0; x < 64; x++) { const v = 205 + Math.sin(x / 64 * Math.PI * 16) * 40 | 0; g.fillStyle = `rgb(${v},${v},${v})`; g.fillRect(x, 0, 1, 64); } }));
put('glow', canvasTex(64, 64, g => { const r = g.createRadialGradient(32, 32, 0, 32, 32, 32); r.addColorStop(0, '#fff'); r.addColorStop(.4, 'rgba(255,255,255,.35)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); }));
put('stripe', canvasTex(8, 64, g => { for (let k = 0; k < 4; k++) { g.fillStyle = k % 2 ? '#f4efe4' : '#cf4a34'; g.fillRect(0, k * 16, 8, 16); } }));
put('icon', canvasTex(1024, 1024, g => {
  const S = 1024, l = g.createLinearGradient(0, 0, 0, S); l.addColorStop(0, '#24457a'); l.addColorStop(.45, '#e8683c'); l.addColorStop(.68, '#ffc56b'); g.fillStyle = l; g.fillRect(0, 0, S, S);
  g.fillStyle = '#fff0c8'; g.beginPath(); g.arc(512, 520, 190, 0, 7); g.fill();
  const q = rng(8);
  for (const [col, b, m] of [['#8c4a58', 420, 260], ['#3a2f4d', 300, 300]]) for (let x = -20; x < S;) {
    const w = 70 + q() * 80, h = b * .5 + q() * m * (Math.abs(x + w / 2 - 512) > 170 ? 1.25 : .3); g.fillStyle = col; g.fillRect(x, 720 - h, w, h + 10);
    if (b < 400) { g.fillStyle = '#ffd98f'; for (let yy = 740 - h; yy < 690; yy += 34) for (let xx = x + 14; xx < x + w - 18; xx += 28) if (q() < .5) g.fillRect(xx, yy, 13, 18); }
    x += w + 6;
  }
  g.fillStyle = '#1b2233'; g.fillRect(0, 712, S, 312); g.fillStyle = '#2b3448'; g.beginPath(); g.moveTo(380, 712); g.lineTo(644, 712); g.lineTo(1010, S); g.lineTo(14, S); g.fill();
  g.fillStyle = '#c93a2b'; g.beginPath(); g.moveTo(300, 905); g.lineTo(318, 800); g.quadraticCurveTo(326, 775, 352, 770); g.lineTo(392, 695); g.quadraticCurveTo(402, 680, 424, 680); g.lineTo(600, 680); g.quadraticCurveTo(622, 680, 632, 695); g.lineTo(672, 770); g.quadraticCurveTo(698, 775, 706, 800); g.lineTo(724, 905); g.fill();
  g.fillStyle = '#1a2436'; g.beginPath(); g.moveTo(388, 768); g.lineTo(420, 704); g.lineTo(604, 704); g.lineTo(636, 768); g.fill();
  g.fillStyle = '#0d1220'; g.fillRect(318, 900, 92, 60); g.fillRect(614, 900, 92, 60); g.fillStyle = '#8e2419'; g.fillRect(300, 880, 424, 34);
  g.fillStyle = '#ffdf9a'; g.fillRect(326, 806, 82, 34); g.fillRect(616, 806, 82, 34); g.fillStyle = '#f4efe2'; g.fillRect(452, 832, 120, 36);
}));
return out;
