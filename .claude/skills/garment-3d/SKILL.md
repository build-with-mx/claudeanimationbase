---
name: garment-3d
description: Turn a garment of this project's clothing brand into a real 3D model - a sewing pattern drafted and draped on a body with formfabric's cloth simulation, textured with the approved print, then delivered as an interactive HTML viewer, photos, a turntable video and a GLB file. Use when the user asks for a garment "en 3D", "modelo 3D", "versión 3D", "visor 3D", "girar la prenda", a turntable, a GLB, or wants to see how a design drapes on a body. Not for flat mockups or print files (use garment-design) and not for image generation.
---

# Garment in 3D (formfabric + our own scripts)

Ours, written for this project. Talk to the user in Spanish and in plain words. The scripts live in
`marca/linea/herramientas/prenda3d/` and its `LEEME.md` has every command; this file is the method and the
traps. The first garment made this way is `marca/linea/reliq-termica/3d/`: open its photos before starting a
new one, so the new one is at least that good.

## What it is and what it is not

- It is a pattern (flat panels in millimetres) sewn and draped by a physics simulation on a standard body,
  then textured. Shape, folds and fall are simulated, not drawn.
- It is not a factory file. Measures are proposals until a physical sample exists, and a print mapped from a
  concept image is approximate. Say so every time you deliver one.
- The print comes from artwork the user already approved. Never invent a new graphic here, and ask before
  spending image credits to make one.

## Before starting

1. The engine: `python3 marca/linea/herramientas/prenda3d/ffenv.py` must not complain. If the engine file is
   missing it has to be compiled from the formfabric repository (`build-with-mx/formfabric`, added to the
   session with the user's permission). Compiling downloads the Rust toolchain: **ask the user first**.
   Never `pip install` anything for this.
2. The artwork: one straight-on front photo and one back photo of the garment laid flat or on a mannequin,
   sleeves visible. If there is only a concept image, the texture is rebuilt from it (step 3).
3. The measures, from `marca/linea/especificaciones.md`.

## The five steps

1. **Pattern and drape** - `prenda.py <mesh_mm> <frames> <folder> [key=value]`. Front, back and two sleeves
   as point lists; seams listed pair by pair; `sew_check` must report no mismatch before simulating.
   Test at 18 mm mesh (2 min), finish at 14 mm with 150 frames (4 min).
2. **Look before texturing** - `prev.py <obj> <png>` draws four flat-shaded views. Check: hem level, sleeves
   reach the wrist, nothing caught between the legs or under the arms, seam gap under 1 mm in the log.
3. **Texture** - `estampado.py` maps each photo onto its pattern panel (one scale and one anchor point per
   photo), fills what the photo hides with plain fabric taken from the photo itself, and paints collar and
   cuffs. The photo coordinates in its `FOTOS` table are measured by hand for each new pair of photos.
4. **Mesh and viewer** - `hacer.sh` runs the texture, subdivides and welds the mesh, gives it thickness,
   bakes soft shadows and writes `visor.html` (one file, works offline and on a phone) and `prenda.glb`.
5. **Photos and video** - `entrega.sh` takes the stills, the summary sheet and `giro.mp4`. Look at every
   image before sending anything.

## Traps already paid for

- `sim_step` stops after 20 seconds of wall time per call whatever `frames` says. Loop on the `frames_done`
  it returns, or the garment is delivered half-draped (it looks bunched under the arms).
- `place_defaults()` must run before `place_point_set`.
- A mesh finer than 14 mm (15k+ vertices) gets slower every frame and never finishes here. Keep 14 mm and
  let `malla.py` subdivide afterwards.
- The cloth-body distance the simulation uses is `sim_settings(skin_offset=…)` (`piel=` in `prenda.py`,
  engine default 3 mm). `body_set(skin_offset=…)` only affects where panels are placed: it runs without
  error and changes nothing in the drape.
- Two runs with the same settings give the same result to the last decimal. If a change you made leaves the
  bounding box identical, the change did not reach the solver.
- With `piel=3` the back hem gets pinched between the mannequin's buttocks and no smoothing hides the
  knot; `piel=12` drapes clean. But the wider offset also fattens the hands, so the sleeve ends crumple
  against them: `malla.py` rebuilds the last 80 mm of every sleeve as a clean tube from pattern
  coordinates and narrows them 10% like a rib cuff. It has only been tried on this long sleeve: for a
  garment without cuffs set `PUNO_CIERRE=0`, or skip the step for short sleeves.
- In `malla.py`, after welding seams only the owner vertex of each weld holds a valid position (`P[W]`);
  reading `P` directly mixes in garbage points.
- Rib collar and cuffs as separate sewn strips (`finish_add(kind='elastic')`) made the drape unstable and
  the garment slid off the shoulders. Paint them in the texture and let the mesh thickness give them an edge.
- OBJ export carries both `o` and `g` lines; read panel names from `o` only.
- Where a photo hides part of a panel (sleeves crossing the body), do not mirror the print into the hole:
  duplicated letters and figures are obvious. Fill with plain fabric and a soft fade.
- Synthetic fabric texture reads as graph paper. Sample the real knit from a plain area of the photo.
- Headless Chromium needs `--use-angle=swiftshader --enable-unsafe-swiftshader --ignore-gpu-blocklist` for
  WebGL2. Playwright is preinstalled; do not install another.
- A folder named `out/` is ignored by git here. Deliver into `<garment>/3d/`.

## Delivering

Send the summary sheet, the video, `visor.html` and `prenda.glb` with the file-sending tool, then say in two
or three plain sentences what is simulated, what is painted, and what is still approximate. Commit and push
the folder. No store page, no artifact page and no pull request unless the user asks.
