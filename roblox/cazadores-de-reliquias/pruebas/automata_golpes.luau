-- El Autómata en Ruinas, golpe por golpe: que cada uno pegue cuando se ve pegar, que se esquive como se ve que se esquiva,
-- que las columnas tapen de verdad, que el torso gire sin las patas y que quede con la guardia abierta cuando se atora.
M.ponerModelos({ JefeAutomata = piezasDe("JefeAutomata") })
M.iniciar(FUENTES)
M.sinPrisa()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeAutomata
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 17, if i == 1 then { "Martillo|4", "Rayo|4" } else { "Lanza|4", "Hielo|4" }, 18, 1) end
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeAutomata" then m = x end end
-- Él mira hacia -X (por ahí llega el jugador): «frente» es hacia el elevador y «derecha», la suya (el lado del martillo).
local C = v3(2000, 0, -560)
local function P(frente, derecha) return C + v3(-frente, 0, -derecha) end
local DANO = Config.Enemigos.JefeAutomata.dano
Config.Enemigos.JefeAutomata.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
local function quieto() servidor(function() m.pos, m.mira, m.ocupado, m.listo = v3(C.X, m.pos.Y, C.Z), v3(-1, 0, 0), 0, 1e9 end) end
local function sitio(j, frente, derecha) robots[j].destino = nil local p = P(frente, derecha) teletransportar(j, p.X, p.Z) end
local function lejos(j) return plano(raiz(j).Position - C).Magnitude end
-- cada golpe que el servidor le da a alguien; los chorros de vapor de la sala (pegan justo su daño base) se cuentan aparte
local golpes, chorros, pega, mayor = {}, {}, Combate.golpear, 0
local FUERTE = DANO * 1.45 -- un golpe de lleno, no una onda
Combate.golpear = function(a, b, dano, golpe)
	if b.jugador and a == m.entidad then table.insert(if dano == DANO then chorros else golpes, { j = b.jugador, t = M.tiempo(), dano = dano }) mayor = math.max(mayor, dano) end
	return pega(a, b, dano, golpe)
end
local ondas, efecto = 0, Combate.efecto
Combate.efecto = function(tipo, pos, d)
	if tipo == "onda" then ondas += 1 end
	return efecto(tipo, pos, d)
end
local function cuantos(j, minimo) local n = 0 for _, g in golpes do if g.j == j and g.dano >= (minimo or 0) then n += 1 end end return n end
local function primero(j, minimo) for _, g in golpes do if g.j == j and g.dano >= (minimo or 0) then return g end end return nil end
local function sanos()
	for _, j in equipo do hum(j).Health = hum(j).MaxHealth J.estado(j).entidad.invulnerable = 0 end
	golpes, chorros = {}, {}
end
local function nadie() for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end end
-- Manso: por su cuenta no ataca (su plan queda en blanco), para lanzarle los ataques de uno en uno.
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
for lista, ataques in suyos do
	for i in ataques do Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end
end
-- Lanza uno de sus ataques contra `j` y devuelve cuándo empezó.
local function lanza(lista, i, j, furia)
	servidor(function() m.ocupado = 0 suyos[lista][i](m, J.posicion(j), M.tiempo(), furia or false) end)
	return M.tiempo()
end
local function hasta(t0, seg) local falta = t0 + seg - M.tiempo() if falta > 0 then M.avanzar(falta) end end
local function pieza(n)
	local c = cuerpoDe(uno, "JefeAutomata")
	local p = c and c:FindFirstChild(n, true)
	return if p and p:IsDescendantOf(M.workspace) and p.Position.Y > -100 then p else nil
end
local function abierto() return m.raiz:GetAttribute("Abierto") == true end
local function f1(x) return string.format("%.1f", x) end
local function frenteDe(n) local l = pieza(n).CFrame.LookVector return math.deg(math.atan2(-l.X, -l.Z)) end

