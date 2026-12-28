--!strict
-- La cortina de aura: cuando alguien entra a la arena de un jefe, la entrada se cierra hasta que uno de los dos gane. Quien venga a ayudar la
-- puede cruzar hacia adentro. De adentro sólo te saca vencer, caer, la Piedra de Regreso o un viaje. Cómo se ve es cosa de client/Cortina.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Jugadores = require(script.Parent.Jugadores)
local Tacticas = require(script.Parent.Tacticas)
local C = Config.Cortina

type Preso = { viajes: number, fuera: number } -- los viajes que llevaba, y cuántos segundos lleva del otro lado sin permiso
type Estado = {
	jefe: string, c: Config.Cortina, zona: Config.Zona,
	cerrada: boolean, espera: number, sola: number, -- segundos con alguien en la puerta, y sin nadie adentro
	presos: { [Player]: Preso },
	salidas: { ProximityPrompt }, -- los letreros que te sacan de ahí
}

local Cortinas = {}
local estados: { [string]: Estado } = {}
for tipo, info in Config.Enemigos do
	local jefe = info.jefe
	if jefe then
		estados[tipo] = { jefe = tipo, c = jefe.cortina, zona = jefe.zona, cerrada = false, espera = 0, sola = 0, presos = {}, salidas = {} }
	end
end
local vistas: { [Player]: { [string]: boolean } } = {} -- con quién ya vio la escena de entrada

function Cortinas.cerrada(tipo: string): boolean
	local x = estados[tipo]
	return x ~= nil and x.cerrada
end
-- A este jefe ya lo conoció en otra escena: no se le presenta dos veces.
function Cortinas.conoce(j: Player, tipo: string)
	local suyas = vistas[j] or {}
	suyas[tipo] = true
	vistas[j] = suyas
end
-- ¿Está encerrado con algún jefe? Regresa con cuál.
function Cortinas.con(j: Player): string?
	for tipo, x in estados do
		if x.cerrada and x.presos[j] then
			return tipo
		end
	end
	return nil
end
-- El letrero que te saca de la arena de `tipo`: se apaga mientras su cortina esté cerrada.
function Cortinas.salida(tipo: string, letrero: ProximityPrompt)
	table.insert(estados[tipo].salidas, letrero)
	letrero.Enabled = not estados[tipo].cerrada
end

local function poner(x: Estado, cerrada: boolean)
	x.cerrada, x.espera, x.sola = cerrada, 0, 0
	for _, letrero in x.salidas do
		letrero.Enabled = not cerrada
	end
end
function Cortinas.abrir(tipo: string)
	local x = estados[tipo]
	poner(x, false)
	x.presos = {}
end

-- Lo deja unos pasos adentro, viendo al jefe.
local function meter(x: Estado, j: Player)
	local e, pos = Jugadores.estado(j), Jugadores.posicion(j)
	local c = x.c
	local hasta = if c.radio then 13 else 17
	if e and pos and x.presos[j] and Config.alInterior(c, pos) < hasta then
		local lado = c.adentro:Cross(Vector3.new(0, 1, 0))
		local p = c.en + c.adentro * ((c.radio or 0) + hasta) + lado * math.clamp((pos - c.en):Dot(lado), -6, 6)
		Jugadores.llevar(e, CFrame.lookAlong(p + Vector3.new(0, 4, 0), c.adentro))
		x.presos[j].viajes = e.viajes
	end
end

-- Los que ya no pueden salir. `nuevo`: lo encierran justo ahora que se cierra (no llegó tarde a ayudar). Regresa si se le presenta al jefe.
local function encerrar(x: Estado, j: Player, d: number, nuevo: boolean): boolean
	local e = Jugadores.estado(j)
	if not e then
		return false
	end
	x.presos[j] = { viajes = e.viajes, fuera = 0 }
	if not nuevo then
		return false
	end
	local ahora = os.clock()
	e.entidad.invulnerable = math.max(e.entidad.invulnerable, ahora + C.Cuida)
	local suyas = vistas[j] or {}
	local ocupado = e.quieto > ahora or j:GetAttribute("Jalando") ~= nil -- está en otra escena, o sacando un arma escondida
	local escena = not suyas[x.jefe] and not ocupado
	if escena then
		Cortinas.conoce(j, x.jefe)
		e.quieto = math.max(e.quieto, ahora + C.Escena)
		task.delay(C.Mete, meter, x, j) -- mientras la cámara ve al jefe: así, al terminar, la cortina no le queda enfrente
	elseif d < 4 and e.entidad.mover and not ocupado then -- que no le quede encima
		e.entidad.mover(x.c.adentro * 44, 0.22)
	end
	Remotos.Efecto:FireClient(j, "entrada", { tipo = x.jefe, escena = escena })
	return escena
