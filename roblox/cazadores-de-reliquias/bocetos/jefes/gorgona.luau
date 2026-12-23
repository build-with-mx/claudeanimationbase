--!strict
-- Boceto: la Reina Gorgona en el Jardín de las Estatuas. Mármol claro comido por la selva, al atardecer, y
-- cazadores hechos piedra por mirarla. En el piso, una gran serpiente en espiral bebe de la fuente de veneno.
local Config = require(game:GetService("ReplicatedStorage").Compartido.Config)
local Obra = require(script.Parent.Obra)
local pieza, adorno, cilindro, bola, barra, cuna = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.bola, Obra.barra, Obra.cuna
local rgb, V, rad, sin, cos, M, LISO = Color3.fromRGB, Vector3.new, math.rad, math.sin, math.cos, Enum.Material, Enum.Material.SmoothPlastic

local MARMOL, CREMA, GRIS = rgb(232, 222, 198), rgb(246, 236, 212), rgb(158, 166, 174)
local JADE, HONDO, LIMO, PIEL, VIENTRE = rgb(40, 164, 116), rgb(16, 104, 84), rgb(20, 138, 96), rgb(112, 196, 146), rgb(240, 236, 184)
local BRONCE, ORO, NEGRO, MASCARA = rgb(164, 102, 50), rgb(255, 196, 78), rgb(20, 40, 38), rgb(232, 232, 220)
local VENENO, SOL, VINO = rgb(170, 255, 40), rgb(255, 208, 104), rgb(112, 28, 62)
local PASTO, SETO, HOJA, LIANA, TRONCO = rgb(104, 140, 58), rgb(40, 92, 50), rgb(84, 144, 58), rgb(62, 140, 62), rgb(108, 84, 62)

local Idea = {}
Idea.jugador = 30
Idea.luz = {
	musica = "exploracion", hora = 17.7, brillo = 3, techado = rgb(126, 130, 112), afuera = rgb(150, 152, 128),
	aire = rgb(255, 208, 96), lejania = rgb(56, 146, 128), densidad = 0.3, bruma = 2.6, tinte = rgb(255, 250, 238),
} :: Config.Clima
Idea.fotos = {
	{ "frente", V(6, 7, 78), V(0, 14.6, 0), 34 },
	{ "arriba", V(0, 190, 1), V(0, 0, 0), 60 },
	{ "cerca", V(4, 17.6, 31), V(0, 20.2, 0), 46 },
	{ "huida", V(18.5, 2.8, 51), V(9.8, 14.4, 0), 45 },
} :: { { any } }

local base = CFrame.new()
type Filas = { { number } }

local function C(x: number, y: number, z: number, gx: number?, gy: number?, gz: number?): CFrame -- giros en grados
	return base * CFrame.new(x, y, z) * CFrame.Angles(rad(gx or 0), rad(gy or 0), rad(gz or 0))
end
local function polar(giro: number, radio: number, y: number): CFrame -- 0 es la entrada y + va a la derecha; su +Z mira hacia afuera
	return C(sin(rad(giro)) * radio, y, cos(rad(giro)) * radio, 0, giro)
end
-- Cada fila: ancho, alto, fondo, x, y, z y giros en grados. Con lado = -1 sale en espejo.
local function bloques(nombre: string, cf: CFrame, lado: number, color: Color3, material: Enum.Material, filas: Filas)
	for _, f in filas do
		local giro = CFrame.Angles(rad(f[7] or 0), rad((f[8] or 0) * lado), rad((f[9] or 0) * lado))
		adorno(pieza(nombre, V(f[1], f[2], f[3]), cf * CFrame.new(f[4] * lado, f[5], f[6]) * giro, color, material))
	end
end
-- Palo redondo que se pasa un poco de sus puntas: así un codo entre dos no deja hueco.
local function palo(nombre: string, a: Vector3, b: Vector3, grosor: number, color: Color3, material: Enum.Material?)
	local d = (b - a).Unit * grosor * 0.14
	adorno(barra(nombre, a - d, b + d, grosor, color, material or LISO))
end

