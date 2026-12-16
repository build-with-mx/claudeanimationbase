# Illustrator scripting in this project (FXCKING STAR garment graphics)

Written for this project; not part of the awesome-copilot copy (SKILL.md, `object-model-quick-reference.md` and
`LICENSE.txt` are github/awesome-copilot, MIT, copied unchanged). Read this file before writing or running any
`.jsx` here. Every fact is tagged with its source at the end; **[unverified]** marks what no Adobe document confirmed.

## What we use Illustrator for

- Graphics are drawn in Python (`marca/linea/herramientas/graficos/dibujo.py`, `vector.py`; rules in
  `.claude/skills/garment-design/SKILL.md` and `marca/linea/reliq-chamarra/graficos/ESTILO.md`) and delivered as
  SVG + PDF at real size plus a 300 dpi hard-alpha PNG. The user places them in Illustrator.
- Each SVG holds `<g id="contorno">` (drawn first, below) and `<g id="vino">` (on top), one even-odd path each.
  `fondo-reliquias-hoja.svg` repeats them with `class`, not `id`, so Illustrator gets no names there: use the
  selection mode of `recolorear-vino.jsx`.
- Ready scripts (ES3, commented, Spanish messages) in `marca/linea/herramientas/illustrator/`:
  `tintas-reliq.jsx` (spot swatches), `exportar-png-300.jsx` (PNG per artboard), `recolorear-vino.jsx`
  (fill to Vino), and `LEEME.md` for the user. Reuse them before writing new ones.
- SKILL.md mentions a `scripts/` folder: it exists upstream but was **not** copied. Use our three scripts as examples.

## Rules for every script

- The user decides. Explain in Spanish what the script changes before they run it, and always ask them to run
  it on a **copy** (Guardar como... with a new name). Closing the copy without saving undoes everything.
- ES3 only: `var`, `function`, `for` loops. No `let`/`const`, arrow functions, template strings, `forEach`,
  `indexOf` on arrays, `trim`, `JSON`. Wrap the body in a function, check `app.documents.length`, end with an
  `alert()` summary in Spanish.
- Keep `.jsx` files ASCII. Put accents in strings as `\u00e1` escapes. Use `//@target illustrator` (the comment
  form of `#target`), so the file is also valid JavaScript. Check: copy to `<name>.js` in the scratchpad, run
  `node --check`, and also parse with `/opt/node-tools/node_modules/acorn` at `ecmaVersion: 3` if present.
- Never copy scripts into Illustrator's Scripts or Startup Scripts folders, and never change Illustrator
  preferences, without asking: a script in Startup Scripts runs at every launch.

## How the user runs a script

File > Scripts > Other Script... (Adobe's guide spells it "Other Scripts") opens a browse dialog and runs the
chosen file. In the user's Spanish UI:
Archivo > Secuencias de comandos > Otra secuencia de comandos... **[Spanish label unverified]**.
Give the absolute path of the `.jsx` in the repo checkout on their computer.

## Running a .jsx from the command line (only when Claude runs ON the user's computer)

Only with Remote Control or the desktop app, never from a cloud container. Ask first, name the file that will
change, and have Illustrator already open with that file (a copy) as the active document. A final `alert()`
waits for the user to click OK; tell them to look at Illustrator.

**macOS (AppleScript via osascript).** Adobe's guide targets the app as `tell application "Adobe Illustrator"`.
Illustrator's AppleScript dictionary lists `do javascript <code or file> [with arguments <list>] [show debugger
before running | never | on runtime error]`, returning text **[seen quoted on Adobe Community; Adobe's own
AppleScript reference PDF needs a developer-console login and was not read]**. Commands below: **[not run; no Mac
here]**.

```bash
osascript -e 'set f to POSIX file "/Users/NAME/path/marca/linea/herramientas/illustrator/tintas-reliq.jsx"' \
  -e 'with timeout of 600 seconds' -e 'tell application "Adobe Illustrator" to do javascript f' -e 'end timeout'
