-- Alba, la Espada Viviente, golpe por golpe: cada uno pega cuando se ve, a quien se ve, y se esquiva como dice.
M.ponerModelos({ JefeAlba = piezasDe("JefeAlba") })
M.iniciar(FUENTES)
M.sinPrisa()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeAlba
local Fichas = M.modulo("ServerScriptService/Juego/Fichas")
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 9, if i == 1 then { "Martillo|2", "Rayo|2" } else { "Lanza|2", "Hielo|2" }, 10, 0) end
local info = Config.Enemigos.JefeAlba
local C = v3(BASES.JefeAlba.X, 0, BASES.JefeAlba.Z)
info.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
local function sitio(j, x, z) robots[j].destino = nil teletransportar(j, C.X + x, C.Z + z) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeAlba") end
local function seg(x) return string.format("%.2f", x) end

-- ===== despierta ===== : antes de que llegue nadie no ha hecho nada; al entrar alguien, avisa
local gestos, efecto = {}, Combate.efecto
Combate.efecto = function(tipo, cerca, d)
	if tipo == "gesto" and d and d.gesto then table.insert(gestos, { g = d.gesto, t = M.tiempo(), d = d }) end
	return efecto(tipo, cerca, d)
end
local function hubo(g, desde) for _, x in gestos do if x.g == g and x.t >= (desde or 0) then return x end end return nil end
sitio(uno, -26, 4) sitio(dos, -26, -4)
M.avanzar(3) -- primero se cierra su cortina
revisar("Al ver entrar a alguien despierta", hubo("alerta") ~= nil)
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeAlba" then m = x end end
-- en el centro, mirando a la entrada (−X), sin atacar hasta que se le pida; el ojo espera a que se le pida
local function quieta()
	m.pos, m.mira, m.ocupado, m.carga, m.listo = v3(C.X, m.pos.Y, C.Z), v3(-1, 0, 0), 0, nil, 1e9
	m.raiz:SetAttribute("OjoEn", 1e9)
end
quieta()
M.avanzar(3.5)
-- cada golpe que el servidor le da a alguien, con su hora desde que empezó el ataque
local golpes, pega, t0 = {}, Combate.golpear, 0
Combate.golpear = function(a, b, dano, golpe)
	if b.jugador and a == m.entidad then table.insert(golpes, { j = b.jugador, t = M.tiempo() - t0, dano = dano }) end
	return pega(a, b, dano, golpe)
end
local function cuantos(j, de, a) local n = 0 for _, g in golpes do if g.j == j and g.t >= (de or -1) and g.t <= (a or 1e9) then n += 1 end end return n end
local function primero(j) for _, g in golpes do if g.j == j then return g.t end end return -1 end
local function mayor() local x = 0 for _, g in golpes do x = math.max(x, g.dano) end return x end
local function sanos()
	for _, j in equipo do hum(j).Health = hum(j).MaxHealth J.estado(j).entidad.invulnerable = 0 end
	golpes = {}
end
local function lanzar(lista, i, furia, a)
	quieta()
	m.objetivo = a or uno
	servidor(function()
		t0 = M.tiempo()
		Plan[lista][i](m, J.posicion(a or uno), M.tiempo(), furia or false)
		m.listo = 1e9
	end)
end
local function brinca(j, cuanto) -- en el aire un momento
	raiz(j).CFrame = raiz(j).CFrame + v3(0, 5, 0)
	M.avanzar(cuanto)
	raiz(j).CFrame = raiz(j).CFrame - v3(0, 5, 0)
end
local tope = 0 -- el golpe más fuerte que dio en toda la prueba

-- ===== su cuerpo =====
local cuerpo = cuerpoDe(uno, "JefeAlba")
revisar("Su modelo llega completo", cuerpo ~= nil and cuerpo:FindFirstChild("Espada", true) ~= nil and cuerpo:FindFirstChild("Vencida6", true) ~= nil and cuerpo:FindFirstChild("Parpado3", true) ~= nil)
local function seVen(fase, de)
	local hay, van = 0, 0
	for _, z in Fichas.JefeAlba.piezas do
		if z.fase == fase then
			hay += 1
			local p = (de or cuerpo):FindFirstChild(z.n, true)
			if p and p:IsDescendantOf(M.workspace) and p.Transparency < 0.5 then van += 1 end
		end
	end
	return van / hay
