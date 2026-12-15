---
name: garment-3d
description: Turn a garment of this project's clothing brand into a real 3D model - a sewing pattern drafted and draped on a body with formfabric's cloth simulation, textured with the approved print, photographed with studio lighting in Blender, then delivered as product photos, a turntable video, a presentation sheet, an interactive HTML viewer and a GLB file. Use when the user asks for a garment "en 3D", "modelo 3D", "versión 3D", "visor 3D", "girar la prenda", "fotos de estudio", "render", a turntable, a GLB, or wants to see how a design drapes on a body. Not for flat mockups or print files (use garment-design) and not for image generation.
---

# Garment in 3D (formfabric + Blender + our own scripts)

Ours, written for this project. Talk to the user in Spanish and in plain words. The scripts live in
`marca/linea/herramientas/prenda3d/` and its `LEEME.md` has every command; this file is the method and the
traps. The first garment made this way is `marca/linea/reliq-termica/3d/`: open its photos before starting a
new one, so the new one is at least that good.

## What it is and what it is not

- It is a pattern (flat panels in millimetres) sewn and draped by a physics simulation on a standard body,
  then textured and rendered. Shape, folds and fall are simulated, not drawn. The collar (and the cuffs,
  when the garment has them) are real sewn panels.
- It is not a factory file. Measures are proposals until a physical sample exists, and a print mapped from a
  concept image is approximate. Say so every time you deliver one.
- The print comes from artwork the user already approved. Never invent a new graphic here, and ask before
  spending image credits to make one.

## Before starting

1. The cloth engine: `python3 marca/linea/herramientas/prenda3d/ffenv.py` must not complain. If the engine
   file is missing it has to be compiled from the formfabric repository (`build-with-mx/formfabric`, added
   to the session with the user's permission). Compiling downloads the Rust toolchain: **ask the user first**.
2. Blender for the studio photos: `.herramientas/blender/venv/bin/python -c "import bpy"`. If it is missing,
   installing it is a 1 GB `pip install bpy==4.5.17` into its own venv (commands in the `LEEME.md`):
   **ask the user first**. A cloud session loses it when it ends. Without Blender, `entrega.sh` still
   works and takes its pictures from the web viewer, which looks flatter; say which one was used.
3. The artwork: one straight-on front photo and one back photo of the garment laid flat or on a mannequin,
   sleeves visible. If there is only a concept image, the texture is rebuilt from it (step 3).
4. The measures, from `marca/linea/especificaciones.md`.

## The five steps

1. **Pattern, drape and pose** - `prenda.py <mesh_mm> <frames> <folder> [key=value]`. Eight panels as point
   lists (front, back, two sleeves, collar rib front and back, two cuffs); with `CUFF=0 SE=<mouth contour>`
   there are six: no cuffs, each sleeve one piece of length `SL` down to its own hem; seams listed pair by pair;
   `sew_check` must report no mismatch before simulating. The cloth first settles with the arms away from
   the body, then the arms come down in small steps with the cloth following. Before simulating it repairs
   the placement of the back panel (see the traps). Test at 22 mm mesh, finish at 14 mm with 150 frames
   (6 to 7 min).
   **Another size or another body:** `confeccion/a_3d.py <medidas.json>` prints the pattern keys from the
   garment's measure sheet; `cuerpo=alto:…,pecho:…,cintura:…,cadera:…,hombros:…,brazo:…` (mm, joint to joint
   for shoulders and arm) resizes the mannequin. Check the placement first with `solo=colocar` (8 s: the
   crossed-triangle count must end at 0, otherwise change the mesh spacing by 1 mm), then run at 16 mm with
   `pdf=22`. A person's body measures go on the command line only, never into a file: the repository is public.
   **Heavy fabric and lining:** `gsm=320` simulates a 320 g/m² body fabric and `forro=170` a lined front (one
   heavier, stiffer layer: an approximation; the back-neck facing is not simulated).
2. **Check before texturing** - `revisar_sim.py <folder> [map.png]` must end in `BIEN`: no row of the front
   or back where the cloth doubles back on itself, cuffs facing outwards (without cuffs: the last 60 mm of
   each sleeve facing outwards and its edge level). It also prints how far from the wrist each sleeve edge
   ended, in mm along the forearm (+ = on the hand). Then `prev.py <obj> <png>` draws
   four flat-shaded views: hem level, sleeves reach the wrist, nothing caught between the legs or under the
   arms, seam gap under 1 mm in the log. A flat preview hides shallow folds: before a full photo set, render
   the back once with `estudio.py … --prueba --tomas espalda`.
