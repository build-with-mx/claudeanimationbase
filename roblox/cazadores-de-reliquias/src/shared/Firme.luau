--!strict
-- Los relojes del juego (lo que se repite sin parar) pasan por aquí. Si algo falla con un jugador, un enemigo o una pieza, se escribe en la
-- consola dónde fue y todo lo demás sigue: sin esto, una sola falla detendría ese reloj para siempre y para todos.
local Firme = {}

type Falla = { van: number, dice: number }
local fallas: { [string]: Falla } = {}
local distintas = 0

-- La primera vez, y luego cada diez veces más: lo que se repite veinte veces por segundo no llena la consola.
local function anotar(err: unknown): string
	local que = tostring(err)
	local f = fallas[que]
	if not f then
		if distintas >= 60 then
			return que
		end
		distintas += 1
		f = { van = 0, dice = 1 }
		fallas[que] = f
	end
	f.van += 1
	if f.van >= f.dice then
		f.dice *= 10
		warn(`[Firme] x{f.van} {debug.traceback(que, 2)}`)
	end
	return que
end

-- Hace `f(...)`. Contesta si salió bien.
function Firme.hacer<A...>(f: (A...) -> (), ...: A...): boolean
	return (xpcall(f, anotar, ...))
end

-- Las listas que van parejas (qué pieza, a dónde) deben medir lo mismo: les quita lo que alguien alcanzó a apuntar antes de fallar.
function Firme.recortar(n: number, ...: { any })
	for _, lista in { ... } do
		for i = #lista, n + 1, -1 do
			lista[i] = nil
		end
	end
end

-- Hace `f` cada `espera` segundos, pase lo que pase. Le dice cuánto tiempo pasó de verdad.
function Firme.cada(espera: number, f: (dt: number) -> ())
	task.spawn(function()
		while true do
			Firme.hacer(f, task.wait(espera))
		end
	end)
end

return Firme
