-- El mundo: refugio, forja, altar, ruinas, los tres dominios de jefe, la zona roja y los tres escondites.
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 640, Y = 360 }
local function foto(nombre, c, lejos) M.avanzar(0.1) M.foto({ nombre = nombre, de = j, cam = c, lejos = lejos }) end
foto("refugio", { 0, 14, 62, 0, 5, 0 })
foto("refugio-aereo", { 70, 60, 90, 0, 0, 0 })
foto("ruinas", { 12, 10, -80, 0, 4, -130 })
foto("templo", { 0, 22, -440, 0, 10, -560 }, 400)
foto("tumba", { -240, 18, -260, -340, 14, -260 }, 400)
foto("campo", { 206, 24, -260, 330, 18, -260 }, 400)
foto("zonaroja", { 0, 24, 130, 0, 4, 230 }, 400)
teletransportar(j, 0, 232) mirar(j, M.v3(0, 3, 300)) M.avanzar(1)
foto("coliseo", { 0, 26, 212, 0, 6, 300 }, 400)
foto("coliseo-aereo", { -70, 90, 210, 0, 0, 300 }, 500)
foto("coliseo-dentro", { 30, 9, 268, -30, 8, 340 }, 400)
foto("coliseo-altar", { 0, 12, 262, 0, 12, 330 }, 400)
print("piezas del mapa:", #M.workspace.Mapa:GetDescendants())
foto("aereo", { -260, 330, 200, 0, 0, -200 }, 900)
for _, x in M.workspace.Mapa:GetChildren() do
	local id = x:GetAttribute("Escondida")
	if id then -- desde la puerta y desde adentro
		for i, q in { if id == "Arco" then M.v3(2, 6, 17) else M.v3(3, 8, 30), M.v3(4, 3.4, 9) } do
			local c, p = (x.CFrame * M.CFrame.new(q)).Position, x.Position
			foto(`escondite-{id}{i}`, { c.X, c.Y, c.Z, p.X, p.Y + 2.4, p.Z })
		end
	end
end
fin()
