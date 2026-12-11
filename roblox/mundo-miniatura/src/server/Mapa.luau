--!strict
-- Construye la Sala gigante en versión gris (bloques de colores, sin modelos detallados).
-- Escala: el jugador mide ~5 studs; el sofá ~170; la estantería ~290.
-- Ejes: el sofá está contra la pared del fondo (z = -400) y la estantería contra la pared derecha (x = +400).

local Mapa = {}

export type PuntoMaterial = { material: string, posicion: Vector3 }

export type PuntoEnemigo = { tipo: string, posicion: Vector3 }

-- Interior del castillo del Rey Ácaro (sin contar los muros).
export type Arena = {
	minimo: Vector3,
	maximo: Vector3,
	centro: Vector3,
}

export type Datos = {
	carpeta: Folder,
	aparicion: CFrame,
	materiales: { PuntoMaterial },
	enemigos: { PuntoEnemigo },
	arena: Arena,
	salidaSofa: BasePart,
	cima: BasePart,
	clipInicial: BasePart,
	hormiguero: Vector3, -- donde vive la Capitana Hormiga
	ventana: Vector3, -- por donde entra el Saltamontes Tronador
	llegadaSaltamontes: Vector3,
	cuartelGeneral: Vector3, -- donde marcha el General Cuerda
	rita: Vector3, -- la ranita de los encargos (dentro del campamento)
}

local carpeta: Folder

local function bloque(
	nombre: string,
	tamano: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	padre: Instance?
): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.Size = tamano
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = padre or carpeta
	return p
end

-- Bloque dado por sus esquinas mínima y máxima (más fácil de leer para muebles).
local function caja(nombre: string, minimo: Vector3, maximo: Vector3, color: Color3, material: Enum.Material?): Part
	return bloque(nombre, maximo - minimo, CFrame.new((minimo + maximo) / 2), color, material)
end

-- Tabla inclinada que va de un punto a otro (rampas: lápiz, regla).
local function tabla(nombre: string, desde: Vector3, hasta: Vector3, ancho: number, grosor: number, color: Color3): Part
	local largo = (hasta - desde).Magnitude
	local centro = (desde + hasta) / 2
	return bloque(nombre, Vector3.new(ancho, grosor, largo), CFrame.lookAt(centro, hasta), color)
end

