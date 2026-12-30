--!strict
-- Formas de los golpes de jefe: abanico, carril, cruz, corona, cuadro y tablero, hechos de cuadritos acomodados a la rejilla
-- del mundo. El servidor pregunta si alguien quedó dentro y la pantalla dibuja el aviso con ESTA misma cuenta: el cuadrito que
-- ves encendido es justo el que pega, ni más ni menos.
local Formas = {}

export type Forma = {
	tipo: string, -- abanico | carril | cruz | corona | cuadro | tablero | marco | sierpe
	pos: Vector3, -- desde dónde se mide, en el piso
	dir: Vector3?, -- hacia dónde mira (sin ella, al norte)
	r0: number?, r1: number?, -- abanico y corona: de qué distancia a cuál
	angulo: number?, -- abanico: de orilla a orilla, en grados
	largo: number?, ancho: number?, -- carril y sierpe: sale de `pos` hacia `dir`. En la cruz y el marco, `ancho` es su grueso
	onda: number?, vuelta: number?, fase: number?, -- sierpe: cuánto se ladea, cada cuántos studs repite, y con qué ángulo empieza (radianes)
	huecos: { { number } }?, -- carril: pedazos por donde se pasa, { de, a } contra su línea de en medio (derecha positiva)
	frente: number?, lados: number?, atras: number?, -- cruz: qué tan largo es cada brazo
	medio: number?, -- cuadro, tablero y marco (un corral): la mitad de su lado, por fuera
	casilla: number?, turno: number?, -- tablero: lado de cada casilla, y cuáles pegan (0 o 1)
	paso: number?, -- lado de los cuadritos; sin decirlo, 2 (4 si es enorme; en el tablero, media casilla)
	orden: string?, -- cómo se va encendiendo: dentro (de `pos` hacia fuera), fuera, derecha (empieza por su derecha) o izquierda
	alto: number?, -- hasta qué altura pega (14: ni saltando te salvas)
	junta: boolean?, -- se enciende de un jalón y no por tiempos: menos piezas, para lo que va en muchos pedazos
}

local function frente(f: Forma): (number, number)
	local d = f.dir
	if d then
		local n = math.sqrt(d.X * d.X + d.Z * d.Z)
		if n > 0.001 then
			return d.X / n, d.Z / n
		end
	end
	return 0, -1
end

-- Qué tan lejos llega desde `pos`, sin importar hacia dónde mire.
local function alcance(f: Forma): number
	local t = f.tipo
	if t == "abanico" or t == "corona" then
		return f.r1 or 20
	elseif t == "carril" then
		return math.sqrt((f.largo or 20) ^ 2 + ((f.ancho or 8) / 2) ^ 2)
	elseif t == "sierpe" then
		return math.sqrt((f.largo or 20) ^ 2 + ((f.onda or 12) + (f.ancho or 8)) ^ 2)
	elseif t == "cruz" then
		return math.max(f.frente or 0, f.lados or 0, f.atras or 0) + (f.ancho or 6) / 2
	end
	return (f.medio or 8) * 1.42
end
Formas.alcance = alcance

local function paso(f: Forma): number
	if f.tipo == "tablero" then
		return f.paso or (f.casilla or 8) / 2
	end
	return f.paso or (if (f.tipo == "corona" or f.tipo == "abanico") and (f.r1 or 0) > 30 then 4 else 2)
end
Formas.paso = paso

-- Por dónde va una sierpe a `a` studs de donde sale: cuánto a la derecha, y con qué pendiente cruza.
function Formas.sierpe(f: Forma, a: number): (number, number)
	local k, onda = math.pi * 2 / (f.vuelta or 50), f.onda or 12
	local x = k * a + (f.fase or 0)
	return onda * math.sin(x), onda * k * math.cos(x)
end

-- Hacia dónde apunta, a los `t` segundos, un aspa que empezó a `a` grados de su frente (positivo, a la izquierda) y gira `vel` por segundo.
-- `regreso`: a los `en` segundos se para, `para` segundos, y sigue a `vel` veces lo que iba (negativo: de vuelta). `bajo`: ya vuelve a ras del piso.
export type Regreso = { en: number, para: number, vel: number, bajo: boolean? }
function Formas.aspa(a: number, vel: number, t: number, regreso: Regreso?): number
	if not regreso or t <= regreso.en then
		return a + vel * t
	end
	return a + vel * (regreso.en + regreso.vel * math.max(0, t - regreso.en - regreso.para))
end

-- ¿Este punto exacto? `a`: hacia el frente; `d`: hacia la derecha.
local function toca(f: Forma, a: number, d: number): boolean
	local t = f.tipo
	if t == "abanico" then
		local r = math.sqrt(a * a + d * d)
		return r >= (f.r0 or 0) and r <= (f.r1 or 20) and math.abs(math.deg(math.atan2(d, a))) <= (f.angulo or 90) / 2
	elseif t == "corona" then
		local r = math.sqrt(a * a + d * d)
		return r >= (f.r0 or 0) and r <= (f.r1 or 20)
	elseif t == "carril" then
		if a < 0 or a > (f.largo or 20) or math.abs(d) > (f.ancho or 8) / 2 then
			return false
		end
		if f.huecos then
			for _, h in f.huecos do
				if d >= h[1] and d <= h[2] then
					return false
				end
			end
		end
		return true
	elseif t == "sierpe" then
		if a < 0 or a > (f.largo or 20) then
			return false
		end
		return math.abs(d - (Formas.sierpe(f, a))) <= (f.ancho or 8) / 2
	elseif t == "cruz" then
		local g = (f.ancho or 6) / 2
		return (math.abs(d) <= g and a <= (f.frente or 0) + g and a >= -(f.atras or 0) - g) or (math.abs(a) <= g and math.abs(d) <= (f.lados or 0) + g)
	end
	local m = f.medio or 8
	if math.abs(a) > m or math.abs(d) > m then
		return false
	end
	if t == "marco" then
		return math.max(math.abs(a), math.abs(d)) >= m - (f.ancho or 2)
	elseif t == "tablero" then
		local c = f.casilla or 8
		return (math.floor((a + m) / c) + math.floor((d + m) / c)) % 2 == (f.turno or 0)
	end
	return true
