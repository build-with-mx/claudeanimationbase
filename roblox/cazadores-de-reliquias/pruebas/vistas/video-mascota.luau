-- MINUTOS: 9
-- Una toma de video con las mascotas (ver video/LEEME.md).
-- datos: que=nace (el jefe cae y su cría sale de ahí y corre al cazador; el segundo 0 es cuando lo vence) | retrato (la cría y, atrás, su jefe) | paseo (corre contigo) | pega (contra un jefe) | todas
--   cual=JefePiedra (de quién es la cría) · n=1 (cuántas veces le ganó a su jefe: 15 = nivel 5) · jefe=JefeDragon (nace, pega) · giro=180 (voltea la arena)
--   donde=x,z (el cazador; con un jefe, él está en 0,0 y mira hacia +z) · corre=x,z · lugar=118,110 y cielo=Cima (paseo, todas) · rumbo=0 (paseo y todas: hacia dónde, en grados)
--   ropa=JefeAlba · arma=Espada · ataca=4@0.6+1@1.4 (qué ataque y en qué segundo de la toma) · golpe=0.2 (pega: cuándo le da el cazador; la cría va detrás) · brinca=0.1 (retrato: cuándo brinca de gusto)
--   sigue=0.8 (nace, pega: cuánto se va la mirada tras la cría)
--   de=0 a=2 cps=30 · ancho=540 alto=960 · cam=t:x,y,z>x,y,z:campo|t:…  medida desde el jefe (nace, pega), la cría que corre (paseo: hacia −z) o el lugar (todas)
local D = M.datos
local function num(k, x) return tonumber(D[k]) or x end
local function dos(t, x, z)
	local p = string.split(t or `{x},{z}`, ",")
	return tonumber(p[1]), tonumber(p[2])
end
local que, cual = D.que or "paseo", D.cual or "JefePiedra"
local tipo = D.jefe or cual
local CRIAS = { JefePiedra = "CriaPiedra", JefeAlba = "CriaAlba", JefeFaraon = "CriaFaraon", JefeAutomata = "CriaAutomata", JefeGuerra = "CriaGuerra", JefeFenix = "CriaFenix", JefeLeviatan = "CriaLeviatan", JefeDragon = "CriaDragon", JefeDios = "CriaDios" }
if que == "todas" or que == "paseo" then
	local todos = { D.ropa or "JefeAlba" }
	for jefe, x in CRIAS do if que == "todas" or jefe == cual then table.insert(todos, x) end end
	if D.cielo and string.find(D.cielo, "^Jefe") then table.insert(todos, D.cielo) end
	M.CIELOS = { "Nieve", "Ruinas", "Alba", "Cima", "Nido", "Abismo", "Fundicion", "Guerra", "Atrio", "Selva" }
	vestir(table.unpack(todos))
else
	vestir(tipo, CRIAS[cual], D.ropa or "JefeAlba")
end
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local C = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Mascotas = M.modulo("ReplicatedStorage/Compartido/Mascotas")
local Relieve = M.modulo("ReplicatedStorage/Compartido/Relieve")
M.workspace.CurrentCamera.ViewportSize = { X = num("ancho", 540), Y = num("alto", 960) }
for _, x in Config.Enemigos do x.alerta = 0 end
local j = M.entrar("Ana")
robot(j)
M.avanzar(3.5)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
e.partida.mision, e.partida.novedades = mision("fin"), 99 -- (sin el rastro dorado ni la nota de novedades)
e.partida.nivel = 50
J.publicar(e)
darReliquia(j, D.arma or "Espada", num("rareza", 6), 40, num("rework", 2))
M.disfraza(j, D.ropa or "JefeAlba")
local function llevar(n)
	e.partida.vencidos[cual] = n
	e.partida.mascota = if n then cual else ""
	M.lanzarEn("servidor", function() J.cambiaronRunas(e) end)
end
local function suya() -- el cuerpo de la cría en la pantalla del cazador
	local f
	for _, x in M.workspace:GetChildren() do if x.Name == "Efectos" and x.d.lado == j then f = x end end
	local m = f and f:FindFirstChild(CRIAS[cual])
	return m and m:FindFirstChild("UpperTorso")
end
local camino, reloj = M.camino(D.cam or "0:4,5,44>0,14,0:70"), 0
local ataques = {}
for _, x in string.split(D.ataca or "", "+") do
	local i, cuando = string.match(x, "^(%d)@([%d%.]+)$")
	if i then table.insert(ataques, { i = tonumber(i), cuando = tonumber(cuando) }) end
