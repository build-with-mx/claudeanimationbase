--!strict
-- Lo que hace fluido el movimiento de los jugadores (lo usa Animaciones). Son dos cosas:
-- 1. Resortes: cada articulación persigue a su pose. El cuerpo se adelanta tantito; la mano, la cabeza y el brazo libre llegan después,
--    se pasan un poco y se asientan, como un látigo.
-- 2. Andar: el cuerpo se inclina al arrancar, al frenar y en las curvas; la cadera ve hacia donde caminas aunque el pecho mire a otro
--    lado; las rodillas amortiguan la caída, y recién peleado te quedas en guardia.
local Fluidez = {}

-- f: qué tan firme es (vueltas por segundo). z: qué tan pronto se calma (1 = sin pasarse). antes: cuánto ve por delante de la pose, en
-- segundos; un resorte llega tarde 2z/(2πf), así que con eso mismo llega a tiempo y con más se adelanta.
type Fibra = { f: number, z: number, antes: number }
local TRONCO: Fibra, PIERNA: Fibra = { f = 11, z = 0.72, antes = 0.04 }, { f = 11, z = 0.7, antes = 0.033 }
local FIBRAS: { [string]: Fibra } = {
	Root = TRONCO, LeftHip = TRONCO, RightHip = TRONCO, LeftKnee = PIERNA, RightKnee = PIERNA, LeftAnkle = PIERNA, RightAnkle = PIERNA,
	Waist = { f = 10, z = 0.68, antes = 0.038 }, Neck = { f = 6, z = 0.62, antes = 0.008 },
	RightShoulder = { f = 10, z = 0.62, antes = 0.032 }, RightElbow = { f = 9.5, z = 0.6, antes = 0.028 }, RightWrist = { f = 8.5, z = 0.52, antes = 0.022 },
	LeftShoulder = { f = 8.5, z = 0.58, antes = 0.02 }, LeftElbow = { f = 7.5, z = 0.52, antes = 0.006 }, LeftWrist = { f = 7, z = 0.5, antes = 0 },
	-- los de andar
	Inclina = { f = 4.5, z = 0.72, antes = 0 }, Cadera = { f = 4, z = 0.85, antes = 0 }, Rodillas = { f = 3.2, z = 0.55, antes = 0 }, Guardia = { f = 2.2, z = 0.95, antes = 0 },
}
export type Paso = { a: number, b: number, c: number, d: number, antes: number }
export type Pasos = { [string]: Paso }

-- Cuánto avanza cada resorte en `dt`. Es la solución exacta: no se vuelve loco aunque un cuadro dure mucho.
local pasos: Pasos, ultimo = {}, -1
for nombre, q in FIBRAS do
	pasos[nombre] = { a = 0, b = 0, c = 0, d = 0, antes = q.antes }
end
function Fluidez.pasos(dt: number): Pasos
	if math.abs(dt - ultimo) > 1e-5 then
		ultimo = dt
		for nombre, q in FIBRAS do
			local p, w = pasos[nombre], 2 * math.pi * q.f
			local wd = w * math.sqrt(1 - q.z * q.z)
			local e, co, se, r = math.exp(-q.z * w * dt), math.cos(wd * dt), math.sin(wd * dt), q.z * w / wd
			p.a, p.b, p.c, p.d = e * (co + r * se), e * se / wd, -e * w * w / wd * se, e * (co - r * se)
		end
	end
	return pasos
end

local QUIETO = Vector3.zero
-- Un cuadro de una articulación: de dónde está, a dónde va y con qué giro venía. Devuelve dónde queda y su giro.
function Fluidez.girar(k: Paso, esta: CFrame, meta: CFrame, giro: Vector3): (CFrame, Vector3)
	local eje, ang = (meta:Inverse() * esta):ToAxisAngle()
	local d = if ang == ang and math.abs(ang) > 1e-5 then eje * ang else QUIETO
	local d2, g2 = d * k.a + giro * k.b, d * k.c + giro * k.d
	local n = d2.Magnitude
	if n < 0.001 and g2.Magnitude < 0.02 then
		return meta, QUIETO
	end
	return if n < 1e-5 then meta else meta * CFrame.fromAxisAngle(d2 / n, n), g2
end
function Fluidez.mover(k: Paso, esta: Vector3, meta: Vector3, va: Vector3): (Vector3, Vector3)
	local d = esta - meta
	return meta + d * k.a + va * k.b, d * k.c + va * k.d
end
local function uno(k: Paso, esta: number, meta: number, va: number): (number, number)
	local d = esta - meta
	return meta + d * k.a + va * k.b, d * k.c + va * k.d
end

