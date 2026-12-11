--!strict
-- Rey Ácaro, jefe de la Sala. Vive en su castillo de pelusa junto a la estantería.
--   1. Se hace bola (❗) y rueda hacia ti: la bola no recibe daño ("¡Rebota!").
--   2. Si choca contra un muro queda 💫 MAREADO: ese es el momento de pegarle.
--   3. Levanta una nube de polvo que tapa la vista… y rueda desde dentro.
--   4. Llama a ácaros saltarines.
-- Con menos de la mitad de vida se enfurece: rueda más rápido y se marea menos.
-- Gana vida según cuántos pelean. Todos los que ayudan reciben la Lente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Jugadores = require(script.Parent.Jugadores)
local Enemigos = require(script.Parent.Enemigos)
local Mapa = require(script.Parent.Mapa)

type Enemigo = Enemigos.Enemigo

local Jefe = {}

local cfg = Config.Rey
local RADIO_BOLA = 6.5
local arena: Mapa.Arena

local efectos = Instance.new("Folder")
efectos.Name = "EfectosJefe"
efectos.Parent = workspace

-- estado propio del jefe (hay uno solo)
local partesCuerpo: { BasePart } = {}
local partesBola: { BasePart } = {}
local direccionBola = Vector3.new(0, 0, 1)
local giro = 0
local golpeadosEnBola: { [Player]: boolean } = {}
local esbirros: { Enemigo } = {}
local peleando = false
local sinJugadoresDesde = 0
local jugadoresMax = 0

local function enArena(p: Vector3): boolean
	return p.X > arena.minimo.X and p.X < arena.maximo.X and p.Z > arena.minimo.Z and p.Z < arena.maximo.Z and p.Y < arena.maximo.Y
end

local function jugadoresEnArena(): { Player }
	local salida = {}
	for _, j in Players:GetPlayers() do
		local r = Enemigos.personajeVivo(j)
		if r and enArena(r.Position) then
			table.insert(salida, j)
		end
	end
	return salida
end

local function masCercano(e: Enemigo): BasePart?
	local mejor, mejorDist = nil :: BasePart?, math.huge
	for _, j in jugadoresEnArena() do
		local r = Enemigos.personajeVivo(j)
		if r then
			local d = (r.Position - e.pos).Magnitude
			if d < mejorDist then
				mejor, mejorDist = r, d
			end
		end
	end
	return mejor
end

local function modoBola(bola: boolean)
	for _, p in partesCuerpo do
		p.Transparency = if bola then 1 else 0
	end
	for _, p in partesBola do
		p.Transparency = if bola then 0 else 1
	end
end

local function modelo(): (Model, BasePart)
	local piel = Color3.fromRGB(215, 190, 150)
	local oro = Color3.fromRGB(240, 200, 60)
	return Enemigos.armarModelo("ReyAcaro", Vector3.new(10, 10, 10), function(m)
		local function cuerpo(nombre: string, tam: Vector3, color: Color3, forma: Enum.PartType?, off: CFrame)
			local p = Enemigos.pieza(m, nombre, tam, color, forma)
			table.insert(partesCuerpo, p)
			return { p = p, off = off }
		end
		local piezas = {
			cuerpo("Cuerpo", Vector3.new(11, 11, 11), piel, Enum.PartType.Ball, CFrame.new(0, 0, 0.5)),
			cuerpo("Cabeza", Vector3.new(6, 6, 6), piel, Enum.PartType.Ball, CFrame.new(0, 0.5, -5)),
			cuerpo("Boca", Vector3.new(2.6, 2.6, 2.6), Color3.fromRGB(140, 70, 60), Enum.PartType.Ball, CFrame.new(0, -0.6, -7.4)),
			cuerpo("Corona", Vector3.new(2.5, 5, 5), oro, Enum.PartType.Cylinder, CFrame.new(0, 6.4, 0) * CFrame.Angles(0, 0, math.rad(90))),
		}
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			table.insert(piezas, cuerpo("Pico", Vector3.new(0.8, 2.2, 0.8), oro, nil, CFrame.new(math.cos(a) * 2, 8.5, math.sin(a) * 2)))
		end
		for _, lado in { -1, 1 } do
			table.insert(piezas, cuerpo("Ojo", Vector3.new(1.3, 1.3, 1.3), Color3.fromRGB(220, 40, 40), Enum.PartType.Ball, CFrame.new(lado * 1.4, 2, -7.2)))
			for i = 1, 4 do
				local z = (i - 2.5) * 2.4
				table.insert(piezas, cuerpo("Pata", Vector3.new(7, 0.8, 0.8), piel, nil, CFrame.new(lado * 6.5, -3.5, z) * CFrame.Angles(0, 0, lado * math.rad(-30))))
			end
		end
		-- la bola (invisible hasta que rueda), con bandas para que se note el giro
		local function bola(nombre: string, tam: Vector3, color: Color3, forma: Enum.PartType?, off: CFrame)
			local p = Enemigos.pieza(m, nombre, tam, color, forma)
			p.Transparency = 1
			table.insert(partesBola, p)
			table.insert(piezas, { p = p, off = off })
		end
		bola("Bola", Vector3.new(RADIO_BOLA * 2, RADIO_BOLA * 2, RADIO_BOLA * 2), piel, Enum.PartType.Ball, CFrame.new())
		bola("Banda", Vector3.new(1.2, RADIO_BOLA * 2 + 0.3, RADIO_BOLA * 2 + 0.3), Color3.fromRGB(170, 140, 100), Enum.PartType.Cylinder, CFrame.new())
		bola("Banda", Vector3.new(1.2, RADIO_BOLA * 2 + 0.3, RADIO_BOLA * 2 + 0.3), oro, Enum.PartType.Cylinder, CFrame.Angles(0, math.rad(90), 0))
		return piezas
	end)