-- LA REINA. Cola enroscada, de la punta a la cadera: giro, radio, altura, grosor y en cuántos tramos llega a la fila siguiente.
local ROSCA: Filas = {
	{ 86, 18.2, 7.4, 1.4, 1 }, { 78, 19.6, 4.2, 2.2, 1 }, { 62, 19, 1.8, 3.2, 4 }, { -40, 16.4, 2.4, 4.8, 2 }, { -90, 15.6, 2.7, 5.4, 4 }, { -270, 12.4, 2.9, 5.8, 5 },
	{ -450, 9.2, 3.1, 6, 2 }, { -540, 6.6, 4, 6, 1 }, { -612, 3.2, 6, 5.8, 1 }, { -640, 1.2, 8.6, 5.4, 1 }, { -640, 0, 11.4, 4.9, 0 },
}
local function cola()
	local antes, grueso, n = polar(ROSCA[1][1], ROSCA[1][2], ROSCA[1][3]).Position, ROSCA[1][4], 0
	for i = 1, #ROSCA - 1 do
		local a, b = ROSCA[i], ROSCA[i + 1]
		for k = 1, a[5] do
			local function entre(c: number): number return a[c] + (b[c] - a[c]) * k / a[5] end
			local p, g = polar(entre(1), entre(2), entre(3)).Position, entre(4)
			palo("Cola", antes, p, (g + grueso) / 2, if n % 3 == 2 then HONDO else JADE)
			antes, grueso, n = p, g, n + 1
		end
	end
	for i = 0, 2 do
		adorno(bola("Cascabel", 2.5 - i * 0.45, polar(86, 18.1 - i * 0.6, 7.7 + i * 1.35).Position, if i == 1 then VIENTRE else ORO, LISO)) -- suena antes de que mire
		adorno(cilindro("Vientre", 4.7 - i * 0.25, 1.7, C(2.2 - i * 0.6, 5.7 + i * 1.5, 1.9 - i * 0.3, 6, 0, 12 + i * 2), if i % 2 == 0 then VIENTRE else VIENTRE:Lerp(JADE, 0.2), LISO))
	end
end

local function torso(t: CFrame)
	adorno(cilindro("Cinturon", 6, 1.2, t * CFrame.new(0, 0.3, 0), ORO, LISO))
	adorno(cilindro("Cuello", 3, 2.6, t * CFrame.new(0, 7.8, 0), PIEL, LISO))
	bloques("Coraza", t, 1, BRONCE, M.CorrodedMetal, { { 6.2, 5, 6.2, 0, 4.5, 0, 0, 45 } }) -- de esquina: una cara al sol y otra en sombra
	bloques("Coraza", t, 1, ORO, LISO, { { 6.5, 0.6, 6.5, 0, 2.2, 0, 0, 45 }, { 2.8, 2.8, 0.7, 0, -0.1, 3.7, -8, 0, 45 } })
	bloques("Gema", t, 1, VENENO, M.Neon, { { 1.7, 1.7, 0.6, 0, 4.2, 4.4, 0, 0, 45 } })
	for _, s in { -1, 1 } do
		bloques("Coraza", t * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, rad(s * 45), 0), s, ORO, LISO, { { 6, 0.8, 0.3, 0.1, 1.1, 3.1, 0, 0, 25 } }) -- la V que baja a la gema
		local hombro = t * CFrame.new(s * 5.6, 6, 0)
		adorno(bola("Hombrera", 5, hombro.Position, BRONCE, M.CorrodedMetal))
		adorno(cilindro("Hombrera", 5.3, 0.8, hombro * CFrame.Angles(0, 0, rad(s * -36)), ORO, LISO))
	end
end

