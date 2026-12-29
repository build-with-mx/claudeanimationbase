#!/usr/bin/env python3
"""Sube un juego a Roblox, lo prueba en un servidor de verdad y lee qué pasó cuando alguien jugó.

    python3 herramientas/nube.py publicar roblox/<juego>            # construye, guarda sin publicar, prueba y, si todo sale bien, publica
    python3 herramientas/nube.py ensayar  roblox/<juego>            # lo mismo, pero se detiene antes de publicar
    python3 herramientas/nube.py regresar roblox/<juego>            # vuelve a publicar la que estaba antes de la última
    python3 herramientas/nube.py probar   roblox/<juego> [a.luau]   # corre las pruebas de nube (o un script tuyo) en lo publicado
    python3 herramientas/nube.py partidas roblox/<juego>            # cada partida: aparato, cuadros por segundo, memoria y errores

Al publicar, los servidores que se quedaron en la versión anterior avisan a quien esté jugando y se reinician 5 minutos después
(`--aviso <minutos>` lo cambia; 0 = no reiniciarlos).

La primera vez añade `--lugar <número>` (el del enlace del juego); se recuerda en .herramientas/nube/, que no va a git.
La llave de Roblox no pasa por aquí: el entorno de Claude la añade a lo que se pide a apis.roblox.com. Necesita `universe`
(read, write, publish) y `luau-execution-session` (read, write). Sólo se toca el juego de ese número.

Las pruebas de nube son `<juego>/pruebas/nube/*.luau`: corren dentro del servidor, sin jugadores, y fallan con `error(...)`.
Ojo: ahí un script puede más que los del juego (p. ej. escribir Lighting.LightingStyle), así que lo que el juego hace por sí
mismo se comprueba mirando su registro de errores, no repitiéndolo en la prueba.
"""

import copy
import fcntl
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from collections import Counter
from pathlib import Path
from xml.sax.saxutils import escape

RAIZ = Path(__file__).resolve().parent.parent
BASE = os.environ.get("NUBE_BASE", "https://apis.roblox.com")  # sólo se cambia para probar esta herramienta
PAUSA = float(os.environ.get("NUBE_PAUSA", "1.5"))
REGISTRO = """
task.wait(4)
local r = {}
for _, m in game:GetService("LogService"):GetLogHistory() do
	if m.messageType == Enum.MessageType.MessageError or m.messageType == Enum.MessageType.MessageWarning then
		table.insert(r, `{m.messageType.Name}: {string.sub(m.message, 1, 600)}`)
	end
end
return r
"""

# Número de cada Enum.Material que se puede cambiar por uno propio (en el archivo van como número).
MATERIALES = {
    "Wood": 512, "WoodPlanks": 528, "Marble": 784, "Basalt": 788, "Slate": 800, "CrackedLava": 804, "Concrete": 816, "Limestone": 820,
    "Granite": 832, "Pavement": 836, "Brick": 848, "Pebble": 864, "Cobblestone": 880, "Rock": 896, "Sandstone": 912, "CorrodedMetal": 1040,
    "DiamondPlate": 1056, "Metal": 1088, "Grass": 1280, "LeafyGrass": 1284, "Sand": 1296, "Fabric": 1312, "Snow": 1328, "Mud": 1344,
    "Ground": 1360, "Asphalt": 1376, "Salt": 1392, "Ice": 1536, "Glacier": 1552,
}
PROPIO = "Pixel"  # así se llaman todos los materiales propios; el juego los reconoce por ese nombre


class Falla(Exception):
    pass


def poner_cambios(en: dict, antes: dict, ahora: dict) -> None:
    """Pone en `en` sólo lo que cambió de `antes` a `ahora`."""
    for clave in antes.keys() - ahora.keys():
        en.pop(clave, None)
    for clave, nuevo in ahora.items():
        viejo = antes.get(clave)
        if clave in antes and viejo == nuevo:
            continue
        if isinstance(nuevo, dict) and isinstance(viejo, dict) and isinstance(en.get(clave), dict):
            poner_cambios(en[clave], viejo, nuevo)
        else:
            en[clave] = copy.deepcopy(nuevo)


