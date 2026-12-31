-- Las portadas y el icono del juego: el cazador frente a un jefe, en su escenario. Dato: escena=duelo | guardian | dragon | leviatan | fenix | dios | valle | mascotas | serpiente | icono | carga.
-- Se toman al doble (ESCALA=2) y modelos/pases.py las deja en imagenes/ a su medida.
local ESCENAS = {
	guardian = { jefe = "JefePiedra", que = "quieto", t = 1.2, donde = { 4.2, 36 }, cam = { 12, 4, 47 }, mira = { -16, 10, 0 }, campo = 54, reliquia = "Espada", equipo = "JefeAlba" },
	dragon = { jefe = "JefeDragon", que = "fase", t = 0.74, donde = { 6, 31 }, cam = { 12, 2.6, 42.5 }, mira = { -6, 16.5, 0 }, campo = 60, reliquia = "Espada", equipo = "JefeAlba" },
	-- con su dragoncito al lado, ya crecido, más lejos de él y más cerca de la cámara que en el juego
	mascotas = { cria = "CriaDragon", lado = 5, frente = -4.6, jefe = "JefeDragon", que = "fase", t = 0.5, donde = { 5.8, 32 }, cam = { 11.5, 2.2, 44.5 }, mira = { -6.2, 18.1, 0 }, campo = 60, reliquia = "Dagas", equipo = "JefeAlba" },
	leviatan = { jefe = "JefeLeviatan", que = "fase", t = 0.7, donde = { 5, 33 }, cam = { 12, 3, 45 }, mira = { -6, 13, 0 }, campo = 58, reliquia = "Fuego", equipo = "JefeFaraon" },
	fenix = { jefe = "JefeFenix", que = "alerta", t = 1.3, donde = { -2.8, 17.5 }, cam = { 7, 4.6, 32.5 }, mira = { -3.5, 12.6, 0 }, campo = 55, reliquia = "Hielo", equipo = "JefeLeviatan" },
	-- sin la mano de dos dedos (en una foto quieta parece una seña), ni lo que le daría vueltas enfrente
	dios = { jefe = "JefeDios", que = "rueda", t = 0.7, donde = { -3.4, 21 }, cam = { 8, 3, 37 }, mira = { -4, 15.5, 0 }, campo = 48, reliquia = "Dragon", equipo = "JefeFenix", sin = { "^ManoAltaI", "^ReliquiaMascara", "^BrilloMascara", "^Disco_luz" } },
	icono = { jefe = "JefePiedra", que = "furia1", t = 0.42, donde = { 26, 44 }, cam = { -9, 4.5, 33 }, mira = { 0.6, 17, 0 }, campo = 41, reliquia = "Espada", equipo = "JefeAlba", ancho = 512, alto = 512 },
	-- el fondo de la pantalla de carga: el cazador más a la derecha, para que a la izquierda quepa el título
	carga = { jefe = "JefePiedra", que = "quieto", t = 1.2, donde = { 5.2, 35.3 }, cam = { 12, 4, 47 }, mira = { -23.2, 7.5, 0 }, campo = 50, reliquia = "Espada", equipo = "JefeAlba", ancho = 1024, alto = 576 },
	-- el Alfa aúlla y, atrás, el coloso en su hielo con los ojos abiertos (medido desde el centro del valle)
	valle = { jefe = "Alfa", que = "aullido", t = 1.1, donde = { 6.8, -66.5 }, hacia = { -1, -86 }, lobo = { -6.2, -74 }, ve = { 4, -65 }, cam = { 2, 9.2, -56 }, mira = { 0, 20.3, -94 }, campo = 74, reliquia = "Espada", equipo = "JefeFenix" },
	-- la Serpiente Emplumada ya crecida, enroscada atrás del cazador, bajo la aurora del valle (medido desde su lugar en la nieve)
	serpiente = { jefe = "JefeLeviatan", donde = { 11, 2.5 }, cam = { 9.5, 2.4, 18.5 }, mira = { -1.5, 10.8, -18 }, campo = 55, reliquia = "Serpiente", rework = 0, equipo = "JefeAlba" },
	duelo = { jefe = "JefeFenix", reliquia = "Hielo", equipo = "JefeDragon", campo = 66 }, -- en el coliseo: dos cazadores y, atrás de cada uno, el gigante de su poder
}
local nombre = M.datos.escena or "guardian"
local E = ESCENAS[nombre]
if nombre == "valle" or nombre == "serpiente" then M.CIELOS = { "Nieve", "Ruinas" } end
vestir(E.jefe, "JefeLeviatan", E.equipo, E.cria)
if E.cria then
	local f, n = fuente("StarterPlayer/StarterPlayerScripts/Mascotas"), 0
	f.fuente, n = string.gsub(f.fuente, "local LADO, FRENTE = [%d%.]+, [%d%.%-]+", `local LADO, FRENTE = {E.lado}, {E.frente}`)
	assert(n == 1, "no se movió a la cría")