3. **Texture, in layers** - `estampado.py` builds the texture as a design, not as a pasted photo:
   a new clean fabric (washed black, worn at seams and edges) -> the ink separated from each photo ->
   smoke carried on past what the photos show (body sides, round to the back, round the sleeves) ->
   construction (rib on the collar and cuff panels, exposed seams, twin-needle hems - the bottom and, without
   cuffs, each sleeve end - and the woven label). It also
   writes a "material map": height of ribs, seams and stitches, and where the waffle knit applies. The
   photo coordinates in `fotos_reliq.py` are measured by hand for each new pair of photos.
4. **Mesh, viewer and GLB** - `hacer.sh` runs the texture, subdivides and welds the mesh, gives it
   thickness, exports the posed mannequin, and writes `visor.html` (one file, works offline and on a phone)
   and `prenda.glb` (with a normal map for the relief).
5. **Studio photos, video and sheet** - `entrega.sh <sim> <out> <hoja.json>` renders the stills and the
   turntable frames with `estudio.py` (Blender, Cycles) and builds `giro.mp4` and a designed presentation
   sheet (`hoja.tpl.html`; its texts, palette, measures and photo choice come from the garment's
   `hoja.json`). On 4 CPU cores this is about 40 minutes of stills and 40 of turntable: run it in the
   background, and test framing and light first with `estudio.py … --prueba --lado 640 --muestras 32`
   (20 seconds a picture). Look at every image at full size before sending anything.

## What makes it look designed instead of pasted

- Separate the ink from the photo. Estimate the fabric tone of the photo locally and carry only the
  difference onto the new fabric; then the photo's own wrinkles and uneven light stay behind.
  Brightness alone cannot tell faint smoke from a lit fold: also use hue (the photographed fabric is
  bluish, ink is neutral or warm) and keep only what lies near clearly inked pixels.
- Blur the photo slightly first so its own knit grid is gone, and let the renderer draw one waffle knit
  over fabric and print alike (bump plus darker pits). Two grids on top of each other look broken. Keep
  the waffle subtle: 3.2 mm cells, low contrast, the grid slightly wavy, or it reads as a mosaic.
- Photograph it like a product: a seamless backdrop, one large soft key light, weak fill, two rim strips
  to draw the edge of a black garment, an 85 mm lens. Turn the garment, never the camera, so the light is
  the same in every shot.
- Show it both ways: on a headless mannequin (fit and scale) and "ghost" without it (the online-shop
  look, and the only view where the inside neck label shows).
- One sheet with a palette, construction notes and measures says "design" more than ten loose renders.
- Wordmarks and logos: trace them clean with `rotulo.py` (silhouette plus a full-size `.svg` for whoever
  prints or embroiders) instead of keeping the blurry concept pixels. Centre them on the artwork's own
  axis, not on the neckline: concept images often have the collar off-centre. State the result in cm from
  the collar seam.
- Embroidery has to read as thread, not paint: `bordado.py` style `realce` gives a cushion relief (up to
  ~2.2 mm) with the thread running along each stroke and a serrated edge; `cruza=True` is a narrow satin
  for small lettering (strokes of 1-3 mm take no foam). In Blender the relief is a separate displaced mesh
  over the fabric (`relieve_bordado`), because a bump in the fabric texture flattens when seen from the
  side; the thread material (`mat_hilo`) needs its anisotropy tangent perpendicular to the thread, since
  Blender stretches the highlight along the tangent. Check it in a close-up take (`detalle-bordado`).
- A machine-embroidery claim (foam, density, column widths, stitch counts) goes in the tech sheet as
  "what the workshop decides with a test", with ranges, never as a promise: the 3D look is the target,
  not a stitch file.

## Traps already paid for

Simulation:

- `sim_step` stops after 20 seconds of wall time per call whatever `frames` says. Loop on the `frames_done`
  it returns, or the garment is delivered half-draped (it looks bunched under the arms).
- `place_defaults()` must run before `place_point_set`.
- 14 mm mesh on every panel. Finer overall never finishes here; finer only on collar and cuffs (10 mm) got
  slower every frame (1 s to 19 s) and ended knotted once the arms moved. Let `malla.py` subdivide afterwards.
