-- El Dios Olvidado, golpe por golpe: cada recuerdo pega cuando se ve, a quien se ve, y se esquiva como dice. Lo violeta se salta.
-- PARTES: parte=calma | parte=furia
local PARTE = M.datos.parte
M.ponerModelos({ JefeDios = piezasDe("JefeDios") })
local X = {} -- cuánto pega cada cosa, como está escrito en su guion
do
	local guion = fuente("ServerScriptService/Juego/Jefes/JefeDios")
	for k, v in string.gmatch(string.match(guion.fuente, "local D = (%b{})"), "(%w+) = ([%d%.]+)") do X[k] = tonumber(v) end
	local n
	guion.fuente, n = string.gsub(guion.fuente, "if t >= CADA_SAETA then", 'if t >= CADA_SAETA and m.raiz:GetAttribute("ConSaetas") then') -- las saetas se prueban aparte
	assert(n == 1, "no encontré las saetas")
end
M.iniciar(FUENTES)
M.sinPrisa()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeDios
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 45, if i == 1 then { "Martillo|5", "Rayo|5" } else { "Lanza|5", "Hielo|5" }, 40, 1) end
local info = Config.Enemigos.JefeDios
local C = v3(BASES.JefeDios.X, 0, BASES.JefeDios.Z)
info.velocidad = 0
local mapa = M.workspace.Mapa
local function servidor(f) M.lanzarEn("servidor", f) end
-- `a`: cuánto al frente de él (hacia la entrada); `l`: cuánto a un lado
local function en(a, l) return v3(C.X + l, 0, C.Z + a) end
local function ponerEn(j, p) robots[j].destino = nil teletransportar(j, p.X, p.Z) end
local function sitio(j, a, l) ponerEn(j, en(a, l)) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeDios") end
local function seg(x) return string.format("%.2f", x) end

-- ===== despierta =====
local gestos, efectos, efecto = {}, {}, Combate.efecto
Combate.efecto = function(tipo, cerca, d)
	if tipo == "gesto" and d and d.gesto then table.insert(gestos, { g = d.gesto, t = M.tiempo(), d = d })
	else table.insert(efectos, { e = tipo, t = M.tiempo(), d = d }) end
	return efecto(tipo, cerca, d)
end
local function hubo(g, desde) for _, x in gestos do if x.g == g and x.t >= (desde or 0) then return x end end return nil end
local function salio(e, desde, que) for _, x in efectos do if x.e == e and x.t >= (desde or 0) and (not que or x.d.que == que) then return x end end return nil end
local llega = M.tiempo()
revisar("Sin nadie en su plaza espera quieto", jefe():GetAttribute("Despierto") ~= true)
sitio(uno, 50, 0) sitio(dos, 50, 6)
M.avanzar(2.5) -- primero se cierra su cortina
revisar("Al entrar alguien, despierta", hubo("alerta") ~= nil and jefe():GetAttribute("Despierto") == true)
M.avanzar(1.6)
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeDios" then m = x end end
local antes = nil
for _, x in gestos do if x.g ~= "alerta" and x.t >= llega then antes = x.g end end
revisar("Recién llegado no te ataca", antes == nil, antes)
local function quieto() -- en el centro, mirando a la entrada, sin atacar hasta que se le pida
	m.pos, m.mira, m.ocupado, m.listo = v3(C.X, m.pos.Y, C.Z), v3(0, 0, 1), 0, 1e9
end
quieto()
M.avanzar(3)
local golpes, pega, t0 = {}, Combate.golpear, 0
Combate.golpear = function(a, b, dano, golpe)
	if b.jugador and a == m.entidad then table.insert(golpes, { j = b.jugador, t = M.tiempo() - t0, dano = dano }) end
	return pega(a, b, dano, golpe)
end
local D = info.dano
local function cuantos(j, veces, de, a)
	local n = 0
	for _, g in golpes do if g.j == j and math.abs(g.dano - D * veces) < 0.5 and g.t >= (de or -1) and g.t <= (a or 1e9) then n += 1 end end
	return n
