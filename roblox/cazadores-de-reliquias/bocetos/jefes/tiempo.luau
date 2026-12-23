--!strict
-- Boceto: el Guardián del Tiempo, un coloso de bronce con un reloj de arena por torso, parado en el eje del Reloj Enterrado.
local Config = require(game:GetService("ReplicatedStorage").Compartido.Config)
local Obra = require(script.Parent.Obra)
local V, rgb, rad, M = Vector3.new, Color3.fromRGB, math.rad, Enum.Material
local Idea = {}
type Pintura = { color: Color3, material: Enum.Material, claro: number? } -- claro: qué tan transparente
local function pinta(r: number, g: number, b: number, material: Enum.Material, claro: number?): Pintura
	return { color = rgb(r, g, b), material = material, claro = claro }
end
local LISO, NEON, BRILLOS = M.SmoothPlastic, M.Neon, "rbxasset://textures/particles/sparkles_main.dds"
local BRONCE, PULIDO, HONDO = pinta(200, 110, 52, LISO), pinta(252, 180, 90, LISO), pinta(88, 50, 44, LISO) -- sólo el Guardián es de bronce nuevo…
local PATINA, PATINA2 = pinta(112, 172, 156, M.CorrodedMetal), pinta(66, 112, 108, M.CorrodedMetal) -- …las máquinas viejas ya están verdes
local CREMA, ESMALTE, MARCA = pinta(222, 198, 154, M.Limestone), pinta(26, 118, 122, LISO), pinta(255, 206, 128, LISO)
local ARENA, DUNA, PIEDRA = pinta(230, 184, 118, M.Sand), pinta(242, 200, 136, M.Sand), pinta(255, 224, 176, M.Limestone)
local LUZ, HECHIZO, CHISPA = pinta(0, 172, 162, NEON), pinta(10, 118, 124, NEON, 0.15), pinta(210, 255, 248, NEON)
local GRANO, VIDRIO = pinta(255, 134, 6, NEON), pinta(120, 214, 210, M.Glass, 0.76)

Idea.jugador = 22
Idea.luz = {
	musica = "exploracion", hora = 16.6, brillo = 2.6, techado = rgb(112, 112, 130), afuera = rgb(128, 132, 152),
	aire = rgb(206, 244, 228), lejania = rgb(30, 146, 170), densidad = 0.28, bruma = 2.7, tinte = rgb(255, 252, 246),
} :: Config.Clima
Idea.fotos = {
	{ "frente", V(0, 13, 66), V(0, 15.8, 0), 39.5 },
	{ "arriba", V(0, 190, 1), V(0, 0, 0), 60 },
	{ "cerca", V(4, 19.4, 35), V(2.4, 24.6, 0), 51 },
	{ "heroe", V(11, 2.4, 31), V(3, 17.4, 0), 66 },
} :: { { any } }

local base, jefe = CFrame.new(), CFrame.new()
local K = 0.675 -- el Guardián se dibuja de 50 de alto y queda de 33.8
local function gira(x: number, y: number, z: number): CFrame -- en grados
	return CFrame.Angles(0, rad(y), 0) * CFrame.Angles(rad(x), 0, rad(z))
end
local function en(x: number, y: number, z: number, gx: number?, gy: number?, gz: number?): CFrame -- lugar en el escenario
	return base * CFrame.new(x, y, z) * gira(gx or 0, gy or 0, gz or 0)
end
local function lugar(x: number, y: number, z: number): CFrame -- lugar en el cuerpo del Guardián
	return jefe * CFrame.new(x * K, y * K, z * K)
end

-- ===== Formas que se repiten (todas miran a +Z de `cf`) =====
local function listo(parte: Part, p: Pintura): Part
	parte.Transparency = p.claro or 0
	return Obra.adorno(parte)
end
local function bloques(nombre: string, cf: CFrame, k: number, p: Pintura, filas: { { number } }) -- ancho, alto, fondo, x, y, z y giros
	for _, f in filas do
		listo(Obra.pieza(nombre, V(f[1], f[2], f[3]) * k, cf * CFrame.new(f[4] * k, f[5] * k, f[6] * k) * gira(f[7] or 0, f[8] or 0, f[9] or 0), p.color, p.material), p)
	end
end
local function palos(nombre: string, p: Pintura, filas: { { number } }) -- del Guardián: de dónde, a dónde y grosor
	for _, f in filas do
		listo(Obra.barra(nombre, lugar(f[1], f[2], f[3]).Position, lugar(f[4], f[5], f[6]).Position, f[7] * K, p.color, p.material), p)
	end
