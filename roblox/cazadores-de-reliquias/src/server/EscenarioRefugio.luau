--!strict
-- El refugio: donde apareces, y a donde se vuelve. La plaza con su cofre, el altar y la forja; el mercado a los lados de la avenida; al
-- noreste el patio de práctica, al sureste la plaza de la fuente, al suroeste las casas con su fogata y su huerto, y al noroeste el
-- estanque. Afuera, las huertas, el camino de las estelas y la orilla quemada (ver Compartido/Afueras). Aquí van los bloques que chocan; el
-- suelo de cada rincón, el pasto y los vecinos los pone cada pantalla (ver Compartido/Aldea).
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Afueras = require(Compartido:WaitForChild("Afueras"))
local Aldea = require(Compartido:WaitForChild("Aldea"))
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Obra = require(script.Parent.Obra)

local EscenarioRefugio = {}
local V = Vector3.new
local pieza, adorno, cilindro, luz, emblema, aroSuelo = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.luz, Obra.emblema, Obra.aroSuelo
local PIEDRA, PIEDRA_OSCURA, ARENISCA, ORO = Obra.Color.Piedra, Obra.Color.PiedraOscura, Obra.Color.Arenisca, Obra.Color.Oro
local FUEGO = Color3.fromRGB(255, 170, 70)

-- Lo que presta Mapa: también lo usan los demás lugares.
export type Manos = {
	carpeta: Folder,
	cofre: (id: string, tipo: string, x: number, z: number, piso: number?, mira: Vector3?) -> (),
	columna: (x: number, z: number, alto: number, color: Color3, entera: boolean) -> (),
	antorcha: (x: number, z: number, color: Color3) -> (),
	arco: (nombre: string, base: CFrame, ancho: number, color: Color3) -> (),
}

