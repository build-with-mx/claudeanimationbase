--!strict
-- Estado de cada jugador: materiales, nivel, energía, misiones, objetos y escondites.
-- El servidor es la única fuente de verdad; al cliente se le muestra con atributos del Player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Datos = require(script.Parent.Datos)
local Herramientas = require(script.Parent.Herramientas)
local Escondites = require(script.Parent.Escondites)
local Mapa = require(script.Parent.Mapa)

type Partida = Datos.Partida

export type Estado = {
	jugador: Player,
	partida: Partida,
	puedeGuardar: boolean,
	corriendo: boolean,
	bloqueando: boolean,
	invulnerableHasta: number, -- os.clock(): mientras rueda al esquivar, nada lo daña
	lentoHasta: number, -- os.clock(): enredado en telaraña
	atascadoHasta: number, -- os.clock(): atrapado por un juguete (no se mueve; rodar lo suelta)
	furiaHasta: number, -- habilidad Furia: más daño
	aguanteHasta: number, -- habilidad Silbato: menos daño recibido
	aguante: number, -- fracción que se quita mientras dure
	ultimoGolpe: number, -- os.clock() del último daño recibido
	ultimaAccion: { [string]: number }, -- para limitar la frecuencia de cada remoto
}

local Jugadores = {}

local estados: { [Player]: Estado } = {}
local aplicarVelocidad: (Estado) -> () -- se define más abajo
local mapa: Mapa.Datos

-- Lo que pasa al empezar cada misión (lo conecta init: p. ej. sacar la hormiga del tutorial).
Jugadores.alEmpezarMision = nil :: ((Player, string) -> ())?

function Jugadores.estado(jugador: Player): Estado?
	return estados[jugador]
end

function Jugadores.todos(): { [Player]: Estado }
	return estados
end

function Jugadores.aviso(jugador: Player, texto: string, tipo: string?)
	Remotos.Aviso:FireClient(jugador, texto, tipo or "bien")
end

-- Limita cuántas veces por segundo se acepta una acción del cliente.
function Jugadores.permitir(e: Estado, accion: string, espera: number): boolean
	local ahora = os.clock()
	if ahora - (e.ultimaAccion[accion] or 0) < espera then
		return false
	end
	e.ultimaAccion[accion] = ahora
	return true
end

local function humanoide(jugador: Player): Humanoid?
	local personaje = jugador.Character
	return if personaje then personaje:FindFirstChildOfClass("Humanoid") else nil
end

local function raiz(jugador: Player): BasePart?
	local personaje = jugador.Character
	local r = if personaje then personaje:FindFirstChild("HumanoidRootPart") else nil
	return if r and r:IsA("BasePart") then r else nil
end
Jugadores.raiz = raiz

local function vidaMaxima(nivel: number): number
	return Config.VidaBase + (nivel - 1) * Config.VidaPorNivel
end

local function publicarMateriales(e: Estado)
	for clave, valor in e.partida.materiales do
		e.jugador:SetAttribute(clave, valor)
	end
	e.jugador:SetAttribute("Vendas", e.partida.vendas)
	local objetos = {}
	for id in e.partida.objetos do
		table.insert(objetos, id)
	end
	table.sort(objetos)
	e.jugador:SetAttribute("Objetos", table.concat(objetos, ","))
end

local function publicarNivel(e: Estado)
	local p = e.partida
	local actual = Config.ExpPorNivel[p.nivel] or 0
	local siguiente = Config.ExpPorNivel[p.nivel + 1]
	e.jugador:SetAttribute("Nivel", p.nivel)
	e.jugador:SetAttribute("ExpEnNivel", p.exp - actual)
	e.jugador:SetAttribute("ExpParaSubir", if siguiente then siguiente - actual else 0)
end

local function publicarMision(e: Estado)
	local m = Config.Misiones[e.partida.mision]
	e.jugador:SetAttribute("Mision", e.partida.mision)
	e.jugador:SetAttribute("MisionTexto", if m then m.texto else "")
	local objetivo: string = if m and m.objetivo then m.objetivo else ""
	if objetivo == "HormigaInicial" or objetivo == "MigajaInicial" then
		objetivo = objetivo .. "_" .. e.jugador.UserId -- éstas son personales
	end
	e.jugador:SetAttribute("Objetivo", objetivo)
