--!strict
-- Ayudas para probar el juego sin jugar horas: todo al máximo, cualquier reliquia, viajar, llenar la bolsa, ver cada muerte…
-- Sólo le sirven a quien hizo el juego (Roblox dice qué cuenta es) y a cualquiera dentro de Studio: a los demás no se les hace caso.
-- En el juego publicado, quien lo hizo entra con todo al máximo hasta que pida volver a la suya. Su partida normal espera aparte
-- (`antes`): ninguna ayuda la toca.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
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
-- Las que no cambian nada de lo que se guarda; antes de cualquier otra, la partida normal se pone aparte.
local INOFENSIVAS: { [string]: boolean } = { ir = true, jefes = true, mitad = true, inmortal = true, muerte = true, victoria = true, volver = true }
local BOLSA = { monedas = 50000, esencias = 500 }

local function puede(j: Player): boolean
	return RunService:IsStudio() or (game.CreatorType == Enum.CreatorType.User and j.UserId == game.CreatorId)
end
local function apartar(p: Datos.Partida, como: string)
	if not Datos.probando(p) then
		p.antes = Datos.copia(p)
	end
	p.prueba = como
end

-- Todo al máximo: nivel, atributos, las 14 reliquias en su forma final, equipo, runas y objetos. Lo que ya lleva puesto se respeta.
local function llenar(p: Datos.Partida)
	p.nivel, p.exp, p.puntos = Config.NivelMaximo, 0, 0
	for _, nombre in Config.Atributos do
		p.atributos[nombre] = Config.TopeAtributo
	end
	for _, familia in Habilidades.Orden do
		p.reliquias[familia], p.abiertos[familia] = Botin.FINAL, 4
		p.finales[familia] = if Config.Pases[familia] then true else nil
		p.experiencia[familia] = Config.expHasta(Config.Reliquia.NivelMaximo)
		p.reworks[familia] = table.create(4, #Config.Reliquia.Rework)
		if p.poder == "" and Habilidades.Familias[familia].tipo == "poder" then
			p.poder = familia
		end
	end
	for i = #Config.OrdenJefes, 1, -1 do -- del más fuerte al más débil: lo que tenga vacío se llena con lo mejor
		local jefe = Config.OrdenJefes[i]
		for _, puesto in Config.Puestos do
			p.equipo[puesto .. "|" .. jefe] = true
			if p.puesto[puesto] == "" then
				p.puesto[puesto] = jefe
			end
		end
		if Runas.Todas[jefe] then
			p.runas[jefe] = Runas.Maximo
			local vacio = table.find(p.ranuras, "")
			if vacio and not table.find(p.ranuras, jefe) then
				p.ranuras[vacio] = jefe
			end
		end
	end
	for _, id in Config.OrdenObjetos do
		p.consumibles[id] = Config.TopeObjetos
	end
	p.monedas, p.esencias, p.proximoCambio = math.max(p.monedas, BOLSA.monedas), math.max(p.esencias, BOLSA.esencias), 0
end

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

local function empunar(e: Estado, id: string)
	local p = e.partida
	if Habilidades.Familias[id].tipo == "poder" and p.poder ~= id then
		Mochila.poner(e.jugador, p.poder, 0)
		p.poder = id -- sin altar ni espera
	end
	Jugadores.rotular(e, id)
	Jugadores.publicar(e)
	Jugadores.tomar(e.jugador, id)
end

-- La reliquia tal como la tendría alguien con ese nivel: abre y despierta sólo lo que su rareza permite.
function ACCIONES.reliquia(e, familia, rareza, nivel, rework)
	local f = if type(familia) == "string" then Habilidades.Familias[familia] else nil
	if not f then
		return
	end
	local j, p, id = e.jugador, e.partida, familia :: string
	local r, n, tope = entero(rareza, 1, Botin.FINAL), entero(nivel, 1, Config.Reliquia.NivelMaximo), entero(rework, 0, #Config.Reliquia.Rework)
	if f.origen == "pase" then
		e.pases[id] = true
		p.finales[id] = if r == Botin.FINAL then true else nil
	end
	p.reliquias[id], p.experiencia[id], p.abiertos[id] = r, Config.expHasta(n), Config.ataquesAbiertos(r, n)
	for i = 1, 4 do
		local hecho = 0
		while hecho < tope and n >= Config.nivelQuePide(r, i, hecho + 1) do
			hecho += 1
		end
		p.reworks[id][i] = hecho
	end
	empunar(e, id)
	Jugadores.mandarInventario(e)
	Jugadores.revisarMision(j)
	Remotos.Botin:FireClient(j, Botin.clave(id, r), false, `Prueba · nivel {n}`)
end

-- Cambia en el acto a un arma o un poder que ya tenga.
function ACCIONES.lleva(e, familia)
	if type(familia) == "string" and e.partida.reliquias[familia] then
		empunar(e, familia)
	end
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

local function olvidarCofres(e: Estado)
	for nombre in e.jugador:GetAttributes() do
		if string.sub(nombre, 1, 6) == "Cofre_" then
			e.jugador:SetAttribute(nombre, nil)
		end
	end
end
function ACCIONES.cofres(e)
	e.partida.cofres = {}
	olvidarCofres(e)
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
	Jugadores.tomar(e.jugador, p.arma)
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

-- Estrena otra partida (o la misma, muy cambiada): su personaje vuelve a aparecer con lo que diga.
local function estrenar(e: Estado, p: Datos.Partida)
	local j = e.jugador
	olvidarCofres(e)
	Escondidas.dormir(j)
	j:SetAttribute("Inmortal", nil)
	e.partida = p
	e.pases, e.avisadas, e.recargas, e.sueltos, e.renace = {}, {}, {}, {}, 0
	for _, familia in Config.OrdenPases do
		e.pases[familia] = p.reliquias[familia] ~= nil
	end
	for id, hora in p.cofres do
		j:SetAttribute("Cofre_" .. id, hora)
	end
	Jugadores.publicar(e)
	Jugadores.mandarInventario(e)
	Jugadores.crearPersonaje(j)
	e.viajes += 1 -- aunque estuviera encerrado con un jefe: salió con permiso
	Jugadores.revisarMision(j)
	if Jugadores.alCargar then
		Jugadores.alCargar(j) -- los exclusivos que de verdad son suyos
	end
end

function ACCIONES.todo(e)
	apartar(e.partida, "todo")
	llenar(e.partida)
	estrenar(e, e.partida)
	Jugadores.aviso(e.jugador, "🧪 Tienes todo al máximo", "nivel")
end

-- Otra vez como alguien que apenas llega. La normal sigue aparte.
function ACCIONES.cero(e)
	local nueva = Datos.nueva()
	nueva.antes, nueva.prueba = e.partida.antes, "libre"
	estrenar(e, nueva)
	Jugadores.aviso(e.jugador, "🔄 Empiezas de cero", "bien")
end

function ACCIONES.volver(e)
	local antes = e.partida.antes
	if antes then
		antes.prueba = "no" -- que no vuelva a llenarse sola la próxima vez que entre
		estrenar(e, antes)
		Jugadores.aviso(e.jugador, "🏠 De vuelta en tu partida normal", "bien")
	end
end

local function parado(x: number, z: number, hacia: Vector3): CFrame
	local y = 4 + Relieve.piso(x, z)
	return CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(hacia.X, y, hacia.Z))
end

function Pruebas.iniciar(mapa: Mapa.Datos)
	Jugadores.alAbrir = function(j: Player, partida: Datos.Partida): Datos.Partida
		if not puede(j) then
			local normal = partida.antes or partida -- (si el juego cambia de dueño, el anterior sigue con lo que ganó jugando)
			normal.prueba = ""
			return normal
		end
		if partida.prueba == "" and not RunService:IsStudio() then
			apartar(partida, "todo")
		end
		if partida.prueba == "todo" then
			llenar(partida)
		end
		j:SetAttribute("Prueba", partida.prueba) -- con esto su menú enseña la pestaña
		return partida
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
	Remotos.Probar.OnServerEvent:Connect(function(j, accion: unknown, a: unknown, b: unknown, c: unknown, d: unknown)
		local e = Jugadores.estado(j)
		local f = if type(accion) == "string" then ACCIONES[accion] else nil
		if e and f and puede(j) and Jugadores.permitir(e, "Probar", 0.1) then
			if not INOFENSIVAS[accion :: string] then
				apartar(e.partida, if e.partida.prueba == "todo" then "todo" else "libre")
			end
			f(e, a, b, c, d)
			j:SetAttribute("Prueba", e.partida.prueba)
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
