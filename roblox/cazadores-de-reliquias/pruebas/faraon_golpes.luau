-- El Faraón Maldito golpe por golpe: cada uno pega cuando se ve, a quien se ve, y se esquiva como dice.
M.ponerModelos({ JefeFaraon = piezasDe("JefeFaraon") })
M.iniciar(FUENTES)
M.sinPrisa()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeFaraon
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 13, if i == 1 then { "Espada|3", "Runas|3" } else { "Lanza|3", "Rayo|3" }, 17, 1) end
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeFaraon" then m = x end end
local C = v3(-306, 0, -260)
local rapido = Config.Enemigos.JefeFaraon.velocidad
Config.Enemigos.JefeFaraon.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
-- el jefe en el centro mirando a la entrada (+X); la cobra, si ya despertó, quieta hasta que se le pida
local function quieto()
	m.pos, m.mira, m.ocupado, m.carga, m.listo = v3(C.X, m.pos.Y, C.Z), v3(1, 0, 0), 0, nil, 1e9
	if m.raiz:GetAttribute("Cobra") then m.raiz:SetAttribute("Cobra", 1e9) end
end
local function sitio(j, x, z) robots[j].destino = nil teletransportar(j, C.X + x, C.Z + z) end
local function lejos(j) return plano(raiz(j).Position - C).Magnitude end
-- cada golpe que el servidor le da a alguien, con su hora
local golpes, pega, t0 = {}, Combate.golpear, 0
Combate.golpear = function(a, b, dano, golpe)
	if b.jugador and a == m.entidad then table.insert(golpes, { j = b.jugador, t = M.tiempo() - t0, dano = dano }) end
	return pega(a, b, dano, golpe)
end
local function cuantos(j, de, a) local n = 0 for _, g in golpes do if g.j == j and g.t >= (de or -1) and g.t <= (a or 1e9) then n += 1 end end return n end
local function primero(j) for _, g in golpes do if g.j == j then return g.t end end return -1 end
local function sanos()
	for _, j in equipo do hum(j).Health = hum(j).MaxHealth J.estado(j).entidad.invulnerable = 0 end
	golpes = {}
end
local function lanzar(lista, i, furia, a)
	servidor(function()
		t0 = M.tiempo()
		Plan[lista][i](m, J.posicion(a or uno), M.tiempo(), furia or false)
		m.listo = 1e9
	end)
end
local function seg(x) return string.format("%.2f", x) end
-- lo que el plan le pide a lo compartido: así se sabe dónde quedaron los huecos, el barrido y el cerco
local ultimoMuro, ultimoBarrido, ultimoCerco
local muro, barrido, efecto = Tacticas.muro, Tacticas.barrido, Combate.efecto
Tacticas.muro = function(e, d) ultimoMuro = d return muro(e, d) end
Tacticas.barrido = function(e, d) ultimoBarrido = d return barrido(e, d) end
Combate.efecto = function(tipo, cerca, d)
	if tipo == "gesto" and d.gesto == "cerco" then ultimoCerco = d end
	return efecto(tipo, cerca, d)
end

-- ===== su cuerpo =====
quieto() sitio(uno, 26, 4) sitio(dos, 26, -4)
M.avanzar(3.5)
local cuerpo = cuerpoDe(uno, "JefeFaraon")
revisar("Su modelo llega completo", cuerpo ~= nil and cuerpo:FindFirstChild("PalmaD", true) ~= nil and cuerpo:FindFirstChild("Cayado", true) ~= nil)
local function seVen(fase, de)
	local hay, van = 0, 0
	for _, z in M.modulo("ServerScriptService/Juego/Fichas").JefeFaraon.piezas do
		if z.fase == fase then
			hay += 1
			local p = (de or cuerpo):FindFirstChild(z.n, true)
			if p and p:IsDescendantOf(M.workspace) and p.Transparency < 0.5 then van += 1 end
		end
	end
	return van / hay
end
revisar("Con la máscara entera: tiene barba y no se ven ni el cráneo ni los vasos", seVen(1) == 1 and seVen(2) == 0, `{seVen(1)} y {seVen(2)}`)
local function medidas()
	local bajo, alto = 1e9, -1e9
	for _, p in cuerpo:GetDescendants() do
		if p:IsA("BasePart") and p:IsDescendantOf(M.workspace) then bajo, alto = math.min(bajo, p.Position.Y - p.Size.Y / 2), math.max(alto, p.Position.Y + p.Size.Y / 2) end
	end
	return bajo, alto