-- ===== Lo que choca de cada cosa =====
-- Bloques: ancho, alto y fondo; su centro (con el frente hacia -Z); y si lleva: "techo" (dos aguas, con el filo a lo ancho) o "redondo".
local BARRO, TEJA, MADERA, ROCA = Color3.fromRGB(214, 184, 142), Color3.fromRGB(170, 84, 58), Color3.fromRGB(128, 92, 60), Color3.fromRGB(150, 140, 122)
local M = Enum.Material
local HECHAS: { [string]: { color: Color3, material: Enum.Material, b: { { number } }, techo: { number }?, redondo: { { number } }? } } = {
	CasaA = { color = BARRO, material = M.Limestone, b = { { 15, 9.5, 13, 0, 4.75, 0 }, { 1.5, 3.75, 7.5, 8.25, 1.875, 1.25 } }, techo = { 18, 7.4, 16, 0, 9.6, 0 } },
	CasaB = {
		color = BARRO, material = M.Limestone,
		b = { { 11, 11.5, 11, 0, 5.75, 0 }, { 14.5, 0.9, 15, 0, 11.95, -0.25 }, { 13.5, 6.1, 12, 0, 15.45, 1 }, { 16, 2.5, 16, 0, 19.25, 0 }, { 10, 4.5, 10, 0, 21.3, 0 } },
	},
	CasaC = {
		color = BARRO, material = M.Limestone,
		b = { { 25, 9, 9.5, 0, 4.5, 2.75 }, { 0.8, 9, 0.8, -11.25, 4.5, -7 }, { 0.8, 9, 0.8, -3.75, 4.5, -7 }, { 0.8, 9, 0.8, 3.75, 4.5, -7 }, { 0.8, 9, 0.8, 11.25, 4.5, -7 }, { 5, 2.9, 2, 7.25, 1.45, -5 } },
		techo = { 26, 6.8, 16, 0, 9.2, 0 },
	},
	Costales = { color = BARRO, material = M.Fabric, b = { { 8, 3, 5.5, 0.2, 1.5, -0.3 } } },
	Tablero = { color = MADERA, material = M.WoodPlanks, b = { { 9.75, 12.5, 0.75, 0, 6.25, 0 } } },
	Senal = { color = MADERA, material = M.Wood, b = { { 0.8, 12, 0.8, 0, 6, 0 } } },
	Poste = { color = MADERA, material = M.Wood, b = { { 0.6, 14, 0.6, 0, 7, 0 } } },
	Banca = { color = MADERA, material = M.WoodPlanks, b = { { 8, 2, 2.5, 0, 1, -0.13 }, { 8, 3.6, 0.5, 0, 1.8, 1.1 } } },
	Jardinera = { color = ROCA, material = M.Limestone, b = { { 9, 2.1, 3.4, 0, 1.05, 0 } } },
	Pozo = { color = ROCA, material = M.Cobblestone, b = { { 0.8, 9, 0.8, -2.8, 4.5, 0 }, { 0.8, 9, 0.8, 2.8, 4.5, 0 }, { 7.5, 2, 7.5, 0, 9.6, 0 } }, redondo = { { 5.8, 2.75, 1.375 } } },
	Fuente = { color = ROCA, material = M.Limestone, b = {}, redondo = { { 14, 1.4, 0.7 }, { 2.4, 10, 5 }, { 8, 1, 5.7 } } },
	Huerto = { color = MADERA, material = M.Wood, b = { { 15.75, 2, 0.6, 0, 1, -5.1 }, { 15.75, 2, 0.6, 0, 1, 5.1 }, { 0.6, 2, 9.6, -7.6, 1, 0 }, { 0.6, 2, 9.6, 7.6, 1, 0 }, { 0.8, 4.4, 0.8, 4.6, 2.2, 2 } } },
	Tendedero = { color = MADERA, material = M.Wood, b = { { 0.6, 8, 0.6, -6, 4, 0 }, { 0.6, 8, 0.6, 6, 4, 0 } } },
	Armero = { color = MADERA, material = M.WoodPlanks, b = { { 10, 8.4, 2.4, 0, 4.2, 0 } } },
	Valla = { color = MADERA, material = M.Wood, b = { { 8, 4.2, 0.7, 0, 2.1, 0 } } },
	Capibara = { color = Color3.fromRGB(150, 104, 66), material = M.Fabric, b = { { 3, 2.8, 5.2, 0, 1.4, 0.6 } } },
	Llama = { color = Color3.fromRGB(236, 224, 200), material = M.Fabric, b = { { 2.6, 6.2, 5.6, 0, 3.1, 0.9 } } },
	-- lo de las afueras
	Carreta = { color = MADERA, material = M.Wood, b = { { 8, 5, 4.6, 0, 2.5, 0 } } },
	Empalizada = { color = MADERA, material = M.WoodPlanks, b = { { 8, 8, 1.4, 0, 4, 0 } } },
	Barricada = { color = MADERA, material = M.WoodPlanks, b = { { 8.4, 3.4, 2, 0, 1.7, 0 } } },
	Estandarte = { color = Obra.Color.Quemada, material = M.Wood, b = { { 0.8, 14, 0.8, 0, 7, 0 } } },
	CraneoBestia = { color = Color3.fromRGB(214, 200, 170), material = M.Slate, b = { { 7.6, 7, 6.5, 0, 3.4, 4.3 }, { 4.5, 3.6, 8.5, 0, 1.7, -2.8 } } },
	PenascoA = { color = PIEDRA_OSCURA, material = M.Rock, b = { { 12, 9.6, 10.6, 0, 4.6, 0 } } },
	PenascoB = { color = PIEDRA_OSCURA, material = M.Rock, b = { { 8.4, 6.2, 8, 0, 2.9, 0 } } },
}
-- Un puesto del mercado: mostrador, repisa, sus cuatro palos y el toldo.
local function puesto(repisa: number): { { number } }
	local b = { { 10.5, 3.25, 2.25, 0, 1.625, -3.13 }, { 10, repisa, 1.25, 0, repisa / 2, 3.38 }, { 10.5, 0.9, 9, 0, 8.55, 0 } }
	for _, x in { -4.75, 4.75 } do
		for _, z in { -3.75, 3.75 } do
			table.insert(b, { 0.5, 8.1, 0.5, x, 4.05, z })
		end
	end
	return b