-- ===== su cuerpo =====
servidor(function() m.vistos[uno], m.vistos[dos] = true, true end)
quieto() nadie() sitio(uno, 30, 4) sitio(dos, 30, -4)
M.avanzar(3.5)
local cuerpo = cuerpoDe(uno, "JefeAutomata")
revisar("Su modelo llega completo y con su martillo", cuerpo ~= nil and pieza("PunoD") ~= nil and pieza("Fogon") ~= nil)
revisar("Sin brazo izquierdo ni ojo rojo todavía", pieza("GarraPalma") == nil and pieza("OjoRojo") == nil and pieza("PlacaSuelta") ~= nil)
revisar("El eslabón de muestra y la cadena no se ven mientras el puño está en su lugar", pieza("Eslabon") == nil and pieza("Eslabon3") == nil)
local bajo, alto = 1e9, -1e9
for _, p in cuerpo:GetDescendants() do
	if p:IsA("BasePart") and p:IsDescendantOf(M.workspace) and p.Position.Y > -100 then bajo, alto = math.min(bajo, p.Position.Y - p.Size.Y / 2), math.max(alto, p.Position.Y) end
end
revisar("Mide lo que dice Config, con las patas en el piso", bajo > -0.6 and bajo < 1.5 and alto > 18 and alto < 26, `de {f1(bajo)} a {f1(alto)}`)
-- despierta, y gasta el rayo con el que estrena cada pelea
servidor(function() Plan.alerta(m, M.tiempo()) end)
M.avanzar(2.5)
local t0 = lanza("calma", 1, uno)
M.avanzar(0.3)
revisar("Lo primero que hace en cada pelea es el rayo del ojo, que se salta desde donde sea", m.raiz:GetAttribute("Puntopuno") == nil)
M.avanzar(4)

-- ===== el torso gira sobre el engrane de su cintura, y las patas llegan después =====
quieto() M.avanzar(1)
local antes, abajo = frenteDe("Torso"), frenteDe("Cadera")
sitio(uno, -6, 28) sitio(dos, -6, 28)
M.avanzar(1)
local giro, planta = math.abs((frenteDe("Torso") - antes + 180) % 360 - 180), math.abs((frenteDe("Cadera") - abajo + 180) % 360 - 180)
revisar("El torso voltea rápido, pero no de golpe: entre 50 y 95 grados en un segundo", giro > 50 and giro < 95, `{f1(giro)} grados`)
revisar("Las patas se quedan atrás", planta > 12 and planta < giro - 15, `{f1(planta)} grados`)
local pie = pieza("PieD").Position
M.avanzar(0.12)
local pie2 = pieza("PieI").Position
M.avanzar(0.1)
revisar("Al voltear da pasos: no patina con las dos patas a la vez", (pieza("PieD").Position - pie).Magnitude < 0.02 or (pieza("PieI").Position - pie2).Magnitude < 0.02)
sitio(uno, 30, 4) sitio(dos, 30, -4)
M.avanzar(4)

