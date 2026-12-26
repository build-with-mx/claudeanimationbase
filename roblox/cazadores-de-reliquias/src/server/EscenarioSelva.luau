--!strict
-- La selva entre el refugio y el templo: las lomas, el río con sus dos puentes y sus ruinas gigantes (la ceiba, la pirámide, el acueducto).
-- Dónde va cada cosa sale de `modelos/relieve.py` (ver Compartido/Relieve). Aquí sólo están los bloques que chocan y el piso; las orillas de
-- pasto, las plantas y el agua que corre las pone cada pantalla (client/Selva).
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Obra = require(script.Parent.Obra)
local Terreno = require(script.Parent.Terreno)

local pieza, adorno, cilindro, cuna, traje = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.cuna, Obra.traje
local V = Vector3.new
local UNO = Vector3.one
local PIEDRA, PIEDRA_OSCURA, ARENISCA = Obra.Color.Piedra, Obra.Color.PiedraOscura, Obra.Color.Arenisca
local CALIZA, LAJA, ROCA, PASTO, MADERA = Enum.Material.Limestone, Enum.Material.Slate, Enum.Material.Rock, Enum.Material.Grass, Enum.Material.Wood
local TURQUESA = Color3.fromRGB(110, 236, 214)
local FUEGO = Color3.fromRGB(255, 170, 70)
local CORTEZA = Color3.fromRGB(92, 70, 50)

local Selva = {}

-- ===== El piso =====
local TIERRA = Enum.Material.Ground
local LOOK: Terreno.Look = {
	bajo = Color3.fromRGB(120, 140, 80), alto = Color3.fromRGB(176, 188, 108), material = PASTO,
	suelos = {
		a = { color = Color3.fromRGB(236, 208, 148), material = TIERRA },
		t = { color = Color3.fromRGB(150, 116, 82), material = TIERRA },
		q = { color = Color3.fromRGB(98, 76, 70), material = TIERRA },
		l = { color = Color3.fromRGB(98, 98, 66), material = TIERRA },
		f = { color = Color3.fromRGB(112, 142, 126), material = PASTO },
		p = { color = Color3.fromRGB(162, 152, 130), material = Enum.Material.Cobblestone },
	},
}

-- ===== Los puentes ===== : jorobados, de piedra; el camino les pasa por encima.
local function puente(p: Relieve.Puente)
	local cf = Terreno.puente(p, { color = ARENISCA, material = Enum.Material.Cobblestone })
	local rampa = p.largo - p.medio
	for _, k in { -1, 1 } do
		local lado = cf * CFrame.new(k * (p.ancho + 1.8), 0, 0) * CFrame.Angles(0, -k * math.pi / 2, 0) -- su frente, hacia el agua
		traje("PuenteLado", lado, UNO, nil, function() -- trae sus propias luces: brasas arriba, ojos abajo
			pieza("Pretil", V(p.medio * 2, 8.2, 2.9), lado * CFrame.new(0, 2.1, 0.3), PIEDRA, CALIZA)
			for _, s in { -1, 1 } do
				pieza("Pretil", V(rampa / 2, 7.2, 2.9), lado * CFrame.new(s * (p.medio + rampa / 4), 1.6, 0.3), PIEDRA, CALIZA)
				pieza("Pretil", V(rampa / 2, 5.7, 2.9), lado * CFrame.new(s * (p.medio + rampa * 3 / 4), 0.85, 0.3), PIEDRA, CALIZA)
			end
		end)
		local llama = Obra.vacio("Llama", UNO, lado * CFrame.new(k * 12, 10.6, 0))
		Obra.luz(llama, FUEGO, 30, 1.6)
		Obra.fuego(llama, FUEGO, 4)
	end
end

