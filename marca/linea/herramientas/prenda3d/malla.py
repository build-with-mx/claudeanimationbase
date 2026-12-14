"""Prepara la malla simulada para verla y exportarla: la afina (cada triángulo en 4), la alisa un poco,
une las costuras (también las fruncidas, donde los puntos de un lado no coinciden con los del otro),
corrige el pellizco del bajo de la espalda (la tela se mete entre los glúteos del maniquí al simular),
suaviza normales entre piezas, le da grosor (cara interior + cantos en cuello y puños; el canalé es más grueso
que el resto; el dobladillo es tela doble y su orilla un doblez redondo) y escribe malla.json (para el visor y
para Blender) y, si se pide, un .glb.
Si la prenda no trae puños como pieza aparte, la boca de cada manga lleva su propio dobladillo, igual que el bajo.

Uso: python3 malla.py <prenda.obj> <salida.json> [grosor_mm=1.8] [textura.jpg salida.glb [normales.jpg]]
"""
import sys, os, json, base64, struct, numpy as np
src,dst=sys.argv[1:3]
T=float(sys.argv[3]) if len(sys.argv)>3 else 1.8
DOBLADILLO=28.0      # alto del dobladillo del cuerpo, mm (el mismo valor que HEM en estampado.py)
DOBLADILLO_MANGA=22.0   # alto del dobladillo de la manga cuando no lleva puño, mm (HEM_M en estampado.py)
V=[];UV=[];F=[];G=[];names=[]
for ln in open(src):
    p=ln.split()
    if not p: continue
    if p[0]=='v': V.append([float(x) for x in p[1:4]])
    elif p[0]=='vt': UV.append([float(x) for x in p[1:3]])
    elif p[0]=='o': names.append(' '.join(p[1:]))
    elif p[0]=='f':
        ix=[q.split('/') for q in p[1:]]
        assert all(q[0]==q[1] for q in ix), 'se espera un vt por vértice'
        ii=[int(q[0])-1 for q in ix]
        for k in range(1,len(ii)-1): F.append([ii[0],ii[k],ii[k+1]]); G.append(len(names)-1)
V=np.array(V,np.float64); UV=np.array(UV,np.float64); F=np.array(F,np.int64); G=np.array(G)
nv=len(V); vg=np.zeros(nv,int); vg[F.reshape(-1)]=np.repeat(G,3)
print('piezas',names,'vertices',nv,'triangulos',len(F))

def fnormals(F): 
    a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]]; return np.cross(b-a,c-a)
# orientar cada pieza hacia afuera (lejos del eje de su propio "tubo")
FN=fnormals(F)
for gi,nm in enumerate(names):
    m=G==gi; cen=V[vg==gi].mean(0); tc=V[F[m]].mean(1)
    r=tc-cen
    # el eje del tubo es la dirección de mayor extensión de la pieza
    u,s,vt=np.linalg.svd(V[vg==gi]-cen,full_matrices=False); ax=vt[0]
    r=r-np.outer(r@ax,ax)
    if not ('Manga' in nm or 'Puno' in nm):      # cuerpo y cuello: medias cáscaras; se usa el centro de toda la prenda
        r=tc-V.mean(0); r[:,1]=0
    sgn=np.sum(np.einsum('ij,ij->i',FN[m],r))
    print(' ',nm,'hacia afuera' if sgn>0 else 'INVERTIDA -> se voltea')
    if sgn<0: F[m]=F[m][:,[0,2,1]]
FN=fnormals(F)

# afinar: cada triángulo se parte en 4 (puntos medios); la textura se conserva
def afinar(V,UV,F,G):
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); es=np.sort(e,axis=1)
    u,inv=np.unique(es,axis=0,return_inverse=True); mid=len(V)+inv.reshape(3,-1).T
    V2=np.vstack([V,(V[u[:,0]]+V[u[:,1]])/2]); UV2=np.vstack([UV,(UV[u[:,0]]+UV[u[:,1]])/2])
    a,b,c=F[:,0],F[:,1],F[:,2]; ab,bc,ca=mid[:,0],mid[:,1],mid[:,2]
    F2=np.concatenate([np.stack([a,ab,ca],1),np.stack([ab,b,bc],1),np.stack([ca,bc,c],1),np.stack([ab,bc,ca],1)])
    return V2,UV2,F2,np.tile(G,4)
