--!strict
-- Escenario del Dragón de Jade: la Cima del Dragón Dormido, el patio de un templo en la punta de una montaña, de noche y por encima de
-- las nubes. Muros bajos por donde se ven otros picos, un pabellón en cada esquina y, al fondo, una puerta redonda con la luna detrás.
-- Tiene cuatro campanas: si le pegas a una, su toque lo aturde (server/Jefes/JefeDragon).
-- Queda lejísimos de todo: se llega tocando la campana de un campanario que se comió la selva (Viajes).
-- Medidas del propio escenario: +Z es por donde llegas, -Z la puerta de la luna.
local Obra = require(script.Parent.Obra)
local pieza, adorno, vacio = Obra.pieza, Obra.adorno, Obra.vacio
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local UNO = Vector3.one
local JEFE = "JefeDragon"
local PIEDRA, CAL, LACA, TEJA = rgb(122, 138, 128), rgb(214, 204, 182), rgb(150, 54, 42), rgb(96, 156, 128)
local BRONCE, HOJA, ROCA, NUBE = rgb(122, 166, 142), rgb(214, 84, 44), rgb(92, 104, 132), rgb(170, 172, 224)
local LOSAS = { rgb(120, 140, 131), rgb(110, 130, 122), rgb(131, 150, 140) } -- pizarra verdosa, en tres tonos
local AMBAR, CLARA = rgb(255, 179, 71), rgb(255, 240, 200)
local VIOLETA = rgb(180, 92, 255) -- cuando se enfurece, todos sus faroles se vuelven así

local Escenario = {}

local MURO = 82 -- del centro al eje de los muros
local CELDA = 16 -- lado de cada losa
local PISO = -0.25 -- las piezas del piso sobresalen un cuarto de stud: así quedan parejas
local base, azar = CFrame.new(), Random.new(36)

local function C(x: number, y: number, z: number, giro: number?): CFrame
	return base * CFrame.new(x, y, z) * CFrame.Angles(0, rad(giro or 0), 0)
end
-- A `r` del centro, en el ángulo `a` (0 = por donde llegas), viendo hacia adentro.
local function aro(a: number, r: number, y: number?): CFrame
	return C(math.sin(rad(a)) * r, y or 0, math.cos(rad(a)) * r, a)
end
-- Un farol: luz ámbar que se vuelve violeta con él.
local function farol(p: BasePart, donde: Vector3, rango: number, brillo: number)
	local a = Instance.new("Attachment")
	a.Position = donde
	a.Parent = p
	Obra.luz(a, AMBAR, rango, brillo)
	Obra.furia(p, JEFE, VIOLETA)
end

-- ===== El patio =====
local function piso()
	pieza("Cimiento", V(176, 12, 176), C(0, -6.5, 0), Obra.oscuro(PIEDRA, 0.35), M.Slate)
	for i = -5, 4 do
		for k = -5, 4 do
			local x, z = (i + 0.5) * CELDA, (k + 0.5) * CELDA
			if math.abs(x) < 24 and math.abs(z) < 24 then
				continue
			end
			local cf, suerte = C(x, PISO, z, azar:NextInteger(0, 3) * 90), (i * 7 + k * 13) % 11
			local lejos = x * x + z * z > 46 * 46 -- cerca de donde se pelea, enteras: ahí se leen los avisos
			Obra.traje(if suerte == 4 then "LosaNube" elseif lejos and (suerte == 0 or suerte == 7) then "LosaCimaRota" else "LosaCima", cf, UNO, nil, function()
				pieza("Losa", V(15.8, 0.5, 15.8), cf, LOSAS[azar:NextInteger(1, 3)], M.Slate)
			end)
		end
	end
	-- el medallón donde dormía: lo sostiene una losa pareja
	pieza("Losa", V(32, 0.5, 32), C(0, PISO - 0.03, 0), LOSAS[2], M.Slate)
	local lecho = C(0, PISO, 0, 180) -- su dragón mira a quien llega
	Obra.traje("LechoDragon", lecho, UNO, nil, function()
		adorno(Obra.cilindro("Lecho", 44, 0.08, C(0, 0, 0), TEJA, M.Marble)).CastShadow = false
	end)
end

