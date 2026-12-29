-- El viejo cazador de punta a punta: te llama, te da misiones, te las paga, la Herrera te enseña la forja (el dedo dice dónde tocar) y los
-- encargos que no se acaban. Todo con los botones que salen en la pantalla.
-- PARTES: parte=camino | parte=forja | parte=encargos | parte=trampas | parte=tamanos,letra=0 | parte=tamanos,letra=4 | parte=tamanos,letra=9 | parte=tamanos,letra=9,idioma=en | parte=tamanos,letra=9,idioma=pt
-- MINUTOS: 9
local PARTE = M.datos.parte
if M.datos.letra then M.letra = tonumber(M.datos.letra) end
M.ponerImagenes({ "Retratos", "RastroOro", "Rastro", "Iconos", "UiPiezas", "UiHud" })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Trabajos = M.modulo("ReplicatedStorage/Compartido/Trabajos")
local Aldea = M.modulo("ReplicatedStorage/Compartido/Aldea")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local mapa, cam = M.workspace.Mapa, M.workspace.CurrentCamera
local el = Aldea.de("Cazador")

local function servidor(f) M.lanzarEn("servidor", f) end
local function modulo(j, nombre, f) M.lanzarEn(j, function() f(M.modulo(`Players/{j.Name}/PlayerScripts/{nombre}`)) end) end
local function dice(j) local l = j.PlayerGui.Charla:FindFirstChild("Dice", true) return l and l.Text or "" end
local function letrero(j) local g = j.PlayerGui:FindFirstChild("Llamado") return g ~= nil and g.Enabled end -- lo que flota sobre su cabeza
local function visible(x, j) -- ¿se ve? (él y todo lo que lo contiene)
	while x and x ~= j do
		if x.d.p.Visible == false or (x.ClassName == "ScreenGui" and not x.Enabled) then return false end
		x = x.d.p.Parent
	end
	return true
end
local function senala(j) -- el botón que señala el dedo
	for _, x in j.PlayerGui:GetDescendants() do if x.Name == "Senal" and x.ClassName == "Frame" and visible(x, j) then return x.Parent end end
	return nil
end
-- Vence a uno de esos enemigos con esa reliquia, sin pelear.
local function vence(e, tipo, familia)
	for _, m in table.clone(Enemigos.lista()) do
		if m.tipo == tipo and m.vivo then
			servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e7, e.entidad, familia or "Espada") end)
			M.avanzar(0.2)
			return true
		end
	end
	return false
end

