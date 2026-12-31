-- Armas, objetos y equipo de pixel art: se arman completos, con los colores de su familia y su categoría, y si su modelo
-- tarda en llegar mientras tanto se ven los de bloques.
M.ponerModelos({ Armas = piezasDe("Armas"), Armas2 = piezasDe("Armas2"), Armas3 = piezasDe("Armas3"), Armas4 = piezasDe("Armas4"), Armas5 = piezasDe("Armas5"), Armas6 = piezasDe("Armas6"), Equipo = piezasDe("Equipo") })
M.iniciar(FUENTES)
M.avanzar(3)
local J, Hab = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Botin, Config = M.modulo("ReplicatedStorage/Compartido/Botin"), M.modulo("ReplicatedStorage/Compartido/Config")
local cuerpos = M.game:GetService("ReplicatedStorage").Cuerpos
local armas = cuerpos:FindFirstChild("Armas")
revisar("Llegan las armas y el equipo", armas ~= nil and cuerpos:FindFirstChild("Equipo") ~= nil)
armas.Parent = nil -- Ana entra antes de que le lleguen

local a = M.entrar("Ana")
robot(a)
M.avanzar(4)
local function enMano()
	local m = a.Character:FindFirstChild("EnMano")
	local propias, bloques, colores = 0, 0, {}
	for _, p in if m then m:GetChildren() else {} do
		if p:IsA("MeshPart") then
			propias += 1
			colores[p.Color:ToHex()] = true
		elseif p:IsA("BasePart") then
			bloques += 1
		end
	end
	return propias, bloques, colores, m
end
darReliquia(a, "Espada", 2, 45, 0) M.avanzar(1)
local propias, bloques = enMano()
revisar("Mientras no llega su modelo, la espada es de bloques", propias == 0 and bloques > 6, `{propias} y {bloques}`)
armas.Parent = cuerpos
M.avanzar(2)
propias, bloques = enMano()
revisar("En cuanto llega se cambia por la de pixel art", propias >= 2 and bloques == 0, `{propias} y {bloques}`)

local faltan, sinColor, sinCrecer, flojas = {}, {}, {}, {}
for _, f in Hab.Orden do
	local fam, cuantas = Hab.Familias[f], {}
	for _, x in { { 2, 0 }, { 6, 1 }, { 6, 2 } } do
		darReliquia(a, f, x[1], 45, x[2]) M.avanzar(1)
		local n, _, colores, m = enMano()
		cuantas[#cuantas + 1] = n
		if n == 0 then table.insert(faltan, `{f}{x[2]}`) end
		if not colores[fam.color:ToHex()] and not colores[Botin.de(f, x[1]).color:ToHex()] then table.insert(sinColor, `{f}{x[2]}`) end
		for _, p in if m then m:GetChildren() else {} do
			local w = p:FindFirstChildOfClass("Weld")
			if p:IsA("BasePart") and (p.Anchored or p.CanCollide or not w or not w.Part0 or not w.Part0:IsDescendantOf(a.Character)) then table.insert(flojas, `{f}: {p.Name}`) end
		end
	end
	if not (cuantas[2] > cuantas[1]) then table.insert(sinCrecer, `{f} {cuantas[1]} → {cuantas[2]}`) end
end
revisar("Las 16 tienen su modelo", #faltan == 0, table.concat(faltan, ", "))
revisar("Brillan del color de su familia o su categoría", #sinColor == 0, table.concat(sinColor, ", "))
revisar("Al despertar les salen piezas", #sinCrecer == 0, table.concat(sinCrecer, ", "))
revisar("Van bien pegadas a la mano y no estorban", #flojas == 0, table.concat(flojas, ", "))

-- los objetos de la barra
local mal = {}
for id in Config.Objetos do
	J.darConsumible(a, id, 1) M.avanzar(0.3)
	for _, t in a.Backpack:GetChildren() do
		if t:GetAttribute("Id") == id then
			M.lanzarEn("servidor", function() hum(a):EquipTool(t) end)
		end
	end
	M.avanzar(1)
	if (enMano()) == 0 then table.insert(mal, id) end
end
revisar("Los objetos también", #mal == 0, table.concat(mal, ", "))

-- el equipo de los jefes
local feas = {}
for _, jefe in Config.OrdenJefes do
	M.lanzarEn("servidor", function() for _ = 1, 60 do J.premioJefe(a, jefe) end end) M.avanzar(0.4)
	for _, puesto in Config.Puestos do M.remoto(a, "Ponerse", puesto, jefe) M.avanzar(0.3) end
	M.avanzar(1)
	local n, cajas = 0, 0
	for _, m in a.Character:GetChildren() do
		if m.Name == "Equipo" then
			for _, p in m:GetChildren() do
				if p:IsA("MeshPart") then n += 1 elseif p:IsA("BasePart") then cajas += 1 end
			end
		end
	end
	if n < 9 or cajas > 0 then table.insert(feas, `{jefe}: {n} y {cajas} bloques`) end
end
revisar("Casco, hombros y capa de cada jefe", #feas == 0, table.concat(feas, ", "))

-- Los efectos: a ninguna familia le puede faltar una parte (si falta, el ataque se queda a medias y sale un error)
local incompletas = {}
M.lanzarEn(a, function()
	local Poderes = M.modulo("Players/Ana/PlayerScripts/Poderes")
	for _, f in Hab.Orden do
		local x = Poderes.de(f)
		local function pide(que, hay) if not hay then table.insert(incompletas, `{f}: {que}`) end end
		pide("todo", x)
		if not x then continue end
		for i = 1, 4 do pide(`ataque {i}`, type(x.ataques[i]) == "function") end
		for _, que in { "cierre", "remate" } do pide(que, type(x[que]) == "function") end
		pide("qué usa", type(x.usa) == "table")
		if Hab.Familias[f].cerca then pide("cerca", type(x.cerca) == "function") end
		for _, h in Hab.Familias[f].habilidades do
			if h.forma == "proyectil" then pide("proyectil", type(x.proyectil) == "function") end
		end
	end
end)
revisar("Los ataques de todas las familias están completos", #incompletas == 0, table.concat(incompletas, ", "))
revisar("Sin errores", #M.errores == 0, table.concat(M.errores, " | "))
fin()