end

-- Pone en la mochila las herramientas que el jugador ya tiene.
local function equipar(e: Estado)
	local mochila = e.jugador:FindFirstChildOfClass("Backpack")
	local personaje = e.jugador.Character
	if not mochila then
		return
	end
	local function tiene(id: string): boolean
		return mochila:FindFirstChild(id) ~= nil or (personaje ~= nil and personaje:FindFirstChild(id) ~= nil)
	end
	local orden = { "Espada", "Martillo" }
	for _, id in orden do
		if e.partida.objetos[id] and not tiene(id) then
			local t = Herramientas.crear(id)
			if t then
				t.Parent = mochila
			end
		end
	end
	if e.partida.vendas > 0 and not tiene("Vendas") then
		local t = Herramientas.crear("Vendas")
		if t then
			t.Parent = mochila
		end
	elseif e.partida.vendas <= 0 then
		local enMochila = mochila:FindFirstChild("Vendas")
		local enMano = if personaje then personaje:FindFirstChild("Vendas") else nil
		if enMochila then
			enMochila:Destroy()
		end
		if enMano then
			enMano:Destroy()
		end
	end
end
Jugadores.equipar = equipar

function Jugadores.darExp(jugador: Player, cantidad: number)
	local e = estados[jugador]
	if not e then
		return
	end
	local p = e.partida
	p.exp += cantidad
	while p.nivel < Config.NivelMaximo and p.exp >= Config.ExpPorNivel[p.nivel + 1] do
		p.nivel += 1
		local h = humanoide(jugador)
		if h then
			h.MaxHealth = vidaMaxima(p.nivel)
			h.Health = h.MaxHealth
		end
		Jugadores.aviso(jugador, "⭐ ¡Nivel " .. p.nivel .. "! Más vida y nuevas recetas", "nivel")
	end
	publicarNivel(e)
end

function Jugadores.darMaterial(jugador: Player, material: string, cantidad: number)
	local e = estados[jugador]
	if not e or e.partida.materiales[material] == nil then
		return
	end
	e.partida.materiales[material] += cantidad
	publicarMateriales(e)
end

function Jugadores.tieneCosto(e: Estado, costo: { [string]: number }): boolean
	for material, n in costo do
		if (e.partida.materiales[material] or 0) < n then
			return false
		end
	end
	return true
end

function Jugadores.pagar(e: Estado, costo: { [string]: number })
	for material, n in costo do
		e.partida.materiales[material] -= n
	end
	publicarMateriales(e)
end

function Jugadores.darObjeto(jugador: Player, id: string)
	local e = estados[jugador]
	if not e then
		return
	end
	if id == "Vendas" then
		e.partida.vendas += 1
	else
		e.partida.objetos[id] = true
	end
	publicarMateriales(e)
	equipar(e)
	aplicarVelocidad(e)
end

function Jugadores.usarVenda(jugador: Player, cura: number): boolean
	local e = estados[jugador]
	local h = humanoide(jugador)
	if not e or not h or e.partida.vendas <= 0 or h.Health <= 0 then
		return false
	end
	if h.Health >= h.MaxHealth then
		Jugadores.aviso(jugador, "Ya tienes la vida llena", "mal")
		return false
	end
	e.partida.vendas -= 1
	h.Health = math.min(h.MaxHealth, h.Health + cura)
	publicarMateriales(e)
	equipar(e)
	return true
end

function Jugadores.comer(jugador: Player, energia: number)
	local e = estados[jugador]
	if not e then
		return
	end
	e.partida.energia = math.min(Config.Energia.Maxima, e.partida.energia + energia)
	jugador:SetAttribute("Energia", e.partida.energia)
end

function Jugadores.agregarEscondite(jugador: Player, pos: Vector3)
	local e = estados[jugador]
	if not e then
		return
	end
	local lista = e.partida.escondites
	table.insert(lista, { pos.X, pos.Y, pos.Z })
	while #lista > Config.Escondites.Maximo do
		table.remove(lista, 1) -- desaparece el más viejo
	end
	Escondites.dibujar(jugador, lista)
