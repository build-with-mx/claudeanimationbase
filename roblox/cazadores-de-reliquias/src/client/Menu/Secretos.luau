--!strict
-- Pestaña Secretos: un mapa del tesoro con las armas escondidas. Cada una con su pista y lo que pide para dejarse sacar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))

local yo = Players.LocalPlayer
local Secretos = {}

function Secretos.ayuda(): { string }
	return {
		"Hay armas clavadas en lugares secretos.",
		"No salen en cofres: hay que encontrarlas, ser digno y sacarlas a jalones.",
		"Una está viva: despierta y hay que vencerla.",
		"Cada pista dice por dónde buscar.",
	}
end

function Secretos.pintar(ctx: Kit.Ctx)
	ctx.seccion(0, 0, ctx.w, ctx.h, function()
		local t = {}
		for _, id in Config.OrdenEscondidas do
			table.insert(t, tostring(Datos.reliquias[id] or 0))
			for _, q in Config.Escondidas[id].requisitos do
				local _, tiene = Config.cumple(yo, q)
				table.insert(t, tostring(math.min(tiene, q.valor)))
			end
		end
		return table.concat(t, "|")
	end, function(f, _, w, h)
		Kit.pieza(f, "Pergamino", 0, 0, w, h)
		local n = #Config.OrdenEscondidas
		local ancho = (w - 44) / n
		-- el camino punteado que une los tres lugares
		for x = 22 + ancho / 2, w - 22 - ancho / 2, 14 do
			Kit.liso(f, x, 50, 7, 4, Kit.CAFE, 0.45)
		end
		for i, id in Config.OrdenEscondidas do
			local info, fam = Config.Escondidas[id], Habilidades.Familias[id]
			local tengo = Datos.reliquias[id] ~= nil
			local mia = Datos.reliquias[id] :: number?
			local r = Botin.de(id, mia or info.rareza)
			local x = 22 + (i - 1) * ancho
			local c = Kit.caja(f, x, 12, ancho, h - 24)
			Kit.pieza(c, "Halo", ancho / 2 - 48, -4, nil, nil, Kit.PAPEL).ImageTransparency = 0
			Kit.icono(c, id, ancho / 2 - 32, 8, 64, if tengo then nil else "silueta")
			Kit.categoria(c, id, mia or info.rareza, ancho / 2 + 26, 2, 32)
			if tengo then
				Kit.pieza(c, "Palomita", ancho / 2 - 50, 10)
			end
			Kit.texto(c, if tengo then fam.nombre else "Arma escondida", 6, 78, ancho - 12, 22, 20, Kit.TINTA, "centro")
			Kit.texto(c, if tengo then `{r.nombre} · ya es tuya` else r.nombre, 6, 100, ancho - 12, 17, 15, Kit.CAFE, "centro")
			local pista = `«{info.pista}»`
			local renglones = Kit.renglones(pista, ancho - 20, 16)
			Kit.texto(c, pista, 10, 122, ancho - 20, renglones * 18, 16, Kit.CAFE, "centro", true)
			local y = math.max(122 + renglones * 18 + 8, h - 24 - 26 - #info.requisitos * 23)
			Kit.texto(c, "Pide:", 10, y, ancho - 20, 18, 16, Kit.TINTA)
			for k, q in info.requisitos do
				local ya, tiene = Config.cumple(yo, q)
				Kit.pieza(c, if ya then "Palomita" else "Tache", 10, y + k * 23)
				Kit.texto(c, q.texto .. (if ya or q.valor == 1 then "" else ` ({tiene})`), 38, y + k * 23, ancho - 44, 20, 15, Kit.TINTA)
			end
			Kit.cascada(c, i * 2)
		end
	end)
end

return Secretos
