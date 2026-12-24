-- La tira de arriba: misión, subir de nivel, vencer a alguien, premio y «no se puede», en celular y en computadora, peleando.
M.ponerImagenes(iconos())
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local j, b = M.entrar("Ana"), M.entrar("Beto")
robot(j) robot(b)
M.avanzar(3)
local camara = M.workspace.CurrentCamera
for _, q in { { "cel", 844, 390, "Touch" }, { "pc", 1280, 720, "KeyboardAndMouse" }, { "tablet", 1180, 820, "Touch" } } do
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput[q[4]]
	camara.ViewportSize = { X = q[2], Y = q[3] }
	J.estado(j).entidad.invulnerable = 1e9
	teletransportar(j, -50, -156) teletransportar(b, -44, -166) M.avanzar(9)
	mirar(j, v3(-50, 3, -174))
	local r = raiz(j).Position
	local function foto(nombre) M.foto({ nombre = q[1] .. "-" .. nombre, de = j, gui = j, cam = { r.X + 2, r.Y + 5, r.Z + 13, r.X, r.Y + 1.5, r.Z - 6 } }) end
	foto("mision")
	M.lanzarEn("servidor", function() J.darExp(j, 400) end) M.avanzar(0.5) foto("nivel") M.avanzar(9)
	M.lanzarEn("servidor", function()
		Combate.efecto("victoria", raiz(b).Position, { quien = j.UserId, victima = b.UserId, nombre = "Beto", pos = raiz(b).Position, meme = "patito" })
		J.aviso(j, "⚔️ Venciste a Beto · +120 monedas", "nivel", "victoria")
	end)
	M.avanzar(0.5) foto("victoria") M.avanzar(4)
	M.lanzarEn("servidor", function() J.darObjeto(j, "Rayo", 4, "Cofre infernal") end) M.avanzar(0.5) foto("premio") M.avanzar(9)
	M.lanzarEn("servidor", function() J.aviso(j, "🔒 Meteoro se desbloquea con Fuego en nivel 9", "mal") end) M.avanzar(0.3) foto("mal") M.avanzar(3)
end
fin()
