--!strict
-- La mitad SECRETOS de la pestaña Mapa: las armas escondidas. Cada una con su pista y lo que pide para dejarse sacar.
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

local elegida: string? = nil -- la que tocó
-- La que se está viendo: la que tocó o, si no ha tocado ninguna, la que le toca buscar.
local function cual(): string
	if elegida then
		return elegida
	end
	for _, id in Config.OrdenEscondidas do
		if Datos.reliquias[id] == nil then
			return id
		end
	end
	return Config.OrdenEscondidas[#Config.OrdenEscondidas]
end

function Secretos.firma(): string
	local t = { cual() }
	for _, id in Config.OrdenEscondidas do
		table.insert(t, tostring(Datos.reliquias[id] or 0))
		for _, q in Config.Escondidas[id].requisitos do
			local _, tiene = Config.cumple(yo, q)
			table.insert(t, tostring(math.min(tiene, q.valor)))
		end
	end
	return table.concat(t, "|")
end

-- Arriba, los lugares unidos por un camino punteado: se tocan. Abajo, la escogida: a la izquierda su pista y a la derecha lo que pide.
function Secretos.dibujar(ctx: Kit.Ctx, f: Frame, w: number, h: number)
	Kit.pieza(f, "Pergamino", 0, 0, w, h)
	local n = #Config.OrdenEscondidas
	local baja = 41 -- arriba van montados los botones de las mitades (acaban en 32)
	local paso = math.min(150, (w - 40) / n)
	local lado = if h >= 340 and paso >= 124 then 96 else 64
	local x0 = (w - paso * n) / 2
	for x = x0 + paso / 2, x0 + paso * (n - 0.5), 14 do
		Kit.liso(f, x, baja + lado / 2, 7, 4, Kit.CAFE, 0.45)
	end
	local esta = cual()
	for i, id in Config.OrdenEscondidas do
		local mia = Datos.reliquias[id] :: number?
		local b = Kit.zona(f, x0 + (i - 1) * paso, baja - 8, paso, lado + 16, function()
			elegida = id
			ctx.refrescar()
		end)
		b.Name = "Secreto_" .. id
		local medio = paso / 2
		Kit.pieza(b, "Halo", medio - lado * 0.7, 8 - lado * 0.2, lado * 1.4, lado * 1.4, Kit.PAPEL).ImageTransparency = 0
		if id == esta then
			Kit.pieza(b, "Eleccion", medio - lado / 2 - 7, 1, lado + 14, lado + 14, Kit.ROJO)
		end
		Kit.icono(b, id, medio - lado / 2, 8, lado, if mia then nil else "silueta")
		Kit.categoria(b, id, mia or Config.Escondidas[id].rareza, medio + lado / 2 - 14, 0, 32)
		if mia then
			Kit.pieza(b, "Palomita", medio - lado / 2 - 8, lado - 12)
		end
		Kit.cascada(b, i)
	end

	local info, mia = Config.Escondidas[esta], Datos.reliquias[esta] :: number?
	local r = Botin.de(esta, mia or info.rareza)
	local y0, mitad = baja + lado + 20, math.floor(w * 0.5)
	local cabe = h - y0 - 12
	local c = Kit.caja(f, 0, y0, w, cabe)
	Kit.liso(c, mitad, 4, 2, cabe - 10, Kit.CAFE, 0.6)
	local ancho = mitad - 44
	Kit.texto(c, if mia then Habilidades.Familias[esta].nombre else "Arma escondida", 28, 0, ancho, 30, 27, Kit.TINTA)
	Kit.texto(c, if mia then `{r.nombre} · ya es tuya` else r.nombre, 28, 30, ancho, 20, 18, Kit.CAFE)
	local pista = `«{info.pista}»`
	local tam = 23 -- la letra más grande que quepa
	while tam > 14 and Kit.renglones(pista, ancho, tam) * (tam + 3) > cabe - 54 do
		tam -= 1
	end
	Kit.texto(c, pista, 28, 54, ancho, cabe - 54, tam, Kit.CAFE, nil, true)

	local x1, alto = mitad + 22, math.min(42, (cabe - 30) / #info.requisitos)
	Kit.texto(c, "Pide:", x1, 0, w - x1 - 24, 30, 23, Kit.TINTA)
	for k, q in info.requisitos do
		local ya, tiene = Config.cumple(yo, q)
		local y = 32 + (k - 1) * alto
		Kit.pieza(c, if ya then "Palomita" else "Tache", x1, y + (alto - 24) / 2)
		Kit.texto(c, q.texto .. (if ya or q.valor == 1 then "" else ` ({tiene})`), x1 + 34, y, w - x1 - 54, alto, 22, Kit.TINTA)
	end
	Kit.cascada(c, 2)
end

return Secretos
