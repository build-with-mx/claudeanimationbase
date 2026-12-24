--!strict
-- Puerta de entrada a los efectos: junta los ataques, los números de daño, los avisos de estado,
-- las subidas de nivel, los sonidos de meme y la música.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Ataques = require(script.Parent:WaitForChild("Ataques"))

local azar, parte, animar, desvanecer = Dibujo.azar, Dibujo.parte, Dibujo.animar, Dibujo.desvanecer
local particulas, sonido = Dibujo.particulas, Dibujo.sonido
local BLANCO = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local ARRIBA = Vector3.new(0, 1, 0)
local BOLA, CILINDRO = Enum.PartType.Ball, Enum.PartType.Cylinder
local yo = Players.LocalPlayer

local Efectos = {}
Efectos.sonido, Efectos.sacudir, Efectos.particulas = sonido, Dibujo.sacudir, particulas
Efectos.aviso, Efectos.avisoLinea, Efectos.explosion, Efectos.grieta = Ataques.aviso, Ataques.avisoLinea, Ataques.explosion, Ataques.grieta
Efectos.habilidad, Efectos.proyectil, Efectos.terminar, Efectos.remate = Ataques.habilidad, Ataques.proyectil, Ataques.terminar, Ataques.remate
Efectos.VFX = Ataques.VFX

