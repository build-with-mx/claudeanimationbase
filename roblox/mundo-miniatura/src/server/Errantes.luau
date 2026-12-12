--!strict
-- Jefes que aparecen con el tiempo. En la Sala: el Saltamontes Tronador, que entra por la ventana.
-- Aviso a todo el servidor 1 minuto antes; se queda 6 minutos; si nadie lo vence, se va.
--   - Salto aplastante: su SOMBRA marca dónde cae. Al caer suelta una onda por el suelo: ¡sáltala!
--   - Chirrido (❗🎵): golpe en abanico delante de él. Ponte detrás o a un lado…
--   - …pero cuidado: patea hacia atrás (❗) a quien se le pone detrás.
--   - Cada 3 saltos se cansa unos segundos: ahí recibe más daño.
--   - Con poca vida salta dos veces seguidas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Jugadores = require(script.Parent.Jugadores)
local Enemigos = require(script.Parent.Enemigos)
local Grandes = require(script.Parent.Grandes)
local Mapa = require(script.Parent.Mapa)

type Enemigo = Enemigos.Enemigo

local Errantes = {}

local cfg = Config.Saltamontes
local NOMBRE = "🦗 Saltamontes Tronador"
local LIMITE = 385 -- no sale de la sala
local ventana: Vector3
local llegada: Vector3

-- estado del saltamontes actual (hay uno a la vez)
local actual: Enemigo? = nil
local participantes: { [Player]: boolean } = {}
local saltos = 0
local saltoDoble = false
local sombra: Part? = nil
local seVa = false
local duracionSalto = 1.4

local function modelo(): (Model, BasePart)
	local verde = Color3.fromRGB(110, 170, 60)
	local oscuro = Color3.fromRGB(70, 120, 40)
	return Enemigos.armarModelo("SaltamontesTronador", Vector3.new(8, 8, 20), function(m)
		local p = Enemigos.pieza
		local piezas: { Enemigos.Pieza } = {
			{ p = p(m, "Cuerpo", Vector3.new(7, 7, 18), verde, nil), off = CFrame.new(0, 1, 2) },
			{ p = p(m, "Cabeza", Vector3.new(6.5, 8, 6), verde, nil), off = CFrame.new(0, 2.5, -9) },
			{ p = p(m, "Ala", Vector3.new(7.4, 1, 16), oscuro, nil), off = CFrame.new(0, 4.8, 3.5) },
		}
		for _, lado in { -1, 1 } do
			table.insert(piezas, { p = p(m, "Ojo", Vector3.new(2.2, 2.2, 2.2), Color3.fromRGB(40, 30, 20), Enum.PartType.Ball), off = CFrame.new(lado * 3.2, 4, -10) })
			table.insert(piezas, { p = p(m, "Antena", Vector3.new(0.4, 0.4, 14), oscuro, nil), off = CFrame.new(lado * 1.5, 8, -15) * CFrame.Angles(math.rad(25), lado * math.rad(15), 0) })
			-- patas traseras enormes
			table.insert(piezas, { p = p(m, "Muslo", Vector3.new(2.2, 3.5, 14), oscuro, nil), off = CFrame.new(lado * 4.6, 4, 6) * CFrame.Angles(math.rad(-30), 0, 0) })
			table.insert(piezas, { p = p(m, "Canilla", Vector3.new(1.2, 1.2, 13), verde, nil), off = CFrame.new(lado * 5.2, -0.5, 9) * CFrame.Angles(math.rad(18), 0, 0) })
			for i = 1, 2 do
				table.insert(piezas, { p = p(m, "Pata", Vector3.new(0.8, 6, 0.8), oscuro, nil), off = CFrame.new(lado * 3.6, -2.5, -6 + i * 4) * CFrame.Angles(0, 0, lado * math.rad(20)) })
			end
		end
		return piezas
	end)
end

local function cambiar(e: Enemigo, estado: string, duracion: number, cartel: string?)
	e.estado = estado
	e.estadoHasta = os.clock() + duracion
	Enemigos.cartel(e, cartel)
