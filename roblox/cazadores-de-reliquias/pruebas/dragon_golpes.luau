-- El Dragón de Jade, golpe por golpe: cada uno pega cuando se ve, a quien se ve, y se esquiva como dice. Y sus campanas.
M.ponerModelos({ JefeDragon = piezasDe("JefeDragon") })
local X = {} -- cuánto pega cada cosa, como está escrito en su guion
do
	local guion = fuente("ServerScriptService/Juego/Jefes/JefeDragon")
	for k, v in string.gmatch(string.match(guion.fuente, "local D = (%b{})"), "(%w+) = ([%d%.]+)") do X[k] = tonumber(v) end
	local n, k
	guion.fuente, n = string.gsub(guion.fuente, "CAEN, BAJA, FAROL = %d+", "CAEN, BAJA, FAROL = 1e9") -- los faroles y las campanas malditas se prueban aparte (dragon)
	guion.fuente, k = string.gsub(guion.fuente, "DOBLAN, TANE, HASTA_DONDE = %d+", "DOBLAN, TANE, HASTA_DONDE = 1e9")
	assert(n == 1 and k == 1, "no encontré los faroles o las campanas")
end
M.iniciar(FUENTES)
M.sinPrisa()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeDragon
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 36, if i == 1 then { "Martillo|5", "Rayo|5" } else { "Lanza|5", "Hielo|5" }, 30, 1) end
local info = Config.Enemigos.JefeDragon
local C = v3(BASES.JefeDragon.X, 0, BASES.JefeDragon.Z)
info.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
-- `a`: cuánto al frente de él (hacia la entrada); `l`: cuánto a un lado
local function en(a, l) return v3(C.X + l, 0, C.Z + a) end
local function sitio(j, a, l) local p = en(a, l) robots[j].destino = nil teletransportar(j, p.X, p.Z) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeDragon") end
local function seg(x) return string.format("%.2f", x) end

-- ===== despierta =====
local gestos, muros, vientos, toques, efecto = {}, {}, {}, {}, Combate.efecto
Combate.efecto = function(tipo, cerca, d)
	if tipo == "gesto" and d and d.gesto then table.insert(gestos, { g = d.gesto, t = M.tiempo(), d = d }) end
	if tipo == "muro" then table.insert(muros, d) end
	if tipo == "corriente" then table.insert(vientos, d) end
	if tipo == "campana" then table.insert(toques, d) end
	return efecto(tipo, cerca, d)
end
local function hubo(g, desde) for _, x in gestos do if x.g == g and x.t >= (desde or 0) then return x end end return nil end
local function otro(desde) for _, x in gestos do if x.g ~= "alerta" and x.t >= desde then return x end end return nil end
local llega = M.tiempo()
revisar("Sin nadie en su patio duerme", jefe():GetAttribute("Despierto") ~= true)
sitio(uno, 50, 0) sitio(dos, 50, 6)
M.avanzar(2.5) -- primero se cierra su cortina
revisar("Al entrar alguien, despierta", hubo("alerta") ~= nil and jefe():GetAttribute("Despierto") == true)
M.avanzar(1.6)
revisar("Recién llegado no te ataca: primero termina de levantarse", otro(llega) == nil, otro(llega) and otro(llega).g)
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeDragon" then m = x end end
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
local tope = 0 -- el golpe más fuerte que dio en toda la prueba
local function sanos()
	for _, g in golpes do tope = math.max(tope, g.dano) end
	for _, j in equipo do hum(j).Health = hum(j).MaxHealth J.estado(j).entidad.invulnerable = 0 end
	golpes = {}
end
local function lanzar(lista, i, furia, a)
	quieto()
	m.objetivo = a or uno
	servidor(function()
		t0 = M.tiempo()
		Plan[lista][i](m, J.posicion(a or uno), M.tiempo(), furia or false)
		m.listo = 1e9
	end)
end
local function hasta(t) -- avanza cuadro por cuadro, sin dejar que nadie se muera a medias
	while t0 + t - M.tiempo() > 0.001 do
		M.avanzar(math.min(1 / 30, t0 + t - M.tiempo()))
		for _, j in equipo do hum(j).Health = hum(j).MaxHealth end
	end
