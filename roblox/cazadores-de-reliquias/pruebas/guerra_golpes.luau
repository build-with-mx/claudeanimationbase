-- El Señor de la Guerra, golpe por golpe: que cada uno pegue cuando se ve pegar, que se esquive como se ve que se esquiva,
-- que sus picos lo hagan estrellarse y que nada de lo que deja (picos, escudo) se quede tirado.
M.ponerModelos({ JefeGuerra = piezasDe("JefeGuerra") })
M.iniciar(FUENTES)
M.sinPrisa()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeGuerra
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 20, if i == 1 then { "Martillo|4", "Rayo|4" } else { "Lanza|4", "Hielo|4" }, 22, 1) end
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeGuerra" then m = x end end
local C = v3(306, 0, -260)
local DANO = Config.Enemigos.JefeGuerra.dano
local rapido = Config.Enemigos.JefeGuerra.velocidad
Config.Enemigos.JefeGuerra.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
local function quieto() m.pos, m.mira, m.ocupado, m.carga, m.listo = v3(C.X, m.pos.Y, C.Z), v3(0, 0, 1), 0, nil, 1e9 end
local function sitio(j, x, z) robots[j].destino = nil teletransportar(j, C.X + x, C.Z + z) end
-- cada golpe que el servidor le da a alguien
local golpes, pega = {}, Combate.golpear
Combate.golpear = function(a, b, dano, golpe)
	if b.jugador and a == m.entidad then table.insert(golpes, { j = b.jugador, t = M.tiempo(), dano = dano }) end
	return pega(a, b, dano, golpe)
end
local function cuantos(j) local n = 0 for _, g in golpes do if g.j == j then n += 1 end end return n end
local function primero(j) for _, g in golpes do if g.j == j then return g end end return nil end
local function sanos()
	for _, j in equipo do hum(j).Health = hum(j).MaxHealth J.estado(j).entidad.invulnerable = 0 end
	golpes = {}
end
local function nadie() for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end end
-- Lanza uno de sus ataques mirando a `x, z` (medido desde el centro de su arena) y devuelve cuándo empezó.
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
-- Manso: por su cuenta no ataca (su plan queda en blanco), para lanzarle los ataques de uno en uno.
local function manso(si)
	for lista, ataques in suyos do
		for i, f in ataques do Plan[lista][i] = if si then function(a, _, ahora) a.ocupado = ahora + 0.2 end else f end
	end
end
manso(true)
local function lanza(lista, i, x, z, furia)
	servidor(function() suyos[lista][i](m, C + v3(x, 0, z), M.tiempo(), furia or false) end)
	return M.tiempo()
end
local function hasta(t0, seg) local falta = t0 + seg - M.tiempo() if falta > 0 then M.avanzar(falta) end end
-- lo que la pantalla de `j` tiene dibujado fuera del cuerpo (picos, escudo tirado)
local function sueltos(j, nombre)
	local n = 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, p in f:GetChildren() do if p.Name == nombre then n += 1 end end
		end
	end
	return n
end
local function pieza(n)
	local c = cuerpoDe(uno, "JefeGuerra")
	local p = c and c:FindFirstChild(n, true)
	return if p and p:IsDescendantOf(M.workspace) then p else nil
end
local function abierto() return m.raiz:GetAttribute("Abierto") == true end
local function f1(x) return string.format("%.1f", x) end

-- ===== su cuerpo =====
quieto() nadie() sitio(uno, 6, 34) sitio(dos, -6, 34)
M.avanzar(3.5)
local cuerpo = cuerpoDe(uno, "JefeGuerra")
revisar("Su modelo llega completo", cuerpo ~= nil and pieza("Filo5") ~= nil and pieza("Escudo") ~= nil)
revisar("El pico de muestra no se ve: sólo es el molde", pieza("Pico") == nil and sueltos(uno, "Pico") == 0)
revisar("Con escudo y sin brazos de sombra", pieza("Escudo") ~= nil and pieza("FantasmaBrazoD") == nil)
local bajo, alto = 1e9, -1e9
for _, p in cuerpo:GetDescendants() do
	if p:IsA("BasePart") and p:IsDescendantOf(M.workspace) then bajo, alto = math.min(bajo, p.Position.Y), math.max(alto, p.Position.Y) end
