function rng(seed) {
  return () => {
    seed = seed + 0x6D2B79F5 | 0;
    let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}
// ---------- 텍스처 ----------
function canvasTex(w, h, draw, repeat = true, srgb = true) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  draw(c.getContext('2d'), w, h);
  return c;
}
const LIT = ['#ffd98f', '#ffe7bb', '#ffc56b', '#cfe6ff', '#fff3d6'];

function facade(kind, seed) {
  const R = rng(seed), S = 256, C = 32, win = [];
  for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) win.push({ x: x * C, y: y * C, lit: R() < (kind === 'glass' ? .3 : .38), col: LIT[R() * LIT.length | 0], s: R() });
  const rect = { glass: [1, 2, 30, 26], office: [4, 7, 24, 17], brick: [8, 8, 16, 17], apt: [3, 7, 26, 18] }[kind];
  const map = canvasTex(S, S, g => {
    g.fillStyle = { glass: '#dfe8ea', office: '#f1ede4', brick: '#efe3d8', apt: '#f6f4ee' }[kind]; g.fillRect(0, 0, S, S);
    if (kind === 'brick') { g.fillStyle = 'rgba(90,40,20,.12)'; for (let y = 0; y < S; y += 4) { g.fillRect(0, y, S, 1); for (let x = (y / 4 % 2) * 5; x < S; x += 10) g.fillRect(x, y, 1, 4); } }
    for (const w of win) {
      const [a, b, c, d] = rect, gr = g.createLinearGradient(0, w.y + b, 0, w.y + b + d);
      const base = kind === 'glass' ? ['#7fa6b8', '#3d6076'] : ['#5f7c8c', '#2c3e4c'];
      gr.addColorStop(0, base[0]); gr.addColorStop(1, base[1]);
      g.fillStyle = gr; g.fillRect(w.x + a, w.y + b, c, d);
      g.fillStyle = `rgba(255,255,255,${w.s * .16})`; g.fillRect(w.x + a, w.y + b, c, d);
      if (kind === 'apt') { g.fillStyle = '#c9ced0'; g.fillRect(w.x, w.y + 24, C, 5); g.fillStyle = '#aab3b8'; g.fillRect(w.x + 15, w.y + 7, 1, 17); }
      else if (kind === 'office') { g.fillStyle = 'rgba(0,0,0,.16)'; g.fillRect(w.x, w.y + 28, C, 2); g.fillStyle = '#d5d2ca'; g.fillRect(w.x + 15, w.y + 7, 2, 17); }
      else if (kind === 'brick') { g.fillStyle = '#d8cfc4'; g.fillRect(w.x + 6, w.y + 25, 20, 3); g.fillRect(w.x + 15, w.y + 8, 2, 17); if (w.s > .7) { g.fillStyle = '#e9ecec'; g.fillRect(w.x + 24, w.y + 14, 7, 8); g.fillStyle = '#99a3a6'; g.fillRect(w.x + 25, w.y + 16, 5, 4); } }
      else { g.fillStyle = 'rgba(20,40,52,.35)'; g.fillRect(w.x, w.y + 28, C, 4); }
    }
  });
  const em = canvasTex(S, S, g => {
    g.fillStyle = '#000'; g.fillRect(0, 0, S, S);
    for (const w of win) if (w.lit) { const [a, b, c, d] = rect; g.globalAlpha = .45 + w.s * .55; g.fillStyle = w.col; g.fillRect(w.x + a, w.y + b, c, d); g.globalAlpha = 1; g.fillStyle = '#000'; g.fillRect(w.x + 15, w.y + b, 1, d); }
  });
  return { map, em };
}

function shopTex() {
  const draw = night => (g, W, H) => {
    g.fillStyle = night ? '#000' : '#6d655c'; g.fillRect(0, 0, W, H);
    const cols = ['#d9543c', '#2f7d6b', '#e0a43a', '#355a8c', '#8c3f5a', '#5c7f3e', '#d0cabb', '#c4703a'];
    for (let k = 0; k < 8; k++) {
      const x = k * 128;
      if (!night) { g.fillStyle = '#3a3f42'; g.fillRect(x + 4, 34, 120, 94); }
      const gr = g.createLinearGradient(0, 40, 0, 124);
      if (k === 5) { g.fillStyle = night ? '#000' : '#9aa3a5'; g.fillRect(x + 8, 40, 112, 88); if (!night) { g.fillStyle = 'rgba(0,0,0,.15)'; for (let y = 42; y < 128; y += 6) g.fillRect(x + 8, y, 112, 2); } }
      else {
        gr.addColorStop(0, night ? '#ffe9bd' : '#a9c3c8'); gr.addColorStop(1, night ? '#c98d4a' : '#54696e');
        g.fillStyle = gr; g.fillRect(x + 8, 40, 70, 82); g.fillRect(x + 84, 40, 36, 88);
        g.fillStyle = night ? 'rgba(60,30,10,.6)' : 'rgba(30,30,30,.45)';
        for (let i = 0; i < 6; i++) g.fillRect(x + 12 + i * 11, 88 + (i * 37 + k * 13) % 18, 8, 34);
      }
      if (!night) { for (let i = 0; i < 8; i++) { g.fillStyle = i % 2 ? '#f3eee2' : cols[k]; g.fillRect(x + i * 16, 14, 16, 24); } }
    }
  };
  return { map: canvasTex(1024, 128, draw(false)), em: canvasTex(1024, 128, draw(true)) };
}