-- ===== puño de pistón =====
quieto() M.avanzar(0.5) sanos()
sitio(uno, 28, 6) sitio(dos, 28, -16)
M.avanzar(0.3)
t0 = lanza("calma", 1, uno)
M.avanzar(0.5)
revisar("El puño apunta 0.3 s y se fija", m.raiz:GetAttribute("Puntopuno") ~= nil)
hasta(t0, 0.95)
revisar("Antes del golpe no pega", cuantos(uno) == 0)
hasta(t0, 1.45)
local g = primero(uno)
revisar("El puño pega donde revienta, a los 1.1 s", g ~= nil and math.abs(g.t - t0 - 1.1) < 0.25 and cuantos(dos) == 0, g and f1(g.t - t0) or "no pegó")
revisar("Se queda clavado con la guardia abierta y la cadena tendida", abierto() and pieza("Eslabon3") ~= nil)
local clavado = pieza("PunoD").Position
revisar("El puño está clavado lejos de él, cerca del blanco", plano(clavado - P(28, 6)).Magnitude < 8, f1(plano(clavado - P(28, 6)).Magnitude))
hasta(t0, 2.2) -- ya pasó la onda de donde reventó
nadie() sanos() sitio(uno, 18, 8)
hasta(t0, 2.95)
revisar("Al recogerlo arrastra por la franja: pega poco", cuantos(uno) == 1 and primero(uno).dano < DANO * 0.7, cuantos(uno))
hasta(t0, 3.9)
revisar("Y el puño vuelve a su vástago: se cierra la guardia y la cadena desaparece", not abierto() and pieza("Eslabon3") == nil and plano(pieza("PunoD").Position - C).Magnitude < 22)
-- se esquiva saliendo de la franja
quieto() M.avanzar(0.6) sanos()
sitio(uno, 28, 6)
t0 = lanza("calma", 1, uno)
hasta(t0, 0.55)
sitio(uno, 28, -8)
hasta(t0, 3.2)
revisar("Quien sale del cuadro cuando ya se fijó no recibe el puñetazo", cuantos(uno, FUERTE) == 0, cuantos(uno, FUERTE))
revisar("Y donde revienta sale una onda por el piso, que se salta y pega poco", ondas >= 2 and cuantos(uno) <= 1 and (primero(uno) == nil or primero(uno).dano < DANO * 1.2), `{ondas} ondas`)

