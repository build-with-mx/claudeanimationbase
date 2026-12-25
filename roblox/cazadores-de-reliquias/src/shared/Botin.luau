--!strict
-- Rarezas y probabilidades. Los mismos números que se usan para sortear se muestran al jugador.
local Config = require(script.Parent:WaitForChild("Config"))
local Runas = require(script.Parent:WaitForChild("Runas"))

local Botin = {}

export type Rareza = {
	nombre: string, icono: string, color: Color3,
	dano: number, -- multiplicador de daño
	espera: number, -- multiplicador del tiempo de recarga
	robaVida: number, -- fracción del daño que te cura
	quema: number, -- daño extra por segundo durante 3 s
	venta: number, -- monedas si te sale repetida
	extra: string,
}

Botin.Rarezas = {
	{ nombre = "Común", icono = "⚪", color = Color3.fromRGB(200, 200, 200), dano = 1, espera = 1, robaVida = 0, quema = 0, venta = 10, extra = "" },
	{ nombre = "Raro", icono = "🔵", color = Color3.fromRGB(70, 140, 255), dano = 1.1, espera = 1, robaVida = 0, quema = 0, venta = 25, extra = "+10% de daño" },
	{ nombre = "Épico", icono = "🟣", color = Color3.fromRGB(170, 80, 255), dano = 1.2, espera = 1, robaVida = 0, quema = 0, venta = 70, extra = "+20% de daño" },
	{ nombre = "Legendario", icono = "🟡", color = Color3.fromRGB(255, 200, 40), dano = 1.32, espera = 0.95, robaVida = 0, quema = 0, venta = 200, extra = "+32% de daño · recarga 5% antes" },
	{ nombre = "Mítico", icono = "🔴", color = Color3.fromRGB(255, 70, 110), dano = 1.45, espera = 0.9, robaVida = 0, quema = 0, venta = 600, extra = "+45% de daño · recarga 10% antes" },
	{ nombre = "Secreto", icono = "🟢", color = Color3.fromRGB(60, 255, 200), dano = 1.6, espera = 0.9, robaVida = 0.05, quema = 0, venta = 1500, extra = "+60% de daño · recarga 10% antes · te cura al golpear" },
	{ nombre = "Divino", icono = "🌟", color = Color3.fromRGB(255, 250, 200), dano = 1.75, espera = 0.88, robaVida = 0.09, quema = 0, venta = 3000, extra = "+75% de daño · recarga 12% antes · te cura más al golpear" },
	{ nombre = "Infernal", icono = "🔥", color = Color3.fromRGB(255, 60, 0), dano = 1.9, espera = 0.85, robaVida = 0, quema = 3, venta = 6000, extra = "+90% de daño · recarga 15% antes · quema lo que golpea" },
} :: { Rareza }

-- Porcentajes en el orden de Rarezas. Cada fila suma 100.
Botin.Tablas = {
	Comun = { 70, 24, 5, 0.85, 0.1, 0.03, 0.015, 0.005 },
	Raro = { 35, 43, 17, 3.9, 0.8, 0.2, 0.07, 0.03 },
	Infernal = { 0, 45, 35, 15, 3.5, 1, 0.3, 0.2 },
	JefePiedra = { 0, 50, 32, 13, 3.5, 1, 0.3, 0.2 },
	JefeAlba = { 0, 41, 36, 16.5, 4.7, 1.25, 0.35, 0.2 },
	JefeFaraon = { 0, 30, 40, 21, 6.5, 1.8, 0.45, 0.25 },
	JefeAutomata = { 0, 21, 40, 26.5, 8.7, 2.7, 0.7, 0.4 },
	JefeGuerra = { 0, 12, 40, 32, 11, 3.6, 0.9, 0.5 },
	JefeFenix = { 0, 7, 38, 36, 12.5, 4.7, 1.15, 0.65 },
	JefeLeviatan = { 0, 3, 35, 39, 14.7, 6, 1.45, 0.85 },
	JefeDragon = { 0, 1, 31, 41, 17, 7.3, 1.7, 1 },
} :: { [string]: { number } }

local PRIMERA_ALTA = 4 -- Legendario: de aquí para arriba ayuda la suerte

-- Los porcentajes de una tabla con tu suerte: las altas se multiplican y lo que ganan (o pierden) sale de las de abajo,
-- en proporción a lo que tiene cada una. Con suerte 1 es la tabla tal cual.
function Botin.conSuerte(tabla: string, suerte: number): { number }
	local filas = table.clone(Botin.Tablas[tabla])
	local altas, bajas = 0, 0
	for i, p in filas do
		if i >= PRIMERA_ALTA then
			altas += p
		else
			bajas += p
		end
	end
	if suerte == 1 or altas <= 0 or bajas <= 0 then
		return filas
	end
	local sube = math.clamp(suerte, 0, 100 / altas)
	local queda = math.max(0, 100 - altas * sube) / bajas
	for i, p in filas do
		filas[i] = p * (if i >= PRIMERA_ALTA then sube else queda)
	end
	return filas
