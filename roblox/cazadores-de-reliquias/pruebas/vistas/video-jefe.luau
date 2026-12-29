-- MINUTOS: 9
-- Una toma de video: un jefe haciendo algo frente al cazador, con una cámara que se mueve (ver video/LEEME.md).
-- datos: tipo=JefeDragon · que=quieto | calmaN | furiaN | alerta | fase | muerte · furia=1 (ya enojado) · giro=180 (voltea la arena)
--   donde=x,z y corre=x,z (en el sistema del jefe: él está en 0,0 y mira hacia +z) · ropa=JefeAlba · arma=Alba · ataca=1…4
--   de=0.4 a=2.4 cps=30 · cam=t:x,y,z>x,y,z:campo|t:… (t desde la primera foto) · ancho=540 alto=960
local D = M.datos
local function num(k, x) return tonumber(D[k]) or x end
local function dos(t, x, z)
	local p = string.split(t or `{x},{z}`, ",")
	return tonumber(p[1]), tonumber(p[2])
end
local tipo = D.tipo or "JefeDragon"
vestir(tipo)
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Plan = M.modulo("ServerScriptService/Juego/Jefes")[tipo]
M.workspace.CurrentCamera.ViewportSize = { X = num("ancho", 540), Y = num("alto", 960) }
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
J.estado(j).entidad.invulnerable = 1e9
darReliquia(j, D.arma or "Alba", num("rareza", 6), 40, num("rework", 2))
M.disfraza(j, D.ropa or "JefeAlba")
M.modulo("ReplicatedStorage/Compartido/Config").Enemigos[tipo].velocidad = 0
local base = BASES[tipo] * M.CFrame.Angles(0, math.rad(num("giro", 0)), 0)
local frente = base:VectorToWorldSpace(v3(0, 0, 1))
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do
	if x.tipo == tipo then m = x end
end
-- mientras se acomoda todo, el jefe no hace nada por su cuenta
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
for lista, ataques in suyos do
	for i in ataques do
		Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end
	end
end
local alerta = Plan.alerta
if D.que ~= "alerta" then Plan.alerta = function() end end
local camara, reloj = M.camino(D.cam or "0:4,5,44>0,14,0:70"), 0
M.camaraDe[j] = function()
	local o, q = camara(reloj)
	return M.CFrame.lookAt(base * o, base * q)
end
local px, pz = dos(D.donde, 4, 27)
local function sitio()
	local p = base * v3(px, 0, pz)
	teletransportar(j, p.X, p.Z)
	mirar(j, base * v3(0, 8, 0))
end
sitio()
M.avanzar(3)
local lista, i = string.match(D.que or "quieto", "^(%a+)(%d*)$")
M.lanzarEn("servidor", function()
	if (lista == "furia" or D.furia) and m.fase ~= 2 then
		m.fase = 2
		m.raiz:SetAttribute("Fase", 2)
	end
	if tipo == "JefeDios" and m.fase == 2 then m.raiz:SetAttribute("Noche", true) end
	local p = base * v3(0, 0, 0)
	m.pos, m.mira = v3(p.X, m.pos.Y, p.Z), frente
	m.ocupado, m.carga, m.listo = 0, nil, 1e9
end)
sitio()
M.avanzar(1.6)
M.grabando = true
M.avanzar(0.4)
M.lanzarEn("servidor", function()
	if lista == "alerta" then
		alerta(m, M.tiempo())
	elseif lista == "fase" then
		m.fase = 2
		Plan.cambio(m, M.tiempo())
	elseif lista == "muerte" then
		m.entidad.invulnerable = 0
		m.entidad.quitarVida(1e6, nil, "Espada")
	elseif suyos[lista] then
		suyos[lista][tonumber(i)](m, J.posicion(j), M.tiempo(), lista == "furia")
	end
	m.listo = 1e9
end)
if D.corre then
	local cx, cz = dos(D.corre, 0, 0)
	robots[j].destino, robots[j].cerca = base * v3(cx, 0, cz), 2
end
local de = num("de", 0.2)
M.avanzar(de)
if D.ataca then atacar(j, tonumber(D.ataca), "arma") end
M.filma(j, de, num("a", 2.2), num("cps", 30), function(t)
	reloj = t
	local o, q, campo = camara(t)
	return base * o, base * q, campo
end)
fin()
