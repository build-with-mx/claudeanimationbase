--!strict
-- Escenario del Faraón Maldito: su sala funeraria, enterrada en la arena. Es el único lugar con techo:
-- pilares tallados, montañas de oro, arena que cae y, al fondo, un sarcófago colosal que se está abriendo.
-- Aquí van los bloques que chocan, la luz y el fuego; cada pantalla los cubre con el modelo «Tumba» (ver client/Salas). Si ese modelo no llega,
-- se ven estos bloques: la misma sala, más sencilla.
local Obra = require(script.Parent.Obra)
local Escenario = {}
local base = CFrame.new()
local azar = Random.new(1922) -- el año en que se abrió la tumba de Tutankamón; siempre sale el mismo lugar
local UNO = Vector3.one

-- Cada pintura junta color, material y si se pone verde con la furia del Faraón.
type Pintura = { color: Color3, material: Enum.Material, furia: boolean? }
local function pinta(r: number, g: number, b: number, material: Enum.Material, furia: boolean?): Pintura
	return { color = Color3.fromRGB(r, g, b), material = material, furia = furia }
end
local PIEDRA, PIZARRA, MARMOL, NEON = Enum.Material.Sandstone, Enum.Material.Slate, Enum.Material.Marble, Enum.Material.Neon
local PARDA, ARENISCA, TERRACOTA = pinta(134, 110, 86, PIEDRA), pinta(186, 150, 104, PIEDRA), pinta(150, 70, 46, PIEDRA)
local SOMBRA, NEGRA, LAPIS, TURQUESA = pinta(58, 52, 58, PIZARRA), pinta(68, 66, 88, PIZARRA), pinta(34, 64, 156, MARMOL), pinta(44, 148, 144, MARMOL)
local ORO, CARA, SOL = pinta(244, 184, 70, PIEDRA), pinta(255, 214, 120, PIEDRA), pinta(255, 206, 96, NEON)
local MADERA, ARENA, NOCHE = pinta(112, 62, 36, Enum.Material.Wood), pinta(214, 174, 112, Enum.Material.Sand), pinta(40, 56, 122, PIEDRA)
local TRAZO, BRASA, FUEGO, MALDITO = pinta(255, 206, 96, PIEDRA, true), pinta(255, 206, 96, NEON, true), pinta(255, 142, 48, NEON, true), pinta(44, 200, 88, NEON, true)
local function gira(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local DE_FRENTE, DE_PUNTA, VUELTA = gira(90, 0, 0), gira(0, 0, 45) * gira(35, 0, 0), gira(0, 180, 0) -- un disco de cara a +Z; un cubo parado en su esquina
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
-- Adornos en las medidas de `cf`: { x, y, z, ancho, alto, fondo, pintura, inclinación }. Devuelve el último.
local function armar(nombre: string, cf: CFrame, lista: { { any } }): Part
	local ultimo = nil :: Part?
	for _, q in lista do
		ultimo = terminar(Obra.adorno(Obra.pieza(nombre, Vector3.new(q[4], q[5], q[6]), cf * CFrame.new(q[1], q[2], q[3]) * gira(0, 0, q[8] or 0), q[7].color, q[7].material)), q[7])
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

local function piso()
	caja("Suelo", -82, 82, -4, 0.03, -81, 80, SOMBRA)
	Obra.traje("PisoTumba", base, UNO, nil, function()
		caja("Camino", -8.5, 8.5, -0.2, 0.118, -61, 110, ORO) -- camino procesional, de la entrada al altar (0.08 mide el de la selva, que se mete debajo)
		caja("Camino", -7.4, 7.4, -0.2, 0.155, -60.9, 109.9, LAPIS)
		caja("Ovalo", -11, 11, -0.2, 0.192, -16, 16, ORO) -- en medio, un cartucho con el ojo que todo lo ve: ahí escribían el nombre del rey
		caja("Ovalo", -11, 11, -0.2, 0.229, -15, 15, LAPIS)
		for _, lado in { -1, 1 } do
			tambor("Ovalo", base * CFrame.new(lado * 11, -0.008, 0), 32, 0.4, ORO)
			tambor("Ovalo", base * CFrame.new(lado * 11, 0.029, 0), 30, 0.4, LAPIS)
			for i, q in { { -77.9, -26 }, { -25.6, 26.6 }, { 27, 78.9 } } do
				local p = caja("Losa", lado * 8.8, lado * 57.9, -0.4, 0.13, q[1], q[2], ARENISCA)
				p.Color = Obra.oscuro(ARENISCA.color, 0.2 + i % 2 * 0.08)
			end
		end
		tambor("Ojo", base * CFrame.new(-2.6, 0.216, -1.2), 7.4, 0.1, TRAZO)
	end)
end

local function muros()
	caja("MuroFondo", -62, 62, 0, 58, -81, -78, PARDA)
	caja("Muro", 58, 62, 0, 44.1, -80.6, 82, PARDA)
	caja("Muro", -62, -58, 0, 44.1, -80.6, -61, PARDA)
	caja("Muro", -62, -58, 11, 44.1, -61, -53, PARDA) -- debajo queda el hueco de la puerta que no es de piedra
	caja("Muro", -62, -58, 0, 44.1, -53, 82, PARDA)
	caja("Muro", -12, 12, 19, 46, 79, 82.1, PARDA)
	for _, lado in { -1, 1 } do
		caja("Muro", lado * 12, lado * 61.8, 0, 46, 79, 82.1, PARDA)
		caja("Muro", lado * 58, lado * 61.9, 44.1, 58, -80.6, -43, PARDA)
		caja("Arquitrabe", lado * 29, lado * 35, 38, 43.9, -43.6, 79, PARDA)
		-- los relieves, las pilastras y las puertas salen de la pared: sin esto, quien se le pega queda metido en ellos
		cerca(if lado < 0 then -58 else 56.6, if lado < 0 then -56.6 else 58, -53, 79)
		cerca(if lado < 0 then -58 else 12, if lado < 0 then -12 else 58, 77.6, 79)
	end
	cerca(56.6, 58, -61.4, -53) -- del otro lado está el hueco del cuarto secreto
	Obra.traje("FrenteTumba", base, UNO, nil, function()
		armar("Friso", base * CFrame.new(0, 0, 79), { { 0, 33, 0, 115.6, 4, 1.2, LAPIS }, { 0, 30.4, 0, 115.6, 1.2, 1.8, ORO } })
	end)
end
-- Puertas pintadas y sarcófagos de pie. Ninguna puerta estorba el paso: así la que está hueca no se delata.
local function paredes()
	for _, lado in { -1, 1 } do
		local pared = base * CFrame.new(lado * 58, 0, 0) * gira(0, -lado * 90, 0)
		Obra.traje("ParedTumba", base, Vector3.new(lado, 1, 1), nil, function()
			armar("Friso", base * CFrame.new(lado * 58, 0, 0.5), { { 0, 33, 0, 1.2, 4, 157, LAPIS }, { 0, 30.4, 0, 1.8, 1.2, 157, ORO } })
			for i, z in { 47, 13, -21, -57 } do
				armar("Puerta", pared * CFrame.new(lado * z, 0, 0), { { 0, 8.2, 0.25, 13.4, 16.4, 0.9, ORO }, { 0, 7, 0.45, 10.6, 14, 1.1, if i % 2 == 0 then LAPIS else TERRACOTA } })
			end
			for _, z in { 30, -39 } do
				local cf = pared * CFrame.new(lado * z, 0, 0)
				Obra.pieza("Sarcofago", Vector3.new(5.4, 14.4, 3.2), cf * CFrame.new(0, 7.2, 1.6), ORO.color, PIEDRA) -- liso hasta los hombros: no hay dónde treparse
				armar("Sarcofago", cf, { { 0, 16.6, 1.7, 5, 4.6, 3.2, LAPIS }, { 0, 16.8, 2.4, 2.8, 4, 3.4, CARA } })
			end
		end)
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
	Obra.traje("CieloTumba", base, UNO, nil, function() -- pintado de noche, como en las tumbas de verdad
		caja("CieloPintado", -58, 58, 57.6, 58.2, -78, -44.2, NOCHE)
		caja("CieloPintado", -58, -30, 43.7, 44.2, -42.2, 79, NOCHE) -- junto a la grieta la pintura ya se cayó
		caja("CieloPintado", 8, 58, 43.7, 44.2, -42.2, 79, NOCHE)
	end)
	for _, r in { { -23, 29, 9 }, { -22, 8, 11 }, { -18, -13, 7 } } do
		velo("RayoDeSol", Vector3.new(r[1], 47, r[2]), Vector3.new(r[1] + 15, 0.4, r[2] + 7), r[3], Color3.fromRGB(255, 212, 140), 1, 0.05, 0.86, 0.97)
	end
	local polvo = Obra.vacio("Polvo", Vector3.new(24, 24, 60), base * CFrame.new(-8, 20, 10))
	Obra.luz(polvo, Color3.fromRGB(255, 222, 168), 60, 1.6)
	Obra.nube(polvo, { color = Color3.fromRGB(255, 232, 180), tamano = 0.35, vida = 7, rapidez = 1, porSegundo = 10, clara = 0.35, brilla = 0.8, abre = 180, cae = -0.2 })
end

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
			local x = lado * 32
			Obra.traje("PilarTumba", base * CFrame.new(x, 0, z), Vector3.new(lado, 1 - i % 2, 1), nil, function()
				caja("Base", x - 3.7, x + 3.7, 0, 3, z - 3.7, z + 7.6, PARDA)
				caja("Pilar", x - 2.5, x + 2.5, 3, 38, z - 2.5, z + 2.5, SOMBRA)
				armar("Capitel", base * CFrame.new(x, 0, z), { { 0, 36.4, 0, 7.4, 3, 7.4, ORO }, { 0, 26, 0, 5.4, 2, 5.4, ORO }, { 0, 5, 0, 5.8, 2, 5.8, LAPIS } })
				Obra.fuego(tazon(x, 3, 4.6, z + 5, FUEGO), FUEGO.color, 7)
			end)
			cerca(x - 3.7, x + 3.7, z - 3.7, z + 7.6)
		end
	end
end

-- El sarcófago del Faraón, de pie en lo alto de una escalinata, bajo un sol con alas. La tapa se corrió y sale luz maldita.
local function sarcofagoColosal()
	Obra.traje("AltarTumba", base, UNO, nil, function()
		for i = 0, 3 do
			caja("Escalon", -15.6 + i * 1.1, 15.6 - i * 1.1, 0, 1 + i, -78, -62.6 - i * 1.7, ARENISCA)
		end
		armar("Marco", base, { { 0, 46.5, -77.6, 74, 14, 1.4, LAPIS }, { 20, 48.5, -76.6, 28, 3, 1.2, ORO, 7 }, { -20, 48.5, -76.6, 28, 3, 1.2, ORO, -7 }, { 20, 45, -76.8, 26, 5, 1, TURQUESA, 9 }, { -20, 45, -76.8, 26, 5, 1, TURQUESA, -9 } })
		tambor("Sol", base * CFrame.new(0, 46.5, -75.7) * DE_FRENTE, 10.4, 1.4, ORO)
		tambor("Sol", base * CFrame.new(0, 46.5, -75.3) * DE_FRENTE, 8.4, 1.4, BRASA)
		local cf = base * CFrame.new(0.6, 4, -74)
		armar("Caja", cf, { { 0, 17.5, -1.6, 17, 35, 4, SOMBRA } })
		local dentro = armar("LuzMaldita", cf, { { 0, 16.6, 0.7, 14, 32, 0.6, MALDITO } })
		Obra.luz(dentro, MALDITO.color, 50, 2.2)
		Obra.nube(dentro, { color = MALDITO.color, color2 = Color3.fromRGB(30, 100, 60), tamano = 3, tamano2 = 6, vida = 4, rapidez = 3, porSegundo = 8, clara = 0.75, brilla = 0.6, abre = 60 })
		armar("Tapa", cf * CFrame.new(-1.6, 0, 3.4) * gira(0, -8, 3), { { 0, 11, 0, 11.4, 18, 4.6, LAPIS }, { 0, 20, 0, 15, 6, 5, ORO }, { 0, 28.4, 0.6, 11.4, 11, 6, LAPIS }, { 0, 27.8, 4, 6, 7.4, 2, CARA }, -- cuerpo, hombros, tocado y cara
			{ 1.5, 29, 5, 1.8, 0.7, 0.3, MALDITO }, { -1.5, 29, 5, 1.8, 0.7, 0.3, MALDITO } })
	end)
	Obra.luz(terminar(Obra.vacio("LuzDelAltar", UNO, base * CFrame.new(0, 32, -56)), BRASA), Color3.fromRGB(255, 200, 120), 58, 1.8)
	Obra.traje("SelloTumba", base, UNO, nil, function()
		Obra.adorno(caja("Sello", -57.6, 57.6, 0.1, 0.32, -61.3, -60.7, MALDITO)) -- la maldición no deja pasar de esta raya
	end)
	cerca(-58, 58, -62.4, -61.4)
end
-- Anubis sentado en la penumbra, uno por lado, mirando de reojo hacia el centro y con fuego verde a sus pies.
local function chacales()
	for _, lado in { -1, 1 } do
		local cf = base * CFrame.new(lado * 24.5, 0, -72) * gira(0, -lado * 12, 0)
		Obra.traje("AnubisT", cf * VUELTA, UNO, nil, function()
			armar("Chacal", cf, { { 0, 3, -0.5, 13, 6, 11, SOMBRA }, { 0, 13, -1, 8, 14, 7, NEGRA }, { 0, 21, -1.2, 10, 2, 6.4, ORO }, { 0, 25.4, 0.6, 5, 7, 7, NEGRA }, { 1.6, 31, -0.8, 1.4, 5, 1.8, NEGRA }, { -1.6, 31, -0.8, 1.4, 5, 1.8, NEGRA }, { 0, 25.6, 4.2, 4, 0.7, 0.4, BRASA } })
		end)
		Obra.traje("CuencoT", base * CFrame.new(lado * 18, 0, -64.6), UNO, nil, function()
			Obra.nube(tazon(lado * 18, 0, 2, -64.6, MALDITO), { color = MALDITO.color, color2 = Color3.fromRGB(20, 120, 60), tamano = 3.4, tamano2 = 0.8, vida = 1, rapidez = 6, porSegundo = 10, clara = 0.2, brilla = 1, abre = 10, cae = 3, dibujo = "LlamaTinte" })
		end)
	end
end

-- Montones de oro, cofres abiertos y los vasos del rey. Nadie se sube: ver las cercas de `arena`.
local function tesoro()
	for _, lado in { -1, 1 } do
		local grande, chico = base * CFrame.new(lado * 45, 0, -72.6), base * CFrame.new(lado * 54.8, 0, 30) * gira(0, lado * 90, 0) -- dan la espalda a su pared
		Obra.traje("MontonA", grande * VUELTA, Vector3.new(1, 1, 0.9), nil, function()
			armar("Oro", grande, { { 0, 1.5, 2, 22, 3, 14, ORO }, { 0, 4.5, 0.6, 15, 3, 10, CARA }, { 0, 7.5, -1, 8, 3, 6, ORO } })
		end)
		Obra.traje("MontonB", chico, Vector3.new(1, 1, 0.8), nil, function()
			armar("Oro", chico, { { 0, 1.2, -1, 16, 2.4, 9, ORO }, { 0, 3.6, 0.2, 10, 2.4, 6, CARA }, { 0, 6, 1, 5, 2.4, 4, ORO } })
		end)
	end
	for _, cf in { base * CFrame.new(52, 0.13, -3) * gira(0, 100, 0), base * CFrame.new(-34, 0.13, -65) * gira(0, 194, 0) } do
		Obra.traje("CofreT", cf, UNO, nil, function()
			armar("Cofre", cf * CFrame.new(0, 4, 2.4) * gira(70, 0, 0), { { 0, 0.7, -2.4, 7.6, 1.6, 4.8, MADERA } })
			local monedas = armar("Cofre", cf, { { 0, 2, 0, 7.6, 4, 4.8, MADERA }, { 0, 4, 0, 6.6, 1.2, 3.8, CARA } })
			Obra.nube(monedas, { color = CARA.color, tamano = 1.6, tamano2 = 0.2, vida = 1.6, rapidez = 3, porSegundo = 5, brilla = 1, abre = 180, dibujo = "Chispa" })
		end)
	end
	for _, cf in { base * CFrame.new(-55, 0.13, -28) * gira(0, -90, 0), base * CFrame.new(48, 0.13, 76) } do
		Obra.traje("VasosT", cf, UNO * 0.85, nil, function()
			armar("Vaso", cf, { { -2.4, 2.4, 0.4, 2.8, 4.8, 2.8, CARA }, { 0.6, 2.4, 0, 2.8, 4.8, 2.8, TERRACOTA }, { 3.4, 2.4, 0.4, 2.8, 4.8, 2.8, TURQUESA } })
		end)
	end
	cerca(-58, -53.2, -31.6, -23.8)
	cerca(44.6, 52.4, 73.8, 79)
	cerca(49, 58, -7, 1.2) -- el cofre
end
-- Arena que se cuela por el techo y se amontona.
local function arena()
	for _, q in { { -54, -4, 44, 2 }, { 54, 64, 44, 2 }, { -46, -73, 58, 10 } } do -- x, z, de dónde cae y hasta dónde
		local chorro = velo("ArenaQueCae", Vector3.new(q[1], q[3], q[2]), Vector3.new(q[1], q[4], q[2]), 2.8, Color3.fromRGB(186, 142, 84), 0.3, 1.6, 0.25, 0.5)
		Obra.nube(chorro, { color = ARENA.color, tamano = 1.2, tamano2 = 5, vida = 2.4, rapidez = 1, porSegundo = 6, clara = 0.6, abre = 180, cae = -15 })
	end
	for _, cf in { base * CFrame.new(-55, 0, -4) * gira(0, -90, 0), base * CFrame.new(55, 0, 64) * gira(0, 90, 0), base * CFrame.new(-53, 0, 76) } do -- dunas, de espaldas a la pared
		Obra.traje("DunaT", cf, UNO, nil, function()
			armar("Duna", cf, { { 0, 0.6, -2.4, 13, 1.2, 8, ARENA }, { 0, 1.8, -1, 8, 1.2, 5, ARENA } })
		end)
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
	Obra.luz(Obra.vacio("LuzDeRa", UNO, base * CFrame.new(-72, 15, -64)), Color3.fromRGB(255, 214, 130), 40, 2)
	Obra.traje("CamaraTumba", base, UNO, nil, function() -- al fondo, el sol de Ra
		tambor("SolDeRa", base * CFrame.new(-72, 11, -80.6) * DE_FRENTE, 6, 0.8, SOL)
		armar("SolDeRa", base * CFrame.new(-72, 11, -81), { { 6, 1, 0.3, 7, 1.6, 0.6, ORO, 9 }, { -6, 1, 0.3, 7, 1.6, 0.6, ORO, -9 } })
	end)
	Obra.adorno(caja("HiloDeSol", -56.3, -55.8, 0.1, 0.33, -60.2, -53.8, SOL)) -- la única pista: un hilo de sol que sale por debajo
end
local function fachada()
	caja("Pasillo", -18.2, 18.2, 20, 27, 82.2, 105, PARDA)
	Obra.traje("PasilloTumba", base, UNO, nil, function()
		armar("Banda", base * CFrame.new(0, 16, 93.6), { { -12, 0, 0, 0.5, 1.4, 22.6, LAPIS }, { 12, 0, 0, 0.5, 1.4, 22.6, LAPIS } })
	end)
	Obra.traje("PortalT", base * CFrame.new(0, 0, 108) * VUELTA, UNO, nil, function()
		caja("Dintel", -13, 13, 20.2, 31, 104, 111, ARENISCA)
		armar("Cornisa", base, { { 0, 32.2, 107.6, 26, 2.4, 9.4, ORO } })
	end)
	-- La fachada mira al oriente y toda la tarde le cae la sombra de los riscos: esta luz es para que se vea pintada desde el camino.
	Obra.luz(Obra.vacio("LuzDeLaPuerta", UNO, base * CFrame.new(0, 17, 131)), Color3.fromRGB(255, 212, 150), 60, 3.4)
	local sol = base * CFrame.new(0, 25.6, 112)
	Obra.traje("SolChico", sol * VUELTA, UNO, nil, function()
		tambor("Sol", sol * CFrame.new(0, 0, 0.6) * DE_FRENTE, 5, 1, BRASA)
		armar("Ala", sol, { { 6, 0.6, 0.4, 8, 2, 0.8, ORO, 9 }, { -6, 0.6, 0.4, 8, 2, 0.8, ORO, -9 } })
	end)
	for _, lado in { -1, 1 } do
		caja("Pasillo", lado * 12, lado * 18.4, 0, 19.9, 82.2, 105, PARDA)
		local cf, obelisco = base * CFrame.new(lado * 22, 0, 108), base * CFrame.new(lado * 17, 0, 115.4)
		Obra.traje(if lado > 0 then "PilonT" else "PilonTB", cf * VUELTA, UNO, nil, function()
			Obra.pieza("Pilon", Vector3.new(19, 40, 8), cf * CFrame.new(0, 19, 0), ARENISCA.color, PIEDRA)
			Obra.cuna("Pilon", Vector3.new(8, 40, 6), cf * CFrame.new(lado * 12.5, 19, 0) * gira(0, -lado * 90, 0), ARENISCA.color, PIEDRA)
			armar("Cornisa", cf, { { 0, 40.6, 0.4, 22, 3, 10, LAPIS }, { 0, 5, 0.2, 19.2, 1.4, 8.2, TERRACOTA } })
		end)
		Obra.traje("ObeliscoT", obelisco, UNO, nil, function()
			armar("Obelisco", obelisco, { { 0, 12, 0, 3.2, 24, 3.2, SOMBRA } })
			armar("Punta", obelisco * CFrame.new(0, 24.4, 0) * DE_PUNTA, { { 0, 0, 0, 3, 3, 3, SOL } })
		end)
		Obra.traje("PebeteroT", base * CFrame.new(lado * 29, 0, 115.4), UNO, nil, function()
			Obra.fuego(tazon(lado * 29, 0, 4, 115.4, FUEGO), FUEGO.color, 7)
		end)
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
	for _, elemento in { piso, muros, paredes, techo, pilares, sarcofagoColosal, chacales, tesoro, arena, camaraSecreta, fachada, piramide } do
		elemento()
	end
	Obra.marca("EntradaTumba", base * CFrame.new(0, 1, 100))
	return base * CFrame.new(-72, 0, -70)
end

return Escenario
