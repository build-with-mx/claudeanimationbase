-- PARTES: parte=cuentas | parte=mapa | parte=escena
-- Las reliquias de los cofres: que salgan tan seguido como dice el menú (ni más ni menos), que la racha seca se cobre, que lo que no trae
-- reliquia pague el doble, y que la escena enseñe la que es sin tapar nada ni dejar nada tirado.
if M.datos.parte == "escena" then vestir() end
local f = fuente("ServerScriptService/Juego/Cofres")
f.fuente = string.gsub(f.fuente, "return Cofres%s*$", "(Cofres :: any).abrir = abrir\nreturn Cofres\n")
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Cofres = M.modulo("ServerScriptService/Juego/Cofres")
local Datos = M.modulo("ServerScriptService/Juego/Datos")
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Habilidades = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Remotos = M.modulo("ReplicatedStorage/Compartido/Remotos")
for _, x in Config.Enemigos do x.alerta = 0 end
local TIPOS = { "Comun", "Raro", "Infernal" }
local DE_COFRE = {} -- las que salen de cofres
for _, id in Habilidades.Orden do if not Habilidades.Familias[id].origen then table.insert(DE_COFRE, id) end end
local function cofreDe(id) for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("CofreId") == id then return x end end end
local DE = { Comun = "comun1", Raro = "raro1", Infernal = "infernal1" }
local function servidor(f) M.lanzarEn("servidor", f) end
local a = M.entrar("Ana", 71)
robot(a)
M.avanzar(4)
local e = J.estado(a)
local p = e.partida
p.mision = mision("fin")

