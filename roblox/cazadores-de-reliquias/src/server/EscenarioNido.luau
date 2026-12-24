--!strict
-- Escenario del Fénix: el Nido de Ceniza, la boca de un volcán dormido. Paredes de roca en prismas con vetas de magma, un nido hecho
-- con cañones de pluma quemados y, en la orilla, columnas altas con braseros. Las seis de en medio son bajas: él les pasa por encima
-- volando, y a ti te tapan de las plumas que lanza… hasta que renace y las tira. Queda lejísimos de todo: se llega tocando la Pluma
-- Eterna, una suya que cayó en las ruinas y nunca se apagó (Viajes). Medidas del propio escenario: +Z es por donde llegas, -Z el nido.
local Obra = require(script.Parent.Obra)
local pieza, adorno, vacio = Obra.pieza, Obra.adorno, Obra.vacio
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local UNO = Vector3.one
local JEFE = "JefeFenix"
local ROCA, HONDA, CENIZA, ORO = rgb(74, 70, 82), rgb(26, 23, 31), rgb(128, 122, 126), rgb(176, 130, 58)
local LOSAS = { rgb(70, 67, 78), rgb(62, 60, 70), rgb(78, 74, 86) } -- basalto, en tres tonos
local FUEGO, LLAMA = rgb(255, 106, 20), rgb(255, 211, 74)
local AZUL = rgb(143, 233, 255) -- cuando renace, todo su fuego se vuelve así

local Escenario = {}

local MURO = 74.5 -- del centro a la mitad de la pared
local CELDA = 14 -- lado de cada losa
local PISO = -0.25 -- las piezas del piso sobresalen un cuarto de stud: así quedan parejas
local base, azar = CFrame.new(), Random.new(25)

local function C(x: number, y: number, z: number, giro: number?): CFrame
	return base * CFrame.new(x, y, z) * CFrame.Angles(0, rad(giro or 0), 0)
end
-- A `r` del centro, en el ángulo `a` (0 = por donde llegas), viendo hacia adentro.
local function aro(a: number, r: number, y: number?): CFrame
	return C(math.sin(rad(a)) * r, y or 0, math.cos(rad(a)) * r, a)
end
local function lumbre(p: BasePart, donde: Vector3, color: Color3, rango: number, brillo: number)
	local a = Instance.new("Attachment")
	a.Position = donde
	a.Parent = p
	Obra.luz(a, color, rango, brillo)
end

-- ===== Piso ===== : basalto con las juntas apagadas; sólo en la orilla queda fuego entre las losas, porque en medio se leen los
-- avisos de sus golpes. Al centro, su sello.
local function piso()
	pieza("Cimiento", V(160, 8, 160), C(0, -4.62, 0), HONDA, M.Basalt)
	for i = -5, 4 do
		for k = -5, 4 do
			local x, z = (i + 0.5) * CELDA, (k + 0.5) * CELDA
			local cerca = Vector2.new(math.abs(x) - CELDA / 2, math.abs(z) - CELDA / 2).Magnitude -- su esquina de adentro
			if cerca < 1 or cerca > 69 then
				continue
			end
			local cf = C(x, PISO, z, azar:NextInteger(0, 3) * 90)
			local viva = x * x + z * z > 54 * 54
			Obra.traje(if viva then "LosaNViva" else "LosaN", cf, UNO, nil, function()
				local p = pieza("Losa", V(13.8, 0.5, 13.8), cf, LOSAS[azar:NextInteger(1, 3)], M.Basalt)
				if viva then
					Obra.furia(p, JEFE, AZUL)
				end
			end)
		end
	end
	local sello = C(0, PISO, 0, 180) -- el ave del sello mira a quien llega
	Obra.traje("SelloFenix", sello, UNO, nil, function()
		local aro4 = { V(28, 0.5, 5), V(18, 0.5, 5) }
		for _, d in { { 0, -11.5, 0, 1 }, { 0, 11.5, 0, 1 }, { -11.5, 0, 90, 2 }, { 11.5, 0, 90, 2 } } do
			pieza("Losa", aro4[d[4]], sello * CFrame.new(d[1], 0, d[2]) * CFrame.Angles(0, rad(d[3]), 0), ORO, M.CorrodedMetal)
		end
		pieza("Losa", V(18, 0.5, 18), sello, LOSAS[2], M.Basalt)
	end)
	for _, d in { { 34, 57, 20 }, { 80, 62, -35 }, { 126, 52, 40 }, { 234, 53, -30 }, { 281, 62, 25 }, { 322, 56, -15 }, { 172, 45, 80 } } do
		local cf = aro(d[1], d[2], 0.06) * CFrame.Angles(0, rad(d[3]), 0)
		Obra.traje("Grieta", cf, UNO, nil, function()
			local p = adorno(pieza("Grieta", V(13, 0.16, 1.4), cf, FUEGO, M.Neon))
			p.CastShadow = false
			Obra.furia(p, JEFE, AZUL)
		end)
	end
