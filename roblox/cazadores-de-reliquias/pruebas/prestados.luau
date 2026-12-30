-- Sin su modelo de pixel art, los enemigos chicos salen con un personaje de Roblox: llega completo, sustituye al de bloques aunque tarde y se mueve.
M.tardaCuerpos = 6 -- Roblox contesta tarde: primero salen los de bloques
M.iniciar(FUENTES)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Ana")
robot(j)
M.avanzar(1.5)
local function cuerpos(tipo)
	local r = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, m in f:GetChildren() do
				if m.Name == "Cuerpo" .. tipo then table.insert(r, m) end
			end
		end
	end
	return r
end
local function deTipo(tipo)
	for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if m.tipo == tipo then return m end end
end
local carpeta = M.servicios.ReplicatedStorage:FindFirstChild("Cuerpos")
local chicos = { "Saqueador", "Centinela", "Espiritu", "Momia", "Chacal", "Esqueleto", "Brujo" } -- a los del valle nevado no les queda ninguno
M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
local s = deTipo("Saqueador")
teletransportar(j, s.pos.X, s.pos.Z + 16) M.avanzar(0.5)
local antes = cuerpos("Saqueador")[1]
revisar("Mientras Roblox no contesta, salen con el cuerpo de bloques", #carpeta:GetChildren() == 0 and antes ~= nil and antes:FindFirstChild("UpperTorso") == nil)
M.avanzar(20)
local faltan = {}
for _, t in chicos do
	local m = carpeta:FindFirstChild(t)
	if not m or #m:GetChildren() ~= m:GetAttribute("Piezas") or #m:GetChildren() < 16 then table.insert(faltan, t) end
end
revisar("Los 7 cuerpos llegan completos", #faltan == 0, table.concat(faltan, ", "))
local viejos = 0
for _, t in chicos do for _, m in cuerpos(t) do if not m:FindFirstChild("UpperTorso") then viejos += 1 end end end
revisar("…y sustituyen a los de bloques que ya andaban por ahí", viejos == 0 and #cuerpos("Saqueador") > 0, viejos)

local e = deTipo("Centinela")
teletransportar(j, e.pos.X, e.pos.Z + 13) M.avanzar(1.5)
local m = cuerpos("Centinela")[1]
local mano = m and m:FindFirstChild("RightHand")
local suma, previo = 0, mano and mano.Position
for _ = 1, 30 do
	M.avanzar(1 / 30)
	if mano then
		suma += (mano.Position - previo).Magnitude
		previo = mano.Position
	end
end
revisar("Con cuerpo prestado también se mueve", suma > 0.001, suma)
-- los del valle: sin su modelo se quedan con el de bloques, en cuatro patas o en dos, y no se rompe nada
for _, t in { "LoboCristal", "Escarchado", "Alfa" } do
	local x = deTipo(t)
	M.lanzarEn("servidor", function() local J = M.modulo("ServerScriptService/Juego/Jugadores") J.llevar(J.estado(j), M.CFrame.new(x.pos.X, x.pos.Y + 4, x.pos.Z + 16)) end) M.avanzar(1.5)
	local c = cuerpos(t)[1]
	revisar(`{t}: sin su modelo sale con el de bloques`, carpeta:FindFirstChild(t) == nil and c ~= nil and #c:GetChildren() > 5, c and #c:GetChildren())
end
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
