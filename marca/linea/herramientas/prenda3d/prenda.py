"""Arma, cose y simula la manga larga térmica oversize en formfabric y exporta la malla.

Uso:  python3 prenda.py <separacion_malla_mm> <cuadros> <carpeta_salida> [clave=valor ...]
Ej.:  python3 prenda.py 14 150 salida            (calidad final, ~4 min)
      python3 prenda.py 18 150 prueba            (prueba rápida, ~2 min)
Claves: brazo (grados que bajan los brazos), piel (mm entre tela y maniquí), y cualquier medida de M (HC, L, NW, FD, BD, SX, SD, AH, SL, CW).
"""
from ffenv import *
import math, time, sys
PD=float(sys.argv[1]) if len(sys.argv)>1 else 18.0
FR=int(sys.argv[2]) if len(sys.argv)>2 else 150
OUT=os.path.abspath(sys.argv[3] if len(sys.argv)>3 else 'salida')
OPT=dict(a.split('=') for a in sys.argv[4:])
os.makedirs(OUT,exist_ok=True)

# --- Medidas del patrón en mm (propuesta; se validan con muestra física) ---
M=dict(
 HC=300,   # medio ancho de pecho  -> 60 cm de pecho en plano
 L=780,    # largo total desde el punto alto del hombro
 NW=80,    # medio ancho de la abertura del cuello (borde interior del rib)
 FD=75,    # caída del cuello al frente
 BD=18,    # caída del cuello en espalda
 SX=278,   # medio ancho de hombros (hombro caído)
 SD=50,    # caída del hombro
 AH=270,   # altura de sisa
 SL=510,   # largo de manga (incluye 5 cm de puño)
 CW=240,   # contorno del puño
 RIB=24,   # ancho del rib del cuello (se pinta en la textura)
 CUFF=50)  # alto del puño (se pinta en la textura)
for k in list(M):
    if k in OPT: M[k]=float(OPT[k])
BRAZO=float(OPT.get('brazo',16))
HC,L,NW,FD,BD,SX,SD,AH,SL,CW=[M[k] for k in ('HC','L','NW','FD','BD','SX','SD','AH','SL','CW')]
TW=2*math.hypot(HC-SX,AH)          # ancho de la copa de la manga = 2 x largo de sisa

c.file_new(); c.body_load_default(name='MPFB2 Male')
# maniquí: antebrazos rectos y brazos un poco más abajo que la pose en A
c.body_pose(joints={'lowerarm01.L':{'axis':[0.7362,0.6767,-0.0038],'angle':46.62},'lowerarm01.R':{'axis':[0.7362,-0.6767,0.0038],'angle':46.62}}, replace=True)
c.body_pose(joints={'upperarm01.L':{'axis':[0,0,1],'angle':-BRAZO},'upperarm01.R':{'axis':[0,0,1],'angle':BRAZO}})

def cuerpo(caida,dx=0):
    k=0.5523
    pts=[[-HC,-L],[HC,-L],[HC,-SD-AH],[SX,-SD],
         {'p':[NW,0],'kind':'corner','h_out':[0,-caida*k]},
         {'p':[0,-caida],'kind':'smooth','h_in':[NW*k,0],'h_out':[-NW*k,0]},
         {'p':[-NW,0],'kind':'corner','h_in':[0,-caida*k]},
         [-SX,-SD],[-HC,-SD-AH]]
    return [[p[0]+dx,p[1]] if isinstance(p,list) else dict(p,p=[p['p'][0]+dx,p['p'][1]]) for p in pts]
