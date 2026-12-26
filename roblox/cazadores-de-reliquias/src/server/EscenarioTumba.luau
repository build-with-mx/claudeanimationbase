--!strict
-- Escenario del Faraón Maldito: su sala funeraria, enterrada en la arena. Es el único lugar con techo:
-- pilares tallados, montañas de oro, arena que cae y, al fondo, un sarcófago colosal que se está abriendo.
local Obra = require(script.Parent.Obra)
local Escenario = {}
local base = CFrame.new()
local azar = Random.new(1922) -- el año en que se abrió la tumba de Tutankamón; siempre sale el mismo lugar

-- Cada pintura junta color, material y si se pone verde con la furia del Faraón.
type Pintura = { color: Color3, material: Enum.Material, furia: boolean? }
local function pinta(r: number, g: number, b: number, material: Enum.Material, furia: boolean?): Pintura
	return { color = Color3.fromRGB(r, g, b), material = material, furia = furia }
end
local PIEDRA, PIZARRA, MARMOL, METAL, NEON = Enum.Material.Sandstone, Enum.Material.Slate, Enum.Material.Marble, Enum.Material.Metal, Enum.Material.Neon
local PARDA, ARENISCA, TERRACOTA, HUESO = pinta(134, 110, 86, PIEDRA), pinta(186, 150, 104, PIEDRA), pinta(150, 70, 46, PIEDRA), pinta(226, 214, 184, PIEDRA)
local SOMBRA, NEGRA, LAPIS, TURQUESA = pinta(58, 52, 58, PIZARRA), pinta(68, 66, 88, PIZARRA), pinta(34, 64, 156, MARMOL), pinta(44, 148, 144, MARMOL)
local ORO, BRONCE, CARA, SOL = pinta(244, 184, 70, METAL), pinta(222, 156, 54, METAL), pinta(255, 214, 120, METAL), pinta(255, 206, 96, NEON)
local MADERA, ARENA, GEMA, NOCHE = pinta(112, 62, 36, Enum.Material.Wood), pinta(214, 174, 112, Enum.Material.Sand), pinta(70, 220, 200, Enum.Material.Glass), pinta(40, 56, 122, PIEDRA)
local TRAZO, BRASA, FUEGO, MALDITO = pinta(255, 206, 96, METAL, true), pinta(255, 206, 96, NEON, true), pinta(255, 142, 48, NEON, true), pinta(44, 200, 88, NEON, true)
local function gira(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local DE_FRENTE, DE_PUNTA = gira(90, 0, 0), gira(0, 0, 45) * gira(35, 0, 0) -- un disco de cara a +Z; un cubo parado en su esquina
local function terminar(parte: Part, p: Pintura): Part
	if p.furia then
		Obra.furia(parte, "JefeFaraon", Color3.fromRGB(90, 255, 70))
	end
	return parte
end
-- Bloque dicho por sus orillas: de x0 a x1, de y0 a y1 y de z0 a z1.
local function caja(nombre: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, p: Pintura): Part
	return terminar(Obra.pieza(nombre, Vector3.new(math.abs(x1 - x0), y1 - y0, z1 - z0), base * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), p.color, p.material), p)
end
-- Adornos en las medidas de `cf`: { x, y, z, ancho, alto, fondo, pintura, inclinación }. `talla` los agranda. Devuelve el último.
local function armar(nombre: string, cf: CFrame, lista: { { any } }, talla: number?): Part
	local k, ultimo = talla or 1, nil :: Part?
	for _, q in lista do
		local lugar = cf * CFrame.new(q[1] * k, q[2] * k, q[3] * k) * gira(0, 0, q[8] or 0)
		ultimo = terminar(Obra.adorno(Obra.pieza(nombre, Vector3.new(q[4], q[5], q[6]) * k, lugar, q[7].color, q[7].material)), q[7])
	end
	return ultimo :: Part
end
local function tambor(nombre: string, cf: CFrame, diametro: number, alto: number, p: Pintura): Part
	return terminar(Obra.adorno(Obra.cilindro(nombre, diametro, alto, cf, p.color, p.material)), p)
end
-- Pared que no se ve: nadie se sube a los montones ni a los pilares para pegar desde arriba.
local function cerca(x0: number, x1: number, z0: number, z1: number)
	local p = Obra.vacio("Cerca", Vector3.new(math.abs(x1 - x0), 40, z1 - z0), base * CFrame.new((x0 + x1) / 2, 20, (z0 + z1) / 2))
	p.CanCollide, p.CanQuery = true, true
