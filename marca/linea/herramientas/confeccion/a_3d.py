"""Del cuadro de medidas de la prenda (medidas.json) a las claves que pide el simulador 3D (prenda3d/prenda.py).

Uso:  python3 a_3d.py <medidas.json>
Imprime una línea como  HC=310 L=806 NW=78.5 FD=77 BD=7 SX=290 SD=52.7 AH=280 SL=550 CUFF=0 SE=260  para pegarla en:
      python3 ../prenda3d/prenda.py 16 150 SIM <esa línea> pdf=22 cuerpo=alto:…,pecho:…

Por qué no son los mismos números:
 · el simulador mide el cuello por su orilla libre y el patrón por su costura (el canalé va entre las dos);
 · por eso mismo el simulador cuenta el largo desde 6 mm más arriba que el patrón;
 · la caída del hombro se calcula con la misma inclinación que usa el patrón.
Con puños, el contorno del puño (CW 240) y el de la boca de la manga (SE 300) no se tocan: son los valores con
los que el puño se asienta bien en la simulación, aunque el patrón real lleve otros.
Sin puños (el archivo no trae `alto_puno`, o vale 0) la línea termina en  CUFF=0 SE=260 : la manga es de una pieza
hasta su orilla, que cuelga libre, y ahí sí va el contorno real de la boca (`boca_manga`).
"""
import json, math, sys

m = json.load(open(sys.argv[1], encoding='utf-8'))['medidas_mm']
nx = m['cuello_ancho'] / 2; sx = m['hombros'] / 2; rib = m.get('canale_cuello', 24)
sube = rib / 4                      # lo que la costura del cuello queda por debajo de su orilla libre, sobre el hombro (6 mm con canalé de 24)
r = dict(HC=m['pecho'] / 2, L=m['largo'] + sube, NW=nx - rib, FD=m['cuello_caida_frente'] - rib + sube, BD=m['cuello_caida_espalda'] - rib + sube,
         SX=sx, SD=sube + (sx - nx) * math.tan(math.radians(m.get('inclinacion_hombro', 14))), AH=m['sisa'], SL=m['manga'])
if rib != 24: r['RIB'] = rib
if m.get('alto_puno', 0) <= 0: r['CUFF'] = 0; r['SE'] = m['boca_manga']
elif m['alto_puno'] != 50: r['CUFF'] = m['alto_puno']
print(' '.join('%s=%g' % (k, round(v, 1)) for k, v in r.items()))
