# Guía para esculpir jefes en pixel art

Juego de Roblox «Cazadores de Reliquias» (ruinas antiguas, jefes legendarios). El usuario ENAMORADO de este estilo: mira primero, con Read, sus cuatro imágenes de referencia y el jefe ya hecho con este taller:

- Referencias del usuario: `ref/frente.png`, `ref/vistas.png`, `ref/ataque.png`, `ref/arena.png`
- Lo ya logrado (ese es el nivel mínimo): `sal/frente.png`, `sal/guardian-ataque.jpg`, `sal/guardian-templo.jpg`
- Su código, que es el mejor ejemplo: `guardian.py` (escultura) y `fotos_guardian.py` (fotos). Piezas de escenario: `templo.py`.

Todo se pinta desde cero con el taller. No se copian imágenes ni se usa nada con dueño (nada de personajes de otros juegos, series o películas).

## Estilo (esto manda)
1. **Silueta enorme, simple y única**: se reconoce en negro y a 100 studs. Bloques grandes y pesados; las curvas se hacen con escalones gordos (3–6 cubitos), nunca con ruido fino. Nada de monitos de palitos ni de cajas lisas.
2. **Capas**: masa grande → placas y paneles hundidos → filos claros y uniones → símbolos que brillan → desgaste (grietas, musgo, óxido, arena, coral…). Ninguna cara grande queda lisa o vacía, pero deja descansos: el detalle se junta en focos.
3. **Pocos colores**: 3 o 4 familias de material + 1 color de luz propio del jefe. Contraste fuerte entre materiales (claro/oscuro, mate/metal).
4. **Un corazón que brilla** (ojo, núcleo, pecho, garganta): es el punto débil y lo que más llama la vista.
5. **Símbolos con dibujo** (espirales, rombos, cuadros, escarabajos, alas, engranes…), gruesos: de 3 cubitos de línea. Nada de letras.
6. **Metal con esquinas escalonadas** (`esquinero`), bandas con remaches, remates.
7. **Partes que flotan**: manos, piedras, anillos, espadas. Dan vida barato.
8. **Dos fases muy distintas**: a media vida el jefe cambia a la vista (se parte, se abre, se quema, pierde o gana partes, aparece otro color de luz).
9. **Antiguo**: es una ruina viva. Se nota el tiempo.

## Cómo trabajar
Carpeta: `modelos/` (entra ahí con `cd`). Python: `python tu_archivo.py`. Escribe SÓLO tus archivos: `<jefe>.py`, `fotos_<jefe>.py`, `notas/<Tipo>.md` y lo que salga en `sal/` con el nombre de tu Tipo. No edites `taller.py`, `fotos.py`, `visor.mjs`, `guardian.py` ni nada del repositorio (si hallas un error del taller, resuélvelo por fuera en tu archivo y cuéntalo en tus notas). Nada de git ni internet.

Ciclo: idea y proporciones → bloques grandes → `vistas()` → míralo con Read → corrige silueta → detalle → fotos → míralo → corrige… **Mínimo cuatro vueltas de mirar y mejorar**, y compara cada vez con las referencias siendo muy exigente: ¿se ve igual de rico y de limpio que el Guardián?, ¿la silueta impone?, ¿la cara tiene carácter?, ¿se lee de lejos?, ¿hay zonas vacías o ruidosas?, ¿se ve bien de lado y por detrás?

### El taller (`from taller import *`)
Ejes: +X derecha del jefe, +Y arriba, **el frente mira a −Z**, piso en y = 0. Medidas en cubitos; **8 cubitos = 1 stud** (un jugador mide 5 studs = 40 cubitos). En `Caras`, `u` va a la derecha de quien mira y `v` hacia abajo.

