--!strict
-- Guardián de Piedra. De pie enseña lo básico (quítate del cuadro, salta la onda, hazte a un lado); con el ojo abierto lo
-- mezcla todo y agrega el rayo que persigue, la lluvia de bloques y el estallido en ocho direcciones.
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)

type Enemigo = Tacticas.Enemigo
local anunciar, luego, plano = Tacticas.anunciar, Tacticas.luego, Tacticas.plano

-- Un puño flota sobre alguien, se detiene (ahí avisa) y cae: cuadro, y después una onda corta.
local SIGUE, CAE = 0.62, 0.58
local function puno(m: Enemigo, mano: string)
	local _, pos = Tacticas.buscar(m)
	if not pos then
		return
	end
	local grande = mano == "A"
	local medio = if grande then 10 else 8
	m.mira = Tacticas.haciaJugador(m, pos)
	Tacticas.apuntar(m, pos, mano)
	anunciar(m, "puno", SIGUE + CAE, { mano = mano })
	Tacticas.seguir(m, pos, SIGUE, function(lugar)
		Tacticas.cuadroAvisado(m, lugar, medio, CAE, m.info.dano * (if grande then 1.2 else 1), "empujar")
		luego(m, CAE, function()
			Tacticas.ondaCuadrada(m, lugar, medio, if grande then 34 else 22, 34, m.info.dano * 0.6)
		end)
	end, mano)
end
local ENTRE = SIGUE + CAE - 0.42 -- la otra mano sale antes de que caiga la primera
local PAUSA = 0.57 -- antes del más fuerte espera a tener las dos libres: quien se quita por costumbre, cae
local function punos(m: Enemigo, ahora: number, manos: { string }, descanso: number)
	local cuando = 0
	for _, mano in manos do
		cuando += if mano == "A" then PAUSA else 0
		luego(m, cuando, function()
			puno(m, mano)
		end)
		cuando += ENTRE
	end
	m.ocupado = ahora + cuando + 0.42 + descanso
end

-- Tres martillazos con los dos puños en el mismo lugar, cada uno con su onda: a saltar al ritmo.
local DURO, RITMO = 1.05, 0.6
local function martillo(m: Enemigo, pos: Vector3, ahora: number)
	m.mira = Tacticas.haciaJugador(m, pos)
	local lugar = plano(m.pos + m.mira * 15.5)
	anunciar(m, "golpe", DURO, { entre = RITMO })
	Tacticas.cuadroAvisado(m, lugar, 14, DURO, m.info.dano * 1.2, "empujar")
	for i = 0, 2 do
		luego(m, DURO + i * RITMO, function()
			Tacticas.ondaCuadrada(m, lugar, if i == 0 then 14 else 9, 58, 34, m.info.dano * 0.6)
		end)
	end
	m.ocupado = ahora + DURO + RITMO * 2 + 1.1 -- se queda agachado: momento de atacar
end

local function runas(m: Enemigo, ahora: number, vueltas: number)
	anunciar(m, "orbes", 0.8)
	m.ocupado = ahora + 1.5 + (vueltas - 1) * 0.45
	for v = 0, vueltas - 1 do
		luego(m, 0.8 + v * 0.45, function()
			Tacticas.anilloOrbes(m, if vueltas > 1 then 12 else 10, 32, "TURQUESA")
		end)
	end
end

