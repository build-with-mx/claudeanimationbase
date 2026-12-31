--!strict
-- Guardado con candado de sesión: sólo un servidor a la vez puede escribir tu partida.
-- Las escrituras de cada jugador van en fila, así una vieja nunca pisa a una nueva.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Botin = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Botin"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Config"))
local Habilidades = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Habilidades"))
local Novedades = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Novedades"))
local Mascotas = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Mascotas"))
local Runas = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Runas"))
local Trabajos = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Trabajos"))

local Datos = {}
Datos.TOPE_MONEDAS = 1e9
Datos.RECIBOS = 100 -- cuántas de sus últimas compras con Robux se recuerdan

export type Partida = {
	version: number,
	nivel: number,
	exp: number,
	puntos: number,
	atributos: { [string]: number },
	monedas: number,
	compradas: number, -- de esas monedas, cuántas compró con Robux: no pagan cofres al azar ni se pierden en la zona roja
	compras: { string }, -- los últimos recibos ya entregados (ver Compras)
	reinicios: number, -- reinicios de atributos pagados con Robux que todavía no usa
	reliquias: { [string]: number }, -- familia -> en qué paso va (1 a 9: ver Botin)
	finales: { [string]: boolean }, -- exclusivos que ya tomaron su forma final (su paso no se guarda: sale de lo mejor que tengas)
	arma: string, -- familia que usas
	poder: string, -- familia unida en el altar ("" = ninguna)
	proximoCambio: number, -- os.time() en que el altar deja cambiar de poder
	intentos: { [string]: number }, -- victorias seguidas sobre cada jefe sin sacar su poder
	vencidos: { [string]: number }, -- victorias totales sobre cada jefe
	infernales: number, -- cofres infernales abiertos
	secos: number, -- cofres del mapa seguidos sin que le salga una reliquia
	consumibles: { [string]: number },
	experiencia: { [string]: number }, -- familia -> experiencia total de la reliquia
	abiertos: { [string]: number }, -- familia -> cuántos de sus 4 ataques ya se abrieron (nunca se vuelven a cerrar)
	reworks: { [string]: { number } }, -- familia -> rework de cada uno de sus 4 ataques (0, 1 o 2)
	esencias: number,
	equipo: { [string]: boolean }, -- "cabeza|JefePiedra" = true
	puesto: { [string]: string }, -- cabeza, hombros y espalda -> jefe ("" = nada)
	runas: { [string]: number }, -- jefe -> nivel de su runa (1 a 5)
	ranuras: { string }, -- runa puesta en cada lugar ("" = vacío)
	mascota: string, -- de qué jefe es la que lleva ("" = ninguna). Cuáles tiene y su nivel salen de `vencidos` (ver shared/Mascotas)
	faltas: { [string]: number }, -- victorias seguidas sobre cada jefe sin sacar su runa
	ajenas: { [string]: { [string]: any } }?, -- lo que guardó una versión más nueva del juego y ésta no conoce, tal cual (ver POR_NOMBRE)
	ajustes: { meme: string, musica: boolean, destellos: boolean, oirMemes: boolean, idioma: string }, -- idioma: "es", "en" o "" (el de su Roblox)
	cofres: { [string]: number }, -- cofre -> os.time() en que se puede volver a abrir
	mision: number,
	novedades: number, -- cuántas tandas de novedades ya vio (ver shared/Novedades)
	avance: number, -- cuánto lleva de ella. Completa, si su premio lo da el cazador, se queda así hasta que vaya por él
	evoluciones: number, -- cuántas veces ha subido de categoría una reliquia en la forja
	trabajo: string, -- el encargo que tomó, con su clave de Trabajos ("" = ninguno), y cuánto lleva
	trabajoVa: number,
	hechos: number, -- encargos cumplidos
	diario: number, -- de qué día es el último encargo del día que cobró (Trabajos.dia). 0: ninguno
	victorias: number,
	prueba: string, -- "" = partida normal · "todo" = probando con todo al máximo · "libre" = probando con las ayudas · "no" = ya volvió a la suya · "prestado" = trae el nivel que le prestó quien hizo el juego
	antes: Partida?, -- mientras prueba, su partida normal espera aquí sin que nada la toque
}

