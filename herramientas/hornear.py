#!/usr/bin/env python3
"""Deja listas para los celulares las texturas de los modelos ya subidos.

    python3 herramientas/hornear.py roblox/<juego> [Tipo …]     # lo que falte; se corre después de modelos.py

Por qué existe: los aparatos de los jugadores no leen las texturas sueltas de una SurfaceAppearance, sino un paquete ya preparado
(TexturePack) que normalmente hornea Studio al publicar. Publicar por la nube no lo hace: en Studio todo se ve bien y en el juego
real salen piezas lisas y el aviso «Failed to load … PBR textures may not be visible in game».

Aquí una tarea oficial de Luau abre cada modelo subido y lo publica otra vez con AssetService:CreatePlatformContentAsync, que sí
hornea; el juego usa el nuevo.

Los materiales del mapa (MaterialVariant) NO pasan por aquí: el celular dibuja bien su imagen suelta. Una vez se les quiso prestar un
paquete hecho con EditableImage; en el servidor de Roblox esa función está cerrada y, sin avisar, guarda en su lugar la imagen de
relleno: el piso del juego salió como un tablero rosa y verde.

Los números se guardan en .herramientas/nube/<juego>.json, que no va a git. Necesita `assets` y `luau-execution-session`.
"""

import base64
import json
import re
import struct
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from nube import Falla, Juego, pedir  # noqa: E402

A_LA_VEZ = 2  # modelos que se publican a la vez dentro de una tarea: con más, Roblox contesta «demasiadas subidas»
POR_TAREA = 14
GUION = """
local Assets, Insert = game:GetService("AssetService"), game:GetService("InsertService")
local Serie, Texto, Http = game:GetService("SerializationService"), game:GetService("EncodingService"), game:GetService("HttpService")
local datos = Http:JSONDecode([==[@DATOS@]==])
local sale = { modelos = {} }

local function insistir(f)
	local ultimo
	for i = 1, 6 do
		local ok, r = pcall(f)
		if ok then
			return r
		end
		ultimo = if type(r) == "table" then `{r.Code}: {r.Message}` else tostring(r)
		task.wait(math.max(i * 4, if type(r) == "table" and type(r.RetryAfter) == "number" then r.RetryAfter else 0))
	end
	error(ultimo, 0)
end
local function publicar(cosa, nombre)
	local listo = insistir(function()
		return Assets:CreatePlatformContentAsync(cosa, Enum.AssetType.Model, { Name = nombre, Description = "Pieza del juego", CreatorId = game.CreatorId, IsPackage = false })
	end)
	return tonumber(string.match(listo.Uri, "(%d+)"))
end
local function pieles(m)
	local l = {}
	for _, x in m:GetDescendants() do
		if x:IsA("SurfaceAppearance") then
			table.insert(l, x)
		end
	end
	return l
end
-- El pedazo del archivo donde van los paquetes de textura de esas pieles; lo lee hornear.py
local function paquetes(l)
	local b = Serie:SerializeInstancesAsync(l)
	local i = 32
	while i < buffer.len(b) do
		local c, u = buffer.readu32(b, i + 4), buffer.readu32(b, i + 8)
		local n = if c == 0 then u else c
		if string.find(buffer.readstring(b, i + 16, n), "TexturePackContent", 1, true) then
			local t = buffer.create(16 + n)
			buffer.copy(t, 0, b, i, 16 + n)
			return buffer.tostring(Texto:Base64Encode(t))
		end
		i += 16 + n
	end
	return ""
end

local falta = table.clone(datos.modelos)
local function trabajar()
	while #falta > 0 do
		local d = table.remove(falta)
		local ok, e = pcall(function()
			local caja = insistir(function() return Insert:LoadAsset(d.id) end)
			for _, x in pieles(caja) do
				if string.find(x.Parent.Name, "_luz%d*$") then
					x:Destroy() -- lo que alumbra no lleva textura
				else
					x.ResampleMode = Enum.ResamplerMode.Pixelated
				end
			end
			for _, x in caja:GetDescendants() do
				if x:IsA("MeshPart") then
					x.CollisionFidelity = Enum.CollisionFidelity.Box -- con lo esculpido nadie choca (chocan sus bloques): si no, guarda en memoria su forma completa
					if math.max(x.Size.X, x.Size.Z) * d.crece > 150 then -- lo que mide ya en el juego
						x.RenderFidelity = Enum.RenderFidelity.Precise -- visto de lejos, Roblox simplificaría un río y se saldría de su cauce; el juego no puede cambiarlo
					end
				end
			end
			local id = publicar(caja, d.nombre)
			local nuevo = insistir(function() return Insert:LoadAsset(id) end)
			local l = pieles(nuevo)
			sale.modelos[d.tipo] = { id = id, pieles = #l, trozo = if #l > 0 then paquetes(l) else "" }
		end)
		if not ok then
			sale.modelos[d.tipo] = { error = tostring(e) }
		end
	end
end
local vivos = 0
for _ = 1, @VEZ@ do
	vivos += 1
	task.spawn(function()
		trabajar()
		vivos -= 1
	end)
end

while vivos > 0 do
	task.wait(0.2)
end
return Http:JSONEncode(sale)
"""