end

-- De 0 a 1: en qué momento del aviso se enciende ese lugar.
local function cuando(f: Forma, a: number, d: number): number
	local o = f.orden or "dentro"
	if o == "derecha" or o == "izquierda" then
		local x: number
		if f.tipo == "abanico" or f.tipo == "corona" then
			local total = if f.tipo == "corona" then 360 else f.angulo or 90
			x = math.deg(math.atan2(d, a)) / total + 0.5
		else
			x = d / (alcance(f) * 2) + 0.5
		end
		return math.clamp(if o == "derecha" then 1 - x else x, 0, 1)
	end
	local r0, r1 = f.r0 or 0, alcance(f)
	local x = math.clamp((math.sqrt(a * a + d * d) - r0) / math.max(1, r1 - r0), 0, 1)
	return if o == "fuera" then 1 - x else x
end

-- Lo que decide todo: se mira el centro del cuadrito donde está el punto.
local function celda(f: Forma, ix: number, iz: number, p: number, fx: number, fz: number): (boolean, number, number)
	local x, z = (ix + 0.5) * p - f.pos.X, (iz + 0.5) * p - f.pos.Z
	local a, d = x * fx + z * fz, -x * fz + z * fx
	return toca(f, a, d), a, d
end

-- ¿Le pega a quien está parado en `q`?
function Formas.dentro(f: Forma, q: Vector3): boolean
	if q.Y - f.pos.Y > (f.alto or 14) then
		return false
	end
	local p = paso(f)
	local fx, fz = frente(f)
	if f.tipo == "sierpe" then -- su aviso es una banda lisa, no cuadritos: se mira el punto exacto
		local x, z = q.X - f.pos.X, q.Z - f.pos.Z
		return toca(f, x * fx + z * fz, -x * fz + z * fx)
	end
	return (celda(f, math.floor(q.X / p), math.floor(q.Z / p), p, fx, fz))
end

-- Los renglones de cuadritos para dibujarla: pedazos seguidos se juntan en una sola pieza.
-- `grupos`: en cuántos tiempos se enciende. Los de la orilla van aparte (`orilla`), para que el contorno se lea.
export type Renglon = { x: number, z: number, ancho: number, fondo: number, grupo: number, orilla: boolean }
function Formas.renglones(f: Forma, grupos: number): { Renglon }
	local p, r = paso(f), alcance(f)
	local fx, fz = frente(f)
	local x0, x1 = math.floor((f.pos.X - r) / p), math.floor((f.pos.X + r) / p)
	local z0, z1 = math.floor((f.pos.Z - r) / p), math.floor((f.pos.Z + r) / p)
	-- 0: nada; 2·grupo o 2·grupo + 1 (orilla)
	local claves: { { number } } = {}
	for iz = z0 - 1, z1 + 1 do
		local fila = {}
		for ix = x0 - 1, x1 + 1 do
			local si, a, d = celda(f, ix, iz, p, fx, fz)
			fila[ix - x0 + 2] = if not si then 0 elseif f.junta then 2 else math.min(grupos, 1 + math.floor(cuando(f, a, d) * grupos)) * 2
		end
		claves[iz - z0 + 2] = fila
	end
	local ancho, alto = x1 - x0 + 3, z1 - z0 + 3
	local function llena(c: number, q: number): boolean
		local fila = claves[q]
		return fila ~= nil and (fila[c] or 0) > 0
	end
	-- las casillas de un tablero se leen solas; y una tira angosta de cuadritos grandes sería toda orilla
	local contorno = f.tipo ~= "tablero" and not (p >= 4 and f.tipo ~= "abanico" and f.tipo ~= "corona" and ((f.ancho or 99) < p * 4 or f.huecos ~= nil))
	local toda = f.tipo == "carril" and (f.ancho or 99) <= p * 2 -- y una de dos cuadritos no tiene en medio: toda es orilla
	local orillas: { { boolean } } = {}
	for q = 1, alto do
		local fila = {}
		for c = 1, ancho do
			fila[c] = contorno and llena(c, q) and (toda or not (llena(c - 1, q) and llena(c + 1, q) and llena(c, q - 1) and llena(c, q + 1)))
		end
		orillas[q] = fila
	end
	-- se junta a lo ancho o a lo largo, como salgan menos piezas
	local function juntar(aLoAncho: boolean): { Renglon }
		local lista: { Renglon } = {}
		for u = 1, if aLoAncho then alto else ancho do
			local va: Renglon?, antes = nil, 0
			for v = 1, if aLoAncho then ancho else alto do
				local c, q = if aLoAncho then v else u, if aLoAncho then u else v
				local k = claves[q][c]
				k += if k > 0 and orillas[q][c] then 1 else 0
				if k > 0 and k == antes and va then
					if aLoAncho then
						va.ancho += p
						va.x += p / 2
					else
						va.fondo += p
						va.z += p / 2
					end
				elseif k > 0 then
					va = { x = (x0 + c - 2 + 0.5) * p, z = (z0 + q - 2 + 0.5) * p, ancho = p, fondo = p, grupo = k // 2, orilla = k % 2 == 1 }
					table.insert(lista, va)
				end
				antes = k
			end
		end
		return lista
	end
	local a, b = juntar(true), juntar(false)
	return if #a <= #b then a else b
end

return Formas
