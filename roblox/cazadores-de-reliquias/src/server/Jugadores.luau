--!strict
-- Estado de cada jugador: nivel, atributos, inventario, energía, misiones y PvP.
-- El cliente ve su información por atributos del Player; aquí se decide todo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Datos = require(script.Parent.Datos)
local Combate = require(script.Parent.Combate)
local Mochila = require(script.Parent.Mochila)

export type Estado = {
	jugador: Player,
	partida: Datos.Partida,
	puedeGuardar: boolean,
	entidad: Combate.Entidad,
	energia: number,
	modo: string, -- lo que lleva en la mano: "arma", "poder", "objeto" o "" (nada)
	enMano: string, -- objeto en la mano
	recargas: { [string]: number }, -- "Espada2" -> os.clock() en que vuelve a estar lista
	ultima: { [string]: number }, -- límite de frecuencia por acción
	agresor: Player?,
	ultimaPos: Vector3?,
	sospechas: number,
	victimas: { [number]: number },
	muerto: boolean,
}

local Jugadores = {}
local estados: { [Player]: Estado } = {}
local azar = Random.new()

function Jugadores.estado(j: Player): Estado?
	return estados[j]
end
function Jugadores.todos(): { [Player]: Estado }
	return estados
end
function Jugadores.aviso(j: Player, texto: string, tipo: string?)
	Remotos.Aviso:FireClient(j, texto, tipo or "bien")
end

local function permitir(e: Estado, accion: string, espera: number): boolean
	local ahora = os.clock()
	if ahora < (e.ultima[accion] or 0) then
		return false
	end
	e.ultima[accion] = ahora + espera
	return true
end

local function humanoide(j: Player): Humanoid?
	local c = j.Character
	return if c then c:FindFirstChildOfClass("Humanoid") else nil
end

function Jugadores.posicion(j: Player): Vector3?
	local e, c, h = estados[j], j.Character, humanoide(j)
	local r = if c then c:FindFirstChild("HumanoidRootPart") else nil
	if e and not e.muerto and h and h.Health > 0 and r and r:IsA("BasePart") then
		return r.Position
	end
	return nil
end

local function vidaMaxima(p: Datos.Partida): number
	return Config.Jugador.VidaBase + p.atributos.Vida * Config.Jugador.VidaPorPunto
end
local function energiaMaxima(p: Datos.Partida): number
	return Config.Jugador.EnergiaBase + p.atributos.Energia * Config.Jugador.EnergiaPorPunto
end

local function publicar(e: Estado)
	local p, j = e.partida, e.jugador
	j:SetAttribute("Nivel", p.nivel)
	j:SetAttribute("Exp", p.exp)
	j:SetAttribute("ExpSubir", if p.nivel < Config.NivelMaximo then Config.expParaSubir(p.nivel) else 0)
	j:SetAttribute("Puntos", p.puntos)
	j:SetAttribute("Monedas", p.monedas)
	j:SetAttribute("Arma", p.arma)
	j:SetAttribute("Poder", p.poder)
	j:SetAttribute("Modo", e.modo)
	j:SetAttribute("EnMano", e.enMano)
	j:SetAttribute("EnergiaMax", energiaMaxima(p))
	j:SetAttribute("Esencias", p.esencias)
	for _, familia in Habilidades.Orden do
		j:SetAttribute("Mejora" .. familia, p.mejoras[familia] or 0)
		j:SetAttribute("Rework" .. familia, p.reworks[familia] or 0)
	end
	for _, jefe in Config.OrdenJefes do
		j:SetAttribute("Intentos" .. jefe, p.intentos[jefe] or 0)
	end
	for _, a in Config.Atributos do
		j:SetAttribute("Atr" .. a, p.atributos[a])
	end
	local m = Config.Misiones[p.mision]
	local avance = if m.meta then " (" .. p.avance .. "/" .. m.meta .. ")" else ""
	j:SetAttribute("Mision", m.texto .. avance)
	j:SetAttribute("Objetivo", m.objetivo or "")
	local marcador = j:FindFirstChild("leaderstats")
	if marcador then
		(marcador:FindFirstChild("Nivel") :: IntValue).Value = p.nivel;
		(marcador:FindFirstChild("Victorias") :: IntValue).Value = p.victorias
	end
