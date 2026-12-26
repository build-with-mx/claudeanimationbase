--!strict
-- Las salas de los jefes armadas con sus piezas de pixel art. Cada traje cubre de una vez una pared, un piso o un techo
-- enteros: así el servidor no manda una marca por cada pieza. Los bloques que chocan los pone él (EscenarioTumba, EscenarioGuerra). Lo usa Paisaje.
local RunService = game:GetService("RunService")
local Terreno = require(script.Parent:WaitForChild("Terreno"))

local Salas = {}
local V = Vector3.new
local UNO = Vector3.one
export type Traje = { con: string, hacer: (cf: CFrame, mas: Vector3, luz: Color3?, suerte: Random, suyas: { BasePart }) -> () }
type Pon = (nombre: string, lugar: CFrame, escala: Vector3?, sombra: boolean?) -> ()
type Flota = { p: BasePart, en: CFrame, fase: number, sube: number, gira: number }

-- Los muros miran hacia su -Z: a cuántos grados queda cada pared vista desde adentro.
local FONDO, FRENTE = 180, 0
local function en(x: number, y: number, z: number, giro: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(giro), 0)
end
local function deCabeza(x: number, y: number, z: number): CFrame -- lo que se pinta en un techo
	return CFrame.new(x, y, z) * CFrame.Angles(math.pi, 0, 0)
end

-- ===== La tumba del Faraón =====
-- Las paredes largas, de la entrada al altar: { centro, ancho, pintura de la izquierda, pintura de la derecha, qué va delante }. Los dioses miran
-- al altar.
local PARED: { { any } } = {
	{ 75.75, 6.5, "EsquinaT", "EsquinaT" },
	{ 64, 17, "MuroAnubis", "MuroHorus" },
	{ 47, 17, "MuroBarca", "MuroBarca", "PuertaRey" },
	{ 30, 17, "MuroNicho", "MuroNicho", "AtaudT" },
	{ 13, 17, "MuroAlas", "MuroAlas", "PuertaSol" },
	{ -4, 17, "MuroRey", "MuroIsis" },
	{ -21.25, 17.5, "MuroBarca", "MuroBarca", "PuertaRey" },
	{ -39, 18, "MuroNicho", "MuroNicho", "AtaudT" },
	{ -57, 18, "MuroAlas", "MuroAlas", "PuertaSol" }, -- la de la izquierda está hueca: tiene que verse igual que las demás
	{ -72, 12, "MuroAngosto", "MuroAngosto" },
}
local ANCHO: { [string]: number } = { MuroAngosto = 12, EsquinaT = 6.5 } -- los demás miden 17
local PISO = 157 / 6 -- largo de cada losa

