-- El rework sube TODOS los atributos de un ataque: en las cuentas, en el servidor, en los botones y en la ficha del menú.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")
local function casi(a, b) return math.abs(a - b) < 1e-6 end

-- ===== las cuentas: las 56 habilidades y los golpes de cerca, con los dos reworks =====
local mal = {}
for familia, f in Hab.Familias do
	local todas = table.clone(f.habilidades)
	if f.cerca then table.insert(todas, f.cerca) end
	for i, h in todas do
		local copia = table.clone(h)
		local antes = h
		for rework = 1, 2 do
			local x = Hab.con(h, rework)
			local quien = `{familia} {i} rework {rework}: `
			if h.radio > 0 and not (x.radio > antes.radio) then table.insert(mal, quien .. "área") end
			if h.alcance > 0 and not (x.alcance > antes.alcance) then table.insert(mal, quien .. "alcance") end
			if not (x.espera < antes.espera) then table.insert(mal, quien .. "recarga") end
			if h.energia > 0 and not (x.energia < antes.energia and x.energia > 0) then table.insert(mal, quien .. `energía {antes.energia} -> {x.energia}`) end
			if h.duracion and not (x.duracion > antes.duracion) then table.insert(mal, quien .. "efecto") end
			if h.velocidad and not (x.velocidad > antes.velocidad) then table.insert(mal, quien .. "velocidad") end
			if not (Config.fuerza(20, 15, rework) > Config.fuerza(20, 15, rework - 1) * 1.1) then table.insert(mal, quien .. "daño") end
			if x.dano ~= h.dano or x.forma ~= h.forma or x.golpes ~= h.golpes or x.nombre ~= h.nombre then table.insert(mal, quien .. "cambió algo que no debía") end
			antes = x
		end
		if Hab.con(h, 0) ~= h or Hab.con(h, 1) ~= Hab.con(h, 1) then table.insert(mal, `{familia} {i}: sin rework debe ser la misma`) end
		for k, v in copia do if h[k] ~= v then table.insert(mal, `{familia} {i}: se echó a perder la original ({k})`) end end
	end
end
revisar("Con cada rework suben todos los atributos de todos los ataques", #mal == 0, table.concat(mal, ", "))
revisar("El rework multiplica también lo que ya traes por puntos y nivel", casi(Config.fuerza(30, 31, 2), (1 + 30 * Config.Jugador.DanoPorPunto + 0.3) * 1.3) and casi(Config.fuerza(0, 1, 0), 1))

-- ===== en el servidor =====
for _, x in Config.Enemigos do x.alerta, x.velocidad = 0, 0 end
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
darReliquia(j, "Martillo", 1, 30, 0)
teletransportar(j, 0, -112) M.avanzar(1) -- el camino hacia el norte está libre
local base = raiz(j).Position
local usos = contarUsos()
local function con(familia, w) e.partida.reworks[familia] = { w, w, w, w } M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.2) end
local function usar(familia, i) M.remoto(j, "Usar", familia, i, base + v3(0, 0, -10)) M.avanzar(0.1) end

-- cuesta menos
local gasta = {}
for w = 0, 2 do
	con("Martillo", w)
	e.energia, e.recargas = 100, {}
	local van = usos(j)
	usar("Martillo", 2)
	gasta[w] = if usos(j) == van + 1 then math.floor(100 - e.energia + 13 * 0.1 + 0.5) else -1
	M.avanzar(1.5)
end
local h = Hab.Familias.Martillo.habilidades[2]
revisar("El servidor cobra menos energía con rework", gasta[0] == h.energia and gasta[1] == Hab.con(h, 1).energia and gasta[2] == Hab.con(h, 2).energia and gasta[2] < gasta[1], `{gasta[0]} / {gasta[1]} / {gasta[2]}`)

-- vuelve antes: a los (espera de Rework II + un poquito), sin rework todavía no se puede
local pronto = {}
for _, w in { 0, 2 } do
	con("Martillo", w)
	e.energia, e.recargas = 200, {}
	local van = usos(j)
	usar("Martillo", 2)
	M.avanzar(Hab.con(h, 2).espera + 0.15 - 0.1)
	e.energia = 200
	usar("Martillo", 2)
	pronto[w] = usos(j) - van
	M.avanzar(h.espera)
end
revisar("…y lo deja usar antes", pronto[0] == 1 and pronto[2] == 2, `sin rework {pronto[0]}, con Rework II {pronto[2]}`)

-- llega más lejos, y su efecto dura más
local blanco = Combate.nueva({
	nombre = "Blanco", jugador = nil, radio = 1, pesado = false, elemento = function() return nil end, arma = function() return nil end, curar = function() end,
	posicion = function() return M.blanco end, quitarVida = function(c) M.recibido = (M.recibido or 0) + c return c end,
})
local function pegar(familia, i, w, lejos)
	teletransportar(j, base.X, base.Z) M.avanzar(0.1)
	M.recibido, blanco.lento, blanco.sinControl, blanco.arde = 0, 0, 0, 0
	M.blanco = base + v3(0, 0, -lejos)
	local cuando = M.tiempo()
	M.lanzarEn("servidor", function() Combate.ejecutar(e.entidad, familia, i, 1, Config.fuerza(0, 1, w), v3(0, 0, -1), base + v3(0, 0, -10), w) end)
	M.avanzar(4.5)
	return M.recibido, math.max(blanco.lento, blanco.arde) - cuando
end
local luna = Hab.Familias.Espada.habilidades[4]
local orilla = luna.alcance + luna.radio + 9 -- nace 3 adelante y el blanco mide 1: sin rework llega a 100
revisar("La Luna cortante con Rework II alcanza a quien antes no", pegar("Espada", 4, 0, orilla) == 0 and pegar("Espada", 4, 2, orilla) > 0, orilla)
local function dura(familia, i) -- cuánto más dura su efecto con Rework II
	local _, sin = pegar(familia, i, 0, 14)
	local _, con = pegar(familia, i, 2, 14)
	return con - sin
