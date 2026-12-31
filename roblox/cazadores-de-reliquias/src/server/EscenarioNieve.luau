--!strict
-- El Valle del Coloso Dormido: nieve en lomas, un lago helado con los huesos de una bestia, una cueva, una cascada que se detuvo a media caída
-- y, al fondo, el coloso que duerme de pie adentro de su bloque de hielo. No tiene jefe: es para quien ya le quedan chicos los campamentos de
-- las ruinas. Dónde va cada cosa sale de `modelos/valle.py` (ver Compartido/Relieve); los bloques que chocan salen de medir cada pieza
-- esculpida (ChoquesNieve). Aquí sólo están esos bloques y el piso; lo demás lo pone cada pantalla (client/Valle).
-- Queda lejísimos de todo: se llega por la Grieta Helada, detrás del acueducto roto (Viajes).
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Datos = require(Compartido:WaitForChild("NieveDatos")) :: any
local Choques = require(script.Parent.ChoquesNieve)
local Obra = require(script.Parent.Obra)
local Terreno = require(script.Parent.Terreno)

local pieza, adorno, traje, vacio = Obra.pieza, Obra.adorno, Obra.traje, Obra.vacio
local V = Vector3.new
local UNO = Vector3.one
local rgb = Color3.fromRGB
local M = Enum.Material
local HIELO, HONDO, PENA, HUESO, PALO = rgb(120, 186, 226), rgb(52, 104, 168), rgb(84, 98, 142), rgb(214, 212, 204), rgb(92, 74, 82)
local TURQUESA, AMBAR = rgb(87, 232, 216), rgb(255, 200, 96)
local NIEVE = rgb(206, 222, 246)

local Escenario = {}
local Z = Config.Nieve
local CX, CZ = (Z.x0 + Z.x1) / 2, (Z.z0 + Z.z1) / 2

-- Un lugar del valle, apoyado en su piso. `x`, `z`: en el mundo.
local function en(x: number, z: number, giro: number): CFrame
	return CFrame.new(x, Relieve.piso(x, z) + Terreno.PISO, z) * CFrame.Angles(0, math.rad(giro), 0)
end
-- De qué se ven sus bloques mientras llega (o si no llega) su modelo.
local DE: { [string]: { color: Color3, material: Enum.Material } } = {
	ColosoHielo = { color = HONDO, material = M.Ice }, GuaridaLobos = { color = PENA, material = M.Rock }, PiedraAlfa = { color = PENA, material = M.Rock },
	CostillaBestia = { color = HUESO, material = M.Slate }, CraneoNieve = { color = HUESO, material = M.Slate },
	ManoColoso = { color = PENA, material = M.Rock }, ManoColosoIzq = { color = PENA, material = M.Rock },
	TorreHelada = { color = PENA, material = M.Rock }, MuroHelado = { color = PENA, material = M.Rock }, MuroHeladoRoto = { color = PENA, material = M.Rock },
	RocaNieveA = { color = PENA, material = M.Rock }, RocaNieveB = { color = PENA, material = M.Rock }, RocaNieveC = { color = PENA, material = M.Rock }, TroncoNieve = { color = PALO, material = M.Wood },
	Trineo = { color = PALO, material = M.Wood }, TiendaNieve = { color = PALO, material = M.Fabric }, PendonHielo = { color = PALO, material = M.Wood },
}
-- Una pieza esculpida: los bloques que chocan, marcados para que cada pantalla los cubra con ella. `luz`: de qué color brilla, si no es el suyo.
function Escenario.obra(que: string, cf: CFrame, talla: number?, nombre: string?, luz: Color3?)
	local k = talla or 1
	local de = DE[que] or { color = HIELO, material = M.Ice }
	traje(que, cf, UNO * k, luz, function()
		for i, b in Choques[que] do
			local menos = 0.1 * (1 + i % 3) -- una pizca más chicos y no todos igual: si se ven, sus caras no parpadean
			pieza(nombre or que, V(b[4] * k - menos, b[5] * k - menos, b[6] * k - menos), cf * CFrame.new(b[1] * k, b[2] * k, b[3] * k) * CFrame.fromOrientation(math.rad(b[7]), math.rad(b[8]), math.rad(b[9])), de.color, de.material)
		end
	end)
