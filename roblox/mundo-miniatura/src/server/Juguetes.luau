--!strict
-- Juguetes que el rayo encogedor despertó en la Sala.
--   🪖 General Cuerda (jefe): soldadito de cuerda de lata. Por delante casi no le haces daño.
--      Marcha pisando, dispara corchos (❗) y barre con la bayoneta (❗🌀). Cada ataque le gasta
--      cuerda; sin cuerda se queda quieto (🔑) y ahí recibe muchísimo daño. Luego se da cuerda solo.
--   🚗 Carritos de cuerda: cruzan la sala a toda velocidad (❗ antes de arrancar). Si te pillan quedas atascado.
--   🌀 Trompo: gira y vaga por la alfombra; si lo tocas te marea y te atasca.
-- Los carritos y el trompo no se pueden vencer: hay que esquivarlos. Rodar (🌀) te suelta.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Jugadores = require(script.Parent.Jugadores)
local Enemigos = require(script.Parent.Enemigos)
local Grandes = require(script.Parent.Grandes)
local Mapa = require(script.Parent.Mapa)

type Enemigo = Enemigos.Enemigo

local Juguetes = {}

-- ===================== General Cuerda =====================
local cfg = Config.General
local NOMBRE = "🪖 General Cuerda"
local cuartel: Vector3
local participantes: { [Player]: boolean } = {}
local peleando = false
local solaDesde = 0
local cuerda = cfg.CuerdaMax
local giroLlave = 0
local partes: { llave: Part?, piernaI: Part?, piernaD: Part? } = {}

local OFF_LLAVE = CFrame.new(0, 2, 3.6)
local OFF_PIERNA_I = CFrame.new(-1.4, -4.5, 0)
local OFF_PIERNA_D = CFrame.new(1.4, -4.5, 0)

local function modeloGeneral(): (Model, BasePart)
	local rojo = Color3.fromRGB(200, 40, 40)
	local azul = Color3.fromRGB(40, 60, 140)
	local negro = Color3.fromRGB(25, 25, 30)
	local oro = Color3.fromRGB(230, 190, 60)
	local piel = Color3.fromRGB(240, 200, 170)
	return Enemigos.armarModelo("GeneralCuerda", Vector3.new(6, 16, 6), function(m)
		local p = Enemigos.pieza
		local piernaI = p(m, "Pierna", Vector3.new(2.2, 6, 2.4), azul, nil)
		local piernaD = p(m, "Pierna", Vector3.new(2.2, 6, 2.4), azul, nil)
		local llave = p(m, "Llave", Vector3.new(5, 3, 0.8), oro, nil)
		partes = { llave = llave, piernaI = piernaI, piernaD = piernaD }
		local cabeza = p(m, "Cabeza", Vector3.new(3.4, 3.4, 3.4), piel, Enum.PartType.Ball)
		local sombrero = p(m, "Sombrero", Vector3.new(3.6, 5, 3.6), negro, Enum.PartType.Cylinder)
		local piezas: { Enemigos.Pieza } = {
			{ p = piernaI, off = OFF_PIERNA_I },
			{ p = piernaD, off = OFF_PIERNA_D },
			{ p = llave, off = OFF_LLAVE },
			{ p = p(m, "Casaca", Vector3.new(5.4, 6, 4), rojo, nil), off = CFrame.new(0, 1.5, 0) },
			{ p = p(m, "Cinturon", Vector3.new(5.6, 1, 4.2), Color3.new(1, 1, 1), nil), off = CFrame.new(0, -1.2, 0) },
			{ p = p(m, "Hebilla", Vector3.new(1, 0.8, 0.3), oro, nil), off = CFrame.new(0, -1.2, -2.2) },
			{ p = cabeza, off = CFrame.new(0, 6, 0) },
			{ p = sombrero, off = CFrame.new(0, 9.4, 0) * CFrame.Angles(0, 0, math.rad(90)) },
			{ p = p(m, "Brazo", Vector3.new(1.4, 5, 1.6), rojo, nil), off = CFrame.new(-3.4, 1.4, 0) },
			{ p = p(m, "Brazo", Vector3.new(1.4, 5, 1.6), rojo, nil), off = CFrame.new(3.4, 1.4, -0.6) },
			-- fusil con bayoneta
			{ p = p(m, "Fusil", Vector3.new(0.8, 0.8, 9), Color3.fromRGB(110, 70, 40), nil), off = CFrame.new(3.6, 0.5, -3.5) },
			{ p = p(m, "Bayoneta", Vector3.new(0.3, 0.6, 3), Color3.fromRGB(200, 205, 215), nil), off = CFrame.new(3.6, 0.5, -9.4) },
			{ p = p(m, "EjeLlave", Vector3.new(0.6, 0.6, 1.6), oro, nil), off = CFrame.new(0, 2, 2.6) },
		}
		for _, lado in { -1, 1 } do
			table.insert(piezas, { p = p(m, "Ojo", Vector3.new(0.5, 0.5, 0.5), negro, Enum.PartType.Ball), off = CFrame.new(lado * 0.7, 6.3, -1.6) })
			table.insert(piezas, { p = p(m, "Mejilla", Vector3.new(0.7, 0.7, 0.2), Color3.fromRGB(240, 120, 120), Enum.PartType.Ball), off = CFrame.new(lado * 1.2, 5.6, -1.6) })
			table.insert(piezas, { p = p(m, "Charretera", Vector3.new(1.8, 0.6, 2), oro, nil), off = CFrame.new(lado * 3.1, 4.4, 0) })
		end
		return piezas
	end)