end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local function servidor(f) M.lanzarEn("servidor", f) end
-- Ropa de viaje, para que no salga con los colores de prueba.
local ROPA = {
	Torso = { 70, 58, 96 }, UpperArm = { 86, 70, 112 }, LowerArm = { 122, 84, 58 }, Hand = { 92, 62, 46 },
	UpperLeg = { 58, 50, 78 }, LowerLeg = { 104, 72, 52 }, Foot = { 70, 48, 42 },
}
local function cazador(quien, reliquia, equipo)
	local j = M.entrar(quien)
	robot(j)
	M.avanzar(3)
	J.estado(j).entidad.invulnerable = 1e9
	darReliquia(j, reliquia, 6, 50, E.rework or 2)
	servidor(function() for _ = 1, 60 do J.premioJefe(j, equipo) end end)
	for _, puesto in { "cabeza", "hombros", "espalda" } do M.remoto(j, "Ponerse", puesto, equipo) M.avanzar(0.3) end
	for _, q in j.Character:GetChildren() do
		if q:IsA("BasePart") then
			for parte, c in ROPA do if string.find(q.Name, parte) then q.Color = M.Color3.fromRGB(c[1], c[2], c[3]) end end
		end
	end
	return j
end
local j = cazador("Ana", M.datos.reliquia or E.reliquia, E.equipo)
M.workspace.CurrentCamera.ViewportSize = { X = E.ancho or 960, Y = E.alto or 540 }
if E.cria then
	local e = J.estado(j)
	e.partida.vencidos[E.jefe], e.partida.mascota = 15, E.jefe
	servidor(function() J.cambiaronRunas(e) end)
	M.avanzar(1)
end
local function foto(a, b, de)
	for _, x in M.workspace:GetDescendants() do -- sin letreros sobre las cabezas
		if x:IsA("BillboardGui") and x.Name ~= "Estampa" then M.lanzarEn(de or j, function() x.Enabled = false end) end
	end
	for _, cual in E.sin or {} do -- piezas que en esta toma no van
		for _, x in M.workspace:GetDescendants() do
			if x:IsA("BasePart") and string.find(x.Name, cual) then M.lanzarEn(de or j, function() x.LocalTransparencyModifier, x.Transparency = 1, 1 end) end
		end
	end
	M.foto({ nombre = nombre, de = de or j, campo = E.campo, lejos = 420, cam = { a.X, a.Y, a.Z, b.X, b.Y, b.Z } })
end

