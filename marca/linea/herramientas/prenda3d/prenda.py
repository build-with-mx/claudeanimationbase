"""Arma, cose y simula la manga larga térmica oversize en formfabric y exporta la malla.

Son 8 piezas: frente, espalda, dos mangas, cuello de canalé (frente y espalda) y dos puños.
Primero se deja caer la prenda con los brazos abiertos y después el maniquí baja los brazos
poco a poco, con la tela siguiéndolo, hasta una pose natural.

Uso:  python3 prenda.py <separacion_malla_mm> <cuadros> <carpeta_salida> [clave=valor ...]
Ej.:  python3 prenda.py 14 150 salida            (calidad final, ~5 min)
      python3 prenda.py 20 80 prueba             (prueba rápida)
Claves: brazo (grados que bajan los brazos al final), brazo0 (grados al dejar caer la tela),
        codo (0 a 1: 1 = brazo recto), pasos (cuadros para bajar los brazos), reposo (cuadros finales),
        piel (mm entre tela y maniquí al final; 8 por defecto: con 12 el puño queda forzado sobre el antebrazo),
        piel0 (mm mientras cae la tela; por defecto igual a piel), am, pdf y cualquier medida de M.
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
 NW=80,    # medio ancho de la abertura del cuello (borde interior del canalé)
 FD=75,    # caída del cuello al frente
 BD=18,    # caída del cuello en espalda
 SX=278,   # medio ancho de hombros (hombro caído)
 SD=50,    # caída del hombro
 AH=270,   # altura de sisa
 SL=510,   # largo de manga (incluye el puño)
 SE=300,   # contorno de la manga donde se une al puño (se frunce un poco)
 CW=240,   # contorno del puño de canalé
 RIB=24,   # ancho del canalé del cuello (pieza aparte)
 CUFF=50)  # alto del puño (pieza aparte)
for k in list(M):
    if k in OPT: M[k]=float(OPT[k])
BRAZO0=float(OPT.get('brazo0',16)); BRAZO=float(OPT.get('brazo',30))
CODO_L=float(OPT.get('codo',0.74)); CODO_R=float(OPT.get('codo_r',CODO_L+0.06))
PASOS=int(OPT.get('pasos',60)); REPOSO=int(OPT.get('reposo',50))
HC,L,NW,FD,BD,SX,SD,AH,SL,SE,CW,RIB,CUFF=[M[k] for k in ('HC','L','NW','FD','BD','SX','SD','AH','SL','SE','CW','RIB','CUFF')]
TW=2*math.hypot(HC-SX,AH)          # ancho de la copa de la manga = 2 x largo de sisa
# la costura del cuello va RIB mm hacia afuera del borde, sobre la línea del hombro
ch=math.hypot(SX-NW,SD); NX=NW+RIB*(SX-NW)/ch*1.03; NY=-RIB*SD/ch*1.03
K=0.5523

c.file_new(); c.body_load_default(name='MPFB2 Male')
def pose(brazo,codo_l=1.0,codo_r=1.0):
    """brazo: grados que bajan los brazos desde la pose en A. codo: 1 = antebrazo recto, menos = codo doblado."""
    c.body_pose(joints={
        'lowerarm01.L':{'axis':[0.7362,0.6767,-0.0038],'angle':46.62*codo_l},
        'lowerarm01.R':{'axis':[0.7362,-0.6767,0.0038],'angle':46.62*codo_r},
        'upperarm01.L':{'axis':[0,0,1],'angle':-brazo},'upperarm01.R':{'axis':[0,0,1],'angle':brazo}}, replace=True)
pose(BRAZO0)

def curva_cuello(nx,ny,caida,dx=0,sentido=1):
    """Media luna del cuello de un hombro al otro. sentido=1: del hombro derecho (x>0) al izquierdo."""
    s=sentido; h=(caida+ny)*K
    return [{'p':[s*nx+dx,ny],'kind':'corner','h_out':[0,-h]},
            {'p':[dx,-caida],'kind':'smooth','h_in':[s*nx*K,0],'h_out':[-s*nx*K,0]},
            {'p':[-s*nx+dx,ny],'kind':'corner','h_in':[0,-h]}]
def cuerpo(caida,dx=0):
    return [[-HC+dx,-L],[HC+dx,-L],[HC+dx,-SD-AH],[SX+dx,-SD]]+curva_cuello(NX,NY,caida+RIB,dx)+[[-SX+dx,-SD],[-HC+dx,-SD-AH]]
def cuello(caida,dx=0):
    # borde libre (interior) de derecha a izquierda y costura (exterior) de izquierda a derecha
    return curva_cuello(NW,0,caida,dx)+curva_cuello(NX,NY,caida+RIB,dx,-1)
LM=SL-CUFF
manga=[[-SE/2,-LM],[SE/2,-LM],[TW/2,0],[0,0],[-TW/2,0]]
puno=[[-CW/2,-CUFF],[CW/2,-CUFF],[CW/2,0],[-CW/2,0]]
PDF=float(OPT.get("pdf",PD))   # malla de cuello y puños (más fina que 14 mm vuelve lenta e inestable la simulación)
c.pattern_draw_panel(points=cuerpo(FD),name='Frente',particle_distance=PD)          # id 1
c.pattern_draw_panel(points=cuerpo(BD,800),name='Espalda',particle_distance=PD)     # id 2
c.pattern_draw_panel(points=[[p[0]+1700,p[1]] for p in manga],name='Manga L',particle_distance=PD)  # id 3
c.pattern_draw_panel(points=[[p[0]+2400,p[1]] for p in manga],name='Manga R',particle_distance=PD)  # id 4
c.pattern_draw_panel(points=cuello(FD,0),name='Cuello frente',particle_distance=PDF)     # id 5
c.pattern_draw_panel(points=cuello(BD,800),name='Cuello espalda',particle_distance=PDF)  # id 6
c.pattern_draw_panel(points=[[p[0]+1700,p[1]-LM-40] for p in puno],name='Puno L',particle_distance=PDF)  # id 7
c.pattern_draw_panel(points=[[p[0]+2400,p[1]-LM-40] for p in puno],name='Puno R',particle_distance=PDF)  # id 8
F,B,ML,MR,CF,CB,PL,PR=1,2,3,4,5,6,7,8
# Tramos del cuerpo: 0 bajo, 1 costado der, 2 sisa der, 3 hombro der, 4-5 cuello, 6 hombro izq, 7 sisa izq, 8 costado izq
# Tramos de manga:  0 boca, 1 costado, 2 media copa (x>0), 3 media copa (x<0), 4 costado
# Tramos del cuello: 0-1 borde libre, 2 extremo izq, 3-4 costura con el cuerpo, 5 extremo der
# Tramos del puño:  0 borde libre, 1 lado, 2 costura con la manga, 3 lado
for a in [(F,1,B,8),(F,8,B,1),(F,3,B,6),(F,6,B,3),      # costados y hombros
          (ML,1,ML,4),(MR,1,MR,4),                      # costura bajo el brazo
          (ML,2,B,7),(ML,3,F,2),(MR,2,F,7),(MR,3,B,2),  # mangas a sisas
          (F,4,CF,4),(F,5,CF,3),(B,4,CB,4),(B,5,CB,3),  # cuello al cuerpo
          (CF,5,CB,2),(CF,2,CB,5),                      # cuello frente con cuello espalda, sobre el hombro
          (PL,1,PL,3),(PR,1,PR,3)]:                     # puños cerrados en tubo
    c.sew_segment(panel_a=a[0],segment_a=a[1],panel_b=a[2],segment_b=a[3])
for p,m in ((PL,ML),(PR,MR)):                           # manga fruncida al puño
    c.sew_segment(panel_a=p,segment_a=2,panel_b=m,segment_b=0,ratio=SE/CW)
chk=c.sew_check(); print('costuras',json.dumps(chk)[:600])
fid=c.fabric_create(preset='cotton_jersey_knit',name='Termica waffle')['fabric']['id']
rid=c.fabric_create(preset='rib_knit',name='Canale')['fabric']['id']
c.fabric_assign(panels=[F,B,ML,MR],fabric=fid); c.fabric_assign(panels=[CF,CB,PL,PR],fabric=rid)
json.dump({'medidas':M,'paneles':{p['name']:p for p in c.pattern_get()['panels']}},open(OUT+'/pattern.json','w'))

# colocar los paneles alrededor del maniquí
c.place_defaults()
pp={p['name']:p for p in c.place_points()['points']}
ALTO=565.4; AL0=0.30                                    # el centro del cuerpo (a L/2 del hombro) va al 30 % del torso
al=lambda y: AL0+(L/2+y)/ALTO                           # y: altura en el patrón (0 = punto alto del hombro)
# El puño debe empezar DEBAJO de la boca de la manga: si empieza más arriba, la costura lo jala
# hacia abajo y queda volteado dentro de la manga. Brazo 252 mm, antebrazo 267.5 mm.
AM=float(OPT.get('am',1.12))                            # centro de la manga, en largos de brazo desde el hombro
fin_manga=AM*252.0+LM/2-252.0                           # mm desde el codo hasta la boca de la manga
AP=(fin_manga+CUFF/2+4+61)/260.0                        # centro del puño; medido: queda a 260*along-61 mm del codo
def punto(nombre,volumen,around,along,offset=45):
    c.place_point_set(name=nombre,volume=volumen,around=around,along=along,offset=offset,wrap=True,mirror=False); return nombre
lugares=[(F,punto('tee_front','torso',0,AL0)),(B,punto('tee_back','torso',180,AL0)),
         (ML,punto('tee_sleeve_L','upper_arm_L',pp['sleeve_L']['around'],AM)),
         (MR,punto('tee_sleeve_R','upper_arm_R',pp['sleeve_R']['around'],AM)),
         (CF,punto('cuello_f','torso',0,al(-(FD+RIB)/2))),(CB,punto('cuello_e','torso',180,al(-(BD+RIB)/2))),
         (PL,punto('puno_L','lower_arm_L',pp['cuff_L']['around'],AP,16)),
         (PR,punto('puno_R','lower_arm_R',pp['cuff_R']['around'],AP,16))]
for pn,pt in lugares: c.place_panel(panel=pn,point=pt)

# separación entre tela y maniquí: con la de fábrica (3 mm) la espalda se pellizca entre los glúteos
# (va en sim_settings: el skin_offset de body_set solo cuenta para colocar los paneles, no para simular)
PIEL=float(OPT.get('piel',8)); PIEL0=float(OPT.get('piel0',PIEL))      # piel0: separación mientras cae la tela
# simular. OJO: cada llamada a sim_step se corta a los ~20 s, por eso se cuenta con frames_done
print('ajustes',json.dumps(c.sim_settings(preset='quality',skin_offset=PIEL0))[:300])
t=time.time(); c.sim_reset(); done=0
def exporta(nombre):
    return c.export_run(format='obj',path=OUT+'/'+nombre+'.obj',units='mm',uv='packed')
def avanza(n,nota=''):
    global done
    hechos=0
    while hechos<n:
        r=c.sim_step(frames=min(10,n-hechos)); k=r.get('frames_done',0); hechos+=k; done+=k
        if k==0: break
    print(nota,'cuadro',done,'t=%.0fs'%(time.time()-t),'costura abierta',r.get('seam_gap'),'vertices',r.get('vertices'),json.dumps(r.get('last'))[:110]); sys.stdout.flush()
for _ in range(max(1,FR//10)): avanza(10,'caída')
exporta('prenda_brazos_abiertos')
# bajar los brazos poco a poco: la tela sigue al maniquí
suave=lambda x: x*x*(3-2*x)
for i in range(PASOS):
    s=suave((i+1)/PASOS)
    pose(BRAZO0+(BRAZO-BRAZO0)*s, 1+(CODO_L-1)*s, 1+(CODO_R-1)*s)
    if PIEL0!=PIEL: c.sim_settings(skin_offset=PIEL0+(PIEL-PIEL0)*s)      # los ajustes cambiados a media simulación sí se aplican
    avanza(1,'pose' if i%10==9 else '') if i%10==9 else c.sim_step(frames=1)
    if i%10!=9: done+=1
for _ in range(max(1,REPOSO//10)): avanza(10,'reposo')
print('export',json.dumps(exporta('prenda'))[:160])
json.dump(c.uv_get(),open(OUT+'/uv.json','w'))
c.file_save(path=OUT+'/prenda.ffbrc')
print('listo')
