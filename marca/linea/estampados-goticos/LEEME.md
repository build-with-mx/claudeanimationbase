# Estampados góticos

Estampados, cruces y detalles góticos para la ropa de la marca: listos para imprimir a dos tintas,
**vino** (`#6f1523`) y **contorno casi negro** (`#140b0d`), sobre prenda de cualquier color.
Todo es arte original hecho con geometría (sin calcar obras, marcas ni artistas) y **sin letras**.

Hojas para verlos todos juntos (arriba sobre prenda gris, abajo sobre prenda negra, a escala real
entre sí; la regla de abajo mide 10 cm):

- `vistas/hoja-grandes.png` — piezas de espalda
- `vistas/hoja-medianos.png` — piezas de pecho
- `vistas/hoja-detalles.png` — detalles chicos y tiras de manga

## Las piezas

| Nº | Nombre | Medida (cm, ancho × alto) | Dónde queda bien |
|----|--------|---------------------------|------------------|
| 01 | Ojo alado (ojo en almendra gótica, alas y resplandor) | 30 × 30 | Espalda de hoodie o crewneck; espalda de playera oversize |
| 02 | Corazón con espadas (en llamas, corona de espinas, dos espadas cruzadas) | 30 × 38 | Espalda completa de hoodie o playera oversize |
| 03 | Cáliz con dagas (cáliz, hostia con resplandor, dos dagas) | 26 × 38 | Espalda de hoodie, crewneck o playera |
| 04 | Ventana gótica (arco ojival con cruz y rayos) | 26 × 37 | Espalda de hoodie o crewneck |
| 05 | Cruz alada | 26 × 26 | Pecho centrado de playera o crewneck; también espalda alta |
| 06 | Cruz con corona de espinas | 20 × 28 | Pecho centrado; parte de atrás de pierna en jeans (abajo de la bolsa) |
| 07 | Corazón en llamas con daga | 22 × 26 | Pecho centrado de playera o hoodie |
| 08 | Cruz con cadenas | 22 × 27 | Pecho centrado; espalda alta de playera |
| 10 | Cruz botonada | 4.2 × 6.4 | Pecho izquierdo (logo chico), nuca, bolsa trasera de jeans |
| 11 | Destello de ocho puntas | 6.4 × 6.4 | Pecho izquierdo, puño, junto a otra pieza, bolsa de jeans |
| 12 | Tira de espinas | 4 × 30 | A lo largo de la manga (hoodie, crewneck, manga larga); costado de la pierna en jeans |
| 13 | Tira de cadena | 3 × 30 | A lo largo de la manga; costado de la pierna en jeans |
| 14 | Daga chica | 3.2 × 10 | Pecho izquierdo, manga corta, muslo de jeans |
| 15 | Tira de rosario | 3.4 × 23 | Manga (colgando desde el hombro), costado de hoodie, pierna de jeans |
| 16 | Clavo forjado | 2.4 × 9.6 | Pecho izquierdo, cuello trasero, bolsa de jeans |
| 17 | Alas chicas | 9.6 × 6.6 | Nuca o espalda alta, pecho centrado chico, bolsa trasera de jeans |
| 18 | Sello de lacre (sin letras) | 7.2 × 7.2 | Pecho izquierdo, manga, parche en hoodie |

No hay pieza 09: se descartó (ver abajo) y se dejó el número libre.

## Qué archivo usar

Para cada pieza `NN-nombre`:

- `png/NN-nombre.png` — con las dos tintas, fondo transparente, 300 dpi, **a tamaño real**. Es el
  que se manda a DTF o DTG, o se pone en las maquetas.
- `png/NN-nombre-sin-contorno.png` — solo el vino (una tinta), por si se quiere imprimir más barato.
- `svg/NN-nombre.svg` — vector a tamaño real con dos capas: `contorno` y `vino`. Para serigrafía o
  para editar.
- `svg/NN-nombre.pdf` — PDF con las dos tintas como **colores directos** («Vino» y «Contorno»):
  el que pide el taller de serigrafía (una malla por tinta).
- `vistas/NN-nombre-fondo1.png` y `-fondo2.png` — vista previa sobre prenda gris y sobre negra
  (solo para ver, no para imprimir).

## Usarlos en Illustrator

1. Abre `svg/NN-nombre.svg` (Archivo › Abrir). Ya viene a tamaño real en milímetros.
2. En la ventana **Capas** verás `contorno` y `vino`. Para la versión de una tinta, oculta o borra
   `contorno`.
3. Para cambiar colores: selecciona una capa (clic en el círculo a la derecha del nombre) y cambia
   el relleno. Para serigrafía conviene convertirlos en muestras de tinta plana; los scripts de
   `marca/linea/herramientas/illustrator/` lo hacen solos.
4. Para escalar, hazlo en proporción (Mayús + arrastrar) y no bajes las piezas chicas de su
   tamaño: las líneas oscuras miden 0.9-1.2 mm y más chicas se pierden al imprimir.
5. Si solo necesitas mandar a imprimir, no hace falta Illustrator: el `.pdf` de `svg/` ya trae las
   tintas separadas.

## Prenda oscura

En prenda negra el contorno casi negro desaparece y el vino se ve apagado (mira las vistas
`-fondo2`). Para prenda negra o muy oscura pide al taller **base blanca debajo del vino** (en DTF
ya va incluida) o usa la versión `-sin-contorno`. Las piezas de pecho y detalles tienen formas más
llenas y se leen mejor en negro que las de espalda, que tienen mucha línea fina.

## Para anuncios

Ninguna pieza lleva texto ni el nombre de la marca, así que sirven tal cual para anuncios de Meta
y TikTok.

## Volver a generarlos

Desde la carpeta principal del proyecto:

```
python3 marca/linea/estampados-goticos/a.py        # espaldas (01-04)
python3 marca/linea/estampados-goticos/b.py        # pecho (05-08)
python3 marca/linea/estampados-goticos/c.py        # detalles (10-18)
python3 marca/linea/estampados-goticos/hoja.py     # hojas de contacto
```

Con números se rehace solo esa pieza, por ejemplo `python3 marca/linea/estampados-goticos/c.py 12`.
Cada pieza se revisa sola al salir (RGBA, 300 dpi, transparencia limpia, medida exacta, solo dos
colores, nada tocando el borde) y escribe `OK` o la falla. Las piezas se dibujan con
`marca/linea/herramientas/graficos/dibujo.py` y las formas comunes (espadas, alas, corona,
corazón…) están en `partes.py`.

## Lo que se descartó

- **Rosa con daga**: la rosa salía como una rueda o una col; no se veía profesional.
- **Cruz con alambre de púas**: el alambre, en todos los intentos, parecía una fila de bichos; se
  cambió por la cruz con corona de espinas (06).
- **Calavera con aureola**: no se hizo; una calavera hecha solo con geometría no llega al nivel
  del resto. Mejor dibujarla a mano y vectorizarla (la skill `garment-design` explica cómo).
