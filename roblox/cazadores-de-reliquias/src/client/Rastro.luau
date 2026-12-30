--!strict
-- «Guíame»: un rastro de flechas de luz que corre por el piso, siguiendo los caminos y los puentes, hasta el lugar que elegiste en el mapa
-- del menú; allá, una columna de luz, y encima la flecha turquesa con lo que falta (Interfaz). Se acaba al llegar.
-- También puede llevarte por tus misiones (`Rastro.seguir`): va en dorado, como su flecha, y cambia solo de lugar cuando cambia la misión.
-- Y con alguien (`Rastro.con`): un compañero de tu fiesta o un amigo; el camino se va corrigiendo mientras se mueve.
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Sitios = require(Compartido:WaitForChild("Sitios"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Cortina = require(script.Parent:WaitForChild("Cortina"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Fiesta = require(script.Parent:WaitForChild("Fiesta"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))

local yo = Players.LocalPlayer
local Rastro = {}

local TURQUESA, ORO = Color3.fromRGB(98, 232, 216), Color3.fromRGB(248, 203, 74)
local FLECHAS, PASO, VELOZ, EMPIEZA = 10, 7, 10, 5 -- cuántas, cada cuántos studs, qué tan rápido corren y a cuánto de ti nace la primera
local DESVIO = 14 -- si te sales del camino más que esto, se busca otro
local COMO = { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = false, Costs = { Rio = 6, Lava = 40, Grass = 1.5 } } -- mejor por el camino y los puentes
local LADOS = { Vector3.zero, Vector3.new(0, 0, 6), Vector3.new(6, 0, 0), Vector3.new(-6, 0, 0), Vector3.new(0, 0, -6), Vector3.new(0, 0, 12), Vector3.new(0, 0, -12) }

local meta: Sitios.Sitio? = nil
local persona: number? = nil -- con quién te lleva: su número, no su Player, para no guardar a quien ya se fue
Rastro.sigue = false -- ¿te va llevando por tus misiones?
local puntos: { Vector3 } = {} -- el camino, a ras del suelo…
local largos: { number } = {} -- …y cuánto se ha andado hasta cada punto
local hacia: Vector3? = nil -- a dónde lleva ese camino
local pedido, buscando, listo = 0, false, 0 -- el último que se pidió, si todavía no contestan y desde cuándo se puede pedir otro
Rastro.alCambiar = nil :: (() -> ())? -- lo escucha el mapa del menú

-- ===== El camino =====
local function poner(lista: { Vector3 }, a: Vector3)
	puntos, largos, hacia = lista, table.create(#lista, 0), a
	for i = 2, #lista do
		largos[i] = largos[i - 1] + (lista[i] - lista[i - 1]).Magnitude
	end
end
local function plano(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
-- Por dónde vas: cuánto camino llevas andado y qué tan lejos te quedó.
local function voy(pos: Vector3): (number, number)
	local mejor, donde = math.huge, 0
	for i = 1, #puntos - 1 do
		local a, b = puntos[i], puntos[i + 1]
		local v = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local f = if v.Magnitude > 0.01 then math.clamp(Vector3.new(pos.X - a.X, 0, pos.Z - a.Z):Dot(v) / v:Dot(v), 0, 1) else 0
		local d = plano(pos, a:Lerp(b, f))
		if d < mejor - 0.01 then
			mejor, donde = d, largos[i] + (largos[i + 1] - largos[i]) * f
		end
	end
	return donde, mejor
end
local function buscar(desde: Vector3, a: Vector3)
	pedido += 1
	local este = pedido
	buscando = true
	task.spawn(function()
		local lista: { Vector3 } = {}
		for _, lado in LADOS do -- hay lugares que por dentro son macizos: se llega a un lado
			local camino = PathfindingService:CreatePath(COMO)
			local salio = pcall(function()
				camino:ComputeAsync(desde, a + lado)
			end)
			if este ~= pedido then
				return
			end
			if salio and camino.Status == Enum.PathStatus.Success then
				for _, w in camino:GetWaypoints() do
					table.insert(lista, w.Position)
				end
				break
			end
		end
		buscando = false
		if #lista < 2 then -- no se encontró por dónde: al menos, derecho hacia allá
			lista = {}
			local n = math.max(1, math.ceil(plano(desde, a) / 8))
			for i = 0, n do
				local p = desde:Lerp(a, i / n)
				table.insert(lista, Vector3.new(p.X, Relieve.tapa(p.X, p.Z), p.Z))
			end
			listo = os.clock() + 5
		else
			listo = os.clock() + 1
		end
		poner(lista, a)
	end)
end
function Rastro.camino(): { Vector3 }
	return puntos
end

-- ===== Lo que se ve =====
type Flecha = { pieza: BasePart, cinta: Beam, alfa: number }
local flechas: { Flecha } = {}
local columna: Part? = nil
local movido: RBXScriptConnection? = nil
local rayos = RaycastParams.new()
rayos.FilterType = Enum.RaycastFilterType.Include
rayos.RespectCanCollide = true

local function apagar()
	if movido then
		movido:Disconnect()
		movido = nil
	end
	for _, f in flechas do
		f.pieza:Destroy()
	end
	table.clear(flechas)
	if columna then
		columna:Destroy()
		columna = nil
	end
end
-- En una pelea de jefe, en una escena o con el menú abierto no se pinta nada.
local function estorba(): boolean
	if not Interfaz.gui.Enabled or Cine.viajando() then
		return true
	end
	for _, tipo in Config.OrdenJefes do
		if Cortina.adentro(tipo) then
			return true
		end
	end
	return false
end
Rastro.estorba = estorba
local oculto = false
local function transparentar(f: Flecha, alfa: number)
	alfa = math.floor(alfa * 12 + 0.5) / 12
	if alfa ~= f.alfa then
		f.alfa = alfa
		f.cinta.Transparency = NumberSequence.new(alfa)
	end
end
local function mover()
	local c = yo.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not (r and r:IsA("BasePart")) or #puntos < 2 or oculto then
		for _, f in flechas do
			transparentar(f, 1)
		end
		return
	end
	local mapa, lomas = workspace:FindFirstChild("Mapa"), workspace:FindFirstChild("Lomas")
	if mapa then
		rayos.FilterDescendantsInstances = { mapa, lomas or mapa }
	end
	local llevas = voy(r.Position)
	local total, corre = largos[#largos], (os.clock() * VELOZ) % PASO
	local i = 1
	for k, f in flechas do
		local s = llevas + EMPIEZA + (k - 1) * PASO + corre
		if s > total - 1 then
			transparentar(f, 1)
			continue
		end
		while i < #puntos - 1 and largos[i + 1] < s do
			i += 1
		end
		local a, b = puntos[i], puntos[i + 1]
		local v, tramo = b - a, largos[i + 1] - largos[i]
		local p = a + v * (if tramo > 0.01 then math.clamp((s - largos[i]) / tramo, 0, 1) else 0)
		local suelo = workspace:Raycast(p + Vector3.new(0, 4, 0), Vector3.new(0, -10, 0), rayos)
		local y = math.max(if suelo then suelo.Position.Y else p.Y, Relieve.tapa(p.X, p.Z)) + 0.34
		local dir = Vector3.new(v.X, 0, v.Z)
		if dir.Magnitude > 0.05 then
			local aqui = Vector3.new(p.X, y, p.Z)
			f.pieza.CFrame = CFrame.lookAt(aqui, aqui + dir)
		end
		-- nace y se apaga poco a poco en las dos puntas
		local punta = (k - 1) + corre / PASO
		transparentar(f, 1 - math.clamp(math.min(punta + 0.35, (FLECHAS - punta) / 3), 0, 1))
	end
end
local dorado = false -- de qué color están
local function encender(oro: boolean)
	if oro ~= dorado then
		apagar()
		dorado = oro
	end
	if #flechas == 0 then
		local dibujo = if oro then "RastroOro" else "Rastro"
		for k = 1, FLECHAS do
			local pieza, cinta = Vfx.disco(dibujo, 2.8, if Imagenes.de(dibujo) then Color3.new(1, 1, 1) elseif oro then ORO else TURQUESA, 1, 0)
			pieza.Name = "Rastro"
			cinta.Transparency = NumberSequence.new(1)
			flechas[k] = { pieza = pieza, cinta = cinta, alfa = 1 }
		end
		movido = RunService.Heartbeat:Connect(mover)
	end
end
-- La columna de luz que marca el lugar desde lejos.
local function levantar(): Part
	local p = Instance.new("Part")
	p.Name = "ColumnaGuia"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
	p.Size = Vector3.one * 0.2
	local abajo, arriba = Instance.new("Attachment"), Instance.new("Attachment")
	arriba.Position = Vector3.new(0, 70, 0)
	abajo.Parent, arriba.Parent = p, p
	local v = Instance.new("Beam")
	v.Attachment0, v.Attachment1, v.Width0, v.Width1 = arriba, abajo, 6, 6
	v.Texture, v.TextureMode, v.TextureLength, v.TextureSpeed = Imagenes.de("FxCintaEnergia") or "", Enum.TextureMode.Wrap, 18, 0.5
	v.Color, v.LightInfluence, v.FaceCamera, v.Segments = ColorSequence.new(TURQUESA), 0, true, 1
	v.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0.15) })
	Dibujo.encender(v, 1.4, 0.8)
	v.Parent = p
	p.Parent = Dibujo.carpeta
	return p
end
local function plantar(a: Vector3)
	local p = columna or levantar()
	columna = p
	p.CFrame = CFrame.new(Vfx.suelo(a))
end

-- ===== Pedirlo y soltarlo =====
function Rastro.a(): string?
	return if meta then meta.id else nil
end
-- A qué lugar te lleva (nil: ya no te lleva a ninguno).
local function empezar(s: Sitios.Sitio?, quien: number?)
	meta, persona = s, quien
	pedido += 1
	buscando, listo = false, 0
	puntos, largos, hacia = {}, {}, nil
	if s or quien then
		encender(false)
	else
		apagar()
	end
	if Rastro.alCambiar then
		Rastro.alCambiar()
	end
end
function Rastro.guiar(id: string?)
	empezar(if id then Sitios.de(id) else nil, nil)
end
function Rastro.quien(): number?
	return persona
end
function Rastro.con(id: number)
	empezar(nil, id)
end
-- El punto al que hay que caminar ahora: el lugar o, si estás en uno de los que quedan aparte, primero su salida.
local function destino(zona: Config.Zona?, pos: Vector3, a: () -> Vector3?): Vector3?
	local lejos = Sitios.aparte(pos)
	if lejos and lejos ~= zona then
		local mapa = workspace:FindFirstChild("Mapa")
		local salida = mapa and mapa:FindFirstChild("Salida" .. lejos.clima)
		return if salida and salida:IsA("BasePart") then salida.Position else nil
	end
	return a()
end
-- Que el camino pintado lleve ahí: se busca otro si cambió el lugar o si te saliste. `camina`: es alguien que se mueve, y buscar el camino
-- a cada paso suyo saldría caro: sólo cuando ya se alejó, y no más de una vez por segundo.
local function mantener(pos: Vector3, a: Vector3, camina: boolean?)
	local otro = hacia == nil or (plano(hacia, a) > (if camina then 12 else 3) and (not camina or os.clock() > listo))
	if not buscando and (otro or os.clock() > listo) then
		local _, lejos = voy(pos)
		if otro or lejos > DESVIO then
			buscar(pos, a)
		end
	end
end
function Rastro.seguir(si: boolean)
	Rastro.sigue = si
	if not si and not meta and not persona then
		Rastro.guiar(nil)
	end
end
-- En dorado, a lo que toca en tu misión. Cerca de ahí se apaga, y vuelve a salir si te alejas.
local function porLaMision(pos: Vector3?)
	local a: Vector3?, cerca = nil, 0
	if Rastro.sigue and pos and not oculto then
		a, cerca = Interfaz.meta(pos)
	end
	if a and pos and plano(pos, a) > cerca + (if #flechas > 0 then 0 else 8) then
		encender(true)
		mantener(pos, a)
	elseif #flechas > 0 then
		Rastro.guiar(nil)
	end
end
-- Con quien va: hasta tenerlo a un lado. Se acaba si se va del juego o si ya no te toca verlo (dejó tu fiesta, entró a la zona roja).
local function porAlguien(pos: Vector3?, id: number): Vector3?
	local j = Players:GetPlayerByUserId(id)
	local r = if j and j.Character then j.Character:FindFirstChild("HumanoidRootPart") else nil
	if not j or (r and not Fiesta.seVe(j)) then
		local dice = "Se fue del juego"
		if j then
			dice = if Fiesta.amigo(id) then `{j.DisplayName} entró a la zona roja · Sólo a los de tu fiesta los puedes seguir ahí` else `{j.DisplayName} ya no va en tu fiesta`
		end
		Interfaz.avisar(dice, "mal", "guia")
		Rastro.guiar(nil)
		return nil
	elseif not pos or not r or not r:IsA("BasePart") then -- cayó: en un momento reaparece
		return nil
	end
	local el = r.Position
	local lejos = Sitios.aparte(el)
	local a = destino(lejos, pos, function(): Vector3?
		if lejos and lejos ~= Sitios.aparte(pos) then -- está en una de las arenas lejanas: hasta su puerta
			for _, s in Sitios.Todos do
				if s.zona == lejos then
					return Sitios.donde(s)
				end
			end
		end
		return el
	end)
	if (el - pos).Magnitude < 10 then
		Interfaz.avisar(`¡Llegaste con {j.DisplayName}!`, "bien", "guia")
		Dibujo.sonido("encanto")
		Rastro.guiar(nil)
		return nil
	elseif not a then
		return nil
	end
	plantar(a)
	mantener(pos, a, true)
	return if oculto then nil else a
end
local MUNDO = 4000 -- más allá no hay nada: buscar camino desde ahí (un tramposo, quien se cae del mundo) atoraría el aparato
-- Lo llama el juego cuatro veces por segundo. Devuelve dónde va la flecha de encima.
function Rastro.revisar(donde: Vector3?): Vector3?
	local pos = if donde and math.abs(donde.X) < MUNDO and math.abs(donde.Y) < MUNDO and math.abs(donde.Z) < MUNDO then donde else nil
	local s = meta
	oculto = estorba()
	if persona then
		return porAlguien(pos, persona)
	elseif not s then
		porLaMision(pos)
		return nil
	end
	if not pos then
		return nil
	end
	local a = destino(s.zona or s.dentro, pos, function(): Vector3?
		return Sitios.donde(s, pos)
	end)
	if not a then
		return nil
	end
	local fuera = Sitios.aparte(pos) -- lo que queda adentro de un lugar apartado: en su puerta todavía no llegas
	if (s.zona and Config.dentro(s.zona, pos)) or (plano(pos, a) <= s.cerca and (if s.dentro then fuera == s.dentro else fuera == nil or fuera == s.zona)) then
		local cruce = if s.zona then Config.Cruces[s.zona.clima] else nil
		if cruce and s.zona and not Config.dentro(s.zona, pos) then -- los que quedan aparte: hasta su puerta
			Interfaz.avisar(`¡Llegaste! Por aquí se entra: {string.lower(string.sub(cruce.que, 1, 1)) .. string.sub(cruce.que, 2)}`, "bien", "guia")
		else
			Interfaz.avisar(`¡Llegaste! {s.nombre}`, "bien", "guia")
		end
		Dibujo.sonido("encanto")
		Rastro.guiar(nil)
		return nil
	end
	plantar(a)
	mantener(pos, a)
	return if oculto then nil else a
end

return Rastro
