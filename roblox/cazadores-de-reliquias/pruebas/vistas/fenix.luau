-- El Fénix de Ceniza: cada movimiento en una tira de fotos, con sus avisos y sus golpes de verdad.
-- Necesita su modelo en .herramientas/mallas (lo hace el taller). QUE: cuáles tiras; vacío = todas. FINO: con sus mallas de
-- verdad (más lento); si no, con sus piezas en bloques.
local QUE = {}
local FINO = true
if FINO then vestir("JefeFenix") else M.ponerModelos({ JefeFenix = piezasDe("JefeFenix") }) end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeFenix
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 520, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
Config.Enemigos.JefeFenix.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeFenix" then m = x end end
local C = v3(BASES.JefeFenix.X, 0, BASES.JefeFenix.Z)
-- el jugador llega por +X: el jefe lo mira a él
local function sitio(x, z) teletransportar(j, C.X + x, C.Z + z) mirar(j, C + v3(0, 12, 0)) end
local function servidor(f) M.lanzarEn("servidor", f) end
local AQUI = v3(30, 0, 4)
-- En el juego se aclara lo que queda entre tu cámara y tú. En estas fotos no (la cámara de Ana se pone en su cabeza), salvo en
-- las de «camara», que son como se ve jugando.
local function enLaCabeza(r) return M.CFrame.new(r.Position + v3(0, 1.5, 0)) end
M.camaraDe[j] = enLaCabeza
local function foto(nombre, cam)
	local de, a2 = C + cam[1], C + cam[2]
	M.foto({ nombre = nombre, de = j, cam = { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, campo = cam[3] or 58, lejos = 420, fijo = "torre" })
end
local function quiere(nombre) return #QUE == 0 or table.find(QUE, nombre) ~= nil end
-- `desde`: segundos después de lanzarlo en que empieza; una foto cada `cada` segundos. La cámara se da respecto al centro.
local function tira(nombre, cuantas, cada, desde, lanza, cam, donde, jefeEn)
	if not quiere(nombre) then return end
	local en = jefeEn or v3(0, 0, 0)
	m.pos, m.mira = v3(C.X + en.X, m.pos.Y, C.Z + en.Z), v3(1, 0, 0)
	m.ocupado, m.listo = 0, 1e9
	m.raiz:SetAttribute("Detras", nil)
	sitio((donde or AQUI).X, (donde or AQUI).Z)
	M.camaraDe[j] = if cam.tapa then nil else enLaCabeza
	M.avanzar(1.8)
	if lanza then lanza() end
	if desde > 0 then M.avanzar(desde) end
	for i = 1, cuantas do
		foto(`{nombre}-{string.format("%02d", i)}`, cam)
		M.avanzar(cada)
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
local CERCA, MEDIA, LEJOS = { v3(18, 15, 30), v3(0, 12, 0), 60 }, { v3(24, 16, 40), v3(4, 10, 0), 60 }, { v3(30, 22, 52), v3(8, 9, 0), 62 }
local ALTA, FRENTE, LADO = { v3(28, 54, 44), v3(8, 2, 0), 66 }, { v3(36, 14, 0.1), v3(0, 13, 0), 58 }, { v3(0, 13, 38), v3(0, 12, 0), 58 }
local CIELO = { v3(30, 110, 12), v3(0, 0, 0), 66 }
local ATRAS = { v3(-20, 16, 34), v3(0, 11, 0), 60 }
-- desde donde juega alguien: la cámara a su espalda, como en el juego
local function jugador(x, z) return { v3(x + 14, 9, z + 2), v3(x - 10, 7, z - 1), 70, tapa = true } end

-- antes de que nadie entre: dormido de pie, envuelto en sus alas; y cómo despierta al ver llegar a alguien
if quiere("dormido") then
	sitio(80, 0)
	M.avanzar(2)
	for i = 1, 3 do foto(`dormido-0{i}`, CERCA) M.avanzar(0.5) end
	M.avanzar(1)
end
sitio(30, 4)
for i = 1, 24 do
	if quiere("alerta") then foto(`alerta-{string.format("%02d", i)}`, CERCA) end
	M.avanzar(0.1)
	m.listo = 1e9
end
M.avanzar(2)
tira("reposo", 12, 0.35, 0, nil, CERCA)
tira("frente", 8, 0.3, 0, nil, FRENTE)
tira("lado", 6, 0.3, 0, nil, LADO)
tira("vuela", 16, 0.18, 0.2, function() Config.Enemigos.JefeFenix.velocidad = 16 m.listo = 1e9 sitio(58, 22) end, LEJOS, nil, v3(-10, 0, -14))
Config.Enemigos.JefeFenix.velocidad = 0
tira("camara", 6, 0.4, 0, nil, jugador(30, 4))
tira("camara-cerca", 6, 0.4, 0, nil, jugador(12, 3), v3(12, 0, 3))
tira("estela", 30, 0.2, 0.05, ataque("calma", 2), ALTA)
tira("estela-despega", 24, 0.05, 0.0, ataque("calma", 2), { v3(30, 22, 52), v3(-10, 20, 0), 64 })
tira("estela-pasa", 24, 0.05, 1.7, ataque("calma", 2), { v3(14, 13, 40), v3(20, 9, 0), 66 })
tira("estela-posa", 20, 0.1, 3.3, ataque("calma", 2), { v3(28, 14, 44), v3(44, 9, 4), 62 })
tira("estela-cielo", 16, 0.3, 0.2, ataque("calma", 2), CIELO)
tira("estela-camara", 12, 0.2, 0.4, ataque("calma", 2), jugador(30, 4))
tira("abanico", 24, 0.08, 0.05, ataque("calma", 1), MEDIA)
tira("abanico-golpe", 24, 0.05, 0.6, ataque("calma", 1), { v3(40, 20, 8), v3(0, 10, 0), 58 })
tira("abanico-alta", 12, 0.15, 0.3, ataque("calma", 1), ALTA)
tira("abanico-camara", 10, 0.2, 0.3, ataque("calma", 1), jugador(30, 4))
tira("vendaval", 28, 0.1, 0.05, ataque("calma", 4), MEDIA)
tira("vendaval-alta", 14, 0.25, 0.4, ataque("calma", 4), ALTA)
tira("vendaval-camara", 10, 0.25, 0.4, ataque("calma", 4), jugador(30, 4))
tira("cansado", 8, 0.35, 2.9, ataque("calma", 4), CERCA)
tira("lluvia", 24, 0.14, 0.05, ataque("calma", 3), LEJOS)
tira("lluvia-alta", 14, 0.25, 0.6, ataque("calma", 3), ALTA)
-- alguien se le queda pegado a la espalda mientras ataca: en vez del siguiente ataque, el coletazo
local function porDetras()
	ataque("calma", 3)()
	M.avanzar(0.2)
	sitio(-10, 3)
	M.avanzar(1.9)
	ataque("calma", 1)()
end
tira("coletazo", 20, 0.08, 0.05, porDetras, ATRAS)
tira("coletazo-alta", 8, 0.2, 0.05, porDetras, { v3(-24, 44, 40), v3(-6, 2, 0), 66 })
local function cambiar() servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end
tira("muere", 30, 0.11, 0.05, cambiar, CERCA)
if m.fase == 1 then tira("muere-alta", 16, 0.2, 2.3, cambiar, { v3(30, 40, 52), v3(0, 4, 0), 70 }) end
if m.fase == 1 then cambiar() M.avanzar(4) end
if quiere("huevo") then
	for i = 1, 18 do foto(`huevo-{string.format("%02d", i)}`, MEDIA) M.avanzar(0.28) m.listo = 1e9 end
end
if quiere("renace") then
	while m.raiz:GetAttribute("Fase") == 3 and M.tiempo() - m.ocupado < -3.3 do M.avanzar(0.1) end
	for i = 1, 30 do foto(`renace-{string.format("%02d", i)}`, CERCA) M.avanzar(0.11) m.listo = 1e9 end
end
M.avanzar(9)
m.listo = 1e9
tira("reposo2", 12, 0.35, 0, nil, CERCA)
tira("frente2", 8, 0.3, 0, nil, FRENTE)
tira("vuela2", 12, 0.2, 0.2, function() Config.Enemigos.JefeFenix.velocidad = 16 m.listo = 1e9 sitio(58, 22) end, LEJOS, nil, v3(-10, 0, -14))
Config.Enemigos.JefeFenix.velocidad = 0
tira("camara2", 6, 0.4, 0, nil, jugador(30, 4))
tira("estela2", 30, 0.25, 0.05, ataque("furia", 2, true), ALTA)
tira("estela2-cielo", 20, 0.35, 0.2, ataque("furia", 2, true), CIELO)
tira("abanico2", 24, 0.1, 0.05, ataque("furia", 1, true), MEDIA)
tira("vendaval2", 24, 0.15, 0.05, ataque("furia", 5, true), ALTA)
tira("lluvia2", 20, 0.2, 0.05, ataque("furia", 4, true), ALTA)
tira("columnas", 24, 0.09, 0.05, ataque("furia", 3, true), MEDIA)
tira("columnas-alta", 16, 0.14, 0.2, ataque("furia", 3, true), ALTA)
tira("rueda", 30, 0.28, 0.05, ataque("furia", 6, true), ALTA, v3(30, 0, 20), v3(-16, 0, 10))
tira("rueda-cerca", 20, 0.12, 0.3, ataque("furia", 6, true), LEJOS, v3(30, 0, 20))
tira("rueda-camara", 10, 0.5, 1.6, ataque("furia", 6, true), jugador(34, 6), v3(34, 0, 6))
tira("muerte", 40, 0.14, 0.05, function() servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end) end, CERCA, v3(22, 0, 16))
fin()
