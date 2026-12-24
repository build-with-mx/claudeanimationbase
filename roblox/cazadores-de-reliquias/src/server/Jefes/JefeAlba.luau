--!strict
-- Alba, la Espada Viviente: cae de punta, gira, llama a las espadas de los vencidos y corta con luz. Cada tanto cierra el ojo:
-- ahí no le entra nada, y si le pegas te lo devuelve.
local Tacticas = require(script.Parent.Parent.Tacticas)

type Enemigo = Tacticas.Enemigo
local anunciar, luego, plano = Tacticas.anunciar, Tacticas.luego, Tacticas.plano
local TONO = "ALBA"

local function picada(m: Enemigo, pos: Vector3, ahora: number)
	local lugar = plano(pos)
	m.mira = Tacticas.haciaJugador(m, pos)
	anunciar(m, "picada", 1.5, { punto = lugar })
	Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = lugar, medio = 6 }, 1.5, m.info.dano * 1.8, "empujar", { tono = TONO })
	luego(m, 1.5, function()
		Tacticas.ondaCuadrada(m, lugar, 6, 18, 30, m.info.dano, TONO)
		Tacticas.abrir(m, 1.6)
	end)
	m.ocupado = ahora + 1.5 + 1.7
end
local function ola(m: Enemigo, pos: Vector3, ahora: number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	anunciar(m, "ola", 0.8)
	Tacticas.lineaAvisada(m, dir, 60, 6, 0.8, m.info.dano * 1.7, "empujar")
	m.ocupado = ahora + 1.7
end
local function ojo(m: Enemigo, _: Vector3, ahora: number)
	anunciar(m, "ojo", 2.5)
	Tacticas.cerrar(m, 2.5, function()
		local centro = plano(m.pos)
		Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = centro, medio = 10 }, 0.6, m.info.dano * 1.5, "empujar", { tono = TONO })
	end)
	m.ocupado = ahora + 2.7
end

local Plan: Tacticas.Plan = { calma = { picada, ola, ojo }, furia = { picada, ola, picada, ojo } }
return Plan
