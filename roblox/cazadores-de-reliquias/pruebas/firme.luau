-- Algo se rompe a propósito (un jugador, un enemigo, un proyectil, un efecto, un cuerpo raro…) y todo lo demás debe seguir como si nada.
-- PARTES: parte=servidor | parte=pantalla
-- MINUTOS: 3
local D = M.datos
local parte = D.parte or "servidor"
M.iniciar(FUENTES)
M.avanzar(1)
local J, Combate, Enemigos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Enemigos")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local a, b = M.entrar("Ana"), M.entrar("Beto") -- lo que se rompe es de Ana; Beto debe seguir jugando igual
robot(a) robot(b)
M.avanzar(6)
local ea, eb = J.estado(a), J.estado(b)
for _, j in { a, b } do preparar(j, 25, { "Espada|3", "Fuego|3" }, 30, 0) end

-- Avanza aunque haya fallas: las esperadas (las que el juego aguantó y anotó) se apartan; cualquier otra sigue contando.
local aguanto, raras = 0, {}
local function sigue(segundos)
	local hasta = M.tiempo() + segundos
	while M.tiempo() < hasta do
		M.avanzar(1 / 30)
		for i = #M.errores, 1, -1 do
			if string.sub(M.errores[i], 1, 7) == "[Firme]" then aguanto += 1 else table.insert(raras, M.errores[i]) end
			table.remove(M.errores, i)
		end
	end
end
-- ¿Se anotó algo desde la última vez? (Si no, la prueba no rompió nada y no prueba nada.)
local llevaba = 0
local function hubo()
	local si = aguanto > llevaba
	llevaba = aguanto
	return si
end
local function enServidor(f) M.lanzarEn("servidor", f) end

