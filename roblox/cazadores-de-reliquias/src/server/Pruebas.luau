--!strict
-- Ayudas para probar el juego sin jugar horas: darte cualquier reliquia, viajar, llenar la bolsa, ver cada muerte…
-- Sólo existen dentro de Roblox Studio: en el juego publicado su canal ni siquiera se crea (ver Remotos.Probar).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Combate = require(script.Parent.Combate)
local Datos = require(script.Parent.Datos)
local Enemigos = require(script.Parent.Enemigos)
local Escondidas = require(script.Parent.Escondidas)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)
local Mochila = require(script.Parent.Mochila)
local Viajes = require(script.Parent.Viajes)

type Estado = Jugadores.Estado
local Pruebas = {}
local lugares: { [string]: CFrame } = {}
local ACCIONES: { [string]: (e: Estado, a: unknown, b: unknown, c: unknown, d: unknown) -> () } = {}

local function entero(v: unknown, minimo: number, maximo: number): number
	return if type(v) == "number" and math.isfinite(v) then math.clamp(math.floor(v), minimo, maximo) else minimo
end
local function humanoide(e: Estado): Humanoid?
	local c = e.jugador.Character
	return if c then c:FindFirstChildOfClass("Humanoid") else nil
end
local function subirReliquia(e: Estado, familia: string, nivel: number)
	local p = e.partida
	p.experiencia[familia] = math.max(p.experiencia[familia] or 0, Config.expHasta(nivel))
	p.abiertos[familia] = math.max(p.abiertos[familia] or 1, Config.ataquesAbiertos(p.reliquias[familia], nivel))
end

