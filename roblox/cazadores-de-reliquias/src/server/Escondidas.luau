--!strict
-- Armas escondidas: cada una está clavada en una piedra en un lugar secreto. Si cumples lo que pide,
-- la sacas a jalones (tocar rápido). Cada jugador saca la suya: nadie te la puede quitar.
-- Las que tienen guarda (Config.Escondidas) están vivas: al sacarlas despiertan y huyen a su guarida, y tú con ellas. Quien las
-- vence por primera vez se la queda.
-- El servidor cuenta los jalones; la cámara y los efectos los hace cada cliente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Combate = require(script.Parent.Combate)
local Cortinas = require(script.Parent.Cortinas)
local Enemigos = require(script.Parent.Enemigos)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)
local Mochila = require(script.Parent.Mochila)
local Viajes = require(script.Parent.Viajes)

type Intento = {
	id: string, piedra: BasePart, lleno: number, -- de 0 a 1
	inicio: number, cupo: number, visto: number, -- cupo: jalones que se aceptan ahora mismo
}

local Escondidas = {}
local intentos: { [Player]: Intento } = {}
local mapa: Mapa.Datos = nil :: any -- lo pone `iniciar`
local despiertas: { [Player]: { [string]: boolean } } = {} -- las que ya despertó hoy: su piedra lo lleva directo con ellas
local ocupado: { [string]: number } = {} -- hasta cuándo hay alguien empuñando la suya en ese pedestal

-- Su guarida y el jefe en que se convierte, si es de las que hay que vencer.
local function viva(id: string): ({ salida: BasePart, llegada: CFrame, pedestal: BasePart }?, string?)
	local guarda = Config.Escondidas[id].guarda
	return if guarda then mapa.guaridas[id] else nil, guarda
end
local function marcar(j: Player, id: string, si: boolean)
	local suyas = despiertas[j] or {}
	suyas[id] = si
	despiertas[j] = suyas
	j:SetAttribute("Despierta" .. id, if si then true else nil)
end

-- La cámara gira a su alrededor mientras la levanta en ese lugar.
local function escena(e: Jugadores.Estado, id: string, rareza: number, piedra: BasePart)
	local ahora = os.clock()
	e.quieto = ahora + Config.Jalar.Escena
	e.entidad.invulnerable = ahora + Config.Jalar.Escena + 1 -- nadie te ataca mientras ves la escena
	Combate.efecto("sacar", piedra.Position, { quien = e.jugador.UserId, familia = id, rareza = rareza, piedra = piedra })
end
-- La venció por primera vez: ya es suya y quedó guardada. Cuando se asienta el polvo se deja empuñar en su pedestal, de uno en uno.
local function aceptar(j: Player, id: string, rareza: number)
	local g, guarda = viva(id)
	local jefe = if guarda then Config.Enemigos[guarda].jefe else nil
	if not g or not jefe then
		return
	end
	local turno = math.max(os.clock() + Config.Jalar.Acepta, ocupado[id] or 0)
	ocupado[id] = turno + Config.Jalar.Escena + 0.5
	task.delay(turno - os.clock(), function()
		local e, pos = Jugadores.activo(j), Jugadores.posicion(j)
		if e and pos and Config.dentro(jefe.zona, pos) then -- si ya se fue o cayó, no pasa nada: la tiene en su barra
			escena(e, id, rareza, g.pedestal)
			Jugadores.tomar(j, id)
		end
	end)
end

local function soltar(j: Player, motivo: string?)
	if intentos[j] then
		intentos[j] = nil
		local e = Jugadores.estado(j)
		if e then
			e.quieto = 0
		end
		j:SetAttribute("Jalando", nil)
		j:SetAttribute("Jalon", nil)
		Remotos.Escondida:FireClient(j, "soltar")
		if motivo then
			Jugadores.aviso(j, motivo, "mal")
		end
	end
end

-- Estrena otra partida (pestaña de pruebas): si estaba jalando una la suelta, y las que despertó vuelven a dormir en su piedra.
function Escondidas.dormir(j: Player)
	soltar(j)
	for id in table.clone(despiertas[j] or {}) do
		marcar(j, id, false)
	end
end

