--!strict
-- Pestaña Tienda, en cuatro partes: los objetos, que se pagan con monedas, y lo que se compra con Robux: monedas, el equipo de un jefe que ya
-- venciste (se ve puesto en tu personaje) y los exclusivos (también te los pruebas). Reiniciar tus atributos está con los objetos y se paga de las dos formas: por ser caro,
-- primero abre su hoja. Qué se vende está en Ventas; el precio que se enseña es el que diga Roblox.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Ventas = require(Compartido:WaitForChild("Ventas"))
local Estola = require(script.Parent.Parent:WaitForChild("Estola"))
local Idioma = require(script.Parent.Parent:WaitForChild("Idioma"))
local Modelos = require(script.Parent.Parent:WaitForChild("Modelos"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local Vista3D = require(script.Parent:WaitForChild("Vista3D"))
local num = Datos.num

local yo = Players.LocalPlayer
local Tienda = {}
local PARTES = {
	{ clave = "objetos", nombre = "OBJETOS", dibujo = "PocionVida" },
	{ clave = "monedas", nombre = "MONEDAS", dibujo = "Monedas" },
	{ clave = "equipo", nombre = "EQUIPO", dibujo = "Cabeza" },
	{ clave = "exclusivos", nombre = "EXCLUSIVOS", dibujo = "Exclusivo" },
}
local parte = "objetos" -- la que se está viendo
local jefe = "" -- de quién es el equipo que se está viendo
local reinicia = false -- ¿está abierta la hoja de reiniciar atributos?
local pidio = 0 -- cuándo pidió un cofre: hasta que llega, otro toque no compra dos
local arriba = 36 -- desde dónde se pinta: debajo de los botones de las cuatro partes
local ORILLA = 14 -- lo que se deja a los lados y abajo para no pisar el marco

function Tienda.ayuda(): { string }
	return {
		`OBJETOS se paga con monedas y sólo funciona dentro del refugio. Llevas hasta {Config.TopeObjetos} de cada uno.`,
		`Reiniciar atributos te devuelve tus puntos para repartirlos otra vez. Cuesta {Config.Tienda.ReiniciarPorNivel} monedas por cada nivel que tengas, o se paga con Robux.`,
		"Cofre común: una reliquia segura, al azar. Sus probabilidades están en Jefes, en la tarjeta Cofres. Sólo se paga con monedas ganadas jugando.",
		"MONEDAS, EQUIPO y EXCLUSIVOS se compran con Robux. Nada de eso hace falta para avanzar: todo el juego se puede ganar jugando.",
		"Las monedas compradas sirven para la forja, el altar y los objetos. Se gastan antes que las ganadas, y si te derrotan en la zona roja no las pierdes.",
		"El equipo de un jefe se abre cuando ya lo venciste. Es el mismo que él suelta: todas las piezas del mismo lugar dan lo mismo.",
		`Exclusivos: se compran una sola vez y son para siempre. Contra enemigos y jefes pegan {Config.MasQueElPromedio}% más que el promedio; entre jugadores, igual que los demás. Van en la misma categoría que tu mejor arma (o poder) ganada jugando, empiezan en nivel 1 y sólo suben si los usas.`,
		"Su forma final también se gana jugando: cuesta lo mismo que todo el camino de las otras.",
		"Un poder exclusivo se une a ti en el Altar: la primera vez es gratis.",
		"Los cofres, las runas, las esencias y los niveles nunca se venden por Robux.",
	}
end

-- ===== Lo que cuesta cada cosa en Robux =====
local PRONTO, NO_HAY, SIN_PRECIO = "Próximamente", "No disponible", "Ver precio"
local precios: { [string]: string } = {} -- lo que ya contestó Roblox
local function precio(ctx: Kit.Ctx, clave: string): string
	local id = Ventas.id(clave)
	if id == 0 then
		return if RunService:IsStudio() then "Probar" else PRONTO
	end
	if not precios[clave] then
		precios[clave] = "…"
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(id, if Ventas.Todas[clave].clase == "pase" then Enum.InfoType.GamePass else Enum.InfoType.Product)
			end)
			if ok and type(info) == "table" and info.IsForSale == false then
				precios[clave] = NO_HAY -- el dueño lo sacó de la venta
			else
				precios[clave] = if ok and type(info) == "table" and info.PriceInRobux then `{info.PriceInRobux} Robux` else SIN_PRECIO -- la ventana de Roblox lo dice de todos modos
			end
			ctx.refrescar()
		end)
	end
	return precios[clave]
