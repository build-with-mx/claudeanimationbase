--!strict
-- La cortina de aura que cierra la entrada mientras se pelea con un jefe: una tela de luz plegada, de su color, con su sello y su cara en medio.
-- Quién entra y quién sale lo decide el servidor (server/Cortinas); aquí se dibuja y se le pone la pared a quien ya quedó adentro.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Musica = require(script.Parent:WaitForChild("Musica"))
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = V(0, 1, 0)
local yo = Players.LocalPlayer

local Cortina = {}
Cortina.alTopar = nil :: ((tipo: string) -> ())? -- quiso salir y no pudo
Cortina.alLlegar = nil :: ((tipo: string) -> ())? -- está por cruzar la puerta de un jefe despierto

local VE = 250 -- desde dónde se dibuja
local PLIEGUE = 6 -- lo que mide cada tira de tela: su dibujo tiene 16 cuadritos de ancho
local VUELTA = math.rad(236) -- las redondas no dan la vuelta entera: detrás sólo hay pared
local UMBRAL = 2.4 -- lo que levanta mientras la puerta sigue abierta
local CIERRA, CAE, ROMPE = 0.62, 0.55, 1.1

type Tira = { a: Attachment, b: Attachment, pie: Vector3, giro: CFrame, alto: number, lado: number, tela: Beam, lengua: Beam, raya: Beam }
type Emisor = { e: ParticleEmitter, cada: number, base: BasePart }
type Tela = {
	tipo: string, c: Config.Cortina, mueble: Folder, puerta: CFrame,
	tiras: { Tira }, pared: Part, luz: PointLight, emisores: { Emisor },
	sello: BasePart, selloCinta: Beam, fondo: BasePart, fondoCinta: Beam, cara: BasePart, caraCinta: Beam, medida: number, -- cuánto mide la cara
	colores: Pixel.Colores, estado: string, desde: number, -- "umbral", "cierra", "cerrada", "cae", "rompe"
	claro: number, puesto: number, -- qué tanto se ve a través (0 a 1), y el último que se aplicó
	ojo: Vector3, -- dónde estaba la cámara en el cuadro anterior
	tapada: boolean, -- si en el cuadro anterior la cámara miraba a través de ella
	antes: number, toca: number, -- de qué lado estabas en el cuadro anterior; hasta cuándo no suena otro golpecito
}
local tela: Tela? = nil

local function suave(f: number): number
	f = math.clamp(f, 0, 1)
	return f * f * (3 - 2 * f)
end
-- Se pasa un poco y regresa.
local function rebota(f: number): number
	f = math.clamp(f, 0, 1) - 1
	return 1 + 2.3 * f * f * f + 1.3 * f * f
end

-- Transparencias a lo alto de cada capa, ya hechas para cada escalón de `claro`: así no se crean de nuevo en cada cuadro.
local ESCALONES = 20
local function escalera(puntos: { { number } }): { NumberSequence }
	local r: { NumberSequence } = {}
	for i = 0, ESCALONES do
		local k: { NumberSequenceKeypoint } = {}
		for n, p in puntos do
			k[n] = NumberSequenceKeypoint.new(p[1], 1 - (1 - p[2]) * (1 - i / ESCALONES))
		end
		r[i + 1] = NumberSequence.new(k)
	end
	return r
end
local TELA = escalera({ { 0, 0 }, { 0.55, 0.05 }, { 0.8, 0.35 }, { 1, 1 } })
local LENGUA = escalera({ { 0, 0 }, { 0.55, 0.06 }, { 0.82, 0.45 }, { 1, 1 } })
local PAREJA = escalera({ { 0, 0 }, { 1, 0 } })

local function cinta(que: string, a: Attachment, b: Attachment, ancho: number, largo: number, corre: number, brillo: number, suma: number, padre: Instance): Beam
	local v = Instance.new("Beam")
	v.Attachment0, v.Attachment1, v.Width0, v.Width1 = a, b, ancho, ancho
	v.Texture = Imagenes.de(que) or ""
	v.TextureMode, v.TextureLength, v.TextureSpeed = Enum.TextureMode.Wrap, largo, corre
	v.FaceCamera, v.Segments, v.LightInfluence = false, 8, 0
	Dibujo.encender(v, brillo, suma)
	v.Enabled = v.Texture ~= ""
	v.Parent = padre
	return v
