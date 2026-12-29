--!strict
-- Lo que se ve del refugio y no choca: de qué es el suelo en cada rincón, su pasto, las guirnaldas de la avenida, los animales y el mapa de
-- la plaza. Los bloques los levanta el servidor (EscenarioRefugio); dónde va cada cosa lo dice Compartido/Aldea. Lo usa Paisaje, que le
-- presta sus manos: `poner` una pieza, `planta` (algo de pasto, que se puede quitar si el aparato va lento) y dejar algo para `luego`.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Afueras = require(Compartido:WaitForChild("Afueras"))
local Aldea = require(Compartido:WaitForChild("Aldea"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Despeje = require(script.Parent:WaitForChild("Despeje"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Practicas = require(script.Parent:WaitForChild("Practicas"))
local Terreno = require(script.Parent:WaitForChild("Terreno"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Vecindario = {}
local V = Vector3.new
local UNO = Vector3.one
type Planta = (cual: string, x: number, z: number, tam: number) -> ()

local LADO = Aldea.Lado
local X0, Z0, NX, NZ = Aldea.Plano.x0, Aldea.Plano.z0, #Aldea.Plano.filas[1], #Aldea.Plano.filas
local ALTO, ALTO_FUERA = 0.05, 0.01 -- la cara de arriba de cada tramo: sobre la losa, y afuera sobre el pasto
local carpeta: Instance = workspace

local function lugar(x: number, z: number, giro: number): CFrame
	return CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
end
-- De qué es el cuadro k, i (desde 0).
local function cuadro(k: number, i: number, plano: Aldea.Plano?): string?
	local p = plano or Aldea.Plano
	return Aldea.letra(p.x0 + (k + 0.5) * LADO, p.z0 + (i + 0.5) * LADO, p)
end

-- ===== El suelo =====
-- Encima de la losa del servidor, tapetes de pasto, tierra, arena y calzada. No chocan: se camina a la misma altura en todos.
local SUELOS: { [string]: { color: Color3, material: Enum.Material } } = {
	p = { color = Color3.fromRGB(120, 140, 80), material = Enum.Material.Grass }, -- el mismo de afuera
	c = { color = Color3.fromRGB(205, 182, 135), material = Enum.Material.Cobblestone },
	t = { color = Color3.fromRGB(150, 116, 82), material = Enum.Material.Ground },
	a = { color = Color3.fromRGB(226, 196, 140), material = Enum.Material.Ground },
}
local SUELOS_FUERA: { [string]: { color: Color3, material: Enum.Material } } = {
	t = SUELOS.t,
	s = { color = Color3.fromRGB(112, 78, 54), material = Enum.Material.Ground },
	q = { color = Color3.fromRGB(98, 76, 68), material = Enum.Material.Ground },
}
local SURCO = Color3.fromRGB(142, 102, 70)
local function tapete(x0: number, z0: number, x1: number, z1: number, alto: number, color: Color3, material: Enum.Material)
	local p = Instance.new("Part")
	p.Name = "Tapete"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Color, p.Material = color, material
	p.Size = V(x1 - x0, 0.3, z1 - z0)
	p.CFrame = CFrame.new((x0 + x1) / 2, alto - 0.15, (z0 + z1) / 2)
	p.Parent = carpeta
end
function Vecindario.suelo(donde: Instance)
	carpeta = donde
	for letra, s in SUELOS do
		for _, c in Aldea.cajas(letra) do
			tapete(c[1], c[2], c[3], c[4], ALTO, s.color, s.material)
		end
	end
	for letra, s in SUELOS_FUERA do
		for _, c in Aldea.cajas(letra, Afueras.Plano) do
			tapete(c[1], c[2], c[3], c[4], ALTO_FUERA, s.color, s.material)
		end
	end
	for _, c in Afueras.Campos do -- la tierra amontonada donde va cada renglón de plantas
		for z = c.z0 + c.surco / 2, c.z1 - 1, c.surco do
			tapete(c.x0 + 1, z - 0.8, c.x1 - 1, z + 0.8, 0.22, SURCO, Enum.Material.Ground)
		end
	end
end

-- Donde la losa se acaba y empieza el pasto, piedras sueltas rompen la línea.
local RUMBOS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local function orillas(poner: Terreno.Poner, luego: Terreno.Luego)
	for d, r in RUMBOS do
		local dx, dz = r[1], r[2]
		local porX = dx ~= 0
		for linea = 0, (if porX then NX else NZ) - 1 do
			local desde: number? = nil
			for q = 0, if porX then NZ else NX do
				local k, i = if porX then linea else q, if porX then q else linea
				local es = cuadro(k, i) == "." and cuadro(k + dx, i + dz) == "p"
				if es and not desde then
					desde = q
				elseif not es and desde then
					local de, queda = desde * LADO, (q - desde) * LADO
					desde = nil
					local n = linea + de // LADO + d
					while queda > 0 do
						local ancho = math.min(8, queda)
						local borde, medio = (linea + (if dx + dz > 0 then 1 else 0)) * LADO, de + ancho / 2
						local cf = CFrame.lookAlong(V(X0 + (if porX then borde else medio), 0, Z0 + (if porX then medio else borde)), V(dx, 0, dz))
						local ladeo = CFrame.new(0, -0.28 - n % 3 * 0.02, -1.9) -- la espalda, recta, contra la losa
						luego(function()
							poner("OrillaLosa", cf * ladeo, V(ancho / 8 * (if n % 2 == 0 then 1 else 0.98), 1, 1), nil, nil, true)
						end, cf.X, cf.Z)
						de, queda, n = de + ancho, queda - ancho, n + 1
					end
				end
			end
		end
	end
end

-- ===== Pasto y flores ===== : en manchones, con flores de un solo color en cada uno; y trébol a la orilla de caminos y calzadas.
local PASTOS = { "PastoA", "PastoB", "PastoC" }
local function pasto(planta: Planta, luego: Terreno.Luego, plano: Aldea.Plano, cuanto: number)
	local azar = Random.new(1207)
	for i = 0, #plano.filas - 1 do
		for k = 0, #plano.filas[1] - 1 do
			if cuadro(k, i, plano) ~= "p" then
				continue
			end
			local x, z = plano.x0 + (k + azar:NextNumber(0.15, 0.85)) * LADO, plano.z0 + (i + azar:NextNumber(0.15, 0.85)) * LADO
			local denso = math.clamp(math.noise(x / 26, z / 26, 5.3) + 0.55, 0.1, 1)
			local s = math.noise(x / 28, z / 28, 8.7)
			local flor = if s > 0.24 then "FlorA" elseif s < -0.26 then "FlorC" elseif math.abs(s) < 0.045 then "FlorB" else nil
			local junto = false -- ¿pega con un camino?
			for _, r in RUMBOS do
				local otra = cuadro(k + r[1], i + r[2], plano)
				junto = junto or otra == "t" or otra == "c"
			end
			local toca, suerte, tam = azar:NextNumber() < denso * cuanto, azar:NextNumber(), azar:NextNumber(0.75, 1.15)
			local cual = PASTOS[azar:NextInteger(1, 3)]
			if toca then
				cual = if junto and suerte < 0.45 then "Trebol" elseif flor and suerte < 0.6 then flor elseif suerte > 0.965 then "MataA" else cual
				luego(function()
					planta(cual, x, z, tam)
				end, x, z)
			end
		end
	end
end
-- Lo sembrado: en sus surcos, a pasos parejos.
local function siembra(kit: string, planta: Planta, luego: Terreno.Luego)
	local azar = Random.new(77)
	for _, c in Afueras.Campos do
		if (c.que == "Junco") == (kit == "Selva") then
			local paso = c.paso * (if UserInputService.TouchEnabled then 1.4 else 1)
			for z = c.z0 + c.surco / 2, c.z1 - 1, c.surco do
				for x = c.x0 + 2.4, c.x1 - 2, paso do
					local dx, dz, tam = azar:NextNumber(-0.4, 0.4), azar:NextNumber(-0.25, 0.25), azar:NextNumber(0.85, 1.15)
					luego(function()
						planta(c.que, x + dx, z + dz, tam)
					end, x, z)
				end
			end
		end
	end
end
-- Las plantas grandes que hacen de rincón. Cuál, dónde y de qué tamaño.
local MATAS = {
	{ "Platanera", -73.5, -56, 0.9 }, { "Platanera", -39.5, -35.6, 0.7 }, { "Bambu", -64, -62, 0.85 }, { "Bambu", -46.6, -61, 0.7 },
	{ "MataFlor", -34, -52, 0.9 }, { "MataFlor", -86, 57.5, 0.9 }, { "MataFlor", -63.4, 34.6, 0.8 }, { "MataFlor", 69, 17.6, 0.9 }, { "MataFlor", 21.5, 61, 0.9 },
	{ "HongoMedio", -83, 63, 0.7 }, { "MataB", 84, 10, 0.8 }, { "MataB", -34, 22, 0.6 }, { "MataB", 24, 74, 0.7 }, { "Helecho", -87, -34, 0.9 },
	{ "MataB", -31, -76, 0.8 }, { "MataB", 74, -74, 0.7 }, { "Helecho", 41, -75, 0.9 }, { "MataB", 86, 26, 0.7 }, { "Helecho", 71, 56, 0.8 },
	-- afuera
	{ "MataFlor", 152, -44, 1 }, { "MataFlor", 100, 72, 0.9 }, { "MataFlor", -106, -24, 0.9 }, { "MataFlor", -104, 28, 0.9 }, { "Bambu", -192, -66, 1 },
	{ "Bambu", 194, 38, 0.95 }, { "HojaGigante", -120, -42, 0.9 }, { "HojaGigante", -176, 56, 1 }, { "HojaGigante", 150, 92, 0.9 },
	{ "MataB", -142, -56, 1 }, { "MataB", -166, 36, 1 }, { "MataB", -144, 74, 0.9 }, { "Helecho", -136, 60, 1 }, { "MataB", 186, -46, 1 },
	{ "MataB", 160, 80, 0.9 }, { "Helecho", 124, -58, 1 }, { "MataB", 134, 92, 0.9 }, { "Helecho", -168, -44, 1 }, { "MataB", 104, 82, 0.8 },
} :: { { any } }
local DE_PLANTAS: { [string]: boolean } = { MataB = true, Helecho = true } -- las demás vienen en el juego Selva
local function matas(kit: string, poner: Terreno.Poner, luego: Terreno.Luego)
	for i, m in MATAS do
		if (DE_PLANTAS[m[1]] == true) == (kit == "Plantas") then
			luego(function()
				Despeje.hojas(m[1], poner(m[1], lugar(m[2], m[3], i * 77), UNO * m[4]))
			end, m[2], m[3])
		end
	end
end

-- ===== Lo que está vivo =====
-- La cabeza de cada animal mira despacio a un lado y al otro; las guacamayas giran de un brinco; la cría da saltitos.
type Vivo = { partes: { BasePart }, bases: { CFrame }, cf: CFrame, fase: number, mueve: (t: number, x: Vivo) -> CFrame, giro: number, meta: number, cuando: number }
local vivos: { Vivo } = {}
local function vive(partes: { BasePart }, cf: CFrame, mueve: (t: number, x: Vivo) -> CFrame)
	local bases = {}
	for i, p in partes do
		bases[i] = cf:ToObjectSpace(p.CFrame)
	end
	table.insert(vivos, { partes = partes, bases = bases, cf = cf, fase = #vivos * 7.3, mueve = mueve, giro = 0, meta = 0, cuando = 0 })
end
local function curiosa(t: number, x: Vivo): CFrame
	return CFrame.Angles(math.noise(t * 0.17, x.fase + 40) * 0.4, math.noise(t * 0.13, x.fase) * 1.5, 0)
end
local azar = Random.new()
local function brinca(t: number, x: Vivo): CFrame
	if t > x.cuando then
		x.cuando = t + azar:NextNumber(3, 9)
		x.giro, x.meta = x.meta, azar:NextNumber(-0.9, 0.9)
	end
	local va = math.clamp(1 - (x.cuando - t - 2.6), 0, 1) -- el giro, en el último tramo de la espera
	return CFrame.new(0, math.sin(va * math.pi) * 0.35, 0) * CFrame.Angles(0, x.giro + (x.meta - x.giro) * va, 0)
end
local function corre(t: number, x: Vivo): CFrame -- la cría: anda en redondo un rato y otro se queda quieta
	local vuelta = (t * 0.11 + x.fase) % 1
	local anda = math.clamp((0.62 - vuelta) * 40, 0, 1) -- más de la mitad del tiempo, corriendo
	local a = math.min(vuelta, 0.62) / 0.62 * 2 * math.pi
	return CFrame.new(math.cos(a) * 2.6 - 2.6, math.abs(math.sin(t * 9)) * 0.3 * anda, math.sin(a) * 2.6) * CFrame.Angles(0, -a, 0)
end
local CABEZAS = { Capibara = { "CapibaraCabeza", V(0, 2.6, -1.25) }, Llama = { "LlamaCabeza", V(0, 6, -1.75) } } :: { [string]: { any } }
local CRIAS = { { -49.5, -29.4, -100 } }
local GUACAMAYAS = { { -18.5, 12, 23, -170 }, { 13.2, 14, -27, 160 }, { -13, 14, 66, 30 } } -- x, alto, z, giro
local function animales(poner: Terreno.Poner, luego: Terreno.Luego)
	for _, a in Aldea.Animales do
		local c = CABEZAS[a.que]
		luego(function()
			local cf = lugar(a.x, a.z, a.giro) * CFrame.new(c[2] * a.talla)
			vive(poner(c[1], cf, UNO * a.talla, nil, nil, true), cf, curiosa)
		end, a.x, a.z)
	end
	for _, c in CRIAS do
		luego(function()
			local cf = lugar(c[1], c[2], c[3])
			vive(poner("CapibaraBebe", cf, UNO), cf, corre)
		end, c[1], c[2])
	end
	for _, g in GUACAMAYAS do
		luego(function()
			local cf = lugar(g[1], g[3], g[4]) + V(0, g[2], 0)
			vive(poner("Guacamaya", cf, UNO * 0.8, nil, nil, true), cf, brinca)
		end, g[1], g[3])
	end
end
local function mover()
	local c = Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not r or not r:IsA("BasePart") then
		return
	end
	local t = os.clock()
	for _, x in vivos do
		local d = x.cf.Position - r.Position
		if d.X * d.X + d.Z * d.Z < 6400 then -- más lejos no se nota
			local cf = x.cf * x.mueve(t, x)
			for i, p in x.partes do
				p.CFrame = cf * x.bases[i]
			end
		end
	end
end

-- ===== El mapa de la plaza ===== : el mismo del menú, pintado en el pergamino del tablero.
local function mapa()
	local id = Imagenes.de("MapaMundo")
	if not id then
		return
	end
	local t = Aldea.TableroMapa
	local p = Instance.new("Part")
	p.Name = "Mapa"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size = 1, V(7.2, 9.36, 0.05)
	p.CFrame = lugar(t.x, t.z, t.giro) * CFrame.new(-0.06, 7.31, -0.42)
	local g = Instance.new("SurfaceGui")
	g.Name = "Cuadro"
	g.Face = Enum.NormalId.Front
	g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	g.LightInfluence, g.MaxDistance = 1, 140
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.BorderSizePixel = 1, 0
	i.Size = UDim2.fromScale(1, 1)
	i.Image, i.ResampleMode = id, Enum.ResamplerMode.Pixelated
	i.ImageRectSize = Vector2.new(480, 624)
	i.Parent = g
	g.Parent = p
	p.Parent = carpeta
end

-- ===== Agua que se oye ===== : la fuente y el estanque, sólo de cerca.
local function agua()
	for _, f in { { 48, 3, 46, 0.16, 1.25 }, { -56, 1, -46, 0.07, 0.8 } } do
		local a = Instance.new("Attachment")
		a.Position = V(f[1], f[2], f[3])
		a.Parent = workspace.Terrain
		local s = Instance.new("Sound")
		s.Name = "Agua"
		s.SoundId, s.Looped, s.Volume, s.PlaybackSpeed = Dibujo.ruido("vado"), true, f[4], f[5]
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance, s.RollOffMaxDistance = 7, 46
		s.Parent = a
		s:Play()
	end
end

-- Pone lo que sale de ese juego de piezas.
function Vecindario.vestir(kit: string, poner: Terreno.Poner, planta: Planta, luego: Terreno.Luego, ocultar: (BasePart) -> ())
	if kit == "Plantas" then
		local toca = UserInputService.TouchEnabled
		matas(kit, poner, luego)
		pasto(planta, luego, Aldea.Plano, if toca then 0.45 else 0.85)
		pasto(planta, luego, Afueras.Plano, if toca then 0.14 else 0.36)
		siembra(kit, planta, luego)
	elseif kit == "Selva" then
		matas(kit, poner, luego)
		siembra(kit, planta, luego)
	elseif kit == "Aldea" then
		for _, z in { -27, -45, -63, 66 } do
			luego(function()
				poner("Guirnalda", CFrame.new(0, 0, z), UNO, nil, nil, true)
			end, 0, z)
		end
		animales(poner, luego)
		Practicas.vestir(poner, luego, ocultar)
		orillas(poner, luego)
		luego(mapa, Aldea.TableroMapa.x, Aldea.TableroMapa.z)
	end
end
function Vecindario.iniciar()
	agua()
	Practicas.iniciar(carpeta)
	RunService.Heartbeat:Connect(Gasto.de("adornos", mover))
end

return Vecindario
