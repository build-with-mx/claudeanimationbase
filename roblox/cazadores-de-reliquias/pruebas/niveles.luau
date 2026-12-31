-- Nivel de cada reliquia: se gana peleando y abre ataques; entre más rara, más fuerte y más niveles pide.
-- El rework se siente (daño, área y remate).
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")

-- la tabla por rareza
local mal = {}
for r, info in Botin.Rarezas do
	for i = 1, 4 do
		local abre, uno, dos = Config.nivelQuePide(r, i, 0), Config.nivelQuePide(r, i, 1), Config.nivelQuePide(r, i, 2)
		if not (abre < uno and uno < dos and dos <= Config.Reliquia.NivelMaximo) then table.insert(mal, `{info.nombre} {i}: {abre}/{uno}/{dos}`) end
		if i > 1 and abre <= Config.nivelQuePide(r, i - 1, 0) then table.insert(mal, `{info.nombre} {i} se abre antes que el anterior`) end
		if r > 1 then
			for w = if i == 1 then 1 else 0, 2 do
				if Config.nivelQuePide(r, i, w) <= Config.nivelQuePide(r - 1, i, w) then table.insert(mal, `{info.nombre} {i} rework {w} no pide más que la rareza anterior`) end
			end
		end
	end
	local antes = Botin.Rarezas[r - 1]
	if antes and not (info.dano > antes.dano and info.espera <= antes.espera) then table.insert(mal, info.nombre .. " no es más fuerte que la anterior") end
	if Config.nivelQuePide(r, 1, 0) ~= 1 then table.insert(mal, info.nombre .. " no abre su primer ataque en nivel 1") end
end
revisar("Entre más rara: pega más fuerte y cada ataque y rework pide más niveles", #mal == 0 and #Config.Reliquia.Niveles == #Botin.Rarezas, table.concat(mal, ", "))

local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
local usos = contarUsos()
teletransportar(j, 0, -100) M.avanzar(1.5)
e.entidad.invulnerable = 1e9
local function avisoCon(t) for _, x in j.PlayerGui.Reliquias:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, t, 1, true) and x.Visible then return true end end return false end

revisar("Una espada nueva sólo tiene su primer ataque", atr(j, "RelEspada") == 1)
for i = 2, 4 do atacar(j, i) M.avanzar(0.35) end
revisar("Los demás están cerrados y lo dice", usos(j) == 0 and avisoCon("se desbloquea con Espada en nivel"))
for i = 2, 4 do M.remoto(j, "Usar", "Espada", i, v3(0, 0, -200)) M.avanzar(0.35) end
revisar("El servidor tampoco los deja (trampas)", usos(j) == 0)

-- se sube peleando: la experiencia sale del daño hecho de verdad
local x = enemigoCerca(raiz(j).Position)
teletransportar(j, x.Position.X, x.Position.Z + 7) mirar(j, x.Position) M.avanzar(0.2)
local function vidaDeTodos() local s = 0 for _, q in M.modulo("ServerScriptService/Juego/Enemigos").lista() do s += q.vida end return s end -- el tajo puede alcanzar a dos
local vida = vidaDeTodos()
mirar(j, x.Position) atacar(j, 1) M.avanzar(0.5)
local hecho = vida - vidaDeTodos()
revisar("Pegar da experiencia a la reliquia", hecho > 0 and atr(j, "RelExpEspada") == math.floor(hecho * Config.Reliquia.ExpPorDano + 1e-6), `{hecho} de daño, {atr(j, "RelExpEspada")} exp`)
local niveles = {}
for _, meta in { 2, 5, 9 } do
	local falta = Config.expHasta(meta) - (e.partida.experiencia.Espada or 0)
	M.lanzarEn("servidor", function() J.darExpReliquia(j, "Espada", falta) end)
	M.avanzar(0.4)
	table.insert(niveles, `{atr(j, "RelEspada")}`)
	local cual = ({ [2] = 2, [5] = 3, [9] = 4 })[meta]
	local seLlama = Hab.Familias.Espada.habilidades[cual].nombre
	local avisa = M.avanzar(6, function() return avisoCon(seLlama) end) -- los anuncios salen uno por uno: puede ir otro adelante
	revisar(`Nivel {meta}: se abre el ataque {cual} y avisa`, atr(j, "RelEspada") == meta and avisa)
	e.energia = 100
	local antes = usos(j)
	atacar(j, cual) M.avanzar(1.2)
	revisar(`…y se puede usar`, usos(j) == antes + 1)
	M.avanzar(3)
