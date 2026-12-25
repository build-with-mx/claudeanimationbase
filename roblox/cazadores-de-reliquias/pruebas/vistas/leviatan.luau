-- El Leviatán del Abismo: cada movimiento en una tira de fotos, con sus avisos y sus golpes de verdad.
-- Necesita su modelo en .herramientas/mallas (lo hace el taller).
--   simular.py … leviatan --vista [--dato que=mordida,clavada] [--dato fino=0] [--dato ancho=520]
-- `que`: cuáles tiras; sin él, todas. `fino=0`: con sus piezas en bloques y sin sala (mucho más rápido, para ver sólo el movimiento).
local D = M.datos
local QUE = if D.que then string.split(D.que, ",") else {}
local FINO = D.fino ~= "0"
local ANCHO = tonumber(D.ancho) or 520
if FINO then vestir("JefeLeviatan") else M.ponerModelos({ JefeLeviatan = piezasDe("JefeLeviatan") }) end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeLeviatan
local alerta = Plan.alerta
Plan.alerta = function() end -- que no despierte hasta que se le pida
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = ANCHO, Y = ANCHO * 10 // 13 }
J.estado(j).entidad.invulnerable = 1e9
Config.Enemigos.JefeLeviatan.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeLeviatan" then m = x end end
local C = v3(BASES.JefeLeviatan.X, 0, BASES.JefeLeviatan.Z)
m.listo = 1e9 -- nada de atacar hasta que se le pida
-- Las medidas van desde él: `a` al frente (hacia donde mira al empezar), `l` a su derecha.
local function en(a, alto, l) return C + v3(-a, alto, -l) end
local function sitio(a, l) local p = en(a, 0, l) teletransportar(j, p.X, p.Z) mirar(j, C + v3(0, 12, 0)) end
local function servidor(f) M.lanzarEn("servidor", f) end
local AQUI = { 28, 3 }
local function enLaCabeza(r) return M.CFrame.new(r.Position + v3(0, 1.5, 0)) end
M.camaraDe[j] = enLaCabeza
-- Una cámara: { desde (a, alto, l), hacia (a, alto, l), campo }.
local function foto(nombre, cam)
	local de, a2 = en(cam[1][1], cam[1][2], cam[1][3]), en(cam[2][1], cam[2][2], cam[2][3])
	M.foto({ nombre = nombre, de = j, cam = { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, campo = cam[3] or 60, lejos = 420 })
end
local function quiere(nombre) return #QUE == 0 or table.find(QUE, nombre) ~= nil end
local function tira(nombre, cuantas, cada, desde, lanza, cam, donde, jefeEn)
	if not quiere(nombre) then return end
	local p = en((jefeEn or { 0, 0 })[1], 0, (jefeEn or { 0, 0 })[2])
	m.pos, m.mira = v3(p.X, m.pos.Y, p.Z), v3(-1, 0, 0)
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
local FRENTE = { { 46, 15, 7 }, { 4, 12, 0 }, 62 } -- desde donde llega quien pelea, un poco a un lado
local LADO = { { 26, 14, 44 }, { 12, 11, 0 }, 64 }
local MEDIA = { { 54, 20, 9 }, { 4, 10, 0 }, 64 }
local LEJOS = { { 68, 30, 12 }, { 0, 6, 0 }, 66 }
local ALTA = { { 44, 62, 34 }, { 0, 0, 0 }, 68 }
local CIELO = { { 6, 120, 0.1 }, { 0, 0, 0 }, 66 }
local ATRAS = { { -40, 22, 34 }, { 4, 8, 0 }, 64 }
local CERCA = { { 30, 12, 14 }, { 2, 17, 0 }, 62 }
-- desde donde juega alguien: la cámara a su espalda, como en el juego
local function jugador(a, l) return { { a + 14, 10.5, l + 2 }, { a - 14, 7, l - 1 }, 70, suya = true } end

-- antes de que nadie entre: sólo agua, dos luces y burbujas
sitio(36, 4)
for _ = 1, 8 do M.avanzar(0.25) m.listo = 1e9 end
if quiere("dormido") then
	for i = 1, 4 do foto(`dormido-0{i}`, MEDIA) M.avanzar(0.6) m.listo = 1e9 end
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
	M.avanzar(4)
	M.camaraDe[j] = nil
	servidor(function() alerta(m, M.tiempo()) m.listo = 1e9 end)
	for i = 1, 20 do foto(`alerta-suya-{string.format("%02d", i)}`, jugador(36, 4)) M.avanzar(0.15) m.listo = 1e9 end
end
M.avanzar(2)
tira("reposo", 12, 0.35, 0, nil, FRENTE)
tira("reposo-lado", 8, 0.35, 0, nil, LADO)
tira("reposo-cerca", 8, 0.25, 0, nil, CERCA)
tira("reposo-alta", 6, 0.5, 0, nil, ALTA)
tira("reposo-suya", 6, 0.4, 0, nil, jugador(28, 3))
tira("muda", 16, 0.3, 0.2, function() m.pos = m.pos + v3(0, 0, 26) end, ALTA) -- el cuello se desliza: arcos y cola se hunden y salen allá
tira("mordida", 24, 0.08, 0.05, ataque("calma", 1), LADO)
tira("mordida-golpe", 20, 0.05, 0.7, ataque("calma", 1), LADO)
tira("mordida-frente", 12, 0.12, 0.3, ataque("calma", 1), MEDIA)
tira("mordida-suya", 12, 0.12, 0.3, ataque("calma", 1), jugador(28, 3))
tira("mordida-cerca", 12, 0.1, 0.5, ataque("calma", 1), LADO, { 8, 2 })
tira("clavada", 16, 0.25, 1.1, ataque("calma", 1), LADO)
tira("clavada-cerca", 6, 0.3, 1.25, ataque("calma", 1), { { 18, 8, 26 }, { 16, 3, 0 }, 62 })
tira("clavada-cielo", 3, 0.5, 1.3, ataque("calma", 1), { { 16, 44, 0.1 }, { 16, 0, 0 }, 50 })
tira("clavada-otro", 3, 0.5, 1.3, ataque("calma", 1), { { 30, 7, -22 }, { 18, 3, 0 }, 60 })
tira("clavada-suya", 10, 0.4, 1.1, ataque("calma", 1), jugador(34, 10))
tira("coletazo", 24, 0.09, 0.05, ataque("calma", 2), MEDIA)
tira("coletazo-alta", 16, 0.12, 0.3, ataque("calma", 2), ALTA)
tira("coletazo-golpe", 16, 0.05, 0.85, ataque("calma", 2), ALTA)
tira("coletazo-suya", 12, 0.15, 0.2, ataque("calma", 2), jugador(28, 3))
tira("chorro", 24, 0.14, 0.05, ataque("calma", 3), LADO)
tira("chorro-frente", 12, 0.25, 0.3, ataque("calma", 3), MEDIA)
tira("chorro-suya", 12, 0.25, 0.3, ataque("calma", 3), jugador(28, 12))
tira("marejada", 24, 0.14, 0.05, ataque("calma", 4), MEDIA)
tira("marejada-lado", 16, 0.2, 0.3, ataque("calma", 4), LADO)
tira("zambullida", 24, 0.07, 0.3, ataque("calma", 6), LADO)
tira("zambullida-frente", 16, 0.1, 0.3, ataque("calma", 6), MEDIA)
tira("aleta", 16, 0.22, 1.6, ataque("calma", 6), ALTA)
tira("aleta-suya", 10, 0.3, 1.8, ataque("calma", 6), jugador(28, 3))
tira("salto", 24, 0.07, 5.1, ataque("calma", 6), LEJOS)
tira("salto-alta", 16, 0.12, 4.9, ataque("calma", 6), ALTA)
tira("varado", 10, 0.3, 6.2, ataque("calma", 6), LEJOS)
local function cambiar() servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end
tira("fase", 30, 0.14, 0.05, cambiar, MEDIA)
if m.fase == 1 then tira("fase-cerca", 20, 0.1, 0.9, cambiar, CERCA) end
if m.fase == 1 then tira("fase-alta", 16, 0.2, 2, cambiar, ALTA) end
if m.fase == 1 then cambiar() end
M.avanzar(6)
m.listo = 1e9
tira("reposo2", 12, 0.3, 0, nil, FRENTE)
tira("reposo2-lado", 8, 0.3, 0, nil, LADO)
tira("reposo2-suya", 6, 0.4, 0, nil, jugador(28, 3))
tira("tentaculos", 12, 0.35, 0, nil, LEJOS)
tira("tentaculo", 20, 0.1, 1.6, nil, { { 20, 18, 30 }, { 36, 6, -18 }, 64 }, { 34, -8 }) -- quien se le acerca a uno
tira("mordida2", 24, 0.11, 0.05, ataque("furia", 1, true), LADO)
tira("mordida2-suya", 14, 0.2, 0.3, ataque("furia", 1, true), jugador(28, 3))
tira("azote", 24, 0.12, 0.05, ataque("furia", 2, true), LEJOS)
tira("azote-alta", 16, 0.2, 0.3, ataque("furia", 2, true), ALTA)
tira("azote-suya", 12, 0.25, 0.3, ataque("furia", 2, true), jugador(28, 3))
tira("chorro2", 24, 0.2, 0.6, ataque("furia", 3, true), ALTA)
tira("chorro2-lado", 12, 0.3, 1.2, ataque("furia", 3, true), LADO)
tira("rugido", 24, 0.14, 0.05, ataque("furia", 4, true), MEDIA)
tira("rugido-cerca", 12, 0.2, 0.8, ataque("furia", 4, true), CERCA)
tira("marejada2", 20, 0.25, 0.3, ataque("furia", 6, true), MEDIA)
tira("coletazo2", 24, 0.12, 0.4, ataque("furia", 7, true), ALTA)
tira("remolino", 30, 0.2, 0.05, ataque("furia", 8, true), LEJOS, { 40, 20 })
tira("remolino-alta", 20, 0.3, 0.3, ataque("furia", 8, true), ALTA, { 40, 20 })
tira("remolino-traga", 16, 0.07, 4.1, ataque("furia", 8, true), LEJOS, { 40, 20 })
tira("remolino-suya", 12, 0.5, 0.5, ataque("furia", 8, true), jugador(44, 20), { 44, 20 })
tira("muerte", 40, 0.14, 0.05, function() servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end) end, MEDIA)
fin()
