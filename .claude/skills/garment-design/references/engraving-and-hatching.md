# Engraving and hatching for print graphics

Adapted from draw-beautiful's craft notes (github.com/bumicodes/draw-beautiful, (c) 2026 bumicodes, MIT:
`../LICENSE-draw-beautiful.txt`), converted from screen px to print on fabric in mm with the minimums of
`drawing-rules.md`. **Every number is a starting point**: confirm it with a print test and update it here.

An engraving makes tone only with lines. Here the wine is the paper, a hatch line is a cut in the wine
narrower than 2r (r = `contorno_mm`) that the export fills with the ring's dark ink (`drawing-rules.md`
section 3), and the light is a garment window (law 5).

## Numbers (mm at print size)

- **Pitch** (line to line) at least 1.4 with the defaults: a 0.6 cut + 0.8 wine, which the 300 dpi PNG shows
  as about 0.6 dark + 0.85 wine (one pixel is 0.085), above the 0.5 dark and 0.8 wine minimums. Below
  `ancho_min + hueco_min` no line fits and `D.achurado` draws nothing. 1.4-1.8 on backs.
- **Widest line** = the smallest of `ancho_max` (default 0.75 x r, law 1), pitch - 0.8 and 2r - 0.2 (2r or more
  opens into a garment slit). With r = 0.9 lines stay 0.6-0.7, so tone comes from pitch, line length and the
  crossing more than from width; with r = 1.4 and a 1.9 pitch they can swell to about 1.
- A line that never reaches 0.6 is dropped; only its tapered tips go below that.

## `D.achurado`

```python
r = D.achurado(L, forma, guias, tono, paso_mm=1.6, ancho_max=None, ancho_min=0.6, cruzado=None,
               punta=True, desde=0.2, hasta=0.7, punta_mm=3.0, alternas=0.2, margen=0.8,
               hueco_min=0.8, contorno_mm=0.9, respetar=True, unir=35.0, largo_min=1.2,
               fase=0.0, res=None)
# r = {'lineas': strokes drawn, 'largo_mm': total length}
```

It cuts hatch lines out of the wine in `L`, as `L.quitar` does (mm, origin at the centre, y down).

