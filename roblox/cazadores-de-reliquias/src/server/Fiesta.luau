--!strict
-- La fiesta: unos cuantos cazadores que van del mismo lado. Entre ellos no se hacen daño, ni en la zona roja; cada quien ve en su pantalla la vida
-- de los demás y en el mapa dónde andan. Se entra por invitación y se sale cuando se quiera. No se guarda: dura mientras jueguen juntos.
-- Aquí se decide todo. Los aparatos sólo saben el número de la fiesta de cada quien (su atributo «Fiesta»): con eso basta para saber quién va con quién.
local Players = game:GetService("Players")

local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)

local F = Config.Fiesta
type Grupo = { id: number, son: { Player } }
local grupos: { [Player]: Grupo } = {}
local cartas: { [Player]: { [Player]: number } } = {} -- a quién -> de quién -> hasta cuándo vale
-- Con números y no con jugadores, para no guardar a nadie que ya se fue. La llave: «a|b».
local callado: { [string]: number } = {} -- b le dijo que no a a: hasta cuándo no lo puede volver a invitar
local treguas: { [string]: number } = {} -- dos que ya no van juntos: hasta cuándo no se hacen daño
-- A quien se le fue el internet: de qué fiesta era y, si por eso se acabó, quién se quedó solo esperándolo.
local vuelven: { [number]: { id: number, solo: number?, hasta: number } } = {}
local cuantos = 0

local Fiesta = {}

local function llave(a: Player, b: Player): string -- la misma, sin importar el orden
	return `{math.min(a.UserId, b.UserId)}|{math.max(a.UserId, b.UserId)}`
end
function Fiesta.juntos(a: Player, b: Player): boolean
	local g = grupos[a]
	if g and g == grupos[b] then
		return true
	end
	if next(treguas) == nil then
		return false
	end
	return os.clock() < (treguas[llave(a, b)] or 0)
end
function Fiesta.de(j: Player): { Player }
	local g = grupos[j]
	return if g then table.clone(g.son) else {}
end

local function olvidarCarta(j: Player, de: Player)
	local c = cartas[j]
	if c and c[de] then
		c[de] = nil
		if next(c) == nil then
			cartas[j] = nil
		end
		Remotos.Fiesta:FireClient(j, "quita", de.UserId)
		Remotos.Fiesta:FireClient(de, "contesto", j.UserId)
	end
end
local function entra(g: Grupo, j: Player)
	for _, x in g.son do
		Jugadores.paz(j, x)
	end
	table.insert(g.son, j)
	grupos[j] = g
	j:SetAttribute("Fiesta", g.id)
end
local function nueva(j: Player): Grupo
	cuantos += 1
	local g: Grupo = { id = cuantos, son = {} }
	entra(g, j)
	return g
end
-- Sale de la suya. `seFue`: del juego; si no tarda, regresa con los mismos.
local function sale(j: Player, seFue: boolean)
	local g = grupos[j]
	if not g then
		return
	end
	table.remove(g.son, table.find(g.son, j))
	grupos[j] = nil
	j:SetAttribute("Fiesta", nil)
	local solo = #g.son == 1
	if seFue then
		vuelven[j.UserId] = { id = g.id, solo = if solo then g.son[1].UserId else nil, hasta = os.clock() + F.Regreso }
	end
	for _, x in table.clone(g.son) do
		if not seFue then
			treguas[llave(j, x)] = os.clock() + F.Tregua
		end
		Jugadores.aviso(x, if seFue then `{j.DisplayName} se fue del juego · Si regresa pronto, vuelve a tu fiesta`
			elseif solo then `{j.DisplayName} salió · La fiesta se acabó: en {F.Tregua} segundos ya se pueden hacer daño`
			else `{j.DisplayName} salió de la fiesta · En {F.Tregua} segundos ya se pueden hacer daño`, "nivel", "fiesta")
		if solo then -- de uno no es fiesta
			grupos[x] = nil
			x:SetAttribute("Fiesta", nil)
		end
	end
end

-- ===== Lo que se pide desde el aparato =====
local function aceptar(j: Player, de: Player)
	local c = cartas[j]
	local hasta = if c then c[de] else nil
	if not hasta then
		Jugadores.aviso(j, "Esa invitación ya se venció", "mal", "fiesta")
		return
	end
	olvidarCarta(j, de)
	if grupos[j] then
		Jugadores.aviso(j, "Ya estás en una fiesta · Sal de ella para entrar a otra", "mal", "fiesta")
		return
	end
	local g = grupos[de] or nueva(de)
	if #g.son >= F.Tope then
		Jugadores.aviso(j, `La fiesta de {de.DisplayName} ya se llenó`, "mal", "fiesta")
		return
	end
	for _, x in g.son do
		Jugadores.aviso(x, `¡{j.DisplayName} entró a tu fiesta! · Entre ustedes ya no se hacen daño`, "bien", "fiesta")
	end
	entra(g, j)
	warn(`[Testigo] fiesta de {#g.son}`)
	Jugadores.aviso(j, `¡Ya estás en la fiesta de {de.DisplayName}! · Entre ustedes ya no se hacen daño`, "bien", "fiesta")
	for otro in table.clone(cartas[j] or {}) do -- las demás invitaciones ya no le sirven
		olvidarCarta(j, otro)
	end
