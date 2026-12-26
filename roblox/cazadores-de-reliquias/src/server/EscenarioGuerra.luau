--!strict
-- Escenario del Señor de la Guerra: el patio de su fortaleza, inundado de lava, bajo un eclipse.
-- Se pelea sobre una costra de basalto partida; al fondo arde la ciudadela con el casco gigante del jefe.
local Materiales = require(game:GetService("ReplicatedStorage").Compartido.Materiales)
local Obra = require(script.Parent.Obra)
local pieza, adorno, cilindro, bola, barra, cuna = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.bola, Obra.barra, Obra.cuna
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local BASALTO = { rgb(106, 95, 110), rgb(88, 79, 95), rgb(122, 108, 118) } -- tres tonos: las placas no se ven iguales
local MURO, NEGRO, HIERRO, ACERO = rgb(116, 98, 108), rgb(50, 40, 48), rgb(78, 66, 72), rgb(150, 140, 162)
local BRONCE, HUESO, MADERA, CARBON = rgb(182, 130, 76), rgb(208, 190, 160), rgb(128, 90, 62), rgb(62, 48, 46)
local LAVA, CALIENTE, COSTRA, BRASA = rgb(255, 104, 26), rgb(255, 184, 74), rgb(150, 58, 34), rgb(118, 42, 20)
local TELA, HILO, LUZ, FURIA = rgb(100, 48, 170), rgb(226, 166, 80), rgb(255, 138, 66), rgb(255, 238, 170) -- furioso, todo arde al rojo blanco

-- Placas de la plataforma vistas desde arriba: altura, tono y sus esquinas (x, z). También dicen dónde quema la lava.
-- La segunda esquina (y la cuarta, si la hay) es recta: cada mitad se levanta con una sola cuña.
local PLACAS: { { number } } = {
	{ 0.05, 2, -10.7, -31.4, 4.4, -11.4, -29.9, 14.3 }, { 0.05, 1, 25.1, -27.4, 5.1, -12.3, -9.5, -31.8 }, { 0.05, 2, 21.9, 9.7, 6.3, -11, 26.5, -26.2 },
	{ 0.05, 3, 21.6, 11.7, 17.8, 27.5, -30.1, 16, 5, -10.3 }, { 0.14, 2, 31.1, 63.8, 5.6, 44.4, 17.7, 28.5 }, { 0.14, 2, 17.7, 28.5, 5.6, 44.4, -30.6, 16.8 },
	{ 0.14, 2, 31.1, 63.8, -30.5, 63.8, -30.6, 16.8 }, { 0.24, 3, -32, 63.4, -50.5, 53.3, -32.1, 19.7 }, { 0.16, 1, -69.5, -3.7, -32.6, 16.3, -51.8, 51.3 },
	{ 0.22, 3, -47.1, -47.3, -11.7, -32.4, -31.6, 15.2, -69.6, -5.5 }, { 0.14, 2, -46.1, -48, -21.9, -58.2, -11.8, -33.6 }, { 0.24, 1, 31.1, -66.8, 26.2, -28.6, -10.6, -33.3 },
	{ 0.24, 1, 31.1, -66.8, -4.6, -38.1, -20.9, -58.4 }, { 0.24, 1, -20.9, -58.4, -4.6, -38.1, -10.6, -33.3 }, { 0.16, 3, 68.8, -23.5, 28.3, -28.7, 33.1, -65.8 },
	{ 0.12, 1, 22.7, 10.6, 27.4, -26.7, 69.6, -21.3, 60.1, 19.5 }, { 0.26, 2, 18.6, 28, 22.4, 12.1, 59.5, 20.9 }, { 0.26, 2, 59.5, 20.9, 44.1, 44.6, 18.6, 28 },
	{ 0.26, 2, 18.6, 28, 44.1, 44.6, 32, 63.2 },
}

local Escenario = {}
local base, dentro = CFrame.new(), CFrame.new() -- `dentro` pasa un punto del mundo a las medidas del escenario
local azar = Random.new(14)

local function C(x: number, y: number, z: number, gy: number?, gx: number?, gz: number?): CFrame -- giros en grados: primero alrededor de Y, luego X y Z
	return base * CFrame.new(x, y, z) * CFrame.Angles(0, rad(gy or 0), 0) * CFrame.Angles(rad(gx or 0), 0, rad(gz or 0))
