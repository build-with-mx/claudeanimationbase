--!strict
-- La selva entre el refugio y el templo: las lomas, el río con sus dos puentes y sus ruinas gigantes (la ceiba, la pirámide, el acueducto).
-- Dónde va cada cosa sale de `modelos/relieve.py` (ver Compartido/Relieve). Aquí sólo están los bloques que chocan y el piso; las orillas de
-- pasto, las plantas y el agua que corre las pone cada pantalla (client/Selva).
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Obra = require(script.Parent.Obra)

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
-- Entre más alto, más claro: así cada escalón se distingue del de abajo.
local BAJO, ALTO = Color3.fromRGB(120, 140, 80), Color3.fromRGB(176, 188, 108)
local SUELOS: { [string]: { any } } = { -- lo que se tiende encima del pasto parejo
	a = { Color3.fromRGB(236, 208, 148), Enum.Material.Ground },
	t = { Color3.fromRGB(150, 116, 82), Enum.Material.Ground },
	q = { Color3.fromRGB(98, 76, 70), Enum.Material.Ground },
	l = { Color3.fromRGB(98, 98, 66), Enum.Material.Ground },
	f = { Color3.fromRGB(112, 142, 126), PASTO },
	p = { Color3.fromRGB(162, 152, 130), Enum.Material.Cobblestone },
}
local PISO = -0.05 -- el pasto parejo queda apenas debajo de los caminos: si no, parpadean
local function terreno()
	for _, c in Relieve.Cajas do
		local letra, x, z, ancho, fondo = c[1] :: string, c[2] :: number, c[3] :: number, c[4] :: number, c[5] :: number
		local suelo = SUELOS[letra]
		if suelo then
			-- apoyado justo encima: si bajara más, su orilla parpadearía contra la del pasto en la ribera
			local p = adorno(pieza("Tapete", V(ancho, 0.05, fondo), CFrame.new(x, PISO + 0.025, z), suelo[1], suelo[2]))
			p.CastShadow = false
			continue
		end
		local n = tonumber(letra) or 0
		local grueso = if n == 0 then 4 else Relieve.ESCALON
		pieza(if n == 0 then "Suelo" else "Loma", V(ancho, grueso, fondo), CFrame.new(x, n * Relieve.ESCALON + PISO - grueso / 2, z), BAJO:Lerp(ALTO, n / 6), PASTO)
	end
	-- El fondo del río y su agua van de lado a lado, por debajo de todo: sólo asoman donde no hay tierra encima.
	local ancho, largo = #Relieve.Filas[1] * Relieve.Lado, #Relieve.Filas * Relieve.Lado
	local centro = V(Relieve.X0 + ancho / 2, 0, Relieve.Z0 + largo / 2)
	local lecho = pieza("Lecho", V(ancho + 4, 2, largo + 4), CFrame.new(centro + V(0, Relieve.FONDO + PISO - 1, 0)), Color3.fromRGB(150, 132, 96), Enum.Material.Sand)
	local vado = Instance.new("PathfindingModifier") -- «Guíame» prefiere los puentes (client/Rastro)
	vado.Label = "Rio"
	vado.Parent = lecho
	local agua = adorno(pieza("Agua", V(ancho + 2, 0.2, largo + 2), CFrame.new(centro + V(0, Relieve.AGUA - 0.1, 0)), Color3.fromRGB(38, 138, 158), Enum.Material.SmoothPlastic))
	agua.CastShadow = false
end

