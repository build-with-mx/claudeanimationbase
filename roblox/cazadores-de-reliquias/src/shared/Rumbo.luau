--!strict
-- Qué te conviene hacer hoy, y a dónde va la flecha dorada: ir por el premio que te espera con el cazador; si no, el encargo que tomaste; si
-- no, la misión de ahora, dicha según tu nivel y lo que traes. Si el jefe que sigue todavía te queda grande, dice qué cazar y hasta qué
-- nivel; si aún no puedes evolucionar una reliquia o despertar un ataque, qué te falta para eso. El mapa del menú recomienda lo mismo.
-- Aquí sólo se decide: quien lo enseña es la pantalla (client/Interfaz, client/Dialogo y la hoja de MISIONES).
local Botin = require(script.Parent:WaitForChild("Botin"))
local Config = require(script.Parent:WaitForChild("Config"))
local Habilidades = require(script.Parent:WaitForChild("Habilidades"))
local Sitios = require(script.Parent:WaitForChild("Sitios"))
local Trabajos = require(script.Parent:WaitForChild("Trabajos"))

local Rumbo = {}
export type Yo = {
	mision: string, -- el id de la misión de ahora…
	lista: boolean, -- …ya hecha: su premio espera con el cazador
	trabajo: string, trabajoVa: number, -- el encargo que tomó ("" = ninguno) y cuánto lleva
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

local CHICOS = 3 -- con tantos niveles más que él, un campamento ya te queda chico: conviene más volver a vencer a un jefe
local LEJOS = 10 -- …que no sea de tantos niveles menos que tú

-- Cuál de esos campamentos: el más fuerte que ya aguantas (o de ese enemigo) y, entre iguales, el que te quede más cerca. Nunca uno de la
-- zona roja, ni el de uno que vive solo: para ganar niveles se tendría que esperar a que regrese.
local function campamento(nivel: number, pos: Vector3?, tipo: string?): Sitios.Sitio
	local mejor: Sitios.Sitio, cerca = Sitios.Todos[1], math.huge
	for _, s in Sitios.Todos do
		if s.clase == "campamento" and not s.roja and s.nivel <= math.max(nivel, 1) and (if tipo then s.tipo == tipo else s.cuantos ~= 1) then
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
	return { texto = `Caza {Trabajos.presa(s.tipo)} hasta el nivel {pide} para retar {Config.alJefe(tipo)} {lleva}`, va = s.id }
end

export type Forja = { familia: string, paso: number, nivel: number, pide: number, esencias: number, monedas: number, listo: boolean }
-- Lo que se hace en la forja pide usar esa reliquia hasta cierto nivel, esencias y monedas. De las dos que traes, la que está más cerca de
-- lograrlo y qué le falta. `que`: "evolucionar" (subir de categoría) o "rework" (despertar su primer ataque).
function Rumbo.forja(yo: Yo, que: string): Forja?
	local mejor: Forja? = nil
	for _, r in yo.trae do
		local pide, esencias, monedas = Config.nivelQuePide(r.rareza, 1, 1), Config.Reliquia.Rework[1].esencias, Config.Reliquia.Rework[1].monedas
		if que == "evolucionar" then
			local s = Botin.siguiente(r.familia, r.rareza)
			if not s then
				continue -- ya no tiene a dónde subir
			end
			pide, esencias, monedas = s.nivel, s.esencias, s.monedas
		end
		local f: Forja = {
			familia = r.familia, paso = r.rareza, nivel = r.nivel, pide = pide, esencias = esencias, monedas = monedas,
			listo = r.nivel >= pide and yo.esencias >= esencias and yo.monedas >= monedas,
		}
		local m, falta = mejor, math.max(0, pide - r.nivel)
		local mFalta = if m then math.max(0, m.pide - m.nivel) else 0
		if not m or (if f.listo ~= m.listo then f.listo elseif falta ~= mFalta then falta < mFalta else f.monedas < m.monedas) then
			mejor = f
		end
	end
	return mejor
end
local function irALaForja(yo: Yo, que: string, pos: Vector3?): Paso?
	local f = Rumbo.forja(yo, que)
	if not f then
		return nil
	end
	local suya, evoluciona = Habilidades.tu(f.familia), que == "evolucionar"
	if f.nivel < f.pide then
		return { texto = `Usa {suya} hasta su nivel {f.pide} y podrás {if evoluciona then "evolucionar en la forja" else "hacerle un rework"} ({f.nivel}/{f.pide})`, va = entrena(yo, pos).id }
	elseif yo.esencias < f.esencias then
		local jefe: Sitios.Sitio? = nil -- las sueltan los jefes: el más fuerte de los que ya venciste
		for _, s in Sitios.Todos do
			if s.clase == "jefe" and s.tipo and s.nivel <= yo.nivel and yo.vencio(s.tipo) and (not jefe or s.nivel > jefe.nivel) then
				jefe = s
			end
		end
		if jefe and jefe.tipo then
			return { texto = `Consigue una esencia para {if evoluciona then "evolucionar" else "el rework de"} {suya}: vence otra vez {Config.alJefe(jefe.tipo)}`, va = jefe.id }
		end
	elseif yo.monedas < f.monedas then
		return { texto = `Junta {f.monedas} monedas para {if evoluciona then "evolucionar" else "el rework de"} {suya} en la forja ({yo.monedas}/{f.monedas})`, va = entrena(yo, pos).id }
	end
	return { texto = if evoluciona then `Evoluciona {suya} en la forja del refugio: sube de categoría` else `Haz el rework de un ataque de {suya} en la forja del refugio`, va = "Forja" }
end

-- En las ruinas y en el valle nevado hay campamentos y cofres de sobra: de ahí no te saca la flecha para buscarlos.
local function dondeHay(pos: Vector3?): boolean
	return pos ~= nil and (Config.dentro(Config.Ruinas, pos) or Config.dentro(Config.Nieve, pos))
end

-- Un encargo: lo que pide, cuánto llevas y a dónde ir. Los cofres se encuentran jugando: ahí la flecha sólo lleva a las ruinas.
function Rumbo.encargo(yo: Yo, pos: Vector3?): Paso?
	local t = Trabajos.leer(yo.trabajo)
	if not t then
		return nil
	end
	local va: string? = nil
	if t.clase == "jefe" or t.clase == "jefes" then
		va = t.tipo
	elseif t.clase == "caza" then
		va = campamento(Config.NivelMaximo, pos, t.tipo).id
	elseif t.clase ~= "cofres" then
		va = campamento(yo.nivel, pos).id
	elseif not dondeHay(pos) then
		va = "EntradaRuinas"
	end
	return { texto = `Encargo: {string.lower(string.sub(t.texto, 1, 1))}{string.sub(t.texto, 2)}{if t.meta > 1 then ` ({yo.trabajoVa}/{t.meta})` else ""}`, va = va }
end

-- El paso que sigue. `pos`: dónde estás, si se sabe.
function Rumbo.paso(yo: Yo, pos: Vector3?): Paso
	if yo.lista then
		return { va = "Cazador" }
	end
	return Rumbo.encargo(yo, pos) or Rumbo.mision(yo, pos)
end
-- Lo mismo, sin contar premios ni encargos: qué toca en la misión de ahora.
function Rumbo.mision(yo: Yo, pos: Vector3?): Paso
	local m = Config.mision(yo.mision)
	if not m then
		return {}
	end
	if m.id == "cazar" or m.id == "usar" then -- primero a las ruinas y, ya ahí, al campamento
		return { va = if dondeHay(pos) then campamento(yo.nivel, pos).id else "EntradaRuinas" }
	elseif m.id == "subir" then
		return { texto = `Sube tu arma o tu poder a nivel 4: así abren más ataques ({math.min(math.max(yo.mejor("arma"), yo.mejor("poder")), 4)}/4)`, va = entrena(yo, pos).id }
	elseif m.id == "evolucionar" or m.id == "rework" then
		return irALaForja(yo, m.id, pos) or { va = m.objetivo }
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