SUB=1
for _ in range(SUB): V,UV,F,G=afinar(V,UV,F,G)
nv=len(V); vg=np.zeros(nv,int); vg[F.reshape(-1)]=np.repeat(G,3)
print('afinada: vertices',nv,'triangulos',len(F))

sm=lambda a,b,x: np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
CON_PUNOS=any('Puno' in nm for nm in names)      # sin puños, cada manga termina en su propio dobladillo (más abajo)

# bordes de cada pieza y soldadura de costuras (vértices de piezas distintas que coinciden)
def borde(Fs):
    e=np.sort(np.concatenate([Fs[:,[0,1]],Fs[:,[1,2]],Fs[:,[2,0]]]),axis=1)
    u,c=np.unique(e,axis=0,return_counts=True); return u[c==1]
bv=np.unique(borde(F))
parent=np.arange(nv)
def find(i):
    while parent[i]!=i: parent[i]=parent[parent[i]]; i=parent[i]
    return i
P=V[bv]; d=np.linalg.norm(P[:,None,:]-P[None,:,:],axis=2)
ii,jj=np.where((d<1.5)&(np.arange(len(bv))[:,None]<np.arange(len(bv))[None,:]))
for a,b in zip(bv[ii],bv[jj]):
    ra,rb=find(a),find(b)
    if ra!=rb: parent[rb]=ra
W=np.array([find(i) for i in range(nv)])
print('vertices soldados',int((W!=np.arange(nv)).sum()))
# alisado sobre la malla soldada
WF=W[F]; ed=np.unique(np.sort(np.concatenate([WF[:,[0,1]],WF[:,[1,2]],WF[:,[2,0]]]),axis=1),axis=0)
ob=borde(WF); isb=np.zeros(nv,bool); isb[np.unique(ob)]=True
def lap(P,edges):
    S=np.zeros_like(P); D=np.zeros(len(P))
    np.add.at(S,edges[:,0],P[edges[:,1]]); np.add.at(S,edges[:,1],P[edges[:,0]])
    np.add.at(D,edges[:,0],1); np.add.at(D,edges[:,1],1)
    return S/np.maximum(D,1)[:,None]-P, D>0
def paso(P,lam,w=None):
    d,_=lap(P,ed); db,okb=lap(P,ob)
    d[isb]=db[isb]                       # los bordes abiertos solo se alisan a lo largo del borde
    if w is not None: d=d*w[:,None]
    return P+lam*d
P=V.copy()
for _ in range(3): P=paso(paso(P,0.5),-0.53)         # alisado general suave (Taubin: no encoge)
# pellizco del bajo de la espalda
ymin=P[:,1].min(); zc=np.median(P[:,2])
wloc=(1-sm(60,130,np.abs(P[:,0]-np.median(P[:,0]))))*(1-sm(ymin+150,ymin+260,P[:,1]))*(P[:,2]<zc-40)
for _ in range(60): P=paso(P,0.6,wloc)
V=P[W]            # todas las copias de un vértice soldado quedan en el mismo punto
# costuras fruncidas (manga con puño): los puntos de un lado no coinciden con los del otro y queda una rendija.
# Cada punto de borde sin pareja se lleva al punto más cercano del borde de otra pieza, si está a menos de 4 mm.
def cerrar_rendijas():
    eb=borde(F); solos=np.array([v for v in np.unique(eb) if W[v]==v and (W==v).sum()==1])
    if len(solos)==0: return 0
    a,b=V[eb[:,0]],V[eb[:,1]]; ga=vg[eb[:,0]]; n=0; nuevo=V.copy()
    for v in solos:
        m=ga!=vg[v]; ab=b[m]-a[m]; t=np.clip(((V[v]-a[m])*ab).sum(1)/((ab*ab).sum(1)+1e-12),0,1)
        q=a[m]+ab*t[:,None]; d=np.linalg.norm(q-V[v],axis=1)
        if len(d) and d.min()<4.0: nuevo[v]=q[d.argmin()]; n+=1
    V[:]=nuevo; return n
print('puntos de costura fruncida pegados al otro borde',cerrar_rendijas())
FN=fnormals(F)
# normales suaves por grupo soldado
N=np.zeros((nv,3)); 
for k in range(3): np.add.at(N,W[F[:,k]],FN)
N=N[W]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12
# bordes abiertos de la prenda completa (cuello, bajo, puños)
open_e=borde(W[F])
# conservar la orientación del triángulo dueño de cada borde
own={}
for t in F:
    for a,b in ((t[0],t[1]),(t[1],t[2]),(t[2],t[0])): own[(W[a],W[b])]=(a,b)
