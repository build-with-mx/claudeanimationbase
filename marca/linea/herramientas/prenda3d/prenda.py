"""Arma, cose y simula la manga larga térmica oversize en formfabric y exporta la malla.

Son 8 piezas: frente, espalda, dos mangas, cuello de canalé (frente y espalda) y dos puños. Con CUFF=0 son 6: no hay
puños y cada manga es una sola pieza hasta su orilla, que en la prenda real termina en dobladillo.
Primero se deja caer la prenda con los brazos abiertos y después el maniquí baja los brazos
poco a poco, con la tela siguiéndolo, hasta una pose natural.

Uso:  python3 prenda.py <separacion_malla_mm> <cuadros> <carpeta_salida> [clave=valor ...]
Ej.:  python3 prenda.py 14 150 salida            (calidad final, ~7 min)
      python3 prenda.py 20 80 prueba             (prueba rápida)
Claves: brazo (grados que bajan los brazos al final; 30), brazo0 (grados al dejar caer la tela; 8),
        codo (0 a 1: 1 = brazo recto), pasos (cuadros para bajar los brazos), reposo (cuadros finales),
        piel (mm entre tela y maniquí; 8 por defecto: con 12 el puño queda forzado sobre el antebrazo),
        descruzar (piezas cuya colocación se corrige: 2 = espalda, por defecto; 0 = ninguna),
        desenredo (normal por defecto; off), diag=0,5,20 (exporta esos cuadros de la caída para revisar),
        solo=colocar (arma y coloca sin simular: sirve para ver en segundos si la colocación queda sin cruces),
        am (dónde se coloca la manga sobre el brazo; se calcula solo), calibrar=1 (mide y corrige la colocación de manga
        y puño; se hace solo con otro maniquí u otra manga), pdf (malla de cuello y puños) y cualquier medida de M
        (sin puños: CUFF=0 y SE = contorno de la orilla de la manga, p. ej. CUFF=0 SE=260),
        gsm=320 (gramaje de la tela del cuerpo en g/m²; sin él, el jersey de algodón del simulador, 176 g/m²),
        forro=170 (gramaje del forro del frente: el frente se simula como tela doble, más pesada y más tiesa),
        cuerpo=alto:1800,pecho:1000,cintura:820,cadera:980,hombros:395,brazo:565 (mm) para probar la prenda
        en un maniquí de otra talla (hombros y brazo se miden entre articulaciones, no con cinta: el maniquí
        de fábrica mide alto 1730, pecho 936, cintura 746, cadera 944, hombros 373, brazo 520).
La simulación es sensible: un cambio pequeño puede dejar un puño doblado o la tela enredada en la axila.
Después de simular, revisa siempre con revisar_sim.py antes de seguir.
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
 SE=300,   # contorno de la manga donde se une al puño (se frunce un poco); sin puños, el contorno de su orilla
 CW=240,   # contorno del puño de canalé
 RIB=24,   # ancho del canalé del cuello (pieza aparte)
 CUFF=50)  # alto del puño (pieza aparte). 0 = sin puños: la manga mide SL de una sola pieza
for k in list(M):
    if k in OPT: M[k]=float(OPT[k])
BRAZO0=float(OPT.get('brazo0',8)); BRAZO=float(OPT.get('brazo',30))   # con brazo0=16 la tela se enreda en la axila al asentarse
CODO_L=float(OPT.get('codo',0.74)); CODO_R=float(OPT.get('codo_r',CODO_L+0.06))
PASOS=int(OPT.get('pasos',60)); REPOSO=int(OPT.get('reposo',50))
HC,L,NW,FD,BD,SX,SD,AH,SL,SE,CW,RIB,CUFF=[M[k] for k in ('HC','L','NW','FD','BD','SX','SD','AH','SL','SE','CW','RIB','CUFF')]
SIN_PUNO=CUFF<=0
TW=2*math.hypot(HC-SX,AH)          # ancho de la copa de la manga = 2 x largo de sisa
# la costura del cuello va RIB mm hacia afuera del borde, sobre la línea del hombro
ch=math.hypot(SX-NW,SD); NX=NW+RIB*(SX-NW)/ch*1.03; NY=-RIB*SD/ch*1.03
K=0.5523

c.file_new(); c.body_load_default(name='MPFB2 Male')
# Colocación: largo del torso (de la cadera a la base del cuello), del brazo y del antebrazo del maniquí, en mm,
# y a qué altura del torso queda el centro del cuerpo de la prenda. Estos valores son los del maniquí de fábrica.
ALTO=565.4; AL0=0.30; BRAZO_MM=252.0; ANTE=267.5
if 'cuerpo' in OPT:
    import numpy as np
    nombres=dict(alto='height',pecho='chest',cintura='waist',cadera='hip',hombros='shoulder_width',brazo='arm_length',tiro='inseam')
    r=c.body_resize(**{nombres[k]:float(v) for k,v in (x.split(':') for x in OPT['cuerpo'].split(','))})
    print('maniquí a medida',json.dumps(r['after']))
    c.place_defaults()
    pp0={p['name']:p for p in c.place_points()['points']}
    J={j['name']:np.array(j.get('posed_position',j.get('position'))) for j in c.body_joints()['joints']}
    ALTO=(pp0['front']['position'][1]-pp0['skirt_front']['position'][1])/(pp0['front']['along']-pp0['skirt_front']['along'])
    base=pp0['skirt_front']['position'][1]-pp0['skirt_front']['along']*ALTO          # altura donde empieza el torso
    BRAZO_MM=float(np.linalg.norm(J['lowerarm01.L']-J['upperarm01.L'])); ANTE=float(np.linalg.norm(J['wrist.L']-J['lowerarm01.L']))
    AL0=(J['neck01'][1]-10.6*ALTO/565.4-base-L/2)/ALTO                             # el hombro de la prenda, a la misma altura del cuello
    print('colocación: torso %.1f mm, brazo %.1f, antebrazo %.1f, centro del cuerpo al %.3f del torso'%(ALTO,BRAZO_MM,ANTE,AL0))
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
if not SIN_PUNO:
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
          (CF,5,CB,2),(CF,2,CB,5)                       # cuello frente con cuello espalda, sobre el hombro
          ]+([] if SIN_PUNO else [(PL,1,PL,3),(PR,1,PR,3)]):   # puños cerrados en tubo
    c.sew_segment(panel_a=a[0],segment_a=a[1],panel_b=a[2],segment_b=a[3])
for p,m in (() if SIN_PUNO else ((PL,ML),(PR,MR))):     # manga fruncida al puño
    c.sew_segment(panel_a=p,segment_a=2,panel_b=m,segment_b=0,ratio=SE/CW)
chk=c.sew_check(); print('costuras',json.dumps(chk)[:600])
fid=c.fabric_create(preset='cotton_jersey_knit',name='Termica waffle')['fabric']['id']
rid=c.fabric_create(preset='rib_knit',name='Canale')['fabric']['id']
JERSEY=c.fabric_presets(id='cotton_jersey_knit')['presets'][0]['physical']
def pesada(gsm,extra=0.0):
    # Tela más pesada: el waffle grueso pesa y dobla más que el jersey (la rigidez a la flexión crece rápido con el
    # grosor: aquí, con el cuadrado del gramaje). Un forro suma su peso y un poco de rigidez. Es una aproximación.
    k=gsm/JERSEY['density']; t=dict(density=gsm+extra, thickness=round(JERSEY['thickness']*k**0.5+extra/300,2))
    kb=k*k*(1+extra/gsm)
    for b in ('bending_warp','bending_weft','bending_bias'): t[b]=round(min(JERSEY[b]*kb,40.0),2)
    return t
if 'gsm' in OPT:
    c.fabric_update(id=fid,physical=pesada(float(OPT['gsm'])))
    print('tela del cuerpo',json.dumps(pesada(float(OPT['gsm']))))
FID_FRENTE=fid
if 'forro' in OPT:
    FID_FRENTE=c.fabric_create(preset='cotton_jersey_knit',name='Frente con forro')['fabric']['id']
    t=pesada(float(OPT.get('gsm',JERSEY['density'])),float(OPT['forro'])); c.fabric_update(id=FID_FRENTE,physical=t)
    print('frente con forro',json.dumps(t))
c.fabric_assign(panels=[F,B,ML,MR],fabric=fid); c.fabric_assign(panels=[F],fabric=FID_FRENTE); c.fabric_assign(panels=[CF,CB]+([] if SIN_PUNO else [PL,PR]),fabric=rid)
json.dump({'medidas':M,'paneles':{p['name']:p for p in c.pattern_get()['panels']}},open(OUT+'/pattern.json','w'))

# colocar los paneles alrededor del maniquí
c.place_defaults()
pp={p['name']:p for p in c.place_points()['points']}
# el centro del cuerpo (a L/2 del hombro) va al 30 % del torso en el maniquí de fábrica (AL0, definido arriba)
al=lambda y: AL0+(L/2+y)/ALTO                           # y: altura en el patrón (0 = punto alto del hombro)
# El puño debe empezar DEBAJO de la boca de la manga: si empieza más arriba, la costura lo jala
# hacia abajo y queda volteado dentro de la manga. En el maniquí de fábrica: brazo 252 mm, antebrazo 267.5 mm.
# AM: centro de la manga, en largos de brazo desde el hombro. AP: centro del puño sobre el antebrazo.
# Prototipo (maniquí de fábrica, manga de 510): AM=1.12 y AP con la fórmula de abajo. Medido ya colocado: la boca de
# la manga queda 3.5 mm antes de la muñeca y el puño empieza 5 mm después de la boca.
# Con otro maniquí u otra manga esas fórmulas ya no atinan (en un maniquí más alto y con manga más larga la boca quedaba
# 2 cm pasando la muñeca y el puño nacía 2 cm encimado sobre ella: salía doblado), así que ahí la colocación se MIDE y
# se corrige sola. Ojo: la manga solo responde a `along` por debajo de ~0.66; más allá el motor la deja en el mismo sitio.
# Sin puños no hay nada que sujete la manga en la muñeca: cuelga desde la sisa y llega hasta donde le alcance el largo.
# Se coloca entonces por arriba: la copa unos 40 mm por dentro de donde cae la costura del hombro (ahí arrancó bien en
# las dos tallas con puño), y la boca queda donde toque, sin pasar de 45 mm sobre la mano.
BOCA=ANTE-3.5                                           # a dónde debe llegar la boca de la manga, en mm desde el codo
if SIN_PUNO:
    _hombro=abs([j for j in c.body_joints()['joints'] if j['name']=='upperarm01.L'][0]['position'][0])
    BOCA=min(SX-_hombro-40-BRAZO_MM+LM,ANTE+45)
AM=float(OPT['am']) if 'am' in OPT else (1.12 if 'cuerpo' not in OPT and SL==510 and not SIN_PUNO else (BOCA-LM/2+BRAZO_MM)/BRAZO_MM)
fin_manga=AM*BRAZO_MM+LM/2-BRAZO_MM                     # mm desde el codo hasta la boca de la manga (cálculo inicial)
ESC=ANTE/267.5                                          # el antebrazo de otra talla cambia la escala del volumen del puño
AP=(fin_manga+CUFF/2+4+61*ESC)/(260.0*ESC)              # centro del puño; medido: queda a 260*along-61 mm del codo
_puntos=set()
def punto(nombre,volumen,around,along,offset=45):
    # la primera vez se crea el punto; después se EDITA con point= (repetir name= y volume= crearía otro con el mismo nombre
    # y place_panel seguiría usando el primero: la pieza no se movería)
    if nombre in _puntos: c.place_point_set(point=nombre,around=around,along=along,offset=offset,wrap=True,mirror=False)
    else: c.place_point_set(name=nombre,volume=volumen,around=around,along=along,offset=offset,wrap=True,mirror=False); _puntos.add(nombre)
    return nombre
for pn,pt in [(F,punto('tee_front','torso',0,AL0)),(B,punto('tee_back','torso',180,AL0)),
              (CF,punto('cuello_f','torso',0,al(-(FD+RIB)/2))),(CB,punto('cuello_e','torso',180,al(-(BD+RIB)/2)))]:
    c.place_panel(panel=pn,point=pt)
def coloca_mangas(am):
    for pn,pt in [(ML,punto('tee_sleeve_L','upper_arm_L',pp['sleeve_L']['around'],am)),
                  (MR,punto('tee_sleeve_R','upper_arm_R',pp['sleeve_R']['around'],am))]: c.place_panel(panel=pn,point=pt)
def coloca_punos(ap):
    for pn,pt in [(PL,punto('puno_L','lower_arm_L',pp['cuff_L']['around'],ap,16)),
                  (PR,punto('puno_R','lower_arm_R',pp['cuff_R']['around'],ap,16))]: c.place_panel(panel=pn,point=pt)
def mide_brazo():
    """Ya colocadas: a cuántos mm del codo, a lo largo del antebrazo, quedan la boca de la manga izquierda
    y la orilla cosida del puño izquierdo. Las posiciones se leen del proyecto guardado (place3d.pose)."""
    import zipfile, numpy as np
    tmp=OUT+'/_medir.ffbrc'; c.file_save(path=tmp)
    with zipfile.ZipFile(tmp) as z: g=json.loads(z.read('garment.json'))
    os.remove(tmp)
    J={j['name']:np.array(j.get('posed_position',j.get('position'))) for j in c.body_joints()['joints']}
    codo=J['lowerarm01.L']; eje=J['wrist.L']-codo; eje=eje/np.linalg.norm(eje); r={}
    for p in g['panels']:
        if p['id'] not in ((ML,) if SIN_PUNO else (ML,PL)): continue
        P3=np.array(p['place3d']['pose'],float); y=np.array(c.mesh_get(panel=p['id'],include_3d=False)['positions'],float).reshape(-1,2)[:,1]
        r[p['id']]=float(((P3[(y<y.min()+1.5) if p['id']==ML else (y>y.max()-1.5)]-codo)@eje).mean())
    return r[ML],r.get(PL)
def busca(f,x0,objetivo,paso=-0.15):
    """x con el que f(x) = objetivo, por secante. Pasado el extremo del volumen del brazo la pieza ya no se mueve
    (f deja de cambiar): desde x0 se retrocede hasta que responda. Si el objetivo queda más allá de ese extremo,
    devuelve lo más cerca que se puede llegar."""
    xa,fa=x0,f(x0)
    for _ in range(6):
        xb=xa+paso; fb=f(xb)
        if abs(fb-fa)>0.5: break
        xa,fa=xb,fb
    else: return xa,fa
    for _ in range(5):
        x=xb+(objetivo-fb)*(xb-xa)/(fb-fa); fx=f(x)
        if abs(fx-objetivo)<0.5 or abs(fx-fb)<1e-6: break
        xa,fa,xb,fb=xb,fb,x,fx
    return x,fx
coloca_mangas(AM)
if SIN_PUNO:
    if 'am' not in OPT: AM,_=busca(lambda a:(coloca_mangas(a),mide_brazo()[0])[1],AM,BOCA)
    coloca_mangas(AM); boca=mide_brazo()[0]
    print('colocación medida: boca de la manga a %.1f mm del codo (muñeca a %.1f; se buscaba %.1f); am=%.4f'%(boca,ANTE,BOCA,AM))
elif 'cuerpo' in OPT or SL!=510 or CUFF!=50 or 'calibrar' in OPT:
    coloca_punos(AP)
    if 'am' not in OPT: AM,_=busca(lambda a:(coloca_mangas(a),mide_brazo()[0])[1],AM,BOCA)
    coloca_mangas(AM); boca=mide_brazo()[0]
    AP,_=busca(lambda a:(coloca_punos(a),mide_brazo()[1])[1],AP,boca+5)
    coloca_punos(AP); boca,puno0=mide_brazo()
    print('colocación medida: boca de la manga a %.1f mm del codo (muñeca a %.1f), el puño empieza en %.1f; am=%.4f ap=%.4f'%(boca,ANTE,puno0,AM,AP))
    if puno0<boca: print('AVISO: el puño nace encimado sobre la manga (%.0f mm): casi seguro saldrá doblado.'%(boca-puno0))
else: coloca_punos(AP)

def descruzar(paneles,radio=80.0,radio_borde=60.0):
    """Quita los cruces con los que nace la tela al colocarla.

    place_panel separa cada pieza del cuerpo siguiendo su silueta; donde el cuerpo tiene una hendidura
    (entre los glúteos, en la axila, en la ingle) esa separación deja la tela doblada en Z sobre sí misma
    desde el cuadro 0, y ese pliegue ya no se quita al simular (ni con untangle ni con más separación).
    Aquí se buscan los triángulos que quedaron volteados respecto a sus vecinos y esa zona (más `radio`
    mm alrededor, medidos en el patrón) se vuelve a tender lisa entre sus bordes: cada punto conserva su
    altura y se mueve solo a lo ancho. La orilla de la pieza solo se mueve a menos de `radio_borde` mm
    de un cruce. Las posiciones se guardan en el proyecto (place3d.pose) y se vuelve a abrir, porque
    no hay comando para escribirlas."""
    import zipfile, numpy as np
    tmp=OUT+'/_colocado.ffbrc'; c.file_save(path=tmp)
    with zipfile.ZipFile(tmp) as z: datos={n:z.read(n) for n in z.namelist()}
    g=json.loads(datos['garment.json']); hechos={}
    for p in g['panels']:
        pose=(p.get('place3d') or {}).get('pose')
        if p['id'] not in paneles or not pose: continue
        m=c.mesh_get(panel=p['id'],include_3d=False)
        P2=np.array(m['positions'],float).reshape(-1,2); T=np.array(m['triangles']).reshape(-1,3); P3=np.array(pose,float)
        if len(P3)!=len(P2): continue
        x,y,z_,w=p['place3d']['rotation']                 # hacia dónde apunta el "arriba" de la pieza ya colocada
        arriba=np.array([2*(x*y-w*z_),1-2*(x*x+z_*z_),2*(y*z_+w*x)])
        orilla=np.zeros(len(P2),bool); orilla[np.array(m['boundary'],int).ravel()]=True
        c2=P2[T].mean(1)
        def volteados(P):
            n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); ref=np.empty_like(n)
            for i in range(len(T)): ref[i]=n[((c2-c2[i])**2).sum(1)<120**2].sum(0)   # normal media de la tela a 120 mm
            return (n*ref).sum(1)<0
        vec=[set() for _ in P2]
        for a,b,d in T: vec[a]|={b,d}; vec[b]|={a,d}; vec[d]|={a,b}
        def en_grupo(mal):
            """deja solo los volteados que se tocan con otro: uno suelto es una astilla en una esquina del
            contorno y tender su zona (cae sobre el hombro) crea un doblez que no había"""
            cuenta=np.zeros(len(P2),int); np.add.at(cuenta,T[mal].ravel(),1)
            return mal&((cuenta[T]>1).any(1))
        mal=en_grupo(volteados(P3)); n0=int(mal.sum()); r=radio; pasadas=[n0]
        for _ in range(8):
            if not mal.any(): break
            antes=P3.copy(); d2=np.full(len(P2),1e18)
            for q in c2[mal]: d2=np.minimum(d2,((P2-q)**2).sum(1))
            zona=np.where(orilla,d2<radio_borde**2,d2<r**2)
            idx=np.where(zona)[0]; pos={v:k for k,v in enumerate(idx)}
            A=np.zeros((len(idx),len(idx))); R=np.zeros((len(idx),3))
            for k,v in enumerate(idx):                    # cada punto de la zona = promedio de sus vecinos (membrana lisa)
                A[k,k]=len(vec[v])
                for w_ in vec[v]:
                    if w_ in pos: A[k,pos[w_]]-=1
                    else: R[k]+=P3[w_]
            nuevo=np.linalg.solve(A,R)
            alto=(P3[idx]@arriba)[:,None]*arriba            # la altura no cambia: solo se tiende a lo ancho
            P3[idx]=nuevo-(nuevo@arriba)[:,None]*arriba+alto
            m2=en_grupo(volteados(P3))
            if m2.sum()>=mal.sum():                          # no mejoró: se deshace y se prueba tendiendo una zona más amplia
                P3=antes; r*=1.4
                if r>radio*3: break
                continue
            mal=m2; pasadas.append(int(mal.sum()))
        if n0:
            hechos[p['name']]=pasadas; p['place3d']['pose']=[[round(float(v),3) for v in q] for q in P3]
    if hechos:
        datos['garment.json']=json.dumps(g).encode()
        with zipfile.ZipFile(tmp,'w',zipfile.ZIP_DEFLATED) as z:
            for n,b in datos.items(): z.writestr(n,b)
        c.file_open(path=tmp)
    os.remove(tmp)
    print('colocación: triángulos cruzados en cada pasada de tendido (debe acabar en 0)',json.dumps(hechos))
    if any(v[-1] for v in hechos.values()):
        print('AVISO: quedaron cruces en la colocación; la simulación casi seguro saldrá enredada. Prueba otra separación de malla (±1 mm).')
# Solo la espalda: su cruce grande (una franja de 2 cm al centro, del bajo a 25 cm de alto) cuelga libre y no se
# deshace solo. De paso se tienden sus dos cruces chicos junto a las sisas (2 triángulos cada uno). Los del frente
# y las mangas sí se deshacen al simular (comprobado); tenderlos también no se ha probado con los valores actuales.
DESC=OPT.get('descruzar',str(B))                      # piezas a tender: 2 = espalda; 0 = ninguna; 1,2,3,4 = frente, espalda y mangas
if DESC!='0': descruzar([int(x) for x in DESC.split(',')])
if OPT.get('solo')=='colocar': print('listo (solo colocación)'); sys.exit(0)

# separación entre tela y maniquí (va en sim_settings: el skin_offset de body_set solo cuenta para colocar
# los paneles, no para simular). La de fábrica es 3 mm; aquí 8, que es con la que se ajustaron los puños.
PIEL=float(OPT.get('piel',8))
# simular. OJO: cada llamada a sim_step se corta a los ~20 s, por eso se cuenta con frames_done
DESENREDO=OPT.get('desenredo','normal')               # el motor corrige cada cuadro los cruces NUEVOS de la tela consigo misma ('off' lo apaga)
print('ajustes',json.dumps(c.sim_settings(preset='quality',skin_offset=PIEL,untangle=DESENREDO))[:300])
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
    TIEMPOS.append((r.get('last') or {}).get('ms',0))
TIEMPOS=[]                                            # ms por cuadro en cada aviso: si al final se disparan, la tela se enredó
DIAG=sorted(int(x) for x in OPT.get('diag','').split(',') if x)      # diag=0,5,20: exporta esos cuadros de la caída (diag_005.obj…)
if 0 in DIAG: exporta('diag_000')
while done<FR:
    sig=min([d for d in DIAG if d>done]+[done+10,FR]); antes=done; avanza(sig-done,'caída')
    if done in DIAG: exporta('diag_%03d'%done)
    if done==antes: break
exporta('prenda_brazos_abiertos')
# bajar los brazos poco a poco: la tela sigue al maniquí
suave=lambda x: x*x*(3-2*x)
for i in range(PASOS):
    s=suave((i+1)/PASOS)
    pose(BRAZO0+(BRAZO-BRAZO0)*s, 1+(CODO_L-1)*s, 1+(CODO_R-1)*s)
    avanza(1,'pose' if i%10==9 else '') if i%10==9 else c.sim_step(frames=1)
    if i%10!=9: done+=1
for _ in range(max(1,REPOSO//10)): avanza(10,'reposo')
print('export',json.dumps(exporta('prenda'))[:160])
json.dump(c.uv_get(),open(OUT+'/uv.json','w'))
c.file_save(path=OUT+'/prenda.ffbrc')
if len(TIEMPOS)>6 and TIEMPOS[-1]>4*sorted(TIEMPOS)[len(TIEMPOS)//2]:
    print('AVISO: los últimos cuadros tardaron %.0f veces lo normal: casi seguro la tela se enredó (suele ser en la axila). '
          'Revisa con revisar_sim.py y, si salió mal, prueba otro brazo0 (6 a 10).'%(TIEMPOS[-1]/sorted(TIEMPOS)[len(TIEMPOS)//2]))
print('listo')
