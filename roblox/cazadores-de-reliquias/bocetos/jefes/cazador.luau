--!strict
-- Boceto del jefe final: El Primer Cazador, el encapuchado de la estatua del refugio, vivo y gigante.
-- Espera en la cripta de abajo, entre ocho portales: uno por cada jefe vencido.
local Config = require(game:GetService("ReplicatedStorage").Compartido.Config)
local Obra = require(script.Parent.Obra)
local rgb, rad, V, M = Color3.fromRGB, math.rad, Vector3.new, Enum.Material
local Idea = {}

Idea.jugador = 28 -- a cuántos studs del centro se para el cazador que sirve de medida
Idea.luz = {
	musica = "exploracion", hora = 23.4, brillo = 5, techado = rgb(78, 72, 106), afuera = rgb(92, 86, 124),
	aire = rgb(70, 60, 120), lejania = rgb(20, 14, 40), densidad = 0.28, bruma = 1.2, tinte = rgb(255, 250, 244),
} :: Config.Clima
Idea.fotos = {
	{ "frente", V(0, 9, 78), V(0, 19.6, 0), 41 },
	{ "arriba", V(0, 190, 1), V(0, 0, 0), 60 },
	{ "cerca", V(7, 24, 37), V(0.6, 28, 0), 51 },
	{ "espectacular", V(-25, 4, 39), V(5, 21.8, -4), 60 },
} :: { { any } }

type Filas = { { any } }
local TINTAS: { [string]: { any } } = {
	marmol = { rgb(34, 32, 44), M.Marble }, muro = { rgb(62, 58, 80), M.Marble }, columna = { rgb(104, 97, 130), M.Marble },
	acero = { rgb(136, 132, 164), M.Metal }, hierro = { rgb(96, 92, 112), M.Metal }, oro = { rgb(255, 196, 92), M.Metal }, viejo = { rgb(150, 140, 160), M.Slate },
	capa = { rgb(36, 28, 56), M.Fabric }, forro = { rgb(66, 48, 98), M.Fabric }, capucha = { rgb(30, 25, 42), M.Fabric }, hueco = { rgb(5, 4, 8), M.Neon },
	filo = { rgb(255, 178, 62), M.Neon }, luz = { rgb(255, 220, 140), M.Neon }, blanca = { rgb(255, 250, 232), M.Neon },
	-- los ocho portales
	rojo = { rgb(200, 22, 30), M.Neon }, naranja = { rgb(226, 88, 10), M.Neon }, dorado = { rgb(224, 160, 26), M.Neon }, verde = { rgb(34, 160, 56), M.Neon },
	turquesa = { rgb(10, 170, 156), M.Neon }, celeste = { rgb(84, 180, 232), M.Neon }, azul = { rgb(26, 66, 214), M.Neon }, morado = { rgb(128, 38, 212), M.Neon },
}
-- en orden, dando la vuelta desde el fondo a la izquierda
local PORTALES = { "morado", "azul", "celeste", "turquesa", "verde", "dorado", "naranja", "rojo" }
local SOLIDAS = { Muro = true, Entrada = true, Portal = true, Vieja = true } -- lo demás sólo se ve
local talla = 1 -- cuánto se agranda lo que se está armando

local function gira(x: number?, y: number?, z: number?): CFrame
	return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0))
end
local function pinta(nombre: string, tam: Vector3, cf: CFrame, tinta: string, oscura: number?): Part
	local p = Obra.pieza(nombre, tam, cf, Obra.oscuro(TINTAS[tinta][1], oscura or 0), TINTAS[tinta][2])
	return if SOLIDAS[nombre] then p else Obra.adorno(p)
end
-- Luz colgada de una pieza, a `donde` studs de su centro.
local function alumbra(p: Part, donde: Vector3, color: Color3, rango: number, brillo: number)
	local a = Instance.new("Attachment")
	a.Position = donde
	a.Parent = p
	Obra.luz(a, color, rango, brillo)
