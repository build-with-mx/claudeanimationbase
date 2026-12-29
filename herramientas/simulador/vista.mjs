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

const pagina = `<!doctype html><meta charset=utf8><style>@font-face{font-family:Fredoka;src:url(/fuente.woff2)}@font-face{font-family:Arcade;src:url(/arcade.woff2);ascent-override:154.7%;descent-override:20.3%;line-gap-override:0%}@font-face{font-family:Oswald;src:url(/oswald.woff2)}body{margin:0;overflow:hidden;background:#000}#g{position:absolute;inset:0;font-family:Fredoka,"Noto Color Emoji","DejaVu Sans",sans-serif}
#g div{position:absolute;box-sizing:border-box;display:flex;align-items:center;justify-content:center;white-space:pre;overflow:hidden;text-shadow:0 0 2px #000}canvas{display:block}</style>
<div id=c></div><div id=g></div>
<script type=importmap>{"imports":{"three":"/node_modules/three/build/three.module.js","x/":"/node_modules/three/examples/jsm/"}}</script>
<script type=module>
import * as T from 'three';
import {EffectComposer} from 'x/postprocessing/EffectComposer.js';
import {RenderPass} from 'x/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'x/postprocessing/UnrealBloomPass.js';
import {OutputPass} from 'x/postprocessing/OutputPass.js';
import {ShaderPass} from 'x/postprocessing/ShaderPass.js';
import {GLTFLoader} from 'x/loaders/GLTFLoader.js';
const geo={Block:new T.BoxGeometry(1,1,1),Ball:new T.SphereGeometry(.5,20,14),Cylinder:new T.CylinderGeometry(.5,.5,1,24).rotateZ(Math.PI/2),Wedge:cuna()};
function cuna(){const a=[-.5,-.5,-.5],b=[-.5,-.5,.5],c=[-.5,.5,.5],d=[.5,-.5,-.5],e=[.5,-.5,.5],f=[.5,.5,.5];const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute([a,b,c,d,f,e,a,d,e,a,e,b,b,e,f,b,f,c,a,c,f,a,f,d].flat(),3));g.computeVertexNormals();return g}
const DPR=window.devicePixelRatio||1;const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});r.setPixelRatio(DPR);
// El cuadro ya dibujado se pasa a un lienzo común, que es el que se ve: con la máquina muy ocupada, a veces el de WebGL salía negro en la foto.
const copia=document.createElement('canvas'),papel=copia.getContext('2d',{willReadFrequently:true});document.getElementById('c').append(copia);
const pasar=()=>{const d=r.domElement;copia.width=d.width;copia.height=d.height;copia.style.width=d.width/DPR+'px';copia.style.height=d.height/DPR+'px';papel.drawImage(d,0,0);
 for(const y of [.2,.4,.6,.8]){const q=papel.getImageData(0,Math.floor(d.height*y),d.width,1).data;for(let i=0;i<q.length;i+=4)if(q[i]+q[i+1]+q[i+2]>0)return true}
 return false}; // todo negro: hay que dibujarlo otra vez

r.shadowMap.enabled=true;r.toneMapping=T.ACESFilmicToneMapping;
let sem=1;const az=()=>(sem=sem*48271%2147483647)/2147483647;
// Texto como TextScaled de Roblox: la letra más grande que quepa, partiendo en renglones (TextSize = alto del renglón).
// Igual que él, si una palabra no cabe a lo ancho la parte (y se avisa).
// Cada letra con lo que mide su renglón: en Roblox TextSize es el alto del renglón, no el de la letra (medido en un celular: el de Oswald es
// de 1.48 letras y el de Press Start 2P, de 1.75, con la letra un poco abajo del centro).
const LETRAS={'':['Fredoka',.826],arcade:['Arcade',.5714],oswald:['Oswald',.675]};let letra='',EM=.826;const usar=l=>{letra=l||'';EM=LETRAS[letra][1]};
const regla=document.createElement('canvas').getContext('2d'),anchos=new Map();
const ancho=p=>{const k=letra+'|'+p;if(!anchos.has(k)){regla.font='100px '+LETRAS[letra][0]+',"Noto Color Emoji","DejaVu Sans",sans-serif';anchos.set(k,regla.measureText(p).width/100*EM)}return anchos.get(k)};
let partio=''; // la última palabra que hubo que partir
function renglones(t,w,z){const r=[];let l='';partio='';for(let p of t.split(' ')){const con=l?l+' '+p:p;if(ancho(con)*z<=w){l=con;continue}if(l)r.push(l);
 while(ancho(p)*z>w){const c=Array.from(p);if(c.length<2)break;partio=p;let n=c.length-1;while(n>1&&ancho(c.slice(0,n).join(''))*z>w)n--;r.push(c.slice(0,n).join(''));p=c.slice(n).join('')}l=p}r.push(l);return r}
function escalar(t,w,h,max){let a=1,b=Math.min(h,max),mejor=[1,[t]];for(let i=0;i<12;i++){const z=(a+b)/2,r=renglones(t,w,z);if(r.length*z<=h+.01){mejor=[z,r];a=z}else b=z}const r=renglones(t,w,Math.min(h,max));if(r.length===1)return[Math.min(h,max),r];renglones(t,w,mejor[0]);return mejor}
await document.fonts.load('20px Fredoka').catch(()=>0);await document.fonts.load('20px Arcade').catch(()=>0);await document.fonts.load('20px Oswald').catch(()=>0);
// Las vistas 3D de la pantalla (ViewportFrame): otro pintor, con fondo transparente; cada una se copia a su lienzo.
const r2=new T.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});r2.setPixelRatio(DPR);r2.setClearColor(0,0);
// Imágenes de la pantalla que no van enteras y tal cual: de 9 partes, en mosaico o teñidas. Se pintan a mano en un lienzo.
const velo=q=>q.grad?'linear-gradient('+(q.grad[0]+90)+'deg,'+q.grad.slice(1).map(([k,o])=>'rgba(0,0,0,'+o+') '+k*100+'%').join(',')+')':'none'; // UIGradient sobre una imagen
function lienzoDe(q,im){const c=document.createElement('canvas'),W=Math.max(1,Math.round(q.w)),H=Math.max(1,Math.round(q.h));c.width=W*DPR;c.height=H*DPR;c.style.width=W+'px';c.style.height=H+'px';const k=c.getContext('2d');k.scale(DPR,DPR);k.imageSmoothingEnabled=!!q.suave;
 const[ox,oy,rw,rh]=q.casilla;
 if(q.corte){const[x0,y0,x1,y1,e]=q.corte,l=x0,t=y0,d=rw-x1,b=rh-y1;let L=l*e,D=d*e,A=t*e,B=b*e;if(L+D>W){const f=W/(L+D);L*=f;D*=f}if(A+B>H){const f=H/(A+B);A*=f;B*=f}
  L=Math.round(L);D=Math.round(D);A=Math.round(A);B=Math.round(B);
  const xs=[[ox,l,0,L],[ox+l,x1-x0,L,W-L-D],[ox+x1,d,W-D,D]],ys=[[oy,t,0,A],[oy+t,y1-y0,A,H-A-B],[oy+y1,b,H-B,B]];
  for(const[sy,sh,dy,dh]of ys)for(const[sx,sw,dx,dw]of xs)if(sw>0&&sh>0&&dw>0&&dh>0)k.drawImage(im,sx,sy,sw,sh,dx,dy,dw,dh)}
 else if(q.mosaico){const[tw,th]=q.mosaico;for(let y=0;y<H;y+=th)for(let x=0;x<W;x+=tw)k.drawImage(im,ox,oy,rw,rh,x,y,tw,th)}
 else k.drawImage(im,ox,oy,rw,rh,0,0,W,H);
 if(q.tinte){const t=document.createElement('canvas');t.width=c.width;t.height=c.height;const u=t.getContext('2d');u.drawImage(c,0,0);u.globalCompositeOperation='multiply';u.fillStyle='rgb('+q.tinte.join(',')+')';u.fillRect(0,0,c.width,c.height);u.globalCompositeOperation='destination-in';u.drawImage(c,0,0);k.clearRect(0,0,W,H);k.drawImage(t,0,0,W,H)}
 return c}
const punto=document.createElement('canvas');punto.width=punto.height=64;{const k=punto.getContext('2d');const g=k.createRadialGradient(32,32,0,32,32,32);g.addColorStop(0,'#fff');g.addColorStop(1,'#fff0');k.fillStyle=g;k.fillRect(0,0,64,64)}
const tex=new T.CanvasTexture(punto);
const cuadrito=(()=>{const c=document.createElement('canvas');c.width=c.height=16;const k=c.getContext('2d');k.fillStyle='#fff';k.fillRect(1,1,14,14);const x=new T.CanvasTexture(c);x.magFilter=T.NearestFilter;return x})();
// Modelos propios: cada pieza centrada en su lugar, con los ejes de Roblox y sin difuminar la textura.
const mallas={};
window.cargarMallas=async tipos=>{for(const n of tipos){const ficha=await (await fetch('/mallas/'+n+'.json')).json(),g=await new GLTFLoader().loadAsync('/mallas/'+n+'.glb');g.scene.updateMatrixWorld(true);
 const por={};g.scene.traverse(o=>{if(o.isMesh)por[o.name]=o});const vuelta=new T.Matrix4().makeScale(-1,1,-1),pieles=new Map();
 for(const z of ficha.piezas){const o=por[z.nombre]||por[z.nombre.replace(/[^\\w-]/g,'')];if(!o){console.error('falta '+z.nombre);continue}
  const G=o.geometry.clone().applyMatrix4(o.matrixWorld).applyMatrix4(vuelta);G.translate(-z.centro[0],-z.centro[1],-z.centro[2]);
  let m=pieles.get(o.material.name+o.material.uuid);if(!m){m=o.material.clone();for(const k of['map','roughnessMap','metalnessMap'])if(m[k]){m[k].magFilter=T.NearestFilter;m[k].minFilter=T.LinearMipmapLinearFilter;m[k].generateMipmaps=true;m[k].anisotropy=8;m[k].needsUpdate=true}m.metalness*=.5;pieles.set(o.material.name+o.material.uuid,m)}
  mallas['malla:'+n+'/'+z.nombre]={G,m,tam:z.tam}}}};
// Texturas propias del mapa (una por material, .herramientas/baldosas): se pegan a cada cara a su tamaño en studs, multiplicadas por el color de la pieza.
const baldosas={};
window.cargarBaldosas=async datos=>{const L=new T.TextureLoader(),abre=async(u,color)=>{const t=await L.loadAsync('/baldosas/'+u+'.png');t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=8;if(color)t.colorSpace=T.SRGBColorSpace;return t};
 for(const [n,d] of Object.entries(datos))baldosas[n]={t:await abre(n,1),b:d.brilla?await abre(n+'_brilla'):null,studs:d.studs}};
const forrar=(m,mat)=>{const b=baldosas[mat];if(!b)return m;m.metalness=0;m.roughness=.9; // sin mapa de metal, en Roblox tampoco brilla como metal
 m.onBeforeCompile=s=>{Object.assign(s.uniforms,{bald:{value:b.t},brl:{value:b.b},studs:{value:b.studs}});
  s.vertexShader='varying vec3 vBp,vBn;\\n'+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\\n mat4 q_=modelMatrix;\\n#ifdef USE_INSTANCING\\n q_=modelMatrix*instanceMatrix;\\n#endif\\n vBp=position*vec3(length(q_[0].xyz),length(q_[1].xyz),length(q_[2].xyz));vBn=normal;');
  s.fragmentShader='varying vec3 vBp,vBn;uniform sampler2D bald,brl;uniform float studs;\\n'+s.fragmentShader.replace('#include <map_fragment>',' vec3 an_=abs(vBn);vec2 ub_=(an_.x>an_.y&&an_.x>an_.z?vBp.zy:an_.y>an_.z?vBp.xz:vBp.xy)/studs;diffuseColor.rgb*=texture2D(bald,ub_).rgb;').replace('#include <emissivemap_fragment>',b.b?'totalEmissiveRadiance+=texture2D(brl,ub_).r*diffuseColor.rgb*2.2;':'')};
 m.customProgramCacheKey=()=>'bald'+(b.b?1:0);return m};
// Cielo pintado: seis caras vistas desde adentro. Girando a la derecha: Lf, Bk, Rt, Ft; Up va arriba de Lf y Dn abajo (documentación de
// Roblox). Se supone que Ft mira a -Z. El astro va aparte, donde está el sol (o la luna) a esa hora.
const pintadas={};
window.cargarCielos=async nombres=>{const L=new T.TextureLoader();for(const n of nombres){const t=await L.loadAsync('/imagenes/'+n+'.png').catch(()=>null);if(t){t.colorSpace=T.SRGBColorSpace;t.magFilter=T.NearestFilter;pintadas[n]=t}}};
const CARAS={Ft:[[0,0,-1],[1,0,0],[0,1,0]],Lf:[[1,0,0],[0,0,1],[0,1,0]],Bk:[[0,0,1],[-1,0,0],[0,1,0]],Rt:[[-1,0,0],[0,0,-1],[0,1,0]],Up:[[0,1,0],[0,0,1],[-1,0,0]],Dn:[[0,-1,0],[0,0,1],[1,0,0]]};
const astroDe=h=>{const a=(h-12)*Math.PI/12,k=Math.cos(a)<0?-1:1;return new T.Vector3(-Math.sin(a)*.9497*k,Math.cos(a)*.9497*k,.3132)}; // medido en Roblox: el sol y, de noche, la luna; los dos se cargan hacia +Z
function cieloPintado(s,ojo,c,h,bajo,bruma){const R=900,g=new T.Group(),plano=(t,o)=>new T.MeshBasicMaterial({map:t,color:new T.Color(.8,.8,.8),fog:false,toneMapped:false,depthWrite:false,depthTest:false,side:T.DoubleSide,...o});
 for(const [n,[N,U,V]] of Object.entries(CARAS)){const t=pintadas[c.caras[n]];if(!t)continue;const q=[[-1,-1],[1,-1],[1,1],[-1,1]].flatMap(([u,v])=>[0,1,2].map(i=>(N[i]+U[i]*u+V[i]*v)*R));
  const G=new T.BufferGeometry();G.setAttribute('position',new T.Float32BufferAttribute(q,3));G.setAttribute('uv',new T.Float32BufferAttribute([0,0,1,0,1,1,0,1],2));G.setIndex([0,1,2,0,2,3]);const m=new T.Mesh(G,plano(t));m.renderOrder=-10;m.propia=1;g.add(m)}
 g.rotation.y=(c.giro||0)*Math.PI/180;
 const a=pintadas[c.astro];if(a){const m=new T.Sprite(new T.SpriteMaterial({map:a,fog:false,toneMapped:false,depthWrite:false,blending:T.AdditiveBlending}));m.position.copy(astroDe(h)).multiplyScalar(R*.95);m.scale.setScalar(1.9*R*Math.tan((c.tam||20)*Math.PI/360));m.renderOrder=-9;const f=new T.Group();f.add(m);f.position.copy(ojo);s.add(f)}
 // la bruma de la atmósfera tapa el horizonte y se va deshaciendo hacia arriba
 {const G=new T.CylinderGeometry(R*.9,R*.9,R*1.4,32,16,true),C=[];const p=G.attributes.position;for(let i=0;i<p.count;i++){const e=Math.abs(p.getY(i))/(R*.7);C.push(bajo.r,bajo.g,bajo.b,Math.min(.9,bruma*.28)*Math.max(0,1-e)**2)}G.setAttribute('color',new T.Float32BufferAttribute(C,4));
  const m=new T.Mesh(G,plano(null,{vertexColors:true,transparent:true,depthTest:true,side:T.BackSide}));m.renderOrder=-8;m.propia=1;g.add(m)}
 g.position.copy(ojo);s.add(g)}
// El mapa que comparten muchas fotos: se arma una vez, agrupando las piezas iguales.
const fijos={};
const pielDe=(mat,col,tr,forma,extra)=>{const neon=mat==='Neon',vidrio=mat==='Glass'||mat==='Ice'||mat==='ForceField';
 const m=neon?new T.MeshBasicMaterial({color:col.clone().multiplyScalar(1.12)}):forrar(new T.MeshStandardMaterial({color:col,roughness:mat==='Metal'?.35:vidrio?.15:.9,metalness:mat==='Metal'?.6:0,flatShading:forma==='Block'}),mat);
 const t=mat==='ForceField'?Math.max(tr,.6):tr;if(t>0){m.transparent=true;m.opacity=1-t;m.depthWrite=false}return[m,neon,vidrio]};
const lugar=(M4,p,forma)=>{const [x,y,z,a,b,c,d,e,g,h,i,j,sx,sy,sz]=p,q=forma==='Cylinder'?Math.min(sy,sz):0,by=q||sy,bz=q||sz;
 if(forma==='Ball'){const v=Math.min(sx,sy,sz);return M4.set(a*v,b*v,c*v,x,d*v,e*v,g*v,y,h*v,i*v,j*v,z,0,0,0,1)}
 return M4.set(a*sx,b*by,c*bz,x,d*sx,e*by,g*bz,y,h*sx,i*by,j*bz,z,0,0,0,1)};
window.fijar=(n,piezas)=>{const g=new T.Group(),grupos=new Map(),M4=new T.Matrix4();for(const p of piezas){if(p[18]>=.99)continue;const k=[p[19] in geo?p[19]:'Block',p[20],p[18].toFixed(2)].join('|');if(!grupos.has(k))grupos.set(k,[]);grupos.get(k).push(p)}
 for(const [k,ps] of grupos){const forma=k.split('|')[0],[m,neon,vidrio]=pielDe(ps[0][20],new T.Color(1,1,1),ps[0][18],forma);const o=new T.InstancedMesh(geo[forma],m,ps.length);
  ps.forEach((p,i)=>{o.setMatrixAt(i,lugar(M4,p,forma));o.setColorAt(i,new T.Color().setRGB(p[15],p[16],p[17],T.SRGBColorSpace))});o.castShadow=!neon&&!vidrio;o.receiveShadow=!neon;o.frustumCulled=false;g.add(o)}
 fijos[n]=g};
// Corrección de color como la de Roblox: tinte, saturación, contraste y brillo.
const filtro=q=>new ShaderPass({uniforms:{tDiffuse:{value:null},q:{value:new T.Vector3(q[0],q[1],q[2])},tinte:{value:new T.Vector3(q[3],q[4],q[5])}},
 vertexShader:'varying vec2 u;void main(){u=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
 fragmentShader:'varying vec2 u;uniform sampler2D tDiffuse;uniform vec3 q,tinte;void main(){vec3 c=texture2D(tDiffuse,u).rgb*tinte;float g=dot(c,vec3(.3,.59,.11));c=mix(vec3(g),c,1.+q.y*0.+q.z);c=(c-.5)*(1.+q.y)+.5+q.x;gl_FragColor=vec4(clamp(c,0.,1.),1.);}'});
// El resplandor del juego es corto (BloomEffect.Size son pixeles; Mapa.luces usa 12): sólo los niveles finos del filtro.
const montajes=new Map();
function componer(W,H,s,cam,filtros){const n=filtros.length,k=W+'x'+H+'/'+n;
 if(!montajes.has(k)){const c=new EffectComposer(r),toma=new RenderPass(s,cam),fs=filtros.map(filtro);c.addPass(toma);const b=new UnrealBloomPass(new T.Vector2(W,H),.5,0,1);b.compositeMaterial.uniforms.bloomFactors.value=[1,.8,.12,0,0];c.addPass(b);c.addPass(new OutputPass());fs.forEach(x=>c.addPass(x));c.setSize(W,H);montajes.set(k,{c,toma,fs})}
 const m=montajes.get(k);m.toma.scene=s;m.toma.camera=cam;filtros.forEach((q,i)=>{m.fs[i].uniforms.q.value.set(q[0],q[1],q[2]);m.fs[i].uniforms.tinte.value.set(q[3],q[4],q[5])});m.c.render()}
// Luz con textura (partículas, vigas y estelas). luz = LightEmission: 0 tapa lo de atrás, 1 se suma. El brillo puede pasar de 1.
const blanca=(()=>{const c=document.createElement('canvas');c.width=c.height=4;const k=c.getContext('2d');k.fillStyle='#fff';k.fillRect(0,0,4,4);const x=new T.CanvasTexture(c);x.colorSpace=T.SRGBColorSpace;return x})();
const suaves=new Map(),suave=n=>{if(!suaves.has(n)){const t=pintadas[n].clone();t.magFilter=T.LinearFilter;t.minFilter=T.LinearMipmapLinearFilter;t.generateMipmaps=true;t.wrapS=t.wrapT=T.RepeatWrapping;t.needsUpdate=true;suaves.set(n,t)}return suaves.get(n)};
const nitidos=new Map(),nitido=n=>{if(!nitidos.has(n)){const t=pintadas[n].clone();t.magFilter=T.NearestFilter;t.minFilter=T.NearestMipmapLinearFilter;t.generateMipmaps=true;t.needsUpdate=true;nitidos.set(n,t)}return nitidos.get(n)}; // las estampas: cuadritos a filo
const cachos=new Map(),luzMat=(t,luz)=>{const k=t.uuid+'/'+luz.toFixed(2);if(!cachos.has(k))cachos.set(k,new T.ShaderMaterial({uniforms:{m:{value:t},luz:{value:luz}},transparent:true,depthWrite:false,side:T.DoubleSide,blending:T.CustomBlending,blendSrc:T.OneFactor,blendDst:T.OneMinusSrcAlphaFactor,
 vertexShader:'attribute vec4 tono;varying vec4 c;varying vec2 u;void main(){c=tono;u=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
 fragmentShader:'uniform sampler2D m;uniform float luz;varying vec4 c;varying vec2 u;void main(){vec4 t=texture2D(m,u);float a=t.a*c.a;gl_FragColor=vec4(t.rgb*c.rgb*a,a*(1.-luz));}'}));return cachos.get(k)};
const malla4=(s,pos,uv,col,idx,mat,orden)=>{const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(pos,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.setAttribute('tono',new T.Float32BufferAttribute(col,4));g.setIndex(idx);const m=new T.Mesh(g,mat);m.frustumCulled=false;m.propia=1;m.renderOrder=orden;s.add(m)};
const lin=c=>{const q=new T.Color().setRGB(c[0],c[1],c[2],T.SRGBColorSpace);return[q.r,q.g,q.b]};
// En una viga la imagen corre de arriba (Attachment0) a abajo (Attachment1); su lado izquierdo queda hacia el «arriba» de las anclas.
const tira=(s,v,ojo)=>{const P=v.p.map(q=>new T.Vector3(q[0],q[1],q[2])),pos=[],uv=[],col=[],idx=[];
 v.p.forEach((q,i)=>{const p=P[i];let lado;if(q.length>9)lado=new T.Vector3(q[9],q[10],q[11]);else{lado=P[Math.min(P.length-1,i+1)].clone().sub(P[Math.max(0,i-1)]).cross(ojo.clone().sub(p));if(lado.lengthSq()<1e-9)lado.set(1,0,0);lado.normalize()}
  if(v.z)p.add(ojo.clone().sub(p).normalize().multiplyScalar(v.z));lado.multiplyScalar(q[3]/2);const c=lin([q[4],q[5],q[6]]).map(x=>x*v.brillo);
  for(const k of[-1,1]){pos.push(p.x+lado.x*k,p.y+lado.y*k,p.z+lado.z*k);uv.push((1-k)/2,-q[8]);col.push(...c,q[7])}});
 for(let i=0;i<P.length-1;i++){const k=i*2;idx.push(k,k+1,k+2,k+1,k+3,k+2)}
 malla4(s,pos,uv,col,idx,luzMat(v.dibujo&&pintadas[v.dibujo]?suave(v.dibujo):blanca,Math.max(0,Math.min(1,v.luz))),4)};
const particulas=(s,grupos,cam,ojo,claridad)=>{const R=new T.Vector3(),U=new T.Vector3(),F=new T.Vector3();cam.matrixWorld.extractBasis(R,U,F);const ARR=new T.Vector3(0,1,0),todas=[];
 for(const g of grupos){const mat=luzMat(g.dibujo&&pintadas[g.dibujo]?(g.casilla?nitido:suave)(g.dibujo):g.cuadro?cuadrito:tex,Math.max(0,Math.min(1,g.luz))),k=g.brillo*(1+(claridad-1)*g.influye)*(g.humo?.6:1);
  for(const q of g.l){const p=new T.Vector3(q[0],q[1],q[2]);todas.push([p.clone().sub(ojo).dot(F)+g.z-(g.ejes?60:0),mat,g,q,p,k])}}
 todas.sort((a,b)=>a[0]-b[0]);let orden=5;
 for(let i=0;i<todas.length;){const mat=todas[i][1],pos=[],uv=[],col=[],idx=[];
  for(;i<todas.length&&todas[i][1]===mat;i++){const[,,g,q,p,k]=todas[i],vel=new T.Vector3(q[3],q[4],q[5]),rapido=vel.lengthSq()>1e-8;let X=R,Y=U;const haciaOjo=ojo.clone().sub(p),d=haciaOjo.length();haciaOjo.normalize();
   if(g.ejes){X=new T.Vector3(...g.ejes[0]);Y=new T.Vector3(...g.ejes[1])}
   else if(g.mira==='FacingCameraWorldUp'){Y=ARR;X=ARR.clone().cross(haciaOjo).normalize()}
   else if(g.mira==='VelocityParallel'&&rapido){X=vel.clone().normalize();Y=haciaOjo.clone().cross(X).normalize()}
   else if(g.mira==='VelocityPerpendicular'&&rapido){const N=vel.clone().normalize();X=(Math.abs(N.y)>.9?new T.Vector3(1,0,0):ARR.clone().cross(N)).normalize();Y=N.clone().cross(X)}
   let t=q[6]/2;if(g.z){p.addScaledVector(haciaOjo,g.z);t*=Math.max(.05,(d-g.z)/d)}
   const e=Math.pow(2,q[7]),w=t/e,h=t*e,a=-q[8]*Math.PI/180,co=Math.cos(a),se=Math.sin(a),c=lin([q[9],q[10],q[11]]).map(x=>x*k),n=g.n,cx=q[13]%n,cy=Math.floor(q[13]/n),b=pos.length/3,I=g.casilla&&pintadas[g.dibujo].image,[ox,oy,ow,oh]=g.casilla||[];
   for(const[x,y,u,v]of[[-1,-1,0,0],[1,-1,1,0],[1,1,1,1],[-1,1,0,1]]){const px=x*w*co-y*h*se,py=x*w*se+y*h*co;pos.push(p.x+X.x*px+Y.x*py,p.y+X.y*px+Y.y*py,p.z+X.z*px+Y.z*py);I?uv.push((ox+u*ow)/I.width,1-(oy+(1-v)*oh)/I.height):uv.push((cx+u)/n,1-(cy+1-v)/n);col.push(...c,q[12])}
   idx.push(b,b+1,b+2,b,b+2,b+3)}
  malla4(s,pos,uv,col,idx,mat,orden++)}};
// Lo escrito o pintado sobre una tabla (SurfaceGui): se dibuja aparte y se pega en su lugar, detrás de lo que tenga delante.
const tablero=(s,q)=>{const k=2,e=document.createElement('canvas'),c=e.getContext('2d');e.width=q.w*k;e.height=q.h*k;c.scale(k,k);const rgba=v=>'rgba('+v.join(',')+')';
 for(const i of q.lista.sort((a,b)=>(a.z||0)-(b.z||0))){c.save();if(i.clip){c.beginPath();c.rect(...i.clip);c.clip()}
  if(i.lamina){const im=(pintadas[i.lamina]||{}).image;if(im){let[ox,oy,rw,rh]=i.casilla;if(!rw){rw=im.width;rh=im.height}c.imageSmoothingEnabled=!!i.suave;c.globalAlpha=i.opaco;c.drawImage(im,ox,oy,rw,rh,i.x,i.y,i.w,i.h)}c.restore();continue}
  if(i.bg){c.fillStyle=rgba(i.bg);c.fillRect(i.x,i.y,i.w,i.h)}
  if(i.tc&&i.t){usar(i.letra);const[z,l]=i.fija?[i.max,i.envuelve?renglones(i.t,i.w,i.max):i.t.split('\\n')]:escalar(i.t,i.w,i.h,Math.min(100,i.max));c.font=z*EM+'px '+(LETRAS[letra][0]);c.fillStyle=rgba(i.tc);c.textBaseline='middle';c.textAlign=i.izq?'left':i.der?'right':'center';
   const y0=i.arriba?i.y:i.abajo?i.y+i.h-l.length*z:i.y+(i.h-l.length*z)/2;l.forEach((t,n)=>c.fillText(t,i.izq?i.x:i.der?i.x+i.w:i.x+i.w/2,y0+(n+.5)*z))}
  c.restore()}
 const t=new T.CanvasTexture(e);t.colorSpace=T.SRGBColorSpace;t.anisotropy=8;const m=new T.Mesh(new T.PlaneGeometry(q.tam[0],q.tam[1]),q.sola?new T.MeshBasicMaterial({map:t,transparent:true}):new T.MeshStandardMaterial({map:t,transparent:true,roughness:.95}));if(q.sola)m.material.color.setScalar(q.brillo);
 m.applyMatrix4(new T.Matrix4().makeBasis(...q.ejes.map(v=>new T.Vector3(...v))).setPosition(...q.c));m.renderOrder=3;s.add(m)};
// Un dibujo que se repite sobre la cara de una pieza (Texture): empieza en la esquina de arriba a la izquierda.
const repetidos=new Map(),repetido=n=>{if(!repetidos.has(n)){const t=pintadas[n].clone();t.wrapS=t.wrapT=T.RepeatWrapping;t.magFilter=T.NearestFilter;t.minFilter=T.NearestMipmapLinearFilter;t.generateMipmaps=true;t.anisotropy=8;t.needsUpdate=true;repetidos.set(n,t)}return repetidos.get(n)};
const azulejo=(s,q)=>{if(!pintadas[q.dibujo])return;const g=new T.PlaneGeometry(q.tam[0],q.tam[1]),x=q.corre[0]/q.mide[0],y=1-q.corre[1]/q.mide[1],u=q.tam[0]/q.mide[0],v=q.tam[1]/q.mide[1];
 g.setAttribute('uv',new T.Float32BufferAttribute([x,y,x+u,y,x,y-v,x+u,y-v],2));
 const m=new T.Mesh(g,new T.MeshStandardMaterial({map:repetido(q.dibujo),color:new T.Color().setRGB(...q.tinte,T.SRGBColorSpace),transparent:true,opacity:q.opaco,roughness:.95,depthWrite:false}));
 m.applyMatrix4(new T.Matrix4().makeBasis(...q.ejes.map(e=>new T.Vector3(...e))).setPosition(...q.c));m.renderOrder=2;m.receiveShadow=true;m.propia=1;s.add(m)};
window.dibujar=f=>{
 const W=f.ancho,H=f.alto;r.setSize(W,H);
 const col3=c=>new T.Color().setRGB(c[0],c[1],c[2],T.SRGBColorSpace);
 const s=new T.Scene();
 // Cielo y luz según la hora del mapa: día, atardecer o noche.
 const L=f.luz,alt=Math.sin((L.h-6)/12*Math.PI),dia=Math.max(0,Math.min(1,(alt+.05)/.5)),tarde=Math.max(0,Math.min(1,(alt+.6)/.5));
 const mez=(n,t,d)=>new T.Color(n).lerp(new T.Color(t),tarde).lerp(new T.Color(d),dia);
 const alto=mez(0x05060f,0x24315e,0x4f8fd0),bajo=mez(0x10142a,0x9a7480,0xc2d6e8);
 // La atmósfera tiñe el horizonte con su color y lo alto con su lejanía; entre más bruma, más se nota.
 const niebla=bajo.clone().multiplyScalar(.7);let cerca=120,lejosN=800;
 if(L.aire){const c=new T.Color().setRGB(...L.aire.c,T.SRGBColorSpace),l=new T.Color().setRGB(...L.aire.l,T.SRGBColorSpace),k=Math.min(.85,L.aire.z*.3),brilla=.35+.65*Math.max(dia,tarde*.7);
  bajo.lerp(c.clone().multiplyScalar(brilla),k);alto.lerp(l.clone().multiplyScalar(brilla),k*.7);niebla.copy(bajo).multiplyScalar(.85);cerca=60;lejosN=Math.max(320,1500*(1-L.aire.d*1.9))}
 {const k=document.createElement('canvas');k.width=2;k.height=256;const q=k.getContext('2d'),g=q.createLinearGradient(0,0,0,256);g.addColorStop(0,'#'+alto.getHexString());g.addColorStop(.62,'#'+bajo.getHexString());q.fillStyle=g;q.fillRect(0,0,2,256);const x=new T.CanvasTexture(k);x.colorSpace=T.SRGBColorSpace;s.background=x}
 if(f.plano){cerca=1e6;lejosN=2e6;s.background=new T.Color(0x10141f)} // el mapa entero desde arriba: sin niebla ni cielo
 s.fog=new T.Fog(niebla,cerca,lejosN);
 const amb=L.o.map((v,i)=>Math.max(v,L.a[i]));
 s.add(new T.HemisphereLight(col3(amb),col3(amb).multiplyScalar(.45),4.2));
 const sol=new T.DirectionalLight(dia>.3?0xffe9c8:tarde>.4?0xffc890:0x9fb4ff,L.b*(.25+dia*.9+tarde*.35));sol.target.position.set(f.cam[3],0,f.cam[5]);sol.position.copy(sol.target.position).addScaledVector(astroDe(L.h),190);if(L.cielo&&!f.plano)cieloPintado(s,new T.Vector3(f.cam[0],f.cam[1],f.cam[2]),L.cielo,L.h,bajo,L.aire?L.aire.z:0);const ojo=new T.Vector3(f.cam[0],f.cam[1],f.cam[2]);sol.castShadow=L.s!==false&&!f.plano;
 sol.shadow.mapSize.set(2048,2048);Object.assign(sol.shadow.camera,{left:-110,right:110,top:110,bottom:-110,far:480});sol.shadow.bias=-.0006;s.add(sol,sol.target);
 if(f.usa&&fijos[f.usa])s.add(fijos[f.usa]);
 const ponerPieza=(s,p)=>{
  const [x,y,z,a,b,c,d,e,g,h,i,j,sx,sy,sz,cr,cg,cb,tr,forma,mat,extra,sinSombra]=p;
  const col=new T.Color().setRGB(cr,cg,cb,T.SRGBColorSpace);const realce=mat==='Realce',neon=mat==='Neon'||realce,brillo=realce?.66:1.12;const malla=mallas[forma]; // Realce: el blanco de un Highlight, plano y sin resplandor
  if(malla&&tr<.99){const m=neon?new T.MeshBasicMaterial({color:col.clone().multiplyScalar(brillo)}):/_luz[0-9]*$/.test(forma)||extra==='lisa'?new T.MeshStandardMaterial({color:col,roughness:.95}):tr>0||cr*cg*cb<.999?malla.m.clone():malla.m;if(!neon&&m!==malla.m&&m.map)m.color.multiply(col);if(tr>0){m.transparent=true;m.opacity=1-tr;m.depthWrite=false}
   const o=new T.Mesh(malla.G,m),k=[sx,sy,sz].map((v,i)=>malla.tam[i]?v/malla.tam[i]:1);o.matrixAutoUpdate=false;o.castShadow=!neon&&!sinSombra;o.receiveShadow=!neon;
   o.matrix.set(a*k[0],b*k[1],c*k[2],x,d*k[0],e*k[1],g*k[2],y,h*k[0],i*k[1],j*k[2],z,0,0,0,1);s.add(o)}
  else if(tr<.99){
   const vidrio=mat==='Glass'||mat==='Ice'||mat==='ForceField';
   const m=neon?new T.MeshBasicMaterial({color:col.clone().multiplyScalar(brillo)}):forrar(new T.MeshStandardMaterial({color:col,roughness:mat==='Metal'?.35:vidrio?.15:.9,metalness:mat==='Metal'?.6:0,flatShading:forma==='Block'}),mat);
   const t=mat==='ForceField'?Math.max(tr,.6):tr;if(t>0){m.transparent=true;m.opacity=1-t;m.depthWrite=false}
   const o=new T.Mesh(geo[forma]||geo.Block,m);o.matrixAutoUpdate=false;o.castShadow=!neon&&!vidrio&&!sinSombra;o.receiveShadow=!neon;
   const q=forma==='Cylinder'?Math.min(sy,sz):0,by=q||sy,bz=q||sz;
   if(forma==='Ball'){const v=Math.min(sx,sy,sz);o.matrix.set(a*v,b*v,c*v,x,d*v,e*v,g*v,y,h*v,i*v,j*v,z,0,0,0,1)}
   else o.matrix.set(a*sx,b*by,c*bz,x,d*sx,e*by,g*bz,y,h*sx,i*by,j*bz,z,0,0,0,1);
   s.add(o);
   if(extra==='cara')for(const k of[-.22,.22]){const ojo=new T.Mesh(geo.Block,new T.MeshBasicMaterial({color:0x111111}));ojo.matrixAutoUpdate=false;ojo.matrix.multiplyMatrices(new T.Matrix4().set(a,b,c,x,d,e,g,y,h,i,j,z,0,0,0,1),new T.Matrix4().compose(new T.Vector3(k,.1,-.61),new T.Quaternion(),new T.Vector3(.16,.26,.04)));s.add(ojo)}
  }
  if(Array.isArray(extra)&&forma==='Ball'){const v=Math.min(sx,sy,sz)+.7,m=new T.Mesh(geo.Ball,new T.MeshBasicMaterial({color:col3(extra).multiplyScalar(1.5),side:T.BackSide}));m.position.set(x,y,z);m.scale.setScalar(v);s.add(m)} // borde del Highlight
  if(extra==='fuego')for(let k=0;k<14;k++){const m=new T.Sprite(new T.SpriteMaterial({map:tex,color:k%3?0xff6a10:0xffd040,blending:T.AdditiveBlending,depthWrite:false,opacity:.75}));const v=Math.max(sx,2);m.position.set(x+(az()-.5)*v,y+az()*v*1.3,z+(az()-.5)*v);m.scale.setScalar(v*(.35+az()*.6));s.add(m)}
 };
 for(const p of f.piezas)ponerPieza(s,p);
 for(const l of f.luces.sort((a,b)=>Math.hypot(a[0]-f.cam[3],a[1]-f.cam[4],a[2]-f.cam[5])-Math.hypot(b[0]-f.cam[3],b[1]-f.cam[4],b[2]-f.cam[5])).slice(0,14)){const o=new T.PointLight(new T.Color(l[3],l[4],l[5]),l[7]*l[6]*.9,l[6]*1.3,1.7);o.position.set(l[0],l[1],l[2]);s.add(o)}
 const cam=new T.PerspectiveCamera(f.cam[9]||70,W/H,f.plano?500:.1,2000);cam.position.copy(ojo);if(f.cam.length>8)cam.up.set(f.cam[6],f.cam[7],f.cam[8]);cam.lookAt(f.cam[3],f.cam[4],f.cam[5]);cam.updateMatrixWorld();
 const deFrente=cam.getWorldDirection(new T.Vector3()),hondo=v=>{let d=0;for(const q of v.p)d+=(q[0]-ojo.x)*deFrente.x+(q[1]-ojo.y)*deFrente.y+(q[2]-ojo.z)*deFrente.z;return d/v.p.length-(v.z||0)};
 for(const[,v]of f.vigas.map(v=>[hondo(v),v]).sort((a,b)=>b[0]-a[0]))tira(s,v,ojo); // primero las de atrás, como Roblox
 for(const q of f.azulejos||[])azulejo(s,q);
 for(const q of f.tableros||[])tablero(s,q);
 particulas(s,f.nubes,cam,ojo,.25+.75*dia);
 const pinta=()=>componer(W,H,s,cam,f.filtros.filter(q=>Math.abs(q[0])+Math.abs(q[1])+Math.abs(q[2])+Math.abs(3-q[3]-q[4]-q[5])>.004));
 pinta();let bien=pasar();for(let v=0;v<3&&!bien;v++){pinta();bien=pasar()}window.negro=!bien;
 sol.dispose();s.traverse(o=>{if(o.propia)o.geometry.dispose()}); // los materiales no se tiran: sus sombreadores ya compilados sirven para el siguiente cuadro
 const g=document.getElementById('g');g.innerHTML='';const rgba=c=>'rgba('+c.join(',')+')';
 const poner=(t,x,y,w,h,st)=>{const e=document.createElement('div');Object.assign(e.style,{left:x+'px',top:y+'px',width:w+'px',height:h+'px'},st);
  if(t){usar(st.letra);const util=w*(1-2*(st.lados??st.pad??0)),[z,lineas]=st.fija?[st.max,st.envuelve?renglones(t,util,st.max):(partio='',t.split('\\n'))]:escalar(t,util,h*(1-2*(st.pad||0)),Math.min(100,st.max||999)),sp=document.createElement('span');sp.textContent=lineas.join('\\n');sp.style.fontSize=z*EM+'px';sp.style.lineHeight=z+'px';sp.style.textAlign=st.justifyContent=='center'?'center':st.justifyContent=='flex-end'?'right':'left';if(letra){sp.style.fontFamily=LETRAS[letra][0];e.style.overflow='visible';e.style.textShadow=st.sombra?[[1,0],[-1,0],[0,1],[0,-1]].map(([a,b])=>a+'px '+b+'px 0 '+rgba(st.sombra)).join(','):letra=='arcade'?'none':'0 1px 1px #000a'}if(st.trazo){sp.style.webkitTextStroke=2*st.trazo[1]+'px '+rgba(st.trazo[0]);sp.style.paintOrder='stroke fill';sp.style.strokeLinejoin='miter';e.style.textShadow='none'}e.append(sp);if(z<8.5&&/[a-záéíóúñ]{3}/i.test(t))chicas.push(z.toFixed(1)+' '+t);if(partio)chicas.push('se parte «'+partio+'» en: '+t)}g.append(e);if(t&&st.tinta){const o=e.cloneNode(true),s=o.firstChild;o.style.background='none';o.style.textShadow='none';Object.assign(s.style,{webkitTextStroke:'0',color:'transparent',background:'linear-gradient('+(st.tinta[0]+90)+'deg,'+st.tinta.slice(1).map(([k,...c])=>rgba([...c,1])+' '+k*100+'%').join(',')+')',webkitBackgroundClip:'text',backgroundClip:'text'});g.append(o)}};const chicas=[]; // tinta: UIGradient sobre las letras
 for(const q of f.gui){
  if(q.visor){const e=document.createElement('canvas'),w=Math.max(1,Math.round(q.w)),h=Math.max(1,Math.round(q.h));e.width=w*DPR;e.height=h*DPR;Object.assign(e.style,{position:'absolute',left:q.x+'px',top:q.y+'px',width:w+'px',height:h+'px',opacity:q.opaco});
   const s2=new T.Scene(),[ar,ag,ab,lr,lg,lb,dx,dy,dz]=q.luz;s2.add(new T.AmbientLight(new T.Color(ar,ag,ab),3.2));const sol2=new T.DirectionalLight(new T.Color(lr,lg,lb),3.4);sol2.position.set(-dx,-dy,-dz);s2.add(sol2);
   for(const p of q.piezas)ponerPieza(s2,p);s2.traverse(o=>{o.castShadow=o.receiveShadow=false});
   const c2=new T.PerspectiveCamera(q.cam[9]||70,w/h,.1,500);c2.position.set(q.cam[0],q.cam[1],q.cam[2]);c2.up.set(q.cam[6],q.cam[7],q.cam[8]);c2.lookAt(q.cam[3],q.cam[4],q.cam[5]);
   r2.setSize(w,h);r2.render(s2,c2);e.getContext('2d').drawImage(r2.domElement,0,0,w*DPR,h*DPR);sol2.dispose();
   if(q.clip){const[cx,cy,cw,ch]=q.clip;e.style.clipPath='inset('+[Math.max(0,cy-q.y),Math.max(0,q.x+w-cx-cw),Math.max(0,q.y+h-cy-ch),Math.max(0,cx-q.x)].map(v=>v+'px').join(' ')+')'}g.append(e);continue}
  if(q.lamina&&(q.corte||q.mosaico||(q.tinte&&!(q.tinte[0]==q.tinte[1]&&q.tinte[1]==q.tinte[2])))){const im=(pintadas[q.lamina]||{}).image;if(!im)continue;const e=lienzoDe(q,im);Object.assign(e.style,{position:'absolute',left:Math.round(q.x)+'px',top:Math.round(q.y)+'px',opacity:q.opaco,maskImage:velo(q)});if(q.giro)e.style.transform='rotate('+q.giro+'deg)';
   if(q.clip){const[cx,cy,cw,ch]=q.clip;e.style.clipPath='inset('+[Math.max(0,cy-q.y),Math.max(0,q.x+q.w-cx-cw),Math.max(0,q.y+q.h-cy-ch),Math.max(0,cx-q.x)].map(v=>v+'px').join(' ')+')'}g.append(e);continue}
  if(q.lamina){const im=(pintadas[q.lamina]||{}).image;if(!im)continue;let[ox,oy,rw,rh]=q.casilla;if(!rw){rw=im.width;rh=im.height} // sin casilla, la imagen entera
   if(q.llena){const c=q.clip||[q.x,q.y,q.w,q.h],x0=Math.max(q.x,c[0]),y0=Math.max(q.y,c[1]);q.clip=[x0,y0,Math.max(0,Math.min(q.x+q.w,c[0]+c[2])-x0),Math.max(0,Math.min(q.y+q.h,c[1]+c[3])-y0)]} // ScaleType.Crop: llena su lugar y lo que sobra se corta
   const k=(q.llena?Math.max:Math.min)(q.w/rw,q.h/rh),e=document.createElement('div'),x=q.x+(q.w-rw*k)/2,y=q.y+(q.h-rh*k)/2;
   Object.assign(e.style,{left:x+'px',top:y+'px',width:rw*k+'px',height:rh*k+'px',background:'url(/imagenes/'+q.lamina+'.png) '+(-ox*k)+'px '+(-oy*k)+'px / '+im.width*k+'px '+im.height*k+'px no-repeat',imageRendering:q.suave?'auto':'pixelated',opacity:q.opaco,filter:q.negro?'brightness(0)':q.luz<0.9?'brightness('+q.luz+')':'none',maskImage:velo(q)});if(q.giro)e.style.transform='rotate('+q.giro+'deg)';
   if(q.clip){const[cx,cy,cw,ch]=q.clip;e.style.clipPath='inset('+[Math.max(0,cy-y),Math.max(0,x+rw*k-cx-cw),Math.max(0,y+rh*k-cy-ch),Math.max(0,cx-x)].map(v=>v+'px').join(' ')+')'}g.append(e);continue}
  const est={background:q.bg?(q.grad?'linear-gradient('+(q.grad[0]+90)+'deg,'+q.grad.slice(1).map(([k,o])=>rgba([...q.bg.slice(0,3),q.bg[3]*o])+' '+k*100+'%').join(',')+')':rgba(q.bg)):'none',color:q.tc?rgba(q.tc):'#fff',borderRadius:q.r+'px',border:q.b?q.b[3]+'px solid rgb('+q.b.slice(0,3)+')':'none',justifyContent:q.izq?'flex-start':q.der?'flex-end':'center',alignItems:q.arriba?'flex-start':q.abajo?'flex-end':'center',letra:q.letra,pad:q.p,lados:q.pl,max:q.max,fija:q.fija,envuelve:q.envuelve,sombra:q.sombra,trazo:q.trazo,tinta:q.tinta};
  if(q.giro)est.transform='rotate('+q.giro+'deg)';if(q.clip){const[x,y,w,h]=q.clip;est.clipPath='inset('+[Math.max(0,y-q.y),Math.max(0,q.x+q.w-x-w),Math.max(0,q.y+q.h-y-h),Math.max(0,x-q.x)].map(v=>v+'px').join(' ')+')'}
  poner(q.tc?q.t:'',q.x,q.y,q.w,q.h,est)}
 return chicas;
};window.listo=1;
</script>`;
const tipos = { '.js': 'text/javascript', '.html': 'text/html' };
const srv = createServer((q, a) => {
  if (q.url === '/') { a.setHeader('content-type', 'text/html'); return a.end(pagina); }
  if (q.url === '/fuente.woff2') { // la letra del juego (Fredoka One, licencia OFL): npm pack @fontsource/fredoka-one en .herramientas/fuente
    const f = join(dir, '../fuente/paquete/package/files/fredoka-one-latin-400-normal.woff2');
    if (!existsSync(f)) { a.statusCode = 404; return a.end(); }
    a.setHeader('content-type', 'font/woff2'); return a.end(readFileSync(f));
  }
  const otra = { '/arcade.woff2': 'press-start-2p/package/files/press-start-2p-latin-400-normal.woff2', '/oswald.woff2': 'oswald/package/files/oswald-latin-400-normal.woff2' }[q.url];
  if (otra) { // las del menú (Press Start 2P y Oswald, licencia OFL): npm pack @fontsource/press-start-2p y @fontsource/oswald, desempacados en .herramientas/fuente/<nombre>
    const f = join(dir, '../fuente', otra);
    if (!existsSync(f)) { a.statusCode = 404; return a.end(); }
    a.setHeader('content-type', 'font/woff2'); return a.end(readFileSync(f));
  }
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = /^\/(mallas|baldosas|imagenes)\//.test(u) ? join(dir, '..', u) : join(dir, u);
  if (u.includes('..') || !existsSync(f)) { a.statusCode = 404; return a.end(); }
  a.setHeader('content-type', tipos[extname(f)] || 'application/octet-stream'); a.end(readFileSync(f));
}).listen(0);
const url = `http://127.0.0.1:${srv.address().port}/`;
const nav = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
// Cuatro páginas a la vez (una por núcleo) que van tomando el siguiente cuadro. Las escenas se turnan: así de todas hay algo pronto.
const fijos = []; // los mapas que comparten varias fotos (M.foto{ fijo = … })
const cola = escenas.map((n) => JSON.parse(readFileSync(join(dir, `${n}.json`), 'utf8'))
  .filter((f) => !f.fijo || (fijos.push([`${n}/${f.fijo}`, f.piezas]), false)).map((f, i) => [n, i, f.usa ? { ...f, usa: `${n}/${f.usa}` } : f]))
  .flatMap((fotos) => fotos.map((x) => [x[1], x])).sort((a, b) => a[0] - b[0]).map((x) => x[1]);