-- Cada brazo: lado, hombro (en el torso), codo, muñeca, hacia dónde van las garras y hacia dónde mira la palma.
local BRAZOS = {
	{ 1, V(5.8, 5.8, 0), V(12.6, 15.5, 2), V(17, 22.1, 4), V(0.15, 1, 0.2), V(0, -0.2, 1) },
	{ -1, V(-5.8, 5.8, 0), V(-11.8, 12.7, 3.4), V(-16.4, 9, 9), V(-0.35, 0.45, 1), V(0, 1, 0) },
} :: { { any } }
local function brazos(t: CFrame)
	for _, b in BRAZOS do
		local lado, hombro, codo, muneca = b[1], t * b[2], base * b[3], base * b[4]
		palo("Brazo", hombro, codo, 2.4, PIEL)
		palo("Brazo", codo, muneca, 2.1, PIEL)
		palo("Brazal", codo:Lerp(muneca, 0.32), codo:Lerp(muneca, 0.78), 3, BRONCE, M.CorrodedMetal)
		local mano = CFrame.lookAt(muneca, muneca + base.Rotation * b[5], base.Rotation * b[6])
		for i, g in { { -0.95, 20, 3.4 }, { 0, 0, 3.9 }, { 0.95, -20, 3.4 }, if lado > 0 then { 1.4, -72, 2.6 } else nil } do -- garras; la mano en alto enseña el pulgar
			local dedo = mano * CFrame.new(g[1] * lado, 0.1, if i == 4 then -0.4 else -1.9) * CFrame.Angles(rad(24), rad(g[2] * lado), 0)
			adorno(cuna("Garra", V(0.9, 1.1, g[3]), dedo * CFrame.new(0, 0, -g[3] / 2) * CFrame.Angles(0, 0, rad(90)), NEGRO, LISO))
		end
		local palma = adorno(pieza("Mano", V(2.6, 1.2, 2.4), mano * CFrame.new(0, 0, -0.9), PIEL, LISO))
		if lado > 0 then -- de la garra en alto escurre veneno
			Obra.nube(palma, { color = VENENO, tamano = 0.9, tamano2 = 0.3, vida = 1.6, rapidez = 3, porSegundo = 14, brilla = 1, cae = -12, abre = 60 })
		end
	end
end

-- Melena de serpientes. Cada fila: hacia dónde sale (0 = arriba, + a la derecha), largo, hacia qué lado se curva y cuánto se adelanta.
local MELENA: Filas = {
	{ -2, 8.4, 1, 1 }, { -31, 8.6, -1, 1.6 }, { 30, 8.7, 1, 1.6 }, { -58, 9.6, -1, 1.2 }, { 57, 9.5, 1, 1.2 },
	{ -86, 9.2, -1, 2.4 }, { 85, 9.3, 1, 2.4 }, { -116, 8.4, 1, 3 }, { 116, 8.4, -1, 3 },
}
local function cabeza(h: CFrame)
	adorno(bola("Nuca", 7.8, h * V(0, 1, -2.4), HONDO, LISO))
	for _, s in { -1, 1 } do
		local p = h * CFrame.new(0, 0, 2) * CFrame.Angles(0, rad(s * 20), 0) -- media máscara: se dobla en la línea de la nariz
		bloques("Mascara", p, s, MASCARA, M.Marble, { { 3.3, 3.8, 1.8, 1.6, 1.2, -0.9 } })
		adorno(cuna("Mascara", V(1.8, 2.9, 3.3), p * CFrame.new(s * 1.6, -2.15, -0.9) * CFrame.Angles(0, rad(s * -90), rad(180)), MASCARA, M.Marble))
		bloques("Cuenca", p, s, NEGRO, LISO, { { 2.6, 1.35, 0.4, 1.6, 0.6, 0, 0, 0, 16 } })
		bloques("Ojo", p, s, VENENO, M.Neon, { { 2, 0.7, 0.4, 1.6, 0.55, 0.1, 0, 0, 16 } })
		bloques("Tiara", p, s, ORO, LISO, { { 3.8, 1, 0.9, 1.7, 2.5, 0.1, 0, 0, 12 } })
	end
	bloques("Mascara", h, 1, MASCARA, M.Marble, { { 0.9, 2.7, 1, 0, -0.5, 2.1, -8 } })
	bloques("Boca", h, 1, VINO, LISO, { { 1.8, 0.5, 0.5, 0, -2.4, 1.9 } })
	bloques("Tiara", h, 1, ORO, LISO, { { 2, 2, 0.8, 0, 3.4, 2.2, 0, 0, 45 } })
	for i, s in MELENA do
		local function en(giro: number, largo: number, z: number): Vector3
			return h * V(sin(rad(giro)) * largo, 1 + cos(rad(giro)) * largo, z)
		end
		local p = { en(s[1], 3, -1.2), en(s[1] + 15 * s[3], s[2] * 0.54, -0.6), en(s[1] - 6 * s[3], s[2] * 0.8, 0.4), en(s[1] + 4 * s[3], s[2], s[4]) }
		for k = 1, 3 do
			palo("Serpiente", p[k], p[k + 1], 2.5 - k * 0.24, if k == 2 then JADE else HONDO)
		end
		local mira = s[1] + 34 * s[3]
		local arriba = mira - (if mira > 0 then 90 else -90)
		local cf = CFrame.lookAt(p[4], p[4] + h.Rotation * V(sin(rad(mira)), cos(rad(mira)), 0.35), h.Rotation * V(sin(rad(arriba)), cos(rad(arriba)), 0.2))
		adorno(cuna("Serpiente", V(2.5, 1.9, 3.5), cf * CFrame.new(0, 0.3, -1.2), JADE, LISO))
		bloques("Serpiente", cf, 1, HONDO, LISO, if i < 8 then { { 1.9, 0.55, 2.7, 0, -0.95, -1.1, -26 } } else {}) -- las dos de abajo cierran la boca
		bloques("Ojo", cf, 1, VENENO, M.Neon, { { 2.74, 0.65, 0.65, 0, 0.12, -0.42, 45 } })
	end