manga=[[-CW/2,-SL],[CW/2,-SL],[TW/2,0],[0,0],[-TW/2,0]]
c.pattern_draw_panel(points=cuerpo(FD),name='Frente',particle_distance=PD)          # id 1
c.pattern_draw_panel(points=cuerpo(BD,800),name='Espalda',particle_distance=PD)     # id 2
c.pattern_draw_panel(points=[[p[0]+1700,p[1]] for p in manga],name='Manga L',particle_distance=PD)  # id 3
c.pattern_draw_panel(points=[[p[0]+2400,p[1]] for p in manga],name='Manga R',particle_distance=PD)  # id 4
F,B,ML,MR=1,2,3,4
# Tramos del cuerpo: 0 bajo, 1 costado der, 2 sisa der, 3 hombro der, 4-5 cuello, 6 hombro izq, 7 sisa izq, 8 costado izq
# Tramos de manga:  0 puño, 1 costado, 2 media copa (x>0), 3 media copa (x<0), 4 costado
for a in [(F,1,B,8),(F,8,B,1),(F,3,B,6),(F,6,B,3),      # costados y hombros
          (ML,1,ML,4),(MR,1,MR,4),                      # costura bajo el brazo
          (ML,2,B,7),(ML,3,F,2),(MR,2,F,7),(MR,3,B,2)]: # mangas a sisas
    c.sew_segment(panel_a=a[0],segment_a=a[1],panel_b=a[2],segment_b=a[3])
chk=c.sew_check(); print('costuras',json.dumps(chk)[:200])
assert chk['ok'], 'hay costuras con largos distintos'
fid=c.fabric_create(preset='cotton_jersey_knit',name='Termica waffle')['fabric']['id']
c.fabric_assign(panels=[1,2,3,4],fabric=fid)
json.dump({'medidas':M,'paneles':{p['name']:p for p in c.pattern_get()['panels']}},open(OUT+'/pattern.json','w'))

# colocar los paneles alrededor del maniquí
c.place_defaults()
c.place_point_set(name='tee_front',volume='torso',around=0,along=0.30,offset=45,wrap=True,mirror=False)
c.place_point_set(name='tee_back',volume='torso',around=180,along=0.30,offset=45,wrap=True,mirror=False)
pp={p['name']:p for p in c.place_points()['points']}
c.place_point_set(name='tee_sleeve_L',volume='upper_arm_L',around=pp['sleeve_L']['around'],along=1.33,offset=45,wrap=True,mirror=False)
c.place_point_set(name='tee_sleeve_R',volume='upper_arm_R',around=pp['sleeve_R']['around'],along=1.33,offset=45,wrap=True,mirror=False)
for pn,pt in ((F,'tee_front'),(B,'tee_back'),(ML,'tee_sleeve_L'),(MR,'tee_sleeve_R')):
    c.place_panel(panel=pn,point=pt)

# separación entre tela y maniquí: con la de fábrica (3 mm) la espalda se pellizca entre los glúteos
# (va en sim_settings: el skin_offset de body_set solo cuenta para colocar los paneles, no para simular)
PIEL=float(OPT.get('piel',12))
# simular. OJO: cada llamada a sim_step se corta a los ~20 s, por eso se cuenta con frames_done
print('ajustes',json.dumps(c.sim_settings(preset='quality',skin_offset=PIEL))[:300])
t=time.time(); c.sim_reset(); done=0; marcas=[int(FR*0.5),int(FR*0.75)]
def exporta(nombre):
    return c.export_run(format='obj',path=OUT+'/'+nombre+'.obj',units='mm',uv='packed')
while done<FR:
    r=c.sim_step(frames=min(10,FR-done)); done+=r.get('frames_done',0)
    print('cuadro',done,'t=%.0fs'%(time.time()-t),'costura abierta',r.get('seam_gap'),'vertices',r.get('vertices'),json.dumps(r.get('last'))[:110]); sys.stdout.flush()
    if marcas and done>=marcas[0]: exporta('prenda_%03d'%done); marcas.pop(0)
print('export',json.dumps(exporta('prenda'))[:160])
json.dump(c.uv_get(),open(OUT+'/uv.json','w'))
c.file_save(path=OUT+'/prenda.ffbrc')
print('listo')
