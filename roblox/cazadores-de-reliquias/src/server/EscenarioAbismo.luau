--!strict
-- Escenario del Leviatán: la Fosa del Abismo, un templo hundido en el fondo del mar dentro de una bolsa de aire. El agua llega al
-- tobillo en todo el piso: él no camina, sale por donde quiere. Por los arcos rotos se ve el mar; al fondo, un galeón que él hundió.
-- Queda lejísimos de todo: se entra por la bodega de un barco encallado en medio de la selva, a días de cualquier costa (Viajes).
-- Medidas del propio escenario: +Z es por donde llegas, -Z el galeón.
local Obra = require(script.Parent.Obra)
local pieza, adorno, vacio = Obra.pieza, Obra.adorno, Obra.vacio
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local UNO = Vector3.one
local JEFE = "JefeLeviatan"
local PIZARRA, HONDA, BRONCE, MADERA = rgb(74, 104, 118), rgb(14, 30, 44), rgb(128, 116, 72), rgb(96, 72, 54)
local CORAL, HUESO, ARENA = rgb(196, 58, 52), rgb(198, 200, 180), rgb(168, 158, 130)
local LOSAS = { rgb(70, 98, 112), rgb(62, 88, 104), rgb(80, 110, 120) } -- pizarra mojada, en tres tonos
local AGUA, CLARA = rgb(43, 217, 255), rgb(214, 248, 255)
local VIOLETA = rgb(154, 92, 255) -- cuando se enfurece, toda su luz se vuelve así

local Escenario = {}

local MURO = 82 -- del centro a la mitad de la pared
local CELDA = 14 -- lado de cada losa
local PISO = -0.25 -- las piezas del piso sobresalen un cuarto de stud: así quedan parejas
local NIVEL = 0.12 -- la cara del agua (los avisos de los golpes van a 0.42: siempre encima, aun cuando sube)
local base, azar = CFrame.new(), Random.new(30)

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

-- ===== Piso y agua =====
-- Franjas que juntas hacen el redondo de la sala: { hasta qué z llega, cuánto mide de medio ancho }. Sus esquinas quedan tras el muro.
local FRANJAS = { { 28, 80.2 }, { 49, 75.2 }, { 63, 63.5 }, { 73, 49.6 }, { 80, 33 } }
local function franjas(poner: (cf: CFrame, ancho: number, fondo: number) -> ())
	local antes = 0
	for i, f in FRANJAS do
		local hasta, medio = f[1], f[2]
		if i == 1 then
			poner(C(0, 0, 0), medio * 2, hasta * 2)
		else
			for _, l in { -1, 1 } do
				poner(C(0, 0, l * (antes + hasta) / 2), medio * 2, hasta - antes)
			end
		end
		antes = hasta
	end
end
local function piso()
	franjas(function(cf, ancho, fondo) -- lo hondo: tapa lo que él tiene bajo el agua
		pieza("Cimiento", V(ancho, 9, fondo), cf * CFrame.new(0, -5, 0), HONDA, M.Slate)
	end)
	Obra.agua(vacio("Agua", V(160, 0.1, 160), C(0, NIVEL, 0)), JEFE, rgb(96, 226, 255), VIOLETA) -- sus olas las pone cada pantalla
	for i = -6, 5 do
		for k = -6, 5 do
			local x, z = (i + 0.5) * CELDA, (k + 0.5) * CELDA
			local cerca = Vector2.new(math.abs(x) - CELDA / 2, math.abs(z) - CELDA / 2).Magnitude -- su esquina de adentro
			if cerca < 1 or cerca > 77 then
				continue
			end
			local cf = C(x, PISO, z, azar:NextInteger(0, 3) * 90)
			local r2 = x * x + z * z
			local rota = r2 > 60 * 60 or r2 > 34 * 34 and azar:NextNumber() < 0.3 -- en medio, entero: ahí se leen los avisos
			Obra.traje(if rota then "LosaMarRota" else "LosaMar", cf, UNO, nil, function()
				pieza("Losa", V(13.8, 0.5, 13.8), cf, LOSAS[azar:NextInteger(1, 3)], M.Slate)
			end)
		end
	end
	local sello = C(0, PISO, 0, 180) -- el ojo del sello mira a quien llega
	Obra.traje("SelloMar", sello, UNO, nil, function()
		for _, d in { { 0, -11.5, 28, 5 }, { 0, 11.5, 28, 5 }, { -11.5, 0, 5, 18 }, { 11.5, 0, 5, 18 } } do
			pieza("Losa", V(d[3], 0.5, d[4]), sello * CFrame.new(d[1], 0, d[2]), BRONCE, M.CorrodedMetal)
		end
		pieza("Losa", V(18, 0.5, 18), sello, LOSAS[2], M.Slate)
	end)
