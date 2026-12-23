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
// 벽, 길, 풀은 tools/raw에 밑그림만 두고 tools/materials.py가 실제 재질로 완성한다
const raw = /^(glass|office|brick|deco|shop)(_h|_r)?$/; fs.mkdirSync(root + 'tools/raw', { recursive: true }); fs.writeFileSync(root + 'tools/raw/.gdignore', '');
const skip = ['asphalt', 'asphalt_n', 'pave', 'pave_n', 'grass'];
for (const k in out) if (!skip.includes(k)) fs.writeFileSync(root + (raw.test(k) ? 'tools/raw/' : k === 'icon' ? 'assets/' : 'assets/tex/') + k + '.png', Buffer.from(out[k].split(',')[1], 'base64'));
await b.close();
