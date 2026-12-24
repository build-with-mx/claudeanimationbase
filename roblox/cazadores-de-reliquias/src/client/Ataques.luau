--!strict
-- Cómo se ve cada uno de los 56 ataques, los golpes con las armas de los poderes, las explosiones, los proyectiles y los remates del Rework II.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Materiales = require(Compartido:WaitForChild("Materiales"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))

local azar, parte, animar, desvanecer, luego = Dibujo.azar, Dibujo.parte, Dibujo.animar, Dibujo.desvanecer, Dibujo.luego
local particulas, destello, onda, aro, mediaLuna = Dibujo.particulas, Dibujo.destello, Dibujo.onda, Dibujo.aro, Dibujo.mediaLuna
local rayo, escombros, picos, estela, astillas = Dibujo.rayo, Dibujo.escombros, Dibujo.picos, Dibujo.estela, Dibujo.astillas
local grietas, sello, estallido, anillo, arco = Dibujo.grietas, Dibujo.sello, Dibujo.estallido, Dibujo.anillo, Dibujo.arco
local trazo, estrella, sonido, sacudir, ancla, viga = Dibujo.trazo, Dibujo.estrella, Dibujo.sonido, Dibujo.sacudir, Dibujo.ancla, Dibujo.viga
local HUMO, LLAMA, OSCURO = Dibujo.HUMO, Dibujo.LLAMA, Dibujo.OSCURO
local BLOQUE, BOLA, CILINDRO = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local NEON, PIEDRA, LISO, TELA = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.SmoothPlastic, Enum.Material.Fabric
local BLANCO, NEGRO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local VENDA = Color3.fromRGB(206, 190, 150)
local ARRIBA = Vector3.new(0, 1, 0)
local DE_PIE = CFrame.Angles(0, 0, math.rad(90)) -- pone un cilindro vertical

local Ataques = {}

-- Aviso en el suelo de dónde va a caer algo.
function Ataques.aviso(pos: Vector3, radio: number, t: number, color: Color3?)
	local c = color or Color3.fromRGB(255, 50, 40)
	local cf = CFrame.new(pos.X, 0.42, pos.Z) * DE_PIE
	local fondo = parte(CILINDRO, Vector3.new(0.15, radio * 2, radio * 2), cf, c, NEON, 0.75)
	local crece = parte(CILINDRO, Vector3.new(0.2, 1, 1), cf, c, NEON, 0.5)
	animar(crece, t, { Size = Vector3.new(0.2, radio * 2, radio * 2) }, Enum.EasingStyle.Linear)
	Debris:AddItem(fondo, t)
	Debris:AddItem(crece, t)
end
function Ataques.avisoLinea(pos: Vector3, dir: Vector3, largo: number, ancho: number, t: number)
	local suelo = Vector3.new(pos.X, 0.42, pos.Z)
	local cf = CFrame.lookAt(suelo + dir * largo / 2, suelo + dir * largo)
	local p = parte(BLOQUE, Vector3.new(ancho, 0.15, largo), cf, Color3.fromRGB(255, 50, 40), NEON, 0.8)
	animar(p, t, { Transparency = 0.45 })
	Debris:AddItem(p, t)
end
local aviso = Ataques.aviso

-- Plumas de luz que caen despacio.
local function plumas(pos: Vector3, cuantas: number, radio: number, color: Color3)
	for _ = 1, cuantas do
		local p0 = pos + Vector3.new(azar:NextNumber(-radio, radio), azar:NextNumber(-1, 3), azar:NextNumber(-radio, radio))
		local giro = CFrame.Angles(azar:NextNumber(0, 6), azar:NextNumber(0, 6), azar:NextNumber(0, 6))
		local p = parte(BLOQUE, Vector3.new(0.45, 0.06, 1.5), CFrame.new(p0) * giro, color, NEON, 0.1)
		desvanecer(p, azar:NextNumber(0.7, 1.2), { CFrame = CFrame.new(p0 + Vector3.new(azar:NextNumber(-2, 2), -2.6, azar:NextNumber(-2, 2))) * giro * CFrame.Angles(1.4, 2, 1) })
	end
end
-- Plano perpendicular a una dirección: para aros que rodean una flecha o un rayo.
local function atravesado(p: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(90), 0, 0)
end
-- Esfera negra de borde brillante: se recorta contra cualquier fondo.
local function esferaNegra(cf: CFrame, tam: number, borde: Color3): Part
	local p = parte(BOLA, Vector3.one * tam, cf, NEGRO, LISO)
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor = NEGRO
	h.FillTransparency = 0
	h.OutlineColor = borde
	h.OutlineTransparency = 0
	h.Parent = p
	return p
