--!strict
-- Pestaña Reliquias, dividida en dos: ARMAS y PODERES (juntas confundían). Cada sección enseña sólo lo suyo: tarjetas con el marco de
-- su categoría (las que faltan, en silueta).
-- A la derecha, la ficha de la elegida: vista grande, nivel, sus 4 ataques, su gema y UN botón principal (equipar, unir en el altar,
-- despertar o evolucionar). Tocar un ataque abre su hoja: qué tan fuerte es hoy y cuánto sube cada atributo al despertarlo
-- (antes » después). Tocar la gema abre su camino: las 9 categorías por las que pasa, su don y su forma final.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local Vista3D = require(script.Parent:WaitForChild("Vista3D"))
local num = Datos.num

local yo = Players.LocalPlayer
local Reliquias = {}

local elegida: string? = nil -- la reliquia que enseña la ficha (y, con ella, si estás viendo armas o poderes)
local EVOLUCION = 5 -- la quinta casilla: no es un ataque, es su camino de categorías
local ataque: number? = nil -- el ataque con la hoja abierta (o EVOLUCION)
local desde: number? = nil -- el rework (o el paso) que tenía al apretar el botón: cuando ya subió, la hoja enseña lo que ganó
local eraActual = "" -- la ficha pintada la última vez y si era la que llevabas
local GANA = Color3.fromRGB(140, 240, 150)

function Reliquias.olvidar()
	ataque, desde, eraActual = nil, nil, ""
end
-- ¿Se apretó «Despertar» o «Evolucionar» y falta enseñar cuánto subió? (lo pregunta el menú al acabar la escena de la forja)
function Reliquias.esperaForja(): boolean
	return ataque ~= nil and desde ~= nil
end
-- Las dos secciones: cuál, su título y su dibujo.
local SECCIONES = { { "arma", "ARMAS", "Fuerza" }, { "poder", "PODERES", "Poder" } }
local function tipoVisto(): string
	return if elegida then Habilidades.Familias[elegida].tipo else "arma"
end
local function hojaAbierta(): boolean
	return ataque ~= nil and elegida ~= nil and Datos.reliquias[elegida] ~= nil
end
-- Al entrar a una sección se ve lo que llevas puesto de ese tipo (o lo primero que haya).
local function verSeccion(tipo: string)
	elegida, ataque, desde = (Datos.equipada(tipo)) or Datos.todas(tipo)[1], nil, nil
end
function Reliquias.ayuda(): { string }
	return {
		"Llevas un arma y un poder a la vez. Arriba escoges qué ver: ARMAS o PODERES.",
		"Cada uno sube de nivel SÓLO si lo usas: así pega más y abre sus ataques.",
		`Cada nivel da +{Config.Reliquia.DanoPorNivel * 100}% de daño.`,
		"Toca un ataque para ver qué tan fuerte es.",
		"Toca la gema para ver su camino: sube de categoría con suerte (si te sale una mejor) o en la forja del refugio, con esencias y monedas.",
		"Cada reliquia tiene su tope según su tipo. Después sigue subiendo como +1, +2… hasta su forma final: todas terminan igual de fuertes, cada una con su propio don.",
		"Despertar (rework): en la forja del refugio despiertas UN ataque a la vez y le suben TODOS sus atributos.",
		`El poder se une a ti: sólo se cambia en el Altar del refugio. Cuesta {Config.Altar.Monedas} monedas y después el altar descansa {Config.Altar.Espera / 60} min.`,
		"Cada poder conserva su nivel aunque lo cambies.",
		"Si te sale una reliquia que ya tienes en mejor categoría, la tuya sube y conserva su nivel.",
	}
end

local function relacion(familia: string): string
	local f = Habilidades.Familias[familia]
	local a, b = f.fuerteContra, f.debilContra
	if not a or not b then
		return if f.tipo == "arma" then "Equilibrada: sin ventajas ni debilidades" else "Equilibrado: sin ventajas ni debilidades"
	end
	return `Fuerte contra {Habilidades.Familias[a].corto} · débil contra {Habilidades.Familias[b].corto}`
end
local function estrellas(padre: Instance, x: number, y: number, cuantas: number)
	for k = 1, cuantas do
		Kit.pieza(padre, "Estrella", x + (k - 1) * 18, y)
	end
end

