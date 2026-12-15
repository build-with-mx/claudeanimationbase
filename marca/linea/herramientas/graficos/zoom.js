const fs=require('fs');const {chromium}=require('playwright');
(async()=>{const [svgp,out,W,x,y,w,h,fondo]=process.argv.slice(2);
const b=await chromium.launch();const p=await b.newPage();
let s=fs.readFileSync(svgp,'utf8').replace(/^<\?xml[^>]*>\s*/,'');
const m=s.match(/width="([\d.]+)mm" height="([\d.]+)mm"/);const Wm=+m[1],Hm=+m[2];const Wp=+W,Hp=Math.round(Wp*Hm/Wm);
s=s.replace(/width="[\d.]+mm" height="[\d.]+mm"/,`width="${Wp}" height="${Hp}"`);
await p.setViewportSize({width:+w,height:+h});
await p.setContent(`<html><body style="margin:0;background:${fondo||'#9b9b9b'}"><div style="position:absolute;left:${-x}px;top:${-y}px">${s}</div></body></html>`);
await p.screenshot({path:out});await b.close();})();
