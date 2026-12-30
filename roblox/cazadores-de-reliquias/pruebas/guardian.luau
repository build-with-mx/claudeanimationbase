-- El Guardián de pixel art: su modelo, sus dos cuerpos, y que cada golpe pegue o se esquive tal como se ve.
M.ponerModelos({ JefePiedra = piezasDe("JefePiedra") })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefePiedra
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 10, if i == 1 then { "Martillo|2", "Rayo|2" } else { "Lanza|2", "Hielo|2" }, 9, 0) end
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefePiedra" then m = x end end
local C = v3(0, 0, -560)
local rapido = Config.Enemigos.JefePiedra.velocidad
Config.Enemigos.JefePiedra.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
local function quieto() m.pos, m.mira, m.ocupado, m.carga, m.listo = C, v3(0, 0, 1), 0, nil, 1e9 end
local function sitio(j, x, z) robots[j].destino = nil teletransportar(j, C.X + x, C.Z + z) end
-- cada golpe que el servidor le da a alguien
local golpes, pega = {}, Combate.golpear
Combate.golpear = function(a, b, dano, golpe)
	if b.jugador and a == m.entidad then table.insert(golpes, { j = b.jugador, t = M.tiempo(), dano = dano }) end
	return pega(a, b, dano, golpe)
end
local function cuantos(j) local n = 0 for _, g in golpes do if g.j == j then n += 1 end end return n end
local function sanos() for _, j in equipo do hum(j).Health = hum(j).MaxHealth end golpes = {} end

-- ===== su cuerpo =====
quieto() sitio(uno, 6, 34) sitio(dos, -6, 34)
M.avanzar(3.5)
local cuerpo = cuerpoDe(uno, "JefePiedra")
revisar("Su modelo llega completo", cuerpo ~= nil and cuerpo:FindFirstChild("PalmaD", true) ~= nil)
local function seVen(fase)
	local hay, van = 0, 0
	for _, z in M.modulo("ServerScriptService/Juego/Fichas").JefePiedra.piezas do
		if z.fase == fase then
			hay += 1
			local p = cuerpo:FindFirstChild(z.n, true)
			if p and p:IsDescendantOf(M.workspace) and p.Transparency < 0.5 then van += 1 end
		end
	end
	return van / hay
end
revisar("De pie: se ven sus piernas y no la brasa", seVen(1) == 1 and seVen(2) == 0, `{seVen(1)} y {seVen(2)}`)
local bajo, alto = 1e9, -1e9
for _, p in cuerpo:GetDescendants() do
	if p:IsA("BasePart") and p:IsDescendantOf(M.workspace) then bajo, alto = math.min(bajo, p.Position.Y), math.max(alto, p.Position.Y) end
end
revisar("Mide lo que dice Config, con los pies en el piso", bajo > 0 and bajo < 4 and alto > 18 and alto < 25, string.format("de %.1f a %.1f", bajo, alto))
-- la cámara de Ana, pegada a su puño: el puño se aclara para no taparle la pantalla y el resto del cuerpo se queda igual
local function claras()
	local si, no = 0, 0
	M.lanzarEn(uno, function()
		for _, p in cuerpo:GetDescendants() do
			if p:IsA("BasePart") and p:IsDescendantOf(M.workspace) then
				if p.LocalTransparencyModifier > 0.5 then si += 1 else no += 1 end
			end
		end
	end)
	return si, no
end
local lejos = claras()
M.camaraDe[uno] = function()
	local puno = cuerpo:FindFirstChild("PalmaD", true)
	return M.CFrame.lookAt(puno.Position + v3(0, 0, puno.Size.Z / 2 + 1.5), puno.Position + v3(0, 0, 60))