end
local obra = Escenario.obra
-- La roca de los Puños del Coloso: en el rincón de atrás, entre las dos manos de piedra que los cuidan. La levanta Mapa, con las demás.
function Escenario.secreto(): CFrame
	local s = Datos.Secreto :: { number }
	return en(s[1], s[2], s[3])
end

-- ===== El piso =====
local LOOK: Terreno.Look = {
	bajo = rgb(176, 194, 226), alto = rgb(226, 238, 252), material = M.Snow,
	suelos = {
		h = { color = rgb(118, 190, 228), material = M.Ice }, -- el lago y su arroyo
		g = { color = rgb(158, 198, 234), material = M.Salt }, -- hielo viejo, al pie del coloso
		p = { color = rgb(160, 176, 210), material = M.Snow }, -- nieve pisada
		t = { color = rgb(136, 140, 172), material = M.Ground }, -- tierra helada, donde duermen los lobos
	},
}

-- ===== Pinos, peñas y troncos ===== : dónde chocan. Lo que falta aquí no choca (lo pone client/Valle).
local CHOCAN: { [string]: Terreno.Choca } = {
	PinoNieveA = { nombre = "Tronco", bloque = V(1.8, 14, 1.8), color = PALO, material = M.Wood },
	PinoNieveB = { nombre = "Tronco", bloque = V(1.3, 14, 1.3), color = PALO, material = M.Wood },
	PinoNieveC = { nombre = "Tronco", bloque = V(1, 10, 1), color = PALO, material = M.Wood },
	PinoSeco = { nombre = "Tronco", bloque = V(1.8, 14, 1.8), color = PALO, material = M.Wood },
	TroncoNieve = { nombre = "Restos", bloque = V(10.5, 3, 2.8), en = V(-1, 1.5, 0), color = PALO, material = M.Wood },
	RocaNieveA = { nombre = "Roca", bloque = V(8.6, 6.2, 7.4), color = PENA, material = M.Rock },
	RocaNieveB = { nombre = "Roca", bloque = V(5.8, 4, 4.8), color = PENA, material = M.Rock },
	RocaNieveC = { nombre = "Roca", bloque = V(13.2, 8.6, 9.2), color = PENA, material = M.Rock },
}

local function brillo(cf: CFrame, color: Color3, rango: number, fuerza: number)
	Obra.luz(vacio("Resplandor", UNO, cf), color, rango, fuerza)
end