-- ===== Los muros ===== : encalados, de 15 de alto; el derrumbado baja en escalones.
local function muro(cf: CFrame, roto: boolean?)
	Obra.traje(if roto then "MuroJadeB" else "MuroJadeA", cf, UNO, nil, function()
		pieza("Muro", V(32, 2.5, 4.3), cf * CFrame.new(0, 1.25, 0), PIEDRA, M.Slate)
		if roto then
			pieza("Muro", V(14.5, 8.6, 2), cf * CFrame.new(-8.75, 6.8, 0), CAL, M.Limestone)
			pieza("Tejado", V(14.5, 3.6, 6.4), cf * CFrame.new(-8.75, 13, 0), TEJA, M.Slate)
			for _, d in { { -1.5, 3.5, 8.6 }, { 3.5, 9, 6.6 }, { 9, 16, 4.2 } } do -- desde qué x, hasta cuál, qué tan alto
				pieza("Muro", V(d[2] - d[1], d[3] - 2.5, 2), cf * CFrame.new((d[1] + d[2]) / 2, (d[3] + 2.5) / 2, 0), CAL, M.Limestone)
			end
			return
		end
		local p = pieza("Muro", V(32, 8.8, 2), cf * CFrame.new(0, 6.9, 0), CAL, M.Limestone)
		pieza("Tejado", V(32, 3.6, 6.4), cf * CFrame.new(0, 13.1, 0), TEJA, M.Slate)
		farol(p, V(0, 1.5, -5), 24, 0.9)
	end)
end
local function muros()
	for i, z in { -48, -16, 16, 48 } do
		muro(C(MURO, 0, z, 90), i == 3)
		muro(C(-MURO, 0, z, -90), i == 2)
	end
	for _, l in { -1, 1 } do
		muro(C(l * 42, 0, -MURO, 180))
		muro(C(l * 74, 0, -MURO, 180), l < 0)
		muro(C(l * 32.25, 0, MURO))
		muro(C(l * 64.25, 0, MURO))
	end
	-- nadie cae al vacío
	local function limite(tam: Vector3, x: number, z: number)
		local p = vacio("Limite", tam, C(x, 50, z))
		p.CanCollide, p.CanQuery = true, true
	end
	limite(V(2, 120, 200), MURO - 1, 0)
	limite(V(2, 120, 200), 1 - MURO, 0)
	limite(V(170, 120, 2), 0, 1 - MURO)
	for _, l in { -1, 1 } do
		limite(V(68, 120, 2), l * 47.5, MURO - 1)
		limite(V(1, 120, 20), l * 14, MURO + 8)
	end
	limite(V(30, 120, 2), 0, MURO + 17)
end

-- La puerta de la luna: un muro grueso con un hueco redondo de 28; el cielo le pone la luna justo detrás.
local function puerta()
	local cf = C(0, 0, 2 - MURO, 180)
	Obra.traje("PuertaLuna", cf, UNO, nil, function()
		for _, l in { -1, 1 } do
			pieza("Puerta", V(10, 35, 6), cf * CFrame.new(l * 19, 17.5, 1), CAL, M.Limestone)
			pieza("Puerta", V(4, 4.2, 6), cf * CFrame.new(l * 12, 5.1, 1), CAL, M.Limestone)
			pieza("Puerta", V(4, 4.2, 6), cf * CFrame.new(l * 12, 28.9, 1), CAL, M.Limestone)
			pieza("Columna", V(6, 2.5, 6), cf * CFrame.new(l * 20.5, 1.25, -3), PIEDRA, M.Slate)
			local p = pieza("Columna", V(4.5, 31.5, 4.5), cf * CFrame.new(l * 20.5, 18.25, -3), LACA, M.WoodPlanks)
			farol(p, V(0, 6, -6), 44, 1.7)
			pieza("Barandal", V(3.5, 3.5, 4), cf * CFrame.new(l * 15.75, 1.75, -4), PIEDRA, M.Slate)
		end
		pieza("Puerta", V(28, 3, 6), cf * CFrame.new(0, 1.5, 1), PIEDRA, M.Slate)
		pieza("Puerta", V(28, 4, 6), cf * CFrame.new(0, 33, 1), CAL, M.Limestone)
		for i = 1, 3 do -- escalones: uno de alto, uno de fondo
			pieza("Escalon", V(32 - i * 2, 1, 5 - i), cf * CFrame.new(0, i - 0.5, -2 - (5 - i) / 2), PIEDRA, M.Slate)
		end
		adorno(pieza("Tejado", V(50, 8, 11), cf * CFrame.new(0, 39.5, 0), TEJA, M.Slate))
	end)
end