end

local function pintar(t: Tela, colores: Pixel.Colores)
	t.colores = colores
	local claro, medio, vivo, hondo = colores[1], colores[2], colores[3], colores[4]
	for _, x in t.tiras do
		x.tela.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, vivo), ColorSequenceKeypoint.new(0.35, vivo:Lerp(hondo, 0.5)), ColorSequenceKeypoint.new(1, hondo) })
		x.lengua.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, claro), ColorSequenceKeypoint.new(0.4, medio), ColorSequenceKeypoint.new(1, vivo) })
		x.raya.Color = ColorSequence.new(medio)
	end
	t.selloCinta.Color, t.caraCinta.Color = ColorSequence.new(vivo), ColorSequence.new(vivo:Lerp(medio, 0.3))
	t.fondoCinta.Color = ColorSequence.new(hondo:Lerp(Color3.new(0, 0, 0), 0.82))
	t.luz.Color = vivo
	for _, x in t.emisores do
		x.e.Color = ColorSequence.new(medio, vivo)
	end
end

-- Por dónde pasa su borde de abajo: en zigzag, como una tela colgada.
local function borde(c: Config.Cortina): { Vector3 }
	local puntos: { Vector3 } = {}
	local radio = c.radio
	if radio then
		local n = math.max(4, math.round(VUELTA * radio / PLIEGUE))
		for i = 0, n do
			local dir = A(0, VUELTA * (i / n - 0.5), 0):VectorToWorldSpace(c.adentro)
			puntos[i + 1] = c.en + dir * (radio + if i % 2 == 0 then 0.8 else -0.5)
		end
	else
		local lado = c.adentro:Cross(ARRIBA)
		local n = math.max(3, math.round(c.ancho / PLIEGUE))
		for i = 0, n do
			puntos[i + 1] = c.en + lado * (c.ancho * (i / n - 0.5)) + c.adentro * (if i % 2 == 0 then 0.8 else -0.6)
		end
	end
	return puntos
end

