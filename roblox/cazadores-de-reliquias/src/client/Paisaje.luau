--!strict
-- Viste el mundo con piezas de pixel art. El servidor levanta el mapa con bloques y marca cada cosa (Obra.traje); aquí, en cada
-- pantalla, se cubren con columnas, árboles, riscos y tiendas de verdad, se siembra el pasto y se cuelgan las islas del cielo.
-- Es sólo dibujo: los que chocan siguen siendo los bloques, así que las reglas son iguales para todos. Si un juego de piezas no
-- llega, esa parte del mundo se queda con sus bloques.
-- Se viste de cerca a lejos, y lo de lejos hasta que lo de cerca terminó de bajar (ver «De a poquito»).
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Afueras = require(Compartido:WaitForChild("Afueras"))
local Aldea = require(Compartido:WaitForChild("Aldea"))
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Despeje = require(script.Parent:WaitForChild("Despeje"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Mosaicos = require(script.Parent:WaitForChild("Mosaicos"))
local Pieles = require(script.Parent:WaitForChild("Pieles"))
local Roja = require(script.Parent:WaitForChild("Roja"))
local Salas = require(script.Parent:WaitForChild("Salas"))
local Selva = require(script.Parent:WaitForChild("Selva"))
local Sellos = require(script.Parent:WaitForChild("Sellos"))
local Valle = require(script.Parent:WaitForChild("Valle"))
local Vecindario = require(script.Parent:WaitForChild("Vecindario"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Paisaje = {}
local V = Vector3.new
local UNO = Vector3.one
local carpeta = Instance.new("Folder")
carpeta.Name = "Paisaje"

-- ===== Lugares apartados =====
-- Cada uno tiene su carpeta: se viste la primera vez que te acercas a su entrada y se descuelga al rato de irte. Así tu pantalla
-- sólo carga con lo que puedes llegar a ver, por muchos que haya.
type Aparte = { f: Folder, zona: Config.Zona, entradas: { Vector3 }, aguas: { BasePart }, pedido: boolean, visto: number }
local CERCA, SE_GUARDA = 110, 20 -- studs de la entrada; segundos sin nadie
local apartes: { [string]: Aparte } = {}
for _, z in Config.Aparte do
	local f = Instance.new("Folder")
	f.Name = z.clima
	apartes[z.clima] = { f = f, zona = z, entradas = {}, aguas = {}, pedido = false, visto = 0 }
end
-- ¿De qué lugar apartado es lo que está en `p`? Es el clima de su zona. nil: es del mapa.
local function lugarDe(p: Vector3): string?
	if math.abs(p.X) < 1000 then
		return nil
	end
	local cual, cerca = nil, math.huge
	for nombre, a in apartes do
		local z = a.zona
		local d = math.abs(p.X - (z.x0 + z.x1) / 2) + math.abs(p.Z - (z.z0 + z.z1) / 2)
		if d < cerca then
			cual, cerca = nombre, d
		end
	end
	return cual
end

local function dondeEstas(): Vector3?
	local c = Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") and r.Position == r.Position then -- un tramposo puede llegar a no tener lugar
		return r.Position
	end
	return nil
end

-- ===== Lo que está bajando =====
-- La forma de cada pieza y la textura de cada juego de piezas bajan de internet la primera vez que se dibujan. Aquí se lleva la cuenta de lo que
-- ya se pidió y todavía no llega.
local bajando: { [string]: number } = {} -- cada contenido, y cuándo se pidió
local faltan, pedidos = 0, 0
local conocidos: { [string]: boolean } = {}
local function pedir(id: string)
	if id ~= "" and not conocidos[id] then
		conocidos[id] = true
		bajando[id] = os.clock()
		faltan += 1
		pedidos += 1
	end
end
local texturas: Instance? = nil
local function texturaDe(kit: string): string -- "" si no se sabe (sólo el juego publicado las tiene anotadas)
	local f = texturas or ReplicatedStorage:FindFirstChild("Texturas")
	texturas = f
	local id = f and f:GetAttribute(kit)
	return if type(id) == "string" then id else ""
end
-- ¿Ya se acabó de bajar (o se supo que no va a llegar)?
local function acabo(id: string, desde: number): boolean
	local bien, va = pcall(ContentProvider.GetAssetFetchStatus, ContentProvider, id)
	local pasan = os.clock() - desde
	if not bien then
		return true
	elseif va == Enum.AssetFetchStatus.None then
		return pasan > 1.5 -- nadie la pidió: no se ve desde aquí
	end
	return va ~= Enum.AssetFetchStatus.Loading or pasan > 90
end

-- ===== Piezas =====
type Parte = { p: BasePart, base: Vector3, luz: boolean, forma: string, kit: string, vista: boolean }
local piezas: { [string]: { Parte } } = {}
local mide: { [string]: Vector3 } = {} -- ancho, alto y fondo de cada una
local frente: { [string]: number } = {} -- hasta dónde sale su cara (-Z)
local sinBano: { [string]: boolean } = {} -- las que ya traen los colores de su tierra (ver `tierraDe`)
local PINTADOS: { [string]: boolean } = { Roja = true, Gigantes = true, Tumba = true, Fortaleza = true, Templo = true, Suelos = true, Alborada = true, Glaciar = true, Nieve = true, ManosColoso = true, Gruta = true } -- los juegos hechos para un solo lugar
local azar = Random.new(77)
-- Aquí cada pieza se busca por su nombre. La Tumba y la Fundición hicieron, cada una, sus «montones»: con el mismo nombre salían los dos
-- encimados, el oro del Faraón sobre la chatarra del Autómata. `repetidas`: los nombres que traen dos juegos distintos (debe estar vacía).
local APODO: { [string]: { [string]: string } } = { Fundicion = { MontonA = "ChatarraA", MontonB = "ChatarraB" } }
Paisaje.repetidas = {} :: { string }
-- Lo que alguien quiso poner antes de que llegara: se queda sin ello para siempre (debe estar vacía; ver `con` en TRAJES).
Paisaje.faltaron = {} :: { [string]: boolean }

local function alistar(kit: Model)
	local apodos = APODO[kit.Name] or {}
	for _, x in kit:GetChildren() do
		local de, base = x:GetAttribute("De"), x:GetAttribute("Base")
		if x:IsA("BasePart") and type(de) == "string" and typeof(base) == "CFrame" then
			local nombre = apodos[de] or de
			local p = x:Clone()
			for atributo in p:GetAttributes() do
				p:SetAttribute(atributo, nil)
			end
			local lista = piezas[nombre] or {}
			if lista[1] and lista[1].kit ~= kit.Name then
				table.insert(Paisaje.repetidas, nombre)
			end
			table.insert(lista, {
				p = p, base = base.Position, luz = p.Material == Enum.Material.Neon,
				forma = if p:IsA("MeshPart") then p.MeshId else "", kit = kit.Name, vista = false,
			})
			piezas[nombre] = lista
			sinBano[nombre] = PINTADOS[kit.Name]
			local m, alto = mide[nombre] or Vector3.zero, base.Y + p.Size.Y / 2
			mide[nombre] = V(math.max(m.X, p.Size.X), math.max(m.Y, alto), math.max(m.Z, p.Size.Z))
			frente[nombre] = math.min(frente[nombre] or 0, base.Z - p.Size.Z / 2)
		end
	end
end

-- Pone una pieza apoyada en `cf`. `luz`: color de sus símbolos encendidos; `tinte`: baño de color para su textura.
-- ===== Lo chico, sólo por donde andas =====
-- Entre matas y orillas hay miles. En las pantallas táctiles las que quedan lejos se guardan (desde ahí miden unos puntos) y vuelven antes de
-- que llegues. Van por cuadros de terreno, y de a pocos por vez para que no se sienta. A cuántos studs se guarda cada cosa:
local MATA, ORILLA = 130, 250
local RALOS: { [string]: number } = {
	PastoA = MATA, PastoB = MATA, PastoC = MATA, FlorA = MATA, FlorB = MATA, FlorC = MATA, Trebol = MATA, MataFlor = MATA, Nenufar = MATA, MataCeniza = MATA, FlorBrasa = MATA, Huesitos = MATA,
	TaludA = ORILLA, TaludB = ORILLA, TaludC = ORILLA, TaludD = ORILLA, TaludRocaA = ORILLA, TaludRocaB = ORILLA, TaludRocaC = ORILLA, OrillaLosa = ORILLA, Laja = ORILLA, Huella = ORILLA,
	MataNieveA = MATA, MataNieveB = MATA, HuesosNieve = MATA, OrillaNieveA = ORILLA, OrillaNieveB = ORILLA, OrillaNieveC = ORILLA, OrillaNieveD = ORILLA, HuellaNieve = ORILLA,
	CenizaA = ORILLA, CenizaB = ORILLA, CenizaC = ORILLA, CenizaD = ORILLA, PenaA = ORILLA, PenaB = ORILLA, PenaC = ORILLA, BrasaA = ORILLA, BrasaB = ORILLA, BrasaC = ORILLA,
}
-- Las sombras, igual: en un celular de verdad dibujarlas cuesta tanto como dibujar todo lo demás, y de lejos el piso se ve de canto y no se
-- notan. Hace sombra lo que tienes cerca; lo muy alto (acantilados, torres, espadas gigantes), desde más lejos.
local SOMBRA, SOMBRA_ALTA, ALTISIMO = 120, 220, 36
local CUADRO, DE_A = 64, 160 -- lo que mide cada cuadro; cuántas piezas cambian por vez
type Cuadro = { x: number, z: number, lejos: number, sombra: boolean, partes: { BasePart }, puesto: boolean, donde: Instance }
local cuadros: { [string]: Cuadro } = {}
local function mostrar(c: Cuadro, p: BasePart)
	if c.sombra then
		p.CastShadow = c.puesto
	else
		p.Parent = if c.puesto then c.donde else nil
	end
end
local function anotar(p: BasePart, donde: Instance, lejos: number, sombra: boolean)
	local x, z = p.Position.X // CUADRO, p.Position.Z // CUADRO
	local clave = `{x},{z},{lejos},{sombra}`
	local c = cuadros[clave] or { x = (x + 0.5) * CUADRO, z = (z + 0.5) * CUADRO, lejos = lejos, sombra = sombra, partes = {}, puesto = true, donde = donde }
	cuadros[clave] = c
	table.insert(c.partes, p)
	if not c.puesto then
		mostrar(c, p)
	end
end
local function ventilar(desde: Vector3)
	local cambios = 0
	for _, c in cuadros do
		local d = math.sqrt(math.max(0, math.abs(desde.X - c.x) - CUADRO / 2) ^ 2 + math.max(0, math.abs(desde.Z - c.z) - CUADRO / 2) ^ 2)
		local va = d < (if c.puesto then c.lejos + 40 else c.lejos)
		if va ~= c.puesto and (cambios < DE_A or d < 60) then -- lo que tienes encima, ya
			cambios += #c.partes
			c.puesto = va
			for _, p in c.partes do
				mostrar(c, p)
			end
		end
	end
end

local GRANDE = "Nieve" -- de los lugares apartados, el único tan grande que lo chico también se guarda lejos
local recientes: { BasePart }? = nil -- lo que va poniendo el traje de turno
local function poner(nombre: string, cf: CFrame, escala: Vector3, luz: Color3?, tinte: Color3?, sinSombra: boolean?): { BasePart }
	local puestas = {}
	local lugar = lugarDe(cf.Position)
	local donde = if lugar then apartes[lugar].f else carpeta
	if not piezas[nombre] then
		Paisaje.faltaron[nombre] = true
	end
	for _, x in piezas[nombre] or {} do
		if not x.vista then
			x.vista = true
			pedir(x.forma)
			if not x.luz then
				pedir(texturaDe(x.kit))
			end
		end
		local p = x.p:Clone()
		p.Size = x.p.Size * escala
		p.CFrame = cf * CFrame.new(x.base * escala)
		if x.luz then
			p.Color = luz or p.Color
		else
			p.CastShadow = not sinSombra
			local piel = p:FindFirstChildWhichIsA("SurfaceAppearance")
			if piel and tinte then
				piel.Color = tinte
				p.Color = Color3.new(p.Color.R * tinte.R, p.Color.G * tinte.G, p.Color.B * tinte.B) -- el que se ve mientras baja la textura
			end
		end
		p.Parent = donde
		table.insert(puestas, p)
		if recientes then
			table.insert(recientes, p)
		end
		if (donde == carpeta or lugar == GRANDE) and UserInputService.TouchEnabled then
			if RALOS[nombre] then
				anotar(p, donde, RALOS[nombre], false)
			end
			if p.CastShadow then
				anotar(p, donde, if p.Size.Y > ALTISIMO then SOMBRA_ALTA else SOMBRA, true)
			end
		end
	end
	Despeje.pieza(nombre, puestas)
	return puestas
end

-- Deja de verse pero sigue ahí. Los que chocan (o van a chocar: `choca`) no se hacen transparentes: la cámara de Roblox los atravesaría.
-- Con lo delgado (`pasa`) es justo lo que se busca (ver Despeje).
local function ocultar(p: BasePart, choca: boolean?, pasa: boolean?)
	p.CastShadow = false
	if (p.CanCollide or choca) and not pasa then
		local nada = Instance.new("SpecialMesh")
		nada.MeshType = Enum.MeshType.Brick
		nada.Scale = Vector3.zero
		nada.Parent = p
	else
		p.Transparency = 1
	end
end
Paisaje.ocultar = ocultar

-- ===== De a poquito =====
-- Cada encargo dice en qué lugar del mapa va, y siempre se atiende el cuadro de terreno que te queda más cerca. Además sólo se viste hasta cierta
-- distancia, que va creciendo conforme termina de bajar lo que ya se puso: en un aparato que entra por primera vez, pedir de golpe las piezas
-- de todo el mapa hacía que las de tu alrededor llegaran al último. Donde todo está ya guardado, el mundo entero se viste de corrido.
local RATO = if UserInputService.TouchEnabled then 0.003 else 0.004 -- segundos por cuadro
-- Detrás de la portada nadie ve los tropezones: ahí se le dedica más. Un aparato lento da pocos cuadros por segundo y con un tiempo fijo casi
-- no avanzaba (el primer Android que entró seguía en la portada a los 34 segundos): se le da una parte de lo que ya dura cada cuadro.
local CON_PRISA, PARTE, LO_MAS = RATO * 5, 0.6, 0.06
local prisa = false
function Paisaje.prisa(si: boolean)
	prisa = si
end
type Fila = { [number]: () -> (), va: number }
type Lote = { x: number, z: number, fila: Fila }
local LLEGADA = Vector3.new(0, 0, 40) -- donde aparece todo el mundo
local PRIMERO, ANILLO = 150, 64 -- studs: hasta dónde se viste antes que nada, y cuánto crece cada vez
local POCOS = 8 -- crece cuando quedan tan pocas cosas bajando…
local ESPERA_CERCA, ESPERA = 10, 4 -- …o a los tantos segundos, aunque falten: lo de alrededor tiene más
local lotes: { [string]: Lote } = {}
local pendientes, hechos = 0, 0 -- encargos del mapa
local alcance = PRIMERO
local parado: number? = nil -- desde cuándo no hay nada que vestir ahí adentro
local desde = LLEGADA -- el último lugar en que te vio
local urgentes: Fila = { va = 1 } -- lo del lugar apartado al que vas
local aqui = "" -- el clima en que estás
local function gastar(fila: Fila, hasta: number): number
	local n = 0
	while fila.va <= #fila and os.clock() < hasta do
		local hacer = fila[fila.va]
		fila.va += 1
		n += 1
		Firme.hacer(hacer)
	end
	if fila.va > #fila and fila.va > 1 then
		table.clear(fila)
		fila.va = 1
	end
	return n
end
local function lejania(l: Lote): number -- de ti a la orilla de ese cuadro
	return math.sqrt(math.max(0, math.abs(desde.X - l.x) - CUADRO / 2) ^ 2 + math.max(0, math.abs(desde.Z - l.z) - CUADRO / 2) ^ 2)
end
local listos: () -> boolean -- ¿ya están las piezas con que se viste el refugio?
local function avanzar(dt: number)
	local inicio = os.clock()
	gastar(urgentes, inicio + (if apartes[aqui] then RATO * 3 else RATO)) -- si ya estás ahí, que no lo veas a medio vestir
	desde = dondeEstas() or desde
	local hasta = inicio + (if prisa then math.clamp(dt * PARTE, CON_PRISA, LO_MAS) else RATO)
	while pendientes > 0 and os.clock() < hasta do
		local cual, cerca = "", math.huge
		for clave, l in lotes do
			local d = lejania(l)
			if d < cerca then
				cual, cerca = clave, d
			end
		end
		if cerca > alcance then -- lo de aquí ya está: ¿se puede ir más lejos?
			local quieto = parado or os.clock()
			parado = quieto
			if not listos() or faltan > POCOS and os.clock() - quieto < (if alcance > PRIMERO then ESPERA else ESPERA_CERCA) then
				return
			end
			alcance, parado = math.max(alcance + ANILLO, cerca), nil
		end
		local l = lotes[cual]
		local n = gastar(l.fila, hasta)
		pendientes -= n
		hechos += n
		if #l.fila == 0 then
			lotes[cual] = nil
		end
	end
end
-- `x`, `z`: en qué parte del mapa va.
local function luego(f: () -> (), x: number, z: number)
	local k, i = x // CUADRO, z // CUADRO
	local clave = `{k},{i}`
	local l = lotes[clave]
	if not l then
		l = { x = (k + 0.5) * CUADRO, z = (i + 0.5) * CUADRO, fila = { va = 1 } :: Fila }
		lotes[clave] = l
	end
	table.insert(l.fila, f)
	pendientes += 1
end

-- Un bloque del servidor no se esconde hasta que bajó lo que lo cubre: con internet lento quedaría un hueco en su lugar.
type PorTapar = { partes: { BasePart }, tapar: () -> () }
local porTapar: { PorTapar } = {}
local function bajaron(partes: { BasePart }): boolean
	for _, p in partes do
		if p:IsA("MeshPart") and bajando[p.MeshId] then
			return false
		end
	end
	return true
end
local function cubrir(partes: { BasePart }, tapar: () -> ())
	if faltan == 0 or bajaron(partes) then
		tapar()
	else
		table.insert(porTapar, { partes = partes, tapar = tapar })
	end
end
local function revisar()
	for id, cuando in bajando do
		if acabo(id, cuando) then
			bajando[id] = nil
			faltan -= 1
		end
	end
	local siguen: { PorTapar } = {}
	for _, x in porTapar do
		if faltan == 0 or bajaron(x.partes) then
			Firme.hacer(x.tapar)
		else
			table.insert(siguen, x)
		end
	end
	porTapar = siguen
end

-- ===== Trajes que se arman con varias piezas =====
local function vuelta(suerte: Random): CFrame
	return CFrame.Angles(0, suerte:NextInteger(0, 3) * math.pi / 2, 0)
end

-- La misma roca en cada tierra, con sus símbolos: arenisca en la del Faraón, basalto en la fortaleza, quemada en la zona roja y clara
-- en la torre de Alba, que queda aparte. Los demás lugares apartados están hechos a su medida: no llevan baño, salvo dos donde el jefe
-- tiene los mismos tonos que sus muros y se perdía en ellos: la Fosa del Abismo, más azul y oscura, y la Fundición, más fría.
local HONDO_DEL_MAR, HOLLIN = Color3.fromRGB(182, 197, 222), Color3.fromRGB(172, 176, 204)
local TIERRAS = {
	arenisca = { tinte = Color3.fromRGB(255, 214, 158), luz = Color3.fromRGB(255, 206, 92) },
	basalto = { tinte = Color3.fromRGB(148, 122, 150), luz = Color3.fromRGB(255, 86, 40) },
	quemada = { tinte = Color3.fromRGB(196, 140, 136), luz = Color3.fromRGB(255, 104, 48) },
	alba = { tinte = Color3.fromRGB(255, 226, 212), luz = Color3.fromRGB(255, 143, 163) },
}
local function tierraDe(p: Vector3): (Color3?, Color3?)
	if p.X < -1000 and p.Z > 0 then
		return nil, HONDO_DEL_MAR
	elseif p.X > 1000 and p.Z < 0 and p.Z > -1000 then
		return nil, HOLLIN
	end
	local t = if p.X > 1000 then nil elseif p.X < -1000 then (if p.Z < 0 and p.Z > -1000 then TIERRAS.alba else nil) elseif p.X < -220 then TIERRAS.arenisca elseif p.X > 220 then TIERRAS.basalto elseif p.Z > 80 then TIERRAS.quemada else nil
	if t then
		return t.luz, t.tinte
	end
	return nil, nil
end

-- Columna: basa, tramos y capitel (o la punta quebrada). Los tramos se estiran lo justo para dar la altura.
local function torre(cf: CFrame, ancho: number, alto: number, entera: boolean, luz: Color3?, suerte: Random)
	local grueso = V(ancho, 1, ancho)
	local _, tinte = tierraDe(cf.Position)
	local punta = if entera then "Capitel" else "FusteRoto"
	local basa, remate, tramo = mide.Basa.Y, mide[punta].Y, mide.Fuste.Y
	if not entera and alto < basa + remate then -- un muñón
		poner(punta, cf * vuelta(suerte), V(ancho, alto / remate, ancho), luz, tinte)
		return
	end
	local medio = alto - basa - remate
	if medio < tramo * 0.6 then
		medio += basa
		basa = 0
	else
		poner("Basa", cf, grueso, luz, tinte)
	end
	local n = math.max(1, math.round(medio / tramo))
	for i = 1, n do
		local cual = if suerte:NextNumber() < 0.5 then "Fuste" else "FusteLiso"
		poner(cual, cf * CFrame.new(0, basa + (i - 1) * medio / n, 0) * vuelta(suerte), V(ancho, medio / n / tramo, ancho), luz, tinte)
	end
	poner(punta, cf * CFrame.new(0, alto - remate, 0) * vuelta(suerte), grueso, luz, tinte)
end

-- `suyas`: ahí deja las piezas que se tengan que mover o cambiar de color con su jefe (ver `animar`).
type Hacer = (cf: CFrame, mas: Vector3, luz: Color3?, suerte: Random, suyas: { BasePart }) -> ()
-- `con`: una pieza que tiene que haber llegado; `y`: otra, si lleva las de dos modelos (cada uno llega cuando puede). Lo que no está aquí se
-- cubre con la pieza de su mismo nombre.
local TRAJES: { [string]: { con: string, y: string?, hacer: Hacer } } = {
	-- mas: alto del fuste, si está entera, y hacia dónde cayó el pedazo
	Columna = { con = "Fuste", hacer = function(cf, mas, luz, suerte)
		local entera = mas.Y == 1
		torre(cf, 0.85, mas.X + (if entera then 4 else 2), entera, luz, suerte)
		if not entera then
			poner("Caida", cf * CFrame.new(7, 0, 3) * CFrame.Angles(0, mas.Z - math.pi / 2, 0), UNO * 0.72, luz, select(2, tierraDe(cf.Position)))
		end
	end },
	-- mas: grosor, alto, y si está entero
	Pilar = { con = "Fuste", hacer = function(cf, mas, luz, suerte)
		torre(cf, mas.X, mas.Y, mas.Z > 0, luz, suerte)
	end },
	-- mas: alto del tronco, si está vivo
	Arbol = { con = "ArbolA", hacer = function(cf, mas, _, suerte)
		local cual = if mas.Y == 0 then "ArbolSeco" elseif mas.X < 16.5 then "ArbolC" elseif suerte:NextNumber() < 0.35 then "ArbolB" else "ArbolA"
		local alto = mas.X + (if mas.Y == 0 then 2 elseif cual == "ArbolB" then 9 else 5)
		poner(cual, cf * CFrame.Angles(0, suerte:NextNumber(0, 6.28), 0), UNO * (alto / mide[cual].Y))
	end },
	-- mas: medidas de la roca
	Roca = { con = "PenascoA", hacer = function(cf, mas, _, _)
		local cual = if mas.X > 8.5 then "PenascoA" else "PenascoB"
		poner(cual, cf, V(mas.X * 1.12 / mide[cual].X, mas.Y * 1.15 / mide[cual].Y, mas.Z * 1.05 / mide[cual].Z), tierraDe(cf.Position))
	end },
	-- mas: alto y número de orden. Mira hacia donde está la gente.
	Risco = { con = "RiscoA", hacer = function(cf, mas, _, _)
		local n = mas.Y
		local cual = if n % 9 == 4 then "RiscoCara" else ({ "RiscoA", "RiscoB", "RiscoC" })[n % 3 + 1]
		local escala = V(1, math.clamp(mas.X / mide[cual].Y, 0.86, 1.22), 1)
		local atras = 5.4 + n % 4 * 0.45 -- los vecinos se enciman un poco: a distinta profundidad para que no parpadeen
		if math.abs(cf.Position.X) == 214 and math.abs(cf.Position.Z + 260) < 86 then -- atrás de éstos están la tumba y la fortaleza: más delgados, que no se asomen adentro
			escala, atras = V(1, escala.Y, 0.64), 0.6 + n % 4 * 0.4
			if cf.Position.X > 0 then -- su espalda, que es lisa, sobresale de la muralla de la fortaleza
				poner(if n % 2 == 0 then "RiscoA" else "RiscoC", cf * CFrame.new(0, 0, 11.2) * CFrame.Angles(0, math.pi, 0), V(1.05, escala.Y * 1.05, 0.07), TIERRAS.basalto.luz, TIERRAS.basalto.tinte)
			end
		end
		poner(cual, cf * CFrame.new(0, 0, atras), escala, tierraDe(cf.Position))
	end },
	-- El templo del Guardián, que se lo está tragando la selva.
	-- mas: medidas del bloque de roca. Mira hacia -Z.
	Muralla = { con = "RiscoA", hacer = function(cf, mas, _, suerte)
		local luz, tinte = tierraDe(cf.Position)
		local cual = ({ "RiscoA", "RiscoC" })[suerte:NextInteger(1, 2)]
		local fondo = mas.Z * 1.1 / mide[cual].Z
		poner(cual, cf * CFrame.new(0, 0, -frente[cual] * fondo - mas.Z / 2 - 0.5), V(mas.X * 1.1 / mide[cual].X, mas.Y * 1.03 / mide[cual].Y, fondo), luz or Color3.fromRGB(92, 214, 255), tinte or Color3.fromRGB(196, 216, 240))
	end },
	-- mas: cuánto mide del pie al centro de sus hojas. El tronco sube por donde apunta `cf`.
	Copa = { con = "ArbolA", hacer = function(cf, mas, _, suerte)
		poner("ArbolA", cf * vuelta(suerte), UNO * (mas.X / (mide.ArbolA.Y * 0.76)))
	end },
	-- mas: cuánto cuelga, y si va pegada a un filo
	Liana = { con = "LianaA", hacer = function(cf, mas, _, suerte)
		local filo = mas.Y == 1
		local cual = if filo and mas.X < 13 and suerte:NextNumber() < 0.55 then "LianaC" elseif mas.X > 15 then "LianaB" else "LianaA"
		local k = mas.X / piezas[cual][1].p.Size.Y
		poner(cual, if filo then cf else cf * CFrame.Angles(0, suerte:NextNumber(0, 6.28), 0), V(math.clamp(k, 0.7, 1.3), k, 1), nil, nil, true)
	end },
	-- mas: largo de sus hojas, y si es de flor
	Mata = { con = "Helecho", hacer = function(cf, mas, _, suerte)
		local giro = cf * CFrame.Angles(0, suerte:NextNumber(0, 6.28), 0)
		if mas.Y == 1 then
			poner("FlorC", giro, UNO * (mas.X * 0.75), nil, nil, true)
		elseif mas.X > 12 then
			poner("Palmera", giro, UNO * (mas.X * 1.1 / mide.Palmera.Y))
		else
			poner(if suerte:NextNumber() < 0.5 then "MataB" else "Helecho", giro, UNO * (mas.X * 1.5 / 7.4))
		end
	end },
	-- El piso del Atrio: losas de 16, el gran sello del sol en el centro y la cinta de mármol que lo parte en dos. mas: del centro a la orilla
	PisoAtrio = { con = "LosaNoche", hacer = function(cf, mas, _, _, suyas)
		local function losa(cual: string, x: number, y: number, z: number, giro: number, escala: Vector3?)
			for _, p in poner(cual, cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(giro), 0), escala or UNO, nil, nil, true) do
				table.insert(suyas, p)
			end
		end
		local n = math.round(mas.X / 16)
		for i = -n, n - 1 do
			for j = -n, n - 1 do
				if math.abs(i + 0.5) > 1 or math.abs(j + 0.5) > 1 then -- abajo del sello no se ve nada
					local k = (i * 7 + j * 13) % 11
					losa(if k == 4 or k == 9 then "LosaEstrella" elseif k == 0 then "LosaNocheRota" else "LosaNoche", i * 16 + 8, 0, j * 16 + 8, 90 * ((i + 2 * j) % 4))
				end
			end
		end
		losa("SelloSol", 0, 0.03, 0, 0)
		for _, l in { -1, 1 } do
			for _, z in { 32, 48, 64 } do
				losa("Junta", 0, 0.06, l * z, 0)
			end
			losa("LosaNoche", l * 8, 0, mas.X + 8, 0) -- el descanso de afuera
		end
		losa("Junta", 0, 0.06, mas.X - 4, 0, V(1, 1, 0.5))
	end },
	-- Un mar de nubes de oro alrededor de la plaza, en cuatro vueltas que suben hacia el horizonte.
	NubesAtrio = { con = "NubeOro", hacer = function(cf, _, _, _, suyas)
		for _, d in { V(118, -30, 1), V(150, -24, 1.3), V(190, -16, 1.7), V(235, -6, 2.2) } do
			local paso, k = math.floor(2100 / d.X * d.Z), 0
			for a = 0, 359, paso do
				local r = math.rad(a)
				for _, p in poner("NubeOro", cf * CFrame.new(math.sin(r) * d.X, d.Y - k % 3 * 3, math.cos(r) * d.X) * CFrame.Angles(0, math.rad(k * 77 % 360), 0), UNO * d.Z, nil, nil, true) do
					table.insert(suyas, p)
				end
				k += 1
			end
		end
	end },
	-- mas: qué número de sello es
	PedestalSello = { con = "Pedestal", y = "EmblemaPiedra", hacer = function(cf, mas, _, _, _)
		Sellos.pedestal(poner, cf, mas.X)
	end },
	EmblemaEstela = { con = "EmblemaPiedra", hacer = function(cf, mas, _, _, _)
		Sellos.estela(poner, cf, mas.X)
	end },
	DiscoSellos = { con = "DiscoSellos", hacer = function(cf, _, _, _, _)
		Sellos.puerta(poner, cf)
	end },
	ColosoHielo = { con = "ColosoHielo", hacer = function(cf, _, _, _, _)
		Valle.coloso(poner, cf)
	end },
}
for que, t in Salas.trajes(poner) do
	TRAJES[que] = { con = t.con, hacer = t.hacer }
end

-- ===== Lo que se cubre =====
type Guia = {
	que: string, cf: CFrame, mas: Vector3, luz: Color3?, bloques: { BasePart },
	gira: Vector3?, con: string?, hierve: boolean, suya: string?, -- lo que hace además de estar ahí (ver Obra)
}
local guias: { Guia } = {}
local function leerMapa(mapa: Instance)
	for _, a in apartes do
		table.clear(a.entradas)
		table.clear(a.aguas)
	end
	local grupos: { [number]: { BasePart } } = {}
	local lideres: { { grupo: number, p: BasePart } } = {}
	for _, p in mapa:GetChildren() do
		local g, lleva = p:GetAttribute("Cubre"), p:GetAttribute("LlevaA")
		if p:IsA("BasePart") and type(lleva) == "string" and apartes[lleva] then
			table.insert(apartes[lleva].entradas, p.Position)
		end
		if p:IsA("BasePart") and p:GetAttribute("Agua") then
			local lugar = lugarDe(p.Position)
			if lugar then
				table.insert(apartes[lugar].aguas, if p:GetAttribute("Cae") or p:GetAttribute("Sello") then #apartes[lugar].aguas + 1 else 1, p) -- primero el piso
			end
		end
		if p:IsA("BasePart") and type(g) == "number" then
			local lista = grupos[g] or {}
			table.insert(lista, p)
			grupos[g] = lista
			if p:GetAttribute("Traje") then
				table.insert(lideres, { grupo = g, p = p })
			end
		end
	end
	for _, l in lideres do
		local que, cf, mas, luz = l.p:GetAttribute("Traje"), l.p:GetAttribute("TrajeEn"), l.p:GetAttribute("TrajeMas"), l.p:GetAttribute("TrajeLuz")
		if type(que) == "string" and typeof(cf) == "CFrame" and typeof(mas) == "Vector3" then
			local gira, con, suya = l.p:GetAttribute("Gira"), l.p:GetAttribute("GiraCon"), l.p:GetAttribute("Suya")
			table.insert(guias, {
				que = que, cf = cf, mas = mas, luz = if typeof(luz) == "Color3" then luz else nil, bloques = grupos[l.grupo],
				gira = if typeof(gira) == "Vector3" then gira else nil, con = if type(con) == "string" then con else nil,
				hierve = l.p:GetAttribute("Hierve") == true, suya = if type(suya) == "string" then suya else nil,
			})
		end
	end
	table.sort(guias, function(a: Guia, b: Guia) -- lo de cerca del refugio, primero
		return a.cf.Position.Magnitude < b.cf.Position.Magnitude
	end)
end

-- ===== Lo que se mueve ===== : engranes que dan vueltas, metal que hierve y la chatarra que un jefe se lleva.
type Engrane = { partes: { BasePart }, bases: { CFrame }, cf: CFrame, vel: Vector3, con: string, prisa: number, giro: number }
type Hervor = { a: BasePart, b: BasePart, ca: Color3, cb: Color3, fa: Color3, fb: Color3, con: string? } -- sus dos colores, y los que toma si `con` se enoja
export type Monton = { cf: CFrame, partes: { BasePart }, donde: Instance }
-- Por lugar apartado ("" = el mapa): lo de un lugar que no se ve no se mueve.
local engranes: { [string]: { Engrane } } = {}
local hervores: { [string]: { Hervor } } = {}
local brillos: { [string]: { { p: BasePart, calma: Color3, furia: Color3 } } } = {} -- lo que brilla en las piezas marcadas con Obra.furia
local BANOS = { NubesAtrio = Color3.fromRGB(150, 128, 236) } -- piezas que se pintan enteras cuando su jefe se enoja, y de qué color
local banadas: { [string]: { { piel: SurfaceAppearance, color: Color3 } } } = {}
local montones: { [string]: { Monton } } = {}
type Agua = { p: BasePart, jefe: string, color: Color3, furia: Color3, y: number, olas: { { v: Beam, vel: number, desde: number } }, cortinas: { Beam }, sellos: { BasePart }, sube: number }
local aguas: { [string]: Agua } = {}
local llevados: { [string]: boolean } = {}
local prisas: { [string]: boolean } = {} -- jefes enojados: con ellos los engranes corren
local function lustre(c: Color3): number -- qué tan claro se ve
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end

-- Campanas: se mecen cuando alguien les pega. Mientras no se les pueda volver a pegar (atributo Dormida de su bloque), su luz se apaga.
type Mecida = { partes: { BasePart }, bases: { CFrame }, cf: CFrame, eje: Vector3, fuerza: number, reloj: number }
local campanas: { Mecida } = {}
local function colgar(g: Guia, bloque: BasePart, puestas: { BasePart }, luces: { BasePart })
	local bases = {}
	for i, p in puestas do
		bases[i] = g.cf:ToObjectSpace(p.CFrame)
	end
	table.insert(campanas, { partes = puestas, bases = bases, cf = g.cf, eje = Vector3.xAxis, fuerza = 0, reloj = 0 })
	local function luz()
		for _, p in luces do
			p.Transparency = if bloque:GetAttribute("Dormida") then 0.75 else 0
		end
	end
	bloque:GetAttributeChangedSignal("Dormida"):Connect(luz)
	luz()
end
-- La campana que esté en `pos` se mece hacia donde la empujaron.
function Paisaje.tocar(pos: Vector3, hacia: Vector3?)
	for _, c in campanas do
		if (c.cf.Position - pos).Magnitude < 14 then
			local d = c.cf:VectorToObjectSpace(hacia or Vector3.zAxis) * V(1, 0, 1)
			c.eje = if d.Magnitude > 0.01 then V(-d.Z, 0, d.X).Unit else Vector3.xAxis
			c.fuerza, c.reloj = 1, 0
		end
	end
end

local function animar(g: Guia, puestas: { BasePart })
	local vel, con, suya = g.gira, g.con, g.suya
	local lugar = lugarDe(g.cf.Position) or ""
	if vel and con then
		local bases = {}
		for i, p in puestas do
			bases[i] = g.cf:ToObjectSpace(p.CFrame)
		end
		local lista = engranes[lugar] or {}
		table.insert(lista, { partes = puestas, bases = bases, cf = g.cf, vel = vel, con = con, prisa = 0, giro = 0 })
		engranes[lugar] = lista
	end
	local luces: { BasePart }, oscura: number = {}, 1
	for _, p in puestas do
		if p.Material == Enum.Material.Neon then
			table.insert(luces, p)
			oscura = math.min(oscura, lustre(p.Color))
		end
	end
	local hierve: Hervor? = nil
	if g.hierve and #luces > 1 then
		local a, b = luces[1], luces[2]
		local h: Hervor = { a = a, b = b, ca = a.Color, cb = b.Color, fa = a.Color, fb = b.Color, con = nil }
		local lista = hervores[lugar] or {}
		table.insert(lista, h)
		hervores[lugar], hierve = lista, h
	end
	for _, b in g.bloques do
		if b:GetAttribute("Campana") ~= nil then
			colgar(g, b, puestas, luces)
		end
		for nombre, color in b:GetAttributes() do
			local jefe = string.match(nombre, "^Furia_(.+)$")
			local bano = BANOS[g.que]
			if jefe and bano then
				local lista = banadas[jefe] or {}
				for _, p in puestas do
					local piel = p:FindFirstChildWhichIsA("SurfaceAppearance")
					if piel then
						table.insert(lista, { piel = piel, color = bano })
						if prisas[jefe] then
							piel.Color = bano
						end
					end
				end
				banadas[jefe] = lista
			end
			if jefe and typeof(color) == "Color3" then
				local lista = brillos[jefe] or {}
				for _, p in luces do -- la más clara de sus luces lo sigue siendo
					local suya2 = if lustre(p.Color) > oscura + 0.15 then color:Lerp(Color3.new(1, 1, 1), 0.6) else color
					if hierve and (p == hierve.a or p == hierve.b) then
						hierve.con = jefe
						if p == hierve.a then
							hierve.fa = suya2
						else
							hierve.fb = suya2
						end
						continue
					end
					table.insert(lista, { p = p, calma = p.Color, furia = suya2 })
					if prisas[jefe] then
						p.Color = suya2
					end
				end
				brillos[jefe] = lista
			end
		end
	end
	if suya then
		local lista = montones[suya] or {}
		table.insert(lista, { cf = g.cf, partes = puestas, donde = if lugar == "" then carpeta else apartes[lugar].f })
		montones[suya] = lista
		if llevados[suya] then
			for _, p in puestas do
				p.Parent = nil
			end
		end
	end
end

-- Olas a ras de piso: franjas de luz acostadas que corren en dos sentidos y se cruzan. Son sólo los brillos (el piso se ve entre ellas
-- y los avisos de los golpes siempre quedan encima), y cubren el redondo que cabe en la pieza. Suben un poco cuando su jefe se enoja.
local OLA, SUBE = 20, 0.2 -- lado del dibujo en studs; cuánto sube
local function inundar(p: BasePart, f: Instance)
	local lugar, jefe, color, id = lugarDe(p.Position), p:GetAttribute("Agua"), p:GetAttribute("AguaColor"), Imagenes.de("Olas")
	if not lugar or type(jefe) ~= "string" or typeof(color) ~= "Color3" or not id then
		return
	end
	local ancla = Instance.new("Part")
	ancla.Name = "Olas"
	ancla.Anchored, ancla.CanCollide, ancla.CanQuery, ancla.CanTouch, ancla.CastShadow = true, false, false, false, false
	ancla.Transparency, ancla.Size, ancla.CFrame = 1, V(1, 0.1, 1), CFrame.new(p.Position)
	local radio = p.Size.X / 2
	local furia = p:GetAttribute("Furia_" .. jefe)
	local a: Agua = { p = ancla, jefe = jefe, color = color, furia = if typeof(furia) == "Color3" then furia else color, y = p.Position.Y, olas = {}, cortinas = {}, sellos = {}, sube = 0 }
	for capa = 1, 2 do
		local giro = CFrame.Angles(0, if capa == 1 then 0 else math.pi / 2, 0)
		for k = -math.ceil(radio / OLA), math.ceil(radio / OLA) - 1 do
			local cerca = math.min(math.abs(k), math.abs(k + 1)) * OLA -- la orilla de esta franja que queda más al centro
			local medio = math.sqrt(math.max(0, radio * radio - cerca * cerca))
			if medio > 4 then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				for i, x in { a0, a1 } do -- acostada: su ancho va a lo largo del «arriba» de sus anclas
					x.CFrame = giro * CFrame.new((k + 0.5) * OLA, capa * 0.02, if i == 1 then medio else -medio) * CFrame.Angles(0, 0, -math.pi / 2)
					x.Parent = ancla
				end
				local v = Instance.new("Beam")
				v.Attachment0, v.Attachment1 = a0, a1
				v.Width0, v.Width1 = OLA, OLA
				v.Texture = id
				v.TextureMode, v.TextureLength, v.TextureSpeed = Enum.TextureMode.Wrap, OLA, 0
				v.FaceCamera, v.Segments = false, 1
				v.Color = ColorSequence.new(color)
				v.Transparency = NumberSequence.new(if capa == 1 then 0.7 else 0.84) -- más encendidas se comen la pelea
				v.LightEmission, v.LightInfluence, v.Brightness = 0.8, 0.2, 1
				v.Parent = ancla
				table.insert(a.olas, { v = v, vel = if capa == 1 then 0.05 else -0.035, desde = medio / OLA })
			end
		end
	end
	ancla.Parent = f
	aguas[lugar] = a
end
-- Agua que cae: dos cortinas al frente de la pieza, una más angosta y más rápida que la otra.
local CORTINA = 16 -- cuántos studs de alto cubre el dibujo
local function despenar(p: BasePart, f: Instance)
	local lugar, color, id = lugarDe(p.Position), p:GetAttribute("AguaColor"), Imagenes.de("Caida")
	local a = if lugar then aguas[lugar] else nil
	if not a or typeof(color) ~= "Color3" or not id then
		return
	end
	local ancla = Instance.new("Part")
	ancla.Name = "Cortina"
	ancla.Anchored, ancla.CanCollide, ancla.CanQuery, ancla.CanTouch, ancla.CastShadow = true, false, false, false, false
	ancla.Transparency, ancla.Size, ancla.CFrame = 1, V(1, 1, 1), p.CFrame
	for capa = 1, 2 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		for i, x in { a0, a1 } do -- de arriba abajo, con su ancho a lo largo de X
			x.CFrame = CFrame.new(0, if i == 1 then p.Size.Y / 2 else -p.Size.Y / 2, -p.Size.Z / 2 - capa * 0.3) * CFrame.Angles(0, 0, -math.pi / 2)
			x.Parent = ancla
		end
		local v = Instance.new("Beam")
		v.Attachment0, v.Attachment1 = a0, a1
		v.Width0, v.Width1 = p.Size.X * (if capa == 1 then 0.85 else 0.6), p.Size.X * (if capa == 1 then 1.05 else 0.8)
		v.Texture = id
		v.TextureMode, v.TextureLength, v.TextureSpeed = Enum.TextureMode.Wrap, CORTINA, if capa == 1 then 1.1 else 1.7
		v.FaceCamera, v.Segments = false, 1
		v.Color = ColorSequence.new(color)
		v.Transparency = NumberSequence.new(if capa == 1 then 0.15 else 0.4)
		v.LightEmission, v.LightInfluence, v.Brightness = 0.6, 0.3, 1.1
		v.Parent = ancla
		table.insert(a.cortinas, v)
	end
	ancla.Parent = f
end
-- Un sello de luz tendido en el piso, del ancho de la pieza, que gira despacio.
local function sellar(p: BasePart, f: Instance)
	local lugar, color, id = lugarDe(p.Position), p:GetAttribute("AguaColor"), Imagenes.de(tostring(p:GetAttribute("Sello")))
	local a = if lugar then aguas[lugar] else nil
	if not a or typeof(color) ~= "Color3" or not id then
		return
	end
	local ancla, r = Instance.new("Part"), p.Size.X / 2
	ancla.Name = "Sello"
	ancla.Anchored, ancla.CanCollide, ancla.CanQuery, ancla.CanTouch, ancla.CastShadow = true, false, false, false, false
	ancla.Transparency, ancla.Size, ancla.CFrame = 1, V(1, 0.1, 1), CFrame.new(p.Position)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	for i, x in { a0, a1 } do
		x.CFrame = CFrame.new(0, 0, if i == 1 then -r else r) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		x.Parent = ancla
	end
	local v = Instance.new("Beam")
	v.Attachment0, v.Attachment1 = a0, a1
	v.Width0, v.Width1 = r * 2, r * 2
	v.Texture = id
	v.TextureMode, v.TextureLength, v.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	v.FaceCamera, v.Segments = false, 1
	v.Color = ColorSequence.new(color)
	v.Transparency = NumberSequence.new(0)
	v.LightEmission, v.LightInfluence, v.Brightness = 0.8, 0, 1.5
	v.Parent = ancla
	table.insert(a.cortinas, v)
	table.insert(a.sellos, ancla)
	ancla.Parent = f
end
local corrida = 0
local volteado, cuando = false, 0
local function mover(dt: number)
	local agua = aguas[aqui]
	if agua then
		local enojado = prisas[agua.jefe] or false
		corrida += dt * (if enojado then 2.2 else 1)
		local meta = if enojado then 1 else 0
		if agua.sube ~= meta then
			agua.sube = if meta > agua.sube then math.min(meta, agua.sube + dt / 2) else math.max(meta, agua.sube - dt / 2)
			agua.p.CFrame = CFrame.new(agua.p.Position.X, agua.y + SUBE * agua.sube, agua.p.Position.Z)
			local color = ColorSequence.new(agua.color:Lerp(agua.furia, agua.sube))
			for _, o in agua.olas do
				o.v.Color = color
			end
			for _, v in agua.cortinas do
				v.Color = color
			end
		end
		for _, o in agua.olas do -- todas las franjas de una capa van parejas, midan lo que midan
			o.v:SetTextureOffset((corrida * o.vel - o.desde) % 1)
		end
		for _, q in agua.sellos do
			q.CFrame = CFrame.new(q.Position) * CFrame.Angles(0, corrida * -0.5, 0)
		end
	end
	for _, e in engranes[aqui] or {} do
		e.prisa += ((if prisas[e.con] then 1 else 0) - e.prisa) * math.min(1, dt * 1.6)
		e.giro += (e.vel.X + (e.vel.Y - e.vel.X) * e.prisa) * dt
		local cf = e.cf * CFrame.Angles(0, 0, math.rad(e.giro))
		for i, p in e.partes do
			p.CFrame = cf * e.bases[i]
		end
	end
	for _, c in campanas do
		if c.fuerza > 0 then
			c.reloj += dt
			c.fuerza = math.max(0, 1 - c.reloj / 4.5)
			local cf = c.cf * CFrame.fromAxisAngle(c.eje, math.sin(c.reloj * 4.2) * 0.44 * c.fuerza * c.fuerza)
			for i, p in c.partes do
				p.CFrame = cf * c.bases[i]
			end
		end
	end
	cuando += dt
	if cuando > 0.22 then -- dos cuadros y ya: así se mueve el metal en los juegos de pixel art
		cuando, volteado = 0, not volteado
		for _, h in hervores[aqui] or {} do
			local enojado = h.con and prisas[h.con]
			local a, b = if enojado then h.fa else h.ca, if enojado then h.fb else h.cb
			h.a.Color, h.b.Color = if volteado then b else a, if volteado then a else b
		end
	end
end
-- ¿Está enojado ese jefe? Sus engranes corren y lo que brilla en su sala cambia de color (los bloques los cambia Lugares).
function Paisaje.furia(jefe: string, enojado: boolean)
	if (prisas[jefe] or false) ~= enojado then
		prisas[jefe] = enojado
		for _, b in brillos[jefe] or {} do
			local color = if enojado then b.furia else b.calma
			if b.p:IsDescendantOf(workspace) then
				TweenService:Create(b.p, TweenInfo.new(1.2, Enum.EasingStyle.Sine), { Color = color }):Play()
			else
				b.p.Color = color
			end
		end
		for _, b in banadas[jefe] or {} do
			b.piel.Color = if enojado then b.color else Color3.new(1, 1, 1)
		end
	end
end
Paisaje.coloso = Valle.saluda -- el que duerme en el valle nevado
-- Quita o regresa los montones que ese jefe se lleva en su segunda fase. Devuelve dónde están, para que su animación los haga volar.
function Paisaje.montones(jefe: string, estan: boolean): { Monton }
	local lista = montones[jefe] or {}
	if llevados[jefe] ~= not estan then
		llevados[jefe] = not estan
		for _, m in lista do
			for _, p in m.partes do
				p.Parent = if estan then m.donde else nil
			end
		end
	end
	return lista
end

-- Cubre todo lo que ya se pueda con las piezas que han llegado.
local nevado = false -- si ya se puso lo suelto del valle
local function vestir()
	local quedan: { Guia } = {}
	for _, g in guias do
		local traje, lugar = TRAJES[g.que], lugarDe(g.cf.Position)
		local falta = not piezas[if traje then traje.con else g.que] or traje and traje.y and not piezas[traje.y]
		if falta or lugar and not apartes[lugar].pedido then
			table.insert(quedan, g)
			continue
		end
		local function hacer()
			local p = g.cf.Position
			local suerte = Random.new(math.floor(p.X * 7 + p.Z * 131) % 1000003) -- siempre igual para todos
			local luz, tinte = tierraDe(p)
			if sinBano[g.que] then
				luz, tinte = nil, nil
			end
			local puestas: { BasePart } = {}
			if traje then
				local suyas = {}
				recientes = puestas
				traje.hacer(g.cf, g.mas, g.luz or luz, suerte, suyas)
				recientes = nil
				if #suyas > 0 then
					animar(g, suyas)
				end
			else
				puestas = poner(g.que, g.cf, g.mas, g.luz or luz, tinte)
				animar(g, puestas)
				Despeje.hojas(g.que, puestas)
			end
			local pasan = Despeje.solido(g.que, g.bloques, puestas)
			cubrir(puestas, function()
				for _, b in g.bloques do
					ocultar(b, nil, pasan[b])
				end
			end)
		end
		if lugar then
			table.insert(urgentes, hacer)
		else
			luego(hacer, g.cf.X, g.cf.Z)
		end
	end
	guias = quedan
	if not nevado and apartes.Nieve.pedido and piezas.OrillaNieveA then
		nevado = true
		Valle.vestir(poner, function(f)
			table.insert(urgentes, f)
		end)
	end
end
-- Zonas del mapa con su propio cielo: en las pantallas táctiles no se baja hasta que vas llegando (ver Cine).
local CON_CIELO, AL_LLEGAR = { Config.Orilla, Config.Templo, Config.Tumba, Config.Campo }, 25
-- Cuelga lo que vas a ver y guarda lo que dejaste atrás.
local function acercarse(p: Vector3)
	for _, z in CON_CIELO do
		if math.max(z.x0 - p.X, p.X - z.x1, z.z0 - p.Z, p.Z - z.z1) < AL_LLEGAR then
			task.spawn(Cine.traer, z.clima)
		end
	end
	for nombre, a in apartes do
		local cerca = Config.dentro(a.zona, p)
		for _, e in a.entradas do -- (la plaza del último sólo para quien ya tenga sus ocho sellos: su puerta está junto al refugio)
			cerca = cerca or (e - p).Magnitude < CERCA and (nombre ~= "Atrio" or Sellos.abierta())
		end
		if cerca then
			a.visto = os.clock()
			a.f.Parent = carpeta
			if not a.pedido then
				a.pedido = true
				vestir()
				for _, p in a.aguas do
					(if p:GetAttribute("Cae") then despenar elseif p:GetAttribute("Sello") then sellar else inundar)(p, a.f)
				end
				task.spawn(Cine.traer, nombre)
				local otro = Config.Climas[nombre].furia
				if otro then
					task.spawn(Cine.traer, otro)
				end
			end
		elseif a.f.Parent and os.clock() - a.visto > SE_GUARDA then
			a.f.Parent = nil
		end
	end
end

-- ===== Pasto y flores =====
local rayo = RaycastParams.new()
rayo.FilterType = Enum.RaycastFilterType.Include
-- ¿Ahí hay tierra a la vista? `grietas`: también entre las losas del refugio.
local function brota(x: number, z: number, grietas: boolean?): boolean
	local crece = Selva.pasto(x, z)
	if crece ~= nil then -- en los terrenos el suelo está en sus lomas: aquí sólo falta ver que nada le caiga encima
		return crece and workspace:Raycast(V(x, 60, z), V(0, Relieve.piso(x, z) - 59.98, 0), rayo) == nil
	end
	local letra = Aldea.letra(x, z)
	if letra then -- en el refugio lo dice su plano
		return (letra == "p" or grietas == true and letra == ".") and workspace:Raycast(V(x, 60, z), V(0, -59.9, 0), rayo) == nil
	end
	local fuera = Aldea.letra(x, z, Afueras.Plano)
	if fuera and fuera ~= " " then
		return fuera == "p" and workspace:Raycast(V(x, 60, z), V(0, -59.9, 0), rayo) == nil
	end
	local r = workspace:Raycast(V(x, 60, z), V(0, -61, 0), rayo)
	return r ~= nil and r.Instance.Name == "Suelo" and r.Material == Enum.Material.Grass
end
local sueltas: { BasePart } = {} -- lo que se puede quitar sin que el lugar deje de ser el mismo (ver `aligerar`)
local function planta(cual: string, x: number, z: number, tam: number)
	for _, p in poner(cual, CFrame.new(x, Relieve.piso(x, z) - 0.05, z) * CFrame.Angles(0, azar:NextNumber(0, 6.28), 0), UNO * tam, nil, nil, true) do
		table.insert(sueltas, p)
	end
end
local PASTOS = { "PastoA", "PastoB", "PastoC" }
local function pasto(): string
	return PASTOS[azar:NextInteger(1, 3)]
end

-- En el refugio sólo a lo que lleva siglos ahí: los puestos y los postes los barren todos los días.
local CON_MATAS: { [string]: boolean } = { ArbolA = true, ArbolB = true, ArbolC = true, Palmera = true, MuroA = true, MuroB = true, MuroC = true, Columna = true, Arco = true, Pozo = true, Guardian = true }
local function sembrar(sitios: { Guia })
	local cuanto = if UserInputService.TouchEnabled then 0.5 else 1
	-- matas al pie de cada cosa: así parece que llevan siglos ahí
	for _, g in sitios do
		if not CON_MATAS[g.que] and Config.dentro(Config.Pueblo, g.cf.Position) then
			continue
		end
		local p, radio = g.cf.Position, if g.que == "Risco" then 0 elseif g.que == "Arco" then 17 elseif g.que == "BrazoCaido" then 12 elseif string.find(g.que, "Muro") then 5 else 4.6
		if p.Z > 100 or math.abs(p.X) > 215 or p.Z < -478 then
			continue -- la zona roja y las arenas no son de pasto
		end
		if g.que == "Risco" then
			for _ = 1, 5 do
				local q = g.cf * V(azar:NextNumber(-20, 20), 0, azar:NextNumber(-19, -13))
				luego(function()
					if brota(q.X, q.Z) then
						local s = azar:NextNumber()
						planta(if s < 0.3 then "MataB" elseif s < 0.6 then "MataA" elseif s < 0.7 then "Helecho" else pasto(), q.X, q.Z, azar:NextNumber(0.9, 1.35))
					end
				end, q.X, q.Z)
			end
		else
			for _ = 1, math.round(5 * cuanto) do
				local a, d = azar:NextNumber(0, 6.28), radio + azar:NextNumber(0, 2.6)
				local x, z = p.X + math.cos(a) * d, p.Z + math.sin(a) * d
				luego(function()
					if brota(x, z, true) then
						local helecho = azar:NextNumber() < 0.07
						planta(if helecho then "Helecho" else pasto(), x, z, azar:NextNumber(0.75, 1.15) * (if helecho then 0.6 else 1))
					end
				end, x, z)
			end
			if g.que == "Arbol" and azar:NextNumber() < 0.6 then
				local a = azar:NextNumber(0, 6.28)
				local x, z = p.X + math.cos(a) * 6, p.Z + math.sin(a) * 6
				luego(function()
					if brota(x, z) then
						planta(if azar:NextNumber() < 0.55 then "Hongo" elseif azar:NextNumber() < 0.5 then "Raiz" else "Tocon", x, z, azar:NextNumber(0.85, 1.1))
					end
				end, x, z)
			end
		end
	end
	-- orillas de los caminos: el trébol rompe la línea recta
	for lado = -1, 1, 2 do
		for z = -472, -88, 8 do
			local x, dz = lado * azar:NextNumber(9.5, 11.5), z + azar:NextNumber(-2.5, 2.5)
			luego(function()
				if azar:NextNumber() < 0.75 and brota(x, dz) then
					planta("Trebol", x, dz, azar:NextNumber(0.8, 1.2))
				end
			end, x, dz)
		end
		for x = -194, 194, 9 do
			local z, dx = -260 + lado * azar:NextNumber(9.5, 11.5), x + azar:NextNumber(-3, 3)
			luego(function()
				if azar:NextNumber() < 0.7 and brota(dx, z) then
					planta("Trebol", dx, z, azar:NextNumber(0.8, 1.2))
				end
			end, dx, z)
		end
	end
	-- manchones en el campo: unos de puro pasto, otros de flores de un solo color
	for cx = -190, 190, 21 do
		for cz = -468, -92, 21 do
			local x0, z0 = cx + azar:NextNumber(-8, 8), cz + azar:NextNumber(-8, 8)
			local denso = math.noise(x0 / 70, z0 / 70, 3.7) + 0.5 -- de 0 a 1
			local cuantas = math.round(denso * 16 * cuanto)
			local s = math.noise(x0 / 45, z0 / 45, 9.1)
			local flor = if s > 0.28 then "FlorA" elseif s < -0.3 then "FlorC" elseif math.abs(s) < 0.05 then "FlorB" else nil
			for i = 1, cuantas do
				local a, d = azar:NextNumber(0, 6.28), 11 * math.sqrt(azar:NextNumber())
				local x, z = x0 + math.cos(a) * d, z0 + math.sin(a) * d
				luego(function()
					if brota(x, z) then
						local cual = if flor and i % 2 == 0 then flor elseif i == 1 and denso > 0.72 then "MataA" else pasto()
						planta(cual, x, z, azar:NextNumber(0.7, 1.15))
					end
				end, x, z)
			end
		end
	end
end

-- Pedazos de lo que se cayó: escombros y losas hundidas junto a las ruinas, y faroles a la orilla de los caminos.
local function escombrar(sitios: { Guia })
	local suerte = Random.new(41)
	local cuanto = if UserInputService.TouchEnabled then 0.6 else 1
	local function junto(g: Guia, cual: string, lejos: number, hondo: number, tam: number)
		local a = suerte:NextNumber(0, 6.28)
		local x, z = g.cf.X + math.cos(a) * lejos, g.cf.Z + math.sin(a) * lejos
		local giro = suerte:NextNumber(0, 6.28)
		luego(function()
			local cabe = brota(x, z)
			if Relieve.letra(x, z) == nil and Aldea.letra(x, z) == nil then
				local r = workspace:Raycast(V(x, 60, z), V(0, -61, 0), rayo)
				cabe = r ~= nil and r.Instance.Name == "Suelo" and r.Material ~= Enum.Material.Sandstone
			end
			if cabe then
				local luz, tinte = tierraDe(g.cf.Position)
				poner(cual, CFrame.new(x, Relieve.piso(x, z) - hondo, z) * CFrame.Angles(0, giro, 0), UNO * tam, luz, tinte)
			end
		end, x, z)
	end
	for _, g in sitios do
		local muro = string.find(g.que, "Muro") ~= nil
		if g.que == "Columna" or g.que == "Arco" or g.que == "ArcoRoto" or g.que == "Cabeza" or muro then
			local radio = if g.que == "Columna" then 6.5 elseif muro then 6 else 13
			if suerte:NextNumber() < 0.5 * cuanto then
				junto(g, "Escombro", radio + suerte:NextNumber(0, 2), 0.1, suerte:NextNumber(0.4, 0.62))
			end
			if suerte:NextNumber() < 0.6 * cuanto then
				junto(g, "Losas", radio + suerte:NextNumber(2, 5), 0.42, suerte:NextNumber(0.7, 1))
			end
		end
	end
	local function farol(x: number, z: number, giro: number)
		for _, p in Relieve.Selva.Puentes do
			local dx, dz = x - p.x, z - p.z
			if math.abs(dx * p.sen + dz * p.cos) < 29 and math.abs(dx * p.cos - dz * p.sen) < 14 then
				return -- los puentes traen su propio fuego
			end
		end
		luego(function()
			poner("Farol", CFrame.new(x, -0.1, z) * CFrame.Angles(0, giro, 0), UNO * 0.9)
		end, x, z)
	end
	for lado = -1, 1, 2 do
		for z = -154, -426, -68 do -- a media distancia entre antorcha y antorcha
			if math.abs(z + 260) > 14 then
				farol(lado * 11.8, z, 0)
			end
		end
		for x = 42, 186, 36 do
			farol(lado * x, -248.4, math.pi / 2)
			farol(lado * (x + 18), -271.6, math.pi / 2)
		end
	end
end

-- ===== Islas en el cielo =====
local ISLAS = {
	{ "IslaA", V(-470, 236, -610), 1.25, 0.6 }, { "IslaB", V(-330, 190, -820), 1.5, 2.2 }, { "IslaA", V(300, 300, -930), 1.5, 3.9 },
	{ "IslaB", V(520, 214, -480), 1.7, 1.1 }, { "IslaA", V(560, 262, 210), 1.3, 5.1 }, { "IslaB", V(-540, 224, 90), 1.6, 0.2 },
	{ "IslaB", V(-250, 250, 690), 1.5, 4.4 },
} :: { { any } }
local function colgarIslas()
	local flotan: { { p: BasePart, base: CFrame, fase: number } } = {}
	for i, d in ISLAS do
		for _, p in poner(d[1], CFrame.new(d[2]) * CFrame.Angles(0, d[4], 0), UNO * d[3], nil, nil, true) do
			table.insert(flotan, { p = p, base = p.CFrame, fase = i * 1.7 })
		end
	end
	if #flotan == 0 then
		return
	end
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for _, x in flotan do
			x.p.CFrame = x.base + V(0, math.sin(t * 0.28 + x.fase) * 5, 0)
		end
	end)
end

-- Torres de roca en las esquinas del mundo.
local function esquinas()
	for i, p in { V(-212, 0, -672), V(212, 0, -672), V(-212, 0, 470), V(212, 0, 470) } do
		luego(function()
			poner("RiscoAlto", CFrame.lookAt(p, V(0, 0, p.Z / 2)) * CFrame.new(0, 0, 8), V(1.15, 0.95 + i % 2 * 0.12, 1.15), tierraDe(p))
		end, p.X, p.Z)
	end
end

-- ===== Lo que trae el aire de cada lugar =====
type Mota = { dibujo: string, colores: { Color3 }?, tam: number, vida: number, ritmo: number, vel: number, cae: Vector3, luz: number, gira: boolean? }
local rgb = Color3.fromRGB
local HUMOS: { Mota } = {
	{ dibujo = "Rombo", colores = { rgb(255, 214, 120), rgb(255, 110, 36) }, tam = 0.3, vida = 6, ritmo = 6, vel = 1.6, cae = V(0.4, 1.4, 0.2), luz = 1 },
	{ dibujo = "Luciernaga", colores = { rgb(255, 236, 196) }, tam = 0.24, vida = 8, ritmo = 6, vel = 0.7, cae = V(0.1, -0.1, 0.1), luz = 0.6 }, -- polvo a contraluz
}
local BRASAS: { Mota } = { { dibujo = "Rombo", colores = { rgb(255, 206, 110), rgb(255, 96, 36) }, tam = 0.34, vida = 6, ritmo = 9, vel = 2, cae = V(0.8, 1.6, 0.4), luz = 1 } }
local MOTAS: { Mota } = { { dibujo = "Luciernaga", colores = { rgb(255, 236, 176) }, tam = 0.3, vida = 7, ritmo = 5, vel = 0.8, cae = V(0.2, 0.1, 0.1), luz = 1 } }
local AIRE: { [string]: { Mota } } = {
	Ruinas = { { dibujo = "Hoja", tam = 1.1, vida = 9, ritmo = 1.6, vel = 1.6, cae = V(0.7, -1.1, 0.35), luz = 0 }, MOTAS[1] },
	Selva = { { dibujo = "Luciernaga", colores = { rgb(196, 255, 150), rgb(80, 240, 214) }, tam = 0.55, vida = 7, ritmo = 9, vel = 1.4, cae = Vector3.zero, luz = 1 } },
	Tumba = MOTAS, Sangre = BRASAS, Guerra = BRASAS, Fundicion = HUMOS,
	Alba = { { dibujo = "Rombo", colores = { rgb(255, 214, 160), rgb(255, 143, 163) }, tam = 0.4, vida = 8, ritmo = 8, vel = 1.2, cae = V(0.6, 0.5, 0.2), luz = 1 } },
	Nido = { { dibujo = "Rombo", colores = { rgb(176, 168, 172), rgb(92, 86, 96) }, tam = 0.4, vida = 9, ritmo = 14, vel = 1, cae = V(0.5, -1.3, 0.3), luz = 0, gira = true }, BRASAS[1] }, -- ceniza que cae y brasas que suben
	Abismo = { { dibujo = "Burbuja", colores = { rgb(214, 248, 255), rgb(120, 220, 255) }, tam = 0.45, vida = 7, ritmo = 9, vel = 0.8, cae = V(0.15, 0.7, 0.1), luz = 0.8 }, { dibujo = "Luciernaga", colores = { rgb(150, 226, 240) }, tam = 0.2, vida = 8, ritmo = 8, vel = 0.5, cae = V(0.1, -0.1, 0.05), luz = 0.5 } }, -- burbujas y nieve de mar
	Cima = { { dibujo = "Hoja", colores = { rgb(236, 112, 62), rgb(255, 186, 88) }, tam = 0.9, vida = 9, ritmo = 1.6, vel = 1.6, cae = V(0.9, -1, 0.35), luz = 0 }, { dibujo = "Luciernaga", colores = { rgb(255, 226, 160), rgb(255, 179, 71) }, tam = 0.34, vida = 8, ritmo = 5, vel = 0.7, cae = V(0.1, 0.4, 0.1), luz = 1 } }, -- hojas de arce y pavesas de farol
	Nieve = { { dibujo = "Rombo", colores = { rgb(244, 250, 255), rgb(206, 230, 255) }, tam = 0.36, vida = 8, ritmo = 20, vel = 1.4, cae = V(-0.35, -0.9, 0.25), luz = 0.35 } }, -- la nevada: pocos copos, que en un celular cuestan
	Atrio = { { dibujo = "Rombo", colores = { rgb(255, 246, 210), rgb(255, 206, 104) }, tam = 0.34, vida = 8, ritmo = 9, vel = 0.9, cae = V(0.2, 0.55, 0.1), luz = 1 }, MOTAS[1] }, -- polvo de oro que sube
	Eclipse = { { dibujo = "Rombo", colores = { rgb(238, 224, 255), rgb(178, 107, 255) }, tam = 0.42, vida = 8, ritmo = 12, vel = 1.1, cae = V(-0.2, 0.8, 0), luz = 1 }, { dibujo = "Luciernaga", colores = { rgb(199, 155, 255) }, tam = 0.3, vida = 7, ritmo = 6, vel = 0.7, cae = V(0.1, -0.2, 0.1), luz = 1 } }, -- estrellas que se sueltan
}
local nube: Part? = nil
-- Cambia lo que flota alrededor de ti. `clima`: ver Config.Climas. `lugar`: el clima de su zona, si ahora tiene otro (un jefe lo cambió).
function Paisaje.aire(clima: string, lugar: string?)
	aqui = lugar or clima
	local vieja = nube
	if vieja then
		for _, e in vieja:GetChildren() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false -- las que ya van volando terminan su viaje
				task.delay(9, e.Destroy, e)
			end
		end
	end
	local p = vieja or Instance.new("Part")
	if not vieja then
		p.Name = "Aire"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = V(90, 26, 90)
		p.Parent = carpeta
		nube = p
		RunService.Heartbeat:Connect(function()
			local pos = dondeEstas()
			if pos then
				p.CFrame = CFrame.new(pos + V(0, 11, 0))
			end
		end)
	end
	-- Los rayos de luz sólo se ven desde adentro de su lugar: miden más que los muros y desde fuera parecen tubos blancos.
	local mapa = workspace:FindFirstChild("Mapa")
	for _, rayo in if mapa then mapa:GetChildren() else {} do
		if rayo.Name == "RayoDeLuna" then
			for _, v in rayo:GetChildren() do
				if v:IsA("Beam") then
					v.Enabled = clima == (rayo:GetAttribute("Clima") or "Selva")
				end
			end
		end
	end
	for _, m in AIRE[clima] or {} do
		if not Imagenes.de(m.dibujo) then
			continue
		end
		local e = Instance.new("ParticleEmitter")
		Imagenes.poner(e, m.dibujo)
		local c = m.colores
		if c then
			e.Color = ColorSequence.new(c[1], c[#c])
		end
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, m.tam), NumberSequenceKeypoint.new(0.8, m.tam), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(m.vida * 0.7, m.vida)
		e.Speed = NumberRange.new(m.vel * 0.4, m.vel)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = m.cae
		e.Rate = m.ritmo
		e.LightEmission = m.luz
		e.LightInfluence = 1 - m.luz
		e.Parent = p
	end
end

-- ===== Si el aparato no puede =====
-- Un celular que lleva un buen rato a tropezones se queda con menos: primero la mitad del pasto suelto; si no bastó, todo ese pasto y
-- la sombra de lo chico. Lo grande (árboles, ruinas, lomas) no se toca.
local LENTO = 1 / 28 -- segundos por cuadro
local CHICO = 16 -- studs, de punta a punta
function Paisaje.aligerar(nivel: number)
	local quedan, fuera = {}, {} :: { [BasePart]: boolean }
	for i, p in sueltas do
		if nivel > 1 or i % 2 == 0 then
			fuera[p] = true
		else
			table.insert(quedan, p)
		end
	end
	sueltas = quedan
	for _, c in cuadros do -- primero se olvidan: que nadie quiera volver a colgarlas, ni a darles sombra
		local siguen = {}
		for _, p in c.partes do
			if not (fuera[p] or c.sombra and nivel > 1 and p.Size.Magnitude < CHICO) then
				p.CastShadow = p.CastShadow and (nivel < 2 or p.Size.Magnitude >= CHICO)
				table.insert(siguen, p)
			end
		end
		c.partes = siguen
	end
	local van = 0
	for p in fuera do
		p:Destroy()
		van += 1
		if van % 40 == 0 then
			task.wait() -- de a poquito, que justo va lento
		end
	end
	if nivel > 1 then
		for _, p in carpeta:GetDescendants() do
			if p:IsA("BasePart") and p.CastShadow and p.Size.Magnitude < CHICO then
				p.CastShadow = false
			end
		end
	end
end
local function vigilar()
	local atento, malos = true, 0
	UserInputService.WindowFocusReleased:Connect(function()
		atento = false -- con la ventana atrás todo va despacio, y no es culpa del aparato
	end)
	UserInputService.WindowFocused:Connect(function()
		atento, malos = true, 0
	end)
	for nivel = 1, 2 do
		malos = 0
		while malos < 5 do
			task.wait(4)
			malos = if atento and Paisaje.vestido() >= 1 and Dibujo.tarda() > LENTO then malos + 1 else 0
		end
		warn(`[Testigo] aparato lento ({math.round(1 / Dibujo.tarda())} cuadros): paisaje más ligero, nivel {nivel}`)
		Paisaje.aligerar(nivel)
	end
end

-- ===== Arranque =====
-- Espera un juego de piezas completo. nil si esta copia del juego no lo trae.
function Paisaje.recibir(nombre: string): Model?
	local cuerpos = ReplicatedStorage:WaitForChild("Cuerpos", 60)
	if not cuerpos then
		return nil
	end
	local m = cuerpos:FindFirstChild(nombre)
	for _ = 1, 600 do -- dos minutos, o hasta que el servidor avise que no lo trae
		if m or cuerpos:GetAttribute("Sin_" .. nombre) then
			break
		end
		task.wait(0.2)
		m = cuerpos:FindFirstChild(nombre)
	end
	if not m or not m:IsA("Model") then
		return nil
	end
	while m:GetAttribute("Piezas") ~= #m:GetChildren() do
		task.wait(0.2)
	end
	return m
end

local DEL_REFUGIO = { "Riscos", "Ruinas", "Plantas", "Selva", "Aldea" }
local alistados: { [string]: boolean } = {}
local function cuantosListos(): number -- de 0 a 1
	local n = 0
	for _, nombre in DEL_REFUGIO do
		if alistados[nombre] then
			n += 1
		end
	end
	return n / #DEL_REFUGIO
end
function listos(): boolean
	return cuantosListos() == 1
end
-- Cuánto lleva vestido el mapa entero, de 0 a 1.
function Paisaje.vestido(): number
	local n = cuantosListos()
	return n * 0.5 + (if n < 1 then 0 elseif pendientes == 0 then 0.5 else 0.5 * math.min(0.98, hechos / (hechos + pendientes)))
end
-- Lo que se ve al entrar: cuánto lleva vestido y, de lo que eso necesita, cuánto ha bajado. Los dos de 0 a 1.
local deCerca: { string }? = nil -- lo que faltaba por bajar cuando se puso la última pieza de alrededor
local masCerca = 1
function Paisaje.cerca(): (number, number)
	local n = cuantosListos()
	if deCerca == nil then
		local quedan = 0
		for _, l in lotes do
			if lejania(l) <= PRIMERO then
				quedan += #l.fila - l.fila.va + 1
			end
		end
		masCerca = math.max(masCerca, quedan)
		if n < 1 or quedan > 0 then
			return n * 0.5 + 0.5 * n * (1 - quedan / masCerca), 0
		end
		local lista: { string } = {}
		for id in bajando do
			table.insert(lista, id)
		end
		local f = ReplicatedStorage:FindFirstChild("Texturas")
		for nombre, id in if f then f:GetAttributes() else {} do -- los pisos y muros llevan la de su material
			if type(id) == "string" and string.find(nombre, "^Material_") and not acabo(id, os.clock() - 2) then
				pedir(id)
				table.insert(lista, id)
			end
		end
		deCerca = lista
	end
	local lista = deCerca :: { string }
	local van = 0
	for _, id in lista do
		if not bajando[id] or Pieles.vestida(id) then
			van += 1
		end
	end
	return 1, if #lista == 0 then 1 else van / #lista
end
-- Para los testigos: cuántas cosas se han pedido para vestir el mundo y cuántas siguen bajando.
function Paisaje.descargas(): (number, number)
	return pedidos, faltan
end
-- Espera a que lo de alrededor esté puesto y casi todo haya bajado, o a que pasen tantos segundos.
function Paisaje.aguarda(tope: number)
	local entro = os.clock()
	while os.clock() - entro < tope do
		local puesto, bajo = Paisaje.cerca()
		if puesto >= 1 and bajo > 0.9 then
			return
		end
		task.wait(0.25)
	end
end

function Paisaje.iniciar()
	carpeta.Parent = workspace
	Selva.iniciar()
	Roja.iniciar()
	Valle.iniciar()
	Mosaicos.iniciar()
	Vecindario.suelo(carpeta)
	Vecindario.iniciar()
	RunService.Heartbeat:Connect(Gasto.de("paisaje", avanzar))
	RunService.Heartbeat:Connect(Gasto.de("paisaje", mover))
	RunService.Heartbeat:Connect(Gasto.de("despeje", function(dt)
		Despeje.mirar(dondeEstas(), dt)
	end))
	Firme.cada(0.1, function()
		local pos = dondeEstas()
		if pos then
			ventilar(pos)
		end
		revisar()
	end)
	task.spawn(vigilar)
	task.spawn(function()
		local mapa = workspace:WaitForChild("Mapa", 60)
		if not mapa then
			return
		end
		rayo.FilterDescendantsInstances = { mapa }
		for _ = 1, 100 do -- hasta que llegue entero
			table.clear(guias)
			leerMapa(mapa)
			if #guias >= ((mapa:GetAttribute("Trajes") :: number?) or math.huge) then
				break
			end
			task.wait(0.2)
		end
		Firme.cada(0.4, function()
			local pos = dondeEstas()
			if pos then
				acercarse(pos)
			end
		end)
		local sitios = table.clone(guias)
		for _, nombre in { "Riscos", "Ruinas", "Aldea", "Campamento", "Plantas", "Selva", "Hitos", "Rio", "Roja", "Gigantes", "Tumba", "Fortaleza", "Templo", "Suelos", "Alborada", "Fundicion", "Nido", "Abismo", "Cima", "Atrio", "Puertas", "Glaciar", "Nieve", "ManosColoso", "Gruta" } do
			task.spawn(function()
				local kit = Paisaje.recibir(nombre)
				if not kit then
					alistados[nombre] = true -- esta copia no lo trae: no hay nada que esperar
					return
				end
				alistar(kit)
				vestir()
				if nombre == "Riscos" then
					esquinas()
					luego(colgarIslas, 0, -PRIMERO - ANILLO) -- cuelgan muy lejos: en cuanto esté lo de aquí
				elseif nombre == "Ruinas" then
					escombrar(sitios)
				elseif nombre == "Plantas" then
					sembrar(sitios)
				end
				Selva.vestir(nombre, carpeta, poner, luego)
				Roja.vestir(nombre, carpeta, poner, luego)
				Vecindario.vestir(nombre, poner, planta, luego, function(p: BasePart)
					ocultar(p)
				end)
				alistados[nombre] = true
			end)
		end
	end)
end

return Paisaje
