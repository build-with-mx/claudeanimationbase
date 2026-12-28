#!/usr/bin/env python3
"""Lo que se vende con Robux: lo da de alta en Roblox tal como lo dice el juego.

    python3 herramientas/tienda.py ver   roblox/<juego>             # qué hay a la venta en Roblox y a qué precio
    python3 herramientas/tienda.py crear roblox/<juego>             # crea lo que falte y pone al día nombres, textos y dibujos
    python3 herramientas/tienda.py crear roblox/<juego> --precios   # además regresa los precios a los del juego
    python3 herramientas/tienda.py porpais roblox/<juego>           # prende el precio según el país en lo que no lo tenga (sólo si el dueño lo pide)

La lista la escribe el propio juego (src/shared/Ventas.luau, con la prueba `robux`), y los dibujos son <juego>/imagenes/ventas/<clave>.png.
Se puede repetir sin miedo: lo que ya existe no se crea otra vez, y si le cambiaste el precio en create.roblox.com o lo sacaste de la venta, así
se queda. Todo se crea sólo para venderse dentro del juego. El precio según el país (más barato donde el dinero rinde menos) se pide al crear, pero Roblox no
lo activa hasta que el dueño lo acepta una vez en create.roblox.com → Monetización → Managed Pricing; `ver` dice qué lo tiene y `porpais` lo pide otra vez.

El número que Roblox le da a cada cosa se guarda en .herramientas/nube/<juego>.json, que no va a git; `nube.py publicar` se lo pone al juego.
La llave necesita `developer-product` y `game-pass` (read, write).
"""

import hashlib
import json
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from nube import PAUSA, RAIZ, Falla, Juego, exigir, pedir  # noqa: E402

NOMBRE, TEXTO, LADO, INTENTOS = 50, 1000, 512, 6


class Lista:
    """Los productos (se compran las veces que quieras) o los pases (una sola vez): en Roblox son dos listas aparte."""

    def __init__(self, universo: int, pases: bool):
        self.pases = pases
        self.ruta = f"/game-passes/v1/universes/{universo}/game-passes" if pases else f"/developer-products/v2/universes/{universo}/developer-products"
        self.numero = "gamePassId" if pases else "productId"
        self.hay = {}

    def leer(self) -> None:
        self.hay, pagina = {}, ""
        while True:
            d = exigir("leer lo que está a la venta", insistir("GET", f"{self.ruta}/creator?pageSize=50" + (f"&pageToken={pagina}" if pagina else "")))
            for x in d.get("gamePasses" if self.pases else "developerProducts") or []:
                self.hay[x[self.numero]] = x
            pagina = d.get("nextPageToken")
            if not pagina:
                return

    def llamado(self, nombre: str) -> int | None:
        return next((n for n, x in self.hay.items() if x["name"] == nombre), None)


def insistir(metodo: str, ruta: str, *campos: str) -> tuple[int, dict]:
    """Si Roblox pide ir más despacio, espera. Lo demás no se repite: podría crear dos veces lo mismo."""
    for intento in range(1, INTENTOS + 1):
        codigo, d = pedir(metodo, ruta, *campos)
        if codigo != 429 or intento == INTENTOS:
            break
        time.sleep(PAUSA * 4 * intento)
    return codigo, d


def lista(juego: Juego) -> list[dict]:
    """Lo que el juego vende, ya revisado: un error aquí saldría en la ventana de compra."""
    r = subprocess.run(
        [sys.executable, RAIZ / "herramientas/simulador/simular.py", juego.carpeta, "robux", "--todo", "--dato", "lista=1"], capture_output=True, text=True
    )
    if r.returncode:
        raise Falla(f"la lista de la prueba `robux` no está bien: arréglala antes de vender nada\n{r.stdout[-1500:]}{r.stderr[-500:]}")
    cosas = []
    for renglon in r.stdout.splitlines():
        if renglon.strip().startswith("VENTA\t"):
            _, clave, clase, robux, nombre, texto = renglon.strip().split("\t")
            cosas.append({"clave": clave, "pase": clase == "pase", "robux": int(robux), "nombre": nombre, "texto": texto})
    if not cosas:
        raise Falla("el juego no dice qué vende")
    vistos = set()
    for x in cosas:
        x["dibujo"] = juego.carpeta / f"imagenes/ventas/{x['clave']}.png"
        if not x["dibujo"].exists():
            raise Falla(f"falta el dibujo de {x['clave']} (modelos/ventas.py los pinta)")
        b = x["dibujo"].read_bytes()
        if b[:8] != b"\x89PNG\r\n\x1a\n" or b[16:24] != LADO.to_bytes(4, "big") * 2:
            raise Falla(f"{x['dibujo'].name} debe ser un .png de {LADO} × {LADO}")
        x["huella"] = hashlib.sha256(b).hexdigest()[:16]
        if not 0 < len(x["nombre"]) <= NOMBRE or not 0 < len(x["texto"]) <= TEXTO or x["robux"] < 1:
            raise Falla(f"{x['clave']}: nombre de hasta {NOMBRE} letras, texto de hasta {TEXTO} y precio de 1 Robux o más")
        if (x["pase"], x["nombre"]) in vistos:
            raise Falla(f"dos cosas se llaman «{x['nombre']}»")
        vistos.add((x["pase"], x["nombre"]))
    return cosas


def precio(d: dict) -> int | None:
    return (d.get("priceInformation") or {}).get("defaultPriceInRobux")


def segun_pais(d: dict) -> bool:
    return bool(d.get("isManagedPricingEnabled") or (d.get("priceInformation") or {}).get("enabledFeatures"))


