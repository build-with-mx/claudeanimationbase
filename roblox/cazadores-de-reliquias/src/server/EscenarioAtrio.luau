--!strict
-- Escenario del Dios Olvidado: el Atrio del Cielo Olvidado, una plaza que flota por encima de las nubes, a mediodía. Al fondo su trono, con
-- el sol en el hueco del respaldo; alrededor, un pedestal con el emblema de cada uno de los otros ocho jefes: cuando él repite el ataque de
-- uno, se enciende el suyo. A media vida se le parte la máscara y el sol se eclipsa (Config.Climas.Eclipse).
-- Se llega por la Puerta de los Ocho Sellos, al oeste del refugio: cada jefe que vences enciende un sello, y con los ocho se abre (Viajes).
-- El piso y las nubes son una sola pieza cada uno: las losas las pone cada pantalla (client/Paisaje), así el mapa pesa menos.
-- Medidas del propio escenario: +Z es por donde llegas, -Z el trono.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Obra = require(script.Parent.Obra)
local pieza, adorno, vacio = Obra.pieza, Obra.adorno, Obra.vacio
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local UNO = Vector3.one
local JEFE = "JefeDios"
local MARMOL, NOCHE, NUBE = rgb(206, 200, 186), rgb(62, 78, 118), rgb(246, 232, 206)
local PIEDRA, ALFOMBRA = rgb(168, 134, 88), rgb(196, 140, 44)
local SOL, CLARA = rgb(255, 233, 160), rgb(255, 246, 214)
local VIOLETA = rgb(178, 107, 255) -- lo que era luz de sol, en el eclipse

local Escenario = {}

local MED = 80 -- del centro a la orilla
local PISO = -0.25 -- las losas sobresalen un cuarto de stud: así quedan parejas con el piso
local base = CFrame.new()

local function C(x: number, y: number, z: number, giro: number?): CFrame
	return base * CFrame.new(x, y, z) * CFrame.Angles(0, rad(giro or 0), 0)
end
local function luz(p: BasePart, donde: Vector3, rango: number, brillo: number)
	local a = Instance.new("Attachment")
	a.Position = donde
	a.Parent = p
	Obra.luz(a, SOL, rango, brillo)
	Obra.furia(p, JEFE, VIOLETA)
end
-- Una cosa que se cubre con la pieza de su nombre y choca con un solo bloque.
local function cosa(que: string, cf: CFrame, tam: Vector3, color: Color3, material: Enum.Material): Part
	local p: Part
	Obra.traje(que, cf, UNO, nil, function()
		p = pieza(que, tam, cf * CFrame.new(0, tam.Y / 2, 0), color, material)
		Obra.furia(p, JEFE, VIOLETA)
	end)
	return p
end

local function piso()
	Obra.traje("PisoAtrio", C(0, PISO, 0), V(MED, 0, 0), nil, function()
		local p = pieza("Losa", V(MED * 2, 10, MED * 2), C(0, -5, 0), NOCHE, M.Slate)
		Obra.furia(p, JEFE, VIOLETA)
		pieza("Losa", V(32, 10, 16), C(0, -5, MED + 8), NOCHE, M.Slate) -- el descanso de afuera, por donde se regresa
	end)
end

