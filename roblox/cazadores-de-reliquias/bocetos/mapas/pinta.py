"""Dibuja las opciones desde arriba:  python3 pinta.py [A B hoy]"""
import json, subprocess, sys, shutil
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import geo
S = Path("/tmp/claude-0/s/223692685799/scratchpad"); JU = S/"mapas/roblox/cazadores-de-reliquias"; VI = S/"mapas/.herramientas/vista"
def lua(v):
    if isinstance(v, dict): return "{ " + ", ".join(f"{k} = {lua(x)}" for k, x in v.items()) + " }"
    if isinstance(v, (list, tuple)): return "{ " + ", ".join(lua(x) for x in v) + " }"
    return json.dumps(v)
for k in ("gorgona", "tiempo", "fenix", "leviatan", "viento", "cazador"):
    f = S/f"ideas/{k}/roblox/cazadores-de-reliquias/src/server/Idea.luau"; d = JU/f"src/server/Idea_{k}.luau"
    if f.exists() and len(f.read_text().splitlines()) > 40: shutil.copy(f, d)
    elif d.exists(): d.unlink()
ESCENA = '''
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local L = M.game:GetService("Lighting")
for _, x in L:GetDescendants() do
	if x:IsA("Atmosphere") then x.Density, x.Haze = 0, 0 end
	if x:IsA("ColorCorrectionEffect") or x:IsA("BloomEffect") then x.Enabled = false end
end
L.ClockTime, L.Brightness = 14, 2.4
L.Ambient, L.OutdoorAmbient = M.Color3.fromRGB(120, 120, 130), M.Color3.fromRGB(150, 150, 160)
local mapa = M.workspace.Mapa
-- los escondites no salen en el mapa
for _, x in mapa:GetChildren() do
	if x:GetAttribute("Escondida") then
		local c = x.Position
		for _, p in mapa:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "Suelo" and p.Name ~= "Acantilado" and p.Name ~= "Limite" and p.Size.Magnitude < 60 then
				local d = p.Position - c
				if math.abs(d.X) < 19 and math.abs(d.Z) < 19 then p:Destroy() end
			end
		end
	end
end
M.modulo("ServerScriptService/Juego/Opcion").armar("%(nombre)s", %(geo)s, mapa)
local n, quitadas = 0, 0
for _, p in mapa:GetDescendants() do
	if p:IsA("BasePart") then
		n += 1
		local cf, s = p.CFrame, p.Size
		local alto = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
		local ancha = s.X * s.Y * s.Z / math.max(alto, 0.1) > 60
		local de = p.Parent.Name
		local nuevo = de == "Escena" or string.find(de, "Jefe_") and de ~= "Jefe_guardian" and de ~= "Jefe_faraon" and de ~= "Jefe_guerra"
		if not nuevo and p.Name ~= "Acantilado" and p.Name ~= "Copa" and p.Name ~= "Puerta" and p.Name ~= "Hoja" and p.Name ~= "Vela" and (string.find(p.Name, "Techo") or p.Name == "Rayo" or p.Name == "Piramide" and de == "Jefe_faraon" or p.Name == "PuntaDeOro" or (cf.Position.Y - alto / 2 > 13 and ancha)) then p:Destroy() quitadas += 1 end
	end
end
for _, e in M.workspace.Enemigos:GetChildren() do e:Destroy() end
-- de día y desde arriba, los focos de los escenarios nuevos queman el dibujo; el sol de la Gorgona va detrás de su muro
for _, k in { "gorgona", "tiempo", "fenix", "leviatan", "viento", "cazador" } do
	local f = mapa:FindFirstChild("Jefe_" .. k)
	for _, x in if f then f:GetDescendants() else {} do
		if x:IsA("Light") then x.Enabled = false end
		if x:IsA("BasePart") and math.min(x.Color.R, x.Color.G, x.Color.B) > 0.55 then x.Color = x.Color:Lerp(M.Color3.new(0, 0, 0), if k == "gorgona" then 0.3 else 0.12) end
		if k == "gorgona" and (x.Name == "Sol" or x.Name == "Rayo") then x:Destroy() end
	end
end
-- el eclipse de la fortaleza queda detrás de sus muros: visto desde arriba sólo estorba
local campo = mapa:FindFirstChild("Jefe_guerra")
if campo then
	local q = (%(geo)s).jefes.guerra
	local b = M.CFrame.new(q[1], 0, q[2]) * M.CFrame.Angles(0, math.rad(q[3]), 0)
	for _, p in campo:GetDescendants() do if p:IsA("BasePart") and b:PointToObjectSpace(p.Position).Z < -118 then p:Destroy() end end
end
print("piezas dibujadas", n - quitadas)
M.workspace.CurrentCamera.ViewportSize = { X = %(w)d, Y = %(h)d }
M.foto({ nombre = "plano", plano = true, de = j, campo = %(campo).4f, lejos = 60000, cam = { %(cx).2f, 6000, %(cz).2f + 0.1, %(cx).2f, 0, %(cz).2f } })
fin()
'''
import math
# la cámara va a 6000 de alto: así lo alto casi no se inclina hacia las orillas
v = S/"mapas/herramientas/simulador/vista.mjs"; t = v.read_text()
t = t.replace("f.plano?500:.1,2000)", "f.plano?5000:.1,f.plano?6400:2000)"); v.write_text(t)
quienes = [a for a in sys.argv[1:] if a in "AB"] or ["A", "B"]
for q in quienes:
    o = getattr(geo, q); x0, x1, z0, z1 = o["vista"]
    w, h = round((x1-x0)*geo.ESCALA), round((z1-z0)*geo.ESCALA)
    datos = dict(nombre=q, geo=lua(dict(jefes=o["jefes"], rutas=o["rutas"])), w=w, h=h, cx=(x0+x1)/2, cz=(z0+z1)/2, campo=math.degrees(2*math.atan((z1-z0)/2/6000)))
    (JU/f"pruebas/vistas/opcion{q}.luau").write_text(ESCENA % datos)
r = subprocess.run(["python3", "herramientas/simulador/simular.py", "roblox/cazadores-de-reliquias", *[f"opcion{q}" for q in quienes], "--vista"], cwd=S/"mapas", capture_output=True, text=True)
print((r.stdout + r.stderr)[-2500:])
