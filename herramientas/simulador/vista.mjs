// Dibuja en 3D las escenas exportadas por el simulador. Es una aproximación: NO es el motor de Roblox.
//   node herramientas/simulador/vista.mjs .herramientas/vista escena1 escena2
// Usa three.js (npm i three, dentro de .herramientas/vista) y el Chromium de Playwright.
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { join, extname } from 'node:path';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const [dir, ...escenas] = process.argv.slice(2);

const pagina = `<!doctype html><meta charset=utf8><style>body{margin:0;overflow:hidden;background:#000}#g{position:absolute;inset:0;font-family:"DejaVu Sans","Liberation Sans",sans-serif,"Noto Color Emoji";font-weight:700}
#g div{position:absolute;box-sizing:border-box;display:flex;align-items:center;justify-content:center;white-space:nowrap;overflow:hidden;text-shadow:0 0 2px #000}canvas{display:block}</style>
<div id=c></div><div id=g></div>
<script type=importmap>{"imports":{"three":"/node_modules/three/build/three.module.js","x/":"/node_modules/three/examples/jsm/"}}</script>
<script type=module>
import * as T from 'three';
import {EffectComposer} from 'x/postprocessing/EffectComposer.js';
import {RenderPass} from 'x/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'x/postprocessing/UnrealBloomPass.js';
import {OutputPass} from 'x/postprocessing/OutputPass.js';
const geo={Block:new T.BoxGeometry(1,1,1),Ball:new T.SphereGeometry(.5,20,14),Cylinder:new T.CylinderGeometry(.5,.5,1,24).rotateZ(Math.PI/2),Wedge:new T.BoxGeometry(1,1,1)};
const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});document.getElementById('c').append(r.domElement);
r.shadowMap.enabled=true;r.toneMapping=T.ACESFilmicToneMapping;
let sem=1;const az=()=>(sem=sem*48271%2147483647)/2147483647;
const punto=document.createElement('canvas');punto.width=punto.height=64;{const k=punto.getContext('2d');const g=k.createRadialGradient(32,32,0,32,32,32);g.addColorStop(0,'#fff');g.addColorStop(1,'#fff0');k.fillStyle=g;k.fillRect(0,0,64,64)}
const tex=new T.CanvasTexture(punto);
window.dibujar=f=>{
 const W=f.ancho,H=f.alto;r.setSize(W,H);
 const s=new T.Scene();s.background=new T.Color(0x9fb4c8);s.fog=new T.Fog(0xb8b49c,120,700);
 s.add(new T.HemisphereLight(0xcfe0ff,0x6b5a40,1.5));
 const sol=new T.DirectionalLight(0xffe2b0,2.6);sol.position.set(f.cam[3]+70,120,f.cam[5]+50);sol.target.position.set(f.cam[3],0,f.cam[5]);sol.castShadow=true;
 sol.shadow.mapSize.set(2048,2048);Object.assign(sol.shadow.camera,{left:-90,right:90,top:90,bottom:-90,far:400});sol.shadow.bias=-.0006;s.add(sol,sol.target);
 for(const p of f.piezas){
  const [x,y,z,a,b,c,d,e,g,h,i,j,sx,sy,sz,cr,cg,cb,tr,forma,mat,extra]=p;
  const col=new T.Color().setRGB(cr,cg,cb,T.SRGBColorSpace);const neon=mat==='Neon';
  if(tr<.99){
   const vidrio=mat==='Glass'||mat==='Ice'||mat==='ForceField';
   const m=neon?new T.MeshBasicMaterial({color:col.clone().multiplyScalar(1.35)}):new T.MeshStandardMaterial({color:col,roughness:mat==='Metal'?.35:vidrio?.15:.9,metalness:mat==='Metal'?.6:0,flatShading:forma==='Block'});
   const t=mat==='ForceField'?Math.max(tr,.6):tr;if(t>0){m.transparent=true;m.opacity=1-t;m.depthWrite=false}
   const o=new T.Mesh(geo[forma]||geo.Block,m);o.matrixAutoUpdate=false;o.castShadow=!neon&&!vidrio;o.receiveShadow=!neon;
   const q=forma==='Cylinder'?Math.min(sy,sz):0,by=q||sy,bz=q||sz;
   if(forma==='Ball'){const v=Math.min(sx,sy,sz);o.matrix.set(a*v,b*v,c*v,x,d*v,e*v,g*v,y,h*v,i*v,j*v,z,0,0,0,1)}
   else o.matrix.set(a*sx,b*by,c*bz,x,d*sx,e*by,g*bz,y,h*sx,i*by,j*bz,z,0,0,0,1);
   s.add(o);
   if(extra==='cara')for(const k of[-.22,.22]){const ojo=new T.Mesh(geo.Block,new T.MeshBasicMaterial({color:0x111111}));ojo.matrixAutoUpdate=false;ojo.matrix.multiplyMatrices(new T.Matrix4().set(a,b,c,x,d,e,g,y,h,i,j,z,0,0,0,1),new T.Matrix4().compose(new T.Vector3(k,.1,-.61),new T.Quaternion(),new T.Vector3(.16,.26,.04)));s.add(ojo)}
  }
  if(extra==='fuego')for(let k=0;k<14;k++){const m=new T.Sprite(new T.SpriteMaterial({map:tex,color:k%3?0xff6a10:0xffd040,blending:T.AdditiveBlending,depthWrite:false,opacity:.75}));const v=Math.max(sx,2);m.position.set(x+(az()-.5)*v,y+az()*v*1.3,z+(az()-.5)*v);m.scale.setScalar(v*(.35+az()*.6));s.add(m)}
 }
 for(const l of f.luces.slice(-12)){const o=new T.PointLight(new T.Color(l[3],l[4],l[5]),l[7]*l[6]*.9,l[6]*1.3,1.7);o.position.set(l[0],l[1],l[2]);s.add(o)}
 for(const e of f.emisiones){sem=Math.floor(e.p[0]*77+e.n*13+9999)||7;const k=e.edad/e.vida;
  for(let n=0;n<e.n;n++){const u=az()*2-1,w=az()*6.283,q=Math.sqrt(1-u*u),v=e.v*(.4+.6*az())*(1-Math.exp(-3*e.edad))/3;
   const c=e.c2&&k>.3?e.c2:e.c;const m=new T.Sprite(new T.SpriteMaterial({map:tex,color:new T.Color(c[0],c[1],c[2]),transparent:true,opacity:(1-k)*(e.humo?.35:.9),depthWrite:false,blending:e.humo?T.NormalBlending:T.AdditiveBlending}));
   m.position.set(e.p[0]+q*Math.cos(w)*v,e.p[1]+u*v+e.g*e.edad*e.edad/2,e.p[2]+q*Math.sin(w)*v);m.scale.setScalar(e.humo?e.s*(1+k)*1.6:e.s*(1-k)*1.3+.05);s.add(m)}}
 const cam=new T.PerspectiveCamera(70,W/H,.1,2000);cam.position.set(f.cam[0],f.cam[1],f.cam[2]);cam.lookAt(f.cam[3],f.cam[4],f.cam[5]);cam.updateMatrixWorld();
 const comp=new EffectComposer(r);comp.addPass(new RenderPass(s,cam));comp.addPass(new UnrealBloomPass(new T.Vector2(W,H),.45,.5,.85));comp.addPass(new OutputPass());comp.setSize(W,H);comp.render();comp.dispose();
 s.traverse(o=>o.material&&o.material.dispose());
 const g=document.getElementById('g');g.innerHTML='';const rgba=c=>'rgba('+c.join(',')+')';
 const poner=(t,x,y,w,h,st)=>{const e=document.createElement('div');Object.assign(e.style,{left:x+'px',top:y+'px',width:w+'px',height:h+'px'},st);if(t){const sp=document.createElement('span');sp.textContent=t;e.append(sp);g.append(e);let z=Math.min(h*(1-2*(st.pad||0))*.82,90,st.max||999);sp.style.fontSize=z+'px';const an=sp.getBoundingClientRect().width,li=w*(1-2*(st.pad||0));if(an>li)sp.style.fontSize=z*li/an+'px'}else g.append(e)};
 for(const t of f.textos){const v=new T.Vector3(t[0],t[1],t[2]).project(cam);if(v.z<1&&t[7]>.05)poner(t[3],(v.x+1)/2*W-60,(1-v.y)/2*H-15,120,Math.max(18,t[8]*.8),{color:rgba([t[4]*255,t[5]*255,t[6]*255,t[7]]),overflow:'visible'})}
 for(const q of f.gui)poner(q.t,q.x,q.y,q.w,q.h,{background:q.bg?rgba(q.bg):'none',color:q.tc?rgba(q.tc):'#fff',borderRadius:q.r+'px',border:q.b?q.b[3]+'px solid rgb('+q.b.slice(0,3)+')':'none',justifyContent:q.izq?'flex-start':'center',pad:q.p,max:q.max});
};window.listo=1;
</script>`;
const tipos = { '.js': 'text/javascript', '.html': 'text/html' };
const srv = createServer((q, a) => {
  if (q.url === '/') { a.setHeader('content-type', 'text/html'); return a.end(pagina); }
  const f = join(dir, decodeURIComponent(q.url.split('?')[0]));
  if (f.includes('..') || !existsSync(f)) { a.statusCode = 404; return a.end(); }
  a.setHeader('content-type', tipos[extname(f)] || 'application/octet-stream'); a.end(readFileSync(f));
}).listen(0);
const url = `http://127.0.0.1:${srv.address().port}/`;
const nav = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
// Tres páginas a la vez, cada una con un tercio de los cuadros.
const trabajos = escenas.flatMap((n) => [0, 1, 2].map((k) => [n, k]));
await Promise.all(trabajos.map(async ([n, k]) => {
  const p = await nav.newPage();
  p.on('pageerror', (e) => console.log('error', n, e.message));
  await p.goto(url); await p.waitForFunction('window.listo');
  const fotos = JSON.parse(readFileSync(join(dir, `${n}.json`), 'utf8'));
  for (const [i, f] of fotos.entries()) {
    if (i % 3 !== k) continue;
    await p.setViewportSize({ width: f.ancho, height: f.alto });
    await p.evaluate((x) => window.dibujar(x), f);
    writeFileSync(join(dir, `${n}-${String(i).padStart(3, '0')}-${f.nombre}.png`), await p.screenshot());
  }
}));
await nav.close(); srv.close();
