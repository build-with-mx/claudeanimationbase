--!strict
-- Levanta un terreno de Compartido/Relieve: el piso con sus escalones, el fondo de su río (o de su lava), los puentes y los árboles y peñas
-- que chocan. Lo usan la selva y la zona roja, cada una con sus colores. Las orillas, las plantas y lo que corre las pone cada pantalla
-- (client/Terreno).
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Obra = require(script.Parent.Obra)

local pieza, adorno, cilindro, cuna, traje = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.cuna, Obra.traje
local V = Vector3.new
local UNO = Vector3.one

local Terreno = {}
Terreno.PISO = -0.05 -- el piso parejo queda apenas debajo de los caminos: si no, parpadean
local PISO = Terreno.PISO

export type Suelo = { color: Color3, material: Enum.Material }
export type Look = {
	bajo: Color3, alto: Color3, material: Enum.Material, -- entre más alto, más claro: así cada escalón se distingue del de abajo
	suelos: { [string]: Suelo }, -- lo que se tiende encima, por su letra
}
function Terreno.piso(t: Relieve.Terreno, look: Look)
	for _, c in t.Cajas do
		local letra, x, z, ancho, fondo = c[1] :: string, c[2] :: number, c[3] :: number, c[4] :: number, c[5] :: number
		local suelo = look.suelos[letra]
		if suelo then
			-- apoyado justo encima: si bajara más, su orilla parpadearía contra la del piso
			local y = Relieve.nivel(x, z) * Relieve.ESCALON
			local p = adorno(pieza("Tapete", V(ancho, 0.05, fondo), CFrame.new(x, y + PISO + 0.025, z), suelo.color, suelo.material))
			p.CastShadow = false
			continue
		end
		local n = tonumber(letra) or 0
		local grueso = if n == 0 then 4 else Relieve.ESCALON
		pieza(if n == 0 then "Suelo" else "Loma", V(ancho, grueso, fondo), CFrame.new(x, n * Relieve.ESCALON + PISO - grueso / 2, z), look.bajo:Lerp(look.alto, n / 6), look.material)
	end
end

-- El fondo y la superficie van de lado a lado, por debajo de todo: sólo asoman donde no hay tierra encima. `etiqueta`: con ella «Guíame»
-- sabe que por ahí es mejor no pasar (client/Rastro).
function Terreno.hondo(t: Relieve.Terreno, lecho: Suelo, etiqueta: string, nombre: string, cubre: Suelo): Part
	local ancho, largo = t.X1 - t.X0, t.Z1 - t.Z0
	local centro = V(t.X0 + ancho / 2, 0, t.Z0 + largo / 2)
	local abajo = pieza("Lecho", V(ancho + 4, 2, largo + 4), CFrame.new(centro + V(0, Relieve.FONDO + PISO - 1, 0)), lecho.color, lecho.material)
	local vado = Instance.new("PathfindingModifier")
	vado.Label = etiqueta
	vado.Parent = abajo
	local arriba = adorno(pieza(nombre, V(ancho + 2, 0.2, largo + 2), CFrame.new(centro + V(0, Relieve.AGUA - 0.1, 0)), cubre.color, cubre.material))
	arriba.CastShadow = false
	return arriba
end

-- La joroba de un puente: su piso y sus dos rampas. Regresa su lugar; los pretiles los pone quien lo pide.
function Terreno.puente(p: Relieve.Puente, suelo: Suelo): CFrame
	local cf = CFrame.new(p.x, 0, p.z) * CFrame.Angles(0, math.rad(p.giro), 0)
	local rampa = p.largo - p.medio
	pieza("Puente", V(p.ancho * 2, p.alto + 2, p.medio * 2), cf * CFrame.new(0, p.alto / 2 - 1, 0), suelo.color, suelo.material)
	for _, k in { 0, 1 } do
		cuna("Puente", V(p.ancho * 2, p.alto, rampa), cf * CFrame.Angles(0, k * math.pi, 0) * CFrame.new(0, p.alto / 2, -p.medio - rampa / 2), suelo.color, suelo.material)
	end
	return cf
end

-- Dónde y cómo va una de las cosas regadas: apoyada en su piso.
function Terreno.lugar(c: Relieve.Cosa): CFrame
	return CFrame.new(c.x, Relieve.piso(c.x, c.z) + PISO, c.z) * CFrame.Angles(0, math.rad(c.giro), 0)
end
-- De cada cosa se dice qué choca. Troncos: diámetro, hasta dónde llega y qué tanto se ladea. Bloques: medidas y su centro.
-- `astas`: palos entre dos puntos: { de, a, grosor }.
export type Choca = { tronco: { number }?, astas: { { any } }?, bloque: Vector3?, en: Vector3?, color: Color3, material: Enum.Material, nombre: string, luz: Color3? }
function Terreno.sembrar(cosas: { Relieve.Cosa }, chocan: { [string]: Choca })
	for _, c in cosas do
		local x = chocan[c.que]
		if not x then
			continue -- no choca: lo pone cada pantalla
		end
		local cf, k = Terreno.lugar(c), c.talla
		traje(c.que, cf, UNO * k, x.luz, function()
			local tronco, astas, bloque = x.tronco, x.astas, x.bloque
			if astas then
				for _, a in astas do
					Obra.barra(x.nombre, cf * ((a[1] :: Vector3) * k), cf * ((a[2] :: Vector3) * k), (a[3] :: number) * k, x.color, x.material)
				end
			elseif tronco then
				local ladea = CFrame.Angles(0, 0, math.rad(tronco[3] or 0))
				cilindro(x.nombre, tronco[1] * k, tronco[2] * k, cf * ladea * CFrame.new(0, tronco[2] * k / 2, 0), x.color, x.material)
			elseif bloque then
				pieza(x.nombre, bloque * k, cf * CFrame.new((x.en or V(0, bloque.Y / 2 - 0.2 / k, 0)) * k), x.color, x.material)
			end
		end)
	end
end

return Terreno
