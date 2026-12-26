--!strict
-- El relieve de la selva: qué tan alto está el piso en cada lugar. Con esto el servidor levanta las lomas y hace que golpes y enemigos las
-- sigan, y cada pantalla las viste y dibuja los efectos a la altura del suelo. Fuera de la selva todo es parejo: altura 0.
-- Los datos los escribe `modelos/relieve.py`.
local Datos = require(script.Parent:WaitForChild("RelieveDatos")) :: any

local Relieve = {}
Relieve.ESCALON = 2 -- se sube caminando
Relieve.AGUA = -0.9 -- la superficie del río…
Relieve.FONDO = -2 -- …y su fondo: el agua llega a las rodillas
Relieve.CASCADA = Vector3.new(112.6, 31.5, -447) -- de donde cae el agua del acueducto roto
Relieve.PUENTE = { Alto = 3.6, Medio = 12, Largo = 25, Ancho = 9 } -- jorobados. Del centro: hasta dónde es plano, dónde acaba y sus lados
Relieve.X0, Relieve.Z0, Relieve.Lado = Datos.X0 :: number, Datos.Z0 :: number, Datos.Lado :: number
Relieve.Filas = Datos.Filas :: { string }
export type Cosa = { que: string, x: number, z: number, talla: number, giro: number } -- giro: en grados
local function cosas(lista: { { any } }): { Cosa }
	local r: { Cosa } = {}
	for i, d in lista do
		r[i] = { que = d[1], x = d[2], z = d[3], talla = d[4], giro = d[5] }
	end
	return r
end
Relieve.Arboles = cosas(Datos.Arboles)
Relieve.Rocas = cosas(Datos.Rocas)
Relieve.Matas = cosas(Datos.Matas)
Relieve.Cajas = Datos.Cajas :: { { any } } -- letra (o escalón), centro x y z, ancho y fondo
Relieve.Huellas = Datos.Huellas :: { { number } }
Relieve.Cauce = Datos.Cauce :: { { number } }
Relieve.Puentes = Datos.Puentes :: { { any } }

local X0, Z0, LADO = Relieve.X0, Relieve.Z0, Relieve.Lado
local NX, NZ = #Relieve.Filas[1], #Relieve.Filas
local niveles = buffer.create(NX * NZ) -- escalones de cada cuadro; -1 es agua
for i, fila in Relieve.Filas do
	for k = 1, NX do
		local b = string.byte(fila, k)
		buffer.writei8(niveles, (i - 1) * NX + k - 1, if b == 126 then -1 elseif b >= 48 and b <= 57 then b - 48 else 0)
	end
end

-- El centro del dibujo del río: el de sus cuadros de agua (igual lo calcula `modelos/rio.py`).
do
	local k0, k1, i0, i1 = NX, 0, NZ, 0
	for i, fila in Relieve.Filas do
		local de = string.find(fila, "~", 1, true)
		if de then
			local hasta = NX + 1 - (string.find(string.reverse(fila), "~", 1, true) or 1)
			k0, k1, i0, i1 = math.min(k0, de - 1), math.max(k1, hasta), math.min(i0, i - 1), math.max(i1, i)
		end
	end
	Relieve.RIO = { x = X0 + (k0 + k1) / 2 * LADO, z = Z0 + (i0 + i1) / 2 * LADO }
end

local function nivel(x: number, z: number): number
	local k, i = (x - X0) // LADO, (z - Z0) // LADO
	if k >= 0 and k < NX and i >= 0 and i < NZ then
		return buffer.readi8(niveles, i * NX + k)
	end
	return 0
end
Relieve.nivel = nivel

-- Qué hay en el suelo (ver Datos.Filas). nil: ahí no es la selva.
function Relieve.letra(x: number, z: number): string?
	local k, i = (x - X0) // LADO, (z - Z0) // LADO
	if k >= 0 and k < NX and i >= 0 and i < NZ then
		return string.sub(Relieve.Filas[i + 1], k + 1, k + 1)
	end
	return nil
end

-- Qué tan alto va el camino en ese puente. nil: ahí no hay puente.
local P = Relieve.PUENTE
local function puente(x: number, z: number): number?
	for _, p in Relieve.Puentes do
		local dx, dz = math.abs(x - p[1]), math.abs(z - p[2])
		local va, lado = if p[3] == "x" then dx else dz, if p[3] == "x" then dz else dx
		if va < P.Largo and lado <= P.Ancho then
			return P.Alto * math.min(1, (P.Largo - va) / (P.Largo - P.Medio))
		end
	end
	return nil
end

-- A qué altura pisas.
local function piso(x: number, z: number): number
	if x < X0 or x >= X0 + NX * LADO or z < Z0 or z >= Z0 + NZ * LADO then
		return 0
	end
	return puente(x, z) or nivel(x, z) * 2
end
Relieve.piso = piso
function Relieve.agua(x: number, z: number): boolean
	return nivel(x, z) < 0 and puente(x, z) == nil
end
-- Lo que se ve del suelo: en el río, la superficie y no el fondo. A esa altura van las marcas de los golpes.
function Relieve.tapa(x: number, z: number): number
	return math.max(piso(x, z), Relieve.AGUA)
end
-- Lo más alto que hay a esa distancia: un aviso tendido ahí se ve completo, no lo tapa ningún escalón.
function Relieve.cima(x: number, z: number, radio: number): number
	local alto = Relieve.tapa(x, z)
	if x + radio < X0 or x - radio >= X0 + NX * LADO or z + radio < Z0 or z - radio >= Z0 + NZ * LADO then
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