end

-- ===== Las paredes ===== : doce paños; uno sí y uno no tienen un arco abierto al mar.
local ANCHO_ARCO, ALTO_ARCO, PIE_ARCO = 22, 28, 4
local function pared()
	for i = 0, 11 do
		local cf = aro(i * 30, MURO)
		local abierto = i % 2 == 1
		Obra.traje(if abierto then "MuroMarB" else "MuroMarA", cf, UNO, nil, function()
			if not abierto then
				local p = pieza("Pared", V(44, 26, 7.6), cf * CFrame.new(0, 13, 0), PIZARRA, M.Slate)
				pieza("Pared", V(30, 12, 6.4), cf * CFrame.new(0, 32, 0), PIZARRA, M.Slate)
				if i ~= 0 and i ~= 6 then
					lumbre(p, V(0, 8, -7), AGUA, 34, 1.1)
					Obra.furia(p, JEFE, VIOLETA)
				end
				return
			end
			local lado = (44 - ANCHO_ARCO) / 2
			for _, l in { -1, 1 } do
				pieza("Pared", V(lado, 44, 6), cf * CFrame.new(l * (ANCHO_ARCO + lado) / 2, 22, 1.5), PIZARRA, M.Slate)
			end
			pieza("Pared", V(44, PIE_ARCO, 8.5), cf * CFrame.new(0, PIE_ARCO / 2, 0.25), PIZARRA, M.Slate)
			pieza("Pared", V(ANCHO_ARCO, 44 - PIE_ARCO - ALTO_ARCO, 6), cf * CFrame.new(0, (44 + PIE_ARCO + ALTO_ARCO) / 2, 1.5), PIZARRA, M.Slate)
		end)
		local limite = vacio("Limite", V(45, 110, 2), aro(i * 30, MURO - 3, 55)) -- nadie sale al mar
		limite.CanCollide, limite.CanQuery = true, true
	end
	for _, a in { 60, 120, 240, 300 } do -- el mar se mete por las juntas rotas
		local cf = aro(a, MURO) * CFrame.new(-4, 0, -6.2)
		Obra.traje("Cascada", cf, UNO, nil, function()
			pieza("Roca", V(9.4, 3.2, 4.6), cf * CFrame.new(0, 1.6, -2.4), PIZARRA, M.Slate) -- al pie, y la que lleva el agua encima
			pieza("Roca", V(7, 40, 2.6), cf * CFrame.new(0, 20, -1), PIZARRA, M.Slate)
			local p = adorno(pieza("Cascada", V(8, 42, 2), cf * CFrame.new(0, 21, 1), AGUA, M.Neon))
			p.CastShadow = false
			lumbre(p, V(0, -12, -5), AGUA, 40, 1.8)
			Obra.furia(p, JEFE, VIOLETA)
			Obra.hierve(p)
		end)
		Obra.agua(vacio("Cortina", V(9, 41, 5), cf * CFrame.new(0, 21, -2.6)), JEFE, rgb(176, 238, 255), rgb(206, 180, 255), true) -- lo que corre por encima
		local pie = vacio("Salpica", V(11, 1, 5), cf * CFrame.new(0, 0.8, -1.5))
		Obra.nube(pie, { color = CLARA, color2 = AGUA, tamano = 0.7, tamano2 = 0.25, vida = 0.9, rapidez = 12, porSegundo = 14, clara = 0.05, brilla = 0.6, cae = -30, abre = 45, dibujo = "Rombo" })
	end
