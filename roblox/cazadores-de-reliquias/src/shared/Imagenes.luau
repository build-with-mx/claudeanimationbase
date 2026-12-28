--!strict
-- Imágenes propias de pixel art (cielos, fuego, humo…), por su nombre. Los números no están en el código: se ponen al publicar
-- (herramientas/imagenes.py) y el servidor los anota al encender. La que falte devuelve nil y quien la pidió usa algo de fábrica.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hojas = require(script.Parent:WaitForChild("Hojas"))

local Imagenes = {}
local nota: Instance? = nil

-- Lo llama el servidor una sola vez, antes de levantar el mundo.
function Imagenes.anotar(ids: { [string]: unknown })
	local f = Instance.new("Folder")
	f.Name = "Imagenes"
	for nombre, id in ids do
		if type(id) == "number" then
			f:SetAttribute(nombre, string.format("rbxassetid://%d", id))
		end
	end
	f.Parent = ReplicatedStorage
	nota = f
	local primero = Instance.new("Folder") -- las de la portada y las láminas de la pantalla viajan antes que nadie (src/primero/Portada)
	primero.Name = "Imagenes"
	for _, nombre in { "Portada", "PortadaTitulo", "UiHud", "UiPiezas", "Iconos" } do
		primero:SetAttribute(nombre, f:GetAttribute(nombre))
	end
	primero.Parent = ReplicatedFirst
end

function Imagenes.de(nombre: string): string?
	local f = nota or ReplicatedStorage:FindFirstChild("Imagenes")
	nota = f
	local id = f and f:GetAttribute(nombre)
	return if type(id) == "string" then id else nil
end

-- ===== Las que tardan =====
-- Con internet lento se puede entrar antes de que bajen las láminas de los botones y del menú. Mientras, quien las usa pregunta aquí y dibuja con
-- colores lisos y letras.
local tarde: { [string]: boolean } = {}
function Imagenes.tarda(nombre: string): boolean
	return tarde[nombre] == true
end
function Imagenes.esperar(nombre: string)
	local id = Imagenes.de(nombre)
	if not id or tarde[nombre] then
		return
	end
	tarde[nombre] = true
	local g = Instance.new("ScreenGui") -- Roblox sólo baja lo que se está dibujando: un punto en la esquina
	g.Name, g.DisplayOrder, g.ResetOnSpawn = "Espera", -10, false
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency, l.Size, l.Image = 1, UDim2.fromOffset(1, 1), id
	l.Parent = g
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		while not l.IsLoaded do
			task.wait(0.25)
		end
		tarde[nombre] = nil
		g:Destroy()
	end)
end

-- Los nombres de todas las que empiezan así.
function Imagenes.todas(inicio: string): { string }
	local f = nota or ReplicatedStorage:FindFirstChild("Imagenes")
	local r = {}
	for nombre in if f then f:GetAttributes() else {} do
		if string.sub(nombre, 1, #inicio) == inicio then
			table.insert(r, nombre)
		end
	end
	return r
end

-- ===== Partículas =====
-- Las que son una tira de 4×4 cuadros: las que dan vueltas en ciclo y las que pasan una sola vez.
local CICLO, UNA = Enum.ParticleFlipbookMode.Loop, Enum.ParticleFlipbookMode.OneShot
local TIRAS: { [string]: Enum.ParticleFlipbookMode } = { Llama = CICLO, LlamaTinte = CICLO, Hoja = CICLO, Humo = UNA, Polvo = UNA, Destello = UNA,
	-- las de los ataques (client/Vfx)
	FxHumo = UNA, FxEstallido = UNA, FxCorte = UNA, FxLlamarada = UNA, FxSalpica = UNA, FxCalavera = UNA, FxArena = UNA,
	FxCristal = CICLO, FxArcos = CICLO, FxOrbe = CICLO, FxRemolino = CICLO, FxEscarabajo = CICLO, FxAlma = CICLO, FxPluma = CICLO, FxPetalo = CICLO,
	FxRoca = CICLO, FxGlifos = CICLO, FxCuadritos = CICLO, FxGeiser = UNA,
}
-- Las estampas `Est<Familia><Qué>` son a todo color: se pintan en grande y tapan lo de atrás (client/Vfx, `Vfx.dibujo`).
-- Las del segundo color (EstFuego2Estalla) son la misma hoja vuelta a pintar: miden igual que la de siempre.
function Imagenes.estampa(nombre: string): { lado: number, ciclo: boolean }?
	return Hojas[nombre] or Hojas[(string.gsub(nombre, "^(Est%a+)2(%u)", "%1%2"))]
end
local function copo(nombre: string): boolean -- las que se sueltan de a muchas
	return string.sub(nombre, 1, 3) == "Est" and (string.match(nombre, "Bocanada$") or string.match(nombre, "Estela$")) ~= nil
end

local SUELTAS = { FxGlifos = true, FxCuadritos = true } -- no son animaciones: son 16 dibujos y cada partícula se queda con uno

local FUEGO, HUMO = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local DE_FABRICA: { [string]: string } = { Llama = FUEGO, LlamaTinte = FUEGO, Humo = HUMO, Polvo = HUMO }

-- Le pone ese dibujo a un emisor. false = no está: lleva el de fábrica que más se parece.
function Imagenes.poner(e: ParticleEmitter, nombre: string): boolean
	local id = Imagenes.de(nombre)
	if not id then
		e.Texture = DE_FABRICA[nombre] or "rbxasset://textures/particles/sparkles_main.dds"
		return false
	end
	e.Texture = id
	local modo = if copo(nombre) then UNA else TIRAS[nombre]
	if modo then
		e.FlipbookBlendFrames = false -- de un cuadro al otro de golpe, como todo pixel art
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = modo
		if modo == CICLO then
			e.FlipbookFramerate = if SUELTAS[nombre] then NumberRange.new(0) else NumberRange.new(10, 13)
			e.FlipbookStartRandom = true
		end
	end
	return true
end

-- El fuego naranja sale tal como se pintó; el de otro color, de una copia en grises que se tiñe.
function Imagenes.tono(e: ParticleEmitter, color: Color3)
	local h, s = color:ToHSV()
	local natural = s > 0.35 and h > 0.02 and h < 0.16
	Imagenes.poner(e, if natural then "Llama" else "LlamaTinte")
	e.Color = ColorSequence.new(if natural then Color3.new(1, 1, 1) else color)
	e:SetAttribute("Tono", color)
end

Imagenes.ALTO_FUEGO = 0.42 -- del pie de la llama al centro de su dibujo, en veces su tamaño
-- Llama quieta (antorchas, fogatas). `tamano`: lo que mide el dibujo entero; la llama ocupa poco más de la mitad.
function Imagenes.fuego(color: Color3, tamano: number): ParticleEmitter?
	if not Imagenes.de("Llama") or not Imagenes.de("LlamaTinte") then
		return nil
	end
	local e = Instance.new("ParticleEmitter")
	Imagenes.tono(e, color)
	e.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp -- siempre de pie
	e.Size = NumberSequence.new(tamano)
	e.Lifetime = NumberRange.new(4) -- varias encimadas: si el aparato baja la calidad y suelta menos, no se apaga
	e.Rate = 0.75
	e.Speed = NumberRange.new(0)
	e.LockedToPart = true
	e.LightInfluence = 0
	e.LightEmission = 0.2
	e.Brightness = 1.5
	return e
end

return Imagenes
