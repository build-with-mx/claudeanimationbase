--!strict
-- Animaciones de combate hechas con código: giran las articulaciones encima de la animación normal.
-- Funcionan con los avatares R15 nuevos (AnimationConstraint) y con los viejos (Motor6D).
local RunService = game:GetService("RunService")
local Firme = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Firme"))
local Fluidez = require(script.Parent.Fluidez)
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Animaciones = {}

-- e: cómo llega a este cuadro. nil = golpe (rápido y frena), "l" = parejo, "s" = suave, "a" = acelera.
type Cuadro = { t: number, a: { [string]: CFrame }, e: string? }
type Activa = {
	cuadros: { Cuadro }, inicio: number, total: number, fija: boolean, bucle: boolean,
	golpe: number, real: number, -- momento del impacto en la pose y cuándo ocurre de verdad el daño: se estira la preparación
	freno: number, -- cuánto se queda clavado en el impacto (sólo si le va a dar a alguien): así se siente que el arma topó
	cede: boolean?, -- es un ataque (o su resaca): el remate del Rework II lo puede relevar
	alCorrer: { Cuadro }?, -- lo que sigue si echa a correr a media animación: la misma, sin las piernas
}
type Cuerpo = {
	juntas: { [string]: any }, revisar: number, activa: Activa?, muerto: boolean,
	desde: { [string]: CFrame }, -- postura en la que estaba al empezar la animación actual (para mezclar)
	extra: { [string]: CFrame }, base: { [string]: CFrame }, puesto: { [string]: CFrame },
	guardia: { [string]: CFrame },
	pesa: number, -- qué tanto se mece al caminar el brazo que carga: 1 = como siempre
	combo: number, -- en qué golpe seguido va
	alto: number, -- estatura del avatar (1 = normal)
	giro: { [string]: Vector3 }, sube: Vector3, -- con qué giro viene cada articulación, y el cuerpo entero (ver Fluidez)
	andar: Fluidez.Andar, pelea: number, -- cuándo dio su último golpe
	lejos: boolean, -- no se alcanza a notar: sólo la pose
}