end
local function deco(nombre: string, tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	return adorno(pieza(nombre, tam, cf, color, material))
end
local function bloques(nombre: string, cf: CFrame, color: Color3, material: Enum.Material, filas: { { number } }) -- de adorno; cada fila: ancho, alto, fondo, x, y, z y cuánto se ladea
	for _, f in filas do
		deco(nombre, V(f[1], f[2], f[3]), cf * CFrame.new(f[4], f[5], f[6]) * CFrame.Angles(0, 0, rad(f[7] or 0)), color, material)
	end
end
local function palos(nombre: string, cf: CFrame, color: Color3, filas: { { number } }) -- cada fila: de dónde (x, y, z), a dónde (x, y, z) y grosor; una rueda es un palo corto y gordo
	for _, f in filas do
		adorno(barra(nombre, cf * V(f[1], f[2], f[3]), cf * V(f[4], f[5], f[6]), f[7], color, M.Wood))
	end
end
local function tiras(nombre: string, color: Color3, material: Enum.Material, filas: { { number } }) -- acostadas; cada fila: de dónde (x, z), a dónde (x, z), ancho y altura de arriba
	for _, f in filas do
		local a, b = base * V(f[1], f[6] - 0.15, f[2]), base * V(f[3], f[6] - 0.15, f[4])
		deco(nombre, V(f[5], 0.3, (b - a).Magnitude), CFrame.lookAt(a:Lerp(b, 0.5), b), color, material)
	end
end
local function disco(nombre: string, diametro: number, cf: CFrame, color: Color3, material: Enum.Material): Part -- parado, de cara a +Z de `cf`
	return adorno(cilindro(nombre, diametro, 0.3, cf * CFrame.Angles(rad(90), 0, 0), color, material))
end
local function furia(p: Part): Part
	Obra.furia(p, "JefeGuerra", FURIA)
	return p
end
local function incendio(donde: Vector3, tamano: number, rango: number, humo: number) -- luz y humo, sólo si se piden; la pieza va derecha porque las llamas salen por su cara de arriba
	local p = Obra.vacio("Incendio", V(tamano * 0.4, 1, tamano * 0.4), CFrame.new(donde))
	Obra.fuego(p, LAVA, tamano)
	if rango > 0 then
		Obra.luz(furia(p), LUZ, rango, 2.4)
	end
	if humo > 0 then
		Obra.nube(p, { color = rgb(38, 30, 40), color2 = rgb(84, 66, 92), tamano = tamano * 0.5, tamano2 = tamano * 1.6, vida = 7, rapidez = 9, porSegundo = humo, clara = 0.35, abre = 10 })
	end
end

-- ===== Suelo =====
local function sol(cf: CFrame, r: number, capa: number, metal: Color3) -- el emblema del jefe, de cara a +Z de `cf`; cada parte sobresale `capa` de la anterior para que no parpadeen
	bloques("Sol", cf, metal, M.CorrodedMetal, { { r * 0.13, r * 2.5, 0.3, 0, 0, capa, 0 }, { r * 0.13, r * 2.5, 0.3, 0, 0, capa, 45 }, { r * 0.13, r * 2.5, 0.3, 0, 0, capa, 90 }, { r * 0.13, r * 2.5, 0.3, 0, 0, capa, 135 } })
	bloques("Sol", cf, metal, M.CorrodedMetal, { { r * 1.36, r * 1.36, 0.3, 0, 0, capa * 2, 0 }, { r * 1.36, r * 1.36, 0.3, 0, 0, capa * 3, 45 } })
	disco("Sol", r * 1.3, cf * CFrame.new(0, 0, capa * 4), HIERRO, M.CorrodedMetal)
end
local function plataforma() -- cada mitad de placa queda 1.5 % más chica: entre las dos se asoma la brasa y nada se encima
	cilindro("Brasa", 119, 0.6, C(0, -0.3, 0), BRASA, M.Neon) -- el brillo opaco de las grietas
	for _, p in PLACAS do
		for i = 5, #p, 4 do
			local y, recta = p[1] - 0.4, base * V(p[i], p[1] - 0.4, p[i + 1])
			local a, b = (base * V(p[i - 2], y, p[i - 1]) - recta) * 0.985, (base * V(p[i + 2] or p[3], y, p[i + 3] or p[4]) - recta) * 0.985
			local medio = recta + (a + b) / 2
			cuna("Placa", V(0.8, b.Magnitude, a.Magnitude), CFrame.lookAt(medio, medio + a, b.Unit), BASALTO[p[2]], M.Basalt)
		end
	end
	sol(C(0, -0.1, 0, 0, -90), 19, 0.04, BRONCE:Lerp(NEGRO, 0.25)) -- y encima el golpe que lo partió: la sombra del borde y la brasa que se asoma
	tiras("Grieta", NEGRO, M.Basalt, { { -28, 12.6, -12.8, 1.4, 2.4, 0.25 }, { -12.2, 1.2, -4.1, 0.3, 3, 0.25 }, { -3.1, -0.3, 5.4, -12.6, 2.8, 0.25 }, { 5.7, -12.9, 20, -23.7, 2.2, 0.25 } })
	tiras("Grieta", BRASA, M.Neon, { { -27.6, 13.4, -12.2, 2.1, 1.5, 0.3 }, { -11.8, 2, -3.4, 1, 2.2, 0.3 }, { -2.7, 0.6, 5.9, -11.9, 1.9, 0.3 }, { 6.1, -12.1, 20.5, -22.9, 1.4, 0.3 } })
end
local function lago()
	pieza("Lava", V(168, 4, 164), C(0, -2.14, -2), Materiales.lava(COSTRA), M.CrackedLava)
	for i, c in { { 22, 44, 58 }, { 56, 4, 46 }, { 38, -44, 42 }, { -20, -50, 52 }, { -52, -14, 46 }, { -36, 36, 56 } } do -- charcos vivos que se juntan
		furia(adorno(cilindro("LavaViva", c[3], 0.4, C(c[1], i % 2 * 0.04 - 0.3, c[2]), LAVA, M.Neon)))
	end
	for i = 1, 10 do -- esquirlas de roca negra que asoman de lo vivo
		local a, r, alto = i / 11 * math.pi * 2 + azar:NextNumber(-0.12, 0.12), 72 + i % 3 * 3, azar:NextNumber(2.5, 6)
		local cf = C(math.sin(a) * r, alto / 2 - 1.2, math.cos(a) * r, i * 67, azar:NextNumber(-15, 15), azar:NextNumber(-25, 25))
		adorno(cuna("Roca", V(azar:NextNumber(3, 7), alto, azar:NextNumber(6, 11)), cf, NEGRO:Lerp(COSTRA, azar:NextNumber(0, 0.3)), M.Basalt))
	end
end

-- ===== Puente y puerta =====
local function puente()
	for i = 0, 7 do
		pieza("Puente", V(azar:NextNumber(19.6, 21.4), 0.6, 2.05), C(azar:NextNumber(-0.4, 0.4), i % 2 * 0.05 - 0.02, 62.8 + i * 2.35, (i * 3 % 5 - 2) * 0.7), MADERA:Lerp(CARBON, azar:NextNumber(0, 0.6)), M.WoodPlanks)
	end
	for _, lado in { -1, 1 } do
		palos("Puente", base, CARBON, { { lado * 10.6, 0.1, 61, lado * 10.6, 0.1, 81, 1.2 } })
		deco("Poste", V(1.6, 4, 1.6), C(lado * 11.4, 1.6, 71, 45), HIERRO, M.CorrodedMetal)
		Obra.cadena(base * V(lado * 11.4, 3.2, 71), base * V(lado * 13, 28, 104), 2)
	end
end
local function pebetero(x: number, y: number, z: number, tamano: number, rango: number)
	pieza("Pebetero", V(3, y, 3), C(x, y / 2, z, 45), NEGRO, M.Slate)
	cilindro("Pebetero", 6, 1.6, C(x, y + 0.6, z), BRONCE, M.CorrodedMetal)
	incendio(base * V(x, y + 1.6, z), tamano, rango, 0)
end
local function pendon(cf: CFrame, ancho: number, alto: number) -- tela con las armas del jefe (el rombo y las flechas de su escudo) y dos jirones en punta; mira hacia +Z de `cf`
	deco("Tela", V(ancho, alto, 0.4), cf, TELA, M.Fabric)
	for _, lado in { -1, 1 } do
		local largo = alto * (0.36 - lado * 0.12)
		adorno(cuna("Tela", V(0.3, largo, ancho * 0.48), cf * CFrame.new(lado * ancho * 0.25, (alto + largo) / -2, 0) * CFrame.Angles(0, rad(lado * 90), math.pi), TELA:Lerp(NEGRO, 0.2), M.Fabric))
	end
	local e = cf * CFrame.new(0, alto * 0.14, 0)
	-- sin aros ni barras cruzadas: un aro con una cruz es un símbolo de odio y Roblox lo prohíbe, aunque aquí sólo fuera adorno
	bloques("Emblema", e, HILO, M.Neon, { { ancho * 0.42, ancho * 0.42, 0.3, 0, ancho * 0.34, 0.12, 45 } })
	bloques("Emblema", e, TELA, M.Fabric, { { ancho * 0.26, ancho * 0.26, 0.3, 0, ancho * 0.34, 0.2, 45 } })
	bloques("Emblema", e, HILO, M.Neon, { { ancho * 0.11, ancho * 0.11, 0.3, 0, ancho * 0.34, 0.28, 45 } })
	for i = 0, 2 do
		local y = ancho * (-0.2 - i * 0.27)
		bloques("Emblema", e, HILO, M.Neon, { { ancho * 0.42, ancho * 0.12, 0.3, ancho * -0.145, y, 0.12, -40 }, { ancho * 0.42, ancho * 0.12, 0.3, ancho * 0.145, y, 0.18, 40 } })
	end
end
local function craneo(cf: CFrame, d: number) -- de `d` de ancho; mira hacia +Z de `cf`
	bloques("Craneo", cf, HUESO, M.Limestone, {
		{ d, d * 0.66, d * 0.96, 0, d * 0.08, 0 }, { d * 0.8, d * 0.18, d * 0.76, 0, d * 0.49, d * -0.05 }, { d * 0.66, d * 0.4, d * 0.56, 0, d * -0.42, d * 0.16 },
	})
	local cara = d * 0.48 - d * 0.05 + 0.06 -- lo negro apenas asoma: se ve hundido
	bloques("Craneo", cf, NEGRO, M.SmoothPlastic, {
		{ d * 0.27, d * 0.27, d * 0.1, d * -0.24, d * -0.02, cara }, { d * 0.27, d * 0.27, d * 0.1, d * 0.24, d * -0.02, cara }, { d * 0.12, d * 0.15, d * 0.1, 0, d * -0.17, cara },
	})
end
local function caseta()
	for _, lado in { -1, 1 } do
		local cf = C(lado * 20.5, 0, 109)
		pieza("Caseta", V(15, 42, 10), cf * CFrame.new(0, 20, 0), MURO, M.Cobblestone)
		pieza("Caseta", V(17, 6, 12), cf * CFrame.new(0, 3, 0), NEGRO, M.Slate)
		cuna("Caseta", V(8, 7, 7), C(lado * 9.5, 27.5, 109, lado * 90, 180), MURO, M.Cobblestone)
		deco("Caseta", V(18, 5, 13), cf * CFrame.new(0, 42.5, 0), NEGRO, M.Slate)
		bloques("Almena", cf, MURO, M.Cobblestone, { { 4, 5, 3, lado * -6.6, 47, 4.6 }, { 4, 4, 3, 0, 46.5, 4.6 }, { 4, 2.4, 3, lado * 6.6, 46, 4.6 }, { 4.4, 4.5, 3, lado * -14.5, 41, 2.2 } })
		pendon(cf * CFrame.new(0, 28, 5.4), 8, 19)
		incendio(cf * V(0, 45, 0), 16, 0, 0)
		pebetero(lado * 15, 5, 117, 9, 40)
		palos("Pica", base, CARBON, { { lado * 10.8, 0, 117, lado * 11, 9, 117, 0.5 } })
		craneo(C(lado * 11, 9.4, 117, lado * -8), 2.8)
	end
	pieza("Caseta", V(27, 8, 8), C(0, 35, 109), MURO, M.Cobblestone)
	deco("Rastrillo", V(25, 1, 1), C(0, 30, 112), HIERRO, M.CorrodedMetal)
	for i = -2, 2 do -- los picos del rastrillo levantado
		cuna("Rastrillo", V(1.3, 9, 1.3), C(i * 4.4, 28, 112, 0, 180), HIERRO, M.CorrodedMetal)
	end
end

-- ===== Ciudadela =====
local function torres()
	for _, t in { { -66, -84, 19, 86 }, { 72, -84, 20, 100 }, { -85, 36, 20, 64 }, { 85, -48, 20, 70 } } do -- x, z, diámetro, alto
		cilindro("Torre", t[3], t[4], C(t[1], t[4] / 2 - 1, t[2]), MURO, M.Cobblestone)
		adorno(cilindro("Torre", t[3] + 4, 5, C(t[1], t[4], t[2]), NEGRO, M.Slate))
		local cf = base * CFrame.new(t[1], t[4], t[2]) * CFrame.Angles(0, math.atan2(-t[1], -t[2]), 0) -- mira hacia el centro
		for i = -1, 1 do
			bloques("Almena", cf * CFrame.Angles(0, i * 0.85, 0), MURO, M.Cobblestone, { { 5, if i == 1 then 2.5 else 5, 2.4, 0, if i == 1 then 3.15 else 4.4, t[3] / 2 + 0.8 } })
		end
		furia(deco("Ventana", V(1.8, 5, 1), cf * CFrame.new(0, -12, t[3] / 2), LAVA, M.Neon))
	end
end
local function murallas() -- cortinas con pie en talud, cornisa, almenas disparejas y una ventana encendida; cada fila: x, z, hacia dónde mira, ancho y alto
	for _, m in { { -51, -80, 0, 60, 62 }, { 43, -80, 0, 42, 62 }, { -50, 79.4, 180, 62, 48 }, { 50, 79.4, 180, 62, 58 }, { -81, 62, 90, 34, 42 }, { -81, -27, 90, 110, 46 }, { 81, 20, -90, 118, 46 }, { 81, -69, -90, 26, 54 } } do
		local cf, ancho, alto = C(m[1], 0, m[2], m[3]), m[4], m[5]
		deco("Muralla", V(ancho, alto + 2, 2), cf * CFrame.new(0, alto / 2 - 1, 0), MURO, M.Cobblestone)
		deco("Muralla", V(ancho + 1, 3, 3.6), cf * CFrame.new(0, alto - 2, 0), NEGRO, M.Slate)
		adorno(cuna("Muralla", V(ancho, 10, 3), cf * CFrame.new(0, 4, 2.5) * CFrame.Angles(0, math.pi, 0), MURO:Lerp(NEGRO, 0.55), M.Slate))
		furia(deco("Ventana", V(2, 5, 0.6), cf * CFrame.new(ancho * 0.18, alto * 0.76, 1), LAVA, M.Neon))
		local n = math.round(ancho / 20)
		for i = 1, n do
			deco("Almena", V(8, 6 - i % 3 * 1.4, 3), cf * CFrame.new((i - (n + 1) / 2) * ancho / n, alto + 2.4 - i % 3 * 0.7, 0) * CFrame.Angles(0, 0, i % 3 // 2 * 0.15), MURO, M.Cobblestone)
		end
	end
end
local function caida(cf: CFrame, alto: number, ancho: number) -- lava que sale de una boca en el muro y cae `alto` hasta el lago, con vapor encendido
	deco("Boca", V(ancho + 5, 11, 4), cf * CFrame.new(0, 1, 0), NEGRO, M.Slate)
	furia(deco("Boca", V(ancho, 7, 0.6), cf * CFrame.new(0, 0, 2.1), CALIENTE, M.Neon))
	Obra.caida("CaidaLava", cf * V(0, 0, 3), cf * V(0, -alto, 4), ancho, LAVA, 1, 0.5)
	local poza = adorno(cilindro("LavaPoza", ancho * 2, 0.4, cf * CFrame.new(0, 0.02 - alto, 4), CALIENTE, M.Neon))
	Obra.nube(poza, { color = CALIENTE, color2 = rgb(120, 80, 90), tamano = 3, tamano2 = 8, vida = 2.5, rapidez = 6, porSegundo = 5, clara = 0.6, brilla = 0.7, cae = 3 })
end
local function ciudadela()
	local cf = C(0, 0, -82)
	deco("Torreon", V(43, 80, 10), cf * CFrame.new(0, 39, 0), MURO, M.Cobblestone)
	bloques("Torreon", cf, NEGRO, M.Slate, { { 50, 6, 14, 0, 80, 0 }, { 5, 26, 5, -12, 12, 7 }, { 5, 26, 5, 12, 12, 7 } })
	bloques("Almena", cf, MURO, M.Cobblestone, { { 6, 6.5, 3, -21, 86, 5 }, { 6, 6.5, 3, -10.5, 86, 5 }, { 6, 6.5, 3, 0, 86, 5 }, { 6, 3, 3, 10.5, 84.4, 5, -8 }, { 6, 6.5, 3, 21, 86, 5 } })
	deco("Porton", V(19, 24, 1.4), C(0, 11, -76.4), MADERA, M.WoodPlanks)
	sol(C(0, 11, -75.75), 6.4, 0.3, BRONCE)
	for _, lado in { -1, 1 } do
		furia(deco("Ventana", V(2, 6, 0.6), C(lado * 15, 72, -76.9), LAVA, M.Neon))
		pendon(C(lado * 28.5, 35, -78.6), 9, 24)
		pebetero(lado * 17, 14, -73.5, 13, 48) -- altos: que nadie se suba a pegar desde ahí
		caida(C(lado * 42, 38 - lado * 3, -79), 38 - lado * 3, 8)
	end
	incendio(base * V(-66, 88, -84), 28, 60, 5)
	incendio(base * V(36, 64, -82), 20, 0, 0)
end
local function casco() -- el del Señor de la Guerra, grande como una casa: sus dientes son el rastrillo del portón
	local c = C(0, 43, -76)
	adorno(bola("Casco", 36, c * V(0, 9, -7), HIERRO, M.CorrodedMetal))
	bloques("Casco", c, HIERRO, M.CorrodedMetal, { { 6, 26, 11, -14.4, -6.5, 3, -5 }, { 6, 26, 11, 14.4, -6.5, 3, 5 } })
	bloques("Casco", c, BRONCE, M.CorrodedMetal, { { 3.4, 22, 4, 0, 9, 12 }, { 18, 5.4, 6, -8.4, 4.2, 10.4, -14 }, { 18, 5.4, 6, 8.4, 4.2, 10.4, 14 } })
	bloques("Casco", c, NEGRO, M.SmoothPlastic, { { 3.6, 3.6, 1, 0, -8.6, 9.8, 45 }, { 8, 6.6, 1, -6, -2, 9.8, -12 }, { 8, 6.6, 1, 6, -2, 9.8, 12 } })
	bloques("Casco", c, HUESO, M.Limestone, { { 23, 17, 10, 0, -4.5, 5 }, { 18, 6, 9, 0, -15, 4.6 } }) -- pómulos y quijada; abajo, los dientes (uno se quebró)
	bloques("Casco", c, HUESO, M.Limestone, { { 2.7, 5.5, 2.4, -6.8, -19.5, 7.4 }, { 2.7, 5.5, 2.4, -3.4, -19.5, 7.4 }, { 2.7, 5.5, 2.4, 0, -19.5, 7.4 }, { 2.7, 3, 2.4, 3.4, -18.4, 7.4 }, { 2.7, 5.5, 2.4, 6.8, -19.5, 7.4 } })
	for _, lado in { -1, 1 } do
		Obra.luz(furia(deco("Casco", V(5.4, 2.3, 1), c * CFrame.new(lado * 6, -2, 10.3) * CFrame.Angles(0, 0, rad(lado * 14)), LAVA, M.Neon)), LUZ, 40, 1.4)
		local p = Obra.curva({ c * V(lado * 15, 9, 0), c * V(lado * 28, 9, 3), c * V(lado * 36, 20, 4), c * V(lado * 35, 34, 3), c * V(lado * 26, 46, 0) }, 2)
		for i = 1, #p - 1 do
			local dir = (p[i + 1] - p[i]).Unit
			adorno(barra("Cuerno", p[i], p[i + 1] + dir * 0.8, 10.4 - i, HUESO:Lerp(NEGRO, 0.45), M.Limestone))
			if i % 4 == 1 then
				adorno(barra("Cuerno", p[i + 1] - dir * 1.4, p[i + 1] + dir * 1.4, 11.8 - i, BRONCE, M.CorrodedMetal))
			end
		end
	end
end
local function eclipse() -- disco negro con su aro, tres cuadros girados que hacen los picos de la corona y dos halos
	local cf = CFrame.lookAt(base * V(50, 107, -114), base * V(0, 10, 30)) * CFrame.Angles(0, math.pi, 0) -- su +Z mira a la gente
	adorno(bola("Eclipse", 50, cf.Position, rgb(12, 6, 18), M.Neon)).CastShadow = false
	for i, c in { { 57, 0 }, { 50, 0.4 }, { 46, 0.4 }, { 43, 0.4 }, { 76, 0.78 }, { 96, 0.86 } } do
		local lugar, color = cf * CFrame.new(0, 0, i * -0.5) * CFrame.Angles(0, 0, i * 0.55), if i == 1 then rgb(255, 156, 66) else rgb(255, 104, 46)
		local p = if c[2] == 0.4 then deco("Eclipse", V(c[1], c[1], 0.3), lugar, color, M.Neon) else disco("Eclipse", c[1], lugar, color, M.Neon)
		p.Transparency, p.CastShadow = c[2], false
		Obra.furia(p, "JefeGuerra", if i < 5 then FURIA else rgb(255, 60, 30))
	end
end

-- ===== Restos de la batalla =====
local function espada(cf: CFrame, l: number)
	bloques("Espada", cf, ACERO, M.Metal, { { l * 0.13, l * 0.72, l * 0.03, 0, l * 0.3, 0 } })
	bloques("Espada", cf, BRONCE, M.CorrodedMetal, { { l * 0.4, l * 0.06, l * 0.07, 0, l * 0.68, 0 } })
	bloques("Espada", cf, CARBON, M.Fabric, { { l * 0.05, l * 0.26, l * 0.05, 0, l * 0.83, 0 } })
end
local function isla(x: number, z: number, r: number) -- rocas (giradas según su lugar) con una pared invisible alrededor: nadie se sube a pegar desde ahí
	deco("Isla", V(r * 1.8, 2.4, r * 1.3), C(x, 0.3, z, x + 20, 4, 3), NEGRO, M.Rock)
	deco("Isla", V(r * 1.4, 3, r * 1.2), C(x + r * 0.2, 0.5, z - r * 0.2, x + 75, -4, 2), MURO, M.Rock)
	local tope = Obra.vacio("Tope", V(r * 1.8, 60, r * 1.8), C(x, 30, z))
	tope.CanCollide, tope.CanQuery = true, true
end
local function catapulta(x: number, z: number, giro: number, madera: Color3)
	isla(x, z, 11)
	local cf = C(x, 2, z, giro, 0, 4)
	palos("Catapulta", cf, madera, { { -3.8, 1.6, 9, -3.8, 1.6, -9, 1.6 }, { 3.8, 1.6, 9, 3.8, 1.6, -9, 1.6 }, { -3.8, 2, 4, -3.2, 12, -1, 1.2 }, { 3.8, 2, 4, 3.2, 12, -1, 1.2 }, { -3.8, 2, -6, -3.2, 12, -1, 1.2 } })
	palos("Catapulta", cf, madera, { { 3.8, 2, -6, 3.2, 12, -1, 1.2 }, { -4.6, 12, -1, 4.6, 12, -1, 1.5 }, { 0, 2.4, 5, 0, 14, -3, 1.7 }, { 0.6, 14, -3.4, 3.4, 6, -13, 1.5 } }) -- los dos últimos, el brazo partido
	palos("Rueda", cf, CARBON, { { -5.8, 1, 6.4, -4.6, 1, 6.4, 6 }, { 4.6, 1, 6.4, 5.8, 1, 6.4, 6 }, { -8, 0.4, -8, -7.8, 1.5, -7.7, 6 } }) -- una se zafó y otra se perdió
	adorno(cilindro("Catapulta", 5, 1.8, cf * CFrame.new(3.8, 5, -14.6) * CFrame.Angles(rad(-60), 0, 0), BRONCE, M.CorrodedMetal)) -- la cuchara
end
local function asedio() -- torre quemada, recargada en la muralla de la derecha; su frente, con ariete, mira a la arena
	isla(75, -14, 9)
	local cf = C(73, 0, -14, -90) * CFrame.Angles(rad(-7), 0, 0)
	palos("Asedio", cf, CARBON, { { -6, -1, 5, -4.8, 46, 4, 1.6 }, { 6, -1, 5, 4.8, 46, 4, 1.6 }, { -6, -1, -5, -4.8, 46, -4, 1.6 }, { 6, -1, -5, 4.8, 46, -4, 1.6 }, { 0, 8, 4, 0, 7, 12, 2.4 } })
	palos("Rueda", cf, CARBON, { { -5, 2.4, 6.1, -5, 2.4, 7.5, 8 }, { 5, 2.4, 6.1, 5, 2.4, 7.5, 8 } })
	bloques("Asedio", cf, MADERA:Lerp(CARBON, 0.4), M.WoodPlanks, { { 14, 1.2, 12, 0, 4.6, 0 }, { 12.6, 1.2, 11, 0, 20, 0 }, { 11.4, 1.2, 10, 0, 40, 0 } })
	bloques("Asedio", cf, MADERA, M.WoodPlanks, { { 5, 13, 0.8, -4, 13.6, 5.4 }, { 5.4, 12, 0.8, 3.8, 13.2, 5.4, -3 }, { 8, 17, 0.8, -1.8, 30, 5, 2 }, { 2.6, 5, 0.8, -4, 43, 4.8 }, { 2.6, 5, 0.8, 4.4, 43, 4.8, -7 } })
	bloques("Asedio", cf, BRONCE, M.CorrodedMetal, { { 13.6, 1, 0.5, 0, 10, 6 }, { 11.8, 1, 0.5, 0, 25, 5.6 }, { 3.2, 3.2, 3.2, 0, 7, 12.6, 45 } })
	incendio(cf * V(0, 42, 0), 14, 54, 5)
end
local function arcos() -- acueducto roto: por el arco que queda entero se ve caer la lava
	for _, p in { { 14, 32, 0 }, { -8, 32, 0 }, { -30, 18, 14 } } do -- z, alto y cuánto se ladeó su tapa
		pieza("Pilar", V(7, p[2], 7), C(-73, p[2] / 2 - 1, p[1]), MURO, M.Cobblestone)
		pieza("Pilar", V(9, 2.4, 9), C(-73, p[2] - 1, p[1], 0, 0, -p[3]), NEGRO, M.Slate)
	end
	for k = 0, 9 do -- siete dovelas del arco entero y tres de lo que quedó del otro
		local g, z = k % 7 * 30, if k < 7 then 3 else -19
		deco("Arco", V(7, 5, 6.2), C(-73, 33 + math.sin(rad(g)) * 11, z + math.cos(rad(g)) * 11, 0, 90 - g), MURO, M.Slate)
	end
	deco("Arco", V(8, 4, 32), C(-73, 48, 5, 0, 2), NEGRO, M.Slate)
	caida(C(-80, 40, 3, 90), 40, 10)
end
local function campo()
	catapulta(-64, -64, 205, MADERA)
	catapulta(64, 63, -40, MADERA:Lerp(CARBON, 0.6))
	incendio(base * V(64, 11, 63), 10, 44, 4)
	isla(64, -62, 9) -- la espada de un gigante, todavía al rojo
	espada(C(62, 2, -60, 24, 6, 13), 46)
	furia(deco("Espada", V(1.4, 24, 1.8), C(62, 2, -60, 24, 6, 13) * CFrame.new(0, 10, 0), LAVA, M.Neon))
	espada(C(-60, 0, 8, 70, 8, 12), 14)
	espada(C(60, 0, 15, -70, -6, -16), 13)
	craneo(C(-51, 2.6, 37, 74, -18, 16), 9)
	palos("Lanza", base, MADERA, { { -51, 3, 37, -57, 18, 33, 0.6 } }) -- la que lo tumbó sigue clavada
	for _, p in { { -62, -18, 115, 9, 4 }, { 63, 6, 98, 9, 3.4 }, { 52, -44, 48, 11, 3 }, { -34, -55, 24, 10, 3.6 }, { 46, 44, 45, 10, 3.6 } } do -- parapetos rotos: x, z, giro, largo, alto
		local cf = C(p[1], 0, p[2], p[3], 0, 3)
		pieza("Parapeto", V(p[4], p[5], 3), cf * CFrame.new(0, p[5] / 2 - 0.4, 0), MURO, M.Cobblestone)
		cuna("Parapeto", V(2.8, 3.4, p[4] * 0.6), cf * CFrame.new(p[4] * 0.2, p[5] + 1.2, 0) * CFrame.Angles(0, rad(90), 0), MURO, M.Cobblestone)
	end
	for _, e in { { -66, 58, 50, 7, 34 }, { 74, 26, -80, -6, 36 } } do -- estandartes en postes inclinados: x, z, giro, inclinación, alto
		local cf = C(e[1], 0, e[2], e[3], 0, e[4])
		palos("Poste", cf, MADERA, { { 0, -2, 0, 0, e[5], 0, 1.4 }, { -1, e[5] - 2, 0, 11, e[5] - 1.4, 0, 0.9 } })
		pendon(cf * CFrame.new(6, e[5] - 12, 0), 9, 20)
	end
end
local function aire()
	local brasas: Obra.Nube = { color = CALIENTE, color2 = rgb(200, 40, 16), tamano = 0.7, tamano2 = 0.15, vida = 7, rapidez = 8, porSegundo = 9, brilla = 1, abre = 25, dibujo = "Rombo" }
	for _, a in { { -72, 0, 16, 150 }, { 72, 0, 16, 150 }, { 0, -73, 110, 14 } } do -- suben de la lava, no de donde se pelea
		Obra.nube(Obra.vacio("Brasas", V(a[3], 1, a[4]), C(a[1], 1, a[2])), brasas)
	end
	for i, l in { { -68, 6, 44 }, { 68, 6, 40 }, { -66, 6, -44 }, { 68, 6, -36 }, { 0, 38, -20 }, { 0, 38, 30 } } do -- las dos altas son la luz fría del eclipse: separa al jefe del fondo
		Obra.luz(Obra.vacio("Resplandor", Vector3.one, C(l[1], l[2], l[3])), if i > 4 then rgb(168, 140, 255) else LUZ, 60, if i > 4 then 1.4 else 2.6)
	end
end

function Escenario.construir(b: CFrame) -- `b` está en el centro, a ras del piso, y mira hacia el fondo (-Z); se entra por +Z
	base, dentro = b, b:Inverse()
	for _, levantar in { lago, plataforma, puente, caseta, torres, murallas, ciudadela, casco, eclipse, asedio, arcos, campo, aire } do
		levantar()
	end
	Obra.marca("EntradaCampo", base * CFrame.new(0, 1, 100))
end

function Escenario.lava(p: Vector3): boolean -- ¿este punto del mundo cae en la lava? (sin contar la altura)
	local q = dentro * p
	local cerca = if q.X * q.X + q.Z * q.Z < 59.5 * 59.5 or (math.abs(q.X) < 11.5 and q.Z > 0) then 0 else math.huge -- el lecho de brasa y el puente
	for _, placa in PLACAS do
		local lejos = -math.huge -- cuánto se sale de la placa por su lado más cercano
		for i = 3, #placa, 2 do
			local x, z, dx, dz = placa[i], placa[i + 1], (placa[i + 2] or placa[3]) - placa[i], (placa[i + 3] or placa[4]) - placa[i + 1]
			lejos = math.max(lejos, ((q.X - x) * dz - (q.Z - z) * dx) / math.sqrt(dx * dx + dz * dz))
		end
		cerca = math.min(cerca, lejos)
	end
	return cerca > 1 -- con 1 de margen a favor de la persona
end

return Escenario
