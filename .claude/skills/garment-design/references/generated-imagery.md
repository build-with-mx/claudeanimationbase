# Generated imagery: from an image model to a one-ink print

Adapted from zstvns' design-skills `art-direction` (github.com/zstvns/design-skills, commit 9aec6c8:
SKILL.md steps 2-8, `references/style-specs.md` "Illustration" and "The Style Test",
`references/imagery-slop.md`, `references/generation.md` "The primer" and "Edit before you regenerate",
`references/node-generators.md` "Spend like it's the client's money", and the raster check in
`logo-design/references/generative-tooling.md`; (c) 2026 Zach Stevens, MIT: `../LICENSE-zstvns-design-skills.txt`)
and from Win-Hao's `vintage-plate` (github.com/Win-Hao/vintage-plate, commit 3db4283: the subject brief and
repair table of SKILL.md and `references/prompt-recipe.md`; (c) 2026 Win-Hao, MIT: `../LICENSE-vintage-plate.txt`).
Rewritten for one-ink screen print and DTF; every size comes from `drawing-rules.md` and
`engraving-and-hatching.md`. **Every number is a starting point**: confirm it with a print test.

Use this file when a subject is beyond what the toolkit draws well (a skull, a statue with drapery, hands, a
face, a dragon) and the user has chosen the image-model route, or when the user brings a generated image. The
other route for those subjects is a CC0 3D model lit in Blender and shaded with `D.achurado`; say both exist
and let the user choose.

## 1. Rules that don't bend

- **The user decides** the theme, the subject and the look. Propose the plan (subject, model, number of
  images, cost) and wait for a yes. **Every generation run spends credits**: read the balance and the cost
  estimate first (read-only calls), quote it, run small (2-4 images), judge, then scale. Out of credits means
  stop: do not retry and do not switch tools without asking.
- **No brand name, logo or lettering inside a generated image.** Generators garble letters, and a baked-in
  mark can't be reused. Lettering is set in vector (house stroke or a font whose licence allows products).
  Only for a mockup may a model place finished artwork onto a garment photo; then check every letter and the
  mark against the files and label the mockup as a concept made with AI.
- **Original art only** (`ip-and-restricted.md`, `drawing-rules.md` section 1). References are the user's own
  sketches and photos or public-domain/CC0 works. Never another brand's graphic, a band's art, a tattoo flash
  or any living artist's piece, and never "in the style of" a living artist: describe the qualities, or name
  the historic technique ("a 16th-century burin engraving", "a 19th-century wood engraving").
  Image-to-image from a protected piece is still copying; restyling or tracing does not launder it.