# If Illustrator answers "JavaScript code was missing", pass code instead of a file ($.evalFile is documented):
osascript -e 'tell application "Adobe Illustrator" to do javascript "$.evalFile(new File(\"/Users/NAME/path/x.jsx\"))"'
```

Caveats: the first run makes macOS ask whether the terminal (or the Claude app) may control Adobe Illustrator
(System Settings > Privacy & Security > Automation); the user must click OK. With several Illustrator versions, or
only Illustrator (Beta), the name "Adobe Illustrator" may not resolve to the one they want **[unverified]**: run
`ls /Applications | grep -i illustrator` and ask. Community reports say `do javascript` broke in 25.1 and was fixed
later, and that a file argument failed in 2020 builds: test once with a harmless script.

**Windows (COM via PowerShell).** Adobe's guide: `CreateObject("Illustrator.Application")` targets the latest
installed version and starts Illustrator **invisible** if it is not running (so open it first). The VBScript
reference lists `DoJavaScriptFile(JavaScriptFile [, Arguments] [, ExecutionMode])`, returning a string
**[signature seen in search excerpts and forum posts of Adobe's VBScript reference; not read in full; commands
below not run, no Windows here]**.

```powershell
$ai = New-Object -ComObject Illustrator.Application
$ai.DoJavaScriptFile("C:\Users\NAME\path\marca\linea\herramientas\illustrator\tintas-reliq.jsx")
```

From a bash shell wrap it so bash does not expand `$ai`:
`powershell -NoProfile -Command '$ai = New-Object -ComObject Illustrator.Application; $ai.DoJavaScriptFile("C:\path\x.jsx")'`.
Run as the same normal user that has Illustrator open (not as administrator) **[general COM behaviour, unverified
for Illustrator]**. The ProgID of Illustrator (Beta) is unknown **[unverified]**.

## Adobe's Illustrator (Beta) MCP

Adobe ships an MCP server inside **Illustrator (Beta)** (not the regular release) so AI tools such as Claude Code,
Cursor or Codex on the **same computer** can work on the **active document** in plain language: create, open and
switch documents; create, rename, move, scale, duplicate and delete artboards; layers and objects; arrange and
align; simple text; export PNG, JPEG, SVG or PDF (about 40 tools). The AI tool shows progress and the user accepts
or rejects the proposed edits; Cmd+Z / Ctrl+Z in Illustrator undoes them. Usage is billed through the AI tool.

How the user enables it: install the latest Illustrator (Beta), open **MCP & Tools** (Application Bar, or
Settings on macOS / Preferences on Windows), and for Claude Code copy the command shown there and run it in
Terminal / Command Prompt. It has the shape
`claude mcp add --transport http --header "Authorization: Bearer <KEY>" --scope user illustrator <local URL>`
**[shape from search excerpts; the help page refused a direct fetch]**.

**The command contains a secret key unique to their installation.** This repository is public:
- Never write the key, or the full command, into any file here (no `.mcp.json`, no `--scope project`, no
  CLAUDE.md, no notes, no commit message). Ask the user to paste it in their own terminal; `--scope user` keeps
  it in their user config, outside the repo.
- Never ask them to paste it into the chat, and never copy Adobe's sample key.

Use the MCP for interactive edits on one open document; use our `.jsx` scripts for repeatable production steps
(they also work on the regular Illustrator release).

## Units, coordinates, files

- Scripts always use **points**, whatever the ruler units: 1 in = 72 pt, 1 mm = 2.834645 pt, 1 cm = 28.346 pt.
  CONTORNO 0.9 mm = 2.551 pt, 1.4 mm = 3.969 pt. A 30 x 38 cm back = 850.4 x 1077.2 pt.
- `position` is the top-left of the bounding box. Origin: documents made by a script keep the old bottom-left
  origin with y growing upward; documents made in the UI have the ruler origin top-left. Do not hard-code
  absolute positions: compute from `artboard.artboardRect` ([left, top, right, bottom], top > bottom
  **[order from SKILL.md and common use; Adobe's table only says "size and position"]**). Max item size 16348 pt.
- **Open** our SVG (`app.open(file)` or File > Open) to get editable vectors with the `vino`/`contorno` names.
  **Place** (`PlacedItem`, File > Place) the PDF when the art should stay a linked, uneditable unit (mockups);
  `PlacedItem.file` is "the file containing the artwork" and SKILL.md reports it refuses SVG **[SVG refusal
  unverified]**. Whether Illustrator turns `<g id="vino">` into a group or a sublayer named "vino" is
  **[unverified]**: our scripts accept either.
- Compound paths: all member paths share fill and stroke, so set `pathItems[0].fillColor` once.

## Spot swatches and our inks

- Create with `doc.spots.add()`, then `name`, `colorType = ColorModel.SPOT`, `color` (Adobe's own order).
  The `color` must be in the document's colour space (`RGBColor` in an RGB document, `CMYKColor` in a CMYK
  one), or Illustrator throws. Apply with `var c = new SpotColor(); c.spot = s; c.tint = 100; item.fillColor = c`.
- `Spot.colorType` can be PROCESS, SPOT or REGISTRATION, so `doc.spots` also holds global process colours and
  `[Registration]` (inference from that enum); find ours by exact name.

| Ink (spot name) | Hex | RGB | CMYK, approximate | Use |
|---|---|---|---|---|
| Vino | `#6f1523` | 111 21 35 | C0 M81 Y68 K56 | all the drawing |
| Contorno | `#140b0d` | 20 11 13 | C0 M45 Y35 K92 | 0.9-1.4 mm dark ring |