end
-- Quien hizo el juego y lo prueba con todo al máximo ya lo tiene todo: aquí se le dice a cuánto se vende en su país (en otros puede costar
-- distinto: así lo cobra Roblox si el dueño lo activa). nil: no está probando, o Roblox todavía no contesta.
local function probando(): boolean
	return yo:GetAttribute("Prueba") == "todo"
end
local function enTuPais(ctx: Kit.Ctx, clave: string): string?
	local t = if probando() then precio(ctx, clave) else ""
	return if string.find(t, " Robux", 1, true) then t else nil
end
-- El botón que abre la ventana de compra de Roblox. Cobra y entrega el servidor.
local function vender(ctx: Kit.Ctx, f: Instance, clave: string, x: number, y: number, w: number): TextButton
	local t, familia = precio(ctx, clave), Ventas.Todas[clave].familia
	local nada = t == PRONTO or t == NO_HAY
	local b = Kit.boton(f, if nada then "Apagado" else "Turq", x, y, w, 46, if nada then nil elseif familia then function()
		Remotos.ComprarPase:FireServer(familia)
	end else function()
		Remotos.ComprarProducto:FireServer(clave)
	end)
	if string.find(t, " Robux", 1, true) and #t * 16 <= w - 8 then
		Kit.rotulo(b, t, Kit.TINTA)
	else
		Kit.rotuloChico(b, t, 19, if nada then nil else Kit.TINTA)
	end
	return b
end

-- ===== Objetos =====
type Cosa = { id: string, dibujo: string, nombre: string, texto: string, precio: number }
local function cosas(): { Cosa }
	local lista: { Cosa } = {}
	for _, id in Config.OrdenObjetos do
		local o = Config.Objetos[id]
		table.insert(lista, { id = id, dibujo = id, nombre = o.nombre, texto = o.texto, precio = o.precio })
	end
	table.insert(lista, { id = "CofreComun", dibujo = "Cofre", nombre = "Cofre común", texto = "Una reliquia segura, al azar. Sus probabilidades están en Jefes, tarjeta Cofres", precio = Config.Tienda.CofreComun })
	table.insert(lista, {
		id = "ReiniciarPuntos", dibujo = "Reinicio", nombre = "Reiniciar atributos", texto = "Te devuelve todos tus puntos para repartirlos otra vez",
		precio = Config.precioReinicio(num("Nivel")),
	})
	return lista
end
local function repartidos(): number -- puntos de atributo que ya usaste
	local n = 0
	for _, a in Config.Atributos do
		n += num("Atr" .. a)
	end
	return n
end
local function alcanza(x: Cosa): boolean -- lo que sale al azar sólo se paga con monedas ganadas jugando
	return num("Monedas") - (if x.id == "CofreComun" then num("Compradas") else 0) >= x.precio
end
local function lejos(): boolean
	local c = yo.Character
	return c ~= nil and not Config.dentro(Config.Pueblo, c:GetPivot().Position)