end

-- ===== Columnas ===== : el ancho parejo es el que choca. De éstas te escondes de su chorro y de las olas altas.
local function columna(que: string, cf: CFrame, alto: number, suya: boolean?)
	Obra.traje(que, cf, UNO, nil, function()
		local p = pieza("Columna", V(10.8, alto, 10.8), cf * CFrame.new(0, alto / 2, 0), PIZARRA, M.Slate)
		if suya then
			Obra.suya(p, JEFE)
		end
		adorno(pieza("Aro", V(11.2, 2.6, 11.2), cf * CFrame.new(0, alto * 0.55, 0), BRONCE, M.CorrodedMetal))
	end)
end
local function columnas()
	for i = 0, 5 do
		local cf = aro(30 + i * 60, 47) * CFrame.Angles(0, rad(azar:NextInteger(0, 3) * 90), 0)
		columna("ColumnaMar", cf, 17.5, i % 3 ~= 1) -- las cuatro que no quedan a los lados las rompen sus tentáculos al salir
		local farol = vacio("Farol", V(4, 3, 4), cf * CFrame.new(0, 18.8, 0))
		Obra.luz(farol, AGUA, 40, 1.9)
		Obra.furia(farol, JEFE, VIOLETA)
	end
	for _, d in { { 74, 66 }, { 105, 68 }, { 254, 67 }, { 287, 66 } } do
		columna("ColumnaMarRota", aro(d[1], d[2]) * CFrame.Angles(0, rad(azar:NextInteger(0, 3) * 90), 0), 10.4)
	end
end

-- ===== El galeón y lo demás que se tragó =====
local function hundido()
	local cf = aro(180, 64)
	Obra.traje("GaleonRoto", cf, UNO, nil, function()
		pieza("Escombro", V(48, 2.6, 23), cf * CFrame.new(0, 1.3, 0), ARENA, M.Sand)
		pieza("Casco", V(47, 12, 14.6), cf * CFrame.new(2.4, 6, 3.4), MADERA, M.WoodPlanks)
		pieza("Casco", V(39, 11, 13.6), cf * CFrame.new(3, 17.5, 5), MADERA, M.WoodPlanks)
		adorno(pieza("Mastil", V(2.4, 16, 2.4), cf * CFrame.new(-5, 28, 5) * CFrame.Angles(0, 0, rad(14)), MADERA, M.Wood))
		local bodega = pieza("Bodega", V(12, 7, 1), cf * CFrame.new(-3, 6, -5), AGUA, M.Neon)
		Obra.furia(bodega, JEFE, VIOLETA)
		lumbre(bodega, V(0, 1, -5), AGUA, 46, 2.2)
	end)
	local function cosa(que: string, a: number, r: number, giro: number, tam: Vector3, color: Color3, material: Enum.Material, luz: boolean?)
		local p = aro(a, r) * CFrame.Angles(0, rad(giro), 0)
		Obra.traje(que, p, UNO, nil, function()
			local b = pieza(que, tam, p * CFrame.new(0, tam.Y / 2, 0), color, material)
			if luz then
				lumbre(b, V(0, tam.Y / 2 - 1, 0), AGUA, 26, 1.7)
				Obra.furia(b, JEFE, VIOLETA)
			end
		end)
	end
	for _, d in { { 88, 63, 80 }, { 271, 62, 100 } } do
		local p = aro(d[1], d[2]) * CFrame.Angles(0, rad(d[3]), 0)
		Obra.traje("CostillasMar", p, UNO, nil, function() -- sólo chocan sus puntas: por en medio se pasa corriendo
			for _, c in { { -7.3, 3.2 }, { -8.4, -0.2 }, { -9.3, -3.5 }, { 7.7, 3.2 }, { 8.8, -0.2 }, { 9.3, -3.5 } } do
				pieza("CostillasMar", V(1.4, 11, 1.4), p * CFrame.new(c[1], 5.5, c[2]), HUESO, M.Limestone)
			end
		end)
	end
	for _, d in { { 46, 68, 20 }, { 131, 66, 120 }, { 226, 67, 200 }, { 317, 68, 310 }, { 153, 72, 60 } } do
		cosa("CoralRojo", d[1], d[2], d[3], V(7, 9, 6), CORAL, M.Slate)
	end
	for _, d in { { 37, 70, 15 }, { 118, 63, -40 }, { 242, 64, 30 }, { 325, 70, -20 }, { 13, 71, 10 }, { 347, 71, -15 } } do
		cosa("CoralAbanico", d[1], d[2], d[3], V(7, 8, 1.6), CORAL, M.Slate)
	end
	for _, d in { { 58, 63, 35 }, { 214, 60, -60 } } do
		cosa("AnclaMar", d[1], d[2], d[3], V(8, 11, 3), BRONCE, M.CorrodedMetal)
	end
	for _, d in { { 140, 55, 0 }, { 220, 55, 0 }, { 22, 60, 0 }, { 338, 60, 0 } } do
		cosa("FarolMar", d[1], d[2], d[3], V(1.8, 10.5, 1.8), BRONCE, M.CorrodedMetal, true)
	end
	for _, d in { { 160, 51, 200 }, { 302, 63, 40 }, { 66, 72, 130 } } do
		cosa("TesoroMar", d[1], d[2], d[3], V(8, 3, 6), ARENA, M.Sand)
	end