end

local function publicar(e: Enemigo)
	e.modelo:SetAttribute("Nombre", if e.vida < e.vidaMax / 2 then "👑 Rey Ácaro 😡 ¡FURIOSO!" else "👑 Rey Ácaro")
	e.modelo:SetAttribute("Vida", math.max(0, math.floor(e.vida)))
	e.modelo:SetAttribute("VidaMax", e.vidaMax)
	e.modelo:SetAttribute("Peleando", peleando)
	e.modelo:SetAttribute("Estado", e.estado)
end

local function cambiar(e: Enemigo, estado: string, duracion: number, cartel: string?)
	e.estado = estado
	e.estadoHasta = os.clock() + duracion
	Enemigos.cartel(e, cartel)
	publicar(e)
end

local function furioso(e: Enemigo): boolean
	return e.vida < e.vidaMax / 2
end

local function limpiarEsbirros()
	for _, s in esbirros do
		if s.vivo then
			Enemigos.quitar(s)
		end
	end
	table.clear(esbirros)
end

local function nubeDePolvo(centro: Vector3)
	local azar = Random.new()
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2
		local d = if i == 1 then 0 else azar:NextNumber(10, cfg.RadioPolvo - 10)
		local tam = azar:NextNumber(24, 34)
		local p = Instance.new("Part")
		p.Name = "NubePolvo"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(tam, tam, tam)
		p.Position = centro + Vector3.new(math.cos(a) * d, tam * 0.3, math.sin(a) * d)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Color = Color3.fromRGB(170, 160, 150)
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 0.25
		p:SetAttribute("Radio", cfg.RadioPolvo)
		p.Parent = efectos
		task.delay(cfg.Polvo, function()
			p:Destroy()
		end)
	end
end

local function elegirAtaque(e: Enemigo)
	local vivos = 0
	for _, s in esbirros do
		if s.vivo then
			vivos += 1
		end
	end
	local azar = math.random()
	if vivos < 2 and azar < 0.22 then
		cambiar(e, "llamar", 1.2, "📣")
	elseif azar < 0.45 then
		cambiar(e, "polvo", 1.0, "❗")
	else
		modoBola(true)
		cambiar(e, "preparaBola", cfg.PreparaBola, "❗")
	end
end

local function empezarPelea(e: Enemigo, cuantos: number)
	peleando = true
	jugadoresMax = cuantos
	e.vidaMax = cfg.VidaBase + cfg.VidaPorJugadorExtra * (cuantos - 1)
	e.vida = e.vidaMax
	e.atacantes = {}
	cambiar(e, "persigue", 1.5, nil)
	for _, j in jugadoresEnArena() do
		Jugadores.aviso(j, "👑 ¡El Rey Ácaro despierta! Esquiva (Q / 🌀) su bola", "mal")
	end
end