end

local function suelo()
	pieza("Pasto", V(220, 4, 220), C(0, -3.4, 0), PASTO, M.Grass)
	pieza("Camino", V(24, 1, 50), C(0, -0.6, 85), MARMOL, M.Marble)
	for _, d in { { 154, -0.6, MARMOL }, { 134, -0.05, ORO }, { 129, 0, CREMA }, { 43, 0.05, ORO }, { 39.6, 0.1, VINO } } :: { { any } } do -- capas del mosaico: diámetro, altura y color
		cilindro("Mosaico", d[1], 1.2, C(0, d[2] - 0.6, 0), d[3], M.Marble)
	end
	local n, antes = 26, polar(500, 25, 0).Position -- la gran serpiente, de la cola a la cabeza
	for i = 1, n do
		local f = i / n
		local p = polar(500 - 586 * f, 25 + 25 * f, 0).Position
		local ancho = 3 + 7 * math.min(1, f * 1.8)
		local cf = CFrame.lookAt(antes:Lerp(p, 0.5), p) + V(0, i % 2 * 0.05 - 0.12, 0)
		adorno(pieza("Espiral", V(ancho, 0.4, (p - antes).Magnitude + ancho * 0.24), cf, if i % 3 == 0 then HONDO else LIMO, M.Marble))
		antes = p
	end
	local rombo = polar(-92, 50, 0) * CFrame.Angles(0, rad(45), 0)
	bloques("Espiral", rombo, 1, LIMO, M.Marble, { { 14, 0.4, 14, 0, 0.02, 0 } })
	bloques("Espiral", rombo, 1, ORO, M.Neon, { { 3.4, 0.4, 3.4, -4, 0.08, 2 }, { 3.4, 0.4, 3.4, 2, 0.08, -4 } })
end

local function fuente(cf: CFrame)
	for _, q in { { 17, 2.8, 1.4 }, { 3.4, 8, 4 }, { 8, 1.4, 8 } } do -- diámetro, alto y altura del centro
		cilindro("Fuente", q[1], q[2], cf * CFrame.new(0, q[3], 0), MARMOL, M.Marble)
	end
	adorno(cilindro("Veneno", 6.6, 0.4, cf * CFrame.new(0, 8.6, 0), VENENO, M.Neon))
	local charco = adorno(cilindro("Veneno", 14.4, 0.4, cf * CFrame.new(0, 2.8, 0), VENENO, M.Neon))
	Obra.luz(charco, VENENO, 40, 3)
	Obra.nube(charco, { color = VENENO, color2 = JADE, tamano = 3, tamano2 = 6, vida = 4, rapidez = 4, porSegundo = 5, clara = 0.8, brilla = 0.5, cae = 1, abre = 40 })
	for _, s in { -1, 1 } do
		Obra.caida("Chorro", cf * V(s * 3.8, 8.2, 0), cf * V(s * 4.6, 2.8, 0), 1.6, VENENO, 0.8, 2)
	end
end