def pedir(metodo: str, ruta: str, *extra: str, cuerpo: dict | None = None) -> tuple[int, dict]:
    datos = ["-H", "Content-Type: application/json", "--data-binary", json.dumps(cuerpo)] if cuerpo is not None else []
    r = subprocess.run(
        ["curl", "-sS", "-m", "90", "-w", "\n%{http_code}", "-X", metodo, *datos, *extra, BASE + ruta], capture_output=True, text=True
    )
    texto, _, codigo = r.stdout.rpartition("\n")
    try:
        d = json.loads(texto) if texto.strip() else {}
    except ValueError:
        d = {"message": texto[:300]}
    return int(codigo or 0), d if codigo != "000" else {"message": r.stderr.strip()}


def exigir(que: str, respuesta: tuple[int, dict]) -> dict:
    codigo, d = respuesta
    if codigo not in (200, 201):
        raise Falla(f"{que}: Roblox contestó {codigo} {json.dumps(d, ensure_ascii=False)[:400]}")
    return d


def con_incluidos(script: Path) -> str:
    """El texto de una prueba. Donde diga --[[incluye src/…]] va ese programa del juego: en la nube no se pueden cargar, sólo copiar."""
    juego = script.resolve().parents[2]
    return re.sub(r"--\[\[incluye (\S+)\]\]", lambda m: (juego / m[1]).read_text("utf-8"), script.read_text("utf-8"))


