--!strict
-- El campo de batalla de los gigantes (la zona roja): ceniza en lomas, un río de lava que rodea el coliseo, dos fortines y lo que dejaron
-- clavado sus dueños: una espada, una lanza, un yelmo por el que se camina, un trono… Dónde va cada cosa sale de `modelos/roja.py` (ver
-- Compartido/Relieve). Aquí sólo están los bloques que chocan y el piso; lo demás lo pone cada pantalla (client/Roja y client/Lava).
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Datos = require(Compartido:WaitForChild("RojaDatos")) :: any
local Choques = require(script.Parent.ChoquesGigantes)
local Obra = require(script.Parent.Obra)
local Terreno = require(script.Parent.Terreno)

local pieza, adorno, traje = Obra.pieza, Obra.adorno, Obra.traje
local V = Vector3.new
local UNO = Vector3.one
local rgb = Color3.fromRGB
local M = Enum.Material
local NEGRA, VINO, HUESO, ACERO, BRONCE, MADERA = rgb(74, 62, 82), rgb(104, 62, 66), rgb(206, 190, 166), rgb(148, 150, 176), rgb(132, 98, 62), rgb(98, 72, 58)
local FUEGO, CALOR = rgb(255, 140, 60), rgb(255, 190, 62)

local Roja = {}

-- ===== Lo que dejaron los gigantes ===== : los bloques que chocan salen de medir cada pieza esculpida (ChoquesGigantes).
local DE: { [string]: { color: Color3, material: Enum.Material } } = {
	N = { color = NEGRA, material = M.Limestone }, H = { color = HUESO, material = M.Limestone }, A = { color = ACERO, material = M.Metal },
	B = { color = BRONCE, material = M.CorrodedMetal }, M = { color = MADERA, material = M.Wood },
}
local function gigante(que: string, cf: CFrame)
	for i, b in Choques[que] do
		local de = DE[b[1]]
		local menos = 0.1 * (1 + i % 3) -- una pizca más chicos y no todos igual: si se ven (su modelo no llegó), sus caras no parpadean
		pieza(que, V(b[5] - menos, b[6] - menos, b[7] - menos), cf * CFrame.new(b[2], b[3], b[4]) * CFrame.fromOrientation(math.rad(b[8]), math.rad(b[9]), math.rad(b[10])), de.color, de.material)
	end
end

-- ===== El piso =====
local CENIZA = M.Ground
local LOOK: Terreno.Look = {
	bajo = rgb(122, 116, 140), alto = rgb(164, 158, 178), material = CENIZA,
	suelos = {
		k = { color = rgb(255, 236, 226), material = M.CrackedLava }, -- la costra caliente de la orilla
		h = { color = rgb(196, 184, 168), material = CENIZA }, -- hueso molido
		r = { color = rgb(158, 92, 78), material = CENIZA }, -- tierra roja
		v = { color = rgb(112, 92, 134), material = CENIZA }, -- veneno
		l = { color = rgb(150, 138, 146), material = M.Limestone }, -- losas viejas
		c = { color = rgb(160, 144, 146), material = M.Slate }, -- la calzada
		F = { color = rgb(160, 136, 134), material = M.Slate }, -- el patio de un fortín
	},
}
local function piso()
	Terreno.piso(Relieve.Roja, LOOK)
	Obra.mosaico(Terreno.hondo(Relieve.Roja, { color = rgb(66, 46, 50), material = M.Rock }, "Lava", "Lava", { color = CALOR, material = M.Neon }), "Lava")
end

-- ===== Para cruzar la lava =====
local function puentes()
	for _, p in Relieve.Roja.Puentes do
		if p.ancho < 6 then -- la espada que cayó de plano sobre el río
			local cf = CFrame.new(p.x, 0, p.z) * CFrame.Angles(0, math.rad(p.giro), 0)
			traje("EspadaPuente", cf, UNO, nil, function()
				gigante("EspadaPuente", cf)
			end)
			continue
		end
		local cf = Terreno.puente(p, { color = rgb(160, 144, 146), material = M.Slate })
		for _, k in { -1, 1 } do
			local lado = cf * CFrame.new(k * (p.ancho + 1.7), 0, 0) * CFrame.Angles(0, -k * math.pi / 2, 0) -- su frente, hacia la lava
			traje("PuenteNegro", lado, UNO, nil, function()
				gigante("PuenteNegro", lado)
			end)
			for _, s in { -1, 1 } do
				local llama = Obra.vacio("Llama", UNO, lado * CFrame.new(s * p.medio, 7.6, 0))
				Obra.luz(llama, FUEGO, 26, 1.4)
				Obra.fuego(llama, FUEGO, 4.5)
			end
		end
	end
	local COSTRAS: { [string]: Vector3 } = { CostraA = V(5, 1.6, 4.2), CostraB = V(7.4, 1.6, 6.4) }
	for _, c in Relieve.Roja.Costras do -- su cara de arriba queda a ras de la orilla
		local tam = COSTRAS[c.que] * V(c.talla, 1, c.talla)
		local cf = CFrame.new(c.x, Relieve.AGUA, c.z) * CFrame.Angles(0, math.rad(c.giro), 0)
		traje(c.que, cf, V(c.talla, 1, c.talla), nil, function()
			pieza("Costra", tam, cf * CFrame.new(0, 0.85 - tam.Y / 2, 0), rgb(82, 58, 62), M.Rock)
		end)
	end