-- ===== La ceiba ===== : un tronco con siete raíces como muros y una cueva al frente, donde hay un cofre.
local RAICES = { { 38, 17, 32.5 }, { 84, 15, 26 }, { 130, 16.5, 29.5 }, { 180, 17, 33.5 }, { 230, 15.5, 27 }, { 276, 16.5, 29.5 }, { 322, 17, 32.5 } } -- ángulo, hasta dónde llega y qué tan alto nace
local function ceiba(cf: CFrame)
	traje("CeibaTronco", cf, UNO, TURQUESA, function()
		pieza("Tronco", V(11, 11, 8), cf * CFrame.new(0, 5.5, 1.5), CORTEZA, MADERA)
		for _, k in { -1, 1 } do
			pieza("Tronco", V(2.25, 11, 6), cf * CFrame.new(k * 4.625, 5.5, -5.5), CORTEZA, MADERA)
		end
		cilindro("Tronco", 10.5, 32.5, cf * CFrame.new(0, 25.75, 0), CORTEZA, MADERA)
		for _, r in RAICES do
			local largo = r[2] - 4
			cuna("Raiz", V(2, r[3], largo), cf * CFrame.Angles(0, -math.rad(r[1]), 0) * CFrame.new(0, r[3] / 2, -4 - largo / 2), CORTEZA, MADERA)
		end
	end)
	traje("CeibaCopa", cf, UNO, nil, function()
		local copa = adorno(pieza("Copa", V(44, 14, 44), cf * CFrame.new(0, 54, 0), Obra.Color.Musgo, PASTO))
		copa.Shape = Enum.PartType.Ball
	end)
	Obra.luz(Obra.vacio("Resplandor", UNO, cf * CFrame.new(0, 5, -5)), TURQUESA, 20, 2)
end

-- ===== La pirámide ===== : cuatro cuerpos y una escalinata que se sube caminando; el cofre está arriba.
local function piramide(cf: CFrame)
	traje("Zigurat", cf, UNO, TURQUESA, function()
		for i, medio in { 22, 17, 12, 7 } do
			pieza("Piramide", V(medio * 2, 4, medio * 2), cf * CFrame.new(0, i * 4 - 2, 0), PIEDRA, CALIZA)
		end
		cuna("Escalinata", V(10, 16.3, 20.6), cf * CFrame.new(0, 8.15, -17.3), ARENISCA, CALIZA)
		for _, k in { -1, 1 } do
			for i = 0, 2 do
				local alto = 9 + i * 4
				pieza("Alfarda", V(2, alto, 5), cf * CFrame.new(k * 6, alto / 2, -19.5 + i * 5), PIEDRA, CALIZA)
			end
			pieza("Serpiente", V(5, 6, 8), cf * CFrame.new(k * 7.25, 3, -23), PIEDRA, CALIZA)
		end
		for i, alto in { 4, 2.5, 3.5, 1.5 } do
			pieza("Pilarcito", V(2, alto, 2), cf * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(6, 16 + alto / 2, 6), PIEDRA, CALIZA)
		end
	end)
	Obra.luz(Obra.vacio("Resplandor", UNO, cf * CFrame.new(0, 22, 0)), TURQUESA, 28, 1.6)
end

-- ===== El acueducto ===== : sale del acantilado, se rompió a medio camino y todavía deja caer su agua en el estanque.
local function acueducto()
	local C = Relieve.CASCADA
	for i = 0, 2 do
		local cf = CFrame.new(188 - i * 24, 0, C.Z)
		traje("AcueductoArco", cf, UNO, TURQUESA, function()
			for _, k in { -1, 1 } do
				pieza("Acueducto", V(3.4, 36.5, 7), cf * CFrame.new(k * 10.2, 15.75, 0), ARENISCA, CALIZA)
			end
			pieza("Acueducto", V(24, 12.5, 8), cf * CFrame.new(0, 28.25, 0), ARENISCA, CALIZA)
		end)
	end
	local punta = CFrame.new(120, 0, C.Z)
	traje("AcueductoFin", punta, UNO, TURQUESA, function()
		pieza("Acueducto", V(3.5, 36.5, 7), punta * CFrame.new(6.25, 15.75, 0), ARENISCA, CALIZA) -- hasta el fondo del estanque
		pieza("Acueducto", V(14, 7, 8), punta * CFrame.new(1, 30.5, 0), ARENISCA, CALIZA)
	end)
	local caido = CFrame.new(103, Relieve.FONDO, C.Z - 6) * CFrame.Angles(0, math.rad(12), 0)
	traje("AcueductoCaido", caido, UNO, TURQUESA, function()
		pieza("Acueducto", V(16, 6, 8), caido * CFrame.new(0, 3, 0), ARENISCA, CALIZA)
	end)
	Obra.nube(Obra.vacio("Rocio", V(9, 1, 9), CFrame.new(C.X, Relieve.AGUA + 0.6, C.Z)), { color = Color3.fromRGB(206, 240, 246), tamano = 2.4, tamano2 = 5, vida = 1.6, rapidez = 5, porSegundo = 9, clara = 0.72, abre = 50 })