end
for nombre, repisa in { PuestoFruta = 7.25, PuestoTela = 7.25, PuestoBarro = 7.25, PuestoPocion = 8 } :: { [string]: number } do
	HECHAS[nombre] = { color = MADERA, material = M.WoodPlanks, b = puesto(repisa) }
end

local function lugar(x: number, z: number, giro: number): CFrame
	return CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
end
local function levanta(que: string, x: number, z: number, giro: number, talla: number?, color: Color3?)
	local h, k, cf = HECHAS[que], talla or 1, lugar(x, z, giro)
	local tinte = color or h.color
	Obra.traje(que, cf, Vector3.one * k, nil, function()
		for _, b in h.b do
			pieza(que, V(b[1], b[2], b[3]) * k, cf * CFrame.new(V(b[4], b[5], b[6]) * k), tinte, h.material)
		end
		for _, b in h.redondo or {} do
			cilindro(que, b[1] * k, b[2] * k, cf * CFrame.new(0, b[3] * k, 0), tinte, h.material)
		end
		local t = h.techo
		if t then -- dos aguas: cada una baja hacia su lado desde el filo
			for lado = 0, 1 do
				Obra.cuna(que, V(t[1], t[2], t[3] / 2) * k, cf * CFrame.Angles(0, lado * math.pi, 0) * CFrame.new(V(0, t[5] + t[2] / 2, -t[3] / 4) * k), TEJA, M.Slate)
			end
		end
	end)
end

-- De cada árbol sólo choca el tronco: grueso y alto.
local TRONCOS: { [string]: { number } } = {
	ArbolA = { 3.4, 14 }, ArbolB = { 3, 22 }, ArbolC = { 2.4, 8 }, Palmera = { 2, 14 }, ArbolSeco = { 2.4, 14 }, ArbolMuerto = { 3, 12 }, Platanera = { 1.8, 7 },
}
local function arbol(que: string, x: number, z: number, giro: number, talla: number)
	local t = TRONCOS[que]
	Obra.traje(que, lugar(x, z, giro), Vector3.one * talla, nil, function()
		cilindro("Tronco", t[1] * talla, t[2] * talla, CFrame.new(x, t[2] * talla / 2, z), Color3.fromRGB(92, 70, 50), M.Wood)
	end)
end
-- Los restos del muro viejo, que ya no cierra nada.
local MUROS: { [string]: { { number } } } = { MuroA = { { 18, 12, 4, 0 } }, MuroB = { { 6, 9, 4, -6 }, { 6, 6.5, 4, 0 }, { 6, 4, 4, 6 } }, MuroC = { { 6, 5.2, 4, 0 } } }
local function muro(que: string, x: number, z: number, giro: number)
	local cf = lugar(x, z, giro)
	Obra.traje(que, cf, Vector3.one, nil, function()
		for _, b in MUROS[que] do
			pieza("Muro", V(b[1], b[2], b[3]), cf * CFrame.new(b[4], b[2] / 2, 0), ARENISCA, M.Cobblestone)
		end
	end)
end

-- Un letrero de tecla sobre una pieza (la forja, el altar). Lo dibuja el juego: Letreros, del cliente.
local function aviso(p: BasePart, nombre: string, accion: string, titulo: string, icono: string, lejos: number?)
	local x = Instance.new("ProximityPrompt")
	x.Name = nombre
	x.Style = Enum.ProximityPromptStyle.Custom
	x:SetAttribute("Icono", icono)
	x.ActionText = accion
	x.ObjectText = titulo
	x.MaxActivationDistance = lejos or 14
	x.RequiresLineOfSight = false
	x.KeyboardKeyCode = Enum.KeyCode.T
	x.GamepadKeyCode = Enum.KeyCode.DPadUp
	x.Parent = p
end

-- Lo que no se ve pero se toca: el cuerpo de un vecino, o el sitio donde sale un letrero.
local function invisible(nombre: string, tam: Vector3, cf: CFrame, choca: boolean): Part
	local p = pieza(nombre, tam, cf, PIEDRA, M.SmoothPlastic)
	p.Transparency = 1
	p.CastShadow = false
	if not choca then
		adorno(p)
	end
	return p