end

local function cambiar(e: Enemigo, estado: string, duracion: number, cartel: string?)
	e.estado = estado
	e.estadoHasta = os.clock() + duracion
	Enemigos.cartel(e, cartel)
end

-- Coloca el modelo y mueve las piernas (marcha) y la llave (gira según la cuerda).
local function colocarGeneral(e: Enemigo, paso: number, velocidadLlave: number, dt: number)
	Enemigos.colocar(e, nil)
	local centro = e.pos + Vector3.new(0, e.alto, 0)
	local base = CFrame.lookAt(centro, centro + e.mira)
	giroLlave += velocidadLlave * dt
	local llave, pi, pd = partes.llave, partes.piernaI, partes.piernaD
	if llave then
		llave.CFrame = base * OFF_LLAVE * CFrame.Angles(0, 0, giroLlave)
	end
	if pi and pd then
		pi.CFrame = base * OFF_PIERNA_I * CFrame.Angles(math.sin(paso) * 0.5, 0, 0)
		pd.CFrame = base * OFF_PIERNA_D * CFrame.Angles(-math.sin(paso) * 0.5, 0, 0)
	end
end

local function enCuartel(p: Vector3): boolean
	return Vector3.new(p.X - cuartel.X, 0, p.Z - cuartel.Z).Magnitude < cfg.RadioCorrea + 10
end

local function luchadores(): { Player }
	return Grandes.jugadoresCerca(cuartel, cfg.RadioCorrea + 15)
end

local function reiniciar(e: Enemigo)
	peleando = false
	table.clear(participantes)
	e.vidaMax = cfg.VidaBase
	e.vida = e.vidaMax
	e.atacantes = {}
	cuerda = cfg.CuerdaMax
	cambiar(e, "espera", 0, nil)
	Grandes.publicar(e, NOMBRE, false)
end

local function moverEnCuartel(e: Enemigo, destino: Vector3?, velocidad: number, dt: number)
	Enemigos.mover(e, destino, velocidad, dt)
	local plano = Vector3.new(e.pos.X - cuartel.X, 0, e.pos.Z - cuartel.Z)
	if plano.Magnitude > cfg.RadioCorrea then
		local borde = cuartel + plano.Unit * cfg.RadioCorrea
		e.pos = Vector3.new(borde.X, e.pos.Y, borde.Z)
	end
end

local function gastar(e: Enemigo, cuanto: number): boolean
	cuerda -= cuanto
	if cuerda <= 0 then
		cuerda = 0
		cambiar(e, "sincuerda", cfg.SinCuerda, "🔑 ¡Sin cuerda!")
		Remotos.Golpe:FireAllClients(e.pos + Vector3.new(0, 18, 0), "¡Ahora! ¡Pégale!")
		return true
	end
	return false