if parte == "servidor" then
	-- 1. la partida de Ana se descompone: a Beto le sigue volviendo la energía y se le sigue cuidando de trampas
	teletransportar(a, -60, 60) teletransportar(b, 60, 60)
	sigue(3)
	ea.energia, ea.margen = nil, nil
	eb.energia = 5
	sigue(3)
	revisar("Una partida descompuesta no detiene la energía de los demás", hubo() and eb.energia > 20, eb.energia)
	local estaba = raiz(b).Position
	ea.ultimaPos = "aquí"
	raiz(b).CFrame = M.CFrame.new(1500, 3, 1500) -- Beto hace trampa: lo regresan
	sigue(4)
	revisar("Ni la vigilancia de las trampas", (raiz(b).Position - estaba).Magnitude < 10, raiz(b).Position)
	local suyo = a.UserId
	M.salir(a) sigue(3)
	a = M.entrar("Ana", suyo) robot(a) sigue(6)
	ea = J.estado(a)
	local corre = ea.energia
	ea.energia = 5
	sigue(2)
	revisar("Si vuelve a entrar, su partida está bien", vivo(a) and corre ~= nil and ea.energia > 10 and ea.partida.nivel == 25, `energía {ea.energia}, nivel {ea.partida.nivel}`)
	hubo()

	-- 2. un enemigo descompuesto en medio de un campamento: los demás pelean
	local campo
	for _, m in Enemigos.lista() do
		if not m.info.jefe and m.vivo then
			local juntos = 0
			for _, x in Enemigos.lista() do if x ~= m and not x.info.jefe and (x.pos - m.pos).Magnitude < 40 then juntos += 1 end end
			if juntos >= 2 then campo = m break end
		end
	end
	eb.entidad.invulnerable = 0
	campo.empujeHasta = nil
	teletransportar(b, campo.casa.X + 8, campo.casa.Z)
	local vida, pegados = hum(b).Health, 0
	for _ = 1, 24 do
		sigue(0.5)
		if hum(b).Health < vida then pegados += 1 end
		hum(b).Health = hum(b).MaxHealth
		vida = hum(b).Health
	end
	revisar("Un enemigo descompuesto no congela a los demás", hubo() and pegados >= 2, `{pegados} golpes`)
	revisar("Y se le puede vencer", (function()
		enServidor(function() campo.entidad.quitarVida(1e6, eb.entidad, "Espada") end)
		sigue(1)
		return not campo.vivo
	end)())
	hubo()

	-- 3. un proyectil sin velocidad y otro bueno al mismo tiempo; una quemadura rota y otra buena
	teletransportar(b, 60, 60) teletransportar(a, 60, 40)
	sigue(1)
	local llego = 0
	enServidor(function()
		Combate.proyectil(eb.entidad, v3(-40, 4, 60), v3(1, 0, 0), "rápido", 30, 2, "Fuego", 3, function() llego += 10 end)
		Combate.proyectil(eb.entidad, v3(-40, 4, 50), v3(1, 0, 0), 60, 30, 2, "Fuego", 3, function() llego += 1 end)
	end)
	sigue(2)
	revisar("Un proyectil descompuesto se acaba y los demás llegan", hubo() and llego == 11, llego)
	local lista = {}
	for _, m in Enemigos.lista() do if not m.info.jefe and m.vivo then table.insert(lista, m) if #lista == 2 then break end end end
	lista[1].entidad.brasas = nil
	local x = lista[2]
	local quemo, quita = 0, x.entidad.quitarVida
	x.entidad.invulnerable, x.entidad.cerrado = 0, 0
	x.entidad.quitarVida = function(...) quemo += 1 return quita(...) end
	enServidor(function() Combate.prender(x.entidad, 3, 4) end)
	sigue(4)
	revisar("Una quemadura rota no apaga las demás", hubo() and quemo >= 3, quemo)
	lista[1].entidad.brasas = {}

	-- 4. un ataque de jefe que dura varios cuadros se rompe: los otros siguen
	local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
	local van, rotos = 0, 0
	enServidor(function()
		Tacticas.mientras(x, function() van += 1 return true end)
		Tacticas.mientras(x, function() rotos += 1 error("a propósito") end)
		Tacticas.mientras(x, function() van += 1 return true end)
	end)
	sigue(1)
	revisar("Un ataque que falla se acaba; los otros siguen", hubo() and rotos == 1 and van >= 50, `{rotos} · {van}`)

	-- 5. falla el adorno de una caída: de todos modos reaparece
	local efecto = Combate.efecto
	Combate.efecto = function(tipo, cerca, datos)
		if tipo == "caida" and datos.quien == a.UserId then error("a propósito") end
		return efecto(tipo, cerca, datos)
	end
	enServidor(function() hum(a).Health = 0 end)
	sigue(1)
	local cayo = not vivo(a)
	sigue(Config.Jugador.Reaparece + 3)
	Combate.efecto = efecto
	revisar("Falle lo que falle al caer, reaparece", hubo() and cayo and vivo(a) and J.posicion(a) ~= nil)
	-- 6. y si el cuerpo llega sin lo que hace falta, se le da otro
	enServidor(function() a.Character.Humanoid:Destroy() end)
	sigue(16)
	revisar("Quien se queda sin cuerpo recibe otro", vivo(a) and J.posicion(a) ~= nil)
