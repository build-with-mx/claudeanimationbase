// De una página HTML a PDF tamaño carta, con Chromium sin pantalla (Playwright).
// node pdf.js <pagina.html> <salida.pdf>
// Cada hoja es un bloque .pagina de tamaño fijo: si a alguna no le cabe su contenido, avisa y termina con error.
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const [html, out] = process.argv.slice(2);
  const b = await chromium.launch();
  try {
    const p = await b.newPage();
    p.on('pageerror', e => console.log('pageerror', e.message));
    await p.goto('file://' + path.resolve(html));
    await p.evaluate(() => document.fonts.ready);
    const hojas = await p.evaluate(() => [...document.querySelectorAll('.pagina')].map(s => {
      const m = s.querySelector('main'), f = s.querySelector('footer');
      let fin = 0;                                    // hasta dónde llega el contenido de la hoja
      for (const e of m.children) fin = Math.max(fin, e.getBoundingClientRect().bottom);
      return Math.round((f.getBoundingClientRect().top - fin) / 96 * 25.4);     // mm libres antes del pie
    }));
    console.log('espacio libre por hoja (mm):', hojas.join(', '));
    await p.pdf({ path: out, format: 'Letter', printBackground: true, preferCSSPageSize: true });
    if (hojas.some(x => x < 0)) { console.log('ERROR: a una hoja no le cabe su contenido'); process.exitCode = 1; }
  } finally { await b.close(); }
})().catch(e => { console.error(e); process.exit(1); });