end

local function furioso(e: Enemigo): boolean
	return e.vida < e.vidaMax * cfg.Furioso
end

local function dentroDeLaSala(p: Vector3): Vector3
	return Vector3.new(math.clamp(p.X, -LIMITE, LIMITE), p.Y, math.clamp(p.Z, -LIMITE, LIMITE))
end

-- Salto en parábola de donde está a `destino`, sin límites (entrar o salir por la ventana).
local function saltoLibre(e: Enemigo, destino: Vector3, duracion: number)
	local plano = Vector3.new(destino.X - e.pos.X, 0, destino.Z - e.pos.Z)
	if plano.Magnitude > 0.1 then
		e.mira = plano.Unit
	end
	e.saltoDesde, e.saltoHasta = e.pos, destino
	duracionSalto = duracion
	cambiar(e, "salto", duracion, nil)
end

-- Salto de ataque hacia `objetivo` (punto en el suelo): como mucho DistanciaSalto, nunca al
-- campamento. Su SOMBRA marca dónde va a caer.
local function saltarA(e: Enemigo, objetivo: Vector3)
	local plano = Vector3.new(objetivo.X - e.pos.X, 0, objetivo.Z - e.pos.Z)
	local largo = math.min(plano.Magnitude, cfg.DistanciaSalto)
	local destino = dentroDeLaSala(e.pos + (if plano.Magnitude > 0.1 then plano.Unit * largo else Vector3.zero))
	local y = Enemigos.sueloEn(destino.X, math.max(objetivo.Y, 0) + 4, destino.Z)
	destino = Vector3.new(destino.X, y or 0, destino.Z)
	if Config.enZonaSegura(destino) or Config.enZonaSegura(destino + Vector3.new(0, 3, 0)) then
		destino = llegada
	end
	saltoLibre(e, destino, cfg.AireSalto)
	local s = Grandes.marca(destino, cfg.RadioAplastar, Color3.fromRGB(20, 20, 20), 0.35, cfg.AireSalto + 0.2)
	sombra = s
end

local function aterrizar(e: Enemigo)
	e.pos = e.saltoHasta
	Enemigos.colocar(e, nil)
	local s = sombra
	if s then
		s:Destroy()
		sombra = nil
	end
	for _, j in Grandes.jugadoresCerca(e.pos, cfg.RadioAplastar) do
		Jugadores.danar(j, cfg.DanoAplastar, e.pos + Vector3.new(0, 10, 0))
	end
	Remotos.Golpe:FireAllClients(e.pos + Vector3.new(0, 6, 0), "¡BUUM!")
	Grandes.onda(e.pos, cfg.RadioOnda, cfg.DanoOnda, 0.7)
	saltos += 1
	if saltoDoble then
		-- furioso: vuelve a saltar enseguida
		saltoDoble = false
		local _, r = Grandes.masCercano(e.pos, cfg.RadioPelea)
		if r then
			saltarA(e, r.Position - Vector3.new(0, 3, 0))
			return
		end
	end
	if saltos >= cfg.SaltosAntesDeCansarse then
		saltos = 0
		cambiar(e, "cansado", cfg.Cansado, "💫 ¡Cansado!")
	else
		cambiar(e, "persigue", 2.2, nil)
	end
end

