--!strict
-- Imágenes propias de pixel art (cielos, fuego, humo…), por su nombre. Los números no están en el código: se ponen al publicar
-- (herramientas/imagenes.py) y el servidor los anota al encender. La que falte devuelve nil y quien la pidió usa algo de fábrica.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
end

function Imagenes.de(nombre: string): string?
	local f = nota or ReplicatedStorage:FindFirstChild("Imagenes")
	nota = f
	local id = f and f:GetAttribute(nombre)
	return if type(id) == "string" then id else nil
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
-- Las estampas `Est<Familia><Qué>` son a todo color: se pintan en grande y tapan lo de atrás (client/Vfx, `Vfx.dibujo`). Según lo que son:
-- cuántos puntos mide cada cuadro en su hoja de 4×4 y si da vueltas o pasa una sola vez.
local ESTAMPAS: { [string]: { lado: number, ciclo: boolean } } = {
	Estalla = { lado = 128, ciclo = false }, Brota = { lado = 128, ciclo = false }, Tajo = { lado = 128, ciclo = false }, Onda = { lado = 128, ciclo = false },
	Aura = { lado = 96, ciclo = true }, Bola = { lado = 96, ciclo = true }, Queda = { lado = 96, ciclo = true }, Cometa = { lado = 128, ciclo = true },
}
local function queEs(nombre: string): string?
	return if string.sub(nombre, 1, 3) == "Est" then string.match(nombre, "%u%l+$") else nil
end
function Imagenes.estampa(nombre: string): { lado: number, ciclo: boolean }?
	local que = queEs(nombre)
	return if que then ESTAMPAS[que] else nil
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
	local que = queEs(nombre)
	local modo = if que == "Bocanada" or que == "Estela" then UNA else TIRAS[nombre]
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