-- Torrecitas de las esquinas: abiertas hacia el patio (sus frentes son -Z y -X). Se sube de un salto.
local function pabellon(cf: CFrame)
	Obra.traje("Pabellon", cf, UNO, nil, function()
		pieza("Basamento", V(25, 1.25, 25), cf * CFrame.new(0, 0.62, 0), PIEDRA, M.Slate)
		pieza("Basamento", V(23, 1.25, 23), cf * CFrame.new(0, 1.87, 0), PIEDRA, M.Slate)
		for _, x in { -9, 9 } do
			for _, z in { -9, 9 } do
				pieza("Columna", V(2.5, 15.5, 2.5), cf * CFrame.new(x, 10.25, z), LACA, M.WoodPlanks)
			end
		end
		pieza("Barandal", V(1, 3.5, 20), cf * CFrame.new(10, 4.25, 0), LACA, M.WoodPlanks)
		pieza("Barandal", V(20, 3.5, 1), cf * CFrame.new(0, 4.25, 10), LACA, M.WoodPlanks)
		for _, l in { -1, 1 } do
			pieza("Barandal", V(1, 3.5, 6), cf * CFrame.new(-10, 4.25, l * 6.6), LACA, M.WoodPlanks)
			pieza("Barandal", V(6, 3.5, 1), cf * CFrame.new(l * 6.6, 4.25, -10), LACA, M.WoodPlanks)
		end
		local techo = adorno(pieza("Tejado", V(25, 9, 25), cf * CFrame.new(0, 23, 0), TEJA, M.Slate))
		farol(techo, V(0, -9, 0), 40, 1.8)
		adorno(pieza("Tejado", V(16, 10, 16), cf * CFrame.new(0, 33, 0), TEJA, M.Slate))
	end)
end

-- ===== Los bultos ===== : de los pilares te escondes de su aliento.
local function pilares()
	for i, a in { 30, 330, 150, 210 } do
		local cf = aro(a, 50)
		Obra.traje("PilarDragon", cf, UNO, nil, function()
			local p = pieza("Pilar", V(9.4, 19.4, 9.4), cf * CFrame.new(0, 9.7, 0), PIEDRA, M.Slate)
			if i > 2 then -- los del fondo los tira al romper su piel de estatua
				Obra.suya(p, JEFE)
			end
		end)
		local fuego = vacio("Fuego", V(3, 0.4, 3), cf * CFrame.new(0, 21.4, 0))
		Obra.luz(fuego, AMBAR, 46, 1.9)
		Obra.fuego(fuego, AMBAR, 5)
		Obra.furia(fuego, JEFE, VIOLETA)
		if i > 2 then
			Obra.suya(fuego, JEFE)
		end
	end
	for _, a in { 90, 270 } do
		local cf = aro(a, 54) * CFrame.Angles(0, rad(azar:NextInteger(0, 3) * 90), 0)
		Obra.traje("PilarDragonRoto", cf, UNO, nil, function()
			pieza("Pilar", V(9.4, 9.6, 9.4), cf * CFrame.new(0, 4.8, 0), PIEDRA, M.Slate)
		end)
	end
end

-- La campana cuelga de su gancho: `cf` es ese punto. Cada pantalla la mece cuando alguien la toca (client/Paisaje).
local function campana(cf: CFrame, jefe: string?)
	Obra.traje("Campana", cf, UNO, nil, function()
		local p = pieza("Campana", V(6, 8.2, 6), cf * CFrame.new(0, -5.3, 0), BRONCE, M.CorrodedMetal)
		if jefe then
			Obra.furia(p, jefe, VIOLETA)
		end
		p:SetAttribute("Campana", jefe or "")
	end)
end
local function campanas()
	for _, a in { 60, 120, 240, 300 } do
		local cf = aro(a, 62)
		Obra.traje("CampanaMarco", cf, UNO, nil, function()
			for _, l in { -1, 1 } do
				pieza("Marco", V(1.6, 13, 1.6), cf * CFrame.new(l * 6.75, 6.5, 0), LACA, M.WoodPlanks)
				pieza("Marco", V(1.6, 1.2, 5.4), cf * CFrame.new(l * 6.75, 0.6, 0), LACA, M.WoodPlanks)
			end
			adorno(pieza("Tejado", V(15.4, 4, 6.6), cf * CFrame.new(0, 14.6, 0), TEJA, M.Slate))
		end)
		campana(cf * CFrame.new(0, 11, 0), JEFE)
		local luz = vacio("Farol", V(1, 1, 1), cf * CFrame.new(0, 7, -4))
		Obra.luz(luz, AMBAR, 26, 1.4)
		Obra.furia(luz, JEFE, VIOLETA)
	end
end