end
local function plato(nombre: string, cf: CFrame, diametro: number, alto: number, p: Pintura): Part -- redondo, acostado
	return listo(Obra.cilindro(nombre, diametro, alto, cf, p.color, p.material), p)
end
local function disco(nombre: string, cf: CFrame, diametro: number, grueso: number, p: Pintura): Part -- redondo, de frente
	return plato(nombre, cf * CFrame.Angles(rad(90), 0, 0), diametro, grueso, p)
end
local function bola(nombre: string, donde: Vector3, diametro: number, p: Pintura): Part
	return listo(Obra.bola(nombre, diametro, donde, p.color, p.material), p)
end
local VUELTA = CFrame.Angles(0, 0, math.pi)
local function punta(nombre: string, cf: CFrame, ancho: number, alto: number, grueso: number, p: Pintura) -- triángulo parado en `cf`: dos cuñas espalda con espalda
	for _, s in { -1, 1 } do
		listo(Obra.cuna(nombre, V(grueso, alto, ancho / 2), cf * CFrame.new(s * ancho / 4, alto / 2, 0) * CFrame.Angles(0, rad(-90 * s), 0), p.color, p.material), p)
	end
end
-- Rueda dentada: cada barra que la cruza da dos dientes y dos rayos.
local function engrane(cf: CFrame, d: number, grueso: number, dientes: number, p: Pintura, fondo: Pintura?)
	disco("Engrane", cf, d, grueso, p)
	for i = 1, dientes / 2 do
		bloques("Engrane", cf * CFrame.Angles(0, 0, i / dientes * math.pi * 2), 1, p, { { d * 0.15, d * 1.2, grueso + 0.4, 0, 0, 0 } })
	end
	if fondo then disco("Engrane", cf, d * 0.74, grueso + 0.2, fondo) end
end
-- Carátula redonda: borde, cara y doce rayas (seis barras tapadas al centro).
local function caratula(cf: CFrame, d: number, borde: Pintura, cara: Pintura, raya: Pintura): Part
	disco("Caratula", cf, d, d * 0.07, borde)
	disco("Caratula", cf, d * 0.87, d * 0.07 + 0.1, cara)
	for i = 0, 5 do
		bloques("Caratula", cf * CFrame.Angles(0, 0, i * math.pi / 6), 1, raya, { { d * (if i % 3 == 0 then 0.09 else 0.05), d * 0.8, d * 0.07 + 0.2, 0, 0, 0 } })
	end
	return disco("Caratula", cf, d * 0.6, d * 0.07 + 0.3, cara)
end
-- Manecilla de reloj antiguo: mide `l` desde `cf` hacia arriba. Sirve de lanza y de cuchilla.
local function manecilla(cf: CFrame, l: number, a: number, grueso: number, filo: Pintura)
	local luna, hoja = cf * CFrame.new(0, l * 0.65, 0), cf * CFrame.new(0, l * 0.76, 0)
	bloques("Manecilla", cf, 1, HONDO, { { a * 0.26, l * 0.74, grueso * 0.8, 0, l * 0.37, 0 } })
	disco("Manecilla", luna, a * 0.9, grueso, filo)
	disco("Manecilla", luna, a * 0.5, grueso + 0.3, LUZ)
	punta("Manecilla", hoja, a, l * 0.24, grueso * 0.9, filo)
	punta("Manecilla", hoja * VUELTA, a, l * 0.07, grueso * 0.9, filo)
	bloques("Manecilla", cf, 1, LUZ, { { a * 0.13, l * 0.17, grueso + 0.2, 0, l * 0.81, 0 } })
