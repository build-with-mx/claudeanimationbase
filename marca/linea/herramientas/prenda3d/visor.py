"""Une plantilla + malla + textura (+ sombras, relieve y maniquí) en un solo HTML que se abre sin internet.

Uso: python3 visor.py <malla.json> <textura.(png|jpg)> <salida.html> [--ao ao.png] [--lado 2048]
        [--titulo T] [--sub S] [--maniqui maniqui.json] [--material material.png] [--mmuv 1305.7]
"""
import sys, base64, io, os, json, argparse
import numpy as np
from PIL import Image
ap=argparse.ArgumentParser(); ap.add_argument('malla'); ap.add_argument('textura'); ap.add_argument('salida')
ap.add_argument('--ao'); ap.add_argument('--lado',type=int,default=2048); ap.add_argument('--titulo',default='Prenda 3D'); ap.add_argument('--sub',default='')
ap.add_argument('--maniqui'); ap.add_argument('--material'); ap.add_argument('--mmuv',type=float,default=1305.7)
a=ap.parse_args()
def jpg(path,side,q,gris=False):
    im=Image.open(path).convert('L' if gris else 'RGB')
    if im.size[0]!=side: im=im.resize((side,side),Image.LANCZOS)
    b=io.BytesIO(); im.save(b,'JPEG',quality=q,subsampling=0 if side<=2048 else 1); return 'data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode()
def png(path,side=None):
    im=Image.open(path)
    if side and im.size[0]!=side: im=im.resize((side,side),Image.LANCZOS)
    b=io.BytesIO(); im.save(b,'PNG',optimize=True); return 'data:image/png;base64,'+base64.b64encode(b.getvalue()).decode()
cuerpo='null'
if a.maniqui:
    m=json.load(open(a.maniqui)); P=np.frombuffer(base64.b64decode(m['pos']),np.float32).reshape(-1,3); T=np.frombuffer(base64.b64decode(m['idx']),np.uint32).reshape(-1,3)
    fn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); N=np.zeros_like(P)
    for k in range(3): np.add.at(N,T[:,k],fn)
    N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12
    assert len(P)<65536
    b64=lambda x: base64.b64encode(x.tobytes()).decode()
    cuerpo=json.dumps(dict(n=len(P),pos=b64(P.astype('<f4')),nor=b64(np.round(N*127).astype(np.int8)),idx=b64(T.astype('<u2'))))
html=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'visor.tpl.html')).read()
html=html.replace('/*MESH*/null',open(a.malla).read()).replace('/*BODY*/null',cuerpo).replace('/*TEX*/',jpg(a.textura,a.lado,88))
html=html.replace('/*AO*/',png(a.ao) if a.ao else '').replace('/*MAT*/',png(a.material,min(a.lado,2048)) if a.material else '').replace('/*MMUV*/1305.7',repr(a.mmuv))
html=html.replace('/*TITULO*/',a.titulo).replace('/*SUB*/',a.sub)
open(a.salida,'w').write(html); print('visor',a.salida,round(len(html)/1e6,2),'MB')
