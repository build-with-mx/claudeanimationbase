--!strict
-- Lo que se compra con Robux las veces que quieras: monedas, piezas de un jefe ya vencido y reiniciar tus atributos. (Los exclusivos, que se compran una vez, están en
-- Pases.) Cobra Roblox y manda un recibo: aquí se entrega lo comprado, se guarda la partida y sólo entonces se le contesta que ya quedó. Si
-- algo falla, el mismo recibo vuelve a llegar cuando entre otra vez; por eso se anota en su partida (`compras`) y nunca se entrega dos veces.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Ventas = require(Compartido:WaitForChild("Ventas"))
local Datos = require(script.Parent.Datos)
local Jugadores = require(script.Parent.Jugadores)

type Estado = Jugadores.Estado
local Compras = {}
local LLEGA = 10 -- segundos que se espera a que termine de entrar quien compró
local QUERIA = 10 * 60 -- si paga dentro de este rato después de pedirlo, el reinicio se hace solo; más tarde ya podría no quererlo en ese momento
local INTENTOS = 5 -- veces que se intenta guardar antes de dejar el recibo para la próxima
local encendido = false -- ¿ya hay a quién entregarle?

-- Su partida de verdad. Quien hizo el juego puede estar probando con todo al máximo: lo que compre no se tira junto con esa copia.
local function suya(e: Estado): Datos.Partida
	local p = e.partida
	return if Datos.probando(p) and p.antes then p.antes else p
end

local function enElRefugio(j: Player): boolean
	local pos = Jugadores.posicion(j)
	return pos ~= nil and Config.dentro(Config.Pueblo, pos)
end

local function entregar(e: Estado, p: Datos.Partida, v: Ventas.Venta, robux: number)
	local j = e.jugador
	local puesto, jefe = v.puesto, v.jefe
	local dice: string
	if v.clase == "reinicio" then
		local pidio = e.quiereReinicio
		e.quiereReinicio = nil
		if p == e.partida and pidio and os.clock() - pidio < QUERIA and Jugadores.repartio(p) and Jugadores.activo(j) and enElRefugio(j) then
			Jugadores.reiniciarAtributos(e)
			return
		end
		p.reinicios += 1 -- se le guarda: nadie pierde de repente sus puntos a media pelea, ni lo que pagó
		dice = "Tu reinicio de atributos ya está pagado: úsalo cuando quieras en la Tienda."
	elseif puesto and jefe and not p.equipo[puesto .. "|" .. jefe] then
		Jugadores.ponerPieza(p, puesto, jefe)
		dice = `¡{v.nombre} ya es tuya!`
	else
		-- Una pieza que ya tenía (se la soltó el jefe con la ventana de compra abierta): lo que pagó, en monedas.
		local paquete = Ventas.Todas[Ventas.Monedas[2]]
		local n = v.monedas or math.ceil(math.max(robux, v.robux) * (paquete.monedas :: number) / paquete.robux)
		Jugadores.abonar(p, n)
		dice = if v.monedas then `+{Ventas.miles(n)} monedas. ¡Gracias!` else `{v.nombre} ya era tuya: +{Ventas.miles(n)} monedas`
	end
	if p == e.partida then
		Jugadores.ajustarVida(e)
		Jugadores.publicar(e)
		Jugadores.mandarInventario(e)
		Jugadores.aviso(j, dice, "nivel")
	else
		Jugadores.aviso(j, `{dice} Te espera en tu partida normal`, "nivel")
	end
end

local function guardar(e: Estado): boolean
	if not e.puedeGuardar then
		return RunService:IsStudio() -- en Studio sin permiso de guardar, la compra (de mentira) dura lo que la prueba
	end
	for intento = 1, INTENTOS do
		if Jugadores.estado(e.jugador) ~= e then
			return false -- se fue: su última guardada ya la lleva, y el recibo se cierra cuando vuelva
		elseif Datos.guardar(e.jugador.UserId, e.partida, false) then
			return true
		end
		task.wait(intento * 2)
	end
	return false