end
revisar("Al principio: con su roca y sus cadenas, y sin caballero", seVen(1) == 1 and seVen(2) == 0, `{seVen(1)} y {seVen(2)}`)
local function parte(n) return cuerpo:FindFirstChild(n, true) end
local function medidas(solo)
	local bajo, alto = 1e9, -1e9
	for _, p in cuerpo:GetDescendants() do
		if p:IsA("BasePart") and p:IsDescendantOf(M.workspace) and p.Transparency < 0.5 and (not solo or string.find(p.Name, solo)) then
			bajo, alto = math.min(bajo, p.Position.Y - p.Size.Y / 2), math.max(alto, p.Position.Y + p.Size.Y / 2)
		end
	end
	return bajo, alto
end
local bajo, alto = medidas()
revisar("Flota de punta: nada suyo toca el piso, y mide lo que dice Config", bajo > 0.8 and alto - bajo > 20 and alto - bajo < 34, string.format("de %.1f a %.1f", bajo, alto))
local e1, e2 = medidas("^Vencida")
revisar("Las seis espadas giran por encima de las cabezas", e1 > 7.5, string.format("de %.1f a %.1f", e1, e2))
local antes = parte("Vencida1").Position
M.avanzar(1)
revisar("…y no se están quietas", (parte("Vencida1").Position - antes).Magnitude > 2, seg((parte("Vencida1").Position - antes).Magnitude))

-- ===== el ojo ===== : lo cierra, no le entra nada; si le pegas así, contesta con un giro que avisa
local function abertura() return parte("Parpado1").Position.Y - parte("Espada").Position.Y end
local abierto = abertura()
local function cerrarOjo()
	quieta()
	servidor(function()
		t0 = M.tiempo()
		m.raiz:SetAttribute("OjoEn", 0)
		Plan.calma[1](m, J.posicion(uno), M.tiempo(), false) -- le toca el ojo antes que el ataque
		m.listo = 1e9
	end)
end
local function pegarle(j, n)
	local v = jefe():GetAttribute("Vida")
	servidor(function() for _ = 1, n or 1 do Combate.golpear(J.estado(j).entidad, m.entidad, 40, { familia = "Lanza", rareza = 1, fuerza = 1 }) end end)
	M.avanzar(0.1)
	return v - jefe():GetAttribute("Vida")
