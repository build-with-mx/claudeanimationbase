-- MINUTOS: 9
-- Una toma de video: varios cazadores juntos contra un jefe (ver video/LEEME.md).
-- datos: tipo=JefeFenix · que=calma4 | furiaN | quieto · giro · de a cps cam (como en video-jefe)
--   gente=ropa:reliquia:x:z:ataque:cuando+… (hasta cuatro; ataque 0 = sólo está ahí)
local D = M.datos
local function num(k, x) return tonumber(D[k]) or x end
local tipo = D.tipo or "JefeFenix"
local NOMBRES, NIVELES = { "Ana", "Leo", "Luna", "Max" }, { 41, 36, 38, 33 }
local PIEL = { { 226, 178, 142 }, { 150, 102, 72 }, { 242, 206, 176 }, { 108, 72, 52 } }
local TELA = { { 44, 40, 84 }, { 26, 74, 66 }, { 108, 40, 44 }, { 66, 44, 92 } }
local gente = {}
for _, x in string.split(D.gente or "JefeAlba:Hielo:0:29:2:0.5+JefeDragon:Rayo:-5.6:26:1:0.2+JefeFaraon:Fuego:5.6:26:1:0.9", "+") do
	local p = string.split(x, ":")
	table.insert(gente, { ropa = p[1], arma = p[2], x = tonumber(p[3]), z = tonumber(p[4]), ataque = tonumber(p[5]), cuando = tonumber(p[6]) })
end
vestir(tipo)
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Familias = M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias
local Plan = M.modulo("ServerScriptService/Juego/Jefes")[tipo]
M.workspace.CurrentCamera.ViewportSize = { X = num("ancho", 540), Y = num("alto", 960) }
M.modulo("ReplicatedStorage/Compartido/Config").Enemigos[tipo].velocidad = 0
Plan.alerta = function() end
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
for lista, ataques in suyos do
	for i in ataques do
		Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end
	end
end
for i, g in gente do
	g.j = M.entrar(NOMBRES[i], 70 + i)
	robot(g.j)
end
M.avanzar(4)
for i, g in gente do
	local e = J.estado(g.j)
	e.entidad.invulnerable = 1e9
	e.partida.nivel = NIVELES[i]
	darReliquia(g.j, g.arma, 6, 40, 0)
	M.disfraza(g.j, g.ropa, PIEL[i], TELA[i])
end
local base = BASES[tipo] * M.CFrame.Angles(0, math.rad(num("giro", 0)), 0)
local camara, reloj = M.camino(D.cam or "0:0,5,47>0,13,0:72"), 0
for _, g in gente do
	M.camaraDe[g.j] = function()
		local o, q = camara(reloj)
		return M.CFrame.lookAt(base * o, base * q)
	end
end
local function sitios()
	for _, g in gente do
		local p = base * v3(g.x, 0, g.z)
		teletransportar(g.j, p.X, p.Z)
		mirar(g.j, base * v3(g.x * 0.5, 8, 0))
	end
end
sitios()
M.avanzar(3)
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do
	if x.tipo == tipo then m = x end
end
local lista, n = string.match(D.que or "calma4", "^(%a+)(%d*)$")
M.lanzarEn("servidor", function()
	if (lista == "furia" or D.furia) and m.fase ~= 2 then
		m.fase = 2
		m.raiz:SetAttribute("Fase", 2)
	end
	local p = base * v3(0, 0, 0)
	m.pos, m.mira = v3(p.X, m.pos.Y, p.Z), base:VectorToWorldSpace(v3(0, 0, 1))
	m.ocupado, m.carga, m.listo = 0, nil, 1e9
end)
sitios()
M.avanzar(1.6)
M.grabando = true
M.avanzar(0.4)
local yo = gente[1].j
M.lanzarEn("servidor", function()
	if suyos[lista] then suyos[lista][tonumber(n)](m, J.posicion(yo), M.tiempo(), lista == "furia") end
	m.listo = 1e9
end)
-- cada quien lanza su ataque cuando le toca
local t = 0
local function paso(dt)
	local hasta = t + dt
	while t < hasta - 1e-6 do
		for _, g in gente do
			if not g.ya and t >= g.cuando then
				g.ya = true
				local e = J.estado(g.j)
				e.energia, e.recargas = 200, {}
				if g.ataque > 0 then atacar(g.j, g.ataque, Familias[g.arma].tipo) end
			end
		end
		M.avanzar(1 / 30 - 1e-4)
		t += 1 / 30
	end
end
local de = num("de", 0.2)
paso(de)
M.filma(yo, de, num("a", 2.2), num("cps", 30), function(x)
	reloj = x
	local o, q, campo = camara(x)
	return base * o, base * q, campo
end, paso)
fin()
