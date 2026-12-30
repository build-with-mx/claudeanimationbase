--!strict
-- Campamentos de enemigos chicos. Van en grupo (así se sube de nivel sin andar buscándolos) y cada tipo tiene su propio rincón,
-- que se reconoce de lejos: fogata, tumbas, sarcófagos, estandartes de guerra…
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local EscenarioNieve = require(script.Parent.EscenarioNieve)
local Obra = require(script.Parent.Obra)
local pieza, adorno, cilindro, bola, barra, luz, traje = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.bola, Obra.barra, Obra.luz, Obra.traje

local Campamentos = {}
Campamentos.RADIO = 30 -- lo que se deja libre de ruinas alrededor

Campamentos.Lista = Config.Campamentos

local MADERA, TELA, ROCA, LAJA, METAL, NEON = Enum.Material.Wood, Enum.Material.Fabric, Enum.Material.Rock, Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Neon
local UNO = Vector3.one
local function gira(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
-- `cuantas` piezas alrededor del centro, mirando hacia él.
local function rueda(c: CFrame, cuantas: number, radio: number, f: (CFrame, number) -> ())
	for i = 1, cuantas do
		f(c * CFrame.Angles(0, i / cuantas * math.pi * 2, 0) * CFrame.new(0, 0, radio), i)
	end
end

-- ¿A cuánto pasa el sendero más cercano?
local function alSendero(p: Vector3): number
	local cerca = math.huge
	local tierra = Relieve.en(p.X, p.Z)
	for _, h in if tierra then tierra.Huellas else {} do
		local a = math.rad(h[3])
		local dx, dz, vx, vz = p.X - h[1], p.Z - h[2], math.cos(a), -math.sin(a) -- cada huella mide 10 a lo largo
		local t = math.clamp(dx * vx + dz * vz, -5, 5)
		cerca = math.min(cerca, math.sqrt((dx - vx * t) ^ 2 + (dz - vz * t) ^ 2))
	end
	return cerca
end
-- Una orilla de piezas de cara hacia afuera, de `desde` a `hasta` (grados desde la espalda). Se abre sola por donde pasa un sendero.
local function orilla(c: CFrame, radio: number, desde: number, hasta: number, paso: number, holgura: number, f: (CFrame, number) -> ())
	local n = 0
	for a = desde, hasta, paso do
		local cf = c * gira(0, a, 0) * CFrame.new(0, 0, radio) * gira(0, 180, 0)
		n += 1
		if alSendero(cf.Position) > holgura then
			f(cf, n)
		end
	end
end
local HUESO, PALO, BAMBU = Color3.fromRGB(206, 196, 172), Color3.fromRGB(86, 60, 42), Color3.fromRGB(196, 164, 74)
-- Pieza de una sola cosa: su dibujo y el bloque que choca. `alto`, a qué altura va el centro del bloque.
local function cosa(que: string, cf: CFrame, tam: Vector3, alto: number, color: Color3, material: Enum.Material, brilla: Color3?, talla: number?): Part
	local k = talla or 1
	local p: Part? = nil
	traje(que, cf, UNO * k, brilla, function()
		p = pieza(que, tam * k, cf * CFrame.new(0, alto * k, 0), color, material)
	end)
	return p :: Part
end
local function atalaya(c: CFrame, farol: Color3)
	traje("Atalaya", c, UNO, farol, function()
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				barra("Pata", c * Vector3.new(x * 5.25, -0.2, z * 5.25), c * Vector3.new(x * 3.75, 14, z * 3.75), 1, PALO, MADERA)
			end
		end
		pieza("Tablas", Vector3.new(9, 0.5, 9), c * CFrame.new(0, 13.75, 0), PALO, Enum.Material.WoodPlanks)
	end)
	local escalera = Instance.new("TrussPart") -- por ésta sí se trepa
	escalera.Name = "Escalera"
	escalera.Anchored = true
	escalera.Size = Vector3.new(2, 14, 2)
	escalera.CFrame = c * CFrame.new(0, 7, -5.5)
	escalera.Transparency = 1
	escalera.CanQuery = false
	Obra.poner(escalera)
end

-- ===== El valle nevado =====
local HIELO, LUNA = Color3.fromRGB(111, 196, 255), Color3.fromRGB(87, 232, 216)
-- Sin nada que choque: un bloquito para que cada pantalla sepa dónde va su dibujo.
local function regado(que: string, cf: CFrame, talla: number?)
	traje(que, cf, UNO * (talla or 1), nil, function()
		adorno(pieza(que, Vector3.new(1.6, 0.6, 1.2), cf * CFrame.new(0, 0.3, 0), HUESO, LAJA))
	end)
end
local function hoguera(c: CFrame, talla: number)
	traje("FogataAzul", c, UNO * talla, nil, function()
		adorno(pieza("Piedra", Vector3.new(4.6, 0.8, 4.6) * talla, c * CFrame.new(0, 0.4 * talla, 0), Color3.fromRGB(84, 98, 142), ROCA))
	end)
	local llama = adorno(bola("Llama", 1.4, c * Vector3.new(0, 1.2 * talla, 0), HIELO, NEON))
	luz(llama, HIELO, 36, 2)
	Obra.fuego(llama, HIELO, 6)
end

-- `n`: cuál de los que hay de ese tipo, para que no sean dos iguales.
local ADORNOS: { [string]: (CFrame, number) -> () } = {
	Saqueador = function(c) -- fogata, carpa y cajas robadas, detrás de una empalizada con su atalaya
		local tronco, tela, fuego = Color3.fromRGB(96, 66, 44), Color3.fromRGB(150, 48, 44), Color3.fromRGB(255, 150, 60)
		traje("Fogata", c, UNO * 1.15, nil, function()
			rueda(c, 5, 2.4, function(cf, i)
				adorno(pieza("Piedra", Vector3.new(1.9, 0.9 + i % 3 * 0.2, 1.1), cf * CFrame.new(0, 0.35, 0) * gira(0, i * 40, 0), Obra.Color.PiedraOscura, ROCA))
			end)
			for i = 0, 2 do
				local a = c * gira(0, i * 60, 0)
				adorno(barra("Lena", a * Vector3.new(-1.9, 0.3, 0), a * Vector3.new(1.5, 1.3, 0), 0.6, tronco, MADERA))
			end
		end)
		local brasa = adorno(bola("Llama", 1.5, c * Vector3.new(0, 0.7, 0), fuego, NEON))
		luz(brasa, fuego, 34, 1.8)
		Obra.fuego(brasa, fuego, 6)
		local carpa = c * CFrame.new(-0.5, 0, 12.5) * gira(0, 8, 0)
		traje("Tienda", carpa, UNO * 1.12, nil, function()
			for _, k in { -1, 1 } do
				pieza("Carpa", Vector3.new(0.4, 8, 9), carpa * CFrame.new(k * 2.35, 3.1, 0) * gira(0, 0, k * 35), if k == 1 then tela else Obra.oscuro(tela, 0.16), TELA)
				adorno(barra("Palo", carpa * Vector3.new(k * 5, 0, -4.7), carpa * Vector3.new(-k * 0.7, 7.4, -4.7), 0.34, tronco, MADERA))
			end
			adorno(pieza("Carpa", Vector3.new(4.4, 4.4, 0.3), carpa * CFrame.new(0, 2.6, 4) * gira(0, 0, 45), Color3.fromRGB(40, 22, 26), TELA))
		end)
		local grande, chica = c * CFrame.new(8.6, 0, 5) * gira(0, 20, 0), c * CFrame.new(8.2, 2.6, 5.2) * gira(0, -14, 0)
		traje("Caja", grande, UNO, nil, function()
			pieza("Caja", Vector3.new(3, 2.6, 3), grande * CFrame.new(0, 1.3, 0), tronco, Enum.Material.WoodPlanks)
		end)
		traje("Caja", chica, UNO * 0.75, nil, function()
			pieza("Caja", Vector3.new(2.2, 2, 2.2), chica * CFrame.new(0, 1, 0), Obra.claro(tronco, 0.12), Enum.Material.WoodPlanks)
		end)
		traje("Botin", c * CFrame.new(5.4, 0, 7.6), UNO * 0.9, nil, function()
			adorno(bola("Saco", 2.5, c * Vector3.new(6, 0.9, 7.4), Color3.fromRGB(178, 154, 108), TELA))
			adorno(bola("Oro", 0.9, c * Vector3.new(6.2, 2.2, 7.2), Obra.Color.Oro, METAL))
		end)
		for i = 0, 1 do
			local b = c * CFrame.new(9.2 - i * 1.6, 0, 8.4 + i * 2.2) * gira(0, i * 50, 0)
			traje("Barril", b, UNO, nil, function()
				cilindro("Barril", 2.4, 3.3, b * CFrame.new(0, 1.65, 0), tronco, Enum.Material.WoodPlanks)
			end)
		end
		local jaula = c * CFrame.new(-9.6, 0, 9) * gira(0, 34, 0)
		traje("Jaula", jaula, UNO, nil, function()
			pieza("Jaula", Vector3.new(3.8, 5.6, 3.8), jaula * CFrame.new(0, 2.8, 0), Obra.Color.PiedraOscura, METAL)
		end)
		orilla(c, 19.4, -73.5, 73.5, 24.5, 6.4, function(cf)
			cosa("Empalizada", cf, Vector3.new(8, 8, 1.4), 4, PALO, MADERA)
		end)
		atalaya(c * CFrame.new(15.5, 0, -7.5) * gira(0, 60, 0), fuego)
		cosa("Carreta", c * CFrame.new(-14.5, 0, -8) * gira(0, -50, 0), Vector3.new(8, 5, 4.6), 2.5, PALO, Enum.Material.WoodPlanks)
		for _, k in { -1, 1 } do
			cosa("Barricada", c * CFrame.new(k * 8.4, 0, -18) * gira(0, k * 16, 0), Vector3.new(8.4, 3.4, 2), 1.7, PALO, MADERA)
		end
	end,
	Centinela = function(c) -- pedestales vacíos en una plaza redonda, alrededor de una piedra con runas: de ahí bajaron las estatuas
		local runa = Color3.fromRGB(255, 190, 80)
		traje("PlazaRunas", c * CFrame.new(0, -0.1, 0), UNO, runa, function()
			adorno(cilindro("Plaza", 31, 0.3, c, Obra.Color.Piedra, LAJA))
		end)
		orilla(c, 18.6, -78, 78, 52, 5, function(cf, i)
			local alto = ({ 11, 6, 14, 8 })[i]
			traje("Pilar", cf, Vector3.new(0.6, alto, 0), runa, function()
				pieza("Columna", Vector3.new(4.4, 1.6, 4.4), cf * CFrame.new(0, 0.8, 0), Obra.Color.Piedra, LAJA)
				cilindro("Columna", 3.4, alto - 1.6, cf * CFrame.new(0, alto / 2 + 0.8, 0), Obra.Color.Piedra, LAJA)
			end)
		end)
		traje("Menhir", c * gira(0, 0, 4), UNO, runa, function()
			pieza("Menhir", Vector3.new(3.4, 9, 2.2), c * CFrame.new(0, 4.3, 0) * gira(0, 0, 4), Obra.Color.Piedra, ROCA)
			for _, k in { -1, 1 } do
				local cara = c * CFrame.new(0, 5, k * 1.16) * gira(0, 0, 4)
				adorno(pieza("Runa", Vector3.new(0.3, 4.2, 0.2), cara, runa, NEON))
				adorno(pieza("Runa", Vector3.new(1.5, 0.3, 0.26), cara * CFrame.new(0, 1, 0) * gira(0, 0, 36), runa, NEON))
				adorno(pieza("Runa", Vector3.new(1.5, 0.3, 0.32), cara * CFrame.new(0, -0.6, 0) * gira(0, 0, -36), runa, NEON))
			end
		end)
		luz(adorno(bola("Runa", 0.8, c * Vector3.new(0.6, 9.2, 0), runa, NEON)), runa, 26, 1.2)
		rueda(c, 3, 9.5, function(cf, i)
			local pie = cf * gira(0, i * 25, 0)
			traje("Basa", pie, Vector3.new(0.6, 0.66, 0.6), runa, function()
				pieza("Pedestal", Vector3.new(5, 1.2, 5), pie * CFrame.new(0, 0.6, 0), Obra.Color.PiedraOscura, LAJA)
				pieza("Pedestal", Vector3.new(3.8, 1.5, 3.8), pie * CFrame.new(0, 1.9, 0), Obra.Color.Piedra, LAJA)
			end)
		end)
	end,
	Espiritu = function(c) -- cementerio olvidado con velas azules, cercado con una reja vieja
		local alma, losa = Color3.fromRGB(110, 196, 255), Color3.fromRGB(112, 114, 128)
		rueda(c, 5, 6.5, function(cf, i)
			local lapida = cf * gira(i % 3 * 7 - 7, 180 + i * 9, i % 2 * 12 - 6)
			traje("Lapida", lapida, UNO, alma, function()
				pieza("Lapida", Vector3.new(3, 3.4, 0.9), lapida * CFrame.new(0, 1.6, 0), losa, LAJA)
				local arriba = pieza("Lapida", Vector3.new(0.9, 3, 3), lapida * CFrame.new(0, 3.3, 0) * gira(0, 90, 0), losa, LAJA)
				arriba.Shape = Enum.PartType.Cylinder
				adorno(pieza("Grabado", Vector3.new(0.3, 1.7, 0.2), lapida * CFrame.new(0, 2.7, -0.42), alma, NEON))
				adorno(pieza("Grabado", Vector3.new(1.1, 0.3, 0.26), lapida * CFrame.new(0, 3, -0.42), alma, NEON))
			end)
			adorno(pieza("Tierra", Vector3.new(2.8, 0.5, 4.6), cf * gira(0, 180 + i * 9, 0) * CFrame.new(0, 0.05, -3), Color3.fromRGB(72, 62, 54), Enum.Material.Ground))
		end)
		traje("Pebetero", c, UNO * 0.36, alma, function()
			adorno(cilindro("Vela", 1, 2, c * CFrame.new(0, 1, 0), Color3.fromRGB(220, 222, 236), Enum.Material.SmoothPlastic))
		end)
		local llama = adorno(bola("Llama", 0.8, c * Vector3.new(0, 2.5, 0), alma, NEON))
		luz(llama, alma, 32, 2)
		Obra.fuego(llama, alma, 3)
		orilla(c, 18.8, -180, 154, 25.7, 6.4, function(cf)
			cosa("Reja", cf, Vector3.new(8, 5.8, 1), 2.9, Color3.fromRGB(86, 88, 100), METAL)
		end)
		for _, k in { -1, 1 } do
			local arbol = c * CFrame.new(k * 10.5, 0, 10) * gira(0, k * 70, 0)
			traje("ArbolMuerto", arbol, UNO * (1 - k * 0.08), nil, function()
				cilindro("Tronco", 2.8, 13, arbol * CFrame.new(0, 6.5, 0), Color3.fromRGB(150, 156, 172), MADERA)
			end)
			cosa("Urna", c * CFrame.new(k * 9.5, 0, -10.5) * gira(0, k * 30, 0), Vector3.new(3, 5, 3), 2.5, losa, LAJA, alma)
		end
		Obra.nube(Obra.vacio("Niebla", Vector3.new(30, 1, 30), c * CFrame.new(0, 1, 0)), { color = Color3.fromRGB(150, 180, 220), tamano = 7, tamano2 = 10, vida = 7, rapidez = 0.6, porSegundo = 3, clara = 0.86 })
	end,
	Momia = function(c) -- sarcófagos abiertos, un toldo de mercader y dos esfinges
		local azul, luzV, caliza = Color3.fromRGB(36, 62, 142), Color3.fromRGB(150, 255, 100), Color3.fromRGB(206, 182, 132)
		local toldo = c * CFrame.new(0, 0, 15) * gira(0, -4, 0)
		traje("Toldo", toldo, UNO, nil, function()
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					pieza("Poste", Vector3.new(0.6, 9, 0.6), toldo * CFrame.new(x * 6.75, 4.5, z * 5.25), BAMBU, MADERA)
				end
			end
			adorno(pieza("Toldo", Vector3.new(15, 0.5, 12), toldo * CFrame.new(0, 8.7, 0), azul, TELA))
		end)
		for _, k in { -1, 1 } do
			local esfinge = c * CFrame.new(k * 14, 0, 9) * gira(0, k * 12, 0)
			traje("EsfingeChica", esfinge, UNO, luzV, function()
				pieza("Esfinge", Vector3.new(5, 3.6, 12.6), esfinge * CFrame.new(0, 1.8, -0.4), caliza, Enum.Material.Sandstone)
				pieza("Esfinge", Vector3.new(4.6, 4.6, 3.2), esfinge * CFrame.new(0, 5.9, -2.5), caliza, Enum.Material.Sandstone)
			end)
		end
		for i, k in { -1, 1 } do
			local s = c * CFrame.new(k * 4.4, 0, 1) * gira(0, k * 16, 0)
			traje("Sarcofago", s, Vector3.new(0.88, 0.82, 0.86), luzV, function()
				pieza("Sarcofago", Vector3.new(4.2, 2.6, 8.4), s * CFrame.new(0, 1.3, 0), caliza, Enum.Material.Sandstone)
				adorno(pieza("Sarcofago", Vector3.new(3, 0.3, 7.2), s * CFrame.new(0, 2.6, 0), Color3.fromRGB(24, 18, 22), LAJA))
				for z = -1, 1, 2 do
					adorno(pieza("Faja", Vector3.new(4.5, 0.7, 0.8), s * CFrame.new(0, 1.7, z * 2.6), if i == 1 then azul else Obra.Color.Oro, METAL))
				end
			end)
			local tapa = s * CFrame.new(k * 2.9, 2.1, 0.6) * gira(0, k * 6, k * -56)
			traje("TapaSarcofago", tapa * CFrame.new(0, -0.4, 0), Vector3.new(0.86, 0.9, 0.86), luzV, function()
				pieza("TapaSarcofago", Vector3.new(4.2, 0.8, 8), tapa, Obra.Color.Oro, METAL)
				adorno(pieza("TapaSarcofago", Vector3.new(2.2, 1.1, 2.2), tapa * CFrame.new(0, 0.1, -2.6), azul, METAL))
				adorno(pieza("TapaSarcofago", Vector3.new(2.8, 0.9, 0.5), tapa * CFrame.new(0, 0.15, 0.6), azul, METAL))
			end)
		end
		for i = 0, 2 do
			local v = c * CFrame.new(-2.4 + i * 2.3, 0, 8.4 - i % 2)
			traje("Vasija", v * gira(0, i * 50, 0), UNO, nil, function()
				cilindro("Vaso", 1.7, 2.2, v * CFrame.new(0, 1.1, 0), caliza, Enum.Material.Sandstone)
				adorno(bola("Vaso", 1.5, v * Vector3.new(0, 2.5, 0), if i == 1 then azul else Obra.Color.Oro, METAL))
			end)
		end
		local farol = adorno(bola("Llama", 1.1, c * Vector3.new(0, 3.4, -4.6), luzV, NEON))
		traje("Pebetero", c * CFrame.new(0, 0, -4.6), UNO * 0.5, luzV, function()
			cilindro("Pebetero", 1.5, 2.8, c * CFrame.new(0, 1.4, -4.6), azul, METAL)
		end)
		luz(farol, luzV, 30, 1.7)
		Obra.fuego(farol, luzV, 4)
	end,
	Chacal = function(c) -- altar con obeliscos, y dos esfinges que cuidan la entrada
		local oro, luzV, negra = Obra.Color.Oro, Color3.fromRGB(150, 255, 100), Color3.fromRGB(62, 56, 72)
		for _, k in { -1, 1 } do
			local esfinge = c * CFrame.new(k * 9.5, 0, -12.5)
			traje("EsfingeChica", esfinge, UNO, luzV, function()
				pieza("Esfinge", Vector3.new(5, 3.6, 12.6), esfinge * CFrame.new(0, 1.8, -0.4), negra, Enum.Material.Sandstone)
				pieza("Esfinge", Vector3.new(4.6, 4.6, 3.2), esfinge * CFrame.new(0, 5.9, -2.5), negra, Enum.Material.Sandstone)
			end)
		end
		traje("Basa", c, Vector3.new(0.72, 0.76, 0.62), luzV, function()
			pieza("AltarChacal", Vector3.new(6, 1.2, 4.4), c * CFrame.new(0, 0.6, 0), negra, LAJA)
			pieza("AltarChacal", Vector3.new(4.6, 1.8, 3.2), c * CFrame.new(0, 2, 0), negra, LAJA)
			adorno(pieza("AltarChacal", Vector3.new(5, 0.4, 3.6), c * CFrame.new(0, 2.85, 0), oro, METAL))
		end)
		local llama = adorno(bola("Llama", 1.3, c * Vector3.new(0, 3.5, 0), luzV, NEON))
		luz(llama, luzV, 32, 1.8)
		Obra.fuego(llama, luzV, 5)
		for _, k in { -1, 1 } do
			local o = c * CFrame.new(k * 8, 0, 3)
			traje("Obelisco", o, Vector3.new(0.58, 0.46, 0.58), luzV, function()
				pieza("Obelisco", Vector3.new(3.8, 1.4, 3.8), o * CFrame.new(0, 0.7, 0), negra, LAJA)
				pieza("Obelisco", Vector3.new(2.5, 10, 2.5), o * CFrame.new(0, 6, 0), negra, LAJA)
				adorno(pieza("Obelisco", Vector3.new(1.9, 1.9, 1.9), o * CFrame.new(0, 11, 0) * gira(45, 0, 35), oro, METAL))
				for y = 0, 2 do
					adorno(pieza("Glifo", Vector3.new(1.1, 1.1, 0.2), o * CFrame.new(0, 3.6 + y * 2.6, -1.22) * gira(0, 0, if y == 1 then 0 else 45), if y == 1 then oro else luzV, NEON))
				end
			end)
		end
	end,
	Esqueleto = function(c) -- estandarte y armas clavadas entre los huesos de una bestia gigante
		local tela, brasa, hueso, hierro = Color3.fromRGB(122, 16, 22), Color3.fromRGB(255, 112, 36), Color3.fromRGB(214, 202, 176), Color3.fromRGB(82, 79, 90)
		traje("Estandarte", c * CFrame.new(0, 0, 2.2), UNO * 1.08, brasa, function()
			barra("Palo", c * Vector3.new(0, 0, 2), c * Vector3.new(0, 14, 2.4), 0.8, Color3.fromRGB(74, 50, 38), MADERA)
			adorno(barra("Palo", c * Vector3.new(-3, 13, 2.2), c * Vector3.new(3, 13, 2.2), 0.6, Color3.fromRGB(74, 50, 38), MADERA))
			adorno(pieza("Tela", Vector3.new(5, 8, 0.3), c * CFrame.new(0, 8.9, 1.7) * gira(-2, 0, 0), tela, TELA))
			adorno(pieza("Tela", Vector3.new(3.5, 3.5, 0.24), c * CFrame.new(0, 4.9, 1.84) * gira(-2, 0, 45), tela, TELA))
			adorno(bola("Craneo", 2.2, c * Vector3.new(0, 14.4, 2.3), hueso, Enum.Material.SmoothPlastic))
			for _, k in { -1, 1 } do
				adorno(pieza("Emblema", Vector3.new(0.6, 5, 0.42), c * CFrame.new(0, 9.2, 1.68) * gira(-2, 0, k * 34), brasa, NEON))
				adorno(pieza("Ojo", Vector3.new(0.5, 0.5, 0.3), c * CFrame.new(k * 0.45, 14.5, 1.24), brasa, NEON))
			end
		end)
		rueda(c, 6, 8.6, function(cf, i) -- lanzas y espadas
			local alto = 5.4 + i % 3 * 1.2
			local clavada = cf * gira(i % 2 * 18 - 4, i * 30, 9 - i % 3 * 9)
			traje(if i % 2 == 0 then "ArmaA" else "ArmaB", clavada, UNO * (alto / 6), nil, function()
				adorno(pieza("Arma", Vector3.new(0.3, alto, 0.3), clavada * CFrame.new(0, alto / 2 - 0.4, 0), if i % 2 == 0 then hierro else Color3.fromRGB(90, 62, 44), if i % 2 == 0 then METAL else MADERA))
				adorno(pieza("Arma", if i % 2 == 0 then Vector3.new(1.9, 0.4, 0.44) else Vector3.new(0.9, 0.9, 0.4), clavada * CFrame.new(0, if i % 2 == 0 then alto - 2 else alto - 0.3, 0) * gira(0, 0, if i % 2 == 0 then 0 else 45), hierro, METAL))
			end)
		end)
		traje("Huesos", c * CFrame.new(4.2, 0, -0.6), UNO, nil, function()
			for i = 0, 3 do
				local p = c * CFrame.new(3.4 + i % 2 * 1.5, 0.5 + i // 3 * 1.2, -2.4 + i * 1.1)
				adorno(bola("Craneo", 1.5, p.Position, Obra.oscuro(hueso, i * 0.06), Enum.Material.SmoothPlastic))
			end
		end)
		local costillas = c * CFrame.new(5.6, 0, 14.4) * gira(0, 90, 0) -- la bestia quedó tendida de lado a lado
		traje("Costillar", costillas, UNO, nil, function()
			for z = -6, 6, 3 do
				for _, k in { -1, 1 } do
					pieza("Costilla", Vector3.new(2.4, 6.4, 1.2), costillas * CFrame.new(k * (if math.abs(z) == 6 then 7.9 else 8.8), 3.2, z), HUESO, LAJA)
				end
			end
		end)
		local craneo = c * CFrame.new(-10.6, 0, 13.6) * gira(0, 78, 0)
		traje("CraneoBestia", craneo, UNO, brasa, function()
			pieza("CraneoBestia", Vector3.new(7.6, 7, 6.5), craneo * CFrame.new(0, 3.4, 4.3), HUESO, LAJA)
			pieza("CraneoBestia", Vector3.new(4.5, 3.6, 8.5), craneo * CFrame.new(0, 1.7, -2.8), HUESO, LAJA)
		end)
		orilla(c, 18, -210, -150, 30, 5, function(cf)
			cosa("Barricada", cf, Vector3.new(8.4, 3.4, 2), 1.7, PALO, MADERA)
		end)
		local fuego = c * CFrame.new(-5, 0, -2)
		traje("Pebetero", fuego, UNO * 0.5, brasa, function()
			cilindro("Tambo", 2.6, 2.8, fuego * CFrame.new(0, 1.4, 0), hierro, Enum.Material.CorrodedMetal)
		end)
		local llama = adorno(cilindro("Llama", 2.1, 0.5, fuego * CFrame.new(0, 2.8, 0), brasa, NEON))
		luz(llama, brasa, 32, 1.8)
		Obra.fuego(llama, brasa, 6)
	end,
	Brujo = function(c) -- caldero en un círculo de piedras, entre hongos más altos que una casa
		local brasa, negra = Color3.fromRGB(255, 112, 36), Color3.fromRGB(58, 48, 54)
		Obra.aroSuelo(c.Position, 20, 0.5, 0.14, brasa, Color3.fromRGB(74, 58, 60), LAJA)
		traje("Caldero", c, UNO, brasa, function()
			cilindro("Caldero", 5, 1.2, c * CFrame.new(0, 1.3, 0), negra, METAL)
			cilindro("Caldero", 6.2, 2, c * CFrame.new(0, 2.8, 0), negra, METAL)
			adorno(cilindro("Caldero", 6.8, 0.6, c * CFrame.new(0, 3.9, 0), Obra.claro(negra, 0.12), METAL))
			rueda(c, 3, 2.3, function(cf, i)
				adorno(pieza("Pata", Vector3.new(0.7, 2, 0.7), cf * CFrame.new(0, 0.9, 0) * gira(-14, i, 0), negra, METAL))
			end)
		end)
		local lava = adorno(cilindro("Llama", 5.6, 0.3, c * CFrame.new(0, 4.1, 0), brasa, NEON))
		luz(lava, brasa, 36, 2)
		Obra.fuego(lava, brasa, 7)
		for _, k in { -1, 1 } do
			local t = c * CFrame.new(k * 12.6, 0, 7.3) * gira(0, k * -24, k * 4)
			traje("Totem", t, UNO, brasa, function()
				pieza("Totem", Vector3.new(0.8, 9, 0.8), t * CFrame.new(0, 4.5, 0), Color3.fromRGB(74, 50, 38), MADERA)
			end)
		end
		local seta = Color3.fromRGB(214, 204, 220)
		for _, k in { -1, 1 } do
			local hongo = c * CFrame.new(k * 14.5, 0, 12.5 + k * 1.5) * gira(0, k * 40, 0)
			traje("HongoGigante", hongo, UNO * (1.1 + k * 0.12), nil, function()
				cilindro("Hongo", 3, 10, hongo * CFrame.new(0, 5, 0), seta, Enum.Material.SmoothPlastic)
			end)
		end
		for i, d in { { -17.5, 1, 30, 1 }, { 18, 3.5, 150, 0.85 }, { 2.5, 17.5, 260, 1.15 } } do
			local hongo = c * CFrame.new(d[1], 0, d[2]) * gira(0, d[3], 0)
			traje("HongoMedio", hongo, UNO * d[4], nil, function()
				adorno(cilindro("Hongo", 1.6, 4, hongo * CFrame.new(0, 2, 0), if i == 2 then Obra.oscuro(seta, 0.1) else seta, Enum.Material.SmoothPlastic))
			end)
		end
		cosa("Alambique", c * CFrame.new(-5.5, 0, 15.5) * gira(0, 14, 0), Vector3.new(5.6, 4.4, 3), 2.2, PALO, MADERA, brasa)
		rueda(c, 5, 9.4, function(cf, i)
			local alto = 4.6 + i % 3 * 1.1
			local p = cf * CFrame.new(0, alto / 2 - 0.3, 0) * gira(i % 2 * 9 - 4, i * 14, i % 3 * 6 - 6)
			traje("Menhir", p * CFrame.new(0, -alto / 2, 0), Vector3.new(0.78, alto / 9, 0.74), brasa, function()
				pieza("Menhir", Vector3.new(2.6, alto, 1.7), p, negra, ROCA)
				adorno(pieza("Runa", Vector3.new(0.3, alto * 0.5, 0.2), p * CFrame.new(0, 0.3, -0.84), brasa, NEON))
				adorno(pieza("Runa", Vector3.new(1.2, 0.3, 0.26), p * CFrame.new(0, 0.7, -0.84) * gira(0, 0, 40), brasa, NEON))
			end)
		end)
	end,
}

ADORNOS.LoboCristal = function(c: CFrame, n: number) -- lo que quedó de su última presa, entre peñas y cristales
	local obra = EscenarioNieve.obra
	if n == 1 then -- el de la guarida: una bestia chica, ya en los puros huesos
		local presa = c * gira(0, 64, 0)
		for i, talla in { 0.3, 0.36, 0.34, 0.27 } do
			obra("CostillaBestia", presa * CFrame.new(0, 0, i * 2.9 - 6.4), talla)
		end
		obra("CraneoNieve", presa * CFrame.new(0.6, 0, -7.6) * gira(0, 12, 0), 0.34)
		obra("RocaNieveA", c * CFrame.new(16, 0, 13) * gira(0, 40, 0))
		obra("RocaNieveB", c * CFrame.new(-17, 0, 9) * gira(0, 200, 0))
		obra("CristalB", c * CFrame.new(-14, 0, 14.5) * gira(0, 30, 0))
	else -- el de la cueva: un tronco caído y los cristales con que se afilan los dientes
		obra("TroncoNieve", c * CFrame.new(1, 0, 1.5) * gira(0, 24, 0))
		obra("RocaNieveC", c * CFrame.new(17, 0, 9) * gira(0, 110, 0), 0.9)
		obra("CristalB", c * CFrame.new(-6.4, 0, 3.6) * gira(0, 80, 0), 1.1)
		obra("CristalB", c * CFrame.new(10.5, 0, 14) * gira(0, 200, 0))
	end
	luz(Obra.vacio("Resplandor", UNO, c * CFrame.new(0, 7, 4)), LUNA, 32, 1.3)
	for i, d in { { 6, -4, 20 }, { -7, -6, 130 }, { 9, 4, 250 }, { -10.5, 1, 310 } } do
		regado("HuesosNieve", c * CFrame.new(d[1], 0, d[2]) * gira(0, d[3] + n * 40, 0), 0.9 + i % 2 * 0.2)
	end
end
ADORNOS.Escarchado = function(c: CFrame, n: number) -- el puesto de guardia donde los agarró el invierno: su lumbre azul sigue prendida
	local obra = EscenarioNieve.obra
	hoguera(c, 1)
	if n == 1 then
		obra("TorreHelada", c * CFrame.new(-14, 0, 13) * gira(0, -42, 0))
		obra("TiendaNieve", c * CFrame.new(3.5, 0, 15) * gira(0, 6, 0))
	else
		obra("TiendaNieve", c * CFrame.new(-7, 0, 14) * gira(0, -18, 0))
		obra("TiendaNieve", c * CFrame.new(8.5, 0, 13.5) * gira(0, 22, 0), 0.9)
	end
	obra("Trineo", c * CFrame.new(-14.5, 0, -8.5) * gira(0, 128, 0))
	for _, k in { -1, 1 } do
		obra("PendonHielo", c * CFrame.new(k * 9.5, 0, -17.5) * gira(0, k * 10, 0))
	end
	orilla(c, 21, -112, 112, 44.8, 9, function(cf, i)
		if not (n == 1 and i == 3 or n == 2 and i == 4) then -- detrás de la torre y de la tienda no hace falta
			obra(if i % 2 == 0 then "MuroHelado" else "MuroHeladoRoto", cf)
		end
	end)
end
ADORNOS.Alfa = function(c: CFrame) -- su peña, donde aúlla, y lo que le traen los suyos
	local obra = EscenarioNieve.obra
	obra("PiedraAlfa", c * CFrame.new(0, 0, 13))
	for _, k in { -1, 1 } do
		local cf = c * CFrame.new(k * 15.5, 0, 12.5) * gira(0, k * 50, 0)
		obra("CristalB", cf, 1.25 - k * 0.1)
		luz(Obra.vacio("Resplandor", UNO, cf * CFrame.new(0, 5, -4)), HIELO, 26, 1.4)
	end
	for i, d in { { 8, 3, 70 }, { -9, 2, 200 }, { -5, 6.4, 320 }, { 12, -5, 140 } } do
		regado("HuesosNieve", c * CFrame.new(d[1], 0, d[2]) * gira(0, d[3], 0), 1 + i % 2 * 0.25)
	end
end

-- Los levanta todos y dice dónde nace cada enemigo: al frente y a los lados del centro, nunca donde está lo grande.
local PUESTOS = { [3] = { 0, 100, -100 }, [4] = { 28, -28, 92, -92 } } :: { [number]: { number } } -- grados desde el frente
function Campamentos.construir(): { { tipo: string, pos: Vector3 } }
	local lista: { { tipo: string, pos: Vector3 } } = {}
	local van: { [string]: number } = {}
	for _, d in Campamentos.Lista do
		local c = CFrame.new(d.x, Relieve.piso(d.x, d.z), d.z) * gira(0, d.giro, 0)
		van[d.tipo] = (van[d.tipo] or 0) + 1
		ADORNOS[d.tipo](c, van[d.tipo])
		local function nacen(tipo: string, cuantos: number)
			for _, a in PUESTOS[cuantos] or {} do
				table.insert(lista, { tipo = tipo, pos = c * gira(0, a, 0) * Vector3.new(0, 0, -13) })
			end
		end
		if d.cuantos == 1 then -- el que manda, en medio, delante de lo suyo
			table.insert(lista, { tipo = d.tipo, pos = c * Vector3.new(0, 0, -4) })
		end
		nacen(d.tipo, d.cuantos)
		if d.con then
			nacen(d.con.tipo, d.con.cuantos)
		end
	end
	return lista
end

return Campamentos
