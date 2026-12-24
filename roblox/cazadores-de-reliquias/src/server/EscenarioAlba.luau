--!strict
-- Escenario de Alba, la Espada Viviente: la cima de una torre rota, por encima de las nubes, al amanecer. En medio, el hueco de
-- donde se arrancó; alrededor, hincadas como en un cementerio, las espadas de quienes lo intentaron. Queda lejísimos de todo: sólo
-- se llega despertándola en su piedra (Escondidas). Medidas del propio escenario: +Z es la puerta, -Z el fondo, donde sale el sol.
local Obra = require(script.Parent.Obra)
local pieza, adorno, vacio = Obra.pieza, Obra.adorno, Obra.vacio
local rgb, M, rad, V = Color3.fromRGB, Enum.Material, math.rad, Vector3.new
local LOSAS = { rgb(228, 208, 186), rgb(214, 190, 170), rgb(238, 220, 196) } -- piedra clara, en tres tonos
local PIEDRA, HONDA, HIERRO = rgb(186, 164, 156), rgb(70, 56, 82), rgb(134, 100, 88)
local ORO, ROSA, NARANJA = rgb(255, 196, 96), rgb(255, 143, 163), rgb(255, 194, 122)

local Escenario = {}
export type Guarida = { pedestal: BasePart, salida: BasePart, llegada: CFrame }

local MEDIO = 66 -- del centro a la orilla
local LOSA = MEDIO / 4
local base, azar = CFrame.new(), Random.new(31)

local function C(x: number, y: number, z: number, giro: number?): CFrame
	return base * CFrame.new(x, y, z) * CFrame.Angles(0, rad(giro or 0), 0)
end
local function raya(tam: Vector3, x: number, z: number, giro: number, color: Color3, material: Enum.Material, y: number)
	local p = adorno(pieza("Raya", tam, C(x, y, z, giro), color, material))
	p.CastShadow = false
end

-- ===== Piso ===== : losas grandes con la junta oscura entre una y otra.
local function piso()
	pieza("Cimiento", V(MEDIO * 2, 8, MEDIO * 2), C(0, -4.06, 0), HONDA, M.Slate)
	for i = 0, 7 do
		for k = 0, 7 do
			local tono = if (i + k) % 2 == 0 then 1 else (if azar:NextNumber() < 0.5 then 2 else 3)
			local falta = azar:NextNumber(0.3, 0.55)
			pieza("Losa", V(LOSA - falta, 0.5, LOSA - falta), C((i - 3.5) * LOSA, -0.25, (k - 3.5) * LOSA), LOSAS[tono], M.Limestone)
		end
	end
	-- el sol cuadrado de oro que rodea el pedestal, y los rayos que salen de él
	for i = 0, 3 do
		raya(V(37, 0.2, 1.1), math.sin(rad(i * 90)) * 18, math.cos(rad(i * 90)) * 18, i * 90, ORO, M.Metal, -0.04)
		raya(V(27, 0.2, 0.7), math.sin(rad(i * 90 + 45)) * 13.2, math.cos(rad(i * 90 + 45)) * 13.2, i * 90 + 45, ORO, M.Metal, 0)
		raya(V(1.1, 0.2, 24), math.sin(rad(i * 90)) * 33, math.cos(rad(i * 90)) * 33, i * 90, ORO, M.Metal, -0.04)
	end
end

-- El hueco de donde se arrancó: tierra oscura, grietas encendidas y, al centro, lo que quedó del pedestal.
local function pedestal(): BasePart
	raya(V(13, 0.2, 13), 0, 0, 0, HONDA, M.Slate, 0.04)
	raya(V(11, 0.2, 11), 0, 0, 45, HONDA, M.Slate, 0.08)
	for i = 0, 7 do
		local a, largo = i * 45 + azar:NextNumber(-12, 12), azar:NextNumber(8, 15)
		raya(V(0.7, 0.2, largo), math.sin(rad(a)) * (5 + largo / 2), math.cos(rad(a)) * (5 + largo / 2), a, ROSA, M.Neon, 0.12)
	end
	for i = 0, 5 do -- pedazos que saltaron
		local a = i * 60 + azar:NextNumber(-20, 20)
		local r, s = azar:NextNumber(9, 12), azar:NextNumber(0.35, 0.6)
		local cf = C(math.sin(rad(a)) * r, 0, math.cos(rad(a)) * r, a * 3)
		Obra.traje("Escombro", cf, V(s, s, s), nil, function()
			adorno(pieza("Escombro", V(4, 1.6, 3.4) * (s * 2), cf * CFrame.new(0, 0.6, 0), PIEDRA, M.Rock))
		end)
	end
	local p = pieza("PedestalAlba", V(5, 1, 5), C(0, 0.5, 0), PIEDRA, M.Limestone)
	Obra.luz(p, ROSA, 26, 1.2)
	return p
