-- Golpes seguidos, esquivas, saltos en el aire y paso veloz: con los mismos botones que una persona y también con trampas.
M.iniciar(FUENTES)
M.avanzar(1)
local Config, J, C = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local UIS, cam = M.servicios.UserInputService, M.workspace.CurrentCamera
cam.ViewportSize = { X = 1280, Y = 720 }
UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
local function seVe(quien, t) for _, q in M.foto({ gui = quien, soloPantalla = true }) do if string.find(q.t, t, 1, true) then return q end end return nil end
local function dura(cond, limite) local t0 = M.tiempo() while not cond() and M.tiempo() - t0 < limite do M.avanzar(0.02) end return M.tiempo() - t0 end

-- ===== Golpes seguidos =====
local pasos, fuertes = {}, 0
local ejecutar, golpear = C.ejecutar, C.golpear
C.ejecutar = function(a, familia, i, r, f, dir, punto, w, combo) if a.jugador == j then table.insert(pasos, combo) end return ejecutar(a, familia, i, r, f, dir, punto, w, combo) end
local entro, m = {}, nil
C.golpear = function(a, b, base, golpe)
	local quita = golpear(a, b, base, golpe)
	if a == e.entidad and m and b == m.entidad and quita > 0 then table.insert(entro, { base = base, golpe = golpe, lento = b.lento - M.tiempo() }) end
	return quita
end
darReliquia(j, "Espada", 1)
teletransportar(j, 0, -150)
local En = M.modulo("ServerScriptService/Juego/Enemigos")
for _, x in En.lista() do x.info = table.clone(x.info) x.info.alerta, x.info.velocidad = 0, 0 end
for _, x in En.lista() do if x.tipo == "Saqueador" and x.vida > 0 then m = x end end
m.vida, m.vidaMax = 1e6, 1e6
for _, x in En.lista() do -- los demás, lejos: que nadie se meta entre los dos
	if x ~= m then x.pos += v3(3000, 0, 0) x.casa, x.paseo, x.raiz.CFrame = x.pos, x.pos, x.raiz.CFrame + v3(3000, 0, 0) end
