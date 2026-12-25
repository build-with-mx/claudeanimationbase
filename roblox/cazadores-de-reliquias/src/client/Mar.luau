--!strict
-- Mar: el agua del Leviatán. El espejo del que asoma cada parte de su cuerpo, lo que revienta al salir o al caer, el chorro de su
-- boca, la cuña que abre su aleta, las olas, el remolino. `tono`: "MAREA" (su luz de siempre) o "ABISMO" (enfurecido, violeta).
-- Lo que se mueve con él se lleva cuadro a cuadro con `poner` y se acaba con `quitar`; lo demás se borra solo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Formas = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Formas"))
local Dibujo = require(script.Parent.Dibujo)
local Vfx = require(script.Parent.Vfx)
local Pixel = require(script.Parent.Pixel)
local Cine = require(script.Parent.Cine)

local Mar = {}
Mar.usa = {
	kits = { "PoderMar", "Golpe" },
	dibujos = { "FxCintaMarea", "FxSelloAbismo", "FxSerpiente", "FxSombra", "FxSalpica", "FxGeiser", "FxOndas", "FxCintaOla", "FxHalo", "FxHumo", "FxCuadritos", "FxRaya", "FxBrillo", "Burbuja" },
} :: Vfx.Pedido
export type Charca = { poner: (pos: Vector3, abre: number) -> (), quitar: () -> () }
export type Chorro = { poner: (desde: Vector3, hasta: Vector3) -> (), quitar: () -> () }
export type Carga = { poner: (pos: Vector3, f: number) -> (), quitar: () -> () }
export type Aleta = { poner: (pos: Vector3, dir: Vector3, vel: number) -> (), quitar: () -> () }
export type Sombra = { poner: (pos: Vector3, radio: number, claro: number) -> (), quitar: () -> () }

local V, A, rgb = Vector3.new, CFrame.Angles, Color3.fromRGB
local BLOQUE, NEON, LISO = Enum.PartType.Block, Enum.Material.Neon, Enum.Material.SmoothPlastic
local PISO, LEJOS, BLANCO, NEGRURA = 0.42, CFrame.new(0, 4000, 0), Color3.new(1, 1, 1), rgb(4, 14, 26)
local azar = Random.new()

-- La luz de sus piezas y el baño de su dibujo: enfurecido, la misma agua se vuelve violeta.
type Piel = { luz: Color3, tinte: Color3, c: Pixel.Colores }
local PIELES: { [string]: Piel } = {
	MAREA = { luz = rgb(104, 214, 250), tinte = rgb(200, 230, 244), c = Pixel.MAREA },
	ABISMO = { luz = rgb(178, 138, 255), tinte = rgb(206, 158, 255), c = Pixel.ABISMO },
}
local function piel(tono: unknown): Piel
	return PIELES[tono :: any] or PIELES.MAREA
end
-- Una pieza del almacén de Pixel, con la luz de su tono.
local function pieza(nombre: string, s: Piel): Pixel.Cuerpo?
	local c = Pixel.sacar(nombre, s.c[2], s.tinte, true)
	if c then
		for _, x in c.trozos do
			if x.luz then
				x.p.Color = s.luz
			end
		end
	end
	return c
end
local function alPiso(p: Vector3): Vector3
	return V(p.X, PISO, p.Z)
