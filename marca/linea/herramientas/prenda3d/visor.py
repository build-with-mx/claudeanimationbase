"""Une plantilla + malla + textura (+ oclusión) en un solo HTML que se abre sin internet.
Uso: python3 visor.py <malla.json> <textura.(png|jpg)> <salida.html> [ao.png] [lado_textura=2048] [titulo] [subtitulo]"""
import sys, base64, io, os
from PIL import Image
mesh,tex,out=sys.argv[1:4]
ao=sys.argv[4] if len(sys.argv)>4 and sys.argv[4]!='-' else None
side=int(sys.argv[5]) if len(sys.argv)>5 else 2048
titulo=sys.argv[6] if len(sys.argv)>6 else 'Prenda 3D'
sub=sys.argv[7] if len(sys.argv)>7 else ''
im=Image.open(tex).convert('RGB')
if im.size[0]!=side: im=im.resize((side,side),Image.LANCZOS)
b=io.BytesIO(); im.save(b,'JPEG',quality=88,subsampling=0 if side<=2048 else 1); 
html=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'visor.tpl.html')).read()
html=html.replace('/*MESH*/null',open(mesh).read()).replace('/*TEX*/','data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode())
html=html.replace('/*AO*/','data:image/png;base64,'+base64.b64encode(open(ao,'rb').read()).decode() if ao else '')
html=html.replace('/*TITULO*/',titulo).replace('/*SUB*/',sub)
open(out,'w').write(html); print('visor',out,round(len(html)/1e6,2),'MB')