class Juego:
    def __init__(self, carpeta: str, lugar: str | None):
        self.carpeta = Path(carpeta).resolve()
        cajon = RAIZ / ".herramientas/nube"
        cajon.mkdir(parents=True, exist_ok=True)
        self.ficha, self.buena = cajon / f"{self.carpeta.name}.json", cajon / f"{self.carpeta.name}-buena.rbxlx"
        self.anterior = cajon / f"{self.carpeta.name}-anterior.rbxlx"  # la que estaba publicada antes que ésa
        d = json.loads(self.ficha.read_text()) if self.ficha.exists() else {}
        self.antes = copy.deepcopy(d)
        if lugar:
            if d and d["lugar"] != int(lugar):
                raise Falla(f"este juego ya está ligado al lugar {d['lugar']}; borra {self.ficha} si de verdad cambió")
            u = exigir("buscar el juego", pedir("GET", f"/universes/v1/places/{int(lugar)}/universe"))["universeId"]
            d = {**d, "lugar": int(lugar), "universo": int(u)}
        if not d:
            raise Falla("falta --lugar <número>: es el que sale en el enlace del juego, roblox.com/games/<número>")
        self.d = d
        self.guardar()
        self.sitio = f"/game-runtime/v1/universes/{d['universo']}/places/{d['lugar']}"

    def guardar(self) -> None:
        """Anota sólo lo que esta herramienta cambió: otra puede estar subiendo cosas a la vez, y pisarle lo suyo es perderlo."""
        with open(self.ficha.with_suffix(".turno"), "w") as turno:
            fcntl.flock(turno, fcntl.LOCK_EX)
            anotado = json.loads(self.ficha.read_text()) if self.ficha.exists() else {}
            poner_cambios(anotado, self.antes, self.d)
            aparte = self.ficha.with_suffix(".nueva")
            aparte.write_text(json.dumps(anotado, indent=1))
            aparte.replace(self.ficha)
        self.antes = copy.deepcopy(self.d)

    def materiales(self) -> str:
        """Los materiales hechos con las texturas subidas (herramientas/texturas.py) y la orden de usarlos en lugar de los de fábrica."""
        texturas = self.d.get("texturas") or {}
        ordenes, variantes = "", ""
        for i, (material, t) in enumerate(sorted(texturas.items())):
            ordenes += f'<string name="{material}Name">{PROPIO}</string>'
            props = (
                f'<string name="Name">{PROPIO}</string><token name="BaseMaterial">{MATERIALES[material]}</token>'
                f'<ContentId name="ColorMap"><url>rbxassetid://{t["color"]["id"]}</url></ContentId>'
                f'<token name="MaterialPattern">0</token><float name="StudsPerTile">{t["studs"]}</float>'
            )
            # Sin TexturePackContent a propósito: el celular dibuja bien la imagen suelta (visto en una partida real), y un paquete
            # equivocado la tapa. Entre las versiones 44 y 47 todos llevaron uno con el tablero rosa y verde de Roblox.
            if t.get("brilla"):
                props += f'<Content name="EmissiveMaskContent"><uri>rbxassetid://{t["brilla"]["id"]}</uri></Content><float name="EmissiveStrength">2.2</float>'
            variantes += f'<Item class="MaterialVariant" referent="RBXTEXTURA{i}"><Properties>{props}</Properties></Item>'
        if not variantes:
            return ""
        print(f"Texturas propias: {', '.join(sorted(texturas))}")
        return (
            '<Item class="MaterialService" referent="RBXTEXTURAS"><Properties><string name="Name">MaterialService</string>'
            f"{ordenes}</Properties>{variantes}</Item>"
        )

    def cambio(self, imagen: str, huella: str) -> bool:
        """¿El dibujo que hay en .herramientas/imagenes ya no es el que se subió?"""
        archivo = RAIZ / f".herramientas/imagenes/{imagen}.png"
        return archivo.exists() and hashlib.sha256(archivo.read_bytes()).hexdigest()[:16] != huella

    def revisar_ventas(self, ventas: dict) -> None:
        """Roblox conoce cada cosa que el juego cree que vende. Si no, su ventana de compra no se abriría."""
        from tienda import Lista  # tienda.py también usa éste

        for pases in (False, True):
            lista = Lista(self.d["universo"], pases)
            try:
                lista.leer()
            except Falla as e:
                print(f"OJO  no pude revisar lo que se vende: {e}")
                return
            perdidas = [c for c, numero in ventas.items() if c.startswith("Pase_") == pases and numero not in lista.hay]
            if perdidas:
                raise Falla(f"Roblox no conoce {', '.join(perdidas)}: corre herramientas/tienda.py crear")

    def con_modelos(self, archivo: Path) -> Path:
        """Una copia del juego con sus modelos, texturas e imágenes propios. Esos números dicen de quién es la cuenta: no van a git."""
        ids = {}
        for tipo, m in sorted((self.d.get("modelos") or {}).items()):
            armado = self.carpeta / f"src/server/Fichas/{tipo}.luau"
            if not armado.exists():
                continue  # ya no se usa
            if m["huella"] not in armado.read_text("utf-8")[:300]:
                raise Falla(f"el armado de {tipo} no es el del modelo que está subido: corre herramientas/modelos.py")
            if (m.get("listo") or {}).get("de") != m["id"]:  # sin esto sale sin texturas en los celulares
                raise Falla(f"a {tipo} le falta preparar sus texturas: corre herramientas/hornear.py")
            if "paquete" in m["listo"] and "suelta" not in m:  # la que se ve mientras Roblox le prepara el paquete a cada aparato
                raise Falla(f"a {tipo} le falta su imagen suelta: corre herramientas/modelos.py")
            ids[tipo] = m["listo"]["id"]
        imagenes = {n: x["id"] for n, x in sorted((self.d.get("imagenes") or {}).items())}
        imagenes |= {f"Piel{t}": self.d["modelos"][t]["suelta"] for t in ids if "suelta" in self.d["modelos"][t]}
        canciones = {n: x["id"] for n, x in sorted((self.d.get("canciones") or {}).items())}
        tiempos = self.carpeta / "src/shared/Partituras.luau"
        for n in canciones:  # sus vueltas están en el código: tienen que ser las de esa grabación
            if self.d["canciones"][n]["huella"] not in (tiempos.read_text("utf-8") if tiempos.exists() else ""):
                raise Falla(f"los tiempos de la canción {n} no son los de la que está subida: corre herramientas/canciones.py")
        nota = self.materiales()
        if not ids and not imagenes and not canciones and not nota:
            return archivo
        nota += '<Item class="ServerStorage" referent="RBXPROPIO"><Properties><string name="Name">ServerStorage</string></Properties>'
        paquetes = {t: self.d["modelos"][t]["listo"]["paquete"] for t in ids if "paquete" in self.d["modelos"][t]["listo"]}
        if len(set(paquetes.values())) < len(paquetes):  # dos modelos nunca comparten dibujo: sería la imagen de relleno de Roblox
            raise Falla("hay modelos con el mismo paquete de textura: vuelve a correr herramientas/hornear.py con ellos")
        paquetes |= {f"Material_{m}": x["color"]["id"] for m, x in sorted((self.d.get("texturas") or {}).items())}
        ventas = {clave: x["id"] for clave, x in sorted((self.d.get("ventas") or {}).items())}  # lo que se vende con Robux (herramientas/tienda.py)
        if ventas:
            self.revisar_ventas(ventas)
        for nombre, d in (("Modelos", ids), ("Imagenes", imagenes), ("Canciones", canciones), ("Texturas", paquetes), ("Ventas", ventas)):  # los lee src/server/Plantillas
            nota += (
                f'<Item class="StringValue" referent="RBXPROPIO{nombre.upper()}"><Properties><string name="Name">{nombre}</string>'
                f'<string name="Value">{escape(json.dumps(d))}</string></Properties></Item>'
            )
        nota += "</Item>"
        texto = archivo.read_text("utf-8")
        if 'class="ServerStorage"' in texto or 'class="MaterialService"' in texto or not texto.endswith("</roblox>"):
            raise Falla("el archivo del juego ya trae ServerStorage o MaterialService, o no termina como se espera: no sé dónde poner lo propio")
        copia = self.buena.with_name(f"{self.carpeta.name}-con-modelos.rbxlx")
        copia.write_text(texto[: -len("</roblox>")] + nota + "</roblox>", "utf-8")
        print(f"Modelos propios: {', '.join(ids) or 'ninguno'}")
        print(f"Imágenes propias: {', '.join(imagenes) or 'ninguna'}")
        distintas = [n for n, x in (self.d.get("imagenes") or {}).items() if self.cambio(n, x["huella"])]
        if distintas:
            print(f"OJO  estas imágenes cambiaron aquí y en Roblox sigue la anterior (herramientas/imagenes.py las sube): {', '.join(distintas)}")
        print(f"Canciones propias: {', '.join(canciones) or 'ninguna'}")
        print(f"A la venta con Robux: {len(ventas) or 'nada'}")
        return copia

    def subir(self, archivo: Path, publicada: bool) -> int:
        """Sin publicar, la versión queda guardada en Roblox pero nadie entra a ella. Contesta su número."""
        lugar = self.d["lugar"]
        pet = json.dumps({"assetId": lugar, "assetType": "Place", "published": publicada})
        partes = ("--form-string", "request=" + pet, "--form", f"fileContent=@{archivo};type=application/xml")
        op = exigir("subir", pedir("PATCH", f"/assets/v1/assets/{lugar}", *partes))["operationId"]
        for _ in range(50):
            time.sleep(PAUSA)
            codigo, d = pedir("GET", f"/assets/v1/operations/{op}")
            if codigo == 200 and d.get("done"):
                if "error" in d:
                    raise Falla(f"Roblox rechazó el archivo: {d['error'].get('message')} ({d['error'].get('code')})")
                version = int(d["response"]["revisionId"])
                if publicada:
                    self.d["version"] = version
                    self.guardar()
                return version
        raise Falla("Roblox no terminó de procesar la subida; mira la versión publicada antes de reintentar")

    def publicar(self, archivo: Path, aviso: int) -> None:
        print(f"Publicada la versión {self.subir(archivo, True)}: https://www.roblox.com/games/{self.d['lugar']}")
        if self.buena.exists():
            self.buena.replace(self.anterior)
        shutil.copy(archivo, self.buena)
        if aviso:
            # Sólo los que se quedaron en una versión anterior. El juego les avisa a los que estén adentro (src/server/Actualiza.luau).
            codigo, d = pedir(
                "POST", f"/cloud/v2/universes/{self.d['universo']}:restartServers",
                cuerpo={"closeAllVersions": False, "bleedOffServers": True, "bleedOffDurationMinutes": aviso},
            )
            if codigo == 200:
                print(f"Los servidores con la versión anterior avisan y se reinician en {aviso} min.")
            else:
                print(f"OJO  los servidores viejos no se van a reiniciar solos: Roblox contestó {codigo} {json.dumps(d, ensure_ascii=False)[:300]}")

    def probar(self, scripts: list[Path], version: int | None = None, segundos: int = 90) -> list[str]:
        """Enciende un servidor con esa versión (o la publicada), corre los scripts y lo apaga. Devuelve lo que salió mal."""
        version = version or self.d.get("version")
        if not version:
            raise Falla("todavía no se ha publicado nada con esta herramienta")
        ruta = exigir("encender un servidor", pedir("POST", f"{self.sitio}/versions/{version}/game-servers", cuerpo={"serverType": "TEAM_TEST"}))["path"]
        servidor = f"{self.sitio}/game-servers/{ruta.split('/')[-1]}"
        try:
            for _ in range(40):
                codigo, d = pedir("GET", servidor)
                if codigo == 200 and d.get("status") == "READY":
                    break
                time.sleep(PAUSA * 2)
            else:
                raise Falla(f"el servidor no terminó de encender: {codigo} {d}")
            mal = []
            for nombre, texto in [("registro", REGISTRO)] + [(s.stem, con_incluidos(s)) for s in scripts]:
                tarea = exigir(nombre, pedir("POST", servidor + "/tasks", cuerpo={"script": texto, "timeoutSeconds": segundos}))["path"].split("/")[-1]
                fin = time.time() + segundos + 30
                while time.time() < fin:
                    time.sleep(PAUSA)
                    codigo, d = pedir("GET", f"{servidor}/tasks/{tarea}")
                    if codigo == 200 and d.get("state") not in ("QUEUED", "PROCESSING"):
                        break
                sale = [json.loads(x) if isinstance(x, str) and x[:1] in "[{" else x for x in (d.get("output") or {}).get("results") or []]
                if d.get("state") != "COMPLETE":
                    mal.append(f"{nombre}: {(d.get('error') or {}).get('message') or d}")
                elif nombre == "registro":
                    mal += [f"en el servidor · {x}" for x in (sale[0] if sale else [])]
                else:
                    print(f"  {nombre}: {json.dumps(sale[0], ensure_ascii=False) if sale and not isinstance(sale[0], str) else (sale or ['bien'])[0]}")
            return mal
        finally:
            pedir("DELETE", servidor)

    def partidas(self) -> None:
        u, lugar = self.d["universo"], self.d["lugar"]
        lista = exigir("leer las partidas", pedir("POST", f"/universe-session-metadata-service/v1/universes/{u}/play-sessions/query", cuerpo={})).get("playSessions") or []
        if not lista:
            print("Todavía nadie ha jugado (Roblox tarda unos minutos en anotar cada partida).")
        servidores = {}
        for s in sorted(lista, key=lambda s: s.get("startedTime") or "")[-10:]:
            print(
                f"\n{(s.get('startedTime') or '')[:19]} · {s.get('platform')} {s.get('os')} · versión {s.get('placeVersion')} · "
                f"{(s.get('durationMilliseconds') or 0) / 60000:.1f} min · mínimo {s.get('minFps')} cuadros/s · "
                f"{s.get('clientUsedMemoryMegabytes')} MB de {s.get('clientDeviceRamMegabytes')} · {s.get('exitReason')}"
            )
            job = s.get("jobId")
            servidores[job] = s.get("placeVersion")
            self.registro("su aparato", f"/server-management/v1/universes/{u}/places/{lugar}/game-servers/{job}/client-sessions/{s.get('playSessionId')}/logs", "clientLogs")
        for job, v in servidores.items():
            print(f"\nServidor {str(job)[:8]} (versión {v})")
            self.registro("el servidor", f"/server-management/v1/universes/{u}/places/{lugar}/versions/{v}/game-servers/{job}/logs", "gameServerLogs")

    def registro(self, quien: str, ruta: str, clave: str) -> None:
        cuenta, reportes, pagina = Counter(), [], ""
        for _ in range(5):
            codigo, d = pedir("GET", f"{ruta}?MaxPageSize=100" + (f"&PageToken={pagina}" if pagina else ""))
            if codigo != 200:
                print(f"  {quien}: no se pudo leer el registro ({codigo} {json.dumps(d)[:200]})")
                return
            for x in d.get(clave) or []:
                if (x.get("message") or "").startswith("[Reporte "):  # lo que avisó quien jugaba (menú → Ajustes → Avisar de una falla)
                    reportes.append(x["message"])
                elif (x.get("severity") or 0) >= 2:  # 2 aviso, 3 error
                    cuenta[("ERROR" if x["severity"] >= 3 else "aviso", (x.get("message") or "")[:400], (x.get("stackTrace") or "")[:300])] += 1
            pagina = d.get("nextPageToken")
            if not pagina:
                break
        for mensaje in reversed(reportes):  # Roblox da primero lo más nuevo
            print(f"  {mensaje}")
        if not cuenta:
            print(f"  {quien}: sin errores ni avisos")
        for (tipo, mensaje, pila), n in cuenta.most_common(25):
            print(f"  {quien}: {tipo} ×{n}: {mensaje}" + (f"\n      {pila}" if pila else ""))