-- ===== Los puentes ===== : jorobados, de piedra; el camino les pasa por encima (Relieve.PUENTE dice su forma).
local function puente(x: number, z: number, eje: string)
	local P = Relieve.PUENTE
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, if eje == "x" then math.pi / 2 else 0, 0)
	local rampa = P.Largo - P.Medio
	pieza("Puente", V(P.Ancho * 2, P.Alto + 2, P.Medio * 2), cf * CFrame.new(0, P.Alto / 2 - 1, 0), ARENISCA, Enum.Material.Cobblestone)
	for _, k in { 0, 1 } do
		cuna("Puente", V(P.Ancho * 2, P.Alto, rampa), cf * CFrame.Angles(0, k * math.pi, 0) * CFrame.new(0, P.Alto / 2, -P.Medio - rampa / 2), ARENISCA, Enum.Material.Cobblestone)
	end
	for _, k in { -1, 1 } do
		local lado = cf * CFrame.new(k * (P.Ancho + 1.8), 0, 0) * CFrame.Angles(0, -k * math.pi / 2, 0) -- su frente, hacia el agua
		traje("PuenteLado", lado, UNO, nil, function() -- trae sus propias luces: brasas arriba, ojos abajo
			pieza("Pretil", V(P.Medio * 2, 8.2, 2.9), lado * CFrame.new(0, 2.1, 0.3), PIEDRA, CALIZA)
			for _, s in { -1, 1 } do
				pieza("Pretil", V(rampa / 2, 7.2, 2.9), lado * CFrame.new(s * (P.Medio + rampa / 4), 1.6, 0.3), PIEDRA, CALIZA)
				pieza("Pretil", V(rampa / 2, 5.7, 2.9), lado * CFrame.new(s * (P.Medio + rampa * 3 / 4), 0.85, 0.3), PIEDRA, CALIZA)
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
local TRONCOS: { [string]: { number } } = { -- diámetro y hasta dónde llega
	ArbolA = { 3.4, 14 }, ArbolB = { 3, 22 }, ArbolC = { 2.4, 8 }, ArbolSeco = { 2.4, 14 }, Palmera = { 2, 14 },
}
local PENASCOS: { [string]: Vector3 } = { PenascoA = V(12, 9.6, 10.6), PenascoB = V(8.4, 6.2, 8) }
local function sembrados()
	for _, a in Relieve.Arboles do
		local t = TRONCOS[a.que]
		local cf = CFrame.new(a.x, Relieve.piso(a.x, a.z) + PISO, a.z) * CFrame.Angles(0, math.rad(a.giro), 0)
		traje(a.que, cf, UNO * a.talla, FUEGO, function()
			cilindro("Tronco", t[1] * a.talla, t[2] * a.talla, cf * CFrame.new(0, t[2] * a.talla / 2, 0), CORTEZA, MADERA)
		end)
	end
	for _, r in Relieve.Rocas do
		local tam = PENASCOS[r.que] * r.talla
		local cf = CFrame.new(r.x, Relieve.piso(r.x, r.z) + PISO, r.z) * CFrame.Angles(0, math.rad(r.giro), 0)
		traje(r.que, cf, UNO * r.talla, nil, function()
			pieza("Roca", tam, cf * CFrame.new(0, tam.Y / 2 - 0.2, 0), PIEDRA_OSCURA, ROCA)
		end)
	end
	for _, m in Relieve.Matas do
		if m.que == "TroncoCaido" then
			local cf = CFrame.new(m.x, Relieve.piso(m.x, m.z) + PISO, m.z) * CFrame.Angles(0, math.rad(m.giro), 0)
			traje(m.que, cf, UNO * m.talla, nil, function()
				pieza("TroncoCaido", V(14.7, 3.2, 3.2) * m.talla, cf * CFrame.new(-2.1 * m.talla, 1.6 * m.talla, 0), CORTEZA, MADERA)
			end)
		end
	end
end

-- El piso va en su propia carpeta: lo que hay en el mapa es pared para los golpes, y las lomas no lo son (ver Combate.pared).
-- `mapa`: a donde siguen yendo las demás piezas.
function Selva.construir(mapa: Folder): Folder
	local lomas = Instance.new("Folder")
	lomas.Name = "Lomas"
	Obra.en(lomas)
	terreno()
	Obra.en(mapa)
	lomas.Parent = workspace
	for _, p in Relieve.Puentes do
		puente(p[1], p[2], p[3])
	end
	ceiba(Selva.CEIBA)
	piramide(Selva.PIRAMIDE)
	acueducto()
	restos()
	sembrados()
	return lomas
end
Selva.CEIBA = CFrame.new(-86, 0, -118) * CFrame.Angles(0, -math.pi / 2, 0) -- las dos miran hacia el camino
Selva.PIRAMIDE = CFrame.new(-104, 0, -454) * CFrame.Angles(0, -math.pi / 2, 0)

return Selva
