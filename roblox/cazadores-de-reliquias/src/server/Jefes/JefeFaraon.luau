--!strict
-- Faraón Maldito: pelea de lejos. Abanicos de calaveras, vendas que atrapan y una plaga que no te deja parar.
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)

local calaveras: Tacticas.Ataque = function(m, pos, ahora, furia)
	Tacticas.anunciar(m, "orbes", 0.7)
	local rafagas = if furia then 3 else 2
	m.ocupado = ahora + 0.8 + rafagas * 0.5
	for r = 1, rafagas do
		Tacticas.luego(m, 0.2 + r * 0.5, function()
			local _, p = Tacticas.buscar(m)
			local dir = Tacticas.haciaJugador(m, p or pos)
			for k = -2, 2 do
				Tacticas.orbe(m, CFrame.Angles(0, math.rad(k * 16 + (r % 2) * 8), 0):VectorToWorldSpace(dir), 40, m.info.dano * 0.6, 80)
			end
		end)
	end
end
local vendas: Tacticas.Ataque = function(m, pos, ahora) -- en línea recta
	Tacticas.anunciar(m, "senalar", 0.8)
	m.ocupado = ahora + 1.3
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local una = {}
	for k = -1, 1 do
		Tacticas.lineaAvisada(m, CFrame.Angles(0, math.rad(k * 32), 0):VectorToWorldSpace(dir), 75, 9, 0.8, m.info.dano, "congelar", 1, una)
	end
end
local plaga: Tacticas.Ataque = function(m, _, ahora, furia) -- te persigue: no dejes de moverte
	Tacticas.anunciar(m, "alzar", 0.8)
	local veces = if furia then 5 else 4
	m.ocupado = ahora + 1 + veces * 0.45
	for v = 1, veces do
		Tacticas.luego(m, v * 0.45, function()
			Tacticas.circulosBajoTodos(m, 9, 0.75, "lento", 0)
		end)
	end
end
local juicio: Tacticas.Ataque = function(m, _, ahora) -- aparece en el centro y libera todas las almas
	Tacticas.anunciar(m, "alzar", 1.4)
	Combate.efecto("explosion", m.pos, { pos = m.pos + Vector3.new(0, 3, 0), familia = "Maldicion", radio = 12, grande = true })
	m.pos = m.casa
	m.ocupado = ahora + 3
	Tacticas.golpeAvisado(m, m.casa, 20, 1.4, m.info.dano * 1.3, "empujar")
	for v = 0, 2 do
		Tacticas.luego(m, 1.5 + v * 0.5, function()
			Tacticas.anilloOrbes(m, 12, 30)
		end)
	end
end

return { calma = { calaveras, vendas, plaga }, furia = { calaveras, vendas, plaga, juicio } } :: Tacticas.Plan
