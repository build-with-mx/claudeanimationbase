--!strict
-- Subjefe de la Sala: Capitana Hormiga, en el hormiguero bajo la maceta.
--   - Mordida fuerte de cerca.
--   - Embestida en línea recta (❗ antes). Al terminar queda 💫 aturdida: ¡pégale ahí!
--   - Escupe ácido (❗): deja charcos que queman. Sal de ellos.
--   - Llama a sus hormigas soldado (siempre lleva escolta).
-- Coraza dura: de pie recibe la mitad del daño. No se aleja de su hormiguero.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Jugadores = require(script.Parent.Jugadores)
local Enemigos = require(script.Parent.Enemigos)
local Grandes = require(script.Parent.Grandes)
local Mapa = require(script.Parent.Mapa)

type Enemigo = Enemigos.Enemigo

local Subjefes = {}

local cfg = Config.Capitana
local NOMBRE = "🐜 Capitana Hormiga"
local ESCALA = 2.4
local nido: Vector3
local escolta: { Enemigo } = {}
local participantes: { [Player]: boolean } = {}
local peleando = false
local solaDesde = 0

local function enTerritorio(p: Vector3): boolean
	return Vector3.new(p.X - nido.X, 0, p.Z - nido.Z).Magnitude < cfg.RadioCorrea + 10
end

local function cambiar(e: Enemigo, estado: string, duracion: number, cartel: string?)
	e.estado = estado
	e.estadoHasta = os.clock() + duracion
	Enemigos.cartel(e, cartel)
end

local function escoltaViva(): number
	local n = 0
	for i = #escolta, 1, -1 do
		if escolta[i].vivo then
			n += 1
		else
			table.remove(escolta, i)
		end
	end
	return n
end

local function llamarSoldados(e: Enemigo, cuantos: number)
	for _ = 1, math.min(cuantos, cfg.EscoltaMax - escoltaViva()) do
		local a = math.random() * math.pi * 2
		local punto = e.pos + Vector3.new(math.cos(a) * 10, 0.5, math.sin(a) * 10)
		local s = Enemigos.crear("HormigaSoldado", punto, { reaparece = false, zona = enTerritorio })
		if s then
			table.insert(escolta, s)
		end
	end
end

local function luchadores(): { Player }
	local salida = {}
	for _, j in Grandes.jugadoresCerca(nido, cfg.RadioCorrea + 15) do
		table.insert(salida, j)
	end
	return salida
end

local function reiniciar(e: Enemigo)
	peleando = false
	table.clear(participantes)
	e.vidaMax = cfg.VidaBase
	e.vida = e.vidaMax
	e.atacantes = {}
	cambiar(e, "espera", 0, nil)
	Grandes.publicar(e, NOMBRE, false)
end

local function moverEnTerritorio(e: Enemigo, destino: Vector3?, velocidad: number, dt: number)
	Enemigos.mover(e, destino, velocidad, dt)
	local plano = Vector3.new(e.pos.X - nido.X, 0, e.pos.Z - nido.Z)
	if plano.Magnitude > cfg.RadioCorrea then
		local borde = nido + plano.Unit * cfg.RadioCorrea
		e.pos = Vector3.new(borde.X, e.pos.Y, borde.Z)
		Enemigos.colocar(e, nil)
	end
end

