---
name: garment-design
description: Design streetwear garments and print-ready graphics (oversize and vintage tees, hoodies, crewnecks) for this project's clothing brand. Covers the garment spec (fit, fabric weight, wash), the graphic (placement, size, colour count, distressing), the print method (screen print, DTG, DTF, embroidery, puff), print-ready file rules, a tech sheet per design, and an IP check. Use when the user asks for a shirt/hoodie design, a drop or collection, a graphic or print, mockup briefs, a tech pack, size chart, "estampado", "diseño de playera", "sudadera", "ficha técnica", or which print method to use. Also the drawing standard and critique loop for the artwork, and turning the user's sketch into print vector ("vectorizar boceto").
---

# Garment design (streetwear: oversize + vintage)

Written for this project. Adapted parts (MIT, each notice next to this file): `references/design-language.md`
and `references/ip-and-restricted.md` from Xelent Product Studio (`LICENSE`); `references/drawing-rules.md` and
`references/critique-loop.md` from buk (`LICENSE-buk.txt`) and svg-skills (`LICENSE-svg-skills.txt`);
`references/vectorizing-sketches.md` from svg-skills; `references/engraving-and-hatching.md` from bumicodes'
draw-beautiful (github.com/bumicodes/draw-beautiful, `LICENSE-draw-beautiful.txt`); section 7 from rebuildup's
design-skills `merch-graphic` (github.com/rebuildup/design-skills, `LICENSE-design-skills.txt`);
`references/generated-imagery.md` from zstvns' design-skills `art-direction`
(github.com/zstvns/design-skills, `LICENSE-zstvns-design-skills.txt`) and Win-Hao's vintage-plate
(github.com/Win-Hao/vintage-plate, `LICENSE-vintage-plate.txt`). The rest is ours.

Talk to the user in Spanish. They decide the theme and the look; propose, then wait for a yes before producing
final files or spending generation credits.

## 1. Before designing

Read, if they exist: the brand context (`.claude/brand-context.md`), the visual identity brief and the logo files.
Ask only for what is missing:
- Garment(s): tee, hoodie, crewneck, cap… and the base colours available.
- Print method and supplier (print-on-demand such as Printful/Printify, or a local screen printer). The method
  limits the design (see section 4), so settle it first.
- Theme of the drop and how many designs.

## 2. One idea per garment

Read `references/design-language.md` section 2 and the Streetwear part of section 4. In short:
- One loud idea: a big back graphic plus a small front mark (chest 7–10 cm), or one strong front graphic.
- 60/30/10 colour split; three ink colours plus the garment colour is plenty.
- It must read in a 200 px thumbnail.
- Original artwork and type only. Check `references/ip-and-restricted.md` before showing anything: no real band
  names, car or sports logos, cartoon characters, celebrity faces or other brands.

## 3. Garment spec (oversize / vintage)

State these for every product; they are selling points:
- **Fit**: boxy, dropped shoulder, wide body, slightly cropped or regular length. Give a size chart from the real
  blank the supplier uses; never invent one. Typical oversize tee, size M, as a sanity check only: body width
  58–62 cm, length 70–74 cm.
- **Fabric**: heavyweight cotton. Tees 220–300 gsm; hoodies 350–450 gsm. Say the gsm.
- **Finish**: garment-dyed, acid or stone wash, faded black, vintage cream. Wide or ribbed collar.

## 4. Print method decides the artwork

| Method | Use it for | Artwork rules |
|---|---|---|
| Screen print | runs of ~24+ per design, best vintage look, cracked/plastisol, puff | spot colours only (each is a screen, cost rises per colour); gradients as halftones (45–65 lpi); white underbase on dark garments; one vector or 300 dpi file per colour |
| DTG | print-on-demand, short runs, full colour | 300 dpi PNG at print size, transparent background; no semi-transparent pixels (they print as muddy dots, especially on dark shirts); avoid thin lines under 1 mm |
| DTF | full colour on any fabric, short runs | same file rules as DTG; large solid areas feel like a film, so break them up with texture |
| Embroidery / puff | small front marks, logos | no text under 5 mm, no hairlines; simplify to flat shapes |

**Vintage distressing:** make wear and cracks by knocking holes out of the artwork (fully transparent pixels or
removed vector areas), never by lowering opacity. Keep the texture consistent across a drop.

## 5. Print-ready files

For each design deliver:
- Artwork at real print size: back up to ~30×40 cm (check the supplier's print area), front chest 8–10 cm wide.
- PNG at 300 dpi with transparency (DTG/DTF) or SVG/vector with one layer per ink (screen print).
- Colour codes for each ink (hex for screen; Pantone if the printer asks).
- A mockup on the real garment colour for approval and for the store.

Check the files yourself: open the PNG and look at it; confirm the size in pixels = cm ÷ 2.54 × 300. Then run
the critique loop (section 6). Steps the user repeats in Illustrator (spot swatches, recolour to wine, 300 ppi
PNG per artboard): scripts in `marca/linea/herramientas/illustrator/`, rules in the `adobe-illustrator-scripting`
skill's `references/this-project.md`.

## 6. Drawing standard and critique

For graphics drawn with `marca/linea/herramientas/graficos/`, after the line's `ESTILO.md`:
- `references/drawing-rules.md`: before drawing or changing a graphic. Measurable rules: heaviest outline,
  minimum line and gap sizes, ink balance, highlights as cut-outs, symmetric construction, lettering, references.
- `references/critique-loop.md`: on every graphic before showing it. Four views, order of checks, named
  defects and fixes, when to stop.
- `references/engraving-and-hatching.md`: before shading with hatch lines (`D.achurado`). Its arguments, line
  direction per form, two tone layers, crossing angle and pitch, tapers, joining the outline, aura, in mm with
  our minimums.
- `references/vectorizing-sketches.md`: when the user hands over a sketch, photo or PNG to turn into vector
  (a flat-colour PNG in our inks: `D.vectorizar_png`, see `ESTILO.md`).
- `references/generated-imagery.md`: when a subject is beyond code-drawn art (skull, statue, hands, face,
  dragon) and the user chooses an image model, or brings a generated image. Rules (ask before each run, no
  lettering or logo in the image, original references only), the style spec, the prompt, the test sheet with
  hands and faces, one verdict per image, and the path to print vector (shading rebuilt with `D.achurado`).

## 7. Collections, dark garments, proofs

- A collection is a family, not clones: per garment note what stays (brand, drop), what changes (for that
  product, placement or method) and why. Place on the body (seams, zip, pockets, hood), not on the artboard.
- A dark garment is not an inverted colourway: on black the near-black ring vanishes and wine without
  underbase prints dull. Plan the underbase (white screen, or DTF's white layer), heavier strokes, fewer fine
  details, and ask the user whether the ring changes colour or goes. Check `-fondo2.png` and the black value map.
- If the print method loses a recognition cue, redesign the detail or change method, and say so.
- A mockup is not a physical proof: ask for a printed sample on the real garment before production, and say
  when only a mockup was checked.

## 8. Tech sheet (one per design)

```
Design: <name>          Drop: <name>          Garment: <blank + supplier>
Colours (garment): ...  Sizes: ...            Fabric: <gsm, composition, wash>
Front: <graphic, width cm, distance from collar cm, method, inks>
Back:  <graphic, width cm, distance from collar cm, method, inks>
Other: <sleeve mark, neck label, hem tag>
Files: <file names>     Price: <cost, suggested retail, margin>
```

## 9. Ads note

Meta and TikTok often reject ads with profanity, even partly masked. The brand is now RELIQ, which is clean, so
its name and mark can go in ads; keep profanity out of any graphic meant for ad creatives.
