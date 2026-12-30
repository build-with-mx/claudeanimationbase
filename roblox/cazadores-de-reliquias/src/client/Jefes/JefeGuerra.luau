--!strict
-- Señor de la Guerra: un titán de obsidiana con espada rúnica y escudo de torre. Camina de verdad: cada pie se queda clavado
-- donde cayó hasta que le toca dar el paso, la cadera carga el peso y la capa y los faldones cuelgan de resortes.
-- Con menos de media vida revienta la armadura, suelta el escudo, la espada se vuelve látigo de fuego y le salen dos brazos de sombra.
-- Las medidas están en studs como se esculpió (de pie, con la espada en alto, mide 33.6): `k` las ajusta al tamaño del juego.
-- Casi todo se calcula «en su piso»: un marco con el origen entre sus pies, frente -Z y su derecha +X.
local Raiz = script.Parent.Parent
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Pixel = require(Raiz:WaitForChild("Pixel"))
local Dibujo = require(Raiz:WaitForChild("Dibujo"))
local Cine = require(Raiz:WaitForChild("Cine"))
local Vfx = require(Raiz:WaitForChild("Vfx"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local V, C3 = Vector3.new, Color3.fromHex
local gira, tramo, claves, Curva, mezclar = Marioneta.gira, Marioneta.tramo, Marioneta.claves, Marioneta.Curva, Marioneta.mezclar
local rad, deg, sin, cos = math.rad, math.deg, math.sin, math.cos
local NADA, CERO = CFrame.new(), Vector3.zero
local PI2 = math.pi * 2
local ARRIBA, FRENTE = V(0, 1, 0), V(0, 0, -1)
local LEJOS = CFrame.new(0, -600, 0)

-- ===== El cuerpo, como se esculpió =====
local P_CADERA, P_TORSO = V(0, 12.875, 0), V(0, 13.75, 0.25)
local L_MUSLO, L_ESPINILLA, TOBILLO = 5.5, 4.516, 2.041
local L_BRAZO, L_ANTE = 4.757, 5.497
local PUNO, PUNTA = V(13.4142, 11.3915, -7.3287), V(17.201, 33.669, -8.443)
local EJE = V(0.167, 0.985, -0.049).Unit -- hacia dónde va la hoja, del puño a la punta
local ANCHO_HOJA, PLANO_HOJA = V(0.986, -0.168, 0), V(0.008, 0.049, 0.9988)
local LARGO_HOJA = (PUNTA - PUNO).Magnitude
local ABRE_PIES = 3.67
local RIZO = { -4, -11, -14, -16, -16 } -- la curva del látigo en reposo, eslabón por eslabón
local FILOS = { "Filo1", "Filo2", "Filo3", "Filo4", "Filo5" }
local CAPAS = { "Capa1", "Capa2", "Capa3", "Capa4", "Capa5" }

local function mirar(d: Vector3, arriba: Vector3): CFrame -- giro cuyo frente va por `d` y su arriba lo más cerca de `arriba`
	if d.Magnitude < 1e-4 then
		return NADA
	end
	if d.Unit:Cross(arriba).Magnitude < 1e-3 then
		arriba = if math.abs(d.Unit.Y) < 0.9 then ARRIBA else V(1, 0, 0)
	end
	return CFrame.lookAt(CERO, d, arriba)
end
local function giraV(v: Vector3): CFrame
	return CFrame.fromEulerAnglesYXZ(rad(v.X), rad(v.Y), rad(v.Z))
end
-- Hacia dónde queda un rumbo contado desde su frente, en grados, positivo a su derecha.
local function rumbo(grados: number): Vector3
	return V(sin(rad(grados)), 0, -cos(rad(grados)))
end
local function vuelta(a: number): number -- un ángulo en grados, entre -180 y 180
	return (a + 180) % 360 - 180
end

type Lado = {
	q: string, s: number, cadera: Vector3, muslo: string, espinilla: string, pie: string, musloInv: CFrame, espinillaInv: CFrame,
	hombro: Vector3, brazo: string, ante: string, mano: string, brazoInv: CFrame, anteInv: CFrame,
	peto: string, yelmo: string, hombrera: string, falda: string, fanB: string, fanA: string, fanE: string, fan: Vector3,
	cPie: string, cMan: string, cYaw: string, cFanB: string, cFanA: string, cFanE: string,
}
local function lado(q: string, s: number, codo: Vector3, muneca: Vector3): Lado
	local cadera, rodilla, tobillo = V(3 * s, 12, 0), V(3.6703 * s, 6.541, 0), V(3.6703 * s, 2.041, 0.375)
	local hombro = V(8 * s, 18.365, -0.9017)
	return {
		q = q, s = s, cadera = cadera - P_CADERA, muslo = "Muslo" .. q, espinilla = "Espinilla" .. q, pie = "Pie" .. q,
		musloInv = mirar(rodilla - cadera, FRENTE):Inverse(), espinillaInv = mirar(tobillo - rodilla, FRENTE):Inverse(),
		hombro = hombro, brazo = "Brazo" .. q, ante = "Antebrazo" .. q, mano = "Mano" .. q,
		brazoInv = mirar(codo - hombro, muneca - codo):Inverse(), anteInv = mirar(muneca - codo, hombro - codo):Inverse(),
		peto = "Peto" .. q, yelmo = "Yelmo" .. q, hombrera = "Hombrera" .. q, falda = "Falda" .. q,
		fanB = "FantasmaBrazo" .. q, fanA = "FantasmaAnte" .. q, fanE = "FantasmaEspada" .. q, fan = V(5 * s, 19.3191, 4.0064),
		cPie = "pie" .. q, cMan = "man" .. q, cYaw = "yaw" .. q, cFanB = "fanB" .. q, cFanA = "fanA" .. q, cFanE = "fanE" .. q,
	}
end
local MUNECA_D, MUNECA_I = V(13.4328, 11.5007, -5.0814), V(-10.6009, 10.7666, -6.6148)
local DER = lado("D", 1, V(11.1214, 14.8026, -1.3392), MUNECA_D)
local IZQ = lado("I", -1, V(-9.3917, 14.0644, -2.3826), MUNECA_I)
local LADOS = { DER, IZQ }
local PALMA = (PUNO - MUNECA_D).Unit -- de la muñeca al puño
local MANO_INV = mirar(EJE, PALMA):Inverse()
local PUNO_DE_MUNECA = PUNO - MUNECA_D
-- las esquinas de abajo del escudo, contadas desde la muñeca que lo carga
local ESCUDO = V(-11.4476, 7.7666, -8.6305) - MUNECA_I
local ORILLAS = { ESCUDO + V(4.5, -7.75, 0.6), ESCUDO + V(-4.5, -7.75, 0.6), ESCUDO + V(4.5, -7.75, -0.6), ESCUDO + V(-4.5, -7.75, -0.6) }

-- las luces, por grupos que cambian juntos
local BRASA, VIVA, CLARA, BLANCA, HONDA, CENIZA = C3("#FF4A14"), C3("#FF7A1E"), C3("#FFB02E"), C3("#FFF0C0"), C3("#7A1C08"), C3("#1A0E0A")
local MORADO, LILA = C3("#9A4DFF"), C3("#DDB8FF")
local GRUPOS: { [string]: { string } } = {
	corazon = { "Corazon_luz", "Corazon_luz2", "Torso_luz", "Torso_luz2" },
	runas = { "Espada_luz", "Filo1_luz", "Filo2_luz", "Filo3_luz", "Filo4_luz", "Filo5_luz" },
	ojos = { "Mirada", "Cabeza_luz", "YelmoD_luz", "YelmoI_luz" },
	armadura = { "Cadera_luz", "HombreraD_luz", "HombreraI_luz" },
	brasa1 = { "BrasaEspinillaD", "BrasaEspinillaI" }, brasa2 = { "BrasaAnteD", "BrasaAnteI" }, brasa3 = { "BrasaTorso", "BrasaTorso_luz" },
	fuego1 = { "Fuego1", "Fuego1_luz" }, fuego2 = { "Fuego2", "Fuego2_luz" }, fuego3 = { "Fuego3", "Fuego3_luz" }, fuego4 = { "Fuego4", "Fuego4_luz" }, fuego5 = { "Fuego5", "Fuego5_luz" },
	sombra = { "FantasmaBrazoD", "FantasmaAnteD", "FantasmaEspadaD", "FantasmaBrazoI", "FantasmaAnteI", "FantasmaEspadaI" },
	sombraLuz = { "FantasmaBrazoD_luz", "FantasmaAnteD_luz", "FantasmaEspadaD_luz", "FantasmaBrazoI_luz", "FantasmaAnteI_luz", "FantasmaEspadaI_luz" },
}

type Grupo = { partes: { BasePart }, color: Color3, transp: number }
type Pie = { x: Lado, mundo: Vector3, rumbo: number, aire: boolean, f: number, dura: number, de: Vector3, deRumbo: number, alto: number, lugar: Vector3, yaw: number, punta: number, lejos: number, man: number }
type Molde = { p: BasePart, rel: CFrame }
type Brote = { pos: Vector3, partes: { BasePart }, rel: { CFrame }, base: CFrame, alto: number, nace: number, roto: boolean, avisa: boolean }
type Tijera = { inicio: number, dur: number, otra: number }
type Suyo = {
	grupos: { [string]: Grupo }, pies: { Pie }, listo: boolean, antes: Vector3, vel: Vector3, quieto: number, ultimo: number, zanca: number,
	antesFilo: Vector3, antesYaw: number, toque: number, sombra: CFrame?, molde: { Molde }, altoPico: number, picos: { Brote }, hojas: { Molde }, largoHoja: number,
	escudo: BasePart?, escudoEn: CFrame?, faltaEscudo: boolean, transforma: boolean, tijera: Tijera?, caido: { [string]: boolean },
}

local function sonar(nombre: string, donde: Vector3, tono: number, vol: number)
	Dibujo.sonido(nombre, donde, tono, vol)
end
local function efectos(): Instance
	return workspace:FindFirstChild("Efectos") or workspace
end
-- Un punto de su piso (medidas de escultura) en el mundo, a ras del suelo.
local function enPiso(j: Jefe, x: number, z: number): Vector3
	return j.suelo * (V(x, 0, z) * j.k) + V(0, 0.42, 0)
end
local function pecho(j: Jefe): Vector3
	return Marioneta.lugar(j, "Torso", V(0, 16.4, -4.6))
end
local function cabeza(j: Jefe): Vector3
	return Marioneta.lugar(j, "Cabeza", V(0, 21.3, -4))
end
local function punta(j: Jefe): Vector3
	return Marioneta.lugar(j, "Filo5", PUNTA)
end

local SANGRE = C3("#F0202E")
local ESQUIRLAS = { "Esquirla1", "Esquirla2" }
-- Brasas que se derraman de un punto y caen.
local function brasas(p: Vector3, cuantas: number, fuerza: number)
	Vfx.motas("FxCuadritos", CFrame.new(p), { n = cuantas, color = BRASA, color2 = CLARA, area = V(3, 2, 3), tam = { 1.5, 1.1, 0.2 }, vida = { 0.6, 1.2 }, vel = { fuerza * 0.3, fuerza }, abre = 180, cae = 46, giro = { 0, 360 }, gira = { -200, 200 }, brillo = 2.6, suma = 0.95 })
end
-- Almas que suben de un punto.
local function almas(p: Vector3, cuantas: number, radio: number)
	Vfx.motas("FxAlma", CFrame.new(p), { n = cuantas, color = MORADO, color2 = LILA, area = V(radio, 1, radio), tam = { 1.6, 2.6, 2 }, vida = { 0.6, 1.1 }, vel = { 6, 15 }, abre = 14, freno = 1, alfa = { 0, 0.1, 1 }, brillo = 2.2, suma = 0.85 })
end
local function almasGrandes(p: Vector3, cuantas: number, radio: number, vida: number)
	Vfx.motas("FxAlma", CFrame.new(p), { n = cuantas, color = MORADO, color2 = BLANCA, area = V(radio, 2, radio), tam = { 3, 4.4, 3.4 }, vida = { vida * 0.7, vida }, vel = { 5, 12 }, abre = 16, freno = 0.4, alfa = { 0, 0.1, 1 }, brillo = 2.2, suma = 0.85 })
end
-- Grieta encendida que corre por el piso.
local function grieta(de: Vector3, a: Vector3, ancho: number, llega: number, dura: number)
	Vfx.raya("FxCintaLlama", de, a, ancho, BRASA, dura, { entra = llega, queda = dura * 0.3, veces = math.max(1, (a - de).Magnitude / 8), brillo = 2, suma = 0.6, color2 = HONDA })
end
-- Obsidiana que revienta.
local function esquirlas(p: Vector3, cuantas: number, radio: number, tam: number)
	Vfx.vuelan(ESQUIRLAS, p, cuantas, radio, tam, 1)
end
local function golpazo(p: Vector3, tam: number, fuerza: number, colores: Pixel.Colores)
	Pixel.impacto(p, tam, colores, Pixel.OBSIDIANA)
	Pixel.polvo(p, 12, tam * 0.24, tam * 2.4)
	sonar("golpazo", p, 0.62, 1.3)
	sonar("rocas", p, 0.8, 1)
	Dibujo.sacudir(fuerza, p)
end

local function nuevo(j: Jefe): Suyo
	-- el pico no es parte de su cuerpo: es el molde de los que brotan en el Juicio
	local molde: { Molde } = {}
	local altoPico = 6
	for i = #j.piezas, 1, -1 do
		local z = j.piezas[i]
		if z.de == "Pico" then
			table.remove(j.piezas, i)
			z.p.Parent = nil
			table.insert(molde, { p = z.p, rel = z.base })
			altoPico = math.max(altoPico, z.base.Position.Y + z.p.Size.Y / 2)
		end
	end
	for i = #j.juntas, 1, -1 do
		if j.juntas[i].nombre == "Pico" then
			table.remove(j.juntas, i)
		end
	end
	local porNombre: { [string]: BasePart } = {}
	for _, z in j.piezas do
		porNombre[z.p.Name] = z.p
	end
	local grupos: { [string]: Grupo } = {}
	for nombre, lista in GRUPOS do
		local g: Grupo = { partes = {}, color = BRASA, transp = 0 }
		for _, n in lista do
			local p = porNombre[n]
			if p then
				table.insert(g.partes, p)
				g.color = p.Color
			end
		end
		grupos[nombre] = g
	end
	-- las espadas de sombra también cortan lejos de él: de ellas salen las copias de la Tijera
	local hojas: { Molde } = {}
	local largoHoja = 13
	local hoja, mango = porNombre.FantasmaEspadaD, nil :: Vector3?
	for _, x in j.juntas do
		if x.nombre == "FantasmaEspadaD" then
			mango = x.pivote
		end
	end
	if hoja and mango then
		local centro = (hoja:GetAttribute("Base") :: CFrame).Position
		local canon = CFrame.new(centro) * mirar(centro - mango, V(0, 0, 1))
		largoHoja = (centro - mango).Magnitude * 2
		for _, z in j.piezas do
			if z.de == "FantasmaEspadaD" then
				table.insert(hojas, { p = z.p, rel = canon:ToObjectSpace(z.base) })
			end
		end
	end
	local pies: { Pie } = {}
	for i, x in LADOS do
		pies[i] = { x = x, mundo = CERO, rumbo = 0, aire = false, f = 0, dura = 0.3, de = CERO, deRumbo = 0, alto = 0, lugar = V(x.s * ABRE_PIES, 0, 0.375), yaw = 0, punta = 0, lejos = 0, man = 0 }
	end
	return {
		grupos = grupos, pies = pies, listo = false, antes = CERO, vel = CERO, quieto = 0, ultimo = 1, zanca = 0,
		antesFilo = CERO, antesYaw = 0, toque = 0, sombra = nil, molde = molde, altoPico = altoPico, picos = {}, hojas = hojas, largoHoja = largoHoja,
		escudo = nil, escudoEn = nil, faltaEscudo = false, transforma = false, tijera = nil, caido = {},
	}
end

-- Sólo si cambia: cada pieza que cambia cuesta.
local function pintar(e: Suyo, nombre: string, color: Color3)
	local g = e.grupos[nombre]
	if math.abs(color.R - g.color.R) + math.abs(color.G - g.color.G) + math.abs(color.B - g.color.B) > 0.04 then
		g.color = color
		for _, p in g.partes do
			p.Color = color
		end
	end
end
local function ver(e: Suyo, nombre: string, transp: number)
	local g = e.grupos[nombre]
	transp = math.round(math.clamp(transp, 0, 1) * 5) / 5
	if transp ~= g.transp then
		g.transp = transp
		for _, p in g.partes do
			p.Transparency = transp
		end
	end
end

-- ===== Picos de obsidiana ===== : copias del molde, cada una de su tamaño. Se quitan solas aunque él ya no esté.
local function brotar(e: Suyo, puntos: { Vector3 }, centro: Vector3, piso: number, dura: number)
	local azar = Dibujo.azar
	local lote: { Brote } = {}
	for _, pos in puntos do
		local lejos = (pos - centro).Magnitude
		local f = azar:NextNumber(0.85, 1.1) * (1.25 - math.min(lejos, 27) / 27 * 0.4)
		local partes, rel = {}, {}
		for n, m in e.molde do
			local c = m.p:Clone()
			c.Size = m.p.Size * f
			c.CFrame = LEJOS
			c.Parent = efectos()
			partes[n], rel[n] = c, CFrame.new(m.rel.Position * f) * m.rel.Rotation
		end
		local b: Brote = {
			pos = pos, partes = partes, rel = rel, alto = e.altoPico * f, nace = lejos * 0.004, roto = false, avisa = false,
			base = CFrame.new(pos.X, piso, pos.Z) * CFrame.Angles(0, azar:NextNumber(0, PI2), 0) * CFrame.Angles(rad(azar:NextNumber(-9, 9)), 0, rad(azar:NextNumber(-9, 9))),
		}
		table.insert(lote, b)
		table.insert(e.picos, b)
	end
	local t, late = 0, 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		late += dt
		local parpadea = late > 0.1
		if parpadea then
			late = 0
		end
		for _, b in lote do
			if b.roto then
				continue
			end
			local sale, hunde = Curva.pasa(tramo(t, b.nace, b.nace + 0.12)), tramo(t, dura - 0.45, dura)
			if t < b.nace + 0.2 or hunde > 0 then
				local y = (sale - 1) * (b.alto + 0.5) - hunde * hunde * (b.alto + 0.5)
				for n, p in b.partes do
					table.insert(partes, p)
					table.insert(cfs, b.base * CFrame.new(0, y, 0) * b.rel[n])
				end
			end
			if b.avisa and parpadea then -- con éste se va a estrellar: que se note
				local luz = b.partes[#b.partes]
				luz.Color = if luz.Color == BLANCA then BRASA else BLANCA
			end
		end
		if t < dura then
			return true
		end
		for _, b in lote do
			if not b.roto then
				b.roto = true
				for _, p in b.partes do
					p:Destroy()
				end
			end
			local i = table.find(e.picos, b)
			if i then
				table.remove(e.picos, i)
			end
		end
		return false
	end)
end
local function picoEn(e: Suyo, pos: Vector3): Brote?
	local mejor: Brote?, cerca = nil, 5
	for _, b in e.picos do
		local d = (b.pos - pos).Magnitude
		if not b.roto and d < cerca then
			mejor, cerca = b, d
		end
	end
	return mejor
end
-- Dónde brotan: igual que los apunta el servidor.
local function cruzDe(g: Gesto, grados: number, lados: boolean): { Vector3 }
	local d = g.d
	local centro: Vector3, dir: Vector3, ancho: number = d.punto, d.dir, d.ancho
	local lista: { Vector3 } = {}
	local frente = CFrame.Angles(0, -rad(grados), 0) * dir
	local derecha = V(-frente.Z, 0, frente.X)
	for _, brazo in { { frente, if lados then d.lados else d.frente }, { derecha, d.lados }, { -derecha, d.lados }, { -frente, if lados then d.lados else d.atras } } :: { { any } } do
		for i = 1, math.floor((brazo[2] + ancho / 2) / ancho) do
			table.insert(lista, centro + brazo[1] * (i * ancho))
		end
	end
	return lista
end

-- ===== Tijera espectral ===== : dos hojas de sombra gigantes aparecen sobre el punto, caen en equis y luego en cruz.
local function tijeras(e: Suyo, puntos: { Vector3 }, dur: number, otra: number, piso: number)
	if #e.hojas == 0 then
		return
	end
	local f = 34 / e.largoHoja
	local hojas: { { partes: { BasePart }, rel: { CFrame }, c: Vector3, n: number } } = {}
	for _, c in puntos do
		for n = 1, 2 do
			local partes, rel = {}, {}
			for i, m in e.hojas do
				local p = m.p:Clone()
				p.Size = m.p.Size * f
				p.Transparency = 1
				p.CFrame = LEJOS
				p.Parent = efectos()
				partes[i], rel[i] = p, CFrame.new(m.rel.Position * f) * m.rel.Rotation
			end
			table.insert(hojas, { partes = partes, rel = rel, c = c, n = n })
		end
	end
	local t, transp = -dur, 1
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local alto = claves(t, { { -dur, 24 }, { -0.14, 15, "frena" }, { 0, 0.9, "cae" }, { 0.12, 0.9 }, { 0.34, 12, "frena" }, { otra - 0.12, 13 }, { otra, 0.9, "cae" }, { otra + 0.18, 0.9 }, { otra + 0.5, 5 } })
		local inclina = claves(t, { { -dur, 58 }, { -0.14, 36 }, { 0, 0, "cae" }, { 0.12, 0 }, { 0.34, 30 }, { otra - 0.12, 34 }, { otra, 0, "cae" } })
		local tuerce = claves(t, { { 0.12, 45 }, { 0.36, 0, "suave" } }) -- de la equis a la cruz
		local ve = math.round(claves(t, { { -dur, 1 }, { -dur + 0.3, 0.3 }, { otra + 0.18, 0.3 }, { otra + 0.5, 1 } }) * 5) / 5
		for _, h in hojas do
			local cf = CFrame.new(h.c.X, piso + alto, h.c.Z) * CFrame.Angles(0, rad(tuerce + (h.n - 1) * 90), 0) * CFrame.Angles(rad(-inclina), 0, 0)
			for i, p in h.partes do
				table.insert(partes, p)
				table.insert(cfs, cf * h.rel[i])
				if ve ~= transp then
					p.Transparency = ve
				end
			end
		end
		transp = ve
		if t < otra + 0.5 then
			return true
		end
		for _, h in hojas do
			for _, p in h.partes do
				p:Destroy()
			end
		end
		return false
	end)
end

-- ===== Lo de siempre =====
local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo, t = j.propio, j.reloj
	local dos = j.fase == 2
	local anda = math.clamp(j.velocidad / 5, 0, 1)
	local zanca = math.clamp(e.zanca, -9, 9) -- cuánto va el pie derecho delante del izquierdo

	-- a quién mira: primero la cabeza, luego lo sigue el torso
	local yaw, baja = 0, 0
	local vista = j.vista
	if vista then
		local r = j.suelo:PointToObjectSpace(vista)
		yaw = math.clamp(deg(math.atan2(-r.X, -r.Z)), -75, 75)
		baja = -math.clamp(deg(math.atan2(j.alto * 0.62 - r.Y, V(r.X, 0, r.Z).Magnitude)), -8, 36)
	end
	local cab: Vector3 = Marioneta.resorte(j, "ve", V(baja, yaw, 0), 1.5, 0.8, dt)
	local tro: Vector3 = Marioneta.resorte(j, "vt", V(baja, yaw, 0), 0.5, 1, dt)
	C.mira, C.suelta, C.cabeza = cab, 0, CERO

	C.manD, C.manI, C.pieD, C.pieI, C.yawD, C.yawI, C.abrePies = 0, 0, CERO, CERO, 0, 0, 0.35
	C.mundoD, C.punoM, C.filoM, C.palmaM, C.clava, C.firme = 0, V(13, 11, -8), ARRIBA, FRENTE, 0, 0
	C.brillo, C.late, C.apaga, C.tiembla, C.tenso, C.rizoX = 0, 0, 0, 0, 0, 0
	C.codoD, C.codoI = V(0.7, -0.25, 0.65), V(-0.75, -0.2, 0.6)
	C.fanBD, C.fanAD, C.fanED, C.fanBI, C.fanAI, C.fanEI = CERO, CERO, CERO, CERO, CERO, CERO
	if dos then
		-- encorvado, jadea, la armadura flota abierta y el látigo se mece
		local jadea = sin(t * PI2 / 2.1)
		local tic = math.max(0, sin(t * 2.3) - 0.93) * 14 -- un tirón de hombros cada tanto
		C.cadera = V(sin(t * 0.7) * 0.25, -1.3 + jadea * 0.22 * (1 - anda), 0)
		C.caderaR = V(-3 - 3 * anda, tro.Y * 0.15 + zanca * 1.5 * anda, 0)
		C.torso = V(-9 + jadea * 2.4 + tro.X * 0.2 - 7 * anda, tro.Y * 0.35 - zanca * 2.6 * anda + tic * 4, sin(t * 0.8) * 2.2 + zanca * 0.5 * anda)
		C.cabeza = V(5 + jadea * -1.5, 0, sin(t * 1.3) * 5 + tic * 9)
		C.punoD = V(14.2 + sin(t * 0.9) * 0.3, 12.2 + jadea * 0.3 - anda * 2.5, -6 + zanca * 0.45 * anda)
		C.filoD = V(0.3 + sin(t * 0.8) * 0.08 + anda * 0.25, 0.92 - anda * 0.5, -0.2 + cos(t * 0.6) * 0.08 + anda * 0.75)
		C.palmaD = V(0, -0.1 - anda * 0.6, -1)
		C.munI = V(-12.6 + sin(t * 1.1) * 0.3, 12.4 + jadea * 0.35, -7.2 - zanca * 0.45 * anda)
		C.manoI = V(-20 + sin(t * 1.7) * 6, 0, -12)
		C.pecho, C.yelmo, C.hombros = 1 + jadea * 0.07, 1 + sin(t * 1.9) * 0.05, 1 + jadea * 0.06
		C.flojo, C.estira, C.rizo = 1, 1.5, 1 + sin(t * 1.1) * 0.25
		C.brasa, C.fuego, C.fan = 3, 5, 1
	else
		local resp = sin(t * PI2 / 3.2)
		local quieto = 1 - anda
		-- cada tanto alza el escudo y lo deja caer de canto
		local toca = (t + 3) % 7.5
		local sube = claves(toca, { { 0, 0 }, { 0.5, 1, "suave" }, { 0.62, 1.1 }, { 0.74, 0, "cae" } }) * quieto
		if toca < e.toque and quieto > 0.9 and not j.gesto then
			Dibujo.espera(0.74, function()
				if j.modelo.Parent and not j.gesto and j.fase == 1 then
					local p = enPiso(j, -11.5, -8.6)
					Pixel.polvo(p, 5, 1.3, 9)
					sonar("choque", p, 0.6, 0.35)
					Dibujo.sacudir(0.2, p)
				end
			end)
		end
		e.toque = toca
		C.cadera = V(sin(t * 0.37) * 0.55 * quieto, -0.5 + resp * 0.1 * quieto, 0)
		C.caderaR = V(-1.5 * anda, tro.Y * 0.12 + zanca * 1.3 * anda, 0)
		C.torso = V(-2 + resp * 0.9 + tro.X * 0.18 - 4 * anda, tro.Y * 0.3 - zanca * 2.3 * anda, sin(t * 0.37 + 0.5) * -1.2 * quieto)
		C.punoD = V(13.4, 11.4 + resp * 0.12 + anda * 0.9, -7.3 + zanca * 0.3 * anda)
		C.filoD = V(0.17 + sin(t * 0.7) * 0.02, 0.98, -0.05 + cos(t * 0.55) * 0.025 - anda * 0.1)
		C.palmaD = V(0, -0.05, -1)
		-- el escudo descansa en el piso; al caminar lo levanta
		C.munI = V(-10.6, 10.4 + anda * 1.7 + sube * 1.5, -6.6 - zanca * 0.28 * anda)
		C.manoI = V(anda * -4 + sube * -5, 0, 0)
		C.pecho, C.yelmo, C.hombros = 0, 0, resp * 0.04
		C.flojo, C.estira, C.rizo = 0, 0, 0
		C.brasa, C.fuego, C.fan = 0, 0, 0
	end

	-- los brazos de sombra tienen su propio reloj: cortan mientras el cuerpo sigue en lo suyo
	local x = e.tijera
	if x and dos then
		local q = t - x.inicio - x.dur
		local otra = x.otra
		local sube = claves(q, { { -x.dur, 0 }, { -0.3, 1, "frena" }, { -0.12, 1.1 }, { 0.05, -1, "cae" }, { 0.22, -0.7, "frena" }, { otra - 0.14, 0.9, "suave" }, { otra + 0.04, -1, "cae" }, { otra + 0.3, -0.6 }, { otra + 0.8, 0 } })
		local corta = math.max(0, -sube)
		local alza = math.max(0, sube)
		local recta = tramo(q, 0.15, otra - 0.15) * (1 - tramo(q, otra + 0.3, otra + 0.8)) -- el segundo corte va derecho, no cruzado
		C.fanBD = V(alza * 26 - corta * 88, corta * 24 * (1 - recta), alza * 12)
		C.fanBI = V(alza * 26 - corta * 88, corta * -24 * (1 - recta) + recta * corta * 60, alza * -12 - recta * corta * 70)
		C.fanAD, C.fanAI = V(alza * -14 + corta * 22, 0, 0), V(alza * -14 + corta * 22, 0, 0)
		C.fanED, C.fanEI = V(corta * -12, 0, recta * -42), V(corta * -12, 0, recta * 20)
		C.fan = 1 + alza * 0.5
		if q > otra + 0.8 then
			e.tijera = nil
		end
	end
end

-- Dos huesos de `a` a `b`: dónde queda la articulación de en medio, doblada hacia `polo`, y hasta dónde alcanza de verdad.
local function doblar(a: Vector3, b: Vector3, l1: number, l2: number, polo: Vector3): (Vector3, Vector3)
	local d = b - a
	local n = d.Magnitude
	local u = if n > 1e-3 then d / n else -ARRIBA
	local largo = math.clamp(n, math.abs(l1 - l2) + 0.3, (l1 + l2) * 0.992)
	local x = (l1 * l1 - l2 * l2 + largo * largo) / (2 * largo)
	local h = math.sqrt(math.max(0, l1 * l1 - x * x))
	local p = polo - u * polo:Dot(u)
	p = if p.Magnitude > 1e-3 then p.Unit else mirar(u, ARRIBA).UpVector
	return a + u * x + p * h, a + u * largo
end

local function pisada(j: Jefe, p: Pie, fuerza: number)
	local donde = V(p.mundo.X, j.suelo.Position.Y + 0.42, p.mundo.Z)
	Marioneta.empujar(j, "peso", -9 * fuerza)
	Pixel.polvo(donde, 4 + math.round(fuerza * 3), 1.6, 9 + fuerza * 5)
	Pixel.cubos(donde, 2, Pixel.OBSIDIANA, 8, 0.45, 0.5, { material = Enum.Material.SmoothPlastic, radio = 2 })
	sonar("golpazo", donde, 0.8, 0.22 + fuerza * 0.2)
	Dibujo.sacudir(0.16 + fuerza * 0.2, donde)
end

-- Los pies. Cada uno se queda donde cayó, en el mundo; cuando su lugar bajo la cadera se le aleja, da el paso.
local UMBRAL = 4.4
local function caminar(j: Jefe, e: Suyo, C: Canales, dt: number)
	local s, k = j.suelo, j.k
	local piso = s.Position
	local hacia = math.atan2(-s.LookVector.X, -s.LookVector.Z)
	local function casa(p: Pie): Vector3
		return s * (V(p.x.s * (ABRE_PIES + C.abrePies), 0, 0.375) * k)
	end
	if not e.listo or (piso - e.antes).Magnitude > 22 * k then -- recién llegado, o lo movieron de golpe
		e.listo, e.antes, e.vel = true, piso, CERO
		for _, p in e.pies do
			p.mundo, p.rumbo, p.aire, p.alto = casa(p), hacia, false, 0
		end
	end
	local v = (piso - e.antes) / math.max(dt, 1 / 240)
	e.antes = piso
	e.vel = e.vel:Lerp(V(v.X, 0, v.Z), 1 - math.exp(-14 * dt))
	local rapidez = e.vel.Magnitude
	e.quieto = if rapidez > 1.5 then 0 else e.quieto + dt
	local corre = rapidez > 25
	local umbral = if corre then 5.5 else UMBRAL

	for _, p in e.pies do
		local falta = casa(p) - p.mundo
		p.lejos = V(falta.X, 0, falta.Z).Magnitude / k
		p.man = C[p.x.cMan]
	end
	for i, p in e.pies do
		local otro = e.pies[3 - i]
		local chueco = math.abs(vuelta(deg(hacia - p.rumbo)))
		local quiere = if e.quieto > 0.25 then p.lejos > 1.3 or chueco > 22 else p.lejos > umbral
		if not p.aire and p.man < 0.02 and quiere and (p.lejos > 8 or (not otro.aire and (p.lejos >= otro.lejos or otro.man > 0.02 or i ~= e.ultimo))) then
			p.aire, p.f, p.de, p.deRumbo = true, 0, p.mundo, p.rumbo
			p.dura = if e.quieto > 0.25 then 0.3 else math.clamp(1.4 * umbral * k / math.max(rapidez, 0.5), 0.14, 0.42)
			p.alto = if e.quieto > 0.25 then 0.9 else math.min(3.2, 1.5 + rapidez * 0.045)
			e.ultimo = i
		end
		if p.aire then
			p.f += dt / p.dura
			local guia = if rapidez > 1.5 then e.vel.Unit * math.min(rapidez * 0.3, (if corre then 6 else umbral) * k) else CERO
			local meta = casa(p) + e.vel * (math.max(0, 1 - p.f) * p.dura) + guia
			if p.f >= 1 then
				p.mundo, p.rumbo, p.aire, p.punta = meta, hacia, false, 0
				pisada(j, p, math.clamp(p.alto / 3, 0.25, 1))
				p.alto = 0
			else
				local f = Curva.suave(p.f)
				p.mundo = p.de:Lerp(meta, f)
				p.rumbo = p.deRumbo + rad(vuelta(deg(hacia - p.deRumbo))) * f
				p.punta = -24 * math.max(0, 1 - p.f * 2.6) + 13 * math.max(0, 1 - math.abs(p.f - 0.8) * 5) -- despega de punta, cae de talón
			end
		end
		local lugar = s:PointToObjectSpace(V(p.mundo.X, piso.Y, p.mundo.Z)) / k
		lugar = V(lugar.X, if p.aire then sin(p.f * math.pi) * p.alto else 0, lugar.Z)
		local yaw, alza = rad(vuelta(deg(p.rumbo - hacia))), p.punta
		local man: number = p.man
		if man > 0.001 then -- la acción manda en este pie; donde lo deje, ahí se queda plantado
			local manda = V(p.x.s * (ABRE_PIES + C.abrePies), 0, 0.375) + C[p.x.cPie]
			local suyo = rad(C[p.x.cYaw])
			p.aire, p.alto = false, 0
			lugar = lugar:Lerp(manda, man)
			yaw += (suyo - yaw) * man
			alza *= 1 - man
			if man > 0.995 then
				p.mundo, p.rumbo = s * (V(manda.X, 0, manda.Z) * k), hacia + suyo
			end
		end
		p.lugar, p.yaw, p.punta = lugar, yaw, alza
	end
	e.zanca = e.pies[2].lugar.Z - e.pies[1].lugar.Z
end

-- El escudo que suelta al transformarse: una copia que se queda clavada en el piso, de adorno.
local function tirarEscudo(j: Jefe, e: Suyo, donde: CFrame?)
	if e.escudo then
		return
	end
	local suyo = j.fases[1] and j.fases[1]:FindFirstChild("Escudo")
	if not (suyo and suyo:IsA("BasePart")) then
		return
	end
	local copia = suyo:Clone()
	local de = donde or suyo.CFrame
	copia.CFrame = de
	copia.Parent = efectos()
	e.escudo = copia
	-- cae de canto y se queda clavado, ladeado
	local piso = j.suelo.Position.Y
	local medio = copia.Size.Y / 2
	-- lo avienta a su izquierda: que se lea que lo suelta, y que no le quede pegado a la pierna
	local cae = if donde then de.Position else de.Position - j.suelo.RightVector * 9 + j.suelo.LookVector * 3
	-- si ya había caído (se dejó de dibujar por lejanía y volvió), queda donde estaba
	local a = e.escudoEn or CFrame.new(cae.X, piso + medio - 1.3, cae.Z) * CFrame.Angles(0, math.atan2(-j.suelo.LookVector.X, -j.suelo.LookVector.Z) + 0.6, 0) * CFrame.Angles(rad(-13), 0, rad(9))
	e.escudoEn = a
	local t = if donde then 1 else 0
	local sono = donde ~= nil
	Pixel.animar(function(dt, partes, cfs)
		-- él ya no está, volvió a empezar o quedó tan lejos que no se dibuja: no se queda tirado (si vuelve a verse, `armar` lo repone)
		if not copia.Parent or not j.modelo.Parent then
			copia:Destroy()
			return false
		end
		if t < 1.2 then
			t += dt
			local f = tramo(t, 0.05, 0.55)
			local tiembla = sin(t * 30) * math.max(0, 1 - (t - 0.55) / 0.5) * (if f >= 1 then 4 else 0)
			table.insert(partes, copia)
			table.insert(cfs, (de:Lerp(a, f) + V(0, sin(f * math.pi) * 5 - Curva.acelera(f) * 0, 0)) * CFrame.Angles(0, 0, rad(tiembla + sin(f * math.pi) * -35)))
			if f >= 1 and not sono then
				sono = true
				local p = V(a.X, piso + 0.42, a.Z)
				golpazo(p, 9, 0.6, Pixel.ORO)
				sonar("choque", p, 0.8, 1)
			end
		end
		return true
	end)
end
local function quitarEscudo(e: Suyo)
	if e.escudo then
		e.escudo:Destroy()
		e.escudo = nil
	end
	e.escudoEn, e.faltaEscudo = nil, false
end

-- ===== De canales a postura =====
local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo, k, s, t = j.propio, j.k, j.suelo, j.reloj
	local pose, libre = j.pose, j.libre
	local dos = j.fase == 2
	local function sale(c: CFrame): CFrame -- de su piso al mundo
		return s * (CFrame.new(c.Position * k) * c.Rotation)
	end
	local tira = Dibujo.azar:NextUnitVector() * C.tiembla
	local jalon: Vector3 = Marioneta.resorte(j, "golpeado", CERO, 2.6, 0.35, dt) * 80
	local peso: number = Marioneta.resorte(j, "peso", 0, 2.1, 0.5, dt)

	caminar(j, e, C, dt)
	local pieD, pieI = e.pies[1], e.pies[2]

	-- la cadera carga el peso: se recarga sobre el pie que está en el piso, gira con la zancada y baja lo que haga falta
	-- para que las piernas alcancen
	local carga: number = Marioneta.resorte(j, "carga", (if pieD.aire then pieI.lugar.X * 0.3 else 0) + (if pieI.aire then pieD.lugar.X * 0.3 else 0), 1.8, 0.8, dt)
	local ladea: number = Marioneta.resorte(j, "ladea", (pieD.lugar.Y - pieI.lugar.Y) * 1.6, 3, 0.7, dt)
	local cadPos: Vector3 = P_CADERA + C.cadera + V(carga, peso, 0) + tira * 0.3
	local cadR: Vector3 = C.caderaR + V(0, 0, ladea)
	local tope = math.huge
	for _, p in e.pies do
		if p.lugar.Y < 0.6 then
			local dx, dz = p.lugar.X - (cadPos.X + p.x.s * 3), p.lugar.Z - cadPos.Z
			tope = math.min(tope, p.lugar.Y + TOBILLO + math.sqrt(math.max(9.8 * 9.8 - dx * dx - dz * dz, 16)) + 0.875)
		end
	end
	local baja: number = Marioneta.resorte(j, "baja", math.min(0, tope - cadPos.Y), 5, 1, dt)
	local cad = CFrame.new(cadPos + V(0, baja, 0)) * giraV(cadR)
	libre.Cadera = sale(cad)

	local torR: Vector3 = C.torso + V(jalon.X, 0, jalon.Z) * 0.5
	local tor = cad * CFrame.new(P_TORSO - P_CADERA) * giraV(torR)
	libre.Torso = sale(tor)
	local giroTor = tor.Rotation
	local function aCuerpo(p: Vector3): Vector3
		return tor * (p - P_TORSO)
	end

	-- la cabeza sigue al jugador aunque el cuerpo esté girado
	local mira: Vector3, suelta: number = C.mira, C.suelta
	local cuerpo = vuelta(cadR.Y + torR.Y)
	pose.Cabeza = giraV(V(math.clamp(mira.X - (torR.X + cadR.X) * 0.8, -45, 40), math.clamp(mira.Y - cuerpo, -80, 80), 0) * (1 - suelta) + C.cabeza + V(jalon.X, 0, jalon.Z) * 0.8)
	pose.Mirada = CFrame.new(V(math.clamp((mira.Y - cuerpo) / 80, -1, 1) * -0.3, 0, 0) * k)

	-- piernas: de la cadera al tobillo, con la rodilla hacia donde apunta el pie
	local adelante: { [string]: number }, afuera: { [string]: number } = {}, {}
	for _, p in e.pies do
		local x = p.x
		local H = cad * x.cadera
		local A = p.lugar + V(0, TOBILLO, 0)
		local polo = cad.Rotation * V(x.s * 0.12, 0, -1) + CFrame.Angles(0, p.yaw, 0) * FRENTE
		local R, A2 = doblar(H, A, L_MUSLO, L_ESPINILLA, polo)
		libre[x.muslo] = sale(CFrame.new(H) * (mirar(R - H, polo) * x.musloInv))
		libre[x.espinilla] = sale(CFrame.new(R) * (mirar(A2 - R, polo) * x.espinillaInv))
		-- si la pierna no alcanza, el talón se levanta
		libre[x.pie] = sale(CFrame.new(A2) * CFrame.Angles(0, p.yaw, 0) * CFrame.Angles(rad(p.punta - (A2.Y - A.Y) * 9), 0, 0))
		local d = cad.Rotation:Inverse() * (R - H)
		adelante[x.q], afuera[x.q] = deg(math.atan2(-d.Z, -d.Y)), deg(math.atan2(d.X * x.s, -d.Y))
	end

	-- brazo derecho: se dice dónde va el puño y hacia dónde apunta la hoja; el codo sale solo
	local u: Vector3 = giroTor * (C.filoD :: Vector3).Unit
	local F: Vector3 = aCuerpo(C.punoD)
	local h: Vector3 = giroTor * (C.palmaD :: Vector3)
	local firme: number, mundo: number = C.firme, C.mundoD
	if mundo > 0 then -- medido en el piso y no en el cuerpo: para clavar la espada justo ahí y que se quede aunque él jale
		F, u, h = F:Lerp(C.punoM, mundo), u:Lerp((C.filoM :: Vector3).Unit, mundo), h:Lerp(C.palmaM, mundo)
		firme = math.max(firme, mundo)
	end
	-- la espada pesa: su hoja llega tarde y se pasa, salvo cuando el golpe la lleva firme
	local lenta: Vector3 = Marioneta.resorte(j, "hoja", u, 2.6, 0.5, dt)
	if firme > 0 then
		lenta = lenta:Lerp(u, firme)
		Marioneta.fijar(j, "hoja", lenta, j.resortes.hoja.v * (1 - firme))
	end
	u = if lenta.Magnitude > 0.05 then lenta.Unit else u.Unit
	local hondo = (0.5 - (F + u * LARGO_HOJA).Y) * (1 - C.clava)
	if hondo > 0 and not dos then -- la punta no se mete al piso si no la está clavando
		F += V(0, hondo, 0)
	end
	local giroMano = mirar(u, h :: Vector3) * MANO_INV
	local hombro = aCuerpo(DER.hombro)
	local codo, muneca = doblar(hombro, F - giroMano * PUNO_DE_MUNECA, L_BRAZO, L_ANTE, giroTor * C.codoD)
	libre.BrazoD = sale(CFrame.new(hombro) * (mirar(codo - hombro, muneca - codo) * DER.brazoInv))
	libre.AntebrazoD = sale(CFrame.new(codo) * (mirar(muneca - codo, hombro - codo) * DER.anteInv))
	libre.ManoD = sale(CFrame.new(muneca) * giroMano)
	local alzaD = deg(math.atan2(codo.Y - hombro.Y, V(codo.X - hombro.X, 0, codo.Z - hombro.Z).Magnitude))
	F = muneca + giroMano * PUNO_DE_MUNECA

	-- el látigo: cada eslabón se separa, se dobla con su curva, cuelga y llega tarde
	local flojo: number, estira: number = C.flojo, C.estira
	if flojo > 0.01 or estira > 0.01 then
		local medio = F + u * 12
		local vel = (medio - e.antesFilo) / math.max(dt, 1 / 240)
		if vel.Magnitude > 400 then
			vel = CERO
		end
		local ancho, plano = giroMano * ANCHO_HOJA, giroMano * PLANO_HOJA
		local suelto = flojo * (1 - C.tenso)
		local vx, vz = math.clamp(vel:Dot(ancho) * 0.45, -26, 26), math.clamp(vel:Dot(plano) * 0.45, -26, 26)
		local cuelga = 8 * suelto
		for i, n in FILOS do
			local meta = V(-vz * suelto * (0.4 + i * 0.16) - plano.Y * cuelga + C.rizoX, 0, vx * suelto * (0.4 + i * 0.16) + ancho.Y * cuelga + C.rizo * RIZO[i] + sin(t * 2.2 - i * 0.9) * 2.5 * suelto)
			local dobla: Vector3 = Marioneta.resorte(j, n, meta, 3.1 - i * 0.28, 0.42, dt)
			if C.tenso > 0.9 then
				dobla = meta
				Marioneta.fijar(j, n, meta)
			end
			pose[n] = CFrame.new(EJE * (estira * k)) * CFrame.Angles(rad(dobla.X), 0, rad(dobla.Z))
		end
	end
	e.antesFilo = F + u * 12

	-- brazo izquierdo: dónde va la muñeca y cómo gira la mano. El escudo nunca se entierra: si baja de más, se apoya.
	-- la mano del escudo casi no se inclina con el torso: el escudo cuelga a plomo
	local frenteTor = giroTor * FRENTE
	local giroI = mirar(V(frenteTor.X, 0, frenteTor.Z), ARRIBA):Lerp(giroTor, 0.3) * giraV(C.manoI)
	local W: Vector3 = aCuerpo(C.munI)
	if not dos then
		local bajo = 0.12
		for _, o in ORILLAS do
			bajo = math.min(bajo, W.Y + (giroI * o).Y)
		end
		W += V(0, 0.12 - bajo, 0)
	end
	local hombroI = aCuerpo(IZQ.hombro)
	local codoI, munecaI = doblar(hombroI, W, L_BRAZO, L_ANTE, giroTor * C.codoI)
	libre.BrazoI = sale(CFrame.new(hombroI) * (mirar(codoI - hombroI, munecaI - codoI) * IZQ.brazoInv))
	libre.AntebrazoI = sale(CFrame.new(codoI) * (mirar(munecaI - codoI, hombroI - codoI) * IZQ.anteInv))
	libre.ManoI = sale(CFrame.new(munecaI) * giroI)
	local alzaI = deg(math.atan2(codoI.Y - hombroI.Y, V(codoI.X - hombroI.X, 0, codoI.Z - hombroI.Z).Magnitude))

	-- lo que cuelga: capa y faldones con resortes. Sienten hacia dónde va, qué tan rápido gira y cuánto se inclina.
	local arriba, frente = tor.UpVector, giroTor * FRENTE
	frente = if V(frente.X, 0, frente.Z).Magnitude > 0.05 then V(frente.X, 0, frente.Z).Unit else FRENTE
	local inclina = deg(math.atan2(arriba:Dot(frente), arriba.Y))
	local delado = deg(math.atan2(-arriba:Dot(V(-frente.Z, 0, frente.X)), arriba.Y))
	local yawMundo = deg(math.atan2(-s.LookVector.X, -s.LookVector.Z)) + deg(math.atan2(-frente.X, -frente.Z))
	local gira2 = math.clamp(vuelta(yawMundo - e.antesYaw) / math.max(dt, 1 / 240), -900, 900)
	e.antesYaw = yawMundo
	local avanza = s:VectorToObjectSpace(e.vel):Dot(frente)
	for i, n in CAPAS do
		local metaX = (if inclina > 0 then inclina * 0.25 else inclina) - math.clamp(avanza * 1.5, -8, 40) - math.min(math.abs(gira2) * 0.05, 36) + sin(t * 0.9 + i * 0.8) * 1.3
		local metaZ = -delado * 0.8 - math.clamp(gira2 * 0.045, -30, 30) + (i - 3) * (math.abs(gira2) * 0.012 + math.max(0, avanza) * 0.3) + cos(t * 0.7 + i * 1.1) * 0.8
		local cuelga: Vector3 = Marioneta.resorte(j, n, V(math.clamp(metaX, -78, 10), 0, metaZ) + V(jalon.X, 0, jalon.Z), 1.15 + i % 3 * 0.22, 0.36, dt)
		pose[n] = gira(math.min(cuelga.X, 12), 0, cuelga.Z)
	end
	local faldaF: Vector3 = Marioneta.resorte(j, "FaldaF", V(math.max(0, adelante.D, adelante.I) * 0.85 - math.clamp(avanza, 0, 20) * 0.4, 0, -ladea), 2.3, 0.45, dt)
	pose.FaldaF = gira(math.max(faldaF.X, -4), 0, faldaF.Z)
	for _, x in LADOS do
		local f: Vector3 = Marioneta.resorte(j, x.falda, V(adelante[x.q] * 0.6, 0, x.s * math.max(0, afuera[x.q]) * 0.8), 2.3, 0.45, dt)
		pose[x.falda] = gira(f.X, 0, f.Z)
	end

	-- las placas: puertas del pecho, mitades del yelmo y hombreras. Con la armadura reventada flotan separadas.
	local abreP: number, abreY: number, abreH: number = C.pecho, C.yelmo, C.hombros
	for _, x in LADOS do
		local q = x.s
		local flota = if dos then sin(t * 1.3 + q) * 0.16 else 0
		pose[x.peto] = CFrame.new(V(q * 1.5, 0.3 + flota, -1.3) * (abreP * k)) * gira(0, q * -32 * abreP, 0)
		pose[x.yelmo] = CFrame.new(V(q * 2.5, 1 + flota, 0.3) * (abreY * k)) * gira(0, q * -14 * abreY, q * -9 * abreY)
		local alza = math.max(0, (if q == 1 then alzaD else alzaI) + 25) * 0.55 -- la hombrera se levanta con el brazo
		pose[x.hombrera] = CFrame.new(V(q * 2, 0.7 - flota, 0.2) * (abreH * k)) * gira(0, 0, q * (alza - 14 * abreH))
	end

	-- el corazón late
	local late: number = C.late
	local pulso = math.max(0, sin(t * PI2 / (if dos then 0.7 else 1.4))) ^ 6
	local latido = math.max(pulso * 0.6, late)
	pose.Corazon = CFrame.new(0, 0, -latido * 0.3 * k)

	-- brazos de sombra: van detrás del cuerpo, como su sombra que llega tarde
	local fan: number = C.fan
	if dos then
		local ahora = sale(tor)
		local antes = e.sombra
		local som = if antes then CFrame.new(antes.Position:Lerp(ahora.Position, 1 - math.exp(-dt / 0.05))) * antes.Rotation:Lerp(ahora.Rotation, 1 - math.exp(-dt / 0.13)) else ahora
		e.sombra = som
		for _, x in LADOS do
			local q = x.s
			local b: Vector3, a: Vector3, m: Vector3 = C[x.cFanB], C[x.cFanA], C[x.cFanE]
			local flota = V(0, sin(t * 1.1 + q) * 0.4, 0)
			libre[x.fanB] = som * CFrame.new((x.fan - P_TORSO + flota) * k) * gira(b.X + sin(t * 0.9 + q) * 2, b.Y, b.Z + q * sin(t * 0.7) * 2.5)
			pose[x.fanA] = giraV(a)
			pose[x.fanE] = giraV(m)
		end
		-- recién llegado con la pelea empezada: el escudo ya estaba tirado
		-- (el modelo se arma una vez antes de ponerse en el mundo: se espera a que esté)
		if (e.faltaEscudo or (e.escudo ~= nil and e.escudo.Parent == nil)) and j.modelo.Parent then
			e.faltaEscudo, e.escudo = false, nil
			if not (j.gesto and j.gesto.nombre == "fase") then
				tirarEscudo(j, e, e.escudoEn or s * CFrame.new(V(-15, 7.8, -9) * k))
			end
		end
	else
		e.sombra = nil
	end

	-- luces
	local brillo: number, apaga: number = C.brillo, C.apaga
	local function apagar(c: Color3, nivel: number): Color3
		return c:Lerp(CENIZA, math.clamp(apaga - nivel, 0, 1))
	end
	local lento = 0.5 + 0.5 * sin(t * 1.3)
	pintar(e, "corazon", apagar(BRASA:Lerp(BLANCA, math.clamp(latido * 0.8 + brillo * 0.3, 0, 1)), 1))
	pintar(e, "runas", apagar((if dos then VIVA else HONDA:Lerp(BRASA, 0.55 + lento * 0.2)):Lerp(BLANCA, math.clamp(brillo, 0, 1)), 0))
	pintar(e, "ojos", apagar(CLARA:Lerp(BLANCA, math.clamp(brillo * 0.7 + (if dos then 0.25 + pulso * 0.3 else 0), 0, 1)), 0))
	pintar(e, "armadura", apagar(HONDA:Lerp(BRASA, 0.5 + lento * 0.3 + brillo * 0.2), 2))
	if dos then
		local arde = 0.5 + 0.5 * sin(t * 7)
		local brasa: number, fuego: number = C.brasa, C.fuego
		for i = 1, 3 do
			local n = "brasa" .. i
			ver(e, n, 1 - math.clamp(brasa - (i - 1), 0, 1))
			pintar(e, n, apagar(BRASA:Lerp(CLARA, pulso * 0.5 + brillo * 0.4), 3 - i))
		end
		for i = 1, 5 do
			local n = "fuego" .. i
			ver(e, n, 1 - math.clamp(fuego - (i - 1), 0, 1))
			pintar(e, n, apagar(VIVA:Lerp(BLANCA, math.clamp(0.25 + 0.3 * sin(t * 9 - i * 1.3) + brillo * 0.6, 0, 1)), 0))
		end
		ver(e, "sombra", 1 - math.clamp(fan, 0, 1) * 0.8)
		ver(e, "sombraLuz", 1 - math.clamp(fan, 0, 1))
		pintar(e, "sombra", MORADO:Lerp(LILA, math.clamp(fan - 1, 0, 1) + arde * 0.12))
		pintar(e, "sombraLuz", LILA:Lerp(BLANCA, math.clamp(fan - 1, 0, 1)))
	end
end

-- ===== Lo que hace =====
local function pon(C: Canales, n: string, v: any, w: number)
	C[n] = if w >= 1 then v else mezclar(C[n], v, w)
end
local function mas(C: Canales, n: string, v: any)
	C[n] += v
end
local acciones: { [string]: Marioneta.Accion } = {}

-- Ve a alguien: alza la espada, azota el canto del escudo contra el piso y ruge.
acciones.alerta = {
	sigue = 1.1, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local w = claves(t, { { a, 0 }, { a + 0.2, 1 }, { 0.7, 1 }, { 1.1, 0 } })
		local dos = j.fase == 2
		pon(C, "cadera", claves(t, { { a, V(0, 0.2, 0) }, { -0.12, V(0, 0.5, 0.6), "frena" }, { 0, V(0, -2, -1), "cae" }, { 0.2, V(0, -1.3, -0.6), "frena" }, { 0.8, V(0, -0.8, 0) } }), w)
		pon(C, "torso", claves(t, { { a, V(4, 0, 0) }, { -0.12, V(10, 6, 0), "frena" }, { 0, V(-14, -4, 0), "cae" }, { 0.25, V(-17, 0, 0), "frena" }, { 0.75, V(-13, 0, 0) } }), w)
		pon(C, "cabeza", claves(t, { { a, CERO }, { -0.1, V(12, 0, 0) }, { 0.05, V(-6, 0, 0) }, { 0.2, V(16, 0, 0), "frena" }, { 0.7, V(13, 0, 0) } }) + V(0, 0, sin(j.reloj * 38) * 2.5 * tramo(t, 0.15, 0.3) * (1 - tramo(t, 0.6, 0.8))), w)
		pon(C, "punoD", claves(t, { { a, V(13.5, 15, -6) }, { -0.12, V(12.5, 25, -3), "frena" }, { 0.08, V(15.5, 17, -1), "acelera" }, { 0.7, V(16, 16, 0) } }), w)
		pon(C, "filoD", claves(t, { { a, V(0.2, 1, 0) }, { -0.12, V(0.15, 0.95, 0.3) }, { 0.1, V(0.75, 0.6, 0.25) }, { 0.7, V(0.8, 0.5, 0.3) } }), w)
		if not dos then
			pon(C, "munI", claves(t, { { a, V(-11, 13, -7) }, { -0.12, V(-11.5, 16.5, -7.5), "frena" }, { 0, V(-11.5, 10, -8.5), "cae" }, { 0.7, V(-12, 10, -8) } }), w)
		else
			pon(C, "munI", claves(t, { { a, V(-13, 13, -7) }, { 0, V(-15, 17, -3), "frena" }, { 0.7, V(-15.5, 16, -2) } }), w)
		end
		C.brillo = claves(t, { { a, 0 }, { 0, 1, "acelera" }, { 0.6, 0.7 }, { 1.1, 0 } })
		C.tiembla = claves(t, { { 0, 0 }, { 0.08, 0.8 }, { 0.8, 0 } })
		C.late = claves(t, { { 0, 0 }, { 0.1, 1 }, { 0.9, 0 } })
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe)
			local p = if j.fase == 2 then enPiso(j, 0, -4) else enPiso(j, -11.5, -8.6)
			golpazo(p, 12, 0.9, Pixel.BRASA)
			Pixel.cuadros(enPiso(j, 0, 0), 30, Pixel.BRASA, 0.7)
			sonar("acero", p, 0.7, 1)
		end },
		{ t = 0.14, haz = function(j: Jefe)
			sonar("rugido", cabeza(j), 0.5, 1.4)
			Dibujo.sacudir(0.6, cabeza(j))
		end },
	},
}