end

-- ===== La orilla ===== : muros rotos y cuatro pilares con la cadena que la sujetaba. Del lado del sol no hay casi nada que tape.
local function murito(que: string, x: number, z: number, giro: number)
	local cf = C(x, 0, z, giro)
	local tam = if que == "MuroA" then V(18, 12, 4) elseif que == "MuroB" then V(18, 6.5, 4) else V(6, 5.2, 4)
	Obra.traje(que, cf, Vector3.one, nil, function()
		pieza("Muro", tam, cf * CFrame.new(0, tam.Y / 2, 0), PIEDRA, M.Cobblestone)
	end)
end
local function orilla()
	local fila = MEDIO - 2.6
	for _, m in {
		{ "MuroA", -47, 1 }, { "MuroB", -27, 1 }, { "MuroB", 27, 1 }, { "MuroA", 47, 1 }, -- junto a la puerta
		{ "MuroC", -44, -1 }, { "MuroC", -22, -1 }, { "MuroC", 25, -1 }, { "MuroC", 47, -1 }, -- del lado del sol
	} :: { { any } } do
		murito(m[1], m[2], fila * m[3], if m[3] == 1 then 180 else 0)
	end
	for _, lado in { -1, 1 } do
		for _, m in { { "MuroB", -38 }, { "MuroC", -16 }, { "MuroC", 8 }, { "MuroA", 34 } } :: { { any } } do
			murito(m[1], lado * fila, m[2], lado * 90)
		end
		for _, z in { -1, 1 } do
			local alto = if z == 1 then 26 else 13
			local cf = C(lado * (MEDIO - 7), 0, z * (MEDIO - 7), 45 * lado * z)
			Obra.traje("Pilar", cf, V(1.15, alto, 0), ROSA, function()
				pieza("Pilar", V(9, 3, 9), cf * CFrame.new(0, 1.5, 0), PIEDRA, M.Limestone)
				Obra.cilindro("Pilar", 7, alto - 2, cf * CFrame.new(0, 3 + (alto - 2) / 2, 0), PIEDRA, M.Limestone)
			end)
			-- la cadena cuelga del pilar y se arrastra hacia el centro: ahí se rompió
			local arriba, abajo = cf * V(0, alto * 0.7, 0), C(lado * 34, 0.7, z * 34).Position
			Obra.cadena(arriba, abajo, 6)
		end
	end
	for _, l in { { V(MEDIO * 2 + 6, 70, 3), 0, MEDIO + 1 }, { V(MEDIO * 2 + 6, 70, 3), 0, -MEDIO - 1 }, { V(3, 70, MEDIO * 2 + 6), MEDIO + 1, 0 }, { V(3, 70, MEDIO * 2 + 6), -MEDIO - 1, 0 } } :: { { any } } do
		local p = vacio("Limite", l[1], C(l[2], 35, l[3])) -- nadie se cae
		p.CanCollide, p.CanQuery = true, true
	end
end