-- ===== Andar =====
export type Andar = {
	sigue: Vector3, -- la velocidad de hace un momento: lo que falta para la de ahora es el empujón que se siente
	cabeceo: number, vCabeceo: number, ladeo: number, vLadeo: number, -- grados
	cadera: number, vCadera: number, reversa: boolean,
	baja: number, vBaja: number, cae: number, -- studs que se agacha al caer, y lo más rápido que venía cayendo
	guardia: number, vGuardia: number,
	suma: { [string]: CFrame },
}
function Fluidez.nuevo(): Andar
	return {
		sigue = QUIETO, cabeceo = 0, vCabeceo = 0, ladeo = 0, vLadeo = 0, cadera = 0, vCadera = 0, reversa = false,
		baja = 0, vBaja = 0, cae = 0, guardia = 0, vGuardia = 0, suma = {},
	}
end

local function g(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end
-- Lo que se le suma a cada articulación por cómo se mueve el cuerpo; nil si está quieto. `peso`: cuánto se nota (menos durante un ataque).
-- `peleando`: acaba de golpear; parado, se queda de lado y con las rodillas dobladas.
function Fluidez.andar(s: Andar, raiz: BasePart, alto: number, dt: number, peso: number, peleando: boolean): { [string]: CFrame }?
	local v, lugar = raiz.AssemblyLinearVelocity, raiz.CFrame
	if v ~= v then
		return nil
	end
	local va = Vector3.new(v.X, 0, v.Z)
	s.sigue += (va - s.sigue) * (1 - math.exp(-9 * dt))
	local empuja, anda = lugar:VectorToObjectSpace(va - s.sigue), lugar:VectorToObjectSpace(va)
	local rapidez = anda.Magnitude
	local k = pasos.Inclina
	s.cabeceo, s.vCabeceo = uno(k, s.cabeceo, -(math.clamp(-empuja.Z, -22, 22) * 0.8 + math.clamp(-anda.Z, 0, 26) * 0.3) * peso, s.vCabeceo)
	s.ladeo, s.vLadeo = uno(k, s.ladeo, -math.clamp(empuja.X, -22, 22) * peso, s.vLadeo)

	-- La cadera se pone en la línea por donde caminas; si vas hacia atrás, al revés (y no brinca de un lado a otro justo en medio).
	local cadera = 0
	if rapidez > 2.5 then
		local rumbo = math.deg(math.atan2(-anda.X, -anda.Z))
		local abierto = math.abs(rumbo)
		s.reversa = if s.reversa then abierto > 80 else abierto > 112
		if s.reversa then
			rumbo -= 180 * math.sign(rumbo)
		end
		cadera = math.clamp(rumbo, -58, 58) * math.min((rapidez - 2.5) / 6, 1) * peso
	end
	s.cadera, s.vCadera = uno(pasos.Cadera, s.cadera, cadera, s.vCadera)

	if v.Y < -6 then
		s.cae = math.min(s.cae, v.Y)
	else
		if s.cae < -36 and v.Y < 12 then -- tocó el piso (y no es que haya vuelto a saltar en el aire). Bajar un escalón de la selva no cuenta
			s.vBaja += math.min(-s.cae * 0.19, 22) * (if rapidez > 8 then 0.55 else 1) * peso
		end
		s.cae = 0
	end
	s.baja, s.vBaja = uno(pasos.Rodillas, s.baja, 0, s.vBaja)
	s.guardia, s.vGuardia = uno(pasos.Guardia, s.guardia, if peleando and rapidez < 2 and math.abs(v.Y) < 4 then 1 else 0, s.vGuardia)

	local p, r, c, h, w = s.cabeceo, s.ladeo, s.cadera, math.clamp(s.baja, 0, 0.9), math.clamp(s.guardia, 0, 1)
	if math.abs(p) + math.abs(r) + math.abs(c) < 0.05 and h < 0.004 and w < 0.004 then
		return nil
	end
	local dobla = math.deg(math.acos(1 - h / (2 * alto))) -- con ese doblez, el pie no se despega del piso
	local suma = s.suma
	suma.Root = CFrame.new(0, -h - 0.1 * w * alto, 0) * g(p * 0.62, 0, r * 0.62) * g(0, c - 16 * w)
	suma.Waist = g(0, -c * 0.92 + 12 * w) * g(p * 0.38 - dobla * 0.35 - 3 * w, 0, r * 0.38)
	suma.Neck = g(-p * 0.5 + dobla * 0.2, 4 * w, -r * 0.55)
	suma.LeftHip, suma.LeftKnee, suma.LeftAnkle = g(dobla + 21 * w, 0, -4 * w), g(-2 * dobla - 27 * w), g(dobla + 6 * w)
	suma.RightHip, suma.RightKnee, suma.RightAnkle = g(dobla - 9 * w, 0, 6 * w), g(-2 * dobla - 17 * w), g(dobla + 26 * w)
	local brazos = p * 0.55 -- se quedan atrás del cuerpo
	suma.LeftShoulder, suma.RightShoulder = g(brazos, 0, -dobla * 0.5 - 4 * w), g(brazos * 0.6, 0, dobla * 0.35)
	return suma
end

return Fluidez