edges=[own[(a,b)] if (a,b) in own else own[(b,a)] for a,b in open_e]
print('bordes abiertos',len(edges))
pos0=V
# grosor adaptable: en un pliegue apretado dos capas quedan a menos de T una de otra y la cara interior de una
# asomaría por encima de la otra (manchas negras). Desde cada punto se lanza un rayo hacia adentro; si topa con
# otra parte de la tela antes de T, ahí el grosor se reduce a poco más de la mitad del hueco.
def grosor_adaptable(T=T):
    own=np.unique(W); o=V[own]-N[own]*0.05; d=-N[own]; Lr=T*1.7
    A,B,C=V[F[:,0]],V[F[:,1]],V[F[:,2]]; cen=(A+B+C)/3; cel=max(9.0,Lr*1.5)
    key=lambda q: (np.floor(q[:,0]/cel).astype(np.int64)+1000)*4000000+(np.floor(q[:,1]/cel).astype(np.int64)+1000)*2000+(np.floor(q[:,2]/cel).astype(np.int64)+1000)
    kt=key(cen); order=np.argsort(kt); ks=kt[order]; mid=o+d*(Lr/2); km=key(mid)
    g=np.full(len(own),np.inf)
    for dx in (-1,0,1):
        for dy in (-1,0,1):
            for dz in (-1,0,1):
                k=km+dx*4000000+dy*2000+dz
                lo=np.searchsorted(ks,k,'left'); hi=np.searchsorted(ks,k,'right'); cnt=hi-lo
                if cnt.sum()==0: continue
                r=np.repeat(np.arange(len(own)),cnt); t=order[np.repeat(lo,cnt)+np.arange(cnt.sum())-np.repeat(np.cumsum(cnt)-cnt,cnt)]
                ok=(W[F[t]]!=own[r][:,None]).all(1)                 # no contar los triángulos que tocan al propio punto
                r,t=r[ok],t[ok]
                e1=B[t]-A[t]; e2=C[t]-A[t]; pv=np.cross(d[r],e2); det=np.einsum('ij,ij->i',e1,pv)
                with np.errstate(divide='ignore',invalid='ignore'):
                    inv=1/det; tv=o[r]-A[t]; u=np.einsum('ij,ij->i',tv,pv)*inv; qv=np.cross(tv,e1)
                    v=np.einsum('ij,ij->i',d[r],qv)*inv; h=np.einsum('ij,ij->i',e2,qv)*inv
                hit=(np.abs(det)>1e-9)&(u>=-0.02)&(v>=-0.02)&(u+v<=1.02)&(h>0)&(h<Lr)
                np.minimum.at(g,r[hit],h[hit])
    t=np.where(np.isfinite(g),np.clip(0.55*g-0.05,0.05,T),T)
    full=np.full(nv,T); full[own]=t; t=full
    def vecinos(f,x):                                               # aplica f sobre los vecinos de cada punto (malla soldada)
        out=x.copy(); f.at(out,ed[:,0],x[ed[:,1]]); f.at(out,ed[:,1],x[ed[:,0]]); return out
    t=vecinos(np.minimum,t)                                         # el adelgazamiento alcanza a los puntos de al lado
    for _ in range(3):                                              # y se desvanece poco a poco, sin escalones
        S=np.zeros(nv); D=np.zeros(nv); np.add.at(S,ed[:,0],t[ed[:,1]]); np.add.at(S,ed[:,1],t[ed[:,0]]); np.add.at(D,ed[:,0],1); np.add.at(D,ed[:,1],1)
        t=np.minimum(t,0.5*t+0.5*S/np.maximum(D,1))
    print('grosor adaptable: %d puntos en pliegues apretados, de %d' % (int(np.isfinite(g).sum()),len(own)))
    return t[W]
