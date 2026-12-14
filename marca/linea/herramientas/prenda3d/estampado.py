"""Construye la textura (atlas) de la prenda a partir de las dos fotos aprobadas.

Uso: python3 estampado.py <carpeta_sim> <foto_frente> <foto_espalda> <salida.png> [tam=4096] [fuente.ttf]
Lee pattern.json (medidas) y uv.json (dónde cae cada pieza en la textura) de la carpeta de simulación.
Las coordenadas de FOTOS (abajo) se leyeron a mano sobre cada foto; para otra prenda se vuelven a medir.
"""
import sys, json, math, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
SIM,FFRONT,FBACK,OUT=sys.argv[1:5]
N=int(sys.argv[5]) if len(sys.argv)>5 else 4096
FONT=sys.argv[6] if len(sys.argv)>6 else None
pat=json.load(open(SIM+'/pattern.json')); M=pat['medidas']; uv=json.load(open(SIM+'/uv.json'))
ISL={i['name']:i for i in uv['islands']}
HC,L,NW,FD,BD,SX,SD,AH,SL,CW,RIB,CUFF=[M[k] for k in ('HC','L','NW','FD','BD','SX','SD','AH','SL','CW','RIB','CUFF')]
TW=2*math.hypot(HC-SX,AH)
front=np.asarray(Image.open(FFRONT).convert('RGB')).astype(np.float32)/255
back=np.asarray(Image.open(FBACK).convert('RGB')).astype(np.float32)/255
BASE=np.array([44,48,58],np.float32)/255       # negro lavado con matiz frío (medido en las fotos)
LILA=np.array([120,109,134],np.float32)/255    # rib del cuello, lila grisáceo lavado
CELL=4.0                                       # tamaño del cuadro del tejido waffle en mm

# ---------- medidas tomadas sobre las fotos (pixeles) ----------
FOTOS=dict(
 frente=dict(cx=795, ancla=(330,-(FD+RIB)), s=2.166, lift=(1,4,6),
   cuello=(797,135,200,195),      # elipse del cuello de la foto: centro x,y y radios
   visible=[(597,135),(500,190),(400,225),(392,232),(388,388),(400,700),(410,1000),(425,1300),(440,1400),(440,1520),(205,1522),(192,1535),(190,1700),(196,1858),(800,1845),(1478,1850),(1492,1700),(1494,1600),(1480,1578),(1200,1540),(1196,1400),(1190,1200),(1185,1000),(1195,800),(1215,600),(1246,395),(1248,222),(1130,170),(1040,150),(1002,135)],
   tapado=[([(385,388),(400,700),(410,1000),(425,1300),(440,1400),(440,1520)],388,1522,+1),
           ([(1246,395),(1215,600),(1195,800),(1185,1000),(1190,1200),(1196,1400),(1200,1540)],395,1545,-1)],
   quitar=[[(240,380),(388,390)],[(1243,397),(1375,385)]],
   manga_izq=dict(ext=[(245,378),(160,560),(60,740),(5,900),(8,1100),(90,1300),(190,1400)], int=[(385,388),(400,700),(410,1000),(425,1300),(440,1400)], y0=380, y1=1400),
   manga_der=dict(ext=[(1371,383),(1445,600),(1505,800),(1536,950),(1536,1150),(1520,1300),(1480,1440)], int=[(1246,395),(1215,600),(1195,800),(1185,1000),(1190,1200),(1196,1400),(1198,1440)], y0=385, y1=1440)),
 espalda=dict(cx=805, ancla=(232,-(BD+RIB)), s=2.12, lift=(21,20,22),
   cuello=(805,148,210,90),
   visible=[(600,170),(500,215),(400,290),(392,298),(388,505),(300,650),(252,800),(242,1000),(240,1300),(240,1440),(258,1650),(275,1802),(800,1800),(1496,1805),(1500,1600),(1496,1500),(1476,1450),(1416,1300),(1400,1200),(1368,1000),(1362,740),(1330,620),(1281,480),(1276,326),(1186,250),(1096,200),(1006,165)],
   tapado=[([(1281,480),(1330,620),(1362,740),(1368,1000),(1400,1200),(1416,1300),(1476,1450)],480,1450,-1)],
   quitar=[[(268,398),(300,412),(388,502)],[(1278,482),(1338,400)]],
   texto_malo=(740,250,865,308),  # "Reliq" mal escrito por la IA: se tapa y se vuelve a escribir
   manga_izq=dict(ext=[(272,398),(200,500),(100,720),(30,900),(0,960),(0,1385)], int=[(385,500),(300,650),(252,800),(242,1000),(238,1300),(212,1385)], y0=400, y1=1385)))