-- La reliquia tal como la tendría alguien con ese nivel: abre y despierta sólo lo que su rareza permite.
function ACCIONES.reliquia(e, familia, rareza, nivel, rework)
	local f = if type(familia) == "string" then Habilidades.Familias[familia] else nil
	if not f then
		return
	end
	local j, p, id = e.jugador, e.partida, familia :: string
	local r, n, tope = entero(rareza, 1, #Botin.Rarezas), entero(nivel, 1, Config.Reliquia.NivelMaximo), entero(rework, 0, #Config.Reliquia.Rework)
	if f.origen == "pase" then
		e.pases[id] = true
	end
	p.reliquias[id], p.experiencia[id], p.abiertos[id] = r, Config.expHasta(n), Config.ataquesAbiertos(r, n)
	for i = 1, 4 do
		local hecho = 0
		while hecho < tope and n >= Config.nivelQuePide(r, i, hecho + 1) do
			hecho += 1
		end
		p.reworks[id][i] = hecho
	end
	if f.tipo == "poder" and p.poder ~= id then
		Mochila.poner(j, p.poder, 0)
		p.poder = id -- sin altar ni espera
	end
	Jugadores.rotular(e, id)
	Jugadores.publicar(e)
	Jugadores.mandarInventario(e)
	Mochila.empunar(j, id)
	Jugadores.revisarMision(j)
	Remotos.Botin:FireClient(j, Botin.clave(id, r), false, `Prueba · nivel {n}`)
end

function ACCIONES.ir(e, lugar)
	local cf = if type(lugar) == "string" then lugares[lugar] else nil
	if cf then
		Jugadores.llevar(e, cf)
	end
end

function ACCIONES.nivel(e)
	local p = e.partida
	p.nivel, p.exp = Config.NivelMaximo, 0
	p.atributos = Datos.sinPuntos()
	p.puntos = (p.nivel - 1) * Config.PuntosPorNivel
	Jugadores.ajustarVida(e)
	Jugadores.publicar(e)
end

function ACCIONES.monedas(e)
	e.partida.monedas += 5000
	e.partida.esencias += 20
	Jugadores.publicar(e)
end

function ACCIONES.objetos(e)
	for _, id in Config.OrdenObjetos do
		Jugadores.darConsumible(e.jugador, id, 5)
	end
end

function ACCIONES.equipo(e)
	local p = e.partida
	for _, jefe in Config.OrdenJefes do
		for _, puesto in Config.Puestos do
			p.equipo[puesto .. "|" .. jefe] = true
			if p.puesto[puesto] == "" then
				p.puesto[puesto] = jefe
			end
		end
	end
	Jugadores.ajustarVida(e)
	Jugadores.publicar(e)
	Jugadores.mandarInventario(e)
end

function ACCIONES.runa(e, jefe)
	if type(jefe) == "string" and Runas.Todas[jefe] then
		Jugadores.darRuna(e.jugador, jefe)
	end
end

function ACCIONES.sinRunas(e)
	local nueva, p = Datos.nueva(), e.partida
	p.runas, p.ranuras, p.faltas = nueva.runas, nueva.ranuras, nueva.faltas
	Jugadores.cambiaronRunas(e)
end

local function vaciarCofres(e: Estado)
	e.partida.cofres = {}
	for nombre in e.jugador:GetAttributes() do
		if string.sub(nombre, 1, 6) == "Cofre_" then
			e.jugador:SetAttribute(nombre, nil)
		end
	end
end
function ACCIONES.cofres(e)
	vaciarCofres(e)
	Jugadores.aviso(e.jugador, "📦 Todos los cofres están llenos otra vez", "bien")
end

function ACCIONES.jefes(e)
	Enemigos.revivir()
	Jugadores.aviso(e.jugador, "👹 Los jefes están de vuelta", "bien")
end

-- El jefe de la arena donde estás se queda con menos de media vida: se transforma enseguida.
function ACCIONES.mitad(e)
	local pos = Jugadores.posicion(e.jugador)
	for _, m in Enemigos.lista() do
		local jefe = m.info.jefe
		if pos and jefe and Config.dentro(jefe.zona, pos) then
			m.vida = math.min(m.vida, m.vidaMax * 0.49)
			m.raiz:SetAttribute("Vida", math.ceil(m.vida))
		end
	end
end

function ACCIONES.altar(e)
	e.partida.proximoCambio = 0
	Jugadores.publicar(e)
	Jugadores.aviso(e.jugador, "🔮 El altar ya no te hace esperar", "bien")
end

-- Cumple lo que pide cada arma escondida y la vuelve a clavar en su piedra, para ver la escena otra vez.
function ACCIONES.escondidas(e)
	local p = e.partida
	for _, id in Config.OrdenEscondidas do
		for _, r in Config.Escondidas[id].requisitos do
			local jefe, familia = string.match(r.atributo, "^Vencido(%w+)$"), string.match(r.atributo, "^Rel(%w+)$")
			if jefe then
				p.vencidos[jefe] = math.max(p.vencidos[jefe] or 0, r.valor)
			elseif familia then
				p.reliquias[familia] = p.reliquias[familia] or 1
				subirReliquia(e, familia, r.valor)
				Jugadores.rotular(e, familia)
			elseif r.atributo == "Nivel" then
				local sube = math.max(0, r.valor - p.nivel)
				p.nivel += sube
				p.puntos += sube * Config.PuntosPorNivel
			elseif r.atributo == "Infernales" then
				p.infernales = math.max(p.infernales, r.valor)
			end
		end
		p.reliquias[id] = nil
		if p.arma == id then
			p.arma = "Espada"
		end
		Jugadores.rotular(e, id)
	end
	Escondidas.dormir(e.jugador)
	Jugadores.publicar(e)
	Jugadores.mandarInventario(e)
	Mochila.empunar(e.jugador, p.arma)
	Jugadores.revisarMision(e.jugador)
	Jugadores.aviso(e.jugador, "🗝️ Las 3 armas escondidas te esperan: viaja a cada una", "nivel")
end

function ACCIONES.inmortal(e)
	local si = e.jugador:GetAttribute("Inmortal") ~= true
	e.jugador:SetAttribute("Inmortal", si)
	if not si then
		e.entidad.invulnerable = 0
	end
end

-- Tu personaje cae como si lo hubiera vencido esa arma o ese poder.
function ACCIONES.muerte(e, familia)
	local h = humanoide(e)
	if h and h.Health > 0 and type(familia) == "string" and Habilidades.Familias[familia] then
		e.agresor = nil
		e.ultimoGolpe = familia
		h.Health = 0
	end
end

-- Lo que ve y oye quien vence a otra persona en la zona roja.
function ACCIONES.victoria(e)
	local pos = Jugadores.posicion(e.jugador)
	if pos then
		Combate.efecto("victoria", pos, { quien = e.jugador.UserId, victima = 0, nombre = "Rival de prueba", pos = pos, meme = Jugadores.memeDe(e) })
	end
end

function ACCIONES.cero(e)
	e.partida = Datos.nueva()
	e.pases, e.avisadas, e.recargas, e.sueltos, e.renace = {}, {}, {}, {}, 0
	vaciarCofres(e)
	Jugadores.publicar(e)
	Jugadores.mandarInventario(e)
	e.jugador:LoadCharacterAsync()
	Jugadores.aviso(e.jugador, "🔄 Empiezas de cero", "bien")
end

local function parado(x: number, z: number, hacia: Vector3): CFrame
	return CFrame.lookAt(Vector3.new(x, 4, z), Vector3.new(hacia.X, 4, hacia.Z))
end

function Pruebas.iniciar(mapa: Mapa.Datos)
	local canal = Remotos.Probar
	if not canal then
		return
	end
	lugares.Refugio = parado(0, 30, Vector3.zero)
	lugares.Altar = parado(mapa.altar.X, mapa.altar.Z + 13, mapa.altar)
	lugares.Ruinas = parado(0, -104, Vector3.new(0, 0, -300))
	lugares.Roja = parado(0, 276, Vector3.new(0, 0, 300)) -- frente a un cofre infernal
	local ruinas = Vector3.new(0, 0, (Config.Ruinas.z0 + Config.Ruinas.z1) / 2)
	for _, tipo in Config.OrdenJefes do
		local jefe = Config.Enemigos[tipo].jefe
		if jefe then
			local z = jefe.zona
			local centro = Vector3.new((z.x0 + z.x1) / 2, 0, (z.z0 + z.z1) / 2)
			local p = centro + (ruinas - centro).Unit * 62 -- recién pasada la entrada
			lugares[tipo] = parado(p.X, p.Z, centro)
		end
	end
	for id, g in mapa.guaridas do
		local guarda = Config.Escondidas[id].guarda
		if guarda then
			lugares[guarda] = g.llegada
		end
	end
	for clima, p in mapa.puertas do
		local c = Viajes.Cruces[clima]
		lugares[c.jefe], lugares[c.por] = p.llegada, p.vuelta
	end
	for id, piedra in mapa.escondidas do
		local p = piedra.Position - piedra.CFrame.LookVector * 8
		lugares[id] = parado(p.X, p.Z, piedra.Position)
	end
	canal.OnServerEvent:Connect(function(j, accion: unknown, a: unknown, b: unknown, c: unknown, d: unknown)
		local e = Jugadores.estado(j)
		local f = if type(accion) == "string" then ACCIONES[accion] else nil
		if e and f and Jugadores.permitir(e, "Probar", 0.1) then
			f(e, a, b, c, d)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for j, e in Jugadores.todos() do
				if j:GetAttribute("Inmortal") == true then
					e.entidad.invulnerable = math.max(e.entidad.invulnerable, os.clock() + 2)
				end
			end
		end
	end)
end

return Pruebas