-- ===== La orilla ===== : barandales bajos para ver el cielo, una torre con fuego en cada esquina.
local function orilla()
	local function barandal(x: number, z: number, giro: number, roto: boolean?, largo: number?)
		local cf, k = C(x, 0, z, giro), (largo or 32) / 32
		Obra.traje(if roto then "BarandalRoto" else "BarandalCielo", cf, V(k, 1, 1), nil, function()
			if roto then
				pieza("Barandal", V(17, 5.25, 4), cf * CFrame.new(-7.5, 2.62, 0), MARMOL, M.Marble)
				pieza("Barandal", V(15, 3, 4), cf * CFrame.new(8.5, 1.5, 0), MARMOL, M.Marble)
			else
				pieza("Barandal", V(32 * k, 5.25, 4), cf * CFrame.new(0, 2.62, 0), MARMOL, M.Marble)
			end
		end)
	end
	for _, l in { -1, 1 } do
		for _, z in { -48, -16, 16, 48 } do
			barandal(l * (MED - 2), z, l * 90, l < 0 and z == 16)
		end
		for _, x in { 25, 51 } do -- del arco a la esquina
			barandal(l * x, MED - 2, 0, false, 26)
		end
		barandal(l * 48, 2 - MED, 180, l < 0)
		for _, s in { -1, 1 } do
			local cf = C(l * (MED - 6), 0, s * (MED - 6))
			Obra.traje("EsquinaCielo", cf, UNO, nil, function()
				pieza("Torre", V(20, 2.5, 20), cf * CFrame.new(0, 1.25, 0), MARMOL, M.Marble)
				local p = pieza("Torre", V(16.5, 20, 16.5), cf * CFrame.new(0, 12.5, 0), NOCHE, M.Slate)
				pieza("Torre", V(15, 3.75, 15), cf * CFrame.new(0, 24.4, 0), MARMOL, M.Marble)
				luz(p, V(0, 15, 0), 46, 1.6)
			end)
		end
	end
	-- nadie cae al vacío
	local function limite(tam: Vector3, x: number, z: number)
		local p = vacio("Limite", tam, C(x, 50, z))
		p.CanCollide, p.CanQuery = true, true
	end
	for _, l in { -1, 1 } do
		limite(V(1, 120, 162), l * (MED - 2.5), 0)
		limite(V(72, 120, 1), l * 44, MED - 2.5)
		limite(V(1, 120, 22), l * 14, MED + 8)
	end
	limite(V(162, 120, 1), 0, 2.5 - MED)
	limite(V(30, 120, 1), 0, MED + 15)
end

-- ===== El trono ===== : gradas de dos en dos, y en el respaldo un hueco redondo de 26 por donde se ve el sol.
local function trono()
	local cf = C(0, 0, 8 - MED, 180)
	Obra.traje("Trono", cf, UNO, nil, function()
		for i = 1, 4 do -- cada grada, más atrás que la de abajo
			local z = -10.5 + i * 2.5
			pieza("Grada", V(30, 2, 8 - z), cf * CFrame.new(0, i * 2 - 1, (z + 8) / 2), MARMOL, M.Marble)
		end
		local frente: Part
		for _, l in { -1, 1 } do
			pieza("Alfarda", V(6, 3.5, 15.8), cf * CFrame.new(l * 18, 1.75, -0.1), MARMOL, M.Marble)
			pieza("Alfarda", V(5, 3, 12.3), cf * CFrame.new(l * 17.5, 5, 1.65), MARMOL, M.Marble)
			pieza("Respaldo", V(3, 28, 6), cf * CFrame.new(l * 13.5, 22, 5), MARMOL, M.Marble)
			pieza("Respaldo", V(4, 4, 6), cf * CFrame.new(l * 10, 10, 5), MARMOL, M.Marble)
			pieza("Respaldo", V(4, 4, 6), cf * CFrame.new(l * 10, 32, 5), MARMOL, M.Marble)
			frente = pieza("Ala", V(4, 30, 5), cf * CFrame.new(l * 17, 15, 5.5), NOCHE, M.Slate)
			pieza("Ala", V(4, 22, 4.5), cf * CFrame.new(l * 21, 11, 5.75), NOCHE, M.Slate)
			pieza("Ala", V(4, 14, 4), cf * CFrame.new(l * 25, 7, 6), NOCHE, M.Slate)
			luz(frente, V(0, -4, -7), 40, 1.3)
		end
		pieza("Respaldo", V(24, 7, 6), cf * CFrame.new(0, 37.5, 5), MARMOL, M.Marble)
		adorno(pieza("Alfombra", V(4, 0.1, 6), cf * CFrame.new(0, 0.05, -10), ALFOMBRA, M.Fabric))
	end)
end

-- ===== Los ocho pedestales ===== : en el orden en que se vencen, desde tu izquierda al llegar y de regreso por la derecha. Cada pantalla
-- les prende su emblema (client/Paisaje) cuando el servidor dice cuál (efecto «sello»).
Escenario.Pedestales = {
	{ -62, 30, -90 }, { -62, 2, -90 }, { -62, -26, -90 }, { -36, -66, 210 }, { 36, -66, 150 }, { 62, -26, 90 }, { 62, 2, 90 }, { 62, 30, 90 },
}
local function pedestales()
	for i, d in Escenario.Pedestales do
		local cf = C(d[1], 0, d[2], d[3])
		Obra.traje("PedestalSello", cf, V(i, 0, 0), Config.Sellos[i].color, function()
			pieza("Pedestal", V(8, 1, 8), cf * CFrame.new(0, 0.5, 0), MARMOL, M.Marble)
			local p = pieza("Pedestal", V(7, 8, 7), cf * CFrame.new(0, 5, 0), MARMOL, M.Marble)
			p:SetAttribute("Emblema", Config.Sellos[i].jefe)
		end)
	end