TV=grosor_adaptable()
# el canalé (cuello y puños) va doblado: es más grueso que el resto, con transición suave en la costura
T_RIB=T*1.55
es_rib=np.array([('Cuello' in names[g] or 'Puno' in names[g]) for g in vg],float)
k=np.zeros(nv); cnt=np.zeros(nv); np.add.at(k,W,es_rib); np.add.at(cnt,W,1); k=(k/np.maximum(cnt,1))[W]
TV=np.minimum(TV,T)*(1+(T_RIB/T-1)*k)
# dobladillo: el bajo del cuerpo va doblado hacia adentro y cosido, así que ahí la tela es doble (el doble de gruesa,
# hacia adentro) y la orilla no es un canto recto sino un doblez redondo. Cada punto sabe a cuántos mm del bajo está por
# su lugar en el patrón (uv.json, junto al .obj). El escalón que se ve por fuera lo pone el relieve de la textura.
# Sin puños, la boca de cada manga termina igual: en su propio dobladillo.
ly=np.full(nv,1e9); alto_d=np.full(nv,DOBLADILLO); uvj=os.path.join(os.path.dirname(os.path.abspath(src)),'uv.json')
if os.path.exists(uvj):
    isl={i['name']:i for i in json.load(open(uvj))['islands']}
    for gi,nm in enumerate(names):
        isla=isl.get(nm.replace('_',' ')); es_manga='Manga' in nm and not CON_PUNOS
        if isla and (nm in ('Frente','Espalda') or es_manga):
            m=vg==gi; ly[m]=(UV[m,1]-isla['offset'][1])/isla['scale']
            if es_manga: alto_d[m]=DOBLADILLO_MANGA
kh=1-sm(alto_d-7,alto_d,ly)
if kh.max()>0:
    TD=grosor_adaptable(T*1.9); TV=TV+(np.maximum(TD,TV)-TV)*kh
    print('dobladillo: %d puntos con tela doble, grosor hasta %.1f mm'%(int((kh>0).sum()),TV[kh>0].max()))
# cara interior y cantos
Vi=V-N*TV[:,None]
pos=[V,Vi]; nor=[N,-N]; uv=[UV,UV]; ins=[np.zeros(nv),np.ones(nv)]
tri=[F, F[:,[0,2,1]]+nv]
en_bajo=lambda a,b: ly[a]<0.5 and ly[b]<0.5
strip=[]
for a,b in edges:
    if not en_bajo(a,b): strip+=[[a,a+nv,b],[b,a+nv,b+nv]]
# doblez redondo del bajo: entre la orilla de afuera y la de adentro van tres filas de puntos sobre media circunferencia
eh=[(a,b) for a,b in edges if en_bajo(a,b)]
if eh:
    hv=np.unique(np.array(eh)); tan=np.zeros((nv,3)); aden=np.zeros((nv,3)); cara={}
    for t in F:
        for i in range(3): cara[(t[i],t[(i+1)%3])]=t[(i+2)%3]
    for a,b in eh:                                   # por punto soldado: hacia dónde corre la orilla y hacia dónde queda la tela
        e=V[b]-V[a]; e/=np.linalg.norm(e)+1e-12; c=cara[(a,b)]; d=V[c]-(V[a]+V[b])/2
        for w in (W[a],W[b]): tan[w]+=e; aden[w]+=d
    abajo=np.cross(tan[W[hv]],N[hv]); abajo-=N[hv]*np.einsum('ij,ij->i',abajo,N[hv])[:,None]
    abajo*=np.where(np.einsum('ij,ij->i',abajo,aden[W[hv]])>0,-1.0,1.0)[:,None]; abajo/=np.linalg.norm(abajo,axis=1,keepdims=True)+1e-12
    r=TV[hv]/2; cen=V[hv]-N[hv]*r[:,None]; fila={}; n0=2*nv
    for k,ang in enumerate((45,90,135)):
        c_,s_=np.cos(np.radians(ang)),np.sin(np.radians(ang)); d=c_*N[hv]+s_*abajo
        pos.append(cen+d*r[:,None]); nor.append(d); uv.append(UV[hv]); ins.append(np.ones(len(hv)))
        fila[k]=dict(zip(hv.tolist(),range(n0+k*len(hv),n0+(k+1)*len(hv))))
    for a,b in eh:
        ra=[a]+[fila[k][a] for k in range(3)]+[a+nv]; rb=[b]+[fila[k][b] for k in range(3)]+[b+nv]
        for k in range(4): strip+=[[ra[k],ra[k+1],rb[k]],[rb[k],ra[k+1],rb[k+1]]]
    print('doblez del bajo: %d puntos de orilla, radio %.1f a %.1f mm'%(len(hv),r.min(),r.max()))