end
local function arriba(j, si) raiz(j).CFrame = raiz(j).CFrame + v3(0, if si then 5 else -5, 0) end -- como a media altura de un salto
local function abierto() return jefe():GetAttribute("Abierto") == true end
local function descansa()
	for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end
	t0 = M.tiempo()
	hasta(10)
	sanos()
end
local function pegarle(j, cuanto, a) servidor(function() Combate.golpear(J.estado(j).entidad, a or m.entidad, cuanto, { familia = "Lanza", rareza = 1, fuerza = 1 }) end) end
-- ¿le llega a él un golpe de `radio` dado en ese lugar?
local function leLlega(a, l, radio) for _, x in Combate.enCirculo(J.estado(uno).entidad, en(a, l) + v3(0, 3, 0), radio) do if x == m.entidad then return true end end return false end
local function lista() -- todos los golpes, para cuando algo sale mal
	local x = {}
	for _, g in golpes do table.insert(x, `{if g.j == uno then "Ana" else "Beto"} ×{seg(g.dano / D)} a los {seg(g.t)}`) end
	return table.concat(x, ", ")
end
revisar("Se le puede pegar de la barbilla a la cola, no más allá", leLlega(14, 0, 4) and leLlega(-20, 0, 4) and leLlega(0, 7, 4) and not leLlega(30, 0, 4) and not leLlega(0, 26, 4))