local function actualizar(e: Enemigo, dt: number, ahora: number)
	local cerca = luchadores()

	if not peleando then
		-- vigila su hormiguero
		moverEnTerritorio(e, if (e.pos - nido).Magnitude > 4 then nido else nil, 6, dt)
		if #cerca > 0 then
			peleando = true
			Grandes.sumarParticipantes(e, participantes, cerca, cfg.VidaPorJugadorExtra)
			llamarSoldados(e, cfg.Escolta)
			for _, j in cerca do
				Jugadores.aviso(j, "🐜 ¡La Capitana Hormiga defiende su hormiguero!", "mal")
			end
			cambiar(e, "persigue", 1.5, nil)
		end
		Grandes.publicar(e, NOMBRE, peleando)
		return
	end

	-- si todos se van, vuelve a casa y se cura
	if #cerca == 0 then
		if solaDesde == 0 then
			solaDesde = ahora
		elseif ahora - solaDesde > 10 then
			solaDesde = 0
			reiniciar(e)
			return
		end
	else
		solaDesde = 0
		Grandes.sumarParticipantes(e, participantes, cerca, cfg.VidaPorJugadorExtra)
	end
	Grandes.publicar(e, NOMBRE, true)

	local estado = e.estado
	if estado == "persigue" then
		local objetivo, r = Grandes.masCercano(e.pos, cfg.RadioCorrea + 15)
		if objetivo and r then
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			if plano.Magnitude > e.radio + 2 then
				moverEnTerritorio(e, r.Position, cfg.Velocidad, dt)
			else
				if plano.Magnitude > 0.1 then
					e.mira = plano.Unit
				end
				Enemigos.colocar(e, nil)
				if ahora - e.ultimoGolpe > 1.5 then
					e.ultimoGolpe = ahora
					Jugadores.danar(objetivo, cfg.DanoMordida, e.pos)
				end
			end
		end
		if ahora >= e.estadoHasta then
			local azar = math.random()
			if azar < 0.25 and ahora >= e.siguienteAtaque and escoltaViva() < cfg.EscoltaMax - 1 then
				e.siguienteAtaque = ahora + 20 -- llama refuerzos como mucho cada 20 s
				cambiar(e, "llama", 1.0, "📣")
			elseif azar < 0.5 then
				cambiar(e, "apuntaAcido", 0.9, "❗")
			else
				cambiar(e, "apunta", cfg.Apuntar, "❗")
			end
		end
	elseif estado == "apunta" then
		local _, r = Grandes.masCercano(e.pos, cfg.RadioCorrea + 15)
		if r then
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			if plano.Magnitude > 0.1 then
				e.mira = plano.Unit
			end
		end
		Enemigos.colocar(e, CFrame.new((math.random() - 0.5) * 0.6, 0, 0))
		if ahora >= e.estadoHasta then
			table.clear(e.golpeados)
			cambiar(e, "carga", cfg.DuracionCarga, nil)
		end
	elseif estado == "carga" then
		moverEnTerritorio(e, e.pos + e.mira * 20, cfg.VelocidadCarga, dt)
		for _, j in Grandes.jugadoresCerca(e.pos, e.radio + 3) do
			if not e.golpeados[j] then
				e.golpeados[j] = true
				Jugadores.danar(j, cfg.DanoCarga, e.pos - e.mira * 4)
			end
		end
		if ahora >= e.estadoHasta then
			cambiar(e, "aturdida", cfg.Aturdida, "💫")
		end
	elseif estado == "aturdida" then
		Enemigos.colocar(e, CFrame.Angles(0, 0, math.sin(ahora * 7) * math.rad(15)))
		if ahora >= e.estadoHasta then
			cambiar(e, "persigue", 2.5, nil)
		end
	elseif estado == "apuntaAcido" then
		Enemigos.colocar(e, CFrame.Angles(math.rad(-20), 0, 0))
		if ahora >= e.estadoHasta then
			-- tres escupitajos: al objetivo y a los lados
			for _, j in Grandes.jugadoresCerca(e.pos, cfg.RadioCorrea + 15) do
				local r = Enemigos.personajeVivo(j)
				if r then
					local suelo = r.Position - Vector3.new(0, 3, 0)
					for _, desvio in { Vector3.zero, Vector3.new(9, 0, 0), Vector3.new(-6, 0, 8) } do
						Enemigos.disparar(e.pos + Vector3.new(0, 5, 0), suelo + desvio, 40, Color3.fromRGB(150, 220, 60), 2, function(impacto)
							Grandes.charco(impacto, cfg.RadioCharco, cfg.DanoAcido, cfg.Charco)
						end)
					end
				end
			end
			cambiar(e, "persigue", 2.5, nil)
		end
	elseif estado == "llama" then
		Enemigos.colocar(e, CFrame.Angles(math.rad(-25), 0, 0))
		if ahora >= e.estadoHasta then
			llamarSoldados(e, 2)
			cambiar(e, "persigue", 2.0, nil)
		end
	end
end

local function multiplicador(e: Enemigo, _atacante: Player?): number
	return if e.estado == "aturdida" then cfg.MultiplicadorAturdida else cfg.MultiplicadorNormal
end

local crear: () -> ()

local function alMorir(e: Enemigo)
	peleando = false
	for _, s in escolta do
		if s.vivo then
			Enemigos.quitar(s)
		end
	end
	table.clear(escolta)
	Grandes.premiar(e, Grandes.jugadoresCerca(e.pos, 90), cfg.PremioBotones, "Mandibula", "a la Capitana Hormiga")
	task.delay(cfg.Reaparece, crear)
end

crear = function()
	local m, raiz = Enemigos.modeloHormiga("CapitanaHormiga", Color3.fromRGB(150, 30, 20), ESCALA)
	local info: Config.InfoEnemigo = {
		Vida = cfg.VidaBase,
		Dano = cfg.DanoMordida,
		EsperaGolpe = 1.5,
		Velocidad = cfg.Velocidad,
		RadioAlerta = 0,
		RadioCorrea = cfg.RadioCorrea,
		Reaparece = cfg.Reaparece,
		ProbMigaja = 1,
		Radio = 5,
	}
	local e = Enemigos.nuevo("Capitana", info, m, raiz, 1.5 * ESCALA, nido)
	e.reaparece = false
	e.zona = enTerritorio
	e.multiplicador = multiplicador
	e.actualizarPropio = actualizar
	e.alMorir = alMorir
	e.alDanar = function(jefe: Enemigo)
		Grandes.publicar(jefe, NOMBRE, true)
	end
	reiniciar(e)
end

function Subjefes.iniciar(mapa: Mapa.Datos)
	nido = mapa.hormiguero
	crear()
end

return Subjefes
