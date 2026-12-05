// node render.cjs in.html out.png  (2000x2000, same approach as the roadmap image)
const puppeteer = require('/private/var/www/gritgiggs/node_modules/puppeteer');
(async () => {
  const [src, out] = process.argv.slice(2);
  const b = await puppeteer.launch({ headless: true });
  const p = await b.newPage();
  await p.setViewport({ width: 2000, height: 2000, deviceScaleFactor: 1 });
  await p.goto('file://' + require('path').resolve(src), { waitUntil: 'networkidle0' });
  await p.evaluate(() => document.fonts.ready);
  await p.screenshot({ path: out });
  await b.close();
})();
