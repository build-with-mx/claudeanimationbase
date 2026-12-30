--!strict
-- Los encargos del viejo cazador: trabajos cortos que no se acaban, a la medida de tu nivel. Te ofrece tres y tomas uno; al cumplirlo se
-- cobra solo, esté uno donde esté, y ya hay otros tres. Cada Config.Encargos.Sellos, un cofre de regalo.
-- Una vez al día, uno de los tres es el ENCARGO DEL DÍA: pide un poco más y regala el cofre él solo. Es el mismo para todos los de tu nivel y
-- cambia a la medianoche del centro de México. Quien falta un día no pierde nada: no hay racha ni cuenta regresiva.
-- Aquí sólo se dice qué piden y qué pagan: la cuenta la lleva server/Misiones. Nunca pagan experiencia de armas ni poderes (sólo se gana
-- usándolos) y ninguno pide pelear contra otros jugadores.
local Config = require(script.Parent:WaitForChild("Config"))

local Trabajos = {}
export type Trabajo = {
	id: string, -- "caza|Momia|8": clase, a quién y cuántos. Así se guarda en la partida. El del día lleva además su fecha: "caza|Momia|12|20833"
	clase: string, -- "caza", "arma", "poder", "cofres", "esquiva", "jefe" (ése) o "jefes" (los que sean)
	tipo: string, -- a quién; en los que no piden a alguien, el enemigo de tu nivel: por él se sabe cuánto pagan
	desde: number, -- de qué nivel para arriba cuenta cada enemigo
	meta: number,
	nombre: string, texto: string, icono: string,
	exp: number, monedas: number,
	dia: number?, -- el del día: de cuál (Trabajos.dia)
}

local PRESA: { [string]: string } = {
	Saqueador = "saqueadores", Centinela = "centinelas", Espiritu = "espíritus", Momia = "momias", Chacal = "chacales", Esqueleto = "esqueletos", Brujo = "brujos",
	LoboCristal = "lobos de cristal", Escarchado = "guerreros escarchados", Alfa = "lobos alfa",
}
function Trabajos.presa(tipo: string?): string
	return PRESA[tipo or ""] or "enemigos"
end

-- Cada clase: cómo se llama, qué pide, su dibujo y a cuántos de esos enemigos equivale cada uno (para pagarlo parejo).
local CLASES: { [string]: { nombre: string, texto: string, icono: string?, vale: number } } = {
	caza = { nombre = "Cacería", texto = "Vence a %d %s", vale = 1 },
	arma = { nombre = "Con tu arma", texto = "Vence a %d enemigos%s con tu ARMA", icono = "Fuerza", vale = 1 },
	poder = { nombre = "Con tu poder", texto = "Vence a %d enemigos%s con tu PODER", icono = "Poder", vale = 1 },
	cofres = { nombre = "Tesoros", texto = "Abre %d cofres de las ruinas", icono = "Cofre", vale = 3 },
	esquiva = { nombre = "Reflejos", texto = "Esquiva %d golpes justo a tiempo", icono = "Esquivar", vale = 1.5 },
	jefe = { nombre = "Revancha", texto = "", vale = 1 },
	jefes = { nombre = "Revancha", texto = "Vence a %d jefes, los que quieras", vale = 1 },
}
-- Paga por enemigos como `tipo`: los de dos campamentos más abajo ya no cuentan (si no, convendría ir por los de nivel 1).
local function desdeQue(tipo: string): number
	local suyo, otro = Config.Enemigos[tipo].nivel or 1, 1
	for _, e in Config.Enemigos do
		if not e.jefe and e.nivel and e.nivel < suyo then
			otro = math.max(otro, e.nivel)
		end
	end
	return otro
end
local EXP, MONEDAS = 0.5, 1 -- lo que paga de más por cada uno, contra lo que ya da vencerlo…
local EXP_JEFE, MONEDAS_JEFE = 0.4, 0.5 -- …y por un jefe
local TOPE = 30

local function redondo(n: number): number -- de 5 en 5
	return math.max(5, math.floor(n / 5 + 0.5) * 5)
end

-- El encargo que dice esa clave (nil: no es uno de verdad, o es de una versión que ya no existe).
function Trabajos.leer(id: unknown): Trabajo?
	if type(id) ~= "string" then
		return nil
	end
	local base, fecha = string.match(id, "^(.+)|(%d%d%d%d%d)$")
	local clase, tipo, cuantos = string.match(base or id, "^(%l+)|(%a+)|(%d+)$")
	local c = CLASES[clase or ""]
	local info = Config.Enemigos[tipo or ""]
	local meta = tonumber(cuantos)
	local deJefe = clase == "jefe" or clase == "jefes"
	if not c or not clase or not tipo or not info or not meta or meta < 1 or meta > TOPE or (info.jefe ~= nil) ~= deJefe then
		return nil
	end
	local desde = if clase == "arma" or clase == "poder" then desdeQue(tipo) else 1
	return {
		id = id, clase = clase, tipo = tipo, desde = desde, meta = meta, nombre = if fecha then "Encargo del día" else c.nombre, icono = c.icono or tipo, dia = tonumber(fecha),
		texto = if clase == "jefe" then `Vence otra vez {Config.alJefe(tipo)}` elseif clase == "caza" then string.format(c.texto, meta, Trabajos.presa(tipo)) elseif clase == "arma" or clase == "poder" then string.format(c.texto, meta, if desde > 1 then ` de nivel {desde} o más` else "") else string.format(c.texto, meta),
		exp = redondo(info.exp * meta * c.vale * (if deJefe then EXP_JEFE else EXP)),
		monedas = redondo(info.monedas * meta * c.vale * (if deJefe then MONEDAS_JEFE else MONEDAS)),
	}