local function armar(tipo: string, c: Config.Cortina): Tela
	local mueble = Instance.new("Folder")
	mueble.Name = "Cortina"
	local puerta = CFrame.lookAlong(c.en, c.adentro)
	local base = Dibujo.parte(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(c.en), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
	base.Parent = mueble
	local tiras: { Tira }, emisores: { Emisor } = {}, {}
	local puntos = borde(c)
	local n = #puntos - 1
	for i = 1, n do
		local p, q = puntos[i], puntos[i + 1]
		local va, medio = q - p, (p + q) / 2
		local giro = CFrame.lookAlong(Vector3.zero, va.Unit:Cross(ARRIBA)) * A(0, 0, math.pi / 2) -- su ancho va de pliegue a pliegue
		local ancho = va.Magnitude + 0.12
		local a, b = Dibujo.ancla(CFrame.new(medio - c.en) * giro, base), Dibujo.ancla(CFrame.new(medio - c.en) * giro, base)
		local r0, r1 = Dibujo.ancla(CFrame.new(p - c.en + V(0, 0.7, 0)), base), Dibujo.ancla(CFrame.new(q - c.en + V(0, 0.7, 0)), base)
		local raya = cinta("FxCintaHaz", r0, r1, 1.5, 9, 1.1, 1.9, 0.85, base)
		raya.FaceCamera = true
		table.insert(tiras, {
			a = a, b = b, pie = medio - c.en, giro = giro, alto = c.alto * (0.86 + 0.2 * ((i * 0.618) % 1)), lado = math.abs((i - 0.5) / n * 2 - 1),
			tela = cinta("FxCortina", a, b, ancho, ancho * 4, 0.42, 2.1, 0.15, base), lengua = cinta("FxCortinaLengua", a, b, ancho, ancho * 4, 0.95, 1.7, 0.85, base), raya = raya,
		})
	end
	-- cuadritos que suben y llamas en la orilla de arriba: un emisor por cada cuatro pliegues
	for i = 1, n, 4 do
		local k = math.min(i + 4, #puntos)
		local p, q = puntos[i], puntos[k]
		local medio, ancho = (p + q) / 2, (q - p).Magnitude
		for cual = 1, 2 do
			local caja = Dibujo.parte(Enum.PartType.Block, V(ancho, 0.4, 1.4), CFrame.lookAlong(medio, (q - p).Unit:Cross(ARRIBA)) + ARRIBA, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
			caja.Parent = mueble
			local e = Instance.new("ParticleEmitter")
			e.EmissionDirection, e.LightInfluence, e.Rate = Enum.NormalId.Top, 0, 0
			if cual == 1 then
				Imagenes.poner(e, "FxCuadritos")
				e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(0.7, 1.1), NumberSequenceKeypoint.new(1, 0.2) })
				e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(1.3, 2.3), NumberRange.new(6, 13), Vector2.new(9, 9)
				e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-120, 120)
				Dibujo.encender(e, 2, 0.9)
			else
				Imagenes.poner(e, "LlamaTinte")
				e.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
				e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 9.5) })
				e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.6, 0.4), NumberSequenceKeypoint.new(1, 1) })
				e.Lifetime, e.Speed = NumberRange.new(0.7, 1.1), NumberRange.new(3, 6)
				Dibujo.encender(e, 1.5, 0.8)
			end
			e.Parent = caja
			table.insert(emisores, { e = e, cada = ancho * (if cual == 1 then 0.85 else 0.5), base = caja })
		end
	end
	local radio = c.radio
	local aro = if radio then math.max(radio * 1.16, 9.8) else math.min(c.alto * 0.47, c.ancho * 0.49, 16) -- que quepa en la puerta
	local medida = if radio then aro else aro * 1.4
	local cara, caraCinta = Vfx.disco("FxCara" .. string.sub(tipo, 5), medida / 2, Color3.new(1, 1, 1), 2.1, 0.45)
	local fondo, fondoCinta = Vfx.disco("FxSombra", medida * 0.66, Color3.new(0, 0, 0), 1, 0)
	local sello, selloCinta = Vfx.disco(c.sello, aro, Color3.new(1, 1, 1), 1.6, 0.85)
	cara.Parent, fondo.Parent, sello.Parent = mueble, mueble, mueble
	local foco = Dibujo.ancla(CFrame.new(c.adentro * ((c.radio or 0) + 3) + V(0, 7, 0)), base)
	local luz = Instance.new("PointLight")
	luz.Range, luz.Brightness, luz.Shadows = 36, 0, false
	luz.Parent = foco
	-- la pared: sólo estorba a quien ya está adentro (ver `mover`)
	local pared = Instance.new("Part")
	pared.Name = "Pared"
	pared.Anchored, pared.CanCollide, pared.CanQuery, pared.CanTouch, pared.Transparency, pared.CastShadow = true, false, false, false, 1, false
	if c.radio then
		pared.Shape = Enum.PartType.Cylinder
		pared.Size = V(80, c.radio * 2 + 1.2, c.radio * 2 + 1.2)
		pared.CFrame = CFrame.new(c.en + V(0, 38, 0)) * A(0, 0, math.pi / 2)
	else
		pared.Size = V(c.ancho + 10, 80, 3)
		pared.CFrame = puerta * CFrame.new(0, 38, 0.9) -- su cara de adentro queda 0.6 antes de la tela
	end
	pared.Parent = mueble
	mueble.Parent = workspace
	return {
		tipo = tipo, c = c, mueble = mueble, puerta = puerta, tiras = tiras, pared = pared, luz = luz, emisores = emisores,
		sello = sello, selloCinta = selloCinta, fondo = fondo, fondoCinta = fondoCinta, cara = cara, caraCinta = caraCinta, medida = medida,
		colores = Pixel.ORO, estado = "umbral", desde = -100, claro = 0, puesto = -1, ojo = Vector3.zero, tapada = false, antes = 0, toca = 0,
	}
