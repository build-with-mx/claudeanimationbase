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

function Animaciones.tocar(personaje: Model, pose: string)
	local cuadros = POSES[pose]
	if not cuadros then
		return
	end
	if COMBO[pose] then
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