end

-- Lo que se ve por los arcos: el fondo del mar, a oscuras. Nadie llega ahí.
local function afuera()
	for _, d in { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } } do -- la arena, en cuatro paños alrededor del templo
		local largo = if d[1] == 0 then 300 else 160
		local p = adorno(pieza("Fondo", if d[1] == 0 then V(largo, 4, 70) else V(70, 4, largo), C(d[1] * 115, -5, d[2] * 115), HONDA, M.Sand))
		p.CastShadow = false
	end
	for _, d in { { "LomaMar", 30, 106, 8 }, { "BosqueAlga", 22, 116, 0 }, { "RuinaHonda", 90, 110, -6 }, { "BosqueAlga", 97, 122, 20 }, { "LomaMar", 150, 108, -10 }, { "RuinaHonda", 143, 124, 12 }, { "BosqueAlga", 210, 108, 10 }, { "LomaMar", 218, 122, 0 },
		{ "RuinaHonda", 270, 112, 8 }, { "BosqueAlga", 262, 126, -16 }, { "BosqueAlga", 330, 110, -8 }, { "RuinaHonda", 338, 126, 5 } } :: { { any } } do
		local tam = if d[1] == "LomaMar" then V(36, 6, 12) elseif d[1] == "BosqueAlga" then V(12, 24, 4) else V(18, 20, 6)
		local cf = aro(d[2], d[3], -3) * CFrame.Angles(0, rad(d[4]), 0)
		Obra.traje(d[1], cf, UNO, nil, function()
			local p = adorno(pieza(d[1], tam, cf * CFrame.new(0, tam.Y / 2, 0), HONDA, M.Slate))
			p.CastShadow = false
		end)
	end
end

-- Burbujas que suben del piso; las motas que flotan alrededor de ti las pone cada pantalla (client/Paisaje).
local function aire()
	local burbujas = vacio("Burbujas", V(130, 1, 130), C(0, 1, 0))
	Obra.nube(burbujas, { color = CLARA, color2 = AGUA, tamano = 0.5, tamano2 = 0.7, vida = 8, rapidez = 5, porSegundo = 12, clara = 0.1, brilla = 0.7, cae = 0.8, abre = 12, dibujo = "Burbuja" })
	Obra.furia(burbujas, JEFE, VIOLETA)