end

-- ===== Lo que quedó de otros dioses ===== : columnas, una cara y una mano caídas. De todo eso te puedes tapar.
local function bultos()
	for _, d in { { 34, -28 }, { -34, -28 }, { -34, 34 }, { 34, 34 } } do -- entre pedestal y pedestal: desde el centro se ven los ocho
		local rota = d[1] > 0 and d[2] > 0
		local cf = C(d[1], 0, d[2])
		Obra.traje(if rota then "ColumnaCieloRota" else "ColumnaCielo", cf, UNO, nil, function()
			local p = pieza("Columna", if rota then V(9.4, 10, 9.4) else V(9.4, 26, 9.4), cf * CFrame.new(0, if rota then 5 else 13, 0), MARMOL, M.Marble)
			Obra.furia(p, JEFE, VIOLETA)
		end)
	end
	local cara = C(52, 0, -50, 140)
	Obra.traje("CaraCaida", cara, UNO, nil, function()
		local p = pieza("Cara", V(26, 18, 14), cara * CFrame.new(0, 9, 3), MARMOL, M.Marble)
		pieza("Cara", V(15.6, 16, 2.6), cara * CFrame.new(-4.2, 8, -5.2), MARMOL, M.Marble) -- la mitad que sale más
		luz(p, V(0, 0, -11), 22, 0.9)
	end)
	local mano = C(-50, 0, -50, 200)
	Obra.traje("ManoCaida", mano, UNO, nil, function()
		pieza("Mano", V(14, 2.25, 12), mano * CFrame.new(0, 1.12, 0), MARMOL, M.Marble)
		local p = pieza("Mano", V(11, 16, 6.5), mano * CFrame.new(0, 10, -0.2), MARMOL, M.Marble)
		Obra.furia(p, JEFE, VIOLETA)
	end)
	for _, d in { { -25, -60 }, { 25, -60 }, { -16, 70 }, { 16, 70 } } do
		local cf = C(d[1], 0, d[2])
		cosa("BraseroCielo", cf, V(5, 6, 5), NOCHE, M.Slate)
		local fuego = vacio("Fuego", V(3, 0.4, 3), cf * CFrame.new(0, 6.6, 0))
		Obra.luz(fuego, SOL, 40, 1.6)
		Obra.fuego(fuego, SOL, 5)
		Obra.furia(fuego, JEFE, VIOLETA)
	end
end

-- Por donde regresas: un arco y, detrás, una escalera que baja y se pierde en las nubes.
local function regreso(): BasePart
	local cf = C(0, 0, MED - 4)
	Obra.traje("ArcoRegreso", cf, UNO, nil, function()
		for _, l in { -1, 1 } do
			local p = pieza("Arco", V(5, 24, 5), cf * CFrame.new(l * 9.5, 12, -1.5), MARMOL, M.Marble)
			pieza("Arco", V(5, 9, 3), cf * CFrame.new(l * 9.5, 4.5, 2.5), MARMOL, M.Marble)
			luz(p, V(0, -4, -5), 26, 1)
		end
		pieza("Arco", V(14, 8, 5), cf * CFrame.new(0, 22, -1.5), MARMOL, M.Marble)
	end)
	local salida = vacio("SalidaAtrio", V(18, 8, 8), C(0, 4, MED + 6))
	Obra.nube(salida, { color = CLARA, color2 = SOL, tamano = 0.35, tamano2 = 0.2, vida = 2.6, rapidez = 3, porSegundo = 10, clara = 0.05, brilla = 1, cae = 2, abre = 20, dibujo = "Luciernaga" })
	return salida
end