-- Con qué revienta la reliquia de siempre y con qué en su segundo color. Las runas revientan como el Guardián.
local function estallidos(e: string): { string }
	return { if e == "Runas" then "EstGuardianEstalla" else `Est{e}Estalla`, `Est{e}2Estalla` }
end
-- Los tres pasos de un ataque, uno junto al otro y animados: normal, con los dos colores y todo en el segundo. Con marco, el que ya tienes.
local PASOS = 66 -- lo menos que miden de alto
local function pasosDeRework(l: Kit.Limpia, padre: Instance, e: string, rework: number, x: number, y: number, w: number, h: number)
	local ancho = math.floor((w - 12) / 3)
	local suyo, otro = table.unpack(estallidos(e))
	for k, nombre in { "Normal", "Rework I", "Rework II" } do
		local c = Kit.caja(padre, x + (k - 1) * (ancho + 6), y, ancho, h)
		c.Name = "Paso" .. (k - 1)
		Kit.pieza(c, "Hueco", 0, 0, ancho, h)
		local lado = math.min(h - 20, ancho - 16)
		local function revienta(que: string, tam: number, aparte: number, tarda: number?)
			Kit.estampa(l, c, que, (ancho - tam) / 2 + aparte, 2 + (lado - tam) / 2, tam, tarda)
		end
		if k == 1 then
			revienta(suyo, lado * 0.85, 0)
		elseif k == 2 then
			local aparte = math.min(lado * 0.42, (ancho - lado) / 2 - 4)
			revienta(suyo, lado, -aparte)
			revienta(otro, lado, aparte, 0.12)
		else -- entero en el segundo y, por dentro, el de siempre
			revienta(otro, lado, 0)
			revienta(suyo, lado * 0.45, 0, 0.2)
		end
		if k - 1 == rework then
			Kit.pieza(c, "TarjetaFilo", 0, 0, ancho, h, if rework > 0 then Habilidades.Familias[e].despierta.color else Kit.CLARO)
		end
		Kit.texto(c, nombre, 0, h - 20, ancho, 16, 14, if k - 1 == rework then Kit.BLANCO else Kit.TENUE, "centro")
	end
end

