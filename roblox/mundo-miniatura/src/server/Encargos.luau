--!strict
-- Rita, la ranita de cuerda del campamento: un juguete amigo que el rayo también despertó.
-- Da encargos uno detrás de otro (vencer bichos o llevarle materiales) y premia con botones y experiencia.
-- Se habla con ella con el aviso de cerca (E en PC, tocar en celular, botón en control).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Jugadores = require(script.Parent.Jugadores)
local Enemigos = require(script.Parent.Enemigos)
local Mapa = require(script.Parent.Mapa)

local Encargos = {}

local function actual(jugador: Player): (Jugadores.Estado?, Config.Encargo?)
	local e = Jugadores.estado(jugador)
	if not e then
		return nil, nil
	end
	return e, Config.Encargos[e.partida.encargo]
end

-- Lo que ve el jugador en pantalla: "Vence pulgas 3/8" (vacío si no tiene encargo aceptado).
local function publicar(jugador: Player)
	local e, encargo = actual(jugador)
	if not e then
		return
	end
	if encargo and e.partida.encargoAceptado then
		local progreso = e.partida.encargoProgreso
		if encargo.tipo == "entregar" and encargo.material then
			progreso = e.partida.materiales[encargo.material] or 0
		end
		local listo = progreso >= encargo.cantidad
		jugador:SetAttribute("Encargo", encargo.texto .. " " .. math.min(progreso, encargo.cantidad) .. "/" .. encargo.cantidad)
		jugador:SetAttribute("EncargoListo", listo)
	else
		jugador:SetAttribute("Encargo", "")
		jugador:SetAttribute("EncargoListo", false)
	end
end
Encargos.publicar = publicar

local function premiar(jugador: Player, e: Jugadores.Estado, encargo: Config.Encargo)
	Jugadores.darMaterial(jugador, "Botones", encargo.botones)
	Jugadores.darExp(jugador, encargo.exp)
	e.partida.encargo += 1
	e.partida.encargoAceptado = false
	e.partida.encargoProgreso = 0
	Jugadores.aviso(jugador, "🐸 ¡Croac, gracias! +" .. encargo.botones .. " 🔘 +" .. encargo.exp .. " ⭐", "nivel")
	publicar(jugador)
end

local function hablar(jugador: Player)
	local e, encargo = actual(jugador)
	if not e then
		return
	end
	if not Jugadores.permitir(e, "Rita", 0.5) then
		return
	end
	if not encargo then
		Jugadores.aviso(jugador, "🐸 ¡Gracias por todo! Cuando abramos otra habitación tendré más encargos.", nil)
		return
	end
	local p = e.partida
	if not p.encargoAceptado then
		p.encargoAceptado = true
		p.encargoProgreso = 0
		Jugadores.aviso(jugador, "🐸 " .. encargo.pide, nil)
		publicar(jugador)
		return
	end
	if encargo.tipo == "entregar" then
		local material = encargo.material
		if material and (p.materiales[material] or 0) >= encargo.cantidad then
			Jugadores.pagar(e, { [material] = encargo.cantidad })
			premiar(jugador, e, encargo)
		else
			Jugadores.aviso(jugador, "🐸 Todavía me falta: " .. encargo.texto .. " (" .. (p.materiales[material or ""] or 0) .. "/" .. encargo.cantidad .. ")", nil)
		end
	elseif p.encargoProgreso >= encargo.cantidad then
		premiar(jugador, e, encargo)
	else
		Jugadores.aviso(jugador, "🐸 Ánimo: " .. encargo.texto .. " " .. p.encargoProgreso .. "/" .. encargo.cantidad, nil)
	end
end
Encargos.hablar = hablar

-- Cada vez que el jugador ayuda a vencer a un enemigo.
local function alVencer(jugador: Player, tipo: string)
	local e, encargo = actual(jugador)
	if not e or not encargo or not e.partida.encargoAceptado or encargo.tipo ~= "vencer" or encargo.enemigo ~= tipo then
		return
	end
	if e.partida.encargoProgreso < encargo.cantidad then
		e.partida.encargoProgreso += 1
		if e.partida.encargoProgreso >= encargo.cantidad then
			Jugadores.aviso(jugador, "🐸 ¡Encargo listo! Vuelve con Rita al campamento", "nivel")
		end
		publicar(jugador)
	end