function Salas.trajes(poner: Terreno.Poner): { [string]: Traje }
	local trajes: { [string]: Traje } = {}
	-- `armar` recibe con qué poner cada pieza (sin sombra, si no se pide) y lo que mandó el servidor. Lo que brilla queda apuntado: cambia con su jefe.
	local function traje(que: string, con: string, armar: (pon: Pon, mas: Vector3) -> ())
		trajes[que] = { con = con, hacer = function(cf: CFrame, mas: Vector3, _: Color3?, _: Random, suyas: { BasePart })
			armar(function(nombre, lugar, escala, sombra)
				for _, p in poner(nombre, cf * lugar, escala or UNO, nil, nil, not sombra) do
					if p.Material == Enum.Material.Neon then
						table.insert(suyas, p)
					end
				end
			end, mas)
		end }
	end

	traje("PisoTumba", "LosasT", function(pon)
		for lado = -1, 1, 2 do
			for k = 0, 1 do
				for i = 0, 5 do
					local cual = (i * 3 + k + (lado + 1)) % 4
					pon(if cual % 2 == 0 then "LosasT" else "LosasTB", en(lado * (20.875 + k * 24.75), -0.12, -78 + (i + 0.5) * PISO, if cual > 1 then 180 else 0), V(1.03125, 1, PISO / 24))
				end
			end
		end
		for i = 0, 2 do
			pon("CaminoT", en(0, -0.06, -53.5 + i * 15, 0))
		end
		for i = 0, 5 do
			pon("CaminoT", en(0, -0.06, 16 + (i + 0.5) * 94 / 6, 0), V(1, 1, 94 / 90))
		end
		pon("PisoT", en(0, 0, 0, 0))
	end)
	traje("SelloTumba", "SelloT", function(pon)
		for i = -2, 2 do
			pon("SelloT", en(i * 23.05, -0.03, -61, 0), V(1.002, 1, 1))
		end
	end)
	-- mas: de qué lado (-1: izquierda, 1: derecha)
	traje("ParedTumba", "MuroAnubis", function(pon, mas)
		local lado = mas.X
		local giro = lado * 90
		for i, m in PARED do
			local cual = m[if lado < 0 then 3 else 4]
			pon(cual, en(lado * 58, 0, m[1], giro), V(m[2] / (ANCHO[cual] or 17), 1, 1))
			pon("FrisoT", en(lado * 58, 30.4, m[1], giro), V(m[2] / 17, 1, 1))
			if m[5] then
				pon(m[5], en(lado * 57.6, 0, m[1], giro), nil, true)
			end
			if i > 1 then
				pon("PilastraT", en(lado * 58, 0, m[1] + m[2] / 2, giro))
			end
		end
		for i = 0, 1 do -- sobre el altar la pared es más alta
			pon("FrisoT", en(lado * 58, 44.2, -52.65 - i * 16.9, giro))
		end
	end)
	traje("FrenteTumba", "MuroAnubis", function(pon)
		for lado = -1, 1, 2 do
			pon("MuroAngosto", en(lado * 18, 0, 79, FRENTE))
			pon("FrisoT", en(lado * 18, 30.4, 79, FRENTE), V(12 / 17, 1, 1))
			pon("FrisoT", en(lado * 6, 30.4, 79, FRENTE), V(12 / 17, 1, 1))
			pon("FrisoT", en(lado * 6, 19, 79, FRENTE), V(12 / 17, 0.83, 1))
			for i, cual in if lado < 0 then { "MuroIsis", "MuroHorus" } else { "MuroRey", "MuroAnubis" } do
				local x = lado * (15.5 + i * 17)
				pon(cual, en(x, 0, 79, FRENTE))
				pon("FrisoT", en(x, 30.4, 79, FRENTE))
				pon("PilastraT", en(x - lado * 8.5, 0, 79, FRENTE))
			end
		end
		pon("SolChico", en(0, 25.6, 77.7, FRENTE), nil, true)
	end)
	traje("AltarTumba", "CajaFaraon", function(pon)
		for lado = -1, 1, 2 do
			for i, cual in if lado < 0 then { "MuroAnubis", "MuroRey", "MuroAlas" } else { "MuroHorus", "MuroIsis", "MuroAlas" } do
				local x = lado * (i * 17 - 1.5)
				pon(cual, en(x, 0, -78, FONDO))
				pon("FrisoT", en(x, 30.4, -78, FONDO))
				pon("FrisoT", en(x, 44.2, -78, FONDO))
				if i > 1 then
					pon("PilastraT", en(x - lado * 8.5, 0, -78, FONDO))
				end
			end
		end
		pon("FrisoT", en(0, 30.4, -78, FONDO), V(14 / 17, 1, 1))
		pon("FrisoT", en(0, 44.2, -78, FONDO), V(14 / 17, 1, 1))
		pon("SolAlado", en(0, 46.5, -76.7, FONDO), nil, true)
		pon("GradasT", en(0, 0, -78, FONDO), nil, true)
		pon("CajaFaraon", en(0.6, 4, -77.9, FONDO), nil, true)
		pon("TapaFaraon", CFrame.new(-3.4, 4, -72.4) * CFrame.Angles(0, math.rad(180 - 14), 0) * CFrame.Angles(0, 0, math.rad(-5)), nil, true)
	end)
	traje("CieloTumba", "CieloT", function(pon)
		for i = 0, 4 do
			local z = -42.2 + (i + 0.5) * 24.24
			pon("CieloT", deCabeza(-44, 43.8, z), V(1.12, 1, 0.9696))
			pon("CieloT", deCabeza(20.5, 43.8, z), V(1, 1, 0.9696))
			pon("CieloT", deCabeza(45.5, 43.8, z), V(1, 1, 0.9696))
		end
		for i = 0, 3 do
			pon("CieloT", deCabeza(-43.5 + i * 29, 57.7, -61.1), V(1.16, 1, 1.352))
		end
	end)
	-- mas: de qué lado está, y si es del rey (1) o de Anubis (0). Su estatua mira al centro; su brasero, a la entrada.
	traje("PilarTumba", "BasaT", function(pon, mas)
		pon("BasaT", CFrame.identity, nil, true)
		pon(if mas.Y > 0 then "PilarRey" else "PilarAnubis", en(0, 0, 0, mas.X * 90), nil, true)
	end)
	traje("PasilloTumba", "PasilloT", function(pon)
		pon("PasilloT", en(-12, 0, 93.6, -90))
		pon("PasilloTB", en(12, 0, 93.6, 90))
		pon("CieloT", deCabeza(0, 19.95, 93.6), V(0.96, 1, 0.92))
	end)
	-- El cuarto escondido: los mismos dioses, y al fondo el sol de Ra.
	traje("CamaraTumba", "SolChico", function(pon)
		pon("SolChico", en(-72, 12, -80.9, FONDO), V(0.8, 0.8, 1))
	end)

	-- ===== La fortaleza del Señor de la Guerra ===== (lo que es de una sola pieza lo pone Paisaje; aquí, lo que se arma con varias)
	traje("PisoGuerra", "SueloF", function(pon)
		pon("SueloF", CFrame.new(0, -0.38, 0))
		pon("EmblemaF", en(0, -0.05, 0, 180)) -- se lee derecho al entrar
	end)
	-- mas: diámetro y alto. Su +Z mira al centro.
	traje("TorreGuerra", "TorreF", function(pon, mas)
		local s, arriba, y = mas.X / 20, mas.Y + 5, -1
		while arriba - y > 66 * 1.12 do
			pon("TorreFTramo", en(0, y, 0, 180), V(s, 1, s), true)
			y += 24
		end
		pon("TorreF", en(0, y, 0, 180), V(s, (arriba - y) / 66, s), true)
	end)
	-- mas: ancho, alto y qué número de muralla es
	traje("MurallaGuerra", "MurallaF", function(pon, mas)
		local n = math.max(1, math.round(mas.X / 20))
		for i = 1, n do
			pon(if (i + mas.Z) % 4 == 2 then "MurallaFB" else "MurallaF", en((i - (n + 1) / 2) * mas.X / n, -1, 0, 180), V(mas.X / n / 20, (mas.Y + 2) / 48, 1), true)
		end
	end)

	-- ===== La cima de Alba ===== (la columnata, los caballeros, las espadas y la puerta son de una sola pieza; aquí, el piso, la torre y el cielo)
	traje("CimaAlba", "SueloAlba", function(pon)
		pon("SueloAlba", en(0, -0.2, 0, 0))
		for lado = 0, 3 do -- el cuerpo de la torre, que se pierde en las nubes
			for i = -1.5, 1.5 do
				pon("TorreAlba", CFrame.Angles(0, math.rad(lado * 90), 0) * en(i * 33, -0.3, 66.4, 180))
			end
		end
		pon("AlaAlbaA", en(46, 0, -76, FONDO), nil, true) -- entre las dos alas sale el sol
		pon("AlaAlbaB", en(-46, 0, -76, FONDO), nil, true)
		local azar = Random.new(12)
		for _ = 1, 44 do -- pasto y flores en las esquinas, donde se levantaron las losas
			local a = math.rad(azar:NextInteger(0, 3) * 90 + 45 + azar:NextNumber(-24, 24))
			local r = azar:NextNumber(57, 80)
			local x, z = math.sin(a) * r, math.cos(a) * r
			if math.max(math.abs(x), math.abs(z)) < 64 and math.max(math.abs(math.abs(x) - 59), math.abs(math.abs(z) - 59)) > 6 then -- ni en la columna ni en el aire
				pon(if azar:NextNumber() < 0.6 then "MataAlbaA" else "MataAlbaB", en(x, 0, z, azar:NextInteger(0, 3) * 90), UNO * azar:NextNumber(0.9, 1.35))
			end
		end
	end)
	-- Lo que flota alrededor: pedazos de la torre que suben y bajan, y nubes que le dan la vuelta muy despacio.
	trajes.CieloAlba = { con = "NubeAlbaA", hacer = function(cf: CFrame, _: Vector3, _: Color3?, _: Random, _: { BasePart })
		local flotan: { Flota } = {}
		local function cuelga(nombre: string, donde: CFrame, escala: number, sube: number, gira: number)
			for _, p in poner(nombre, cf * donde, UNO * escala, nil, nil, true) do
				table.insert(flotan, { p = p, en = cf:ToObjectSpace(p.CFrame), fase = #flotan * 1.7, sube = sube, gira = gira })
			end
		end
		for i, d in { { -150, -20, -130, 1.6 }, { 170, -10, -60, 1.3 }, { -190, 20, 40, 1.4 }, { 120, -30, 190, 1.9 }, { -90, -34, 210, 1.7 } } do
			cuelga(if i % 2 == 1 then "TrozoAlbaA" else "TrozoAlbaB", en(d[1], d[2], d[3], d[1]), d[4], 3, 0)
		end
		local azar = Random.new(7)
		for i = 0, 17 do
			local a, r = math.rad(i * 20 + azar:NextNumber(-6, 6)), azar:NextNumber(102, 150)
			cuelga(({ "NubeAlbaA", "NubeAlbaB", "NubeAlbaC" })[i % 3 + 1], en(math.sin(a) * r, azar:NextNumber(-17, -9), math.cos(a) * r, math.deg(a)), azar:NextNumber(0.9, 1.5), 1, 0.004)
		end
		local toca = 0
		RunService.Heartbeat:Connect(function()
			local t = os.clock()
			if t < toca or #flotan == 0 or not flotan[1].p:IsDescendantOf(workspace) then
				return -- sólo se mueven mientras alguien está ahí
			end
			toca = t + 1 / 20
			for _, x in flotan do
				x.p.CFrame = cf * CFrame.Angles(0, t * x.gira % (2 * math.pi), 0) * x.en + V(0, math.sin(t * 0.4 + x.fase) * x.sube, 0)
			end
		end)
	end }
	return trajes
end

return Salas
