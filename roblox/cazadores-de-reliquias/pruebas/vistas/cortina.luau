-- La cortina de aura de cada jefe, vista por quien entra.
--   simular.py … cortina --vista --dato tipo=JefePiedra [--dato que=afuera,escena,adentro,furia,rompe] [--dato t=0.3,0.6,1.2,2 (los de la escena)] [--dato ancho=480]
local D = M.datos
local tipo = D.tipo or "JefePiedra"
local que = {}
for x in string.gmatch(D.que or "afuera,escena,adentro", "[^,]+") do que[x] = true end
local ANCHO = tonumber(D.ancho) or 960
vestir(tipo)
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local c = Config.Enemigos[tipo].jefe.cortina
local radio = c.radio or 0
local base = BASES[tipo]
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = ANCHO, Y = ANCHO * 9 / 16 }
J.estado(j).entidad.invulnerable = 1e9
local function foto(nombre, desde, hacia, campo)
	M.foto({ nombre = nombre, de = j, lejos = 420, campo = campo, cam = if desde then { desde.X, desde.Y, desde.Z, hacia.X, hacia.Y, hacia.Z } else nil })
end
-- a tantos pasos de la cortina (negativo = afuera), y de lado
local function punto(d, lado, alto) return c.en + c.adentro * (radio + d) + c.adentro:Cross(v3(0, 1, 0)) * (lado or 0) + v3(0, alto or 0, 0) end
local function poner(d, lado, mira)
	local p = punto(d, lado)
	teletransportar(j, p.X, p.Z)
	mirar(j, mira)
end
local lejos = radio > 0 -- a las redondas se llega por adentro: la puerta está a tu espalda
if que.afuera and not lejos then
	poner(-15, 0, punto(20))
	M.avanzar(2.5)
	foto("afuera", punto(-34, 7, 11), punto(0, 0, 9))
end
poner(if lejos then 4 else 2, 0, punto(40))
M.avanzar(0.2)
for _ = 1, 90 do -- hasta que se cierre
	if M.workspace.Enemigos:FindFirstChild(tipo):GetAttribute("Cortina") then break end
	M.avanzar(1 / 30)
end
revisar("Se cerró", M.workspace.Enemigos:FindFirstChild(tipo):GetAttribute("Cortina") == true)
if que.escena then
	local va = 0
	for n in string.gmatch(D.t or "0.2,0.45,0.8,1.15,1.7,2.35", "[^,]+") do
		M.avanzar(tonumber(n) - va)
		va = tonumber(n)
		foto(string.format("escena%03d", math.round(va * 100)))
	end
	M.avanzar(2.8 - va)
else
	M.avanzar(3)
end
local function adentro(etiqueta)
	poner(13, 2, punto(0))
	M.avanzar(0.4)
	foto(etiqueta .. "cerca", punto(27, 5, 9), punto(0, 0, 11))
	foto(etiqueta .. "lejos", punto(58, -14, 15), punto(0, 0, 10))
end
if que.adentro then adentro("a_") end
if que.furia then
	M.workspace.Enemigos:FindFirstChild(tipo):SetAttribute("Fase", 2)
	M.avanzar(1.2)
	adentro("f_")
end
if que.rompe then
	poner(16, 2, punto(0))
	M.avanzar(0.3)
	M.workspace.Enemigos:FindFirstChild(tipo):SetAttribute("Caida", "Espada")
	for i, dt in { 0.12, 0.2, 0.3, 0.3 } do
		M.avanzar(dt)
		foto("rompe" .. i, punto(30, 5, 9), punto(0, 0, 12))
	end
end
fin()