end
Encargos.alVencer = alVencer

local function modeloRita(pos: Vector3): BasePart
	local m = Instance.new("Model")
	m.Name = "Rita"
	local verde = Color3.fromRGB(90, 190, 80)
	local function parte(nombre: string, tamano: Vector3, cf: CFrame, color: Color3, forma: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = nombre
		p.Anchored = true
		p.Size = tamano
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		if forma then
			p.Shape = forma
		end
		p.Parent = m
		return p
	end
	-- mira hacia la salida del sofá
	local base = CFrame.lookAt(pos, pos + Vector3.new(-1, 0, 1))
	local cuerpo = parte("Cuerpo", Vector3.new(6, 5, 6), base * CFrame.new(0, 2.6, 0), verde, Enum.PartType.Ball)
	parte("Panza", Vector3.new(4, 3.4, 1), base * CFrame.new(0, 2.2, -2.6), Color3.fromRGB(235, 240, 170), Enum.PartType.Ball)
	for _, lado in { -1, 1 } do
		parte("Ojo", Vector3.new(2, 2, 2), base * CFrame.new(lado * 1.4, 5, -1.2), Color3.new(1, 1, 1), Enum.PartType.Ball)
		parte("Pupila", Vector3.new(0.9, 0.9, 0.9), base * CFrame.new(lado * 1.4, 5.1, -2.1), Color3.new(0, 0, 0), Enum.PartType.Ball)
		parte("Pata", Vector3.new(2, 1, 3), base * CFrame.new(lado * 2.6, 0.5, -1), verde, nil)
	end
	parte("Llave", Vector3.new(3, 2, 0.4), base * CFrame.new(0, 3.5, 3.2), Color3.fromRGB(230, 190, 60), nil)
	m.PrimaryPart = cuerpo
	m.Parent = workspace

	local nombre = Instance.new("BillboardGui")
	nombre.Size = UDim2.fromOffset(160, 40)
	nombre.StudsOffset = Vector3.new(0, 5.5, 0)
	nombre.MaxDistance = 80
	nombre.Parent = cuerpo
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Text = "🐸 Rita\nencargos"
	texto.TextScaled = true
	texto.Font = Enum.Font.FredokaOne
	texto.TextColor3 = Color3.fromRGB(200, 255, 170)
	texto.TextStrokeTransparency = 0.3
	texto.Parent = nombre
	return cuerpo
end

function Encargos.iniciar(mapa: Mapa.Datos)
	local cuerpo = modeloRita(mapa.rita)
	local aviso = Instance.new("ProximityPrompt")
	aviso.ActionText = "Hablar"
	aviso.ObjectText = "Rita la ranita"
	aviso.MaxActivationDistance = 14
	aviso.RequiresLineOfSight = false
	aviso.Parent = cuerpo
	aviso.Triggered:Connect(hablar)

	Enemigos.alVencer = alVencer

	-- publicar al entrar (cuando la partida ya cargó)
	local function alEntrar(jugador: Player)
		for _ = 1, 60 do
			if not jugador.Parent then
				return
			end
			if Jugadores.estado(jugador) then
				publicar(jugador)
				return
			end
			task.wait(0.5)
		end
	end
	Players.PlayerAdded:Connect(alEntrar)
	for _, j in Players:GetPlayers() do
		task.spawn(alEntrar, j)
	end
	-- lo que hay que llevar cambia al recoger: refresca cada segundo
	task.spawn(function()
		while true do
			task.wait(1)
			for _, j in Players:GetPlayers() do
				local e, encargo = actual(j)
				if e and encargo and e.partida.encargoAceptado and encargo.tipo == "entregar" then
					publicar(j)
				end
			end
		end
	end)
end

return Encargos