- `L = Lienzo(nx, ny, nz, origen=(x,y,z), semilla)`: rejilla; `origen` = dónde queda su esquina en el modelo. Deja margen (6–8) para lo que sobresale.
- `C = L.caja(x0,y0,z0,x1,y1,z1, material, tono)` → `Caras`. `L.bola(cx,cy,cz,rx,ry,rz,mat,paso=4)`, `L.cilindro(eje,a,b,desde,hasta,r,r2,mat,paso=4)`, `L.forma(mascara_booleana, mat)` con `x,y,z = L.rejilla(paso)` para cualquier fórmula (`mat=None` quita). Sirven igual que una caja: devuelven `Caras`.
- `L.bisel(b,n)` (canto biselado), `L.despostillar(b,cuantos,tam)` (mordidas en los filos), `L.esquinero(b,(sx,sy,sz),largo,grosor,peldano,mat)` (placa de esquina escalonada; sx,sy,sz = ±1 dicen cuál esquina).
- Sobre una cara (`"frente","atras","der","izq","arriba","abajo"`): `C.tam(lado)` → (ancho, alto); `C.hoja(lado)` → máscara vacía [v][u]; `C.hundir(lado,M,prof)`, `C.alzar(lado,M,alto,mat)`, `C.grabar(lado,M,"turquesa")` (símbolo hundido con luz), `C.junta(lado,[(u,v),(u,v)…])` (unión de bloques), `C.grieta(lado,u,v,du,dv,largo,semilla)`, `C.musgo(lado,u0,u1,v0,largo)` (cuelga), `C.tapete(lado,u0,v0,u1,v1)` (manchas), `C.tono(lado,M,±n)` (aclara/oscurece), `C.brasa(lado,M,G,("brasa","brasaClara"))` (grietas de luz en otro lienzo G, para encenderlas en la fase 2).
- Dibujos: `rect(M,u,v,w,h)`, `marco(M,u,v,w,h,g)`, `trazo(M,puntos,g)`, `espiral(M,u,v,n,g)`, `cuadros(M,u,v,n,g)`, `rombo(M,cu,cv,r,g)`, `pegar(M,P,u,v)`. Para figuras complicadas haz el dibujo con texto (`#` y `.`) y conviértelo a máscara.
- Materiales listos: `piedra, piedraOscura, oro, musgo, brasaRoca` y luces `turquesa, blanco, amarillo, naranja, brasa, brasaClara`. Los tuyos: `material("lapis", Material([tonos de oscuro a claro, 6–10], base=indice_normal, metal=0–0.3, rugoso, ruido, filo))`; una luz: `Material(luz="#RRGGBB", derrame=2, fuerza=.4)`. Los tonos cambian un poco de matiz: sombras más frías o saturadas, luces más cálidas y claras. `ruido` bajo (0.4–0.6) en metal y tela, 1 en piedra. `metal` nunca más de 0.35 (en Roblox se ve negro).
- `M = Modelo("Tipo")`; `M.pieza(nombre, padre, articulacion, L, num=1, espejo=False, en=(0,0,0), giro=(0,0,0), fase=2…)`. `espejo=True` reusa el lienzo volteado; `en` y `giro` permiten repetir un lienzo muchas veces (plumas, escamas, dedos, vértebras) **sin gastar textura**; `girado(punto,centro,giro)` calcula puntos ya girados. `L.p` parte un lienzo en piezas (`L.cortar(etiquetas)`): entre piezas se ve roca al rojo (cambia el material con `L.dentro = NUM["…"]`).
- `M.exportar("sal")` → `sal/<Tipo>.glb`, `.json`, `_color.png`.
- Nombres de pieza: ASCII, sin espacios, en español, `D`/`I` al final para derecha/izquierda.

### Las fotos (`from fotos import *`)
`vistas("Tipo", pose, sin=[prefijos])` → `sal/<Tipo>_vistas.png` (hoja de 4 lados). `tomar([retrato("Tipo","Tipo_frente",camara,mira,pose=…,fov=28)])`. `pose = {pieza: dict(pos=[studs], rot=[x,y,z grados], oculta=True)}`; se hereda de padre a hijos. `golpe`, `anillo`, `rayo`, `piso()` para la escena de ataque. Luces de punto (`focos`) entre 40 y 150: más, quema la foto. Fondo `#232A36` para retratos y casi negro para el ataque.

### Presupuesto (es para celular)
- ≤ 55,000 triángulos en total y ≤ 15,000 por pieza. ≤ 90 mallas contando las `_luz` (se crean solas, una por pieza y color: no uses más de 2 colores de luz por pieza). Una sola textura de 1024×1024: si no cabe, repite lienzos, usa `espejo` o parte menos.
- Lo que no se mueve por separado va en el mismo lienzo.
- La cadena de piezas debe poder animarse: todo lo que se dobla lleva articulación en su lugar correcto, con traslape suficiente para que no se abra un hueco al girar ±35°.

## Qué entregar
1. `<jefe>.py` que genera el modelo de principio a fin sin argumentos, y `sal/<Tipo>.glb/.json`.
2. Fotos (míralas antes de entregar): `sal/<Tipo>_vistas.png` (fase 1), `sal/<Tipo>_frente.png` (retrato 3/4 imponente de fase 1, 1400×1300), `sal/<Tipo>_fase2.png`, `sal/<Tipo>_ataque.png` (escena de su mejor ataque con efectos cuadrados y piso).
3. `notas/<Tipo>.md`: (a) tabla de piezas con qué es cada una y cómo se mueve; (b) poses exactas usadas en las fotos; (c) coreografía por acción con tiempos: reposo (respira, flota), moverse, `alerta`, 4 ataques de fase 1 y 2 más de fase 2, cambio de fase, muerte; para cada ataque: aviso (0.6–1.3 s, cómo se dibuja en el piso), golpe, efecto cuadrado (qué se ve: cuadros de luz, cubos, rayos, chispas), a qué distancia alcanza, cómo se esquiva; (d) idea de su arena en un párrafo; (e) su punto débil y qué lo hace distinto a los demás.

Un jefe distinto a todos: que no repita el esquema «cubo con manos» del Guardián ni sus ataques.