def sample(img,X,Y):
    h,w=img.shape[:2]
    X=np.clip(X,0,w-1.001); Y=np.clip(Y,0,h-1.001)
    x0=X.astype(np.int32); y0=Y.astype(np.int32); fx=(X-x0)[...,None]; fy=(Y-y0)[...,None]
    return (img[y0,x0]*(1-fx)+img[y0,x0+1]*fx)*(1-fy)+(img[y0+1,x0]*(1-fx)+img[y0+1,x0+1]*fx)*fy
def sstep(a,b,x):
    t=np.clip((x-a)/(b-a+1e-9),0,1); return t*t*(3-2*t)
def vnoise(X,Y,cell,seed):
    gx=X/cell; gy=Y/cell; x0=np.floor(gx).astype(np.int64); y0=np.floor(gy).astype(np.int64); fx=gx-x0; fy=gy-y0
    fx=fx*fx*(3-2*fx); fy=fy*fy*(3-2*fy)
    def h(i,j):
        n=(i*374761393+j*668265263+seed*974711)&0xffffffff; n=((n^(n>>13))*1274126177)&0xffffffff
        return ((n^(n>>16))&0xffff)/65535.0
    return ((h(x0,y0)*(1-fx)+h(x0+1,y0)*fx)*(1-fy)+(h(x0,y0+1)*(1-fx)+h(x0+1,y0+1)*fx)*fy).astype(np.float32)
def fabric(X,Y,seed=1,rib=None,col=BASE):
    """Tela en mm: lavado irregular + trama waffle (o canalé si rib='x'/'y'/arreglo)."""
    wash=0.55*vnoise(X,Y,90,seed)+0.3*vnoise(X,Y,31,seed+1)+0.15*vnoise(X,Y,9,seed+2)
    grain=vnoise(X,Y,0.8,seed+3)
    if rib is None:
        ux=(X/CELL)%1; uy=(Y/CELL)%1
        line=np.minimum(np.minimum(ux,1-ux),np.minimum(uy,1-uy))*CELL
        tex=0.70+0.62*(1-sstep(0.25,1.15,line))
    else:
        r=X if isinstance(rib,str) and rib=='x' else (Y if isinstance(rib,str) else rib)
        tex=0.70+0.40*(0.5-0.5*np.cos(r/2.3*2*np.pi))
    v=(0.80+0.40*wash)*tex*(0.86+0.28*grain)
    return col[None,None,:]*v[...,None]
def tone(img,lift):
    """Iguala el negro de cada foto al negro base (solo baja las sombras, no las luces)."""
    lum=img.mean(-1,keepdims=True); w=1-sstep(0.22,0.70,lum)
    return np.clip(img-np.array(lift,np.float32)/255*w,0,1)
def blurmask(shape,draw,feather):
    im=Image.new('L',(shape[1],shape[0]),0); draw(ImageDraw.Draw(im))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(feather))).astype(np.float32)/255

PPM=ISL['Frente']['scale']*N                     # pixeles de textura por mm
def tejido_real(photo,caja,ppm_foto,seed=3):
    """Relieve del tejido waffle sacado de una zona lisa de la foto y repetido por parches (media 1)."""
    x0,y0,x1,y1=caja; lum=photo[y0:y1,x0:x1].mean(-1)
    g=Image.fromarray((np.clip(lum,0,1)*255).astype(np.uint8))
    low=np.asarray(g.filter(ImageFilter.GaussianBlur(3.5))).astype(np.float32)/255
    mod=np.clip(lum/(low+1e-3),0.4,2.0)
    k=PPM/ppm_foto
    mod=np.asarray(Image.fromarray(mod).resize((int(mod.shape[1]*k),int(mod.shape[0]*k)),Image.BICUBIC))
    mod=mod/mod.mean()
    T=min(mod.shape[0],240)-2; O=64; step=T-O
    r=np.random.default_rng(seed)
    w1=np.ones(T,np.float32); ramp=0.5-0.5*np.cos(np.linspace(0,np.pi,O)); w1[:O]=ramp; w1[-O:]=ramp[::-1]
    w=np.outer(w1,w1)
    acc=np.zeros((N+T,N+T),np.float32); nrm=np.zeros((N+T,N+T),np.float32)
    for j in range(-O,N,step):
        for i in range(-O,N,step):
            ox=r.integers(0,mod.shape[1]-T+1); oy=r.integers(0,mod.shape[0]-T+1)
            t=mod[oy:oy+T,ox:ox+T]
            if r.random()<0.5: t=t[:,::-1]
            if r.random()<0.5: t=t[::-1]
            acc[j+O:j+O+T,i+O:i+O+T]+=w*(t-1); nrm[j+O:j+O+T,i+O:i+O+T]+=w*w
    return (1+acc/np.sqrt(nrm+1e-6))[O:O+N,O:O+N]
