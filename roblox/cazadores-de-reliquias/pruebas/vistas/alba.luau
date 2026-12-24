-- Alba, la Espada Viviente: cada movimiento en una tira de fotos, con sus avisos y sus golpes de verdad.
-- Necesita su modelo en .herramientas/mallas (JefeAlba.glb y .json, los hace el taller). QUE: cuáles tiras; vacío = todas.
local QUE = {}
vestir("JefeAlba")
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeAlba
local Tacticas, Combate = M.modulo("ServerScriptService/Juego/Tacticas"), M.modulo("ServerScriptService/Juego/Combate")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.camaraDe[j] = function(r) return M.CFrame.new(r.Position + v3(0, 1.5, 0)) end
M.workspace.CurrentCamera.ViewportSize = { X = 520, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
Config.Enemigos.JefeAlba.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeAlba" then m = x end end
local C = v3(BASES.JefeAlba.X, 0, BASES.JefeAlba.Z)
-- el jugador llega por −X: el jefe lo mira a él
local function sitio(x, z) teletransportar(j, C.X + x, C.Z + z) mirar(j, C + v3(0, 12, 0)) end
local function servidor(f)
	M.lanzarEn("servidor", f)
end
local AQUI = v3(-26, 0, 4)
-- En el juego se aclara cuando queda entre tu cámara y tú. En estas fotos no (la cámara de Ana se pone en su cabeza), salvo en
-- las de «camara», que son como se ve jugando.
local function enLaCabeza(r) return M.CFrame.new(r.Position + v3(0, 1.5, 0)) end
local function foto(nombre, cam)
	local de, a2 = C + cam[1], C + cam[2]
	M.foto({ nombre = nombre, de = j, cam = { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, campo = cam[3] or 58, lejos = 420, fijo = "torre" })
end
-- `desde`: segundos después de lanzarlo en que empieza; una foto cada `cada` segundos. La cámara se da respecto al centro.
local function tira(nombre, cuantas, cada, desde, lanza, cam, donde)
	if #QUE > 0 and not table.find(QUE, nombre) then return end
	m.pos, m.mira = v3(C.X, m.pos.Y, C.Z), v3(-1, 0, 0)
	m.ocupado, m.carga, m.listo = 0, nil, 1e9
	m.raiz:SetAttribute("OjoEn", 1e9) -- el ojo espera a su tira
	sitio((donde or AQUI).X, (donde or AQUI).Z)
	M.camaraDe[j] = if cam.tapa then nil else enLaCabeza
	M.avanzar(1.6)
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
			local p = J.posicion(j)
			Plan[lista][i](m, p, M.tiempo(), furia or false)
			m.listo = 1e9
		end)
	end
end
local function ojo() servidor(function() m.raiz:SetAttribute("OjoEn", 0) Plan.calma[1](m, J.posicion(j), M.tiempo(), false) m.listo = 1e9 end) end
local function pegarle() servidor(function() Combate.golpear(J.estado(j).entidad, m.entidad, 5, { familia = "Lanza", rareza = 1, fuerza = 1 }) end) end
local CERCA, MEDIA, LEJOS = { v3(-36, 18, 27), v3(0, 16, 0), 60 }, { v3(-44, 18, 30), v3(-6, 11, 0), 60 }, { v3(-58, 22, 40), v3(-14, 8, 0), 62 }
local ALTA, FRENTE = { v3(-40, 44, 30), v3(-8, 2, 0), 64 }, { v3(-36, 17, 0.1), v3(0, 17, 0), 56 }
local OJO = { v3(-15, 18, 3), v3(0, 17, 0), 40 }
-- desde donde juega alguien: la cámara a su espalda, como en el juego
local function jugador(x, z) return { v3(x - 14, 9, z + 2), v3(x + 10, 7, z - 1), 70, tapa = true } end

-- antes de que nadie entre: dormida, con las seis espadas hincadas a su alrededor; y cómo despierta al ver llegar a alguien
local function quiere(nombre) return #QUE == 0 or table.find(QUE, nombre) ~= nil end
if quiere("dormida") then
	for i = 1, 3 do foto(`dormida-0{i}`, CERCA) M.avanzar(0.5) end
	M.avanzar(1)
end
sitio(-26, 4)
for i = 1, 24 do
	if quiere("alerta") then foto(`alerta-{string.format("%02d", i)}`, CERCA) end
	M.avanzar(0.12)
	m.listo = 1e9
end
M.avanzar(2)
tira("quieto", 12, 0.35, 0, nil, CERCA)
tira("frente", 8, 0.3, 0, nil, FRENTE)
tira("cara", 8, 0.25, 0, nil, OJO)
tira("anda", 14, 0.2, 0.3, function() Config.Enemigos.JefeAlba.velocidad = 14 m.listo = 1e9 sitio(-58, 20) end, LEJOS)
Config.Enemigos.JefeAlba.velocidad = 0
tira("camara", 6, 0.4, 0, nil, jugador(-26, 4))
tira("camara-cerca", 6, 0.4, 0, nil, jugador(-9, 3), v3(-9, 0, 3))
tira("ojo", 16, 0.1, 0, ojo, CERCA)
tira("ojo-cerrado", 8, 0.35, 0.6, ojo, MEDIA)
tira("ojo-lejos", 6, 0.5, 0, ojo, { v3(-78, 26, 40), v3(0, 10, 0), 50 })
tira("contragolpe", 20, 0.07, 0, function() ojo() M.avanzar(0.8) pegarle() end, MEDIA, v3(-8, 0, 3))
tira("contragolpe-golpe", 12, 0.04, 0.42, function() ojo() M.avanzar(0.8) pegarle() end, MEDIA, v3(-8, 0, 3))
tira("picada", 24, 0.12, 0.05, ataque("calma", 4), LEJOS)
tira("picada-golpe", 12, 0.05, 1.3, ataque("calma", 4), LEJOS)
tira("clavada", 10, 0.2, 1.6, ataque("calma", 4), LEJOS)
tira("trompo", 24, 0.15, 0.05, ataque("calma", 3), ALTA)
tira("trompo-cerca", 16, 0.07, 0.55, ataque("calma", 3), LEJOS)
tira("lluvia", 24, 0.14, 0.05, ataque("calma", 2), LEJOS)
tira("lluvia-golpe", 12, 0.05, 0.9, ataque("calma", 2), LEJOS)
tira("ola", 20, 0.09, 0.05, ataque("calma", 1), LEJOS)
tira("ola-golpe", 12, 0.04, 0.55, ataque("calma", 1), LEJOS)
tira("ola-camara", 8, 0.15, 0.3, ataque("calma", 1), jugador(-26, 4))
local function cambiar() servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end
tira("fase", 30, 0.13, 0.05, cambiar, CERCA)
if m.fase == 1 then cambiar() M.avanzar(5) end
tira("quieto2", 12, 0.35, 0, nil, CERCA)
tira("frente2", 8, 0.3, 0, nil, FRENTE)
tira("anda2", 12, 0.2, 0.3, function() Config.Enemigos.JefeAlba.velocidad = 14 m.listo = 1e9 sitio(-58, 20) end, LEJOS)
Config.Enemigos.JefeAlba.velocidad = 0
tira("camara2", 6, 0.4, 0, nil, jugador(-26, 4))
tira("ojo2", 12, 0.12, 0, ojo, CERCA)
tira("contragolpe2", 16, 0.08, 0, function() ojo() M.avanzar(0.8) pegarle() end, MEDIA, v3(-8, 0, 3))
tira("picada2", 24, 0.12, 0.05, ataque("furia", 3, true), LEJOS)
tira("trompo2", 24, 0.2, 0.05, ataque("furia", 5, true), ALTA)
tira("lluvia2", 20, 0.14, 0.05, ataque("furia", 4, true), LEJOS)
tira("ola2", 20, 0.09, 0.05, ataque("furia", 1, true), ALTA)
tira("juicio", 30, 0.14, 0.05, ataque("furia", 6, true), LEJOS)
tira("juicio-golpe", 12, 0.05, 1.7, ataque("furia", 6, true), LEJOS)
tira("juicio-alta", 16, 0.2, 1.2, ataque("furia", 6, true), ALTA)
tira("alas", 28, 0.1, 0.05, ataque("furia", 2, true), ALTA)
tira("alas-cerca", 20, 0.1, 0.05, ataque("furia", 2, true), MEDIA)
tira("alas-camara", 10, 0.25, 0.3, ataque("furia", 2, true), jugador(-26, 4))
tira("muerte", 36, 0.15, 0.05, function() servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end) end, { v3(-40, 20, 30), v3(0, 11, 0), 60 }, v3(-20, 0, 14))
fin()