-- Cazadores hechos piedra: x, z y hacia dónde miran. Sus bloques cuelgan de una articulación: ancho, largo, fondo, x, y, z, giro en X y en Z.
local ESTATUAS: { { lugar: { number }, filas: Filas } } = {
	{ lugar = { 21.5, 33, 28 }, filas = { -- corre, con ojos y boca de susto
		{ 2, 2.1, 1.1, 0, 2, 0, 200 }, { 1.2, 1.3, 1.2, 0, 4, 0.8, 192 }, { 1, 2.3, 1, 0.55, 2.2, 0, -52 }, { 1, 2.3, 1, -0.55, 2.2, 0, 40 }, { 0.9, 2.1, 0.9, 1.5, 3.8, 0.6, 66 },
		{ 0.9, 2.1, 0.9, -1.5, 3.8, 0.6, -58 }, { 0.2, 0.34, 0.1, 0.27, 4.5, 1.52, 192 }, { 0.2, 0.34, 0.1, -0.27, 4.5, 1.52, 192 }, { 0.5, 0.26, 0.1, 0, 4.1, 1.44, 192 } } },
	{ lugar = { -20.8, 14.6, 80 }, filas = { -- se cubre con el escudo
		{ 2, 2.1, 1.1, 0, 1.9, 0, 170 }, { 1.2, 1.3, 1.2, 0, 3.8, -0.3, 200 }, { 1, 2.3, 1, 0.6, 2.1, 0, -40 }, { 1, 2.3, 1, -0.6, 2.1, 0, 34 }, { 0.9, 2, 0.9, 1.5, 3.6, 0, -96 }, { 0.9, 2, 0.9, -1.5, 3.6, 0, -84 } } },
	{ lugar = { 22.5, 7, 252 }, filas = { -- alza la espada
		{ 2, 2.1, 1.1, 0, 2, 0, 174 }, { 1.2, 1.3, 1.2, 0, 4, -0.2, 170 }, { 1, 2.2, 1, 0.5, 2.1, 0, -14, 8 }, { 1, 2.2, 1, -0.5, 2.1, 0, 22, -8 }, { 0.9, 2.1, 0.9, 1.5, 3.7, 0, 196 },
		{ 0.9, 2.1, 0.9, -1.5, 3.9, 0, -30, -34 }, { 0.6, 4.8, 0.3, 1.5, 5.9, 0.4, 204 }, { 1.7, 0.4, 0.5, 1.5, 6.6, 0.5, 204 } } },
}
local function estatuas()
	for _, e in ESTATUAS do
		local cf, k = C(e.lugar[1], 0.1, e.lugar[2], 0, e.lugar[3]), 1.25
		for _, f in e.filas do
			local parte = cf * CFrame.new(V(f[4], f[5], f[6]) * k) * CFrame.Angles(rad(f[7]), 0, rad(f[8] or 0)) * CFrame.new(0, f[2] * k / -2, 0)
			pieza("Estatua", V(f[1], f[2], f[3]) * k, parte, if f[3] < 0.2 then NEGRO else GRIS, M.Slate)
		end
	end
	cilindro("Estatua", 5, 0.5, C(-20.8, 0.1, 14.6, 0, 80) * CFrame.new(0, 4.2, 3) * CFrame.Angles(rad(80), 0, 0), GRIS, M.Slate)
end

local function cielo()
	local centro = C(-8, 43, -107)
	adorno(cilindro("Sol", 62, 1, centro * CFrame.Angles(rad(90), 0, 0), SOL, M.Neon)).CastShadow = false
	for _, q in { { -47, 136 }, { -24, 190 }, { -1, 190 }, { 24, 190 }, { 49, 134 } } do -- rayos que se abren atrás del sol: giro y largo
		local ancho = q[2] * 0.174
		local cf = centro * CFrame.Angles(0, 0, rad(-q[1])) * CFrame.new(ancho / 2, q[2] / 2, -2.5) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, 0, rad(-90))
		local rayo = adorno(cuna("Rayo", V(0.2, ancho, q[2]), cf, SOL, M.Neon))
		rayo.Transparency, rayo.CastShadow = 0.88, false
	end
	Obra.luz(Obra.vacio("LuzRostro", Vector3.one, C(2, 21, 11)), rgb(255, 240, 200), 22, 2.4)
	for _, s in { -1, 1 } do
		Obra.luz(Obra.vacio("Contraluz", Vector3.one, C(s * 22, 27.5, -15)), SOL, 46, 3) -- el sol le dibuja la orilla a la Reina
		Obra.nube(Obra.vacio("Polen", V(40, 10, 50), C(s * 34, 9, 4)), { color = rgb(255, 236, 150), tamano = 0.6, tamano2 = 0.3, vida = 8, rapidez = 3, porSegundo = 5, brilla = 1, abre = 180 })
	end