end
-- Reloj de arena con la cintura en `cf`; con k = 1 mide 16 de alto.
local function relojDeArena(cf: CFrame, k: number, tapa: Pintura, filo: Pintura, postes: { number })
	bola("Vidrio", cf * V(0, 4 * k, 0), 8.6 * k, VIDRIO)
	bola("Vidrio", cf * V(0, -3.2 * k, 0), 7.2 * k, VIDRIO)
	punta("Arena", cf * CFrame.new(0, 2.9 * k, 0) * VUELTA, 7.2 * k, 3 * k, 3.6 * k, GRANO)
	punta("Arena", cf * CFrame.new(0, -4.95 * k, 0), 4.9 * k, 3.2 * k, 2.6 * k, GRANO)
	for _, p in { { 3.6, 7.6, 1.4, GRANO }, { -1.8, 0.6, 3.6, GRANO }, { -5.3, 4.8, 0.8, GRANO }, { 0, 3.8, 0.9, filo }, { 8, 10.4, 1.4, tapa }, { 8, 11.4, 0.6, filo }, { -6.8, 10.4, 1.4, tapa }, { -6.8, 11.4, 0.6, filo } } :: { { any } } do -- arena, cintura y tapas: altura, ancho, grueso y pintura
		plato("RelojDeArena", cf * CFrame.new(0, p[1] * k, 0), p[2] * k, p[3] * k, p[4])
	end
	for _, a in postes do
		local r = CFrame.Angles(0, rad(a), 0) * V(0, 0, 4.9 * k)
		listo(Obra.barra("Poste", cf * (r + V(0, -6.8 * k, 0)), cf * (r + V(0, 8 * k, 0)), 0.9 * k, tapa.color, tapa.material), tapa)
	end
end
local function punto(p: BasePart, cf: CFrame): Attachment -- pegado a `p`: sostiene luces y aros sin gastar otra pieza
	local a = Instance.new("Attachment")
	a.CFrame = p.CFrame:ToObjectSpace(cf)
	a.Parent = p
	return a
end
-- Aro delgado acostado en `cf`: cuatro tiras curvas de luz.
local function aro(p: BasePart, cf: CFrame, radio: number, grosor: number, color: Color3, claro: number)
	for i = 0, 3 do
		local v = Instance.new("Beam")
		v.Attachment0 = punto(p, cf * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, radio))
		v.Attachment1 = punto(p, cf * CFrame.Angles(0, (i + 1) * math.pi / 2, 0) * CFrame.new(0, 0, radio))
		v.CurveSize0, v.CurveSize1, v.Width0, v.Width1 = radio * 0.5523, radio * 0.5523, grosor, grosor
		v.Color, v.Transparency = ColorSequence.new(color), NumberSequence.new(claro)
		v.LightEmission, v.LightInfluence, v.Segments, v.FaceCamera = 0.1, 0, 16, true
		v.Parent = p
	end
end

-- ===== El Guardián =====
local function piernas()
	palos("Pierna", HONDO, { { -3.6, 12.4, 0, -7, 8, 4, 5 }, { 3.6, 12.4, 0, 7.8, 7.8, 1, 5 } })
	palos("Pierna", BRONCE, { { -7, 9.4, 4.2, -8, 0.4, 3.4, 7 }, { 7.7, 9.2, 1.4, 9.8, 0.4, -2.8, 7 } })
	palos("Pierna", PULIDO, { { -7.8, 3, 3.6, -7.9, 1.6, 3.5, 7.8 }, { 9.2, 3, -1.6, 9.5, 1.6, -2.2, 7.8 } })
	for _, p in { { -7, 8.2, 7.4, -8, -8.4, 6.8, 172 }, { 7.8, 8, 4.8, 14, 10.6, 0.8, 196 } } do -- rodilla: x, y, z y rumbo; pie: x, z y rumbo
		local rodilla = lugar(p[1], p[2], p[3]) * gira(0, p[4], 0)
		disco("Rodilla", rodilla, 6 * K, 1.6 * K, PULIDO)
		disco("Rodilla", rodilla, 2.8 * K, 2 * K, LUZ)
		listo(Obra.cuna("Pie", V(7.6, 3.4, 10.4) * K, lugar(p[5], 1.7, p[6]) * gira(0, p[7], 0), BRONCE.color, BRONCE.material), BRONCE)
	end
	plato("Cadera", lugar(0, 11.6, 0), 10 * K, 2.8 * K, HONDO)
	palos("Pendulo", PULIDO, { { 0, 11.6, 4.8, 1.4, 5.4, 6, 0.8 } })
	disco("Pendulo", lugar(1.5, 4.8, 6.2) * gira(0, 0, 12), 5 * K, K, PULIDO)
	disco("Pendulo", lugar(1.5, 4.8, 6.2) * gira(0, 0, 12), 2.6 * K, 1.4 * K, HONDO)
