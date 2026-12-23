--!strict
-- Leviatán en la Ciudad Hundida: una serpiente marina colosal sale del agua y se asoma sobre la plaza redonda.
local Config = require(game:GetService("ReplicatedStorage").Compartido.Config)
local Obra = require(script.Parent.Obra)
local pieza, adorno, cilindro, bola, barra, cuna = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.bola, Obra.barra, Obra.cuna
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local AZUL, AZUL2, NOCHE, VIENTRE = rgb(20, 56, 160), rgb(36, 100, 210), rgb(10, 20, 66), rgb(164, 248, 228)
local CORAL, ROSA, NARANJA, LUZ = rgb(255, 92, 70), rgb(255, 84, 150), rgb(255, 146, 44), rgb(50, 244, 226)
local MARMOL, PIEDRA, TURQUESA, ARENA = rgb(214, 226, 218), rgb(126, 190, 192), rgb(24, 168, 176), rgb(30, 128, 140)
local AGUA, ROCA, ALGA, MARFIL, OJO = rgb(16, 170, 190), rgb(26, 74, 112), rgb(40, 150, 96), rgb(240, 232, 200), rgb(255, 200, 30)
local LISO, NEON = M.SmoothPlastic, M.Neon

local Idea = {}
Idea.jugador = 20 -- a cuántos studs del centro se para el cazador que sirve de medida
Idea.luz = {
	musica = "exploracion", hora = 14, brillo = 1.5, techado = rgb(110, 136, 154), afuera = rgb(118, 150, 168),
	aire = rgb(0, 122, 146), lejania = rgb(20, 250, 236), densidad = 0.3, bruma = 2.8, tinte = rgb(255, 255, 255),
} :: Config.Clima
Idea.fotos = {
	{ "frente", V(3, 10.5, 92), V(1.5, 19.6, -10), 30 },
	{ "arriba", V(0, 190, 1), V(0, 0, 0), 60 },
	{ "cerca", V(12, 28, 32), V(3, 31.5, -14), 40 },
	{ "duelo", V(62, 26, 12), V(0, 21.5, -6), 56 },
} :: { { any } }

local base = CFrame.new()
local function C(x: number, y: number, z: number, gy: number?, gx: number?, gz: number?): CFrame -- giros en grados: Y, luego X y Z
	return base * CFrame.new(x, y, z) * CFrame.Angles(0, rad(gy or 0), 0) * CFrame.Angles(rad(gx or 0), 0, rad(gz or 0))
end
local function hacia(x: number, y: number, z: number): Vector3
	return (base:VectorToWorldSpace(V(x, y, z)))
end
local function lugares(filas: { { number } }): { Vector3 }
	local lista = {}
	for i, p in filas do
		lista[i] = base * V(p[1], p[2], p[3])
	end
	return lista
end

-- ===== Leviatán =====
-- Sigue los puntos con anillos azules; del lado del vientre lleva placas claras y del otro, cresta. `luces`: cada cuántos anillos brilla uno.
local function cuerpo(p: { Vector3 }, g0: number, g1: number, vientre: Vector3, luces: number, cresta: number, placas: boolean)
	local n = #p - 1
	for i = 1, n do
		local eje, g = (p[i + 1] - p[i]).Unit, g0 + (g1 - g0) * (i - 0.5) / n
		vientre = (vientre - eje * vientre:Dot(eje)).Unit -- acompaña la curva sin torcerse
		local medio, asoma = p[i]:Lerp(p[i + 1], 0.5), p[i + 1].Y > base.Position.Y
		adorno(barra("Cuerpo", p[i], p[i + 1], g, if i % 2 == 0 then AZUL else AZUL2, LISO))
		if i < n then
			adorno(bola("Cuerpo", g * 0.96, p[i + 1], AZUL, LISO))
		end
		if placas and asoma then
			if i > 1 and (eje - (p[i] - p[i - 1]).Unit):Dot(vientre) < -0.3 then -- codo que se abre hacia el vientre
				adorno(bola("Vientre", g * 0.77, p[i] + vientre * g * 0.25, VIENTRE, LISO))
			end
			adorno(barra("Vientre", p[i] + vientre * g * 0.25 - eje * 0.7, p[i + 1] + vientre * g * 0.25 + eje * 0.7, g * 0.72, VIENTRE, LISO))
		end
		if i % luces == 0 then
			adorno(barra("Franja", medio - eje * 0.45, medio + eje * 0.45, g + 0.4, LUZ, NEON))
		end
		if cresta > 0 and asoma then
			local alto = cresta * (0.6 + 0.4 * i / n)
			local lomo = medio - vientre * (g / 2 + alto * 0.36)
			adorno(cuna("Cresta", V(1, alto, g), CFrame.lookAt(lomo, lomo + eje, -vientre), CORAL, LISO))
		end
	end
