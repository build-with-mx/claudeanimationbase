--!strict
-- Qué suena y cuándo. Dos bocinas se turnan: una se apaga mientras la otra empieza. Las canciones propias tienen entrada, una vuelta que se
-- repite sin que se note y, las de jefe, otra parte para cuando se transforma. Las tonadas cortas bajan un momento lo que estaba sonando.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Canciones = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Canciones"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Encargos = require(script.Parent:WaitForChild("Encargos"))
local animar = Dibujo.animar
local yo = Players.LocalPlayer

local Musica = {}
local PROPIA, AJENA, TONADA = 0.3, 0.22, 0.4 -- las propias vienen más bajitas

local function bocina(nombre: string): Sound
	local s = Instance.new("Sound")
	s.Name, s.Volume = nombre, 0
	s.Parent = SoundService
	return s
end
local suena, otra, tonada = bocina("Musica"), bocina("Musica2"), bocina("Tonada")
local actual, propia, furiosa = "", false, false
local tonadaActual, tonadaHasta = "", 0
local ESPERA, PACIENCIA = 8, 60 -- segundos que se le dan a una canción para bajar; y si ya viene en camino (la primera vez, con internet lento)

local function volumen(): number
	if yo:GetAttribute("AjusteMusica") == false then
		return 0
	end
	return (if propia then PROPIA else AJENA) * (if os.clock() < tonadaHasta then 0.25 else 1)
end
local function vueltas(s: Sound, b: { number }?)
	s.Looped = true
	s.PlaybackRegionsEnabled = b ~= nil
	if b then
		s.LoopRegion = NumberRange.new(b[1], b[2])
	end
end

-- Cambia de canción. `golpe`: arranca en seco, en el mismo instante (la de un jefe pega justo cuando se cierra su entrada). "" = silencio.
function Musica.poner(nombre: string, golpe: boolean?)
	if nombre == actual then
		return
	end
	actual, furiosa = nombre, false
	local vieja = suena
	animar(vieja, if golpe then 0.18 else 0.8, { Volume = 0 })
	task.delay(1, function()
		if suena ~= vieja or actual == "" then
			vieja:Stop()
		end
	end)
	if nombre == "" then
		return
	end
	local id, mia = Canciones.de(nombre)
	if not id then
		return
	end
	suena, otra = otra, vieja
	propia = mia
	local s = suena
	local c = Canciones.Todas[nombre]
	local function empezar()
		if suena ~= s or actual ~= nombre then
			return
		end
		s:Stop()
		s.SoundId = id
		vueltas(s, if mia then c.bucle else nil)
		s.TimePosition = 0
		s.Volume = if golpe then volumen() else 0
		s:Play()
		if not golpe then
			animar(s, 1.2, { Volume = volumen() })
		end
		if mia and c.respaldo then -- si la propia no baja (sin internet un rato, o Roblox todavía la está revisando), que no haya silencio
			task.spawn(function()
				local desde = os.clock()
				while suena == s and actual == nombre and not s.IsLoaded do
					local viene = ContentProvider:GetAssetFetchStatus(id) == Enum.AssetFetchStatus.Loading
					if os.clock() - desde > (if viene then PACIENCIA else ESPERA) then
						Canciones.olvidar(nombre)
						actual = ""
						Musica.poner(nombre)
						return
					end
					task.wait(1)
				end
			end)
		end
	end
	if golpe then
		empezar()
	else
		task.delay(0.85, empezar)
	end
end
-- El jefe se transformó: su canción salta a la parte furiosa. La sigue la otra bocina, para que se fundan y no se oiga el brinco.
function Musica.furia()
	local c = Canciones.Todas[actual]
	local f = if c and propia then c.furia else nil
	if furiosa or not f then
		return
	end
	furiosa = true
	local vieja = suena
	suena, otra = otra, vieja
	suena:Stop()
	suena.SoundId = vieja.SoundId
	vueltas(suena, f.bucle)
	suena.TimePosition, suena.Volume = f.entra, 0
	suena:Play()
	animar(suena, 0.22, { Volume = volumen() })
	animar(vieja, 0.26, { Volume = 0 })
	task.delay(0.35, function()
		if suena ~= vieja then
			vieja:Stop()
		end
	end)
end
-- Una tonada corta encima de todo; lo demás se oye bajito mientras dura. Regresa false si no hay (para que suene lo de siempre).
function Musica.tonada(nombre: string): boolean
	local id, mia = Canciones.de(nombre)
	local c = Canciones.Todas[nombre]
	if not id or not mia or yo:GetAttribute("AjusteMusica") == false then
		return false
	end
	if tonadaActual == "Victoria" and os.clock() < tonadaHasta then
		return true -- nada interrumpe la de vencer a un jefe
	end
	tonadaActual = nombre
	local dura = c.dura or 3
	tonada:Stop()
	tonada.SoundId, tonada.TimePosition, tonada.Volume = id, 0, TONADA
	tonada:Play()
	tonadaHasta = os.clock() + dura
	animar(suena, 0.2, { Volume = volumen() })
	task.delay(dura + 0.05, function()
		if os.clock() >= tonadaHasta then
			animar(suena, 1.2, { Volume = volumen() })
		end
	end)
	return true
end
-- La va bajando para que arranque a tiempo. Se pide con una bocina: con el puro número Roblox cree que es una imagen, no la reconoce y no la baja.
local function bajar(nombre: string)
	local id = Canciones.de(nombre)
	if id then
		local s = Instance.new("Sound")
		s.SoundId = id
		pcall(function()
			ContentProvider:PreloadAsync({ s })
		end)
		s:Destroy() -- ya quedó guardada en el aparato
	end
end
function Musica.alistar(nombre: string)
	task.spawn(bajar, nombre)
end

function Musica.iniciar()
	yo:GetAttributeChangedSignal("AjusteMusica"):Connect(function()
		animar(suena, 0.3, { Volume = volumen() })
	end)
	for _, nombre in { "Nivel", "Reliquia", "Ruinas", "Roja", "Caida", "Victoria" } do -- la del refugio se pide sola, al sonar
		Encargos.pide(Encargos.MUSICA, function()
			bajar(nombre)
		end)
	end
end

return Musica