-- ===== Tajo de media luna ===== : carga la espada baja a su derecha, con la cadera torcida, y barre todo el frente a ras del piso.
local function chispasDeTajo(j: Jefe, g: Gesto)
	local r: number = g.d.largo or 26
	for _, grados in { 55, 15, -25, -60 } do
		local p = j.suelo.Position + j.suelo.Rotation * rumbo(grados) * (r * 0.72) + V(0, 0.6, 0)
		Pixel.cubos(p, 2, Pixel.BRASA, 16, 0.6, 0.5, { hacia = j.suelo.Rotation * rumbo(grados - 70) + V(0, 0.6, 0), abre = 0.5 })
	end
end
acciones.tajo = {
	sigue = 0.95, entra = 0.22, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local lat = g.d.latigo == true
		local w = claves(t, { { a, 0 }, { a + 0.25, 1 }, { 0.5, 1 }, { 0.95, 0 } })
		-- la cadera arranca, el torso la sigue y el brazo llega al final
		local cad = claves(t, { { a, 0 }, { -0.36, -25, "frena" }, { -0.14, -29 }, { 0.01, 30, "acelera" }, { 0.26, 42, "frena" }, { 0.6, 30 } })
		local tor = claves(t, { { a, 0 }, { -0.34, -22, "frena" }, { -0.13, -27 }, { 0.035, 34, "acelera" }, { 0.3, 40, "frena" }, { 0.6, 24 } })
		local fi = claves(t, { { a, 40 }, { -0.32, 86, "frena" }, { -0.13, 92 }, { 0.045, -55, "acelera" }, { 0.3, -82, "frena" }, { 0.6, -70 } })
		-- al cargar la lleva en alto a su derecha, donde se ve; al soltarla baja a ras del piso
		local cae = claves(t, { { a, 0 }, { -0.32, 0.1, "frena" }, { -0.12, 0.15 }, { 0.01, 1, "acelera" }, { 0.08, 1 }, { 0.3, 0.4 }, { 0.6, 0 } })
		local alza = claves(t, { { a, 0 }, { -0.32, 0.9, "frena" }, { -0.12, 0.85 }, { 0.01, 0, "acelera" }, { 0.3, 0.1 }, { 0.6, 0.28 } })
		pon(C, "caderaR", V(claves(t, { { a, 0 }, { -0.14, 2 }, { 0.03, -5 }, { 0.6, -2 } }), cad, 0), w)
		pon(C, "torso", V(claves(t, { { a, 0 }, { -0.14, 3 }, { 0.04, -15, "acelera" }, { 0.3, -11 }, { 0.6, -5 } }), tor, claves(t, { { a, 0 }, { -0.14, -6 }, { 0.05, 7 }, { 0.6, 3 } })), w)
		pon(C, "cadera", claves(t, { { a, CERO }, { -0.3, V(0.8, -1.5, 1.2), "frena" }, { -0.13, V(0.9, -1.7, 1.4) }, { 0.04, V(-0.4, -2.5, -2.6), "acelera" }, { 0.3, V(-0.8, -2.2, -2.2), "frena" }, { 0.6, V(-0.4, -1.4, -1.4) } }), w)
		pon(C, "punoD", V(2 + sin(rad(fi)) * 11.5, 8.6 + alza * 10.5, -1 - cos(rad(fi)) * 11.5), w)
		-- cargada apunta arriba y atrás: asoma sobre el hombro y se lee desde el frente
		pon(C, "filoD", rumbo(fi * 0.75) + V(0, -0.16 * cae + alza * 1.9, 0), w)
		pon(C, "palmaD", V(0, -1, 0), w)
		pon(C, "codoD", V(0.5, 0.2, 0.85), w)
		C.firme = claves(t, { { -0.2, 0 }, { -0.1, 1 }, { 0.12, 1 }, { 0.3, 0 } })
		-- el otro brazo hace contrapeso
		if j.fase == 1 then
			pon(C, "munI", claves(t, { { a, V(-10.5, 12, -6) }, { -0.3, V(-9, 12.5, -8), "frena" }, { -0.13, V(-8.5, 12.5, -8.3) }, { 0.06, V(-13, 12.5, -2), "acelera" }, { 0.6, V(-12.5, 12, -3) } }), w)
			pon(C, "manoI", claves(t, { { a, CERO }, { -0.13, V(0, -12, 0) }, { 0.06, V(0, 38, 0) }, { 0.6, V(0, 25, 0) } }), w)
		else
			pon(C, "munI", claves(t, { { a, V(-11, 13, -7) }, { -0.13, V(-8, 13, -9), "frena" }, { 0.06, V(-15, 14, 1), "acelera" }, { 0.6, V(-14, 13, 0) } }), w)
		end
		-- pie derecho atrás al cargar; con el tajo da el paso al frente
		C.manD = claves(t, { { a, 0 }, { a + 0.1, 1 } })
		C.pieD = claves(t, { { a, CERO }, { a + 0.14, V(0.8, 1.3, 1.6) }, { a + 0.3, V(1.6, 0, 3.4), "acelera" }, { -0.13, V(1.6, 0, 3.4) }, { -0.05, V(1.2, 1.7, -0.6) }, { 0.03, V(0.4, 0, -5.2), "acelera" } })
		C.brillo = claves(t, { { a, 0 }, { -0.12, 0.85 }, { 0, 1 }, { 0.12, 1 }, { 0.6, 0 } })
		C.tiembla = claves(t, { { -0.34, 0 }, { -0.2, 0.22 }, { -0.1, 0 } })
		if lat then -- con el látigo llega más lejos: se estira al soltarlo (tanto como haga falta para alcanzarte) y la punta llega tarde
			local mas = (g.d.largo or 32) / 32
			C.estira = claves(t, { { a, 1.5 }, { -0.13, 1.7 }, { 0.03, 2.9 * mas, "acelera" }, { 0.25, 2.6 * mas }, { 0.6, 1.5 } })
			C.tenso = claves(t, { { -0.13, 0 }, { 0, 0.85 }, { 0.1, 0.85 }, { 0.3, 0 } })
			C.rizo = claves(t, { { a, 1 }, { -0.13, -0.5 }, { 0.05, 0.25 }, { 0.3, 1.6 }, { 0.6, 1 } })
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("raspar", pecho(j), 0.6, 0.8)
		end },
		{ t = -0.5, haz = function(j: Jefe, g: Gesto)
			-- la hoja se enciende mientras carga y llega ardiendo
			local t, toca = 0, 0
			Pixel.animar(function(dt)
				t += dt
				if t >= 0.6 or j.gesto ~= g or not j.modelo.Parent then
					return false
				end
				toca -= dt
				if toca <= 0 then
					toca = 0.07
					local p = punta(j)
					local mango = Marioneta.lugar(j, "Filo1", PUNO)
					for i, f in { 0.9, 0.5 } do
						Vfx.motas("FxLlamarada", CFrame.new(mango:Lerp(p, f)), { n = 1, color = if i == 1 then BRASA else SANGRE, color2 = if i == 1 then CLARA else VIVA, tam = { 4, 6.5, 4 }, vida = { 0.3, 0.45 }, vel = { 1, 5 }, abre = 180, sube = 6, giro = { -25, 25 }, brillo = 2.2, suma = 0.75 })
					end
				end
				return true
			end)
		end },
		{ t = -0.3, haz = function(j: Jefe)
			sonar("acero", punta(j), 0.8, 0.7)
		end },
		{ t = -0.055, haz = function(j: Jefe, g: Gesto)
			local lat = g.d.latigo == true
			local p = j.suelo.Position
			Pixel.barrido({ pos = p, dir = j.suelo.LookVector, angulo = 150, r0 = 7, r1 = g.d.largo or 26, aviso = 0, dura = 0.11, sentido = -1, tono = if lat then "BRASA" else "ORO" })
			sonar("filo", pecho(j), 0.55, 1.4)
			sonar("viento", pecho(j), 0.7, 1)
		end },
		{ t = 0.02, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			chispasDeTajo(j, g)
			pisada(j, e.pies[1], 0.9)
			-- el paso rompe el piso
			local pie = V(e.pies[1].mundo.X, j.suelo.Position.Y + 0.42, e.pies[1].mundo.Z)
			Pixel.losas(pie, 5, 1.8, 1, Pixel.OBSIDIANA, BRASA)
			Vfx.piso("FxGrietas", pie, 2.5, 8, 1.2, BRASA, { entra = 0.08, brillo = 2.4, alfa = { 0, 0, 0.4, 1 } })
			brasas(pie + V(0, 1, 0), 8, 22)
			Dibujo.sacudir(0.7, pecho(j))
			if g.d.latigo then
				sonar("trueno", punta(j), 1.5, 0.8)
			end
		end },
	},
}