- The cloth-body distance the simulation uses is `sim_settings(skin_offset=…)` (`piel=` in `prenda.py`,
  engine default 3 mm). `body_set(skin_offset=…)` only affects where panels are placed: it runs without
  error and changes nothing in the drape. 12 mm makes a 240 mm cuff too tight around the forearm; 8 mm
  gives good cuffs. Settings changed mid-run do apply.
- **Cloth that starts crossed stays crossed.** `place_panel` offsets each panel from the body's outline,
  slice by slice. Over a groove in the body (between the buttocks, the armpit, the groin) that offset folds
  the panel into a Z over itself at frame 0. In the back it never opens: the garment drapes with a loop of
  cloth hidden down the centre back from hip to hem, barely visible in the flat preview and obvious under
  studio light. It looks like a tuck between the mannequin's buttocks and is not: more skin offset, a
  larger placement offset (worse) and `untangle` all leave it there. `prenda.py` repairs the placement
  before simulating (`descruzar`): it finds the triangles flipped against the cloth around them, lays that
  zone flat again between its edges (each point keeps its height), and writes the positions into the
  panel's `place3d.pose` by saving the project, editing `garment.json` and opening it again - no command
  sets them. Only the back is repaired: the crossings of front and sleeves open by themselves during the
  drape (checked), and repairing them too has not been tried with the current defaults. Measured on the
  thermal: 81 flipped triangles in a 20 mm strip up the centre back (hem to 250 mm) plus a pair at each
  back armhole; the repair re-lays a 175 mm wide strip up to 320 mm above the hem (cloth moves 27 mm at
  most) and a patch of about 150 mm beside each armhole (up to 50 mm). Say so when describing the result:
  the starting position of those zones is corrected, their drape is still simulated.
- When a fold will not go away, export frame 0 (`diag=0`) and look there before touching solver settings.
- **The drape is chaotic.** With the arms 25 degrees from the body while the cloth settled (`brazo0=16`),
  eight runs out of ten went unstable: `max_velocity` in the log sticks at 1200 from about frame 100 and
  each frame gets slower (1 s to 19 s). In the two looked into, sleeve and body cloth were knotted in an
  armpit. With the arms 33 degrees away (`brazo0=8`, now the default) and `untangle='normal'` it settled
  cleanly; the same without `untangle`, or from 41 degrees, settled but left the cuffs folded. So a small
  change can still fold a cuff or knot an armpit: run `revisar_sim.py` after every simulation, and try
  another `brazo0` (6 to 10) when it fails.
- Two runs with the same settings give the same result to the last decimal. If a change you made leaves the
  bounding box identical, the change did not reach the solver.
- A rib collar works as two ring-shaped panels cut to the neckline (not a straight strip), sewn 1:1 to the
  body and to each other over the shoulders. What failed: `finish_add(kind='elastic')`, which pulled the
  garment off the shoulders.
- A cuff is a rectangle closed into a tube and sewn to the sleeve end with `sew_segment(…, ratio=sleeve/cuff)`.
  Place it **below** the sleeve mouth. Placed higher, the seam drags its top edge down past its free edge
  and it ends inside out inside the sleeve - and no change of fabric, mesh or seam type fixes that.
- On `lower_arm_*` the `along` value does not start at the elbow: the panel centre lands `260*along - 61` mm
  below it. Measure where a panel really lands before trusting a placement.
- **To move a panel that is already placed, edit its point**: `place_point_set(point=name, …)`. Passing
  `name=` and `volume=` again creates a second point with the same name, `place_panel` keeps using the first,
  and the panel does not move - with no error.
