--!strict
-- Boceto de jefe: el Señor de los Vientos, un gigante de mármol y tornado en su isla flotante, a pleno día.
-- El viento corre siempre hacia +X: hacia allá se van la melena, la barba, la corona, las banderas y las cascadas.
local Config = require(game:GetService("ReplicatedStorage").Compartido.Config)
local Obra = require(script.Parent.Obra)
local pieza, adorno, cilindro, bola, barra, cuna = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.bola, Obra.barra, Obra.cuna
local rgb, V, M = Color3.fromRGB, Vector3.new, Enum.Material
local LISO, PIEDRA, LAJA, NEON = M.SmoothPlastic, M.Marble, M.Slate, M.Neon
local MARMOL, SOMBRA, ORO, LUZ, HONDO = rgb(244, 238, 226), rgb(188, 200, 222), rgb(255, 184, 48), rgb(96, 220, 255), rgb(20, 46, 110)
local NUBE, NUBE_AZUL, CELESTE, AZUL, AGUA = rgb(236, 243, 255), rgb(192, 218, 248), rgb(78, 176, 242), rgb(30, 102, 212), rgb(150, 206, 250)
local PISO, PISO_AZUL, PISO_ORO, PASTO, TIERRA = rgb(212, 214, 212), rgb(44, 146, 228), rgb(246, 166, 34), rgb(118, 190, 62), rgb(158, 118, 86)
local ROCA, TELA, SOGA = { rgb(206, 184, 164), rgb(186, 164, 154), rgb(164, 146, 152) }, rgb(255, 104, 66), rgb(150, 104, 66)
type Filas = { { number } }

local Idea = {}
Idea.jugador = 36 -- a cuántos studs del centro se para el cazador que sirve de medida
Idea.luz = {
	musica = "exploracion", hora = 14, brillo = 2, techado = rgb(112, 130, 170), afuera = rgb(136, 156, 202),
	aire = rgb(98, 172, 242), lejania = rgb(14, 76, 204), densidad = 0.16, bruma = 2.2, tinte = rgb(255, 254, 250),
} :: Config.Clima
Idea.fotos = {
	{ "frente", V(16, 20, 130), V(3, 9, 0), 25 },
	{ "arriba", V(0, 190, 1), V(0, 0, 0), 60 },
	{ "cerca", V(9, 21, 41), V(2.4, 22.4, 0), 46 },
	{ "isla", V(62, 20, 116), V(1, -10, 0), 42 },
} :: { { any } }

local base = CFrame.new()
local aire: Part -- la pieza invisible de donde cuelgan los listones de viento
local function G(x: number, y: number, z: number): CFrame -- giro en grados
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local function C(x: number, y: number, z: number, giro: number?): CFrame -- un lugar de la isla
	return base * CFrame.new(x, y, z) * G(0, giro or 0, 0)
end
-- De adorno. Cada fila: ancho, alto, fondo, x, y, z y giros (x, y, z); con `picos` son cuñas.
local function bloques(nombre: string, cf: CFrame, color: Color3, material: Enum.Material, filas: Filas, picos: boolean?)
	for _, f in filas do
		adorno((if picos then cuna else pieza)(nombre, V(f[1], f[2], f[3]), cf * CFrame.new(f[4], f[5], f[6]) * G(f[7] or 0, f[8] or 0, f[9] or 0), color, material))
	end
end
local function bolas(nombre: string, cf: CFrame, color: Color3, filas: Filas) -- cada fila: diámetro, x, y, z
	for _, f in filas do
		adorno(bola(nombre, f[1], cf * V(f[2], f[3], f[4]), color, LISO))
	end