local function g(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end
local NADA = CFrame.new()
-- Cuerpo entero: se eleva `alto` studs y gira.
local function flota(alto: number, x: number?, y: number?, z: number?): CFrame
	return CFrame.new(0, alto, 0) * g(x or 0, y, z)
end
-- Igual, pero además sale despedido hacia atrás.
local function vuela(alto: number, atras: number, x: number): CFrame
	return CFrame.new(0, alto, atras) * g(x)
end

-- Muñeca: con -85 el arma queda recta con el brazo; con 0 queda perpendicular a él.
-- Hombro: +X levanta el brazo al frente; el derecho se abre con +Z y el izquierdo con -Z.
-- Cintura: Y gira (+ = izquierda), -X inclina adelante. Rodilla: -X dobla. Entre dos cuadros nunca más de 180°.
local POSES: { [string]: { Cuadro } } = {
	-- ===== Combo de espada: cuatro golpes distintos =====
	Tajo = {
		{ t = 0.07, a = { RightShoulder = g(155, 0, 42), Waist = g(8, -40), LeftShoulder = g(30, 0, -35), Root = flota(0.1, 0, -12), LeftHip = g(25), LeftKnee = g(-30), RightHip = g(-10) } },
		{ t = 0.16, a = { RightWrist = g(-55), RightShoulder = g(35, 0, -40), Waist = g(-20, 48), LeftShoulder = g(-45, 0, -40), Root = flota(-0.25, -6, 14), RightHip = g(35), RightKnee = g(-35), LeftHip = g(-32) } },
		{ t = 0.26, a = { RightWrist = g(-60), RightShoulder = g(22, 0, -50), Waist = g(-18, 55), LeftShoulder = g(-45, 0, -40), Root = flota(-0.2, -4, 16), RightHip = g(32), RightKnee = g(-32), LeftHip = g(-30) } },
		{ t = 0.5, a = {}, e = "s" },
	},
	TajoInverso = {
		{ t = 0.07, a = { RightWrist = g(-65), RightShoulder = g(62, 0, -65), Waist = g(-10, 55), LeftShoulder = g(20, 0, 10), Root = flota(-0.1, 0, 14) } },
		{ t = 0.16, a = { RightWrist = g(-80), RightShoulder = g(92, 0, 78), Waist = g(-6, -48), LeftShoulder = g(-35, 0, -55), Root = flota(-0.2, 0, -16), LeftHip = g(34), LeftKnee = g(-36), RightHip = g(-28) } },
		{ t = 0.26, a = { RightWrist = g(-70), RightShoulder = g(105, 0, 88), Waist = g(0, -55), LeftShoulder = g(-35, 0, -55), Root = flota(-0.1, 0, -18), LeftHip = g(30), LeftKnee = g(-30), RightHip = g(-24) } },
		{ t = 0.5, a = {}, e = "s" },
	},
	TajoBajo = { -- barrida casi a ras del suelo, girando
		{ t = 0.06, a = { Root = flota(-0.9, 0, -75), Waist = g(-22, -35), RightShoulder = g(62, 0, 55), RightWrist = g(-78), LeftShoulder = g(45, 0, -55), RightHip = g(70), RightKnee = g(-110), LeftHip = g(-5, 0, -30), LeftKnee = g(-30) } },
		{ t = 0.15, a = { Root = flota(-1.15, -5, 60), Waist = g(-26, 38), RightShoulder = g(58, 0, -25), RightWrist = g(-82), LeftShoulder = g(-15, 0, -80), RightHip = g(80), RightKnee = g(-120), LeftHip = g(12, 0, -48), LeftKnee = g(-10) } },
		{ t = 0.25, e = "l", a = { Root = flota(-0.9, 0, 215), Waist = g(-18, 30), RightShoulder = g(65, 0, 20), RightWrist = g(-80), LeftShoulder = g(20, 0, -85), RightHip = g(70), RightKnee = g(-105), LeftHip = g(10, 0, -40), LeftKnee = g(-15) } },
		{ t = 0.34, e = "l", a = { Root = flota(-0.3, 0, 359.9), Waist = g(-10), RightShoulder = g(60, 0, 40), RightWrist = g(-60), RightHip = g(35), RightKnee = g(-50), LeftHip = g(-10) } },
		{ t = 0.341, a = { Root = flota(-0.3), Waist = g(-10), RightShoulder = g(60, 0, 40), RightWrist = g(-60), RightHip = g(35), RightKnee = g(-50), LeftHip = g(-10) } },
		{ t = 0.55, a = {}, e = "s" },
	},
	TajoAlto = { -- salto y corte de arriba abajo
		{ t = 0.07, a = { Root = flota(1.1, 18), RightShoulder = g(164, 0, 16), LeftShoulder = g(158, 0, -12), Waist = g(26, -14), RightHip = g(20), RightKnee = g(-95), LeftHip = g(-20), LeftKnee = g(-75), Neck = g(12) } },
		{ t = 0.15, e = "a", a = { Root = flota(1, -24), RightWrist = g(-60), RightShoulder = g(62, 0, -8), LeftShoulder = g(62, 0, 10), Waist = g(-34), RightHip = g(60), RightKnee = g(-70), LeftHip = g(15), LeftKnee = g(-70) } },
		{ t = 0.23, a = { Root = flota(-0.65), RightWrist = g(-40), RightShoulder = g(12, 0, -16), LeftShoulder = g(16, 0, 14), Waist = g(-50, 10), RightHip = g(82), RightKnee = g(-98), LeftHip = g(-28), LeftKnee = g(-40) } },
		{ t = 0.4, a = { Root = flota(-0.6), RightWrist = g(-40), RightShoulder = g(12, 0, -16), LeftShoulder = g(16, 0, 14), Waist = g(-44, 10), RightHip = g(76), RightKnee = g(-92), LeftHip = g(-26), LeftKnee = g(-38) } },
		{ t = 0.68, a = {}, e = "s" },
	},
	TajoFuerte = {
		{ t = 0.14, a = { RightShoulder = g(120, 0, 70), LeftShoulder = g(60, 0, 25), Waist = g(5, -60), Root = flota(-0.5, 0, -25), RightKnee = g(-55), RightHip = g(20), LeftHip = g(40), LeftKnee = g(-45) } },
		{ t = 0.25, e = "s", a = { RightShoulder = g(195, 0, 25), LeftShoulder = g(160, 0, 5), Waist = g(22, -30), Root = flota(1.2, 10, -10), RightKnee = g(-75), RightHip = g(-15), LeftHip = g(45), LeftKnee = g(-80) } },
		{ t = 0.32, e = "a", a = { RightWrist = g(-35), RightShoulder = g(18, 0, -28), LeftShoulder = g(18, 0, 22), Waist = g(-48, 28), Root = flota(-0.5, -8, 10), RightHip = g(65), RightKnee = g(-75), LeftHip = g(-42), LeftKnee = g(-20) } },
		{ t = 0.5, a = { RightWrist = g(-35), RightShoulder = g(12, 0, -34), LeftShoulder = g(14, 0, 24), Waist = g(-44, 32), Root = flota(-0.5, -6, 12), RightHip = g(62), RightKnee = g(-72), LeftHip = g(-40), LeftKnee = g(-20) } },
		{ t = 0.8, a = {}, e = "s" },
	},
	Giro = {
		{ t = 0.07, a = { RightWrist = g(-85), RightShoulder = g(80, 0, 20), LeftShoulder = g(70, 0, 20), Waist = g(-15, 40), Root = flota(-0.7, 0, 40), RightKnee = g(-60), LeftKnee = g(-60), RightHip = g(40), LeftHip = g(40) } },
		{ t = 0.15, e = "a", a = { RightWrist = g(-85), RightShoulder = g(88, 0, 85), LeftShoulder = g(75, 0, -85), Waist = g(-5, -15), Root = flota(0.2, 0, -90), RightKnee = g(-20) } },
		{ t = 0.25, e = "l", a = { RightWrist = g(-85), RightShoulder = g(88, 0, 88), LeftShoulder = g(80, 0, -88), Root = flota(0.9, -8, -260), RightKnee = g(-60), LeftKnee = g(-20) } },
		{ t = 0.35, e = "l", a = { RightWrist = g(-85), RightShoulder = g(88, 0, 88), LeftShoulder = g(80, 0, -88), Root = flota(0.9, 8, -430), LeftKnee = g(-60), RightKnee = g(-20) } },
		{ t = 0.45, e = "l", a = { RightWrist = g(-75), RightShoulder = g(70, 0, 70), LeftShoulder = g(40, 0, -70), Root = flota(-0.4, 0, -600), RightHip = g(40), RightKnee = g(-65), LeftHip = g(-10) } },
		{ t = 0.53, a = { RightWrist = g(-65), RightShoulder = g(50, 0, 60), LeftShoulder = g(20, 0, -55), Root = flota(-0.4, 0, -719.9), RightHip = g(45), RightKnee = g(-65), LeftHip = g(-15) } },
		{ t = 0.531, a = { RightWrist = g(-65), RightShoulder = g(50, 0, 60), LeftShoulder = g(20, 0, -55), Root = flota(-0.4), RightHip = g(45), RightKnee = g(-65), LeftHip = g(-15) } },
		{ t = 0.8, a = {}, e = "s" },
	},
	Estocada = {
		{ t = 0.05, a = { RightWrist = g(-95), RightShoulder = g(35, 0, 30), RightElbow = g(85), LeftShoulder = g(85, 0, 25), Waist = g(-15, -55), Root = flota(-0.7), RightHip = g(30), RightKnee = g(-60), LeftHip = g(50), LeftKnee = g(-70) } },
		{ t = 0.11, a = { RightWrist = g(-75), RightShoulder = g(98, 0, -6), Waist = g(-38, 42), LeftShoulder = g(-75, 0, -35), Root = flota(-0.6, -18), RightHip = g(80), RightKnee = g(-60), LeftHip = g(-55), LeftKnee = g(-10) } },
		{ t = 0.28, a = { RightWrist = g(-75), RightShoulder = g(98, 0, -6), Waist = g(-38, 42), LeftShoulder = g(-75, 0, -35), Root = flota(-0.6, -18), RightHip = g(80), RightKnee = g(-60), LeftHip = g(-55), LeftKnee = g(-10) } },
		{ t = 0.4, a = { RightWrist = g(-85), RightShoulder = g(70, 0, 85), Waist = g(-10, -35), LeftShoulder = g(-20, 0, -45), Root = flota(-0.9, 0, -20), RightHip = g(50), RightKnee = g(-90), LeftHip = g(-20), LeftKnee = g(-50) } },
		{ t = 0.56, a = { RightWrist = g(-85), RightShoulder = g(66, 0, 88), Waist = g(-10, -38), LeftShoulder = g(-20, 0, -45), Root = flota(-0.9, 0, -20), RightHip = g(50), RightKnee = g(-90), LeftHip = g(-20), LeftKnee = g(-50) } },
		{ t = 0.85, a = {}, e = "s" },
	},
	-- ===== Combo de dagas: una corta mientras la otra ya va para atrás =====
	Daga = { -- la derecha, de arriba abajo
		{ t = 0.05, a = { RightShoulder = g(138, 0, 58), RightElbow = g(34), RightWrist = g(-40), LeftShoulder = g(46, 0, -26), LeftElbow = g(74), LeftWrist = g(-40), Waist = g(6, -38), Root = flota(-0.35, 0, -16), RightHip = g(-14), LeftHip = g(34), LeftKnee = g(-44) } },
		{ t = 0.11, a = { RightShoulder = g(44, 0, -46), RightWrist = g(-64), LeftShoulder = g(72, 0, -78), LeftElbow = g(56), LeftWrist = g(-44), Waist = g(-22, 46), Root = flota(-0.6, -8, 18), RightHip = g(48), RightKnee = g(-52), LeftHip = g(-36), LeftKnee = g(-14) } },
		{ t = 0.18, e = "l", a = { RightShoulder = g(26, 0, -56), RightWrist = g(-60), LeftShoulder = g(92, 0, -92), LeftElbow = g(48), LeftWrist = g(-44), Waist = g(-20, 54), Root = flota(-0.55, -6, 22), RightHip = g(44), RightKnee = g(-48), LeftHip = g(-34), LeftKnee = g(-14) } },
		{ t = 0.4, a = {}, e = "s" },
	},
	DagaIzq = { -- la izquierda, cruzando para el otro lado
		{ t = 0.05, a = { LeftShoulder = g(132, 0, -64), LeftElbow = g(30), LeftWrist = g(-44), RightShoulder = g(34, 0, 22), RightElbow = g(78), RightWrist = g(-40), Waist = g(4, 42), Root = flota(-0.4, 0, 18), LeftHip = g(-14), RightHip = g(36), RightKnee = g(-46) } },
		{ t = 0.11, a = { LeftShoulder = g(56, 0, 48), LeftWrist = g(-66), RightShoulder = g(58, 0, 82), RightElbow = g(54), RightWrist = g(-44), Waist = g(-20, -46), Root = flota(-0.65, -8, -18), LeftHip = g(50), LeftKnee = g(-54), RightHip = g(-36), RightKnee = g(-14) } },
		{ t = 0.18, e = "l", a = { LeftShoulder = g(38, 0, 58), LeftWrist = g(-62), RightShoulder = g(76, 0, 94), RightElbow = g(46), RightWrist = g(-44), Waist = g(-18, -54), Root = flota(-0.6, -6, -22), LeftHip = g(46), LeftKnee = g(-50), RightHip = g(-34), RightKnee = g(-14) } },
		{ t = 0.4, a = {}, e = "s" },
	},
	DagaCruz = { -- las cruza sobre el pecho y las abre de un jalón
		{ t = 0.06, a = { RightShoulder = g(98, 0, -36), RightElbow = g(58), RightWrist = g(-50), LeftShoulder = g(90, 0, 36), LeftElbow = g(66), LeftWrist = g(-50), Waist = g(-26), Neck = g(10), Root = flota(-0.8, -6), RightHip = g(52), RightKnee = g(-74), LeftHip = g(-16), LeftKnee = g(-48) } },
		{ t = 0.12, a = { RightShoulder = g(76, 0, 92), RightWrist = g(-78), LeftShoulder = g(76, 0, -92), LeftWrist = g(-78), Waist = g(14), Neck = g(6), Root = flota(0.5, 6), RightHip = g(24), RightKnee = g(-34), LeftHip = g(-30), LeftKnee = g(-20) } },
		{ t = 0.22, a = { RightShoulder = g(44, 0, 102), RightWrist = g(-74), LeftShoulder = g(44, 0, -102), LeftWrist = g(-74), Waist = g(16), Neck = g(8), Root = flota(0.1, 4), RightHip = g(22), RightKnee = g(-32), LeftHip = g(-26), LeftKnee = g(-20) } },
		{ t = 0.48, a = {}, e = "s" },
	},
	DagaGiro = { -- brinca hecha un trompo y cae con las dos abiertas, como alas
		{ t = 0.05, a = { Root = flota(-0.3, 0, -26), Waist = g(-8, -14), RightShoulder = g(79, 0, 84), RightWrist = g(-80), LeftShoulder = g(86, 0, 38), LeftElbow = g(26), LeftWrist = g(-74), RightHip = g(34), RightKnee = g(-56), LeftHip = g(28), LeftKnee = g(-52) } },
		{ t = 0.12, e = "l", a = { Root = flota(1.1, -10, 50), Waist = g(-4, 6), RightShoulder = g(80, 0, 90), RightWrist = g(-85), LeftShoulder = g(98, 0, -90), LeftWrist = g(-85), RightHip = g(26), RightKnee = g(-76), LeftHip = g(-6), LeftKnee = g(-34) } },
		{ t = 0.2, e = "l", a = { Root = flota(1.9, -8, 226), RightShoulder = g(98, 0, 90), RightWrist = g(-85), LeftShoulder = g(80, 0, -90), LeftWrist = g(-85), RightHip = g(-4), RightKnee = g(-36), LeftHip = g(28), LeftKnee = g(-78) } },
		{ t = 0.29, e = "l", a = { Root = flota(-0.4, -10, 359.9), Waist = g(-22), RightShoulder = g(20, 0, 86), RightWrist = g(-76), LeftShoulder = g(20, 0, -86), LeftWrist = g(-76), RightHip = g(62), RightKnee = g(-84), LeftHip = g(-10), LeftKnee = g(-60) } },
		{ t = 0.291, a = { Root = flota(-0.4, -10), Waist = g(-22), RightShoulder = g(20, 0, 86), RightWrist = g(-76), LeftShoulder = g(20, 0, -86), LeftWrist = g(-76), RightHip = g(62), RightKnee = g(-84), LeftHip = g(-10), LeftKnee = g(-60) } },
		{ t = 0.42, a = { Root = flota(-0.9, -6), Waist = g(-30), Neck = g(20), RightShoulder = g(-34, 0, 66), RightWrist = g(-70), LeftShoulder = g(-34, 0, -66), LeftWrist = g(-70), RightHip = g(76), RightKnee = g(-102), LeftHip = g(-16), LeftKnee = g(-66) } },
		{ t = 0.76, a = {}, e = "s" },
	},
	Danza = { -- dos vueltas enteras con los brazos abiertos: las hojas son las aspas
		{ t = 0.07, a = { Root = flota(-0.7, 0, -50), Waist = g(-12, -34), RightShoulder = g(68, 0, 82), RightWrist = g(-80), LeftShoulder = g(86, 0, 34), LeftElbow = g(24), LeftWrist = g(-76), RightHip = g(42), RightKnee = g(-64), LeftHip = g(36), LeftKnee = g(-62) } },
		{ t = 0.14, e = "a", a = { Root = flota(-0.3, 0, 70), RightShoulder = g(80, 0, 90), RightWrist = g(-85), LeftShoulder = g(94, 0, -90), LeftWrist = g(-85), RightHip = g(34), RightKnee = g(-56), LeftHip = g(-8), LeftKnee = g(-22) } },
		{ t = 0.23, e = "l", a = { Root = flota(0.4, -6, 220), RightShoulder = g(94, 0, 90), RightWrist = g(-85), LeftShoulder = g(80, 0, -90), LeftWrist = g(-85), RightHip = g(-6), RightKnee = g(-24), LeftHip = g(36), LeftKnee = g(-62) } },
		{ t = 0.32, e = "l", a = { Root = flota(0.9, 6, 380), RightShoulder = g(80, 0, 90), RightWrist = g(-85), LeftShoulder = g(94, 0, -90), LeftWrist = g(-85), RightHip = g(38), RightKnee = g(-70), LeftHip = g(-6), LeftKnee = g(-26) } },
		{ t = 0.41, e = "l", a = { Root = flota(0.8, -4, 540), RightShoulder = g(94, 0, 90), RightWrist = g(-85), LeftShoulder = g(80, 0, -90), LeftWrist = g(-85), RightHip = g(-4), RightKnee = g(-26), LeftHip = g(34), LeftKnee = g(-66) } },
		{ t = 0.5, e = "l", a = { Root = flota(0, 0, 690), RightShoulder = g(76, 0, 88), RightWrist = g(-82), LeftShoulder = g(76, 0, -88), LeftWrist = g(-82), RightHip = g(40), RightKnee = g(-60), LeftHip = g(-10), LeftKnee = g(-40) } },
		{ t = 0.55, a = { Root = flota(-0.7, 0, 719.9), Waist = g(-20), RightShoulder = g(30, 0, 84), RightWrist = g(-76), LeftShoulder = g(30, 0, -84), LeftWrist = g(-76), RightHip = g(64), RightKnee = g(-88), LeftHip = g(-14), LeftKnee = g(-58) } },
		{ t = 0.551, a = { Root = flota(-0.7), Waist = g(-20), RightShoulder = g(30, 0, 84), RightWrist = g(-76), LeftShoulder = g(30, 0, -84), LeftWrist = g(-76), RightHip = g(64), RightKnee = g(-88), LeftHip = g(-14), LeftKnee = g(-58) } },
		{ t = 0.7, a = { Root = flota(-0.9), Waist = g(-28), Neck = g(18), RightShoulder = g(-30, 0, 62), RightWrist = g(-70), LeftShoulder = g(-30, 0, -62), LeftWrist = g(-70), RightHip = g(74), RightKnee = g(-100), LeftHip = g(-16), LeftKnee = g(-64) } },
		{ t = 1, a = {}, e = "s" },
	},
	Vuelo = { -- acostado en el aire, con los brazos hacia atrás como las alas de un escarabajo; al llegar las cruza
		{ t = 0.05, a = { Root = flota(-0.5, -26), Waist = g(-26), Neck = g(32), RightShoulder = g(-26, 0, 66), RightWrist = g(-80), LeftShoulder = g(-26, 0, -66), LeftWrist = g(-80), RightHip = g(62), RightKnee = g(-84), LeftHip = g(-32), LeftKnee = g(-18) } },
		{ t = 0.12, a = { Root = flota(0.5, -58), Waist = g(-8), Neck = g(44), RightShoulder = g(-14, 0, 96), RightWrist = g(-84), LeftShoulder = g(-14, 0, -96), LeftWrist = g(-84), RightHip = g(-6), RightKnee = g(-12), LeftHip = g(-10), LeftKnee = g(-32) } },
		{ t = 0.26, e = "l", a = { Root = flota(0.4, -52), Waist = g(-8), Neck = g(42), RightShoulder = g(-22, 0, 86), RightWrist = g(-84), LeftShoulder = g(-22, 0, -86), LeftWrist = g(-84), RightHip = g(-8), RightKnee = g(-26), LeftHip = g(-6), LeftKnee = g(-12) } },
		{ t = 0.35, a = { Root = flota(-0.9), Waist = g(-34), Neck = g(18), RightShoulder = g(64, 0, -46), RightWrist = g(-66), LeftShoulder = g(64, 0, 46), LeftWrist = g(-66), RightHip = g(76), RightKnee = g(-98), LeftHip = g(-18), LeftKnee = g(-62) } },
		{ t = 0.5, a = { Root = flota(-0.8), Waist = g(-10), Neck = g(10), RightShoulder = g(34, 0, 84), RightWrist = g(-74), LeftShoulder = g(34, 0, -84), LeftWrist = g(-74), RightHip = g(68), RightKnee = g(-90), LeftHip = g(-16), LeftKnee = g(-56) } },
		{ t = 0.82, a = {}, e = "s" },
	},
	-- ===== Combo de lanza =====
	Punzada = {
		{ t = 0.08, a = { RightWrist = g(-95), RightShoulder = g(30, 0, 22), RightElbow = g(80), LeftShoulder = g(75, 0, 35), Waist = g(0, -50), Root = flota(-0.2, 0, -12) } },
		{ t = 0.15, a = { RightWrist = g(-80), RightShoulder = g(95), LeftShoulder = g(70, 0, 45), Waist = g(-20, 38), Root = flota(-0.4, -6, 8), RightHip = g(52), RightKnee = g(-48), LeftHip = g(-38) } },
		{ t = 0.27, a = { RightWrist = g(-80), RightShoulder = g(95), LeftShoulder = g(70, 0, 45), Waist = g(-20, 38), Root = flota(-0.4, -6, 8), RightHip = g(50), RightKnee = g(-46), LeftHip = g(-36) } },
		{ t = 0.52, a = {}, e = "s" },
	},
	PunzadaAlta = {
		{ t = 0.08, a = { RightWrist = g(-125), RightShoulder = g(165, 0, 28), RightElbow = g(62), LeftShoulder = g(95, 0, 20), Waist = g(16, -42), Root = flota(0.5, 6), RightKnee = g(-70), LeftKnee = g(-30) } },
		{ t = 0.15, e = "a", a = { RightWrist = g(-85), RightShoulder = g(112, 0, -4), LeftShoulder = g(-45, 0, -45), Waist = g(-32, 36), Root = flota(-0.3, -8), RightHip = g(58), RightKnee = g(-52), LeftHip = g(-44) } },
		{ t = 0.27, a = { RightWrist = g(-85), RightShoulder = g(108, 0, -4), LeftShoulder = g(-45, 0, -45), Waist = g(-30, 36), Root = flota(-0.3, -8), RightHip = g(56), RightKnee = g(-50), LeftHip = g(-42) } },
		{ t = 0.52, a = {}, e = "s" },
	},
	PunzadaGiro = { -- tercero: estocada a fondo, y sale de ella con una vuelta entera
		{ t = 0.06, a = { RightWrist = g(-92), RightShoulder = g(26, 0, 40), RightElbow = g(88), LeftShoulder = g(84, 0, 34), Waist = g(-10, -56), Neck = g(4, 42), Root = flota(-0.5, 0, -22), RightHip = g(28), RightKnee = g(-62), LeftHip = g(46), LeftKnee = g(-64) } },
		{ t = 0.14, a = { RightWrist = g(-80), RightShoulder = g(96, 0, -4), LeftShoulder = g(-55, 0, -40), Waist = g(-28, 36), Root = flota(-0.7, -6), RightHip = g(78), RightKnee = g(-72), LeftHip = g(-52) } },
		{ t = 0.19, a = { RightWrist = g(-82), RightShoulder = g(94, 0, 8), LeftShoulder = g(-40, 0, -50), Waist = g(-24, 26), Root = flota(-0.7, -5, -10), RightHip = g(74), RightKnee = g(-72), LeftHip = g(-46) } },
		{ t = 0.3, e = "l", a = { RightWrist = g(-88), RightShoulder = g(88, 0, 80), LeftShoulder = g(74, 0, -70), Waist = g(-6, -14), Root = flota(-0.1, 0, -185), RightHip = g(24), RightKnee = g(-52), LeftHip = g(10), LeftKnee = g(-36) } },
		{ t = 0.4, a = { RightWrist = g(-74), RightShoulder = g(56, 0, 52), LeftShoulder = g(30, 0, -40), Waist = g(-6, -10), Root = flota(-0.2, 0, -359.9), RightHip = g(26), RightKnee = g(-42), LeftHip = g(-8), LeftKnee = g(-20) } },
		{ t = 0.401, a = { RightWrist = g(-74), RightShoulder = g(56, 0, 52), LeftShoulder = g(30, 0, -40), Waist = g(-6, -10), Root = flota(-0.2), RightHip = g(26), RightKnee = g(-42), LeftHip = g(-8), LeftKnee = g(-20) } },
		{ t = 0.62, a = {}, e = "s" },
	},
	PunzadaFuerte = { -- cuarto golpe: se agacha, junta fuerza atrás y se lanza con todo el cuerpo
		{ t = 0.1, a = { RightWrist = g(-98), RightShoulder = g(18, 0, 34), RightElbow = g(94), LeftShoulder = g(94, 0, 30), Waist = g(-14, -64), Neck = g(6, 48), Root = flota(-1, 0, -20), RightHip = g(34), RightKnee = g(-82), LeftHip = g(66), LeftKnee = g(-86) } },
		{ t = 0.18, e = "a", a = { RightWrist = g(-78), RightShoulder = g(98, 0, -8), LeftShoulder = g(-72, 0, -40), Waist = g(-34, 46), Neck = g(12, -30), Root = flota(-0.3, -20, 8), RightHip = g(86), RightKnee = g(-58), LeftHip = g(-56), LeftKnee = g(-8) } },
		{ t = 0.38, a = { RightWrist = g(-78), RightShoulder = g(96, 0, -8), LeftShoulder = g(-68, 0, -42), Waist = g(-30, 46), Neck = g(12, -30), Root = flota(-0.45, -17, 8), RightHip = g(84), RightKnee = g(-62), LeftHip = g(-54), LeftKnee = g(-10) } },
		{ t = 0.72, a = {}, e = "s" },
	},
	-- ===== Martillo =====
	Mazazo = {
		{ t = 0.1, a = { RightShoulder = g(165, 0, 52), LeftShoulder = g(140, 0, 0), Waist = g(10, -52), Root = flota(-0.2, 0, -22), RightKnee = g(-40), LeftHip = g(20), LeftKnee = g(-20) } },
		{ t = 0.18, e = "s", a = { RightShoulder = g(202, 0, 20), LeftShoulder = g(188, 0, 8), Waist = g(28, -24), Root = flota(0.9, 14, -8), RightHip = g(-18), RightKnee = g(-50), LeftHip = g(42), LeftKnee = g(-85) } },
		{ t = 0.24, e = "a", a = { RightWrist = g(-28), RightShoulder = g(26, 0, -14), LeftShoulder = g(30, 0, 12), Waist = g(-56, 14), Root = flota(-0.7, -8), LeftHip = g(80), LeftKnee = g(-92), RightHip = g(-34), RightKnee = g(-32) } },
		{ t = 0.46, a = { RightWrist = g(-28), RightShoulder = g(26, 0, -14), LeftShoulder = g(30, 0, 12), Waist = g(-50, 14), Root = flota(-0.65, -7), LeftHip = g(76), LeftKnee = g(-88), RightHip = g(-32), RightKnee = g(-32) } },
		{ t = 0.85, a = {}, e = "s" },
	},
	MazazoInverso = { -- de abajo hacia arriba, girando la cadera
		{ t = 0.11, a = { RightWrist = g(-40), RightShoulder = g(15, 0, -58), LeftShoulder = g(35, 0, -15), Waist = g(-38, 62), Root = flota(-0.7, 0, 32), RightHip = g(45), RightKnee = g(-70), LeftHip = g(20), LeftKnee = g(-55) } },
		{ t = 0.2, e = "a", a = { RightWrist = g(-82), RightShoulder = g(92, 0, 34), LeftShoulder = g(88, 0, -20), Waist = g(-8, -18), Root = flota(-0.1, 0, -20), RightHip = g(20), LeftHip = g(-10) } },
		{ t = 0.28, a = { RightWrist = g(-70), RightShoulder = g(165, 0, 72), LeftShoulder = g(118, 0, -36), Waist = g(18, -62), Root = flota(0.5, 6, -48), LeftHip = g(34), LeftKnee = g(-62), RightHip = g(-14) } },
		{ t = 0.46, a = { RightWrist = g(-70), RightShoulder = g(168, 0, 76), LeftShoulder = g(112, 0, -36), Waist = g(16, -60), Root = flota(0.1, 4, -46), LeftHip = g(26), LeftKnee = g(-36), RightHip = g(-14) } },
		{ t = 0.85, a = {}, e = "s" },
	},
	MazazoGiro = { -- tercero: el martillo lo arrastra una vuelta entera
		{ t = 0.1, a = { RightWrist = g(-74), RightShoulder = g(74, 0, 84), LeftShoulder = g(58, 0, -30), Waist = g(-12, -46), Root = flota(-0.6, 0, -46), RightHip = g(42), RightKnee = g(-66), LeftHip = g(26), LeftKnee = g(-48) } },
		{ t = 0.16, e = "a", a = { RightWrist = g(-84), RightShoulder = g(88, 0, 80), LeftShoulder = g(84, 0, -66), Waist = g(-8, -14), Root = flota(0.15, 0, 90), RightKnee = g(-44), LeftKnee = g(-20), LeftHip = g(16) } },
		{ t = 0.21, e = "l", a = { RightWrist = g(-84), RightShoulder = g(90, 0, 60), LeftShoulder = g(82, 0, -66), Waist = g(-8, 6), Root = flota(0.1, 0, 230), RightHip = g(24), RightKnee = g(-56), LeftKnee = g(-30) } },
		{ t = 0.27, a = { RightWrist = g(-82), RightShoulder = g(84, 0, 10), LeftShoulder = g(60, 0, -50), Waist = g(-14, 34), Root = flota(-0.5, 0, 359.9), RightHip = g(58), RightKnee = g(-72), LeftHip = g(-30), LeftKnee = g(-16) } },
		{ t = 0.271, a = { RightWrist = g(-82), RightShoulder = g(84, 0, 10), LeftShoulder = g(60, 0, -50), Waist = g(-14, 34), Root = flota(-0.5), RightHip = g(58), RightKnee = g(-72), LeftHip = g(-30), LeftKnee = g(-16) } },
		{ t = 0.46, a = { RightWrist = g(-76), RightShoulder = g(76, 0, -20), LeftShoulder = g(40, 0, -48), Waist = g(-14, 48), Root = flota(-0.5, 0, 14), RightHip = g(54), RightKnee = g(-68), LeftHip = g(-28), LeftKnee = g(-16) } },
		{ t = 0.85, a = {}, e = "s" },
	},
	MazazoSalto = { -- cuarto: brinca y parte el piso
		{ t = 0.09, a = { RightShoulder = g(150, 0, 34), LeftShoulder = g(138, 0, -8), Waist = g(12, -24), Root = flota(1.1, 6), RightHip = g(46), RightKnee = g(-100), LeftHip = g(16), LeftKnee = g(-78) } },
		{ t = 0.19, e = "s", a = { RightShoulder = g(208, 0, 12), LeftShoulder = g(198, 0, -10), Waist = g(34, -6), Neck = g(18), Root = flota(2.5, 20), RightHip = g(-12), RightKnee = g(-94), LeftHip = g(28), LeftKnee = g(-100) } },
		{ t = 0.26, e = "a", a = { RightWrist = g(-24), RightShoulder = g(22, 0, -12), LeftShoulder = g(26, 0, 12), Waist = g(-62), Neck = g(12), Root = flota(-0.9, -8), RightHip = g(84), RightKnee = g(-110), LeftHip = g(-12), LeftKnee = g(-66) } },
		{ t = 0.54, a = { RightWrist = g(-24), RightShoulder = g(22, 0, -12), LeftShoulder = g(26, 0, 12), Waist = g(-54), Neck = g(12), Root = flota(-0.85, -7), RightHip = g(80), RightKnee = g(-104), LeftHip = g(-10), LeftKnee = g(-62) } },
		{ t = 0.98, a = {}, e = "s" },
	},
	Salto = { -- mortal hacia adelante
		{ t = 0.06, a = { Root = flota(0.6, -40), RightHip = g(70), RightKnee = g(-110), LeftHip = g(60), LeftKnee = g(-100), RightShoulder = g(150, 0, 15), LeftShoulder = g(150, 0, -10), Waist = g(-15) } },
		{ t = 0.14, e = "l", a = { Root = flota(1.8, -190), RightHip = g(95), RightKnee = g(-125), LeftHip = g(95), LeftKnee = g(-125), RightShoulder = g(165), LeftShoulder = g(165), Waist = g(-35), Neck = g(-25) } },
		{ t = 0.23, e = "l", a = { Root = flota(1.6, -335), RightHip = g(60), RightKnee = g(-80), LeftHip = g(10), LeftKnee = g(-50), RightShoulder = g(195), LeftShoulder = g(185), Waist = g(20) } },
		{ t = 0.27, a = { Root = flota(0.2, -359.9), RightShoulder = g(90), LeftShoulder = g(90), Waist = g(-20), RightHip = g(65), RightKnee = g(-80), LeftHip = g(-10), LeftKnee = g(-40) } },
		{ t = 0.271, a = { Root = flota(0.2), RightShoulder = g(90), LeftShoulder = g(90), Waist = g(-20), RightHip = g(65), RightKnee = g(-80), LeftHip = g(-10), LeftKnee = g(-40) } },
		{ t = 0.34, a = { Root = flota(-0.8), RightWrist = g(-20), RightShoulder = g(22), LeftShoulder = g(24), Waist = g(-52), RightHip = g(82), RightKnee = g(-105), LeftHip = g(-10), LeftKnee = g(-60) } },
		{ t = 0.52, a = { Root = flota(-0.75), RightWrist = g(-20), RightShoulder = g(22), LeftShoulder = g(24), Waist = g(-46), RightHip = g(78), RightKnee = g(-100), LeftHip = g(-10), LeftKnee = g(-58) } },
		{ t = 0.85, a = {}, e = "s" },
	},
	GolpeSuelo = {
		{ t = 0.12, a = { RightShoulder = g(60, 0, 40), LeftShoulder = g(60, 0, -40), Waist = g(-25), Root = flota(-0.9), RightHip = g(55), LeftHip = g(55), RightKnee = g(-95), LeftKnee = g(-95) } },
		{ t = 0.24, e = "s", a = { RightShoulder = g(200, 0, 12), LeftShoulder = g(192, 0, -12), Waist = g(30), Neck = g(14), Root = flota(1.8, 10), RightHip = g(-15), RightKnee = g(-70), LeftHip = g(20), LeftKnee = g(-85) } },
		{ t = 0.31, e = "a", a = { RightWrist = g(-25), RightShoulder = g(28, 0, -10), LeftShoulder = g(32, 0, 10), Waist = g(-58), Root = flota(-0.8), RightHip = g(78), RightKnee = g(-105), LeftHip = g(-8), LeftKnee = g(-70) } },
		{ t = 0.56, a = { RightWrist = g(-25), RightShoulder = g(28, 0, -10), LeftShoulder = g(32, 0, 10), Waist = g(-50), Root = flota(-0.8), RightHip = g(74), RightKnee = g(-100), LeftHip = g(-6), LeftKnee = g(-66) } },
		{ t = 0.9, a = {}, e = "s" },
	},
	Ascendente = {
		{ t = 0.1, a = { RightWrist = g(-60), RightShoulder = g(-45, 0, 28), LeftShoulder = g(50, 0, -10), Waist = g(-42, -48), RightKnee = g(-80), LeftKnee = g(-80), RightHip = g(55), LeftHip = g(55), Root = flota(-1) } },
		{ t = 0.19, e = "a", a = { RightWrist = g(-75), RightShoulder = g(120, 0, -8), LeftShoulder = g(-40, 0, -45), Waist = g(5, 20), Root = flota(0.8, 6, 60), RightHip = g(-10), LeftHip = g(45), LeftKnee = g(-80) } },
		{ t = 0.28, a = { RightWrist = g(-80), RightShoulder = g(192, 0, -6), LeftShoulder = g(-35, 0, -55), Waist = g(28, 24), Neck = g(18), Root = flota(1.9, 8, 200), LeftHip = g(38), LeftKnee = g(-95), RightHip = g(-12), RightKnee = g(-25) } },
		{ t = 0.44, e = "l", a = { RightWrist = g(-80), RightShoulder = g(190, 0, 0), LeftShoulder = g(-30, 0, -50), Waist = g(20, 10), Root = flota(1.2, 4, 330), LeftHip = g(30), LeftKnee = g(-70) } },
		{ t = 0.54, a = { RightShoulder = g(80, 0, 30), LeftShoulder = g(20, 0, -30), Waist = g(-20), Root = flota(-0.5, 0, 359.9), RightHip = g(45), RightKnee = g(-70), LeftHip = g(20), LeftKnee = g(-50) } },
		{ t = 0.541, a = { RightShoulder = g(80, 0, 30), LeftShoulder = g(20, 0, -30), Waist = g(-20), Root = flota(-0.5), RightHip = g(45), RightKnee = g(-70), LeftHip = g(20), LeftKnee = g(-50) } },
		{ t = 0.85, a = {}, e = "s" },
	},
	-- ===== Boxeo: los Puños del Coloso =====
	Boxeo = { -- derecha: directo con todo el hombro
		{ t = 0.05, a = { RightShoulder = g(30, -14, 44), RightElbow = g(112), LeftShoulder = g(62, 12, -14), LeftElbow = g(82), Waist = g(-2, -48), Neck = g(0, 38), Root = flota(-0.4, 0, -12), RightHip = g(10), RightKnee = g(-42), LeftHip = g(30), LeftKnee = g(-42) } },
		{ t = 0.1, a = { RightShoulder = g(94, 0, -6), LeftShoulder = g(38, 14, -30), LeftElbow = g(104), Waist = g(-18, 48), Neck = g(4, -36), Root = flota(-0.5, -8, 16), LeftHip = g(60), LeftKnee = g(-56), RightHip = g(-42), RightKnee = g(-10) } },
		{ t = 0.2, e = "l", a = { RightShoulder = g(92, 0, -10), LeftShoulder = g(40, 14, -30), LeftElbow = g(102), Waist = g(-16, 53), Neck = g(4, -40), Root = flota(-0.45, -6, 17), LeftHip = g(57), LeftKnee = g(-54), RightHip = g(-40), RightKnee = g(-10) } },
		{ t = 0.44, a = {}, e = "s" },
	},
	BoxeoIzq = { -- izquierda: gancho corto, de lado
		{ t = 0.05, a = { LeftShoulder = g(64, 0, -76), LeftElbow = g(80), RightShoulder = g(44, -12, 26), RightElbow = g(102), Waist = g(-6, 48), Neck = g(0, -38), Root = flota(-0.4, 0, 18), LeftHip = g(16), LeftKnee = g(-46), RightHip = g(36), RightKnee = g(-48) } },
		{ t = 0.1, a = { LeftShoulder = g(90, 0, 10), LeftElbow = g(44), RightShoulder = g(36, -14, 32), RightElbow = g(106), Waist = g(-16, -46), Neck = g(4, 34), Root = flota(-0.55, -6, -18), RightHip = g(58), RightKnee = g(-56), LeftHip = g(-40), LeftKnee = g(-10) } },
		{ t = 0.2, e = "l", a = { LeftShoulder = g(92, 0, 32), LeftElbow = g(52), RightShoulder = g(36, -14, 32), RightElbow = g(104), Waist = g(-14, -56), Neck = g(4, 42), Root = flota(-0.5, -4, -22), RightHip = g(55), RightKnee = g(-54), LeftHip = g(-38), LeftKnee = g(-10) } },
		{ t = 0.44, a = {}, e = "s" },
	},
	BoxeoGancho = { -- gancho: sale del piso con todo el cuerpo
		{ t = 0.06, a = { RightShoulder = g(-20, 0, 28), RightElbow = g(78), LeftShoulder = g(62, 12, -12), LeftElbow = g(90), Waist = g(-38, -44), Neck = g(18, 30), Root = flota(-1.1, 0, -12), RightHip = g(58), RightKnee = g(-92), LeftHip = g(50), LeftKnee = g(-88) } },
		{ t = 0.12, e = "a", a = { RightShoulder = g(98, 0, -14), RightElbow = g(84), LeftShoulder = g(-24, 0, -36), LeftElbow = g(44), Waist = g(8, 40), Neck = g(8, -22), Root = flota(0.9, 8, 18), RightHip = g(44), RightKnee = g(-84), LeftHip = g(-14), LeftKnee = g(-12) } },
		{ t = 0.23, e = "l", a = { RightShoulder = g(116, 0, -14), RightElbow = g(88), LeftShoulder = g(-30, 0, -40), LeftElbow = g(40), Waist = g(16, 50), Neck = g(12, -30), Root = flota(1.3, 10, 26), RightHip = g(34), RightKnee = g(-72), LeftHip = g(-12), LeftKnee = g(-18) } },
		{ t = 0.5, a = {}, e = "s" },
	},
	BoxeoDoble = { -- cuarto: los echa atrás, salta y entierra los dos juntos enfrente
		{ t = 0.07, a = { RightShoulder = g(-34, 0, 44), RightElbow = g(74), LeftShoulder = g(-34, 0, -44), LeftElbow = g(74), Waist = g(16), Neck = g(6), Root = flota(1, 14), RightHip = g(24), RightKnee = g(-80), LeftHip = g(52), LeftKnee = g(-84) } },
		{ t = 0.14, e = "a", a = { RightShoulder = g(94, 0, 2), LeftShoulder = g(94, 0, -2), Waist = g(-34), Neck = g(16), Root = flota(-0.6, -16), RightHip = g(-44), RightKnee = g(-12), LeftHip = g(78), LeftKnee = g(-64) } },
		{ t = 0.32, a = { RightShoulder = g(92, 0, 3), LeftShoulder = g(92, 0, -3), Waist = g(-28), Neck = g(14), Root = flota(-0.55, -12), RightHip = g(-40), RightKnee = g(-14), LeftHip = g(72), LeftKnee = g(-60) } },
		{ t = 0.64, a = {}, e = "s" },
	},
	Rafaga = { -- seis seguidos, uno con cada mano; el último, de los dos
		{ t = 0.06, a = { RightShoulder = g(24, -12, 46), RightElbow = g(112), LeftShoulder = g(58, 12, -16), LeftElbow = g(88), Waist = g(-10, -40), Neck = g(2, 30), Root = flota(-0.6, -4, -8), RightHip = g(-24), RightKnee = g(-26), LeftHip = g(52), LeftKnee = g(-58) } },
		{ t = 0.12, a = { RightShoulder = g(94, 0, -2), LeftShoulder = g(30, 12, -46), LeftElbow = g(112), Waist = g(-20, 34), Neck = g(6, -26), Root = flota(-0.7, -10, 8), RightHip = g(-34), RightKnee = g(-16), LeftHip = g(60), LeftKnee = g(-60) } },
		{ t = 0.22, a = { LeftShoulder = g(94, 0, 2), RightShoulder = g(30, -12, 46), RightElbow = g(112), Waist = g(-20, -34), Neck = g(6, 26), Root = flota(-0.65, -10, -8), RightHip = g(-32), RightKnee = g(-18), LeftHip = g(58), LeftKnee = g(-60) } },
		{ t = 0.32, a = { RightShoulder = g(98, 0, -8), LeftShoulder = g(30, 12, -46), LeftElbow = g(112), Waist = g(-22, 36), Neck = g(6, -28), Root = flota(-0.7, -11, 8), RightHip = g(-34), RightKnee = g(-16), LeftHip = g(60), LeftKnee = g(-60) } },
		{ t = 0.42, a = { LeftShoulder = g(90, 0, 8), RightShoulder = g(30, -12, 46), RightElbow = g(112), Waist = g(-22, -36), Neck = g(6, 28), Root = flota(-0.65, -11, -8), RightHip = g(-32), RightKnee = g(-18), LeftHip = g(58), LeftKnee = g(-60) } },
		{ t = 0.52, a = { RightShoulder = g(94, 0, -2), LeftShoulder = g(-10, 0, -46), LeftElbow = g(96), Waist = g(-14, 30), Neck = g(6, -22), Root = flota(-0.6, -6, 6), RightHip = g(-30), RightKnee = g(-20), LeftHip = g(56), LeftKnee = g(-60) } },
		{ t = 0.62, e = "a", a = { RightShoulder = g(94, 0, 2), LeftShoulder = g(94, 0, -2), Waist = g(-34), Neck = g(16), Root = flota(-0.75, -16), RightHip = g(-46), RightKnee = g(-10), LeftHip = g(76), LeftKnee = g(-64) } },
		{ t = 0.82, a = { RightShoulder = g(92, 0, 3), LeftShoulder = g(92, 0, -3), Waist = g(-28), Neck = g(14), Root = flota(-0.65, -12), RightHip = g(-42), RightKnee = g(-12), LeftHip = g(70), LeftKnee = g(-60) } },
		{ t = 1.14, a = {}, e = "s" },
	},
	Furia = { -- choca los puños para despertarlo y golpea el piso al mismo tiempo que el coloso
		{ t = 0.12, a = { RightShoulder = g(66, 0, 70), RightElbow = g(54), LeftShoulder = g(66, 0, -70), LeftElbow = g(54), Waist = g(14), Neck = g(10), Root = flota(0.4, 4), RightHip = g(-8), RightKnee = g(-20), LeftHip = g(10), LeftKnee = g(-30) } },
		{ t = 0.21, e = "a", a = { RightShoulder = g(80, 0, -36), RightElbow = g(60), LeftShoulder = g(80, 0, 36), LeftElbow = g(60), Waist = g(-18), Neck = g(8), Root = flota(-0.7), RightHip = g(44), RightKnee = g(-70), LeftHip = g(20), LeftKnee = g(-56) } },
		{ t = 0.42, e = "s", a = { RightShoulder = g(82, 0, -34), RightElbow = g(62), LeftShoulder = g(82, 0, 34), LeftElbow = g(62), Waist = g(-22), Neck = g(14), Root = flota(-0.9), RightHip = g(50), RightKnee = g(-80), LeftHip = g(26), LeftKnee = g(-66) } },
		{ t = 0.72, e = "s", a = { RightShoulder = g(158, 0, 34), RightElbow = g(66), LeftShoulder = g(158, 0, -34), LeftElbow = g(66), Waist = g(28), Neck = g(16), Root = flota(1.9, 12), RightHip = g(-12), RightKnee = g(-66), LeftHip = g(24), LeftKnee = g(-84) } },
		{ t = 0.9, e = "a", a = { RightShoulder = g(36, 0, 0), LeftShoulder = g(36, 0, 0), Waist = g(-58), Neck = g(20), Root = flota(-0.95), RightHip = g(82), RightKnee = g(-108), LeftHip = g(-8), LeftKnee = g(-72) } },
		{ t = 1.2, a = { RightShoulder = g(36, 0, 0), LeftShoulder = g(36, 0, 0), Waist = g(-50), Neck = g(20), Root = flota(-0.9), RightHip = g(78), RightKnee = g(-104), LeftHip = g(-6), LeftKnee = g(-68) } },
		{ t = 1.55, a = {}, e = "s" },
	},
	-- ===== Selva =====
	Florecer = { -- se encoge como un botón y se abre girando
		{ t = 0.14, a = { RightShoulder = g(70, 0, -44), RightElbow = g(96), LeftShoulder = g(70, 0, 44), LeftElbow = g(96), Waist = g(-38), Neck = g(-26), Root = flota(-1), RightHip = g(64), RightKnee = g(-92), LeftHip = g(64), LeftKnee = g(-92) } },
		{ t = 0.25, e = "a", a = { RightWrist = g(-60), RightShoulder = g(46, 0, 84), LeftShoulder = g(46, 0, -84), Waist = g(18), Neck = g(20), Root = flota(1, 0, 150), RightHip = g(-12), RightKnee = g(-18), LeftHip = g(20), LeftKnee = g(-44) } },
		{ t = 0.42, e = "l", a = { RightWrist = g(-60), RightShoulder = g(60, 0, 76), LeftShoulder = g(60, 0, -76), Waist = g(16), Neck = g(18), Root = flota(1.2, 0, 300), RightHip = g(-10), RightKnee = g(-16), LeftHip = g(24), LeftKnee = g(-50) } },
		{ t = 0.52, a = { RightWrist = g(-60), RightShoulder = g(40, 0, 70), LeftShoulder = g(40, 0, -70), Waist = g(10), Neck = g(12), Root = flota(0.5, 0, 359.9), RightKnee = g(-14), LeftHip = g(16), LeftKnee = g(-34) } },
		{ t = 0.521, a = { RightWrist = g(-60), RightShoulder = g(40, 0, 70), LeftShoulder = g(40, 0, -70), Waist = g(10), Neck = g(12), Root = flota(0.5), RightKnee = g(-14), LeftHip = g(16), LeftKnee = g(-34) } },
		{ t = 0.9, a = {}, e = "s" },
	},
	-- ===== Cadenas del Carcelero: el brazo manda y la cadena llega después =====
	Latigo = { -- de derecha a izquierda, con todo el hombro
		{ t = 0.06, a = { RightShoulder = g(118, 0, 74), RightElbow = g(58), RightWrist = g(-70), LeftShoulder = g(40, 0, -30), LeftElbow = g(40), Waist = g(4, -46), Neck = g(0, 34), Root = flota(-0.2, 0, -16), RightHip = g(-18), RightKnee = g(-20), LeftHip = g(28), LeftKnee = g(-34) } },
		{ t = 0.12, a = { RightShoulder = g(82, 0, -18), RightElbow = g(6), RightWrist = g(-85), LeftShoulder = g(-30, 0, -46), LeftElbow = g(30), Waist = g(-18, 42), Neck = g(4, -30), Root = flota(-0.5, -8, 16), LeftHip = g(62), LeftKnee = g(-58), RightHip = g(-40), RightKnee = g(-10) } },
		{ t = 0.24, e = "l", a = { RightShoulder = g(66, 0, -44), RightElbow = g(10), RightWrist = g(-85), LeftShoulder = g(-34, 0, -50), LeftElbow = g(34), Waist = g(-16, 54), Neck = g(4, -36), Root = flota(-0.45, -6, 20), LeftHip = g(58), LeftKnee = g(-54), RightHip = g(-38), RightKnee = g(-10) } },
		{ t = 0.5, a = {}, e = "s" },
	},
	LatigoReves = { -- de regreso, de izquierda a derecha
		{ t = 0.06, a = { RightShoulder = g(74, 0, -72), RightElbow = g(70), RightWrist = g(-60), LeftShoulder = g(30, 0, -20), LeftElbow = g(60), Waist = g(-6, 52), Neck = g(0, -38), Root = flota(-0.35, 0, 20), LeftHip = g(20), LeftKnee = g(-44), RightHip = g(34), RightKnee = g(-48) } },
		{ t = 0.12, a = { RightShoulder = g(92, 0, 22), RightElbow = g(4), RightWrist = g(-85), LeftShoulder = g(-20, 0, -50), LeftElbow = g(20), Waist = g(-10, -22), Neck = g(2, 14), Root = flota(-0.45, -4, -12), RightHip = g(58), RightKnee = g(-54), LeftHip = g(-36), LeftKnee = g(-12) } },
		{ t = 0.24, e = "l", a = { RightShoulder = g(96, 0, 62), RightElbow = g(8), RightWrist = g(-85), LeftShoulder = g(-24, 0, -52), LeftElbow = g(24), Waist = g(-6, -46), Neck = g(2, 34), Root = flota(-0.4, -2, -22), RightHip = g(54), RightKnee = g(-50), LeftHip = g(-34), LeftKnee = g(-12) } },
		{ t = 0.5, a = {}, e = "s" },
	},
	LatigoAlto = { -- por arriba: la deja caer recta sobre el piso
		{ t = 0.06, a = { RightShoulder = g(176, 0, 22), RightElbow = g(72), RightWrist = g(-50), LeftShoulder = g(76, 0, 16), LeftElbow = g(56), Waist = g(20, -18), Neck = g(10, 10), Root = flota(0.9, 12), RightHip = g(-14), RightKnee = g(-50), LeftHip = g(40), LeftKnee = g(-76) } },
		{ t = 0.13, e = "a", a = { RightShoulder = g(74, 0, -6), RightElbow = g(4), RightWrist = g(-85), LeftShoulder = g(-40, 0, -40), LeftElbow = g(30), Waist = g(-40, 12), Neck = g(16, -6), Root = flota(-0.6, -12), LeftHip = g(76), LeftKnee = g(-70), RightHip = g(-40), RightKnee = g(-14) } },
		{ t = 0.26, e = "l", a = { RightShoulder = g(56, 0, -10), RightElbow = g(8), RightWrist = g(-80), LeftShoulder = g(-44, 0, -42), LeftElbow = g(34), Waist = g(-42, 14), Neck = g(18, -8), Root = flota(-0.6, -10), LeftHip = g(74), LeftKnee = g(-70), RightHip = g(-38), RightKnee = g(-16) } },
		{ t = 0.54, a = {}, e = "s" },
	},
	LatigoMazo = { -- cuarto: brinca, le da la vuelta por arriba con las dos manos y estrella el candado
		{ t = 0.07, a = { RightShoulder = g(170, 0, 30), RightElbow = g(50), RightWrist = g(-70), LeftShoulder = g(166, 0, 6), LeftElbow = g(56), Waist = g(26, -30), Neck = g(14, 20), Root = flota(1.3, 14, -14), RightHip = g(-20), RightKnee = g(-84), LeftHip = g(40), LeftKnee = g(-90) } },
		{ t = 0.15, e = "a", a = { RightShoulder = g(56, 0, -10), RightWrist = g(-85), LeftShoulder = g(56, 0, 16), LeftElbow = g(10), Waist = g(-46, 10), Neck = g(20), Root = flota(-0.8, -4), RightHip = g(82), RightKnee = g(-104), LeftHip = g(-12), LeftKnee = g(-72) } },
		{ t = 0.36, a = { RightShoulder = g(50, 0, -10), RightWrist = g(-85), LeftShoulder = g(52, 0, 16), LeftElbow = g(12), Waist = g(-42, 8), Neck = g(20), Root = flota(-0.75, -4), RightHip = g(78), RightKnee = g(-100), LeftHip = g(-10), LeftKnee = g(-68) } },
		{ t = 0.68, a = {}, e = "s" },
	},
	Gancho = { -- la avienta con todo el cuerpo y luego jala con las dos manos, echado hacia atrás
		{ t = 0.1, a = { RightShoulder = g(-36, 0, 40), RightElbow = g(40), RightWrist = g(-60), LeftShoulder = g(76, 0, 8), LeftElbow = g(44), Waist = g(-2, -52), Neck = g(0, 44), Root = flota(-0.5, 0, -20), RightHip = g(20), RightKnee = g(-56), LeftHip = g(40), LeftKnee = g(-44) } },
		{ t = 0.2, a = { RightShoulder = g(100, 0, -10), RightWrist = g(-85), LeftShoulder = g(-40, 0, -46), LeftElbow = g(40), Waist = g(-26, 46), Neck = g(6, -34), Root = flota(-0.6, -12, 16), LeftHip = g(72), LeftKnee = g(-62), RightHip = g(-46), RightKnee = g(-8) } },
		{ t = 0.28, e = "s", a = { RightShoulder = g(84, 0, 6), RightElbow = g(34), RightWrist = g(-80), LeftShoulder = g(88, 0, 24), LeftElbow = g(24), Waist = g(-8, 6), Neck = g(4, -4), Root = flota(-0.6), LeftHip = g(58), LeftKnee = g(-44), RightHip = g(-10), RightKnee = g(-40) } },
		{ t = 0.46, e = "a", a = { RightShoulder = g(24, 0, 42), RightElbow = g(106), RightWrist = g(-70), LeftShoulder = g(54, 0, 26), LeftElbow = g(94), Waist = g(16, -48), Neck = g(-4, 40), Root = flota(-0.8, 14, -24), RightHip = g(48), RightKnee = g(-74), LeftHip = g(26), LeftKnee = g(-6) } },
		{ t = 0.64, a = { RightShoulder = g(22, 0, 42), RightElbow = g(104), RightWrist = g(-70), LeftShoulder = g(52, 0, 26), LeftElbow = g(92), Waist = g(12, -44), Neck = g(-2, 38), Root = flota(-0.75, 11, -22), RightHip = g(46), RightKnee = g(-70), LeftHip = g(24), LeftKnee = g(-8) } },
		{ t = 0.98, a = {}, e = "s" },
	},
	Boleo = { -- como quien lanza el martillo en las olimpiadas: los brazos estirados, echado hacia atrás, tres vueltas enteras
		{ t = 0.07, a = { Root = flota(-0.7, 0, -60), RightShoulder = g(76, 0, -4), RightWrist = g(-85), LeftShoulder = g(74, 0, 20), LeftElbow = g(10), Waist = g(6, -20), RightHip = g(40), RightKnee = g(-64), LeftHip = g(34), LeftKnee = g(-60) } },
		{ t = 0.15, e = "a", a = { Root = flota(-0.4, 0, 60) * g(12), RightShoulder = g(88, 0, -4), RightWrist = g(-85), LeftShoulder = g(86, 0, 18), Waist = g(14), Neck = g(-6), RightHip = g(30), RightKnee = g(-50), LeftHip = g(20), LeftKnee = g(-40) } },
		{ t = 0.24, e = "l", a = { Root = flota(-0.3, 0, 222) * g(14), RightShoulder = g(90, 0, -4), RightWrist = g(-85), LeftShoulder = g(88, 0, 18), Waist = g(16), Neck = g(-8), RightHip = g(24), RightKnee = g(-58), LeftHip = g(26), LeftKnee = g(-34) } },
		{ t = 0.33, e = "l", a = { Root = flota(-0.3, 0, 384) * g(14), RightShoulder = g(90, 0, -4), RightWrist = g(-85), LeftShoulder = g(88, 0, 18), Waist = g(16), Neck = g(-8), RightHip = g(30), RightKnee = g(-44), LeftHip = g(18), LeftKnee = g(-56) } },
		{ t = 0.42, e = "l", a = { Root = flota(-0.3, 0, 546) * g(14), RightShoulder = g(90, 0, -4), RightWrist = g(-85), LeftShoulder = g(88, 0, 18), Waist = g(16), Neck = g(-8), RightHip = g(24), RightKnee = g(-58), LeftHip = g(26), LeftKnee = g(-34) } },
		{ t = 0.51, e = "l", a = { Root = flota(-0.3, 0, 708) * g(14), RightShoulder = g(90, 0, -4), RightWrist = g(-85), LeftShoulder = g(88, 0, 18), Waist = g(16), Neck = g(-8), RightHip = g(30), RightKnee = g(-44), LeftHip = g(18), LeftKnee = g(-56) } },
		{ t = 0.6, e = "l", a = { Root = flota(-0.35, 0, 870) * g(12), RightShoulder = g(88, 0, -4), RightWrist = g(-85), LeftShoulder = g(86, 0, 18), Waist = g(12), Neck = g(-6), RightHip = g(26), RightKnee = g(-54), LeftHip = g(26), LeftKnee = g(-40) } },
		{ t = 0.7, e = "s", a = { Root = flota(-0.6, 0, 1016) * g(4), RightShoulder = g(76, 0, 4), RightWrist = g(-80), LeftShoulder = g(70, 0, 10), Waist = g(-6), RightHip = g(40), RightKnee = g(-64), LeftHip = g(16), LeftKnee = g(-50) } },
		{ t = 0.78, a = { Root = flota(-0.7, 0, 1079.9), RightShoulder = g(58, 0, 16), RightWrist = g(-76), LeftShoulder = g(44, 0, -10), LeftElbow = g(24), Waist = g(-14), RightHip = g(48), RightKnee = g(-70), LeftHip = g(6), LeftKnee = g(-52) } },
		{ t = 0.781, a = { Root = flota(-0.7), RightShoulder = g(58, 0, 16), RightWrist = g(-76), LeftShoulder = g(44, 0, -10), LeftElbow = g(24), Waist = g(-14), RightHip = g(48), RightKnee = g(-70), LeftHip = g(6), LeftKnee = g(-52) } },
		{ t = 1.05, a = {}, e = "s" },
	},
	Encierra = { -- la junta, la avienta al cielo y jala con todo su peso: de allá baja la celda
		{ t = 0.16, a = { RightShoulder = g(38, 0, -26), RightElbow = g(78), RightWrist = g(-40), LeftShoulder = g(40, 0, 28), LeftElbow = g(84), Waist = g(-30, 24), Neck = g(-14, -14), Root = flota(-0.8, 0, 10), RightHip = g(50), RightKnee = g(-84), LeftHip = g(44), LeftKnee = g(-78) } },
		{ t = 0.4, a = { RightShoulder = g(172, 0, 14), RightElbow = g(18), RightWrist = g(-80), LeftShoulder = g(156, 0, 2), LeftElbow = g(48), Waist = g(20, -10), Neck = g(28, 6), Root = flota(0.9, 6), RightHip = g(-10), RightKnee = g(-26), LeftHip = g(22), LeftKnee = g(-52) } },
		{ t = 0.78, e = "s", a = { RightShoulder = g(178, 0, 18), RightElbow = g(30), RightWrist = g(-80), LeftShoulder = g(164, 0, -4), LeftElbow = g(56), Waist = g(26, -14), Neck = g(32, 8), Root = flota(1.3, 8), RightHip = g(-12), RightKnee = g(-32), LeftHip = g(26), LeftKnee = g(-60) } },
		{ t = 0.95, e = "a", a = { RightShoulder = g(34, 0, 4), RightElbow = g(44), RightWrist = g(-60), LeftShoulder = g(40, 0, 12), LeftElbow = g(50), Waist = g(-52, -12), Neck = g(20, 8), Root = flota(-1), LeftHip = g(84), LeftKnee = g(-106), RightHip = g(-18), RightKnee = g(-76) } },
		{ t = 1.3, a = { RightShoulder = g(36, 0, 4), RightElbow = g(46), RightWrist = g(-60), LeftShoulder = g(42, 0, 12), LeftElbow = g(52), Waist = g(-46, -10), Neck = g(22, 8), Root = flota(-0.95), LeftHip = g(80), LeftKnee = g(-102), RightHip = g(-16), RightKnee = g(-72) } },
		{ t = 1.64, a = {}, e = "s" },
	},
	-- ===== Tridente =====
	Arpon = { -- a dos manos, desde la cadera: entra con el pie izquierdo
		{ t = 0.07, a = { RightWrist = g(-95), RightShoulder = g(4, 0, 32), RightElbow = g(94), LeftShoulder = g(62, 0, 36), LeftElbow = g(44), Waist = g(-6, -44), Neck = g(2, 36), Root = flota(-0.4, 0, -14), LeftHip = g(34), LeftKnee = g(-54), RightHip = g(12), RightKnee = g(-44) } },
		{ t = 0.14, a = { RightWrist = g(-80), RightShoulder = g(86, 0, -10), LeftShoulder = g(82, 0, 32), LeftElbow = g(18), Waist = g(-18, 36), Neck = g(4, -26), Root = flota(-0.55, -6, 10), LeftHip = g(70), LeftKnee = g(-62), RightHip = g(-42), RightKnee = g(-10) } },
		{ t = 0.25, a = { RightWrist = g(-80), RightShoulder = g(85, 0, -10), LeftShoulder = g(80, 0, 32), LeftElbow = g(20), Waist = g(-17, 34), Neck = g(4, -24), Root = flota(-0.55, -6, 10), LeftHip = g(68), LeftKnee = g(-60), RightHip = g(-40), RightKnee = g(-12) } },
		{ t = 0.5, a = {}, e = "s" },
	},
	ArponReves = { -- lo barre estirado, de derecha a izquierda
		{ t = 0.07, a = { RightWrist = g(-85), RightShoulder = g(82, 0, 84), RightElbow = g(8), LeftShoulder = g(52, 0, -34), LeftElbow = g(40), Waist = g(-4, -54), Neck = g(2, 44), Root = flota(-0.4, 0, -24), RightHip = g(24), RightKnee = g(-52), LeftHip = g(26), LeftKnee = g(-36) } },
		{ t = 0.14, e = "a", a = { RightWrist = g(-85), RightShoulder = g(86, 0, 8), LeftShoulder = g(34, 0, -58), LeftElbow = g(30), Waist = g(-14, 24), Neck = g(4, -14), Root = flota(-0.6, -5, 8), RightHip = g(44), RightKnee = g(-58), LeftHip = g(-22), LeftKnee = g(-20) } },
		{ t = 0.22, a = { RightWrist = g(-85), RightShoulder = g(80, 0, -38), LeftShoulder = g(20, 0, -66), LeftElbow = g(24), Waist = g(-12, 52), Neck = g(4, -40), Root = flota(-0.6, -3, 24), RightHip = g(48), RightKnee = g(-58), LeftHip = g(-28), LeftKnee = g(-18) } },
		{ t = 0.52, a = {}, e = "s" },
	},
	ArponBajo = { -- tercero: se agacha y lo clava de abajo hacia arriba
		{ t = 0.08, a = { RightWrist = g(-95), RightShoulder = g(-28, 0, 26), RightElbow = g(58), LeftShoulder = g(72, 0, 28), LeftElbow = g(20), Waist = g(-34, -40), Neck = g(18, 32), Root = flota(-1.1, 0, -16), RightHip = g(40), RightKnee = g(-94), LeftHip = g(72), LeftKnee = g(-94) } },
		{ t = 0.15, e = "a", a = { RightWrist = g(-84), RightShoulder = g(136, 0, -6), LeftShoulder = g(-34, 0, -48), LeftElbow = g(20), Waist = g(12, 30), Neck = g(12, -20), Root = flota(1, 6, 8), RightHip = g(-20), RightKnee = g(-16), LeftHip = g(34), LeftKnee = g(-64) } },
		{ t = 0.27, a = { RightWrist = g(-84), RightShoulder = g(134, 0, -6), LeftShoulder = g(-32, 0, -48), LeftElbow = g(20), Waist = g(10, 28), Neck = g(12, -18), Root = flota(1.1, 6, 8), RightHip = g(-18), RightKnee = g(-20), LeftHip = g(32), LeftKnee = g(-62) } },
		{ t = 0.56, a = {}, e = "s" },
	},
	ArponAlto = { -- cuarto: brinca con él en alto y lo entierra a dos manos
		{ t = 0.09, a = { RightWrist = g(-100), RightShoulder = g(172, 0, 16), RightElbow = g(30), LeftShoulder = g(160, 0, 2), LeftElbow = g(42), Waist = g(20), Neck = g(10), Root = flota(2.1, 14), RightHip = g(-20), RightKnee = g(-80), LeftHip = g(30), LeftKnee = g(-90) } },
		{ t = 0.17, e = "a", a = { RightWrist = g(-85), RightShoulder = g(100, 0, -14), RightElbow = g(8), LeftShoulder = g(100, 0, 24), LeftElbow = g(14), Waist = g(-40), Neck = g(18), Root = flota(-0.7), RightHip = g(80), RightKnee = g(-102), LeftHip = g(-16), LeftKnee = g(-70) } },
		{ t = 0.38, a = { RightWrist = g(-85), RightShoulder = g(98, 0, -14), RightElbow = g(8), LeftShoulder = g(98, 0, 24), LeftElbow = g(14), Waist = g(-38), Neck = g(18), Root = flota(-0.7), RightHip = g(78), RightKnee = g(-100), LeftHip = g(-15), LeftKnee = g(-70) } },
		{ t = 0.76, a = {}, e = "s" },
	},
	Aventar = { -- como jabalina; se queda con la mano abierta y lo cacha de regreso, que lo empuja
		{ t = 0.11, a = { RightShoulder = g(-34, 58, 30), RightElbow = g(116), RightWrist = g(-78), LeftShoulder = g(94, 0, 10), LeftElbow = g(6), Waist = g(6, -56), Neck = g(-2, 48), Root = flota(-0.3, 8, -20), RightHip = g(-26), RightKnee = g(-52), LeftHip = g(58), LeftKnee = g(-22) } },
		{ t = 0.2, e = "a", a = { RightShoulder = g(106, 0, -16), RightWrist = g(-40), LeftShoulder = g(-48, 0, -42), LeftElbow = g(30), Waist = g(-28, 50), Neck = g(6, -38), Root = flota(-0.5, -14, 18), LeftHip = g(78), LeftKnee = g(-66), RightHip = g(-52), RightKnee = g(-10) } },
		{ t = 0.3, a = { RightShoulder = g(96, 0, -10), RightWrist = g(-20), LeftShoulder = g(-40, 0, -44), LeftElbow = g(34), Waist = g(-22, 42), Neck = g(6, -32), Root = flota(-0.5, -11, 16), LeftHip = g(72), LeftKnee = g(-62), RightHip = g(-46), RightKnee = g(-14) } },
		{ t = 0.54, e = "s", a = { RightShoulder = g(100, 0, 20), RightElbow = g(16), RightWrist = g(10), LeftShoulder = g(20, 0, -40), LeftElbow = g(46), Waist = g(-4, 8), Neck = g(2, -4), Root = flota(-0.4, -2, 4), LeftHip = g(48), LeftKnee = g(-50), RightHip = g(-14), RightKnee = g(-36) } },
		{ t = 0.66, a = { RightShoulder = g(26, 0, 56), RightElbow = g(88), RightWrist = g(-70), LeftShoulder = g(34, 0, -30), LeftElbow = g(60), Waist = g(10, -52), Neck = g(-2, 44), Root = flota(-0.8, 12, -28), RightHip = g(46), RightKnee = g(-76), LeftHip = g(28), LeftKnee = g(-10) } },
		{ t = 1.02, a = {}, e = "s" },
	},
	Remolque = { -- el tridente va adelante y él detrás, acostado en el aire, agarrado con las dos manos
		{ t = 0.06, a = { Root = flota(0.5, -58), RightShoulder = g(150, 0, -8), RightWrist = g(-85), LeftShoulder = g(146, 0, 18), LeftElbow = g(12), Waist = g(8), Neck = g(34), RightHip = g(-14), RightKnee = g(-14), LeftHip = g(-6), LeftKnee = g(-34) } },
		{ t = 0.22, e = "l", a = { Root = flota(0.9, -72), RightShoulder = g(164, 0, -8), RightWrist = g(-85), LeftShoulder = g(160, 0, 18), LeftElbow = g(12), Waist = g(12), Neck = g(40), RightHip = g(-18), RightKnee = g(-8), LeftHip = g(-10), LeftKnee = g(-28) } },
		{ t = 0.36, a = { Root = flota(-0.9, 8, -16), RightShoulder = g(72, 0, -4), RightElbow = g(24), RightWrist = g(-80), LeftShoulder = g(70, 0, 22), LeftElbow = g(40), Waist = g(-20, -10), Neck = g(14, 8), RightHip = g(78), RightKnee = g(-84), LeftHip = g(-10), LeftKnee = g(-74) } },
		{ t = 0.72, a = {}, e = "s" },
	},
	Estampida = { -- lo levanta, le pega al piso con la cola y llama a las olas; el segundo golpe es cuando pasan
		{ t = 0.16, a = { RightShoulder = g(128, 0, -6), RightElbow = g(64), RightWrist = g(-60), LeftShoulder = g(112, 0, 26), LeftElbow = g(72), Waist = g(12), Neck = g(6), Root = flota(1.3, 4), RightHip = g(-8), RightKnee = g(-40), LeftHip = g(24), LeftKnee = g(-66) } },
		{ t = 0.3, e = "a", a = { RightShoulder = g(46, 0, -8), RightElbow = g(62), RightWrist = g(-18), LeftShoulder = g(50, 0, 34), LeftElbow = g(66), Waist = g(-22), Neck = g(10), Root = flota(-0.7), RightHip = g(48), RightKnee = g(-78), LeftHip = g(20), LeftKnee = g(-62) } },
		{ t = 0.72, e = "s", a = { RightShoulder = g(62, 0, -8), RightElbow = g(66), RightWrist = g(-38), LeftShoulder = g(64, 0, 34), LeftElbow = g(70), Waist = g(16), Neck = g(4), Root = flota(0.1, 9), RightHip = g(6), RightKnee = g(-26), LeftHip = g(26), LeftKnee = g(-22) } },
		{ t = 0.82, a = { RightShoulder = g(124, 0, -6), RightElbow = g(62), RightWrist = g(-60), LeftShoulder = g(110, 0, 26), LeftElbow = g(70), Waist = g(20), Neck = g(2), Root = flota(1.5, 10), RightHip = g(-12), RightKnee = g(-52), LeftHip = g(20), LeftKnee = g(-74) } },
		{ t = 0.95, e = "a", a = { RightShoulder = g(34, 0, -6), RightElbow = g(58), RightWrist = g(-2), LeftShoulder = g(38, 0, 32), LeftElbow = g(62), Waist = g(-38), Neck = g(26), Root = flota(-1), LeftHip = g(86), LeftKnee = g(-108), RightHip = g(-16), RightKnee = g(-74) } },
		{ t = 1.3, a = { RightShoulder = g(36, 0, -6), RightElbow = g(58), RightWrist = g(-4), LeftShoulder = g(40, 0, 32), LeftElbow = g(62), Waist = g(-34), Neck = g(24), Root = flota(-0.95), LeftHip = g(82), LeftKnee = g(-104), RightHip = g(-14), RightKnee = g(-72) } },
		{ t = 1.64, a = {}, e = "s" },
	},
	-- ===== Serpiente =====
	Muerde = { -- recoge el brazo como una serpiente enroscada y lo suelta al frente, con un paso hondo
		{ t = 0.12, a = { RightShoulder = g(-30, 0, 34), RightElbow = g(116), RightWrist = g(-50), LeftShoulder = g(82, 0, 10), LeftElbow = g(30), Waist = g(-6, -50), Neck = g(4, 42), Root = flota(-0.7, 0, -18), RightHip = g(24), RightKnee = g(-70), LeftHip = g(46), LeftKnee = g(-58) } },
		{ t = 0.22, e = "s", a = { RightShoulder = g(-38, 0, 38), RightElbow = g(124), RightWrist = g(-50), LeftShoulder = g(88, 0, 12), LeftElbow = g(24), Waist = g(-2, -58), Neck = g(2, 48), Root = flota(-0.85, 4, -22), RightHip = g(30), RightKnee = g(-80), LeftHip = g(44), LeftKnee = g(-60) } },
		{ t = 0.3, e = "a", a = { RightShoulder = g(98, 0, -10), RightElbow = g(4), RightWrist = g(-80), LeftShoulder = g(-46, 0, -40), LeftElbow = g(46), Waist = g(-24, 44), Neck = g(10, -34), Root = flota(-0.9, -12, 14), LeftHip = g(78), LeftKnee = g(-76), RightHip = g(-44), RightKnee = g(-12) } },
		{ t = 0.62, a = { RightShoulder = g(96, 0, -8), RightElbow = g(6), RightWrist = g(-80), LeftShoulder = g(-42, 0, -38), LeftElbow = g(46), Waist = g(-20, 40), Neck = g(8, -30), Root = flota(-0.85, -10, 12), LeftHip = g(74), LeftKnee = g(-72), RightHip = g(-40), RightKnee = g(-14) } },
		{ t = 0.98, a = {}, e = "s" },
	},
	Monta = { -- de pie en su cabeza, como quien corre una ola: rodillas dobladas, una mano en la corona y el otro brazo atrás
		{ t = 0.07, a = { Root = flota(1.9, -8, -52), Waist = g(-26, 22), Neck = g(10, 26), RightShoulder = g(-34, 0, 62), RightElbow = g(24), RightWrist = g(-70), LeftShoulder = g(64, 0, -28), LeftElbow = g(14), RightHip = g(34, 0, 22), RightKnee = g(-70), LeftHip = g(58, 0, -18), LeftKnee = g(-78) } },
		{ t = 0.26, e = "l", a = { Root = flota(2.3, -14, -56), Waist = g(-32, 24), Neck = g(12, 28), RightShoulder = g(-46, 0, 74), RightElbow = g(16), RightWrist = g(-74), LeftShoulder = g(74, 0, -24), LeftElbow = g(10), RightHip = g(40, 0, 24), RightKnee = g(-78), LeftHip = g(62, 0, -20), LeftKnee = g(-84) } },
		{ t = 0.42, a = { Root = flota(-0.9, 0, -20), Waist = g(-30, 8), Neck = g(12, 10), RightShoulder = g(-20, 0, 60), RightElbow = g(24), RightWrist = g(-70), LeftShoulder = g(40, 0, -40), LeftElbow = g(30), RightHip = g(76), RightKnee = g(-104), LeftHip = g(-12), LeftKnee = g(-72) } },
		{ t = 0.8, a = {}, e = "s" },
	},
	Cabalga = { -- la llama con la mano en el piso, se le sube, vuela a caballo en su cuello y se avienta de espaldas justo antes de que ella muerda
		{ t = 0.1, a = { Root = flota(-1.15, -10), Waist = g(-30, 10), Neck = g(16), LeftShoulder = g(64, 0, 12), LeftElbow = g(6), RightShoulder = g(-34, 0, 44), RightElbow = g(30), RightWrist = g(-70), LeftHip = g(88), LeftKnee = g(-112), RightHip = g(-16), RightKnee = g(-78) } },
		{ t = 0.26, a = { Root = vuela(3.6, -1.6, -8), Waist = g(-10), Neck = g(12), LeftShoulder = g(66, 0, 16), LeftElbow = g(16), RightShoulder = g(70, 0, 62), RightElbow = g(30), RightWrist = g(-60), LeftHip = g(70, 0, -36), LeftKnee = g(-66), RightHip = g(70, 0, 36), RightKnee = g(-66) } },
		{ t = 0.5, e = "s", a = { Root = vuela(7.4, -7, -14), Waist = g(-16), Neck = g(18), LeftShoulder = g(72, 0, 16), LeftElbow = g(12), RightShoulder = g(-20, 0, 84), RightElbow = g(20), RightWrist = g(-70), LeftHip = g(64, 0, -40), LeftKnee = g(-74), RightHip = g(64, 0, 40), RightKnee = g(-74) } },
		{ t = 0.66, e = "l", a = { Root = vuela(8.4, -10.5, -20), Waist = g(-22), Neck = g(20), LeftShoulder = g(76, 0, 16), LeftElbow = g(10), RightShoulder = g(102, 0, 6), RightElbow = g(8), RightWrist = g(-84), LeftHip = g(66, 0, -40), LeftKnee = g(-78), RightHip = g(66, 0, 40), RightKnee = g(-78) } },
		{ t = 0.76, e = "l", a = { Root = vuela(9, -7, 130), Waist = g(-30), Neck = g(10), LeftShoulder = g(40, 0, -30), LeftElbow = g(70), RightShoulder = g(44, 0, 30), RightElbow = g(60), RightWrist = g(-60), LeftHip = g(104), LeftKnee = g(-118), RightHip = g(104), RightKnee = g(-118) } },
		{ t = 0.86, e = "l", a = { Root = vuela(4.8, -2.4, 262), Waist = g(-30), Neck = g(10), LeftShoulder = g(44, 0, -34), LeftElbow = g(66), RightShoulder = g(52, 0, 34), RightElbow = g(54), RightWrist = g(-60), LeftHip = g(100), LeftKnee = g(-112), RightHip = g(96), RightKnee = g(-112) } },
		{ t = 0.95, e = "l", a = { Root = vuela(-0.95, 0, 359.9), Waist = g(-26, 16), Neck = g(16, -10), LeftShoulder = g(-30, 0, -52), LeftElbow = g(30), RightShoulder = g(100, 0, -6), RightElbow = g(8), RightWrist = g(-82), LeftHip = g(80), LeftKnee = g(-100), RightHip = g(-20), RightKnee = g(-66) } },
		{ t = 0.951, a = { Root = flota(-0.95), Waist = g(-26, 16), Neck = g(16, -10), LeftShoulder = g(-30, 0, -52), LeftElbow = g(30), RightShoulder = g(100, 0, -6), RightElbow = g(8), RightWrist = g(-82), LeftHip = g(80), LeftKnee = g(-100), RightHip = g(-20), RightKnee = g(-66) } },
		{ t = 1.36, a = { Root = flota(-0.9), Waist = g(-22, 14), Neck = g(14, -8), LeftShoulder = g(-26, 0, -50), LeftElbow = g(32), RightShoulder = g(96, 0, -4), RightElbow = g(10), RightWrist = g(-82), LeftHip = g(76), LeftKnee = g(-96), RightHip = g(-18), RightKnee = g(-64) } },
		{ t = 1.72, a = {}, e = "s" },
	},
	-- ===== Tiempo =====
	Relojero = { -- le da la vuelta a un reloj de arena invisible: la mano de arriba pasa abajo
		{ t = 0.12, a = { RightShoulder = g(112, 0, -26), RightElbow = g(62), RightWrist = g(-20), LeftShoulder = g(34, 0, 26), LeftElbow = g(70), Waist = g(-8, -18), Neck = g(8, 14), Root = flota(-0.4, 0, -8), RightHip = g(26), RightKnee = g(-44), LeftHip = g(10), LeftKnee = g(-34) } },
		{ t = 0.3, e = "a", a = { RightShoulder = g(30, 0, -20), RightElbow = g(62), RightWrist = g(-20), LeftShoulder = g(118, 0, 24), LeftElbow = g(58), Waist = g(4, 18), Neck = g(4, -14), Root = flota(0.5, 0, 8), RightHip = g(-8), RightKnee = g(-20), LeftHip = g(22), LeftKnee = g(-44) } },
		{ t = 0.95, e = "s", a = { RightShoulder = g(34, 0, -18), RightElbow = g(60), RightWrist = g(-20), LeftShoulder = g(114, 0, 22), LeftElbow = g(56), Waist = g(8, 14), Neck = g(8, -10), Root = flota(0.9, 3, 6), RightHip = g(-8), RightKnee = g(-26), LeftHip = g(20), LeftKnee = g(-48) } },
		{ t = 1.3, a = {}, e = "s" },
	},
	-- ===== Puño del Guardián: el arma que forman las Runas =====
	Puno = { -- directo con todo el hombro
		{ t = 0.07, a = { RightShoulder = g(22, 0, 28), RightElbow = g(112), LeftShoulder = g(74, 0, 22), LeftElbow = g(66), Waist = g(-4, -52), Neck = g(0, 40), Root = flota(-0.35, 0, -14), RightHip = g(8), RightKnee = g(-40), LeftHip = g(34), LeftKnee = g(-44) } },
		{ t = 0.15, a = { RightShoulder = g(94, 0, -8), LeftShoulder = g(24, 0, -22), LeftElbow = g(100), Waist = g(-18, 46), Neck = g(4, -34), Root = flota(-0.4, -7, 14), LeftHip = g(58), LeftKnee = g(-54), RightHip = g(-40), RightKnee = g(-10) } },
		{ t = 0.27, a = { RightShoulder = g(92, 0, -10), LeftShoulder = g(24, 0, -22), LeftElbow = g(98), Waist = g(-16, 48), Neck = g(4, -36), Root = flota(-0.4, -6, 14), LeftHip = g(55), LeftKnee = g(-52), RightHip = g(-38), RightKnee = g(-10) } },
		{ t = 0.54, a = {}, e = "s" },
	},
	PunoReves = { -- segundo: de revés, con el dorso
		{ t = 0.07, a = { RightShoulder = g(78, 0, -56), RightElbow = g(74), LeftShoulder = g(40, 0, -30), LeftElbow = g(60), Waist = g(-8, 56), Neck = g(2, -42), Root = flota(-0.4, 0, 22), LeftHip = g(18), LeftKnee = g(-50), RightHip = g(40), RightKnee = g(-54) } },
		{ t = 0.15, e = "a", a = { RightShoulder = g(92, 0, 28), RightElbow = g(8), LeftShoulder = g(-20, 0, -40), Waist = g(-8, -14), Neck = g(2, 8), Root = flota(-0.25, 0, -12), RightHip = g(48), RightKnee = g(-44), LeftHip = g(-30), LeftKnee = g(-16) } },
		{ t = 0.27, a = { RightShoulder = g(94, 0, 62), LeftShoulder = g(-24, 0, -44), Waist = g(-4, -44), Neck = g(2, 34), Root = flota(-0.2, 0, -22), RightHip = g(42), RightKnee = g(-40), LeftHip = g(-26), LeftKnee = g(-16) } },
		{ t = 0.55, a = {}, e = "s" },
	},
	PunoGancho = { -- desde abajo, saliendo del piso
		{ t = 0.08, a = { RightShoulder = g(-28, 0, 30), RightElbow = g(84), LeftShoulder = g(66, 0, 18), LeftElbow = g(84), Waist = g(-36, -46), Neck = g(16, 32), Root = flota(-1, 0, -10), RightHip = g(54), RightKnee = g(-88), LeftHip = g(48), LeftKnee = g(-84) } },
		{ t = 0.16, e = "a", a = { RightShoulder = g(116, 0, -12), RightElbow = g(72), LeftShoulder = g(-30, 0, -32), Waist = g(10, 38), Neck = g(10, -20), Root = flota(0.7, 8, 16), RightHip = g(40), RightKnee = g(-80), LeftHip = g(-14), LeftKnee = g(-12) } },
		{ t = 0.27, a = { RightShoulder = g(158, 0, -6), RightElbow = g(46), LeftShoulder = g(-36, 0, -36), Waist = g(20, 46), Neck = g(16, -26), Root = flota(1.2, 12, 22), RightHip = g(32), RightKnee = g(-68), LeftHip = g(-12), LeftKnee = g(-18) } },
		{ t = 0.58, a = {}, e = "s" },
	},
	PunoMazo = { -- las dos manos juntas, de arriba abajo
		{ t = 0.08, a = { RightShoulder = g(196, 0, -12), RightElbow = g(36), LeftShoulder = g(192, 0, 14), LeftElbow = g(36), Waist = g(26), Neck = g(14), Root = flota(1, 12), RightHip = g(-14), RightKnee = g(-74), LeftHip = g(28), LeftKnee = g(-84) } },
		{ t = 0.16, e = "a", a = { RightShoulder = g(44, 0, -16), LeftShoulder = g(44, 0, 18), Waist = g(-52), Neck = g(18), Root = flota(-0.7, -8), LeftHip = g(80), LeftKnee = g(-96), RightHip = g(-26), RightKnee = g(-34) } },
		{ t = 0.34, a = { RightShoulder = g(42, 0, -16), LeftShoulder = g(42, 0, 18), Waist = g(-46), Neck = g(16), Root = flota(-0.65, -7), LeftHip = g(76), LeftKnee = g(-92), RightHip = g(-24), RightKnee = g(-34) } },
		{ t = 0.68, a = {}, e = "s" },
	},
	-- ===== Soltar el poder con la mano izquierda (la derecha lleva su arma) =====
	Soltar = {
		{ t = 0.06, a = { LeftShoulder = g(55, 0, -50), LeftElbow = g(95), Waist = g(6, 45), RightShoulder = g(40, 0, 18), RightElbow = g(40), Root = flota(0, 0, 10) } },
		{ t = 0.13, a = { LeftShoulder = g(98, 0, 8), Waist = g(-15, -38), RightShoulder = g(-40, 0, 30), Root = flota(-0.2, -4, -10), LeftHip = g(32), LeftKnee = g(-28), RightHip = g(-28) } },
		{ t = 0.24, a = { LeftShoulder = g(92, 0, 14), Waist = g(-12, -42), RightShoulder = g(-40, 0, 30), Root = flota(-0.15, -3, -10), LeftHip = g(28), LeftKnee = g(-24), RightHip = g(-24) } },
		{ t = 0.48, a = {}, e = "s" },
	},
	SoltarReves = { -- de revés: la mano sale cruzada del otro lado
		{ t = 0.06, a = { LeftShoulder = g(78, 0, 58), LeftElbow = g(84), Waist = g(-6, -44), RightShoulder = g(-20, 0, 34), RightElbow = g(30), Root = flota(-0.2, 0, -12), RightHip = g(16), RightKnee = g(-26) } },
		{ t = 0.13, a = { LeftShoulder = g(96, 0, -20), Waist = g(-10, 24), RightShoulder = g(-46, 0, 40), Root = flota(-0.25, -3, 12), RightHip = g(34), RightKnee = g(-32), LeftHip = g(-28) } },
		{ t = 0.24, a = { LeftShoulder = g(92, 0, -44), Waist = g(-8, 34), RightShoulder = g(-46, 0, 42), Root = flota(-0.2, -2, 14), RightHip = g(30), RightKnee = g(-28), LeftHip = g(-24) } },
		{ t = 0.48, a = {}, e = "s" },
	},
	SoltarGiro = { -- tercero: lo avienta de revés, de izquierda a derecha, y el impulso le da la vuelta entera
		{ t = 0.05, a = { Root = flota(0.2, -4, 40), Waist = g(-12, 32), Neck = g(6, -58), RightShoulder = g(56, 0, -48), RightElbow = g(78), LeftShoulder = g(40, 0, 20), LeftElbow = g(84), RightHip = g(34), RightKnee = g(-52), LeftHip = g(16), LeftKnee = g(-36) } },
		{ t = 0.11, a = { Root = flota(0.6, -6, -34), Waist = g(-10, -24), Neck = g(6, 44), RightShoulder = g(96, 0, 26), LeftShoulder = g(-24, 0, -52), LeftElbow = g(20), RightHip = g(30), RightKnee = g(-58), LeftHip = g(-22), LeftKnee = g(-14) } },
		{ t = 0.22, e = "l", a = { Root = flota(0.8, 0, -190), Waist = g(-4, -12), RightShoulder = g(84, 0, 74), LeftShoulder = g(78, 0, -70), RightHip = g(20), RightKnee = g(-70), LeftKnee = g(-26) } },
		{ t = 0.33, a = { Root = flota(0.1, 0, -359.9), Waist = g(-8, -8), RightShoulder = g(58, 0, 42), LeftShoulder = g(44, 0, -40), RightHip = g(24), RightKnee = g(-40), LeftHip = g(-10), LeftKnee = g(-20) } },
		{ t = 0.331, a = { Root = flota(0.1), Waist = g(-8, -8), RightShoulder = g(58, 0, 42), LeftShoulder = g(44, 0, -40), RightHip = g(24), RightKnee = g(-40), LeftHip = g(-10), LeftKnee = g(-20) } },
		{ t = 0.55, a = {}, e = "s" },
	},
	SoltarDoble = { -- cuarto: junta las dos manos en el pecho y empuja con todo el cuerpo
		{ t = 0.07, a = { RightShoulder = g(38, 0, 22), RightElbow = g(106), LeftShoulder = g(38, 0, -22), LeftElbow = g(106), Waist = g(16, -14), Neck = g(6, 10), Root = flota(0.35, 12, -8), RightHip = g(18), RightKnee = g(-72), LeftHip = g(46), LeftKnee = g(-70) } },
		{ t = 0.14, e = "a", a = { RightShoulder = g(96, 0, -10), LeftShoulder = g(96, 0, 10), Waist = g(-28, 4), Neck = g(14), Root = flota(-0.45, -14), RightHip = g(-42), RightKnee = g(-12), LeftHip = g(74), LeftKnee = g(-62) } },
		{ t = 0.34, a = { RightShoulder = g(108, 0, -4), LeftShoulder = g(108, 0, 4), Waist = g(-18, 2), Neck = g(10), Root = flota(-0.4, -8), RightHip = g(-36), RightKnee = g(-14), LeftHip = g(66), LeftKnee = g(-58) } },
		{ t = 0.64, a = {}, e = "s" },
	},
	-- ===== Arco: el derecho sostiene, el izquierdo tensa =====
	Disparar = {
		{ t = 0.05, a = { Root = flota(-0.1, 0, 58), RightShoulder = g(90, 0, 56), LeftShoulder = g(88, 0, 58), LeftElbow = g(15), Neck = g(0, -54), LeftHip = g(-14), RightHip = g(16) } },
		{ t = 0.14, e = "s", a = { Root = flota(-0.35, 0, 62), RightShoulder = g(92, 0, 60), LeftShoulder = g(90, 0, -18), LeftElbow = g(128), Waist = g(2, 8), Neck = g(0, -58), LeftHip = g(-22), LeftKnee = g(-20), RightHip = g(24), RightKnee = g(-18) } },
		{ t = 0.18, a = { Root = flota(-0.2, 3, 56), RightShoulder = g(96, 0, 58), LeftShoulder = g(84, 0, -84), LeftElbow = g(52), Waist = g(8, 12), Neck = g(0, -54), LeftHip = g(-18), RightHip = g(20) } },
		{ t = 0.32, a = { Root = flota(-0.2, 1, 56), RightShoulder = g(91, 0, 58), LeftShoulder = g(76, 0, -86), LeftElbow = g(45), Waist = g(4, 12), Neck = g(0, -54), LeftHip = g(-18), RightHip = g(20) } },
		{ t = 0.58, a = {}, e = "s" },
	},
	DispararAlto = { -- segundo tiro del combo: salta hacia atrás mientras suelta
		{ t = 0.05, a = { Root = flota(0.9, 8, 50), RightShoulder = g(96, 0, 50), LeftShoulder = g(92, 0, 50), LeftElbow = g(20), Neck = g(0, -46), RightKnee = g(-80), LeftKnee = g(-50), LeftHip = g(30) } },
		{ t = 0.14, e = "s", a = { Root = flota(1.6, 14, 60), RightShoulder = g(84, 0, 58), LeftShoulder = g(92, 0, -20), LeftElbow = g(130), Waist = g(-6, 8), Neck = g(-8, -56), RightHip = g(48), RightKnee = g(-96), LeftHip = g(6), LeftKnee = g(-66) } },
		{ t = 0.18, a = { Root = flota(1.5, 20, 54), RightShoulder = g(86, 0, 56), LeftShoulder = g(84, 0, -86), LeftElbow = g(50), Waist = g(2, 12), Neck = g(-8, -52), RightHip = g(40), RightKnee = g(-80), LeftHip = g(0), LeftKnee = g(-50) } },
		{ t = 0.34, e = "a", a = { Root = flota(-0.5, 0, 40), RightShoulder = g(70, 0, 40), LeftShoulder = g(40, 0, -50), Waist = g(-16), Neck = g(0, -30), RightHip = g(45), RightKnee = g(-75), LeftHip = g(20), LeftKnee = g(-60) } },
		{ t = 0.6, a = {}, e = "s" },
	},
	DispararBajo = { -- tercero: con una rodilla en el piso
		{ t = 0.05, a = { Root = flota(-1, 0, 54), RightShoulder = g(88, 0, 56), LeftShoulder = g(86, 0, 56), LeftElbow = g(18), Neck = g(0, -52), RightHip = g(70), RightKnee = g(-90), LeftHip = g(-6), LeftKnee = g(-84) } },
		{ t = 0.14, e = "s", a = { Root = flota(-1.3, 0, 60), RightShoulder = g(92, 0, 60), LeftShoulder = g(90, 0, -18), LeftElbow = g(128), Waist = g(2, 8), Neck = g(0, -56), RightHip = g(86), RightKnee = g(-98), LeftHip = g(-10), LeftKnee = g(-98) } },
		{ t = 0.18, a = { Root = flota(-1.2, 2, 56), RightShoulder = g(96, 0, 58), LeftShoulder = g(84, 0, -84), LeftElbow = g(52), Waist = g(8, 12), Neck = g(0, -54), RightHip = g(84), RightKnee = g(-96), LeftHip = g(-10), LeftKnee = g(-96) } },
		{ t = 0.32, a = { Root = flota(-1.2, 1, 56), RightShoulder = g(91, 0, 58), LeftShoulder = g(76, 0, -86), LeftElbow = g(45), Waist = g(4, 12), Neck = g(0, -54), RightHip = g(84), RightKnee = g(-96), LeftHip = g(-10), LeftKnee = g(-96) } },
		{ t = 0.6, a = {}, e = "s" },
	},
	DispararGiro = { -- cuarto: da la vuelta en el aire y suelta la flecha cargada
		{ t = 0.045, a = { Root = flota(0.9, 0, -110), RightShoulder = g(80, 0, 70), LeftShoulder = g(80, 0, -60), RightKnee = g(-60), LeftKnee = g(-30) } },
		{ t = 0.09, e = "l", a = { Root = flota(1.7, 0, -230), RightShoulder = g(88, 0, 62), LeftShoulder = g(88, 0, -10), LeftElbow = g(60), RightHip = g(30), RightKnee = g(-86), LeftKnee = g(-50) } },
		{ t = 0.14, e = "l", a = { Root = flota(1.9, 6, -299), RightShoulder = g(92, 0, 60), LeftShoulder = g(90, 0, -20), LeftElbow = g(130), Waist = g(2, 8), Neck = g(-6, -56), RightHip = g(48), RightKnee = g(-98), LeftHip = g(4), LeftKnee = g(-66) } },
		{ t = 0.141, a = { Root = flota(1.9, 6, 61), RightShoulder = g(92, 0, 60), LeftShoulder = g(90, 0, -20), LeftElbow = g(130), Waist = g(2, 8), Neck = g(-6, -56), RightHip = g(48), RightKnee = g(-98), LeftHip = g(4), LeftKnee = g(-66) } },
		{ t = 0.18, a = { Root = flota(1.7, 22, 54), RightShoulder = g(98, 0, 56), LeftShoulder = g(84, 0, -88), LeftElbow = g(46), Waist = g(8, 12), Neck = g(-8, -52), RightHip = g(40), RightKnee = g(-84), LeftHip = g(0), LeftKnee = g(-50) } },
		{ t = 0.36, e = "a", a = { Root = flota(-0.7, 0, 42), RightShoulder = g(72, 0, 42), LeftShoulder = g(40, 0, -50), Waist = g(-18), Neck = g(0, -30), RightHip = g(52), RightKnee = g(-82), LeftHip = g(20), LeftKnee = g(-64) } },
		{ t = 0.66, a = {}, e = "s" },
	},
	Alzar = {
		{ t = 0.16, a = { RightShoulder = g(40, 0, -30), LeftShoulder = g(40, 0, 30), RightElbow = g(80), LeftElbow = g(80), Waist = g(-30), Neck = g(-18), Root = flota(-0.6), RightKnee = g(-60), LeftKnee = g(-60), RightHip = g(38), LeftHip = g(38) } },
		{ t = 0.34, a = { RightShoulder = g(178, 0, 26), LeftShoulder = g(178, 0, -26), Waist = g(22), Neck = g(28), Root = flota(0.9), RightKnee = g(-40), LeftKnee = g(-15), RightHip = g(12) } },
		{ t = 0.52, e = "s", a = { RightShoulder = g(186, 0, 32), LeftShoulder = g(186, 0, -32), Waist = g(26), Neck = g(32), Root = flota(1.2), RightKnee = g(-48), LeftKnee = g(-18), RightHip = g(14) } },
		{ t = 0.62, e = "a", a = { RightWrist = g(-30), RightShoulder = g(52, 0, 8), LeftShoulder = g(52, 0, -8), Waist = g(-40), Neck = g(-12), Root = flota(-0.6), RightHip = g(50), RightKnee = g(-75), LeftHip = g(-5), LeftKnee = g(-35) } },
		{ t = 0.86, a = { RightWrist = g(-30), RightShoulder = g(48, 0, 10), LeftShoulder = g(48, 0, -10), Waist = g(-34), Neck = g(-10), Root = flota(-0.55), RightHip = g(46), RightKnee = g(-70), LeftHip = g(-5), LeftKnee = g(-32) } },
		{ t = 1.2, a = {}, e = "s" },
	},
	Explosion = {
		{ t = 0.2, a = { RightShoulder = g(72, 0, -48), LeftShoulder = g(72, 0, 48), RightElbow = g(85), LeftElbow = g(85), Waist = g(-42), Neck = g(-30), Root = flota(-1), RightKnee = g(-90), LeftKnee = g(-90), RightHip = g(65), LeftHip = g(65) } },
		{ t = 0.32, e = "a", a = { RightShoulder = g(30, 0, 112), LeftShoulder = g(30, 0, -112), Waist = g(30), Neck = g(32), Root = flota(1.3), RightHip = g(-16), LeftHip = g(-16), RightKnee = g(-20), LeftKnee = g(-20) } },
		{ t = 0.68, e = "s", a = { RightShoulder = g(22, 0, 100), LeftShoulder = g(22, 0, -100), Waist = g(22), Neck = g(24), Root = flota(1), RightKnee = g(-35), LeftKnee = g(-12) } },
		{ t = 1, a = {}, e = "s" },
	},
	Perforar = { -- rodilla al piso y la cuerda hasta la oreja: el tiro que atraviesa a todos
		{ t = 0.1, a = { Root = flota(-0.7, 0, 60), RightShoulder = g(90, 0, 58), LeftShoulder = g(88, 0, 50), LeftElbow = g(20), Neck = g(0, -56), RightHip = g(72), RightKnee = g(-92), LeftHip = g(-14), LeftKnee = g(-78) } },
		{ t = 0.28, e = "s", a = { Root = flota(-1, 0, 64), RightShoulder = g(92, 0, 62), LeftShoulder = g(90, 0, -26), LeftElbow = g(134), Waist = g(2, 8), Neck = g(0, -60), RightHip = g(80), RightKnee = g(-100), LeftHip = g(-18), LeftKnee = g(-82) } },
		{ t = 0.34, a = { Root = flota(-0.85, 6, 56), RightShoulder = g(98, 0, 58), LeftShoulder = g(80, 0, -92), LeftElbow = g(18), Waist = g(10, 14), Neck = g(0, -54), RightHip = g(72), RightKnee = g(-90), LeftHip = g(-16), LeftKnee = g(-78) } },
		{ t = 0.62, e = "s", a = { Root = flota(-0.85, 2, 56), RightShoulder = g(92, 0, 58), LeftShoulder = g(68, 0, -92), LeftElbow = g(20), Waist = g(6, 14), Neck = g(0, -54), RightHip = g(74), RightKnee = g(-92), LeftHip = g(-16), LeftKnee = g(-78) } },
		{ t = 0.95, a = {}, e = "s" },
	},
	-- Junta energía junto a la cadera y la suelta hacia adelante con las dos manos.
	Cargar = {
		{ t = 0.16, a = { RightWrist = g(-70), RightShoulder = g(5, 0, 30), RightElbow = g(80), LeftShoulder = g(62, 0, 52), LeftElbow = g(70), Waist = g(-16, -52), Neck = g(6, 46), Root = flota(-0.8, 0, -18), RightHip = g(15), RightKnee = g(-65), LeftHip = g(58), LeftKnee = g(-68) } },
		{ t = 0.5, e = "s", a = { RightWrist = g(-74), RightShoulder = g(-8, 0, 34), RightElbow = g(88), LeftShoulder = g(56, 0, 56), LeftElbow = g(78), Waist = g(-20, -58), Neck = g(6, 50), Root = flota(-1, 0, -22), RightHip = g(12), RightKnee = g(-72), LeftHip = g(64), LeftKnee = g(-76) } },
		{ t = 0.82, e = "s", a = { RightWrist = g(-74), RightShoulder = g(-14, 0, 36), RightElbow = g(92), LeftShoulder = g(54, 0, 58), LeftElbow = g(82), Waist = g(-24, -62), Neck = g(6, 52), Root = flota(-1.15, 2, -24), RightHip = g(10), RightKnee = g(-76), LeftHip = g(68), LeftKnee = g(-80) } },
		{ t = 0.9, a = { RightWrist = g(-82), RightShoulder = g(98, 0, -8), LeftShoulder = g(98, 0, 10), Waist = g(-24, 14), Neck = g(4, -8), Root = flota(-0.6, -8), LeftHip = g(70), LeftKnee = g(-58), RightHip = g(-46), RightKnee = g(-8) } },
		{ t = 1.5, e = "s", a = { RightWrist = g(-82), RightShoulder = g(94, 0, -8), LeftShoulder = g(94, 0, 10), Waist = g(-10, 10), Neck = g(4, -6), Root = flota(-0.5, 4), LeftHip = g(56), LeftKnee = g(-46), RightHip = g(-38), RightKnee = g(-10) } },
		{ t = 1.95, a = {}, e = "s" },
	},
	-- Flota, dibuja un círculo con las manos y aprieta el puño.
	Invocar = {
		{ t = 0.18, a = { RightShoulder = g(35, 0, 55), LeftShoulder = g(35, 0, -55), Waist = g(12), Neck = g(18), Root = flota(1, -4), RightKnee = g(-40), LeftKnee = g(-20) } },
		{ t = 0.45, e = "s", a = { RightShoulder = g(168, 0, 48), LeftShoulder = g(168, 0, -48), Waist = g(22), Neck = g(32), Root = flota(2.2, 0), RightKnee = g(-62), LeftKnee = g(-28), RightHip = g(14) } },
		{ t = 0.7, e = "s", a = { RightShoulder = g(182, 0, 14), LeftShoulder = g(182, 0, -14), Waist = g(26), Neck = g(34), Root = flota(2.6, 0), RightKnee = g(-68), LeftKnee = g(-30), RightHip = g(16) } },
		{ t = 0.8, a = { RightShoulder = g(96, 0, -14), RightElbow = g(30), LeftShoulder = g(96, 0, 14), LeftElbow = g(30), Waist = g(-26), Neck = g(-4), Root = flota(2.2, -8), RightHip = g(48), RightKnee = g(-90), LeftHip = g(-14), LeftKnee = g(-42) } },
		{ t = 1.9, e = "s", a = { RightShoulder = g(92, 0, 14), RightElbow = g(22), LeftShoulder = g(92, 0, -14), LeftElbow = g(22), Waist = g(-14), Neck = g(2), Root = flota(1.9, -3), RightHip = g(38), RightKnee = g(-74), LeftHip = g(-10), LeftKnee = g(-34) } },
		{ t = 2.05, a = { RightShoulder = g(70, 0, -30), RightElbow = g(95), LeftShoulder = g(-20, 0, -40), Waist = g(-18, 24), Neck = g(-8), Root = flota(0.6), RightKnee = g(-50), LeftKnee = g(-30), RightHip = g(30) } },
		{ t = 2.45, a = {}, e = "s" },
	},
	Deslizar = {
		{ t = 0.06, a = { Waist = g(-50, 22), Root = flota(-0.8, -14), RightShoulder = g(-70, 0, 30), LeftShoulder = g(-70, 0, -30), RightHip = g(84), RightKnee = g(-84), LeftHip = g(-44), LeftKnee = g(-10), Neck = g(30) } },
		{ t = 0.28, a = { Waist = g(-50, 22), Root = flota(-0.8, -14), RightShoulder = g(-70, 0, 30), LeftShoulder = g(-70, 0, -30), RightHip = g(84), RightKnee = g(-84), LeftHip = g(-44), LeftKnee = g(-10), Neck = g(30) } },
		{ t = 0.38, a = { Waist = g(-22, -38), Root = flota(-0.7, 0, -30), RightShoulder = g(60, 0, 66), LeftShoulder = g(20, 0, -50), RightHip = g(30), RightKnee = g(-70), LeftHip = g(46), LeftKnee = g(-46) } },
		{ t = 0.65, a = {}, e = "s" },
	},
	Esquivar = { -- rueda en el aire: si la cabeza tocara el piso, la física lo empujaría
		{ t = 0.08, a = { Root = flota(1.3, -95), Waist = g(-45), Neck = g(-35), RightHip = g(100), LeftHip = g(100), RightKnee = g(-110), LeftKnee = g(-110), RightShoulder = g(80), LeftShoulder = g(80) } },
		{ t = 0.2, e = "l", a = { Root = flota(1.8, -220), Waist = g(-45), Neck = g(-35), RightHip = g(100), LeftHip = g(100), RightKnee = g(-110), LeftKnee = g(-110), RightShoulder = g(80), LeftShoulder = g(80) } },
		{ t = 0.32, a = { Root = g(-359.9), Waist = g(-15), RightHip = g(40), LeftHip = g(40), RightKnee = g(-50), LeftKnee = g(-50) } },
		{ t = 0.321, a = { Waist = g(-15), RightHip = g(40), LeftHip = g(40), RightKnee = g(-50), LeftKnee = g(-50) } },
		{ t = 0.45, a = {} },
	},
	EsquivarAtras = { -- mortal hacia atrás, sin perder de vista al rival
		{ t = 0.07, a = { Root = flota(1.2, 80), Waist = g(16), Neck = g(18), RightShoulder = g(168, 0, 14), LeftShoulder = g(168, 0, -14), RightHip = g(20), LeftHip = g(20), RightKnee = g(-40), LeftKnee = g(-40) } },
		{ t = 0.15, e = "l", a = { Root = flota(2, 205), Waist = g(-30), Neck = g(-20), RightShoulder = g(120, 0, 10), LeftShoulder = g(120, 0, -10), RightHip = g(96), LeftHip = g(96), RightKnee = g(-104), LeftKnee = g(-104) } },
		{ t = 0.26, e = "l", a = { Root = flota(0.9, 345), Waist = g(-20), RightShoulder = g(40, 0, 50), LeftShoulder = g(40, 0, -50), RightHip = g(66), LeftHip = g(40), RightKnee = g(-70), LeftKnee = g(-80) } },
		{ t = 0.31, a = { Root = flota(-0.7, 359.9), Waist = g(-26), Neck = g(16), RightShoulder = g(20, 0, 60), LeftShoulder = g(50, 0, -40), RightHip = g(70), RightKnee = g(-92), LeftHip = g(-14), LeftKnee = g(-50) } },
		{ t = 0.311, a = { Root = flota(-0.7), Waist = g(-26), Neck = g(16), RightShoulder = g(20, 0, 60), LeftShoulder = g(50, 0, -40), RightHip = g(70), RightKnee = g(-92), LeftHip = g(-14), LeftKnee = g(-50) } },
		{ t = 0.5, a = {}, e = "s" },
	},
	EsquivarDer = { -- gira de lado, como un trompo acostado
		{ t = 0.07, a = { Root = flota(1.2, -14, 0, -88), Waist = g(-26), RightShoulder = g(70, 0, -10), LeftShoulder = g(70, 0, 10), RightElbow = g(70), LeftElbow = g(70), RightHip = g(70), LeftHip = g(56), RightKnee = g(-96), LeftKnee = g(-90) } },
		{ t = 0.17, e = "l", a = { Root = flota(1.8, -14, 0, -222), Waist = g(-34), Neck = g(-20), RightShoulder = g(76, 0, -14), LeftShoulder = g(76, 0, 14), RightElbow = g(80), LeftElbow = g(80), RightHip = g(94), LeftHip = g(94), RightKnee = g(-108), LeftKnee = g(-108) } },
		{ t = 0.29, a = { Root = flota(-0.6, 0, 0, -359.9), Waist = g(-24, 20), RightShoulder = g(30, 0, 66), LeftShoulder = g(50, 0, -30), RightHip = g(30, 0, 34), RightKnee = g(-40), LeftHip = g(56), LeftKnee = g(-92) } },
		{ t = 0.291, a = { Root = flota(-0.6), Waist = g(-24, 20), RightShoulder = g(30, 0, 66), LeftShoulder = g(50, 0, -30), RightHip = g(30, 0, 34), RightKnee = g(-40), LeftHip = g(56), LeftKnee = g(-92) } },
		{ t = 0.48, a = {}, e = "s" },
	},
	EsquivarIzq = {
		{ t = 0.07, a = { Root = flota(1.2, -14, 0, 88), Waist = g(-26), RightShoulder = g(70, 0, -10), LeftShoulder = g(70, 0, 10), RightElbow = g(70), LeftElbow = g(70), RightHip = g(56), LeftHip = g(70), RightKnee = g(-90), LeftKnee = g(-96) } },
		{ t = 0.17, e = "l", a = { Root = flota(1.8, -14, 0, 222), Waist = g(-34), Neck = g(-20), RightShoulder = g(76, 0, -14), LeftShoulder = g(76, 0, 14), RightElbow = g(80), LeftElbow = g(80), RightHip = g(94), LeftHip = g(94), RightKnee = g(-108), LeftKnee = g(-108) } },
		{ t = 0.29, a = { Root = flota(-0.6, 0, 0, 359.9), Waist = g(-24, -20), RightShoulder = g(50, 0, 30), LeftShoulder = g(30, 0, -66), LeftHip = g(30, 0, -34), LeftKnee = g(-40), RightHip = g(56), RightKnee = g(-92) } },
		{ t = 0.291, a = { Root = flota(-0.6), Waist = g(-24, -20), RightShoulder = g(50, 0, 30), LeftShoulder = g(30, 0, -66), LeftHip = g(30, 0, -34), LeftKnee = g(-40), RightHip = g(56), RightKnee = g(-92) } },
		{ t = 0.48, a = {}, e = "s" },
	},
	EsquivarAire = { -- sale disparado casi acostado, con los brazos atrás
		{ t = 0.06, a = { Root = flota(0.4, -62), Waist = g(6), Neck = g(44), RightShoulder = g(-34, 0, 26), LeftShoulder = g(-34, 0, -26), RightHip = g(64), RightKnee = g(-96), LeftHip = g(-8), LeftKnee = g(-14) } },
		{ t = 0.22, e = "l", a = { Root = flota(0.4, -70), Waist = g(8), Neck = g(48), RightShoulder = g(-46, 0, 20), LeftShoulder = g(-46, 0, -20), RightHip = g(10), RightKnee = g(-30), LeftHip = g(-10), LeftKnee = g(-10) } },
		{ t = 0.42, a = {}, e = "s" },
	},
	-- Saltos en el aire: mortal hacia adelante y, el segundo, un giro con los brazos abiertos.
	SaltoAire = {
		{ t = 0.07, a = { Root = flota(0.3, -80), Waist = g(-34), Neck = g(-20), RightHip = g(92), LeftHip = g(92), RightKnee = g(-112), LeftKnee = g(-112), RightShoulder = g(76), LeftShoulder = g(76), RightElbow = g(50), LeftElbow = g(50) } },
		{ t = 0.2, e = "l", a = { Root = flota(0.5, -230), Waist = g(-36), Neck = g(-24), RightHip = g(98), LeftHip = g(98), RightKnee = g(-114), LeftKnee = g(-114), RightShoulder = g(76), LeftShoulder = g(76), RightElbow = g(60), LeftElbow = g(60) } },
		{ t = 0.33, e = "l", a = { Root = flota(0.2, -359.9), Waist = g(10), Neck = g(10), RightHip = g(30), RightKnee = g(-60), LeftHip = g(-10), LeftKnee = g(-24), RightShoulder = g(130, 0, 60), LeftShoulder = g(130, 0, -60) } },
		{ t = 0.331, a = { Root = flota(0.2), Waist = g(10), Neck = g(10), RightHip = g(30), RightKnee = g(-60), LeftHip = g(-10), LeftKnee = g(-24), RightShoulder = g(130, 0, 60), LeftShoulder = g(130, 0, -60) } },
		{ t = 0.6, a = {}, e = "s" },
	},
	SaltoAireDos = {
		{ t = 0.07, a = { Root = flota(0.2, -10, 120), Waist = g(-6, 20), RightShoulder = g(60, 0, 80), LeftShoulder = g(60, 0, -80), RightHip = g(40), RightKnee = g(-90), LeftHip = g(-6), LeftKnee = g(-20) } },
		{ t = 0.18, e = "l", a = { Root = flota(0.4, -6, 262), RightShoulder = g(120, 0, 50), LeftShoulder = g(120, 0, -50), RightHip = g(46), RightKnee = g(-100), LeftHip = g(-8), LeftKnee = g(-14) } },
		{ t = 0.29, e = "l", a = { Root = flota(0.3, 0, 359.9), Waist = g(12), Neck = g(8), RightShoulder = g(160, 0, 40), LeftShoulder = g(160, 0, -40), RightHip = g(34), RightKnee = g(-84), LeftHip = g(-12), LeftKnee = g(-20) } },
		{ t = 0.291, a = { Root = flota(0.3), Waist = g(12), Neck = g(8), RightShoulder = g(160, 0, 40), LeftShoulder = g(160, 0, -40), RightHip = g(34), RightKnee = g(-84), LeftHip = g(-12), LeftKnee = g(-20) } },
		{ t = 0.58, a = {}, e = "s" },
	},
	PasoVeloz = { -- aparece agachado, frenando con una mano en el piso
		{ t = 0.02, a = { Root = flota(-1.2, -16, 20), Waist = g(-34, 24), Neck = g(30, -30), RightShoulder = g(-50, 0, 40), LeftShoulder = g(66, 0, -24), RightHip = g(88), RightKnee = g(-112), LeftHip = g(-36, 0, -20), LeftKnee = g(-20) } },
		{ t = 0.2, a = { Root = flota(-1.1, -12, 16), Waist = g(-30, 22), Neck = g(28, -28), RightShoulder = g(-46, 0, 42), LeftShoulder = g(60, 0, -26), RightHip = g(84), RightKnee = g(-108), LeftHip = g(-34, 0, -20), LeftKnee = g(-22) } },
		{ t = 0.42, a = {}, e = "s" },
	},
	Beber = {
		{ t = 0.18, a = { RightShoulder = g(105, 0, -18), RightElbow = g(95), RightWrist = g(-30), Neck = g(5) } },
		{ t = 0.6, a = { RightShoulder = g(120, 0, -22), RightElbow = g(110), RightWrist = g(-50), Neck = g(28), Waist = g(12), LeftShoulder = g(-15, 0, -15) } },
		{ t = 0.85, a = {}, e = "s" },
	},
	Herido = {
		{ t = 0.05, a = { Waist = g(20, 16), Neck = g(16), RightShoulder = g(22, 0, 28), LeftShoulder = g(22, 0, -28), Root = flota(-0.1, 6) } },
		{ t = 0.28, a = {}, e = "s" },
	},

	-- ===== Sacar lo que llevas en la mano =====
	Desenvainar = {
		{ t = 0.1, a = { RightShoulder = g(205, 0, -6), RightElbow = g(118), RightWrist = g(-30), Waist = g(4, 26), LeftShoulder = g(10, 0, -20) } },
		{ t = 0.2, e = "a", a = { RightShoulder = g(172, 0, 48), RightElbow = g(20), RightWrist = g(-80), Waist = g(8, -22), LeftShoulder = g(20, 0, -40) } },
		{ t = 0.31, a = { RightShoulder = g(70, 0, 64), RightWrist = g(-84), Waist = g(-10, -34), LeftShoulder = g(-20, 0, -40), Root = flota(-0.3), RightKnee = g(-28), LeftKnee = g(-20), RightHip = g(14), LeftHip = g(14) } },
		{ t = 0.6, a = {}, e = "s" },
	},
	Convocar = { -- junta las manos y las abre: la reliquia queda en la izquierda y su arma se forma en la derecha
		{ t = 0.1, a = { RightShoulder = g(52, 0, -26), RightElbow = g(70), LeftShoulder = g(52, 0, 26), LeftElbow = g(70), Waist = g(-14), Neck = g(-14), Root = flota(-0.2) } },
		{ t = 0.26, a = { RightWrist = g(-70), RightShoulder = g(96, 0, 62), LeftShoulder = g(70, 0, -48), LeftElbow = g(34), Waist = g(8, -14), Neck = g(8, 12), Root = flota(0.15) } },
		{ t = 0.6, a = {}, e = "s" },
	},

	-- ===== Escena del arma escondida =====
	SacarPunos = { -- se los calza, los carga a los lados y los choca frente al pecho cuando cae el rayo; al final, en guardia
		{ t = 0.12, a = { RightShoulder = g(50, 0, -18), LeftShoulder = g(50, 0, 18), Waist = g(-34), Root = flota(-1), RightHip = g(60), RightKnee = g(-90), LeftHip = g(50), LeftKnee = g(-84) } },
		{ t = 0.42, a = { RightShoulder = g(24, 0, 50), RightElbow = g(92), LeftShoulder = g(24, 0, -50), LeftElbow = g(92), Waist = g(16), Neck = g(22), Root = flota(0.3), RightHip = g(-6), LeftHip = g(12), LeftKnee = g(-18) } },
		{ t = 1.6, e = "s", a = { RightShoulder = g(14, 0, 58), RightElbow = g(98), LeftShoulder = g(14, 0, -58), LeftElbow = g(98), Waist = g(14), Neck = g(22), RightHip = g(-4), LeftHip = g(10), LeftKnee = g(-14) } },
		{ t = 3.02, e = "s", a = { RightShoulder = g(40, 0, 96), RightElbow = g(70), LeftShoulder = g(40, 0, -96), LeftElbow = g(70), Waist = g(20), Neck = g(28), Root = flota(0.3), RightHip = g(-4), LeftHip = g(10), LeftKnee = g(-14) } },
		{ t = 3.2, e = "a", a = { RightShoulder = g(80, 0, -36), RightElbow = g(60), LeftShoulder = g(80, 0, 36), LeftElbow = g(60), Waist = g(-16), Neck = g(4), Root = flota(-0.8), RightHip = g(44), RightKnee = g(-74), LeftHip = g(30), LeftKnee = g(-66) } },
		{ t = 4.3, e = "s", a = { RightShoulder = g(82, 0, -34), RightElbow = g(60), LeftShoulder = g(82, 0, 34), LeftElbow = g(60), Waist = g(6), Neck = g(14), Root = flota(0.2), RightKnee = g(-26), LeftKnee = g(-12) } },
		{ t = 4.9, e = "s", a = { RightShoulder = g(30, 0, 40), RightElbow = g(80), LeftShoulder = g(30, 0, -40), LeftElbow = g(80), Waist = g(0, -16), Root = flota(0.1) } },
		{ t = 5.4, a = { RightShoulder = g(40, -14, 24), RightElbow = g(98), LeftShoulder = g(70, 14, -16), LeftElbow = g(70), Waist = g(-6, -20), Neck = g(2, 18), RightHip = g(-8), RightKnee = g(-16), LeftHip = g(16), LeftKnee = g(-26) } },
		{ t = 8.3, e = "s", a = { RightShoulder = g(42, -14, 24), RightElbow = g(100), LeftShoulder = g(72, 14, -16), LeftElbow = g(72), Waist = g(-4, -16), Neck = g(2, 14), RightHip = g(-8), RightKnee = g(-16), LeftHip = g(16), LeftKnee = g(-26) } },
		{ t = 8.8, a = {}, e = "s" },
	},
	Jalar = {
		{ t = 0.18, a = { RightShoulder = g(58, 0, -20), LeftShoulder = g(58, 0, 20), RightElbow = g(14), LeftElbow = g(14), Waist = g(-26), Neck = g(-14), Root = flota(-0.5), RightHip = g(40), RightKnee = g(-52), LeftHip = g(22), LeftKnee = g(-46) } },
		{ t = 0.4, e = "s", a = { RightShoulder = g(74, 0, -18), LeftShoulder = g(74, 0, 18), RightElbow = g(8), LeftElbow = g(8), Waist = g(-2), Neck = g(10), Root = flota(-0.75, 10), RightHip = g(52), RightKnee = g(-58), LeftHip = g(30), LeftKnee = g(-52) } },
		{ t = 0.62, e = "s", a = { RightShoulder = g(58, 0, -20), LeftShoulder = g(58, 0, 20), RightElbow = g(14), LeftElbow = g(14), Waist = g(-26), Neck = g(-14), Root = flota(-0.5), RightHip = g(40), RightKnee = g(-52), LeftHip = g(22), LeftKnee = g(-46) } },
	},
	Sacar = {
		{ t = 0.12, a = { RightShoulder = g(50, 0, -18), LeftShoulder = g(50, 0, 18), Waist = g(-34), Root = flota(-1), RightHip = g(60), RightKnee = g(-90), LeftHip = g(50), LeftKnee = g(-84) } },
		{ t = 0.42, a = { RightWrist = g(-84), RightShoulder = g(180, 0, 6), LeftShoulder = g(-24, 0, -34), Waist = g(16), Neck = g(24), Root = flota(0.4), RightHip = g(-6), LeftHip = g(12), LeftKnee = g(-18) } },
		{ t = 1.6, e = "s", a = { RightWrist = g(-84), RightShoulder = g(182, 0, 4), LeftShoulder = g(-16, 0, -30), Waist = g(12), Neck = g(20), RightHip = g(-4), LeftHip = g(10), LeftKnee = g(-14) } },
		{ t = 3.15, e = "s", a = { RightWrist = g(-84), RightShoulder = g(184, 0, 4), LeftShoulder = g(-10, 0, -26), Waist = g(16), Neck = g(26), RightHip = g(-4), LeftHip = g(10), LeftKnee = g(-14) } },
		{ t = 3.24, a = { RightWrist = g(-84), RightShoulder = g(178, 0, 2), LeftShoulder = g(42, 0, -80), Waist = g(-10), Neck = g(-10), Root = flota(-0.9), RightHip = g(46), RightKnee = g(-76), LeftHip = g(30), LeftKnee = g(-66) } },
		{ t = 4.3, e = "s", a = { RightWrist = g(-84), RightShoulder = g(182, 0, 4), LeftShoulder = g(36, 0, -86), Waist = g(18), Neck = g(28), Root = flota(0.9), RightKnee = g(-34), LeftKnee = g(-12) } },
		{ t = 4.9, e = "s", a = { RightWrist = g(-84), RightShoulder = g(120, 0, 40), LeftShoulder = g(10, 0, -30), Waist = g(0, -20), Root = flota(0.1) } },
		{ t = 5.4, a = { RightWrist = g(-48), RightShoulder = g(66, 0, -16), RightElbow = g(70), LeftShoulder = g(-8, 0, -14), Waist = g(2, 12), Neck = g(-4, -8) } },
		{ t = 8.3, e = "s", a = { RightWrist = g(-46), RightShoulder = g(68, 0, -14), RightElbow = g(68), LeftShoulder = g(-10, 0, -16), Waist = g(4, 8), Neck = g(-2, -6) } },
		{ t = 8.8, a = {}, e = "s" },
	},
	Ritual = {
		{ t = 0.3, a = { Root = flota(1.4, -5), RightShoulder = g(55, 0, 72), LeftShoulder = g(55, 0, -72), Neck = g(26), Waist = g(16), RightKnee = g(-34), LeftKnee = g(-16) } },
		{ t = 0.95, e = "s", a = { Root = flota(2.6), RightShoulder = g(130, 0, 66), LeftShoulder = g(130, 0, -66), Neck = g(32), Waist = g(22), RightKnee = g(-52), LeftKnee = g(-24), RightHip = g(10) } },
		{ t = 1.12, a = { Root = flota(2.2), RightShoulder = g(72, 0, -42), RightElbow = g(98), LeftShoulder = g(72, 0, 42), LeftElbow = g(98), Waist = g(-26), Neck = g(-26), RightHip = g(70), LeftHip = g(70), RightKnee = g(-100), LeftKnee = g(-100) } },
		{ t = 1.28, a = { Root = flota(2.4), RightShoulder = g(28, 0, 108), LeftShoulder = g(28, 0, -108), Waist = g(28), Neck = g(30), RightHip = g(-14), LeftHip = g(-14) } },
		{ t = 1.9, a = {}, e = "s" },
	},

	-- ===== Versiones despertadas (reworks): más grandes, con el cuerpo en el aire =====
	["TajoAlto+"] = {
		{ t = 0.05, a = { Root = flota(1.2, 40), RightShoulder = g(190, 0, 20), LeftShoulder = g(180, 0, -10), Waist = g(20, -20), RightHip = g(80), RightKnee = g(-110), LeftHip = g(80), LeftKnee = g(-110) } },
		{ t = 0.1, e = "l", a = { Root = flota(2, 170), RightShoulder = g(195, 0, 15), LeftShoulder = g(185, 0, -10), Waist = g(15), RightHip = g(90), RightKnee = g(-120), LeftHip = g(90), LeftKnee = g(-120) } },
		{ t = 0.16, e = "l", a = { Root = flota(1.6, 320), RightWrist = g(-60), RightShoulder = g(90, 0, -6), LeftShoulder = g(90, 0, 8), Waist = g(-20), RightHip = g(50), RightKnee = g(-70), LeftKnee = g(-60) } },
		{ t = 0.21, a = { Root = flota(-0.7, 359.9), RightWrist = g(-40), RightShoulder = g(10, 0, -18), LeftShoulder = g(14, 0, 16), Waist = g(-54, 12), RightHip = g(86), RightKnee = g(-102), LeftHip = g(-30), LeftKnee = g(-42) } },
		{ t = 0.211, a = { Root = flota(-0.7), RightWrist = g(-40), RightShoulder = g(10, 0, -18), LeftShoulder = g(14, 0, 16), Waist = g(-54, 12), RightHip = g(86), RightKnee = g(-102), LeftHip = g(-30), LeftKnee = g(-42) } },
		{ t = 0.4, a = { Root = flota(-0.65), RightWrist = g(-40), RightShoulder = g(10, 0, -18), LeftShoulder = g(14, 0, 16), Waist = g(-46, 12), RightHip = g(80), RightKnee = g(-96), LeftHip = g(-28), LeftKnee = g(-40) } },
		{ t = 0.7, a = {}, e = "s" },
	},
	["TajoFuerte+"] = {
		{ t = 0.1, a = { Root = flota(1.6, 0, -120), RightShoulder = g(190, 0, 30), LeftShoulder = g(160, 0, 10), Waist = g(20, -30), RightKnee = g(-70), LeftKnee = g(-40) } },
		{ t = 0.2, e = "l", a = { Root = flota(3.2, -10, -280), RightShoulder = g(195, 0, 20), LeftShoulder = g(180, 0, 0), Waist = g(25, -20), RightKnee = g(-80), LeftKnee = g(-60) } },
		{ t = 0.27, e = "l", a = { Root = flota(3.4, 10, -400), RightShoulder = g(200, 0, 18), LeftShoulder = g(190, 0, 0), Waist = g(28, -14), RightKnee = g(-90), LeftKnee = g(-70) } },
		{ t = 0.33, a = { Root = flota(-0.6, 0, -359.9), RightWrist = g(-35), RightShoulder = g(12, 0, -28), LeftShoulder = g(14, 0, 25), Waist = g(-52, 28), RightHip = g(78), RightKnee = g(-90), LeftHip = g(-42) } },
		{ t = 0.331, a = { Root = flota(-0.6), RightWrist = g(-35), RightShoulder = g(12, 0, -28), LeftShoulder = g(14, 0, 25), Waist = g(-52, 28), RightHip = g(78), RightKnee = g(-90), LeftHip = g(-42) } },
		{ t = 0.6, a = { Root = flota(-0.6), RightWrist = g(-35), RightShoulder = g(10, 0, -34), LeftShoulder = g(12, 0, 26), Waist = g(-46, 32), RightHip = g(74), RightKnee = g(-86), LeftHip = g(-40) } },
		{ t = 0.95, a = {}, e = "s" },
	},
	["Giro+"] = {
		{ t = 0.1, a = { RightWrist = g(-85), RightShoulder = g(88, 0, 85), LeftShoulder = g(88, 0, -85), Root = flota(1, 0, 170), RightKnee = g(-60) } },
		{ t = 0.18, e = "l", a = { RightWrist = g(-85), RightShoulder = g(88, 0, 88), LeftShoulder = g(88, 0, -88), Root = flota(2, -14, 340), RightKnee = g(-70), LeftKnee = g(-30) } },
		{ t = 0.27, e = "l", a = { RightWrist = g(-85), RightShoulder = g(88, 0, 88), LeftShoulder = g(88, 0, -88), Root = flota(2.4, 14, 510), LeftKnee = g(-70), RightKnee = g(-30) } },
		{ t = 0.36, e = "l", a = { RightWrist = g(-85), RightShoulder = g(100, 0, 88), LeftShoulder = g(100, 0, -88), Root = flota(2.2, -14, 680), LeftKnee = g(-30), RightKnee = g(-70) } },
		{ t = 0.45, e = "l", a = { RightWrist = g(-85), RightShoulder = g(88, 0, 80), LeftShoulder = g(70, 0, -80), Root = flota(1, 0, 850), RightKnee = g(-50) } },
		{ t = 0.55, a = { RightWrist = g(-70), RightShoulder = g(52, 0, 66), LeftShoulder = g(20, 0, -60), Root = flota(-0.7, 0, 1010), RightHip = g(60), RightKnee = g(-95), LeftHip = g(-12), LeftKnee = g(-40) } },
		{ t = 0.64, a = { RightWrist = g(-70), RightShoulder = g(48, 0, 70), LeftShoulder = g(20, 0, -60), Root = flota(-0.7, 0, 1079.9), RightHip = g(60), RightKnee = g(-95), LeftHip = g(-12), LeftKnee = g(-40) } },
		{ t = 0.641, a = { RightWrist = g(-70), RightShoulder = g(48, 0, 70), LeftShoulder = g(20, 0, -60), Root = flota(-0.7), RightHip = g(60), RightKnee = g(-95), LeftHip = g(-12), LeftKnee = g(-40) } },
		{ t = 0.95, a = {}, e = "s" },
	},
	["Estocada+"] = {
		{ t = 0.05, a = { RightWrist = g(-90), RightShoulder = g(40, 0, 20), RightElbow = g(80), Waist = g(-15, -55), Root = flota(-0.6) } },
		{ t = 0.11, a = { Root = flota(0.6, -60, 60), RightWrist = g(-82), RightShoulder = g(172, 0, -5), LeftShoulder = g(-30, 0, -12), Waist = g(-5, 25), RightHip = g(-10), LeftHip = g(-25) } },
		{ t = 0.19, e = "l", a = { Root = flota(0.8, -66, 215), RightWrist = g(-82), RightShoulder = g(175, 0, -5), LeftShoulder = g(-30, 0, -12), LeftHip = g(-20) } },
		{ t = 0.27, e = "l", a = { Root = flota(0.8, -66, 370), RightWrist = g(-82), RightShoulder = g(175, 0, -5), LeftShoulder = g(-30, 0, -12), LeftHip = g(-20) } },
		{ t = 0.38, a = { RightWrist = g(-85), RightShoulder = g(72, 0, 88), Waist = g(-14, -40), LeftShoulder = g(-20, 0, -50), Root = flota(-1, 0, -24), RightHip = g(56), RightKnee = g(-98), LeftHip = g(-22), LeftKnee = g(-52) } },
		{ t = 0.6, a = { RightWrist = g(-85), RightShoulder = g(66, 0, 90), Waist = g(-12, -44), LeftShoulder = g(-20, 0, -50), Root = flota(-1, 0, -24), RightHip = g(56), RightKnee = g(-98), LeftHip = g(-22), LeftKnee = g(-52) } },
		{ t = 0.95, a = {}, e = "s" },
	},
	["Salto+"] = {
		{ t = 0.07, a = { Root = flota(1.6, -120), RightHip = g(80), RightKnee = g(-110), LeftHip = g(80), LeftKnee = g(-110), RightShoulder = g(150), LeftShoulder = g(150) } },
		{ t = 0.14, e = "l", a = { Root = flota(3.2, -280), RightHip = g(90), RightKnee = g(-120), LeftHip = g(90), LeftKnee = g(-120), RightShoulder = g(170), LeftShoulder = g(170), Waist = g(-30) } },
		{ t = 0.21, e = "l", a = { Root = flota(3.4, -440), RightHip = g(90), RightKnee = g(-120), LeftHip = g(90), LeftKnee = g(-120), RightShoulder = g(180), LeftShoulder = g(180), Waist = g(-30) } },
		{ t = 0.28, e = "l", a = { Root = flota(1.8, -600), RightHip = g(60), RightKnee = g(-80), LeftKnee = g(-60), RightShoulder = g(200), LeftShoulder = g(195), Waist = g(15) } },
		{ t = 0.34, a = { Root = flota(-0.9, -719.9), RightWrist = g(-20), RightShoulder = g(18), LeftShoulder = g(20), Waist = g(-56), RightHip = g(86), RightKnee = g(-112), LeftHip = g(-12), LeftKnee = g(-66) } },
		{ t = 0.341, a = { Root = flota(-0.9), RightWrist = g(-20), RightShoulder = g(18), LeftShoulder = g(20), Waist = g(-56), RightHip = g(86), RightKnee = g(-112), LeftHip = g(-12), LeftKnee = g(-66) } },
		{ t = 0.58, a = { Root = flota(-0.85), RightWrist = g(-20), RightShoulder = g(18), LeftShoulder = g(20), Waist = g(-48), RightHip = g(82), RightKnee = g(-106), LeftHip = g(-10), LeftKnee = g(-62) } },
		{ t = 0.95, a = {}, e = "s" },
	},
	["GolpeSuelo+"] = {
		{ t = 0.1, a = { RightShoulder = g(60, 0, 40), LeftShoulder = g(60, 0, -40), Waist = g(-30), Root = flota(-1), RightHip = g(60), LeftHip = g(60), RightKnee = g(-100), LeftKnee = g(-100) } },
		{ t = 0.24, e = "s", a = { Root = flota(3.6, 16), RightShoulder = g(204, 0, 14), LeftShoulder = g(204, 0, -14), Waist = g(34), Neck = g(16), RightHip = g(-24), LeftHip = g(28), RightKnee = g(-85), LeftKnee = g(-95) } },
		{ t = 0.31, e = "a", a = { Root = flota(-0.9), RightWrist = g(-25), RightShoulder = g(26, 0, -10), LeftShoulder = g(30, 0, 10), Waist = g(-62), RightHip = g(82), RightKnee = g(-112), LeftHip = g(-15), LeftKnee = g(-80) } },
		{ t = 0.65, a = { Root = flota(-0.9), RightWrist = g(-25), RightShoulder = g(26, 0, -10), LeftShoulder = g(30, 0, 10), Waist = g(-52), RightHip = g(78), RightKnee = g(-106), LeftHip = g(-10), LeftKnee = g(-74) } },
		{ t = 1, a = {}, e = "s" },
	},
	["Ascendente+"] = {
		{ t = 0.1, a = { RightWrist = g(-60), RightShoulder = g(-52, 0, 28), LeftShoulder = g(50, 0, -10), Waist = g(-46, -50), RightKnee = g(-90), LeftKnee = g(-90), RightHip = g(62), LeftHip = g(62), Root = flota(-1.1) } },
		{ t = 0.19, e = "a", a = { Root = flota(2.2, 8, 130), RightWrist = g(-78), RightShoulder = g(150, 0, -8), Waist = g(20, 26), LeftShoulder = g(-40, 0, -50), RightKnee = g(-70), LeftHip = g(40), LeftKnee = g(-90) } },
		{ t = 0.29, e = "l", a = { Root = flota(4, 8, 300), RightWrist = g(-80), RightShoulder = g(192, 0, -4), Waist = g(26, 14), Neck = g(18), LeftShoulder = g(-34, 0, -56), RightKnee = g(-60), LeftHip = g(34), LeftKnee = g(-90) } },
		{ t = 0.4, e = "l", a = { Root = flota(4.2, 4, 460), RightWrist = g(-80), RightShoulder = g(194, 0, 0), Waist = g(24), Neck = g(20), LeftShoulder = g(-30, 0, -60), RightKnee = g(-50), LeftKnee = g(-80) } },
		{ t = 0.54, e = "a", a = { Root = flota(1, 0, 620), RightShoulder = g(120, 0, 30), Waist = g(0), LeftShoulder = g(10, 0, -60), RightKnee = g(-60), LeftKnee = g(-60), RightHip = g(30), LeftHip = g(30) } },
		{ t = 0.62, a = { Root = flota(-0.9, 0, 719.9), RightWrist = g(-60), RightShoulder = g(60, 0, 50), Waist = g(-26, -14), LeftShoulder = g(30, 0, -50), RightKnee = g(-90), LeftKnee = g(-70), RightHip = g(60), LeftHip = g(20) } },
		{ t = 0.621, a = { Root = flota(-0.9), RightWrist = g(-60), RightShoulder = g(60, 0, 50), Waist = g(-26, -14), LeftShoulder = g(30, 0, -50), RightKnee = g(-90), LeftKnee = g(-70), RightHip = g(60), LeftHip = g(20) } },
		{ t = 0.95, a = {}, e = "s" },
	},
	["SoltarGiro+"] = {
		{ t = 0.05, a = { Root = flota(1.2, 0, -130), RightShoulder = g(85, 0, 80), LeftShoulder = g(85, 0, -80), RightKnee = g(-80), LeftKnee = g(-30) } },
		{ t = 0.1, e = "l", a = { Root = flota(1.9, 0, -270), RightShoulder = g(95, 0, 60), LeftShoulder = g(95, 0, -60), RightKnee = g(-90), LeftKnee = g(-40) } },
		{ t = 0.15, a = { Root = flota(1.9, -12, -359.9), RightShoulder = g(102, 0, -10), LeftShoulder = g(102, 0, 10), Waist = g(-22), Neck = g(10), RightHip = g(42), RightKnee = g(-88), LeftHip = g(-26) } },
		{ t = 0.151, a = { Root = flota(1.9, -12), RightShoulder = g(102, 0, -10), LeftShoulder = g(102, 0, 10), Waist = g(-22), Neck = g(10), RightHip = g(42), RightKnee = g(-88), LeftHip = g(-26) } },
		{ t = 0.34, a = { Root = flota(1.5, -6), RightShoulder = g(96, 0, -4), LeftShoulder = g(96, 0, 4), Waist = g(-14), RightHip = g(34), RightKnee = g(-72), LeftHip = g(-18) } },
		{ t = 0.65, a = {}, e = "s" },
	},
	["Alzar+"] = {
		{ t = 0.14, a = { RightShoulder = g(40, 0, -34), LeftShoulder = g(40, 0, 34), RightElbow = g(90), LeftElbow = g(90), Waist = g(-36), Neck = g(-20), Root = flota(-0.9), RightKnee = g(-80), LeftKnee = g(-80), RightHip = g(52), LeftHip = g(52) } },
		{ t = 0.26, a = { Root = flota(2.2, 0, 150), RightShoulder = g(140, 0, 54), LeftShoulder = g(140, 0, -54), Waist = g(20), Neck = g(25), RightKnee = g(-60), LeftKnee = g(-35) } },
		{ t = 0.4, e = "l", a = { Root = flota(3.8, 0, 300), RightShoulder = g(168, 0, 46), LeftShoulder = g(168, 0, -46), Waist = g(24), Neck = g(30), RightKnee = g(-68), LeftKnee = g(-40) } },
		{ t = 0.52, a = { Root = flota(4.2, 0, 359.9), RightShoulder = g(186, 0, 34), LeftShoulder = g(186, 0, -34), Waist = g(30), Neck = g(34), RightKnee = g(-74), LeftKnee = g(-42), RightHip = g(14) } },
		{ t = 0.521, a = { Root = flota(4.2), RightShoulder = g(186, 0, 34), LeftShoulder = g(186, 0, -34), Waist = g(30), Neck = g(34), RightKnee = g(-74), LeftKnee = g(-42), RightHip = g(14) } },
		{ t = 0.62, e = "a", a = { Root = flota(3.4, -10), RightWrist = g(-30), RightShoulder = g(50, 0, 8), LeftShoulder = g(50, 0, -8), Waist = g(-42), Neck = g(-10), RightKnee = g(-90), LeftKnee = g(-60), RightHip = g(60) } },
		{ t = 0.95, e = "s", a = { Root = flota(3, -5), RightWrist = g(-30), RightShoulder = g(56, 0, 16), LeftShoulder = g(56, 0, -16), Waist = g(-28), Neck = g(-6), RightKnee = g(-80), LeftKnee = g(-50), RightHip = g(46) } },
		{ t = 1.4, a = {}, e = "s" },
	},
	["Explosion+"] = {
		{ t = 0.14, a = { Root = flota(1.6, 0, 170), RightShoulder = g(70, 0, -50), LeftShoulder = g(70, 0, 50), RightElbow = g(90), LeftElbow = g(90), Waist = g(-40), Neck = g(-30), RightHip = g(90), LeftHip = g(90), RightKnee = g(-120), LeftKnee = g(-120) } },
		{ t = 0.24, e = "l", a = { Root = flota(3, 0, 340), RightShoulder = g(70, 0, -50), LeftShoulder = g(70, 0, 50), RightElbow = g(90), LeftElbow = g(90), Waist = g(-44), Neck = g(-30), RightHip = g(95), LeftHip = g(95), RightKnee = g(-125), LeftKnee = g(-125) } },
		{ t = 0.32, a = { Root = flota(4, 0, 359.9), RightShoulder = g(30, 0, 118), LeftShoulder = g(30, 0, -118), Waist = g(36), Neck = g(34), RightHip = g(-18), LeftHip = g(-18), RightKnee = g(-20), LeftKnee = g(-20) } },
		{ t = 0.321, a = { Root = flota(4), RightShoulder = g(30, 0, 118), LeftShoulder = g(30, 0, -118), Waist = g(36), Neck = g(34), RightHip = g(-18), LeftHip = g(-18), RightKnee = g(-20), LeftKnee = g(-20) } },
		{ t = 0.9, e = "s", a = { Root = flota(3.4), RightShoulder = g(22, 0, 104), LeftShoulder = g(22, 0, -104), Waist = g(26), Neck = g(26), RightKnee = g(-46), LeftKnee = g(-16) } },
		{ t = 1.3, a = {}, e = "s" },
	},
	["Deslizar+"] = { -- vuela girando como un taladro
		{ t = 0.07, a = { Root = flota(0.6, -60, 60), RightShoulder = g(-20, 0, 18), LeftShoulder = g(-20, 0, -18), Neck = g(45), RightHip = g(-12), LeftHip = g(-12) } },
		{ t = 0.15, e = "l", a = { Root = flota(0.8, -72, 220), RightShoulder = g(-20, 0, 18), LeftShoulder = g(-20, 0, -18), Neck = g(45), RightHip = g(-12), LeftHip = g(-12) } },
		{ t = 0.23, e = "l", a = { Root = flota(0.8, -72, 380), RightShoulder = g(-20, 0, 18), LeftShoulder = g(-20, 0, -18), Neck = g(45), RightHip = g(-12), LeftHip = g(-12) } },
		{ t = 0.36, a = { Root = flota(-0.9, 0, 340), Waist = g(-26, -30), RightShoulder = g(70, 0, 72), LeftShoulder = g(-20, 0, -60), RightHip = g(66), RightKnee = g(-98), LeftHip = g(-24), LeftKnee = g(-46) } },
		{ t = 0.52, a = { Root = flota(-0.9, 0, 336), Waist = g(-24, -32), RightShoulder = g(66, 0, 76), LeftShoulder = g(-20, 0, -60), RightHip = g(64), RightKnee = g(-96), LeftHip = g(-22), LeftKnee = g(-44) } },
		{ t = 0.85, a = {}, e = "s" },
	},
	["Cargar+"] = { -- sube girando con la espada en alto, juntando luz, y la baja al frente cuando sale
		{ t = 0.16, a = { RightWrist = g(-78), RightShoulder = g(60, 0, 34), RightElbow = g(40), LeftShoulder = g(70, 0, 30), LeftElbow = g(50), Waist = g(-24, -30), Neck = g(4, 20), Root = flota(-0.9, 0, -16), RightHip = g(52), RightKnee = g(-88), LeftHip = g(46), LeftKnee = g(-80) } },
		{ t = 0.4, e = "l", a = { RightWrist = g(-84), RightShoulder = g(168, 0, 18), LeftShoulder = g(158, 0, 12), Waist = g(12), Neck = g(16), Root = flota(1.2, 0, 120), RightHip = g(-8), RightKnee = g(-34), LeftHip = g(18), LeftKnee = g(-60) } },
		{ t = 0.6, e = "l", a = { RightWrist = g(-84), RightShoulder = g(182, 0, 14), LeftShoulder = g(172, 0, 14), Waist = g(18), Neck = g(20), Root = flota(1.7, 4, 250), RightHip = g(-10), RightKnee = g(-40), LeftHip = g(20), LeftKnee = g(-66) } },
		{ t = 0.78, e = "l", a = { RightWrist = g(-84), RightShoulder = g(194, 0, 10), LeftShoulder = g(184, 0, 14), Waist = g(26), Neck = g(22), Root = flota(1.9, 10, 359.9), RightHip = g(-14), RightKnee = g(-52), LeftHip = g(22), LeftKnee = g(-74) } },
		{ t = 0.781, a = { RightWrist = g(-84), RightShoulder = g(194, 0, 10), LeftShoulder = g(184, 0, 14), Waist = g(26), Neck = g(22), Root = flota(1.9, 10), RightHip = g(-14), RightKnee = g(-52), LeftHip = g(22), LeftKnee = g(-74) } },
		{ t = 0.9, a = { RightWrist = g(-84), RightShoulder = g(92, 0, -8), LeftShoulder = g(92, 0, 12), Waist = g(-28, 12), Neck = g(6, -8), Root = flota(0.7, -12), LeftHip = g(66), LeftKnee = g(-70), RightHip = g(-36), RightKnee = g(-24) } },
		{ t = 1.5, e = "s", a = { RightWrist = g(-84), RightShoulder = g(92, 0, -8), LeftShoulder = g(92, 0, 12), Waist = g(-16, 10), Neck = g(4, -6), Root = flota(0.3, -2), LeftHip = g(54), LeftKnee = g(-58), RightHip = g(-32), RightKnee = g(-22) } },
		{ t = 1.95, a = {}, e = "s" },
	},
	["Invocar+"] = { -- da una vuelta entera mientras sube, y desde arriba aprieta el puño
		{ t = 0.18, a = { RightShoulder = g(35, 0, 60), LeftShoulder = g(35, 0, -60), Waist = g(12), Neck = g(18), Root = flota(1.6, -4, 120), RightKnee = g(-50), LeftKnee = g(-24) } },
		{ t = 0.45, e = "l", a = { RightShoulder = g(160, 0, 54), LeftShoulder = g(160, 0, -54), Waist = g(20), Neck = g(30), Root = flota(3.2, 0, 260), RightKnee = g(-66), LeftKnee = g(-30), RightHip = g(14) } },
		{ t = 0.66, e = "l", a = { RightShoulder = g(184, 0, 16), LeftShoulder = g(184, 0, -16), Waist = g(28), Neck = g(36), Root = flota(3.8, 4, 359.9), RightKnee = g(-74), LeftKnee = g(-34), RightHip = g(18) } },
		{ t = 0.661, a = { RightShoulder = g(184, 0, 16), LeftShoulder = g(184, 0, -16), Waist = g(28), Neck = g(36), Root = flota(3.8, 4), RightKnee = g(-74), LeftKnee = g(-34), RightHip = g(18) } },
		{ t = 0.8, a = { RightShoulder = g(92, 0, -16), RightElbow = g(36), LeftShoulder = g(92, 0, 16), LeftElbow = g(36), Waist = g(-34), Neck = g(-8), Root = flota(3.2, -12), RightHip = g(58), RightKnee = g(-100), LeftHip = g(-16), LeftKnee = g(-48) } },
		{ t = 1.9, e = "s", a = { RightShoulder = g(92, 0, 16), RightElbow = g(24), LeftShoulder = g(92, 0, -16), LeftElbow = g(24), Waist = g(-16), Neck = g(2), Root = flota(2.8, -4), RightHip = g(42), RightKnee = g(-80), LeftHip = g(-10), LeftKnee = g(-38) } },
		{ t = 2.05, a = { RightShoulder = g(70, 0, -30), RightElbow = g(95), LeftShoulder = g(-20, 0, -40), Waist = g(-18, 24), Neck = g(-8), Root = flota(0.8), RightKnee = g(-50), LeftKnee = g(-30), RightHip = g(30) } },
		{ t = 2.45, a = {}, e = "s" },
	},
	["Perforar+"] = { -- tensa en el aire, y el tiro lo empuja hacia atrás
		{ t = 0.1, a = { Root = flota(1.1, 0, 60), RightShoulder = g(88, 0, 58), LeftShoulder = g(90, 0, 40), LeftElbow = g(30), Neck = g(0, -56), RightHip = g(30), RightKnee = g(-80), LeftHip = g(-8), LeftKnee = g(-60) } },
		{ t = 0.28, e = "s", a = { Root = flota(1.8, -8, 64), RightShoulder = g(92, 0, 62), LeftShoulder = g(90, 0, -30), LeftElbow = g(138), Waist = g(2, 8), Neck = g(-2, -60), RightHip = g(52), RightKnee = g(-104), LeftHip = g(-18), LeftKnee = g(-80) } },
		{ t = 0.34, a = { Root = flota(1.8, 22, 54), RightShoulder = g(100, 0, 56), LeftShoulder = g(82, 0, -96), LeftElbow = g(14), Waist = g(14, 14), Neck = g(-8, -52), RightHip = g(36), RightKnee = g(-70), LeftHip = g(-24), LeftKnee = g(-40) } },
		{ t = 0.5, e = "s", a = { Root = flota(1.2, 14, 54), RightShoulder = g(94, 0, 56), LeftShoulder = g(70, 0, -96), LeftElbow = g(16), Waist = g(10, 14), Neck = g(-4, -52), RightHip = g(40), RightKnee = g(-76), LeftHip = g(-20), LeftKnee = g(-46) } },
		{ t = 0.64, e = "a", a = { Root = flota(-0.8, 0, 46), RightShoulder = g(76, 0, 46), LeftShoulder = g(44, 0, -60), Waist = g(-14, 6), Neck = g(0, -36), RightHip = g(70), RightKnee = g(-92), LeftHip = g(-14), LeftKnee = g(-74) } },
		{ t = 1, a = {}, e = "s" },
	},

	-- ===== Remates del Rework II: el cuerpo hace lo mismo que su figura gigante, y pega cuando ella pega (ver REMATE) =====
	RemateEspada = { -- la levanta con las dos manos y cae con ella, rodilla al piso
		{ t = 0.16, a = { RightWrist = g(-40), RightShoulder = g(160, 0, 24), LeftShoulder = g(146, 0, 24), LeftElbow = g(24), Waist = g(14, -22), Neck = g(10, 14), Root = flota(0.3, 6, -10), RightHip = g(-14), LeftHip = g(26), LeftKnee = g(-46) } },
		{ t = 0.37, e = "s", a = { RightWrist = g(-28), RightShoulder = g(194, 0, 8), LeftShoulder = g(184, 0, 14), LeftElbow = g(18), Waist = g(26, -8), Neck = g(18), Root = flota(1.7, 10), RightHip = g(-18), RightKnee = g(-64), LeftHip = g(22), LeftKnee = g(-52) } },
		{ t = 0.49, e = "a", a = { RightWrist = g(-46), RightShoulder = g(20, 0, -14), LeftShoulder = g(26, 0, 18), Waist = g(-46, 6), Neck = g(20), Root = flota(-1), LeftHip = g(86), LeftKnee = g(-104), RightHip = g(-20), RightKnee = g(-76) } },
		{ t = 0.9, e = "s", a = { RightWrist = g(-46), RightShoulder = g(22, 0, -14), LeftShoulder = g(28, 0, 18), Waist = g(-38, 6), Neck = g(24), Root = flota(-0.95), LeftHip = g(82), LeftKnee = g(-100), RightHip = g(-18), RightKnee = g(-72) } },
		{ t = 1.25, a = {}, e = "s" },
	},
	RemateLanza = { -- se agacha con ella y la alza al cielo cuando brota la gigante
		{ t = 0.12, a = { RightWrist = g(-30), RightShoulder = g(34, 0, 16), RightElbow = g(64), LeftShoulder = g(44, 0, 20), LeftElbow = g(40), Waist = g(-34, -20), Neck = g(16), Root = flota(-1), LeftHip = g(76), LeftKnee = g(-98), RightHip = g(-10), RightKnee = g(-70) } },
		{ t = 0.25, e = "s", a = { RightWrist = g(-30), RightShoulder = g(24, 0, 18), RightElbow = g(72), LeftShoulder = g(40, 0, 22), LeftElbow = g(44), Waist = g(-42, -26), Neck = g(20), Root = flota(-1.1), LeftHip = g(82), LeftKnee = g(-104), RightHip = g(-14), RightKnee = g(-74) } },
		{ t = 0.37, a = { RightWrist = g(-84), RightShoulder = g(178, 0, 10), LeftShoulder = g(-28, 0, -44), Waist = g(12, 10), Neck = g(26), Root = flota(2.2, 0, 14), RightHip = g(-10), RightKnee = g(-24), LeftHip = g(34), LeftKnee = g(-72) } },
		{ t = 0.8, e = "s", a = { RightWrist = g(-84), RightShoulder = g(174, 0, 14), LeftShoulder = g(-22, 0, -50), Waist = g(10, 8), Neck = g(22), Root = flota(1.9, 0, 10), RightHip = g(-8), RightKnee = g(-28), LeftHip = g(28), LeftKnee = g(-62) } },
		{ t = 1.15, a = {}, e = "s" },
	},
	RemateMartillo = { -- brinca y lo entierra con las dos manos
		{ t = 0.18, a = { RightWrist = g(-10), RightShoulder = g(176, 0, 14), LeftShoulder = g(168, 0, 14), Waist = g(24), Neck = g(12), Root = flota(1.9, 12), RightHip = g(-22), RightKnee = g(-84), LeftHip = g(26), LeftKnee = g(-96) } },
		{ t = 0.26, e = "s", a = { RightWrist = g(0), RightShoulder = g(200, 0, 10), LeftShoulder = g(192, 0, 12), Waist = g(34), Neck = g(18), Root = flota(2.4, 18), RightHip = g(-26), RightKnee = g(-90), LeftHip = g(22), LeftKnee = g(-100) } },
		{ t = 0.34, e = "a", a = { RightWrist = g(-28), RightShoulder = g(24, 0, -10), LeftShoulder = g(28, 0, 14), Waist = g(-62), Neck = g(18), Root = flota(-1), RightHip = g(84), RightKnee = g(-110), LeftHip = g(-10), LeftKnee = g(-80) } },
		{ t = 0.85, e = "s", a = { RightWrist = g(-28), RightShoulder = g(24, 0, -10), LeftShoulder = g(28, 0, 14), Waist = g(-54), Neck = g(22), Root = flota(-0.95), RightHip = g(80), RightKnee = g(-106), LeftHip = g(-8), LeftKnee = g(-76) } },
		{ t = 1.25, a = {}, e = "s" },
	},
	RemateAlba = { -- se recoge y abre los brazos como sus alas
		{ t = 0.24, e = "s", a = { RightWrist = g(-60), RightShoulder = g(74, 0, -40), RightElbow = g(52), LeftShoulder = g(74, 0, 40), LeftElbow = g(64), Waist = g(-28), Neck = g(-18), Root = flota(-0.7), RightHip = g(50), RightKnee = g(-84), LeftHip = g(42), LeftKnee = g(-76) } },
		{ t = 0.46, e = "a", a = { RightWrist = g(-82), RightShoulder = g(104, 0, 90), LeftShoulder = g(104, 0, -90), Waist = g(20), Neck = g(24), Root = flota(2.4, 6), RightHip = g(10), RightKnee = g(-62), LeftHip = g(-8), LeftKnee = g(-26) } },
		{ t = 1, e = "s", a = { RightWrist = g(-82), RightShoulder = g(126, 0, 78), LeftShoulder = g(126, 0, -78), Waist = g(16), Neck = g(20), Root = flota(2, 3), RightHip = g(12), RightKnee = g(-54), LeftHip = g(-6), LeftKnee = g(-22) } },
		{ t = 1.4, a = {}, e = "s" },
	},
	RemateArco = { -- apunta al cielo y suelta cuando el halcón abre las alas
		{ t = 0.15, a = { Root = flota(-0.5, 0, 58), RightShoulder = g(132, 0, 50), LeftShoulder = g(112, 0, -14), LeftElbow = g(124), Waist = g(12, 8), Neck = g(18, -50), LeftHip = g(-26), LeftKnee = g(-24), RightHip = g(38), RightKnee = g(-40) } },
		{ t = 0.24, e = "s", a = { Root = flota(-0.6, 0, 62), RightShoulder = g(138, 0, 50), LeftShoulder = g(114, 0, -24), LeftElbow = g(136), Waist = g(16, 8), Neck = g(22, -54), LeftHip = g(-28), LeftKnee = g(-28), RightHip = g(42), RightKnee = g(-44) } },
		{ t = 0.28, a = { Root = flota(0.7, 8, 56), RightShoulder = g(142, 0, 52), LeftShoulder = g(70, 0, -96), LeftElbow = g(10), Waist = g(18, 12), Neck = g(26, -52), LeftHip = g(-16), LeftKnee = g(-52), RightHip = g(18), RightKnee = g(-12) } },
		{ t = 0.75, e = "s", a = { Root = flota(0.4, 5, 54), RightShoulder = g(134, 0, 56), LeftShoulder = g(56, 0, -100), LeftElbow = g(14), Waist = g(14, 12), Neck = g(22, -50), LeftHip = g(-12), LeftKnee = g(-40), RightHip = g(14), RightKnee = g(-12) } },
		{ t = 1.1, a = {}, e = "s" },
	},
	RemateGuadana = { -- la carga atrás y siega de lado a lado, como el Segador
		{ t = 0.24, a = { RightWrist = g(-72), RightShoulder = g(78, 0, 82), LeftShoulder = g(74, 0, 52), LeftElbow = g(20), Waist = g(4, -48), Neck = g(0, 40), Root = flota(-0.2, 0, -26), RightHip = g(-16), RightKnee = g(-26), LeftHip = g(26), LeftKnee = g(-30) } },
		{ t = 0.5, e = "s", a = { RightWrist = g(-64), RightShoulder = g(98, 0, 96), LeftShoulder = g(82, 0, 60), LeftElbow = g(22), Waist = g(8, -60), Neck = g(2, 52), Root = flota(0.3, 4, -40), RightHip = g(-20), RightKnee = g(-34), LeftHip = g(32), LeftKnee = g(-44) } },
		{ t = 0.62, e = "a", a = { RightWrist = g(-80), RightShoulder = g(58, 0, -50), LeftShoulder = g(-26, 0, -46), Waist = g(-24, 52), Neck = g(6, -30), Root = flota(-0.9, 0, 34), RightHip = g(66), RightKnee = g(-88), LeftHip = g(-22), LeftKnee = g(-52) } },
		{ t = 1, e = "s", a = { RightWrist = g(-80), RightShoulder = g(48, 0, -58), LeftShoulder = g(-30, 0, -50), Waist = g(-22, 58), Neck = g(8, -34), Root = flota(-0.85, 0, 40), RightHip = g(62), RightKnee = g(-84), LeftHip = g(-20), LeftKnee = g(-48) } },
		{ t = 1.35, a = {}, e = "s" },
	},
	RemateDragon = { -- guarda la katana: el dragón cae cuando entra en la vaina
		{ t = 0.13, a = { RightWrist = g(-70), RightShoulder = g(92, 0, 40), LeftShoulder = g(16, 0, -14), LeftElbow = g(60), Waist = g(-6, -14), Neck = g(-6, 8), Root = flota(-0.2, 0, -8), RightHip = g(20), RightKnee = g(-26), LeftHip = g(-10) } },
		{ t = 0.3, a = { RightWrist = g(-150), RightShoulder = g(44, 0, -52), RightElbow = g(64), LeftShoulder = g(22, 0, 16), LeftElbow = g(66), Waist = g(-16, 30), Neck = g(-18, -14), Root = flota(-0.55, 0, 18), RightHip = g(44), RightKnee = g(-54), LeftHip = g(-18), LeftKnee = g(-30) } },
		{ t = 1, e = "s", a = { RightWrist = g(-150), RightShoulder = g(38, 0, -56), RightElbow = g(70), LeftShoulder = g(20, 0, 16), LeftElbow = g(70), Waist = g(-14, 34), Neck = g(-20, -18), Root = flota(-0.5, 0, 20), RightHip = g(40), RightKnee = g(-50), LeftHip = g(-16), LeftKnee = g(-28) } },
		{ t = 1.4, a = {}, e = "s" },
	},
	RemateFuego = { -- avienta la lumbre hacia arriba con los dos brazos
		{ t = 0.12, a = { RightShoulder = g(-34, 0, 26), LeftShoulder = g(-34, 0, -26), Waist = g(-38), Neck = g(14), Root = flota(-1), RightHip = g(74), RightKnee = g(-108), LeftHip = g(66), LeftKnee = g(-102) } },
		{ t = 0.26, a = { RightWrist = g(-70), RightShoulder = g(164, 0, 34), LeftShoulder = g(164, 0, -34), Waist = g(24), Neck = g(28), Root = flota(2.6, 6), RightHip = g(-14), RightKnee = g(-30), LeftHip = g(14), LeftKnee = g(-74) } },
		{ t = 0.9, e = "s", a = { RightWrist = g(-70), RightShoulder = g(140, 0, 66), LeftShoulder = g(140, 0, -66), Waist = g(18), Neck = g(30), Root = flota(2.1, 3), RightHip = g(-10), RightKnee = g(-34), LeftHip = g(12), LeftKnee = g(-62) } },
		{ t = 1.35, a = {}, e = "s" },
	},
	RemateHielo = { -- levanta la mano mientras sale el ciervo y aprieta el puño cuando truena
		{ t = 0.2, a = { RightWrist = g(-20), RightShoulder = g(26, 0, 30), LeftShoulder = g(54, 0, -8), LeftElbow = g(30), Waist = g(-20, -18), Neck = g(4, 10), Root = flota(-0.5), LeftHip = g(40), LeftKnee = g(-58), RightHip = g(-12), RightKnee = g(-30) } },
		{ t = 0.5, e = "s", a = { RightWrist = g(-30), RightShoulder = g(12, 0, 52), LeftShoulder = g(166, 0, -12), LeftElbow = g(6), Waist = g(12, -18), Neck = g(24, 10), Root = flota(0.9), RightHip = g(-8), RightKnee = g(-30), LeftHip = g(16), LeftKnee = g(-50) } },
		{ t = 0.86, e = "s", a = { RightWrist = g(-30), RightShoulder = g(12, 0, 54), LeftShoulder = g(172, 0, -8), LeftElbow = g(4), Waist = g(16, -20), Neck = g(26, 10), Root = flota(1.1), RightHip = g(-8), RightKnee = g(-32), LeftHip = g(18), LeftKnee = g(-54) } },
		{ t = 0.99, e = "a", a = { RightWrist = g(-40), RightShoulder = g(-14, 0, 40), LeftShoulder = g(66, 0, 6), LeftElbow = g(104), Waist = g(-24, 18), Neck = g(8, -14), Root = flota(-0.6), LeftHip = g(46), LeftKnee = g(-64), RightHip = g(-18), RightKnee = g(-40) } },
		{ t = 1.25, e = "s", a = { RightWrist = g(-40), RightShoulder = g(-14, 0, 40), LeftShoulder = g(64, 0, 8), LeftElbow = g(108), Waist = g(-22, 20), Neck = g(8, -14), Root = flota(-0.55), LeftHip = g(44), LeftKnee = g(-60), RightHip = g(-16), RightKnee = g(-38) } },
		{ t = 1.55, a = {}, e = "s" },
	},
	RemateRayo = { -- llama al rayo con el arma en alto y lo baja sobre el vencido
		{ t = 0.16, a = { RightWrist = g(-84), RightShoulder = g(178, 0, 12), LeftShoulder = g(-18, 0, -44), Waist = g(10, -14), Neck = g(28, 10), Root = flota(0.4), RightHip = g(-12), LeftHip = g(16), LeftKnee = g(-24) } },
		{ t = 0.58, e = "s", a = { RightWrist = g(-84), RightShoulder = g(188, 0, 8), LeftShoulder = g(-24, 0, -52), Waist = g(18, -18), Neck = g(32, 12), Root = flota(1), RightHip = g(-16), RightKnee = g(-16), LeftHip = g(20), LeftKnee = g(-42) } },
		{ t = 0.7, e = "a", a = { RightWrist = g(-84), RightShoulder = g(72, 0, -8), LeftShoulder = g(-46, 0, -42), Waist = g(-28, 24), Neck = g(16, -18), Root = flota(-0.9, 0, 8), RightHip = g(72), RightKnee = g(-92), LeftHip = g(-30), LeftKnee = g(-44) } },
		{ t = 1.1, e = "s", a = { RightWrist = g(-84), RightShoulder = g(74, 0, -8), LeftShoulder = g(-42, 0, -44), Waist = g(-24, 22), Neck = g(14, -16), Root = flota(-0.85, 0, 8), RightHip = g(68), RightKnee = g(-88), LeftHip = g(-28), LeftKnee = g(-40) } },
		{ t = 1.45, a = {}, e = "s" },
	},
	RemateRunas = { -- los dos puñetazos del Coloso: primero el izquierdo y luego el derecho
		{ t = 0.1, a = { LeftShoulder = g(168, 0, -16), RightShoulder = g(20, 0, 34), Waist = g(8, 22), Neck = g(6, -14), Root = flota(0.6), RightHip = g(20), RightKnee = g(-44), LeftHip = g(-8), LeftKnee = g(-30) } },
		{ t = 0.24, e = "a", a = { LeftShoulder = g(44, 0, 10), LeftElbow = g(14), RightShoulder = g(-34, 0, 36), Waist = g(-44, -24), Neck = g(18, 14), Root = flota(-0.9), LeftHip = g(74), LeftKnee = g(-96), RightHip = g(-16), RightKnee = g(-62) } },
		{ t = 0.41, e = "s", a = { RightShoulder = g(172, 0, 18), LeftShoulder = g(12, 0, -30), Waist = g(10, -24), Neck = g(6, 14), Root = flota(1), LeftHip = g(20), LeftKnee = g(-50), RightHip = g(-10), RightKnee = g(-34) } },
		{ t = 0.54, e = "a", a = { RightShoulder = g(44, 0, -10), RightElbow = g(14), LeftShoulder = g(-34, 0, -36), Waist = g(-50, 24), Neck = g(18, -14), Root = flota(-1), RightHip = g(78), RightKnee = g(-100), LeftHip = g(-18), LeftKnee = g(-66) } },
		{ t = 1, e = "s", a = { RightShoulder = g(44, 0, -10), RightElbow = g(14), LeftShoulder = g(-32, 0, -38), Waist = g(-44, 22), Neck = g(20, -14), Root = flota(-0.95), RightHip = g(74), RightKnee = g(-96), LeftHip = g(-16), LeftKnee = g(-62) } },
		{ t = 1.35, a = {}, e = "s" },
	},
	RemateMaldicion = { -- levanta a los muertos con las dos manos y se ríe con la calavera
		{ t = 0.14, a = { RightWrist = g(-30), RightShoulder = g(30, 0, 16), RightElbow = g(24), LeftShoulder = g(30, 0, -16), LeftElbow = g(24), Waist = g(-40), Neck = g(-10), Root = flota(-0.9), RightHip = g(62), RightKnee = g(-96), LeftHip = g(54), LeftKnee = g(-90) } },
		{ t = 0.36, a = { RightWrist = g(-30), RightShoulder = g(84, 0, 34), RightElbow = g(86), LeftShoulder = g(84, 0, -34), LeftElbow = g(86), Waist = g(14), Neck = g(22), Root = flota(1), RightHip = g(-8), RightKnee = g(-28), LeftHip = g(12), LeftKnee = g(-46) } },
		{ t = 0.58, e = "s", a = { RightWrist = g(-30), RightShoulder = g(92, 0, 40), RightElbow = g(92), LeftShoulder = g(92, 0, -40), LeftElbow = g(92), Waist = g(24), Neck = g(34), Root = flota(1.3), RightHip = g(-8), RightKnee = g(-32), LeftHip = g(14), LeftKnee = g(-52) } },
		{ t = 0.76, e = "s", a = { RightWrist = g(-30), RightShoulder = g(86, 0, 38), RightElbow = g(88), LeftShoulder = g(86, 0, -38), LeftElbow = g(88), Waist = g(12), Neck = g(22), Root = flota(1.1), RightHip = g(-8), RightKnee = g(-28), LeftHip = g(12), LeftKnee = g(-46) } },
		{ t = 0.94, e = "s", a = { RightWrist = g(-30), RightShoulder = g(92, 0, 42), RightElbow = g(94), LeftShoulder = g(92, 0, -42), LeftElbow = g(94), Waist = g(24), Neck = g(34), Root = flota(1.3), RightHip = g(-8), RightKnee = g(-32), LeftHip = g(14), LeftKnee = g(-52) } },
		{ t = 1.12, e = "s", a = { RightWrist = g(-30), RightShoulder = g(86, 0, 38), RightElbow = g(88), LeftShoulder = g(86, 0, -38), LeftElbow = g(88), Waist = g(12), Neck = g(22), Root = flota(1), RightHip = g(-8), RightKnee = g(-28), LeftHip = g(12), LeftKnee = g(-46) } },
		{ t = 1.5, a = {}, e = "s" },
	},
	RemateSombra = { -- abre los brazos y los cierra junto con las manos de sombra
		{ t = 0.26, a = { RightWrist = g(-70), RightShoulder = g(92, 0, 88), LeftShoulder = g(92, 0, -88), Waist = g(14), Neck = g(10), Root = flota(1.2), RightHip = g(-8), RightKnee = g(-34), LeftHip = g(14), LeftKnee = g(-58) } },
		{ t = 0.58, e = "s", a = { RightWrist = g(-70), RightShoulder = g(100, 0, 104), LeftShoulder = g(100, 0, -104), Waist = g(24), Neck = g(16), Root = flota(1.7), RightHip = g(-10), RightKnee = g(-40), LeftHip = g(16), LeftKnee = g(-66) } },
		{ t = 0.72, e = "a", a = { RightWrist = g(-20), RightShoulder = g(90, 0, -14), LeftShoulder = g(90, 0, 14), Waist = g(-32), Neck = g(-6), Root = flota(-0.7), RightHip = g(64), RightKnee = g(-88), LeftHip = g(-20), LeftKnee = g(-46) } },
		{ t = 1.15, e = "s", a = { RightWrist = g(-20), RightShoulder = g(84, 0, -16), LeftShoulder = g(84, 0, 16), Waist = g(-26), Neck = g(-4), Root = flota(-0.65), RightHip = g(60), RightKnee = g(-84), LeftHip = g(-18), LeftKnee = g(-42) } },
		{ t = 1.5, a = {}, e = "s" },
	},
	RemateCosmos = { -- se encoge con el hoyo y se abre cuando revienta la galaxia
		{ t = 0.22, a = { RightWrist = g(-20), RightShoulder = g(66, 0, -34), RightElbow = g(70), LeftShoulder = g(66, 0, 34), LeftElbow = g(70), Waist = g(-30), Neck = g(-24), Root = flota(0.9), RightHip = g(70), RightKnee = g(-100), LeftHip = g(62), LeftKnee = g(-94) } },
		{ t = 0.46, e = "s", a = { RightWrist = g(-20), RightShoulder = g(62, 0, -42), RightElbow = g(86), LeftShoulder = g(62, 0, 42), LeftElbow = g(86), Waist = g(-38), Neck = g(-30), Root = flota(1.8), RightHip = g(88), RightKnee = g(-116), LeftHip = g(80), LeftKnee = g(-110) } },
		{ t = 0.58, e = "a", a = { RightWrist = g(-70), RightShoulder = g(44, 0, 106), LeftShoulder = g(44, 0, -106), Waist = g(28), Neck = g(30), Root = flota(2.8), RightHip = g(-16), RightKnee = g(-18), LeftHip = g(-10), LeftKnee = g(-34) } },
		{ t = 1.1, e = "s", a = { RightWrist = g(-70), RightShoulder = g(36, 0, 98), LeftShoulder = g(36, 0, -98), Waist = g(20), Neck = g(24), Root = flota(2.3), RightHip = g(-10), RightKnee = g(-28), LeftHip = g(-6), LeftKnee = g(-44) } },
		{ t = 1.5, a = {}, e = "s" },
	},

	RemateDagas = { -- se agacha con las dos atrás, salta girando y las clava juntas
		{ t = 0.14, a = { Root = flota(-1), Waist = g(-34), Neck = g(24), RightShoulder = g(-40, 0, 50), RightWrist = g(-70), LeftShoulder = g(-40, 0, -50), LeftWrist = g(-70), RightHip = g(70), RightKnee = g(-104), LeftHip = g(34), LeftKnee = g(-98) } },
		{ t = 0.28, a = { Root = flota(2.6, 0, 120), Waist = g(-8), RightShoulder = g(80, 0, 86), RightWrist = g(-85), LeftShoulder = g(80, 0, -86), LeftWrist = g(-85), RightHip = g(40), RightKnee = g(-84), LeftHip = g(20), LeftKnee = g(-90) } },
		{ t = 0.4, e = "l", a = { Root = flota(3, 0, 290), RightShoulder = g(146, 0, 30), RightElbow = g(26), RightWrist = g(-60), LeftShoulder = g(146, 0, -30), LeftElbow = g(26), LeftWrist = g(-60), RightHip = g(46), RightKnee = g(-94), LeftHip = g(24), LeftKnee = g(-96) } },
		{ t = 0.47, e = "l", a = { Root = flota(1.8, -10, 359.9), Waist = g(10), RightShoulder = g(158, 0, 16), RightElbow = g(34), RightWrist = g(-70), LeftShoulder = g(158, 0, -16), LeftElbow = g(34), LeftWrist = g(-70), RightHip = g(50), RightKnee = g(-96), LeftHip = g(10), LeftKnee = g(-90) } },
		{ t = 0.471, a = { Root = flota(1.8, -10), Waist = g(10), RightShoulder = g(158, 0, 16), RightElbow = g(34), RightWrist = g(-70), LeftShoulder = g(158, 0, -16), LeftElbow = g(34), LeftWrist = g(-70), RightHip = g(50), RightKnee = g(-96), LeftHip = g(10), LeftKnee = g(-90) } },
		{ t = 0.56, e = "a", a = { Root = flota(-1), Waist = g(-52), Neck = g(22), RightShoulder = g(54, 0, -8), RightWrist = g(-85), LeftShoulder = g(54, 0, 8), LeftWrist = g(-85), RightHip = g(84), RightKnee = g(-108), LeftHip = g(-12), LeftKnee = g(-76) } },
		{ t = 1, e = "s", a = { Root = flota(-0.95), Waist = g(-46), Neck = g(26), RightShoulder = g(56, 0, -8), RightWrist = g(-85), LeftShoulder = g(56, 0, 8), LeftWrist = g(-85), RightHip = g(80), RightKnee = g(-104), LeftHip = g(-10), LeftKnee = g(-72) } },
		{ t = 1.35, a = {}, e = "s" },
	},
	RemateMarea = { -- junta el agua de un lado, a ras del piso, la levanta girando la cintura y la avienta de frente
		{ t = 0.18, a = { RightWrist = g(-40), RightShoulder = g(-34, 0, 30), LeftShoulder = g(38, 0, 46), Waist = g(-24, -52), Neck = g(8, 40), Root = flota(-0.95), RightHip = g(60), RightKnee = g(-94), LeftHip = g(36), LeftKnee = g(-84) } },
		{ t = 0.5, e = "s", a = { RightWrist = g(-46), RightShoulder = g(128, 0, -20), RightElbow = g(26), LeftShoulder = g(96, 0, -58), LeftElbow = g(20), Waist = g(16, 46), Neck = g(16, -34), Root = flota(1.4, 4), RightHip = g(-12), RightKnee = g(-24), LeftHip = g(18), LeftKnee = g(-56) } },
		{ t = 0.72, e = "a", a = { RightWrist = g(-84), RightShoulder = g(86, 0, -4), LeftShoulder = g(86, 0, 4), Waist = g(-32), Neck = g(16), Root = flota(-0.6, -8), LeftHip = g(70), LeftKnee = g(-76), RightHip = g(-40), RightKnee = g(-14) } },
		{ t = 1.15, e = "s", a = { RightWrist = g(-84), RightShoulder = g(82, 0, -2), LeftShoulder = g(82, 0, 2), Waist = g(-26), Neck = g(16), Root = flota(-0.55, -6), LeftHip = g(64), LeftKnee = g(-70), RightHip = g(-36), RightKnee = g(-14) } },
		{ t = 1.5, a = {}, e = "s" },
	},
	RematePunos = { -- carga el derecho hasta atrás, mientras el gigante cierra el suyo, y lo suelta con todo el cuerpo
		{ t = 0.12, a = { RightShoulder = g(26, 0, 66), RightElbow = g(92), LeftShoulder = g(84, 0, 6), LeftElbow = g(16), Waist = g(-4, -56), Neck = g(2, 46), Root = flota(-0.5, 0, -24), RightHip = g(22), RightKnee = g(-58), LeftHip = g(24), LeftKnee = g(-40) } },
		{ t = 0.36, e = "s", a = { RightShoulder = g(16, 0, 78), RightElbow = g(98), LeftShoulder = g(92, 0, 14), LeftElbow = g(10), Waist = g(2, -66), Neck = g(2, 54), Root = flota(-0.7, 4, -34), RightHip = g(30), RightKnee = g(-72), LeftHip = g(28), LeftKnee = g(-50) } },
		{ t = 0.46, e = "a", a = { RightShoulder = g(98, 0, -16), LeftShoulder = g(-40, 0, -58), LeftElbow = g(64), Waist = g(-20, 60), Neck = g(6, -44), Root = flota(-0.75, -12, 28), LeftHip = g(74), LeftKnee = g(-68), RightHip = g(-46), RightKnee = g(-8) } },
		{ t = 0.95, e = "s", a = { RightShoulder = g(96, 0, -18), LeftShoulder = g(-36, 0, -56), LeftElbow = g(60), Waist = g(-16, 62), Neck = g(6, -46), Root = flota(-0.7, -10, 28), LeftHip = g(70), LeftKnee = g(-66), RightHip = g(-42), RightKnee = g(-10) } },
		{ t = 1.3, a = {}, e = "s" },
	},
	RemateJungla = { -- junta polen en la palma y se lo sopla: donde cae, brota la flor
		{ t = 0.16, a = { RightWrist = g(-50), RightShoulder = g(-16, 0, 26), LeftShoulder = g(40, 0, -44), LeftElbow = g(70), Waist = g(-8, 30), Neck = g(-6, -20), Root = flota(-0.4, 0, 12), RightHip = g(-10), RightKnee = g(-20), LeftHip = g(24), LeftKnee = g(-40) } },
		{ t = 0.36, e = "s", a = { RightWrist = g(-50), RightShoulder = g(-30, 0, 34), LeftShoulder = g(76, 0, 34), LeftElbow = g(104), Waist = g(14, 8), Neck = g(14, -4), Root = flota(0.3, 6), RightHip = g(-14), RightKnee = g(-14), LeftHip = g(14), LeftKnee = g(-30) } },
		{ t = 0.5, e = "a", a = { RightWrist = g(-50), RightShoulder = g(-44, 0, 44), LeftShoulder = g(88, 0, 26), LeftElbow = g(62), Waist = g(-34, -14), Neck = g(18, 10), Root = flota(-0.5, -6, -6), LeftHip = g(56), LeftKnee = g(-58), RightHip = g(-34), RightKnee = g(-14) } },
		{ t = 1, e = "s", a = { RightWrist = g(-50), RightShoulder = g(-40, 0, 42), LeftShoulder = g(90, 0, 4), LeftElbow = g(20), Waist = g(-28, -20), Neck = g(16, 14), Root = flota(-0.45, -4, -8), LeftHip = g(52), LeftKnee = g(-54), RightHip = g(-30), RightKnee = g(-14) } },
		{ t = 1.35, a = {}, e = "s" },
	},
	RemateCadenas = { -- le da la espalda al vencido, se echa la cadena al hombro y jala: allá atrás se cierra el candado
		{ t = 0.15, a = { Root = flota(-0.3, 0, -95), RightShoulder = g(84, 0, -28), RightElbow = g(40), RightWrist = g(-60), LeftShoulder = g(84, 0, 26), LeftElbow = g(36), Waist = g(-6, -20), Neck = g(0, 20), RightHip = g(20), RightKnee = g(-40), LeftHip = g(10), LeftKnee = g(-30) } },
		{ t = 0.31, e = "s", a = { Root = flota(-0.5, 0, -178) * g(4), RightShoulder = g(142, 0, 6), RightElbow = g(118), RightWrist = g(-70), LeftShoulder = g(118, 0, 52), LeftElbow = g(104), Waist = g(10, -16), Neck = g(6), RightHip = g(-26), RightKnee = g(-30), LeftHip = g(44), LeftKnee = g(-54) } },
		{ t = 0.46, e = "a", a = { Root = flota(-0.85, 0, -178) * g(-10), RightShoulder = g(88, 0, -12), RightElbow = g(112), RightWrist = g(-70), LeftShoulder = g(80, 0, 44), LeftElbow = g(110), Waist = g(-44, 14), Neck = g(20), LeftHip = g(78), LeftKnee = g(-78), RightHip = g(-44), RightKnee = g(-14) } },
		{ t = 0.98, e = "s", a = { Root = flota(-0.8, 0, -178) * g(-8), RightShoulder = g(90, 0, -10), RightElbow = g(110), RightWrist = g(-70), LeftShoulder = g(82, 0, 44), LeftElbow = g(108), Waist = g(-38, 12), Neck = g(22), LeftHip = g(74), LeftKnee = g(-74), RightHip = g(-40), RightKnee = g(-16) } },
		{ t = 1.2, a = { Root = flota(-0.3, 0, -90), RightShoulder = g(40, 0, 10), RightElbow = g(60), RightWrist = g(-60), LeftShoulder = g(30, 0, 6), LeftElbow = g(50), Waist = g(-8), LeftHip = g(26), LeftKnee = g(-34), RightHip = g(4), RightKnee = g(-24) } },
		{ t = 1.45, a = {}, e = "s" },
	},
	RemateTridente = { -- lo hace girar sobre la cabeza, lo avienta al cielo de espaldas y abre los brazos hacia abajo cuando cae el gigante
		{ t = 0.12, a = { RightShoulder = g(150, 0, 40), RightElbow = g(40), RightWrist = g(-20), LeftShoulder = g(120, 0, 20), LeftElbow = g(70), Waist = g(8, -30), Neck = g(10, 20), Root = flota(0.4, 0, -40), RightHip = g(12), RightKnee = g(-34), LeftHip = g(18), LeftKnee = g(-40) } },
		{ t = 0.3, e = "a", a = { RightShoulder = g(176, 0, 26), RightElbow = g(10), RightWrist = g(-80), LeftShoulder = g(60, 0, -40), LeftElbow = g(50), Waist = g(18, 26), Neck = g(26), Root = flota(1.6, 8, 30), RightHip = g(-14), RightKnee = g(-30), LeftHip = g(30), LeftKnee = g(-70) } },
		{ t = 0.44, e = "s", a = { RightShoulder = g(150, 0, 50), RightElbow = g(20), RightWrist = g(-60), LeftShoulder = g(90, 0, -60), LeftElbow = g(40), Waist = g(14, 10), Neck = g(24), Root = flota(1.2, 6, 10), RightHip = g(-6), RightKnee = g(-34), LeftHip = g(26), LeftKnee = g(-62) } },
		{ t = 0.56, e = "a", a = { RightShoulder = g(-46, 0, 58), RightElbow = g(12), RightWrist = g(-85), LeftShoulder = g(-46, 0, -58), LeftElbow = g(12), Waist = g(-40), Neck = g(34), Root = flota(-1), LeftHip = g(84), LeftKnee = g(-104), RightHip = g(-14), RightKnee = g(-74) } },
		{ t = 1, e = "s", a = { RightShoulder = g(-40, 0, 54), RightElbow = g(14), RightWrist = g(-80), LeftShoulder = g(-40, 0, -54), LeftElbow = g(14), Waist = g(-34), Neck = g(30), Root = flota(-0.95), LeftHip = g(80), LeftKnee = g(-100), RightHip = g(-12), RightKnee = g(-72) } },
		{ t = 1.4, a = {}, e = "s" },
	},
	RemateSerpiente = { -- hace la boca de la serpiente con los brazos, uno arriba y otro abajo, y la cierra de un aplauso
		{ t = 0.12, a = { Root = flota(-0.6, 0, -10), Waist = g(-12, -14), Neck = g(6, 10), RightShoulder = g(150, 0, 22), RightElbow = g(30), RightWrist = g(-50), LeftShoulder = g(-8, 0, -14), LeftElbow = g(26), RightHip = g(10), RightKnee = g(-50), LeftHip = g(40), LeftKnee = g(-56) } },
		{ t = 0.34, e = "s", a = { Root = flota(1.1, 10, -6), Waist = g(22, -10), Neck = g(-6, 8), RightShoulder = g(176, 0, 12), RightElbow = g(6), RightWrist = g(-70), LeftShoulder = g(-20, 0, -10), LeftElbow = g(6), RightHip = g(-16), RightKnee = g(-34), LeftHip = g(58), LeftKnee = g(-84) } },
		{ t = 0.5, e = "a", a = { Root = flota(-0.9, -14, 4), Waist = g(-32, 4), Neck = g(18), RightShoulder = g(86, 0, -12), RightElbow = g(4), RightWrist = g(-76), LeftShoulder = g(84, 0, 16), LeftElbow = g(4), LeftHip = g(82), LeftKnee = g(-84), RightHip = g(-46), RightKnee = g(-14) } },
		{ t = 0.86, a = { Root = flota(-0.85, -12, 4), Waist = g(-28, 4), Neck = g(16), RightShoulder = g(82, 0, -10), RightElbow = g(8), RightWrist = g(-76), LeftShoulder = g(80, 0, 16), LeftElbow = g(8), LeftHip = g(78), LeftKnee = g(-80), RightHip = g(-42), RightKnee = g(-16) } },
		{ t = 1.24, a = {}, e = "s" },
	},
	RemateTiempo = { -- voltea de golpe un reloj de arena más grande que él: se acabó su tiempo
		{ t = 0.2, a = { RightWrist = g(-30), RightShoulder = g(166, 0, -30), RightElbow = g(58), LeftShoulder = g(22, 0, 40), LeftElbow = g(78), Waist = g(6, -26), Neck = g(10, 18), Root = flota(-0.5, 0, -14), RightHip = g(30), RightKnee = g(-50), LeftHip = g(14), LeftKnee = g(-40) } },
		{ t = 0.42, e = "s", a = { RightWrist = g(-30), RightShoulder = g(174, 0, -30), RightElbow = g(64), LeftShoulder = g(16, 0, 44), LeftElbow = g(84), Waist = g(10, -32), Neck = g(14, 22), Root = flota(-0.7, 0, -20), RightHip = g(36), RightKnee = g(-60), LeftHip = g(16), LeftKnee = g(-48) } },
		{ t = 0.58, e = "a", a = { RightWrist = g(-30), RightShoulder = g(20, 0, -42), RightElbow = g(76), LeftShoulder = g(170, 0, 30), LeftElbow = g(58), Waist = g(4, 34), Neck = g(16, -22), Root = flota(1.6, 0, 18), RightHip = g(-12), RightKnee = g(-32), LeftHip = g(24), LeftKnee = g(-62) } },
		{ t = 1.05, e = "s", a = { RightWrist = g(-30), RightShoulder = g(24, 0, -38), RightElbow = g(72), LeftShoulder = g(164, 0, 28), LeftElbow = g(56), Waist = g(6, 28), Neck = g(16, -18), Root = flota(1.3, 0, 14), RightHip = g(-10), RightKnee = g(-36), LeftHip = g(20), LeftKnee = g(-56) } },
		{ t = 1.45, a = {}, e = "s" },
	},

	-- ===== Muertes (se quedan en el último cuadro) =====
	MuerteCorte = { -- se queda inmóvil un instante, cae de rodillas y luego de frente
		{ t = 0.1, a = { Waist = g(14, 24), Neck = g(18), RightShoulder = g(30, 0, 50), LeftShoulder = g(60, 0, 30), LeftElbow = g(60) } },
		{ t = 0.5, e = "s", a = { Waist = g(10, 20), Neck = g(10), RightShoulder = g(20, 0, 30), LeftShoulder = g(64, 0, 34), LeftElbow = g(80) } },
		{ t = 0.75, e = "a", a = { Root = flota(-1.1, -4), Waist = g(-14), Neck = g(-20), RightShoulder = g(5, 0, 16), LeftShoulder = g(5, 0, -16), RightHip = g(6), LeftHip = g(6), RightKnee = g(-96), LeftKnee = g(-96) } },
		{ t = 1.05, e = "s", a = { Root = flota(-1.1, -6), Waist = g(-18), Neck = g(-26), RightShoulder = g(5, 0, 14), LeftShoulder = g(5, 0, -14), RightHip = g(8), LeftHip = g(8), RightKnee = g(-96), LeftKnee = g(-96) } },
		{ t = 1.4, e = "a", a = { Root = flota(-1.55, -88), Waist = g(-4), Neck = g(10, 40), RightShoulder = g(150, 0, 30), LeftShoulder = g(30, 0, -30), RightHip = g(0), LeftHip = g(-6), RightKnee = g(-14), LeftKnee = g(-6) } },
	},
	MuerteAtras = { -- sale volando de espaldas
		{ t = 0.1, a = { Root = vuela(0.9, 1.5, 26), Waist = g(-30), Neck = g(-20), RightShoulder = g(95, 0, 20), LeftShoulder = g(95, 0, -20), RightHip = g(60), LeftHip = g(50) } },
		{ t = 0.34, e = "l", a = { Root = vuela(1.6, 5.2, 66), Waist = g(-20), Neck = g(10), RightShoulder = g(120, 0, 40), LeftShoulder = g(120, 0, -40), RightHip = g(45), LeftHip = g(20), RightKnee = g(-30) } },
		{ t = 0.52, e = "a", a = { Root = vuela(-1.55, 8, 90), Waist = g(4), Neck = g(10), RightShoulder = g(40, 0, 78), LeftShoulder = g(60, 0, -84), RightHip = g(30), RightKnee = g(-50), LeftHip = g(4) } },
		{ t = 0.64, a = { Root = vuela(-1.1, 8.9, 84), Waist = g(-8), Neck = g(-8), RightShoulder = g(50, 0, 70), LeftShoulder = g(66, 0, -76), RightHip = g(40), RightKnee = g(-60), LeftHip = g(10) } },
		{ t = 0.78, e = "a", a = { Root = vuela(-1.55, 9.4, 90), Neck = g(6, 24), RightShoulder = g(30, 0, 84), LeftShoulder = g(50, 0, -90), RightHip = g(14), RightKnee = g(-26), LeftHip = g(2) } },
	},
	MuertePiedra = { -- se cubre mientras se vuelve piedra
		{ t = 0.35, e = "s", a = { Waist = g(-12, 24), Neck = g(-10, -14), RightShoulder = g(112, 0, -22), RightElbow = g(82), LeftShoulder = g(126, 0, 18), LeftElbow = g(70), Root = flota(-0.4), RightHip = g(30), RightKnee = g(-52), LeftHip = g(6), LeftKnee = g(-36) } },
	},
	MuerteFuego = { -- de rodillas, mirando al cielo mientras se vuelve ceniza
		{ t = 0.2, a = { Waist = g(-20, 14), Neck = g(-18), RightShoulder = g(60, 0, -20), LeftShoulder = g(60, 0, 20), RightElbow = g(70), LeftElbow = g(70) } },
		{ t = 0.7, e = "a", a = { Root = flota(-1.1, 4), Waist = g(-8), Neck = g(0), RightShoulder = g(12, 0, 30), LeftShoulder = g(12, 0, -30), RightHip = g(6), LeftHip = g(6), RightKnee = g(-96), LeftKnee = g(-96) } },
		{ t = 1.3, e = "s", a = { Root = flota(-1.1, 10), Waist = g(20), Neck = g(32), RightShoulder = g(4, 0, 46), LeftShoulder = g(4, 0, -46), RightHip = g(14), LeftHip = g(14), RightKnee = g(-100), LeftKnee = g(-100) } },
	},
	MuerteHielo = {
		{ t = 0.14, a = { Waist = g(12, -18), Neck = g(14), RightShoulder = g(82, 0, 40), RightElbow = g(60), LeftShoulder = g(130, 0, -16), LeftElbow = g(44), RightHip = g(24), RightKnee = g(-30), LeftHip = g(-18) } },
	},
	MuerteRayo = { -- se sacude y cae de espaldas
		{ t = 0.07, a = { Waist = g(26), Neck = g(30), RightShoulder = g(20, 0, 70), LeftShoulder = g(20, 0, -70), Root = flota(0.6) } },
		{ t = 0.17, a = { Waist = g(10, 16), Neck = g(6, -20), RightShoulder = g(40, 0, 50), LeftShoulder = g(10, 0, -84), Root = flota(0.9), RightKnee = g(-40) } },
		{ t = 0.27, a = { Waist = g(28, -14), Neck = g(34, 16), RightShoulder = g(10, 0, 86), LeftShoulder = g(44, 0, -54), Root = flota(0.7), LeftKnee = g(-40) } },
		{ t = 0.37, a = { Waist = g(12, 12), Neck = g(8, -16), RightShoulder = g(44, 0, 56), LeftShoulder = g(16, 0, -80), Root = flota(1), RightKnee = g(-30) } },
		{ t = 0.48, a = { Waist = g(28), Neck = g(34), RightShoulder = g(16, 0, 80), LeftShoulder = g(16, 0, -80), Root = flota(0.8) } },
		{ t = 0.85, e = "a", a = { Root = flota(-1.55, 90), Neck = g(6, -24), RightShoulder = g(30, 0, 84), LeftShoulder = g(20, 0, -70), RightHip = g(10), RightKnee = g(-20) } },
	},
	MuerteSombra = { -- la oscuridad lo jala hacia abajo; estira la mano
		{ t = 0.3, a = { Root = flota(-0.3), Waist = g(8, 14), Neck = g(26), RightShoulder = g(172, 0, 12), LeftShoulder = g(70, 0, -46), RightKnee = g(-16), LeftKnee = g(-30), LeftHip = g(20) } },
		{ t = 1, e = "s", a = { Root = flota(-2.6, 0, 12), Waist = g(12, 6), Neck = g(32), RightShoulder = g(182, 0, 6), LeftShoulder = g(90, 0, -56), RightKnee = g(-20), LeftKnee = g(-36), LeftHip = g(24) } },
		{ t = 1.6, e = "a", a = { Root = flota(-7.4, 0, 20), Waist = g(14), Neck = g(34), RightShoulder = g(186, 0, 2), LeftShoulder = g(96, 0, -60), RightKnee = g(-20), LeftKnee = g(-36), LeftHip = g(24) } },
	},
	MuerteLuz = { -- se eleva en paz
		{ t = 0.5, e = "s", a = { Root = flota(0.8), Waist = g(14), Neck = g(24), RightShoulder = g(24, 0, 58), LeftShoulder = g(24, 0, -58), RightHip = g(-6), LeftHip = g(4), LeftKnee = g(-14) } },
		{ t = 1.4, e = "s", a = { Root = flota(4), Waist = g(20), Neck = g(34), RightShoulder = g(36, 0, 80), LeftShoulder = g(36, 0, -80), RightHip = g(-10), LeftHip = g(2), LeftKnee = g(-22) } },
		{ t = 2.5, e = "l", a = { Root = flota(9), Waist = g(22), Neck = g(36), RightShoulder = g(40, 0, 86), LeftShoulder = g(40, 0, -86), RightHip = g(-12), LeftHip = g(0), LeftKnee = g(-24) } },
	},
	MuerteAgua = { -- una burbuja lo levanta: manotea, se va soltando y queda flotando
		{ t = 0.22, a = { Root = flota(1, 6), Waist = g(-20), Neck = g(-8), RightShoulder = g(96, 0, 26), RightElbow = g(66), LeftShoulder = g(70, 0, -34), LeftElbow = g(80), RightHip = g(54), RightKnee = g(-72), LeftHip = g(24), LeftKnee = g(-64) } },
		{ t = 0.5, e = "s", a = { Root = flota(2.8, -8, 20), Waist = g(-10, 10), Neck = g(6), RightShoulder = g(64, 0, 40), RightElbow = g(80), LeftShoulder = g(104, 0, -30), LeftElbow = g(56), RightHip = g(26), RightKnee = g(-60), LeftHip = g(52), LeftKnee = g(-76) } },
		{ t = 1.1, e = "s", a = { Root = flota(4.8, 10, 52), Waist = g(4, -6), Neck = g(18), RightShoulder = g(84, 0, 60), RightElbow = g(24), LeftShoulder = g(76, 0, -64), LeftElbow = g(28), RightHip = g(26), RightKnee = g(-46), LeftHip = g(12), LeftKnee = g(-52) } },
		{ t = 1.7, e = "s", a = { Root = flota(5.6, 18, 84), Waist = g(12), Neck = g(26), RightShoulder = g(92, 0, 70), RightElbow = g(16), LeftShoulder = g(88, 0, -74), LeftElbow = g(18), RightHip = g(16), RightKnee = g(-34), LeftHip = g(6), LeftKnee = g(-40) } },
	},
	MuerteFlores = { -- las raíces le sujetan los pies, busca zafarse y se encoge cuando la flor se cierra
		{ t = 0.12, a = { Waist = g(-16, 18), Neck = g(-20), RightShoulder = g(52, 0, 40), RightElbow = g(30), LeftShoulder = g(40, 0, -50), LeftElbow = g(40), Root = flota(-0.3), RightHip = g(18), RightKnee = g(-34), LeftHip = g(-6), LeftKnee = g(-20) } },
		{ t = 0.3, a = { Waist = g(12, -16), Neck = g(24, 10), RightShoulder = g(92, 0, 48), RightElbow = g(20), LeftShoulder = g(96, 0, -44), LeftElbow = g(28), Root = flota(-0.2), RightHip = g(6), RightKnee = g(-22), LeftHip = g(10), LeftKnee = g(-30) } },
		{ t = 0.5, e = "s", a = { Waist = g(-30), Neck = g(-22), RightShoulder = g(72, 0, -30), RightElbow = g(96), LeftShoulder = g(72, 0, 30), LeftElbow = g(96), Root = flota(-0.8), RightHip = g(52), RightKnee = g(-86), LeftHip = g(52), LeftKnee = g(-86) } },
	},
	MuerteCosmos = { -- hecho bolita, girando hacia el agujero
		{ t = 0.25, a = { Root = flota(1.4, 0, 90), Waist = g(-36), Neck = g(-30), RightShoulder = g(76, 0, -14), LeftShoulder = g(76, 0, 14), RightElbow = g(80), LeftElbow = g(80), RightHip = g(96), LeftHip = g(96), RightKnee = g(-112), LeftKnee = g(-112) } },
		{ t = 0.6, e = "l", a = { Root = flota(3, 20, 250), Waist = g(-38), Neck = g(-30), RightShoulder = g(76, 0, -14), LeftShoulder = g(76, 0, 14), RightElbow = g(84), LeftElbow = g(84), RightHip = g(98), LeftHip = g(98), RightKnee = g(-114), LeftKnee = g(-114) } },
		{ t = 0.85, e = "l", a = { Root = flota(4.1, 40, 415), Waist = g(-38), Neck = g(-30), RightShoulder = g(76, 0, -14), LeftShoulder = g(76, 0, 14), RightElbow = g(84), LeftElbow = g(84), RightHip = g(98), LeftHip = g(98), RightKnee = g(-114), LeftKnee = g(-114) } },
		{ t = 1.05, e = "l", a = { Root = flota(4.8, 60, 580), Waist = g(-38), Neck = g(-30), RightShoulder = g(76, 0, -14), LeftShoulder = g(76, 0, 14), RightElbow = g(84), LeftElbow = g(84), RightHip = g(98), LeftHip = g(98), RightKnee = g(-114), LeftKnee = g(-114) } },
		{ t = 1.3, e = "l", a = { Root = flota(5, 80, 750), Waist = g(-38), Neck = g(-30), RightShoulder = g(76, 0, -14), LeftShoulder = g(76, 0, 14), RightElbow = g(84), LeftElbow = g(84), RightHip = g(98), LeftHip = g(98), RightKnee = g(-114), LeftKnee = g(-114) } },
	},
}

-- Momento (en la pose) en que pega: se ajusta para que coincida con el daño de cada ataque.
local GOLPE: { [string]: number } = {
	Tajo = 0.11, TajoInverso = 0.11, TajoBajo = 0.11, TajoAlto = 0.13, ["TajoAlto+"] = 0.18, TajoFuerte = 0.29, ["TajoFuerte+"] = 0.3,
	Giro = 0.14, ["Giro+"] = 0.12, Punzada = 0.13, PunzadaAlta = 0.13, PunzadaGiro = 0.14, PunzadaFuerte = 0.17,
	Mazazo = 0.225, MazazoInverso = 0.2, MazazoGiro = 0.2, MazazoSalto = 0.25,
	GolpeSuelo = 0.3, ["GolpeSuelo+"] = 0.3, Ascendente = 0.2, ["Ascendente+"] = 0.2,
	Puno = 0.13, PunoReves = 0.13, PunoGancho = 0.15, PunoMazo = 0.15,
	Boxeo = 0.1, BoxeoIzq = 0.1, BoxeoGancho = 0.12, BoxeoDoble = 0.14, Rafaga = 0.12, Furia = 0.9, Florecer = 0.25,
	Latigo = 0.12, LatigoReves = 0.12, LatigoAlto = 0.13, LatigoMazo = 0.15, Gancho = 0.2, Boleo = 0.15, Encierra = 0.95, Relojero = 0.3,
	Arpon = 0.13, ArponReves = 0.13, ArponBajo = 0.14, ArponAlto = 0.16, Aventar = 0.2, Estampida = 0.95, Muerde = 0.3, Cabalga = 0.95,
	Daga = 0.09, DagaIzq = 0.09, DagaCruz = 0.1, DagaGiro = 0.12, Danza = 0.12,
	Soltar = 0.1, SoltarReves = 0.1, SoltarGiro = 0.11, ["SoltarGiro+"] = 0.12, SoltarDoble = 0.13,
	Disparar = 0.16, DispararAlto = 0.16, DispararBajo = 0.16, DispararGiro = 0.16, Perforar = 0.32, ["Perforar+"] = 0.32,
	Alzar = 0.6, ["Alzar+"] = 0.6, Explosion = 0.3, ["Explosion+"] = 0.3, Cargar = 0.88, ["Cargar+"] = 0.88, Invocar = 0.78, ["Invocar+"] = 0.78,
}
-- Embestir no lleva instante de golpe (pega todo el camino), pero también es atacar. A quien acaba de recibir uno tampoco se le detiene.
local ATACA: { [string]: boolean } = { Estocada = true, ["Estocada+"] = true, Salto = true, ["Salto+"] = true, Deslizar = true, ["Deslizar+"] = true, Vuelo = true, Remolque = true, Monta = true, Herido = true }
-- Los remates: en qué momento de la pose pega y a los cuántos segundos pega la figura gigante de su reliquia (ver `remate` en
-- Poderes/<Familia>). El segundo es cuando esa figura acaba de salir en el ataque más fuerte y sólo falta el golpe final.
local REMATE: { [string]: { pose: number, real: number, ya: number } } = {
	Espada = { pose = 0.49, real = 0.49, ya = 0.49 }, Lanza = { pose = 0.37, real = 0.37, ya = 0.53 }, Martillo = { pose = 0.34, real = 0.34, ya = 0.16 },
	Alba = { pose = 0.46, real = 0.46, ya = 0.46 }, Arco = { pose = 0.28, real = 0.27, ya = 0.27 }, Guadana = { pose = 0.62, real = 0.62, ya = 0.24 },
	Dragon = { pose = 0.3, real = 0.3, ya = 0.3 }, Fuego = { pose = 0.26, real = 0.26, ya = 0.4 }, Hielo = { pose = 0.99, real = 0.99, ya = 0.99 },
	Rayo = { pose = 0.7, real = 0.7, ya = 0.7 }, Runas = { pose = 0.24, real = 0.24, ya = 0.2 }, Maldicion = { pose = 0.36, real = 0.36, ya = 0.36 },
	Sombra = { pose = 0.72, real = 0.72, ya = 0.72 }, Cosmos = { pose = 0.58, real = 0.58, ya = 0.58 },
	Dagas = { pose = 0.56, real = 0.56, ya = 0.3 }, Marea = { pose = 0.72, real = 0.72, ya = 0.4 },
	Punos = { pose = 0.46, real = 0.46, ya = 0.3 }, Jungla = { pose = 0.5, real = 0.62, ya = 0.4 },
	Cadenas = { pose = 0.46, real = 0.5, ya = 0.4 }, Tiempo = { pose = 0.58, real = 0.62, ya = 0.4 }, Tridente = { pose = 0.55, real = 0.55, ya = 0.4 },
	Serpiente = { pose = 0.5, real = 0.5, ya = 0.4 },
}
-- Golpes seguidos: cada uno con su movimiento, y el cuarto es el remate (ver Config.Combo).
local COMBO: { [string]: { string } } = {
	Tajo = { "Tajo", "TajoInverso", "TajoBajo", "TajoAlto" },
	Punzada = { "Punzada", "PunzadaAlta", "PunzadaGiro", "PunzadaFuerte" },
	Mazazo = { "Mazazo", "MazazoInverso", "MazazoGiro", "MazazoSalto" },
	Puno = { "Puno", "PunoReves", "PunoGancho", "PunoMazo" },
	Daga = { "Daga", "DagaIzq", "DagaCruz", "DagaGiro" },
	Boxeo = { "Boxeo", "BoxeoIzq", "BoxeoGancho", "BoxeoDoble" },
	Latigo = { "Latigo", "LatigoReves", "LatigoAlto", "LatigoMazo" },
	Arpon = { "Arpon", "ArponReves", "ArponBajo", "ArponAlto" },
	Soltar = { "Soltar", "SoltarReves", "SoltarGiro", "SoltarDoble" },
	Disparar = { "Disparar", "DispararAlto", "DispararBajo", "DispararGiro" },
}

-- Postura mientras llevas cada cosa en la mano (se suma a caminar, saltar y estar quieto).
local GUARDIAS: { [string]: { [string]: CFrame } } = {
	Espada = { RightShoulder = g(14, 0, 12), RightElbow = g(40), RightWrist = g(-26), LeftShoulder = g(-6, 0, -8), LeftElbow = g(22), Waist = g(0, -8) },
	Alba = { RightShoulder = g(-14, 0, 16), RightElbow = g(18), RightWrist = g(-52), LeftElbow = g(14), Waist = g(2, -6) },
	Lanza = { RightShoulder = g(20, 0, 14), RightElbow = g(66), LeftElbow = g(14), Waist = g(0, -6) },
	Martillo = { RightShoulder = g(-10, -26, 12), RightElbow = g(36), RightWrist = g(-20), LeftShoulder = g(8, 0, -10), LeftElbow = g(28), Waist = g(-4, -8), Neck = g(3, 6) }, -- bajo y a un lado: al hombro tapaba la pelea
	Guadana = { RightShoulder = g(8, 0, 14), RightElbow = g(80), LeftElbow = g(12), Waist = g(0, -6), Neck = g(-4, 4) },
	Arco = { RightShoulder = g(16, 0, 14), RightElbow = g(32), RightWrist = g(36), LeftElbow = g(20) },
	Dragon = { RightShoulder = g(-26, 0, 20), RightElbow = g(8), RightWrist = g(-60), LeftShoulder = g(16, 0, 6), LeftElbow = g(46), Waist = g(-6, -14), Neck = g(2, 10) },
	Dagas = { RightShoulder = g(10, -52, 26), RightElbow = g(62), RightWrist = g(-40), LeftShoulder = g(10, 52, -26), LeftElbow = g(62), LeftWrist = g(-40), Waist = g(-10, -8), Neck = g(8, 6) }, -- agazapado y con una a cada lado: se ven desde atrás
	Punos = { RightShoulder = g(34, -16, 24), RightElbow = g(92), LeftShoulder = g(44, 16, -22), LeftElbow = g(86), Waist = g(-8, -14), Neck = g(4, 12) }, -- en guardia, separados: de atrás se ven los dos
	Cadenas = { RightShoulder = g(18, -44, 34), RightElbow = g(70), RightWrist = g(-70), LeftShoulder = g(4, 0, -10), LeftElbow = g(24), Waist = g(-2, -10), Neck = g(2, 8) }, -- el brazo abierto: que la cadena cuelgue a un lado, a la vista
	Tridente = { RightShoulder = g(22, -8, 24), RightElbow = g(70), RightWrist = g(-6), LeftShoulder = g(2, 0, -10), LeftElbow = g(26), Waist = g(0, -10), Neck = g(0, 8) }, -- de pie junto a él, con las puntas arriba
	-- Poderes: el arma conjurada en la derecha y la reliquia flotando sobre la palma izquierda.
	Fuego = { RightShoulder = g(-10, 0, 20), RightElbow = g(24), RightWrist = g(-46), LeftShoulder = g(20, 0, -6), LeftElbow = g(72), Waist = g(0, -10), Neck = g(0, 8) },
	Hielo = { RightShoulder = g(18, 0, 16), RightElbow = g(68), LeftShoulder = g(16, 0, -6), LeftElbow = g(74), Waist = g(0, -6) },
	Marea = { RightShoulder = g(6, -36, 26), RightElbow = g(58), RightWrist = g(-16), LeftShoulder = g(30, 0, -10), LeftElbow = g(62), Waist = g(-2, -8), Neck = g(2, 8) },
	Jungla = { RightShoulder = g(4, -30, 24), RightElbow = g(52), RightWrist = g(-20), LeftShoulder = g(28, 0, -12), LeftElbow = g(66), Waist = g(-2, -8), Neck = g(2, 8) },
	Tiempo = { RightShoulder = g(10, -26, 22), RightElbow = g(60), RightWrist = g(-18), LeftShoulder = g(24, 0, -10), LeftElbow = g(72), Waist = g(-2, -10), Neck = g(2, 10) },
	Serpiente = { RightShoulder = g(0, -28, 28), RightElbow = g(46), RightWrist = g(-30), LeftShoulder = g(26, 0, -14), LeftElbow = g(66), Waist = g(0, -10), Neck = g(0, 10) }, -- los brazos abajo: que se vea la que trae en los hombros
	Rayo = { RightShoulder = g(30, 0, 26), RightElbow = g(96), RightWrist = g(-28), LeftShoulder = g(24, 0, -4), LeftElbow = g(68), Waist = g(-4, -16), Neck = g(0, 14) },
	Runas = { RightShoulder = g(26, 0, 14), RightElbow = g(82), LeftShoulder = g(20, 0, -8), LeftElbow = g(70), Waist = g(-6, -12), Neck = g(4, 10) },
	Maldicion = { RightShoulder = g(-16, 0, 18), RightElbow = g(16), RightWrist = g(-54), LeftShoulder = g(22, 0, -4), LeftElbow = g(80), Waist = g(2, -8) },
	Sombra = { RightShoulder = g(12, 0, 30), RightElbow = g(46), RightWrist = g(-70), LeftShoulder = g(12, 0, -20), LeftElbow = g(78), Waist = g(-14, -12), Neck = g(12, 10) },
	Cosmos = { RightShoulder = g(8, 0, 20), RightElbow = g(36), RightWrist = g(-40), LeftShoulder = g(28, 0, -8), LeftElbow = g(66), Waist = g(0, -10), Neck = g(2, 8) },
}

-- Lo pesado y lo largo casi no se mece al correr.
local PESA: { [string]: number } = { Martillo = 0.25, Guadana = 0.5, Lanza = 0.5, Punos = 0.5, Cadenas = 0.6, Tridente = 0.5 }
local CARGA: { [string]: boolean } = { RightShoulder = true, RightElbow = true, RightWrist = true }

local cuerpos: { [Model]: Cuerpo } = {}

-- Las poses están medidas para un avatar normal, con la cadera a 2 del piso: uno alto cae más y uno bajito, menos.
local function estatura(personaje: Model): number
	local h = personaje:FindFirstChildOfClass("Humanoid")
	return if h and h.RigType == Enum.HumanoidRigType.R15 and h.HipHeight > 0.2 then h.HipHeight / 2 else 1
end

-- Busca las 15 articulaciones de un R15. Las piezas pueden llegar tarde (o cambiarse al cargar la ropa): se vuelve a buscar cada medio segundo si falta alguna.
local function buscarJuntas(personaje: Model, c: Cuerpo)
	local sanas = 0
	for _, junta in c.juntas do
		sanas += if junta.Parent then 1 else 0
	end
	if sanas >= 15 then
		return
	end
	table.clear(c.juntas)
	for _, d in personaje:GetDescendants() do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then
			c.juntas[d.Name] = d
		end
	end
end

local function preparar(personaje: Model): Cuerpo
	local viejo = cuerpos[personaje]
	if viejo then
		return viejo
	end
	local c: Cuerpo = {
		juntas = {}, revisar = 0, activa = nil, muerto = false, desde = {}, extra = {}, base = {}, puesto = {},
		guardia = {}, pesa = 1, combo = 1, alto = estatura(personaje),
		giro = {}, sube = Vector3.zero, andar = Fluidez.nuevo(), pelea = -math.huge, lejos = false,
	}
	buscarJuntas(personaje, c)
	cuerpos[personaje] = c
	return c
end

local function empezar(c: Cuerpo, cuadros: { Cuadro }, golpe: number, real: number, fija: boolean, bucle: boolean, freno: number?)
	c.desde = table.clone(c.extra)
	c.activa = {
		cuadros = cuadros, inicio = os.clock(), fija = fija, bucle = bucle, golpe = golpe, real = real, freno = freno or 0,
		total = cuadros[#cuadros].t - golpe + real + (freno or 0),
	}
end

-- Un golpe básico despierto se ve más amplio: salta un poco y abre más los brazos.
local exageradas: { [string]: { Cuadro } } = {}
local function exagerar(pose: string): { Cuadro }
	local lista = exageradas[pose]
	if not lista then
		lista = {}
		local n = #POSES[pose]
		for i, c in POSES[pose] do
			local a = table.clone(c.a)
			if i < n then
				a.Root = CFrame.new(0, 0.55 * math.sin(i / n * math.pi), 0) * (a.Root or NADA)
				a.Waist = (a.Waist or NADA) * (a.Waist and NADA:Lerp(a.Waist, 0.25) or NADA)
			end
			lista[i] = { t = c.t, a = a, e = c.e }
		end
		exageradas[pose] = lista
	end
	return lista
end

-- Con `despierta` usa la versión del rework. `retraso` = segundos hasta el daño: la preparación se ajusta a ese tiempo.
-- `paso`: qué golpe seguido es (1 a 4). `freno`: segundos que se queda clavado al pegar.
function Animaciones.tocar(personaje: Model, pose: string, despierta: boolean?, retraso: number?, paso: number?, freno: number?)
	local c = preparar(personaje)
	if c.muerto or not POSES[pose] then
		return
	end
	local pasos = COMBO[pose]
	if GOLPE[pose] or pasos then
		c.pelea = os.clock()
	end
	if pasos then
		c.combo = math.clamp(paso or 1, 1, #pasos)
		pose = pasos[c.combo]
	end
	local cuadros = POSES[pose]
	if despierta then
		if POSES[pose .. "+"] then
			pose ..= "+"
			cuadros = POSES[pose]
		else
			cuadros = exagerar(pose)
		end
	end
	local golpe = GOLPE[pose]
	if golpe and retraso and retraso > 0 then
		empezar(c, cuadros, golpe, retraso, false, false, freno)
	else
		empezar(c, cuadros, 0, 0, false, false)
	end
	local a = c.activa
	if a then
		a.cede = golpe ~= nil or ATACA[pose]
	end
end

-- Sacar un arma escondida: en alto, menos las que tienen su propia forma de ponerse.
function Animaciones.sacar(personaje: Model, familia: string)
	Animaciones.tocar(personaje, if POSES["Sacar" .. familia] then "Sacar" .. familia else "Sacar")
end

-- Si va corriendo, el remate sólo mueve de la cintura para arriba: las piernas siguen corriendo.
local PIERNAS: { [string]: boolean } = { Root = true, RightHip = true, RightKnee = true, LeftHip = true, LeftKnee = true }
local corriendo: { [string]: { Cuadro } } = {}
local function sinPiernas(pose: string): { Cuadro }
	local lista = corriendo[pose]
	if not lista then
		lista = {}
		for i, c in POSES[pose] do
			local a = {}
			for junta, cf in c.a do
				if not PIERNAS[junta] then
					a[junta] = cf
				end
			end
			lista[i] = { t = c.t, a = a, e = c.e }
		end
		corriendo[pose] = lista
	end
	return lista
end
local function vaCorriendo(raiz: BasePart): boolean
	local va = raiz.AssemblyLinearVelocity
	return va.X * va.X + va.Z * va.Z > 64
end

-- El remate del Rework II sale solo, un instante después del último golpe: el cuerpo hace lo mismo que la figura gigante de su reliquia.
-- `ya`: esa figura acaba de salir (el ataque más fuerte) y sólo falta el golpe final. Si quien ataca ya empezó otra cosa (otro golpe, un
-- brinco, una esquivada), manda lo que pidió.
function Animaciones.remate(personaje: Model, familia: string, ya: boolean?)
	local c, cuando = preparar(personaje), REMATE[familia]
	local a = c.activa
	if c.muerto or not cuando or (a and not (a.cede and os.clock() - a.inicio > 0.3)) then
		return
	end
	local pose = "Remate" .. familia
	c.pelea = os.clock()
	empezar(c, POSES[pose], cuando.pose, if ya then cuando.ya else cuando.real, false, false)
	local suya = c.activa
	if suya then
		suya.alCorrer = sinPiernas(pose)
	end
end

-- Número de golpe dentro del combo (los efectos lo usan para inclinar cada corte igual que el cuerpo).
function Animaciones.paso(personaje: Model?): number
	local c = if personaje then cuerpos[personaje] else nil
	return if c then c.combo else 1
end

-- Se queda repitiendo una pose hasta `soltar`.
function Animaciones.repetir(personaje: Model, pose: string)
	local c = preparar(personaje)
	if not c.muerto then
		empezar(c, POSES[pose], 0, 0, false, true)
	end
end
function Animaciones.soltar(personaje: Model) -- termina una animación que se repite; las demás acaban solas
	local c = cuerpos[personaje]
	if c and not c.muerto and c.activa and c.activa.bucle then
		empezar(c, { { t = 0.25, a = {}, e = "s" } }, 0, 0, false, false)
	end
end

-- La muerte manda sobre todo lo demás y no se quita: el siguiente personaje es otro.
function Animaciones.morir(personaje: Model, pose: string)
	local c = preparar(personaje)
	if c.muerto then
		return
	end
	c.muerto = true
	c.guardia = {}
	for nombre, junta in c.juntas do -- desde la postura en que estaba
		c.extra[nombre] = junta.Transform
	end
	empezar(c, POSES[pose], 0, 0, true, false)
end

-- Qué lleva en la mano (familia, o nil si nada). La animación de sacarla sólo sale si no está haciendo otra cosa.
function Animaciones.guardia(personaje: Model, familia: string?, esPoder: boolean)
	local c = preparar(personaje)
	if c.muerto then
		return
	end
	c.guardia = (if familia then GUARDIAS[familia] else nil) or {}
	c.pesa = (if familia then PESA[familia] else nil) or 1
	if not c.activa then
		if familia then
			empezar(c, POSES[if esPoder then "Convocar" else "Desenvainar"], 0, 0, false, false)
		else
			empezar(c, { { t = 0.25, a = {}, e = "s" } }, 0, 0, false, false)
		end
	end
end

-- Giro de una articulación en el instante t (mezcla entre cuadros). Lo que un cuadro no menciona queda recto;
-- un cuadro vacío es volver a la guardia (`reposo`).
local function muestra(a: Activa, junta: string, t: number, desde: CFrame, reposo: CFrame): CFrame
	local antes, tAntes = desde, 0
	for _, c in a.cuadros do
		local este = c.a[junta] or (if next(c.a) then NADA else reposo)
		if t <= c.t then
			local f = (t - tAntes) / math.max(c.t - tAntes, 0.001)
			local e = c.e
			if e == nil then
				f = 1 - (1 - f) * (1 - f) -- arranca rápido y frena: se siente el golpe
			elseif e == "s" then
				f = f * f * (3 - 2 * f)
			elseif e == "a" then
				f = f * f
			end
			return antes:Lerp(este, f)
		end
		antes, tAntes = este, c.t
	end
	return antes
end

-- En qué parte de la pose va, `antes` segundos por delante del reloj.
local function momento(a: Activa, t: number): number
	if a.bucle then
		return math.min(t, a.total)
	elseif a.real > 0 then -- la preparación se estira o se encoge; después del golpe sigue normal
		return if t < a.real then t * a.golpe / a.real else a.golpe + math.max(0, t - a.real - a.freno)
	end
	return t
end

local GUARDIA_DURA = 2.6 -- segundos que se queda en guardia después de golpear
local function mover(c: Cuerpo, raiz: BasePart?, ahora: number, dt: number, pasos: Fluidez.Pasos)
	local a = c.activa
	local t = 0
	if a then
		t = ahora - a.inicio
		if t >= a.total then
			if a.bucle then
				a.inicio = ahora
				c.desde = a.cuadros[#a.cuadros].a
				t = 0
			elseif not a.fija then
				c.activa = nil
				a = nil
			end
		end
	end
	if a and a.alCorrer and raiz and vaCorriendo(raiz) then
		a.cuadros, a.alCorrer = a.alCorrer, nil
	end
	local suma = if c.muerto or c.lejos or not raiz then nil
		else Fluidez.andar(c.andar, raiz, c.alto, dt, if a then 0.35 else 1, ahora - c.pelea < GUARDIA_DURA)
	local ve = math.min(1, t / 0.06) -- al empezar todavía no se adelanta: si no, arrancaría de un tirón
	for nombre, junta in c.juntas do
		local k = pasos[nombre] or pasos.Root
		local reposo = c.guardia[nombre] or NADA
		local extra = if a then muestra(a, nombre, momento(a, t + k.antes * ve), c.desde[nombre] or NADA, reposo) else reposo
		if not c.lejos then
			local esta, meta = c.extra[nombre] or extra, extra
			extra, c.giro[nombre] = Fluidez.girar(k, esta.Rotation, meta.Rotation, c.giro[nombre] or Vector3.zero)
			if nombre == "Root" then
				local pos, va = Fluidez.mover(k, esta.Position, meta.Position, c.sube)
				c.sube = va
				extra += pos
			end
		end
		c.extra[nombre] = extra
		if nombre == "Root" then
			-- Al caer, los altos bajan más. Al rodar en el aire, a quien tiene piernas cortas se le suma la que le falta: si no, su
			-- cabeza tocaría el piso. Lo que vuela o se hunde no cambia: va a donde se dibujan los efectos.
			local y = extra.Y
			extra += Vector3.new(0, math.clamp(y, -2, 0) * (c.alto - 1) + math.clamp(y, 0, 1) * math.max(0, 2 - 2 * c.alto), 0)
		end
		local va = if suma then suma[nombre] else nil
		if va then
			extra = va * extra
		end
		if c.muerto then
			if junta:IsA("AnimationConstraint") and not (junta.Enabled and junta.IsKinematic) then
				junta.IsKinematic, junta.Enabled = true, true -- al morir, Roblox suelta el cuerpo como un trapo
			end
			junta.Transform = extra
		elseif extra ~= NADA then
			-- Si el motor no refrescó la pose en este cuadro, sigue ahí lo que pusimos: sumar otra vez la deformaría.
			local actual = junta.Transform
			local puesto = c.puesto[nombre]
			local base = if puesto and actual:FuzzyEq(puesto, 1e-4) then c.base[nombre] else actual
			c.base[nombre] = base
			local nuevo = extra * (if c.pesa < 1 and CARGA[nombre] then NADA:Lerp(base, c.pesa) else base)
			c.puesto[nombre] = nuevo
			junta.Transform = nuevo
		else
			c.puesto[nombre] = nil :: any
		end
	end
end

local function animar(personaje: Model, c: Cuerpo, ojo: Vector3, ahora: number, dt: number, pasos: Fluidez.Pasos)
	local raiz = personaje:FindFirstChild("HumanoidRootPart")
	local parte = if raiz and raiz:IsA("BasePart") then raiz else nil
	if ahora >= c.revisar then
		c.revisar = ahora + 0.5
		local lejos = parte ~= nil and (parte.Position - ojo).Magnitude > 140
		if lejos and not c.lejos then
			table.clear(c.giro) -- al volver a acercarse no arranca con el impulso de antes
			c.sube = Vector3.zero
		end
		c.lejos = lejos
		c.alto = estatura(personaje) -- la ropa y las medidas llegan un momento después
		buscarJuntas(personaje, c)
	end
	mover(c, parte, ahora, dt, pasos)
end
function Animaciones.iniciar()
	RunService.PreSimulation:Connect(Gasto.de("cuerpos", function(dt)
		local ahora = os.clock()
		dt = math.clamp(dt, 0.001, 0.1)
		local pasos = Fluidez.pasos(dt)
		local cam = workspace.CurrentCamera
		local ojo = if cam then cam.CFrame.Position else Vector3.zero
		for personaje, c in cuerpos do
			if personaje.Parent then
				Firme.hacer(animar, personaje, c, ojo, ahora, dt, pasos) -- hay cuerpos muy raros: que uno no detenga a los demás
			else
				cuerpos[personaje] = nil
			end
		end
	end))
end

return Animaciones
