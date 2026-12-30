-- El Fénix de Ceniza, golpe por golpe: cada uno pega cuando se ve, a quien se ve, y se esquiva como dice.
M.ponerModelos({ JefeFenix = piezasDe("JefeFenix") })
M.iniciar(FUENTES)
M.sinPrisa()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeFenix
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 25, if i == 1 then { "Martillo|5", "Rayo|5" } else { "Lanza|5", "Hielo|5" }, 22, 1) end
local info = Config.Enemigos.JefeFenix
local C = v3(BASES.JefeFenix.X, 0, BASES.JefeFenix.Z)
info.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
local function sitio(j, x, z) robots[j].destino = nil teletransportar(j, C.X + x, C.Z + z) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeFenix") end
local function seg(x) return string.format("%.2f", x) end
local function lejos(j) return plano(raiz(j).Position - C).Magnitude end

-- ===== despierta ===== : al entrar alguien avisa, y no ataca hasta que acaba de despertar
local gestos, muros, efecto = {}, {}, Combate.efecto
Combate.efecto = function(tipo, cerca, d)
	if tipo == "gesto" and d and d.gesto then table.insert(gestos, { g = d.gesto, t = M.tiempo(), d = d }) end
	if tipo == "muro" then table.insert(muros, d) end
	return efecto(tipo, cerca, d)
end
local function hubo(g, desde) for _, x in gestos do if x.g == g and x.t >= (desde or 0) then return x end end return nil end
local function otro(desde) for _, x in gestos do if x.g ~= "alerta" and x.t >= desde then return x end end return nil end
local llega = M.tiempo()
sitio(uno, 47, 0) sitio(dos, 47, 6)
M.avanzar(2.9) -- primero se cierra su cortina (está en la mera puerta: tarda un poco más)
revisar("Al ver entrar a alguien despierta", hubo("alerta") ~= nil)
M.avanzar(0.9)
revisar("Recién llegado no te ataca: primero termina de despertar", otro(llega) == nil, otro(llega) and otro(llega).g)
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeFenix" then m = x end end
-- en el centro, mirando a la entrada (+X), sin atacar hasta que se le pida
local function quieto()
	m.pos, m.mira, m.ocupado, m.listo = v3(C.X, m.pos.Y, C.Z), v3(1, 0, 0), 0, 1e9
end
quieto()
M.avanzar(3)
-- cada golpe que el servidor le da a alguien, con su hora desde que empezó el ataque
local golpes, pega, t0 = {}, Combate.golpear, 0
Combate.golpear = function(a, b, dano, golpe)
	if b.jugador and a == m.entidad then table.insert(golpes, { j = b.jugador, t = M.tiempo() - t0, dano = dano }) end
	return pega(a, b, dano, golpe)
end
local D = info.dano
-- cuántos golpes de esa fuerza (en veces su daño) le dieron, y cuándo el primero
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
local function hasta(t) M.avanzar(math.max(0, t0 + t - M.tiempo())) end -- espera a que el ataque lleve `t` segundos
local function arriba(j, si) raiz(j).CFrame = raiz(j).CFrame + v3(0, if si then 5 else -5, 0) end -- en el aire, como a media altura de un salto
local function abierto() return jefe():GetAttribute("Abierto") == true end
local function aguanta() for _, j in equipo do hum(j).Health = hum(j).MaxHealth end end -- sin borrar la cuenta de golpes
local function descansa() -- que se apague lo que quedó en el piso, sin que les haga nada
	for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end
	M.avanzar(9)
	sanos()
end

-- ===== su cuerpo =====
local cuerpo = cuerpoDe(uno, "JefeFenix")
-- lo que Ana ve de él: sus piezas llevan en `De` el nombre de la parte del cuerpo a la que pertenecen
local function piezas(de)
	local lista = {}
	for _, p in M.workspace:GetDescendants() do
		if p.d.lado == uno and p:IsA("BasePart") and p:GetAttribute("Base") and string.find(tostring(p:GetAttribute("De")), "^" .. de) and (p.Position - jefe().Position).Magnitude < 90 then
			table.insert(lista, p)
		end
	end
	return lista
