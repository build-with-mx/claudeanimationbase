# python -I estampas.py [Est… …] [--hoja salida.jpg]: pinta las estampas a todo color en imagenes/ (con --hoja sólo hace la hoja para revisar)
# python -I estampas.py --medidas <árbol>: escribe src/shared/Hojas.luau, lo que el juego necesita saber de cada una
import glob, importlib, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import estampas_base as b


def familias(nombres):
    """Carga sólo los archivos de esas familias (estampas_<familia>.py): el de otra persona a medias no estorba. Sin nombres, todas."""
    for f in sorted(glob.glob(os.path.join(AQUI, "estampas_*.py"))):
        m = os.path.basename(f)[:-3]
        cual = "est" + m[9:]
        if m != "estampas_base" and (not nombres or any(n.lower().startswith(cual) or cual.startswith(n.lower()) for n in nombres)):
            importlib.import_module(m)


args = sys.argv[1:]
if args[:1] == ["--medidas"]:
    familias([])
    r = ["--!strict", "-- Lo escribe modelos/estampas.py --medidas: de cada estampa animada, cuántos puntos mide un cuadro en su hoja de 4×4 y si da vueltas",
         "-- (ciclo) o pasa una sola vez. Los copos (Bocanada, Estela) son partículas y lo que va fijo en el piso no se anima: no salen aquí.",
         "local Hojas: { [string]: { lado: number, ciclo: boolean } } = {"]
    for n, d in sorted(b.REG.items()):
        if d["modo"] != "fija" and not n.endswith(("Bocanada", "Estela")):
            r.append(f'\t{n} = {{ lado = {d["n"] * d["amplia"]}, ciclo = {"true" if d["modo"] == "ciclo" else "false"} }},')
    open(os.path.join(args[1], "roblox/cazadores-de-reliquias/src/shared/Hojas.luau"), "w").write("\n".join(r + ["}", "return Hojas", ""]))
    sys.exit()
sal = args[args.index("--hoja") + 1] if "--hoja" in args else None
if sal: args = [a for a in args if a not in ("--hoja", sal)]
familias(args)
nombres = [n for n in b.REG if not args or any(n.startswith(a) for a in args)]
if sal: b.revisa(nombres, sal)
else:
    for n in nombres: b.hace(n); print(n)
