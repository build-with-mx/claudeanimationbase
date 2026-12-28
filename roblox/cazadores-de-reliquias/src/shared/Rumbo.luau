--!strict
-- Qué te conviene hacer hoy: la misión de ahora, dicha según tu nivel y lo que traes, y a dónde va la flecha dorada. Si el jefe que sigue
-- todavía te queda grande, dice qué cazar y hasta qué nivel; si aún no puedes despertar un ataque, qué te falta para eso. El mapa del menú
-- recomienda lo mismo. Aquí sólo se decide: quien lo enseña es la pantalla (client/Interfaz).
local Config = require(script.Parent:WaitForChild("Config"))
local Habilidades = require(script.Parent:WaitForChild("Habilidades"))
local Sitios = require(script.Parent:WaitForChild("Sitios"))

local Rumbo = {}
export type Yo = {
	mision: string, -- el id de la misión de ahora
	nivel: number, monedas: number, esencias: number,
	trae: { { familia: string, rareza: number, nivel: number } }, -- tu arma y tu poder de ahora, con el nivel de cada uno
	mejor: (tipo: string) -> number, -- el nivel de tu mejor "arma" o "poder"
	vencio: (jefe: string) -> boolean, -- ¿ya lo venciste alguna vez?
	vive: (jefe: string) -> boolean, -- ¿está en su arena ahora, o todavía no regresa?
}
export type Paso = {
	texto: string?, -- nil: lo que dice la misión, tal cual
	va: string?, -- a dónde: una marca del mapa ("EntradaTemplo") o el id de un lugar (Sitios). nil: a ninguno
}

local PRESA: { [string]: string } = {
	Saqueador = "saqueadores", Centinela = "centinelas", Espiritu = "espíritus", Momia = "momias", Chacal = "chacales", Esqueleto = "esqueletos", Brujo = "brujos",
}
local CHICOS = 3 -- con tantos niveles más que él, un campamento ya te queda chico: conviene más volver a vencer a un jefe
local LEJOS = 10 -- …que no sea de tantos niveles menos que tú

-- Cuál de esos campamentos: el más fuerte que ya aguantas y, entre iguales, el que te quede más cerca. Nunca uno de la zona roja.
local function campamento(nivel: number, pos: Vector3?): Sitios.Sitio
	local mejor: Sitios.Sitio, cerca = Sitios.Todos[1], math.huge
	for _, s in Sitios.Todos do
		if s.clase == "campamento" and not s.roja and s.nivel <= math.max(nivel, 1) then
			local d = if pos and s.punto then Vector3.new(pos.X - s.punto.X, 0, pos.Z - s.punto.Z).Magnitude else 0
			if mejor.clase ~= "campamento" or s.nivel > mejor.nivel or (s.nivel == mejor.nivel and d < cerca) then
				mejor, cerca = s, d
			end
		end
	end
	return mejor
end
-- Dónde ganar niveles hoy.
local function entrena(yo: Yo, pos: Vector3?): Sitios.Sitio
	local campo = campamento(yo.nivel, pos)
	if yo.nivel >= campo.nivel + CHICOS then
		local jefe: Sitios.Sitio? = nil
		for _, s in Sitios.Todos do
			if s.clase == "jefe" and s.tipo and s.nivel <= yo.nivel and s.nivel > yo.nivel - LEJOS and yo.vencio(s.tipo) and yo.vive(s.tipo) and (not jefe or s.nivel > jefe.nivel) then
				jefe = s
			end
		end
		return jefe or campo
	end
	return campo
end
local function presa(s: Sitios.Sitio): string
	return PRESA[s.tipo or ""] or "enemigos"
end

-- El lugar que más te conviene: el siguiente jefe que te falta vencer, si ya tienes su nivel y sabes dónde queda; si no, donde ganar niveles.
function Rumbo.conviene(yo: Yo, conoce: (s: Sitios.Sitio) -> boolean): string
	for _, s in Sitios.Todos do
		if s.clase == "jefe" and s.tipo and s.nivel <= yo.nivel and conoce(s) and not yo.vencio(s.tipo) then
			return s.id
		end
	end
	return entrena(yo).id
end