-- ===== El revés ===== : sólo con el látigo. Desde donde acabó el tajo lo recoge sobre su hombro izquierdo y lo regresa.
acciones.reves = {
	sigue = 0.8, entra = 0.2, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local w = claves(t, { { a, 0 }, { a + 0.2, 1 }, { 0.45, 1 }, { 0.8, 0 } })
		local cad = claves(t, { { a, 42 }, { -0.3, 48, "frena" }, { -0.12, 50 }, { 0.02, -24, "acelera" }, { 0.26, -36, "frena" }, { 0.6, -20 } })
		local tor = claves(t, { { a, 40 }, { -0.3, 46, "frena" }, { -0.12, 48 }, { 0.04, -30, "acelera" }, { 0.3, -38, "frena" }, { 0.6, -18 } })
		local fi = claves(t, { { a, -82 }, { -0.3, -100, "frena" }, { -0.12, -104 }, { 0.05, 60, "acelera" }, { 0.3, 84, "frena" }, { 0.6, 60 } })
		local cae = claves(t, { { a, 0.4 }, { -0.3, 0.1, "frena" }, { -0.12, 0.1 }, { 0.01, 1, "acelera" }, { 0.1, 1 }, { 0.3, 0.5 }, { 0.6, 0 } })
		pon(C, "caderaR", V(claves(t, { { a, -2 }, { -0.12, 2 }, { 0.03, -5 }, { 0.6, -2 } }), cad, 0), w)
		pon(C, "torso", V(claves(t, { { a, -5 }, { -0.12, 4 }, { 0.04, -15, "acelera" }, { 0.3, -11 }, { 0.6, -5 } }), tor, claves(t, { { a, 3 }, { -0.12, 6 }, { 0.05, -7 }, { 0.6, -3 } })), w)
		pon(C, "cadera", claves(t, { { a, V(-0.4, -1.4, -1.4) }, { -0.12, V(-0.9, -1.7, -1) }, { 0.04, V(0.5, -2.5, -2.4), "acelera" }, { 0.3, V(0.8, -2.2, -2), "frena" }, { 0.6, V(0.3, -1.2, -1) } }), w)
		-- el puño cruza por delante del pecho, nunca a través del cuerpo
		pon(C, "punoD", claves(t, { { a, V(-8.8, 11.2, -4.9) }, { -0.3, V(-6.5, 17.5, -7.8), "frena" }, { -0.12, V(-6, 18, -8) }, { 0.05, V(12, 9, -6.8), "acelera" }, { 0.3, V(13.4, 10, -2.2), "frena" }, { 0.6, V(12, 12, -6) } }), w)
		pon(C, "filoD", rumbo(fi * 0.75) + V(0, -0.16 * cae + (1 - cae) * 0.7, 0), w)
		pon(C, "palmaD", V(0, -1, 0), w)
		pon(C, "codoD", V(0.5, 0.2, 0.85), w)
		C.firme = claves(t, { { -0.2, 0 }, { -0.1, 1 }, { 0.12, 1 }, { 0.3, 0 } })
		pon(C, "munI", claves(t, { { a, V(-14, 13, 0) }, { -0.12, V(-16, 14, 2), "frena" }, { 0.06, V(-9, 13, -9), "acelera" }, { 0.6, V(-11, 12, -7) } }), w)
		C.brillo = claves(t, { { a, 0.2 }, { -0.12, 0.85 }, { 0, 1 }, { 0.12, 1 }, { 0.6, 0 } })
		local mas = (g.d.largo or 32) / 32
		C.estira = claves(t, { { a, 1.5 }, { -0.12, 1.7 }, { 0.03, 2.9 * mas, "acelera" }, { 0.25, 2.6 * mas }, { 0.6, 1.5 } })
		C.tenso = claves(t, { { -0.13, 0 }, { 0, 0.85 }, { 0.1, 0.85 }, { 0.3, 0 } })
		C.rizo = claves(t, { { a, 1.6 }, { -0.13, 2 }, { 0.05, -0.25 }, { 0.3, -1.4 }, { 0.6, 1 } })
	end,
	marcas = {
		{ t = -0.3, haz = function(j: Jefe)
			sonar("cadenas", punta(j), 1.1, 0.7)
		end },
		{ t = -0.055, haz = function(j: Jefe, g: Gesto)
			Pixel.barrido({ pos = j.suelo.Position, dir = j.suelo.LookVector, angulo = 150, r0 = 7, r1 = g.d.largo or 32, aviso = 0, dura = 0.11, sentido = 1, tono = "BRASA" })
			sonar("filo", pecho(j), 0.65, 1.3)
			sonar("viento", pecho(j), 0.8, 1)
		end },
		{ t = 0.02, haz = function(j: Jefe, g: Gesto)
			chispasDeTajo(j, g)
			Dibujo.sacudir(0.6, pecho(j))
			sonar("trueno", punta(j), 1.7, 0.7)
		end },
	},
}

