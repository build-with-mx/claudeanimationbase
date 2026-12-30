-- El Leviatán del Abismo, golpe por golpe: cada uno pega cuando se ve, a quien se ve, y se esquiva como dice.
M.ponerModelos({ JefeLeviatan = piezasDe("JefeLeviatan") })
local X = {} -- cuánto pega cada cosa, como está escrito en su guion
do
	local guion = fuente("ServerScriptService/Juego/Jefes/JefeLeviatan")
	for k, v in string.gmatch(string.match(guion.fuente, "local D = (%b{})"), "(%w+) = ([%d%.]+)") do X[k] = tonumber(v) end
	local n
	guion.fuente, n = string.gsub(guion.fuente, "EMPUJA, HIERVE, GEISER = %d+", "EMPUJA, HIERVE, GEISER = 1e9") -- los géiseres se prueban aparte (leviatan)
	assert(n == 1, "no encontré los géiseres")
end
M.iniciar(FUENTES)
M.sinPrisa()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeLeviatan
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 30, if i == 1 then { "Martillo|5", "Rayo|5" } else { "Lanza|5", "Hielo|5" }, 26, 1) end
local info = Config.Enemigos.JefeLeviatan
local C = v3(BASES.JefeLeviatan.X, 0, BASES.JefeLeviatan.Z)
info.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
-- `a`: cuánto al frente de él (hacia la entrada); `l`: cuánto a un lado
local function en(a, l) return v3(C.X - a, 0, C.Z + l) end
local function sitio(j, a, l) local p = en(a, l) robots[j].destino = nil teletransportar(j, p.X, p.Z) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeLeviatan") end
local function seg(x) return string.format("%.2f", x) end

-- ===== despierta =====
local gestos, muros, corrientes, efecto = {}, {}, {}, Combate.efecto
Combate.efecto = function(tipo, cerca, d)
	if tipo == "gesto" and d and d.gesto then table.insert(gestos, { g = d.gesto, t = M.tiempo(), d = d }) end
	if tipo == "muro" then table.insert(muros, d) end
	if tipo == "corriente" then table.insert(corrientes, d) end
	return efecto(tipo, cerca, d)
end
local function hubo(g, desde) for _, x in gestos do if x.g == g and x.t >= (desde or 0) then return x end end return nil end
local function otro(desde) for _, x in gestos do if x.g ~= "alerta" and x.t >= desde then return x end end return nil end
local llega = M.tiempo()
revisar("Sin nadie en su sala está bajo el agua", jefe():GetAttribute("Despierto") ~= true)
sitio(uno, 50, 0) sitio(dos, 50, 6)
M.avanzar(2.5) -- primero se cierra su cortina
revisar("Al entrar alguien, sale", hubo("alerta") ~= nil and jefe():GetAttribute("Despierto") == true)
M.avanzar(1.1)
revisar("Recién llegado no te ataca: primero termina de salir", otro(llega) == nil, otro(llega) and otro(llega).g)
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeLeviatan" then m = x end end
local function quieto() -- en el centro, mirando a la entrada, sin atacar hasta que se le pida
	m.pos, m.mira, m.ocupado, m.listo = v3(C.X, m.pos.Y, C.Z), v3(-1, 0, 0), 0, 1e9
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
local function primero(j, veces) for _, g in golpes do if g.j == j and math.abs(g.dano - D * veces) < 0.5 then return g.t end end return -1 end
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
local function hasta(t) M.avanzar(math.max(0, t0 + t - M.tiempo())) end
local function arriba(j, si) raiz(j).CFrame = raiz(j).CFrame + v3(0, if si then 5 else -5, 0) end -- como a media altura de un salto
local function abierto() return jefe():GetAttribute("Abierto") == true end
local function aguanta() for _, j in equipo do hum(j).Health = hum(j).MaxHealth end end
local function descansa()
	for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end
	M.avanzar(8)
	sanos()
end
local function cabeza() return jefe():GetAttribute("Cabeza") end
local function pegarle(j, cuanto) servidor(function() Combate.golpear(J.estado(j).entidad, m.entidad, cuanto, { familia = "Lanza", rareza = 1, fuerza = 1 }) end) end
-- ¿le llega a él un golpe de `radio` dado en ese lugar?
local function leLlega(a, l, radio) local b = Combate.enCirculo(J.estado(uno).entidad, en(a, l) + v3(0, 3, 0), radio) for _, x in b do if x == m.entidad then return true end end return false end

