// tools/textures.js의 그림을 assets/*.png로 굽는다. 실행: node tools/bake.mjs (playwright 필요)
import { createRequire } from 'module'; import fs from 'fs';
const root = new URL('..', import.meta.url).pathname;
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
const code = fs.readFileSync(root + 'tools/textures.js', 'utf8'), font = fs.readFileSync(root + 'assets/font/BlackHanSans-Regular.ttf').toString('base64');
const b = await chromium.launch(), p = await b.newPage();
const out = await p.evaluate(async ({ code, font }) => {
  const f = new FontFace('Black Han Sans', `url(data:font/ttf;base64,${font})`); await f.load(); document.fonts.add(f);
  return new Function(code)();
}, { code, font });
for (const k in out) fs.writeFileSync(root + (k === 'icon' ? 'assets/' : 'assets/tex/') + k + '.png', Buffer.from(out[k].split(',')[1], 'base64'));
await b.close();