-- ===== Pisotón de grietas ===== : sube la rodilla hasta el pecho, abre los brazos y deja caer todo su peso.
local GRIETAS, HUECOS = { -60, -30, 0, 30, 60 }, { -45, -15, 15, 45 }
acciones.pisoton = {
	sigue = 1, entra = 0.2, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local w = claves(t, { { a, 0 }, { a + 0.22, 1 }, { 0.55, 1 }, { 1, 0 } })
		pon(C, "cadera", claves(t, { { a, CERO }, { -0.28, V(-1.7, 0.4, 0.5), "frena" }, { -0.1, V(-1.8, 0.6, 0.6) }, { 0.015, V(-0.2, -2.9, -1.6), "cae" }, { 0.16, V(-0.2, -2.1, -1.3), "frena" }, { 0.55, V(0, -1.3, -0.8) } }), w)
		pon(C, "caderaR", claves(t, { { a, CERO }, { -0.1, V(5, 6, 3) }, { 0.015, V(-6, -4, 0), "cae" }, { 0.55, V(-3, 0, 0) } }), w)
		pon(C, "torso", claves(t, { { a, CERO }, { -0.28, V(7, 4, -3), "frena" }, { -0.1, V(10, 5, -4) }, { 0.02, V(-21, -3, 0), "cae" }, { 0.2, V(-17, 0, 0), "frena" }, { 0.55, V(-9, 0, 0) } }), w)
		pon(C, "punoD", claves(t, { { a, V(14, 13, -6) }, { -0.28, V(16, 19.5, -2), "frena" }, { -0.1, V(16.3, 20.5, -1.5) }, { 0.03, V(15, 10, -6), "cae" }, { 0.55, V(14.5, 11, -6.5) } }), w)
		pon(C, "filoD", claves(t, { { a, V(0.2, 1, 0) }, { -0.1, V(0.45, 0.85, 0.3) }, { 0.04, V(0.5, 0.75, -0.45) }, { 0.55, V(0.3, 0.95, -0.1) } }), w)
		pon(C, "munI", claves(t, { { a, V(-11, 12, -6.5) }, { -0.28, V(-15, 15, -3.5), "frena" }, { -0.1, V(-15.4, 15.8, -3) }, { 0.03, V(-12, 9.5, -6.5), "cae" }, { 0.55, V(-11, 10.5, -6.5) } }), w)
		pon(C, "manoI", claves(t, { { a, CERO }, { -0.1, V(-10, 30, -8) }, { 0.04, CERO } }), w)
		pon(C, "cabeza", claves(t, { { a, CERO }, { -0.1, V(6, 0, 0) }, { 0.03, V(-14, 0, 0) }, { 0.55, CERO } }), w)
		C.manD = claves(t, { { a, 0 }, { a + 0.08, 1 } })
		C.pieD = claves(t, { { a, CERO }, { -0.3, V(0.5, 6.4, -2.4), "frena" }, { -0.1, V(0.6, 7.1, -2.7) }, { 0, V(0.8, 0, -4.2), "cae" } })
		C.abrePies = 0.35 + w * 0.5
		C.brillo = claves(t, { { a, 0 }, { -0.1, 0.7 }, { 0, 1 }, { 0.5, 0 } })
		C.tiembla = claves(t, { { 0, 0 }, { 0.03, 1 }, { 0.4, 0 } })
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("rugido", cabeza(j), 0.7, 0.7)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			local tramos: number = g.d.tramos or 3
			local p = enPiso(j, ABRE_PIES + 1.2, -3.8)
			Marioneta.empujar(j, "peso", -7)
			golpazo(p, 15, 1.1, Pixel.BRASA)
			Pixel.cuadros(enPiso(j, 0, 0), 20 * 1.5, Pixel.BRASA, 0.5)
			Pixel.cubos(p, 8, Pixel.OBSIDIANA, 26, 0.9, 0.9, { material = Enum.Material.SmoothPlastic, sube = 1.4 })
			e.pies[1].punta = 0
			-- las grietas revientan por tramos, de dentro hacia fuera
			local piso, giro = j.suelo.Position + V(0, 0.5, 0), j.suelo.Rotation
			for _, grados in GRIETAS do
				grieta(piso + giro * rumbo(grados) * 5, piso + giro * rumbo(grados) * (tramos * 8 + 5), 2.2, tramos * 0.1, 1.1)
			end
			esquirlas(p, 5, 7, 1.1)
			for i = 1, tramos do
				Dibujo.espera(i * 0.1, function()
					for _, grados in GRIETAS do
						local q = piso + giro * rumbo(grados) * (i * 8 + 4)
						Pixel.cubos(q, 2, if i % 2 == 0 then Pixel.BRASA else Pixel.OBSIDIANA, 20, 0.8, 0.6, { sube = 1.6, radio = 1.6 })
					end
					sonar("rocas", piso + giro * FRENTE * (i * 8), 0.9 + i * 0.12, 0.7)
					Dibujo.sacudir(0.45, piso)
				end)
			end
			-- el eco: truena otra vez por los huecos, de un jalón
			if g.d.eco then
				Dibujo.espera(g.d.eco, function()
					for _, grados in HUECOS do
						local d = giro * rumbo(grados)
						grieta(piso + d * 8, piso + d * (tramos * 8 + 8), 2.2, 0.16, 0.9)
						for i = 1, tramos, 2 do
							Pixel.cubos(piso + d * (i * 8 + 4), 2, Pixel.OBSIDIANA, 20, 0.8, 0.6, { material = Enum.Material.SmoothPlastic, sube = 1.6, radio = 1.6 })
						end
					end
					sonar("rocas", piso, 0.75, 1)
					Dibujo.sacudir(0.5, piso)
				end)
			end
		end },
	},
}