local function reiniciar(e: Enemigo)
	peleando = false
	modoBola(false)
	limpiarEsbirros()
	e.vidaMax = cfg.VidaBase
	e.vida = e.vidaMax
	e.atacantes = {}
	e.pos = arena.centro
	e.mira = Vector3.new(0, 0, 1)
	cambiar(e, "espera", 0, nil)
	Enemigos.colocar(e, nil)
end

-- Mueve al jefe sin salir del castillo. Devuelve true si chocó contra un muro.
local function moverDentro(e: Enemigo, paso: Vector3): boolean
	local nueva = e.pos + Vector3.new(paso.X, 0, paso.Z)
	local margen = RADIO_BOLA + 0.5
	local x = math.clamp(nueva.X, arena.minimo.X + margen, arena.maximo.X - margen)
	local z = math.clamp(nueva.Z, arena.minimo.Z + margen, arena.maximo.Z - margen)
	e.pos = Vector3.new(x, arena.centro.Y, z)
	return x ~= nueva.X or z ~= nueva.Z
end

local function actualizar(e: Enemigo, dt: number, ahora: number)
	local presentes = jugadoresEnArena()

	if not peleando then
		Enemigos.colocar(e, CFrame.new(0, math.sin(ahora * 2) * 0.3, 0)) -- respira dormido
		if #presentes > 0 then
			empezarPelea(e, #presentes)
		end
		return
	end

	-- si todos salen o caen, el rey se recupera
	if #presentes == 0 then
		if sinJugadoresDesde == 0 then
			sinJugadoresDesde = ahora
		elseif ahora - sinJugadoresDesde > 8 then
			sinJugadoresDesde = 0
			reiniciar(e)
			return
		end
	else
		sinJugadoresDesde = 0
		if #presentes > jugadoresMax then
			-- llegó ayuda: el rey se hace más fuerte
			local extra = cfg.VidaPorJugadorExtra * (#presentes - jugadoresMax)
			jugadoresMax = #presentes
			e.vidaMax += extra
			e.vida += extra
			publicar(e)
		end
	end

	local estado = e.estado
	if estado == "persigue" then
		local r = masCercano(e)
		if r then
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			if plano.Magnitude > 0.1 then
				e.mira = plano.Unit
			end
			if plano.Magnitude > RADIO_BOLA + 3 then
				moverDentro(e, e.mira * cfg.VelocidadCaminar * dt)
			elseif ahora - e.ultimoGolpe > 1 then
				e.ultimoGolpe = ahora
				for _, j in presentes do
					local rj = Enemigos.personajeVivo(j)
					if rj and (rj.Position - e.pos).Magnitude < RADIO_BOLA + 5 then
						Jugadores.danar(j, cfg.DanoContacto, e.pos)
					end
				end
			end
		end
		Enemigos.colocar(e, nil)
		if ahora >= e.estadoHasta then
			elegirAtaque(e)
		end
	elseif estado == "preparaBola" then
		local r = masCercano(e)
		if r then
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			if plano.Magnitude > 0.1 then
				e.mira = plano.Unit
			end
		end
		-- tiembla antes de salir rodando
		Enemigos.colocar(e, CFrame.new((math.random() - 0.5) * 0.8, 0, (math.random() - 0.5) * 0.8))
		if ahora >= e.estadoHasta then
			direccionBola = e.mira
			table.clear(golpeadosEnBola)
			cambiar(e, "bola", 4, nil)
		end
	elseif estado == "bola" then
		local velocidad = if furioso(e) then cfg.VelocidadBolaFurioso else cfg.VelocidadBola
		local choco = moverDentro(e, direccionBola * velocidad * dt)
		giro += velocidad * dt / RADIO_BOLA
		e.mira = direccionBola
		Enemigos.colocar(e, CFrame.Angles(-giro, 0, 0))
		for _, j in presentes do
			local rj = Enemigos.personajeVivo(j)
			if rj and not golpeadosEnBola[j] then
				local plano = Vector3.new(rj.Position.X - e.pos.X, 0, rj.Position.Z - e.pos.Z)
				if plano.Magnitude < RADIO_BOLA + 2 then
					golpeadosEnBola[j] = true
					Jugadores.danar(j, cfg.DanoBola, e.pos - direccionBola * 5)
				end
			end
		end
		if choco then
			modoBola(false)
			Remotos.Golpe:FireAllClients(e.pos + Vector3.new(0, 8, 0), "¡PUM!")
			cambiar(e, "mareado", if furioso(e) then cfg.MareadoFurioso else cfg.Mareado, "💫 ¡MAREADO!")
		elseif ahora >= e.estadoHasta then
			modoBola(false)
			cambiar(e, "persigue", 1.5, nil)
		end
	elseif estado == "mareado" then
		Enemigos.colocar(e, CFrame.Angles(0, 0, math.sin(ahora * 6) * math.rad(20)))
		if ahora >= e.estadoHasta then
			cambiar(e, "persigue", if furioso(e) then 1.0 else 2.0, nil)
		end
	elseif estado == "polvo" then
		-- pisotones antes de levantar el polvo
		Enemigos.colocar(e, CFrame.new(0, math.abs(math.sin(ahora * 12)) * 1.5, 0))
		if ahora >= e.estadoHasta then
			nubeDePolvo(e.pos)
			modoBola(true)
			cambiar(e, "preparaBola", cfg.PreparaBola + 0.6, nil) -- desde el polvo no se ve el aviso
		end
	elseif estado == "llamar" then
		Enemigos.colocar(e, CFrame.Angles(math.rad(-15), 0, 0))
		if ahora >= e.estadoHasta then
			local vivos = 0
			for i = #esbirros, 1, -1 do
				if esbirros[i].vivo then
					vivos += 1
				else
					table.remove(esbirros, i)
				end
			end
			for _ = 1, math.min(3, cfg.EsbirrosMax - vivos) do
				local punto = Vector3.new(
					math.random(math.floor(arena.minimo.X) + 8, math.floor(arena.maximo.X) - 8),
					arena.centro.Y,
					math.random(math.floor(arena.minimo.Z) + 8, math.floor(arena.maximo.Z) - 8)
				)
				local s = Enemigos.crear("Acaro", punto, { reaparece = false, zona = enArena })
				if s then
					table.insert(esbirros, s)
				end
			end
			cambiar(e, "persigue", 2.0, nil)
		end
	end
end

local function multiplicador(e: Enemigo): number
	if e.estado == "bola" or e.estado == "preparaBola" then
		return 0
	elseif e.estado == "mareado" then
		return cfg.MultiplicadorMareado
	end
	return cfg.MultiplicadorNormal
end

local crear: () -> ()

local function alMorir(e: Enemigo)
	peleando = false
	limpiarEsbirros()
	for _, p in efectos:GetChildren() do
		p:Destroy()
	end
	-- premio para todos los que ayudaron: los que le pegaron y los que siguen en el castillo
	local premiados: { [Player]: boolean } = {}
	for j in e.atacantes do
		premiados[j] = true
	end
	for _, j in jugadoresEnArena() do
		premiados[j] = true
	end
	for j in premiados do
		local est = Jugadores.estado(j)
		if est and j.Parent then
			Jugadores.darMaterial(j, "Botones", cfg.PremioBotones)
			if not est.partida.objetos.Lente then
				Jugadores.darObjeto(j, "Lente")
				Jugadores.aviso(j, "🔍 ¡Conseguiste la LENTE! Pieza 1 de 8 del rayo encogedor", "nivel")
			else
				Jugadores.aviso(j, "👑 ¡Venciste otra vez al Rey Ácaro! +" .. cfg.PremioBotones .. " 🔘", "nivel")
			end
			Jugadores.completarMision(j, "rey")
		end
	end
	task.delay(cfg.Reaparece, crear)
end

crear = function()
	table.clear(partesCuerpo)
	table.clear(partesBola)
	local m, raiz = modelo()
	local info: Config.InfoEnemigo = {
		Vida = cfg.VidaBase,
		Dano = cfg.DanoContacto,
		EsperaGolpe = 1,
		Velocidad = cfg.VelocidadCaminar,
		RadioAlerta = 0,
		RadioCorrea = 0,
		Reaparece = cfg.Reaparece,
		ProbMigaja = 1,
		Radio = RADIO_BOLA,
	}
	local e = Enemigos.nuevo("Rey", info, m, raiz, RADIO_BOLA, arena.centro)
	e.reaparece = false
	e.zona = enArena
	e.multiplicador = multiplicador
	e.actualizarPropio = actualizar
	e.alMorir = alMorir
	e.alDanar = function(jefe: Enemigo)
		publicar(jefe)
	end
	reiniciar(e)
end

function Jefe.iniciar(mapa: Mapa.Datos)
	arena = mapa.arena
	crear()
end

return Jefe