end
-- Sol con rayos (Alba y Arco). `base` = plano del disco.
local function sol(base: CFrame, radio: number, color: Color3, color2: Color3, t: number, rayos: number)
	anillo(base, radio * 0.35, radio * 0.62, 1, color, t)
	anillo(base, radio * 0.2, radio * 0.5, 0.45, BLANCO, t)
	local centro = ancla(base)
	Debris:AddItem(centro, t + 0.1)
	for i = 1, rayos do
		local dir = (base * CFrame.Angles(0, i / rayos * math.pi * 2, 0)).LookVector
		local largo = radio * (if i % 2 == 0 then 0.8 else 1.15)
		local a, b = ancla(CFrame.new(base.Position + dir * radio * 0.45)), ancla(CFrame.new(base.Position + dir * radio * 0.6))
		animar(b, t * 0.5, { Position = base.Position + dir * largo })
		animar(viga(a, b, 0, 0, radio * 0.11, 0, color2, color), t, { Width0 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(a, t + 0.05)
		Debris:AddItem(b, t + 0.05)
	end
end

-- Lanza de luz que cae del cielo y se queda clavada un momento: asta, punta brillante y la raya que deja al bajar.
local function lanzaCae(fin: Vector3, alto: number, ladeo: Vector3, largo: number, c1: Color3, c2: Color3, t: number, leve: boolean)
	local desde = fin + Vector3.new(ladeo.X, alto, ladeo.Z)
	local giro = CFrame.lookAt(desde, fin).Rotation
	local clavada = fin - giro.LookVector * largo * 0.36
	local g = largo / 13
	local asta = parte(BLOQUE, Vector3.new(0.5 * g, 0.5 * g, largo), giro + desde, c2)
	local punta = parte(BLOQUE, Vector3.new(1.3 * g, 0.4 * g, largo * 0.3), giro + desde + giro.LookVector * largo * 0.36, BLANCO)
	animar(asta, t, { CFrame = giro + clavada }, Enum.EasingStyle.Linear)
	animar(punta, t, { CFrame = giro + clavada + giro.LookVector * largo * 0.36 }, Enum.EasingStyle.Linear)
	task.delay(t, function()
		trazo({ desde, desde:Lerp(fin, 0.5), fin }, 1.3 * g, c2, c1, 0, 0.3, nil, function(f)
			return f
		end)
		anillo(CFrame.new(fin + ARRIBA * 0.5), 0.4, 4.4 * g, 0.7 * g, c1, 0.35)
		if not leve then
			astillas(fin + ARRIBA, c1, c2, 4, 5 * g, 0.28, true)
			sonido("chasquido", fin, 1.4, 0.6)
		end
		luego(0.3, asta, 0.3)
		luego(0.3, punta, 0.3)
	end)
end

-- ===== Explosión según el elemento =====
function Ataques.explosion(familia: string?, pos: Vector3, radio: number, grande: boolean)
	local f = if familia then Habilidades.Familias[familia] else nil
	local c1 = if f then f.color else BLANCO
	local c2 = if f then f.color2 else BLANCO
	destello(pos, c1, radio * 3 + 8, 0.35)
	particulas(pos, c1, c2, if grande then 34 else 12, radio * 4, if grande then 1.6 else 0.8, 0.7)
	if grande and Dibujo.cupo(10) < 4 then -- ya hay demasiado en pantalla: sólo la bola y el aro
		desvanecer(parte(BOLA, Vector3.one * 2, CFrame.new(pos), c1, NEON, 0.3), 0.35, { Size = Vector3.one * radio * 2 })
		anillo(CFrame.new(pos.X, 0.6, pos.Z), 1.5, radio * 1.1, 1.4, c2, 0.4)
		return
	end
	if not grande then
		desvanecer(parte(BOLA, Vector3.one, CFrame.new(pos), c1, NEON, 0.2), 0.2, { Size = Vector3.one * radio * 1.2 })
		estrella(pos, radio * 1.7, c1, 0.22, 4, azar:NextNumber(0, 90))
		return
	end
	onda(pos, c1, radio * 1.15, 0.45)
	estallido(pos, radio, c1, c2)
	desvanecer(parte(BOLA, Vector3.one * 2, CFrame.new(pos), BLANCO, NEON, 0), 0.24, { Size = Vector3.one * radio * 1.4 })
	desvanecer(parte(BOLA, Vector3.one * 2, CFrame.new(pos), c1, NEON, 0.45), 0.42, { Size = Vector3.one * radio * 2.1 })
	estrella(pos, radio * 1.9, c1, 0.34, 8, azar:NextNumber(0, 45))
	if familia == "Fuego" then
		particulas(pos, Color3.fromRGB(60, 50, 50), c1, 14, radio * 2, radio * 0.45, 1.1, HUMO, -8)
		sonido("explosion", pos, 1.3)
	elseif familia == "Hielo" then
		picos(pos, Vector3.new(1, 0, 0), radio * 0.6, c1, c2)
		sonido("hielo", pos, 1.1)
	elseif familia == "Rayo" then
		for _ = 1, 4 do
			local a = azar:NextNumber() * math.pi * 2
			rayo(pos, pos + Vector3.new(math.cos(a) * radio, 1, math.sin(a) * radio), c1, 0.3, 0.3)
		end
		sonido("choque", pos, 1.7)
		sonido("zumbido", pos, 1.2)
	elseif familia == "Runas" or familia == "Martillo" then
		grietas(pos, radio * 1.1, c1, 7)
		escombros(pos, Color3.fromRGB(72, 70, 80), 10, radio)
		sonido("explosion", pos, 0.85)
		sonido("rocas", pos, 1.1, 0.7)
	elseif familia == "Maldicion" then
		particulas(pos, c1, c2, 20, radio * 2, radio * 0.35, 0.9, LLAMA, -10)
		sonido("rugido", pos, 1.8, 0.4)
	elseif familia == "Guadana" or familia == "Sombra" then
		Dibujo.humareda(pos, Color3.fromRGB(26, 16, 34), 14, radio * 2, radio * 0.4, 1, 5)
		for i = -1, 1, 2 do
			arco(CFrame.new(pos) * CFrame.Angles(0, azar:NextNumber(0, 6), math.rad(i * 50)), radio * 0.9, -90, 90, radio * 0.28, NEGRO, c1, 0.4, if familia == "Guadana" then 0 else 1)
		end
		sonido("retumbo", pos, 1.1)
	elseif familia == "Cosmos" then
		for i, c in { c1, c2, Color3.fromRGB(255, 230, 90) } do
			anillo(CFrame.new(pos) * CFrame.Angles(i * 0.5 - 1, i, 0.3), 1, radio * 1.3, 1.1, c, 0.5)
		end
		sonido("magia", pos, 1.5)
	elseif familia == "Dragon" then
		for i = 0, 2 do
			Dibujo.espiral(pos - ARRIBA * 2, radio * 0.8, radio * 1.3, 0.8, 1.6, c1, c2, 0.12, 0.35, i * 2.1)
		end
		sonido("leon", pos, 0.8)
		sonido("golpazo", pos, 1.1)
	elseif familia == "Alba" or familia == "Arco" then
		sol(CFrame.new(pos), radio * 1.2, c1, c2, 0.45, 12)
		sonido("golpazo", pos, 1.3)
	else
		sonido("choque", pos, 0.6)
	end
	sacudir(0.5, pos)
end
local explosion = Ataques.explosion

function Ataques.grieta(familia: string?, pos: Vector3, dir: Vector3, largo: number, ancho: number)
	local f = if familia then Habilidades.Familias[familia] else nil
	local c1 = if f then f.color else BLANCO
	local c2 = if f then f.color2 else BLANCO
	local suelo = Vector3.new(pos.X, 0.7, pos.Z)
	trazo({ suelo, suelo + dir * largo / 2, suelo + dir * largo }, ancho * 0.8, c1, c2, 0.05, 0.6)
	for i = 1, 5 do -- revienta corriendo hacia afuera
		task.delay((i - 1) * 0.04, function()
			local p = suelo + dir * (largo * i / 5.5)
			if familia == "Maldicion" then -- vendas que salen del suelo
				local cf = CFrame.lookAt(p + ARRIBA * 4, p + ARRIBA * 4 + dir) * CFrame.Angles(0, 0, azar:NextNumber(-0.7, 0.7))
				desvanecer(parte(BLOQUE, Vector3.new(0.9, 9, 0.2), cf, VENDA, TELA), 0.7, { Size = Vector3.new(0.5, 3, 0.2) })
			else
				estallido(p, ancho * 0.55, c1, c2)
			end
			particulas(p + ARRIBA, c1, c2, 7, 14, 2.2, 0.6, LLAMA)
		end)
	end
	sonido("explosion", pos + dir * largo / 2, 1.2, 0.7)
	sacudir(0.5, pos + dir * largo / 2)
end

-- ===== Un efecto propio para cada habilidad =====
export type Datos = {
	pos: Vector3, dir: Vector3, punto: Vector3, largo: number, color: Color3, color2: Color3, radio: number, alcance: number,
	quien: Model?, rework: number, combo: number,
}
-- Dónde está ahora quien ataca (para seguirlo mientras duran los golpes).
local function centroDe(d: Datos): Vector3
	local q = d.quien
	local r = q and q:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r.Position else d.pos
end
local function mirando(d: Datos, inclinado: number): CFrame
	local c = centroDe(d)
	return CFrame.lookAt(c, c + d.dir) * CFrame.Angles(0, 0, math.rad(inclinado))
end
-- Los golpes básicos alternan de lado, igual que la animación.
local function otroLado(d: Datos): number
	return if d.combo % 2 == 1 then 1 else -1
end
-- Alas de luz pegadas a la espalda: vuelan con quien embiste. `alto` = altura de la pluma de arriba.
local function alas(d: Datos, tam: number, alto: number, color: Color3, color2: Color3, t: number)
	local raiz = if d.quien then d.quien:FindFirstChild("HumanoidRootPart") else nil
	if not raiz then
		return
	end
	for _, k in { -1, 1 } do
		for i = 0, 4 do
			local y = alto - i * 1.6
			trazo({
				Vector3.new(k * 0.4, 1, 0.8),
				Vector3.new(k * (2.4 + i * 0.4) * tam, 1 + y * 0.8 * tam, 1.4),
				Vector3.new(k * (6.6 - i * 0.7) * tam, y * tam, 2.4 + i * 0.4),
			}, (1.3 - i * 0.14) * tam, color, color2, 0.05, t, nil, nil, raiz)
		end
	end
end
-- Tajo básico: con rework se cruza con un segundo corte.
local function tajo(d: Datos, radio: number, grosor: number): number
	local lado = otroLado(d)
	task.wait(0.07)
	mediaLuna(mirando(d, 25 * lado), radio, -80 * lado, 80 * lado, d.color, d.color2, grosor, 0.22)
	if d.rework > 0 then
		task.delay(0.07, function()
			mediaLuna(mirando(d, -38 * lado), radio + 1, 70 * lado, -70 * lado, d.color2, d.color, grosor * 0.8, 0.22)
		end)
	end
	Dibujo.polvo(centroDe(d), 3)
	return lado
end

local VFX: { [string]: { (Datos) -> () } } = {
	Espada = {
		function(d)
			tajo(d, 7.6, 2.8)
			particulas(centroDe(d) + d.dir * 6, d.color2, d.color, 6, 14, 0.9, 0.4, LLAMA)
			sonido("tajo", d.pos, 1.15)
		end,
		function(d)
			for i = 0, 1 do
				mediaLuna(mirando(d, if i == 0 then 8 else -10), 11, 0, 340, d.color, d.color2, 3.4, 0.35)
				aro(centroDe(d), d.color2, 13, 0.35, 0.6)
				Dibujo.polvo(centroDe(d), 8)
				sonido("filo", d.pos, 0.85 + i * 0.2)
				task.wait(0.22)
			end
		end,
		function(d)
			estela(d.pos, d.dir, d.largo, d.color2, d.color, 3.2)
			sonido("soplo", d.pos, 1.3)
			task.wait(0.14)
			for i = 1, 5 do -- cortes que aparecen por el camino
				local p = d.pos + d.dir * (d.largo * i / 6)
				mediaLuna(CFrame.lookAt(p, p + d.dir) * CFrame.Angles(0, 0, azar:NextNumber(-1.4, 1.4)), 5, -60, 60, d.color, d.color2, 1.4, 0.22)
			end
			estrella(d.pos + d.dir * d.largo, 5, d.color2, 0.25, 4, 45)
			sonido("filo", d.pos + d.dir * d.largo, 1.3)
		end,
		function(d)
			particulas(d.pos, d.color2, BLANCO, 25, 12, 1, 0.5)
			Dibujo.succion(d.pos + ARRIBA * 3, 9, d.color, d.color2, 10, 0.25)
			task.wait(0.22)
			mediaLuna(mirando(d, 70), 10, -95, 95, d.color, d.color2, 3.6, 0.32)
			sonido("filo", d.pos, 0.7, 1.4)
			sacudir(0.3, d.pos)
		end,
	},
	Lanza = {
		function(d)
			task.wait(0.1)
			local c = centroDe(d)
			local fin = c + d.dir * d.alcance
			trazo({ c + d.dir * 2, c + d.dir * d.alcance * 0.6, fin }, 1.7, d.color, BLANCO, 0.03, 0.2, nil, function(f)
				return if f < 0.99 then 0.4 + f * 0.6 else 0
			end)
			anillo(atravesado(c + d.dir * d.alcance * 0.62, d.dir), 0.5, 2.4 + d.rework, 0.4, d.color2, 0.25)
			estrella(fin, 2.6 + d.rework, d.color, 0.18, 4)
			particulas(c + d.dir * d.alcance * 0.4, d.color2, OSCURO, 5, 7, 2, 0.6, HUMO)
			sonido("filo", d.pos, 1.4)
		end,
		function(d)
			task.wait(0.1)
			mediaLuna(mirando(d, 0), 15, 0, 350, d.color, d.color2, 4, 0.4)
			onda(d.pos, d.color2, 18, 0.5, 0.5)
			particulas(d.pos, Color3.fromRGB(190, 175, 140), BLANCO, 16, 40, 3, 0.8, HUMO)
			sonido("filo", d.pos, 0.75, 1.4)
		end,
		function(d)
			sonido("resorte", d.pos, 1.2)
			particulas(d.pos, d.color2, d.color, 16, 14, 1, 0.5)
			anillo(CFrame.new(d.pos - ARRIBA * 2.2), 1, 8, 1, d.color, 0.35)
			local fin = d.pos + d.dir * d.largo
			trazo({ d.pos, d.pos + d.dir * d.largo * 0.4 + ARRIBA * 11, d.pos + d.dir * d.largo * 0.8 + ARRIBA * 9, fin }, 2, d.color2, d.color, 0.2, 0.3)
			task.wait(0.27)
			for i = -1, 1 do
				desvanecer(parte(BLOQUE, Vector3.new(0.5, 26, 0.5), CFrame.new(fin + d.dir * i * 3 + ARRIBA * 11) * CFrame.Angles(0, 0, i * 0.2), d.color), 0.4)
			end
			onda(fin, d.color, 11, 0.4)
			escombros(fin, Color3.fromRGB(130, 115, 95), 8, 7)
			sonido("golpazo", fin, 1.2)
			sacudir(0.4, fin)
		end,
		function(d)
			aviso(d.punto, d.radio, 0.5, d.color2)
			sello(d.punto, d.radio, d.color2, d.color, 1.9, false)
			local cielo = d.punto + ARRIBA * 23
			for i = 0, 2 do -- la puerta del cielo de donde salen
				anillo(CFrame.new(cielo - ARRIBA * i * 2), 1, d.radio * (1.1 - i * 0.28), 2.2, if i == 1 then d.color2 else d.color, 2)
			end
			sonido("angel", cielo, 1.2, 0.7)
			task.wait(0.3)
			local ladeo = Vector3.new(7, 0, 3)
			for i = 1, 24 do
				local a, r = azar:NextNumber() * math.pi * 2, math.sqrt(azar:NextNumber()) * d.radio
				local fin = Vector3.new(d.punto.X + math.cos(a) * r, 0, d.punto.Z + math.sin(a) * r)
				lanzaCae(fin, cielo.Y, ladeo, 13 + d.rework * 2, d.color, d.color2, 0.18, i % 2 == 0)
				task.wait(0.054)
			end
			if d.rework > 0 then -- la última es gigante
				lanzaCae(d.punto, cielo.Y + 14, ladeo, 34, d.color, d.color2, 0.16, false)
				task.wait(0.16)
				explosion("Lanza", d.punto + ARRIBA * 2, d.radio * 0.8, true)
				grietas(d.punto, d.radio * 1.2, d.color, 8)
			end
		end,
	},
	Martillo = {
		function(d)
			task.wait(0.1)
			mediaLuna(mirando(d, 84), 8, 95, -60, d.color2, d.color, 3 + d.rework * 0.5, 0.26)
			task.wait(0.12)
			local p = centroDe(d) + d.dir * 6
			onda(p, d.color, 8 + d.rework * 2, 0.3)
			grietas(p, 8 + d.rework * 2, d.color2, 5)
			astillas(p, d.color, d.color2, 7, 8, 0.35, true)
			escombros(p, Color3.fromRGB(84, 76, 72), 5, 5)
			sonido("choque", p, 0.9)
			sacudir(0.25, p)
		end,
		function(d)
			task.wait(0.33)
			local c = centroDe(d)
			estrella(c - ARRIBA * 1.5, 14, d.color, 0.3, 8)
			for i = 1, 3 do -- la tierra se levanta en anillos
				onda(c, d.color2, d.radio * i / 3, 0.35, 0.3)
				escombros(c, Color3.fromRGB(120, 104, 84), 9, d.radio * i / 3)
				sacudir(0.8, c)
				task.wait(0.07)
			end
			Dibujo.rocasFlotan(c, Color3.fromRGB(110, 96, 80), 9, d.radio, 7, 0.4)
			particulas(c, Color3.fromRGB(150, 130, 105), d.color, 24, 45, 4, 1, HUMO)
			sonido("explosion", c, 0.7)
			sonido("derrumbe", c, 1.2)
		end,
		function(d)
			task.wait(0.13)
			local c = centroDe(d) + d.dir * 6
			mediaLuna(mirando(d, 90), 9, -70, 100, d.color, d.color2, 3.5, 0.3)
			Dibujo.columna(c, 2.6, 30, d.color, d.color2, 0.45)
			Dibujo.espiral(Vector3.new(c.X, 0, c.Z), 4, 20, 1.4, 1.2, d.color2, d.color, 0.15, 0.3)
			escombros(c, Color3.fromRGB(140, 122, 96), 6, 4)
			sonido("golpazo", c, 1.2)
			sacudir(0.35, c)
		end,
		function(d)
			aviso(d.punto, d.radio, 0.9, d.color2)
			sello(d.punto + ARRIBA * 58, d.radio * 0.9, d.color, d.color2, 0.8, false)
			task.wait(0.4)
			-- puño de piedra: bloque grande con dedos
			local cf = CFrame.new(d.punto + ARRIBA * 75)
			local puno = {}
			for _, x in {
				{ Vector3.new(13, 14, 13), Vector3.zero }, { Vector3.new(3, 7, 5), Vector3.new(-5, -7, 5) }, { Vector3.new(3, 7, 5), Vector3.new(-1.7, -7, 5) },
				{ Vector3.new(3, 7, 5), Vector3.new(1.7, -7, 5) }, { Vector3.new(3, 7, 5), Vector3.new(5, -7, 5) }, { Vector3.new(9, 40, 9), Vector3.new(0, 26, 0) },
			} do
				local p = parte(BLOQUE, x[1], cf * CFrame.new(x[2]), Color3.fromRGB(150, 130, 100), PIEDRA)
				animar(p, 0.5, { CFrame = CFrame.new(d.punto + ARRIBA * 9) * CFrame.new(x[2]) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				table.insert(puno, p)
			end
			for i = 0, 2 do -- aire que se parte al caer
				task.delay(0.15 + i * 0.1, function()
					anillo(CFrame.new(d.punto + ARRIBA * (46 - i * 14)), 6, 15, 1.4, BLANCO, 0.35)
				end)
			end
			task.wait(0.5)
			explosion("Martillo", d.punto + ARRIBA, d.radio, true)
			sacudir(1.3, d.punto)
			task.wait(0.4)
			for _, p in puno do
				desvanecer(p, 0.5)
			end
		end,
	},
	-- ===== Escondidas =====
	Alba = {
		function(d)
			tajo(d, 8, 3)
			local c = centroDe(d) + d.dir * 6
			plumas(c, 3, 3, BLANCO)
			estrella(c + ARRIBA, 2.6, d.color2, 0.2, 4)
			sonido("filo", d.pos, 1.2)
		end,
		function(d)
			estela(d.pos, d.dir, d.largo, d.color, d.color2, 3)
			sonido("soplo", d.pos, 1.5)
			local fin = d.pos + d.dir * d.largo
			for i = 1, 4 do
				plumas(d.pos + d.dir * (d.largo * i / 4), 3, 2, BLANCO)
			end
			alas(d, 1.1, 4.8, BLANCO, d.color2, 0.5)
			task.wait(0.22)
			estrella(fin, 9, d.color2, 0.35, 8)
			sonido("angel", fin, 1.6, 0.6)
		end,
		function(d)
			sello(d.pos, d.radio * 0.6, d.color2, d.color, 0.35, false)
			sonido("ascenso", d.pos, 1.8, 0.7)
			task.wait(0.28)
			local c = centroDe(d)
			sol(CFrame.new(c.X, 0.8, c.Z), d.radio * 1.1, d.color, d.color2, 0.6, 16)
			Dibujo.columna(c, 3.2, 40, d.color, d.color2, 0.55)
			aro(c, d.color2, d.radio * 1.05, 0.45, 1.4)
			plumas(c + ARRIBA * 5, 9, 7, BLANCO)
			destello(c, d.color, 46, 0.45, 0.45)
			sonido("golpazo", c, 1.3)
			sacudir(0.45, c)
		end,
		function(d)
			-- se junta la luz del amanecer entre las manos…
			local function manos(): Vector3
				return centroDe(d) + d.dir * 3 + ARRIBA * 0.8
			end
			local bola = parte(BOLA, Vector3.one * 0.4, CFrame.new(manos()), BLANCO)
			local halo = parte(BOLA, Vector3.one * 0.6, CFrame.new(manos()), d.color2, NEON, 0.55)
			animar(bola, 0.9, { Size = Vector3.one * 3 }, Enum.EasingStyle.Back)
			animar(halo, 0.9, { Size = Vector3.one * 4.8 }, Enum.EasingStyle.Back)
			Dibujo.durante(0.93, function()
				bola.CFrame = CFrame.new(manos())
				halo.CFrame = bola.CFrame
			end)
			Dibujo.succion(manos(), 13, d.color2, d.color, 20, 0.9)
			sello(d.pos, 8, d.color2, d.color, 0.9, false)
			for i = 0, 2 do -- cintas blancas que rodean al que carga
				task.delay(i * 0.22, function()
					arco(mirando(d, 20 - i * 25), 5 + i, i * 90, i * 90 + 260, 0.9, BLANCO, d.color2, 0.35)
				end)
			end
			Dibujo.rocasFlotan(d.pos, Color3.fromRGB(150, 140, 120), 7, 9, 6, 0.8)
			sonido("ascenso", d.pos, 2.2)
			task.wait(0.93)
			bola:Destroy()
			halo:Destroy()
			-- …y sale un rayo hasta el horizonte
			local p0 = manos()
			local fin = p0 + d.dir * d.alcance
			local medio = CFrame.lookAt(p0:Lerp(fin, 0.5), fin) * CFrame.Angles(0, math.rad(90), 0)
			desvanecer(parte(CILINDRO, Vector3.new(d.alcance, d.radio * 1.3, d.radio * 1.3), medio, d.color2, NEON, 0.5), 0.75, { Size = Vector3.new(d.alcance, 0.3, 0.3) })
			desvanecer(parte(CILINDRO, Vector3.new(d.alcance, d.radio * 0.7, d.radio * 0.7), medio, BLANCO), 0.6, { Size = Vector3.new(d.alcance, 0.2, 0.2) })
			for k = 0, 1 do -- dos cintas enroscadas al rayo
				local puntos = {}
				local plano = CFrame.lookAt(p0, fin)
				for i = 0, 14 do
					local a = i * 1.1 + k * math.pi
					puntos[i + 1] = plano * Vector3.new(math.cos(a) * d.radio * 0.85, math.sin(a) * d.radio * 0.85, -d.alcance * i / 14)
				end
				trazo(puntos, 1.4, d.color2, BLANCO, 0.12, 0.55)
			end
			for i = 0, 3 do
				task.delay(i * 0.04, function()
					anillo(atravesado(p0 + d.dir * (3 + i * d.alcance * 0.24), d.dir), 2, d.radio * (1.6 - i * 0.15), 1.3, if i % 2 == 0 then BLANCO else d.color2, 0.45)
				end)
			end
			Dibujo.cupula(p0, 5, d.color2, d.color, 0.5)
			grietas(p0, 12, d.color2, 6)
			sol(atravesado(fin, d.dir), 14, d.color, d.color2, 0.7, 12)
			destello(p0, d.color, 60, 0.6)
			sonido("propulsor", p0, 0.8, 1.3)
			sonido("retumbo", p0, 1)
			sacudir(1.4, p0)
		end,
	},
	Arco = {
		function(d)
			local p = d.pos + d.dir * 3 + ARRIBA * 0.6
			anillo(atravesado(p, d.dir), 0.4, 2 + d.rework * 0.5, 0.35, d.color2, 0.22)
			estrella(p, 2.4 + d.rework * 0.6, d.color, 0.16, 4)
			sonido("filo", d.pos, 1.5, 0.7)
		end,
		function(d)
			Dibujo.succion(d.pos + d.dir * 2 + ARRIBA, 8, d.color2, d.color, 10, 0.32)
			task.wait(0.3)
			local p0 = centroDe(d) + d.dir * 2 + ARRIBA * 0.6
			local fin = p0 + d.dir * d.alcance
			local function flecha(f: number): number
				return if f < 0.95 then 0.25 + f * 0.8 else 0
			end
			trazo({ p0, p0 + d.dir * d.alcance * 0.35, p0 + d.dir * d.alcance * 0.7, fin }, 3, d.color2, d.color, 0.07, 0.45, nil, flecha)
			trazo({ p0, p0 + d.dir * d.alcance * 0.5, fin }, 1.2, BLANCO, BLANCO, 0.07, 0.34, nil, flecha)
			for i = 1, 4 do -- el aire se abre a su paso
				task.delay(i * 0.018, function()
					anillo(atravesado(p0 + d.dir * d.alcance * i * 0.22, d.dir), 0.6, 6.4 - i * 0.8, 0.8, if i % 2 == 0 then d.color else d.color2, 0.42)
				end)
			end
			estrella(p0, 5, d.color, 0.25, 8)
			estrella(fin, 8, d.color, 0.35, 8)
			sonido("propulsor", p0, 1.5)
			sonido("filo", p0, 0.8)
			sacudir(0.35, p0)
		end,
		function(d)
			estela(d.pos, d.dir, d.largo, d.color, d.color2, 2)
			sonido("viento", d.pos, 1.6)
			for paso = 0, 1 do -- alas de oro que aletean dos veces
				alas(d, 1.2, if paso == 0 then 5.4 else 1.4, d.color, d.color2, 0.26)
				task.wait(0.14)
			end
			local fin = d.pos + d.dir * d.largo
			onda(fin, d.color, d.radio * 1.5, 0.4)
			plumas(fin, 8, 5, d.color)
			sonido("golpazo", fin, 1.5, 0.7)
		end,
		function(d)
			aviso(d.punto, d.radio, 0.6, d.color)
			local cielo = d.punto + ARRIBA * 27 -- inclinado hacia quien ataca, para que lo vea entero
			local disco = CFrame.lookAt(cielo, cielo + d.dir) * CFrame.Angles(math.rad(52), 0, 0)
			local bola = parte(BOLA, Vector3.one, CFrame.new(cielo), d.color)
			animar(bola, 0.5, { Size = Vector3.one * 7 }, Enum.EasingStyle.Back)
			sol(disco, 16, d.color, d.color2, 2.1, 16)
			sol(disco * CFrame.new(0, -1, 0), 10, d.color2, d.color, 1.8, 8)
			destello(cielo, d.color, 60, 1.8)
			sonido("angel", d.punto, 1.3)
			task.wait(0.5)
			for i = 1, 22 do
				local a, r = azar:NextNumber() * math.pi * 2, math.sqrt(azar:NextNumber()) * d.radio
				local fin = Vector3.new(d.punto.X + math.cos(a) * r, 0.6, d.punto.Z + math.sin(a) * r)
				trazo({ cielo, cielo:Lerp(fin, 0.6), fin }, 1.3, BLANCO, d.color, 0.05, 0.22, nil, function(f)
					return f
				end)
				anillo(CFrame.new(fin), 0.4, 3.4, 0.7, d.color, 0.3)
				particulas(fin, d.color, d.color2, 5, 10, 1, 0.45, LLAMA)
				if i % 4 == 1 then
					sonido("filo", fin, 1.4, 0.6)
					destello(fin + ARRIBA * 2, d.color, 20, 0.25)
				end
				task.wait(0.062)
			end
			desvanecer(bola, 0.4, { Size = Vector3.one * 0.5 })
		end,
	},
	Guadana = {
		function(d)
			local lado = otroLado(d)
			task.wait(0.07)
			local base = mirando(d, 18 * lado)
			arco(base, 9.4, -100 * lado, 100 * lado, 3.8, NEGRO, Color3.fromRGB(40, 10, 60), 0.3, 0)
			arco(base, 10.8, -96 * lado, 96 * lado, 1.1, d.color, d.color2, 0.3)
			arco(base, 11.6, -70 * lado, 90 * lado, 0.35, BLANCO, d.color2, 0.34)
			if d.rework > 0 then
				task.delay(0.08, function()
					arco(mirando(d, -30 * lado), 10.4, 90 * lado, -90 * lado, 1.6, d.color2, d.color, 0.28)
				end)
			end
			sonido("filo", d.pos, 0.8)
		end,
		function(d)
			task.wait(0.12)
			local base = mirando(d, 5)
			arco(base, 13, 0, 350, 4.6, NEGRO, Color3.fromRGB(40, 10, 60), 0.42, 0)
			arco(base, 15, 0, 350, 1.4, d.color, d.color2, 0.42)
			arco(base, 16, 30, 340, 0.4, BLANCO, d.color, 0.48)
			Dibujo.humareda(d.pos, Color3.fromRGB(30, 18, 40), 12, 34, 3, 0.8)
			sonido("filo", d.pos, 0.65, 1.4)
			for i = 1, 7 do -- almas que vuelven a ti
				local a = i / 7 * math.pi * 2
				local c = centroDe(d)
				local p = c + Vector3.new(math.cos(a) * 14, azar:NextNumber(0, 4), math.sin(a) * 14)
				task.delay(0.12 + i * 0.02, function()
					trazo({ p, p:Lerp(c, 0.4) + ARRIBA * 5 + Vector3.new(-math.sin(a), 0, math.cos(a)) * 4, centroDe(d) + ARRIBA }, 1, d.color2, d.color, 0.25, 0.25)
				end)
			end
			sonido("magia", d.pos, 1.6, 0.6)
		end,
		function(d)
			Dibujo.succion(d.pos + ARRIBA * 2, 9, d.color, d.color2, 10, 0.26)
			task.wait(0.26)
			arco(mirando(d, 80), 10, -100, 100, 3.6, NEGRO, d.color, 0.34, 0)
			arco(mirando(d, 80), 11.2, -96, 96, 1.2, d.color, d.color2, 0.36)
			sonido("filo", d.pos, 0.6, 1.4)
		end,
		function(d)
			-- sale la luna negra y de ella baja la guadaña
			aviso(d.punto, d.radio, 0.95, d.color)
			Cine.oscurecer(d.punto, Color3.fromRGB(190, 150, 235), 1.5)
			local cielo = d.punto + ARRIBA * 25 + d.dir * 6
			local luna = parte(BOLA, Vector3.one, CFrame.new(cielo), NEGRO, LISO)
			animar(luna, 0.4, { Size = Vector3.one * 17 }, Enum.EasingStyle.Back)
			anillo(atravesado(cielo, d.dir), 2, 9.6, 1.5, d.color, 1.5)
			anillo(atravesado(cielo, d.dir) * CFrame.Angles(0.3, 0, 0.3), 2, 12.5, 0.6, d.color2, 1.6)
			destello(cielo, d.color, 60, 1.4)
			sonido("latido", d.punto, 0.7, 1.4)
			task.wait(0.52)
			local lado = Vector3.new(-d.dir.Z, 0, d.dir.X)
			local plano = CFrame.lookAt(d.punto, d.punto + lado) + ARRIBA * 4 -- barre de un lado al otro, sin pasar por la cámara
			local mango = parte(BLOQUE, Vector3.new(1.2, 31, 1.2), CFrame.new(cielo), Color3.fromRGB(70, 52, 84), Enum.Material.Metal)
			local hoja = parte(BLOQUE, Vector3.new(1, 4.4, 15), CFrame.new(cielo), Color3.fromRGB(40, 24, 54), Enum.Material.Metal)
			local filo = parte(BLOQUE, Vector3.new(1.2, 1.2, 17), CFrame.new(cielo), d.color)
			Dibujo.durante(0.4, function(f)
				local g = plano * CFrame.Angles(math.rad(70 - 168 * f * f), 0, 0) -- pasa por delante de la luna y se clava en el suelo
				mango.CFrame = g * CFrame.new(0, 12.5, 0)
				hoja.CFrame = g * CFrame.new(0, 26.5, -7) * CFrame.Angles(math.rad(-16), 0, 0)
				filo.CFrame = g * CFrame.new(0, 24.2, -7.6) * CFrame.Angles(math.rad(-22), 0, 0)
			end)
			sonido("filo", d.punto, 0.45, 1.6)
			task.wait(0.24)
			local corte = plano * CFrame.Angles(0, 0, math.rad(90))
			arco(corte, 23, -160, 8, 7, NEGRO, d.color, 0.5, 0)
			arco(corte, 26.5, -160, 8, 2, d.color, d.color2, 0.55)
			task.wait(0.17)
			for _, p in { mango, hoja, filo } do
				desvanecer(p, 0.45)
			end
			desvanecer(luna, 0.5, { Size = Vector3.one })
			explosion("Guadana", d.punto + ARRIBA, d.radio, true)
			trazo({ d.punto - lado * d.radio * 1.3 + ARRIBA * 0.8, d.punto + ARRIBA * 0.8, d.punto + lado * d.radio * 1.6 + ARRIBA * 0.8 }, 3, d.color2, BLANCO, 0.05, 0.7)
			grietas(d.punto, d.radio * 1.1, d.color, 8)
			sacudir(1.5, d.punto)
		end,
	},
	-- ===== Exclusiva =====
	Dragon = {
		function(d)
			local lado = otroLado(d)
			task.wait(0.07)
			for i = -1, 1 do -- tres garras
				arco(mirando(d, 26 * lado) * CFrame.new(0, i * 1.5, 0), 8.6 - math.abs(i), -78 * lado, 82 * lado, 1.5, if i == 0 then BLANCO else d.color, d.color2, 0.26 + i * 0.03)
			end
			if d.rework > 0 then
				Dibujo.espiral(centroDe(d) - ARRIBA * 2, 4.5, 6, 1, 0.8, d.color, d.color2, 0.1, 0.25, azar:NextNumber(0, 6))
			end
			particulas(centroDe(d) + d.dir * 6, d.color, d.color2, 6, 12, 0.9, 0.4, LLAMA)
			sonido("tajo", d.pos, 1.3)
		end,
		function(d)
			estela(d.pos, d.dir, d.largo, d.color, d.color2, 2.6)
			sonido("soplo", d.pos, 1.2)
			task.wait(0.16)
			local fin = d.pos + d.dir * d.largo
			local lado = Vector3.new(-d.dir.Z, 0, d.dir.X)
			for _, k in { 1, -1 } do -- fauces: dos hileras de colmillos que se cierran
				for i = -3, 3 do
					local largo = 5.4 - math.abs(i) * 0.7
					local base = fin + lado * i * 1.5 - d.dir * math.abs(i) * 0.6
					local a, b = ancla(CFrame.new(base + ARRIBA * k * (largo + 4))), ancla(CFrame.new(base + ARRIBA * k * 4))
					animar(a, 0.12, { Position = base + ARRIBA * k * largo }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					animar(b, 0.12, { Position = base }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					local v = viga(a, b, 0, 0, 1.5, 0, d.color, BLANCO)
					task.delay(0.24, function()
						animar(v, 0.2, { Width0 = 0 })
					end)
					Debris:AddItem(a, 0.5)
					Debris:AddItem(b, 0.5)
				end
			end
			task.wait(0.12)
			estrella(fin, 8, d.color, 0.3, 8)
			destello(fin, d.color, 34, 0.35)
			sonido("huesos", fin, 0.8)
			sonido("leon", fin, 1.3, 0.8)
			sacudir(0.4, fin)
		end,
		function(d)
			-- el dragón sube enroscado: cabeza delante, cuerpo de cinta
			local cabeza = Dibujo.piezasDragon(2.6, d.color, d.color2)
			sonido("leon", d.pos, 0.9)
			sello(d.pos, d.radio * 0.7, d.color, d.color2, 0.6, false)
			for i = 0, 1 do
				local c = centroDe(d)
				Dibujo.espiral(Vector3.new(c.X, 0.6, c.Z), d.radio * 0.6, 17, 1.7, 2.3 - i * 1.7, if i == 0 then d.color else BLANCO, d.color2, 0.55, 0.4)
			end
			Dibujo.durante(0.6, function(f)
				local c = centroDe(d)
				local function en(q: number): Vector3
					local a, r = q * 1.7 * math.pi * 2, d.radio * 0.6 * (1 - q * 0.35)
					return Vector3.new(c.X + math.cos(a) * r, 0.6 + 17 * q, c.Z + math.sin(a) * r)
				end
				Dibujo.colocar(cabeza, CFrame.lookAt(en(f), en(f + 0.03)))
			end)
			for _ = 1, 2 do
				task.wait(0.15)
				aro(centroDe(d), d.color, d.radio * 1.05, 0.4, 0.2)
				particulas(centroDe(d), d.color, d.color2, 10, 30, 1.3, 0.5, LLAMA)
				task.wait(0.1)
			end
			task.wait(0.12)
			for _, q in cabeza do
				desvanecer(q.p, 0.25)
			end
		end,
		function(d)
			sello(d.pos, 9, d.color, d.color2, 0.5, true)
			Dibujo.espiral(Vector3.new(d.pos.X, 0.5, d.pos.Z), 6, 10, 1.4, 2, d.color, d.color2, 0.25, 0.3)
			sonido("leon", d.pos, 0.6, 1.4)
			task.wait(0.28)
			mediaLuna(mirando(d, 60), 10, -90, 90, d.color, d.color2, 3.6, 0.32)
			destello(d.pos, d.color, 40, 0.4)
			sonido("filo", d.pos, 0.7)
			sacudir(0.5, d.pos)
		end,
	},
	Fuego = {
		function(d)
			particulas(d.pos + d.dir * 2, d.color, d.color2, 8 + d.rework * 4, 8, 0.8, 0.3)
			sonido("soplo", d.pos, 1.4, 0.7)
		end,
		function(d)
			for i = 0, 2 do
				local p = centroDe(d) + d.dir * 2 + ARRIBA
				particulas(p, d.color, d.color2, 9, 7, 1.3, 0.3, LLAMA)
				arco(mirando(d, i * 60 - 60) * CFrame.new(0, 0.6, -2), 3.4, i * 120, i * 120 + 220, 1, d.color2, d.color, 0.25)
				task.wait(0.06)
			end
			destello(d.pos, d.color, 24, 0.4)
			sonido("explosion", d.pos, 1.8, 0.5)
		end,
		function(d)
			for i = 0, 1 do
				Dibujo.espiral(Vector3.new(d.pos.X, 0.4, d.pos.Z), 5, 9, 1, 1.6, d.color2, d.color, 0.15, 0.25, i * math.pi)
			end
			task.wait(0.2)
			local c = centroDe(d)
			for i = 1, 12 do
				local a = i / 12 * math.pi * 2
				local dir = Vector3.new(math.cos(a), 0, math.sin(a))
				local p = parte(BLOQUE, Vector3.new(3.4, 6, 1.4), CFrame.lookAt(c + dir * 3, c + dir * 4), d.color, NEON, 0.35)
				local f = Instance.new("Fire")
				f.Size = 6
				f.Heat = 12
				f.Parent = p
				local fin = c + dir * d.radio
				desvanecer(p, 0.6, { CFrame = CFrame.lookAt(fin, fin + dir), Size = Vector3.new(7, 9, 1) })
			end
			onda(c, d.color, d.radio * 1.05, 0.6)
			aro(c + ARRIBA * 1.5, d.color2, d.radio * 0.9, 0.5, 2.4)
			destello(c, d.color, 50, 0.5, 0.5)
			sonido("explosion", c, 1.1)
			sonido("propulsor", c, 1)
			sacudir(0.5, c)
		end,
		function(d)
			aviso(d.punto, d.radio, 0.95, d.color)
			local cielo = d.punto + Vector3.new(14, 70, 10)
			anillo(CFrame.new(cielo), 2, 16, 2.4, d.color, 0.7)
			anillo(CFrame.new(cielo), 2, 10, 1.2, d.color2, 0.6)
			task.wait(0.3)
			Dibujo.caida(d.punto, Materiales.lava(Color3.fromRGB(90, 45, 30)), 13, 0.64, BOLA, Enum.Material.CrackedLava, true)
			trazo({ cielo, cielo:Lerp(d.punto, 0.35), cielo:Lerp(d.punto, 0.7), d.punto + ARRIBA * 3 }, 11, d.color2, d.color, 0.55, 0.3, nil, function(f)
				return 0.3 + f * 0.7
			end)
			for i = 1, 5 do -- humo negro que deja al caer
				task.delay(i * 0.1, particulas, cielo:Lerp(d.punto, (i * 0.16) ^ 2), OSCURO, d.color, 6, 6, 5, 0.9, HUMO, 0)
			end
			sonido("propulsor", d.punto, 0.6, 1.4)
			task.wait(0.64)
			explosion("Fuego", d.punto + ARRIBA, d.radio, true)
			Dibujo.cupula(d.punto + ARRIBA * 2, d.radio * 0.7, d.color, d.color2, 0.6)
			grietas(d.punto, d.radio * 1.2, d.color, 8)
			escombros(d.punto, Color3.fromRGB(70, 45, 40), 14, d.radio * 0.7)
			sonido("retumbo", d.punto, 0.9)
			sacudir(1.5, d.punto)
			for _ = 1, 6 do -- brasas en el suelo
				local a, r = azar:NextNumber() * math.pi * 2, azar:NextNumber(2, d.radio)
				local p = parte(BOLA, Vector3.one, CFrame.new(d.punto.X + math.cos(a) * r, 0.4, d.punto.Z + math.sin(a) * r), d.color, NEON, 1)
				local f = Instance.new("Fire")
				f.Size = 5
				f.Parent = p
				Debris:AddItem(p, 2)
			end
		end,
	},
	Hielo = {
		function(d)
			local p = d.pos + d.dir * 2
			particulas(p, d.color, d.color2, 6 + d.rework * 3, 6, 0.7, 0.35)
			estrella(p, 2 + d.rework * 0.6, d.color, 0.16, 8)
			sonido("chasquido", d.pos, 1.8, 0.6)
		end,
		function(d)
			task.wait(0.22)
			local c = centroDe(d)
			picos(c, d.dir, d.alcance, d.color, d.color2)
			trazo({ c - ARRIBA * 2, c + d.dir * d.alcance * 0.5 - ARRIBA * 2, c + d.dir * d.alcance - ARRIBA * 2 }, 6, d.color, d.color2, 0.2, 0.5)
			sonido("hielo", c, 1, 1.4)
			for i = 1, 4 do
				particulas(c + d.dir * (d.alcance * i / 4) - ARRIBA * 2, d.color2, BLANCO, 10, 12, 2.4, 0.9, HUMO)
			end
			sacudir(0.35, c)
		end,
		function(d)
			local suelo = Vector3.new(d.pos.X, 0.2, d.pos.Z)
			local pista = parte(BLOQUE, Vector3.new(7, 0.3, d.largo), CFrame.lookAt(suelo + d.dir * d.largo / 2, suelo + d.dir * d.largo), d.color, Enum.Material.Ice, 0.2)
			luego(1.2, pista, 0.6)
			estela(d.pos, d.dir, d.largo, d.color, BLANCO, 2)
			for i = 1, 6 do -- cristales a los lados de la pista
				local lado = Vector3.new(-d.dir.Z, 0, d.dir.X) * (if i % 2 == 0 then 3.8 else -3.8)
				local p = suelo + d.dir * (d.largo * i / 6.5) + lado
				local x = parte(BLOQUE, Vector3.new(1, 3.6, 1), CFrame.new(p - ARRIBA * 3) * CFrame.Angles(0.3, i, 0.25), d.color2, Enum.Material.Glass, 0.15)
				task.delay(i * 0.03, function()
					animar(x, 0.12, { CFrame = CFrame.new(p + ARRIBA) * CFrame.Angles(0.3, i, 0.25) }, Enum.EasingStyle.Back)
				end)
				luego(1.1, x, 0.4)
			end
			sonido("soplo", d.pos, 1.1)
			sonido("hielo", d.pos, 1.5, 0.6)
		end,
		function(d)
			aviso(d.punto, d.radio, 0.4, d.color)
			sello(d.punto, d.radio, d.color, d.color2, 2.4, false)
			sonido("viento", d.punto, 0.9, 1.4)
			task.wait(0.35)
			local giro = 0
			for paso = 1, 24 do
				giro += 0.5
				if paso % 3 == 1 then -- cintas de viento helado
					Dibujo.espiral(Vector3.new(d.punto.X, 0.5, d.punto.Z), d.radio, 15, 0.9, 2.4, d.color2, d.color, 0.25, 0.4, giro)
				end
				for k = 0, 1 do
					local a = giro + k * math.pi
					local r = d.radio * (0.35 + 0.65 * (paso % 8) / 8)
					local p = d.punto + Vector3.new(math.cos(a) * r, 1 + (paso % 8) * 1.8, math.sin(a) * r)
					desvanecer(parte(BLOQUE, Vector3.new(1, 1, 4), CFrame.lookAt(p, d.punto + ARRIBA * p.Y) * CFrame.Angles(0, math.rad(90), 0.4), d.color:Lerp(BLANCO, azar:NextNumber()), Enum.Material.Ice, 0.15), 0.55)
				end
				if paso % 4 == 1 then
					particulas(d.punto + ARRIBA * 5, BLANCO, d.color, 14, d.radio * 2.2, 2.2, 0.8, HUMO)
				end
				task.wait(0.095)
			end
			picos(d.punto, Vector3.new(1, 0, 0), d.radio * 0.8, d.color, d.color2)
			picos(d.punto, Vector3.new(-1, 0, 0), d.radio * 0.8, d.color, d.color2)
			sonido("hielo", d.punto, 0.9)
		end,
	},
	Rayo = {
		function(d)
			local p = d.pos + d.dir * 2
			particulas(p, d.color, d.color2, 5, 14, 0.6, 0.2)
			for _ = 0, d.rework do
				rayo(p, p + d.dir * 5 + azar:NextUnitVector() * 2, d.color, 0.12, 0.16, 0.6)
			end
			sonido("chasquido", d.pos, 2.2, 0.5)
		end,
		function(d)
			aviso(d.punto, d.radio, 0.35, d.color)
			task.wait(0.33)
			for _ = 1, 2 do
				rayo(d.punto + Vector3.new(azar:NextNumber(-8, 8), 85, azar:NextNumber(-8, 8)), d.punto, d.color, 0.9, 0.4)
			end
			explosion("Rayo", d.punto + ARRIBA, d.radio, true)
		end,
		function(d)
			local fin = d.pos + d.dir * d.largo
			rayo(d.pos, fin, d.color, 0.7, 0.4)
			rayo(d.pos + ARRIBA * 2, fin + ARRIBA * 2, d.color2, 0.4, 0.3)
			trazo({ d.pos, d.pos:Lerp(fin, 0.5), fin }, 1.6, BLANCO, d.color, 0.03, 0.2)
			estrella(d.pos, 6, d.color, 0.25, 4, 45)
			estrella(fin, 9, d.color, 0.35, 8)
			destello(d.pos, d.color, 26, 0.3)
			destello(fin, d.color, 26, 0.4)
			particulas(fin, d.color, d.color2, 24, 22, 0.8, 0.4)
			sonido("choque", d.pos, 2)
			sonido("zumbido", fin, 1.4)
		end,
		function(d)
			-- anillo de nubes con relámpagos
			Cine.oscurecer(d.pos, Color3.fromRGB(150, 160, 220), 2)
			local cielo = centroDe(d) + ARRIBA * 46
			for i = 1, 9 do
				local a = i / 9 * math.pi * 2
				Dibujo.humareda(cielo + Vector3.new(math.cos(a) * d.radio * 0.7, 0, math.sin(a) * d.radio * 0.7), Color3.fromRGB(52, 54, 78), 5, 9, 11, 2.2)
			end
			onda(d.pos, d.color2, d.radio, 0.4, 0.6)
			sonido("trueno", d.pos, 1.2)
			task.wait(0.35)
			for i = 1, 14 do
				local c = centroDe(d)
				local a, r = azar:NextNumber() * math.pi * 2, azar:NextNumber(4, d.radio)
				local p = Vector3.new(c.X + math.cos(a) * r, 0.5, c.Z + math.sin(a) * r)
				rayo(p + ARRIBA * 46, p, if i % 4 == 0 then d.color2 else d.color, 0.7, 0.35)
				anillo(CFrame.new(p + ARRIBA * 0.4), 0.5, 5, 0.9, d.color, 0.3)
				estrella(p + ARRIBA * 1.5, 5, d.color, 0.22, 4, azar:NextNumber(0, 90))
				if i % 2 == 0 then
					destello(p + ARRIBA * 3, d.color, 25, 0.25)
					sonido("choque", p, azar:NextNumber(1.4, 1.9), 0.7)
				end
				sacudir(0.3, p)
				task.wait(0.11)
			end
		end,
	},
	Runas = {
		function(d)
			particulas(d.pos + d.dir * 2, d.color, d.color2, 7, 9, 0.8, 0.3)
			anillo(atravesado(d.pos + d.dir * 3, d.dir), 0.6, 2.6 + d.rework * 0.6, 0.4, d.color, 0.25)
			sonido("chasquido", d.pos, 0.8, 0.7)
		end,
		function(d)
			sello(d.punto, d.radio, d.color, d.color2, 0.6, true)
			sonido("magia", d.punto, 1.3)
			task.wait(0.5)
			destello(d.punto + ARRIBA * 4, d.color, 45, 0.4)
			Dibujo.columna(d.punto, d.radio * 0.6, 40, d.color, d.color2, 0.5)
			astillas(d.punto, d.color, BLANCO, 12, d.radio * 1.3, 0.45, true)
			sonido("explosion", d.punto, 1.5, 0.7)
			sacudir(0.5, d.punto)
		end,
		function(d)
			particulas(d.pos, Color3.fromRGB(90, 92, 110), d.color, 12, 20, 2.4, 0.6, HUMO)
			sonido("resorte", d.pos, 0.7)
			local fin = d.pos + d.dir * d.largo
			trazo({ d.pos, d.pos + d.dir * d.largo * 0.4 + ARRIBA * 11, d.pos + d.dir * d.largo * 0.8 + ARRIBA * 8, fin }, 3, d.color2, d.color, 0.2, 0.3)
			task.wait(0.27)
			onda(fin, d.color, d.radio * 1.5, 0.4)
			grietas(fin, d.radio * 1.5, d.color, 8)
			escombros(fin, Color3.fromRGB(66, 68, 80), 12, d.radio)
			Dibujo.rocasFlotan(fin, Color3.fromRGB(66, 68, 80), 7, d.radio * 1.2, 7, 0.4)
			astillas(fin, d.color, BLANCO, 10, d.radio * 1.4, 0.4, true)
			sonido("explosion", fin, 0.8)
			sonido("rocas", fin, 1)
			sacudir(0.9, fin)
		end,
		function(d)
			sello(d.pos, d.radio * 0.55, d.color, d.color2, 1.2, false)
			sonido("derrumbe", d.pos, 0.9)
			task.wait(0.38)
			for i = 1, 3 do -- tres oleadas de pilares de roca
				local c = centroDe(d)
				local radio = d.radio * i / 3
				local n = 4 + i * 3
				for k = 1, n do
					local a = k / n * math.pi * 2 + i
					local base = Vector3.new(c.X + math.cos(a) * radio * 0.9, 0, c.Z + math.sin(a) * radio * 0.9)
					local alto = azar:NextNumber(5, 8) + i * 1.5
					local giro = CFrame.Angles(math.sin(a) * 0.25, a, -math.cos(a) * 0.25)
					local p = parte(BLOQUE, Vector3.new(2.6, alto, 2.2), CFrame.new(base - ARRIBA * alto) * giro, Color3.fromRGB(66, 68, 82), PIEDRA)
					local v = parte(BLOQUE, Vector3.new(2.7, alto * 0.7, 0.3), CFrame.new(base - ARRIBA * alto) * giro, d.color)
					for _, x in { p, v } do
						animar(x, 0.12, { CFrame = CFrame.new(base + ARRIBA * alto * 0.3) * giro }, Enum.EasingStyle.Back)
						luego(0.6, x, 0.35)
					end
				end
				onda(c, d.color2, radio, 0.35, 0.3)
				grietas(c, radio, d.color, 6)
				sonido("explosion", c, 0.7 + i * 0.12, 0.8)
				sacudir(0.8, c)
				task.wait(0.4)
			end
		end,
	},
	Maldicion = {
		function(d)
			particulas(d.pos + d.dir * 2, d.color, d.color2, 8 + d.rework * 4, 8, 1.1, 0.4, LLAMA)
			sonido("soplo", d.pos, 0.8, 0.7)
		end,
		function(d)
			aviso(d.punto, d.radio, 0.3, d.color2)
			sonido("viento", d.punto, 1.2, 1.2)
			task.wait(0.28)
			local arena = Color3.fromRGB(214, 178, 110)
			for paso = 1, 16 do -- remolino de arena con destellos verdes
				if paso % 2 == 1 then
					Dibujo.espiral(Vector3.new(d.punto.X, 0.5, d.punto.Z), d.radio * 0.95, 14, 0.8, 2.2, if paso % 4 == 1 then d.color else arena, arena, 0.2, 0.35, paso * 0.7, if paso % 4 == 1 then 1 else 0.2)
				end
				for k = 0, 1 do
					local a = paso * 0.6 + k * math.pi
					local alto = (paso * 0.9 + k * 4) % 12
					local radio = d.radio * (0.3 + alto / 12 * 0.6)
					local p = d.punto + Vector3.new(math.cos(a) * radio, alto + 0.5, math.sin(a) * radio)
					desvanecer(parte(BLOQUE, Vector3.new(0.7, 0.8, 5), CFrame.lookAt(p, Vector3.new(d.punto.X, p.Y, d.punto.Z)) * CFrame.Angles(0, math.rad(90), 0.2), arena, Enum.Material.Sand, 0.2), 0.45)
				end
				if paso % 4 == 1 then
					particulas(d.punto + ARRIBA * 4, Color3.fromRGB(206, 172, 108), d.color2, 14, d.radio * 2, 3.4, 0.8, HUMO)
				end
				task.wait(0.095)
			end
		end,
		function(d)
			for i = 0, 5 do -- vendas y llamas verdes en el camino
				local p = d.pos + d.dir * (d.largo * i / 5)
				desvanecer(parte(BLOQUE, Vector3.new(0.7, 6, 0.2), CFrame.lookAt(p, p + d.dir) * CFrame.Angles(0, 0, azar:NextNumber(-1, 1)), VENDA, TELA), 0.4 + i * 0.08)
				particulas(p, d.color, d.color2, 7, 7, 1.8, 0.6, LLAMA)
			end
			estela(d.pos, d.dir, d.largo, d.color, d.color2, 1.6)
			sonido("soplo", d.pos, 0.6)
		end,
		function(d)
			sello(d.punto, d.radio, d.color2, d.color, 0.9, false)
			Cine.oscurecer(d.punto, Color3.fromRGB(190, 220, 160), 1.6)
			sonido("rugido", d.punto, 1.3, 0.7)
			sonido("cadenas", d.punto, 0.7)
			for i = 1, 14 do -- vendas que salen del suelo y se cierran sobre el centro
				local a = i / 14 * math.pi * 2
				local base = d.punto + Vector3.new(math.cos(a) * d.radio, 0, math.sin(a) * d.radio)
				local alto = d.punto + ARRIBA * 11
				local p = parte(BLOQUE, Vector3.new(1.1, 0.2, 1), CFrame.lookAt(base, alto), VENDA, TELA)
				animar(p, 0.75, { Size = Vector3.new(1.1, 0.2, (alto - base).Magnitude), CFrame = CFrame.lookAt(base:Lerp(alto, 0.5), alto) })
				luego(0.95, p, 0.35)
				task.wait(0.03)
			end
			task.wait(0.42)
			-- la calavera gigante
			local centro = d.punto + ARRIBA * 12
			local craneo = parte(BOLA, Vector3.one * 2, CFrame.new(centro), Color3.fromRGB(226, 226, 205), LISO, 0.1)
			desvanecer(craneo, 0.8, { Size = Vector3.one * 11 })
			local cam = workspace.CurrentCamera
			local mira = if cam then CFrame.lookAt(centro, Vector3.new(cam.CFrame.Position.X, centro.Y, cam.CFrame.Position.Z)) else CFrame.new(centro)
			for _, q in Dibujo.piezasCalavera(10, d.color) do
				q.p.CFrame = mira * q.cf
				desvanecer(q.p, 0.8)
			end
			explosion("Maldicion", d.punto + ARRIBA, d.radio, true)
			sonido("chillido", d.punto, 0.8)
			sacudir(1.2, d.punto)
		end,
	},
	Sombra = {
		function(d)
			local p = d.pos + d.dir * 2
			Dibujo.humareda(p, Color3.fromRGB(28, 14, 40), 4 + d.rework * 2, 9, 1.3, 0.45)
			anillo(atravesado(p, d.dir), 2.4, 0.5, 0.5, d.color, 0.18)
			sonido("soplo", d.pos, 0.9, 0.7)
		end,
		function(d)
			local p = centroDe(d) + d.dir * 3 + ARRIBA
			Dibujo.succion(p, 8, d.color, BLANCO, 14, 0.22)
			anillo(atravesado(p, d.dir), 4, 0.6, 0.8, d.color, 0.22)
			sonido("succion", d.pos, 1.4, 0.8)
		end,
		function(d)
			for i = 0, 5 do -- copias oscuras que quedan atrás
				local p = d.pos + d.dir * (d.largo * i / 5)
				desvanecer(parte(BLOQUE, Vector3.new(2, 5, 1.2), CFrame.lookAt(p, p + d.dir), d.color2, Enum.Material.ForceField, 0.1), 0.35 + i * 0.09)
				Dibujo.humareda(p, Color3.fromRGB(28, 14, 40), 5, 6, 1.8, 0.7)
			end
			local fin = d.pos + d.dir * d.largo
			trazo({ d.pos, d.pos:Lerp(fin, 0.5), fin }, 2.6, NEGRO, d.color2, 0.05, 0.4, 0)
			trazo({ d.pos, d.pos:Lerp(fin, 0.5) + ARRIBA, fin }, 0.8, d.color, BLANCO, 0.05, 0.35)
			sonido("soplo", d.pos, 0.7)
		end,
		function(d)
			-- un templo negro sale de la tierra, la luz se apaga en una esfera… y todo revienta
			local c0 = centroDe(d)
			local suelo = Vector3.new(c0.X, 0, c0.Z)
			Cine.oscurecer(d.pos, Color3.fromRGB(165, 120, 230), 2.2)
			sello(d.pos, d.radio * 0.95, d.color, Color3.fromRGB(255, 60, 90), 1.5, false)
			Dibujo.humareda(suelo + ARRIBA, Color3.fromRGB(18, 10, 26), 18, 46, 6, 1.4, 3)
			sonido("derrumbe", d.pos, 0.8)
			sonido("rugido", d.pos, 1.5, 0.7)
			local templo: { { p: BasePart, cf: CFrame } } = {}
			local function pieza(tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material)
				table.insert(templo, { p = parte(BLOQUE, tam, cf - ARRIBA * 34, color, material), cf = cf })
			end
			local negro = Color3.fromRGB(24, 18, 32)
			for i = 0, 5 do
				local cf = CFrame.new(suelo) * CFrame.Angles(0, i / 6 * math.pi * 2, 0) * CFrame.new(0, 0, -d.radio * 0.92)
				pieza(Vector3.new(2.6, 20, 2.6), cf * CFrame.new(0, 10, 0), negro, PIEDRA)
				pieza(Vector3.new(0.5, 17, 0.5), cf * CFrame.new(0, 9.4, 1.4), d.color, NEON)
				pieza(Vector3.new(1.3, 7, 1.3), cf * CFrame.new(0, 23, 0) * CFrame.Angles(0, math.rad(45), 0), negro, PIEDRA)
				for _, k in { -1, 1 } do -- medio arco a cada lado: se juntan en punta con el del vecino
					pieza(Vector3.new(d.radio * 0.6, 1.5, 1.6), cf * CFrame.new(k * d.radio * 0.24, 19.6, 0.9) * CFrame.Angles(0, math.rad(k * -14), math.rad(k * 34)), negro, PIEDRA)
				end
			end
			for i, q in templo do
				animar(q.p, 0.42, { CFrame = q.cf }, Enum.EasingStyle.Back)
				if i % 5 == 2 then
					luego(1.7, q.p, 0.4)
				end
			end
			local c = c0 + ARRIBA * 9
			local negra = esferaNegra(CFrame.new(c), 1, d.color)
			local halo = parte(BOLA, Vector3.one, CFrame.new(c), d.color, NEON, 0.85)
			animar(negra, 0.75, { Size = Vector3.one * 9 }, Enum.EasingStyle.Back)
			animar(halo, 0.75, { Size = Vector3.one * 12 }, Enum.EasingStyle.Back)
			Dibujo.succion(c, 22, d.color, Color3.fromRGB(255, 60, 90), 22, 0.78)
			aviso(d.pos, d.radio, 0.8, d.color)
			task.wait(0.78)
			negra:Destroy()
			halo:Destroy()
			for i = 0, 6 do -- tajos rojos y violetas que cruzan el templo
				task.delay(i * 0.035, function()
					local a = azar:NextNumber(0, math.pi)
					local eje = Vector3.new(math.cos(a), azar:NextNumber(-0.4, 0.4), math.sin(a)) * d.radio * 1.1
					local m = c - ARRIBA * azar:NextNumber(1, 6)
					trazo({ m - eje, m, m + eje }, 2, if i % 2 == 0 then d.color else Color3.fromRGB(255, 60, 90), BLANCO, 0.03, 0.4)
				end)
			end
			aro(c - ARRIBA * 8, d.color, d.radio * 1.1, 0.5, 4)
			explosion("Sombra", c - ARRIBA * 6, d.radio, true)
			grietas(d.pos, d.radio, Color3.fromRGB(255, 60, 90), 8)
			sacudir(1.4, d.pos)
			task.wait(0.95)
			for _, q in templo do -- el templo vuelve a hundirse
				animar(q.p, 0.6, { CFrame = q.cf - ARRIBA * 34 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(q.p, 0.65)
			end
			Dibujo.humareda(suelo + ARRIBA, Color3.fromRGB(18, 10, 26), 12, 30, 5, 1.2, 3)
		end,
	},
	-- ===== Exclusivo =====
	Cosmos = {
		function(d)
			local p = d.pos + d.dir * 2
			estrella(p, 2.8 + d.rework * 0.8, d.color, 0.2, 4)
			particulas(p, d.color2, d.color, 6, 9, 0.8, 0.35)
			sonido("chasquido", d.pos, 1.6, 0.6)
		end,
		function(d)
			local c = centroDe(d) + ARRIBA
			desvanecer(parte(BOLA, Vector3.one * 0.5, CFrame.new(c), d.color, NEON, 0.35), 0.5, { Size = Vector3.one * 9 })
			sonido("magia", d.pos, 1.3)
			task.wait(0.2)
			for i, color in { d.color, d.color2, Color3.fromRGB(255, 230, 90), BLANCO } do
				local base = CFrame.new(c) * CFrame.Angles(math.rad(i * 9 - 22), i * 0.8, math.rad(14 - i * 7))
				task.delay(i * 0.04, function()
					anillo(base, 3, d.radio * (1.12 - i * 0.07), 2.2 - i * 0.35, color, 0.55)
				end)
			end
			estrella(c, 10, d.color2, 0.3, 8)
			particulas(c, d.color, d.color2, 26, 46, 1, 0.6)
			Dibujo.polvo(d.pos, 10)
			sonido("succion", c, 1.5)
			sacudir(0.4, c)
		end,
		function(d)
			local fin = d.pos + d.dir * d.largo
			local lado = Vector3.new(-d.dir.Z, 0, d.dir.X)
			anillo(atravesado(d.pos, d.dir), 0.6, 6, 1, d.color2, 0.35)
			for i, color in { d.color, d.color2, Color3.fromRGB(255, 230, 90) } do -- cola de cometa de tres colores
				local k = i - 2
				trazo({ d.pos + lado * k * 1.8, d.pos + d.dir * d.largo * 0.4 + lado * k * 1.2 + ARRIBA * k, d.pos + d.dir * d.largo * 0.8 - lado * k * 0.7, fin }, 1.6, color, BLANCO, 0.08, 0.45)
			end
			for i = 1, 5 do
				particulas(d.pos + d.dir * (d.largo * i / 5), d.color, d.color2, 6, 8, 0.9, 0.6)
			end
			sonido("soplo", d.pos, 1.5)
			task.wait(0.24)
			estrella(fin, 10, d.color, 0.4, 8)
			sonido("magia", fin, 1.8, 0.7)
		end,
		function(d)
			-- 1) una luz sale de tus manos y sube
			local cielo = d.punto + ARRIBA * 11
			Cine.oscurecer(d.punto, Color3.fromRGB(150, 170, 235), 2.8)
			aviso(d.punto, d.radio, 0.75, d.color2)
			local desde = centroDe(d) + ARRIBA * 2
			trazo({ desde, desde:Lerp(cielo, 0.3) + ARRIBA * 9, desde:Lerp(cielo, 0.75) + ARRIBA * 8, cielo }, 1.4, d.color, BLANCO, 0.42, 0.3)
			Dibujo.succion(cielo, 16, d.color, d.color2, 16, 0.7)
			sonido("ascenso", d.punto, 2.2)
			task.wait(0.5)
			estrella(cielo, 14, d.color, 0.3, 8)
			anillo(CFrame.new(cielo) * CFrame.Angles(0.4, 0, 0.2), 1, 20, 1.6, BLANCO, 0.4)
			task.wait(0.2)
			-- 2) nace el agujero negro: esfera negra con borde blanco y un disco inclinado de luz que gira
			local negra = esferaNegra(CFrame.new(cielo), 1, BLANCO)
			animar(negra, 0.25, { Size = Vector3.one * 9 }, Enum.EasingStyle.Back)
			local eje = parte(BLOQUE, Vector3.one, CFrame.new(cielo), NEGRO, LISO, 1)
			local colores = { d.color, d.color2, Color3.fromRGB(255, 230, 90), BLANCO }
			for i = 1, 11 do
				local r, a0 = 6.4 + (i % 6) * 1.6, i * 2.1
				local paso = 0.55 + (i % 3) * 0.25
				local mango = 4 / 3 * math.tan(paso / 4) * r
				local function nodo(a: number): Attachment
					return ancla(CFrame.Angles(0, a, 0) * CFrame.new(0, (i % 3 - 1) * 0.25, -r) * CFrame.Angles(0, math.pi, 0), eje)
				end
				local a, b, c = nodo(a0), nodo(a0 + paso), nodo(a0 + paso * 2)
				local color = colores[i % 4 + 1]
				viga(a, b, mango, mango, 0, 1.5, color, color)
				viga(b, c, mango, mango, 1.5, 0, color, BLANCO)
			end
			local inclinado = CFrame.new(cielo) * CFrame.Angles(math.rad(24), 0, math.rad(16))
			local dura = 1.42
			Dibujo.durante(dura, function(f)
				eje.CFrame = inclinado * CFrame.Angles(0, f * 15, 0)
			end)
			sonido("succion", d.punto, 0.8, 1.4)
			Dibujo.rocasFlotan(d.punto, Color3.fromRGB(84, 84, 100), 14, d.radio, 9, dura)
			for i = 1, 5 do
				rayo(cielo + azar:NextUnitVector() * 4.4, cielo + azar:NextUnitVector() * 13, colores[i % 4 + 1], 0.22, 0.25, 1.5)
				anillo(CFrame.new(d.punto + ARRIBA * 0.8), d.radio, 2, 1.2, if i % 2 == 0 then d.color2 else d.color, 0.3)
				Dibujo.succion(cielo, d.radio, d.color2, d.color, 7, 0.32)
				sacudir(0.35, d.punto)
				task.wait(0.27)
			end
			-- 3) se traga a sí mismo y explota en una estrella
			animar(negra, 0.1, { Size = Vector3.one * 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.1)
			negra:Destroy()
			eje:Destroy()
			Cine.impacto(d.punto, d.color)
			estrella(cielo, 30, d.color, 0.55, 8)
			estrella(cielo, 17, d.color2, 0.45, 8, 22)
			desvanecer(parte(BOLA, Vector3.one * 3, CFrame.new(cielo), BLANCO), 0.35, { Size = Vector3.one * 15 })
			for i, color in colores do
				anillo(CFrame.new(cielo) * CFrame.Angles(i * 0.6, i, 0), 2, d.radio * 1.25, 1.5, color, 0.5 + i * 0.05)
			end
			destello(cielo, d.color, 60, 0.6)
			sonido("retumbo", d.punto, 1)
			sonido("golpazo", d.punto, 0.9)
			sacudir(1.4, d.punto)
		end,
	},
}
Ataques.VFX = VFX

-- ===== Golpe básico de cerca de cada poder, con el arma que forma en la mano =====
local CERCA: { [string]: (Datos) -> () } = {
	Fuego = function(d) -- tajo que deja una lengua de fuego
		local lado = tajo(d, 8, 3)
		arco(mirando(d, 25 * lado), 9.4, -64 * lado, 92 * lado, 1, d.color2, BLANCO, 0.28)
		for i = -1, 1 do
			local p = centroDe(d) + (CFrame.Angles(0, i * 0.6, 0) * d.dir) * 7
			particulas(p, d.color, d.color2, 4 + d.rework * 2, 11, 1.4, 0.45, LLAMA, -10)
		end
		sonido("tajo", d.pos, 0.95)
		sonido("soplo", d.pos, 1.5, 0.5)
	end,
	Hielo = function(d) -- punzada que se quiebra en esquirlas
		task.wait(0.1)
		local c = centroDe(d)
		local fin = c + d.dir * d.alcance
		trazo({ c + d.dir * 2, c + d.dir * d.alcance * 0.6, fin }, 1.7, d.color, BLANCO, 0.03, 0.22, nil, function(f)
			return if f < 0.99 then 0.4 + f * 0.6 else 0
		end)
		astillas(fin - d.dir, d.color, d.color2, 4 + d.rework * 2, 4.5, 0.28, true)
		estrella(fin, 2.6 + d.rework, d.color2, 0.18, 8)
		particulas(fin, d.color2, BLANCO, 6, 8, 1.7, 0.6, HUMO)
		sonido("filo", d.pos, 1.7, 0.7)
		sonido("chasquido", d.pos, 1.5, 0.7)
	end,
	Rayo = function(d) -- la jabalina descarga en la punta
		task.wait(0.07)
		local c = centroDe(d)
		local fin = c + d.dir * d.alcance
		trazo({ c + d.dir * 2, c:Lerp(fin, 0.5), fin }, 1.1, BLANCO, d.color, 0.02, 0.16)
		rayo(c + d.dir * 2, fin, d.color, 0.5, 0.18)
		for _ = 0, d.rework + 1 do
			rayo(fin - d.dir * 2, fin + azar:NextUnitVector() * 4, d.color2, 0.18, 0.18, 0.6)
		end
		estrella(fin, 3 + d.rework, d.color2, 0.16, 4, azar:NextNumber(0, 90))
		sonido("chasquido", d.pos, 2, 0.7)
		sonido("filo", d.pos, 1.9, 0.5)
	end,
	Runas = function(d) -- puñetazo: onda de choque y piedras
		task.wait(0.12)
		local p = centroDe(d) + d.dir * 5.5
		anillo(atravesado(p, d.dir), 0.8, 5 + d.rework, 1.2, d.color, 0.28)
		anillo(atravesado(p + d.dir * 2, d.dir), 0.5, 3.4 + d.rework, 0.6, d.color2, 0.22)
		estrella(p, 4.6 + d.rework, d.color, 0.2, 8, azar:NextNumber(0, 45))
		escombros(p + d.dir * 2, Color3.fromRGB(72, 74, 86), 4 + d.rework * 2, 4)
		sonido("golpazo", d.pos, 1.5, 0.8)
		sonido("rocas", d.pos, 1.7, 0.4)
	end,
	Maldicion = function(d) -- corte con llamas verdes
		local lado = tajo(d, 8.2, 2.8)
		arco(mirando(d, 25 * lado), 9.6, -56 * lado, 94 * lado, 0.9, d.color2, d.color, 0.3)
		particulas(centroDe(d) + d.dir * 6.5, d.color, Color3.fromRGB(30, 70, 40), 10 + d.rework * 4, 9, 1.7, 0.6, LLAMA, -8)
		sonido("tajo", d.pos, 0.82)
		sonido("soplo", d.pos, 0.8, 0.5)
	end,
	Sombra = function(d)
		local lado = otroLado(d)
		task.wait(0.08)
		for i = -1, 1 do -- tres garras negras con filo violeta
			local base = mirando(d, 35 * lado) * CFrame.new(0, i * 1.7, 0)
			arco(base, 9, 62 * lado, -62 * lado, 1.7, NEGRO, d.color2, 0.28, 0)
			arco(base, 9.5, 62 * lado, -62 * lado, 0.55 + d.rework * 0.2, d.color, BLANCO, 0.26)
		end
		sonido("tajo", d.pos, 0.65)
	end,
	Cosmos = function(d) -- el disco deja tres órbitas de colores
		local lado = otroLado(d)
		task.wait(0.07)
		local base = mirando(d, 20 * lado)
		for i, color in { d.color, Color3.fromRGB(255, 230, 90), d.color2 } do
			arco(base * CFrame.new(0, (i - 2) * 0.75, 0), 9.4 - math.abs(i - 2) * 0.6, -86 * lado, 86 * lado, 1.2, color, BLANCO, 0.22 + i * 0.03)
		end
		estrella(centroDe(d) + d.dir * 8, 3.4 + d.rework, d.color2, 0.2, 4, 45)
		particulas(centroDe(d) + d.dir * 6, d.color2, d.color, 8 + d.rework * 3, 11, 0.8, 0.45)
		Dibujo.polvo(centroDe(d), 3)
		sonido("filo", d.pos, 1.5)
		sonido("magia", d.pos, 2.2, 0.3)
	end,
}

-- ===== El cuarto golpe seguido =====
-- Encima de lo suyo: dos cortes enormes cruzados (o un tiro con doble anillo) y cuadritos que salen disparados hacia adelante.
local PARTEN = { Martillo = true, Runas = true } -- éstos parten el piso
local function cierre(d: Datos, familia: string, forma: string, espera: number)
	task.wait(math.max(0, espera - 0.03))
	local c = centroDe(d)
	local tonos = { BLANCO, d.color2, d.color, d.color }
	if forma == "proyectil" then
		local boca = c + d.dir * 3
		for i = 0, 2 do
			anillo(atravesado(boca + d.dir * i * 1.8, d.dir), 0.8, 6 - i * 1.5, 0.9, if i == 1 then d.color2 else d.color, 0.32)
		end
		estrella(boca, 6, d.color2, 0.2, 8, azar:NextNumber(0, 45))
		Pixel.cubos(boca, 12, tonos, 30, 0.6, 0.55, { hacia = d.dir, abre = 0.8 })
	elseif forma == "linea" then
		local fin = c + d.dir * d.alcance
		trazo({ c + d.dir * 2, c:Lerp(fin, 0.6), fin }, 3, d.color, d.color2, 0.03, 0.26, nil, function(f)
			return if f < 0.99 then 0.5 + f * 0.5 else 0
		end)
		trazo({ c + d.dir * 2, c:Lerp(fin, 0.6), fin }, 0.9, BLANCO, BLANCO, 0.03, 0.22)
		for i = 1, 3 do
			anillo(atravesado(c:Lerp(fin, i * 0.28), d.dir), 0.6, 5.6 - i, 0.7, if i == 2 then d.color2 else d.color, 0.26 + i * 0.04)
		end
		estrella(fin, 6, d.color, 0.22, 8, azar:NextNumber(0, 45))
		Pixel.cubos(fin - d.dir * 2, 14, tonos, 36, 0.65, 0.55, { hacia = d.dir, abre = 0.45 })
	else
		-- un corte grande de su color y otro, fino y blanco, que lo cruza: se ve la equis sin tapar a los que pelean
		local radio = math.clamp(d.alcance * 0.95, 9, 15)
		mediaLuna(mirando(d, 42), radio, -92, 92, d.color, d.color2, 2.4, 0.24)
		arco(mirando(d, -42), radio - 0.8, 96, -96, 0.8, BLANCO, d.color2, 0.3)
		anillo(CFrame.new(c.X, 0.6, c.Z), 2, radio, 0.7, d.color, 0.3)
		Pixel.cubos(c + d.dir * radio * 0.6, 18, tonos, 40, 0.75, 0.62, { hacia = d.dir + ARRIBA * 0.25, abre = 0.6 })
		if PARTEN[familia] then
			local p = c + d.dir * radio * 0.55
			grietas(p, 9, d.color, 8)
			escombros(p, Color3.fromRGB(78, 74, 84), 8, 7)
		end
	end
	sonido("golpazo", c, 1.25, 0.7)
	sonido("filo", c, 0.75, 0.8)
	sacudir(0.45, c)
end

-- ===== Reworks =====
-- Remate del Rework II: cada reliquia termina a su manera.
local REMATES: { [string]: (Vector3, Color3, Color3, Vector3) -> () } = {
	Espada = function(p, c1, c2, dir)
		for i, giro in { 50, -50 } do
			mediaLuna(CFrame.lookAt(p + ARRIBA * 2, p + ARRIBA * 2 + dir) * CFrame.Angles(0, 0, math.rad(giro)), 9, -85, 85, if i == 1 then c1 else BLANCO, c2, 3.4, 0.35)
		end
		Dibujo.chispaX(p + ARRIBA * 2, c2, 12)
		sonido("filo", p, 0.6, 1.5)
	end,
	Lanza = function(p, c1, c2, dir)
		for i = 0, 7 do -- corona de lanzas que caen a la vez (ninguna justo delante de quien ataca)
			local a = math.atan2(dir.Z, dir.X) + (i + 0.5) / 8 * math.pi * 2
			local fuera = Vector3.new(math.cos(a), 0, math.sin(a))
			lanzaCae(Vector3.new(p.X, 0, p.Z) + fuera * 6, 30, fuera * 9, 14, c1, c2, 0.14, i % 2 == 1)
		end
		sello(p, 9, c1, c2, 0.4, false)
		sonido("choque", p, 1.3)
	end,
	Martillo = function(p, c1, c2)
		grietas(p, 14, c2, 10)
		for i = 0, 6 do -- géiseres de lava
			local a = i / 7 * math.pi * 2
			local base = Vector3.new(p.X + math.cos(a) * 7, 0, p.Z + math.sin(a) * 7)
			desvanecer(parte(CILINDRO, Vector3.new(2, 3, 3), CFrame.new(base) * DE_PIE, if i % 2 == 0 then c1 else c2, NEON, 0.1), 0.55, { Size = Vector3.new(22, 0.6, 0.6), CFrame = CFrame.new(base + ARRIBA * 11) * DE_PIE })
		end
		sonido("explosion", p, 0.6)
	end,
	Alba = function(p, c1, c2)
		Dibujo.columna(p, 2, 60, c1, c2, 0.6)
		estrella(p + ARRIBA * 5, 18, c2, 0.4, 4)
		sol(CFrame.new(p + ARRIBA * 0.4), 12, c1, c2, 0.6, 12)
		plumas(p + ARRIBA * 6, 14, 8, BLANCO)
		sonido("angel", p, 1.3)
		sonido("golpazo", p, 1.1)
	end,
	Arco = function(p, c1, c2)
		-- el ojo de Ra se abre y dispara en todas direcciones
		local ojo = p + ARRIBA * 6
		for _, k in { 1, -1 } do
			trazo({ ojo - Vector3.new(7, 0, 0), ojo + ARRIBA * k * 3, ojo + Vector3.new(7, 0, 0) }, 1.4, c1, c2, 0.05, 0.5)
		end
		desvanecer(parte(BOLA, Vector3.one * 3.4, CFrame.new(ojo), c1), 0.5)
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			local fin = Vector3.new(p.X + math.cos(a) * 14, 0.6, p.Z + math.sin(a) * 14)
			trazo({ ojo, ojo:Lerp(fin, 0.5), fin }, 1.2, BLANCO, c1, 0.06, 0.35)
			anillo(CFrame.new(fin), 0.4, 3, 0.6, c2, 0.35)
		end
		sonido("propulsor", p, 1.3)
	end,
	Guadana = function(p, c1, c2, dir)
		for _, giro in { 62, -62 } do
			local base = CFrame.lookAt(p + ARRIBA * 3, p + ARRIBA * 3 + dir) * CFrame.Angles(0, 0, math.rad(giro))
			arco(base, 12, -110, 110, 5, NEGRO, c1, 0.45, 0)
			arco(base, 14, -105, 105, 1.3, c1, c2, 0.45)
		end
		Dibujo.humareda(p, Color3.fromRGB(26, 16, 34), 14, 22, 4, 1, 4)
		sonido("filo", p, 0.5, 1.6)
	end,
	Dragon = function(p, c1, c2)
		local cabeza = Dibujo.piezasDragon(5, c1, c2)
		local pie = Vector3.new(p.X, 0.5, p.Z)
		Dibujo.espiral(pie, 6, 30, 1.5, 2.6, c1, c2, 0.3, 0.45)
		Dibujo.durante(0.4, function(f)
			local a, r = f * 1.5 * math.pi * 2, 6 * (1 - f * 0.35)
			local q = pie + Vector3.new(math.cos(a) * r, 30 * f, math.sin(a) * r)
			Dibujo.colocar(cabeza, CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0.9, math.cos(a))))
		end)
		task.delay(0.4, function()
			for _, q in cabeza do
				desvanecer(q.p, 0.35, { CFrame = q.p.CFrame + ARRIBA * 9 })
			end
		end)
		sonido("leon", p, 0.55, 1.5)
	end,
	Fuego = function(p, c1, c2)
		-- fénix: cuerpo y alas que suben
		local base = CFrame.new(p + ARRIBA * 3)
		for _, lado in { -1, 1 } do
			for k = 0, 5 do
				local cf = base * CFrame.new(lado * (1.5 + k * 1.5), math.sin(k * 0.6) * 3, 0) * CFrame.Angles(0, 0, lado * math.rad(28 - k * 6))
				desvanecer(parte(BLOQUE, Vector3.new(2, 4.6 - k * 0.5, 0.5), cf, if k % 2 == 0 then c1 else c2, NEON, 0.1), 0.75, { CFrame = cf + ARRIBA * 15, Size = Vector3.new(1, 1, 0.2) })
			end
		end
		desvanecer(parte(BLOQUE, Vector3.new(1.8, 7, 1.8), base, c2), 0.75, { CFrame = base + ARRIBA * 17 })
		particulas(p + ARRIBA * 2, c1, c2, 40, 30, 3, 0.9, LLAMA, -20)
		sonido("chillido", p, 0.9)
		sonido("explosion", p, 1.4)
	end,
	Hielo = function(p, c1, c2)
		for i = 0, 11 do -- flor de cristal
			local a = i / 12 * math.pi * 2
			local capa = i % 2
			local base = CFrame.new(p.X, 0, p.Z) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-28 - capa * 24), 0, 0)
			local x = parte(BLOQUE, Vector3.new(2.2, 0.5, 0.9), base, c1:Lerp(c2, capa), Enum.Material.Glass, 0.1)
			animar(x, 0.14, { Size = Vector3.new(2.2, 12 - capa * 3, 0.9), CFrame = base * CFrame.new(0, 6 - capa * 1.5, 0) }, Enum.EasingStyle.Back)
			luego(0.75, x, 0.4)
		end
		particulas(p + ARRIBA * 2, c2, c1, 24, 26, 2.4, 0.9, HUMO)
		sonido("hielo", p, 0.8, 1.6)
	end,
	Rayo = function(p, c1, c2)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local q = p + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8)
			rayo(q + ARRIBA * 60, q, c1, 0.7, 0.4)
			rayo(q, p, c2, 0.4, 0.4)
		end
		estrella(p + ARRIBA * 3, 18, c1, 0.4, 8)
		destello(p + ARRIBA * 3, c1, 55, 0.35)
		sonido("trueno", p, 1.4)
	end,
	Runas = function(p, c1, c2)
		sello(p, 11, c1, c2, 0.45, true)
		escombros(p, Color3.fromRGB(66, 68, 82), 10, 9)
		Dibujo.rocasFlotan(p, Color3.fromRGB(66, 68, 82), 8, 10, 10, 0.5)
		sonido("rocas", p, 0.9, 1.4)
	end,
	Maldicion = function(p, c1, c2)
		for i = 0, 5 do -- almas que salen en espiral
			local a = i / 6 * math.pi * 2
			local desde = CFrame.new(p + ARRIBA * 2) * CFrame.Angles(0, a, 0)
			for _, q in Dibujo.piezasCalavera(2.6, c1) do
				q.p.CFrame = desde * q.cf
				desvanecer(q.p, 0.8, { CFrame = desde * CFrame.new(0, 7, -10) * q.cf })
			end
			desvanecer(parte(BOLA, Vector3.one * 2.5, desde, Color3.fromRGB(226, 226, 205), LISO), 0.8, { CFrame = desde * CFrame.new(0, 7, -10) })
		end
		particulas(p + ARRIBA * 2, c1, c2, 30, 26, 2.6, 0.9, LLAMA)
		sonido("chillido", p, 0.7)
	end,
	Sombra = function(p, c1, c2)
		local centro = p + ARRIBA * 5
		desvanecer(parte(BOLA, Vector3.one * 13, CFrame.new(centro), NEGRO, LISO, 0.05), 0.5, { Size = Vector3.one })
		Dibujo.succion(centro, 16, c1, c2, 16, 0.45) -- todo se curva hacia el agujero
		for i = 0, 3 do
			arco(CFrame.new(centro) * CFrame.Angles(i * 0.7, i, 0.3), 8, 0, 300, 1.6, c1, BLANCO, 0.45)
		end
		aro(p + ARRIBA, c1, 14, 0.5, 3)
		sonido("succion", p, 0.7, 1.6)
	end,
	Cosmos = function(p, c1, c2)
		local centro = p + ARRIBA * 9
		local negra = esferaNegra(CFrame.new(centro), 1, BLANCO) -- un agujero negro que se abre y se cierra en una estrella
		animar(negra, 0.16, { Size = Vector3.one * 6 }, Enum.EasingStyle.Back)
		task.delay(0.24, function()
			animar(negra, 0.12, { Size = Vector3.one * 0.3 })
		end)
		Debris:AddItem(negra, 0.38)
		for i, color in { c1, c2, Color3.fromRGB(255, 230, 90) } do
			anillo(CFrame.new(centro) * CFrame.Angles(i * 0.55 - 1.1, 0, 0.3 * i), 2, 15, 1.1, color, 0.6)
		end
		task.delay(0.3, estrella, centro, 20, c1, 0.4, 8, 22)
		sonido("golpazo", p, 0.8)
		sonido("magia", p, 1.1)
	end,
}

local function colores(familia: string, rareza: number): (Color3, Color3)
	local f = Habilidades.Familias[familia]
	-- las reliquias muy raras cambian el color del efecto
	return f.color, if rareza >= 5 then Botin.Rarezas[rareza].color else f.color2
end

function Ataques.remate(familia: string, rareza: number, pos: Vector3, dir: Vector3)
	local fn = REMATES[familia]
	if fn then
		local c1, c2 = colores(familia, rareza)
		local suelo = Vector3.new(pos.X, 0.6, pos.Z)
		Cine.impacto(suelo, c1)
		destello(suelo + ARRIBA * 3, c1, 45, 0.45, 0.35)
		onda(suelo + ARRIBA * 2.6, c1, Config.Reliquia.RadioRemate, 0.45)
		fn(suelo, c1, c2, dir)
		sacudir(0.9, suelo)
	end
end

-- `cerca`: es el golpe básico de un poder con su arma. `combo`: qué golpe seguido es (1 a 4).
function Ataques.habilidad(familia: string, indice: number, rareza: number, pos: Vector3, dir: Vector3, punto: Vector3, largo: number, quien: Model?, rework: number, propio: boolean, cerca: boolean?, combo: number?)
	local f = Habilidades.Familias[familia]
	local fn = if cerca then CERCA[familia] else VFX[familia] and VFX[familia][indice]
	if not f or not fn then
		return
	end
	local h = if cerca and f.cerca then f.cerca else f.habilidades[indice]
	local area = Config.areaRework(rework)
	local color, color2 = colores(familia, rareza)
	if rareza >= 5 and indice > 1 then
		aro(pos - ARRIBA * 2, color2, 9, 0.45, 0.4)
	end
	if indice == 4 or (rework > 0 and indice > 1) then -- cámara de cine sólo para quien ataca
		Cine.cargar(propio, color, h.retraso or 0.1, indice == 4)
		if indice == 4 and h.forma ~= "proyectil" and familia ~= "Cosmos" then
			task.delay(h.retraso or 0, Cine.impacto, if h.forma == "area" then punto else pos, color)
		end
	end
	if rework >= 1 then -- despierta: sello bajo los pies, cintas alrededor del cuerpo y más chispas
		if indice > 1 then
			local quieto = h.forma ~= "embestida" -- al embestir la cámara atraviesa lo que quede atrás
			sello(pos, 5 + rework * 1.5, color, color2, 0.45, quieto and rework >= 2)
			destello(pos, color, 30, 0.4, 0.35) -- suave: el protagonista es el ataque
			for i = 1, rework do
				Dibujo.espiral(Vector3.new(pos.X, pos.Y - 2.6, pos.Z), 3.4 + i, 8 + i * 2, 1.2, 0.9, color, color2, 0.18, 0.28, i * math.pi)
			end
			if quieto then
				astillas(pos, color, color2, 4 + rework * 3, 7 + rework * 2, 0.35, true)
			end
		else
			particulas(pos + dir * 3, color, color2, 5 + rework * 4, 16, 1.2, 0.35)
		end
	end
	if h.forma == "proyectil" and Habilidades.Familias[familia].tipo == "poder" and familia ~= "Runas" then -- fogonazo en la mano
		task.delay(h.retraso or 0, function()
			local boca = pos + dir * 3
			anillo(atravesado(boca, dir), 0.5, 2.6 + indice + rework, 0.6, color, 0.24)
			estrella(boca, 3 + indice, color2, 0.16, 4, azar:NextNumber(0, 90))
		end)
	end
	local fuerte = combo == Config.Combo.Golpes
	local crece = area * (if fuerte then Config.Combo.Area else 1)
	local d: Datos = {
		pos = pos, dir = dir, punto = Vector3.new(punto.X, 0.5, punto.Z), largo = largo, color = color, color2 = color2,
		radio = h.radio * crece, alcance = if h.forma == "cono" then h.alcance * crece else h.alcance, quien = quien, rework = rework, combo = combo or 1,
	}
	task.spawn(fn, d)
	if fuerte then
		task.spawn(cierre, d, familia, h.forma, h.retraso or 0.1)
	end
end

-- ===== Proyectiles =====
type Vuelo = {
	cuerpo: BasePart, dir: Vector3, velocidad: number, queda: number, giro: number, gira: boolean, extras: { Dibujo.Pieza },
	cadena: { BasePart }?, -- cuerpo del dragón: bolas que siguen a la cabeza ondulando
	chispea: Color3?, -- suelta rayitos mientras vuela
}
local vuelos: { [number]: Vuelo } = {}

-- Media luna fija a una pieza (la que vuela).
local function lunaEn(p: BasePart, radio: number, grados: number, grosor: number, c0: Color3, c1: Color3, luz: number?)
	local n = 4
	local paso = math.rad(grados * 2) / n
	local mango = 4 / 3 * math.tan(paso / 4) * radio
	local anclas = {}
	for i = 0, n do
		anclas[i + 1] = ancla(CFrame.new(0, 0, radio * 0.55) * CFrame.Angles(0, -math.rad(grados) + paso * i, 0) * CFrame.new(0, 0, -radio) * CFrame.Angles(0, math.pi, 0), p)
	end
	for i = 1, n do
		viga(anclas[i], anclas[i + 1], mango, mango, math.sin((i - 1) / n * math.pi) * grosor, math.sin(i / n * math.pi) * grosor, c0, c1, luz)
	end
end

-- Aro que acompaña a una pieza (plano XZ de `base`).
local function aroEn(p: BasePart, base: CFrame, radio: number, ancho: number, color: Color3)
	local anclas = {}
	for i = 0, 3 do
		anclas[i + 1] = ancla(base * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -radio) * CFrame.Angles(0, math.pi, 0), p)
	end
	for i = 1, 4 do
		viga(anclas[i], anclas[i % 4 + 1], 0.5523 * radio, 0.5523 * radio, ancho, ancho, color, color)
	end
