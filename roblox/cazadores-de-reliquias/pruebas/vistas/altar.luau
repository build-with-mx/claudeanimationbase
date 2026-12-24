-- El ritual de unir un poder, desde la cámara de quien lo hace y desde afuera.
M.ponerImagenes(iconos())
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 640, Y = 360 }
local e = J.estado(j)
M.lanzarEn("servidor", function() J.darObjeto(j, "Fuego", 2, "p") J.darObjeto(j, "Rayo", 6, "p") J.darObjeto(j, "Sombra", 7, "p") end)
e.partida.monedas = 5000
local altar
for _, x in M.workspace.Mapa:GetChildren() do if x.Name == "AltarPoderes" and x:FindFirstChild("Vincular") then altar = x end end
local p = altar.Position
teletransportar(j, p.X, p.Z + 9) mirar(j, p)
M.avanzar(2)
M.foto({ nombre = "altar", de = j, cam = { p.X + 14, 11, p.Z + 22, p.X, 5, p.Z } })
for _, f in { "Rayo", "Sombra" } do
	e.partida.proximoCambio = 0
	M.grabando = true
	M.remoto(j, "Vincular", f)
	local hecho = 0
	for k, t in { 0.4, 0.9, 1.3, 1.45, 1.8, 2.6 } do
		M.avanzar(t - hecho)
		hecho = t
		if k % 2 == 1 then M.foto({ nombre = f .. "-suya-" .. t, gui = j }) else M.foto({ nombre = f .. "-fuera-" .. t, de = j, cam = { p.X + 13, 8, p.Z + 24, p.X, 6, p.Z + 4 } }) end
	end
	M.avanzar(3)
end
fin()
