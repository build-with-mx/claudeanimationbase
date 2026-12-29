--!strict
-- Pestaña Ajustes: música, destellos, idioma y el sonido que se oye cuando vences a otro jugador.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Efectos = require(script.Parent.Parent:WaitForChild("Efectos"))
local Idioma = require(script.Parent.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent.Parent:WaitForChild("Interfaz"))
local Reporte = require(script.Parent.Parent:WaitForChild("Reporte"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))

local yo = Players.LocalPlayer
local Ajustes = {}
local avisando = false -- está eligiendo qué falló

function Ajustes.ayuda(): { string }
	return {
		"Si te molestan las luces rápidas, apaga los destellos fuertes.",
		"El sonido de victoria se oye cuando vences a otro jugador. Toca uno para escucharlo y elegirlo.",
		"El juego sale en el idioma de tu Roblox. Si quieres otro, escógelo abajo a la derecha.",
		"El juego está en beta. Si algo falla, toca «Avisar de una falla» en ese momento: queda anotado qué estaba pasando, sin tu nombre.",
	}
end

local IDIOMAS = { { "es", "Español" }, { "en", "English" }, { "pt", "Português" } } -- cada uno se escribe en su idioma: así lo encuentra quien lo busca
local INTERRUPTORES = { { "musica", "AjusteMusica", "Música" }, { "destellos", "AjusteDestellos", "Destellos fuertes" }, { "oirMemes", "AjusteOirMemes", "Oír sonidos de victoria" } }

function Ajustes.pintar(ctx: Kit.Ctx)
	ctx.seccion(0, 0, ctx.w, ctx.h, function()
		local t = { Datos.txt("AjusteMeme"), tostring(avisando), Idioma.cual() }
		for _, a in INTERRUPTORES do
			table.insert(t, tostring(yo:GetAttribute(a[2]) ~= false))
		end
		return table.concat(t, "|")
	end, function(f, _, w, h)
		Kit.pieza(f, "Losa", 0, 0, w, h)
		local ancho = w - 36
		local paso = ancho / 3
		for i, a in INTERRUPTORES do
			local si = yo:GetAttribute(a[2]) ~= false
			local b = Kit.boton(f, if si then "Verde" else "Apagado", 18 + (i - 1) * paso, 22, paso - 6, 50, function()
				Remotos.Ajustar:FireServer(a[1], not si)
			end)
			b.Name = "Ajuste_" .. a[1]
			Kit.pieza(b, if si then "Palomita" else "Tache", 10, 12)
			Kit.texto(b, `{a[3]}: {if si then "sí" else "no"}`, 40, 11, paso - 6 - 46, 22, 18, Kit.BLANCO)
		end
		Kit.pieza(f, "Linea", 18, 78, ancho, 10)
		if avisando then
			Kit.texto(f, "¿Qué falló? Queda anotado qué estaba pasando en tu aparato.", 18, 90, ancho, 20, 18, Kit.ORO)
			local col, alto = (ancho + 8) / 3, math.clamp((h - 118 - 16 - 54) / 2, 46, 64)
			for i, que in Reporte.Que do
				local b = Kit.boton(f, "Piedra", 18 + ((i - 1) % 3) * col, 118 + ((i - 1) // 3) * alto, col - 8, 46, function()
					avisando = false
					local bien = Reporte.enviar(que)
					Interfaz.avisar(if bien then "Quedó anotado. Gracias por avisar" else "Ya quedó anotado: espera un momento para avisar otra vez", if bien then "bien" else "mal")
					ctx.refrescar()
				end)
				b.Name = "Falla_" .. i
				Kit.rotuloChico(b, que, 18)
			end
			local b = Kit.boton(f, "Apagado", 18, h - 16 - 46, col - 8, 46, function()
				avisando = false
				ctx.refrescar()
			end)
			b.Name = "Falla_no"
			Kit.rotuloChico(b, "Volver", 18)
			return
		end
		Kit.texto(f, "Sonido de victoria contra otro jugador", 18, 90, ancho, 20, 18, Kit.ORO)
		local version = workspace:GetAttribute("Version") -- para que quien reporte un error diga en cuál lo vio
		if type(version) == "number" and version > 0 then
			Kit.texto(f, `Versión {version}`, 18, 90, ancho, 20, 15, Kit.TENUE, "der").Name = "Version"
		end
		local elegido = Datos.txt("AjusteMeme")
		local lista = { { id = "sorpresa", nombre = "Sorpresa" } }
		for _, m in Config.Memes do
			table.insert(lista, { id = m.id, nombre = m.nombre })
		end
		local columnas = if ancho >= 600 then 4 else 3
		local col = (ancho - 8) / columnas
		local avisar = Kit.boton(f, "Oro", 18, h - 14 - 46, math.min(ancho, 250), 46, function()
			avisando = true
			ctx.refrescar()
		end)
		avisar.Name = "AvisarFalla"
		Kit.rotuloChico(avisar, "Avisar de una falla", 19, Kit.TINTA)
		-- a la derecha, el idioma
		local lado = math.min((ancho - 262 - 6 * (#IDIOMAS - 1)) / #IDIOMAS, 100)
		for i, q in IDIOMAS do
			local b = Kit.boton(f, if Idioma.cual() == q[1] then "Verde" else "Piedra", 18 + ancho - (#IDIOMAS + 1 - i) * lado - (#IDIOMAS - i) * 6, h - 14 - 46, lado, 46, function()
				Remotos.Ajustar:FireServer("idioma", q[1])
			end)
			b.Name = "Idioma_" .. q[1]
			Kit.rotuloChico(b, Idioma.ya(q[2]), 18)
		end
		local queda = ancho - 262 - lado * #IDIOMAS - 6 * (#IDIOMAS - 1)
		if queda >= 80 then
			Kit.texto(f, "Idioma", 18 + 262, h - 14 - 46 + 12, queda - 10, 20, 17, Kit.CLARO, "der")
		end
		local lienzo = Kit.lista(f, 18, 114, w - 28, h - 114 - 14 - 46 - 8, math.ceil(#lista / columnas) * 50)
		for i, m in lista do
			local b = Kit.boton(lienzo, if m.id == elegido then "Verde" else "Piedra", ((i - 1) % columnas) * col, ((i - 1) // columnas) * 50, col - 6, 46)
			b.Name = "Meme_" .. m.id
			b.Activated:Connect(function()
				Efectos.meme(m.id)
				Remotos.Ajustar:FireServer("meme", m.id)
			end)
			Kit.icono(b, Iconos.meme(m.id), 8, 4, 32)
			Kit.texto(b, m.nombre, 46, 11, col - 6 - 46 - 4, 17, 17, Kit.BLANCO)
		end
	end)
end

return Ajustes