end

-- ===== Restos a la orilla de los caminos =====
local function restos()
	local puerta = CFrame.new(0, 0, -204) -- por aquí se entra a la selva honda
	traje("PuertaVerde", puerta, UNO, TURQUESA, function()
		for _, k in { -1, 1 } do
			pieza("Puerta", V(10, 22, 5), puerta * CFrame.new(k * 15, 11, 0), PIEDRA, CALIZA)
		end
	end)
	for _, e in { { -17, -148, 0, -148 }, { 17, -236, 0, -236 }, { -17, -376, 0, -376 }, { 17, -424, 0, -424 }, { -150, -243, -150, -260 }, { 66, -243, 66, -260 }, { 168, -277, 168, -260 }, { -40, -243, -40, -260 } } do
		local cf = CFrame.lookAt(V(e[1], 0, e[2]), V(e[3], 0, e[4])) -- de cara al camino
		traje("Estela", cf, UNO, TURQUESA, function()
			pieza("Estela", V(5.5, 15, 2.2), cf * CFrame.new(0, 7.5, 0), PIEDRA, LAJA)
		end)
	end
	for _, k in { -1, 1 } do -- dos guardianes de piedra, justo pasando el puente
		local cf = CFrame.lookAt(V(k * 24, 0, -334), V(k * 8, 0, -318))
		traje("Guardian", cf, V(1, 0.9, 1), TURQUESA, function()
			pieza("Guardian", V(9, 24, 8), cf * CFrame.new(0, 12, 0), PIEDRA, CALIZA)
		end)
	end
end

-- ===== Árboles y rocas ===== : del árbol sólo choca el tronco.
local function arbol(ancho: number, alto: number): Terreno.Choca
	return { nombre = "Tronco", tronco = { ancho, alto }, color = CORTEZA, material = MADERA, luz = FUEGO }
end
local function penasco(tam: Vector3): Terreno.Choca
	return { nombre = "Roca", bloque = tam, color = PIEDRA_OSCURA, material = ROCA }
end
local CHOCAN: { [string]: Terreno.Choca } = {
	ArbolA = arbol(3.4, 14), ArbolB = arbol(3, 22), ArbolC = arbol(2.4, 8), ArbolSeco = arbol(2.4, 14), Palmera = arbol(2, 14),
	PenascoA = penasco(V(12, 9.6, 10.6)), PenascoB = penasco(V(8.4, 6.2, 8)),
	TroncoCaido = { nombre = "TroncoCaido", bloque = V(14.7, 3.2, 3.2), en = V(-2.1, 1.6, 0), color = CORTEZA, material = MADERA },
}

-- `lomas`: la carpeta del piso. Lo que hay en el mapa es pared para los golpes, y las lomas no lo son (ver Combate.pared).
-- `mapa`: a donde van las demás piezas.
function Selva.construir(mapa: Folder, lomas: Folder)
	Obra.en(lomas)
	Terreno.piso(Relieve.Selva, LOOK)
	Terreno.hondo(Relieve.Selva, { color = Color3.fromRGB(150, 132, 96), material = Enum.Material.Sand }, "Rio", "Agua", { color = Color3.fromRGB(38, 138, 158), material = Enum.Material.SmoothPlastic })
	Obra.en(mapa)
	for _, p in Relieve.Selva.Puentes do
		puente(p)
	end
	ceiba(Selva.CEIBA)
	piramide(Selva.PIRAMIDE)
	acueducto()
	restos()
	for _, cosas in { Relieve.Selva.Arboles, Relieve.Selva.Rocas, Relieve.Selva.Matas } do
		Terreno.sembrar(cosas, CHOCAN)
	end
end
Selva.CEIBA = CFrame.new(-86, 0, -118) * CFrame.Angles(0, -math.pi / 2, 0) -- las dos miran hacia el camino
Selva.PIRAMIDE = CFrame.new(-104, 0, -454) * CFrame.Angles(0, -math.pi / 2, 0)

return Selva