end
sanos() sitio(uno, -8, 3) sitio(dos, -30, -4)
local marca = M.tiempo()
cerrarOjo()
M.avanzar(0.9)
revisar("Cierra el ojo en vez de atacar, y se ve", hubo("ojo", marca) ~= nil and hubo("ola", marca) == nil and jefe():GetAttribute("Cerrado") == true and abertura() < abierto - 1, `párpado {seg(abierto)} → {seg(abertura())}`)
revisar("Cerrada no ataca: se pasea", #golpes == 0, #golpes)
M.avanzar(2.4)
revisar("Si nadie le pega, lo abre solo y no contesta", jefe():GetAttribute("Cerrado") ~= true and hubo("contragolpe", marca) == nil and #golpes == 0)
sanos() sitio(uno, -8, 3) sitio(dos, -30, -4)
marca = M.tiempo()
cerrarOjo()
M.avanzar(0.9)
local lugar = v3(m.pos.X, 0, m.pos.Z)
sitio(uno, lugar.X - C.X - 8, lugar.Z - C.Z + 2)
local entro = pegarle(uno, 3)
local t1 = M.tiempo() - t0
revisar("Con el ojo cerrado no le entra nada, y avisa el contragolpe", entro == 0 and hubo("contragolpe", marca) ~= nil, entro)
M.avanzar(0.4)
revisar("El contragolpe no pega mientras avisa", #golpes == 0, #golpes)
M.avanzar(0.5)
revisar("…y a los 0.6 s le pega una vez a quien se quedó junto a ella, y no a quien está lejos", cuantos(uno) == 1 and cuantos(dos) == 0 and math.abs(primero(uno) - t1 - 0.5) < 0.2, `{cuantos(uno)} y {cuantos(dos)}, a los {seg(primero(uno) - t1 + 0.1)} s`)
tope = math.max(tope, mayor())
revisar("Después del contragolpe ya tiene el ojo abierto", jefe():GetAttribute("Cerrado") ~= true and pegarle(uno) > 0)
sanos() sitio(uno, -8, 3)
marca = M.tiempo()
cerrarOjo()
M.avanzar(0.9)
lugar = v3(m.pos.X, 0, m.pos.Z)
sitio(uno, lugar.X - C.X - 8, lugar.Z - C.Z + 2)
pegarle(uno)
M.avanzar(0.2)
sitio(uno, lugar.X - C.X - 16, lugar.Z - C.Z + 2) -- se sale del cuadro
M.avanzar(0.8)
revisar("Quien se sale del cuadro a tiempo no recibe el contragolpe", #golpes == 0, #golpes)
M.avanzar(2)

-- ===== picada ===== : sube, se pone encima y cae; queda clavada con la guardia abierta
sanos() sitio(uno, -26, 4) sitio(dos, -26, -26)
lanzar("calma", 4)
M.avanzar(1.3)
local arriba = parte("Espada").Position
revisar("Sube y se pone encima de a quien le va a caer", arriba.Y > 22 and plano(arriba - raiz(uno).Position).Magnitude < 6, `a {seg(arriba.Y)} de alto y a {seg(plano(arriba - raiz(uno).Position).Magnitude)} de él`)
revisar("La picada no pega mientras avisa", #golpes == 0, #golpes)
M.avanzar(0.45)
revisar("Cae donde marcó: le pega a quien se quedó y no a quien está lejos", cuantos(uno) >= 1 and cuantos(dos) == 0 and math.abs(primero(uno) - 1.55) < 0.15, `{cuantos(uno)} y {cuantos(dos)}, a los {seg(primero(uno))} s`)
revisar("Queda clavada en el piso, con la guardia abierta", jefe():GetAttribute("Abierto") == true and parte("Espada").Position.Y < arriba.Y - 10, seg(parte("Espada").Position.Y))
tope = math.max(tope, mayor())
M.avanzar(1.9)
revisar("Se zafa sola y cierra la guardia", jefe():GetAttribute("Abierto") ~= true)
sanos() sitio(uno, -26, 4) sitio(dos, -26, -26)
lanzar("calma", 4)
M.avanzar(0.9)
sitio(uno, -26, 15) -- sale del cuadro y brinca la onda
M.avanzar(0.9)
brinca(uno, 0.5)
M.avanzar(0.6)
revisar("Quien sale del cuadro y brinca la onda no recibe nada", #golpes == 0, #golpes)
sanos() sitio(uno, -26, 4) sitio(dos, -26, -26)
lanzar("calma", 4)
M.avanzar(0.9)
sitio(uno, -26, 15)
M.avanzar(1.6)
revisar("Quien sale del cuadro pero no brinca recibe sólo la onda (la chica)", cuantos(uno) == 1 and mayor() < info.dano * 1.5, `{cuantos(uno)} de {mayor()}`)
M.avanzar(1.5)

-- ===== trompo ===== : se acuesta y recorre una franja girando
sanos() sitio(uno, -26, 0) sitio(dos, -26, 22)
lanzar("calma", 3)
M.avanzar(0.85)
revisar("El trompo no pega mientras avisa", #golpes == 0, #golpes)
M.avanzar(1.2)
local acostada = parte("Espada")
revisar("Se acuesta y avanza girando", math.abs(acostada.CFrame.UpVector.Y) < 0.35 and plano(acostada.Position - C).Magnitude > 8, `{seg(acostada.CFrame.UpVector.Y)}, avanzó {seg(plano(acostada.Position - C).Magnitude)}`)
M.avanzar(0.75)
revisar("Le pega una vez a quien se quedó en la franja y no a quien se hizo a un lado", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
tope = math.max(tope, mayor())
revisar("Sale mareada, con la guardia abierta", jefe():GetAttribute("Abierto") == true)
M.avanzar(1.5)
revisar("…y se endereza y cierra la guardia", jefe():GetAttribute("Abierto") ~= true and math.abs(parte("Espada").CFrame.UpVector.Y) > 0.8, seg(parte("Espada").CFrame.UpVector.Y))
M.avanzar(1.5)

-- ===== lluvia de espadas ===== : caen una por una, siguiendo a la gente, y se quedan clavadas
local function gotas() -- dónde va cada espada de la lluvia de ahora
	local serie, lista = jefe():GetAttribute("Lluvias"), {}
	for i = 1, 6 do
		local p = jefe():GetAttribute("PuntoL" .. i)
		if p and p.Y == serie then lista[i] = v3(p.X, 0, p.Z) end
	end
	return lista
end
sanos() sitio(uno, -26, 4) sitio(dos, -26, -30)
lanzar("calma", 2)
M.avanzar(0.5)
local primera = gotas()[1]
local cerca = primera and math.min(plano(primera - raiz(uno).Position).Magnitude, plano(primera - raiz(dos).Position).Magnitude)
revisar("La primera espada va a donde está alguien", primera ~= nil and cerca < 2.5, primera and seg(cerca))
revisar("La lluvia no pega mientras avisa", #golpes == 0, #golpes)
M.avanzar(0.6)
revisar("Mientras llueven sus espadas no tiene quién la cubra: guardia abierta", jefe():GetAttribute("Abierto") == true)
M.avanzar(2.1)
revisar("A quien se queda quieto le pegan, pero no más de tres", cuantos(uno) >= 1 and cuantos(uno) <= 3 and cuantos(dos) >= 1 and cuantos(dos) <= 3, `{cuantos(uno)} y {cuantos(dos)}`)
tope = math.max(tope, mayor())
local clavadas, donde = 0, gotas()
for i = 1, 6 do
	local p = parte("Vencida" .. i)
	for _, q in donde do
		if p and plano(p.Position - q).Magnitude < 3.5 and p.Position.Y < 9 then clavadas += 1 break end
	end
end
revisar("Fueron seis, y quedan clavadas donde marcó", #donde == 6 and clavadas == 6, `{#donde} marcas, {clavadas} clavadas`)
M.avanzar(4)
local e3 = medidas("^Vencida")
revisar("…y regresan a su rueda", e3 > 7.5 and jefe():GetAttribute("Abierto") ~= true, seg(e3))
sanos() sitio(uno, -26, 4) sitio(dos, -26, -30)
lanzar("calma", 2)
for _ = 1, 36 do -- se quitan de cada marca en cuanto la ven, a un lugar sin marca
	M.avanzar(0.1)
	local todas = gotas()
	local function libre(p)
		for _, q in todas do if plano(p - q).Magnitude < 7 then return false end end
		return math.abs(p.X - C.X) < 56 and math.abs(p.Z - C.Z) < 56 and plano(p - m.pos).Magnitude > 12
	end
	for _, j in equipo do
		local p = raiz(j).Position
		if not libre(p) then
			for g = 0, 315, 45 do
				local q = p + v3(math.cos(math.rad(g)), 0, math.sin(math.rad(g))) * 10
				if libre(q) then sitio(j, q.X - C.X, q.Z - C.Z) break end
			end
		end
	end
end
revisar("Quien se quita de cada marca al verla no recibe nada", #golpes == 0, #golpes)
M.avanzar(2.5)

-- ===== ola de luz ===== : una franja que viaja por el piso
sanos() sitio(uno, -30, 0) sitio(dos, -30, 9)
lanzar("calma", 1)
M.avanzar(0.75)
revisar("La ola no pega mientras avisa", #golpes == 0, #golpes)
M.avanzar(0.6)
revisar("Le pega a quien está en su franja y no a quien se hizo a un lado", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
revisar("…y llega cuando la ola pasa por ahí, no antes", primero(uno) > 0.95 and primero(uno) < 1.35, seg(primero(uno)))
M.avanzar(0.9)
revisar("Enseguida viene el revés: otra ola para quien siga ahí", cuantos(uno) == 2 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
tope = math.max(tope, mayor())
M.avanzar(1.5)
sanos() sitio(uno, -30, 0) sitio(dos, -30, 9)
lanzar("calma", 1)
M.avanzar(0.6)
sitio(uno, -30, -7) -- un paso de lado para la primera…
M.avanzar(0.7)
sitio(uno, -30, 0) -- …y otro para el revés
M.avanzar(1.2)
revisar("Con dos pasos de lado no le pega ninguna de las dos", #golpes == 0, #golpes)
M.avanzar(1)

-- ===== a media vida ===== : aparece el caballero
sanos() sitio(uno, -26, 4) sitio(dos, -26, -4)
quieta()
servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end)
M.avanzar(0.5)
local vida = jefe():GetAttribute("Vida")
pegarle(uno, 2)
revisar("Mientras cambia no se le puede pegar", jefe():GetAttribute("Vida") == vida)
M.avanzar(1.3)
revisar("A la mitad del cambio: ya soltó la roca y todavía no llega el caballero entero", seVen(1) == 0 and seVen(2) < 1, `{seVen(1)} y {seg(seVen(2))}`)
M.avanzar(2.5)
revisar("Al terminar: sin roca ni cadenas, y con el caballero completo", jefe():GetAttribute("Fase") == 2 and seVen(1) == 0 and seVen(2) == 1, `fase {jefe():GetAttribute("Fase")}, {seVen(1)} y {seVen(2)}`)
local a1, a2 = medidas("^Vencida")
revisar("Las seis espadas ahora son sus alas: arriba, a su espalda", a1 > 14, string.format("de %.1f a %.1f", a1, a2))
local tres = M.entrar("Caro")
robot(tres)
M.avanzar(3)
teletransportar(tres, C.X - 30, C.Z + 12)
M.avanzar(3)
local suyo = cuerpoDe(tres, "JefeAlba")
revisar("Quien llega a media pelea ya la ve transformada", suyo ~= nil and seVen(2, suyo) == 1 and seVen(1, suyo) == 0, suyo and `{seVen(1, suyo)} y {seVen(2, suyo)}`)
M.salir(tres)
M.avanzar(0.5)

-- ===== abanico de olas =====
sanos() sitio(uno, -30, 0) sitio(dos, -27, 12)
lanzar("furia", 1, true)
M.avanzar(1.4)
revisar("En la fase 2 la ola sale en abanico de tres: alcanza también a quien se hizo poco a un lado", cuantos(uno) == 1 and cuantos(dos) == 1, `{cuantos(uno)} y {cuantos(dos)}`)
M.avanzar(1)
sanos() sitio(uno, -30, 0) sitio(dos, -29.5, 6.5)
lanzar("furia", 1, true)
M.avanzar(2.4)
revisar("…y entre dos olas hay un hueco donde no pega", cuantos(dos) == 0, cuantos(dos))
M.avanzar(1)

-- ===== juicio del alba ===== : el golpe grande; queda clavada con la guardia abierta
sanos() sitio(uno, -26, 4) sitio(dos, -26, 44)
marca = M.tiempo()
lanzar("furia", 6, true)
M.avanzar(1.8)
revisar("El juicio no pega mientras avisa", #golpes == 0, #golpes)
M.avanzar(0.3)
revisar("Cae donde marcó: le pega a quien se quedó y no a quien está lejos", cuantos(uno) >= 1 and cuantos(dos) == 0 and math.abs(primero(uno) - 1.9) < 0.15, `{cuantos(uno)} y {cuantos(dos)}, a los {seg(primero(uno))} s`)
revisar("Queda clavada con la guardia abierta", jefe():GetAttribute("Abierto") == true)
tope = math.max(tope, mayor())
M.avanzar(0.9)
local rueda, centroJ = 0, jefe():GetAttribute("PuntoJ")
for i = 1, 6 do
	local p = parte("Vencida" .. i)
	local d = plano(p.Position - centroJ).Magnitude
	if d > 10 and d < 17 and p.Position.Y < 9 then rueda += 1 end
end
revisar("Las seis espadas caen clavadas en rueda alrededor del golpe", rueda == 6, rueda)
M.avanzar(1.6)
revisar("Se zafa y cierra la guardia", jefe():GetAttribute("Abierto") ~= true)
sanos() sitio(uno, -26, 4) sitio(dos, -26, 44)
lanzar("furia", 6, true)
M.avanzar(0.9)
sitio(uno, -26, 44) -- lejos de todo
M.avanzar(3.5)
revisar("Quien se aleja del juicio no recibe nada", #golpes == 0, #golpes)
M.avanzar(1.5)

-- ===== alas de espadas ===== : seis disparos en abanico, uno por uno
sanos() sitio(uno, -30, 0) sitio(dos, 4, 30)
marca = M.tiempo()
lanzar("furia", 2, true)
M.avanzar(0.65)
revisar("Las alas no pegan mientras avisan", #golpes == 0, #golpes)
M.avanzar(1.1)
local volando = 0
for i = 1, 6 do if plano(parte("Vencida" .. i).Position - C).Magnitude > 20 then volando += 1 end end
revisar("Las espadas salen una por una: a medio ataque unas ya volaron y otras no", volando >= 2 and volando <= 5, volando)
M.avanzar(1.4)
revisar("A quien se queda quieto le pegan, pero no más de dos; y nada a quien está a un lado", cuantos(uno) >= 1 and cuantos(uno) <= 2 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
revisar("Sin sus alas queda con la guardia abierta", jefe():GetAttribute("Abierto") == true)
tope = math.max(tope, mayor())
local disparos = 0
for i = 1, 6 do
	local p = jefe():GetAttribute("PuntoA" .. i)
	if p and p.Y == jefe():GetAttribute("Aleteos") then disparos += 1 end
end
revisar("Son seis disparos", hubo("alas", marca) ~= nil and disparos == 6, disparos)
M.avanzar(2.5)
local b1 = medidas("^Vencida")
revisar("…y regresan a su espalda", b1 > 14, seg(b1))

-- ===== qué tanto pega =====
local vidaDe = hum(uno).MaxHealth
revisar("Ningún golpe pasa de 42 % de la vida de alguien de su nivel", tope > 0 and tope <= vidaDe * 0.42, `{tope} de {vidaDe}`)

-- ===== su final ===== : en menos de 5.2 s queda clavada, chica, y su cuerpo se quita
sanos() sitio(uno, -20, 14) sitio(dos, -20, -14)
quieta()
m.pos = v3(C.X - 18, m.pos.Y, C.Z + 6) -- no muere en el centro: tiene que ir a su pedestal
M.avanzar(1.5)
servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end)
M.avanzar(2.4)
revisar("Mientras cae su cuerpo sigue en pantalla, sin caballero", cuerpoDe(uno, "JefeAlba") ~= nil and seVen(2) < 0.2, seg(seVen(2)))
local clavadasFin = 0
for i = 1, 6 do
	local p = parte("Vencida" .. i)
	local d = p and plano(p.Position - C).Magnitude or 0
	if d > 8 and d < 14 and p.Position.Y < 9 then clavadasFin += 1 end
end
revisar("Las seis espadas caen clavadas en rueda alrededor del pedestal", clavadasFin == 6, clavadasFin)
M.avanzar(1.9)
local hoja = parte("Espada")
local chica = hoja ~= nil and hoja:IsDescendantOf(M.workspace)
local b2, a3 = 0, 0
if chica then b2, a3 = medidas("^Espada") end
revisar("A los 4.3 s ya está sobre su pedestal, del tamaño de un arma de verdad", chica and plano(hoja.Position - C).Magnitude < 1.5 and a3 - b2 < 12 and a3 < 14, chica and string.format("a %.1f del centro, de %.1f a %.1f", plano(hoja.Position - C).Magnitude, b2, a3))
M.avanzar(0.85)
revisar("Antes de 5.2 s su cuerpo ya se quitó y no deja nada tirado", cuerpoDe(uno, "JefeAlba") == nil, cuerpoDe(uno, "JefeAlba") ~= nil)
M.avanzar(4)
revisar("…ni un cuadrito", #dibujado(uno) == 0, #dibujado(uno))
local tropiezos = {}
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then table.insert(tropiezos, a) end end
revisar("Ninguna pantalla tropezó con su guion", #tropiezos == 0 and #M.errores == 0, tropiezos[1] or M.errores[1])
fin()
