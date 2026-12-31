--!strict
-- Arranque del cliente: controles (PC, celular y mando), apuntado y conexión con efectos, escenas y pantalla.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local TweenService = game:GetService("TweenService")
local UserGameSettings = UserSettings():GetService("UserGameSettings")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Efectos = require(script.Parent:WaitForChild("Efectos"))
local Animaciones = require(script.Parent:WaitForChild("Animaciones"))
local Visuales = require(script.Parent:WaitForChild("Visuales"))
local Mano = require(script.Parent:WaitForChild("Mano"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Invita = require(script.Parent:WaitForChild("Invita"))
local Letreros = require(script.Parent:WaitForChild("Letreros"))
local Marcador = require(script.Parent:WaitForChild("Marcador"))
local Mascotas = require(script.Parent:WaitForChild("Mascotas"))
local Menu = require(script.Parent:WaitForChild("Menu"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Despeje = require(script.Parent:WaitForChild("Despeje"))
local Empuje = require(script.Parent:WaitForChild("Empuje"))
local Escenas = require(script.Parent:WaitForChild("Escenas"))
local Fiesta = require(script.Parent:WaitForChild("Fiesta"))
local Lugares = require(script.Parent:WaitForChild("Lugares"))
local Novedades = require(script.Parent:WaitForChild("Novedades"))
local Paisaje = require(script.Parent:WaitForChild("Paisaje"))
local Practicas = require(script.Parent:WaitForChild("Practicas"))
local Rastro = require(script.Parent:WaitForChild("Rastro"))
local Rivales = require(script.Parent:WaitForChild("Rivales"))
local Cofres = require(script.Parent:WaitForChild("Cofres"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Jade = require(script.Parent:WaitForChild("Jade"))
local Divino = require(script.Parent:WaitForChild("Divino"))
local Mar = require(script.Parent:WaitForChild("Mar"))
local Sellos = require(script.Parent:WaitForChild("Sellos"))
local Espiritu = require(script.Parent:WaitForChild("Espiritu"))
local Cortina = require(script.Parent:WaitForChild("Cortina"))
local Musica = require(script.Parent:WaitForChild("Musica"))
local Pieles = require(script.Parent:WaitForChild("Pieles"))
local Carga = require(script.Parent:WaitForChild("Carga"))
local Vecinos = require(script.Parent:WaitForChild("Vecinos"))
local Cazador = require(script.Parent:WaitForChild("Cazador"))
local Dialogo = require(script.Parent:WaitForChild("Dialogo"))
local Leccion = require(script.Parent:WaitForChild("Leccion"))
local Senal = require(script.Parent:WaitForChild("Senal"))
local Reporte = require(script.Parent:WaitForChild("Reporte"))
local Consejero = require(script.Parent:WaitForChild("Consejero"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local yo = Players.LocalPlayer
local recargas: { [string]: { fin: number, total: number } } = {}
local function reloj(familia: string, i: number): string -- el golpe básico lleva un solo ritmo, traigas lo que traigas en la mano
	return if i == 1 then "Basico" else familia .. i
end
local ritmo = 0 -- hasta cuándo no se puede usar otra habilidad
-- Testigo mientras el juego está en pruebas: cuántas veces tocó, atacó y conectó. Queda en el registro de Roblox (nube.py partidas).
local testigo = { toques = 0, botones = 0, trabados = 0, cansado = 0, ataques = 0, conecto = 0, cerca = 999, empezo = os.clock(), caidas = 0, mision = "", clima = "", valle = false }
-- …y cuánto le pesa a este aparato cada ataque y cada pelea con un jefe: los menos cuadros por segundo que hubo y el cuadro más largo.
local peso: { [string]: { veces: number, menos: number, largo: number } } = {}
-- (con, sin: medios segundos con algo recién estrenado en pantalla y sin nada nuevo, y cuántos de ésos fueron lentos)
local mide = { que = "", hasta = 0, cuadros = 0, largo = 0, desde = os.clock(), lento = -1e9, lentos = 0, con = 0, conLento = 0, sin = 0, sinLento = 0, texturas = 0 }
local function pesar(que: string, cuenta: boolean)
	local x = peso[que] or { veces = 0, menos = 999, largo = 0 }
	x.veces += if cuenta then 1 else 0
	peso[que] = x
end
-- …y qué acababa de pasar cuando algo se trabó: así se sabe qué aligerar.
local pasos: { { que: string, cuando: number } } = {}
local function anotarPaso(que: string)
	table.insert(pasos, { que = que, cuando = os.clock() })
	if #pasos > 7 then
		table.remove(pasos, 1)
	end
end
local conecto = 0 -- golpes que ya le diste a alguien: con 3 deja de salir el letrero que enseña a golpear
local remato = false -- ya le salió el cuarto golpe seguido: deja de salir el letrero que lo enseña
local fuertes, ultimoFuerte = 0, -1e9 -- ataques fuertes que ya sacó (con 3 deja de salir la pista que los enseña), y cuándo fue el último
-- Golpes seguidos: con qué, cuántos lleva y hasta cuándo sigue la cadena. El servidor lleva su propia cuenta con las mismas reglas.
local cadena = { familia = "", van = 0, hasta = 0 }
local contra = 0 -- hizo una esquiva justa: hasta entonces, su siguiente golpe es directamente el cuarto
local girarHasta = 0
local mirar = Vector3.new(0, 0, -1)

local function miCuerpo(): (Model?, BasePart?, Humanoid?)
	local c = yo.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if c and r and r:IsA("BasePart") and h and h.Health > 0 then
		return c, r, h
	end
	return nil, nil, nil
end
-- El testigo también dice por dónde va: cuánto tardó en llegar a cada misión, con qué nivel, y dónde cae. Así se ve dónde se atora quien empieza.
local function porDonde(que: string)
	local c = yo.Character
	local p = if c then c:GetPivot().Position else Vector3.zero
	warn(
		`[Testigo] {que} a los {math.floor(os.clock() - testigo.empezo)} s: nivel {Interfaz.num("Nivel")}, {testigo.caidas} caídas, `
			.. `en ({math.floor(p.X)}, {math.floor(p.Z)}), misión «{testigo.mision}»`
	)
end
local function cambioMision()
	local m = string.gsub(Interfaz.txt("Mision"), " %(%d+/%d+%)$", "") -- sin la cuenta de cuántos lleva
	if m ~= "" and m ~= testigo.mision then
		testigo.mision = m
		porDonde("misión nueva")
	end
end
yo:GetAttributeChangedSignal("Mision"):Connect(cambioMision)
cambioMision()
-- …y cómo le va con cada jefe: con cuánta vida lo dejó al caer (ver `caida`) y cómo le ganó. Con eso se ajusta qué tan difícil es cada uno.
local function comoPeleo(): string
	local dura, sacados, esquivas, bebidas = Consejero.pelea()
	local arma, poder = Consejero.ataques()
	return `{math.floor(dura)} s de pelea, {arma} con {Interfaz.txt("Arma")} y {poder} con {Interfaz.txt("Poder")}, {sacados} fuertes, {esquivas} esquivas, {bebidas} pociones, {string.format("%.1f", Consejero.perdiste())} barras`
end
for _, jefe in Config.OrdenJefes do
	local antes = Interfaz.num("Vencido" .. jefe)
	yo:GetAttributeChangedSignal("Vencido" .. jefe):Connect(function()
		local van = Interfaz.num("Vencido" .. jefe)
		if van == antes + 1 and Consejero.pelea() > 0 then -- (sin pelea: entró o salió del modo de prueba)
			porDonde(`venció a {jefe} ({comoPeleo()})`)
			Consejero.acaba()
		end
		antes = van
	end)
end

-- ===== Mover el propio personaje (esquivas, embestidas y empujones) =====
local function impulso(velocidad: Vector3, duracion: number)
	local c, r = miCuerpo()
	if c and r then
		Empuje.da(c, r, velocidad, duracion)
	end
end

-- ===== Fijar la mirada =====
-- Con la mirada fija tu personaje ve siempre hacia donde ve la cámara, camines hacia donde camines, y los ataques salen hacia ahí.
-- Lo hace Roblox: es el mismo giro que usa en primera persona.
local fijo = false
local function hombro()
	local _, _, h = miCuerpo()
	if h then -- la cámara se corre a un lado: así tu personaje no tapa la mira
		TweenService:Create(h, TweenInfo.new(0.2), { CameraOffset = if fijo then Vector3.new(1.7, 0.4, 0) else Vector3.zero }):Play()
	end
end
local function fijar(si: boolean)
	fijo = si
	UserGameSettings.RotationType = if si then Enum.RotationType.CameraRelative else Enum.RotationType.MovementRelative
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse or not si then
		UserInputService.MouseBehavior = if si then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	end
	hombro()
	Interfaz.fijado(si)
end

-- ===== Apuntar =====
local rayos = RaycastParams.new()
rayos.FilterType = Enum.RaycastFilterType.Include
local function pared(desde: Vector3, trazo: Vector3, golpe: boolean?): Vector3? -- `golpe`: lo bajito no estorba (ver Relieve.choque)
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa then
		return nil
	end
	rayos.FilterDescendantsInstances = { mapa }
	local choque = if golpe then Relieve.choque(desde, trazo, rayos) else workspace:Raycast(desde, trazo, rayos)
	return if choque then choque.Position else nil
end
-- Hacia dónde apunta el ratón y lo que se ve ahí. Las paredes invisibles no cuentan: con una a la espalda, la cámara queda
-- detrás de ella y los golpes saldrían para atrás.
local function bajoElRaton(cam: Camera): (Ray, Vector3?)
	local m = UserInputService:GetMouseLocation()
	local rayo = cam:ViewportPointToRay(m.X, m.Y)
	local mapa, lomas, desde = workspace:FindFirstChild("Mapa"), workspace:FindFirstChild("Lomas"), rayo.Origin
	if mapa then
		rayos.FilterDescendantsInstances = { mapa, lomas or mapa }
		for _ = 1, 8 do
			local choque = workspace:Raycast(desde, rayo.Direction * 500, rayos)
			if not choque then
				break
			elseif choque.Instance.Transparency < 0.9 then
				return rayo, choque.Position
			end
			desde = choque.Position + rayo.Direction * 0.05
		end
	end
	return rayo, nil
end
local function aplanar(v: Vector3, siNo: Vector3): Vector3
	local p = Vector3.new(v.X, 0, v.Z)
	return if p.Magnitude > 0.05 then p.Unit else siNo
end

-- A quién se le puede pegar desde aquí: su pieza y la mitad de su tamaño.
type Rival = { pieza: BasePart, medio: Vector3, cabeza: Vector3? } -- `cabeza`: un jefe muy largo la tiene tendida hasta ahí
local function rivales(): { Rival }
	local lista: { Rival } = {}
	local enemigos = workspace:FindFirstChild("Enemigos")
	if enemigos then
		for _, e in enemigos:GetChildren() do
			if e:IsA("BasePart") and e:GetAttribute("Caida") == nil then
				local cabeza = e:GetAttribute("Cabeza")
				table.insert(lista, { pieza = e, medio = e.Size / 2, cabeza = if typeof(cabeza) == "Vector3" then cabeza else nil })
			end
		end
	end
	local patio = workspace:FindFirstChild("Practica")
	local _, aqui = miCuerpo()
	if patio and aqui and Config.dentro(Config.Pueblo, aqui.Position) then -- los muñecos: sólo si estás en el refugio
		for _, m in patio:GetChildren() do
			if m:IsA("BasePart") then
				table.insert(lista, { pieza = m, medio = m.Size / 2 })
			end
		end
	end
	if yo:GetAttribute("Expuesto") then -- lo dice el servidor: en la zona roja, o huyendo de ella en plena pelea
		for _, j in Players:GetPlayers() do
			local c = j.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if j ~= yo and r and r:IsA("BasePart") and h and h.Health > 0 and j:GetAttribute("Expuesto") and not Config.enPaz(yo, j) then
				table.insert(lista, { pieza = r, medio = Vector3.new(2, 3, 2) })
			end
		end
	end
	return lista
end
-- Hacia dónde queda y cuánto falta para llegar a su orilla (un jefe es muy ancho: su centro engaña).
local function rumbo(pos: Vector3, x: Rival): (Vector3, number)
	local hacia = Vector3.new(x.pieza.Position.X - pos.X, 0, x.pieza.Position.Z - pos.Z)
	local cabeza = x.cabeza
	if cabeza then -- lo que te quede más cerca de todo ese tramo
		local a = Vector3.new(cabeza.X - pos.X, 0, cabeza.Z - pos.Z)
		local va = hacia - a
		hacia = a + va * math.clamp(-a:Dot(va) / math.max(va:Dot(va), 0.01), 0, 1)
	end
	return hacia, math.max(0, hacia.Magnitude - x.medio.X)
end

local function centroDe(pos: Vector3, x: Rival): Vector3 -- a dónde apuntarle
	return if x.cabeza then pos + (rumbo(pos, x)) else x.pieza.Position
end

local function haciaDondeVeo(r: BasePart): (Vector3, Vector3) -- el frente del cuerpo y el de la cámara
	local frente, cam = aplanar(r.CFrame.LookVector, Vector3.new(0, 0, -1)), workspace.CurrentCamera
	return frente, if cam then aplanar(cam.CFrame.LookVector, frente) else frente
end
-- Sin ratón se apunta solo, al rival más conveniente: cerca y hacia donde miras tú o la cámara. El que ya venías golpeando tiene
-- ventaja (los golpes no brincan de uno a otro) y el que está detrás de una pared, desventaja. Con la mirada fija mandas tú:
-- sólo cuenta quien esté en la mira o casi.
local blanco: { pieza: BasePart, hasta: number, tocado: boolean }? = nil
local function rivalCercano(r: BasePart, alcance: number): Rival?
	local pos = r.Position
	local frente, vista = haciaDondeVeo(r)
	local f = if blanco and os.clock() < blanco.hasta then blanco else nil
	local mejor, puntos = nil :: Rival?, math.huge
	for _, x in rivales() do
		local hacia, d = rumbo(pos, x)
		if d < alcance then
			local u = aplanar(hacia, frente)
			local alineado = if fijo then u:Dot(vista) else math.max(u:Dot(frente), u:Dot(vista))
			local suyo = not fijo and f ~= nil and f.pieza == x.pieza
			local cuenta = if fijo
				then alineado > 0 and hacia:Cross(vista).Magnitude < x.medio.X + 2.5 + d * 0.12
				else alineado > 0.2 or d < 8 or suyo
			if cuenta then
				local nota = (d + 4) * (1.6 - alineado) * (if suyo and f and f.tocado then 0.05 elseif suyo then 0.6 else 1)
				if nota < puntos and pared(pos, if x.cabeza then hacia else x.pieza.Position - pos, true) then
					nota *= 3
				end
				if nota < puntos then
					mejor, puntos = x, nota
				end
			end
		end
	end
	return mejor
end

-- El rival que señala un rayo de la cámara (el ratón o el dedo) con `margen` alrededor, si está más cerca que `tope`.
-- Si la cámara quedó dentro de su cuerpo, sólo cuenta cuando lo tienes enfrente (primera persona): a tu espalda taparía todo lo
-- que señalas.
local function rivalSenalado(pos: Vector3, origen: Vector3, dir: Vector3, tope: number, margen: number): Rival?
	local mejor = nil :: Rival?
	for _, x in rivales() do
		local o, d, medio = x.pieza.CFrame:PointToObjectSpace(origen), x.pieza.CFrame:VectorToObjectSpace(dir), x.medio + Vector3.one * margen
		local a, b = (-medio - o) / d, (medio - o) / d
		local entra = math.max(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z))
		local sale = math.min(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z))
		local enfrente = entra > 0 or (sale > 0 and (x.pieza.Position - pos):Dot(dir) > 0)
		if enfrente and entra <= sale and entra < tope then
			mejor, tope = x, entra
		end
	end
	return mejor
end

-- Hacia dónde va cada uno, visto desde esta pantalla. Se mide con dónde estuvo en los últimos 0.3 segundos: a los enemigos los mueve el
-- servidor a brinquitos, y de un cuadro al siguiente parecería que se paran y corren.
type Marcha = { va: Vector3, huellas: { { pos: Vector3, cuando: number } } }
local marchas: { [BasePart]: Marcha } = {}
local CORRE, BRINCA = 28, 55 -- más rápido que lo primero nadie corre; más que lo segundo es una esquivada: a ésa no se le sigue
local SUAVIZA = 0.07 -- lo que Roblox se tarda en enseñarte dónde anda otro, además de la conexión
local function mirarMarchas()
	local ahora, siguen = os.clock(), {} :: { [BasePart]: Marcha }
	for _, x in rivales() do
		local pos = Vector3.new(x.pieza.Position.X, 0, x.pieza.Position.Z)
		local m: Marcha = marchas[x.pieza] or { va = Vector3.zero, huellas = {} }
		local h = m.huellas
		local ultima = h[#h]
		if ultima and (pos - ultima.pos).Magnitude > BRINCA * math.max(ahora - ultima.cuando, 0.01) then
			table.clear(h)
		end
		table.insert(h, { pos = pos, cuando = ahora })
		if #h > 4 then
			table.remove(h, 1)
		end
		local va = (pos - h[1].pos) / math.max(ahora - h[1].cuando, 0.01)
		m.va = if va == va then va else Vector3.zero -- quien manda una posición imposible no echa a perder tu puntería
		siguen[x.pieza] = m
	end
	marchas = siguen
end
-- A dónde apuntarle con este ataque. Lo que tarda en avisarle al servidor, en salir y en llegar, el rival lo sigue caminando: se apunta
-- adonde va, como quien lanza una pelota. Si cambia de rumbo o esquiva, falla. Lo que cubre el ancho del ataque no hace falta adelantarlo.
local function adonde(pos: Vector3, x: Rival, h: Habilidades.Habilidad): Vector3
	local centro, p = centroDe(pos, x), marchas[x.pieza]
	if not p or not (h.forma == "proyectil" or h.forma == "area" or h.forma == "linea") or p.va.Magnitude < 1 then
		return centro
	end
	local vuela, corre = h.forma == "proyectil", math.min(p.va.Magnitude, CORRE)
	local cubre = (if vuela then Habilidades.roza(h) else h.radio) * 0.6 + x.medio.X * 0.5
	local va, llega, aviso = p.va.Unit, centro, math.clamp(yo:GetNetworkPing(), 0, 0.25) + SUAVIZA
	for _ = 1, 2 do -- al adelantarse cambia la distancia, y con ella lo que tarda
		local tarda = aviso + (h.retraso or 0) + (if vuela then (llega - pos).Magnitude / (h.velocidad or 80) else 0)
		llega = centro + va * math.max(0, corre * tarda - cubre) * Config.Golpe.Adelanta
	end
	return llega
end

-- Hasta dónde busca rival cada ataque (los de alcance 0 salen alrededor de ti: se voltea hacia el que esté cerca).
local function golpeBasico(familia: string, rareza: number): Habilidades.Habilidad -- el golpe de tocar la pantalla, con su don y su rework
	return Botin.con(familia, Habilidades.Familias[familia].habilidades[1], rareza, Interfaz.rework(familia, 1))
end
local function busca(h: Habilidades.Habilidad): number
	return math.max(h.alcance, 16) + Config.Golpe.Paso
end
-- `cerca`: el golpe que da un poder con su arma si lo tienes al lado; ése va directo.
local function apuntar(r: BasePart, h: Habilidades.Habilidad, camina: Vector3, cerca: Habilidades.Habilidad?): Vector3
	local cam = workspace.CurrentCamera
	local function a(x: Rival): Vector3
		local _, d = rumbo(r.Position, x)
		return adonde(r.Position, x, if cerca and d <= cerca.alcance + 1 then cerca else h)
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and cam then
		local rayo, suelo = bajoElRaton(cam)
		-- sobre el cuerpo de un rival cuenta él, no el suelo que hay detrás
		local rival = rivalSenalado(r.Position, rayo.Origin, rayo.Direction, if suelo then (suelo - rayo.Origin).Magnitude else 500, 1)
		return if rival then a(rival) else suelo or r.Position + rayo.Direction * 60
	end
	-- celular y mando
	local rival = rivalCercano(r, busca(h))
	if rival then
		local antes = blanco
		local tocado = antes ~= nil and antes.pieza == rival.pieza and antes.tocado
		blanco = { pieza = rival.pieza, hasta = os.clock() + (if tocado then 2.5 else 1.5), tocado = tocado }
		return a(rival)
	end
	-- Sin nadie a quien darle: los golpes, hacia donde ve tu personaje; las embestidas, hacia donde caminas; lo que se lanza, hacia
	-- donde ve la cámara (caminando de lado, tu personaje mira a otra parte).
	local frente, vista = haciaDondeVeo(r)
	local dir = if fijo then vista
		elseif h.forma == "cono" or h.forma == "circulo" then frente
		elseif h.forma == "embestida" and camina.Magnitude > 0.1 then aplanar(camina, frente)
		else vista
	return r.Position + dir * math.max(h.alcance * 0.7, 10)
end

-- ¿Hay alguien a quien pegarle de cerca en esa dirección? La misma regla que usa el servidor (Combate).
local function alLado(pos: Vector3, dir: Vector3, alcance: number): boolean
	for _, x in rivales() do
		local hacia, d = rumbo(pos, x)
		if d <= alcance and math.abs(Relieve.aplana(x.pieza.Position).Y - Relieve.aplana(pos).Y) < 14 + x.medio.X and (hacia.Magnitude < 4 + x.medio.X or hacia.Unit:Dot(dir) > 0.25) and not pared(pos, hacia, true) then
			return true
		end
	end
	return false
end
-- Un arma que se queda corta por poco da un paso hacia el rival.
local function acercarse(pos: Vector3, dir: Vector3, alcance: number)
	local e = recargas.Esquivar
	if e and os.clock() - (e.fin - e.total) < Config.Esquivar.Duracion then
		return -- a media esquiva no: ese paso la cortaba y te regresaba a donde iba a caer el golpe
	end
	local falta = math.huge
	for _, x in rivales() do
		local hacia, d = rumbo(pos, x)
		if d < falta and hacia.Magnitude > 0.1 and hacia.Unit:Dot(dir) > 0.7 then
			falta = d
		end
	end
	if falta > alcance * 0.85 and falta < alcance + Config.Golpe.Paso then
		impulso(dir * math.min(Config.Golpe.Paso, falta - alcance * 0.6) / Config.Golpe.Tiempo, Config.Golpe.Tiempo)
	end
end

-- ===== Usar habilidades =====
-- 1 es el golpe básico; 2, 3 y 4 son las habilidades de lo que llevas en la mano, sea arma o poder.
local function usar(i: number)
	local ahora = os.clock()
	if ahora < ritmo or Dialogo.abierto() or Novedades.abierto() or (i == 1 and Interfaz.enMano() == "objeto") then
		return -- con un objeto en la mano, el toque lo usa (lo hace la barra de Roblox)
	end
	local c, r, cuerpo = miCuerpo()
	local tipo, familia, rareza = Mano.enUso(yo)
	if not c or not r or not cuerpo or not familia or rareza < 1 or yo:GetAttribute("Jalando") ~= nil or Cine.dirigiendo() then
		return
	end
	if cuerpo.WalkSpeed < 1 then
		return -- congelado o aturdido: el servidor no lo aceptaría y se gastaría la recarga
	end
	local rec = recargas[reloj(familia, i)]
	if rec and ahora < rec.fin then
		return
	end
	local f = Habilidades.Familias[familia]
	local rework = Interfaz.rework(familia, i)
	local h = Botin.con(familia, f.habilidades[i], rareza, rework)
	if i > Interfaz.num("Abre" .. familia) then
		testigo.trabados += 1
		Interfaz.avisar(`🔒 {h.nombre} se desbloquea con {f.corto} en nivel {Config.nivelQuePide(rareza, i, 0)}`, "mal")
		return
	end
	if Interfaz.num("Energia") < h.energia then
		testigo.cansado += 1
		Interfaz.sinEnergia()
		recargas[reloj(familia, i)] = { fin = ahora + 0.4, total = 0.4 }
		return
	end
	local cerca = if i == 1 and f.cerca then Botin.con(familia, f.cerca, rareza, rework) else nil
	local punto = apuntar(r, h, cuerpo.MoveDirection, cerca)
	local espera = h.espera * Botin.de(familia, rareza).espera
	local C, paso = Config.Combo, nil :: number?
	if i == 1 then
		local sigue = cadena.familia == familia and ahora < cadena.hasta
		local este = if ahora < contra then C.Golpes elseif sigue then cadena.van % C.Golpes + 1 else 1
		espera *= if este == C.Golpes then 1 + C.Descanso else 1
		cadena.familia, cadena.van, cadena.hasta = familia, este, ahora + espera + C.Olvida
		paso, contra = este, 0
	end
	recargas[reloj(familia, i)] = { fin = ahora + espera, total = espera }
	ritmo = ahora + math.clamp(espera, 0.25, 0.28) -- el servidor no acepta dos en menos de 0.25 s
	local hacia = Vector3.new(punto.X - r.Position.X, 0, punto.Z - r.Position.Z)
	if hacia.Magnitude > 0.1 then
		mirar = hacia.Unit
		girarHasta = ahora + 0.3
	end
	local area = if paso == C.Golpes then C.Area else 1
	local freno = 0 -- si le va a dar a alguien, el arma se queda clavada un instante: se siente el golpe
	if i == 1 then
		if cerca and alLado(r.Position, mirar, cerca.alcance * area + 1) then
			h = cerca -- con alguien al lado, el poder pega con su arma
		elseif tipo == "arma" and h.forma ~= "proyectil" then
			acercarse(r.Position, mirar, h.alcance)
		end
		if h.forma ~= "proyectil" and alLado(r.Position, mirar, h.alcance * area) then
			freno = if paso == C.Golpes then 0.1 else 0.045
			if paso == C.Golpes then
				task.delay(h.retraso or 0, Cine.tiron, -6)
			end
		end
	end
	Animaciones.tocar(c, h.pose, rework > 0, h.retraso, paso, freno) -- la animación propia empieza ya, sin esperar al servidor
	Remotos.Usar:FireServer(familia, i, punto, paso)
	Consejero.anota(tipo)
	if i > 1 then
		fuertes += 1
		ultimoFuerte = ahora
		Consejero.anota("fuerte")
	end
	testigo.ataques += 1
	pesar(familia .. i, true)
	mide.que, mide.hasta = familia .. i, ahora + 1.8
end

Remotos.NoSalio.OnClientEvent:Connect(function(id: string)
	recargas[id] = nil
	if id == "Basico" then
		cadena.van = math.max(0, cadena.van - 1) -- ese golpe no contó
	end
end)

local function esquivar()
	local c, r, h = miCuerpo()
	local rec = recargas.Esquivar
	if not c or not r or not h or h.WalkSpeed < 1 or Cine.dirigiendo() or (rec and os.clock() < rec.fin) then
		return
	end
	if Interfaz.num("Energia") < Config.Esquivar.Costo then
		Interfaz.sinEnergia()
		return
	end
	recargas.Esquivar = { fin = os.clock() + Config.Esquivar.Espera, total = Config.Esquivar.Espera }
	local frente = aplanar(r.CFrame.LookVector, Vector3.new(0, 0, -1))
	local dir = aplanar(h.MoveDirection, frente)
	-- Con la mirada fija el cuerpo no voltea: brinca de lado o hacia atrás sin perder de vista al rival.
	local como = "Esquivar"
	if h.FloorMaterial == Enum.Material.Air then
		como = "EsquivarAire"
	elseif fijo then
		local adelante, lado = dir:Dot(frente), dir:Dot(r.CFrame.RightVector)
		como = if math.abs(lado) > math.abs(adelante) then (if lado > 0 then "EsquivarDer" else "EsquivarIzq") elseif adelante < 0 then "EsquivarAtras" else como
	end
	mirar, girarHasta = dir, os.clock() + 0.25
	impulso(dir * Config.Esquivar.Velocidad, Config.Esquivar.Duracion)
	Animaciones.tocar(c, como)
	Efectos.esquivar(r.Position, c)
	Cine.tiron(8)
	Consejero.anota("esquiva")
	Remotos.Esquivar:FireServer(como)
end

-- ===== Saltar en el aire =====
-- El botón de saltar es el de Roblox. Sus controles escriben `Jump` en cada cuadro: leyéndolo justo después se sabe cuándo se vuelve
-- a apretar, sea la barra espaciadora, el botón de la pantalla o el del mando.
local aire = { van = 0, apretado = false, piso = 0 }
local function saltarEnAire(c: Model, r: BasePart, h: Humanoid)
	local S = Config.SaltoAire
	if aire.van >= S.Veces or h.WalkSpeed < 1 or h.Sit or Cine.dirigiendo() then
		return
	elseif Interfaz.num("Energia") < S.Costo then
		Interfaz.sinEnergia()
		return
	end
	aire.van += 1
	Empuje.corta() -- saltar corta la esquiva
	local va, v = h.MoveDirection * h.WalkSpeed, r.AssemblyLinearVelocity
	if va.Magnitude < 0.1 then
		va = v
	end
	r.AssemblyLinearVelocity = Vector3.new(va.X, math.sqrt(2 * workspace.Gravity * S.Altura), va.Z)
	Animaciones.tocar(c, if aire.van % 2 == 1 then "SaltoAire" else "SaltoAireDos")
	Efectos.saltar(r.Position)
	Remotos.Saltar:FireServer()
end
RunService:BindToRenderStep("SaltoAire", Enum.RenderPriority.Input.Value + 1, function()
	local c, r, h = miCuerpo()
	if not c or not r or not h then
		return
	end
	local ahora, nuevo = os.clock(), h.Jump and not aire.apretado
	aire.apretado = h.Jump
	if h.FloorMaterial ~= Enum.Material.Air then
		aire.van, aire.piso = 0, ahora
	elseif nuevo and ahora - aire.piso > 0.1 then
		saltarEnAire(c, r, h)
	end
end)

-- ===== Paso veloz =====
-- En PC, a donde apunta el ratón. En celular y mando, junto al rival que tienes señalado y, si no hay, hacia donde ve la cámara.
local function pasoVeloz()
	local P = Config.PasoVeloz
	local c, r, h = miCuerpo()
	local ahora, rec = os.clock(), recargas.PasoVeloz
	if not c or not r or not h or h.WalkSpeed < 1 or Cine.dirigiendo() or (rec and ahora < rec.fin) then
		return
	elseif Interfaz.num("Nivel") < P.Nivel then
		Interfaz.avisar(`🔒 El paso veloz se aprende en el nivel {P.Nivel}`, "mal")
		return
	elseif Interfaz.num("Energia") < P.Costo then
		Interfaz.sinEnergia()
		return
	end
	local punto: Vector3
	local cam = workspace.CurrentCamera
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and cam then
		local rayo, suelo = bajoElRaton(cam)
		punto = suelo or r.Position + rayo.Direction * P.Alcance
	else
		local _, vista = haciaDondeVeo(r)
		local x = rivalCercano(r, P.Alcance)
		if x then
			local hacia, d = rumbo(r.Position, x)
			punto = r.Position + aplanar(hacia, vista) * math.max(4, d - 3)
		else
			punto = r.Position + vista * P.Alcance
		end
	end
	recargas.PasoVeloz = { fin = ahora + P.Espera, total = P.Espera }
	ritmo = math.max(ritmo, ahora + P.SinAtacar)
	Empuje.corta() -- si no, la esquiva te pasaría de largo
	Consejero.anota("esquiva")
	Remotos.PasoVeloz:FireServer(punto)
end

-- ===== Controles =====
local contexto = Instance.new("InputContext")
contexto.Name = "Combate"
contexto.Priority = 1000
local function accion(nombre: string, teclas: { Enum.KeyCode }): InputAction
	local a = Instance.new("InputAction")
	a.Name = nombre
	a.Type = Enum.InputActionType.Bool
	for _, t in teclas do
		local b = Instance.new("InputBinding")
		b.KeyCode = t
		b.Parent = a
	end
	a.Parent = contexto
	return a
end

local escribiendo = Interfaz.escribe
-- GetGuiObjectsAtPosition devuelve también lo que está dentro de algo escondido o apagado.
local function seVe(g: GuiObject): boolean
	local x: Instance? = g
	while x do
		if x:IsA("GuiObject") and not x.Visible then
			return false
		elseif x:IsA("LayerCollector") then
			return x.Enabled
		end
		x = x.Parent
	end
	return false
end
-- Un clic sobre un botón de la pantalla no debe contar como espadazo.
local function sobreBoton(): boolean
	if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then
		return false
	end
	local raton = UserInputService:GetMouseLocation()
	local cam = workspace.CurrentCamera
	if cam and raton.Y > cam.ViewportSize.Y - 72 and math.abs(raton.X - cam.ViewportSize.X / 2) < 330 then
		return true -- está sobre la barra de objetos de Roblox
	end
	local m = raton - GuiService:GetGuiInset()
	for _, g in (yo:WaitForChild("PlayerGui") :: PlayerGui):GetGuiObjectsAtPosition(m.X, m.Y) do
		if g:IsA("GuiButton") and seVe(g) then
			return true
		end
	end
	return false
end

local B = Interfaz.botones
local K = Enum.KeyCode
-- Tocar la pantalla, el clic o R2 (más abajo) dan el golpe básico; las otras tres son las habilidades de lo que llevas en la mano.
local basico = accion("Basico", { K.MouseLeftButton })
local ataques = { accion("Ataque2", { K.Q, K.ButtonX }), accion("Ataque3", { K.E, K.ButtonY }), accion("Ataque4", { K.R, K.ButtonL2 }) }
local cambio = accion("Cambiar", { K.F })
local esquiva = accion("Esquivar", { K.LeftShift, K.G }) -- G: tocar Shift 5 veces seguidas abre una ventana de Windows
local fija = accion("Fijar", { K.LeftControl, K.DPadRight })
local veloz = accion("PasoVeloz", { K.Z, K.DPadLeft })
local menu = accion("Menu", { K.M })
-- Con mando y el menú abierto, la cruceta lo recorre y B lo cierra.
local mandoB, mandoMenu = accion("MandoB", { K.ButtonB }), accion("MandoMenu", { K.DPadDown })
contexto.Parent = yo:WaitForChild("PlayerScripts")
-- Los botones de la pantalla responden al bajar el dedo, igual que el de saltar de Roblox. Un dedo que llega arrastrándose no cuenta.
local function alTocar(b: GuiButton, fn: () -> ())
	b.InputBegan:Connect(function(x)
		local t = x.UserInputType
		if (t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1) and x.UserInputState == Enum.UserInputState.Begin then
			testigo.botones += 1
			fn()
		end
	end)
end

local atacando = false -- mientras se mantiene el golpe básico
local sostienen: { [any]: boolean } = {} -- quiénes lo mantienen: el clic, el gatillo o cada dedo quieto. Soltar uno no suelta a los demás
-- Si aprietas un ataque un instante antes de que se pueda, sale en cuanto se puede: ese toque no se pierde.
local enFila: { i: number, cuando: number }? = nil
local function pulsar(i: number)
	local q = enFila
	if i == 1 and q and q.i ~= 1 then
		return -- otro golpe básico no le quita el lugar a una habilidad que está por salir
	end
	local _, familia = Mano.enUso(yo)
	local rec = if familia then recargas[reloj(familia, i)] else nil
	local ahora = os.clock()
	local falta = math.max(ritmo, if rec then rec.fin else 0) - ahora
	if falta > 0 and falta < 0.35 then
		enFila = { i = i, cuando = ahora + falta }
	else
		enFila = nil
		usar(i)
	end
end
local function golpear(con: any)
	if escribiendo() or Menu.abierto() or GuiService.MenuIsOpen or ((sobreBoton() or Letreros.encima()) and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
		return
	end
	sostienen[con] = true
	atacando = true
	pulsar(1)
end
local function dejarDeGolpear(con: any)
	sostienen[con] = nil
	atacando = next(sostienen) ~= nil
end
local function yaNoGolpea()
	table.clear(sostienen)
	atacando = false
end
type Toque = { desde: Vector3, hora: number, palanca: boolean, movio: boolean, repite: boolean }
local toques: { [InputObject]: Toque } = {}
basico.Pressed:Connect(function()
	golpear(basico)
end)
basico.Released:Connect(function()
	dejarDeGolpear(basico)
end)
UserInputService.WindowFocusReleased:Connect(function() -- si cambias de ventana sin soltar el botón o levantar el dedo
	table.clear(toques)
	yaNoGolpea()
end)
for k, a in ataques do
	local function atacar()
		if not escribiendo() and not Menu.abierto() then
			Interfaz.apretar(k + 1)
			pulsar(k + 1)
		end
	end
	a.Pressed:Connect(atacar)
	alTocar(B.habilidades[k], atacar)
end

-- ===== Tocar la pantalla =====
-- Un toque corto en cualquier parte del mundo es un golpe, y dejar el dedo quieto golpea sin parar. Arrastrar gira la cámara.
-- Si tocas a un rival, el golpe va para él; si no, para el más conveniente.
-- La esquina de abajo a la izquierda es la palanca para caminar: ahí sólo cuentan los toques cortos.
local TOQUE_LARGO, TOQUE_MUEVE = 0.2, 14 -- segundos para que empiece a repetir, y píxeles con los que ya es arrastrar
local function enPalanca(p: Vector3): boolean
	local g = (yo:WaitForChild("PlayerGui") :: Instance):FindFirstChild("TouchGui")
	local m = if g then g:FindFirstChild("DynamicThumbstickFrame", true) else nil
	if not m or not m:IsA("GuiObject") then
		return false
	end
	local a, b = m.AbsolutePosition, m.AbsolutePosition + m.AbsoluteSize
	return p.X >= a.X and p.X <= b.X and p.Y >= a.Y and p.Y <= b.Y
end
local function tocarRival(p: Vector3)
	local cam = workspace.CurrentCamera
	local _, r = miCuerpo()
	local _, familia, rareza = Mano.enUso(yo)
	if cam and r and familia then
		local rayo = cam:ScreenPointToRay(p.X, p.Y)
		local x = rivalSenalado(r.Position, rayo.Origin, rayo.Direction, 500, 2.5) -- un dedo es ancho
		if x and select(2, rumbo(r.Position, x)) < busca(golpeBasico(familia, rareza)) then
			blanco = { pieza = x.pieza, hasta = os.clock() + 2.5, tocado = true }
		end
	end
end
local function seguirToques()
	for x, t in toques do
		t.movio = t.movio or (x.Position - t.desde).Magnitude > TOQUE_MUEVE
		if not t.movio and not t.palanca and not t.repite and os.clock() - t.hora >= TOQUE_LARGO then
			t.repite = true
			tocarRival(t.desde)
			golpear(x)
		end
	end
end
UserInputService.InputBegan:Connect(function(x, procesado)
	if x.UserInputType == Enum.UserInputType.Touch and not procesado then -- procesado: cayó en un botón, nuestro o de Roblox
		toques[x] = { desde = x.Position, hora = os.clock(), palanca = enPalanca(x.Position), movio = false, repite = false }
	end
end)
UserInputService.InputEnded:Connect(function(x, procesado)
	local t = toques[x]
	if not t then
		return
	end
	seguirToques()
	toques[x] = nil
	if t.repite then
		dejarDeGolpear(x)
	elseif not t.movio and not procesado and os.clock() - t.hora < 0.45 then
		testigo.toques += 1
		tocarRival(t.desde)
		golpear(x)
		dejarDeGolpear(x)
	end
end)
cambio.Pressed:Connect(function()
	if not escribiendo() and yo:GetAttribute("Jalando") == nil and not Cine.dirigiendo() then
		Efectos.sonido("chasquido", nil, 1.3)
		Remotos.Cambiar:FireServer()
	end
end)
local function rodar()
	if not escribiendo() and not Menu.abierto() then
		Interfaz.apretar(0)
		esquivar()
	end
end
esquiva.Pressed:Connect(rodar)
alTocar(B.esquivar, rodar)
local function correr()
	if not escribiendo() and not Menu.abierto() then
		Interfaz.apretar(-1)
		pasoVeloz()
	end
end
veloz.Pressed:Connect(correr)
alTocar(B.paso, correr)
local function alternarMirada()
	if not escribiendo() and not Menu.abierto() and not Cine.dirigiendo() then
		Efectos.sonido("chasquido", nil, if fijo then 1.1 else 1.5)
		fijar(not fijo)
	end
end
fija.Pressed:Connect(alternarMirada)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	if fijo then
		fijar(true) -- con ratón además hay que centrarlo
	end
end)
alTocar(B.fijar, alternarMirada)
local function alternarMenu()
	if not escribiendo() and not Cine.dirigiendo() and not Novedades.abierto() then
		Efectos.sonido("boton")
		anotarPaso("menú")
		Dialogo.cerrar()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and not Menu.abierto() and Fiesta.invitacion() then
			Menu.abrir("Mapa", "amigos") -- con el mando, a la invitación se le contesta ahí
		else
			Menu.alternar()
		end
	end
end
Interfaz.alTocarMision = function()
	if not Cine.dirigiendo() then
		Efectos.sonido("boton")
		anotarPaso("misiones")
		Menu.abrir("Misiones")
	end
end
menu.Pressed:Connect(alternarMenu)
B.menu.Activated:Connect(alternarMenu)
mandoMenu.Pressed:Connect(function()
	if not Menu.abierto() then
		alternarMenu()
	end
end)
mandoB.Pressed:Connect(function()
	if Menu.abierto() then
		alternarMenu()
	else
		rodar()
	end
end)

local pociones = Interfaz.num("Obj_PocionVida")
yo:GetAttributeChangedSignal("Obj_PocionVida"):Connect(function()
	local n = Interfaz.num("Obj_PocionVida")
	if n < pociones then
		Consejero.anota("bebida")
	end
	pociones = n
end)

-- Botones propios de los objetos (cuando la barra de Roblox sólo enseña 3 casillas).
for id, b in Interfaz.objetos do
	b.Activated:Connect(function()
		Remotos.UsarObjeto:FireServer(id)
	end)
end

-- ===== Sacar un arma escondida =====
-- Mientras jalas, tocar la pantalla, el clic, la barra espaciadora, el gatillo o el botón grande cuentan como jalón.
local jalar = Instance.new("InputContext")
jalar.Name = "Jalar"
jalar.Priority = 2000
jalar.Sink = true -- que esas teclas no salten ni ataquen
jalar.Enabled = false
local jalon, rendirse = accion("Jalon", { K.MouseLeftButton, K.Space, K.ButtonX }), accion("Soltar", { K.Q, K.ButtonB })
jalon.Parent, rendirse.Parent = jalar, jalar
jalar.Parent = yo:WaitForChild("PlayerScripts")

local tirando: { id: string, piedra: BasePart, agarre: Vector3, color: Color3 }? = nil
local function terminarJalon()
	tirando = nil
	jalar.Enabled = false
	Interfaz.jalando(false)
end
-- En las escenas estorba todo: nuestra pantalla, la de Roblox y los botones de moverse.
local function pantallaLimpia(si: boolean)
	Interfaz.ocultar("escena", si)
	Interfaz.despejar("escena", si)
end
-- De pie sobre la piedra, detrás del arma y mirando hacia la entrada.
local function subirse(piedra: BasePart)
	local c, r, h = miCuerpo()
	if c and r and h then
		local alto = if h.RigType == Enum.HumanoidRigType.R6 then 3 else h.HipHeight + r.Size.Y / 2
		local pies = piedra.CFrame * CFrame.new(0, piedra.Size.Y / 2, -1.65)
		c:PivotTo(CFrame.lookAt(pies.Position + Vector3.new(0, alto + 0.1, 0), pies.Position + Vector3.new(0, alto + 0.1, 0) - piedra.CFrame.LookVector))
		r.AssemblyLinearVelocity = Vector3.zero
	end
end
local function empezarJalon(id: string)
	local mapa = workspace:FindFirstChild("Mapa")
	local c, r, h = miCuerpo()
	local piedra: BasePart? = nil
	for _, p in (if mapa then mapa:GetChildren() else {}) :: { Instance } do
		if p:GetAttribute("Escondida") == id and p:IsA("BasePart") then
			piedra = p
		end
	end
	if not piedra or not c or not r or not h then
		Remotos.Jalar:FireServer(false)
		return
	end
	Menu.cerrar()
	local agarre = Visuales.agarre(piedra)
	subirse(piedra)
	tirando = { id = id, piedra = piedra, agarre = agarre, color = Habilidades.Familias[id].color }
	yaNoGolpea()
	jalar.Enabled = true
	pantallaLimpia(true)
	Interfaz.acciones.Visible = false
	Interfaz.jalando(true)
	Animaciones.repetir(c, "Jalar")
	Cine.jalar(piedra, agarre, Visuales.ancha(piedra))
	Efectos.sonido("retumbo", agarre, 1.2, 0.7)
end
local function darJalon()
	local t = tirando
	if t then
		Remotos.Jalar:FireServer(true)
		Interfaz.golpeJalon()
		Escenas.toque(t.agarre, t.color, Interfaz.num("Jalon"))
	end
end
jalon.Pressed:Connect(darJalon)
alTocar(Interfaz.jalonBoton, function()
	if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then -- el clic ya cuenta por su cuenta
		darJalon()
	end
end)
-- El gatillo derecho no llega a las acciones: los controles de Roblox se lo quedan para activar herramientas. Se escucha directo.
UserInputService.InputBegan:Connect(function(x, procesado)
	if tirando and (x.KeyCode == K.ButtonR2 or (x.UserInputType == Enum.UserInputType.Touch and not procesado)) then
		darJalon()
	elseif x.KeyCode == K.ButtonR2 then
		golpear(K.ButtonR2)
	end
end)
UserInputService.InputEnded:Connect(function(x)
	if x.KeyCode == K.ButtonR2 then
		dejarDeGolpear(K.ButtonR2)
	end
end)
local function rendir()
	if tirando then
		Remotos.Jalar:FireServer(false)
	end
end
rendirse.Pressed:Connect(rendir)
Interfaz.soltarBoton.Activated:Connect(rendir)
yo:GetAttributeChangedSignal("Jalon"):Connect(function()
	local t = tirando
	if t then
		Visuales.jalarPiedra(t.id, Interfaz.num("Jalon"))
	end
end)
Remotos.Escondida.OnClientEvent:Connect(function(que: string, id: any)
	if que == "faltan" then
		Interfaz.requisitos(id)
	elseif que == "inicio" then
		empezarJalon(id)
	elseif que == "soltar" then
		local t = tirando
		terminarJalon()
		Cine.soltar()
		pantallaLimpia(false)
		Interfaz.acciones.Visible = true
		if t then
			Visuales.quitarPiedra(t.id) -- vuelve a su lugar en la siguiente revisión
			Efectos.sonido("choque", t.agarre, 0.6)
		end
	end
end)

-- ===== Lo que manda el servidor =====
local function personajeDe(id: unknown): Model?
	local j = if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
	return if j then j.Character else nil
end
local vencidoPor: Player? = nil -- quién me venció (llega justo después de caer)
-- Cómo fue la pelea en que caíste, para que Consejero diga qué faltó.
local function comoFue(): Consejero.Pelea
	local dura, fuertes, esquivas, bebidas = Consejero.pelea()
	local tipo, familia = Mano.enUso(yo)
	local suyo: number?, jefe: string?, elemento: string? = nil, nil, nil
	local queda: number? = nil
	if vencidoPor then
		local _, suya = Mano.enUso(vencidoPor)
		local n = vencidoPor:GetAttribute("Nivel")
		suyo, elemento = if type(n) == "number" then n else nil, suya
	else
		local c, enemigos = yo.Character, workspace:FindFirstChild("Enemigos")
		local pos, cerca = if c then c:GetPivot().Position else Vector3.zero, 60
		for _, e in if enemigos then enemigos:GetChildren() else {} do
			local info = Config.Enemigos[e.Name]
			local d = if info and e:IsA("BasePart") then (e.Position - pos).Magnitude - info.radio else 1e9
			if info and info.jefe and Cortina.adentro(e.Name) then
				d = -1 -- encerrado con un jefe, fue él
			end
			if d < cerca then
				cerca, suyo, jefe, elemento = d, if info.jefe then info.jefe.nivel else info.nivel, if info.jefe then e.Name else nil, info.elemento
				local vida, llena = e:GetAttribute("Vida"), e:GetAttribute("VidaMax")
				queda = if info.jefe and type(vida) == "number" and type(llena) == "number" and llena > 0 then math.clamp(vida / llena, 0, 1) else nil
			end
		end
	end
	local otra = Botin.leer(Interfaz.txt(if tipo == "arma" then "Poder" else "Arma"))
	local pierde = familia ~= nil and Habilidades.ventaja(familia, elemento) < 1
	return {
		nivel = Interfaz.num("Nivel"), suyo = suyo, jugador = vencidoPor ~= nil, jefe = jefe, queda = queda,
		dura = dura, fuertes = fuertes, esquivas = esquivas, bebidas = bebidas,
		abiertos = if familia then math.max(0, Interfaz.num("Abre" .. familia) - 1) else 0, pociones = Interfaz.num("Obj_PocionVida"), puntos = Interfaz.num("Puntos"),
		alcanza = math.clamp(Interfaz.num("Monedas") // Config.Objetos.PocionVida.precio, 0, Config.TopeObjetos),
		pierde = if familia and pierde then Habilidades.Familias[familia].corto else nil,
		mejor = if otra and Habilidades.ventaja(otra, elemento) >= 1 then Habilidades.Familias[otra].corto else nil,
	}
end

-- Cómo se ve cada viaje a un lugar apartado (ver server/Viajes).
local VIAJES: { [string]: { color: Color3, sonido: string, tono: number } } = {
	Alba = { color = Color3.fromRGB(255, 236, 226), sonido = "viento", tono = 1.4 },
	Elevador = { color = Color3.fromRGB(24, 18, 22), sonido = "cadenas", tono = 0.8 },
	Pluma = { color = Color3.fromRGB(255, 176, 96), sonido = "propulsor", tono = 0.7 },
	Marea = { color = Color3.fromRGB(24, 92, 128), sonido = "zambullida", tono = 0.8 },
	Campana = { color = Color3.fromRGB(214, 206, 255), sonido = "campana", tono = 0.55 },
	Sellos = { color = Color3.fromRGB(255, 236, 190), sonido = "aparicion", tono = 1 },
	Ventisca = { color = Color3.fromRGB(180, 208, 238), sonido = "viento", tono = 0.75 },
}
-- Los sellos de la puerta del último jefe (al vencer a cada uno de los otros ocho).
Sellos.alPrender = function(donde: Vector3, tono: string)
	Pixel.cubos(donde, 10, Pixel.tono(tono), 14, 0.5, 0.7, { sube = 8 })
end
Sellos.alRodar = function(donde: Vector3)
	Pixel.polvo(donde, 2, 2.4, 5)
end
Sellos.alEncender = function(_jefe: string, cuantos: number)
	local todos = #Config.Sellos
	Interfaz.avisar(if cuantos >= todos then "Encendiste los ocho sellos: se abrió la puerta al oeste del refugio" else `Se encendió un sello en la puerta al oeste del refugio ({cuantos} de {todos})`, "nivel", "sellos")
end
-- Lo que un jefe ya avisó y todavía no pega: si algo lo interrumpe (las campanas del Dragón), se borra.
local pendientes: { [() -> ()]: number } = {}
local function pendiente(quita: () -> (), dura: number)
	local ahora = os.clock()
	for f, hasta in pendientes do
		if ahora > hasta then
			pendientes[f] = nil
		end
	end
	pendientes[quita] = ahora + dura
end
local avisosMirada = 0 -- cuántas veces ya le dijimos qué hacer con la máscara del Dios
local RECIBIR: { [string]: (any) -> () } = {
	habilidad = function(d)
		local quien = personajeDe(d.quien)
		local f = Habilidades.Familias[d.familia]
		local h = if d.cerca and f.cerca then f.cerca else f.habilidades[d.indice]
		if quien and quien ~= yo.Character then
			Animaciones.tocar(quien, h.pose, d.rework > 0, h.retraso, d.combo)
		end
		Efectos.habilidad(d.familia, d.indice, d.rareza, d.pos, d.dir, d.punto, d.largo, quien, d.rework, d.quien == yo.UserId, d.cerca, d.combo)
	end,
	proyectil = function(d)
		if d.cubo then
			Pixel.proyectil(d.id, d.pos, d.dir, d.velocidad, d.alcance, d.tamano, d.cubo)
			return
		end
		Efectos.proyectil(d.id, d.familia, d.pos, d.dir, d.velocidad, d.alcance, d.tamano, d.rework or 0, d.combo or 1, d.enemigo)
	end,
	fin = function(d)
		if not Pixel.terminar(d.id) then
			Efectos.terminar(d.id)
		end
	end,
	explosion = function(d)
		if d.golpe and Efectos.golpeChico(d.golpe, d.familia, d.de, d.dir, d.pos) then
			return
		end
		Efectos.explosion(d.familia, d.pos, d.radio, d.grande, d.rework)
	end,
	mascota = Mascotas.ataca,
	dano = function(d)
		local aMi, mio = d.quien == yo.UserId, d.de == yo.UserId
		if d.mascota then -- el golpe ya lo dibujó ella: aquí sólo su número
			Efectos.dano(d, false, not mio)
			return
		end
		testigo.conecto += if mio then 1 else 0
		conecto += if mio then 1 else 0
		local muneco = d.quien == nil and Practicas.golpe(d.pos)
		if (aMi or mio) and not muneco then
			Consejero.anota("dano")
		end
		remato = remato or (mio and d.fuerte == true)
		Efectos.dano(d, aMi, not aMi and not mio)
		if aMi or mio then
			Efectos.sonido("golpe", d.pos, if aMi then 0.8 else 1.1)
		else
			Efectos.sonidoGolpe("golpe", d.pos, 1.1)
		end
		local herido = personajeDe(d.quien)
		if herido then
			Animaciones.tocar(herido, "Herido")
		end
		if aMi then
			Efectos.sacudir(0.35)
			local agresor = personajeDe(d.de)
			if agresor and not d.brasa then
				Interfaz.lePego(agresor)
			end
		end
	end,
	practica = Practicas.cuenta,
	remate = function(d)
		local quien = personajeDe(d.quien)
		if quien then
			Animaciones.remate(quien, d.familia, d.cual == 4)
		end
		Efectos.remate(d.familia, d.rareza, d.pos, d.dir, d.sobre, d.cual, d.frente, quien, d.quien ~= yo.UserId, Habilidades.CAMBIA)
	end,
	despertar = function(d)
		local quien = personajeDe(d.quien)
		if quien then
			Animaciones.tocar(quien, "Alzar", true)
		end
		if d.quien == yo.UserId then
			Letreros.callar(3.4)
			Menu.cerrar() -- que se vea cómo despierta…
			task.delay(3.4, Menu.gano) -- …y luego cuánto subió
		end
		Efectos.despertar(d.familia, d.pos, nil, d.quien ~= yo.UserId, d.rework)
	end,
	evoluciona = function(d)
		local quien, final = personajeDe(d.quien), d.rareza >= Botin.FINAL
		if quien then
			Animaciones.tocar(quien, "Alzar", true)
		end
		if d.quien == yo.UserId then
			local dura = if final then 5.4 else 3.4
			Letreros.callar(dura)
			Menu.cerrar()
			task.delay(dura, Menu.gano)
		end
		Efectos.evoluciona(d.familia, d.rareza, d.pos, d.quien ~= yo.UserId, d.despierta)
	end,
	objeto = function(d)
		local quien = personajeDe(d.quien)
		if quien then
			Animaciones.tocar(quien, "Beber")
		end
		if d.quien == yo.UserId then
			Interfaz.gastoObjeto()
		end
		Efectos.objeto(d.pos, d.objeto, Config.Objetos[d.objeto].color)
	end,
	estado = function(d)
		Efectos.estado(d.pos, d.efecto, d.dur, d.familia, d.rework)
	end,
	esquivar = function(d)
		local quien = personajeDe(d.quien)
		if quien and quien ~= yo.Character then -- lo propio ya se dibujó, sin esperar al servidor
			Animaciones.tocar(quien, d.como)
			Efectos.esquivar(d.pos, quien)
		end
	end,
	saltar = function(d)
		local quien = personajeDe(d.quien)
		if quien and quien ~= yo.Character then
			Animaciones.tocar(quien, "SaltoAire")
			Efectos.saltar(d.pos)
		end
	end,
	paso = function(d)
		local quien = personajeDe(d.quien)
		if quien then
			Animaciones.tocar(quien, "PasoVeloz")
		end
		Efectos.paso(d.pos, d.a, quien)
		if d.quien == yo.UserId then
			local _, r = miCuerpo()
			if r then
				r.AssemblyLinearVelocity = Vector3.zero -- llegas parado, no con la carrera o la caída que traías
			end
			Cine.tiron(14)
			Cine.lineas(Color3.fromRGB(150, 226, 255), 0.22)
		end
	end,
	justa = function(d)
		local propio = d.quien == yo.UserId
		if propio then
			contra = os.clock() + 2
			Interfaz.anunciar({ titulo = "¡Esquiva justa!", icono = "Esquivar", sub = "Tu siguiente golpe es el remate", color = Color3.fromRGB(255, 214, 90), dura = 1.6, grupo = "justa", urge = true })
		end
		Efectos.justa(d.pos, personajeDe(d.quien), propio)
	end,
	aviso = function(d)
		Efectos.aviso(d.pos, d.radio, d.dur)
	end,
	-- los de los jefes de cuadritos
	cuadro = function(d)
		local quita = Pixel.aviso(d.pos, d.medio, d.dur, d.giro, if d.que == "bloque" or d.que == "estrella" then d.color else nil)
		pendiente(function()
			quita(nil)
		end, d.dur)
		if d.cae then
			Pixel.caer(d.pos, d.medio, d.dur, d.color)
		elseif d.brota then
			Mar.geiser(d.pos, d.medio, d.dur, d.color)
		elseif d.que == "columna" then
			Jade.columna(d)
		elseif d.que then
			Divino.cuadro(d)
		end
	end,
	onda = function(d)
		Pixel.onda(d.pos, d.desde, d.hasta, d.vel, Pixel.tono(d.color), d.giro, d.nace)
	end,
	zona = function(d)
		pendiente(Pixel.zona(d.forma, d.dur, d.tono), d.dur)
		if d.tono == "ABISMO" and d.forma.tipo == "tablero" then
			Mar.espinas(d.forma, d.dur)
		elseif d.que then
			Divino.zona(d)
		end
	end,
	-- los del Dios Olvidado
	rayo = function(d)
		pendiente(Divino.rayo(d), d.aviso)
	end,
	aspas = Divino.aspas,
	mirada = function(d)
		Divino.mirada(d)
		if avisosMirada < 3 then
			avisosMirada += 1
			Interfaz.anunciar({ titulo = "¡No lo mires!", icono = "JefeFaraon", sub = "Dale la espalda a la máscara, o escóndete", color = Color3.fromRGB(255, 224, 138), dura = 1.6, grupo = "mirada", urge = true })
		end
	end,
	cura = Divino.cura,
	sello = function(d)
		Sellos.prender(d.jefe, d.dura)
	end,
	charco = function(d)
		if d.tono == "MAREA" or d.tono == "ABISMO" then
			Mar.hierve(d.forma, d.dur, d.tono)
		elseif d.tono == "JADE" or d.tono == "DRAGON" then
			Jade.arde(d.forma, d.dur, d.tono)
		else
			Pixel.charco(d.forma, d.dur, d.tono)
		end
	end,
	chorro = function(d) -- algo revienta del piso hacia arriba (vapor, fuego…)
		Pixel.chorro(d.pos, d.lado, d.alto, Pixel.tono(d.tono))
	end,
	muro = function(d)
		if d.mar then
			Mar.marea(d)
		elseif d.plumas then
			Jade.plumas(d)
		elseif d.luz and (d.tono == "JADE" or d.tono == "DRAGON") then
			Jade.garra(d)
		elseif d.luz then
			Pixel.ola(d)
		else
			Pixel.muro(d)
		end
	end,
	barrido = function(d)
		if d.dura < 0.7 and (d.tono == "MAREA" or d.tono == "ABISMO") then -- la cola del Leviatán
			Mar.barre(d)
			return
		elseif d.tono == "JADE" or d.tono == "DRAGON" then
			Jade.barre(d)
			return
		end
		Pixel.barrido(d)
	end,
	cristales = Jade.cristales,
	rompe = Jade.rompe,
	espiritu = Jade.espiritu,
	campana = Jade.campana,
	corta = function()
		local ahora = os.clock()
		for quita, hasta in pendientes do
			if ahora < hasta then
				quita()
			end
		end
		table.clear(pendientes)
		Jade.corta()
		Divino.corta()
		Sellos.apagar()
	end,
	-- Agua que jala hacia un punto, o viento que empuja hacia `dir`: cada quien mueve su propio cuerpo. Corriendo en contra se le gana; en
	-- el aire puede la mitad.
	corriente = function(d)
		if d.dir then
			Jade.viento(d)
		else
			Mar.remolino(d)
		end
		local hasta = os.clock() + d.dura
		local con: RBXScriptConnection
		con = RunService.PreSimulation:Connect(function(dt)
			if os.clock() > hasta or not d.raiz or not d.raiz.Parent then
				con:Disconnect()
				return
			end
			local _, r, h = miCuerpo()
			local va = if r then Vector3.new(d.pos.X - r.Position.X, 0, d.pos.Z - r.Position.Z) else Vector3.zero
			local lejos = va.Magnitude
			if not r or not h or lejos > d.radio or lejos < 2 then
				return
			end
			local dir: Vector3 = d.dir or va / lejos
			if d.dir and (va:Dot(dir) > -4 or math.abs(va.X * dir.Z - va.Z * dir.X) > d.ancho / 2) then
				return -- detrás de él, o a un lado, no sopla
			end
			local paso = (dir * d.vel + Vector3.new(-dir.Z, 0, dir.X) * d.gira) * dt * math.min(1, (d.radio - lejos) / 6) * (if h.FloorMaterial == Enum.Material.Air then 0.5 else 1)
			if paso.Magnitude > 0 and not pared(r.Position, paso + paso.Unit * 1.8) then
				r.CFrame += paso
			end
		end)
	end,
	avisoLinea = function(d)
		Efectos.avisoLinea(d.pos, d.dir, d.largo, d.ancho, d.dur)
	end,
	gesto = function(d)
		local suyo = Visuales.gesto(d.raiz, d.gesto, d.dur, d)
		local donde = (d.raiz and d.raiz.Position) or nil
		local quien = if d.raiz then Config.Enemigos[d.raiz:GetAttribute("Tipo") or ""] else nil
		if d.gesto == "aullido" then
			Efectos.sonido("aullido", donde, 0.9)
		elseif quien and quien.salta and (d.gesto == "alerta" or d.gesto == "carga") then -- los lobos gruñen; entre más grande, más grave
			Efectos.sonido("grunido", donde, 6 / quien.altura + 0.1, if d.gesto == "carga" then 1.2 else 0.7)
		elseif not suyo and (d.gesto == "carga" or d.gesto == "alzar") then
			Efectos.sonido("rugido", donde, 0.9)
		end
	end,
	reliquia = function(d)
		Efectos.reliquia(d.familia, d.pos, d.nuevo, d.nuevo and d.quien == yo.UserId and Musica.tonada("Reliquia"))
	end,
	vincular = function(d)
		if d.quien == yo.UserId then
			Menu.cerrar()
		end
		Escenas.vincular(personajeDe(d.quien), d.familia, d.rareza, d.pos, d.quien == yo.UserId, d.despierta)
	end,
	sacar = function(d)
		local propio = d.quien == yo.UserId
		if propio then
			Menu.cerrar() -- si lo abrió al vencerla, taparía toda la escena
			terminarJalon()
			Visuales.quitarPiedra(d.familia)
			pantallaLimpia(true)
			Cine.corte(0.55)
			if d.piedra then
				subirse(d.piedra) -- a su piedra ya se había subido; al pedestal donde la venció, no
				Cine.sacar(d.piedra, function()
					pantallaLimpia(false)
					Interfaz.acciones.Visible = true
				end)
			else
				Cine.soltar()
				pantallaLimpia(false)
				Interfaz.acciones.Visible = true
			end
		end
		if d.piedra then
			Escenas.sacar(personajeDe(d.quien), d.familia, d.rareza, d.piedra, propio)
		end
	end,
	huye = function(d)
		if not d.piedra then
			return
		end
		local dura = Config.Jalar.Huye
		local hoja: BasePart? = nil
		if d.quien == yo.UserId then
			local suya = Visuales.soltarPiedra(d.familia, d.piedra)
			hoja = suya
			terminarJalon()
			pantallaLimpia(true)
			Cine.corte(0.45)
			Cine.huye(d.piedra, suya, dura)
			task.delay(dura - 0.5, Cine.viajar, Color3.fromRGB(255, 236, 226), 0.45, function()
				Cine.soltar()
				pantallaLimpia(false)
				Interfaz.acciones.Visible = true
			end)
		end
		Escenas.huye(personajeDe(d.quien), d.familia, d.piedra, hoja, dura, hoja ~= nil)
	end,
	viaje = function(d)
		if d.quien == yo.UserId then
			Menu.cerrar()
			local v = VIAJES[d.familia] or VIAJES.Alba
			Cine.viajar(v.color, 0.4)
			Efectos.sonido(v.sonido, nil, v.tono)
		end
	end,
	-- Se cerró la entrada de un jefe con uno adentro: su canción pega en ese instante. La primera vez con cada uno, además, la cámara lo presenta.
	entrada = function(d)
		local info = Config.Enemigos[d.tipo]
		local jefe = if info then info.jefe else nil
		local enemigos = workspace:FindFirstChild("Enemigos")
		local raiz = if enemigos then enemigos:FindFirstChild(d.tipo) else nil
		if not jefe then
			return
		end
		Menu.cerrar()
		Musica.poner(d.tipo, true)
		if d.escena and raiz and raiz:IsA("BasePart") and not Cine.dirigiendo() then
			pantallaLimpia(true)
			Cine.entrada(jefe.cortina, raiz, function()
				pantallaLimpia(false)
				Interfaz.acciones.Visible = not Menu.abierto()
			end)
			task.delay(Cine.Puerta + 0.1, function()
				Cine.tarjeta(`JEFE · NIVEL {jefe.nivel}`, info.nombre, jefe.lema, Pixel.tono(jefe.cortina.tono)[2], Config.Cortina.Escena - Cine.Puerta + 0.5, d.tipo)
			end)
		end
	end,
	rebote = function(d)
		Efectos.rebote(d.pos)
	end,
	caida = function(d)
		local quien = personajeDe(d.quien)
		if d.quien == yo.UserId then
			-- Al morir, la cámara de Roblox sigue a la cabeza y se hundiría en el piso con ella: mejor el centro, que se queda quieto.
			local centro, cam = if quien then quien:FindFirstChild("HumanoidRootPart") else nil, workspace.CurrentCamera
			if cam and centro and centro:IsA("BasePart") then
				cam.CameraSubject = centro
				if (cam.CFrame.Position - cam.Focus.Position).Magnitude < 2 then
					yo.CameraMinZoomDistance = 12 -- jugaba en primera persona: se aleja para no quedar dentro del cuerpo
				end
			end
			vencidoPor = nil
			testigo.caidas += 1
			Cine.derrota()
			Musica.tonada("Caida")
			task.delay(0.12, function() -- si fue otro jugador, su nombre llega enseguida
				local p = comoFue()
				local cual, consejo = Consejero.elige(p)
				local queda = if p.jefe and p.queda then math.max(1, math.ceil(p.queda * 100)) else 100
				porDonde(`cayó ({if cual == "" then "sin consejo" else cual}; {if p.jefe then p.jefe .. " al " .. queda .. "%" else "sin jefe"}; {comoPeleo()})`)
				Consejero.acaba()
				Interfaz.anunciar({
					titulo = if vencidoPor then `Te venció {vencidoPor.DisplayName}` elseif queda <= 25 then `¡Casi! Le quedaba {queda} %` else "Caíste",
					icono = "Pelea", sub = consejo or "Vuelves al refugio en un momento…",
					color = Color3.fromRGB(255, 95, 85), dura = if consejo then 4.4 else 3, grupo = "derrota", urge = true, claro = consejo ~= nil,
				})
			end)
		end
		if quien then
			Escenas.caida(quien, d.familia, d.pos, d.rework)
		end
	end,
	victoria = function(d)
		local icono, meme = Escenas.meme(d.meme)
		if d.victima == yo.UserId then
			vencidoPor = Players:GetPlayerByUserId(d.quien)
			task.delay(1, function() -- para entonces ya se dijo; si esa persona se va, aquí no se queda guardada
				vencidoPor = nil
			end)
		end
		Efectos.meme(d.meme, d.pos)
		Escenas.victoria(d.pos, icono)
		if d.quien == yo.UserId then
			-- chiquito y arriba: nada detiene ni tapa la siguiente pelea
			Interfaz.anunciar({ titulo = `Venciste a {d.nombre}`, icono = icono, sub = meme, color = Color3.fromRGB(255, 205, 80), dura = 2.6, grupo = "victoria", urge = true })
		end
	end,
	nivel = function(d)
		Efectos.nivel(d.pos, d.quien == yo.UserId and Musica.tonada("Nivel"))
	end,
	cofre = function(d)
		Cofres.revisar() -- si lo abriste tú, la tapa salta al mismo tiempo que el brillo
		Efectos.cofre(d.pos, d.tipo, d.sale ~= nil)
		if d.sale then
			local quien = Players:GetPlayerByUserId(d.quien)
			Efectos.tesoro(d.pos, d.tipo, d.sale, d.repetida, if quien then quien.Character else nil, d.quien == yo.UserId)
		end
	end,
}
Remotos.Efecto.OnClientEvent:Connect(function(tipo: string, d: any)
	anotarPaso(tipo)
	local fn = RECIBIR[tipo]
	if fn then
		fn(d)
	end
end)
Remotos.Aviso.OnClientEvent:Connect(Interfaz.avisar)
-- En una pantalla táctil angosta la barra de Roblox sólo enseña 3 casillas y lo demás queda en una lista: el servidor necesita saberlo para
-- que el arma que tomes de esa lista también quede en la casilla 1.
local pocas = false
local function contarCasillas()
	local cam = workspace.CurrentCamera
	local son = UserInputService.TouchEnabled and cam ~= nil and cam.ViewportSize.X < 1024
	if son ~= pocas then
		pocas = son
		Remotos.Casillas:FireServer(son)
	end
end
Remotos.Inventario.OnClientEvent:Connect(function(reliquias: { [string]: number }, piezas: { string })
	contarCasillas() -- el primer aviso llega cuando el servidor ya te conoce
	Mano.inventario(reliquias)
	Menu.inventario(reliquias, piezas)
	Visuales.inventario(reliquias)
end)
Remotos.Botin.OnClientEvent:Connect(function(clave: string, repetida: boolean, origen: string)
	local familia, rareza = Botin.leer(clave)
	local function celebra()
		if string.find(clave, "^runa|") or string.find(clave, "^mascota|") or (familia and rareza >= 4 and not repetida) then
			Musica.tonada("Reliquia")
		end
	end
	if origen == "Cofre comprado" and Menu.premio(clave, repetida, celebra) then
		return -- con el menú abierto, el cofre se abre ahí
	end
	Interfaz.botin(clave, repetida, origen)
	celebra()
end)
Remotos.Ronda.OnClientEvent:Connect(Interfaz.ronda)
Remotos.Impulso.OnClientEvent:Connect(impulso)

-- Al llegar al nivel que lo enseña, sale su botón y se explica.
local nivelDeAntes = Interfaz.num("Nivel")
yo:GetAttributeChangedSignal("Nivel"):Connect(function()
	local nivel = Interfaz.num("Nivel")
	if nivelDeAntes > 0 and nivelDeAntes < Config.PasoVeloz.Nivel and nivel >= Config.PasoVeloz.Nivel then
		Interfaz.anunciar({ titulo = "💫 Aprendiste el paso veloz", sub = Interfaz.comoSeCorre(), color = Color3.fromRGB(120, 220, 255), dura = 5, grupo = "paso" })
	end
	nivelDeAntes = nivel
end)

-- ===== Personaje =====
local LEJOS = { Min = yo.CameraMinZoomDistance, Max = yo.CameraMaxZoomDistance }
local function alAparecer(c: Model)
	local h = c:WaitForChild("Humanoid") :: Humanoid
	local tenia = 0
	local function vida()
		if h.Health < tenia and h.MaxHealth > 0 then
			Consejero.duele((tenia - math.max(0, h.Health)) / h.MaxHealth)
		end
		tenia = h.Health
		Interfaz.vida(h.Health, h.MaxHealth)
	end
	h.HealthChanged:Connect(vida)
	h:GetPropertyChangedSignal("MaxHealth"):Connect(vida)
	vida()
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraSubject = h
	end
	terminarJalon()
	hombro()
	Cine.revivir()
	pantallaLimpia(false)
	Interfaz.acciones.Visible = not Menu.abierto()
	if yo.CameraMinZoomDistance > 1 then -- y al volver, otra vez en primera persona
		yo.CameraMinZoomDistance = LEJOS.Min
		yo.CameraMaxZoomDistance = LEJOS.Min
		task.wait(0.1)
		yo.CameraMaxZoomDistance = LEJOS.Max
	end
end
yo.CharacterAdded:Connect(alAparecer)
if yo.Character then
	task.spawn(alAparecer, yo.Character)
end

Idioma.iniciar()
Efectos.iniciar()
Empuje.iniciar()
Cortina.iniciar()
Animaciones.iniciar()
Visuales.iniciar()
Rivales.iniciar()
Fiesta.iniciar()
Marcador.iniciar()
Paisaje.iniciar()
Vecinos.iniciar()
Mascotas.iniciar()
Cazador.iniciar()
Senal.iniciar()
Invita.iniciar(Menu.revisar)
Novedades.iniciar()
Carga.iniciar(contexto)
task.spawn(Divino.iniciar)
task.delay(5, function()
	local prueba = yo:GetAttribute("Prueba") -- sólo lo tiene quien hizo el juego (ver server/Pruebas)
	if prueba and prueba ~= "no" and not Menu.abierto() then
		Interfaz.avisar(if prueba == "todo" then "🧪 Tienes todo al máximo · menú → Pruebas" else "🧪 Menú → Pruebas: para verlo todo rápido", "nivel")
	end
end)

-- Sin ratón no se ve a quién apuntas: una flecha señala al rival que recibiría tu golpe. Y al primer enemigo que tengas cerca,
-- un letrero te dice cómo se golpea.
local revisarMarca, ensena = 0, nil :: string?
local ensenoCombo = 0 -- segundos que lleva puesto el letrero del combo
-- Ya abrió un ataque fuerte y en plena pelea lo tiene listo sin tocarlo: cuál es ("2", "3" o "4"). Sólo al empezar el juego.
local NOVATO, OLVIDADO = 14, 5 -- hasta qué nivel se enseña, y cuántos segundos sin sacar ninguno
local function fuerteOlvidado(familia: string, rareza: number): string?
	local ahora, energia = os.clock(), Interfaz.num("Energia")
	if fuertes >= 3 or Interfaz.num("Nivel") > NOVATO or ahora < ultimoFuerte + OLVIDADO then
		return nil
	end
	for i = 2, math.min(4, Interfaz.num("Abre" .. familia)) do
		local rec = recargas[familia .. i]
		if (not rec or ahora > rec.fin) and energia >= Botin.con(familia, Habilidades.Familias[familia].habilidades[i], rareza, Interfaz.rework(familia, i)).energia then
			return tostring(i)
		end
	end
	return nil
end
local function marcar()
	local ahora = os.clock()
	if ahora < revisarMarca then
		return
	end
	revisarMarca = ahora + 0.1
	if blanco and ahora > blanco.hasta then
		blanco = nil -- que no se quede guardado el cuerpo de quien ya se fue
	end
	mirarMarchas()
	local _, r = miCuerpo()
	local _, familia, rareza = Mano.enUso(yo)
	local libre = r ~= nil and familia ~= nil and not Menu.abierto() and not Cine.dirigiendo() and tirando == nil and Interfaz.enMano() ~= "objeto"
	local rival: Rival? = nil
	if r and familia and libre then
		rival = rivalCercano(r, golpeBasico(familia, rareza).alcance + Config.Golpe.Paso)
	end
	Despeje.rival(if rival then rival.pieza else nil) -- que no te lo tape una planta
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		rival = nil
	end
	local suyo: Color3? = nil
	if rival and familia then
		suyo = Habilidades.colores(familia, Config.despertar(yo:GetAttribute("Rework" .. familia)))
	end
	Interfaz.marcar(if rival then rival.pieza else nil, suyo)
	ensena = nil
	local fuerte = if libre and familia and conecto >= 3 then fuerteOlvidado(familia, rareza) else nil
	if r and libre and (conecto < 3 or fuerte or (not remato and ensenoCombo < 14)) then
		for _, x in rivales() do
			if select(2, rumbo(r.Position, x)) < 28 then
				ensena = if conecto < 3 then "golpe" elseif fuerte then fuerte else "combo"
			end
		end
		ensenoCombo += if ensena == "combo" then 0.1 else 0
	end
end

RunService.PreRender:Connect(Gasto.de("pantalla", function()
	seguirToques()
	marcar()
	local flecha = not fijo or Menu.abierto() or Dialogo.abierto() or Novedades.abierto() -- con la mirada fija el ratón está en el centro: estorba a la mira
	if UserInputService.MouseIconEnabled ~= flecha then
		UserInputService.MouseIconEnabled = flecha
	end
	Interfaz.pistaDeGolpe(ensena)
	Interfaz.deDonde()
	if (atacando or enFila) and (Menu.abierto() or escribiendo()) then
		yaNoGolpea() -- el chat se traga el aviso de que soltaste la tecla
		enFila = nil
	end
	local q = enFila
	if q then
		if os.clock() >= q.cuando then
			enFila = nil
			usar(q.i)
		end
	elseif atacando then
		usar(1)
	end
	Interfaz.refrescarRanuras(recargas)
	-- mirar hacia donde se ataca
	local _, r, h = miCuerpo()
	if r and h then
		local girando = os.clock() < girarHasta and not fijo -- con la mirada fija, el cuerpo ya ve al frente
		if h.AutoRotate == girando then
			h.AutoRotate = not girando
		end
		if girando then
			r.CFrame = CFrame.lookAt(r.Position, r.Position + mirar)
		end
	end
end))

-- Un jefe mide como cuatro personas (y hay gigantes de siete): al entrar a su lugar la cámara se aleja sola, lo que pida su tamaño, y al
-- salir vuelve a como estaba. Cada quien la puede acercar o alejar cuando quiera.
local function paraVerlo(zona: Config.Zona): number? -- desde dónde se ve bien al jefe de ese lugar. nil: ahí no hay
	for _, tipo in Config.OrdenJefes do
		local info = Config.Enemigos[tipo]
		if info.jefe and info.jefe.zona == zona then
			return math.clamp(22 + (info.altura - 25) * 0.6, 22, 30)
		end
	end
	return nil
end
local antesDelJefe: number? = nil
local puesta = 0 -- a dónde se alejó sola la última vez
local encuadres = 0
local function encuadrar(cuanto: number?)
	encuadres += 1
	local este = encuadres
	while Cine.dirigiendo() do -- a media escena la cámara no está donde tú la dejaste
		task.wait()
		if este ~= encuadres then
			return
		end
	end
	local cam = workspace.CurrentCamera
	local d = if cam then (cam.CFrame.Position - cam.Focus.Position).Magnitude else 0
	local antes = antesDelJefe
	if cuanto and d > 2 and d < cuanto - 1 then -- en primera persona no se toca
		antesDelJefe, puesta = math.clamp(antes or d, 10, cuanto), cuanto
		yo.CameraMaxZoomDistance = LEJOS.Max
		yo.CameraMinZoomDistance = cuanto
		task.wait(0.2)
		yo.CameraMinZoomDistance = LEJOS.Min
	elseif not cuanto and antes then
		antesDelJefe = nil
		if d > antes and d < puesta + 3 then -- si la movió a mano, así se queda
			for k = 1, 10 do -- poco a poco: de golpe marea
				if este ~= encuadres then
					return -- volvió a entrar
				end
				yo.CameraMaxZoomDistance = d + (antes - d) * k / 10
				task.wait(0.04)
			end
			yo.CameraMaxZoomDistance = LEJOS.Max
		end
	end
end

-- La forja, el altar, el mostrador, el mapa grande y la maestra de armas abren su parte del menú.
for lugar, q in {
	Forja = { "Forjar", "Mejoras" }, AltarPoderes = { "Vincular", "Poderes" }, Mostrador = { "Comprar", "Tienda" }, TableroMapa = { "VerMapa", "Mapa" },
	Vecino = { "Aprender", "Guia" },
} :: { [string]: { string } } do
	task.spawn(function()
		local mapa = workspace:WaitForChild("Mapa")
		local p: Instance? = nil
		while not p do -- hay varias piezas con el mismo nombre: sólo una tiene el letrero
			for _, x in mapa:GetChildren() do
				if x.Name == lugar then
					p = p or x:FindFirstChild(q[1])
				end
			end
			if not p then
				task.wait(0.5)
			end
		end
		if p and p:IsA("ProximityPrompt") then
			p.Triggered:Connect(function()
				Efectos.sonido("boton")
				anotarPaso("menú")
				if lugar == "Forja" then
					Leccion.forja() -- la primera vez explica; después, el menú y ya
				else
					Menu.abrir(q[2])
				end
			end)
		end
	end)
end

-- Las estelas del camino a la puerta de los sellos: cada una abre el mapa en su jefe. Su runa se ve en sombra hasta que lo vences.
task.spawn(function()
	local mapa, faltan = workspace:WaitForChild("Mapa"), #Config.Sellos
	local puestas: { [Instance]: boolean } = {}
	while faltan > 0 do
		for _, x in mapa:GetChildren() do
			local jefe, p = x:GetAttribute("DeJefe"), x:FindFirstChild("Leer")
			if type(jefe) == "string" and p and p:IsA("ProximityPrompt") and not puestas[x] then
				puestas[x] = true
				faltan -= 1
				p.PromptShown:Connect(function()
					p:SetAttribute("Sombra", not Config.sello(yo, jefe))
				end)
				p.Triggered:Connect(function()
					Efectos.sonido("boton")
					Menu.abrir("Mapa", jefe)
				end)
			end
		end
		task.wait(0.5)
	end
end)

-- El testigo habla dos veces: al rato de encontrarse con un enemigo y más tarde.
task.spawn(function()
	local cuando = { 8, 60, 240 }
	local desde: number? = nil
	while #cuando > 0 do
		task.wait(0.5)
		local _, r, h = miCuerpo()
		local enemigos = workspace:FindFirstChild("Enemigos")
		if r and h and enemigos then
			for _, e in enemigos:GetChildren() do
				if e:IsA("BasePart") then
					testigo.cerca = math.min(testigo.cerca, (e.Position - r.Position).Magnitude)
				end
			end
			if testigo.cerca < 25 and not desde then
				desde = os.clock()
			end
			if desde and os.clock() - desde > cuando[1] then
				table.remove(cuando, 1)
				warn(
					`[Testigo] {UserInputService.PreferredInput.Name} toques={testigo.toques} botones={testigo.botones} trabados={testigo.trabados} cansado={testigo.cansado} ataques={testigo.ataques} conecto={testigo.conecto} `
						.. `cerca={math.floor(testigo.cerca)} modo={Interfaz.enMano()} camina={h.WalkSpeed} escena={Cine.dirigiendo()} menu={Menu.abierto()}`
				)
			end
		end
	end
end)

local empezo, tirones = os.clock(), 0
local function acaba(hace: number): string -- lo que acababa de pasar
	local dice = {}
	for _, x in pasos do
		if os.clock() - x.cuando < hace then
			table.insert(dice, `{x.que} hace {string.format("%.1f", os.clock() - x.cuando)}`)
		end
	end
	return table.concat(dice, " · ")
end
-- Quién se está tardando: la tarjeta de video, el procesador que le manda los dibujos o nuestros programas (Gasto), y cuánto hay que dibujar.
local function cuesta(): string
	return string.format("tarjeta %.1f ms, procesador %.1f, cuadro %.1f, latido %.1f", Stats.RenderGPUFrameTime * 1000, Stats.RenderCPUFrameTime * 1000, Stats.FrameTime * 1000, Stats.HeartbeatTime * 1000)
		.. `; programas: {Gasto.dice()}; {Stats.SceneDrawcallCount} dibujos con {math.round(Stats.SceneTriangleCount / 1000)} mil triángulos, `
		.. `sombras {Stats.ShadowsDrawcallCount}, pantalla {Stats.UI2DDrawcallCount} y {Stats.UI3DDrawcallCount}`
end
RunService:BindToRenderStep("Testigo", Enum.RenderPriority.Last.Value, function(dt)
	mide.cuadros += 1
	mide.largo = math.max(mide.largo, dt)
	local ahora = os.clock()
	if dt > 0.15 and ahora - empezo > 12 and tirones < 12 then
		tirones += 1
		warn(`[Testigo] tirón de {math.floor(dt * 1000)} ms a los {math.floor(ahora - empezo)} s (vestido {math.floor(Paisaje.vestido() * 100)}%): {acaba(dt + 1.5)}; estrenó {Gasto.estrenos()}`)
	end
	local van = ahora - mide.desde
	if van < 0.5 then
		return
	end
	local estreno, antes = Gasto.corta(mide.cuadros), mide.texturas
	mide.texturas = if Stats.MemoryTrackingEnabled then Stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsTexture) else 0
	if ahora - empezo > 20 then
		local malo = if mide.cuadros / van < 40 then 1 else 0
		if estreno then
			mide.con += 1
			mide.conLento += malo
		else
			mide.sin += 1
			mide.sinLento += malo
		end
	end
	if mide.cuadros / van < 28 and ahora - empezo > 20 and ahora - mide.lento > 4 and mide.lentos < 15 then
		mide.lento, mide.lentos = ahora, mide.lentos + 1
		warn(`[Testigo] lento: {math.floor(mide.cuadros / van)} cuadros (el más largo, {math.floor(mide.largo * 1000)} ms) a los {math.floor(ahora - empezo)} s en {testigo.clima}: {cuesta()}; estrenó {Gasto.estrenos()}; texturas {math.round(mide.texturas)} MB ({string.format("%+.1f", mide.texturas - antes)}); {acaba(2)}`)
	end
	local que = { mide.que }
	for _, tipo in Config.OrdenJefes do
		if Cortina.adentro(tipo) then
			pesar(tipo, false)
			table.insert(que, tipo)
			Consejero.sigue()
		end
	end
	for _, q in que do
		local x = peso[q]
		if x then
			x.menos, x.largo = math.min(x.menos, mide.cuadros / van), math.max(x.largo, mide.largo)
		end
	end
	if ahora > mide.hasta then
		mide.que = ""
	end
	mide.cuadros, mide.largo, mide.desde = 0, 0, ahora
end)
task.spawn(function()
	local figuras = ""
	while true do
		task.wait(20)
		local lista = {}
		for que, x in peso do
			if x.menos < 999 then
				table.insert(lista, `{que}{if x.veces > 0 then ` x{x.veces}` else ""} {math.floor(x.menos)} ({math.floor(x.largo * 1000)} ms)`)
				peso[que] = nil
			end
		end
		if #lista > 0 then
			table.sort(lista)
			warn(`[Testigo] cuadros por segundo: {table.concat(lista, " · ")}`)
		end
		local van = Espiritu.cuenta() -- los jefes y las armas gigantes del ataque 4
		if van ~= figuras then
			figuras = van
			warn(`[Testigo] figuras gigantes: {van}`)
		end
	end
end)

-- En qué se le va la memoria a este aparato: la de los celulares es poca, y así se sabe qué conviene aligerar.
type Gasto = { que: string, mb: number }
local pesado: { [string]: boolean } = {}
local function pesarLugar(clima: string) -- cuánta memoria lleva y cuánto cuesta dibujar cada lugar, al rato de llegar por primera vez
	anotarPaso(`llega a {clima}`)
	testigo.clima = clima
	if not pesado[clima] then
		pesado[clima] = true
		task.delay(8, function()
			warn(
				`[Testigo] en {clima}: {math.round(Stats:GetTotalMemoryUsageMb())} MB (programas {gcinfo() // 1024}), {Stats.InstanceCount} cosas; {cuesta()}`
			)
		end)
	end
end
task.spawn(function()
	warn(`[Testigo] memoria al entrar: {math.round(Stats:GetTotalMemoryUsageMb())} MB, programas {gcinfo() // 1024}; idioma {Idioma.cual()} ({yo.LocaleId})`)
	for _, espera in { 40, 80, 120, 180, 240, 300, 300, 300 } do
		task.wait(espera)
		local lista: { Gasto } = {}
		if Stats.MemoryTrackingEnabled then
			for _, que in Enum.DeveloperMemoryTag:GetEnumItems() do
				local mb = Stats:GetMemoryUsageMbForTag(que)
				if mb >= 10 then
					table.insert(lista, { que = que.Name, mb = mb })
				end
			end
		end
		table.sort(lista, function(a: Gasto, b: Gasto)
			return a.mb > b.mb
		end)
		local dice = {}
		for i, x in lista do
			if i <= 9 then
				table.insert(dice, `{x.que} {math.round(x.mb)}`)
			end
		end
		warn(`[Testigo] memoria: {math.round(Stats:GetTotalMemoryUsageMb())} MB, programas {gcinfo() // 1024} ({table.concat(dice, ", ")})`)
		warn(`[Testigo] medios segundos a menos de 40 cuadros: {mide.conLento} de {mide.con} con algo recién estrenado, {mide.sinLento} de {mide.sin} sin nada nuevo`)
	end
end)

-- Y dice si a este aparato le llegaron las texturas del mapa y de los modelos (sólo en el juego publicado: ahí el servidor anota cuáles
-- son). Pieles vuelve a pedir las que fallan.
task.spawn(function()
	local lista = ReplicatedStorage:WaitForChild("Texturas", 60)
	if not lista then
		return
	end
	task.spawn(Pieles.iniciar, lista)
	local dicho: { [string]: string } = {}
	for vuelta = 1, 20 do
		task.wait(if vuelta == 1 then 20 else 60)
		local cuantas: { [string]: { string } } = { Failure = {}, Success = {}, ["con su imagen suelta"] = Pieles.sueltas() }
		for nombre, paquete in lista:GetAttributes() do
			local e = "sin permiso"
			pcall(function()
				e = ContentProvider:GetAssetFetchStatus(tostring(paquete)).Name
			end)
			cuantas[e] = cuantas[e] or {}
			table.insert(cuantas[e], nombre)
		end
		for estado, cuales in cuantas do
			table.sort(cuales)
			local x = `{#cuales}{if estado == "Success" or estado == "None" or #cuales == 0 then "" else ` ({table.concat(cuales, ", ")})`}`
			if dicho[estado] ~= x then
				dicho[estado] = x
				warn(`[Testigo] texturas {estado}: {x}`)
			end
		end
	end
end)

-- Qué suena en cada lugar. Con un jefe: silencio mientras espera, su canción desde que se cierra la entrada, y la de las ruinas si ya cayó.
local venciendo: string? = nil
local function sonar(z: Config.Zona)
	for _, tipo in Config.OrdenJefes do
		local jefe = Config.Enemigos[tipo].jefe
		if jefe and jefe.zona == z then
			local enemigos = workspace:FindFirstChild("Enemigos")
			local raiz = if enemigos then enemigos:FindFirstChild(tipo) else nil
			if raiz and Cortina.adentro(tipo) then
				venciendo = tipo
				Musica.poner(tipo, true)
				if raiz:GetAttribute("Fase") == 2 then
					Musica.furia()
				end
			elseif raiz and not raiz:GetAttribute("Caida") then
				venciendo = nil
				Musica.poner("")
			else
				if venciendo == tipo then
					venciendo = nil
					Musica.tonada("Victoria")
				end
				Musica.poner("Ruinas")
			end
			return
		end
	end
	venciendo = nil
	Musica.poner(if z == Config.Pueblo then "Refugio" else Config.Climas[z.clima].musica)
end
-- Tocar la cortina, o llegar a la puerta de un jefe despierto.
local avisoCortina: { [string]: number } = {}
local function avisarCortina(clave: string, cada: number, texto: string, tipo: string)
	local ahora = os.clock()
	if ahora > (avisoCortina[clave] or 0) then
		avisoCortina[clave] = ahora + cada
		Interfaz.avisar(texto, tipo, "cortina")
	end
end
Cortina.alTopar = function(tipo: string)
	avisarCortina("topar", 5, `La cortina no te deja salir: ¡vence {Config.alJefe(tipo)}!`, "mal")
end
Cortina.alLlegar = function(tipo: string)
	local info = Config.Enemigos[tipo]
	local jefe = info.jefe
	if jefe then
		local nivel = Interfaz.num("Nivel")
		local bajo = nivel < jefe.nivel
		avisarCortina(tipo, 150, if bajo then `{info.nombre}: es de nivel {jefe.nivel} y vas en {nivel}. Si entras, la puerta se cierra` else "Si entras, la puerta se cierra hasta que alguien gane", if bajo then "mal" else "nivel")
	end
end

-- El clima de una zona. En algunas cambia a media pelea: cuando su jefe pone la marca «Noche» (server/Jefes/JefeDios).
local function climaDe(z: Config.Zona): string
	local furia = Config.Climas[z.clima].furia
	local enemigos = if furia then workspace:FindFirstChild("Enemigos") else nil
	for _, r in if enemigos then enemigos:GetChildren() else {} do
		local info = Config.Enemigos[r.Name]
		local jefe = if info then info.jefe else nil
		if jefe and jefe.zona == z and r:GetAttribute("Noche") == true then
			return furia or z.clima
		end
	end
	return z.clima
end
local zonaActual, climaActual = "", ""
local zonas = { Config.Pueblo, Config.ZonaRoja }
table.move(Config.Lugares, 1, #Config.Lugares, 3, zonas)
table.insert(zonas, Config.Ruinas)

-- Lo que se anota cuando alguien avisa de una falla (menú → Ajustes): dónde está, qué trae, quién anda cerca, qué acaba de pasar y cómo va su
-- aparato. De los demás jugadores, sólo a qué distancia están.
function Reporte.contexto(): { string }
	local c, cam = yo.Character, workspace.CurrentCamera
	local h = if c then c:FindFirstChildOfClass("Humanoid") else nil
	local pos = if c then c:GetPivot().Position else Vector3.zero
	local function punto(p: Vector3): string
		return `({math.floor(p.X)}, {math.floor(p.Y)}, {math.floor(p.Z)})`
	end
	local cerca: { string } = {}
	local enemigos = workspace:FindFirstChild("Enemigos")
	for _, e in if enemigos then enemigos:GetChildren() else {} do
		local d = if e:IsA("BasePart") then (e.Position - pos).Magnitude else 1e9
		if d < 90 and #cerca < 10 then
			table.insert(cerca, `{e.Name} a {math.floor(d)} con {e:GetAttribute("Vida")} de {e:GetAttribute("VidaMax")}`)
		end
	end
	for _, j in Players:GetPlayers() do
		local suyo = j.Character
		local d = if j ~= yo and suyo then (suyo:GetPivot().Position - pos).Magnitude else 1e9
		if d < 90 and #cerca < 16 then
			table.insert(cerca, `un jugador a {math.floor(d)}`)
		end
	end
	local antes: { string } = {}
	for _, x in pasos do
		table.insert(antes, `{x.que} hace {string.format("%.1f", os.clock() - x.cuando)}`)
	end
	local v = if cam then cam.ViewportSize else Vector2.zero
	return {
		`a los {math.floor(os.clock() - testigo.empezo)} s en {zonaActual} ({climaActual}) {punto(pos)}, cámara {if cam then punto(cam.CFrame.Position) else "?"}, nivel {Interfaz.num("Nivel")}, `
			.. `{testigo.caidas} caídas, misión «{testigo.mision}», prueba «{Interfaz.txt("Prueba")}»`,
		`trae {Interfaz.txt("Arma")} y {Interfaz.txt("Poder")}, en la mano {Interfaz.enMano()}, vida {if h then math.floor(h.Health) else "?"} de {if h then math.floor(h.MaxHealth) else "?"}, `
			.. `energía {math.floor(Interfaz.num("Energia"))}, camina {if h then math.floor(h.WalkSpeed) else "?"}, escena {Cine.dirigiendo()}`,
		`cerca: {if #cerca == 0 then "nadie" else table.concat(cerca, ", ")}`,
		`acaba de pasar: {if #antes == 0 then "nada" else table.concat(antes, " · ")}`,
		`{UserInputService.PreferredInput.Name}, pantalla {math.floor(v.X)}x{math.floor(v.Y)}, letra {GuiService.PreferredTextSize.Name}, {math.round(mide.cuadros / math.max(os.clock() - mide.desde, 0.02))} cuadros, `
			.. `{Stats.SceneDrawcallCount} dibujos, {Stats.InstanceCount} cosas, {Carga.cuenta()}`,
	}
end

local function mirarAlrededor()
	local _, r = miCuerpo()
	local pos = if r then r.Position else nil
	local guia = Rastro.revisar(pos)
	Interfaz.flecha(if Rastro.estorba() then nil else pos, guia) -- encerrado con un jefe, ninguna flecha
	Cofres.revisar()
	if pos then
		for _, z in zonas do
			if Config.dentro(z, pos) then
				local clima = climaDe(z)
				if z.nombre ~= zonaActual or clima ~= climaActual then
					Cine.clima(Config.Climas[clima], if zonaActual == "" or Cine.viajando() then 0 else 1.6)
					Paisaje.aire(clima, z.clima)
					climaActual = clima
					anotarPaso(`cielo {clima}`)
				end
				if z.nombre ~= zonaActual then
					zonaActual = z.nombre
					pesarLugar(z.clima)
					task.spawn(encuadrar, paraVerlo(z))
					local cara = if z == Config.Nieve and not testigo.valle then Paisaje.coloso() else nil -- la primera vez, se te enseña a quién duerme al fondo
					if cara and Cine.llegada(cara, function()
						pantallaLimpia(false)
						Interfaz.acciones.Visible = not Menu.abierto()
					end) then
						testigo.valle = true
						Menu.cerrar() -- si lo abrió en el camino, taparía la escena
						pantallaLimpia(true)
						Cine.tarjeta("NIVELES 20 A 45", "El Valle del Coloso Dormido", "Camina despacio: todavía sueña", Color3.fromRGB(124, 255, 226), 3.6, "Valle")
					else
						Interfaz.zona(z, z ~= Config.Pueblo and z ~= Config.Ruinas)
					end
				end
				sonar(z)
				break
			end
		end
		local jefe: Instance?, ausente: string? = nil, nil
		local enemigos = workspace:FindFirstChild("Enemigos")
		for _, tipo in Config.OrdenJefes do
			local info = Config.Enemigos[tipo].jefe
			local suyo = enemigos and enemigos:FindFirstChild(tipo)
			local vida, entera = suyo and suyo:GetAttribute("Vida"), suyo and suyo:GetAttribute("VidaMax")
			-- estés donde estés, para que nadie vuelva a un lugar que se quedó furioso
			local enojado = type(vida) == "number" and type(entera) == "number" and vida < entera * 0.5
			Lugares.furia(tipo, enojado)
			Paisaje.furia(tipo, enojado)
			if info and Config.dentro(info.zona, pos) then
				if suyo then
					jefe = suyo
				else
					ausente = tipo
				end
			end
		end
		if jefe then
			Interfaz.jefe(jefe.Name, (jefe:GetAttribute("Vida") :: number?) or 0, (jefe:GetAttribute("VidaMax") :: number?) or 1, jefe:GetAttribute("Abierto") == true, jefe:GetAttribute("Cerrado") == true)
		else -- su sala vacía: se dice cuánto falta para que regrese
			local falta = if ausente then Interfaz.vuelve(ausente) else nil
			Interfaz.jefe(if falta then ausente else nil, 0, 1, false, false, falta)
		end
	end
end
while true do
	Firme.hacer(mirarAlrededor)
	task.wait(0.25)
end