local function empezar(j: Player, id: string, piedra: BasePart)
	local e = Jugadores.activo(j)
	local pos = Jugadores.posicion(j)
	if not e or not pos or intentos[j] or (pos - piedra.Position).Magnitude > Config.Jalar.Radio then
		return
	end
	local tuya = e.partida.reliquias[id] ~= nil
	local g, guarda = viva(id)
	if g and guarda and (tuya or (despiertas[j] and despiertas[j][id])) then -- ya no está aquí: el hueco lleva a donde se fue
		if not tuya then
			Enemigos.despertar(guarda)
		end
		Combate.efecto("viaje", pos, { quien = j.UserId, familia = id })
		Viajes.llevar(e, g.llegada, Viajes.TARDA)
		return
	end
	if tuya then
		Jugadores.aviso(j, "Esta arma ya es tuya", "bien")
		return
	end
	for _, r in Config.Escondidas[id].requisitos do
		if not Config.cumple(j, r) then
			Remotos.Escondida:FireClient(j, "faltan", id)
			return
		end
	end
	local ahora = os.clock()
	intentos[j] = { id = id, piedra = piedra, lleno = 0, inicio = ahora, cupo = 2, visto = ahora }
	e.quieto = ahora + Config.Jalar.Limite + 1
	Mochila.guardar(j) -- manos libres
	j:SetAttribute("Jalando", id)
	j:SetAttribute("Jalon", 0)
	Remotos.Escondida:FireClient(j, "inicio", id)
end

local function lograr(j: Player, x: Intento)
	intentos[j] = nil
	j:SetAttribute("Jalando", nil)
	j:SetAttribute("Jalon", nil)
	local e = Jugadores.estado(j)
	if not e then
		return
	end
	local info = Config.Escondidas[x.id]
	local g, guarda = viva(x.id)
	if g and guarda then -- despierta y se va; tú con ella
		marcar(j, x.id, true)
		Enemigos.despertar(guarda)
		Cortinas.conoce(j, guarda)
		Combate.efecto("huye", x.piedra.Position, { quien = j.UserId, familia = x.id, piedra = x.piedra })
		Viajes.llevar(e, g.llegada, Config.Jalar.Huye)
		return
	end
	escena(e, x.id, info.rareza, x.piedra)
	Jugadores.darObjeto(j, x.id, info.rareza, "Arma escondida")
	Jugadores.tomar(j, x.id)
	Jugadores.mision(j, "secreta")
end

local function jalar(j: Player, fuerza: unknown)
	local x = intentos[j]
	if not x then
		return
	end
	if fuerza ~= true then
		soltar(j)
		return
	end
	local ahora = os.clock()
	x.cupo = math.min(2, x.cupo + (ahora - x.visto) * Config.Jalar.MaxPorSegundo)
	x.visto = ahora
	if x.cupo < 1 then
		return -- más rápido que un dedo: no cuenta
	end
	x.cupo -= 1
	x.lleno += 1 / Config.Jalar.Toques
	if x.lleno >= 1 then
		lograr(j, x)
	else
		j:SetAttribute("Jalon", math.floor(x.lleno * 100) / 100)
	end
end

-- Cada instante que alguien lleva jalando: se le puede soltar, o hundirse otro poco.
local function seguir(j: Player, x: Intento, dt: number)
	local e, pos, ahora = Jugadores.estado(j), Jugadores.posicion(j), os.clock()
	if not e or not pos then
		soltar(j)
	elseif e.entidad.golpeado > x.inicio then
		soltar(j, "¡Te golpearon! El arma volvió a hundirse")
	elseif (pos - x.piedra.Position).Magnitude > Config.Jalar.Radio + 4 or ahora - x.inicio > Config.Jalar.Limite then
		soltar(j, "El arma volvió a hundirse. Inténtalo otra vez")
	else
		x.lleno = math.max(0, x.lleno - Config.Jalar.Baja * dt)
		j:SetAttribute("Jalon", math.floor(x.lleno * 100) / 100)
	end
end

function Escondidas.iniciar(datos: Mapa.Datos)
	mapa = datos
	for id, piedra in mapa.escondidas do
		Viajes.letrero(piedra, "Sacar", "¿Un arma olvidada?", id, function(j)
			empezar(j, id, piedra)
		end):SetAttribute("Sombra", true) -- cuál es, se descubre al sacarla
		local g, guarda = viva(id)
		if g and guarda then
			local p = piedra.Position - piedra.CFrame.LookVector * 8 -- de vuelta frente a su piedra
			local vuelta = CFrame.lookAt(Vector3.new(p.X, 4, p.Z), Vector3.new(piedra.Position.X, 4, piedra.Position.Z))
			Cortinas.salida(guarda, Viajes.letrero(g.salida, "Volver", "Las ruinas", "Secretos", function(j)
				Viajes.cruzar(j, g.salida, vuelta, id)
			end))
		end
	end
	Jugadores.alGanarArma = aceptar
	Remotos.Jalar.OnServerEvent:Connect(jalar)
	Players.PlayerRemoving:Connect(function(j)
		intentos[j] = nil
		despiertas[j] = nil
	end)
	Firme.cada(0.1, function(dt)
		for j, x in table.clone(intentos) do
			Firme.hacer(seguir, j, x, dt)
		end
	end)
end

return Escondidas