end

function Escenario.construir(cf: CFrame): Obra.Adentro
	base = cf
	piso()
	pared()
	columnas()
	hundido()
	afuera()
	aire()
	-- por donde regresas: un hoyo de agua oscura al pie de la pared, con el ojo del abismo girando dentro
	local vuelta = adorno(Obra.cilindro("Remolino", 10, 0.3, C(0, 0.16, 66), rgb(6, 26, 44), M.SmoothPlastic))
	vuelta.CastShadow = false
	Obra.luz(vuelta, AGUA, 30, 2)
	Obra.sello(vacio("Sello", V(13, 0.1, 13), C(0, 0.4, 66)), JEFE, AGUA, VIOLETA, "FxSelloAbismo")
	local salida = vacio("SalidaAbismo", V(9, 8, 9), C(0, 4, 66))
	Obra.nube(salida, { color = CLARA, color2 = AGUA, tamano = 0.5, tamano2 = 0.9, vida = 2.2, rapidez = 6, porSegundo = 12, clara = 0.05, brilla = 1, cae = 5, abre = 10, dibujo = "Burbuja" })
	local llegada = C(0, 4.6, 54)
	salida:SetAttribute("Llegada", llegada.Position) -- aquí no se llega caminando: desde este punto se revisan sus caminos (pruebas/nube/rutas)
	return { sale = salida, llegada = llegada }
end

-- En las ruinas, el barco partido. Ve hacia -Z: por ahí se entra a su bodega.
function Escenario.entrada(cf: CFrame): Obra.Afuera
	local hondo: BasePart
	Obra.traje("BarcoEncallado", cf, UNO, nil, function()
		for _, l in { -1, 1 } do -- los costados y la cubierta: en medio queda la bodega; al pie, la tierra que lo tapa
			pieza("Casco", V(2.6, 16, 32), cf * CFrame.new(l * 7.4, 8, -1), MADERA, M.WoodPlanks)
			pieza("Berma", V(4.4, 2.4, 26), cf * CFrame.new(l * 10.6, 1.2, 0), Obra.Color.Musgo, M.Grass)
		end
		pieza("Casco", V(17.4, 5, 32), cf * CFrame.new(0, 13.5, -1), MADERA, M.WoodPlanks)
		pieza("Casco", V(12.2, 11, 22.6), cf * CFrame.new(0, 5.5, 3.7), MADERA, M.WoodPlanks)
		adorno(pieza("Mastil", V(2, 14, 2), cf * CFrame.new(0, 22, -9.5) * CFrame.Angles(rad(-12), 0, 0), MADERA, M.Wood))
		hondo = adorno(pieza("Bodega", V(12, 10, 0.4), cf * CFrame.new(0, 5.4, -7.9), AGUA, M.Neon))
		lumbre(hondo, V(0, 0, -5), AGUA, 34, 2.4)
		local charco = adorno(pieza("Charco", V(12, 0.2, 9), cf * CFrame.new(0, 0.1, -16), AGUA, M.Neon))
		charco.Transparency, charco.CastShadow = 0.35, false
	end)
	Obra.nube(vacio("Bodega", V(11, 1, 9), cf * CFrame.new(0, 1, -13)), { color = CLARA, color2 = AGUA, tamano = 0.4, tamano2 = 0.6, vida = 2.4, rapidez = 4, porSegundo = 9, clara = 0.05, brilla = 1, cae = 2.4, abre = 14, dibujo = "Burbuja" })
	Obra.marca("EntradaAbismo", cf)
	return { entra = vacio("BajadaAbismo", V(11, 9, 6), cf * CFrame.new(0, 4.5, -11.4)), vuelta = cf * CFrame.new(0, 4.6, -26) }
end

return Escenario
