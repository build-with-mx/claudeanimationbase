--!strict
-- El Fénix de Ceniza: un ave de fuego de 45 studs de ala a ala, hecha de plumas de bloques. Todo en él es arco y onda: el cuerpo
-- manda, el ala llega después, la mano del ala más tarde y las plumas al final, en fila; la cola de cinco plumas es una cinta que
-- siempre llega tarde. La cabeza es de pájaro: salta de un punto a otro y se queda quieta. Al aletear, el cuerpo sube cuando el ala
-- baja y cae cuando sube: ahí está su peso.
-- A media vida parece que muere: se queda tieso, se apaga, se deshace en ceniza hacia el corazón y deja caer un huevo. Del huevo
-- renace con fuego blanco-azul: plumas de luz en las alas, corona en vez de cresta y un halo a la espalda.
-- Las medidas están en studs como se esculpió (mide 28.6 hasta la cresta): `k` las ajusta al tamaño del juego. Su frente es -Z.
local Raiz = script.Parent.Parent
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Paisaje = require(Raiz:WaitForChild("Paisaje"))
local Pixel = require(Raiz:WaitForChild("Pixel"))
local Vfx = require(Raiz:WaitForChild("Vfx"))
local Dibujo = require(Raiz:WaitForChild("Dibujo"))
local Cine = require(Raiz:WaitForChild("Cine"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local V, C3 = Vector3.new, Color3.fromHex
local gira, tramo, claves, Curva, mezclar = Marioneta.gira, Marioneta.tramo, Marioneta.claves, Marioneta.Curva, Marioneta.mezclar
local NADA, CERO = CFrame.new(), Vector3.zero
local ARRIBA = V(0, 1, 0)
local rad = math.rad
local BLOQUE, NEON, LISO = Enum.PartType.Block, Enum.Material.Neon, Enum.Material.SmoothPlastic
local LEJOS = CFrame.new(0, -500, 0)
local PISO = 0.42

-- sus luces: el fuego del cuerpo y de los ojos de la cola, la llama del corazón y los ojos
local T_FUEGO, T_LLAMA, T_OJOS = "#FF6A14", "#FFD34A", "#FFF6D2"
local FUEGO, LLAMA, OJOS = C3("#FF6A14"), C3("#FFD34A"), C3("#FFF6D2")
local AZUL, BLANCO, CLARO = C3("#8FE9FF"), C3("#FFFFFF"), C3("#FFF1C4")
local APAGADO, FRIO = C3("#2A1712"), C3("#1D2733") -- brasa muerta, y el halo sin fuerza
local BRASA, AZULES = Pixel.LUMBRE, Pixel.CELESTE -- su fuego antes y después de renacer
local CENIZA: Pixel.Colores = { C3("#BDB8BC"), C3("#8E898F"), C3("#5F5B64"), C3("#37343C") }
local BASALTO: Pixel.Colores = { C3("#5A5666"), C3("#4A4652"), C3("#3A3742"), C3("#26232B") }
local LADOS = { { q = "D", s = 1 }, { q = "I", s = -1 } }
-- De qué está hecho su fuego: los colores del más claro al humo, y las formas esculpidas que usa en cada vida.
type Fuego = { luz: Pixel.Colores, claro: Color3, vivo: Color3, hondo: Color3, hollin: Color3, lenguas: { string }, pluma: string, ascua: string, anillo: string, florA: string, florB: string }
local ROJO: Fuego = {
	luz = Pixel.LUMBRE, claro = C3("#FFF2C2"), vivo = C3("#FF7E1E"), hondo = C3("#D42A0A"), hollin = C3("#3E1C18"),
	lenguas = { "LenguaA", "LenguaB", "LenguaC" }, pluma = "PlumaBrasa", ascua = "Ascua", anillo = "AnilloFuego", florA = "FlorFuegoA", florB = "FlorFuegoB",
}
local CELESTE: Fuego = {
	luz = Pixel.CELESTE, claro = C3("#FFFFFF"), vivo = C3("#58C0FF"), hondo = C3("#2058DC"), hollin = C3("#1A2348"),
	lenguas = { "CelesteA", "CelesteB", "CelesteC" }, pluma = "PlumaCeleste", ascua = "AscuaCeleste", anillo = "AnilloCeleste", florA = "FlorCelesteA", florB = "FlorCelesteB",
}
local TIZNE = C3("#6E6672") -- el basalto que salta, y su polvo

-- dónde quedan algunas cosas en la escultura
local EJE = V(0, 11.25, 0) -- donde gira el cuerpo
local CORAZON, PICO, CRESTA = V(0, 12.5, -3.4), V(0, 19.2, -4.4), V(0, 26.5, 2.6)
local CADERA, RODILLA, TOBILLO = V(1.625, 7.25, 0.5), V(1.625, 4.7783, -0.7055), V(1.625, 0.9333, 0.397)
local OJOS_COLA = { V(-17, 3.4, 14.4), V(-9.9, 5.5, 20.7), V(0, 7.6, 22.8), V(9.9, 5.5, 20.7), V(17, 3.4, 14.4) }
local ABANICO_COLA = { -50, -25, 0, 25, 50 } -- a cuántos grados sale cada pluma de la cola
local PRIMARIAS = { 8, 9, 10, 11, 12 }

-- Las alas, de hombro a mano: cada tramo es (torsión, hacia adelante, hacia arriba) en grados contra la escultura, que las tiene
-- abiertas y 40° arriba.
type Ala = { h: Vector3, c: Vector3, m: Vector3 }
local function ala(h: Vector3, c: Vector3, m: Vector3): Ala
	return { h = h, c = c, m = m }
end
local ABIERTA = ala(CERO, CERO, CERO)
local POSADA = ala(V(0, -12, -34), V(0, -6, -30), V(0, -4, -22)) -- recogidas a medias: así no tapan a nadie
local ORGULLO = ala(V(0, -8, -20), V(0, -4, -14), V(0, 0, -4)) -- el renacido las lleva más abiertas
local ALZADA = ala(V(0, -6, 26), V(0, 0, 14), V(0, 0, 16))
local BAJA = ala(V(8, 16, -58), V(0, 6, -16), V(0, 4, -22))
local RECOGE = ala(V(-6, -10, 0), V(0, -8, -46), V(0, -6, -40)) -- a media subida: dobla el codo
local PLANEO = ala(V(0, -8, -30), V(0, 0, 2), V(0, 0, 6))
local PICADA = ala(V(0, -34, -22), V(0, -18, -28), V(0, -10, -20))
local CAPULLO = ala(V(4, 46, -72), V(0, 14, -14), V(0, 14, -12)) -- envuelto en sus alas
local CAIDA = ala(V(4, 6, -66), V(0, 0, -20), V(0, 0, -12)) -- sin aire: las puntas tocan el piso
local FRENO = ala(V(-14, 10, 30), V(0, 6, 16), V(0, 4, 18))
local TIESA = ala(V(0, 0, 10), V(0, 0, 6), V(0, 0, 4))
local function entreAlas(a: Ala, b: Ala, f: number): Ala
	return { h = a.h:Lerp(b.h, f), c = a.c:Lerp(b.c, f), m = a.m:Lerp(b.m, f) }
end

type Suelto = { quitar: () -> () }
type Suyo = {
	raiz: Instance?, busca: number, despierto: boolean, dormia: boolean,
	de: { [string]: { BasePart } }, claras: { [BasePart]: number }, grupos: { [string]: { BasePart } }, pintado: { [string]: Color3 },
	azul: number, -- de 0 (brasa) a 1 (renacido)
	ve: Vector3, veDe: Vector3, veEn: number, salta: number, parpadea: number, parpado: number,
	arrastre: { [string]: { Vector3 } }, plumas: { [string]: { number } }, faltan: { [string]: number },
	antes: Vector3?, andando: number, posa: number, volaba: boolean,
	chispa: number, brasa: number, late: number,
	halo: number, haloSuelto: CFrame?, haloFuerza: number,
	nace: number, -- cuándo empezó a ser huevo
	vivos: { Suelto }, viendo: boolean, muriendo: boolean, arde: boolean,
}

local function nuevo(j: Jefe): Suyo
	local e: Suyo = {
		raiz = nil, busca = 0, despierto = false, dormia = false, de = {}, claras = {}, grupos = {}, pintado = {},
		azul = 0, ve = CERO, veDe = CERO, veEn = -9, salta = 0, parpadea = 3, parpado = -9,
		arrastre = { D = { CERO, CERO }, I = { CERO, CERO } }, plumas = { D = table.create(12, 0), I = table.create(12, 0) }, faltan = {},
		antes = nil, andando = 0, posa = -9, volaba = false, chispa = 0, brasa = 0, late = 0,
		halo = 0, haloSuelto = nil, haloFuerza = 1, nace = 0, vivos = {}, viendo = false, muriendo = false, arde = false,
	}
	for _, z in j.piezas do
		local lista = e.de[z.de] or {}
		e.de[z.de] = lista
		table.insert(lista, z.p)
		e.claras[z.p] = z.p.Transparency
	end
	-- los ojos de la cola, el halo, la corona, las plumas de luz y el huevo se pintan aparte de las demás luces
	local APARTE = { ColaOjo1 = "cola1", ColaOjo2 = "cola2", ColaOjo3 = "cola3", ColaOjo4 = "cola4", ColaOjo5 = "cola5", Halo = "halo", Corona = "corona", AlaLuzD = "alaLuz", AlaLuzI = "alaLuz", HuevoNucleo = "nucleo", HuevoAbajo = "cascara", HuevoArriba = "sello" }
	local deQuien: { [BasePart]: string } = {}
	for _, z in j.piezas do
		deQuien[z.p] = z.de
	end
	for tono, lista in j.luces do
		for n = #lista, 1, -1 do
			local grupo = APARTE[deQuien[lista[n]] or ""]
			if grupo then
				e.grupos[grupo] = e.grupos[grupo] or {}
				table.insert(e.grupos[grupo], lista[n])
				table.remove(lista, n)
			end
		end
		j.luces[tono] = lista
	end
	return e
end

local function sonar(nombre: string, donde: Vector3, tono: number, vol: number)
	Dibujo.sonido(nombre, donde, tono, vol)
end
local function ver(e: Suyo, junta: string, si: boolean)
	for _, p in e.de[junta] or {} do
		p.Transparency = if si then e.claras[p] or 0 else 1
	end
end
local function pinta(e: Suyo, grupo: string, color: Color3)
	local antes = e.pintado[grupo]
	if not antes or math.abs(color.R - antes.R) + math.abs(color.G - antes.G) + math.abs(color.B - antes.B) > 0.03 then
		e.pintado[grupo] = color
		for _, p in e.grupos[grupo] or {} do
			p.Color = color
		end
	end
end
local function lumbre(j: Jefe): Pixel.Colores
	return if j.fase == 1 then BRASA else AZULES
end
local function fuegoDe(j: Jefe): Fuego
	return if j.fase == 1 then ROJO else CELESTE
end
local function pie(j: Jefe, x: number, z: number): Vector3
	local p = j.suelo * (V(x, 0, z) * j.k)
	return V(p.X, j.suelo.Y + PISO, p.Z)
end
local function enPiso(j: Jefe, p: Vector3): Vector3
	return V(p.X, j.suelo.Y + PISO, p.Z)
end
local function corazonDe(j: Jefe): Vector3
	return Marioneta.lugar(j, "Torso", CORAZON)
end
local function picoDe(j: Jefe): Vector3
	return Marioneta.lugar(j, "Cabeza", PICO)
end
local function puntaDeAla(j: Jefe, s: number): Vector3
	return Marioneta.lugar(j, if s > 0 then "Ala3D" else "Ala3I", V(s * 21, 16.4, -1.4))
end
local function vibra(t: number, cuanto: number, apaga: number, ritmo: number): number
	return if t <= 0 then 0 else cuanto * math.exp(-t * apaga) * math.sin(t * ritmo)
end
-- Lo que dice el servidor de él: su pieza, y si tiene la guardia abierta.
local function raizDe(j: Jefe, e: Suyo): Instance?
	local g = j.gesto
	if g and typeof(g.d.raiz) == "Instance" then
		e.raiz = g.d.raiz
	end
	local r = e.raiz
	if (not r or not r.Parent) and j.reloj > e.busca then -- llegó con la pelea empezada
		e.busca = j.reloj + 0.5
		local todos = workspace:FindFirstChild("Enemigos")
		r = if todos then todos:FindFirstChild(j.tipo) else nil
		e.raiz = r
	end
	return if r and r.Parent then r else nil
end
local function dicho(e: Suyo, nombre: string): Vector3?
	local r = e.raiz
	local p = if r and r.Parent then r:GetAttribute(nombre) else nil
	return if typeof(p) == "Vector3" then p else nil
end
-- Pone un canal mezclado con lo que ya traía: `w` 1 = sólo lo nuevo.
local function pon(C: Canales, nombre: string, valor: any, w: number)
	C[nombre] = if w >= 1 then valor else mezclar(C[nombre], valor, w)
end
local function ponAlas(C: Canales, a: Ala, w: number, q: string?)
	for _, x in LADOS do
		if not q or q == x.q then
			pon(C, "hom" .. x.q, a.h, w)
			pon(C, "cod" .. x.q, a.c, w)
			pon(C, "man" .. x.q, a.m, w)
		end
	end
end
-- Un aletazo completo: `f` de 0 a 1. Baja de golpe (el primer tercio) y sube despacio, doblando el codo.
local function aleteo(f: number, fuerza: number): Ala
	local a: Ala
	if f < 0.3 then
		a = entreAlas(ALZADA, BAJA, Curva.suave(f / 0.3))
	elseif f < 0.62 then
		a = entreAlas(BAJA, RECOGE, Curva.suave((f - 0.3) / 0.32))
	else
		a = entreAlas(RECOGE, ALZADA, Curva.suave((f - 0.62) / 0.38))
	end
	return if fuerza >= 1 then a else entreAlas(PLANEO, a, fuerza)
end

-- ===== Su fuego =====
-- Bocanada de llamas hacia `dir`.
local function bocanada(f: Fuego, p: Vector3, dir: Vector3, n: number, tam: number, fuerza: number, abre: number, radio: number?)
	local r = radio or 0
	Vfx.motas("FxLlamarada", Vfx.hacia(p, dir), { n = n, color = f.hondo, color2 = f.claro:Lerp(f.vivo, 0.45), area = V(r, 0.4, r), tam = { tam * 0.6, tam, tam * 1.15 }, vida = { 0.35, 0.7 }, vel = { fuerza * 0.3, fuerza }, abre = abre, freno = 3, sube = 9, giro = { -25, 25 }, brillo = 2.2, suma = 0.7 })
end
-- Brasas que suben despacio.
local function pavesas(f: Fuego, p: Vector3, n: number, radio: number, sube: number)
	Vfx.motas("FxBrillo", CFrame.new(p), { n = n, color = f.vivo, color2 = f.claro, area = V(radio, 1, radio), tam = { 0.4, 1.2, 0 }, vida = { 0.6, 1.5 }, vel = { sube * 0.3, sube }, abre = 40, sube = sube * 0.4, brillo = 2.6, suma = 1 })
end
-- Plumas sueltas que se abren y caen girando.
local function plumas(f: Fuego, p: Vector3, n: number, fuerza: number, radio: number)
	Vfx.motas("FxPluma", CFrame.new(p), { n = n, color = f.vivo, color2 = f.claro, area = V(radio, radio * 0.6, radio), tam = { 1.6, 2.8, 2.4 }, vida = { 0.9, 1.8 }, vel = { fuerza * 0.4, fuerza }, abre = 180, freno = 2.6, cae = 5, giro = { 0, 360 }, gira = { -160, 160 }, brillo = 1.9, suma = 0.75 })
end
local function lengua(f: Fuego, cual: number, p: Vector3, k: number, queda: number, ladeo: number?)
	Vfx.brota(f.lenguas[cual], CFrame.new(p.X, p.Y - 0.3, p.Z) * CFrame.Angles(0, Dibujo.azar:NextNumber(0, 6), ladeo or 0), k, { entra = 0.1, queda = queda, calor = 0.08, ardor = f.vivo, sale = "apaga", desde = V(0.35, 0.05, 0.35) })
end
-- Su fuego revienta contra el piso: luz, ondas, grietas, humo, llamas y brasas. Con `flor`, también las lenguas esculpidas.
local function revienta(f: Fuego, suelo: Vector3, radio: number, flor: boolean?)
	Vfx.fogonazo(suelo + V(0, radio * 0.3, 0), radio * 0.9, f.vivo, 0.3)
	Vfx.piso("FxOndas", suelo, radio * 0.3, radio * 1.35, 0.55, f.vivo, { entra = 0.4, brillo = 2.2 })
	Vfx.piso("FxGrietas", suelo, radio * 0.5, radio * 1.25, 1.5, f.hondo, { entra = 0.14, brillo = 2.6, alfa = { 0, 0, 0.3, 1 }, giro = Dibujo.azar:NextNumber(0, 6) })
	Vfx.vaho(suelo + V(0, 1.5, 0), radio * 0.55, 5, 1, f.hollin, f.hondo, 0.14, 1)
	bocanada(f, suelo + V(0, 1, 0), ARRIBA, 7, math.min(7, radio * 0.6), radio * 1.6, 70, radio * 0.7)
	Vfx.chispas(suelo + V(0, 1, 0), ARRIBA, 8, 24 + radio * 1.6, 75, f.claro, f.hondo)
	pavesas(f, suelo + V(0, 1, 0), 8, radio, 12)
	if flor then
		Vfx.brota(f.florA, CFrame.new(suelo.X, suelo.Y - 0.4, suelo.Z) * CFrame.Angles(0, Dibujo.azar:NextNumber(0, 6), 0), radio / 14, { entra = 0.12, queda = 0.45, calor = 0.1, ardor = f.vivo, sale = "apaga", desde = V(0.3, 0.05, 0.3) })
	end
end
-- Una pieza que nadie ve y que sigue a `lee` mientras conteste: de ella cuelgan estelas y llamas.
local function guia(lee: () -> CFrame?, cuelga: number): BasePart
	local p = Dibujo.parte(BLOQUE, V(0.2, 0.2, 0.2), lee() or LEJOS, C3("#FFFFFF"), NEON, 1)
	Pixel.animar(function(_, partes, cfs)
		local cf = lee()
		if not cf then
			Dibujo.espera(cuelga, p.Destroy, p)
			return false
		end
		table.insert(partes, p)
		table.insert(cfs, cf)
		return true
	end)
	return p
end

-- Arde siempre: las puntas de las alas, la cresta y tres ojos de la cola. Se apaga con lo demás que tenga vivo.
local function encender(j: Jefe, e: Suyo)
	local f, vivo = fuegoDe(j), true
	local function prende(junta: string, punto: Vector3, tam: number, cada: number)
		local p = guia(function(): CFrame?
			return if vivo and j.modelo.Parent then CFrame.new(Marioneta.lugar(j, junta, punto)) else nil
		end, 1)
		Vfx.prende(p, NADA, "FxLlamarada", { cada = cada, color = f.hondo, color2 = f.claro, tam = { tam * 0.5, tam, tam * 0.6 }, vida = { 0.3, 0.6 }, vel = { 1, 5 }, abre = 40, sube = 9, giro = { -20, 20 }, brillo = 2.1, suma = 0.75 })
	end
	for _, x in LADOS do
		prende("Ala3" .. x.q, V(x.s * 20, 15.8, -1), 2.6, 8)
	end
	prende("Cabeza", CRESTA, 3, 9)
	for i = 1, 5, 2 do
		prende("ColaOjo" .. i, OJOS_COLA[i], 2, 5)
	end
	table.insert(e.vivos, { quitar = function()
		vivo = false
	end })
end
local function soltarVivos(e: Suyo)
	for _, x in e.vivos do
		x.quitar()
	end
	table.clear(e.vivos)
end

-- ===== Cosas sueltas que dibuja él =====
-- Una mira que persigue a alguien por el piso mientras `lee` conteste dónde; con nil se quita: su sello girando, cuatro esquinas que
-- laten y llamitas que salen de abajo.
local function mira(lee: () -> Vector3?, medio: number, f: Fuego)
	local partes0: { Part } = {}
	for i = 1, 8 do
		partes0[i] = Dibujo.parte(BLOQUE, if i % 2 == 0 then V(medio * 0.6, 0.24, 0.36) else V(0.36, 0.24, medio * 0.6), LEJOS, f.luz[2], NEON, 0)
	end
	local sello = Vfx.disco("FxSelloFenix", medio * 1.45, f.vivo, 2.4, 0.9)
	local llamas = Vfx.motas("FxLlamarada", LEJOS, { cada = 7, dura = 4, color = f.hondo, color2 = f.claro, area = V(medio, 0.3, medio), tam = { 1, 2, 1.4 }, vida = { 0.3, 0.5 }, vel = { 2, 6 }, abre = 10, sube = 7, giro = { -14, 14 }, brillo = 2.2, suma = 0.8 })
	local t = 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local p = lee()
		if not p or t > 4 then
			for _, x in partes0 do
				x:Destroy()
			end
			sello:Destroy()
			Vfx.calla(llamas)
			return false
		end
		local base = CFrame.new(p.X, PISO + 0.1, p.Z)
		local borde = medio * (1.2 + 0.14 * math.sin(t * 14))
		for i, x in partes0 do
			local s, z = if i <= 4 then 1 else -1, if (i - 1) % 4 < 2 then 1 else -1
			table.insert(partes, x)
			table.insert(cfs, base * (if i % 2 == 0 then CFrame.new(s * (borde - medio * 0.3), 0, z * borde) else CFrame.new(s * borde, 0, z * (borde - medio * 0.3))))
		end
		table.insert(partes, sello)
		table.insert(cfs, base * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, t * 2.6, 0))
		table.insert(partes, llamas)
		table.insert(cfs, base * CFrame.new(0, 0.5, 0))
		return true
	end)
