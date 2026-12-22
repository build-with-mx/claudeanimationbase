--!strict
-- Animaciones de combate hechas con código: giran las articulaciones encima de la animación normal.
-- Funcionan con los avatares R15 nuevos (AnimationConstraint) y con los viejos (Motor6D).
local RunService = game:GetService("RunService")

local Animaciones = {}

type Cuadro = { t: number, a: { [string]: CFrame } }
type Activa = { cuadros: { Cuadro }, inicio: number, total: number }
type Cuerpo = { juntas: { [string]: any }, animator: Animator?, activa: Activa? }

local function g(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end
local NADA = CFrame.new()
-- Cuerpo entero: se eleva `alto` studs y gira.
local function flota(alto: number, x: number?, y: number?, z: number?): CFrame
	return CFrame.new(0, alto, 0) * g(x or 0, y, z)
end

-- Muñeca: con -85 el arma queda recta con el brazo; con 0 queda perpendicular a él.
-- Hombro: +X levanta el brazo al frente. Cintura: Y gira, -X inclina adelante. Rodilla: -X dobla.
local POSES: { [string]: { Cuadro } } = {
	Tajo = {
		{ t = 0.08, a = { RightShoulder = g(150, 0, 35), Waist = g(5, -35), LeftShoulder = g(-20, 0, -25) } },
		{ t = 0.18, a = { RightWrist = g(-45), RightShoulder = g(35, 0, -35), Waist = g(-15, 45), LeftShoulder = g(-40, 0, -30), RightHip = g(25), LeftHip = g(-20) } },
		{ t = 0.4, a = {} },
	},
	TajoInverso = {
		{ t = 0.08, a = { RightWrist = g(-60), RightShoulder = g(70, 0, -60), Waist = g(-5, 50) } },
		{ t = 0.18, a = { RightWrist = g(-75), RightShoulder = g(85, 0, 75), Waist = g(-8, -45), LeftShoulder = g(-30, 0, -40), LeftHip = g(22), RightHip = g(-18) } },
		{ t = 0.4, a = {} },
	},
	TajoFuerte = {
		{ t = 0.22, a = { RightShoulder = g(190, 0, 25), LeftShoulder = g(150, 0, 15), Waist = g(18, -25), RightKnee = g(-25), LeftKnee = g(-25) } },
		{ t = 0.32, a = { RightWrist = g(-25), RightShoulder = g(20, 0, -20), LeftShoulder = g(20, 0, 20), Waist = g(-38, 20), RightHip = g(45), RightKnee = g(-50), LeftHip = g(-30) } },
		{ t = 0.65, a = {} },
	},
	Giro = {
		{ t = 0.08, a = { RightWrist = g(-80), RightShoulder = g(85, 0, 60), LeftShoulder = g(80, 0, -60), Root = g(0, 60) } },
		{ t = 0.2, a = { RightWrist = g(-85), RightShoulder = g(88, 0, 85), LeftShoulder = g(60, 0, -85), Root = g(0, 180), RightKnee = g(-20) } },
		{ t = 0.32, a = { RightWrist = g(-85), RightShoulder = g(88, 0, 85), LeftShoulder = g(60, 0, -85), Root = g(0, 300), LeftKnee = g(-20) } },
		{ t = 0.42, a = { RightWrist = g(-60), RightShoulder = g(60, 0, 50), LeftShoulder = g(30, 0, -50), Root = g(0, 359.9) } },
		{ t = 0.421, a = { RightWrist = g(-60), RightShoulder = g(60, 0, 50), LeftShoulder = g(30, 0, -50) } },
		{ t = 0.6, a = {} },
	},
	Estocada = {
		{ t = 0.05, a = { RightWrist = g(-90), RightShoulder = g(40, 0, 20), RightElbow = g(80), Waist = g(-10, -40) } },
		{ t = 0.12, a = { RightWrist = g(-60), RightShoulder = g(95, 0, -10), Waist = g(-35, 35), LeftShoulder = g(-60, 0, -30), RightHip = g(65), RightKnee = g(-55), LeftHip = g(-50) } },
		{ t = 0.32, a = { RightWrist = g(-60), RightShoulder = g(95, 0, -10), Waist = g(-35, 35), LeftShoulder = g(-60, 0, -30), RightHip = g(65), RightKnee = g(-55), LeftHip = g(-50) } },
		{ t = 0.55, a = {} },
	},
	Punzada = {
		{ t = 0.1, a = { RightWrist = g(-95), RightShoulder = g(35, 0, 15), RightElbow = g(75), LeftShoulder = g(70, 0, 30), Waist = g(0, -40) } },
		{ t = 0.18, a = { RightWrist = g(-75), RightShoulder = g(92), LeftShoulder = g(75, 0, 40), Waist = g(-15, 30), RightHip = g(35), RightKnee = g(-25), LeftHip = g(-25) } },
		{ t = 0.45, a = {} },
	},
	Salto = {
		{ t = 0.08, a = { RightHip = g(60), RightKnee = g(-90), LeftHip = g(40), LeftKnee = g(-80), RightShoulder = g(170, 0, 15), LeftShoulder = g(160, 0, -10), Waist = g(15) } },
		{ t = 0.26, a = { RightHip = g(30), RightKnee = g(-60), LeftHip = g(-20), LeftKnee = g(-40), RightShoulder = g(180), LeftShoulder = g(170), Waist = g(20) } },
		{ t = 0.36, a = { RightShoulder = g(25), LeftShoulder = g(25), Waist = g(-45), RightHip = g(70), RightKnee = g(-80), LeftHip = g(-10), LeftKnee = g(-40) } },
		{ t = 0.65, a = {} },
	},
	GolpeSuelo = {
		{ t = 0.2, a = { RightShoulder = g(195, 0, 10), LeftShoulder = g(185, 0, -10), Waist = g(25), RightKnee = g(-15), LeftKnee = g(-15) } },
		{ t = 0.29, a = { RightShoulder = g(30, 0, -10), LeftShoulder = g(35, 0, 10), Waist = g(-50), RightHip = g(60), RightKnee = g(-85), LeftHip = g(-5), LeftKnee = g(-50) } },
		{ t = 0.5, a = { RightShoulder = g(30, 0, -10), LeftShoulder = g(35, 0, 10), Waist = g(-45), RightHip = g(55), RightKnee = g(-80), LeftKnee = g(-45) } },
		{ t = 0.75, a = {} },
	},
	Ascendente = {
		{ t = 0.1, a = { RightShoulder = g(-40, 0, 20), Waist = g(-35, -35), RightKnee = g(-50), LeftKnee = g(-50), RightHip = g(40), LeftHip = g(40) } },
		{ t = 0.22, a = { RightWrist = g(-50), RightShoulder = g(185, 0, -10), Waist = g(25, 30), LeftShoulder = g(-30, 0, -40) } },
		{ t = 0.55, a = {} },
	},
	Lanzar = {
		{ t = 0.07, a = { RightShoulder = g(60, 0, 40), RightElbow = g(90), Waist = g(5, -35), LeftShoulder = g(80, 0, 10) } },
		{ t = 0.15, a = { RightShoulder = g(95, 0, -5), Waist = g(-12, 30), LeftShoulder = g(-30, 0, -20), RightHip = g(20), LeftHip = g(-20) } },
		{ t = 0.4, a = {} },
	},
	LanzarInverso = {
		{ t = 0.07, a = { LeftShoulder = g(60, 0, -40), LeftElbow = g(90), Waist = g(5, 35), RightShoulder = g(70, 0, 10) } },
		{ t = 0.15, a = { LeftShoulder = g(95, 0, 5), Waist = g(-12, -30), RightShoulder = g(-30, 0, 20), LeftHip = g(20), RightHip = g(-20) } },
		{ t = 0.4, a = {} },
	},
	Alzar = {
		{ t = 0.18, a = { RightShoulder = g(175, 0, 20), LeftShoulder = g(175, 0, -20), Waist = g(18), Neck = g(25), RightKnee = g(-15), LeftKnee = g(-15) } },
		{ t = 0.5, a = { RightShoulder = g(185, 0, 25), LeftShoulder = g(185, 0, -25), Waist = g(22), Neck = g(28) } },
		{ t = 0.62, a = { RightShoulder = g(60, 0, 10), LeftShoulder = g(60, 0, -10), Waist = g(-28), Neck = g(-10) } },
		{ t = 0.95, a = {} },
	},
	Explosion = {
		{ t = 0.18, a = { RightShoulder = g(70, 0, -45), LeftShoulder = g(70, 0, 45), RightElbow = g(70), LeftElbow = g(70), Waist = g(-35), Neck = g(-25), RightKnee = g(-60), LeftKnee = g(-60), RightHip = g(50), LeftHip = g(50) } },
		{ t = 0.32, a = { RightShoulder = g(30, 0, 105), LeftShoulder = g(30, 0, -105), Waist = g(25), Neck = g(25) } },
		{ t = 0.6, a = { RightShoulder = g(20, 0, 95), LeftShoulder = g(20, 0, -95), Waist = g(18) } },
		{ t = 0.85, a = {} },
	},
	Deslizar = {
		{ t = 0.06, a = { Waist = g(-45, 20), RightShoulder = g(-60, 0, 25), LeftShoulder = g(-60, 0, -25), RightHip = g(70), RightKnee = g(-70), LeftHip = g(-35), LeftKnee = g(-20) } },
		{ t = 0.3, a = { Waist = g(-45, 20), RightShoulder = g(-60, 0, 25), LeftShoulder = g(-60, 0, -25), RightHip = g(70), RightKnee = g(-70), LeftHip = g(-35), LeftKnee = g(-20) } },
		{ t = 0.5, a = {} },
	},
	Esquivar = {
		{ t = 0.08, a = { Root = g(-95), Waist = g(-45), Neck = g(-35), RightHip = g(100), LeftHip = g(100), RightKnee = g(-110), LeftKnee = g(-110), RightShoulder = g(80), LeftShoulder = g(80) } },
		{ t = 0.2, a = { Root = g(-220), Waist = g(-45), Neck = g(-35), RightHip = g(100), LeftHip = g(100), RightKnee = g(-110), LeftKnee = g(-110), RightShoulder = g(80), LeftShoulder = g(80) } },
		{ t = 0.32, a = { Root = g(-359.9), Waist = g(-15), RightHip = g(40), LeftHip = g(40), RightKnee = g(-50), LeftKnee = g(-50) } },
		{ t = 0.321, a = { Waist = g(-15), RightHip = g(40), LeftHip = g(40), RightKnee = g(-50), LeftKnee = g(-50) } },
		{ t = 0.45, a = {} },
	},
	Beber = {
		{ t = 0.18, a = { RightShoulder = g(105, 0, -18), RightElbow = g(95), RightWrist = g(-30), Neck = g(5) } },
		{ t = 0.6, a = { RightShoulder = g(120, 0, -22), RightElbow = g(110), RightWrist = g(-50), Neck = g(28), Waist = g(12), LeftShoulder = g(-15, 0, -15) } },
		{ t = 0.85, a = {} },
	},
	-- ===== Versiones despertadas (reworks): más grandes, con el cuerpo en el aire =====
	["TajoFuerte+"] = {
		{ t = 0.12, a = { Root = flota(2, 0, -130), RightShoulder = g(190, 0, 30), LeftShoulder = g(160, 0, 10), Waist = g(20, -30), RightKnee = g(-70), LeftKnee = g(-40) } },
		{ t = 0.24, a = { Root = flota(3.4, 0, -290), RightShoulder = g(195, 0, 20), LeftShoulder = g(180, 0, 0), Waist = g(25, -20), RightKnee = g(-80), LeftKnee = g(-60) } },
		{ t = 0.33, a = { Root = flota(0.6, 0, -359.9), RightWrist = g(-25), RightShoulder = g(15, 0, -25), LeftShoulder = g(15, 0, 25), Waist = g(-45, 25), RightHip = g(60), RightKnee = g(-70), LeftHip = g(-35) } },
		{ t = 0.331, a = { Root = flota(0.6), RightWrist = g(-25), RightShoulder = g(15, 0, -25), LeftShoulder = g(15, 0, 25), Waist = g(-45, 25), RightHip = g(60), RightKnee = g(-70), LeftHip = g(-35) } },
		{ t = 0.8, a = {} },
	},
	["Giro+"] = {
		{ t = 0.1, a = { RightWrist = g(-85), RightShoulder = g(88, 0, 85), LeftShoulder = g(88, 0, -85), Root = flota(1, 0, 170), RightKnee = g(-60) } },
		{ t = 0.2, a = { RightWrist = g(-85), RightShoulder = g(88, 0, 88), LeftShoulder = g(88, 0, -88), Root = flota(1.8, -12, 340), RightKnee = g(-70), LeftKnee = g(-30) } },
		{ t = 0.32, a = { RightWrist = g(-85), RightShoulder = g(88, 0, 88), LeftShoulder = g(88, 0, -88), Root = flota(1.8, 12, 505), LeftKnee = g(-70), RightKnee = g(-30) } },
		{ t = 0.42, a = { RightWrist = g(-85), RightShoulder = g(88, 0, 80), LeftShoulder = g(70, 0, -80), Root = flota(0.8, 0, 660), RightKnee = g(-50) } },
		{ t = 0.5, a = { RightWrist = g(-60), RightShoulder = g(60, 0, 50), LeftShoulder = g(30, 0, -50), Root = flota(0.1, 0, 719.9), RightHip = g(40), RightKnee = g(-60) } },
		{ t = 0.75, a = {} },
	},
	["Estocada+"] = {
		{ t = 0.05, a = { RightWrist = g(-90), RightShoulder = g(40, 0, 20), RightElbow = g(80), Waist = g(-15, -55) } },
		{ t = 0.12, a = { Root = flota(0.6, -55, 60), RightWrist = g(-80), RightShoulder = g(170, 0, -5), LeftShoulder = g(-30, 0, -12), Waist = g(-5, 25), RightHip = g(-10), LeftHip = g(-25) } },
		{ t = 0.3, a = { Root = flota(0.8, -60, 225), RightWrist = g(-80), RightShoulder = g(175, 0, -5), LeftShoulder = g(-30, 0, -12), LeftHip = g(-20) } },
		{ t = 0.42, a = { RightWrist = g(-60), RightShoulder = g(95, 0, 40), Waist = g(-30, 40), RightHip = g(70), RightKnee = g(-75), LeftHip = g(-40) } },
		{ t = 0.75, a = {} },
	},
	["Salto+"] = {
		{ t = 0.1, a = { Root = flota(2, 120), RightHip = g(80), RightKnee = g(-110), LeftHip = g(80), LeftKnee = g(-110), RightShoulder = g(150), LeftShoulder = g(150) } },
		{ t = 0.22, a = { Root = flota(3.4, 280), RightHip = g(80), RightKnee = g(-110), LeftHip = g(80), LeftKnee = g(-110), RightShoulder = g(180), LeftShoulder = g(180) } },
		{ t = 0.33, a = { Root = flota(-0.6, 359.9), RightShoulder = g(20), LeftShoulder = g(20), Waist = g(-50), RightHip = g(80), RightKnee = g(-95), LeftHip = g(-10), LeftKnee = g(-50) } },
		{ t = 0.331, a = { Root = flota(-0.6), RightShoulder = g(20), LeftShoulder = g(20), Waist = g(-50), RightHip = g(80), RightKnee = g(-95), LeftHip = g(-10), LeftKnee = g(-50) } },
		{ t = 0.55, a = { Root = flota(-0.5), RightShoulder = g(20), LeftShoulder = g(20), Waist = g(-42), RightHip = g(75), RightKnee = g(-90), LeftKnee = g(-45) } },
		{ t = 0.85, a = {} },
	},
	["GolpeSuelo+"] = {
		{ t = 0.2, a = { Root = flota(3.2, 14), RightShoulder = g(200, 0, 12), LeftShoulder = g(200, 0, -12), Waist = g(32), RightHip = g(-20), LeftHip = g(30), RightKnee = g(-80), LeftKnee = g(-90) } },
		{ t = 0.29, a = { Root = flota(-0.7), RightShoulder = g(28, 0, -10), LeftShoulder = g(32, 0, 10), Waist = g(-60), RightHip = g(75), RightKnee = g(-105), LeftHip = g(-15), LeftKnee = g(-75) } },
		{ t = 0.6, a = { Root = flota(-0.7), RightShoulder = g(28, 0, -10), LeftShoulder = g(32, 0, 10), Waist = g(-50), RightHip = g(70), RightKnee = g(-100), LeftHip = g(-10), LeftKnee = g(-70) } },
		{ t = 0.9, a = {} },
	},
	["Ascendente+"] = {
		{ t = 0.1, a = { RightShoulder = g(-50, 0, 20), Waist = g(-45, -45), RightKnee = g(-80), LeftKnee = g(-80), RightHip = g(60), LeftHip = g(60), Root = flota(-0.8) } },
		{ t = 0.24, a = { Root = flota(3.2, 0, 175), RightWrist = g(-50), RightShoulder = g(190, 0, -10), Waist = g(28, 30), LeftShoulder = g(-40, 0, -50), RightKnee = g(-70) } },
		{ t = 0.4, a = { Root = flota(2.4, 0, 345), RightWrist = g(-50), RightShoulder = g(185, 0, 0), Waist = g(18), LeftShoulder = g(-30, 0, -50), RightKnee = g(-50) } },
		{ t = 0.75, a = {} },
	},
	["Lanzar+"] = {
		{ t = 0.1, a = { Root = flota(1.2, 0, -40), RightShoulder = g(70, 0, 60), LeftShoulder = g(70, 0, 10), RightElbow = g(100), LeftElbow = g(80), Waist = g(12, -30), RightKnee = g(-70), LeftKnee = g(-30) } },
		{ t = 0.2, a = { Root = flota(1.6, -12), RightShoulder = g(98, 0, -8), LeftShoulder = g(98, 0, 8), Waist = g(-18), Neck = g(10), RightHip = g(35), RightKnee = g(-75), LeftHip = g(-25) } },
		{ t = 0.4, a = { Root = flota(1.2, -6), RightShoulder = g(95, 0, -4), LeftShoulder = g(95, 0, 4), Waist = g(-10), RightHip = g(25), RightKnee = g(-60) } },
		{ t = 0.7, a = {} },
	},
	["Alzar+"] = {
		{ t = 0.18, a = { Root = flota(2.2, 0, 130), RightShoulder = g(140, 0, 50), LeftShoulder = g(140, 0, -50), Waist = g(20), Neck = g(25), RightKnee = g(-60), LeftKnee = g(-35) } },
		{ t = 0.34, a = { Root = flota(3.4, 0, 285), RightShoulder = g(165, 0, 45), LeftShoulder = g(165, 0, -45), Waist = g(24), Neck = g(30), RightKnee = g(-65), LeftKnee = g(-40) } },
		{ t = 0.5, a = { Root = flota(4, 0, 359.9), RightShoulder = g(180, 0, 35), LeftShoulder = g(180, 0, -35), Waist = g(28), Neck = g(32), RightKnee = g(-70), LeftKnee = g(-40) } },
		{ t = 0.501, a = { Root = flota(4), RightShoulder = g(180, 0, 35), LeftShoulder = g(180, 0, -35), Waist = g(28), Neck = g(32), RightKnee = g(-70), LeftKnee = g(-40) } },
		{ t = 0.62, a = { Root = flota(3), RightShoulder = g(50, 0, 10), LeftShoulder = g(50, 0, -10), Waist = g(-38), Neck = g(-10), RightKnee = g(-60), LeftKnee = g(-60) } },
		{ t = 1.1, a = {} },
	},
	["Explosion+"] = {
		{ t = 0.18, a = { Root = flota(1.6, 0, 170), RightShoulder = g(70, 0, -50), LeftShoulder = g(70, 0, 50), RightElbow = g(90), LeftElbow = g(90), Waist = g(-40), Neck = g(-30), RightHip = g(90), LeftHip = g(90), RightKnee = g(-120), LeftKnee = g(-120) } },
		{ t = 0.25, a = { Root = flota(2.8, 0, 300), RightShoulder = g(50, 0, 30), LeftShoulder = g(50, 0, -30), Waist = g(0) } },
		{ t = 0.32, a = { Root = flota(3.6, 0, 359.9), RightShoulder = g(30, 0, 115), LeftShoulder = g(30, 0, -115), Waist = g(32), Neck = g(32), RightHip = g(-15), LeftHip = g(-15) } },
		{ t = 0.321, a = { Root = flota(3.6), RightShoulder = g(30, 0, 115), LeftShoulder = g(30, 0, -115), Waist = g(32), Neck = g(32), RightHip = g(-15), LeftHip = g(-15) } },
		{ t = 0.75, a = { Root = flota(3), RightShoulder = g(20, 0, 100), LeftShoulder = g(20, 0, -100), Waist = g(22), RightKnee = g(-40) } },
		{ t = 1.1, a = {} },
	},
	["Deslizar+"] = { -- vuela girando como un taladro
		{ t = 0.07, a = { Root = flota(0.6, -60, 60), RightShoulder = g(-20, 0, 18), LeftShoulder = g(-20, 0, -18), Neck = g(45), RightHip = g(-12), LeftHip = g(-12) } },
		{ t = 0.17, a = { Root = flota(0.8, -72, 220), RightShoulder = g(-20, 0, 18), LeftShoulder = g(-20, 0, -18), Neck = g(45), RightHip = g(-12), LeftHip = g(-12) } },
		{ t = 0.28, a = { Root = flota(0.6, -60, 360), RightShoulder = g(-20, 0, 18), LeftShoulder = g(-20, 0, -18), Neck = g(45), RightHip = g(-12), LeftHip = g(-12) } },
		{ t = 0.4, a = { Waist = g(-25, 20), RightShoulder = g(60, 0, 60), LeftShoulder = g(-40, 0, -40), RightHip = g(60), RightKnee = g(-80), LeftHip = g(-35) } },
		{ t = 0.7, a = {} },
	},
	Herido = {
		{ t = 0.05, a = { Waist = g(18, 15), Neck = g(15), RightShoulder = g(20, 0, 25), LeftShoulder = g(20, 0, -25) } },
		{ t = 0.25, a = {} },
	},
}

-- Los golpes básicos alternan de lado para que parezcan un combo.
local COMBO: { [string]: string } = { Tajo = "TajoInverso", Lanzar = "LanzarInverso" }

local cuerpos: { [Model]: Cuerpo } = {}
local ladoPorPersonaje: { [Model]: boolean } = {}

local function preparar(personaje: Model): Cuerpo
	local viejo = cuerpos[personaje]
	if viejo and next(viejo.juntas) then
		return viejo
	end
	local juntas = {}
	for _, d in personaje:GetDescendants() do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then
			juntas[d.Name] = d
		end
	end
	local h = personaje:FindFirstChildOfClass("Humanoid")
	local c: Cuerpo = { juntas = juntas, animator = if h then h:FindFirstChildOfClass("Animator") else nil, activa = nil }
	cuerpos[personaje] = c
	return c
end

-- Con `despierta` usa la versión del rework, si esa pose la tiene.
function Animaciones.tocar(personaje: Model, pose: string, despierta: boolean?)
	local cuadros = (if despierta then POSES[pose .. "+"] else nil) or POSES[pose]
	if not cuadros then
		return
	end
	if COMBO[pose] and not (despierta and POSES[pose .. "+"]) then
		ladoPorPersonaje[personaje] = not ladoPorPersonaje[personaje]
		if not ladoPorPersonaje[personaje] then
			cuadros = POSES[COMBO[pose]]
		end
	end
	preparar(personaje).activa = { cuadros = cuadros, inicio = os.clock(), total = cuadros[#cuadros].t }
end

-- Ángulo de una articulación en el instante t (mezcla suave entre cuadros).
local function muestra(a: Activa, junta: string, t: number): CFrame
	local antes, tAntes = NADA, 0
	for _, c in a.cuadros do
		local este = c.a[junta] or NADA
		if t <= c.t then
			local f = (t - tAntes) / math.max(c.t - tAntes, 0.001)
			f = 1 - (1 - f) * (1 - f) -- arranca rápido y frena: se siente el golpe
			return antes:Lerp(este, f)
		end
		antes, tAntes = este, c.t
	end
	return NADA
end

function Animaciones.iniciar()
	RunService.PreSimulation:Connect(function()
		local ahora = os.clock()
		for personaje, c in cuerpos do
			if not personaje.Parent then
				cuerpos[personaje] = nil
				ladoPorPersonaje[personaje] = nil
				continue
			end
			local a = c.activa
			if not a then
				continue
			end
			local t = ahora - a.inicio
			if t >= a.total then
				c.activa = nil
				continue
			end
			local animator = c.animator
			if animator and animator.EvaluationThrottled then
				continue -- en este cuadro el motor no refrescó la pose: sumar otra vez la deformaría
			end
			for nombre, junta in c.juntas do
				local extra = muestra(a, nombre, t)
				if extra ~= NADA then
					junta.Transform = extra * junta.Transform
				end
			end
		end
	end)
end

return Animaciones