end
local familia = M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias[D.arma or "Espada"]
local de = num("de", 0)
local t = 0
local cada = nil -- lo que haya que hacer en cada paso
local function paso(dt)
	local hasta = t + dt
	while t < hasta - 1e-6 do
		for _, a in ataques do
			if not a.ya and t >= a.cuando then
				a.ya = true
				e.energia, e.recargas = 200, {}
				atacar(j, a.i, familia.tipo)
			end
		end
		if cada then cada(t) end
		M.avanzar(1 / 30 - 1e-4)
		t += 1 / 30
	end
end
local function filma(camara)
	M.camaraDe[j] = function()
		local o, q = camara(reloj)
		return M.CFrame.lookAt(o, q)
	end
	M.filma(j, de, num("a", 2), num("cps", 30), function(x)
		reloj = x
		return camara(x)
	end, paso)
	fin()
end

-- Una cría que no es de nadie, para acomodarla donde haga falta: sus pies en `p`, viendo hacia `cf`, y el gesto que haga (`feliz`, `mira`, `sacude`, `eh`, `ataca`).
local sueltas = {}
local function suelta(jefe, cf, flota, desfase)
	M.lanzarEn(j, function()
		local Crias, Titere = M.modulo("Players/Ana/PlayerScripts/Crias"), M.modulo("Players/Ana/PlayerScripts/Titere")
		local f = Mascotas.Todas[jefe]
		local molde = M.juego:GetService("ReplicatedStorage").Cuerpos:FindFirstChild(f.modelo)
		local papel = Crias.papel(f.modo, f.ataque)
		local m, tt = Crias.armar(molde, f.alto, Mascotas.crece(num("n", 15)), papel.andar)
		m.Parent = M.workspace
		local s = { m = m, t = tt, cf = cf + v3(0, f.sube + (flota or 0), 0), Titere = Titere,
			gestos = { feliz = papel.feliz, mira = papel.curiosea[1], sacude = papel.curiosea[2], eh = papel.curiosea[3], ataca = papel.ataca } }
		for _ = 1, 1 + (desfase or 0) do Titere.paso(tt, s.cf, 0, 1 / 30, {}, {}) end -- cada quien a su tiempo
		sueltas[jefe] = s
	end)
end
local function gesto(jefe, cual)
	M.lanzarEn(j, function()
		local s = sueltas[jefe]
		s.Titere.hacer(s.t, s.gestos[cual], nil, 0.1)
	end)
end
local function mueveSueltas()
	M.lanzarEn(j, function()
		for _, s in sueltas do
			local partes, cfs = {}, {}
			s.Titere.paso(s.t, s.cf, 0, 1 / 30, partes, cfs)
			for i, x in partes do x.CFrame = cfs[i] end
		end
	end)
end

if que == "nace" or que == "pega" or que == "retrato" then
	Config.Enemigos[tipo].velocidad = 0
	local base = BASES[tipo] * M.CFrame.Angles(0, math.rad(num("giro", 0)), 0)
	local frente = base:VectorToWorldSpace(v3(0, 0, 1))
	local m
	for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == tipo then m = x end end
	local Plan = M.modulo("ServerScriptService/Juego/Jefes")[tipo]
	for _, lista in { "calma", "furia" } do for i in Plan[lista] do Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end end
	Plan.alerta = function() end
	local px, pz = dos(D.donde, 4, 27)
	local function sitio()
		local p = base * v3(px, 0, pz)
		teletransportar(j, p.X, p.Z)
		mirar(j, base * v3(0, 8, 0))
	end
	local function quieto()
		local p = base * v3(0, 0, 0)
		m.pos, m.mira, m.listo = v3(p.X, m.pos.Y, p.Z), frente, 1e9
	end
	local sigue = num("sigue", 0) -- cuánto se va la mirada de la cámara tras la cría
	local function camara(x)
		local o, q, campo = camino(x)
		o, q = base * o, base * q
		local p = if sigue > 0 then suya() else nil
		if p and p.Position.Y > 0 then q += (p.Position - q) * sigue end
		return o, q, campo
	end
	M.camaraDe[j] = function()
		local o, q = camara(0)
		return M.CFrame.lookAt(o, q)
	end
	if que == "pega" then llevar(num("n", 15)) end
	sitio()
	M.avanzar(8)
	quieto()
	sitio()
	M.avanzar(1.6)
	quieto()
	M.grabando = true
	M.avanzar(0.4)
	if D.corre then
		local cx, cz = dos(D.corre, 0, 0)
		robots[j].destino, robots[j].cerca = base * v3(cx, 0, cz), 1
	end
	if que == "nace" then
		M.lanzarEn("servidor", function()
			m.entidad.invulnerable = 0
			m.entidad.quitarVida(1e9, e.entidad, D.arma or "Espada")
		end)
	else
		m.vida, m.vidaMax = 1e9, 1e9
		local golpe, brinca = if que == "pega" then num("golpe", 0.2) else nil, tonumber(D.brinca)
		if que == "retrato" then
			local ax, az = dos(D.cria, 0, 34)
			local p = base * v3(ax, 0, az)
			suelta(cual, M.CFrame.lookAt(p, p + frente) * M.CFrame.Angles(0, math.rad(num("ladea", 0)), 0), num("alza", 0))
		end
		cada = function(x)
			quieto()
			if brinca and x >= brinca then
				brinca = nil
				gesto(cual, D.gesto or "feliz")
			end
			mueveSueltas()
			if golpe and x >= golpe then
				golpe = nil
				M.lanzarEn("servidor", function() C.golpear(e.entidad, m.entidad, 5, { familia = D.arma or "Espada", rareza = 3, fuerza = 1 }) end)
			end
		end
	end
	paso(de)
	filma(camara)
	return
