--!strict
-- Materiales y migajas que se recogen solos al pasar cerca (el servidor mide la distancia).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)

local Recoger = {}

type Objeto = {
	parte: BasePart,
	tipo: string, -- un material, "Migaja" o "ClipInicial"
	duenio: Player?, -- si sólo lo puede tomar un jugador
	alTomar: ((Player) -> ())?,
}

local activos: { Objeto } = {}
local carpeta = Instance.new("Folder")
carpeta.Name = "Recogibles"
carpeta.Parent = workspace

local function icono(parte: BasePart, texto: string)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(34, 34)
	b.StudsOffset = Vector3.new(0, 3, 0)
	b.MaxDistance = 70
	b.Parent = parte
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Parent = b
end

local function crearParte(tipo: string, pos: Vector3): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Name = tipo
	if tipo == "Clips" then
		p.Size = Vector3.new(0.5, 1.2, 3)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(math.random(0, 180)), math.rad(70))
		p.Color = Color3.fromRGB(200, 210, 225)
		p.Material = Enum.Material.Metal
	elseif tipo == "Botones" then
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.6, 2.6, 2.6)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		p.Color = Color3.fromRGB(230, 90, 90)
	elseif tipo == "Pelusa" then
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(2.6, 2.6, 2.6)
		p.Position = pos
		p.Color = Color3.fromRGB(205, 205, 215)
		p.Material = Enum.Material.Fabric
	elseif tipo == "Hilo" then
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(1.6, 1.8, 1.8)
		p.CFrame = CFrame.new(pos)
		p.Color = Color3.fromRGB(90, 140, 240)
		p.Material = Enum.Material.Fabric
	else -- Migaja
		p.Size = Vector3.new(2.2, 1.4, 1.8)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(math.random(0, 180)), 0)
		p.Color = Color3.fromRGB(215, 170, 95)
		p.Material = Enum.Material.Sand
	end
	return p
end

local ICONOS: { [string]: string } = { Migaja = "🍞" }
for _, m in Config.Materiales do
	ICONOS[m.id] = m.icono
end

local function agregar(tipo: string, pos: Vector3, duenio: Player?, alTomar: ((Player) -> ())?, nombre: string?): Objeto
	local parte = crearParte(tipo, pos)
	if nombre then
		parte.Name = nombre
	end
	icono(parte, ICONOS[tipo] or "✨")
	parte.Parent = carpeta
	local o: Objeto = { parte = parte, tipo = tipo, duenio = duenio, alTomar = alTomar }
	table.insert(activos, o)
	return o
end

-- Suelta algo en el suelo (una migaja o un material). Si tiene dueño, sólo él puede tomarlo
-- (la migaja del tutorial) y no desaparece; si no, desaparece al minuto.
function Recoger.soltar(tipo: string, pos: Vector3, duenio: Player?, nombre: string?)
	local o = agregar(tipo, pos + Vector3.new(0, 1, 0), duenio, nil, nombre)
	if not duenio then
		task.delay(60, function()
			local i = table.find(activos, o)
			if i then
				table.remove(activos, i)
				o.parte:Destroy()
			end
		end)
	end
end

function Recoger.soltarMigaja(pos: Vector3, duenio: Player?, nombre: string?)
	Recoger.soltar("Migaja", pos, duenio, nombre)
end

local function tomar(o: Objeto, jugador: Player)
	if o.tipo == "Migaja" then
		Jugadores.comer(jugador, Config.Energia.Migaja)
		Jugadores.aviso(jugador, "🍞 +" .. Config.Energia.Migaja .. " energía", "bien")
		Jugadores.completarMision(jugador, "migaja")
	else
		Jugadores.darMaterial(jugador, o.tipo, 1)
		Jugadores.darExp(jugador, Config.Exp.Material)
	end
	local cb = o.alTomar
	if cb then
		cb(jugador)
	end
end

function Recoger.iniciar(mapa: Mapa.Datos)
	for _, punto in mapa.materiales do
		local function aparecer()
			agregar(punto.material, punto.posicion, nil, function()
				task.delay(Config.Recoger.ReapareceMaterial, aparecer)
			end)
		end
		aparecer()
	end

	-- El clip del tutorial no desaparece: sólo da un clip a quien está en esa misión.
	local clip = mapa.clipInicial

	task.spawn(function()
		while true do
			task.wait(0.15)
			for jugador in Jugadores.todos() do
				local r = Jugadores.raiz(jugador)
				local personaje = jugador.Character
				local h = if personaje then personaje:FindFirstChildOfClass("Humanoid") else nil
				if r and h and h.Health > 0 then
					local pos = r.Position
					if (pos - clip.Position).Magnitude <= Config.Recoger.Radio and Jugadores.misionActual(jugador) == "clip" then
						Jugadores.darMaterial(jugador, "Clips", 1)
						Jugadores.aviso(jugador, "📎 ¡Un clip! Ahora pulsa 🔨 Fabricar", "bien")
						Jugadores.completarMision(jugador, "clip")
					end
					local i = 1
					while i <= #activos do
						local o = activos[i]
						if (o.duenio == nil or o.duenio == jugador) and (pos - o.parte.Position).Magnitude <= Config.Recoger.Radio then
							table.remove(activos, i)
							o.parte:Destroy()
							tomar(o, jugador)
						else
							i += 1
						end
					end
				end
			end
		end
	end)
end

return Recoger