end
local bajo, alto = medidas()
revisar("Flota: nada suyo toca el piso, y mide lo que dice Config", bajo > 0.8 and alto - bajo > 17 and alto - bajo < 27, string.format("de %.1f a %.1f", bajo, alto))
local function asoma() -- cuánto sale el corazón del pecho
	local c, p = cuerpo:FindFirstChild("Corazon", true), cuerpo:FindFirstChild("Pecho", true)
	return (c.Position - p.Position).Magnitude
end
local cerrado = asoma()

-- ===== gancho del pastor =====
sanos() quieto() sitio(uno, 26, 0) sitio(dos, 26, 7)
M.avanzar(0.3)
lanzar("calma", 1)
M.avanzar(0.8)
revisar("El gancho no pega mientras avisa", #golpes == 0, #golpes)
M.avanzar(0.25)
revisar("Cae a los 0.9 s en quien sigue en el carril, y no en quien está a un lado", cuantos(uno) == 1 and cuantos(dos) == 0 and math.abs(primero(uno) - 0.9) < 0.08, `{cuantos(uno)} y {cuantos(dos)}, a los {seg(primero(uno))} s`)
M.avanzar(0.2)
revisar("Lo arrastra hacia él, pero no lo deja encima", lejos(uno) < 18 and lejos(uno) > 6, `quedó a {seg(lejos(uno))}`)
local punta = cuerpo:FindFirstChild("Cayado", true).Position
revisar("En pantalla el cayado está tendido sobre el carril", math.abs(punta.Z - C.Z) < 5 and punta.X > C.X + 4 and punta.Y < 9, `{seg(punta.X - C.X)}, {seg(punta.Y)}, {seg(punta.Z - C.Z)}`)
sitio(uno, 10, 0) sitio(dos, 10, 12)
M.avanzar(0.7)
revisar("Un segundo después el mayal azota frente al pecho", cuantos(uno, 1.75, 1.95) == 1 and cuantos(dos, 1.75, 1.95) == 0, `{cuantos(uno, 1.75, 1.95)} y {cuantos(dos, 1.75, 1.95)}`)
sitio(uno, 40, 40) sitio(dos, 40, 44)
M.avanzar(3)
-- esquivarlo: salirse del carril caminando
sanos() quieto() sitio(uno, 26, 0) sitio(dos, 60, 50)
M.avanzar(0.3)
lanzar("calma", 1)
M.avanzar(0.35)
robots[uno].destino = C + v3(26, 0, 14)
M.avanzar(0.75)
robots[uno].destino = nil
revisar("Quien se sale del carril caminando no recibe el gancho", cuantos(uno, 0, 1.1) == 0, cuantos(uno, 0, 1.1))
sitio(uno, 40, 40)
M.avanzar(3.5)
-- a quien jala le queda tiempo de quitarse del mayal: reacciona un tercio de segundo después y sale de lado, sin esquivar
for _, x in { 16, 20, 28 } do
	sanos() quieto() sitio(uno, x, 0) sitio(dos, 60, 50)
	M.avanzar(0.3)
	lanzar("calma", 1)
	M.avanzar(1.25)
	local jalado = cuantos(uno, 0, 1.1)
	robots[uno].cerca = 0
	robots[uno].destino = v3(raiz(uno).Position.X, 0, C.Z + 12)
	M.avanzar(0.75)
	local fuertes = 0
	for _, g in golpes do if g.j == uno and g.t > 1.5 and g.dano > m.info.dano * 2 then fuertes += 1 end end
	revisar(`A quien jala desde {x} le da tiempo de quitarse del mayal caminando`, jalado == 1 and fuertes == 0, `{jalado} gancho y {fuertes} mayal; quedó a {seg(plano(raiz(uno).Position - C).Magnitude)}`)
	robots[uno].destino = nil
	sitio(uno, 40, 40)
	M.avanzar(3.5)
end

-- ===== plaga de escarabajos =====
-- el tablero se centra en (-288, -256); las casillas miden 8
sanos() quieto() sitio(uno, 22, 8) sitio(dos, 38, 8) -- uno en casilla del segundo turno, dos también
M.avanzar(0.3)
lanzar("calma", 2)
M.avanzar(1.25)
revisar("En la primera oleada sólo pegan las casillas del primer turno", #golpes == 0, #golpes)
sitio(dos, 30, 8) -- brinca a la casilla de junto, que acaba de pegar
M.avanzar(0.7)
revisar("La segunda cae 0.7 s después en las otras: quien no se movió la recibe", cuantos(uno) == 1 and math.abs(primero(uno) - 1.8) < 0.08 and cuantos(dos) == 0, `{cuantos(uno)} a los {seg(primero(uno))} s; {cuantos(dos)}`)
sitio(dos, 38, 8) M.avanzar(0.7)
sitio(dos, 30, 8) M.avanzar(0.8)
revisar("Cambiando de casilla en cada oleada no te toca ninguna; parado, la mitad", cuantos(dos) == 0 and cuantos(uno) == 2, `{cuantos(dos)} y {cuantos(uno)}`)
M.avanzar(2)

-- ===== muro de arena =====
sanos() quieto() sitio(uno, 26, 0) sitio(dos, 26, 30)
M.avanzar(0.3)
lanzar("calma", 3)
M.avanzar(0.1)
local hueco = ultimoMuro.huecos[1]
revisar("El muro deja dos huecos de 7, uno a unos pasos de a quien mira", #ultimoMuro.huecos == 2 and math.abs(hueco[2] - hueco[1] - 7) < 0.01 and math.abs((hueco[1] + hueco[2]) / 2) <= 10.6, seg((hueco[1] + hueco[2]) / 2))
sitio(dos, 26, (hueco[1] + hueco[2]) / 2) -- la derecha del muro es +Z
M.avanzar(2.05)
revisar("Le pega a quien se queda enfrente cuando llega a él, y pasa de largo por el hueco", cuantos(uno) == 1 and cuantos(dos) == 0 and math.abs(primero(uno) - (1.2 + 18 / 22)) < 0.15, `{cuantos(uno)} a los {seg(primero(uno))} s; {cuantos(dos)}`)
revisar("Después del muro queda con la guardia abierta…", m.raiz:GetAttribute("Abierto") == true)
M.avanzar(0.7)
local abierto = asoma()
revisar("…y en pantalla se le abren las costillas y asoma el corazón", abierto - cerrado > 1.2, `{seg(cerrado)} → {seg(abierto)}`)
M.avanzar(1.6)
revisar("A los 2 s se cierra", m.raiz:GetAttribute("Abierto") ~= true and asoma() - cerrado < 0.6, seg(asoma()))

-- ===== sellos del juicio =====
sanos() quieto() sitio(uno, 26, 0) sitio(dos, 26, 10)
M.avanzar(0.3)
lanzar("calma", 5)
M.avanzar(0.4)
robots[dos].destino = C + v3(62, 0, 22) -- corre sin parar: ninguna tanda lo alcanza
M.avanzar(0.8)
revisar("Los sellos no pegan mientras avisan", #golpes == 0, #golpes)
M.avanzar(0.25)
revisar("El sello estalla bajo quien se quedó parado, a los 1.3 s", cuantos(uno) >= 1 and math.abs(primero(uno) - 1.3) < 0.08, `{cuantos(uno)} a los {seg(primero(uno))} s`)
sitio(uno, 60, -40)
M.avanzar(1.4)
robots[dos].destino = nil
revisar("Corriendo se libran las tres tandas", cuantos(dos) == 0, cuantos(dos))
M.avanzar(0.4)
revisar("Después de los sellos también queda abierto", m.raiz:GetAttribute("Abierto") == true)
M.avanzar(2.5)

-- ===== la máscara se parte =====
quieto() sitio(uno, 30, 6) sitio(dos, 30, -6) M.avanzar(0.5)
for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end
local function herir(dano)
	servidor(function() pega(J.estado(uno).entidad, m.entidad, dano, { familia = "Lanza", rareza = 1, fuerza = 1 }) end)
end
while m.raiz:GetAttribute("Vida") > m.raiz:GetAttribute("VidaMax") * 0.48 do herir(150) M.avanzar(0.1) end
m.listo = 0
local inicio = M.tiempo()
while m.raiz:GetAttribute("Fase") ~= 2 and M.tiempo() - inicio < 5 do M.avanzar(0.05) end
revisar("A media vida, después de 1.2 s de silencio, se parte la máscara", m.fase == 2 and m.raiz:GetAttribute("Fase") == 2)
m.listo = 1e9
M.avanzar(0.15)
revisar("En ese instante aparecen el cráneo y los vasos y se cae la barba", seVen(2) == 1 and seVen(1) == 0, `{seVen(2)} y {seVen(1)}`)
local antes = m.raiz:GetAttribute("Vida")
herir(300) M.avanzar(0.2)
revisar("Mientras se transforma no se le puede pegar", m.raiz:GetAttribute("Vida") == antes)
M.avanzar(2.2)
herir(300) M.avanzar(0.2)
revisar("Al terminar (3.4 s) ya se le puede pegar", m.raiz:GetAttribute("Vida") < antes)
revisar("La cobra despierta con el cráneo", type(m.raiz:GetAttribute("Cobra")) == "number")
local tarde = M.entrar("Caro")
robot(tarde) M.avanzar(2)
J.estado(tarde).entidad.invulnerable = 1e9
teletransportar(tarde, C.X + 34, C.Z + 20) M.avanzar(2.5)
local suyo = cuerpoDe(tarde, "JefeFaraon")
revisar("Quien llega a media pelea ya lo ve con el cráneo afuera", suyo ~= nil and seVen(2, suyo) == 1 and seVen(1, suyo) == 0)
teletransportar(tarde, 0, 20)
M.avanzar(1)

-- ===== mordida de la cobra =====
sanos() quieto() sitio(uno, 14, 0) sitio(dos, 30, 0)
M.avanzar(0.3)
servidor(function() t0 = M.tiempo() m.raiz:SetAttribute("Cobra", M.tiempo()) m.raiz:SetAttribute("CobraCerca", 0) end)
M.avanzar(0.5)
revisar("La cobra no muerde mientras avisa", #golpes == 0, #golpes)
M.avanzar(0.3)
revisar("Muerde al más cercano a los 0.6 s, y sólo a él", cuantos(uno) == 1 and cuantos(dos) == 0 and math.abs(primero(uno) - 0.63) < 0.1, `{cuantos(uno)} a los {seg(primero(uno))} s; {cuantos(dos)}`)
M.avanzar(1.35)
sanos() -- la siguiente avisa dos segundos después de la primera: un paso al lado basta
sitio(uno, 14, 6)
M.avanzar(0.65)
revisar("Vuelve a morder cada 2 s; quien da un paso al lado se libra", cuantos(uno) == 0, cuantos(uno))
quieto()
M.avanzar(1.5)

-- ===== cerco de los cuatro =====
sanos() quieto() sitio(uno, 26, 0) sitio(dos, 34, 0)
M.avanzar(0.3)
lanzar("furia", 3, true)
M.avanzar(0.1)
local centro = ultimoCerco.centro
local dentro, salta = uno, dos
if plano(raiz(dos).Position - centro).Magnitude < 3 then dentro, salta = dos, uno end
revisar("El cerco se centra en un jugador", plano(raiz(dentro).Position - centro).Magnitude < 3 and math.abs(plano(raiz(salta).Position - centro).Magnitude - 8) < 2)
local function hasta(t) while M.tiempo() - t0 < t do M.avanzar(0.03) end end
hasta(1.35)
revisar("Los vasos caen en las esquinas: adentro no pegan", #golpes == 0, #golpes)
local vaso = cuerpo:FindFirstChild("Canopo1", true).Position
revisar("En pantalla cada vaso está en su esquina, en el piso", math.abs(math.abs(vaso.X - centro.X) - 14) < 1.5 and math.abs(math.abs(vaso.Z - centro.Z) - 14) < 1.5 and vaso.Y < 6, `{seg(vaso.X - centro.X)}, {seg(vaso.Y)}, {seg(vaso.Z - centro.Z)}`)
hasta(2.45) -- el rayo está por llegar a quien está a 8 del centro: salta
local parado = raiz(salta).CFrame
while M.tiempo() - t0 < 3.05 do
	raiz(salta).CFrame = parado + v3(0, 3.6, 0)
	M.avanzar(0.03)
end
raiz(salta).CFrame = parado
hasta(3.3)
revisar("El rayo se salta: a los 3.3 s todavía no le ha pegado a nadie", #golpes == 0, #golpes)
vaso = cuerpo:FindFirstChild("Canopo1", true).Position
revisar("En pantalla los vasos van por donde va el rayo que pega", math.abs(math.abs(vaso.X - centro.X) - 4.5) < 1.2 and math.abs(math.abs(vaso.Z - centro.Z) - 4.5) < 1.2, `{seg(vaso.X - centro.X)}, {seg(vaso.Z - centro.Z)}`)
hasta(3.56)
revisar("Al juntarse (3.5 s) truena lo de en medio: le pega a quien se quedó y no a quien saltó el rayo", cuantos(dentro, 3.3, 3.56) == 1 and cuantos(salta, 0, 3.56) == 0, `{cuantos(dentro, 3.3, 3.56)} y {cuantos(salta, 0, 3.56)}`)
hasta(4.3)
revisar("Sin sus vasos queda con la guardia abierta", m.raiz:GetAttribute("Abierto") == true and asoma() - cerrado > 1, seg(asoma()))
sitio(uno, 50, 40) sitio(dos, 50, 44)
M.avanzar(3.5)

-- ===== juicio del cráneo =====
sanos() quieto() sitio(uno, 12, 0) sitio(dos, -40, 0) -- uno enfrente; dos a su espalda
M.avanzar(0.3)
lanzar("furia", 6, true)
M.avanzar(0.8)
local b = ultimoBarrido
revisar("Se aleja antes de barrer, y el barrido sale de donde quedó", b ~= nil and b.pos.X < C.X - 5 and b.r0 == 12 and b.r1 == 34 and b.angulo == 90, b and seg(b.pos.X - C.X))
M.avanzar(0.8)
revisar("El rayo no quema mientras avisa", #golpes == 0, #golpes)
M.avanzar(1.9)
revisar("Quema a quien se queda en medio del arco justo cuando pasa por ahí, y nada a quien está a su espalda", cuantos(uno) >= 1 and cuantos(dos) == 0 and math.abs(primero(uno) - 2.5) < 0.25, `{cuantos(uno)} a los {seg(primero(uno))} s; {cuantos(dos)}`)
M.avanzar(0.2)
revisar("Después del juicio queda abierto", m.raiz:GetAttribute("Abierto") == true)
M.avanzar(2.5)
-- esquivarlo: pegado a él no llega (ahí muerde la cobra)
sanos() quieto() sitio(uno, 12, 0) sitio(dos, 60, 50)
M.avanzar(0.3)
lanzar("furia", 6, true)
M.avanzar(0.9)
robots[uno].destino = v3(ultimoBarrido.pos.X + 8, 0, ultimoBarrido.pos.Z)
M.avanzar(2.6)
robots[uno].destino = nil
local quemado = 0
for _, g in golpes do if g.j == uno and g.dano > 60 then quemado += 1 end end
revisar("Corriendo hacia él se libra el rayo", quemado == 0, quemado)
sitio(uno, 40, 40)
M.avanzar(3)

-- ===== la pelea completa, con sus dos fases y su final =====
Config.Enemigos.JefeFaraon.velocidad = rapido
for _, j in equipo do J.estado(j).entidad.invulnerable = 0 hum(j).Health = hum(j).MaxHealth end
sitio(uno, 30, 6) sitio(dos, 30, -6)
m.raiz:SetAttribute("Cobra", M.tiempo() + 2)
m.listo = 0
local cayo, segundos, muertes = peleaDeJefe("JefeFaraon", equipo, 300)
revisar("La pelea completa termina", cayo, `{segundos} s, {muertes} muertes`)
M.avanzar(12)
revisar("Su cuerpo se deshace y no deja nada tirado", cuerpoDe(uno, "JefeFaraon") == nil)
local tropiezos = {}
for _, a in M.avisos do if string.find(a, "[jefe]", 1, true) then table.insert(tropiezos, a) end end
revisar("Ninguna pantalla tropezó con su guion", #tropiezos == 0 and #M.errores == 0, tropiezos[1] or M.errores[1])
fin()