end
local function pintarObjetos(ctx: Kit.Ctx, f: Frame, sw: number, sh: number)
	local lista, fuera = cosas(), lejos()
	local paso = (sw - 2 * ORILLA) / #lista
	local renglones, lado = if paso < 108 then 2 else 1, if paso < 100 then 64 else 96
	local tam = if paso < 100 then 13 elseif paso < 116 then 15 else 16
	local y0 = if paso < 100 then arriba - 2 else arriba
	local abajo = sh - ORILLA - 48 - (if fuera then 22 else 0)
	Kit.pieza(f, "Repisa", ORILLA + 2, y0 + lado - 6, sw - 2 * ORILLA - 4, 24)
	for i, x in lista do
		local cx = ORILLA + (i - 1) * paso
		local y = y0 + lado + 18
		Kit.icono(f, x.dibujo, cx + (paso - lado) / 2, y0, lado)
		Kit.texto(f, x.nombre, cx + 2, y, paso - 4, renglones * 18 + 2, if paso < 116 then 16 else 18, Kit.ORO, "centro", true)
		y += renglones * 18 + 5
		Kit.texto(f, x.texto, cx + 4, y, paso - 8, abajo - y - 3, tam, Kit.CLARO, "centro", true)
		local ancho, puede = math.min(paso - 6, 124), alcanza(x) and not fuera
		local hoja = x.id == "ReiniciarPuntos" -- no cobra al tocarlo: abre su hoja, donde también se puede pagar con Robux
		local b = Kit.boton(f, if puede then "Verde" elseif hoja and not fuera then "Piedra" else "Apagado", cx + (paso - ancho) / 2, abajo, ancho, 46, function()
			if hoja then
				reinicia = true
				ctx.refrescar()
				return
			elseif x.id == "CofreComun" then
				if os.clock() - pidio < 1.2 then
					return
				end
				pidio = os.clock()
			end
			Remotos.Comprar:FireServer(x.id)
		end)
		b.Name = "Comprar_" .. x.id
		if hoja and num("Reinicios") > 0 then
			Kit.rotuloChico(b, "Ya pagado", 17)
		else
			Kit.precio(b, 0, 12, ancho, x.precio, nil, if puede then Kit.BLANCO else Kit.CLARO)
		end
		Kit.cascada(b, i)
	end
	if fuera then
		Kit.texto(f, "Estás lejos: los objetos sólo se compran dentro del refugio.", ORILLA, sh - ORILLA - 20, sw - 2 * ORILLA, 18, 15, Kit.ORO, "centro")
	end
end

-- La hoja de reiniciar atributos: qué se te devuelve y las dos formas de pagarlo.
local function pintarReinicio(ctx: Kit.Ctx, f: Frame, sw: number, sh: number)
	local alto, izq = sh - arriba - ORILLA, math.clamp(math.floor(sw * 0.27), 150, 200)
	local usados, fuera = repartidos(), lejos()
	local g = Kit.caja(f, ORILLA, arriba, izq, alto - 54)
	Kit.pieza(g, "Hueco", 0, 0, izq, alto - 54)
	local luz = Kit.pieza(g, "Halo", izq / 2 - 72, (alto - 54) / 2 - 90, 144, 144, Kit.ORO)
	luz.ImageTransparency = 0.5
	Kit.icono(g, "Reinicio", (izq - 96) / 2, (alto - 54) / 2 - 66, 96)
	Kit.arcade(g, "+" .. usados, 0, alto - 54 - 48, izq, 16, Kit.ORO, "centro")
	Kit.texto(g, if usados == 1 then "punto de vuelta" else "puntos de vuelta", 0, alto - 54 - 26, izq, 18, 15, Kit.CLARO, "centro")
	local volver = Kit.boton(f, "Piedra", ORILLA, sh - ORILLA - 48, izq, 46, function()
		reinicia = false
		ctx.refrescar()
	end)
	volver.Name = "Reinicio_volver"
	Kit.rotuloChico(volver, "Volver", 18)

	local x, w = ORILLA + izq + 14, sw - 2 * ORILLA - izq - 14
	Kit.texto(f, "Reiniciar atributos", x, arriba, w, 26, 24, Kit.ORO)
	Kit.texto(f, "Se te devuelven todos los puntos que repartiste, para que los pongas donde quieras. No pierdes niveles, reliquias ni nada más.", x, arriba + 30, w, 58, 16, Kit.CLARO, nil, true)
	-- cómo los tienes ahora
	local y, paso = arriba + 92, w / #Config.Atributos
	local cabe = sh - ORILLA - 48 - 24 - y >= 40
	if cabe then
		for i, a in Config.Atributos do
			local cx = x + (i - 1) * paso
			Kit.pieza(f, "Hueco", cx, y, paso - 4, 40)
			Kit.icono(f, if a == "Arma" then "Fuerza" else a, cx + 2, y + 4, 32)
			Kit.arcade(f, tostring(num("Atr" .. a)), cx + 34, y + 12, paso - 4 - 34, 16, Kit.BLANCO, "centro")
		end
	end
	-- cómo se paga
	local cuesta, yb = Config.precioReinicio(num("Nivel")), sh - ORILLA - 48
	local mitad = (w - 8) / 2
	local nota, color = `Con monedas: {Config.Tienda.ReiniciarPorNivel} por cada nivel que tienes.`, Kit.CLARO
	if fuera then
		nota, color = "Estás lejos: sólo se reinician dentro del refugio.", Kit.ORO
	elseif usados == 0 then
		nota, color = "Todavía no has repartido puntos: no hay nada que devolver.", Kit.ORO
	elseif num("Reinicios") > 0 then
		nota, color = "Este ya lo pagaste: úsalo cuando quieras.", Kit.ORO
	elseif num("Monedas") < cuesta then
		nota, color = `Te faltan {Ventas.miles(cuesta - num("Monedas"))} monedas ({Config.Tienda.ReiniciarPorNivel} por cada nivel que tienes).`, Kit.ORO
	end
	Kit.texto(f, nota, x, yb - 24, w, 19, 15, color, "centro")
	local function pagar()
		Remotos.Comprar:FireServer("ReiniciarPuntos")
	end
	if num("Reinicios") > 0 then
		local b = Kit.boton(f, if fuera or usados == 0 then "Apagado" else "Oro", x, yb, w, 46, if fuera or usados == 0 then nil else pagar)
		b.Name = "Reinicio_usar"
		Kit.rotuloChico(b, "Reiniciar ahora", 19, if fuera or usados == 0 then nil else Kit.TINTA)
		return
	end
	local puede = not fuera and usados > 0
	local con = Kit.boton(f, if puede and num("Monedas") >= cuesta then "Verde" else "Apagado", x, yb, mitad, 46, if puede and num("Monedas") >= cuesta then pagar else nil)
	con.Name = "Reinicio_monedas"
	Kit.precio(con, 0, 12, mitad, cuesta, nil, if puede and num("Monedas") >= cuesta then Kit.BLANCO else Kit.CLARO)
	if puede then
		vender(ctx, f, "Reinicio", x + mitad + 8, yb, mitad).Name = "Reinicio_robux"
	else
		local b = Kit.boton(f, "Apagado", x + mitad + 8, yb, mitad, 46)
		b.Name = "Reinicio_robux"
		Kit.rotuloChico(b, precio(ctx, "Reinicio"), 19)
	end