end

-- Altar del refugio: aquí se elige qué poder vive en ti. Un cristal por cada poder que no es de un pase.
local ALTAR = V(-28, 0, 0)
EscenarioRefugio.ALTAR = ALTAR
local function altarPoderes()
	local magia = Color3.fromRGB(150, 110, 255)
	aroSuelo(ALTAR, 21, 0.6, 0.35, magia, PIEDRA_OSCURA, Enum.Material.Cobblestone)
	aroSuelo(ALTAR, 11, 0.5, 0.5, magia, PIEDRA_OSCURA, Enum.Material.Slate)
	local mesa = cilindro("AltarPoderes", 5, 3, CFrame.new(ALTAR + Vector3.new(0, 1.5, 0)), PIEDRA, Enum.Material.Marble)
	cilindro("AltarPoderes", 6.4, 0.7, CFrame.new(ALTAR + Vector3.new(0, 3.2, 0)), PIEDRA, Enum.Material.Marble)
	local gema = adorno(pieza("GemaAltar", Vector3.new(1.7, 1.7, 1.7), CFrame.new(ALTAR + Vector3.new(0, 6, 0)) * CFrame.Angles(math.rad(45), 0, math.rad(35)), magia, Enum.Material.Neon))
	luz(gema, magia, 26, 2)
	aviso(mesa, "Vincular", "Elegir poder", "Altar de poderes", "Altar")
	local poderes = {}
	for _, familia in Habilidades.Orden do
		local f = Habilidades.Familias[familia]
		if f.tipo == "poder" and f.origen ~= "pase" then
			table.insert(poderes, f)
		end
	end
	for i, f in poderes do
		do
			local a = (i - 1) / #poderes * math.pi * 2 + math.pi / 6
			local pos = ALTAR + Vector3.new(math.cos(a) * 8.4, 0, math.sin(a) * 8.4)
			Obra.traje("Fuste", CFrame.new(pos) * CFrame.Angles(0, -a, 0), Vector3.new(0.3, 0.34, 0.3), f.color, function()
				pieza("Pilarcito", Vector3.new(1.8, 3.4, 1.8), CFrame.new(pos + Vector3.new(0, 1.7, 0)), PIEDRA_OSCURA, Enum.Material.Slate)
			end)
			Obra.traje("Cristal", CFrame.new(pos + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, a, 0), Vector3.one * 0.8, f.color, function()
				adorno(pieza("CristalAltar", Vector3.new(0.9, 2.2, 0.9), CFrame.new(pos + Vector3.new(0, 4.7, 0)) * CFrame.Angles(0, a, math.rad(10)), f.color, Enum.Material.Neon))
			end)
		end
	end
end