CMYK is computed from RGB with the plain formula (K = 1 - max(R,G,B); no ICC profile), so it is only an on-screen
stand-in. Screen print uses spot inks: the printer matches the real ink (drawdown or Pantone they choose).

## 300 ppi PNG export: why `exportFile` + `ExportOptionsPNG24`

The 2024 reference fully documents `ExportOptionsPNG24`: `transparency`, `antiAliasing`, `artBoardClipping`,
`matte`, and `horizontalScale`/`verticalScale` where 100 = 100 %. One point is 1/72 in, so 300 ppi =
300 / 72 x 100 = **416.667 %**. `antiAliasing = false` gives the hard edges our DTF/screen files need.
`exportForScreens` appears only as a stub in that reference (no method row, no PNG resolution options), and
`imageCapture` (72-2400 ppi) does not state the file format it writes, so neither is the safer choice.
Unconfirmed: which artboard `artBoardClipping` uses (common practice: the active one, set with
`artboards.setActiveArtboardIndex(i)`), and whether the PNG header says 300 or 72 ppi **[both unverified]**.
Check the pixel size instead: px = cm / 2.54 x 300. Our script prints the expected size per artboard.

## Sources

- Adobe Illustrator 2024 Scripting Reference: JavaScript (Adobe, PDF; official download needs a login at
  https://developer.adobe.com/console/servicesandapis/ai; the copy read was attached to
  https://github.com/Adobe-CEP/CEP-Resources/issues/506). Spot, SpotColor, Spots, Swatches, ExportOptionsPNG24,
  ImageCaptureOptions, ExportForScreens, Document, Artboards, CompoundPathItem, PathItem, PlacedItem, constants.
- Adobe Illustrator Scripting Guide, content (c) Adobe, community transcription: https://ai-scripting.docsforadobe.dev/
  (introduction/executingScripts, scripting/launching, scripting/measurementUnits, scripting/positioning,
  scripting/userInteractionLevels).
- Adobe JavaScript Tools Guide, community transcription: https://extendscript.docsforadobe.dev/
  (preprocessor directives, `$.evalFile`, File and Folder paths).
- Adobe Help: https://helpx.adobe.com/illustrator/desktop/connect-with-other-apps-and-tools/connect-illustrator-to-ai-tools.html
  and .../work-with-illustrator-documents-from-ai-tools.html (read through search excerpts; direct fetch got 403).
- `do javascript` dictionary entry quoted at https://community.adobe.com/t5/illustrator/execute-javascript-via-applescript/td-p/8885589;
  25.1 bug: https://illustrator.uservoice.com/forums/601447-illustrator-desktop-bugs/suggestions/42411133--applescript-do-javascript-command-
- Apple, Automation privacy setting: https://support.apple.com/guide/mac-help/mchl108e1718/mac
- Microsoft, `New-Object -ComObject`: https://learn.microsoft.com/powershell/module/microsoft.powershell.utility/new-object