QMOD=tejido_real(back,(400,1540,1200,1700),2.12)
atlas=np.zeros((N,N,3),np.float32)
gy,gx=np.mgrid[0:N,0:N].astype(np.float32)
atlas[:]=BASE[None,None,:]*(QMOD*(0.86+0.28*vnoise(gx/PPM,gy/PPM,60,50)))[...,None]   # fondo de tela
del gx,gy

def panel_grid(name):
    i=ISL[name]; s=i['scale']; ox,oy=i['offset']; w,h=i['size_mm']
    x0=int(math.floor(ox*N)); x1=int(math.ceil((ox+w*s)*N)); y1=N-int(math.floor(oy*N)); y0=N-int(math.ceil((oy+h*s)*N))
    pad=10; x0=max(0,x0-pad); x1=min(N,x1+pad); y0=max(0,y0-pad); y1=min(N,y1+pad)
    px,py=np.meshgrid(np.arange(x0,x1)+0.5,np.arange(y0,y1)+0.5)
    lx=(px/N-ox)/s; ly=((N-py)/N-oy)/s             # mm locales del panel (origen abajo-izquierda)
    return (x0,y0,x1,y1),lx.astype(np.float32),ly.astype(np.float32)
def tela(rect,lx,ly,seed):
    """Tela lisa del panel: negro lavado con manchas suaves de lavado + tejido real."""
    x0,y0,x1,y1=rect
    wash=0.55*vnoise(lx,ly,90,seed)+0.3*vnoise(lx,ly,31,seed+1)+0.15*vnoise(lx,ly,9,seed+2)
    return BASE[None,None,:]*(QMOD[y0:y1,x0:x1]*(0.84+0.32*wash))[...,None]
def put(rect,img):
    x0,y0,x1,y1=rect; atlas[y0:y1,x0:x1]=np.clip(img,0,1)
def mix(a,b,m): return a*(1-m[...,None])+b*m[...,None]
def dist_poly(X,Y,pts):
    """Distancia (mm) de cada pixel a una polilínea, y la longitud de arco del punto más cercano."""
    P=np.array(pts,np.float32); seg=np.linalg.norm(np.diff(P,axis=0),axis=1); arc=np.concatenate([[0],np.cumsum(seg)])
    best=np.full(X.shape,1e9,np.float32); barc=np.zeros(X.shape,np.float32)
    for k in range(len(P)-1):
        ax,ay=P[k]; bx,by=P[k+1]; dx,dy=bx-ax,by-ay; l2=dx*dx+dy*dy+1e-9
        t=np.clip(((X-ax)*dx+(Y-ay)*dy)/l2,0,1); d=np.hypot(X-(ax+t*dx),Y-(ay+t*dy))
        m=d<best; best=np.where(m,d,best); barc=np.where(m,arc[k]+t*seg[k],barc)
    return best,barc
def costura(out,d,seed,X,Y,fuerza=1.0):
    """Costura a la vista: sombra en el borde y un cordón claro deshilachado a unos mm."""
    n=vnoise(X,Y,1.4,seed)
    out=out*(1-0.45*fuerza*np.exp(-(d/1.6)**2))[...,None]
    return out+(0.035*fuerza*np.exp(-((d-5.0)/0.8)**2)*(0.3+1.4*n))[...,None]