-- Estatua del primer cazador: encapuchado, con las dos manos sobre su espada clavada. Mira hacia -Z.
local function primerCazador(base: CFrame)
	local marmol, sombra, brillo = PIEDRA, PIEDRA:Lerp(Color3.new(0, 0, 0), 0.22), Color3.fromRGB(255, 215, 90)
	local MARMOL = Enum.Material.Marble
	pieza("Pedestal", Vector3.new(15, 1.4, 13), base * CFrame.new(0, 0.7, 0), PIEDRA_OSCURA, Enum.Material.Slate)
	pieza("Pedestal", Vector3.new(12, 5, 10), base * CFrame.new(0, 3.6, 0), sombra, Enum.Material.Slate)
	pieza("Pedestal", Vector3.new(13, 1, 11), base * CFrame.new(0, 6.5, 0), marmol, MARMOL)
	adorno(pieza("Inscripcion", Vector3.new(8, 0.35, 0.3), base * CFrame.new(0, 4.4, -5.05), brillo, Enum.Material.Neon))
	adorno(pieza("Inscripcion", Vector3.new(5, 0.35, 0.3), base * CFrame.new(0, 3.3, -5.05), brillo, Enum.Material.Neon))
	-- túnica que se abre hacia abajo
	for i, d in { { 7.4, 3.4, 5.4, 8.6 }, { 6.3, 3.4, 4.7, 11.9 }, { 5.3, 2.6, 4, 14.8 }, { 5.9, 3.4, 3.7, 17.6 } } do
		pieza("Estatua", Vector3.new(d[1], d[2], d[3]), base * CFrame.new(0, d[4], 0), if i == 3 then sombra else marmol, MARMOL)
	end
	for k = -2, 2 do -- pliegues
		pieza("Estatua", Vector3.new(0.7, 6.4, 0.7), base * CFrame.new(k * 1.45, 10.1, -2.5 - (k % 2) * 0.2) * CFrame.Angles(math.rad(-4), 0, math.rad(k * 3)), if k % 2 == 0 then sombra else marmol, MARMOL)
	end
	pieza("Estatua", Vector3.new(8.4, 1.5, 4.3), base * CFrame.new(0, 19.2, 0.1), marmol, MARMOL)
	pieza("Estatua", Vector3.new(8, 12.6, 0.9), base * CFrame.new(0, 13.4, 2.9) * CFrame.Angles(math.rad(6), 0, 0), sombra, MARMOL)
	-- capucha con la cara en sombra
	pieza("Estatua", Vector3.new(3.7, 3.8, 3.4), base * CFrame.new(0, 21.7, 0.2), marmol, MARMOL)
	pieza("Estatua", Vector3.new(2.7, 1.3, 3), base * CFrame.new(0, 24, 0.5) * CFrame.Angles(math.rad(12), 0, 0), marmol, MARMOL)
	adorno(pieza("Sombra", Vector3.new(2.5, 2.7, 0.5), base * CFrame.new(0, 21.5, -1.4), Color3.fromRGB(18, 18, 26), Enum.Material.SmoothPlastic))
	for _, lado in { -1, 1 } do
		adorno(pieza("Ojo", Vector3.new(0.6, 0.22, 0.2), base * CFrame.new(lado * 0.6, 21.8, -1.68) * CFrame.Angles(0, 0, math.rad(lado * 12)), brillo, Enum.Material.Neon))
		local hombro, codo, mano = base * Vector3.new(lado * 3.6, 18.6, -0.4), base * Vector3.new(lado * 3.9, 15.4, -1.9), base * Vector3.new(lado * 0.5, 15.2, -4)
		pieza("Estatua", Vector3.new(2.4, 2.2, 2.8), base * CFrame.new(lado * 3.9, 19, -0.1) * CFrame.Angles(0, 0, math.rad(-lado * 14)), sombra, MARMOL)
		Obra.barra("Estatua", hombro, codo, 1.9, marmol, MARMOL)
		Obra.barra("Estatua", codo, mano, 1.6, marmol, MARMOL)
	end
	-- la espada
	pieza("Estatua", Vector3.new(0.7, 2.8, 0.7), base * CFrame.new(0, 15, -4.1), sombra, MARMOL)
	pieza("Estatua", Vector3.new(4.4, 0.8, 1.1), base * CFrame.new(0, 13.4, -4.1), marmol, MARMOL)
	local hoja = pieza("Hoja", Vector3.new(1.2, 6.2, 0.45), base * CFrame.new(0, 10, -4.1), brillo, Enum.Material.Neon)
	luz(hoja, brillo, 26, 1.5)
end