end
-- Rayo de luz o chorro de arena: se abre al bajar y se borra de `t0` (arriba) a `t1` (abajo).
local function velo(nombre: string, a: Vector3, b: Vector3, ancho: number, color: Color3, brilla: number, rapidez: number, t0: number, t1: number): Part
	local p = Obra.caida(nombre, base * a, base * b, ancho, color, brilla, rapidez)
	for _, capa in p:GetChildren() do
		if capa:IsA("Beam") then
			capa.Width0 *= 0.6
			capa.Transparency = NumberSequence.new(t0, t1)
		end
	end
	return p
end

-- Losas del piso: { x, z, ancho, largo }, iguales de los dos lados.
local LOSAS = { { 18.4, 32, 18.6, 30 }, { 18.4, 63.3, 18.6, 31 }, { 18.4, -38.6, 18.6, 44.2 }, { 43, -37, 28.4, 47 }, { 43, 10, 28.4, 45 }, { 43, 56, 28.4, 45 } }
local function piso()
	caja("Suelo", -82, 82, -4, 0.03, -81, 80, SOMBRA)
	caja("Camino", -8.5, 8.5, -0.2, 0.12, -61, 110, ORO) -- camino procesional, de la entrada al altar
	caja("Camino", -7.4, 7.4, -0.2, 0.16, -60.9, 109.9, LAPIS)
	caja("Ovalo", -11, 11, -0.2, 0.2, -16, 16, ORO) -- en medio, un cartucho: ahí escribían el nombre del rey
	caja("Ovalo", -11, 11, -0.2, 0.24, -15, 15, LAPIS)
	for _, lado in { -1, 1 } do
		tambor("Ovalo", base * CFrame.new(lado * 11, 0, 0), 32, 0.4, ORO)
		tambor("Ovalo", base * CFrame.new(lado * 11, 0.04, 0), 30, 0.4, LAPIS)
		for _, q in LOSAS do
			local alto = 0.1 + azar:NextInteger(0, 4) * 0.045 -- unas se hundieron más que otras
			local cf = base * CFrame.new(lado * q[1], alto - 0.3, q[2]) * gira(0, azar:NextNumber(-1, 1), 0)
			Obra.pieza("Losa", Vector3.new(q[3], 0.6, q[4]), cf, Obra.oscuro(ARENISCA.color, azar:NextNumber(0.16, 0.38)), PIEDRA)
		end
	end
end
-- Ojo de Horus. Cada trazo: su grosor y por dónde pasa { derecha, arriba }, visto desde la entrada.
local OJO: { { any } } = {
	{ 1.9, { -18, 4 }, { -9, 9.4 }, { 6, 10 }, { 20, 3.6 } }, -- ceja
	{ 1.5, { -16, 0 }, { -8, 5 }, { 1, 6 }, { 10, 1.4 }, { 21, 0 } }, { 1.5, { -16, 0 }, { -7, -3.6 }, { 2, -4 }, { 10, 1.4 } }, -- párpados
	{ 2, { -5, -4 }, { -6.4, -12 } }, { 1.5, { 2, -4 }, { 8, -9.4 }, { 14, -11.4 }, { 18, -8.6 }, { 15, -6 } }, -- lágrima y rizo
}
local function ojoDeHorus()
	for k, t in OJO do
		for i = 2, #t - 1 do
			local y = 0.185 + (if k == 3 and i % 2 == 0 then 2 else i % 2) * 0.042 -- donde se enciman, uno va más alto: así no parpadean
			local a, b = Vector3.new(t[i][1], y, -t[i][2]), Vector3.new(t[i + 1][1], y, -t[i + 1][2])
			armar("Ojo", base * CFrame.lookAt(a:Lerp(b, 0.5), b), { { 0, 0, 0, t[1], 0.2, (b - a).Magnitude + t[1] * 0.7, TRAZO } })
		end
	end
	tambor("Ojo", base * CFrame.new(-2.6, 0.185, -1.2), 7.4, 0.2, TRAZO)
end

