--!strict
-- El viejo cazador, del lado del servidor: entrega el premio de la misión que ya hiciste (la lista la lleva Jugadores) y reparte encargos
-- (qué piden y qué pagan lo dice shared/Trabajos). El cliente sólo dice «hablé con él», «tomo ése» o «lo dejo»: aquí se revisa todo.
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Aldea = require(Compartido:WaitForChild("Aldea"))
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Trabajos = require(Compartido:WaitForChild("Trabajos"))
local Datos = require(script.Parent.Datos)
local Jugadores = require(script.Parent.Jugadores)

local Misiones = {}
local suyo = Aldea.de(Config.Cazador.Vecino) -- dónde está parado

local function junto(j: Player): boolean
	local pos = Jugadores.posicion(j)
	return pos ~= nil and suyo ~= nil and Vector3.new(pos.X - suyo.x, 0, pos.Z - suyo.z).Magnitude <= Config.Cazador.Alcance and Config.dentro(Config.Pueblo, pos)
end
local function vencio(p: Datos.Partida): (jefe: string) -> boolean
	return function(jefe: string): boolean
		return (p.vencidos[jefe] or 0) > 0
	end
end

-- Con qué le quitó más vida: con un arma o con un poder.
local function conQue(usos: { [string]: number }?): string
	local suma: { [string]: number } = { arma = 0, poder = 0 }
	for familia, vida in usos or {} do
		local f = Habilidades.Familias[familia]
		if f then
			suma[f.tipo] = (suma[f.tipo] or 0) + vida
		end
	end
	return if suma.poder > suma.arma then "poder" else "arma"
end
local function hizo(e: Jugadores.Estado, que: string, tipo: string?, usos: { [string]: number }?)
	local p, j = e.partida, e.jugador
	local t = Trabajos.leer(p.trabajo)
	if not t then
		return
	end
	local vale = false
	if que == "vence" then
		if t.clase == "caza" or t.clase == "jefe" then
			vale = tipo == t.tipo
		elseif t.clase == "arma" or t.clase == "poder" then
			local quien = Config.Enemigos[tipo or ""]
			local nivel = if quien and quien.jefe then quien.jefe.nivel elseif quien then quien.nivel or 1 else 0
			vale = nivel >= t.desde and conQue(usos) == t.clase
		end
	elseif que == "cofre" then
		vale = t.clase == "cofres"
	elseif que == "esquiva" then
		vale = t.clase == "esquiva"
	end
	if not vale then
		return
	end
	p.trabajoVa += 1
	if p.trabajoVa < t.meta then
		Jugadores.publicar(e)
		return
	end
	p.trabajo, p.trabajoVa = "", 0
	p.hechos += 1
	p.monedas = math.min(Datos.TOPE_MONEDAS, p.monedas + t.monedas)
	local cada = Config.Encargos.Sellos
	local faltan = -p.hechos % cada
	Jugadores.aviso(j, `📜 ¡Encargo cumplido! · +{t.exp} de experiencia y +{t.monedas} monedas`, "nivel", "encargo")
	Jugadores.darExp(j, t.exp) -- también publica
	if faltan == 0 then
		Jugadores.sortear(j, Config.Encargos.Cofre, "Cofre del cazador")
	end
end

local ACCIONES: { [string]: (e: Jugadores.Estado, cual: unknown) -> () } = {}
function ACCIONES.hablar(e)
	if not junto(e.jugador) then
		return
	elseif not Jugadores.cobrarMision(e) then
		Jugadores.mision(e.jugador, "hablar")
	end
end
-- Se toma en donde sea: no hay que volver al refugio por cada uno.
function ACCIONES.tomar(e, cual)
	local p = e.partida
	if p.trabajo ~= "" or type(cual) ~= "number" or not Trabajos.abiertos(vencio(p)) then
		return
	end
	local t = Trabajos.ofertas(p.nivel, p.hechos, vencio(p))[cual]
	if t then
		p.trabajo, p.trabajoVa = t.id, 0
		Jugadores.publicar(e)
	end
end
function ACCIONES.dejar(e)
	local p = e.partida
	if p.trabajo ~= "" then
		p.trabajo, p.trabajoVa = "", 0
		Jugadores.publicar(e)
	end
end

function Misiones.iniciar()
	Jugadores.alHacer = hizo
	Remotos.Mision.OnServerEvent:Connect(function(j: Player, que: unknown, cual: unknown)
		local e = Jugadores.estado(j)
		local f = if type(que) == "string" then ACCIONES[que] else nil
		if e and f and Jugadores.permitir(e, "Mision", 0.2) then
			f(e, cual)
		end
	end)
end

return Misiones
