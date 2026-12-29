--!strict
-- El refugio visto desde arriba: de qué es el suelo en cada cuadro de 4 studs, y dónde están sus vecinos, sus animales y su patio de
-- práctica. Lo que choca lo levanta el servidor (EscenarioRefugio); el suelo, el pasto y lo chico los pone cada pantalla (Vecindario).
local Aldea = {}

-- El suelo de un lugar en letras: el primer renglón es el del norte (-Z) y cada letra, un cuadro hacia +X, desde la esquina x0, z0.
export type Plano = { x0: number, z0: number, filas: { string } }
Aldea.Lado = 4
-- `.` losa   `c` calzada   `t` tierra   `a` arena del patio   `p` pasto. Lo de afuera está en Compartido/Afueras.
Aldea.Plano = { x0 = -90, z0 = -80, filas = {
	"ppppppppppppppppppppcccccpppppppppppppppppppp",
	"ppppppppppppppppppppcccccpppppppppppppppppppp",
	"ppppppppppppppppppppcccccpppppppppppppppppppp",
	"ppppppppppppppp.....ccccc.....aaaaaaaaaaaaapp",
	"ppppppppppppppp.....ccccc.....aaaaaaaaaaaaapp",
	"ttppppppppppppp.....ccccc.....aaaaaaaaaaaaapp",
	"ttppppppppppppp.....ccccc.....aaaaaaaaaaaaapp",
	"tttpppppppppppp.....ccccc.....aaaaaaaaaaaaatp",
	"ppttppppppppppp.....ccccc.....aaaaaaaaaaaaatt",
	"pppttpppppppptt.....ccccc.....aaaaaaaaaaaaatt",
	"pppttttpppppttt.....ccccc.....aaaaaaaaaaaaatt",
	"ppppttttttttttt.....ccccc.....aaaaaaaaaaaaatt",
	"pppppttttttttpp.....ccccc.....aaaaaaaaaaaaatt",
	"pppppppttpppppp.....ccccc.....tttpppppppttttt",
	"ppppppppppppppp.....ccccc.....tttpppppppttttt",
	"pppppppppppppppp..............tttppppppttttpp",
	"pppppppp...ppppp.......................tttppp",
	"ppppppp................................pppppp",
	"ccccccc................................pppppp",
	"ccccccc................................pppppp",
	"ccccccc................................pppppp",
	"ccccccc................................pppppp",
	"pppppp.................................pppppp",
	"pppppp....pppppp.......................pppppp",
	"pppppppppppppppp.............pppppppppppppppp",
	"ppppppppppppppppp...........ppppppppppppppppp",
	"ppttttpppppppppppp.........pppppppppppp..pppp",
	"ppttttttppttpppppppp.....pppppppppppppp..pppp",
	"ppttpptttttttpppppppcccccppppppp.....pp..pppp",
	"pppppptttttttttpppppcccccpppppp..........pppp",
	"ppppptttttttttttttttccccc................pppp",
	"ppppptttttttttttttttccccc................pppp",
	"pppppttppttttppttpppccccc...............ppppp",
	"ppppppppptttpppttpppcccccpppppp.........ppppp",
	"ppppppppptttpppttpppcccccppppppp.....pppppppp",
	"ppppppppptttppttttppcccccpppppppppppppppppppp",
	"ppppppppppppppttttppcccccpppppppppppppppppppp",
	"pppppppppppppppttpppcccccpppppppppppppppppppp",
	"ppppppppppppppppppppcccccpppppppppppppppppppp",
	"ppppppppppppppppppppcccccpppppppppppppppppppp",
} } :: Plano

-- De qué es el suelo ahí. nil: fuera del refugio (o del plano que digas).
function Aldea.letra(x: number, z: number, plano: Plano?): string?
	local p = plano or Aldea.Plano
	local k, i = (x - p.x0) // Aldea.Lado + 1, (z - p.z0) // Aldea.Lado + 1
	local fila = p.filas[i]
	if not fila or k < 1 or k > #fila then
		return nil
	end
	return string.sub(fila, k, k)
end