local function muros()
	caja("MuroFondo", -62, 62, 0, 58, -81, -78, PARDA)
	caja("Muro", 58, 62, 0, 44.1, -80.6, 82, PARDA)
	caja("Muro", -62, -58, 0, 44.1, -80.6, -61, PARDA)
	caja("Muro", -62, -58, 11, 44.1, -61, -53, PARDA) -- debajo queda el hueco de la puerta que no es de piedra
	caja("Muro", -62, -58, 0, 44.1, -53, 82, PARDA)
	caja("Muro", -12, 12, 19, 46, 79, 82.1, PARDA)
	armar("Friso", base * CFrame.new(0, 0, 79), { { 0, 33, 0, 115.6, 4, 1.2, LAPIS }, { 0, 30.4, 0, 115.6, 1.2, 1.8, ORO } })
	for _, lado in { -1, 1 } do
		caja("Muro", lado * 12, lado * 61.8, 0, 46, 79, 82.1, PARDA)
		caja("Muro", lado * 58, lado * 61.9, 44.1, 58, -80.6, -43, PARDA)
		caja("Arquitrabe", lado * 29, lado * 35, 38, 43.9, -43.6, 79, PARDA)
		armar("Friso", base * CFrame.new(lado * 58, 0, 0.5), { { 0, 33, 0, 1.2, 4, 157, LAPIS }, { 0, 30.4, 0, 1.8, 1.2, 157, ORO } })
	end
end
-- El techo se rajó y por la grieta entra el sol. De la entrada al fondo: { z, largo, orilla izquierda, orilla derecha }.
local GRIETA = { { 70, 28, 0, 0 }, { 45, 26, -25, -7 }, { 19, 34, -28, 6 }, { -20, 50, -24, -8 } }
local function techo()
	for i, g in GRIETA do
		for k, orilla in { g[3], g[4] } do
			local lado, ancho = k * 2 - 3, 62 - orilla * (k * 2 - 3)
			local cf = base * CFrame.new(orilla + lado * ancho / 2, 45.5 + i % 2 * 0.3, g[1]) * gira(0, if i > 1 then azar:NextNumber(-3, 3) else 0, 0)
			Obra.pieza("Techo", Vector3.new(ancho, 3, g[2]), cf, PARDA.color, PIEDRA)
		end
	end
	caja("Techo", -62, 62, 58, 61, -81, -42.4, PARDA) -- sobre el altar es más alto
	caja("Techo", -61.8, 61.8, 46.9, 58, -44.2, -42.2, PARDA)
	caja("CieloPintado", -58, 58, 57.6, 58.2, -78, -44.2, NOCHE) -- pintado de noche, como en las tumbas de verdad
	caja("CieloPintado", -58, -30, 43.7, 44.2, -42.2, 79, NOCHE) -- junto a la grieta la pintura ya se cayó
	caja("CieloPintado", 8, 58, 43.7, 44.2, -42.2, 79, NOCHE)
	for _, r in { { -23, 29, 9 }, { -22, 8, 11 }, { -18, -13, 7 } } do
		velo("RayoDeSol", Vector3.new(r[1], 47, r[2]), Vector3.new(r[1] + 15, 0.4, r[2] + 7), r[3], Color3.fromRGB(255, 212, 140), 1, 0.05, 0.86, 0.97)
	end
	local polvo = Obra.vacio("Polvo", Vector3.new(24, 24, 60), base * CFrame.new(-8, 20, 10))
	Obra.luz(polvo, Color3.fromRGB(255, 222, 168), 60, 1.6)
	Obra.nube(polvo, { color = Color3.fromRGB(255, 232, 180), tamano = 0.35, vida = 7, rapidez = 1, porSegundo = 10, clara = 0.35, brilla = 0.8, abre = 180, cae = -0.2 })
end

-- Figuras de oro. Atraviesan el pilar: cada bloque se ve por las dos caras.
local CUERPO = { { -1.4, 7.8, 0, 1.1, 6.2, 5.5, ORO, -7 }, { 0.6, 7.8, 0, 1.1, 6.2, 5.5, ORO, 7 }, { -0.4, 12.3, 0, 3.7, 3, 5.4, ORO }, { -0.7, 16, 0, 2.8, 5, 5.5, ORO } }
local FARAON = { { -0.5, 20, 0, 2.1, 2.1, 5.4, ORO }, { -1, 22.9, 0, 1.9, 3.8, 5.5, ORO, 10 }, { 1.1, 17, 0, 2.2, 0.9, 5.4, ORO }, { 2.1, 14.4, 0, 0.55, 18.8, 5.5, ORO } }
local ANUBIS = { { 0, 20, 0, 3.5, 1.7, 5.4, ORO }, { -1.2, 22.2, 0, 0.9, 3, 5.5, ORO, 6 }, { 1.4, 15, 0, 0.8, 4.2, 5.4, ORO, 30 } }
-- Tazón con brasas, de `y0` a `y1`. Devuelve las brasas, para prenderles fuego naranja o maldito.
local function tazon(x: number, y0: number, y1: number, z: number, p: Pintura): Part
	tambor("Tazon", base * CFrame.new(x, (y0 + y1) / 2, z), 5, y1 - y0, SOMBRA)
	local brasas = tambor("Llama", base * CFrame.new(x, y1 + 0.1, z), 4, 0.5, p)
	Obra.luz(brasas, p.color, 38, 2)
	return brasas