local CANDADO_VENCE = 4 * 60 -- se renueva en cada guardado automático (90 s): si pasa esto, aquel servidor se cayó
-- Segundos que se insiste en abrir una partida antes de pedir que vuelvan más tarde. A ratos Roblox contesta «demasiadas peticiones» durante
-- medio minuto, aunque haya una sola persona; y el servidor del que viene puede tardar en soltarla.
local PACIENCIA = 75
local SERVIDOR = if RunService:IsStudio() then "studio-" .. HttpService:GenerateGUID(false) else game.JobId
-- Con cada versión que se publica, Roblox le sube a este número. Mientras un servidor viejo termina de cerrar, no debe abrir lo que ya
-- guardó uno nuevo: no conocería todo lo que trae y al guardarlo lo recortaría.
local VERSION = if RunService:IsStudio() then 0 else game.PlaceVersion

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

-- Los puntos de atributo que le tocan, repartidos o no: los que da su nivel (probando con todo, los que hacen falta para llenarlo).
function Datos.puntosEnTotal(p: Partida): number
	return if p.prueba == "todo" or (p.prueba == "prestado" and p.nivel >= Config.NivelMaximo) then #Config.Atributos * Config.TopeAtributo else (p.nivel - 1) * Config.PuntosPorNivel
end

