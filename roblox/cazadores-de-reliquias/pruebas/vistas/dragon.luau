-- El Dragón de Jade: cada movimiento en una tira de fotos, con sus avisos y sus golpes de verdad.
-- Necesita su modelo en .herramientas/mallas (lo hace el taller).
--   simular.py … dragon --vista [--dato que=zarpazo,aliento] [--dato fino=0] [--dato ancho=520] [--dato n=6 --dato cada=0.2 --dato desde=0.5]
-- `que`: cuáles tiras; sin él, todas. `fino=0`: con sus piezas en bloques y sin patio (mucho más rápido, para ver sólo el movimiento).
local D = M.datos
local QUE = if D.que then string.split(D.que, ",") else {}
local FINO = D.fino ~= "0"
local ANCHO = tonumber(D.ancho) or 520
if FINO then vestir("JefeDragon") else M.ponerModelos({ JefeDragon = piezasDe("JefeDragon") }) end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeDragon
local alerta = Plan.alerta
Plan.alerta = function() end -- que no despierte hasta que se le pida
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = ANCHO, Y = ANCHO * 10 // 13 }
J.estado(j).entidad.invulnerable = 1e9
local info = Config.Enemigos.JefeDragon
local VEL = info.velocidad
info.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeDragon" then m = x end end
local C = v3(BASES.JefeDragon.X, 0, BASES.JefeDragon.Z)
m.listo = 1e9 -- nada de atacar hasta que se le pida
-- Las medidas van desde el centro del patio: `a` al frente (hacia donde mira al empezar), `l` a su derecha.
local function en(a, alto, l) return C + v3(-l, alto, a) end
local function sitio(a, l) local p = en(a, 0, l) teletransportar(j, p.X, p.Z) mirar(j, C + v3(0, 12, 0)) end
local function servidor(f) M.lanzarEn("servidor", f) end
local AQUI = { 30, 4 }
local function enLaCabeza(r) return M.CFrame.new(r.Position + v3(0, 1.5, 0)) end
M.camaraDe[j] = enLaCabeza
-- Una cámara: { desde (a, alto, l), hacia (a, alto, l), campo }. Con `sigue`, las dos van con él.
local function foto(nombre, cam)
	local o = if cam.sigue then v3(m.pos.X, 0, m.pos.Z) - C else v3(0, 0, 0)
	local de, a2 = en(cam[1][1], cam[1][2], cam[1][3]) + o, en(cam[2][1], cam[2][2], cam[2][3]) + o
	M.foto({ nombre = nombre, de = j, cam = { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, campo = cam[3] or 60, lejos = 420 })
end
local function quiere(nombre) return #QUE == 0 or table.find(QUE, nombre) ~= nil end
local function tira(nombre, cuantas, cada, desde, lanza, cam, donde, jefeEn)
	if not quiere(nombre) then return end
	cuantas, cada, desde = tonumber(D.n) or cuantas, tonumber(D.cada) or cada, tonumber(D.desde) or desde
	local p = en((jefeEn or { 0, 0 })[1], 0, (jefeEn or { 0, 0 })[2])
	m.pos, m.mira = v3(p.X, m.pos.Y, p.Z), v3(0, 0, 1)
	m.ocupado, m.listo = 0, 1e9
	sitio((donde or AQUI)[1], (donde or AQUI)[2])
	M.camaraDe[j] = if cam.suya then nil else enLaCabeza
	M.avanzar(2.2)
	if lanza then lanza() end
	if desde > 0 then M.avanzar(desde) end
	for i = 1, cuantas do
		foto(`{nombre}-{string.format("%02d", i)}`, cam)
		M.avanzar(cada)
		m.listo = 1e9
	end
	M.avanzar(1.5)
end
local function ataque(lista, i, furia)
	return function()
		servidor(function()
			Plan[lista][i](m, J.posicion(j), M.tiempo(), furia or false)
			m.listo = 1e9
		end)
	end
end
local function gesto(nombre, segundos) -- lo que no sale de su plan: una campana, la perla rajada
	return function()
		servidor(function()
			M.modulo("ServerScriptService/Juego/Tacticas").anunciar(m, nombre, segundos)
			m.ocupado, m.listo = M.tiempo() + segundos + 1, 1e9
		end)
	end
end
local FRENTE = { { 58, 17, 12 }, { 0, 14, 0 }, 62 } -- desde donde llega quien pelea, un poco a un lado
local LADO = { { 4, 15, 62 }, { 2, 13, 0 }, 64 }
local MEDIA = { { 34, 20, 38 }, { 4, 10, 0 }, 72 }
local LEJOS = { { 26, 34, 46 }, { 0, 6, 0 }, 74 }
local ALTA = { { 20, 62, 26 }, { 0, 0, 0 }, 72 }
local ATRAS = { { -30, 22, 34 }, { 0, 10, 0 }, 74 }
local CERCA = { { 40, 12, 14 }, { 10, 19, 0 }, 62 }
-- desde donde juega alguien: la cámara a su espalda, como en el juego
local function jugador(a, l) return { { a + 14, 10.5, l + 2 }, { a - 14, 7, l - 1 }, 70, suya = true } end
local function con(cam, mas) local c = table.clone(cam) for k, x in mas do c[k] = x end return c end

-- antes de que nadie entre: la estatua dormida
sitio(40, 6)
for _ = 1, 8 do M.avanzar(0.25) m.listo = 1e9 end
if quiere("dormido") then
	for i, cam in { MEDIA, LADO, ALTA, jugador(40, 6) } do foto(`dormido-0{i}`, cam) M.avanzar(0.6) m.listo = 1e9 end
end
-- alguien entra
servidor(function() alerta(m, M.tiempo()) m.listo = 1e9 end)
for i = 1, 30 do
	if quiere("alerta") then foto(`alerta-{string.format("%02d", i)}`, MEDIA) end
	M.avanzar(0.1)
	m.listo = 1e9
end
if quiere("alerta-suya") then -- otra vez, como lo ve quien llega
	servidor(function() Plan.vuelve(m) end)
	M.avanzar(24)
	M.camaraDe[j] = nil
	servidor(function() alerta(m, M.tiempo()) m.listo = 1e9 end)
	for i = 1, 20 do foto(`alerta-suya-{string.format("%02d", i)}`, jugador(40, 6)) M.avanzar(0.15) m.listo = 1e9 end
end
M.avanzar(2)
tira("reposo", 12, 0.35, 0, nil, MEDIA)
tira("reposo-lado", 8, 0.35, 0, nil, LADO)
tira("reposo-frente", 6, 0.35, 0, nil, FRENTE)
tira("reposo-cerca", 8, 0.25, 0, nil, CERCA)
tira("reposo-suya", 6, 0.4, 0, nil, jugador(30, 4))
tira("mira", 8, 0.4, 0.2, function() sitio(20, -34) end, MEDIA, { 20, 34 }) -- quien pelea se le cruza al otro lado
-- camina: quien pelea lejos y él persiguiéndolo
local function camina() info.velocidad = VEL servidor(function() m.listo = 1e9 end) end
tira("paso", 24, 0.1, 0.8, camina, con(LADO, { sigue = true }), { 66, 0 }, { -30, 0 })
info.velocidad = 0
tira("paso-alta", 16, 0.15, 0.8, camina, con(ALTA, { sigue = true }), { 66, 0 }, { -30, 0 })
info.velocidad = 0
tira("paso-suya", 12, 0.2, 0.6, camina, jugador(66, 0), { 66, 0 }, { -30, 0 })
info.velocidad = 0
tira("vuelta", 16, 0.15, 0.1, function() sitio(6, 44) end, ALTA) -- gira en su lugar: también da pasos
tira("zarpazo", 30, 0.08, 0.05, ataque("calma", 1), MEDIA)
tira("zarpazo-lado", 24, 0.1, 0.05, ataque("calma", 1), con(LADO, { sigue = true }))
tira("zarpazo-golpe", 20, 0.05, 0.6, ataque("calma", 1), MEDIA)
tira("zarpazo-suya", 16, 0.16, 0.2, ataque("calma", 1), jugador(30, 4))
tira("cristales", 24, 0.1, 0.05, ataque("calma", 2), MEDIA, { 44, 4 })
tira("cristales-suya", 12, 0.2, 0.2, ataque("calma", 2), jugador(44, 4), { 44, 4 })
tira("aliento", 30, 0.16, 0.05, ataque("calma", 3), MEDIA, { 44, 4 })
tira("aliento-lado", 20, 0.22, 0.05, ataque("calma", 3), LADO, { 44, 4 })
tira("aliento-alta", 16, 0.25, 0.6, ataque("calma", 3), ALTA, { 44, 4 })
tira("aliento-suya", 16, 0.25, 0.2, ataque("calma", 3), jugador(44, 4), { 44, 4 })
tira("jadea", 8, 0.3, 2.7, ataque("calma", 3), con(LADO, { { 14, 9, 44 }, { 14, 7, 0 } }), { 44, 4 })
tira("coletazo", 30, 0.08, 0.05, ataque("calma", 4), ALTA)
tira("coletazo-media", 24, 0.1, 0.3, ataque("calma", 4), LEJOS)
tira("coletazo-golpe", 20, 0.05, 0.85, ataque("calma", 4), ALTA)
tira("maza", 24, 0.14, 1.5, ataque("calma", 4), LEJOS)
tira("maza-atras", 16, 0.2, 1.5, ataque("calma", 4), ATRAS)
tira("maza-suya", 16, 0.22, 1.2, ataque("calma", 4), jugador(30, 4))
tira("salto", 30, 0.08, 0.3, ataque("calma", 5), con(LADO, { { 8, 16, 50 }, { 20, 10, 0 }, 80 }), { 40, 0 })
tira("salto-media", 24, 0.14, 0.2, ataque("calma", 5), LEJOS, { 40, 0 })
tira("salto-suya", 16, 0.2, 0.3, ataque("calma", 5), jugador(40, 0), { 40, 0 })
tira("atras", 20, 0.08, 0.2, ataque("calma", 3), con(LADO, { { -6, 16, 70 }, { -6, 12, 0 } }), { 14, 2 })
tira("aturdido", 24, 0.16, 0.05, gesto("aturdido", 2.6), MEDIA)
tira("aturdido-lado", 12, 0.3, 0.2, gesto("aturdido", 2.6), con(LADO, { { 12, 12, 52 }, { 12, 8, 0 } }))
local function cambiar() servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end
tira("fase", 30, 0.14, 0.05, cambiar, MEDIA)
if m.fase == 1 then tira("fase-cerca", 20, 0.1, 0.7, cambiar, CERCA) end
if m.fase == 1 then tira("fase-suya", 16, 0.25, 0.1, cambiar, jugador(30, 4)) end
if m.fase == 1 then cambiar() end
M.avanzar(6)
m.listo = 1e9
tira("reposo2", 12, 0.3, 0, nil, MEDIA)
tira("reposo2-lado", 8, 0.3, 0, nil, LADO)
tira("reposo2-suya", 6, 0.4, 0, nil, jugador(30, 4))
tira("paso2", 20, 0.1, 0.8, camina, con(LADO, { sigue = true }), { 66, 0 }, { -30, 0 })
info.velocidad = 0
tira("zarpazo2", 30, 0.08, 0.05, ataque("furia", 1, true), MEDIA)
tira("perla", 30, 0.25, 0.05, ataque("furia", 2, true), LEJOS)
tira("perla-suya", 16, 0.4, 0.3, ataque("furia", 2, true), jugador(30, 4))
tira("desplome", 30, 0.2, 1.5, function() ataque("furia", 2, true)() M.avanzar(1.5) gesto("desplome", 4)() end, MEDIA)
tira("salto2", 20, 0.1, 0.3, ataque("furia", 3, true), LEJOS, { 40, 0 })
tira("aliento2", 30, 0.2, 0.3, ataque("furia", 5, true), ALTA, { 44, 4 })
tira("coletazo2", 30, 0.1, 0.4, ataque("furia", 6, true), ALTA)
tira("espiritu", 30, 0.1, 0.05, ataque("furia", 7, true), MEDIA, { 44, 4 })
tira("espiritu-suya", 16, 0.2, 0.2, ataque("furia", 7, true), jugador(44, 4), { 44, 4 })
tira("caida", 30, 0.14, 0.05, ataque("furia", 8, true), LEJOS)
tira("caida-golpe", 20, 0.05, 2.8, ataque("furia", 8, true), LEJOS)
tira("hundido", 12, 0.3, 3.2, ataque("furia", 8, true), MEDIA)
tira("caida-suya", 20, 0.25, 0.2, ataque("furia", 8, true), jugador(30, 4))
tira("vendaval", 30, 0.14, 0.05, ataque("furia", 9, true), MEDIA, { 44, 4 })
tira("vendaval-suya", 16, 0.25, 0.3, ataque("furia", 9, true), jugador(44, 4), { 44, 4 })
tira("aturdido2", 16, 0.2, 0.9, function() ataque("furia", 8, true)() M.avanzar(1.6) gesto("aturdido", 2.6)() end, LEJOS) -- lo aturden en el cielo: cae
tira("muerte", 40, 0.14, 0.05, function() servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end) end, MEDIA)
fin()
