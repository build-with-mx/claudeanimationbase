--!strict
-- Pestaña Mascotas: un álbum con la cría de cada jefe (en sombra si todavía no la tienes) y, junto, la que ves: viva en su nicho, qué te mejora,
-- cuánto le falta para crecer y el botón para que te acompañe. Se ganan venciendo a su jefe: no se compran ni salen al azar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Mascotas = require(Compartido:WaitForChild("Mascotas"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local Vista3D = require(script.Parent:WaitForChild("Vista3D"))
local num, txt = Datos.num, Datos.txt

local Pagina = {}
local elegida: string? = nil -- la que se ve
local pedida = false -- acaba de pedir que lo acompañe: cuando el servidor conteste, festeja

-- Cómo te ayuda a pelear, según lo que hace.
local PELEA: { [string]: string } = {
	embiste = "Se avienta de cabeza contra quien golpeas",
	pisa = "Le cae encima a quien golpeas",
	estocada = "Vuela de punta contra quien golpeas",
	sopla = "Le sopla a quien golpeas",
	hechiza = "Le lanza un hechizo a quien golpeas",
}

function Pagina.ayuda(): { string }
	return {
		"Cada jefe tiene su cría. Es tuya la primera vez que lo vences: siempre, sin sorteos. Nunca se venden por Robux.",
		"Te acompaña una a la vez. Va a tu lado, mejora a tu personaje y le pega al enemigo que tú estás golpeando.",
		`Crece cada vez que vuelves a vencer a su jefe: con {table.concat(Mascotas.Victorias, ", ")} victorias llega a los niveles 1 a {Mascotas.Maximo}. Se hace más grande, mejora más y pega más fuerte.`,
		"Lo que le quita al jefe cuenta como tuyo para el premio, pero no les da experiencia a tus reliquias: ésas sólo suben usándolas.",
		"En la zona roja no ataca a nadie y lo que te mejora vale la mitad.",
	}
end

local function llevas(): (string?, number)
	return Mascotas.leer(txt("Mascota"))
end
-- Los cinco pasos de su crecimiento: encendidos los que ya dio.
local function pasos(padre: Instance, x: number, y: number, lado: number, nivel: number, color: Color3)
	for i = 1, Mascotas.Maximo do
		local xx = x + (i - 1) * (lado + 3)
		Kit.liso(padre, xx, y, lado, lado, Kit.TINTA)
		Kit.liso(padre, xx + 2, y + 2, lado - 4, lado - 4, if i <= nivel then color else Kit.HUECO)
	end
end

function Pagina.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	local dato = ctx.dato
	if type(dato) == "string" and Mascotas.Todas[dato] then
		elegida = dato
	end
	local suya = elegida or (llevas()) or Config.OrdenJefes[1]
	elegida = suya
	pedida = false
	local anchoIzq = math.clamp(math.floor(w * 0.46), 296, 380)
	local anchoDer = w - anchoIzq - 2

	-- ===== El álbum =====
	ctx.seccion(0, 0, anchoIzq, h, function()
		local t = { tostring(elegida), txt("Mascota") }
		for _, jefe in Config.OrdenJefes do
			table.insert(t, tostring(Mascotas.nivel(num("Vencido" .. jefe))))
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local columnas = 3
		local filas = math.ceil(#Config.OrdenJefes / columnas)
		local ancho, alto = math.floor((sw - 32) / columnas), math.max(94, math.floor((sh - 32) / filas))
		local lienzo = Kit.lista(f, 14, 14, sw - 28, sh - 28, filas * alto + 2)
		local puesta = llevas()
		for k, jefe in Config.OrdenJefes do
			local m = Mascotas.Todas[jefe]
			local nivel = Mascotas.nivel(num("Vencido" .. jefe))
			local x, y = ((k - 1) % columnas) * ancho + 2, ((k - 1) // columnas) * alto + 2
			local cw, ch = ancho - 4, alto - 4
			local t = Kit.tarjeta(l, lienzo, x, y, cw, ch, if nivel > 0 then m.color else nil, 0, function()
				elegida = jefe
				ctx.refrescar()
			end)
			t.boton.Name = "Mascota_" .. jefe
			Kit.icono(t.boton, m.modelo, math.floor((cw - 64) / 2), 3, 64, if nivel > 0 then nil else "silueta")
			Kit.texto(t.boton, if nivel > 0 then m.nombre else Config.Enemigos[jefe].nombre, 3, ch - 23, cw - 6, 17, 14, if nivel > 0 then Kit.BLANCO else Kit.TENUE, "centro")
			if nivel > 0 then
				for i = 1, nivel do -- su nivel, en cuadritos a la izquierda
					Kit.liso(t.boton, 7, 9 + (i - 1) * 10, 7, 7, Kit.TINTA)
					Kit.liso(t.boton, 8, 10 + (i - 1) * 10, 5, 5, m.color)
				end
			end
			if puesta == jefe then
				Kit.pieza(t.boton, "Palomita", cw - 28, 6)
			end
			if jefe == elegida then
				Kit.pieza(t.boton, "Eleccion", -4, -4, cw + 8, ch + 8, Kit.ORO)
			end
			Kit.cascada(t.boton, k)
		end
	end)

	-- ===== La que ves =====
	ctx.seccion(anchoIzq + 2, 0, anchoDer, h, function()
		local jefe = elegida :: string
		return `{jefe}|{num("Vencido" .. jefe)}|{txt("Mascota")}|{num("Nivel")}`
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local jefe = elegida :: string
		local m, info = Mascotas.Todas[jefe], Config.Enemigos[jefe]
		local victorias = num("Vencido" .. jefe)
		local nivel = Mascotas.nivel(victorias)
		local puesta = llevas() == jefe
		local pie = 54 -- el botón
		-- su nicho, con ella adentro
		local aw = math.clamp(math.floor((sw - 32) * 0.44), 104, 190)
		local nh = sh - 28 - pie
		local nicho = Kit.caja(f, 14, 14, aw, nh)
		nicho.Name = "Nicho"
		Kit.pieza(nicho, "Arco", 0, 0, aw, nh)
		local luz = Kit.pieza(nicho, "Halo", aw / 2 - 72, nh - 184, 144, 144, m.color)
		luz.ImageTransparency = if nivel > 0 then 0.4 else 0.75
		Kit.pieza(nicho, "Pedestal", aw / 2 - 72, nh - 66)
		local pide = if nivel > 0 then Vista3D.cria(l, nicho, 4, 6, aw - 8, nh - 40, jefe, nivel, 22) else nil
		if not pide then
			local lado = if aw >= 140 and nh >= 200 then 128 elseif aw >= 108 then 96 else 64
			Kit.icono(nicho, m.modelo, math.floor((aw - lado) / 2), nh - 52 - lado, lado, if nivel > 0 then nil else "silueta")
		elseif pedida and puesta then
			pide("feliz")
			Kit.sonido("ascenso", 1.6)
		end
		pedida = false
		-- lo que hay que saber de ella
		local x, ancho = 14 + aw + 10, sw - 14 - aw - 10 - 16
		local y = 14
		local function renglon(t: string, tam: number, color: Color3): TextLabel
			local n = math.min(3, Kit.renglones(t, ancho, tam))
			local letrero = Kit.texto(f, t, x, y, ancho, n * (tam + 2) + 2, tam, color, nil, n > 1)
			y += n * (tam + 2) + 5
			return letrero
		end
		if nivel > 0 then
			renglon(m.nombre, 21, m.color)
			pasos(f, x, y, 14, nivel, m.color)
			Kit.arcade(f, `Nv{nivel}`, x + Mascotas.Maximo * 17 + 6, y - 1, 60, 16, Kit.ORO_CLARO)
			y += 24
			renglon("Te mejora: " .. Mascotas.texto(jefe, nivel), 16, Kit.BLANCO).Name = "Mejora"
			renglon(PELEA[m.ataque], 14, Kit.CLARO)
			Kit.pieza(f, "Linea", x, y + 1, ancho, 10)
			y += 16
			local sigue = Mascotas.sigue(victorias)
			if sigue then
				renglon(`Crece venciendo {Config.alJefe(jefe)}: vas en {victorias} de {sigue}`, 14, Kit.CLARO).Name = "Falta"
				Kit.barra(f, x, y, ancho, 12, m.color, victorias / sigue)
				y += 18
				renglon(`En nivel {nivel + 1}: {Mascotas.texto(jefe, nivel + 1)}`, 14, Kit.TENUE)
			else
				renglon("Ya creció todo lo que podía", 14, Kit.VERDE).Name = "Falta"
			end
		else
			renglon("???", 21, Kit.TENUE)
			renglon(`Vence {Config.alJefe(jefe)} y esta cría se va contigo: siempre, a la primera`, 16, Kit.BLANCO).Name = "Falta"
			renglon("Con ella: " .. Mascotas.texto(jefe, 1), 15, Kit.CLARO)
			local suyo = if info.jefe then info.jefe.nivel else 0
			renglon(`Su jefe es de nivel {suyo} (vas en el {num("Nivel")})`, 14, if num("Nivel") >= suyo then Kit.VERDE else Kit.TENUE)
		end
		-- el botón
		local b = Kit.boton(f, if nivel < 1 then "Piedra" elseif puesta then "Piedra" else "Oro", 14, sh - 14 - 46, sw - 28, 46, function()
			if nivel < 1 then
				ctx.ir("Jefes", jefe)
			else
				pedida = not puesta
				Remotos.Mascota:FireServer(if puesta then "" else jefe)
			end
		end)
		b.Name = "Acompana"
		Kit.rotulo(b, if nivel < 1 then "VER A SU JEFE" elseif puesta then "QUE DESCANSE" else "QUE VENGA", if nivel > 0 and not puesta then Kit.TINTA else Kit.BLANCO)
	end)
end

return Pagina