def main() -> None:
    args = sys.argv[1:]

    def opcion(nombre: str) -> str | None:
        if nombre not in args:
            return None
        i = args.index(nombre)
        valor = args[i + 1]
        del args[i : i + 2]
        return valor

    lugar, aviso = opcion("--lugar"), int(opcion("--aviso") or 5)
    if len(args) < 2 or args[0] not in ("publicar", "ensayar", "regresar", "probar", "partidas"):
        sys.exit(__doc__)
    juego = Juego(args[1], lugar)
    if args[0] == "partidas":
        return juego.partidas()
    if args[0] == "regresar":
        if not juego.anterior.exists():
            raise Falla("no tengo guardada la versión anterior a la última")
        aparte = juego.anterior.with_suffix(".otra")
        shutil.copy(juego.anterior, aparte)
        juego.publicar(aparte, aviso)
        return aparte.unlink()
    suyas = [Path(a) for a in args[2:]] or sorted(juego.carpeta.glob("pruebas/nube/*.luau"))
    version = None
    if args[0] in ("publicar", "ensayar"):
        subprocess.run([sys.executable, str(RAIZ / "herramientas/construir_lugar.py"), str(juego.carpeta)], check=True)
        nombre = json.loads((juego.carpeta / "default.project.json").read_text("utf-8"))["name"]
        archivo = juego.con_modelos(juego.carpeta / f"{nombre}.rbxlx")
        version = juego.subir(archivo, False)
        print(f"Guardada como versión {version}, sin publicar; la pruebo en un servidor de Roblox…")
    try:
        mal = juego.probar(suyas, version)
    except Falla as e:
        mal = [str(e)]
    if mal:
        print("\n".join("MAL  " + m for m in mal))
        if version:
            print(f"No la publiqué: todos siguen en la versión {juego.d.get('version')}.")
        sys.exit(1)
    print(f"Todo bien en la versión {version or juego.d['version']}")
    if args[0] == "publicar":
        juego.publicar(archivo, aviso)


if __name__ == "__main__":
    try:
        main()
    except Falla as e:
        sys.exit(f"MAL  {e}")