end
local function brazos(): CFrame -- el derecho empuña la manecilla; el izquierdo detiene el tiempo. Devuelve el centro del hechizo
	palos("Brazo", HONDO, { { -11.8, 25.6, 0, -17.8, 19, 1.2, 4 }, { 11.8, 26.6, 0, 18.4, 22.4, 4.6, 4 } })
	palos("Brazo", BRONCE, { { -17.6, 17.8, 0.4, -21, 25, 6.2, 5.8 }, { 17.8, 21.6, 3.6, 22, 27.6, 11.4, 5.8 } })
	palos("Brazo", PULIDO, { { -17.8, 18.2, 0.7, -18.3, 19.4, 1.7, 6.6 }, { 17.9, 21.8, 3.8, 18.6, 22.8, 5.1, 6.6 }, { -20.6, 24.2, 5.5, -21.2, 25.4, 6.5, 6.4 }, { 21.3, 26.6, 10.1, 22.2, 27.9, 11.8, 6.4 } })
	local puno = lugar(-22.4, 26.8, 7) * gira(0, 0, 13)
	bloques("Mano", puno, K, BRONCE, { { 4.4, 4.6, 4.4, 0, 0, 0 } })
	bloques("Dedo", puno, K, PULIDO, { { 4.8, 0.85, 2.4, 0, 1.65, 1.6 }, { 5, 0.85, 2.6, 0, 0.55, 1.7 }, { 5, 0.85, 2.6, 0, -0.55, 1.7 }, { 4.8, 0.85, 2.4, 0, -1.65, 1.6 } })
	local pie, alto = lugar(-16, -0.4, 10.5).Position, lugar(-27.5, 48, 3.5).Position
	manecilla(CFrame.lookAt(pie, alto, jefe.LookVector) * CFrame.Angles(rad(-90), 0, 0), (alto - pie).Magnitude, 7 * K, 1.5 * K, PULIDO)
	local mano = lugar(22.8, 29, 12.6) * gira(-8, -12, -8)
	bloques("Mano", mano, K, BRONCE, { { 5.8, 5.4, 2.2, 0, 1.6, 0 } })
	disco("Mano", mano * CFrame.new(0, 1.7 * K, K), 3.8 * K, 0.6 * K, HONDO)
	disco("Mano", mano * CFrame.new(0, 1.7 * K, K), 2.6 * K, 0.9 * K, LUZ)
	for _, d in { { -2.3, 4, -17, 1 }, { -0.78, 4.3, -5, 1.14 }, { 0.78, 4.2, 6, 1.08 }, { 2.3, 3.8, 18, 0.92 }, { -2.7, 0.4, -64, 0.92 } } do -- dedos: x, y, cuánto se abren y largo
		local dedo = mano * CFrame.new(d[1] * K, d[2] * K, 0) * gira(0, 0, -d[3])
		bloques("Dedo", dedo, K, BRONCE, { { 1.45, 3 * d[4], 1.6, 0, 1.3, 0.1, 10 } })
		bloques("Dedo", dedo, K, PULIDO, { { 1.3, 2.8 * d[4], 1.4, 0, 3.7 * d[4], 1, 26 } })
	end
	return mano * CFrame.new(0, 3 * K, -3.4 * K)
end
local function cabeza(cara: CFrame, k: number) -- máscara con un solo ojo delante de un reloj de sol
	caratula(cara * CFrame.new(0, 0.4 * k, -2 * k), 13 * k, PULIDO, CREMA, HONDO)
	bloques("Mascara", cara, k, BRONCE, { { 6, 5.4, 4, 0, 0.6, 0.8 } })
	punta("Mascara", cara * CFrame.new(0, -2.1 * k, 0.8 * k) * VUELTA, 6 * k, 3.4 * k, 3.8 * k, BRONCE)
	bloques("Ceja", cara, k, PULIDO, { { 4.4, 1.5, 1.6, -1.8, 2.8, 3.1, 0, 0, -20 }, { 4.4, 1.5, 1.6, 1.8, 2.8, 3.1, 0, 0, 20 }, { 1, 3, 1, 0, -3.4, 2.6 } })
	disco("Ojo", cara * CFrame.new(0, 0.1 * k, 2.7 * k), 4.8 * k, 0.6 * k, HONDO)
	Obra.luz(bola("Ojo", cara * (V(0, 0.1, 2.7) * k), 3.5 * k, LUZ), LUZ.color, 22, 1.4)
	bola("Ojo", cara * (V(0, 0.1, 3.95) * k), 1.7 * k, CHISPA)
	for _, c in { { 0, 5.6 }, { -36, 3.8 }, { 36, 3.8 } } do -- corona de gnomones: rumbo y largo
		punta("Corona", cara * CFrame.new(0, 0.4 * k, -1 * k) * gira(0, 0, c[1]) * CFrame.new(0, 5.8 * k, 0), 2.9 * k, c[2] * k, 1.6 * k, PULIDO)
	end
