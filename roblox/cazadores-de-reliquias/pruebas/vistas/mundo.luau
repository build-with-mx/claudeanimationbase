-- Fotos del mapa, los enemigos y la pantalla.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local cam = M.workspace.CurrentCamera
local function ver(x) cam.CFrame = M.CFrame.new(x[1], x[2], x[3]) end
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.grabando = true
local e = J.estado(j)
local function foto(nombre, c, gui) ver(c) M.avanzar(0.4) M.foto({ nombre = nombre, cam = c, gui = gui }) end
foto("refugio", { 0, 14, 62, 0, 5, 0 })
foto("aereo", { -190, 210, 60, 0, 0, -260 })
teletransportar(j, 0, -100) M.avanzar(2.5)
e.entidad.invulnerable = 1e9
foto("ruinas", { 12, 10, -80, 0, 4, -130 })
local g = enemigoCerca(raiz(j).Position, function(x) return x.Name == "Guardian" end)
foto("guardian", { g.Position.X + 5, 6, g.Position.Z + 11, g.Position.X, 3, g.Position.Z })
local s = enemigoCerca(raiz(j).Position, function(x) return x.Name == "Espiritu" end)
foto("espiritu", { s.Position.X + 4, 5, s.Position.Z + 9, s.Position.X, 3.5, s.Position.Z })
teletransportar(j, 0, -505) M.avanzar(2)
local b = M.workspace.Enemigos.Coloso
foto("coloso", { b.Position.X + 8, 9, b.Position.Z + 40, b.Position.X, 13, b.Position.Z })
teletransportar(j, 0, 175) M.avanzar(1)
foto("zonaroja", { 0, 16, 150, 0, 4, 230 })
teletransportar(j, 0, 30) M.avanzar(1)
-- pantalla en PC y en celular
for f, r in { Fuego = 3, Martillo = 5, Hielo = 2, Rayo = 8, Lanza = 4, Sombra = 6 } do e.partida.objetos[f .. "|" .. r] = true end
M.lanzarEn("servidor", function() J.darObjeto(j, "Espada", 7, "Cofre infernal") J.darMonedas(j, 640) end)
M.remoto(j, "Equipar", "Espada|7") M.avanzar(0.4) M.remoto(j, "Equipar", "Fuego|3") M.avanzar(0.4)
M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
foto("pc", { 0, 12, 52, 0, 4, 20 }, j)
M.avanzar(4)
local function abrir(texto)
	for _, x in j.PlayerGui:FindFirstChild("Reliquias"):GetDescendants() do
		if x.ClassName == "TextButton" and string.find(x.Text, texto, 1, true) then M.lanzarEn(j, function() x.Activated:Fire() end) return end
	end
end
M.pulsar(j, "Menu")
for _, t in { "Reliquias", "Habilidades", "Atributos", "Botín", "Tienda" } do abrir(t) foto("menu-" .. t, { 0, 12, 52, 0, 4, 20 }, j) end
M.pulsar(j, "Menu")
cam.ViewportSize = { X = 812, Y = 375 }
M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.Touch
foto("celular", { 0, 12, 52, 0, 4, 20 }, j)
fin()
