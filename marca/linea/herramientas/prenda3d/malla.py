"""Prepara la malla simulada para verla y exportarla: la afina (cada triángulo en 4), la alisa un poco,
une las costuras (también las fruncidas, donde los puntos de un lado no coinciden con los del otro),
corrige el pellizco del bajo de la espalda (la tela se mete entre los glúteos del maniquí al simular),
suaviza normales entre piezas, le da grosor (cara interior + cantos en cuello, bajo y puños; el canalé es
más grueso que el resto) y escribe malla.json (para el visor y para Blender) y, si se pide, un .glb.
Si la prenda no trae puños como pieza aparte, rehace el final de las mangas como tubo limpio.

Uso: python3 malla.py <prenda.obj> <salida.json> [grosor_mm=1.8] [textura.jpg salida.glb [normales.jpg]]
"""
import sys, json, base64, struct, numpy as np
src,dst=sys.argv[1:3]
T=float(sys.argv[3]) if len(sys.argv)>3 else 1.8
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

# puños: al simular, el final de la manga choca con la mano del maniquí y se arruga o se dobla hacia adentro.
# El último tramo de cada manga se rehace como un tubo limpio. Cada punto se coloca según su lugar en el patrón
# (la textura): a qué altura de la manga está y en qué parte de la vuelta, así el estampado no se mueve.
PUNO_MM,PUNO_MEZCLA,PUNO_CIERRE=80.0,25.0,0.10    # tramo rehecho, tramo de transición y cuánto se cierra el puño
sm=lambda a,b,x: np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
def rehacer_puno(gi,nm):
    idx=np.where(vg==gi)[0]; uv=UV[idx]; q=V[idx]
    Fs=F[G==gi]; e=np.concatenate([Fs[:,[0,1]],Fs[:,[1,2]]])
    k=np.median(np.linalg.norm(V[e[:,0]]-V[e[:,1]],axis=1)/(np.linalg.norm(UV[e[:,0]]-UV[e[:,1]],axis=1)+1e-12))  # mm por unidad de textura
    u0,u1,v0,v1=uv[:,0].min(),uv[:,0].max(),uv[:,1].min(),uv[:,1].max()
    lo=uv[:,1]<v0+1e-4*(v1-v0); hi=uv[:,1]>v1-1e-4*(v1-v0)     # los puntos que están justo en cada extremo
    if np.ptp(uv[lo,0])<np.ptp(uv[hi,0]): t=(uv[:,1]-v0)*k; hc=np.ptp(uv[lo,0])/2     # el puño es el extremo angosto
    else: t=(v1-uv[:,1])*k; hc=np.ptp(uv[hi,0])/2
    L=(v1-v0)*k; hw=hc+((u1-u0)/2-hc)*t/L                 # medio ancho del patrón a esa altura
    th=np.pi*(uv[:,0]-(u0+u1)/2)/hw                       # parte de la vuelta, de -pi a pi (la costura queda en +-pi)
    ban=(t>PUNO_MM)&(t<PUNO_MM+PUNO_MEZCLA); arr=(t>PUNO_MM+70)&(t<PUNO_MM+70+PUNO_MEZCLA)
    cb,tb=q[ban].mean(0),t[ban].mean(); ax=cb-q[arr].mean(0); ax/=np.linalg.norm(ax)
    e1=np.cross(ax,[0,0,1.0]); e1/=np.linalg.norm(e1); e2=np.cross(ax,e1)
    r=(q[ban]-cb)-np.outer((q[ban]-cb)@ax,ax); psi=np.arctan2(r@e2,r@e1)
    z=[np.exp(1j*(psi-sg*th[ban])).mean() for sg in (1,-1)]; sg=1 if abs(z[0])>=abs(z[1]) else -1
    fi=np.angle(z[0] if sg==1 else z[1]); rad=np.linalg.norm(r,axis=1)
    R=hw*k/np.pi*(1-PUNO_CIERRE*(1-sm(40,65,t)))           # radio natural de la tela a esa altura, algo más cerrado en el puño
    nuevo=cb+np.outer(tb-t,ax)+R[:,None]*(np.outer(np.cos(sg*th+fi),e1)+np.outer(np.sin(sg*th+fi),e2))
    w=1-sm(PUNO_MM,PUNO_MM+PUNO_MEZCLA,t)
    V[idx]=q+(nuevo-q)*w[:,None]
    print('  puño de %s rehecho: %d puntos, ajuste de la vuelta %.2f (1 = perfecto), radio de apoyo %.0f a %.0f mm, se movieron hasta %.0f mm'
          %(nm,int((w>0).sum()),max(abs(z[0]),abs(z[1])),rad.min(),rad.max(),np.linalg.norm((nuevo-q)*w[:,None],axis=1).max()))
CON_PUNOS=any('Puno' in nm for nm in names)
for gi,nm in enumerate(names):
    if 'Manga' in nm and not CON_PUNOS: rehacer_puno(gi,nm)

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
def grosor_adaptable():
    own=np.unique(W); o=V[own]-N[own]*0.05; d=-N[own]; Lr=T*1.7
    A,B,C=V[F[:,0]],V[F[:,1]],V[F[:,2]]; cen=(A+B+C)/3; cel=9.0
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
# cara interior y cantos
Vi=V-N*TV[:,None]
pos=np.vstack([V,Vi]); nor=np.vstack([N,-N]); uv=np.vstack([UV,UV]); ins=np.concatenate([np.zeros(nv),np.ones(nv)])
tri=[F, F[:,[0,2,1]]+nv]
strip=[]
for a,b in edges: strip+=[[a,a+nv,b],[b,a+nv,b+nv]]
tri.append(np.array(strip,np.int64)); idx=np.vstack(tri)
n_out=len(F)
cen=(pos.max(0)+pos.min(0))/2
meta=dict(n=len(pos),tris=len(idx),tris_ext=n_out,min=pos.min(0).tolist(),max=pos.max(0).tolist(),centro=cen.tolist(),piezas=names,grosor=T)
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
