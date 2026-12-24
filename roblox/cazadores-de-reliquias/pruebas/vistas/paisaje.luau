-- El mundo vestido con sus piezas de pixel art (client/Paisaje), desde donde lo ve el jugador.
local kits = {}
for _, t in { "Plantas", "Riscos", "Ruinas", "Campamento" } do if fuente("ServerScriptService/Juego/Fichas/" .. t) then kits[t] = piezasDe(t) end end
M.ponerModelos(kits)
M.ponerImagenes({ "Llama", "LlamaTinte", "Humo", "Chispa" })
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(12)
local e = M.modulo("ServerScriptService/Juego/Jugadores").estado(j)
if e then e.entidad.invulnerable = 1e9 end
M.workspace.CurrentCamera.ViewportSize = { X = 1280, Y = 720 }
for _, c in {
	{ "refugio", 0, 40, 0, 11, 56, 0, 5, -10 },
	{ "puerta", 0, -60, 4, 9, -58, 0, 12, -110 },
	{ "ruinas", 0, -150, -34, 13, -112, 20, 5, -178 },
	{ "campamento", 48, -120, 62, 12, -118, 48, 4, -148 },
	{ "cabeza", 6, -262, -4, 9, -250, 40, 8, -300 },
	{ "mano", -20, -340, -14, 9, -332, -64, 7, -372 },
	{ "arcoRoto", -122, -262, -104, 10, -276, -124, 9, -222 },
	{ "riscos", -150, -330, -120, 12, -330, -203, 22, -318 },
	{ "bosque", 90, -380, 60, 16, -352, 130, 6, -420 },
	{ "roja", 0, 170, -10, 14, 172, 24, 8, 290 },
	{ "rojaCabeza", 90, 200, 74, 10, 186, 146, 8, 238 },
	{ "brujo", 100, 366, 84, 11, 350, 118, 4, 388 },
	{ "tumba", -260, -260, -268, 12, -260, -330, 14, -262 },
	{ "fortaleza", 300, -240, 330, 12, -262, 250, 26, -262 },
} do
	teletransportar(j, c[2], c[3])
	M.avanzar(3)
	M.foto({ nombre = c[1], de = j, lejos = 520, cam = { c[4], c[5], c[6], c[7], c[8], c[9] } })
end
local n, triangulos = 0, 0
for _, x in M.workspace.Paisaje:GetDescendants() do if x:IsA("BasePart") then n += 1 end end
print(n .. " piezas de paisaje")
fin()
