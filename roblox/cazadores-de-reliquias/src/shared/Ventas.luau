--!strict
-- Lo que se vende con Robux, en un solo lugar: lo leen el juego y herramientas/tienda.py, que lo da de alta en Roblox.
--   monedas  las veces que quieras. Se cuentan aparte de las ganadas jugando: no pagan cofres al azar ni se pierden en la zona roja.
--   equipo   las piezas de un jefe que ya venciste: las mismas que él suelta.
--   reinicio volver a repartir tus puntos de atributo. También se paga con monedas: con Robux es sólo para quien prefiera guardarlas.
--   pase     un arma o un poder exclusivo: una sola vez y para siempre.
-- Lo que no se vende: cofres, runas, esencias, niveles, ni las armas y los poderes que se ganan jugando.
-- `robux` es el precio con que se da de alta. En la pantalla sale el que diga Roblox, que quien hizo el juego puede cambiar sin publicar y puede variar según el país.
-- Los números que Roblox le da a cada cosa no están en el código: se ponen al publicar (herramientas/nube.py) y el servidor los anota al
-- encender. Sin número, en el juego sale «Próximamente» y en Studio se prueba gratis.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent:WaitForChild("Config"))
local Habilidades = require(script.Parent:WaitForChild("Habilidades"))

export type Venta = {
	clave: string,
	clase: string, -- "monedas", "equipo", "reinicio" o "pase"
	nombre: string,
	texto: string, -- lo que se lee en la ventana de compra de Roblox
	robux: number,
	monedas: number?, -- cuántas trae
	puesto: string?, jefe: string?, -- qué pieza es
	familia: string?, -- qué arma o poder
}

local Ventas = {}
Ventas.Monedas = { "Monedas1", "Monedas2", "Monedas3" }
Ventas.Todas = {} :: { [string]: Venta }
Ventas.Orden = {} :: { string }

local function anadir(v: Venta)
	Ventas.Todas[v.clave] = v
	table.insert(Ventas.Orden, v.clave)
end
local function miles(n: number): string -- 12000 → 12,000
	return (string.gsub(string.reverse((string.gsub(string.reverse(tostring(n)), "(%d%d%d)", "%1,"))), "^,", ""))
end
Ventas.miles = miles

function Ventas.pieza(puesto: string, jefe: string): string
	return `Equipo_{puesto}_{jefe}`
end
function Ventas.pase(familia: string): string
	return "Pase_" .. familia
end

for i, x in { { 1500, 49 }, { 5000, 149 }, { 12000, 299 } } do
	anadir({
		clave = Ventas.Monedas[i], clase = "monedas", nombre = `{miles(x[1])} monedas`, robux = x[2], monedas = x[1],
		texto = "Para la forja, el altar y los objetos de la tienda. No sirven para comprar cofres al azar, y si te derrotan no las pierdes.",
	})
end
anadir({
	clave = "Reinicio", clase = "reinicio", nombre = "Reiniciar atributos", robux = 75,
	texto = "Te devuelve todos tus puntos de atributo para que los repartas otra vez. No pierdes niveles, reliquias ni nada más. También se puede pagar con monedas ganadas jugando.",
})
for i, jefe in Config.OrdenJefes do -- por la escalera de los jefes: de tres en tres sube el precio
	for _, puesto in Config.Puestos do
		local info = Config.InfoPuestos[puesto]
		anadir({
			clave = Ventas.pieza(puesto, jefe), clase = "equipo", nombre = Config.Equipo[jefe][puesto], robux = 39 + 20 * ((i - 1) // 3), puesto = puesto, jefe = jefe,
			texto = `{info.nombre}: {info.texto}, igual que cualquier otra pieza de ese lugar. Se compra después de vencer {Config.alJefe(jefe)}, que también la suelta.`,
		})
	end
end
local EXCLUSIVAS: { [string]: number } = { Dragon = 299, Cosmos = 299, Serpiente = 399 } -- las demás, mientras el dueño no diga otra cosa, igual
for _, familia in Config.OrdenPases do
	local f = Habilidades.Familias[familia]
	local arma = f.tipo == "arma"
	anadir({
		clave = Ventas.pase(familia), clase = "pase", nombre = f.nombre, robux = EXCLUSIVAS[familia] or 299, familia = familia,
		texto = if arma then `Arma exclusiva, tuya para siempre. Contra enemigos y jefes pega {Config.MasQueElPromedio}% más que el promedio; entre jugadores, igual que las demás. Empieza en nivel 1, en la categoría de tu mejor arma, y sube usándola.`
			else `Poder exclusivo, tuyo para siempre. Contra enemigos y jefes pega {Config.MasQueElPromedio}% más que el promedio; entre jugadores, igual que los demás. Empieza en nivel 1, en la categoría de tu mejor poder, y sube usándolo.`,
	})
end

-- ===== El número de cada cosa en Roblox =====
local nota: Instance? = nil
-- Lo llama el servidor una sola vez, al encender.
function Ventas.anotar(ids: { [string]: unknown })
	local f = Instance.new("Folder")
	f.Name = "Ventas"
	for clave in Ventas.Todas do
		local id = ids[clave]
		if type(id) == "number" and id > 0 then
			f:SetAttribute(clave, id)
		end
	end
	f.Parent = ReplicatedStorage
	nota = f
end
function Ventas.id(clave: string): number
	local f = nota or ReplicatedStorage:FindFirstChild("Ventas")
	nota = f
	local id = f and f:GetAttribute(clave)
	return if type(id) == "number" then id else 0
end
-- Lo que se cobró en un recibo (los pases no traen recibo: su número es de otra lista).
function Ventas.delRecibo(id: number): Venta?
	for clave, v in Ventas.Todas do
		if v.clase ~= "pase" and Ventas.id(clave) == id then
			return v
		end
	end
	return nil
end

return Ventas
