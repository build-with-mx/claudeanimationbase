# Drawing rules for print graphics

Adapted for printed garments from buk's old-school design rules, delivery checklist and lettering notes
(github.com/nicolasmondain/buk, (c) 2026 Nicolas Mondain, MIT: `../LICENSE-buk.txt`). Tattoo terms are
translated: needle -> ink and screen, skin -> fabric, black fill -> dark ink. **Every number is a starting
point** for print on cotton at real size, calibrated on this repo's Reliq pieces and common screen/DTF
limits: confirm it with the printer's test print and update it here. They apply to new graphics and to changes
the user asks for: an approved piece that breaks a number stays as it is unless the user decides otherwise.

A garment graphic must read from across the street (back print at 4-5 m, chest mark at 1-2 m) and survive
printing and washing. Everything below follows from that. The line's `ESTILO.md` (stroke, inks, iconography)
comes first; these rules measure it.

## 1. Start from a real reference

- Draw from the user's sketch or photo, or from a public-domain/CC0 source the user approves (an old
  engraving, woodcut, holy card or ex-voto from an open-access collection such as Smithsonian Open Access,
  The Met or Rijksmuseum). Write the source and its licence in the piece's docstring.
- Never from another brand's graphic, a band's art or a living artist's work (tattoo flash included), and
  never "in the style of" a living artist. See `ip-and-restricted.md`.
- Read the reference for structure: proportions, the cue that makes the subject recognisable, what overlaps
  what. Put the proportions at the top of the script as named constants in mm (as `clavos.py` does with
  `LADO`, `LIM`, `C`, `ANG`), so a fix is a number change.
- The user's drawing as the source: `vectorizing-sketches.md`.

## 2. Five laws

1. **The outer outline is the heaviest line.** The dark ring (`contorno_mm`) is closed and continuous around
   the whole silhouette. The line sets its width: 0.9 mm on every Reliq piece, the 30 x 38 cm backs included
   (`ESTILO.md`, `comun.py`); 1.4 mm on the ~20 cm standalone crosses (`comun_cruces.py`). Never under
   0.9 mm; a new line may go up to 1.4 mm on large, simple masses. Inner dark lines run from 0.5 mm to about
   0.75 x the ring. When an inner line is as heavy as the ring, the silhouette stops leading.
2. **Few strong parts.** One subject plus at most two supporting elements (heart + swords + rays; cross +
   crown). A detail that must be read (counter, eye, facet window, drop) is at least 2 mm at print size;
   smaller, remove it or let it be texture. Spikes and hairs are texture: they never carry the silhouette.
3. **Ink balance.** Dark ink (ring + inner dark lines) is 25-40 % of the inked area; the critique snippet
   prints it. Measured on the Reliq pieces: 24-35 % for most; 40-52 % for the dense ones (pierced and rayed
   crosses, `clavos`, the all-over pattern), which read heavier.
   Above ~45 % the wine chokes and the piece becomes a dark blot on grey; under ~20 % the ring is too thin to
   hold. On a dense piece over 40 %, tell the user the number instead of reworking it on your own. The
   subject is the biggest wine mass; supporting parts (rays, hatching, texture) are thinner.
4. **Shade with lines, never gradients.** Two spot inks: no gradients, no opacity. Shade like an engraving:
   dark hatch lines cut into the wine that start from an edge or line on the shadow side, densest against it,
   tapering away. One side of a line only; never a patch that touches no line. Line direction per form,
   tone layers, crossing and pitch: `engraving-and-hatching.md`.
   Halftones only if the printer asks (screen 45-65 lpi); the toolkit does not make them.
5. **Light is negative space.** A highlight is a window cut out of the wine (`L.quitar`) that shows the
   garment, never a lighter ink or lower opacity: 2-6 small commas or slivers that follow the form (blade
   edge, drop, curve of the heart), all on the light side (top left by convention). On a black garment a
   window shows black, so highlights turn into holes: see "Collections, dark garments, proofs" in `SKILL.md`.

## 3. Sizes at print size

