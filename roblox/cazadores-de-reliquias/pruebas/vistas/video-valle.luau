-- MINUTOS: 9
-- Una toma de video en el valle nevado (ver video/LEEME.md). Los lugares y la cámara, en studs del mundo contados desde el centro del valle
-- (2000, 1630); en la grieta de las ruinas, desde su puerta (158, -478).
-- datos: que=ojos (el coloso los abre en el segundo `abre` de la toma; `abre` también sirve en las demás) | grieta (a pie hacia la entrada, en las ruinas) | pelea (se le echan encima) | aulla (el Alfa llama a los suyos)
--        | mira (nadie hace nada) · pega=1.2 (hasta ese segundo de la toma sólo se acercan)
--   donde=x,z y corre=x,z (el cazador) · contra=LoboCristal:1+LoboCristal:2@x,z (quién pelea y desde dónde sale; los demás ni se mueven)
--   sigue=0.8 (cuánto se va la mirada de la cámara tras el primero de los que pelean: cada carrera sale un poco distinta)
--   ropa=JefeAlba · arma=Fuego · ataca=4@0.6+1@1.4 (qué ataque y en qué segundo de la toma)
--   solo=1 (los que no pelean se van a otro lado; pide decir dónde sale cada uno de los que sí)
--   de=0.4 a=2.4 cps=30 · cam=t:x,y,z>x,y,z:campo|t:… (t desde la primera foto; la altura, sobre el piso cero) · ancho=540 alto=960
local D = M.datos
local function num(k, x) return tonumber(D[k]) or x end
local function dos(t)
	local p = string.split(t, ",")
	return tonumber(p[1]), tonumber(p[2])
end
local que = D.que or "mira"
M.CIELOS = { "Nieve", "Ruinas" }
vestir("LoboCristal", "Escarchado", "Alfa", "CofreInfernal", "CofreRaro", "JefeAlba", "JefeDragon", "JefeLeviatan", "JefeFenix")
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Relieve = M.modulo("ReplicatedStorage/Compartido/Relieve")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
M.workspace.CurrentCamera.ViewportSize = { X = num("ancho", 540), Y = num("alto", 960) }
for _, x in Config.Enemigos do x.alerta = 0 end
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
e.partida.mision = mision("fin") -- (sin el rastro dorado en el piso)
J.publicar(e)
darReliquia(j, D.arma or "Fuego", num("rareza", 6), 40, num("rework", 0))
M.disfraza(j, D.ropa or "JefeAlba")
local centro = if que == "grieta" then v3(158, 0, -478) else v3(2000, 0, 1630)
local px, pz = dos(D.donde or "0,30")
local function sitio()
	local p = centro + v3(px, 0, pz)
	teletransportar(j, p.X, p.Z)
	local ve = if D.ve then centro + v3(select(1, dos(D.ve)), 0, select(2, dos(D.ve))) else centro + v3(0, 0, -100)
	mirar(j, v3(ve.X, Relieve.piso(p.X, p.Z) + 3, ve.Z))
end
sitio()
-- quién pelea: cada uno sale de donde diga el guion y va contra el cazador; los demás se quedan en su sitio
local pelean = {}
for _, x in string.split(D.contra or "", "+") do
	local tipo, cual, x1, z1 = string.match(x, "^(%a+):(%d+)@?(%-?[%d%.]*),?(%-?[%d%.]*)$")
	local i = 0
	for _, m in Enemigos.lista() do
		if m.tipo == tipo then
			i += 1
			if i == tonumber(cual) then table.insert(pelean, { m = m, x = tonumber(x1), z = tonumber(z1) }) end
		end
	end
end
M.lanzarEn("servidor", function()
	for i, m in Enemigos.lista() do
		m.listo = 1e9
		if D.solo then m.casa = centro + v3((i % 18) * 5 - 45, 0, 70) m.pos = m.casa end -- (los demás, allá atrás: que no se metan en la foto)
	end
	for _, p in pelean do
		if p.x then
			local q = centro + v3(p.x, 0, p.z)
			q = v3(q.X, Relieve.piso(q.X, q.Z), q.Z)
			p.m.casa, p.m.pos = q, q
		end
	end
end)
local camino, reloj, sigue = M.camino(D.cam or "0:0,6,60>0,30,-110:72"), 0, num("sigue", 0)
local function camara(x)
	local o, q, campo = camino(x)
	if sigue > 0 and pelean[1] then q += (pelean[1].m.pos - centro + v3(0, 4.5, 0) - q) * sigue end
	return centro + o, centro + q, campo
end
M.camaraDe[j] = function()
	local o, q = camara(reloj)
	return M.CFrame.lookAt(o, q)
end
M.avanzar(num("espera", 6)) -- a que llegue todo y pase el parpadeo del cambio de cielo
sitio()
M.avanzar(1)
M.grabando = true
M.avanzar(0.4)
for _, m in Enemigos.lista() do m.info.dano = 0.01 end
if que == "aulla" then Config.Enemigos.LoboCristal.velocidad = 0 end -- los suyos lo esperan sin atravesarse
if que == "pelea" or que == "aulla" then
	for _, p in pelean do
		p.m.info.alerta, p.m.info.correa = 60, 200
		p.m.listo = if D.pega then 1e9 else 0
		if p.m.tipo == "Alfa" then p.m.golpes = if que == "aulla" then 4 else 0 end
	end
end
if D.corre then
	local cx, cz = dos(D.corre)
	robots[j].destino, robots[j].cerca = centro + v3(cx, 0, cz), 2
end
local ataques = {}
for _, x in string.split(D.ataca or "", "+") do
	local cual, cuando = string.match(x, "^(%d)@([%d%.]+)$")
	if cual then table.insert(ataques, { cual = tonumber(cual), cuando = tonumber(cuando) }) end
end
local de, familia = num("de", 0.2), M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias[D.arma or "Fuego"]
local t, abre, pega = -de, tonumber(D.abre) or (if que == "ojos" then 1 else nil), tonumber(D.pega)
local function paso(dt)
	local hasta = t + dt
	while t < hasta - 1e-6 do
		if abre and t >= abre then
			abre = nil
			M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Valle").saluda() end)
		end
		if pega and t >= pega then
			pega = nil
			for _, p in pelean do p.m.listo = 0 end
		end
		for _, a in ataques do
			if not a.ya and t >= a.cuando then
				a.ya = true
				e.energia, e.recargas = 200, {}
				atacar(j, a.cual, familia.tipo)
			end
		end
		M.avanzar(1 / 30 - 1e-4)
		t += 1 / 30
	end
end
paso(de)
M.filma(j, de, num("a", 2.2), num("cps", 30), function(x)
	reloj = x
	return camara(x)
end, paso)
fin()
