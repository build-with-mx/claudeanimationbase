"""Cuántas piezas tendría cada opción, contando lo dibujado + lugares nuevos del tamaño de los que ya existen."""
import json, sys
sys.path.insert(0, "/tmp/claude-0/s/223692685799/scratchpad/mapas/guion")
import geo
V = "/tmp/claude-0/s/223692685799/scratchpad/mapas/.herramientas/vista/"
POR_LUGAR = round((556 + 457 + 412) / 3)   # lo que miden hoy el templo, la tumba y la fortaleza (cuenta.luau)
YA = ("guardian", "faraon", "guerra")
def pos(p): return (p[0], p[2]) if isinstance(p, list) else (p["c"][0], p["c"][2])
for q, op in (("A", geo.A), ("B", geo.B)):
    d = json.load(open(V + f"opcion{q}.json"))[0]["piezas"]
    grupos = {}
    for p in d:
        x, z = pos(p); k = None
        for j, (a, b, _) in op["jefes"].items():
            if abs(x - a) < 116 and abs(z - b) < 116: k = "jefe:" + j
        if not k:
            for r, (x0, x1, z0, z1) in op["regiones"].items():
                if x0 - 24 <= x <= x1 + 24 and z0 - 24 <= z <= z1 + 24: k = r
        k = k or ("roja" if z > 128 else "refugio" if abs(x) < 95 and -85 < z < 85 else "centro")
        grupos[k] = grupos.get(k, 0) + 1
    tierra = {k: v for k, v in grupos.items() if not k.startswith("jefe:")}
    total = sum(tierra.values()) + POR_LUGAR * len(op["jefes"])
    print(q, "jefes", len(op["jefes"]), "tierra", tierra, "| por lugar", POR_LUGAR, "| mundo completo ≈", total)
    if q == "A":
        ref = tierra.get("refugio", 0)
        for r in list(op["regiones"]) + ["centro", "roja"]:
            n = 2 if r != "roja" else 0
            print("   carga en", r, "≈", ref + tierra.get(r, 0) + n * POR_LUGAR)
    print("   segundos:", {k: round(geo.segundos(op, k)) for k in op["rutas"]})