-- ===== engranes rodantes =====
quieto() M.avanzar(0.6) sanos()
sitio(uno, 30, 0) sitio(dos, 39, 22.5) -- Beto, detrás de una columna
M.avanzar(0.3)
t0 = lanza("calma", 2, uno)
hasta(t0, 0.85)
revisar("Los engranes no pegan mientras brotan", cuantos(uno) == 0)
hasta(t0, 0.9 + 22 / 28 + 0.4)
g = primero(uno)
revisar("El engrane de en medio pega cuando llega rodando", g ~= nil and math.abs(g.t - t0 - (0.9 + 22 / 28)) < 0.3, g and f1(g.t - t0) or "no pegó")
hasta(t0, 4)
revisar("Detrás de una columna no llegan: se rompen contra ella", cuantos(dos) == 0)
quieto() M.avanzar(0.3) sanos()
sitio(uno, 30, 0) sitio(dos, 30, 2)
M.avanzar(0.3)
t0 = lanza("calma", 2, uno)
hasta(t0, 0.6)
sitio(uno, 29, 7) sitio(dos, 29, -7) -- entre dos carriles
hasta(t0, 1.95)
revisar("Entre dos carriles no pega la primera tanda", cuantos(uno) == 0 and cuantos(dos) == 0, `{cuantos(uno)} {cuantos(dos)}`)
sitio(dos, 30, 0) -- Beto se pasa al carril que acaba de quedar libre; Ana se queda en el hueco
hasta(t0, 3.6)
revisar("La segunda sale por los huecos: hay que pasarse al carril que quedó libre", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} {cuantos(dos)}`)

-- ===== vapor =====
quieto() M.avanzar(0.3) sanos()
sitio(uno, 16, 2) sitio(dos, -12, 0) -- Beto, pegado a su espalda
M.avanzar(0.3)
t0 = lanza("calma", 3, uno)
hasta(t0, 0.9)
revisar("Mientras toma aire no quema", cuantos(uno) == 0)
hasta(t0, 1.35)
g = primero(uno)
revisar("El vapor avienta al segundo, por delante", g ~= nil and math.abs(g.t - t0 - 1) < 0.25, g and f1(g.t - t0) or "no pegó")
hasta(t0, 3.6)
revisar("Pegado a su espalda no llega", cuantos(dos) == 0)

-- ===== rayo del ojo =====
quieto() M.avanzar(0.3) sanos()
sitio(uno, 26, 0) sitio(dos, 39, 22.5)
M.avanzar(2.5) -- que se le pase el coraje de haber tenido a Beto pegado
quieto() M.avanzar(0.3)
t0 = lanza("calma", 5, uno)
hasta(t0, 1.05)
revisar("El ojo destella antes de barrer", cuantos(uno) == 0)
hasta(t0, 1.1 + 1.7 + 0.4)
revisar("El rayo barre el piso y alcanza a quien se queda parado", cuantos(uno) == 1 and math.abs(primero(uno).t - t0 - 1.95) < 0.5, `{cuantos(uno)}, a los {primero(uno) and f1(primero(uno).t - t0)} s`)
revisar("Una columna lo corta", cuantos(dos) == 0)
quieto() M.avanzar(1.5) sanos()
sitio(uno, 4.5, 2)
M.avanzar(0.3)
t0 = lanza("calma", 5, uno)
hasta(t0, 3.4)
revisar("Pegado a sus patas el rayo pasa por encima", cuantos(uno) == 0)

-- ===== azote: pegarse a él no es gratis =====
quieto() M.avanzar(0.5) sanos()
sitio(uno, 3, 11) sitio(dos, 30, -12)
M.avanzar(3)
t0 = lanza("calma", 1, uno)
hasta(t0, 0.6)
revisar("A quien se le queda pegado por el lado del martillo le toca el azote, con 0.75 s de aviso", cuantos(uno) == 0 and m.raiz:GetAttribute("Abierto") ~= true)
hasta(t0, 1.1)
g = primero(uno)
revisar("El azote pega de su lado derecho", g ~= nil and math.abs(g.t - t0 - 0.75) < 0.25 and cuantos(dos) == 0, g and f1(g.t - t0) or "no pegó")
M.avanzar(2)

-- ===== cambio de fase =====
quieto() nadie() M.avanzar(0.5)
sitio(uno, 30, 4) sitio(dos, 30, -4)
servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end)
M.avanzar(0.6)
revisar("Mientras se transforma nada le entra", m.entidad.invulnerable > M.tiempo() + 2 and m.raiz:GetAttribute("Fase") ~= 2)
M.avanzar(0.7)
revisar("La chatarra todavía viene volando: la garra no ha llegado", pieza("GarraPalma") == nil and m.raiz:GetAttribute("Fase") == 2, `fase {m.raiz:GetAttribute("Fase")}`)
M.avanzar(2.5)
revisar("Ya tiene su brazo de chatarra, el ojo rojo y perdió la placa", pieza("GarraPalma") ~= nil and pieza("ChatarraBrazo") ~= nil and pieza("OjoRojo") ~= nil and pieza("PlacaSuelta") == nil)
M.avanzar(1)

-- ===== imán =====
quieto() M.avanzar(0.3) sanos()
sitio(uno, 40, 0) sitio(dos, 39, 22.5)
M.avanzar(0.5)
local a1, a2 = lejos(uno), lejos(dos)
t0 = lanza("furia", 2, uno, true)
hasta(t0, 1.1)
revisar("Mientras alza la garra no jala", math.abs(lejos(uno) - a1) < 1.5, f1(lejos(uno) - a1))
hasta(t0, 3.2)
revisar("El imán jala hacia él a quien está a la vista", a1 - lejos(uno) > 8, `{f1(a1 - lejos(uno))} studs`)
revisar("Detrás de una columna no jala", math.abs(lejos(dos) - a2) < 2.5, f1(lejos(dos) - a2))
revisar("El jalón casi no lastima", hum(uno).Health > hum(uno).MaxHealth * 0.85)
nadie()
hasta(t0, 3.9)
revisar("Después del garrazo la garra se le atora: guardia abierta", abierto())
hasta(t0, 6.2)
revisar("Y la saca", not abierto())
-- el garrazo pega enfrente, hacia su izquierda
quieto() M.avanzar(0.3) sanos()
sitio(uno, 30, 0) sitio(dos, 30, 3)
t0 = lanza("furia", 2, uno, true)
hasta(t0, 2.9)
local der = v3(-m.mira.Z, 0, m.mira.X)
local zarpa, otro = plano(m.pos) + m.mira * 13 - der * 7, plano(m.pos) + m.mira * 13 + der * 9
teletransportar(uno, zarpa.X, zarpa.Z) teletransportar(dos, otro.X, otro.Z)
hasta(t0, 3.8)
revisar("El garrazo cae frente a él, del lado de la garra", cuantos(uno, FUERTE) == 1 and cuantos(dos, FUERTE) == 0, `{cuantos(uno, FUERTE)} {cuantos(dos, FUERTE)}`)
M.avanzar(3)
quieto() M.avanzar(0.3) sanos() nadie()
sitio(uno, 6, 15) sitio(dos, 36, -20)
t0 = lanza("furia", 2, uno, true)
hasta(t0, 3.8)
revisar("Con la garra en alto todavía voltea hacia ti: a quien se queda parado le cae encima", cuantos(uno, FUERTE) == 1, cuantos(uno, FUERTE))
sitio(uno, 36, 0) sitio(dos, 30, 14) -- lejos, para que se le pase el coraje de tenerlos pegados
M.avanzar(3.5)

-- ===== descarga =====
quieto() M.avanzar(0.3) sanos()
sitio(uno, 36, 0) sitio(dos, 30, 14)
M.avanzar(0.3)
t0 = lanza("furia", 4, uno, true)
hasta(t0, 1.1)
revisar("Mientras apunta no dispara", cuantos(uno) == 0)
hasta(t0, 1.5)
g = primero(uno)
revisar("La descarga pega a los 1.2 s por su rectángulo", g ~= nil and math.abs(g.t - t0 - 1.2) < 0.25 and cuantos(dos) == 0, g and f1(g.t - t0) or "no pegó")
nadie()
hasta(t0, 3.6)
revisar("Dispara tres veces, y cada una vuelve a apuntar", cuantos(uno, FUERTE) == 3, cuantos(uno, FUERTE))
M.avanzar(3)

-- ===== la sala también pelea =====
quieto() M.avanzar(0.3) sanos()
sitio(uno, 35, 7) sitio(dos, 35, -21)
M.avanzar(0.3)
t0 = lanza("furia", 3, uno, true)
hasta(t0, 1.35)
revisar("La losa donde estás se calienta y avisa antes de reventar", #chorros == 0)
sitio(dos, 21, -21) -- Beto se cambia de losa; Ana no
hasta(t0, 1.8)
revisar("Revienta un chorro de vapor bajo quien se queda, no bajo quien se cambia de losa", #chorros == 1 and chorros[1].j == uno, #chorros)
M.avanzar(3)

-- ===== dos puños seguidos =====
quieto() M.avanzar(0.3) sanos()
sitio(uno, 28, 6) sitio(dos, 20, -20)
M.avanzar(0.3)
t0 = lanza("furia", 1, uno, true)
hasta(t0, 1.5)
nadie()
revisar("Enojado, el primer puño no lo deja abierto", cuantos(uno, FUERTE) == 1 and not abierto())
hasta(t0, 4.1)
revisar("El segundo va contra el otro jugador, y ahí sí se queda clavado", cuantos(dos, FUERTE) == 1 and abierto(), `{cuantos(dos, FUERTE)}`)
M.avanzar(3)

revisar("Ningún golpe quita más de 42% de la vida de un jugador de su nivel", mayor <= 196 * 0.42, `el mayor, {f1(mayor)} de 196`)

-- ===== muerte =====
nadie()
servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end)
M.avanzar(2)
revisar("Al caer se le desarma el brazo de chatarra", pieza("GarraPalma") == nil and pieza("Torso") ~= nil)
M.avanzar(6)
revisar("Y al final no queda nada suyo en la pantalla", cuerpoDe(uno, "JefeAutomata") == nil or pieza("Torso") == nil)
local quejas = 0
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then quejas += 1 end end
revisar("Su guion no dejó quejas en la consola", quejas == 0, quejas)
fin()
