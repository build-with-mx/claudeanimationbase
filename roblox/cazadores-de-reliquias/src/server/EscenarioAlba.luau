--!strict
-- Escenario de Alba, la Espada Viviente: la cima de una torre, por encima de las nubes, al amanecer. Toda la cima es un reloj de sol y ella era
-- su aguja; alrededor, hincadas como en un cementerio, las armas de quienes lo intentaron. Queda lejísimos de todo: sólo se llega despertándola
-- en su piedra (Escondidas). Medidas del propio escenario: +Z es la puerta (las XII), -Z el fondo, donde sale el sol (las VI).
-- Aquí van los bloques que chocan y lo que se ve mientras llegan las piezas (modelos/alborada.py); lo que sólo es adorno lo arma el cliente (Salas).
local Obra = require(script.Parent.Obra)
local pieza, adorno, vacio = Obra.pieza, Obra.adorno, Obra.vacio
local rgb, M, rad, V, UNO = Color3.fromRGB, Enum.Material, math.rad, Vector3.new, Vector3.one
local LOSAS = { rgb(228, 208, 186), rgb(214, 190, 170), rgb(238, 220, 196) } -- piedra clara, en tres tonos
local PIEDRA, HONDA, HIERRO = rgb(186, 164, 156), rgb(70, 56, 82), rgb(134, 100, 88)
local ORO, ROSA, NARANJA = rgb(255, 196, 96), rgb(255, 143, 163), rgb(255, 194, 122)

local Escenario = {}
export type Guarida = { pedestal: BasePart, salida: BasePart, llegada: CFrame }

local MEDIO = 66 -- del centro a la orilla
local LOSA = MEDIO / 2
local base, azar = CFrame.new(), Random.new(31)

local function C(x: number, y: number, z: number, giro: number?): CFrame
	return base * CFrame.new(x, y, z) * CFrame.Angles(0, rad(giro or 0), 0)
end

-- ===== Piso ===== : el reloj. Todo lo que brilla del rosa de su ojo (las grietas, los caballeros, las espadas) se pone dorado cuando ella se enfurece.
local function piso()
	pieza("Cimiento", V(MEDIO * 2 - 1, 8, MEDIO * 2 - 1), C(0, -4.34, 0), HONDA, M.Slate)
	Obra.traje("CimaAlba", base, UNO, nil, function()
		for i = 0, 3 do
			for k = 0, 3 do
				pieza("Losa", V(LOSA, 0.6, LOSA), C((i - 1.5) * LOSA, -0.3, (k - 1.5) * LOSA), LOSAS[(i + k) % 2 + (if (i * 3 + k) % 4 == 0 then 2 else 1)], M.Limestone)
			end
		end
		local grietas = adorno(pieza("Grietas", V(0.7, 0.2, 24), C(0, 0.04, 0, 30), ROSA, M.Neon))
		grietas.CastShadow = false
		Obra.furia(grietas, "JefeAlba", ORO)
	end)
	Obra.traje("CieloAlba", base, UNO, nil, function() -- las nubes y los pedazos de torre que flotan alrededor
		adorno(pieza("Nube", V(60, 8, 34), C(-112, -14, 40), rgb(250, 223, 217), M.SmoothPlastic))
	end)
end

-- El hueco de donde se arrancó: lo que quedó del pedestal y los pedazos que saltaron.
local function pedestal(): BasePart
	for i = 0, 5 do
		local a = i * 60 + azar:NextNumber(-20, 20)
		local r, s = azar:NextNumber(9, 12), azar:NextNumber(0.6, 0.9)
		local cf = C(math.sin(rad(a)) * r, 0, math.cos(rad(a)) * r, a * 3)
		Obra.traje(if i % 2 == 0 then "CascoteAlbaA" else "CascoteAlbaB", cf, UNO * s, nil, function()
			adorno(pieza("Escombro", V(3.6, 2, 2.4) * s, cf * CFrame.new(0, 0.8 * s, 0), PIEDRA, M.Limestone))
		end)
	end
	local centro: BasePart
	Obra.traje("ZocaloAlba", C(0, 0, 0), UNO, nil, function()
		centro = pieza("PedestalAlba", V(5, 1, 5), C(0, 0.5, 0), PIEDRA, M.Limestone)
	end)
	Obra.furia(centro, "JefeAlba", ORO)
	Obra.luz(centro, ROSA, 26, 1.2)
	return centro