def cuanto_crecen(carpeta: Path) -> dict[str, float]:
    """Las veces que el juego agranda cada juego de piezas (la tabla JUEGOS de Plantillas.luau)."""
    f = carpeta / "src/server/Plantillas.luau"
    t = re.search(r"\nlocal JUEGOS[^=]*= \{(.*?)\n\}", f.read_text("utf-8"), re.S) if f.exists() else None
    return {n: float(v) for n, v in re.findall(r"(\w+) = ([\d.]+)", t.group(1))} if t else {}


def lz4(d: bytes, mide: int) -> bytes:
    o, i = bytearray(), 0
    while i < len(d):
        t = d[i]
        i += 1
        largo = t >> 4
        if largo == 15:
            while True:
                largo += d[i]
                i += 1
                if d[i - 1] != 255:
                    break
        o += d[i : i + largo]
        i += largo
        if i >= len(d):
            break
        atras, repite = d[i] | d[i + 1] << 8, t & 15
        i += 2
        if repite == 15:
            while True:
                repite += d[i]
                i += 1
                if d[i - 1] != 255:
                    break
        for _ in range(repite + 4):
            o.append(o[-atras])
    if len(o) != mide:
        raise Falla("no entiendo cómo contestó Roblox las texturas")
    return bytes(o)


def paquetes(trozo: str) -> list[str]:
    """Los números de los paquetes de textura que trae un pedazo de .rbxm (uno por piel)."""
    if not trozo:
        return []
    b = base64.b64decode(trozo)
    c, u = struct.unpack("<II", b[4:12])
    return [x.decode() for x in re.findall(rb"rbxassetid://(\d+)", lz4(b[16 : 16 + c], u) if c else b[16 : 16 + u])]


def tarea(juego: Juego, guion: str, segundos: int = 290) -> str:
    """Corre un guion en una tarea oficial de Luau, sobre la versión publicada, y devuelve lo que contestó. No publica el juego."""
    sitio = f"/cloud/v2/universes/{juego.d['universo']}/places/{juego.d['lugar']}/versions/{juego.d['version']}/luau-execution-session-tasks"
    for _ in range(15):
        codigo, d = pedir("POST", sitio, cuerpo={"script": guion, "timeout": f"{segundos}s"})
        if codigo != 429:
            break
        time.sleep(12)  # Roblox sólo deja encender unas cuantas por minuto
    if codigo not in (200, 201):
        raise Falla(f"no se pudo encender la tarea: {codigo} {json.dumps(d)[:300]}")
    ruta, fin = d["path"], time.time() + segundos + 90
    while time.time() < fin:
        time.sleep(2)
        codigo, d = pedir("GET", f"/cloud/v2/{ruta}")
        if codigo == 200 and d.get("state") not in ("QUEUED", "PROCESSING", "STATE_UNSPECIFIED"):
            break
    if d.get("state") != "COMPLETE":
        raise Falla(f"la tarea no terminó: {d.get('state')} {json.dumps(d.get('error'))[:300]}")
    return ((d.get("output") or {}).get("results") or [""])[0]


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    juego, pide = Juego(sys.argv[1], None), sys.argv[2:]
    modelos = juego.d.get("modelos") or {}
    nombre, crece = juego.carpeta.name, cuanto_crecen(juego.carpeta)
    faltan = [
        {"tipo": t, "id": m["id"], "nombre": f"{nombre} · {t} (listo)"[:50], "crece": crece.get(t, 1)}
        for t, m in sorted(modelos.items())
        if (t in pide if pide else (m.get("listo") or {}).get("de") != m["id"])
    ]
    if not faltan:
        print("  todo está listo")
        return
    fichas = juego.carpeta / "src/server/Fichas"
    viejos = [f["tipo"] for f in faltan if (a := fichas / f"{f['tipo']}.luau").exists() and modelos[f["tipo"]]["huella"] not in a.read_text("utf-8")[:300]]
    if viejos:
        raise Falla(f"lo que hay en Roblox no es lo último de {', '.join(viejos)}: primero súbelo con modelos.py")
    mal = []
    for i in range(0, len(faltan), POR_TAREA):
        parte = faltan[i : i + POR_TAREA]
        d = json.loads(tarea(juego, GUION.replace("@DATOS@", json.dumps({"modelos": parte})).replace("@VEZ@", str(A_LA_VEZ))))
        for p in parte:
            r = d["modelos"].get(p["tipo"]) or {"error": "no contestó"}
            tiene = paquetes(r.get("trozo") or "") if "error" not in r else []
            if "error" in r or len(tiene) != r["pieles"]:
                mal.append(f"{p['tipo']}: {r.get('error') or 'quedó sin su paquete de textura'}")
                continue
            otro = next((t for t, m in modelos.items() if t != p["tipo"] and tiene and (m.get("listo") or {}).get("paquete") == int(tiene[0])), None)
            if otro:  # dos dibujos distintos nunca caen en el mismo paquete: es la imagen de relleno de Roblox
                mal.append(f"{p['tipo']}: salió con el mismo paquete que {otro}")
                continue
            modelos[p["tipo"]]["listo"] = {"id": int(r["id"]), "de": p["id"], **({"paquete": int(tiene[0])} if tiene else {})}
            print(f"  {p['tipo']}: listo ({r['pieles']} piezas, {len(set(tiene))} textura)")
        juego.guardar()
    print("  Roblox tarda horas en repartir una textura recién preparada: conviene hacerlo mucho antes de publicar.")
    if mal:
        raise Falla("vuelve a correrlo, faltó: " + " · ".join(mal))


if __name__ == "__main__":
    try:
        main()
    except Falla as e:
        sys.exit(f"MAL  {e}")