end
revisar("Mide lo que dice Config, con los pies en el piso", bajo > 0 and bajo < 4 and alto > 16 and alto < 26, `de {f1(bajo)} a {f1(alto)}`)
local pie = pieza("PieD").Position
M.avanzar(1.2)
revisar("Parado no se le resbalan los pies", (pieza("PieD").Position - pie).Magnitude < 0.05, f1((pieza("PieD").Position - pie).Magnitude))

-- ===== camina: el pie apoyado no se desliza =====
Config.Enemigos.JefeGuerra.velocidad = rapido
m.listo = 1e9
sitio(uno, 0, 55) sitio(dos, 4, 55)
servidor(function() m.pos = v3(C.X, m.pos.Y, C.Z - 30) end)
M.avanzar(1.5)
local plantado, pasos, antes = 0, 0, { D = pieza("PieD").Position, I = pieza("PieI").Position }
local quietos = { D = 0, I = 0 }
for _ = 1, 40 do
	M.avanzar(0.05)
	for _, q in { "D", "I" } do
		local p = pieza("Pie" .. q).Position
		local d = plano(p - antes[q]).Magnitude
		if d < 0.03 and p.Y < 3 then
			quietos[q] += 1
			plantado += 1
		elseif quietos[q] > 0 then
			quietos[q] = 0
			pasos += 1
		end
		antes[q] = p
	end
end
revisar("Al caminar planta los pies: no patina", plantado >= 20 and pasos >= 2, `{plantado} cuadros con un pie clavado, {pasos} pasos`)
Config.Enemigos.JefeGuerra.velocidad = 0

