-- El equipo de los jefes le queda a cualquier personaje: cuerpos y cabezas medidos en Roblox (delgados, enormes, torcidos, de disfraz),
-- también si su cuerpo termina de cargar después, y quien usa el cuerpo viejo (R6) entra con uno R15.
for _, c in M.cuerpos do M.cuerpo[c] = c end
M.r6.Rufo = true
M.ponerModelos({ Armas = piezasDe("Armas"), Armas2 = piezasDe("Armas2"), Armas3 = piezasDe("Armas3"), Armas4 = piezasDe("Armas4"), Armas5 = piezasDe("Armas5"), Armas6 = piezasDe("Armas6"), Equipo = piezasDe("Equipo") }) -- piezas de 1 × 1 × 1: su tamaño puesto es su escala
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local JEFES = M.modulo("ReplicatedStorage/Compartido/Config").OrdenJefes
local centroDe = {}
for _, x in M.modulo("ServerScriptService/Juego/Fichas/Equipo").piezas do centroDe[x.n] = x.centro * 0.5 end
local COSTAL = { pez = true, tirano = true, llama = true } -- cabezas de disfraz: el casco va encima, como un sombrero

-- Las piezas principales de un puesto: su escala y dónde quedó su origen, vistos desde la parte que las lleva.
local function puestas(j, prefijo)
	local salen = {}
	for _, p in j.Character:GetDescendants() do
		if p.ClassName == "MeshPart" and string.find(p.Name, "^" .. prefijo) and not string.find(p.Name, "_luz") and p.d.lado == j then
			local w = p:FindFirstChildOfClass("Weld")
			local c, k = centroDe[p.Name], p.Size
			table.insert(salen, { p = p, k = k, en = w.Part0, medio = w.C0, de = w.C0 * M.CFrame.new(-c.X * k.X, -c.Y * k.Y, -c.Z * k.Z) })
		end
	end
	return salen
end
local function lugar(p, nombre) return p:FindFirstChild(nombre).Position end
local function poner(j, jefe)
	local suyo = J.estado(j).partida.equipo
	for _, puesto in { "cabeza", "hombros", "espalda" } do
		suyo[puesto .. "|" .. jefe] = true
		M.remoto(j, "Ponerse", puesto, jefe) M.avanzar(0.25)
	end
	M.avanzar(0.6)
end

local malos = {}
local function mal(j, jefe, que) table.insert(malos, `{j.Name}/{jefe}: {que}`) end
local vistas = 0
local function casco(j, jefe)
	local t = puestas(j, "Casco")
	if #t == 0 then return mal(j, jefe, "sin casco") end
	local c = j.Character.Head
	local gorro, cara = lugar(c, "HatAttachment"), lugar(c, "FaceFrontAttachment")
	for _, x in t do
		vistas += 1
		local o = x.de.Position
		if COSTAL[j.Name] then
			if x.k.X < 1 or x.k.X > 1.5 or (o - gorro).Magnitude > 0.2 then mal(j, jefe, `casco de {x.k.X} a {(o - gorro).Magnitude} de donde va un sombrero`) end
			continue
		end
		local ancho = 1.2 * x.k.X / c.Size.X
		if math.abs(o.X - gorro.X) > 0.05 then mal(j, jefe, `casco de lado {o.X}`) end
		if ancho < 0.95 or ancho > 1.45 then mal(j, jefe, `el casco mide {ancho} de su cabeza`) end
		if math.abs(o.Y + 0.6 * x.k.Y - gorro.Y) > 0.2 then mal(j, jefe, `lo alto del casco queda a {o.Y + 0.6 * x.k.Y - gorro.Y} de su coronilla`) end
		if o.Z - 0.6 * x.k.Z > cara.Z + 0.12 or o.Z - 0.6 * x.k.Z < cara.Z - 0.3 then mal(j, jefe, `el frente del casco queda a {o.Z - 0.6 * x.k.Z - cara.Z} de su cara`) end
	end