end

local function empezarMision(e: Estado)
	publicarMision(e)
	local m = Config.Misiones[e.partida.mision]
	local cb = Jugadores.alEmpezarMision
	if m and cb then
		task.spawn(cb, e.jugador, m.id)
	end
end

-- Avanza sólo si la misión actual es `id` (así no importa el orden de los eventos).
function Jugadores.completarMision(jugador: Player, id: string)
	local e = estados[jugador]
	if not e then
		return
	end
	local m = Config.Misiones[e.partida.mision]
	if not m or m.id ~= id or e.partida.mision >= #Config.Misiones then
		return
	end
	e.partida.mision += 1
	Jugadores.darExp(jugador, Config.Exp.Mision)
	Jugadores.aviso(jugador, "✅ ¡Hecho!", "bien")
	empezarMision(e)
end

function Jugadores.misionActual(jugador: Player): string?
	local e = estados[jugador]
	local m = if e then Config.Misiones[e.partida.mision] else nil
	return if m then m.id else nil
end

-- Al aparecer: vida según nivel, herramientas, y llevarlo a su nido más nuevo.
local function alAparecer(e: Estado, personaje: Model)
	local h = personaje:WaitForChild("Humanoid", 10)
	if not (h and h:IsA("Humanoid")) then
		return
	end
	h.MaxHealth = vidaMaxima(e.partida.nivel)
	h.Health = h.MaxHealth
	local ultimaVida = h.Health
	h.HealthChanged:Connect(function(vida)
		if vida < ultimaVida then
			e.ultimoGolpe = os.clock()
		end
		ultimaVida = vida
	end)
	-- reaparecer al morir (CharacterAutoLoads está apagado para cargar la partida primero)
	h.Died:Connect(function()
		task.wait(Players.RespawnTime)
		local jugador = e.jugador
		if jugador.Parent and estados[jugador] == e and jugador.Character == personaje then
			jugador:LoadCharacterAsync()
		end
	end)
	task.defer(equipar, e)
	task.defer(aplicarVelocidad, e)
	local nidos = e.partida.escondites
	local ultimo = nidos[#nidos]
	if ultimo then
		task.defer(function()
			if personaje.Parent then
				personaje:PivotTo(CFrame.new(ultimo[1], ultimo[2] + 4, ultimo[3]))
			end
		end)
	end
end

local function alEntrar(jugador: Player)
	local partida, puedeGuardar = Datos.cargar(jugador.UserId)
	if not jugador.Parent then
		if puedeGuardar then
			Datos.guardar(jugador.UserId, partida, true)
		end
		return
	end
	local e: Estado = {
		jugador = jugador,
		partida = partida,
		puedeGuardar = puedeGuardar,
		corriendo = false,
		bloqueando = false,
		invulnerableHasta = 0,
		lentoHasta = 0,
		atascadoHasta = 0,
		furiaHasta = 0,
		aguanteHasta = 0,
		aguante = 0,
		ultimoGolpe = 0,
		ultimaAccion = {},
	}
	estados[jugador] = e
	publicarMateriales(e)
	publicarNivel(e)
	jugador:SetAttribute("Energia", partida.energia)
	jugador:SetAttribute("Guardado", puedeGuardar)
	Escondites.dibujar(jugador, partida.escondites)

	jugador.CharacterAdded:Connect(function(personaje)
		alAparecer(e, personaje)
	end)
	jugador:LoadCharacterAsync()
	empezarMision(e)
	if not puedeGuardar then
		Jugadores.aviso(jugador, "⚠️ No se pudo cargar tu partida: esta vez no se guardará", "mal")
	end
end

local function alSalir(jugador: Player)
	local e = estados[jugador]
	estados[jugador] = nil
	Escondites.borrar(jugador)
	if e and e.puedeGuardar then
		Datos.guardar(jugador.UserId, e.partida, true)
	end
end

local function velocidadDe(e: Estado): number
	local v = Config.Velocidad.Normal
	if e.bloqueando then
		v = Config.Defensa.VelocidadBloqueando
	elseif e.partida.energia <= 0 then
		v = Config.Velocidad.SinEnergia
	elseif e.corriendo then
		v = Config.Velocidad.Corriendo
		for _, r in Config.Recetas do
			local c = r.carrera
			if c and e.partida.objetos[r.id] and c > v then
				v = c
			end
		end
	end
	if os.clock() < e.atascadoHasta then
		return 0
	end
	if os.clock() < e.lentoHasta then
		v *= Config.Lento.Factor
	end
	return v
end

local function alturaSalto(e: Estado): number
	if os.clock() < e.atascadoHasta then
		return 0
	end
	local mejor = 7.2 -- la de Roblox
	for _, r in Config.Recetas do
		local s = r.salto
		if s and e.partida.objetos[r.id] and s > mejor then
			mejor = s
		end
	end
	return mejor
end

function aplicarVelocidad(e: Estado)
	local h = humanoide(e.jugador)
	local v = velocidadDe(e)
	if h and h.WalkSpeed ~= v then
		h.WalkSpeed = v
	end
	local s = alturaSalto(e)
	if h and (h.UseJumpPower or h.JumpHeight ~= s) then
		h.UseJumpPower = false
		h.JumpHeight = s
	end
end
Jugadores.aplicarVelocidad = aplicarVelocidad

-- Telaraña: frena al jugador unos segundos.
function Jugadores.ralentizar(jugador: Player, segundos: number)
	local e = estados[jugador]
	if not e or os.clock() < e.invulnerableHasta then
		return
	end
	e.lentoHasta = math.max(e.lentoHasta, os.clock() + segundos)
	jugador:SetAttribute("Enredado", true)
	aplicarVelocidad(e)
	task.delay(segundos + 0.05, function()
		if estados[jugador] == e and os.clock() >= e.lentoHasta then
			jugador:SetAttribute("Enredado", false)
			aplicarVelocidad(e)
		end
	end)
end

-- Un juguete te atrapa: no puedes moverte ni saltar unos segundos. Rodar (🌀) te suelta.
-- Devuelve si de verdad quedó atascado.
function Jugadores.atascar(jugador: Player, segundos: number): boolean
	local e = estados[jugador]
	local r = raiz(jugador)
	if not e or not r or os.clock() < e.invulnerableHasta or Config.enZonaSegura(r.Position) then
		return false
	end
	e.atascadoHasta = math.max(e.atascadoHasta, os.clock() + segundos)
	jugador:SetAttribute("Atascado", true)
	aplicarVelocidad(e)
	task.delay(segundos + 0.05, function()
		if estados[jugador] == e and os.clock() >= e.atascadoHasta then
			jugador:SetAttribute("Atascado", false)
			aplicarVelocidad(e)
		end
	end)
	return true
end

-- Cúpulas de botón (habilidad del Inventor): quien esté dentro recibe menos daño.
type Cupula = { pos: Vector3, radio: number, hasta: number, reduccion: number }
local cupulas: { Cupula } = {}
function Jugadores.agregarCupula(pos: Vector3, radio: number, duracion: number, reduccion: number)
	table.insert(cupulas, { pos = pos, radio = radio, hasta = os.clock() + duracion, reduccion = reduccion })
end

-- Cuánto multiplica el daño que hace el jugador (Furia).
function Jugadores.multiplicadorDano(jugador: Player): number
	local e = estados[jugador]
	return if e and os.clock() < e.furiaHasta then 1.5 else 1
end

function Jugadores.darFuria(jugador: Player, segundos: number)
	local e = estados[jugador]
	if e then
		e.furiaHasta = os.clock() + segundos
	end
end

function Jugadores.darAguante(jugador: Player, segundos: number, reduccion: number)
	local e = estados[jugador]
	if e then
		e.aguanteHasta = os.clock() + segundos
		e.aguante = reduccion
	end
end

-- Impulso del Explorador: invulnerable un momento y suelta si estaba atascado.
function Jugadores.impulso(jugador: Player, segundos: number)
	local e = estados[jugador]
	if not e then
		return
	end
	e.invulnerableHasta = math.max(e.invulnerableHasta, os.clock() + segundos)
	if os.clock() < e.atascadoHasta then
		e.atascadoHasta = 0
		jugador:SetAttribute("Atascado", false)
		aplicarVelocidad(e)
	end
end

-- Daño que un enemigo hace a un jugador. Aquí se aplican la esquiva, el bloqueo y el campamento.
-- Devuelve el daño que de verdad recibió.
function Jugadores.danar(jugador: Player, dano: number, origen: Vector3): number
	local e = estados[jugador]
	local h = humanoide(jugador)
	local r = raiz(jugador)
	if not e or not h or not r or h.Health <= 0 or Config.enZonaSegura(r.Position) then
		return 0
	end
	if os.clock() < e.invulnerableHasta then
		Remotos.Golpe:FireAllClients(r.Position + Vector3.new(0, 3, 0), "💨")
		return 0
	end
	if e.bloqueando then
		local hacia = Vector3.new(origen.X - r.Position.X, 0, origen.Z - r.Position.Z)
		local frente = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
		if hacia.Magnitude < 0.1 or hacia.Unit:Dot(frente.Unit) > 0.2 then
			local escudo = Config.receta("Escudo")
			local para = if e.partida.objetos.Escudo and escudo and escudo.bloqueo
				then escudo.bloqueo
				else Config.Defensa.BloqueoSinEscudo
			dano *= 1 - para
			Remotos.Golpe:FireAllClients(r.Position + Vector3.new(0, 3, 0), "🛡️")
		end
	end
	local ahora = os.clock()
	if ahora < e.aguanteHasta then
		dano *= 1 - e.aguante
	end
	for i = #cupulas, 1, -1 do
		local c = cupulas[i]
		if ahora > c.hasta then
			table.remove(cupulas, i)
		elseif (r.Position - c.pos).Magnitude < c.radio then
			dano *= 1 - c.reduccion
			break
		end
	end
	h:TakeDamage(dano)
	return dano
end

-- Un pececillo intenta robar: quita 1 de un material al azar. Devuelve cuál, o nil si no pudo.
function Jugadores.robar(jugador: Player): string?
	local e = estados[jugador]
	local r = raiz(jugador)
	if not e or not r or os.clock() < e.invulnerableHasta or Config.enZonaSegura(r.Position) then
		return nil
	end
	if e.bloqueando then
		Remotos.Golpe:FireAllClients(r.Position + Vector3.new(0, 3, 0), "🛡️")
		return nil
	end
	local opciones = {}
	for _, info in Config.Materiales do
		if not info.trofeo and (e.partida.materiales[info.id] or 0) > 0 then
			table.insert(opciones, info.id)
		end
	end
	if #opciones == 0 then
		return nil
	end
	local material = opciones[math.random(1, #opciones)]
	e.partida.materiales[material] -= 1
	publicarMateriales(e)
	e.ultimoGolpe = os.clock()
	return material
end

-- Cada segundo: energía, velocidad, regeneración, descanso y misiones de "llegar a un lugar".
local function tic(e: Estado, dt: number)
	local jugador = e.jugador
	local h = humanoide(jugador)
	local r = raiz(jugador)
	if not h or not r or h.Health <= 0 then
		return
	end
	local p = e.partida
	local pos = r.Position
	local moviendose = h.MoveDirection.Magnitude > 0.1
	local enCampamento = Config.enZonaSegura(pos)
	local descansando = enCampamento or Escondites.cerca(p.escondites, pos)

	local gasto = Config.Energia.PerdidaQuieto
	if moviendose then
		gasto = if e.corriendo and p.energia > 0 then Config.Energia.PerdidaCorriendo else Config.Energia.PerdidaCaminando
	end
	if descansando then
		gasto = -Config.Energia.DescansoPorSegundo
	end
	p.energia = math.clamp(p.energia - gasto * dt, 0, Config.Energia.Maxima)
	jugador:SetAttribute("Energia", math.floor(p.energia + 0.5))

	aplicarVelocidad(e)

	-- vida: sólo se regenera con energía y si no te golpearon hace poco
	if h.Health < h.MaxHealth and os.clock() - e.ultimoGolpe > Config.Vida.EsperaTrasGolpe then
		if descansando then
			h.Health = math.min(h.MaxHealth, h.Health + Config.Vida.DescansoPorSegundo * dt)
		elseif p.energia > 0 then
			h.Health = math.min(h.MaxHealth, h.Health + Config.Vida.RegeneracionPorSegundo * dt)
		end
	end

	local m = Config.Misiones[p.mision]
	if not m then
		return
	end
	if m.id == "salir" and not enCampamento then
		Jugadores.completarMision(jugador, "salir")
	elseif m.id == "materiales" and p.materiales.Pelusa >= 10 and p.materiales.Hilo >= 3 then
		Jugadores.completarMision(jugador, "materiales")
	elseif m.id == "estanteria" and (pos - mapa.cima.Position).Magnitude < 40 then
		Jugadores.completarMision(jugador, "estanteria")
	elseif m.id == "nivel3" and p.objetos.Martillo then
		Jugadores.completarMision(jugador, "nivel3")
	elseif m.id == "rey" and p.objetos.Lente then
		Jugadores.completarMision(jugador, "rey")
	end
end

function Jugadores.iniciar(datosMapa: Mapa.Datos)
	mapa = datosMapa
	Players.CharacterAutoLoads = false
	Players.RespawnTime = 3
	Players.PlayerAdded:Connect(alEntrar)
	Players.PlayerRemoving:Connect(alSalir)
	for _, j in Players:GetPlayers() do
		task.spawn(alEntrar, j)
	end

	Remotos.Correr.OnServerEvent:Connect(function(jugador, valor: unknown)
		local e = estados[jugador]
		if e and type(valor) == "boolean" then
			e.corriendo = valor
			aplicarVelocidad(e)
		end
	end)

	Remotos.Bloquear.OnServerEvent:Connect(function(jugador, valor: unknown)
		local e = estados[jugador]
		if e and type(valor) == "boolean" then
			e.bloqueando = valor
			jugador:SetAttribute("Bloqueando", valor)
			aplicarVelocidad(e)
		end
	end)

	-- Esquivar: el cliente rueda (su personaje es suyo); el servidor sólo decide si es válido
	-- y da la invulnerabilidad breve.
	Remotos.Esquivar.OnServerEvent:Connect(function(jugador)
		local e = estados[jugador]
		local h = humanoide(jugador)
		if not e or not h or h.Health <= 0 then
			return
		end
		if e.partida.energia < Config.Defensa.EsquivarEnergia then
			return
		end
		if not Jugadores.permitir(e, "Esquivar", Config.Defensa.EsquivarEspera - 0.1) then
			return
		end
		e.partida.energia -= Config.Defensa.EsquivarEnergia
		jugador:SetAttribute("Energia", math.floor(e.partida.energia + 0.5))
		e.invulnerableHasta = os.clock() + Config.Defensa.EsquivarInvulnerable
		if os.clock() < e.atascadoHasta then
			-- rodar te suelta del juguete
			e.atascadoHasta = 0
			jugador:SetAttribute("Atascado", false)
			aplicarVelocidad(e)
		end
	end)

	task.spawn(function()
		while true do
			local dt = task.wait(1)
			for _, e in estados do
				tic(e, dt)
			end
		end
	end)

	-- guardado automático cada minuto
	task.spawn(function()
		while true do
			task.wait(60)
			for jugador, e in estados do
				if e.puedeGuardar then
					task.spawn(Datos.guardar, jugador.UserId, e.partida, false)
				end
			end
		end
	end)

	game:BindToClose(function()
		local pendientes = 0
		for jugador, e in estados do
			if e.puedeGuardar then
				pendientes += 1
				task.spawn(function()
					Datos.guardar(jugador.UserId, e.partida, true)
					pendientes -= 1
				end)
			end
		end
		local limite = os.clock() + 25
		while pendientes > 0 and os.clock() < limite do
			task.wait(0.2)
		end
	end)
end

return Jugadores