end

local function mandarInventario(e: Estado)
	local lista = {}
	for clave in e.partida.objetos do
		table.insert(lista, clave)
	end
	Remotos.Inventario:FireClient(e.jugador, lista)
end

function Jugadores.darExp(j: Player, cantidad: number)
	local e = estados[j]
	if not e then
		return
	end
	local p = e.partida
	p.exp += cantidad
	local subio = false
	while p.nivel < Config.NivelMaximo and p.exp >= Config.expParaSubir(p.nivel) do
		p.exp -= Config.expParaSubir(p.nivel)
		p.nivel += 1
		p.puntos += Config.PuntosPorNivel
		subio = true
	end
	if p.nivel >= Config.NivelMaximo then
		p.exp = 0
	end
	if subio then
		local h = humanoide(j)
		if h and h.Health > 0 then
			h.Health = h.MaxHealth
		end
		Jugadores.aviso(j, `⭐ ¡Nivel {p.nivel}! Tienes {p.puntos} puntos para repartir (M)`, "nivel")
		local pos = Jugadores.posicion(j)
		if pos then
			Combate.efecto("nivel", pos, { pos = pos })
		end
	end
	publicar(e)
end

function Jugadores.darMonedas(j: Player, cantidad: number)
	local e = estados[j]
	if e then
		e.partida.monedas = math.max(0, e.partida.monedas + cantidad)
		publicar(e)
	end
end

function Jugadores.mision(j: Player, id: string)
	local e = estados[j]
	local m = e and Config.Misiones[e.partida.mision]
	if not e or not m or m.id ~= id or id == "fin" then
		return
	end
	local p = e.partida
	p.avance += 1
	if p.avance >= (m.meta or 1) then
		p.mision += 1
		p.avance = 0
		Jugadores.aviso(j, "✅ ¡Misión cumplida! +40 exp, +25 monedas", "bien")
		p.monedas += 25
		Jugadores.darExp(j, 40)
	else
		publicar(e)
	end
end

function Jugadores.darObjeto(j: Player, familia: string, rareza: number, origen: string)
	local e = estados[j]
	if not e then
		return
	end
	local p = e.partida
	local clave = Botin.clave(familia, rareza)
	local repetida = p.objetos[clave] == true
	if repetida then
		p.monedas += Botin.Rarezas[rareza].venta
	else
		p.objetos[clave] = true
		if p.poder == "" and Habilidades.Familias[familia].tipo == "poder" then
			p.poder = clave
		end
		Mochila.poner(j, clave, 1, p.reworks[familia])
	end
	publicar(e)
	mandarInventario(e)
	Remotos.Botin:FireClient(j, clave, repetida, origen)
	if rareza >= 5 and not repetida then
		for _, otro in Players:GetPlayers() do
			Jugadores.aviso(otro, `{Botin.Rarezas[rareza].icono} {j.DisplayName} consiguió {Habilidades.Familias[familia].nombre} ({Botin.Rarezas[rareza].nombre})`, "nivel")
		end
	end
end

function Jugadores.darConsumible(j: Player, id: string, cantidad: number)
	local e = estados[j]
	local info = Config.Objetos[id]
	if not e or not info then
		return
	end
	local tiene = e.partida.consumibles[id] or 0
	local nuevos = math.min(Config.TopeObjetos, tiene + cantidad)
	e.partida.consumibles[id] = nuevos
	Mochila.poner(j, id, nuevos)
	Jugadores.aviso(j, if nuevos > tiene then `{info.icono} +{nuevos - tiene} {info.nombre}` else `{info.icono} Ya no caben más ({info.nombre})`, if nuevos > tiene then "bien" else "mal")
end

function Jugadores.darEsencias(j: Player, cantidad: number)
	local e = estados[j]
	if e then
		e.partida.esencias += cantidad
		publicar(e)
		Jugadores.aviso(j, `💠 +{cantidad} esencia{if cantidad > 1 then "s" else ""} antigua{if cantidad > 1 then "s" else ""} (sirven para los reworks)`, "nivel")
	end
