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
foto("tumba", { -306, 26, -150, -306, 8, -260 }, 400)
foto("campo", { 306, 26, -150, 306, 8, -260 }, 400)
foto("zonaroja", { 0, 24, 130, 0, 4, 230 }, 400)
foto("aereo", { -260, 330, 200, 0, 0, -200 }, 900)
for _, x in M.workspace.Mapa:GetChildren() do
	local id = x:GetAttribute("Escondida")
	if id then
		local p = x.Position
		foto("escondite-" .. id, { p.X + 10, p.Y + 9, p.Z + 24, p.X, p.Y + 4, p.Z })
	end
end
fin()