-- Todavía te faltan niveles para el jefe de esa misión.
local function subir(yo: Yo, tipo: string, pide: number, pos: Vector3?): Paso
	local s = entrena(yo, pos)
	local lleva = `({yo.nivel}/{pide})`
	if s.clase == "jefe" and s.tipo then
		return { texto = `Vence otra vez {Config.alJefe(s.tipo)}: al nivel {pide} sigue {Config.elJefe(tipo)} {lleva}`, va = s.id }
	end
	return { texto = `Caza {presa(s)} hasta el nivel {pide} para retar {Config.alJefe(tipo)} {lleva}`, va = s.id }
end
-- Despertar un ataque pide usar mucho esa reliquia, una esencia y monedas. Se ve con la que menos le falta de las dos que traes.
local function despertar(yo: Yo, pos: Vector3?): Paso?
	local costo = Config.Reliquia.Rework[1]
	local cual: { familia: string, rareza: number, nivel: number }? = nil
	local falta = math.huge
	for _, r in yo.trae do
		local f = Config.nivelQuePide(r.rareza, 1, 1) - r.nivel
		if f < falta then
			cual, falta = r, f
		end
	end
	if not cual then
		return nil
	end
	local suya = Habilidades.tu(cual.familia)
	if falta > 0 then
		return { texto = `Usa {suya} hasta su nivel {cual.nivel + falta} y podrás despertar un ataque ({cual.nivel}/{cual.nivel + falta})`, va = entrena(yo, pos).id }
	elseif yo.esencias < costo.esencias then
		local jefe: Sitios.Sitio? = nil -- las sueltan los jefes: el más fuerte de los que ya venciste
		for _, s in Sitios.Todos do
			if s.clase == "jefe" and s.tipo and s.nivel <= yo.nivel and yo.vencio(s.tipo) and (not jefe or s.nivel > jefe.nivel) then
				jefe = s
			end
		end
		if jefe and jefe.tipo then
			return { texto = `Consigue una esencia para despertar {suya}: vence otra vez {Config.alJefe(jefe.tipo)}`, va = jefe.id }
		end
	elseif yo.monedas < costo.monedas then
		return { texto = `Junta {costo.monedas} monedas para despertar un ataque de {suya} en la forja ({yo.monedas}/{costo.monedas})`, va = entrena(yo, pos).id }
	end
	return { texto = `Despierta un ataque de {suya} (Rework) en la forja del refugio`, va = "Forja" }
end

-- El paso que sigue. `pos`: dónde estás, si se sabe.
function Rumbo.paso(yo: Yo, pos: Vector3?): Paso
	local m: { id: string, texto: string, objetivo: string?, meta: number? }? = nil
	for _, x in Config.Misiones do
		if x.id == yo.mision then
			m = x
		end
	end
	if not m then
		return {}
	end
	if m.id == "cazar" or m.id == "usar" then -- primero a las ruinas y, ya ahí, al campamento
		return { va = if pos and Config.dentro(Config.Ruinas, pos) then campamento(yo.nivel, pos).id else "EntradaRuinas" }
	elseif m.id == "ambos" then
		local arma, poder = math.min(yo.mejor("arma"), 4), math.min(yo.mejor("poder"), 4)
		local va = entrena(yo, pos).id
		if arma < 4 and poder < 4 then
			return { texto = `Sube tu arma ({arma}/4) y tu poder ({poder}/4) a nivel 4 usándolos: así abren ataques`, va = va }
		end
		return { texto = `Sube tu {if arma < 4 then "arma" else "poder"} a nivel 4 usándol{if arma < 4 then "a" else "o"}: así abre más ataques ({math.min(arma, poder)}/4)`, va = va }
	elseif m.id == "rework" then
		return despertar(yo, pos) or { va = m.objetivo }
	end
	for _, tipo in Config.OrdenJefes do
		local jefe = Config.Enemigos[tipo].jefe
		if jefe and jefe.mision == m.id and m.id ~= "secreta" then
			if yo.nivel < jefe.nivel then
				return subir(yo, tipo, jefe.nivel, pos)
			elseif m.id == "dios" and not yo.vencio("JefeAlba") then -- su puerta pide los ocho sellos, y el de ella nadie te lo encarga
				return { texto = "Para abrir la puerta del Dios Olvidado falta un sello: el de Alba (menú → Mapa → Secretos)" }
			end
		end
	end
	return { va = m.objetivo }
end

return Rumbo
