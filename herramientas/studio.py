#!/usr/bin/env python3
"""Habla con el Roblox Studio abierto en ESTA computadora, por el servidor MCP que Studio trae (Asistente → … →
Gestionar servidores MCP → Habilitar Studio como servidor MCP). Se corre en la computadora donde está Studio.

    python studio.py lista                                  # qué puede hacer
    python studio.py ver <herramienta>                      # qué datos pide una
    python studio.py <herramienta> '{"dato": "valor"}'      # usarla (también con @archivo.json)
    python studio.py varias pasos.json                      # [["herramienta", {…}], …] en una sola conexión
    python studio.py luau <Edit|Server|Client> archivo.luau # ejecutar un archivo en Studio

Si sólo hay un Studio abierto, pone solo su `studio_id`. Las imágenes y videos que regrese se guardan junto a donde se corre.
Sólo usa la biblioteca estándar de Python. `STUDIO_MCP` permite apuntarlo a otro programa (para probar esta herramienta).
"""
import base64
import json
import os
import queue
import re
import shlex
import subprocess
import sys
import threading
import time
from pathlib import Path


def programa() -> list[str]:
    otro = os.environ.get("STUDIO_MCP")
    if otro:
        return shlex.split(otro)
    if os.name == "nt":
        ruta = Path(os.path.expandvars(r"%LOCALAPPDATA%\Roblox\mcp.bat"))
        if not ruta.exists():
            sys.exit(f"No encuentro {ruta}. Abre Roblox Studio actualizado y prende «Habilitar Studio como servidor MCP».")
        return ["cmd.exe", "/c", str(ruta)]
    return ["/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"]


class Studio:
    def __init__(self) -> None:
        self.p = subprocess.Popen(programa(), stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.llega: queue.Queue = queue.Queue()
        self.quejas: list[str] = []
        self.id = 0
        self.studio = None
        threading.Thread(target=self._leer, daemon=True).start()
        threading.Thread(target=self._leer_quejas, daemon=True).start()
        self.pedir("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "studio.py", "version": "1"}}, 30)
        self._mandar({"jsonrpc": "2.0", "method": "notifications/initialized"})
        self.herramientas = {h["name"]: h for h in self.pedir("tools/list", {}, 30)["tools"]}

    def _leer(self) -> None:
        for linea in self.p.stdout:
            linea = linea.strip()
            if linea.startswith(b"{"):
                self.llega.put(json.loads(linea.decode("utf-8", "replace")))
        self.llega.put(None)

    def _leer_quejas(self) -> None:
        for linea in self.p.stderr:
            self.quejas = (self.quejas + [linea.decode("utf-8", "replace").rstrip()])[-20:]

    def _mandar(self, m: dict) -> None:
        try:
            self.p.stdin.write(json.dumps(m, ensure_ascii=False).encode("utf-8") + b"\n")
            self.p.stdin.flush()
        except OSError:  # se cerró: `pedir` lo cuenta
            pass

    def pedir(self, metodo: str, datos: dict, espera: float = 180) -> dict:
        self.id += 1
        self._mandar({"jsonrpc": "2.0", "id": self.id, "method": metodo, "params": datos})
        fin = time.time() + espera
        while True:
            try:
                m = self.llega.get(timeout=max(0.1, fin - time.time()))
            except queue.Empty:
                sys.exit(f"Studio no contestó a «{metodo}» en {espera:.0f} s. " + " | ".join(self.quejas[-3:]))
            if m is None:
                sys.exit("Se cerró la conexión con Studio. " + " | ".join(self.quejas[-5:]))
            if m.get("id") == self.id and "method" not in m:
                if "error" in m:
                    raise RuntimeError(m["error"].get("message", str(m["error"])))
                return m["result"]
            if "method" in m and "id" in m:  # algo que nos pide el servidor: no lo ofrecemos
                self._mandar({"jsonrpc": "2.0", "id": m["id"], "error": {"code": -32601, "message": "no disponible"}})

    def usar(self, nombre: str, datos: dict) -> bool:
        """Usa una herramienta, enseña lo que regresa y dice si salió bien."""
        h = self.herramientas.get(nombre)
        if not h:
            sys.exit(f"Studio no tiene «{nombre}». Tiene: {', '.join(sorted(self.herramientas))}")
        if "studio_id" in h.get("inputSchema", {}).get("properties", {}) and "studio_id" not in datos:
            datos = {"studio_id": self.cual(), **datos}
        r = self.pedir("tools/call", {"name": nombre, "arguments": datos})
        for i, c in enumerate(r.get("content", [])):
            if c.get("type") == "text":
                print(c["text"])
            elif "data" in c:
                fin = re.sub(r"[^a-z0-9]", "", c.get("mimeType", "bin").split("/")[-1].lower()) or "bin"
                f = Path(f"{nombre}-{int(time.time() * 1000)}-{i}.{fin}")
                f.write_bytes(base64.b64decode(c["data"]))
                print(f"guardado: {f.resolve()}")
            else:
                print(json.dumps(c, ensure_ascii=False)[:4000])
        if r.get("isError"):
            print("(Studio dice que esto falló)")
        return not r.get("isError")

    def cual(self) -> str:
        """El `studio_id` del único Studio abierto."""
        if not self.studio:
            r = self.pedir("tools/call", {"name": "list_roblox_studios", "arguments": {}})
            texto = "\n".join(c.get("text", "") for c in r.get("content", []))
            try:
                d = json.loads(texto)
            except ValueError:
                d = None
            lista = d if isinstance(d, list) else next((v for v in d.values() if isinstance(v, list)), []) if isinstance(d, dict) else []
            ids = [str(x.get("studio_id") or x.get("id")) for x in lista if isinstance(x, dict) and (x.get("studio_id") or x.get("id"))]
            if len(ids) != 1:
                sys.exit(f"Di cuál Studio con «studio_id»; abiertos:\n{texto}")
            self.studio = ids[0]
        return self.studio

    def cerrar(self) -> None:
        try:
            self.p.stdin.close()
        except OSError:
            pass
        try:
            self.p.wait(5)
        except subprocess.TimeoutExpired:
            self.p.kill()


def datos_de(t: str) -> dict:
    return json.loads(Path(t[1:]).read_text("utf-8") if t.startswith("@") else t)


def main() -> None:
    for salida in (sys.stdout, sys.stderr):
        salida.reconfigure(encoding="utf-8", errors="replace")
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    s = Studio()
    bien = True
    try:
        if a[0] == "lista":
            for n, h in sorted(s.herramientas.items()):
                print(f"{n}: {(h.get('description') or '').strip().splitlines()[0][:150] if h.get('description') else ''}")
        elif a[0] == "ver":
            print(json.dumps(s.herramientas.get(a[1]), ensure_ascii=False, indent=1))
        elif a[0] == "varias":
            for nombre, datos in datos_de("@" + a[1]):
                print(f"== {nombre}")
                bien = s.usar(nombre, datos) and bien
        elif a[0] == "luau":
            h = s.herramientas["execute_luau"]["inputSchema"]["properties"]
            codigo = next((k for k in ("code", "luau_code", "source", "script", "command") if k in h), "code")
            bien = s.usar("execute_luau", {codigo: Path(a[2]).read_text("utf-8"), "datamodel_type": a[1]})
        else:
            bien = s.usar(a[0], datos_de(a[1]) if len(a) > 1 else {})
    finally:
        s.cerrar()
    sys.exit(0 if bien else 1)


if __name__ == "__main__":
    main()