-- Lo que se ve por encima de la orilla. Nadie llega ahí. `a`: hacia dónde queda, desde el trono; `r`: qué tan lejos.
local function afuera()
	local function lejos(que: string, a: number, r: number, y: number, giro: number, escala: number, tam: Vector3, color: Color3)
		local cf = C(-math.sin(rad(a)) * r, y, -math.cos(rad(a)) * r, giro)
		Obra.traje(que, cf, UNO * escala, nil, function()
			local p = adorno(pieza(que, tam * escala, cf * CFrame.new(0, tam.Y * escala / 2, 0), color, M.Slate))
			p.CastShadow = false
			Obra.furia(p, JEFE, VIOLETA)
		end)
	end
	local ISLA, TEMPLO, ESCALERA = V(44, 40, 38), V(34, 56, 34), V(16, 4, 60)
	for _, d in { { -52, 170, -20, 200, 1 }, { 38, 190, -6, 20, 1.2 }, { 74, 150, -34, 270, 0.9 }, { -80, 150, -30, 320, 0.9 }, { 150, 190, -28, 70, 1.1 } } do
		lejos("IslaCielo", d[1], d[2], d[3], d[4], d[5], ISLA, NOCHE)
	end
	for _, d in { { -28, 215, 4, 180, 1.2 }, { 56, 230, 10, 180, 1.3 }, { -66, 200, -4, 180, 1 }, { -140, 220, -6, 0, 1.1 } } do
		lejos("TemploCielo", d[1], d[2], d[3], d[4], d[5], TEMPLO, MARMOL)
	end
	for _, d in { { 18, 150, -10, 0, 1 }, { -40, 135, -22, 330, 1 }, { 180, 128, -30, 180, 1 } } do -- la última es la que baja desde el arco
		lejos("EscaleraCielo", d[1], d[2], d[3], d[4], d[5], ESCALERA, MARMOL)
	end
	Obra.traje("NubesAtrio", C(0, 0, 0), UNO, nil, function()
		vacio("Nubes", UNO, C(0, -30, 0)).Color = NUBE
	end)
end

function Escenario.construir(cf: CFrame): Obra.Adentro
	base = cf
	piso()
	orilla()
	trono()
	pedestales()
	bultos()
	afuera()
	local salida = regreso()
	local llegada = C(0, 4.6, 61)
	salida:SetAttribute("Llegada", llegada.Position) -- aquí no se llega caminando: desde este punto se revisan sus caminos (pruebas/nube/rutas)
	return { sale = salida, llegada = llegada }
end

-- La Puerta de los Ocho Sellos. Ve hacia -Z. Su disco es de piedra para quien no tenga los ocho; a quien los tenga, su propia pantalla se lo
-- quita del paso (client/Sellos). Quién cruza lo decide el servidor (Viajes).
function Escenario.entrada(cf: CFrame): Obra.Afuera
	Obra.traje("PuertaSellos", cf, UNO, nil, function()
		for _, l in { -1, 1 } do
			pieza("Puerta", V(7, 30, 4), cf * CFrame.new(l * 16.5, 15, 1), PIEDRA, M.Sandstone)
			pieza("Puerta", V(6, 32, 3), cf * CFrame.new(l * 17, 16, 4.5), PIEDRA, M.Sandstone)
			pieza("Puerta", V(4.5, 4, 4), cf * CFrame.new(l * 10.75, 4, 1), PIEDRA, M.Sandstone)
			pieza("Puerta", V(4.5, 4, 4), cf * CFrame.new(l * 10.75, 24, 1), PIEDRA, M.Sandstone)
			local fuego = vacio("Fuego", V(3, 0.4, 3), cf * CFrame.new(l * 17, 36.6, 1))
			Obra.luz(fuego, SOL, 40, 1.7)
			Obra.fuego(fuego, SOL, 6)
		end
		pieza("Puerta", V(26, 5, 4), cf * CFrame.new(0, 28.5, 1), PIEDRA, M.Sandstone)
		pieza("Umbral", V(28, 2, 12), cf * CFrame.new(0, 1, 0), PIEDRA, M.Sandstone)
	end)
	for i, d in { { 0, 0, -11, 1 }, { 0, 1, -8.6, 0.52 } } do
		local paso = cf * CFrame.new(d[1], d[2], d[3])
		Obra.traje("EscalonSellos", paso, V(if i == 1 then 1 else 0.9, 1, d[4]), nil, function()
			pieza("Escalon", V(if i == 1 then 30 else 27, 1, 10 * d[4]), paso * CFrame.new(0, 0.5, 0), PIEDRA, M.Sandstone)
		end)
	end
	local disco = cf * CFrame.new(0, 14, -2.5)
	Obra.traje("DiscoSellos", disco, UNO, nil, function()
		local p = pieza("DiscoSellos", V(3, 27.4, 27.4), disco * CFrame.Angles(0, rad(90), 0), MARMOL, M.Marble)
		p.Shape = Enum.PartType.Cylinder
	end)
	local dentro = vacio("OchoSellos", V(22, 10, 8), cf * CFrame.new(0, 7, -3))
	Obra.marca("EntradaAtrio", cf)
	return { entra = dentro, vuelta = cf * CFrame.new(0, 4.6, -24) }
end

return Escenario