- On `upper_arm_*` a sleeve only answers to `along` below about 0.66; above that the engine leaves it where
  it is (the prototype's 1.12 was already at that stop). `lower_arm_*` is linear, one forearm length per unit.
  `prenda.py` no longer trusts a formula on another body or sleeve length: it reads the placed positions back
  from `place3d.pose` and corrects them until the sleeve mouth sits 3.5 mm before the wrist and the cuff
  starts 5 mm past the mouth, as in the approved prototype (log line `colocación medida`).
- **Another body, cuffs:** on a taller, slimmer mannequin with a sleeve 65 mm longer, cuffs meshed at 15 or
  16 mm came out folded six runs out of six (one of their three triangle rows turns back; the checker says
  67 % facing out) - with the old placement, with the measured one, and with a rib eight times stiffer.
  Meshed at 22 mm (`pdf=22`, two rows) they came out right three runs out of three. The sleeve is longer than
  the arm and pushes the cuff against the hand; a finely meshed cuff crumples before the sleeve does.
- **Sleeve without a cuff (`CUFF=0`):** nothing holds it at the wrist, so it hangs from the armhole to
  wherever its length takes it. It is placed from the top (cap about 40 mm inside where the shoulder seam
  falls) and there is no cuff to calibrate. Measured edge position, mm past the wrist: `SL - 494` on the
  factory mannequin, `SL - 539` on the slim try-on mannequin with 58 cm shoulders. The mannequin's hand is
  open with the thumb spread (contour 147 mm at the wrist, 222 mm three centimetres on, plus `2*pi*piel`), so
  a 260 mm sleeve mouth that lands on the base of the hand jams there and the sleeve end telescopes or sits
  crooked: 510 mm on the factory mannequin (right sleeve 87 % facing out; `piel=5` did not help), 550 mm on
  the slim one (one edge 15 mm lower than the other). What works is cutting the sleeve so that its edge ends
  at the mannequin's wrist (495 and 540 mm). `revisar_sim.py` reports the edge position and flags an edge
  that is more than 20 mm out of level (a free-hanging one is 4 to 6 mm). This is a limit of the mannequin,
  not of the garment - a relaxed human hand passes - so say that when a longer sleeve cannot be shown.
- Placement crossings depend on mesh spacing: on that body they cleared at 15 to 18 mm and not at 12, 13, 14
  or 20. Uncleared crossings end in a knot (`max_velocity` stuck at 1200, frames getting slower).
- `body_pose` may be called between single `sim_step(frames=1)` calls and the cloth follows. Ease the
  arms down over about 60 frames (to 11 degrees from the body) and let it rest 50 more. `body_joints()` returns `{'joints': [...]}` and
  the posed coordinates are in `posed_position`.
- OBJ export carries an `o <panel>` and a `g <panel>_0` line for every panel; read panel names from `o`
  only (a reader that counts both sees each panel twice).

Texture and mesh:

- In `malla.py`, after welding seams only the owner vertex of each weld holds a valid position (`P[W]`);
  reading `P` directly mixes in garbage points.
- A gathered seam leaves slits (its two sides do not match point for point). `malla.py` snaps each loose
  boundary point to the nearest boundary edge of another panel within 4 mm.
- Without cuff panels each sleeve end gets its own 22 mm hem (`HEM_M` in `estampado.py`,
  `DOBLADILLO_MANGA` in `malla.py`): the same raised band and double cloth as the bottom hem, and the sleeve
  artwork fades out 30 mm before the edge. `malla.py` no longer rebuilds the sleeve end as a clean tube: a
  crumpled sleeve end is fixed in the simulation (see the cuffless sleeve trap above), not painted over.
- Where a photo hides part of a panel (sleeves crossing the body), do not mirror the print into the hole:
  duplicated letters, candles and chains are obvious. Continue only the smoke: mirror a blurred,
  colourless, brightness-limited copy of the ink across the hidden edge and fade it out with noise.
- A flat-lay photo shows more than one panel at the hem: below the hem of the side you see, a strip of the
  OTHER side sticks out (the back under the front hem, and the reverse). Map that strip onto the panel "as
  one piece" and its hem carries foreign lines: the photo's own hem ridge, the edge between the two sides,
  lint. It stayed hidden on the prototype (it fell right on the edge) and showed 5 cm inside the first
  longer size; the user caught it. Each photo carries a `bajo` line in `fotos_reliq.py` (the top seam of
  the hem, side to side): ink is cut just above it and `estampado.py` draws the hem itself. Measure it for
  new photos, and after any change of length zoom on both hems before rendering a photo set.
- The body print scales with the garment's width (the photo scale was measured at 60 cm chest), so another
  size keeps the proportions of the approved prototype.
- A hem that is only painted (a shadow line and tone-on-tone stitches) vanishes in a general shot; the user
  asked for that edge to stand out. What reads as a real hem, together: relief in the material map (the
  28 mm band 0.85 mm proud, a short step where the fold ends, sunk stitch rows); wear on what stands proud
  (an even, faint light line on the step and on the bottom fold, with patchy wear on top: patches alone
  look dirty, the even line alone looks painted); a thin shadow line just above the step; and real
  thickness from `malla.py` (double cloth over the hem depth, towards the inside, and a rounded fold of
  three vertex rows instead of a flat rim). The material map stores height in 8 bits from -1.3 to +1.3 mm;
  hem band plus label already reach 1.2.
- In tight folds (next to a dropped armhole) the wrong side of the cloth really is visible from outside.
  If the inner face is shaded darker "because it is the inside", those folds turn into jagged black
  patches. In the web viewer bake light for the inner face on its own (`ao.png`: red = outer face,
  green = inner face) and let `malla.py` thin the shell where another layer is closer than the thickness.
- When a mark on the render has crisp triangular edges it is geometry, not shadow. Paint the inner
  shell red in a copy of the viewer to see which faces you are looking at before changing anything.

Blender:

- Run `estudio.py` with the venv's Python, not `python3`. Engine millimetres with Y up become Blender
  metres with Z up: `(x, y, z) -> (x, -z, y) * 0.001`.
- Area-light watts are easy to overshoot (the first test was nine times overexposed) and a pale backdrop
  clips to white under the "Standard" view transform. Measure, don't eyeball: the values in `estudio.py`
  give a light-grey backdrop (albedo 0.41) and a readable black fabric. A black fabric needs little sheen
  (0.3) or it turns grey.
- The formfabric body is low-poly: subdivide it once before cutting the neck or the facets show.
- Anything stitched inside (the neck label) must sit on the **inner** shell face (vertex `i + n/2` of
  `malla.json`), not on the outer face minus the thickness, or it ends up half buried in the cloth.
- The inside of the back neck is seen edge-on from above; keep that camera nearly level.
- A 1600 px still at 96 samples takes about 4 minutes on 4 cores, a detail 2 to 3 minutes. Start the full
  set only after a `--prueba` pass of every shot looks right, and use `--continuar` to resume instead of
  starting over.
- Never pause a background render with `pkill -STOP`: the session's job runner takes the stopped job for a
  finished one and removes it. Let it run, or kill it and resume with `--continuar`.

General:

- Headless Chromium needs `--use-angle=swiftshader --enable-unsafe-swiftshader --ignore-gpu-blocklist` for
  WebGL2. Playwright is preinstalled; do not install another.
- A folder named `out/` is ignored by git here. Deliver into `<garment>/3d/`.

## Sizing on a person, and the files for a workshop

- To show where a size ends on someone, resize the mannequin (step 1), render
  `estudio.py … --tomas cuerpo-frente` (neck cut to feet; these full-body takes only render when asked for)
  and run `largos.py <sim> <photo> <out.jpg> 76 84`: it rules the other lengths over the photo as dashed
  lines. It is a guide for choosing, not a second simulation - say so. Pass the photo exactly as rendered:
  `estudio.py` saves `<take>.json` beside it with what the frame covers, and `largos.py` places the lines
  from that.
- Do not derive a garment size from body numbers the user dictates: they are rarely snug tape measures. Ask
  for four flat measures of a garment that already fits them the way they want (chest armpit to armpit,
  length from the neck-shoulder point, shoulder seam to seam, sleeve from the shoulder seam to the sleeve's
  end, cuff included if it has one).
- The real pattern and the tech sheet are not made here: `marca/linea/herramientas/confeccion/` turns a
  garment `medidas.json` into a full-size pattern (plotter PDF, tiled letter PDF, DXF) and a tech sheet of
  about seven pages (two more with a `bordado` key: where each embroidery goes, drawn on the flat with its
  measures, the workshop notes, questions and a test; then real reference photos with numbered callouts from
  `fotos_referencia`). `--idioma en` writes the English tech pack and pattern, with the garment texts from a
  `medidas.en.json` next to the Spanish one, and measurements in centimetres and inches. Front lining
  (`forro_frente`) and a back-neck facing (`vista_cuello`) cover the reverse of the embroidery inside. Its `LEEME.md` has the commands and what each measure means. A `medidas.json` without `alto_puno`
  is a cuffless garment: the sleeve pattern then carries its own hem (with a mirrored hem allowance) and
  `a_3d.py` prints `CUFF=0 SE=<boca_manga>`. When cuffs are added or removed, the drawings, tables and
  pattern follow by themselves but the sheet's texts (materials, details, sewing steps, stitches) must be
  rewritten by hand.

## Delivering

Send the presentation sheet, the best photos, the video, `visor.html` and `prenda.glb` with the file-sending
tool, then say in two or three plain sentences what is simulated, what is painted, and what is still
approximate. Commit and push the folder. No store page, no artifact page and no pull request unless the
user asks.