end

-- ===== Monedas =====
local function pintarMonedas(ctx: Kit.Ctx, f: Frame, sw: number, sh: number)
	local pie = 44
	local ancho, alto = (sw - 2 * ORILLA - 16) / #Ventas.Monedas, sh - arriba - ORILLA - pie
	for i, clave in Ventas.Monedas do
		local v = Ventas.Todas[clave]
		local c = Kit.caja(f, ORILLA + (i - 1) * (ancho + 8), arriba, ancho, alto)
		c.Name = "Paquete"
		Kit.pieza(c, "Tarjeta", 0, 0, ancho, alto)
		Kit.pieza(c, "TarjetaFilo", 0, 0, ancho, alto, Kit.ORO)
		local suelto = alto - 96 - 24 - 50 -- lo que sobra se reparte entre el montón, el número y el botón
		local y = math.floor(suelto * 0.25)
		local luz = Kit.pieza(c, "Halo", ancho / 2 - 72, y - 24, 144, 144, Kit.ORO)
		luz.ImageTransparency = 0.6
		Kit.icono(c, clave, (ancho - 96) / 2, y, 96)
		y += 96 + math.floor(suelto * 0.3)
		Kit.arcade(c, Ventas.miles(v.monedas or 0), 0, y, ancho, 24, Kit.ORO, "centro", 24)
		local b = vender(ctx, c, clave, (ancho - math.min(ancho - 24, 160)) / 2, alto - 46 - math.max(6, math.floor(suelto * 0.2)), math.min(ancho - 24, 160))
		b.Name = "Comprar_" .. clave
		Kit.cascada(c, i)
	end
	local compradas = num("Compradas")
	Kit.texto(f, "Se compran con Robux y sirven para la forja, el altar y los objetos. Los cofres al azar sólo se pagan con monedas ganadas jugando. Si te derrotan en la zona roja, las compradas no se pierden."
		.. (if compradas > 0 then ` Te quedan {Ventas.miles(compradas)} compradas.` else ""), ORILLA + 2, sh - ORILLA - pie + 4, sw - 2 * ORILLA - 4, pie - 2, 15, Kit.CLARO, "centro", true)
end

-- ===== El equipo de un jefe =====
local function tiene(tipo: string, puesto: string): boolean
	return Datos.equipo[puesto .. "|" .. tipo] == true