-- El sonido que eliges para cuando vences a alguien. Sin `donde` suena sólo para ti (para probarlo en el menú).
function Efectos.meme(id: string, donde: Vector3?)
	if donde and yo:GetAttribute("AjusteOirMemes") == false then
		return
	end
	local m = Config.meme(id) or Config.Memes[azar:NextInteger(1, #Config.Memes)]
	Dibujo.sonar(m.sonido, 0.8, m.tono, 7, donde)
end

-- ===== Números de daño =====
-- `abierto`: el jefe tenía la guardia abierta y el golpe entró más fuerte.
function Efectos.dano(pos: Vector3, cantidad: number, ventaja: number, familia: string?, aMi: boolean, abierto: boolean?)
	local ancla = parte(BOLA, Vector3.one, CFrame.new(pos + Vector3.new(azar:NextNumber(-1.5, 1.5), 0, azar:NextNumber(-1.5, 1.5))), BLANCO, NEON, 1)
	local b = Instance.new("BillboardGui")
	local grande = ventaja > 1 or cantidad >= 40 or abierto == true
	b.Size = UDim2.fromOffset(if grande then 150 else 104, if grande then 60 else 42)
	b.AlwaysOnTop = true
	b.Parent = ancla
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Rotation = azar:NextNumber(-10, 10)
	t.Text = tostring(math.floor(cantidad)) .. (if abierto then "!" else "") .. (if ventaja > 1 then " ▲" elseif ventaja < 1 then " ▼" else "")
	local f = if familia then Habilidades.Familias[familia] else nil
	t.TextColor3 = if aMi then Color3.fromRGB(255, 80, 70) elseif abierto then Color3.fromRGB(255, 214, 74) elseif f then f.color:Lerp(BLANCO, 0.3) else BLANCO
	t.TextStrokeTransparency = 0.1
	t.Parent = b
	animar(t, 0.16, { Size = UDim2.fromScale(0.72, 0.72) }, Enum.EasingStyle.Back) -- cae de golpe y sube
	animar(b, 0.75, { StudsOffset = Vector3.new(0, 4, 0) })
	animar(t, 0.75, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Debris:AddItem(ancla, 0.8)
	if f and cantidad >= 5 then
		Dibujo.chispaX(pos - ARRIBA * 2, f.color, if grande then 5 else 3.4)
	end
end

function Efectos.estado(pos: Vector3, efecto: string, dur: number)
	if efecto == "congelar" then
		local p = parte(Enum.PartType.Block, Vector3.new(4, 2, 4), CFrame.new(pos - ARRIBA * 2), Color3.fromRGB(160, 230, 255), Enum.Material.Ice, 0.4)
		animar(p, 0.15, { Size = Vector3.new(5, 7, 5), CFrame = CFrame.new(pos) }, Enum.EasingStyle.Back)
		task.delay(dur, function()
			Dibujo.astillas(pos, Color3.fromRGB(170, 232, 255), BLANCO, 10, 6, 0.35)
			particulas(pos, Color3.fromRGB(200, 240, 255), BLANCO, 20, 18, 1, 0.5)
			sonido("chasquido", pos, 1.1)
			p:Destroy()
		end)
	elseif efecto == "elevar" then -- un remolino que lo sube
		Dibujo.espiral(pos - ARRIBA * 2.6, 2.8, 9, 1.6, 0.5, BLANCO, Color3.fromRGB(190, 215, 235), 0.35, 0.4)
		Dibujo.polvo(pos, 9)
	elseif efecto == "aturdir" then -- estrellitas dando vueltas
		local lista = {}
		for i = 1, 4 do
			lista[i] = parte(Enum.PartType.Block, Vector3.new(0.75, 0.75, 0.2), CFrame.new(pos), if i % 2 == 0 then BLANCO else Color3.fromRGB(255, 230, 90))
			Debris:AddItem(lista[i], dur + 0.05)
		end
		Dibujo.durante(dur, function(f)
			for i, p in lista do
				local a = f * dur * 7 + i / 4 * math.pi * 2
				p.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 2.1, 3.9 + math.sin(a * 2) * 0.25, math.sin(a) * 2.1)) * CFrame.Angles(0, -a, a * 2)
			end
		end)
	end
end

-- ===== Mejoras =====
-- Subiste de nivel.
function Efectos.nivel(pos: Vector3)
	local oro = Color3.fromRGB(255, 215, 90)
	Dibujo.anillo(CFrame.new(pos - ARRIBA * 2.5), 1, 4.4, 0.5, oro, 0.5)
	Dibujo.espiral(pos - ARRIBA * 2.6, 2.1, 6, 1.6, 0.35, oro, BLANCO, 0.4, 0.4)
	particulas(pos, oro, BLANCO, 14, 9, 0.6, 0.8)
	sonido("victoria", pos, 1.3, 0.7)
end
-- Subió de nivel una reliquia; `nuevo` = desbloqueó un ataque o un rework.
function Efectos.reliquia(familia: string, pos: Vector3, nuevo: boolean)
	local f = Habilidades.Familias[familia]
	Dibujo.espiral(pos - ARRIBA * 2.6, 3, 7, 1.2, 0.8, f.color, f.color2, 0.3, 0.4)
	Dibujo.aro(pos - ARRIBA * 2, f.color, 7, 0.45, 0.3)
	particulas(pos, f.color, f.color2, 16, 12, 0.9, 0.7)
	sonido("recoger", pos, 1.3, 0.8)
	if nuevo then
		Dibujo.sello(pos, 7, f.color, f.color2, 0.8, true)
		Dibujo.astillas(pos, f.color, f.color2, 8, 6, 0.45, true)
		sonido("victoria", pos, 1.1, 0.8)
	end
end
-- Un ataque despierta en la forja (rework).
function Efectos.despertar(familia: string, pos: Vector3)
	local f = Habilidades.Familias[familia]
	Dibujo.sello(pos, 12, f.color, f.color2, 1.5, true)
	Dibujo.succion(pos, 14, f.color, f.color2, 16, 0.7)
	Dibujo.rocasFlotan(pos, Color3.fromRGB(86, 82, 88), 10, 12, 9, 0.8)
	sonido("ascenso", pos, 1.1)
	for i = 0, 1 do
		Dibujo.espiral(pos - ARRIBA * 2.6, 5, 12, 1.8, 1.4, f.color, f.color2, 0.6, 0.4, i * math.pi)
	end
	task.wait(0.75)
	Ataques.remate(familia, 1, pos, Vector3.new(0, 0, -1))
	Dibujo.columna(pos, 4, 90, f.color, f.color2, 1.1)
	sonido("victoria", pos, 0.8)
end

function Efectos.objeto(pos: Vector3, objeto: string, color: Color3)
	task.wait(0.3)
	particulas(pos, color, BLANCO, 24, 9, 1.1, 0.9, nil, -10)
	Dibujo.espiral(pos - ARRIBA * 2.6, 2.8, 6, 1.3, 0.7, color, BLANCO, 0.3, 0.4)
	Dibujo.aro(pos - ARRIBA * 2, color, 6, 0.5, 0.3)
	if objeto == "Amuleto" then
		desvanecer(parte(BOLA, Vector3.one * 5, CFrame.new(pos), color, Enum.Material.ForceField, 0.1), 0.9, { Size = Vector3.one * 9 })
	elseif objeto == "PiedraRegreso" then
		Dibujo.sello(pos, 6, color, BLANCO, 2.5, true)
	end
	sonido(if objeto == "Amuleto" then "resorte" else "recoger", pos, 0.9)
end

local LUZ_COFRE = { Comun = Color3.fromRGB(255, 206, 110), Raro = Color3.fromRGB(96, 196, 255), Infernal = Color3.fromRGB(255, 88, 30), Elegido = Color3.fromRGB(255, 226, 130) }
function Efectos.cofre(pos: Vector3, tipo: string)
	local color = LUZ_COFRE[tipo]
	desvanecer(parte(CILINDRO, Vector3.new(30, 4, 4), CFrame.new(pos + ARRIBA * 14) * CFrame.Angles(0, 0, math.rad(90)), color, NEON, 0.3), 1.2, { Size = Vector3.new(30, 0.4, 0.4) })
	Dibujo.estrella(pos + ARRIBA * 2, 5.5, color, 0.35, 8)
	Dibujo.astillas(pos + ARRIBA * 2, color, BLANCO, 8, 5, 0.45, true)
	particulas(pos + ARRIBA * 2, color, BLANCO, 30, 16, 0.9, 1, nil, 12)
	sonido("chasquido", pos, 0.7)
	sonido("recoger", pos, 0.8)
	if tipo == "Infernal" then
		sonido("cadenas", pos, 0.8, 0.8)
	elseif tipo == "Elegido" then
		sonido("angel", pos, 1.1, 0.7)
	end
end

function Efectos.esquivar(pos: Vector3)
	Dibujo.polvo(pos, 9)
	sonido("soplo", pos, 1.2, 0.6)
end

-- ===== Música =====
local musica = Instance.new("Sound")
musica.Name = "Musica"
musica.Looped = true
musica.Volume = 0
musica.Parent = SoundService
-- Todas son de APM Music, la biblioteca que Roblox deja usar gratis en cualquier juego.
local PISTAS: { [string]: number } = {
	exploracion = 1844106749, -- A Curious Adventure
	batalla = 1837301451, -- Epic Battle Simulator (zona roja)
	selva = 1846862498, -- Jungle Fight (Guardián)
	tumba = 1836703883, -- Pharaohs Curse (Faraón)
	guerra = 1848089099, -- Siege And Conquest (Señor de la Guerra)
}
local actual = ""
local function volumen(): number
	return if yo:GetAttribute("AjusteMusica") == false then 0 else 0.22
end
function Efectos.musica(nombre: string)
	if nombre == actual then
		return
	end
	actual = nombre
	animar(musica, 0.8, { Volume = 0 })
	task.delay(0.85, function()
		if actual == nombre then
			musica.SoundId = "rbxassetid://" .. PISTAS[nombre]
			musica:Play()
			animar(musica, 1.2, { Volume = volumen() })
		end
	end)
end

function Efectos.iniciar()
	yo:GetAttributeChangedSignal("AjusteMusica"):Connect(function()
		animar(musica, 0.3, { Volume = volumen() })
	end)
	Dibujo.iniciar()
	Ataques.iniciar()
	Cine.iniciar()
	local otros = { PISTAS.exploracion, PISTAS.selva, PISTAS.batalla, PISTAS.tumba, PISTAS.guerra }
	for _, m in Config.Memes do
		table.insert(otros, m.sonido)
	end
	Dibujo.precargar(otros)
end

return Efectos
