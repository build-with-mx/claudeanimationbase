"""Saca del proyecto de formfabric el maniquí con su pose (malla en mm) y las articulaciones.

Uso: python3 maniqui.py <prenda.ffbrc> <maniqui.json>
"""
from ffenv import *
import sys, base64, numpy as np
c.file_open(path=os.path.abspath(sys.argv[1]))
c.fitshell_set(offset=0)                      # la "cáscara" a 0 mm es el propio cuerpo ya con la pose
g=c.fitshell_get(mesh=True)
pk=[k for k in g if 'pos' in k][0]; tk=[k for k in g if 'tri' in k or 'ind' in k][0]
P=np.array(g[pk],np.float32).reshape(-1,3); T=np.array(g[tk],np.uint32).reshape(-1,3)
J={j['name']:j['posed_position'] for j in c.body_joints()['joints']}
json.dump({'n':len(P),'tris':len(T),'pos':base64.b64encode(P.tobytes()).decode(),'idx':base64.b64encode(T.tobytes()).decode(),'joints':J},open(sys.argv[2],'w'))
print('maniquí',len(P),'vértices',len(T),'triángulos; alto',P[:,1].min().round(0),'a',P[:,1].max().round(0))