function Datos.nueva(): Partida
	local reworks: { [string]: { number } } = {}
	for _, familia in Habilidades.Orden do
		reworks[familia] = { 0, 0, 0, 0 }
	end
	return {
		version = 9, nivel = 1, exp = 0, puntos = 0,
		atributos = Datos.sinPuntos(),
		monedas = 0, compradas = 0, compras = {}, reinicios = 0, reliquias = { Espada = 1 }, finales = {}, arma = "Espada", poder = "", proximoCambio = 0,
		intentos = {}, vencidos = {}, infernales = 0, secos = Config.PrimerCofre, consumibles = {}, experiencia = {}, abiertos = {}, reworks = reworks, esencias = 0,
		equipo = {}, puesto = { cabeza = "", hombros = "", espalda = "" },
		runas = {}, ranuras = table.create(#Config.RanurasRuna, ""), faltas = {}, mascota = "",
		ajustes = { meme = "sorpresa", musica = true, destellos = true, oirMemes = true, idioma = "" },
		cofres = {}, mision = 1, avance = 0, novedades = #Novedades, evoluciones = 0, trabajo = "", trabajoVa = 0, hechos = 0, diario = 0, victorias = 0,
		prueba = "", antes = nil,
	}
end

local function entero(v: any, defecto: number, minimo: number, maximo: number): number
	if type(v) ~= "number" or not math.isfinite(v) then
		return defecto
	end
	return math.clamp(math.floor(v), minimo, maximo)
end

-- Lo que se guarda por reliquia, por jefe o por pieza, y si esta versión del juego sabe qué es. Si alguna vez hay que regresar el juego a la
-- versión de antes, quien ya ganó algo que ésa no conoce no lo pierde: se aparta en `ajenas`, sin usarse, y la que sí lo conozca lo encuentra.
local function deReliquia(id: string): boolean
	return Habilidades.Familias[id] ~= nil
end
local function deJefe(id: string): boolean
	return Config.Enemigos[id] ~= nil
end
local POR_NOMBRE: { [string]: (string) -> boolean } = {
	reliquias = deReliquia, experiencia = deReliquia, abiertos = deReliquia, reworks = deReliquia, finales = deReliquia,
	vencidos = deJefe, runas = deJefe, faltas = deJefe,
	equipo = function(id) -- "cabeza|JefePiedra"
		return deJefe(string.match(id, "|(.+)$") or id)
	end,
}
local TOPE_AJENAS = 40 -- de cada cosa
-- Un número, un sí o los cuatro ataques de una reliquia. Lo demás, o lo que está en cero, no hace falta guardarlo.
local function valioso(v: any): any
	if type(v) == "number" then
		return if math.isfinite(v) and v >= 1 then math.floor(math.min(v, 1e9)) else nil
	elseif type(v) == "table" then
		local lista, alguno = table.create(4, 0), false
		for i = 1, 4 do
			lista[i] = entero(v[i], 0, 0, 9)
			alguno = alguno or lista[i] > 0
		end
		return if alguno then lista else nil
	end
	return if v == true then true else nil
end

-- Convierte lo guardado en una partida válida, aunque le falten campos o tenga basura.
function Datos.normalizar(crudo: any, enQueMision: unknown): Partida
	local p = Datos.nueva()
	if type(crudo) ~= "table" then
		return p
	end
	p.nivel = entero(crudo.nivel, 1, 1, Config.NivelMaximo)
	p.exp = entero(crudo.exp, 0, 0, 1e9)
	p.monedas = entero(crudo.monedas, 0, 0, Datos.TOPE_MONEDAS)
	p.compradas = entero(crudo.compradas, 0, 0, p.monedas)
	p.reinicios = entero(crudo.reinicios, 0, 0, 1000)
	if type(crudo.compras) == "table" then
		for i = math.max(1, #crudo.compras - Datos.RECIBOS + 1), #crudo.compras do
			local id = crudo.compras[i]
			if type(id) == "string" and #id <= 200 then
				table.insert(p.compras, id)
			end
		end
	end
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
	p.infernales = entero(crudo.infernales, 0, 0, 1e6)
	p.proximoCambio = entero(crudo.proximoCambio, 0, 0, os.time() + Config.Altar.Espera)
	local apartado: any = if type(crudo.ajenas) == "table" then crudo.ajenas else {}
	local juntas: { [string]: any } = {}
	local function tabla(nombre: string): any -- con lo que se había apartado, por si ahora ya se sabe qué es
		local t = juntas[nombre]
		if not t then
			t = if type(crudo[nombre]) == "table" then crudo[nombre] else {}
			if type(apartado[nombre]) == "table" then
				local junta = table.clone(apartado[nombre])
				for k, v in t do
					junta[k] = v
				end
				t = junta
			end
			juntas[nombre] = t
		end
		return t
	end
	for nombre, conoce in POR_NOMBRE do
		local suyas: { [string]: any }, van = {}, 0
		for id, v in tabla(nombre) do
			local vale = if type(id) == "string" and #id <= 40 and van < TOPE_AJENAS and not conoce(id) then valioso(v) else nil
			if vale ~= nil then
				suyas[id] = vale
				van += 1
			end
		end
		if van > 0 then
			local ajenas = p.ajenas or {}
			ajenas[nombre] = suyas
			p.ajenas = ajenas
		end
	end
	for _, jefe in Config.OrdenJefes do
		p.vencidos[jefe] = entero(tabla("vencidos")[jefe], 0, 0, 1e6)
	end
	for _, familia in Habilidades.Orden do
		local rareza = entero(tabla("reliquias")[familia], 0, 0, Botin.FINAL)
		if rareza > 0 then
			p.reliquias[familia] = rareza
		end
		p.experiencia[familia] = entero(tabla("experiencia")[familia], 0, 0, Config.expHasta(Config.Reliquia.NivelMaximo))
		-- Lo abierto o despertado sólo vale con el nivel que pide una común: pudo lograrse antes de subir de rareza.
		local nivel = Config.nivelReliquia(p.experiencia[familia])
		local abiertos = entero(tabla("abiertos")[familia], 1, 1, Config.ataquesAbiertos(1, nivel))
		p.abiertos[familia] = if rareza > 0 then math.max(abiertos, Config.ataquesAbiertos(rareza, nivel)) else abiertos
		local lista = tabla("reworks")[familia]
		for i = 1, 4 do
			local r = if type(lista) == "table" then entero(lista[i], 0, 0, #Config.Reliquia.Rework) else 0
			while r > 0 and nivel < Config.nivelQuePide(1, i, r) do
				r -= 1
			end
			p.reworks[familia][i] = r
		end
	end
	local lleva = 0
	for _ in p.reliquias do
		lleva += 1
	end
	-- Quien ya jugaba cuando todos los cofres traían reliquia empieza desde cero; quien apenas lleva la espada y su primer poder conserva el
	-- primer cofre seguro.
	p.secos = entero(crudo.secos, if lleva > 2 then 0 else Config.PrimerCofre, 0, 100)
	if entero(crudo.version, 1, 1, 1e6) < 9 then -- hasta la versión 8 cada cofre vacío sumaba 5%, y con 18 ya era seguro: lo que llevaba juntado vale lo mismo
		p.secos = if p.secos >= 18 then Config.PrimerCofre else p.secos * 5
	end
	for _, familia in Config.OrdenPases do
		p.finales[familia] = if tabla("finales")[familia] == true then true else nil
	end
	for jefe, piezas in Config.Equipo do
		for puesto in piezas do
			local id = puesto .. "|" .. jefe
			if tabla("equipo")[id] == true then
				p.equipo[id] = true
				if tabla("puesto")[puesto] == jefe then
					p.puesto[puesto] = jefe
				end
			end
		end
	end
	for _, jefe in Runas.Orden do
		local nivel = entero(tabla("runas")[jefe], 0, 0, Runas.Maximo)
		if nivel > 0 then
			p.runas[jefe] = nivel
		end
		p.faltas[jefe] = entero(tabla("faltas")[jefe], 0, 0, 1000)
	end
	for i = 1, Runas.lugares(p.nivel) do -- sólo en lugares abiertos, con runas que tengas y sin repetir
		local jefe = tabla("ranuras")[i]
		if type(jefe) == "string" and p.runas[jefe] and not table.find(p.ranuras, jefe) then
			p.ranuras[i] = jefe
		end
	end
	local cria = crudo.mascota
	p.mascota = if cria == "" then "" -- la guardó
		elseif type(cria) == "string" and Mascotas.Todas[cria] and (p.vencidos[cria] or 0) > 0 then cria
		else Mascotas.mejor(p.vencidos) or "" -- ya había vencido jefes antes de que hubiera mascotas: sale la del más difícil
	local ajustes = tabla("ajustes")
	if Config.meme(ajustes.meme) then
		p.ajustes.meme = ajustes.meme
	end
	p.ajustes.musica = ajustes.musica ~= false
	p.ajustes.destellos = ajustes.destellos ~= false
	p.ajustes.oirMemes = ajustes.oirMemes ~= false
	p.ajustes.idioma = if type(ajustes.idioma) == "string" and Config.Idiomas[ajustes.idioma] then ajustes.idioma else ""
	p.mision = entero(crudo.mision, 1, 1, #Config.Misiones)
	-- Desde la versión 85 se guarda cuál es por su nombre. En las partidas de antes sólo venía su lugar en la lista, y las misiones que se
	-- metieron después recorren ésa y las que siguen. { desde qué versión, en qué lugar }
	local suya = if type(enQueMision) == "string" then Config.mision(enQueMision) else nil
	local lugar = if suya then table.find(Config.Misiones, suya) else nil
	if lugar then
		p.mision = lugar
	end
	for _, x in if lugar then {} else { { 3, 11 }, { 4, 13 }, { 5, 14 }, { 6, 15 }, { 7, 16 }, { 8, 1 }, { 8, 10 } } do -- el Autómata, el Fénix, el Leviatán, el Dragón, el Dios, hablar con el cazador, evolucionar
		if entero(crudo.version, 1, 1, 1e6) < x[1] and p.mision >= x[2] then
			p.mision = math.min(p.mision + 1, #Config.Misiones)
		end
	end
	p.avance = entero(crudo.avance, 0, 0, Config.Misiones[p.mision].meta or 1)
	p.novedades = entero(crudo.novedades, 0, 0, #Novedades) -- quien jugó antes de que hubiera nota no ha visto ninguna
	p.evoluciones = entero(crudo.evoluciones, 0, 0, 1e6)
	p.hechos = entero(crudo.hechos, 0, 0, 1e6)
	p.diario = entero(crudo.diario, 0, 0, 1e6)
	local trabajo = Trabajos.leer(crudo.trabajo)
	if trabajo then
		p.trabajo, p.trabajoVa = trabajo.id, entero(crudo.trabajoVa, 0, 0, trabajo.meta - 1)
	end
	p.victorias = entero(crudo.victorias, 0, 0, 1e9)
	local gastados = 0
	if type(crudo.atributos) == "table" then
		for _, nombre in Config.Atributos do
			p.atributos[nombre] = entero(crudo.atributos[nombre], 0, 0, Config.TopeAtributo)
			gastados += p.atributos[nombre]
		end
	end
	-- Sólo quien hizo el juego, o alguien a quien le prestó nivel, llega a tener esto (ver server/Pruebas). Su partida normal pasa por la misma revisión.
	if crudo.prueba == "todo" or crudo.prueba == "libre" or crudo.prueba == "no" or crudo.prueba == "prestado" then
		p.prueba = crudo.prueba
	end
	if Datos.probando(p) and type(crudo.antes) == "table" then
		p.antes = Datos.copia(crudo.antes)
	end
	local total = Datos.puntosEnTotal(p) -- los libres se calculan: nunca hay más de los que da tu nivel
	if gastados > total then
		p.atributos = Datos.sinPuntos()
		gastados = 0
	end
	p.puntos = total - gastados
	if type(crudo.cofres) == "table" then
		for id, hora in crudo.cofres do
			if type(id) == "string" then
				p.cofres[id] = entero(hora, 0, 0, os.time() + 3600)
			end
		end
	end
	local function equipada(familia: any, tipo: string): string?
		return if type(familia) == "string" and p.reliquias[familia] and Habilidades.Familias[familia].tipo == tipo then familia else nil
	end
	p.arma = equipada(crudo.arma, "arma") or "Espada"
	p.poder = equipada(crudo.poder, "poder") or ""
	return p
end

-- ¿Está jugando con las ayudas de prueba, o con nivel prestado? Su partida de verdad espera en `antes`.
function Datos.probando(p: Partida): boolean
	return p.prueba == "todo" or p.prueba == "libre" or p.prueba == "prestado"
end
-- Una copia aparte, como partida normal.
function Datos.copia(p: any): Partida
	local c = Datos.normalizar(p, nil)
	c.prueba, c.antes = "", nil
	return c
end

local function clave(userId: number): string
	return "User_" .. userId
end

-- A quién pertenece el dato. En la prueba de Studio con varios jugadores los números son negativos: de ésos no se dice nada.
local function duenos(userId: number): { number }?
	return if userId > 0 then { userId } else nil
end

local enFila: { [number]: number } = {} -- escrituras sin terminar de cada jugador
local pendientes = 0 -- partidas abriéndose o guardándose
local cerrando = false -- el servidor se está apagando

-- Devuelve la partida y si se podrá guardar (false = no se pudo abrir la suya: ésta es una en blanco). Lo tercero, por qué no se pudo: «atrasado»
-- (la guardó una versión más nueva del juego), «fila» (lo último que jugó aquí todavía no se guarda) o nada (Roblox, u otro servidor que la tiene).
-- Mientras insiste, `avisa` dice qué espera: a «roblox» o a que otro servidor la suelte («ocupada»).
local function abrirla(userId: number, sigueAqui: () -> boolean, avisa: (string) -> ()): (Partida, boolean, string?)
	local store = almacen
	if not store then
		return Datos.nueva(), false, nil
	end
	local desde, espera, fallas = os.clock(), 1, 0
	local function vale(): boolean -- ¿todavía vale la pena esperarla?
		return sigueAqui() and not cerrando and os.clock() - desde < PACIENCIA
	end
	-- Si salió y volvió enseguida a este mismo servidor, su último guardado puede seguir en la fila.
	while (enFila[userId] or 0) > 0 do
		if not vale() then
			return Datos.nueva(), false, "fila"
		end
		task.wait(0.1)
	end
	while true do
		local ocupada, atrasado = false, false
		local ok, resultado = pcall(function()
			return (store :: any):UpdateAsync(clave(userId), function(viejo: any)
				local registro = if type(viejo) == "table" then viejo else {}
				local c = registro.candado
				ocupada = type(c) == "table" and c.servidor ~= SERVIDOR and type(c.hora) == "number" and os.time() - c.hora < CANDADO_VENCE
				atrasado = type(registro.version) == "number" and registro.version > VERSION and VERSION > 0
				if ocupada or atrasado then
					return nil
				end
				registro.candado = { servidor = SERVIDOR, hora = os.time() }
				registro.ultimo = SERVIDOR -- quién la abrió por última vez: se queda anotado aunque ya haya soltado el candado
				return registro, duenos(userId)
			end)
		end)
		if ok and atrasado then
			return Datos.nueva(), false, "atrasado"
		end
		if ok and not ocupada then
			if fallas > 0 then
				warn(`[Testigo] una partida tardó {math.round(os.clock() - desde)} s en abrirse: {fallas} intentos fallidos`)
			end
			local registro: any = if type(resultado) == "table" then resultado else {}
			return Datos.normalizar(registro.datos, registro.mision), true, nil
		end
		fallas += 1
		if not ok and fallas <= 3 then
			warn("[Datos] No se pudo cargar:", resultado)
		end
		if RunService:IsStudio() or not vale() then
			break
		end
		avisa(if ok then "ocupada" else "roblox")
		task.wait(espera)
		espera = math.min(espera + 1, 4)
		if not sigueAqui() then
			break -- se fue mientras esperaba: si ya volvió, su nueva entrada carga por su cuenta
		end
	end
	return Datos.nueva(), false, nil
end
function Datos.cargar(userId: number, sigueAqui: () -> boolean, avisa: (string) -> ()): (Partida, boolean, string?)
	pendientes += 1 -- quien entra y se sale enseguida no debe dejar puesto su candado: el servidor que se apaga también espera a ésta
	local partida, sePudo, porque = abrirla(userId, sigueAqui, avisa)
	pendientes -= 1
	return partida, sePudo, porque
end

-- Lo de siempre se intenta pocas veces, porque se repite pronto solo. Lo último ya no se repite: se insiste estos segundos, o lo que Roblox deje si
-- el servidor se está apagando.
local INTENTOS, AL_SALIR = 2, 170
local turno: { [number]: thread | boolean } = {}
local cerrados: { [number]: boolean } = {}

function Datos.abrir(userId: number)
	cerrados[userId] = nil
end

-- soltar = true al salir: guarda y libera el candado para el siguiente servidor. Contesta si de verdad quedó escrita; y si no, si fue porque otro
-- servidor ya la abrió.
-- Sin partida, sólo suelta el candado: lo guardado no se toca. Con nivel prestado se guarda la suya, nunca la prestada: esa se acaba al salir.
function Datos.guardar(userId: number, partida: Partida?, soltar: boolean): (boolean, boolean)
	local store = almacen
	if not store or cerrados[userId] then
		return false, false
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
	local exito, ajena = false, false
	-- La fila no respeta quién llegó primero: si mientras esperaba ya se guardó la de salida, ésta no se escribe (volvería a poner el candado).
	local veces = if soltar then math.huge elseif cerrados[userId] then 0 else INTENTOS
	local intento, desde = 0, os.clock()
	while intento < veces and os.clock() - desde < AL_SALIR do
		intento += 1
		local ok, err = pcall(function()
			(store :: any):UpdateAsync(clave(userId), function(viejo: any)
				local registro = if type(viejo) == "table" then viejo else {}
				local c = registro.candado
				ajena = type(c) == "table" and c.servidor ~= SERVIDOR or registro.ultimo ~= nil and registro.ultimo ~= SERVIDOR
				if ajena then
					return nil -- otro servidor tiene la partida, o ya la abrió, la jugó y la soltó mientras aquí se insistía: no la pisamos
				end
				if partida then
					local suya = if partida.prueba == "prestado" and partida.antes then partida.antes else partida
					registro.datos, registro.version = suya, VERSION
					registro.mision = Config.Misiones[suya.mision].id
				end
				registro.candado = if soltar then nil else { servidor = SERVIDOR, hora = os.time() }
				return registro, duenos(userId)
			end)
		end)
		if ok then
			exito = not ajena
			break
		end
		if intento <= 3 then
			warn("[Datos] No se pudo guardar:", err)
		end
		if intento < veces then
			task.wait(math.min(intento, if cerrando then 3 else 6)) -- apagándose quedan menos de 30 s: se insiste más seguido
		end
	end
	turno[userId] = nil
	pendientes -= 1
	enFila[userId] = if enFila[userId] > 1 then enFila[userId] - 1 else nil
	return exito, ajena
end

-- Al apagarse el servidor: espera a que terminen todas las partidas que se estén guardando o abriendo. (Roblox lo apaga a los 30 s, haya terminado o no.)
function Datos.esperarPendientes(segundos: number)
	cerrando = true
	local limite = os.clock() + segundos
	while pendientes > 0 and os.clock() < limite do
		task.wait(0.1)
	end
end

return Datos
