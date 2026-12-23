--!strict
-- Boceto de jefe nuevo: el Fénix de Fuego Azul, a punto de despegar de su nido en el fondo de un cráter.
-- Al vencerlo se vuelve huevo y hay que romperlo antes de que renazca: por eso el huevo es lo único grande y dorado del lugar.
local Config = require(game:GetService("ReplicatedStorage").Compartido.Config)
local Obra = require(script.Parent.Obra)
local pieza, adorno, cilindro, bola, barra, cuna = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.bola, Obra.barra, Obra.cuna
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local PROFUNDO, AZUL, CELESTE, HIELO = rgb(22, 40, 138), rgb(28, 88, 232), rgb(116, 202, 255), rgb(162, 224, 255)
local LLAMA, HONDA, ORO, NOCHE = rgb(84, 200, 255), rgb(36, 120, 255), rgb(255, 200, 74), rgb(12, 14, 40)
local BASALTO, RAMA = { rgb(92, 80, 112), rgb(70, 60, 90), rgb(108, 94, 128) }, rgb(54, 42, 54)
local LAVA, BRASA, LISO, NEON = rgb(255, 98, 20), rgb(255, 146, 60), M.SmoothPlastic, M.Neon

local Idea = {}
Idea.jugador = 34
Idea.luz = {
	musica = "exploracion", hora = 20, brillo = 3.6, techado = rgb(104, 92, 150), afuera = rgb(126, 112, 176),
	aire = rgb(150, 78, 190), lejania = rgb(46, 22, 96), densidad = 0.34, bruma = 2.4, tinte = rgb(255, 250, 255),
} :: Config.Clima
Idea.fotos = {
	{ "frente", V(-2, 10, 86), V(0, 16.8, 0), 33.8 },
	{ "arriba", V(0, 190, 1), V(0, 0, 0), 60 },
	{ "cerca", V(-17, 23, 31), V(-1.5, 24.6, 0), 46 },
	{ "duelo", V(38, 7, 46), V(-1, 17, 0), 57 },
} :: { { any } }

local base = CFrame.new()
local azar = Random.new(7)
local function P(x: number, y: number, z: number): Vector3 -- punto y rumbo en las medidas del escenario
	return base * V(x, y, z)
end
local function R(x: number, y: number, z: number): Vector3
	return (base:VectorToWorldSpace(V(x, y, z)))
end

-- ===== Plumas =====
-- Triángulo plano que nace en `p` con `ancho` de base, crece hacia `d` y tiene su orilla recta del lado `s`.
local function filo(nombre: string, p: Vector3, d: Vector3, s: Vector3, ancho: number, grosor: number, color: Color3, material: Enum.Material): Part
	local c = p + d / 2
	return adorno(cuna(nombre, V(grosor, d.Magnitude, ancho), CFrame.lookAt(c, c - s, d), color, material))
end
-- Tabla plana de `a` a `b` con la cara hacia `n`.
local function tabla(nombre: string, a: Vector3, b: Vector3, n: Vector3, ancho: number, grosor: number, color: Color3, material: Enum.Material): Part
	return adorno(pieza(nombre, V(ancho, grosor, (b - a).Magnitude), CFrame.lookAt(a:Lerp(b, 0.5), b, n), color, material))
end
-- Pluma larga: tabla de color y punta encendida que se curva hacia `s`.
local function pluma(nombre: string, a: Vector3, d: Vector3, s: Vector3, ancho: number, grosor: number, color: Color3, material: Enum.Material, punta: Color3)
	local u, largo, g = d.Unit, d.Magnitude, rad(13)
	local corte = a + u * largo * 0.62
	tabla(nombre, a, corte, u:Cross(s), ancho, grosor, color, material)
	local u2, s2 = u * math.cos(g) + s * math.sin(g), s * math.cos(g) - u * math.sin(g)
	filo(nombre, corte - u2 * ancho * 0.24 + s * ancho * 0.045, u2 * largo * 0.45, s2, ancho, grosor - 0.12, punta, NEON)