end

-- Objeto al azar de una tabla de probabilidades (cofres y jefes).
function Jugadores.sortear(j: Player, tabla: string, origen: string)
	local opciones = {}
	for _, familia in Habilidades.Orden do
		if not Habilidades.Familias[familia].soloJefe then
			table.insert(opciones, familia)
		end
	end
	Jugadores.darObjeto(j, opciones[azar:NextInteger(1, #opciones)], Botin.sortear(tabla, azar:NextNumber()), origen)
end

-- Premio del jefe: su poder propio (con suerte acumulada) o un objeto normal.
function Jugadores.premioJefe(j: Player, tipo: string)
	local e = estados[j]
	local info = Config.Enemigos[tipo]
	local jefe = info.jefe
	if not e or not jefe then
		return
	end
	local p = e.partida
	local intentos = p.intentos[tipo] or 0
	if azar:NextNumber() * 100 < Config.Jefe.ProbabilidadPropia + intentos * Config.Jefe.SuertePorIntento then
		p.intentos[tipo] = 0
		Jugadores.darObjeto(j, jefe.poder, Botin.sortear(jefe.tabla, azar:NextNumber()), info.nombre)
	else
		p.intentos[tipo] = intentos + 1
		Jugadores.sortear(j, jefe.tabla, info.nombre)
	end
	Jugadores.darEsencias(j, jefe.esencias)
	Jugadores.mision(j, jefe.mision)
end

-- ===== PvP =====
local function derrotaPvP(e: Estado)
	local agresor = e.agresor
	e.agresor = nil
	if not agresor or agresor == e.jugador or os.clock() - e.entidad.peleando > Config.PvP.EnCombate then
		return
	end
	local g = estados[agresor]
	if not g then
		return
	end
	local id = e.jugador.UserId
	if os.clock() - (g.victimas[id] or -1e9) < Config.PvP.RepetirVictima then
		Jugadores.aviso(agresor, "Ya venciste a este jugador hace poco: sin premio", "mal")
		return
	end
	g.victimas[id] = os.clock()
	local botin = math.min(Config.PvP.TopeMonedas, math.floor(e.partida.monedas * Config.PvP.PierdeMonedas))
	e.partida.monedas -= botin
	publicar(e)
	g.partida.victorias += 1
	g.partida.monedas += botin
	Jugadores.aviso(agresor, `⚔️ ¡Venciste a {e.jugador.DisplayName}! +{botin} monedas`, "nivel")
	Jugadores.aviso(e.jugador, `💀 {agresor.DisplayName} te venció. Perdiste {botin} monedas`, "mal")
	Jugadores.darExp(agresor, Config.PvP.Exp)
end

-- ===== Aparecer =====
local function alAparecer(e: Estado, personaje: Model)
	local h = personaje:WaitForChild("Humanoid", 10)
	if not (h and h:IsA("Humanoid")) then
		return
	end
	e.muerto = false
	e.ultimaPos = nil
	e.agresor = nil
	local ent = e.entidad
	ent.arde, ent.lento, ent.aturdido, ent.golpeado = 0, 0, 0, -100
	ent.invulnerable = os.clock() + 2
	h.MaxHealth = vidaMaxima(e.partida)
	h.Health = h.MaxHealth
	h.UseJumpPower = false
	h.WalkSpeed = Config.Jugador.Velocidad
	h.JumpHeight = Config.Jugador.Salto
	e.energia = energiaMaxima(e.partida)
	ent.escudo = 0
	e.modo, e.enMano = "", ""
	task.spawn(function() -- la barra se llena cuando el personaje ya está en el mundo
		while not personaje:IsDescendantOf(workspace) do
			if e.jugador.Character ~= personaje then
				return
			end
			task.wait()
		end
		if e.jugador:WaitForChild("Backpack", 10) and e.jugador.Character == personaje then
			Mochila.vigilar(e.jugador, personaje)
			Mochila.llenar(e.jugador, e.partida.arma, e.partida.poder, e.partida.objetos, e.partida.consumibles, e.partida.reworks)
			Mochila.empunar(e.jugador, e.partida.arma)
		end
	end)
	h.Died:Once(function()
		e.muerto = true
		derrotaPvP(e)
		task.wait(Config.Jugador.Reaparece)
		local j = e.jugador
		if j.Parent and estados[j] == e and j.Character == personaje then
			pcall(function()
				j:LoadCharacterAsync()
			end)
		end
	end)
end

local function alEntrar(j: Player)
	if estados[j] then
		return
	end
	local partida, puedeGuardar = Datos.cargar(j.UserId, function()
		return j.Parent ~= nil
	end)
	Datos.abrir(j.UserId)
	if not j.Parent then
		if puedeGuardar then
			Datos.guardar(j.UserId, partida, true)
		end
		return
	end
	local e: Estado = nil :: any -- se llena abajo; las funciones de la entidad lo usan después
	local entidad = Combate.nueva({
		nombre = j.Name, jugador = j, radio = 2, pesado = false,
		posicion = function()
			return Jugadores.posicion(j)
		end,
		elemento = function()
			local f = Botin.leer(e.partida.poder)
			return f
		end,
		arma = function()
			local f = Botin.leer(e.partida.arma)
			return f
		end,
		quitarVida = function(cantidad, atacante)
			local h = humanoide(j)
			if h and h.Health > 0 then
				if atacante and atacante.jugador then
					e.agresor = atacante.jugador
				end
				h.Health = math.max(0, h.Health - cantidad)
			end
		end,
		curar = function(cantidad)
			local h = humanoide(j)
			if h and h.Health > 0 then
				h.Health = math.min(h.MaxHealth, h.Health + cantidad)
			end
		end,
		mover = function(velocidad, duracion)
			Remotos.Impulso:FireClient(j, velocidad, duracion)
		end,
	})
	e = {
		jugador = j, partida = partida, puedeGuardar = puedeGuardar, entidad = entidad, energia = 100, modo = "", enMano = "",
		recargas = {}, ultima = {}, agresor = nil, ultimaPos = nil, sospechas = 0, victimas = {}, muerto = true,
	} :: Estado
	estados[j] = e
	j.DevEnableMouseLock = false -- Shift se usa para esquivar

	local marcador = Instance.new("Folder")
	marcador.Name = "leaderstats"
	for _, nombre in { "Nivel", "Victorias" } do
		local v = Instance.new("IntValue")
		v.Name = nombre
		v.Parent = marcador
	end
	marcador.Parent = j

	publicar(e)
	for id, hora in partida.cofres do
		j:SetAttribute("Cofre_" .. id, hora)
	end
	j:SetAttribute("Guardado", puedeGuardar)
	mandarInventario(e)
	j.CharacterAdded:Connect(function(personaje)
		alAparecer(e, personaje)
	end)
	j:LoadCharacterAsync()
	if not puedeGuardar then
		Jugadores.aviso(j, "⚠️ No se pudo abrir tu partida guardada: esta vez no se guardará", "mal")
	end
end

local function alSalir(j: Player)
	local e = estados[j]
	if not e then
		return
	end
	if not e.muerto then
		derrotaPvP(e) -- salirse en plena pelea cuenta como perder
	end
	estados[j] = nil
	Combate.quitar(e.entidad)
	if e.puedeGuardar then
		Datos.guardar(j.UserId, e.partida, true)
	end
end

-- ===== Acciones que pide el cliente =====
local function activo(e: Estado?): Estado?
	if e and Jugadores.posicion(e.jugador) and os.clock() >= e.entidad.aturdido then
		return e
	end
	return nil
end

-- Lo que lleva en la mano cambió (desde la barra de Roblox, un botón de ataque o el menú).
local function alEmpunar(j: Player, id: string?)
	local e = estados[j]
	if not e or e.muerto then
		return
	end
	local p = e.partida
	e.enMano = ""
	if not id then
		e.modo = ""
	elseif Config.Objetos[id] then
		e.modo, e.enMano = "objeto", id
	else
		local familia = Botin.leer(id)
		if not familia or not p.objetos[id] then
			return
		end
		local tipo = Habilidades.Familias[familia].tipo
		if id ~= p.arma and id ~= p.poder and os.clock() - e.entidad.peleando < Config.PvP.EnCombate then
			Jugadores.aviso(j, "No puedes cambiar de reliquia peleando con otro jugador", "mal")
			Mochila.empunar(j, p.arma)
			return
		end
		if tipo == "arma" then
			p.arma = id
		else
			p.poder = id
		end
		e.modo = tipo
	end
	publicar(e)
end

-- Un objeto de la barra (se equipa y se hace clic o se toca la pantalla).
local function usarObjeto(j: Player, id: string)
	local e = activo(estados[j])
	local h = humanoide(j)
	local pos = Jugadores.posicion(j)
	local info = Config.Objetos[id]
	if not e or not h or not pos or not info or (e.partida.consumibles[id] or 0) < 1 then
		return
	end
	local ahora, ent = os.clock(), e.entidad
	if ahora < (e.ultima.Objeto or 0) then
		Jugadores.aviso(j, `Espera {math.ceil(e.ultima.Objeto - ahora)} s para usar otro objeto`, "mal")
		return
	end
	local peleando = ahora - ent.peleando < Config.PvP.EnCombate
	if id == "PocionVida" then
		if h.Health >= h.MaxHealth then
			Jugadores.aviso(j, "Ya tienes toda la vida", "mal")
			return
		end
		ent.curar(h.MaxHealth * (if peleando then 0.2 else 0.4))
	elseif id == "PocionEnergia" then
		if e.energia >= energiaMaxima(e.partida) - 1 then
			Jugadores.aviso(j, "Ya tienes toda la energía", "mal")
			return
		end
		e.energia = math.min(energiaMaxima(e.partida), e.energia + 60)
	elseif id == "Amuleto" then
		ent.escudo = ahora + 10
	elseif id == "PiedraRegreso" then
		if peleando then
			Jugadores.aviso(j, "No puedes huir peleando con otro jugador", "mal")
			return
		end
		e.ultima.Objeto = ahora + Config.EsperaObjeto
		Combate.efecto("objeto", pos, { quien = j.UserId, pos = pos, objeto = id })
		task.wait(3)
		local c = j.Character
		if estados[j] ~= e or e.muerto or not c or ent.golpeado > ahora or (e.partida.consumibles[id] or 0) < 1 then
			Jugadores.aviso(j, "Te golpearon: la piedra no funcionó", "mal")
			return
		end
		e.ultimaPos = nil -- este viaje sí está permitido
		c:PivotTo(CFrame.new(0, 4, 30))
	end
	e.ultima.Objeto = os.clock() + Config.EsperaObjeto
	e.partida.consumibles[id] -= 1
	Mochila.poner(j, id, e.partida.consumibles[id])
	if id ~= "PiedraRegreso" then
		Combate.efecto("objeto", pos, { quien = j.UserId, pos = pos, objeto = id })
	end
end

local function usar(j: Player, tipo: unknown, indice: unknown, apunta: unknown)
	local e = activo(estados[j])
	if not e or (tipo ~= "arma" and tipo ~= "poder") or type(indice) ~= "number" or indice % 1 ~= 0 or indice < 1 or indice > 4 or typeof(apunta) ~= "Vector3" then
		return
	end
	if not (math.isfinite(apunta.X) and math.isfinite(apunta.Y) and math.isfinite(apunta.Z)) then
		return
	end
	local p = e.partida
	local familia, rareza = Botin.leer(if tipo == "arma" then p.arma else p.poder)
	local pos = Jugadores.posicion(j)
	if not familia or not pos then
		return
	end
	local h = Habilidades.Familias[familia].habilidades[indice]
	local ahora = os.clock()
	local id = familia .. indice
	if ahora < (e.recargas[id] or 0) or ahora < (e.ultima.Ritmo or 0) then
		return
	end
	if e.energia < h.energia then
		Jugadores.aviso(j, "⚡ Sin energía", "mal")
		return
	end
	e.energia -= h.energia
	if e.modo ~= tipo then -- el botón saca solo la reliquia que toca
		e.modo, e.enMano = tipo :: string, ""
		publicar(e)
		Mochila.empunar(j, if tipo == "arma" then p.arma else p.poder)
	end
	if tipo == "poder" then
		Jugadores.mision(j, "cambiar")
	end
	local espera = h.espera * Botin.Rarezas[rareza].espera
	e.recargas[id] = ahora + espera - 0.05 -- pequeño margen por la conexión
	e.ultima.Ritmo = ahora + 0.25 -- no se pueden soltar todas las habilidades a la vez
	j:SetAttribute("Energia", math.floor(e.energia))

	local hacia = Vector3.new(apunta.X - pos.X, 0, apunta.Z - pos.Z)
	local dir = if hacia.Magnitude > 0.1 then hacia.Unit else Vector3.new(0, 0, -1)
	local punto = pos
	if h.forma == "area" then
		local lejos = Combate.despejado(pos, dir, math.min(hacia.Magnitude, h.alcance))
		punto = pos + dir * lejos
	end
	local atributo = if tipo == "arma" then p.atributos.Arma else p.atributos.Poder
	local rework = p.reworks[familia] or 0
	local fuerza = 1 + atributo * Config.Jugador.DanoPorPunto + Config.danoMejora(p.mejoras[familia] or 0, rework)
	Combate.ejecutar(e.entidad, familia, indice, rareza, fuerza, dir, punto, rework)
end

local function esquivar(j: Player)
	local e = activo(estados[j])
	if not e or e.energia < Config.Esquivar.Costo or not permitir(e, "Esquivar", Config.Esquivar.Espera - 0.05) then
		return
	end
	e.energia -= Config.Esquivar.Costo
	j:SetAttribute("Energia", math.floor(e.energia))
	e.entidad.invulnerable = math.max(e.entidad.invulnerable, os.clock() + Config.Esquivar.Invulnerable)
	local pos = Jugadores.posicion(j)
	if pos then
		Combate.efecto("esquivar", pos, { quien = j.UserId, pos = pos })
	end
end

local function cambiar(j: Player)
	local e = estados[j]
	if not e or not permitir(e, "Cambiar", 0.3) then
		return
	end
	if e.modo ~= "poder" and e.partida.poder == "" then
		Jugadores.aviso(j, "Aún no tienes poderes: abre cofres o vence jefes", "mal")
		return
	end
	Mochila.empunar(j, if e.modo == "poder" then e.partida.arma else e.partida.poder)
end

local function equipar(j: Player, clave: unknown)
	local e = estados[j]
	if not e or type(clave) ~= "string" or #clave > 30 or not e.partida.objetos[clave] or not permitir(e, "Equipar", 0.3) then
		return
	end
	if os.clock() - e.entidad.peleando < Config.PvP.EnCombate then
		Jugadores.aviso(j, "No puedes cambiar de equipo peleando con otro jugador", "mal")
		return
	end
	local familia = Botin.leer(clave)
	if not familia then
		return
	end
	if Habilidades.Familias[familia].tipo == "arma" then
		e.partida.arma = clave
	else
		e.partida.poder = clave
	end
	publicar(e)
	Mochila.empunar(j, clave)
end

local function subirAtributo(j: Player, nombre: unknown)
	local e = estados[j]
	if not e or type(nombre) ~= "string" or not permitir(e, "Atributo", 0.05) then
		return
	end
	local p = e.partida
	local actual = p.atributos[nombre]
	if not actual or p.puntos < 1 or actual >= Config.TopeAtributo then
		return
	end
	p.atributos[nombre] = actual + 1
	p.puntos -= 1
	local h = humanoide(j)
	if h and nombre == "Vida" and h.Health > 0 then
		h.MaxHealth = vidaMaxima(p)
		h.Health += Config.Jugador.VidaPorPunto
	end
	publicar(e)
	Jugadores.mision(j, "punto")
end

-- Zona de mejoras: sube el nivel de una reliquia o la despierta (rework).
local function mejorar(j: Player, familia: unknown, que: unknown)
	local e = activo(estados[j])
	local pos = Jugadores.posicion(j)
	if not e or not pos or type(familia) ~= "string" or (que ~= "nivel" and que ~= "rework") or not permitir(e, "Mejorar", 0.25) then
		return
	end
	local f = Habilidades.Familias[familia]
	if not f then
		return
	end
	local p = e.partida
	local tiene = false
	for clave in p.objetos do
		tiene = tiene or Botin.leer(clave) == familia
	end
	if not tiene then
		return
	end
	if not Config.dentro(Config.Pueblo, pos) then
		Jugadores.aviso(j, "Las mejoras se hacen en la forja del refugio", "mal")
		return
	end
	local nivel, rework = p.mejoras[familia] or 0, p.reworks[familia] or 0
	if que == "nivel" then
		if nivel >= Config.Mejora.Tope then
			return
		end
		local precio = Config.precioMejora(nivel)
		if p.monedas < precio then
			Jugadores.aviso(j, "Te faltan monedas", "mal")
			return
		end
		p.monedas -= precio
		p.mejoras[familia] = nivel + 1
		Jugadores.aviso(j, `⬆️ {f.nombre} sube a nivel {nivel + 1}`, "bien")
		publicar(e)
		Jugadores.mision(j, "mejora")
	else
		local r = Config.Mejora.Rework[rework + 1]
		if not r then
			return
		end
		if nivel < r.nivel then
			Jugadores.aviso(j, `Primero sube la reliquia a nivel {r.nivel}`, "mal")
			return
		elseif p.monedas < r.monedas or p.esencias < r.esencias then
			Jugadores.aviso(j, `Necesitas 🪙 {r.monedas} y 💠 {r.esencias} esencias (las sueltan los jefes)`, "mal")
			return
		end
		p.monedas -= r.monedas
		p.esencias -= r.esencias
		p.reworks[familia] = rework + 1
		publicar(e)
		for clave in p.objetos do
			if Botin.leer(clave) == familia then
				Mochila.poner(j, clave, 1, rework + 1)
			end
		end
		Jugadores.aviso(j, `🌟 ¡{f.nombre} despertó! {r.nombre}`, "nivel")
		Combate.efecto("despertar", pos, { quien = j.UserId, pos = pos, familia = familia })
		Jugadores.mision(j, "rework")
	end
end

local function comprar(j: Player, que: unknown)
	local e = activo(estados[j])
	local pos = Jugadores.posicion(j)
	if not e or not pos or not permitir(e, "Comprar", 0.5) then
		return
	end
	local objeto = if type(que) == "string" then Config.Objetos[que] else nil
	if que ~= "CofreComun" and que ~= "ReiniciarPuntos" and not objeto then
		return
	end
	if not Config.dentro(Config.Pueblo, pos) then
		Jugadores.aviso(j, "La tienda sólo funciona dentro del refugio", "mal")
		return
	end
	local p = e.partida
	if objeto and (p.consumibles[que :: string] or 0) >= Config.TopeObjetos then
		Jugadores.aviso(j, "Ya no te caben más", "mal")
		return
	end
	local precio = if objeto then objeto.precio elseif que == "CofreComun" then Config.Tienda.CofreComun else Config.Tienda.ReiniciarPuntos
	if p.monedas < precio then
		Jugadores.aviso(j, "Te faltan monedas", "mal")
		return
	end
	p.monedas -= precio
	if objeto then
		publicar(e)
		Jugadores.darConsumible(j, que :: string, 1)
	elseif que == "CofreComun" then
		Jugadores.sortear(j, "Comun", "Cofre comprado")
	else
		p.atributos = Datos.sinPuntos()
		p.puntos = (p.nivel - 1) * Config.PuntosPorNivel
		local h = humanoide(j)
		if h then
			h.MaxHealth = vidaMaxima(p)
			h.Health = math.min(h.Health, h.MaxHealth)
		end
		publicar(e)
		Jugadores.aviso(j, "Puntos devueltos: repártelos de nuevo", "bien")
	end
end

-- ===== Bucles =====
local function ticRapido(e: Estado, dt: number)
	local h, pos = humanoide(e.jugador), Jugadores.posicion(e.jugador)
	if not h or not pos then
		return
	end
	local ahora, ent, p = os.clock(), e.entidad, e.partida
	local quieto = ahora < ent.aturdido
	local extra = p.atributos.Velocidad * Config.Jugador.VelocidadPorPunto * (if Config.dentro(Config.ZonaRoja, pos) then Config.PvP.PesoAtributos else 1)
	local velocidad = if quieto then 0 else (Config.Jugador.Velocidad + extra) * (if ahora < ent.lento then 0.55 else 1)
	if h.WalkSpeed ~= velocidad then
		h.WalkSpeed = velocidad
	end
	local salto = if quieto then 0 else Config.Jugador.Salto
	if h.JumpHeight ~= salto then
		h.JumpHeight = salto
	end
	local porSegundo = Config.Jugador.EnergiaPorSegundo + p.atributos.Energia * Config.Jugador.EnergiaRecuperaPorPunto
	e.energia = math.min(energiaMaxima(p), e.energia + porSegundo * dt)
	local mostrada = math.floor(e.energia)
	if e.jugador:GetAttribute("Energia") ~= mostrada then
		e.jugador:SetAttribute("Energia", mostrada)
	end
	if h.Health < h.MaxHealth then
		if Config.dentro(Config.Pueblo, pos) then
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * Config.Jugador.CuraPueblo * dt)
		elseif ahora - ent.golpeado > Config.Jugador.EsperaCura then
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * Config.Jugador.CuraPorSegundo * dt)
		end
	end
end

-- Si alguien se teletransporta con trampas, vuelve a donde estaba (dos avisos seguidos para no castigar un tirón de red).
local function vigilar(e: Estado)
	local pos = Jugadores.posicion(e.jugador)
	local antes = e.ultimaPos
	if not pos then
		return
	end
	if antes and Vector3.new(pos.X - antes.X, 0, pos.Z - antes.Z).Magnitude > 160 then
		e.sospechas += 1
		local c = e.jugador.Character
		if e.sospechas >= 2 and c then
			c:PivotTo(CFrame.new(antes))
			e.sospechas = 0
		end
		return
	end
	e.sospechas = 0
	e.ultimaPos = pos
	if pos.Y < -40 then -- cayó fuera del mapa
		local h = humanoide(e.jugador)
		if h then
			h.Health = 0
		end
	end
end

function Jugadores.iniciar()
	Players.CharacterAutoLoads = false
	Mochila.alEmpunar = alEmpunar
	Mochila.alActivar = usarObjeto
	Players.PlayerAdded:Connect(alEntrar)
	Players.PlayerRemoving:Connect(alSalir)
	for _, j in Players:GetPlayers() do
		task.spawn(alEntrar, j)
	end
	Remotos.Usar.OnServerEvent:Connect(usar)
	Remotos.Esquivar.OnServerEvent:Connect(esquivar)
	Remotos.Cambiar.OnServerEvent:Connect(cambiar)
	Remotos.Equipar.OnServerEvent:Connect(equipar)
	Remotos.SubirAtributo.OnServerEvent:Connect(subirAtributo)
	Remotos.Comprar.OnServerEvent:Connect(comprar)
	Remotos.Mejorar.OnServerEvent:Connect(mejorar)

	task.spawn(function()
		while true do
			local dt = task.wait(0.1)
			for _, e in estados do
				ticRapido(e, dt)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, e in estados do
				vigilar(e)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(90)
			for j, e in estados do
				if e.puedeGuardar then
					task.spawn(Datos.guardar, j.UserId, e.partida, false)
				end
			end
		end
	end)
	game:BindToClose(function()
		for j, e in table.clone(estados) do
			if e.puedeGuardar then
				task.spawn(Datos.guardar, j.UserId, e.partida, true)
			end
		end
		Datos.esperarPendientes(25)
	end)
end

return Jugadores