end
-- Cada fila: tinta; ancho, alto y fondo; dónde (x, y, z), giros en grados y cuánto se oscurece. Con `lado` = -1 sale en espejo.
local function bloques(nombre: string, cf: CFrame, filas: Filas, lado: number?)
	local s = lado or 1
	for _, f in filas do
		pinta(nombre, V(f[2], f[3], f[4]) * talla, cf * CFrame.new(V(f[5] * s, f[6], f[7]) * talla) * gira(f[8], (f[9] or 0) * s, (f[10] or 0) * s), f[1], f[11])
	end
end
-- Triángulo delgado de cara a +Z. Cada fila: tinta, su esquina recta, su punta, cuánto se abre hacia un lado (negativo: hacia el otro),
-- grosor y cuánto se oscurece.
local function picos(nombre: string, cf: CFrame, filas: Filas, lado: number?)
	local s = lado or 1
	for _, f in filas do
		local esquina, punta = V(f[2] * s, f[3], f[4]) * talla, V(f[5] * s, f[6], f[7]) * talla
		local largo = punta - esquina
		local abre = V(largo.Y, -largo.X, 0).Unit * f[8] * s * talla
		local medio = esquina + (largo + abre) / 2
		local t = TINTAS[f[1]]
		Obra.adorno(Obra.cuna(nombre, V((f[9] or 0.4) * talla, abre.Magnitude, largo.Magnitude), cf * CFrame.lookAt(medio, medio + largo, abre.Unit), Obra.oscuro(t[1], f[10] or 0), t[2]))
	end
end
-- Bloque de un punto a otro: brazos, piernas, hojas. Cada fila: tinta, desde (x, y, z), hasta (x, y, z), ancho y fondo.
local function tramos(nombre: string, cf: CFrame, filas: Filas, lado: number?)
	local s = lado or 1
	for _, f in filas do
		local a, b = V(f[2] * s, f[3], f[4]) * talla, V(f[5] * s, f[6], f[7]) * talla
		pinta(nombre, V(f[8] * talla, (f[9] or f[8]) * talla, (b - a).Magnitude), cf * CFrame.lookAt(a:Lerp(b, 0.5), b, V(0, 0, 1)), f[1])
	end
end

-- ===== Cripta =====
local function piso(base: CFrame)
	Obra.cilindro("Suelo", 168, 4, base * CFrame.new(0, -2, 0), TINTAS.marmol[1], M.Marble)
	Obra.aroSuelo(base.Position, 150, 3, 0.1, TINTAS.filo[1], TINTAS.marmol[1], M.Marble)
	local plano = base * gira(-90) -- su +Z mira hacia arriba
	for k, color in PORTALES do
		picos("Estrella", plano * gira(0, 0, k * 45 - 22.5), { { "filo", 0, 21, 0, 0, 68, 0, 8.8, 0.4, 0.42 }, { color, 0, 21, 0, 0, 68, 0, -8.8, 0.4, 0.22 } })
	end
	for i, t in { { 48, 1.2, "columna" }, { 42, 2.4, "columna" }, { 40, 2.45, "filo" }, { 38, 2.5, "marmol" } } :: Filas do -- tarima de dos escalones con su aro
		local p = Obra.cilindro("Tarima", t[1], t[2], base * CFrame.new(0, t[2] / 2, 0), TINTAS[t[3]][1], TINTAS[t[3]][2])
		p.CastShadow = i < 3
	end
end

local function portal(cf: CFrame, color: string) -- pórtico de piedra con dos hojas de luz, una dentro de otra
	bloques("Portal", cf, { { color, 17, 40, 1, 0, 20, 6, 0, 0, 0, 0.7 }, { color, 12, 12, 1, 0, 40, 6, 0, 0, 45, 0.7 }, { color, 10, 35, 1, 0, 17.5, 6.3, 0, 0, 0, 0.1 }, { color, 7.07, 7.07, 1, 0, 35, 6.3, 0, 0, 45, 0.1 } })
	for _, s in { -1, 1 } do
		bloques("Portal", cf, { { "columna", 4, 42, 12, 10.4, 21, 5 }, { "columna", 4, 16, 12, 5.6, 46, 5, 0, 0, 45 } }, s)
	end
	alumbra(pinta("Portal", V(22, 1, 5), cf * CFrame.new(0, 0.5, 12), "columna"), V(0, 20, 3), TINTAS[color][1], 50, 5)