end

-- ===== La orilla ===== : la columnata, los caballeros de piedra y cuatro columnas con la cadena que la sujetaba. Del lado del sol no hay casi
-- nada que tape. Todas las piezas miran al centro.
local MIDE: { [string]: Vector3 } = { MuroAlbaA = V(18, 13, 4.5), MuroAlbaB = V(18, 6.5, 4), CaballeroAlbaA = V(6.6, 9.5, 6.4), CaballeroAlbaB = V(6.6, 8.5, 6.4) }
local function orilla()
	local fila = MEDIO - 2.6
	local function murito(que: string, x: number, z: number, giro: number)
		local cf, tam = C(x, 0, z, giro), MIDE[que]
		Obra.traje(que, cf, UNO, nil, function()
			Obra.furia(pieza("Muro", tam, cf * CFrame.new(0, tam.Y / 2, 0), PIEDRA, M.Limestone), "JefeAlba", ORO) -- los ojos de los caballeros
		end)
	end
	for _, m in {
		{ "MuroAlbaA", -47, 1 }, { "MuroAlbaB", -27, 1 }, { "MuroAlbaB", 27, 1 }, { "MuroAlbaA", 47, 1 }, -- junto a la puerta
		{ "CaballeroAlbaA", -44, -1 }, { "CaballeroAlbaB", -22, -1 }, { "CaballeroAlbaA", 25, -1 }, { "CaballeroAlbaB", 47, -1 }, -- del lado del sol
	} :: { { any } } do
		murito(m[1], m[2], fila * m[3], if m[3] == 1 then 0 else 180)
	end
	for _, lado in { -1, 1 } do
		for _, m in { { "MuroAlbaB", -38 }, { if lado < 0 then "CaballeroAlbaA" else "CaballeroAlbaB", -16 }, { if lado < 0 then "CaballeroAlbaB" else "CaballeroAlbaA", 8 }, { "MuroAlbaA", 34 } } :: { { any } } do
			murito(m[1], lado * fila, m[2], lado * 90)
		end
		for _, z in { -1, 1 } do
			-- la cadena cuelga de la columna y se arrastra hacia el centro: ahí se rompió
			local alto = if z == 1 then 26 else 12
			local cf = C(lado * (MEDIO - 7), 0, z * (MEDIO - 7), math.deg(math.atan2(lado, z)))
			Obra.traje(if z == 1 then "ColumnaAlba" else "ColumnaRotaAlba", cf, UNO, nil, function()
				pieza("Pilar", V(9, 3, 9), cf * CFrame.new(0, 1.5, 0), PIEDRA, M.Limestone)
				Obra.cilindro("Pilar", 7, alto - 2, cf * CFrame.new(0, 3 + (alto - 2) / 2, 0), PIEDRA, M.Limestone)
			end)
		end
	end
	for _, l in { { V(MEDIO * 2 + 6, 70, 3), 0, MEDIO + 1 }, { V(MEDIO * 2 + 6, 70, 3), 0, -MEDIO - 1 }, { V(3, 70, MEDIO * 2 + 6), MEDIO + 1, 0 }, { V(3, 70, MEDIO * 2 + 6), -MEDIO - 1, 0 } } :: { { any } } do
		local p = vacio("Limite", l[1], C(l[2], 35, l[3])) -- nadie se cae
		p.CanCollide, p.CanQuery = true, true
	end
end

