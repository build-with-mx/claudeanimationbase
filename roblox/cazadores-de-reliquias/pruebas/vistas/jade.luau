-- Los efectos del Dragón de Jade llamados directo, como los ve quien pelea con él (su cuerpo los llamará igual cuando se mueva):
--   simular.py … jade --vista --dato que=soplo,zarpa --dato tono=JADE|DRAGON [--dato cam=suya|frente|lado|alta|cerca] [--dato t=0.6,1.2 | --dato cada=0.15 --dato hasta=3] [--dato donde=4,27]
-- `que`: soplo (aliento completo: carga, chorro, barrido y lo que arde) · cola · carga · zarpa · garra · pisa · maza · bate · viento · plumas · ruge · perla · sombra ·
-- cristales · espiritu · campana. El jefe está en 0,0 y mira hacia +z.
local D = M.datos
local tipo = "JefeDragon"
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
sitio()
M.avanzar(3)
local tono = D.tono or "JADE"
for _, que in string.split(D.que or "soplo", ",") do
	sitio()
	M.grabando = false
	M.avanzar(1.2)
	M.grabando = true
	M.avanzar(0.3)
	M.lanzarEn(j, function()
		local Jade = M.modulo("Players/Ana/PlayerScripts/Jade")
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
		if que == "soplo" then
			local d = { pos = centro, dir = frente, angulo = 104, r0 = 18, r1 = 62, aviso = 0.8, dura = 1.5, sentido = 1, tono = tono }
			local carga = Jade.carga(tono)
			cada(0.8, function(f) carga.poner(boca, f) end, function()
				carga.quitar()
				local s = Jade.soplo(tono)
				cada(1.5, function(_, t)
					local a = math.rad(Pixel.anguloDe(d, t))
					local hacia = M.CFrame.lookAlong(centro, frente) * M.CFrame.Angles(0, -a, 0)
					s.poner(boca, centro + hacia.LookVector * 40 + v3(0, 0.5, 0))
				end, s.quitar)
			end)
			Jade.barre(d)
			for k = 1, 5 do
				luego(0.8 + 1.5 * k / 5, function()
					local a = math.rad(104 * (0.5 - (k - 0.5) / 5))
					local suyo = (M.CFrame.lookAlong(centro, frente) * M.CFrame.Angles(0, a, 0)).LookVector
					Jade.arde({ tipo = "abanico", pos = centro, dir = suyo, r0 = 18, r1 = 58, angulo = 104 / 5, alto = 4.6 }, 3, tono)
				end)
			end
		elseif que == "cola" then
			Jade.barre({ pos = centro, dir = frente, angulo = 220, r0 = 11, r1 = 43, aviso = 0.5, dura = 0.55, sentido = 1, tono = tono })
		elseif que == "carga" then
			local carga = Jade.carga(tono)
			cada(1.4, function(f) carga.poner(boca, f) end, carga.quitar)
		elseif que == "zarpa" then
			Jade.zarpa(centro + frente * 14, frente, 1, 30, 110, tono)
			luego(0.7, Jade.zarpa, centro + frente * 14, frente, -1, 30, 110, tono)
		elseif que == "garra" then
			Jade.garra({ pos = centro + frente * 14, dir = frente, ancho = 30, huecos = {}, recorre = 62, vel = 55, alto = 8, aviso = 0, tono = tono, luz = true })
		elseif que == "pisa" then
			Jade.pisa(centro + frente * 16 + lado * 12, 0.3, tono)
			luego(0.5, Jade.pisa, centro + frente * 18 - lado * 8, 0.7, tono)
			luego(1.0, Jade.pisa, centro + frente * 16, 1, tono)
		elseif que == "maza" then
			Jade.maza(quien - frente * 8 + lado * 6, tono)
		elseif que == "bate" then
			Jade.bate(centro + frente * 6 + v3(0, 12, 0), frente, 1, tono)
			luego(0.7, Jade.bate, centro + frente * 6 + v3(0, 12, 0), frente, 0.4, tono)
		elseif que == "viento" then
			Jade.viento({ pos = centro, dir = frente, radio = 124, ancho = 92, vel = 8, gira = 0, dura = 2.4 })
		elseif que == "plumas" then
			Jade.plumas({ pos = centro + frente * 12, dir = frente, ancho = 92, huecos = { { -30, -21 }, { 2, 11 } }, recorre = 116, vel = 40, alto = 8, aviso = 0.6, tono = tono, plumas = true })
		elseif que == "ruge" then
			Jade.ruge(boca, frente, 28, tono)
		elseif que == "perla" then
			local perla = Jade.perla(tono)
			local de, a = centro + frente * 10 + v3(0, 9, 0), quien - frente * 6 + v3(0, 5, 0)
			cada(1.7, function(f) perla.poner(de:Lerp(a, f), f) end, function()
				Jade.columna({ pos = a * v3(1, 0, 1), medio = 4.5, dur = 0.65, color = tono })
				cada(0.65, function() perla.poner(a, 1) end, perla.quitar)
			end)
		elseif que == "sombra" then
			local sombra = Jade.sombra()
			cada(2.2, function(f) sombra.poner(centro + frente * (40 - 26 * f) + lado * (20 - 30 * f), 12, math.max(0, 1 - f * 3)) end, sombra.quitar)
		elseif que == "cristales" then
			for i = -1, 1 do
				Jade.cristales({ id = 900 + i, pos = centro + frente * 12, dir = (frente + lado * i * 0.45).Unit, largo = 66, vel = 60, aviso = 0.6, queda = 1.2, tono = tono })
			end
			luego(1.9, function() for i = -1, 1 do Jade.rompe({ id = 900 + i, dur = 0.7 }) end end)
		elseif que == "espiritu" then
			for i = 0, 1 do
				Jade.espiritu({ forma = { tipo = "sierpe", pos = centro + frente * 18, dir = frente, largo = 112, ancho = 10, onda = 14, vuelta = 64, fase = i * math.pi, alto = 9 }, vel = 52, aviso = 0.6, mide = 24, tono = tono })
			end
		elseif que == "campana" then
			Jade.campana({ pos = quien - frente * 10 + lado * 10 + v3(0, 6, 0), sirve = true })
			luego(1.2, Jade.campana, { pos = quien - frente * 12 - lado * 10 + v3(0, 6, 0), maldita = true, aviso = 1.2, tono = "DRAGON" })
			luego(2.4, Jade.campana, { pos = quien - frente * 10 + lado * 10 + v3(0, 6, 0), sorda = true })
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