end
local function pilares()
	for _, lado in { -1, 1 } do
		for i, z in { 58, 28, -2, -32 } do
			local x, cf = lado * 32, base * CFrame.new(lado * 32, 0, z) * gira(0, 90 + lado * 90, 0) -- las figuras miran hacia el centro
			local costado = cf * gira(0, 90, 0)
			caja("Base", x - 3.7, x + 3.7, 0, 3, z - 3.7, z + 7.6, PARDA)
			caja("Pilar", x - 2.5, x + 2.5, 3, 38, z - 2.5, z + 2.5, SOMBRA)
			armar("Capitel", cf, { { 0, 36.4, 0, 7.4, 3, 7.4, ORO } })
			armar("Figura", cf, CUERPO)
			armar("Figura", cf, if i % 2 == 0 then FARAON else ANUBIS)
			if i == 2 or i == 3 then -- junto al centro, la cruz de la vida
				armar("Cruz", costado, { { 0, 10.8, 0, 1.3, 10.8, 5.5, ORO }, { 0, 16.4, 0, 4.4, 1.1, 5.4, ORO } })
				tambor("Cruz", costado * CFrame.new(0, 19, 0) * DE_FRENTE, 4.4, 5.6, ORO)
				tambor("Cruz", costado * CFrame.new(0, 19, 0) * DE_FRENTE, 2.2, 5.7, SOMBRA)
			else
				armar("Banda", costado, { { 0, 14, 0, 1.6, 18, 5.4, ORO } })
			end
			Obra.fuego(tazon(x, 3, 4.6, z + 5, FUEGO), FUEGO.color, 7)
			cerca(x - 3.7, x + 3.7, z - 3.7, z + 7.6)
		end
	end
end

-- Sol con alas de plumas; uno más chico corona la fachada.
local function solAlado(cf: CFrame, plumas: number, k: number)
	tambor("Sol", cf * CFrame.new(0, 0, 1.4) * DE_FRENTE, 8.4 * k, 1.4, BRASA)
	tambor("Sol", cf * CFrame.new(0, 0, 1) * DE_FRENTE, 10.4 * k, 1.4, ORO)
	for _, lado in { -1, 1 } do
		armar("Ala", cf * gira(0, 0, lado * 7), { { lado * (plumas * 1.6 + 2), 1.6, 0.8 / k, plumas * 3.2, 2.4, 1.5 / k, ORO } }, k)
		for i = 1, plumas do -- cuelgan del ala y se abren más y más hacia la punta
			local raiz = cf * CFrame.new(lado * (2.6 + i * 3) * k, (1.4 + i * 0.36) * k, 0.4 + i % 2 * 0.12) * gira(0, 0, lado * (4 + i * 8))
			armar("Pluma", raiz, { { 0, -3.5 - i / 2, 0, 3.3, 7 + i, 0.8, if i % 3 == 0 then ORO elseif i % 3 == 1 then TERRACOTA else TURQUESA } }, k)
		end
	end
