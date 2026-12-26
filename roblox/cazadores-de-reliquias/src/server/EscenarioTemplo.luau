--!strict
-- Escenario del Guardián de Piedra: un templo hundido que la selva se está tragando, de noche y con luna.
-- Al fondo, un rostro colosal al que le creció un árbol en la cabeza, entre dos cascadas. El piso es la cara del propio Guardián.
-- Cada parte lleva su pieza esculpida del juego «Templo» (modelos/templo_guardian.py): estos bloques son con lo que se choca, y lo que se ve si no llegó.
local Obra = require(script.Parent.Obra)
local pieza, adorno = Obra.pieza, Obra.adorno

local Escenario = {}

local rgb = Color3.fromRGB
-- Piedra dorada y tibia donde se pelea; lo del fondo se va a azul para que el Guardián se recorte.
local PIEDRA, CLARA, MURO, RISCO, HONDA = rgb(140, 142, 146), rgb(206, 184, 138), rgb(214, 192, 146), rgb(74, 92, 116), rgb(38, 46, 62)
local LOSA, AGUA, ESPUMA, CORTEZA = rgb(214, 186, 132), rgb(28, 142, 144), rgb(112, 200, 218), rgb(150, 122, 94)
local MUSGO, HOJA, HOJA_CLARA, LOTO = rgb(104, 160, 66), rgb(48, 96, 58), rgb(92, 146, 74), rgb(255, 170, 210)
local ORO, FUEGO, LUNA, HONDURA = rgb(255, 190, 74), rgb(255, 146, 54), rgb(176, 212, 255), rgb(64, 168, 255)
local ROJO, VINO = rgb(255, 44, 30), rgb(150, 14, 34) -- furia; la del piso es más oscura para no confundirse con los avisos
local PIZARRA, ROCA, MADERA = Enum.Material.Slate, Enum.Material.Rock, Enum.Material.Wood -- lo tallado, lo construido en grande (y los riscos) y las raíces
local PASTO, NEON = Enum.Material.Grass, Enum.Material.Neon -- el pasto sirve de musgo y de hojas, como en los árboles de las ruinas

local base, azar = CFrame.new(), Random.new(77)
type Filas = { { number } }

-- Un poco más clara o más oscura: la misma piedra nunca sale igual dos veces.
local function tono(c: Color3): Color3
	local d = azar:NextNumber(-0.14, 0.1)
	return if d < 0 then Obra.oscuro(c, -d) else Obra.claro(c, d)
end

-- Cada fila: ancho, alto, fondo, x, y, z y giros en grados (x, y, z). Con `lado` = -1 sale en espejo; `escala` agranda todo.
local function bloques(nombre: string, cf: CFrame, lado: number, filas: Filas, color: Color3, material: Enum.Material, escala: number?): { Part }
	local lista, k = {}, escala or 1
	for _, f in filas do
		local giro = CFrame.Angles(math.rad(f[7] or 0), math.rad((f[8] or 0) * lado), math.rad((f[9] or 0) * lado))
		table.insert(lista, pieza(nombre, Vector3.new(f[1], f[2], f[3]) * k, cf * CFrame.new(f[4] * lado * k, f[5] * k, f[6] * k) * giro, tono(color), material))
	end
	return lista
end

-- Risco: igual que `bloques`, pero cada uno lleva su traje de roca tallada, con la cara hacia el patio.
local function riscos(cf: CFrame, lado: number, filas: Filas): { Part }
	local lista = {}
	for _, f in filas do
		local pie = cf * CFrame.new(f[4] * lado, f[5] - f[2] / 2, f[6]) * CFrame.Angles(0, math.rad((f[8] or 0) * lado) + math.pi, 0)
		Obra.traje("Muralla", pie, Vector3.new(f[1], f[2], f[3]), nil, function()
			table.insert(lista, bloques("Risco", cf, lado, { f }, RISCO, ROCA)[1])
		end)
	end
	return lista
end

-- Lo que no se toca y además es plano o lejano va sin sombra: así el celular trabaja menos.
local function ligera(p: Part): Part
	p.CastShadow = false
	return adorno(p)