local function actualizar(e: Enemigo, dt: number, ahora: number)
	local cerca = Grandes.jugadoresCerca(e.pos, cfg.RadioPelea)
	Grandes.sumarParticipantes(e, participantes, cerca, cfg.VidaPorJugadorExtra)
	Grandes.publicar(e, if furioso(e) then NOMBRE .. " 😡 ¡FURIOSO!" else NOMBRE, true)

	local estado = e.estado
	if estado == "salto" then
		local t = 1 - math.clamp((e.estadoHasta - ahora) / duracionSalto, 0, 1)
		e.pos = e.saltoDesde:Lerp(e.saltoHasta, t) + Vector3.new(0, 4 * cfg.AlturaSalto * t * (1 - t), 0)
		Enemigos.colocar(e, CFrame.Angles(math.rad(20 - 40 * t), 0, 0))
		if t >= 1 then
			if seVa then
				Enemigos.quitar(e)
				return
			end
			aterrizar(e)
		end
		return
	end

	if seVa then
		Enemigos.cartel(e, nil)
		saltoLibre(e, ventana, 2.2)
		return
	end

	if estado == "persigue" then
		local objetivo, r = Grandes.masCercano(e.pos, cfg.RadioPelea)
		if objetivo and r then
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			-- ¿alguien se le puso detrás? patada
			for _, j in Grandes.jugadoresCerca(e.pos, 16) do
				local rj = Enemigos.personajeVivo(j)
				if rj then
					local hacia = Vector3.new(rj.Position.X - e.pos.X, 0, rj.Position.Z - e.pos.Z)
					if hacia.Magnitude > 0.1 and hacia.Unit:Dot(e.mira) < -0.5 and ahora >= e.siguienteAtaque then
						cambiar(e, "patea", 0.55, "❗")
						return
					end
				end
			end
			if plano.Magnitude > 14 then
				Enemigos.mover(e, r.Position, cfg.Velocidad, dt)
			elseif plano.Magnitude > 0.1 then
				e.mira = plano.Unit
				Enemigos.colocar(e, nil)
			end
		else
			Enemigos.colocar(e, nil)
		end
		if ahora >= e.estadoHasta and r then
			if math.random() < 0.6 then
				saltoDoble = furioso(e)
				saltarA(e, r.Position - Vector3.new(0, 3, 0))
			else
				local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
				if plano.Magnitude > 0.1 then
					e.mira = plano.Unit
				end
				cambiar(e, "chirrido", 1.2, "❗🎵")
			end
		end
	elseif estado == "chirrido" then
		-- apuntó sólo al empezar (en "persigue"): así puedes salirte del abanico
		Enemigos.colocar(e, CFrame.new((math.random() - 0.5) * 0.6, 0, 0))
		if ahora >= e.estadoHasta then
			-- abanico de sonido frente a él
			for _, j in Grandes.jugadoresCerca(e.pos, cfg.AlcanceChirrido) do
				local rj = Enemigos.personajeVivo(j)
				if rj then
					local hacia = Vector3.new(rj.Position.X - e.pos.X, 0, rj.Position.Z - e.pos.Z)
					if hacia.Magnitude < 6 or hacia.Unit:Dot(e.mira) > 0.8 then
						Jugadores.danar(j, cfg.DanoChirrido, e.pos)
					end
				end
			end
			-- se ve el abanico un momento
			for _, giro in { -25, 0, 25 } do
				local rayo = Instance.new("Part")
				rayo.Name = "Chirrido"
				rayo.Anchored = true
				rayo.CanCollide = false
				rayo.CanQuery = false
				rayo.CanTouch = false
				rayo.Size = Vector3.new(4, 0.4, cfg.AlcanceChirrido)
				rayo.CFrame = CFrame.lookAt(e.pos + Vector3.new(0, 3, 0), e.pos + Vector3.new(0, 3, 0) + e.mira)
					* CFrame.Angles(0, math.rad(giro), 0)
					* CFrame.new(0, 0, -cfg.AlcanceChirrido / 2)
				rayo.Color = Color3.fromRGB(255, 240, 150)
				rayo.Material = Enum.Material.Neon
				rayo.Transparency = 0.4
				rayo.Parent = Enemigos.carpeta
				task.delay(0.3, function()
					rayo:Destroy()
				end)
			end
			cambiar(e, "persigue", 2.0, nil)
		end
	elseif estado == "patea" then
		Enemigos.colocar(e, CFrame.Angles(math.rad(-15), 0, 0))
		if ahora >= e.estadoHasta then
			for _, j in Grandes.jugadoresCerca(e.pos, 18) do
				local rj = Enemigos.personajeVivo(j)
				if rj then
					local hacia = Vector3.new(rj.Position.X - e.pos.X, 0, rj.Position.Z - e.pos.Z)
					if hacia.Magnitude > 0.1 and hacia.Unit:Dot(e.mira) < -0.3 then
						Jugadores.danar(j, cfg.DanoPatada, e.pos)
					end
				end
			end
			Remotos.Golpe:FireAllClients(e.pos - e.mira * 10 + Vector3.new(0, 4, 0), "¡PATADA!")
			e.siguienteAtaque = ahora + 4
			cambiar(e, "persigue", 1.5, nil)
		end
	elseif estado == "cansado" then
		Enemigos.colocar(e, CFrame.new(0, -1.5, 0) * CFrame.Angles(0, 0, math.sin(ahora * 4) * math.rad(8)))
		if ahora >= e.estadoHasta then
			cambiar(e, "persigue", 1.5, nil)
		end
	end
