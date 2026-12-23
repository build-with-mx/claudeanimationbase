-- Los cuatro cofres: cerrado de frente y de lado, abriéndose y vacío. Al final, los anuncios en celular y en computadora.
do
	local modelos = {}
	for _, t in { "CofreComun", "CofreRaro", "CofreInfernal", "CofreElegido" } do modelos[t] = piezasDe(t) end
	M.ponerModelos(modelos)
end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 640, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
for _, q in { { "elegido", "Elegido" }, { "comun1", "Comun" }, { "raro1", "Raro" }, { "infernal2", "Infernal" } } do
	local c
	for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("CofreId") == q[1] then c = x end end
	local pie = c.CFrame * M.CFrame.new(0, -c.Size.Y / 2, 0)
	local lejos = (pie * M.CFrame.new(3, 0, -16)).Position
	teletransportar(j, lejos.X, lejos.Z) M.avanzar(1.2)
	local function foto(nombre, x, y, z, campo)
		local ojo, mira = (pie * M.CFrame.new(x, y, z)).Position, (pie * M.CFrame.new(0, if q[2] == "Elegido" then 3 else 2.2, 0)).Position
		M.foto({ nombre = q[2] .. nombre, de = j, campo = campo or 42, cam = { ojo.X, ojo.Y, ojo.Z, mira.X, mira.Y, mira.Z } })
	end
	foto("-1", 0, 4, -13)
	foto("-2", -9, 6, -9)
	abrirCofre(j, q[1])
	raiz(j).CFrame = M.CFrame.new(lejos.X, 3, lejos.Z)
	foto("-3", -5, 7, -11)
	M.avanzar(0.35) foto("-4", -5, 7, -11)
	M.avanzar(3) foto("-5", 8, 7, -9)
end
fin()