const tiposDe = (ps) => ps.map((p) => p[19]).filter((x) => x.startsWith('malla:')).map((x) => x.slice(6).split('/')[0]);
const conMalla = [...new Set(cola.flatMap(([, , f]) => [...tiposDe(f.piezas), ...f.gui.flatMap((g) => (g.visor ? tiposDe(g.piezas) : []))]))];
const cielos = [...new Set(cola.flatMap(([, , f]) => [...f.nubes.map((e) => e.dibujo), ...f.vigas.map((e) => e.dibujo), ...(f.luz.cielo ? [...Object.values(f.luz.cielo.caras), f.luz.cielo.astro] : []), ...f.gui.map((g) => g.lamina), ...(f.tableros || []).flatMap((q) => q.lista.map((g) => g.lamina)), ...(f.azulejos || []).map((q) => q.dibujo)]))].filter(Boolean);
const baldosas = join(dir, '../baldosas/baldosas.json');
await Promise.all([0, 1, 2, 3].map(async () => {
  const p = await nav.newPage({ deviceScaleFactor: +process.env.ESCALA || 1 }); // ESCALA=2: el doble de nítida, para enseñarla
  let actual = '';
  p.on('pageerror', (e) => console.log('error', actual, e.message));
  await p.goto(url); await p.waitForFunction('window.listo');
  if (conMalla.length) await p.evaluate((t) => window.cargarMallas(t), conMalla);
  if (cielos.length) await p.evaluate((t) => window.cargarCielos(t), cielos);
  if (existsSync(baldosas) && !process.env.SIN_BALDOSAS) await p.evaluate((d) => window.cargarBaldosas(d), JSON.parse(readFileSync(baldosas, 'utf8')));
  for (const [n, piezas] of fijos) await p.evaluate(([a, b]) => window.fijar(a, b), [n, piezas]);
  for (let x = cola.shift(); x; x = cola.shift()) {
    const [n, i, f] = x;
    actual = `${n} ${f.nombre}`;
    await p.setViewportSize({ width: f.ancho, height: f.alto });
    const chicas = await p.evaluate((q) => window.dibujar(q), f); // letra que en la pantalla de verdad no se lee, o palabras partidas
    if (chicas.length && f.nombre !== 'peleando') console.log(`letra mal en ${actual}:\n   ${chicas.join('\n   ')}`);
    // si aun así quedó negro, es que la tarjeta simulada se soltó: se le da un momento para que regrese y se dibuja de nuevo
    for (let v = 0; v < 4 && await p.evaluate(() => window.negro); v++) { await p.waitForTimeout(250); await p.evaluate((q) => window.dibujar(q), f); }
    writeFileSync(join(dir, `${n}-${String(i).padStart(3, '0')}-${f.nombre}.png`), await p.screenshot());
  }
}));
await nav.close(); srv.close();