end
-- El sarcófago del Faraón, de pie en lo alto de una escalinata. La tapa se corrió y sale luz maldita.
local function sarcofagoColosal()
	for i = 0, 3 do
		caja("Escalon", -15.6 + i * 1.1, 15.6 - i * 1.1, 0, 1 + i, -78, -62.6 - i * 1.7, ARENISCA)
	end
	armar("Marco", base, { { 0, 46.5, -77.6, 74, 16, 1.4, ORO }, { 0, 46.5, -77.4, 72, 14, 1.6, LAPIS } })
	solAlado(base * CFrame.new(0, 46.5, -76.7), 6, 1)
	local cf = base * CFrame.new(0.6, 4, -74)
	armar("Caja", cf, { { 0, 17.5, -1.6, 17, 35, 4, SOMBRA } })
	local dentro = armar("LuzMaldita", cf, { { 0, 16.6, 0.7, 14, 32, 0.6, MALDITO } })
	Obra.luz(dentro, MALDITO.color, 50, 2.2)
	Obra.nube(dentro, { color = MALDITO.color, color2 = Color3.fromRGB(30, 100, 60), tamano = 3, tamano2 = 6, vida = 4, rapidez = 3, porSegundo = 8, clara = 0.75, brilla = 0.6, abre = 60 })
	Obra.luz(terminar(Obra.vacio("LuzDelAltar", Vector3.one, base * CFrame.new(0, 32, -56)), BRASA), Color3.fromRGB(255, 200, 120), 58, 1.8)
	local tapa = cf * CFrame.new(-1.6, 0, 3.4) * gira(0, -8, 3)
	tambor("Collar", tapa * CFrame.new(0, 21.6, 2.4) * DE_FRENTE, 14.4, 0.8, TURQUESA)
	tambor("Collar", tapa * CFrame.new(0, 21.6, 2.7) * DE_FRENTE, 11.4, 0.8, ORO)
	armar("Tapa", tapa, { { 0, 2, 1.2, 10.6, 4, 7.6, ORO }, { 0, 11.6, 0, 12.4, 16.4, 5, LAPIS }, { 0, 21.6, 0, 16.6, 6.6, 5.4, LAPIS }, -- pies, cuerpo y hombros
		{ 6.7, 11.4, 0.1, 2.2, 16.6, 5.3, ORO, -6 }, { -6.7, 11.4, 0.1, 2.2, 16.6, 5.3, ORO, 6 }, { 0, 9, 2.5, 2.6, 12, 0.9, ORO }, { 0, 9, 2.5, 12.6, 1.2, 0.7, ORO },
		{ 2.7, 16.8, 3.9, 10, 2.2, 1.8, ORO, 26 }, { -2.7, 16.8, 4.4, 10, 2.2, 1.8, CARA, -26 }, -- brazos cruzados
		{ 0, 31, 1, 10, 9.4, 7, ORO }, { 5.7, 28.2, 1, 3.6, 8.6, 6, ORO, 14 }, { -5.7, 28.2, 1, 3.6, 8.6, 6, ORO, -14 }, -- nemes a rayas
		{ 0, 33.4, 1, 10.6, 1.2, 7.3, LAPIS }, { 0, 30.6, 1, 12.2, 1.2, 7.3, LAPIS }, { 0, 27.6, 1, 14, 1.2, 7.3, LAPIS },
		{ 0, 30.2, 4.6, 6.6, 8, 2.4, CARA }, { 0, 35.1, 4.7, 8.4, 1.4, 2.8, ORO }, { 0, 37.2, 5, 1.2, 3.8, 1.5, ORO }, -- cara, diadema y cobra
		{ 0, 30, 6, 1, 2.6, 0.9, CARA }, { 0, 27.7, 5.9, 2.4, 0.5, 0.3, TERRACOTA }, { 0, 23.8, 5.6, 1.7, 5.4, 1.7, LAPIS },
		{ 1.6, 31.6, 5.9, 2, 0.8, 0.3, MALDITO }, { -1.6, 31.6, 5.9, 2, 0.8, 0.3, MALDITO } }, 0.92)
	Obra.adorno(caja("Sello", -57.6, 57.6, 0.1, 0.32, -61.3, -60.7, MALDITO)) -- la maldición no deja pasar de esta raya
	cerca(-58, 58, -62.4, -61.4)
end
-- Anubis sentado en la penumbra, uno por lado, mirando de reojo hacia el centro y con fuego verde a sus pies.
local function chacales()
	for _, lado in { -1, 1 } do
		local cf = base * CFrame.new(lado * 24.5, 0, -72) * gira(0, -lado * 12, 0)
		armar("Chacal", cf, { { 0, 3, -0.5, 13, 6, 11, SOMBRA }, { 0, 9.4, 0.9, 9, 7, 8, NEGRA }, { 0, 16.4, -1.6, 8, 8, 5, NEGRA }, { 0, 20.8, -1.5, 12, 3.6, 5.6, NEGRA },
			{ 5.2, 15.4, 0.6, 2.4, 9, 3, NEGRA }, { -5.2, 15.4, 0.6, 2.4, 9, 3, NEGRA }, { 0, 22.2, -1.2, 9.4, 1.6, 6.4, ORO } })
		armar("Chacal", cf * CFrame.new(0, 26.4, -0.8) * gira(6, -lado * 34, 0), { { 0, 0, -0.6, 5, 7, 4.8, NEGRA }, { 0, 0.3, 4.2, 2.6, 2.2, 5.8, NEGRA },
			{ 1.5, 6, -0.8, 1.4, 6.4, 1.8, NEGRA, -8 }, { -1.5, 6, -0.8, 1.4, 6.4, 1.8, NEGRA, 8 }, { 1.7, 1.9, 1.5, 1.8, 0.7, 1, BRASA }, { -1.7, 1.9, 1.5, 1.8, 0.7, 1, BRASA } })
		Obra.nube(tazon(lado * 18, 0, 2, -64.6, MALDITO), { color = MALDITO.color, color2 = Color3.fromRGB(20, 120, 60), tamano = 3.4, tamano2 = 0.8, vida = 1, rapidez = 6, porSegundo = 10, clara = 0.2, brilla = 1, abre = 10, cae = 3, dibujo = "LlamaTinte" })
	end