| Element | Minimum | Why |
|---|---|---|
| Outer dark ring | 0.9 mm (up to 1.4 mm, as the line sets it) | thinner breaks up on the knit |
| Inner dark line | 0.5 mm printed (draw the cut 0.6 mm), at most ~0.75 x ring | must stay finer than the ring |
| Free wine line or wine strip | 0.6 mm (1 mm for DTG) | `ESTILO.md`, `SKILL.md` section 4 |
| Wine between two dark lines | 0.8 mm | screen printers overlap (trap) the dark onto the wine 0.1-0.3 mm per side; ask |
| Open garment between two inked parts | 0.8 mm | ink spreads on cotton: gaps fill before lines vanish |
| Window or highlight that must read as a shape | 1.5 mm across, after the ring | smaller reads as a scratch |
| Detail that must be read | 2 mm | |
| Loose island (dot, drop, speck) | 1 mm across, or attach it | small DTF islands peel; screens lose them |
| Spike | base 0.4 mm; tip may taper to 0 if attached | `ESTILO.md` |
| Embroidery version | spikes 1.5 mm, text 5 mm | `SKILL.md` section 4 |

**How a cut behaves in this toolkit.** `exportar(contorno_mm=r)` fills with dark every gap narrower than 2r.
A cut of width g (a line removed with `L.quitar`, or the `margen` left around a part) becomes:
- g < 2r: a solid dark line g wide (inner lines, hatching, the gap around a crossing part);
- 2r <= g < 2r + 0.8 mm: a garment slit under 0.8 mm between two dark lines. Avoid: it clogs or reads as a fault;
- 2r + 0.8 <= g < 2r + 1.5 mm: a thin light line between two dark ones;
- g >= 2r + 1.5 mm: a window of garment edged with dark (highlights, open counters).
With r = 0.9 mm: cuts up to 1.7 mm become dark lines; windows start at 3.3 mm. Measured: a 2.6 mm cut
leaves 0.76 mm of garment, a 3.3 mm cut 1.44 mm; a 0.5 mm cut comes out 0.42 mm in the 300 dpi PNG, so draw
the finest cuts at 0.6 mm.

## 4. Construction

- Build symmetric subjects (cross, sacred heart, crossed swords, monstrance rays, crown) as one half and
  mirror it with `D.simetrico()` / `D.espejo()` about x = 0; turn radial parts with `D.rotar()` in a loop.
  Break the exactness only in texture (spikes, drips, roughness, fixed seed). The silhouette and the main
  masses stay mirrored: the eye catches 1-2 mm of asymmetry at the axis.
- Asymmetric subjects get a deliberate off-centre weight; symmetry for no reason is a defect.
- Order: silhouette, then inner lines, then shading, then texture. Every inner line describes a form (edge,
  fold, blade ridge, petal); a decorative one goes.
- Draw back to front. Before painting each part, cut a gap around it (`L.quitar(part, margen=...)`, under 2r)
  so the ring turns the gap into a dark separation line. Braids and crowns alternate over and under.
- Keep all ink inside a limit with a margin from the canvas edge (like `LIM` in `clavos.py`), ring included.
- All-over patterns: draw the module with margin plus offset copies, crop the exact module with
  `exportar(recorte=...)` and tile it with `D.hoja_repetida`.

## 5. Lettering and banners

- Text comes from the user, 1-3 words; never guess or invent words. One lettering style per piece and per drop.
- Capitals or the house blackletter (the RELIQ stroke); no thin script, no small lowercase.
- Cap height at least 7 mm for secondary text (a date, a small word) with strokes of 0.8 mm; blackletter and spiky
  letters 12 mm or more, so the counters stay 2 mm. The main word as big as the composition allows.
- Generous spacing. Letters closer than 2r share one outline (fine for a word block such as RELIQ), but the
  counters and the cuts between letters must stay open; tight letters fuse when printed.
- On a wine banner, cut the letters as dark lines (strokes 0.6 mm to just under 2r, the ring fills them;
  letters are content and may be as heavy as the ring). Letters that show the garment need strokes of
  2r + 0.8 mm or more: large letters only.
- No drop shadows for now: the exporter makes dark only as the ring and as cuts narrower than 2r, so a wide
  dark shadow cannot be drawn and a thin offset one reads as a misprint.
- A banner wraps the subject (in front of or behind it, a fold at each end), not beside it. Banner height
  at least 2 x cap height; at least one cap height free at each end; letters 1.5 mm or more from the banner
  edges; text follows the curve. Few folds, each 3 mm or wider.
- Fonts only with a licence that allows commercial use on products, checked before use; deliver as outlines.
- Typical mistakes: letters too small or thin, text too long for the banner, letters touching the banner
  edge, a shadow doubling the line, mixed lettering styles.

## 6. What we don't do

Gradients or opacity; thin outlines everywhere; details under 2 mm that must be read; photographic
perspective; colours other than the two inks; tiny script; more than three elements in one graphic.
Iconography limits: the line's `ESTILO.md` and `ip-and-restricted.md`.

## 7. Last look

What can you remove without losing the subject? Remove it. Then run `critique-loop.md`.