end
local function hombreras(j, jefe)
	local t = puestas(j, "Hombrera")
	if #t == 0 then return if #puestas(j, "Collar") == 0 then mal(j, jefe, "sin hombreras") else nil end
	local suya = raiz(j).CFrame
	local cabeza = suya:ToObjectSpace(j.Character.Head.CFrame * M.CFrame.new(lugar(j.Character.Head, "HatAttachment"))).Position
	local medio = math.min(j.Character.Head.Size.X, 1.9) / 2
	for _, x in t do
		local o = suya:ToObjectSpace(x.en.CFrame * x.de).Position
		local lado = if string.find(x.en.Name, "Right") then 1 else -1
		if (o.X - cabeza.X) * lado - 0.56 * x.k.X < medio * 0.65 then mal(j, jefe, `la hombrera empieza a {(o.X - cabeza.X) * lado - 0.56 * x.k.X} del medio de su cara (media cabeza: {medio})`) end
		if math.abs(x.k.X - x.en.Size.X) > 0.3 then mal(j, jefe, `hombrera de {x.k.X} en un brazo de {x.en.Size.X}`) end
	end
end
local function capa(j, jefe)
	local t = puestas(j, "Capa")
	if #t == 0 then return mal(j, jefe, "sin capa") end
	local suya, h = raiz(j).CFrame, hum(j)
	local piso, torso = -h.HipHeight - raiz(j).Size.Y / 2, j.Character.UpperTorso
	local espalda = suya:ToObjectSpace(torso.CFrame * M.CFrame.new(lugar(torso, "BodyBackAttachment"))).Position
	local abajo = math.huge
	for _, x in t do
		local o = suya:ToObjectSpace(x.en.CFrame * x.medio).Position
		abajo = math.min(abajo, o.Y - x.k.Y / 2)
		if o.Z < espalda.Z - 0.12 then mal(j, jefe, `la capa se mete {espalda.Z - o.Z} en su espalda`) end
		if math.abs(o.X - espalda.X) > 0.25 then mal(j, jefe, `la capa queda {o.X - espalda.X} de lado`) end
	end
	if abajo < piso + 0.05 or abajo > piso + 1.2 then mal(j, jefe, `la capa acaba a {abajo - piso} del piso (cadera {h.HipHeight})`) end
end

for i, c in M.cuerpos do
	local j = M.entrar(c)
	robot(j)
	M.avanzar(2.5)
	teletransportar(j, 40 + i * 6, 60) mirar(j, v3(40 + i * 6, 3, 200))
	for _, jefe in if i % 3 == 1 then JEFES else { JEFES[i % #JEFES + 1], "JefePiedra" } do
		poner(j, jefe)
		casco(j, jefe) hombreras(j, jefe) capa(j, jefe)
	end
	M.salir(j) M.avanzar(0.3)
end
revisar("El equipo queda en su lugar en cada cuerpo", #malos == 0 and vistas > 30, `{vistas} cascos en {#M.cuerpos} cuerpos; {#malos} mal: {table.concat(malos, " · ", 1, math.min(#malos, 40))}`)

-- su cuerpo termina de cargar (o cambia de traje) cuando ya lo llevaba puesto
local j = M.entrar("clasico") robot(j) M.avanzar(2.5)
poner(j, "JefePiedra")
local antes = puestas(j, "Casco")[1]
local c = j.Character.Head
c.Size = v3(0.8, 0.9, 0.8)
c.HatAttachment.CFrame, c.FaceFrontAttachment.CFrame, c.FaceCenterAttachment.CFrame = M.CFrame.new(0, 0.45, 0), M.CFrame.new(0, 0, -0.4), M.CFrame.new(0, 0, 0)
M.avanzar(0.6)
local ahora = puestas(j, "Casco")
revisar("Si su cuerpo cambia, se lo vuelven a medir", #ahora == 1 and ahora[1].p ~= antes.p and math.abs(ahora[1].k.X * 1.2 - 0.8) < 0.1, `{antes.k.X} → {ahora[1] and ahora[1].k.X}`)
local mismo = ahora[1].p
M.avanzar(2)
revisar("Y si no cambia, no se rehace", puestas(j, "Casco")[1].p == mismo)
M.salir(j)

local r = M.entrar("Rufo") robot(r) M.avanzar(3)
revisar("Quien usa el cuerpo viejo entra con uno R15", vivo(r) and hum(r).RigType == M.Enum.HumanoidRigType.R15)
hum(r).Health = 0 M.avanzar(7)
revisar("También al reaparecer", vivo(r) and hum(r).RigType == M.Enum.HumanoidRigType.R15)
fin()
