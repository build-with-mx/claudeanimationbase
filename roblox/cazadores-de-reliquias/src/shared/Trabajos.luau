--!strict
-- Los encargos del viejo cazador: trabajos cortos que no se acaban, a la medida de tu nivel. Te ofrece tres y tomas uno; al cumplirlo se
-- cobra solo, esté uno donde esté, y ya hay otros tres. Cada Config.Encargos.Sellos, un cofre de regalo.
-- Aquí sólo se dice qué piden y qué pagan: la cuenta la lleva server/Misiones. Nunca pagan experiencia de armas ni poderes (sólo se gana
-- usándolos) y ninguno pide pelear contra otros jugadores.
local Config = require(script.Parent:WaitForChild("Config"))

local Trabajos = {}
export type Trabajo = {
	id: string, -- "caza|Momia|8": clase, a quién y cuántos. Así se guarda en la partida
	clase: string, -- "caza", "arma", "poder", "cofres", "esquiva" o "jefe"
	tipo: string, -- a quién; en los que no piden a alguien, el enemigo de tu nivel: por él se sabe cuánto pagan
	desde: number, -- de qué nivel para arriba cuenta cada enemigo
	meta: number,
	nombre: string, texto: string, icono: string,
	exp: number, monedas: number,
}

local PRESA: { [string]: string } = {
	Saqueador = "saqueadores", Centinela = "centinelas", Espiritu = "espíritus", Momia = "momias", Chacal = "chacales", Esqueleto = "esqueletos", Brujo = "brujos",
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
	local clase, tipo, cuantos = string.match(id, "^(%l+)|(%a+)|(%d+)$")
	local c = CLASES[clase or ""]
	local info = Config.Enemigos[tipo or ""]
	local meta = tonumber(cuantos)
	if not c or not clase or not tipo or not info or not meta or meta < 1 or meta > TOPE or (info.jefe ~= nil) ~= (clase == "jefe") then
		return nil
	end
	local deJefe = clase == "jefe"
	local desde = if clase == "arma" or clase == "poder" then desdeQue(tipo) else 1
	return {
		id = id, clase = clase, tipo = tipo, desde = desde, meta = meta, nombre = c.nombre, icono = c.icono or tipo,
		texto = if deJefe then `Vence otra vez {Config.alJefe(tipo)}` elseif clase == "caza" then string.format(c.texto, meta, Trabajos.presa(tipo)) elseif clase == "arma" or clase == "poder" then string.format(c.texto, meta, if desde > 1 then ` de nivel {desde} o más` else "") else string.format(c.texto, meta),
		exp = redondo(info.exp * meta * c.vale * (if deJefe then EXP_JEFE else EXP)),
		monedas = redondo(info.monedas * meta * c.vale * (if deJefe then MONEDAS_JEFE else MONEDAS)),
	}
end

-- ¿Ya hace encargos? Cuando vences al primer jefe.
function Trabajos.abiertos(vencio: (jefe: string) -> boolean): boolean
	return vencio(Config.Encargos.Abre)
end

local RUEDA = { "poder", "cofres", "arma", "esquiva" }
local CUANTOS: { [string]: number } = { caza = 8, arma = 8, poder = 8, cofres = 3, esquiva = 4 }
-- Los tres de ahora: una cacería, uno distinto y un jefe que ya venciste. Salen de tu nivel y de cuántos llevas hechos: son los mismos en tu
-- pantalla y en el servidor, y no cambian por salir y volver a entrar.
function Trabajos.ofertas(nivel: number, hechos: number, vencio: (jefe: string) -> boolean): { Trabajo }
	local campos: { string } = {} -- a quién caza alguien de su nivel, del más fuerte al más débil. Los de la zona roja no: ahí pegan los jugadores
	for _, c in Config.Campamentos do
		if not Config.dentro(Config.ZonaRoja, Vector3.new(c.x, 0, c.z)) and not table.find(campos, c.tipo) and (Config.Enemigos[c.tipo].nivel or 1) <= math.max(nivel, 1) then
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
	local claves = {
		`caza|{campos[hechos % math.min(2, #campos) + 1]}|{CUANTOS.caza}`,
		`{RUEDA[hechos % #RUEDA + 1]}|{campos[1]}|{CUANTOS[RUEDA[hechos % #RUEDA + 1]]}`,
	}
	if #jefes > 0 then
		table.insert(claves, `jefe|{jefes[hechos % #jefes + 1]}|1`)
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