end

-- ¿Ya hace encargos? Cuando vences al primer jefe.
function Trabajos.abiertos(vencio: (jefe: string) -> boolean): boolean
	return vencio(Config.Encargos.Abre)
end

-- Qué día es (cambia a las 6:00 UTC), y el del encargo que alguien todavía puede hacer hoy (nil: ya lo cobró). `ultimo`: el último que cobró.
function Trabajos.dia(ahora: number): number
	return (ahora - 6 * 3600) // 86400
end
function Trabajos.deHoy(ahora: number, ultimo: number): number?
	local hoy = Trabajos.dia(ahora)
	-- no todos los servidores traen la misma hora: en uno que va atrasado, el de ayer no se vuelve a ofrecer. Más adelante que mañana no puede ser
	return if hoy > ultimo or ultimo > hoy + 1 then hoy else nil
end
local SEMANA = { "poder", "caza", "jefes", "cofres", "arma", "esquiva", "jefe" } -- de jueves a miércoles
local CUANTOS_DIA: { [string]: number } = { caza = 12, arma = 12, poder = 12, cofres = 4, esquiva = 6, jefe = 1, jefes = 2 }

local RUEDA = { "poder", "cofres", "arma", "esquiva" }
local CUANTOS: { [string]: number } = { caza = 8, arma = 8, poder = 8, cofres = 3, esquiva = 4 }
-- Los tres de ahora: una cacería, uno distinto y un jefe que ya venciste. Salen de tu nivel y de cuántos llevas hechos: son los mismos en tu
-- pantalla y en el servidor, y no cambian por salir y volver a entrar. `dia` (Trabajos.deHoy): si falta el del día, va primero, en lugar del
-- que más se le parezca. `sinPoder`: todavía no tiene ninguno, así que no se le pide usarlo.
function Trabajos.ofertas(nivel: number, hechos: number, vencio: (jefe: string) -> boolean, dia: number?, sinPoder: boolean?): { Trabajo }
	local campos: { string } = {} -- a quién caza alguien de su nivel, del más fuerte al más débil. Los de la zona roja no: ahí pegan los jugadores. Uno que vive solo, tampoco
	for _, c in Config.Campamentos do
		if c.cuantos > 1 and not Config.dentro(Config.ZonaRoja, Vector3.new(c.x, 0, c.z)) and not table.find(campos, c.tipo) and (Config.Enemigos[c.tipo].nivel or 1) <= math.max(nivel, 1) then
			table.insert(campos, c.tipo)
		end
	end
	table.sort(campos, function(a: string, b: string): boolean
		return (Config.Enemigos[a].nivel or 1) > (Config.Enemigos[b].nivel or 1)
	end)
	local jefes: { string } = {} -- los tres más fuertes de los que ya venció. Alba no: a ella se llega por su piedra
	for i = #Config.OrdenJefes, 1, -1 do
		local tipo = Config.OrdenJefes[i]
		local jefe = Config.Enemigos[tipo].jefe
		if jefe and jefe.mision ~= "secreta" and vencio(tipo) and #jefes < 3 then
			table.insert(jefes, tipo)
		end
	end
	local otro = RUEDA[hechos % #RUEDA + 1]
	if sinPoder and otro == "poder" then
		otro = "arma"
	end
	local claves = { `caza|{campos[hechos % math.min(2, #campos) + 1]}|{CUANTOS.caza}`, `{otro}|{campos[1]}|{CUANTOS[otro]}` }
	if #jefes > 0 then
		table.insert(claves, `jefe|{jefes[hechos % #jefes + 1]}|1`)
	end
	if dia then
		local clase = SEMANA[dia % #SEMANA + 1]
		local deJefe = #jefes > 0 and (clase == "jefe" or clase == "jefes")
		clase = if deJefe or CUANTOS[clase] and not (sinPoder and clase == "poder") then clase else "caza"
		local sobra = 1
		for i, id in claves do
			if string.match(id, "^%l+") == (if deJefe then "jefe" else clase) then
				sobra = i
			end
		end
		table.remove(claves, sobra)
		table.insert(claves, 1, `{clase}|{if deJefe then jefes[1] else campos[1]}|{CUANTOS_DIA[clase]}|{dia}`)
	end
	local lista: { Trabajo } = {}
	for _, id in claves do
		local t = Trabajos.leer(id)
		if t then
			table.insert(lista, t)
		end
	end
	return lista
end

return Trabajos
