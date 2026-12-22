--!strict
-- Guardado con candado de sesión: sólo un servidor a la vez puede escribir tu partida.
-- Las escrituras de cada jugador van en fila, así una vieja nunca pisa a una nueva.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Botin = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Botin"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Config"))
local Habilidades = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Habilidades"))

local Datos = {}

export type Partida = {
	version: number,
	nivel: number,
	exp: number,
	puntos: number,
	atributos: { [string]: number },
	monedas: number,
	objetos: { [string]: boolean }, -- "Espada|3" = true
	arma: string,
	poder: string,
	intentos: { [string]: number }, -- victorias seguidas sobre cada jefe sin sacar su poder
	consumibles: { [string]: number },
	mejoras: { [string]: number }, -- familia -> nivel de mejora (0 a 10)
	reworks: { [string]: number }, -- familia -> 0, 1 o 2
	esencias: number,
	cofres: { [string]: number }, -- cofre -> os.time() en que se puede volver a abrir
	mision: number,
	avance: number,
	victorias: number,
}

local CANDADO_VENCE = 10 * 60
local SERVIDOR = if RunService:IsStudio() then "studio-" .. HttpService:GenerateGUID(false) else game.JobId

local almacen: DataStore? = nil
do
	local ok, r = pcall(function()
		return DataStoreService:GetDataStore(if RunService:IsStudio() then "Reliquias_Studio" else "Reliquias_v1")
	end)
	if ok then
		almacen = r
	else
		warn("[Datos] Sin guardado:", r)
	end
end

function Datos.sinPuntos(): { [string]: number }
	local a = {}
	for _, nombre in Config.Atributos do
		a[nombre] = 0
	end
	return a
end

function Datos.nueva(): Partida
	return {
		version = 1, nivel = 1, exp = 0, puntos = 0,
		atributos = Datos.sinPuntos(),
		monedas = 0, objetos = { ["Espada|1"] = true }, arma = "Espada|1", poder = "",
		intentos = {}, consumibles = {}, mejoras = {}, reworks = {}, esencias = 0, cofres = {}, mision = 1, avance = 0, victorias = 0,
	}
end

local function entero(v: any, defecto: number, minimo: number, maximo: number): number
	if type(v) ~= "number" or not math.isfinite(v) then
		return defecto
	end
	return math.clamp(math.floor(v), minimo, maximo)
end