end

local function multiplicador(e: Enemigo, _atacante: Player?): number
	if e.estado == "cansado" then
		return cfg.MultiplicadorCansado
	elseif e.estado == "salto" then
		return 0 -- en el aire no se le alcanza
	end
	return cfg.MultiplicadorNormal
end

local function aparecer()
	local m, raiz = modelo()
	local info: Config.InfoEnemigo = {
		Vida = cfg.VidaBase,
		Dano = cfg.DanoAplastar,
		EsperaGolpe = 1,
		Velocidad = cfg.Velocidad,
		RadioAlerta = cfg.RadioPelea,
		RadioCorrea = 1000,
		Reaparece = 0,
		ProbMigaja = 1,
		Radio = 8,
	}
	local e = Enemigos.nuevo("Saltamontes", info, m, raiz, 5, ventana)
	e.reaparece = false
	e.multiplicador = multiplicador
	e.actualizarPropio = actualizar
	e.alMorir = function(jefe: Enemigo)
		local s = sombra
		if s then
			s:Destroy()
		end
		Grandes.premiar(jefe, Grandes.jugadoresCerca(jefe.pos, 120), cfg.PremioBotones, "PataSaltamontes", "al Saltamontes Tronador")
		actual = nil
	end
	table.clear(participantes)
	saltos, saltoDoble, seVa = 0, false, false
	actual = e
	-- entrada: salta desde la ventana; su sombra avisa dónde cae
	saltoLibre(e, llegada, 2.2)
	local s = Grandes.marca(llegada, cfg.RadioAplastar, Color3.fromRGB(20, 20, 20), 0.35, 2.4)
	sombra = s
	Grandes.publicar(e, NOMBRE, true)
end

local function ciclo()
	local primera = if RunService:IsStudio() then cfg.PrimeraVezEnStudio else cfg.PrimeraVez
	task.wait(math.max(0, primera - cfg.Aviso))
	while true do
		Grandes.anunciar("⚠️ Algo ENORME salta hacia la ventana de la Sala… ¡llega en 1 minuto!", "mal")
		task.wait(cfg.Aviso)
		Grandes.anunciar("🦗 ¡El SALTAMONTES TRONADOR entró a la Sala! Juntos pueden vencerlo", "nivel")
		aparecer()
		local fin = os.clock() + cfg.Duracion
		while actual and os.clock() < fin do
			task.wait(1)
		end
		local e = actual
		if e and e.vivo then
			-- nadie lo venció: se va por la ventana
			seVa = true
			Grandes.anunciar("🦗 El Saltamontes Tronador se fue por la ventana… volverá", "mal")
			while e.vivo do
				task.wait(0.5)
			end
			actual = nil
		end
		task.wait(math.random(cfg.IntervaloMin, cfg.IntervaloMax) - cfg.Aviso)
	end
end

function Errantes.iniciar(mapa: Mapa.Datos)
	ventana = mapa.ventana
	llegada = mapa.llegadaSaltamontes
	task.spawn(ciclo)
end

return Errantes
