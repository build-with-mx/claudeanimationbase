--!strict
-- Pestaña Tienda: una repisa con los objetos y su precio en monedas, y a la derecha los exclusivos (se compran con Robux, una vez).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local num = Datos.num

local yo = Players.LocalPlayer
local Tienda = {}
local precios: { [string]: string } = {} -- lo que cuesta cada exclusivo, ya preguntado a Roblox
local vista: string? = nil -- el objeto del que se lee la descripción
local pidio = 0 -- cuándo pidió un cofre: hasta que llega, otro toque no compra dos

function Tienda.ayuda(): { string }
	return {
		"La tienda sólo funciona dentro del refugio.",
		"Toca un objeto para leer qué hace; toca su precio para comprarlo.",
		`Llevas hasta {Config.TopeObjetos} de cada objeto.`,
		"Cofre común: una reliquia al azar. Sus probabilidades están en Jefes, en la tarjeta Cofres.",
		"Exclusivos: se compran una sola vez con Robux y son para siempre.",
		"No son más fuertes: van en la misma categoría que tu mejor arma (o poder) ganada jugando, empiezan en nivel 1 y sólo suben si los usas, como los demás.",
		"Su forma final también se gana jugando: cuesta lo mismo que todo el camino de las otras.",
		"Un poder exclusivo se une a ti en el Altar: la primera vez es gratis.",
		"Los cofres se ganan jugando: nunca se venden por Robux.",
	}
end

type Cosa = { id: string, dibujo: string, nombre: string, texto: string, precio: number }
local function cosas(): { Cosa }
	local lista: { Cosa } = {}
	for _, id in Config.OrdenObjetos do
		local o = Config.Objetos[id]
		table.insert(lista, { id = id, dibujo = id, nombre = o.nombre, texto = o.texto, precio = o.precio })
	end
	table.insert(lista, { id = "CofreComun", dibujo = "Cofre", nombre = "Cofre común", texto = "Una reliquia al azar (sus probabilidades están en Jefes, tarjeta Cofres)", precio = Config.Tienda.CofreComun })
	table.insert(lista, { id = "ReiniciarPuntos", dibujo = "Nivel", nombre = "Reiniciar atributos", texto = "Te devuelve todos los puntos para repartirlos otra vez", precio = Config.Tienda.ReiniciarPuntos })
	return lista
end

