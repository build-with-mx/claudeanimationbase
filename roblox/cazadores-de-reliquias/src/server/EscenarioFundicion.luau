--!strict
-- Escenario del Autómata: la Fundición Hundida. Una sala redonda bajo tierra con el techo caído: engranes del tamaño de una casa en
-- las paredes, un crisol que nunca se enfrió y montones de chatarra, de donde él se arma el brazo que le falta. Queda lejísimos de
-- todo: se baja en el elevador que está junto a ese brazo, en las ruinas (Viajes). Medidas del propio escenario: +Z es el elevador,
-- -Z el fondo, donde cae el metal fundido.
local Obra = require(script.Parent.Obra)
local pieza, adorno, vacio = Obra.pieza, Obra.adorno, Obra.vacio
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local UNO = Vector3.one
local JEFE = "JefeAutomata"
local PIEDRA, HONDA, HIERRO = rgb(112, 114, 108), rgb(34, 30, 38), rgb(66, 64, 76)
local LOSAS = { rgb(126, 128, 120), rgb(116, 118, 112), rgb(136, 136, 126) } -- piedra gris, en tres tonos
local COBRE, BRONCE = rgb(142, 78, 50), rgb(178, 124, 60)
local AMBAR, CLARO, CELESTE, ROJO = rgb(255, 182, 41), rgb(255, 233, 166), rgb(127, 227, 255), rgb(255, 92, 34)
local SOL = V(0.313, 0.822, 0.475) -- de dónde llega la luz a esta hora, en medidas del escenario

local Escenario = {}
export type Sala = { salida: BasePart, llegada: CFrame }
export type Entrada = { bajada: BasePart, vuelta: CFrame }

local MURO = 69.5 -- del centro a la mitad del muro
local CELDA = 14 -- lado de cada losa
local PISO = -0.25 -- las piezas del piso sobresalen un cuarto de stud: así quedan parejas
local CANAL = -44.5 -- por dónde corre el metal
local base, azar = CFrame.new(), Random.new(16)

local function C(x: number, y: number, z: number, giro: number?): CFrame
	return base * CFrame.new(x, y, z) * CFrame.Angles(0, rad(giro or 0), 0)
end
-- A `r` del centro, en el ángulo `a` (0 = el elevador), viendo hacia adentro.
local function aro(a: number, r: number, y: number?): CFrame
	return C(math.sin(rad(a)) * r, y or 0, math.cos(rad(a)) * r, a)
end
local function lumbre(p: BasePart, donde: Vector3, color: Color3, rango: number, brillo: number)
	local a = Instance.new("Attachment")
	a.Position = donde
	a.Parent = p
	Obra.luz(a, color, rango, brillo)
end

-- ===== Piso ===== : losas grandes con la junta oscura entre una y otra. Hacia la orilla, rejillas con el horno encendido debajo; en
-- medio no hay nada que brille, porque ahí se leen los avisos de sus golpes.
local function rejilla(x: number, z: number): boolean
	local a, b = math.abs(x), math.abs(z)
	return (a == 49 and b == 7) or (a == 35 and (b == 35 or z == -49))
end
local function losa(x: number, z: number, fondo: number)
	local falta = azar:NextNumber(0.12, 0.25)
	pieza("Losa", V(CELDA - falta, 0.5, fondo - falta), C(x, PISO, z), LOSAS[azar:NextInteger(1, 3)], M.Slate)
end
local function raya(largo: number, a: number, r: number, giro: number)
	adorno(pieza("Raya", V(largo, 0.2, 1.1), aro(a, r, -0.05) * CFrame.Angles(0, rad(giro), 0), BRONCE, M.CorrodedMetal)).CastShadow = false