# ---------- CUERPO ----------
def cuerpo(name,photo,F,caida,seed,texto=None):
    rect,lx,ly=panel_grid(name)
    X=lx-HC; Y=ly-L                                 # mm del patrón: x centrado, y=0 arriba
    s=F['s']; PX=F['cx']+X*s; PY=F['ancla'][0]+(F['ancla'][1]-Y)*s
    col=tone(sample(photo,PX,PY),F['lift'])
    fab=tela(rect,lx,ly,seed)
    ex,ey,ea,eb=F['cuello']
    def draw(d):
        d.polygon([tuple(p) for p in F['visible']],fill=255)
        d.ellipse([ex-ea-10,ey-eb-10,ex+ea+10,ey+eb+10],fill=0)
        if 'texto_malo' in F: d.rectangle(F['texto_malo'],fill=0)
        for ln in F.get('quitar',[]): d.line([tuple(p) for p in ln],fill=0,width=46)
    mk=sstep(0.55,0.97,blurmask(photo.shape,draw,11))      # se mete ~1 cm hacia adentro del borde de la prenda
    m=sample(mk[...,None],PX,PY)[...,0]
    soft=np.asarray(Image.fromarray((photo*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(26))).astype(np.float32)/255
    out=mix(fab,col,m)
    for inner,y0,y1,side in F['tapado']:           # zonas que las mangas tapan en la foto
        xin=np.interp(PY,[p[1] for p in inner],[p[0] for p in inner])
        d=(xin-PX)*side                             # >0 dentro de la zona tapada
        zone=sstep(-80,-6,d)*sstep(y0-70,y0+30,PY)*(1-sstep(y1-10,y1+90,PY))
        dd=np.clip(d,0,None)
        mir=tone(sample(soft,xin+side*(dd+40),PY),F['lift'])
        mir=(0.25*mir+0.75*mir.mean(-1,keepdims=True)*((BASE/BASE.mean())**0.5)[None,None,:])*(fab/BASE[None,None,:])   # humo continuado, sin detalle ni color
        fade=0.85*np.clip(1-dd/(105*s),0,1)**1.7
        out=mix(out,mix(fab,mir,fade),zone)
    if texto: out=texto(out,X,Y,fab)
    # costuras de hombro, sisa y costado (a la vista, como en la foto)
    for a,b in (((SX,-SD),(NW,0)),((-SX,-SD),(-NW,0))): out=costura(out,dist_poly(X,Y,[a,b])[0],seed+20,X,Y,0.8)
    for a,b in (((HC,-SD-AH),(SX,-SD)),((-HC,-SD-AH),(-SX,-SD))): out=costura(out,dist_poly(X,Y,[a,b])[0],seed+21,X,Y,1.0)
    out=out*(1-0.35*np.exp(-(np.minimum(HC-X,HC+X)/1.5)**2))[...,None]
    # cuello de rib pintado: franja de RIB mm desde el borde del escote
    k=0.5523; tt=np.linspace(0,1,60)[:,None]
    def bez(p0,c1,c2,p1): return ((1-tt)**3*p0+3*(1-tt)**2*tt*c1+3*(1-tt)*tt**2*c2+tt**3*p1)
    A=bez(np.array([NW,0.]),np.array([NW,-caida*k]),np.array([NW*k,-caida]),np.array([0,-caida]))
    curve=np.vstack([[NW,12.0],A,A[::-1][1:]*[-1,1],[-NW,12.0]]).astype(np.float32)
    sel=(np.abs(X)<NW+RIB+14)&(Y>-(caida+RIB+14))
    ys,xs=np.where(sel); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
    Xs,Ys=X[y0:y1,x0:x1],Y[y0:y1,x0:x1]
    d,arc=dist_poly(Xs,Ys,curve)
    rib=fabric(Xs,Ys,seed+7,rib=arc,col=LILA)
    rib=rib*(0.80+0.20*sstep(0,3.0,d))[...,None]*(1-0.25*sstep(RIB-6,RIB,d))[...,None]   # borde enrollado y sombra hacia la costura
    band=1-sstep(RIB-0.5,RIB+0.5,d)
    sub=out[y0:y1,x0:x1]
    sub=sub*(1-0.55*np.exp(-((d-RIB-0.6)/1.0)**2))[...,None]        # sombra de la costura del cuello
    sub=sub+(0.07*np.exp(-((d-RIB-4.5)/0.7)**2)*(0.5+vnoise(Xs,Ys,1.2,seed+9)))[...,None]   # pespunte
    out[y0:y1,x0:x1]=mix(sub,rib,band)
    put(rect,out)

def texto_espalda(out,X,Y,fab):
    """Vuelve a escribir 'Reliq' pequeño bajo el cuello (la IA lo escribió mal)."""
    if not FONT: return out
    ppm=8.0; W,H=int(120*ppm),int(40*ppm)
    im=Image.new('L',(W,H),0); f=ImageFont.truetype(FONT,int(21*ppm))
    d=ImageDraw.Draw(im); bb=d.textbbox((0,0),'Reliq',font=f)
    d.text(((W-(bb[2]-bb[0]))/2-bb[0],(H-(bb[3]-bb[1]))/2-bb[1]),'Reliq',font=f,fill=255)
    a=np.asarray(im.filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32)/255
    cy=-(BD+RIB+21)                                   # centro del texto, mm bajo el punto alto
    tx=(X+60)*ppm; ty=(cy+20-Y)*ppm
    inside=(tx>=0)&(tx<W-1)&(ty>=0)&(ty<H-1)
    al=np.where(inside,sample(a[...,None],tx,ty)[...,0],0)
    al=al*(0.6+0.4*vnoise(X,Y,1.1,91))*0.92          # tinta gastada
    vino=np.array([150,66,86],np.float32)/255
    ink=vino[None,None,:]*(fab/BASE[None,None,:])**0.6
    return mix(out,ink,al)

# ---------- MANGAS ----------
def media_manga(photo,G,lift,d,t,fab):
    """Mitad de manga: d = mm desde la línea alta de la manga, t = mm desde la copa."""
    s=(G['y1']-G['y0'])/(SL-CUFF)
    PY=G['y0']+t*s
    xo=np.interp(PY,[p[1] for p in G['ext']],[p[0] for p in G['ext']])
    xi=np.interp(PY,[p[1] for p in G['int']],[p[0] for p in G['int']])
    hw=TW/2-(TW/2-CW/2)*np.clip(t/SL,0,1)
    dr=np.sign(xi-xo)
    est=np.clip(hw*s/(np.abs(xi-xo)+1e-6),1.0,G.get('estira',1.25))     # estira un poco para llenar la media manga
    PX=(xo+xi)/2+dr*(d-hw/2)*s/est
    col=tone(sample(photo,PX,PY),lift)
    w=photo.shape[1]
    m=sstep(6,46,(PX-xo)*dr)*sstep(18,60,(xi-PX)*dr)*sstep(2,30,PX)*sstep(2,30,w-1-PX)
    m=m*sstep(-10,30,t*s)*(1-sstep((SL-CUFF)*s-6,(SL-CUFF)*s+6,t*s))
    return mix(fab,col,m)
def manga(name,frente,espalda,frente_en_x_negativo,seed):
    rect,lx,ly=panel_grid(name)
    X=lx-TW/2; t=SL-ly                               # x centrado en la línea alta; t desde la copa
    fab=tela(rect,lx,ly,seed)
    d=np.abs(X)
    Fh=media_manga(*frente,d,t,fab); Bh=media_manga(*espalda,d,t,fab)
    sgn=-1.0 if frente_en_x_negativo else 1.0
    out=mix(Bh,Fh,sstep(-18,18,X*sgn))               # fundido en la línea alta de la manga
    hw=TW/2-(TW/2-CW/2)*np.clip(t/SL,0,1)
    out=mix(out,fab,sstep(hw-16,hw-2,d))             # hacia la costura de abajo: tela lisa
    out=costura(out,t,seed+30,lx,ly,1.0)             # costura de la sisa (copa de la manga)
    # puño de rib pintado
    rib=fabric(lx,ly,seed+5,rib='x',col=BASE*0.80)
    rib=rib*(0.85+0.15*sstep(0,4,ly))[...,None]
    seam=np.exp(-((ly-CUFF)/1.1)**2)
    gather=(0.5-0.5*np.cos(lx/5.5*2*np.pi))*np.exp(-np.clip(ly-CUFF,0,None)/9.0)   # frunces sobre el puño
    out=out*(1-0.22*gather)[...,None]
    out=mix(out,rib,1-sstep(CUFF-0.5,CUFF+0.5,ly))*(1-0.5*seam)[...,None]
    put(rect,out)

Ff,Fb=FOTOS['frente'],FOTOS['espalda']
cuerpo('Frente',front,Ff,FD,11)
cuerpo('Espalda',back,Fb,BD,12,texto_espalda)
# Manga L = brazo izquierdo de quien la viste (a la derecha en la foto de frente)
manga('Manga L',(front,Ff['manga_der'],Ff['lift']),(back,Fb['manga_izq'],Fb['lift']),True,13)
manga('Manga R',(front,Ff['manga_izq'],Ff['lift']),(back,Fb['manga_izq'],Fb['lift']),False,14)
im=Image.fromarray((np.clip(atlas,0,1)*255+0.5).astype(np.uint8))
im.save(OUT)
print('textura',OUT,im.size)
