#!/usr/bin/env python3
"""Deja listas para los celulares las texturas de los modelos y de los materiales ya subidos.

    python3 herramientas/hornear.py roblox/<juego> [Tipo …]     # lo que falte; se corre después de modelos.py y texturas.py

Por qué existe: los aparatos de los jugadores no leen las texturas sueltas de una SurfaceAppearance o un MaterialVariant, sino un
paquete ya preparado (TexturePack) que normalmente hornea Studio al publicar. Publicar por la nube no lo hace: en Studio todo se ve
bien y en el juego real salen piezas lisas y el aviso «Failed to load … PBR textures may not be visible in game».

Aquí una tarea oficial de Luau abre cada modelo subido y lo publica otra vez con AssetService:CreatePlatformContentAsync, que sí
hornea; el juego usa el nuevo. A cada material del mapa se le presta el paquete de una pieza con su mismo dibujo.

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
local sale = { modelos = {}, materiales = {} }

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
local function editable(id) -- las pieles hechas por código sólo aceptan imágenes editables; al publicarlas se vuelven imágenes normales
	return Content.fromObject(Assets:CreateEditableImageAsync(Content.fromUri(`rbxassetid://{id}`)))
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

local falta, muestra = table.clone(datos.modelos), nil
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
if #datos.materiales > 0 then
	local ok, e = pcall(function()
		local caja = insistir(function() return Insert:LoadAsset(datos.muestra) end)
		local pieza = caja:FindFirstChildWhichIsA("MeshPart", true)
		pieza:ClearAllChildren()
		local m = Instance.new("Model")
		m.Name = "Materiales"
		for _, d in datos.materiales do
			local bien, x = pcall(insistir, function()
				local mapas = { ColorMap = editable(d.color) }
				if d.brilla then
					mapas.EmissiveMask = editable(d.brilla)
				end
				return Assets:CreateSurfaceAppearanceAsync(mapas)
			end)
			if bien then
				local p = pieza:Clone()
				p.Name = d.material
				x.Parent = p
				p.Parent = m
			else
				sale.materiales[d.material] = { error = tostring(x) }
			end
		end
		local id = publicar(m, datos.nombre)
		local nuevo = insistir(function() return Insert:LoadAsset(id) end)
		for _, x in pieles(nuevo) do
			sale.materiales[x.Parent.Name] = { trozo = paquetes({ x }) }
		end
	end)
	if not ok then
		for _, d in datos.materiales do
			sale.materiales[d.material] = sale.materiales[d.material] or { error = tostring(e) }
		end
	end
end
return Http:JSONEncode(sale)
"""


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
    modelos, texturas = juego.d.get("modelos") or {}, juego.d.get("texturas") or {}
    nombre = juego.carpeta.name
    faltan = [
        {"tipo": t, "id": m["id"], "nombre": f"{nombre} · {t} (listo)"[:50]}
        for t, m in sorted(modelos.items())
        if (t in pide if pide else (m.get("listo") or {}).get("de") != m["id"])
    ]
    mat = []
    for k, t in sorted(texturas.items()):
        firma = [t["color"]["id"], (t.get("brilla") or {}).get("id")]
        if (k in pide) if pide else (t.get("paquete") or {}).get("de") != firma:
            mat.append({"material": k, "color": firma[0], **({"brilla": firma[1]} if firma[1] else {})})
    if not faltan and not mat:
        print("  todo está listo")
        return
    mal = []
    for i in range(0, max(1, len(faltan)), POR_TAREA):
        parte = faltan[i : i + POR_TAREA]
        datos = {"modelos": parte, "materiales": mat if i == 0 else [], "muestra": next(iter(modelos.values()))["id"], "nombre": f"{nombre} · materiales (listo)"}
        d = json.loads(tarea(juego, GUION.replace("@DATOS@", json.dumps(datos)).replace("@VEZ@", str(A_LA_VEZ))))
        for p in parte:
            r = d["modelos"].get(p["tipo"]) or {"error": "no contestó"}
            tiene = paquetes(r.get("trozo") or "") if "error" not in r else []
            if "error" in r or len(tiene) != r["pieles"]:
                mal.append(f"{p['tipo']}: {r.get('error') or 'quedó sin su paquete de textura'}")
                continue
            modelos[p["tipo"]]["listo"] = {"id": int(r["id"]), "de": p["id"], **({"paquete": int(tiene[0])} if tiene else {})}
            print(f"  {p['tipo']}: listo ({r['pieles']} piezas, {len(set(tiene))} textura)")
        for x in datos["materiales"]:
            r = (d["materiales"] or {}).get(x["material"]) or {"error": "no contestó"}
            tiene = paquetes(r.get("trozo") or "")
            if len(tiene) != 1:
                mal.append(f"material {x['material']}: {r.get('error') or 'quedó sin su paquete de textura'}")
                continue
            texturas[x["material"]]["paquete"] = {"id": int(tiene[0]), "de": [x["color"], x.get("brilla")]}
            print(f"  material {x['material']}: listo")
        juego.guardar()
    print("  Roblox tarda horas en repartir una textura recién preparada: conviene hacerlo mucho antes de publicar.")
    if mal:
        raise Falla("vuelve a correrlo, faltó: " + " · ".join(mal))


if __name__ == "__main__":
    try:
        main()
    except Falla as e:
        sys.exit(f"MAL  {e}")