-- Los rectángulos que cubren todos los cuadros de una letra, sin encimarse: {x0, z0, x1, z1}. Con pocos y grandes basta.
function Aldea.cajas(letra: string, plano: Plano?): { { number } }
	local p = plano or Aldea.Plano
	local lado, lista = Aldea.Lado, {}
	local libre: { { boolean } } = {}
	for i, fila in p.filas do
		libre[i] = {}
		for k = 1, #fila do
			libre[i][k] = string.sub(fila, k, k) == letra
		end
	end
	for i, f in libre do
		local k = 1
		while k <= #f do
			if not f[k] then
				k += 1
				continue
			end
			local a = k
			while f[k] do
				k += 1
			end
			local hasta = i
			while libre[hasta + 1] do -- hacia abajo mientras quepa entero
				local entero = true
				for q = a, k - 1 do
					entero = entero and libre[hasta + 1][q]
				end
				if not entero then
					break
				end
				hasta += 1
			end
			for q = i, hasta do
				for w = a, k - 1 do
					libre[q][w] = false
				end
			end
			table.insert(lista, { p.x0 + (a - 1) * lado, p.z0 + (i - 1) * lado, p.x0 + (k - 1) * lado, p.z0 + hasta * lado })
		end
	end
	return lista
end

-- ===== Los vecinos =====
-- `giro`: grados; con 0 miran al norte (-Z) y con 90 al oeste. `alto`: lo que miden. `sentado`: a qué altura queda su asiento.
export type Vecino = { id: string, nombre: string, x: number, z: number, giro: number, alto: number, sentado: number? }
Aldea.Vecinos = {
	{ id = "Herrera", nombre = "La herrera", x = 47.1, z = -3.6, giro = 180, alto = 6.1 }, -- tras su yunque
	{ id = "Mercader", nombre = "El mercader", x = 21.4, z = -36, giro = 90, alto = 5.6 }, -- detrás del mostrador de las pócimas
	{ id = "Guardiana", nombre = "La guardiana", x = -20.5, z = 13, giro = -140, alto = 5.5 }, -- entre el altar y donde apareces
	{ id = "Maestra", nombre = "La maestra de armas", x = 42, z = -31.4, giro = 160, alto = 5.9 }, -- en la entrada del patio
	{ id = "Cartografo", nombre = "El cartógrafo", x = 25.6, z = 28.6, giro = 142, alto = 6.2 }, -- junto al mapa grande
	{ id = "Hortelana", nombre = "La hortelana", x = -78, z = 12.4, giro = 180, alto = 5.6 },
	{ id = "Abuelo", nombre = "El abuelo", x = -51, z = 42, giro = -90, alto = 5.4, sentado = 1.9 }, -- en el tronco de la fogata
	{ id = "Cazador", nombre = "El viejo cazador", x = -8.5, z = 23, giro = 207, alto = 6.3 }, -- junto al camino, a la izquierda de donde apareces: da las misiones
} :: { Vecino }
function Aldea.de(id: string): Vecino?
	for _, v in Aldea.Vecinos do
		if v.id == id then
			return v
		end
	end
	return nil
end

-- ===== El patio de práctica =====
-- A lo que está aquí se le puede pegar sin salir del refugio (server/Practica). `alto`: a qué altura queda su centro.
export type Muneco = { id: string, que: string, x: number, z: number, giro: number, alto: number, radio: number }
Aldea.Practica = {
	{ id = "Muneco1", que = "Muneco", x = 38, z = -58, giro = 180, alto = 4.5, radio = 1.8 },
	{ id = "Muneco2", que = "Muneco", x = 55, z = -58, giro = 180, alto = 4.5, radio = 1.8 },
	{ id = "Muneco3", que = "Muneco", x = 72, z = -58, giro = 180, alto = 4.5, radio = 1.8 },
	{ id = "Diana1", que = "Diana", x = 79, z = -48, giro = 90, alto = 4.6, radio = 2.4 },
	{ id = "Diana2", que = "Diana", x = 79, z = -37, giro = 90, alto = 4.6, radio = 2.4 },
} :: { Muneco }

-- ===== Los tableros ===== : el del mapa, en la plaza, y el del patio, donde sale cuánto pegas.
Aldea.TableroMapa = { x = 18.5, z = 23, giro = 142 }
Aldea.TableroPractica = { x = 46.5, z = -65, giro = 180 }

-- ===== Los animales ===== : el cuerpo de los grandes choca; la cabeza la mueve cada pantalla.
export type Animal = { que: string, x: number, z: number, giro: number, talla: number }
Aldea.Animales = {
	{ que = "Capibara", x = -45, z = -31, giro = -140, talla = 1 },
	{ que = "Capibara", x = -72, z = -33.4, giro = 70, talla = 0.92 },
	{ que = "Llama", x = -25, z = -25.4, giro = -90, talla = 1 },
	{ que = "Llama", x = 122, z = 70, giro = -60, talla = 0.95 }, -- pastando junto a las huertas
} :: { Animal }

return Aldea