end
-- Plumas que corren por una franja mientras `lee` conteste por dónde va ({ centro, rumbo }); con nil se quitan. Van de dos en dos,
-- en punta de flecha, sobre un río de llamas.
local function flechas(lee: () -> (Vector3?, Vector3?), ancho: number, largo: number, f: Fuego)
	local N = 5
	local lista: { { Vfx.Trozo } } = {}
	for i = 1, N * 2 do
		lista[i] = Vfx.cuerpo(f.pluma, f.claro, nil, f.vivo, 0.5)
	end
	local rios = { (Vfx.banda("FxCintaLlama", ancho / 2, largo, f.vivo, f.hondo, 2.4, 1.6, 0.3)), (Vfx.banda("FxCintaLlama", ancho / 2, largo, f.vivo, f.hondo, 2.4, 1.6, 0.3, true)) }
	local orillas = { Dibujo.parte(BLOQUE, V(0.34, 0.2, largo), LEJOS, f.luz[2], NEON, 0), Dibujo.parte(BLOQUE, V(0.34, 0.2, largo), LEJOS, f.luz[2], NEON, 0) }
	local k = ancho * 0.058
	local t = 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local c, d = lee()
		if not c or not d or t > 6 then
			for _, x in lista do
				Vfx.quita(x)
			end
			for _, x in orillas do
				x:Destroy()
			end
			rios[1]:Destroy()
			rios[2]:Destroy()
			return false
		end
		local base = CFrame.lookAt(V(c.X, PISO + 0.16, c.Z), V(c.X + d.X, PISO + 0.16, c.Z + d.Z))
		for i, x in orillas do
			table.insert(partes, x)
			table.insert(cfs, base * CFrame.new((i * 2 - 3) * ancho / 2, 0, 0))
		end
		for i, x in rios do
			table.insert(partes, x)
			table.insert(cfs, base * CFrame.new((i * 2 - 3) * ancho / 4, 0, 0))
		end
		for i = 1, N do
			local va = (t * 1.3 + i / N) % 1
			local tam = k * math.min(1, math.sin(va * math.pi) * 2.6)
			for lado = 1, 2 do
				Vfx.colocar(lista[i * 2 - 2 + lado], base * CFrame.new((lado * 2 - 3) * ancho * 0.2, 0.3, -(va - 0.5) * largo * 0.86) * CFrame.Angles(0, (lado * 2 - 3) * rad(48), 0), V(tam, tam, tam))
			end
		end
		return true
	end)
end
-- Las plumas que lanza: salen de la punta del ala, vuelan por su carril girando como taladro y con el fuego detrás, y se clavan al
-- final paradas como dardos (o en la columna que las detuvo); ahí tiemblan, se les va el rojo vivo y se deshacen en brasas. Las que
-- caen junto a la cámara van más chicas, que no tapen.
type Cuchilla = { de: Vector3, a: Vector3, dir: Vector3, largo: number, choca: boolean, giro: number }
local function cuchillas(lista: { Cuchilla }, rapidez: number, f: Fuego)
	local K, LARGA, ENTRA = 1.2, 9.6, 1.3 -- qué tan grandes; cuánto mide la pieza y cuánto se mete la punta
	local piezas: { { Vfx.Trozo } } = {}
	for i in lista do
		piezas[i] = Vfx.cuerpo(f.pluma, f.luz[2], nil, f.vivo, 0.62)
		Vfx.cola(piezas[i][1].p, "FxCintaLlama", 3, f.claro, f.hondo, 0.2)
	end
	local t, clavo: { boolean } = 0, {}
	local cam = workspace.CurrentCamera
	Pixel.animar(function(dt)
		t += dt
		local quedan = false
		for i, x in lista do
			local z = piezas[i]
			local vuela = x.largo / rapidez
			local q = t - vuela
			local cf: CFrame
			local tam = K
			if q < 0 then -- en el aire: deja el ala y se acomoda en su carril
				local u = t / vuela
				local enCarril = x.a + x.dir * (x.largo * u) + V(0, 3.4, 0)
				cf = CFrame.lookAlong(x.de:Lerp(enCarril, math.min(1, u * 3)), x.dir) * CFrame.Angles(0, 0, x.giro + t * 14)
				tam *= math.min(1, 0.4 + u * 4)
				quedan = true
			elseif q < 1.5 then -- clavada, vibrando
				local fin = x.a + x.dir * x.largo
				if not clavo[i] then
					clavo[i] = true
					local donde = V(fin.X, if x.choca then 4 else 0.6, fin.Z)
					Vfx.chispas(donde, (ARRIBA - x.dir).Unit, 4, 26, 40, f.claro, f.hondo)
					bocanada(f, donde, ARRIBA, 3, 2.6, 7, 30)
					if not x.choca then
						Vfx.piso("FxGrietas", fin, 1, 3.4, 1.5, f.vivo, { entra = 0.1, brillo = 2.4, alfa = { 0, 0, 0.3, 1 }, giro = x.giro })
						Pixel.cubos(donde, 2, BASALTO, 14, 0.8, 0.6, { hacia = (ARRIBA - x.dir).Unit, abre = 0.5, material = LISO })
					end
					if i % 3 == 1 then
						sonar("acero", fin, 1.5 + i * 0.05, 0.4)
					end
				end
				local hacia = if x.choca then x.dir else (x.dir - V(0, 1.8, 0)).Unit
				cf = CFrame.lookAlong(fin + (if x.choca then V(0, 3.6, 0) else CERO) - hacia * (LARGA * K / 2 - ENTRA), hacia) * CFrame.Angles(vibra(q, 0.22, 4, 40), vibra(q, 0.15, 4, 33), math.sin(x.giro * 3) * 0.4)
				tam *= (1 - math.clamp((q - 1.2) / 0.3, 0, 1)) * (if cam then math.clamp(((cam.CFrame.Position - cf.Position).Magnitude - 5) / 24, 0.15, 1) else 1) -- se consume
				for _, y in z do -- la capa al rojo vivo se enfría
					if y.luz and not y.tono then
						y.p.Transparency = 0.62 + 0.38 * math.clamp(q / 0.4, 0, 1)
					end
				end
				quedan = true
			else
				if z[1].p.Parent then
					pavesas(f, x.a + x.dir * x.largo + V(0, 1.5, 0), 3, 1, 9)
					Vfx.quita(z)
				end
				continue
			end
			Vfx.llevar(z, cf, V(tam, tam, tam))
		end
		return quedan
	end)
end
-- Una roca del cráter, tallada, para Pixel.trozos.
local function roca(k: number, cf: CFrame, v: Vector3, w: Vector3): Pixel.Trozo
	local partes: { BasePart }, rel: { CFrame } = {}, {}
	for i, x in Vfx.cuerpo("Roca" .. Dibujo.azar:NextInteger(1, 3), ROJO.vivo, TIZNE) do
		x.p.Size = x.tam * k
		x.p.CFrame = cf * CFrame.new(x.base * k)
		partes[i], rel[i] = x.p, CFrame.new(x.base * k)
	end
	return { partes = partes, rel = rel, cf = cf, v = v, w = w, medio = k * 0.6 }
end

-- ===== Lo de siempre =====
-- Hacia dónde mira: la cabeza salta al nuevo punto en una décima y ahí se queda uno o dos segundos.
local function mirar(j: Jefe, e: Suyo): Vector3
	local t = j.reloj
	local yaw, pitch = 0, 0
	local vista = j.vista
	if vista then
		local r = j.suelo:PointToObjectSpace(vista)
		if r.Z < 6 then
			yaw = math.clamp(math.deg(math.atan2(-r.X, -r.Z)), -70, 70)
			pitch = -math.clamp(math.deg(math.atan2(19 * j.k - r.Y, V(r.X, 0, r.Z).Magnitude)), -8, 38)
		end
	end
	local meta = V(pitch, yaw, e.ve.Z)
	if t > e.salta or math.abs(meta.Y - e.ve.Y) > 24 then
		local azar = Dibujo.azar
		e.salta = t + azar:NextNumber(0.9, 2)
		e.veDe, e.veEn = e.ve, t
		e.ve = V(pitch + azar:NextNumber(-3, 3), yaw + azar:NextNumber(-4, 4), azar:NextNumber(-9, 9))
		Marioneta.empujar(j, "cresta", V(azar:NextNumber(-60, 60), 0, azar:NextNumber(-40, 40)))
	end
	return e.veDe:Lerp(e.ve, Curva.pasa(tramo(t - e.veEn, 0, 0.11)))
end

local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo, t = j.propio, j.reloj
	local dos = j.fase == 2
	if j.gesto and not e.despierto then
		e.despierto, e.dormia = true, j.gesto.nombre == "alerta"
	end
	local r = raizDe(j, e)
	local abierto = r ~= nil and not j.muerto and j.fase ~= 3 and r:GetAttribute("Abierto") == true
	local v: number = math.clamp(Marioneta.resorte(j, "vencido", if abierto then 1 else 0, 1.7, 0.75, dt), 0, 1.1)
	local duerme: number = math.clamp(Marioneta.resorte(j, "duerme", if e.despierto then 0 else 1, 2, 1, dt), 0, 1)

	-- ¿va volando de un lado a otro? El servidor sólo lo desliza; aquí despega, planea y frena.
	local anda = math.clamp(j.velocidad / 9, 0, 1)
	e.andando = if j.velocidad > 2.5 then e.andando + dt else 0
	if e.volaba and anda < 0.3 then
		e.volaba, e.posa = false, t
	elseif anda > 0.6 then
		e.volaba = true
	end
	local vuela: number = math.clamp(Marioneta.resorte(j, "vuela", anda, 2.6, 0.8, dt), 0, 1)
	local frena = if e.volaba and j.velocidad < 11 then 1 - anda else 0
	local posado = t - e.posa -- desde que tocó el piso

	local b = t * (if dos then 2.7 else 2.1)
	local mirada = mirar(j, e)
	local jadeo = v * math.sin(t * 9.5)

	-- el cuerpo: respira; en vuelo se echa al frente; al posarse se hunde y se recupera
	local golpe = if posado < 0.6 then -1.5 * math.exp(-posado * 9) * math.cos(posado * 13) else 0
	C.pos = V(0, math.sin(b) * 0.25 + vuela * 3.4 + golpe - v * 1.1 + jadeo * 0.12 - duerme * 0.6, 0)
	C.giro = gira(-vuela * 30 + frena * 34 + math.sin(b + 0.6) * 1 - v * 16 + jadeo * 1.5 - duerme * 5, mirada.Y * 0.12, math.sin(b * 0.5) * 1.2)
	C.vuela = vuela
	C.garras = -frena * 0.9 -- al frenar, las garras por delante
	C.tiembla = 0

	-- las alas: recogidas a medias; en vuelo, un aletazo fuerte al despegar y luego planeo
	local quietas = if dos then ORGULLO else POSADA
	local respira = V(0, 0, math.sin(b - 0.5) * 3.5)
	local base = ala(quietas.h + respira, quietas.c + V(0, 0, math.sin(b - 1) * 3), quietas.m + V(0, 0, math.sin(b - 1.5) * 3))
	if t % 7.3 < 0.9 then -- cada tanto se reacomoda las alas
		local f = math.sin((t % 7.3) / 0.9 * math.pi)
		base = entreAlas(base, ala(quietas.h + V(0, 6, 16), quietas.c + V(0, 0, -14), quietas.m + V(0, 0, 10)), f)
	end
	if vuela > 0.02 then
		local ciclo = (e.andando / 0.6) % 1
		local fuerza = if e.andando < 0.6 then 1 else 0.35
		local volando = if frena > 0.3 then entreAlas(aleteo(ciclo, fuerza), FRENO, frena) else aleteo(ciclo, fuerza)
		base = entreAlas(base, volando, vuela)
	end
	base = entreAlas(base, CAIDA, math.min(v, 1))
	base = entreAlas(base, CAPULLO, duerme)
	C.homD, C.codD, C.manD = base.h + V(0, 0, math.sin(b * 0.5) * 1.2), base.c, base.m
	C.homI, C.codI, C.manI = base.h - V(0, 0, math.sin(b * 0.5) * 1.2), base.c, base.m
	C.abre = frena * 6 + vuela * 2 -- cuánto se separan las plumas

	-- cuello y cabeza
	C.cuello = V(math.sin(b - 1) * 2 + vuela * 12 - v * 9 - duerme * 12, 0, 0)
	C.cabeza = V(vuela * 16 - v * 20 + jadeo * 3 - duerme * 30, 0, 0)
	C.verA = (1 - duerme) * (1 - v * 0.8)
	C.mirada = mirada
	C.pico = 5 + math.max(0, math.sin(b * 0.7)) * 3 + v * (13 + jadeo * 6)
	C.cresta = math.sin(b * 0.8) * 2 + vuela * 26 + v * 16 + duerme * 30
	C.crestaAbre = math.sin(b * 0.6 + 1) * 4 - vuela * 5 - duerme * 6

	-- la cola: ondea; en vuelo va tendida; vencido, por el piso
	C.cola = -7 + math.sin(t * 1.5) * 3.5 + vuela * 16 + v * 14 + duerme * 14 - frena * 20
	C.colaAbre = math.sin(t * 0.9 + 2) * 3 - vuela * 6 + frena * 9 - duerme * 8
	C.colaLado = math.sin(t * 0.7) * 3
	C.colaRiza = math.sin(t * 1.5 - 1) * 4 - vuela * 6
	C.colaLuz = if e.despierto then 5 else 0 -- cuántos ojos de la cola arden

	-- luces: el corazón late; parpadea
	if t > e.parpadea then
		e.parpadea, e.parpado = t + Dibujo.azar:NextNumber(4, 7), t
	end
	local late = (t * (if dos then 1.35 else 1)) % 1
	C.late = (if late < 0.12 then late / 0.12 elseif late < 0.42 then 1 - (late - 0.12) / 0.3 else 0) * (0.12 + v * 0.1) * (1 - duerme)
	C.ojos = if t - e.parpado < 0.1 or duerme > 0.5 then 0 else 1
	C.apaga = math.max(duerme * 0.88, v * (if math.sin(t * 23) > 0.2 then 0.4 else 0.15))
	C.brillo = 0
	C.placas = v
	C.haloV = if dos then 20 else 0
	C.corona = 1 + math.sin(b * 1.3) * 0.03

	-- el huevo: se mece con cada latido, cada vez más rápido
	local huevo = t - e.nace
	local ritmo = 1.2 - 0.9 * math.clamp(huevo / 7, 0, 1)
	local pulso = (huevo % ritmo) / ritmo
	C.huevoY, C.huevoGiro, C.huevoAbre = 0, gira(0, 0, math.sin(pulso * math.pi * 2) * 3 * math.exp(-pulso * 2)), 0
	C.nucleo = 1 + (if pulso < 0.2 then pulso / 0.2 else math.max(0, 1 - (pulso - 0.2) / 0.5)) * 0.35
	C.cascara = math.clamp(huevo / 7, 0, 1) -- las juntas azules van ganando
	C.huevoTalla = 1
end

-- ===== De canales a postura =====
-- La pata de dos huesos que pisa en `meta` con la cadera en `cadera` (alto y fondo, en la escultura): cuánto giran muslo y caña.
local L1, L2 = (RODILLA - CADERA).Magnitude, (TOBILLO - RODILLA).Magnitude
local F1 = math.atan2(RODILLA.Z - CADERA.Z, RODILLA.Y - CADERA.Y)
local F2 = math.atan2(TOBILLO.Z - RODILLA.Z, TOBILLO.Y - RODILLA.Y)
local function pisar(cy: number, cz: number, my: number, mz: number): (number, number)
	local vy, vz = my - cy, mz - cz
	local d = math.clamp(math.sqrt(vy * vy + vz * vz), math.abs(L1 - L2) + 0.3, L1 + L2 - 0.02)
	local fv = math.atan2(vz, vy)
	local alfa = math.acos(math.clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1))
	local beta = math.acos(math.clamp((L2 * L2 + d * d - L1 * L1) / (2 * L2 * d), -1, 1))
	local function cerca(a: number): number -- el giro más corto
		return (a + math.pi) % (2 * math.pi) - math.pi
	end
	return cerca(fv + alfa - F1), cerca(fv - beta - F2)
end