end
-- Musgo que escurre del filo de adelante de un bloque. Cada fila: dónde (-1 a 1), ancho y largo.
local function cuelga(p: Part, tiras: Filas)
	local frente = p.CFrame.LookVector * Vector3.new(1, 0, 1)
	for _, t in tiras do
		local filo = p.CFrame * Vector3.new(t[1] * p.Size.X / 2, p.Size.Y / 2, p.Size.Z / 2)
		local cf = CFrame.lookAt(filo, filo + frente) * CFrame.new(0, 0.6, 0)
		Obra.traje("Liana", cf * CFrame.new(0, 0, -0.35), Vector3.new(t[3], 1, 0), nil, function()
			ligera(pieza("Musgo", Vector3.new(t[2], t[3], 0.9), cf * CFrame.new(0, -t[3] / 2, 0), tono(MUSGO), PASTO))
		end)
	end
end

-- Trazo de luz dorada que se pone rojo cuando el Guardián se enfurece.
local function runa(tam: Vector3, cf: CFrame, color: Color3?, furia: Color3?): Part
	local p = ligera(pieza("Runa", tam, cf, color or ORO, NEON))
	Obra.furia(p, "JefePiedra", furia or ROJO)
	return p
end

-- Lo que construya `f` se viste con esa pieza. Las piezas miran hacia -Z y aquí todo mira al patio con +Z.
local function vestida(que: string, cf: CFrame, escala: number, f: () -> ())
	Obra.traje(que, cf * CFrame.Angles(0, math.pi, 0), Vector3.one * escala, nil, f)
end

-- Pared que no se ve, de un punto a otro: por aquí no se pasa ni se trepa.
local function limite(x0: number, z0: number, x1: number, z1: number, grueso: number?)
	local a, b = base * Vector3.new(x0, 30, z0), base * Vector3.new(x1, 30, z1)
	local p = Obra.vacio("Limite", Vector3.new(grueso or 3, 60, (b - a).Magnitude), CFrame.lookAt(a:Lerp(b, 0.5), b))
	p.CanCollide, p.CanQuery = true, true
end

-- ===== Selva =====
-- Raíz o tronco que pasa por esos puntos y se va adelgazando. Son los mismos puntos de modelos/templo_guardian.py (RAICES).
local function raiz(grosor: number, fin: number, puntos: Filas)
	local n = #puntos - 1
	for i = 1, n do
		local a, b = puntos[i], puntos[i + 1]
		adorno(Obra.barra("Raiz", base * Vector3.new(a[1], a[2], a[3]), base * Vector3.new(b[1], b[2], b[3]), grosor + (fin - grosor) * (i - 0.5) / n, tono(CORTEZA), MADERA))
	end
end

-- Copa de selva: placas de hojas encimadas que se caen hacia la orilla, como una sombrilla. Abarca una vez y media su radio.
-- `pie`: de dónde sale el tronco del árbol que la viste, adentro de una raíz.
local function copa(x: number, y: number, z: number, radio: number, cuantas: number, pie: Vector3)
	local abajo, arriba = base * pie, base * Vector3.new(x, y + 6, z)
	Obra.traje("Copa", CFrame.lookAt(abajo, arriba) * CFrame.Angles(math.rad(-90), 0, 0), Vector3.new((arriba - abajo).Magnitude, 0, 0), nil, function()
		for i = 0, cuantas - 1 do
			local a, lejos = i * 2.4, 1.1 * math.sqrt(i / cuantas) -- con 2.4 radianes de una a otra quedan repartidas sin formar filas
			local ancho = radio * azar:NextNumber(0.75, 1.05)
			local cf = base * CFrame.new(x + math.cos(a) * lejos * radio, y + radio * (0.35 - 0.5 * lejos * lejos), z + math.sin(a) * lejos * radio)
			local caida = CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-22 * lejos)) * CFrame.Angles(math.rad(azar:NextNumber(-10, 10)), azar:NextNumber(-0.6, 0.6), 0)
			adorno(pieza("Copa", Vector3.new(ancho, radio * azar:NextNumber(0.24, 0.36), ancho * azar:NextNumber(0.8, 1.1)), cf * caida, tono(if i % 3 == 0 then HOJA_CLARA else HOJA), PASTO))
		end
	end)
end