pos=np.vstack(pos); nor=np.vstack(nor); uv=np.vstack(uv); ins=np.concatenate(ins)
tri.append(np.array(strip,np.int64)); idx=np.vstack(tri)
n_out=len(F)
cen=(pos.max(0)+pos.min(0))/2
meta=dict(n=len(pos),nv=nv,tris=len(idx),tris_ext=n_out,min=pos.min(0).tolist(),max=pos.max(0).tolist(),centro=cen.tolist(),piezas=names,grosor=T)
b64=lambda a: base64.b64encode(a.tobytes()).decode()
json.dump(dict(meta=meta,pos=b64(pos.astype('<f4')),nor=b64(np.round(nor*127).astype(np.int8)),
               uv=b64(np.round(np.clip(uv,0,1)*65535).astype('<u2')),ins=b64(ins.astype(np.uint8)),
               idx=b64(idx.astype('<u4'))),open(dst,'w'))
print('malla',dst,meta)

if len(sys.argv)>5:
    tex,glb=sys.argv[4],sys.argv[5]; nrm=sys.argv[6] if len(sys.argv)>6 else None
    # GLB: exterior con la textura; interior y cantos con un color liso oscuro (segundo material)
    scale=0.001
    P=(pos*scale).astype('<f4'); Nn=nor.astype('<f4'); U=np.stack([uv[:,0],1-uv[:,1]],1).astype('<f4')
    i_ext=F.astype('<u4').reshape(-1); i_int=np.vstack([tri[1],tri[2]]).astype('<u4').reshape(-1)
    img=open(tex,'rb').read()
    chunks=[];views=[];off=0
    def add(b,target=None):
        global off
        pad=(-len(b))%4; views.append(dict(buffer=0,byteOffset=off,byteLength=len(b),**({'target':target} if target else {})))
        chunks.append(b+b'\0'*pad); off+=len(b)+pad; return len(views)-1
    vP=add(P.tobytes(),34962); vN=add(Nn.tobytes(),34962); vU=add(U.tobytes(),34962)
    vI1=add(i_ext.tobytes(),34963); vI2=add(i_int.tobytes(),34963); vImg=add(img)
    vNrm=add(open(nrm,'rb').read()) if nrm else None
    acc=[dict(bufferView=vP,componentType=5126,count=len(P),type='VEC3',min=P.min(0).tolist(),max=P.max(0).tolist()),
         dict(bufferView=vN,componentType=5126,count=len(P),type='VEC3'),
         dict(bufferView=vU,componentType=5126,count=len(P),type='VEC2'),
         dict(bufferView=vI1,componentType=5125,count=len(i_ext),type='SCALAR'),
         dict(bufferView=vI2,componentType=5125,count=len(i_int),type='SCALAR')]
    gltf=dict(asset=dict(version='2.0',generator='prenda3d'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='Reliq termica')],
      meshes=[dict(name='prenda',primitives=[dict(attributes=dict(POSITION=0,NORMAL=1,TEXCOORD_0=2),indices=3,material=0),
                                             dict(attributes=dict(POSITION=0,NORMAL=1,TEXCOORD_0=2),indices=4,material=1)])],
      materials=[dict(name='estampado',pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=0.95),**({'normalTexture':dict(index=1,scale=1.0)} if nrm else {})),
                 dict(name='interior',pbrMetallicRoughness=dict(baseColorFactor=[0.022,0.026,0.036,1],metallicFactor=0,roughnessFactor=1.0))],
      textures=[dict(source=0,sampler=0)]+([dict(source=1,sampler=0)] if nrm else []),samplers=[dict(magFilter=9729,minFilter=9987,wrapS=33071,wrapT=33071)],
      images=[dict(bufferView=vImg,mimeType='image/jpeg' if tex.lower().endswith(('jpg','jpeg')) else 'image/png')]+([dict(bufferView=vNrm,mimeType='image/jpeg')] if nrm else []),
      bufferViews=views,accessors=acc,buffers=[dict(byteLength=off)])
    js=json.dumps(gltf,separators=(',',':')).encode(); js+=b' '*((-len(js))%4); bin_=b''.join(chunks)
    with open(glb,'wb') as f:
        f.write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(bin_)))
        f.write(struct.pack('<I4s',len(js),b'JSON')); f.write(js)
        f.write(struct.pack('<I4s',len(bin_),b'BIN\0')); f.write(bin_)
    print('glb',glb,round((12+16+len(js)+len(bin_))/1e6,2),'MB')