-- ===== Juicio de obsidiana ===== : alza la espada con la hoja hacia abajo, la clava y brota una cruz de picos. La espada se
-- le atora: se abre el pecho y jala hasta que la saca. Con el látigo, tuerce la hoja clavada y sale otra cruz, en equis.
acciones.juicio = {
	sigue = 3.3, entra = 0.25, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local at: number = g.d.atorada or 1.7
		local doble = g.d.doble == true
		local w = claves(t, { { a, 0 }, { a + 0.3, 1 }, { at + 0.25, 1 }, { at + 0.7, 0 } })
		local q = j.suelo:PointToObjectSpace(g.d.punto or (j.suelo * V(5, 0, -11))) / j.k
		q = V(q.X, 0, q.Z)
		-- jala tres veces (cuatro si es doble); a la última sale
		local jala, tirones = 0, if doble then 4 else 3
		for i = 1, tirones do
			local cuando = 0.3 + (at - 0.45) * (i - 1) / (tirones - 1)
			jala = math.max(jala, claves(t, { { cuando - 0.16, 0 }, { cuando, 1, "frena" }, { cuando + 0.2, 0.15, "suave" }, { cuando + 0.3, 0 } }))
		end
		local libre = tramo(t, at, at + 0.22)
		local clava = claves(t, { { -0.12, 0 }, { -0.02, 1 }, { at, 1 }, { at + 0.18, 0 } })
		local tuerce = if doble then claves(t, { { 0.62, 0 }, { 0.8, 1, "acelera" } }) else 0
		local filo = V(0.07 + jala * 0.03, -0.965, -0.25 + jala * 0.1)
		pon(C, "cadera", claves(t, { { a, CERO }, { -0.34, V(0, 0.7, 1), "frena" }, { -0.13, V(0, 0.9, 1.2) }, { 0, V(1.2, -3.2, -3.4), "cae" }, { 0.15, V(1.2, -2.8, -3.2) } }) + V(0, 1.6, 4.4) * jala + V(0, 2, 5) * libre, w)
		pon(C, "caderaR", V(claves(t, { { a, 0 }, { -0.13, 4 }, { 0, -8, "cae" } }) + jala * 7, claves(t, { { a, 0 }, { 0, -12 } }), 0), w)
		pon(C, "torso", V(claves(t, { { a, 0 }, { -0.34, 12, "frena" }, { -0.13, 15 }, { 0, -27, "cae" }, { 0.15, -23 } }) + jala * 19 + libre * 24, claves(t, { { a, 0 }, { -0.13, -8 }, { 0, -16, "cae" } }) + sin(j.reloj * 31) * jala * 1.5, 0), w)
		pon(C, "punoD", claves(t, { { a, V(13, 14, -7) }, { -0.34, V(9.5, 27.2, -4.5), "frena" }, { -0.13, V(9.3, 27.8, -4.2) } }), w)
		pon(C, "filoD", claves(t, { { a, V(0.2, 0.9, -0.3) }, { a + 0.3, V(0.1, 0.1, -1) }, { -0.34, V(-0.03, -0.97, -0.24), "frena" } }), w)
		pon(C, "palmaD", V(0, 0.25, -1), w)
		pon(C, "codoD", V(0.8, 0.1, 0.5), w)
		C.mundoD = clava
		C.clava = clava
		C.punoM = q - filo.Unit * (LARGO_HOJA - 3.4 + jala * 0.9 + libre * 5) + V(0, libre * 6, 0)
		C.filoM = filo
		C.palmaM = CFrame.Angles(0, rad(tuerce * 45), 0) * V(0, 0.25, -1)
		C.firme = claves(t, { { -0.3, 0 }, { -0.15, 1 }, { at + 0.2, 1 }, { at + 0.5, 0 } })
		if j.fase == 1 then
			pon(C, "munI", claves(t, { { a, V(-11, 12, -6.5) }, { -0.34, V(-15.5, 13.5, -1), "frena" }, { 0, V(-14.5, 11, -3), "cae" } }) + V(0, 1.5, 1) * jala, w)
			pon(C, "manoI", claves(t, { { a, CERO }, { -0.34, V(0, 48, -6), "frena" }, { 0, V(0, 40, 0) } }), w)
		else
			pon(C, "munI", claves(t, { { a, V(-12, 13, -7) }, { -0.34, V(-13, 24, -5), "frena" }, { 0, V(-6, 14, -11), "cae" } }) + V(-2, 1.5, 2) * jala, w)
		end
		pon(C, "cabeza", V(claves(t, { { a, 0 }, { -0.13, 8 }, { 0, -10 }, { 0.3, 0 } }) - jala * 12, 0, sin(j.reloj * 27) * jala * 2), w)
		C.manD, C.manI = claves(t, { { a, 0 }, { a + 0.1, 1 } }), claves(t, { { a, 0 }, { a + 0.1, 1 } })
		C.pieD = claves(t, { { a, CERO }, { -0.12, CERO }, { -0.06, V(0.5, 1.4, -2) }, { 0, V(0.8, 0, -4.4), "acelera" }, { at, V(0.8, 0, -4.4) }, { at + 0.12, V(0.6, 1.3, -1.5) }, { at + 0.25, V(0.4, 0, 1.5) } })
		C.pieI = claves(t, { { a, CERO }, { 0.1, V(-0.6, 0, 1.2) } })
		-- atorado: las puertas del pecho se abren y el corazón queda a la vista
		if j.fase == 1 then
			C.pecho = claves(t, { { 0.05, 0 }, { 0.22, 1.15, "frena" }, { 0.4, 1 }, { at - 0.05, 1 }, { at + 0.2, 0 } })
		end
		C.late = claves(t, { { 0, 0 }, { 0.2, 0.6 }, { at, 0.6 }, { at + 0.3, 0 } }) * (0.5 + 0.5 * sin(j.reloj * 15))
		C.brillo = claves(t, { { a, 0 }, { -0.13, 1 }, { 0.1, 1 }, { 0.5, 0.25 }, { at, 0.2 }, { at + 0.4, 0 } }) + (if doble then claves(t, { { 0.55, 0 }, { 0.8, 1 }, { 1.2, 0 } }) else 0)
		C.tiembla = claves(t, { { -0.34, 0 }, { -0.2, 0.2 }, { -0.1, 0 }, { 0, 0.9 }, { 0.3, 0 } }) + jala * 0.3
		if j.fase == 2 then -- los eslabones se traban: por un momento vuelve a ser espada
			local traba = claves(t, { { a, 0 }, { a + 0.35, 1 }, { at + 0.1, 1 }, { at + 0.6, 0 } })
			C.flojo, C.estira, C.rizo = 1 - traba, 1.5 - traba * 1.3, C.rizo * (1 - traba)
			C.tenso = traba
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar(if j.fase == 2 then "cadenas" else "acero", pecho(j), 0.8, 1)
		end },
		{ t = -0.36, haz = function(j: Jefe)
			sonar("zumbido", punta(j), 0.7, 0.9)
			Pixel.destello(punta(j), 7, Pixel.BRASA, 0.3)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			local p: Vector3 = g.d.punto or enPiso(j, 7, -16)
			local piso = j.suelo.Position.Y
			golpazo(V(p.X, piso + 0.42, p.Z), 14, 1.2, Pixel.BRASA)
			Cine.impacto(p, BRASA)
			-- una hoja de luz gigante cae con la espada
			local pie = V(p.X, piso + 0.5, p.Z)
			Vfx.raya("FxCintaLlama", pie + V(0, 46, 0), pie, 9, SANGRE, 0.3, { entra = 0.05, queda = 0.08, veces = 2, corre = 3, brillo = 1.8, suma = 0.7, color2 = HONDA })
			Vfx.raya("FxCintaHaz", pie + V(0, 46, 0), pie, 3, CLARA, 0.22, { entra = 0.05, queda = 0.06, veces = 2, corre = 5, brillo = 2.6 })
			if g.d.dir then -- y el piso se abre por los cuatro brazos antes de que asomen los picos
				local dir: Vector3 = g.d.dir
				local der = V(-dir.Z, 0, dir.X)
				for _, x in { { dir, g.d.frente }, { -dir, g.d.atras }, { der, g.d.lados }, { -der, g.d.lados } } :: { { any } } do
					grieta(pie, pie + x[1] * (x[2] or 20), 2.4, 0.09, 0.8)
				end
			end
			sonar("hielo", p, 0.6, 1.2)
			if g.d.dir then
				brotar(e, cruzDe(g, 0, false), p, piso, g.d.duran or 6)
				for _, q in cruzDe(g, 0, false) do
					if Dibujo.azar:NextNumber() < 0.3 then
						Pixel.cubos(V(q.X, piso + 1, q.Z), 1, Pixel.OBSIDIANA, 22, 0.8, 0.8, { material = Enum.Material.SmoothPlastic, sube = 1.5 })
					end
				end
			end
		end },
		{ t = 0.8, haz = function(j: Jefe, g: Gesto)
			if g.d.doble and g.d.dir then
				local e: Suyo = j.propio
				local p: Vector3 = g.d.punto
				local piso = j.suelo.Position.Y
				golpazo(V(p.X, piso + 0.42, p.Z), 12, 1, Pixel.BRASA)
				sonar("hielo", p, 0.75, 1.2)
				local pie = V(p.X, piso + 0.5, p.Z)
				local dir: Vector3 = CFrame.Angles(0, -rad(45), 0) * (g.d.dir :: Vector3)
				local der = V(-dir.Z, 0, dir.X)
				for _, d in { dir, -dir, der, -der } do
					grieta(pie, pie + d * (g.d.lados or 20), 2.4, 0.09, 0.8)
				end
				Vfx.rayos(pie + V(0, 3, 0), 3, 11, VIVA, 0.26)
				brotar(e, cruzDe(g, 45, true), p, piso, (g.d.duran or 6) - 0.8)
			end
		end },
	},
}