end
M.avanzar(0.6)
local si, no = claras()
revisar("Si su puño queda pegado a tu cámara se aclara él, no todo el cuerpo", lejos == 0 and si > 0 and no > si, `{lejos}; {si} claras y {no} no`)
do -- lo que se atraviesa entre la cámara y tú se aclara solo; y el blanco de los golpes no puede llenarte la pantalla
	local puno = cuerpo:FindFirstChild("PalmaD", true)
	local function velo(p) local v M.lanzarEn(uno, function() v = p.LocalTransparencyModifier end) return v end
	local estaba = raiz(uno).CFrame
	local medio = m.raiz.Position
	local fuera = plano(puno.Position - medio).Unit
	-- tú, del otro lado del puño, y la cámara enfrente: el resto del cuerpo queda a un lado
	local cruza = fuera:Cross(v3(0, 1, 0))
	local tu = puno.Position + cruza * 12
	teletransportar(uno, tu.X, tu.Z, true)
	M.camaraDe[uno] = function(r) return M.CFrame.lookAt(puno.Position + (puno.Position - r.Position).Unit * 15, r.Position) end
	M.avanzar(1)
	si, no = claras()
	revisar("Si su puño se atraviesa entre la cámara y tú se aclara él solo", velo(puno) > 0.6 and no > si, `{velo(puno)}; {si} claras y {no} no`)
	local function blanco() -- qué tan sólido lo pinta un golpe
		M.avanzar(0.6)
		M.lanzarEn("servidor", function() m.entidad.quitarVida(3, nil, "Espada") end)
		local h, va = nil, 0
		while not h and va < 0.3 do
			M.avanzar(1 / 60)
			va += 1 / 60
			h = cuerpo:FindFirstChildOfClass("Highlight")
		end
		return h and 1 - h.FillTransparency
	end
	M.camaraDe[uno] = function(r) return M.CFrame.lookAt(medio + (medio - r.Position).Unit * 26 + v3(0, 4, 0), r.Position) end
	M.avanzar(1)
	si, no = claras()
	local tapado = blanco()
	revisar("Con él entre la cámara y tú, el blanco de un golpe sólo le pinta la orilla", si > no and tapado ~= nil and tapado < 0.05, `{tapado}; {si} claras y {no} no`)
	M.camaraDe[uno] = function(r) return M.CFrame.lookAt(r.Position + (r.Position - medio).Unit * 14 + v3(0, 6, 0), medio) end
	M.avanzar(1)
	local enfrente = blanco()
	revisar("…y enfrente de ti se pinta casi completo", enfrente ~= nil and enfrente > 0.55, tostring(enfrente))
	-- entre varios, que le peguen sin parar no lo vuelve un parpadeo: se pinta dos veces por segundo cuando mucho, y los demás golpes le encienden la orilla
	M.avanzar(1)
	local llenos, orillas, antes, desde = 0, 0, nil, M.tiempo()
	while M.tiempo() < desde + 3 do
		if M.tiempo() * 10 % 1 < 0.4 then M.lanzarEn("servidor", function() m.entidad.quitarVida(1, nil, "Espada") end) end
		M.avanzar(1 / 30)
		local h
		for _, x in cuerpo:GetChildren() do if x.ClassName == "Highlight" and x.FillColor.G > 0.99 then h = x end end
		if h and h ~= antes then
			if h.FillTransparency < 0.95 then llenos += 1 else orillas += 1 end
		end
		antes = h
	end
	revisar("Pegándole diez veces por segundo se pinta de blanco cuando mucho dos", llenos >= 4 and llenos <= 6 and orillas >= 4, `{llenos} blancos y {orillas} orillas en 3 s`)
	raiz(uno).CFrame = estaba
end
M.camaraDe[uno] = nil
M.avanzar(0.6)
revisar("…y al alejarse vuelve a verse", claras() == 0, claras())