end

local GRADAS = { { 48, 0, -12 }, { 40, 2, -8 }, { 32, 4, -4 }, { 32, 6, 0 } } -- ancho, desde qué altura y desde dónde
-- El trono se sube caminando: sus gradas son piso y no pared, así que van con las lomas.
local function trono(cf: CFrame, mapa: Folder, lomas: Folder)
	Obra.en(lomas)
	for _, g in GRADAS do
		local fondo = 12 - g[3]
		pieza("Grada", V(g[1], 2, fondo), cf * CFrame.new(0, g[2] + 1, g[3] + fondo / 2), NEGRA, M.Limestone).Transparency = 1
	end
	Obra.en(mapa)
	traje("TronoGigante", cf, UNO, nil, function()
		for _, g in GRADAS do -- lo que se ve si no llega su modelo
			local fondo = 12 - g[3]
			adorno(pieza("Grada", V(g[1], 1.98, fondo), cf * CFrame.new(0, g[2] + 1, g[3] + fondo / 2), NEGRA, M.Limestone))
		end
		gigante("TronoGigante", cf)
	end)
end
local function gigantes(mapa: Folder, lomas: Folder)
	for _, g in Datos.Gigantes :: { { any } } do
		local cf = CFrame.new(g[2], 0, g[3]) * CFrame.Angles(0, math.rad(g[4]), 0)
		if g[1] == "TronoGigante" then
			trono(cf, mapa, lomas)
			continue
		end
		traje(g[1], cf, UNO, nil, function()
			gigante(g[1], cf)
		end)
		if g[1] == "PuertaRoja" then -- sus cuatro braseros; la luz, del lado por donde se entra
			for _, k in { -1, 1 } do
				Obra.luz(Obra.vacio("Resplandor", UNO, cf * CFrame.new(k * 16.7, 9.5, -5)), FUEGO, 34, 2)
				for _, z in { -4.2, 4.2 } do
					Obra.fuego(Obra.vacio("Llama", UNO, cf * CFrame.new(k * 16.75, 6.3, z)), FUEGO, 3.4)
				end
			end
		elseif g[1] == "CaraVolcan" then
			local cae = adorno(pieza("LavaCae", V(9, 10.8, 0.4), cf * CFrame.new(0, 4.5, -11.4), CALOR, M.Neon))
			cae.CastShadow = false
			Obra.mosaico(cae, "LavaCae")
			Obra.nube(Obra.vacio("Salpica", V(9, 0.4, 3), cf * CFrame.new(0, Relieve.AGUA + 0.4, -12)), { dibujo = "FxCuadritos", color = CALOR, color2 = rgb(255, 96, 30), tamano = 1, tamano2 = 0.3, vida = 0.8, rapidez = 13, porSegundo = 16, brilla = 1, cae = -34, abre = 40 })
			Obra.luz(Obra.vacio("Resplandor", UNO, cf * CFrame.new(0, 8, -17)), FUEGO, 46, 2.4)
		end
	end
end

