# Critique loop for print graphics

One loop merged from buk's visual critique and delivery checklist (github.com/nicolasmondain/buk,
(c) 2026 Nicolas Mondain, MIT: `../LICENSE-buk.txt`) and svg-skills' render-driven visual review
(github.com/syi0808/svg-skills, (c) 2026 Yein Sung, MIT: `../LICENSE-svg-skills.txt`), adapted to printed
garments and to `marca/linea/herramientas/graficos/`.

No graphic reaches the user without at least one round. The user sees the result and one line in Spanish on
what changed, not the critique, unless they ask. Judge real renders: a valid SVG and a clean exit code say
nothing about how it looks.

## 1. The four views

| View | Question | Source |
|---|---|---|
| A. 2 cm thumbnail | Is the subject recognised at once? (2 cm read up close = a 30 cm back print at 4.5 m) | snippet below; also the line's mockup (`vistas/maqueta-*.png`) shrunk to 200 px: the shop grid |
| B. Grey value map, on grey and on black | Where are the masses? Grey mush? Does it survive a black garment? | snippet below |
| C. Step plate: silhouette / wine alone / dark alone | Does each layer hold alone? Is the one-ink version usable? | snippet below; to see a construction step, save `L.mascara()` at that point of the piece script |
| D. Final on grey and on black, plus close-ups | Finish: line sizes, gaps, crossings, edges | `vistas/<pieza>-fondo1.png` (grey #9b9b9b) and `-fondo2.png` (black #161616) from the line's `salida()`; `zoom.js`; optional thin-parts map below |

Luminance (Pillow `L`): grey garment 155, wine #6f1523 50, near-black #140b0d 14, black garment 22. On grey,
wine and dark are close (50 vs 14): the drawing reads as ink against garment, so the silhouette and the
windows do the work. On black the dark ink disappears (14 vs 22) and the wine barely lifts (50 vs 22).

Views A-C and the thin-parts map, from the 300 dpi export (write the output to the scratchpad, not the repo):

```python
import numpy as np
from PIL import Image, ImageFilter
PNG = 'marca/linea/<linea>/graficos/archivos/<pieza>-300dpi.png'
OUT = '<scratchpad>/critica/<pieza>'
art = Image.open(PNG).convert('RGBA')

def sobre(tela):                                   # the print on a garment colour
    return Image.alpha_composite(Image.new('RGBA', art.size, tela), art).convert('RGB')

def chico(im, lado):                               # longest side = lado px
    f = lado / max(im.size)
    return im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS)

# A. 2 cm thumbnail: longest side 76 px (about 2 cm on screen), enlarged x4 without smoothing
m = chico(sobre('#9b9b9b'), 76)
m.resize((m.width * 4, m.height * 4), Image.NEAREST).save(OUT + '-2cm.png')
# B. grey value map on grey and on black: luminance only, small and blurred (squinting)
for nombre, tela in (('gris', '#9b9b9b'), ('negro', '#161616')):
    chico(sobre(tela).convert('L'), 300).filter(ImageFilter.GaussianBlur(3)).save(f'{OUT}-valores-{nombre}.png')
# C. step plate: silhouette | wine alone (= one-ink version) | dark alone
a = np.asarray(art)
tinta = a[..., 3] > 0
vino = tinta & (a[..., 0] > 60)                    # wine R=111, near-black R=20
oscuro = tinta & ~vino
capas = [chico(Image.fromarray(np.where(k, 0, 255).astype(np.uint8)), 500) for k in (tinta, vino, oscuro)]
placa = Image.new('L', (capas[0].width * 3, capas[0].height), 255)
for i, c in enumerate(capas):
    placa.paste(c, (i * c.width, 0))
placa.save(OUT + '-placa.png')
print('dark share of the ink: %.0f%%' % (100 * oscuro.sum() / tinta.sum()))

# Optional, ~10 s on a back piece: parts thinner than a size (what an opening at 300 dpi removes)
def finos(k, mm):
    n = int(round(mm * 300 / 25.4)) | 1
    im = Image.fromarray((k * 255).astype(np.uint8))
    return k & ~(np.asarray(im.filter(ImageFilter.MinFilter(n)).filter(ImageFilter.MaxFilter(n))) > 0)

rgb = np.full(a.shape[:2] + (3,), 255, np.uint8)
rgb[tinta] = 200
rgb[finos(vino, 0.6)] = (220, 0, 0)                # wine thinner than 0.6 mm
rgb[finos(oscuro, 0.5)] = (0, 90, 255)             # dark lines thinner than 0.5 mm
rgb[finos(~tinta, 0.8)] = (0, 170, 0)              # garment slits narrower than 0.8 mm
Image.fromarray(rgb).save(OUT + '-finos.png')
```

In the thin-parts map, spike tips and the notch where a spike leaves its body always light up: ignore them.
Colour along a whole strip or line, a slit between two lines, or a loose island is a defect.

Close-ups: `NODE_PATH=$(npm root -g) node marca/linea/herramientas/graficos/zoom.js <pieza>.svg <out>.png
<W> <x> <y> 900 900 '#9b9b9b'` renders the whole SVG W px wide and keeps the 900 x 900 crop at (x, y).
W = width in mm x 20 gives 20 px per mm (a 0.5 mm line is 10 px). Look at crossings, joints, the smallest
cuts and windows.

## 2. Order of checks (most severe first)

1. **Missing parts** (C, D): everything the user asked for is there and countable; seven swords are seven.
2. **Silhouette** (A): recognised without hesitation at 2 cm and in the 200 px mockup. Does it look like
   something else (a bug, a blot, a pot)? Say what and why.
3. **Joints and topology** (C, D close-ups): nothing floats, no broken blade or stem, no part hanging from a
   hair-thin neck, no specks.
4. **Layering** (D close-ups): what is in front cuts a gap around itself; over/under alternates where it
   should; windows are open, not filled.
5. **Composition and negative space** (A, B, mockup): one focal point; masses balanced across the axis; no
   accidental tangents or slits; consistent gaps; margins inside the print area; clear of seams, zip,
   pockets and the hood seam.
6. **Line and ink** (C, D, thin-parts map): `drawing-rules.md`: ring heaviest and closed, minimum sizes,
   dark share 25-40 %, wine on the subject, shading from a line on one side, highlights on the light side,
   only the two ink colours, no semi-transparent pixels, PNG pixels = cm / 2.54 x 300.
7. **Small-size read, again** (A): on the final exported file, after the fixes.

When matching the user's sketch or a reference, fix semantic differences first (missing or extra parts,
wrong overlap), then geometry (contour, proportion), then style (line weight). Intended asymmetry is a
choice, not a defect.