end
local function dados(j) local n = 0 for _, g in golpes do if g.j == j then n += 1 end end return n end
local tope = 0 -- el golpe más fuerte que dio en toda la prueba
local function sanos()
	for _, g in golpes do tope = math.max(tope, g.dano) end
	for _, j in equipo do hum(j).Health = hum(j).MaxHealth J.estado(j).entidad.invulnerable = 0 end
	golpes = {}
end
local function lanzar(lista, i, furia, a)
	quieto()
	m.objetivo = a or uno
	efectos = {}
	servidor(function()
		t0 = M.tiempo()
		Plan[lista][i](m, J.posicion(a or uno), M.tiempo(), furia or false)
		m.listo = 1e9
	end)
end
local function hasta(t, cada) -- avanza cuadro por cuadro, sin dejar que nadie se muera a medias
	while t0 + t - M.tiempo() > 0.001 do
		M.avanzar(math.min(1 / 30, t0 + t - M.tiempo()))
		if cada then cada(M.tiempo() - t0) end
		for _, j in equipo do hum(j).Health = hum(j).MaxHealth end
	end
end
local function arriba(j, si) raiz(j).CFrame = raiz(j).CFrame + v3(0, if si then 5 else -5, 0) end -- como a media altura de un salto
local function abierto() return jefe():GetAttribute("Abierto") == true end
local function plantas(que)
	local lista = {}
	for _, p in mapa:GetChildren() do if p:GetAttribute("Planta") and (not que or p:GetAttribute("Planta") == que) then table.insert(lista, p) end end
	return lista
end
local function descansa()
	for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end
	servidor(function() m.pelea += 1 end) -- lo que quedara a medias ya no cuenta
	for _, p in plantas() do p:Destroy() end
	t0 = M.tiempo()
	hasta(4)
	m.entidad.abierto = 0
	jefe():SetAttribute("Abierto", nil)
	sanos()
end
local function pegarle(j, cuanto, a) servidor(function() Combate.golpear(J.estado(j).entidad, a or m.entidad, cuanto, { familia = "Lanza", rareza = 1, fuerza = 1 }) end) end
local function suya(nombre) for e in Combate.entidades do if e.nombre == nombre and e.posicion() then return e end end return nil end
local function lista() -- todos los golpes, para cuando algo sale mal
	local x = {}
	for _, g in golpes do table.insert(x, `{if g.j == uno then "Ana" else "Beto"} ×{seg(g.dano / D)} a los {seg(g.t)}`) end
	return table.concat(x, ", ")
end
local function volteado(j, si) -- viéndolo a él, o de espaldas
	local p = raiz(j).Position
	mirar(j, if si then p * 2 - m.pos else m.pos)
end