end

local function furioso(e: Enemigo): boolean
	return e.vida < e.vidaMax * 0.4
end

local function actualizarGeneral(e: Enemigo, dt: number, ahora: number)
	local cerca = luchadores()
	if not peleando then
		local lejos = Vector3.new(e.pos.X - cuartel.X, 0, e.pos.Z - cuartel.Z).Magnitude > 4
		moverEnCuartel(e, if lejos then cuartel else nil, 6, dt)
		colocarGeneral(e, if lejos then ahora * 6 else 0, 1.5, dt)
		if #cerca > 0 then
			peleando = true
			Grandes.sumarParticipantes(e, participantes, cerca, cfg.VidaPorJugadorExtra)
			for _, j in cerca do
				Jugadores.aviso(j, "🪖 ¡El General Cuerda despertó! Pégale por la espalda… o espera a que se le acabe la cuerda", "mal")
			end
			cambiar(e, "marcha", 2.5, nil)
		end
		Grandes.publicar(e, NOMBRE, peleando)
		return
	end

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
	local nombre = NOMBRE .. " · cuerda " .. math.floor(cuerda / cfg.CuerdaMax * 100 + 0.5) .. "%"
	Grandes.publicar(e, if furioso(e) then nombre .. " 😡" else nombre, true)

	local estado = e.estado
	if estado == "marcha" then
		local objetivo, r = Grandes.masCercano(e.pos, cfg.RadioCorrea + 15)
		if objetivo and r then
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			if plano.Magnitude > e.radio + 1 then
				moverEnCuartel(e, r.Position, cfg.Velocidad, dt)
			elseif plano.Magnitude > 0.1 then
				e.mira = plano.Unit
			end
			if plano.Magnitude < e.radio + 3 and ahora - e.ultimoGolpe > 1.2 then
				e.ultimoGolpe = ahora
				Jugadores.danar(objetivo, cfg.DanoPisoton, e.pos)
			end
		end
		colocarGeneral(e, ahora * 7, 3, dt)
		if gastar(e, cfg.GastoMarcha * dt) then
			return
		end
		if ahora >= e.estadoHasta and r then
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			if plano.Magnitude < cfg.RadioGiro + 2 and math.random() < 0.6 then
				cambiar(e, "apuntaGiro", 0.9, "❗🌀")
			else
				if plano.Magnitude > 0.1 then
					e.mira = plano.Unit
				end
				cambiar(e, "apuntaCorchos", 0.8, "❗")
			end
		end
	elseif estado == "apuntaCorchos" then
		colocarGeneral(e, 0, 3, dt)
		if ahora >= e.estadoHasta then
			-- abanico de corchos hacia donde estaba cada jugador cercano
			local n = if furioso(e) then 5 else 3
			for _, j in Grandes.jugadoresCerca(e.pos, cfg.RadioCorrea + 15) do
				local rj = Enemigos.personajeVivo(j)
				if rj then
					local suelo = rj.Position - Vector3.new(0, 2, 0)
					local hacia = Vector3.new(suelo.X - e.pos.X, 0, suelo.Z - e.pos.Z)
					local lado = if hacia.Magnitude > 0.1 then Vector3.new(-hacia.Unit.Z, 0, hacia.Unit.X) else Vector3.new(1, 0, 0)
					for i = 1, n do
						local desvio = lado * ((i - (n + 1) / 2) * 7)
						Enemigos.disparar(e.pos + Vector3.new(0, 9, 0) + e.mira * 8, suelo + desvio, cfg.VelocidadCorchos, Color3.fromRGB(205, 160, 110), 2.4, function(impacto)
							for _, k in Grandes.jugadoresCerca(impacto, 4.5) do
								Jugadores.danar(k, cfg.DanoCorcho, impacto)
							end
						end)
					end
				end
			end
			Remotos.Golpe:FireAllClients(e.pos + Vector3.new(0, 12, 0) + e.mira * 8, "¡POP!")
			if not gastar(e, cfg.GastoCorchos) then
				cambiar(e, "marcha", 2.2, nil)
			end
		end
	elseif estado == "apuntaGiro" then
		colocarGeneral(e, 0, 6, dt)
		if ahora >= e.estadoHasta then
			for _, j in Grandes.jugadoresCerca(e.pos, cfg.RadioGiro) do
				Jugadores.danar(j, cfg.DanoGiro, e.pos)
			end
			Grandes.marca(e.pos, cfg.RadioGiro, Color3.fromRGB(255, 240, 200), 0.5, 0.35)
			Remotos.Golpe:FireAllClients(e.pos + Vector3.new(0, 10, 0), "¡ZAS!")
			cambiar(e, "gira", 0.5, nil)
		end
	elseif estado == "gira" then
		e.mira = Vector3.new(math.cos(ahora * 14), 0, math.sin(ahora * 14))
		colocarGeneral(e, 0, 6, dt)
		if ahora >= e.estadoHasta and not gastar(e, cfg.GastoGiro) then
			cambiar(e, "marcha", 2.2, nil)
		end
	elseif estado == "sincuerda" then
		Enemigos.colocar(e, CFrame.Angles(math.rad(12), 0, 0))
		if ahora >= e.estadoHasta then
			cambiar(e, "dandoCuerda", cfg.DandoCuerda, "🔑🔄")
		end
	elseif estado == "dandoCuerda" then
		colocarGeneral(e, 0, 25, dt)
		if ahora >= e.estadoHasta then
			cuerda = cfg.CuerdaMax
			cambiar(e, "marcha", 2.0, nil)
		end
	else
		cambiar(e, "marcha", 2.0, nil)
	end