end
local function guardian()
	local T = lugar(0, 20.6, 0) * gira(4, -6, -3) -- el torso va un poco ladeado y echado hacia adelante
	piernas()
	relojDeArena(T, 1.16 * K, BRONCE, PULIDO, { 90, 270 })
	engrane(T * CFrame.new(0, 4.6 * K, -5.2 * K), 16 * K, 1.6 * K, 8, HONDO)
	engrane(T * CFrame.new(-11.8 * K, 6 * K, 0) * gira(0, -14, 10), 11.6 * K, 3.6 * K, 8, BRONCE, HONDO)
	engrane(T * CFrame.new(11.8 * K, 6 * K, 0) * gira(0, 14, 26), 11.6 * K, 3.6 * K, 8, BRONCE, HONDO)
	plato("Cuello", T * CFrame.new(0, 10.4 * K, 0), 5.4 * K, 3 * K, HONDO)
	cabeza(T * CFrame.new(0, 16 * K, 1.4 * K) * gira(8, 6, 4), K * 1.14)
	local sello, alma = brazos(), Obra.vacio("Alma", Vector3.one, T)
	Obra.nube(caratula(sello, 17 * K, LUZ, HECHIZO, LUZ), { color = CHISPA.color, color2 = LUZ.color, tamano = 0.9, tamano2 = 0.4, vida = 4, rapidez = 3.4, porSegundo = 9, brilla = 1, abre = 180, textura = BRILLOS })
	aro(alma, lugar(0, 18, 0) * gira(38, 0, -16), 24 * K, 0.6, LUZ.color, 0)
	aro(alma, lugar(0, 18, 0) * gira(50, 0, 30), 21 * K, 0.5, LUZ.color, 0)
	aro(alma, lugar(0, 21, -2) * gira(98, 0, 16), 23 * K, 0.6, BRONCE.color, 0)
	aro(alma, sello * gira(90, 0, 0), 11 * K, 0.35, LUZ.color, 0.3)
	Obra.luz(punto(alma, sello * CFrame.new(0, 0, -3)), LUZ.color, 40, 2.2)
	Obra.luz(punto(alma, T * CFrame.new(0, -1, 7)), GRANO.color, 24, 1.1)
	for _, l in { { -20, 42, -22, 238, 206 }, { 24, 38, -22, 214, 150 }, { -9, 40, 24, 230, 190 } } do -- dos por detrás lo separan del cielo; una alumbra la cara
		Obra.luz(punto(alma, lugar(l[1], l[2], l[3])), rgb(255, l[4], l[5]), 54, 2.6)
	end
	for _, c in { { 18.6, 20.4, 4.6 }, { -4.6, 12, 4.4 } } do -- arena que se le escurre: un hilo y sus granos
		local hilo = Obra.caida("Hilo", lugar(c[1], c[2], c[3]).Position, lugar(c[1], -0.4, c[3]).Position, 0.45, rgb(255, 150, 44), 0.3, 1.4)
		Obra.nube(hilo, { color = rgb(255, 196, 96), color2 = rgb(255, 150, 60), tamano = 0.55, vida = 1.5, rapidez = 1.4, porSegundo = 36, brilla = 0.6, cae = -13, abre = 180 })
	end
end

-- ===== El Reloj Enterrado =====
local function suelo()
	Obra.cilindro("Arena", 216, 9, en(0, -4.8, 0), ARENA.color, ARENA.material)
	for _, d in { { 136, 0, BRONCE }, { 130, 0.06, LUZ }, { 121, 0.12, ESMALTE }, { 74, 0.24, BRONCE }, { 70, 0.3, CREMA }, { 35, 0.42, LUZ }, { 33.4, 0.48, CREMA } } :: { { any } } do -- cada disco se asoma sobre el anterior
		Obra.cilindro("Reloj", d[1], 0.6, en(0, d[2] - 0.3, 0), d[3].color, d[3].material)
	end
	for i = 0, 5 do -- barras que cruzan todo el reloj: cada una da dos marcas gruesas y, más adentro, dos rayas
		Obra.pieza("Marca", V(if i % 3 == 0 then 10 else 6, 0.6, 113), en(0, -0.12, 0, 0, i * 30), MARCA.color, MARCA.material)
		Obra.pieza("Raya", V(if i % 3 == 0 then 2.6 else 1.4, 0.6, 66), en(0, 0.06, 0, 0, i * 30), HONDO.color, HONDO.material)
	end
	engrane(en(0, 1.2, 0, -90), 26, 2.4, 12, PATINA2) -- el eje: un engrane acostado
	Obra.cilindro("Eje", 23, 2.6, en(0, 1.4, 0), HONDO.color, HONDO.material)
	manecilla(en(0, 3.8, 0, -90, 78) * gira(0, -50, 0) * CFrame.new(0, 10, 0), 36, 9, 1.6, HONDO) -- la baja se salta…
	manecilla(en(0, 9, 0, -90, -68) * gira(0, 50, 0) * CFrame.new(0, 10, 0), 30, 9, 1.6, HONDO) -- …y la alta pasa sobre la cabeza
	plato("Eje", en(11, 5.6, -4.5), 3.4, 7, PATINA2)
	for i = 1, 17 do -- el bisel del reloj, hundido a tramos en la arena
		bloques("Bisel", en(0, 0, 0, 0, i * 20), 1, if i % 2 == 0 then PATINA else PATINA2, { { 25.4, 9, 6, 0, 3.4 - i * 7 % 5 * 0.5, 71, 0, 0, i * 5 % 7 - 3 } })
	end