end

-- ===== Alas =====
local HUESO = { { 2.5, 18.6 }, { 8, 21.6 }, { 14, 27.4 }, { 19.6, 29.9 } } -- hombro, codo, muñeca y mano, vistos de frente
-- De la punta al cuerpo: dónde nace (x, y), hacia dónde apunta en grados y largo.
local LARGAS = {
	{ 25.2, 30, 26, 9.6 }, { 24, 29.9, 12, 12 }, { 22.4, 29.6, -2, 13.4 }, { 20.4, 29, -17, 14.5 }, { 18, 27.9, -31, 15.2 },
	{ 15.6, 26.2, -45, 15.2 }, { 13.2, 24.4, -57, 14.4 }, { 10.8, 22.6, -69, 13.2 }, { 8.4, 20.9, -80, 11.8 },
}
local MEDIAS = { { 17, 29.2, 9, 15 }, { 20.4, 29.4, -14, 10.4 }, { 17, 28, -35, 10.6 }, { 13.6, 25.2, -55, 10 }, { 10.2, 22.4, -71, 9.2 }, { 6.8, 20.2, -86, 8.2 } }
local LLAMAS = { { 6.4, 21.4, 64, 6.4 }, { 11.6, 25.8, 66, 8 }, { 16.6, 29.2, 50, 8.6 }, { 21.6, 30.8, 34, 8.4 } }
local function ala(lado: number, alza: number)
	local c, s = math.cos(rad(alza)), math.sin(rad(alza))
	-- Medida de frente → punto del mundo: el ala se recuesta hacia atrás y la punta viene hacia la gente.
	local function en(x: number, y: number, capa: number): Vector3
		local gx, gy = 3 + (x - 3) * c - (y - 19) * s, 19 + (x - 3) * s + (y - 19) * c
		return P(lado * gx, gy, capa - 1 - (gy - 19) * 0.55 + gx * gx * 0.008)
	end
	local n = R(0, 0.45, 0.9)
	local function hacia(f: { number }, capa: number): (Vector3, Vector3, Vector3) -- nacimiento, rumbo con su largo y orilla de adelante
		local a = en(f[1], f[2], capa)
		local d = en(f[1] + math.cos(rad(f[3])) * f[4], f[2] + math.sin(rad(f[3])) * f[4], capa) - a
		local o = (n:Cross(d) * lado).Unit
		return a, d, (o * 0.97 - d.Unit:Cross(o) * (lado * 0.22)).Unit
	end
	for i, f in LARGAS do
		local a, d, o = hacia(f, 0)
		pluma("Pluma", a, d, o, 4.1, 0.5, CELESTE:Lerp(AZUL, (i - 1) / 24 + i % 2 * 0.09), LISO, HIELO)
	end
	for i, f in MEDIAS do
		local a, d, o = hacia(f, if i == 1 then 2.4 else 1)
		filo("Pluma", a, d, o, if i == 1 then 3.4 else 5.4, 0.5, AZUL:Lerp(PROFUNDO, i % 2 * 0.35), LISO)
	end
	for i = 1, #HUESO - 1 do
		local p, q = HUESO[i], HUESO[i + 1]
		adorno(barra("Ala", en(p[1], p[2], 1), en(q[1], q[2], 1), 4.2 - i * 0.5, PROFUNDO, LISO))
	end
	for _, f in LLAMAS do
		local a, d, o = hacia(f, 0.4)
		filo("Llama", a, d, -o, 3.6, 0.7, LLAMA, NEON)
	end
end