end

-- Lata por delante, llave por detrás; sin cuerda, todo le duele.
local function multiplicadorGeneral(e: Enemigo, atacante: Player?): number
	if e.estado == "sincuerda" then
		return cfg.MultiplicadorSinCuerda
	end
	local r = if atacante then Enemigos.personajeVivo(atacante) else nil
	if r then
		local hacia = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
		if hacia.Magnitude > 0.1 then
			local d = hacia.Unit:Dot(e.mira)
			if d < -0.3 then
				return cfg.MultiplicadorEspalda
			elseif d < 0.3 then
				return (cfg.MultiplicadorFrente + cfg.MultiplicadorEspalda) / 2
			end
		end
	end
	return cfg.MultiplicadorFrente
end

local crearGeneral: () -> ()

local function alMorirGeneral(e: Enemigo)
	peleando = false
	Grandes.premiar(e, Grandes.jugadoresCerca(e.pos, 100), cfg.PremioBotones, "LlaveCuerda", "al General Cuerda")
	task.delay(cfg.Reaparece, crearGeneral)
end

crearGeneral = function()
	local m, raiz = modeloGeneral()
	local info: Config.InfoEnemigo = {
		Vida = cfg.VidaBase,
		Dano = cfg.DanoPisoton,
		EsperaGolpe = 1.2,
		Velocidad = cfg.Velocidad,
		RadioAlerta = 0,
		RadioCorrea = cfg.RadioCorrea,
		Reaparece = cfg.Reaparece,
		ProbMigaja = 1,
		Radio = 4,
	}
	local e = Enemigos.nuevo("General", info, m, raiz, 7.5, cuartel)
	e.reaparece = false
	e.zona = enCuartel
	e.multiplicador = multiplicadorGeneral
	e.actualizarPropio = actualizarGeneral
	e.alMorir = alMorirGeneral
	reiniciar(e)
end

-- ===================== Juguetes que rondan =====================
local function sinDano(_e: Enemigo, _a: Player?): number
	return 0
end

local function infoJuguete(radio: number): Config.InfoEnemigo
	return {
		Vida = 1,
		Dano = 0,
		EsperaGolpe = 1,
		Velocidad = 0,
		RadioAlerta = 0,
		RadioCorrea = 1000,
		Reaparece = 0,
		ProbMigaja = 0,
		Radio = radio,
	}
end

-- Atrapa a los jugadores que toque (en el suelo, cerca). `golpeados` evita repetir.
local function atrapar(e: Enemigo, dano: number, segundos: number, golpeados: { [Player]: boolean }, texto: string)
	for _, j in Grandes.jugadoresCerca(e.pos, e.radio + 2.5) do
		local r = Enemigos.personajeVivo(j)
		if r and not golpeados[j] and r.Position.Y - e.pos.Y < 6 then
			golpeados[j] = true
			Jugadores.danar(j, dano, e.pos)
			if Jugadores.atascar(j, segundos) then
				Remotos.Golpe:FireAllClients(r.Position + Vector3.new(0, 4, 0), texto)
			end
		end
	end