end
local CRESTA = { 8, 15, 19, 15, 20, 26, 17, 13, 22, 17, 22, 15, 19, 8 } -- alturas alrededor, desde la entrada: cada duna une dos y baja hacia el reloj
local function dunas()
	for i = 1, #CRESTA - 1 do
		local a, b, p = CRESTA[i], CRESTA[i + 1], if i % 2 == 0 then DUNA else ARENA
		local alto = (a + b) / 2 + 4
		listo(Obra.cuna("Duna", V(49.4, alto, 38), en(0, alto / 2 - 4, 0, 0, i * 360 / #CRESTA) * CFrame.new(0, 0, 89) * CFrame.Angles(0, 0, math.atan((b - a) / 49.4)), p.color, p.material), p)
	end
	bola("Monton", base * V(58, -38.2, -46), 92.5, DUNA) -- dos montones que ya se tragaron parte del bisel
	bola("Monton", base * V(-32, -32, -70), 80, DUNA)
end
local function ruinas()
	relojDeArena(en(-59, 27.5, -62, 0, 20, 4), 2.8, PATINA, PATINA, { 45, 135, 225, 315 })
	engrane(en(58, 8, -76, 0, -22, 8), 42, 5, 12, PATINA, PATINA2)
	engrane(en(-84, 8, 6, 0, 62, 14), 26, 4, 10, PATINA, PATINA2)
	engrane(en(84, 10, 36, 64, 10, 0), 26, 4, 10, PATINA, PATINA2)
	local cf = en(57, 0, -40, 3, 14, -3) -- obelisco: el tiempo se detuvo mientras caía
	bloques("Obelisco", cf, 1, PIEDRA, { { 9, 22, 9, 0, 10, 0 }, { 7.8, 6.4, 7.8, 1.4, 26, 0, 8, 10, -14 }, { 6.6, 5.6, 6.6, -1.4, 34, 1, -14, 30, 16 }, { 5, 4.6, 5, 2.4, 41.4, 0, 20, 50, -28 } })
	bloques("Obelisco", cf, 1, LUZ, { { 9.4, 0.8, 9.4, 0, 15, 0 }, { 7.4, 0.6, 7.4, 0, 21.2, 0 }, { 6.6, 0.6, 6.6, 0.52, 22.78, -0.3, 8, 10, -14 }, { 5.6, 0.6, 5.6, -0.35, 31.25, 1.19, -14, 30, 16 } })
	bloques("Obelisco", base, 1, PIEDRA, { { 6, 14, 6, -17, 6, 76, 0, -10, -4 }, { 6, 14, 6, 17, 6, 76, 0, 10, 4 } }) -- la entrada
	local polvo = Obra.vacio("Polvo", V(90, 4, 10), en(0, 8, -84))
	Obra.nube(polvo, { color = rgb(255, 236, 200), tamano = 20, tamano2 = 30, vida = 9, rapidez = 4, porSegundo = 4, clara = 0.85, abre = 60 })
	Obra.luz(punto(polvo, en(-50, 27, -42)), rgb(255, 190, 110), 50, 1.8)
	Obra.luz(punto(polvo, en(44, 20, -50)), rgb(255, 236, 206), 54, 1.8)
end

function Idea.construir(b: CFrame)
	base, jefe = b, b * CFrame.new(0, 2.7, 0)
	suelo()
	dunas()
	ruinas()
	guardian()
end

return Idea