end

-- `azar` es un número en [0, 1).
function Botin.sortear(tabla: string, azar: number, suerte: number?): number
	local filas = Botin.conSuerte(tabla, suerte or 1)
	local resto = azar * 100
	local ultima = 1
	for i, p in filas do
		if p > 0 then
			ultima = i
			if resto < p then
				return i
			end
			resto -= p
		end
	end
	return ultima
end

-- Un objeto se guarda como "Espada|3" (familia y número de rareza): así no se puede duplicar.
function Botin.clave(familia: string, rareza: number): string
	return familia .. "|" .. rareza
end

function Botin.leer(clave: string): (string?, number)
	local familia, r = string.match(clave, "^(%a+)|(%d)$")
	local n = tonumber(r)
	if familia and n and Botin.Rarezas[n] then
		return familia, n
	end
	return nil, 0
end

-- ===== Lo que deja un jefe =====
-- Del más valioso al menos: si salen más de Config.Jefe.TopePremios, se quedan los primeros. Aparte puede caer un "objeto".
Botin.Premios = { "runa", "poder", "equipo", "reliquia" }

-- Lo que multiplica tu suerte por cómo peleaste: `parte` es tu daño entre el de todos los participantes.
function Botin.merito(parte: number, participantes: number, mejor: boolean, sobrado: boolean): number
	local merito = 1
	if participantes > 1 then
		local g = Config.Jefe.Grupo -- quien hace su parte justa queda en ×1
		merito = if mejor then g.Mejor else math.clamp(g.Piso + (1 - g.Piso) * parte * participantes, g.Piso, g.Techo)
	end
	return if sobrado then math.min(merito, 1) else merito
end

export type Tiradas = { runa: number, poder: number, equipo: number, reliquia: number } -- en %

-- Tus probabilidades contra `jefe`, ya con tu suerte (0 = no entra al sorteo). La de la reliquia normal sólo cuenta
-- cuando no sale su poder. `ganada`: es un arma viva y todavía no es tuya: vencerla es ganársela.
function Botin.tiradas(jefe: string, suerte: number, intentos: number, faltas: number, nivelRuna: number, faltaEquipo: boolean, ganada: boolean?): Tiradas
	local function con(p: number): number
		return math.min(Config.Jefe.TopeProbabilidad, p * suerte)
	end
	return {
		runa = if Runas.Todas[jefe] and nivelRuna < Runas.Maximo then con(Runas.cae(jefe, faltas)) else 0,
		poder = if ganada then 100 else con(Config.Jefe.ProbabilidadPropia + intentos * Config.Jefe.SuertePorIntento),
		equipo = if faltaEquipo then con(Config.ProbabilidadEquipo) else 0,
		reliquia = con(Config.Jefe.ProbabilidadReliquia),
	}
end

-- Nunca suelta todo: de lo que salió se quedan los más valiosos.
local function recortar(salio: { [string]: boolean }): { [string]: boolean }
	local toca, n = {}, 0
	for _, premio in Botin.Premios do
		if salio[premio] and n < Config.Jefe.TopePremios then
			toca[premio] = true
			n += 1
		end
	end
	return toca
end

-- El sorteo de una persona: lo que le toca de Botin.Premios y si además cae un "objeto". Nunca queda vacío.
function Botin.repartir(t: Tiradas, azar: () -> number): { [string]: boolean }
	local salio: { [string]: boolean } = {}
	for _, premio in Botin.Premios do
		if not (premio == "reliquia" and salio.poder) then
			salio[premio] = azar() * 100 < (t :: any)[premio]
		end
	end
	local toca = recortar(salio)
	toca.objeto = next(toca) == nil or azar() * 100 < Config.Jefe.ProbabilidadObjeto
	return toca
end

-- El % con que de verdad te llega cada cosa, contando el tope (todos los casos, cada uno con su peso). Es lo que se enseña.
function Botin.reales(t: Tiradas): { [string]: number }
	local reales = { runa = 0, poder = 0, equipo = 0, reliquia = 0, objeto = 0 }
	local salio: { [string]: boolean } = {}
	local function caso(i: number, peso: number)
		if peso <= 0 then
			return
		end
		local premio = Botin.Premios[i]
		if not premio then
			local toca = recortar(salio)
			for que in toca do
				(reales :: any)[que] += peso * 100
			end
			reales.objeto += peso * (if next(toca) == nil then 100 else Config.Jefe.ProbabilidadObjeto)
			return
		end
		local p = if premio == "reliquia" and salio.poder then 0 else (t :: any)[premio] / 100
		salio[premio] = true
		caso(i + 1, peso * p)
		salio[premio] = false
		caso(i + 1, peso * (1 - p))
	end
	caso(1, 1)
	return reales
end

return Botin