end

local rutasCarrito = {
	Vector3.new(-220, 1, -190),
	Vector3.new(-140, 1, 0),
	Vector3.new(-60, 1, 160),
	Vector3.new(100, 1, 190),
	Vector3.new(20, 1, 330),
	Vector3.new(-180, 1, 360),
	Vector3.new(140, 1, 90),
	Vector3.new(120, 1, -150),
	Vector3.new(-230, 1, 110),
}

local function modeloCarrito(color: Color3): (Model, BasePart)
	return Enemigos.armarModelo("CarritoCuerda", Vector3.new(6, 3, 9), function(m)
		local p = Enemigos.pieza
		local piezas: { Enemigos.Pieza } = {
			{ p = p(m, "Chasis", Vector3.new(6, 2.2, 9), color, nil), off = CFrame.new(0, 0.4, 0) },
			{ p = p(m, "Cabina", Vector3.new(4.6, 2, 4), Color3.fromRGB(170, 220, 255), nil), off = CFrame.new(0, 2.4, 0.8) },
			{ p = p(m, "LlaveCarrito", Vector3.new(3, 2, 0.4), Color3.fromRGB(230, 190, 60), nil), off = CFrame.new(0, 2.2, 4.8) },
		}
		for _, x in { -3, 3 } do
			for _, z in { -3, 3 } do
				table.insert(piezas, { p = p(m, "Rueda", Vector3.new(1, 2.6, 2.6), Color3.fromRGB(30, 30, 30), Enum.PartType.Cylinder), off = CFrame.new(x, -0.6, z) })
			end
		end
		for _, x in { -1.8, 1.8 } do
			table.insert(piezas, { p = p(m, "Faro", Vector3.new(1, 0.8, 0.3), Color3.fromRGB(255, 250, 200), nil), off = CFrame.new(x, 0.6, -4.6) })
		end
		return piezas
	end)
end