end

type Recibo = { PurchaseId: string, PlayerId: number, ProductId: number, CurrencySpent: number }
local function recibo(r: Recibo): Enum.ProductPurchaseDecision
	while not encendido do -- llegó con la primera persona que entró, mientras se levanta el mundo
		task.wait(0.1)
	end
	local v = Ventas.delRecibo(r.ProductId)
	if not v then
		warn("[Compras] Llegó un recibo de algo que no está en la lista")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- El recibo puede llegar antes que su partida. Roblox lo espera lo que haga falta mientras siga aquí.
	local hasta = os.clock() + LLEGA
	local j = Players:GetPlayerByUserId(r.PlayerId)
	while not j and os.clock() < hasta do
		task.wait(0.25)
		j = Players:GetPlayerByUserId(r.PlayerId)
	end
	while j and j.Parent and not Jugadores.estado(j) do
		task.wait(0.25)
	end
	local e = if j then Jugadores.estado(j) else nil
	if not e or not (e.puedeGuardar or RunService:IsStudio()) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local p = suya(e)
	if not table.find(p.compras, r.PurchaseId) then -- de aquí a que se anota no hay ninguna espera: dos avisos a la vez no entregan dos veces
		table.insert(p.compras, r.PurchaseId)
		while #p.compras > Datos.RECIBOS do
			table.remove(p.compras, 1)
		end
		entregar(e, p, v, r.CurrencySpent)
	end
	return if guardar(e) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Pidió comprar algo: se revisa que le sirva antes de que Roblox le cobre.
local function pedir(j: Player, clave: unknown)
	local e = Jugadores.estado(j)
	local v = if type(clave) == "string" then Ventas.Todas[clave] else nil
	if not e or not v or v.clase == "pase" or not Jugadores.permitir(e, "ComprarRobux", 1) then
		return
	end
	local p = suya(e)
	local puesto, jefe = v.puesto, v.jefe
	if puesto and jefe then
		if p.equipo[puesto .. "|" .. jefe] then
			Jugadores.aviso(j, `Ya tienes {v.nombre}`, "bien")
			return
		elseif (p.vencidos[jefe] or 0) < 1 then
			Jugadores.aviso(j, `Primero vence {Config.alJefe(jefe)}`, "mal")
			return
		end
	elseif v.clase == "reinicio" then
		if not Jugadores.repartio(p) then
			Jugadores.aviso(j, "Todavía no has repartido puntos", "mal")
			return
		elseif p.reinicios > 0 then
			Jugadores.aviso(j, "Ya tienes un reinicio pagado: úsalo en la Tienda", "bien")
			return
		elseif not enElRefugio(j) then
			Jugadores.aviso(j, "Los atributos sólo se reinician dentro del refugio", "mal")
			return
		end
		e.quiereReinicio = os.clock()
	elseif p.monedas + (v.monedas or 0) > Datos.TOPE_MONEDAS then
		Jugadores.aviso(j, "Ya no te caben más monedas", "mal")
		return
	end
	local id = Ventas.id(v.clave)
	if id == 0 then
		if RunService:IsStudio() then
			entregar(e, p, v, v.robux) -- mientras no exista en Roblox, en Studio se prueba gratis
		else
			Jugadores.aviso(j, "Próximamente", "mal")
		end
	elseif e.puedeGuardar or RunService:IsStudio() then
		MarketplaceService:PromptProductPurchase(j, id)
	end
end

-- Lo primero que hace el servidor: si llega un recibo y no hay quien lo atienda, Roblox lo da por entregado y se pierde lo que pagó.
function Compras.atender()
	(MarketplaceService :: any).ProcessReceipt = recibo
end
function Compras.iniciar()
	encendido = true
	Remotos.ComprarProducto.OnServerEvent:Connect(pedir)
end

return Compras
