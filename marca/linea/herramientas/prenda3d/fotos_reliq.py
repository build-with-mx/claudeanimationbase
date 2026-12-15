"""Puntos medidos a mano (en pixeles) sobre las dos fotos aprobadas de la térmica Reliq.
Con otras fotos hay que volver a medirlos: centro de la prenda, escala, contorno visible, mangas y bajo.

'bajo' es la línea del dobladillo de la cara que se ve (su costura de arriba), de costado a costado. Las fotos son
de la prenda tendida: debajo de esa línea está el dobladillo y, más abajo, asoma la otra cara de la prenda (en la
foto del frente, la espalda). Nada de eso es estampado de esta cara: el dibujo se corta poco antes de la línea.

La escala 's' (pixeles de foto por mm de prenda) se midió con 60 cm de pecho; en otra talla el dibujo crece o
encoge junto con la prenda, para que ocupe lo mismo que en el prototipo aprobado.

'cx' es el eje del dibujo, NO el centro del cuello: en estas fotos (hechas con IA) el cuello queda corrido respecto al
dibujo, y si se toma el cuello como centro todo el estampado sale movido hacia un lado. Se mide buscando la columna
respecto a la cual el dibujo central es simétrico (en el frente, el farol del relicario; en la espalda, el vitral).
En el frente, además, el dibujo viene girado 1.5 grados en sentido horario: 'giro' = (grados, fila donde se midió cx)
lo endereza. 'rotulo' es la caja de la foto donde está el rótulo rojo del pecho: se borra de la foto y se vuelve a
poner limpio y centrado (estampado.py y rotulo.py), con la 'tecnica' que se pida: 'bordado' (hilo; lo que lleva esta
prenda) o 'puff' (tinta en relieve). El bordado tiene 'estilo': 'realce' (abultado, con relleno debajo; lo que lleva
esta prenda) o 'plano'; 'hilo' = color del hilo (R, G, B), si no es el vino de siempre. 'ancho_nuca' y
'bajo_cuello_nuca' son el ancho del mismo rótulo en chico para la nuca y cuánto baja desde la costura del cuello, en mm
para 60 cm de pecho."""
def fotos(M):
    FD,BD,RIB=M['FD'],M['BD'],M['RIB']
    k=300.0/M['HC']
    FOTOS=dict(
     frente=dict(cx=828, giro=(1.5,1050), ancla=(330,-(FD+RIB)), s=2.166*k, s0=2.166, lift=(1,4,6),
       rotulo=dict(caja=(470,430,1150,815), tecnica='bordado', estilo='realce', ancho_nuca=56.0, bajo_cuello_nuca=12.0),
       bajo=[(165,1800),(200,1790),(300,1776),(500,1758),(700,1745),(800,1740),(900,1740),(1000,1742),(1100,1748),(1200,1758),(1300,1770),(1400,1785),(1490,1797)],
       cuello=(797,135,200,195),      # elipse del cuello de la foto: centro x,y y radios
       visible=[(597,135),(500,190),(400,225),(392,232),(388,388),(400,700),(410,1000),(425,1300),(440,1400),(440,1520),(205,1522),(192,1535),(190,1700),(196,1858),(800,1845),(1478,1850),(1492,1700),(1494,1600),(1480,1578),(1200,1540),(1196,1400),(1190,1200),(1185,1000),(1195,800),(1215,600),(1246,395),(1248,222),(1130,170),(1040,150),(1002,135)],
       tapado=[([(385,388),(400,700),(410,1000),(425,1300),(440,1400),(440,1520)],388,1522,+1),
               ([(1246,395),(1215,600),(1195,800),(1185,1000),(1190,1200),(1196,1400),(1200,1540)],395,1545,-1)],
       quitar=[[(240,380),(388,390)],[(1243,397),(1375,385)]],
       manga_izq=dict(ext=[(245,378),(160,560),(60,740),(5,900),(8,1100),(90,1300),(190,1400)], int=[(385,388),(400,700),(410,1000),(425,1300),(440,1400)], y0=380, y1=1400),
       manga_der=dict(ext=[(1371,383),(1445,600),(1505,800),(1536,950),(1536,1150),(1520,1300),(1480,1440)], int=[(1246,395),(1215,600),(1195,800),(1185,1000),(1190,1200),(1196,1400),(1198,1440)], y0=385, y1=1440)),
     espalda=dict(cx=801, ancla=(232,-(BD+RIB)), s=2.12*k, lift=(21,20,22),
       bajo=[(235,1757),(300,1745),(400,1735),(500,1727),(600,1722),(700,1722),(800,1722),(900,1722),(1000,1724),(1100,1730),(1200,1740),(1300,1750),(1400,1758),(1465,1762)],
       cuello=(805,148,210,90),
       visible=[(600,170),(500,215),(400,290),(392,298),(388,505),(300,650),(252,800),(242,1000),(240,1300),(240,1440),(258,1650),(275,1802),(800,1800),(1496,1805),(1500,1600),(1496,1500),(1476,1450),(1416,1300),(1400,1200),(1368,1000),(1362,740),(1330,620),(1281,480),(1276,326),(1186,250),(1096,200),(1006,165)],
       tapado=[([(1281,480),(1330,620),(1362,740),(1368,1000),(1400,1200),(1416,1300),(1476,1450)],480,1450,-1)],
       quitar=[[(268,398),(300,412),(388,502)],[(1278,482),(1338,400)]],
       texto_malo=(740,250,865,308),  # "Reliq" mal escrito por la IA: se tapa y se vuelve a escribir
       manga_izq=dict(ext=[(272,398),(200,500),(100,720),(30,900),(0,960),(0,1385)], int=[(385,500),(300,650),(252,800),(242,1000),(238,1300),(212,1385)], y0=400, y1=1385)))
    return FOTOS