const HS = ['등대국밥', '새벽편의점', '별빛노래방', '바다약국', '고래치킨', '달PC방', '안개커피', '김반장철물', '파도미용실', '소금빵집', '항구분식', '은하세탁', '만물수선', '갈매기횟집', '초록꽃집', '북극냉면', '한밤만화', '돌고래안경', '연탄구이', '부둣가식당', '모퉁이책방', '바람자전거', '행운복권', '해무부동산', '정가네김밥', '물결은행', '노을호텔', '샛별학원'];
const VS = ['국밥', '노래방', '약국', '치킨', '커피', '여관', '당구장', '한의원', '횟집', '만화방', '사우나', '학원', '세탁소', '호프', '분식', '치과'];
const SC = [['#c93a2b', '#fff6e0'], ['#f0b429', '#3b1f12'], ['#1f6f63', '#f7f2dd'], ['#24457a', '#ffffff'], ['#f4efe2', '#b32b1e'], ['#7d2648', '#ffd8a8'], ['#1b1f27', '#6ff0d0'], ['#e8683c', '#fffdf4']];
function signTex() {
  return canvasTex(1024, 1024, g => {
    g.fillStyle = '#222'; g.fillRect(0, 0, 1024, 1024);
    g.textAlign = 'center'; g.textBaseline = 'middle';
    for (let k = 0; k < 32; k++) {
      const x = k % 4 * 256, y = (k / 4 | 0) * 64, c = k < 28 ? SC[(k * 5 + (k / 4 | 0)) % 8] : ['#f6f4ee', '#2d5f86'];
      g.fillStyle = c[0]; g.fillRect(x, y, 256, 64); g.fillStyle = c[1];
      if (k < 28) { g.fillRect(x + 5, y + 5, 246, 2); g.fillRect(x + 5, y + 57, 246, 2); }
      g.font = '40px "Black Han Sans", sans-serif'; g.fillText(k < 28 ? HS[k] : 101 + k - 28 + '동', x + 128, y + 35, 230);
    }
    for (let k = 0; k < 16; k++) {
      const x = k * 64, c = SC[(k * 3 + 1) % 8], s = VS[k];
      for (let r = 0; r < 2; r++) {
        const y = 512 + r * 256, d = r ? SC[(k * 3 + 4) % 8] : c;
        g.fillStyle = d[0]; g.fillRect(x, y, 64, 256); g.fillStyle = d[1];
        g.font = '48px "Black Han Sans", sans-serif';
        const st = 230 / s.length; [...s].forEach((ch, i) => g.fillText(ch, x + 32, y + 16 + st * (i + .5)));
      }
    }
  }, false);
}
const out = {}, put = (n, c) => out[n] = c.toDataURL('image/png');
for (const [k, s] of [['glass', 3], ['office', 5], ['brick', 7], ['apt', 9]]) { const t = facade(k, s); put(k, t.map); put(k + '_em', t.em); }
const sh = shopTex(); put('shop', sh.map); put('shop_em', sh.em); put('sign', signTex());
put('pave', canvasTex(128, 128, g => { g.fillStyle = '#b9b2a5'; g.fillRect(0, 0, 128, 128); for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { const v = 172 + (x * 7 + y * 13) % 5 * 7; g.fillStyle = `rgb(${v + 10},${v + 4},${v - 8})`; g.fillRect(x * 16 + 1, y * 16 + 1, 14, 14); } }));
put('metal', canvasTex(64, 64, g => { for (let x = 0; x < 64; x++) { const v = 205 + Math.sin(x / 64 * Math.PI * 16) * 40 | 0; g.fillStyle = `rgb(${v},${v},${v})`; g.fillRect(x, 0, 1, 64); } }));
put('asphalt', canvasTex(256, 256, g => { g.fillStyle = '#4c4f54'; g.fillRect(0, 0, 256, 256); const q = rng(4); for (let i = 0; i < 5000; i++) { const v = 62 + q() * 40 | 0; g.fillStyle = `rgba(${v},${v},${v + 4},.5)`; g.fillRect(q() * 256, q() * 256, 2, 2); } }));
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
