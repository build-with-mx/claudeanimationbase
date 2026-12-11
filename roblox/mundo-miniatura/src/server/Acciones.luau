--!strict
-- Lo que el jugador pide al servidor: atacar (o usar vendas) y fabricar.
-- Todo se valida aquí: tipo de dato, receta existente, nivel, materiales y frecuencia.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Jugadores = require(script.Parent.Jugadores)
local Enemigos = require(script.Parent.Enemigos)
local Escondites = require(script.Parent.Escondites)
local Mapa = require(script.Parent.Mapa)

local Acciones = {}

local function herramientaEnMano(jugador: Player): Tool?
	local personaje = jugador.Character
	return if personaje then personaje:FindFirstChildOfClass("Tool") else nil
end

local function atacar(jugador: Player)
	local e = Jugadores.estado(jugador)
	local tool = herramientaEnMano(jugador)
	local raiz = Jugadores.raiz(jugador)
	if not e or not tool or not raiz then
		return
	end
	local id = tool:GetAttribute("Receta")
	local receta = if type(id) == "string" then Config.receta(id) else nil
	if not receta then
		return
	end

	if receta.tipo == "curacion" then
		if Jugadores.permitir(e, "Vendas", 1) and Jugadores.usarVenda(jugador, receta.cura or 0) then
			Jugadores.aviso(jugador, "🩹 +" .. (receta.cura or 0) .. " vida", "bien")
		end
		return
	end
	if receta.tipo ~= "arma" or not e.partida.objetos[receta.id] then
		return
	end
	if e.bloqueando then
		return -- no se ataca mientras se bloquea
	end
	if not Jugadores.permitir(e, "Atacar", receta.espera or 0.5) then
		return
	end

	-- animación de tajo por defecto de Roblox
	local anim = Instance.new("StringValue")
	anim.Name = "toolanim"
	anim.Value = "Slash"
	anim.Parent = tool

	-- golpe: enemigos cerca y más o menos enfrente (cono amplio, como "mira automática")
	local alcance = receta.alcance or 8
	local frente = Vector3.new(raiz.CFrame.LookVector.X, 0, raiz.CFrame.LookVector.Z).Unit
	for _, enemigo in table.clone(Enemigos.vivos()) do
		local hacia = enemigo.pos - raiz.Position
		local plano = Vector3.new(hacia.X, 0, hacia.Z)
		local d = plano.Magnitude
		local llega = alcance + enemigo.radio - 2
		if d <= llega and math.abs(hacia.Y) < 8 + enemigo.radio and (d < 3 + enemigo.radio or plano.Unit:Dot(frente) > 0.1) then
			local empuje = (if d > 0.01 then plano.Unit else frente) * (receta.empuje or 20)
			Enemigos.danar(enemigo, jugador, (receta.dano or 10) * Jugadores.multiplicadorDano(jugador), empuje)
		end
	end
end

local function fabricar(jugador: Player, id: unknown)
	local e = Jugadores.estado(jugador)
	if not e or type(id) ~= "string" or #id > 30 then
		return
	end
	if not Jugadores.permitir(e, "Fabricar", 0.3) then
		return
	end
	local receta = Config.receta(id)
	if not receta then
		return
	end
	if e.partida.nivel < receta.nivel then
		Jugadores.aviso(jugador, "🔒 Necesitas nivel " .. receta.nivel, "mal")
		return
	end
	if (receta.tipo == "arma" or receta.tipo == "equipo") and e.partida.objetos[receta.id] then
		Jugadores.aviso(jugador, "Ya tienes " .. receta.nombre, "mal")
		return
	end
	if not Jugadores.tieneCosto(e, receta.costo) then
		Jugadores.aviso(jugador, "Te faltan materiales", "mal")
		return
	end

	if receta.tipo == "escondite" then
		local personaje = jugador.Character
		local h = if personaje then personaje:FindFirstChildOfClass("Humanoid") else nil
		if not personaje or not h or h.Health <= 0 then
			return
		end
		if os.clock() - e.ultimoGolpe < Config.Escondites.SinPeleaSegundos then
			Jugadores.aviso(jugador, "No puedes construir en medio de una pelea", "mal")
			return
		end
		local pos, motivo = Escondites.lugarValido(personaje, Acciones.mapa.carpeta)
		if not pos then
			Jugadores.aviso(jugador, motivo or "Aquí no se puede", "mal")
			return
		end
		Jugadores.pagar(e, receta.costo)
		Jugadores.agregarEscondite(jugador, pos)
		Jugadores.aviso(jugador, "🪺 ¡Nido construido! Aquí reaparecerás y descansarás", "bien")
		Jugadores.darExp(jugador, Config.Exp.Fabricar)
		Jugadores.completarMision(jugador, "nido")
		return
	end

	Jugadores.pagar(e, receta.costo)
	Jugadores.darObjeto(jugador, receta.id)
	if receta.tipo == "arma" then
		-- el arma nueva queda en la mano, lista para usarse
		local personaje = jugador.Character
		local h = if personaje then personaje:FindFirstChildOfClass("Humanoid") else nil
		local mochila = jugador:FindFirstChildOfClass("Backpack")
		local tool = if mochila then mochila:FindFirstChild(receta.id) else nil
		if h and tool and tool:IsA("Tool") then
			h:EquipTool(tool)
		end
	end
	Jugadores.darExp(jugador, Config.Exp.Fabricar)
	Jugadores.aviso(jugador, receta.icono .. " ¡" .. receta.nombre .. "!", "bien")
	if receta.id == "Espada" then
		Jugadores.completarMision(jugador, "espada")
	end
end

Acciones.mapa = (nil :: any) :: Mapa.Datos

function Acciones.iniciar(mapa: Mapa.Datos)
	Acciones.mapa = mapa
	Remotos.Atacar.OnServerEvent:Connect(atacar)
	Remotos.Fabricar.OnServerEvent:Connect(fabricar)
end

return Acciones
