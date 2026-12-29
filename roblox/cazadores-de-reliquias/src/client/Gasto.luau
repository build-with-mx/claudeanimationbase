--!strict
-- A cuál de nuestros programas se le va el tiempo en este aparato. Los que trabajan en todos los cuadros se miden solos; cuando el juego va
-- lento, el testigo (Cliente) dice cuánto se llevó cada uno, junto a lo que tardaron la tarjeta de video y el procesador. Así se sabe qué
-- aligerar, con lo que pasa en los celulares de verdad y no sólo en el simulador.
local Gasto = {}

-- Lo que se dibuja por primera vez en la partida (una imagen, una pieza): el aparato la tiene que preparar en ese momento, y a veces se nota.
local vistos: { [string]: boolean } = {}
local nuevos: { string } = {} -- desde el último corte
local recientes: { string } = {} -- los del corte anterior
function Gasto.estrena(nombre: string)
	if not vistos[nombre] then
		vistos[nombre] = true
		table.insert(nuevos, nombre)
	end
end
-- «6 (EstFaraonBrota, FxCintaArena…)»: lo que se acaba de estrenar.
function Gasto.estrenos(): string
	local n, dice = #recientes + #nuevos, {}
	for i = 1, math.min(n, 5) do
		dice[i] = if i <= #recientes then recientes[i] else nuevos[i - #recientes]
	end
	return if n == 0 then "nada" else `{n} ({table.concat(dice, ", ")}{if n > 5 then "…" else ""})`
end

local suma: { [string]: number } = {} -- segundos de cada uno desde el último corte
local cuadros = 0
local ultimo: { { que: string, ms: number } } = {} -- milésimas por cuadro en el último corte, del que más al que menos

-- Mide a mano: `desde` es el os.clock() de cuando empezó.
function Gasto.anota(que: string, desde: number)
	suma[que] = (suma[que] or 0) + os.clock() - desde
end
-- La misma función, pero medida: es la que se conecta al cuadro.
function Gasto.de(que: string, f: (...any) -> ()): (number) -> ()
	return function(dt: number)
		local desde = os.clock()
		f(dt)
		Gasto.anota(que, desde)
	end
end
-- Cierra la cuenta de los `van` cuadros que pasaron y empieza otra. Dice si en ésta, o en la de antes, se estrenó algo.
function Gasto.corta(van: number): boolean
	local estreno = #nuevos + #recientes > 0
	recientes, nuevos = nuevos, {}
	cuadros = van
	table.clear(ultimo)
	for que, s in suma do
		table.insert(ultimo, { que = que, ms = s * 1000 / math.max(1, van) })
	end
	table.clear(suma)
	table.sort(ultimo, function(a: { que: string, ms: number }, b: { que: string, ms: number })
		return a.ms > b.ms
	end)
	return estreno
end
-- «figuras 3.1, dibujos 2.0…»: los que se llevaron más de una décima de milésima por cuadro en la última cuenta.
function Gasto.dice(): string
	local dice = {}
	for _, x in ultimo do
		if x.ms >= 0.1 then
			table.insert(dice, string.format("%s %.1f", x.que, x.ms))
		end
	end
	return if cuadros > 0 and #dice > 0 then table.concat(dice, ", ") else "nada"
end

return Gasto