-- Mata de hojas en punta (cuñas delgadas). Chica y rosa es un loto.
local function mata(x: number, y: number, z: number, largo: number, hojas: number, color: Color3?)
	Obra.traje("Mata", base * CFrame.new(x, y, z), Vector3.new(largo, if color then 1 else 0, 0), nil, function()
		for i = 1, hojas do
			local l, giro = largo * azar:NextNumber(0.8, 1.15), i * 6.283 / hojas + azar:NextNumber(-0.3, 0.3)
			local cf = base * CFrame.new(x, y, z) * CFrame.Angles(0, giro, 0) * CFrame.Angles(math.rad(azar:NextNumber(28, 62)), 0, 0)
			ligera(Obra.cuna("Hoja", Vector3.new(l * 0.04, l * 0.34, l), cf * CFrame.new(0, 0, -l / 2) * CFrame.Angles(0, 0, math.rad(90)), tono(color or if i % 2 == 0 then HOJA_CLARA else HOJA), PASTO))
		end
	end)
end

local function lianas(filas: Filas) -- cada fila: x, y, z y largo
	for _, l in filas do
		local arriba = base * Vector3.new(l[1], l[2], l[3])
		Obra.traje("Liana", CFrame.new(arriba), Vector3.new(l[4], 0, 0), nil, function()
			ligera(Obra.barra("Liana", arriba, arriba + Vector3.new(0.6, -l[4], 0.3), 0.9, tono(MUSGO), PASTO))
		end)
	end
end

-- ===== Piso =====
local ALTO = 0.22 -- lo que sobresalen las losas del agua
-- x0, x1, z0 y z1: las mismas de modelos/templo_guardian.py (REGIONES), que las parte en baldosas, las muerde y les pinta el sello.
local PLATAFORMA, AVENIDA: Filas = { -26.5, 26.5, -26.5, 26.5 }, { { -11, 11, 26.5, 92 }, { -11, 11, -78, -26.5 } } -- de la puerta a la plataforma y de ahí al rostro
local COSTADO: Filas = { { 11, 28, -56, -32 }, { 11, 28, 32, 80 }, { 33, 80, -56, 46 }, { 33, 56, 46, 80 }, { 26.5, 33, -7, 7 } } -- el derecho; el otro es su espejo

local function losa(q: { number }, s: number, color: Color3)
	pieza("Losa", Vector3.new(q[2] - q[1], 1, q[4] - q[3]), base * CFrame.new((q[1] + q[2]) / 2 * s, ALTO - 0.5, (q[3] + q[4]) / 2), tono(color), PIZARRA).CastShadow = false
end

local function piso()
	local agua = pieza("Agua", Vector3.new(184, 3, 180), base * CFrame.new(0, -1.5, -10), AGUA, Enum.Material.SmoothPlastic) -- a media altura entre el pasto y el camino
	Obra.mosaico(agua, "Agua")
	Obra.traje("SueloG", base, Vector3.one, nil, function()
		losa(PLATAFORMA, 1, MURO)
		for _, q in AVENIDA do
			losa(q, 1, LOSA)
		end
		for _, q in COSTADO do
			losa(q, 1, LOSA)
			losa(q, -1, LOSA)
		end
		runa(Vector3.new(11, 0.2, 11), base * CFrame.new(0, ALTO - 0.06, 0), ORO, VINO) -- el núcleo del sello: con él se tiñe toda la cara cuando el Guardián se enfurece
	end)
end