end

-- ===== La pared del cráter ===== : doce paños; en uno de cada dos hay una pluma suya hecha piedra.
local function pared()
	for i = 0, 11 do
		local cf = aro(i * 30, MURO)
		Obra.traje(if i % 2 == 0 then "CraterA" else "CraterB", cf, UNO, nil, function()
			local p = pieza("Pared", V(41, 46, 8.6), cf * CFrame.new(0, 23, 0), ROCA, M.Basalt)
			if i % 2 == 1 and i ~= 5 and i ~= 7 then
				lumbre(p, V(0, -8, -8), FUEGO, 30, 1.3)
				Obra.furia(p, JEFE, AZUL)
			end
		end)
		local limite = vacio("Limite", V(42, 48, 3), aro(i * 30, 72, 70)) -- nadie se asoma por arriba
		limite.CanCollide, limite.CanQuery = true, true
	end
	for _, a in { 60, 120, 240, 300 } do -- magma que escurre por la roca
		local cf = aro(a, MURO) * CFrame.new(-1, 0, -0.5) -- corre por el canal del paño
		Obra.traje("Colada", cf, UNO, nil, function()
			local p = adorno(pieza("Colada", V(6.6, 40, 2), cf * CFrame.new(0, 20, -3.9), FUEGO, M.Neon))
			p.CastShadow = false
			lumbre(p, V(0, -13, -4), FUEGO, 40, 2.1)
			Obra.furia(p, JEFE, AZUL)
			Obra.hierve(p)
		end)
		local pie = vacio("Salpica", V(6, 1, 3), cf * CFrame.new(0, 1.2, -3.4))
		Obra.nube(pie, { color = LLAMA, color2 = FUEGO, tamano = 0.55, tamano2 = 0.2, vida = 1, rapidez = 11, porSegundo = 9, clara = 0, brilla = 1, cae = -26, abre = 40, dibujo = "Rombo" })
	end
end

-- ===== Columnas =====
-- Prismas de roca que se parecen a la pieza: el ancho parejo es el que choca.
local function columna(que: string, cf: CFrame, alto: number): BasePart
	local tronco: BasePart
	Obra.traje(que, cf, UNO, nil, function()
		tronco = pieza("Columna", V(10.4, alto, 10.4), cf * CFrame.new(0, alto / 2, 0), ROCA, M.Basalt)
		adorno(pieza("Aro", V(11, 2.6, 11), cf * CFrame.new(0, alto * 0.55, 0), ORO, M.CorrodedMetal))
	end)
	return tronco
end
local ALTAS = { 22, 67, 112, 150, 210, 248, 293, 338 }
local function columnas()
	for i = 0, 5 do -- a la medida de quien se esconde. Cuando renace, las tira (Enemigos las quita y las regresa)
		Obra.suya(columna("ColumnaNRota", aro(30 + i * 60, 36) * CFrame.Angles(0, rad(azar:NextInteger(0, 3) * 90), 0), 10.6), JEFE)
	end
	for _, a in ALTAS do
		local cf = aro(a, 61.5)
		columna("ColumnaN", cf, 17)
		local brasero = vacio("Brasero", V(5, 1, 5), cf * CFrame.new(0, 19, 0))
		Obra.luz(brasero, FUEGO, 38, 1.9)
		Obra.fuego(brasero, FUEGO, 7)
		Obra.furia(brasero, JEFE, AZUL)
	end
end