end

local function guardar()
	local t = tela
	tela = nil
	if t then
		t.mueble:Destroy()
	end
end

-- Una onda en la tela donde alguien la toca o la cruza.
local function onda(t: Tela, pos: Vector3, grande: number)
	local c = t.c
	local fuera = V(pos.X - c.en.X, 0, pos.Z - c.en.Z)
	local n = if c.radio and fuera.Magnitude > 0.1 then fuera.Unit else c.adentro
	local pie = if c.radio then c.en + n * c.radio else pos - n * (pos - c.en):Dot(n)
	local cf = CFrame.lookAlong(V(pie.X, pos.Y, pie.Z) + n * 1.1, -n) * A(math.pi / 2, 0, 0)
	Vfx.lamina("FxOndas", cf, 0.6, grande, 0.55, t.colores[1], { brillo = 2, suma = 0.95, entra = 0.4 })
	Vfx.lamina("FxAro", cf, 0.4, grande * 0.6, 0.35, t.colores[2], { brillo = 2, suma = 0.95 })
	Pixel.cubos(V(pie.X, pos.Y, pie.Z) + n, 6, t.colores, 16, 0.5, 0.6, { hacia = n, abre = 0.9 })
	Dibujo.sonido("zumbido", pos, 1.7, 0.5)
	Dibujo.sonido("magia", pos, 1.9, 0.35)
end

local function cambiar(t: Tela, estado: string, ahora: number)
	t.estado, t.desde = estado, ahora
	local c = t.c
	local frente = c.en + c.adentro * (c.radio or 0)
	if estado == "cierra" then
		Dibujo.sonido("succion", frente + V(0, 4, 0), 1.25, 1)
		task.delay(0.3, function()
			Dibujo.sonido("golpazo", frente + V(0, 4, 0), 0.8, 1)
			Dibujo.sonido("magia", frente + V(0, 8, 0), 0.7, 1)
			Dibujo.sacudir(0.9, frente)
			for _, x in t.tiras do
				Pixel.cubos(c.en + x.pie + V(0, 1, 0), 5, t.colores, 26, 0.7, 0.9, { sube = 1.5 })
			end
			Vfx.piso("FxOndas", frente + c.adentro * 2, 2, 22, 0.8, t.colores[3], { brillo = 1.8, alto = 0.5 })
		end)
		task.delay(0.52, function() -- la cara se estampa
			local cf = CFrame.lookAlong(frente + c.adentro * 2.8 + V(0, c.alto * 0.48, 0), -c.adentro) * A(math.pi / 2, 0, 0)
			Vfx.lamina("FxAro", cf, t.medida * 0.4, t.medida * 1.25, 0.5, t.colores[1], { brillo = 2, suma = 0.95 })
			Vfx.lamina("FxRayos", cf, t.medida * 0.5, t.medida * 1.1, 0.4, t.colores[2], { brillo = 2, suma = 0.95 })
			Dibujo.sonido("golpe", frente + V(0, 8, 0), 0.6, 0.8)
		end)
	elseif estado == "rompe" then
		Dibujo.sonido("vidrio", frente + V(0, 8, 0), 0.8, 1)
		Dibujo.sonido("angel", frente + V(0, 8, 0), 1.1, 0.6)
		for _, x in t.tiras do
			for k = 0, 2 do
				Pixel.cubos(c.en + x.pie + V(0, c.alto * (0.15 + 0.28 * k), 0), 5, t.colores, 20, 0.8, 1.2, { sube = 1.4, cae = 40 })
			end
		end
	elseif estado == "cae" then
		Dibujo.sonido("soplo", frente + V(0, 6, 0), 0.7, 0.8)
	end
end