-- ===== Cuerpo =====
-- Plumas del pecho, por parejas y de arriba a abajo: de dónde (x, y, z), a dónde (x, y, z), ancho y cuánto se voltean de lado.
local PECHO: { { number } } = {
	{ 0, 27, 3.9, 0, 17.2, 6.2, 2.5, 14 }, { 0.5, 26.4, 3.4, 3.2, 17.8, 5.3, 2.5, 42 }, { 1.2, 25.6, 2, 5, 18.6, 3.4, 2.6, 70 }, -- bajan del cuello
	{ 0, 19.2, 4.9, 0, 12.4, 6, 2.7, 14 }, { 2.4, 19.2, 4.2, 3, 12.8, 4.7, 2.9, 38 }, -- el fuego que arde debajo
	{ 0, 14, 4.9, 0, 7.8, 3.8, 3, 18 }, { 2.6, 14, 3.9, 2.9, 8.6, 3, 2.9, 40 }, -- y las de la panza
}
local PINTA = { CELESTE, CELESTE:Lerp(AZUL, 0.3), CELESTE:Lerp(AZUL, 0.6), HIELO, LLAMA, AZUL:Lerp(PROFUNDO, 0.3), AZUL:Lerp(PROFUNDO, 0.3) }
-- Cada pata: cadera, pie y hacia dónde van sus tres garras. Una aprieta la percha; la otra protege el huevo.
local PATAS: { [number]: { Vector3 } } = {
	[1] = { V(2, 11.4, 0.4), V(2.2, 5.6, 2), V(-1.7, -1.5, 3.2), V(0, -1.5, 3.4), V(1.7, -1.5, 3.2) },
	[-1] = { V(-2.4, 12, 1.4), V(-7.4, 11.1, 6.8), V(-2.6, -1.3, 1.4), V(-0.8, -1.5, 3), V(1.4, -2, 2.2) },
}
local function cuerpo()
	for i, b in { { 10.6, 0, 17, 0 }, { 8.4, 0.4, 13, -3 }, { 7, 0, 21, 1.1 }, { 5.2, 0, 24.2, 0.9 }, { 4.4, 0, 27, 1.6 } } do -- pecho, rabadilla y cuello
		adorno(bola("Cuerpo", b[1], P(b[2], b[3], b[4]), if i == 2 then PROFUNDO else AZUL, LISO))
	end
	for _, lado in { -1, 1 } do
		for i, e in PECHO do
			local fuera = R(lado * math.cos(rad(e[8])), 0, -math.sin(rad(e[8])))
			local nace: Vector3 = P(lado * e[1], e[2], e[3]) + fuera * (e[7] / 2)
			filo("Pecho", nace, R(lado * (e[4] - e[1]), e[5] - e[2], e[6] - e[3]), -fuera, e[7], 0.6, PINTA[i], if i == 4 or i == 5 then NEON else LISO)
		end
		local pata = PATAS[lado]
		adorno(barra("Pata", base * pata[1], base * pata[2], 1.5, ORO, LISO))
		for i = 3, 5 do
			local d = pata[i]
			filo("Garra", base * (pata[2] + V(d.X * 0.1, 0.3, 0)), R(d.X, d.Y, d.Z), R(0, 0.9, 0.42), 1.5, 0.9, ORO, LISO)
		end
	end
