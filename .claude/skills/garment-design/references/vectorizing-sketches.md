# Turning a sketch or PNG into print vector

Adapted to this toolkit from svg-skills' source-specific conversion notes
(github.com/syi0808/svg-skills, `image-to-svg/references/conversion-modes.md`, (c) 2026 Yein Sung, MIT:
`../LICENSE-svg-skills.txt`).

The result is the same as any piece: a `D.Lienzo` mask, traced by `vector.mascara_a_trazado` inside
`D.exportar`, gives a layered SVG/PDF at real size and a 300 dpi hard-alpha PNG. Use only this toolkit; do
not install a tracer (potrace, Inkscape...). If it cannot do something, say so.

A flat-colour PNG (an export from Illustrator or from this toolkit, already in our inks on transparent or white,
not a sketch): skip this file and use `D.vectorizar_png(png, svg)` (`ESTILO.md`), which keeps both ink layers
without a halo. The rest of this file is for drawings, scans and photos.

## 1. Agree what the user wants

- **Exact trace**: their drawing is the print. Keep its proportions and the quirks that make it theirs;
  never swap it for a generic icon of the same subject.
- **Clean redraw**: the drawing gives structure; redraw it with the house stroke (`D.espinoso`, `D.trazo`)
  on coordinates read off the sketch, then apply `drawing-rules.md`.
- **Reference only**: a photo of a real object. A photo cannot be traced into a clean print: agree a
  simplified redraw (main silhouettes, light direction, which areas become wine, dark or garment). Never
  embed the photo.

Ask when unsure. Work on a copy in the scratchpad; never change the user's original.

## 2. Read the pixels for what they mean

- A ragged circle is a circle; a deliberately irregular hand line is not. Keep the irregular ones.
- Antialiased edges and JPEG ringing are not colours: threshold to a mask. Take colours only from solid
  interiors. The output uses our inks unless the user says otherwise.
- Specks and paper grain are noise; an eye, a letter counter, a drop or a deliberate gap is not. The snippet
  removes islands and holes under 1 mm2: look at what went.
- Transparent PNG: composite it on white and look at the alpha (transparent pixels can hold any RGB). A
  checkerboard baked into the pixels is content, not transparency: ask before removing it.
- Two colours in the sketch (red pencil and black pen): split them by hue on the copy, one mask per layer.

## 3. Filled outline or centerline

- **Ink drawing** (default; solid shapes, brush or marker, variable-width strokes): ink becomes wine and the
  ring is added around it. `mascara_a_trazado` traces the mask edges, holes stay holes.
- **Line drawing** (outlines only, shapes left empty): lines become dark, the inside becomes wine (second
  snippet). Lines must be 0.5 mm to under 2 x ring wide at print size, or they turn into windows. The outer
  line is replaced by the ring. Open a window where the user wants garment to show: `L.quitar(shape)`.
- **Centerline**: uniform pen lines the user wants as lines. The tracer only does outlines, so redraw them as
  strokes along points read off the sketch (`L.linea(pts, ancho)`, `D.trazo`, `D.espinoso`), at least 0.6 mm
  wide. Do not trace the two sides of a thin line as two shapes; leave open lines open; make ends and
  junctions deliberate.

## 4. Text in the sketch

Transcribe only what is legible. If the wording matters and is unreadable, ask for a better photo or for the
words; never guess and never invent a name. Do not replace the user's hand lettering with a similar font and
call it theirs. Fonts only after checking their licence allows products; deliver them as outlines.

## 5. Code

Decide the print width first. The source needs at least 4 px per mm of print width (better 8); below that,
ask for a flat scan at 300 dpi with even light. Upsampling smooths edges but invents no detail.

```python
import sys
sys.path.insert(0, 'marca/linea/herramientas/graficos')
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import dibujo as D
import vector

BOCETO, CARPETA, NOMBRE = '<scratchpad>/boceto.jpg', '<scratchpad>/vector', '<nombre>'
ANCHO_MM, PX_MM, SOBRE = 250.0, 12, 3          # print width; toolkit resolution
UMBRAL = 128                                    # paper vs ink: read it off the histogram

g = Image.open(BOCETO).convert('L')             # a copy of the user's file
# paper level: brightest pixels of a coarse grid, smoothed; never under 60 % of the page (big solids stay solid)
papel = g.reduce(16).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(2)).resize(g.size, Image.BILINEAR)
a = np.asarray(g, float)
papel = np.maximum(np.asarray(papel, float), 0.6 * np.percentile(a, 95))
g = Image.fromarray(np.clip(a / papel * 235, 0, 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(3))
print(np.histogram(np.asarray(g), 16, (0, 256))[0])    # ink = low peak, paper = high peak; UMBRAL in the valley
k = PX_MM * SOBRE
w = round(ANCHO_MM * k); h = round(g.height * w / g.width)
tinta = g.resize((w, h), Image.LANCZOS).point(lambda v: 255 if v < UMBRAL else 0)   # dark = ink

L = D.Lienzo(ANCHO_MM, h / k, px_mm=PX_MM, sobre=SOBRE)
L.img.paste(tinta)
lim = 1.0 * PX_MM ** 2                          # 1 mm2: smaller islands go, smaller holes close
for c in vector.contornos(L.mascara(), 0.5, area_min=0):
    ar = vector.area(c)                         # > 0 ink island, < 0 hole
    if abs(ar) < lim:
        L.d.polygon([tuple(p) for p in (c + 0.5) * SOBRE], fill=0 if ar > 0 else 255)
r = D.exportar(L, CARPETA, NOMBRE, contorno_mm=0.9)
D.pdf_y_vistas([r['svg']], CARPETA + '/vistas', fondos=('#9b9b9b', '#161616'))
```

`MedianFilter(3)` also erases 1 px hairlines: skip it if they matter. Inside a line's folder, call its
`salida(L, nombre, titulo)` instead of the last two lines.

Line drawing: insert before `exportar`:

```python
lineas = np.asarray(L.img) > 127
sil = Image.new('L', L.img.size, 0)
ds = ImageDraw.Draw(sil)
for c in vector.contornos(L.mascara(), 0.5, area_min=0):
    if vector.area(c) > 0:                      # outer edge of each drawn shape: fill it
        ds.polygon([tuple(p) for p in (c + 0.5) * SOBRE], fill=255)
L.img.paste(Image.fromarray(np.where(lineas, 0, np.asarray(sil)).astype(np.uint8)))
```

## 6. Check

- Overlay the result on the sketch at the same size and compare: missing or extra parts first, then
  contours, then line weight.
  ```python
  v = Image.open(r['png'])
  fondo = Image.alpha_composite(Image.new('RGBA', v.size, 'white'), v)
  Image.blend(Image.open(BOCETO).convert('RGBA').resize(v.size), fondo, 0.5).save(CARPETA + '/encima.png')
  ```
- Look at `vistas/<nombre>-fondo1.png` and `-fondo2.png` (grey and black): halos and specks show on one
  background and hide on the other.
- Then run `critique-loop.md`.
