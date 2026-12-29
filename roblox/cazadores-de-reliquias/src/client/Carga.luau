--!strict
-- Cuánto falta para poder entrar. Mientras se ve la portada (src/primero/Portada) la pantalla y las teclas de pelea esperan, el mundo se viste
-- con prisa y aquí se cuenta lo que ya llegó: tu personaje, las láminas de los botones y lo que rodea a quien va llegando, vestido y ya bajado.
-- Lo demás espera su turno (Encargos) y sigue llegando mientras juegas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Imagenes = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Encargos = require(script.Parent:WaitForChild("Encargos"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Paisaje = require(script.Parent:WaitForChild("Paisaje"))
local Pieles = require(script.Parent:WaitForChild("Pieles"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))

local Carga = {}
local PESO: { [string]: number } = { cuerpo = 0.08, pantalla = 0.17, mundo = 0.35, dibujos = 0.4 } -- suman 1
local CASI = 0.96 -- con esta parte ya bajada no se nota lo que falta
local RAPIDO = 4 -- segundos: si todo está guardado en el aparato, se entra con el mapa entero ya vestido

-- Lo que se escribe en la consola se quita antes de abrir al público.
local function porque(t: { [string]: number }): string
	local dice = {}
	for que, va in t do
		table.insert(dice, `{que} {math.floor(va * 100)}%`)
	end
	table.sort(dice)
	return table.concat(dice, ", ")
end
function Carga.cuenta(): string
	local pedidas, faltan = Paisaje.descargas()
	return `{math.round(Stats:GetTotalMemoryUsageMb())} MB, del mundo faltan {faltan} de {pedidas}, vestido {math.floor(Paisaje.vestido() * 100)}%, en fila {Encargos.quedan()}, Roblox {ContentProvider.RequestQueueSize}, prestadas {#Pieles.sueltas()}`
end
local GRUPOS = { "lo de pelear", "los sonidos", "las canciones", "los cielos" } -- en el orden de los turnos de Encargos
local function pesar(entro: number) -- cuánta memoria lleva el aparato conforme llega cada cosa: así se sabe cuál le pesa
	local veces = { 0, 0, 0, 0 }
	Encargos.alLlegar = function(turno: number)
		veces[turno] += 1
		if veces[turno] <= 3 then
			warn(`[Testigo] llegaron {GRUPOS[turno]}: {math.round(Stats:GetTotalMemoryUsageMb())} MB a los {math.round(os.clock() - entro)} s`)
		end
	end
end
local function seguir(entro: number) -- cómo sigue llegando lo demás
	for _, a in { 10, 20, 40, 60, 90, 120, 180, 240 } do
		while os.clock() - entro < a do
			task.wait(1)
			local _, faltan = Paisaje.descargas()
			if faltan == 0 and Paisaje.vestido() >= 1 and Encargos.quedan() == 0 then
				warn(`[Testigo] ya bajó todo: {math.round(os.clock() - entro)} s ({Carga.cuenta()})`)
				return
			end
		end
		warn(`[Testigo] sigue bajando: {a} s ({Carga.cuenta()})`)
	end
end

function Carga.iniciar(teclas: InputContext)
	local yo = Players.LocalPlayer
	local portada = yo:WaitForChild("PlayerGui"):FindFirstChild("Carga")
	if not portada then
		Encargos.abrir()
		return -- ya se fue
	end
	Interfaz.ocultar("carga", true)
	Interfaz.despejar("carga", true)
	Paisaje.prisa(true)
	teclas.Enabled = false
	local viva, entro = true, os.clock()
	pesar(entro)
	local listo: { [string]: number } = { cuerpo = 0, pantalla = 0, mundo = 0, dibujos = 0 }
	local function abrir()
		if viva then
			viva = false
			local llegaron = {}
			for nombre, cuando in portada:GetAttributes() do
				if string.sub(nombre, 1, 6) == "Llego_" then
					table.insert(llegaron, `{string.sub(nombre, 7)} {cuando}`)
				end
			end
			table.sort(llegaron)
			warn(`[Testigo] portada: {string.format("%.1f", os.clock() - entro)} s ({porque(listo)}); imágenes: {table.concat(llegaron, ", ")}; {Carga.cuenta()}`)
			for _, nombre in { "UiHud", "UiPiezas", "Iconos" } do
				if Imagenes.de(nombre) and portada:GetAttribute("Llego_" .. nombre) == nil then
					Imagenes.esperar(nombre)
				end
			end
			Piezas.mientras()
			Paisaje.prisa(false)
			Encargos.abrir()
			teclas.Enabled = true
			Interfaz.ocultar("carga", false)
			Interfaz.despejar("carga", false)
			task.spawn(seguir, entro)
		end
	end
	task.spawn(function() -- si sigue puesta, qué es lo que falta: en un aparato lento hay quien se va sin haber entrado
		local cuadros, antes = 0, entro
		local cuenta = RunService.Heartbeat:Connect(function()
			cuadros += 1
		end)
		for _, a in { 8, 16, 25, 35, 50, 70 } do
			while viva and os.clock() - entro < a do
				task.wait(0.5)
			end
			if not viva then
				break
			end
			local ahora = os.clock()
			warn(`[Testigo] sigue la portada: {a} s ({porque(listo)}; {math.round(cuadros / (ahora - antes))} cuadros por segundo; {if yo:GetAttribute("Abriendo") then "su partida no abre" elseif portada:GetAttribute("Toca") then "ya se puede tocar" else "todavía no se puede tocar"}; {Carga.cuenta()})`)
			cuadros, antes = 0, ahora
		end
		cuenta:Disconnect()
	end)
	portada:GetAttributeChangedSignal("Abre"):Connect(function()
		Dibujo.sonido("losa", nil, 0.8)
		abrir()
	end)
	portada.Destroying:Connect(abrir)

	task.spawn(function()
		while viva do
			local c = yo.Character
			listo.cuerpo = if c and c:FindFirstChild("HumanoidRootPart") then 1 else 0
			local laminas = portada:GetAttribute("Pantalla")
			listo.pantalla = if type(laminas) == "number" then laminas else 1
			local puesto, bajo = Paisaje.cerca()
			listo.mundo, listo.dibujos = puesto, math.min(1, bajo / CASI)
			local va, falta = 0, false
			for que, peso in PESO do
				va += peso * listo[que]
				falta = falta or listo[que] < 1
			end
			if not falta then
				Encargos.abrir()
			end
			yo:SetAttribute("Carga", if not falta and (Paisaje.vestido() >= 1 or os.clock() - entro > RAPIDO) then 1 else math.min(va, 0.97))
			task.wait(0.1)
		end
	end)
end

return Carga