end

-- Abanico: varillas que salen de un punto y, entre cada dos, una membrana. `varillas`: ángulo desde arriba y largo.
local function abanico(nombre: string, cf: CFrame, varillas: { { number } }, k: number, grueso: number, c1: Color3, c2: Color3)
	for i, e in varillas do
		local a, sig = rad(e[1]), varillas[i + 1]
		local u = cf:VectorToWorldSpace(V(math.sin(a), math.cos(a), 0))
		if grueso > 0 then
			adorno(barra(nombre, cf.Position, cf.Position + u * (e[2] + 1) * k, grueso * k, MARFIL, LISO))
		end
		if sig then
			local v = cf:VectorToWorldSpace(V(math.cos(a), -math.sin(a), 0)) -- hacia la varilla que sigue
			local largo = math.min(e[2], sig[2] * 1.1) * k * 0.96
			local alto = largo * math.tan(rad(sig[1] - e[1]))
			local centro = cf.Position + u * largo / 2 + v * alto / 2
			adorno(cuna(nombre, V(0.5 * k, alto, largo), CFrame.lookAt(centro, centro - u, v), if i % 2 == 0 then c1 else c2, LISO))
		end
	end
end

local function cabeza(cf: CFrame, k: number)
	local function pon(que: (string, Vector3, CFrame, Color3, Enum.Material) -> Part, c: CFrame, tam: Vector3, x: number, y: number, z: number, color: Color3, giro: CFrame?)
		adorno(que("Cabeza", tam * k, c * CFrame.new(x * k, y * k, z * k) * (giro or CFrame.new()), color, LISO))
	end
	pon(pieza, cf, V(9.6, 7, 9.4), 0, 1.2, -3.4, AZUL) -- cráneo, hocico, labio, fondo de la boca y vela
	pon(pieza, cf, V(7.4, 3, 10.6), 0, 0, -12.6, AZUL)
	pon(cuna, cf, V(7.4, 3.3, 10.6), 0, 3.15, -12.6, AZUL2)
	pon(pieza, cf, V(8.2, 1, 11.4), 0, -1.7, -12.5, VIENTRE)
	pon(pieza, cf, V(7, 5.4, 6), 0, -3.4, -3.6, NOCHE)
	pon(cuna, cf, V(1.2, 7, 10), 0, 7.6, -2.4, CORAL)
	local garganta = adorno(bola("Garganta", 5.8 * k, cf * (V(0, -3.4, -6.6) * k), LUZ, NEON))
	Obra.luz(garganta, LUZ, 34, 2.6)
	Obra.nube(garganta, { color = LUZ, color2 = rgb(200, 255, 250), tamano = 1.2, tamano2 = 0.5, vida = 3, rapidez = 7, porSegundo = 12, clara = 0.2, brilla = 1, cae = 2, abre = 60 })
	local q = cf * CFrame.new(0, -3.4 * k, -1.6 * k) * CFrame.Angles(rad(-34), 0, 0) -- quijada abierta
	pon(pieza, q, V(7, 1.8, 14), 0, -1.6, -7.4, AZUL)
	pon(pieza, q, V(5.8, 1.4, 12.6), 0, -2.8, -6.6, VIENTRE)
	pon(pieza, q, V(3.6, 0.8, 9), 0, -0.4, -7, ROSA)
	for _, s in { -1, 1 } do
		local punta, lado = CFrame.Angles(math.pi, 0, 0), CFrame.Angles(0, rad(s * 90), 0)
		pon(cuna, cf, V(3.4, 3.6, 14), s * 4.2, 5.1, -6, AZUL, CFrame.Angles(rad(-15), rad(s * 5), rad(s * 4))) -- ceja larga, de la nuca al hocico
		adorno(bola("Ojo", 3.1 * k, cf * (V(s * 4, 2.3, -7.6) * k), OJO, NEON))
		pon(pieza, cf, V(0.8, 2.1, 0.8), s * 4.9, 1.85, -8.75, NOCHE, CFrame.Angles(0, rad(s * -35), 0))
		pon(pieza, cf, V(2.2, 5.6, 6.4), s * 4.8, -1.8, -3.4, AZUL2) -- cachete
		pon(pieza, cf, V(1.3, 0.9, 0.4), s * 1.9, 0.5, -17.8, NOCHE) -- nariz
		pon(cuna, cf, V(1.8, 5, 1.6), s * 3, -4.4, -16.8, MARFIL, punta * lado) -- colmillos
		pon(cuna, cf, V(1.2, 2.8, 1.8), s * 3.5, -3.4, -12.6, MARFIL, punta)
		pon(cuna, q, V(1.6, 4, 1.6), s * 2.6, 1.2, -13.4, MARFIL, lado:Inverse())
		pon(cuna, q, V(1.1, 2.4, 1.6), s * 3, 0.5, -9.4, MARFIL)
		local raiz = cf * CFrame.new(s * 4.6 * k, 0.4 * k, -0.6 * k) * CFrame.Angles(0, rad(if s > 0 then -14 else 194), 0)
		abanico("Aleta", raiz, { { 20, 8.5 }, { 54, 11.5 }, { 88, 12 }, { 120, 10 }, { 150, 7 } }, k, 0.7, CORAL, ROSA)
	end