local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo, k, t = j.propio, j.k, j.reloj
	local pose = j.pose
	local dos = j.fase == 2
	local azar = Dibujo.azar

	if j.fase == 3 then -- sólo el huevo
		local salto: Vector3 = Marioneta.resorte(j, "golpeado", CERO, 3, 0.3, dt)
		local tira = azar:NextUnitVector() * C.tiembla
		pose.HuevoAbajo = CFrame.new(V(tira.X * 0.2, C.huevoY, tira.Z * 0.2) * k) * C.huevoGiro * CFrame.Angles(salto.X * 0.4, 0, salto.Z * 0.4)
		pose.HuevoArriba = CFrame.new(0, (C.huevoAbre + math.min(1.2, salto.Magnitude * 2.4) + math.abs(tira.Y) * 0.4) * k, 0) * CFrame.Angles(tira.X * 0.05, 0, tira.Z * 0.05)
		j.tallas.HuevoNucleo = C.nucleo
		j.tallas.HuevoAbajo, j.tallas.HuevoArriba = C.huevoTalla, C.huevoTalla
		local azulea: number = C.cascara
		local brillo: number = math.clamp(C.brillo, 0, 1)
		pinta(e, "cascara", FUEGO:Lerp(AZUL, azulea):Lerp(BLANCO, brillo))
		pinta(e, "sello", AZUL:Lerp(BLANCO, math.max(brillo, (C.nucleo - 1) * 1.6)))
		pinta(e, "nucleo", BLANCO:Lerp(APAGADO, math.clamp(C.apaga, 0, 1)))
		return
	end

	-- el cuerpo; al aletear sube cuando las alas bajan y cae cuando suben
	local jalon: Vector3 = Marioneta.resorte(j, "golpeado", CERO, 3, 0.3, dt)
	local hD: Vector3 = Marioneta.resorte(j, "homD", C.homD, 5, 0.6, dt)
	local hI: Vector3 = Marioneta.resorte(j, "homI", C.homI, 5, 0.6, dt)
	local vuela: number = C.vuela
	local empuje: number = Marioneta.resorte(j, "empuje", -((hD.Z + hI.Z) / 2 + 20) * 0.05 * vuela, 3.2, 0.5, dt)
	local tira = azar:NextUnitVector() * C.tiembla
	local pos: Vector3 = C.pos + V(0, empuje, 0) + tira * 0.25
	local giro: CFrame = C.giro * CFrame.Angles(jalon.X * 0.6 + tira.Z * 0.02, 0, jalon.Z * 0.6 + tira.X * 0.02)
	pose.Torso = CFrame.new(pos * k) * giro

	-- hacia dónde se mueve (visto desde él): lo que cuelga se queda atrás
	local ahora = j.suelo * ((EJE + pos) * k)
	local antes = e.antes or ahora
	e.antes = ahora
	local vel = j.suelo:VectorToObjectSpace(ahora - antes) / (math.max(dt, 0.004) * k)
	if vel.Magnitude > 60 then
		vel = vel.Unit * 60
	end
	local va: Vector3 = Marioneta.resorte(j, "va", vel, 2, 0.7, dt)

	-- las patas: en el piso, las garras no se despegan; en el aire cuelgan o se recogen
	local cadera = giro * (CADERA - EJE) + EJE + pos
	local torsoX = -math.deg(math.asin(math.clamp(giro.LookVector.Y, -1, 1)))
	local m1, m2 = pisar(cadera.Y, cadera.Z, TOBILLO.Y, TOBILLO.Z)
	local garras: number = C.garras
	local cuelga = if garras < 0 then V(torsoX * -0.6 + garras * 58, -garras * 30, garras * -34) else V(-torsoX * 0.5 + 52 * garras + 12, 26 + 40 * garras, 20 + 30 * garras)
	local aire = math.clamp(vuela * 1.6, 0, 1)
	for _, x in LADOS do
		local desfase = math.sin(t * 2.3 + x.s) * 4 * aire
		local muslo = mezclar(math.deg(m1) - torsoX, cuelga.X + desfase, aire)
		local cana = mezclar(math.deg(m2 - m1), cuelga.Y, aire)
		pose["Muslo" .. x.q] = gira(muslo, 0, 0)
		pose["Pata" .. x.q] = gira(cana, 0, 0)
		pose["Garra" .. x.q] = gira(mezclar(-math.deg(m2), cuelga.Z, aire), 0, 0)
	end

	-- las alas: el hombro manda; el antebrazo y la mano llegan después (se doblan contra el aire), y las plumas al final, en fila
	local abre: number = C.abre
	for _, x in LADOS do
		local q, s = x.q, x.s
		local h = if s > 0 then hD else hI
		local lag = e.arrastre[q]
		lag[1] += (h - lag[1]) * (1 - math.exp(-13 * dt))
		lag[2] += (lag[1] - lag[2]) * (1 - math.exp(-13 * dt))
		local c: Vector3 = C["cod" .. q] + (lag[1] - h) * 0.75
		local m: Vector3 = C["man" .. q] + (lag[2] - lag[1]) * 0.9 + (lag[1] - h) * 0.35
		pose["Ala1" .. q] = gira(h.X, s * h.Y, s * h.Z)
		pose["Ala2" .. q] = gira(c.X, s * c.Y, s * c.Z)
		pose["Ala3" .. q] = gira(m.X, s * m.Y, s * m.Z)
		local lista = e.plumas[q]
		local previa = h.Z + c.Z * 0.6 + m.Z * 0.3
		local total = previa
		for i = 1, 12 do
			lista[i] += (previa - lista[i]) * (1 - math.exp(-(30 - i * 1.6) * dt))
			previa = lista[i]
			local abanica = (i - 6.5) / 5.5 * abre
			pose["Pluma" .. i .. q] = gira(0, 0, s * (math.clamp((lista[i] - total) * 0.5, -22, 22) + abanica + math.sin(t * 1.9 - i * 0.42 + s) * (0.8 + i * 0.16)))
		end
		if dos then
			pose["AlaLuz" .. q] = gira(0, 0, s * (math.clamp((lista[12] - total) * 0.6, -24, 24) + abre * 1.2 + math.sin(t * 2.4 + s) * 2))
		end
	end
	for nombre, cuando in e.faltan do -- las plumas que lanzó le vuelven a crecer
		local f = tramo(t, cuando, cuando + 0.4)
		j.tallas[nombre] = if t < cuando then 0.02 else Curva.rebota(f)
		if f >= 1 then
			e.faltan[nombre] = nil
			j.tallas[nombre] = 1
		end
	end

	-- cuello y cabeza: la onda sube tramo por tramo; la cabeza mira a saltitos
	local mirada: Vector3 = C.mirada * C.verA
	local cu: Vector3 = C.cuello
	local ca: Vector3 = C.cabeza
	for i = 1, 3 do
		local onda = math.sin(t * 2.1 - i * 0.55) * 1.4
		pose["Cuello" .. i] = gira(cu.X + onda + mirada.X * 0.14, cu.Y + mirada.Y * 0.16, cu.Z + mirada.Z * 0.1)
	end
	pose.Cabeza = gira(ca.X + mirada.X * 0.5, ca.Y + mirada.Y * 0.42, ca.Z + mirada.Z * 0.7)
	pose.Mandibula = gira(-C.pico, 0, 0)
	-- la cresta: se eriza o se acuesta, y tiembla cuando la cabeza salta
	local cr: Vector3 = Marioneta.resorte(j, "cresta", V(C.cresta + va.Z * -0.5, 0, C.crestaAbre), 3.4, 0.32, dt)
	for i = 1, 5 do
		local lado = if i == 1 then 0 elseif i % 2 == 0 then 1 else -1
		local fuera = if i >= 4 then 1 else 0.55
		pose["Cresta" .. i] = gira(cr.X * (1 + (i - 1) * 0.06) + math.sin(t * 2.6 + i) * 1.2, 0, -lado * cr.Z * fuera + cr.Y * 0.2)
	end
	if dos then
		local flota = math.sin(t * 1.7) * 0.15
		pose.Corona = CFrame.new(0, flota * k, 0) * gira(cr.X * 0.12, math.sin(t * 0.9) * 6, 0)
	end

	-- la cola: una cinta. Cada tramo persigue al anterior, y todo se queda atrás de hacia donde va el cuerpo
	local sube: number = C.cola + math.clamp(va.Y * 1.3, -26, 26) + math.clamp(va.Z * -0.35, -12, 12)
	local ladea: number = C.colaLado + math.clamp(va.X * 1.2, -30, 30) + math.deg(jalon.Z) * 3
	for i = 1, 5 do
		local onda = math.sin(t * 1.5 - i * 0.6) * 2.2
		local a1: number = Marioneta.resorte(j, "c1" .. i, sube + onda, 2.4, 0.5, dt)
		local a2: number = Marioneta.resorte(j, "c2" .. i, a1, 1.5, 0.4, dt)
		local a3: number = Marioneta.resorte(j, "c3" .. i, a2, 1.15, 0.36, dt)
		local l1: number = Marioneta.resorte(j, "l1" .. i, ladea, 1.7, 0.45, dt)
		local l2: number = Marioneta.resorte(j, "l2" .. i, l1, 1.1, 0.4, dt)
		local fi = rad(ABANICO_COLA[i])
		local eje = V(math.cos(fi), 0, -math.sin(fi))
		local riza: number = C.colaRiza
		pose["Cola" .. i] = gira(a1, (i - 3) * C.colaAbre * 0.5 + l1, 0)
		pose["ColaMedia" .. i] = CFrame.fromAxisAngle(eje, rad(math.clamp((a2 - a1) * 1.1 + riza * 0.6, -40, 40))) * gira(0, (l2 - l1) * 0.7, 0)
		pose["ColaOjo" .. i] = CFrame.fromAxisAngle(eje, rad(math.clamp((a3 - a2) * 1.3 + riza, -46, 46))) * gira(0, (l2 - l1) * 0.5, 0)
	end

	-- el pecho: el corazón late; con la guardia abierta las placas se separan y el corazón se asoma
	local placas: number = C.placas
	j.tallas.Corazon = 1 + C.late
	pose.Corazon = CFrame.new(0, 0, -0.5 * placas * k)
	for _, x in LADOS do
		pose["Placa" .. x.q] = CFrame.new(x.s * 0.4 * placas * k, 0, 0) * CFrame.Angles(jalon.X * 0.3, x.s * rad(-7) * placas, jalon.Z * 0.3)
	end

	-- el halo: gira a su espalda; cuando se suelta, va por su cuenta
	if dos then
		e.halo += dt * C.haloV
		local suelto = e.haloSuelto
		if suelto then
			j.libre.Halo = suelto * CFrame.Angles(0, 0, rad(e.halo))
		else
			pose.Halo = gira(0, 0, e.halo)
		end
		j.tallas.Corona = C.corona
	end

	-- luces
	local azul = e.azul
	local apaga: number, brillo: number = math.clamp(C.apaga, 0, 1), math.clamp(C.brillo, 0, 1)
	local pulso = 0.5 + 0.5 * math.sin(t * (if dos then 4.2 else 2.6))
	local viva = FUEGO:Lerp(AZUL, azul)
	local clara = CLARO:Lerp(BLANCO, azul)
	Marioneta.luz(j, T_FUEGO, viva:Lerp(clara, math.clamp(pulso * 0.16 + brillo * 0.8, 0, 1)):Lerp(APAGADO, apaga))
	Marioneta.luz(j, T_LLAMA, LLAMA:Lerp(BLANCO, azul):Lerp(BLANCO, math.clamp(C.late * 3 + brillo, 0, 1)):Lerp(APAGADO, math.clamp(C.apagaCorazon or apaga * 0.6, 0, 1)))
	Marioneta.luz(j, T_OJOS, if C.ojos > 0.5 then OJOS:Lerp(BLANCO, azul * 0.5) else APAGADO)
	local arden: number = C.colaLuz
	for i = 1, 5 do
		local suyo = math.clamp(arden - (i - 1), 0, 1)
		local guino = if (t * 0.8 + i * 0.37) % 3 < 0.12 then 0.5 else 0
		pinta(e, "cola" .. i, APAGADO:Lerp(viva:Lerp(clara, math.clamp(brillo + guino, 0, 1)), suyo * (1 - apaga)))
	end
	if dos then
		local fuerza = math.clamp(e.haloFuerza, 0, 1)
		pinta(e, "halo", FRIO:Lerp(BLANCO, fuerza * (1 - apaga * 0.8)))
		pinta(e, "corona", BLANCO:Lerp(FRIO, apaga * 0.8))
		pinta(e, "alaLuz", BLANCO:Lerp(FRIO, apaga * 0.8))
	end

	if not e.arde and e.despierto and not e.viendo and not e.muriendo then
		e.arde = true
		encender(j, e)
	end
	-- brasas cuadradas que se le caen de las plumas
	if t > e.brasa and apaga < 0.5 and not j.muerto then
		e.brasa = t + (if dos then 0.16 else 0.26)
		local s = if azar:NextNumber() < 0.5 then 1 else -1
		local p = Marioneta.lugar(j, if s > 0 then "Ala2D" else "Ala2I", V(s * azar:NextNumber(8, 20), azar:NextNumber(9, 15), 0))
		Pixel.cubos(p, 1, lumbre(j), 2.5, 0.42, 1.1, { cae = if dos then -7 else 5, sube = 0.5 })
	end
end

-- ===== Lo que hace =====
local acciones: { [string]: Marioneta.Accion } = {}
local function suma(a: CFrame, b: CFrame): CFrame
	return a * b
end

-- Alguien entra: dormía de pie, envuelto en sus alas. Una brasa en el pecho, la cabeza salta, abre las alas de golpe, la cola se
-- levanta encendiendo sus ojos uno por uno, y grita.
acciones.alerta = {
	sigue = 0.9, entra = 0.1, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local T = t + g.dur -- desde que empezó
		local abre = claves(T, { { 0.85, 0 }, { 1, 1, "cae" } }) -- las alas, de golpe
		local a = entreAlas(CAPULLO, ala(CAPULLO.h + V(6, 8, -4), CAPULLO.c + V(0, 8, 0), CAPULLO.m), claves(T, { { 0.5, 0 }, { 0.85, 1 } })) -- se aprieta antes de abrir
		a = entreAlas(a, entreAlas(ALZADA, ABIERTA, claves(t, { { -0.3, 0 }, { 0.5, 0.5 }, { 0.9, 0.8 } })), abre)
		ponAlas(C, a, 1)
		C.abre = abre * (9 - 5 * tramo(t, 0.3, 0.9))
		local grita = claves(t, { { -0.16, 0 }, { 0, 1, "cae" }, { 0.5, 1 }, { 0.85, 0 } })
		local toma = claves(t, { { -0.42, 0 }, { -0.16, 1, "suave" }, { 0, 0, "cae" } }) -- toma aire
		C.pos = V(0, claves(T, { { 0, -0.6 }, { 0.5, -0.6 }, { 0.85, -1.5, "suave" }, { 1.02, 1.6, "frena" }, { 1.3, 0.4, "suave" } }) + toma * 0.8 - grita * 0.7, toma * 0.9 - grita * 1.8)
		C.giro = gira(claves(T, { { 0, -5 }, { 0.85, -10 }, { 1, 9, "frena" }, { 1.3, 4 } }) + toma * 8 - grita * 16, 0, 0)
		C.cuello = V(claves(T, { { 0, -12 }, { 0.36, -12 }, { 0.46, 3, "pasa" } }) + toma * 6 - grita * 8, 0, 0)
		C.cabeza = V(claves(T, { { 0, -30 }, { 0.36, -30 }, { 0.46, 0, "pasa" } }) + toma * 10 + grita * 12, 0, 0)
		C.verA = tramo(T, 0.36, 0.46)
		C.pico = 4 + grita * 22
		C.ojos = if T > 0.42 then 1 else 0
		C.apaga = claves(T, { { 0, 0.88 }, { 0.4, 0.8 }, { 0.46, 0.45 }, { 0.9, 0.4 }, { 1.02, 0 } })
		C.apagaCorazon = claves(T, { { 0, 0.9 }, { 0.3, 0 } }) -- la brasa del pecho, antes que nada
		C.late = claves(T, { { 0, 0 }, { 0.26, 0.5, "cae" }, { 0.5, 0.1 } }) + grita * 0.3
		C.brillo = claves(T, { { 0.9, 0 }, { 1.02, 0.9 }, { 1.3, 0.2 } }) + grita * 0.7
		C.cresta = claves(T, { { 0, 30 }, { 0.4, 26 }, { 0.5, 6, "pasa" }, { 0.92, 10 }, { 1.04, -16, "frena" } }) - grita * 6
		C.crestaAbre = claves(T, { { 0.9, -6 }, { 1.06, 10, "frena" } })
		C.cola = claves(T, { { 0, 7 }, { 0.95, 9 }, { 1.3, -38, "pasa" } }) + grita * 6
		C.colaAbre = claves(T, { { 0.95, -8 }, { 1.3, 9, "pasa" } })
		C.colaRiza = claves(T, { { 0.95, 0 }, { 1.3, -14 } })
		C.colaLuz = (T - 1.02) / 0.075 -- uno por uno
		C.tiembla = claves(T, { { 0.5, 0 }, { 0.85, 0.5 }, { 0.9, 0 } }) + grita * 0.5 * (1 - tramo(t, 0.3, 0.6))
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			local e: Suyo = j.propio
			e.dormia = false
			local p = corazonDe(j)
			sonar("latido", p, 0.8, 1.2)
			Vfx.halo(p, 9, ROJO.vivo, 0.7, 1.4)
			pavesas(ROJO, p, 8, 2, 7)
		end },
		{ t = -1.12, haz = function(j: Jefe)
			sonar("chasquido", picoDe(j), 1.3, 0.9)
		end },
		{ t = -0.6, haz = function(j: Jefe)
			local p = pie(j, 0, 0)
			local frente = j.suelo.LookVector
			Pixel.polvo(p, 12, 2.4, 22, CENIZA)
			Vfx.piso("FxOndas", p, 6, 30, 0.6, ROJO.vivo, { entra = 0.5, brillo = 1.6 })
			Vfx.rachas(p + V(0, 5, 0), frente, 8, 7, 46, 50, ROJO.claro)
			plumas(ROJO, corazonDe(j), 14, 26, 8)
			sonar("soplo", p, 0.6, 1.4)
			sonar("viento", p, 1.2, 0.9)
			Dibujo.sacudir(0.5, p)
			for i = 1, 5 do
				Dibujo.espera(0.12 + i * 0.075, function()
					if not j.muerto then
						sonar("chasquido", Marioneta.lugar(j, "ColaOjo" .. i, OJOS_COLA[i]), 0.9 + i * 0.12, 0.6)
					end
				end)
			end
		end },
		{ t = 0, haz = function(j: Jefe)
			local p, suelo = picoDe(j), pie(j, 0, 0)
			local grito = (j.suelo.LookVector + V(0, 0.12, 0)).Unit
			Vfx.piso("FxSelloFenix", suelo, 5, 21, 1.7, ROJO.vivo, { entra = 0.3, gira = 1.4, brillo = 2.4, alfa = { 0, 0, 0.1, 1 } })
			Vfx.piso("FxGrietas", suelo, 6, 19, 1.6, ROJO.hondo, { entra = 0.16, brillo = 2.4, alfa = { 0, 0, 0.3, 1 } })
			Vfx.brota(ROJO.anillo, CFrame.new(suelo - V(0, 0.4, 0)), V(1.25, 1.1, 1.25), { entra = 0.13, queda = 0.75, calor = 0.1, ardor = ROJO.vivo, sale = "apaga", desde = V(0.5, 0.05, 0.5) })
			Vfx.fogonazo(p + grito * 3, 8, ROJO.vivo, 0.3)
			for i = 0, 3 do -- el grito se ve: aros que se abren
				Dibujo.espera(i * 0.11, function()
					Vfx.aro(p + grito * (3 + i * 3), grito, 3 + i * 1.2, ROJO.vivo, 0.34, 1.6)
				end)
			end
			bocanada(ROJO, suelo + V(0, 1, 0), ARRIBA, 12, 5, 16, 30, 13)
			pavesas(ROJO, suelo + V(0, 2, 0), 16, 12, 16)
			plumas(ROJO, corazonDe(j), 12, 30, 6)
			sonar("chillido", p, 0.8, 1.5)
			sonar("rugido", p, 1.35, 0.7)
			Dibujo.sacudir(0.9, p)
		end },
	},
}