-- ===== El nido y lo que quedó de otros =====
local function nido()
	local cf = aro(180, 61)
	Obra.traje("NidoGrande", cf, UNO, nil, function()
		pieza("Nido", V(38, 1.6, 13.5), cf * CFrame.new(0, 0.8, -0.5), CENIZA, M.Sand) -- la cama, en dos escalones
		pieza("Nido", V(34, 3.4, 8), cf * CFrame.new(0, 1.7, 3), CENIZA, M.Sand)
		pieza("Nido", V(26, 10, 3.4), cf * CFrame.new(0, 5, 8.2), HONDA, M.WoodPlanks)
		for _, l in { -1, 1 } do
			pieza("Nido", V(10.5, 12, 11), cf * CFrame.new(17.6 * l, 6, 4.4), HONDA, M.WoodPlanks)
			pieza("Nido", V(5, 5, 6), cf * CFrame.new(20.4 * l, 2.5, -4), HONDA, M.WoodPlanks)
			pieza("Nido", V(11, 3.6, 2.8), cf * CFrame.new(17.5 * l, 1.8, -8), HONDA, M.WoodPlanks)
		end
		local huevo = pieza("Huevo", V(5.6, 8.6, 5.6), cf * CFrame.new(-3.75, 4.9, -0.5), FUEGO, M.Neon)
		Obra.furia(huevo, JEFE, AZUL)
		lumbre(huevo, V(4, 1, -4), FUEGO, 40, 2)
		pieza("Huevo", V(4.4, 6.6, 4.4), cf * CFrame.new(6.5, 4, -3), ROCA, M.Rock)
	end)
	for _, d in { { 90, 63, 160 }, { 270, 63, 200 }, { 131, 64, 150 }, { 229, 64, 215 }, { 8, 66, 190 } } do -- plumas hechas piedra
		local p = aro(d[1], d[2]) * CFrame.Angles(0, rad(d[3]), 0)
		Obra.traje("PlumaPetrea", p, UNO, nil, function()
			pieza("PlumaPetrea", V(3.4, 27, 1), p * CFrame.new(0.7, 13.6, 0) * CFrame.Angles(0, 0, rad(-13)), CENIZA, M.Slate)
		end)
	end
	for _, d in { { 45, 61, 10 }, { 315, 61, -15 }, { 100, 63, 60 }, { 260, 63, -50 }, { 139, 57, 35 }, { 221, 57, -20 } } do -- dunas de ceniza
		local p = aro(d[1], d[2]) * CFrame.Angles(0, rad(d[3]), 0)
		Obra.traje("MontonCeniza", p, UNO, nil, function()
			pieza("Ceniza", V(15, 2, 10), p * CFrame.new(0, 1, 0), CENIZA, M.Sand)
			pieza("Ceniza", V(9.5, 4, 6.5), p * CFrame.new(0, 2, 0), CENIZA, M.Sand)
		end)
	end
	for _, d in { { 80, 61, 20 }, { 280, 60, -25 }, { 53, 65, 70 } } do
		local p = aro(d[1], d[2]) * CFrame.Angles(0, rad(d[3]), 0)
		Obra.traje("HuevoFosil", p, UNO, nil, function()
			pieza("HuevoFosil", V(5.6, 8, 5.6), p * CFrame.new(0, 4, 0), ROCA, M.Rock)
		end)
	end
end

-- Ceniza que cae la pone cada pantalla (client/Paisaje); de las grietas suben brasas.
local function aire()
	local brasas = vacio("Brasas", V(120, 1, 120), C(0, 1, 0))
	Obra.nube(brasas, { color = LLAMA, color2 = FUEGO, tamano = 0.36, tamano2 = 0.2, vida = 8, rapidez = 6, porSegundo = 14, clara = 0.05, brilla = 1, cae = 0.6, abre = 16, dibujo = "Rombo" })
	Obra.furia(brasas, JEFE, AZUL)
end

-- La pluma que arde, en su anillo de roca reventada. Es la misma en las ruinas (entera) que adentro (más chica).
local function pluma(cf: CFrame, escala: number): BasePart
	local ardiente: BasePart
	Obra.traje("PlumaEterna", cf * CFrame.Angles(0, rad(180), 0), UNO * escala, nil, function()
		ardiente = pieza("PlumaEterna", V(5, 19, 1.2) * escala, cf * CFrame.new(0.3 * escala, 11.5 * escala, -1.3 * escala) * CFrame.Angles(rad(-5), 0, rad(-7)), FUEGO, M.Neon)
		for _, a in { 60, 100, 140, 180, 220, 260, 300 } do -- abierto hacia -Z: por ahí se entra
			local r = cf * CFrame.Angles(0, rad(a), 0) * CFrame.new(0, 2 * escala, -6 * escala)
			pieza("Anillo", V(4.2, 4.6, 2.2) * escala, r * CFrame.Angles(rad(-18), 0, 0), ROCA, M.Basalt)
		end
	end)
	local lumbrera = vacio("Llama", V(3, 9, 3) * escala, cf * CFrame.new(0, 14 * escala, 0))
	Obra.luz(lumbrera, FUEGO, 44 * escala, 2.2)
	Obra.nube(lumbrera, { color = LLAMA, color2 = FUEGO, tamano = 0.6, tamano2 = 0.2, vida = 1.8, rapidez = 7, porSegundo = 12, clara = 0, brilla = 1, cae = 5, abre = 34, dibujo = "Rombo" })
	return ardiente
end

function Escenario.construir(cf: CFrame): Obra.Adentro
	base = cf
	piso()
	pared()
	columnas()
	nido()
	aire()
	pluma(C(0, 0, 61), 0.6)
	local salida = vacio("SalidaNido", V(9, 8, 9), C(0, 4, 59))
	local llegada = C(0, 4.6, 47)
	salida:SetAttribute("Llegada", llegada.Position) -- aquí no se llega caminando: desde este punto se revisan sus caminos (pruebas/nube/rutas)
	return { sale = salida, llegada = llegada }
end

-- En las ruinas. Ve hacia -Z: por ahí se entra al anillo.
function Escenario.entrada(cf: CFrame): Obra.Afuera
	pluma(cf, 1)
	Obra.marca("EntradaNido", cf)
	return { entra = vacio("SubidaNido", V(12, 8, 12), cf * CFrame.new(0, 4, 0)), vuelta = cf * CFrame.new(0, 4.6, -13) }
end

return Escenario
