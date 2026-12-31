--!strict
-- El relieve: qué tan alto está el piso en cada lugar. Con esto el servidor levanta las lomas y hace que golpes y enemigos las sigan, y cada
-- pantalla las viste y dibuja los efectos a la altura del suelo. Hay tres terrenos: la selva, al norte, el campo de batalla de la zona roja,
-- al sur, y el valle nevado, que queda lejísimos de los dos. Fuera de ellos todo es parejo: altura 0.
-- Los datos los escriben `modelos/relieve.py` (RelieveDatos), `modelos/roja.py` (RojaDatos) y `modelos/valle.py` (NieveDatos).
local Relieve = {}
Relieve.ESCALON = 2 -- se sube caminando
Relieve.AGUA = -0.9 -- la superficie del río (o de la lava)…
Relieve.FONDO = -2 -- …y su fondo: llega a las rodillas
Relieve.CASCADA = Vector3.new(112.6, 31.5, -447) -- de donde cae el agua del acueducto roto
Relieve.GRUTA = Vector3.new(-184, 0, -81.5) -- la cueva de la laguna donde encalló el barco; su boca, detrás del agua que cae, mira al norte

export type Cosa = { que: string, x: number, z: number, talla: number, giro: number } -- giro: en grados
-- Un puente, visto desde su centro y a lo largo de su camino: qué tan alto va, hasta dónde es plano, dónde acaba y cuánto mide de cada lado.
export type Puente = { x: number, z: number, giro: number, alto: number, medio: number, largo: number, ancho: number, cos: number, sen: number }
export type Terreno = {
	X0: number, Z0: number, X1: number, Z1: number, -- de dónde a dónde va
	Lado: number, NX: number, NZ: number, -- sus cuadros
	Filas: { string }, -- qué hay en cada uno
	Cajas: { { any } }, -- letra (o escalón), centro x y z, ancho y fondo
	Arboles: { Cosa }, Rocas: { Cosa }, Matas: { Cosa },
	Huellas: { { number } }, -- las losas de los senderos: x, z y giro
	Puentes: { Puente },
	Costras: { Cosa }, -- las que flotan en la lava: ahí se pisa
	Cauce: { { number } }, -- por dónde corre lo hondo: x y z
	niveles: buffer, -- escalones de cada cuadro; -1 es agua (o lava)
}
local function cosas(lista: { { any } }): { Cosa }
	local r: { Cosa } = {}
	for i, d in lista do
		r[i] = { que = d[1], x = d[2], z = d[3], talla = d[4], giro = d[5] }
	end
	return r
end
local function terreno(d: any): Terreno
	local nx, nz = #d.Filas[1], #d.Filas
	local niveles = buffer.create(nx * nz)
	local letras: { [string]: number } = d.Alturas or {}
	for i, fila in (d.Niveles or d.Filas) :: { string } do -- Niveles: donde la letra dice de qué es el suelo pero no qué tan alto está
		for k = 1, nx do
			local b = string.byte(fila, k)
			local n = if b == 126 then -1 elseif b >= 48 and b <= 57 then b - 48 else letras[string.char(b)] or 0
			buffer.writei8(niveles, (i - 1) * nx + k - 1, n)
		end
	end
	local puentes: { Puente } = {}
	for i, p in d.Puentes :: { { number } } do
		local g = math.rad(p[3])
		puentes[i] = { x = p[1], z = p[2], giro = p[3], alto = p[4], medio = p[5], largo = p[6], ancho = p[7], cos = math.cos(g), sen = math.sin(g) }
	end
	return {
		X0 = d.X0, Z0 = d.Z0, X1 = d.X0 + nx * d.Lado, Z1 = d.Z0 + nz * d.Lado, Lado = d.Lado, NX = nx, NZ = nz,
		Filas = d.Filas, Cajas = d.Cajas, Arboles = cosas(d.Arboles), Rocas = cosas(d.Rocas), Matas = cosas(d.Matas),
		Huellas = d.Huellas, Puentes = puentes, Costras = cosas(d.Costras or {}), Cauce = d.Cauce, niveles = niveles,
	}
end
local SELVA = terreno(require(script.Parent:WaitForChild("RelieveDatos")))
local ROJA = terreno(require(script.Parent:WaitForChild("RojaDatos")))
local NIEVE = terreno(require(script.Parent:WaitForChild("NieveDatos")))
Relieve.Selva, Relieve.Roja, Relieve.Nieve = SELVA, ROJA, NIEVE

-- El centro del dibujo del río: el de sus cuadros de agua (igual lo calcula `modelos/rio.py`).
do
	local k0, k1, i0, i1 = SELVA.NX, 0, SELVA.NZ, 0
	for i, fila in SELVA.Filas do
		local de = string.find(fila, "~", 1, true)
		if de then
			local hasta = SELVA.NX + 1 - (string.find(string.reverse(fila), "~", 1, true) or 1)
			k0, k1, i0, i1 = math.min(k0, de - 1), math.max(k1, hasta), math.min(i0, i - 1), math.max(i1, i)
		end
	end
	Relieve.RIO = { x = SELVA.X0 + (k0 + k1) / 2 * SELVA.Lado, z = SELVA.Z0 + (i0 + i1) / 2 * SELVA.Lado }
end

-- En qué terreno cae ese lugar. nil: en ninguno.
local function en(x: number, z: number): Terreno?
	local t = if x > 1000 then NIEVE elseif z < 0 then SELVA else ROJA
	return if x >= t.X0 and x < t.X1 and z >= t.Z0 and z < t.Z1 then t else nil