-- ===== Estela de ceniza =====
-- Por dónde va en cada momento, en el mundo. `T`: segundos desde que empezó la primera pasada.
type Franja = { o: Vector3, d: Vector3, medio: number }
local BAJO, ALTO = 10.6, 56
local AGACHA = 0.24 -- lo que se agacha antes de despegar
local function alturaDe(s: number, medio: number): number
	local f = math.clamp((math.abs(s) - (medio - 19)) / 21, 0, 1)
	return BAJO + (ALTO - BAJO) * f ^ 1.55
end
local function enFranja(f: Franja, s: number): Vector3
	local p = f.o + f.d * s
	return V(p.X, alturaDe(s, f.medio), p.Z)
end
local function curva(a: Vector3, b: Vector3, c: Vector3, f: number): Vector3
	return a:Lerp(b, f):Lerp(b:Lerp(c, f), f)
end
local function franjaDicha(e: Suyo, n: number, serie: number): Franja?
	local o, d = dicho(e, "EstelaO" .. n), dicho(e, "EstelaD" .. n)
	if o and d and d.Y == serie then
		return { o = V(o.X, 0, o.Z), d = V(d.X, 0, d.Z).Unit, medio = o.Y }
	end
	return nil
end
type Vuelo = { de: Vector3, f1: Franja?, f2: Franja?, fin: Vector3?, mira: Vector3?, rumbo: Vector3, pasada: number, vuelta: number, baja: number, vuelo: number, rapido: number, dos: boolean, sale: Vector3 }
local function dondeVa(x: Vuelo, T: number, dur: number): Vector3
	local f1 = x.f1
	local sale = x.sale
	if T < 0 or not f1 then -- despega hacia la orilla, de espaldas a quien persigue
		local T0 = T + dur
		if T0 < AGACHA then -- se agacha para saltar
			return x.de - V(0, 1.5 * math.sin(T0 / AGACHA * math.pi * 0.5), 0)
		end
		local f = math.clamp((T0 - AGACHA) / (dur - AGACHA), 0, 1)
		return curva(x.de - V(0, 1.5, 0), x.de:Lerp(sale, 0.25) + V(0, 34, 0), sale, f * (0.45 + 0.55 * f))
	end
	local ultima: Franja = f1
	if T < x.pasada then
		return enFranja(f1, -x.vuelo + x.rapido * T)
	end
	local despues = T - x.pasada
	if x.dos then
		local f2 = x.f2
		if f2 then
			ultima = f2
			if despues < x.vuelta then -- da la vuelta por fuera, allá arriba
				local a, b = enFranja(f1, x.vuelo), enFranja(f2, -x.vuelo)
				local afuera = (a + b) / 2 - f1.o
				return curva(a, a:Lerp(b, 0.5) + V(afuera.X, 0, afuera.Z).Unit * 30 + V(0, 14, 0), b, Curva.suave(despues / x.vuelta))
			elseif despues < x.vuelta + x.pasada then
				return enFranja(f2, -x.vuelo + x.rapido * (despues - x.vuelta))
			end
			despues -= x.vuelta + x.pasada
		end
	end
	-- regresa y se posa sobre su franja, patinando
	local a = enFranja(ultima, x.vuelo)
	local posa = x.fin or (ultima.o + ultima.d * math.min(ultima.medio - 26, 40))
	posa = V(posa.X, 0, posa.Z)
	local mira = x.mira or -ultima.d
	local toca = posa - mira * 7
	local f = despues / x.baja
	if f < 0.7 then
		-- de frente a quien persiguió: si se posa antes que él, da la vuelta en el aire
		local medio = if mira:Dot(ultima.d) < 0 then a:Lerp(toca, 0.2) + ultima.d * 22 + V(0, 16, 0) else posa - mira * 44 + V(0, 20, 0)
		return curva(a, medio, V(toca.X, 9.9, toca.Z), Curva.suave(f / 0.7))
	end
	local patina = Curva.frena(math.clamp((f - 0.7) / 0.3, 0, 1))
	local p = toca:Lerp(posa, patina)
	return V(p.X, 9.55 - 0.9 * math.sin(math.min(1, (f - 0.7) / 0.3) * math.pi) * 0.6, p.Z)
end
acciones.estela = {
	sigue = 16, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local d, k = g.d, j.k
		local x: Vuelo = d.vuelo0
		if not d.vuelo0 then
			local rumbo = j.suelo.LookVector
			local de: Vector3 = if typeof(d.de) == "Vector3" then d.de else j.suelo.Position
			de = V(de.X, 9.55, de.Z)
			x = { de = de, f1 = nil :: Franja?, f2 = nil :: Franja?, fin = nil :: Vector3?, mira = nil :: Vector3?, rumbo = rumbo, pasada = 2 * ((d.vuelo or 75) :: number) / ((d.rapido or 65) :: number), vuelta = (d.vuelta or 1) :: number, baja = (d.baja or 1.1) :: number, vuelo = (d.vuelo or 75) :: number, rapido = (d.rapido or 65) :: number, dos = d.dos == true, sale = de - rumbo * 70 + V(0, ALTO - 9.55, 0) }
			d.vuelo0 = x
		end
		if not x.f1 then
			x.f1 = franjaDicha(e, 1, d.serie)
		end
		if x.dos and not x.f2 then
			x.f2 = franjaDicha(e, 2, d.serie)
		end
		if x.f1 then
			x.fin, x.mira = dicho(e, "EstelaP") or x.fin, dicho(e, "EstelaM") or x.mira
		end
		local f1 = x.f1
		if f1 then -- ya se sabe por dónde: el punto de salida se va a su lugar
			x.sale = x.sale:Lerp(enFranja(f1, -x.vuelo), 1 - math.exp(-9 / 60))
			if t > -0.08 then
				x.sale = enFranja(f1, -x.vuelo)
			end
		end
		local total = x.pasada + (if x.dos then x.vuelta + x.pasada else 0)
		local enPiso0 = total + x.baja
		local jadea: number = d.jadea or 2.5
		local w = if t < enPiso0 + jadea then 1 else 1 - tramo(t, enPiso0 + jadea, enPiso0 + jadea + 0.5)
		if w <= 0 then
			return
		end
		if t >= enPiso0 then -- ya aterrizó: jadea donde está (lo pone el reposo con la guardia abierta)
			return
		end
		-- el cuerpo va por su camino, sin importar dónde lo tenga el servidor
		local p, antes, luego = dondeVa(x, t, g.dur), dondeVa(x, t - 0.04, g.dur), dondeVa(x, t + 0.04, g.dur)
		local va = luego - antes
		local llano = V(va.X, 0, va.Z)
		local rumbo = if llano.Magnitude > 0.05 then llano.Unit else x.rumbo
		local sube = math.deg(math.atan2(va.Y, math.max(llano.Magnitude, 0.01)))
		local toca = tramo(t, enPiso0 - x.baja * 0.42, enPiso0 - x.baja * 0.3) -- ya viene a posarse: se endereza y frena
		local despega = tramo(t, -g.dur + AGACHA, -g.dur + AGACHA + 0.25)
		if t < 0 then -- sube viendo todavía hacia quien persigue, y gira al tomar altura
			rumbo = (x.rumbo:Lerp(rumbo, Curva.suave(tramo(t, -g.dur + 0.15, -0.25)))).Unit
		end
		local inclina = math.clamp((sube - 90) * 0.52, -78, -6) * despega * (1 - toca) + toca * 22
		-- se ladea al dar vuelta
		local mas = dondeVa(x, t + 0.12, g.dur) - luego
		local tuerce = math.clamp(math.deg(math.atan2(va.X * mas.Z - va.Z * mas.X, va.X * mas.X + va.Z * mas.Z)) * 2.4, -38, 38)
		local ladeo: number = Marioneta.resorte(j, "ladeo", tuerce, 2.4, 0.8, 1 / 60)
		local mundo = CFrame.lookAlong(p, rumbo) * gira(inclina, 0, -ladeo)
		local suyo = j.suelo:ToObjectSpace(mundo)
		C.pos = suyo.Position / k - EJE
		C.giro = suyo.Rotation
		C.vuela = 1
		-- alas: dos aletazos para despegar; en la pasada, tendidas; al subir, aletea; al posarse, frena
		local a: Ala
		local bajando = t >= 0 and sube < -14
		if t < 0 then
			local T0 = t + g.dur
			a = if T0 < AGACHA then entreAlas(POSADA, ALZADA, Curva.suave(T0 / AGACHA)) else aleteo(((T0 - AGACHA) / 0.44) % 1, 1)
		elseif toca > 0 then
			a = entreAlas(PLANEO, FRENO, toca)
		elseif bajando then
			a = entreAlas(PLANEO, PICADA, math.clamp((-sube - 14) / 30, 0, 1))
		elseif sube > 16 then
			a = aleteo((t / 0.42) % 1, 0.8)
		else
			a = PLANEO
		end
		ponAlas(C, a, 1)
		C.homD += V(0, 0, -ladeo * 0.3)
		C.homI += V(0, 0, ladeo * 0.3)
		C.abre = 2 + toca * 7
		C.garras = if toca > 0 then -toca elseif t < 0 then 0.2 else 0.75
		if t < -g.dur + AGACHA then -- todavía en el piso
			C.vuela, C.garras = 0, 0
			C.giro = suyo.Rotation * gira(-14 * Curva.suave((t + g.dur) / AGACHA), 0, 0)
		end
		C.cuello = V(mezclar(11, 0, toca), 0, 0)
		C.cabeza = V(mezclar(14, -6, toca) + math.clamp(sube * 0.25, -10, 14), 0, ladeo * 0.3)
		C.verA = 0.25
		local grita = if t > 0 and t < total then 1 else 0
		C.pico = 6 + 18 * grita
		C.cresta = 26 - toca * 34
		C.crestaAbre = -4
		C.cola = 8 - toca * 26
		C.colaAbre = -4 + toca * 12
		C.colaRiza = -4
		C.brillo = 0.5 * grita
		-- lo que deja a su paso: lenguas de fuego en la franja y chispas en las puntas de las alas
		local f = fuegoDe(j)
		if t > 0 and t < total and p.Y < 17 and j.reloj > e.chispa then
			e.chispa = j.reloj + 0.08
			d.van = (d.van or 0) + 1
			local suelo = enPiso(j, p - rumbo * 7)
			local s = if d.van % 2 == 0 then 1 else -1
			local lado = V(-rumbo.Z, 0, rumbo.X) * (s * Dibujo.azar:NextNumber(2.4, 5))
			lengua(f, if d.van % 5 == 0 then 2 else 1, suelo + lado, Dibujo.azar:NextNumber(0.8, 1.25), 0.3, s * 0.2)
			bocanada(f, suelo + V(0, 1, 0), (ARRIBA * 1.2 - rumbo).Unit, 2, 4.5, 16, 40, 4)
			if d.van % 3 == 0 then
				Vfx.piso("FxGrietas", suelo, 3, 7, 1.2, f.vivo, { entra = 0.1, brillo = 2.4, alfa = { 0, 0, 0.4, 1 }, giro = d.van })
				Pixel.cubos(suelo + lado, 2, BASALTO, 20, 1, 0.8, { hacia = (ARRIBA + rumbo * 0.5).Unit, abre = 0.5, material = LISO })
			end
			if d.van % 4 == 1 then -- la cabeza va rompiendo el aire, como un cometa
				Vfx.aro(picoDe(j) + rumbo * 2, rumbo, 6.5, f.claro, 0.34, 1.6)
			end
		end
		if not d.toco and t > enPiso0 - x.baja * 0.3 then -- las garras tocan: surco, piedras y ceniza
			d.toco = true
			local suelo = enPiso(j, p)
			Vfx.crater(suelo, 8, f.vivo, TIZNE, 1.1)
			Vfx.piso("FxOndas", suelo, 4, 24, 0.6, f.vivo, { entra = 0.55, brillo = 2 })
			bocanada(f, suelo + V(0, 1, 0), -rumbo, 6, 4.5, 26, 60, 5)
			pavesas(f, suelo + V(0, 1, 0), 10, 9, 14)
			plumas(f, p, 8, 20, 6)
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			local p, f = pie(j, 0, 0), fuegoDe(j)
			sonar("soplo", p, 0.7, 1.3)
			sonar("chillido", picoDe(j), 1.1, 1)
			Dibujo.espera(AGACHA, function() -- el salto: un anillo de ceniza y fuego donde estaba
				Pixel.polvo(p, 12, 2.4, 24, CENIZA)
				Vfx.piso("FxOndas", p, 3, 20, 0.55, f.vivo, { entra = 0.5, brillo = 2 })
				bocanada(f, p + V(0, 1, 0), ARRIBA, 8, 5, 34, 30, 5)
				plumas(f, p + V(0, 8, 0), 10, 16, 6)
				Dibujo.sacudir(0.5, p)
			end)
			-- mientras vuela arden las puntas de sus alas, su cola y el aire que deja atrás
			local acabo = false
			local function vuela(lee: () -> Vector3): () -> CFrame?
				return function(): CFrame?
					acabo = acabo or j.gesto ~= g or j.muerto or g.d.toco == true
					return if acabo then nil else CFrame.lookAlong(lee(), j.suelo.LookVector)
				end
			end
			for _, s in { 1, -1 } do
				local punta = guia(vuela(function()
					return puntaDeAla(j, s)
				end), 0.8)
				Vfx.cola(punta, "FxCintaLlama", 3.4, f.claro, f.hondo, 0.55)
			end
			local pecho = guia(vuela(function()
				return Marioneta.lugar(j, "Torso", V(0, 12, 4))
			end), 0.8)
			Vfx.cola(pecho, "FxCintaLlama", 9, f.vivo, f.hondo, 0.4, false, 0.75)
			Vfx.prende(pecho, NADA, "FxHalo", { cada = 7, dura = g.dur + 9, color = f.vivo, tam = { 15, 20, 12 }, vida = { 0.28 }, vel = { 0 }, alfa = { 0.75, 0.55, 1 }, brillo = 1.2, suma = 1 })
			Vfx.prende(pecho, NADA, "FxLlamarada", { cada = 16, dura = g.dur + 9, color = f.hondo, color2 = f.claro, tam = { 3, 6, 4 }, vida = { 0.3, 0.6 }, vel = { 2, 8 }, abre = 180, sube = 5, giro = { -30, 30 }, brillo = 2, suma = 0.7 })
			-- mientras persigue: flechas que corren por donde va a pasar
			local de = j.suelo.Position
			local desde = j.reloj
			local e: Suyo = j.propio
			flechas(function(): (Vector3?, Vector3?)
				if j.gesto ~= g or j.muerto or j.reloj > desde + g.dur then
					return nil, nil
				end
				local f = franjaDicha(e, 1, g.d.serie)
				if f then
					return f.o, f.d
				end
				local punto = g.punto
				if not punto then
					return nil, nil
				end
				local hacia = V(punto.X - de.X, 0, punto.Z - de.Z)
				return punto, if hacia.Magnitude > 1 then hacia.Unit else j.suelo.LookVector
			end, 10, 60, f)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = picoDe(j)
			sonar("chillido", p, 0.7, 1.3)
			sonar("viento", p, 1.5, 1.2)
			sonar("propulsor", p, 0.8, 0.8)
		end },
	},
}

-- ===== Abanico de cuchillas ===== : echa atrás un ala, se congela y barre; enseguida la otra.
local function carriles(tanda: number, abre: number): { number } -- igual que en el servidor
	local lista = {}
	local n = if tanda % 2 == 1 then 7 else 6
	for i = 1, n do
		lista[i] = (i - (n + 1) / 2) * abre / 6
	end
	return lista
end
local function lanzar(j: Jefe, g: Gesto, tanda: number)
	local e: Suyo = j.propio
	local d = g.d
	local s = if tanda % 2 == 1 then 1 else -1
	local q = if s > 0 then "D" else "I"
	local f = fuegoDe(j)
	local desde, frente = j.suelo.Position, j.suelo.LookVector
	desde = V(desde.X, j.suelo.Y, desde.Z)
	local punta = puntaDeAla(j, s)
	local largos: { number } = (d.largos or {})[tanda] or {}
	local lista: { Cuchilla } = {}
	for i, grados in carriles(tanda, d.abre or 100) do
		local dir = CFrame.Angles(0, rad(grados), 0) * frente
		local largo = largos[i] or 46
		local cerca: number = d.cerca or 8
		if largo > cerca + 2 then
			table.insert(lista, { de = punta, a = desde + dir * cerca, dir = dir, largo = largo - cerca, choca = largo < 45, giro = i * 1.3 })
		end
	end
	cuchillas(lista, d.filo or 80, f)
	-- las primarias se van con el barrido y le vuelven a crecer
	if j.fase == 1 then
		for n, i in PRIMARIAS do
			e.faltan["Pluma" .. i .. q] = j.reloj + 1.1 + n * 0.07
		end
	else
		e.faltan["AlaLuz" .. q] = j.reloj + 0.45
	end
	-- el ala barre y deja una hoz de fuego en el aire
	Vfx.tajo(CFrame.lookAlong(desde + V(0, 7.5, 0), frente) * CFrame.Angles(rad(-7), 0, s * 0.2), 17, -s * 125, s * 58, 7, f.vivo:Lerp(f.claro, 0.4), f.vivo, 0.42, { fondo = f.hondo, entra = 0.1, crece = 1.18 })
	Vfx.estrella(punta, 7, f.claro, 0.25)
	bocanada(f, desde + frente * 9 + V(0, 5, 0), frente, 7, 4.5, 38, 50, 3)
	plumas(f, desde + frente * 10 + V(0, 6, 0), 6, 24, 4)
	sonar("tajo", punta, 1.25, 1.2)
	sonar("filo", punta, 1.1 + tanda * 0.1, 1)
	Dibujo.sacudir(0.35, punta)
end
acciones.abanico = {
	sigue = 2.6, entra = 0.14, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local tandas, entre = g.d.tandas or 2, g.d.entre or 0.7
		local fin = (tandas - 1) * entre + 0.55
		local w = 1 - tramo(t, fin, fin + 0.4)
		if w <= 0 then
			return
		end
		local tuerce, baja, adelante = 0, 0, 0
		for n = 1, tandas do
			local s = if n % 2 == 1 then 1 else -1
			local q = if s > 0 then "D" else "I"
			local u = t - (n - 1) * entre -- respecto a su barrido
			local desde = if n == 1 then -g.dur else -entre
			if u >= desde and u < 0.6 then
				-- hacia atrás y arriba, quieta un instante, y barre al frente
				local atras = claves(u, { { desde, 0 }, { -0.14, 1, "suave" }, { -0.1, 1.04 }, { 0, 0, "cae" } })
				local barre = claves(u, { { -0.1, 0 }, { 0.02, 1, "cae" }, { 0.12, 1.12, "frena" }, { 0.32, 0.85, "suave" }, { 0.6, 0, "suave" } })
				local a = entreAlas(if j.fase == 2 then ORGULLO else POSADA, ala(V(-20, -40, 36), V(0, -10, 20), V(0, -6, 20)), atras)
				a = entreAlas(a, ala(V(22, 62, -30), V(0, 22, -8), V(0, 16, -4)), math.min(barre, 1.12))
				ponAlas(C, a, w, q)
				tuerce += s * (-26 * atras + 18 * barre)
				baja += -0.7 * atras + -1.1 * barre
				adelante += 0.9 * atras - 1.6 * barre
			end
		end
		pon(C, "pos", V(0, baja, adelante), w)
		pon(C, "giro", gira(adelante * 6, tuerce, tuerce * 0.16), w)
		pon(C, "cabeza", V(-4, -tuerce * 0.55, tuerce * 0.1), w) -- la cabeza no se va con el cuerpo: sigue viéndote
		pon(C, "cuello", V(2, -tuerce * 0.12, 0), w)
		pon(C, "pico", 9, w)
		pon(C, "cresta", -10, w)
		pon(C, "cola", -8 - math.abs(tuerce) * 0.2, w)
		pon(C, "colaLado", -tuerce * 0.9, w)
		pon(C, "abre", 5, w)
		C.brillo = math.max(0, 1 - math.abs(t % entre - entre) * 3) * 0.6 * w
	end,
	marcas = (function(): { Marioneta.Marca }
		local lista: { Marioneta.Marca } = {
			{ t = -9, haz = function(j: Jefe)
				local f = fuegoDe(j)
				Vfx.junta(puntaDeAla(j, 1), 8, 10, f.vivo, 0.7)
				Vfx.halo(puntaDeAla(j, 1), 8, f.vivo, 0.8, 1.2)
				sonar("magia", puntaDeAla(j, 1), 1.4, 0.8)
			end },
		}
		for n = 1, 4 do
			table.insert(lista, { t = (n - 1) * 0.7 - 0.13, haz = function(j: Jefe, g: Gesto)
				if n <= (g.d.tandas or 2) then
					local f, p = fuegoDe(j), puntaDeAla(j, if n % 2 == 1 then 1 else -1)
					Vfx.estrella(p, 6, f.claro, 0.16)
					bocanada(f, p, ARRIBA, 3, 3, 8, 60)
				end
			end })
			table.insert(lista, { t = (n - 1) * 0.7, haz = function(j: Jefe, g: Gesto)
				if n <= (g.d.tandas or 2) then
					lanzar(j, g, n)
				end
			end })
		end
		return lista
	end)(),
}