-- ===== Los fortines ===== : y = 0 es el piso del patio; por fuera la muralla baja hasta el terreno.
local MURALLA: { [string]: (cf: CFrame) -> () } = {
	FuerteTorre = function(cf)
		pieza("Fuerte", V(11.6, 25.2, 11.6), cf * CFrame.new(0, 8.4, 0), NEGRA, M.Limestone)
	end,
	FuerteMuro = function(cf)
		pieza("Fuerte", V(14, 16.4, 3.2), cf * CFrame.new(0, 4, 0), NEGRA, M.Limestone)
	end,
	FuerteRoto = function(cf) -- por en medio se brinca
		for _, k in { -1, 1 } do
			pieza("Fuerte", V(4, 12, 3.6), cf * CFrame.new(k * 5, 1.8, 0), NEGRA, M.Limestone)
		end
		pieza("Fuerte", V(6, 6, 3.6), cf * CFrame.new(0, -1.2, 0), NEGRA, M.Limestone)
	end,
	FuertePuerta = function(cf)
		for _, k in { -1, 1 } do
			pieza("Fuerte", V(5, 21, 5.6), cf * CFrame.new(k * 7.5, 6.3, 0), NEGRA, M.Limestone)
		end
		pieza("Fuerte", V(10, 5, 4), cf * CFrame.new(0, 14.5, 0), NEGRA, M.Limestone)
		pieza("Fuerte", V(10, 4.2, 5.6), cf * CFrame.new(0, -2.1, 0), NEGRA, M.Limestone)
	end,
}
local function fortines()
	local patio = Datos.Alturas.F * Relieve.ESCALON + Terreno.PISO + 0.1 -- un pelito arriba, que el umbral no parpadee con el patio
	for _, m in Datos.Muros :: { { any } } do
		local cf = CFrame.new(m[2], patio, m[3]) * CFrame.Angles(0, math.rad(m[4]), 0)
		traje(m[1], cf, UNO, nil, function()
			MURALLA[m[1]](cf)
		end)
		if m[1] == "FuertePuerta" then -- cada fortín, su color
			for _, k in { -1, 1 } do
				local cuelga = cf * CFrame.new(k * 7.5, 13.6, -3.1)
				traje(if m[2] < 0 then "PendonRojo" else "PendonAzul", cuelga, UNO, nil, function()
					adorno(pieza("Pendon", V(4, 9, 0.3), cuelga * CFrame.new(0, -4.5, 0), if m[2] < 0 then rgb(150, 34, 38) else rgb(48, 58, 120), M.Fabric))
				end)
				local fuera = cf * V(k * 12, 0, -5.4) -- un brasero a cada lado: la muralla da al norte y sin él la entrada queda en sombra
				Obra.brasero(CFrame.new(fuera.X, Relieve.piso(fuera.X, fuera.Z), fuera.Z), FUEGO)
			end
		elseif m[1] == "FuerteTorre" then
			local llama = Obra.vacio("Llama", UNO, cf * CFrame.new(0, 24, 0))
			Obra.luz(llama, FUEGO, 40, 2)
			Obra.fuego(llama, FUEGO, 7)
		end
	end
end

-- ===== Flechas, árboles y peñas ===== : dónde chocan. Lo que falta aquí no choca (lo pone client/Roja).
local CHOCAN: { [string]: Terreno.Choca } = {
	FlechaA = { nombre = "Flecha", astas = { { V(0, -0.5, 0), V(3.78, 26.7, 2.81), 1.5 } }, color = MADERA, material = M.Wood },
	FlechaB = { nombre = "Flecha", astas = { { V(0, -0.5, 0), V(-1.2, 13.7, 0), 1.5 }, { V(-0.7, 12.7, 0), V(5.39, 1.25, -0.8), 1.5 } }, color = MADERA, material = M.Wood },
	ArbolBrasa = { nombre = "Tronco", bloque = V(3.4, 12.5, 2.6), en = V(0.55, 6, 0), color = NEGRA, material = M.Wood },
	BasaltoA = { nombre = "Roca", bloque = V(9, 7.6, 8.6), color = NEGRA, material = M.Rock },
	BasaltoB = { nombre = "Roca", bloque = V(6, 5.4, 6.2), en = V(0.38, 2.5, 0), color = NEGRA, material = M.Rock },
	BasaltoC = { nombre = "Roca", bloque = V(12.6, 11, 9.6), en = V(0.15, 5.3, 0.5), color = NEGRA, material = M.Rock },
	Fumarola = { nombre = "Roca", bloque = V(4, 1.7, 4), color = VINO, material = M.Rock },
	Restos = { nombre = "Restos", bloque = V(5, 2.3, 3.4), color = MADERA, material = M.Wood }, -- se le pasa por encima sin brincar
}

-- `lomas`: la carpeta del piso. `mapa`: a donde van las demás piezas (son pared para los golpes).
function Roja.construir(mapa: Folder, lomas: Folder)
	Obra.en(lomas)
	piso()
	Obra.en(mapa)
	puentes()
	gigantes(mapa, lomas)
	fortines()
	for _, cosas in { Relieve.Roja.Arboles, Relieve.Roja.Rocas, Relieve.Roja.Matas } do
		Terreno.sembrar(cosas, CHOCAN)
	end
	for _, p in Relieve.Roja.Cauce do -- el resplandor de la lava en sus orillas
		Obra.luz(Obra.vacio("Resplandor", UNO, CFrame.new(p[1], 3, p[2])), FUEGO, 34, 1.5)
	end
end

return Roja
