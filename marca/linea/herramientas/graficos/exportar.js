// SVG → PDF vectorial a tamaño real, y vistas previas PNG sobre fondos de color.
// Uso (lo llama dibujo.pdf_y_vistas): NODE_PATH=$(npm root -g) node exportar.js '<json>'
//   json = {svgs: [rutas], vistas: carpeta o null, fondos: ['#9b9b9b', ...], ancho: px}
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

(async () => {
  const a = JSON.parse(process.argv[2]);
  const navegador = await chromium.launch();
  const pagina = await navegador.newPage();
  for (const ruta of a.svgs) {
    const svg = fs.readFileSync(ruta, 'utf8').replace(/^<\?xml[^>]*>\s*/, '');
    const m = svg.match(/width="([\d.]+)mm" height="([\d.]+)mm"/);
    const W = parseFloat(m[1]), H = parseFloat(m[2]);
    // PDF: la página mide lo mismo que el dibujo; Chromium conserva los trazados como vectores
    await pagina.setContent(`<html><head><style>@page{size:${W}mm ${H}mm;margin:0}
      html,body{margin:0;padding:0;background:transparent}svg{display:block}</style></head><body>${svg}</body></html>`);
    await pagina.pdf({ path: ruta.replace(/\.svg$/, '.pdf'), width: `${W}mm`, height: `${H}mm`,
      printBackground: false, preferCSSPageSize: true });
    if (!a.vistas) continue;
    fs.mkdirSync(a.vistas, { recursive: true });
    const w = a.ancho, h = Math.round(a.ancho * H / W);
    await pagina.setViewportSize({ width: w, height: h });
    const base = path.basename(ruta, '.svg');
    for (const [i, fondo] of a.fondos.entries()) {
      const s2 = svg.replace(/width="[\d.]+mm" height="[\d.]+mm"/, `width="${w}" height="${h}"`);
      await pagina.setContent(`<html><body style="margin:0;background:${fondo}">${s2}</body></html>`);
      await pagina.screenshot({ path: path.join(a.vistas, `${base}-fondo${i + 1}.png`) });
    }
    console.log(base);
  }
  await navegador.close();
})().catch((e) => { console.error(e); process.exit(1); });
