--!strict
-- Habilidades: se aprenden con puntos de nivel (1 por nivel subido), se equipan 2 y se usan con
-- Z / X (PC), R1 / L1 (control) o los dos botones de habilidad (celular).
-- El servidor decide todo: si la tienes, si está lista y qué daño o curación hace. Los movimientos
-- (impulso, supersalto, planeo) los hace el cliente cuando el servidor le dice que sí, como al rodar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Jugadores = require(script.Parent.Jugadores)
local Enemigos = require(script.Parent.Enemigos)
local Grandes = require(script.Parent.Grandes)
local Mapa = require(script.Parent.Mapa)

local Habilidades = {}

local listas: { [Player]: { [string]: number } } = {} -- jugador -> id -> os.clock() en que vuelve a estar lista

local function puntosLibres(e: Jugadores.Estado): number
	return math.max(0, (e.partida.nivel - 1) - #e.partida.habilidades)
end
Habilidades.puntosLibres = puntosLibres

-- Quita lo que ya no existe en Config (por si cambiamos habilidades entre versiones).
local function limpiar(e: Jugadores.Estado)
	local p = e.partida
	for i = #p.habilidades, 1, -1 do
		if not Config.habilidad(p.habilidades[i]) then
			table.remove(p.habilidades, i)
		end
	end
	while #p.habilidades > math.max(0, p.nivel - 1) do
		table.remove(p.habilidades) -- nunca más de las que permiten los puntos
	end
	for i = 1, 2 do
		local id = p.equipadas[i]
		if type(id) ~= "string" or not table.find(p.habilidades, id) then
			p.equipadas[i] = ""
		end
	end
end

local function publicar(jugador: Player)
	local e = Jugadores.estado(jugador)
	if not e then
		return
	end
	limpiar(e)
	jugador:SetAttribute("Habilidades", table.concat(e.partida.habilidades, ","))
	jugador:SetAttribute("Equipada1", e.partida.equipadas[1] or "")
	jugador:SetAttribute("Equipada2", e.partida.equipadas[2] or "")
	jugador:SetAttribute("PuntosHabilidad", puntosLibres(e))
end
Habilidades.publicar = publicar

local function aprender(jugador: Player, id: unknown)
	local e = Jugadores.estado(jugador)
	if not e or type(id) ~= "string" or not Jugadores.permitir(e, "Aprender", 0.3) then
		return
	end
	local h = Config.habilidad(id)
	local p = e.partida
	if not h or table.find(p.habilidades, id) then
		return
	end
	if p.nivel < h.nivel then
		Jugadores.aviso(jugador, "🔒 Necesitas nivel " .. h.nivel, "mal")
		return
	end
	local antes = h.requiere
	if antes and not table.find(p.habilidades, antes) then
		local previa = Config.habilidad(antes)
		Jugadores.aviso(jugador, "🔒 Primero aprende " .. (if previa then previa.nombre else antes), "mal")
		return
	end
	if puntosLibres(e) <= 0 then
		Jugadores.aviso(jugador, "No tienes puntos: sube de nivel", "mal")
		return
	end
	table.insert(p.habilidades, id)
	-- se equipa sola si hay una casilla libre
	for i = 1, 2 do
		if p.equipadas[i] == "" then
			p.equipadas[i] = id
			break
		end
	end
	Jugadores.aviso(jugador, "🌟 ¡Aprendiste " .. h.icono .. " " .. h.nombre .. "!", "nivel")
	publicar(jugador)
end

local function equipar(jugador: Player, id: unknown, casilla: unknown)
	local e = Jugadores.estado(jugador)
	if not e or type(id) ~= "string" or (casilla ~= 1 and casilla ~= 2) or not Jugadores.permitir(e, "Equipar", 0.2) then
		return
	end
	local p = e.partida
	if not table.find(p.habilidades, id) then
		return
	end
	local c = casilla :: number
	local otra = if c == 1 then 2 else 1
	if p.equipadas[otra] == id then
		p.equipadas[otra] = p.equipadas[c] -- intercambia
	end
	p.equipadas[c] = id
	publicar(jugador)
end

local function olvidar(jugador: Player)
	local e = Jugadores.estado(jugador)
	local r = Jugadores.raiz(jugador)
	if not e or not r or not Jugadores.permitir(e, "Olvidar", 1) then
		return
	end
	if not Config.enZonaSegura(r.Position) then
		Jugadores.aviso(jugador, "Sólo puedes repartir otra vez en el campamento", "mal")
		return
	end
	table.clear(e.partida.habilidades)
	e.partida.equipadas = { "", "" }
	Jugadores.aviso(jugador, "🌟 Puntos devueltos: elige otra vez", "bien")
	publicar(jugador)
end

-- ===================== Efectos =====================
local function golpeAlrededor(jugador: Player, centro: Vector3, radio: number, dano: number, texto: string)
	local total = dano * Jugadores.multiplicadorDano(jugador)
	for _, enemigo in table.clone(Enemigos.vivos()) do
		local hacia = Vector3.new(enemigo.pos.X - centro.X, 0, enemigo.pos.Z - centro.Z)
		if hacia.Magnitude <= radio + enemigo.radio and math.abs(enemigo.pos.Y - centro.Y) < 10 + enemigo.radio then
			local empuje = (if hacia.Magnitude > 0.1 then hacia.Unit else Vector3.new(0, 0, 1)) * 40
			Enemigos.danar(enemigo, jugador, total, empuje)
		end
	end
	Grandes.marca(centro - Vector3.new(0, 2.8, 0), radio, Color3.fromRGB(255, 230, 150), 0.4, 0.3)
	Remotos.Golpe:FireAllClients(centro + Vector3.new(0, 4, 0), texto)
end

local function cupulaVisible(pos: Vector3, radio: number, duracion: number)
	local c = Instance.new("Part")
	c.Name = "CupulaBoton"
	c.Shape = Enum.PartType.Ball
	c.Size = Vector3.new(radio * 2, radio * 2, radio * 2)
	c.Position = pos
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.Color = Color3.fromRGB(230, 90, 90)
	c.Material = Enum.Material.ForceField
	c.Transparency = 0.3
	c.Parent = workspace
	task.delay(duracion, function()
		c:Destroy()
	end)
end

local function usar(jugador: Player, h: Config.Habilidad, r: BasePart)
	local id = h.id
	if id == "Giro" then
		golpeAlrededor(jugador, r.Position, h.radio or 12, h.dano or 20, "🌪️")
	elseif id == "Aplastar" then
		-- el cliente da el salto; el golpe llega al caer
		task.delay(0.55, function()
			local r2 = Jugadores.raiz(jugador)
			if r2 then
				golpeAlrededor(jugador, r2.Position, h.radio or 11, h.dano or 38, "💥")
			end
		end)
	elseif id == "Furia" then
		Jugadores.darFuria(jugador, h.duracion or 8)
		Remotos.Golpe:FireAllClients(r.Position + Vector3.new(0, 4, 0), "🔥 ¡FURIA!")
	elseif id == "Impulso" then
		Jugadores.impulso(jugador, (h.duracion or 0.35) + 0.1)
	elseif id == "Supersalto" or id == "Planeo" then
		-- todo lo hace el cliente (su personaje es suyo)
	elseif id == "Botiquin" then
		for _, otro in Players:GetPlayers() do
			local ro, ho = Enemigos.personajeVivo(otro)
			if ro and ho and (ro.Position - r.Position).Magnitude <= (h.radio or 25) then
				ho.Health = math.min(ho.MaxHealth, ho.Health + (h.cura or 30))
				Remotos.Golpe:FireAllClients(ro.Position + Vector3.new(0, 4, 0), "🩹 +" .. (h.cura or 30))
			end
		end
	elseif id == "Cupula" then
		local radio, dur = h.radio or 12, h.duracion or 7
		Jugadores.agregarCupula(r.Position, radio, dur, h.reduccion or 0.5)
		cupulaVisible(r.Position, radio, dur)
	elseif id == "Silbato" then
		Jugadores.darAguante(jugador, h.duracion or 6, h.reduccion or 0.4)
		local atraidos = 0
		for _, enemigo in Enemigos.vivos() do
			-- sólo bichos normales (los jefes tienen su propia cabeza)
			if not enemigo.actualizarPropio and not enemigo.tutorialDe and (enemigo.pos - r.Position).Magnitude <= (h.radio or 40) then
				if not enemigo.zona or enemigo.zona(r.Position) then
					enemigo.objetivo = jugador
					atraidos += 1
				end
			end
		end
		Remotos.Golpe:FireAllClients(r.Position + Vector3.new(0, 4, 0), "📯 ¡Aquí! (" .. atraidos .. ")")
	end
end

local function pedir(jugador: Player, casilla: unknown)
	if casilla ~= 1 and casilla ~= 2 then
		return
	end
	local e = Jugadores.estado(jugador)
	local r = Jugadores.raiz(jugador)
	local c = jugador.Character
	local hum = if c then c:FindFirstChildOfClass("Humanoid") else nil
	if not e or not r or not hum or hum.Health <= 0 then
		return
	end
	local id = e.partida.equipadas[casilla :: number]
	local h = if id and id ~= "" then Config.habilidad(id) else nil
	if not h or not table.find(e.partida.habilidades, h.id) then
		return
	end
	local mias = listas[jugador]
	if not mias then
		mias = {}
		listas[jugador] = mias
	end
	local ahora = os.clock()
	if ahora < (mias[h.id] or 0) - 0.15 then
		return -- todavía recargando (con un margen por el retraso de la red)
	end
	mias[h.id] = ahora + h.espera
	usar(jugador, h, r)
	Remotos.UsarHabilidad:FireClient(jugador, h.id, h.espera)
end
Habilidades.pedir = pedir

function Habilidades.iniciar(_mapa: Mapa.Datos)
	Remotos.Habilidad.OnServerEvent:Connect(pedir)
	Remotos.Aprender.OnServerEvent:Connect(aprender)
	Remotos.Equipar.OnServerEvent:Connect(equipar)
	Remotos.Olvidar.OnServerEvent:Connect(olvidar)

	local function alEntrar(jugador: Player)
		-- al subir de nivel cambian los puntos
		jugador:GetAttributeChangedSignal("Nivel"):Connect(function()
			publicar(jugador)
		end)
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
	Players.PlayerRemoving:Connect(function(j)
		listas[j] = nil
	end)
end

return Habilidades