-- ===== Vendaval ===== : se alza y da aletazos que mandan olas de brasas. Al último se queda sin aire.
local function alAletear(n: number): (Jefe, Gesto) -> ()
	return function(j: Jefe, g: Gesto)
		if n > (g.d.aleteos or 3) then
			return
		end
		local f = fuegoDe(j)
		local p, centro, frente = pie(j, 0, -9), pie(j, 0, 0), j.suelo.LookVector
		-- cada ala deja su hoz de fuego, de arriba hacia el frente
		for _, x in LADOS do
			Vfx.tajo(CFrame.lookAlong(centro + V(0, 10, 0) + frente * 5, frente) * CFrame.Angles(rad(62), x.s * rad(-10), 0), 17, -x.s * 18, -x.s * 146, 7, f.vivo:Lerp(f.claro, 0.35), f.vivo, 0.42, { fondo = f.hondo, entra = 0.1, crece = 1.22 })
		end
		Vfx.rachas(p + V(0, 4, 0), frente, 9, 9, 60, 45, f.vivo:Lerp(f.claro, 0.3))
		Vfx.piso("FxOndas", p, 4, 19, 0.5, f.vivo, { entra = 0.45, brillo = 1.8 })
		Pixel.polvo(p, 12, 2.6, 26, CENIZA)
		bocanada(f, p + V(0, 1.4, 0), (frente + V(0, 0.12, 0)).Unit, 9, 4.5, 44, 55, 8)
		plumas(f, corazonDe(j), 5, 22, 6)
		sonar("soplo", p, 0.55 + n * 0.05, 1.5)
		sonar("viento", p, 1.3, 1)
		Dibujo.sacudir(0.55, p)
		if n == 1 then -- el primero revienta el piso bajo su cuerpo
			Vfx.crater(centro, 9, f.vivo, TIZNE, 1.2)
			Vfx.brota(f.florA, CFrame.new(centro - V(0, 0.4, 0)), 0.72, { entra = 0.12, queda = 0.5, calor = 0.1, ardor = f.vivo, sale = "apaga", desde = V(0.3, 0.05, 0.3) })
			pavesas(f, centro + V(0, 1, 0), 10, 9, 14)
			sonar("explosion", centro, 1.2, 0.8)
		end
	end
end
acciones.vendaval = {
	sigue = 5, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local n, entre = g.d.aleteos or 3, g.d.entre or 0.7
		local fin = (n - 1) * entre + 0.35
		local w = 1 - tramo(t, fin, fin + 0.45)
		if w <= 0 then
			return
		end
		-- cada aletazo: arriba y atrás, quieto un instante, y abajo de golpe; sube despacio para el que sigue
		local bate, golpe = 0, 0
		for i = 1, n do
			local u = t - (i - 1) * entre
			local desde = if i == 1 then -g.dur else -entre
			if u >= desde and u < entre then
				bate = claves(u, { { desde, if i == 1 then 0 else 1 }, { desde + (if i == 1 then 0.25 else 0.14), -0.15, "suave" }, { -0.16, -1, "suave" }, { -0.1, -1.05 }, { 0.03, 1, "cae" }, { 0.14, 1.12, "frena" }, { 0.3, 1, "suave" } })
				golpe = if u > 0 then math.exp(-u * 7) else 0
			end
		end
		local arriba = math.max(0, -bate)
		local abajo = math.max(0, bate)
		local a = entreAlas(PLANEO, ala(V(-16, -16, 34), V(0, -4, 18), V(0, 0, 20)), arriba)
		a = entreAlas(a, ala(V(22, 44, -56), V(0, 18, -14), V(0, 12, -18)), math.min(abajo, 1.12))
		ponAlas(C, a, w)
		local alto = claves(t, { { -g.dur, 0 }, { -g.dur + 0.4, 2.6, "frena" } }) -- se alza
		pon(C, "pos", V(0, alto + arriba * 0.5 + golpe * 1.2, arriba * -0.8 + golpe * 2.6), w)
		pon(C, "giro", gira(-8 + arriba * 16 - abajo * 22 + golpe * 12, 0, 0), w)
		pon(C, "vuela", 1, w)
		pon(C, "garras", 0.15 - golpe * 0.5, w)
		pon(C, "cuello", V(-4 + arriba * 8 - abajo * 8, 0, 0), w)
		pon(C, "cabeza", V(arriba * 10 - abajo * 12, 0, 0), w)
		pon(C, "pico", 8 + abajo * 14, w)
		pon(C, "cresta", -6 + arriba * 14 - abajo * 16, w)
		pon(C, "cola", 4 - arriba * 16 + abajo * 22, w)
		pon(C, "colaAbre", 6 + abajo * 5, w)
		pon(C, "colaRiza", arriba * -10 + abajo * 12, w)
		pon(C, "abre", 3 + arriba * 6, w)
		C.brillo = golpe * 0.7 * w
		C.tiembla = claves(t % entre, { { entre - 0.24, 0 }, { entre - 0.12, 0.35 }, { entre - 0.1, 0 } }) * w
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			local p, f = pie(j, 0, 0), fuegoDe(j)
			Pixel.polvo(p, 10, 2.2, 16, CENIZA)
			Vfx.piso("FxSelloFenix", p, 3, 14, g.dur + 0.25, f.vivo, { entra = 0.35, gira = -1.5, brillo = 2.2, alfa = { 0, 0, 0, 1 } })
			Vfx.espiral(p, 11, 6, 13, 3, 2.4, f.vivo, f.hondo, 0.4, { entra = 0.3, queda = 0.1 })
			sonar("ascenso", corazonDe(j), 0.9, 0.8)
			sonar("soplo", p, 0.8, 1)
		end },
		{ t = 0, haz = alAletear(1) }, { t = 0.7, haz = alAletear(2) }, { t = 1.4, haz = alAletear(3) }, { t = 2.1, haz = alAletear(4) },
	},
}

-- ===== Lluvia de brasas ===== : grita al cielo y la cresta escupe una brasa por cada marca. Dónde cae cada una lo va diciendo
-- el servidor: mientras persigue, la mira va por el piso detrás de alguien; al fijarse, él pone su cuadro.
acciones.lluvia = {
	sigue = 6, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local d = g.d
		local n: number, entre: number, antes: number = d.n or 6, d.entre or 0.35, d.antes or 0.5
		local fin = (n - 1) * entre - antes + 0.3
		-- las miras que persiguen
		local vistas: { [number]: boolean } = d.vistas or {}
		d.vistas = vistas
		for i = 1, n do
			if not vistas[i] then
				local p = dicho(e, "PuntoL" .. i)
				if p and p.Y == d.serie then
					vistas[i] = true
					mira(function(): Vector3?
						local q = dicho(e, "PuntoL" .. i)
						return if q and q.Y == d.serie and not j.muerto then q else nil
					end, 3, fuegoDe(j))
				end
			end
		end
		local w = tramo(t, -g.dur, -g.dur + 0.3) * (1 - tramo(t, fin, fin + 0.5))
		if w <= 0 then
			return
		end
		local escupe = 0 -- cada brasa, un tirón de la cabeza
		for i = 0, n - 1 do
			local u = t + antes - i * entre
			if u > -0.06 then
				escupe += math.exp(-math.max(u, 0) * 9) * tramo(u, -0.06, 0)
			end
		end
		ponAlas(C, ala(V(-10, -14, -6), V(0, -6, -18), V(0, 0, 8)), w)
		C.homD += V(0, 0, escupe * 8 * w)
		C.homI += V(0, 0, escupe * 8 * w)
		pon(C, "pos", V(0, 0.6 - escupe * 0.5, 1 - escupe * 0.4), w)
		pon(C, "giro", gira(13 - escupe * 5, 0, 0), w)
		pon(C, "cuello", V(9 - escupe * 5, 0, 0), w)
		pon(C, "cabeza", V(30 - escupe * 12, 0, math.sin(j.reloj * 31) * 2), w)
		pon(C, "verA", 0, w)
		pon(C, "pico", 22 + escupe * 4, w)
		pon(C, "cresta", -18 + escupe * 22, w)
		pon(C, "crestaAbre", 10 + escupe * 6, w)
		pon(C, "cola", -20, w)
		pon(C, "colaAbre", 8, w)
		pon(C, "abre", 6, w)
		C.brillo = math.max(C.brillo, escupe * 0.8 * w)
		C.tiembla = 0.25 * w * tramo(t, -g.dur + 0.2, -g.dur + 0.5)
	end,
	marcas = (function(): { Marioneta.Marca }
		local lista: { Marioneta.Marca } = {
			{ t = -9, haz = function(j: Jefe)
				local f, suelo = fuegoDe(j), pie(j, 0, 0)
				Vfx.piso("FxSelloFenix", suelo, 3, 13, 1.8, f.vivo, { entra = 0.35, gira = 1.6, brillo = 2.2, alfa = { 0, 0, 0.1, 1 } })
				Vfx.junta(Marioneta.lugar(j, "Cabeza", CRESTA), 9, 10, f.vivo, 0.6)
				sonar("chillido", picoDe(j), 0.95, 1.3)
				sonar("ascenso", picoDe(j), 1.3, 0.7)
			end },
		}
		for i = 1, 9 do
			table.insert(lista, { t = -0.5 + (i - 1) * 0.35, haz = function(j: Jefe, g: Gesto)
				if i <= (g.d.n or 6) then
					local p = Marioneta.lugar(j, "Cabeza", CRESTA)
					local f = fuegoDe(j)
					local va = V(Dibujo.azar:NextNumber(-7, 7), 62, Dibujo.azar:NextNumber(-7, 7)) + j.suelo.LookVector * 9
					-- una brasa sale disparada al cielo, con sus llamas para abajo
					Vfx.mueve(f.ascua, 0.5, function(u)
						return CFrame.new(p + va * (1 - (1 - u) * (1 - u))) * CFrame.Angles(math.pi, u * 7, 0), 0.95 * math.min(1, 0.5 + u * 3) * (1 - math.max(0, u - 0.8) * 4)
					end, { color = f.claro })
					Vfx.raya("FxCintaLlama", p, p + va * 0.8, 3.6, f.claro, 0.35, { entra = 0.2, brillo = 2.4, suma = 0.85, color2 = f.hondo })
					Vfx.fogonazo(p, 4.5, f.vivo, 0.2)
					Vfx.aro(p + V(0, 2, 0), ARRIBA, 3.4, f.claro, 0.3)
					sonar("soplo", p, 1.5 + i * 0.04, 0.7)
					sonar("chasquido", p, 0.7, 0.6)
				end
			end })
		end
		return lista
	end)(),
}

-- ===== Coletazo ===== : a quien se le pegó por detrás. Mira por encima del hombro, enrosca la cola y da media vuelta de latigazo.
acciones.coletazo = {
	sigue = 0.8, entra = 0.1, sale = 0.4,
	poner = function(_: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		local gira0 = claves(t, { { -dur, 0 }, { -0.16, 44, "suave" }, { -0.1, 47 }, { 0.04, -62, "cae" }, { 0.16, -74, "frena" }, { 0.45, -30, "suave" }, { 0.8, 0, "suave" } })
		local junta = claves(t, { { -dur, 0 }, { -0.16, 1, "suave" }, { 0, 1 }, { 0.2, 0 } })
		local late = claves(t, { { -0.1, 0 }, { 0.05, 1, "cae" }, { 0.5, 0 } })
		C.giro = gira(-6 - late * 8, gira0, -gira0 * 0.12)
		C.pos = V(0, -0.8 * junta - late * 0.6, 0)
		C.colaLado = claves(t, { { -dur, 0 }, { -0.16, 34, "suave" }, { -0.1, 36 }, { 0.1, -40, "cae" }, { 0.5, -8 }, { 0.8, 0 } })
		C.cola = claves(t, { { -dur, 0 }, { -0.16, -16, "suave" }, { 0.05, 12, "cae" }, { 0.8, 0 } })
		C.colaAbre = -6 * junta + late * 12
		C.colaRiza = -12 * junta + late * 16
		C.cabeza = V(4, -gira0 * 0.9, 8 * junta)
		C.cuello = V(0, -gira0 * 0.3, 0)
		C.verA = 0
		C.pico = 6 + late * 14
		ponAlas(C, entreAlas(POSADA, ala(V(0, -10, -4), V(0, 0, -6), V(0, 0, 4)), math.max(junta * 0.6, late)), 1)
		C.brillo = late * 0.5
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("chillido", picoDe(j), 1.5, 0.7)
			sonar("zumbido", pie(j, 0, 10), 1.3, 0.8)
		end },
		{ t = 0, haz = function(j: Jefe)
			local f, centro, atras = fuegoDe(j), pie(j, 0, 0), -j.suelo.LookVector
			-- la cola barre media vuelta: una hoz ancha al ras del piso y otra más alta, inclinada
			Vfx.tajo(CFrame.lookAlong(centro + V(0, 1.6, 0), atras), 21, 104, -104, 8, f.vivo:Lerp(f.claro, 0.45), f.vivo, 0.5, { fondo = f.hondo, entra = 0.12, crece = 1.08 })
			Vfx.tajo(CFrame.lookAlong(centro + V(0, 5, 0), atras) * CFrame.Angles(rad(9), 0, 0), 17, 96, -96, 5, f.vivo, f.hondo, 0.4, { fondo = f.hollin, entra = 0.14 })
			for i = -2, 2 do
				local a = rad(i * 42)
				local p = pie(j, math.sin(a) * 15, math.cos(a) * 15)
				bocanada(f, p + V(0, 1, 0), (p - centro).Unit + V(0, 0.5, 0), 3, 4, 18, 35, 2)
				Pixel.polvo(p, 3, 1.8, 12, CENIZA)
			end
			Vfx.piso("FxGrietas", pie(j, 0, 10), 5, 13, 1.2, f.hondo, { entra = 0.12, brillo = 2.4, alfa = { 0, 0, 0.35, 1 } })
			Pixel.cubos(pie(j, 0, 13) + V(0, 1, 0), 6, BASALTO, 26, 1, 0.8, { hacia = (atras + V(0, 0.6, 0)).Unit, abre = 0.7, material = LISO, radio = 7 })
			sonar("tajo", pie(j, 0, 10), 0.7, 1.4)
			sonar("soplo", pie(j, 0, 10), 0.9, 1.2)
			Dibujo.sacudir(0.6, pie(j, 0, 8))
		end },
	},
}

-- ===== A media vida: la muerte falsa =====
-- Se queda tieso en el aire, se le apagan las luces, las placas revientan, la cresta y las primarias se deshacen de la punta a la
-- raíz, el cuerpo se consume hacia el corazón… y silencio. Cae un huevo de ceniza, y la onda tira las columnas.
local MUERE = 2.9 -- lo mismo que en el servidor
-- Una parte suya se vuelve ceniza: humo, plumas quemadas que caen y unas chispas que se resisten.
local function ceniza(j: Jefe, junta: string, punto: Vector3, cuantos: number)
	local p = CFrame.new(Marioneta.lugar(j, junta, punto))
	Vfx.motas("FxPluma", p, { n = cuantos, color = CENIZA[2], color2 = CENIZA[1], area = V(2, 1, 2), tam = { 1.8, 2.6, 1.4 }, vida = { 0.9, 1.7 }, vel = { 2, 6 }, abre = 180, freno = 1.5, cae = 7, giro = { 0, 360 }, gira = { -140, 140 }, brillo = 1, suma = 0 })
	Vfx.motas("Humo", p, { n = cuantos, color = CENIZA[3], area = V(2, 1, 2), tam = { 1.6, 3.4, 4 }, vida = { 0.6, 1.1 }, vel = { 1, 5 }, abre = 180, freno = 2, sube = 3, brillo = 1, suma = 0, alfa = { 0.3, 0.5, 1 }, giro = { 0, 360 } })
	Vfx.motas("FxBrillo", p, { n = 2, color = ROJO.hondo, color2 = ROJO.claro, area = V(2, 1, 2), tam = { 0.5, 1.2, 0 }, vida = { 0.4, 0.9 }, vel = { 2, 7 }, abre = 180, cae = 5, brillo = 2.4, suma = 1 })
end
-- Las columnas bajas se vienen abajo en trozos: cada una se parte en cinco pisos que caen hacia afuera.
local function tirarColumnas(j: Jefe)
	local centro = j.suelo.Position
	local azar = Dibujo.azar
	for n, m in Paisaje.montones(j.tipo, false) do
		local p = m.cf.Position
		local fuera = V(p.X - centro.X, 0, p.Z - centro.Z)
		local lejos = fuera.Magnitude
		fuera = if lejos > 1 then fuera.Unit else V(1, 0, 0)
		local trozos: { Pixel.Trozo } = {}
		for i = 1, 5 do
			local lado = V(azar:NextNumber(-1.5, 1.5), 0, azar:NextNumber(-1.5, 1.5))
			local cf = CFrame.new(p.X, 1.4 + (i - 1) * 2.3, p.Z) * CFrame.new(lado) * CFrame.Angles(0, azar:NextNumber(0, 6), 0)
			table.insert(trozos, roca(azar:NextNumber(2.4, 3.6), cf, fuera * azar:NextNumber(5, 11) * (0.3 + i * 0.36) + V(0, azar:NextNumber(3, 9) + i, 0), V(fuera.Z, 0, -fuera.X) * azar:NextNumber(1, 3.5) + azar:NextUnitVector()))
		end
		local suelo = V(p.X, PISO, p.Z)
		Pixel.trozos(trozos, 3, function(q: Vector3, tam: number)
			Pixel.polvo(q, 3, tam * 0.8, 9, CENIZA)
		end)
		Pixel.polvo(suelo + V(0, 5, 0), 10, 3.4, 20, CENIZA)
		Vfx.piso("FxGrietas", suelo, 4, 10, 1.6, ROJO.vivo, { entra = 0.14, brillo = 2.2, alfa = { 0, 0, 0.3, 1 }, giro = n })
		Pixel.cubos(suelo + V(0, 6, 0), 5, BASALTO, 20, 1.2, 1, { material = LISO, radio = 4, hacia = (fuera + ARRIBA).Unit, abre = 0.6 })
		Dibujo.espera(lejos / 90, function()
			sonar("derrumbe", suelo, 0.75 + n * 0.05, 1)
			Dibujo.sacudir(0.5, suelo)
		end)
	end