end
Relieve.en = en
local function nivel(x: number, z: number): number
	local t = en(x, z)
	return if t then buffer.readi8(t.niveles, (z - t.Z0) // t.Lado * t.NX + (x - t.X0) // t.Lado) else 0
end
Relieve.nivel = nivel

-- Qué hay en el suelo (ver Filas en los datos). nil: ahí no hay terreno.
function Relieve.letra(x: number, z: number): string?
	local t = en(x, z)
	if t then
		local k = (x - t.X0) // t.Lado + 1
		return string.sub(t.Filas[(z - t.Z0) // t.Lado + 1], k, k)
	end
	return nil
end

-- Qué tan alto va el camino si ahí hay un puente (o una costra firme en la lava). nil: no hay.
local COSTRA: { [string]: number } = { CostraA = 2.6, CostraB = 3.8 } -- hasta dónde se pisa, desde su centro
local function puente(t: Terreno, x: number, z: number): number?
	for _, p in t.Puentes do
		local dx, dz = x - p.x, z - p.z
		local va, lado = math.abs(dx * p.sen + dz * p.cos), math.abs(dx * p.cos - dz * p.sen)
		if va < p.largo and lado <= p.ancho then
			return p.alto * math.min(1, (p.largo - va) / (p.largo - p.medio))
		end
	end
	for _, c in t.Costras do
		if (x - c.x) ^ 2 + (z - c.z) ^ 2 < (COSTRA[c.que] * c.talla) ^ 2 then
			return 0
		end
	end
	return nil
end

-- A qué altura pisas.
local function piso(x: number, z: number): number
	local t = en(x, z)
	return if t then puente(t, x, z) or nivel(x, z) * 2 else 0
end
Relieve.piso = piso
local function hundido(t: Terreno, x: number, z: number): boolean
	return en(x, z) == t and nivel(x, z) < 0 and puente(t, x, z) == nil
end
function Relieve.agua(x: number, z: number): boolean
	return hundido(SELVA, x, z)
end
function Relieve.lava(x: number, z: number): boolean
	return hundido(ROJA, x, z)
end
-- Lo que se ve del suelo: en el río, la superficie y no el fondo. A esa altura van las marcas de los golpes.
function Relieve.tapa(x: number, z: number): number
	return math.max(piso(x, z), Relieve.AGUA)
end
local function junto(t: Terreno, x: number, z: number, radio: number): boolean
	return x + radio >= t.X0 and x - radio < t.X1 and z + radio >= t.Z0 and z - radio < t.Z1
end
-- Lo más alto que hay a esa distancia: un aviso tendido ahí se ve completo, no lo tapa ningún escalón.
function Relieve.cima(x: number, z: number, radio: number): number
	local alto = Relieve.tapa(x, z)
	if not junto(SELVA, x, z, radio) and not junto(ROJA, x, z, radio) and not junto(NIEVE, x, z, radio) then
		return alto
	end
	for vuelta = 1, 2 do
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			alto = math.max(alto, Relieve.tapa(x + math.cos(a) * radio * vuelta / 2, z + math.sin(a) * radio * vuelta / 2))
		end
	end
	return alto
end

-- El mismo lugar visto como si todo fuera parejo: a cuánto está sobre su propio suelo. Con esto un golpe lanzado cuesta arriba o cuesta
-- abajo alcanza lo mismo que en lo plano.
function Relieve.aplana(p: Vector3): Vector3
	return Vector3.new(p.X, p.Y - piso(p.X, p.Z), p.Z)
end
-- Desde `p`, ese paso siguiendo el terreno: conserva su altura sobre el suelo.
function Relieve.avanza(p: Vector3, paso: Vector3): Vector3
	local x, z = p.X + paso.X, p.Z + paso.Z
	return Vector3.new(x, p.Y + paso.Y - piso(p.X, p.Z) + piso(x, z), z)
end

-- Lo que para un golpe o un disparo en ese trazo. Lo bajito (una barricada, un cajón, una tumba) no: le pasa por encima. Sólo cuenta como
-- pared lo que te llega a los ojos.
local OJOS = 4.4
function Relieve.choque(de: Vector3, trazo: Vector3, que: RaycastParams): RaycastResult?
	local r = workspace:Raycast(de, trazo, que)
	if r and math.abs(r.Normal.Y) < 0.6 then
		local sube = math.clamp(OJOS - (de.Y - piso(de.X, de.Z)), 0, 1.5)
		if sube > 0 and not workspace:Raycast(de + Vector3.new(0, sube, 0), trazo + trazo.Unit * 3, que) then
			return nil
		end
	end
	return r
end

-- Lo que vuela a ras del suelo se ve subir y bajar con él sin dar saltos en cada escalón: mira un poco adelante y se acomoda.
export type Vuelo = { pos: Vector3, alto: number, tierra: number }
function Relieve.despega(pos: Vector3): Vuelo
	local tierra = Relieve.tapa(pos.X, pos.Z)
	return { pos = pos, alto = pos.Y - tierra, tierra = tierra }
end
function Relieve.vuela(v: Vuelo, dir: Vector3, avance: number): Vector3
	local x, z = v.pos.X + dir.X * avance, v.pos.Z + dir.Z * avance
	v.alto += dir.Y * avance
	local meta = math.max(Relieve.tapa(x, z), Relieve.tapa(x + dir.X * 3, z + dir.Z * 3))
	v.tierra += (meta - v.tierra) * (1 - math.exp(-avance / 2))
	v.pos = Vector3.new(x, v.alto + v.tierra, z)
	return v.pos
end

return Relieve