| Argument | What it does |
|---|---|
| `forma` | polygon(s) in mm, joined, that hold the lines |
| `guias` | which way the lines run. A number: straight lines at that angle in degrees (0 horizontal, 90 vertical, 45 `\`, -45 `/`). A curve (N x 2) or a list of curves: lines parallel to them; open curves are extended straight. `('anillos', centre[, flatten, turn])`: circles, or ellipses (flatten = height/width, turned `turn` degrees). `('eje', foot, mouth[, bow])`: rings of a turned object, bowed like the front of a hoop (bow = ellipse height/width, 0.25; negative: seen from below), sized by the half-width of `forma` at each height. `('campo', f)` or `f`: `f(X, Y)` returns `phi` or `(phi, eta)` in mm; lines are the level sets of `phi`, `eta` runs along them (used by the crossing) |
| `tono` | `f(x, y)` on numpy arrays in mm, 0 full light to 1 deepest shadow, or a number |
| `desde`, `hasta` | tone where a line appears at `ancho_min`, and where it reaches full width |
| `alternas` | one line in four appears at `desde`, one at `desde + alternas/2`, the rest at `desde + alternas`: the edge of the light frays instead of stopping in a straight front |
| `paso_mm` | pitch |
| `ancho_max`, `ancho_min`, `hueco_min` | widest line (None: 0.75 x `contorno_mm`), thinnest line, wine kept between lines (capped against the real local gap, also where lines crowd) |
| `punta`, `punta_mm` | taper line ends to a point, at most this long (shorter where the tone drops fast) |
| `cruzado` | crossing layer for the deep shadow: a number (the tone where it starts) or `dict(desde=0.6, hasta=0.95, angulo=45, factor=1.25, guias=None, fase=0)`. `angulo` tilts the primary direction; `guias` gives the crossing its own. Its pitch is `factor x paso_mm`. It fades out where it would meet the primary lines under 30° (fully on from 40°) and its strokes are 3 pitches long or more |
| `margen` | distance kept from the edge of `forma` and, with `respetar`, from every edge of ink already on `L` (silhouette, windows, cuts, earlier hatching) |
| `unir` | with `respetar`, a line that meets an ink edge at this angle or more (35°) on a straight stretch runs on and joins the outline (rule 3). At corners, where it runs nearly parallel, or where `forma` ends inside the ink, it stops at `margen`. Only the full-width part touches; tips stay off. `0` or `None`: never joins |
| `contorno_mm` | the ring width r the export will use; caps the widest line |
| `largo_min`, `fase`, `res` | shortest stroke kept; shift of the lines by a fraction of the pitch; grid cells per mm |

Where lines crowd (rim of a turned part, centre of rings) they thin and every 2nd or 4th line carries on.
Where a line turns sharply (U-turn on a ridge, V where two faces meet) it is cut and each side tapers into the
corner.

One call per part (cup, knot, foot), back to front, before painting nearer parts (`drawing-rules.md`
section 4). Put the crossing in the same call with `cruzado`. A second call on the same part with
`respetar=True` treats the first layer's lines as edges: it crosses them where it meets them at `unir` or more
and stops short where they run nearly parallel.

**Rounded forms need a `'campo'` guide**; straight lines on a ball are wallpaper (rule 1).

- Ball or orb: parallels round an axis. With `n(x, y)` the sphere's unit normal, `phi = R * arccos(n . axis)`.
  An axis halfway between the light and the viewer makes the lines on the lit side end as crescents.
- Cushion (heart, pommel): make a height `z(x, y)` from the distance to the outline, blur it, and use
  `phi = x*dx + y*dy - c*z` (c about 0.8): straight lines that bow over the bulge (cross-contour). Crossing:
  meridians, `('campo', lambda X, Y: 40 * X / halfwidth(Y))`, with the half-width kept above a floor (about
  14 on an 80 mm heart) so they do not bunch at the point.

## Rules

1. **Lines follow the form.** One system per surface; think how the thing was made (turned, sawn, forged).

   | Form | Primary lines | Crossing (backs only) |
   |---|---|---|
   | Round bar: grip, nail shank | rings across the axis, bowed with it | gentle helix, wider pitch |
   | Flat plate: blade, cross arm | along the long edge; a blade's shadow half from the ridge | 30-60°, in shadow |
   | Ball, orb | parallels round an axis tilted to the light | meridians, or the same lines tilted |
   | Cushion: heart, pommel | cross-contour over the bulge | meridians |
   | Band or ribbon | along it, across at turned-back parts, darkest at the fold | none |
   | Halo, monstrance sun | concentric rings or radial lines | none |
   | Flame | along the flow; edges dark, core clean | none |
   | Petal, leaf | along the veins; leaf halves from the midrib as a chevron | deep folds only |
   | Ground, background panel | horizontal; a panel darkest at the top | ground: cast shadow only |

2. **Mostly clean wine: two layers.** Primary from tone 0.15-0.2 (absent in full light) to full width near 0.7:
   it describes the form. Crossing from 0.55-0.6 to 0.95, on the turning edge and shadow side, only on large
   pieces (backs) and only where the wine diamonds left are 0.8 or more both ways (pitch - width >= 0.8 for
   each set). A third layer rarely fits: tighten the crossing pitch there instead. Chest, sleeve and hood
   pieces: primary only, a few lines against the shadow edge, or none.
3. **Taper toward the light.** A line starts at the shadow-side edge or line (law 4; `unir` joins it there)
   and runs until its tone drops under the threshold, ending in a short point. Uneven lengths soften the edge
   of the light; no blunt end on a lit surface.
4. **Shadows never close.** 0.8 of wine between lines everywhere, also where lines crowd inside a curve: the
   width is capped against the local gap, not the nominal pitch.
5. **Cross at an angle.** 30-60° to the primary, pitch 15-30 % wider. 90° at equal pitch reads as a grid or
   brickwork, a shallow angle at equal pitch as rope, two fine sets at nearly one angle as moiré.
6. **One pitch family** per piece (e.g. 1.4 on surfaces, 1.6-1.8 for crossing and ground).
7. **Aura.** A hatched background (ground, rays, panel) stops short of the subject, following the subject's own
   outline: its wine 2r + 1.5 or more away (3.3 with r = 0.9) for a garment band, or, inside one wine mass,
   cuts stopping 1.5-3 short. Backgrounds fade by lines tapering out (tone x a smooth falloff), not a hard stop.

## Anti-patterns

- **Grey everywhere**: lines on the lit side, the form loses its light. Raise `desde`.
- **Wallpaper**: straight lines in one direction over every surface, curved or flat. Rule 1.
- **Floating shadow**: lines stopping just short of the outline they shade from. Keep `respetar=True` and
  `unir`, and draw that outline before hatching.
- **Grid, rope, moiré** (rule 5); **closed shadow** (rule 4).
- **Hatch through a nearer part**: cut after the front part was painted. Clip to the part, back to front.
- **Striped beads**: tiny parts (thorns, nail heads, balls under ~5 mm) hatched. Leave them clean or one line.

Then `critique-loop.md`: value map, thin-parts map, close-ups of the darkest crossing, the tapers and the
places where lines join an outline.