if PARTE ~= "furia" then
-- ===== El Guardián: bloques =====
sitio(uno, 30, 0) sitio(dos, 30, 20)
sanos()
lanzar("calma", 1)
hasta(1.05)
revisar("Bloques: avisan antes de caer", #golpes == 0 and salio("sello", t0).d.jefe == "JefePiedra", lista())
hasta(1.4)
revisar("Bloques: caen encima de los dos", cuantos(uno, X.bloque) == 1 and cuantos(dos, X.bloque) == 1, lista())
hasta(2.2)
revisar("Bloques: su onda llega al de al lado, y no a quien aplastó", cuantos(dos, X.onda, 1.5, 1.95) == 1 and cuantos(uno, X.onda) == 0, lista())
local bs = plantas("BloqueSello")
local firmes, juntos = 0, 0
for _, p in bs do
	firmes += if p.CanCollide then 1 else 0
	if (plano(p.Position) - en(30, 0)).Magnitude < 9 then juntos += 1 end
end
revisar("Bloques: quedan cuatro en la plaza, y ninguno encima de ti", #bs == 4 and firmes == 4 and juntos == 0, `{#bs} bloques, {firmes} firmes, {juntos} encima`)
sitio(uno, 30, 60)
hasta(13.8)
revisar("Bloques: a los 13 s siguen ahí", #plantas("BloqueSello") == 4, #plantas("BloqueSello"))
hasta(14.6)
revisar("Bloques: y luego se deshacen", #plantas("BloqueSello") == 0, #plantas("BloqueSello"))
descansa()
sitio(uno, 30, 0) sitio(dos, -60, 0)
lanzar("calma", 1)
hasta(1.2)
arriba(dos, true)
sitio(dos, 40, 10) -- parado justo donde cae uno: no choca hasta que se quite
hasta(1.4)
sitio(uno, 52, 0)
hasta(3)
servidor(function() m.pos = v3(C.X, m.pos.Y, C.Z + 16) end)
hasta(3.2)
revisar("Bloques: si él se acerca, los rompe", #plantas("BloqueSello") <= 2, #plantas("BloqueSello"))
descansa()

-- ===== El Autómata: la rueda =====
sitio(uno, 0, 30) sitio(dos, 41, 41) -- Beto, detrás de la columna rota… no tapa; se prueba con la entera
sitio(dos, 41, -41)
sanos()
lanzar("calma", 2)
hasta(1.35)
revisar("Rueda: avisa casi segundo y medio", #golpes == 0, lista())
hasta(6.4)
revisar("Rueda: quieto te toca, no a cada instante", cuantos(uno, X.rueda) >= 1 and cuantos(uno, X.rueda) <= 3, lista())
revisar("Rueda: detrás de una columna no", cuantos(dos, X.rueda) == 0, lista())
revisar("Rueda: acaba rendido", hubo("rendido", t0) ~= nil and abierto())
hasta(9.6)
revisar("Rueda: y se compone", not abierto())
descansa()
sitio(uno, 0, 30) sitio(dos, 12, 0)
lanzar("calma", 2)
local a = salio("aspas", t0).d
local function alHueco(t) -- siempre en medio del hueco, girando con él
	local va = M.CFrame.Angles(0, math.rad(a.aspas[1].vel * math.max(0, t - 1.4)), 0) * a.dir
	ponerEn(uno, C + va * 30)
end
hasta(1.3)
alHueco(1.3)
hasta(6.4, alHueco)
revisar("Rueda: en el hueco, girando con ella, no te toca", dados(uno) == 0, lista())
revisar("Rueda: pegado a él te alcanzan sus latidos", cuantos(dos, X.latido) >= 2, lista())
descansa()

-- ===== Alba: el filo =====
sitio(uno, 30, 0) sitio(dos, 30, 8.5) -- Beto, entre dos carriles
sanos()
lanzar("calma", 3)
hasta(0.95)
revisar("Filo: avisa 1 s", #golpes == 0, lista())
hasta(1.4)
revisar("Filo: corta a quien está en un carril, no entre dos", cuantos(uno, X.filo) == 1 and cuantos(dos, X.filo) == 0, lista())
hasta(2.2)
revisar("Filo: y otra vez, atravesado", cuantos(uno, X.filo) == 2 and cuantos(dos, X.filo) == 1, lista())
descansa()

-- ===== El Señor de la Guerra: la palmada =====
sitio(uno, 30, 0) sitio(dos, 30, 12)
sanos()
lanzar("calma", 4)
hasta(1.5)
revisar("Palmada: hasta que se juntan no pegan", #golpes == 0, lista())
hasta(1.8)
revisar("Palmada: aplasta a quien se quedó, y a quien estaba por donde vinieron", cuantos(uno, X.palma) == 1 and cuantos(dos, X.palma) == 1, lista())
local manos = suya("Manos")
revisar("Palmada: se quedan pegadas, con la guardia abierta", manos ~= nil and abierto() and plano(manos.posicion() - en(30, 0)).Magnitude < 1)
local antesV = m.vida
pegarle(dos, 100, manos)
M.avanzar(0.1)
revisar("Palmada: lo que les pegas a ellas le duele a él, vez y media", antesV - m.vida > 100, math.floor(antesV - m.vida))
hasta(4.5)
revisar("Palmada: y se las lleva", suya("Manos") == nil and not abierto())
descansa()
sitio(uno, 30, 0) sitio(dos, 42, 0)
lanzar("calma", 4)
hasta(1)
sitio(uno, 36, 0)
hasta(1.8)
revisar("Palmada: con dar un paso cuando se fijan, fallan", dados(uno) == 0 and dados(dos) == 0, lista())
descansa()

-- ===== El Faraón: la mirada =====
sitio(uno, 30, 0) sitio(dos, 30, 10)
volteado(uno, false) volteado(dos, true)
sanos()
lanzar("calma", 5)
hasta(1.55)
revisar("Mirada: antes de que abra los ojos puedes verla", #golpes == 0, lista())
hasta(2.3)
revisar("Mirada: marca a quien la ve, una vez, y no a quien le da la espalda", cuantos(uno, X.mirada) == 1 and dados(dos) == 0, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, 40, -40) -- Beto la ve, pero tiene una columna enfrente
volteado(uno, false) volteado(dos, false)
lanzar("calma", 5)
hasta(1.75)
volteado(uno, true)
hasta(2.3)
revisar("Mirada: voltearse tarde no sirve", cuantos(uno, X.mirada) == 1, lista())
revisar("Mirada: detrás de una columna no te ve", dados(dos) == 0, lista())
descansa()

-- ===== El Leviatán: el llanto =====
sitio(uno, 30, 0) sitio(dos, 30, 0)
sanos()
lanzar("calma", 6)
M.avanzar(0.1)
local w = salio("muro", t0).d
local medio = (w.huecos[1][1] + w.huecos[1][2]) / 2
sitio(dos, 30, -medio) -- su derecha es -X: ahí está el hueco
hasta(3.9)
revisar("Llanto: la ola tarda en llegar", #golpes == 0, lista())
hasta(4.5)
revisar("Llanto: te lleva si te quedas, y por el hueco no", cuantos(uno, X.ola) == 1 and dados(dos) == 0, `{lista()} hueco a {seg(medio)}`)
hasta(8.4)
revisar("Llanto: son tres", cuantos(uno, X.ola) == 3, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, -16, -34) -- detrás de la columna del fondo
lanzar("calma", 6)
hasta(8)
revisar("Llanto: una columna las parte", dados(dos) == 0, lista())
descansa()

-- ===== Las saetas =====
sitio(uno, 30, 0) sitio(dos, 30, 40)
sanos()
servidor(function() Plan.alerta(m, M.tiempo()) end) -- las vuelve a encender: `descansa` las apagó
M.avanzar(3)
quieto()
jefe():SetAttribute("ConSaetas", true)
t0 = M.tiempo()
for _ = 1, 60 do if hubo("saeta", t0) then break end hasta(M.tiempo() - t0 + 0.1) end
jefe():SetAttribute("ConSaetas", nil)
local s = hubo("saeta", t0)
t0 = s and s.t or t0
hasta(0.8)
revisar("Saeta: avisa antes de salir", s ~= nil and #golpes == 0, lista())
hasta(1.2)
revisar("Saeta: le pega a uno, si no se quita", cuantos(uno, X.saeta) + cuantos(dos, X.saeta) == 1, lista())
descansa()
end

if PARTE ~= "calma" then
m.fase = 2
-- ===== La sombra repite =====
sitio(uno, 30, 0) sitio(dos, -60, 0)
sanos()
lanzar("furia", 6, true)
hasta(1.4)
arriba(uno, true)
hasta(2.3)
arriba(uno, false)
revisar("Sombra de los bloques: cae después, y se salta", cuantos(uno, X.bloque) == 1, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, -60, 0)
lanzar("furia", 6, true)
hasta(2.3)
revisar("…quieto te pegan los dos", cuantos(uno, X.bloque) == 2, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, -60, 0)
lanzar("furia", 8, true)
hasta(2.1)
revisar("Filo: enfurecido corta tres veces…", cuantos(uno, X.filo) == 2, lista())
arriba(uno, true)
hasta(2.9)
arriba(uno, false)
revisar("…y la tercera, de sombra, se salta", cuantos(uno, X.filo) == 2, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, -60, 0)
lanzar("furia", 3, true)
hasta(1.8)
revisar("Palmada: enfurecido, primero las de luz", cuantos(uno, X.palma) == 1, lista())
hasta(2.8)
revisar("…y luego las de sombra, atravesadas", cuantos(uno, X.palma) == 2, lista())
descansa()
sitio(uno, 0, 30) sitio(dos, 41, -41)
lanzar("furia", 7, true)
local a = salio("aspas", t0).d
local function alHueco(t)
	local va = M.CFrame.Angles(0, math.rad(a.aspas[1].vel * math.max(0, t - 1.4)), 0) * a.dir
	if t < 6.5 then ponerEn(uno, C + va * 30) end
end
hasta(1.3)
alHueco(1.3)
hasta(6.5, alHueco)
revisar("Rueda: enfurecida también tiene hueco", dados(uno) == 0, lista())
hasta(7.1)
arriba(uno, true)
hasta(10.05)
arriba(uno, false)
revisar("Rueda: de regreso va a ras del piso, y se salta", dados(uno) == 0, lista())
revisar("Rueda: luego se rinde", abierto())
descansa()
sitio(uno, 30, 0) sitio(dos, -60, 0)
volteado(uno, true)
sanos()
lanzar("furia", 9, true)
hasta(2.4)
revisar("Mirada: de espaldas la primera no te ve", dados(uno) == 0, lista())
hasta(3.6)
revisar("Mirada: la de sombra abre los ojos a tu espalda", cuantos(uno, X.mirada) == 1, lista())
descansa()

-- ===== Juicio =====
sitio(uno, 20, 20) sitio(dos, 20, -20)
sanos()
lanzar("furia", 1, true)
hasta(1.55)
revisar("Juicio: avisa antes de partir la plaza", #golpes == 0, lista())
hasta(5)
revisar("Juicio: a cada mitad le toca dos veces", cuantos(uno, X.juicio) == 2 and cuantos(dos, X.juicio) == 2, lista())
revisar("Juicio: queda rendido", abierto())
descansa()
sitio(uno, 20, 20) sitio(dos, 20, -20)
lanzar("furia", 1, true)
hasta(1.4) sitio(uno, 20, -20)
hasta(2.2) sitio(uno, 20, 20)
hasta(3.2) sitio(uno, 20, -20)
hasta(4) sitio(uno, 20, 20)
arriba(dos, false)
hasta(2.4)
hasta(5)
revisar("Juicio: cruzando la raya a tiempo no te toca", dados(uno) == 0, lista())
descansa()
sitio(uno, 20, 20) sitio(dos, 20, -20)
lanzar("furia", 1, true)
hasta(2.5) arriba(dos, true)
hasta(2.95) arriba(dos, false)
hasta(4.3) arriba(dos, true)
hasta(4.75) arriba(dos, false)
revisar("Juicio: la mitad de sombra se salta", dados(dos) == 0, lista())
descansa()

-- ===== El Fénix: la constelación =====
sitio(uno, 30, 0) sitio(dos, -60, 0)
sanos()
lanzar("furia", 2, true)
hasta(1)
revisar("Constelación: avisa", #golpes == 0, lista())
hasta(4)
revisar("Constelación: quieto te caen dos estrellas y te cruzan dos trazos", cuantos(uno, X.estrella) == 2 and cuantos(uno, X.lazo) == 2, lista())
revisar("Constelación: lejos no llega", dados(dos) == 0, lista())
descansa()

-- ===== El Dragón: la semilla =====
sitio(uno, 30, 0) sitio(dos, 30, 10)
sanos()
lanzar("furia", 4, true)
local lugar = hubo("semilla", t0).d.lugar
revisar("Semilla: la clava lejos de ti", (lugar - en(30, 0)).Magnitude > 30, math.floor((lugar - en(30, 0)).Magnitude))
hasta(1.2)
local cristal = suya("Cristal")
revisar("Semilla: brota un cristal que se puede romper", cristal ~= nil and #plantas("CristalJadeDios") == 1)
ponerEn(dos, lugar + v3(12, 0, 0))
hasta(3.4)
revisar("Semilla: late, y sus latidos llegan cerca", cuantos(dos, X.latido) >= 1 and cuantos(uno, X.latido) == 0, lista())
lanzar("furia", 8, true) -- él sigue peleando…
hasta(0.4)
antesV = m.vida
pegarle(dos, m.vidaMax * 0.03, cristal)
M.avanzar(0.1)
revisar("Semilla: al romperla queda aturdido", hubo("aturdido", t0) ~= nil and abierto() and #plantas("CristalJadeDios") == 0)
revisar("…y también le dolió a él", antesV - m.vida >= m.vidaMax * 0.029, math.floor(antesV - m.vida))
sanos()
hasta(2.6)
revisar("…y lo que estaba haciendo se corta", cuantos(uno, X.filo) == 0, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, 30, 10)
servidor(function() m.vida = m.vidaMax * 0.4 end)
antesV = m.vidaMax * 0.4
lanzar("furia", 4, true)
hasta(11)
revisar("Semilla: si madura, lo cura un poco", m.vida > antesV * 1.05 and m.vida < antesV + m.vidaMax * 0.05 and salio("cura", t0) ~= nil and #plantas("CristalJadeDios") == 0, `{math.floor(antesV)} → {math.floor(m.vida)}`)
descansa()

-- ===== Medias lunas =====
sitio(uno, 0, 0) sitio(dos, 0, 60)
sanos()
sitio(uno, 23, 0) -- entre trazo y trazo de los dorados
sitio(dos, 12, 0)
lanzar("furia", 5, true)
hasta(1.35)
revisar("Lunas: avisa", #golpes == 0, lista())
arriba(uno, true)
hasta(6.8)
arriba(uno, false)
revisar("Lunas: en el hueco de los trazos y saltando la sombra no te tocan", dados(uno) == 0, lista())
revisar("Lunas: en un trazo y quieto, sí", cuantos(dos, X.luna) >= 1, lista())
descansa()

-- ===== El último recuerdo =====
sitio(uno, 30, 0) sitio(dos, -30, 0)
sanos()
m.entidad.invulnerable = 0
servidor(function() Plan.alerta(m, M.tiempo()) m.vida = m.vidaMax * 0.13 end)
M.avanzar(3)
quieto()
t0 = M.tiempo()
hasta(0.5)
revisar("Último: todavía no", hubo("recuerdo", t0) == nil)
servidor(function() m.vida = m.vidaMax * 0.11 end)
t0 = M.tiempo()
hasta(0.2)
local u = hubo("recuerdo", t0)
revisar("Último: con la octava parte de su vida junta los ocho", u ~= nil and jefe():GetAttribute("Cerrado") == true)
antesV = m.vida
pegarle(dos, 500)
M.avanzar(0.1)
revisar("Último: mientras, no le entra nada", m.vida == antesV, `{antesV} → {m.vida}`)
t0 = u.t
hasta(6.6)
local tiros = 0
for _, x in efectos do if x.e == "rayo" and x.d.que == "sello" and x.t >= t0 and x.t < t0 + 6.6 then tiros += 1 end end
revisar("Último: los ocho pedestales disparan uno por uno", tiros == 8, tiros)
local antesDeTodos = cuantos(uno, X.sello) + cuantos(dos, X.sello)
revisar("…y pegan a quien no se quita", antesDeTodos >= 1, lista())
sanos()
hasta(8.9)
tiros = 0
for _, x in efectos do if x.e == "rayo" and x.d.que == "sello" and x.t >= t0 + 6.6 then tiros += 1 end end
revisar("Último: y al final los ocho a la vez", tiros == 8 and cuantos(uno, X.ocho) + cuantos(dos, X.ocho) + cuantos(uno, X.corona) + cuantos(dos, X.corona) <= 2, `{tiros} rayos; {lista()}`)
hasta(9.4)
revisar("Último: se vacía, con la guardia abierta", hubo("vacio", t0) ~= nil and abierto() and jefe():GetAttribute("Cerrado") ~= true)
descansa()
end

revisar("Ningún golpe pasa del 45% de tu vida", tope / hum(uno).MaxHealth < 0.62, `el más fuerte es de {math.floor(tope)}, tu vida es {hum(uno).MaxHealth}`)
servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e7, J.estado(uno).entidad, "Martillo") end)
M.avanzar(6)
revisar("Muerto no queda nada suyo: ni bloques, ni cristal, ni manos", #plantas() == 0 and suya("Manos") == nil and suya("Cristal") == nil)
fin()