end

-- Escarabajo que carga el sol, en las puertas rojas. (Ahí no va un disco de metal: las juntas de las placas le pintan una cruz.)
local ESCARABAJO = { { 0, 5.4, 1.5, 3, 3.2, 0.7, ORO }, { 0, 3.5, 1.5, 2, 0.8, 0.7, ORO }, { 0, 7.5, 1.5, 3.4, 1, 0.9, CARA }, { 0, 8.4, 1.5, 1.8, 0.8, 0.8, ORO }, { 0, 5.2, 1.6, 0.3, 3.4, 0.7, SOMBRA },
	{ 2.4, 6.6, 1.45, 2, 0.5, 0.5, ORO, 32 }, { -2.4, 6.6, 1.45, 2, 0.5, 0.5, ORO, -32 }, { 2.4, 5.2, 1.45, 2, 0.5, 0.5, ORO }, { -2.4, 5.2, 1.45, 2, 0.5, 0.5, ORO },
	{ 2.3, 3.8, 1.45, 2, 0.5, 0.5, ORO, -32 }, { -2.3, 3.8, 1.45, 2, 0.5, 0.5, ORO, 32 }, { 1.7, 9.2, 1.45, 0.5, 2, 0.5, ORO, 14 }, { -1.7, 9.2, 1.45, 0.5, 2, 0.5, ORO, -14 } }
-- Puertas pintadas y sarcófagos de pie. Ninguna puerta estorba el paso: así la que está hueca no se delata.
local function paredes()
	for _, lado in { -1, 1 } do
		local pared = base * CFrame.new(lado * 58, 0, 0) * gira(0, -lado * 90, 0)
		for i, z in { 47, 13, -21, -57 } do
			local cf, conSol = pared * CFrame.new(lado * z, 0, 0), i % 2 == 0
			armar("Puerta", cf, { { 0, 8.2, 0.25, 13.4, 16.4, 0.9, ORO }, { 0, 7, 0.45, 10.6, 14, 1.1, if conSol then LAPIS else TERRACOTA }, { 0, 5.8, 0.7, 8.6, 11.6, 1.4, if conSol then TERRACOTA else LAPIS } })
			if conSol then
				armar("Escarabajo", cf, ESCARABAJO)
				tambor("Escarabajo", cf * CFrame.new(0, 10, 1.5) * DE_FRENTE, 2, 0.6, BRASA)
			end
		end
		for _, z in { 30, -39 } do
			local cf = pared * CFrame.new(lado * z, 0, 0)
			Obra.pieza("Sarcofago", Vector3.new(5.4, 14.4, 3.2), cf * CFrame.new(0, 7.2, 1.6), ORO.color, METAL) -- liso hasta los hombros: no hay dónde treparse
			armar("Sarcofago", cf, { { 0, 12, 1.7, 7.6, 4.6, 3.6, LAPIS }, { 1.8, 16.8, 1.7, 2.8, 6.4, 3.2, ORO, 11 }, { -1.8, 16.8, 1.7, 2.8, 6.4, 3.2, ORO, -11 }, { 0, 17.4, 2.4, 2.8, 5.4, 3.4, CARA } })
		end
	end
