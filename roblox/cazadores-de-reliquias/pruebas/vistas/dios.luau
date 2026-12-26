-- El Dios Olvidado: lo que hace sin atacar (dormido, despertar, estar, deslizarse) en tiras de fotos. Sus ataques se ven con la vista
-- «pelea» (--dato tipo=JefeDios --dato que=calma1 …). Necesita su modelo en .herramientas/mallas.
--   simular.py … dios --vista [--dato que=dormido,alerta] [--dato fino=0] [--dato ancho=520] [--dato n=6 --dato cada=0.2 --dato desde=0.5]
-- `que`: cuáles tiras; sin él, todas. `fino=0`: sin plaza (más rápido, para ver sólo el movimiento).
local D = M.datos
local QUE = if D.que then string.split(D.que, ",") else {}
local ANCHO = tonumber(D.ancho) or 520
if D.fino == "0" then vestir() M.ponerModelos({ JefeDios = piezasDe("JefeDios") }) else vestir("JefeDios") end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeDios
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
local alerta = Plan.alerta
Plan.alerta = function() end -- que no despierte hasta que se le pida
for _, lista in { Plan.calma, Plan.furia } do
	for i in lista do lista[i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end
end
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = ANCHO, Y = ANCHO * 5 // 8 }
J.estado(j).entidad.invulnerable = 1e9
local info = Config.Enemigos.JefeDios
local VEL = info.velocidad
info.velocidad = 0
local base = BASES.JefeDios
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeDios" then m = x end end
m.listo = 1e9
-- Las medidas van desde donde empieza: `a` al frente (hacia donde mira), `l` a su derecha.
local O = v3(0, 0, 0) -- desde dónde se mide: donde está él
local function en(a, alto, l) return base * (O + v3(-l, alto, a)) end
local function aqui() local p = base:PointToObjectSpace(m.pos) O = v3(p.X, 0, p.Z) end
local function sitio(a, l) local p = en(a, 0, l) teletransportar(j, p.X, p.Z) mirar(j, en(0, 10, 0)) end
local function servidor(f) M.lanzarEn("servidor", f) end
local function foto(nombre, cam)
	local o = if cam.sigue then base:PointToObjectSpace(v3(m.pos.X, base.Position.Y, m.pos.Z)) else v3(0, 0, 0)
	local de, a2 = en(cam[1][1], cam[1][2], cam[1][3]) + base:VectorToWorldSpace(o), en(cam[2][1], cam[2][2], cam[2][3]) + base:VectorToWorldSpace(o)
	M.foto({ nombre = nombre, de = j, cam = { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, campo = cam[3] or 60, lejos = 420 })
end
local function quiere(nombre) return #QUE == 0 or table.find(QUE, nombre) ~= nil end
local AQUI = { 26, 4 }
local function tira(nombre, cuantas, cada, desde, lanza, cam, donde, jefeEn)
	if not quiere(nombre) then return end
	cuantas, cada, desde = tonumber(D.n) or cuantas, tonumber(D.cada) or cada, tonumber(D.desde) or desde
	O = v3(0, 0, 0)
	local p = en((jefeEn or { 0, 0 })[1], 0, (jefeEn or { 0, 0 })[2])
	O = base:PointToObjectSpace(p)
	servidor(function()
		m.pos, m.mira = v3(p.X, m.pos.Y, p.Z), base:VectorToWorldSpace(v3(0, 0, 1))
		m.ocupado, m.listo = 0, 1e9
	end)
	sitio((donde or AQUI)[1], (donde or AQUI)[2])
	M.avanzar(2.2)
	if lanza then lanza() end
	if desde > 0 then M.avanzar(desde) end
	for i = 1, cuantas do
		foto(`{nombre}-{string.format("%02d", i)}`, cam)
		M.avanzar(cada)
		m.listo = 1e9
	end
	M.avanzar(1)
end
local FRENTE = { { 36, 15, 7 }, { 0, 13, 0 }, 62 }
local LADO = { { 6, 14, 50 }, { 2, 13, 0 }, 62 }
local MEDIA = { { 34, 20, 26 }, { 0, 12, 0 }, 66 }
local ALTA = { { 22, 52, 22 }, { 0, 4, 0 }, 66 }
local CERCA = { { 21, 14, 9 }, { 0, 12, 0 }, 60 }
-- desde donde juega alguien: la cámara 21 atrás y 14 arriba, como al entrar con un jefe
local function jugador(a, l) return { { a + 21, 14, l + 2 }, { a - 14, 7, l }, 70 } end
local function con(cam, mas) local c = table.clone(cam) for k, x in mas do c[k] = x end return c end

-- antes de que nadie entre: la estatua dormida, en su trono
aqui()
sitio(40, 6)
for _ = 1, 8 do M.avanzar(0.25) m.listo = 1e9 end
if quiere("dormido") then
	for i, cam in { FRENTE, MEDIA, LADO, CERCA, ALTA, jugador(40, 6) } do foto(`dormido-0{i}`, cam) M.avanzar(0.7) m.listo = 1e9 end
end
local function despierta() servidor(function() alerta(m, M.tiempo()) m.listo = 1e9 end) end
if quiere("alerta") then
	despierta()
	for i = 1, 30 do foto(`alerta-{string.format("%02d", i)}`, FRENTE) M.avanzar(0.1) m.listo = 1e9 end
else
	despierta()
end
M.avanzar(4)
m.listo = 1e9
local function camina() info.velocidad = VEL servidor(function() m.listo = 1e9 end) end
local function movimientos(x)
	tira("reposo" .. x, 12, 0.35, 0, nil, FRENTE)
	tira("reposo-media" .. x, 8, 0.35, 0, nil, MEDIA)
	tira("reposo-lado" .. x, 8, 0.35, 0, nil, LADO)
	tira("reposo-cerca" .. x, 8, 0.3, 0, nil, CERCA)
	tira("reposo-suya" .. x, 6, 0.4, 0, nil, jugador(26, 4))
	tira("mira" .. x, 10, 0.3, 0.1, function() sitio(14, -30) end, FRENTE, { 14, 30 }) -- quien pelea se le cruza al otro lado
	tira("desliza" .. x, 20, 0.12, 0.3, camina, con(LADO, { sigue = true }), { 70, 0 }, { -20, 0 })
	info.velocidad = 0
	tira("desliza-media" .. x, 16, 0.15, 0.3, camina, con(MEDIA, { sigue = true }), { 70, 0 }, { -20, 0 })
	info.velocidad = 0
	tira("frena" .. x, 16, 0.12, 0.1, function() info.velocidad = 0 servidor(function() m.listo = 1e9 end) end, con(LADO, { sigue = true }), nil, nil)
	tira("desliza-suya" .. x, 10, 0.2, 0.3, camina, jugador(70, 0), { 70, 0 }, { -20, 0 })
	info.velocidad = 0
end
movimientos("")
if D.furia == "1" or quiere("reposo2") or quiere("desliza2") or quiere("reposo-suya2") or quiere("reposo-media2") or quiere("mira2") then
	servidor(function() m.fase = 2 m.raiz:SetAttribute("Fase", 2) m.raiz:SetAttribute("Noche", true) m.listo = 1e9 end)
	M.avanzar(3)
	movimientos("2")
end
fin()