-- ===== Fondo =====
-- La cabeza colosal. La boca es la puerta a lo profundo: unos escalones y, al fondo, una luz azul.
local function rostro()
	local cf = base * CFrame.new(0, 0, -82)
	vestida("RostroG", cf, 1, function()
		bloques("Rostro", cf, 1, {
			{ 61, 40, 16, 0, 46, -14 }, { 70, 13, 21, 0, 66.5, -10.5 }, { 16, 24, 14, 0, 85, -9 }, { 48, 9, 12, 0, 77, -11.5 }, -- cabeza, diadema, pico de en medio y corona
			{ 31, 6, 8, 0, 24, -4 }, { 14, 14, 8, 0, 34, -2 }, { 8, 11, 6, 0, 46.5, -3 }, { 24, 4.4, 12, 0, 2.2, -11 }, -- labio, nariz y escalones
		}, PIEDRA, PIZARRA)
		bloques("Boca", cf, 1, { { 27, 27, 2, 0, 13.5, -19 } }, HONDA, PIZARRA)
		for _, s in { -1, 1 } do
			bloques("Rostro", cf, s, { { 22, 28, 18, 23, 14, -12 }, { 16, 11.5, 5, 23, 33.8, -4 }, { 33, 7, 10, 18.5, 56, -3 }, { 7, 23, 7, 36.5, 38.5, -7.5 }, { 9, 7, 9, 18.5, 3.5, 2.5 } }, PIEDRA, PIZARRA) -- quijada, pómulo, ceja, orejera y basa del brasero
			Obra.luz(runa(Vector3.new(15, 6, 1), cf * CFrame.new(s * 17, 47, -7)), ORO, 26, 2)
		end
		runa(Vector3.new(8, 8, 1), cf * CFrame.new(0, 66.5, 1.6))
		Obra.luz(runa(Vector3.new(13, 13, 0.6), cf * CFrame.new(0, 10.9, -17.7), HONDURA), HONDURA, 46, 3)
	end)
	for _, s in { -1, 1 } do
		Obra.brasero(cf * CFrame.new(s * 18.5, 7, 2.6), FUEGO)
	end
	local halo = Obra.vacio("Halo", Vector3.new(60, 10, 4), cf * CFrame.new(-6, 84, -17)) -- niebla con luna detrás de la corona
	Obra.nube(halo, { color = LUNA, color2 = HONDURA, tamano = 28, tamano2 = 38, vida = 9, rapidez = 1.4, porSegundo = 3, clara = 0.86, brilla = 0.6, abre = 90 })
	Obra.luz(Obra.vacio("Luna", Vector3.one, cf * CFrame.new(0, 48, 30)), LUNA, 60, 2)
end

-- El árbol colosal que le creció en la cabeza: el tronco sale por la corona y las raíces lo abrazan.
local function coloso()
	Obra.traje("RaizColosoG", base, Vector3.one, nil, function()
		raiz(15, 11, { { 24, 62, -94 }, { 31, 78, -93 }, { 42, 90, -88 } })
		raiz(8, 4, { { 30, 78, -92 }, { 20, 92, -86 }, { 16, 100, -78 } })
		raiz(8, 3, { { 24, 70, -90 }, { 27, 63, -79 }, { 32, 50, -78.6 }, { 30, 36, -78 }, { 33, 20, -80 }, { 30, 7, -82 }, { 34, -1, -77 } }) -- por la sien derecha hasta el agua
		raiz(6, 2, { { 20, 72, -90 }, { 8, 71.4, -83 }, { -14, 71.8, -83 }, { -30, 66, -81 }, { -36.6, 48, -83 }, { -35, 28, -83 }, { -39, -1, -78 } }) -- cruza la frente y baja por el otro lado
		raiz(6.4, 2.4, { { 32, 68, -92 }, { 41, 54, -86 }, { 40, 34, -85 }, { 44, 14, -82 }, { 41, -1, -73 } })
		raiz(3.4, 1.6, { { 31.4, 50, -78 }, { 23, 40, -75 }, { 17, 29, -76 }, { 18, 15, -78 } })
	end)
	copa(46, 92, -68, 24, 11, Vector3.new(37, 58, -91))
	lianas({ { 30, 88.4, -62, 20 }, { 52, 95.6, -46, 34 }, { 66, 87.8, -58, 21 }, { 22, 86, -52, 12 } })
end