local function lista() -- todos los golpes, para cuando algo sale mal
	local x = {}
	for _, g in golpes do table.insert(x, `{if g.j == uno then "Ana" else "Beto"} ×{seg(g.dano / D)} a los {seg(g.t)}`) end
	return table.concat(x, ", ")
end
-- ===== Mordida ===== : te sigue 0.65 s, se fija y cae la cabeza; onda alrededor; se queda clavada
sitio(uno, 30, 0) sitio(dos, 30, 12)
sanos()
lanzar("calma", 1)
hasta(1)
revisar("Mordida: hasta que cae no pega", #golpes == 0, #golpes)
hasta(2)
revisar("Mordida: muerde a quien se quedó, al acabar el aviso", cuantos(uno, X.mordida, 1.05, 1.25) == 1, seg(primero(uno, X.mordida)))
revisar("Mordida: a un lado sólo te llega la onda, si no la saltas", cuantos(dos, X.mordida) == 0 and cuantos(dos, X.onda, 1.5, 1.8) == 1, seg(primero(dos, X.onda)))
revisar("Mordida: la cabeza queda clavada ahí, con la guardia abierta", abierto() and cabeza() ~= nil and plano(cabeza() - en(30, 0)).Magnitude < 2)
revisar("Mordida: se le puede pegar en la cabeza y en el cuello, no sólo en la base", leLlega(30, 0, 4) and leLlega(18, 3, 4) and not leLlega(30, 18, 4) and not leLlega(-14, 0, 4))
local antesV = m.vida
pegarle(uno, 100)
M.avanzar(0.1)
revisar("Mordida: y le duele vez y media", antesV - m.vida > 100, math.floor(antesV - m.vida))
hasta(3.6)
revisar("Mordida: luego la levanta", not abierto() and cabeza() == nil and not leLlega(30, 0, 4))
descansa()
sitio(uno, 30, 0) sitio(dos, -60, 0)
lanzar("calma", 1)
hasta(0.75)
sitio(uno, 30, 10)
hasta(1.05) -- brinca cuando va a caer
arriba(uno, true)
hasta(2)
arriba(uno, false)
revisar("Mordida: se esquiva saliendo del cuadro cuando se fija y saltando la onda", #golpes == 0, lista())
descansa()

-- ===== Coletazo ===== : medio círculo a ras del piso
sitio(uno, 30, 0) sitio(dos, 24, 8)
sanos()
lanzar("calma", 2)
hasta(0.95)
revisar("Coletazo: avisa 1 s", hubo("coletazo", t0) ~= nil and #golpes == 0, #golpes)
arriba(dos, true)
hasta(1.7)
arriba(dos, false)
revisar("Coletazo: le pega una vez a quien se queda, cuando la cola pasa por ahí", cuantos(uno, X.cola, 1, 1.6) == 1 and cuantos(uno, X.cola) == 1, seg(primero(uno, X.cola)))
revisar("Coletazo: se salta", cuantos(dos, X.cola) == 0, cuantos(dos, X.cola))
descansa()
sitio(uno, 5, 0) sitio(dos, -20, 0)
lanzar("calma", 2)
hasta(2)
revisar("Coletazo: pegado a él, o a su espalda, no llega", cuantos(uno, X.cola) == 0 and cuantos(dos, X.cola) == 0)
descansa()

-- ===== Chorro ===== : una franja que se fija; recorre de adentro hacia fuera; deja agua hirviendo; lo para una columna
sitio(uno, 30, 0) sitio(dos, 30, 9)
sanos()
lanzar("calma", 3)
hasta(1.5)
revisar("Chorro: antes de que llegue no pega", #golpes == 0, #golpes)
hasta(1.95)
revisar("Chorro: te alcanza cuando su frente pasa por ti", cuantos(uno, X.chorro, 1.65, 1.95) == 1, seg(primero(uno, X.chorro)))
revisar("Chorro: a un lado de la franja no", cuantos(dos, X.chorro) == 0 and cuantos(dos, X.hierve) == 0)
hasta(4.4)
revisar("Chorro: el agua que deja quema a quien no se quita", cuantos(uno, X.hierve) >= 2 and cuantos(uno, X.hierve) <= 6, cuantos(uno, X.hierve))
hasta(7)
sanos()
M.avanzar(1)
revisar("Chorro: y luego se enfría", #golpes == 0, #golpes)
descansa()
local col = 47 + 11 -- detrás de la columna que está a 30 grados
sitio(uno, -40, -30) sitio(dos, col * math.cos(math.rad(30)), col * math.sin(math.rad(30)))
lanzar("calma", 3, false, dos)
hasta(4)
revisar("Chorro: detrás de una columna no te toca", #golpes == 0, #golpes)
descansa()

-- ===== Marejada ===== : una ola alta que cruza todo, con dos huecos; y una bajita de lado
sitio(uno, 30, 0) sitio(dos, 30, 30)
sanos()
muros = {}
lanzar("calma", 4)
hasta(1.7)
local alta, baja = muros[1], muros[2]
revisar("Marejada: dos olas; la primera alta y con dos huecos de 9, la segunda baja y entera", #muros == 2 and alta.alto >= 8 and #alta.huecos == 2 and math.abs(alta.huecos[1][2] - alta.huecos[1][1] - 9) < 0.01 and baja.alto < 3 and #baja.huecos == 0, #muros)
revisar("Marejada: cruzan de lado a lado, una atravesada a la otra", math.abs(alta.dir:Dot(baja.dir)) < 0.01 and alta.recorre > 140 and alta.mar == true)
local lado, hueco = v3(-alta.dir.Z, 0, alta.dir.X), alta.huecos[1]
local por = alta.pos + alta.dir * 102 + lado * ((hueco[1] + hueco[2]) / 2)
teletransportar(dos, por.X, por.Z) robots[dos].destino = nil
local llegaBaja = 1.5 + 1.3 + (raiz(dos).Position - baja.pos):Dot(baja.dir) / 25 -- cuándo le toca a Beto la bajita: la salta
local salto = { { llegaBaja - 0.2, true }, { llegaBaja + 0.25, false }, { 5.1 }, { 5.55 } }
table.sort(salto, function(a, b) return a[1] < b[1] end)
for _, paso in salto do
	hasta(paso[1])
	if paso[2] ~= nil then arriba(dos, paso[2])
	elseif paso[1] == 5.1 then revisar("Marejada: la ves venir: no pega hasta que llega", #golpes == 0, lista()) end
end
revisar("Marejada: la alta le pega a quien está fuera de los huecos", cuantos(uno, X.ola, 5.2, 5.5) == 1, lista())
revisar("Marejada: por el hueco se pasa", cuantos(dos, X.ola) == 0, lista())
descansa()
local tras = 47 + 9 -- la primera viene de detrás de él: a la sombra de la columna de 30 grados
sitio(uno, 40.7 + 9, 23.5) sitio(dos, 30, 0)
muros = {}
lanzar("calma", 4, false, dos)
hasta(3.2)
arriba(dos, true) -- la baja de lado se salta; la alta no
hasta(5.9)
revisar("Marejada: detrás de una columna la alta no te toca", cuantos(uno, X.ola, 5.8, 6.4) == 0 and cuantos(dos, X.ola, 5.2, 5.6) == 1, `Ana {cuantos(uno, X.ola)}, Beto a los {seg(primero(dos, X.ola))}`)
arriba(dos, false)
descansa()

-- ===== Zambullida ===== : se hunde, la aleta persigue, sale mordiendo desde el piso y cae tendido
sitio(uno, 30, 0) sitio(dos, 6, 4)
sanos()
lanzar("calma", 6)
hasta(1.1)
revisar("Zambullida: el chapuzón empuja a quien está pegado", cuantos(dos, X.chapuzon, 0.85, 1.05) == 1, seg(primero(dos, X.chapuzon)))
revisar("Zambullida: se hunde", jefe():GetAttribute("Hundido") == true)
sitio(dos, -60, 10)
hasta(4.2)
revisar("Zambullida: la aleta te alcanza si te quedas parado", cuantos(uno, X.aleta) >= 1 and cuantos(uno, X.aleta) <= 4 and primero(uno, X.aleta) > 1.8, `{cuantos(uno, X.aleta)} veces, la primera a los {seg(primero(uno, X.aleta))}`)
local v1 = m.vida
revisar("Zambullida: mientras nada se le puede pegar", m.entidad.invulnerable < M.tiempo())
aguanta()
hasta(5.2)
pegarle(uno, 100)
M.avanzar(0.1)
revisar("Zambullida: cuando va a saltar ya no", m.vida == v1)
hasta(5.6)
revisar("Zambullida: sale mordiendo bajo quien no se quitó", cuantos(uno, X.salto, 5.3, 5.55) == 1, seg(primero(uno, X.salto)))
revisar("Zambullida: ya está afuera", jefe():GetAttribute("Hundido") == nil)
hasta(6.6)
revisar("Zambullida: y cae tendido, con la guardia abierta", abierto() and cabeza() ~= nil and plano(cabeza() - m.pos).Magnitude > 10)
hasta(9)
revisar("Zambullida: luego se levanta", not abierto() and cabeza() == nil)
descansa()
sitio(uno, 40, 0) sitio(dos, -60, 10)
lanzar("calma", 6)
for i = 1, 40 do -- corriendo en círculo, sin parar y saltando cuando se acerca
	hasta(0.9 + i * 0.1)
	local p = raiz(uno).Position
	local cerca = plano(p - m.pos).Magnitude < 9
	sitio(uno, 40 * math.cos(i * 0.05), 40 * math.sin(i * 0.05))
	if cerca then raiz(uno).CFrame += v3(0, 5, 0) end
end
revisar("Zambullida: moviéndote y saltando la aleta no te toca", cuantos(uno, X.aleta) == 0, cuantos(uno, X.aleta))
descansa()

-- ===== Cambio de fase =====
sitio(uno, 30, 0) sitio(dos, 40.7, 23.5 + 0) -- Beto junto a una de las columnas que van a romper
quieto()
sitio(dos, 40.7 - 9.5, 23.5)
sanos()
servidor(function()
	m.vida = m.vidaMax * 0.5
	t0 = M.tiempo()
	m.fase = 2
	Plan.cambio(m, M.tiempo())
	m.listo = 1e9
end)
hasta(0.8)
local v2 = m.vida
pegarle(uno, 300)
M.avanzar(0.1)
revisar("Mientras se transforma no le entra nada", m.vida == v2)
revisar("Todavía no cambia de cara", jefe():GetAttribute("Fase") ~= 2)
hasta(1.5)
revisar("Se le cae el bronce: cambia de cara", jefe():GetAttribute("Fase") == 2)
hasta(3.2)
local lugares = 0
for i = 1, 4 do if jefe():GetAttribute("Tentaculo" .. i) ~= nil then lugares += 1 end end
revisar("Dice dónde sale cada tentáculo: donde estaban cuatro columnas", lugares == 4 and math.abs(plano(jefe():GetAttribute("Tentaculo1") - C).Magnitude - 47) < 1, lugares)
hasta(3.9)
revisar("Ningún golpe del cambio llega sin aviso ni dos veces", cuantos(dos, X.brota) <= 2, cuantos(dos, X.brota))
M.avanzar(1)
sanos()

-- ===== Los tentáculos, por su cuenta =====
quieto()
sitio(uno, 30, 12) sitio(dos, -60, 0) -- Ana cerca del de 30 grados
t0 = M.tiempo()
golpes = {}
M.avanzar(6)
revisar("El tentáculo de junto azota a quien se le acerca, avisando", hubo("tentaculo", t0) ~= nil and cuantos(uno, X.suelto) >= 1 and cuantos(uno, X.suelto) <= 4, cuantos(uno, X.suelto))
servidor(function() m.entidad.abierto = M.tiempo() + 5 end)
M.avanzar(1.3)
local g1 = #gestos
M.avanzar(3)
revisar("Con la guardia abierta no molestan", #gestos == g1, #gestos - g1)
sitio(uno, 4, 0) sitio(dos, -4, 0) -- en medio no llegan
M.avanzar(4)
sanos()
M.avanzar(4)
revisar("En medio de la sala no te alcanzan", #golpes == 0, #golpes)

-- ===== Enfurecido =====
sitio(uno, 6, 26) sitio(dos, -6, -26)
sanos()
lanzar("furia", 1, true)
hasta(3.2)
revisar("Mordida doble: la segunda va a donde estés entonces", cuantos(uno, X.mordida) == 2, cuantos(uno, X.mordida))
revisar("Mordida doble: sólo en la segunda se queda clavado", abierto() and cabeza() ~= nil)
descansa()

sitio(uno, 20, 0) sitio(dos, 14, 0)
sanos()
lanzar("furia", 2, true)
hasta(0.9)
revisar("Azote: avisa antes de pegar", hubo("azote", t0) ~= nil and cuantos(uno, X.azote) + cuantos(dos, X.azote) == 0)
hasta(2)
revisar("Azote: quieto en el cruce, te pega un tentáculo por línea (dos), no los cuatro", cuantos(uno, X.azote) == 2, cuantos(uno, X.azote))
descansa()

sitio(uno, 30, 0) sitio(dos, 30, 12)
sanos()
lanzar("furia", 3, true)
hasta(2.4)
aguanta()
hasta(5.2)
revisar("Chorro enfurecido: además barre hacia donde estés", cuantos(uno, X.chorro, 1.6, 2) == 1 and cuantos(uno, X.chorro) + cuantos(dos, X.chorro) >= 2, `Ana {cuantos(uno, X.chorro)}, Beto {cuantos(dos, X.chorro)} a los {seg(primero(dos, X.chorro))}`)
descansa()

sitio(uno, 24, 8) sitio(dos, 24, 24)
sanos()
lanzar("furia", 4, true)
hasta(3.3)
local a, b = cuantos(uno, X.espinas), cuantos(dos, X.espinas)
revisar("Rugido: el tablero truena tres veces, una casilla sí y otra no: quieto te tocan una o dos", (a == 1 and b == 2) or (a == 2 and b == 1), `Ana {a}, Beto {b}`)
descansa()

sitio(uno, 26, 0) sitio(dos, 60, 0)
sanos()
corrientes = {}
lanzar("furia", 8, true)
hasta(1.15)
revisar("Remolino: avisa 1.2 s", hubo("remolino", t0) ~= nil and #corrientes == 0 and #golpes == 0, #golpes)
hasta(2.6)
local jalado = plano(raiz(uno).Position - C).Magnitude
revisar("Remolino: jala hacia el centro a quien se queda parado", jalado < 20 and jalado > 6, `a {math.floor(jalado)} del centro`)
revisar("Remolino: lejos no jala", plano(raiz(dos).Position - en(60, 0)).Magnitude < 1.5)
aguanta()
hasta(5)
revisar("Remolino: el fondo quema", cuantos(uno, X.fondo) >= 1, cuantos(uno, X.fondo))
hasta(5.2)
revisar("Remolino: y al final muerde ahí", cuantos(uno, X.trago, 4.5, 4.8) == 1, seg(primero(uno, X.trago)))
revisar("Remolino: se queda clavado en medio, su descanso más largo", abierto() and plano(cabeza() - C).Magnitude < 1)
hasta(7.2)
revisar("…casi 3 s", abierto())
hasta(7.9)
revisar("Y se recupera", not abierto())
sanos()
revisar("Ningún golpe suyo quita más de 42 % de la vida de alguien de su nivel", tope <= 0.42 * 300 and tope >= D, `{tope}`)

-- ===== Su cuerpo ===== : lo que se ve en el aparato de quien pelea coincide con lo que el servidor dice que pasa.
local function cuerpo() return M.workspace.Efectos:FindFirstChild("CuerpoJefeLeviatan") end
local function vistas(patron) -- las piezas suyas con ese nombre que se ven
	local lista = {}
	local c = cuerpo()
	for _, p in if c then c:GetDescendants() else {} do
		if p:IsA("BasePart") and string.find(p.Name, patron) and p.Transparency < 0.99 then table.insert(lista, p) end
	end
	return lista
end
local function masAlta(patron) local y = -1e9 for _, p in vistas(patron) do y = math.max(y, p.Position.Y) end return y end
local function masCerca(patron, a) local d = 1e9 for _, p in vistas(patron) do d = math.min(d, plano(p.Position - a).Magnitude) end return d end
descansa()
revisar("Su cuerpo se dibuja", cuerpo() ~= nil and #vistas("^Cuello") > 0)
revisar("Enfurecido ya no trae bronce, y sí espinas, la boca en cuatro y tentáculos", #vistas("^Mascara") + #vistas("^Peto") + #vistas("^Collar") + #vistas("^Silla") == 0
	and #vistas("^Espina") > 0 and #vistas("^Furia") > 0 and #vistas("^Tentaculo") > 0, `{#vistas("^Mascara")} {#vistas("^Espina")} {#vistas("^Furia")} {#vistas("^Tentaculo")}`)
sitio(uno, 26, 0) sitio(dos, 60, 30)
sanos()
lanzar("calma", 1)
hasta(1.9)
local donde = cabeza()
revisar("Clavado: la boca está donde el servidor dice que está su cabeza (a 3 o menos)", donde ~= nil and masCerca("^Hocico", donde) <= 3, donde and seg(masCerca("^Hocico", donde)))
revisar("Clavado: el cuello queda tendido, a la altura de una espada (menos de 9)", masAlta("^Cuello%d$") < 9 and masAlta("^Cuello%d$") > 1, seg(masAlta("^Cuello%d$")))
revisar("Clavado: y la cabeza también", masAlta("^Craneo$") < 12, seg(masAlta("^Craneo$")))
descansa()

sitio(uno, 40, 0)
sanos()
lanzar("calma", 6)
hasta(2.6)
revisar("Hundido: no se ve el cuello ni la cabeza", jefe():GetAttribute("Hundido") == true and masAlta("^Cuello") < 0.5 and masAlta("^Craneo") < 0.5 and masAlta("^Hocico") < 0.5, `{seg(masAlta("^Cuello"))} {seg(masAlta("^Craneo"))}`)
revisar("Hundido: tampoco los arcos del lomo", masAlta("^Arco") < 0.5, seg(masAlta("^Arco")))
local raizAleta = plano(jefe().Position)
revisar("Hundido: la aleta asoma, y va sobre donde él está", masAlta("^ColaAleta") > 2 and masCerca("^ColaAleta", raizAleta) < 7, `alto {seg(masAlta("^ColaAleta"))}, a {seg(masCerca("^ColaAleta", raizAleta))}`)
hasta(3.6)
raizAleta = plano(jefe().Position)
revisar("…y lo sigue", masAlta("^ColaAleta") > 2 and masCerca("^ColaAleta", raizAleta) < 7, `alto {seg(masAlta("^ColaAleta"))}, a {seg(masCerca("^ColaAleta", raizAleta))}`)
descansa()

sitio(uno, 30, 6) sitio(dos, 30, 8)
sanos()
local n0 = #gestos
lanzar("furia", 2, true)
hasta(0.95 + 0.66 + 0.05) -- los cuatro ya cayeron y todavía no los llaman a la segunda cruz
local bien, total, peor = 0, 0, ""
local ultimo = {} -- la última orden que recibió cada uno
for i = n0 + 1, #gestos do
	local x = gestos[i]
	if x.g == "tentaculo" and x.d.desde and x.t >= t0 then ultimo[x.d.i] = x.d end
end
for _, d in ultimo do
	do
		total += 1
		local punta, lejos = nil, -1
		for _, p in vistas(`^Tentaculo{d.i}`) do
			local a = (plano(p.Position) - plano(d.desde)):Dot(d.dir)
			if a > lejos then punta, lejos = p, a end
		end
		local q = if punta then plano(punta.Position) - plano(d.desde) else nil
		local lado = if q then (q - d.dir * q:Dot(d.dir)).Magnitude else 99
		if punta and lejos > 12 and lejos < d.largo + 4 and lado < 4 and punta.Position.Y < 7 then bien += 1 else peor = `el {d.i}: llega a {seg(lejos)}, de lado {seg(lado)}, alto {punta and seg(punta.Position.Y)}` end
	end
end
revisar("Azote: cada tentáculo cae tendido sobre su franja", total == 4 and bien == 4, `{bien} de {total}; {peor}`)
descansa()

servidor(function() m.raiz:SetAttribute("Fase", 1) end) -- como al volver a empezar la pelea
M.avanzar(1.5)
revisar("En calma no se le ven espinas, ni la boca de furia, ni tentáculos; y trae su bronce", #vistas("^Espina") + #vistas("^Furia") + #vistas("^Tentaculo") == 0 and #vistas("^Mascara") > 0 and #vistas("^Collar") > 0,
	`{#vistas("^Espina")} {#vistas("^Furia")} {#vistas("^Tentaculo")} {#vistas("^Mascara")}`)
servidor(function() m.raiz:SetAttribute("Fase", 2) end)
M.avanzar(1.5)
revisar("…y enfurecido otra vez, al revés", #vistas("^Mascara") == 0 and #vistas("^Espina") > 0 and #vistas("^Tentaculo") > 0)

-- ===== Su final =====
servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e7, J.estado(uno).entidad, "Lanza") end)
M.avanzar(10)
local sobra = 0
for _, p in M.workspace.Efectos:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 0.99 and plano(p.Position - C).Magnitude < 80 and p.Position.Y > -40 then sobra += 1 end
end
revisar("Muerto no queda nada suyo: ni cuerpo, ni agua, ni sombra", cuerpo() == nil and sobra == 0, `{sobra} piezas`)
local quejas = {}
for _, x in M.avisos do if string.find(tostring(x), "[jefe]", 1, true) then table.insert(quejas, tostring(x)) end end
revisar("Su guion no dejó quejas en la consola", #quejas == 0, quejas[1])
fin()