local function jardin()
	local function cosa(que: string, x: number, z: number, giro: number, tam: Vector3, color: Color3, material: Enum.Material, copa: Vector3?)
		local cf = C(x, 0, z, giro)
		Obra.traje(que, cf, UNO, nil, function()
			local p = pieza(que, tam, cf * CFrame.new(if que == "EstandarteJade" then -2.15 else 0, tam.Y / 2, 0), color, material) -- (su poste va a un lado de la tela)
			if copa then
				adorno(pieza("Copa", V(copa.X, copa.Y, copa.X), cf * CFrame.new(0, copa.Z, 0), HOJA, M.Grass))
			elseif que == "FarolPiedra" then
				farol(p, V(0, 2.4, -3), 26, 1.5)
			end
		end)
	end
	for _, d in { { -67, 44, 20 }, { 67, -42, 200 }, { -46, -68, 90 }, { 47, 67, 290 } } do
		cosa("ArceRojo", d[1], d[2], d[3], V(3, 15, 3), Obra.Color.PiedraOscura, M.Wood, V(20, 9, 19))
	end
	for _, d in { { 70, 26, 0 }, { -70, -30, 90 }, { 31, -71, 30 }, { -28, 70, 140 } } do
		cosa("ArceChico", d[1], d[2], d[3], V(5, 3.4, 5), PIEDRA, M.Slate, V(10, 7, 8.6))
	end
	for _, d in { { 21, 71 }, { -21, 71 }, { 26, -64 }, { -26, -64 }, { 74, 2 }, { -74, -2 }, { -72, 22 }, { 72, -20 } } do
		cosa("FarolPiedra", d[1], d[2], if math.abs(d[1]) > 50 then (if d[1] > 0 then 90 else -90) elseif d[2] < 0 then 180 else 0, V(3.2, 10.6, 3.2), PIEDRA, M.Slate)
	end
	for _, l in { -1, 1 } do -- los guardianes de la puerta
		cosa("LeonRoto", l * 37, -69, 180 + l * 16, V(8.4, 11, 8.4), PIEDRA, M.Slate)
		cosa("EstandarteJade", l * 29.5, -76.5, 180, V(1, 18, 1), LACA, M.Wood)
		cosa("EstandarteJade", l * 15.5, 76.5, 0, V(1, 18, 1), LACA, M.Wood)
	end
	cosa("CajaOfrenda", 17, -65, 172, V(8, 3.4, 6), LACA, M.WoodPlanks)
	cosa("CajaOfrenda", -73, -14, -84, V(8, 3.4, 6), LACA, M.WoodPlanks)
end

-- Lo que se ve por encima de los muros. Nadie llega ahí.
local function afuera()
	local function lejos(que: string, a: number, r: number, y: number, giro: number, escala: number, tam: Vector3, color: Color3)
		local cf = aro(a, r, y) * CFrame.Angles(0, rad(giro), 0)
		Obra.traje(que, cf, UNO * escala, nil, function()
			local p = adorno(pieza(que, tam * escala, cf * CFrame.new(0, tam.Y * escala / 2, 0), color, M.Slate))
			p.CastShadow = false
		end)
	end
	local PICO, PAGODA, MAR = V(38, 60, 34), V(16, 58, 16), V(64, 9, 34)
	for _, d in { { 230, 200, -40, 20, 1.5 }, { 140, 210, -38, 200, 1.6 }, { 205, 290, -30, 90, 1.9 }, { 108, 185, -44, 0, 1.3 }, { 262, 185, -42, 140, 1.3 }, { 183, 300, -88, 270, 1.6 }, { 32, 225, -46, 60, 1.6 }, { 322, 235, -42, 310, 1.7 }, { 72, 260, -36, 120, 1.7 } } do
		lejos("PicoCima", d[1], d[2], d[3], d[4], d[5], PICO, ROCA)
	end
	for _, d in { { 217, 175, -26 }, { 155, 165, -30 }, { 122, 200, -20 }, { 246, 190, -28 }, { 18, 195, -28 }, { 305, 190, -30 } } do
		lejos("PagodaLejana", d[1], d[2], d[3], azar:NextInteger(0, 3) * 90, 1.2, PAGODA, LACA)
	end
	for _, d in { { 114, 16, -13, 1 }, { 152, 14, -11, 1.5 }, { 208, 12, -6, 2.2 } } do -- a qué distancia, cuántas, qué tan hondo, qué tan grandes
		for i = 1, d[2] do
			lejos("NubeCima", (i + (d[1] % 3) / 3) / d[2] * 360, d[1], d[3] - (i % 3) * 2.5 * d[4], azar:NextInteger(-20, 20) + (i % 2) * 180, d[4], MAR, NUBE)
		end
	end
	lejos("PuenteCima", 224, 150, 2, 60, 1.3, V(8, 2, 56), LACA)
