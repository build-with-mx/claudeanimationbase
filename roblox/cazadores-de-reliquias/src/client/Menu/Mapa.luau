--!strict
-- Pestaña Mapa: el mundo entero, pintado. Se recorre con el dedo; ves dónde estás, qué jefe vive en cada lugar y de qué nivel es cada
-- campamento (verde: a tu medida; amarillo: te va a costar; rojo: peligroso). Tocas un lugar y a la derecha sale su ficha, con el botón que te
-- guía hasta él por el piso (Rastro). También ves a tus compañeros de fiesta y a tus amigos. Sus otras partes son AMIGOS (quién está en la
-- partida, tu fiesta) y SECRETOS: las pistas de las armas escondidas.
-- El dibujo y dónde está cada cosa en él los hace modelos/mapa.py (LaminaMapa). Aquí no salen los cofres ni los lugares secretos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Sitios = require(Compartido:WaitForChild("Sitios"))
local Fiesta = require(script.Parent.Parent:WaitForChild("Fiesta"))
local Idioma = require(script.Parent.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent.Parent:WaitForChild("Interfaz"))
local Piezas = require(script.Parent.Parent:WaitForChild("Piezas"))
local Rastro = require(script.Parent.Parent:WaitForChild("Rastro"))
local Amigos = require(script.Parent:WaitForChild("Amigos"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local LaminaMapa = require(script.Parent:WaitForChild("LaminaMapa"))
local Secretos = require(script.Parent:WaitForChild("Secretos"))
local num = Datos.num

local yo = Players.LocalPlayer
local Mapa = {}

local ANCHO, ALTO = 480, 624 -- lo que mide el mapa, en puntos: 240 × 312 cuadritos de 4 studs
local AIRE = 26 -- lo que se deja libre arriba: ahí van montados los botones de las dos mitades
local CUADRO = 0.35 -- lo que dura cada uno de sus cuatro dibujos
local HOJAS = { "MapaMundo", "MapaMundoB" } -- dos dibujos en cada imagen, uno junto al otro
local VERDE, AMBAR, ROJO = Kit.VERDE, Kit.ORO, Kit.ROJO

type Lugar = { centro: { number }, placa: { number }, caja: { number } }
local vista = "mundo" -- "amigos" o "secretos"
local elegido: string? = nil -- el lugar de la ficha

function Mapa.ayuda(): { string }
	return {
		"Desliza el mapa con el dedo y toca un lugar para ver su ficha. La flecha blanca eres tú.",
		"El número es el nivel que conviene tener: verde, a tu medida; amarillo, te va a costar; rojo, peligroso.",
		"GUÍAME enciende flechas de luz en el piso: síguelas y te llevan hasta ahí. Se apagan al llegar.",
		"Las placas con corona son jefes. Los de las orillas viven muy lejos: se entra por su puerta, y ahí te lleva la guía.",
		"Abajo está la zona roja: ahí otros jugadores te pueden atacar.",
		"En AMIGOS invitas a tu fiesta: entre ustedes no se hacen daño. En el mapa, las flechas turquesa son tus compañeros y las doradas, tus amigos.",
		"En SECRETOS hay armas clavadas en lugares escondidos, con una pista cada una. No salen en cofres: hay que encontrarlas, ser digno y sacarlas a jalones. Una está viva: despierta y hay que vencerla.",
	}
end

-- ===== Cuentas =====
local function en(x: number, z: number): (number, number) -- de studs a puntos del mapa
	return ANCHO / 2 + x / 2, 360 + z / 2
end
local conocido = Datos.conocido
local function letraDe(nivel: number): string -- de qué color va su placa
	local de = nivel - num("Nivel")
	return if de <= 0 then "V" elseif de <= 3 then "A" else "R"
end
-- Dónde va alguien, en puntos del mapa, y hacia dónde ve (0: arriba, y sigue como el reloj).
local function lugarDe(c: Model?): (number?, number?, number)
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not (r and r:IsA("BasePart")) then
		return nil, nil, 0
	end
	local v = r.CFrame.LookVector
	local rumbo = math.floor(math.atan2(v.X, -v.Z) / (math.pi / 4) + 0.5) % 8
	local lejos = Sitios.aparte(r.Position)
	if lejos then -- en la estampa de ese lugar
		for _, s in Sitios.EnMapa do
			local q = LaminaMapa.Lugares[s.id]
			if s.zona == lejos and q then
				return q.caja[1] * 2 + 20, q.caja[4] * 2 - 20, rumbo
			end
		end
		return nil, nil, rumbo
	end
	local x, y = en(r.Position.X, r.Position.Z)
	return math.clamp(x, 8, ANCHO - 8), math.clamp(y, 8, ALTO - 8), rumbo
end

-- ===== Piezas de su lámina =====
local COLOR: { [string]: Color3 } = { V = VERDE, A = AMBAR, R = ROJO } -- si la lámina no llega, cada placa deja su color
local function vestir(i: ImageLabel, nombre: string)
	local q, hoja = LaminaMapa.Piezas[nombre], Imagenes.de("UiMapa")
	if q and hoja then
		i.Image = hoja
		i.ImageRectOffset, i.ImageRectSize = Vector2.new(q[1], q[2]), Vector2.new(q[3], q[4])
	else
		i.BackgroundTransparency = 0
		i.BackgroundColor3 = COLOR[string.sub(nombre, -1)] or Kit.TURQUESA
	end
end
local function pieza(padre: Instance, nombre: string, cx: number, cy: number, ancho: number?): ImageLabel -- centrada en ese punto
	local q = LaminaMapa.Piezas[nombre]
	local w, h = ancho or (if q then q[3] else 20), if q then q[4] else 20
	local i = Instance.new("ImageLabel")
	i.Name = nombre
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	i.ResampleMode = Enum.ResamplerMode.Pixelated
	Kit.lugar(i, math.floor(cx - w / 2 + 0.5), math.floor(cy - h / 2 + 0.5), w, h)
	vestir(i, nombre)
	i.Parent = padre
	return i
end
-- La placa del nivel de un lugar.
local function placa(padre: Instance, s: Sitios.Sitio, cx: number, cy: number): ImageLabel
	local t = tostring(s.nivel)
	local p = pieza(padre, (if s.clase == "jefe" then "Jefe" else "Nivel") .. #t .. letraDe(s.nivel), cx, cy)
	p.Name = "Placa"
	local w, h = p.Size.X.Offset / Kit.E, p.Size.Y.Offset / Kit.E
	Kit.arcade(p, t, 1, if s.clase == "jefe" then h - 20 else (h - 16) / 2, w, 16, Kit.BLANCO, "centro")
	return p
end
-- Un pedazo del mapa (en puntos, desde x, y), a tantas veces su tamaño y con sus cuatro cuadros corriendo.
local function pintura(l: Kit.Limpia, padre: Instance, px: number, py: number, w: number, h: number, x: number, y: number, veces: number): Frame
	local marco = Kit.caja(padre, px, py, w, h)
	marco.Name = "Pintura"
	marco.ClipsDescendants = true
	local nota = Kit.texto(marco, "El mapa se está bajando…", 0, h / 2 - 12, w, 24, 20, Kit.PAPEL, "centro") -- la primera vez, con internet lento
	nota.Name = "Bajando"
	local hojas: { ImageLabel } = {}
	for i, nombre in HOJAS do
		local id = Imagenes.de(nombre)
		local m = Instance.new("ImageLabel")
		m.Name = nombre
		m.BorderSizePixel = 0
		m.BackgroundColor3, m.BackgroundTransparency = Kit.PAPEL, if id then 1 else 0
		m.Image = id or ""
		m.ImageRectSize = Vector2.new(w / veces, h / veces)
		m.ImageRectOffset = Vector2.new(x, y)
		m.ResampleMode = Enum.ResamplerMode.Pixelated
		m.Visible = i == 1
		Kit.lugar(m, 0, 0, w, h)
		m.Parent = marco
		hojas[i] = m
	end
	local va = 0
	l.cada(function(_, ahora)
		local n = math.floor(ahora / CUADRO) % 4
		if n ~= va then
			va = n
			local i = n // 2 + 1
			hojas[i].ImageRectOffset = Vector2.new(x + n % 2 * ANCHO, y)
			hojas[2].Visible = i == 2 -- encima de la otra: si todavía no baja, se sigue viendo ésa
		end
		nota.Visible = hojas[1].Image ~= "" and not hojas[1].IsLoaded
	end)
	return marco
end

-- ===== El mapa =====
local quedo: number? = nil -- hasta dónde lo habían bajado (si se repinta, no brinca)
local enfocar: ((s: Sitios.Sitio) -> ())? = nil -- lleva el mapa a un lugar y le pone la señal
local function pintarMundo(ctx: Kit.Ctx, f: Frame, l: Kit.Limpia, w: number, h: number, elegir: (string) -> ())
	Kit.pieza(f, "Losa", 0, 0, w, h)
	local vw, vh = w - 16, h - 16
	local libre = vw >= ANCHO - 20 -- cabe a lo ancho (las orillas del papel pueden asomar un poco menos)
	local s = Kit.lista(f, 8, 8, vw, vh, ALTO + AIRE)
	s.Name = "Mundo"
	s.BackgroundTransparency, s.BackgroundColor3 = 0, Kit.TINTA
	local x0 = if libre then math.floor((vw - ANCHO) / 2) else 0
	if not libre then
		s.ScrollingDirection = Enum.ScrollingDirection.XY
		s.CanvasSize = UDim2.fromOffset(Kit.px(ANCHO), Kit.px(ALTO + AIRE))
	end
	pintura(l, s, x0, AIRE, ANCHO, ALTO, 0, 0, 1)
	local capa = Kit.caja(s, x0, AIRE, ANCHO, ALTO)
	capa.Name = "Marcas"
	capa.ZIndex = 2

	-- los nombres de las tres zonas
	for zona, nombre in { Ruinas = "RUINAS", Refugio = "REFUGIO", ZonaRoja = "ZONA ROJA" } :: { [string]: string } do
		local q = LaminaMapa.Liston[zona]
		if q then
			local roja = zona == "ZonaRoja"
			nombre = Idioma.di(nombre)
			local ancho = Kit.largo(nombre) + 44
			local i = pieza(capa, if roja then "ListonRojo" else "Liston", q[1] * 2, q[2] * 2, ancho)
			i.ScaleType = Enum.ScaleType.Slice
			i.SliceCenter = Rect.new(24, 2, 48, i.ImageRectSize.Y - 2)
			i.SliceScale = Kit.E
			Kit.titulo(i, nombre, 1, 5, ancho, if roja then Kit.ORO_CLARO else Kit.CAFE)
		end
	end

	-- el camino por el que te está guiando
	local huellas = Kit.caja(capa, 0, 0, ANCHO, ALTO)
	huellas.Name = "Camino"
	local pintado: { Vector3 }? = nil
	local function trazar()
		local camino = if Rastro.a() then Rastro.camino() else {}
		if camino == pintado then
			return
		end
		pintado = camino
		huellas:ClearAllChildren()
		local ax, ay = -99, -99
		for _, p in camino do
			local x, y = en(p.X, p.Z)
			if (x - ax) ^ 2 + (y - ay) ^ 2 >= 100 then
				ax, ay = x, y
				x, y = math.floor(x / 2) * 2, math.floor(y / 2) * 2 -- en la cuadrícula del dibujo
				Kit.liso(huellas, x - 4, y - 4, 8, 8, Kit.TINTA)
				Kit.liso(huellas, x - 2, y - 2, 4, 4, Kit.TURQUESA)
			end
		end
	end

	-- cada lugar: lo que se toca y su placa
	for _, sitio in Sitios.EnMapa do
		local q = LaminaMapa.Lugares[sitio.id]
		if not q then
			continue
		end
		local c, sabido = q.caja, conocido(sitio)
		local cx, cy = c[1] + c[3], c[2] + c[4]
		local ancho, alto = math.max(44, (c[3] - c[1]) * 2), math.max(44, (c[4] - c[2]) * 2)
		if sitio.secreto and sabido then
			pieza(capa, "Alba", cx, cy)
		end
		local x, y = q.placa[1] * 2, q.placa[2] * 2
		if not sabido then
			pieza(capa, "Pregunta", cx, cy)
		elseif sitio.nivel > 0 then
			local p = placa(capa, sitio, x, y)
			if sitio.clase == "jefe" and sitio.tipo and Datos.vencido(sitio.tipo) then
				pieza(capa, "Vencido", x + p.Size.X.Offset / Kit.E / 2 + 4, y - 6).ZIndex = 2
			end
		else
			pieza(capa, sitio.id, x, y)
		end
		local b = Kit.zona(capa, cx - ancho / 2, cy - alto / 2, ancho, alto, function()
			elegir(sitio.id)
		end)
		b.Name = "Lugar_" .. sitio.id
		b.Selectable = false -- con mando se recorren desde la ficha
		b.ZIndex = 3
	end

	-- la señal que rebota sobre el lugar elegido (y otra en su puerta, si queda aparte)
	local senal, puerta = pieza(capa, "Senal1", 0, 0), pieza(capa, "Senal1", 0, 0)
	senal.Name, puerta.Name = "Senal", "SenalPuerta"
	senal.ZIndex, puerta.ZIndex = 4, 4
	local sx: number = 0
	local sy: number = 0
	local entrada: { number }? = nil
	local function apuntar(sitio: Sitios.Sitio, q: Lugar) -- arriba de ese lugar
		sx = q.centro[1] * 2
		sy = math.max(q.caja[2] * 2 - 6, 16)
		entrada = if sitio.zona and conocido(sitio) then LaminaMapa.Puertas[sitio.zona.clima] else nil
		puerta.Visible = entrada ~= nil
	end
	local function ir(x: number, y: number, ya: boolean)
		local meta = Vector2.new(if libre then 0 else math.clamp(Kit.px(x - vw / 2), 0, math.max(0, Kit.px(ANCHO) - Kit.px(vw))), math.clamp(Kit.px(AIRE + y - vh / 2), 0, math.max(0, Kit.px(ALTO + AIRE) - Kit.px(vh))))
		if ya then
			s.CanvasPosition = meta
		else
			TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CanvasPosition = meta }):Play()
		end
	end
	enfocar = function(sitio: Sitios.Sitio)
		local q = LaminaMapa.Lugares[sitio.id]
		if q then
			apuntar(sitio, q)
			local y = (AIRE + sy - s.CanvasPosition.Y / Kit.E) / vh
			if y < 0.2 or y > 0.75 or not libre then
				ir(q.centro[1] * 2, q.centro[2] * 2, false)
			end
		end
	end

	-- tú: la flecha y un aro que se abre
	local aro = pieza(capa, "Aro1", 0, 0)
	aro.Name, aro.ZIndex = "Aro", 5
	local punta = pieza(capa, "Yo0", 0, 0)
	punta.Name, punta.ZIndex = "Yo", 6
	local revisa, rumboVa, aroVa, senalVa = 0, -1, -1, -1
	local mx: number? = nil
	local my: number? = nil
	local function poner(i: ImageLabel, x: number, y: number)
		i.Position = UDim2.fromOffset(Kit.px(math.floor(x + 0.5)) - i.Size.X.Offset // 2, Kit.px(math.floor(y + 0.5)) - i.Size.Y.Offset // 2)
	end
	-- tus compañeros (turquesa) y tus amigos (dorado): su flecha y su nombre
	local otros: { [number]: { punta: ImageLabel, nombre: TextLabel } } = {}
	local NOMBRE = { -28, 14, -44, 30, -60, 46 } -- arriba de su flecha; si ahí ya hay otro nombre (van juntos), abajo o más allá
	local function moverOtros()
		local hay: { [number]: boolean } = {}
		local puestos: { { number } } = {}
		for _, j in Players:GetPlayers() do
			local x: number?, y: number?, rumbo = nil, nil, 0
			if j ~= yo and Fiesta.seVe(j) then
				x, y, rumbo = lugarDe(j.Character)
			end
			if x and y then
				local id = j.UserId
				local o = otros[id]
				if not o then
					local suya = pieza(capa, "Yo0", 0, 0)
					suya.Name, suya.ZIndex = "Amigo_" .. id, 5
					local n = Kit.texto(capa, "", 0, 0, 120, 18, 16, Kit.BLANCO, "centro")
					n.Text, n.Name, n.ZIndex = j.DisplayName, "NombreDeAmigo", 5
					Piezas.contorno(n, 1.5)
					o = { punta = suya, nombre = n }
					otros[id] = o
				end
				hay[id] = true
				vestir(o.punta, "Yo" .. rumbo)
				local color = if Config.juntos(yo, j) then Kit.TURQUESA else Kit.ORO
				o.punta.ImageColor3, o.nombre.TextColor3 = color, color
				poner(o.punta, x, y)
				local ny = y + NOMBRE[1]
				for _, dy in NOMBRE do
					local libre = true
					for _, q in puestos do
						libre = libre and (math.abs(q[1] - x) > 90 or math.abs(q[2] - y - dy) > 14)
					end
					if libre then
						ny = y + dy
						break
					end
				end
				table.insert(puestos, { x, ny })
				o.nombre.Position = UDim2.fromOffset(Kit.px(math.clamp(x - 60, 0, ANCHO - 120)), Kit.px(math.max(0, ny)))
			end
		end
		for id, o in otros do
			if not hay[id] then
				o.punta:Destroy()
				o.nombre:Destroy()
				otros[id] = nil
			end
		end
	end
	local function mover(ahora: number)
		if ahora >= revisa then
			revisa = ahora + 0.2
			moverOtros()
			local x, y, rumbo = lugarDe(yo.Character)
			mx = x
			my = y
			punta.Visible = x ~= nil
			if x and y then
				poner(punta, x, y)
				poner(aro, x, y)
				if rumbo ~= rumboVa then
					rumboVa = rumbo
					vestir(punta, "Yo" .. rumbo)
				end
			end
			trazar()
		end
		local n = math.floor(ahora / 0.12) % 9 + 1 -- cuatro cuadros y un descanso
		if n ~= aroVa then
			aroVa = n
			aro.Visible = n <= 4 and mx ~= nil
			if n <= 4 then
				vestir(aro, "Aro" .. n)
			end
		end
		local k = math.floor(ahora / 0.15) % 6
		if k ~= senalVa then
			senalVa = k
			vestir(senal, if k < 3 then "Senal1" else "Senal2")
			vestir(puerta, if k < 3 then "Senal1" else "Senal2")
		end
		local brinco = math.floor(math.abs(math.sin(ahora * 4.5)) * 4) * 2
		poner(senal, sx, sy - 8 - brinco)
		if entrada then
			poner(puerta, entrada[1] * 2, entrada[2] * 2 - 24 - brinco)
		end
	end
	-- se abre donde estás; si sólo se repintó, donde lo dejaste
	local primero = Sitios.de(elegido or "") or Sitios.EnMapa[1]
	local q = LaminaMapa.Lugares[primero.id]
	if q then
		apuntar(primero, q)
	end
	mover(os.clock())
	l.cada(function(_, ahora)
		mover(ahora)
	end)
	l.al(function()
		enfocar = nil
	end)
	if quedo then
		s.CanvasPosition = Vector2.new(0, quedo)
	elseif ctx.dato and q then
		ir(q.centro[1] * 2, q.centro[2] * 2, true)
	else
		ir(mx or ANCHO / 2, my or 360, true)
	end
	l.con(s:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		quedo = s.CanvasPosition.Y
	end))
end

-- ===== La ficha =====
local DICE: { [string]: string } = { Altar = "Aquí cambias tu poder por otro de los que ya tienes.", Forja = "Aquí haces los reworks y subes de categoría tus armas y poderes.", Coliseo = "Aquí se pelea contra otros jugadores: el que cae suelta monedas." }
local function cuesta(nivel: number): (string, Color3)
	local de = nivel - num("Nivel")
	if de <= -8 then
		return "Muy fácil para ti", VERDE
	elseif de <= 0 then
		return "A tu medida", VERDE
	elseif de <= 3 then
		return "Te va a costar", AMBAR
	end
	return "Peligroso para ti", ROJO
end
local function pintarFicha(ctx: Kit.Ctx, f: Frame, l: Kit.Limpia, w: number, h: number, elegir: (string) -> ())
	local s = Sitios.de(elegido or "") or Sitios.EnMapa[1]
	local sabido = conocido(s)
	local info = if s.tipo then Config.Enemigos[s.tipo] else nil
	local jefe = if info then info.jefe else nil
	Kit.pieza(f, "Losa", 0, 0, w, h)
	local dentro = w - 24
	Kit.texto(f, if sabido then s.nombre else "Lugar desconocido", 12, 10, dentro, 22, 20, Kit.ORO, "centro").Name = "Nombre"
	local lema = if not sabido then "Nadie sabe cómo se llega"
		elseif jefe then Kit.sinEmoji(jefe.zona.nombre)
		elseif info then `{s.cuantos} de estos: {string.lower(info.nombre)}`
		elseif s.clase == "zona" then "Muy lejos: se entra por una grieta"
		elseif s.roja then "Zona roja" else "En el refugio"
	local debajo = Kit.texto(f, lema, 12, 32, dentro, 17, 15, Kit.TENUE, "centro")
	if jefe and s.tipo and sabido then -- si alguien lo acaba de vencer, en vez del nombre del lugar va cuánto le falta para regresar
		local tipo = s.tipo
		debajo.Name = "Vuelve"
		l.cada(function()
			local falta = Interfaz.vuelve(tipo)
			debajo.Text = Idioma.di(if falta then `Vuelve en {Interfaz.reloj(falta)}` else lema)
			debajo.TextColor3 = if falta then Kit.ORO_CLARO else Kit.TENUE
		end)
	end

	-- la postal: ese pedazo del mapa, al doble
	local q = LaminaMapa.Lugares[s.id]
	local alto = math.floor(math.clamp(h - 206, 72, 172) / 4) * 4
	local ancho = math.floor(dentro / 4) * 4
	local y = 54
	if q then
		local x = (w - ancho) / 2
		local mw, mh = ancho / 2, alto / 2
		local ox, oy = math.clamp(math.floor(q.centro[1] - mw / 4) * 2, 0, ANCHO - mw), math.clamp(math.floor(q.centro[2] - mh / 4) * 2, 0, ALTO - mh)
		local postal = pintura(l, f, x, y, ancho, alto, ox, oy, 2)
		if s.secreto and sabido then -- la que ya encontraste, a color
			local a = pieza(postal, "Alba", 0, 0)
			local g = a.ImageRectSize
			Kit.lugar(a, (q.centro[1] * 2 - ox) * 2 - g.X, (q.centro[2] * 2 - oy) * 2 - g.Y, g.X * 2, g.Y * 2)
		end
		local filo = Kit.pieza(f, "TarjetaFilo", x - 2, y - 2, ancho + 4, alto + 4, if s.roja then Kit.ROJO else Kit.ORO)
		if filo.Image == "" then
			filo.BackgroundTransparency = 1
		end
	end
	local function otro(paso: number)
		local i = 1
		for k, x in Sitios.EnMapa do
			i = if x.id == s.id then k else i
		end
		elegir(Sitios.EnMapa[(i - 1 + paso) % #Sitios.EnMapa + 1].id)
	end
	local antes = Kit.boton(f, "Piedra", 4, y + alto / 2 - 22, 44, 44, function()
		otro(-1)
	end)
	antes.Name = "Antes"
	Kit.pieza(antes, "Sigue", 9, 9).Rotation = 180 -- la misma, volteada
	local despues = Kit.boton(f, "Piedra", w - 48, y + alto / 2 - 22, 44, 44, function()
		otro(1)
	end)
	despues.Name = "Despues"
	Kit.pieza(despues, "Sigue", 9, 9)
	y += alto + 8

	-- qué tan duro está y qué deja
	if not sabido then
		Kit.texto(f, "Dicen que ahí espera una espada sin dueño. En SECRETOS hay una pista.", 14, y, w - 28, 56, 16, Kit.CLARO, "centro", true)
	elseif s.nivel > 0 then
		local dice, color = cuesta(s.nivel)
		local p = placa(f, s, 40, y + 16)
		p.Name = "NivelFicha"
		if s.clase == "jefe" and s.tipo and Datos.vencido(s.tipo) then
			local veces = num("Vencido" .. s.tipo)
			Kit.pieza(f, "Palomita", 70, y + 5)
			Kit.texto(f, if veces == 1 then "Ya lo venciste" else `Vencido {veces} veces`, 100, y + 6, w - 112, 20, 18, Kit.VERDE)
		else
			Kit.texto(f, dice, 72, y + 6, w - 84, 20, 18, color)
		end
		y += 34
		if jefe and s.tipo then -- lo que suelta: su runa, su reliquia y su equipo
			local cosas = { Iconos.runa(s.tipo), jefe.poder }
			for _, puesto in Config.Puestos do
				if Config.Equipo[s.tipo] and Config.Equipo[s.tipo][puesto] then
					table.insert(cosas, Iconos.equipo(Config.InfoPuestos[puesto].nombre, s.tipo))
				end
			end
			local paso = math.min(38, math.floor((dentro - 32) / math.max(1, #cosas - 1)))
			local x = (w - (paso * (#cosas - 1) + 32)) / 2
			for i, c in cosas do
				Kit.icono(f, c, x + (i - 1) * paso, y, 32)
			end
		elseif info then
			Kit.icono(f, "Nivel", 14, y, 32)
			Kit.texto(f, `+{info.exp}`, 48, y + 7, 50, 20, 18, Kit.ORO)
			Kit.icono(f, "Monedas", w / 2 + 2, y, 32)
			Kit.texto(f, `+{info.monedas} c/u`, w / 2 + 36, y + 7, w / 2 - 44, 20, 18, Kit.ORO)
		elseif s.zona then -- quiénes viven ahí, y de qué nivel es cada uno
			local hay: { string } = {}
			for _, c in Config.Campamentos do
				if c.dentro == s.zona and not table.find(hay, c.tipo) then
					table.insert(hay, c.tipo)
				end
			end
			local paso = math.floor(dentro / math.max(1, #hay))
			for i, tipo in hay do
				local nivel = Config.Enemigos[tipo].nivel or 1
				local x = 12 + (i - 1) * paso
				Kit.icono(f, tipo, x, y, 32)
				Kit.texto(f, tostring(nivel), x + 36, y + 7, paso - 36, 20, 18, select(2, cuesta(nivel)))
			end
		end
	else
		Kit.texto(f, DICE[s.id] or "", 14, y, w - 28, 56, 16, Kit.CLARO, "centro", true)
	end
	if s.roja and s.clase == "campamento" then
		Kit.texto(f, "Zona roja: te pueden atacar", 12, h - 76, dentro, 17, 14, Kit.ROJO, "centro")
	end

	-- los botones
	local by = h - 54
	if not sabido then
		local b = Kit.boton(f, "Oro", 12, by, dentro, 44, function()
			vista = "secretos"
			ctx.refrescar()
		end)
		b.Name = "VerSecretos"
		Kit.rotulo(b, "SECRETOS", Kit.TINTA)
		return
	end
	local activo = Rastro.a() == s.id
	local dice = Idioma.di(if activo then "DEJAR" else "GUÍAME")
	local largo = (utf8.len(dice) or 0) * 16 + 14
	local aw = if jefe then math.clamp(largo, math.floor(dentro * 0.6), dentro - 66) else dentro
	local guia = Kit.boton(f, if activo then "Rojo" else "Oro", 12, by, aw, 44, function()
		if activo then
			Rastro.guiar(nil)
			ctx.refrescar()
		else
			Rastro.guiar(s.id)
			ctx.cerrar() -- a caminar: el rastro ya está en el piso
		end
	end)
	guia.Name = "Guiame"
	local tono = if activo then Kit.BLANCO else Kit.TINTA
	if largo <= aw then
		Kit.titulo(guia, dice, 0, 11, aw, tono)
	else -- «GUIDE ME» en la ficha más angosta: con la letra chica
		Kit.arcade(guia, dice, 0, 11, aw, 16, tono, "centro", 12)
	end
	if jefe and s.tipo then
		local tipo = s.tipo
		local ver = Kit.boton(f, "Piedra", 12 + aw + 4, by, dentro - aw - 4, 44, function()
			ctx.ir("Jefes", tipo)
		end)
		ver.Name = "VerJefe"
		Kit.rotuloChico(ver, "Ver jefe", 18)
	end
end

-- ===== La pestaña =====
local SECCIONES = { { "mundo", "MUNDO", "Secretos" }, { "amigos", "AMIGOS", "Amigos" }, { "secretos", "SECRETOS", "Fuerza" } }
function Mapa.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	quedo = nil
	local dato = ctx.dato
	local bajada: Amigos.Bajada = { baja = 0 }
	-- se llama Mapa: abre en el mapa, salvo que alguien te esté esperando para su fiesta
	vista = if dato == "secretos" then "secretos" elseif dato == "amigos" or (dato == nil and Fiesta.invitacion() ~= nil) then "amigos" else "mundo"
	elegido = if type(dato) == "string" and Sitios.de(dato) then dato else Rastro.a() or elegido or Datos.conviene()
	local anchoDer = math.clamp(math.floor(w - ANCHO - 18), 206, 320)
	local anchoIzq = w - anchoDer - 2
	local function elegir(id: string)
		elegido = id
		ctx.refrescar()
		local s = Sitios.de(id)
		if s and enfocar then
			enfocar(s)
		end
	end
	local function vencidos(): string
		local t = {}
		for i, tipo in Config.OrdenJefes do
			t[i] = tostring(num("Vencido" .. tipo))
		end
		return table.concat(t, ",")
	end

	ctx.seccion(0, 0, w, h, function()
		return if vista == "mundo" then `mundo {num("Nivel")} {vencidos()}` elseif vista == "amigos" then Amigos.firma() else "secretos " .. Secretos.firma()
	end, function(f, l, sw, sh)
		if vista == "mundo" then
			pintarMundo(ctx, f, l, anchoIzq, sh, elegir)
		elseif vista == "amigos" then
			Amigos.dibujar(ctx, f, l, sw, sh, bajada)
		else
			Secretos.dibujar(ctx, f, sw, sh)
		end
	end)
	ctx.seccion(w - anchoDer, 0, anchoDer, h, function()
		return if vista == "mundo" then `{elegido} {num("Nivel")} {vencidos()} {Rastro.a()}` else ""
	end, function(f, l, sw, sh)
		if vista == "mundo" then
			pintarFicha(ctx, f, l, sw, sh, elegir)
		end
	end)
	local revisa = 0
	ctx.l.cada(function(_, ahora)
		if vista == "amigos" and ahora > revisa then -- la gente llega, se va y contesta: se repinta sólo si algo cambió
			revisa = ahora + 0.4
			ctx.refrescar()
		end
	end)
	-- Montados sobre la orilla: los botones de sus tres partes.
	ctx.seccion(12, -12, w - 262, 44, function()
		return `{vista} {Fiesta.invitacion() ~= nil}`
	end, function(f)
		f.ZIndex = 5
		local todas = 12
		for _, p in SECCIONES do
			todas += #Idioma.di(p[2]) * 16 + 58
		end
		local x = 0
		for _, p in SECCIONES do
			local si = p[1] == vista
			local nombre = if si or todas <= w - 262 then Idioma.di(p[2]) else "" -- si no caben, de los otros sólo su dibujo
			local letras = Kit.largo(nombre)
			local ancho = if nombre == "" then 48 else letras + 58
			local b = Kit.boton(f, if si then "Oro" else "Piedra", x, 0, ancho, 44, function()
				if vista ~= p[1] then
					vista = p[1]
					ctx.refrescar()
				end
			end)
			b.Name = "Seccion_" .. p[1]
			Kit.icono(b, p[3], 8, 3, 32)
			if nombre ~= "" then
				Kit.arcade(b, nombre, ancho - letras - 12, 11, letras, 16, if si then Kit.TINTA else Kit.BLANCO)
			end
			if p[1] == "amigos" and not si and Fiesta.invitacion() then
				Kit.pieza(b, "Punto", ancho - 14, -4)
			end
			x += ancho + 6
		end
	end)
	Rastro.alCambiar = ctx.refrescar -- llegaste con el menú abierto: el botón vuelve a decir GUÍAME
	ctx.l.al(function()
		Rastro.alCambiar = nil
	end)
end

return Mapa