-- ===== Zarpazos ===== : una mano, la otra (que suelta un filo) y las dos juntas
sitio(uno, 17, 0) sitio(dos, 48, 0)
sanos()
lanzar("calma", 1)
hasta(0.7)
revisar("Zarpazo: antes de que baje la mano no pega", #golpes == 0, lista())
hasta(2.4)
-- la segunda mano te avienta: o te alcanza el filo que salió con ella, o te toca el remate; nunca los dos
revisar("Zarpazo: quieto enfrente te pegan una mano, la otra y algo más", cuantos(uno, X.garra, 0.7, 0.95) == 1 and cuantos(uno, X.garra, 1.3, 1.55) == 1 and cuantos(uno, X.manos, 1.95, 2.2) + cuantos(uno, X.ola, 1.5, 2) == 1, lista())
revisar("Zarpazo: de lejos sólo te alcanza el filo que vuela, cuando llega", cuantos(dos, X.garra) == 0 and cuantos(dos, X.ola, 1.7, 2.1) == 1, lista())
descansa()
sitio(uno, 17, 0) sitio(dos, -24, 0)
lanzar("calma", 1)
hasta(2.4)
revisar("Zarpazo: a su espalda no llega", cuantos(dos, X.garra) + cuantos(dos, X.manos) + cuantos(dos, X.ola) == 0, lista())
descansa()

-- ===== Cristales ===== : cuatro filas y luego tres a donde estés; al rato truenan
sitio(uno, 30, 0) sitio(dos, 29.3, 5.85) -- Ana en el hueco de en medio; Beto sobre una fila
sanos()
lanzar("calma", 2)
hasta(0.88)
revisar("Cristales: avisa antes de brotar", #golpes == 0, lista())
hasta(1.7)
revisar("Cristales: la primera pisada le pega a quien está en una fila, no entre dos", cuantos(dos, X.cristal, 1.05, 1.4) == 1 and cuantos(uno, X.cristal) == 0, lista())
hasta(3)
revisar("Cristales: la segunda va a donde estés", cuantos(uno, X.cristal, 1.9, 2.25) == 1, lista())
hasta(7.3)
revisar("Cristales: clavados no lastiman", cuantos(uno, X.truena) + cuantos(dos, X.truena) == 0, lista())
sitio(uno, 30, 0) sitio(dos, -30, 0)
hasta(9.6)
revisar("Cristales: al rato truenan, una vez por pisada", cuantos(uno, X.truena, 8.7, 9.3) == 1 and cuantos(dos, X.truena) == 0, lista())
descansa()

-- ===== Aliento ===== : barre medio patio; se salva quien está bajo su barbilla o detrás de un pilar
sitio(uno, 30, 0) sitio(dos, 10, 0)
sanos()
lanzar("calma", 3)
hasta(1.05)
revisar("Aliento: inhala más de un segundo", hubo("aliento", t0) == nil and #golpes == 0 or hubo("aliento", t0) ~= nil and #golpes == 0, lista())
hasta(2.6)
revisar("Aliento: te quema al pasar por ti", cuantos(uno, X.aliento, 1.6, 2.1) == 1, lista())
revisar("Aliento: bajo su barbilla no llega", cuantos(dos, X.aliento) + cuantos(dos, X.arde) == 0, lista())
hasta(3)
revisar("Aliento: acaba jadeando, con la guardia abierta y la cabeza al alcance", abierto() and leLlega(24, 0, 4))
hasta(4.2)
revisar("Aliento: el piso queda ardiendo", cuantos(uno, X.arde) >= 2 and cuantos(uno, X.arde) <= 8, cuantos(uno, X.arde))
hasta(4.6)
revisar("Aliento: luego levanta la cabeza", not abierto() and not leLlega(30, 0, 4))
descansa()
local r = 60 -- detrás del pilar de 30 grados
sitio(uno, 30, 0) sitio(dos, r * math.cos(math.rad(30)), r * math.sin(math.rad(30)))
lanzar("calma", 3)
hasta(3)
revisar("Aliento: detrás de un pilar no te toca", cuantos(dos, X.aliento) == 0 and cuantos(uno, X.aliento) == 1, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, -40, 0)
lanzar("calma", 2) -- siembra…
hasta(3.2)
sanos()
lanzar("calma", 3) -- …y sopla
hasta(3.6)
revisar("Aliento: sus cristales truenan cuando el fuego los toca, sin esperar", cuantos(uno, X.truena) >= 1, lista())
descansa()

-- ===== Coletazo ===== : la cola a ras del piso por un lado, y luego la maza que te sigue
sitio(uno, 30, 0) sitio(dos, 30, 13)
sanos()
lanzar("calma", 4)
hasta(0.95)
revisar("Coletazo: avisa 1 s", hubo("coletazo", t0) ~= nil and #golpes == 0, lista())
arriba(uno, true)
hasta(1.7)
arriba(uno, false)
revisar("Coletazo: se salta, y a quien no salta le pega una vez", cuantos(uno, X.cola) == 0 and cuantos(dos, X.cola, 1, 1.6) == 1, lista())
sitio(dos, 30, 13)
hasta(2.6)
revisar("Coletazo: la maza avisa antes de caer", cuantos(uno, X.maza) == 0, lista())
hasta(2.85)
revisar("Coletazo: cae donde te quedaste", cuantos(uno, X.maza, 2.6, 2.85) == 1, lista())
hasta(3.4)
revisar("Coletazo: su onda llega a los de al lado, y no a quien aplastó", cuantos(dos, X.onda, 2.8, 3.2) == 1, lista())
revisar("Coletazo: se le queda clavada: le duele ahí, y más", abierto() and leLlega(30, 0, 4))
local antesV = m.vida
pegarle(dos, 100)
M.avanzar(0.1)
revisar("Coletazo: vez y media", antesV - m.vida > 100, math.floor(antesV - m.vida))
hasta(5.2)
revisar("Coletazo: y la desclava", not abierto() and not leLlega(30, 0, 4))
descansa()
sitio(uno, 6, 0) sitio(dos, 30, 40)
lanzar("calma", 4)
hasta(1.7)
revisar("Coletazo: pegado a él, o más allá de su cola, no llega", cuantos(uno, X.cola) == 0 and cuantos(dos, X.cola) == 0, lista())
descansa()

-- ===== Salto ===== : te sigue con la mirada, se fija y te cae encima; dos veces
sitio(uno, 30, 0) sitio(dos, 30, 15)
sanos()
lanzar("calma", 5)
hasta(1.2)
revisar("Salto: hasta que cae no pega", #golpes == 0, lista())
hasta(1.85)
revisar("Salto: aplasta a quien se quedó y su onda llega al de al lado", cuantos(uno, X.salto, 1.2, 1.4) == 1 and cuantos(dos, X.salto) == 0 and cuantos(dos, X.onda, 1.65, 1.9) == 1, lista())
revisar("Salto: él ya está ahí", plano(m.pos - en(25, 0)).Magnitude < 3, seg(plano(m.pos - en(25, 0)).Magnitude))
hasta(2.9)
revisar("Salto: y otra vez", cuantos(uno, X.salto) == 2, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, -60, 0)
lanzar("calma", 5)
for i = 1, 26 do -- corriendo de lado, sin parar
	hasta(i * 0.1)
	sitio(uno, 36 * math.cos(i * 0.055), 36 * math.sin(i * 0.055))
end
revisar("Salto: corriendo de lado no te cae", cuantos(uno, X.salto) == 0, lista())
descansa()

-- ===== Encima de él ===== : los ataques de lejos no sirven contigo pegado; aletea y brinca hacia atrás
sitio(uno, 12, 0) sitio(dos, 40, 20)
sanos()
m.pos = v3(C.X, m.pos.Y, C.Z)
lanzar("calma", 2)
hasta(0.6)
revisar("Atrás: aletea y avisa", hubo("atras", t0) ~= nil and #golpes == 0, lista())
hasta(1.2)
revisar("Atrás: avienta a quien tenía pegado y se aleja", cuantos(uno, X.atras, 0.6, 0.8) == 1 and plano(m.pos - C).Magnitude > 12, `{lista()}; a {seg(plano(m.pos - C).Magnitude)}`)
hasta(1.4)
revisar("Atrás: y desde ahí ataca", hubo("cristales", t0) ~= nil)
quieto() -- que no siga solo con el que viene
descansa()

-- ===== Las campanas =====
local campanas = {}
for e in Combate.entidades do if e.nombre == "Campana" then table.insert(campanas, e) end end
revisar("Sus cuatro campanas se pueden golpear", #campanas == 4, #campanas)
local function pieza(e) for _, p in M.workspace.Mapa:GetDescendants() do if p:GetAttribute("Campana") == "JefeDragon" and (p.Position - e.posicion()).Magnitude < 1 then return p end end return nil end
sitio(uno, 30, 0) sitio(dos, -60, 0)
sanos()
toques = {}
lanzar("calma", 3)
hasta(0.7)
pegarle(dos, 10, campanas[1])
hasta(1.2)
revisar("Campana: a media inhalada, el toque lo tumba", hubo("aturdido", t0) ~= nil and abierto() and #toques == 1 and toques[1].sirve == true, `{#toques} toques`)
hasta(3.4)
revisar("Campana: el aliento ya no sale", cuantos(uno, X.aliento) + cuantos(uno, X.arde) == 0, lista())
revisar("Campana: queda tirado 2.6 s", abierto())
hasta(4)
revisar("Campana: y se levanta", not abierto())
revisar("Campana: la que tocaste se duerme, y él se tapa los oídos de las demás", pieza(campanas[1]):GetAttribute("Dormida") == true and pieza(campanas[2]):GetAttribute("Dormida") == true)
pegarle(dos, 10, campanas[2])
M.avanzar(1)
revisar("Campana: otra enseguida suena sorda", #toques == 2 and toques[2].sorda == true and not abierto())
M.avanzar(17)
revisar("Campana: a los 20 s las demás ya sirven; la que tocaste, no", pieza(campanas[2]):GetAttribute("Dormida") == nil and pieza(campanas[1]):GetAttribute("Dormida") == true)
local donde = campanas[2].posicion()
local va = plano(C - donde).Unit * 7
teletransportar(uno, donde.X + va.X, donde.Z + va.Z) robots[uno].destino = nil
mirar(uno, plano(donde))
M.avanzar(0.3)
toques = {}
atacar(uno, 1, "arma")
M.avanzar(1.2)
revisar("Campana: con un golpe de verdad también", #toques >= 1 and toques[1].sirve == true and abierto(), `{#toques} toques`)
quieto()
descansa()

-- ===== Cambio de fase =====
quieto()
sitio(uno, 20, 0) sitio(dos, -43.3, 17) -- Beto junto a uno de los pilares que va a tirar
sanos()
servidor(function()
	m.vida = m.vidaMax * 0.5
	t0 = M.tiempo()
	m.fase = 2
	Plan.cambio(m, M.tiempo())
	m.listo = 1e9
end)
hasta(0.7)
local v2 = m.vida
pegarle(uno, 300)
M.avanzar(0.1)
revisar("Mientras se transforma no le entra nada", m.vida == v2)
revisar("Todavía es de jade", jefe():GetAttribute("Fase") ~= 2)
hasta(1.2)
revisar("Se le rompe la piel de estatua", jefe():GetAttribute("Fase") == 2)
hasta(2.6)
revisar("Tira los pilares del fondo, avisando dónde", cuantos(dos, X.pilar, 1.3, 1.6) == 1 and cuantos(uno, X.pilar) == 0, lista())
hasta(3.2)
revisar("Y ruge: empuja a quien está cerca", cuantos(uno, X.ruge, 2.7, 3) == 1 and cuantos(dos, X.ruge) == 0, lista())
M.avanzar(1)
sanos()
descansa()

-- ===== Enfurecido =====
sitio(uno, 17, 0) sitio(dos, 48, 0)
lanzar("furia", 1, true)
hasta(3.2)
revisar("Zarpazo enfurecido: del remate salen otros tres filos", cuantos(dos, X.ola) == 2, lista())
descansa()

-- la perla cazadora
sitio(uno, 30, 0) sitio(dos, -60, 0)
sanos()
pegarle(uno, 1) -- ya cuenta como que pelea: su vida se acomoda a cuántos son antes de medir
M.avanzar(0.3)
lanzar("furia", 2, true)
hasta(0.7)
local function laPerla() for e in Combate.entidades do if e.nombre == "Perla" then return e end end return nil end
revisar("Perla: sale de su pecho", laPerla() ~= nil and jefe():GetAttribute("Caza") == true)
hasta(2.7)
local p = laPerla() and laPerla().posicion()
revisar("Perla: te persigue y no pega hasta que se para y avisa", p ~= nil and plano(p - raiz(uno).Position).Magnitude < 5 and #golpes == 0, `{p and seg(plano(p - raiz(uno).Position).Magnitude)}; {lista()}`)
hasta(3.2)
revisar("Perla: descarga su columna, y los rayos una sola vez", cuantos(uno, X.perla, 2.7, 3) == 1 and cuantos(uno, X.rayos, 2.8, 3.1) == 1, lista())
hasta(4)
local v3a = m.vida
pegarle(uno, 100, laPerla())
M.avanzar(0.05)
revisar("Perla: lo que le quitas a ella se lo quitas a él, y de más", v3a - m.vida >= 145, seg(v3a - m.vida))
for _ = 1, 30 do if laPerla() then pegarle(uno, 100, laPerla()) M.avanzar(1 / 30) end end
revisar("Perla: si le pegas bastante se raja y él se desploma", laPerla() == nil and hubo("desplome", t0) ~= nil and abierto() and jefe():GetAttribute("Caza") == nil)
local van = #golpes
M.avanzar(3.5)
revisar("Perla: tirado 4 s, sin que nada más te pegue", abierto() and #golpes == van, lista())
descansa()
sitio(uno, 30, 0)
lanzar("furia", 2, true)
hasta(10)
revisar("Perla: si nadie le pega, descarga tres veces y vuelve a él", cuantos(uno, X.perla) >= 2 and cuantos(uno, X.perla) <= 3 and laPerla() == nil, lista())
descansa()

-- el espíritu del dragón
sitio(uno, 50, 0) sitio(dos, 34, 0) -- Ana donde se cruzan; Beto en el ojo de la trenza
sanos()
lanzar("furia", 7, true)
hasta(1.1)
revisar("Espíritu: avisa por dónde van a pasar", hubo("espiritu", t0) ~= nil and #golpes == 0, lista())
hasta(4.4)
-- la primera te avienta: a veces fuera de por donde pasa la segunda
revisar("Espíritu: cada trenza te pega cuando mucho una vez donde se cruzan", cuantos(uno, X.espiritu, 1.5, 2) == 1 and cuantos(uno, X.espiritu) <= 2, lista())
revisar("Espíritu: en el ojo de la trenza no te toca", cuantos(dos, X.espiritu) == 0, lista())
descansa()

-- la caída del cielo
sitio(uno, 30, 0) sitio(dos, 52, 9)
sanos()
lanzar("furia", 8, true)
hasta(1.4)
revisar("Caída: despega", jefe():GetAttribute("Vuela") == true and not leLlega(0, 0, 4))
local v4 = m.vida
pegarle(uno, 200)
M.avanzar(0.05)
revisar("Caída: en el aire no se le puede pegar", m.vida == v4)
hasta(3.1)
revisar("Caída: hasta que cae no pega", #golpes == 0, lista())
hasta(3.3)
revisar("Caída: cae a plomo donde te quedaste", cuantos(uno, X.caida, 3.05, 3.3) == 1 and jefe():GetAttribute("Vuela") == nil, lista())
hasta(4.6)
revisar("Caída: dos ondas para saltar", cuantos(dos, X.onda) == 2, lista())
revisar("Caída: se queda hundido casi 3 s, con la guardia abierta", abierto())
hasta(6.4)
revisar("Caída: y sale", not abierto())
descansa()

-- el vendaval
sitio(uno, 30, 0) sitio(dos, -24, 0)
sanos()
muros, vientos = {}, {}
lanzar("furia", 9, true)
hasta(1.15)
revisar("Vendaval: avisa antes de soltarlo", hubo("vendaval", t0) ~= nil and #golpes == 0, lista())
hasta(6)
revisar("Vendaval: cuatro filas de plumas con tres huecos, y viento", #muros == 4 and #muros[1].huecos == 3 and muros[1].plumas == true and #vientos == 1, `{#muros} filas, {#vientos} vientos`)
revisar("Vendaval: quieto te pegan las cuatro", cuantos(uno, X.pluma) == 4, lista())
revisar("Vendaval: el viento te aleja", plano(raiz(uno).Position - C).Magnitude > 36, seg(plano(raiz(uno).Position - C).Magnitude))
revisar("Vendaval: a su espalda no llega nada", cuantos(dos, X.pluma) == 0 and plano(raiz(dos).Position - en(-24, 0)).Magnitude < 2, lista())
descansa()
sitio(uno, 30, 0)
muros = {}
lanzar("furia", 9, true)
hasta(0.1)
local suyas = {} -- cruza por los huecos: se pone en el de cada fila cuando le toca
for i = 1, 4 do
	hasta((i - 1) * 0.8 + 0.15)
	local w = muros[i]
	local lado = v3(-w.dir.Z, 0, w.dir.X)
	table.insert(suyas, { t = (i - 1) * 0.8 + 1.2 + 18 / 40, p = w.pos + w.dir * 18 + lado * ((w.huecos[1][1] + w.huecos[1][2]) / 2) })
end
for _, x in suyas do
	hasta(x.t - 0.22)
	teletransportar(uno, x.p.X, x.p.Z)
	hasta(x.t + 0.2)
end
hasta(6)
revisar("Vendaval: por los huecos se pasa", cuantos(uno, X.pluma) <= 1, lista())
descansa()

sitio(uno, 30, 0) sitio(dos, -60, 0)
lanzar("furia", 6, true)
hasta(2.9)
revisar("Coletazo enfurecido: la cola va y regresa", cuantos(uno, X.cola) == 2, lista())
descansa()
sitio(uno, 30, 0) sitio(dos, 10, 0)
lanzar("furia", 5, true)
hasta(4.9)
revisar("Aliento enfurecido: barre dos veces", cuantos(uno, X.aliento) == 2 and cuantos(dos, X.aliento) == 0, lista())
descansa()
revisar("Ningún golpe suyo quita más de 42 % de la vida de alguien de su nivel", tope <= 0.42 * 335 and tope >= D, `{tope}`)

-- ===== Su final =====
servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e7, J.estado(uno).entidad, "Lanza") end)
M.avanzar(10)
local sobra = 0
for _, x in M.workspace.Efectos:GetDescendants() do
	if x:IsA("BasePart") and x.Transparency < 0.99 and plano(x.Position - C).Magnitude < 80 and x.Position.Y > -40 and x.Position.Y < 3000 then sobra += 1 end
end
revisar("Muerto no queda nada suyo: ni cuerpo, ni cristales, ni perla", M.workspace.Efectos:FindFirstChild("CuerpoJefeDragon") == nil and sobra == 0 and laPerla() == nil, `{sobra} piezas`)
local quejas = {}
for _, x in M.avisos do if string.find(tostring(x), "[jefe]", 1, true) then table.insert(quejas, tostring(x)) end end
revisar("Su guion no dejó quejas en la consola", #quejas == 0, quejas[1])
fin()