end

local function columnata()
	for _, c in { { 126, 28 }, { 100, 12 }, { 76, 28 }, { 44, 28 }, { -142, 28 }, { -117, 28 }, { -88, 28 }, { -62, 14 }, { -38, 28 } } do -- giro y altura; las rotas no llevan capitel
		local cf = polar(c[1], 61, 0)
		cilindro("Columna", 4.8, c[2], cf * CFrame.new(0, c[2] / 2, 0), MARMOL, M.Marble)
		pieza("Columna", V(7, 1.8, 7), cf * CFrame.new(0, if c[2] > 25 then c[2] + 0.8 else 0.9, 0), MARMOL, M.Marble)
	end
	pieza("Dintel", V(38, 4, 5), polar(60, 59.6, 31.6), CREMA, M.Marble) -- lo que queda del techo
	for _, q in { { -129.5, 35, -1 }, { 129, 19, 1 } } do -- giro, largo y de qué lado le cuelga la hiedra
		local cf = polar(q[1], 59.6, 31.6)
		pieza("Dintel", V(q[2], 4, 5), cf, CREMA, M.Marble)
		bloques("Liana", cf, q[3], LIANA, M.LeafyGrass, { { 15, 1.2, 5.8, -1, 2.2, 0, 0, 0, 3 } })
		for _, h in { { -6.4, 4, 8, 1 }, { -3.4, 2, 13, 1 }, { -1.1, 2.6, 13, -1 }, { 3.8, 4, 6, -1 } } do -- puntas: dónde, ancho, largo y hacia dónde caen
			adorno(cuna("Liana", V(0.5, h[2], h[3]), cf * CFrame.new(h[1] * q[3], 2.4 - h[3] / 2, -2.8) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, 0, rad(q[3] * h[4] * 90)), LIANA, M.LeafyGrass))
		end
	end
	adorno(cuna("Dintel", V(5, 4, 5), polar(129, 59.6, 31.6) * CFrame.new(12, 0, 0) * CFrame.Angles(0, rad(-90), 0), CREMA, M.Marble)) -- la punta rota
	for i = 0, 13 do -- setos que cierran el jardín
		pieza("Seto", V(32, 9, 6), polar(22 + i * 24.3, 75, 3.4), if i % 2 == 0 then SETO else HOJA, M.Grass)
	end
	for _, b in { { 164, 9, 10 }, { 164, 5.4, 16.4 }, { -156, 9, 10 }, { -156, 5.4, 16.4 } } do -- setos recortados en bola
		adorno(bola("Seto", b[2], polar(b[1], 74, b[3]).Position, HOJA, M.Grass))
	end
	for _, a in { { -66, -94, 40, 32 }, { 74, -92, 44, 34 } } do -- los árboles de la selva se asoman
		adorno(barra("Tronco", base * V(a[1], -2, a[2]), base * V(a[1] + 3, a[3], a[2]), 5, TRONCO, M.Wood))
		for i, q in { { -0.35, -0.05, 0.1, 0.9 }, { 0.42, 0.1, -0.1, 0.8 }, { 0, 0.35, 0, 0.75 } } do
			adorno(bola("Copa", a[4] * q[4], base * V(a[1] + a[4] * q[1], a[3] + a[4] * q[2], a[2] + a[4] * q[3]), if i == 2 then HOJA else SETO, M.Grass))
		end
	end
end

function Idea.construir(donde: CFrame)
	base = donde
	local t = C(0, 10.9, 0, 7, 4, -4) -- la cintura; la cabeza va encima, ladeada y viendo hacia abajo
	cola()
	torso(t)
	brazos(t)
	cabeza(t * CFrame.new(0, 10.6, 0.8) * CFrame.Angles(rad(5), 0, rad(6)))
	suelo()
	fuente(polar(-113, 50, 0))
	estatuas()
	cielo()
	columnata()
end

return Idea