end
-- Cresta y melena de llamas: dónde nacen (arriba y atrás de la cabeza), cuánto se echan hacia atrás (grados), largo y ancho.
local CRESTA: { { number } } = {
	{ 2.3, -0.6, 36, 5.8, 2.4 }, { 2.1, 0.6, 56, 8.6, 2.7 }, { 1.6, 1.4, 68, 10.4, 2.9 }, { 0.6, 2, 82, 9.4, 2.8 },
	{ -1, 2.6, 88, 8, 2.6 }, { -3.2, 3.8, 82, 7, 2.6 }, { -5.8, 4.6, 74, 6.2, 2.6 },
}
local function cabeza()
	local h = base * CFrame.lookAt(V(0, 29.4, 2.8), V(-9, 27.4, 7)) -- -Z es hacia donde mira
	local function rumbo(x: number, y: number, z: number): Vector3
		return (h:VectorToWorldSpace(V(x, y, z)))
	end
	adorno(bola("Cabeza", 5.8, h.Position, AZUL, LISO))
	adorno(bola("Cara", 4.9, h * V(0, -0.45, -0.85), CELESTE, LISO))
	local k = h * CFrame.new(0, 0.1, -2.2) * CFrame.Angles(rad(-16), 0, 0) -- el pico cae hacia la punta, como el de un águila
	adorno(cuna("Pico", V(0.9, 2.3, 5.2), k * CFrame.new(0, 0.55, -2.2), ORO, LISO))
	adorno(cuna("Pico", V(1.1, 0.9, 2.8), h * CFrame.new(0, -1.9, -3.2) * CFrame.Angles(rad(-20), 0, 0) * CFrame.Angles(0, 0, math.pi), Obra.oscuro(ORO, 0.2), LISO))
	for _, lado in { -1, 1 } do
		filo("Pico", k * V(lado * 0.55, -0.35, 0.2), k:VectorToWorldSpace(V(0, 0, -4.9)), rumbo(-lado, 0, 0), 1.1, 1.4, ORO, LISO)
		filo("Cara", h * V(lado * 2, 0.36, -2.5), rumbo(lado * 1.76, 1.83, 3.84), rumbo(-lado * 0.43, 0.87, -0.22), 1.5, 0.4, NOCHE, LISO)
		filo("Cresta", h * V(lado * 1.6, 1.9, -1.9), rumbo(lado * 1.4, 2.4, 4.4), rumbo(0, -0.88, 0.48), 1.4, 0.6, LLAMA, NEON)
		adorno(bola("Ojo", 1.4, h * V(lado * 2.25, 0.8, -1.42), rgb(255, 222, 120), NEON))
	end
	for i, c in CRESTA do
		local a = rad(c[3])
		filo("Cresta", h * V(i % 2 * 0.6 - 0.3, c[1], c[2]), rumbo(0, math.cos(a), math.sin(a)) * c[4], rumbo(0, -math.sin(a), math.cos(a)), c[5], 0.8, if i < 4 then HIELO:Lerp(LLAMA, i / 4) else LLAMA:Lerp(HONDA, (i - 3) / 5), NEON)
	end
end
local COLA = { -- tres plumas larguísimas que caen en abanico hacia un lado y levantan la punta, que es la que arde
	{ V(2, 12.6, -4), V(12, 13.8, -8), V(22, 13, -7.5), V(31, 11.4, -4), V(40, 13.4, 1) },
	{ V(2, 11.6, -4), V(11, 11, -7), V(20, 8.8, -3.5), V(28, 6.4, 3), V(37, 7.4, 9.5) },
	{ V(2, 10.6, -4), V(9, 9.2, -5), V(15.5, 6.8, 3), V(20.5, 4.4, 11.5), V(27, 4.4, 20.5) },
}
local function cola()
	local n = R(0, 0.75, 0.66)
	for _, p in COLA do
		for i = 1, 3 do -- cada tramo se mete un poco en el siguiente para que no se vea la junta
			tabla("Cola", base * p[i], base * p[i + 1]:Lerp(p[i], -0.05), n, 1.5 + i * 0.6, 0.5 + i * 0.1, PROFUNDO:Lerp(CELESTE, i / 3.6), LISO)
		end
		local d: Vector3 = base * p[5] - base * p[4]
		filo("Cola", base * p[4] - d * 0.24, d * 1.2, n:Cross(d).Unit, 4.6, 0.6, LLAMA, NEON)
	end
end