end
M.lanzarEn("servidor", function() J.darExpReliquia(j, "Espada", 1e6) end) M.avanzar(0.2)
revisar("Se detiene en el nivel 50", atr(j, "RelEspada") == 50 and atr(j, "RelPideEspada") == 0 and e.partida.experiencia.Espada == Config.expHasta(50))
M.lanzarEn("servidor", function() J.darExpReliquia(j, "Fuego", 1e6) end) M.avanzar(0.2)
revisar("Una reliquia que no tienes no sube", (e.partida.experiencia.Fuego or 0) == 0)

-- una infernal cuesta mucho más que una común: 9 / 18 / 27
local function hasta(familia, nivel) M.lanzarEn("servidor", function() J.darExpReliquia(j, familia, Config.expHasta(nivel) - (e.partida.experiencia[familia] or 0)) end) M.avanzar(0.3) end
local function ranura(i) -- lo que dice el botón del ataque en la pantalla
	for _, b in j.PlayerGui.Reliquias:GetDescendants() do
		if b.ClassName == "TextLabel" and b.Text == "Nv " .. i then return true end
	end
	return false
end
M.lanzarEn("servidor", function() J.darObjeto(j, "Lanza", 8, "p") end) M.avanzar(0.2)
M.remoto(j, "Equipar", "Lanza") M.avanzar(0.6)
revisar("Los botones dicen el nivel de su rareza", ranura(9) and ranura(18) and ranura(27) and not ranura(5))
local pasos = {}
for _, x in { { 8, 1 }, { 9, 2 }, { 17, 2 }, { 18, 3 }, { 26, 3 }, { 27, 4 } } do
	hasta("Lanza", x[1])
	table.insert(pasos, `{x[1]}:{atr(j, "AbreLanza")}`)
	if atr(j, "AbreLanza") ~= x[2] then table.insert(pasos, "MAL") end
	local cerrado = x[2] + 1
	if cerrado <= 4 then
		local antes = usos(j)
		e.energia, e.recargas = 200, {}
		atacar(j, cerrado) M.avanzar(0.4)
		M.remoto(j, "Usar", "Lanza", cerrado, v3(0, 0, -200)) M.avanzar(0.4)
		if usos(j) ~= antes then table.insert(pasos, `MAL usó {cerrado}`) end
	end
end
revisar("Una infernal abre en 9, 18 y 27, ni antes ni con trampas", not string.find(table.concat(pasos, " "), "MAL"), table.concat(pasos, " "))
e.energia, e.recargas = 200, {}
local van = usos(j)
atacar(j, 4) M.avanzar(0.6)
revisar("…y en 27 ya sirve", usos(j) == van + 1)

-- subir de rareza no quita lo que ya abriste, sólo encarece lo que falta
M.lanzarEn("servidor", function() J.darObjeto(j, "Martillo", 1, "p") end) M.avanzar(0.2)
hasta("Martillo", 5)
local comun = atr(j, "AbreMartillo")
M.lanzarEn("servidor", function() J.darObjeto(j, "Martillo", 8, "p") end) M.avanzar(0.2)
M.remoto(j, "Equipar", "Martillo") M.avanzar(4)
e.energia, e.recargas = 200, {}
van = usos(j)
atacar(j, 3) M.avanzar(1)
revisar("Al subir de rareza conserva nivel y ataques", comun == 3 and atr(j, "AbreMartillo") == 3 and atr(j, "RelMartillo") == 5 and usos(j) == van + 1)
hasta("Martillo", 10)
revisar("…y el que faltaba ahora pide lo de su rareza", atr(j, "AbreMartillo") == 3 and ranura(27) and not ranura(9))
hasta("Martillo", 27)
revisar("…hasta que llega", atr(j, "AbreMartillo") == 4)

-- el rework también: en la forja, una infernal pide 14 para el primero
M.lanzarEn("servidor", function() J.darObjeto(j, "Fuego", 8, "p") end) M.avanzar(0.2)
e.partida.monedas, e.partida.esencias = 1e5, 50
teletransportar(j, 40, 0) M.avanzar(0.6)
hasta("Fuego", 13) M.remoto(j, "Mejorar", "Fuego", 1) M.avanzar(0.4)
local pronto = atr(j, "ReworkFuego")
hasta("Fuego", 14) M.remoto(j, "Mejorar", "Fuego", 1) M.avanzar(0.4)
revisar("El rework de una infernal pide nivel 14, no 7", pronto == "0000" and atr(j, "ReworkFuego") == "1000", `{pronto} → {atr(j, "ReworkFuego")}`)