if nombre == "duelo" then
	local X, Z = 0, 288
	local b, c = cazador("Beto", "Fuego", "JefeFenix"), M.entrar("Caro") -- Caro sólo mira: la foto es lo que ve
	robot(c)
	M.avanzar(3)
	local ojo, mira = v3(X, 1.6, Z - 16), v3(X, 10, Z)
	M.camaraDe[c] = function() return M.CFrame.lookAt(ojo, mira) end
	teletransportar(j, X - 5.4, Z) teletransportar(b, X + 5.4, Z) teletransportar(c, X + 34, Z - 12)
	mirar(j, v3(X + 9, 3, Z)) mirar(b, v3(X - 9, 3, Z))
	M.avanzar(4)
	mirar(j, v3(X + 9, 3, Z)) mirar(b, v3(X - 9, 3, Z))
	M.avanzar(0.3)
	for _, quien in { j, b, c } do
		M.lanzarEn(quien, function()
			for _, x in M.workspace:GetDescendants() do
				if x:IsA("BasePart") and x.Name == "Garra" then x.LocalTransparencyModifier, x.Transparency = 1, 1 end -- las garras del coliseo quedarían enfrente
			end
			for _, x in { j, b } do -- sin chispitas sueltas de lo que traen puesto
				for _, y in x.Character:GetDescendants() do if y:IsA("ParticleEmitter") then y.Enabled = false y:Clear() end end
			end
		end)
	end
	M.grabando = true
	local function gigante(tipo, x, y, color, claro, gestos)
		assert(M.modulo("Players/Caro/PlayerScripts/Espiritu").llama(tipo, {
			vale = 2, alto = 36, dura = 9, color = M.Color3.fromRGB(table.unpack(color)), claro = M.Color3.fromRGB(table.unpack(claro)), fase = 1, gestos = gestos,
			arde = function() return 0.12 end,
			donde = function() return M.CFrame.lookAt(v3(x, y, Z + 20), v3(if x < X then X - 4 else X + 4, y, Z - 6)) end,
		}), tipo)
	end
	M.lanzarEn(c, function()
		gigante("JefeLeviatan", X - 20, 0, { 40, 130, 255 }, { 214, 244, 255 }, { { 0, "alerta", 0.3 } })
		gigante("JefeFenix", X + 20, 6, { 255, 120, 20 }, { 255, 236, 170 }, { { 0, "alerta", 0.3 }, { 0.75, "vendaval", 0.6 } })
	end)
	M.avanzar(0.7)
	for _, quien in { j, b, c } do -- sólo el movimiento; en los tres aparatos, que la foto toma a cada quien como lo ve el suyo
		M.lanzarEn(quien, function()
			local A = M.modulo(`Players/{quien.Name}/PlayerScripts/Animaciones`)
			A.tocar(j.Character, "PunzadaFuerte", true, 0.7)
			A.tocar(b.Character, "TajoFuerte", true, 0.7)
		end)
	end
	M.avanzar(0.48)
	foto(ojo, mira, c)
elseif nombre == "valle" then
	for k, x in M.datos do -- para probar otras tomas: cam=x,y,z mira=x,y,z donde=x,z lobo=x,z ve=x,z (a dónde voltea) hacia=x,z (a dónde ve el cazador) campo=n que=gesto t=segundo
		if k == "escena" then continue end
		local l = string.split(x, ",")
		for i, n in l do l[i] = tonumber(n) or n end
		E[k] = if #l > 1 then l else l[1]
	end
	local centro, Relieve = v3(2000, 0, 1630), M.modulo("ReplicatedStorage/Compartido/Relieve")
	local function en(p) return centro + v3(p[1], p[2], p[3]) end
	local function piso(p) local q = centro + v3(p[1], 0, p[2]) return v3(q.X, Relieve.piso(q.X, q.Z), q.Z) end
	local alfa = nil
	for _, x in Config.Enemigos do x.alerta = 0 end
	servidor(function()
		for i, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do
			m.listo, m.info.velocidad = 1e9, 0
			m.casa = if m.tipo == "Alfa" then piso(E.lobo) else centro + v3((i % 18) * 5 - 45, 0, 78) -- los demás, atrás de la cámara
			m.pos = m.casa
			if m.tipo == "Alfa" then alfa = m end
		end
	end)
	local p, ojo = piso(E.donde), en(E.cam)
	teletransportar(j, p.X, p.Z)
	M.camaraDe[j] = function() return M.CFrame.lookAt(ojo, en(E.mira)) end
	M.avanzar(6) -- a que llegue el valle y pase el parpadeo del cielo
	teletransportar(j, p.X, p.Z) mirar(j, if E.hacia then piso(E.hacia) else alfa.pos)
	servidor(function() alfa.pos, alfa.mira = alfa.casa, (((if E.ve then piso(E.ve) else p) - alfa.casa) * v3(1, 0, 1)).Unit end)
	M.avanzar(1)
	M.grabando = true
	M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Valle").saluda() end)
	M.avanzar(1.2)
	servidor(function() M.modulo("ServerScriptService/Juego/Combate").efecto("gesto", alfa.pos, { raiz = alfa.raiz, gesto = E.que, dur = 1.7 }) end)
	M.avanzar(E.t)
	foto(ojo, en(E.mira))