-- El remate del ariete no puede ir en las marcas: su momento depende de cuánto corrió.
local function remate(j: Jefe)
	local p = enPiso(j, -3, -14.5)
	golpazo(p, 13, 1, Pixel.ORO)
	Pixel.cuadros(p, 22, Pixel.ORO, 0.5)
	sonar("choque", p, 0.7, 1.1)
end

-- ===== Ariete del escudo ===== : se agazapa tras el escudo, rasca el piso como toro y corre de verdad. Al final remata con el
-- canto del escudo... o se estrella contra un pico que él mismo dejó.
acciones.ariete = {
	sigue = 1.95, entra = 0.25, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local c: number = g.d.corre or 0.7
		local w = claves(t, { { a, 0 }, { a + 0.3, 1 }, { c + 0.5, 1 }, { c + 1, 0 } })
		local frena = claves(t, { { c - 0.05, 0 }, { c + 0.12, 1, "frena" }, { c + 0.25, 0 } })
		local remata = claves(t, { { c, 0 }, { c + 0.14, 1, "frena" }, { c + 0.25, -1, "cae" }, { c + 0.6, -0.6 } })
		pon(C, "cadera", claves(t, { { a, CERO }, { -0.25, V(0, -2.3, 1.4), "frena" }, { -0.08, V(0, -2.5, 1.6) }, { 0.06, V(0, -2.2, -2.2), "acelera" }, { c, V(0, -2.2, -2) } }) + V(0, 0.6, 3) * frena + V(0, -0.8, -1.5) * math.max(0, -remata), w)
		pon(C, "caderaR", V(claves(t, { { a, 0 }, { -0.1, -6 }, { 0.06, -14 }, { c, -12 } }) + frena * 14, 0, 0), w)
		pon(C, "torso", V(claves(t, { { a, 0 }, { -0.25, -17, "frena" }, { -0.08, -19 }, { 0.06, -26, "acelera" }, { c, -24 } }) + frena * 30 + math.max(0, -remata) * -10, claves(t, { { a, 0 }, { -0.25, 14 }, { c, 12 }, { c + 0.3, 0 } }), 0), w)
		-- el escudo por delante, al centro
		pon(C, "munI", claves(t, { { a, V(-10, 12, -7) }, { -0.25, V(-2.2, 13.2, -9.6), "frena" }, { c, V(-2.2, 13.2, -10) } }) + V(0, 5.5, 0.5) * math.max(0, remata) + V(0, -3, -3.5) * math.max(0, -remata), w)
		pon(C, "manoI", V(math.max(0, remata) * 22 + math.max(0, -remata) * -8, claves(t, { { a, 0 }, { -0.25, -14 } }), 0), w)
		pon(C, "codoI", V(-0.9, -0.3, 0.2), w)
		pon(C, "punoD", claves(t, { { a, V(14, 11, -5) }, { -0.25, V(14.5, 11.5, 3.5), "frena" }, { c, V(14.5, 12, 4) }, { c + 0.3, V(15, 11, 0) } }), w)
		pon(C, "filoD", claves(t, { { a, V(0.2, 0.9, 0) }, { -0.25, V(0.3, 0.1, 0.95), "frena" }, { c, V(0.3, 0.2, 0.93) }, { c + 0.3, V(0.5, 0.6, 0.5) } }), w)
		pon(C, "palmaD", V(0, -1, 0.2), w)
		pon(C, "cabeza", V(claves(t, { { a, 0 }, { -0.25, 10 }, { c, 14 }, { c + 0.3, 0 } }), 0, 0), w)
		-- rasca el piso dos veces con el pie derecho
		local rasca = math.max(claves(t, { { a + 0.2, 0 }, { a + 0.3, 1 }, { a + 0.46, 0, "acelera" } }), claves(t, { { a + 0.5, 0 }, { a + 0.6, 1 }, { a + 0.76, 0, "acelera" } }))
		C.manD = claves(t, { { a, 0 }, { a + 0.15, 1 }, { -0.12, 1 }, { -0.1, 0 } })
		C.pieD = V(0, sin(rasca * math.pi) * 0.9, 1 - rasca * 3.2 + 2.2)
		C.brillo = claves(t, { { a, 0 }, { -0.1, 0.8 }, { c, 0.6 }, { c + 0.5, 0 } })
		C.tiembla = claves(t, { { -0.3, 0 }, { -0.12, 0.2 }, { 0, 0 } })
		if t > -0.05 and t < c then
			local e: Suyo = j.propio
			local aqui = j.suelo.Position + j.suelo.LookVector * 5
			for _, b in e.picos do
				if not b.roto and not b.avisa and (V(b.pos.X, aqui.Y, b.pos.Z) - aqui).Magnitude < 6.5 then
					b.roto = true
					for _, p in b.partes do
						p:Destroy()
					end
					Pixel.cubos(b.pos + V(0, 2, 0), 4, Pixel.OBSIDIANA, 26, 1, 0.8, { material = Enum.Material.SmoothPlastic, hacia = j.suelo.LookVector + V(0, 0.8, 0), abre = 0.7 })
					sonar("hielo", b.pos, 0.9, 0.7)
				end
			end
		end
		if t > 0 and t < c then -- el frente de choque: una cuña delante del escudo y el piso arado a los lados
			if t >= (g.d.surco or 0) then
				g.d.surco = t + 0.1
				local frente, der = j.suelo.LookVector, j.suelo.RightVector
				local proa = j.suelo.Position + frente * 9 * j.k + V(0, 3, 0)
				for _, s in { -1, 1 } do
					local cola = proa - frente * 12 * j.k + der * s * 8 * j.k
					Vfx.raya("FxCintaViento", proa, cola, 3.4, CLARA, 0.16, { entra = 0.04, queda = 0.05, brillo = 2, color2 = VIVA })
					Vfx.raya("FxCintaLlama", proa - V(0, 2.4, 0), cola - V(0, 2.4, 0), 1.8, BRASA, 0.5, { entra = 0.04, queda = 0.2, brillo = 1.8, suma = 0.6, color2 = HONDA })
				end
				for _, s in { -1, 1 } do
					local lado = proa + der * s * 5 * j.k - V(0, 2.4, 0)
					Vfx.rachas(lado, (der * s - frente * 0.7 + V(0, 0.5, 0)).Unit, 3, 2.6, 40, 20, CLARA)
					Pixel.cubos(lado, 1, Pixel.OBSIDIANA, 20, 0.9, 0.7, { material = Enum.Material.SmoothPlastic, hacia = (der * s + V(0, 0.9, 0)).Unit, abre = 0.3 })
					Pixel.polvo(lado, 1, 1.8, 10)
				end
			end
		end
		if t >= c + 0.25 and not g.d.remato then
			g.d.remato = true
			remate(j)
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			sonar("acero", pecho(j), 0.6, 1)
			sonar("leon", cabeza(j), 0.6, 0.8)
			local pico = g.d.pico
			local b = if typeof(pico) == "Vector3" then picoEn(e, pico) else nil
			if b then
				b.avisa = true
				Pixel.destello(b.pos + V(0, b.alto * 0.6, 0), 9, Pixel.ORO, 0.5)
				sonar("chasquido", b.pos, 1.4, 1.2)
			end
		end },
		{ t = -0.72, haz = function(j: Jefe)
			local p = enPiso(j, ABRE_PIES, 3)
			Pixel.polvo(p, 6, 1.5, 12)
			sonar("raspar", p, 0.8, 0.8)
		end },
		{ t = -0.42, haz = function(j: Jefe)
			local p = enPiso(j, ABRE_PIES, 3)
			Pixel.polvo(p, 6, 1.5, 12)
			sonar("raspar", p, 0.85, 0.8)
		end },
		{ t = 0, haz = function(j: Jefe)
			sonar("propulsor", pecho(j), 0.6, 0.9)
			sonar("viento", pecho(j), 0.6, 1.2)
		end },
	},
}

-- Se estrelló con su propio pico: lo rompe, sale rebotado y cae de rodillas con el pecho abierto.
acciones.choque = {
	sigue = 3.15, entra = 0.06, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dura: number = g.d.dura or 2.5
		local w = claves(t, { { -0.05, 0 }, { 0.02, 1 }, { dura + 0.15, 1 }, { dura + 0.65, 0 } })
		local mareo = claves(t, { { 0.5, 0 }, { 0.9, 1 }, { dura - 0.2, 1 }, { dura + 0.2, 0 } })
		local r = j.reloj
		if t < 0 then -- todavía viene corriendo: sigue en la postura del ariete
			acciones.ariete.poner(j, C, 0.3, 1, g)
		end
		pon(C, "cadera", claves(t, { { 0, V(0, -2.2, -2) }, { 0.16, V(0, 0.3, 5), "frena" }, { 0.5, V(0.4, -2, 4), "suave" }, { 0.85, V(0.6, -5.6, 2.6), "acelera" }, { dura, V(0.6, -5.4, 2.4) }, { dura + 0.5, V(0, -1, 0) } }) + V(sin(r * 2.1) * 0.5, 0, 0) * mareo, w)
		pon(C, "caderaR", claves(t, { { 0, V(-12, 0, 0) }, { 0.16, V(14, 0, 0), "frena" }, { 0.85, V(-4, 6, 0) }, { dura, V(-4, 6, 0) } }), w)
		pon(C, "torso", claves(t, { { 0, V(-24, 12, 0) }, { 0.14, V(30, -8, 6), "frena" }, { 0.5, V(12, 4, -4), "suave" }, { 0.9, V(-24, 0, 0), "acelera" }, { dura, V(-22, 0, 0) }, { dura + 0.5, V(-4, 0, 0) } }) + V(sin(r * 2.9) * 3, sin(r * 1.7) * 5, cos(r * 2.3) * 4) * mareo, w)
		pon(C, "cabeza", claves(t, { { 0, V(14, 0, 0) }, { 0.12, V(34, 0, 10), "frena" }, { 0.5, V(10, 0, -8) }, { 0.9, V(-20, 0, 0) } }) + V(sin(r * 3.3) * 7, cos(r * 2.6) * 12, sin(r * 2.2) * 10) * mareo, w)
		C.suelta = w
		pon(C, "munI", claves(t, { { 0, V(-2.2, 13.2, -10) }, { 0.14, V(-15, 19, 3), "frena" }, { 0.5, V(-16, 13, 1) }, { 0.9, V(-14.5, 10, -3), "acelera" }, { dura, V(-14.5, 10, -3) } }), w)
		pon(C, "manoI", claves(t, { { 0, V(0, -14, 0) }, { 0.14, V(-30, 70, 20), "frena" }, { 0.9, V(0, 58, 6) }, { dura, V(0, 58, 6) } }), w)
		pon(C, "punoD", claves(t, { { 0, V(14.5, 12, 4) }, { 0.14, V(16, 19, 2), "frena" }, { 0.9, V(15.5, 10.5, -3), "acelera" }, { dura, V(15.5, 10.5, -3) } }), w)
		pon(C, "filoD", claves(t, { { 0, V(0.3, 0.2, 0.93) }, { 0.14, V(0.6, 0.7, 0.3) }, { 0.9, V(0.5, -0.36, -0.8), "acelera" }, { dura, V(0.5, -0.36, -0.8) }, { dura + 0.4, V(0.3, 0.9, -0.2) } }), w)
		pon(C, "palmaD", V(0, -1, 0.2), w)
		C.manD, C.manI = tramo(t, 0, 0.05), tramo(t, 0, 0.05)
		C.pieI = claves(t, { { 0, CERO }, { 0.1, V(-0.5, 1.6, 2.5) }, { 0.22, V(-0.8, 0, 6), "acelera" }, { dura + 0.1, V(-0.8, 0, 6) }, { dura + 0.3, V(-0.4, 1.2, 2) }, { dura + 0.45, CERO, "acelera" } })
		C.pieD = claves(t, { { 0.2, CERO }, { 0.32, V(0.5, 1.6, 2) }, { 0.45, V(1, 0, 3), "acelera" } })
		C.pecho = claves(t, { { 0, 0 }, { 0.12, 1.3, "frena" }, { 0.35, 1 }, { dura - 0.1, 1 }, { dura + 0.25, 0 } })
		C.late = (0.4 + 0.6 * sin(r * 13)) * tramo(t, 0.1, 0.4) * (1 - tramo(t, dura, dura + 0.3))
		C.tiembla = claves(t, { { 0, 1.4 }, { 0.4, 0 } })
		C.apaga = mareo * 0.5
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			local donde: Vector3 = if typeof(g.d.pico) == "Vector3" then g.d.pico else enPiso(j, 0, -12)
			local b = picoEn(e, donde)
			if b then
				b.roto = true
				for _, p in b.partes do
					p:Destroy()
				end
			end
			local p = V(donde.X, j.suelo.Position.Y + 3, donde.Z)
			Cine.impacto(p, C3("#FFD24A"))
			Pixel.destello(p, 22, Pixel.ORO, 0.4)
			Pixel.impacto(p - V(0, 2.5, 0), 16, Pixel.ORO, Pixel.OBSIDIANA)
			Pixel.cubos(p, 16, Pixel.OBSIDIANA, 40, 1.4, 1.3, { material = Enum.Material.SmoothPlastic, hacia = j.suelo.LookVector + V(0, 0.7, 0), abre = 0.8 })
			Pixel.cubos(p, 10, Pixel.BRASA, 34, 0.8, 0.9)
			Pixel.polvo(p - V(0, 2.5, 0), 14, 3, 30)
			esquirlas(p, 9, 11, 1.5)
			Vfx.rayos(p, 4, 15, CLARA, 0.28)
			Vfx.piso("FxGrietas", p, 5, 15, 1.6, VIVA, { entra = 0.08, brillo = 2.4, alfa = { 0, 0, 0.4, 1 } })
			sonar("choque", p, 0.55, 1.6)
			sonar("rocas", p, 0.7, 1.3)
			sonar("hielo", p, 0.5, 1.2)
			Dibujo.sacudir(1.5, p)
		end },
		{ t = 0.85, haz = function(j: Jefe)
			local p = enPiso(j, 2, 2)
			Pixel.polvo(p, 10, 2.4, 16)
			sonar("golpazo", p, 0.7, 1)
			sonar("huesos", cabeza(j), 0.6, 0.9)
			Dibujo.sacudir(0.6, p)
		end },
	},
}
-- estrellitas mientras sigue mareado
for i = 1, 4 do
	table.insert(acciones.choque.marcas :: { Marioneta.Marca }, { t = 0.45 + i * 0.45, haz = function(j: Jefe)
		Pixel.cubos(cabeza(j) + V(0, 3.5, 0), 3, Pixel.ORO, 9, 0.5, 0.7, { sube = 0.6, cae = 6 })
	end })
end