end
local function piso()
	pieza("Cimiento", V(150, 8, 150), C(0, -4.62, 0), HONDA, M.Slate)
	for i = -5, 4 do
		for k = -5, 4 do
			local x, z = (i + 0.5) * CELDA, (k + 0.5) * CELDA
			local cf = C(x, PISO, z)
			if x * x + z * z > 70 * 70 then
				continue
			elseif rejilla(x, z) then
				Obra.traje("RejillaF", cf, UNO, nil, function()
					local p = pieza("Rejilla", V(13.8, 0.6, 13.8), cf, COBRE, M.CorrodedMetal)
					if z > 0 then
						lumbre(p, V(0, 4, 0), AMBAR, 20, 1.3)
						Obra.furia(p, JEFE, ROJO)
					end
				end)
			elseif math.abs(x) < 14 and math.abs(z) < 14 then -- el sello de en medio
				Obra.traje("LosaF", cf, UNO, nil, function()
					pieza("Losa", V(13.8, 0.5, 13.8), cf, LOSAS[1], M.Slate)
				end)
			elseif math.abs(x) < 28 and z == -49 then -- le falta la orilla: por ahí corre el metal
				losa(x, -51.5, 9)
			else
				losa(x, z, CELDA)
			end
		end
	end
	for i = 0, 11 do -- rieles: un aro alrededor del centro y los que salen de él
		raya(12.9, i * 30, 24, 0)
	end
	for _, a in { 60, 120, 240, 300 } do
		raya(37, a, 43.5, 90)
	end
	raya(15.4, 0, 32.2, 90)
	raya(16.8, 180, 33, 90)
end

-- ===== Los muros ===== : doce paños, uno con horno y otro con un engrane enorme. Cuando él se enoja, giran más rápido.
local function engrane(que: string, cf: CFrame, diametro: number, grueso: number, vel: number)
	Obra.traje(que, cf, UNO, nil, function()
		local p = adorno(pieza("Engrane", V(grueso, diametro, diametro), cf * CFrame.Angles(0, rad(90), 0), BRONCE, M.CorrodedMetal))
		p.Shape = Enum.PartType.Cylinder
		Obra.gira(p, JEFE, vel, vel * 5)
	end)
end
local function muros()
	for i = 0, 11 do
		local cf, sentido = aro(i * 30, MURO), if i % 4 < 2 then 1 else -1
		if i % 2 == 0 then
			Obra.traje("ParedA", cf, UNO, nil, function()
				local p = pieza("Muro", V(37.4, 46, 6.8), cf * CFrame.new(0, 23, 0), PIEDRA, M.Cobblestone)
				lumbre(p, V(-7, -13.5, -7), AMBAR, 34, 1.9)
				Obra.furia(p, JEFE, ROJO)
			end)
			engrane("EngraneMedio", cf * CFrame.new(-9, 37, -3), 11, 2, sentido * 24)
		else
			Obra.traje("ParedB", cf, UNO, nil, function()
				pieza("Muro", V(37.4, 46, 6.8), cf * CFrame.new(0, 23, 0), PIEDRA, M.Cobblestone)
			end)
			engrane("EngraneMayor", cf * CFrame.new(0, 23, -0.6), 24, 3, sentido * 11)
			local tubo = aro(i * 30 + sentido * 15, 65.2)
			Obra.traje("TuboF", tubo, UNO, nil, function()
				adorno(Obra.cilindro("Tubo", 2.6, 26, tubo * CFrame.new(0, 13, 0), COBRE, M.CorrodedMetal))
			end)
		end
		local limite = vacio("Limite", V(38, 46, 3), aro(i * 30, 68, 69)) -- nadie se asoma por arriba
		limite.CanCollide, limite.CanQuery = true, true
	end
end

-- ===== Lo que sostenía el techo =====
local function viga(cf: CFrame)
	Obra.traje("Viga", cf, UNO, nil, function()
		adorno(pieza("Viga", V(44, 3.2, 5), cf * CFrame.new(22, -0.6, 0), HIERRO, M.CorrodedMetal))
	end)
end
local function gancho(x: number, y: number, z: number, largo: number)
	local cf = C(x, y, z)
	Obra.traje("Gancho", cf, V(1, largo / 18, 1), nil, function()
		adorno(pieza("Gancho", V(1.6, largo, 1.6), cf * CFrame.new(0, -largo / 2, 0), HIERRO, M.CorrodedMetal))
	end)
