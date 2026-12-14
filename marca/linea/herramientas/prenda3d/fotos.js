// Hornea la oclusión ambiental y toma fotos / cuadros del visor con Chromium sin pantalla.
// node fotos.js ao <visor.html> <ao.png> [lado=1024] [k=160]
// node fotos.js fotos <visor.html> <carpeta> <ancho> <alto> <dpr> yaw,pitch,zoom,ty[,nombre] ...
// node fotos.js giro <visor.html> <carpeta> <ancho> <alto> <cuadros>
// node fotos.js pagina <pagina.html> <salida.png> <ancho> <alto> [dpr=2]     (captura una página completa, aunque mida más que <alto>; p. ej. la hoja de presentación)
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const [mode,html,out,...r]=process.argv.slice(2);
const b=await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
try{
 if(mode=='ao'){const p=await b.newPage({viewport:{width:256,height:256}});p.on('pageerror',e=>console.log('pageerror',e.message));p.on('console',m=>{if(m.type()=='error')console.log('console',m.text())});
  await p.goto('file://'+html+`?bake=${r[0]||1024}&k=${r[1]||160}`);await p.waitForFunction(()=>document.title=='AO'||document.title.startsWith('ERROR'),null,{timeout:600000});
  const d=await p.evaluate(()=>window.__ao);if(!d)throw new Error(await p.title());fs.writeFileSync(out,Buffer.from(d.split(',')[1],'base64'));console.log('ao',out)}
 else if(mode=='pagina'){const p=await b.newPage({viewport:{width:+r[0],height:+r[1]},deviceScaleFactor:+r[2]||2});p.on('pageerror',e=>console.log('pageerror',e.message));
  await p.goto('file://'+html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:out,fullPage:true});console.log('pagina',out)}
 else{const W=+r[0],H=+r[1];const dpr=mode=='fotos'?(+r[2]||2):1;
  const p=await b.newPage({viewport:{width:W,height:H},deviceScaleFactor:1});p.on('pageerror',e=>console.log('pageerror',e.message));p.on('console',m=>{if(m.type()=='error')console.log('console',m.text())});
  await p.setViewportSize({width:W*dpr,height:H*dpr});
  await p.goto('file://'+html+'?cap=1&dpr=1');await p.waitForFunction(()=>document.title.startsWith('LISTO')||document.title.startsWith('ERROR'),null,{timeout:300000});
  console.log(await p.title());fs.mkdirSync(out,{recursive:true});
  if(mode=='fotos'){for(const s of r.slice(3)){const [yaw,pitch,zoom,ty,name]=s.split(',');
    await p.evaluate(([a,b,c,d])=>window.__set(a,b,c,d),[+yaw,+pitch,+zoom,+ty]);await p.screenshot({path:`${out}/${name||('v'+yaw)}.png`});console.log('foto',name||yaw)}}
  else{const n=+r[2];for(let i=0;i<n;i++){await p.evaluate(([a])=>window.__set(a,5,1.0,0),[360*i/n]);await p.screenshot({path:`${out}/f${String(i).padStart(3,'0')}.png`})}console.log('giro',n)}}
}finally{await b.close()}})().catch(e=>{console.error(e);process.exit(1)});