end
acciones.fase = {
	sigue = 0.7, entra = 0.08, sale = 0.5, cambia = true,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local T = t + g.dur
		if j.fase == 3 then -- ya es huevo: cae y golpea el piso
			local cae = claves(t, { { -0.45, 9.5 }, { -0.3, 9.9, "frena" }, { 0, 0, "cae" } })
			C.huevoY = cae + vibra(t, 0.5, 9, 26)
			C.huevoTalla = claves(t, { { -0.45, 0.25 }, { -0.2, 1.08, "frena" }, { -0.1, 1 }, { 0, 1 }, { 0.05, 0.9 }, { 0.25, 1.05 }, { 0.5, 1 } })
			C.huevoGiro = gira(vibra(t, 5, 5, 17), 0, claves(t, { { -0.45, 30 }, { 0, 0 } }) + vibra(t, 7, 5, 21))
			C.nucleo = claves(t, { { -0.45, 2.2 }, { -0.1, 1 }, { 0, 1 }, { 0.04, 1.5 }, { 0.5, 1 } })
			C.brillo = claves(t, { { -0.45, 1 }, { -0.1, 0 } })
			C.cascara = 0
			C.tiembla = claves(t, { { 0, 0 }, { 0.03, 0.8 }, { 0.5, 0 } })
			return
		end
		-- tieso en el aire, con el grito a medias
		local tieso = tramo(T, 0, 0.14)
		ponAlas(C, entreAlas(TIESA, ala(V(0, 4, -22), V(0, 0, -16), V(0, 0, -12)), claves(T, { { 0.6, 0 }, { 1.6, 1, "suave" } })), tieso) -- se le va la fuerza: se le caen de a poco
		C.pos = V(0, claves(T, { { 0, 0 }, { 0.14, 4.2, "frena" }, { 1.5, 4.8, "suave" }, { 2.1, 4.4 } }), 0)
		C.giro = gira(claves(T, { { 0, 0 }, { 0.14, 16, "frena" }, { 1.5, 20 } }), 0, claves(T, { { 0, 0 }, { 1.6, 4 } }))
		C.vuela, C.garras = tieso, 0.05
		C.cuello = V(8 * tieso, 0, 0)
		C.cabeza = V(24 * tieso, 0, 6 * tieso)
		C.verA = 0
		C.pico = claves(T, { { 0, 6 }, { 0.1, 24 }, { 0.9, 22 }, { 1.5, 12 } })
		C.cresta, C.crestaAbre = -8 + T * 10, 6
		C.cola = claves(T, { { 0, 0 }, { 0.14, -10 }, { 0.6, 6 }, { 1.6, 18, "suave" } })
		C.colaRiza, C.colaAbre, C.abre = 6, 0, 4
		C.tiembla = claves(T, { { 0, 0.9 }, { 0.16, 0.25 }, { 0.5, 0.5 }, { 0.56, 0.1 }, { 1.5, 0.05 } })
		-- se apaga: parpadea, y luz por luz se va
		local falla = if T < 0.5 then (if math.sin(T * 61) > 0 then 0.2 else 0.85) else 1
		C.apaga = math.max(falla, tramo(T, 0.5, 0.7))
		C.apagaCorazon = claves(T, { { 0, 0 }, { 0.5, 0.2 }, { 1.5, 0.3 }, { 1.9, 0.3 }, { 2.08, 1 } }) -- el corazón es lo último
		C.late = if T < 2 then (if (T * 2.2) % 1 < 0.2 then 0.25 else 0) else 0
		C.ojos = if T < 0.6 and math.sin(T * 47) > -0.3 then 1 else 0
		C.colaLuz = 5 - (T - 0.5) / 0.09
		C.placas = 0
		-- la cresta y las primarias, de la punta a la raíz, una tras otra
		for i = 1, 5 do
			j.tallas["Cresta" .. i] = 1 - tramo(T, 0.62 + i * 0.08, 1.1 + i * 0.08)
		end
		for _, x in LADOS do
			for n, i in PRIMARIAS do
				j.tallas["Pluma" .. i .. x.q] = 1 - tramo(T, 0.7 + (6 - n) * 0.09, 1.15 + (6 - n) * 0.09)
			end
		end
		-- y todo lo demás, hacia el corazón
		j.hacia = corazonDe(j)
		j.todo = 1 - 0.94 * Curva.acelera(tramo(T, 1.5, 2.08))
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			local e: Suyo = j.propio
			e.viendo = true
			soltarVivos(e)
			local p = picoDe(j)
			sonar("chillido", p, 0.62, 1.5)
			sonar("retumbo", p, 0.8, 1.1)
			local c = corazonDe(j)
			Vfx.fogonazo(c, 15, ROJO.vivo, 0.35)
			Vfx.rayos(c, 5, 17, ROJO.claro, 0.4)
			plumas(ROJO, c, 14, 34, 6)
			Dibujo.sacudir(1, p)
		end },
		{ t = 0.5 - MUERE, haz = function(j: Jefe) -- las placas del pecho revientan
			local e: Suyo = j.propio
			local p = corazonDe(j)
			Pixel.trozos(Marioneta.sueltos(j, { "PlacaD", "PlacaI" }, 14), 1.6, function(q: Vector3, tam: number)
				Pixel.polvo(q, 3, tam, 8, CENIZA)
				sonar("rocas", q, 1.3, 0.5)
			end)
			ver(e, "PlacaD", false)
			ver(e, "PlacaI", false)
			local frente = j.suelo.LookVector
			Pixel.cubos(p, 8, BASALTO, 26, 0.9, 0.9, { material = LISO, hacia = frente, abre = 0.7 })
			Vfx.fogonazo(p + frente * 2, 9, ROJO.vivo, 0.25)
			Vfx.chispas(p, frente, 10, 40, 60, ROJO.claro, ROJO.hondo)
			for i = 1, 5 do -- por el hueco se le escapa la luz
				local sale = j.suelo:VectorToWorldSpace(V(math.sin(i * 1.26), 0.25 + math.cos(i * 1.26) * 0.8, -0.35)).Unit
				Vfx.raya("FxCintaEnergia", p, p + sale * (11 + i * 2), 1.3, ROJO.claro:Lerp(ROJO.vivo, 0.4), 0.4, { entra = 0.12, queda = 0.35 + i * 0.05, corre = 2, brillo = 2.2, suma = 0.9, w0 = 0.35, color2 = ROJO.vivo })
			end
			sonar("choque", p, 0.6, 1.4)
			sonar("derrumbe", p, 1.5, 0.8)
			Dibujo.sacudir(0.7, p)
		end },
		{ t = 0.75 - MUERE, haz = function(j: Jefe) -- ceniza de la cresta y de las puntas de las alas
			for n = 0, 5 do
				Dibujo.espera(n * 0.09, function()
					if j.fase ~= 1 then
						return
					end
					ceniza(j, "Cabeza", CRESTA - V(0, n * 0.7, 0), 3)
					for _, x in LADOS do
						ceniza(j, "Ala3" .. x.q, V(x.s * (21 - n * 1.5), 16.5 - n * 0.3, -1), 3)
					end
				end)
			end
			sonar("soplo", picoDe(j), 1.7, 0.6)
			sonar("raspar", picoDe(j), 1.6, 0.5)
		end },
		{ t = 1.45 - MUERE, haz = function(j: Jefe) -- se consume
			local p = corazonDe(j)
			Pixel.juntar(function()
				return corazonDe(j)
			end, 15, 14, CENIZA, 0.8, 0.62)
			Vfx.espiral(p - V(0, 8, 0), 15, 3, 10, 4, 3, CENIZA[1], ROJO.vivo, 0.3, { entra = 0.32, suma = 0.6 })
			Vfx.junta(p, 16, 12, ROJO.vivo, 0.6)
			sonar("succion", corazonDe(j), 0.8, 1)
			sonar("viento", corazonDe(j), 0.7, 0.7)
		end },
		{ t = 2.08 - MUERE, haz = function(j: Jefe) -- …silencio. Sólo ceniza que cae
			local p = corazonDe(j)
			Vfx.estrella(p, 9, ROJO.claro, 0.3, 0)
			Vfx.motas("FxPluma", CFrame.new(p), { n = 14, color = CENIZA[2], color2 = CENIZA[1], area = V(7, 3, 7), tam = { 1.8, 2.8, 2 }, vida = { 1.4, 2.6 }, vel = { 2, 7 }, abre = 180, freno = 1.5, cae = 6, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 1, suma = 0 })
			Cine.oscurecer(p, ROJO.claro, 0.5)
		end },
		{ t = -0.45, haz = function(j: Jefe)
			j.todo = 1
			Marioneta.fase(j, 3)
			Vfx.fogonazo(j.suelo.Position + V(0, 12 * j.k, 0), 8, ROJO.vivo, 0.25)
			sonar("magia", j.suelo.Position + V(0, 10, 0), 0.6, 0.8)
		end },
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			e.viendo = false
			local p = pie(j, 0, 0)
			Vfx.crater(p, 11, ROJO.vivo, TIZNE, 2.2)
			Vfx.piso("FxOndas", p, 8, 44, 0.9, CENIZA[1], { entra = 0.8, brillo = 1.3, suma = 0.4 })
			Vfx.fogonazo(p + V(0, 3, 0), 11, ROJO.vivo, 0.25)
			Pixel.polvo(p, 16, 3.2, 30, CENIZA)
			Vfx.vaho(p + V(0, 2, 0), 9, 7, 1.4, CENIZA[4], CENIZA[2], 0, 1)
			pavesas(ROJO, p + V(0, 1, 0), 12, 11, 14)
			sonar("golpazo", p, 0.6, 1.4)
			sonar("rocas", p, 0.7, 1.1)
			sonar("retumbo", p, 1, 1)
			Dibujo.sacudir(1.3, p)
			tirarColumnas(j)
		end },
	},
}

-- El huevo late y suelta una onda (la dibuja el servidor).
acciones.late = {
	sigue = 0.5, entra = 0.06, sale = 0.2,
	poner = function(_: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local junta = claves(t, { { -g.dur, 0 }, { -0.05, 1, "suave" }, { 0, 1 }, { 0.05, -0.6, "cae" }, { 0.5, 0, "suave" } })
		C.huevoTalla = 1 - junta * 0.09
		C.nucleo = 1 + math.max(0, junta) * 0.5 + (if t > 0 then math.exp(-t * 8) * 1.1 else 0)
		C.brillo = if t > 0 then math.exp(-t * 7) else junta * 0.3
		C.huevoGiro = gira(0, 0, vibra(t, 5, 6, 24))
		C.tiembla = if t < 0 then 0.25 * junta else 0
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = pie(j, 0, 0)
			local n: number = g.d.n or 1
			local vivo, medio = ROJO.vivo:Lerp(CELESTE.vivo, n / 4), p + V(0, 7 * j.k, 0)
			Vfx.piso("FxOndas", p, 3, 15, 0.5, vivo, { entra = 0.45, brillo = 2.2 })
			Vfx.piso("FxGrietas", p, 4, 9 + n * 2, 1.2, vivo, { entra = 0.12, brillo = 1.6 + n * 0.4, alfa = { 0, 0, 0.4, 1 }, giro = n })
			Vfx.halo(medio, 15, vivo, 0.4, 1.5)
			Vfx.rayos(medio, 5, 11 + n * 2, ROJO.claro:Lerp(CELESTE.claro, n / 4), 0.35)
			pavesas(if n >= 3 then CELESTE else ROJO, medio, 5 + n * 2, 5, 13)
			sonar("latido", p, 0.8 + n * 0.12, 1.5)
			sonar("retumbo", p, 1.3 + n * 0.1, 0.6)
			Dibujo.sacudir(0.3, p)
		end },
	},
}

-- ===== El renacer ===== : la cáscara salta, columna de fuego blanco-azul, y de adentro se abre el ave: las plumas de luz, la
-- corona y el halo brotan con rebote. Grita. Si rompieron el huevo antes de tiempo, sale mareado.
local BROTAN: { { any } } = { { "AlaLuzD", 0.5 }, { "AlaLuzI", 0.58 }, { "Corona", 0.74 }, { "Halo", 0.9 } }
-- Dos alas de luz enormes se abren a su espalda, dan un aletazo y se deshacen hacia arriba en plumas.
local function alasDeLuz(j: Jefe)
	local DURA, ALTO = 1.5, 1.35
	local alas: { { s: number, trozos: { Vfx.Trozo }, claras: { number } } } = {}
	for _, x in LADOS do
		local trozos = Vfx.cuerpo("AlaCeleste" .. x.q, CELESTE.claro)
		local claras = {}
		for i, z in trozos do
			claras[i] = z.p.Transparency
		end
		table.insert(alas, { s = x.s, trozos = trozos, claras = claras })
	end
	local t = 0
	Pixel.animar(function(dt)
		t += dt
		if t >= DURA or j.muerto then
			for _, x in alas do
				Vfx.quita(x.trozos)
			end
			return false
		end
		local abre = Curva.pasa(tramo(t, 0, 0.26))
		local bate = math.sin(tramo(t, 0.45, 1.1) * math.pi) -- un solo aletazo
		local vase = tramo(t, 0.85, DURA)
		local k = ALTO * (0.35 + 0.65 * abre) * (1 + vase * 0.18)
		local base = CFrame.new(Marioneta.lugar(j, "Torso", V(0, 13, 4)) + V(0, vase * 9, 0)) * j.suelo.Rotation
		for _, x in alas do
			local cf = base * CFrame.new(x.s * 1.5, 0, 0) * CFrame.Angles(0, x.s * rad(-18 + 26 * bate), 0) * CFrame.Angles(0, 0, x.s * rad(-62 * (1 - abre) - 24 * bate))
			Vfx.colocar(x.trozos, cf, V(k, k, k))
			for i, z in x.trozos do
				z.p.Transparency = x.claras[i] + (1 - x.claras[i]) * vase
			end
		end
		return true
	end)
	Dibujo.espera(0.8, function()
		if not j.muerto then
			plumas(CELESTE, Marioneta.lugar(j, "Torso", V(12, 24, 4)), 9, 12, 9)
			plumas(CELESTE, Marioneta.lugar(j, "Torso", V(-12, 24, 4)), 9, 12, 9)
		end
	end)