else
	-- 1. efectos de la pantalla de Beto: el que falla se va y los demás siguen
	local buenos, malos, tramos, ultimo = 0, 0, 0, 0
	M.lanzarEn(b, function()
		local Pixel, Dibujo = M.modulo("Players/Beto/PlayerScripts/Pixel"), M.modulo("Players/Beto/PlayerScripts/Dibujo")
		Pixel.animar(function() buenos += 1 return true end)
		Pixel.animar(function() malos += 1 error("a propósito") end)
		Pixel.animar(function() buenos += 1 return true end)
		Dibujo.durante(1, function(x) ultimo = x end)
		Dibujo.durante(1, function(x) tramos += 1 if x > 0 then error("a propósito") end end)
	end)
	sigue(2)
	revisar("Un efecto descompuesto se acaba solo; los demás terminan", hubo() and malos == 1 and tramos == 2 and buenos >= 100 and ultimo == 1, `{malos} · {tramos} · {buenos} · {ultimo}`)

	-- 2. un enemigo que no se puede dibujar no congela a los demás
	local victima, dibujados = nil, {}
	local Visuales
	M.lanzarEn(b, function() Visuales = M.modulo("Players/Beto/PlayerScripts/Visuales") end)
	local campo
	for _, m in Enemigos.lista() do
		if not m.info.jefe and m.vivo then
			local juntos = 0
			for _, x in Enemigos.lista() do if x ~= m and not x.info.jefe and (x.pos - m.pos).Magnitude < 40 then juntos += 1 end end
			if juntos >= 2 then campo = m break end
		end
	end
	eb.entidad.invulnerable = 1e9
	teletransportar(b, campo.casa.X + 14, campo.casa.Z)
	sigue(3)
	local original = Visuales.poseEnemigo
	Visuales.poseEnemigo = function(c, ...)
		if not victima then victima = c end
		if c == victima then
			local partes, cfs = select(3, ...), select(4, ...)
			table.insert(partes, c.raiz) -- alcanzó a apuntar una pieza sin decir a dónde va
			error("a propósito")
		end
		dibujados[c] = (dibujados[c] or 0) + 1
		return original(c, ...)
	end
	sigue(2)
	local cuantos, veces = 0, 0
	for _, n in dibujados do cuantos += 1 veces = math.max(veces, n) end
	revisar("Un enemigo que no se puede dibujar no congela a los demás", hubo() and cuantos >= 2 and veces >= 50, `{cuantos} enemigos, {veces} veces`)
	Visuales.poseEnemigo = original
	sigue(0.5)
	hubo()

	-- 3. lo que se lanza en una pantalla: uno imposible y uno bueno
	local Vfx
	M.lanzarEn(b, function() Vfx = M.modulo("Players/Beto/PlayerScripts/Vfx") end)
	teletransportar(a, 60, 60) teletransportar(b, 60, 48)
	sigue(1)
	local R = M.servicios.ReplicatedStorage.Remotos
	enServidor(function()
		R.Efecto:FireClient(b, "proyectil", { id = 900001, pos = v3(40, 4, 60), dir = v3(0, 0, 1), velocidad = "rápido", alcance = 40, familia = "Hielo", tamano = 3, rework = 0 })
		R.Efecto:FireClient(b, "proyectil", { id = 900002, pos = v3(50, 4, 60), dir = v3(0, 0, 1), velocidad = 60, alcance = 40, familia = "Hielo", tamano = 3, rework = 0 })
	end)
	sigue(2)
	revisar("Un proyectil imposible no detiene a los otros en la pantalla", hubo() and Vfx.talla == 1, Vfx.talla)

	-- 4. un cuerpo raro (le faltan piezas): Beto sigue viéndose y vistiéndose bien
	enServidor(function()
		for _, n in { "UpperTorso", "RightHand", "LeftUpperArm", "Head" } do
			local p = a.Character:FindFirstChild(n)
			if p then p:Destroy() end
		end
	end)
	sigue(2)
	teletransportar(b, 60, 50)
	eb.entidad.peleando = -1e9
	atacar(b, 1, "poder")
	sigue(1)
	local suya = b.Character:FindFirstChild("EnMano", true)
	local usos = contarUsos()
	atacar(b, 1) sigue(1)
	revisar("Con un cuerpo roto cerca, Beto saca su poder y ataca igual", usos(b) == 1 and suya ~= nil and vivo(b), `{usos(b)} · {suya}`)
	-- 5. un anuncio que no se puede escribir no tapa a los que siguen
	M.lanzarEn(b, function()
		local Interfaz = M.modulo("Players/Beto/PlayerScripts/Interfaz")
		Interfaz.anunciar({ titulo = {}, color = M.Color3.new(1, 1, 1), dura = 1 })
	end)
	enServidor(function() J.aviso(b, "Sigue todo bien", "bien") end)
	local visto = false
	for _ = 1, 20 do
		sigue(0.5)
		for _, x in b.PlayerGui:GetDescendants() do
			visto = visto or (x.d.clase == "TextLabel" and string.find(x.Text, "Sigue todo bien", 1, true) ~= nil)
		end
	end
	revisar("Un anuncio descompuesto no tapa a los que siguen", hubo() and visto)
end
revisar("Todo lo que falló fue lo que rompí", #raras == 0, table.concat(raras, "\n"))
local ajenos = {}
for _, x in M.avisos do if string.sub(x, 1, 7) ~= "[Firme]" and string.sub(x, 1, 9) ~= "[Testigo]" then table.insert(ajenos, x) end end
revisar("Sin avisos raros", #ajenos == 0, table.concat(ajenos, "\n"))
table.clear(M.avisos)
print(`{aguanto} fallas aguantadas`)
fin()