-- La hoja de su camino: los 9 pasos, lo que gana con el siguiente, su don y lo que pide la forja.
local function hojaEvolucion(ctx: Kit.Ctx, padre: Instance, e: string, sw: number, alto: number)
	local fam, paso, nivel = Habilidades.Familias[e], Datos.reliquias[e], num("Rel" .. e)
	local listo = desde ~= nil and paso > desde -- acaba de evolucionar
	local a = if listo and desde then desde else paso
	local b = math.min(a + 1, Botin.FINAL)
	local antes, luego = Botin.de(e, a), Botin.de(e, b)
	local pase = fam.origen == "pase"
	local f = Kit.caja(padre, 0, 12, sw, alto - 12) -- debajo de la placa del título
	local volver = Kit.boton(f, "Piedra", 16, 16, 50, 46, function()
		ataque, desde = nil, nil
		ctx.refrescar()
	end)
	volver.Name = "Volver"
	Kit.pieza(volver, "Volver", 13, 9)
	Kit.icono(f, e, 72, 6, 64)
	local hoy = Botin.de(e, paso)
	Kit.texto(f, if listo then (if hoy.final then `¡{fam.forma}!` else `¡Evolucionó a {hoy.nombre}!`) else `Categoría: {hoy.nombre}`, 140, 14, sw - 156, 24, 22, hoy.color)
	Kit.texto(f, `Forma final: «{fam.forma}»`, 140, 40, sw - 156, 18, 15, if listo and hoy.final then GANA else Kit.TENUE)
	if listo then
		Kit.destello(f, hoy.color)
		Kit.sonido("angel", 1.3)
	end
	-- el camino
	local cada = (sw - 32) / Botin.FINAL
	Kit.liso(f, 16 + cada / 2, 86, cada * (Botin.FINAL - 1), 4, Kit.APAGADO, 0.35)
	Kit.liso(f, 16 + cada / 2, 86, cada * (paso - 1), 4, Kit.ORO)
	for n = 1, Botin.FINAL do
		local x = 16 + (n - 1) * cada + (cada - 32) / 2
		if n == paso then
			Kit.pieza(f, "Eleccion", x - 3, 69, 38, 38, Kit.ORO)
		end
		Kit.categoria(f, e, n, x, 72, 32, if n <= paso then nil else "apagado").Name = "Paso" .. n
		if not pase then
			local pide = if n > 1 then Config.Reliquia.Evolucion[n].nivel else 1
			Kit.texto(f, `Nv {pide}`, x - 6, 105, 44, 15, 13, if nivel >= pide then Kit.CLARO else Kit.TENUE, "centro")
		end
	end
	-- lo que gana con el siguiente paso
	local ancho = (sw - 38) / 2
	local x0 = if sw < 400 then 8 else 44
	local function celda(k: number, icono: string, nombre: string, vale: string, valdra: string)
		local c = Kit.caja(f, 16 + (k - 1) * (ancho + 6), 124, ancho, 44)
		Kit.pieza(c, "Hueco", 0, 0, ancho, 44)
		if x0 > 40 then
			Kit.icono(c, icono, 6, 6, 32)
		end
		Kit.texto(c, nombre, x0, 2, ancho - x0 - 4, 16, 14, Kit.TENUE)
		Kit.texto(c, vale, x0, 19, 50, 22, 20, Kit.BLANCO)
		if valdra ~= vale then
			Kit.pieza(c, "Sigue", x0 + 50, 21)
			Kit.texto(c, valdra, x0 + 76, 19, 60, 22, 20, GANA)
		end
		Kit.cascada(c, k)
	end
	local function pct(n: number): string
		return `{math.floor(n * 100 + 0.5)}%`
	end
	celda(1, "Fuerza", "Daño por su categoría", "+" .. pct(antes.dano - 1), "+" .. pct(luego.dano - 1))
	celda(2, "Velocidad", "Recarga antes", pct(1 - antes.espera), pct(1 - luego.espera))
	-- su don: lo que hace distinto a su tipo
	local tipo, tope = Botin.Tipos[fam.tope], Botin.Rarezas[fam.tope]
	local c = Kit.caja(f, 16, 172, sw - 32, 74)
	Kit.pieza(c, "Hueco", 0, 0, sw - 32, 74)
	if x0 > 40 then
		Kit.gema(c, fam.tope, 6, 4, 32)
	end
	Kit.texto(c, `Su don: {tipo.don}`, x0, 3, sw - 40 - x0, 19, 17, tope.color)
	Kit.texto(c, tipo.texto .. ".", x0, 21, sw - 40 - x0, 17, 14, Kit.CLARO)
	local vale, valdra = Botin.don(e, a), Botin.don(e, b)
	Kit.texto(c, if vale == "" then `Despierta a la mitad en el paso {Botin.DESPIERTA} y completo en su forma final` elseif a == b then `Completo: {vale}` else `{if listo then "Antes" else "Hoy"}: {vale}`, x0, 38, sw - 40 - x0, 17, 14, if a == b then GANA else Kit.TENUE)
	if valdra ~= vale then
		Kit.texto(c, `{if listo then "Ahora" else "Sigue"}: {valdra}`, x0, 54, sw - 40 - x0, 17, 14, GANA)
	end
	Kit.cascada(c, 3)
	-- lo que pide la forja
	local pide = if listo then nil else Botin.siguiente(e, paso)
	if pide then
		local w3 = (sw - 32 - 8) / 3
		for k, x in {
			{ icono = "Nivel", texto = `Nv {pide.nivel}`, ya = nivel >= pide.nivel },
			{ icono = "Esencia", texto = tostring(pide.esencias), ya = num("Esencias") >= pide.esencias },
			{ icono = "Monedas", texto = tostring(pide.monedas), ya = num("Monedas") >= pide.monedas },
		} do
			local r = Kit.caja(f, 16 + (k - 1) * (w3 + 4), 250, w3, 36)
			r.Name = "Pide" .. x.icono
			Kit.pieza(r, "Hueco", 0, 0, w3, 36)
			Kit.icono(r, x.icono, 3, 2, 32)
			Kit.texto(r, x.texto, 38, 8, w3 - 64, 20, 17, if x.ya then Kit.BLANCO else Kit.TENUE)
			Kit.pieza(r, if x.ya then "Palomita" else "Tache", w3 - 26, 9)
		end
	elseif pase and paso < Botin.FINAL then
		Kit.texto(f, `Es exclusiva: sube sola, junto con lo mejor que tengas ganado jugando.`, 18, 252, sw - 36, 34, 15, Kit.ORO, nil, true)
	end
end