end
acciones.renace = {
	sigue = 3.4, entra = 0.1, sale = 0.6, cambia = true,
	poner = function(j: Jefe, C: Canales, t: number, f: number, g: Gesto)
		local e: Suyo = j.propio
		if j.fase == 3 then -- el huevo se sacude cada vez más y se le escapa la luz
			C.tiembla = 0.3 + f * 0.9
			C.huevoAbre = f * 0.5 + (if math.sin(t * 40) > 0.4 then 0.25 * f else 0)
			C.nucleo = 1.2 + f * 0.9 + math.sin(t * 30) * 0.15
			C.brillo = f * f
			C.cascara = 1
			C.huevoGiro = gira(math.sin(t * 23) * 4 * f, 0, math.sin(t * 19) * 5 * f)
			return
		end
		local abre: number = g.d.abre or 1.4
		local sale = tramo(t, 0.42, 0.6) -- las alas, de golpe
		local a = entreAlas(CAPULLO, entreAlas(ALZADA, ABIERTA, claves(t, { { 0.55, 0 }, { 0.8, 0.35 }, { abre, 0.6 } })), Curva.cae(sale))
		local grita = claves(t, { { 0.82, 0 }, { 0.95, 1, "cae" }, { abre, 1 }, { abre + 0.3, 0 } })
		local w = 1 - tramo(t, abre, abre + 0.5)
		ponAlas(C, a, w)
		pon(C, "abre", 10 * sale, w)
		pon(C, "pos", V(0, claves(t, { { 0, 1 }, { 0.4, 7, "frena" }, { 0.6, 8.4, "frena" }, { 1, 6 }, { abre, 0.6, "suave" } }) - grita * 0.6, -grita * 1.2), w)
		pon(C, "giro", gira(claves(t, { { 0, -16 }, { 0.42, -12 }, { 0.6, 12, "frena" }, { 0.82, 8 }, { 0.95, -12, "cae" }, { abre + 0.3, 0 } }), claves(t, { { 0, -150 }, { 0.6, 0, "frena" } }), 0), w)
		pon(C, "vuela", 1 - tramo(t, 1.1, abre), w)
		pon(C, "garras", 0.6 * (1 - sale), w)
		pon(C, "cuello", V(claves(t, { { 0, -16 }, { 0.5, -14 }, { 0.62, 6, "pasa" }, { 0.82, 8 }, { 0.95, -8, "cae" } }), 0, 0), w)
		pon(C, "cabeza", V(claves(t, { { 0, -30 }, { 0.5, -26 }, { 0.62, 6, "pasa" }, { 0.82, 14 }, { 0.95, 10, "cae" } }), 0, 0), w)
		pon(C, "verA", tramo(t, 0.6, 0.8), w)
		pon(C, "pico", 5 + grita * 21, w)
		pon(C, "cola", claves(t, { { 0, 20 }, { 0.5, 16 }, { 0.75, -38, "pasa" }, { abre, -12 } }), w)
		pon(C, "colaAbre", claves(t, { { 0.5, -8 }, { 0.75, 10, "pasa" } }), w)
		pon(C, "colaRiza", claves(t, { { 0, 14 }, { 0.75, -14 } }), w)
		C.colaLuz = (t - 0.6) / 0.07
		C.brillo = claves(t, { { 0, 1 }, { 0.5, 0.7 }, { abre, 0 } }) + grita * 0.4
		C.haloV = claves(t, { { 0.9, 600 }, { abre + 0.4, 20 } })
		C.tiembla = grita * 0.4 * (1 - tramo(t, 1.1, abre))
		-- sale del fuego encogido y crece; lo nuevo brota con rebote
		j.hacia = j.suelo.Position + V(0, 12 * j.k, 0)
		j.todo = 0.3 + 0.7 * Curva.frena(tramo(t, 0, 0.42))
		for _, x in BROTAN do
			local nombre: string, cuando: number = x[1], x[2]
			j.tallas[nombre] = if t < cuando then 0.02 else Curva.rebota(tramo(t, cuando, cuando + 0.5))
		end
		if g.d.mareado and t > abre then -- le rompieron el huevo: da tumbos
			local m = 1 - tramo(t, abre + (g.d.mareo or 1.5) - 0.3, abre + (g.d.mareo or 1.5))
			C.cabeza = V(-14 + math.sin(t * 7) * 9, math.cos(t * 7) * 14, math.sin(t * 7) * 12) * m
			C.verA = 1 - m
			C.giro = suma(C.giro, gira(math.sin(t * 3.5) * 4 * m, 0, math.cos(t * 3.5) * 6 * m))
		end
		e.azul = 1
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			e.viendo = true
			local p = j.suelo.Position + V(0, 6 * j.k, 0)
			local suelo = pie(j, 0, 0)
			Vfx.junta(p, 26, 24, CELESTE.vivo, 1.15)
			Vfx.piso("FxSelloFenix", suelo, 4, 26, g.dur + 0.35, CELESTE.vivo, { entra = 0.6, gira = 2.6, brillo = 2.4, alfa = { 0.3, 0, 0, 1 } })
			Vfx.espiral(suelo, 21, 4, 20, 4, 3.4, CELESTE.claro, CELESTE.hondo, 0.3, { entra = math.max(0.3, g.dur * 0.42), queda = 0.1 })
			Vfx.piso("FxGrietas", suelo, 5, 22, g.dur + 0.5, CELESTE.vivo, { entra = g.dur, brillo = 2.6, alfa = { 0, 0, 0, 1 } })
			sonar("ascenso", p, 0.8, 1.3)
			sonar("zumbido", p, 0.7, 1)
		end },
		{ t = -0.4, haz = function(j: Jefe)
			Cine.oscurecer(j.suelo.Position + V(0, 6, 0), AZUL, 0.42)
		end },
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			local suelo = pie(j, 0, 0)
			local alto = j.suelo.Position + V(0, 9 * j.k, 0)
			-- la cáscara de arriba salta; la de abajo se desmorona
			Pixel.trozos(Marioneta.sueltos(j, { "HuevoArriba" }, 34), 1.8, function(q: Vector3, tam: number)
				Pixel.polvo(q, 4, tam * 0.5, 9, CENIZA)
				Pixel.cubos(q, 5, CENIZA, 13, 0.7, 0.8, { material = LISO })
				sonar("rocas", q, 1.1, 0.6)
			end)
			Pixel.trozos(Marioneta.sueltos(j, { "HuevoAbajo" }, 7), 0.9)
			Pixel.cubos(alto, 10, CENIZA, 40, 1, 1.1, { material = LISO, radio = 4 })
			Marioneta.fase(j, 2)
			e.viendo = false
			for _, x in BROTAN do
				j.tallas[x[1]] = 0.02
			end
			Cine.impacto(alto, AZUL)
			-- la columna de luz, la flor de fuego celeste y, a los 26 studs, el anillo: hasta ahí quema
			local pisa = CFrame.new(suelo - V(0, 0.4, 0))
			Vfx.pilar(suelo, 9, 90, CELESTE.vivo, CELESTE.hondo, 0.9)
			Vfx.brota(CELESTE.florA, pisa, 1.55, { entra = 0.14, queda = 0.8, calor = 0.12, ardor = CELESTE.vivo, sale = "apaga", desde = V(0.25, 0.05, 0.25) })
			Dibujo.espera(0.07, function()
				Vfx.brota(CELESTE.florB, pisa * CFrame.Angles(0, 0.5, 0), 1.5, { entra = 0.16, queda = 0.6, calor = 0.12, ardor = CELESTE.claro, sale = "apaga", desde = V(0.4, 0.05, 0.4) })
			end)
			Dibujo.espera(0.12, function()
				Vfx.brota(CELESTE.anillo, pisa, V(1.9, 1.3, 1.9), { entra = 0.14, queda = 0.6, calor = 0.1, ardor = CELESTE.vivo, sale = "apaga", desde = V(0.4, 0.05, 0.4) })
			end)
			Vfx.crater(suelo, 14, CELESTE.vivo, TIZNE, 1.6)
			Vfx.piso("FxOndas", suelo, 10, 56, 1, CELESTE.vivo, { entra = 0.9, brillo = 2.2 })
			Vfx.rayos(alto, 10, 34, CELESTE.claro, 0.5)
			Vfx.alumbra(alto, 60, CELESTE.vivo, 3, 2.2)
			bocanada(CELESTE, suelo + V(0, 1, 0), ARRIBA, 16, 7, 44, 40, 16)
			pavesas(CELESTE, suelo + V(0, 2, 0), 24, 24, 30)
			plumas(CELESTE, alto, 18, 56, 8)
			sonar("explosion", suelo, 0.6, 1.5)
			sonar("angel", alto, 0.9, 1.4)
			sonar("trueno", alto, 1.1, 0.8)
			Dibujo.sacudir(1.5, suelo)
		end },
		{ t = 0.46, haz = function(j: Jefe)
			local p = corazonDe(j)
			alasDeLuz(j)
			Vfx.halo(p, 24, CELESTE.vivo, 0.5, 1.5)
			Vfx.estrella(p, 16, CELESTE.claro, 0.35)
			Vfx.rachas(p, j.suelo.LookVector, 8, 9, 60, 60, CELESTE.claro)
			plumas(CELESTE, p, 14, 40, 8)
			sonar("soplo", p, 0.6, 1.5)
			sonar("filo", p, 0.8, 1)
			Dibujo.sacudir(0.7, p)
		end },
		{ t = 0.74, haz = function(j: Jefe)
			sonar("magia", picoDe(j), 1.4, 0.9)
		end },
		{ t = 0.95, haz = function(j: Jefe)
			local p, suelo = picoDe(j), pie(j, 0, 0)
			local grito = (j.suelo.LookVector + V(0, 0.1, 0)).Unit
			Vfx.piso("FxSelloFenix", suelo, 6, 24, 1.5, CELESTE.vivo, { entra = 0.3, gira = -1.4, brillo = 2.4, alfa = { 0, 0, 0.1, 1 } })
			Vfx.fogonazo(p + grito * 3, 9, CELESTE.vivo, 0.3)
			for i = 0, 3 do
				Dibujo.espera(i * 0.11, function()
					Vfx.aro(p + grito * (3 + i * 3), grito, 3.4 + i * 1.3, CELESTE.vivo, 0.36, 1.6)
				end)
			end
			pavesas(CELESTE, suelo + V(0, 2, 0), 14, 14, 20)
			sonar("chillido", p, 0.9, 1.6)
			sonar("angel", p, 1.3, 0.9)
			Dibujo.sacudir(1, p)
		end },
	},
}

-- ===== Columnas de fuego blanco ===== : se cierra con las alas mientras los cuadros persiguen; las abre de golpe y suben.
acciones.columnas = {
	sigue = 1.3, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local d = g.d
		local vistas: { [number]: boolean } = d.vistas or {}
		d.vistas = vistas
		for i = 1, d.n or 3 do -- las miras que persiguen
			if not vistas[i] and t < -0.2 then
				local p = dicho(e, "PuntoC" .. i)
				if p and p.Y == d.serie then
					vistas[i] = true
					mira(function(): Vector3?
						local q = dicho(e, "PuntoC" .. i)
						return if q and q.Y == d.serie and not j.muerto then q else nil
					end, 6, CELESTE)
				end
			end
		end
		local cierra = claves(t, { { -g.dur, 0 }, { -g.dur + 0.4, 1, "suave" }, { -0.1, 1.06 }, { 0, 0, "cae" } })
		local abre = claves(t, { { -0.08, 0 }, { 0.04, 1, "cae" }, { 0.16, 1.15, "frena" }, { 0.5, 0.9 }, { 1.3, 0 } })
		local a = entreAlas(ORGULLO, CAPULLO, cierra)
		a = entreAlas(a, ala(V(-8, -8, 30), V(0, 0, 14), V(0, 0, 16)), math.min(abre, 1.15))
		ponAlas(C, a, 1)
		C.abre = abre * 10
		C.pos = V(0, -1.3 * cierra + abre * 2.2, 0)
		C.giro = gira(-10 * cierra + 12 * abre, 0, 0)
		C.cuello = V(-12 * cierra + 6 * abre, 0, 0)
		C.cabeza = V(-24 * cierra + 16 * abre, 0, 0)
		C.verA = 0
		C.pico = 4 + abre * 20
		C.corona = 1 + cierra * 0.28 + abre * 0.1
		C.cresta = 10 * cierra
		C.cola = 10 * cierra - 34 * abre
		C.colaAbre = -6 * cierra + 10 * abre
		C.haloV = 20 + 500 * cierra
		C.brillo = math.max(cierra * 0.6, abre)
		C.tiembla = 0.3 * tramo(t, -0.5, -0.1) * (1 - tramo(t, -0.1, 0))
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			Vfx.junta(corazonDe(j), 15, 16, CELESTE.vivo, 1)
			Vfx.piso("FxSelloFenix", pie(j, 0, 0), 4, 15, g.dur + 0.3, CELESTE.vivo, { entra = 0.4, gira = 2.2, brillo = 2.3, alfa = { 0, 0, 0, 1 } })
			sonar("zumbido", corazonDe(j), 1.1, 1)
			sonar("magia", corazonDe(j), 0.8, 0.9)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			for i = 1, g.d.n or 3 do
				local p = dicho(e, "PuntoC" .. i)
				if p and p.Y == -g.d.serie then
					local suelo = V(p.X, j.suelo.Y + PISO, p.Z)
					local pisa = CFrame.new(suelo - V(0, 0.4, 0)) * CFrame.Angles(0, i * 1.7, 0)
					Vfx.pilar(suelo, 4.6, 62, CELESTE.vivo, CELESTE.hondo, 0.6)
					Vfx.brota("CelesteC", pisa, V(0.95, 1.7, 1.05), { entra = 0.1, queda = 0.4, calor = 0.1, ardor = CELESTE.vivo, sale = "apaga", desde = V(0.5, 0.05, 0.5) })
					Vfx.brota(CELESTE.anillo, pisa, V(0.46, 0.7, 0.46), { entra = 0.12, queda = 0.45, calor = 0.1, ardor = CELESTE.vivo, sale = "apaga", desde = V(0.4, 0.05, 0.4) })
					Vfx.piso("FxGrietas", suelo, 4, 10, 1.6, CELESTE.vivo, { entra = 0.12, brillo = 2.6, alfa = { 0, 0, 0.3, 1 }, giro = i })
					Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, suelo + ARRIBA, 4, 10, 0.9, 0.8, { tinte = TIZNE })
					pavesas(CELESTE, suelo + V(0, 1, 0), 7, 6, 26)
				end
			end
			local p = corazonDe(j)
			Vfx.fogonazo(p, 11, CELESTE.vivo, 0.28)
			plumas(CELESTE, p, 8, 30, 6)
			sonar("explosion", p, 0.9, 1.3)
			sonar("angel", p, 1.2, 1)
			sonar("soplo", p, 0.7, 1.2)
			Dibujo.sacudir(1, p)
		end },
	},
}

-- ===== Rueda del halo ===== : el halo gira cada vez más rápido, se suelta de su espalda y baja acostado al centro; de sus cuatro
-- plumas largas salen cuatro rayos bajos que barren el cráter. Él lo dirige desde arriba; al final el halo regresa apagado.
local function girados(t: number, gira0: number, para: number, grados: number): number -- igual que en el servidor
	local ida = (gira0 - para) / 2
	return grados * (if t < ida then t elseif t < ida + para then ida else ida - (t - ida - para))
end
acciones.rueda = {
	sigue = 11, entra = 0.2, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local d, k = g.d, j.k
		local dura: number, para: number, grados: number = d.gira or 6, d.para or 0.5, d.grados or 45
		local centro: Vector3 = if typeof(d.centro) == "Vector3" then d.centro else j.suelo.Position
		local w = 1 - tramo(t, dura, dura + 0.5)
		-- el halo: de su espalda al piso del centro, acostado; y de regreso
		local torso = j.marcos.Torso
		if torso and t < dura + 0.7 then
			local puesto = torso * CFrame.new(j.pivotes.Halo or CERO)
			local abajo = CFrame.new(centro.X, j.suelo.Y + 1.5, centro.Z) * CFrame.Angles(rad(90), 0, 0)
			local baja = Curva.suave(tramo(t, -0.75, -0.1)) * (1 - Curva.suave(tramo(t, dura + 0.1, dura + 0.7)))
			local arco = math.sin(baja * math.pi) * 7
			e.haloSuelto = if t < -0.75 then nil else CFrame.new(puesto.Position:Lerp(abajo.Position, baja) + V(0, arco, 0)) * puesto.Rotation:Lerp(abajo.Rotation, baja)
		else
			e.haloSuelto = nil
		end
		-- gira cada vez más rápido; ya en el piso, lo que barre (su giro de verdad lo llevan los rayos)
		local ida = (dura - para) / 2
		local sentido: number = d.sentido or 1
		local enPausa = t > ida and t < ida + para
		C.haloV = if t < 0 then 20 + 700 * tramo(t, -g.dur, -0.2) elseif t > dura then 30 elseif enPausa then 0 else sentido * (if t < ida then 1 else -1) * 260
		e.haloFuerza = if t > dura then 0.1 elseif enPausa and math.sin(t * 50) > 0 then 0.3 else 1
		-- los cuatro rayos
		local rayos: { Pixel.Rayo }? = d.rayos
		if t >= 0 and t < dura and not j.muerto then
			if not rayos then
				local nuevos: { Pixel.Rayo } = {}
				for i = 1, 4 do
					nuevos[i] = Pixel.rayo(1.6, 2.6, AZULES)
				end
				rayos = nuevos
				d.rayos = nuevos
				local sello = Vfx.disco("FxSelloFenix", 15, CELESTE.vivo, 2.4, 0.9) -- gira con los rayos, bajo el halo
				d.sello = sello
				table.insert(e.vivos, { quitar = function()
					sello:Destroy()
					for _, r in nuevos do
						r.quitar()
					end
				end })
			end
			local dir: Vector3 = if typeof(d.dir) == "Vector3" then d.dir else V(0, 0, 1)
			local a0 = math.atan2(dir.X, dir.Z)
			local va = a0 + rad(girados(t, dura, para, grados) * sentido)
			local desde = V(centro.X, j.suelo.Y + 1.5, centro.Z)
			for i, r in rayos :: { Pixel.Rayo } do
				local a = va + (i - 1) * math.pi / 2
				local hacia = V(math.sin(a), 0, math.cos(a))
				r.poner(desde + hacia * 5, hacia, 63)
			end
			if j.reloj > e.chispa and not enPausa then -- por donde pasan dejan el piso encendido un momento
				e.chispa = j.reloj + 0.1
				d.van = (d.van or 0) + 1
				local a = va + d.van % 4 * math.pi / 2 - (if t < ida then 1 else -1) * sentido * 0.05
				local q = desde + V(math.sin(a), 0, math.cos(a)) * Dibujo.azar:NextNumber(12, 60)
				lengua(CELESTE, 1, V(q.X, j.suelo.Y + PISO, q.Z), Dibujo.azar:NextNumber(0.35, 0.55), 0.3)
				pavesas(CELESTE, V(q.X, 1, q.Z), 1, 1, 8)
			end
			local sello: BasePart? = d.sello
			if sello and sello.Parent then
				sello.CFrame = CFrame.new(centro.X, j.suelo.Y + 0.62, centro.Z) * CFrame.Angles(0, va, 0)
			end
		elseif rayos and t >= dura then
			for _, r in rayos do
				r.quitar()
			end
			d.rayos = nil
			if d.sello then
				d.sello:Destroy()
			end
		end
		if w <= 0 then
			return
		end
		-- él: se alza sobre el halo y lo dirige, con las alas abiertas; al cambiar de sentido da el golpe con todo el cuerpo
		local manda = tramo(t, -g.dur + 0.5, -0.2) * w
		local vira = if t < ida + para then tramo(t, ida, ida + para) else 1
		local lado = sentido * (1 - 2 * Curva.suave(vira))
		local bate = math.sin(j.reloj * 5.2)
		local a = entreAlas(ORGULLO, ala(V(0, -4 + bate * 4, 8 + bate * 16), V(0, 0, 4 + bate * 10), V(0, 0, 8 + bate * 10)), 1)
		ponAlas(C, a, manda)
		C.homD += V(0, 0, lado * 12 * manda)
		C.homI += V(0, 0, -lado * 12 * manda)
		pon(C, "pos", V(0, 5.5 + math.sin(j.reloj * 2.6) * 0.4, 0), manda)
		pon(C, "giro", gira(-14, lado * 14, lado * -9), manda)
		pon(C, "vuela", 1, manda)
		pon(C, "garras", 0.25, manda)
		pon(C, "cuello", V(-8, 0, 0), manda)
		pon(C, "cabeza", V(-22, lado * 10, 0), manda)
		pon(C, "verA", 0.2, manda)
		pon(C, "pico", 10, manda)
		pon(C, "cola", -16, manda)
		pon(C, "colaAbre", 10, manda)
		pon(C, "colaLado", lado * -16, manda)
		pon(C, "abre", 6, manda)
		C.brillo = math.max(C.brillo, (if enPausa then 0.9 else 0.25) * manda)
		C.corona = 1 + 0.15 * manda
		local _ = k
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			local p = corazonDe(j)
			sonar("zumbido", p, 0.8, 1.2)
			sonar("ascenso", p, 1.1, 1)
		end },
		{ t = -0.72, haz = function(j: Jefe)
			local p = Marioneta.lugar(j, "Torso", V(0, 19.5, 5.25))
			Vfx.fogonazo(p, 8, CELESTE.vivo, 0.24)
			Vfx.aro(p, j.suelo.LookVector, 8, CELESTE.claro, 0.35)
			sonar("filo", p, 0.7, 1.2)
			sonar("chasquido", p, 0.6, 1.2)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local c: Vector3 = if typeof(g.d.centro) == "Vector3" then g.d.centro else j.suelo.Position
			local p = V(c.X, j.suelo.Y + PISO, c.Z)
			revienta(CELESTE, p, 13)
			Vfx.brota(CELESTE.anillo, CFrame.new(p - V(0, 0.4, 0)), V(1.05, 0.8, 1.05), { entra = 0.12, queda = 0.4, calor = 0.1, ardor = CELESTE.vivo, sale = "apaga", desde = V(0.3, 0.05, 0.3) })
			sonar("trueno", p, 1.4, 0.9)
			sonar("propulsor", p, 0.7, 1)
			Dibujo.sacudir(0.9, p)
		end },
		{ t = 2.75, haz = function(j: Jefe, g: Gesto) -- destella y se detiene: va a girar al revés
			local c: Vector3 = if typeof(g.d.centro) == "Vector3" then g.d.centro else j.suelo.Position
			local p = V(c.X, j.suelo.Y + 2, c.Z)
			local suelo = V(p.X, j.suelo.Y + PISO, p.Z)
			Vfx.fogonazo(p + V(0, 1.5, 0), 13, CELESTE.vivo, 0.4)
			Vfx.piso("FxOndas", suelo, 5, 26, 0.6, CELESTE.vivo, { entra = 0.5, brillo = 2.2 })
			pavesas(CELESTE, suelo, 12, 10, 18)
			sonar("chasquido", p, 0.5, 1.5)
			sonar("magia", p, 1.5, 1)
			Dibujo.sacudir(0.5, p)
		end },
		{ t = 6, haz = function(j: Jefe)
			sonar("viento", corazonDe(j), 0.7, 0.8)
		end },
	},
}

