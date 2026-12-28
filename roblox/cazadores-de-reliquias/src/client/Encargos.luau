--!strict
-- Lo que baja de internet y puede esperar. Quien entra por primera vez en un aparato tiene que bajar cientos de dibujos, formas y sonidos, y
-- pedidos todos juntos lo que importa llega al último (en una tableta: veinte segundos sin portada ni botones). Así que la pantalla y el
-- refugio se piden solos, al dibujarse, y todo lo demás hace fila aquí hasta que ellos llegaron (client/Carga abre la puerta).
local Encargos = {}

-- Los turnos: primero con qué se pelea, luego los sonidos, las canciones y, al final, lo de lugares a los que todavía no vas.
Encargos.PELEA, Encargos.SONIDOS, Encargos.MUSICA, Encargos.LEJOS = 1, 2, 3, 4
local JUNTOS = 3 -- cuántos bajan a la vez; lo de pelear no espera a nadie
local PACIENCIA = 60 -- segundos: si nadie abre la puerta, se abre sola

local filas: { { () -> () } } = { {}, {}, {}, {} }
local abierta, bajando = false, 0
local faltan = { 0, 0, 0, 0 } -- de cada turno, cuántos no han terminado de llegar
Encargos.alLlegar = function(_turno: number) end -- se llama cuando a un turno ya no le falta nada (lo usa el testigo)

local function seguir()
	while abierta and bajando < JUNTOS do
		local f: (() -> ())? = nil
		for _, fila in filas do
			if #fila > 0 then
				f = table.remove(fila, 1)
				break
			end
		end
		if not f then
			return
		end
		local pedir = f
		bajando += 1
		task.spawn(function()
			pedir()
			bajando -= 1
			seguir()
		end)
	end
end

-- `f` pide algo y no regresa hasta que baja.
function Encargos.pide(turno: number, f: () -> ())
	faltan[turno] += 1
	local function pedir()
		local bien, falla = pcall(f)
		faltan[turno] -= 1
		if faltan[turno] == 0 then
			Encargos.alLlegar(turno)
		end
		if not bien then
			warn(`[Encargos] {falla}`)
		end
	end
	if abierta and turno == Encargos.PELEA then
		task.spawn(pedir)
	else
		table.insert(filas[turno], pedir)
		seguir()
	end
end
function Encargos.abrir()
	if abierta then
		return
	end
	abierta = true
	for _, f in filas[Encargos.PELEA] do
		task.spawn(f)
	end
	table.clear(filas[Encargos.PELEA])
	seguir()
end
function Encargos.quedan(): number
	local n = bajando
	for _, fila in filas do
		n += #fila
	end
	return n
end
task.delay(PACIENCIA, Encargos.abrir)

return Encargos