end

local X, Z = dos(D.lugar, 118, 110)
local rumbo = math.rad(num("rumbo", 0))
local gira = M.CFrame.Angles(0, rumbo, 0)
local function clima()
	if D.cielo then M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Cine").clima(Config.Climas[D.cielo], 0) end) end
end
if que == "paseo" then
	llevar(num("n", 15))
	teletransportar(j, X, Z)
	local lejos = gira * v3(0, 0, -200)
	mirar(j, v3(X, 3, Z) + lejos)
	local function base()
		local r = raiz(j).Position
		local s = suya()
		local p = if s then s.Position else r + gira * v3(-4.9, 0, -1.3)
		return M.CFrame.new(p.X, math.max(0, Relieve.piso(p.X, p.Z)), p.Z) * gira
	end
	local function camara(x)
		local o, q, campo = camino(x)
		local b = base()
		return b * o, b * q, campo
	end
	M.camaraDe[j] = function()
		local o, q = camara(0)
		return M.CFrame.lookAt(o, q)
	end
	M.avanzar(2.5)
	clima()
	M.avanzar(3)
	M.grabando = true
	robots[j].destino, robots[j].cerca = v3(X, 0, Z) + lejos, 1
	M.avanzar(num("antes", 0.9))
	paso(de)
	if D.dice then
		local s, r = suya(), raiz(j).Position
		print("DICE", atr(j, "Mascota"), s and tostring(s.Position - r) or "sin cria", tostring(r))
	end
	filma(camara)
	return
end

-- las nueve con su cazador
e.partida.mascota = ""
M.lanzarEn("servidor", function() J.cambiaronRunas(e) end)
local base = M.CFrame.new(X, 0, Z) * gira
local px, pz = dos(D.donde, 0, 3)
local function sitio()
	local p = base * v3(px, 0, pz)
	teletransportar(j, p.X, p.Z)
	mirar(j, base * v3(px, 3, -60))
end
sitio()
local function camara(x)
	local o, q, campo = camino(x)
	return base * o, base * q, campo
end
M.camaraDe[j] = function()
	local o, q = camara(0)
	return M.CFrame.lookAt(o, q)
end
M.avanzar(2.5)
clima()
M.avanzar(3)
sitio()
-- { a un lado (+x: a la izquierda de la imagen), atrás (−z: hacia la cámara), cuánto flota, cuándo brinca de gusto }
local LUGAR = {
	JefeFenix = { 3.5, -5, 0, 0.9 }, JefeAutomata = { 0.1, -4.4, 0, 1.4 }, JefePiedra = { -3.4, -5, 0, 0.5 },
	JefeFaraon = { 5.7, -0.4, 0, 0.7 }, JefeGuerra = { -5.6, -0.4, 0, 1.8 },
	JefeLeviatan = { 4, 4, 2.6, 1.6 }, JefeAlba = { -3.9, 4, 2.4, 1.1 },
	JefeDragon = { 6.4, 5, 6, 0.3 }, JefeDios = { -6.2, 5, 5.6, 2.1 },
}
local n = 0
for jefe, l in LUGAR do
	local q = base * v3(l[1], 0, l[2])
	local y = math.max(0, Relieve.tapa(q.X, q.Z))
	suelta(jefe, M.CFrame.new(q.X, y, q.Z) * M.CFrame.Angles(0, rumbo - math.rad(l[1] * 2.2), 0), l[3], n * 11)
	n += 1
end
cada = function(x)
	for jefe, l in LUGAR do
		if l[4] and x >= l[4] then
			l[4] = nil
			gesto(jefe, "feliz")
		end
	end
	mueveSueltas()
end
M.grabando = true
t = -1
paso(1)
t = 0
paso(de)
filma(camara)
