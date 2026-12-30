--!strict
-- Viajes a los lugares que quedan lejísimos de todo: la torre de Alba (Escondidas), la Fundición Hundida, adonde se baja en
-- elevador desde las ruinas, el Nido de Ceniza, adonde te sube una pluma que nunca se apagó, la Fosa del Abismo, por la bodega de
-- un barco encallado, la Cima del Dragón, que contesta si tocas la campana dormida, el Atrio del Cielo, detrás de la Puerta de los
-- Ocho Sellos: ésa sólo se abre para quien ya venció a los otros ocho jefes, y el valle nevado, por una grieta que no se derrite.
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Combate = require(script.Parent.Combate)
local Cortinas = require(script.Parent.Cortinas)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)

local Viajes = {}
Viajes.TARDA = 0.45 -- lo que tarda la pantalla en taparse

-- Una tecla sobre una pieza. En pantalla táctil es un botón, y también sirve con control. Lo dibuja el juego (Letreros, del cliente) con ese icono.
function Viajes.letrero(donde: BasePart, accion: string, que: string, icono: string, f: (j: Player) -> ()): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt:SetAttribute("Icono", icono)
	prompt.ActionText = accion
	prompt.ObjectText = que
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.GamepadKeyCode = Enum.KeyCode.DPadUp
	prompt.Parent = donde
	prompt.Triggered:Connect(f)
	return prompt
end

-- Lo lleva lejos en cuanto su pantalla se tapa. Mientras tanto, y al llegar, nada lo lastima.
function Viajes.llevar(e: Jugadores.Estado, a: CFrame, tarda: number)
	local j, ahora = e.jugador, os.clock()
	e.quieto = ahora + tarda
	e.entidad.invulnerable = math.max(e.entidad.invulnerable, ahora + tarda + 2)
	task.delay(tarda, function()
		if Jugadores.estado(j) == e and Jugadores.posicion(j) then
			Jugadores.llevar(e, a)
		end
	end)
end

-- Qué le falta para que se le abra la puerta de los sellos. nil: ya los encendió todos.
local function faltan(j: Player): string?
	local lista = {}
	for _, s in Config.Sellos do
		if not Config.sello(j, s.jefe) then
			table.insert(lista, s.jefe)
		end
	end
	local n = #lista
	if n == 0 then
		return nil
	elseif n == #Config.Sellos then
		return `La puerta está sellada: cada jefe que venzas enciende uno de sus {n} sellos`
	elseif n == 1 then
		return `Te falta un sello: vence {Config.alJefe(lista[1])}`
	elseif n == 2 then
		return `Te faltan 2 sellos: {Config.Enemigos[lista[1]].nombre} y {Config.Enemigos[lista[2]].nombre}`
	end
	return `Te faltan {n} sellos. El que sigue: {Config.Enemigos[lista[1]].nombre}`
end

-- Si de verdad está junto a esa puerta, aparece del otro lado. `por`: qué viaje es, para que su pantalla lo pinte.
function Viajes.cruzar(j: Player, puerta: BasePart, a: CFrame, por: string)
	local e, pos = Jugadores.activo(j), Jugadores.posicion(j)
	if e and pos and (pos - puerta.Position).Magnitude < Config.Jalar.Radio + 4 and not Cortinas.con(j) then
		Combate.efecto("viaje", pos, { quien = j.UserId, familia = por })
		Viajes.llevar(e, a, Viajes.TARDA)
	end
end

local FALTA: { [string]: (j: Player) -> string? } = { Atrio = faltan } -- qué le falta a alguien para poder cruzar ahí


function Viajes.iniciar(mapa: Mapa.Datos)
	for clima, p in mapa.puertas do
		local c, falta = Config.Cruces[clima], FALTA[clima]
		local quien = c.jefe
		local jefe = if quien then Config.Enemigos[quien].jefe else nil
		local entra = Viajes.letrero(p.entra, c.va, `{c.que} (nivel {if jefe then jefe.nivel else c.nivel or 1})`, quien or c.icono or "Secretos", function(j)
			local nada = if falta then falta(j) else nil
			if nada then
				Jugadores.aviso(j, nada, "mal", "sellos")
			else
				Viajes.cruzar(j, p.entra, p.llegada, c.por)
			end
		end)
		local sale = Viajes.letrero(p.sale, c.regresa, c.a or "Las ruinas", "Secretos", function(j)
			Viajes.cruzar(j, p.sale, p.vuelta, c.por)
		end)
		if quien then
			entra:SetAttribute("Jefe", quien) -- si está vencido, el letrero dice cuánto falta para que regrese
			Cortinas.salida(quien, sale)
		end
	end
end

return Viajes