end

local VIEJAS: { [string]: Filas } = { -- las que dejaron los cazadores de antes, clavadas donde cayeron
	espada = { { "viejo", 2.2, 9, 0.6, 0, 3.6, 0 }, { "oro", 5, 0.9, 1, 0, 8.4, 0 }, { "hierro", 0.9, 3.4, 0.9, 0, 10.4, 0 } },
	lanza = { { "hierro", 0.8, 13, 0.8, 0, 5.6, 0 }, { "oro", 2.4, 0.7, 1, 0, 11.4, 0 }, { "viejo", 2.3, 2.3, 0.6, 0, 13.2, 0, 0, 0, 45 } },
}
local function sala(base: CFrame)
	for k = 0, 15 do
		local cf = base * gira(0, k * 22.5) * CFrame.new(0, 0, -80) -- su +Z mira al centro
		if k == 8 then
			bloques("Entrada", cf, { { "muro", 4.4, 40, 20, -14.2, 20, -10 }, { "muro", 4.4, 40, 20, 14.2, 20, -10 }, { "muro", 33, 66, 20, 0, 73, -10 } })
		else
			bloques("Muro", cf, { { "muro", 33, 106, 20, 0, 53, -10 } })
			if k % 2 == 1 then
				portal(cf, PORTALES[(k + 1) // 2])
			else
				Obra.cilindro("Columna", 12, 108, cf * CFrame.new(0, 54, 0), TINTAS.columna[1], M.Marble)
			end
		end
	end
	-- cuál, dónde (x, z), giro, cuánto se ladea y tamaño
	for _, a in { { "espada", -38, -12, 20, 14, 1.3 }, { "lanza", -27, -46, -10, -12, 1.3 }, { "lanza", 41, -8, -24, -14, 1.3 }, { "espada", 31, -44, 15, 15, 1.2 }, { "espada", 62, -6, -60, -9, 1.2 } } :: Filas do
		talla = a[6]
		bloques("Vieja", base * CFrame.new(a[2], 0, a[3]) * gira(0, a[4], a[5]), VIEJAS[a[1]])
	end
	talla = 1
end

-- ===== El Primer Cazador =====
-- Las armas del halo: su +Y apunta hacia afuera.
local ARMAS: { { [string]: Filas } } = {
	{ bloques = { { "hierro", 0.8, 2.6, 0.8, 0, 0.4, 0 }, { "oro", 2.2, 0.6, 1.4, 0, 1.8, 0 } }, tramos = { { "filo", 0, 2, 0, 0.3, 6.6, 0, 1.3, 0.5 } }, picos = { { "filo", -0.35, 6.4, 0, 1.4, 11, 0, 1.3 } } }, -- katana
	{ bloques = { { "hierro", 0.7, 8, 0.7, 0, 3, 0 }, { "oro", 3.4, 0.7, 0.8, 0, 6.6, 0 } }, picos = { { "filo", 0, 7, 0, 0, 11.6, 0, 1.4 }, { "filo", 0, 7, 0, 0, 11.6, 0, -1.4 } } }, -- lanza
	{ bloques = { { "luz", 8.8, 0.2, 0.2, 0, 2, 0 } }, tramos = { { "filo", -4.5, 1.7, 0, -2.2, 5.4, 0, 1 }, { "filo", -2.6, 5.2, 0, 2.6, 5.2, 0, 1.1 }, { "filo", 2.2, 5.4, 0, 4.5, 1.7, 0, 1 }, { "luz", 0, 0.4, 0, 0, 9, 0, 0.5 } }, picos = { { "luz", -1, 8.4, 0, 0, 11, 0, 1 } } }, -- arco
	{ bloques = { { "hierro", 0.9, 7, 0.9, 0, 2.8, 0 }, { "oro", 6, 3.6, 2.6, 0, 7.6, 0 }, { "filo", 0.9, 4.2, 3, 2.6, 7.6, 0 }, { "filo", 0.9, 4.2, 3, -2.6, 7.6, 0 } } }, -- martillo
	{ bloques = { { "filo", 1.8, 7, 0.5, 0, 5.6, 0 }, { "filo", 1.27, 1.27, 0.5, 0, 9.1, 0, 0, 0, 45 }, { "oro", 4.6, 0.8, 0.9, 0, 1.9, 0 }, { "hierro", 0.8, 2.4, 0.8, 0, 0.4, 0 } } }, -- espada
	{ bloques = { { "hierro", 0.8, 10.4, 0.8, 0, 4.2, 0 } }, tramos = { { "filo", 0.9, 8.9, 0, -3, 9.6, 0, 2, 0.5 }, { "filo", -2.4, 9.7, 0, -5.6, 7.9, 0, 1.8, 0.5 } }, picos = { { "filo", -5.7, 9, 0, -7.4, 3.4, 0, -1.8 } } }, -- guadaña
}
local function halo(cf: CFrame)
	for i = -3, 3 do
		bloques("Halo", cf * gira(0, 0, i * 25), { { "filo", 5.1, 0.5, 0.5, 0, 11.4, 0 } })
	end
	for i, arma in ARMAS do
		local lugar = cf * gira(0, 0, ({ 79, 48, 17, -14, -45, -79 })[i]) * CFrame.new(0, 12.4 * talla, 0)
		bloques("Reliquia", lugar, arma.bloques)
		tramos("Reliquia", lugar, arma.tramos or {})
		picos("Reliquia", lugar, arma.picos or {})
	end
end

local function cuerpo(yo: CFrame, busto: CFrame)
	bloques("Torso", busto, {
		{ "hierro", 6.6, 5.4, 4.6, 0, 16.4, 0 }, { "oro", 8, 1.5, 5.6, 0, 14.2, 0 }, { "oro", 2.6, 2.6, 6.2, 0, 14.2, 0, 0, 0, 45 },
		{ "filo", 3, 3, 0.6, 0, 19.6, 4.2 }, { "filo", 3, 3, 0.6, 0, 19.6, 4.2, 0, 0, 45 }, { "blanca", 1.4, 1.4, 0.8, 0, 19.6, 4.3, 0, 0, 45 }, -- la misma estrella del piso
		{ "capucha", 13, 3, 5.4, 0, 25.2, -0.1 },
	})
	bloques("Tela", yo, { { "forro", 4.4, 11, 0.5, 0, 8.4, 3.6, -5 }, { "forro", 3.1, 3.1, 0.5, 0, 2.9, 4.1, -5, 0, 45 }, { "capa", 12, 25, 0.6, 0, 12.6, -3.6, 4 } })
	for _, s in { -1, 1 } do
		bloques("Tela", yo, { { "oro", 0.5, 11, 0.6, 2.1, 8.4, 3.7, -5 }, { "capa", 4.4, 12, 5, 4.6, 8.6, 0, 0, 0, 9 } }, s)
		bloques("Torso", busto, {
			{ "acero", 5.6, 5.4, 5.6, 2.8, 20.6, 0, 0, 6, 10 },
			{ "acero", 7, 2.8, 8, 8, 25.8, 0, 0, 0, -12 }, { "acero", 6, 2.4, 7, 9.8, 23.2, 0, 0, 0, -30 }, -- hombreras
			{ "filo", 0.5, 3.4, 8.2, 11.5, 25, 0, 0, 0, -12 }, { "filo", 0.5, 3, 7.2, 12.5, 21.6, 0, 0, 0, -30 },
		}, s)
		tramos("Capa", busto, {
			{ "capa", 5, 25.6, -3, 19, 18.4, -4.4, 6.4, 0.4 }, { "forro", 5, 24.4, -3.5, 16.4, 9.6, -5, 7, 0.4 }, { "capa", 5, 24, -4, 12.4, 5, -5.4, 7, 0.4 },
			{ "filo", 6.4, 28.4, -2.9, 26.3, 17.4, -4.6, 0.4 }, { "filo", 18.7, 11.8, -4.8, 22.2, 4.5, -5, 0.4 },
		}, s)
		picos("Capa", busto, {
			{ "capa", 20.4, 21.3, -4.4, 26.6, 17.4, -4.6, 6.4 }, { "forro", 18.8, 12.2, -5, 22.4, 4.4, -5.2, 7 }, { "capa", 15.7, 6.2, -5.4, 18, -0.8, -5.6, 7 },
		}, s)
	end
	tramos("Pierna", yo, { -- la derecha da el paso; la otra se queda bajo la tela
		{ "acero", -3, 14, 0.6, -4.8, 7.6, 3.4, 3.8 }, { "acero", -4.8, 8, 3, -5.2, 1, 3.6, 3.6 }, { "hierro", -5.2, 0.9, 1.6, -5.7, 0.9, 7.4, 4, 1.8 },
		{ "hierro", 5, 0.9, -2, 6, 0.9, 3.4, 3.8, 1.8 },
	})
	bloques("Pierna", yo, { { "oro", 2.5, 2.5, 1, -4.9, 7.8, 5.2, -8, 0, 45 } })
	local cabeza = busto * CFrame.new(0, 29.4 * talla, 1.4 * talla) * gira(9, 0, -4)
	bloques("Capucha", cabeza, { { "hueco", 6, 10, 1, 0, -2.1, 1.4 }, { "hueco", 4.2, 4.2, 1, 0, 2.9, 1.4, 0, 0, 45 }, { "capucha", 6.8, 8.4, 4, 0, 0, -1.6 } })
	for _, s in { -1, 1 } do
		bloques("Capucha", cabeza, {
			{ "capucha", 1.7, 8.4, 5.8, 3.7, -1, 0.6, 0, 0, 7 }, { "capucha", 1.7, 6.8, 5.8, 1.75, 5, 0.6, 0, 0, 36 }, { "capucha", 7, 2.4, 6.6, 3, -5.6, 0.2, 0, 0, 32 },
			{ "filo", 0.4, 8, 0.4, 2.95, -1, 3.5, 0, 0, 7 }, { "filo", 0.4, 4.6, 0.4, 1.25, 4.7, 3.5, 0, 0, 36 }, { "filo", 7, 0.4, 0.4, 2.8, -7, 3.5, 0, 0, 32 }, { "luz", 2.2, 1, 0.4, 1.4, 0.4, 2, 0, 0, 17 },
		}, s)
	end
end

local function brazos(yo: CFrame)
	tramos("Brazo", yo, {
		{ "hierro", -6.4, 24.6, 0, -10.8, 20, 1.6, 3 }, { "acero", -10.6, 20.6, 1.2, -12.6, 16, 5.2, 3.6 }, { "filo", -10.8, 20, 1.6, -11, 19.4, 2, 4.2 }, { "hierro", -12.4, 16.2, 5, -13.4, 14, 6, 2.6 },
		{ "hierro", 6.4, 24.6, 0, 11, 18.4, 2, 3 }, { "acero", 10.6, 18.2, 1.4, 14, 17, 7, 3.6 }, { "filo", 11, 18.2, 2, 11.3, 18.1, 2.6, 4.2 }, { "hierro", 14, 16.4, 7, 15, 16.2, 9.8, 3.2, 1.2 },
		{ "hierro", 13.8, 16.2, 9, 12, 19, 11, 0.9 }, { "hierro", 15.2, 16, 9.8, 15.4, 18.2, 13, 0.9 }, { "hierro", 16.4, 16.2, 9, 18.8, 19, 11, 0.9 }, -- garra que sostiene el orbe
	})
	-- espada de luz: de la mano al suelo
	local espada = yo * CFrame.lookAt(V(-13, 15, 5.8) * talla, V(-31, -0.8, 11) * talla, V(0, 0, 1)) * gira(-90) -- su +Y va hacia la punta
	bloques("Espada", espada, { { "hierro", 1.1, 5, 1.1, 0, -0.6, 0 }, { "oro", 7.4, 1.2, 1.6, 0, 2.2, 0 }, { "filo", 3, 17.5, 0.7, 0, 11.4, 0 } })
	picos("Espada", espada, { { "filo", 0, 20.1, 0, 0, 24.4, 0, 1.5, 0.7 }, { "filo", 0, 20.1, 0, 0, 24.4, 0, -1.5, 0.7 } })
	alumbra(pinta("Espada", V(1.2, 18, 1) * talla, espada * CFrame.new(0, 11.7 * talla, 0), "blanca"), V(0, 0, 3), TINTAS.luz[1], 40, 5)
	-- orbe en llamas que mezcla dos poderes: uno arde por fuera y el otro por dentro
	local orbe = yo * CFrame.new(V(15.6, 20.4, 10) * talla)
	picos("Orbe", orbe, {
		{ "turquesa", 0.3, 1, 0, 1.2, 7.2, 0, 3.1, 0.6 }, { "turquesa", 0.3, 1, 0, 1.2, 7.2, 0, -3.1, 0.6 },
		{ "turquesa", -2.9, -0.4, -0.7, -3.4, 4.6, -0.7, 2.4, 0.6 }, { "turquesa", 2.9, -0.2, -0.7, 4.3, 3.8, -0.7, -2.4, 0.6 },
		{ "morado", 0.1, 0.4, 3.3, 0.7, 4, 2.4, 1.7, 0.6 }, { "morado", 0.1, 0.4, 3.3, 0.7, 4, 2.4, -1.7, 0.6 },
	})
	for i, tinta in { "turquesa", "morado" } do
		local color = TINTAS[tinta][1]
		local bola = Obra.adorno(Obra.bola("Orbe", (8.6 - i * 2.2) * talla, orbe * (V(0, 0.2 - i * 0.4, i * 1.9 - 1.9) * talla), color, M.Neon))
		alumbra(bola, V(i * 4 - 6, 0, 3), color, 36, 2.4)
		Obra.nube(bola, { color = color, tamano = 1, tamano2 = 0.3, vida = 2, rapidez = 4, porSegundo = 9, brilla = 1, cae = 2, abre = 180 })
	end
end

function Idea.construir(base: CFrame) -- +Z es la entrada
	piso(base)
	sala(base)
	local yo = base * CFrame.new(0, 2.5, -2)
	talla = 0.89 -- así mide 33.7 studs de los pies a la punta de la capucha
	local busto = yo * gira(0, 0, 3) -- se ladea hacia la espada
	halo(busto * CFrame.new(0, 29 * talla, -6.5))
	cuerpo(yo, busto)
	brazos(busto)
	talla = 1
	-- rayo que baja del techo abierto: angosto y claro al centro, ancho y tenue afuera
	for _, r in { { 30, 0.982 }, { 19, 0.97 }, { 8, 0.85 } } do
		for _, v in Obra.caida("RayoDeLuz", base * V(0, 112, -9.6), base * V(0, 0, -9.6), r[1], rgb(255, 188, 86), 1, 0.05):GetChildren() do
			if v:IsA("Beam") then
				v.Width0 *= 0.6
				v.Transparency = NumberSequence.new(r[2])
			end
		end
	end
	local polvo = Obra.vacio("Polvo", V(20, 40, 12), base * CFrame.new(0, 24, 0))
	Obra.nube(polvo, { color = TINTAS.luz[1], color2 = TINTAS.filo[1], tamano = 0.5, tamano2 = 0.2, vida = 7, rapidez = 3.4, porSegundo = 7, brilla = 1, cae = 0.3, abre = 180 })
	alumbra(polvo, V(0, 34, 2), TINTAS.filo[1], 60, 8) -- desde el techo: dora hombros y capucha
	alumbra(polvo, V(0, 4, -12), TINTAS.filo[1], 60, 4) -- contraluz
	alumbra(polvo, V(0, 0, 30), rgb(255, 214, 150), 44, 3) -- relleno de frente
end
return Idea
