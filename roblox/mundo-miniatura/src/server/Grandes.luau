--!strict
-- Herramientas comunes para subjefes y jefes errantes: quién pelea, vida según cuántos son,
-- premios para todos los que ayudan, anuncios y efectos de ataque (ondas, charcos, sombras).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Jugadores = require(script.Parent.Jugadores)
local Enemigos = require(script.Parent.Enemigos)

type Enemigo = Enemigos.Enemigo

local Grandes = {}

local efectos = Instance.new("Folder")
efectos.Name = "EfectosGrandes"
efectos.Parent = workspace

-- Jugadores vivos a menos de `radio` y fuera del campamento.
function Grandes.jugadoresCerca(pos: Vector3, radio: number): { Player }
	local salida = {}
	for _, j in Players:GetPlayers() do
		local r = Enemigos.personajeVivo(j)
		if r and not Config.enZonaSegura(r.Position) and (r.Position - pos).Magnitude <= radio then
			table.insert(salida, j)
		end
	end
	return salida
end

function Grandes.masCercano(pos: Vector3, radio: number): (Player?, BasePart?)
	local mejor, mejorRaiz, mejorDist = nil :: Player?, nil :: BasePart?, radio
	for _, j in Grandes.jugadoresCerca(pos, radio) do
		local r = Enemigos.personajeVivo(j)
		if r then
			local d = (r.Position - pos).Magnitude
			if d <= mejorDist then
				mejor, mejorRaiz, mejorDist = j, r, d
			end
		end
	end
	return mejor, mejorRaiz
end

-- Lo que ve la barra de vida del cliente (arriba de la pantalla).
function Grandes.publicar(e: Enemigo, nombre: string, peleando: boolean)
	e.modelo:SetAttribute("Nombre", nombre)
	e.modelo:SetAttribute("Vida", math.max(0, math.floor(e.vida)))
	e.modelo:SetAttribute("VidaMax", e.vidaMax)
	e.modelo:SetAttribute("Peleando", peleando)
end

-- Cada jugador nuevo que se une a la pelea le sube la vida (máxima y actual).
function Grandes.sumarParticipantes(e: Enemigo, participantes: { [Player]: boolean }, nuevos: { Player }, extra: number)
	for _, j in nuevos do
		if not participantes[j] then
			local habia = next(participantes) ~= nil
			participantes[j] = true
			if habia then
				e.vidaMax += extra
				e.vida += extra
			end
		end
	end
end

function Grandes.anunciar(texto: string, tipo: string)
	for _, j in Players:GetPlayers() do
		Jugadores.aviso(j, texto, tipo)
	end
end

-- Premio para todos los que le pegaron y los que estaban peleando cerca.
-- `nombre` lleva su artículo: "a la Capitana Hormiga", "al Saltamontes Tronador".
function Grandes.premiar(e: Enemigo, cerca: { Player }, botones: number, trofeo: string?, nombre: string)
	local premiados: { [Player]: boolean } = {}
	for j in e.atacantes do
		premiados[j] = true
	end
	for _, j in cerca do
		premiados[j] = true
	end
	local icono = ""
	for _, m in Config.Materiales do
		if m.id == trofeo then
			icono = m.icono .. " " .. m.nombre
		end
	end
	for j in premiados do
		if j.Parent and Jugadores.estado(j) then
			Jugadores.darMaterial(j, "Botones", botones)
			if trofeo then
				Jugadores.darMaterial(j, trofeo, 1)
			end
			Jugadores.aviso(j, "🏆 ¡Vencieron " .. nombre .. "! +" .. botones .. " 🔘" .. (if trofeo then " y " .. icono else ""), "nivel")
		end
	end
end

-- Disco plano en el suelo: sombra de dónde va a caer algo, o aviso de zona.
function Grandes.marca(pos: Vector3, radio: number, color: Color3, transparencia: number, duracion: number): Part
	local p = Instance.new("Part")
	p.Name = "Marca"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.2, radio * 2, radio * 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = transparencia
	p.Parent = efectos
	task.delay(duracion, function()
		p:Destroy()
	end)
	return p
end

-- Onda de choque por el suelo que crece desde `centro`. Golpea una vez a cada jugador
-- cuando el anillo le pasa por debajo, salvo que esté en el aire (¡hay que saltarla!).
function Grandes.onda(centro: Vector3, radio: number, dano: number, duracion: number)
	local anillo = Grandes.marca(centro, 1, Color3.fromRGB(255, 220, 120), 0.3, duracion + 0.1)
	anillo.Material = Enum.Material.Neon
	local golpeados: { [Player]: boolean } = {}
	task.spawn(function()
		local inicio = os.clock()
		while true do
			local t = math.clamp((os.clock() - inicio) / duracion, 0, 1)
			local r = radio * t
			anillo.Size = Vector3.new(0.3, math.max(r * 2, 1), math.max(r * 2, 1))
			for _, j in Players:GetPlayers() do
				local rj = Enemigos.personajeVivo(j)
				if rj and not golpeados[j] then
					local d = Vector3.new(rj.Position.X - centro.X, 0, rj.Position.Z - centro.Z).Magnitude
					local enElSuelo = rj.Position.Y - centro.Y < 4.3
					if math.abs(d - r) < 3.5 and math.abs(rj.Position.Y - centro.Y) < 12 then
						golpeados[j] = true
						if enElSuelo then
							Jugadores.danar(j, dano, centro)
						else
							Remotos.Golpe:FireAllClients(rj.Position + Vector3.new(0, 3, 0), "¡Saltado!")
						end
					end
				end
			end
			if t >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

-- Charco que quema a quien se quede encima.
function Grandes.charco(pos: Vector3, radio: number, porSegundo: number, duracion: number)
	local c = Grandes.marca(pos, radio, Color3.fromRGB(150, 220, 60), 0.25, duracion)
	c.Material = Enum.Material.Neon
	task.spawn(function()
		local fin = os.clock() + duracion
		while os.clock() < fin do
			task.wait(0.5)
			for _, j in Players:GetPlayers() do
				local rj = Enemigos.personajeVivo(j)
				if rj and Vector3.new(rj.Position.X - pos.X, 0, rj.Position.Z - pos.Z).Magnitude < radio and math.abs(rj.Position.Y - 3 - pos.Y) < 4 then
					Jugadores.danar(j, porSegundo * 0.5, pos)
				end
			end
		end
	end)
end

return Grandes
