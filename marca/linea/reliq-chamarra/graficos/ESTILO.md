# Gráficos de la chamarra Reliq · guía de estilo

Chamarra con cierre y gorro, con «RELIQ» en letras góticas espinosas en el pecho (diseño del
usuario en Illustrator). Estos gráficos son piezas para agregarle: tema **cruces, Dios y armas**,
en **rojo vino**. Todo el arte es propio; no se copia de otras marcas ni de tatuajes ajenos.

## El estilo: el mismo trazo de las letras RELIQ

Las letras del pecho son del estilo «black metal»: trazos gruesos y ásperos con **púas largas,
delgadas y muy filosas**, borde rasposo de púas chiquitas, **goteos finos** que cuelgan de los
trazos horizontales y un **contorno oscuro** alrededor. Cada pieza usa ese mismo trazo:

- Trazos principales con `D.espinoso(...)`: grosor variable, puntas afiladas, púas que apuntan
  hacia donde va el trazo (del centro hacia fuera).
- Extremos que se abren en agujas con `D.punta_partida(...)`.
- Goteos con `D.goteos(...)` solo bajo trazos horizontales y con moderación.
- Contorno oscuro de 0.9 mm alrededor de todo (lo agrega `salida()`).
- Siluetas claras: tiene que leerse a 200 px (miniatura de tienda). Primero la forma grande;
  las púas son textura, no la idea.
- Simetría cuando el tema lo pide (cruces, corazón, armas cruzadas), con pequeñas diferencias
  de azar para que no se vea de computadora (semilla fija: siempre sale igual).
- Iconografía católica mexicana: Sagrado Corazón con corona de espinas y llamas, corazón
  atravesado por espadas (Dolorosa), clavos, resplandor de custodia, cruces. Nada de cruces
  invertidas, pentagramas ni símbolos de odio. Armas: dagas, espadas, lanza y clavos (sin
  pistolas: Meta y TikTok rechazan más los anuncios con armas de fuego).

## Tintas

| Capa (grupo en el SVG) | Color | Uso |
|---|---|---|
| `vino` | `#6f1523` | todo el dibujo |
| `contorno` | `#140b0d` | anillo de 0.9 mm alrededor, como el borde de las letras |

Dos tintas en serigrafía. En Illustrator cada una es un solo trazado compuesto: se cambia de
color con un clic, o se oculta la capa `contorno` para una versión de una sola tinta.

## Medidas y lugar en la prenda (propuesta para una talla M)

| Pieza | Archivo | Medida del lienzo | Lugar |
|---|---|---|---|
| Espalda A · Corazón de las siete espadas | `espalda-corazon` | 30 × 38 cm | espalda, centrada, a 8 cm bajo la costura del gorro |
| Espalda B · Cruz con espadas | `espalda-cruz` | 30 × 38 cm | igual que la A (son opciones: se usa una) |
| Manga · Espada | `manga-espada-izq`, `manga-espada-der` | 8 × 45 cm | por fuera de cada manga, del hombro hacia el puño, punta hacia abajo |
| Gorro · Cruz de espinas | `gorro-cruz` | 9 × 12.5 cm | costado del gorro o centro de la espalda del gorro |
| Clavos | `clavos` | 7.5 × 7.5 cm | esquina de la bolsa o nuca bajo el gorro |
| Fondo · Reliquias (repetición) | `fondo-reliquias` | módulo de 20 × 20 cm | estampado completo; si se usa, la espalda queda lisa o con una pieza chica |

Una sola idea fuerte por prenda: el pecho ya lleva RELIQ, así que lo fuerte va en la espalda.
Fondo completo y espalda grande a la vez es demasiado.

## Fabricación

- Hechos para **serigrafía o DTF**. Las púas más finas acaban en punta: en serigrafía salen
  bien desde 0.4 mm; nada de líneas sueltas más delgadas que 0.6 mm.
- **Bordado**: estas piezas tienen púas demasiado finas para bordarse tal cual; si se bordan,
  se hace una versión simplificada (sin púas chiquitas, púas de 1.5 mm o más).
- Cada pieza se entrega en `archivos/`: `.svg` y `.pdf` vectoriales a tamaño real (Illustrator
  abre los dos) y `-300dpi.png` con fondo transparente y bordes sin semitransparencia (DTG y DTF).

## Cómo se generan

```
python3 marca/linea/reliq-chamarra/graficos/piezas/<pieza>.py     # una pieza
bash marca/linea/reliq-chamarra/graficos/hacer.sh                 # todas
```

Herramientas en `marca/linea/herramientas/graficos/`: `dibujo.py` (lienzo en mm y trazos),
`vector.py` (de la máscara a curvas Bézier), `exportar.js` (PDF y vistas con Chromium) y
`zoom.js` (acercamientos para revisar detalles).

## PDF con tintas directas, PNG del usuario y letras

```
import dibujo as D
D.pdf_tintas('archivos/espalda-cruz.svg', 'archivos/espalda-cruz-tintas.pdf')
D.vectorizar_png('<copia>/diseño.png', '<copia>/diseño.svg')      # luego pdf_tintas si va a serigrafía
D.texto_a_mascara(L, 'RELIQ', '<fuente>.ttf', alto_mm=20, centro=(0, -40))   # v=0 la recorta
```

- **`pdf_tintas`**: el PDF para el serigrafista. Cada capa sale como tinta directa con nombre
  («Vino», «Contorno»), así saca una película por tinta; en Illustrator aparece como color de
  tinta directa. Mide exacto (el PDF de Chromium sale ~0.1 mm más chico). El CMYK que lleva es
  aproximado, solo para pantalla: el color real lo pone el impresor (Pantone o muestra física);
  si él da el Pantone y su CMYK (en %): `tintas={'vino': ('PANTONE …', (c, m, y, k))}`.
- **`vectorizar_png`**: un PNG de colores planos del usuario (fondo transparente o blanco) a SVG
  por capas a tamaño real (con los dpi del PNG; 300 si no trae). El antialias no deja halo de
  vino fuera del contorno, y el contorno se mete 0.15 mm bajo el vino: sin rendijas entre capas
  (ese traslape solo llega a la tela si el taller saca una película por capa del SVG; en el PDF
  de `pdf_tintas` el vino calado lo borra). Trabaja sobre una copia; si el diseño usa otros
  colores, pásalos en `tintas`. No inventa detalle: un PNG de orilla dura se calca a ±1 px
  (0.08 mm a 300 dpi). Revisa el SVG encima del PNG y en gris y negro antes de entregarlo.
- **`texto_a_mascara`**: letras de una fuente TTF/OTF en el lienzo (alto de mayúsculas en mm,
  centro en mm, giro), para combinarlas con las formas; al exportar quedan en curvas y con
  contorno. Solo fuentes cuya licencia permita productos.