-- El agua baja en dos saltos: del risco a una repisa y de la repisa al estanque. Los riscos se abren como brazos hacia el patio.
local function cascada(s: number)
	local cf, alto = base * CFrame.new(s * 55, 0, -86) * CFrame.Angles(0, math.rad(s * -16), 0), 58 - s * 6
	riscos(cf, s, { { 30, alto, 11, 0, alto / 2, -5.5 }, { 18, 21, 6, 0.5, 10.5, 2.6 } }) -- risco y repisa
	local esquina = riscos(base, s, { { 22, 40 - s * 5, 14, 74, 20 - s * 2.5, -90, 0, -10, 0 }, { 24, 26, 14, 92, 13, -86, 0, -20, 0 } })
	cuelga(esquina[1], { { s * 0.5, 1.8, 14 }, { s * -0.2, 1.3, 9 } })
	for _, q in { { -2.4, alto + 1, 1, 21, 3.6, 8 }, { 6.6, alto - 1, 0.9, 21, 3.2, 3 }, { -4, 21.5, 6.5, 0, 8, 6.5 }, { 2.4, 21.5, 6.3, 0, 7.8, 5 }, { 7.4, 21.4, 6.2, 0, 7.2, 2.6 } } do
		local a, b = cf * Vector3.new(s * q[1], q[2], q[3]), cf * Vector3.new(s * q[1], q[4], q[5])
		local medio = a:Lerp(b, 0.5)
		local cortina = pieza("Cascada", Vector3.new(q[6], (a - b).Magnitude, 0.5), CFrame.lookAt(medio, medio - cf.LookVector, a - b), ESPUMA, Enum.Material.SmoothPlastic)
		Obra.mosaico(ligera(cortina), "AguaCae")
	end
	mata(s * 78, 39 - s * 5, -84, 15, 5)
	mata(s * 66, 21, -80, 9, 4)
	local pie = Obra.vacio("Bruma", Vector3.new(20, 2, 4), cf * CFrame.new(0, 7, 9.5))
	Obra.luz(pie, rgb(96, 226, 232), 48, 1.8)
	Obra.nube(pie, { color = LUNA, tamano = 10, tamano2 = 18, vida = 5, rapidez = 5, porSegundo = 6, clara = 0.88, brilla = 0.2, cae = -0.4, abre = 70 })
end

-- Mano del coloso: sale del estanque y ofrece un cuenco de fuego.
local function mano(s: number)
	local cf = base * CFrame.new(s * 41, 0, -67) * CFrame.Angles(0, math.rad(s * -16), 0)
	vestida(if s > 0 then "ManoG" else "ManoGB", cf, 1, function()
		bloques("Mano", cf, s, { { 10, 12, 8.5, 0, 6, -0.2 }, { 15, 5, 12, 0, 13.5, 0.2 }, { 14.4, 15, 5, 0, 21.5, -4.5 }, { 4.5, 11, 5.5, 9.8, 18.5, 1.5 }, { 11, 2, 11, 0, 17, 1.5 } }, PIEDRA, PIZARRA) -- antebrazo, palma, dedos, pulgar y cuenco
		local brasas = runa(Vector3.new(6.2, 1.4, 6.2), cf * CFrame.new(0, 17.4, 1.6), FUEGO)
		Obra.luz(brasas, FUEGO, 54, 2.8)
		Obra.fuego(brasas, FUEGO, 15)
	end)
end

-- ===== Lados =====
-- Cabeza de piedra que vigila, con la vista encendida.
local function idolo(cf: CFrame, escala: number)
	vestida("IdoloG", cf, escala, function()
		bloques("Idolo", cf, 1, { { 13, 14, 9, 0, 7, 0 }, { 15, 8, 10, 0, 17.4, 0 } }, CLARA, PIZARRA, escala)
		Obra.luz(runa(Vector3.new(9.6, 1.8, 0.8) * escala, cf * CFrame.new(0, 9.4 * escala, 4.6 * escala)), ORO, 30 + escala * 4, 2)
	end)
end

-- Pilar con los signos del Guardián y su antorcha.
local function pilar(cf: CFrame, roto: boolean)
	local alto = if roto then 34 else 46
	vestida(if roto then "PilarGB" else "PilarG", cf, 1, function()
		pieza("Pilar", Vector3.new(8, alto, 8), cf * CFrame.new(0, alto / 2, 0), tono(CLARA), ROCA)
		runa(Vector3.new(3, 3, 0.4), cf * CFrame.new(0, 21, 4.1))
		Obra.fuego(ligera(pieza("Antorcha", Vector3.new(2.5, 0.8, 2.5), cf * CFrame.new(0, 13.6, 6.2), FUEGO, NEON)), FUEGO, 4.6)
	end)
end
-- Pilares sueltos en las pozas, a donde no se llega: cierran las esquinas del patio.
local function suelto(x: number, z: number, roto: boolean)
	pilar(base * CFrame.lookAt(Vector3.new(x, -0.6, z), Vector3.new(0, -0.6, 0)) * CFrame.Angles(0, math.pi, 0), roto)