end
-- Remolino tallado de cara a +Z: cada disco sale un poco más y se recarga en la orilla del anterior. `s`: hacia qué lado.
local function voluta(nombre: string, cf: CFrame, d: number, fondo: number, s: number, colores: { Color3 })
	for i, color in colores do
		local q = ({ { 1, 0, 0 }, { 0.76, -0.08, -0.07 }, { 0.53, 0.02, 0.01 }, { 0.28, -0.08, -0.07 } })[i]
		local material = if color == LUZ then NEON elseif color == MARMOL then PIEDRA else LISO
		adorno(cilindro(nombre, d * q[1], fondo + i * 0.4, cf * CFrame.new(d * q[2] * s, d * q[3], 0) * G(90, 0, 0), color, material))
	end
end
-- Listón de viento: sale de `a` con rumbo `ra`, llega a `b` con rumbo `rb` y se va borrando; mientras más largo el rumbo, más se curva.
local function liston(a: Vector3, ra: Vector3, b: Vector3, rb: Vector3, ancho0: number, ancho1: number)
	local v, puntas = Instance.new("Beam"), {}
	for i, q in { { a, ra }, { b, rb } } do
		local p = Instance.new("Attachment")
		p.CFrame = aire.CFrame:ToObjectSpace(CFrame.lookAt(q[1], q[1] + q[2]) * G(0, 90, 0))
		p.Parent, puntas[i] = aire, p
	end
	v.Attachment0, v.Attachment1, v.CurveSize0, v.CurveSize1 = puntas[1], puntas[2], ra.Magnitude, rb.Magnitude
	v.Width0, v.Width1, v.Color, v.Transparency = ancho0, ancho1, ColorSequence.new(NUBE), NumberSequence.new(0, 1)
	v.LightEmission, v.LightInfluence, v.Brightness, v.FaceCamera, v.Segments = 0.4, 0, 2.2, true, 14
	v.Parent = aire
end