end
local function ojo(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

-- ===== Lo que asoma =====
-- El agua de la que asoma una parte de su cuerpo: un espejo oscuro en el piso, con su orilla de espuma que gira. `abre`: de 0 a 1.
function Mar.charca(radio: number, tono: string): Charca
	local s = piel(tono)
	local agua, mide = Vfx.plato(radio)
	for _, x in agua do
		x.p.Color, x.p.Material, x.p.Transparency = NEGRURA, LISO, 0.05
	end
	local espuma = Vfx.cuerpo("AnilloMar", s.luz, s.tinte)
	local giro, rapido, medido, toca = azar:NextNumber(0, 6), azar:NextNumber(0.25, 0.45), -1, 0
	return {
		poner = function(pos: Vector3, abre: number)
			local r = radio * abre
			local ahora = os.clock()
			local k = if r < 0.4 then Vector3.zero else V(r / 6.6, 0.45 + r / 13, r / 6.6)
			if math.abs(r - medido) > 0.06 then
				medido = r
				for _, x in espuma do
					x.p.Size = x.tam * V(math.max(0.01, k.X), math.max(0.01, k.Y), math.max(0.01, k.Z))
				end
			end
			if r < 0.4 then
				Vfx.colocar(agua, LEJOS, V(0.01, 0.01, 0.01))
				for _, x in espuma do
					x.p.CFrame = LEJOS
				end
				return
			end
			Vfx.colocar(agua, CFrame.new(pos.X, 0.27, pos.Z), V(r / mide, 0.28, r / mide))
			local cf = CFrame.new(pos.X, 0.16 + 0.12 * math.sin(ahora * 2.3 + giro), pos.Z) * A(0, giro + ahora * rapido, 0)
			for _, x in espuma do
				x.p.CFrame = cf * CFrame.new(x.base * k)
			end
			if ahora > toca and abre > 0.8 then
				toca = ahora + azar:NextNumber(1.1, 1.7)
				Vfx.piso("FxOndas", pos, r * 0.9, r * 1.7, 1.4, s.c[3], { entra = 1.4, brillo = 1.2, suma = 0.6, alfa = { 0.35, 0.45, 0.7, 1 }, alto = 0.36 })
			end
		end,
		quitar = function()
			Vfx.quita(agua)
			Vfx.quita(espuma)
		end,
	}
end
-- Agua que se levanta alrededor de lo que cayó y se vuelve a caer. `ancho` y `alto`: veces su tamaño.
local function corona(nombre: string, pie: Vector3, ancho: number, alto: number, t: number, s: Piel, abre: number)
	local giro = azar:NextNumber(0, 6)
	Vfx.mueve(nombre, t, function(f)
		local r = ancho * (0.6 + abre * (1 - (1 - f) ^ 2))
		return CFrame.new(pie) * A(0, giro + f * 0.5, 0), V(r, alto * math.max(0.03, math.sin(math.min(1, f * 1.04) * math.pi) ^ 0.6), r)
	end, { color = s.luz, tinte = s.tinte })
end
-- Aro de espuma que corre por el piso y se deshace.
local function aro(pie: Vector3, r0: number, r1: number, alto: number, t: number, s: Piel)
	local giro = azar:NextNumber(0, 6)
	Vfx.mueve("AnilloMar", t, function(f)
		local r = (r0 + (r1 - r0) * (1 - (1 - f) ^ 2.4)) / 6.6
		return CFrame.new(pie - V(0, 0.3, 0)) * A(0, giro + f, 0), V(r, math.max(0.03, alto * (1 - f)), r)
	end, { color = s.luz, tinte = s.tinte })
end
local GOTAS = { "GotaMarA", "GotaMarB", "GotaMarC", "EspumaMarB" }
-- Algo enorme sale del agua o cae en ella. `radio`: de 5 (la cola) a 14 (el remolino que se cierra).
function Mar.revienta(pos: Vector3, radio: number, tono: string)
	local s = piel(tono)
	local c, pie, k = s.c, alPiso(pos), radio / 10
	corona("CoronaMar", pie, k * 0.95, k * 1.15, 0.62 + 0.12 * k, s, 0.5)
	task.delay(0.05, corona, "CoronaMarB", pie, k * 0.95, k * 1.5, 0.72 + 0.14 * k, s, 0.35)
	aro(pie, radio * 0.7, radio * 1.9, 1.5 * k, 0.75, s)
	Vfx.vuelan(GOTAS, pie + V(0, 1.6 * k, 0), math.ceil(6 + 5 * k), radio * 1.35, 0.75 + 0.55 * k, 1.05, { color = s.luz, tinte = s.tinte, cae = 74 })
	Vfx.fogonazo(pie + V(0, radio * 0.3, 0), radio * 1.25, c[1], 0.12)
	Vfx.estrella(pie + V(0, radio * 0.35, 0), radio * 1.6, c[1], 0.2)
	Vfx.alumbra(pie + V(0, 4, 0), radio * 3.4, c[3], 3, 0.45)
	Vfx.motas("FxGeiser", CFrame.new(pie + V(0, radio * 0.62, 0)), { n = 2, color = c[3], color2 = c[1], area = V(radio * 0.5, 0.2, radio * 0.5), tam = { radio * 1.1, radio * 1.6, radio * 1.7 }, vida = { 0.42, 0.55 }, mira = Enum.ParticleOrientation.FacingCameraWorldUp, brillo = 1.9, suma = 0.7 })
	Vfx.motas("FxSalpica", CFrame.new(pie + V(0, radio * 0.25, 0)), { n = math.ceil(3 + 2 * k), color = c[3], color2 = c[1], area = V(radio, 0.4, radio), tam = { radio * 0.4, radio * 0.75, radio * 0.6 }, vida = { 0.35, 0.6 }, vel = { radio * 0.6, radio * 1.5 }, abre = 50, cae = 40, brillo = 1.8, suma = 0.7 })
	Vfx.motas("FxCuadritos", CFrame.new(pie + V(0, 1, 0)), { n = math.ceil(12 * k), color = c[2], color2 = c[1], area = V(radio, 0.4, radio), tam = { 1.7, 1.3, 0.3 }, vida = { 0.6, 1.1 }, vel = { radio * 1.6, radio * 4 }, abre = 42, cae = 88, giro = { 0, 360 }, brillo = 2.2, suma = 0.9 })
	Vfx.vaho(pie + V(0, 1.2, 0), radio, math.ceil(4 * k), 1.1, c[2], c[3], 0.5, 0.8)
	Vfx.piso("FxOndas", pie, radio * 0.6, radio * 2.1, 0.8, c[3], { entra = 0.7, brillo = 1.9, suma = 0.7, alfa = { 0, 0.1, 0.45, 1 }, alto = PISO + 0.1 })
	task.delay(0.16, function()
		Vfx.piso("FxOndas", pie, radio * 0.4, radio * 1.5, 0.9, c[2], { entra = 0.8, brillo = 1.7, suma = 0.7, alfa = { 0.1, 0.2, 0.5, 1 }, alto = PISO + 0.14 })
	end)
	Dibujo.sacudir(0.25 + 0.4 * k, pie)
	Dibujo.sonido("zambullida", pie, 1.15 - 0.25 * k, math.min(1, 0.5 + 0.4 * k))
end
-- Lo mismo en chico: asoma o se hunde un arco del lomo, la cola, un tentáculo.
function Mar.asoma(pos: Vector3, radio: number, tono: string)
	local s = piel(tono)
	local c, pie = s.c, alPiso(pos)
	aro(pie, radio * 0.5, radio * 1.5, 0.8, 0.55, s)
	Vfx.vuelan({ "GotaMarB", "GotaMarC" }, pie + V(0, 1, 0), 4, radio * 1.2, 0.8, 0.8, { color = s.luz, tinte = s.tinte, cae = 74 })
	Vfx.motas("FxSalpica", CFrame.new(pie + V(0, 1.4, 0)), { n = 3, color = c[3], color2 = c[1], area = V(radio, 0.3, radio), tam = { radio * 0.5, radio * 0.9, radio * 0.7 }, vida = { 0.3, 0.5 }, vel = { 5, 13 }, abre = 40, cae = 34, brillo = 1.8, suma = 0.7 })
	Vfx.piso("FxOndas", pie, radio * 0.5, radio * 1.6, 0.7, c[3], { entra = 0.6, brillo = 1.7, suma = 0.7, alfa = { 0.1, 0.25, 0.6, 1 }, alto = PISO + 0.1 })
	Dibujo.sonido("salpica", pie, 0.9, 0.5)
end
-- El mar empuja por las juntas del piso: hierve `dura` segundos en ese cuadro y revienta hacia arriba en una columna.
function Mar.geiser(pos: Vector3, medio: number, dura: number, tono: string)
	local s = piel(tono)
	local c, pie, k = s.c, alPiso(pos), medio / 5
	Vfx.motas("Burbuja", CFrame.new(pie), { cada = 22, dura = dura, color = BLANCO, area = V(medio * 1.5, 0.2, medio * 1.5), tam = { 0.3, 1.2, 1.5 }, vida = { 0.25, 0.5 }, vel = { 4, 12 }, alfa = { 0, 0.1, 0.6 }, abre = 10, brillo = 1.2, suma = 0.5 })
	for i = 0, 2 do
		task.delay(dura * i / 3, function()
			Vfx.piso("FxOndas", pie, medio * 0.25, medio * 1.15, dura * 0.45, c[2], { entra = 0.4, brillo = 1.4 + 0.3 * i, suma = 0.7, alfa = { 0.1, 0.3, 1 }, alto = PISO + 0.12 })
		end)
	end
	task.delay(dura, function()
		local giro = azar:NextNumber(0, 6)
		for i = 0, 1 do -- la columna: dos tramos de agua torcida, uno sobre otro, que suben y se vencen
			Vfx.mueve("ChorroMar", 0.5, function(f)
				local sube = math.sin(math.min(1, f * 1.15) * math.pi) ^ 0.5
				return CFrame.new(pie + V(0, (3.4 + i * 7) * k * sube, 0)) * A(math.pi / 2, 0, 0) * A(0, 0, giro + f * 9 + i * 0.8), V((1 - 0.35 * i) * (1.1 - 0.5 * f), (1 - 0.35 * i) * (1.1 - 0.5 * f), math.max(0.05, 0.95 * sube)) * k
			end, { color = s.luz, tinte = s.tinte })
		end
		corona("CoronaMarB", pie, 0.62 * k, 0.62 * k, 0.55, s, 0.5)
		Vfx.vuelan(GOTAS, pie + V(0, 8 * k, 0), 5, medio * 1.5, 0.85, 0.8, { color = s.luz, tinte = s.tinte, cae = 74 })
		Vfx.motas("FxSalpica", CFrame.new(pie + V(0, 9 * k, 0)), { n = 4, color = c[3], color2 = c[1], area = V(3, 2, 3), tam = { 2.5, 5.5, 4 }, vida = { 0.3, 0.55 }, vel = { 5, 14 }, abre = 70, cae = 40, brillo = 1.8, suma = 0.7 })
		Vfx.motas("FxCuadritos", CFrame.new(pie + V(0, 2, 0)), { n = 9, color = c[2], color2 = c[1], area = V(medio, 0.4, medio), tam = { 1.5, 1.2, 0.3 }, vida = { 0.5, 0.9 }, vel = { 18, 38 }, abre = 24, cae = 80, giro = { 0, 360 }, brillo = 2.2, suma = 0.9 })
		Vfx.fogonazo(pie + V(0, 3, 0), medio * 0.9, c[1], 0.1)
		Dibujo.sacudir(0.18, pie)
		Dibujo.sonido("chorro", pie, azar:NextNumber(1.1, 1.35), 0.55)
	end)
end
-- El agua que le escurre a una pieza que acaba de salir.
function Mar.escurre(p: BasePart, segundos: number, tono: string)
	local c = piel(tono).c
	for _, x in { -0.3, 0.3 } do
		Vfx.prende(p, CFrame.new(p.Size.X * x, -p.Size.Y * 0.3, p.Size.Z * x) * A(math.pi, 0, 0), "FxCuadritos", { cada = 13, dura = segundos, color = c[2], color2 = c[1], tam = { 1.2, 1, 0.3 }, vida = { 0.5, 0.9 }, vel = { 0, 3 }, abre = 40, cae = 62, giro = { 0, 360 }, brillo = 1.8, suma = 0.8 })
	end
end
-- Una mancha oscura tendida en el piso (no es luz: tapa). `medirMancha`: su radio.
local function mancha(): (BasePart, Beam)
	return Vfx.disco("FxSombra", 1, NEGRURA, 1, 0)
end
local function medirMancha(v: Beam, radio: number)
	local a, b, r = v.Attachment0 :: Attachment, v.Attachment1 :: Attachment, math.max(0.05, radio / 0.8) -- el dibujo deja una orilla vacía
	a.CFrame, b.CFrame = CFrame.new(0, 0, -r) * a.CFrame.Rotation, CFrame.new(0, 0, r) * b.CFrame.Rotation
	v.Width0, v.Width1 = r * 2, r * 2
end
-- Una sombra enorme bajo el piso: algo viene subiendo, y dentro se abre su ojo. `claro`: 0 se ve entera, 1 no se ve.
function Mar.sombra(tono: string?): Sombra
	local c = piel(tono).c
	local p, v = mancha()
	local ojo, ve = Vfx.disco("FxSelloAbismo", 1, c[2], 1.6, 0.8)
	local toca, giro = 0, azar:NextNumber(0, 6)
	return {
		poner = function(pos: Vector3, radio: number, claro: number)
			local ahora = os.clock()
			p.CFrame = CFrame.new(pos.X, 0.33, pos.Z) * A(0, giro + ahora * 0.3, 0)
			medirMancha(v, radio)
			v.Transparency = NumberSequence.new(claro)
			ojo.CFrame = CFrame.new(pos.X, 0.37, pos.Z) * A(0, giro - ahora * 0.9, 0)
			medirMancha(ve, radio * 0.62)
			ve.Transparency = NumberSequence.new(math.clamp(0.25 + claro * 1.2, 0, 1))
			if ahora > toca and claro < 0.7 then
				toca = ahora + 0.12
				Vfx.motas("Burbuja", CFrame.new(pos.X, 0.5, pos.Z), { n = 3, color = BLANCO, area = V(radio * 1.4, 0.2, radio * 1.4), tam = { 0.3, 1.3, 1.6 }, vida = { 0.35, 0.7 }, vel = { 4, 11 }, alfa = { 0.1, 0.1, 0.6 }, abre = 12, brillo = 1.2, suma = 0.5 })
			end
		end,
		quitar = function()
			p:Destroy()
			ojo:Destroy()
		end,
	}
end

-- ===== La aleta que caza ===== : abre el agua en cuña y debajo se ve su cuerpo entero, que nada ondulando por donde ella pasó.
local CUERPO, LOMO = 56, 17 -- largo y ancho de la silueta
function Mar.aleta(tono: string): Aleta
	local s = piel(tono)
	local c = s.c
	local cuna = Vfx.cuerpo("EstelaMar", s.luz, s.tinte)
	local base = Dibujo.parte(BLOQUE, Vector3.one * 0.2, LEJOS, c[1], NEON, 1)
	for _, x in { -1, 1 } do
		Vfx.prende(base, CFrame.new(x * 3.4, 0.8, 1.5) * A(0, 0, -x * 0.7), "FxSalpica", { cada = 11, color = c[3], color2 = c[1], tam = { 1.6, 3.4, 2.6 }, vida = { 0.25, 0.42 }, vel = { 7, 15 }, abre = 16, cae = 26, brillo = 1.6, suma = 0.7 })
	end
	Vfx.prende(base, CFrame.new(0, 0.4, 4), "Burbuja", { cada = 14, color = BLANCO, tam = { 0.4, 1.2, 0.8 }, vida = { 0.4, 0.9 }, vel = { 1, 6 }, abre = 70, brillo = 1.2, suma = 0.5 })
	local nada = Pixel.tira("FxSerpiente", LOMO, NEGRURA, NEGRURA, 1, 0)
	nada.v.Segments = 16
	local rastro, nacio = false, os.clock()
	local pasos: { { p: Vector3, d: Vector3, s: number } } = {} -- por dónde ha pasado y cuánto llevaba andado
	return {
		poner = function(pos: Vector3, dir: Vector3, vel: number)
			local ahora = os.clock()
			local plano = V(pos.X, 0, pos.Z)
			if #pasos == 0 then -- viene de atrás
				for i = 0, 28 do
					pasos[i + 1] = { p = plano - dir * i * 2.2, d = dir, s = -i * 2.2 }
				end
			end
			local ultimo = pasos[1]
			local andado = ultimo.s + (plano - ultimo.p).Magnitude
			if andado - ultimo.s > 2.2 then
				table.insert(pasos, 1, { p = plano, d = dir, s = andado })
				pasos[34] = nil
			end
			local cf = CFrame.lookAlong(V(pos.X, 0.1, pos.Z), dir)
			local k = math.clamp(0.85 + vel / 80, 0.85, 1.25)
			Vfx.colocar(cuna, cf * CFrame.new(0, -0.2, -4), V(k, k * (0.92 + 0.08 * math.sin(ahora * 17)), k))
			base.CFrame = cf * CFrame.new(0, 0.5, 0)
			if not rastro then -- ya está en su lugar: que no arrastre la estela desde donde estaba guardado
				rastro = true
				Vfx.cola(base, "FxCintaMarea", 7, c[2], c[4], 0.6, true, 0.75)
			end
			-- la cola va por donde pasó la cabeza, y da coletazos
			local largo = CUERPO * math.clamp((ahora - nacio) / 0.7, 0.3, 1)
			local atras = pasos[#pasos]
			for _, y in pasos do
				if andado - y.s >= largo - 6 then
					atras = y
					break
				end
			end
			local cola = CFrame.lookAlong(atras.p, atras.d) * CFrame.new(math.sin(ahora * 5.2) * 3.4, 0.3, 0) * A(0, math.cos(ahora * 5.2) * 0.5, 0)
			nada.a.CFrame = cf * CFrame.new(math.sin(ahora * 5.2 + 2) * 0.8, 0.22, -7) * Pixel.ACOSTADA
			nada.b.CFrame = cola * Pixel.ACOSTADA
			nada.v.CurveSize0, nada.v.CurveSize1 = largo * 0.36, largo * 0.36
		end,
		quitar = function()
			Vfx.quita(cuna)
			base:Destroy()
			Pixel.cortar({ nada })
		end,
	}
end

-- ===== Lo que sale de su boca =====
-- El agua y la luz que se le juntan antes de soltar algo. `f`: de 0 a 1.
function Mar.carga(tono: string): Carga
	local s = piel(tono)
	local c = s.c
	local base = Dibujo.parte(BLOQUE, Vector3.one * 0.2, LEJOS, c[1], NEON, 1)
	Vfx.prende(base, CFrame.new(), "FxHalo", { cada = 12, color = c[3], tam = { 6, 8 }, vida = { 0.16 }, alfa = { 0.35, 0.9 }, pega = true, brillo = 1.8, suma = 1, z = 1 })
	Vfx.prende(base, CFrame.new(), "FxBrillo", { cada = 14, color = c[1], tam = { 1, 4, 0 }, vida = { 0.16, 0.24 }, gira = { 90, 200 }, pega = true, brillo = 3, suma = 1, z = 1.5 })
	local gotas: { { trozos: { Vfx.Trozo }, eje: CFrame, fase: number } } = {}
	for i = 1, 7 do
		gotas[i] = { trozos = Vfx.cuerpo(if i % 2 == 0 then "GotaMarA" else "GotaMarB", s.luz, s.tinte), eje = A(azar:NextNumber(-1, 1), azar:NextNumber(0, 6), azar:NextNumber(-1, 1)), fase = i / 7 }
	end
	return {
		poner = function(pos: Vector3, f: number)
			base.CFrame = CFrame.new(pos)
			local ahora = os.clock()
			for _, x in gotas do -- caen en espiral hacia la boca, una y otra vez, cada vez más rápido
				local g = (ahora * (0.9 + 1.5 * f) + x.fase) % 1
				local r = (1 - g) * (5 + 4 * f)
				local giro = x.eje * A(0, g * 7, 0)
				Vfx.colocar(x.trozos, CFrame.new(pos) * giro * CFrame.new(0, 0, -r) * A(-math.pi / 2, 0, 0), Vector3.one * (0.25 + 0.95 * math.sin(g * math.pi)) * (0.5 + 0.6 * f))
			end
		end,
		quitar = function()
			base:Destroy()
			for _, x in gotas do
				Vfx.quita(x.trozos)
			end
		end,
	}
end
-- El chorro: tramos de agua torcida que corren uno tras otro, con su corazón de luz, y donde pega levanta una flor de agua.
local TRAMO, TRAMOS = 7.3, 11
function Mar.chorro(tono: string): Chorro
	local s = piel(tono)
	local c = s.c
	local rayo = Pixel.rayo(1.6, 3, c)
	local tramos: { { Vfx.Trozo } } = {}
	for i = 1, TRAMOS do
		tramos[i] = Vfx.cuerpo("ChorroMar", s.luz, s.tinte)
	end
	local punta = Vfx.cuerpo("ChorroMarPunta", s.luz, s.tinte)
	local pega = Dibujo.parte(BLOQUE, Vector3.one * 0.2, LEJOS, c[1], NEON, 1)
	Vfx.prende(pega, CFrame.new(0, 1, 0), "FxSalpica", { cada = 20, color = c[3], color2 = c[1], tam = { 3, 6.5, 5 }, vida = { 0.26, 0.45 }, vel = { 12, 26 }, abre = 55, cae = 50, brillo = 1.8, suma = 0.7 })
	Vfx.prende(pega, CFrame.new(0, 1, 0), "FxCuadritos", { cada = 30, color = c[2], color2 = c[1], tam = { 1.7, 1.3, 0.3 }, vida = { 0.4, 0.8 }, vel = { 16, 38 }, abre = 60, cae = 80, giro = { 0, 360 }, brillo = 2.2, suma = 0.9 })
	Vfx.prende(pega, CFrame.new(0, 1.5, 0), "FxHumo", { cada = 7, color = c[2], color2 = c[1], tam = { 6, 11, 14 }, vida = { 0.5, 0.9 }, vel = { 3, 9 }, abre = 70, alfa = { 0.5, 0.6, 1 }, giro = { 0, 360 }, gira = { -40, 40 }, brillo = 1, suma = 0.35 })
	local corre, antes, toca = 0, os.clock(), 0
	return {
		poner = function(desde: Vector3, hasta: Vector3)
			local ahora = os.clock()
			corre += math.min(0.1, ahora - antes) * 62
			antes = ahora
			local va = hasta - desde
			local largo = math.max(0.1, va.Magnitude)
			local cf = CFrame.lookAt(desde, hasta)
			rayo.poner(desde, va / largo, largo)
			local van, resto = corre // TRAMO, corre % TRAMO
			for i, x in tramos do
				local z = (i - 1) * TRAMO + resto - TRAMO * 0.5
				local f = math.clamp(z / 26, 0, 1)
				if z > largo - 4 then
					Vfx.colocar(x, LEJOS, V(0.01, 0.01, 0.01))
				else -- nace angosto en la boca y engorda; cada tramo lleva su vuelta y la conserva mientras corre
					local grueso = (0.4 + 0.5 * f) * (1 + 0.07 * math.sin(ahora * 31 + i * 2))
					Vfx.colocar(x, cf * CFrame.new(0, 0, -z) * A(0, 0, (i - van) * math.pi / 4 + ahora * 5), V(grueso, grueso, 0.98))
				end
			end
			Vfx.colocar(punta, cf * CFrame.new(0, 0, -(largo - 2.5)) * A(0, 0, ahora * 9), Vector3.one * (1 + 0.12 * math.sin(ahora * 37)))
			pega.CFrame = CFrame.new(hasta.X, 0.3, hasta.Z)
			if ahora > toca then
				toca = ahora + 0.16
				Vfx.piso("FxOndas", hasta, 3, 9, 0.4, c[2], { entra = 0.4, brillo = 1.7, suma = 0.7, alfa = { 0, 0.3, 1 }, alto = PISO + 0.12 })
				Dibujo.sacudir(0.16, hasta)
			end
		end,
		quitar = function()
			rayo.quitar()
			for _, x in tramos do
				Vfx.quita(x)
			end
			Vfx.quita(punta)
			pega:Destroy()
		end,
	}
end
-- Su rugido: anillos de agua que salen de `pos` hacia `dir` y burbujas por delante (sólo se ve; no pega).
function Mar.ruge(pos: Vector3, dir: Vector3, radio: number, tono: string)
	local c = piel(tono).c
	for i = 0, 2 do
		task.delay(i * 0.13, function()
			Vfx.lamina("FxOndas", CFrame.lookAlong(pos + dir * (3 + i * 5), dir) * A(-math.pi / 2, 0, 0), radio * 0.15, radio * (0.7 + 0.3 * i), 0.6, c[if i == 0 then 1 else 3], { entra = 0.6, brillo = 2, suma = 0.8, alfa = { 0, 0.1, 0.5, 1 } })
		end)
	end
	Vfx.rachas(pos, dir, 12, 3.4, radio * 4, 26, c[2])
	Vfx.motas("Burbuja", CFrame.lookAlong(pos, dir) * A(-math.pi / 2, 0, 0), { n = 16, color = BLANCO, area = V(3, 1, 3), tam = { 0.4, 1.8, 2.2 }, vida = { 0.6, 1.3 }, vel = { radio * 0.8, radio * 2.2 }, abre = 24, freno = 2, sube = 6, alfa = { 0, 0.1, 0.7 }, brillo = 1.2, suma = 0.5 })
	Vfx.alumbra(pos, radio * 2.4, c[3], 2.6, 0.5)
end

-- ===== Lo que barre y azota el piso =====
-- La cresta que empuja su cola a ras del piso; va justo donde pega.
function Mar.barre(d: Pixel.Barrido)
	local s = piel(d.tono)
	local base = CFrame.lookAlong(V(d.pos.X, 0.1, d.pos.Z), d.dir)
	local n = math.max(1, math.floor((d.r1 - d.r0) / 13 + 0.5))
	local ancho = (d.r1 - d.r0) / n
	local crestas: { { c: Pixel.Cuerpo, r: number } } = {}
	local t, salta, listo = -d.aviso, 0, false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t < 0 then
			return true
		end
		if not listo then
			listo = true
			for i = 1, n do
				local c = pieza(if i % 2 == 0 then "OlaBajaA" else "OlaBajaB", s)
				if c then
					table.insert(crestas, { c = c, r = d.r0 + (i - 0.5) * ancho })
				end
			end
			Vfx.tajo(base * CFrame.new(0, 0.5, 0), d.r1, d.angulo / 2 * d.sentido, -d.angulo / 2 * d.sentido, (d.r1 - d.r0) * 0.7, s.c[3], s.c[4], 0.55, { exacto = true, entra = d.dura, brillo = 0.5, fondo = s.c[4], crece = 1, grueso = 0.06 }) -- el agua que deja a su paso
			Dibujo.sonido("oleaje", d.pos, 1.3, 0.8)
		end
		local pasa = t - d.dura
		if pasa > 0.35 then
			for _, x in crestas do
				Pixel.dejar(x.c, partes, cfs)
			end
			return false
		end
		-- al terminar sigue un poco, por el impulso, mientras se deshace
		local grados = Pixel.anguloDe(d, t) + math.max(0, pasa) * d.angulo / d.dura * 0.3 * d.sentido
		local alto = math.min(1, t / 0.07) * (1 - math.clamp(pasa / 0.35, 0, 1))
		for i, x in crestas do
			Pixel.tallar(x.c, V(ancho / 15 * 1.05, math.max(0.03, alto * (1.1 + 0.25 * i)), 1.15))
			Pixel.llevar(x.c, base * A(0, -math.rad(grados), 0) * CFrame.new(0, 0, -x.r) * A(0, -d.sentido * math.pi / 2, 0), partes, cfs)
		end
		salta += dt
		if salta > 0.045 and pasa < 0 then
			salta = 0
			local r = azar:NextNumber(d.r0 + 4, d.r1)
			local cf = base * A(0, -math.rad(grados), 0) * CFrame.new(0, 1.4, -r)
			Vfx.motas("FxSalpica", cf, { n = 2, color = s.c[3], color2 = s.c[1], area = V(1, 0.4, 9), tam = { 2, 4.6, 3.4 }, vida = { 0.3, 0.5 }, vel = { 8, 18 }, abre = 35, cae = 44, brillo = 1.8, suma = 0.7 })
			Vfx.vuelan({ "GotaMarB", "GotaMarC" }, cf.Position, 1, 6, 0.8, 0.8, { color = s.luz, tinte = s.tinte, hacia = cf.RightVector * d.sentido, cae = 74 })
		end
		return true
	end)
end
-- Algo largo azota el piso a lo largo de una franja: el agua se abre hacia los dos lados y brinca en la punta.
function Mar.latigo(desde: Vector3, dir: Vector3, largo: number, tono: string)
	local s = piel(tono)
	local c = s.c
	local base = CFrame.lookAlong(alPiso(desde), dir)
	local punta = (base * CFrame.new(0, 0, -largo * 0.94)).Position
	for _, x in { -1, 1 } do
		Vfx.mueve("OlaBajaA", 0.5, function(f)
			return base * CFrame.new(x * (0.8 + 5.5 * (1 - (1 - f) ^ 2)), -0.3, -largo * 0.52) * A(0, -x * math.pi / 2, 0), V(largo / 15 * 0.92, math.max(0.03, 1.25 * (1 - f) ^ 1.3), 0.8)
		end, { color = s.luz, tinte = s.tinte })
	end
	Vfx.raya("FxCintaMarea", (base * CFrame.new(0, 1, 0)).Position, punta + V(0, 1, 0), 5, c[2], 0.3, { entra = 0.04, veces = 2, corre = 3, brillo = 2.2, suma = 0.85, color2 = c[4] })
	for i = 1, 4 do
		task.delay(i * 0.016, function()
			local p = base * CFrame.new(0, 1.2, -largo * i / 4.4)
			Vfx.motas("FxSalpica", p, { n = 2, color = c[3], color2 = c[1], area = V(4, 0.3, 5), tam = { 2, 5, 4 }, vida = { 0.3, 0.5 }, vel = { 7, 16 }, abre = 40, cae = 40, brillo = 1.8, suma = 0.7 })
		end)
	end
	corona("CoronaMarB", punta, 0.55, 0.6, 0.55, s, 0.4)
	Vfx.vuelan(GOTAS, punta + V(0, 1, 0), 5, 7, 0.9, 0.85, { color = s.luz, tinte = s.tinte, cae = 74 })
	Vfx.fogonazo(punta + V(0, 1.5, 0), 5, c[1], 0.1)
	Dibujo.sacudir(0.35, punta)
	Dibujo.sonido("golpazo", punta, 1.25, 0.6)
	Dibujo.sonido("salpica", punta, 0.8, 0.8)
end

-- El agua se queda hirviendo con esa forma (una franja o un cuadro): la espuma marca hasta dónde quema.
function Mar.hierve(f: Formas.Forma, dura: number, tono: string)
	local s = piel(tono)
	local c = s.c
	local base = CFrame.lookAlong(V(f.pos.X, PISO + 0.06, f.pos.Z), f.dir or V(0, 0, 1))
	local ancho, largo = (f.medio or 4) * 2, (f.medio or 4) * 2
	if f.tipo == "carril" then
		ancho, largo = f.ancho or 8, f.largo or 20
		base *= CFrame.new(0, 0, -largo / 2)
	end
	local orillas: { Pixel.Tira } = {}
	local function orilla(cf: CFrame, l: number, w: number) -- `cf`: a media orilla, viendo hacia fuera
		local o = Pixel.tira("FxCintaMarea", w, c[2], c[3], 2.1, 0.7, { largo = 22, corre = azar:NextNumber(0.25, 0.4) })
		o.a.CFrame, o.b.CFrame = cf * CFrame.new(-l / 2, 0, w / 2) * Pixel.TENDIDA, cf * CFrame.new(l / 2, 0, w / 2) * Pixel.TENDIDA
		table.insert(orillas, o)
	end
	for _, x in { -1, 1 } do
		orilla(base * CFrame.new(x * ancho / 2, 0, 0) * A(0, -x * math.pi / 2, 0), largo, math.min(ancho / 2, 5))
		if f.tipo ~= "carril" then
			orilla(base * CFrame.new(0, 0.02, x * largo / 2) * A(0, if x > 0 then math.pi else 0, 0), ancho, math.min(largo / 2, 5))
		end
	end
	local area, cuanto = V(ancho * 0.8, 0.2, largo * 0.95), ancho * largo / 98
	local boca = base * CFrame.new(0, 0.3, 0)
	Vfx.motas("Burbuja", boca, { cada = 9 * cuanto, dura = dura, color = BLANCO, area = area, tam = { 0.3, 1.1, 1.4 }, vida = { 0.25, 0.5 }, vel = { 2, 7 }, alfa = { 0, 0.1, 0.6 }, abre = 14, brillo = 1.2, suma = 0.5 })
	Vfx.motas("FxSalpica", boca, { cada = 3.4 * cuanto, dura = dura, color = c[3], color2 = c[1], area = area, tam = { 1.4, 3.2, 2.4 }, vida = { 0.3, 0.5 }, vel = { 4, 10 }, abre = 24, cae = 26, brillo = 1.7, suma = 0.7 })
	Vfx.motas("FxHumo", boca, { cada = 1.8 * cuanto, dura = dura, color = c[2], color2 = c[1], area = area, tam = { 4, 7, 9 }, vida = { 0.5, 0.9 }, vel = { 4, 9 }, alfa = { 0.6, 0.7, 1 }, giro = { 0, 360 }, gira = { -40, 40 }, brillo = 1, suma = 0.35 })
	local t, puesto = 0, -1
	Pixel.animar(function(dt)
		t += dt
		if t > dura then
			Pixel.cortar(orillas)
			return false
		end
		local claro = math.max(1 - t / 0.15, 1 - (dura - t) / 0.45, 0)
		if math.abs(claro - puesto) > 0.02 then
			puesto = claro
			for _, o in orillas do
				o.v.Transparency = NumberSequence.new(claro)
			end
		end
		return true
	end)
end

-- ===== Las olas ===== : una pared de agua que rompe y cruza toda la sala, o una bajita que se salta. `d`: lo mismo que cuenta el
-- servidor en Tacticas.muro. Se pasa por donde están los postes de luz.
function Mar.marea(d: Pixel.Muro)
	local s = piel(d.tono)
	local c = s.c
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	local alta = d.alto > 4
	local tramos, postes = Pixel.partir(d)
	type Pedazo = { c: Pixel.Cuerpo, x: number, ancho: number, i: number, atras: number }
	type Frente = { a: number, b: number, filo: Pixel.Tira, estela: Pixel.Tira, brinca: BasePart, nube: BasePart? }
	local olas: { Pedazo }, espuma: { Pedazo }, frentes: { Frente } = {}, {}, {}
	local total, ALTO, SALE = d.aviso + d.recorre / d.vel, d.alto / (if alta then 9.6 else 2.6), if alta then 0.85 else 0.6
	for _, tr in tramos do
		local largo, medio = tr[2] - tr[1], (tr[1] + tr[2]) / 2
		local n = math.max(1, math.floor(largo / 15 + 0.5))
		for i = 1, n do
			local o = pieza((if alta then "OlaMar" else "OlaBaja") .. (if (i + #olas) % 2 == 0 then "A" else "B"), s)
			if o then
				table.insert(olas, { c = o, x = tr[1] + (i - 0.5) * largo / n, ancho = largo / n / 15, i = #olas, atras = 0 })
			end
		end
		for i = 1, if alta then math.ceil(largo / 13) else 0 do -- espuma que rueda al pie
			local o = pieza(if i % 2 == 0 then "EspumaMarA" else "EspumaMarB", s)
			if o then
				table.insert(espuma, { c = o, x = azar:NextNumber(tr[1] + 1, tr[2] - 1), ancho = azar:NextNumber(0.7, 1.2), i = i + #olas, atras = azar:NextNumber(-3.4, -2) })
			end
		end
		table.insert(frentes, {
			a = tr[1], b = tr[2],
			filo = Pixel.tira("FxCintaOla", 2, c[2], c[2], 1.7, 0.7, { largo = 12, corre = 0.8, z = 0.4 }), -- hasta aquí llega
			estela = Pixel.tira("FxCintaMarea", 12, c[3], c[4], 1.5, 0.55, { largo = 34, corre = 0.3 }),
			brinca = Vfx.motas("FxCuadritos", base * CFrame.new(medio, d.alto, 0), { cada = 6 + largo * (if alta then 0.5 else 0.25), dura = total, color = c[2], color2 = c[1], area = V(largo, 0.6, 2), tam = { 1.6, 1.3, 0.3 }, vida = { 0.5, 0.9 }, vel = { 5, 16 }, abre = 60, cae = 50, giro = { 0, 360 }, brillo = 2, suma = 0.85 }),
			nube = if alta then Vfx.motas("FxHumo", base * CFrame.new(medio, d.alto, 0), { cada = 2 + largo * 0.09, dura = total, color = c[2], color2 = c[1], area = V(largo, 1, 2), tam = { 5, 10, 13 }, vida = { 0.6, 1 }, vel = { 2, 8 }, abre = 70, alfa = { 0.6, 0.7, 1 }, giro = { 0, 360 }, gira = { -40, 40 }, brillo = 1, suma = 0.35 }) else nil,
		})
	end
	Dibujo.sonido("oleaje", d.pos + d.dir * d.recorre * 0.3 + V(0, 4, 0), if alta then 0.85 else 1.15, if alta then 1 else 0.6)
	local MITAD, REDONDA = d.recorre / 2, d.recorre / 2 + 9 -- la sala es redonda: en las orillas la ola se acaba contra el muro
	local t = -d.aviso
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local va = math.clamp(d.vel * t, 0, d.recorre)
		local acaba = t - d.recorre / d.vel
		if acaba > 0.5 then
			for _, lista in { olas, espuma } do
				for _, x in lista do
					Pixel.dejar(x.c, partes, cfs)
				end
			end
			for _, x in postes do
				x.p:Destroy()
			end
			for _, x in frentes do
				Pixel.cortar({ x.filo, x.estela })
			end
			return false
		end
		local sale = if d.aviso > 0 then math.clamp((t + d.aviso) / (d.aviso * SALE), 0, 1) else 1
		sale = 1 - (1 - sale) ^ 2
		local queda = sale * (1 - math.max(0, acaba) / 0.5)
		local yo = Players.LocalPlayer and Players.LocalPlayer.Character
		local raiz = yo and yo:FindFirstChild("HumanoidRootPart")
		local tu = if raiz and raiz:IsA("BasePart") then base:PointToObjectSpace(raiz.Position) else nil
		local mira = base:PointToObjectSpace(ojo())
		local ahora = os.clock()
		for _, lista in { olas, espuma } do
			for _, x in lista do
				local dentro = math.clamp((REDONDA - math.sqrt(x.x * x.x + (va - MITAD) ^ 2)) / 9, 0, 1)
				local alto = queda * dentro
				if alto < 0.04 then
					Pixel.llevar(x.c, LEJOS, partes, cfs)
				else
					-- mientras te pasa por encima, o por la cámara, no te esconde
					local tapa = alta and (tu and math.abs(tu.Z + va) < 7 and math.abs(tu.X - x.x) < 9 or math.abs(mira.Z + va) < 8 and math.abs(mira.X - x.x) < 9)
					Pixel.aclara(x.c, if tapa then 0.78 else 0)
					if lista == olas then
						local onda = math.sin(ahora * 4.2 + x.i * 1.7)
						Pixel.tallar(x.c, V(x.ancho * 1.01, math.max(0.03, math.floor(ALTO * alto * (1 + 0.06 * onda) * 24 + 0.5) / 24), 1)) -- de a escalones: cambiar de tamaño cuesta
						Pixel.llevar(x.c, base * CFrame.new(x.x, 0, 0.4 - va), partes, cfs)
					else
						local rueda = ahora * 5 + x.i * 2
						Pixel.tallar(x.c, Vector3.one * x.ancho)
						Pixel.llevar(x.c, base * CFrame.new(x.x, 0.6 + 0.7 * math.abs(math.sin(rueda)), x.atras - va) * A(-rueda, x.i, 0), partes, cfs)
					end
				end
			end
		end
		for _, x in postes do
			table.insert(partes, x.p)
			table.insert(cfs, base * CFrame.new(x.x, (d.alto + 1.5) * (queda - 0.5), -0.8 - va))
		end
		local claro = NumberSequence.new(1 - queda)
		local cuerda = math.sqrt(math.max(1, REDONDA ^ 2 - (va - MITAD) ^ 2)) - 4 -- cuánto mide aquí la sala, del centro a la orilla
		for _, x in frentes do
			local a, b = math.clamp(x.a, -cuerda, cuerda), math.clamp(x.b, -cuerda, cuerda)
			local z = if alta then -3.6 else -2.4
			x.filo.a.CFrame, x.filo.b.CFrame = base * CFrame.new(a, 1.2, z - va) * Pixel.DE_PIE, base * CFrame.new(b, 1.2, z - va) * Pixel.DE_PIE
			local w = math.min(12, va + 1)
			x.estela.a.CFrame, x.estela.b.CFrame = base * CFrame.new(a, PISO + 0.1, w / 2 + 3 - va) * Pixel.TENDIDA, base * CFrame.new(b, PISO + 0.1, w / 2 + 3 - va) * Pixel.TENDIDA
			x.estela.v.Width0, x.estela.v.Width1 = w, w
			x.filo.v.Transparency, x.estela.v.Transparency = claro, claro
			local medio, largo = (a + b) / 2, math.max(0.2, b - a)
			x.brinca.Size = V(largo, 0.6, 2)
			table.insert(partes, x.brinca)
			table.insert(cfs, base * CFrame.new(medio, math.max(0.5, d.alto * queda), -1.5 - va))
			local nube = x.nube
			if nube then
				nube.Size = V(largo, 1, 2)
				table.insert(partes, nube)
				table.insert(cfs, base * CFrame.new(medio, d.alto * queda * 0.8, 1 - va))
			end
		end
		return true
	end)
end

-- ===== Las espinas del tablero ===== : brotan en las casillas encendidas en cuanto truena. Muchas junto a ti; lejos, una por casilla.
function Mar.espinas(f: Formas.Forma, dura: number)
	local s = piel("ABISMO")
	task.delay(dura, function()
		local casilla, medio = f.casilla or 16, f.medio or 64
		local yo = ojo()
		local cuerpo = Players.LocalPlayer and Players.LocalPlayer.Character
		local tu = if cuerpo then cuerpo:GetPivot().Position else yo
		local hacia = V(tu.X - yo.X, 0, tu.Z - yo.Z)
		local lista: { Vector3 } = {}
		for x = -medio + casilla / 2, medio, casilla do
			for z = -medio + casilla / 2, medio, casilla do
				local p = V(f.pos.X + x, PISO, f.pos.Z + z)
				if x * x + z * z < 78 * 78 and Formas.dentro(f, p) then
					table.insert(lista, p)
				end
			end
		end
		table.sort(lista, function(a: Vector3, b: Vector3): boolean
			return (a - yo).Magnitude < (b - yo).Magnitude
		end)
		for i, p in lista do
			if i > 19 then
				break
			end
			for k = 1, if i <= 6 then 3 elseif i <= 13 then 2 else 1 do
				local donde = p + (if i <= 13 then A(0, k * 2.1 + i, 0) * V(casilla * 0.27, 0, 0) else Vector3.zero)
				-- entre tú y la cámara, o pegadas a ella, salen chicas: no deben tapar la pelea
				local f = if hacia.Magnitude > 1 then math.clamp((donde - yo):Dot(hacia) / hacia:Dot(hacia), -0.4, 1) else 0
				local roza = (V(yo.X, donde.Y, yo.Z) + hacia * f - donde).Magnitude
				local chica = roza < 9
				local nombre = if chica then "EspinaMarA" else ({ "EspinaMarC", "EspinaMarB", "EspinaMarA" })[(k + i) % 3 + 1]
				Vfx.brota(nombre, CFrame.new(donde - V(0, 0.4, 0)) * A(0, azar:NextNumber(0, 6), 0), if chica then 0.34 else azar:NextNumber(0.75, 1.05), { entra = azar:NextNumber(0.08, 0.14), queda = 0.32, calor = 0.08, ardor = s.c[3], sale = "hunde", desde = V(0.5, 0.05, 0.5), color = s.luz })
			end
			if i <= 10 then
				Vfx.motas("FxSalpica", CFrame.new(p + V(0, 1.5, 0)), { n = 2, color = s.c[3], color2 = s.c[1], area = V(casilla * 0.6, 0.3, casilla * 0.6), tam = { 2.5, 6, 5 }, vida = { 0.3, 0.5 }, vel = { 8, 18 }, abre = 30, cae = 40, brillo = 1.8, suma = 0.7 })
			end
		end
		Dibujo.sacudir(0.5, f.pos)
	end)
end

-- ===== El remolino ===== : brazos de agua que giran cada vez más rápido alrededor de un hoyo negro. Todo se va hacia dentro.
export type Corriente = { pos: Vector3, radio: number, vel: number, gira: number, dura: number }
function Mar.remolino(d: Corriente)
	local s = piel("ABISMO")
	local c = s.c
	local pie = alPiso(d.pos)
	local brazos: { { c: Pixel.Cuerpo, a: number, dentro: boolean } } = {}
	for i = 1, 3 do
		for _, nombre in { "RemolinoMar", "RemolinoMarB" } do
			local o = pieza(nombre, s)
			if o then
				table.insert(brazos, { c = o, a = i / 3 * math.pi * 2, dentro = nombre == "RemolinoMarB" })
			end
		end
	end
	local hoyo, hv = mancha()
	local sello = Vfx.disco("FxSelloAbismo", 14, c[2], 1.7, 0.8)
	local bandas: { { p: BasePart, v: Beam, rapido: number } } = {}
	for i, r in { d.radio * 1.05, d.radio * 0.72, d.radio * 0.4 } do -- el agua misma: ondas que giran acostadas
		local p, v = Vfx.disco("FxOndas", r, c[if i == 2 then 3 else 4], 1.5, 0.6)
		bandas[i] = { p = p, v = v, rapido = 0.6 + i * 0.7 }
	end
	Cine.oscurecer(pie, rgb(200, 190, 255), d.dura + 0.9)
	Dibujo.sonido("vortice", pie, 0.9, 1)
	local t, giro, toca = 0, 0, 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t > d.dura + 0.25 then
			for _, x in brazos do
				Pixel.dejar(x.c, partes, cfs)
			end
			hoyo:Destroy()
			sello:Destroy()
			for _, x in bandas do
				x.p:Destroy()
			end
			return false
		end
		local f = math.clamp(t / d.dura, 0, 1)
		giro += dt * (0.9 + 2.2 * f)
		local abre = 1 - (1 - math.clamp(t / 0.6, 0, 1)) ^ 2
		local cierra = math.clamp((t - d.dura + 0.1) / 0.35, 0, 1)
		for _, x in brazos do
			-- los de dentro se hunden antes del final: ahí se pinta el aviso de la mordida
			local alto = abre * (1 - (if x.dentro then math.clamp((t - d.dura + 1.15) / 0.35, 0, 1) else cierra))
			local k = (1.3 - 0.3 * abre) * (if x.dentro then 0.95 else d.radio / 35) * (1 - 0.25 * cierra)
			Pixel.tallar(x.c, V(k, math.max(0.03, math.floor(alto * 20 + 0.5) / 20 * (if x.dentro then 1 else 0.62)), k)) -- los de fuera, bajitos: no deben tapar a quien pelea
			Pixel.llevar(x.c, CFrame.new(pie - V(0, 0.4, 0)) * A(0, x.a + giro * (if x.dentro then 1.9 else 1), 0), partes, cfs)
		end
		local r = 15 * abre * (1 + 0.05 * math.sin(t * 9))
		medirMancha(hv, r)
		hv.Transparency = NumberSequence.new(math.max(1 - abre, cierra))
		table.insert(partes, hoyo)
		table.insert(cfs, CFrame.new(pie - V(0, 0.06, 0)) * A(0, giro * 1.4, 0))
		table.insert(partes, sello)
		table.insert(cfs, CFrame.new(pie + V(0, 0.05, 0)) * A(0, giro * 0.5, 0))
		for _, x in bandas do
			x.v.Transparency = NumberSequence.new(math.max(0.35, 1 - abre * 0.65, cierra))
			table.insert(partes, x.p)
			table.insert(cfs, CFrame.new(pie + V(0, 0.02, 0)) * A(0, giro * x.rapido, 0))
		end
		toca -= dt
		if toca <= 0 and t < d.dura - 0.5 then
			toca = 0.3
			Vfx.junta(pie + V(0, 2, 0), d.radio * 0.8, 9, c[2], 0.6)
			local a = azar:NextNumber(0, 6)
			local p = pie + V(math.cos(a), 0, math.sin(a)) * d.radio * 0.75
			Vfx.vuelan(GOTAS, p + V(0, 1, 0), 2, 9, 1, 0.8, { color = s.luz, tinte = s.tinte, hacia = (pie - p).Unit * 1.5, cae = 60 })
		end
		return true
	end)
end

return Mar