function Reliquias.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	local anchoDer = math.clamp(math.floor(w * 0.42), 270, 330)
	local anchoIzq = w - anchoDer - 2
	-- Con qué se abre: lo que pidieron (la forja, tu arma; el altar, tu poder) o lo que llevas en la mano.
	local dato = ctx.dato
	if type(dato) == "string" then
		if dato == "arma" or dato == "poder" then
			verSeccion(dato)
		elseif Habilidades.Familias[dato] then
			elegida, ataque, desde = dato, nil, nil
		end
	end
	if not elegida or not Habilidades.Familias[elegida] then
		verSeccion("arma")
	end

	local function firmaDe(familia: string): string
		return table.concat({
			familia, tostring(Datos.reliquias[familia] or 0), tostring(num("Rel" .. familia)), tostring(num("RelExp" .. familia)), tostring(num("Abre" .. familia)),
			tostring(yo:GetAttribute("Rework" .. familia) or 0), tostring(Datos.esActual(familia)),
		}, ".")
	end

	-- ===== Izquierda: las tarjetas, o la hoja del ataque abierto =====
	ctx.seccion(0, 0, anchoIzq, h, function()
		local e, i = elegida, ataque
		if e and i and Datos.reliquias[e] then
			return table.concat({ "hoja", firmaDe(e), tostring(i), tostring(desde or -1), Datos.faltaParaEvolucionar(e) or "ya", tostring(num("AtrArma")), tostring(num("AtrPoder")), tostring(num("Nivel")), Datos.txt("Ranura1"), Datos.txt("Ranura2"), Datos.txt("Ranura3") }, "|")
		end
		local t = { "lista", e or "" }
		for _, familia in Habilidades.Orden do
			table.insert(t, table.concat({ tostring(Datos.reliquias[familia] or 0), tostring(num("Rel" .. familia)), tostring(Datos.esActual(familia)), tostring(math.floor(10 * num("RelExp" .. familia) / math.max(1, num("RelPide" .. familia)))) }, "."))
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local e, i = elegida, ataque
		if e and i == EVOLUCION and Datos.reliquias[e] then
			hojaEvolucion(ctx, f, e, sw, sh)
			return
		end
		if e and i and Datos.reliquias[e] then
			-- ----- Hoja de un ataque -----
			local fam = Habilidades.Familias[e]
			local hab = fam.habilidades[i]
			local rework = Datos.rework(e, i)
			local listo = desde ~= nil and rework > desde -- acaba de despertar
			local sig = Config.Reliquia.Rework[rework + 1]
			-- qué se compara: lo de antes con lo que ganó, lo de hoy con lo que viene o, ya al máximo, lo normal con lo suyo
			local a = if listo and desde then desde elseif sig then rework else 0
			local b = if listo then rework elseif sig then rework + 1 else rework
			local paso = Config.Reliquia.Rework[b]
			f = Kit.caja(f, 0, 12, sw, sh - 12) -- debajo de la placa del título
			sh -= 12
			local volver = Kit.boton(f, "Piedra", 16, 16, 50, 46, function()
				ataque, desde = nil, nil
				ctx.refrescar()
			end)
			volver.Name = "Volver"
			Kit.pieza(volver, "Volver", 13, 9)
			Kit.icono(f, if i == 1 then e else e .. i, 72, 6, 64)
			Kit.texto(f, hab.nombre, 140, 14, sw - 160 - rework * 18, 24, 22, (Habilidades.colores(e, rework)))
			estrellas(f, math.min(sw - 20 - rework * 18, 146 + (utf8.len(hab.nombre) or 10) * 9.5), 16, rework)
			local arriba = Kit.texto(f, if listo then `¡Despertó! Así subió con el {paso.nombre}` elseif sig and paso then `Con el {paso.nombre} sube todo` elseif paso then "Despierto al máximo: así subió" else "",
				140, 40, sw - 156, 18, 16, if listo then GANA else Kit.TENUE)
			if listo then
				Kit.destello(f, fam.color)
				Kit.sonido("angel", 1.3)
				arriba.TextColor3 = GANA
			end
			local antes, luego = Datos.ataque(e, i, a), Datos.ataque(e, i, b)
			local columnas = if sw >= 400 then 2 else 1
			local ancho = (sw - 32 - (columnas - 1) * 6) / columnas
			local filas = math.ceil(#antes / columnas)
			-- los renglones se encogen un poco si así caben abajo los tres pasos del rework; si ni así, se queda sin ellos
			local conPasos = math.floor((sh - 72 - 2 - 24 - PASOS - 12) / filas)
			local alto = math.min(50, if paso and conPasos >= 44 then conPasos else math.floor((sh - 70 - 16 - 40) / filas))
			for k, q in antes do
				local z = luego[k]
				local x, y = 16 + ((k - 1) % columnas) * (ancho + 6), 72 + ((k - 1) // columnas) * alto
				local c = Kit.caja(f, x, y, ancho, alto - 4)
				Kit.pieza(c, "Hueco", 0, 0, ancho, alto - 4)
				Kit.icono(c, q.icono, 6, (alto - 4 - 32) / 2, 32)
				-- en renglones bajitos (celulares muy chicos) todo va en la misma línea
				local bajo, mitad = alto < 44, (alto - 4) / 2
				local x1, y1 = if bajo then 108 else 44, if bajo then mitad - 11 else mitad - 2
				Kit.texto(c, q.nombre, 44, if bajo then mitad - 8 else 3, if bajo then 62 else 110, 16, 14, Kit.TENUE)
				Kit.texto(c, q.texto, x1, y1, 64, 22, 20, Kit.BLANCO)
				if z.texto ~= q.texto then
					Kit.pieza(c, "Sigue", x1 + (if bajo then 44 else 58), y1 + 3)
					Kit.texto(c, z.texto, x1 + (if bajo then 68 else 86), y1, 70, 22, 20, GANA)
					local cambio = math.floor((z.valor / q.valor - 1) * 100 + 0.5)
					Kit.texto(c, `{if cambio > 0 then "+" else ""}{cambio}%`, ancho - 62, if bajo then mitad - 8 else 3, 56, 16, 15, GANA, "der")
				end
				Kit.cascada(c, k)
			end
			if paso then
				local y = 72 + filas * alto + 2
				Kit.pieza(f, "Estrella", 18, y + 1)
				local queda = sh - y - 24 - 12
				local caben = queda >= PASOS
				local lado = if caben then 0 else math.clamp(sh - y - 12, 30, 64)
				if caben then
					pasosDeRework(l, f, e, rework, 16, y + 24, sw - 32, math.min(queda, 104))
				else
					Kit.estampa(l, f, estallidos(e)[2], sw - 14 - lado, y, lado)
				end
				Kit.texto(f, `Además {Habilidades.loNuevo(e, i, b)}.`, 40, y, sw - 58 - lado, if caben then 20 else 40, 16, Kit.ORO, nil, not caben)
			end
			return
		end
		-- ----- Las tarjetas -----
		local tipo = tipoVisto()
		local lista = Datos.todas(tipo)
		local columnas = math.max(3, math.floor((sw - 28 - 8 + 4) / 92))
		local paso = (sw - 28 - 8) / columnas
		local lienzo = Kit.lista(f, 14, 36, sw - 28, sh - 36 - 36, math.ceil(#lista / columnas) * 112) -- caben 2 renglones: los 7 sin deslizar
		Kit.texto(f, if tipo == "arma" then "Llevas UN arma: toca otra y luego EQUIPAR." else "Llevas UN poder: se cambia en el Altar del refugio.", 20, sh - 34, sw - 40, 18, 15, Kit.CLARO, "centro")
		for k, familia in lista do
			local fam, rareza = Habilidades.Familias[familia], Datos.reliquias[familia] :: number?
			local x, y = ((k - 1) % columnas) * paso + (paso - 88) / 2, 4 + ((k - 1) // columnas) * 112
			local t = Kit.tarjeta(l, lienzo, x, y, 88, 108, Kit.colorDe(familia, rareza), rareza or 0, function()
				elegida, ataque, desde = familia, nil, nil
				ctx.refrescar()
			end)
			t.boton.Name = "Tarjeta_" .. familia
			Kit.icono(t.boton, familia, 12, 4, 64, if rareza then nil else "silueta")
			if rareza then
				Kit.categoria(t.boton, familia, rareza, 56, 0, 32, nil, true)
				Kit.arcade(t.boton, `Nv{num("Rel" .. familia)}`, 0, 70, 88, 16, Kit.BLANCO, "centro")
				local pide = num("RelPide" .. familia)
				Kit.barra(t.boton, 10, 90, 68, 8, fam.color, if pide > 0 then num("RelExp" .. familia) / pide else 1)
				if Datos.esActual(familia) then
					Kit.pieza(t.boton, "Palomita", 6, 6)
				end
			else
				Kit.pieza(t.boton, "Duda", 35, 76, nil, nil, Kit.APAGADO)
			end
			if familia == elegida then
				Kit.pieza(t.boton, "Eleccion", -4, -4, 96, 116, Kit.ORO)
			end
			Kit.cascada(t.boton, k)
		end
	end)

	-- ===== Derecha: la ficha de la elegida =====
	ctx.seccion(anchoIzq + 2, 0, anchoDer, h, function()
		local e = elegida or ""
		local a = Datos.accion(e)
		local t = { firmaDe(e), tostring(ataque or 0), tostring(desde or -1), a.texto, tostring(a.monedas or 0) }
		local i = ataque
		if i and i ~= EVOLUCION then
			table.insert(t, Datos.faltaParaDespertar(e, i) or "ya")
		end
		table.insert(t, Datos.faltaParaEvolucionar(e) or "ya")
		for k = 1, 4 do -- ¿cuáles ya se pueden despertar?
			table.insert(t, if Datos.reliquias[e] and Datos.faltaParaDespertar(e, k) == nil then "1" else "0")
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local e = elegida
		if not e then
			return
		end
		local fam, rareza = Habilidades.Familias[e], Datos.reliquias[e]
		local r = if rareza then Botin.de(e, rareza) else nil
		local evoluciona = rareza ~= nil and Datos.faltaParaEvolucionar(e) == nil
		local nivel = num("Rel" .. e)
		-- la vista grande
		local altoVista = math.max(56, 80 + sh - 317)
		Kit.pieza(f, "Hueco", 16, 16, sw - 32, altoVista)
		local luz = Kit.pieza(f, "Halo", sw / 2 - 48, 16 + altoVista / 2 - 48, nil, nil, if r then r.color else Kit.APAGADO)
		luz.ImageTransparency = 0.4
		if eraActual == e .. "0" and Datos.esActual(e) then -- la acabas de equipar o de unir
			Kit.destello(f, fam.color)
			Kit.sonido(if fam.tipo == "arma" then "acero" else "magia")
		end
		eraActual = e .. (if Datos.esActual(e) then "1" else "0")
		local vista = if rareza and fam.tipo == "arma" then Vista3D.reliquia(l, f, 18, 18, sw - 36, altoVista - 4, e, rareza, Config.despertar(yo:GetAttribute("Rework" .. e))) else nil
		if not vista then
			Kit.icono(f, e, sw / 2 - 32, 16 + altoVista / 2 - 32, 64, if rareza then nil else "silueta")
		end
		if rareza then
			Kit.categoria(f, e, rareza, 20, 18, 32)
			Kit.arcade(f, `Nv {nivel}`, sw - 124, 24, 100, 16, Kit.ORO_CLARO, "der")
		end
		local y = 16 + altoVista + 4
		Kit.texto(f, Botin.titulo(e, rareza or 1), 18, y, sw - 36, 24, 22, if rareza then fam.color else Kit.TENUE)
		Kit.texto(f, if r then r.nombre .. (if r.dano > 1 then ` · +{math.floor((r.dano - 1) * 100 + 0.5)}% de daño` else "") else Datos.deDonde(e), 18, y + 23, sw - 36, 17, 15, if r then r.color else Kit.CLARO)
		if rareza then
			local lleva, pide = num("RelExp" .. e), num("RelPide" .. e)
			Kit.barra(f, 18, y + 44, sw - 36, 10, fam.color, if pide > 0 then lleva / pide else 1)
			local suma = math.floor(Config.danoNivel(nivel) * 100 + 0.5)
			Kit.texto(f, (if pide > 0 then `{lleva} / {pide} para el nivel {nivel + 1}` else "Nivel máximo") .. (if suma > 0 then ` · su nivel suma +{suma}%` else ""), 18, y + 55, sw - 36, 15, 13, Kit.TENUE)
		else
			Kit.texto(f, relacion(e), 18, y + 44, sw - 36, 17, 14, Kit.TENUE)
		end
		-- sus 4 ataques y, al final, su gema: abre su camino
		local ya = y + 72
		local ancho = (sw - 32 - 12) / 5
		for i, hab in fam.habilidades do
			local abierto = rareza ~= nil and i <= num("Abre" .. e)
			local rework = Datos.rework(e, i)
			local puede = rareza ~= nil and Config.Reliquia.Rework[rework + 1] ~= nil and Datos.faltaParaDespertar(e, i) == nil
			local b = Kit.zona(f, 16 + (i - 1) * (ancho + 3), ya, ancho, 52, if rareza then function()
				if ataque ~= i then
					desde = nil
				end
				ataque = if ataque == i then nil else i
				ctx.refrescar()
			end else nil)
			b.Name = "Ataque" .. i
			Kit.pieza(b, "Hueco", 0, 0, ancho, 52)
			if puede then
				Kit.pieza(b, "TarjetaFilo", 0, 0, ancho, 52, Kit.ORO)
			elseif abierto and rework > 0 then
				Kit.pieza(b, "TarjetaFilo", 0, 0, ancho, 52, fam.despierta.color)
			end
			Kit.icono(b, if i == 1 then e else e .. i, (ancho - 32) / 2, 2, 32, if abierto then nil else "apagado")
			if not abierto then
				Kit.icono(b, "Candado", ancho - 34, 0, 32)
				if rareza then
					Kit.texto(b, `Nv {Config.nivelQuePide(rareza, i, 0)}`, 0, 34, ancho, 16, 14, Kit.TENUE, "centro")
				end
			elseif rework > 0 then
				estrellas(b, (ancho - rework * 18) / 2 + 1, 33, rework)
			elseif puede then
				Kit.pieza(b, "Arriba", (ancho - 20) / 2, 33)
			end
			if ataque == i then
				Kit.pieza(b, "Eleccion", -3, -3, ancho + 6, 58, Kit.ORO)
			end
		end
		local g = Kit.zona(f, 16 + 4 * (ancho + 3), ya, ancho, 52, if rareza then function()
			if ataque ~= EVOLUCION then
				desde = nil
			end
			ataque = if ataque == EVOLUCION then nil else EVOLUCION
			ctx.refrescar()
		end else nil)
		g.Name = "Evolucion"
		Kit.pieza(g, "Hueco", 0, 0, ancho, 52)
		Kit.pieza(g, "TarjetaFilo", 0, 0, ancho, 52, if evoluciona then Kit.ORO elseif r then r.color else Kit.APAGADO)
		if rareza then
			Kit.categoria(g, e, rareza, (ancho - 32) / 2, 1, 32)
		else
			Kit.gema(g, fam.tope, (ancho - 32) / 2, 1, 32, "apagado")
		end
		if evoluciona then
			Kit.pieza(g, "Arriba", (ancho - 20) / 2, 33)
		else
			Kit.texto(g, `{rareza or 0} de {Botin.FINAL}`, 0, 34, ancho, 16, 14, if rareza then Kit.CLARO else Kit.TENUE, "centro")
		end
		if ataque == EVOLUCION then
			Kit.pieza(g, "Eleccion", -3, -3, ancho + 6, 58, Kit.ORO)
		end
		-- el botón principal (y arriba de él, lo que cuesta o lo que falta)
		local by = sh - 16 - 50
		local i = ataque
		local function nota(t: string, color: Color3?)
			Kit.texto(f, t, 18, by - 21, sw - 36, 18, 15, color or Kit.TENUE, "centro")
		end
		if rareza and i == EVOLUCION then
			local pide = Botin.siguiente(e, rareza)
			if desde ~= nil and rareza > desde and rareza < Botin.FINAL then
				local b = Kit.boton(f, "Piedra", 16, by, sw - 32, 50, function()
					desde = nil
					ctx.refrescar()
				end)
				b.Name = "Principal"
				Kit.rotuloChico(b, "Ver el siguiente paso", 20)
			elseif not pide then
				local b = Kit.boton(f, "Apagado", 16, by, sw - 32, 50)
				b.Name = "Principal"
				Kit.rotuloChico(b, if rareza >= Botin.FINAL then "Ya está en su forma final" else "Sube sola", 20, Kit.ORO)
			else
				local falta = Datos.faltaParaEvolucionar(e)
				local b = Kit.boton(f, if falta then "Apagado" else "Oro", 16, by, sw - 32, 50, function()
					desde = rareza
					Remotos.Evolucionar:FireServer(e, rareza)
				end)
				b.Name = "Principal"
				Kit.rotulo(b, if rareza + 1 == Botin.FINAL then "FORMA FINAL" else "EVOLUCIONAR", if falta then Kit.CLARO else Kit.TINTA)
				if falta then
					nota(falta, Kit.ROJO)
				else
					Kit.texto(f, "Cuesta:", 18, by - 22, 60, 18, 16, Kit.ORO)
					Kit.precio(f, 70, by - 21, sw - 88, pide.monedas, pide.esencias, Kit.ORO)
				end
			end
		elseif rareza and i then
			local rework = Datos.rework(e, i)
			local sig = Config.Reliquia.Rework[rework + 1]
			local listo = desde ~= nil and rework > desde
			if listo and sig then
				local b = Kit.boton(f, "Piedra", 16, by, sw - 32, 50, function()
					desde = nil
					ctx.refrescar()
				end)
				b.Name = "Principal"
				Kit.rotuloChico(b, `Ver lo que da el {sig.nombre}`, 20)
			elseif not sig then
				local b = Kit.boton(f, "Apagado", 16, by, sw - 32, 50)
				b.Name = "Principal"
				Kit.rotuloChico(b, "Despierto al máximo", 20, Kit.ORO)
			else
				local falta = Datos.faltaParaDespertar(e, i)
				local b = Kit.boton(f, if falta then "Apagado" else "Oro", 16, by, sw - 32, 50, function()
					desde = rework
					Remotos.Mejorar:FireServer(e, i, rework)
				end)
				b.Name = "Principal"
				Kit.rotulo(b, "DESPERTAR", if falta then Kit.CLARO else Kit.TINTA)
				if falta then
					nota(falta, Kit.ROJO)
				else
					Kit.texto(f, sig.nombre .. ":", 18, by - 22, 90, 18, 16, Kit.ORO)
					Kit.precio(f, 100, by - 21, sw - 118, sig.monedas, sig.esencias, Kit.ORO)
				end
			end
		else
			local a = Datos.accion(e)
			local b = Kit.boton(f, a.estilo, 16, by, sw - 32, 50, if a.sirve then function()
				if fam.tipo == "arma" then
					Remotos.Equipar:FireServer(e)
				else
					Remotos.Vincular:FireServer(e)
				end
			end else nil)
			b.Name = "Principal"
			Kit.rotulo(b, a.texto, if a.estilo == "Oro" then Kit.TINTA else Kit.BLANCO)
			if a.monedas then
				Kit.texto(f, "Cuesta:", 18, by - 22, 60, 18, 16, Kit.TENUE)
				Kit.precio(f, 70, by - 21, sw - 88, a.monedas, nil, Kit.ORO)
			elseif a.nota and rareza then
				nota(a.nota)
			elseif evoluciona then
				nota("¡Ya puede evolucionar! Toca su gema", Kit.ORO)
			elseif rareza then
				nota(relacion(e))
			end
		end
	end)

	-- ===== Montados sobre la orilla: los botones de las dos secciones o, con una hoja abierta, de quién es =====
	ctx.seccion(12, -12, 330, 44, function()
		return if hojaAbierta() then "de " .. (elegida or "") else tipoVisto()
	end, function(f)
		f.ZIndex = 5
		if hojaAbierta() and elegida then
			local nombre = Kit.mayusculas(Habilidades.Familias[elegida].corto)
			local ancho = (utf8.len(nombre) or #nombre) * 16 + 26
			Kit.pieza(f, "LosaLisa", 0, 0, ancho, 32)
			Kit.titulo(f, nombre, 0, 10, ancho, Kit.ORO)
			return
		end
		local conDibujo = anchoIzq >= 330 -- en lo más angosto sólo cabe el nombre
		local x = 0
		for _, p in SECCIONES do
			local si, letras = p[1] == tipoVisto(), #p[2] * 16
			local ancho = letras + (if conDibujo then 58 else 24)
			local b = Kit.boton(f, if si then "Oro" else "Piedra", x, 0, ancho, 44, function()
				if tipoVisto() ~= p[1] then
					verSeccion(p[1])
					ctx.refrescar()
				end
			end)
			b.Name = "Seccion_" .. p[1]
			if conDibujo then
				Kit.icono(b, p[3], 8, 3, 32)
			end
			Kit.arcade(b, p[2], ancho - letras - 12, 11, letras, 16, if si then Kit.TINTA else Kit.BLANCO)
			x += ancho + 6
		end
	end)
end

return Reliquias