-- ===== El jefe =====
local function tornado()
	local eje = Obra.curva({ V(-4, 0, -1), V(2, 4.2, 0.6), V(-1.6, 8.8, 0), V(0, 13.4, 0) }, 5) -- chueco, como si bailara
	for i = 2, #eje do
		local ancho, centro = 2.8 + 14.4 * ((i - 1) / (#eje - 1)) ^ 1.25, base * CFrame.new(eje[i])
		adorno(cilindro("Tornado", ancho, 1.2, centro * G(0, i * 109, 0) * G(8, 0, 0), if i % 4 == 1 then NUBE elseif i % 4 == 2 then CELESTE else AZUL, LISO)).Transparency = 0.1
		if i % 3 == 0 and i > 3 then -- racha que le da la vuelta por delante
			local r = ancho / 2 + 1.6
			liston(centro * V(-r, -0.4, 0), centro.LookVector * -r * 1.33, centro * V(r, 1.6, 0), centro.LookVector * r * 1.33, 0.2, 1.3)
		end
	end
	local pie = Obra.vacio("Polvo", V(8, 1, 8), C(-4, 0.6, -1))
	Obra.luz(pie, CELESTE, 24, 2)
	Obra.nube(pie, { color = NUBE, tamano = 2, tamano2 = 4, vida = 1.4, rapidez = 6, porSegundo = 9, clara = 0.7, abre = 85 })
end
local function brazo(cf: CFrame, s: number, codo: Vector3, muneca: Vector3) -- trozos de mármol que flotan separados
	voluta("Hombrera", cf * CFrame.new(s * 8.2, 8.8, 0) * G(0, 0, s * -12), 6.8, 5.6, s, { ORO, MARMOL, ORO, MARMOL })
	local hombro = cf * V(s * 8.4, 7.8, 0)
	codo, muneca = base * codo, base * muneca
	for _, q in { { hombro, codo, 0.34, 0.86, 3.8 }, { codo, muneca, 0.06, 0.84, 4.2 } } :: { { any } } do
		local a, b = q[1]:Lerp(q[2], q[3]), q[1]:Lerp(q[2], q[4])
		adorno(pieza("Brazo", V(q[5], q[5], (b - a).Magnitude), CFrame.lookAt(a:Lerp(b, 0.5), b), MARMOL, PIEDRA))
	end
	adorno(barra("Brazalete", codo:Lerp(muneca, 0.42), codo:Lerp(muneca, 0.78), 6, ORO, LISO))
	adorno(barra("Brazalete", codo:Lerp(muneca, 0.56), codo:Lerp(muneca, 0.64), 6.2, LUZ, NEON))
end
-- La palma mira a +Z de `cf` y los dedos van hacia +Y. `pulgar`: de qué lado sale; `dobla`: cuánto se cierra cada falange.
local function mano(cf: CFrame, pulgar: number, dobla: number, abre: number)
	bloques("Mano", cf, MARMOL, PIEDRA, { { 5, 4.6, 1.9, 0, 2.3, 0 } })
	for i, largo in { 4.2, 5, 5, 4.2, 3.8 } do -- cuatro dedos y el pulgar; abiertos son de una pieza
		local x, n = i - 2.5, if dobla == 0 then 1 else 2
		local dedo = cf * (if i < 5 then CFrame.new(x * 1.28, 4.5, 0) * G(0, 0, -x * abre) else CFrame.new(pulgar * 2.4, 1.2, 0.3) * G(0, 0, pulgar * -52))
		for _ = 1, n do
			dedo *= G(dobla, 0, 0)
			bloques("Mano", dedo, MARMOL, PIEDRA, { { 1.15, largo / n, 1.3, 0, largo / n / 2, 0 } })
			dedo *= CFrame.new(0, largo / n, 0)
		end
	end
end
local function cuerpo(cf: CFrame)
	bloques("Torso", cf, SOMBRA, PIEDRA, { { 7.4, 4.6, 5, 0, 2.4, 0 }, { 12.8, 6, 6, 0, 7.4, -0.3 } })
	bloques("Torso", cf, SOMBRA, PIEDRA, { { 5, 4, 2.8, 5, 2.6, -0.2, 0, -90, 180 }, { 5, 4, 2.8, -5, 2.6, -0.2, 0, 90, 180 } }, true) -- costados en V
	bloques("Torso", cf, MARMOL, PIEDRA, { { 4.6, 2.2, 4.6, 4.2, 11.4, -0.4, 0, -90 }, { 4.6, 2.2, 4.6, -4.2, 11.4, -0.4, 0, 90 } }, true) -- de los hombros al cuello
	bloques("Torso", cf, MARMOL, PIEDRA, { { 6, 4.3, 1.6, 3.15, 7.6, 2.9, 0, 9, -4 }, { 6, 4.3, 1.6, -3.15, 7.6, 2.9, 0, -9, 4 } })
	bloques("Oro", cf, ORO, LISO, { { 7.6, 1.4, 1.4, 3.2, 9.9, 3, 0, 10, 20 }, { 7.6, 1.4, 1.4, -3.2, 9.9, 3, 0, -10, -20 }, { 5.6, 0.7, 1.3, 2.9, 5.3, 3, 0, 9, 10 }, { 5.6, 0.7, 1.3, -2.9, 5.3, 3, 0, -9, -10 } })
	adorno(cilindro("Cinturon", 10, 1.8, cf * CFrame.new(0, 0.3, 0), ORO, LISO))
	voluta("Corazon", cf * CFrame.new(-0.9, 3.9, 3.4), 5.6, 1.6, 1, { ORO, LUZ, ORO, LUZ })
end
local function cabeza(cf: CFrame)
	bloques("Cabeza", cf, SOMBRA, PIEDRA, { { 6.4, 6.8, 5.2, 0, 0.4, -0.9 } })
	bloques("Mascara", cf, MARMOL, PIEDRA, { -- frente, ceño y pómulos
		{ 7.4, 2.5, 2, 0, 2.6, 2.1 }, { 4, 1.4, 2, 1.95, 1.7, 2.9, 0, 0, 15 }, { 4, 1.4, 2, -1.95, 1.7, 2.9, 0, 0, -15 }, { 2.8, 3.7, 1.8, 2.3, -1.8, 2.1, 0, 10, -8 }, { 2.8, 3.7, 1.8, -2.3, -1.8, 2.1, 0, -10, 8 },
	})
	bloques("Mascara", cf, MARMOL, PIEDRA, { { 1.6, 3.7, 2, 0, -0.5, 3.2, 0, 180 } }, true) -- nariz
	bloques("Cuenca", cf, HONDO, LISO, { { 6.2, 2, 0.7, 0, 0.45, 2.1 } })
	bloques("Ojo", cf, LUZ, NEON, { { 2, 0.9, 0.7, 1.8, 0.4, 2.3, 0, 0, 12 }, { 2, 0.9, 0.7, -1.8, 0.4, 2.3, 0, 0, -12 } })
	bloques("Corona", cf, ORO, LISO, { { 8, 1.4, 6.4, 0, 4, -0.2 } })
	bloques("Corona", cf, ORO, LISO, { { 0.8, 2, 1.8, -3.1, 5.6, 1.4, 0, 66 }, { 0.8, 2.6, 1.8, -1.6, 5.9, 2.4, 0, 78 }, { 0.8, 3.2, 1.8, 0, 6.2, 2.8, 0, 90 }, { 0.8, 2.6, 1.8, 1.6, 5.9, 2.4, 0, 102 }, { 0.8, 2, 1.8, 3.1, 5.6, 1.4, 0, 114 } }, true) -- picos que también se lleva el viento
	voluta("Corona", cf * CFrame.new(0, 4.1, 2.9), 2.6, 0.8, 1, { ORO, LUZ })
	bolas("Melena", cf, NUBE, { { 4.8, -2.6, 4.1, -1.8 }, { 6, 1, 4.9, -2.2 }, { 5.6, 4.8, 5, -2.6 }, { 4.5, 8.1, 4.8, -3 }, { 3.4, 10.8, 5.3, -3.2 }, { 2.2, 13, 6.1, -3.4 }, { 4.6, 4.3, -2.2, -2.4 }, { 3.4, 7.2, -2.5, -2.8 }, { 2.1, 9.4, -1.9, -3 } })
	bolas("Melena", cf, NUBE_AZUL, { { 4.2, -3.9, 0.6, -2.2 }, { 5.8, 5, 1.4, -3 }, { 4.6, 8.5, 1.2, -3.4 }, { 3, 11.3, 1.8, -3.6 } })
	bolas("Barba", cf, NUBE, { { 3.2, -2.7, -3.1, 1.9 }, { 3, -1, -3, 2.9 }, { 3, 1.2, -2.9, 2.9 }, { 3.4, 3.1, -3, 1.9 }, { 5, 0.6, -5, 1.8 }, { 4.2, 3.4, -5.6, 2.1 }, { 3.4, 5.8, -6.8, 2.2 }, { 2.4, 8, -7.4, 2.2 }, { 1.6, 9.7, -7.3, 2.2 } })
	bolas("Barba", cf, NUBE_AZUL, { { 3, -1.6, -5.2, 1.9 }, { 3.2, 2.6, -7.6, 2 }, { 2.2, 4.9, -8.9, 2.2 } })
	for _, q in { { 9.5, 5, 26, 9 }, { 9.5, 1.4, 25, 4.6 }, { 7.5, -2.2, 17, 0.6 }, { 8, -7.4, 16, -6 } } do -- hebras que se estiran con el viento
		liston(cf * V(q[1], q[2], -2), (cf.RightVector - cf.UpVector * 0.15) * 5, cf * V(q[3], q[4], -3), (cf.RightVector + cf.UpVector * 0.5) * 5, 1.6, 0.2)
	end
end
local function esfera(cf: CFrame) -- viento apretado: un núcleo de luz, su cáscara de cristal, dos aros y las rachas que va juntando
	local nucleo = adorno(bola("Esfera", 4.8, cf.Position, LUZ, NEON))
	Obra.luz(nucleo, LUZ, 34, 3)
	Obra.nube(nucleo, { color = NUBE, color2 = LUZ, tamano = 0.9, tamano2 = 0.3, vida = 1.6, rapidez = 5, porSegundo = 16, brilla = 1, abre = 180 })
	adorno(bola("Esfera", 8.4, cf.Position, CELESTE, M.Glass)).Transparency = 0.45
	for i, g in { 24, -30 } do
		adorno(cilindro("Esfera", 11.4 - i, 0.3, cf * G(g, 0, g * 0.8), NUBE, LISO)).Transparency = 0.2
	end
	for k = 1, 5 do
		local function punto(r: number, g: number): Vector3
			return cf * V(math.cos(math.rad(k * 72 + g)) * r, math.sin(math.rad(k * 72 + g)) * r, 1)
		end
		liston(punto(4.4, 0), (punto(4.4, 1) - punto(4.4, 0)) * 50, punto(8.4, 90), (punto(8.4, 91) - punto(8.4, 90)) * 40, 0.9, 0.2)
	end
end
local function rafaga(de: Vector3, hacia: Vector3) -- tornado acostado que sale de la palma y se va abriendo
	local u = hacia:Cross(V(0, 1, 0)).Unit
	local w = u:Cross(hacia).Unit
	for i = 1, 6 do
		local p, chueco = de + hacia * (i * 2.5 - 0.6), (hacia + (u * math.sin(i * 2) + w * math.cos(i * 2)) * 0.14).Unit
		adorno(barra("Rafaga", p, p + chueco * 0.9, 1.6 + i * 1.7, if i % 3 == 0 then NUBE elseif i % 3 == 2 then CELESTE else AZUL, LISO)).Transparency = 0.05 + i * 0.07
	end
	for k = 0, 5 do
		local function punto(s: number): Vector3
			return de + hacia * s + (u * math.cos(k + s * 0.08) + w * math.sin(k + s * 0.08)) * (1 + s * 0.42)
		end
		liston(punto(1), (punto(1.1) - punto(1)) * 50, punto(17), (punto(17) - punto(16.9)) * 50, 0.3, 1.5)
	end
end
local function jefe()
	local torso, tiro = C(0, 13.4, 0) * G(0, -13, 0) * G(6, 0, -2), base:VectorToWorldSpace(V(0.78, 0.15, 0.6).Unit)
	tornado()
	cuerpo(torso)
	cabeza(torso * CFrame.new(0, 12.5, 1.5) * G(3, 12, 2))
	brazo(torso, -1, V(-14.6, 16.6, 1.4), V(-18, 21.2, 5))
	brazo(torso, 1, V(15.2, 19.4, 6), V(19.6, 18.4, 11))
	mano(C(-18.4, 22.4, 3.4, 163) * G(-90, 0, 0), 1, 34, 7) -- palma arriba, dedos hacia el frente
	esfera(C(-18.4, 28, 5))
	local palma = base * V(20.4, 16.8, 12.4)
	mano(CFrame.lookAt(palma, palma - tiro, V(0.1, 1, 0)), -1, 0, 10)
	rafaga(palma + V(0, 3, 0) + tiro * 1.4, tiro)
	Obra.luz(Obra.vacio("Relleno", Vector3.one, C(3, 23, 17)), NUBE, 34, 1.1) -- para que el mármol no se apague del lado de la sombra
end

-- ===== La isla =====
local function mosaico() -- remolino de seis brazos que acaban en punta; cada capa sobresale 0.05 de la anterior
	for i, q in { { 82, -0.2 }, { 78, -0.15 }, { 18, 0 }, { 15, 0.05 } } do
		cilindro("Mosaico", q[1], 0.6, C(0, q[2], 0), if i == 2 then PISO elseif i == 4 then AZUL else PISO_ORO, if i == 2 then PIEDRA else LISO)
	end
	for k = 0, 5 do
		local par = k % 2 == 0
		local ancho, color = if par then 9.4 else 7, if par then PISO_AZUL else PISO_ORO
		local function punto(i: number): Vector3
			local r, a = 6.5 + i * 7.5, math.rad(k * 60 + 34 + 120 * (i / 4) ^ 0.8)
			return base * V(math.cos(a) * r, if par then -0.1 else -0.05, math.sin(a) * r)
		end
		for i = 0, 3 do
			local a, b = punto(i), punto(i + 1)
			local cf, largo = CFrame.lookAt(a:Lerp(b, 0.5), b), (b - a).Magnitude * 1.14
			local _ = if i < 3 then pieza("Mosaico", V(ancho, 0.6, largo), cf, color, LISO) else cuna("Mosaico", V(0.6, ancho, largo), cf * G(0, 0, -90), color, LISO)
		end
	end
end
local function risco(r0: number, y0: number, r1: number, y1: number, cuantos: number, ancho: number, tono: number) -- lajas que se van cerrando hacia la punta
	for i = 1, cuantos do
		local a = i / cuantos * math.pi * 2 + tono
		local fuera = V(math.sin(a), 0, math.cos(a))
		local arriba, abajo = base * (fuera * (r0 + i % 3 * 1.2) + V(0, y0, 0)), base * (fuera * r1 + V(0, y1 - i % 2 * 3, 0))
		adorno(pieza("Roca", V(ancho, 6, (abajo - arriba).Magnitude), CFrame.lookAt(arriba:Lerp(abajo, 0.5), abajo, fuera) * CFrame.new(0, -3, 0) * G(0, i % 3 * 6 - 6, 0), ROCA[(i + tono) % 3 + 1], LAJA))
	end
end
local function isla()
	cilindro("Pasto", 96, 2, C(0, -1, 0), PASTO, M.Grass)
	adorno(cilindro("Borde", 98, 2.2, C(0, -2, 0), PISO, PIEDRA))
	adorno(cilindro("Tierra", 93, 4, C(0, -4.6, 0), TIERRA, LAJA))
	risco(44, -6, 22, -27, 8, 35, 0)
	risco(24, -23, 7, -45, 5, 25, 1)
	bloques("Roca", C(0, -47, 0, 20), ROCA[3], LAJA, { { 13, 13, 13, 0, 0, 0, 45, 0, 35.3 } }) -- la punta: un cubo parado de esquina
end
local function islote(x: number, y: number, z: number, r: number, cae: number) -- `cae`: hacia qué lado sale su cascada, en grados
	cilindro("Pasto", r * 2, 1.8, C(x, y - 0.9, z), PASTO, M.Grass)
	bloques("Roca", C(x, y, z, x), ROCA[1], LAJA, { { r * 1.44, r * 0.7, r * 1.44, 0, r * -0.35 - 1.6, 0 } })
	bloques("Roca", C(x, y, z, x), ROCA[2], LAJA, { { r, r * 0.7, r, 0, -1.4 - r, 0, 5, 40, 4 }, { r * 0.8, r * 0.8, r * 0.8, 0, r * -1.45, 0, 45, 0, 35.3 } })
	local filo = C(x, y - 0.2, z, cae) * V(0, 0, r)
	for _, v in Obra.caida("Cascada", filo, filo + base:VectorToWorldSpace(V(4, -34, 0)), r * 0.55, AGUA, 0.3, 2):GetChildren() do
		if v:IsA("Beam") then
			v.Transparency = NumberSequence.new(0.1, 1) -- el agua se vuelve bruma antes de llegar abajo
		end
	end
end
local function columna(x: number, z: number, alto: number, entera: boolean)
	pieza("Columna", V(6.4, 1.6, 6.4), C(x, 0.8, z, 12), SOMBRA, PIEDRA)
	cilindro("Columna", 4.2, alto, C(x, alto / 2 + 1, z), MARMOL, PIEDRA)
	if entera then
		voluta("Columna", C(x - 2.3, alto + 1.4, z), 3.2, 4.6, 1, { ORO })
		voluta("Columna", C(x + 2.3, alto + 1.4, z), 3.2, 4.6, 1, { ORO })
		pieza("Columna", V(7.4, 1.3, 5.6), C(x, alto + 3.2, z), MARMOL, PIEDRA)
		local cf = C(x + 1.6, alto - 2.2, z + 0.4, -12)
		for i, q in { { 4, 4.2, 24, -6 }, { 4, 3.6, -40, 10 }, { 3.8, 3, 40, -4 }, { 4, 2.4, -36, 8 } } do -- bandera en punta; largo, alto y cómo ondea cada tramo
			cf *= G(0, q[3], q[4])
			bloques("Bandera", cf, if i % 2 == 0 then Obra.oscuro(TELA, 0.1) else TELA, M.Fabric, { { 0.3, q[2], q[1] + 0.2, q[1] / 2, 0, 0, 0, -90 } }, i == 4)
			cf *= CFrame.new(q[1], 0, 0)
		end
	end
end
local function puente(cf: CFrame) -- colgante y roto: quedan los postes, tres tablas y las que cuelgan; sale hacia +Z
	for _, s in { -5.6, 5.6 } do
		for _, q in { { -2, 0, 3.4, 0, 1 }, { 3, 0, -2, 5.6, 0.4 }, { -2, 5.6, -14, 7.8, 0.4 } } do -- poste y sogas: de dónde (y, z), a dónde (y, z) y grosor
			adorno(barra("Puente", cf * V(s, q[1], q[2]), cf * V(s, q[3], q[4]), q[5], SOGA, M.Wood))
		end
	end
	for _, q in { { -0.3, 1.6, 4, 1 }, { -0.8, 3.4, 12, 5 }, { -1.8, 5.1, 26, -4 }, { -5.4, 6.6, 82, 1 }, { -8.6, 7.2, 76, 5 }, { -12.4, 7.8, 88, -4 } } do -- tablas: y, z, caída y ladeo
		bloques("Puente", cf, SOGA, M.WoodPlanks, { { 11.6, 0.5, 1.5, 0, q[1], q[2], q[3], 0, q[4] } })
	end
end
local function lugar()
	for i, c in { { -33, 15, 14 }, { 29, -36, 8 }, { 33, 22, 4.5 }, { -38, -24, 6 }, { -20, -40, 5 } } do -- x, z y alto; sólo dos quedaron enteras
		columna(c[1], c[2], c[3], i < 3)
	end
	for _, q in { { -68, 42, -74, 9, 30 }, { 60, 5, -54, 10, -20 }, { -66, -9, 34, 10, 0 }, { 66, -12, 34, 10, 30 } } do
		islote(q[1], q[2], q[3], q[4], q[5])
	end
	puente(C(0, 0, 47))
	bolas("MarDeNubes", base, Obra.oscuro(NUBE, 0.06), { -- en el horizonte, a los lados de la isla y muy abajo
		{ 34, -62, -8, -92 }, { 24, -84, -12, -88 }, { 22, -42, -12, -98 }, { 32, 38, -9, -93 }, { 22, 20, -12, -92 }, { 30, 92, -7, -88 }, { 20, 74, -12, -94 },
		{ 32, 92, -46, -12 }, { 22, 80, -44, 6 }, { 32, -92, -48, -8 }, { 24, -80, -46, 10 }, { 28, 6, -66, 66 }, { 20, -14, -62, 60 },
		{ 40, -72, -56, -88 }, { 38, -10, -60, -90 }, { 40, 58, -56, -88 },
	})
	bolas("MarDeNubes", base, NUBE_AZUL, {
		{ 18, -28, -13, -90 }, { 26, 56, -13, -96 }, { 20, -100, -13, -80 }, { 20, 95, -48, 14 }, { 20, -96, -48, 14 }, { 20, 26, -64, 58 },
		{ 34, -42, -60, -92 }, { 34, 26, -58, -92 }, { 32, 88, -58, -90 },
	})
end

function Idea.construir(donde: CFrame)
	base = donde
	aire = Obra.vacio("Viento", Vector3.one, base)
	isla()
	mosaico()
	lugar()
	jefe()
end
return Idea
