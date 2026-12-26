-- Los efectos del Dios Olvidado llamados directo, como los ve quien pelea con él (su cuerpo y el servidor los llaman igual):
--   simular.py … divino --vista --dato que=saeta,cuerpo --dato tono=DIVINO|ECLIPSE|JADE… [--dato noche=1] [--dato cam=suya|frente|lado|alta|cerca] [--dato t=0.6,1.2 | --dato cada=0.15 --dato hasta=3] [--dato donde=4,27]
-- `que`: saeta · espada · mano · lazo · sello · juicio · carga · hilo · toque · voz · llora · cuerpo (los cinco seguidos) · bloque · estrella · semilla · corona · mirada · rueda · cura · plantas · corta.
-- `tono` ECLIPSE = en sombra (lo que se salta). `noche=1`: en el eclipse. El jefe está en 0,0 y mira hacia +z.
local D = M.datos
local tipo = "JefeDios"
local ancho = tonumber(D.ancho) or 480
if D.sala == "0" then vestir() M.ponerModelos({ [tipo] = piezasDe(tipo) }) else vestir(tipo) end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes")[tipo]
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
	return { v3(p.X, 0, p.Z) - va * 14 + v3(2, 10.5, 0), v3(p.X, 7, p.Z) + va * 14, 70 }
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
if D.noche then servidor(function() m.fase = 2 m.raiz:SetAttribute("Fase", 2) m.raiz:SetAttribute("Noche", true) end) end
sitio()
M.avanzar(3)
local tono = D.tono or "DIVINO"
for _, que in string.split(D.que or "saeta", ",") do
	sitio()
	M.grabando = false
	M.avanzar(1.2)
	M.grabando = true
	M.avanzar(0.3)
	M.lanzarEn(j, function()
		local Divino = M.modulo("Players/Ana/PlayerScripts/Divino")
		local Pixel = M.modulo("Players/Ana/PlayerScripts/Pixel")
		local centro = base * v3(0, 0, 0)
		local frente = base:VectorToWorldSpace(v3(0, 0, 1))
		local lado = base:VectorToWorldSpace(v3(-1, 0, 0))
		local boca = centro + frente * 12 + v3(0, 17, 0)
		local quien = base * v3(px, 0, pz)
		local function cada(dura, paso, fin_)
			local t = 0
			Pixel.animar(function(dt)
				t = t + dt
				if t >= dura then
					if fin_ then fin_() end
					return false
				end
				paso(t / dura, t)
				return true
			end)
		end
		local function luego(seg, f, ...)
			local datos = { ... }
			cada(seg, function() end, function() f(table.unpack(datos)) end)
		end
		local sombra = tono == "ECLIPSE"
		local mano = centro + frente * 6 + lado * 9 + v3(0, 15, 0)
		local pecho = centro + frente * 5 + v3(0, 13, 0)
		local cara = centro + frente * 4 + v3(0, 21, 0)
		local function rayo(cual, largo, ancho, aviso)
			Divino.rayo({ pos = quien - frente * (largo / 2) + lado * 3, dir = frente, largo = largo, ancho = ancho, aviso = aviso or 0.9, tono = tono, que = cual, bajo = sombra })
		end
		local function carga()
			local x = Divino.carga(tono)
			cada(1.2, function(f) x.poner(mano, f) end, x.quitar)
		end
		local function hilo()
			local x = Divino.hilo(tono)
			cada(1.2, function(f) x.poner(mano, quien + lado * 6, f) end, x.quitar)
		end
		local function llora()
			local x = Divino.llora(tono)
			cada(2.2, function(f) x.poner(cara + lado * 2, math.min(1, f * 2)) end, x.quitar)
		end
		if que == "saeta" then
			rayo("saeta", 52, 7)
		elseif que == "espada" then
			rayo("espada", 76, 8)
		elseif que == "mano" then
			Divino.rayo({ pos = quien + lado * 16 + frente * 3, dir = -lado, largo = 32, ancho = 9, aviso = 1, tono = tono, que = "mano", bajo = sombra })
		elseif que == "lazo" then
			Divino.rayo({ pos = quien + lado * 22 + frente * 4, dir = -lado, largo = 44, ancho = 4, aviso = 1, tono = tono, que = "lazo", bajo = sombra })
		elseif que == "sello" then
			Divino.rayo({ pos = quien + lado * 75 + frente * 5, dir = -lado, largo = 150, ancho = 8, aviso = 1, tono = tono, que = "sello" })
		elseif que == "juicio" then
			Divino.rayo({ pos = centro + lado * 38 + frente * -76, dir = frente, largo = 152, ancho = 76, aviso = 1.2, tono = tono, que = "juicio", bajo = sombra })
		elseif que == "carga" then
			carga()
		elseif que == "hilo" then
			hilo()
		elseif que == "toque" then
			Divino.toque(mano, 0.3, tono)
			luego(0.8, Divino.toque, quien + frente * 8 + v3(0, 1, 0), 1, tono)
		elseif que == "voz" then
			Divino.voz(cara, frente, 22, tono)
		elseif que == "llora" then
			llora()
		elseif que == "cuerpo" then
			carga()
			luego(1.2, Divino.toque, mano, 1, tono)
			luego(1.5, hilo)
			luego(2.8, Divino.voz, cara, frente, 22, tono)
			luego(3.6, llora)
		elseif que == "bloque" or que == "estrella" or que == "semilla" then
			local medio = if que == "bloque" then 4 elseif que == "estrella" then 3.5 else 6
			for i = -1, 1 do
				local p = quien + lado * (i * 13) + frente * 7
				local color = if que == "semilla" then "JADE" else tono
				Pixel.aviso(p, medio, 0.9 + 0.15 * i, nil, color)
				Divino.cuadro({ pos = p, medio = medio, dur = 0.9 + 0.15 * i, que = que, color = color, bajo = sombra and que ~= "semilla" })
			end
		elseif que == "corona" then
			Divino.zona({ forma = { tipo = "corona", pos = centro, r0 = 0, r1 = 20 }, dur = 0.8, tono = tono, que = "corona" })
		elseif que == "mirada" then
			Divino.mirada({ rostros = { { pos = quien + frente * 14 + lado * 8, dir = -frente, aviso = 1.4, tono = tono }, { pos = quien - frente * 30, dir = frente, aviso = 1.4, tono = tono } }, ve = 0.5 })
		elseif que == "rueda" then
			local aspas = {}
			for i = 1, 5 do aspas[i] = { a = i * 60, vel = 26, tramos = { { 6, 68 } }, alto = if sombra then 4.9 else 14, tono = tono } end
			Divino.aspas({ pos = centro, dir = frente, aspas = aspas, aviso = 1, dura = 3 })
		elseif que == "cura" then
			Divino.cura({ pos = quien + lado * 14 + frente * 4, raiz = m.raiz, tono = "JADE" })
		elseif que == "corta" then
			rayo("saeta", 52, 7, 0.6)
			Divino.mirada({ rostros = { { pos = quien + frente * 14 + lado * 8, dir = -frente, aviso = 2, tono = tono } }, ve = 0.5 })
			luego(0.7, Divino.corta)
		end
	end)
	local t = {}
	if D.t then
		for _, x in string.split(D.t, ",") do table.insert(t, tonumber(x)) end
	else
		local paso = tonumber(D.cada) or 0.25
		for k = 1, (tonumber(D.hasta) or 3) // paso do t[k] = k * paso end
	end
	local hecho = 0
	for k, cuando in t do
		M.avanzar(math.max(0, cuando - hecho))
		hecho = math.max(hecho, cuando)
		foto(string.format("%s-%s-%02d", que, tono, k))
	end
	M.avanzar(3.2)
end
fin()