-- ===== El cementerio de espadas ===== : las grandes tapan; las chicas son adorno y se atraviesan.
local function espadas()
	for _, e in { { -36, 30, 2.5 }, { 38, 24, 2.3 }, { -42, -20, 2.4 }, { 34, -34, 2.6 }, { -14, -46, 2.2 }, { 12, 44, 2.1 } } do
		local k = e[3]
		local cf = C(e[1], 0, e[2], azar:NextNumber(0, 360)) * CFrame.Angles(rad(azar:NextNumber(-9, 9)), 0, rad(azar:NextNumber(-9, 9)))
		Obra.traje(if azar:NextNumber() < 0.6 then "ArmaA" else "ArmaB", cf, V(k, k, k), nil, function()
			pieza("EspadaVencida", V(1, 6.2, 0.4) * k, cf * CFrame.new(0, 3.1 * k, 0), HIERRO, M.CorrodedMetal)
		end)
	end
	for i = 1, 22 do
		local a, r = i * 137.5, 46 + i % 5 * 3.2
		local x, z = math.sin(rad(a)) * r, math.cos(rad(a)) * r
		if math.abs(x) < 13 and z > 0 then
			continue -- el paso de la puerta queda libre
		end
		local k = azar:NextNumber(0.9, 1.35)
		local cf = C(x, 0, z, azar:NextNumber(0, 360)) * CFrame.Angles(rad(azar:NextNumber(-16, 16)), 0, rad(azar:NextNumber(-16, 16)))
		Obra.traje(if i % 3 == 0 then "ArmaB" else "ArmaA", cf, V(k, k, k), nil, function()
			adorno(pieza("EspadaVencida", V(1, 6.2, 0.4) * k, cf * CFrame.new(0, 3.1 * k, 0), HIERRO, M.CorrodedMetal))
		end)
	end
end

-- ===== La puerta de regreso =====
local function puerta(): BasePart
	local cf = C(0, 0, MEDIO - 5)
	Obra.traje("Arco", cf, V(0.8, 0.85, 0.9), ROSA, function()
		for _, lado in { -1, 1 } do
			pieza("Pilar", V(6, 22, 7), cf * CFrame.new(lado * 11.4, 11, 0), PIEDRA, M.Limestone)
		end
		pieza("Dintel", V(30, 5, 8), cf * CFrame.new(0, 24.5, 0), PIEDRA, M.Limestone)
	end)
	local luz = adorno(pieza("Umbral", V(16.6, 21, 0.4), cf * CFrame.new(0, 10.5, 0), NARANJA, M.Neon))
	luz.Transparency = 0.45
	luz.CastShadow = false
	Obra.luz(luz, NARANJA, 30, 1.4)
	return vacio("SalidaAlba", V(14, 8, 3), cf * CFrame.new(0, 4, -3))
end

-- ===== Lo de afuera ===== : el cuerpo de la torre, que se pierde en las nubes, y otras cimas a lo lejos.
local function lejos()
	for i = 0, 3 do
		for _, k in { -1, 1 } do
			local pie = C(0, 0, 0, i * 90) * CFrame.new(k * 33, -78, MEDIO + 2) * CFrame.Angles(0, math.pi, 0)
			Obra.traje("Muralla", pie, V(66, 72, 16), nil, function()
				adorno(pieza("Torre", V(66, 70, 16), pie * CFrame.new(0, 35, 8), HONDA, M.Rock))
			end)
		end
	end
	for _, d in { { -150, -52, -130, 1.1 }, { 170, -30, -60, 0.8 }, { -210, 10, 40, 0.9 }, { 120, -60, 190, 1.3 }, { -90, -70, 230, 1 } } do
		local cf = C(d[1], d[2], d[3], d[1])
		Obra.traje(if d[4] > 0.95 then "IslaA" else "IslaB", cf, V(d[4], d[4], d[4]), nil, function()
			adorno(pieza("Isla", V(44, 30, 40) * d[4], cf * CFrame.new(0, 15, 0), HONDA, M.Rock))
		end)
	end
	local aire = vacio("Motas", V(MEDIO * 2, 1, MEDIO * 2), C(0, 2, 0))
	Obra.nube(aire, { color = NARANJA, color2 = ROSA, tamano = 0.5, tamano2 = 0.3, vida = 7, rapidez = 2.4, porSegundo = 9, clara = 0.1, brilla = 1, abre = 40, dibujo = "Luciernaga" })
end

function Escenario.construir(cf: CFrame): Guarida
	base = cf
	piso()
	local centro = pedestal()
	orilla()
	espadas()
	local salida = puerta()
	lejos()
	-- se llega con el sol a la espalda (y lugar para la cámara): ella queda iluminada de frente, contra el lado de noche
	local llegada = C(0, 4, 26 - MEDIO, 180)
	salida:SetAttribute("Llegada", llegada.Position) -- aquí no se llega caminando: desde este punto se revisan sus caminos (pruebas/nube/rutas)
	return { pedestal = centro, salida = salida, llegada = llegada }
end

return Escenario
