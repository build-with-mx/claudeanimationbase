-- Enemigos y jefes: quietos y atacando.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 640, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
teletransportar(j, 0, -100) M.avanzar(2.5)
for _, tipo in { "Centinela", "Espiritu" } do
	local g = enemigoCerca(raiz(j).Position, function(x) return x.Name == tipo end)
	M.foto({ nombre = tipo, de = j, cam = { g.Position.X + 6, 6, g.Position.Z + 12, g.Position.X, 3.5, g.Position.Z } })
end
for _, tipo in Config.OrdenJefes do
	local z = Config.Enemigos[tipo].jefe.zona
	local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
	M.grabando = false
	teletransportar(j, cx, cz + 34) M.avanzar(1.2)
	local g = M.workspace.Enemigos:FindFirstChild(tipo)
	mirar(j, g.Position)
	M.foto({ nombre = tipo .. "-frente", de = j, cam = { g.Position.X + 12, 9, g.Position.Z + 38, g.Position.X, 13, g.Position.Z } })
	M.foto({ nombre = tipo .. "-jugador", gui = j })
	M.grabando = true
	-- sus ataques: una foto con el aviso en el suelo y otra cuando pega
	local vistos, hechas = {}, 0
	for _ = 1, 260 do
		if hechas >= 5 then break end
		local antes = #vistos
		M.avanzar(0.1)
		for _, t in M.mandadosHasta() do if t == "aviso" or t == "avisoLinea" or t == "explosion" or t == "grieta" then table.insert(vistos, t) end end
		if #vistos > antes then
			hechas += 1
			for k, espera in { 0.35, 0.75, 0.4 } do
				M.avanzar(espera)
				g = M.workspace.Enemigos:FindFirstChild(tipo)
				local b, p = g.Position, raiz(j).Position
				local d = (p - b) * M.v3(1, 0, 1)
				d = if d.Magnitude > 1 then d.Unit else M.v3(0, 0, 1)
				local c = b * M.v3(1, 0, 1) + d * 36 + M.v3(-d.Z, 0, d.X) * 17
				local m = M.v3(cx, 0, cz)
				if (c - m).Magnitude > 60 then c = m + (c - m).Unit * 60 end
				M.foto({ nombre = `{tipo}-{vistos[#vistos]}{hechas}-{k}`, de = j, cam = { c.X, 17, c.Z, b.X, 8, b.Z }, lejos = 300 })
			end
			M.mandadosHasta()
			M.avanzar(1)
			M.mandadosHasta()
		end
	end
end
fin()