-- ===== El cementerio ===== : las espadas gigantes tapan; las ofrendas chicas son adorno y se atraviesan. Ninguna está derecha.
-- { pieza, x, z, hacia dónde mira, cuánto se ladea, medidas del bloque que choca }
local ESPADONES: { { any } } = {
	{ "EspadonAlbaA", -36, 30, -40, 12, V(3.6, 15, 1.2) }, { "EspadonAlbaC", 38, 24, 60, -20, V(3.8, 14, 1.2) }, { "EspadonAlbaB", -42, -20, -110, 6, V(5, 9, 1.2) },
	{ "EspadonAlbaE", 34, -34, 150, 10, V(5.4, 13, 1.2) }, { "EspadonAlbaD", -14, -46, 190, -14, V(3.6, 14, 1.2) }, { "EspadonAlbaA", 12, 44, 20, 12, V(3.6, 15, 1.2) },
}
local function cementerio()
	for _, e in ESPADONES do
		local cf, tam = C(e[2], 0, e[3], e[4]), e[6]
		Obra.traje(e[1], cf, UNO, nil, function()
			local p = pieza("EspadaVencida", tam, cf * CFrame.Angles(0, 0, rad(e[5])) * CFrame.new(0, tam.Y / 2, 0), HIERRO, M.CorrodedMetal)
			Obra.furia(p, "JefeAlba", ORO)
		end)
	end
	for i = 1, 22 do
		local a, r = i * 137.5, 46 + i % 5 * 3.2
		local x, z = math.sin(rad(a)) * r, math.cos(rad(a)) * r
		if math.abs(x) < 13 then
			continue -- el paso de la puerta queda libre, y también por donde se llega (ahí va la cámara)
		end
		local k = azar:NextNumber(0.9, 1.15)
		local cf = C(x, 0, z, math.deg(math.atan2(x, z)) + azar:NextNumber(-25, 25)) -- miran al centro
		Obra.traje(({ "OfrendaAlbaA", "OfrendaAlbaB", "OfrendaAlbaC" })[i % 3 + 1], cf, UNO * k, nil, function()
			adorno(pieza("Ofrenda", V(1, 5, 0.4) * k, cf * CFrame.Angles(0, 0, rad(14)) * CFrame.new(0, 2.5 * k, 0), HIERRO, M.CorrodedMetal))
		end)
	end
end

-- ===== La puerta de regreso =====
local function puerta(): BasePart
	local cf = C(0, 0, MEDIO - 5)
	Obra.traje("PuertaAlba", cf, UNO, nil, function()
		for _, lado in { -1, 1 } do
			pieza("Pilar", V(6, 22, 7), cf * CFrame.new(lado * 11.6, 11, 0), PIEDRA, M.Limestone)
		end
		Obra.furia(pieza("Dintel", V(30, 5, 7), cf * CFrame.new(0, 24.5, 0), PIEDRA, M.Limestone), "JefeAlba", ORO) -- donde está su ojo
	end)
	local luz = adorno(pieza("Umbral", V(16.6, 21, 0.4), cf * CFrame.new(0, 10.5, 0), NARANJA, M.Neon))
	luz.Transparency = 0.45
	luz.CastShadow = false
	Obra.muro(luz) -- llegas de espaldas a ella: con la cámara atrás, su brillo lavaba toda la pantalla
	Obra.luz(luz, NARANJA, 30, 1.4)
	return vacio("SalidaAlba", V(14, 8, 3), cf * CFrame.new(0, 4, -3))
end

function Escenario.construir(cf: CFrame): Guarida
	base = cf
	piso()
	local centro = pedestal()
	orilla()
	cementerio()
	local salida = puerta()
	local aire = vacio("Motas", V(MEDIO * 2, 1, MEDIO * 2), C(0, 2, 0))
	Obra.nube(aire, { color = NARANJA, color2 = ROSA, tamano = 0.5, tamano2 = 0.3, vida = 7, rapidez = 2.4, porSegundo = 9, clara = 0.1, brilla = 1, abre = 40, dibujo = "Luciernaga" })
	-- se llega con el sol a la espalda (y lugar para la cámara): ella queda iluminada de frente, contra el lado de noche
	local llegada = C(0, 4, 26 - MEDIO, 180)
	salida:SetAttribute("Llegada", llegada.Position) -- aquí no se llega caminando: desde este punto se revisan sus caminos (pruebas/nube/rutas)
	return { pedestal = centro, salida = salida, llegada = llegada }
end

return Escenario
