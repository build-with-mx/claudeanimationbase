--!strict
-- Herramientas para levantar el mundo con piezas. Las usan Mapa y los escenarios de los jefes.
local Imagenes = require(game:GetService("ReplicatedStorage").Compartido.Imagenes)

local Obra = {}

Obra.Color = {
	Piedra = Color3.fromRGB(168, 158, 136),
	PiedraOscura = Color3.fromRGB(120, 112, 98),
	Arenisca = Color3.fromRGB(205, 182, 135),
	Musgo = Color3.fromRGB(78, 108, 52),
	Oro = Color3.fromRGB(255, 186, 70),
	Quemada = Color3.fromRGB(82, 62, 60),
}
local BLANCO, NEGRO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

-- Los lugares apartados se cruzan tocando una pieza allá en el mapa y otra adentro (ver Viajes).
export type Afuera = { entra: BasePart, vuelta: CFrame } -- la que se toca para ir, y dónde apareces al volver
export type Adentro = { sale: BasePart, llegada: CFrame } -- la que se toca para volver, y dónde caes al llegar

local carpeta: Folder
-- Todo lo que se construya desde ahora va a esta carpeta.
function Obra.en(f: Folder)
	carpeta = f
end

-- Lo que se levante dentro de `f` queda marcado para que cada pantalla lo cubra con piezas de pixel art (client/Paisaje). `que`: con
-- cuáles; `cf`: dónde se apoyan; `mas`: cuánto crecen (o las medidas que pida ese traje); `luz`: color de sus símbolos encendidos.
-- Los bloques siguen siendo los que chocan, y los que se ven si ese modelo no llega.
local vistiendo: number? = nil
local guia: Part? = nil
local grupo, trajes = 0, 0
function Obra.traje(que: string, cf: CFrame, mas: Vector3, luz: Color3?, f: () -> ())
	local fuera, guiaFuera = vistiendo, guia -- uno puede llevar otro adentro
	grupo += 1
	vistiendo, guia = grupo, nil
	f()
	local g = guia
	vistiendo, guia = fuera, guiaFuera
	if g then
		trajes += 1
		g:SetAttribute("Traje", que)
		g:SetAttribute("TrajeEn", cf)
		g:SetAttribute("TrajeMas", mas)
		g:SetAttribute("TrajeLuz", luz)
	end
end
-- Cuántos van: cada pantalla sabe así si ya le llegaron todos.
function Obra.trajes(): number
	return trajes
end