end

local function leviatan()
	-- el cuello en S, del agua a la nuca
	local cuello = lugares({ { 12, -8, -43 }, { 17.5, 0, -42 }, { 17.5, 8, -41 }, { 10.5, 14.5, -39.5 }, { -6, 21.5, -36.5 }, { -12, 28, -33 }, { -11.5, 34.5, -29 }, { -6, 38, -24.5 }, { 2, 37, -19 } })
	cuerpo(cuello, 11.8, 8.8, hacia(1, 0, 0.3), 2, 6, true)
	local nuca = cuello[#cuello]
	cabeza(CFrame.lookAt(nuca, nuca + hacia(0.52, -0.2, 0.83)), 1.08)
	for _, h in { { 36, 10.5 }, { 106, 8 }, { -92, 9 } } do -- jorobas que rodean la plaza: ángulo desde el fondo y alto
		local puntos = {}
		for i = -1, 1, 2 / 3 do
			local a = rad(h[1] + i * 14)
			table.insert(puntos, base * V(math.sin(a) * 58, if math.abs(i) > 0.9 then -7 else h[2] - 5, -math.cos(a) * 58))
		end
		cuerpo(puntos, 10, 10, hacia(0, -1, 0), 2, 5, false)
	end
	cuerpo(lugares({ { -20, -7, -56 }, { -30, 4, -53 }, { -36, 15, -51 }, { -33, 26, -51 } }), 7.4, 3.4, hacia(1, 0, 0), 2, 0, false)
	abanico("Cola", C(-33, 26, -51), { { -64, 10 }, { -30, 14 }, { 4, 12 }, { 38, 14 }, { 70, 10 } }, 1, 0.8, CORAL, ROSA)
end

-- ===== Ciudad Hundida =====
local function plaza()
	cilindro("Fondo", 206, 8, C(0, -9, 0), ROCA, M.Slate)
	cilindro("Arena", 156, 1, C(0, -4.6, 0), ARENA, M.Sand)
	adorno(cilindro("Agua", 154, 3, C(0, -2.7, 0), AGUA, M.Glass)).Transparency = 0.35
	for i, d in { { 68, -0.9, PIEDRA }, { 60, -0.3, MARMOL }, { 51, -0.22, CORAL }, { 46, -0.14, MARMOL } } :: { { any } } do
		cilindro("Plaza", d[1], 4, C(0, d[2] - 2, 0), d[3], if i == 3 then LISO else M.Marble)
	end
	for i = 0, 4 do -- estrella de mar
		local r = hacia(math.sin(i * math.pi * 0.4), 0, -math.cos(i * math.pi * 0.4))
		for _, s in { -1, 1 } do
			local tang = r:Cross(V(0, 1, 0)) * s
			local medio = base * V(0, -0.27, 0) + r * 10.5 + tang * 3
			cuna("Estrella", V(0.4, 6, 21), CFrame.lookAt(medio, medio + r, tang), NARANJA, LISO)
		end
	end
	cilindro("Estrella", 8, 0.4, C(0, -0.18, 0), TURQUESA, NEON)
	for i = 0, 4 do
		pieza("Calzada", V(13 - i % 2, 4, 10.6), C(i % 3 - 1, -2.1 - i % 2 * 0.1, 40 + i * 12, i * 37 % 7 - 3), if i % 2 == 0 then MARMOL else PIEDRA, M.Marble)
	end
	for _, a in { 52, 86, 120, -52, -86, -120 } do -- columnas anchas y bajas para subirse cuando llega la marea
		local x, z = math.sin(rad(a)) * 43, math.cos(rad(a)) * 43
		cilindro("Columna", 11, 9, C(x, -0.5, z), PIEDRA, M.Marble)
		cilindro("Columna", 13.6, 1.8, C(x, 4.9, z), MARMOL, M.Marble)
		adorno(cilindro("Columna", 7, 0.3, C(x, 5.72, z), TURQUESA, NEON))
	end
	for _, e in { { 15, -42, 18 }, { 34, -47, 24 }, { 56, 16, 24 }, { -58, 2, 24 }, { -28, -54, 14 } } do -- espuma donde asoma el cuerpo
		adorno(cilindro("Espuma", e[3], 0.2, C(e[1], -1.05, e[2]), rgb(150, 240, 236), NEON)).Transparency = 0.7
	end
end

local function ciudad()
	local x, z, d, alto = -56, -72, 34, 24 -- cúpula
	cilindro("Cupula", d * 0.82, alto + 3, C(x, alto / 2 - 3, z), PIEDRA, M.Marble)
	cilindro("Cupula", d + 3, 3, C(x, alto - 2, z), MARMOL, M.Marble)
	bola("Cupula", d * 0.94, base * V(x, alto - 2, z), TURQUESA, M.Marble)
	for i = -2, 2 do
		local a = i * 0.62 + math.atan2(-x, 90 - z)
		cilindro("Cupula", 3.4, alto, C(x + math.sin(a) * d * 0.47, alto / 2 - 3, z + math.cos(a) * d * 0.47), MARMOL, M.Marble)
	end
	for i, h in { 32, 32, 22, 12 } do -- lo que queda de un palacio
		cilindro("Ruina", 5, h, C(34 + i * 10, h / 2 - 4, i * 3 - 78), MARMOL, M.Marble)
		pieza("Ruina", V(7, 2, 7), C(34 + i * 10, h - 3.4, i * 3 - 78, 10), PIEDRA, M.Marble)
	end
	pieza("Ruina", V(20, 4, 7), C(49, 31, -73.5, -17), MARMOL, M.Marble)
	adorno(cilindro("Torre", 13, 40, C(38, 14, -99), rgb(70, 150, 164), M.Marble))
	adorno(bola("Torre", 15, base * V(38, 34, -99), rgb(70, 150, 164), M.Marble))
	for i, r in { { 17 }, { 20, ROSA }, { 15, CORAL }, { 19 }, { 8 }, { 13 }, { 12 }, { 6 }, { 17, ROSA }, { 21 }, { 15, NARANJA }, { 18, CORAL } } :: { { any } } do -- arrecife que cierra el lugar y deja libre la entrada
		local cf = C(0, 0, 0, i * 28 - 2) * CFrame.new(0, r[1] - 7, 88)
		cilindro("Arrecife", 42 - i % 3 * 3, r[1], cf * CFrame.new(0, r[1] / -2, 0) * CFrame.Angles(rad(i % 3 * 5 - 5), i, rad(i * 3 % 5 * 3 - 6)), ROCA:Lerp(TURQUESA, i % 3 * 0.14), M.Rock)
		if r[2] then
			bola("Coral", 15 + i % 4 * 2, cf * V(i % 3 * 6 - 6, 0, -7), r[2], M.Pebble)
		end
	end
	for _, s in { -1, 1 } do -- pilares rotos de la entrada
		cilindro("Entrada", 6, 24 - s * 4, C(s * 15.2, 6 - s * 2, 86), MARMOL, M.Marble)
		cilindro("Entrada", 8.4, 3, C(s * 15.2, -1.4, 86), PIEDRA, M.Marble)
	end
end

-- Coral de ramas, todas en un plano: de dónde (x, y), a dónde (x, y) y grosor.
local RAMAS = {
	{ 0, 0, 0, 4.8, 2 }, { 0, 3.4, -3.2, 8, 1.6 }, { 0, 3.8, 2.6, 9, 1.6 }, { 0.2, 1.6, 4.6, 5.2, 1.3 },
	{ -3, 7.4, -6.4, 10.4, 1.2 }, { -3, 7.4, -2.2, 12.6, 1.2 }, { 2.5, 8.2, 1.2, 14, 1.2 }, { 2.5, 8.4, 6, 12, 1.2 },
}
local function coral(cf: CFrame, k: number, color: Color3)
	for i, r in RAMAS do
		adorno(barra("Coral", cf * (V(r[1], r[2], 0) * k), cf * (V(r[3], r[4], i % 3 - 1) * k), r[5] * k, if i > 4 then Obra.claro(color, 0.25) else color, LISO))
	end
end

local function jardin()
	coral(C(22.5, -5, 40, -8), 0.84, NARANJA)
	coral(C(55, -5, -45, -14), 1.8, ROSA)
	coral(C(-68, -5, -14, 60), 1.5, CORAL)
	-- almeja gigante con su perla
	local concha = C(-22.4, -0.6, 25.5, 14)
	adorno(cilindro("Concha", 8, 1.6, concha, PIEDRA, M.Marble))
	abanico("Concha", concha * CFrame.new(0, 0.4, -2.2) * CFrame.Angles(rad(-24), 0, 0), { { -88, 4.6 }, { -54, 5.7 }, { -18, 6.2 }, { 18, 6.2 }, { 54, 5.7 }, { 88, 4.6 } }, 1, 0, ROSA, rgb(255, 170, 190))
	Obra.luz(adorno(bola("Perla", 2.6, concha * V(0, 1.8, 0.4), rgb(130, 226, 220), NEON)), LUZ, 20, 1.2)
	for i, a in { { -49, -36, 26 }, { -53, -40, 34 }, { 58, -36, 32 } } do
		local p = lugares({ { a[1], -5, a[2] }, { a[1] + 2.4, a[3] * 0.3, a[2] }, { a[1] - 2.4, a[3] * 0.65, a[2] + 1 }, { a[1] + 1.8, a[3], a[2] } })
		for j = 1, 3 do
			local medio, eje = p[j]:Lerp(p[j + 1], 0.5), p[j + 1] - p[j]
			adorno(pieza("Alga", V(4.2 - j * 0.8, eje.Magnitude + 0.8, 0.6), CFrame.lookAt(medio, medio + hacia(0.3, 0, 1):Cross(eje):Cross(eje), eje.Unit), ALGA:Lerp(TURQUESA, i % 2 * 0.3), M.Grass))
		end
	end
end

local function aire()
	for _, r in { { -38, -60, 12 }, { -10, -56, 14 }, { 34, -58, 13 } } do -- rayos de sol que bajan de la superficie
		for _, v in Obra.caida("Rayo", base * V(r[1] + 11, 78, r[2]), base * V(r[1], -4, r[2]), r[3], rgb(170, 255, 240), 1, 0.05):GetChildren() do
			if v:IsA("Beam") then
				v.Transparency = NumberSequence.new(0.76, 1)
			end
		end
	end
	for _, b in { { -34, 4, -16 }, { 36, 4, -22 }, { 0, 6, -66 } } do
		Obra.nube(Obra.vacio("Burbujas", V(24, 2, 24), C(b[1], b[2], b[3])), { color = rgb(200, 255, 250), tamano = 1.3, tamano2 = 0.8, vida = 8, rapidez = 4, porSegundo = 5, clara = 0.35, brilla = 0.6, cae = 0.4, abre = 25 })
	end
	for _, l in { { -24, 28, -44, LUZ, 46, 2.6 }, { 28, 14, -54, LUZ, 44, 2.4 }, { -26, 34, -4, rgb(255, 214, 200), 44, 1.6 }, { -56, 8, -48, LUZ, 40, 2 }, { 54, 8, -56, LUZ, 40, 2 } } :: { { any } } do
		Obra.luz(Obra.vacio("Resplandor", Vector3.one, C(l[1], l[2], l[3])), l[4], l[5], l[6])
	end
end

function Idea.construir(donde: CFrame)
	base = donde
	for _, levantar in { leviatan, plaza, ciudad, jardin, aire } do
		levantar()
	end
end
return Idea
