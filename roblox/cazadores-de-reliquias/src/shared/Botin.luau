--!strict
-- Categorías y probabilidades. Los mismos números que se usan para sortear se muestran al jugador.
local Config = require(script.Parent:WaitForChild("Config"))
local Habilidades = require(script.Parent:WaitForChild("Habilidades"))
local Runas = require(script.Parent:WaitForChild("Runas"))

local Botin = {}

export type Rareza = {
	nombre: string, icono: string, color: Color3,
	dano: number, -- multiplicador de daño
	espera: number, -- multiplicador del tiempo de recarga
	venta: number, -- monedas si te sale repetida
}

Botin.Rarezas = {
	{ nombre = "Común", icono = "⚪", color = Color3.fromRGB(200, 200, 200), dano = 1, espera = 1, venta = 10 },
	{ nombre = "Raro", icono = "🔵", color = Color3.fromRGB(70, 140, 255), dano = 1.1, espera = 1, venta = 25 },
	{ nombre = "Épico", icono = "🟣", color = Color3.fromRGB(170, 80, 255), dano = 1.2, espera = 1, venta = 70 },
	{ nombre = "Legendario", icono = "🟡", color = Color3.fromRGB(255, 200, 40), dano = 1.32, espera = 0.95, venta = 200 },
	{ nombre = "Mítico", icono = "🔴", color = Color3.fromRGB(255, 70, 110), dano = 1.45, espera = 0.9, venta = 600 },
	{ nombre = "Secreto", icono = "🟢", color = Color3.fromRGB(60, 255, 200), dano = 1.6, espera = 0.9, venta = 1500 },
	{ nombre = "Divino", icono = "🌟", color = Color3.fromRGB(255, 250, 200), dano = 1.75, espera = 0.88, venta = 3000 },
	{ nombre = "Infernal", icono = "🔥", color = Color3.fromRGB(255, 60, 0), dano = 1.9, espera = 0.85, venta = 6000 },
} :: { Rareza }

-- ===== El camino de cada reliquia =====
-- Todas suben los mismos 9 pasos, y en cada paso todas valen lo mismo. Lo que cambia es su TIPO: hasta qué categoría llega
-- (`tope` en Habilidades). De ahí ya no cambia de color: sigue como «Legendario +1, +2…» y en el paso 9 toma su forma final, con su
-- propio nombre. Su don despierta a medias en el paso 4 y entero en la forma final: es lo que hace distintos a los finales.
Botin.FINAL = 9
Botin.DESPIERTA = 4 -- el paso en que despierta el don
local FINAL = { dano = 2.05, espera = 0.85, venta = 9000 }

export type Tipo = { don: string, texto: string, numeros: Habilidades.Don }
local function don(x: { [string]: number }): Habilidades.Don
	return {
		recarga = x.recarga or 0, especial = x.especial or 0, energia = x.energia or 0, area = x.area or 0, alcance = x.alcance or 0,
		efecto = x.efecto or 0, jefes = x.jefes or 0, cura = x.cura or 0, quema = x.quema or 0,
	}
end
-- Por tope. Todos valen parecido: lo mide pruebas/finales.luau.
Botin.Tipos = {
	[4] = { don = "Maestría", texto = "Ataca más rápido y llega más lejos", numeros = don({ recarga = 0.13, alcance = 0.12 }) },
	[5] = { don = "Coloso", texto = "Abarca más y sus efectos duran más; a los jefes les pega más fuerte", numeros = don({ area = 0.2, efecto = 0.5, jefes = 0.15 }) },
	[6] = { don = "Manantial", texto = "Sus habilidades gastan menos energía y vuelven antes", numeros = don({ energia = 0.3, especial = 0.3 }) },
	[7] = { don = "Bendición", texto = "Cada golpe te devuelve vida", numeros = don({ cura = 0.15 }) },
	[8] = { don = "Brasa eterna", texto = "Lo que golpea sigue ardiendo", numeros = don({ quema = 0.15 }) },
} :: { [number]: Tipo }

local mitades: { [number]: Habilidades.Don } = {}
for tope, tipo in Botin.Tipos do
	local m: { [string]: number } = {}
	for que, n in tipo.numeros :: any do
		m[que] = n / 2
	end
	mitades[tope] = don(m)
end

-- Una reliquia en su paso (1 a 9): cómo se llama, cómo se ve y cuánto vale.
export type Suya = {
	nombre: string, icono: string, color: Color3, dano: number, espera: number, venta: number,
	gema: number, -- el dibujo de su categoría (1 a 8)
	mas: number, -- cuántos pasos lleva después de su tope (0 = ninguno)
	final: boolean,
	don: Habilidades.Don?, -- nil = todavía no despierta
}
local suyas: { [string]: { Suya } } = {}
for familia, f in Habilidades.Familias do
	local lista: { Suya } = {}
	for paso = 1, Botin.FINAL do
		local final = paso == Botin.FINAL
		local gema = math.min(paso, f.tope)
		local r, vale = Botin.Rarezas[gema], if final then FINAL else Botin.Rarezas[paso]
		local mas = if final then 0 else paso - gema
		lista[paso] = {
			nombre = if final then "Forma final" elseif mas > 0 then `{r.nombre} +{mas}` else r.nombre,
			icono = if final then "⭐" else r.icono, color = r.color, dano = vale.dano, espera = vale.espera, venta = vale.venta,
			gema = gema, mas = mas, final = final,
			don = if final then Botin.Tipos[f.tope].numeros elseif paso >= Botin.DESPIERTA then mitades[f.tope] else nil,
		}
	end
	suyas[familia] = lista