-- `lomas`: la carpeta del piso. `mapa`: a donde van las demás piezas (son pared para los golpes).
function Escenario.construir(mapa: Folder, lomas: Folder): Obra.Adentro
	Obra.en(lomas)
	Terreno.piso(Relieve.Nieve, LOOK)
	Obra.en(mapa)
	for _, o in Datos.Obras :: { { any } } do
		local que, cf = o[1] :: string, en(o[2], o[3], o[4])
		obra(que, cf, o[5])
		if que == "ColosoHielo" then
			brillo(cf * CFrame.new(0, 30, -34), AMBAR, 46, 1.6) -- su corazón, que todavía late
		elseif que == "CuevaHielo" then
			brillo(cf * CFrame.new(0, 7, -2), TURQUESA, 34, 2)
		elseif que == "CascadaHelada" then
			brillo(cf * CFrame.new(-2, 6, -5), TURQUESA, 26, 1.8)
			brillo(cf * CFrame.new(-17, 6, -6), TURQUESA, 22, 1.2) -- se asoma por la boca del pasadizo: la única seña de que se puede entrar
		end
	end
	for i, r in Datos.Riscos :: { { number } } do
		local cf = CFrame.new(r[1], Terreno.PISO, r[2]) * CFrame.Angles(0, math.rad(r[3]), 0)
		traje(({ "RiscoNieveA", "RiscoNieveB", "RiscoNieveC" })[i % 3 + 1], cf, UNO, nil, function()
			pieza("Acantilado", V(44, 44, 15.5), cf * CFrame.new(0, 22, -7.25), PENA, M.Rock) -- medio stud por fuera (su espalda no se encima con la del suelo) y hasta donde salen casi todos sus picos
		end)
	end
	for _, c in Datos.Cristales :: { { any } } do
		local cf = en(c[2], c[3], c[4])
		if Choques[c[1]] then
			obra(c[1], cf)
		end
		if c[1] == "CristalA" then
			brillo(cf * CFrame.new(0, 7, 0), TURQUESA, 30, 1.6)
		end
	end
	for _, cosas in { Relieve.Nieve.Arboles, Relieve.Nieve.Rocas } do
		Terreno.sembrar(cosas, CHOCAN)
	end
	-- nadie se trepa a los riscos ni se sale
	local function limite(tam: Vector3, x: number, z: number)
		local p = vacio("Limite", tam, CFrame.new(CX + x, 80, CZ + z))
		p.CanCollide, p.CanQuery = true, true
	end
	limite(V(4, 164, 264), 106.5, 0)
	limite(V(4, 164, 264), -106.5, 0)
	limite(V(216, 164, 4), 0, 122)
	limite(V(216, 164, 4), 0, -117)

	local salida = vacio("SalidaNieve", V(6, 9, 7), CFrame.new(CX, 4.4, CZ + 114))
	brillo(salida.CFrame * CFrame.new(0, 2, -6), TURQUESA, 30, 1.8)
	local llegada = CFrame.new(CX, 4.6, CZ + 98)
	salida:SetAttribute("Llegada", llegada.Position) -- aquí no se llega caminando: desde este punto se revisan sus caminos (pruebas/nube/rutas)
	return { sale = salida, llegada = llegada }
end

-- En las ruinas: una grieta de hielo que no se derrite ni en plena selva. Mira hacia -Z: por ahí se entra.
function Escenario.entrada(cf: CFrame): Obra.Afuera
	obra("GrietaHelada", cf)
	-- la nieve que se le sale: dónde, de qué tamaño y en cuál de las dos capas (las que se tocan van en capas distintas)
	for _, d in { { -8, -11, 14, 9, 1 }, { 6, -12, 18, 12, 2 }, { 1, -20, 16, 8, 1 }, { -15, -4, 8, 10, 2 }, { 15.5, -3, 7, 12, 1 }, { -6, -26, 6, 4, 2 }, { 11, -23, 6, 6, 2 } } do
		local p = adorno(pieza("Escarcha", V(d[3], 0.05, d[4]), cf * CFrame.new(d[1], -0.015 + d[5] * 0.05, d[2]), NIEVE, M.Snow))
		p.CastShadow = false
	end
	local dentro = vacio("Grieta", V(7, 10, 8), cf * CFrame.new(0, 5, -1))
	brillo(cf * CFrame.new(0, 7, -9), TURQUESA, 34, 2)
	Obra.nube(vacio("Copos", V(20, 1, 16), cf * CFrame.new(0, 15, -10)), { color = rgb(236, 246, 255), color2 = rgb(190, 224, 255), tamano = 0.34, tamano2 = 0.3, vida = 5, rapidez = 1, porSegundo = 9, clara = 0, brilla = 0.4, cae = -1.1, abre = 40, dibujo = "Rombo" })
	Obra.marca("EntradaNieve", cf)
	return { entra = dentro, vuelta = cf * CFrame.new(0, 4.6, -19) }
end

return Escenario
