-- El icono del juego y las portadas: el cazador frente a cada jefe en su escenario, y un duelo en el coliseo.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local C = M.modulo("ServerScriptService/Juego/Combate")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local function escena(tipo, base, reliquia, equipo, gesto, tomas)
	darReliquia(j, reliquia, 8, 50, 2)
	M.lanzarEn("servidor", function() for _ = 1, 60 do J.premioJefe(j, equipo) end end)
	for _, puesto in { "cabeza", "hombros", "espalda" } do M.remoto(j, "Ponerse", puesto, equipo) M.avanzar(0.3) end
	local lugar = base * v3(0, 0, 34)
	teletransportar(j, lugar.X, lugar.Z) mirar(j, base.Position)
	local r = M.workspace.Enemigos:FindFirstChild(tipo)
	for _ = 1, 40 do -- que voltee hacia el cazador…
		M.avanzar(0.1)
		if r.CFrame.LookVector:Dot((lugar - base.Position).Unit) > 0.97 then break end
	end
	for x in C.entidades do if x.nombre == tipo then x.aturdido = 1e9 end end -- …y espere en el centro
	M.avanzar(3)
	local g = r.Position
	local frente = base.LookVector * -1 -- del jefe hacia la entrada
	local yo = g + frente * 19 + base.RightVector * 2
	teletransportar(j, yo.X, yo.Z) mirar(j, g)
	M.avanzar(1.2)
	M.lanzarEn("servidor", function() C.efecto("gesto", g, { raiz = r, gesto = gesto, dur = 1 }) end)
	M.avanzar(0.8)
	local p = raiz(j).Position
	for _, t in tomas do
		M.workspace.CurrentCamera.ViewportSize = { X = t.ancho, Y = t.alto }
		local a = p + base.RightVector * t.x + frente * t.z
		local b = g + base.RightVector * (t.ax or 0)
		M.foto({ nombre = t.nombre, de = j, campo = t.campo, lejos = 420, cam = { a.X, t.y, a.Z, b.X, t.ay, b.Z } })
	end
end
escena("JefePiedra", BASES.JefePiedra, "Alba", "JefeGuerra", "golpe", {
	{ nombre = "guardian", ancho = 1920, alto = 1080, x = -4, y = 5, z = 12, ay = 12, ax = 5, campo = 62 },
})
escena("JefeFaraon", BASES.JefeFaraon, "Fuego", "JefePiedra", "alzar", {
	{ nombre = "faraon", ancho = 1920, alto = 1080, x = 4, y = 5, z = 12, ay = 11, ax = -5, campo = 62 },
})
escena("JefeGuerra", BASES.JefeGuerra, "Hielo", "JefeFaraon", "alzar", {
	{ nombre = "guerra", ancho = 1920, alto = 1080, x = -4, y = 5, z = 12, ay = 12, ax = 5, campo = 62 },
})
-- el icono: su cara de frente, con el eclipse encendido como un sol detrás de los cuernos (sólo para la foto)
do
	M.avanzar(4) -- que baje la espada
	local g, base = M.workspace.Enemigos.JefeGuerra.Position, BASES.JefeGuerra
	local frente = base.LookVector * -1
	local camara = v3(g.X, 12.5, g.Z) + base.RightVector * 2 + frente * 23
	local partes, centro = {}, nil
	for _, p in M.workspace.Mapa:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Eclipse" then
			table.insert(partes, p)
			if p.Shape.Name == "Ball" then centro = p.Position p.Color = M.Color3.fromRGB(206, 66, 34) end
		end
	end
	local cabeza = v3(g.X, 21.5, g.Z)
	local detras = M.CFrame.lookAt(cabeza + (cabeza - camara).Unit * 52, camara)
	local antes = M.CFrame.lookAt(centro, centro + frente)
	for _, p in partes do p.CFrame = detras * antes:Inverse() * p.CFrame end
	for _, m in M.workspace:GetDescendants() do
		if m.Name == "CuerpoJefeGuerra" then
			for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Material.Name == "Neon" then p.Color = M.Color3.fromRGB(255, 206, 110) end end
		end
	end
	local foco, luz = M.crear("Part"), M.crear("PointLight")
	foco.Anchored, foco.CanCollide, foco.Transparency, foco.Size = true, false, 1, v3(1, 1, 1)
	foco.CFrame, foco.Parent = M.CFrame.new(camara + v3(0, 8, 0) - base.RightVector * 9 + frente * 6), M.workspace
	luz.Range, luz.Brightness, luz.Color, luz.Shadows, luz.Parent = 60, 4.4, M.Color3.fromRGB(255, 214, 170), false, foco
	M.mapaCambio()
	M.workspace.CurrentCamera.ViewportSize = { X = 1024, Y = 1024 }
	M.foto({ nombre = "icono", de = j, campo = 33, lejos = 420, cam = { camara.X, camara.Y, camara.Z, g.X, 22.1, g.Z } })
	foco:Destroy()
end
-- duelo en el coliseo de la zona roja, con el altar del cofre infernal detrás
local b = M.entrar("Beto")
robot(b)
M.avanzar(2)
J.estado(b).entidad.invulnerable = 1e9
M.lanzarEn("servidor", function() for _ = 1, 60 do J.premioJefe(b, "JefeGuerra") J.premioJefe(j, "JefeFaraon") end end)
for _, puesto in { "cabeza", "hombros", "espalda" } do
	M.remoto(b, "Ponerse", puesto, "JefeGuerra")
	M.remoto(j, "Ponerse", puesto, "JefeFaraon")
	M.avanzar(0.3)
end
darReliquia(b, "Fuego", 8, 50, 2)
darReliquia(j, "Hielo", 8, 50, 2)
teletransportar(j, -10, 320) teletransportar(b, 10, 320)
mirar(j, v3(10, 0, 320)) mirar(b, v3(-10, 0, 320))
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 1920, Y = 1080 }
for _, x in { j, b } do
	local s = J.estado(x)
	s.energia, s.recargas = 200, {}
end
mirar(j, v3(10, 0, 320)) mirar(b, v3(-10, 0, 320))
atacar(j, 1, "poder") atacar(b, 1, "poder")
M.avanzar(0.12) -- cuando el fuego y el hielo chocan en medio
M.foto({ nombre = "duelo", de = j, campo = 56, lejos = 420, cam = { 0, 4.2, 337, 0, 8, 300 } })
fin()