local function letrero(parte: BasePart, texto: string, cara: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Face = cara
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.Parent = parte
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.fromRGB(255, 250, 235)
	t.TextStrokeTransparency = 0.4
	t.Parent = gui
end

local function luz(parte: BasePart, color: Color3, rango: number, brillo: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = rango
	l.Brightness = brillo
	l.Parent = parte
end

local MADERA = Color3.fromRGB(150, 105, 70)
local MADERA_OSCURA = Color3.fromRGB(105, 70, 45)
local TELA_SOFA = Color3.fromRGB(70, 110, 120)
local GRIS_PELUSA = Color3.fromRGB(185, 185, 195)

local function suelo_y_paredes()
	caja("Piso", Vector3.new(-400, -10, -400), Vector3.new(400, 0, 400), Color3.fromRGB(176, 132, 92), Enum.Material.WoodPlanks)
	local pared = Color3.fromRGB(225, 215, 190)
	caja("ParedFondo", Vector3.new(-410, 0, -410), Vector3.new(410, 420, -400), pared)
	caja("ParedFrente", Vector3.new(-410, 0, 400), Vector3.new(410, 420, 410), pared)
	caja("ParedIzquierda", Vector3.new(-410, 0, -400), Vector3.new(-400, 420, 400), pared)
	caja("ParedDerecha", Vector3.new(400, 0, -400), Vector3.new(410, 420, 400), pared)
	-- zócalos
	local zocalo = Color3.fromRGB(245, 240, 230)
	caja("Zocalo", Vector3.new(-400, 0, -400), Vector3.new(400, 14, -398), zocalo)
	caja("Zocalo", Vector3.new(-400, 0, 398), Vector3.new(400, 14, 400), zocalo)
	caja("Zocalo", Vector3.new(-400, 0, -400), Vector3.new(-398, 14, 400), zocalo)
	caja("Zocalo", Vector3.new(398, 0, -400), Vector3.new(400, 14, 400), zocalo)
	-- techo alto para que no se vea el cielo
	caja("Techo", Vector3.new(-410, 420, -410), Vector3.new(410, 430, 410), Color3.fromRGB(240, 238, 230))
	-- puerta cerrada al Baño (próxima zona)
	local puerta = caja("PuertaBano", Vector3.new(-400, 0, 60), Vector3.new(-396, 300, 200), MADERA)
	letrero(puerta, "🚿 Baño\n(próximamente)", Enum.NormalId.Right)
end

-- Sofá con el campamento debajo. Devuelve dónde se aparece y la salida.
local function sofa(): (CFrame, BasePart)
	local x0, x1, z0, z1 = -140, 140, -392, -248
	local alto_patas = 30
	for _, px in { x0, x1 - 14 } do
		for _, pz in { z0, z1 - 14 } do
			caja("PataSofa", Vector3.new(px, 0, pz), Vector3.new(px + 14, alto_patas, pz + 14), MADERA_OSCURA)
		end
	end
	caja("AsientoSofa", Vector3.new(x0, alto_patas, z0), Vector3.new(x1, 72, z1), TELA_SOFA, Enum.Material.Fabric)
	caja("CojinSofa", Vector3.new(x0 + 30, 72, z0 + 40), Vector3.new(-2, 86, z1), Color3.fromRGB(85, 130, 140), Enum.Material.Fabric)
	caja("CojinSofa", Vector3.new(2, 72, z0 + 40), Vector3.new(x1 - 30, 86, z1), Color3.fromRGB(85, 130, 140), Enum.Material.Fabric)
	caja("RespaldoSofa", Vector3.new(x0, 72, z0), Vector3.new(x1, 175, z0 + 40), TELA_SOFA, Enum.Material.Fabric)
	caja("BrazoSofa", Vector3.new(x0, 72, z0), Vector3.new(x0 + 30, 115, z1), TELA_SOFA, Enum.Material.Fabric)
	caja("BrazoSofa", Vector3.new(x1 - 30, 72, z0), Vector3.new(x1, 115, z1), TELA_SOFA, Enum.Material.Fabric)
	-- faldón de tela: deja una "cueva" de 18 studs de alto bajo el sofá
	local falda = Color3.fromRGB(60, 95, 105)
	caja("FaldonSofa", Vector3.new(x0, 18, z1 - 2), Vector3.new(x1, alto_patas, z1), falda, Enum.Material.Fabric)
	caja("FaldonSofa", Vector3.new(x0, 18, z0), Vector3.new(x0 + 2, alto_patas, z1), falda, Enum.Material.Fabric)
	caja("FaldonSofa", Vector3.new(x1 - 2, 18, z0), Vector3.new(x1, alto_patas, z1), falda, Enum.Material.Fabric)

	-- Campamento: suelo un poco más oscuro, taller y luces cálidas
	caja("SueloCampamento", Vector3.new(x0 + 4, 0, z0 + 4), Vector3.new(x1 - 4, 0.3, z1 - 4), Color3.fromRGB(150, 112, 80), Enum.Material.WoodPlanks)
	local taller = caja("Taller", Vector3.new(-80, 0, -345), Vector3.new(-45, 9, -325), Color3.fromRGB(200, 60, 50))
	letrero(taller, "🔨 TALLER", Enum.NormalId.Back)
	luz(taller, Color3.fromRGB(255, 200, 140), 70, 1.5)
	-- carrete de hilo como asiento
	local carrete = bloque("Carrete", Vector3.new(10, 14, 14), CFrame.new(-25, 5, -330) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(90, 140, 240))
	carrete.Shape = Enum.PartType.Cylinder
	-- bolas de pelusa de decoración (no se recogen)
	local azar = Random.new(7)
	for _ = 1, 16 do
		local px = azar:NextNumber(x0 + 12, x1 - 12)
		local pz = if azar:NextNumber() < 0.5 then azar:NextNumber(z0 + 6, z0 + 22) else azar:NextNumber(z0 + 6, z1 - 8)
		if math.abs(pz - (z1 - 8)) > 20 or math.abs(px) > 40 then
			local r = azar:NextNumber(5, 10)
			local bola = bloque("BolaPelusa", Vector3.new(r, r, r), CFrame.new(px, r / 2 - 1, pz), GRIS_PELUSA, Enum.Material.Fabric)
			bola.Shape = Enum.PartType.Ball
		end
	end
	local lampara = caja("LuzCampamento", Vector3.new(40, 0, -360), Vector3.new(44, 12, -356), Color3.fromRGB(255, 230, 150), Enum.Material.Neon)
	luz(lampara, Color3.fromRGB(255, 220, 150), 90, 1.2)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "AparicionCampamento"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Duration = 0 -- sin campo de fuerza: el campamento ya es zona segura
	local aparicion = CFrame.lookAt(Vector3.new(0, 0.5, -335), Vector3.new(0, 0.5, -300))
	spawn.CFrame = aparicion
	spawn.Color = Color3.fromRGB(120, 200, 120)
	spawn.Material = Enum.Material.Fabric
	spawn.Parent = carpeta

	local salida = caja("SalidaSofa", Vector3.new(-20, 0, z1 + 4), Vector3.new(20, 0.2, z1 + 8), Color3.fromRGB(170, 130, 95))
	salida.CanCollide = false
	salida.Transparency = 1
	return aparicion + Vector3.new(0, 3, 0), salida
end

local function alfombra_y_mesa()
	caja("Alfombra", Vector3.new(-170, 0, -110), Vector3.new(170, 1, 130), Color3.fromRGB(170, 50, 55), Enum.Material.Fabric)
	caja("BordeAlfombra", Vector3.new(-160, 1, -100), Vector3.new(160, 1.2, 120), Color3.fromRGB(200, 150, 70), Enum.Material.Fabric)
	-- mesa de centro
	local x0, x1, z0, z1 = -90, 90, -40, 60
	for _, px in { x0, x1 - 8 } do
		for _, pz in { z0, z1 - 8 } do
			caja("PataMesa", Vector3.new(px, 1, pz), Vector3.new(px + 8, 72, pz + 8), MADERA_OSCURA)
		end
	end
	caja("Mesa", Vector3.new(x0 - 4, 72, z0 - 4), Vector3.new(x1 + 4, 78, z1 + 4), MADERA)
	-- un lápiz apoyado sirve de rampa para subir a la mesa
	tabla("Lapiz", Vector3.new(250, 1, 10), Vector3.new(x1 + 2, 78, 10), 9, 3, Color3.fromRGB(245, 200, 60))
	-- revistas apiladas en la mesa
	caja("Revista", Vector3.new(-70, 78, -20), Vector3.new(-20, 81, 30), Color3.fromRGB(80, 160, 200))
	caja("Revista", Vector3.new(-65, 81, -15), Vector3.new(-25, 84, 22), Color3.fromRGB(230, 120, 60))
end

-- Estantería: se escala libro por libro. Cada piso sube 70 studs con 14 libros de 5.
-- Las escaleras van en zigzag por dos carriles y cada tabla tiene un hueco sobre su escalera.
local function estanteria(): BasePart
	local xa0, xa1 = 334, 365 -- carril A
	local xb0, xb1 = 365, 396 -- carril B
	local z0, z1 = -110, 110
	local pisos = { 10, 80, 150, 220, 290 }
	local colores = {
		Color3.fromRGB(200, 70, 70),
		Color3.fromRGB(70, 120, 200),
		Color3.fromRGB(240, 190, 70),
		Color3.fromRGB(90, 170, 100),
		Color3.fromRGB(160, 90, 170),
		Color3.fromRGB(230, 130, 70),
	}
	caja("FondoEstante", Vector3.new(396, 0, z0 - 4), Vector3.new(400, 300, z1 + 4), MADERA_OSCURA)
	caja("LadoEstante", Vector3.new(330, 0, z0 - 4), Vector3.new(400, 300, z0), MADERA_OSCURA)
	caja("LadoEstante", Vector3.new(330, 0, z1), Vector3.new(400, 300, z1 + 4), MADERA_OSCURA)
	caja("BaseEstante", Vector3.new(330, 0, z0), Vector3.new(396, pisos[1], z1), MADERA)
	-- primer escalón desde el piso
	caja("Libro", Vector3.new(312, 0, -104), Vector3.new(330, 5, -86), colores[1])

	local huecos: { [number]: { carril: string, desde: number, hasta: number } } = {}
	for nivel = 1, 4 do
		local base = pisos[nivel]
		local sube = nivel % 2 == 1 -- impares suben hacia +z por el carril A; pares hacia -z por el carril B
		local cx0, cx1 = if sube then xa0 else xb0, if sube then xa1 else xb1
		for i = 1, 14 do
			local za = if sube then -102 + 8 * (i - 1) else 102 - 8 * i
			local alto = 5 * i
			caja("Libro", Vector3.new(cx0 + 1, base, za), Vector3.new(cx1 - 1, base + alto, za + 8), colores[(i + nivel) % #colores + 1])
		end
		-- hueco en la tabla de arriba sobre los últimos 6 libros
		if sube then
			huecos[nivel + 1] = { carril = "A", desde = -102 + 8 * 8 - 2, hasta = -102 + 8 * 14 } -- la tabla toca el último libro
		else
			huecos[nivel + 1] = { carril = "B", desde = 102 - 8 * 14, hasta = 102 - 8 * 8 + 2 }
		end
	end
	for nivel = 2, 5 do
		local y = pisos[nivel]
		local h = huecos[nivel]
		for _, carril in { "A", "B" } do
			local cx0, cx1 = if carril == "A" then 330 else xb0, if carril == "A" then xa1 else xb1
			if h and h.carril == carril then
				caja("TablaEstante", Vector3.new(cx0, y - 4, z0), Vector3.new(cx1, y, h.desde), MADERA)
				caja("TablaEstante", Vector3.new(cx0, y - 4, h.hasta), Vector3.new(cx1, y, z1), MADERA)
			else
				caja("TablaEstante", Vector3.new(cx0, y - 4, z0), Vector3.new(cx1, y, z1), MADERA)
			end
		end
	end

	-- Arriba: la Lente del rayo encogedor, encerrada por el Rey Ácaro
	local cima = caja("CimaEstanteria", Vector3.new(340, 290, 50), Vector3.new(390, 290.2, 100), MADERA)
	cima.CanCollide = false
	cima.Transparency = 1
	local lente = bloque("Lente", Vector3.new(2, 14, 14), CFrame.new(365, 300, 85) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(120, 255, 220), Enum.Material.Neon)
	lente.Shape = Enum.PartType.Cylinder
	luz(lente, Color3.fromRGB(120, 255, 220), 60, 3)
	local columna = bloque("BrilloLente", Vector3.new(160, 10, 10), CFrame.new(365, 380, 85) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(120, 255, 220), Enum.Material.Neon)
	columna.Shape = Enum.PartType.Cylinder
	columna.Transparency = 0.75
	columna.CanCollide = false
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		bloque("BarrotePelusa", Vector3.new(1.5, 24, 1.5), CFrame.new(365 + math.cos(a) * 12, 302, 85 + math.sin(a) * 12), GRIS_PELUSA, Enum.Material.Fabric)
	end
	local aviso = caja("CartelRey", Vector3.new(345, 290, 66), Vector3.new(385, 300, 67), MADERA_OSCURA)
	letrero(aviso, "👑 Propiedad del REY ÁCARO", Enum.NormalId.Front)
	return cima
end

local function decoracion()
	-- calcetín olvidado: una loma blanda
	caja("Calcetin", Vector3.new(-330, 0, 150), Vector3.new(-230, 12, 200), Color3.fromRGB(240, 240, 245), Enum.Material.Fabric)
	caja("Calcetin", Vector3.new(-330, 0, 200), Vector3.new(-300, 12, 260), Color3.fromRGB(240, 240, 245), Enum.Material.Fabric)
	-- maceta
	local maceta = bloque("Maceta", Vector3.new(60, 70, 70), CFrame.new(-340, 30, -330) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(190, 100, 60))
	maceta.Shape = Enum.PartType.Cylinder
	local hoja = bloque("Planta", Vector3.new(90, 90, 90), CFrame.new(-340, 100, -330), Color3.fromRGB(70, 150, 70), Enum.Material.Grass)
	hoja.Shape = Enum.PartType.Ball
	-- bloque de juguete con letra
	local cubo = caja("CuboJuguete", Vector3.new(200, 0, 220), Vector3.new(240, 40, 260), Color3.fromRGB(80, 170, 230))
	letrero(cubo, "A", Enum.NormalId.Front)
	-- moneda perdida bajo la mesa (decoración por ahora)
	local moneda = bloque("MonedaPerdida", Vector3.new(1.5, 14, 14), CFrame.new(-140, 1.8, 200) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 190, 70), Enum.Material.Metal)
	moneda.Shape = Enum.PartType.Cylinder
	-- lámpara de pie para iluminar la sala
	caja("Lampara", Vector3.new(-380, 0, 360), Vector3.new(-370, 330, 370), MADERA_OSCURA)
	local foco = caja("FocoLampara", Vector3.new(-395, 330, 345), Vector3.new(-355, 350, 385), Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
	luz(foco, Color3.fromRGB(255, 235, 200), 60, 1)
end

-- Hormiguero junto a la maceta: un montículo de tierra con la entrada al nido.
-- Devuelve el punto del suelo donde espera la Capitana Hormiga.
local function hormiguero(): Vector3
	local tierra = Color3.fromRGB(120, 85, 55)
	local monticulo = bloque("Hormiguero", Vector3.new(44, 44, 44), CFrame.new(-340, -10, -250), tierra, Enum.Material.Ground)
	monticulo.Shape = Enum.PartType.Ball
	local cima = bloque("Hormiguero", Vector3.new(22, 22, 22), CFrame.new(-342, 8, -252), Color3.fromRGB(105, 75, 50), Enum.Material.Ground)
	cima.Shape = Enum.PartType.Ball
	local boca = bloque("BocaHormiguero", Vector3.new(1, 9, 9), CFrame.new(-320, 4, -246) * CFrame.Angles(0, math.rad(-20), 0), Color3.fromRGB(25, 18, 12))
	boca.CanCollide = false
	-- granitos de tierra alrededor
	local azar = Random.new(5)
	for _ = 1, 14 do
		local a = azar:NextNumber(0, math.pi * 2)
		local d = azar:NextNumber(24, 36)
		local r = azar:NextNumber(2, 4)
		local g = bloque("Tierra", Vector3.new(r, r, r), CFrame.new(-340 + math.cos(a) * d, r / 2 - 0.5, -250 + math.sin(a) * d), tierra, Enum.Material.Ground)
		g.Shape = Enum.PartType.Ball
		g.CanCollide = false
	end
	local cartel = caja("CartelHormiguero", Vector3.new(-300, 0, -276), Vector3.new(-299, 14, -260), MADERA_OSCURA)
	letrero(cartel, "🐜 Hormiguero de la CAPITANA", Enum.NormalId.Right)
	return Vector3.new(-290, 1, -230)
end

-- Rincón de juguetes junto al cubo: el cuartel del General Cuerda.
local function cuartel(): Vector3
	local centro = Vector3.new(250, 1, 300)
	local colores = { Color3.fromRGB(230, 80, 80), Color3.fromRGB(250, 210, 70), Color3.fromRGB(90, 190, 110), Color3.fromRGB(150, 100, 210) }
	local letras = { "B", "C", "D", "E" }
	for i, p in { { 300, 340 }, { 190, 350 }, { 315, 255 }, { 200, 300 } } do
		local bloqueJ = caja("BloqueJuguete", Vector3.new(p[1] - 6, 0, p[2] - 6), Vector3.new(p[1] + 6, 12, p[2] + 6), colores[i])
		letrero(bloqueJ, letras[i], Enum.NormalId.Front)
	end
	-- tambor de juguete y bandera
	local tambor = bloque("Tambor", Vector3.new(10, 14, 14), CFrame.new(280, 5, 370) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(220, 60, 60))
	tambor.Shape = Enum.PartType.Cylinder
	caja("Asta", Vector3.new(229, 0, 369), Vector3.new(231, 40, 371), MADERA_OSCURA)
	local bandera = caja("Bandera", Vector3.new(231, 28, 369.5), Vector3.new(251, 40, 370.5), Color3.fromRGB(60, 90, 200))
	letrero(bandera, "🪖 Cuartel del General", Enum.NormalId.Front)
	return centro
end

-- Ventana en la pared del frente: por ahí entra el Saltamontes Tronador.
local function ventana(): Vector3
	local marco = Color3.fromRGB(245, 245, 240)
	local x0, x1, y0, y1 = -230, -70, 160, 300
	caja("MarcoVentana", Vector3.new(x0 - 6, y0 - 6, 396), Vector3.new(x1 + 6, y0, 400), marco)
	caja("MarcoVentana", Vector3.new(x0 - 6, y1, 396), Vector3.new(x1 + 6, y1 + 6, 400), marco)
	caja("MarcoVentana", Vector3.new(x0 - 6, y0, 396), Vector3.new(x0, y1, 400), marco)
	caja("MarcoVentana", Vector3.new(x1, y0, 396), Vector3.new(x1 + 6, y1, 400), marco)
	caja("MarcoVentana", Vector3.new(-153, y0, 397), Vector3.new(-147, y1, 400), marco)
	local vidrio = caja("Vidrio", Vector3.new(x0, y0, 398), Vector3.new(x1, y1, 399), Color3.fromRGB(170, 215, 255), Enum.Material.Glass)
	vidrio.Transparency = 0.6
	-- alféizar ancho: ahí se asoma el saltamontes antes de entrar
	caja("Alfeizar", Vector3.new(x0 - 10, y0 - 10, 380), Vector3.new(x1 + 10, y0 - 6, 400), marco)
	return Vector3.new(-150, y0 - 6, 388)
end

-- Dónde aparecen materiales. Unos cuantos dentro del campamento para la primera misión.
local function puntos_de_materiales(): { PuntoMaterial }
	local puntos: { PuntoMaterial } = {}
	local function agregar(material: string, x: number, y: number, z: number)
		table.insert(puntos, { material = material, posicion = Vector3.new(x, y, z) })
	end
	-- campamento: suficiente pelusa e hilo para el primer nido (con lo de afuera)
	for i, x in { -110, -90, 60, 80, 105, 120 } do
		agregar("Pelusa", x, 1.5, -280 - (i % 3) * 18)
	end
	agregar("Hilo", -120, 1.5, -300)
	agregar("Hilo", 110, 1.5, -360)

	local azar = Random.new(2026)
	local cuantos = { Pelusa = 26, Hilo = 14, Clips = 12, Botones = 14 }
	local orden = { "Pelusa", "Hilo", "Clips", "Botones" }
	for _, material in orden do
		local n = 0
		local intentos = 0
		while n < cuantos[material] and intentos < 500 do
			intentos += 1
			local x, z = azar:NextNumber(-380, 310), azar:NextNumber(-230, 380)
			local libre = not (x > -100 and x < 100 and z > -50 and z < 70) -- no bajo las patas de la mesa
				and not (x > -360 and x < -300 and z > -370 and z < -290) -- maceta
				and not (x > 195 and x < 245 and z > 215 and z < 265) -- cubo
				and not (x > -335 and x < -225 and z > 145 and z < 265) -- calcetín
				and not (x > 160 and z < -105) -- castillo del Rey Ácaro
				and not (x > -370 and x < -310 and z > -280 and z < -220) -- hormiguero
			if libre then
				local y = if math.abs(x) < 170 and z > -110 and z < 130 then 2.5 else 1.5
				agregar(material, x, y, z)
				n += 1
			end
		end
	end
	-- pelusa sobre el calcetín
	agregar("Pelusa", -280, 13.5, 175)
	agregar("Pelusa", -315, 13.5, 230)
	-- premios en lugares altos
	agregar("Botones", -40, 79.5, 40)
	agregar("Botones", 50, 79.5, -20)
	agregar("Clips", 0, 79.5, 10)
	agregar("Hilo", 350, 81.5, 80)
	agregar("Botones", 380, 151.5, -80)
	agregar("Clips", 350, 221.5, 90)
	agregar("Botones", 380, 291.5, -60)
	agregar("Botones", 350, 291.5, -40)
	return puntos
end

local function puntos_de_enemigos(): { PuntoEnemigo }
	local puntos: { PuntoEnemigo } = {}
	local function agregar(tipo: string, x: number, z: number)
		table.insert(puntos, { tipo = tipo, posicion = Vector3.new(x, 1, z) })
	end
	-- hormigas en parejas
	for _, p in { { -200, -150 }, { 220, -40 }, { -250, 40 }, { 230, 80 }, { -100, 200 }, { 120, 250 }, { -300, 300 }, { 330, 170 }, { 0, 330 } } do
		agregar("Hormiga", p[1], p[2])
		agregar("Hormiga", p[1] + 10, p[2] + 6)
	end
	-- ácaros saltarines: uno cerca del castillo para practicar antes del jefe
	for _, p in { { -220, -60 }, { 80, 180 }, { -150, 320 }, { 270, -70 }, { -320, 120 } } do
		agregar("Acaro", p[1], p[2])
	end
	-- pececillos de plata
	for _, p in { { 150, 150 }, { -150, -70 }, { 280, 200 } } do
		agregar("Pececillo", p[1], p[2])
	end
	-- pulgas en grupos de 4
	for _, p in { { -280, 100 }, { 60, 300 }, { -60, 260 } } do
		for i = 0, 3 do
			agregar("Pulga", p[1] + (i % 2) * 8, p[2] + math.floor(i / 2) * 8)
		end
	end
	-- arañas de rincón
	for _, p in { { -370, -30 }, { 370, 300 }, { -340, 380 }, { 160, 370 } } do
		agregar("Arana", p[1], p[2])
	end
	-- escarabajos de alfombra
	for _, p in { { -60, 100 }, { 110, -90 }, { -200, 230 } } do
		agregar("Escarabajo", p[1], p[2])
	end
	return puntos
end

-- Castillo de pelusa del Rey Ácaro, junto a la estantería. Muros altos (no se saltan)
-- y una sola entrada al norte. El jefe se marea cuando su bola choca contra un muro.
local function castillo(): Arena
	local x0, x1, z0, z1 = 170, 330, -250, -120
	local grosor, alto = 8, 24
	local puerta0, puerta1 = 235, 265
	local gris = Color3.fromRGB(175, 172, 180)
	caja("MuroCastillo", Vector3.new(x0, 0, z0), Vector3.new(x1, alto, z0 + grosor), gris, Enum.Material.Fabric)
	caja("MuroCastillo", Vector3.new(x0, 0, z0), Vector3.new(x0 + grosor, alto, z1), gris, Enum.Material.Fabric)
	caja("MuroCastillo", Vector3.new(x1 - grosor, 0, z0), Vector3.new(x1, alto, z1), gris, Enum.Material.Fabric)
	caja("MuroCastillo", Vector3.new(x0, 0, z1 - grosor), Vector3.new(puerta0, alto, z1), gris, Enum.Material.Fabric)
	caja("MuroCastillo", Vector3.new(puerta1, 0, z1 - grosor), Vector3.new(x1, alto, z1), gris, Enum.Material.Fabric)
	-- bolas de pelusa encima de los muros y torres en las esquinas
	local azar = Random.new(11)
	local function bolaPelusa(pos: Vector3, d: number)
		local b = bloque("PelusaCastillo", Vector3.new(d, d, d), CFrame.new(pos), Color3.fromRGB(195, 192, 200), Enum.Material.Fabric)
		b.Shape = Enum.PartType.Ball
	end
	for x = x0 + 6, x1 - 6, 14 do
		bolaPelusa(Vector3.new(x, alto + 2, z0 + 4), azar:NextNumber(9, 13))
		if x < puerta0 - 6 or x > puerta1 + 6 then
			bolaPelusa(Vector3.new(x, alto + 2, z1 - 4), azar:NextNumber(9, 13))
		end
	end
	for z = z0 + 6, z1 - 6, 14 do
		bolaPelusa(Vector3.new(x0 + 4, alto + 2, z), azar:NextNumber(9, 13))
		bolaPelusa(Vector3.new(x1 - 4, alto + 2, z), azar:NextNumber(9, 13))
	end
	for _, esquina in { { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } } do
		for i = 0, 2 do
			bolaPelusa(Vector3.new(esquina[1], alto + 6 + i * 9, esquina[2]), 16 - i * 3)
		end
	end
	-- arco de la entrada con letrero
	local arco = caja("ArcoCastillo", Vector3.new(puerta0 - 4, alto, z1 - grosor), Vector3.new(puerta1 + 4, alto + 10, z1), gris, Enum.Material.Fabric)
	letrero(arco, "👑 Castillo del Rey Ácaro", Enum.NormalId.Front)
	-- suelo polvoriento
	caja("SueloCastillo", Vector3.new(x0 + grosor, 0, z0 + grosor), Vector3.new(x1 - grosor, 0.4, z1 - grosor), Color3.fromRGB(160, 150, 140), Enum.Material.Sand)
	local marca = caja("CastilloRey", Vector3.new(puerta0, 0, z1 + 2), Vector3.new(puerta1, 0.2, z1 + 6), gris)
	marca.CanCollide = false
	marca.Transparency = 1
	return {
		minimo = Vector3.new(x0 + grosor, 0, z0 + grosor),
		maximo = Vector3.new(x1 - grosor, 40, z1 - grosor),
		centro = Vector3.new((x0 + x1) / 2, 0.4, (z0 + z1) / 2),
	}
end

function Mapa.construir(): Datos
	local f = Instance.new("Folder")
	f.Name = "Mapa"
	f.Parent = workspace
	carpeta = f

	suelo_y_paredes()
	local aparicion, salida = sofa()
	alfombra_y_mesa()
	local cima = estanteria()
	local arena = castillo()
	decoracion()
	local nido = hormiguero()
	local puntoVentana = ventana()
	local puntoCuartel = cuartel()

	local clip = bloque("ClipInicial", Vector3.new(0.5, 1.2, 3), CFrame.new(0, 1.5, -312) * CFrame.Angles(0, math.rad(30), math.rad(70)), Color3.fromRGB(200, 210, 225), Enum.Material.Metal)
	clip.CanCollide = false
	local brillo = Instance.new("Sparkles")
	brillo.SparkleColor = Color3.fromRGB(255, 255, 200)
	brillo.Parent = clip
	luz(clip, Color3.fromRGB(255, 255, 210), 12, 2)

	return {
		carpeta = f,
		aparicion = aparicion,
		materiales = puntos_de_materiales(),
		enemigos = puntos_de_enemigos(),
		arena = arena,
		salidaSofa = salida,
		cima = cima,
		clipInicial = clip,
		hormiguero = nido,
		ventana = puntoVentana,
		llegadaSaltamontes = Vector3.new(-150, 1, 260),
		cuartelGeneral = puntoCuartel,
		rita = Vector3.new(80, 0.3, -268),
	}
end

return Mapa