-- ===== Látigo en círculo ===== : se agazapa de lado con el látigo tendido a su espalda y da una vuelta entera a ras del piso.
-- Luego lo recoge de un jalón y se le enreda.
acciones.circulo = {
	sigue = 2.7, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local vu: number, re: number, en: number = g.d.vuelta or 0.56, g.d.recoge or 0.5, g.d.enredado or 1.2
		local fin = vu + re
		local w = claves(t, { { a, 0 }, { a + 0.3, 1 }, { fin + en, 1 }, { fin + en + 0.4, 0 } })
		-- de espaldas con el brazo tendido: al girar, el látigo pasa por su derecha, el frente y su izquierda
		local giro = claves(t, { { a, 0 }, { -0.3, -86, "frena" }, { -0.03, -90 }, { vu, 270, "lineal" }, { fin, 360, "frena" } })
		local lucha = sin((t - fin) * 9) * tramo(t, fin + 0.1, fin + 0.3) * (1 - tramo(t, fin + en - 0.25, fin + en))
		pon(C, "caderaR", V(-4, vuelta(giro * 0.62), 0), w)
		pon(C, "torso", V(claves(t, { { a, 0 }, { -0.3, -12 }, { vu, -10 }, { fin, -18 }, { fin + en, -6 } }), vuelta(giro * 0.38) + lucha * 22, claves(t, { { a, 0 }, { -0.3, -17, "frena" }, { vu, -15 }, { fin, 0 } }) + lucha * 6), w)
		pon(C, "cadera", claves(t, { { a, CERO }, { -0.3, V(0, -3.6, 0), "frena" }, { vu, V(0, -3.4, 0) }, { fin, V(0, -1.6, 0) }, { fin + 0.2, V(0, -2.6, 0) }, { fin + en, V(0, -2, 0) } }), w)
		C.suelta = claves(t, { { -0.1, 0 }, { 0, 1 }, { vu, 1 }, { fin, 0.4 }, { fin + en, 0.3 }, { fin + en + 0.3, 0 } })
		pon(C, "cabeza", V(lucha * 6, lucha * -20, lucha * 9), w)
		-- el brazo va medido en el piso: la vuelta es exacta
		local az = 90 - giro
		local lejos = claves(t, { { a, 12 }, { -0.3, 15.5, "frena" }, { vu, 15.5 }, { fin, 7, "acelera" } })
		local alto = claves(t, { { a, 9 }, { -0.3, 4.6, "frena" }, { vu, 4.6 }, { fin, 12.5 }, { fin + en, 12 } })
		local mundo = claves(t, { { a, 0 }, { a + 0.3, 1 }, { fin, 1 }, { fin + 0.25, 0 } })
		C.mundoD, C.firme = mundo, mundo
		C.punoM = rumbo(az + 8) * lejos + V(0, alto, 0)
		C.filoM = rumbo(az) + V(0, claves(t, { { a, 0.3 }, { -0.3, -0.02 }, { vu, -0.02 }, { fin, 0.5 } }), 0)
		C.palmaM = V(0, -1, 0)
		pon(C, "punoD", V(8 + lucha * 2, 15, -8), w)
		pon(C, "filoD", V(-0.5, 0.5, -0.7), w)
		pon(C, "munI", claves(t, { { a, V(-12, 12, -7) }, { -0.3, V(-12.5, 9.5, -7.5), "frena" }, { vu, V(-14, 12, -4) }, { fin, V(-9, 14, -8) }, { fin + en, V(-11 + lucha * 2, 14, -8) } }), w)
		C.estira = claves(t, { { a, 1.5 }, { -0.3, 2.9, "frena" }, { vu, 2.9 }, { fin, 0.9, "acelera" }, { fin + en - 0.2, 0.9 }, { fin + en + 0.2, 1.5 } })
		C.tenso = claves(t, { { a, 0 }, { -0.4, 1 }, { vu, 1 }, { fin + en - 0.2, 1 }, { fin + en + 0.1, 0 } })
		-- en la vuelta va casi recto, con la punta atrasada; al recogerlo se enrosca
		C.rizo = claves(t, { { a, 1 }, { -0.4, 0 }, { fin, 0 }, { fin + en + 0.2, 1 } })
		local enrosca = claves(t, { { a, 0 }, { -0.03, -0.5 }, { 0.08, -3 }, { vu, -3 }, { vu + 0.12, -30, "acelera" }, { fin, -62, "frena" }, { fin + en - 0.2, -58 + lucha * 5 }, { fin + en + 0.15, 0 } })
		C.rizoX = enrosca
		-- los pies giran con él
		local pies = vuelta(giro * 0.62)
		local salto = if t > -0.02 and t < vu then 1 else 0
		for i, x in LADOS do
			local casa = V(x.s * (ABRE_PIES + 0.8), 0, 0.375)
			local lugar = CFrame.Angles(0, rad(pies), 0) * casa - casa
			local alza = math.max(0, sin(rad(giro) * 2 + i * math.pi)) * (0.6 + salto * 0.9) * (if t > a + 0.1 and t < fin then 1 else 0)
			C[x.cPie], C[x.cYaw], C[x.cMan] = lugar + V(0, alza, 0), pies, claves(t, { { a, 0 }, { a + 0.12, 1 } })
		end
		C.abrePies = 0.35 + w * 0.8
		C.brillo = claves(t, { { a, 0 }, { -0.1, 1 }, { vu, 1 }, { fin + 0.1, 0.7 }, { fin + 0.5, 0 } })
		C.tiembla = claves(t, { { -0.4, 0 }, { -0.15, 0.25 }, { 0, 0 } }) + math.abs(lucha) * 0.25
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("cadenas", pecho(j), 0.7, 1.1)
		end },
		{ t = -0.35, haz = function(j: Jefe)
			sonar("zumbido", pecho(j), 0.6, 1)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = j.suelo.Position
			Pixel.barrido({ pos = p, dir = j.suelo.LookVector, angulo = 360, r0 = 10, r1 = 32, aviso = 0, dura = g.d.vuelta or 0.56, sentido = -1, tono = "BRASA" })
			-- el anillo de llamas crece con la vuelta, y los eslabones al rojo dejan su reguero
			local vu: number = g.d.vuelta or 0.56
			local k = 32 / 13.4
			Vfx.brota("AnilloFuego", CFrame.new(p.X, p.Y, p.Z), V(k, 0.55, k), { entra = vu, queda = 0.25, calor = 0.1, ardor = VIVA, sale = "apaga", desde = V(0.3, 0.4, 0.3) })
			Vfx.piso("FxAro", p, 9, 32, vu + 0.15, SANGRE, { brillo = 1.9 })
			Vfx.motas("FxCuadritos", CFrame.new(p + V(0, 1.5, 0)), { cada = 40, dura = vu, color = BRASA, color2 = CLARA, area = V(50, 0.5, 50), tam = { 1.6, 1.2, 0.2 }, vida = { 0.4, 0.8 }, vel = { 8, 22 }, abre = 40, cae = 40, giro = { 0, 360 }, brillo = 2.6, suma = 0.95 })
			sonar("viento", p, 0.5, 1.5)
			sonar("propulsor", p, 0.9, 1)
		end },
		{ t = 0.28, haz = function(j: Jefe)
			sonar("trueno", punta(j), 1.4, 0.9)
			Dibujo.sacudir(0.6, j.suelo.Position)
		end },
		{ t = 0.95, haz = function(j: Jefe)
			local p = enPiso(j, 0, 0)
			Pixel.onda(p, 2, 14, 46, Pixel.BRASA)
			sonar("chasquido", p, 0.6, 1.4)
		end },
		{ t = 1.06, haz = function(j: Jefe)
			local p = enPiso(j, 0, 0)
			Pixel.cuadros(p, 28, Pixel.BRASA, 0.5)
			Pixel.cubos(pecho(j), 12, Pixel.BRASA, 26, 0.8, 0.8)
			sonar("explosion", p, 1.3, 0.8)
			sonar("cadenas", p, 0.9, 1.2)
			Dibujo.sacudir(0.8, p)
		end },
	},
}

-- ===== Tijera espectral ===== : señala y sus brazos de sombra cortan allá, lejos. El cuerpo sigue en lo suyo.
acciones.tijera = {
	sigue = 0.1, entra = 0.15, sale = 0.5, convive = true,
	poner = function(_: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local w = claves(t, { { a, 0 }, { a + 0.15, 1 }, { a + 0.35, 1 }, { a + 0.7, 0 } })
		pon(C, "munI", V(-9, 20, -9), w)
		pon(C, "manoI", V(-50, 0, 0), w)
		mas(C, "cabeza", V(-6, 0, 8) * w)
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			local otra: number = g.d.otra or 0.5
			e.tijera = { inicio = j.reloj, dur = g.dur, otra = otra }
			sonar("magia", cabeza(j), 0.7, 1.1)
			local puntos: { Vector3 } = if type(g.d.puntos) == "table" then g.d.puntos :: any else {}
			local piso = j.suelo.Position.Y
			tijeras(e, puntos, g.dur, otra, piso)
			local function corte(tono: number)
				for _, p in puntos do
					local q = V(p.X, piso + 0.42, p.Z)
					Pixel.cuadros(q, 16, Pixel.ESPECTRO, 0.4)
					local giro = if tono < 0.9 then 45 else 0
					Vfx.corte(q + V(0, 3, 0), 15, giro, MORADO, 0.2)
					for _, a in { giro, giro + 90 } do
						local d = CFrame.Angles(0, rad(a), 0) * V(0, 0, 13)
						Vfx.raya("FxCintaEnergia", q - d, q + d, 3, MORADO, 0.4, { entra = 0.05, queda = 0.1, brillo = 2.2, color2 = LILA })
					end
					Vfx.piso("FxGrietas", q, 4, 10, 1, MORADO, { entra = 0.06, brillo = 2.2, alfa = { 0, 0, 0.4, 1 } })
					almas(q + V(0, 1, 0), 7, 10)
					Pixel.cubos(q + V(0, 1, 0), 6, Pixel.ESPECTRO, 22, 0.7, 0.6, { sube = 1.2, radio = 7 })
					sonar("filo", q, tono, 1.3)
					Dibujo.sacudir(0.5, q)
				end
			end
			Dibujo.espera(g.dur, corte, 0.8)
			Dibujo.espera(g.dur + otra, corte, 1)
		end },
	},
}

-- ===== La armadura revienta =====
local LATIDOS = { -0.75, -0.5, -0.25 }
acciones.fase = {
	sigue = 1.85, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local r = j.reloj
		local golpe = 0
		for _, l in LATIDOS do
			if t >= l then
				golpe = math.exp(-(t - l) * 10)
			end
		end
		local w = claves(t, { { a, 0 }, { a + 0.3, 1 }, { 1.6, 1 }, { 1.85, 0 } })
		local revienta = claves(t, { { -0.02, 0 }, { 0.09, 1.32, "frena" }, { 0.3, 0.92, "suave" }, { 0.55, 1 } })
		local alza = claves(t, { { 1.45, 0 }, { 1.62, 1, "frena" }, { 1.72, -1, "cae" }, { 1.85, -0.5 } }) -- el latigazo del final
		pon(C, "cadera", claves(t, { { a, CERO }, { -0.85, V(0, -5.4, -0.5), "suave" }, { -0.02, V(0, -5.2, -0.5) }, { 0.1, V(0, -3.6, 0.8), "frena" }, { 1.3, V(0, -4, 0.4) }, { 1.6, V(0, -0.6, 0), "suave" } }) + V(0, golpe * 0.5, 0), w)
		pon(C, "caderaR", claves(t, { { a, CERO }, { -0.85, V(-6, 0, 0) }, { 0.1, V(8, 0, 0), "frena" }, { 1.3, V(-2, 0, 0) } }), w)
		pon(C, "torso", claves(t, { { a, CERO }, { -0.85, V(-30, 0, 0), "suave" }, { -0.02, V(-34, 0, 0) }, { 0.1, V(27, 0, 0), "frena" }, { 0.7, V(14, 0, 0), "suave" }, { 1.3, V(-12, 0, 0) }, { 1.6, V(6, 0, 0) }, { 1.72, V(-16, 0, 0), "cae" } }) + V(golpe * 5, sin(r * 23) * golpe * 2, 0), w)
		pon(C, "cabeza", claves(t, { { a, CERO }, { -0.85, V(-22, 0, 0) }, { -0.02, V(-26, 0, 0) }, { 0.1, V(36, 0, 0), "frena" }, { 0.8, V(20, 0, 6) }, { 1.3, V(-8, 0, 0) }, { 1.6, V(8, 0, 0) } }), w)
		C.suelta = w
		-- se apoya en la espada
		pon(C, "punoD", claves(t, { { a, V(13, 13, -8) }, { -0.85, V(11, 17.5, -10.5), "suave" }, { -0.02, V(11, 17.2, -10.5) }, { 0.1, V(18, 19, 2), "frena" }, { 1.3, V(16, 14, -2) }, { 1.6, V(13, 24, 0), "frena" }, { 1.72, V(12, 12, -11), "cae" } }), w)
		pon(C, "filoD", claves(t, { { a, V(0.2, 1, 0) }, { -0.85, V(0.02, -1, 0.06), "suave" }, { -0.02, V(0.02, -1, 0.06) }, { 0.1, V(0.8, 0.5, 0.3), "frena" }, { 1.3, V(0.7, 0.6, 0.2) }, { 1.6, V(0.2, 0.7, 0.7) }, { 1.72, V(0, -0.1, -1), "cae" } }), w)
		pon(C, "palmaD", claves(t, { { a, V(0, 0, -1) }, { -0.02, V(0, 0.2, -1) }, { 0.1, V(0, -1, 0) } }), w)
		C.firme = claves(t, { { a + 0.2, 0 }, { -0.85, 1 }, { 0, 1 }, { 0.2, 0 }, { 1.6, 0 }, { 1.68, 1 } })
		pon(C, "munI", claves(t, { { a, V(-11, 11, -6.5) }, { -0.85, V(-9, 9.5, -6), "suave" }, { -0.02, V(-8, 12, -7) }, { 0.1, V(-17, 18, 3), "frena" }, { 1.3, V(-14, 13, -5) } }), w)
		pon(C, "manoI", claves(t, { { a, CERO }, { 0.1, V(-30, 0, -20) }, { 1.3, V(-20, 0, -12) } }), w)
		C.manD, C.manI = claves(t, { { a, 0 }, { a + 0.1, 1 } }), claves(t, { { a, 0 }, { a + 0.1, 1 } })
		C.pieD = claves(t, { { a, CERO }, { a + 0.2, V(0.6, 1.2, -1.6) }, { a + 0.35, V(0.9, 0, -3.4), "acelera" } })
		C.pieI = claves(t, { { a, CERO }, { a + 0.4, CERO }, { a + 0.52, V(-0.6, 0.9, 2) }, { a + 0.62, V(-0.9, 0, 4), "acelera" } })
		C.pecho, C.yelmo, C.hombros = revienta + golpe * 0.07, revienta, revienta
		C.brasa = claves(t, { { -0.78, 0 }, { -0.62, 1 }, { -0.5, 1 }, { -0.36, 2 }, { -0.25, 2 }, { -0.1, 3 } })
		C.fuego = claves(t, { { 0, 0 }, { 0.8, 5, "lineal" } })
		C.flojo = claves(t, { { 0.1, 0 }, { 0.8, 1 } })
		C.estira = claves(t, { { 0, 0 }, { 0.8, 1.5 }, { 1.62, 1.5 }, { 1.72, 2.5, "acelera" }, { 1.85, 1.7 } })
		C.rizo = claves(t, { { 0.2, 0 }, { 0.9, 1 }, { 1.6, 1.4 }, { 1.72, 0 }, { 1.85, 1 } }) + alza * 0
		-- los brazos de sombra nacen plegados en su espalda y se abren
		local nace = claves(t, { { 0.8, 0 }, { 1.55, 1, "pasa" } })
		C.fan = claves(t, { { 0.75, 0 }, { 1.3, 1 }, { 1.5, 1.6 }, { 1.85, 1 } })
		C.fanBD, C.fanBI = V(-50, 30, 20) * (1 - nace), V(-50, -30, -20) * (1 - nace)
		C.fanAD, C.fanAI = V(70, 0, -30) * (1 - nace), V(70, 0, 30) * (1 - nace)
		C.late = math.max(golpe, claves(t, { { 0, 1 }, { 0.6, 0 } }))
		C.brillo = math.max(golpe * 0.8, claves(t, { { -0.05, 0 }, { 0.05, 1 }, { 0.8, 0.3 }, { 1.6, 0.2 }, { 1.72, 1 }, { 1.85, 0.3 } }))
		C.tiembla = claves(t, { { -0.85, 0 }, { -0.05, 0.9, "acelera" }, { 0.06, 1.6 }, { 0.5, 0 } })
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("rugido", cabeza(j), 0.6, 0.9)
		end },
		{ t = -1.22, haz = function(j: Jefe)
			-- suelta el escudo; desde aquí ya trae lo de la segunda fase, escondido hasta que le toque asomar
			local e: Suyo = j.propio
			if j.fase == 1 then
				e.transforma = true
				tirarEscudo(j, e, nil)
				Marioneta.fase(j, 2)
				e.transforma = false
			end
		end },
		{ t = -0.86, haz = function(j: Jefe)
			local p = enPiso(j, 2, -3)
			Pixel.polvo(p, 10, 2.2, 14)
			sonar("golpazo", p, 0.75, 0.9)
			Dibujo.sacudir(0.5, p)
			Cine.oscurecer(pecho(j), BRASA, 2.4)
			-- su sello arde en el piso mientras revienta la armadura
			Vfx.piso("FxSelloGuerra", enPiso(j, 0, 0), 7, 24, 2.7, SANGRE, { entra = 0.7, gira = 1.2, brillo = 1.9, alfa = { 0.3, 0.1, 0.1, 0.1, 0.3, 1 } })
		end },
		{ t = -0.05, haz = function(j: Jefe)
			sonar("zumbido", pecho(j), 0.5, 1.2)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p, suelo = pecho(j), enPiso(j, 0, 0)
			Cine.impacto(p, BRASA)
			Pixel.destello(p, 30, Pixel.BRASA, 0.4)
			Pixel.cuadros(suelo, 46, Pixel.BRASA, 0.8)
			Pixel.onda(suelo, 4, 30, 70, Pixel.BRASA)
			Pixel.cubos(p, 18, Pixel.OBSIDIANA, 44, 1.3, 1.4, { material = Enum.Material.SmoothPlastic })
			Pixel.cubos(p, 16, Pixel.BRASA, 38, 0.9, 1)
			esquirlas(p, 8, 12, 1.4)
			Vfx.rayos(p, 5, 20, VIVA, 0.3)
			Vfx.pilar(suelo, 4, 60, SANGRE, CLARA, 0.6)
			sonar("explosion", p, 0.6, 1.6)
			sonar("acero", p, 0.5, 1.4)
			sonar("rugido", p, 0.42, 1.6)
			Dibujo.sacudir(1.6, p)
		end },
		{ t = 0.9, haz = function(j: Jefe)
			local p = Marioneta.lugar(j, "Torso", V(0, 21, 6))
			Pixel.cubos(p, 8, Pixel.ESPECTRO, 16, 0.6, 0.9, { sube = 1 })
			-- los brazos de sombra nacen entre almas
			almas(p - V(0, 6, 0), 12, 12)
			Vfx.espiral(enPiso(j, 0, 0), 7, 11, 28, 2, 2.6, MORADO, LILA, 0.6, { entra = 0.5 })
			Vfx.halo(p, 16, MORADO, 0.6, 1.2)
			sonar("magia", p, 0.6, 1.2)
		end },
		{ t = 1.72, haz = function(j: Jefe)
			local p = enPiso(j, 6, -30)
			Pixel.destello(p + V(0, 1.5, 0), 12, Pixel.BRASA, 0.3)
			Pixel.cubos(p, 8, Pixel.BRASA, 24, 0.7, 0.6)
			sonar("trueno", p, 1.5, 1.2)
			Dibujo.sacudir(0.7, p)
		end },
	},
}
for i, l in LATIDOS do
	table.insert(acciones.fase.marcas :: { Marioneta.Marca }, { t = l, haz = function(j: Jefe)
		local p = pecho(j)
		sonar("latido", p, 0.6 + i * 0.1, 1.5)
		Pixel.cuadros(enPiso(j, 0, 0), 14 + i * 5, Pixel.BRASA, 0.4)
		Pixel.cubos(p, 4 + i * 2, Pixel.BRASA, 16 + i * 3, 0.6, 0.6)
		Dibujo.sacudir(0.25 + i * 0.12, p)
	end })
