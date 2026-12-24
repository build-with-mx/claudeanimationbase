// Dibuja los enemigos de pixel art con las matrices de cada pieza. Uso: node visor_mueve.mjs plan.json carpeta parte partes
// plan.arena: escenario bonito (cielo con nubes, arena, ruinas) con estelas, orbes y suelo en llamas; si no, el piso de cuadros.
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { join, extname, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const [plan, sal, parte = 0, partes = 1] = process.argv.slice(2);
const P = JSON.parse(readFileSync(plan)); P.cuadros = P.cuadros.filter((_, i) => i % partes === +parte);
const V3 = join(dirname(fileURLToPath(import.meta.url)), '../../../.herramientas/vista');
const pagina = `<!doctype html><meta charset=utf8><style>body{margin:0;overflow:hidden}canvas{display:block}</style>
<script type=importmap>{"imports":{"three":"/node_modules/three/build/three.module.js","x/":"/node_modules/three/examples/jsm/"}}</script>
<script type=module>
import * as T from 'three';
import {RoomEnvironment} from 'x/environments/RoomEnvironment.js';
import {GLTFLoader} from 'x/loaders/GLTFLoader.js';
import {EffectComposer} from 'x/postprocessing/EffectComposer.js';
import {RenderPass} from 'x/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'x/postprocessing/UnrealBloomPass.js';
import {OutputPass} from 'x/postprocessing/OutputPass.js';
const P=await (await fetch('/plan')).json(),W=P.ancho,H=P.altoPx,ARENA=!!P.arena;
const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});document.body.append(r.domElement);r.setSize(W,H);r.shadowMap.enabled=true;r.shadowMap.type=T.PCFSoftShadowMap;r.toneMapping=T.NoToneMapping;
const s=new T.Scene(),A=P.alto;
let azar=7;const al=()=>(azar=(azar*16807)%2147483647)/2147483647;
const lienzo=(w,h,f)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;return t};
s.environment=new T.PMREMGenerator(r).fromScene(new RoomEnvironment(),.04).texture;
const sol=new T.DirectionalLight(0xfff1d6,2.9);sol.castShadow=true;sol.shadow.mapSize.set(2048,2048);sol.shadow.bias=-.0006;sol.shadow.normalBias=.03;s.add(sol,sol.target);
const con=new T.DirectionalLight(0x7fa8ff,1.5);s.add(con,con.target);
const sombra=m=>{Object.assign(sol.shadow.camera,{left:-m,right:m,top:m,bottom:-m,near:.1,far:m*8+60});sol.shadow.camera.updateProjectionMatrix()};
if(!ARENA){
 s.background=lienzo(4,256,x=>{const g=x.createLinearGradient(0,0,0,256);g.addColorStop(0,'#1c2350');g.addColorStop(.62,'#5a5f92');g.addColorStop(1,'#8d86a0');x.fillStyle=g;x.fillRect(0,0,4,256)});
 s.environmentIntensity=.45;s.fog=new T.Fog('#7d7a98',A*7,A*16);s.add(new T.HemisphereLight(0xb9c7e6,0x4a3c30,.9));sombra(A*1.7);
 const tx=lienzo(256,256,x=>{x.fillStyle='#8f8a86';x.fillRect(0,0,256,256);x.fillStyle='#837d7a';x.fillRect(0,0,128,128);x.fillRect(128,128,128,128);x.strokeStyle='#6d6766';x.lineWidth=3;x.strokeRect(0,0,128,128);x.strokeRect(128,128,128,128)});
 tx.wrapS=tx.wrapT=T.RepeatWrapping;tx.repeat.set(100,100);tx.anisotropy=8;const su=new T.Mesh(new T.PlaneGeometry(400,400).rotateX(-Math.PI/2),new T.MeshStandardMaterial({map:tx,roughness:.95}));su.receiveShadow=true;s.add(su);
}else{
 s.environmentIntensity=.45;s.fog=new T.Fog('#e2d3b6',60,280);s.add(new T.HemisphereLight(0xc4ddff,0xa8743f,1.3));sol.color.set(0xfff0cc);sol.intensity=3.3;con.color.set(0xffd9a6);con.intensity=1.6;
 // cielo: degradado azul y nubes suaves calculadas en la dirección de la mirada
 const cielo=new T.Mesh(new T.SphereGeometry(600,48,32),new T.ShaderMaterial({side:T.BackSide,depthWrite:false,fog:false,
  vertexShader:'varying vec3 v;void main(){v=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);gl_Position.z=gl_Position.w;}',
  fragmentShader:\`varying vec3 v;
   float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
   float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
   float fbm(vec2 p){float s=0.,a=.5;for(int k=0;k<5;k++){s+=a*n(p);p=p*2.03+vec2(1.7,9.2);a*=.5;}return s;}
   void main(){vec3 d=normalize(v);float e=d.y;
    vec3 bajo=vec3(.90,.87,.78),medio=vec3(.52,.74,.93),alto=vec3(.19,.45,.80);
    vec3 c=mix(bajo,medio,smoothstep(0.,.11,e));c=mix(c,alto,smoothstep(.09,.55,e));
    vec2 q=d.xz/(max(e,0.)+.11);
    float nube=fbm(q*.55+vec2(3.1,1.4));float det=fbm(q*1.7);
    float m=smoothstep(.50,.72,nube+(det-.5)*.28)*smoothstep(.008,.06,e);
    vec3 luz=mix(vec3(.80,.84,.92),vec3(1.,.98,.95),smoothstep(.5,.9,nube+det*.3));
    c=mix(c,luz,m*.93);
    gl_FragColor=vec4(c,1.);
   }\`}));cielo.frustumCulled=false;cielo.renderOrder=-1;s.add(cielo);window.cielo=cielo;
 // arena: granos, manchas, piedritas y ondas del viento
 const arena=lienzo(1024,1024,(x,w,h)=>{x.fillStyle='#c4955a';x.fillRect(0,0,w,h);
  const mancha=(cx,cy,rr,col,a)=>{for(const dx of [-w,0,w])for(const dy of [-h,0,h]){const g=x.createRadialGradient(cx+dx,cy+dy,0,cx+dx,cy+dy,rr);g.addColorStop(0,'rgba('+col+','+a+')');g.addColorStop(1,'rgba('+col+',0)');x.fillStyle=g;x.fillRect(cx+dx-rr,cy+dy-rr,rr*2,rr*2)}};
  for(let i=0;i<150;i++)mancha(al()*w,al()*h,30+al()*130,al()<.5?'158,112,64':'226,190,132',.16+al()*.18);
  for(let i=0;i<26000;i++){const v=al();x.fillStyle=v<.5?'rgba(150,112,70,'+(.18+al()*.3)+')':'rgba(255,236,196,'+(.18+al()*.3)+')';const t=1+al()*2.6;x.fillRect(al()*w,al()*h,t,t)}
  x.lineCap='round';for(let i=0;i<70;i++){const cx=al()*w,cy=al()*h,l=60+al()*180;x.strokeStyle='rgba(160,120,76,'+(.10+al()*.12)+')';x.lineWidth=3+al()*4;x.beginPath();x.moveTo(cx,cy);x.quadraticCurveTo(cx+l/2,cy-14-al()*16,cx+l,cy+al()*8);x.stroke()}
  for(let i=0;i<240;i++){const cx=al()*w,cy=al()*h,rr=2.5+al()*7;x.fillStyle='rgba(90,66,44,.45)';x.beginPath();x.ellipse(cx+rr*.35,cy+rr*.45,rr,rr*.7,0,0,7);x.fill();x.fillStyle=['#b58f62','#c9a878','#9d7c58','#dcc095'][i%4];x.beginPath();x.ellipse(cx,cy,rr,rr*.72,al(),0,7);x.fill()}});
 arena.wrapS=arena.wrapT=T.RepeatWrapping;arena.repeat.set(1000/26,1000/26);arena.anisotropy=16;
 const su=new T.Mesh(new T.PlaneGeometry(1000,1000).rotateX(-Math.PI/2),new T.MeshStandardMaterial({map:arena,roughness:1,envMapIntensity:.35}));su.receiveShadow=true;s.add(su);
 // piedra arenisca para las ruinas
 const piedraTx=lienzo(512,512,(x,w,h)=>{x.fillStyle='#d9bd92';x.fillRect(0,0,w,h);for(let i=0;i<9000;i++){x.fillStyle=al()<.55?'rgba(120,90,60,'+(.12+al()*.22)+')':'rgba(255,238,206,'+(.14+al()*.2)+')';const t=1+al()*4;x.fillRect(al()*w,al()*h,t,t)}
  for(let i=0;i<40;i++){let cx=al()*w,cy=al()*h;x.strokeStyle='rgba(110,82,56,.35)';x.lineWidth=1+al()*2;x.beginPath();x.moveTo(cx,cy);for(let k=0;k<6;k++){cx+=(al()-.5)*40;cy+=al()*26;x.lineTo(cx,cy)}x.stroke()}});
 piedraTx.wrapS=piedraTx.wrapT=T.RepeatWrapping;
 const mp=(tono)=>new T.MeshStandardMaterial({map:piedraTx,color:tono,roughness:.93,envMapIntensity:.3});
 const tonos=['#ffffff','#efe2cc','#fff0da','#e6d5bd'].map(c=>mp(c));
 const poner=(g,m,x,y,z,ry=0,rx=0,rz=0)=>{const o=new T.Mesh(g,m);o.position.set(x,y,z);o.rotation.set(rx,ry,rz);o.castShadow=o.receiveShadow=true;s.add(o);return o};
 const fuste=(rad,alto,roto)=>{const g=new T.CylinderGeometry(rad*.9,rad,alto,48,6,false),p=g.attributes.position;
  for(let i=0;i<p.count;i++){const px=p.getX(i),py=p.getY(i),pz=p.getZ(i),rr=Math.hypot(px,pz);if(rr>.01){const a=Math.atan2(pz,px),k=1-.06*Math.pow(Math.abs(Math.sin(a*8)),.6);p.setX(i,px*k);p.setZ(i,pz*k)}
   if(roto&&py>alto/2-.01){const a=Math.atan2(pz,px);p.setY(i,py+(rr>.01?Math.sin(a*2.3+rad*7)*rad*.55+Math.sin(a*5.1)*rad*.22:rad*.2))}}
  g.computeVertexNormals();return g};
 for(const q of (P.ruinas||[])){const m=tonos[(q.tono||0)%4];
  if(q.tipo==='columna'){poner(new T.BoxGeometry(q.r*2.7,q.r*.7,q.r*2.7),m,q.x,q.r*.35,q.z,q.giro);poner(new T.CylinderGeometry(q.r*1.15,q.r*1.25,q.r*.45,32),m,q.x,q.r*.92,q.z);
   poner(fuste(q.r,q.h,q.roto),m,q.x,q.r*1.1+q.h/2,q.z,q.giro);
   if(!q.roto){poner(new T.CylinderGeometry(q.r*1.25,q.r*.92,q.r*.55,32),m,q.x,q.r*1.1+q.h+q.r*.27,q.z);poner(new T.BoxGeometry(q.r*2.8,q.r*.6,q.r*2.8),m,q.x,q.r*1.1+q.h+q.r*.84,q.z,q.giro)}}
  else if(q.tipo==='tambor'){poner(fuste(q.r,q.h,false),m,q.x,q.r*.93,q.z,q.giro,0,Math.PI/2)}
  else if(q.tipo==='muro'){let y=0;for(let f=0;f<q.filas;f++){let x0=-q.largo/2;while(x0<q.largo/2){const a=1.6+al()*1.6,quita=f>0&&al()<f/q.filas*.8;if(!quita){const cx=x0+a/2;poner(new T.BoxGeometry(a-.08,1.08,1.5),tonos[(al()*4)|0],q.x+Math.cos(q.giro)*cx,y+.54,q.z-Math.sin(q.giro)*cx,q.giro+(al()-.5)*.06)}x0+=a}y+=1.1}}
  else if(q.tipo==='roca'){const g=new T.IcosahedronGeometry(q.r,1),p=g.attributes.position,d={};for(let i=0;i<p.count;i++){const k=p.getX(i).toFixed(2)+p.getY(i).toFixed(2)+p.getZ(i).toFixed(2);d[k]??=.7+al()*.55;p.setXYZ(i,p.getX(i)*d[k],p.getY(i)*d[k]*.6,p.getZ(i)*d[k])}g.computeVertexNormals();poner(g,m,q.x,q.r*.18,q.z,q.giro)}
  else if(q.tipo==='mata'){const mm=new T.MeshStandardMaterial({color:al()<.5?'#a9a24f':'#8f9a46',roughness:1});for(let i=0;i<14;i++){const h=.5+al()*.9,a=al()*6.28,d=al()*.5;poner(new T.ConeGeometry(.07,h,5),mm,q.x+Math.cos(a)*d,h*.45,q.z+Math.sin(a)*d,0,Math.sin(a)*.45,-Math.cos(a)*.45)}}
 }
}
const MOD={},piezas=[],vuelta=new T.Matrix4().makeScale(-1,1,-1);
for(const n of P.modelos){const ficha=await (await fetch('/m/'+n+'.json')).json(),g=await new GLTFLoader().loadAsync('/m/'+n+'.glb');g.scene.updateMatrixWorld(true);const ms={};g.scene.traverse(o=>{if(o.isMesh)ms[o.name]=o});MOD[n]={ms,z:Object.fromEntries(ficha.piezas.map(z=>[z.nombre,z])),h:{}}}
const hecha=(n,k)=>{const q=MOD[n];if(q.h[k])return q.h[k];const z=q.z[k],o=q.ms[k];if(!o){console.error('falta '+n+'/'+k);return null}
 const G=o.geometry.clone().applyMatrix4(o.matrixWorld).applyMatrix4(vuelta).translate(-z.centro[0],-z.centro[1],-z.centro[2]);let m;
 if(z.luz)m=new T.MeshBasicMaterial({color:z.color});else{m=o.material.clone();for(const c of ['map','roughnessMap','metalnessMap'])if(m[c]){m[c].magFilter=T.NearestFilter;m[c].minFilter=T.LinearMipmapLinearFilter;m[c].generateMipmaps=true;m[c].anisotropy=8;m[c].needsUpdate=true}m.envMapIntensity=.55}
 return q.h[k]={G,m,luz:z.luz}};
for(const [i,p] of P.piezas.entries()){const q=hecha(p.g,p.n);if(!q)continue;const x=new T.Mesh(q.G,q.m);x.matrixAutoUpdate=false;x.castShadow=x.receiveShadow=!q.luz;x.userData.f=new T.Matrix4().makeScale(...p.s);s.add(x);piezas.push([x,i])}
const M=(a,i)=>{const c=a.slice(i*12,i*12+12);return new T.Matrix4().set(c[3],c[4],c[5],c[0],c[6],c[7],c[8],c[1],c[9],c[10],c[11],c[2],0,0,0,1)};
// brillo redondo para orbes y llamas
const brillo=lienzo(128,128,x=>{const g=x.createRadialGradient(64,64,0,64,64,64);g.addColorStop(0,'rgba(255,255,255,1)');g.addColorStop(.28,'rgba(255,255,255,.75)');g.addColorStop(.6,'rgba(255,255,255,.22)');g.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=g;x.fillRect(0,0,128,128)});
const halo=(col,t,a,suma)=>{const e=new T.Sprite(new T.SpriteMaterial({map:brillo,color:col,transparent:true,opacity:a,depthWrite:false,blending:suma?T.AdditiveBlending:T.NormalBlending,toneMapped:false,fog:false}));e.scale.set(t,t,1);return e};
const cam=new T.PerspectiveCamera(32,W/H,.3,1500);let efimeros=[];
const suelta=o=>{s.add(o);efimeros.push(o);return o};
window.dibuja=q=>{for(const [x,i] of piezas)x.matrix.copy(M(q.m,i)).multiply(x.userData.f),x.matrixWorldNeedsUpdate=true;
 for(const e of efimeros){s.remove(e);e.geometry?.dispose?.();e.material?.dispose?.()}efimeros=[];
 let cx,cz,my;
 if(q.cam){cam.position.set(...q.cam.pos);cam.lookAt(...q.cam.mira);cx=q.cam.mira[0];my=q.cam.mira[1];cz=q.cam.mira[2];sombra(q.cam.sombra||16);
  sol.position.set(cx-14,30,cz-18);sol.target.position.set(cx,0,cz);con.position.set(cx+16,12,cz+22);con.target.position.set(cx,3,cz)}
 else{[cx,cz]=q.c;const a=P.giro*Math.PI/180,e=P.alza*Math.PI/180,Dd=A*2.2/P.zoom;my=A*.53;cam.position.set(cx+Math.sin(a)*Math.cos(e)*Dd,my+Math.sin(e)*Dd,cz-Math.cos(a)*Math.cos(e)*Dd);if(cam.position.y<.3)cam.position.y=.3;cam.lookAt(cx,my,cz);
  if(ARENA)sombra(A*2.2);
  sol.position.set(cx-A*1.6,A*2.6,cz-A*2.2);sol.target.position.set(cx,A*.4,cz);con.position.set(cx+A*2,A*1.4,cz+A*2.4);con.target.position.set(cx,A*.5,cz)}
 if(window.cielo)window.cielo.position.copy(cam.position);
 // estelas: cinta por donde pasó el filo (cada punto: [dentro, punta, fuerza])
 for(const tira of q.e){const p=[],co=[],ix=[];const col=tira.col||[1,.97,.9];tira.p.forEach((z,i)=>{p.push(...z[0],...z[1]);co.push(col[0],col[1],col[2],z[2]*.12,col[0],col[1],col[2],z[2]*.78);if(i){const b=i*2;ix.push(b-2,b-1,b,b-1,b+1,b)}});
  const G=new T.BufferGeometry();G.setAttribute('position',new T.Float32BufferAttribute(p,3));G.setAttribute('color',new T.Float32BufferAttribute(co,4));G.setIndex(ix);suelta(new T.Mesh(G,new T.MeshBasicMaterial({vertexColors:true,transparent:true,side:T.DoubleSide,depthWrite:false,toneMapped:false,fog:false})))}
 // orbes: centro blanco, halo de su color y una cola que se apaga
 for(const o of (q.orbes||[])){const nucleo=suelta(new T.Mesh(new T.SphereGeometry(o.r*.46,20,14),new T.MeshBasicMaterial({color:o.claro,toneMapped:false,fog:false,transparent:true,opacity:.92})));nucleo.position.set(...o.p);
  suelta(halo(o.claro,o.r*2.3,1,false)).position.set(...o.p);suelta(halo(0xffffff,o.r*1.25,.9,true)).position.set(...o.p);
  suelta(halo(o.color,o.r*5.2,.95,false)).position.set(...o.p);suelta(halo(o.color,o.r*3.0,.8,true)).position.set(...o.p);
  (o.cola||[]).forEach((c,i)=>{suelta(halo(o.color,o.r*(3.4-i*.42),.55-i*.075,false)).position.set(...c)});
  const l=new T.PointLight(o.color,26*o.r,14,1.6);l.position.set(...o.p);suelta(l)}
 // suelo del brujo: el aviso que crece y luego las llamas
 for(const f of (q.suelo||[])){const disco=suelta(new T.Mesh(new T.CircleGeometry(f.r*f.crece,48).rotateX(-Math.PI/2),new T.MeshBasicMaterial({color:0xff5a10,transparent:true,opacity:.42*f.a,depthWrite:false,toneMapped:false,fog:false})));disco.position.set(f.x,.06,f.z);
  const aro=suelta(new T.Mesh(new T.RingGeometry(f.r*.93,f.r,64).rotateX(-Math.PI/2),new T.MeshBasicMaterial({color:0xff7a18,transparent:true,opacity:.9*f.a,depthWrite:false,toneMapped:false,fog:false})));aro.position.set(f.x,.08,f.z);
  for(const ll of (f.llamas||[])){const h=halo(ll.col,1,ll.a,false);h.scale.set(ll.t*.85,ll.t*2.3,1);h.position.set(ll.p[0],ll.p[1]+ll.t*.4,ll.p[2]);suelta(h);const h2=halo(0xffc43c,1,ll.a*.9,false);h2.scale.set(ll.t*.5,ll.t*1.2,1);h2.position.set(ll.p[0],ll.p[1],ll.p[2]);suelta(h2);const h3=halo(0xfff1b0,1,ll.a*.55,true);h3.scale.set(ll.t*.3,ll.t*.7,1);h3.position.set(ll.p[0],ll.p[1]-ll.t*.15,ll.p[2]);suelta(h3)}
  if(f.llamas?.length){const l=new T.PointLight(0xff6a1a,70*f.a,22,1.5);l.position.set(f.x,2,f.z);suelta(l)}}
 cp.render()};
const cp=new EffectComposer(r,new T.WebGLRenderTarget(W,H,{type:T.HalfFloatType,samples:4}));cp.addPass(new RenderPass(s,cam));cp.addPass(new UnrealBloomPass(new T.Vector2(W,H),P.brillo??.35,.35,.62));cp.addPass(new OutputPass());
window.listo=true;
</script>`;
const tipo = { '.js': 'text/javascript', '.png': 'image/png', '.json': 'application/json' };
const S = createServer((q, a) => {
  const u = q.url.split('?')[0];
  if (u === '/') return a.end(pagina);
  if (u === '/plan') { a.setHeader('content-type', 'application/json'); return a.end(JSON.stringify({ ...P, modelos: Object.keys(P.modelos), cuadros: [] })); }
  const f = u.startsWith('/m/') ? P.modelos[u.slice(3).replace(/\.(glb|json)$/, '')] + extname(u) : join(V3, u);
  if (!existsSync(f)) { a.statusCode = 404; return a.end(); }
  a.setHeader('content-type', tipo[extname(f)] || 'application/octet-stream'); a.end(readFileSync(f));
}).listen(0);
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist'] });
const p = await b.newPage({ viewport: { width: P.ancho, height: P.altoPx } });
p.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) console.log('página:', m.text().slice(0, 600)); }); p.on('pageerror', e => console.log('error:', String(e).slice(0, 600)));
await p.goto(`http://localhost:${S.address().port}/`); await p.waitForFunction('window.listo', null, { timeout: 120000 });
for (const f of P.cuadros) {
  const d = await p.evaluate(f => { window.dibuja(f); return document.querySelector('canvas').toDataURL('image/jpeg', .93); }, f);
  writeFileSync(join(sal, f.n + '.jpg'), Buffer.from(d.split(',')[1], 'base64'));
}
console.log('listo', P.cuadros.length); await b.close(); S.close();