-- Pone cada tira a su altura. `abajo`: desde dónde empieza (al romperse, la tela se va hacia arriba).
local function tender(t: Tela, ahora: number)
	local s = ahora - t.desde
	for i, x in t.tiras do
		local quieta = UMBRAL + 0.5 * math.sin(ahora * 2.4 + i * 2.1)
		local entera = x.alto * (1 + 0.035 * math.sin(ahora * 2 + i * 1.9))
		local abajo, arriba = 0, quieta
		if t.estado == "cerrada" then
			arriba = entera
		elseif t.estado == "cierra" then -- del centro a las orillas
			arriba = quieta + (entera - quieta) * rebota((s - 0.12 - 0.14 * x.lado) / 0.34)
		elseif t.estado == "cae" then
			local f = math.clamp((s - 0.12 * x.lado) / (CAE - 0.12), 0, 1)
			arriba = entera + (quieta - entera) * f * f
		elseif t.estado == "rompe" then
			local f = math.clamp((s - 0.25 * (1 - x.lado)) / (ROMPE - 0.25), 0, 1)
			abajo, arriba = entera * f * f, entera * (1 + 0.35 * f)
		end
		x.a.CFrame = CFrame.new(x.pie + V(0, abajo, 0)) * x.giro
		x.b.CFrame = CFrame.new(x.pie + V(0, math.max(arriba, abajo + 0.1), 0)) * x.giro
	end
end

local function dibujar(t: Tela, ahora: number, camara: Vector3, tapa: boolean)
	local c, s = t.c, ahora - t.desde
	-- desde atrás de la tela no se vería la pelea: sólo quedan sus rayos (hasta casi transparente, la del Fénix pintaba de naranja media pantalla)
	local meta = if t.estado == "umbral" then 0.35 elseif tapa then 1 else 0
	local corte = (camara - t.ojo).Magnitude > 10 -- la cámara brincó a otro lado: sin transición
	t.ojo = camara
	if t.estado == "rompe" then
		t.claro = math.clamp(s / ROMPE, 0, 1)
	elseif corte then
		t.claro = meta
	else
		t.claro += math.clamp(meta - t.claro, -0.09, 0.09)
	end
	local escalon = math.round(t.claro * ESCALONES)
	if escalon ~= t.puesto then
		t.puesto = escalon
		for _, x in t.tiras do
			x.tela.Transparency, x.lengua.Transparency, x.raya.Transparency = TELA[escalon + 1], LENGUA[escalon + 1], PAREJA[math.ceil(escalon * 0.6) + 1]
		end
	end
	tender(t, ahora)
	-- la cara y su sello, del lado desde donde se mira
	local entera = if t.estado == "cerrada" then 1 elseif t.estado == "cierra" then math.clamp((s - 0.42) / 0.12, 0, 1) elseif t.estado == "umbral" then 0 else math.clamp(1 - s / 0.3, 0, 1)
	local lado = if Config.alInterior(c, camara) > 0 then 1 else -1
	local n = c.adentro * lado
	local centro = c.en + c.adentro * ((c.radio or 0) + lado * 2.6) + V(0, c.alto * 0.48 + 0.35 * math.sin(ahora * 1.3), 0)
	local de = CFrame.lookAlong(centro, -n) * A(math.pi / 2, 0, 0)
	local estampa = if t.estado == "cierra" then 1 + 0.7 * (1 - suave((s - 0.42) / 0.14)) else 1 + 0.025 * math.sin(ahora * 3.1)
	t.cara.CFrame, t.fondo.CFrame, t.sello.CFrame = de, de - n * 0.5, (de - n) * A(0, ahora * 0.35, 0)
	local visto = PAREJA[math.round((1 - entera * math.clamp(1 - t.claro * 1.4, 0, 1)) * ESCALONES) + 1]
	t.caraCinta.Transparency, t.selloCinta.Transparency, t.fondoCinta.Transparency = visto, visto, visto
	local w = t.medida * estampa
	t.caraCinta.Width0, t.caraCinta.Width1 = w, w
	t.luz.Brightness = if t.estado == "umbral" then 0.25 else (1.5 + 0.25 * math.sin(ahora * 5)) * (1 - 0.7 * t.claro)
	local empieza = tapa and not t.tapada
	t.tapada = tapa
	for i, x in t.emisores do
		local llama = i % 2 == 0
		local si = if t.estado == "cerrada" or (t.estado == "cierra" and (not llama or s > 0.45)) then (if not tapa then 1 elseif llama then 0 else 0.3) elseif t.estado == "umbral" and not llama then 0.3 else 0
		x.e.Rate = x.cada * si
		if llama and empieza then -- las llamas que ya iban subiendo quedarían pegadas a la cámara, tapando la pelea
			x.e:Clear()
		end
		if llama then
			x.base.CFrame = x.base.CFrame - V(0, x.base.Position.Y - c.en.Y - c.alto * 0.74, 0)
		end
	end