-- Convierte lo guardado en una partida válida, aunque le falten campos o tenga basura.
function Datos.normalizar(crudo: any): Partida
	local p = Datos.nueva()
	if type(crudo) ~= "table" then
		return p
	end
	p.nivel = entero(crudo.nivel, 1, 1, Config.NivelMaximo)
	p.exp = entero(crudo.exp, 0, 0, 1e9)
	p.monedas = entero(crudo.monedas, 0, 0, 1e9)
	if type(crudo.intentos) == "table" then
		for _, jefe in Config.OrdenJefes do
			p.intentos[jefe] = entero(crudo.intentos[jefe], 0, 0, 1000)
		end
	end
	if type(crudo.consumibles) == "table" then
		for _, id in Config.OrdenObjetos do
			p.consumibles[id] = entero(crudo.consumibles[id], 0, 0, Config.TopeObjetos)
		end
	end
	p.esencias = entero(crudo.esencias, 0, 0, 1e6)
	for _, familia in Habilidades.Orden do
		local nivel = if type(crudo.mejoras) == "table" then entero(crudo.mejoras[familia], 0, 0, Config.Mejora.Tope) else 0
		local rework = if type(crudo.reworks) == "table" then entero(crudo.reworks[familia], 0, 0, #Config.Mejora.Rework) else 0
		while rework > 0 and nivel < Config.Mejora.Rework[rework].nivel do
			rework -= 1
		end
		p.mejoras[familia], p.reworks[familia] = nivel, rework
	end
	p.mision = entero(crudo.mision, 1, 1, #Config.Misiones)
	p.avance = entero(crudo.avance, 0, 0, 1000)
	p.victorias = entero(crudo.victorias, 0, 0, 1e9)
	local gastados = 0
	if type(crudo.atributos) == "table" then
		for _, nombre in Config.Atributos do
			p.atributos[nombre] = entero(crudo.atributos[nombre], 0, 0, Config.TopeAtributo)
			gastados += p.atributos[nombre]
		end
	end
	-- los puntos libres se calculan: nunca hay más de los que da tu nivel
	local total = (p.nivel - 1) * Config.PuntosPorNivel
	if gastados > total then
		p.atributos = Datos.sinPuntos()
		gastados = 0
	end
	p.puntos = total - gastados
	if type(crudo.objetos) == "table" then
		for clave, valor in crudo.objetos do
			if type(clave) == "string" and valor == true then
				local familia = Botin.leer(clave)
				if familia and Habilidades.Familias[familia] then
					p.objetos[clave] = true
				end
			end
		end
	end
	if type(crudo.cofres) == "table" then
		for id, hora in crudo.cofres do
			if type(id) == "string" then
				p.cofres[id] = entero(hora, 0, 0, os.time() + 3600)
			end
		end
	end
	local function equipado(clave: any, tipo: string): string?
		if type(clave) == "string" and p.objetos[clave] then
			local familia = Botin.leer(clave)
			if familia and Habilidades.Familias[familia].tipo == tipo then
				return clave
			end
		end
		return nil
	end
	p.arma = equipado(crudo.arma, "arma") or "Espada|1"
	p.poder = equipado(crudo.poder, "poder") or ""
	return p
end

local function clave(userId: number): string
	return "User_" .. userId
end

local enFila: { [number]: number } = {} -- escrituras sin terminar de cada jugador

-- Devuelve la partida y si se podrá guardar (false = se juega, pero esta vez no se guarda).
function Datos.cargar(userId: number, sigueAqui: () -> boolean): (Partida, boolean)
	local store = almacen
	if not store then
		return Datos.nueva(), false
	end
	-- Si salió y volvió enseguida a este mismo servidor, su último guardado puede seguir en la fila.
	while (enFila[userId] or 0) > 0 do
		task.wait(0.1)
	end
	local intentos = if RunService:IsStudio() then 1 else 5
	for intento = 1, intentos do
		local ocupada = false
		local ok, resultado = pcall(function()
			return (store :: any):UpdateAsync(clave(userId), function(viejo: any)
				local registro = if type(viejo) == "table" then viejo else {}
				local c = registro.candado
				ocupada = type(c) == "table" and c.servidor ~= SERVIDOR and type(c.hora) == "number" and os.time() - c.hora < CANDADO_VENCE
				if ocupada then
					return nil
				end
				registro.candado = { servidor = SERVIDOR, hora = os.time() }
				return registro, { userId }
			end)
		end)
		if ok and not ocupada then
			return Datos.normalizar(if type(resultado) == "table" then (resultado :: any).datos else nil), true
		end
		if not ok then
			warn("[Datos] No se pudo cargar:", resultado)
		end
		if not sigueAqui() then
			break
		end
		if intento < intentos then
			task.wait(intento * 2)
		end
	end
	return Datos.nueva(), false
end

local turno: { [number]: thread | boolean } = {}
local cerrados: { [number]: boolean } = {}
local pendientes = 0

function Datos.abrir(userId: number)
	cerrados[userId] = nil
end

-- soltar = true al salir: guarda y libera el candado para el siguiente servidor.
function Datos.guardar(userId: number, partida: Partida, soltar: boolean): boolean
	local store = almacen
	if not store or cerrados[userId] then
		return false
	end
	if soltar then
		cerrados[userId] = true -- nada más se guarda después de esta
	end
	pendientes += 1
	enFila[userId] = (enFila[userId] or 0) + 1
	while turno[userId] do
		task.wait(0.1)
	end
	turno[userId] = true
	local exito = false
	for intento = 1, if soltar then 4 else 2 do
		local ok, err = pcall(function()
			(store :: any):UpdateAsync(clave(userId), function(viejo: any)
				local registro = if type(viejo) == "table" then viejo else {}
				local c = registro.candado
				if type(c) == "table" and c.servidor ~= SERVIDOR then
					return nil -- otro servidor tiene la partida: no la pisamos
				end
				registro.datos = partida
				registro.candado = if soltar then nil else { servidor = SERVIDOR, hora = os.time() }
				return registro, { userId }
			end)
		end)
		if ok then
			exito = true
			break
		end
		warn("[Datos] No se pudo guardar:", err)
		task.wait(intento)
	end
	turno[userId] = nil
	pendientes -= 1
	enFila[userId] = if enFila[userId] > 1 then enFila[userId] - 1 else nil
	return exito
end

-- Al apagarse el servidor: espera a que terminen todas las escrituras.
function Datos.esperarPendientes(segundos: number)
	local limite = os.clock() + segundos
	while pendientes > 0 and os.clock() < limite do
		task.wait(0.1)
	end
end

return Datos