end

-- Todo un costado: altar con escalinata y una cabeza que vigila, terrazas que suben hacia el fondo y, hacia la entrada, una pirámide con su
-- templo encendido (izquierda) o unas gradas derrumbadas (derecha). `cf` mira al patio con +Z y su x crece hacia la entrada (en espejo con `s`).
local function costado(cf: CFrame, s: number)
	vestida(if s < 0 then "LadoG" else "LadoGB", cf, 1, function()
		bloques("Escalon", cf, s, { { 29, 6.4, 6, 0, 3.2, -4 }, { 29, 12.8, 6, 0, 6.4, -10 } }, CLARA, PIZARRA)
		bloques("Terraza", cf, s, {
			{ 52, 13.4, 16, 0, 6.7, -19 }, { 53, 35, 6, 0, 17.5, -28.5 }, -- la del altar y su muro
			{ 32, 10.4, 14.5, -42, 5.2, -7.8 }, { 27, 7.4, 15, -70.5, 3.7, -8.7 }, { 34, 21, 12.5, -43, 10.5, -17.7 }, { 26, 17, 13, -73, 8.5, -17.5 }, { 54, 34, 8, -53.4, 17, -27 }, -- las del fondo
		}, MURO, ROCA)
		if s < 0 then
			bloques("Dintel", cf, s, { { 58, 5.6, 10, 0, 48.7, -4 }, { 20, 9, 8, 0, 55.6, -4 } }, CLARA, ROCA)
			bloques("Piramide", cf, s, { { 54, 12, 30, 53, 6, -16 }, { 43, 10, 25.5, 53, 17, -18.2 }, { 32, 10, 21, 53, 27, -20.5 }, { 22, 9, 17.5, 53, 36.5, -22.2 }, { 14, 19, 8, 53, 50.5, -20.5 } }, MURO, ROCA)
			bloques("Piramide", cf, s, { { 13, 14, 8, 53, 7, 0 }, { 13, 30, 7, 53, 15, -7.5 } }, CLARA, PIZARRA) -- su escalera
			Obra.luz(runa(Vector3.new(4, 6, 0.6), cf * CFrame.new(s * 53, 44.5, -15.8)), ORO, 40, 1.8)
		else
			bloques("Dintel", cf, s, { { 32, 5.6, 10, -14, 48.6, -4 }, { 24, 5.6, 9, 31, 18, -5, 8, 12, 58 } }, CLARA, ROCA) -- se partió: un pedazo sigue arriba y el otro cayó en las gradas
			bloques("Terraza", cf, s, { { 27.5, 9, 14.5, 42, 4.5, -7.8 }, { 57, 15, 14, 53.5, 7.5, -20 }, { 31, 26, 10, 70.5, 13, -26 }, { 24, 20, 9, 38, 10, -26.9 } }, MURO, ROCA)
			runa(Vector3.new(3, 3, 0.4), cf * CFrame.new(-41.5, 5, 0.1))
		end
	end)
	idolo(cf * CFrame.new(0, 13.4, -17), 1.15)
	for _, x in { -20, 20 } do
		pilar(cf * CFrame.new(s * x, 0, -4), s > 0 and x > 0)
	end
end

