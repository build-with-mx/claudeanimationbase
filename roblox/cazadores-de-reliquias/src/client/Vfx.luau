--!strict
-- Efectos grandes de los ataques, por capas: aviso en el piso, destello, la forma esculpida que brota blanca de calor y toma su color,
-- lo que queda vivo un momento (cintas, estrellas, humo) y al final se rompe en pedazos. Aquí están las piezas para armarlos; cada
-- familia las combina en Poderes/<Familia>. Lo sólido son modelos propios (juegos Hielo, Golpe…); las luces, dibujos propios que se
-- tiñen (imágenes Fx…): gris claro = lo que quema, gris oscuro = el color puro.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Encargos = require(script.Parent:WaitForChild("Encargos"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))
local Paisaje = require(script.Parent:WaitForChild("Paisaje"))

local azar, parte, animar, ancla, cupo, durante = Dibujo.azar, Dibujo.parte, Dibujo.animar, Dibujo.ancla, Dibujo.cupo, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local NEON, BLOQUE, BOLA = Enum.Material.Neon, Enum.PartType.Block, Enum.PartType.Ball
local BLANCO, ARRIBA = Color3.new(1, 1, 1), Vector3.new(0, 1, 0)
local QUAD, BACK, ENTRA, SALE = Enum.EasingStyle.Quad, Enum.EasingStyle.Back, Enum.EasingDirection.In, Enum.EasingDirection.Out

local Vfx = {}
Vfx.TIERRA = Color3.fromRGB(214, 196, 172) -- baño de las piedras sueltas (se esculpieron en gris)

-- Lo que sabe cada ataque al dibujarse.
export type Datos = {
	pos: Vector3, dir: Vector3, punto: Vector3, largo: number, color: Color3, color2: Color3, radio: number, alcance: number,
	quien: Model?, rework: number, combo: number,
	ajena: boolean?, -- lo lanzó otro
	vale: number?, -- cuánto te importa (Dibujo.cuanto): 2, es tuyo; 1, te cae a ti; 0, es de otros
}
-- Dónde está ahora quien ataca (para seguirlo mientras duran los golpes).
export type DeQuien = { pos: Vector3, dir: Vector3, quien: Model?, ajena: boolean? }
function Vfx.centroDe(d: DeQuien): Vector3
	local q = d.quien
	local r = q and q:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r.Position else d.pos
end
-- Plano de un tajo: centro en quien ataca, de frente a donde pega, ladeado esos grados.
function Vfx.mirando(d: Datos, inclinado: number): CFrame
	local c = Vfx.centroDe(d)
	return CFrame.lookAt(c, c + d.dir) * A(0, 0, math.rad(inclinado))
end
-- El mismo plano levantado de enfrente: el tajo se abre hacia la cámara de quien juega en vez de verse de canto.
function Vfx.alzado(d: Datos, inclinado: number): CFrame
	return Vfx.mirando(d, inclinado * 0.85) * CFrame.new(0, -0.9, 0) * A(math.rad(24), 0, 0)
end
-- Los golpes básicos alternan, igual que la animación.
function Vfx.otroLado(d: Datos): number
	return if d.combo % 2 == 1 then 1 else -1
end
-- El suelo que hay ahí, sea plano, loma o río.
function Vfx.suelo(p: Vector3): Vector3
	return V(p.X, Relieve.tapa(p.X, p.Z), p.Z)
end
-- Marco que apunta su lado de arriba hacia `dir`: así salen los emisores y quedan de frente los aros que lo rodean.
function Vfx.hacia(p: Vector3, dir: Vector3): CFrame
	if math.abs(dir.X) + math.abs(dir.Z) < 0.01 then
		return CFrame.new(p) * A(if dir.Y < 0 then math.pi else 0, 0, 0)
	end
	return CFrame.lookAt(p, p + dir) * A(-math.pi / 2, 0, 0)
end
-- De lejos se dibuja menos: 1 = a un lado, 0.3 = apenas se alcanza a ver. Y con muchos peleando a la vez, cada quien suelta menos (los
-- demás, no tanto tú): la pantalla ya está llena, y lo que se gana es que el celular no se trabe.
local MUCHOS, DEMASIADOS = 90, 260 -- emisores soltando algo al mismo tiempo (un ataque solo no pasa de 50; el de un jefe, de 75)
local sueltan, contados = 0, 0
local contar: () -> number
local function detalle(p: Vector3): number
	local ahora = os.clock()
	if ahora - contados > 0.1 then
		contados = ahora
		sueltan = contar()
	end
	local cam = workspace.CurrentCamera
	-- (con max y min, y no con clamp, una cámara en un lugar imposible no contagia a las partículas)
	local lejos = if cam then math.max(0.3, math.min(1, 1.35 - (cam.CFrame.Position - p).Magnitude / 200)) else 1
	return lejos * math.clamp(1 - (sueltan - MUCHOS) / (DEMASIADOS - MUCHOS) * 0.6, 0.4 + 0.22 * Dibujo.cuanto(p), 1)
end

-- ===== Formas esculpidas =====
type Molde = { p: BasePart, base: Vector3, luz: boolean, tono: number? }
local moldes: { [string]: { Molde } } = {}
-- Una luz esculpida en gris (con una pizca de azul de más) no es un color: es un tono del que se le pida. 1 = blanco, 0.75 = claro,
-- 0.5 = el color vivo, 0.25 = hondo. Así una sola pieza se ve pintada con cuatro tonos, como un dibujo de pixel art.
local function tonoDe(c: Color3): number?
	local r, g, b = math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)
	return if r == g and b == r + 1 then r / 254 else nil
end
function Vfx.tono(tono: number, color: Color3, hondo: Color3?): Color3
	if tono >= 0.5 then
		return color:Lerp(BLANCO, math.min(1, tono * 2 - 1) * 0.9)
	end
	return (hondo or Color3.new(color.R * 0.5, color.G * 0.3, color.B * 0.6)):Lerp(color, math.max(0, tono * 4 - 1))
end
function Vfx.alistar(kit: Instance)
	for _, x in kit:GetChildren() do
		local de, base = x:GetAttribute("De"), x:GetAttribute("Base")
		if x:IsA("BasePart") and type(de) == "string" and typeof(base) == "CFrame" then
			local lista = moldes[de] or {}
			local luz = x.Material == NEON
			table.insert(lista, { p = x, base = base.Position, luz = luz, tono = if luz then tonoDe(x.Color) else nil })
			moldes[de] = lista
		end
	end
end
function Vfx.hay(nombre: string): boolean
	return moldes[nombre] ~= nil
end
-- Cuánto mide esa pieza a escala 1 (1×1×1 si todavía no llega) y dónde queda su centro.
function Vfx.mide(nombre: string): (Vector3, Vector3)
	local a, b = Vector3.one * 1e4, Vector3.one * -1e4
	for _, x in moldes[nombre] or {} :: { Molde } do
		a = a:Min(x.base - x.p.Size / 2)
		b = b:Max(x.base + x.p.Size / 2)
	end
	if b.X > a.X then
		return b - a, (a + b) / 2
	end
	return Vector3.one, Vector3.zero
end