-- ===== tajo de media luna =====
quieto() sanos() sitio(uno, 0, 20) sitio(dos, 0, 4)
M.avanzar(1.2)
local t0 = lanza("calma", 1, 0, 20)
hasta(t0, 0.8)
revisar("El tajo no pega mientras avisa", #golpes == 0, #golpes)
hasta(t0, 1.02)
local filo = pieza("Filo5").Position
revisar("El tajo pega al de enfrente y no al que está pegado a sus botas", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
revisar("…cuando la espada pasa a ras del piso", filo.Y < 7 and primero(uno) ~= nil and math.abs(primero(uno).t - t0 - 0.85) < 0.12, `punta a {f1(filo.Y)} de alto`)
revisar("…y no quita más de media vida", primero(uno) ~= nil and primero(uno).dano < hum(uno).MaxHealth * 0.45, primero(uno) and `{primero(uno).dano} de {hum(uno).MaxHealth}`)
-- ===== …y si sigues cerca, encadena el pisotón =====
sitio(uno, 0, 44)
golpes = {}
hasta(t0, 1.88)
revisar("Después del tajo levanta la pierna: todavía no pisa", #golpes == 0 and m.ocupado > M.tiempo(), #golpes)
hasta(t0, 2.3)
revisar("El que se escondió junto a sus botas se lleva el pisotón", cuantos(dos) == 1 and cuantos(uno) == 0 and math.abs(primero(dos).t - t0 - 1.95) < 0.12, `{cuantos(dos)} y {cuantos(uno)}`)
M.avanzar(1.5)
quieto() sanos() sitio(uno, 0, 20) sitio(dos, 12, -14)
M.avanzar(0.3)
t0 = lanza("calma", 1, 0, 20)
hasta(t0, 0.6)
sitio(uno, 0, 30) -- se sale por el fondo
hasta(t0, 1.3)
revisar("Del tajo se sale corriendo hacia atrás, y a su espalda no llega", #golpes == 0, #golpes)
sitio(dos, 40, -30)
hasta(t0, 2.8)
revisar("Si todos se alejaron no pisa: se endereza y sigue", #golpes == 0 and m.ocupado < M.tiempo(), #golpes)

-- ===== las grietas del pisotón =====
quieto() sanos() sitio(uno, 0, 40) sitio(dos, 20, 40)
M.avanzar(0.3)
t0 = lanza("calma", 1, 0, 40)
hasta(t0, 1.1)
sitio(uno, 0, 22) sitio(dos, 5.95, 22.2) -- uno sobre la grieta de enfrente, el otro entre dos grietas
hasta(t0, 2.05)
revisar("La grieta todavía no llega a media distancia cuando pisa", #golpes == 0, #golpes)
hasta(t0, 2.65)
revisar("La grieta revienta por tramos y entre dos grietas no pasa nada", cuantos(uno) == 1 and cuantos(dos) == 0 and math.abs(primero(uno).t - t0 - 2.15) < 0.12, `{cuantos(uno)} y {cuantos(dos)}`)
hasta(t0, 3.1)
revisar("Luego truena otra vez por los huecos, y a quien ya le dio no le hace nada", cuantos(uno) == 1 and cuantos(dos) == 1 and math.abs(primero(dos).t - t0 - 2.8) < 0.12, `{cuantos(uno)} y {cuantos(dos)}`)
M.avanzar(1.5)
quieto() sanos() sitio(uno, 0, 40) sitio(dos, 20, 40)
M.avanzar(0.3)
t0 = lanza("calma", 1, 0, 40)
hasta(t0, 1.1)
sitio(uno, 0, 9) -- dentro del cuadro y sobre el primer tramo de una grieta
hasta(t0, 2.7)
revisar("Junto a su pie pega una sola vez (cuadro y grieta no se suman)", cuantos(uno) == 1 and cuantos(dos) == 0 and math.abs(primero(uno).t - t0 - 1.95) < 0.12, `{cuantos(uno)} y {cuantos(dos)}`)
M.avanzar(1.5)

-- ===== juicio de obsidiana =====
quieto() sanos() sitio(uno, -2, 31) sitio(dos, 6, 31) -- la cruz nace en (-2, 11): uno en su brazo largo, el otro fuera
M.avanzar(0.3)
t0 = lanza("calma", 4, 0, 30)
hasta(t0, 1.1)
revisar("El juicio no pega ni abre su guardia mientras alza la espada", #golpes == 0 and not abierto(), #golpes)
hasta(t0, 1.4)
filo = pieza("Filo5").Position
revisar("La cruz pega en su brazo y no fuera", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
revisar("La espada queda clavada donde nace la cruz", plano(filo - (C + v3(-2, 0, 11))).Magnitude < 5 and filo.Y < 5, `a {f1(plano(filo - (C + v3(-2, 0, 11))).Magnitude)} y {f1(filo.Y)} de alto`)
revisar("Brotan sus picos, uno por cuadro", sueltos(uno, "Pico") == 16, sueltos(uno, "Pico"))
hasta(t0, 2.45)
local sigue = pieza("Filo5").Position
revisar("Sigue atorada, y él con la guardia abierta, al menos 1.2 s", abierto() and (sigue - filo).Magnitude < 2.5, f1((sigue - filo).Magnitude))
hasta(t0, 3.1)
revisar("…y luego la saca y cierra la guardia", not abierto())

-- ===== se estrella con su propio pico =====
sanos() sitio(uno, -2, 8) sitio(dos, -2, 34) -- uno antes del pico; el otro detrás de los picos
hasta(t0, 3.7)
m.ocupado = 0
local t1 = lanza("calma", 2, -2, 34)
hasta(t1, 0.9)
revisar("El ariete avisa su carril sin moverse", plano(m.pos - C).Magnitude < 0.5 and #golpes == 0, f1(plano(m.pos - C).Magnitude))
hasta(t1, 1.6)
local corrio = plano(m.pos - C).Magnitude
revisar("Corre hasta su pico y ahí se estrella", corrio > 9 and corrio < 16, f1(corrio))
revisar("Al de antes del pico se lo lleva; el que se puso detrás de los picos se salva", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
revisar("Estrellado queda con la guardia abierta", abierto())
local suyo = cuerpoDe(uno, "JefeGuerra")
revisar("En pantalla su cuerpo llegó hasta ahí", suyo ~= nil and plano(suyo:FindFirstChild("Cadera", true).Position - m.pos).Magnitude < 6, suyo and f1(plano(suyo:FindFirstChild("Cadera", true).Position - m.pos).Magnitude))
revisar("El pico con el que chocó se rompe", sueltos(uno, "Pico") < 16 and sueltos(uno, "Pico") > 0, sueltos(uno, "Pico"))
hasta(t1, 3.4)
revisar("Aturdido 2.5 s", abierto())
hasta(t1, 4.1)
revisar("…y se repone", not abierto())
hasta(t0, 8.2)
revisar("Los picos se hunden solos a los 6 s", sueltos(uno, "Pico") == 0 and sueltos(dos, "Pico") == 0, `{sueltos(uno, "Pico")} y {sueltos(dos, "Pico")}`)

-- ===== un pico de la orilla del carril no lo detiene =====
quieto() sanos() sitio(uno, -2, 40) sitio(dos, 30, 40)
M.avanzar(0.6)
t0 = lanza("calma", 4, 0, 30)
hasta(t0, 0.9)
sitio(uno, 30, 44) -- se sale de la cruz
hasta(t0, 3.7)
sitio(uno, 5, 40) -- el carril hacia aquí roza los picos, no les da de lleno
m.ocupado = 0
t1 = lanza("calma", 2, 5, 40)
hasta(t1, 1.9)
revisar("A los picos de la orilla los atropella y sigue de largo", plano(m.pos - C).Magnitude > 40 and cuantos(uno) == 1 and not abierto(), f1(plano(m.pos - C).Magnitude))
revisar("…y los que pisó se rompen", sueltos(uno, "Pico") < 16, sueltos(uno, "Pico"))
hasta(t0, 8.4)

-- ===== ariete sin picos =====
quieto() sanos() sitio(uno, 0, 40) sitio(dos, 10, 20)
M.avanzar(1.2)
t0 = lanza("calma", 2, 0, 40)
hasta(t0, 0.95)
revisar("Antes de arrancar no pega", #golpes == 0, #golpes)
hasta(t0, 1.85)
corrio = plano(m.pos - C).Magnitude
revisar("Sin pico corre su carril entero en 0.7 s", corrio > 44 and corrio < 48, f1(corrio))
revisar("Se lleva al del carril y no al de junto", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
hasta(t0, 2.4)
revisar("El remate del escudo no vuelve a pegarle al que ya se llevó", cuantos(uno) == 1, cuantos(uno))
M.avanzar(1)
quieto() sanos() sitio(uno, 0, 40) sitio(dos, 7.5, 52)
M.avanzar(1.2)
t0 = lanza("calma", 2, 0, 40)
hasta(t0, 0.9)
sitio(uno, 14, 30) -- se quita del carril
hasta(t0, 1.8)
revisar("Del carril se sale a un lado; el remate todavía no cae", #golpes == 0, #golpes)
hasta(t0, 2.3)
revisar("El remate pega a quien esperó junto a donde frena", cuantos(dos) == 1 and cuantos(uno) == 0, `{cuantos(dos)} y {cuantos(uno)}`)
M.avanzar(1)
-- arrinconado contra la orilla no embiste
sanos()
servidor(function() m.pos, m.mira, m.ocupado = v3(C.X, m.pos.Y, C.Z + 46), v3(0, 0, 1), 0 end)
sitio(uno, 0, 56) sitio(dos, 20, 20)
M.avanzar(0.3)
t0 = lanza("calma", 2, 0, 56)
hasta(t0, 1.2)
revisar("Sin carril por delante no embiste: pisa", plano(m.pos - (C + v3(0, 0, 46))).Magnitude < 0.5 and cuantos(uno) == 1, `se movió {f1(plano(m.pos - (C + v3(0, 0, 46))).Magnitude)}, {cuantos(uno)} golpes`)
M.avanzar(1.5)

-- ===== lo pendiente de una pelea que se reinició =====
quieto() sanos() sitio(uno, -2, 31) sitio(dos, 0, 12)
M.avanzar(0.3)
lanza("calma", 4, 0, 30)
lanza("calma", 1, 0, 12)
M.avanzar(0.3)
m.pelea += 1
M.avanzar(3)
revisar("Si la pelea vuelve a empezar, lo que dejó a medias ya no pega ni lo abre", #golpes == 0 and not abierto(), #golpes)
quieto() sitio(uno, 14, 30) sitio(dos, 14, 34)
t0 = lanza("calma", 2, -2, 34)
hasta(t0, 2)
revisar("…y ya no se acuerda de los picos de antes", plano(m.pos - C).Magnitude > 30, f1(plano(m.pos - C).Magnitude))
M.avanzar(6)

-- ===== se transforma una vez =====
quieto() nadie() sitio(uno, 6, 34) sitio(dos, -6, 34) M.avanzar(0.5)
local function herir(dano)
	servidor(function() pega(J.estado(uno).entidad, m.entidad, dano, { familia = "Lanza", rareza = 1, fuerza = 1 }) end)
end
while m.raiz:GetAttribute("Vida") > m.raiz:GetAttribute("VidaMax") * 0.48 do herir(300) M.avanzar(0.1) end
m.listo = 0
t0 = M.tiempo()
while m.fase == 1 and M.tiempo() - t0 < 4 do M.avanzar(0.1) end
revisar("A media vida se transforma", m.fase == 2)
t0 = M.tiempo()
M.avanzar(0.8)
local vida = m.raiz:GetAttribute("Vida")
herir(300) M.avanzar(0.2)
revisar("Mientras cambia no se le puede pegar", m.raiz:GetAttribute("Vida") == vida)
m.listo = 1e9
hasta(t0, 3.1)
revisar("Su transformación dura sus 3.2 s completos", m.ocupado > t0 + 3.1 and m.raiz:GetAttribute("Fase") == 2, f1(m.ocupado - t0))
hasta(t0, 3.8)
revisar("Ya sin escudo, con el látigo y los brazos de sombra", pieza("Escudo") == nil and pieza("FantasmaBrazoD") ~= nil and pieza("FantasmaBrazoD").Transparency < 0.9 and pieza("Fuego3") ~= nil)
revisar("El escudo queda tirado, uno solo", sueltos(uno, "Escudo") == 1 and sueltos(dos, "Escudo") == 1, `{sueltos(uno, "Escudo")} y {sueltos(dos, "Escudo")}`)
local tarde = M.entrar("Caro")
robot(tarde) M.avanzar(2)
J.estado(tarde).entidad.invulnerable = 1e9
teletransportar(tarde, C.X + 10, C.Z + 40) M.avanzar(2.5)
local visto = cuerpoDe(tarde, "JefeGuerra")
local brazo = visto and visto:FindFirstChild("FantasmaBrazoD", true)
local escudo = visto and visto:FindFirstChild("Escudo", true)
revisar("Quien llega a media pelea ya lo ve transformado y con el escudo tirado", brazo ~= nil and brazo:IsDescendantOf(M.workspace) and (escudo == nil or not escudo:IsDescendantOf(M.workspace)) and sueltos(tarde, "Escudo") == 1, sueltos(tarde, "Escudo"))
teletransportar(tarde, 0, 20)
M.avanzar(0.5)

-- ===== látigo en círculo =====
quieto() sanos() sitio(uno, 0, 20) sitio(dos, 0, 5)
M.avanzar(0.6)
t0 = lanza("furia", 4, 0, 5, true)
hasta(t0, 1.05)
revisar("El látigo no pega mientras lo hace girar sobre su cabeza", #golpes == 0, #golpes)
hasta(t0, 1.85)
revisar("La vuelta pega una vez al que se queda en la corona y no al que espera pegado a él", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
hasta(t0, 2.3)
revisar("Al recogerlo le pega al que se quedó pegado", cuantos(dos) == 1 and cuantos(uno) == 1, `{cuantos(dos)} y {cuantos(uno)}`)
revisar("Enredado en su látigo abre la guardia", abierto())
hasta(t0, 3.6)
revisar("…1.2 s", not abierto())
quieto() sanos() sitio(uno, 0, 20) sitio(dos, 0, 5)
M.avanzar(0.6)
t0 = lanza("furia", 4, 0, 5, true)
hasta(t0, 1.05)
raiz(uno).CFrame = raiz(uno).CFrame + v3(0, 5.5, 0) -- lo brinca
hasta(t0, 1.7)
raiz(uno).CFrame = raiz(uno).CFrame - v3(0, 5.5, 0)
sitio(dos, 0, 22) -- ya pasó el látigo: se aleja antes de que lo recoja
hasta(t0, 2.4)
revisar("El látigo se brinca, y del recogido se sale a tiempo", #golpes == 0, #golpes)
M.avanzar(1.5)
-- de lejos no gira: pisa
quieto() sanos() sitio(uno, 0, 22) sitio(dos, 40, 0)
M.avanzar(0.3)
t0 = lanza("furia", 4, 0, 22, true)
hasta(t0, 1.2)
revisar("Si estás lejos para el círculo, pisa y te manda las grietas", cuantos(uno) == 1 and math.abs(primero(uno).t - t0 - 0.9) < 0.12, cuantos(uno))
M.avanzar(1.5)

-- ===== tijera espectral =====
quieto() sanos() sitio(uno, 0, 40) sitio(dos, 30, 0)
M.avanzar(0.6)
t0 = lanza("furia", 2, 0, 40, true)
hasta(t0, 0.6)
revisar("La tijera deja caminar al cuerpo (casi no lo detiene)", m.ocupado < t0 + 0.7 and #golpes == 0, f1(m.ocupado - t0))
sitio(dos, 30, 6) -- entre los brazos de la equis
hasta(t0, 1.1)
revisar("La equis pega al que se quedó en su centro y no al que se metió entre sus brazos", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
sitio(dos, 34.5, 4.5) -- ahora entre los brazos de la cruz
hasta(t0, 1.7)
revisar("Medio segundo después la cruz, en el mismo lugar", cuantos(uno) == 2 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
M.avanzar(1.5)
revisar("Las hojas de sombra se van solas", sueltos(uno, "FantasmaEspadaD") + sueltos(uno, "FantasmaEspadaD_luz") == 0, sueltos(uno, "FantasmaEspadaD"))

-- ===== juicio doble =====
quieto() sanos() sitio(uno, 6.5, 19.5) sitio(dos, 14, 11) -- la cruz nace en (-2, 11): uno en un brazo de la equis; el otro en uno de la cruz
M.avanzar(0.6)
t0 = lanza("furia", 3, 0, 30, true)
hasta(t0, 1.45)
revisar("Juicio doble: primero la cruz", cuantos(dos) == 1 and cuantos(uno) == 0, `{cuantos(dos)} y {cuantos(uno)}`)
hasta(t0, 2.25)
revisar("…y 0.8 s después la equis", cuantos(uno) == 1 and abierto(), cuantos(uno))
hasta(t0, 3.25)
revisar("Con dos cruces su espada se queda atorada más tiempo", abierto())
hasta(t0, 4.6)

-- ===== tajo largo y revés =====
quieto() sanos() sitio(uno, 0, 27) sitio(dos, 0, 36)
M.avanzar(0.3)
t0 = lanza("furia", 1, 0, 27, true)
hasta(t0, 1.0)
revisar("Con el látigo el tajo llega a 32", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
sitio(uno, 0, 20)
hasta(t0, 1.4)
revisar("El revés avisa antes de volver", cuantos(uno) == 1, cuantos(uno))
hasta(t0, 1.8)
revisar("…y regresa por donde vino: pega otra vez a quien no se quitó", cuantos(uno) == 2 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
M.avanzar(6)

-- ===== quedarse lejos no te salva: el látigo, la cruz y las grietas se alargan hasta donde estás =====
quieto() sanos() sitio(uno, 0, 43) sitio(dos, 0, 54)
M.avanzar(0.6)
t0 = lanza("furia", 1, 0, 43, true)
hasta(t0, 0.7)
revisar("De lejos el látigo también avisa antes", #golpes == 0, #golpes)
hasta(t0, 1.0)
revisar("…y se alarga hasta donde estás; un poco más atrás ya no llega", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
M.avanzar(6)
quieto() sanos() sitio(uno, -2, 47) sitio(dos, 8, 47)
M.avanzar(0.6)
t0 = lanza("calma", 4, 0, 46)
hasta(t0, 1.4)
revisar("La cruz llega hasta donde estás, y a un lado no pasa nada", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
revisar("…con más picos en el brazo largo", sueltos(uno, "Pico") > 16 and sueltos(uno, "Pico") <= 20, sueltos(uno, "Pico"))
M.avanzar(8)
quieto() sanos() sitio(uno, 0, 43) sitio(dos, 12, 43)
M.avanzar(0.6)
t0 = lanza("furia", 4, 0, 43, true)
hasta(t0, 1.1)
revisar("Las grietas todavía van en camino", #golpes == 0, #golpes)
hasta(t0, 1.35)
revisar("…y llegan hasta donde estás; entre dos grietas no pasa nada", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
M.avanzar(3)

-- ===== nada pasa de media vida =====
local mayor = 0
for _, g in golpes do mayor = math.max(mayor, g.dano) end
revisar("Su golpe más fuerte (1.25 veces su daño) no llega a 45% de la vida de alguien de su nivel", mayor > 0 and mayor <= DANO * 1.25 + 0.01 and DANO * 1.25 < hum(uno).MaxHealth * 0.45, `{mayor} de {hum(uno).MaxHealth}`)

-- ===== la pelea completa y su final =====
Config.Enemigos.JefeGuerra.velocidad = rapido
manso(false)
M.salir(tarde)
sanos()
m.listo = 0
local cayo, segundos, muertes = peleaDeJefe("JefeGuerra", equipo, 300)
revisar("La pelea completa termina", cayo, `{segundos} s, {muertes} muertes`)
M.avanzar(12)
revisar("Su cuerpo se deshace", cuerpoDe(uno, "JefeGuerra") == nil)
revisar("No deja nada tirado: ni picos, ni escudo, ni hojas de sombra", sueltos(uno, "Pico") + sueltos(uno, "Pico_luz") + sueltos(uno, "Escudo") + sueltos(uno, "FantasmaEspadaD") + sueltos(uno, "Espada") == 0, `{sueltos(uno, "Pico")} picos, {sueltos(uno, "Escudo")} escudos, {sueltos(uno, "Espada")} espadas`)
local tropiezos = {}
for _, a in M.avisos do if string.find(a, "[jefe]", 1, true) then table.insert(tropiezos, a) end end
revisar("Ninguna pantalla tropezó con su guion", #tropiezos == 0, tropiezos[1])
fin()