-- Esquinas de la entrada: una orilla rota cierra el estanque con sus nenúfares. Atrás, otra más corta cierra la poza de la cascada.
local function esquina(s: number)
	for _, o in { { 77.5, 44, 47, 78.6 }, { 77.5, -36, 52, -58 } } do
		local a, b = base * Vector3.new(o[1] * s, 0, o[2]), base * Vector3.new(o[3] * s, 0, o[4])
		limite(o[1] * s, o[2], o[3] * s, o[4])
		local cf = CFrame.lookAt(a:Lerp(b, 0.5), b)
		local adentro = cf.RightVector * s
		Obra.traje("OrillaG", CFrame.lookAt(cf.Position + adentro * 2, cf.Position + adentro * 3), Vector3.one, nil, function()
			bloques("Orilla", cf, s, { { 3.6, 4.3, 15.5, 2, 1.15, -9.75 }, { 3.6, 2.8, 4, 2, 0.4, 0 }, { 3.6, 4.3, 15.5, 2, 1.15, 9.75 } }, MURO, PIZARRA)
		end)
	end
	for i, q in { { 7, 64, 64 }, { 5, 74, 56 }, { 4.4, 59, 74 } } do
		local cf = base * CFrame.new(s * q[2], 0, q[3])
		Obra.traje("NenufarG", cf * CFrame.new(0, -0.08, 0) * CFrame.Angles(0, i * 2.1 + s, 0), Vector3.new(q[1] / 7, 1, q[1] / 7), nil, function()
			ligera(Obra.cilindro("Nenufar", q[1], 0.12, cf * CFrame.new(0, 0.1, 0), tono(MUSGO), PASTO))
		end)
	end
	mata(s * 66, 0.2, 62, 2.6, 6, LOTO)
	mata(s * 75, 0, 49, 10, 6)
	mata(s * 53, 0, 78, 8, 5)
	mata(s * 72, 0, -46, 11, 6)
	local niebla = Obra.vacio("Vapor", Vector3.new(16, 1, 16), base * CFrame.new(s * 68, 1, 66))
	Obra.nube(niebla, { color = rgb(104, 150, 170), tamano = 16, tamano2 = 26, vida = 10, rapidez = 2.4, porSegundo = 2, clara = 0.94, abre = 90 })
end

-- Un tramo tallado de la fachada: mira hacia afuera, hacia la selva. `filas`: los bloques que chocan, vistos desde la pieza.
local function tallada(que: string, x: number, y: number, z: number, giro: number, filas: Filas)
	local cf = base * CFrame.new(x, y, z) * CFrame.Angles(0, math.pi + math.rad(giro), 0)
	Obra.traje(que, cf, Vector3.one, nil, function()
		bloques("Pilon", cf, 1, filas, MURO, ROCA)
	end)
end

-- Derecha: la cabeza de otro ídolo, caída y medio hundida en el estanque.
local function caido()
	idolo(base * CFrame.new(84, 3, 66) * CFrame.Angles(0, math.rad(-128), 0) * CFrame.Angles(math.rad(-24), 0, math.rad(52)), 1.5)
	Obra.traje("RaizCaidoG", base, Vector3.one, nil, function()
		raiz(5, 2, { { 96, 14, 40 }, { 86, 10, 46 }, { 82, 4, 50 }, { 79, -1, 46 } })
	end)
	-- La cara de otra torre, caída entre ésta y las gradas: por ese hueco se llegaba al estanque desde las ruinas.
	-- Los escombros de enfrente son bajos a propósito: más altos servirían de escalón.
	tallada("TemploCaido", 91, -0.1, 83.4, 9, { { 11, 18, 8, 0, 8, 0, 0, 0, 3 } })
	bloques("Pilon", base, 1, { { 6, 3, 5, 95, 1, 89.6, 5, -14, 0 }, { 4, 2.6, 4, 87.6, 0.9, 91.4, 0, 28, 8 } }, MURO, ROCA)
	limite(86, 80, 97, 80)
end

-- Izquierda, al fondo: un árbol enorme mete sus raíces entre los bloques hasta la poza.
local function ceiba()
	Obra.traje("RaizCeibaG", base, Vector3.one, nil, function()
		raiz(12, 8, { { -97, 16, -50 }, { -99, 38, -50 }, { -86, 64, -47 } })
		raiz(7.5, 2.4, { { -97, 26, -48 }, { -84, 11, -42 }, { -78.6, 3, -34 }, { -78.4, -1, -22 } })
		raiz(7, 2.4, { { -96, 26, -53 }, { -83, 13, -60 }, { -72, 4, -58 }, { -58, -1, -64 } })
	end)
	copa(-78, 63, -48, 20, 9, Vector3.new(-97, 26, -50))
	lianas({ { -62, 58.6, -36, 18 }, { -92, 59, -28, 22 }, { -57, 63.6, -58, 20 } })
end