function Obra.pieza(nombre: string, tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if vistiendo then
		p:SetAttribute("Cubre", vistiendo)
		guia = guia or p
	end
	p.Parent = carpeta
	return p
end

-- Algo que no es un bloque (una escalera de tubos, por ejemplo) va a la misma carpeta.
function Obra.poner(p: BasePart)
	p.Parent = carpeta
end

-- Sólo se ve: ni estorba, ni frena proyectiles, ni gasta física.
function Obra.adorno(p: Part): Part
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

-- De pie; `alto` es lo que mide hacia arriba.
function Obra.cilindro(nombre: string, diametro: number, alto: number, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Obra.pieza(nombre, Vector3.new(alto, diametro, diametro), cf * CFrame.Angles(0, 0, math.rad(90)), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Obra.bola(nombre: string, diametro: number, donde: Vector3, color: Color3, material: Enum.Material): Part
	local p = Obra.pieza(nombre, Vector3.one * diametro, CFrame.new(donde), color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Rampa: baja hacia adelante (-Z) y su cara alta y vertical queda atrás (+Z).
function Obra.cuna(nombre: string, tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Obra.pieza(nombre, tam, cf, color, material)
	p.Shape = Enum.PartType.Wedge
	return p
end

-- Palo redondo entre dos puntos: ramas, lanzas, vigas, cuerdas.
function Obra.barra(nombre: string, a: Vector3, b: Vector3, grosor: number, color: Color3, material: Enum.Material): Part
	local d = b - a
	local arriba = if math.abs(d.Unit.Y) > 0.98 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	local p = Obra.pieza(nombre, Vector3.new(d.Magnitude, grosor, grosor), CFrame.lookAt(a:Lerp(b, 0.5), b, arriba) * CFrame.Angles(0, math.rad(90), 0), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Curva suave que pasa por todos los puntos; `pasos` tramos entre cada dos.
function Obra.curva(puntos: { Vector3 }, pasos: number): { Vector3 }
	local n = #puntos
	local lista = { puntos[1] }
	for i = 1, n - 1 do
		local p0, p1, p2, p3 = puntos[math.max(1, i - 1)], puntos[i], puntos[i + 1], puntos[math.min(n, i + 2)]
		for k = 1, pasos do
			local t = k / pasos
			table.insert(lista, ((p1 * 2) + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t * t * t) * 0.5)
		end
	end
	return lista
end

-- Tubo que sigue unos puntos y cambia de grosor: raíces, lianas, cuernos, cadenas gruesas. Devuelve sus piezas.
function Obra.tubo(nombre: string, puntos: { Vector3 }, grosor0: number, grosor1: number, color: Color3, material: Enum.Material): { Part }
	local lista = {}
	local n = #puntos - 1
	for i = 1, n do
		local g = grosor0 + (grosor1 - grosor0) * ((i - 0.5) / n)
		table.insert(lista, Obra.barra(nombre, puntos[i], puntos[i + 1], g, color, material))
		if i < n and g > 1.5 then -- tapa el codo
			table.insert(lista, Obra.bola(nombre, grosor0 + (grosor1 - grosor0) * (i / n), puntos[i + 1], color, material))
		end
	end
	return lista
end

local FUERZA = 0.55 -- baja todas las luces del mapa a la vez: a más, el piso junto al fuego se vuelve una mancha naranja
function Obra.luz(p: Instance, color: Color3, rango: number, brillo: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = rango
	l.Brightness = brillo * FUERZA
	l.Parent = p
	return l
end

-- Siempre arde hacia el cielo, aunque la pieza esté girada (un cilindro de pie lo está: su +Y queda acostado).
function Obra.fuego(p: Part, color: Color3, tamano: number)
	local base = Instance.new("Attachment")
	base.Name = "Fuego"
	base.CFrame = p.CFrame.Rotation:Inverse()
	base.Parent = p
	local lado = tamano * 1.3
	local e = Imagenes.fuego(color, lado)
	if e then
		local baja = 0
		if p.Shape == Enum.PartType.Ball then -- esa bola hacía de llama: ya no hace falta
			p.Transparency = 1
			baja = p.Size.Y * 0.4
		end
		base.CFrame *= CFrame.new(0, lado * Imagenes.ALTO_FUEGO - baja, 0)
		e:SetAttribute("Lado", lado)
		e:AddTag("Llama") -- cada pantalla la aclara si le queda pegada a la cámara (client/Despeje)
		e.Parent = base
		return
	end
	local f = Instance.new("Fire")
	f.Color = color
	f.SecondaryColor = color:Lerp(BLANCO, 0.35)
	f.Size = tamano
	f.Heat = tamano + 2
	f.Parent = base
end

-- Tazón de piedra con fuego.
function Obra.brasero(cf: CFrame, color: Color3)
	Obra.traje("Pebetero", cf, Vector3.new(1.2, 0.95, 1.2), nil, function()
		Obra.cilindro("Brasero", 3, 4, cf * CFrame.new(0, 2, 0), Obra.Color.PiedraOscura, Enum.Material.Slate)
		Obra.cilindro("Brasero", 6, 1.8, cf * CFrame.new(0, 4.8, 0), Color3.fromRGB(70, 56, 46), Enum.Material.Metal)
	end)
	local llama = Obra.adorno(Obra.cilindro("Llama", 4.6, 0.6, cf * CFrame.new(0, 5.7, 0), color, Enum.Material.Neon))
	Obra.luz(llama, color, 34, 1.8)
	Obra.fuego(llama, color, 8)
end

export type Nube = {
	color: Color3, color2: Color3?, -- al nacer y al desaparecer
	tamano: number, tamano2: number?,
	vida: number, rapidez: number, porSegundo: number,
	clara: number?, -- transparencia en su mejor momento (0 = sólida)
	brilla: number?, -- 0 = humo o polvo, 1 = luz
	cae: number?, -- negativo baja, positivo sube
	abre: number?, -- grados que se abre hacia los lados
	dibujo: string?, -- humo si no se dice (ver Compartido/Imagenes)
}
-- Humo, chispas, luciérnagas, polvo… Sale de todo el volumen de la pieza y se va hacia su cara de arriba.
function Obra.nube(p: BasePart, d: Nube): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	local propia = Imagenes.poner(e, d.dibujo or "Humo")
	e.Color = ColorSequence.new(d.color, d.color2 or d.color)
	e.Size = NumberSequence.new(d.tamano, d.tamano2 or d.tamano)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, d.clara or 0), NumberSequenceKeypoint.new(0.7, d.clara or 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(d.vida * 0.7, d.vida)
	e.Speed = NumberRange.new(d.rapidez * 0.5, d.rapidez)
	e.Rate = d.porSegundo
	e.LightEmission = d.brilla or 0
	e.LightInfluence = if (d.brilla or 0) > 0.4 then 0 else 1
	e.Acceleration = Vector3.new(0, d.cae or 0, 0)
	e.SpreadAngle = Vector2.new(d.abre or 20, d.abre or 20)
	e.Rotation = if propia then NumberRange.new(0) else NumberRange.new(0, 360)
	if p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then -- los cilindros van girados por dentro: su cara de arriba es otra
		local arriba = -math.huge
		for _, cara in { Enum.NormalId.Top, Enum.NormalId.Bottom, Enum.NormalId.Right, Enum.NormalId.Left, Enum.NormalId.Front, Enum.NormalId.Back } do
			local y = p.CFrame:VectorToWorldSpace(Vector3.FromNormalId(cara)).Y
			if y > arriba + 0.01 then
				arriba, e.EmissionDirection = y, cara
			end
		end
	end
	e.Parent = p
	return e
end

-- Pieza invisible que sólo sirve para que salgan partículas o luz de ahí.
function Obra.vacio(nombre: string, tam: Vector3, cf: CFrame): Part
	local p = Obra.adorno(Obra.pieza(nombre, tam, cf, BLANCO, Enum.Material.SmoothPlastic))
	p.Transparency = 1
	p.CastShadow = false
	return p
end

-- Cortina que cae sin parar (agua, lava, arena): se mueve sola y siempre se ve de frente.
function Obra.caida(nombre: string, arriba: Vector3, abajo: Vector3, ancho: number, color: Color3, brilla: number, rapidez: number): Part
	local p = Obra.vacio(nombre, Vector3.one, CFrame.new(arriba))
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = abajo - arriba
	a.Parent, b.Parent = p, p
	for i, capa in { { 1, 0.15, 14, 1 }, { 0.55, 0.35, 9, 1.5 } } do
		local v = Instance.new("Beam")
		v.Attachment0, v.Attachment1 = a, b
		v.Width0, v.Width1 = ancho * capa[1], ancho * capa[1] * 1.15
		v.Color = ColorSequence.new(if i == 1 then color else color:Lerp(BLANCO, 0.5))
		v.Transparency = NumberSequence.new(capa[2])
		v.LightEmission = brilla
		v.LightInfluence = 1 - brilla
		v.Texture = "rbxasset://textures/particles/smoke_main.dds"
		v.TextureMode = Enum.TextureMode.Wrap
		v.TextureLength = capa[3]
		v.TextureSpeed = rapidez * capa[4]
		v.FaceCamera = true
		v.Segments = 1
		v.ZOffset = i * 0.2
		v.Parent = p
	end
	return p
end

-- Bandera colgada con el símbolo del sol. Cada capa sobresale un poco más que la anterior para que no parpadeen.
function Obra.estandarte(cf: CFrame, tela: Color3, dibujo: Color3)
	local adorno, pieza = Obra.adorno, Obra.pieza
	adorno(pieza("Tela", Vector3.new(6, 15, 0.4), cf, tela, Enum.Material.Fabric))
	adorno(pieza("Tela", Vector3.new(3, 3, 0.4), cf * CFrame.new(0, -7.6, 0) * CFrame.Angles(0, 0, math.rad(45)), tela, Enum.Material.Fabric))
	adorno(pieza("Emblema", Vector3.new(0.5, 11, 0.55), cf, dibujo, Enum.Material.Neon))
	for _, giro in { 0, 45 } do
		adorno(pieza("Emblema", Vector3.new(3, 3, 0.68), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(giro)), dibujo, Enum.Material.Neon))
		adorno(pieza("Tela", Vector3.new(2.4, 2.4, 0.82), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(giro)), tela, Enum.Material.Fabric))
	end
end

function Obra.cadena(a: Vector3, b: Vector3, cuelga: number, color: Color3?)
	local n = 9
	local antes = a
	for i = 1, n do
		local f = i / n
		local p = a:Lerp(b, f) - Vector3.new(0, math.sin(f * math.pi) * cuelga, 0)
		local largo = (p - antes).Magnitude
		Obra.adorno(Obra.pieza("Cadena", Vector3.new(if i % 2 == 0 then 1.8 else 0.7, if i % 2 == 0 then 0.7 else 1.8, largo * 1.05), CFrame.lookAt(antes:Lerp(p, 0.5), p), color or Color3.fromRGB(52, 48, 50), Enum.Material.CorrodedMetal))
		antes = p
	end
end

-- Emblema redondo con rayos: todos salen del aro hacia afuera. Nada cruza por dentro (un aro con una cruz es un símbolo de odio).
function Obra.emblema(cf: CFrame, radio: number, color: Color3)
	local adorno, pieza = Obra.adorno, Obra.pieza
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local giro = cf * CFrame.Angles(0, 0, a)
		adorno(pieza("Emblema", Vector3.new(radio * 0.41, 0.7, 0.7), giro * CFrame.new(0, radio, 0), color, Enum.Material.Neon))
		if i % 2 == 0 then
			local largo = radio * (if i % 4 == 0 then 0.75 else 0.5)
			adorno(pieza("Emblema", Vector3.new(0.6, largo, 0.5), giro * CFrame.new(0, radio + largo / 2, 0), color, Enum.Material.Neon))
		end
	end
	local centro = adorno(pieza("Emblema", Vector3.new(radio * 0.5, radio * 0.5, 0.9), cf * CFrame.Angles(0, 0, math.rad(45)), color, Enum.Material.Neon))
	Obra.luz(centro, color, 45, 2.5)
end

-- Aro de luz en el suelo: un disco brillante con otro de piedra encima.
function Obra.aroSuelo(centro: Vector3, diametro: number, grosor: number, alto: number, brillo: Color3, piedra: Color3, material: Enum.Material)
	Obra.adorno(Obra.cilindro("Aro", diametro, 0.4, CFrame.new(centro + Vector3.new(0, alto - 0.2, 0)), brillo, Enum.Material.Neon))
	Obra.cilindro("Plataforma", diametro - grosor * 2, 0.4, CFrame.new(centro + Vector3.new(0, alto - 0.16, 0)), piedra, material)
end

-- Esta pieza (con su luz y su fuego) pasa a `color` cuando ese jefe baja de media vida. Lo hace cada cliente (Lugares).
function Obra.furia(p: BasePart, jefe: string, color: Color3)
	p:SetAttribute("Furia_" .. jefe, color)
end

-- Este engrane da vueltas en su eje Z: `lento` grados por segundo, y `rapido` cuando ese jefe baja de media vida (client/Paisaje).
function Obra.gira(p: BasePart, jefe: string, lento: number, rapido: number)
	p:SetAttribute("Gira", Vector3.new(lento, rapido, 0))
	p:SetAttribute("GiraCon", jefe)
end
-- Metal fundido: sus dos colores de luz se turnan (client/Paisaje).
function Obra.hierve(p: BasePart)
	p:SetAttribute("Hierve", true)
end
-- Agua a ras de piso: cada pantalla le pone sus olas, del tamaño de esta pieza (client/Paisaje). Cuando ese jefe baja de media vida
-- toman ese color, corren más y suben un poco.
-- Con `cae` es una cascada: una cortina parada en el frente de la pieza (-Z), de su ancho y su alto.
function Obra.agua(p: BasePart, jefe: string, color: Color3, furia: Color3, cae: boolean?)
	p:SetAttribute("Agua", jefe)
	p:SetAttribute("Cae", cae == true or nil)
	p:SetAttribute("AguaColor", color)
	Obra.furia(p, jefe, furia)
end
-- Un sello de luz tendido en el piso que gira despacio: `dibujo` es su imagen y mide lo que la pieza. Va en un lugar que tenga agua.
function Obra.sello(p: BasePart, jefe: string, color: Color3, furia: Color3, dibujo: string)
	Obra.agua(p, jefe, color, furia)
	p:SetAttribute("Sello", dibujo)
end
-- Lava o agua quieta: cada pantalla le pinta encima su dibujo, que se mueve (client/Mosaicos). `cual`: "Lava" y "Agua" se ven desde arriba;
-- "LavaCae" y "AguaCae" son cortinas que bajan por el frente de la pieza (-Z).
function Obra.mosaico(p: BasePart, cual: string)
	p:SetAttribute("Mosaico", cual)
	p:AddTag("Mosaico")
end
-- Ese jefe se la lleva en su segunda fase: Enemigos la quita y la regresa; lo que la viste lo maneja client/Paisaje.
function Obra.suya(p: BasePart, jefe: string)
	p:SetAttribute("Suya", jefe)
end

-- Algo suelto que sólo se mira desde la sala, hacia donde apunta su frente: con la cámara del otro lado deja de dibujarse (client/Despeje).
function Obra.muro(p: BasePart)
	p:AddTag("Muro")
end

-- Marca invisible hacia donde apunta la flecha de la misión.
function Obra.marca(nombre: string, cf: CFrame)
	Obra.vacio(nombre, Vector3.new(20, 1, 4), cf)
end

function Obra.oscuro(c: Color3, cuanto: number): Color3
	return c:Lerp(NEGRO, cuanto)
end
function Obra.claro(c: Color3, cuanto: number): Color3
	return c:Lerp(BLANCO, cuanto)
end

return Obra