-- ===== Nido =====
local function nido()
	adorno(cilindro("Rescoldo", 30, 1, base * CFrame.new(0, 0.4, 0), rgb(24, 92, 255), NEON))
	for i = 0, 27 do
		local a, k = i / 28 * math.pi * 2, i % 2
		local atras = (1 + math.cos(a)) / 2 -- 0 enfrente, 1 al fondo: por enfrente el borde es más bajo
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 1 + k * 1.2 + atras * k * 3, -15.5 - k * 1.4) * CFrame.Angles(0, rad(azar:NextNumber(12, 30) * (k * 2 - 1)), rad(azar:NextNumber(-14, 14)))
		local largo = azar:NextNumber(13, 18)
		barra("Rama", cf * V(-largo / 2, 0, 0), cf * V(largo / 2, 0, 0), azar:NextNumber(1.2, 2.2), RAMA, M.Wood)
	end
	for _, g in { 22, 40, 58, 236, 258, 282, 304, 330 } do -- las que se salen y pinchan la silueta
		local x, z = math.sin(rad(g)), -math.cos(rad(g))
		barra("Rama", P(x * 12, 2, z * 12), P(x * azar:NextNumber(21, 25), azar:NextNumber(6, 11), z * 23 + azar:NextNumber(-5, 5)), 1.1, RAMA, M.Wood)
	end
	barra("Rama", P(-17, 2.8, 3.4), P(17, 3.8, 0.6), 2.8, RAMA, M.Wood) -- la percha
	for i, h in { { 7.2, 4.5 }, { 6.4, 5.9 }, { 5, 7.3 } } do
		local parte = bola("Huevo", h[1], P(-8.4, h[2], 8.4), Obra.claro(ORO, i * 0.1), NEON)
		if i == 2 then
			Obra.luz(parte, ORO, 26, 1.6)
		end
	end
end

-- ===== Cráter =====
-- Las alas del fénix marcadas en el piso con fuego azul (el nido es su cuerpo): dónde nace cada pluma, hacia dónde va y largo.
local PISO = {
	{ 31, -20, 36, 24 }, { 29.5, -17, 19, 27.5 }, { 27.5, -14, 3, 31 }, { 25, -11, -13, 34.5 }, { 22, -8, -28, 35.5 }, { 19, -4, -43, 33.5 }, { 16, 1, -58, 27 },
}
local function suelo()
	cilindro("Lava", 176, 2, base * CFrame.new(0, -3, 0), LAVA, NEON)
	cilindro("Suelo", 128, 4, base * CFrame.new(0, -2, 0), BASALTO[1], M.Basalt)
	pieza("Entrada", V(24, 4, 50), base * CFrame.new(0, -2.05, 85), BASALTO[1], M.Basalt)
	for _, lado in { -1, 1 } do
		tabla("FuegoAzul", P(lado * 11, 0.02, -8), P(lado * 33, 0.02, -22), R(0, 1, 0), 7, 0.4, rgb(13, 48, 190), NEON)
		for i, f in PISO do
			local a = rad(f[3])
			local d, o = R(lado * math.cos(a), 0, -math.sin(a)), R(-lado * math.sin(a), 0, -math.cos(a))
			pluma("FuegoAzul", P(lado * f[1], i % 2 * 0.1, f[2]), d * f[4], o, 7.6, 0.4, if i % 2 == 0 then rgb(13, 48, 190) else rgb(16, 66, 226), NEON, LLAMA)
		end
	end