end
local HACIA_ADENTRO = CFrame.Angles(0, rad(90), 0) -- las vigas corren hacia su +X
local function estructura()
	for _, a in { 30, 90, 150, 210, 270, 330 } do
		local rota = a == 90 or a == 330
		local cf, alto = aro(a, 36), if rota then 15 else 44
		Obra.traje(if rota then "ColumnaRota" else "ColumnaF", cf, UNO, nil, function()
			Obra.furia(pieza("Columna", V(10.8, alto, 10.8), cf * CFrame.new(0, alto / 2, 0), PIEDRA, M.Cobblestone), JEFE, ROJO)
		end)
	end
	for _, a in { 30, 270 } do -- del muro a su columna, con la punta vencida
		viga(aro(a, 67, 45.6) * HACIA_ADENTRO)
	end
	viga(aro(90, 65, 45) * HACIA_ADENTRO * CFrame.Angles(0, 0, rad(-42))) -- ésta se cayó con todo y columna
	gancho(-51, 44, 0, 18)
	gancho(26, 44, 45, 15)
	-- la grúa: dos vigas y otra atravesada, de donde cuelga el crisol
	for _, x in { -18, 18 } do
		viga(C(x, 45.6, -67, -90))
	end
	viga(C(-22, 48.8, CANAL - 8.6))
	for _, x in { -4, 4 } do
		gancho(x, 47.4, CANAL - 8.6, 11.4)
	end
end

-- ===== El metal fundido ===== : el crisol se vacía en un canal que cruza el fondo y se pierde bajo las rejillas.
local function colada()
	local alto = 28.1
	local olla = C(0, alto + 1.6, CANAL - 8.6, 180)
	Obra.traje("Crisol", olla, UNO, nil, function()
		local p = adorno(pieza("Crisol", V(15, 10, 14), olla * CFrame.new(0, -4, 0), HIERRO, M.CorrodedMetal))
		lumbre(p, V(0, 6, -8), AMBAR, 44, 2.4)
		Obra.hierve(p)
	end)
	local cae = C(0, alto, CANAL)
	Obra.traje("Chorro", cae, V(1, alto / 20, 1), nil, function()
		local p = Obra.cilindro("MetalFundido", 3, alto, cae * CFrame.new(0, -alto / 2, 0), AMBAR, M.Neon) -- sí choca: nadie se mete al chorro
		p.CastShadow = false
		Obra.hierve(p)
	end)
	for i, x in { -21, -7, 7, 21 } do
		local cf = C(x, PISO, CANAL, if i % 2 == 0 then 180 else 0)
		Obra.traje("CanalF", cf, UNO, nil, function()
			local p = pieza("Canal", V(14, 0.5, 5), cf, AMBAR, M.Neon)
			Obra.hierve(p)
		end)
	end
	local pie = vacio("Salpica", V(4, 1, 4), C(0, 0.6, CANAL))
	Obra.luz(pie, AMBAR, 30, 2)
	Obra.nube(pie, { color = CLARO, color2 = AMBAR, tamano = 0.6, tamano2 = 0.25, vida = 0.8, rapidez = 16, porSegundo = 26, clara = 0, brilla = 1, cae = -46, abre = 38, dibujo = "Rombo" })
end

-- ===== La chatarra ===== : cuando baja de media vida la jala toda y se arma un brazo con ella (Enemigos la quita y la regresa).
local function chatarra()
	for _, d in {
		{ "MontonA", 62, 56 }, { "MontonA", 118, 56 }, { "MontonA", 242, 56 }, { "MontonA", 298, 56 },
		{ "MontonB", 24, 56 }, { "MontonB", -24, 56 }, { "MontonB", 90, 59 }, { "MontonB", 270, 59 },
	} :: { { any } } do
		local cf = aro(d[2], d[3]) * CFrame.Angles(0, rad(azar:NextNumber(-25, 25)), 0)
		Obra.traje(d[1], cf, UNO, nil, function()
			local tam = if d[1] == "MontonA" then { V(17, 4.4, 11.6), V(13, 7.6, 9.6) } else { V(11, 3.2, 8), V(6.4, 5.6, 7.4) }
			for i, t in tam do
				Obra.suya(pieza("Chatarra", t, cf * CFrame.new(if i == 2 then -0.6 else 0, t.Y / 2, 0), COBRE, M.CorrodedMetal), JEFE)
			end
		end)
	end
end