-- ===== Los rincones =====
local function plaza(m: Manos)
	local aparicion = Instance.new("SpawnLocation")
	aparicion.Name = "Aparicion"
	aparicion.Anchored = true
	aparicion.Neutral = true
	aparicion.Duration = 0
	aparicion.Size = V(14, 1, 14)
	aparicion.CFrame = CFrame.new(0, 0.2, 40) -- mira hacia -Z, donde está el primer cofre
	aparicion.Color = Color3.fromRGB(240, 210, 130)
	aparicion.Material = M.Sandstone
	aparicion.TopSurface = Enum.SurfaceType.Smooth
	aparicion.BottomSurface = Enum.SurfaceType.Smooth
	aparicion.Parent = m.carpeta
	-- el mosaico del sol, y sobre él el cofre de los que empiezan, de cara a donde apareces
	Obra.traje("MosaicoPlaza", CFrame.new(0, 0, 5), V(0.94, 1, 0.94), nil, function()
		cilindro("Mosaico", 33.6, 0.25, CFrame.new(0, 0.125, 5), ARENISCA, M.Limestone)
	end)
	m.cofre("elegido", "Elegido", 0, 5, 0.25, V(0, 0, 40))
	m.arco("EntradaRuinas", CFrame.new(0, 0, -82), 30, ARENISCA)
	m.arco("EntradaRoja", CFrame.new(0, 0, 82), 30, Obra.Color.Quemada)
	for _, lado in { -1, 1 } do
		m.antorcha(lado * 30, 40, FUEGO)
		m.antorcha(lado * 16, -72, FUEGO) -- a los lados de la salida al norte
	end
	local t = Aldea.TableroMapa
	levanta("Tablero", t.x, t.z, t.giro)
	aviso(invisible("TableroMapa", Vector3.one, lugar(t.x, t.z, t.giro) * CFrame.new(0, 5, -1.4), false), "VerMapa", "Ver el mapa", "Tablero de la plaza", "Secretos")
	levanta("Senal", -18.5, 23, -142)
	levanta("Banca", 28, 14, 90)
	levanta("Jardinera", 22, -17, -35)
	levanta("Jardinera", -21, -17, 35)
	for _, x in { -14.5, 14.5 } do
		levanta("Jardinera", x, 54, 90)
	end
	for _, z in { 28, -27, -45, -63, 66 } do -- de los postes de la avenida cuelgan las guirnaldas (ver Vecindario)
		levanta("Poste", -13, z, 0)
		levanta("Poste", 13, z, 180)
	end
end

local function mercado()
	levanta("PuestoFruta", -21, -36, -90)
	levanta("PuestoBarro", -21, -54, -90)
	levanta("PuestoPocion", 21, -36, 90)
	levanta("PuestoTela", 21, -54, 90)
	levanta("Costales", 24, -25.4, 20)
	aviso(invisible("Mostrador", Vector3.one, CFrame.new(16.6, 4.6, -36), false), "Comprar", "Comprar", "Pócimas y cofres", "Tienda")
end