def por_pais(juego: Juego) -> None:
    mios, con = {x["id"] for x in (juego.d.get("ventas") or {}).values()}, 0
    for a in (Lista(juego.d["universo"], False), Lista(juego.d["universo"], True)):
        a.leer()
        for numero in [n for n, d in a.hay.items() if n in mios and not segun_pais(d)]:
            codigo, r = insistir("PATCH", f"{a.ruta}/{numero}", *formulario({"isRegionalPricingEnabled": "true"}))
            if codigo not in (200, 204):
                raise Falla(f"precio según el país en «{a.hay[numero]['name']}»: Roblox contestó {codigo} {json.dumps(r, ensure_ascii=False)[:400]}")
        a.leer()
        con += sum(1 for n, d in a.hay.items() if n in mios and segun_pais(d))
    print(f"Con precio según el país: {con} de {len(mios)}." + ("" if con == len(mios) else " Lo demás hay que prenderlo a mano: create.roblox.com → el juego → Monetización."))


def crear(juego: Juego, precios: bool) -> None:
    cosas, anotado = lista(juego), juego.d.setdefault("ventas", {})
    aparte = {True: Lista(juego.d["universo"], True), False: Lista(juego.d["universo"], False)}
    for a in aparte.values():
        a.leer()
    nuevas, cambiadas = 0, 0
    for x in cosas:
        a = aparte[x["pase"]]
        numero = (anotado.get(x["clave"]) or {}).get("id")
        if numero not in a.hay:
            numero = a.llamado(x["nombre"])  # se creó, pero no se alcanzó a anotar
        campos = {"name": x["nombre"], "description": x["texto"]}
        if numero is None:
            campos |= {"price": x["robux"], "isForSale": "true", "isRegionalPricingEnabled": "true"}
            d = exigir(f"crear «{x['nombre']}»", insistir("POST", a.ruta, *formulario(campos), "--form", f"imageFile=@{x['dibujo']};type=image/png"))
            numero, a.hay[d[a.numero]] = d[a.numero], d
            anotado[x["clave"]] = {"id": numero, "huella": x["huella"]}
            juego.guardar()
            nuevas += 1
            print(f"  nuevo   {x['nombre']} · {x['robux']} Robux")
        d, faltan, dibujo = a.hay[numero], {}, []
        for campo, vale in campos.items():
            if campo in ("name", "description") and d.get(campo) != vale:
                faltan[campo] = vale
        if precios and precio(d) != x["robux"]:
            faltan["price"] = x["robux"]
        if d.get("storePageEnabled"):  # fuera del juego se vendería sin saber si ya venciste a ese jefe
            faltan["storePageEnabled"] = "false"
        if (anotado.get(x["clave"]) or {}).get("huella") != x["huella"]:
            dibujo = ["--form", f"{'file' if x['pase'] else 'imageFile'}=@{x['dibujo']};type=image/png"]
        if faltan or dibujo:
            codigo, r = insistir("PATCH", f"{a.ruta}/{numero}", *formulario(faltan), *dibujo)
            if codigo not in (200, 204):
                raise Falla(f"cambiar «{x['nombre']}»: Roblox contestó {codigo} {json.dumps(r, ensure_ascii=False)[:400]}")
            cambiadas += 1
            print(f"  cambio  {x['nombre']}: {', '.join([*faltan, *(['dibujo'] if dibujo else [])])}")
        anotado[x["clave"]] = {"id": numero, "huella": x["huella"]}
        juego.guardar()
    for clave in anotado.keys() - {x["clave"] for x in cosas}:
        print(f"OJO  {clave} ya no está en el juego y sigue creado en Roblox: si ya no se vende, quítalo de la venta en create.roblox.com")
    print(f"Creé {nuevas} y corregí {cambiadas}; son {len(cosas)} en total." + (" Falta publicar el juego para que las conozca." if nuevas else ""))


def formulario(campos: dict) -> list[str]:
    return [y for k, v in campos.items() for y in ("--form-string", f"{k}={v}")]


def ver(juego: Juego) -> None:
    anotado, faltan = juego.d.get("ventas") or {}, []
    aparte = {True: Lista(juego.d["universo"], True), False: Lista(juego.d["universo"], False)}
    for a in aparte.values():
        a.leer()
    suyas = set()
    for x in lista(juego):
        numero = (anotado.get(x["clave"]) or {}).get("id")
        d = aparte[x["pase"]].hay.get(numero)
        if not d:
            faltan.append(x["nombre"])
            continue
        suyas.add((x["pase"], numero))
        notas = [n for n, si in (
            ("NO ESTÁ A LA VENTA", not d["isForSale"]), (f"en el juego dice {x['robux']}", precio(d) != x["robux"]), ("también se vende fuera del juego", d.get("storePageEnabled")),
            ("con otro nombre o texto", d["name"] != x["nombre"] or d["description"] != x["texto"]),
            ("con precio según el país", segun_pais(d)),
        ) if si]
        print(f"  {precio(d) or '-':>5} Robux  {'pase' if x['pase'] else 'producto'}  {d['name']}" + (f"  ({'; '.join(notas)})" if notas else ""))
    if faltan:
        print(f"Faltan por crear {len(faltan)}: {', '.join(faltan)}")
    otras = [d["name"] for p, a in aparte.items() for n, d in a.hay.items() if (p, n) not in suyas]
    if otras:
        print(f"En Roblox hay además: {', '.join(otras)}")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--precios"]
    if len(args) != 2 or args[0] not in ("ver", "crear", "porpais"):
        sys.exit(__doc__)
    try:
        j = Juego(args[1], None)
        ver(j) if args[0] == "ver" else por_pais(j) if args[0] == "porpais" else crear(j, "--precios" in sys.argv)
    except Falla as e:
        sys.exit(f"MAL  {e}")