if PARTE == nil or PARTE == "camino" then
	local j = M.entrar("Ana") robot(j) M.avanzar(4)
	local e = J.estado(j)
	local p = e.partida
	local function ahora() return atr(j, "Encargo") end
	revisar("La primera misión es hablar con el viejo cazador", ahora() == "hablar" and string.find(atr(j, "Mision"), "cazador", 1, true) ~= nil, `{ahora()}: {atr(j, "Mision")}`)
	local grito, senal, quien
	M.avanzar(9, function()
		modulo(j, "Vecinos", function(V) quien = V.quien() end)
		grito = grito or quien == "Cazador"
		senal = senal or letrero(j)
		return grito and senal
	end)
	revisar("Te llama a gritos desde que llegas y flota un «!» sobre su cabeza", grito and senal, `{grito} {senal}`)
	local sigue
	modulo(j, "Rastro", function(R) sigue = R.sigue end)
	revisar("Las flechas doradas del piso ya te llevan con él", sigue == true)
	local usos = contarUsos()
	local r = robots[j]
	r.destino, r.cerca = v3(el.x + 1.5, 3, el.z + 3), 2
	local llego = M.avanzar(8, function() return charla(j) end)
	r.destino = nil
	revisar("Al acercarte te habla sin que toques nada", charla(j), ahora())
	revisar("…y se esconde la pantalla de juego (y la barra de Roblox) mientras platican", not j.PlayerGui.Reliquias.Enabled and M.coreGui[j].Backpack == false)
	M.avanzar(1)
	M.pulsar(j, "Basico") M.tocarNombre(j, "Seguir") M.avanzar(0.3)
	revisar("Los toques pasan la plática: no sueltan golpes", usos(j) == 0, usos(j))
	local leyo = platicar(j, "Voy")
	revisar("Se presenta y te da la primera misión, que ya cuenta en el servidor", #leyo >= 2 and ahora() == "cofre" and string.find(leyo[#leyo], "PODER", 1, true) ~= nil, `{#leyo} páginas; {ahora()}`)
	M.tocarNombre(j, "Voy") M.avanzar(0.4)
	revisar("¡VOY! cierra y regresa la pantalla de juego", not charla(j) and j.PlayerGui.Reliquias.Enabled and M.coreGui[j].Backpack == true)
	local exp, monedas = p.exp, p.monedas
	abrirCofre(j, "elegido") M.avanzar(0.6)
	local c = Config.mision("cofre")
	revisar("El cofre dorado paga su misión solo", ahora() == "cambiar" and p.poder ~= "" and p.exp - exp >= c.exp and p.monedas - monedas >= c.monedas, `{ahora()}, +{p.exp - exp} exp, +{p.monedas - monedas} monedas`)
	M.avanzar(6, function() return j.PlayerGui.Senal.Enabled end)
	revisar("Una mano señala el poder en la barra de abajo", j.PlayerGui.Senal.Enabled)
	M.tocarBarra(j, p.poder) M.avanzar(0.6)
	revisar("…y se quita en cuanto lo sacas", atr(j, "Modo") == "poder" and not j.PlayerGui.Senal.Enabled, atr(j, "Modo"))
	atacar(j, 1) M.avanzar(0.6)
	revisar("Con el primer golpe de poder toca la cacería", ahora() == "cazar", ahora())
	for i = 1, 3 do
		vence(e, "Saqueador")
		if i == 2 then revisar("La cuenta va en la pantalla", atr(j, "MisionVa") == 2 and string.find(atr(j, "Mision"), "(2/3)", 1, true) ~= nil, atr(j, "Mision")) end
	end
	local paga = Config.mision("cazar")
	revisar("Cumplida: te dice que regreses por tu premio, y no se paga hasta entonces", ahora() == "cazar" and atr(j, "MisionLista") == true and string.find(atr(j, "Mision"), "Regresa", 1, true) ~= nil, atr(j, "Mision"))
	exp, monedas = p.exp, p.monedas
	local nivel = p.nivel
	vence(e, "Saqueador") -- uno más no cuenta ni la pierde
	revisar("Seguir cazando no la descompone", atr(j, "MisionLista") == true and ahora() == "cazar")
	teletransportar(j, 0, -100) M.avanzar(0.6)
	M.remoto(j, "Mision", "hablar") M.avanzar(0.4)
	revisar("Desde lejos no se cobra", ahora() == "cazar" and atr(j, "MisionLista") == true)
	teletransportar(j, 0, 40) M.avanzar(1)
	teletransportar(j, el.x + 1.5, el.z + 4) M.avanzar(0.8)
	revisar("Al volver te felicita él solo", charla(j) and j.PlayerGui.Charla:FindFirstChild("Recibir", true) ~= nil, if charla(j) then dice(j) else "no habla")
	M.tocarNombre(j, "CerrarCharla") M.avanzar(5)
	revisar("Con la ✕ se calla y no insiste", not charla(j) and ahora() == "cazar")
	exp, monedas, nivel = p.exp, p.monedas, p.nivel
	leyo = conElCazador(j, "Voy")
	local subio = if p.nivel == nivel then p.exp - exp else p.exp + Config.expParaSubir(nivel) - exp
	revisar("Su letrero vuelve a abrir la plática: paga lo justo, una vez, y explica la que sigue", ahora() == "punto" and subio == paga.exp and p.monedas - monedas == paga.monedas and #leyo >= 2, `{ahora()}, +{subio} exp, +{p.monedas - monedas} monedas`)
	M.tocarNombre(j, "Voy") M.avanzar(0.5)
	p.puntos = math.max(p.puntos, 3)
	servidor(function() J.publicar(e) end) M.avanzar(0.4)
	local tocados = {}
	for _ = 1, 6 do -- seguir al dedo hasta que se quite
		local b = senala(j)
		if not b then break end
		table.insert(tocados, b.Name)
		if b.Name == "Menu" then M.pulsar(j, "Menu") else M.tocarNombre(j, b.Name) end
		M.avanzar(0.7)
	end
	-- (con puntos por repartir, el menú ya se abre en HÉROE)
	revisar("El dedo te lleva: el menú y el «+»; con eso se reparte el punto", ahora() ~= "punto" and p.atributos[Config.Atributos[1]] == 1 and tocados[1] == "Menu" and tocados[#tocados] == "Mas" .. Config.Atributos[1] and senala(j) == nil, table.concat(tocados, " → ") .. `; sigue {ahora()}`)
	M.pulsar(j, "Menu") M.avanzar(0.5)
	revisar("Ahora toca pegar con el poder", ahora() == "usar", ahora())
	p.experiencia[p.poder] = 0
	-- ocho golpes de verdad contra alguien muy resistente
	teletransportar(j, -50, -160) M.avanzar(1)
	e.entidad.invulnerable = 1e9
	local quieto = enemigoCerca(raiz(j).Position, function(x) return string.sub(x.Name, 1, 4) ~= "Jefe" end)
	for _, m in Enemigos.lista() do if m.raiz == quieto then m.vida, m.vidaMax, m.listo = 1e7, 1e7, 1e9 end end
	if atr(j, "Modo") ~= "poder" then M.tocarBarra(j, p.poder) M.avanzar(0.5) end
	M.avanzar(40, function()
		if ahora() ~= "usar" then return true end
		mirar(j, quieto.Position)
		if plano(quieto.Position - raiz(j).Position).Magnitude > 16 then teletransportar(j, quieto.Position.X + 8, quieto.Position.Z + 8) end
		e.energia = 1000
		atacar(j, 1)
		return false
	end)
	revisar("Ocho golpes con el poder (o que suba de nivel) y siguen los cofres", ahora() == "cofres", ahora())
	teletransportar(j, -70, -118) M.avanzar(0.6) abrirCofre(j, "comun1") M.avanzar(0.5)
	teletransportar(j, 85, -157) M.avanzar(0.6) abrirCofre(j, "comun2") M.avanzar(0.5)
	revisar("Dos cofres y sigue llevar tu favorito al nivel 4", ahora() == "subir", ahora())
	local pociones = p.consumibles.PocionVida
	servidor(function() J.darExpReliquia(j, "Espada", Config.expHasta(4)) end) M.avanzar(0.4)
	revisar("Al llegar queda lista para cobrar", atr(j, "MisionLista") == true and atr(j, "RelEspada") == 4)
	teletransportar(j, 0, 40) M.avanzar(1)
	conElCazador(j)
	revisar("Regala 3 pociones y manda con el primer jefe, con un consejo", p.consumibles.PocionVida == math.min(Config.TopeObjetos, pociones + 3) and ahora() == "jefe" and not charla(j), `{p.consumibles.PocionVida - pociones} pociones; {ahora()}`)
	p.vencidos.JefePiedra, p.esencias = 1, 3
	servidor(function() J.mision(j, "jefe") end) M.avanzar(0.5)
	leyo = conElCazador(j, "Voy")
	local abre = false
	for _, t in leyo do abre = abre or string.find(t, "ENCARGOS", 1, true) ~= nil end
	revisar("Al vencer al primer jefe te cuenta de los encargos y ofrece verlos", ahora() == "evolucionar" and abre and j.PlayerGui.Charla:FindFirstChild("VerEncargos", true) ~= nil, `{ahora()}; {#leyo} páginas`)
	M.tocarNombre(j, "VerEncargos") M.avanzar(0.8)
	revisar("El botón abre la hoja de encargos del menú", j.PlayerGui.Menu.Enabled and j.PlayerGui.Menu:FindFirstChild("Oferta1", true) ~= nil and not charla(j))
	M.pulsar(j, "Menu") M.avanzar(0.5)
	modulo(j, "Rastro", function(R) sigue = R.sigue end)
	revisar("Desde ahí las flechas doradas ya no salen solas: sólo si las pides", sigue == false)
	-- irse caminando o caer a media plática no deja la pantalla escondida
	for _, x in mapa:GetChildren() do if x:GetAttribute("Vecino") == "Cazador" then teletransportar(j, el.x + 1.5, el.z + 4) M.avanzar(0.3) M.letrero(j, x) end end
	M.avanzar(0.4)
	local hablaba = charla(j)
	teletransportar(j, 40, 40) M.avanzar(0.5)
	revisar("Si te vas a media plática, se cierra", hablaba and not charla(j) and j.PlayerGui.Reliquias.Enabled)
	for _, x in mapa:GetChildren() do if x:GetAttribute("Vecino") == "Cazador" then teletransportar(j, el.x + 1.5, el.z + 4) M.avanzar(0.3) M.letrero(j, x) end end
	M.avanzar(0.4)
	hablaba = charla(j)
	M.pulsar(j, "Menu") M.avanzar(0.5)
	revisar("Abrir el menú a media plática la cierra", hablaba and not charla(j) and j.PlayerGui.Menu.Enabled)
	M.pulsar(j, "Menu") M.avanzar(0.5)
	revisar("…y al cerrar el menú todo vuelve a su lugar", j.PlayerGui.Reliquias.Enabled and M.coreGui[j].Backpack == true)
end

if PARTE == "forja" then
	local j = M.entrar("Ana") robot(j) M.avanzar(3)
	local e = J.estado(j)
	local p = e.partida
	local function ahora() return atr(j, "Encargo") end
	darReliquia(j, "Hielo", 1, 2, 0)
	darReliquia(j, "Espada", 1, 5, 0)
	p.nivel, p.monedas, p.esencias, p.puntos, p.vencidos.JefePiedra = 7, 60, 1, 0, 1
	p.mision, p.avance = mision("evolucionar"), 0
	servidor(function() J.publicar(e) J.mandarInventario(e) J.rotular(e, "Espada") J.rotular(e, "Hielo") end) M.avanzar(0.5)
	local yunque
	for _, x in mapa:GetChildren() do if x.Name == "Forja" and x:FindFirstChildOfClass("ProximityPrompt") then yunque = x end end
	teletransportar(j, 46, 6) M.avanzar(1)
	M.letrero(j, yunque) M.avanzar(0.5)
	revisar("La primera vez, el yunque no abre el menú: la Herrera te explica", charla(j) and not j.PlayerGui.Menu.Enabled and string.find(dice(j), "CATEGORÍA", 1, true) ~= nil, if charla(j) then dice(j) else "")
	platicar(j, "Forjar")
	local falta, ya = 0, 0
	for _, x in j.PlayerGui.Charla:GetDescendants() do
		if string.sub(x.Name, 1, 5) == "Ficha" and x.ClassName == "Frame" then
			local texto, bien
			for _, h in x:GetDescendants() do
				if h.ClassName == "TextLabel" then texto = h.Text end
				if h.ClassName == "ImageLabel" and h.Name == "Palomita" then bien = true end
			end
			if bien then ya += 1 else falta += 1 end
		end
	end
	revisar("Enseña las tres cosas que pide, con palomita en lo que ya traes", ya == 2 and falta == 1, `{ya} con palomita, {falta} sin`)
	M.tocarNombre(j, "Forjar") M.avanzar(0.8)
	revisar("Sin todo, el dedo no te hace apretar nada", j.PlayerGui.Menu.Enabled and senala(j) == nil)
	M.pulsar(j, "Menu") M.avanzar(0.5)
	p.monedas = 400
	servidor(function() J.publicar(e) end) M.avanzar(0.3)
	M.letrero(j, yunque) M.avanzar(0.5)
	local leyo = platicar(j)
	revisar("La segunda vez va al grano", #leyo == 1 and j.PlayerGui.Menu.Enabled, #leyo)
	M.avanzar(0.6)
	local function sigueAlDedo()
		local tocados = {}
		for _ = 1, 8 do
			local b = senala(j)
			if not b then break end
			table.insert(tocados, b.Name)
			M.tocarNombre(j, b.Name) M.avanzar(0.7)
		end
		return table.concat(tocados, " → ")
	end
	local r0 = p.reliquias.Espada
	local por = sigueAlDedo()
	M.avanzar(9, function() return ahora() ~= "evolucionar" and j.PlayerGui.Menu.Enabled end)
	revisar("Siguiendo al dedo se hace la primera evolución", p.reliquias.Espada == r0 + 1 and p.evoluciones == 1 and ahora() == "rework", `{por}; {ahora()}`)
	if j.PlayerGui.Menu.Enabled then M.pulsar(j, "Menu") M.avanzar(0.5) end
	servidor(function() J.darExpReliquia(j, "Espada", Config.expHasta(12) - (p.experiencia.Espada or 0)) end)
	p.esencias, p.monedas = 1, 500
	servidor(function() J.publicar(e) end) M.avanzar(0.5)
	teletransportar(j, 46, 6) M.avanzar(0.6)
	M.letrero(j, yunque) M.avanzar(0.5)
	leyo = platicar(j)
	revisar("Para el primer rework también te enseña: qué es, cuántas veces y qué pide", #leyo == 3 and string.find(leyo[1], "REWORK", 1, true) ~= nil, #leyo)
	M.avanzar(0.6)
	por = sigueAlDedo()
	M.avanzar(9, function() return atr(j, "MisionLista") == true end)
	revisar("Siguiendo al dedo se hace el primer rework", p.reworks.Espada[1] == 1 and p.monedas == 250 and p.esencias == 0, `{por}; {table.concat(p.reworks.Espada)}`)
	revisar("…y queda listo su premio con el viejo cazador", ahora() == "rework" and atr(j, "MisionLista") == true)
	M.avanzar(6)
	if j.PlayerGui.Menu.Enabled then M.pulsar(j, "Menu") M.avanzar(0.5) end
	M.letrero(j, yunque) M.avanzar(0.6)
	revisar("Con la lección aprendida, el yunque abre el menú sin más", j.PlayerGui.Menu.Enabled and not charla(j))
	M.pulsar(j, "Menu") M.avanzar(0.5)
	-- lejos de la forja, el botón te lleva
	p.esencias, p.monedas = 5, 5000
	servidor(function() J.darExpReliquia(j, "Espada", Config.expHasta(20) - (p.experiencia.Espada or 0)) J.publicar(e) end)
	teletransportar(j, 0, -100) M.avanzar(1)
	M.pulsar(j, "Menu") M.avanzar(0.5) M.tocarNombre(j, "Reliquias") M.avanzar(0.4) M.tocarNombre(j, "Rework") M.avanzar(0.5)
	local antes = table.concat(p.reworks.Espada)
	revisar("Lejos del refugio, REWORK enseña lo que pide y el botón dice que te lleva a la forja", M.tocar(j, "IR A LA FORJA") ~= nil)
	M.avanzar(0.6)
	local meta
	modulo(j, "Rastro", function(R) meta = R.a() end)
	revisar("…cierra el menú y te guía", not j.PlayerGui.Menu.Enabled and meta ~= nil and (type(meta) == "string" and meta or meta.id) == "Forja" and table.concat(p.reworks.Espada) == antes, tostring(meta))
end

if PARTE == "encargos" then
	local j = M.entrar("Ana", 71) robot(j) M.avanzar(3)
	local e = J.estado(j)
	local p = e.partida
	darReliquia(j, "Hielo", 1, 5, 0)
	p.nivel, p.puntos = 10, 0
	p.mision, p.avance = mision("fin"), 0
	for _, t in Config.OrdenJefes do p.vencidos[t] = if t == "JefePiedra" then nil else 1 end
	p.diario = Trabajos.dia(M.HORA0 + M.tiempo()) -- el del día ya lo cobró hoy (ése se prueba en `diario`)
	servidor(function() J.publicar(e) end) M.avanzar(0.3)
	M.remoto(j, "Mision", "tomar", 1) M.avanzar(0.4)
	revisar("Antes de vencer al Guardián no hay encargos", p.trabajo == "", p.trabajo)
	p.vencidos.JefePiedra = 1
	servidor(function() J.publicar(e) end) M.avanzar(0.3)
	M.pulsar(j, "Menu") M.avanzar(0.5) M.tocarNombre(j, "Misiones") M.avanzar(0.3) M.tocarNombre(j, "Seccion_encargos") M.avanzar(0.5)
	local function vencio(t) return (p.vencidos[t] or 0) > 0 end
	local ofertas = Trabajos.ofertas(p.nivel, p.hechos, vencio)
	revisar("Después, tres: una cacería, uno distinto y una revancha", #ofertas == 3 and ofertas[1].clase == "caza" and ofertas[3].clase == "jefe" and j.PlayerGui.Menu:FindFirstChild("Oferta3", true) ~= nil, #ofertas)
	M.tocarNombre(j, "Tomar1") M.avanzar(0.5)
	local enPantalla
	modulo(j, "Interfaz", function(I) enPantalla = I.encargo() end)
	revisar("TOMAR lo pone en marcha y sale en la pantalla", p.trabajo == ofertas[1].id and string.find(enPantalla, Trabajos.presa(ofertas[1].tipo), 1, true) ~= nil and string.find(enPantalla, "(0/8)", 1, true) ~= nil, enPantalla)
	M.pulsar(j, "Menu") M.avanzar(0.5)
	M.remoto(j, "Mision", "tomar", 2) M.avanzar(0.4)
	revisar("Con uno en marcha no se toma otro", p.trabajo == ofertas[1].id)
	-- que venza a los que pide y a los que no
	local otro = if ofertas[1].tipo == "Saqueador" then "Centinela" else "Saqueador"
	vence(e, otro)
	revisar("Los que no pidió no cuentan", p.trabajoVa == 0, p.trabajoVa)
	local x0, m0 = 0, 0
	local dar = J.darExp
	local suma = 0
	J.darExp = function(quien, n, ...) if quien == j then suma += n end return dar(quien, n, ...) end
	for i = 1, ofertas[1].meta do
		M.avanzar(40, function() for _, m in Enemigos.lista() do if m.tipo == ofertas[1].tipo and m.vivo then return true end end return false end)
		if i == ofertas[1].meta then suma, m0 = 0, p.monedas end
		vence(e, ofertas[1].tipo)
	end
	local info = Config.Enemigos[ofertas[1].tipo]
	revisar("Al último se paga solo, estés donde estés", p.trabajo == "" and p.hechos == 1 and suma >= ofertas[1].exp + info.exp and p.monedas - m0 >= ofertas[1].monedas, `hechos {p.hechos}; +{suma} de {ofertas[1].exp}+{info.exp}, +{p.monedas - m0} monedas de {ofertas[1].monedas}`)
	-- cada clase cuenta lo suyo
	local function toma(clase)
		for h = p.hechos, p.hechos + 12 do
			for i, t in Trabajos.ofertas(p.nivel, h, vencio) do
				if t.clase == clase then
					p.hechos = h
					M.remoto(j, "Mision", "tomar", i) M.avanzar(0.4)
					return t
				end
			end
		end
		return nil
	end
	local t = toma("poder")
	vence(e, "Saqueador", "Hielo")
	local facil = p.trabajoVa
	vence(e, t.tipo, "Espada")
	local conArma = p.trabajoVa
	M.avanzar(25, function() for _, m in Enemigos.lista() do if m.tipo == t.tipo and m.vivo then return true end end return false end)
	vence(e, t.tipo, "Hielo")
	revisar("«Con tu poder» sólo cuenta lo que vences con tu poder", t ~= nil and conArma == 0 and p.trabajoVa == 1, `{conArma} / {p.trabajoVa}`)
	revisar("…y sólo a los de tu medida, y lo dice", facil == 0 and t.desde > 1 and string.find(t.texto, `de nivel {t.desde} o más`, 1, true) ~= nil, `{facil}: {t.texto}`)
	M.remoto(j, "Mision", "dejar") M.avanzar(0.4)
	revisar("Se puede dejar: no paga ni suma", p.trabajo == "" and p.trabajoVa == 0)
	t = toma("cofres")
	servidor(function() J.hizo(j, "cofre") end) M.avanzar(0.2)
	revisar("Los cofres cuentan en el suyo", t ~= nil and p.trabajoVa == 1, p.trabajoVa)
	-- salir y volver: el encargo sigue ahí
	local suyo, va = p.trabajo, p.trabajoVa
	M.salir(j) M.avanzar(2)
	j = M.entrar("Ana", 71) robot(j) M.avanzar(3)
	e = J.estado(j) p = e.partida
	revisar("Al salir y volver a entrar, tu encargo y su cuenta siguen ahí", p.trabajo == suyo and p.trabajoVa == va and va == 1, `{p.trabajo} {p.trabajoVa}`)
	M.remoto(j, "Mision", "dejar") M.avanzar(0.4)
	t = toma("esquiva")
	for _ = 1, 3 do servidor(function() J.hizo(j, "esquiva") end) M.avanzar(0.1) end
	revisar("Las esquivas justas también", t ~= nil and p.trabajoVa == 3 and p.trabajo ~= "", p.trabajoVa)
	-- el quinto trae cofre
	p.hechos = Config.Encargos.Sellos * 2 - 1
	local sorteos = {}
	local sortear = J.sortear
	J.sortear = function(quien, tabla, origen, ...) table.insert(sorteos, tabla) return sortear(quien, tabla, origen, ...) end
	servidor(function() J.hizo(j, "esquiva") end) M.avanzar(0.5)
	revisar(`Cada {Config.Encargos.Sellos}, un cofre de regalo`, p.hechos == Config.Encargos.Sellos * 2 and #sorteos == 1 and sorteos[1] == Config.Encargos.Cofre, `{p.hechos}: {table.concat(sorteos, ",")}`)
	-- ninguno sube armas ni poderes, para ningún nivel hay menos de tres y todos se leen bien
	local malas, vistas = {}, {}
	for nivel = 1, 50 do
		for h = 0, 23 do
			local ofrece = Trabajos.ofertas(nivel, h, function(jefe) return (Config.Enemigos[jefe].jefe.nivel or 0) <= math.max(nivel, 5) end)
			if #ofrece ~= 3 then table.insert(malas, `nivel {nivel}/{h}: {#ofrece}`) end
			for _, q in ofrece do
				vistas[q.clase] = true
				local z = Trabajos.leer(q.id)
				if not z or z.exp < 5 or z.monedas < 5 or #q.texto > 60 then table.insert(malas, q.id) end
			end
		end
	end
	local clases = 0
	for _ in vistas do clases += 1 end
	revisar("Hay tres para cualquier nivel y salen las seis clases", #malas == 0 and clases == 6, `{clases} clases; {table.concat(malas, ", ", 1, math.min(5, #malas))}`)
	J.sortear, J.darExp = sortear, dar
end

if PARTE == "trampas" then
	local j = M.entrar("Ana") robot(j) M.avanzar(3)
	local e = J.estado(j)
	local p = e.partida
	p.vencidos.JefePiedra = 1
	servidor(function() J.publicar(e) end) M.avanzar(0.3)
	for _, x in { { "tomar", 0 }, { "tomar", 4 }, { "tomar", -1 }, { "tomar", 1.5 }, { "tomar", 0 / 0 }, { "tomar", 1 / 0 }, { "tomar", "1" }, { "tomar" }, { "tomar", {} }, { "dejar", 5 }, { "iniciar" }, { 7 }, {}, { "hablar", 0 / 0 } } do
		M.remoto(j, "Mision", table.unpack(x)) M.avanzar(0.3)
	end
	revisar("Nada raro toma un encargo ni tumba al servidor", p.trabajo == "" and #M.errores == 0, p.trabajo)
	teletransportar(j, 40, 40) M.avanzar(0.6)
	p.mision, p.avance = mision("hablar"), 0
	servidor(function() J.publicar(e) end) M.avanzar(0.3)
	M.remoto(j, "Mision", "hablar") M.avanzar(0.4)
	revisar("Hablar desde lejos no completa la misión", atr(j, "Encargo") == "hablar" and p.mision == mision("hablar"), atr(j, "Encargo"))
	teletransportar(j, el.x + 1.5, el.z + 4) M.avanzar(0.3)
	local exp, monedas = p.exp, p.monedas
	for _ = 1, 30 do M.remoto(j, "Mision", "hablar") end M.avanzar(1)
	revisar("Hablar treinta veces de golpe no paga nada de más", p.exp == exp and p.monedas == monedas and atr(j, "Encargo") == "cofre", `{p.exp - exp} / {p.monedas - monedas}`)
	-- cobrar treinta veces paga una
	p.mision, p.avance = mision("cazar"), 3
	servidor(function() J.publicar(e) end)
	exp, monedas = p.exp, p.monedas
	local nivel = p.nivel
	for _ = 1, 30 do M.remoto(j, "Mision", "hablar") end M.avanzar(1)
	local c = Config.mision("cazar")
	revisar("Cobrar treinta veces de golpe paga una", p.monedas - monedas == c.monedas and p.mision == mision("punto"), `+{p.monedas - monedas}; {atr(j, "Encargo")}`)
	-- partida guardada con basura en lo nuevo
	M.almacen.Reliquias_v1.User_81 = { datos = { version = 8, nivel = 9, mision = 99, avance = -4, trabajo = "caza|JefeDios|1", trabajoVa = "x", hechos = -3, evoluciones = "muchas", vencidos = { JefePiedra = 1 } } }
	M.almacen.Reliquias_v1.User_82 = { datos = { version = 8, nivel = 9, mision = 3, trabajo = "caza|Momia|8", trabajoVa = 900, hechos = 7, vencidos = { JefePiedra = 1 } } }
	local a, b = M.entrar("Beto", 81), M.entrar("Cora", 82) M.avanzar(3)
	local pa, pb = J.estado(a).partida, J.estado(b).partida
	revisar("Un encargo guardado que no existe se olvida", pa.trabajo == "" and pa.hechos == 0 and pa.evoluciones == 0 and Config.Misiones[pa.mision] ~= nil, `{pa.trabajo} {pa.hechos} {pa.mision}`)
	revisar("Una cuenta imposible se recorta: falta al menos uno", pb.trabajo == "caza|Momia|8" and pb.trabajoVa == 7, pb.trabajoVa)
	-- la misión se guarda con su nombre: aunque la lista cambie, regresas a la tuya
	M.salir(b) M.avanzar(6)
	local guardada = M.almacen.Reliquias_v1.User_82.mision
	M.almacen.Reliquias_v1.User_83 = { mision = "jefe", datos = { version = 8, nivel = 9, mision = 3 } }
	M.almacen.Reliquias_v1.User_84 = { mision = "una que no existe", datos = { version = 8, nivel = 3, mision = 5 } }
	local c, d = M.entrar("Dora", 83), M.entrar("Eva", 84) M.avanzar(3)
	revisar("Tu misión se guarda con su nombre", guardada == Config.Misiones[pb.mision].id and J.estado(c).partida.mision == mision("jefe") and J.estado(d).partida.mision == 5, `{guardada}, {J.estado(c).partida.mision}, {J.estado(d).partida.mision}`)
	-- a quien ya no tiene nada que evolucionar no se le pide
	local pc = J.estado(c).partida
	pc.vencidos.JefePiedra = 1
	pc.mision, pc.avance, pc.evoluciones, pc.reliquias = mision("evolucionar"), 0, 0, { Espada = 9, Fuego = 4 }
	servidor(function() J.revisarMision(c) end)
	local pide = pc.mision
	pc.reliquias = { Espada = 9, Fuego = 9 }
	servidor(function() J.revisarMision(c) end) M.avanzar(0.3)
	revisar("Con todo en su forma final, evolucionar se da por hecho", pide == mision("evolucionar") and pc.mision == mision("rework"), `{pide} → {pc.mision}`)
	-- en PC con la mirada fija el ratón está escondido: para contestarle tiene que verse
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
	M.avanzar(0.3)
	M.tecla(j, "LeftControl") M.avanzar(0.3)
	local function raton()
		local se = nil
		M.lanzarEn(j, function() se = M.servicios.UserInputService.MouseIconEnabled end)
		return se
	end
	local fija = raton()
	conElCazador(j, "Voy") M.avanzar(0.2)
	revisar("Con la mirada fija, al platicar se vuelve a ver el ratón", fija == false and charla(j) and raton() == true, `{fija} {charla(j)} {raton()}`)
end

if PARTE == "tamanos" then
	-- todo lo que dicen los dos, en cada aparato: nada se corta, nada se sale y los botones miden lo que un dedo
	local UIS = M.servicios.UserInputService
	local j = M.entrar("Ana") robot(j) M.avanzar(3)
	J.estado(j).entidad.invulnerable = 1e9
	local e = J.estado(j)
	teletransportar(j, el.x + 1.5, el.z + 4) M.avanzar(0.6)
	platicar(j)
	local Relatos
	modulo(j, "Relatos", function(R) Relatos = R end)
	local textos = {} -- { t, tarea, fichas, botones }
	for _, t in Relatos.Saludo do table.insert(textos, { t = t }) end
	for _, m in Config.Misiones do
		for i, t in Relatos.da(m.id) do table.insert(textos, { t = t, m = m }) end
		if m.regresa then table.insert(textos, { t = Relatos.paga(m.id), m = m, paga = true }) end
	end
	table.insert(textos, { t = Relatos.Encargos })
	table.insert(textos, { t = Relatos.EncargoAMedias, m = Config.mision("jefe") })
	table.insert(textos, { t = Relatos.EncargoDelDia, m = Config.mision("jefe") })
	for _, q in Relatos.Forja do for _, t in q do table.insert(textos, { t = t, herrera = true }) end end
	for _, t in { Relatos.ForjaLista, Relatos.ForjaFalta } do table.insert(textos, { t = "Para hacerle un rework a tu Katana del Dragón pido esto. " .. t, herrera = true, pide = true }) end
	for _, q in { { 896, 414, "Touch", true }, { 640, 320, "Touch" }, { 667, 375, "Touch" }, { 1180, 820, "Touch" }, { 1024, 768, "Touch" }, { 1366, 768, "KeyboardAndMouse" }, { 1920, 1080, "KeyboardAndMouse" }, { 1280, 720, "Gamepad" } } do
		if q[4] then M.conMuesca() end
		UIS.PreferredInput = M.Enum.PreferredInput[q[3]]
		cam.ViewportSize = { X = q[1], Y = q[2] }
		M.avanzar(0.6)
		local mal, alto = {}, 0
		for _, x in textos do
			local fichas = if x.pide then { { icono = "Maldicion", texto = "Nivel 14 de 14", bien = true }, { icono = "Esencia", texto = "1 de 1", bien = true }, { icono = "Monedas", texto = "250 de 250", bien = false } }
				elseif x.m and (x.paga or x.m.exp > 0) then { { icono = "Nivel", texto = "+" .. x.m.exp }, { icono = "Monedas", texto = "+" .. x.m.monedas } } else nil
			modulo(j, "Dialogo", function(D)
				local I = M.modulo("Players/Ana/PlayerScripts/Interfaz")
				D.abrir({ quien = if x.herrera then "herrera" else "cazador", nombre = if x.herrera then "HERRERA" else "CAZADOR", paginas = { {
					t = I.pista(x.t), tarea = if x.m and not x.paga then { icono = x.m.icono, texto = I.pista(x.m.texto) } else nil, fichas = fichas,
					botones = if x.m then { { nombre = "Voy", texto = "¡VOY!", hacer = function() end }, { nombre = "VerEncargos", texto = "ENCARGOS", hacer = function() end } } else nil,
				} } })
			end)
			M.avanzar(0.35)
			local g = j.PlayerGui.Charla
			local l = g:FindFirstChild("Dice", true)
			local pide = M.servicios.TextService:GetTextSize(l.Text, M.tamano(l) - M.letra, l.Font, M.v2(l.Size.X.Offset, 1e5)).Y
			if pide > l.Size.Y.Offset + 1 then table.insert(mal, `pide {math.floor(pide)} y tiene {math.floor(l.Size.Y.Offset)}: {string.sub(x.t, 1, 40)}`) end
			for _, y in g:GetDescendants() do
				if y.ClassName == "TextLabel" and y ~= l and y.Font == M.Enum.Font.Oswald and not y.TextScaled and y.Text ~= "" and M.ancho(y.Text, y.Font, M.tamano(y)) > y.Size.X.Offset + 1 then
					table.insert(mal, `cortado «{y.Text}»`)
				end
			end
			local botones = {}
			for _, z in M.foto({ gui = j, soloPantalla = true }) do
				if z.nombre == "Cuadro" then alto = math.max(alto, z.h) end
				if z.clase == "TextButton" and not z.roblox and z.nombre ~= "Seguir" then
					if z.x < -0.5 or z.y < -0.5 or z.x + z.w > q[1] + 0.5 or z.y + z.h > q[2] + 0.5 then table.insert(mal, `se sale {z.nombre}`) end
					if q[3] == "Touch" and math.min(z.w, z.h) < 32 then table.insert(mal, `{z.nombre} mide {math.floor(z.w)}×{math.floor(z.h)}`) end
					for _, o in botones do if z.x < o.x + o.w - 1 and o.x < z.x + z.w - 1 and z.y < o.y + o.h - 1 and o.y < z.y + z.h - 1 then table.insert(mal, `{z.nombre} encima de {o.nombre}`) end end
					table.insert(botones, z)
				end
			end
		end
		modulo(j, "Dialogo", function(D) D.cerrar() end)
		revisar(`{q[1]}×{q[2]}: las {#textos} páginas caben completas, con sus botones`, #mal == 0, `{#mal}: {table.concat(mal, "; ", 1, math.min(4, #mal))}`)
		revisar(`…y el cuadro deja ver el mundo`, alto < q[2] * 0.52, `{math.floor(alto)} de {q[2]}`)
	end
end
fin()