end
local function completo(tipo: string): boolean
	for _, puesto in Config.Puestos do
		if not tiene(tipo, puesto) then
			return false
		end
	end
	return true
end
local function colorDe(tipo: string): Color3
	return Habilidades.colorDe(Config.Enemigos[tipo]) or Kit.ORO
end
local function abierto(tipo: string): boolean -- ¿ya se vende lo suyo?
	return Datos.vencido(tipo) or probando()
end
-- Se abre en el jefe más difícil de los que ya venciste al que todavía le falta soltarte algo.
local function elegirJefe()
	if jefe ~= "" then
		return
	end
	jefe = Config.OrdenJefes[1]
	for _, tipo in Config.OrdenJefes do
		if abierto(tipo) and not completo(tipo) then
			jefe = tipo
		end
	end
end
local function pintarJefes(ctx: Kit.Ctx, f: Frame, l: Kit.Limpia, sw: number, sh: number)
	local paso, alto = sw / 3, sh / 3
	for i, tipo in Config.OrdenJefes do
		local vencido = abierto(tipo)
		local cw, ch = paso - 4, alto - 4
		local t = Kit.tarjeta(l, f, ((i - 1) % 3) * paso, ((i - 1) // 3) * alto, cw, ch, if vencido then colorDe(tipo) else nil, 0, function()
			jefe = tipo
			ctx.refrescar()
		end)
		t.boton.Name = "Jefe_" .. tipo
		local lado = if cw >= 62 then 64 else 32
		Kit.icono(t.boton, tipo, (cw - lado) / 2, (ch - 10 - lado) / 2, lado, if vencido then nil else "silueta")
		for k, puesto in Config.Puestos do -- cuántas piezas suyas tienes
			Kit.liso(t.boton, cw / 2 + (k - 2) * 12 - 4, ch - 14, 8, 6, if tiene(tipo, puesto) then Kit.ORO else Kit.APAGADO)
		end
		if tipo == jefe then
			Kit.pieza(t.boton, "Eleccion", -4, -4, cw + 8, ch + 8, Kit.ORO)
		end
	end
end
local function pintarPuesto(f: Frame, l: Kit.Limpia, sw: number, sh: number)
	Kit.pieza(f, "Arco", 0, 0, sw, sh)
	local luz = Kit.pieza(f, "Halo", sw / 2 - 72, sh - 190, 144, 144, colorDe(jefe))
	luz.ImageTransparency = 0.45
	Kit.pieza(f, "Pedestal", sw / 2 - 72, sh - 66)
	if not Vista3D.heroe(l, f, 4, 26, sw - 8, sh - 26 - 40, 17, jefe) then -- todavía no hay personaje
		Kit.icono(f, Iconos.equipo("Cabeza", jefe), sw / 2 - 32, sh - 124, 64)
	end
	Kit.texto(f, Config.Enemigos[jefe].nombre, 4, 8, sw - 8, 20, 17, colorDe(jefe), "centro")
end
local eran: { [string]: boolean } = {} -- las que ya tenía la última vez que se pintó: la que acaba de llegar destella
local function pintarPiezas(ctx: Kit.Ctx, f: Frame, sw: number, sh: number)
	local vencido = abierto(jefe)
	local pie = if vencido then 20 else 50
	local alto = (sh - pie) / 3
	for i, puesto in Config.Puestos do
		local info, clave, suya = Config.InfoPuestos[puesto], Ventas.pieza(puesto, jefe), tiene(jefe, puesto)
		local c = Kit.caja(f, 0, (i - 1) * alto, sw, alto - 4)
		c.Name = "Pieza"
		Kit.pieza(c, "Hueco", 0, 0, sw, alto - 4)
		Kit.icono(c, Iconos.equipo(info.nombre, jefe), 3, (alto - 4 - 64) / 2, 64, if vencido or suya then nil else "apagado")
		Kit.texto(c, Config.Equipo[jefe][puesto], 72, 4, sw - 80, 20, 18, if suya then Kit.ORO else Kit.BLANCO)
		Kit.texto(c, info.texto, 72, 27, sw - 72 - 116, alto - 34, 16, Kit.CLARO, nil, true)
		if suya then
			Kit.pieza(c, "Palomita", sw - 110, alto / 2 + 4)
			Kit.texto(c, "Ya es tuya", sw - 82, alto / 2 + 4, 76, 20, 16, Kit.VERDE)
			if eran[clave] == false then
				Kit.destello(c, Kit.ORO)
				Kit.sonido("encanto")
			end
		elseif vencido then
			vender(ctx, c, clave, sw - 114, alto - 4 - 49, 110).Name = "Comprar_" .. clave
		else
			Kit.icono(c, "Candado", sw - 44, (alto - 4 - 32) / 2, 32, "apagado")
		end
		eran[clave] = suya
	end
	if vencido then
		local cuesta = enTuPais(ctx, Ventas.pieza(Config.Puestos[1], jefe))
		Kit.texto(f, if cuesta then `Ya son tuyas por estar probando. En tu país: {cuesta}.` else `Son las mismas que él suelta ({Config.ProbabilidadEquipo} de cada 100 victorias).`,
			0, sh - pie, sw, 18, 15, if cuesta then Kit.ORO else Kit.CLARO, "centro")
	else
		local b = Kit.boton(f, "Piedra", 0, sh - pie + 2, sw, 48, function()
			ctx.ir("Jefes", jefe)
		end)
		b.Name = "VerJefe"
		Kit.rotuloChico(b, "Primero véncelo. Ver dónde está", 17)
	end
end

-- ===== Exclusivos =====
local cual = "" -- el que se está viendo
local function suyo(familia: string): boolean
	return yo:GetAttribute("Pase" .. familia) == true
end
-- Se abre en el más nuevo que todavía no es tuyo.
local function elegirExclusivo()
	if cual ~= "" then
		return
	end
	for _, familia in Config.OrdenPases do
		if cual == "" or not suyo(familia) or suyo(cual) then
			cual = familia
		end
	end
end
local function pintarAlbum(ctx: Kit.Ctx, f: Frame, l: Kit.Limpia, sw: number, sh: number, columnas: number)
	local paso, alto = sw / columnas, math.min(96, sh / math.ceil(#Config.OrdenPases / columnas))
	for i, familia in Config.OrdenPases do
		local cw, ch = paso - 4, alto - 4
		local t = Kit.tarjeta(l, f, ((i - 1) % columnas) * paso, ((i - 1) // columnas) * alto, cw, ch, Habilidades.Familias[familia].color, 0, function()
			cual = familia
			ctx.refrescar()
		end)
		t.boton.Name = "Exclusivo_" .. familia
		Kit.icono(t.boton, familia, (cw - 64) / 2, (ch - 64) / 2, 64)
		if suyo(familia) then
			Kit.pieza(t.boton, "Palomita", cw - 26, ch - 24)
		end
		if familia == cual then
			Kit.pieza(t.boton, "Eleccion", -4, -4, cw + 8, ch + 8, Kit.ORO)
		end
	end
end
-- Tu personaje probándoselo.
local function pintarLuce(f: Frame, l: Kit.Limpia, sw: number, sh: number)
	Kit.pieza(f, "Arco", 0, 0, sw, sh)
	local luz = Kit.pieza(f, "Halo", sw / 2 - 72, sh - 196, 144, 144, Habilidades.Familias[cual].color)
	luz.ImageTransparency = 0.35
	Kit.pieza(f, "Pedestal", sw / 2 - 72, sh - 66)
	if not Vista3D.heroe(l, f, 4, 10, sw - 8, sh - 10 - 40, 17, nil, cual) then -- todavía no hay personaje
		Kit.icono(f, cual, sw / 2 - 64, sh - 178, 128)
	end
end
local function pintarExclusivo(ctx: Kit.Ctx, f: Frame, sw: number, sh: number)
	local fam = Habilidades.Familias[cual]
	local arma, mio = fam.tipo == "arma", suyo(cual)
	Kit.pieza(f, "Hueco", 0, 0, sw, sh)
	Kit.texto(f, fam.nombre, 10, 6, sw - 20, 24, 21, fam.color)
	Kit.gema(f, fam.tope, 8, 31, 32)
	Kit.texto(f, if arma then "Arma exclusiva" else "Poder exclusivo", 44, 30, sw - 54, 17, 15, Kit.CLARO)
	Kit.texto(f, `Llega a {Botin.Rarezas[fam.tope].nombre}`, 44, 46, sw - 54, 17, 15, Botin.Rarezas[fam.tope].color)
	for k = 2, #fam.habilidades do -- sus tres ataques fuertes
		Kit.icono(f, cual .. k, 10 + (k - 2) * 40, 68, 32)
	end
	Kit.texto(f, `+{Config.MasQueElPromedio}% contra enemigos y jefes`, 134, 66, sw - 144, 36, 16, Kit.ORO, nil, true)
	Kit.texto(f, fam.presume or fam.habilidades[4].texto, 10, 105, sw - 20, sh - 105 - 60, 16, Kit.CLARO, nil, true)
	local mitad = math.floor((sw - 20 - 6) / 2)
	local ver = Kit.boton(f, "Piedra", 10, sh - 54, mitad, 46, function()
		ctx.ir("Reliquias", cual) -- ahí se lee cada ataque
	end)
	ver.Name = "Ver_" .. cual
	Kit.rotuloChico(ver, "Ver sus ataques", 17)
	if mio then
		Kit.pieza(f, "Palomita", 10 + mitad + 12, sh - 42)
		Kit.texto(f, if arma then "Ya es tuya" else "Ya es tuyo", 10 + mitad + 42, sh - 42, mitad - 42, 22, 19, Kit.VERDE)
	else
		vender(ctx, f, Ventas.pase(cual), 10 + mitad + 6, sh - 54, mitad).Name = "Pase_" .. cual
	end
end

function Tienda.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	arriba = 48 - ctx.sube
	for _, p in PARTES do
		if type(ctx.dato) == "string" and string.lower(ctx.dato) == p.clave then
			parte = p.clave
		end
	end
	for clave, t in precios do -- los que Roblox no contestó se vuelven a preguntar
		if t == SIN_PRECIO then
			precios[clave] = nil
		end
	end
	elegirJefe()
	elegirExclusivo()
	reinicia = false
	local tenia = 0 -- los puntos que había repartidos cuando se pintó su hoja

	-- La piedra del fondo y, encima, lo de cada parte: sólo se repinta cuando cambia algo de lo que enseña.
	ctx.seccion(0, 0, w, h, function()
		local t = { parte, tostring(probando()) }
		if parte == "objetos" then
			table.insert(t, tostring(lejos()))
			table.insert(t, `{reinicia}{num("Nivel")}/{num("Reinicios")}`)
			if reinicia then
				table.insert(t, `{repartidos()}/{num("Monedas")}{precios.Reinicio}`)
			end
			for _, x in cosas() do
				table.insert(t, tostring(alcanza(x)))
			end
		elseif parte == "monedas" then
			table.insert(t, tostring(num("Compradas")))
			for _, clave in Ventas.Monedas do
				table.insert(t, precios[clave] or "")
			end
		elseif parte == "exclusivos" then
			table.insert(t, cual .. (precios[Ventas.pase(cual)] or ""))
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		if parte == "objetos" and reinicia then
			local hay = repartidos()
			if tenia > 0 and hay == 0 then -- ya te los devolvieron: a repartirlos
				reinicia = false
				task.defer(ctx.ir, "Heroe")
				return
			end
			tenia = hay
			pintarReinicio(ctx, f, sw, sh)
		elseif parte == "objetos" then
			tenia = 0
			pintarObjetos(ctx, f, sw, sh)
		elseif parte == "monedas" then
			pintarMonedas(ctx, f, sw, sh)
		elseif parte == "exclusivos" then
			local cuesta, arma = enTuPais(ctx, Ventas.pase(cual)), Habilidades.Familias[cual].tipo == "arma"
			Kit.texto(f, if cuesta then (if arma then `Ya es tuya por estar probando. En tu país: {cuesta}, una sola vez.` else `Ya es tuyo por estar probando. En tu país: {cuesta}, una sola vez.`)
				else "Entre jugadores pegan igual que los demás. Se compran una vez y son para siempre.",
				ORILLA, sh - ORILLA - 18, sw - 2 * ORILLA, 19, 15, if cuesta then Kit.ORO else Kit.CLARO, "centro")
		end
	end)
	-- El equipo y los exclusivos van en tres pedazos: así el personaje no se vuelve a copiar cada vez que llega un precio.
	local y, alto = arriba + 2, h - arriba - 2 - ORILLA
	local izq, der = if w >= 690 then 3 * 70 else 3 * 58, math.clamp(math.floor(w * 0.39), 250, 310)
	local medio = w - 2 * ORILLA - izq - der - 4
	ctx.seccion(ORILLA, y, izq, alto + 4, function()
		if parte ~= "equipo" then
			return ""
		end
		local t = { jefe }
		for _, tipo in Config.OrdenJefes do
			local cuantas = 0
			for i, puesto in Config.Puestos do
				cuantas += if tiene(tipo, puesto) then 2 ^ i else 0
			end
			table.insert(t, tostring(abierto(tipo)) .. cuantas)
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		if parte == "equipo" then
			pintarJefes(ctx, f, l, sw, sh)
		end
	end)
	ctx.seccion(ORILLA + izq, y, medio, alto, function()
		return if parte == "equipo" then jefe else ""
	end, function(f, l, sw, sh)
		if parte == "equipo" and sw >= 90 then
			pintarPuesto(f, l, sw, sh)
		end
	end)
	ctx.seccion(w - ORILLA - der, y, der, alto, function()
		if parte ~= "equipo" then
			return ""
		end
		local t = { jefe, tostring(abierto(jefe)), tostring(probando()) }
		for _, puesto in Config.Puestos do
			table.insert(t, tostring(tiene(jefe, puesto)) .. (precios[Ventas.pieza(puesto, jefe)] or ""))
		end
		return table.concat(t, "|")
	end, function(f, _, sw, sh)
		if parte == "equipo" then
			pintarPiezas(ctx, f, sw, sh)
		end
	end)
	local columnas = if #Config.OrdenPases > 4 then 2 else 1
	local album, dice, alza = columnas * (if w >= 690 then 80 else 72), math.clamp(math.floor(w * 0.42), 250, 330), alto - 22
	ctx.seccion(ORILLA, y, album, alza + 4, function()
		if parte ~= "exclusivos" then
			return ""
		end
		local t = { cual }
		for _, familia in Config.OrdenPases do
			table.insert(t, tostring(suyo(familia)))
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		if parte == "exclusivos" then
			pintarAlbum(ctx, f, l, sw, sh, columnas)
		end
	end)
	ctx.seccion(ORILLA + album, y, w - 2 * ORILLA - album - dice - 4, alza, function()
		return if parte == "exclusivos" then cual .. Modelos.version else ""
	end, function(f, l, sw, sh)
		if parte == "exclusivos" and sw >= 90 then
			if cual == "Serpiente" then
				Estola.pide(ctx.refrescar)
			end
			pintarLuce(f, l, sw, sh)
		end
	end)
	ctx.seccion(w - ORILLA - dice, y, dice, alza, function()
		return if parte == "exclusivos" then `{cual}|{suyo(cual)}|{probando()}|{precios[Ventas.pase(cual)]}` else ""
	end, function(f, _, sw, sh)
		if parte == "exclusivos" then
			pintarExclusivo(ctx, f, sw, sh)
		end
	end)

	-- ===== Montados sobre la orilla: los botones de las cuatro partes =====
	local letras = 0
	for _, p in PARTES do
		letras += #Idioma.di(p.nombre) * 16
	end
	local conDibujo = w >= letras + 4 * 58 + 60
	local hueco = if conDibujo then 58 else math.clamp(math.floor((w - 36 - letras) / 4), 12, 28)
	ctx.seccion(12, -ctx.sube, w - 24, 44, function()
		return parte
	end, function(f)
		f.ZIndex = 5
		local x = 0
		for _, p in PARTES do
			local si, largo = p.clave == parte, #Idioma.di(p.nombre) * 16
			local b = Kit.boton(f, if si then "Oro" else "Piedra", x, 0, largo + hueco, 44, function()
				if parte ~= p.clave or reinicia then
					parte, reinicia = p.clave, false
					ctx.refrescar()
				end
			end)
			b.Name = "Seccion_" .. p.clave
			if conDibujo then
				Kit.icono(b, p.dibujo, 8, 3, 32)
			end
			Kit.arcade(b, p.nombre, if conDibujo then 46 else hueco / 2, 11, largo, 16, if si then Kit.TINTA else Kit.BLANCO)
			x += largo + hueco + 4
		end
	end)
end

return Tienda