-- ===== El elevador ===== : una plataforma con su jaula. Es igual arriba, en las ruinas, que abajo.
local function elevador(cf: CFrame)
	Obra.traje("Elevador", cf, UNO, nil, function()
		pieza("Plataforma", V(20, 1.2, 20), cf, HIERRO, M.CorrodedMetal)
	end)
	Obra.traje("JaulaF", cf, UNO, nil, function()
		for _, x in { -8.1, 8.1 } do
			for _, z in { -8.1, 8.1 } do
				pieza("Poste", V(1.8, 16.4, 1.8), cf * CFrame.new(x, 8.2, z), HIERRO, M.CorrodedMetal)
			end
		end
		local p = adorno(pieza("Travesano", V(17, 1.6, 1.4), cf * CFrame.new(0, 15.2, -8.1), HIERRO, M.CorrodedMetal))
		lumbre(p, V(0, -2, -1), CLARO, 26, 1.5)
	end)
end

-- Por el techo caído entra el día, en tres chorros parejos con el sol; y del horno suben brasas.
local function aire()
	for _, r in { { -17, 12, 15 }, { 20, -12, 11 }, { 2, 33, 8 } } do
		local abajo = base * V(r[1], 0, r[2])
		local rayo = Obra.caida("RayoDeLuna", abajo + base:VectorToWorldSpace(SOL * 105), abajo, r[3], rgb(255, 236, 196), 1, 0.05)
		rayo:SetAttribute("Clima", "Fundicion")
		for _, v in rayo:GetChildren() do
			if v:IsA("Beam") then
				v.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.9), NumberSequenceKeypoint.new(1, 0.97) })
				v.Segments = 10
			end
		end
	end
	local brasas = vacio("Brasas", V(110, 1, 110), C(0, 1, 0))
	Obra.nube(brasas, { color = AMBAR, color2 = ROJO, tamano = 0.34, tamano2 = 0.2, vida = 7, rapidez = 5, porSegundo = 12, clara = 0.05, brilla = 1, cae = 0.4, abre = 16, dibujo = "Rombo" })
end

function Escenario.construir(cf: CFrame): Sala
	base = cf
	piso()
	muros()
	estructura()
	colada()
	chatarra()
	elevador(C(0, 0, 50))
	aire()
	local salida = vacio("SalidaFundicion", V(14, 8, 3), C(0, 4, 58))
	local llegada = C(0, 4.6, 45)
	salida:SetAttribute("Llegada", llegada.Position) -- aquí no se llega caminando: desde este punto se revisan sus caminos (pruebas/nube/rutas)
	return { salida = salida, llegada = llegada }
end

-- En las ruinas: el brazo que perdió, medio enterrado, y junto a él la jaula del elevador. Los dos ven hacia -Z.
function Escenario.entrada(brazo: CFrame, jaula: CFrame): Entrada
	Obra.traje("BrazoCaido", brazo, UNO, nil, function()
		local punio = pieza("BrazoCaido", V(8.6, 10.4, 12.4), brazo * CFrame.new(-10.4, 5, -0.3), PIEDRA, M.Slate)
		pieza("BrazoCaido", V(13, 7.2, 10), brazo * CFrame.new(0, 3.4, -0.4), COBRE, M.CorrodedMetal)
		pieza("BrazoCaido", V(8.6, 8.8, 14), brazo * CFrame.new(11, 4.2, -0.2), PIEDRA, M.Slate)
		lumbre(punio, V(1, 0, -8.7), CELESTE, 20, 1.6)
	end)
	local cables = vacio("Chispas", V(3, 2, 1), brazo * CFrame.new(-10.5, 4.6, -7.4)) -- los cables rotos todavía sueltan chispa
	Obra.nube(cables, { color = rgb(222, 248, 255), color2 = CELESTE, tamano = 0.34, tamano2 = 0.12, vida = 0.6, rapidez = 9, porSegundo = 5, brilla = 1, cae = -30, abre = 70, dibujo = "Rombo" })
	elevador(jaula)
	Obra.marca("EntradaFundicion", jaula)
	return { bajada = vacio("BajadaFundicion", V(14, 8, 14), jaula * CFrame.new(0, 4, 0)), vuelta = jaula * CFrame.new(0, 4.6, -15) }
end

return Escenario