end
teletransportar(j, m.pos.X, m.pos.Z + 6) mirar(j, m.pos) M.avanzar(0.3)
M.raton = M.v2(640, 360)
local espera = Config.Combo and M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias.Espada.habilidades[1].espera
local horas = {}
for i = 1, 6 do
	teletransportar(j, m.pos.X, m.pos.Z + 6) mirar(j, m.pos)
	local n = #pasos
	dura(function() atacar(j, 1) return #pasos > n end, 2)
	horas[i] = M.tiempo()
	M.avanzar(0.2)
end
revisar("Cuatro golpes seguidos y vuelve a empezar", table.concat(pasos, " ") == "1 2 3 4 1 2", table.concat(pasos, " "))
revisar("…los tres primeros frenan al rival y el cuarto pega más y lo avienta", #entro >= 4 and entro[1].golpe.frena == Config.Combo.Frena and entro[1].golpe.efecto ~= "empujar" and entro[4].golpe.efecto == "empujar"
	and math.abs(entro[4].base / entro[1].base - Config.Combo.Dano) < 0.01 and entro[4].golpe.fuerte == true, `{#entro} golpes`)
-- con una pared invisible a la espalda (la cámara queda detrás de ella), el golpe sale hacia adelante
teletransportar(j, 0, -150) mirar(j, v3(0, 3, -200)) M.avanzar(1.5)
local muro = M.crear("Part")
muro.Name, muro.Anchored, muro.Transparency, muro.Size, muro.CFrame, muro.Parent = "Limite", true, 1, v3(40, 60, 2), M.CFrame.new(0, 30, -144), M.workspace.Mapa
M.mapaCambio() M.avanzar(0.1)
local haciaDonde
local deAntes = C.ejecutar
C.ejecutar = function(a, familia, i, r, f, dir, ...) if a.jugador == j then haciaDonde = dir end return deAntes(a, familia, i, r, f, dir, ...) end
atacar(j, 1) M.avanzar(0.2)
C.ejecutar = deAntes
revisar("Con una pared invisible a la espalda el golpe no sale para atrás", haciaDonde ~= nil and haciaDonde.Z < -0.9 and j.d.camara.CFrame.Position.Z > -143, `{haciaDonde}`)
muro:Destroy() M.mapaCambio() M.avanzar(1.5)
revisar("…y después del cuarto se descansa", horas[5] - horas[4] > espera * 1.5 and horas[3] - horas[2] < espera * 1.3, string.format("%.2f s y luego %.2f s", horas[3] - horas[2], horas[5] - horas[4]))
M.avanzar(Config.Combo.Olvida + 1) table.clear(pasos)
atacar(j, 1) M.avanzar(0.6) atacar(j, 1) M.avanzar(1.9) atacar(j, 1) M.avanzar(0.2)
revisar("Si te detienes, la cuenta vuelve a empezar", table.concat(pasos, " ") == "1 2 1", table.concat(pasos, " "))
M.avanzar(2) table.clear(pasos)
for i = 1, 4 do M.remoto(j, "Usar", "Espada", 1, m.pos, 4) M.avanzar(1) end
revisar("Decir que es el cuarto golpe no lo vuelve el cuarto", pasos[1] == 1 and pasos[2] == 2, table.concat(pasos, " "))
M.avanzar(2) table.clear(pasos)
for _, x in { 0 / 0, "4", {}, -1, math.huge } do M.remoto(j, "Usar", "Espada", 1, m.pos, x) M.avanzar(0.6) end
revisar("…ni datos falsos rompen la cuenta", #pasos == 5 and #M.errores == 0, table.concat(pasos, " "))
darReliquia(j, "Fuego", 1)
M.avanzar(1.5) table.clear(pasos)
atacar(j, 1, "arma") M.avanzar(0.6) atacar(j, 1, "poder") M.avanzar(0.7) atacar(j, 1, "poder") M.avanzar(0.3)
revisar("Cambiar de lo que llevas empieza otra cuenta", table.concat(pasos, " ") == "1 1 2", table.concat(pasos, " "))

-- ===== Esquivar =====
teletransportar(j, 0, -150) mirar(j, v3(0, 3, -200)) M.avanzar(1.5)
e.energia = 100
local antes, p0 = e.energia, raiz(j).Position
M.pulsar(j, "Esquivar") M.avanzar(0.02)
local gasto = antes - e.energia
M.avanzar(0.4)
revisar("Esquivar te lleva lejos de un tirón y cuesta energía", math.abs(gasto - Config.Esquivar.Costo) < 1.5 and plano(raiz(j).Position - p0).Magnitude > 15, string.format("%.1f studs, %.0f de energía", plano(raiz(j).Position - p0).Magnitude, gasto))
M.avanzar(1)
local malo
M.lanzarEn("servidor", function()
	malo = C.nueva({
		nombre = "Prueba", radio = 2, pesado = false, posicion = function() return raiz(j).Position + v3(0, 0, 4) end,
		elemento = function() return nil end, arma = function() return nil end, quitarVida = function() end, curar = function() end,
	})
end)
local function pegan() local n = 0 M.lanzarEn("servidor", function() n = C.golpear(malo, e.entidad, 5, { familia = "Espada", rareza = 1, fuerza = 1 }) end) return n end
e.entidad.invulnerable = 0
revisar("Sin esquivar, el golpe de un enemigo entra", pegan() > 0)
e.energia = 60
M.pulsar(j, "Esquivar") M.avanzar(0.1)
local antesJusta = e.energia
local nada = pegan()
M.avanzar(0.05)
revisar("Quitarse en el último instante no duele y devuelve la energía", nada == 0 and e.energia >= antesJusta + Config.Esquivar.Costo - 1, string.format("%.0f → %.0f", antesJusta, e.energia))
revisar("…y se anuncia", seVe(j, "¡Esquiva justa!") ~= nil)
M.avanzar(0.4) table.clear(pasos)
atacar(j, 1, "arma") M.avanzar(1)
revisar("…y el siguiente golpe es directamente el remate", pasos[1] == 4, table.concat(pasos, " "))
M.avanzar(1.2) e.energia = 60
M.pulsar(j, "Esquivar") M.avanzar(0.3)
antesJusta = e.energia
nada = pegan()
revisar("Esquivar antes de tiempo protege, pero no da premio", nada == 0 and e.energia < antesJusta + 5)
M.avanzar(0.2)
revisar("…y la protección se acaba", pegan() > 0)
hum(j).Health = hum(j).MaxHealth

-- ===== Saltar en el aire =====
teletransportar(j, 0, -150) M.avanzar(1.2)
e.energia = 100
local alto, suelo = 0, raiz(j).Position.Y
local function sube(s) local t0 = M.tiempo() while M.tiempo() - t0 < s do M.avanzar(0.01) alto = math.max(alto, raiz(j).Position.Y - suelo) end end
local AIRE = M.Enum.Material.Air
local function brinca() -- aprieta saltar y dice si de verdad subió, y cuánta energía costó
	local e0 = e.energia
	saltar(j) sube(0.05)
	return raiz(j).AssemblyLinearVelocity.Y > 25, e0 - e.energia
end
local n0, c0 = brinca() sube(0.25)
local n1, c1 = brinca() sube(0.22)
local n2, c2 = brinca() sube(0.22)
local n3, c3 = brinca() sube(3)
revisar("En el aire se puede saltar dos veces más, y no tres", n0 and n1 and n2 and not n3 and hum(j).FloorMaterial ~= AIRE, `{n0} {n1} {n2} {n3}`)
revisar("…cada uno cuesta energía; el del piso no", c0 < 1 and math.abs(c1 - Config.SaltoAire.Costo) < 1.5 and math.abs(c2 - Config.SaltoAire.Costo) < 1.5 and c3 < 1, string.format("%.0f %.0f %.0f %.0f", c0, c1, c2, c3))
revisar("…y se llega alto", alto > 19 and alto < 25, string.format("%.1f studs", alto))
e.energia = 100 M.avanzar(0.3)
brinca() sube(0.2)
revisar("Al pisar se recuperan", (brinca()))
sube(3)
e.energia = 0 j:SetAttribute("Energia", 0)
M.lanzarEn("servidor", function() e.jugador:SetAttribute("Energia", 0) end)
saltar(j) sube(0.3)
local v0 = raiz(j).AssemblyLinearVelocity.Y
e.energia = 0 M.lanzarEn("servidor", function() e.jugador:SetAttribute("Energia", 0) end)
saltar(j) M.avanzar(0.02)
revisar("Sin energía no hay salto en el aire", raiz(j).AssemblyLinearVelocity.Y < v0)
sube(3)
e.energia = 100
for _ = 1, 50 do M.remoto(j, "Saltar") end
M.avanzar(0.1)
revisar("Pedir 50 saltos de golpe cuenta como uno", e.energia > 100 - Config.SaltoAire.Costo - 1)
e.energia = 100 M.avanzar(0.5)
p0 = raiz(j).Position
saltar(j) sube(0.25) M.pulsar(j, "Esquivar") sube(0.24)
revisar("También se esquiva en el aire", plano(raiz(j).Position - p0).Magnitude > 12 and raiz(j).Position.Y > suelo + 2, string.format("%.1f studs, a %.1f de alto", plano(raiz(j).Position - p0).Magnitude, raiz(j).Position.Y - suelo))
sube(3)

-- ===== Paso veloz =====
local P = Config.PasoVeloz
local function botonVeloz(quien)
	for _, q in M.foto({ gui = quien, soloPantalla = true }) do if q.t == "💫" then return q end end
	return nil
end
revisar("Antes del nivel que lo enseña, su botón no sale", e.partida.nivel < P.Nivel and botonVeloz(j) == nil, `nivel {e.partida.nivel}`)
p0 = raiz(j).Position
M.remoto(j, "PasoVeloz", p0 + v3(0, 0, -30)) M.avanzar(0.2)
M.pulsar(j, "PasoVeloz") M.avanzar(0.3)
revisar("…ni se puede usar", plano(raiz(j).Position - p0).Magnitude < 1 and seVe(j, "El paso veloz se aprende") ~= nil)
M.lanzarEn("servidor", function() e.partida.nivel = P.Nivel J.publicar(e) end)
local tarda = dura(function() return seVe(j, "Aprendiste el paso veloz") ~= nil end, 12)
revisar("Al llegar a ese nivel se anuncia y sale su botón", tarda < 11 and botonVeloz(j) ~= nil, string.format("a los %.1f s", tarda))
teletransportar(j, 0, -150) mirar(j, v3(0, 3, -190)) M.avanzar(0.5)
for _, x in { v3(0 / 0, 0, 0), v3(math.huge, 0, 0), 5, "x", {} } do M.remoto(j, "PasoVeloz", x) end
M.remoto(j, "PasoVeloz") M.avanzar(0.2)
revisar("Puntos falsos no mueven a nadie", plano(raiz(j).Position - v3(0, 3, -150)).Magnitude < 1 and #M.errores == 0)
local function aDonde(q, w) -- hacia dónde está libre desde q, a la altura de los ojos
	for a = 0, 330, 30 do
		local d = v3(math.sin(math.rad(a)), 0, math.cos(math.rad(a)))
		if not pared(v3(q.X, 5, q.Z), d, w + 4) then return d end
	end
	return nil
end
p0 = raiz(j).Position
local d = aDonde(p0, 40)
e.energia = 100
M.raton = nil
M.remoto(j, "PasoVeloz", p0 + d * 30 + v3(0, -3, 0)) M.avanzar(0.3)
local fue = plano(raiz(j).Position - p0)
revisar("Apareces donde apuntas", math.abs(fue.Magnitude - 30) < 3 and fue.Unit:Dot(d) > 0.98 and e.energia < 100 - P.Costo + 6, string.format("%.1f studs", fue.Magnitude))
M.avanzar(3)
revisar("…y la vigilancia no te regresa", plano(raiz(j).Position - p0 - fue).Magnitude < 1)
local aqui = raiz(j).Position
M.remoto(j, "PasoVeloz", p0) M.avanzar(0.3)
revisar("…ni se repite antes de su espera", plano(raiz(j).Position - aqui).Magnitude < 1)
M.avanzar(P.Espera)
e.energia = 100
M.remoto(j, "PasoVeloz", raiz(j).Position - d * 500) M.avanzar(0.3)
revisar("Pedir algo lejísimos sólo llega hasta su alcance", plano(raiz(j).Position - aqui).Magnitude < P.Alcance + 5 and plano(raiz(j).Position - aqui).Magnitude > 20, string.format("%.1f studs", plano(raiz(j).Position - aqui).Magnitude))
-- contra una pared: la primera que haya a 10–15 pasos de un claro de las ruinas
local desde, hacia
for x = -180, 180, 12 do
	for z = -450, -120, 12 do
		for a = 0, 315, 45 do
			local q, w = v3(x, 4.5, z), v3(math.sin(math.rad(a)), 0, math.cos(math.rad(a)))
			local c = not desde and M.workspace:Raycast(q, w * 15, C.rayos)
			if c and c.Instance.Name == "Muro" and math.abs(c.Normal.Y) < 0.1 and c.Normal:Dot(w) < -0.8 and (c.Position - q).Magnitude > 10
				and M.workspace:Raycast(q, v3(0, -6, 0), C.rayos).Instance.Name == "Suelo" then desde, hacia = q, w end
		end
	end
end
if not desde then
	revisar("Hay una pared para probar", false)
else
	M.avanzar(P.Espera)
	teletransportar(j, desde.X, desde.Z) M.avanzar(0.3)
	e.energia = 100
	local largo = (M.workspace:Raycast(desde, hacia * 17, C.rayos).Position - desde).Magnitude
	M.remoto(j, "PasoVeloz", desde + hacia * 34) M.avanzar(0.3)
	local fue2 = (raiz(j).Position - desde):Dot(hacia)
	revisar("No atraviesa paredes: se queda justo antes", fue2 > largo - 8 and fue2 < largo, string.format("la pared a %.1f; avanzó %.1f", largo, fue2))
end
-- con trampas: irse de golpe al otro lado del mapa y pedir el paso veloz para que se dé por bueno
M.avanzar(P.Espera)
teletransportar(j, 0, -150) M.avanzar(2.2)
e.energia = 100
raiz(j).CFrame = M.CFrame.new(0, 3, 420)
M.remoto(j, "PasoVeloz", v3(0, 0, 412)) M.avanzar(3.2)
revisar("Con trampas no tapa un teletransporte: regresas a donde estabas", plano(raiz(j).Position - v3(0, 3, -150)).Magnitude < 5, `quedó en z {math.floor(raiz(j).Position.Z)}`)
-- con los botones: en computadora hacia donde apunta el ratón, en celular junto al rival señalado
M.avanzar(P.Espera)
m.pos = v3(0, 0, -200) -- a medio camino, sin nada alrededor: junto a su carpa el paso se queda antes de ella, como debe ser
m.casa, m.paseo, m.raiz.CFrame = m.pos, m.pos, M.CFrame.new(m.pos)
local libre = v3(0, 0, 1)
teletransportar(j, m.pos.X + libre.X * 26, m.pos.Z + libre.Z * 26) mirar(j, m.pos) M.avanzar(0.6)
e.energia = 100
UIS.PreferredInput = M.Enum.PreferredInput.Touch
M.avanzar(0.3)
M.pulsar(j, "PasoVeloz") M.avanzar(0.4)
local queda = plano(raiz(j).Position - m.pos).Magnitude
revisar("En celular apareces junto al rival señalado", queda < 11 and queda > 2, string.format("queda a %.1f", queda))
revisar("…y su botón se llena mientras descansa", (function() local q = botonVeloz(j) return q ~= nil end)())
local function otraVez() -- otra vez lejos del rival, descansado y mirándolo
	M.avanzar(P.Espera)
	teletransportar(j, m.pos.X + libre.X * 26, m.pos.Z + libre.Z * 26) mirar(j, m.pos) M.avanzar(0.6)
	e.energia = 100
end
otraVez()
e.entidad.aturdido = M.tiempo() + 0.6
M.pulsar(j, "PasoVeloz") M.avanzar(1)
local sigue = plano(raiz(j).Position - m.pos).Magnitude
M.pulsar(j, "PasoVeloz") M.avanzar(0.4)
queda = plano(raiz(j).Position - m.pos).Magnitude
revisar("Si te aturden en ese instante no sales, pero tampoco se gasta", sigue > 20 and queda < 11, string.format("a %.1f y luego a %.1f", sigue, queda))
otraVez()
M.pulsar(j, "Esquivar") M.avanzar(0.05)
local conEsquiva = raiz(j):FindFirstChild("Impulso") ~= nil
M.pulsar(j, "PasoVeloz") M.avanzar(0.02)
revisar("Corta la esquiva: no te pasas de largo", conEsquiva and raiz(j):FindFirstChild("Impulso") == nil)
M.avanzar(0.4)
C.ejecutar, C.golpear = ejecutar, golpear
fin()
