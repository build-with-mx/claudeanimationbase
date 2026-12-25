--!strict
-- Vistas en 3D dentro del menú: tu personaje con lo que lleva puesto, o un arma sola. Son copias quietas dentro de un ViewportFrame:
-- se hacen al abrir, se destruyen al cerrar y nunca hay más de una a la vez. Lo único que se mueve es la cámara.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent:WaitForChild("Kit"))
local Modelos = require(script.Parent.Parent:WaitForChild("Modelos"))

local yo = Players.LocalPlayer
local Vista3D = {}
Vista3D.copias = 0 -- cuántas vistas hay vivas (lo miran las pruebas)

export type Vista = { marco: ViewportFrame, girar: (grados: number) -> () }

-- Lo que no se dibuja en una vista (o no hace falta copiar).
local SOBRA = { "BaseScript", "Sound", "ParticleEmitter", "Light", "BillboardGui", "ForceField", "Trail", "Beam", "Highlight", "Fire", "Smoke", "Sparkles" }
local function limpiar(m: Instance)
	for _, x in m:GetDescendants() do
		local quitar = false
		for _, clase in SOBRA do
			quitar = quitar or x:IsA(clase)
		end
		if quitar then
			x:Destroy()
		elseif x:IsA("BasePart") then
			x.Anchored = true -- quieta, tal como estaba
		elseif x:IsA("Humanoid") then
			x.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
end

-- El marco, su mundo y una cámara que da vueltas alrededor de `centro` a esa distancia. El dedo, el ratón o la palanca derecha la giran.
local function montar(l: Kit.Limpia, padre: Instance, x: number, y: number, w: number, h: number, modelo: Instance, centro: Vector3, lejos: number, alto: number, frente: number): Vista
	local v = Instance.new("ViewportFrame")
	v.Name = "Vista"
	v.BackgroundTransparency = 1
	v.Ambient = Color3.fromRGB(170, 170, 190)
	v.LightColor = Color3.fromRGB(255, 244, 220)
	v.LightDirection = Vector3.new(-0.6, -1, -0.8)
	Kit.lugar(v, x, y, w, h)
	local mundo = Instance.new("WorldModel")
	modelo.Parent = mundo
	mundo.Parent = v
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = v
	v.CurrentCamera = cam
	v.Parent = padre
	Vista3D.copias += 1

	local giro, meta = 0, 0 -- lo que la giró el jugador (grados); se acerca suave
	local function apuntar(ahora: number)
		local a = math.rad(frente + giro + math.sin(ahora * 0.6) * 9) -- se mece despacio
		local sube = math.sin(ahora * 1.7) * 0.035 -- y respira
		local ojo = centro + Vector3.new(math.sin(a) * lejos, alto + sube, math.cos(a) * lejos)
		cam.CFrame = CFrame.lookAt(ojo, centro + Vector3.new(0, sube, 0))
	end
	apuntar(os.clock())
	local palanca = 0
	l.cada(function(dt, ahora)
		meta += palanca * dt * 160
		giro += (meta - giro) * math.min(1, dt * 12)
		apuntar(ahora)
	end)
	-- Arrastrar con el dedo o el ratón.
	local toque: InputObject? = nil
	local desde = 0
	local zona = Kit.zona(padre, x, y, w, h)
	zona.Name = "Girar"
	zona.Selectable = false
	zona.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			toque, desde = i, i.Position.X
		end
	end)
	l.con(UserInputService.InputChanged:Connect(function(i)
		local t = toque
		if t and (i == t or (t.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)) then
			meta -= (i.Position.X - desde) * 0.8
			desde = i.Position.X
		elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then
			palanca = if math.abs(i.Position.X) > 0.2 then -i.Position.X else 0
		end
	end))
	l.con(UserInputService.InputEnded:Connect(function(i)
		local t = toque
		if t and (i == t or i.UserInputType == t.UserInputType) then
			toque = nil
		end
	end))
	l.al(function()
		Vista3D.copias -= 1
		v:Destroy()
	end)
	return {
		marco = v,
		girar = function(grados: number)
			meta += grados
		end,
	}
end

-- Tu personaje como está ahora mismo: con su arma en la mano y su equipo. nil si todavía no hay personaje.
function Vista3D.heroe(l: Kit.Limpia, padre: Instance, x: number, y: number, w: number, h: number): Vista?
	local c = yo.Character
	local raiz = c and c:FindFirstChild("HumanoidRootPart")
	if not c or not raiz or not raiz:IsA("BasePart") then
		return nil
	end
	local antes = c.Archivable
	c.Archivable = true
	local copia = c:Clone()
	c.Archivable = antes
	if not copia then
		return nil
	end
	limpiar(copia)
	-- De frente: la cámara empieza delante de él, un poco de lado.
	local mira = raiz.CFrame.LookVector
	local frente = math.deg(math.atan2(mira.X, mira.Z)) + 22
	local centro = raiz.Position + Vector3.new(0, 0.35, 0)
	return montar(l, padre, x, y, w, h, copia, centro, 13.5 * math.max(1, (h / w) / 1.45), 1.2, frente)
end

-- Un arma (o lo que forma un poder) sola, flotando. nil si su modelo todavía no llega: quien llama enseña su icono.
function Vista3D.reliquia(l: Kit.Limpia, padre: Instance, x: number, y: number, w: number, h: number, familia: string, rareza: number, despierta: number): Vista?
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored, base.Transparency = true, 1
	base.Size = Vector3.one * 0.2
	base.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(-35)) -- ladeada, con la punta hacia arriba
	local ok, m = pcall(Modelos.reliquia, base, CFrame.new(), familia, rareza, despierta, nil)
	if not ok or not m then
		base:Destroy()
		return nil
	end
	local caja = Instance.new("Model")
	base.Parent = caja
	m.Parent = caja
	limpiar(caja)
	-- Qué tanto mide, para encuadrarla.
	local desde, hasta = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local r, c = p.Size.Magnitude / 2, p.Position
			for k, v in { c.X, c.Y, c.Z } do
				desde[k], hasta[k] = math.min(desde[k], v - r), math.max(hasta[k], v + r)
			end
		end
	end
	if hasta[1] < desde[1] then
		caja:Destroy()
		return nil
	end
	local centro = Vector3.new((desde[1] + hasta[1]) / 2, (desde[2] + hasta[2]) / 2, (desde[3] + hasta[3]) / 2)
	local mide = math.sqrt((hasta[1] - desde[1]) ^ 2 + (hasta[2] - desde[2]) ^ 2 + (hasta[3] - desde[3]) ^ 2)
	return montar(l, padre, x, y, w, h, caja, centro, mide * 1.25 + 1, mide * 0.12, 180)
end

return Vista3D
