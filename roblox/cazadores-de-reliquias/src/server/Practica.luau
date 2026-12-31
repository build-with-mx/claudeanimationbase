--!strict
-- El patio de práctica del refugio: tres muñecos de paja y dos dianas a los que se les puede pegar con todo. No son enemigos: no contestan, no
-- caen y no dan experiencia, monedas ni avance de misiones (armas y poderes sólo suben peleando de verdad). A cada quien se le lleva la
-- cuenta de cuánto daño hace por segundo (él, sin su mascota) y se le manda a su tablero (client/Practicas).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Aldea = require(Compartido:WaitForChild("Aldea"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Combate = require(script.Parent.Combate)

local Practica = {}
local DESCANSO = 4 -- segundos sin pegar con los que la cuenta vuelve a empezar
local CADA = 0.25 -- cada cuánto se le manda, si cambió

type Cuenta = { desde: number, ultimo: number, golpes: number, fuerte: number, total: number, nueva: boolean }
local cuentas: { [Player]: Cuenta } = {}

local function apuntar(j: Player, cantidad: number)
	local ahora, c = os.clock(), cuentas[j]
	if not c or ahora - c.ultimo > DESCANSO then
		c = { desde = ahora, ultimo = ahora, golpes = 0, fuerte = 0, total = 0, nueva = true }
		cuentas[j] = c
	end
	c.ultimo, c.nueva = ahora, true
	c.golpes += 1
	c.total += cantidad
	c.fuerte = math.max(c.fuerte, cantidad)
end
-- Del primer golpe al último, más lo que tarda en caer otro: así dos golpes no cuentan como si hubieran sido al mismo tiempo.
local function porSegundo(c: Cuenta): number
	local dura = if c.golpes > 1 then (c.ultimo - c.desde) * c.golpes / (c.golpes - 1) else 0
	return c.total / math.max(1, dura)
end

function Practica.iniciar()
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Practica" -- aparte del mapa: no es pared para los ataques
	for _, q in Aldea.Practica do
		local p = Instance.new("Part")
		p.Name = q.id
		p.Anchored = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material, p.Color = Enum.Material.Wood, Color3.fromRGB(196, 154, 92)
		p.Size = if q.que == "Muneco" then Vector3.new(2.6, q.alto * 2, 2.6) else Vector3.new(5, q.alto * 1.8, 1.6)
		p.CFrame = CFrame.new(q.x, p.Size.Y / 2, q.z) * CFrame.Angles(0, math.rad(q.giro), 0)
		p.Parent = carpeta
		local centro = Vector3.new(q.x, q.alto, q.z)
		local e = Combate.nueva({
			nombre = "Muñeco de práctica", jugador = nil, radio = q.radio, pesado = false, mover = nil, arena = nil, cortina = nil, defensa = nil,
			posicion = function()
				return centro
			end,
			elemento = function()
				return nil
			end,
			arma = function()
				return nil
			end,
			quitarVida = function(cantidad, atacante, _, con)
				local j = if atacante then atacante.jugador else nil
				if j and j.Parent and con ~= Combate.MASCOTA then
					apuntar(j, cantidad)
				end
			end,
			curar = function() end,
		})
		e.practica = true
	end
	carpeta.Parent = workspace

	Players.PlayerRemoving:Connect(function(j)
		cuentas[j] = nil
	end)
	local espera = 0
	RunService.Heartbeat:Connect(function(dt)
		espera += dt
		if espera < CADA then
			return
		end
		espera = 0
		for j, c in cuentas do
			if c.nueva then
				c.nueva = false
				Remotos.Efecto:FireClient(j, "practica", { segundo = porSegundo(c), fuerte = c.fuerte, total = c.total })
			end
		end
	end)
end

return Practica