end
function Botin.de(familia: string, paso: number): Suya
	return suyas[familia][math.clamp(paso, 1, Botin.FINAL)]
end
-- Los números de uno de sus ataques, con su rework y su don.
function Botin.con(familia: string, h: Habilidades.Habilidad, paso: number, rework: number): Habilidades.Habilidad
	return Habilidades.con(h, rework, Botin.de(familia, paso).don)
end
-- Cómo se llama hoy: en su forma final tiene nombre propio.
function Botin.titulo(familia: string, paso: number): string
	local f = Habilidades.Familias[familia]
	return if paso >= Botin.FINAL then f.forma else f.nombre
end
local function porciento(n: number): string
	return `{math.floor(n * 100 + 0.5)}%`
end
-- Lo que gana por su paso, en un renglón.
function Botin.ventajas(familia: string, paso: number): string
	local s, partes = Botin.de(familia, paso), {}
	if s.dano > 1 then
		table.insert(partes, `+{porciento(s.dano - 1)} de daño`)
	end
	if s.espera < 1 then
		table.insert(partes, `recarga {porciento(1 - s.espera)} antes`)
	end
	return table.concat(partes, " · ")
end
-- Los números de su don, en un renglón ("" si todavía duerme).
function Botin.don(familia: string, paso: number): string
	local d, partes = Botin.de(familia, paso).don, {}
	if not d then
		return ""
	end
	local function pon(n: number, antes: string, despues: string)
		if n > 0 then
			table.insert(partes, `{antes}{porciento(n)}{despues}`)
		end
	end
	pon(d.recarga, "ataques ", " más seguidos")
	pon(d.alcance, "alcance +", "")
	pon(d.area, "área +", "")
	pon(d.efecto, "efectos +", "")
	pon(d.jefes, "+", " de daño a jefes")
	pon(d.energia, "energía −", "")
	pon(d.especial, "habilidades ", " antes")
	pon(d.cura, "te cura ", " de lo que pegas")
	pon(d.quema, "quema ", " de lo que pegas")
	return table.concat(partes, " · ")
end
-- Lo que pide la forja para el siguiente paso (nil = ya no sube ahí). Un exclusivo sube solo, junto con lo mejor que tengas ganado
-- jugando; su forma final cuesta lo mismo que el camino entero de las demás.
local entero: Config.Evolucion = { nivel = 0, esencias = 0, monedas = 0 }
for _, x in Config.Reliquia.Evolucion do
	entero.nivel = math.max(entero.nivel, x.nivel)
	entero.esencias += x.esencias
	entero.monedas += x.monedas
end
function Botin.siguiente(familia: string, paso: number): Config.Evolucion?
	if Habilidades.Familias[familia].origen == "pase" then
		return if paso == Botin.FINAL - 1 then entero else nil
	end
	return Config.Reliquia.Evolucion[paso + 1]
end
-- Las que pueden salir en cofres y como premio de cualquier jefe, en esa categoría.
function Botin.salen(rareza: number): { string }
	local lista = {}
	for _, familia in Habilidades.Orden do
		local f = Habilidades.Familias[familia]
		if not f.origen and f.tope >= rareza then
			table.insert(lista, familia)
		end
	end
	return lista
end

-- Porcentajes en el orden de Rarezas. Cada fila suma 100.
Botin.Tablas = {
	Comun = { 80, 17, 2.7, 0.25, 0.04, 0.007, 0.002, 0.001 },
	Raro = { 52, 37, 9.7, 1, 0.22, 0.05, 0.02, 0.01 },
	Infernal = { 0, 64, 30, 5, 0.8, 0.15, 0.03, 0.02 },
	JefePiedra = { 0, 50, 32, 13, 3.5, 1, 0.3, 0.2 },
	JefeAlba = { 0, 41, 36, 16.5, 4.7, 1.25, 0.35, 0.2 },
	JefeFaraon = { 0, 30, 40, 21, 6.5, 1.8, 0.45, 0.25 },
	JefeAutomata = { 0, 21, 40, 26.5, 8.7, 2.7, 0.7, 0.4 },
	JefeGuerra = { 0, 12, 40, 32, 11, 3.6, 0.9, 0.5 },
	JefeFenix = { 0, 7, 38, 36, 12.5, 4.7, 1.15, 0.65 },
	JefeLeviatan = { 0, 3, 35, 39, 14.7, 6, 1.45, 0.85 },
	JefeDragon = { 0, 1, 31, 41, 17, 7.3, 1.7, 1 },
	JefeDios = { 0, 0, 25, 42, 20, 9.5, 2.2, 1.3 },
} :: { [string]: { number } }

-- Qué tan probable es (en %) que un cofre del mapa traiga una reliquia. `secos`: cuántos lleva abiertos sin que le salga una; cada uno suma
-- siempre lo mismo (la suerte de las runas sólo multiplica lo que trae el cofre), y así el aviso y el menú dicen la verdad a todos.
function Botin.trae(tipo: string, secos: number, suerte: number): number
	return math.min(100, Config.Cofres[tipo].reliquia * suerte + secos * Config.SubeCofre)
end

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

-- Un objeto se guarda como "Espada|3" (familia y paso): así no se puede duplicar.
function Botin.clave(familia: string, rareza: number): string
	return familia .. "|" .. rareza
end

function Botin.leer(clave: string): (string?, number)
	local familia, r = string.match(clave, "^(%a+)|(%d)$")
	local n = tonumber(r)
	if familia and n and n >= 1 and n <= Botin.FINAL then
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
