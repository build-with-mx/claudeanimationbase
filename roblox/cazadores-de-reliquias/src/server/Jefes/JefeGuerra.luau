--!strict
-- Señor de la Guerra: pelea de cerca y no da respiro. Combos avanzando, carga, grietas de fuego y el eclipse.
local Tacticas = require(script.Parent.Parent.Tacticas)

local combo: Tacticas.Ataque = function(m, pos, ahora, furia)
	local golpes = if furia then 4 else 3
	m.ocupado = ahora + golpes * 0.75 + 0.5
	for g = 1, golpes do
		Tacticas.luego(m, (g - 1) * 0.75, function()
			local _, p = Tacticas.buscar(m)
			local dir = Tacticas.haciaJugador(m, p or pos)
			m.mira = dir
			Tacticas.andar(m, dir, 6)
			Tacticas.anunciar(m, if g % 2 == 1 then "tajo" else "tajoInverso", 0.6)
			Tacticas.golpeAvisado(m, m.pos + dir * 11, 14, 0.6, m.info.dano * 0.8, nil)
		end)
	end
end
local carga: Tacticas.Ataque = function(m, pos, ahora, furia)
	Tacticas.embestir(m, pos, ahora, if furia then 0.3 else 1.2)
end
local clavar: Tacticas.Ataque = function(m, _, ahora, furia) -- grietas de fuego en todas direcciones
	Tacticas.anunciar(m, "clavar", 1.1)
	m.ocupado = ahora + 1.8
	local n = if furia then 8 else 6
	local giro, una = Tacticas.azar:NextNumber() * math.pi, {}
	for i = 1, n do
		local a = giro + i / n * math.pi * 2
		Tacticas.lineaAvisada(m, Vector3.new(math.cos(a), 0, math.sin(a)), 72, 10, 1.1, m.info.dano, "empujar", nil, una)
	end
end
local eclipse: Tacticas.Ataque = function(m, _, ahora)
	Tacticas.anunciar(m, "alzar", 1.3)
	m.ocupado = ahora + 2.8
	Tacticas.circulosBajoTodos(m, 13, 1.3, "aturdir", 6)
	Tacticas.luego(m, 1.4, function()
		Tacticas.circulosBajoTodos(m, 11, 0.9, nil, 5)
	end)
end

return { acercarse = 2, calma = { combo, carga, clavar }, furia = { combo, carga, clavar, eclipse } } :: Tacticas.Plan
