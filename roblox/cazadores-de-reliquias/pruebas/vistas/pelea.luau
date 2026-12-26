-- Lo que hace un jefe, cuadro a cuadro, como lo ve quien pelea con él. Para retocar sus efectos sin esperar a los demás:
--   simular.py … pelea --vista --dato tipo=JefePiedra --dato que=calma1,furia2 [--dato cam=suya|frente|lado|alta|cerca] [--dato t=0.6,1.2,1.3 | --dato cada=0.15 --dato hasta=3] [--dato donde=4,26] [--dato ancho=480] [--dato sala=0]
-- `que`: calmaN y furiaN = sus ataques, en el orden de su plan · alerta · fase · muerte · quieto · ultimo (el Dios, casi vencido) · el nombre de un
-- gesto suyo, a secas (`--dato dur=3`). `donde`: dónde se para quien juega (x, z; el jefe está en 0,0 y mira hacia +z). `cam=suya` es la cámara
-- a la espalda de quien pelea; `cam=juego`, la misma tan lejos como se pone al entrar con un jefe.
local D = M.datos
local tipo = D.tipo or "JefePiedra"
local ancho = tonumber(D.ancho) or 480
if D.sala == "0" then vestir() M.ponerModelos({ [tipo] = piezasDe(tipo) }) else vestir(tipo) end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes")[tipo]
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = ancho, Y = ancho * 5 // 8 }
J.estado(j).entidad.invulnerable = 1e9
Config.Enemigos[tipo].velocidad = 0
local base = BASES[tipo]
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == tipo then m = x end end
local function servidor(f) M.lanzarEn("servidor", f) end
local donde = string.split(D.donde or "4,27", ",")
local px, pz = tonumber(donde[1]), tonumber(donde[2])
local CAMARAS = {
	frente = { v3(20, 17, 44), v3(0, 9, 2), 62 },
	lado = { v3(-46, 16, 16), v3(0, 8, 8), 62 },
	alta = { v3(24, 46, 40), v3(0, 2, 8), 64 },
	cerca = { v3(14, 12, 24), v3(0, 9, 2), 62 },
	lejos = { v3(44, 26, 58), v3(0, 8, 6), 62 },
}
-- la del juego: 14 atrás y un poco arriba de quien pelea, hacia el jefe
local function suya()
	local p = base:PointToObjectSpace(raiz(j).Position)
	local va = (v3(0, 0, 0) - v3(p.X, 0, p.Z)).Unit
	local atras = if D.cam == "juego" then 21 else 14
	return { v3(p.X, 0, p.Z) - va * atras + v3(2, 3.5 + atras / 2, 0), v3(p.X, 7, p.Z) + va * 14, 70 }
end
if not CAMARAS[D.cam or "suya"] then -- la cámara del juego va donde la foto: así se aclara lo que estorba
	M.camaraDe[j] = function() local c = suya() return M.CFrame.lookAt(base * c[1], base * c[2]) end
end
local function foto(nombre)
	local c = CAMARAS[D.cam or "suya"] or suya()
	local a, b = base * c[1], base * c[2]
	M.foto({ nombre = nombre, de = j, cam = { a.X, a.Y, a.Z, b.X, b.Y, b.Z }, campo = c[3], lejos = 420 })
end
-- Por su cuenta no ataca (su plan queda en blanco): aquí se le lanza lo que se quiere ver.
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
for lista, ataques in suyos do
	for i in ataques do Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end
end
local alerta = Plan.alerta
if not table.find(string.split(D.que or "", ","), "alerta") then Plan.alerta = function() end end
local function sitio()
	local p = base * v3(px, 0, pz)
	teletransportar(j, p.X, p.Z)
	mirar(j, base * v3(0, 8, 0))
end
sitio()
M.avanzar(3)
for _, que in string.split(D.que or "calma1", ",") do
	local lista, i = string.match(que, "^(%a+)(%d*)$")
	servidor(function()
		if (lista == "furia" or lista == "ultimo" or D.furia) and m.fase ~= 2 then m.fase = 2 m.raiz:SetAttribute("Fase", 2) end
		if tipo == "JefeDios" and m.fase == 2 then m.raiz:SetAttribute("Noche", true) end
		local p = base * v3(0, 0, 0)
		m.pos, m.mira = v3(p.X, m.pos.Y, p.Z), base:VectorToWorldSpace(v3(0, 0, 1))
		m.ocupado, m.carga, m.listo = 0, nil, 1e9
	end)
	sitio()
	M.grabando = false
	M.avanzar(1.6)
	if lista == "ultimo" then servidor(function() alerta(m, M.tiempo()) m.listo = 1e9 end) M.avanzar(3) end
	M.grabando = true
	M.avanzar(0.4)
	servidor(function()
		if lista == "alerta" then
			alerta(m, M.tiempo())
		elseif lista == "fase" then
			m.fase = 2
			Plan.cambio(m, M.tiempo())
		elseif lista == "muerte" then
			m.entidad.invulnerable = 0
			m.entidad.quitarVida(1e6, nil, D.con or "Espada")
		elseif lista == "ultimo" then
			m.vida = m.vidaMax * 0.11
		elseif suyos[lista] then
			suyos[lista][tonumber(i)](m, J.posicion(j), M.tiempo(), lista == "furia")
		elseif lista ~= "quieto" then
			Tacticas.anunciar(m, lista, tonumber(D.dur) or 3, { dir = base:VectorToWorldSpace(v3(0, 0, 1)) })
		end
		m.listo = 1e9
	end)
	local t = {}
	if D.t then
		for _, x in string.split(D.t, ",") do table.insert(t, tonumber(x)) end
	else
		local cada = tonumber(D.cada) or 0.25
		for k = 1, (tonumber(D.hasta) or 3) // cada do t[k] = k * cada end
	end
	local hecho = 0
	for k, cuando in t do
		M.avanzar(math.max(0, cuando - hecho))
		hecho = math.max(hecho, cuando)
		foto(string.format("%s%s-%02d", tipo, que, k))
	end
	M.avanzar(2.5)
end
fin()