end
for i = 1, 5 do
	table.insert(acciones.fase.marcas :: { Marioneta.Marca }, { t = 0.1 + i * 0.15, haz = function(j: Jefe)
		local p = Marioneta.lugar(j, FILOS[i], PUNO:Lerp(PUNTA, i / 5.5))
		Pixel.cubos(p, 3, Pixel.BRASA, 12, 0.5, 0.5)
		sonar("chasquido", p, 0.8 + i * 0.12, 0.9)
	end })
end
table.sort(acciones.fase.marcas :: { Marioneta.Marca }, function(a: Marioneta.Marca, b: Marioneta.Marca)
	return a.t < b.t
end)

-- ===== Su final ===== : se le apaga el látigo y se le cae la hoja, las sombras se deshacen, cae de rodillas y suelta las
-- placas; el corazón parpadea, las luces se apagan de arriba abajo y se va de frente.
local PLACAS = { { "HombreraD", "HombreraI" }, { "PetoD", "PetoI" }, { "YelmoD", "YelmoI" } }
local function soltarPiezas(j: Jefe, nombres: { string }, fuerza: number)
	local e: Suyo = j.propio
	local hay = false
	for _, z in j.piezas do
		if table.find(nombres, z.de) and z.p.Parent and not e.caido[z.de] then
			hay = true
		end
	end
	if not hay then
		return
	end
	Pixel.trozos(Marioneta.sueltos(j, nombres, fuerza), 2.2, function(q, tam)
		Pixel.polvo(q, 3, tam * 0.7, 8)
		sonar("acero", q, 1.1, 0.5)
	end)
	for _, n in nombres do
		e.caido[n] = true
	end
	for _, z in j.piezas do
		if table.find(nombres, z.de) then
			z.p.Transparency = 1
		end
	end
end
local CAE = 1.8 -- lo que sigue después de lo que cuenta Marioneta.morir
acciones.muerte = {
	sigue = CAE + 0.2, entra = 0.3,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local a = -g.dur
		local r = j.reloj
		local q = t - a -- desde que empezó a morir
		local parpadea = 0
		for _, l in { 0.15, 0.45, 0.72 } do
			if t >= l then
				parpadea = math.exp(-(t - l) * 12)
			end
		end
		local tumba = Curva.acelera(tramo(t, 0.95, 1.55))
		C.suelta = 1
		C.cadera = claves(q, { { 0, C.cadera }, { 0.5, V(0, -1, 1.5), "frena" }, { 1.5, V(0.4, -1.6, 1) }, { 2.2, V(0, -5.6, -0.5), "acelera" }, { 2.7, V(0, -5.4, -0.5) } }) + V(0, -4.2, -4) * tumba + V(sin(r * 2.3) * 0.5, 0, 0) * (1 - tramo(q, 1.5, 2.2))
		C.caderaR = claves(q, { { 0, CERO }, { 0.5, V(8, 0, 0), "frena" }, { 2.2, V(-6, 0, 0) } }) + V(-58, 0, 0) * tumba
		C.torso = claves(q, { { 0, C.torso }, { 0.4, V(18, -10, 4), "frena" }, { 1.5, V(4, 8, -5), "suave" }, { 2.2, V(-20, 0, 0), "acelera" }, { 2.7, V(-24, 0, 0) } }) + V(-14, 0, 0) * tumba + V(sin(r * 3.1) * 2, sin(r * 1.9) * 4, 0) * (1 - tramo(q, 2, 2.6))
		C.cabeza = claves(q, { { 0, CERO }, { 0.4, V(26, 0, 8), "frena" }, { 1.5, V(4, 0, -6) }, { 2.3, V(-26, 0, 0), "acelera" } })
		C.punoD = claves(q, { { 0, C.punoD }, { 0.4, V(16, 17, 0), "frena" }, { 1.5, V(15, 12, -4) }, { 2.2, V(13, 14.5, -9), "acelera" } })
		C.filoD = claves(q, { { 0, C.filoD }, { 0.4, V(0.7, 0.6, 0.3) }, { 1.5, V(0.3, 0.2, -0.9) }, { 2.2, V(0.05, -1, 0.05), "acelera" } })
		C.palmaD = V(0, 0.1, -1)
		C.firme = tramo(q, 1.6, 2.2)
		C.munI = claves(q, { { 0, C.munI }, { 0.4, V(-16, 16, 2), "frena" }, { 1.5, V(-14, 11, -4) }, { 2.2, V(-12, 8.5, -6), "acelera" } })
		C.manD, C.manI = tramo(q, 0, 0.1), tramo(q, 0, 0.1)
		C.pieI = claves(q, { { 0, CERO }, { 0.15, V(-0.5, 1.4, 1.5) }, { 0.3, V(-0.9, 0, 3.6), "acelera" } })
		C.pieD = claves(q, { { 0.3, CERO }, { 0.45, V(0.5, 1.2, 1) }, { 0.6, V(0.9, 0, 2), "acelera" } })
		C.abrePies = 0.6
		-- el látigo se apaga y las sombras se deshacen
		C.fuego = math.min(C.fuego, 5 * (1 - tramo(q, 0.1, 0.7)))
		C.fan = math.min(C.fan, 1 - tramo(q, 0.8, 1.5))
		C.fanBD, C.fanBI = V(-30, 0, 30) * tramo(q, 0.8, 1.5), V(-30, 0, -30) * tramo(q, 0.8, 1.5)
		C.flojo = C.flojo * (1 - tramo(q, 0.2, 0.8))
		C.tenso = tramo(q, 0.2, 0.8)
		C.pecho, C.yelmo, C.hombros = math.max(C.pecho, tramo(q, 1.5, 1.7)), C.yelmo, C.hombros
		C.late = math.max(parpadea, (0.5 + 0.5 * sin(r * 11)) * (1 - tramo(q, 1.5, 2.7)))
		C.brillo = parpadea * 0.6
		-- se apaga de arriba abajo: ojos y runas, pecho, piernas
		C.apaga = claves(t, { { -0.6, 0 }, { 0.1, 1 }, { 0.8, 2 }, { 0.9, 2 }, { 1.2, 4 } })
		C.brasa = 3 * (1 - tramo(t, 0.9, 1.5))
		C.tiembla = claves(q, { { 0, 1 }, { 0.5, 0.2 }, { 2.2, 0.2 }, { 2.3, 0.8 }, { 2.7, 0 } })
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			local p = pecho(j)
			Cine.oscurecer(p, BRASA, 1.5) -- sólo el tambaleo: la caída se ve con luz
			sonar("rugido", p, 0.45, 1.5)
			sonar("retumbo", p, 0.8, 1.2)
			Dibujo.sacudir(0.8, p)
		end },
		{ t = -2.2, haz = function(j: Jefe, g: Gesto)
			-- se le abren las grietas de la armadura: haces rojo sangre en abanico, y su sello ardiendo debajo
			Vfx.piso("FxSelloGuerra", enPiso(j, 0, 0), 10, 20, 3.6, SANGRE, { entra = 0.5, gira = 0.9, brillo = 1.9, alfa = { 0.3, 0.1, 0.1, 0.2, 1 } })
			local t, toca, n = 0, 0, 0
			Pixel.animar(function(dt)
				t += dt
				if t >= 2.1 or j.gesto ~= g or not j.modelo.Parent then
					return false
				end
				toca -= dt
				if toca <= 0 then
					toca = 0.19
					n += 1
					local p = pecho(j)
					local giro = rad(((n * 67) % 160) - 80)
					local sale = (j.suelo.Rotation * CFrame.Angles(0, giro, 0) * FRENTE + V(0, ((n * 29) % 17) / 10 - 0.4, 0)).Unit
					Vfx.raya("FxCintaHaz", p, p + sale * (20 + (n * 7) % 12), 2.4, SANGRE, 0.5, { entra = 0.08, queda = 0.45, corre = 3, brillo = 2, suma = 0.85, w0 = 0.4, color2 = VIVA })
					Vfx.chispas(p + sale * 3, sale, 4, 34, 30, CLARA, BRASA)
					Vfx.estrella(p + sale * 3, 4, VIVA, 0.16)
				end
				return true
			end)
			soltarPiezas(j, { "Filo1", "Filo2", "Filo3", "Filo4", "Filo5" }, 9)
			sonar("cadenas", punta(j), 0.7, 1.2)
		end },
		{ t = -1.7, haz = function(j: Jefe)
			local p = Marioneta.lugar(j, "Torso", V(0, 24, 5))
			Pixel.cubos(p, 12, Pixel.ESPECTRO, 14, 0.7, 1.2, { sube = 1.4, cae = -6, radio = 8 })
			almas(p - V(0, 4, 0), 12, 12)
			sonar("magia", p, 0.5, 1)
		end },
		{ t = -0.55, haz = function(j: Jefe)
			local p = enPiso(j, 0, -3)
			Pixel.polvo(p, 12, 2.6, 16)
			golpazo(p, 12, 0.9, Pixel.BRASA)
			soltarPiezas(j, PLACAS[1], 12)
			brasas(pecho(j), 14, 18)
			Vfx.vaho(pecho(j), 6, 4, 1.4, CENIZA, HONDA, 0.15, 1)
			-- de rodillas: su ejército sale de él en espiral
			local pie = enPiso(j, 0, 0)
			Vfx.espiral(pie, 8, 5, 30, 3, 2.6, MORADO, LILA, 2, { entra = 1.1 })
			almasGrandes(pie + V(0, 3, 0), 8, 16, 1.8)
		end },
		{ t = -0.35, haz = function(j: Jefe)
			soltarPiezas(j, PLACAS[2], 12)
			brasas(pecho(j), 12, 16)
		end },
		{ t = -0.15, haz = function(j: Jefe)
			soltarPiezas(j, PLACAS[3], 10)
			brasas(pecho(j), 12, 16)
		end },
		{ t = 0.15, haz = function(j: Jefe)
			sonar("latido", pecho(j), 0.7, 1.5)
			almasGrandes(enPiso(j, 0, 0) + V(0, 3, 0), 7, 16, 1.8)
		end },
		{ t = 0.45, haz = function(j: Jefe)
			sonar("latido", pecho(j), 0.6, 1.3)
			almasGrandes(enPiso(j, 0, 0) + V(0, 3, 0), 7, 16, 1.8)
		end },
		{ t = 0.72, haz = function(j: Jefe)
			sonar("latido", pecho(j), 0.5, 1.1)
			almasGrandes(enPiso(j, 0, 0) + V(0, 3, 0), 7, 16, 1.8)
		end },
		{ t = 1.5, haz = function(j: Jefe)
			local p = enPiso(j, 0, -12)
			golpazo(p, 20, 1.4, Pixel.OBSIDIANA)
			Pixel.onda(p, 3, 34, 40, { C3("#5A5560"), C3("#3A363E"), C3("#26232A"), C3("#17151A") })
			Pixel.polvo(p, 22, 4, 30, { C3("#6A6670"), C3("#3A363E") })
			esquirlas(p + V(0, 2, 0), 8, 12, 1.3)
			brasas(p + V(0, 3, 0), 16, 26)
			Vfx.piso("FxSelloGuerra", enPiso(j, 0, 0), 20, 16, 2.6, HONDA:Lerp(BRASA, 0.4), { entra = 0.2, gira = 0.3, brillo = 1.3, alfa = { 0.2, 0.3, 1 } })
			-- revienta: columna roja que arriba se vuelve violeta, y una corona de picos que brotan y se rompen
			local centro = enPiso(j, 0, -4)
			Cine.impacto(centro, SANGRE)
			Vfx.pilar(centro, 3.4, 34, SANGRE, CLARA, 0.7)
			Vfx.pilar(centro + V(0, 30, 0), 2.6, 44, MORADO, LILA, 0.9)
			Vfx.fogonazo(centro + V(0, 5, 0), 12, SANGRE, 0.3)
			for i = 1, 8 do
				local a = i / 8 * math.pi * 2
				Pixel.pico(centro + V(math.cos(a) * 17, 0, math.sin(a) * 17), 9 + (i % 3) * 2, 3.2, 1.3, Pixel.OBSIDIANA, BRASA, i * 0.03)
			end
			-- y las últimas almas suben despacio de la armadura vacía
			for i = 1, 3 do
				Dibujo.espera(0.5 + i * 0.6, function()
					if j.modelo.Parent then
						Vfx.motas("FxAlma", CFrame.new(centro + V(0, 2, 0)), { n = 3, color = MORADO, color2 = BLANCA, area = V(9, 1, 9), tam = { 3, 4, 3 }, vida = { 1.8, 2.6 }, vel = { 3, 6 }, abre = 8, alfa = { 0, 0.15, 1 }, brillo = 2, suma = 0.85 })
					end
				end)
			end
			sonar("derrumbe", p, 0.7, 1.5)
		end },
	},
}

local function fase(j: Jefe, n: number)
	local e: Suyo = j.propio
	if n == 1 then -- vuelve a empezar
		quitarEscudo(e)
		e.tijera, e.sombra = nil, nil
		for _, z in j.piezas do
			if e.caido[z.de] then
				z.p.Transparency = 0
			end
		end
		table.clear(e.caido)
	elseif not e.transforma then -- llegó con la pelea empezada: el escudo ya estaba tirado
		e.faltaEscudo = true
	end
	if n == 2 then
		-- lo de la segunda fase llega escondido: asoma cuando le toca, no un cuadro antes
		for _, g in { "sombra", "sombraLuz", "brasa1", "brasa2", "brasa3", "fuego1", "fuego2", "fuego3", "fuego4", "fuego5" } do
			if e.grupos[g] then
				ver(e, g, 1)
			end
		end
	end
	for i, n2 in FILOS do
		Marioneta.fijar(j, n2, V(0, 0, RIZO[i] * (if n == 2 then 1 else 0)))
	end
end

local function final(j: Jefe, _: string)
	local e: Suyo = j.propio
	-- lo que falta de su caída, y luego se deshace en ceniza
	local t = 0
	local c = j.centro
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t < CAE and j.modelo.Parent then
			Marioneta.paso(j, c, 0, dt, partes, cfs)
			return true
		end
		if e.escudo and e.escudo.Parent then -- su escudo tirado se deshace con él
			Pixel.cubos(e.escudo.Position, 8, Pixel.ORO, 16, 0.8, 0.9)
		end
		quitarEscudo(e)
		if j.modelo.Parent then
			local p = enPiso(j, 0, -10)
			-- queda la empuñadura, clavada, un rato más
			local mango = j.modelo:FindFirstChild("Espada")
			if mango and mango:IsA("BasePart") then
				local copia = mango:Clone()
				copia.Parent = efectos()
				local v = 0
				Pixel.animar(function(dt2, partes2, cfs2)
					v += dt2
					if v > 3.2 then
						table.insert(partes2, copia)
						table.insert(cfs2, copia.CFrame - V(0, dt2 * 6, 0))
					end
					if v > 4.2 then
						copia:Destroy()
						return false
					end
					return true
				end)
			end
			Pixel.trozos(Marioneta.sueltos(j, nil, 7), 1.5, function(q, tam)
				Pixel.polvo(q, 2, tam * 0.6, 6, { C3("#6A6670"), C3("#3A363E") })
			end, function()
				j.modelo:Destroy()
			end)
			Pixel.polvo(p, 18, 4, 18, { C3("#6A6670"), C3("#3A363E") })
			sonar("derrumbe", p, 0.9, 1)
			Dibujo.espera(0.5, function()
				Dibujo.sonido("victoria", nil, 0.9)
			end)
		end
		return false
	end)
end

local Guion: Marioneta.Guion = {
	nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 4,
	estampas = { BRASA = "Martillo", ORO = "Martillo", ESPECTRO = "Guadana", PELIGRO = "Martillo" },
	usa = { kits = { "PoderFuego" }, dibujos = { "FxSelloGuerra", "FxCintaLlama", "FxCintaViento", "FxCintaEnergia", "FxCintaHaz", "FxLlamarada", "FxAlma", "FxCuadritos" } },
}
return Guion