-- ===== Su final =====
-- Grito cortado. El halo se parte en sus doce plumas, que caen girando; la corona se consume; las plumas de luz se sueltan y
-- suben. Intenta volverse huevo otra vez… y queda sólo media cáscara con el núcleo parpadeando, que se apaga.
local function partirHalo(j: Jefe)
	local e: Suyo = j.propio
	local torso = j.marcos.Torso
	if j.fase ~= 2 or not torso then
		return
	end
	local centro = torso * CFrame.new(j.pivotes.Halo or CERO)
	ver(e, "Halo", false)
	local trozos: { Pixel.Trozo } = {}
	for i = 1, 12 do
		local a = rad(i * 30 + e.halo)
		local fuera = centro.Rotation * V(math.sin(a), math.cos(a), 0)
		local k = if i % 2 == 0 then 0.66 else 0.46
		local cf = CFrame.lookAlong(centro.Position + fuera * (5.5 * j.k), fuera, centro.LookVector)
		local partes: { BasePart }, rel: { CFrame } = {}, {}
		for n, x in Vfx.cuerpo(CELESTE.pluma, CELESTE.claro, nil, CELESTE.vivo, 0.45) do
			x.p.Size, x.p.CFrame = x.tam * k, cf * CFrame.new(x.base * k)
			partes[n], rel[n] = x.p, CFrame.new(x.base * k)
		end
		table.insert(trozos, { partes = partes, rel = rel, cf = cf, v = fuera * Dibujo.azar:NextNumber(6, 13) + V(0, Dibujo.azar:NextNumber(4, 12), 0), w = Dibujo.azar:NextUnitVector() * Dibujo.azar:NextNumber(4, 9), medio = 0.4 })
		Dibujo.espera(0.6 + i * 0.05, function() -- se apagan en el aire: se quedan sin su velo de luz
			for _, p in partes do
				if p.Material == NEON then
					p.Color = FRIO:Lerp(AZUL, 0.2)
				end
			end
		end)
	end
	Pixel.trozos(trozos, 1.5, function(q: Vector3)
		pavesas(CELESTE, q, 2, 1, 7)
		sonar("acero", q, 1.6, 0.3)
	end)
	Vfx.fogonazo(centro.Position, 13, CELESTE.vivo, 0.3)
	Vfx.rayos(centro.Position, 5, 18, CELESTE.claro, 0.4)
	sonar("choque", centro.Position, 1.4, 1.2)
	sonar("hielo", centro.Position, 1.2, 0.9)
end
-- La luz se le escapa por una grieta del pecho, cada vez hacia otro lado (`giro`, en radianes, de frente a quien pelea).
local function fuga(j: Jefe, f: Fuego, largo: number, giro: number)
	local p, azar = corazonDe(j), Dibujo.azar
	local sale = j.suelo:VectorToWorldSpace(V(math.sin(giro), math.max(-0.3, math.cos(giro)), -azar:NextNumber(0, 0.3))).Unit
	Vfx.raya("FxCintaHaz", p, p + sale * largo, 2.4, f.vivo, 0.5, { entra = 0.08, queda = 0.45, corre = 3, brillo = 2, suma = 0.85, w0 = 0.4, color2 = f.claro })
	Vfx.chispas(p + sale * 3, sale, 5, 34, 30, f.claro, f.hondo)
	Vfx.estrella(p + sale * 3, 5, f.claro, 0.16)
	sonar("filo", p, azar:NextNumber(1.2, 1.7), 0.5)
end
-- Su alma: un ave de fuego que sale de la ceniza, sube en espiral y allá arriba se vuelve estrellas.
local function alma(centro: Vector3, frente: Vector3)
	local de, lado = centro + V(0, 4, 0), V(-frente.Z, 0, frente.X)
	local function camino(f: number): Vector3
		local a = f * 7.4
		return de + V(0, 19 * f * (0.5 + 0.5 * f), 0) + (lado * math.sin(a) - frente * math.cos(a) * 0.6) * (2 + 13 * math.sin(f * math.pi * 0.9))
	end
	local TARDA = 2.6
	local rastro = Vfx.motas("FxLlamarada", CFrame.new(de), { cada = 26, dura = TARDA - 0.1, color = ROJO.hondo, color2 = ROJO.claro:Lerp(ROJO.vivo, 0.4), tam = { 3.4, 5.6, 4 }, vida = { 0.35, 0.7 }, vel = { 1, 5 }, abre = 180, giro = { 0, 360 }, brillo = 2.1, suma = 0.75 })
	Vfx.cola(rastro, "FxCintaLlama", 4, ROJO.claro, ROJO.hondo, 0.6)
	Vfx.fogonazo(de, 12, ROJO.vivo, 0.35)
	Vfx.piso("FxSelloFenix", Vfx.suelo(centro), 2, 15, 2.2, ROJO.vivo, { entra = 0.35, gira = 1.6, brillo = 2.2, alfa = { 0, 0, 0.15, 1 } })
	Vfx.espiral(Vfx.suelo(centro), 3, 7, 18, 3, 2.6, ROJO.claro, ROJO.hondo, 0.5, { entra = 0.45 })
	plumas(ROJO, de, 8, 20, 4)
	sonar("rugido", centro, 1.3, 0.7)
	sonar("chillido", centro, 1.05, 1.2)
	Vfx.ave("Ave", TARDA, 8, function(f: number)
		local aqui, luego = camino(f), camino(f + 0.02)
		rastro.CFrame = CFrame.lookAt(aqui, luego)
		return CFrame.lookAt(aqui, luego), 1.15 * math.min(1, 0.25 + f * 4) * math.clamp((1 - f) * 9, 0.02, 1)
	end, { velo = ROJO.vivo, claro = 0.66, acaba = function()
		local alto = camino(1)
		Vfx.fogonazo(alto, 22, ROJO.vivo, 0.45)
		Vfx.rayos(alto, 8, 30, ROJO.claro, 0.45)
		Vfx.lamina("FxSelloFenix", Vfx.hacia(alto, (frente - ARRIBA * 0.7).Unit), 3, 13, 2.6, ROJO.vivo, { entra = 0.35, gira = 0.7, giro = math.pi - 0.7, brillo = 2.4, alfa = { 0, 0, 0.1, 1 } })
		plumas(ROJO, alto, 20, 34, 5)
		pavesas(ROJO, alto, 16, 10, 8)
		Vfx.motas("FxBrillo", CFrame.new(alto), { n = 26, color = ROJO.vivo, color2 = ROJO.claro, area = V(16, 6, 16), tam = { 0.6, 1.8, 0 }, vida = { 1.4, 2.8 }, vel = { 2, 14 }, abre = 180, freno = 1.4, cae = 5, brillo = 2.8, suma = 1 })
		sonar("explosion", alto, 1.2, 0.8)
		sonar("angel", alto, 1.1, 1)
	end })
	for i = 1, 5 do -- anillos de calor que deja al subir
		Dibujo.espera(i * 0.4, function()
			Vfx.aro(camino(i * 0.4 / TARDA), ARRIBA, 4 + i, ROJO.vivo, 0.45, 1.6)
		end)
	end
end
acciones.muerte = {
	sigue = 0, entra = 0.1,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local T = t + g.dur
		if j.fase == 3 then -- media cáscara, y el núcleo que parpadea… y se apaga
			local queda = 1 - tramo(t, -0.5, -0.1)
			C.huevoY, C.huevoTalla, C.huevoAbre = claves(t, { { -1, 3 }, { -0.82, 0, "cae" } }) + vibra(t + 0.82, 0.4, 8, 24), claves(t, { { -1, 0.4 }, { -0.85, 1 } }), 0
			C.huevoGiro = gira(6, 0, -9 + vibra(t + 0.82, 6, 5, 19))
			C.nucleo = (0.7 + (if math.sin(t * 26) > 0.2 then 0.4 else 0)) * queda + 0.05
			C.apaga = 1 - queda * (if math.sin(t * 26) > 0.2 then 1 else 0.4)
			C.cascara, C.brillo, C.tiembla = 1, 0, 0
			return
		end
		local cae = tramo(T, 1.1, 1.7)
		ponAlas(C, entreAlas(TIESA, CAIDA, claves(T, { { 0.5, 0 }, { 1.7, 1, "suave" } })), tramo(T, 0, 0.12))
		C.pos = V(0, claves(T, { { 0, 0 }, { 0.12, 3, "frena" }, { 1.1, 3.6, "suave" }, { 1.7, 1.4, "acelera" } }), 0)
		C.giro = gira(claves(T, { { 0, 0 }, { 0.12, 18, "frena" }, { 1, 14 }, { 1.7, -22, "suave" } }), 0, claves(T, { { 0, 0 }, { 1.7, -7 } }))
		C.vuela, C.garras = 1, 0.05
		C.cuello = V(mezclar(9, -12, cae), 0, 0)
		C.cabeza = V(mezclar(26, -24, cae), 0, 9)
		C.verA = 0
		C.pico = claves(T, { { 0, 24 }, { 0.2, 22 }, { 0.22, 9 }, { 1.7, 14 } }) -- el grito se corta
		C.cresta, C.cola, C.colaRiza = 14, mezclar(-8, 20, cae), 8
		C.tiembla = claves(T, { { 0, 1.1 }, { 0.2, 0.2 }, { 1.7, 0.05 } })
		C.apaga = if T < 0.5 then (if math.sin(T * 53) > 0 then 0.1 else 0.8) else math.max(0.5, tramo(T, 0.5, 1.6))
		C.apagaCorazon = claves(T, { { 0, 0 }, { 1.2, 0.3 }, { 1.68, 0.9 } })
		C.ojos = if T < 0.9 and math.sin(T * 39) > -0.4 then 1 else 0
		C.colaLuz = 5 - (T - 0.3) / 0.12
		C.haloV = 0
		C.late = 0
		-- la corona se consume de arriba abajo y las plumas de luz se van en cubitos
		j.tallas.Corona = 1 - tramo(T, 0.6, 1.05)
		j.tallas.AlaLuzD = 1 - tramo(T, 0.85, 1.3)
		j.tallas.AlaLuzI = 1 - tramo(T, 0.95, 1.4)
		if j.fase == 1 then
			for i = 1, 5 do
				j.tallas["Cresta" .. i] = 1 - tramo(T, 0.5 + i * 0.07, 1 + i * 0.07)
			end
		end
		-- intenta volverse huevo otra vez
		j.hacia = corazonDe(j)
		j.todo = 1 - 0.9 * Curva.acelera(tramo(T, 1.25, 1.7))
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			e.muriendo = true
			soltarVivos(e)
			e.haloSuelto = nil
			local p = picoDe(j)
			sonar("chillido", p, 0.75, 1.5)
			local f, suelo = fuegoDe(j), pie(j, 0, 0)
			local c = corazonDe(j)
			Cine.oscurecer(c, f.claro, math.max(1, g.dur - 1))
			Vfx.fogonazo(c, 15, f.vivo, 0.35)
			Vfx.rayos(c, 6, 24, f.claro, 0.45)
			Vfx.piso("FxSelloFenix", suelo, 4, 22, math.max(1, g.dur - 0.7), f.vivo, { entra = 0.45, gira = -2.4, brillo = 2.2, alfa = { 0, 0, 0.1, 1 } })
			Vfx.piso("FxOndas", suelo, 6, 30, 0.8, f.vivo, { entra = 0.7, brillo = 2 })
			bocanada(f, c, ARRIBA, 12, 5, 26, 70, 7)
			plumas(f, c, 16, 36, 6)
			for i = 0, 6 do
				Dibujo.espera(0.12 + i * 0.19, function()
					if j.modelo.Parent and j.fase ~= 3 then
						fuga(j, f, 13 + i * 2.5, 0.5 + i * 2.4)
					end
				end)
			end
			Dibujo.sacudir(1, p)
		end },
		{ t = -2.48, haz = function(j: Jefe) -- el grito se corta
			sonar("chasquido", picoDe(j), 0.5, 1.4)
		end },
		{ t = -2.38, haz = partirHalo },
		{ t = -2.05, haz = function(j: Jefe)
			if j.fase == 2 then
				local p = Marioneta.lugar(j, "Cabeza", CRESTA)
				ceniza(j, "Cabeza", CRESTA, 5)
				pavesas(CELESTE, p, 8, 2, 9)
				sonar("soplo", p, 1.6, 0.7)
			end
		end },
		{ t = -1.8, haz = function(j: Jefe) -- las plumas de luz se sueltan y suben
			for n = 0, 4 do
				Dibujo.espera(n * 0.09, function()
					for _, x in LADOS do
						local p, f = Marioneta.lugar(j, "Ala3" .. x.q, V(x.s * (22 - n * 2), 17, -1.5)), fuegoDe(j)
						Vfx.motas("FxPluma", CFrame.new(p), { n = 3, color = f.vivo, color2 = f.claro, area = V(3, 2, 3), tam = { 1.6, 2.8, 0 }, vida = { 1, 1.9 }, vel = { 3, 9 }, abre = 30, sube = 9, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 2, suma = 0.8 })
						pavesas(f, p, 2, 2, 12)
					end
				end)
			end
			sonar("magia", corazonDe(j), 1.6, 0.8)
		end },
		{ t = -1.45, haz = function(j: Jefe)
			Pixel.juntar(function()
				return corazonDe(j)
			end, 13, 12, CENIZA, 0.8, 0.45)
			Vfx.espiral(corazonDe(j) - V(0, 7, 0), 13, 2, 9, 3, 2.6, CENIZA[1], fuegoDe(j).vivo, 0.25, { entra = 0.25, suma = 0.6 })
			sonar("succion", corazonDe(j), 1, 0.9)
		end },
		{ t = -1, haz = function(j: Jefe) -- …sólo media cáscara
			local e: Suyo = j.propio
			local f, p = fuegoDe(j), corazonDe(j)
			Cine.impacto(p, f.claro)
			Vfx.fogonazo(p, 14, f.vivo, 0.3)
			Vfx.aro(p, j.suelo.LookVector, 14, f.vivo, 0.45, 1.8)
			Vfx.piso("FxOndas", pie(j, 0, 0), 6, 40, 0.9, f.vivo, { entra = 0.8, brillo = 2 })
			plumas(f, p, 14, 44, 3)
			pavesas(f, p, 14, 5, 18)
			sonar("explosion", p, 0.9, 1.1)
			j.todo = 1
			Marioneta.fase(j, 3)
			ver(e, "HuevoArriba", false)
			e.nace = j.reloj
			sonar("magia", j.suelo.Position + V(0, 4, 0), 0.5, 0.7)
		end },
		{ t = -0.82, haz = function(j: Jefe)
			local p = pie(j, 0, 0)
			Pixel.polvo(p, 8, 2, 12, CENIZA)
			Vfx.piso("FxGrietas", p, 3, 9, 1.6, CELESTE.hondo, { entra = 0.12, brillo = 1.8, alfa = { 0, 0, 0.3, 1 } })
			Pixel.cubos(p + V(0, 1, 0), 4, CENIZA, 12, 0.7, 0.8, { material = LISO, radio = 3 })
			sonar("golpazo", p, 1.2, 0.8)
			sonar("latido", p, 0.6, 1.2)
			Dibujo.sacudir(0.4, p)
		end },
		{ t = -0.45, haz = function(j: Jefe)
			sonar("latido", pie(j, 0, 0), 0.45, 0.9)
		end },
	},
}

local function fase(j: Jefe, n: number)
	local e: Suyo = j.propio
	if e.muriendo then -- su final lo lleva él
		return
	end
	for p, clara in e.claras do
		p.Transparency = clara
	end
	table.clear(j.tallas)
	table.clear(e.faltan)
	table.clear(e.pintado)
	soltarVivos(e)
	e.arde = false
	j.todo, j.hacia = 1, nil
	e.haloSuelto, e.haloFuerza = nil, 1
	e.azul = if n == 2 then 1 else 0
	if n == 3 then
		e.nace = j.reloj
	elseif n == 1 then -- vuelve a empezar: duerme envuelto en sus alas, y las columnas están otra vez
		e.despierto, e.dormia = false, false
		Paisaje.montones(j.tipo, true)
	end
	if n ~= 1 and not e.viendo then -- quien llega tarde ya no ve las columnas
		Paisaje.montones(j.tipo, false)
	end
end

-- La media cáscara se desmorona. Queda un montón de ceniza con una sola pluma roja clavada, y brasas que suben despacio.
local function final(j: Jefe, _: string)
	local centro, frente = pie(j, 0, 0), j.suelo.LookVector
	Pixel.trozos(Marioneta.sueltos(j, nil, 5), 0.7, function(q: Vector3, tam: number)
		Pixel.polvo(q, 3, tam * 0.5, 6, CENIZA)
	end, function()
		j.modelo:Destroy()
	end)
	Pixel.polvo(centro, 12, 2.6, 12, CENIZA)
	Vfx.vaho(centro + V(0, 2, 0), 5, 5, 1.6, CENIZA[4], CENIZA[2], 0, 1)
	Vfx.motas("FxPluma", CFrame.new(centro + V(0, 5, 0)), { n = 12, color = CENIZA[2], color2 = CENIZA[1], area = V(6, 4, 6), tam = { 1.8, 2.8, 2 }, vida = { 1.4, 2.6 }, vel = { 4, 12 }, abre = 180, freno = 1.5, cae = 6, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 1, suma = 0 })
	sonar("derrumbe", centro, 1.3, 0.8)
	sonar("rocas", centro, 0.9, 0.7)
	local monton = Vfx.cuerpo("MontonCeniza", ROJO.vivo)
	local pluma = Vfx.cuerpo(ROJO.pluma, ROJO.claro)
	local PLUMON = 1 -- cuánto crece: es la más larga de sus alas
	local clavada = CFrame.new(centro) * CFrame.Angles(0, rad(40), 0)
	local t, clavo, chispa = 0, false, 0
	local DURA = 7
	Pixel.animar(function(dt)
		t += dt
		if t > DURA then
			Vfx.quita(monton)
			Vfx.quita(pluma)
			return false
		end
		local crece = Curva.frena(tramo(t, 0.15, 0.7))
		local hunde = Curva.acelera(tramo(t, DURA - 1, DURA)) * 5
		Vfx.colocar(monton, CFrame.new(centro - V(0, 0.3 + hunde, 0)), V(0.5 + 0.5 * crece, math.max(0.02, crece), 0.5 + 0.5 * crece))
		-- la pluma: cae meciéndose y se clava de punta en lo alto del montón
		local cae = tramo(t, 0.5, 1.7)
		local alto = 6.8 + 18 * (1 - Curva.suave(cae)) + (if cae >= 1 then -0.5 * math.exp(-(t - 1.7) * 12) else 0)
		local mece = (1 - cae) * math.sin(t * 4.4)
		if t < 0.5 then
			Vfx.colocar(pluma, LEJOS, Vector3.one)
		else
			local cf = clavada * CFrame.new(mece * 3.4, alto - hunde, 0) * CFrame.Angles(0, mece * 0.8, mece * 0.7 + rad(13) + vibra(t - 1.7, 0.14, 4, 30)) * CFrame.Angles(rad(-90), 0, 0)
			Vfx.colocar(pluma, cf, V(PLUMON, PLUMON, PLUMON))
		end
		if cae >= 1 and not clavo then
			clavo = true
			Vfx.piso("FxOndas", centro, 2, 9, 0.5, ROJO.vivo, { entra = 0.45, brillo = 1.8 })
			pavesas(ROJO, centro + V(0, 3, 0), 10, 4, 10)
			Pixel.polvo(centro + V(0, 2, 0), 4, 1.4, 7, CENIZA)
			sonar("chasquido", centro, 1.5, 0.7)
			Dibujo.sonido("victoria", nil, 0.85)
			Dibujo.espera(0.35, alma, centro, frente)
		end
		chispa += dt
		if chispa > 0.3 and t < DURA - 1 then -- brasas que suben despacio
			chispa = 0
			pavesas(ROJO, centro + V(0, 2.5, 0), 1, 5, 5)
		end
		return true
	end)
end

local Guion: Marioneta.Guion = {
	nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 5, sinCuerpo = { [3] = true },
	empezada = function(j: Jefe)
		local e: Suyo = j.propio
		e.despierto = true
	end,
	estampas = { LUMBRE = "Fuego", CELESTE = "Celeste", PELIGRO = "Fuego" },
	usa = { kits = { "PoderFenix", "PoderFuego", "PoderAlas" }, dibujos = { "FxSelloFenix", "FxLlamarada", "FxPluma", "FxCintaLlama", "FxCintaHaz", "FxCuadritos", "FxCintaOla" } },
}
return Guion