-- el rework cambia el daño, el área y agrega un remate
local blanco = Combate.nueva({
	nombre = "Blanco", jugador = nil, radio = 1, pesado = false, elemento = function() return nil end, arma = function() return nil end, curar = function() end,
	posicion = function() return M.blanco end, quitarVida = function(c) M.recibido = (M.recibido or 0) + c M.veces = (M.veces or 0) + 1 return c end,
})
teletransportar(j, -2, 228) M.avanzar(1) -- lejos del refugio: ahí adentro nadie pega, y las embestidas despiertas llegan más lejos
local base = raiz(j).Position
local function pegar(familia, i, rework, lejos)
	teletransportar(j, base.X, base.Z) -- las embestidas lo mueven
	M.avanzar(0.1)
	M.recibido, M.veces = 0, 0
	M.blanco = base + v3(0, 0, -lejos)
	M.lanzarEn("servidor", function() Combate.ejecutar(e.entidad, familia, i, 1, Config.fuerza(0, 1, rework), v3(0, 0, -1), base + v3(0, 0, -math.min(lejos, Hab.Familias[familia].habilidades[i].alcance)), rework) end)
	M.avanzar(4)
	return M.recibido, M.veces
end
local n0, g0 = pegar("Martillo", 2, 0, 8)
local n1, g1 = pegar("Martillo", 2, 1, 8)
local n2, g2 = pegar("Martillo", 2, 2, 8)
revisar("Rework I pega 15% más; Rework II, 30% y un remate", n1 > n0 and math.abs(n1 / n0 - 1.15) < 0.03 and g1 == g0 and g2 == g0 + 1 and n2 > n0 * 1.4, `{n0} / {n1} / {n2} en {g0}/{g1}/{g2} golpes`)
local h = Hab.Familias.Martillo.habilidades[2]
local borde = h.radio + 1 + h.radio * 0.05 -- fuera del ataque normal, dentro del Rework I
revisar("Con rework el área crece 10%", pegar("Martillo", 2, 0, borde) == 0 and pegar("Martillo", 2, 1, borde) > 0)
local sin, atras, pasan, embisten = {}, {}, 0, 0
for _, f in Hab.Orden do for i = 2, 4 do if Hab.Familias[f].habilidades[i].forma == "embestida" then embisten += 1 end end end
local visto
M.lanzarEn(j, function() M.servicios.ReplicatedStorage.Remotos.Efecto.OnClientEvent:Connect(function(que, d) if que == "remate" then visto = d end end) end)
for _, f in Hab.Orden do for i = 2, 4 do
	local d = Hab.Familias[f].habilidades[i]
	local lejos = if d.forma == "circulo" then 6 elseif d.forma == "cono" then 6 else math.min(20, d.alcance)
	visto = nil
	local _, g = pegar(f, i, 2, lejos)
	if g < (d.golpes or 1) + 1 then table.insert(sin, `{f}{i}:{g}`) end
	-- quien embiste pasa de largo: el vencido revienta donde está (atrás) y la figura sale frente a quien atacó, donde la ve
	local yo, ahi, frente = raiz(j).Position.Z, base.Z - lejos, visto and visto.frente
	if d.forma == "embestida" then
		pasan += 1
		if not (frente and yo < ahi and math.abs(visto.pos.Z - ahi) < 3 and frente.Z < yo - 3 and frente.Z > yo - 12) then
			table.insert(atras, `{f}{i}: terminó a {math.floor(ahi - yo)} del vencido y su figura, a {if frente then math.floor(yo - frente.Z) else "?"}`)
		end
	elseif not visto or frente then
		table.insert(atras, `{f}{i} no embiste`)
	end
end end
revisar(`Los {3 * #Hab.Orden} ataques especiales rematan con Rework II`, #sin == 0, table.concat(sin, " "))
revisar("Quien embiste ve su remate enfrente, aunque el vencido quede atrás", #atras == 0 and pasan == embisten and pasan > 0, `{pasan} embisten. {table.concat(atras, " · ")}`)
Combate.quitar(blanco)
fin()