end
local function crater()
	for i = 0, 37 do
		local g = i * 9 - 166.5 -- 0 = el fondo; en la entrada quedan 24 de paso
		local lejos = math.abs(g)
		local alto = (if lejos < 60 then 24 + lejos * 0.5 else 54 - (lejos - 60) * 0.2) + azar:NextNumber(-6, 6)
		local cf = CFrame.Angles(0, -rad(g), 0) * CFrame.new(0, 0, -azar:NextNumber(89, 94)) * CFrame.Angles(0, rad(45 + azar:NextNumber(-14, 14)), 0)
		if lejos > 160 then -- las dos de la puerta van derechas
			cf = CFrame.new(math.sign(g) * 19.6, 0, 90)
		elseif lejos == 49.5 then -- estas dos son más bajas y por encima se les derrama la lava
			alto, cf = 34, CFrame.Angles(0, -rad(g * 1.05), 0) * CFrame.new(0, 0, -91)
			adorno(pieza("Lava", V(9, 1, 17), base * cf * CFrame.new(0, alto - 0.6, 0), Obra.oscuro(LAVA, 0.2), NEON))
			Obra.luz(adorno(pieza("Lava", V(9, 37, 1), base * cf * CFrame.new(0, 15, 8), Obra.oscuro(LAVA, 0.2), NEON)), LAVA, 60, 7)
			Obra.caida("CaidaLava", base * cf * V(0, 33, 9.2), base * cf * V(0, -2, 9.2), 5, LAVA, 0.3, 0.5)
		end
		pieza("Columna", V(15, alto + 4, 15), base * cf * CFrame.new(0, alto / 2 - 3, 0), BASALTO[i % 3 + 1], M.Basalt)
	end
	for _, g in { 14, 60, 96, 264, 300, 346 } do -- picos de roca que asoman de la lava
		local alto = azar:NextNumber(5, 12)
		adorno(cuna("Roca", V(azar:NextNumber(4, 7), alto, 8), base * CFrame.Angles(0, -rad(g), 0) * CFrame.new(0, alto / 2 - 3, -73) * CFrame.Angles(0, azar:NextNumber(0, 6), 0), BASALTO[2], M.Basalt))
	end
end

local function aire()
	for _, l in { { 0, 19, 13, 38, 1.8 }, { 20, 16, 14, 40, 1.6 }, { -20, 16, 14, 40, 1.6 } } do
		Obra.luz(Obra.vacio("Resplandor", Vector3.one, base * CFrame.new(l[1], l[2], l[3])), LLAMA, l[4], l[5])
	end
	for _, l in { { -76, 0 }, { -34, -66 }, { 0, -74 }, { 34, -66 }, { 76, 0 } } do -- la lava alumbra las columnas desde abajo
		Obra.luz(Obra.vacio("Resplandor", Vector3.one, base * CFrame.new(l[1], 5, l[2])), LAVA, 60, 7)
	end
	for _, lado in { -1, 1 } do -- fuego azul que sube de las alas
		Obra.nube(Obra.vacio("FuegoAlas", V(12, 2, 2), base * CFrame.new(lado * 17, 26, -8)), { color = LLAMA, color2 = HONDA, tamano = 6, tamano2 = 1, vida = 1.2, rapidez = 5, porSegundo = 40, clara = 0.8, brilla = 1, cae = 9, abre = 25 })
	end
	for _, b in { { -66, -20, 16, 100 }, { 66, -20, 16, 100 }, { 0, -58, 110, 8 } } do -- brasas que suben de la lava
		Obra.nube(Obra.vacio("Brasas", V(b[3], 1, b[4]), base * CFrame.new(b[1], 2, b[2])), { color = BRASA, color2 = LAVA, tamano = 1.5, tamano2 = 0.3, vida = 7, rapidez = 8, porSegundo = 7, brilla = 1, abre = 30, textura = "rbxasset://textures/particles/sparkles_main.dds" })
	end
	Obra.nube(Obra.vacio("Chispas", V(60, 1, 40), base * CFrame.new(0, 5, 6)), { color = LLAMA, tamano = 0.8, tamano2 = 0.2, vida = 4, rapidez = 12, porSegundo = 13, brilla = 1, abre = 40, textura = "rbxasset://textures/particles/sparkles_main.dds" })
	Obra.nube(Obra.vacio("Aura", V(40, 10, 1), base * CFrame.new(0, 22, -14)), { color = HONDA, color2 = HONDA, tamano = 20, vida = 3, rapidez = 6, porSegundo = 7, clara = 0.9, brilla = 1, abre = 60 })
end

function Idea.construir(b: CFrame)
	for i, levantar in { suelo, crater, nido, aire, cuerpo, cabeza, cola } do
		base = if i < 5 then b else b * CFrame.new(0, -1, 0) -- el ave va un poco hundida en su nido
		levantar()
	end
	ala(1, -5)
	ala(-1, 1.5)
end
return Idea