end
-- Montaña de oro: anillos de monedas gigantes, cada vez más chicos. Sólo se hacen las del lado que se ve (`mira`, en grados).
local function montana(x: number, z: number, mira: number, radio: number, alto: number, tam: number, anillos: { number })
	for i, cuantas in anillos do
		local sube = (i - 1) / (#anillos - 0.4)
		for k = 1, cuantas do
			local cf = base * CFrame.new(x, alto * sube + tam * 0.08, z) * gira(0, mira + ((k - 0.5) / cuantas - 0.5) * 250 + azar:NextNumber(-9, 9), 0)
			cf *= CFrame.new(0, 0, radio * (1 - sube) * 0.66) * gira(azar:NextNumber(12, 42), 0, azar:NextNumber(-16, 16))
			tambor("Moneda", cf, tam * azar:NextNumber(0.85, 1.15), tam * 0.19, if (k + i) % 3 == 0 then BRONCE elseif (k + i) % 3 == 1 then ORO else CARA)
		end
	end
end
local function tesoro()
	montana(-45, -72, 20, 12.4, 10.6, 7.8, { 5, 4, 3, 1 })
	montana(45, -72, -20, 12.4, 10.6, 7.8, { 5, 4, 3, 1 })
	montana(-54, 30, 60, 9, 8.5, 6, { 5, 3, 1 })
	montana(54, 30, -60, 9, 8.5, 6, { 5, 3, 1 })
	for _, cf in { base * CFrame.new(52, 0.3, -3) * gira(0, -80, 0), base * CFrame.new(-34, 0.3, -65) * gira(0, 14, 0) } do -- cofres abiertos
		armar("Cofre", cf * CFrame.new(0, 4, -2.4) * gira(-70, 0, 0), { { 0, 0.7, 2.4, 7.6, 1.6, 4.8, MADERA } })
		local monedas = armar("Cofre", cf, { { 0, 2, 0, 7.6, 4, 4.8, MADERA }, { 0, 2, 0, 1.6, 4.3, 5.1, ORO }, { 0, 4, 0, 6.6, 1.2, 3.8, CARA } })
		armar("Gema", cf * CFrame.new(1, 4.9, 0.4) * DE_PUNTA, { { 0, 0, 0, 2, 2, 2, GEMA } })
		Obra.nube(monedas, { color = CARA.color, tamano = 1.6, tamano2 = 0.2, vida = 1.6, rapidez = 3, porSegundo = 5, brilla = 1, abre = 180, dibujo = "Chispa" })
	end
	for _, q in { { -48, -30, 60 }, { 46, -18, -50 } } do -- calaveras y vasijas junto a las paredes
		local cf, pie = base * CFrame.new(q[1], 1.4, q[2]) * gira(-10, q[3], 10), base * CFrame.new(q[1] * 1.12, 0.1, q[2] + 6)
		Obra.adorno(Obra.bola("Calavera", 2.8, cf.Position, HUESO.color, HUESO.material))
		armar("Calavera", cf, { { 0, -1.1, 0.5, 1.6, 1.2, 1.6, HUESO }, { 0.55, 0, 1.1, 0.8, 0.9, 0.5, SOMBRA }, { -0.55, 0, 1.1, 0.8, 0.9, 0.5, SOMBRA } })
		Obra.adorno(Obra.bola("Vasija", 4, pie * Vector3.new(0, 1.8, 0), TURQUESA.color, MARMOL))
		tambor("Vasija", pie * CFrame.new(0, 4.2, 0), 2, 1.4, ORO)
	end
end
-- Arena que se cuela por el techo y se amontona.
local function arena()
	for _, q in { { -54, -4, 44, 2 }, { 54, 64, 44, 2 }, { -46, -73, 58, 10 } } do -- x, z, de dónde cae y hasta dónde
		local chorro = velo("ArenaQueCae", Vector3.new(q[1], q[3], q[2]), Vector3.new(q[1], q[4], q[2]), 2.8, Color3.fromRGB(186, 142, 84), 0.3, 1.6, 0.25, 0.5)
		Obra.nube(chorro, { color = ARENA.color, tamano = 1.2, tamano2 = 5, vida = 2.4, rapidez = 1, porSegundo = 6, clara = 0.6, abre = 180, cae = -15 })
	end
	for _, q in { { -55, -4, 8, 3.4 }, { 55, 64, 9, 4 }, { -57, 78, 9, 2.4 } } do -- dunas: la punta de una esfera enterrada
		local r = (q[3] * q[3] + q[4] * q[4]) / (2 * q[4])
		Obra.adorno(Obra.bola("Duna", r * 2, base * Vector3.new(q[1], q[4] - r, q[2]), ARENA.color, ARENA.material))
	end
	for _, q in { { -50, 23 }, { 50, 23 }, { -50, -11 }, { 50, 57 } } do
		cerca(q[1], q[1] * 1.16, q[2], q[2] + 14)
	end
end

-- El cuarto del Arco de Ra: medio techo se cayó y por ahí entra el sol.
local function camaraSecreta()
	caja("MuroSecreto", -82, -62, 0, 40, -52, -50, ARENISCA)
	Obra.pieza("TechoSecreto", Vector3.new(20, 2, 11), base * CFrame.new(-72, 19, -57.5) * gira(5, 0, 2), ARENISCA.color, PIEDRA)
	velo("RayoDeSol", Vector3.new(-69, 46, -72), Vector3.new(-72, 0.4, -72), 9, Color3.fromRGB(255, 208, 120), 1, 0.05, 0.8, 0.95)
	Obra.luz(Obra.vacio("LuzDeRa", Vector3.one, base * CFrame.new(-72, 15, -64)), Color3.fromRGB(255, 214, 130), 40, 2)
	local pared = base * CFrame.new(-72, 11, -81) -- al fondo, el sol de Ra
	tambor("SolDeRa", pared * CFrame.new(0, 0, 0.4) * DE_FRENTE, 6, 0.8, SOL)
	armar("SolDeRa", pared, { { 0, 6.4, 0.3, 0.8, 5, 0.6, ORO }, { 6.4, 0, 0.3, 5, 0.8, 0.6, ORO }, { -6.4, 0, 0.3, 5, 0.8, 0.6, ORO }, { 4.5, 4.5, 0.3, 0.8, 5, 0.6, ORO, -45 }, { -4.5, 4.5, 0.3, 0.8, 5, 0.6, ORO, 45 } })
	Obra.adorno(caja("HiloDeSol", -56.3, -55.8, 0.1, 0.33, -60.2, -53.8, SOL)) -- la única pista: un hilo de sol que sale por debajo
end
local function fachada()
	caja("Pasillo", -18.2, 18.2, 20, 27, 82.2, 105, PARDA)
	caja("Dintel", -13, 13, 20.2, 31, 104, 111, ARENISCA)
	armar("Cornisa", base, { { 0, 32.2, 107.6, 26, 2.4, 9.4, ORO } })
	solAlado(base * CFrame.new(0, 25.6, 111), 3, 0.62)
	for _, lado in { -1, 1 } do
		caja("Pasillo", lado * 12, lado * 18.4, 0, 19.9, 82.2, 105, PARDA)
		local cf = base * CFrame.new(lado * 22, 0, 108) * gira(-4, 0, 0) -- los pilones se inclinan hacia atrás
		local figura, obelisco = cf * CFrame.new(lado * 4.4, -2.6, 1.4) * gira(0, 90 + lado * 90, 0), base * CFrame.new(lado * 17, 0, 115.4)
		Obra.pieza("Pilon", Vector3.new(19, 40, 8), cf * CFrame.new(0, 19, 0), ARENISCA.color, PIEDRA)
		Obra.cuna("Pilon", Vector3.new(8, 40, 6), cf * CFrame.new(lado * 12.5, 19, 0) * gira(0, -lado * 90, 0), ARENISCA.color, PIEDRA)
		armar("Cornisa", cf, { { 0, 40, 0.4, 22, 3, 10, ARENISCA } })
		armar("Figura", figura, CUERPO, 1.2)
		armar("Figura", figura, FARAON, 1.2)
		armar("Obelisco", obelisco, { { 0, 12, 0, 3.2, 24, 3.2, SOMBRA }, { 0, 13, 0, 0.9, 18, 3.5, ORO } })
		armar("Punta", obelisco * CFrame.new(0, 24.4, 0) * DE_PUNTA, { { 0, 0, 0, 3, 3, 3, SOL } })
		Obra.fuego(tazon(lado * 29, 0, 4, 115.4, FUEGO), FUEGO.color, 7)
	end
end
-- Pirámide escalonada detrás de los acantilados: su punta de oro se ve desde las ruinas y, por la grieta, desde la sala.
local function piramide()
	for i, q in { { 72, 46, 112 }, { 54, 112, 132 }, { 37, 132, 152 }, { 20, 152, 172 } } do -- medio ancho, de dónde a dónde
		caja("Piramide", -34 - q[1], -34 + q[1], q[2], q[3], -186 - q[1], -186 + q[1], if i % 2 == 0 then PARDA else ARENISCA).CastShadow = false
	end
	armar("PuntaDeOro", base * CFrame.new(-34, 177, -186) * DE_PUNTA, { { 0, 0, 0, 25, 25, 25, SOL } })
end

-- `lugar` está en el centro, a ras del piso, y mira hacia el fondo (-Z); se entra por +Z. Devuelve dónde va la piedra del Arco de Ra.
function Escenario.construir(lugar: CFrame): CFrame
	base = lugar
	for _, elemento in { piso, ojoDeHorus, muros, techo, pilares, sarcofagoColosal, chacales, paredes, tesoro, arena, camaraSecreta, fachada, piramide } do
		elemento()
	end
	Obra.marca("EntradaTumba", base * CFrame.new(0, 1, 100))
	return base * CFrame.new(-72, 0, -70)
end

return Escenario