elseif nombre == "serpiente" then
	local base, Relieve = M.CFrame.new(2010, 0, 1664), M.modulo("ReplicatedStorage/Compartido/Relieve")
	local function en(p) return base * v3(p[1], p[2], p[3]) end
	for _, x in Config.Enemigos do x.alerta = 0 end
	servidor(function()
		for i, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do -- los del valle, atrás de la cámara
			m.listo, m.info.velocidad = 1e9, 0
			if (m.pos - base.Position).Magnitude < 200 then m.casa = v3(1955 + (i % 18) * 5, 0, 1712) m.pos = m.casa end
		end
	end)
	local e = J.estado(j)
	e.partida.mision, e.partida.mascota = mision("fin"), "" -- ni rastro dorado ni cría
	servidor(function() J.publicar(e) end)
	local p, ojo = base * v3(E.donde[1], 0, E.donde[2]), en(E.cam)
	p = v3(p.X, Relieve.piso(p.X, p.Z), p.Z)
	teletransportar(j, p.X, p.Z)
	M.camaraDe[j] = function() return M.CFrame.lookAt(ojo, en(E.mira)) end
	M.avanzar(6)
	M.lanzarEn(j, function() local P = M.modulo("Players/Ana/PlayerScripts/Paisaje") for _ = 1, 200 do P.prisa(true) if P.vestido() >= 1 then break end task.wait() end end)
	M.avanzar(5)
	teletransportar(j, p.X, p.Z) mirar(j, en({ -1, 2, -20 }))
	M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Estola").sale(j.Character, 99) end) -- la de los hombros es la que creció
	M.avanzar(1.4)
	-- viene por la derecha, da la vuelta por atrás de él y se levanta; cada punto con hacia dónde da su lomo
	local nudos, lomos = {}, {}
	for i, x in {
		{ 34, 1.6, -4, 0, 1, 0 }, { 16, 2.2, -14, 0, 1, 0 }, { -2, 2.4, -19, 0, 1, 0 }, { -18, 2.6, -26, 0, 1, 0 }, { -20, 3, -38, 0, 1, 0 }, { -10, 4.5, -42, 0, 0.6, -1 },
		{ -10, 11, -39, 0, 0, -1 }, { -12, 17, -33, -0.2, 0.5, -1 }, { -11, 20, -26, -0.2, 1, -0.5 }, { -6, 19.5, -20, -0.2, 1, -0.2 }, { 1, 17, -15, -0.3, 1, 0 },
	} do
		nudos[i], lomos[i] = en(x), v3(x[4], x[5], x[6]).Unit
	end
	M.lanzarEn(j, function()
		local Sierpe, k = M.modulo("Players/Ana/PlayerScripts/Sierpe"), 2.9
		local camino = Sierpe.traza(nudos, lomos)
		local ella = Sierpe.nueva({ tramos = math.floor((camino.total - Sierpe.COLA * k * 0.6) / (Sierpe.TRAMO * k)) })
		ella.poner(camino, camino.total, k, 0.65, { nace = 60, delgada = 0.4, ve = en({ 20, 8, 6 }), cuanto = 0.85 })
	end)
	M.avanzar(0.1)
	foto(ojo, en(E.mira))
else
	local base, m = BASES[E.jefe], nil
	local Plan, Tacticas = M.modulo("ServerScriptService/Juego/Jefes")[E.jefe], M.modulo("ServerScriptService/Juego/Tacticas")
	Config.Enemigos[E.jefe].velocidad = 0
	for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == E.jefe then m = x end end
	local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
	for l, ataques in suyos do for i in ataques do Plan[l][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end end -- que espere
	Plan.alerta = function() end
	local p = base * v3(E.donde[1], 0, E.donde[2])
	teletransportar(j, p.X, p.Z) mirar(j, base * v3(0, 8, 0))
	M.avanzar(3)
	local l, i = string.match(E.que, "^(%a+)(%d*)$")
	servidor(function()
		if l == "furia" then m.fase = 2 m.raiz:SetAttribute("Fase", 2) end
		local c = base * v3(0, 0, 0)
		m.pos, m.mira = v3(c.X, m.pos.Y, c.Z), base:VectorToWorldSpace((v3(E.donde[1], 0, E.donde[2])).Unit)
		m.ocupado, m.carga, m.listo = 0, nil, 1e9
	end)
	teletransportar(j, p.X, p.Z) mirar(j, base * v3(0, 8, 0))
	M.avanzar(1.6)
	M.grabando = true
	M.avanzar(0.4)
	servidor(function()
		if suyos[l] then
			suyos[l][tonumber(i)](m, J.posicion(j), M.tiempo(), l == "furia")
		elseif l ~= "quieto" then
			Tacticas.anunciar(m, l, 2, { dir = base:VectorToWorldSpace(v3(0, 0, 1)) })
		end
		m.listo = 1e9
	end)
	M.avanzar(E.t)
	foto(base * v3(E.cam[1], E.cam[2], E.cam[3]), base * v3(E.mira[1], E.mira[2], E.mira[3]))
end
fin()
