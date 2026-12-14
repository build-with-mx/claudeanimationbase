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
  then textured and rendered. Shape, folds and fall are simulated, not drawn. Collar and cuffs are real
  sewn panels.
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
   lists (front, back, two sleeves, collar rib front and back, two cuffs); seams listed pair by pair;
   `sew_check` must report no mismatch before simulating. The cloth first settles with the arms away from
   the body, then the arms come down in small steps with the cloth following. Test at 22 mm mesh, finish at
   14 mm with 150 frames (5 min).
2. **Look before texturing** - `prev.py <obj> <png>` draws four flat-shaded views. Check: hem level, sleeves
   reach the wrist, cuffs right side out, nothing caught between the legs or under the arms, seam gap under
   1 mm in the log.
3. **Texture, in layers** - `estampado.py` builds the texture as a design, not as a pasted photo:
   a new clean fabric (washed black, worn at seams and edges) -> the ink separated from each photo ->
   smoke carried on past what the photos show (body sides, round to the back, round the sleeves) ->
   construction (rib on the collar and cuff panels, exposed seams, twin-needle hem, woven label). It also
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

## Traps already paid for

Simulation:

- `sim_step` stops after 20 seconds of wall time per call whatever `frames` says. Loop on the `frames_done`
  it returns, or the garment is delivered half-draped (it looks bunched under the arms).
- `place_defaults()` must run before `place_point_set`.
- 14 mm mesh on every panel. Finer overall never finishes here; finer only on collar and cuffs (10 mm) got
  slower every frame (1 s to 19 s) and ended knotted once the arms moved. Let `malla.py` subdivide afterwards.
- The cloth-body distance the simulation uses is `sim_settings(skin_offset=…)` (`piel=` in `prenda.py`,
  engine default 3 mm). `body_set(skin_offset=…)` only affects where panels are placed: it runs without
  error and changes nothing in the drape. 3 mm pinches the back hem between the buttocks; 12 mm makes a
  240 mm cuff too tight around the forearm; 8 mm gives good cuffs but still leaves a fold down the centre
  back that the flat preview barely shows and the studio light does. Settings changed mid-run do apply, so
  `piel0=12 piel=8` drapes at 12 and closes in to 8 while the arms come down (still being tested).
- Check the back under raking light before rendering a whole set: a tuck between the mannequin's buttocks
  shows up there first.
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
- `body_pose` may be called between single `sim_step(frames=1)` calls and the cloth follows. Ease the
  arms down over about 60 frames and let it rest 50 more. `body_joints()` returns `{'joints': [...]}` and
  the posed coordinates are in `posed_position`.
- OBJ export carries an `o <panel>` and a `g <panel>_0` line for every panel; read panel names from `o`
  only (a reader that counts both sees each panel twice).

Texture and mesh:

- In `malla.py`, after welding seams only the owner vertex of each weld holds a valid position (`P[W]`);
  reading `P` directly mixes in garbage points.
- A gathered seam leaves slits (its two sides do not match point for point). `malla.py` snaps each loose
  boundary point to the nearest boundary edge of another panel within 4 mm.
- Without cuff panels, sleeve ends crumple against the mannequin's hands; `malla.py` then rebuilds the last
  80 mm of each sleeve as a clean tube. With cuff panels it skips that by itself.
- Where a photo hides part of a panel (sleeves crossing the body), do not mirror the print into the hole:
  duplicated letters, candles and chains are obvious. Continue only the smoke: mirror a blurred,
  colourless, brightness-limited copy of the ink across the hidden edge and fade it out with noise.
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
- A 1600 px still at 96 samples takes about 3 minutes on 4 cores, a detail 2 minutes. Start the full set
  only after a `--prueba` pass looks right, and use `--continuar` to resume instead of starting over.

General:

- Headless Chromium needs `--use-angle=swiftshader --enable-unsafe-swiftshader --ignore-gpu-blocklist` for
  WebGL2. Playwright is preinstalled; do not install another.
- A folder named `out/` is ignored by git here. Deliver into `<garment>/3d/`.

## Delivering

Send the presentation sheet, the best photos, the video, `visor.html` and `prenda.glb` with the file-sending
tool, then say in two or three plain sentences what is simulated, what is painted, and what is still
approximate. Commit and push the folder. No store page, no artifact page and no pull request unless the
user asks.