local function crearCarrito(color: Color3, inicio: Vector3)
	local m, raiz = modeloCarrito(color)
	local e = Enemigos.nuevo("Carrito", infoJuguete(Config.Juguetes.Carrito.Radio), m, raiz, 2, inicio)
	e.reaparece = false
	e.multiplicador = sinDano
	local c = Config.Juguetes.Carrito
	local destino = inicio
	local atascadoDesde = 0
	local ultimaPos = inicio
	e.estado = "pausa"
	e.estadoHasta = os.clock() + math.random() * c.Pausa
	e.actualizarPropio = function(yo: Enemigo, dt: number, ahora: number)
		if yo.estado == "pausa" then
			Enemigos.colocar(yo, nil)
			if ahora >= yo.estadoHasta then
				-- elige otra punta de la sala y avisa antes de arrancar
				local nuevo = rutasCarrito[math.random(1, #rutasCarrito)]
				if (nuevo - yo.pos).Magnitude > 60 then
					destino = nuevo
					local plano = Vector3.new(destino.X - yo.pos.X, 0, destino.Z - yo.pos.Z)
					yo.mira = plano.Unit
					cambiar(yo, "arranca", 0.9, "❗")
				end
			end
		elseif yo.estado == "arranca" then
			Enemigos.colocar(yo, CFrame.new((math.random() - 0.5) * 0.5, 0, 0))
			if ahora >= yo.estadoHasta then
				table.clear(yo.golpeados)
				atascadoDesde = ahora
				ultimaPos = yo.pos
				cambiar(yo, "corre", 30, nil)
			end
		elseif yo.estado == "corre" then
			Enemigos.mover(yo, destino, c.Velocidad, dt)
			atrapar(yo, c.Dano, c.Atasca, yo.golpeados, "🔩 ¡Atascado!")
			-- se queda frenado contra un mueble: da la vuelta
			if (yo.pos - ultimaPos).Magnitude > 2 then
				ultimaPos = yo.pos
				atascadoDesde = ahora
			end
			local llego = Vector3.new(destino.X - yo.pos.X, 0, destino.Z - yo.pos.Z).Magnitude < 4
			if llego or ahora - atascadoDesde > 0.8 or ahora >= yo.estadoHasta then
				cambiar(yo, "pausa", c.Pausa, nil)
			end
		else
			cambiar(yo, "pausa", c.Pausa, nil)
		end
	end
end

local function crearTrompo(inicio: Vector3)
	local m, raiz = Enemigos.armarModelo("Trompo", Vector3.new(7, 7, 7), function(m)
		local p = Enemigos.pieza
		local cuerpo = p(m, "Cuerpo", Vector3.new(8, 8, 8), Color3.fromRGB(240, 120, 40), Enum.PartType.Ball)
		local franja = p(m, "Franja", Vector3.new(1.2, 8.6, 8.6), Color3.fromRGB(60, 120, 220), Enum.PartType.Cylinder)
		local franja2 = p(m, "Franja", Vector3.new(8.6, 1.2, 8.6), Color3.fromRGB(250, 220, 70), nil)
		local punta = p(m, "Punta", Vector3.new(1.4, 3, 1.4), Color3.fromRGB(80, 80, 90), nil)
		local mango = p(m, "Mango", Vector3.new(1.2, 3, 1.2), Color3.fromRGB(200, 40, 40), nil)
		return {
			{ p = cuerpo, off = CFrame.new() },
			{ p = franja, off = CFrame.Angles(0, 0, math.rad(90)) },
			{ p = franja2, off = CFrame.new(0, 0, 0) },
			{ p = punta, off = CFrame.new(0, -4.5, 0) },
			{ p = mango, off = CFrame.new(0, 5, 0) },
		}
	end)
	local c = Config.Juguetes.Trompo
	local e = Enemigos.nuevo("Trompo", infoJuguete(c.Radio), m, raiz, 5.5, inicio)
	e.reaparece = false
	e.multiplicador = sinDano
	local giro = 0
	local rumbo = math.random() * math.pi * 2
	local golpeados: { [Player]: number } = {}
	e.actualizarPropio = function(yo: Enemigo, dt: number, ahora: number)
		-- vaga en curvas por la alfombra y vuelve si se aleja de su casa
		rumbo += (math.noise(ahora * 0.3, inicio.X) * 2.5) * dt
		local haciaCasa = Vector3.new(inicio.X - yo.pos.X, 0, inicio.Z - yo.pos.Z)
		if haciaCasa.Magnitude > 90 then
			rumbo = math.atan2(haciaCasa.Z, haciaCasa.X)
		end
		local antes = yo.pos
		Enemigos.mover(yo, yo.pos + Vector3.new(math.cos(rumbo), 0, math.sin(rumbo)) * 10, c.Velocidad, dt)
		if (yo.pos - antes).Magnitude < c.Velocidad * dt * 0.3 then
			rumbo += math.pi * 0.7 -- chocó: rebota
		end
		giro += dt * 20
		yo.mira = Vector3.new(math.cos(giro), 0, math.sin(giro))
		Enemigos.colocar(yo, CFrame.Angles(math.sin(ahora * 3) * 0.12, 0, math.cos(ahora * 2.3) * 0.12))
		local tocados: { [Player]: boolean } = {}
		for j, cuando in golpeados do
			if ahora - cuando < 2.5 then
				tocados[j] = true
			end
		end
		local antesDe = {}
		for j in tocados do
			antesDe[j] = true
		end
		atrapar(yo, c.Dano, c.Atasca, tocados, "💫 ¡Mareado!")
		for j in tocados do
			if not antesDe[j] then
				golpeados[j] = ahora
			end
		end
	end
end

function Juguetes.iniciar(mapa: Mapa.Datos)
	cuartel = mapa.cuartelGeneral
	crearGeneral()
	crearCarrito(Color3.fromRGB(60, 160, 230), Vector3.new(-140, 1, 0))
	crearCarrito(Color3.fromRGB(240, 200, 50), Vector3.new(100, 1, 190))
	crearTrompo(Vector3.new(0, 1, 100))
end

return Juguetes
