--!strict
-- Pestaña Ajustes: música, destellos y el sonido que se oye cuando vences a otro jugador.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Efectos = require(script.Parent.Parent:WaitForChild("Efectos"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))

local yo = Players.LocalPlayer
local Ajustes = {}

function Ajustes.ayuda(): { string }
	return {
		"Si te molestan las luces rápidas, apaga los destellos fuertes.",
		"El sonido de victoria se oye cuando vences a otro jugador.",
		"Toca uno para escucharlo y elegirlo.",
	}
end

local INTERRUPTORES = { { "musica", "AjusteMusica", "Música" }, { "destellos", "AjusteDestellos", "Destellos fuertes" }, { "oirMemes", "AjusteOirMemes", "Oír sonidos de victoria" } }

function Ajustes.pintar(ctx: Kit.Ctx)
	ctx.seccion(0, 0, ctx.w, ctx.h, function()
		local t = { Datos.txt("AjusteMeme") }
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
		Kit.texto(f, "Sonido de victoria contra otro jugador", 18, 90, ancho, 20, 18, Kit.ORO)
		local version = workspace:GetAttribute("Version") -- para que quien reporte un error diga en cuál lo vio
		if type(version) == "number" and version > 0 then
			Kit.texto(f, `Versión {version}`, 18, 90, ancho, 20, 15, Kit.TENUE, "der").Name = "Version"
		end
		local elegido = Datos.txt("AjusteMeme")
		local lista = { { id = "sorpresa", nombre = "Sorpresa" } }
		for _, m in Config.Memes do
			table.insert(lista, { id = m.id, nombre = Kit.sinEmoji(m.nombre) })
		end
		local columnas = if ancho >= 600 then 4 else 3
		local col = (ancho - 8) / columnas
		local lienzo = Kit.lista(f, 18, 114, w - 28, h - 114 - 16, math.ceil(#lista / columnas) * 50)
		for i, m in lista do
			local b = Kit.boton(lienzo, if m.id == elegido then "Verde" else "Piedra", ((i - 1) % columnas) * col, ((i - 1) // columnas) * 50, col - 6, 46)
			b.Name = "Meme_" .. m.id
			b.Activated:Connect(function()
				Efectos.meme(m.id)
				Remotos.Ajustar:FireServer("meme", m.id)
			end)
			Kit.rotuloChico(b, m.nombre, 17)
		end
	end)
end

return Ajustes