-- ===== Entrada =====
local function muralla(s: number)
	-- Cada tramo queda un poco más adentro o más afuera que el de junto: donde se enciman no parpadean.
	tallada(if s < 0 then "TemploJamba" else "TemploJambaB", s * 20.6, -0.1, 86, 0, { { 16, 14.1, 11, 0, 7.05, 0 }, { 9, 15, 10, s * -3.5, 21.6, 0 } })
	tallada("TemploMuroBajo", s * 38, -0.1, 85.4, 0, { { 25, 15.6, 9.6, 0, 7.8, 0 } })
	tallada("TemploMuro", s * 60, -0.1, 84.7, 0, { { 25, 21.6, 8.6, 0, 10.8, 0 } })
	tallada("TemploTorre", s * 80, if s < 0 then -7.9 else -0.1, 84, 0, { { 18, 8, 12, 0, 4, 0 }, { 17, 34, 11, 0, 25, 0 } }) -- la izquierda se hundió
	Obra.brasero(base * CFrame.new(s * 16, 14, 86), FUEGO)
end

-- Un árbol creció sobre el muro izquierdo; su raíz cruza la puerta y se agarra del otro pilón: ése es el arco.
local function portal()
	Obra.traje("RaizPortalG", base, Vector3.one, nil, function()
		raiz(13, 8, { { -42, 10, 84 }, { -46, 30, 82 }, { -40, 46, 76 }, { -43, 60, 66 } })
		raiz(7, 3, { { -42, 24, 84 }, { -26, 31, 87 }, { -5, 33, 87.4 }, { 14, 30.6, 86 }, { 24, 28.6, 85 }, { 30, 16, 80.4 }, { 28, -1, 79.6 } })
		raiz(4.4, 2, { { -40, 20, 86 }, { -24, 27.6, 84.4 }, { -4, 29.6, 86 }, { 13, 33, 88.6 }, { 26, 22, 91 }, { 30, -1, 91 } })
		raiz(6, 2.4, { { -42, 18, 80 }, { -47, 6, 79.4 }, { -57, 1, 78 }, { -68, -1, 72 } })
		raiz(5, 2, { { -36, 20, 88 }, { -31, 10, 90.6 }, { -28, -1, 90.4 } })
	end)
	copa(-40, 63, 60, 20, 10, Vector3.new(-45, 27, 82))
	lianas({ { -14, 32, 87, 9 }, { -8, 32, 88, 13 }, { 3, 31, 87, 6 }, { 10, 31, 87, 11 }, { -52, 59.6, 50, 21 }, { -28, 65.6, 45, 21 } })
end

-- Rayos de luna, todos con la misma inclinación, y las luciérnagas.
local function aire()
	for _, r in { { -36, -58, 12 }, { -70, -8, 9 }, { 64, 58, 10 } } do
		local abajo = base * Vector3.new(r[1], 0, r[2])
		for _, v in Obra.caida("RayoDeLuna", abajo + base:VectorToWorldSpace(Vector3.new(44, 80, 28)), abajo, r[3], LUNA, 1, 0.05):GetChildren() do
			if v:IsA("Beam") then
				v.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.9), NumberSequenceKeypoint.new(1, 0.98) })
				v.Segments = 10
			end
		end
	end
	for _, s in { -1, 1 } do
		local cerca = Obra.vacio("Luciernagas", Vector3.new(34, 14, 120), base * CFrame.new(s * 58, 9, 0))
		Obra.nube(cerca, { color = rgb(214, 255, 120), tamano = 0.7, tamano2 = 0.4, vida = 7, rapidez = 1.6, porSegundo = 9, brilla = 1, abre = 180 })
	end
end

function Escenario.construir(donde: CFrame)
	base, azar = donde, Random.new(77)
	piso()
	rostro()
	coloso()
	for _, s in { -1, 1 } do
		local cf = base * CFrame.new(s * 80, 0, 0) * CFrame.Angles(0, math.rad(s * -90), 0)
		cascada(s)
		mano(s)
		costado(cf, s)
		esquina(s)
		muralla(s)
		limite(s * 77.5, -36, s * 77.5, 44)
		limite(s * 47, 78.6, s * 13, 78.6)
		limite(s * 42, -58, s * 42, -78, 20) -- alrededor de la mano
		suelto(s * 71, -62, s > 0)
	end
	suelto(-72, 71, true)
	caido()
	ceiba()
	portal()
	aire()
	limite(-34, -78, 34, -78)
	Obra.marca("EntradaTemplo", base * CFrame.new(0, 1, 90))
end

return Escenario