end

function Escenario.construir(cf: CFrame): Obra.Adentro
	base = cf
	piso()
	muros()
	puerta()
	pabellon(C(76, 0, 76))
	pabellon(C(76, 0, -76, 90))
	pabellon(C(-76, 0, 76, -90))
	pabellon(C(-76, 0, -76, 180))
	pilares()
	campanas()
	jardin()
	afuera()
	-- hojas de arce que nunca acaban de caer; lo que flota alrededor de ti lo pone cada pantalla (client/Paisaje)
	Obra.nube(vacio("Hojas", V(150, 1, 150), C(0, 34, 0)), { color = HOJA, color2 = rgb(246, 156, 66), tamano = 0.8, tamano2 = 0.8, vida = 10, rapidez = 2, porSegundo = 9, clara = 0, brilla = 0, cae = -0.7, abre = 80, dibujo = "Hoja" })
	-- por donde regresas: la escalera que baja y se pierde en las nubes
	local escalera = C(0, 0, MURO + 8)
	Obra.traje("Escalinata", escalera, UNO, nil, function()
		local largo = math.sqrt(8 * 8 + 20 * 20)
		pieza("Escalera", V(26, 1, largo), escalera * CFrame.new(0, -4, 0) * CFrame.Angles(math.atan2(8, 20), 0, 0) * CFrame.new(0, -0.5, 0), PIEDRA, M.Slate)
		for _, l in { -1, 1 } do
			local p = pieza("Pilar", V(3, 6, 3), escalera * CFrame.new(l * 14.5, 3, -8.5), PIEDRA, M.Slate)
			farol(p, V(0, 1, -3), 30, 1.8)
			pieza("Barandal", V(3, 9, 17), escalera * CFrame.new(l * 14.5, -3.6, 1.5), PIEDRA, M.Slate)
		end
	end)
	local salida = vacio("SalidaCima", V(18, 8, 8), C(0, 1, MURO + 5))
	Obra.nube(salida, { color = CLARA, color2 = AMBAR, tamano = 0.35, tamano2 = 0.2, vida = 2.6, rapidez = 3, porSegundo = 10, clara = 0.05, brilla = 1, cae = 2, abre = 20, dibujo = "Luciernaga" })
	local llegada = C(0, 4.6, 66)
	salida:SetAttribute("Llegada", llegada.Position) -- aquí no se llega caminando: desde este punto se revisan sus caminos (pruebas/nube/rutas)
	return { sale = salida, llegada = llegada }
end

-- En las ruinas, el campanario. Ve hacia -Z: por ahí tiene sus escalones.
function Escenario.entrada(cf: CFrame): Obra.Afuera
	Obra.traje("Campanario", cf, UNO, nil, function()
		pieza("Basamento", V(24, 1, 22), cf * CFrame.new(0, 0.5, 1), PIEDRA, M.Slate)
		Obra.cuna("Escalera", V(15, 1, 3), cf * CFrame.new(0, 0.5, -11.5), PIEDRA, M.Slate)
		for _, x in { -1, 1 } do
			pieza("Barandal", V(3, 1.5, 3), cf * CFrame.new(x * 9, 0.75, -11.5), PIEDRA, M.Slate)
			for _, z in { -6.75, 8.75 } do
				pieza("Columna", V(2.5, 16.5, 2.5), cf * CFrame.new(x * 7.75, 9.25, z), LACA, M.WoodPlanks)
			end
		end
		pieza("Viga", V(15, 1.6, 1.6), cf * CFrame.new(0, 16.3, 1), LACA, M.WoodPlanks)
		adorno(pieza("Tejado", V(24, 7, 24), cf * CFrame.new(0, 21, 1), TEJA, M.Slate))
		adorno(pieza("Tejado", V(14, 7, 14), cf * CFrame.new(0, 28, 1), TEJA, M.Slate))
	end)
	campana(cf * CFrame.new(0, 15, 1))
	local dentro = vacio("CampanaDormida", V(10, 9, 10), cf * CFrame.new(0, 5.5, 1))
	Obra.luz(dentro, AMBAR, 30, 2)
	Obra.nube(dentro, { color = CLARA, color2 = AMBAR, tamano = 0.3, tamano2 = 0.2, vida = 3, rapidez = 1.4, porSegundo = 8, clara = 0.05, brilla = 1, cae = 0.6, abre = 60, dibujo = "Luciernaga" })
	Obra.marca("EntradaCima", cf)
	return { entra = dentro, vuelta = cf * CFrame.new(0, 4.6, -19) }
end

return Escenario