end
-- Le manda la invitación; contesta si le llegó. `dura`: a quien acaba de entrar porque alguien lo invitó se le espera más, y a quien lo invitó
-- no se le dice nada: de eso ya se encarga Llegadas.
local function invitar(j: Player, a: Player, dura: number?): boolean
	if cartas[j] and cartas[j][a] and not grupos[j] then -- los dos quieren: ya está
		aceptar(j, a)
		return true
	end
	local g, suya = grupos[j], grupos[a]
	local nombre, clave = a.DisplayName, `{j.UserId}|{a.UserId}`
	local function no(por: string, tipo: string?): boolean
		if not dura then
			Jugadores.aviso(j, por, tipo or "mal", "fiesta")
		end
		return false
	end
	if g and #g.son >= F.Tope then
		return no(`Tu fiesta ya está llena: caben {F.Tope}`)
	elseif suya then
		return no(if suya == g then `{nombre} ya está en tu fiesta` else `{nombre} ya está en otra fiesta`)
	elseif cartas[a] and cartas[a][j] then
		return no(`Ya invitaste a {nombre} · Espera su respuesta`, "nivel")
	elseif os.clock() < (callado[clave] or 0) then
		return no(`{nombre} dijo que por ahora no · Prueba más tarde`)
	end
	local c = cartas[a] or {}
	local n = 0
	for _ in c do
		n += 1
	end
	if n >= F.Cartas then
		return no(`{nombre} tiene muchas invitaciones · Prueba en un momento`)
	end
	cartas[a] = c
	local vale = dura or F.Invitacion
	c[j] = os.clock() + vale
	Remotos.Fiesta:FireClient(a, "invita", j.UserId, vale)
	Remotos.Fiesta:FireClient(j, "espera", a.UserId, vale)
	if not dura then
		Jugadores.aviso(j, `Invitaste a {nombre} a tu fiesta`, "bien", "fiesta")
	end
	return true
end
Fiesta.invitar = invitar
local function pedir(j: Player, que: unknown, quien: unknown)
	local e = Jugadores.estado(j)
	if not e or not Jugadores.permitir(e, "Fiesta", 0.25) then
		return
	elseif que == "salir" then
		if grupos[j] then
			sale(j, false)
			Jugadores.aviso(j, `Saliste de la fiesta · En {F.Tregua} segundos ya se pueden hacer daño`, "nivel", "fiesta")
		end
		return
	end
	-- lo demás es con alguien que está jugando aquí
	local a = if type(quien) == "number" and quien == quien then Players:GetPlayerByUserId(quien) else nil
	if not a or a == j or not Jugadores.estado(a) then
		return
	elseif que == "invitar" then
		invitar(j, a)
	elseif que == "aceptar" then
		aceptar(j, a)
	elseif que == "no" and cartas[j] and cartas[j][a] then
		olvidarCarta(j, a)
		callado[`{a.UserId}|{j.UserId}`] = os.clock() + F.Rechazo
		Jugadores.aviso(a, `{j.DisplayName} dijo que por ahora no`, "nivel", "fiesta")
	end
end

-- Se le fue el internet y volvió a tiempo: con los mismos con los que iba.
function Fiesta.regresa(j: Player)
	local v = vuelven[j.UserId]
	vuelven[j.UserId] = nil
	if not v or os.clock() > v.hasta or grupos[j] then
		return
	end
	local g: Grupo? = nil
	for _, x in grupos do
		if x.id == v.id then
			g = x
		end
	end
	local espera = if v.solo then Players:GetPlayerByUserId(v.solo) else nil
	if espera and not grupos[espera] and Jugadores.estado(espera) then -- el que se quedó solo, si no se fue con otros
		g = nueva(espera)
	end
	if not g or #g.son >= F.Tope then
		return
	end
	for _, x in g.son do
		Jugadores.aviso(x, `{j.DisplayName} regresó a la fiesta`, "bien", "fiesta")
	end
	entra(g, j)
	Jugadores.aviso(j, `Regresaste a la fiesta de {g.son[1].DisplayName}`, "bien", "fiesta")
end

local function limpiar() -- lo que ya se venció
	local ahora = os.clock()
	for j, c in table.clone(cartas) do
		for de, hasta in table.clone(c) do
			if ahora > hasta then
				olvidarCarta(j, de)
			end
		end
	end
	for _, t in { callado, treguas } do
		for clave, hasta in t do
			if ahora > hasta then
				t[clave] = nil
			end
		end
	end
	for id, v in vuelven do
		if ahora > v.hasta then
			vuelven[id] = nil
		end
	end
end

function Fiesta.iniciar()
	Combate.juntos = Fiesta.juntos
	Remotos.Fiesta.OnServerEvent:Connect(pedir)
	Players.PlayerRemoving:Connect(function(j: Player)
		sale(j, true)
		for de in table.clone(cartas[j] or {}) do
			olvidarCarta(j, de)
		end
		for a, c in table.clone(cartas) do
			if c[j] then
				olvidarCarta(a, j)
			end
		end
	end)
	local antes = Jugadores.alCargar
	Jugadores.alCargar = function(j: Player)
		Fiesta.regresa(j)
		if antes then
			antes(j)
		end
	end
	Firme.cada(1, limpiar)
end

return Fiesta