end

-- Prende o apaga la pared. También para los rayos: con ellos se mide hasta dónde llega una embestida (ver Empuje).
local function cierra(t: Tela, si: boolean)
	if t.pared.CanCollide ~= si then
		t.pared.CanCollide, t.pared.CanQuery = si, si
	end
end
-- La pared, los golpecitos contra ella y el aviso al llegar.
local function tocar(t: Tela, vivo: boolean, cerrada: boolean, ahora: number)
	local personaje = yo.Character
	local r = personaje and personaje:FindFirstChild("HumanoidRootPart")
	local h = personaje and personaje:FindFirstChildOfClass("Humanoid")
	if not (r and r:IsA("BasePart") and h) then
		cierra(t, false)
		return
	end
	local c, pos = t.c, r.Position
	local info = Config.Enemigos[t.tipo].jefe
	local d = Config.alInterior(c, pos)
	local enZona = info ~= nil and Config.dentro(info.zona, pos)
	if not cerrada or d < -1 or not enZona or h.Health <= 0 then
		cierra(t, false)
	elseif d > 1.7 then
		cierra(t, true)
	end
	if cerrada and t.antes < 0 and d >= 0 and d < 12 then
		onda(t, pos, 8)
	end
	t.antes = d
	local fuera = V(pos.X - c.en.X, 0, pos.Z - c.en.Z)
	local n = if c.radio and fuera.Magnitude > 0.1 then fuera.Unit else c.adentro
	if t.pared.CanCollide and d < 3 and h.MoveDirection:Dot(-n) > 0.4 and ahora > t.toca then
		t.toca = ahora + 0.7
		onda(t, pos, 5)
		if Cortina.alTopar then
			Cortina.alTopar(t.tipo)
		end
	end
	if vivo and not cerrada and not c.radio and c.tarda == 0 and d < 0 and d > -24 and math.abs(fuera:Dot(c.adentro:Cross(ARRIBA))) < c.ancho / 2 + 8 then
		if Cortina.alLlegar then
			Cortina.alLlegar(t.tipo)
		end
	end
end

-- ¿Estás encerrado con este jefe? (así empieza su canción)
function Cortina.adentro(tipo: string): boolean
	local enemigos = workspace:FindFirstChild("Enemigos")
	local raiz = enemigos and enemigos:FindFirstChild(tipo)
	local personaje = yo.Character
	local r = personaje and personaje:FindFirstChild("HumanoidRootPart")
	local jefe = Config.Enemigos[tipo].jefe
	if not (raiz and r and r:IsA("BasePart") and jefe) or raiz:GetAttribute("Cortina") ~= true or raiz:GetAttribute("Caida") then
		return false
	end
	return Config.dentro(jefe.zona, r.Position) and Config.alInterior(jefe.cortina, r.Position) > -1
end