## 3. Named defects

r is the ring width (`contorno_mm`); sizes come from `drawing-rules.md`.

| Defect | What you see | Fix |
|---|---|---|
| Missing part | a requested element absent or miscounted | fix the plan, add it, recount |
| Soft silhouette | a blob at 2 cm; the subject is not named at once | simplify the outer shape, enlarge the identifying cue (cross arms, heart notch), fewer spikes along the edge. Never more detail |
| Look-alike | reads as something else | name it; change the proportion that causes it |
| Fading outline | ring broken, lost under spikes, or no heavier than inner lines | thin the inner cuts, close the ring; a wider `contorno_mm` changes the whole line: ask first |
| Floating part | a part touches nothing that holds it (hilt off the blade, flame off the heart) | extend it behind the body or attach it |
| Speck or hanging bit | a loose island under 1 mm, or a bit joined by a hair-thin neck | remove it, or thicken the neck to 0.6 mm |
| Wrong overlap | the front part looks behind, a braid that does not alternate, a crossing without a gap | redraw back to front, `L.quitar(part, margen=...)` before each part |
| Filled or unreadable window | a window that should show garment is solid or a scratch | cut it 2r + 1.5 mm or wider, or drop it |
| Accidental tangent | two edges just touching | overlap clearly or open a gap of 1.5 mm |
| Narrow slit | garment sliver under 0.8 mm between dark lines | narrow the cut under 2r (one dark line) or widen it to a window |
| Clogged area | many lines close together, wine strips under 0.8 mm | remove lines, space the rest |
| Grey mush | spikes or hatching average into mid grey in the value map | fewer and longer spikes, grouped texture, clear garment around the silhouette |
| Orphan dark | small isolated dark spot | remove it or attach it to a line |
| Floating or double shadow | hatching that touches no line, or on both sides of one | start it from a line, on the shadow side only |
| Grey everywhere | hatch lines on the lit side too; the form loses its light | raise the primary layer's tone threshold until lit faces are almost clean (`engraving-and-hatching.md`) |
| Wallpaper hatching | one straight direction across curved and flat parts; lines fighting the form | one line system per surface, following its form |
| Closed shadow | hatch lines fuse into a dark patch, wine between them under 0.8 mm, or cuts of 2r or more opening into slits | cap each line at pitch - 0.8 mm and under 2r; widen the pitch |
| Grid, rope or moiré | crossing at 90°, or at a shallow angle, with the same pitch as the primary | cross at 30-60° with a pitch 15-30 % wider; crossing only on backs |
| Decorative line | an inner line that describes no form | remove it |
| Scattered light | highlights on several sides | keep 2-6, top left |
| Competing mass | two masses fighting, or all weight on one side | move or resize whole objects, not details |
| Dead centre | symmetric for no reason, or a symmetric subject built off-axis | give the weight an intent, or rebuild with `D.simetrico` |
| Cropped | ink or ring touching the canvas or the print-area edge | keep everything inside the `LIM` margin |
| Vanishes on black | on `-fondo2.png` and the black value map the piece is a dim blot | plan the dark colourway (`SKILL.md`, "Collections, dark garments, proofs"); never just invert |
| File fault | semi-transparent pixels, other colours, wrong pixel size | re-export with `exportar` (hard alpha) and recheck |

## 4. Rounds

1. Copy the current best `archivos/<pieza>.*` and its views to the scratchpad (`mejor/`) before changing anything.
2. Render the views. Note the 1-3 worst defects, in check order; no more per round.
3. Fix them in the piece script (constants first), re-export with the line's `salida()`, re-render the views
   at the same size.
4. Put the new views next to the best ones. Keep the new version only if it is better at the earlier checks;
   reject a change that adds detail but hurts recognition, composition or editability. Pixel difference is
   not a quality score.
5. Stop when checks 1-6 find nothing, or after 3 rounds in a row that did not beat the best: deliver the
   best version and tell the user what is still weak.

Working note per fix, in the conversation (not a file):

```text
ID: espalda-corazon.espada-3
Evidence: at 2 cm the hilt merges with the ray behind it.
Fix: cut a 1.2 mm gap around the hilt before painting it.
Regression check: silhouette, ray spacing, dark share.
```

Before delivering, look at the final exported files, not an earlier render, and say plainly what was not
checked (for example: no printed sample yet). When the user corrects something this loop should have caught,
add the lesson to the line's `ESTILO.md` (house taste) or to `drawing-rules.md` (general rule) and tell them.