local RAYO = 2.6
local function rayo(m: Enemigo, pos: Vector3, ahora: number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	anunciar(m, "rayo", 1.1, { dura = RAYO })
	local lejos = math.clamp(plano(pos - m.pos).Magnitude - 14, 13, 40) -- nace antes de llegar a ti
	local lado = if Tacticas.azar:NextNumber() < 0.5 then 1 else -1
	local desde = plano(m.pos) + CFrame.Angles(0, math.rad(24 * lado), 0):VectorToWorldSpace(dir) * lejos
	Tacticas.apuntar(m, desde)
	luego(m, 1.1, function()
		Tacticas.rayoQuePersigue(m, desde, RAYO, 3.6, m.info.dano * 0.45)
	end)
	m.ocupado = ahora + 1.1 + RAYO + 1
end

-- Bloques del techo: uno sobre cada quien y otros por la arena, en tres tandas.
local function lluvia(m: Enemigo, ahora: number)
	anunciar(m, "alzar", 1.2)
	for v = 0, 2 do
		luego(m, 0.7 + v * 0.55, function()
			for b in Combate.entidades do
				local j = b.jugador
				local p = if j then Tacticas.valido(m, j) else nil
				if p then
					Tacticas.cuadroAvisado(m, plano(p), 7, 1.05, m.info.dano, "elevar", { cae = true, color = "NUCLEO" })
				end
			end
			for _ = 1, 3 do
				local a, d = Tacticas.azar:NextNumber() * math.pi * 2, Tacticas.azar:NextNumber(14, 62)
				Tacticas.cuadroAvisado(m, plano(m.casa) + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), 7, 1.05, m.info.dano, "elevar", { cae = true, color = "NUCLEO" })
			end
		end)
	end
	m.ocupado = ahora + 3.1
end

-- Sus trozos salen en ocho líneas y vuelven por donde se fueron: los huecos son los mismos.
local VUELVE = 1.1
local function estallido(m: Enemigo, pos: Vector3, ahora: number)
	m.mira = Tacticas.haciaJugador(m, pos)
	anunciar(m, "estallido", 1, { vuelve = VUELVE })
	local base = CFrame.lookAt(Vector3.zero, m.mira)
	local centro = plano(m.pos)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local dir = base:VectorToWorldSpace(Vector3.new(math.sin(a), 0, -math.cos(a)))
		Combate.efecto("avisoLinea", centro, { pos = centro, dir = dir, largo = 42, ancho = 7.5, dur = 1 })
	end
	local function toca(p: Vector3): boolean
		local r = base:VectorToObjectSpace(plano(p) - centro)
		local d = r.Magnitude
		if d > 43 then
			return false
		end
		local a = math.atan2(r.X, -r.Z) / (math.pi / 4)
		return d < 6 or math.abs(a - math.round(a)) * (math.pi / 4) * d < 3.6
	end
	luego(m, 1.05, function()
		Tacticas.pegar(m, toca, m.info.dano, "empujar", centro)
	end)
	luego(m, 1 + VUELVE - 0.08, function()
		Tacticas.pegar(m, toca, m.info.dano * 0.7, nil, centro)
	end)
	m.ocupado = ahora + 1 + VUELVE + 0.9
end

local DE_RODILLAS = 1.7
local Plan: Tacticas.Plan = {
	alerta = function(m, ahora)
		local _, pos = Tacticas.buscar(m)
		if pos then
			m.mira = Tacticas.haciaJugador(m, pos)
		end
		anunciar(m, "alerta", 0.6)
		m.ocupado = ahora + 1.7
	end,
	calma = {
		function(m, _, ahora)
			punos(m, ahora, { "D", "I" }, 0.5)
		end,
		function(m, pos, ahora) -- rueda: hazte a un lado
			Tacticas.embestir(m, pos, ahora, 1.5)
		end,
		function(m, _, ahora)
			runas(m, ahora, 1)
		end,
		martillo,
	},
	furia = {
		function(m, _, ahora)
			punos(m, ahora, { "D", "I", "A" }, 0.4)
		end,
		rayo,
		function(m, _, ahora)
			lluvia(m, ahora)
		end,
		function(m, pos, ahora)
			Tacticas.embestir(m, pos, ahora, 1.2)
		end,
		estallido,
		function(m, _, ahora)
			runas(m, ahora, 2)
		end,
		martillo,
	},
	cambio = function(m, ahora)
		anunciar(m, "fase", DE_RODILLAS)
		m.ocupado = ahora + DE_RODILLAS + 1.7
		m.entidad.invulnerable = ahora + DE_RODILLAS + 0.6
		luego(m, DE_RODILLAS, function()
			m.raiz:SetAttribute("Fase", 2)
			Tacticas.ondaCuadrada(m, plano(m.pos), 10, 62, 36, m.info.dano * 0.6)
		end)
	end,
}
return Plan