if M.datos.parte == "cuentas" then
	-- ===== Quién empieza cómo =====
	revisar("Quien empieza trae asegurado su primer cofre, sea cual sea", Datos.nueva().secos == Config.PrimerCofre and p.secos == Config.PrimerCofre and Botin.trae("Comun", Config.PrimerCofre, 1) == 100
		and Botin.trae("Raro", Config.PrimerCofre, 1) == 100 and Botin.trae("Infernal", Config.PrimerCofre, 1) == 100, p.secos)
	revisar("…y no está regalado de más: con uno menos ya no sería seguro el común", Botin.trae("Comun", Config.PrimerCofre - 1, 1) < 100)
	local raras = {}
	for _, x in { { nil, 0 }, { 7, 7 }, { -3, 0 }, { 1e9, 100 }, { 2.7, 2 }, { "nueve", 0 }, { true, 0 }, { {}, 0 }, { 7, 35, 8 }, { 18, Config.PrimerCofre, 8 }, { 40, Config.PrimerCofre, 8 }, { 0, 0, 8 }, { "nueve", 0, 8 } } do
		local q = Datos.normalizar({ version = x[3] or 9, nivel = 6, reliquias = { Espada = 2, Fuego = 1, Lanza = 1 }, secos = x[1] })
		if q.secos ~= x[2] then table.insert(raras, `{tostring(x[1])} → {tostring(q.secos)}`) end
	end
	revisar("Una partida vieja, o con basura, empieza la cuenta bien", #raras == 0, table.concat(raras, "; "))
	local casi, gasto = Datos.normalizar({ version = 8, nivel = 2, reliquias = { Espada = 1, Hielo = 1 } }), Datos.normalizar({ version = 8, nivel = 2, reliquias = { Espada = 1, Hielo = 1 }, secos = 0 })
	revisar("Quien apenas empezaba conserva su primer cofre seguro; quien ya lo usó, no", casi.secos == Config.PrimerCofre and gasto.secos == 0, `{casi.secos} / {gasto.secos}`)

	-- ===== Miles de cofres, abiertos por el servidor de verdad (sin que nadie los mire: sólo las cuentas) =====
	local C = M.modulo("ServerScriptService/Juego/Combate")
	local efecto, aviso, botin = C.efecto, J.aviso, Remotos.Botin
	local ultimo, avisos = nil, {}
	C.efecto = function(tipo, _, d) if tipo == "cofre" then ultimo = d end end
	J.aviso = function(_, t) table.insert(avisos, t) end
	local callado = setmetatable({ FireClient = function() end }, { __index = botin })
	local mandar, publicar = J.mandarInventario, J.publicar
	local function abre(tipo) -- lo vacía y lo vuelve a abrir
		local id = DE[tipo]
		p.cofres[id] = nil
		ultimo = nil
		table.clear(avisos)
		local monedas, venta = p.monedas, 0
		local tenia = table.clone(p.reliquias)
		Cofres.abrir(a, e, { id = id, tipo = tipo, parte = cofreDe(id) })
		local clave = ultimo and ultimo.sale
		local familia, rareza
		if clave then
			familia, rareza = Botin.leer(clave)
			if ultimo.repetida then venta = Botin.de(familia, rareza).venta end
		end
		return familia, rareza, ultimo and ultimo.repetida, p.monedas - monedas - venta, tenia
	end
	local VECES = tonumber(M.datos.veces) or 1200
	local salen, categorias = {}, {}
	for _, tipo in TIPOS do
		local traen, racha, peor, malas, tabla = 0, 0, 0, {}, {}
		local propia, propias = Config.Cofres[tipo].propia, 0 -- la que sólo sale en ese cofre
		p.secos = 0
		for i = 1, VECES do
			servidor(function()
				local antes = p.secos
				local familia, rareza, repetida, monedas = abre(tipo)
				local base = Config.Cofres[tipo].monedas
				if familia then
					traen += 1
					peor, racha = math.max(peor, racha), 0
					if familia == propia then propias += 1 else salen[familia] = (salen[familia] or 0) + 1 end
					tabla[rareza] = (tabla[rareza] or 0) + 1
					if p.secos ~= 0 then table.insert(malas, `la racha no regresa a cero ({p.secos})`) end
					if monedas ~= (if repetida then base * 2 else base) then table.insert(malas, `{monedas} monedas con {if repetida then "repetida" else "nueva"}`) end
					if #avisos > 0 and string.find(avisos[1], "Sin reliquia", 1, true) then table.insert(malas, "avisa «sin reliquia» con reliquia") end
				else
					racha += 1
					if p.secos ~= antes + 1 then table.insert(malas, `la racha no sube ({antes} → {p.secos})`) end
					if monedas ~= base * 2 then table.insert(malas, `{monedas} monedas sin reliquia`) end
					local dijo = avisos[1] or ""
					if not string.find(dijo, `+{monedas} monedas`, 1, true) or not string.find(dijo, `+{Config.SubeCofre}%`, 1, true) then table.insert(malas, `avisa «{dijo}» y dio {monedas}`) end
				end
			end)
			if i % 60 == 0 then M.avanzar(1 / 30) end
		end
		-- lo que debe salir a la larga con esa base y esa racha
		local largo, sigue = 0, 1
		for s = 0, 200 do
			largo += sigue
			sigue *= 1 - Botin.trae(tipo, s, 1) / 100
		end
		local toca, sale = 100 / largo, traen / VECES * 100
		local margen = 3.4 * math.sqrt(toca * (100 - toca) / VECES)
		revisar(`{Config.Cofres[tipo].nombre}: trae reliquia {math.floor(toca + 0.5)} de cada 100`, math.abs(sale - toca) < margen, string.format("salió %.1f (±%.1f)", sale, margen))
		revisar("…y cada uno paga y avisa lo que dice", #malas == 0, `{#malas}: {table.concat(malas, "; ", 1, math.min(4, #malas))}`)
		local tope = math.ceil((100 - Config.Cofres[tipo].reliquia) / Config.SubeCofre)
		revisar("…sin rachas eternas", peor <= tope, `la peor, {peor} seguidos sin nada (tope {tope})`)
		-- la categoría sigue su tabla (las dos más comunes, que son las que se pueden contar)
		local mal = {}
		local total = 0
		for _, x in Botin.Tablas[tipo] do total += x end
		for r = 1, 3 do
			local debe = Botin.Tablas[tipo][r] / total * 100
			local hubo = (tabla[r] or 0) / math.max(1, traen) * 100
			if math.abs(debe - hubo) > 3.4 * math.sqrt(debe * (100 - debe) / math.max(1, traen)) + 0.6 then table.insert(mal, string.format("%s %.1f en vez de %.1f", Botin.Rarezas[r].nombre, hubo, debe)) end
		end
		revisar("…de la categoría que dice su tabla", #mal == 0, table.concat(mal, "; "))
		if propia then
			local quiere, hubo = Config.PartePropia * 100, propias / math.max(1, traen) * 100
			revisar(`…y {Habilidades.Familias[propia].nombre}, que sólo sale ahí, es {quiere} de cada 100`, math.abs(hubo - quiere) < 3.4 * math.sqrt(quiere * (100 - quiere) / math.max(1, traen)), string.format("salió %.1f de %d", hubo, traen))
		end
	end
	local deMas, falta, suma = {}, {}, 0
	for id, n in salen do suma += n if not table.find(DE_COFRE, id) then table.insert(deMas, `{id} ×{n}`) end end
	for _, id in DE_COFRE do if (salen[id] or 0) < suma / #DE_COFRE * 0.6 then table.insert(falta, `{id}: {salen[id] or 0} de {suma}`) end end
	revisar("El Rayo, y lo que es de cada jefe, nunca sale de un cofre", #deMas == 0 and not table.find(DE_COFRE, "Rayo"), table.concat(deMas, ", "))
	revisar(`Las {#DE_COFRE} que sí, salen parejas`, #DE_COFRE >= 5 and #falta == 0, table.concat(falta, "; "))

	-- ===== El cofre que ya era seguro trae una que no tienes (o, si salió de una categoría que ninguna de las que faltan alcanza, mejora una tuya) =====
	local repite, vacio, quiza = 0, 0, 0
	for i = 1, 480 do
		local lleva = { Espada = 1 + i % 2 } -- la espada la tiene todo mundo desde que empieza
		for k, id in DE_COFRE do if id ~= "Espada" and (i // 2 ^ (k - 1)) % 2 == 1 then lleva[id] = 1 + i % 3 end end
		local tiene = 0
		for _ in lleva do tiene += 1 end
		if tiene < #DE_COFRE then
			p.reliquias, p.poder = lleva, ""
			p.secos = Config.PrimerCofre
			servidor(function()
				local familia, rareza, repetida, _, tenia = abre(TIPOS[1 + i % 3])
				if not familia then
					vacio += 1
				elseif repetida then
					repite += 1
				elseif tenia[familia] then
					for _, id in Botin.salen(rareza) do if not tenia[id] then repite += 1 break end end
				end
			end)
			quiza += 1
		end
		if i % 60 == 0 then M.avanzar(1 / 30) end
	end
	revisar("El primer cofre de tu vida siempre trae una que no tienes", quiza > 200 and vacio == 0 and repite == 0, `{vacio} vacíos y {repite} repetidas en {quiza}`)
	p.reliquias, p.poder = {}, ""
	for _, id in DE_COFRE do p.reliquias[id] = Habilidades.Familias[id].tope end
	p.secos = 100
	local bien = false
	servidor(function() local familia, _, repetida, monedas = abre("Comun") bien = familia ~= nil and repetida == true and monedas == Config.Cofres.Comun.monedas * 2 end)
	revisar("Con todas ya, la repetida se vende y el cofre paga doble", bien)

	for _, tipo in TIPOS do
		local propia, otras = Config.Cofres[tipo].propia, 0
		if not propia then continue end
		for _ = 1, 40 do
			p.reliquias, p.poder = {}, ""
			for _, id in DE_COFRE do p.reliquias[id] = Habilidades.Familias[id].tope end
			p.secos = Config.PrimerCofre
			servidor(function()
				local familia, rareza = abre(tipo)
				if familia ~= propia and Habilidades.Familias[propia].tope >= rareza then otras += 1 end
			end)
		end
		revisar(`A quien sólo le falta {Habilidades.Familias[propia].nombre}, su cofre seguro le da ésa`, otras == 0, `{otras} de 40 dieron otra`)
	end

	-- ===== Con runas de suerte y de monedas =====
	p.runas, p.ranuras = { JefeFaraon = 5 }, { "JefeFaraon", "", "" }
	local suerte = J.suerte(a)
	p.secos = 0
	local malas = {}
	for i = 1, 120 do
		servidor(function()
			local familia, _, _, monedas = abre("Comun")
			if not familia and not string.find(avisos[1] or "", `+{monedas} monedas`, 1, true) then table.insert(malas, `{avisos[1]} / {monedas}`) end
			if not familia and monedas <= Config.Cofres.Comun.monedas * 2 then table.insert(malas, `sin su premio de runa: {monedas}`) end
		end)
	end
	M.avanzar(0.1)
	revisar("Con suerte o sin ella, cada cofre seco sube lo que dice el aviso", math.abs(Botin.trae("Comun", 1, suerte) - Botin.trae("Comun", 0, suerte) - Config.SubeCofre) < 1e-6)
	revisar("La runa del Faraón sube la probabilidad, y el aviso dice las monedas que de verdad cayeron", suerte > 1 and Botin.trae("Comun", 0, suerte) > Botin.trae("Comun", 0, 1) and #malas == 0, `×{suerte}; {malas[1] or ""}`)
	C.efecto, J.aviso = efecto, aviso
	fin()
	return
end

local gui = a.PlayerGui
local function dice(raiz, t) for _, x in raiz:GetDescendants() do if x:IsA("TextLabel") and x.Text == t then return x end end end
if M.datos.parte == "mapa" then
	-- ===== Lo que lee la gente =====
	local anuncios = {}
	M.lanzarEn(a, function() Remotos.Aviso.OnClientEvent:Connect(function(t) table.insert(anuncios, t) end) end)
	p.reliquias, p.poder = { Espada = 1 }, ""
	p.secos = 3
	servidor(function() J.publicar(e) J.mandarInventario(e) end)
	M.avanzar(0.3)
	revisar("El cliente sabe tu racha", atr(a, "Secos") == 3, atr(a, "Secos"))
	M.pulsar(a, "Menu") M.avanzar(0.6) M.tocarNombre(a, "Jefes") M.avanzar(0.4) M.tocarNombre(a, "Tarjeta_Cofres") M.avanzar(0.5)
	local pag = gui.Menu
	local faltan = {}
	for _, tipo in TIPOS do
		local n = Botin.trae(tipo, 3, 1)
		local quiere = if n >= 100 then "SEGURA" else `{n}%`
		if not dice(pag, quiere) then table.insert(faltan, `{tipo} {quiere}`) end
	end
	revisar("La hoja de cofres dice tu probabilidad de hoy en cada uno", #faltan == 0, table.concat(faltan, ", "))
	p.secos = Config.PrimerCofre
	servidor(function() J.publicar(e) end)
	M.avanzar(0.6)
	revisar("…y si cambia con la hoja abierta, se repinta", dice(pag, "SEGURA") ~= nil and dice(pag, "11%") == nil)
	M.tocarNombre(a, "Cerrar") M.avanzar(0.5)
	local D
	M.lanzarEn(a, function() D = M.modulo("Players/Ana/PlayerScripts/Menu/Datos") end)
	local mal = {}
	for _, id in Habilidades.Orden do
		local dice0, origen = nil, Habilidades.Familias[id].origen
		M.lanzarEn(a, function() dice0 = D.deDonde(id) end)
		if (string.find(dice0, "Sólo lo suelta", 1, true) ~= nil) ~= (origen == "jefe") or (string.find(dice0, "cofres", 1, true) ~= nil) ~= (origen == nil or origen == "infernal") then table.insert(mal, `{id} ({origen or "cofres"}): {dice0}`) end
	end
	revisar("Cada reliquia dice de dónde sale de verdad", #mal == 0, table.concat(mal, " / "))

	-- ===== Una vuelta de verdad, caminando =====
	p.secos = 0
	Botin.trae = (function(trae) return function(...) return if M.nada then 0 elseif M.segura then 100 else trae(...) end end)(Botin.trae)
	M.nada = true
	local monedas = p.monedas
	teletransportar(a, -70, -118) M.avanzar(0.8)
	abrirCofre(a, "comun1") M.avanzar(1)
	revisar("Un cofre sin reliquia: doble de monedas, racha +1 y se lee en pantalla", p.monedas - monedas == Config.Cofres.Comun.monedas * 2 and p.secos == 1 and atr(a, "Secos") == 1
		and #anuncios >= 1 and string.find(table.concat(anuncios, "|"), "Sin reliquia esta vez", 1, true) ~= nil, `+{p.monedas - monedas}, {p.secos}; {table.concat(anuncios, " | ")}`)
	revisar("…y no enseña ninguna", next(p.reliquias, "Espada") == nil)
	M.nada, M.segura = false, true
	monedas = p.monedas
	teletransportar(a, 85, -157) M.avanzar(0.8)
	abrirCofre(a, "comun2") M.avanzar(1)
	local tiene = 0
	for _ in p.reliquias do tiene += 1 end
	revisar("El que ya era seguro trae una que no tenía, y la racha regresa a cero", tiene == 2 and p.secos == 0 and atr(a, "Secos") == 0 and p.monedas - monedas == Config.Cofres.Comun.monedas, `{tiene} reliquias, +{p.monedas - monedas}`)
	-- lo que compra en la tienda y el regalo del cazador siguen siendo seguros
	M.segura, M.nada = false, true
	p.monedas = Config.Tienda.CofreComun
	teletransportar(a, 30, -30) M.avanzar(0.8)
	local sorteos = 0
	local sorteo = J.sortear
	J.sortear = function(...) sorteos += 1 return sorteo(...) end
	M.remoto(a, "Comprar", "CofreComun") M.avanzar(0.3)
	revisar("El de la Tienda siempre trae una, y no toca tu racha", sorteos == 1 and p.monedas < Config.Tienda.CofreComun and p.secos == 0, `{sorteos} sorteos, quedan {p.monedas}`)
	fin()
	return
end

-- ===== La escena =====
M.avanzar(6)
local darObjeto, sortear = J.darObjeto, J.sortear
local function trozos(j) -- lo que hay dibujado de la reliquia: las piezas del modelo que sube
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetChildren() do if x.Name == "EnMano" then return x end end
		end
	end
end
local function cuenta(j) -- las piezas sueltas de efectos (los cuerpos de vecinos y enemigos van y vienen solos)
	local n = 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetChildren() do if x.Name == "Part" or x.Name == "EnMano" then n += 1 + #x:GetDescendants() end end
		end
	end
	return n
end
local function caso(id, familia, rareza, repetida, mientras)
	p.reliquias, p.poder = { Espada = 1 }, ""
	if repetida then p.reliquias[familia] = rareza end
	p.secos = 100
	p.cofres[id] = nil
	J.sortear = function(j, _, origen) return darObjeto(j, familia, rareza, origen) end
	J.darObjeto = function(j, _, _, origen) return darObjeto(j, familia, rareza, origen) end
	local c = cofreDe(id)
	local lejos = (c.CFrame * M.CFrame.new(1.5, 0, -14)).Position
	teletransportar(a, lejos.X, lejos.Z) M.avanzar(1.5)
	local antes = cuenta(a)
	abrirCofre(a, id)
	mirar(a, c.Position)
	local vio = { alto = -1e9, cuando = nil, fin = nil }
	local t0 = M.tiempo()
	for _ = 1, 110 do
		M.avanzar(1 / 30)
		local m = trozos(a)
		if m then
			vio.cuando = vio.cuando or M.tiempo() - t0
			for _, x in m:GetDescendants() do
				if x.ClassName == "Weld" and x.Part1.Transparency < 0.9 then -- el simulador sólo mueve lo soldado en las fotos: se saca de la base
					vio.alto = math.max(vio.alto, (x.Part0.CFrame * x.C0).Position.Y - c.Position.Y)
				end
			end
		elseif vio.cuando and not vio.fin then
			vio.fin = M.tiempo() - t0
		end
		if mientras then mientras(M.tiempo() - t0) end
	end
	M.avanzar(2.5)
	J.sortear, J.darObjeto = sortear, darObjeto
	return vio, antes, cuenta(a), c
end
for _, q in { { "elegido", "Hielo", 1 }, { "raro1", "Martillo", 3 }, { "infernal1", "Fuego", 8 }, { "comun2", "Lanza", 1, true } } do
	local id, familia, rareza, repetida = table.unpack(q)
	J.estado(a).entidad.invulnerable = 1e9
	local vio, antes, luego = caso(id, familia, rareza, repetida)
	revisar(`{id}: la reliquia sale del cofre, se ve y se va`, vio.cuando ~= nil and vio.cuando < 0.6 and vio.fin ~= nil and vio.fin > 1.5 and vio.fin < 3, `sale a los {vio.cuando}, se va a los {vio.fin}`)
	revisar("…sin subirse de la pantalla ni dejar nada tirado", vio.alto > 4 and vio.alto < 12 and luego <= antes, string.format("sube a %.1f; %d piezas antes y %d después", vio.alto, antes, luego))
end
-- bajo techo cabe
local vio = caso("comun1", "Lanza", 1)
revisar("En la gruta no atraviesa el techo", vio.cuando ~= nil and vio.alto > 2 and vio.alto < 9, string.format("sube a %.1f", vio.alto))
-- el que abre se va del juego a media escena, y otro lo estaba viendo
local b = M.entrar("Beto", 72)
robot(b)
M.avanzar(12, function() return J.estado(b) ~= nil end)
M.avanzar(3)
J.estado(b).entidad.invulnerable = 1e9
local cb = cofreDe("raro2")
local lado = (cb.CFrame * M.CFrame.new(6, 0, -16)).Position
teletransportar(b, lado.X, lado.Z) M.avanzar(1)
local previas = cuenta(b)
local visto = false
caso("raro2", "Hielo", 2, false, function(t)
	if trozos(b) then visto = true end
end)
revisar("Quien anda cerca también la ve", visto)
p.reliquias, p.poder = { Espada = 1 }, ""
p.cofres.raro2 = nil
p.secos = 100
J.sortear = function(j, _, origen) return darObjeto(j, "Fuego", 2, origen) end
abrirCofre(a, "raro2") M.avanzar(0.7)
revisar("(a media escena)", trozos(b) ~= nil)
M.salir(a)
M.avanzar(5)
J.sortear = sortear
revisar("Si quien lo abrió se va, la escena acaba bien para los demás", trozos(b) == nil and cuenta(b) <= previas and #M.errores == 0, `{previas} → {cuenta(b)}; {#M.errores} errores`)
fin()