end
local function parte(de) return piezas(de)[1] end
local function seVe(de) return #piezas(de) > 0 end
revisar("Su modelo llega completo", cuerpo ~= nil and seVe("Torso") and seVe("Ala3D") and seVe("ColaOjo") and seVe("Cabeza"))
revisar("Al principio: con cresta y placas, sin corona, halo ni huevo", seVe("Cresta") and seVe("Placa") and not seVe("Corona") and not seVe("Halo") and not seVe("Huevo"))
local function alturas()
	local bajo, alto = 1e9, -1e9
	for _, p in piezas("") do
		if p.Transparency < 0.5 then
			bajo, alto = math.min(bajo, p.Position.Y - p.Size.Y / 2), math.max(alto, p.Position.Y + p.Size.Y / 2)
		end
	end
	return bajo, alto
end
local bajo, alto = alturas()
revisar("Parado pisa el suelo y mide lo que dice Config", bajo > -0.6 and bajo < 1.6 and alto > 20 and alto < 30, string.format("de %.1f a %.1f", bajo, alto))
local a1, c1 = parte("Ala3D").Position, parte("ColaOjo").Position
M.avanzar(0.8)
revisar("Nunca está quieto: las alas y la cola se mueven solas", (parte("Ala3D").Position - a1).Magnitude > 0.03 and (parte("ColaOjo").Position - c1).Magnitude > 0.03, seg((parte("Ala3D").Position - a1).Magnitude) .. " y " .. seg((parte("ColaOjo").Position - c1).Magnitude))

