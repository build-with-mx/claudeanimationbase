--!strict
-- «Qué te faltó»: al caer, debajo de «Caíste» sale lo que más te habría ayudado en esa pelea, según lo que de verdad hiciste: pociones que traías
-- y no tomaste (o que te alcanzaban y no llevabas), ataques fuertes que casi no sacaste, esquivas, niveles… Ante un jefe se turna con cómo se le gana (Config.TrucosJefe). Sólo
-- mira lo que pasa en tu aparato; Cliente le va contando.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Config"))

local Consejero = {}

export type Pelea = {
	nivel: number, suyo: number?, -- tu nivel y el de quien te venció (nil: no se sabe quién fue)
	jugador: boolean, jefe: string?, -- si fue otro jugador, o qué jefe (con ninguno de los dos, un enemigo chico)
	queda: number?, -- cuánto le quedaba al jefe de su vida (0 a 1)
	dura: number, fuertes: number, esquivas: number, bebidas: number, -- cuántos segundos duró y qué hiciste en ella
	abiertos: number, pociones: number, puntos: number, -- ataques fuertes que ya abriste, pociones de vida que traías y puntos sin repartir
	alcanza: number, -- para cuántas pociones de vida te alcanzan tus monedas
	pierde: string?, mejor: string?, -- la reliquia con que pegabas, si la suya le gana, y la otra que traías, si a ésa no
}

local CALMA = 10 -- segundos sin pegar ni que te peguen: lo que siga ya es otra pelea
local CORTA = 8 -- en una pelea más corta no dio tiempo de esquivar ni de sacar nada
local desde, ultimo = 0, -CALMA
local cuenta: { [string]: number } = { fuerte = 0, esquiva = 0, bebida = 0, arma = 0, poder = 0 }
local perdida, dolio = 0, -1 -- cuánta vida te han quitado en esta pelea (1 = una barra completa; si te curas puede ser más), y cuándo fue la última
local dicho = "" -- el último consejo: si hay otro que dar, no se repite
local tocan: { [string]: number } = {} -- cuál truco de cada jefe sigue

-- `que`: "dano" (pegaste o te pegaron), "arma" o "poder" (cada ataque, según con qué), "fuerte" (ataque 2, 3 o 4), "esquiva" o "bebida".
function Consejero.anota(que: string)
	local ahora = os.clock()
	if que == "dano" then
		if ahora - ultimo > CALMA then
			desde = ahora
			for k in cuenta do
				cuenta[k] = 0
			end
			if ahora - dolio > 1 then -- (el golpe con que empezó puede llegar antes que su aviso)
				perdida = 0
			end
		end
		ultimo = ahora
	else
		cuenta[que] += 1
	end
end
-- Te quitaron esa parte de tu vida.
function Consejero.duele(parte: number)
	local ahora = os.clock()
	if ahora - ultimo > CALMA and ahora - dolio > 1 then
		perdida = 0
	end
	perdida, dolio = perdida + parte, ahora
end
function Consejero.perdiste(): number
	return perdida
end
-- Sigues encerrado con el jefe: aunque se sumerja o vuele un buen rato y nadie pegue, es la misma pelea.
function Consejero.sigue()
	local ahora = os.clock()
	if ahora - ultimo <= CALMA then
		ultimo = ahora
	end
end
function Consejero.acaba() -- caíste o ganaste: lo que siga ya es otra
	ultimo = -CALMA
end
function Consejero.pelea(): (number, number, number, number) -- cuánto duró, y cuántos ataques fuertes, esquivas y bebidas
	local dura = if os.clock() - ultimo > CALMA then 0 else ultimo - desde -- lo que te tiró no fue una pelea (la lava…)
	return dura, cuenta.fuerte, cuenta.esquiva, cuenta.bebida
end
function Consejero.ataques(): (number, number) -- cuántos con el arma y cuántos con el poder
	return cuenta.arma, cuenta.poder
end

-- El primero que venga al caso, del que más ayuda al que menos. Contesta cuál es y qué dice.
function Consejero.elige(p: Pelea): (string, string?)
	local lista: { { string } } = {}
	local arriba = (p.suyo or 0) - p.nivel
	if p.jugador and arriba >= 5 then
		table.insert(lista, { "nivel", `Te lleva {arriba} niveles. Cuídate de los nombres en rojo.` })
	elseif arriba >= 3 and not p.jugador then
		table.insert(lista, { "nivel", if p.jefe then `Para vencer {Config.alJefe(p.jefe)} conviene ser nivel {p.suyo}: vas en {p.nivel}.` else `Ese enemigo es de nivel {p.suyo} y tú de {p.nivel}. Sube un poco y vuelve.` })
	end
	if p.pociones > 0 and p.bebidas == 0 and p.dura >= CORTA then
		table.insert(lista, { "pociones", if p.pociones == 1 then "Traías una poción de vida. Tómala a media pelea." else `Traías {p.pociones} pociones de vida. Tómalas a media pelea.` })
	elseif p.jefe and p.pociones == 0 and p.bebidas == 0 and p.alcanza > 0 and p.dura >= CORTA then -- contra un jefe, llevarlas casi duplica lo que aguantas
		table.insert(lista, { "comprar", if p.alcanza == 1 then "No traías pociones de vida. Te alcanza para una: menú → Tienda." else `No traías pociones de vida. Te alcanza para {p.alcanza}: menú → Tienda.` })
	end
	if p.abiertos > 0 and p.dura >= CORTA and p.fuertes < p.dura / 9 then
		table.insert(lista, { "fuertes", "Casi no usaste tus ataques fuertes. Sácalos en cuanto estén listos." })
	end
	if p.dura >= CORTA and p.esquivas < p.dura / 15 then
		table.insert(lista, { "esquivas", if p.jugador then "Casi no esquivaste. Muévete cuando veas venir su golpe." else "Casi no esquivaste. Hazte a un lado cuando el piso se marque." })
	end
	if p.pierde and p.mejor then
		table.insert(lista, { "elemento", `{p.pierde} le hace menos daño. Prueba con {p.mejor}.` })
	end
	if p.puntos > 0 then
		table.insert(lista, { "puntos", if p.puntos == 1 then "Tienes un punto sin repartir: menú → Héroe." else `Tienes {p.puntos} puntos sin repartir: menú → Héroe.` })
	end
	local trucos = if p.jefe then Config.TrucosJefe[p.jefe] else nil
	if p.jefe and trucos and (#lista == 0 or (dicho ~= "truco" and dicho ~= "")) then -- una vez lo que te faltó, otra cómo se le gana
		local n = tocan[p.jefe] or 1
		tocan[p.jefe], dicho = n % #trucos + 1, "truco"
		return dicho, trucos[n]
	end
	local cual = lista[1]
	if cual and cual[1] == dicho and lista[2] then
		cual = lista[2]
	end
	dicho = if cual then cual[1] else ""
	return dicho, if cual then cual[2] else nil
end

return Consejero
