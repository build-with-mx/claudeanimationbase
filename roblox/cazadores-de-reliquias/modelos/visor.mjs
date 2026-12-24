// Retratos de modelos de pixel art. Uso: node visor.mjs plan.json carpeta
// plan = { modelos:{nombre:ruta sin extensión}, fotos:[{n, ancho, alto, fondo, camara:[x,y,z], mira:[x,y,z], fov, brillo, luz, sala, cosas:[{modelo, pose, en:[x,y,z], giro}], extra:[…]}] }
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { join, extname, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const [plan, sal, parte = 0, partes = 1] = process.argv.slice(2);
const P = JSON.parse(readFileSync(plan));
const fotos = P.fotos.filter((_, i) => i % partes === +parte);
const V3 = join(dirname(fileURLToPath(import.meta.url)), '../../../.herramientas/vista');
const pagina = `<!doctype html><meta charset=utf8><style>body{margin:0;overflow:hidden;background:#000}canvas{display:block}</style>
<script type=importmap>{"imports":{"three":"/node_modules/three/build/three.module.js","x/":"/node_modules/three/examples/jsm/"}}</script>
<script type=module>
import * as T from 'three';
import {GLTFLoader} from 'x/loaders/GLTFLoader.js';
import {RoomEnvironment} from 'x/environments/RoomEnvironment.js';
import {EffectComposer} from 'x/postprocessing/EffectComposer.js';
import {RenderPass} from 'x/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'x/postprocessing/UnrealBloomPass.js';
import {OutputPass} from 'x/postprocessing/OutputPass.js';
const P=await (await fetch('/plan')).json();
const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});document.body.append(r.domElement);
r.shadowMap.enabled=true;r.shadowMap.type=T.PCFSoftShadowMap;r.toneMapping=T.NoToneMapping;
const amb=new T.PMREMGenerator(r).fromScene(new RoomEnvironment(),.04).texture;
const vuelta=new T.Matrix4().makeScale(-1,1,-1),M={};
for(const n of P.modelos){const ficha=await (await fetch('/m/'+n+'.json')).json(),g=await new GLTFLoader().loadAsync('/m/'+n+'.glb');g.scene.updateMatrixWorld(true);
 const ms={};g.scene.traverse(o=>{if(o.isMesh)ms[o.name]=o});
 M[n]=ficha.piezas.map(z=>{const o=ms[z.nombre]||ms[z.nombre.replace(/[^\\w-]/g,'')];if(!o){console.error('falta '+z.nombre);return null}
  const G=o.geometry.clone().applyMatrix4(o.matrixWorld).applyMatrix4(vuelta);let m;
  if(z.luz){m=new T.MeshBasicMaterial({color:new T.Color(z.color).multiplyScalar(P.neon||1)});m.color2=m.color.clone()}else{m=o.material.clone();for(const k of ['map','roughnessMap','metalnessMap'])if(m[k]){m[k].magFilter=T.NearestFilter;m[k].minFilter=T.LinearMipmapLinearFilter;m[k].generateMipmaps=true;m[k].anisotropy=8;m[k].needsUpdate=true}m.envMapIntensity=.55}
  return {z,G,m}}).filter(Boolean)}
const mat4=(o)=>{const e=new T.Euler(...(o.rot||[0,0,0]).map(a=>a*Math.PI/180),'YXZ');return new T.Matrix4().compose(new T.Vector3(...(o.pos||[0,0,0])),new T.Quaternion().setFromEuler(e),new T.Vector3(1,1,1))};
function monta(s,c){const L=M[c.modelo],pose=c.pose||{},W={},por={};for(const p of L)if(p.z.junta)por[p.z.nombre]=p;
 const raiz=new T.Matrix4().multiplyMatrices(new T.Matrix4().makeTranslation(...(c.en||[0,0,0])),new T.Matrix4().makeRotationY((c.giro||0)*Math.PI/180));if(c.rot)raiz.multiply(mat4({rot:c.rot}));if(c.escala)raiz.scale(new T.Vector3(c.escala,c.escala,c.escala));if(c.solo){const a=L.find(p=>p.z.nombre===c.solo).z.centro;raiz.multiply(new T.Matrix4().makeTranslation(-a[0],-a[1],-a[2]))}
 const mundo=n=>{if(!n)return raiz;if(W[n])return W[n];const p=por[n]||L.find(q=>q.z.nombre===n);if(!p)return raiz;const a=p.z.articulacion,o=pose[n];let w=mundo(p.z.padre).clone();if(o){w.multiply(new T.Matrix4().makeTranslation(...a)).multiply(mat4(o)).multiply(new T.Matrix4().makeTranslation(-a[0],-a[1],-a[2]))}return W[n]=w};
 for(const p of L){const o=pose[p.z.nombre];if(o&&o.oculta)continue;if((c.sin||[]).some(k=>p.z.nombre.startsWith(k)||(!p.z.junta&&p.z.padre.startsWith(k))))continue;if(c.solo&&p.z.nombre!==c.solo&&p.z.padre!==c.solo)continue;if(!p.z.junta&&pose[p.z.padre]&&pose[p.z.padre].oculta)continue;
  const m=p.z.luz&&c.luces&&c.luces[p.z.color]?new T.MeshBasicMaterial({color:new T.Color(c.luces[p.z.color]).multiplyScalar(P.neon||1)}):p.m;
  const x=new T.Mesh(p.G,m);x.matrixAutoUpdate=false;x.matrix.copy(p.z.junta?mundo(p.z.nombre):mundo(p.z.padre));x.castShadow=!p.z.luz;x.receiveShadow=!p.z.luz;s.add(x)}}
window.dibuja=async f=>{const W=f.ancho,H=f.alto;r.setPixelRatio(f.nitidez||1);r.setSize(W,H);const s=new T.Scene();s.background=new T.Color(f.fondo||'#232A36');s.environment=amb;s.environmentIntensity=f.ambiente??.45;
 if(f.niebla)s.fog=new T.Fog(f.niebla[0],f.niebla[1],f.niebla[2]);
 const cam=f.orto?new T.OrthographicCamera(-f.orto*W/H/2,f.orto*W/H/2,f.orto/2,-f.orto/2,.1,900):new T.PerspectiveCamera(f.fov||30,W/H,.1,900);cam.position.set(...f.camara);cam.lookAt(...f.mira);
 const l=Object.assign({cielo:'#b9c7e6',piso:'#4a3c30',base:.9,sol:'#fff1d6',fuerza:2.9,desde:[-14,26,-20],contra:'#7fa8ff',contraF:1.5,contraDesde:[18,14,24],radio:26},f.luz||{});
 s.add(new T.HemisphereLight(l.cielo,l.piso,l.base));const sol=new T.DirectionalLight(l.sol,l.fuerza);sol.position.set(...l.desde).add(new T.Vector3(...f.mira));sol.target.position.set(...f.mira);sol.castShadow=true;sol.shadow.mapSize.set(2048,2048);const R=l.radio;Object.assign(sol.shadow.camera,{left:-R,right:R,top:R,bottom:-R,near:.1,far:140});sol.shadow.bias=-.0006;sol.shadow.normalBias=.03;s.add(sol,sol.target);
 const con=new T.DirectionalLight(l.contra,l.contraF);con.position.set(...l.contraDesde).add(new T.Vector3(...f.mira));con.target.position.set(...f.mira);s.add(con,con.target);
 for(const q of f.focos||[]){const p=new T.PointLight(q.c,q.f,q.r||30,1.6);p.position.set(...q.en);s.add(p)}
 for(const c of f.cosas)monta(s,c);
 for(const e of f.extra||[]){const g=e.g==='caja'?new T.BoxGeometry(...e.t):e.g==='plano'?new T.PlaneGeometry(e.t[0],e.t[1]):new T.BoxGeometry(...e.t);const c=new T.Color(e.c);const m=e.neon?new T.MeshBasicMaterial({color:c.multiplyScalar(e.neon),transparent:e.a!==undefined,opacity:e.a??1,depthWrite:e.a===undefined,blending:e.suma?T.AdditiveBlending:T.NormalBlending,side:T.DoubleSide}):new T.MeshStandardMaterial({color:c,roughness:e.r??.95,transparent:e.a!==undefined,opacity:e.a??1});const x=new T.Mesh(g,m);x.position.set(...e.en);if(e.rot){x.rotation.order='YXZ';x.rotation.set(...e.rot.map(a=>a*Math.PI/180))}x.receiveShadow=!e.neon;x.castShadow=!e.neon&&!e.sinSombra;s.add(x)}
 const cp=new EffectComposer(r,new T.WebGLRenderTarget(W*(f.nitidez||1),H*(f.nitidez||1),{type:T.HalfFloatType,samples:4}));cp.addPass(new RenderPass(s,cam));if((f.brillo??.5)>0)cp.addPass(new UnrealBloomPass(new T.Vector2(W,H),f.brillo??.5,f.brilloR??.35,f.brilloU??.62));cp.addPass(new OutputPass());cp.render();
 const d=r.domElement.toDataURL('image/png');cp.dispose();s.traverse(o=>{});return d};
window.listo=true;
</script>`;
const tipo = { '.js': 'text/javascript', '.json': 'application/json' };
const S = createServer((q, a) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  if (u === '/') return a.end(pagina);
  if (u === '/plan') { a.setHeader('content-type', 'application/json'); return a.end(JSON.stringify({ modelos: Object.keys(P.modelos) })); }
  let f = join(V3, u);
  if (u.startsWith('/m/')) { const n = u.slice(3).replace(/\.(glb|json)$/, ''); f = P.modelos[n] + extname(u); }
  if (!existsSync(f)) { a.statusCode = 404; return a.end(); }
  a.setHeader('content-type', tipo[extname(f)] || 'application/octet-stream'); a.end(readFileSync(f));
}).listen(0);
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist'] });
const p = await b.newPage({ viewport: { width: 1200, height: 900 } });
p.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) console.log('página:', m.text().slice(0, 300)); }); p.on('pageerror', e => console.log('error:', String(e).slice(0, 600)));
await p.goto(`http://localhost:${S.address().port}/`); await p.waitForFunction('window.listo', null, { timeout: 90000 });
for (const f of fotos) {
  const d = await p.evaluate(f => window.dibuja(f), f);
  writeFileSync(join(sal, f.n + '.png'), Buffer.from(d.split(',')[1], 'base64'));
}
console.log('fotos', fotos.map(f => f.n).join(' ')); await b.close(); S.close();
