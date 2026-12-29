--!strict
-- Pestaña Misiones, dividida en dos. CAMINO: lo que toca ahora (cuánto llevas, qué paga y GUÍAME) y, a la derecha, la lista entera: lo que
-- ya hiciste, lo de ahora y lo que sigue, con el botón de invitar amigos abajo. ENCARGOS: los tres que te ofrece el viejo cazador o el que traes, y cuántos faltan para su cofre.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Rumbo = require(Compartido:WaitForChild("Rumbo"))
local Trabajos = require(Compartido:WaitForChild("Trabajos"))
local Idioma = require(script.Parent.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent.Parent:WaitForChild("Interfaz"))
local Invita = require(script.Parent.Parent:WaitForChild("Invita"))
local Rastro = require(script.Parent.Parent:WaitForChild("Rastro"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local num, txt = Datos.num, Datos.txt

local yo = Players.LocalPlayer
local Misiones = {}
local vista = "camino" -- qué mitad se ve
local SECCIONES = { { "camino", "CAMINO", "Mision" }, { "encargos", "ENCARGOS", "Encargos" } }
local seguro = 0 -- hasta cuándo pregunta «¿seguro?» el botón de dejar el encargo

function Misiones.ayuda(): { string }
	return {
		"El viejo cazador, en la plaza del refugio, te da una misión a la vez. Con el «!» sobre su cabeza tiene algo que decirte.",
		"Unas se pagan solas al cumplirlas. Con las otras hay que volver con él por el premio: verás un pergamino con palomita sobre su cabeza.",
		"GUÍAME pinta flechas doradas en el piso hasta donde toca ir, y cambian solas cuando cambia la misión.",
		`Encargos: vence {Config.alJefe(Config.Encargos.Abre)} y se abren. Tomas uno de tres, se paga solo al cumplirlo y ya hay otros tres. No se acaban.`,
		`Cada {Config.Encargos.Sellos} encargos, el cazador te regala un cofre raro.`,
		"El ENCARGO DEL DÍA, el de la orilla dorada, regala ese cofre él solo. Cambia cada noche, y si un día faltas no pierdes nada.",
		"INVITAR AMIGOS abre la ventana de Roblox: tú escoges a quién le llega el aviso para venir a jugar contigo.",
		"Las misiones dan experiencia tuya y monedas. Las armas y los poderes sólo suben de nivel usándolos.",
	}
end

local function vencio(jefe: string): boolean
	return Datos.vencido(jefe)
end
local function abiertos(): boolean
	return Trabajos.abiertos(vencio)
end
local function diario(): number? -- de qué día es el encargo del día que te falta (nil: ya lo cobraste)
	local dia = num("Diario")
	return if dia > 0 then dia else nil
end
local function lista(): boolean
	return yo:GetAttribute("MisionLista") == true
end
-- «Caza momias hasta el nivel 12 (7/12)» → el texto sin la cuenta, y la cuenta.
local function partir(t: string): (string, number?, number?)
	local antes, va, meta = string.match(t, "^(.-)%s*%((%d+)/(%d+)%)$")
	if antes then
		return antes, tonumber(va), tonumber(meta)
	end
	return t, nil, nil
end

-- Lo que paga, en renglón: dibujo y número. Devuelve lo que ocupó.
local function paga(padre: Instance, x: number, y: number, que: { { string } }): number
	local x0 = x
	for _, q in que do
		Kit.icono(padre, q[1], x, y, 32)
		local w = #q[2] * 10 + 6
		Kit.texto(padre, q[2], x + 34, y + 5, w, 22, 20, Kit.BLANCO)
		x += 34 + w + 6
	end
	return x - x0
end
local function pagaDe(m: Config.Mision): { { string } }
	local r: { { string } } = {}
	if m.exp > 0 then
		table.insert(r, { "Nivel", "+" .. m.exp })
	end
	if m.monedas > 0 then
		table.insert(r, { "Monedas", "+" .. m.monedas })
	end
	for id, n in m.objetos or {} do
		table.insert(r, { id, "+" .. n })
	end
	return r
end
local function avance(padre: Instance, x: number, y: number, w: number, va: number, meta: number)
	local cuenta = `{va}/{meta}`
	local letras = #cuenta * 16
	Kit.barra(padre, x, y + 2, w - letras - 8, 12, Kit.ORO, va / math.max(meta, 1))
	Kit.arcade(padre, cuenta, x + w - letras, y, letras, 16, Kit.ORO_CLARO, "der")
end
local function guiame(ctx: Kit.Ctx)
	Rastro.guiar(nil) -- si iba a un lugar del mapa, ahora va a la misión
	Rastro.seguir(true)
	ctx.cerrar()
end
-- GUÍAME y, si ya te va llevando, YA NO.
local function botonesDeGuia(ctx: Kit.Ctx, padre: Instance, x: number, y: number, w: number)
	local corta = if Rastro.sigue then 104 else 0
	local b = Kit.boton(padre, "Oro", x, y, w - corta, 50, function()
		guiame(ctx)
	end)
	b.Name = "Guiame"
	Kit.titulo(b, "GUÍAME", 0, 15, w - corta, Kit.TINTA)
	if Rastro.sigue then
		local no = Kit.boton(padre, "Piedra", x + w - 98, y, 98, 50, function()
			Rastro.seguir(false)
			ctx.refrescar()
		end)
		no.Name = "YaNo"
		Kit.rotulo(no, "YA NO")
	end
end

-- ===== CAMINO =====
local function camino(ctx: Kit.Ctx, f: Frame, w: number, h: number)
	local van = 1
	for i, m in Config.Misiones do
		van = if m.id == txt("Encargo") then i else van
	end
	local m, ya = Config.Misiones[van], lista()
	local y0, alto = 40, h - 54
	local wi = math.clamp(math.floor(w * 0.46), 266, 356)
	-- lo de ahora
	local c = Kit.caja(f, 14, y0, wi, alto)
	c.Name = "Ahora"
	Kit.pieza(c, "Tarjeta", 0, 0, wi, alto)
	Kit.pieza(c, "TarjetaFilo", 0, 0, wi, alto, if ya then Kit.VERDE else Kit.ORO)
	Kit.icono(c, if ya then "Cumplida" else m.icono, 10, 10, 64)
	Kit.texto(c, m.nombre, 82, 12, wi - 94, 24, 22, if ya then Kit.VERDE else Kit.ORO)
	local suTexto, va, meta = partir(if ya then "Regresa con el viejo cazador por tu premio" else Interfaz.pista(Rumbo.mision(Interfaz.quien()).texto or m.texto))
	if not ya and m.meta then
		va, meta = num("MisionVa"), m.meta
	end
	Kit.texto(c, suTexto, 82, 37, wi - 94, if va then 54 else 72, 17, Kit.BLANCO, nil, true)
	if va and meta then
		avance(c, 14, 98, wi - 28, math.min(va, meta), meta)
	end
	local premio = pagaDe(m)
	if #premio > 0 then
		Kit.texto(c, "Paga", 14, 126, 44, 20, 17, Kit.TENUE)
		paga(c, 56, 120, premio)
	end
	if txt("Trabajo") ~= "" and not ya then
		Kit.texto(c, "Primero va el encargo que traes.", 14, alto - 82, wi - 28, 18, 15, Kit.TENUE, "centro")
		local b = Kit.boton(c, "Piedra", 10, alto - 60, wi - 20, 50, function()
			vista = "encargos"
			ctx.refrescar()
		end)
		b.Name = "VerEncargo"
		Kit.rotulo(b, "VER ENCARGO")
	elseif m.id ~= "fin" then
		botonesDeGuia(ctx, c, 10, alto - 60, wi - 20)
	end
	-- la lista entera
	local x, wd, fila = 14 + wi + 8, w - wi - 34, 44
	local invita = Invita.puede()
	local s = Kit.lista(f, x, y0, wd, if invita then alto - 52 else alto, #Config.Misiones * fila)
	s.Name = "Lista"
	for i, q in Config.Misiones do
		local hecha, esta = i < van, i == van
		local r = Kit.caja(s, 0, (i - 1) * fila, wd - 12, fila - 4)
		r.Name = "Mision_" .. q.id
		Kit.pieza(r, "Hueco", 0, 0, wd - 12, fila - 4)
		if esta then
			Kit.pieza(r, "TarjetaFilo", 0, 0, wd - 12, fila - 4, if ya then Kit.VERDE else Kit.ORO)
		end
		Kit.icono(r, q.icono, 6, 4, 32, if i > van then "apagado" else nil)
		local jefe: number? = nil
		for _, tipo in Config.OrdenJefes do
			local j = Config.Enemigos[tipo].jefe
			if j and j.mision == q.id and q.id ~= "secreta" then
				jefe = j.nivel
			end
		end
		Kit.texto(r, q.nombre, 46, 10, wd - 12 - 46 - 58, 20, 18, if esta then Kit.BLANCO elseif hecha then Kit.TENUE else Kit.CLARO)
		if hecha then
			Kit.pieza(r, "Palomita", wd - 46, 9)
		elseif esta then
			Kit.pieza(r, if ya then "Palomita" else "Volver", wd - 48, 9, nil, nil, if ya then nil else Kit.ORO)
		elseif jefe then
			Kit.texto(r, `Nv {jefe}`, wd - 70, 11, 48, 18, 16, Kit.TENUE, "der")
		end
	end
	s.CanvasPosition = Vector2.new(0, Kit.px(math.max(0, (van - 2) * fila)))
	if invita then
		local ancho = wd - 12
		local dice = Idioma.di(if ancho >= 276 then "INVITAR AMIGOS" else "INVITAR")
		local letras = Kit.largo(dice)
		local b = Kit.boton(f, "Turq", x, y0 + alto - 46, ancho, 48, Invita.abrir)
		b.Name = "Invitar"
		Kit.icono(b, "Amigos", (ancho - letras - 40) / 2, 5, 32)
		Kit.arcade(b, dice, (ancho - letras - 40) / 2 + 40, 14, letras, 16, Kit.TINTA)
	end
end

-- ===== ENCARGOS =====
local function sellos(f: Frame, w: number, h: number)
	local cada = Config.Encargos.Sellos
	local van = num("Hechos") % cada
	local c = Kit.caja(f, 14, h - 58, w - 28, 44)
	c.Name = "Sellos"
	Kit.pieza(c, "Hueco", 0, 0, w - 28, 44)
	local x = w - 28 - 44
	Kit.icono(c, "Cofre", x, 6, 32)
	for i = cada, 1, -1 do
		x -= 38
		if i <= van then
			Kit.icono(c, "Cumplida", x, 6, 32)
		else
			Kit.pieza(c, "Hueco", x + 2, 8, 28, 28)
		end
	end
	Kit.texto(c, if diario() then "El encargo del día te regala un cofre" elseif van == cada - 1 then "¡Uno más y te regala un cofre!" else `Cada {cada} encargos, un cofre raro de regalo`, 14, 12, x - 22, 20, 18, Kit.ORO)
end
local function encargos(ctx: Kit.Ctx, f: Frame, w: number, h: number)
	local y0 = 40
	if not abiertos() then
		local hc = h - y0 - 14
		local c = Kit.caja(f, 14, y0, w - 28, hc)
		c.Name = "Cerrados"
		Kit.pieza(c, "Hueco", 0, 0, w - 28, hc)
		Kit.icono(c, "Encargos", (w - 28) / 2 - 48, hc / 2 - 104, 96, "apagado")
		Kit.icono(c, "Candado", (w - 28) / 2 + 20, hc / 2 - 44, 32)
		Kit.texto(c, `Vence {Config.alJefe(Config.Encargos.Abre)}`, 20, hc / 2 + 4, w - 68, 26, 24, Kit.ORO, "centro")
		Kit.texto(c, "Entonces el viejo cazador te dará encargos: trabajos cortos, con buena paga, que no se acaban.", 60, hc / 2 + 36, w - 148, 44, 17, Kit.CLARO, "centro", true)
		return
	end
	sellos(f, w, h)
	local alto = h - y0 - 64
	local suyo = Trabajos.leer(txt("Trabajo"))
	if suyo then
		local wc = math.min(w - 28, 520)
		local c = Kit.caja(f, (w - wc) / 2, y0, wc, alto)
		c.Name = "Encargo"
		Kit.pieza(c, "Tarjeta", 0, 0, wc, alto)
		Kit.pieza(c, "TarjetaFilo", 0, 0, wc, alto, Kit.ORO)
		Kit.icono(c, suyo.icono, 12, 12, 64)
		Kit.texto(c, suyo.nombre, 86, 14, wc - 98, 24, 22, Kit.ORO)
		Kit.texto(c, suyo.texto, 86, 40, wc - 98, 22, 18, Kit.BLANCO)
		avance(c, 86, 70, wc - 104, math.min(num("TrabajoVa"), suyo.meta), suyo.meta)
		Kit.texto(c, "Paga", 16, 104, 44, 20, 17, Kit.TENUE)
		local cobra = { { "Nivel", "+" .. suyo.exp }, { "Monedas", "+" .. suyo.monedas } }
		if suyo.dia then
			table.insert(cobra, { "Cofre", "+1" })
		end
		local ocupo = paga(c, 58, 98, cobra)
		Kit.texto(c, "Se cobra solo", 64 + ocupo, 104, wc - 80 - ocupo, 20, 15, Kit.TENUE)
		local pregunta = os.clock() < seguro
		local dejar = Kit.boton(c, if pregunta then "Rojo" else "Piedra", wc - 158, alto - 60, 148, 50, function()
			if os.clock() < seguro then
				seguro = 0
				Remotos.Mision:FireServer("dejar")
				return
			end
			seguro = os.clock() + 3
			ctx.refrescar()
			task.delay(3.05, ctx.refrescar)
		end)
		dejar.Name = "Dejar"
		Kit.rotulo(dejar, if pregunta then "¿SEGURO?" else "DEJARLO")
		botonesDeGuia(ctx, c, 10, alto - 60, wc - 174)
		return
	end
	local ofertas = Trabajos.ofertas(num("Nivel"), num("Hechos"), vencio, diario(), txt("Poder") == "")
	local wt = (w - 28 - 8 * (#ofertas - 1)) / math.max(#ofertas, 3)
	local x = (w - wt * #ofertas - 8 * (#ofertas - 1)) / 2
	local junta = alto < 205 -- en pantallas bajitas todo va más pegado
	for i, t in ofertas do
		local c = Kit.caja(f, x, y0, wt, alto)
		c.Name = "Oferta" .. i
		Kit.pieza(c, "Tarjeta", 0, 0, wt, alto)
		Kit.pieza(c, "TarjetaFilo", 0, 0, wt, alto, if t.dia then Kit.ORO else Kit.PIEDRA)
		Kit.icono(c, t.icono, wt / 2 - 32, if junta then 0 else 6, 64)
		if t.dia then -- lo que lo hace especial: el cofre
			Kit.icono(c, "Cofre", wt - 42, 6, 32).Name = "Regalo"
		end
		local y = if junta then 62 else 72
		Kit.texto(c, t.nombre, 6, y, wt - 12, 20, 18, Kit.ORO, "centro")
		Kit.texto(c, t.texto, 8, y + 20, wt - 16, 34, 15, Kit.BLANCO, "centro", true)
		local cobra = { { "Nivel", "+" .. t.exp }, { "Monedas", "+" .. t.monedas } }
		local ancho = 0
		for _, q in cobra do
			ancho += 46 + #q[2] * 10
		end
		paga(c, (wt - ancho + 6) / 2, alto - 86, cobra)
		local b = Kit.boton(c, "Oro", 10, alto - 54, wt - 20, 48, function()
			Remotos.Mision:FireServer("tomar", i, t.id)
		end)
		b.Name = "Tomar" .. i
		Kit.rotulo(b, "TOMAR", Kit.TINTA)
		Kit.cascada(c, i)
		x += wt + 8
	end
end

function Misiones.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	if ctx.dato == "camino" or ctx.dato == "encargos" then
		vista = ctx.dato
	end
	seguro = 0
	ctx.seccion(0, 0, w, h, function()
		local t = { vista, txt("Encargo"), tostring(lista()), tostring(num("MisionVa")), Interfaz.encargo(), txt("Trabajo"), tostring(num("TrabajoVa")), tostring(num("Hechos")), tostring(diario()), tostring(Rastro.sigue), tostring(Invita.puede()), tostring(os.clock() < seguro), tostring(num("Nivel")), tostring(txt("Poder") == "") }
		for _, tipo in Config.OrdenJefes do
			table.insert(t, if vencio(tipo) then "1" else "0")
		end
		return table.concat(t, "|")
	end, function(f, _, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		if vista == "camino" then
			camino(ctx, f, sw, sh)
		else
			encargos(ctx, f, sw, sh)
		end
	end)
	-- Montados sobre la orilla: los botones de las dos partes.
	local conDibujo = w >= 650 -- en lo más angosto, a su lado ya están los botones de arriba: sólo caben los nombres
	ctx.seccion(12, -12, 400, 44, function()
		return vista
	end, function(f)
		f.ZIndex = 5
		local x = 0
		for _, p in SECCIONES do
			local nombre = Idioma.di(p[2])
			local si, letras = p[1] == vista, Kit.largo(nombre)
			local ancho = letras + (if conDibujo then 58 else 20)
			local b = Kit.boton(f, if si then "Oro" else "Piedra", x, 0, ancho, 44, function()
				if vista ~= p[1] then
					vista = p[1]
					ctx.refrescar()
				end
			end)
			b.Name = "Seccion_" .. p[1]
			if conDibujo then
				Kit.icono(b, p[3], 8, 3, 32)
			end
			Kit.arcade(b, nombre, if conDibujo then 46 else 10, 11, letras, 16, if si then Kit.TINTA else Kit.BLANCO)
			x += ancho + 6
		end
	end)
end

return Misiones