-- ¿La cámara te mira a través de ella? De una puerta, basta con que esté del otro lado. La redonda, que rodea por donde llegaste, tiene muro
-- atrás: con la cámara lejos queda en medio aunque no la toque.
local function enMedio(c: Config.Cortina, ojo: Vector3, pos: Vector3): boolean
	if Config.alInterior(c, pos) <= 0 then
		return false
	elseif not c.radio or Config.alInterior(c, ojo) < 3.6 then
		return Config.alInterior(c, ojo) < 3.6
	end
	local de, va = V(ojo.X - c.en.X, 0, ojo.Z - c.en.Z), V(pos.X - ojo.X, 0, pos.Z - ojo.Z)
	local k = -de:Dot(va) / math.max(0.01, va:Dot(va))
	return k > 0 and k < 1 and (de + va * k).Magnitude < c.radio * 1.16 + 3.6 -- (su sello es un poco más ancho que ella)
end

local function estrenar(tipo: string, c: Config.Cortina, cerrada: boolean): Tela
	local t = armar(tipo, c)
	tela = t
	Musica.alistar(tipo) -- que su canción no llegue tarde
	pintar(t, Pixel.tono(c.tono))
	t.estado = if cerrada then "cerrada" else "umbral"
	t.claro = if cerrada then 0 else 0.35
	return t
end

local function mover()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local ojo, ahora = cam.CFrame.Position, os.clock()
	local cual: string?, cerca = nil, VE
	for _, tipo in Config.OrdenJefes do
		local jefe = Config.Enemigos[tipo].jefe
		local d = if jefe then (jefe.cortina.en - ojo).Magnitude else math.huge
		if d < cerca then
			cual, cerca = tipo, d
		end
	end
	local enemigos = workspace:FindFirstChild("Enemigos")
	local raiz = if cual and enemigos then enemigos:FindFirstChild(cual) else nil
	local vivo = raiz ~= nil and raiz:GetAttribute("Caida") == nil
	local cerrada = vivo and raiz ~= nil and raiz:GetAttribute("Cortina") == true
	if tela and (tela.tipo ~= cual or tela.mueble.Parent == nil) then
		guardar()
	end
	local jefe = if cual then Config.Enemigos[cual].jefe else nil
	if not cual or not jefe or not (tela or vivo and Imagenes.de("FxCortina")) then
		return
	end
	local t = tela or estrenar(cual, jefe.cortina, cerrada)
	-- en qué va
	if cerrada and t.estado ~= "cerrada" and t.estado ~= "cierra" then
		cambiar(t, "cierra", ahora)
	elseif not cerrada and (t.estado == "cerrada" or t.estado == "cierra") then
		cambiar(t, if vivo then "cae" else "rompe", ahora)
	elseif t.estado == "cierra" and ahora - t.desde > CIERRA then
		t.estado = "cerrada"
	elseif t.estado == "cae" and ahora - t.desde > CAE then
		t.estado = "umbral"
	elseif t.estado == "rompe" and ahora - t.desde > ROMPE then
		guardar()
		return
	elseif t.estado == "umbral" and not vivo then
		guardar()
		return
	end
	if vivo and raiz then -- se transformó: la tela también
		local colores = Pixel.tono(if raiz:GetAttribute("Fase") == 2 then jefe.cortina.furia else jefe.cortina.tono)
		if colores ~= t.colores then
			pintar(t, colores)
			if t.estado == "cerrada" then
				local frente = t.c.en + t.c.adentro * (t.c.radio or 0)
				Vfx.piso("FxOndas", frente + t.c.adentro * 2, 2, 26, 0.9, colores[3], { brillo = 1.8, alto = 0.5 })
				for _, x in t.tiras do
					Pixel.cubos(t.c.en + x.pie + V(0, 2, 0), 5, colores, 30, 0.8, 1, { sube = 1.6 })
				end
			end
		end
	end
	tocar(t, vivo, cerrada, ahora)
	local personaje = yo.Character
	local r = personaje and personaje:FindFirstChild("HumanoidRootPart")
	dibujar(t, ahora, ojo, r ~= nil and r:IsA("BasePart") and enMedio(t.c, ojo, r.Position))
end

function Cortina.iniciar()
	RunService:BindToRenderStep("Cortina", Enum.RenderPriority.Camera.Value + 2, mover) -- ya con la cámara de este cuadro
end

return Cortina