end

function Ataques.proyectil(id: number, familia: string, pos: Vector3, dir: Vector3, velocidad: number, alcance: number, tam: number, rework: number)
	local f = Habilidades.Familias[familia]
	local d = math.clamp(tam * 0.75, 1.6, 6) * (1 + rework * 0.15)
	local luna = familia == "Espada" or familia == "Guadana"
	local dragon, flecha = familia == "Dragon", familia == "Arco"
	local color = if familia == "Guadana" then f.color2 elseif familia == "Maldicion" then Color3.fromRGB(226, 226, 205) elseif familia == "Runas" then Color3.fromRGB(70, 72, 86) else f.color
	local material = if familia == "Maldicion" then LISO elseif familia == "Runas" then PIEDRA else NEON
	local tamano = if luna then Vector3.new(3, 0.3, 0.6) elseif flecha then Vector3.new(0.35, 0.35, 5) elseif familia == "Hielo" then Vector3.new(d * 0.5, d * 0.5, d * 2.3) else Vector3.one * d
	local p = if familia == "Sombra" then esferaNegra(CFrame.lookAt(pos, pos + dir), d, f.color2)
		else parte(if luna or flecha or familia == "Runas" or familia == "Hielo" then BLOQUE else BOLA, tamano, CFrame.lookAt(pos, pos + dir), color, material, if dragon then 0.4 else 0)
	local extras: { Dibujo.Pieza } = {}
	local cadena: { BasePart }? = nil
	if familia == "Maldicion" then
		extras = Dibujo.piezasCalavera(d, f.color)
	elseif familia == "Runas" then
		for _, t in { Vector3.new(1.06, 0.26, 1.06), Vector3.new(0.26, 1.06, 1.06), Vector3.new(1.06, 1.06, 0.26) } do
			table.insert(extras, { p = parte(BLOQUE, t * d, p.CFrame, f.color), cf = CFrame.new() })
		end
	elseif familia == "Espada" then
		lunaEn(p, 10, 72, 3, f.color, f.color2)
		lunaEn(p, 10.8, 66, 0.9, BLANCO, BLANCO)
	elseif familia == "Guadana" then
		lunaEn(p, 9, 100, 4, NEGRO, Color3.fromRGB(50, 14, 74), 0)
		lunaEn(p, 10.4, 96, 1.3, f.color, f.color2)
	elseif flecha then
		for _, k in { -1, 1 } do
			table.insert(extras, { p = parte(BLOQUE, Vector3.new(0.2, 0.2, 1.7), p.CFrame, f.color2), cf = CFrame.new(k * 0.5, 0, -2) * CFrame.Angles(0, k * 0.6, 0) })
		end
	elseif dragon then
		extras = Dibujo.piezasDragon(d * 1.05, f.color, f.color2)
		local lista: { BasePart } = {}
		for i = 1, 13 do
			local t = d * (0.86 - i * 0.05)
			lista[i] = parte(BOLA, Vector3.one * t, p.CFrame, if i % 3 == 0 then f.color2 else f.color, NEON, 0.15)
		end
		cadena = lista
	elseif familia == "Cosmos" then
		for i = 0, 1 do -- estrella fugaz: dos rombos cruzados
			table.insert(extras, { p = parte(BLOQUE, Vector3.new(d * 0.35, d * 0.35, d * 2.4), p.CFrame, if i == 0 then f.color2 else BLANCO), cf = CFrame.Angles(0, i * math.pi / 2, 0) })
		end
	elseif familia == "Sombra" then -- esfera negra con borde de luz y dos aros cruzados
		table.insert(extras, { p = parte(BOLA, Vector3.one * d * 1.3, p.CFrame, f.color, NEON, 0.85), cf = CFrame.new() })
		aroEn(p, CFrame.Angles(math.rad(62), 0, 0), d * 0.82, d * 0.12, f.color2)
		aroEn(p, CFrame.Angles(math.rad(62), math.rad(80), 0), d * 0.68, d * 0.07, BLANCO)
	elseif familia == "Hielo" then -- estaca con dos astillas al lado
		for _, k in { -1, 1 } do
			table.insert(extras, { p = parte(BLOQUE, Vector3.new(d * 0.28, d * 0.28, d * 1.3), p.CFrame, f.color2, Enum.Material.Glass, 0.15), cf = CFrame.new(k * d * 0.5, 0, d * 0.5) * CFrame.Angles(0, k * 0.25, 0.8) })
		end
	elseif familia == "Rayo" then
		aroEn(p, CFrame.Angles(math.rad(90), 0, 0), d * 0.95, d * 0.14, f.color2)
	end
	if rework >= 1 then -- cristales que giran con el proyectil
		for i = 1, rework * 2 do
			local a = i / (rework * 2) * math.pi * 2
			table.insert(extras, { p = parte(BLOQUE, Vector3.one * 0.7, p.CFrame, f.color2), cf = CFrame.new(math.cos(a) * (d * 0.8 + 0.6), math.sin(a) * (d * 0.8 + 0.6), 0) })
		end
	end
	local medio = if luna then Vector3.new(7, 0, 0) else Vector3.new(0, math.max(0.4, d / 2), 0)
	local a0, a1 = ancla(CFrame.new(medio), p), ancla(CFrame.new(-medio), p)
	local cola = Instance.new("Trail")
	cola.Attachment0, cola.Attachment1 = a0, a1
	cola.Color = ColorSequence.new(f.color, f.color2)
	cola.Transparency = NumberSequence.new(0.2, 1)
	cola.WidthScale = NumberSequence.new(1, if luna then 0.6 else 0)
	cola.Lifetime = if flecha then 0.16 else 0.28
	cola.LightEmission = 0.8
	cola.FaceCamera = not luna
	cola.Parent = p
	local l = Instance.new("PointLight")
	l.Color = f.color
	l.Range = 14 + tam
	l.Brightness = 3
	l.Parent = p
	if familia == "Fuego" or familia == "Maldicion" then
		local fuego = Instance.new("Fire")
		fuego.Size = d * 1.6
		fuego.Color = f.color
		fuego.SecondaryColor = f.color2
		fuego.Parent = p
	end
	vuelos[id] = {
		cuerpo = p, dir = dir, velocidad = velocidad, queda = alcance + 10, giro = 0, extras = extras, cadena = cadena,
		gira = not luna and not dragon and not flecha and familia ~= "Maldicion",
		chispea = if familia == "Rayo" then f.color else nil,
	}
