--!strict
-- Autómata en Ruinas (provisional): puño de pistón, engranes que ruedan y vapor.
local Tacticas = require(script.Parent.Parent.Tacticas)

type Enemigo = Tacticas.Enemigo
local anunciar, luego, plano = Tacticas.anunciar, Tacticas.luego, Tacticas.plano

local function puno(m: Enemigo, pos: Vector3, ahora: number)
	local lugar = plano(pos)
	m.mira = Tacticas.haciaJugador(m, pos)
	anunciar(m, "puno", 1, { punto = lugar })
	Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = lugar, medio = 7 }, 1, m.info.dano * 1.3, "empujar")
	luego(m, 1, function()
		Tacticas.abrir(m, 1.6)
	end)
	m.ocupado = ahora + 1 + 1.8
end
local function engranes(m: Enemigo, pos: Vector3, ahora: number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	anunciar(m, "vapor", 0.8)
	for k = -1, 1 do
		Tacticas.lineaAvisada(m, CFrame.Angles(0, math.rad(k * 25), 0):VectorToWorldSpace(dir), 60, 3, 0.8, m.info.dano, nil)
	end
	m.ocupado = ahora + 1.8
end
local function cambio(m: Enemigo, ahora: number)
	m.raiz:SetAttribute("Fase", 2)
	anunciar(m, "fase", 2)
	m.entidad.invulnerable = ahora + 2
	m.ocupado = ahora + 2
end

local Plan: Tacticas.Plan = { calma = { puno, engranes }, furia = { puno, engranes, puno }, cambio = cambio }
return Plan