- **Search for references generically**: describe the visual quality ("engraved skull, hard side light,
  cross-hatching"), never the brand name or anything private.
- **Record every image**: tool, model, prompt, date, cost, the references attached and their licences, and
  that it is AI-made. Keep the original download. Check the tool's commercial-use terms on the day you use it.

## 2. Write the style spec once (per line or drop)

A spec two people could follow separately and get images that look like siblings. Fill every field or write
"n/a because...". Start from the line's `ESTILO.md`.

| Field | What to fix |
|---|---|
| Technique | The print process, named first: burin engraving, wood engraving, woodcut, linocut, scratchboard |
| Line | Contour heavier than inner lines; inner lines swell and taper; one line family |
| Tone | Made only of separate lines: parallel hatching that follows the form, crossing only in the deepest shadow. No stipple (dots under 1 mm close in screen print and peel in DTF), no wash, no grey |
| Light | One hard key from the top left (law 5); deep shadow held as solid ink; highlights left as blank ground |
| Ink and ground | One flat black ink on plain white. No paper texture, foxing or distress: wear comes later from our own distress step, the same across the drop |
| Composition | One subject (plus at most two supporting elements) isolated on blank ground, 12 % margin or more on every side, silhouette readable at 2 cm |
| Figures | Proportions, how much of a face or hand is drawn, eyes open or closed, expression |
| Detail floor | The smallest print size this subject will have, and what drops out below 2 mm there |
| Never | Your list, e.g.: soft gradient shading, glow, photographic depth of field, 90° grid hatching, border or frame, signature, letters, modern objects, a second colour |

Before writing it, show the user 4-6 public-domain references per subject type, each captioned with the one
quality it contributes ("the light", "the hatching on the drapery"), plus one **near-miss** with why it is
close but wrong. Mark each `reference only` or `usable (licence)`. Rewrite the spec from what the user
picked; the near-miss becomes the first line of the never list.

## 3. The prompt

One fixed **style block**, reused word for word for every image of the set; only the subject lines change.
Order (the order models weigh it):

1. Print process and era, in a few words.
2. Subject brief: **subject** (what and its pose) / **keep** (the features that make it this one: the crack
   across the brow, the hands clasped, the veil over the left eye) / **drop** (everything in a reference photo
   that must go) / **support** (what it rests on, or nothing). Specific "keep" lines stop the model drifting
   to a generic skull or a generic saint.
3. Line and tone, light, ink and ground, composition and margin: from the spec.
4. Exclusions, phrased as what is there ("plain white ground, every tone made of separate engraved lines")
   more than as "no ...". **Say the most common failure twice** (background creeping back, grey shading),
   once in the style block and once after the subject.
5. Always: no text, letters, numbers, signature or watermark.

Attach 2-3 approved anchors (section 4) as style references and say what to take from them: "only their line
work, light and ink, not their subject". A model's SVG mode may not accept references; generate the raster
with anchors instead.

**Size before style.** Hatching from a model is usually finer than print allows. The toolkit needs at least
4 px per mm of print width (better 8): a 30 cm back needs 1200 px across, better 2400, so generate at the
largest size the model offers; upscaling smooths edges but invents no detail. At the 1.4-1.8 mm pitch of
`engraving-and-hatching.md` a subject 26 cm wide holds at most about 160 hatch lines across. Asking for a
coarser technique (woodcut, bold engraving) helps, but measure the result (section 6); do not trust a number
written in the prompt.

## 4. Test the style before producing

A spec is a guess until it meets subjects it wasn't written for. Make one **test sheet** with the same style
block and only the subject changing: an object (skull), **hands**, **a face in three-quarter view**, a statue
with drapery (folds), a creature, a symmetric subject (cross or sacred heart: symmetry drift shows at once),
and one tile at chest size (8-10 cm) to test the detail floor. Hands and faces are where a style breaks.

- **Run it twice.** If the two sheets are not siblings, name the field that drifted (line weight, pitch, light
  side, amount of black) and tighten it in the spec. Quote the cost of both runs first.
- **Judge it in place**: each tile thresholded to one ink, on the grey and black garment colours, at 2 cm and
  at real size, next to the references the user picked. Approve the style on the sheet, not on the spec.
- The best 3-6 tiles become the **anchors**, attached to every later request. They keep image 40 looking like
  image 1. Store them with the line's sources and their manifest lines.

## 5. Review every image

Nothing goes further unreviewed. Look at each image at full size and zoomed into hands and faces, then
**list what you find** ("looks fine" is not a review) and give one verdict: **approve**, **edit** (with the
exact edit), **re-prompt** (what changes in the prompt and why) or **reject**.

1. **Generation faults**: wrong finger or joint count, fused teeth, mismatched eyes, parts melting into each
   other, a background element repeating, two light directions, letter-like marks or a pseudo-signature.
2. **The generated look**: grey wash or soft gradient where lines should be; glow; everything drawn with the
   same polish so nothing leads; hatching that ignores the form (wallpaper); dead-centre symmetry nobody asked
   for; too clean and plastic.
3. **Off-spec**: light from the wrong side, a second line weight, stipple, a second colour, a frame, paper
   texture, anything on the never list (check each item).
4. **Likeness**: a known character, a real person, a brand mark, a recognisable existing artwork or tattoo
   (`ip-and-restricted.md`, "Checking generated images").
5. **Set test**: next to the anchors and the approved pieces, is it a sibling? A good image that breaks the
   set is a reject.

**Edit before you regenerate.** When an image is 80 % right, name what to keep and the one thing to change
("keep everything; open the clasped hands so all ten fingers show"); with a mask where the tool has one.
One change per edit; three edits without converging means the prompt is fighting the spec: fix the prompt.

| Symptom | Fix |
|---|---|
| Painted or grey shading, no lines | Add: "every tone is made of separate engraved lines following the form; no wash, no grey, no gradient" |
| Hatching too fine for the print size | A coarser technique word, the subject larger in the frame, or rebuild the shading with `D.achurado` (section 6) |
| Background, ground or sky came back | Repeat "isolated on plain white, no scene" in the style block and after the subject |
| Subject turned generic | Make "keep" more specific; attach the user's own sketch as the first reference |
| Garbled letters | Never fix by prompting text: remove them; lettering is set in vector |
| Subject touching the edges | "At least 12 % blank margin on every side" |

At most two repair rounds per image, one change per round, review again after each.

## 6. From approved image to print vector

- **Is it really vector?** Open any "SVG" a model returns: an `<image href="data:...">` inside means pixels in
  a wrapper. Treat it as a raster.
- Turn it into a mask at print size and follow `vectorizing-sketches.md` (**exact trace** if the image is the
  print, **clean redraw** if it only gives structure). Then run the thin-parts map of `critique-loop.md`:
  dark lines under 0.5 mm and gaps under 0.8 mm light up.
- **When the model's hatching fails the map** (the usual case at chest size): keep its silhouette and contour
  lines, and rebuild the shading with `D.achurado`. Its blurred luminance makes the `tono`; draw the part
  shapes and pick each part's guides by the table in `engraving-and-hatching.md` rule 1. Pitch, tapers and
  minimums are then exact and the result is true vector.

  ```python
  # imports as in vectorizing-sketches.md section 5; approved image cropped to the canvas proportions;
  # ANCHO_MM x ALTO_MM = the D.Lienzo size
  g = Image.open(APROBADA).convert('L').resize((round(ANCHO_MM * 4), round(ALTO_MM * 4)), Image.LANCZOS)
  g = np.asarray(g.filter(ImageFilter.GaussianBlur(6)), float) / 255     # 4 px/mm, blur ~1.5 mm
  def tono(x, y):                                  # mm, origin at the centre, y down, like L
      i = np.clip(((np.asarray(y) + ALTO_MM / 2) * 4).astype(int), 0, g.shape[0] - 1)
      j = np.clip(((np.asarray(x) + ANCHO_MM / 2) * 4).astype(int), 0, g.shape[1] - 1)
      return 1 - g[i, j]                            # 0 light, 1 deepest shadow
  ```

- Then `drawing-rules.md` (ring, ink balance, sizes) and the full `critique-loop.md`. In the piece's
  docstring, write the tool, model, prompt, date, the anchors and every reference with its licence.
- Tell the user plainly which pieces started from an image model.