function Tienda.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	local anchoDer = math.clamp(math.floor(w * 0.36), 236, 290)
	local anchoIzq = w - anchoDer - 2
	local lista = cosas()

	-- ===== La repisa =====
	ctx.seccion(0, 0, anchoIzq, h, function()
		local t = { vista or "" }
		for _, x in lista do
			table.insert(t, tostring(num("Monedas") >= x.precio))
		end
		return table.concat(t, "|")
	end, function(f, _, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local columnas = 3
		local filas = math.ceil(#lista / columnas)
		local pie = 36
		local paso, alto = (sw - 32) / columnas, (sh - 32 - pie) / filas
		for fila = 1, filas do
			Kit.pieza(f, "Repisa", 18, 16 + (fila - 1) * alto + 50, sw - 36, 24)
		end
		for i, x in lista do
			local cx, cy = 16 + ((i - 1) % columnas) * paso, 16 + ((i - 1) // columnas) * alto
			local ver = Kit.zona(f, cx + 2, cy, paso - 4, math.min(78, alto - 52), function()
				vista = x.id
				ctx.refrescar()
			end)
			ver.Name = "Ver_" .. x.id
			Kit.icono(ver, x.dibujo, (paso - 4 - 64) / 2, -8, 64)
			Kit.texto(ver, x.nombre, 0, 60, paso - 4, 18, 16, if vista == x.id then Kit.ORO else Kit.BLANCO, "centro")
			local puede = num("Monedas") >= x.precio
			local b = Kit.boton(f, if puede then "Verde" else "Apagado", cx + (paso - math.min(paso - 8, 130)) / 2, cy + alto - 48, math.min(paso - 8, 130), 46, function()
				if x.id == "CofreComun" then
					if os.clock() - pidio < 1.2 then
						return
					end
					pidio = os.clock()
				end
				Remotos.Comprar:FireServer(x.id)
			end)
			b.Name = "Comprar_" .. x.id
			Kit.precio(b, 0, 12, math.min(paso - 8, 130), x.precio, nil, if puede then Kit.BLANCO else Kit.CLARO)
			Kit.cascada(b, i)
		end
		-- al pie: qué hace el objeto tocado
		local elegido: Cosa? = nil
		for _, x in lista do
			elegido = if x.id == vista then x else elegido
		end
		Kit.pieza(f, "Hueco", 16, sh - 16 - pie + 2, sw - 32, pie - 2)
		Kit.texto(f, if elegido then elegido.texto else "Toca un objeto para leer qué hace. Sólo se compra dentro del refugio.", 24, sh - 16 - pie + 9, sw - 48, 18, 15, if elegido then Kit.BLANCO else Kit.TENUE, "centro")
	end)

	-- ===== Exclusivos =====
	ctx.seccion(anchoIzq + 2, 0, anchoDer, h, function()
		local t = {}
		for _, familia in Config.OrdenPases do
			table.insert(t, tostring(yo:GetAttribute("Pase" .. familia) == true) .. (precios[familia] or ""))
		end
		return table.concat(t, "|")
	end, function(f, _, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		Kit.arcade(f, "EXCLUSIVOS", 0, 20, sw, 16, Kit.ORO, "centro")
		local n = #Config.OrdenPases
		local alto = math.min(124, (sh - 44 - 16 - 36) / n)
		for i, familia in Config.OrdenPases do
			local fam, id = Habilidades.Familias[familia], Config.Pases[familia].id
			local suyo = yo:GetAttribute("Pase" .. familia) == true
			local y = 44 + (i - 1) * alto
			Kit.pieza(f, "Hueco", 14, y, sw - 28, alto - 4)
			local ver = Kit.zona(f, 16, y + 2, 68, alto - 8, function()
				ctx.ir("Reliquias", familia) -- ahí están sus ataques
			end)
			ver.Name = "Ver_" .. familia
			Kit.icono(ver, familia, 2, (alto - 8 - 64) / 2, 64)
			Kit.texto(f, fam.nombre, 86, y + 6, sw - 28 - 78, 20, 18, fam.color)
			Kit.texto(f, if fam.tipo == "arma" then "Arma exclusiva" else "Poder exclusivo", 86, y + 26, sw - 28 - 78, 16, 14, Kit.TENUE)
			if id ~= 0 and not precios[familia] then
				precios[familia] = "…"
				task.spawn(function()
					local ok, info = pcall(function()
						return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.GamePass)
					end)
					precios[familia] = if ok and type(info) == "table" and info.PriceInRobux then `R$ {info.PriceInRobux}` else "Ver precio"
					ctx.refrescar()
				end)
			end
			local rotulo = if suyo then "Ya es tuyo" elseif id ~= 0 then precios[familia] or "…" elseif RunService:IsStudio() then "Probar (Studio)" else "Próximamente"
			local estilo = if suyo then "Verde" elseif id == 0 and not RunService:IsStudio() then "Apagado" else "Turq"
			local b = Kit.boton(f, estilo, 86, y + alto - 4 - 50, sw - 28 - 78, 46, if suyo then nil else function()
				Remotos.ComprarPase:FireServer(familia)
			end)
			b.Name = "Pase_" .. familia
			Kit.rotuloChico(b, rotulo, 19)
		end
		Kit.texto(f, "No son más fuertes: igualan tu mejor categoría y empiezan en nivel 1.", 16, sh - 16 - 34, sw - 32, 32, 14, Kit.TENUE, "centro", true)
	end)
end

return Tienda