-- ===== el cuadro =====
sanos() sitio(uno, 0, 30) sitio(dos, 9.5, 30)
servidor(function() Tacticas.cuadroAvisado(m, C + v3(0, 0, 30), 8, 0.6, 10) end)
M.avanzar(0.5)
revisar("El cuadro no pega mientras avisa", #golpes == 0, #golpes)
M.avanzar(0.3)
revisar("Al caer le pega a quien se quedó y no a quien está fuera", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)

-- ===== la onda =====
sanos() sitio(uno, 0, 25) sitio(dos, 25, 0)
servidor(function() Tacticas.ondaCuadrada(m, C, 8, 40, 34, 10) end)
M.avanzar(0.24)
revisar("La onda se levanta en la orilla del golpe antes de correr: alcanzas a verla", #golpes == 0, #golpes)
M.avanzar(0.42)
raiz(dos).CFrame = raiz(dos).CFrame + v3(0, 3.4, 0) -- brinca justo antes de que llegue
M.avanzar(0.2)
raiz(dos).CFrame = raiz(dos).CFrame - v3(0, 3.4, 0)
M.avanzar(0.8)
revisar("La onda le pega una vez a quien no salta y nada a quien salta", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
revisar("…y llega cuando se ve llegar", golpes[1] ~= nil)

-- ===== conexión lenta =====
M.ping = 0.2
sanos() sitio(uno, 0, 30) sitio(dos, 3, 30)
servidor(function() Tacticas.cuadroAvisado(m, C + v3(0, 0, 30), 8, 0.6, 10) end)
M.avanzar(0.7) -- ya cayó en el servidor, pero en su pantalla apenas va a caer
sitio(uno, 14, 30)
M.avanzar(0.4)
revisar("Con conexión lenta, si en su pantalla se quitó a tiempo, se salva", cuantos(uno) == 0 and cuantos(dos) == 1, `{cuantos(uno)} y {cuantos(dos)}`)
M.ping = 0

-- ===== dos puños seguidos, cada uno a su lugar =====
sanos() quieto() sitio(uno, 0, 26) sitio(dos, -60, 60)
M.avanzar(0.3) M.mandadosHasta()
servidor(function() Plan.calma[1](m, J.posicion(uno), M.modulo("ServerScriptService/Juego/Tacticas").ahora(m), false) m.listo = 1e9 end)
M.avanzar(0.7)
sitio(uno, 24, 30) -- el primero ya está fijo: se quita, y el otro lo persigue hasta aquí
local cuadros = {}
local function mano(n) return cuerpoDe(uno, "JefePiedra"):FindFirstChild(n, true).Position end
M.avanzar(0.53) -- 1.23: el primero acaba de caer
local derecha = mano("PalmaD")
revisar("El primer puño cae donde estaba (y ya no le pega)", plano(derecha - (C + v3(0, 0, 26))).Magnitude < 4.5 and derecha.Y < 9 and #golpes == 0, `a {string.format("%.1f", plano(derecha - (C + v3(0, 0, 26))).Magnitude)} de su cuadro, {#golpes} golpes`)
M.avanzar(0.78)
local izquierda = mano("PalmaI")
revisar("El segundo cae en el lugar nuevo aunque el primero no haya acabado, y ese sí pega", plano(izquierda - (C + v3(24, 0, 30))).Magnitude < 4.5 and izquierda.Y < 9 and cuantos(uno) == 1, `a {string.format("%.1f", plano(izquierda - (C + v3(24, 0, 30))).Magnitude)} de su cuadro, {cuantos(uno)} golpes`)
M.avanzar(3)

-- ===== el rayo =====
local function rayo(corre)
	sanos() quieto() sitio(uno, 0, 30) sitio(dos, -60, 60)
	for _, j in equipo do J.estado(j).entidad.invulnerable = 0 end
	servidor(function() Plan.furia[2](m, J.posicion(uno), M.modulo("ServerScriptService/Juego/Tacticas").ahora(m), true) m.listo = 1e9 end)
	M.avanzar(1)
	if corre then robots[uno].destino = C + v3(62, 0, 40) end
	M.avanzar(3.2)
	robots[uno].destino = nil
	return cuantos(uno)
end
local parado, corriendo = rayo(false), rayo(true)
revisar("El rayo quema varias veces a quien se queda y se le gana corriendo", parado >= 3 and corriendo <= 1, `{parado} parado, {corriendo} corriendo`)

-- ===== lo pendiente de una pelea que se reinició =====
sanos() quieto() sitio(uno, 0, 30) sitio(dos, 3, 30)
servidor(function() Tacticas.cuadroAvisado(m, C + v3(0, 0, 30), 8, 0.6, 10) Tacticas.ondaCuadrada(m, C, 8, 60, 20, 10) end)
M.avanzar(0.2)
m.pelea += 1
M.avanzar(2.5)
revisar("Si la pelea vuelve a empezar, lo que dejó a medias ya no pega", #golpes == 0, #golpes)

-- ===== se transforma una vez =====
quieto() sitio(uno, 6, 34) sitio(dos, -6, 34) M.avanzar(0.5)
for _, j in equipo do J.estado(j).entidad.invulnerable = 1e9 end
local function herir(dano)
	servidor(function() pega(J.estado(uno).entidad, m.entidad, dano, { familia = "Lanza", rareza = 1, fuerza = 1 }) end)
end
while m.raiz:GetAttribute("Vida") > m.raiz:GetAttribute("VidaMax") * 0.48 do herir(150) M.avanzar(0.1) end
m.listo = 0
local t0 = M.tiempo()
while m.fase == 1 and M.tiempo() - t0 < 4 do M.avanzar(0.1) end
revisar("A media vida se transforma", m.fase == 2)
M.avanzar(0.8)
local antes = m.raiz:GetAttribute("Vida")
herir(300) M.avanzar(0.2)
revisar("Mientras cambia no se le puede pegar", m.raiz:GetAttribute("Vida") == antes)
M.avanzar(2.5)
revisar("Con el ojo abierto: sin piernas y con la brasa a la vista", m.raiz:GetAttribute("Fase") == 2 and seVen(1) == 0 and seVen(2) == 1, `fase {m.raiz:GetAttribute("Fase")}, {seVen(1)} y {seVen(2)}`)
local tarde = M.entrar("Caro")
robot(tarde) M.avanzar(2)
J.estado(tarde).entidad.invulnerable = 1e9
teletransportar(tarde, 10, -520) M.avanzar(2.5)
local suyo = cuerpoDe(tarde, "JefePiedra")
revisar("Quien llega a media pelea ya lo ve transformado", suyo ~= nil and suyo:FindFirstChild("Corazon", true) ~= nil and suyo:FindFirstChild("Corazon", true):IsDescendantOf(M.workspace) and (suyo:FindFirstChild("PieD", true) == nil or not suyo:FindFirstChild("PieD", true):IsDescendantOf(M.workspace)))
teletransportar(tarde, 0, 20)

-- ===== la pelea completa, con sus dos fases y su final =====
Config.Enemigos.JefePiedra.velocidad = rapido
for _, j in equipo do J.estado(j).entidad.invulnerable = 0 end
m.listo = 0
local cayo, segundos, muertes = peleaDeJefe("JefePiedra", equipo, 240)
revisar("La pelea completa termina", cayo, `{segundos} s, {muertes} muertes`)
M.avanzar(12)
revisar("Su cuerpo se deshace y no deja nada tirado", cuerpoDe(uno, "JefePiedra") == nil)
local tropiezos = {}
for _, a in M.avisos do if string.find(a, "[jefe]", 1, true) then table.insert(tropiezos, a) end end
revisar("Ninguna pantalla tropezó con su guion", #tropiezos == 0, tropiezos[1])
fin()