export type Trozo = { p: BasePart, tam: Vector3, base: Vector3, luz: boolean, tono: number? }
-- Copia una pieza sin ponerla todavía en el mundo. `color` = el de sus luces; `tinte` = baño para su textura.
local function copiar(nombre: string, color: Color3?, tinte: Color3?): { Trozo }
	Gasto.estrena(nombre)
	local r: { Trozo } = {}
	for _, x in moldes[nombre] or {} :: { Molde } do
		local p = x.p:Clone()
		for atributo in p:GetAttributes() do
			p:SetAttribute(atributo, nil)
		end
		p.CastShadow = false
		if x.luz then
			p.Color = if color and x.tono then Vfx.tono(x.tono, color) else color or p.Color
		elseif tinte then
			local piel = p:FindFirstChildWhichIsA("SurfaceAppearance")
			if piel then
				piel.Color = tinte
			end
		end
		table.insert(r, { p = p, tam = p.Size, base = x.base, luz = x.luz, tono = x.tono })
	end
	if #r == 0 then -- todavía no llega el modelo: un bloque de luz en su lugar
		local p = parte(BLOQUE, V(1.4, 4, 1.4), CFrame.new(0, -50, 0), color or tinte or BLANCO, NEON, 0.2)
		p.Parent = nil
		table.insert(r, { p = p, tam = p.Size, base = V(0, 2, 0), luz = false })
	end
	Dibujo.gastar(#r)
	return r
end
local function colocar(trozos: { Trozo }, cf: CFrame, k: Vector3)
	for _, x in trozos do
		x.p.Size = x.tam * k
		x.p.CFrame = cf * CFrame.new(x.base * k)
	end
end
Vfx.colocar = colocar
Vfx.talla = 1 -- de qué tamaño nace lo que se arma ahora mismo: Ataques la baja mientras arma lo que avienta un enemigo
local JUNTO = 6 -- a menos de esto de la cámara, algo está pegado a ella
-- Igual, para lo que va volando: al pasar junto a la cámara se achica, que no tape la pantalla. Y una pieza larga nunca le acerca la punta a
-- menos de `JUNTO`, aunque su centro todavía ande lejos.
function Vfx.llevar(trozos: { Trozo }, cf: CFrame, k: Vector3)
	local cam = workspace.CurrentCamera
	local lejos = if cam then (cam.CFrame.Position - cf.Position).Magnitude else 99
	local medio = 1
	for _, x in trozos do
		local tam = x.tam * k
		medio = math.max(medio, tam.X / 2, tam.Y / 2, tam.Z / 2)
	end
	colocar(trozos, cf, k * math.clamp(math.min((lejos - 4) / 11, (lejos - JUNTO) / medio), 0.05, 1))
end

-- Forro de luz que cubre una pieza: recién nacida sale al rojo blanco y se enfría.
local function forro(x: Trozo, color: Color3, claro: number): BasePart
	local q = x.p:Clone()
	q:ClearAllChildren()
	if q:IsA("MeshPart") then
		q.TextureContent = Content.none -- por si la pieza andaba con su imagen suelta (Pieles)
	end
	q.Material, q.Color, q.Transparency = NEON, color, claro
	q.Size, q.CFrame = x.p.Size * 1.04, x.p.CFrame
	return q
end

-- Una pieza que alguien más va a mover cuadro a cuadro (con Vfx.colocar) y luego a quitar. Con `velo` se ve como espectro
-- (`claro` = qué tan transparente es el velo: 0.3 casi la tapa, 0.65 deja ver su dibujo).
function Vfx.cuerpo(nombre: string, color: Color3?, tinte: Color3?, velo: Color3?, claro: number?): { Trozo }
	local trozos = copiar(nombre, color, tinte)
	for _, x in table.clone(trozos) do
		x.tam *= Vfx.talla
		x.base *= Vfx.talla
		x.p.CFrame = CFrame.new(0, -60, 0)
		if velo and not x.luz then
			local q = forro(x, velo, claro or 0.3)
			q.Parent = Dibujo.carpeta
			table.insert(trozos, { p = q, tam = x.tam * 1.04, base = x.base, luz = true })
		end
		x.p.Parent = Dibujo.carpeta
	end
	return trozos
end
function Vfx.quita(trozos: { Trozo })
	for _, x in trozos do
		x.p:Destroy()
	end
end

export type Paso = { color: Color3?, tinte: Color3?, velo: Color3?, claro: number?, acaba: (() -> ())? }
-- Mueve una pieza cuadro a cuadro durante t segundos: `paso(f)` dice, de 0 a 1, dónde va y de qué tamaño.
function Vfx.mueve(nombre: string, t: number, paso: (f: number) -> (CFrame, Vector3 | number), op: Paso?)
	local o: Paso = op or {}
	local trozos = Vfx.cuerpo(nombre, o.color, o.tinte, o.velo, o.claro)
	durante(t, function(f)
		if f >= 1 then
			Vfx.quita(trozos)
			if o.acaba then
				o.acaba()
			end
			return
		end
		local cf, k = paso(f)
		colocar(trozos, cf, if type(k) == "number" then Vector3.one * math.max(0.01, k) else k)
	end)
end
-- El pasado de alguien: su cuerpo tal como está en este instante (cualquier avatar, en la pose que traiga), hecho de luz de un solo color.
-- `paso(f)` dice, de 0 a 1, cuánto se ha movido de ahí y qué tan transparente va. Pegado a la cámara no se dibuja.
local PEGADO, LIBRE = 5, 9
function Vfx.pasado(quien: Model?, color: Color3, t: number, paso: (f: number) -> (Vector3, number), acaba: (() -> ())?)
	local cuerpo: { { p: BasePart, cf: CFrame } } = {}
	local medio = Vector3.zero
	local function copia(x: Instance?)
		if x and x:IsA("BasePart") and x.Transparency < 0.9 and #cuerpo < 20 then
			local p = x:Clone()
			p:ClearAllChildren()
			if p:IsA("MeshPart") then
				p.TextureContent = Content.none
			end
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Material, p.Color, p.Transparency = NEON, color, 1
			p.CFrame = x.CFrame
			p.Parent = Dibujo.carpeta
			table.insert(cuerpo, { p = p, cf = x.CFrame })
			medio += x.CFrame.Position
		end
	end
	local suyo = if quien then quien:GetChildren() else {}
	for _, x in suyo do
		copia(x)
	end
	for _, x in suyo do -- el pelo y el sombrero; la ropa que se amolda al cuerpo, no: suelta se ve torcida
		local asa = if x:IsA("Accessory") then x:FindFirstChild("Handle") else nil
		if asa and not asa:FindFirstChildWhichIsA("BaseWrap") then
			copia(asa)
		end
	end
	if #cuerpo == 0 then
		return
	end
	medio /= #cuerpo
	Dibujo.gastar(#cuerpo)
	durante(t, function(f)
		if f >= 1 then
			for _, x in cuerpo do
				x.p:Destroy()
			end
			if acaba then
				acaba()
			end
			return
		end
		local va, alfa = paso(f)
		local cam = workspace.CurrentCamera
		local lejos = if cam then (cam.CFrame.Position - medio - va).Magnitude else 99
		alfa = 1 - (1 - math.clamp(alfa, 0, 1)) * math.clamp((lejos - PEGADO) / (LIBRE - PEGADO), 0, 1)
		for _, x in cuerpo do
			x.p.CFrame, x.p.Transparency = x.cf + va, alfa
		end
	end)
end
-- Un ave (Halcon, Ave) que vuela por un camino batiendo las alas `aletea` veces.
function Vfx.ave(nombre: string, t: number, aletea: number, paso: (f: number) -> (CFrame, number), op: Paso?)
	local o: Paso = op or {}
	local cuerpo, der, izq = Vfx.cuerpo(nombre .. "Cuerpo", o.color, o.tinte, o.velo), Vfx.cuerpo(nombre .. "AlaD", o.color, o.tinte, o.velo), Vfx.cuerpo(nombre .. "AlaI", o.color, o.tinte, o.velo)
	durante(t, function(f)
		if f >= 1 then
			for _, x in { cuerpo, der, izq } do
				Vfx.quita(x)
			end
			if o.acaba then
				o.acaba()
			end
			return
		end
		local cf, k = paso(f)
		local kk = Vector3.one * math.max(0.01, k)
		local a = math.sin(f * aletea * math.pi * 2) * 0.62 + 0.12
		colocar(cuerpo, cf, kk)
		colocar(der, cf * CFrame.new(0.7 * k, 0.4 * k, 0) * A(0, 0, a), kk)
		colocar(izq, cf * CFrame.new(-0.7 * k, 0.4 * k, 0) * A(0, 0, -a), kk)
	end)
end

export type Brote = {
	entra: number?, -- cuánto tarda en crecer
	queda: number?, -- cuánto vive ya crecida
	calor: number?, -- cuánto dura encendida (0 = nada)
	ardor: Color3?, -- de qué color nace encendida (si falta, blanca)
	sale: string?, -- "rompe", "hunde" o "apaga"
	desde: Vector3?, -- de qué tamaño nace (fracción)
	color: Color3?, tinte: Color3?,
	trozo: string?, -- dibujo de los pedacitos al romperse
	brillo: Color3?, -- color de los destellos al romperse
	pedazos: { string }?, -- piezas esculpidas que salen volando al romperse
}
-- La pieza se vuelve pedacitos que brincan y caen.
function Vfx.quiebra(centro: CFrame, tam: Vector3, que: string, color: Color3, n: number)
	local grande = math.max(tam.X, tam.Y, tam.Z)
	Vfx.motas(que, centro, {
		n = n, color = color, area = tam * 0.7, tam = { math.clamp(grande * 0.13, 0.7, 2.6), math.clamp(grande * 0.1, 0.5, 2), 0 }, vida = { 0.45, 0.95 },
		vel = { grande * 0.6, grande * 2.2 }, abre = 180, sube = grande * 0.9, cae = 46, freno = 1.2, brillo = 1.5, suma = 0.45, giro = { 0, 360 }, gira = { -260, 260 },
	})
	Vfx.motas("FxBrillo", centro, { n = 2 + n // 6, color = color, area = tam * 0.8, tam = { 0.4, math.clamp(grande * 0.28, 1.6, 5), 0 }, vida = { 0.18, 0.45 }, vel = { 0, grande * 0.5 }, abre = 180, brillo = 3, z = 1 })
end
-- Pone una pieza que crece de golpe desde su base (se pasa tantito y regresa), vive un momento y se va.
function Vfx.brota(nombre: string, cf: CFrame, escala: Vector3 | number, op: Brote?): { Trozo }
	local o: Brote = op or {}
	local k = if type(escala) == "number" then Vector3.one * escala else escala
	local entra, queda, calor, desde = o.entra or 0.13, o.queda or 0.9, o.calor or 0.24, o.desde or V(0.4, 0.06, 0.4)
	local trozos = copiar(nombre, o.color, o.tinte)
	colocar(trozos, cf, k * desde)
	for _, x in trozos do
		local meta = { Size = x.tam * k, CFrame = cf * CFrame.new(x.base * k) }
		if not x.luz and calor > 0 and Dibujo.destellos() then
			local q = forro(x, o.ardor or BLANCO, 0)
			q.Parent = Dibujo.carpeta
			animar(q, entra, { Size = x.tam * k * 1.04, CFrame = meta.CFrame }, BACK)
			animar(q, entra + calor, { Transparency = 1 }, QUAD, ENTRA)
			Debris:AddItem(q, entra + calor + 0.05)
		end
		x.p.Parent = Dibujo.carpeta
		animar(x.p, entra, meta, BACK)
	end
	Dibujo.espera(entra + queda, function()
		local sale = o.sale or "rompe"
		if sale == "rompe" then
			local mayor: Trozo? = nil
			for _, x in trozos do
				if not x.luz then
					mayor = x
				end
				x.p:Destroy()
			end
			if mayor then
				local tam, centro = mayor.tam * k, cf * CFrame.new(mayor.base * k)
				if Dibujo.destellos() then -- último fogonazo con su silueta
					local q = forro(mayor, o.ardor or BLANCO, 0.1)
					q.Size, q.CFrame = tam * 1.05, centro
					q.Parent = Dibujo.carpeta
					animar(q, 0.12, { Transparency = 1, Size = tam * 1.16 })
					Debris:AddItem(q, 0.2)
				end
				Vfx.quiebra(centro, tam, o.trozo or "FxCristal", o.brillo or o.color or BLANCO, math.clamp(math.floor(tam.Magnitude * 1.1), 6, 30))
				if o.pedazos and tam.Magnitude > 7 then
					local chico = math.min(tam.X, tam.Y, tam.Z)
					Vfx.vuelan(o.pedazos, centro.Position, math.clamp(math.floor(tam.Magnitude * 0.3), 2, 8), chico * 1.3 + 3, 0.7 + tam.Magnitude * 0.045, 0.85, { tinte = o.tinte, color = o.color })
				end
			end
			return
		end
		for _, x in trozos do
			if sale == "hunde" then
				animar(x.p, 0.4, { CFrame = x.p.CFrame - ARRIBA * (x.p.Size.Y + 1) }, QUAD, ENTRA)
			else
				animar(x.p, 0.35, { Transparency = 1 })
			end
			Debris:AddItem(x.p, 0.45)
		end
	end)
	return trozos
end

export type Viaje = {
	color: Color3?, tinte: Color3?,
	velo: Color3?, claro: number?, -- forro de luz que la acompaña: se ve como espectro
	estilo: Enum.EasingStyle?, sentido: Enum.EasingDirection?,
	queda: number?, -- cuánto se queda donde llegó
	sale: number?, -- y cuánto tarda en apagarse (0: desaparece de golpe, porque algo la reemplaza)
	alLlegar: (() -> ())?,
}
-- Lleva una pieza de un lugar a otro (una daga, un carámbano, una espada gigante) y avisa al llegar.
function Vfx.lanza(nombre: string, de: CFrame, a: CFrame, escala: Vector3 | number, t: number, op: Viaje?)
	local o: Viaje = op or {}
	local k = if type(escala) == "number" then Vector3.one * escala else escala
	local trozos = copiar(nombre, o.color, o.tinte)
	colocar(trozos, de, k)
	local todas: { BasePart } = {}
	for _, x in trozos do
		local va = { CFrame = a * CFrame.new(x.base * k) }
		if o.velo and not x.luz then
			local q = forro(x, o.velo, o.claro or 0.35)
			q.Parent = Dibujo.carpeta
			animar(q, t, va, o.estilo or QUAD, o.sentido or ENTRA)
			table.insert(todas, q)
		end
		x.p.Parent = Dibujo.carpeta
		animar(x.p, t, va, o.estilo or QUAD, o.sentido or ENTRA)
		table.insert(todas, x.p)
	end
	local queda, sale = o.queda or 0, o.sale or 0.3
	local function borra()
		for _, p in todas do
			p:Destroy()
		end
	end
	Dibujo.espera(t, function()
		if o.alLlegar then
			o.alLlegar()
		end
		if queda > 0 and sale > 0 then
			for _, p in todas do
				Dibujo.luego(queda, p, sale)
			end
		elseif queda > 0 then
			Dibujo.espera(queda, borra)
		else
			borra()
		end
	end)
end

-- Qué tan lejos del puño queda la punta de un arma (a escala 1).
local function punta(nombre: string): number
	local largo = 4
	for _, x in moldes[nombre] or {} :: { Molde } do
		largo = math.max(largo, x.p.Size.Z / 2 - x.base.Z)
	end
	return largo
end
-- Lo gigante que cae junto a la cámara se achica un poco, para no tapar a quien juega.
local function holgado(pos: Vector3): number
	local cam = workspace.CurrentCamera
	return if cam then math.clamp((cam.CFrame.Position - pos).Magnitude / 30, 0.6, 1) else 1
end
export type Clavada = { color: Color3?, velo: Color3?, claro: number?, grueso: number?, hondo: number?, ladeo: number?, queda: number?, alto: number?, alLlegar: (() -> ())? }
-- Un arma gigante cae de punta y se clava. `hacia` = para dónde se recuesta y mira su filo; `grueso` la ensancha sin alargarla y
-- `hondo` dice qué parte de su largo se entierra (0.2 si falta).
function Vfx.clava(nombre: string, donde: Vector3, tam: number, hacia: Vector3, op: Clavada?)
	local o: Clavada = op or {}
	local escala = tam * holgado(donde)
	local largo = punta(nombre) * escala
	local abajo = (-ARRIBA - hacia * (o.ladeo or 0.05)).Unit
	local fin = donde - abajo * largo * (1 - (o.hondo or 0.2))
	local de = fin - abajo * (o.alto or 34)
	Vfx.raya("FxCintaEnergia", de - abajo * 6, fin, largo * 0.34, o.color or BLANCO, 0.34, { entra = 0.13, veces = 1.5, corre = 3, brillo = 2, w0 = 0.1 })
	Vfx.lanza(nombre, CFrame.lookAlong(de, abajo, hacia), CFrame.lookAlong(fin, abajo, hacia), V(o.grueso or 1, o.grueso or 1, 1) * escala, 0.13, {
		color = o.color, velo = o.velo, claro = o.claro or 0.45, estilo = Enum.EasingStyle.Linear, queda = o.queda or 0.7, alLlegar = o.alLlegar,
	})
end

export type Lluvia = { hacia: Vector3?, tinte: Color3?, color: Color3?, cae: number?, piso: number? }
-- Pedazos esculpidos que salen volando, giran y caen.
function Vfx.vuelan(nombres: { string }, pos: Vector3, cuantos: number, radio: number, tam: number, t: number, op: Lluvia?)
	local o: Lluvia = op or {}
	local lista: { { trozos: { Trozo }, v: Vector3, eje: Vector3, rapido: number, k: number } } = {}
	for _ = 1, math.ceil(cupo(cuantos) * detalle(pos)) do
		local dir = azar:NextUnitVector()
		dir = (V(dir.X, math.abs(dir.Y) * 0.8 + 0.5, dir.Z) + (o.hacia or Vector3.zero)).Unit
		local trozos = copiar(nombres[azar:NextInteger(1, #nombres)], o.color, o.tinte)
		local k = tam * azar:NextNumber(0.45, 1.15)
		colocar(trozos, CFrame.new(pos), Vector3.one * k)
		for _, x in trozos do
			x.p.Parent = Dibujo.carpeta
		end
		table.insert(lista, { trozos = trozos, v = dir * radio * azar:NextNumber(0.9, 1.9) / t, eje = azar:NextUnitVector(), rapido = azar:NextNumber(5, 14), k = k })
	end
	local g, piso = o.cae or 60, Vfx.suelo(pos).Y + (o.piso or 0.3)
	durante(t, function(f)
		local s = f * t
		for _, x in lista do
			local p = pos + x.v * s + ARRIBA * (g * t * 0.32 * s - g * s * s / 2)
			local quieto = p.Y < piso
			Vfx.llevar(x.trozos, CFrame.new(if quieto then V(p.X, piso, p.Z) else p) * CFrame.fromAxisAngle(x.eje, x.rapido * s), Vector3.one * x.k * math.min(1, (1 - f) * 4))
			if f >= 1 then
				for _, y in x.trozos do
					y.p:Destroy()
				end
			end
		end
	end)
end

-- ===== Partículas con dibujo propio =====
-- Los emisores se reutilizan: uno recién puesto en el mundo tarda un par de cuadros en soltar algo y se notaría.
export type Motas = {
	n: number?, -- cuántas de golpe
	cada: number?, dura: number?, -- o cuántas por segundo y durante cuánto
	color: Color3, color2: Color3?, -- nacen con color2 y terminan en color
	tam: { number }, vida: { number }, vel: { number }?, -- tamaños a lo largo de su vida; duración y rapidez: mínimo y máximo
	alfa: { number }?, -- transparencia a lo largo de su vida
	abre: number?, sube: number?, cae: number?, freno: number?, -- ángulo en que se riegan, empujón hacia arriba, gravedad
	brillo: number?, suma: number?, -- más de 1 deslumbra; suma: 1 = luz que se suma, 0 = tapa lo de atrás
	giro: { number }?, gira: { number }?, -- ángulo al nacer y grados por segundo
	estira: { number }?, -- más de 0 = alta y angosta
	mira: Enum.ParticleOrientation?, z: number?,
	area: Vector3?, -- salen repartidas en una caja de este tamaño
	pega: boolean?, -- se mueven con su emisor
}
-- libre: cuándo se le acaba lo que soltó; comparte: desde cuándo puede soltar otro golpe igual; m: cómo quedó puesto la última vez
type Emisor = { p: Part, e: ParticleEmitter, libre: number, comparte: number, m: Motas?, fuerte: boolean? }
local pozo: { [string]: { Emisor } } = {}
local acaban: { number } = {} -- cuándo se apaga cada cosa que se soltó
function contar(): number
	local ahora = os.clock()
	for i = #acaban, 1, -1 do
		if acaban[i] <= ahora then
			acaban[i] = acaban[#acaban]
			acaban[#acaban] = nil
		end
	end
	return #acaban
end
local deposito = Instance.new("Folder")
deposito.Name = "Motas"
deposito.Parent = workspace

local function curva(l: { number }): NumberSequence
	if #l == 1 then
		return NumberSequence.new(l[1])
	end
	local k: { NumberSequenceKeypoint } = {}
	for i, v in l do
		k[i] = NumberSequenceKeypoint.new((i - 1) / (#l - 1), v)
	end
	return NumberSequence.new(k)
end
local function entre(l: { number }): NumberRange
	return NumberRange.new(l[1], l[2] or l[1])
end
local function emisor(que: string): Emisor
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Size = Vector3.one * 0.2
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, que)
	e.Enabled, e.LightInfluence = false, 0
	e.Parent = p
	p.Parent = deposito
	local x: Emisor = { p = p, e = e, libre = 0, comparte = 0 }
	local lista = pozo[que] or {}
	pozo[que] = lista
	table.insert(lista, x)
	return x
end
local function vestir(e: ParticleEmitter, m: Motas, que: string)
	e.Color = if m.color2 then ColorSequence.new(m.color2, m.color) else ColorSequence.new(m.color)
	e.Size = curva(m.tam)
	e.Transparency = curva(m.alfa or { 0, 0, 1 })
	e.Lifetime = entre(m.vida)
	e.Speed = entre(m.vel or { 0 })
	local abre = m.abre or 0
	e.SpreadAngle = Vector2.new(abre, abre)
	e.Acceleration = V(0, -(m.cae or 0), 0)
	e.Drag = m.freno or 0
	Dibujo.encender(e, m.brillo or 2, m.suma or 0.9, que == "FxHalo" or que == "FxBrillo")
	e.Rotation = entre(m.giro or { 0 })
	e.RotSpeed = entre(m.gira or { 0 })
	e.Squash = curva(m.estira or { 0 })
	e.Orientation = m.mira or Enum.ParticleOrientation.FacingCamera
	e.ZOffset = m.z or 0
	e.LockedToPart = m.pega == true
	if m.sube then -- empujón hacia arriba sin importar para dónde salgan
		e.Acceleration += ARRIBA * m.sube
	end
end
-- Cambiarle algo a un emisor le sale caro a un celular (guía de rendimiento de Roblox), y un golpe que se repite pide siempre lo mismo: si
-- hay uno que quedó puesto igual, se usa ése sin tocarle nada, aunque lo que soltó hace un momento siga en el aire (salvo los que van
-- soltando seguido o se mueven con algo: ésos son de un solo dueño).
local LISTAS = { "tam", "vida", "vel", "alfa", "giro", "gira", "estira" }
local SUELTOS = { "color", "color2", "abre", "sube", "cae", "freno", "brillo", "suma", "mira", "z", "pega" }
local function mismas(a: any, b: any): boolean
	for _, k in SUELTOS do
		if a[k] ~= b[k] then
			return false
		end
	end
	for _, k in LISTAS do
		local x, y = a[k], b[k]
		if x ~= y then
			if not x or not y or #x ~= #y then
				return false
			end
			for i, v in x do
				if y[i] ~= v then
					return false
				end
			end
		end
	end
	return true
end
-- Suelta partículas con el dibujo `que`. Salen hacia el lado de arriba de `cf`. Devuelve el emisor por si hay que moverlo.
function Vfx.motas(que: string, cf: CFrame, m: Motas): BasePart
	Gasto.estrena(que)
	local ahora, fuerte = os.clock(), Dibujo.destellos()
	local x: Emisor? = nil
	local puesto = false
	for _, y in pozo[que] or {} :: { Emisor } do
		if y.comparte <= ahora and y.m and y.fuerte == fuerte and mismas(y.m, m) then
			x, puesto = y, true
			break
		elseif y.libre <= ahora and (not x or y.libre < x.libre) then
			x = y -- si ninguno quedó igual, el que lleva más tiempo sin usarse
		end
	end
	local nuevo = x == nil
	local z = x or emisor(que)
	local p, e = z.p, z.e
	p.Size = m.area or Vector3.one * 0.2
	p.CFrame = cf
	if not puesto then
		vestir(e, m, que)
		z.m, z.fuerte = m, fuerte
	end
	local dura = m.dura or 0
	local hasta = ahora + dura + (m.vida[2] or m.vida[1]) + 0.15
	z.libre = math.max(z.libre, hasta)
	z.comparte = if m.cada or m.pega then z.libre else ahora + math.max(0.1, Dibujo.tarda() * 3)
	table.insert(acaban, hasta)
	local k = detalle(cf.Position)
	if m.cada then
		e.Rate = m.cada * k
		e.Enabled = true
		Dibujo.espera(dura, function()
			e.Enabled = false
		end)
	end
	local n = if m.n then math.max(1, math.floor(cupo(m.n) * k + 0.5)) else 0
	if n > 0 then
		if nuevo then
			task.delay(0.05, e.Emit, e, n)
		else
			e:Emit(n)
		end
	end
	return p
end
-- Calla antes de tiempo a un emisor de Vfx.motas (el rayo se cortó, el proyectil ya chocó).
function Vfx.calla(p: BasePart)
	for _, lista in pozo do
		for _, x in lista do
			if x.p == p then
				x.e.Enabled = false
				x.libre = math.min(x.libre, os.clock() + x.e.Lifetime.Max + 0.15)
				x.comparte = x.libre
			end
		end
	end
end
-- Partículas que va soltando una pieza que se mueve (un proyectil, quien embiste).
function Vfx.prende(base: BasePart, lugar: CFrame, que: string, m: Motas)
	local a = ancla(lugar, base)
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, que)
	e.LightInfluence = 0
	vestir(e, m, que)
	e.Rate = (m.cada or 20) * detalle(base.Position)
	e.Parent = a
	if m.dura then
		Dibujo.espera(m.dura, function()
			e.Enabled = false
		end)
		Debris:AddItem(a, m.dura + (m.vida[2] or m.vida[1]) + 0.1)
	end
end

-- ===== Avisos =====
-- Dónde hay ahora mismo un aviso en el piso: ahí va a pegar un enemigo. Los dibujos grandes que un jugador tiende ahí (los que llevan
-- `cede`: sellos, huellas y ondas) se aclaran mientras dura. Ni tu propio ataque te puede tapar de dónde quitarte.
export type Aviso = { pos: Vector3, alcance: number, dir: Vector3?, largo: number, desde: number, hasta: number }
local avisos: { Aviso } = {}
local ACLARA, SE_APARTA, REGRESA = 0.85, 0.1, 0.15 -- cuánto se aclaran, y en cuántos segundos
-- `alcance`: hasta dónde llega desde `pos`. Si es una franja, sale de `pos` hacia `dir`, mide `largo` y `alcance` es la mitad de su ancho.
-- Para moverlo o quitarlo antes de tiempo se le cambian `pos` y `hasta`.
function Vfx.avisa(pos: Vector3, alcance: number, dura: number, dir: Vector3?, largo: number?): Aviso
	local ahora = os.clock()
	for i = #avisos, 1, -1 do
		if avisos[i].hasta + REGRESA < ahora then
			table.remove(avisos, i)
		end
	end
	local a: Aviso = { pos = pos, alcance = alcance, dir = if dir and dir.Magnitude > 0.01 then dir.Unit else nil, largo = largo or 0, desde = ahora, hasta = ahora + dura }
	table.insert(avisos, a)
	return a
end
-- Qué tan transparente queda, si le toca aclararse, algo de ese radio tendido ahí que iba a `alfa`.
function Vfx.cede(pos: Vector3, radio: number, alfa: number): number
	local ahora, mas = os.clock(), 0
	for _, a in avisos do
		local queda = a.hasta + REGRESA - ahora
		if queda > 0 then
			local v = V(pos.X - a.pos.X, 0, pos.Z - a.pos.Z)
			if a.dir then
				v -= a.dir * math.clamp(v:Dot(a.dir), 0, a.largo)
			end
			if v.Magnitude < radio + a.alcance then
				mas = math.max(mas, math.min(1, (ahora - a.desde) / SE_APARTA, queda / REGRESA))
			end
		end
	end
	return alfa + (1 - alfa) * ACLARA * mas
end

-- ===== Estampas =====
-- Dibujos grandes de pixel art a todo color (imágenes Est…, con su contorno): miran a la cámara y TAPAN lo de atrás, así que se leen igual
-- sobre el pasto de día que de noche. Van en letreros y no en partículas porque ahí cada cuadrito sale nítido, el ritmo lo decide el
-- ataque y un celular con poca memoria no les apaga la animación.
export type Estampa = {
	pie: boolean?, -- `pos` es donde pisa; si no, su centro
	z: number?, -- studs que se adelanta hacia la cámara
	crece: { number }?, alfa: { number }?, -- tamaño (en veces `tam`) y transparencia a lo largo de su vida
	giro: number?, espejo: boolean?, -- grados (positivo = como el reloj) y volteada de lado
	brillo: number?, sube: number?, -- studs por segundo hacia arriba
	ritmo: number?, -- las que pasan una vez: menos de 1 = arrancan rápido y se quedan más al final
	salta: number?, -- … y desde qué cuadro empiezan (una onda ya abierta, sin el fogonazo de en medio)
	veces: number?, -- las que dan vueltas: cuadros por segundo
	sigue: (() -> Vector3)?, -- dónde está ahora aquello a lo que va pegada
	cabe: number?, -- lo más que puede medir, en veces su distancia a la cámara
	color: Color3?,
	cae: Vector3?, -- hacia dónde vuela: el dibujo gira para que su lado de abajo vaya por delante
	lleva: (() -> (Vector3, number, Vector3))?, -- lo que cambia en cada cuadro: su centro, cuánto mide y hacia dónde va
	gira: number?, -- las tendidas: radianes que da mientras dura
	cubre: number?, -- las figuras: qué parte del alto de su cuadro ocupa lo pintado (def 1); lo demás puede salirse de la pantalla
	cede: boolean?, -- las tendidas: se aclara donde haya un aviso
}
type Letrero = { p: Part, g: LayerCollector, l: ImageLabel, libre: boolean, turno: number, va: number, vale: number } -- va: 0 empieza, 1 acaba; vale: Dibujo.cuanto
local letreros: { [string]: { Letrero } } = { DePie = {}, Tendida = {} }
local ESTAMPAS = { DePie = 40, Tendida = 14 } -- a la vez
-- Un letrero para dibujar `que` en `pos`. Con muchos peleando no alcanzan para todos: si ya no hay, lo deja uno que te importe menos, y si
-- son iguales, el que está por acabar.
local CASI = 0.55 -- a esta parte de su vida ya casi no se nota que se quite
local function letrero(modo: string, que: string, pos: Vector3): Letrero?
	Gasto.estrena(que)
	local lista, vale = letreros[modo], Dibujo.cuanto(pos, que)
	local menos: Letrero? = nil
	local gana = CASI
	for _, x in lista do
		if x.libre then
			x.vale, x.va = vale, 0
			return x
		end
		local v = x.va + vale - x.vale
		if x.vale <= vale and v > gana then
			menos, gana = x, v
		end
	end
	if #lista >= ESTAMPAS[modo] then
		if menos then
			menos.vale, menos.va = vale, 0
		end
		return menos
	end
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Size = Vector3.one * 0.05
	local g: LayerCollector
	if modo == "DePie" then
		local b = Instance.new("BillboardGui")
		b.LightInfluence, b.ClipsDescendants, b.Adornee = 0, false, p
		g = b
	else
		local s = Instance.new("SurfaceGui")
		s.LightInfluence, s.Face, s.Adornee = 0, Enum.NormalId.Top, p
		s.SizingMode, s.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(512, 512)
		g = s
	end
	g.Name, g.Enabled = "Estampa", false
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency, l.BorderSizePixel, l.Size = 1, 0, UDim2.fromScale(1, 1)
	l.ResampleMode = Enum.ResamplerMode.Pixelated
	l.Parent = g
	g.Parent = p
	p.Parent = deposito
	local x: Letrero = { p = p, g = g :: LayerCollector, l = l, libre = true, turno = 0, va = 0, vale = vale }
	table.insert(lista, x)
	return x
end
local function enCurva(l: { number }, f: number): number
	local i = f * (#l - 1)
	local n = math.min(math.floor(i), #l - 2)
	return if #l == 1 then l[1] else l[n + 1] + (l[n + 2] - l[n + 1]) * (i - n)
end
local function nada() end
-- Va pasando los cuadros de `x` y lo acomoda en cada uno. Devuelve cómo quitarlo antes de tiempo.
local function pasar(x: Letrero, id: string, info: { lado: number, ciclo: boolean }, t: number, o: Estampa, acomoda: (number) -> ()): () -> ()
	local l, lado = x.l, info.lado
	x.turno += 1
	local turno = x.turno
	x.libre = false
	l.Image, l.ImageColor3, l.Rotation = id, o.color or BLANCO, o.giro or 0
	l.ImageRectSize = Vector2.new(if o.espejo then -lado else lado, lado)
	local alfa, ritmo, veces, salta = o.alfa, o.ritmo or 0.85, o.veces or 14, o.salta or 0
	local antes, empieza = -1, azar:NextInteger(0, 15)
	local function quita()
		if x.turno == turno and not x.libre then
			x.g.Enabled = false
			x.libre = true
		end
	end
	durante(t, function(f)
		if x.turno ~= turno or x.libre then
			return
		elseif f >= 1 then
			quita()
			return
		end
		x.va = f
		local n = if info.ciclo then (empieza + math.floor(f * t * veces)) % 16 else salta + math.floor(f ^ ritmo * (16 - salta))
		if n ~= antes then
			antes = n
			l.ImageRectOffset = Vector2.new((n % 4 + if o.espejo then 1 else 0) * lado, n // 4 * lado)
		end
		l.ImageTransparency = if alfa then enCurva(alfa, f) else 0
		acomoda(f)
		x.g.Enabled = true
	end)
	return quita
end
-- ¿Ese dibujo (de lado `k`, con su centro en `c`) está delante de tu cuerpo? Lo que te estalla encima no cuenta: sólo lo que se
-- atraviesa de camino.
local DELANTE = 4 -- studs más cerca de la cámara que tú
local function teTapa(ojo: CFrame, c: Vector3, k: number, pie: boolean?): boolean
	local tu = Dibujo.tuCuerpo()
	if not tu then
		return false
	end
	local e, q = ojo:PointToObjectSpace(c), ojo:PointToObjectSpace(tu)
	if not (e.Z < -0.5 and e.Z > q.Z + DELANTE) then
		return false
	end
	local f = e.Z / q.Z -- tú, visto a la distancia a la que está él
	return math.abs(q.X * f - e.X) < k * 0.42 and math.abs(q.Y * f - e.Y - (if pie then k / 2 else 0)) < k * 0.46
end
local CLARO = 0.7 -- lo que se atraviesa se vuelve así de transparente
-- A menos de estos studs de la cámara no se dibuja nada, salvo lo que sale de tu propio cuerpo: con la espalda en un muro la cámara se te
-- pega, y sin esto tu golpe se quedaría sin dibujo (sale más chico).
local function estorba(que: string, pos: Vector3, lejos: number): boolean
	local tu = if lejos < JUNTO then Dibujo.tuCuerpo() else nil
	return lejos < JUNTO and not (tu and (tu - pos).Magnitude < 4 and Dibujo.cuanto(pos, que) == 2)
end
-- `tam` = lo que mide el cuadro entero. Encima de la cámara no se dibuja, cerca de ella se achica y entre ella y tú se aclara: nunca
-- tapa la pantalla ni te esconde.
function Vfx.dibujo(que: string, pos: Vector3, tam: number, t: number, op: Estampa?): () -> ()
	local o: Estampa = op or {}
	local id, info = Imagenes.de(que), Imagenes.estampa(que)
	local cam = workspace.CurrentCamera
	local lejos = if cam then (cam.CFrame.Position - pos).Magnitude else 100
	if not (id and info) or estorba(que, pos, lejos) then
		return nada
	end
	local x = letrero("DePie", que, pos)
	local g = x and x.g
	if not (x and g and g:IsA("BillboardGui")) then
		return nada
	end
	local p, l = x.p, x.l
	local w = math.min(tam, lejos * (o.cabe or 1))
	g.Brightness = o.brillo or 1.25
	g.SizeOffset = Vector2.new(0, if o.pie then 0.5 else 0)
	g.Size = UDim2.fromScale(w, w)
	local crece, sigue, lleva, sube, z, parte_ = o.crece, o.sigue, o.lleva, o.sube or 0, o.z or 1, o.cabe or 1
	local puesto = w
	local claro, antes = -1, 0 -- cuánto se aclaró ya, y en qué momento
	return pasar(x, id, info, t, o, function(f)
		local k = if crece then w * enCurva(crece, f) else w
		local aqui, cae = if sigue then sigue() else pos + ARRIBA * sube * f * t, o.cae
		if lleva then
			local mide: number
			aqui, mide, cae = lleva()
			k = mide * if crece then enCurva(crece, f) else 1
		end
		if cam then
			local ojo = cam.CFrame
			local entre_ = ojo.Position - aqui
			local cuanto = entre_.Magnitude
			local salto = math.min(z, cuanto * 0.5) / math.max(cuanto, 0.1)
			aqui += entre_ * salto
			-- Si la cámara se le acerca (al correr, al embestir), se achica. Cuenta qué tan al fondo está, no la distancia: el dibujo se
			-- pinta de frente, y uno que le pasa por abajo o a un lado, aunque su centro ande lejos, llenaría la pantalla. Adelantarlo (`z`)
			-- lo hace verse más grande: de cerca, cuando mucho una cuarta parte más.
			local hondo = math.max(0, -entre_:Dot(ojo.LookVector))
			local queda = hondo * (1 - salto) * (1.25 + 0.75 * math.clamp((hondo - 12) / 10, 0, 1))
			k = math.min(k, math.min(hondo, queda) * parte_ * math.clamp((hondo - 1) / (JUNTO - 1), 0.1, 1))
			if cae then
				local v = ojo:VectorToObjectSpace(cae)
				l.Rotation = math.deg(math.atan2(-v.X, -v.Y))
			end
			local meta, paso = if teTapa(ojo, aqui, k, o.pie) then CLARO else 0, (f - antes) * t * 6
			claro = if claro < 0 then meta else claro + math.clamp(meta - claro, -paso, paso)
			antes = f
			if claro > 0 then
				l.ImageTransparency = 1 - (1 - l.ImageTransparency) * (1 - claro)
			end
		end
		if math.abs(k - puesto) > 0.02 then
			puesto = k
			g.Size = UDim2.fromScale(k, k)
		end
		p.CFrame = CFrame.new(aqui)
	end)
end
-- Lo mismo tendido en el piso: ondas que se abren, charcos que hierven. `radio` = lo que alcanza el dibujo.
function Vfx.tendida(que: string, pos: Vector3, radio: number, t: number, op: Estampa?): () -> ()
	local o: Estampa = op or {}
	local id, info = Imagenes.de(que), Imagenes.estampa(que)
	local x = if id and info then letrero("Tendida", que, pos) else nil
	local g = x and x.g
	if not (id and info and x and g and g:IsA("SurfaceGui")) then
		return nada
	end
	local p, crece = x.p, o.crece
	local base = CFrame.new(Vfx.suelo(pos) + ARRIBA * 0.5) * A(0, math.rad(o.giro or 0), 0)
	g.Brightness = o.brillo or 1.25
	return pasar(x, id, info, t, { alfa = o.alfa, ritmo = o.ritmo, salta = o.salta, veces = o.veces, color = o.color, espejo = o.espejo }, function(f)
		local k = radio * 2 * if crece then enCurva(crece, f) else 1
		p.Size = V(k, 0.05, k)
		p.CFrame = base * A(0, (o.gira or 0) * f, 0)
		if o.cede then
			x.l.ImageTransparency = Vfx.cede(base.Position, k / 2, x.l.ImageTransparency)
		end
	end)
end

-- Dónde va, cuánto mide y hacia dónde apunta el dibujo de un rayo de `de` hasta `a`. Se tiende en el plano de la pantalla, a la distancia de
-- donde sale: así une los dos puntos aunque uno esté lejísimos. `pega`: a qué parte de su alto, desde abajo, está pintado el golpe.
local function tendido(de: Vector3, a: Vector3, pega: number): (Vector3, number, Vector3)
	local cam = workspace.CurrentCamera
	local hasta = a
	if cam then
		local c = cam.CFrame
		local lejosDe, lejosA = (de - c.Position):Dot(c.LookVector), (a - c.Position):Dot(c.LookVector)
		if lejosDe > 2 and lejosA > 2 then
			hasta = c.Position + (a - c.Position) * (lejosDe / lejosA)
		end
	end
	local v = hasta - de
	local largo = v.Magnitude
	local hacia = if largo > 0.1 then v / largo else V(0, -1, 0)
	local mide = math.max(8, largo) / (1 - pega)
	return de + hacia * mide * 0.5, mide, hacia
end
-- Un rayo quieto, con un dibujo pintado de arriba (de donde sale) a abajo (donde pega).
function Vfx.haz(que: string, de: Vector3, a: Vector3, t: number, op: Estampa, pega: number)
	local centro, mide, hacia = tendido(de, a, pega)
	local o: Estampa = table.clone(op)
	o.cae, o.cabe = hacia, op.cabe or 1.6
	Vfx.dibujo(que, centro, mide, t, o)
end
-- El mismo, pero se mueve: `puntas` dice en cada cuadro de dónde sale y dónde pega (un aliento que barre). Devuelve cómo apagarlo.
function Vfx.chorro(que: string, t: number, op: Estampa, pega: number, puntas: () -> (Vector3, Vector3)): () -> ()
	local o: Estampa = table.clone(op)
	o.cabe = op.cabe or 1.6
	o.lleva = function()
		local de, a = puntas()
		return tendido(de, a, pega)
	end
	local de, a = puntas()
	local centro, mide = tendido(de, a, pega)
	return Vfx.dibujo(que, centro, mide, t, o)
end

-- Dónde parar algo tan `alto` cerca de `pos` para que se vea entero: lo aleja de la cámara (hasta `max` studs, def 4) y luego lo achica.
function Vfx.encuadra(pos: Vector3, alto: number, max: number?): (Vector3, number)
	local cam = workspace.CurrentCamera
	local ojo = if cam then cam.CFrame else CFrame.new()
	local plano = V(pos.X - ojo.X, 0, pos.Z - ojo.Z)
	local d = plano.Magnitude
	if not cam or d < 1 then
		return pos, alto
	end
	local sube = math.tan(math.clamp(math.asin(math.clamp(ojo.LookVector.Y, -1, 1)) + math.rad(cam.FieldOfView / 2), -0.3, 1.2)) * 0.94 -- la orilla de arriba de la pantalla
	local altura = ojo.Y - pos.Y
	local k = if sube > 0.05 then math.clamp((alto - altura) / sube - d, 0, max or 4) else max or 4
	return pos + plano.Unit * k, math.clamp(altura + (d + k) * sube, alto * 0.45, alto)
end

-- ===== El foro: dónde se planta lo gigante =====
-- Los gigantes de los ataques más fuertes se acomodan para la cámara de quien los lanza: detrás del blanco y de cara a él. A quien recibe
-- el golpe le quedarían encima de su propia cámara, a ciegas. Para él, y para quien los tenga mal puestos o a la espalda, salen detrás de quien ataca,
-- de frente y tan grandes como quepan en su pantalla: así ve quién es y qué trae. Lo que pega (el sello, las grietas, el reventón) no se
-- mueve nunca de su lugar.
export type Foro = {
	pie: Vector3, -- dónde se planta
	dir: Vector3, -- hacia el fondo de la escena: el gigante mira al revés
	k: number, -- qué tan grande va (1 = como lo pide el ataque)
	ajeno: boolean, -- se movió, para quien está mirando
	afuera: Vector3?, -- y si fue por un jefe: de él hacia acá
}
local PLANO = V(1, 0, 1)
local muros = RaycastParams.new()
muros.FilterType = Enum.RaycastFilterType.Include
-- Lo gigante se ve entero con el blanco a unos treinta studs. Con el blanco pegado a quien ataca, a él le taparía la pantalla: se planta más
-- al fondo (hasta `max` studs, o hasta donde haya muro) y lo que falte lo pone más chico: se ve del tamaño de siempre. El golpe no se mueve.
local LEJOS = 43 -- de la cámara al blanco, a esa distancia
-- `tras`: a cuántos studs detrás del blanco lo planta ya el ataque.
function Vfx.aparta(pie: Vector3, max: number, tras: number?): (Vector3, number)
	local cam = workspace.CurrentCamera
	local va = if cam then (pie - cam.CFrame.Position) * PLANO else Vector3.zero
	local lejos, meta = va.Magnitude, LEJOS + (tras or 0)
	if not (lejos >= 1 and lejos < meta) then
		return pie, 1
	end
	local fondo = math.min(max, meta - lejos)
	local mapa = workspace:FindFirstChild("Mapa")
	if mapa and fondo > 0 then
		muros.FilterDescendantsInstances = { mapa }
		local topa = workspace:Raycast(pie + ARRIBA * 4, va.Unit * (fondo + 8), muros)
		if topa then
			fondo = math.clamp(topa.Distance - 8, 0, fondo)
		end
	end
	return if fondo > 0 then Vfx.suelo(pie + va.Unit * fondo) else pie, math.max(0.5, (lejos + fondo) / meta)
end
-- Si `p` queda pegado a la cámara, o apenas delante de quien la lleva: lo que brote ahí le taparía a su propio personaje.
function Vfx.estorba(p: Vector3, mas: number?): boolean -- `mas`: a cuántos studs más atrás de su dueño también
	local cam = workspace.CurrentCamera
	if not cam then
		return false
	end
	local ojo, tuyo = cam.CFrame.Position, Dibujo.tuCuerpo()
	local lejos = if tuyo then math.max(18, ((tuyo - ojo) * PLANO).Magnitude + 4) else 18 -- con un jefe la cámara se aleja
	return ((p - ojo) * PLANO).Magnitude < lejos + (mas or 0)
end
-- Los jefes en pie: dónde están y cuánto ocupan a cada lado, con todo y brazos (los del Guardián salen más que los de nadie).
local BRAZOS: { [string]: number } = { JefePiedra = 17 }
type EnPie = { pos: Vector3, ocupa: number, cuerpo: number } -- `cuerpo`: su puro cuerpo, sin los brazos
local function jefes(): { EnPie }
	local r: { EnPie } = {}
	local enemigos = workspace:FindFirstChild("Enemigos")
	for _, x in if enemigos then enemigos:GetChildren() else {} do
		local info = Config.Enemigos[x.Name]
		if info and info.jefe and x:IsA("BasePart") and not x:GetAttribute("Caida") then
			table.insert(r, { pos = x.Position, ocupa = BRAZOS[x.Name] or info.radio * 1.6, cuerpo = info.radio })
		end
	end
	return r
end
-- ¿Lo que cae en `p` le cae a un jefe?
function Vfx.conJefe(p: Vector3): boolean
	for _, x in jefes() do
		if ((x.pos - p) * PLANO).Magnitude < x.ocupa + 4 then
			return true
		end
	end
	return false
end
-- En un ataque de línea nadie dice a quién iba: el primero que se le atraviesa, que ahí debe pegar lo que se dibuja. `medio`: la mitad del ancho
-- de su carril. De un jefe da su orilla, no su centro.
function Vfx.primero(d: Datos, medio: number): Vector3?
	local aqui = Vfx.centroDe(d)
	local mejor, donde = d.largo, nil :: Vector3?
	local function mira(p: Vector3, radio: number)
		local va = (p - aqui) * PLANO
		local lejos = va:Dot(d.dir) - radio * 0.6
		if lejos > -radio and lejos < mejor and (va - d.dir * va:Dot(d.dir)).Magnitude < medio + radio and math.abs(p.Y - aqui.Y) < 14 + radio then
			mejor, donde = lejos, p - d.dir * radio * 0.6
		end
	end
	for _, nombre in { "Enemigos", "Practica" } do
		local carpeta = workspace:FindFirstChild(nombre)
		for _, x in if carpeta then carpeta:GetChildren() else {} do
			if x:IsA("BasePart") and not x:GetAttribute("Caida") then
				mira(x.Position, x.Size.X / 2)
			end
		end
	end
	local suyo = if d.quien then Players:GetPlayerFromCharacter(d.quien) else nil
	if suyo and suyo:GetAttribute("Expuesto") then
		for _, j in Players:GetPlayers() do
			local c = j.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			if j ~= suyo and r and r:IsA("BasePart") and j:GetAttribute("Expuesto") and not Config.enPaz(suyo, j) then
				mira(r.Position, 2)
			end
		end
	end
	return donde
end
-- Un jefe es más grande que casi todo: lo que saliera detrás de él no se vería. Si desde la cámara alguno tapa `pie`, dice dónde se ve completo:
-- a un lado del jefe y un poco al fondo, de donde no haya muro, viéndolo a él y a quien mira. `medio`: la mitad del ancho de lo gigante.
local function alLado(cam: Camera, pie: Vector3, alto: number, medio: number): Foro?
	local ojo, tuyo = cam.CFrame.Position, Dibujo.tuCuerpo()
	local aTi = if tuyo then ((tuyo - ojo) * PLANO).Magnitude else 0
	local orilla = math.tan(math.rad(cam.FieldOfView / 2)) * cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y) * 0.92 -- la de la pantalla, por cada stud al fondo
	for _, x in jefes() do
		local va, vp = (x.pos - ojo) * PLANO, (pie - ojo) * PLANO
		local lejos, suyo = va.Magnitude, x.ocupa
		if not (lejos > math.max(6, aTi - 4)) or ((x.pos - pie) * PLANO).Magnitude > 70 then
			continue -- (el que queda entre tu cámara y tú se vuelve transparente: no tapa nada)
		end
		local u = va.Unit
		local lado, hasta = V(-u.Z, 0, u.X), u:Dot(vp) -- `hasta`: qué tan al fondo queda, viendo hacia el jefe
		if hasta < math.max(1, lejos - suyo) then
			continue -- queda delante de él, o el jefe está a espaldas de quien mira
		end
		if math.abs(lado:Dot(vp)) * lejos / hasta > suyo then
			continue -- se asoma por un lado: así se ve bien
		end
		local base = Vfx.suelo(x.pos + u * 5)
		local _, mide = Vfx.encuadra(base, alto, 0)
		local k = math.min(mide / alto, math.max(0.3, ((lejos + 5) * orilla - suyo - 2) / (medio * 2))) -- que quepa hacia arriba y hacia el lado
		local ancho = medio * k
		local sale = suyo + ancho + 2
		local banda, libre = if azar:NextNumber() < 0.5 then 1 else -1, 0
		local mapa = workspace:FindFirstChild("Mapa")
		if mapa then
			muros.FilterDescendantsInstances = { mapa }
		end
		for _, b in { banda, -banda } do
			local topa = if mapa then workspace:Raycast(base + ARRIBA * 4, lado * b * (sale + ancho), muros) else nil
			local hay = if topa then topa.Distance else sale + ancho
			if hay > libre + 1 then
				banda, libre = b, hay
			end
		end
		sale = math.min(sale, libre - ancho * 0.6)
		if sale < suyo + ancho * 0.3 then
			continue -- no hay lugar: detrás de él, como siempre
		end
		local lugar = Vfx.suelo(base + lado * banda * sale)
		return { pie = lugar, dir = (((lugar - ojo) * PLANO).Unit + lado * banda * 0.3).Unit, k = k, ajeno = true, afuera = lado * banda }
	end
	return nil
end
-- Y lo que le cae encima quedaría dentro de él, o detrás: le cae en un costado, por delante. Si le cae a alguien que nada más está cerca, no.
local function alFlanco(cam: Camera, pie: Vector3): Foro?
	for _, x in jefes() do
		local va, de = (x.pos - cam.CFrame.Position) * PLANO, (pie - x.pos) * PLANO
		if not (va.Magnitude > 6 and de.Magnitude < x.ocupa + 4) then
			continue
		end
		local u = va.Unit
		local lado = V(-u.Z, 0, u.X) * (if azar:NextNumber() < 0.5 then 1 else -1)
		if de.Magnitude < x.cuerpo + 3 or u:Dot(de) > 0 and math.abs(lado:Dot(de)) < x.cuerpo then
			local lugar = Vfx.suelo(x.pos + (lado * 0.86 - u * 0.5) * x.ocupa)
			return { pie = lugar, dir = ((lugar - cam.CFrame.Position) * PLANO).Unit, k = 1, ajeno = true }
		end
	end
	return nil
end
export type Planta = {
	detras: number?, -- a cuántos studs de quien ataca sale para los demás (def 12)
	fondo: number?, tras: number?, -- para quien ataca con el blanco pegado: cuánto se puede recorrer y qué tan detrás del blanco estaba (ver `aparta`)
	ancho: number?, -- la mitad de su ancho: si un jefe lo tapa, sale a su lado
	cima: number?, -- y hasta dónde llega con lo que levanta (def: lo que mide)
	flanco: boolean?, -- cae encima de su blanco: a un jefe, en un costado
}
-- `pie` y `alto`: dónde lo pone el ataque y cuánto mide.
function Vfx.foro(d: DeQuien, pie: Vector3, alto: number, op: Planta?): Foro
	local o: Planta = op or {}
	local suyo: Foro = { pie = pie, dir = d.dir, k = 1, ajeno = false }
	local cam = workspace.CurrentCamera
	if not cam then
		return suyo
	end
	local ojo, mira = cam.CFrame.Position, cam.CFrame.LookVector * PLANO
	local va = (pie - ojo) * PLANO
	local c = Vfx.centroDe(d)
	local enfrente, seVe = 1, true -- 1: justo adonde mira la cámara; 0: a un lado
	if mira.Magnitude > 0.01 then
		mira = mira.Unit
		local hondo = mira:Dot(va)
		enfrente = hondo / math.max(1, va.Magnitude)
		-- quien le pega a alguien que quedó entre él y su cámara, o atrás de ella (en el celular pasa al huir pegando), tampoco lo vería bien
		seVe = enfrente > 0.25 and (d.ajena or hondo > mira:Dot((c - ojo) * PLANO) - 4)
	end
	local junto = if not seVe then nil elseif o.flanco then alFlanco(cam, pie) elseif o.ancho then alLado(cam, pie, o.cima or alto, o.ancho) else nil
	if junto then
		return junto
	end
	if not d.ajena and seVe then
		if o.fondo then
			suyo.pie, suyo.k = Vfx.aparta(pie, o.fondo, o.tras)
		end
		return suyo
	end
	if d.ajena and va.Magnitude > alto * 0.95 and enfrente > 0.4 then
		return suyo -- desde aquí se ve entero, y en su lugar
	end
	local u = (c - ojo) * PLANO
	if u ~= u then
		return suyo -- un tramposo en una posición imposible
	end
	local lejos = math.max(o.detras or 12, 26 - u.Magnitude) -- si lo tienes encima, más allá: pegado a la cámara taparía todo
	u = if u.Magnitude > 1 then u.Unit else -d.dir
	local mapa = workspace:FindFirstChild("Mapa")
	if mapa then -- con un muro a la espalda, se queda de este lado
		muros.FilterDescendantsInstances = { mapa }
		local topa = workspace:Raycast(c + ARRIBA * 4, u * (lejos + 5), muros)
		if topa then
			lejos = math.clamp(topa.Distance - 5, 3, lejos)
		end
	end
	local lugar = Vfx.suelo(c + u * lejos)
	local _, mide = Vfx.encuadra(lugar, alto, 0)
	return { pie = lugar, dir = u, k = mide / alto, ajeno = true }
end

-- ===== Luces de un solo dibujo =====
-- Pegado a la cámara, un resplandor llenaría la pantalla: su tamaño nunca pasa de una parte de qué tan al fondo está.
local function cabe(pos: Vector3, tam: number, parte: number): number
	local cam = workspace.CurrentCamera
	local hondo = if cam then math.abs((pos - cam.CFrame.Position):Dot(cam.CFrame.LookVector)) else 100
	return math.min(tam, math.max(if hondo < JUNTO then 0.4 else 3, hondo * parte))
end
Vfx.cabe = cabe
function Vfx.halo(pos: Vector3, grande: number, color: Color3, t: number, brillo: number?)
	local tam = cabe(pos, grande, 0.95)
	Vfx.motas("FxHalo", CFrame.new(pos), { n = 1, color = color, tam = { tam * 0.5, tam, tam * 0.85 }, vida = { t }, alfa = { 0.05, 0.35, 1 }, brillo = brillo or 1.5, suma = 1, z = 1 })
end
function Vfx.estrella(pos: Vector3, grande: number, color: Color3, t: number, giro: number?)
	local tam = cabe(pos, grande, 0.6)
	Vfx.motas("FxBrillo", CFrame.new(pos), { n = 1, color = color, tam = { tam * 0.35, tam, 0 }, vida = { t }, alfa = { 0, 0, 0.4 }, giro = { giro or azar:NextNumber(-12, 12) }, gira = { -70, 70 }, brillo = 3.2, suma = 1, z = 2 })
end
-- Luz que se queda prendida un rato (lo esculpido se ve aunque se haga de noche).
function Vfx.alumbra(pos: Vector3, rango: number, color: Color3, brillo: number, t: number)
	-- la luz larga de un ataque fuerte, pegada a tu cabeza, te dejaba en blanco el cuerpo y el arma: que alumbre desde más arriba
	local tu = Dibujo.tuCuerpo()
	if tu and t > 0.7 and (pos - tu).Magnitude < 16 then
		pos, brillo = Vector3.new(pos.X, math.max(pos.Y, tu.Y + 18), pos.Z), brillo * 0.7
	end
	local p = parte(BOLA, Vector3.one * 0.2, CFrame.new(pos), color, NEON, 1)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, rango, 0, false
	l.Parent = p
	animar(l, 0.15, { Brightness = brillo })
	Dibujo.espera(math.max(0.15, t - 0.3), function()
		animar(l, 0.3, { Brightness = 0 })
	end)
	Debris:AddItem(p, t + 0.05)
end
-- Aro que se abre atravesado a `dir` (rodea a un proyectil, a quien embiste…).
function Vfx.aro(pos: Vector3, dir: Vector3, radio: number, color: Color3, t: number, brillo: number?)
	Vfx.motas("FxAro", Vfx.hacia(pos, dir), { n = 1, color = color, tam = { radio * 0.5, radio * 1.6, radio * 2.1 }, vida = { t }, vel = { 0.5 }, alfa = { 0, 0.1, 1 }, giro = { 0, 360 }, mira = Enum.ParticleOrientation.VelocityPerpendicular, brillo = brillo or 2, suma = 0.9 })
end
-- Fogonazo: resplandor, reventón de púas, estrella y luz que alumbra alrededor.
function Vfx.fogonazo(pos: Vector3, grande: number, color: Color3, t: number?)
	local dura, tam = t or 0.34, cabe(pos, grande, 0.52)
	Vfx.halo(pos, tam * 1.7, color, dura * 1.1)
	Vfx.motas("FxEstallido", CFrame.new(pos), { n = 1, color = color, tam = { tam * 0.8, tam * 1.35 }, vida = { dura }, alfa = { 0, 0, 0.2 }, giro = { 0, 360 }, brillo = 3, suma = 0.95, z = 1.5 })
	Vfx.estrella(pos, tam * 1.2, color, dura * 0.8)
	Dibujo.destello(pos, color, math.min(60, tam * 3 + 8), dura)
end

-- Chispas largas que salen disparadas.
function Vfx.chispas(p: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, c1: Color3, c2: Color3)
	Vfx.motas("FxRaya", Vfx.hacia(p, dir), { n = n, color = c2, color2 = c1, tam = { 1.8, 1.3, 0 }, vida = { 0.2, 0.45 }, vel = { fuerza * 0.4, fuerza }, abre = abre, freno = 3, cae = 24, mira = Enum.ParticleOrientation.VelocityParallel, estira = { -0.8 }, brillo = 3, suma = 1 })
end
-- Rachas de viento con forma de media luna.
function Vfx.rachas(p: Vector3, dir: Vector3, n: number, tam: number, fuerza: number, abre: number, color: Color3)
	Vfx.motas("FxViento", Vfx.hacia(p, dir), { n = n, color = color, tam = { tam * 0.6, tam, tam * 1.1 }, vida = { 0.22, 0.4 }, vel = { fuerza * 0.6, fuerza }, abre = abre, freno = 4, alfa = { 0.2, 0.35, 1 }, giro = { 0, 360 }, gira = { -200, 200 }, brillo = 1.6, suma = 0.8 })
end
-- Corte de luz: aparece de golpe, cruza y se apaga. Con giro 0 va de abajo a la izquierda hacia arriba a la derecha.
function Vfx.corte(p: Vector3, tam: number, giro: number, color: Color3, t: number)
	Vfx.motas("FxCorte", CFrame.new(p), { n = 1, color = color, tam = { tam, tam * 1.12 }, vida = { t }, alfa = { 0, 0, 0.3 }, giro = { giro }, brillo = 3.2, suma = 1, z = 1.6 })
end
-- Lo que miden las nubes que nacen junto a la cámara: ninguna pasa de una parte de su distancia, que con tres ya no se ve la pelea.
function Vfx.apenas(pos: Vector3, tam: { number }, parte: number): { number }
	local cam = workspace.CurrentCamera
	local lejos = if cam then (cam.CFrame.Position - pos).Magnitude else 99
	if lejos > 18 then
		return tam
	end
	local k = math.min(1, math.max(0.7, lejos * parte) / math.max(0.01, table.unpack(tam)))
	local otro = table.create(#tam, 0)
	for i, x in tam do
		otro[i] = x * k
	end
	return otro
end
-- Polvo del piso que se abre y se asienta.
function Vfx.polvo(p: Vector3, n: number, radio: number, color: Color3?)
	Vfx.motas("Humo", CFrame.new(Vfx.suelo(p) + ARRIBA), { n = math.max(2, math.floor(n * 0.75)), color = color or Vfx.TIERRA, area = V(radio, 0.5, radio), tam = Vfx.apenas(p, { radio * 0.35, radio * 0.6, radio * 0.7 }, 0.2), vida = { 0.4, 0.8 }, vel = { radio, radio * 2.2 }, abre = 80, freno = 3.5, sube = 3, brillo = 1, suma = 0, alfa = { 0, 0.05, 0.3 } })
end
-- Humo de color que se enrosca y se deshace. `suma` cerca de 0 = espeso, cerca de 1 = pura luz.
function Vfx.vaho(pos: Vector3, radio: number, n: number, t: number, color: Color3, color2: Color3, suma: number?, brillo: number?)
	Vfx.motas("FxHumo", CFrame.new(pos), { n = n, color = color, color2 = color2, area = V(radio, radio * 0.25, radio), tam = Vfx.apenas(pos, { radio * 0.55, radio, radio * 1.15 }, 0.3), vida = { t * 0.6, t }, vel = { radio * 0.2, radio * 0.9 }, abre = 90, freno = 2.4, sube = 4, brillo = brillo or 1.3, suma = suma or 0.55, alfa = { 0.1, 0.25, 1 }, giro = { 0, 360 }, gira = { -40, 40 } })
end
-- Estallido de rayos rectos desde un punto.
function Vfx.rayos(p: Vector3, r0: number, r1: number, color: Color3, t: number)
	Vfx.motas("FxRayos", CFrame.new(p), { n = 1, color = color, tam = { r0 * 2, r1 * 2 }, vida = { t }, giro = { 0, 360 }, brillo = 2.3, suma = 1, z = 1 })
end
-- Luz que se junta desde todos lados hacia `p` antes de soltar el golpe.
function Vfx.junta(p: Vector3, radio: number, n: number, color: Color3, t: number)
	for i = 1, math.ceil(cupo(n) * detalle(p)) do
		local fuera = azar:NextUnitVector() * V(1, 0.7, 1)
		Vfx.raya("FxRaya", p + fuera * radio, p + fuera * radio * 0.15, radio * 0.12, color, t * 0.4, { entra = t * (0.55 + 0.4 * i / n), w0 = 0.2 })
	end
end

export type Piso = { gira: number?, entra: number?, brillo: number?, suma: number?, alfa: { number }?, alto: number?, giro: number?, cede: boolean? } -- cede: ver Estampa
local ACUESTA = A(0, -math.pi / 2, 0) * A(math.pi / 2, 0, 0) -- la cinta corre hacia atrás y su ancho va de lado a lado
-- Dibujo grande tendido en el plano XZ de `cf` (sellos, ondas, grietas). Crece de r0 a r1 y se apaga según `alfa`.
function Vfx.lamina(que: string, cf: CFrame, r0: number, r1: number, t: number, color: Color3, op: Piso?)
	Gasto.estrena(que)
	local o: Piso = op or {}
	local id = Imagenes.de(que)
	if not id then
		Dibujo.anillo(cf, r0, r1, math.max(0.6, r1 * 0.08), color, t)
		return
	end
	local base = cf * A(0, o.giro or 0, 0)
	local p = parte(BLOQUE, Vector3.one * 0.1, base, color, NEON, 1)
	local a, b = ancla(CFrame.new(0, 0, -r0) * ACUESTA, p), ancla(CFrame.new(0, 0, r0) * ACUESTA, p)
	local v = Instance.new("Beam")
	v.Attachment0, v.Attachment1, v.Width0, v.Width1 = a, b, r0 * 2, r0 * 2
	v.Texture, v.TextureMode, v.TextureLength, v.TextureSpeed = id, Enum.TextureMode.Stretch, 1, 0
	v.Color, v.LightInfluence = ColorSequence.new(color), 0
	Dibujo.encender(v, o.brillo or 1.8, o.suma or 0.8)
	v.FaceCamera, v.Segments = false, 1
	v.Parent = p
	local entra = o.entra or t
	animar(a, entra, { Position = V(0, 0, -r1) }, Enum.EasingStyle.Quart)
	animar(b, entra, { Position = V(0, 0, r1) }, Enum.EasingStyle.Quart)
	animar(v, entra, { Width0 = r1 * 2, Width1 = r1 * 2 }, Enum.EasingStyle.Quart)
	if o.gira then
		animar(p, t, { CFrame = base * A(0, o.gira, 0) }, Enum.EasingStyle.Sine)
	end
	local alfa = o.alfa or { 0, 0.05, 0.3, 1 }
	durante(t, function(f)
		local i = f * (#alfa - 1)
		local n = math.min(math.floor(i), #alfa - 2)
		local va = alfa[n + 1] + (alfa[n + 2] - alfa[n + 1]) * (i - n)
		v.Transparency = NumberSequence.new(if o.cede then Vfx.cede(base.Position, r1, va) else va)
	end)
	Debris:AddItem(p, t + 0.05)
end
-- Lo mismo acostado sobre el piso (o a la altura `alto`: un sello en el cielo). `dir` = hacia dónde ve su lado de arriba.
function Vfx.piso(que: string, pos: Vector3, r0: number, r1: number, t: number, color: Color3, op: Piso?, dir: Vector3?)
	local centro = Vfx.suelo(pos) + ARRIBA * (op and op.alto or 0.5)
	Vfx.lamina(que, if dir then CFrame.lookAt(centro, centro + dir) else CFrame.new(centro), r0, r1, t, color, op)
end

-- Un dibujo tendido que alguien más mueve (una mira, un sello que gira bajo los pies): la pieza trae puesta su cinta.
function Vfx.disco(que: string, radio: number, color: Color3, brillo: number?, suma: number?): (BasePart, Beam)
	Gasto.estrena(que)
	local p = parte(BLOQUE, Vector3.one * 0.1, CFrame.new(0, -60, 0), color, NEON, 1)
	local v = Instance.new("Beam")
	v.Attachment0, v.Attachment1 = ancla(CFrame.new(0, 0, -radio) * ACUESTA, p), ancla(CFrame.new(0, 0, radio) * ACUESTA, p)
	v.Width0, v.Width1 = radio * 2, radio * 2
	v.Texture, v.TextureMode, v.TextureLength, v.TextureSpeed = Imagenes.de(que) or "", Enum.TextureMode.Stretch, 1, 0
	v.Color, v.LightInfluence = ColorSequence.new(color), 0
	Dibujo.encender(v, brillo or 1.8, suma or 0.85)
	v.Transparency = NumberSequence.new(if Imagenes.de(que) then 0 else 1)
	v.FaceCamera, v.Segments = false, 1
	v.Parent = p
	return p, v
end
-- Una banda tendida de `largo` por `ancho` que corre hacia el frente (-Z) de la pieza que la trae. `espejo` = su lado encendido
-- queda del otro lado.
function Vfx.banda(que: string, ancho: number, largo: number, color: Color3, color2: Color3, veces: number, corre: number, claro: number, espejo: boolean?): (BasePart, Beam)
	local p, v = Vfx.disco(que, largo / 2, color, 2, 0.85)
	local a, b = v.Attachment0 :: Attachment, v.Attachment1 :: Attachment
	v.Attachment0, v.Attachment1 = b, a -- nace atrás y termina al frente
	if espejo then
		a.CFrame *= A(math.pi, 0, 0)
		b.CFrame *= A(math.pi, 0, 0)
	end
	v.Width0, v.Width1, v.TextureLength, v.TextureSpeed = ancho, ancho, veces, corre
	v.Color, v.Transparency = ColorSequence.new(color2, color), NumberSequence.new(if v.Texture ~= "" then claro else 1)
	return p, v
end

-- ===== Cintas con dibujo =====
local function cinta(id: string, a: Attachment, b: Attachment, w0: number, w1: number, c0: Color3, c1: Color3, brillo: number, suma: number): Beam
	local v = Instance.new("Beam")
	v.Attachment0, v.Attachment1, v.Width0, v.Width1 = a, b, w0, w1
	v.Texture, v.TextureMode, v.TextureLength, v.TextureSpeed = id, Enum.TextureMode.Stretch, 1, 0
	v.Color, v.Transparency = ColorSequence.new(c0, c1), NumberSequence.new(0)
	Dibujo.encender(v, brillo, suma)
	v.LightInfluence = 0
	v.Parent = a
	Dibujo.gastar(1)
	return v
end

export type Tajo = {
	entra: number?, -- cuánto tarda en barrer el arco
	barre: number?, -- qué tanto gira mientras entra (0 a 1 del arco)
	brillo: number?, fondo: Color3?, -- color de la capa de atrás
	crece: number?, -- cuánto se aleja mientras se apaga
	grueso: number?, -- cuánto se abren sus dos caras (radianes): así también se ve de canto
	exacto: boolean?, -- a la medida justa del ángulo (barridos de jefe)
	quema: boolean?, -- con `exacto`: es lo que queda marcado en el piso
}
-- Círculo de cubitos acostado en el piso, listo para `colocar`: regresa sus pedazos y cuánto mide de radio. Hay de tres tamaños para que el
-- cubo siempre se vea parecido. El relleno trae tono 0.5 y la orilla 1.
local PLATOS = { { nombre = "DiscoA", radio = 4 }, { nombre = "DiscoB", radio = 8 }, { nombre = "DiscoC", radio = 16 } }
function Vfx.plato(radio: number): ({ Trozo }, number)
	local mejor = PLATOS[1]
	for _, x in PLATOS do
		if math.abs(math.log(radio / x.radio)) < math.abs(math.log(radio / mejor.radio)) then
			mejor = x
		end
	end
	return Vfx.cuerpo(mejor.nombre), mejor.radio
end

-- Los tajos esculpidos son dibujos animados en cubitos: nace, se abre completo, se rompe y quedan trazos. Hay gruesos (Tajo) y delgados
-- (Hoja), de varios largos. Cada juego de piezas se guarda al terminar y se vuelve a usar en el siguiente golpe.
type Filo = { nombre: string, abre: number, cuadros: number }
local GRUESOS: { Filo } = { { nombre = "TajoA", abre = 150, cuadros = 4 }, { nombre = "TajoB", abre = 206, cuadros = 4 }, { nombre = "TajoC", abre = 344, cuadros = 4 } }
local DELGADOS: { Filo } = { { nombre = "HojaA", abre = 150, cuadros = 3 }, { nombre = "HojaB", abre = 206, cuadros = 3 }, { nombre = "TajoC", abre = 344, cuadros = 4 } }
local GUARDADO = CFrame.new(0, 4000, 0)
local libres: { [string]: { { Trozo } } } = {}
local function prestar(nombre: string): { Trozo }
	local r = table.remove(libres[nombre] or {}) or Vfx.cuerpo(nombre)
	Dibujo.gastar(#r)
	return r
end
local function devolver(nombre: string, trozos: { Trozo })
	local lista = libres[nombre] or {}
	libres[nombre] = lista
	if #lista >= 6 then
		Vfx.quita(trozos)
		return
	end
	for _, x in trozos do
		x.p.CFrame, x.p.Transparency = GUARDADO, 0
	end
	table.insert(lista, trozos)
end
-- Los cuatro tonos de una pieza de luz, del filo hacia adentro.
function Vfx.pinta(trozos: { Trozo }, filo: Color3, claro: Color3, vivo: Color3, hondo: Color3)
	for _, x in trozos do
		if x.tono then
			x.p.Color = if x.tono > 0.9 then filo elseif x.tono > 0.6 then claro elseif x.tono > 0.4 then vivo else hondo
		end
	end
end
-- Barrido de jefe: la punta va siempre donde de verdad está pegando. Son cuatro cuadros llegando (el cuarto ya está completo), se rompe y
-- quedan trazos. Hay piezas de 150 grados y de casi la vuelta entera; con otra medida regresa false.
-- `quema`: lo que deja marcado en el piso; aparece detrás de la punta, aplastado, y se borra.
local function siega(base: CFrame, radio: number, desde: number, hasta: number, color: Color3, color2: Color3, t: number, o: Tajo): boolean
	local abre = math.abs(hasta - desde)
	local nombre = if math.abs(abre - 150) < 12 then "GranA" elseif abre > 320 then "GranC" else nil
	if not nombre or not Vfx.hay(nombre .. "1") then
		return false
	end
	local mide = math.rad(if nombre == "GranA" then 150 else 344)
	local entra, quema = math.max(0.06, o.entra or 0.1), o.quema == true
	local total = entra + t
	local fondo = o.fondo or color2:Lerp(Color3.new(), 0.45)
	local plano = base * A(0, math.rad((desde + hasta) / 2), 0) * (if hasta > desde then CFrame.identity else A(0, 0, math.pi))
	local k, crece = radio / 10, (o.crece or 1.03) - 1
	local alto = k * (o.grueso or 0.4)
	local puesto, trozos = 0, nil :: { Trozo }?
	durante(total, function(f)
		local s = f * total
		local p = math.min(1, s / entra)
		local va = if f >= 1 then 0 elseif quema then (if p < 0.6 then 0 else 5) elseif p < 1 then 1 + math.floor(p * 4) elseif s < entra + t * 0.3 then 4 elseif s < entra + t * 0.66 then 5 else 6
		if va ~= puesto then
			if trozos then
				devolver(nombre .. puesto, trozos)
				trozos = nil
			end
			puesto = va
			if va > 0 then
				local otros = prestar(nombre .. va)
				trozos = otros
				if quema then
					Vfx.pinta(otros, color, color:Lerp(color2, 0.5), color2, fondo)
				else
					Vfx.pinta(otros, color:Lerp(BLANCO, 0.45), color, color:Lerp(color2, 0.7), fondo)
				end
			end
		end
		if not trozos then
			return
		end
		if quema then
			colocar(trozos, plano, V(k, 0.12, k))
			for _, x in trozos do
				x.p.Transparency = math.clamp((s - entra) / t, 0, 1) ^ 1.6
			end
			return
		end
		local r = k * (1 + crece * math.max(0, s - entra) / t)
		colocar(trozos, plano * A(0, if p < 1 then (p - va / 4) * mide else 0, 0), V(r, alto, r))
	end)
	return true
end

-- Tajo: media luna en el plano XZ de `base`, con el filo afuera. Va de `desde` a `hasta` grados (0 = al frente, positivo = izquierda).
-- Con `exacto` (barridos de jefe: lo que se ve tiene que medir lo mismo que lo que pega) usa las piezas grandes, y si no hay de esa medida, cintas.
function Vfx.tajo(base: CFrame, radio: number, desde: number, hasta: number, ancho: number, color: Color3, color2: Color3, t: number, op: Tajo?)
	local o: Tajo = op or {}
	local abre = math.abs(hasta - desde)
	local hoja: Filo?, falta = nil, 34
	if o.exacto then
		if siega(base, radio, desde, hasta, color, color2, t, o) then
			return
		end
	else
		for _, x in if ancho < radio * 0.4 then DELGADOS else GRUESOS do
			if math.abs(abre - x.abre) < falta and Vfx.hay(x.nombre .. "1") then
				hoja, falta = x, math.abs(abre - x.abre)
			end
		end
	end
	if not hoja then
		Vfx.barrida(base, radio, desde, hasta, ancho, color, color2, t, o)
		return
	end
	local corte1: Filo, rumbo = hoja, math.rad((desde + hasta) / 2)
	if corte1.abre > 300 then -- una vuelta entera con la cámara encima: sólo la mitad de enfrente, para que no le pase por debajo
		local cam = workspace.CurrentCamera
		local v = if cam then base:PointToObjectSpace(cam.CFrame.Position) else Vector3.one * 999
		if math.abs(v.Y) < 12 and v.X * v.X + v.Z * v.Z < (radio * 1.4 + 5) ^ 2 then
			corte1, rumbo, abre = GRUESOS[2], math.atan2(v.X, v.Z), 200
		end
	end
	local entra, cuantos, nombre = o.entra or 0.1, corte1.cuadros, corte1.nombre
	local total = entra + t * 1.05
	-- a qué hora empieza cada cuadro
	local horas = if cuantos == 4 then { 0, entra * 0.75, entra + t * 0.36, entra + t * 0.72 } else { 0, entra * 0.75 + t * 0.3, entra + t * 0.66 }
	local fondo = o.fondo or color2:Lerp(Color3.new(), 0.45)
	local lado = if hasta > desde then 1 else -1
	local plano = base * A(0, rumbo, 0) * (if lado > 0 then CFrame.identity else A(0, 0, math.pi))
	local barre, crece = math.rad(abre) * (o.barre or 0.55) * 0.55, (o.crece or 1.06) - 1
	local puesto, trozos = 0, nil :: { Trozo }?
	durante(total, function(f)
		local s = f * total
		if f >= 1 then
			if trozos then
				devolver(nombre .. puesto, trozos)
				trozos = nil
			end
			return
		end
		local va = puesto
		while va < cuantos and s >= horas[va + 1] do
			va += 1
		end
		if va ~= puesto then
			if trozos then
				devolver(nombre .. puesto, trozos)
			end
			local otros = prestar(nombre .. va)
			trozos, puesto = otros, va
			Vfx.pinta(otros, color:Lerp(BLANCO, 0.85), color:Lerp(BLANCO, 0.2), color:Lerp(color2, 0.6), fondo)
		end
		if trozos then
			local sale = 1 - (1 - math.min(1, s / (entra * 1.4))) ^ 3
			local k = radio / 10 * (0.93 + 0.07 * sale + crece * math.max(0, s - entra) / t)
			colocar(trozos, plano * A(0, -barre * (1 - sale) + 0.05 * f, 0), V(k, k, k))
		end
	end)
end
-- La misma media luna hecha de cintas: con cualquier ángulo y a la medida exacta.
function Vfx.barrida(base: CFrame, radio: number, desde: number, hasta: number, ancho: number, color: Color3, color2: Color3, t: number, o: Tajo)
	local lleno, filo, roto = Imagenes.de("FxCintaTajo"), Imagenes.de("FxCintaFilo"), Imagenes.de("FxCintaRoto")
	if not lleno or not filo or not roto then
		Dibujo.mediaLuna(base, radio, desde, hasta, color, color2, ancho * 0.7, t)
		return
	end
	local entra = o.entra or 0.1
	local total = math.rad(hasta - desde)
	local n = math.max(1, math.ceil(math.abs(total) / math.rad(62)))
	local paso = total / n
	local mango = 4 / 3 * math.tan(math.abs(paso) / 4)
	local tuerce = if paso > 0 then A(0, math.pi, 0) * A(math.pi / 2, 0, 0) else A(-math.pi / 2, 0, 0) -- X hacia donde avanza, Y hacia afuera
	local giro = -total * (o.barre or 0.55)
	local eje = parte(BLOQUE, Vector3.one * 0.1, base * A(0, giro, 0), color, NEON, 1)
	animar(eje, entra, { CFrame = base }, QUAD, SALE)
	Debris:AddItem(eje, entra + t * 1.9 + 0.1)
	-- capa: dibujo, ancho, radio, color de la cola y de la punta, brillo, cuánto suma, cuánto dura, cuánto crece y cuánto se ladea
	local function capa(id: string, w: number, r: number, c0: Color3, c1: Color3, brillo: number, suma: number, dura: number, crece: number, z: number, alza: number)
		local anclas: { Attachment } = {}
		local cara = tuerce * A(if paso > 0 then alza else -alza, 0, 0)
		for i = 0, n do
			local gira = A(0, math.rad(desde) + paso * i, 0)
			local x = ancla(gira * CFrame.new(0, 0, -r) * cara * CFrame.new(0, -w / 2, 0), eje)
			anclas[i + 1] = x
			Dibujo.espera(entra * 0.8, function()
				animar(x, dura, { Position = gira * V(0, 0, -(r * crece - w * 0.06)) }, QUAD, SALE)
			end)
		end
		for i = 1, n do
			local v = cinta(id, anclas[i], anclas[i + 1], w * 0.55, w * 0.55, c0:Lerp(c1, (i - 1) / n), c0:Lerp(c1, i / n), brillo, suma)
			v.TextureLength = 1 / n
			v:SetTextureOffset((i - 1) / n)
			v.CurveSize0, v.CurveSize1, v.ZOffset, v.FaceCamera = mango * (r - w / 2), mango * (r - w / 2), z, false
			animar(v, entra, { Width0 = w, Width1 = w }, QUAD, SALE)
			Dibujo.espera(entra * 0.8, function()
				animar(v, dura, { CurveSize0 = mango * r * crece, CurveSize1 = mango * r * crece, Width0 = 0, Width1 = 0 }, QUAD, ENTRA)
			end)
		end
	end
	local crece = o.crece or 1.06
	local b, g = o.brillo or 1, o.grueso or 0.5
	local fondo = o.fondo or color2
	capa(filo, ancho * 1.6, radio * 0.99, fondo:Lerp(Color3.new(), 0.25), fondo, 1.8 * b, 0.6, t * 1.1, crece, 0, -g)
	capa(lleno, ancho, radio, color2:Lerp(color, 0.4), color, 2.2 * b, 0.85, t * 0.95, crece, 0.15, g)
	capa(roto, ancho * 1.7, radio * 1.02, color2, color, 2 * b, 1, t * 1.8, crece * 1.08, 0.1, -g * 0.4)
end

export type Raya = { entra: number?, veces: number?, corre: number?, brillo: number?, suma: number?, w0: number?, color2: Color3?, queda: number? }
-- Cinta recta de frente a la cámara: sale de `de`, llega a `a` y se adelgaza. `veces` = cuántas veces se repite su dibujo.
function Vfx.raya(que: string, de: Vector3, a: Vector3, grueso: number, color: Color3, t: number, op: Raya?)
	Gasto.estrena(que)
	local o: Raya = op or {}
	local cam, ancho = workspace.CurrentCamera, grueso
	if cam then -- si pasa pegada a la cámara se adelgaza, para no borrar la pantalla
		local ojo, va = cam.CFrame.Position, a - de
		local f = math.clamp((ojo - de):Dot(va) / math.max(0.01, va:Dot(va)), 0, 1)
		ancho *= math.clamp((ojo - (de + va * f)).Magnitude / (grueso * 4), 0.12, 1)
	end
	local entra, queda = o.entra or 0.06, o.queda or 0
	local p, q = ancla(CFrame.new(de)), ancla(CFrame.new(de:Lerp(a, 0.1)))
	local v = cinta(Imagenes.de(que) or "", p, q, (o.w0 or 1) * ancho, ancho, o.color2 or color, color, o.brillo or 2.6, o.suma or 1)
	v.TextureLength, v.TextureSpeed, v.FaceCamera, v.Segments = o.veces or 1, o.corre or 0, true, 1
	animar(q, entra, { Position = a }, QUAD, SALE)
	Dibujo.espera(entra + queda, function()
		animar(v, t, { Width0 = 0, Width1 = 0 }, QUAD, ENTRA)
	end)
	Debris:AddItem(p, entra + queda + t + 0.05)
	Debris:AddItem(q, entra + queda + t + 0.05)
end
export type Cinta = {
	entra: number?, queda: number?, -- cuánto tarda en recorrerse y cuánto se queda entera
	veces: number?, corre: number?, -- cuántas veces cabe su dibujo a lo largo y qué tan rápido corre
	brillo: number?, suma: number?, color2: Color3?, -- color de la cola
	anchos: { number }?, -- uno por punto, multiplica a `ancho`; si falta, termina en punta por los dos lados
	padre: BasePart?, -- los puntos son relativos a esta pieza y se mueven con ella
	z: number?,
}
-- Cinta curva de frente a la cámara que pasa por esos puntos: se va dibujando, se queda y se adelgaza desde la cola.
function Vfx.cinta(que: string, puntos: { Vector3 }, ancho: number, color: Color3, t: number, op: Cinta?)
	Gasto.estrena(que)
	local o: Cinta = op or {}
	local n = #puntos - 1
	local id = Imagenes.de(que) or ""
	local entra, queda, brillo, suma = o.entra or 0.12, o.queda or 0, o.brillo or 2.6, o.suma or 1
	local veces, corre, cola = o.veces or 1, o.corre or 0, o.color2 or color
	local function grueso(i: number): number
		local lista = o.anchos
		return ancho * (if lista then lista[math.min(i + 1, #lista)] else math.sin(math.pi * math.clamp(0.06 + 0.88 * i / n, 0, 1)) ^ 0.7)
	end
	local anclas: { Attachment } = {}
	for i = 0, n do
		local antes, luego = puntos[math.max(1, i)], puntos[math.min(n + 1, i + 2)]
		local dir = luego - antes
		local cf = CFrame.new(puntos[i + 1])
		if dir.Magnitude > 0.01 then
			cf = Vfx.hacia(puntos[i + 1], dir) * A(0, 0, math.pi / 2) -- su lado X mira hacia donde avanza la cinta
		end
		anclas[i + 1] = ancla(cf, o.padre)
	end
	for i = 1, n do
		local a, b = anclas[i], anclas[i + 1]
		local largo = (puntos[i + 1] - puntos[i]).Magnitude
		Dibujo.espera((i - 1) / n * entra, function()
			if not a.Parent then
				return
			end
			local w0, w1 = grueso(i - 1), grueso(i)
			local v = cinta(id, a, b, w0 * 0.3, w1 * 0.1, cola:Lerp(color, (i - 1) / n), cola:Lerp(color, i / n), brillo, suma)
			v.TextureLength, v.TextureSpeed, v.FaceCamera, v.ZOffset = veces / n, corre, true, o.z or 0
			v:SetTextureOffset((i - 1) / n * veces % 1)
			v.CurveSize0, v.CurveSize1, v.Segments = largo / 3, largo / 3, 6
			animar(v, 0.06, { Width0 = w0, Width1 = w1 })
			Dibujo.espera(entra * (1 - (i - 1) / n * 0.6) + queda, function()
				animar(v, t, { Width0 = 0, Width1 = 0 }, QUAD, ENTRA)
			end)
		end)
	end
	for _, x in anclas do
		Debris:AddItem(x, entra * 2 + queda + t + 0.1)
	end
end
-- Lo que gira alrededor de quien juega no debe pasar pegado a su cámara: ahí cada cubo se vería enorme y taparía la pelea.
local function holgura(pie: Vector3, radio: number, alto: number): number
	local cam = workspace.CurrentCamera
	if not cam then
		return 1
	end
	local v = cam.CFrame.Position - pie
	local lejos = math.sqrt(v.X * v.X + v.Z * v.Z)
	if v.Y > alto + 5 or v.Y < -5 or lejos > radio * 1.3 + 4 then
		return 1
	end
	return math.clamp(lejos * 0.55, math.min(2.6, radio), radio) / radio
end
export type Espiral = { entra: number?, queda: number?, suma: number? } -- `suma` menor que 0.6: humo, sombra o arena, que no se queman de blanco
-- Hilos de cubos que suben enroscados alrededor de `pie` mientras giran. r0 abajo, r1 arriba. Con `ancho` de 5 o más es un remolino entero.
function Vfx.espiral(pie: Vector3, r0: number, r1: number, alto: number, hilos: number, ancho: number, color: Color3, color2: Color3, t: number, op: Espiral?)
	local o: Espiral = op or {}
	local cabe = holgura(pie, math.max(r0, r1), alto)
	local radio, entra, queda = math.max(r0, r1) * cabe, o.entra or 0.12, o.queda or 0
	local bajo = cabe < 1 and ancho < 5 -- quien lo mira está adentro: da vueltas a ras del piso y no le tapa la vista
	local total, fase = entra * 2 + queda + t, azar:NextNumber(0, 6)
	if ancho >= 5 then -- tan ancho que es un remolino entero: arena, ceniza, viento
		local embudo, vuelta = Vfx.cuerpo("Torbellino", nil, color), azar:NextNumber(5, 9)
		local boca = if r1 >= r0 then CFrame.identity else CFrame.new(0, alto, 0) * A(math.pi, 0, 0)
		durante(total, function(f)
			if f >= 1 then
				Vfx.quita(embudo)
				return
			end
			local s = f * total
			local sube, sale = 1 - (1 - math.min(1, s / (entra * 1.6))) ^ 2, math.clamp((s - entra * 2 - queda) / t, 0, 1)
			local k = radio / 9 * (0.5 + 0.5 * sube) * (1 + 0.35 * sale)
			colocar(embudo, CFrame.new(pie) * A(0, fase + s * vuelta, 0) * boca, V(k, alto / 17 * math.max(0.03, sube * (1 - sale)), k))
		end)
		return
	end
	local grande = radio > 8
	local forma = if r1 > r0 * 1.35 then "Abre" elseif r1 < r0 * 0.74 then "Cierra" else ""
	local nombre = if bajo then "GiroBajo" elseif grande then "GiroGrande" .. forma elseif forma ~= "" then "Giro" .. forma elseif hilos < 3 then "Giro2" else "Giro3"
	local trozos = prestar(nombre)
	local solido = (o.suma or 1) < 0.6 -- humo, sombra, arena: el filo no se quema
	Vfx.pinta(trozos, color:Lerp(BLANCO, if solido then 0.3 elseif bajo then 0.55 else 0.8), color:Lerp(BLANCO, 0.2), color, if solido then color2 else color2:Lerp(color, 0.3))
	local mide, alza = if bajo then 6.5 elseif grande then 12 else 5, if bajo then 2.6 elseif grande then 18 else 10
	local sube1 = if bajo then math.min(alto, 2.6) else alto
	durante(total, function(f)
		if f >= 1 then
			devolver(nombre, trozos)
			return
		end
		local s = f * total
		local sube, sale = 1 - (1 - math.min(1, s / (entra * 1.6))) ^ 2, math.clamp((s - entra * 2 - queda) / t, 0, 1)
		for _, x in trozos do -- se deshace por tonos: primero la cola honda, al final la punta blanca
			local tono = x.tono or 1
			x.p.Transparency = if sale > (if tono < 0.3 then 0.2 elseif tono < 0.6 then 0.5 else 0.85) then 1 else 0
		end
		local k = radio / mide * (1 + 0.12 * sale)
		colocar(trozos, CFrame.new(pie + ARRIBA * sube1 * 0.25 * sale) * A(0, fase + s * 7, 0), V(k, sube1 / alza * math.max(0.03, sube * (1 - 0.3 * sale)), k))
	end)
end
-- Columna de luz del piso al cielo.
function Vfx.pilar(pos: Vector3, radio: number, alto: number, color: Color3, color2: Color3, t: number)
	local pie = Vfx.suelo(pos)
	Vfx.raya("FxCintaEnergia", pie, pie + ARRIBA * alto, radio * 2.6, color, t, { entra = 0.09, veces = 2, corre = 2.4, brillo = 1.8, suma = 0.85, color2 = color2, queda = 0.1 })
	Vfx.raya("FxCintaEnergia", pie, pie + ARRIBA * alto, radio, BLANCO, t * 0.8, { entra = 0.07, veces = 1.5, corre = 3.4, brillo = 3, queda = 0.08 })
	Vfx.piso("FxAro", pie, radio * 0.6, radio * 3, 0.45, color2, { alto = 0.55 })
	Vfx.motas("FxRaya", CFrame.new(pie), { n = 14, color = color, area = V(radio * 2, 1, radio * 2), tam = { 2.4, 1.6, 0 }, vida = { 0.35, 0.8 }, vel = { 24, 60 }, abre = 4, mira = Enum.ParticleOrientation.VelocityParallel, estira = { -1 }, brillo = 2.6, suma = 1 })
end

-- Estela con dibujo que va dejando una pieza que se mueve. `suma` baja (0.1 a 0.3): se ve oscura, tapa en vez de alumbrar.
function Vfx.cola(p: BasePart, que: string, ancho: number, color: Color3, color2: Color3, t: number, plana: boolean?, suma: number?)
	Gasto.estrena(que)
	local c = Instance.new("Trail")
	local medio = ancho * Vfx.talla / 2
	local lado = if plana then V(medio, 0, 0) else V(0, medio, 0)
	c.Attachment0, c.Attachment1 = ancla(CFrame.new(lado), p), ancla(CFrame.new(-lado), p)
	c.Texture = Imagenes.de(que) or ""
	c.TextureMode, c.TextureLength = Enum.TextureMode.Stretch, 1
	c.Color, c.Transparency, c.WidthScale = ColorSequence.new(color, color2), NumberSequence.new(0, 1), curva({ 1, 0.8, 0.15 })
	c.Lifetime, c.LightEmission, c.LightInfluence, c.FaceCamera = t, suma or 0.95, 0, not plana
	c.Brightness = if suma and suma < 0.6 then 1 elseif Dibujo.destellos() then 2.4 else 1
	c.Parent = p
end

-- Cintas con cabeza de estrella que giran alrededor de un punto mientras se abren.
function Vfx.orbitas(centro: Vector3, cuantas: number, radio: number, alto: number, t: number, color: Color3, color2: Color3)
	local n = math.max(1, math.floor(cupo(cuantas) * detalle(centro) + 0.5))
	local fase, abre = azar:NextNumber(0, 6), radio * holgura(centro, radio, alto)
	for i = 1, n do
		local cubos: { BasePart } = {} -- una fila de cubitos: el primero blanco y grande, los demás cada vez más chicos
		for k = 1, 6 do
			cubos[k] = parte(BLOQUE, Vector3.one * (0.72 - k * 0.09), CFrame.new(centro), if k == 1 then BLANCO else color:Lerp(color2, (k - 2) / 4), NEON, 0)
		end
		local a0, vueltas, y0, y1 = fase + i / n * math.pi * 2, azar:NextNumber(0.8, 1.25), azar:NextNumber(0.1, 0.5) * alto, azar:NextNumber(0.5, 1) * alto
		local total = t + 0.24
		durante(total, function(f)
			for k, p in cubos do
				local g = math.clamp((f * total - (k - 1) * 0.045) / t, 0, 1)
				local a, r = a0 + (1 - (1 - g) * (1 - g)) * vueltas * math.pi * 2, abre * (0.3 + 0.7 * math.sqrt(g))
				p.CFrame = CFrame.new(centro + V(math.cos(a) * r, y0 + (y1 - y0) * g, math.sin(a) * r)) * A(0, -a, 0)
				if g >= 1 then
					p.Transparency = 1
				end
			end
			if f >= 1 then
				for _, p in cubos do
					p:Destroy()
				end
			end
		end)
	end
end

-- Una reliquia despierta: antes de cada ataque especial aparece el sello de su familia y la rodean cintas de luz.
Vfx.brillos = {} :: { [string]: number } -- qué tan encendidos van los dibujos de cada familia (lo apunta Estampas)
-- `sello`: su dibujo a todo color, y qué tan encendido va; `otro`: el de un solo color, por si aquél no está.
function Vfx.despierta(d: Datos, sello: string, brillo: number, otro: string, c1: Color3, c2: Color3, quieto: boolean)
	local pie = Vfx.suelo(d.pos)
	if Imagenes.de(sello) then
		Vfx.piso(sello, pie, 2, 7 + d.rework * 1.8, 0.75, BLANCO, { entra = 0.2, gira = -1.2, brillo = brillo, suma = 0, alto = 0.4, cede = true })
	else
		Vfx.piso(otro, pie, 2, 6 + d.rework * 1.6, 0.75, c1, { entra = 0.2, gira = -1.2, brillo = 1.9, alto = 0.6 })
	end
	Vfx.halo(d.pos, 9 + d.rework * 2, c1, 0.3, 1.1)
	Vfx.orbitas(pie + ARRIBA * 0.6, 1 + d.rework, 4 + d.rework, 9, 0.5, c1, c2)
	if quieto then
		Vfx.motas("FxRaya", CFrame.new(pie), { n = 5 + d.rework * 4, color = c2, color2 = c1, area = V(9, 0.5, 9), tam = { 1.6, 2.2, 0 }, vida = { 0.3, 0.6 }, vel = { 14, 34 }, abre = 3, mira = Enum.ParticleOrientation.VelocityParallel, estira = { -1 }, brillo = 2.6, suma = 1 })
	end
end

-- ===== Golpes contra el piso =====
-- Cráter: losas que se levantan, piedras que brincan, grietas encendidas y polvo. `tierra` = color del suelo.
function Vfx.crater(pos: Vector3, radio: number, color: Color3, tierra: Color3, queda: number?)
	local s = Vfx.suelo(pos)
	local grande = radio > 5
	Vfx.brota(if grande then "Crater" else "CraterChico", CFrame.new(s) * A(0, azar:NextNumber(0, 6), 0), radio / (if grande then 7.6 else 3.8), { entra = 0.1, queda = queda or 0.9, calor = 0, sale = "hunde", tinte = tierra, desde = V(0.5, 0.1, 0.5) })
	Vfx.piso("FxGrietas", s, radio * 0.6, radio * 1.5, (queda or 0.9) + 0.4, color, { entra = 0.12, brillo = 2.6, alfa = { 0, 0, 0.35, 1 }, giro = azar:NextNumber(0, 6) })
	Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, s + ARRIBA, math.floor(radio * 0.9 + 1), radio * 1.3, 0.35 + radio * 0.07, 0.75, { tinte = tierra })
	Vfx.motas("Humo", CFrame.new(s + ARRIBA), { n = 6 + math.floor(radio * 0.6), color = tierra, area = V(radio, 1, radio), tam = Vfx.apenas(s, { radio * 0.3, radio * 0.55, radio * 0.65 }, 0.2), vida = { 0.5, 0.95 }, vel = { radio * 0.9, radio * 2 }, abre = 75, freno = 3, sube = 3, brillo = 1, suma = 0, alfa = { 0, 0.05, 0.3 } })
end

-- ===== Encendido =====
-- Cada familia pide sus dibujos y sus formas cuando alguien la saca (no todas de golpe: un celular no necesita las dieciséis).
export type Pedido = { kits: { string }?, dibujos: { string }? }
local pedidos: { [string]: boolean } = {}
local llegaron: { [string]: boolean } = {}
local COMUNES: Pedido = {
	kits = { "Golpe", "Armas" },
	dibujos = { "FxBrillo", "FxHalo", "FxAro", "FxOndas", "FxGrietas", "FxRayos", "FxHumo", "FxEstallido", "FxCorte", "FxRaya", "FxViento", "FxCintaTajo", "FxCintaFilo", "FxCintaRoto", "FxCintaViento", "FxCintaEnergia",
		"EstChicosSable", "EstChicosEstalla", "EstChicosPuno", "EstChicosVendas", "EstChicosHacha" }, -- lo de los enemigos chicos, que son lo primero que se pelea
}
local LAMINAS: { [string]: boolean } = { FxAro = true, FxOndas = true, FxGrietas = true, FxGalaxia = true, FxRayos = true, FxMarco = true }
function Vfx.pide(que: Pedido)
	for _, nombre in que.kits or {} :: { string } do
		if not pedidos[nombre] then
			pedidos[nombre] = true
			task.spawn(function()
				local kit = Paisaje.recibir(nombre)
				if kit then
					Vfx.alistar(kit)
					Encargos.pide(Encargos.PELEA, function()
						pcall(function()
							ContentProvider:PreloadAsync({ kit })
						end)
					end)
				end
			end)
		end
	end
	local faltan: { Instance } = {}
	local nuevos: { string } = {}
	for _, nombre in que.dibujos or {} :: { string } do
		if not pedidos[nombre] then
			pedidos[nombre] = true
			table.insert(nuevos, nombre)
			if string.sub(nombre, 1, 7) == "FxCinta" or string.sub(nombre, 1, 7) == "FxSello" or string.sub(nombre, -6) == "Huella" or string.sub(nombre, -5) == "Sello" or LAMINAS[nombre] then -- va en cintas y láminas
				local x = Instance.new("Beam")
				x.Texture = Imagenes.de(nombre) or ""
				table.insert(faltan, x)
			end
			if Imagenes.estampa(nombre) then -- va en letreros
				local x = Instance.new("ImageLabel")
				x.Image = Imagenes.de(nombre) or ""
				table.insert(faltan, x)
			elseif string.sub(nombre, 1, 7) ~= "FxCinta" then
				table.insert(faltan, emisor(nombre).e)
			end
		end
	end
	if #faltan > 0 then
		Encargos.pide(Encargos.PELEA, function()
			local malas: { [string]: boolean } = {}
			pcall(function()
				ContentProvider:PreloadAsync(faltan, function(id: string, estado: Enum.AssetFetchStatus)
					malas[id] = estado ~= Enum.AssetFetchStatus.Success or nil
				end)
			end)
			for _, nombre in nuevos do
				local id = Imagenes.de(nombre)
				llegaron[nombre] = id ~= nil and not malas[id] or nil
				if id and malas[id] then -- no bajó: dentro de un rato se puede volver a pedir
					task.delay(30, function()
						pedidos[nombre] = nil
					end)
				end
			end
		end)
	end
end
-- ¿Ya está ese dibujo en el aparato? (Sólo de los que se pidieron aquí.)
function Vfx.llego(nombre: string): boolean
	return llegaron[nombre] == true
end
function Vfx.iniciar()
	Vfx.pide(COMUNES)
end

return Vfx