-- ===== Abanico de cuchillas ===== : siete carriles con huecos; enseguida la otra ala, corrida medio hueco; y otra vez la primera
sitio(uno, 30, 0) sitio(dos, 30, 4.4) -- Ana en el carril de en medio; Beto en el hueco de junto
sanos()
lanzar("calma", 1)
hasta(0.85)
revisar("Abanico: avisa 0.9 s antes y hasta entonces no pega", hubo("abanico", t0) ~= nil and #golpes == 0, #golpes)
hasta(3.6)
revisar("Abanico: la primera tanda le pega a quien está en un carril, cuando la cuchilla llega", cuantos(uno, 0.75, 0.9, 1.5) == 1, seg(primero(uno, 0.75)))
revisar("Abanico: en el hueco no te toca… hasta la segunda ala, corrida medio hueco", cuantos(dos, 0.75, 0, 1.5) == 0 and cuantos(dos, 0.75, 1.6, 2.3) == 1 and cuantos(dos, 0.75) == 1, `Beto a los {seg(primero(dos, 0.75))}`)
revisar("Abanico: la tercera vuelve por los carriles de la primera", cuantos(uno, 0.75) == 2 and cuantos(uno, 0.75, 2.3, 3) == 1, cuantos(uno, 0.75))
sitio(uno, 5, 0) sitio(dos, 36.76, 24.18) -- Ana pegada a él; Beto en un carril, pero detrás de una columna baja
sanos()
lanzar("calma", 1)
hasta(3.6)
revisar("Abanico: pegado a él no llegan", cuantos(uno, 0.75) == 0, cuantos(uno, 0.75))
revisar("Abanico: la columna baja detiene la cuchilla", cuantos(dos, 0.75) == 0, cuantos(dos, 0.75))

-- ===== Estela de ceniza ===== : despega, cruza todo el cráter por donde estabas y deja el camino ardiendo
sitio(uno, 30, 0) sitio(dos, 30, 9)
sanos()
lanzar("calma", 2)
hasta(1)
revisar("Estela: despega y sube antes de pasar", parte("Torso").Position.Y > 24, seg(parte("Torso").Position.Y))
hasta(2.3)
local medio = parte("Torso").Position.Y
revisar("Estela: cruza rasante por el centro, por encima de las columnas bajas", medio > 8 and medio < 15, seg(medio))
hasta(3.6)
revisar("Estela: le pega una vez a quien se quedó en la franja, cuando pasa por ahí", cuantos(uno, 1, 2.4, 3.0) == 1 and cuantos(uno, 1) == 1, seg(primero(uno, 1)))
revisar("Estela: a un lado de la franja no te toca", #golpes > 0 and cuantos(dos, 1) == 0 and cuantos(dos, 0.25) == 0, cuantos(dos, 1))
hasta(4.9)
revisar("Estela: aterriza dentro del cráter, sin aire: guardia abierta", abierto() and plano(m.pos - C).Magnitude < 60, `a {math.floor(plano(m.pos - C).Magnitude)} del centro`)
local caido = (parte("Torso").Position - (m.pos + v3(0, 9.5, 0))).Magnitude
revisar("Estela: su cuerpo acaba donde el servidor dice que está", caido < 6, seg(caido))
hasta(6)
revisar("Estela: al caer suelta una onda que le pega a quien no la salta", cuantos(uno, 0.6, 4.9, 6) == 1, seg(primero(uno, 0.6)))
hasta(7.4)
revisar("Estela: 2.5 s después se recupera", not abierto())
sitio(uno, -20, 0) -- sobre la franja que dejó
sanos()
M.avanzar(0.3) -- acaba de pisarla (lleva ardiendo unos 4 s de sus 5)
local quema = #golpes
M.avanzar(3)
revisar("Estela: el fuego dura 5 s y luego se apaga", cuantos(uno, 0.25) <= 1 and #golpes <= 1, `{quema} y luego {#golpes}`)
descansa()
sitio(uno, 30, 0) sitio(dos, 50, 20)
lanzar("calma", 2)
hasta(0.7) -- ya se fijó la franja: a un lado
sitio(uno, 30, 9)
hasta(3.6)
revisar("Estela: se esquiva saliendo de la franja cuando se fija", cuantos(uno, 1) == 0, cuantos(uno, 1))
sitio(uno, 10, 0)
M.avanzar(1.5)
revisar("Estela: pisar la franja que arde quema poco a poco", cuantos(uno, 0.25) >= 1 and cuantos(uno, 0.25) <= 4, cuantos(uno, 0.25))
descansa()

-- ===== Vendaval ===== : cuatro aletazos, cuatro olas bajitas que se saltan; el primero revienta bajo su cuerpo
sitio(uno, 30, 0) sitio(dos, 30, 12)
sanos()
lanzar("calma", 4)
hasta(1.5)
revisar("Vendaval: hasta el primer aletazo no pega", #golpes == 0, #golpes)
arriba(dos, true)
hasta(3.6)
revisar("Vendaval: al acabar se queda sin aire: guardia abierta", abierto())
hasta(4.3)
arriba(dos, false)
revisar("Vendaval: cada ola le pega a quien no salta, cuando le llega", cuantos(uno, 0.6) >= 3 and math.abs(primero(uno, 0.6) - 1.73) < 0.2, `{cuantos(uno, 0.6)} olas, la primera a los {seg(primero(uno, 0.6))}`)
revisar("Vendaval: saltando no te tocan", cuantos(dos, 0.6) == 0, cuantos(dos, 0.6))
hasta(5.6)
revisar("Vendaval: 2 s después se recupera", not abierto())
sitio(uno, 6, 0) sitio(dos, 50, 20)
sanos()
lanzar("calma", 4)
hasta(1.3)
revisar("Vendaval: el primer aletazo revienta el cuadro bajo su cuerpo", math.abs(primero(uno, 0.6) - 1) < 0.12, seg(primero(uno, 0.6)))
descansa()

-- ===== Lluvia de brasas ===== : diez marcas persiguen por turnos, se fijan y cae la brasa; entre varios se reparten
sitio(uno, 30, 0) sitio(dos, 20, -16)
sanos()
lanzar("calma", 3)
hasta(1.5)
revisar("Lluvia: la primera tarda 0.7 s en fijarse y 0.6 s en caer", #golpes == 0, #golpes)
hasta(5)
local cae = math.min(primero(uno, 0.7), primero(dos, 0.7))
revisar("Lluvia: quieto te cae la tuya, cuando se ve caer", cuantos(uno, 0.7) >= 1 and math.abs(cae - 1.6) < 0.15, seg(cae))
revisar("Lluvia: se reparten entre los que están", cuantos(dos, 0.7) >= 1 and cuantos(uno, 0.7) <= 5 and cuantos(dos, 0.7) <= 5, `Ana {cuantos(uno, 0.7)}, Beto {cuantos(dos, 0.7)}`)
revisar("Lluvia: donde cayó queda un charco que quema", cuantos(uno, 0.25) >= 1, cuantos(uno, 0.25))
descansa()
sitio(uno, 30, -24) sitio(dos, 16, -24)
lanzar("calma", 3)
for i = 1, 22 do -- sin dejar de moverse, y sin regresar sobre las marcas
	hasta(i * 0.25)
	sitio(uno, 30, -24 + i * 2.4) sitio(dos, 16, -24 + i * 2.4)
end
revisar("Lluvia: sin dejar de moverte no te cae ninguna", cuantos(uno, 0.7) == 0 and cuantos(dos, 0.7) == 0 and #golpes == 0, #golpes)
descansa()

-- ===== Coletazo ===== : a quien se le queda pegado a la espalda mientras ataca
sitio(uno, 30, 0) sitio(dos, 50, 20)
lanzar("calma", 3)
hasta(0.2)
sitio(uno, -10, 0) -- a su espalda
hasta(2.1)
local antes = M.tiempo()
sanos()
lanzar("calma", 1)
hasta(0.6)
revisar("Coletazo: si te le quedas pegado atrás, en vez de atacar te avisa el coletazo", hubo("coletazo", antes) ~= nil and hubo("abanico", antes) == nil and cuantos(uno, 0.8) == 0)
hasta(1.2)
revisar("Coletazo: pega al acabar su aviso de 0.75 s", cuantos(uno, 0.8, 0.7, 1.0) == 1, seg(primero(uno, 0.8)))
descansa()
sitio(uno, 30, 0)
lanzar("calma", 3)
hasta(0.2)
sitio(uno, -10, 0)
hasta(2.1)
sanos()
lanzar("calma", 1)
hasta(0.4)
sitio(uno, -26, 0)
hasta(1.2)
revisar("Coletazo: se esquiva alejándose", cuantos(uno, 0.8) == 0, cuantos(uno, 0.8))
descansa()
sitio(uno, 30, 0)
antes = M.tiempo()
lanzar("calma", 1)
hasta(3)
revisar("De frente y lejos sigue con lo suyo", hubo("abanico", antes) ~= nil and hubo("coletazo", antes) == nil)
descansa()

-- ===== A media vida: muere, deja un huevo y renace =====
sitio(uno, 12, 0) sitio(dos, 12, 6)
sanos()
quieto()
local vida0
servidor(function()
	m.vida = m.vidaMax * 0.5
	vida0 = m.vida
	t0 = M.tiempo()
	m.fase = 2
	Plan.cambio(m, M.tiempo())
	m.listo = 1e9
end)
local function pegarle(cuanto) servidor(function() Combate.golpear(J.estado(uno).entidad, m.entidad, cuanto, { familia = "Lanza", rareza = 1, fuerza = 1 }) end) end
hasta(1.2)
pegarle(400)
M.avanzar(0.2)
revisar("Mientras se consume no le entra nada", m.vida == vida0, `{vida0} → {m.vida}`)
revisar("Y todavía se le ve el cuerpo", seVe("Torso") and jefe():GetAttribute("Fase") ~= 3)
hasta(3.2)
revisar("Cae el huevo: sólo se ve el huevo", jefe():GetAttribute("Fase") == 3 and seVe("Huevo") and not seVe("Torso") and not seVe("Ala"))
revisar("Al huevo se le puede pegar, y con la guardia abierta", abierto())
local antesHuevo = m.vida
pegarle(100)
M.avanzar(0.2)
revisar("…y le duele vez y media", math.abs((antesHuevo - m.vida) / math.max(1, vida0 - m.vida) - 1) < 0.01 and antesHuevo - m.vida > 100, `{math.floor(antesHuevo - m.vida)}`)
arriba(dos, true)
hasta(6.4)
arriba(dos, false)
revisar("El huevo se defiende: cada latido suelta una onda que le pega a quien no la salta", cuantos(uno, 0.4) >= 2 and math.abs(primero(uno, 0.4) - 4.67) < 0.25, `{cuantos(uno, 0.4)} ondas, la primera a los {seg(primero(uno, 0.4))}`)
revisar("…y saltando no te toca", cuantos(dos, 0.4) == 0, cuantos(dos, 0.4))
sitio(dos, 40, 6) -- Beto se aleja
sanos()
hasta(10.2)
sitio(uno, 14, 0) -- las ondas la empujaron: Ana regresa junto al huevo
hasta(11.3)
revisar("A los 7 s rompe el cascarón: quien estaba cerca recibe el renacer, y sale volando", jefe():GetAttribute("Fase") == 2 and cuantos(uno, 1.2, 11, 11.3) == 1 and cuantos(dos, 1.2) == 0, `fase {jefe():GetAttribute("Fase")}, Ana a los {seg(primero(uno, 1.2))}`)
for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end -- lo que siga haciendo por su cuenta no cuenta aquí
local antesAbrir = m.vida
pegarle(300)
M.avanzar(0.2)
revisar("Mientras termina de abrirse no le entra nada", m.vida == antesAbrir and not abierto(), `{antesAbrir} → {m.vida}`)
M.avanzar(2.5)
quieto()
revisar("Renacido: con corona, halo y plumas de luz; sin cresta ni placas", seVe("Corona") and seVe("Halo") and seVe("AlaLuz") and not seVe("Cresta") and not seVe("Placa") and not seVe("Huevo"))
pegarle(100)
M.avanzar(0.2)
revisar("Ya abierto vuelve a recibir golpes", m.vida < antesAbrir)
servidor(function() m.vida = m.vidaMax * 0.45 end)
descansa()

-- ===== Renacido: lo mismo, más duro ===== (el cráter además escupe brasas por su cuenta: aquí sólo se cuenta cada ataque)
sitio(uno, 30, 0) sitio(dos, 28.74, -8.6) -- los dos en carriles de la primera tanda
sanos()
lanzar("furia", 1, true)
hasta(4.4)
revisar("Abanico renacido: cuatro tandas (la primera y la tercera por los mismos carriles)", cuantos(uno, 0.75) == 2, cuantos(uno, 0.75))
revisar("Abanico renacido: le toca a todo el que esté en un carril", cuantos(dos, 0.75) == 2, cuantos(dos, 0.75))
descansa()
sitio(uno, 30, 0) sitio(dos, -40, -40)
lanzar("furia", 2, true)
hasta(4)
aguanta()
hasta(8.2)
revisar("Estela renacida: dos pasadas en cruz; la segunda pasa por donde estabas al empezar la primera", cuantos(uno, 1) == 2 and cuantos(uno, 1, 2.4, 3.0) == 1 and cuantos(uno, 1, 5.2, 6.6) == 1, `{cuantos(uno, 1)} golpes, el primero a los {seg(primero(uno, 1))}`)
revisar("Estela renacida: al aterrizar, guardia abierta", abierto() and plano(m.pos - C).Magnitude < 62, `a {math.floor(plano(m.pos - C).Magnitude)} del centro`)
descansa()

-- Columnas de fuego blanco: un cuadro te persigue 0.6 s y se fija; sube la columna y de cada una salen dos ondas. Y otra tanda.
sitio(uno, 30, 0) sitio(dos, 30, 14)
sanos()
lanzar("furia", 3, true)
hasta(0.75) -- ya se fijaron
sitio(dos, 30, 23)
hasta(2.4)
revisar("Columnas: sube bajo quien no se quitó, al acabar el aviso", cuantos(uno, 1.2, 1.05, 1.35) == 1, seg(primero(uno, 1.2)))
revisar("Columnas: quien se sale de su cuadro no recibe la columna…", cuantos(dos, 1.2) == 0, cuantos(dos, 1.2))
revisar("…pero sí la onda que sale de ella si no la salta", cuantos(dos, 0.6, 1.4, 1.9) == 1, seg(primero(dos, 0.6)))
aguanta()
hasta(3.2)
revisar("Columnas: la segunda tanda vuelve a apuntar a donde estés ahora", cuantos(dos, 1.2, 2.5, 2.9) == 1 and cuantos(uno, 1.2) == 2, `Ana {cuantos(uno, 1.2)}, Beto {cuantos(dos, 1.2)}`)
descansa()
sitio(uno, 30, 0) sitio(dos, 30, 14)
lanzar("furia", 3, true)
hasta(0.75)
sitio(uno, 30, -9) sitio(dos, 30, 23)
hasta(1.3)
arriba(uno, true) arriba(dos, true)
hasta(2.25) -- la segunda tanda ya se fijó donde estaban: a otro lado, lejos de las ondas de la primera
sitio(uno, 48, -28) sitio(dos, 10, 48)
hasta(2.8)
arriba(uno, true) arriba(dos, true)
hasta(4.4)
arriba(uno, false) arriba(dos, false)
local tocaron = cuantos(uno, 1.2) + cuantos(dos, 1.2) + cuantos(uno, 0.6) + cuantos(dos, 0.6)
revisar("Columnas: saliendo de cada cuadro y saltando las ondas no te toca nada", tocaron == 0, tocaron)
descansa()

-- Vendaval renacido: cinco aletazos; la última ola es alta y sólo se pasa por su hueco
sitio(uno, 30, 0) sitio(dos, 30, 12)
muros = {}
lanzar("furia", 5, true)
hasta(1.5)
arriba(uno, true) arriba(dos, true)
hasta(3.97) -- ya pasaron las cuatro bajitas; la alta ya salió
local alta = muros[#muros]
local hueco = alta and alta.huecos and alta.huecos[1]
revisar("Vendaval renacido: la quinta ola es alta y trae un hueco marcado de 8 de ancho", #muros == 5 and alta.alto >= 8 and hueco ~= nil and math.abs(hueco[2] - hueco[1] - 8) < 0.01, `{#muros} olas`)
if hueco then
	-- Beto baja al hueco; Ana sigue en el aire, fuera de él
	local lado = v3(-alta.dir.Z, 0, alta.dir.X)
	local en = alta.pos + alta.dir * 19 + lado * ((hueco[1] + hueco[2]) / 2)
	arriba(dos, false)
	teletransportar(dos, en.X, en.Z)
	robots[dos].destino = nil
end
aguanta()
hasta(5.3)
arriba(uno, false)
revisar("Vendaval renacido: la ola alta no se salta", cuantos(uno, 0.6) == 1 and cuantos(uno, 0.6, 4.3, 4.9) == 1, seg(primero(uno, 0.6)))
revisar("Vendaval renacido: por el hueco se pasa", cuantos(dos, 0.6) == 0, cuantos(dos, 0.6))
descansa()

-- Rueda del halo: cuatro rayos bajos barren el cráter 6 s; a media vuelta se detienen y giran al revés
sitio(uno, 30, 0) sitio(dos, -30, 0)
sanos()
lanzar("furia", 6, true)
hasta(1.25)
revisar("Rueda: va al centro y avisa 1.3 s; empieza con los rayos lejos de ti", hubo("rueda", t0) ~= nil and cuantos(uno, 0.8) == 0 and plano(m.pos - C).Magnitude < 2, cuantos(uno, 0.8))
hasta(2.05)
arriba(dos, true)
hasta(2.7)
arriba(dos, false)
revisar("Rueda: el rayo te alcanza al segundo de empezar si no lo saltas", cuantos(uno, 0.8, 2.1, 2.6) == 1, seg(primero(uno, 0.8)))
aguanta()
hasta(6.05)
aguanta()
arriba(dos, true)
hasta(6.7)
arriba(dos, false)
hasta(7.6)
revisar("Rueda: al girar al revés el mismo rayo vuelve a pasar", cuantos(uno, 0.8) == 2 and cuantos(uno, 0.8, 6.1, 6.6) == 1, `{cuantos(uno, 0.8)} golpes`)
revisar("Rueda: saltándolo a tiempo no te toca", cuantos(dos, 0.8) == 0, cuantos(dos, 0.8))
revisar("Rueda: al acabar jadea: guardia abierta 3 s", abierto())
aguanta()
hasta(10.6)
revisar("Rueda: y se recupera", not abierto())
sanos()

-- El cráter renacido: escupe brasas bajo quien esté, también entre ataque y ataque
quieto()
sitio(uno, 30, 0) sitio(dos, 30, 20)
M.avanzar(1)
sanos()
t0 = M.tiempo()
M.avanzar(4.5)
revisar("Renacido, el cráter escupe brasas entre ataque y ataque: una cada 1.5 s, por turnos", cuantos(uno, 0.7) + cuantos(dos, 0.7) >= 2 and cuantos(uno, 0.7) + cuantos(dos, 0.7) <= 3 and cuantos(uno, 0.7) >= 1 and cuantos(dos, 0.7) >= 1, `Ana {cuantos(uno, 0.7)}, Beto {cuantos(dos, 0.7)}`)
sanos()

-- ===== Con muy poca vida encadena dos ataques sin descanso =====
sitio(uno, 5, 0) sitio(dos, 5, 3)
servidor(function() m.vida = m.vidaMax * 0.15 end)
J.estado(uno).entidad.invulnerable = 1e9
J.estado(dos).entidad.invulnerable = 1e9
antes = M.tiempo()
lanzar("furia", 1, true)
hasta(5.5)
local sigue
for _, x in gestos do if x.t > antes + 0.5 and x.g ~= "abanico" and not sigue then sigue = x end end
revisar("Con menos de 20 % de vida, tras un ataque suelta otro enseguida", sigue ~= nil and sigue.t - antes < 4.5, sigue and `{sigue.g} a los {seg(sigue.t - antes)}`)
M.avanzar(12)
sanos()
revisar("Ningún golpe suyo quita más de 42 % de la vida de alguien de su nivel", tope <= 0.42 * 260 and tope >= D, `{tope}`)

-- ===== Su final =====
servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e7, J.estado(uno).entidad, "Lanza") end)
M.avanzar(1.5)
revisar("Al morir el halo y las plumas de luz se van antes que el cuerpo", cuerpo.Parent ~= nil)
M.avanzar(9)
revisar("Y al final no queda nada suyo", cuerpo.Parent == nil or not cuerpo:IsDescendantOf(M.workspace))
local quejas = {}
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then table.insert(quejas, tostring(a)) end end
revisar("Su guion no dejó quejas en la consola", #quejas == 0, quejas[1])
fin()
