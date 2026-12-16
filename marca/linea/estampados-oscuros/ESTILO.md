# Estilo de los estampados oscuros (neo-tribal de espinas)

Reglas aprendidas al dibujar `00-prueba-pecho` con el motor `herramientas/graficos/trazos.py`.
Medidas en mm a tamaño real de impresión.

## 1. Tensión del trazo
- Una curva buena dobla **todo el tiempo**, poco a poco. Usa `tension` entre **0.6 y 0.9** en las
  piezas grandes (alas, garras). Con 1.3 o más el trazo queda recto y solo se enrosca al final,
  como un palo con un rizo.
- Los brotes salen **tangentes** al trazo padre (`brotar`) y se sueltan en el primer **25–30 %**
  de su largo (`suelta=0.25`). Un brote que sale en ángulo recto parece pegado.
- Las raíces de las piezas grandes van en **diagonal** (`reenraizar`, unos 40°), no horizontales:
  así las axilas quedan en punta y no como una «U» redonda.

## 2. Jerarquía de 3 grosores
| Nivel | Ancho máximo | Ejemplos |
|-------|--------------|----------|
| Principal | 18–24 mm | alas, semilla central |
| Secundario | 5–12 mm | garras de abajo, espina media, cuernos |
| Fino | 1.1–3.4 mm | ecos, enredaderas, púas, rizos |

Proporción aproximada **4 : 2 : 1** entre niveles. Si dos piezas vecinas tienen casi el mismo
grosor, una de las dos sobra.

## 3. Densidad del centro
- El centro (semilla) es lo más pesado: unos **24 mm** de ancho y todo nace de ahí con filetes
  (`filete`, radio **1.2 mm** en lo grueso, **0.45–0.6 mm** en lo fino).
- El grabado del centro va con **pocas** venas (4) y con jerarquía (de 7 a 11.5 mm de largo); las
  de arriba siguen a las alas y las de abajo a las garras. Siete venas iguales parecen espina de
  pescado.
- Los huecos grandes entre piezas no se dejan como «ojos»: se rompen con un detalle fino (rizo,
  púa) que **no** toque a la otra pieza (deja **≥ 2 mm**).

## 4. Calidad de las puntas
- Afilado cóncavo: `q` **1.8–2.0** en trazos de más de 8 mm; **1.4** en trazos de menos de 3 mm
  (si no, la punta se vuelve un pelo largo que no imprime).
- Una punta afilada no cuenta como error de ancho mínimo, pero el tramo más fino que 0.5 mm debe
  medir **menos de 12 mm**.
- Barbas (espinas largas que siguen la curva) en el lado **convexo**, saliendo a unos **30°**:
  en las alas de 20 → 10 mm, en lo secundario de 7–12 mm; 2 o 3 por trazo y nunca a la misma
  distancia entre sí (por ejemplo en u = 0.58, 0.70, 0.81).
- Púas cortas (`pua`) de 3–5.5 mm a **55–62°** para dar textura a lo fino y a la semilla.

## 5. Simetría
- Se dibuja solo la mitad derecha y se refleja con `simetrico`: corta la mitad en el eje y luego
  la refleja, así no se forman astillas ni dobles orillas en el centro.
- Nunca dos huecos pareados en el mismo punto del centro: se leen como ojos o como antifaz.
- Lo que cruza el eje (púa de arriba, daga de abajo) se dibuja aparte, ya simétrico.

## 6. Espacio negativo
- Rajas y huecos: mínimo **0.55 mm** (`HUECO_MIN`) con extremos redondos; un hueco que se afila a
  cero se tapa al imprimir.
- Espacio entre piezas: **≥ 0.6 mm** (el mínimo absoluto es 0.5).
- Líneas eco: la primera a **2 → 4.6 mm** del trazo (el hueco se abre hacia la punta) y la
  segunda a **9 → 13.5 mm**. Nunca ecos paralelos exactos: parecen jaula.
- Evita tramos casi paralelos largos, cruces de tres piezas en un punto y ganchos que formen
  «halo» o «bigote» sobre la espina.

## 7. Revisión antes de entregar
- `exportar` corre `revisar_impresion` en el PNG de 300 dpi: debe salir sin errores (cuello,
  hilo, canal, hueco cerrado, mota, agujero).
- Mira el diseño completo, en miniatura (200 px: ¿se lee la silueta?) y a 1:1 en el centro y en
  las puntas antes de dar por buena una versión.