end

function Ataques.terminar(id: number)
	local v = vuelos[id]
	if v then
		vuelos[id] = nil
		v.cuerpo:Destroy()
		for _, q in v.extras do
			q.p:Destroy()
		end
		for _, p in v.cadena or {} do
			desvanecer(p, 0.3)
		end
	end
end

function Ataques.iniciar()
	RunService.PreRender:Connect(function(dt)
		for id, v in vuelos do
			local avance = v.velocidad * dt
			v.queda -= avance
			v.giro += dt * 14
			local pos = v.cuerpo.Position + v.dir * avance
			local cf = CFrame.lookAt(pos, pos + v.dir) * CFrame.Angles(0, 0, if v.gira then v.giro else 0)
			v.cuerpo.CFrame = cf
			local cadena = v.cadena
			if cadena then -- serpentea: la cabeza mira hacia donde va la onda
				local function onda(k: number): Vector3
					local fuerza = math.min(1, 0.35 + k * 0.09)
					return Vector3.new(math.sin(v.giro * 0.8 - k * 0.62) * 2.6 * fuerza, math.cos(v.giro * 0.55 - k * 0.5) * 1.5 * fuerza, k * 2.3)
				end
				Dibujo.colocar(v.extras, CFrame.lookAt(cf * onda(0), cf * (onda(-0.6) - Vector3.new(0, 0, 1))))
				for k, p in cadena do
					p.CFrame = CFrame.new(cf * onda(k))
				end
			else
				Dibujo.colocar(v.extras, cf)
			end
			if v.chispea and azar:NextNumber() < dt * 16 then
				rayo(pos, pos - v.dir * 3 + azar:NextUnitVector() * 3.4, v.chispea, 0.1, 0.12, 0.8)
			end
			if v.queda <= 0 then
				Ataques.terminar(id)
			end
		end
	end)
end

return Ataques