end
local frena, quema = dura("Espada", 4), dura("Fuego", 3)
local anillo = Hab.Familias.Fuego.habilidades[3]
revisar("…y su efecto dura más: frena más tiempo y quema más tiempo", math.abs(frena - luna.duracion * 0.3) < 0.12 and math.abs(quema - anillo.duracion * 0.3) < 0.12, string.format("+%.2f s y +%.2f s", frena, quema))
Combate.entidades[blanco] = nil

-- ===== los botones: con la energía justa del rework el ataque sale; sin rework, no =====
M.remoto(j, "Equipar", "Martillo") M.avanzar(0.6)
teletransportar(j, 0, -100) M.avanzar(1.2)
local justa = Hab.con(h, 2).energia + 1
local function intenta(w)
	con("Martillo", w)
	e.recargas = {}
	M.avanzar(h.espera + 0.3)
	e.energia = justa
	M.lanzarEn("servidor", function() J.publicar(e) j:SetAttribute("Energia", justa) end)
	M.avanzar(0.05)
	local van = usos(j)
	atacar(j, 2, "arma") M.avanzar(0.15)
	return usos(j) - van
end
local sin, conDos = intenta(0), intenta(2)
revisar("El botón del celular usa los mismos números que el servidor", sin == 0 and conDos == 1, `{sin} / {conDos}`)

-- ===== la ficha del menú =====
local function letras(t) -- ¿hay un texto así a la vista en el menú?
	for _, x in j.PlayerGui:GetDescendants() do
		if (x.ClassName == "TextLabel" or x.ClassName == "TextButton") and string.find(x.Text, t, 1, true) then
			local ve, y = true, x
			while y and y ~= j do
				if y.d.p.Visible == false then ve = false end
				y = y.Parent
			end
			if ve then return true end
		end
	end
	return false
end
darReliquia(j, "Espada", 3, 12, 0)
e.partida.monedas, e.partida.esencias, e.partida.atributos.Arma = 1000, 1, 10
M.lanzarEn("servidor", function() J.publicar(e) end)
teletransportar(j, 40, 0) M.avanzar(1)
M.pulsar(j, "Menu") M.avanzar(0.3)
M.tocarNombre(j, "Reliquias") M.avanzar(0.3)
local espada = Hab.Familias.Espada
local function boton(nombre) return j.PlayerGui.Menu:FindFirstChild(nombre, true) end
revisar("En Reliquias cada ataque se puede tocar", M.tocarNombre(j, "Tarjeta_Espada") ~= nil and boton("Ataque2") and boton("Ataque3") and boton("Ataque4") and M.tocarNombre(j, "Ataque1") ~= nil)
M.avanzar(0.3)
local function dano(w) return tostring(math.floor(espada.habilidades[1].dano * Botin.Rarezas[3].dano * Config.fuerza(10, 12, w) + 0.5)) end
revisar("La ficha enseña el daño de hoy y el que tendrá", letras("Daño") and letras(dano(0)) and letras(dano(1)) and letras("+15%"), `{dano(0)} » {dano(1)}`)
revisar("…y todo lo demás que sube", letras("Área") and letras("+10%") and letras("Entre golpes") and letras("-8%"))
revisar("El botón principal dice HACER REWORK y enseña lo que cuesta", letras("250") and M.tocar(j, "HACER REWORK") ~= nil)
M.avanzar(0.6)
revisar("Despertarlo cobra y cierra el menú para verlo", atr(j, "ReworkEspada") == "1000" and e.partida.esencias == 0 and e.partida.monedas == 750 and not j.PlayerGui.Menu.Enabled and not boton("Volver"), `{atr(j, "ReworkEspada")} {e.partida.monedas}`)
local function hayLetreros() -- los de «usar»
	local si = false
	M.lanzarEn(j, function() si = M.servicios.ProximityPromptService.Enabled end)
	return si
end
revisar("…sin el letrero de la forja encima", not hayLetreros())
M.avanzar(4)
revisar("Al terminar la escena, la ficha enseña cuánto subió", letras("¡Despertó!") and letras(dano(0)) and letras(dano(1)))
revisar("…y lo que daría el siguiente", M.tocar(j, "Ver lo que da el Rework II") ~= nil)
M.avanzar(0.3)
revisar("Sin nivel no hay nada que comprar y dice por qué", letras("Pide nivel") and letras(tostring(math.floor(espada.habilidades[1].dano * Botin.Rarezas[3].dano * Config.fuerza(10, 12, 2) + 0.5))))
M.tocar(j, "HACER REWORK") M.avanzar(0.5)
revisar("…aunque aprietes", atr(j, "ReworkEspada") == "1000")
M.tocarNombre(j, "Volver") M.avanzar(0.3)
revisar("Volver regresa a la lista", boton("Tarjeta_Espada") ~= nil and not boton("Volver") and not letras("Daño"))

-- si te vas de la forja, el menú no se te abre encima
e.partida.monedas, e.partida.esencias, e.partida.experiencia.Espada = 5000, 9, Config.expHasta(20)
M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.3)
M.tocarNombre(j, "Ataque2") M.avanzar(0.3)
M.tocar(j, "HACER REWORK") M.avanzar(1)
teletransportar(j, 0, -100) M.avanzar(5)
revisar("Si ya te fuiste no se abre el menú encima", atr(j, "ReworkEspada") == "1100" and not letras("¡Despertó!"), atr(j, "ReworkEspada"))
revisar("…y vuelven los letreros de «usar»", hayLetreros())
fin()