-- La zona de mejoras.
local function forja()
	pieza("PisoForja", V(26, 0.6, 26), CFrame.new(46, 0.1, 0), PIEDRA_OSCURA, M.Cobblestone)
	local yunque: Part
	local k = 0.45 -- a la altura de los golpes de la herrera
	pieza("Tarima", V(5, 0.6, 3.6), CFrame.new(47, 0.7, -4.4), MADERA, M.WoodPlanks) -- donde se para ella
	Obra.traje("Yunque", CFrame.new(46, 0.4, 0), Vector3.one * k, nil, function()
		yunque = pieza("Forja", V(7, 2, 3.4) * k, CFrame.new(46, 0.4 + 4.6 * k, 0), Color3.fromRGB(62, 62, 72), M.Metal)
		pieza("Yunque", V(3, 3, 2.4) * k, CFrame.new(46, 0.4 + 2.1 * k, 0), Color3.fromRGB(50, 50, 58), M.Metal)
		pieza("Yunque", V(5, 0.8, 3.4) * k, CFrame.new(46, 0.4 + 0.4 * k, 0), Color3.fromRGB(50, 50, 58), M.Metal)
	end)
	Obra.traje("Horno", CFrame.new(57, 0, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.one, nil, function()
		pieza("Horno", V(9, 12, 10), CFrame.new(57, 6, 0), PIEDRA_OSCURA, M.Cobblestone)
		pieza("Horno", V(5, 12, 5), CFrame.new(58, 18, 0), PIEDRA_OSCURA, M.Cobblestone)
		local boca = adorno(pieza("Llama", V(0.6, 5, 5), CFrame.new(52.4, 4, 0), Color3.fromRGB(255, 130, 40), M.Neon))
		luz(boca, Color3.fromRGB(255, 140, 50), 34, 2.4)
		emblema(CFrame.new(55.2, 17.5, 0) * CFrame.Angles(0, math.rad(90), 0), 2.6, ORO) -- pegado a la chimenea
	end)
	aviso(yunque, "Forjar", "Mejorar", "Zona de mejoras", "Mejoras")
end

local function patio()
	local t = Aldea.TableroPractica
	levanta("Tablero", t.x, t.z, t.giro)
	levanta("Armero", 63.5, -65, 180)
	for x = 46, 78, 8 do
		levanta("Valla", x, -28, 0)
	end
	levanta("Valla", 31, -63.5, 90)
	levanta("Valla", 31, -55.5, 90)
	muro("MuroB", 50, -78, 0)
	arbol("ArbolC", 63, -76, 40, 0.8)
	arbol("ArbolB", 79, -75, 0, 0.85)
	arbol("ArbolB", 81, -7, 200, 0.9)
	arbol("ArbolC", 75.5, 11, 100, 0.85)
	muro("MuroA", 88.5, -1, 90)
end

local function fuente()
	levanta("Fuente", 48, 46, 0)
	levanta("CasaC", 78, 34, 90)
	levanta("Banca", 48, 59.4, 0)
	levanta("Banca", 33.5, 57, -20)
	levanta("Jardinera", 62, 27, 90)
	arbol("ArbolC", 36, 27.5, 10, 0.85)
	arbol("ArbolC", 26, 67, 250, 0.8)
	arbol("ArbolB", 63, 71, 90, 0.85)
	arbol("ArbolA", 81, 69, 30, 0.95)
	muro("MuroB", 88, 55, 90)
	muro("MuroB", 46, 78, 180)
	muro("MuroC", 32, 78, 180)
end

local function casas()
	levanta("CasaA", -76, 46, -90)
	levanta("CasaB", -48, 70, 0)
	-- la fogata donde el abuelo cuenta historias: piedras, tres troncos para sentarse y su olla
	local f = lugar(-46, 42, -90)
	Obra.traje("Fogon", f, Vector3.one, nil, function()
		cilindro("Fogon", 4.6, 1.1, f * CFrame.new(0, 0.55, 0), ROCA, M.Slate)
		for _, t in { { -4.25, -2.5, 60 }, { 4.25, -2.5, -60 }, { 0, 5, 0 } } do
			pieza("Tronco", V(3, 1.9, 1.75), f * CFrame.new(t[1], 0.95, t[2]) * CFrame.Angles(0, math.rad(t[3]), 0), MADERA, M.Wood)
		end
	end)
	local llama = invisible("Fogata", V(1.6, 0.4, 1.6), f * CFrame.new(0, 1.2, 0), false)
	Obra.fuego(llama, FUEGO, 2.6)
	luz(llama, FUEGO, 30, 2)
	Obra.nube(invisible("Vapor", V(1.4, 0.2, 1.4), f * CFrame.new(0, 3.3, 0), false), {
		color = Color3.fromRGB(236, 232, 224), tamano = 0.8, tamano2 = 2.2, vida = 3, rapidez = 2, porSegundo = 1.6, clara = 0.55, cae = 0.8, abre = 14,
	})
	levanta("Huerto", -78, 20, 0)
	levanta("Pozo", -26, 65, 0)
	levanta("Tendedero", -65.5, 67, 8)
	arbol("ArbolC", -29, 27, 300, 0.85)
	arbol("ArbolB", -84, 69, 60, 0.85)
	arbol("ArbolC", -30, 77, 0, 0.75)
	muro("MuroA", -68, 78.5, 180)
	muro("MuroC", -88, 32, 90)
end

local function estanque()
	-- la orilla de piedra se pisa; adentro, el agua llega a la rodilla
	local cf = lugar(-56, -46, 0)
	Obra.traje("Estanque", cf, Vector3.one, nil, function()
		for i = 0, 11 do
			local a = (i + 0.5) / 12 * 2 * math.pi
			local p = V(math.cos(a) * 13.6, 0, math.sin(a) * 9.7)
			local va = V(-math.sin(a) * 13.6, 0, math.cos(a) * 9.7).Unit
			pieza("Orilla", V(7.4, 1.25 - i % 2 * 0.04, 2.6), cf * CFrame.lookAlong(p + V(0, 0.62 - i % 2 * 0.02, 0), va) * CFrame.Angles(0, math.pi / 2, 0), ROCA, M.Limestone)
		end
	end)
	levanta("Banca", -36.5, -44, 90)
	arbol("ArbolA", -80, -68, 120, 1)
	arbol("ArbolB", -36, -70, 0, 0.9)
	arbol("Palmera", -77.5, -30.5, 0, 1)
	arbol("Palmera", -39.4, -59, 140, 0.85)
	muro("MuroA", -60, -78.5, 0)
	muro("MuroB", -88, -23, 90)
end

-- ===== Las afueras =====
local function afueras()
	for _, c in Afueras.Cosas do
		if TRONCOS[c[1]] then
			arbol(c[1], c[2], c[3], c[4], c[5])
		else
			levanta(c[1], c[2], c[3], c[4], c[5])
		end
	end
	for i, e in Afueras.Estelas do -- con el emblema de su jefe: cada pantalla enciende los que ya venciste (client/Sellos); al leerla se abre el mapa
		local cf = lugar(e[1], e[2], if e[2] > 0 then -28 else 208) -- un poco vueltas hacia quien llega del refugio
		local suya = Config.Sellos[i]
		Obra.traje("Estela", cf, Vector3.one, suya.color, function()
			local p = pieza("Estela", V(5.5, 15, 2.2), cf * CFrame.new(0, 7.5, 0), PIEDRA, M.Slate)
			local info = Config.Enemigos[suya.jefe]
			aviso(p, "Leer", "Leer", if info.jefe then `{info.nombre} · Nivel {info.jefe.nivel}` else info.nombre, "Runa" .. string.sub(suya.jefe, 5), 10)
			p:SetAttribute("DeJefe", suya.jefe)
		end)
		Obra.traje("EmblemaEstela", cf, V(i, 0, 0), nil, function()
			adorno(pieza("Emblema", V(3.1, 3.1, 0.4), cf * CFrame.new(0, 10, -1.3), Color3.fromRGB(146, 130, 106), M.Slate))
		end)
	end
end

function EscenarioRefugio.construir(m: Manos)
	plaza(m)
	mercado()
	forja()
	altarPoderes()
	local estatua = lugar(-55, 0, -90)
	Obra.traje("Guardian", estatua, V(1.15, 0.9, 1.1), Color3.fromRGB(255, 215, 90), function()
		primerCazador(estatua)
	end)
	patio()
	fuente()
	casas()
	estanque()
	afueras()
	-- lo que queda del círculo de columnas
	m.columna(-54.5, 24, 12, ARENISCA, false)
	m.columna(-66.5, -19.5, 22, ARENISCA, true)
	m.columna(53, -20.8, 22, ARENISCA, true)
	-- los que viven aquí
	for _, a in Aldea.Animales do
		levanta(a.que, a.x, a.z, a.giro, a.talla)
	end
	for _, v in Aldea.Vecinos do
		local alto = v.alto - (if v.sentado then 1 else 0.6)
		local p = pieza("Vecino", V(2.2, alto, 1.6), lugar(v.x, v.z, v.giro) * CFrame.new(0, alto / 2, 0), PIEDRA_OSCURA, M.Slate) -- una estatua, mientras llega su cuerpo
		p:SetAttribute("Vecino", v.id)
		if v.id == "Maestra" then
			aviso(p, "Aprender", "Cómo se pelea", v.nombre, "Guia")
		elseif v.id == "Abuelo" or v.id == "Hortelana" then
			aviso(p, "Platicar", "Platicar", v.nombre, "Mision")
		elseif v.id == Config.Cazador.Vecino then
			aviso(p, "Misiones", "Hablar", v.nombre, "Llamado")
			invisible("Cazador", Vector3.one, CFrame.new(v.x, 2, v.z), false) -- a donde señala la flecha
		end
	end
end

return EscenarioRefugio