end

-- Quien se salga sin que el juego lo haya movido (una conexión muy mala, o trampas) regresa adentro.
local function cuidar(x: Estado, dt: number)
	local c = x.c
	for j in table.clone(x.presos) do
		if not Jugadores.vivo(j) then -- cayó, o se fue del juego
			x.presos[j] = nil
		end
	end
	for _, j in Players:GetPlayers() do
		local e, pos = Jugadores.estado(j), Jugadores.posicion(j)
		if e and pos then
			local preso, d, enZona = x.presos[j], Config.alInterior(c, pos), Config.dentro(x.zona, pos)
			if not preso then
				if enZona and d > 1.5 then
					encerrar(x, j, d, false)
				end
			elseif enZona and d > -1 then
				preso.fuera, preso.viajes = 0, e.viajes
			elseif e.viajes ~= preso.viajes then -- la piedra, un viaje…: salió con permiso
				x.presos[j] = nil
			else
				preso.fuera += dt
				if preso.fuera > C.Fuga then
					local pie = c.en + c.adentro * ((c.radio or 0) + 8)
					Jugadores.llevar(e, CFrame.lookAlong(pie + Vector3.new(0, 4, 0), c.adentro))
					preso.fuera, preso.viajes = 0, e.viajes
					Jugadores.aviso(j, "La cortina de aura no te deja salir: ¡gana o cae!", "mal", "cortina")
				end
			end
		end
	end
end

-- Cada tic, por jefe. Regresa true en el instante en que se cierra, y si alguno lo está viendo por primera vez.
function Cortinas.vigilar(m: Tacticas.Enemigo, dt: number): (boolean, boolean)
	local x = estados[m.tipo]
	if x.cerrada then
		cuidar(x, dt)
		x.sola = if next(x.presos) then 0 else x.sola + dt
		if x.sola > C.Sola then
			Cortinas.abrir(m.tipo)
			m.raiz:SetAttribute("Cortina", nil)
		end
		return false, false
	end
	local adentro: { [Player]: number } = {}
	local ya = false
	for _, j in Players:GetPlayers() do
		local pos = Tacticas.valido(m, j)
		local d = if pos then Config.alInterior(x.c, pos) else 0
		if d > 0 then
			adentro[j] = d
			ya = ya or d >= C.Dentro or m.entidad.usos[j] ~= nil -- ya entró del todo, o ya le pegó
		end
	end
	x.espera = if next(adentro) then x.espera + dt else 0
	if not next(adentro) or x.espera < x.c.tarda or not (ya or x.espera >= C.Duda) then
		return false, false
	end
	poner(x, true)
	local estrena = false
	for j, d in adentro do
		estrena = encerrar(x, j, d, true) or estrena
	end
	m.raiz:SetAttribute("Cortina", true)
	return true, estrena
end

-- Nadie la cruza hacia afuera con el paso veloz: hasta dónde llega yendo de `desde` a `hasta`.
local function topar(j: Player, desde: Vector3, hasta: Vector3): Vector3
	local tipo = Cortinas.con(j)
	local x = if tipo then estados[tipo] else nil
	if not x then
		return hasta
	end
	local llega = desde
	for k = 1, 20 do
		local p = desde:Lerp(hasta, k / 20)
		if Config.alInterior(x.c, p) < 2.5 then
			return llega
		end
		llega = p
	end
	return hasta
end

function Cortinas.iniciar()
	Jugadores.topar = topar
	Players.PlayerRemoving:Connect(function(j)
		vistas[j] = nil
		for _, x in estados do
			x.presos[j] = nil
		end
	end)
end

return Cortinas
