--!strict
-- Efectos de los jefes: ondas que corren por el piso, escombros esculpidos que brincan y rebotan, rayos de varias capas, losas que se
-- levantan, muros de arena y pedazos de cuerpo que caen. Lo sólido son piezas propias (juego Escombros) que se reutilizan; la luz,
-- dibujos propios que se tiñen (imágenes Fx…). Un solo reloj lo mueve todo junto. Aquí no hay reglas del juego: lo que hace daño (la
-- onda, el muro, el rayo…) lo cuenta igual el servidor, y aquí se dibuja justo de ese tamaño.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Estampas = require(script.Parent:WaitForChild("Estampas"))
local Firme = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Firme"))
local Formas = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Formas"))
local Imagenes = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Imagenes"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))
local azar = Dibujo.azar

local Pixel = {}
local V, C, A = Vector3.new, Color3.fromHex, CFrame.Angles
local NEON, LISO = Enum.Material.Neon, Enum.Material.SmoothPlastic
local BLOQUE = Enum.PartType.Block
local BLANCO, ARRIBA = Color3.new(1, 1, 1), Vector3.new(0, 1, 0)
local PARADA, RUMBO = Enum.ParticleOrientation.FacingCameraWorldUp, Enum.ParticleOrientation.VelocityParallel
local PISO = 0.42 -- por encima de los adornos del suelo; a esta altura van también los avisos

-- Del más claro al más oscuro.
export type Colores = { Color3 }
Pixel.ORO = { C("#FFEFA0"), C("#FFD24A"), C("#FFAE22"), C("#E8780E") } :: Colores
Pixel.BRASA = { C("#FFD36A"), C("#FF9A2E"), C("#FF5A1E"), C("#B8240C") } :: Colores
Pixel.TURQUESA = { C("#E6FFFA"), C("#7CFFEA"), C("#17F2D4"), C("#0A8F86") } :: Colores
Pixel.PELIGRO = { C("#FFC9B0"), C("#FF9678"), C("#FF3228"), C("#A8140F") } :: Colores -- el de los avisos
Pixel.VENENO = { C("#F0FFD0"), C("#B6FF3C"), C("#4DFF5A"), C("#12913A") } :: Colores
Pixel.ESPECTRO = { C("#F6EAFF"), C("#DDB8FF"), C("#9A4DFF"), C("#4F1FA8") } :: Colores
Pixel.SANGRE = { C("#FFD0B8"), C("#FF7A5C"), C("#F0202E"), C("#7D0B1C") } :: Colores
Pixel.VAPOR = { C("#FFFFFF"), C("#E6ECEC"), C("#C3CDCF"), C("#93A1A6") } :: Colores
Pixel.ARENA = { C("#FFF0C2"), C("#F2D28C"), C("#D9AE62"), C("#A87C3C") } :: Colores
Pixel.HIELO = { C("#F2FDFF"), C("#B9EEFF"), C("#5CC8FF"), C("#2670C8") } :: Colores
Pixel.ALBA = { C("#FFF6E2"), C("#FFCB5C"), C("#FF7A5E"), C("#B02C78") } :: Colores
-- Las piedras de cada lugar: de ellas son los escombros y las losas que se levantan.
Pixel.PIEDRA = { C("#D9B07A"), C("#B58A58"), C("#8E6A44"), C("#5E4630") } :: Colores
Pixel.TEMPLO = { C("#E2C08C"), C("#C49A66"), C("#9A754C"), C("#5E4630") } :: Colores
Pixel.ARENISCA = { C("#F0D49A"), C("#DDB878"), C("#BE965A"), C("#94703E") } :: Colores
Pixel.MARMOL = { C("#FFF4E4"), C("#F2DCC6"), C("#D9BCA8"), C("#B08E86") } :: Colores
Pixel.CHATARRA = { C("#B9A58C"), C("#8F7A62"), C("#6B5A4A"), C("#4A3E36") } :: Colores
Pixel.OBSIDIANA = { C("#6A5A86"), C("#43385C"), C("#2A2340"), C("#171226") } :: Colores
Pixel.BASALTO = { C("#6A6474"), C("#524C5A"), C("#3C3744"), C("#28242E") } :: Colores
-- La lumbre del Fénix: de brasa en su primera vida; celeste, casi blanca, al renacer.
Pixel.LUMBRE = { C("#FFC552"), C("#FF8A1C"), C("#F4420E"), C("#9C1408") } :: Colores
Pixel.CELESTE = { C("#B4EEFF"), C("#5CC6FF"), C("#2C8CFF"), C("#1C3FC4") } :: Colores
-- La luz del Leviatán: la del mar, y la violeta de cuando se enfurece.
Pixel.MAREA = { C("#CFF6FF"), C("#58DDFF"), C("#1FA6E8"), C("#10539C") } :: Colores
Pixel.ABISMO = { C("#E4D2FF"), C("#B48CFF"), C("#8A4CFF"), C("#3C1C9E") } :: Colores
-- La del Dragón: jade, y violeta cuando se le rompe la piel de estatua.
Pixel.JADE = { C("#D8FFF0"), C("#4DFFC0"), C("#17C98E"), C("#0B6B55") } :: Colores
Pixel.DRAGON = { C("#F0E0FF"), C("#CF9BFF"), C("#A94DFF"), C("#5B1BB8") } :: Colores
Pixel.DIVINO = { C("#FFF6D6"), C("#FFE08A"), C("#FFB92E"), C("#B8741A") } :: Colores -- la luz del Dios Olvidado: pega alto
Pixel.ECLIPSE = { C("#F1ECFF"), C("#C79BFF"), C("#8A3DFF"), C("#3A1289") } :: Colores -- su sombra: va a ras del piso
Pixel.NOCHE = { C("#8C9CC4"), C("#5A6A96"), C("#34436E"), C("#1B2444") } :: Colores -- las losas de su plaza
Pixel.LOSETA = { C("#A9C4B6"), C("#7D9A8C"), C("#5A7466"), C("#38493F") } :: Colores -- las losas de su patio
Pixel.PIZARRA = { C("#7C9CA8"), C("#587884"), C("#3E5A68"), C("#263A46") } :: Colores -- las losas de su templo
-- La brasa del corazón del Guardián: mismo fuego, pero sus marcas son cuadradas como él.
Pixel.NUCLEO = table.clone(Pixel.BRASA) :: Colores

local TONOS: { [string]: Colores } = {
	ORO = Pixel.ORO, BRASA = Pixel.BRASA, TURQUESA = Pixel.TURQUESA, PIEDRA = Pixel.PIEDRA, PELIGRO = Pixel.PELIGRO, VENENO = Pixel.VENENO,
	ESPECTRO = Pixel.ESPECTRO, SANGRE = Pixel.SANGRE, ARENA = Pixel.ARENA, HIELO = Pixel.HIELO, OBSIDIANA = Pixel.OBSIDIANA,
	ALBA = Pixel.ALBA, VAPOR = Pixel.VAPOR, NUCLEO = Pixel.NUCLEO, LUMBRE = Pixel.LUMBRE, CELESTE = Pixel.CELESTE,
	MAREA = Pixel.MAREA, ABISMO = Pixel.ABISMO, JADE = Pixel.JADE, DRAGON = Pixel.DRAGON,
	DIVINO = Pixel.DIVINO, ECLIPSE = Pixel.ECLIPSE,
}
-- Los colores por su nombre, como los manda el servidor.
function Pixel.tono(nombre: unknown): Colores
	return TONOS[nombre :: any] or Pixel.ORO
end

-- ===== De qué está hecho cada color =====
export type Luz = {
	cinta: string, -- el dibujo de sus rayos y columnas
	arde: string, -- lo que suelta el piso mientras queda encendido
	roca: Colores, -- la piedra que levanta si nadie dice otra
	cuadrado: boolean?, -- sus marcas en el piso son cuadros; si no, ondas redondas
	llamas: { string }?, -- lenguas esculpidas, de chica a grande: con ellas arden sus charcos y corren sus olas
	cae: string?, -- lo que cae del cielo si no es un bloque del templo
	rojo: boolean?, -- sus avisos van en rojo (de su color no se leerían, o parecerían un lugar seguro); lo suyo se ve al reventar
}
export type Roca = {
	piezas: { string }, -- escombros esculpidos (ninguno = bloques lisos de su color)
	tinte: boolean?, -- son grises y se bañan con la paleta
	polvo: Color3,
}
local LUCES: { [Colores]: Luz } = {
	[Pixel.ORO] = { cinta = "FxCintaHaz", arde = "FxLlamarada", roca = Pixel.TEMPLO, cuadrado = true },
	[Pixel.TURQUESA] = { cinta = "FxCintaHaz", arde = "FxGlifos", roca = Pixel.TEMPLO, cuadrado = true },
	[Pixel.NUCLEO] = { cinta = "FxCintaLlama", arde = "FxLlamarada", roca = Pixel.TEMPLO, cuadrado = true },
	[Pixel.BRASA] = { cinta = "FxCintaLlama", arde = "FxLlamarada", roca = Pixel.PIEDRA },
	[Pixel.SANGRE] = { cinta = "FxCintaLlama", arde = "FxLlamarada", roca = Pixel.OBSIDIANA },
	[Pixel.VENENO] = { cinta = "FxCintaEnergia", arde = "FxAlma", roca = Pixel.ARENISCA },
	[Pixel.ESPECTRO] = { cinta = "FxCintaEnergia", arde = "FxAlma", roca = Pixel.OBSIDIANA },
	[Pixel.OBSIDIANA] = { cinta = "FxCintaSombra", arde = "FxAlma", roca = Pixel.OBSIDIANA },
	[Pixel.ARENA] = { cinta = "FxCintaArena", arde = "FxHumo", roca = Pixel.ARENISCA },
	[Pixel.VAPOR] = { cinta = "FxCintaViento", arde = "FxHumo", roca = Pixel.CHATARRA },
	[Pixel.HIELO] = { cinta = "FxCintaHielo", arde = "FxCristal", roca = Pixel.PIEDRA },
	[Pixel.ALBA] = { cinta = "FxCintaHaz", arde = "FxPluma", roca = Pixel.MARMOL },
	[Pixel.LUMBRE] = { cinta = "FxCintaLlama", arde = "FxLlamarada", roca = Pixel.BASALTO, llamas = { "LenguaA", "LenguaB", "LenguaC" }, cae = "Ascua" },
	[Pixel.CELESTE] = { cinta = "FxCintaLlama", arde = "FxLlamarada", roca = Pixel.BASALTO, llamas = { "CelesteA", "CelesteB", "CelesteC" }, cae = "AscuaCeleste" },
	[Pixel.MAREA] = { cinta = "FxCintaMarea", arde = "FxSalpica", roca = Pixel.PIZARRA, rojo = true },
	[Pixel.ABISMO] = { cinta = "FxCintaMarea", arde = "FxSalpica", roca = Pixel.PIZARRA, rojo = true },
	[Pixel.JADE] = { cinta = "FxCintaEnergia", arde = "FxLlamarada", roca = Pixel.LOSETA, rojo = true },
	[Pixel.DRAGON] = { cinta = "FxCintaEnergia", arde = "FxLlamarada", roca = Pixel.LOSETA, rojo = true },
	[Pixel.DIVINO] = { cinta = "FxCintaHaz", arde = "FxLlamarada", roca = Pixel.NOCHE, cuadrado = true },
	[Pixel.ECLIPSE] = { cinta = "FxCintaEnergia", arde = "FxAlma", roca = Pixel.NOCHE, cuadrado = true },
}
local LUZ: Luz = { cinta = "FxCintaEnergia", arde = "FxLlamarada", roca = Pixel.PIEDRA }
local TIERRA = C("#CDB48C")
local ROCAS: { [Colores]: Roca } = {
	[Pixel.TEMPLO] = { piezas = { "CuboTemplo1", "CuboTemplo2", "CuboTemplo3" }, polvo = C("#D4B888") },
	[Pixel.ARENISCA] = { piezas = { "Arenisca1", "Arenisca2" }, polvo = C("#E2C388") },
	[Pixel.ARENA] = { piezas = { "Arenisca1", "Arenisca2" }, polvo = C("#E2C388") },
	[Pixel.MARMOL] = { piezas = { "Marmol1", "Marmol2" }, polvo = C("#F0DCCB") },
	[Pixel.CHATARRA] = { piezas = { "Chatarra1", "Chatarra2", "Chatarra3", "Chatarra4" }, polvo = C("#A08C78") },
	[Pixel.OBSIDIANA] = { piezas = { "Esquirla1", "Esquirla2" }, polvo = C("#5A4E66") },
	[Pixel.BASALTO] = { piezas = { "Roca1", "Roca2", "Roca3" }, tinte = true, polvo = C("#8C848E") },
	[Pixel.PIZARRA] = { piezas = { "Roca1", "Roca2", "Roca3" }, tinte = true, polvo = C("#8FB4C0") },
	[Pixel.LOSETA] = { piezas = { "Roca1", "Roca2", "Roca3" }, tinte = true, polvo = C("#A8C0B4") },
	[Pixel.NOCHE] = { piezas = { "Roca1", "Roca2", "Roca3" }, tinte = true, polvo = C("#A9B2D0") },
	[Pixel.ORO] = { piezas = {}, polvo = TIERRA },
}
local ROCA: Roca = { piezas = { "Roca1", "Roca2", "Roca3" }, tinte = true, polvo = TIERRA }
local function luzDe(colores: Colores): Luz
	return LUCES[colores] or LUZ
end
-- ===== Los dibujos grandes de cada jefe =====
-- Sus golpes revientan con los mismos dibujos del arma o el poder que puede soltar: lo que te lanza es lo que te puedes llevar. El guion
-- de cada uno dice qué familia va con cada color (`estampas`) y aquí se la pone al acercarte. Sin familia, revienta como los enemigos chicos.
type Familia = typeof(Estampas.de("", { luz = Color3.new(), vivo = Color3.new(), hondo = Color3.new() }))
local TRATOS: { [string]: Estampas.Trato } = {
	Runas = { luz = C("#E27C16"), vivo = C("#FFE884"), hondo = C("#CC5410"), sube = 3, derecho = true, brillo = 1.12, revienta = "Guardian" },
	Alba = { luz = C("#DE5C46"), vivo = C("#FFF0C8"), hondo = C("#FF8262"), sube = -3, brillo = 1 },
	Maldicion = { luz = C("#189638"), vivo = C("#E2FF96"), hondo = C("#0E4E36"), derecho = true, brillo = 1 },
	Martillo = { luz = C("#FF6016"), vivo = C("#FFC454"), hondo = C("#CE3410"), sube = 2, brillo = 1.1 },
	Guadana = { luz = C("#601AA8"), vivo = C("#F3B8FF"), hondo = C("#62125C"), sube = 9, derecho = true, brillo = 1.12 },
	Arco = { luz = C("#A85C08"), vivo = C("#FFD44A"), hondo = C("#118494"), sube = 4, brillo = 1 },
	Rayo = { luz = C("#543AEB"), vivo = C("#FFE15A"), hondo = C("#7466FF"), sube = 3, brillo = 1 },
	Fuego = { luz = C("#FF781E"), vivo = C("#FFD25A"), hondo = C("#D62C0C"), brillo = 1.2 },
	Celeste = { luz = C("#1450E0"), vivo = C("#9AF2FF"), hondo = C("#1A2496"), brillo = 1 },
}
local familias: { [string]: Familia } = {}
local vestido: { [Colores]: Familia } = {}
local nombres: { [Colores]: string } = {}
local puesto: { [string]: string }? = nil
function Pixel.viste(estampas: { [string]: string }?)
	if estampas == puesto then
		return
	end
	puesto = estampas
	table.clear(vestido)
	table.clear(nombres)
	for tono, nombre in estampas or {} do
		local trato = TRATOS[nombre]
		if trato and not familias[nombre] then
			familias[nombre] = Estampas.de(nombre, trato)
		end
		vestido[Pixel.tono(tono)] = familias[nombre]
		nombres[Pixel.tono(tono)] = nombre
	end
end
function Pixel.pideEstampas(estampas: { [string]: string }?)
	local ya: { [string]: boolean } = {}
	for _, nombre in estampas or {} do
		if not ya[nombre] then
			ya[nombre] = true
			local trato = TRATOS[nombre]
			Vfx.pide({ dibujos = Estampas.dibujos(nombre, "Brota", "Onda", "Huella", "Bocanada", "Queda") })
			Vfx.pide({ dibujos = Estampas.dibujos(trato and trato.revienta or nombre, "Estalla") })
		end
	end
end
-- Las losas que pegaron escupen los dibujos de su familia: unos cuantos, repartidos, siempre dentro de lo que estaba encendido.
type Losa = { x: number, z: number, ancho: number, fondo: number, orilla: boolean? }
local function reparte(lista: { Losa }, cuantos: number, pon: (Vector3, number, number) -> ())
	local buenas: { Losa } = {}
	for _, r in lista do
		if not r.orilla and math.min(r.ancho, r.fondo) >= 2.5 then
			table.insert(buenas, r)
		end
	end
	local n = math.min(cuantos, #buenas)
	local desde = azar:NextInteger(0, math.max(0, #buenas - 1))
	for i = 1, n do
		local r = buenas[(desde + (i - 1) * #buenas // n) % #buenas + 1]
		local cabe = V(math.max(0, r.ancho - 4), 0, math.max(0, r.fondo - 4)) / 2
		pon(V(r.x + azar:NextNumber(-1, 1) * cabe.X, 0, r.z + azar:NextNumber(-1, 1) * cabe.Z), math.min(math.max(r.ancho, 4), math.max(r.fondo, 4)), i)
	end
end

-- Lo que comparten los jefes: se pide al acercarse a uno, no al entrar al juego.
Pixel.usa = {
	kits = { "Escombros" },
	dibujos = { "FxMarco", "FxGeiser", "FxCuadritos", "FxCintaOla", "FxCintaHaz" },
} :: Vfx.Pedido

-- ===== Un solo reloj =====
-- Cada efecto vivo es una función: recibe el tiempo y las dos listas donde apunta qué pieza va a dónde. Termina con false.
type Paso = (number, { BasePart }, { CFrame }) -> boolean
local vivos: { Paso } = {}
function Pixel.animar(paso: Paso)
	local r = Dibujo.suRitmo() -- lo de un jefe enojado corre al paso de su muñeco
	table.insert(vivos, if r == 1 then paso else function(dt: number, partes: { BasePart }, cfs: { CFrame }): boolean
		return Dibujo.aRitmo(r, paso, dt * r, partes, cfs)
	end)
end
local sigue = false
local function dar(paso: Paso, dt: number, partes: { BasePart }, cfs: { CFrame })
	sigue = paso(dt, partes, cfs)
end
local function latir(dt: number)
	if #vivos == 0 then
		return
	end
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	for i = #vivos, 1, -1 do
		local n = #partes
		if not Firme.hacer(dar, vivos[i], dt, partes, cfs) then
			sigue = false -- uno que falla se acaba: los demás siguen
			Firme.recortar(n, partes, cfs)
		end
		if not sigue then
			vivos[i] = vivos[#vivos]
			vivos[#vivos] = nil
		end
	end
	if #partes > 0 then
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
RunService.PreRender:Connect(Gasto.de("cubos", latir))

-- ===== Piezas que se reutilizan =====
local LEJOS = CFrame.new(0, 4000, 0)
-- Cubitos de luz.
local libres: { Part } = {}
local fuera = 0
local TOPE = 150 -- cubos sueltos a la vez: más no se notan y un celular sí los siente
local function prestar(color: Color3, tam: Vector3, material: Enum.Material?, transp: number?): Part?
	if fuera >= TOPE then
		return nil
	end
	fuera += 1
	local p = table.remove(libres)
	if not p then
		return Dibujo.parte(BLOQUE, tam, LEJOS, color, material or NEON, transp or 0)
	end
	p.Size, p.Color, p.Material, p.Transparency = tam, color, material or NEON, transp or 0
	return p
end
local function devolver(p: Part, partes: { BasePart }, cfs: { CFrame })
	fuera -= 1
	table.insert(libres, p)
	table.insert(partes, p)
	table.insert(cfs, LEJOS)
end
-- Escombros, losas y bloques esculpidos: copiar un modelo cuesta, así que al terminar se guardan. Mientras su modelo no llega hace de
-- suplente un bloque liso.
export type Cuerpo = { nombre: string, trozos: { Vfx.Trozo }, k: Vector3, suplente: boolean }
local cajon: { [string]: { Cuerpo } } = {}
local sueltos = 0
local TOPE_CUERPOS = 72
local function sacar(nombre: string, color: Color3, tinte: Color3?, siempre: boolean?): Cuerpo?
	Gasto.estrena(nombre)
	if sueltos >= TOPE_CUERPOS and not siempre then
		return nil
	end
	sueltos += 1
	local lista = cajon[nombre]
	local guardado = if lista then table.remove(lista) else nil
	if guardado then
		if tinte then
			for _, x in guardado.trozos do
				local piel = x.p:FindFirstChildWhichIsA("SurfaceAppearance")
				if piel then
					piel.Color = tinte
				end
			end
		end
		return guardado
	end
	if Vfx.hay(nombre) then
		return { nombre = nombre, trozos = Vfx.cuerpo(nombre, nil, tinte), k = Vector3.zero, suplente = false }
	end
	local p = Dibujo.parte(BLOQUE, Vector3.one, LEJOS, color, LISO)
	return { nombre = nombre, trozos = { { p = p, tam = Vector3.one, base = Vector3.zero, luz = false } }, k = Vector3.zero, suplente = true }
end
-- De qué escala debe salir para que su lado más largo mida `tam`.
local function escala(nombre: string, tam: number): number
	local m = Vfx.mide(nombre)
	return tam / math.max(m.X, m.Y, m.Z)
end
local function tallar(c: Cuerpo, k: Vector3)
	if c.k ~= k then
		c.k = k
		for _, x in c.trozos do
			x.p.Size = x.tam * k
		end
	end
end
local function llevar(c: Cuerpo, cf: CFrame, partes: { BasePart }, cfs: { CFrame })
	for _, x in c.trozos do
		table.insert(partes, x.p)
		table.insert(cfs, cf * CFrame.new(x.base * c.k))
	end
end
local function aclara(c: Cuerpo, claro: number)
	if c.trozos[1].p.Transparency ~= claro then
		for _, x in c.trozos do
			x.p.Transparency = claro
		end
	end
end
local function dejar(c: Cuerpo, partes: { BasePart }, cfs: { CFrame })
	sueltos -= 1
	aclara(c, 0)
	if c.suplente then
		Vfx.quita(c.trozos)
		return
	end
	local lista = cajon[c.nombre] or {}
	cajon[c.nombre] = lista
	table.insert(lista, c)
	for _, x in c.trozos do
		table.insert(partes, x.p)
		table.insert(cfs, LEJOS)
	end
end

type Suelto = { p: Part?, c: Cuerpo?, pos: Vector3, v: Vector3, giro: Vector3, eje: Vector3, tam: number, nace: number, vida: number, cae: number, etapa: number }
-- Pedacitos que salen volando, rebotan en el piso y se achican en tres saltos (como en los juegos de cuadritos): cubos de luz o, con
-- `material` liso, escombros de esa piedra. `fuerza`: qué tan lejos y alto; `hacia`: si se da, salen hacia allá.
function Pixel.cubos(pos: Vector3, cuantos: number, colores: Colores, fuerza: number, tam: number, vida: number, opciones: { hacia: Vector3?, abre: number?, cae: number?, material: Enum.Material?, radio: number?, sube: number? }?)
	local o = opciones or {} :: any
	local hacia: Vector3?, radio: number = o.hacia, o.radio or 0
	local roca = if o.material and o.material ~= NEON then ROCAS[colores] or ROCA else nil
	local n = Dibujo.cupo(cuantos)
	if not roca and n > 4 then -- más de la mitad van dibujados: lucen igual y cuestan menos
		Vfx.motas("FxCuadritos", if hacia then Vfx.hacia(pos, hacia) else CFrame.new(pos), {
			n = n, color = colores[3], color2 = colores[1], area = if radio > 0 then V(radio * 1.7, 0.4, radio * 1.7) else nil,
			tam = { math.max(1, tam * 2.5), math.max(0.9, tam * 2), 0.3 }, vida = { vida * 0.5, vida }, vel = { fuerza * 0.4, fuerza * (if hacia then 1.3 else 1.2 * math.max(1, o.sube or 1)) },
			abre = if hacia then math.min(90, (o.abre or 0.3) * 70) else 62, cae = o.cae or 70, freno = 0.4, giro = { 0, 360 }, gira = { -240, 240 }, brillo = 2.6, suma = 0.95,
		})
		n = math.ceil(n * 0.4)
	end
	local lista: { Suelto } = {}
	for _ = 1, n do
		local t = tam * azar:NextNumber(0.55, 1.35)
		local color = colores[azar:NextInteger(1, #colores)]
		local p: Part?, c: Cuerpo? = nil, nil
		if roca and #roca.piezas > 0 then
			t = math.max(0.5, t * 1.35)
			local nombre = roca.piezas[azar:NextInteger(1, #roca.piezas)]
			c = sacar(nombre, color, if roca.tinte then color else nil)
			if c then
				tallar(c, Vector3.one * escala(nombre, t))
			end
		else
			p = prestar(color, V(t, t, t), o.material)
		end
		if not p and not c then
			break
		end
		local a = azar:NextNumber(0, math.pi * 2)
		local lado = V(math.cos(a), 0, math.sin(a))
		local v = if hacia then hacia * fuerza * azar:NextNumber(0.5, 1.15) + azar:NextUnitVector() * fuerza * (o.abre or 0.3)
			else lado * fuerza * azar:NextNumber(0.35, 1) + V(0, fuerza * azar:NextNumber(0.5, 1.2) * (o.sube or 1), 0)
		table.insert(lista, {
			p = p, c = c, pos = pos + lado * radio * azar:NextNumber(0.6, 1), v = v, giro = azar:NextUnitVector() * azar:NextNumber(0, 3), eje = azar:NextUnitVector() * azar:NextNumber(3, 11),
			tam = t, nace = 0, vida = vida * azar:NextNumber(0.65, 1.1), cae = o.cae or 70, etapa = 0,
		})
	end
	Pixel.animar(function(dt, partes, cfs)
		for i = #lista, 1, -1 do
			local x = lista[i]
			local p, c = x.p, x.c
			x.nace += dt
			local f = x.nace / x.vida
			if f >= 1 then
				if p then
					devolver(p, partes, cfs)
				elseif c then
					dejar(c, partes, cfs)
				end
				table.remove(lista, i)
				continue
			end
			x.v -= V(0, x.cae * dt, 0)
			x.pos += x.v * dt
			local suelo = Vfx.suelo(x.pos).Y + x.tam * (if c then 0.36 else 0.5) + 0.1
			if x.pos.Y < suelo and x.v.Y < 0 then
				x.pos = V(x.pos.X, suelo, x.pos.Z)
				x.v = V(x.v.X * 0.55, -x.v.Y * 0.42, x.v.Z * 0.55)
				x.eje *= 0.5
			end
			x.giro += x.eje * dt
			local cf = CFrame.new(x.pos) * A(x.giro.X, x.giro.Y, x.giro.Z)
			local etapa = if f > 0.84 then 2 elseif f > 0.62 then 1 else 0
			local cambia = etapa ~= x.etapa
			x.etapa = etapa
			if p then
				if cambia then
					p.Size = Vector3.one * x.tam * (1 - etapa * 0.34)
				end
				table.insert(partes, p)
				table.insert(cfs, cf)
			elseif c then
				if cambia then
					tallar(c, Vector3.one * escala(c.nombre, x.tam) * (1 - etapa * 0.34))
				end
				llevar(c, cf, partes, cfs)
			end
		end
		return #lista > 0
	end)
end
-- Luz que se junta en un punto (alguien está tomando fuerza): rachas y cuadritos que entran girando, y un resplandor que crece.
function Pixel.juntar(donde: () -> Vector3, radio: number, cuantos: number, colores: Colores, tam: number, dura: number)
	local lista: { { p: Part, de: Vector3, espera: number, t: number, giro: number } } = {}
	local n = Dibujo.cupo(math.ceil(cuantos * 0.6))
	for i = 1, n do
		local t = tam * azar:NextNumber(0.6, 1.3)
		local p = prestar(colores[azar:NextInteger(1, #colores)], V(t, t, t))
		if p then
			local d = azar:NextUnitVector()
			table.insert(lista, { p = p, de = V(d.X, math.abs(d.Y) * 0.9 - 0.15, d.Z) * radio * azar:NextNumber(0.7, 1.1), espera = i / n * dura * 0.65, t = 0, giro = azar:NextNumber(0, 6) })
		end
	end
	local inicio = donde()
	Vfx.junta(inicio, radio * 1.1, math.ceil(cuantos * 0.55), colores[2], dura)
	local halo = Vfx.motas("FxHalo", CFrame.new(inicio), { n = 1, color = colores[3], tam = { radio * 0.2, radio * 0.75, radio }, vida = { dura }, alfa = { 0.8, 0.25, 0.1, 0.5 }, brillo = 1.7, suma = 1, pega = true, z = 1 })
	local lucero = Vfx.motas("FxBrillo", CFrame.new(inicio), { n = 1, color = colores[1], tam = { 0, radio * 0.25, radio * 0.6 }, vida = { dura }, gira = { 160, 220 }, brillo = 3, suma = 1, pega = true, z = 1.5 })
	local va = 0
	Pixel.animar(function(dt, partes, cfs)
		local centro = donde()
		va += dt
		for _, x in { halo, lucero } do
			table.insert(partes, x)
			table.insert(cfs, CFrame.new(centro))
		end
		for i = #lista, 1, -1 do
			local c = lista[i]
			c.t += dt
			local f = (c.t - c.espera) / (dura * 0.35)
			if f >= 1 then
				devolver(c.p, partes, cfs)
				table.remove(lista, i)
			elseif f > 0 then
				table.insert(partes, c.p)
				table.insert(cfs, CFrame.new(centro + A(0, f * 1.6, 0):VectorToWorldSpace(c.de) * (1 - f * f)) * A(c.giro + f * 5, f * 7, 0))
			end
		end
		return #lista > 0 or va < dura
	end)
end

-- ===== Cintas que se mueven con el reloj =====
export type OpCapa = { largo: number?, corre: number?, cara: boolean?, z: number? }
-- Una cinta con dibujo entre dos anclas que alguien más mueve. `largo` = cada cuántos studs se repite su dibujo; `cara` = siempre de
-- frente a la cámara (si no, su ancho sigue el lado de arriba de las anclas).
local function capa(a: Attachment, b: Attachment, que: string, w0: number, w1: number, color: Color3, color2: Color3, brillo: number, suma: number, op: OpCapa?): Beam
	Gasto.estrena(que)
	local o: OpCapa = op or {}
	local v = Instance.new("Beam")
	v.Attachment0, v.Attachment1, v.Width0, v.Width1 = a, b, w0, w1
	v.Texture = Imagenes.de(que) or ""
	v.TextureMode = if o.largo then Enum.TextureMode.Wrap else Enum.TextureMode.Stretch
	v.TextureLength, v.TextureSpeed = o.largo or 1, o.corre or 0
	v.Color, v.Transparency = ColorSequence.new(color, color2), NumberSequence.new(0)
	Dibujo.encender(v, brillo, suma)
	v.LightInfluence, v.FaceCamera, v.Segments, v.ZOffset = 0, o.cara == true, 1, o.z or 0
	v.Parent = a
	Dibujo.gastar(1)
	return v
end
export type Tira = { a: Attachment, b: Attachment, v: Beam }
local function tira(que: string, ancho: number, color: Color3, color2: Color3, brillo: number, suma: number, op: OpCapa?): Tira
	local a, b = Dibujo.ancla(LEJOS), Dibujo.ancla(LEJOS)
	return { a = a, b = b, v = capa(a, b, que, ancho, ancho, color, color2, brillo, suma, op) }
end
local function cortar(lista: { Tira })
	for _, x in lista do
		x.a:Destroy()
		x.b:Destroy()
	end
end
local DE_PIE, TENDIDA = A(math.pi, 0, 0), A(-math.pi / 2, 0, 0) -- el lado encendido de su dibujo queda abajo, o hacia el frente
local ACOSTADA = A(0, -math.pi / 2, 0) * A(math.pi / 2, 0, 0) -- corre hacia atrás y su ancho va de lado a lado
-- Lo que necesita quien hace sus propias formas con este mismo reloj y este mismo almacén (el agua del Leviatán).
Pixel.DE_PIE, Pixel.TENDIDA, Pixel.ACOSTADA = DE_PIE, TENDIDA, ACOSTADA
Pixel.sacar, Pixel.tallar, Pixel.llevar, Pixel.aclara, Pixel.dejar, Pixel.tira, Pixel.cortar = sacar, tallar, llevar, aclara, dejar, tira, cortar

-- Lo que sale del piso mientras arde: llamas, almas, vapor, plumas…
local function arde(que: string, colores: Colores, lugar: CFrame, area: Vector3, cada: number, dura: number): BasePart
	local m: Vfx.Motas = { cada = cada, dura = dura, color = colores[3], color2 = colores[1], area = area, tam = { 1.8, 3.4, 2.4 }, vida = { 0.35, 0.65 }, vel = { 2, 7 }, abre = 12, sube = 8, giro = { -14, 14 }, brillo = 2.3, suma = 0.8 }
	if que == "FxAlma" then
		m.tam, m.vida, m.vel, m.alfa, m.brillo = { 1.4, 2.8, 2 }, { 0.5, 0.95 }, { 4, 10 }, { 0.4, 0, 0.2, 1 }, 2.4
	elseif que == "FxHumo" then
		m.tam, m.vida, m.vel, m.alfa, m.brillo, m.suma, m.giro, m.gira = { 5.5, 9, 11 }, { 0.5, 0.9 }, { 3, 9 }, { 0.4, 0.55, 1 }, 1.2, 0.25, { 0, 360 }, { -50, 50 }
		m.cada = cada * 0.6 -- pocas y grandes: de cerca, las chicas parecen palomitas
	elseif que ~= "FxLlamarada" then -- dibujos sueltos que suben girando
		m.tam, m.vida, m.vel, m.abre, m.giro, m.gira = { 0, 2.4, 1.6 }, { 0.6, 1.1 }, { 4, 11 }, 25, { 0, 360 }, { -160, 160 }
	end
	return Vfx.motas(que, lugar, m)
end

-- ===== Cuadros de luz en el piso =====
type Marco = { barras: { Part }, grueso: number, alto: number }
local function marco(color: Color3, grueso: number, alto: number, transp: number?): Marco
	local barras = {}
	for i = 1, 4 do
		barras[i] = Dibujo.parte(BLOQUE, V(grueso, alto, grueso), LEJOS, color, NEON, transp or 0)
	end
	return { barras = barras, grueso = grueso, alto = alto }
end
-- Acomoda un marco: `medio` es la mitad de su lado; `base`, su centro en el piso.
local function medir(m: Marco, base: CFrame, medio: number, partes: { BasePart }, cfs: { CFrame })
	local g, h = m.grueso, m.alto
	for i, b in m.barras do
		local s = if i % 2 == 0 then 1 else -1
		if i <= 2 then
			b.Size = V(medio * 2 + g, h, g)
			table.insert(cfs, base * CFrame.new(0, h / 2, s * medio))
		else
			b.Size = V(g, h, math.max(0.05, medio * 2 - g))
			table.insert(cfs, base * CFrame.new(s * medio, h / 2, 0))
		end
		table.insert(partes, b)
	end
end

-- Onda cuadrada que corre por el piso: hay que saltarla. Crece igual que la cuenta del servidor (medio lado = desde + vel·t); antes, durante
-- `nace` segundos, se levanta del piso en la orilla del golpe.
-- El filo claro va justo donde pega; encima se levanta una cortina de luz y detrás queda el piso encendido.
function Pixel.onda(centro: Vector3, desde: number, hasta: number, vel: number, colores: Colores, giro: number?, nace: number?)
	local base = CFrame.new(centro.X, PISO, centro.Z) * A(0, giro or 0, 0)
	local fuego = luzDe(colores).llamas ~= nil -- la de quien es de lumbre: una cortina de llamas en vez de una de luz
	local ALTO, COLA = if fuego then 5.4 else 3.2, 7
	local filo, borde = marco(colores[1], 0.35, if fuego then 0.8 else 1.3), marco(colores[4], 0.95, if fuego then 0.5 else 0.8)
	local sale = nace or 0 -- lo que tarda en levantarse del piso antes de echarse a correr
	local dura = sale + math.max(0.05, (hasta - desde) / vel)
	local cortinas: { Tira }, colas: { Tira }, chispas: { BasePart } = {}, {}, {}
	for i = 1, 4 do
		cortinas[i] = if fuego then tira("FxCintaLlama", ALTO, colores[3], colores[3], 2.1, 0.8, { largo = 17, corre = if i % 2 == 0 then 0.9 else -0.9, z = 0.2 }) else tira("FxCintaOla", ALTO, colores[3], colores[3], 1.9, 0.6, { largo = 11, corre = if i % 2 == 0 then 0.7 else -0.7, z = 0.2 })
		colas[i] = tira("FxCintaOla", COLA, colores[4], colores[4], 1.6, 0.45, { largo = 13, corre = if i % 2 == 0 then -0.5 else 0.5 })
		chispas[i] = if fuego then arde("FxLlamarada", colores, base * A(0, i * math.pi / 2, 0) * CFrame.new(0, 0.8, -desde), V(desde * 2, 0.3, 0.6), 7 + hasta * 0.35, dura) else Vfx.motas("FxCuadritos", base * A(0, i * math.pi / 2, 0) * CFrame.new(0, 0.6, -desde), {
			cada = 9 + hasta * 0.35, dura = dura, color = colores[3], color2 = colores[1], area = V(desde * 2, 0.4, 0.6), tam = { 1.7, 1.4, 0.3 }, vida = { 0.3, 0.6 }, vel = { 5, 17 },
			abre = 40, cae = 42, giro = { 0, 360 }, gira = { -200, 200 }, brillo = 2.6, suma = 0.95,
		})
	end
	local t, salto, apaga = 0, 0, 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local r = math.min(desde + vel * math.max(0, t - sale), hasta)
		if r >= hasta then
			apaga += dt / 0.22
			if apaga >= 1 then
				for _, m in { filo, borde } do
					for _, b in m.barras do
						b:Destroy()
					end
				end
				cortar(cortinas)
				cortar(colas)
				return false
			end
			local alfa = NumberSequence.new(apaga)
			for i = 1, 4 do
				cortinas[i].v.Transparency, colas[i].v.Transparency = alfa, alfa
				filo.barras[i].Transparency, borde.barras[i].Transparency = apaga, apaga
			end
		end
		medir(filo, base, r, partes, cfs)
		medir(borde, base, math.max(0.3, r - 0.65), partes, cfs)
		local w, h = math.min(COLA, r * 0.9), ALTO * (if t < sale then 0.1 + 0.4 * t / sale else math.min(1, 0.5 + (t - sale) * 4))
		for i = 1, 4 do
			local lado = base * A(0, i * math.pi / 2, 0)
			local x, y = cortinas[i], colas[i]
			x.a.CFrame, x.b.CFrame = lado * CFrame.new(-r, h / 2, -r) * DE_PIE, lado * CFrame.new(r, h / 2, -r) * DE_PIE
			y.a.CFrame, y.b.CFrame = lado * CFrame.new(w * 0.4 - r, 0.12, w / 2 - r) * TENDIDA, lado * CFrame.new(r - w * 0.4, 0.12, w / 2 - r) * TENDIDA
			x.v.Width0, x.v.Width1, y.v.Width0, y.v.Width1 = h, h, w, w
			chispas[i].Size = V(r * 2, 0.4, 0.6)
			table.insert(partes, chispas[i])
			table.insert(cfs, lado * CFrame.new(0, 0.6, -r))
		end
		salto += dt
		if salto > 0.09 and apaga == 0 then -- las piedras brincan al pasar
			salto = 0
			local lado = base * A(0, azar:NextInteger(0, 3) * math.pi / 2, 0)
			Pixel.cubos((lado * CFrame.new(azar:NextNumber(-r, r), 0.4, -r)).Position, 1, luzDe(colores).roca, 11, 0.9, 0.6, { material = LISO, sube = 1.5 })
			Pixel.cubos((lado * CFrame.new(azar:NextNumber(-r, r), 0.4, -r)).Position, 1, colores, 14, 0.7, 0.5, { cae = 60 })
		end
		return true
	end)
end

-- Oscurece el piso debajo de un golpe un instante: sobre la piedra clara, la luz sola terminaría en blanco.
local function sombra(centro: Vector3, radio: number, dura: number)
	Vfx.piso("FxHalo", centro, radio * 0.7, radio * 1.5, dura * 1.2, C("#1A0E08"), { entra = 0.08, brillo = 1, suma = 0, alfa = { 0.15, 0.25, 0.5, 1 }, alto = PISO + 0.02 })
end
-- Marcas de luz que se abren alrededor de un golpe y se apagan (no hacen daño: son adorno). Cuadros concéntricos en los del
-- Guardián, ondas redondas en los demás. `tam` = qué tan lejos llega la mayor.
function Pixel.cuadros(centro: Vector3, tam: number, colores: Colores, dura: number)
	local cuadrado = luzDe(colores).cuadrado == true
	local r = tam * (if cuadrado then 1.4 else 1.25)
	local que = if cuadrado then "FxMarco" else "FxOndas"
	sombra(centro, tam * 1.15, dura)
	Vfx.piso(que, centro, r * 0.25, r, dura * 1.1, colores[3], { entra = dura * 0.55, brillo = 1.9, suma = 0.6, alfa = { 0, 0, 0.2, 0.55, 1 }, alto = PISO + 0.1 })
	if tam > 12 and Dibujo.cupo(10) > 5 then -- la segunda viene detrás, más honda
		Dibujo.espera(dura * 0.16, function()
			Vfx.piso(que, centro, r * 0.12, r * 0.7, dura * 0.95, colores[4], { entra = dura * 0.6, brillo = 1.8, suma = 0.6, alfa = { 0, 0.05, 0.3, 1 }, alto = PISO + 0.16, giro = if cuadrado then math.pi / 4 else 0 })
		end)
	end
end

-- Aviso cuadrado: aquí va a pegar. Se llena desde el centro y termina justo en el golpe. Es rojo, salvo que `tono` diga algo que sirva
-- para librarlo (lo violeta del Dios Olvidado se salta).
local ROJO, CLARO = Color3.fromRGB(255, 50, 40), Color3.fromRGB(255, 150, 120)
function Pixel.aviso(centro: Vector3, medio: number, dura: number, giro: number?, tono: string?): (Vector3?) -> ()
	local base = CFrame.new(centro.X, PISO, centro.Z) * A(0, giro or 0, 0)
	local c = if tono then Pixel.tono(tono) else nil
	local lleno, orilla = if c then c[3] else ROJO, if c then c[1] else CLARO
	local avisa = Vfx.avisa(centro, medio * 1.2, dura)
	local fondo = Dibujo.parte(BLOQUE, V(medio * 2, 0.1, medio * 2), base, lleno, NEON, if c then 0.6 else 0.78)
	local crece = Dibujo.parte(BLOQUE, V(1, 0.14, 1), base, lleno, NEON, if c then 0.25 else 0.5)
	local esquinas: { Part } = {}
	for i = 1, 8 do -- ocho rayitas: cada esquina lleva dos
		esquinas[i] = Dibujo.parte(BLOQUE, if i % 2 == 0 then V(medio * 0.5, 0.3, 0.45) else V(0.45, 0.3, medio * 0.5), base, orilla, NEON, 0)
	end
	local t, fin = 0, false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t >= dura or fin then
			fondo:Destroy()
			crece:Destroy()
			for _, e in esquinas do
				e:Destroy()
			end
			return false
		end
		local f = t / dura
		local lado = math.max(0.5, medio * 2 * f)
		crece.Size = V(lado, 0.14, lado)
		table.insert(partes, fondo)
		table.insert(cfs, base)
		table.insert(partes, crece)
		table.insert(cfs, base * CFrame.new(0, 0.03, 0))
		local borde = medio * (1 + 0.16 * (1 - f)) -- las esquinas se cierran sobre el lugar
		for i, e in esquinas do
			local s, z = if i <= 4 then 1 else -1, if (i - 1) % 4 < 2 then 1 else -1
			table.insert(partes, e)
			table.insert(cfs, base * (if i % 2 == 0 then CFrame.new(s * (borde - medio * 0.25), 0.06, z * borde) else CFrame.new(s * borde, 0.06, z * (borde - medio * 0.25))))
		end
		return true
	end)
	return function(otro: Vector3?) -- moverlo (sigue a alguien) o quitarlo
		if otro then
			base = CFrame.new(otro.X, PISO, otro.Z) * A(0, giro or 0, 0)
			avisa.pos = otro
		else
			fin = true
			avisa.hasta = 0
		end
	end
end

-- ===== Formas en el piso =====
-- Las placas de estos avisos nunca se niegan (a diferencia de los cubos sueltos): si va a pegar ahí, se tiene que ver.
local placas: { Part } = {}
local function placa(tam: Vector3, color: Color3, transp: number): Part
	local p = table.remove(placas)
	if not p then
		return Dibujo.parte(BLOQUE, tam, LEJOS, color, NEON, transp)
	end
	p.Size, p.Color, p.Transparency = tam, color, transp
	return p
end
local function guardar(p: Part, partes: { BasePart }, cfs: { CFrame })
	table.insert(placas, p)
	table.insert(partes, p)
	table.insert(cfs, LEJOS)
end

type Renglon = { p: Part, x: number, z: number, ancho: number, fondo: number, grupo: number, orilla: boolean }
local function tender(f: Formas.Forma, grupos: number, colores: Colores, fondo: number, orilla: number): { Renglon }
	local lista: { Renglon } = {}
	for i, r in Formas.renglones(f, grupos) do
		local p = placa(V(r.ancho, if r.orilla then 0.24 else 0.12, r.fondo), colores[if r.orilla then 2 else 3], if r.orilla then orilla else fondo)
		p.CFrame = CFrame.new(r.x, PISO, r.z)
		lista[i] = { p = p, x = r.x, z = r.z, ancho = r.ancho, fondo = r.fondo, grupo = r.grupo, orilla = r.orilla }
	end
	return lista
end

-- Aviso con cualquier forma: se enciende por tiempos, parpadea justo antes y en el golpe los cuadritos brincan.
-- Devuelve una función para quitarlo antes de tiempo.
local GRUPOS = 4
-- Lo mismo para un carril por donde va a pasar fuego: el piso se tizna y la mecha corre de un lado al otro mientras carga.
local function reguero(f: Formas.Forma, dura: number, colores: Colores): () -> ()
	local ancho, largo = f.ancho or 8, f.largo or 20
	local pie = CFrame.lookAlong(V(f.pos.X, PISO, f.pos.Z), f.dir or V(0, 0, 1))
	local fondo = placa(V(ancho, 0.1, largo), colores[4], 0.5)
	local orillas = { placa(V(0.3, 0.2, largo), colores[2], 0), placa(V(0.3, 0.2, largo), colores[2], 0) }
	local punta = placa(V(ancho, 0.26, 0.7), colores[1], 0)
	-- el río de llamas: una banda, o dos encontradas si el carril es ancho
	local rios: { { p: BasePart, v: Beam, x: number } } = {}
	local ancha = if ancho > 6 then ancho / 2 else ancho * 1.15
	for i = 1, if ancho > 6 then 2 else 1 do
		local p, v = Vfx.banda("FxCintaLlama", ancha, largo, colores[1], colores[3], largo / 20, 1.5, 1, i == 2)
		rios[i] = { p = p, v = v, x = if ancho > 6 then (i * 2 - 3) * ancha / 2 else 0 }
	end
	local hay = rios[1].v.Texture ~= ""
	local t, fin, ya = 0, false, false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local k = if fin then 1 else (t - dura) / 0.28
		if k >= 1 then
			for _, p in { fondo, orillas[1], orillas[2], punta } do
				guardar(p, partes, cfs)
			end
			for _, x in rios do
				x.p:Destroy()
			end
			return false
		end
		local va = math.clamp(t / (dura * 0.9), 0, 1)
		table.insert(partes, fondo)
		table.insert(cfs, pie * CFrame.new(0, 0, -largo / 2))
		for i, p in orillas do
			table.insert(partes, p)
			table.insert(cfs, pie * CFrame.new((i * 2 - 3) * (ancho / 2 - 0.15), 0.06, -largo / 2))
		end
		table.insert(partes, punta)
		table.insert(cfs, pie * CFrame.new(0, 0.08, -va * largo))
		for _, x in rios do
			table.insert(partes, x.p)
			table.insert(cfs, pie * CFrame.new(x.x, 0.2, -largo / 2))
		end
		if not ya and t > dura - 0.13 then -- «¡ya!»
			ya = true
			fondo.Color = colores[3]
			orillas[1].Color, orillas[2].Color = colores[1], colores[1]
		end
		if k < 0 then
			punta.Transparency = if va >= 1 then 1 else 0
			fondo.Transparency = if ya then 0.3 else 0.5
			local alfa = if not hay then NumberSequence.new(1) elseif va >= 0.99 then NumberSequence.new(if ya then 0.05 else 0.3) else NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(math.max(0.001, va * 0.985), 0.2), NumberSequenceKeypoint.new(math.max(0.002, va * 0.99), 1), NumberSequenceKeypoint.new(1, 1) })
			for _, x in rios do
				x.v.Transparency = alfa
			end
		else
			fondo.Transparency = 0.3 + 0.7 * k
			orillas[1].Transparency, orillas[2].Transparency = k, k
			for _, x in rios do
				x.v.Transparency = NumberSequence.new(if hay then k else 1)
			end
		end
		return true
	end)
	return function()
		fin = true
	end
end
local function zona(f: Formas.Forma, dura: number, tono: string?): () -> ()
	local colores = if tono then Pixel.tono(tono) else Pixel.PELIGRO
	local fuego = luzDe(colores).llamas ~= nil
	if fuego and f.tipo == "carril" and not f.huecos then
		return reguero(f, dura, colores)
	elseif fuego and f.tipo == "cruz" then
		local dir, medio = f.dir or V(0, 0, 1), (f.ancho or 6) / 2
		local brazos: { () -> () } = {}
		for i, largo in { f.frente or 0, f.lados or 0, f.atras or 0, f.lados or 0 } do
			if largo > 0 then
				table.insert(brazos, reguero({ tipo = "carril", pos = f.pos, dir = A(0, (i - 1) * math.pi / 2, 0) * dir, ancho = medio * 2, largo = largo + medio }, dura, colores))
			end
		end
		return function()
			for _, quita in brazos do
				quita()
			end
		end
	end
	local rojo = luzDe(colores).rojo == true
	local avisa = if rojo then Pixel.PELIGRO else colores
	local listo = avisa[3]:Lerp(avisa[2], 0.55) -- más claro, sin llegar a blanco: un área grande no debe deslumbrar
	local lista = tender(f, GRUPOS, avisa, 0.84, 0.35)
	local sola = true -- sin orilla que la dibuje, va más llena
	for _, r in lista do
		sola = sola and not r.orilla
	end
	local llena = if sola and f.tipo ~= "tablero" then 0.32 else 0.5
	local t, van, blanco, fin, ardio, brota = 0, 0, false, false, false, false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t < dura and not fin then
			local toca = math.min(GRUPOS, math.floor(t / dura * GRUPOS) + 1)
			if toca > van then
				van = toca
				for _, r in lista do
					if r.grupo <= van then
						r.p.Transparency = if r.orilla then 0 else llena
					end
				end
			end
			if not blanco and t > dura - 0.13 then -- «¡ya!»
				blanco = true
				for _, r in lista do
					r.p.Color = if r.orilla then avisa[1] else listo
					r.p.Transparency = if r.orilla then 0 else llena * 0.6
				end
			end
			return true
		end
		local k = if fin then 1 else (t - dura) / 0.26
		if k >= 1 then
			for _, r in lista do
				guardar(r.p, partes, cfs)
			end
			return false
		end
		local suya = vestido[colores]
		if suya and not brota and not fin then
			brota = true
			reparte(lista :: { Losa }, 7, function(donde, lado)
				suya.brote(donde, math.clamp(lado * 1.6, 6, 11), 0.8, 0.32)
			end)
		end
		if fuego then -- arde de golpe: llamas por toda la forma, y el piso se apaga
			if not ardio and not suya then
				ardio = true
				for _ = 1, math.min(9, 3 + #lista // 4) do
					local r = lista[azar:NextInteger(1, #lista)]
					Vfx.motas("FxLlamarada", CFrame.new(r.x, PISO + 0.8, r.z), { n = 2, color = colores[3], color2 = colores[1], area = V(math.min(9, r.ancho), 0.3, math.min(9, r.fondo)), tam = { 2, 4.4, 3 }, vida = { 0.25, 0.5 }, vel = { 5, 16 }, abre = 14, sube = 8, giro = { -16, 16 }, brillo = 2.2, suma = 0.75 })
				end
			end
			for _, r in lista do
				r.p.Transparency = (if r.orilla then 0.1 else 0.45) * (1 - k) + k
				table.insert(partes, r.p)
				table.insert(cfs, CFrame.new(r.x, PISO, r.z))
			end
			return true
		end
		if rojo and not ardio then
			ardio = true
			for _, r in lista do
				r.p.Color = colores[if r.orilla then 2 else 3]
			end
		end
		-- brincan por grupos, de a tres alturas
		for _, r in lista do
			local suyo = math.clamp(k * 1.6 - (r.grupo - 1) / GRUPOS * 0.6, 0, 1)
			local alto = math.floor(4 * suyo * (1 - suyo) * 3 + 0.5) / 3 * (if r.orilla then 2.6 else 1.5) + 0.12
			r.p.Size = V(r.ancho, alto, r.fondo)
			r.p.Transparency = if suyo > 0.66 then 0.7 elseif r.orilla then 0.1 else 0.4
			table.insert(partes, r.p)
			table.insert(cfs, CFrame.new(r.x, PISO + alto / 2 - 0.06, r.z))
		end
		return true
	end)
	return function()
		fin = true
	end
end
function Pixel.zona(f: Formas.Forma, dura: number, tono: string?): () -> ()
	local franja = f.tipo == "carril" or f.tipo == "sierpe"
	local alcance = if franja then (f.ancho or 8) / 2 + (if f.tipo == "sierpe" then f.onda or 12 else 0) else Formas.alcance(f)
	local avisa = Vfx.avisa(f.pos, alcance, dura, if franja then f.dir or V(0, 0, -1) else nil, f.largo or 20)
	local quita = zona(f, dura, tono)
	return function()
		avisa.hasta = 0
		quita()
	end
end

-- Lumbre de verdad: un rectángulo de piso agrietado con lenguas esculpidas que bailan. La orilla dice hasta dónde quema.
local prendidas = 0 -- lenguas de charco a la vez
local function hoguera(centro: CFrame, ancho: number, largo: number, dura: number, colores: Colores, llamas: { string }): () -> ()
	local base = centro * CFrame.new(0, PISO, 0)
	local fondo = placa(V(ancho, 0.1, largo), colores[4], 0.42)
	local orillas: { Part } = {}
	for i = 1, 4 do
		orillas[i] = placa(if i <= 2 then V(ancho, 0.22, 0.34) else V(0.34, 0.22, largo), colores[3], 0.1)
	end
	Vfx.piso("FxGrietas", base.Position, 1, math.min(ancho, largo) * 0.66, dura, colores[2], { entra = 0.25, brillo = 2.2, suma = 0.8, alfa = { 0, 0.1, 0.15, 0.25, 1 }, alto = PISO + 0.12, giro = azar:NextNumber(0, 6) })
	local fuego = arde("FxLlamarada", colores, base * CFrame.new(0, 1, 0), V(ancho * 0.8, 0.3, largo * 0.8), math.clamp(ancho * largo * 0.06, 3, 9), dura)
	type Lengua = { c: Cuerpo, x: number, z: number, alto: number, fase: number, gira: number, y: number }
	local lista: { Lengua } = {}
	local n = if prendidas > 34 then 1 else math.clamp(math.floor(ancho * largo / 34 + 0.5), 1, 4)
	for i = 1, n do
		local nombre = llamas[if i % 3 == 0 then math.min(2, #llamas) else 1]
		local c = sacar(nombre, colores[2])
		if not c then
			break
		end
		prendidas += 1
		local k = azar:NextNumber(0.5, 0.78) * math.clamp(math.min(ancho, largo) / 8, 0.6, 1.1) * (if i % 3 == 0 then 0.8 else 1)
		tallar(c, if c.suplente then V(1.4, 3.4 * k, 1.4) else Vector3.one * k)
		local f = (i - 0.5) / n
		table.insert(lista, { c = c, x = (if ancho > largo then f - 0.5 else azar:NextNumber(-0.26, 0.26)) * ancho * 0.8, z = (if ancho > largo then azar:NextNumber(-0.26, 0.26) else f - 0.5) * largo * 0.8, alto = 7 * k, fase = azar:NextNumber(0, 6), gira = azar:NextNumber(0, 6), y = if c.suplente then 1.7 * k else 0 })
	end
	local t, fin = 0, false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if fin and t < dura then
			dura = t -- se apaga antes
			Vfx.calla(fuego)
		end
		local acaba = t - dura
		if acaba >= 0.4 then
			guardar(fondo, partes, cfs)
			for _, p in orillas do
				guardar(p, partes, cfs)
			end
			for _, x in lista do
				dejar(x.c, partes, cfs)
			end
			prendidas -= #lista
			return false
		end
		local paso = math.floor(t * 12) / 12 -- la lumbre baila a saltitos
		local late = 0.5 + 0.5 * math.sin(paso * 9)
		local apaga = math.clamp((t - dura + 0.5) / 0.9, 0, 1)
		fondo.Transparency = 0.42 + 0.58 * apaga
		table.insert(partes, fondo)
		table.insert(cfs, base)
		for i, p in orillas do
			p.Transparency = (0.05 + 0.25 * late) * (1 - apaga) + apaga
			p.Color = colores[if (math.floor(t * 8) + i) % 3 == 0 then 2 else 3]
			table.insert(partes, p)
			table.insert(cfs, base * (if i <= 2 then CFrame.new(0, 0.06, (i * 2 - 3) * (largo / 2 - 0.17)) else CFrame.new((i * 2 - 7) * (ancho / 2 - 0.17), 0.06, 0)))
		end
		for _, x in lista do
			local sale = math.min(1, t / 0.22) - math.max(0, acaba) / 0.4
			local brinca = math.sin(paso * 11 + x.fase)
			llevar(x.c, centro * CFrame.new(x.x, x.y - x.alto * (1 - sale) + (brinca - 1) * x.alto * 0.07, x.z) * A(math.sin(paso * 7 + x.fase) * 0.1, x.gira + math.sin(paso * 5 + x.fase) * 0.35, brinca * 0.09), partes, cfs)
		end
		return true
	end)
	return function()
		fin = true
	end
end
-- El piso queda ardiendo (o maldito) con esa forma: se ve por dónde quema y de ahí salen llamas, almas, vapor…
function Pixel.charco(f: Formas.Forma, dura: number, tono: string?): () -> ()
	local colores = Pixel.tono(tono)
	local llamas = luzDe(colores).llamas
	if llamas and (f.tipo == "cuadro" or f.tipo == "carril") then
		local pie = CFrame.lookAlong(V(f.pos.X, 0, f.pos.Z), f.dir or V(0, 0, 1))
		local ancho, largo = (f.medio or 4) * 2, (f.medio or 4) * 2
		if f.tipo == "carril" then
			ancho, largo = f.ancho or 8, f.largo or 20
			pie *= CFrame.new(0, 0, -largo / 2)
		end
		return hoguera(pie, ancho, largo, dura, colores, llamas)
	end
	local lista = tender(f, 3, colores, 0.45, 0)
	-- los emisores van en los renglones más grandes; el resto sólo brilla
	local orden = table.clone(lista)
	table.sort(orden, function(a: Renglon, b: Renglon)
		return a.ancho * a.fondo > b.ancho * b.fondo
	end)
	local fuegos: { BasePart } = {}
	local suyos: { () -> () } = {} -- y encima, lo que se queda vivo de su familia
	local nombre = nombres[colores]
	if nombre then
		reparte(lista :: { Losa }, 4, function(donde, lado, i)
			table.insert(suyos, Vfx.dibujo(`Est{nombre}Queda`, donde + V(0, 0.4, 0), math.clamp(lado * 0.9, 3.5, 6), dura, { pie = true, crece = { 0.2, 1, 1, 1, 1, 0.9, 0.2 }, espejo = i % 2 == 0, brillo = Vfx.brillos[nombre] }))
		end)
	end
	for i = 1, math.min(6, #orden) do -- (el Faraón deja once seguidos: con más, un celular lo resiente)
		local r = orden[i]
		local lados = r.ancho * r.fondo
		fuegos[i] = arde(luzDe(colores).arde, colores, CFrame.new(r.x, PISO + 1.2, r.z), V(r.ancho * 0.9, 0.3, r.fondo * 0.9), math.clamp(lados * 0.4, 2.5, 13), dura)
	end
	local t, cambio, chispa, fin = 0, 1, 0, false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		cambio += dt
		chispa += dt
		if fin or t >= dura or #lista == 0 then
			for _, r in lista do
				guardar(r.p, partes, cfs)
			end
			if fin then
				for _, p in fuegos do
					Vfx.calla(p)
				end
				for _, quita in suyos do
					quita()
				end
			end
			return false
		end
		if cambio > 0.15 then
			cambio = 0
			local queda = (dura - t) / 0.45 -- al final se apaga de afuera hacia adentro
			for _, r in lista do
				local alto = if r.orilla then azar:NextInteger(1, 3) * 0.14 else 0.12
				r.p.Size = V(r.ancho, alto, r.fondo)
				r.p.Color = colores[if r.orilla then azar:NextInteger(1, 2) else azar:NextInteger(3, 4)]
				r.p.Transparency = if queda < 1 and r.grupo / 3 > queda then 0.88 elseif r.orilla then 0.05 else 0.5
			end
		end
		if chispa > 0.14 then
			chispa = 0
			local r = lista[azar:NextInteger(1, #lista)]
			Pixel.cubos(V(r.x + azar:NextNumber(-0.5, 0.5) * r.ancho, PISO + 0.4, r.z + azar:NextNumber(-0.5, 0.5) * r.fondo), 1, colores, 5, 0.5, 0.7, { cae = -9, sube = 1.4 })
		end
		return true
	end)
	return function()
		fin = true
	end
end

-- Un muro de arena que recorre la arena como una ola. Primero sale del piso donde está, para que veas por dónde se pasa: cada hueco
-- va entre dos postes de luz. `d`: lo mismo que cuenta el servidor en Tacticas.muro.
export type Muro = { pos: Vector3, dir: Vector3, ancho: number, huecos: { { number } }, recorre: number, vel: number, alto: number, aviso: number, tono: string?, luz: boolean?, recta: boolean? } -- `recta`: la sala es cuadrada y la ola llega a los rincones
-- Los tramos que quedan entre hueco y hueco, y los dos faros de oro de cada hueco: por ahí se pasa. Cada faro es una pieza esculpida
-- (asta con vetas de luz y una linterna arriba); lo que le sobra de asta se queda bajo el piso.
export type Poste = { x: number, alto: number, c: { Vfx.Trozo }, cerca: boolean }
local CAPITEL = 13.7 -- a qué altura de la pieza se abre la linterna: esa parte asoma encima de la ola
local function faro(x: number, alto: number): Poste
	return { x = x, alto = alto, c = Vfx.cuerpo("FaroPaso", Pixel.ORO[2]), cerca = false }
end
-- Los lleva a `z` de la ola, hundidos `baja` studs.
function Pixel.plantar(postes: { Poste }, base: CFrame, z: number, baja: number, partes: { BasePart }, cfs: { CFrame })
	local cam = workspace.CurrentCamera
	local ojo = if cam then cam.CFrame.Position else LEJOS.Position
	for _, x in postes do
		local en = base * CFrame.new(x.x, math.min(0, x.alto - CAPITEL) - baja, z)
		local cerca = V(en.X - ojo.X, 0, en.Z - ojo.Z).Magnitude < 9 -- al pasar junto a la cámara deja ver
		if cerca ~= x.cerca then
			x.cerca = cerca
			for _, y in x.c do
				y.p.Transparency = if cerca then 0.75 else 0
			end
		end
		for _, y in x.c do
			table.insert(partes, y.p)
			table.insert(cfs, en * CFrame.new(y.base))
		end
	end
end
function Pixel.arrancar(postes: { Poste })
	for _, x in postes do
		Vfx.quita(x.c)
	end
end
function Pixel.partir(d: Muro): ({ { number } }, { Poste })
	local tramos: { { number } }, postes: { Poste } = {}, {}
	local desde = -d.ancho / 2
	local huecos = table.clone(d.huecos)
	table.sort(huecos, function(a: { number }, b: { number })
		return a[1] < b[1]
	end)
	for _, h in huecos do
		if h[1] - desde > 0.5 then
			table.insert(tramos, { desde, h[1] })
		end
		desde = h[2]
		for _, x in h do
			table.insert(postes, faro(x, d.alto + 0.6))
		end
	end
	if d.ancho / 2 - desde > 0.5 then
		table.insert(tramos, { desde, d.ancho / 2 })
	end
	return tramos, postes
end
-- La misma ola, pero de fuego: una fila de lenguas echadas hacia adelante, con el filo encendido al ras del piso y lo quemado detrás.
local function llamarada(d: Muro, colores: Colores, llamas: { string })
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	local alta = d.alto > 4
	local tramos, postes = Pixel.partir(d)
	type Lengua = { c: Cuerpo, x: number, z: number, y: number, alto: number, fase: number, gira: number }
	type Frente = { a: number, b: number, filo: Tira, cortina: Tira, quemado: Tira, lumbre: BasePart, humo: BasePart }
	local lista: { Lengua }, frentes: { Frente } = {}, {}
	local total = d.aviso + d.recorre / d.vel
	local ALTO = if alta then d.alto * 1.12 else d.alto + 1.5 -- las puntas pasan un poco de lo que pega
	for _, tr in tramos do
		local largo, medio = tr[2] - tr[1], (tr[1] + tr[2]) / 2
		local cada = if alta then 5.6 else 4.4
		local n = math.max(1, math.floor(largo / cada + 0.5))
		for i = 1, n do
			local nombre = if alta then llamas[if i % 2 == 0 then 3 else 2] or llamas[#llamas] else llamas[1]
			local c = sacar(nombre, colores[2], nil, true)
			if c then
				local mide = Vfx.mide(nombre)
				local alto = ALTO * azar:NextNumber(0.84, 1.12)
				local k = if c.suplente then V(2.4, alto, 1.6) else V(largo / n / mide.X * 1.5, alto / mide.Y, largo / n / mide.Z * 1.3)
				tallar(c, k)
				table.insert(lista, { c = c, x = tr[1] + (i - 0.5) * largo / n, z = azar:NextNumber(-0.5, 0.7), y = if c.suplente then alto / 2 else 0, alto = alto, fase = azar:NextNumber(0, 6), gira = azar:NextNumber(-0.7, 0.7) })
			end
		end
		local area = V(largo, 0.6, 1.4)
		table.insert(frentes, {
			a = tr[1], b = tr[2],
			filo = tira("FxCintaOla", 2.4, colores[1], colores[1], 2.6, 0.95, { largo = 11, corre = 1, z = 0.4 }),
			cortina = tira("FxCintaLlama", ALTO * 1.25, colores[3], colores[3], 2, 0.75, { largo = ALTO * 3.4, corre = 0.9, z = -0.6 }),
			quemado = tira("FxCintaOla", 7, colores[4], colores[4], 1.7, 0.5, { largo = 13, corre = -0.4 }),
			lumbre = arde("FxLlamarada", colores, base * CFrame.new(medio, 1, 0), area, 5 + largo * 0.32, total),
			humo = Vfx.motas("FxCuadritos", base * CFrame.new(medio, ALTO * 0.6, 0.5), { cada = 5 + largo * 0.3, dura = total, color = colores[3], color2 = colores[1], area = area, tam = { 1.4, 1.1, 0.3 }, vida = { 0.4, 0.9 }, vel = { 5, 16 }, abre = 40, cae = -6, giro = { 0, 360 }, brillo = 2.5, suma = 0.95 }),
		})
	end
	local t, brinca = -d.aviso, 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local va = math.clamp(d.vel * t, 0, d.recorre)
		local acaba = t - d.recorre / d.vel
		if acaba > 0.35 then
			for _, x in lista do
				dejar(x.c, partes, cfs)
			end
			Pixel.arrancar(postes)
			for _, x in frentes do
				cortar({ x.filo, x.cortina, x.quemado })
			end
			return false
		end
		local sale = if d.aviso > 0 then math.clamp((t + d.aviso) / (d.aviso * 0.7), 0, 1) else math.clamp((t + 0.05) / 0.16, 0, 1)
		sale = 1 - (1 - sale) ^ 2
		local hunde = math.max(0, acaba) / 0.35
		local paso = math.floor(t * 14) / 14
		local yo = Players.LocalPlayer and Players.LocalPlayer.Character
		local raiz = yo and yo:FindFirstChild("HumanoidRootPart")
		local tu = if raiz and raiz:IsA("BasePart") then base:PointToObjectSpace(raiz.Position) else nil
		for _, x in lista do
			if alta then -- mientras te pasa por encima no te esconde
				aclara(x.c, if tu and math.abs(tu.Z + va) < 7 and math.abs(tu.X - x.x) < 9 then 0.6 else 0)
			end
			local baila = math.sin(paso * 13 + x.fase)
			llevar(x.c, base * CFrame.new(x.x, x.y - x.alto * ((1 - sale) + hunde) + (baila - 1) * x.alto * 0.06, x.z - va) * A(-0.3 - 0.1 * baila, x.gira + math.sin(paso * 6 + x.fase) * 0.3, baila * 0.08), partes, cfs)
		end
		Pixel.plantar(postes, base, -0.4 - va, ((1 - sale) + hunde) * (d.alto + 3), partes, cfs)
		local claro = math.clamp(math.max(1 - sale, hunde), 0, 1)
		local alfa, tenue = NumberSequence.new(claro), NumberSequence.new(0.3 + 0.7 * claro)
		for _, x in frentes do
			x.filo.a.CFrame, x.filo.b.CFrame = base * CFrame.new(x.a, 1.2, -1 - va) * DE_PIE, base * CFrame.new(x.b, 1.2, -1 - va) * DE_PIE
			local y = ALTO * (0.6 - (1 - sale) - hunde)
			x.cortina.a.CFrame, x.cortina.b.CFrame = base * CFrame.new(x.a, y, 0.9 - va) * DE_PIE, base * CFrame.new(x.b, y, 0.9 - va) * DE_PIE
			local w = math.max(0.3, math.min(7, va + 1))
			x.quemado.a.CFrame, x.quemado.b.CFrame = base * CFrame.new(x.a, PISO + 0.14, w / 2 - 0.4 - va) * TENDIDA, base * CFrame.new(x.b, PISO + 0.14, w / 2 - 0.4 - va) * TENDIDA
			x.quemado.v.Width0, x.quemado.v.Width1 = w, w
			x.filo.v.Transparency, x.cortina.v.Transparency, x.quemado.v.Transparency = alfa, tenue, tenue
			local medio = (x.a + x.b) / 2
			for _, p in { x.lumbre, x.humo } do
				table.insert(partes, p)
				table.insert(cfs, base * CFrame.new(medio, if p == x.lumbre then 1 else ALTO * 0.6, -va))
			end
		end
		brinca += dt
		if brinca > 0.13 and t > 0 and acaba <= 0 then
			brinca = 0
			local tr = tramos[azar:NextInteger(1, #tramos)]
			if tr then
				Pixel.cubos((base * CFrame.new(azar:NextNumber(tr[1], tr[2]), 0.6, -va - 1)).Position, 1, luzDe(colores).roca, 15, 1, 0.7, { hacia = d.dir + V(0, 0.9, 0), abre = 0.5, material = LISO })
			end
		end
		return true
	end)
end
function Pixel.muro(d: Muro)
	local colores = Pixel.tono(d.tono)
	local llamas = luzDe(colores).llamas
	if llamas then
		llamarada(d, colores, llamas)
		return
	end
	local roca = luzDe(colores).roca
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	local tramos, postes = Pixel.partir(d)
	type Pedazo = { c: Cuerpo, x: number, y: number, gira: number, i: number }
	type Tramo = { a: number, b: number, pie: Tira, cresta: Tira, polvo: BasePart, arena: BasePart }
	local lista: { Pedazo }, frentes: { Tramo } = {}, {}
	local total = d.aviso + d.recorre / d.vel
	local mide = Vfx.mide("OlaArena1")
	for _, tr in tramos do
		local largo, medio = tr[2] - tr[1], (tr[1] + tr[2]) / 2
		local n = math.max(1, math.floor(largo / 5.4 + 0.5))
		local paso = largo / n
		for i = 1, n do
			local nombre = if (i + #lista) % 2 == 0 then "OlaArena1" else "OlaArena2"
			local c = sacar(nombre, colores[2], if colores == Pixel.ARENA then BLANCO else colores[2], true)
			if c then
				local alto = d.alto * azar:NextNumber(0.92, 1.12)
				tallar(c, if c.suplente then V(paso, alto, 3) else V(paso / mide.X * 1.06, alto / mide.Y, 0.85))
				table.insert(lista, { c = c, x = tr[1] + (i - 0.5) * paso, y = if c.suplente then alto / 2 else 0, gira = azar:NextNumber(-0.05, 0.05), i = #lista })
			end
		end
		local area = V(largo, 0.6, 1.5)
		table.insert(frentes, {
			a = tr[1], b = tr[2],
			pie = tira("FxCintaOla", 3, colores[1], colores[1], 2.2, 0.9, { largo = 12, corre = 0.8, z = 0.3 }), -- el filo, al ras del piso: hasta aquí llega
			cresta = tira("FxCintaArena", d.alto * 0.7, colores[2], colores[2], 1.5, 0.45, { largo = 20, corre = 1.6, cara = true }),
			polvo = Vfx.motas("Polvo", base * CFrame.new(medio, 0.8, -1.5), { cada = 6 + largo * 0.7, dura = total, color = colores[2], color2 = colores[1], area = area, tam = { 2, 4.2, 5 }, vida = { 0.4, 0.8 }, vel = { 6, 15 }, abre = 55, freno = 2.5, sube = 5, alfa = { 0.25, 0.45, 1 }, brillo = 1, suma = 0.1, giro = { 0, 360 } }),
			arena = Vfx.motas("FxCuadritos", base * CFrame.new(medio, d.alto, 0), { cada = 5 + largo * 0.5, dura = total, color = colores[3], color2 = colores[1], area = area, tam = { 1.3, 1, 0.3 }, vida = { 0.5, 0.9 }, vel = { 4, 14 }, abre = 70, cae = 26, giro = { 0, 360 }, brillo = 1.5, suma = 0.6 }),
		})
	end
	local t, brinca = -d.aviso, 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local va = math.clamp(d.vel * t, 0, d.recorre)
		local acaba = t - d.recorre / d.vel
		if acaba > 0.4 then
			for _, x in lista do
				dejar(x.c, partes, cfs)
			end
			Pixel.arrancar(postes)
			for _, x in frentes do
				cortar({ x.pie, x.cresta })
			end
			return false
		end
		local sale = if d.aviso > 0 then math.clamp((t + d.aviso) / (d.aviso * 0.7), 0, 1) else 1
		sale = 1 - (1 - sale) ^ 2
		local hunde = math.max(0, acaba) / 0.4
		local avanza = t > 0 and acaba <= 0
		local baja = ((1 - sale) + hunde) * (d.alto + 2)
		local yo = Players.LocalPlayer and Players.LocalPlayer.Character
		local raiz = yo and yo:FindFirstChild("HumanoidRootPart")
		local tu = if raiz and raiz:IsA("BasePart") then base:PointToObjectSpace(raiz.Position) else nil
		for _, x in lista do
			aclara(x.c, if tu and math.abs(tu.Z + va) < 7 and math.abs(tu.X - x.x) < 9 then 0.6 else 0) -- mientras te pasa por encima no te esconde
			local onda = math.sin(t * 9 + x.i * 1.3)
			llevar(x.c, base * CFrame.new(x.x, x.y - baja + (if avanza then onda * 0.35 else 0), 0.6 - va) * A((if avanza then onda * 0.07 else 0) - 0.04, x.gira, 0), partes, cfs)
		end
		Pixel.plantar(postes, base, -0.4 - va, baja * 1.4, partes, cfs)
		local claro = NumberSequence.new(math.clamp(math.max(1 - sale, hunde), 0, 1))
		for _, x in frentes do
			x.pie.a.CFrame, x.pie.b.CFrame = base * CFrame.new(x.a, 1.5, -1.6 - va) * DE_PIE, base * CFrame.new(x.b, 1.5, -1.6 - va) * DE_PIE
			local y = d.alto * 0.94 - baja
			x.cresta.a.CFrame, x.cresta.b.CFrame = base * CFrame.new(x.a, y, 0.8 - va), base * CFrame.new(x.b, y, 0.8 - va)
			x.pie.v.Transparency, x.cresta.v.Transparency = claro, claro
			local medio = (x.a + x.b) / 2
			table.insert(partes, x.polvo)
			table.insert(cfs, base * CFrame.new(medio, 0.8, -1.5 - va))
			table.insert(partes, x.arena)
			table.insert(cfs, base * CFrame.new(medio, math.max(0.5, d.alto - baja), -va))
		end
		brinca += dt
		if brinca > 0.1 and (avanza or sale < 1) then
			brinca = 0
			local tr = tramos[azar:NextInteger(1, #tramos)]
			if tr then
				Pixel.cubos((base * CFrame.new(azar:NextNumber(tr[1], tr[2]), 0.6, -va - 1)).Position, 2, roca, 15, 1.1, 0.7, { hacia = d.dir + V(0, 0.9, 0), abre = 0.5, material = LISO })
			end
		end
		return true
	end)
end

-- Arco de cinta pegado a `eje`: de `desde` a `hasta` grados (0 = su frente, positivo = izquierda), con el filo hacia afuera. Nace delgado
-- en `desde` y llega entero a `hasta`; con `luna` es delgado en las dos puntas. `gira`: cómo va puesto contra el eje.
local function arco(eje: BasePart, que: string, radio: number, ancho: number, desde: number, hasta: number, color: Color3, color2: Color3, brillo: number, suma: number, alza: number, gira: CFrame?, luna: boolean?): { Beam }
	local n = math.max(1, math.ceil(math.abs(hasta - desde) / 62))
	if luna then
		n = math.max(4, n)
	end
	local paso = math.rad(hasta - desde) / n
	local mango = 4 / 3 * math.tan(math.abs(paso) / 4) * (radio - ancho / 2)
	local cara = (if paso > 0 then A(0, math.pi, 0) * A(math.pi / 2, 0, 0) else A(-math.pi / 2, 0, 0)) * A(alza, 0, 0)
	local function gordo(f: number): number
		return if luna then ancho * math.max(0.02, math.sin(f * math.pi)) ^ 0.8 else ancho * (0.25 + 0.75 * f)
	end
	local anclas: { Attachment }, lista: { Beam } = {}, {}
	for i = 0, n do
		anclas[i + 1] = Dibujo.ancla((gira or CFrame.new()) * A(0, math.rad(desde) + paso * i, 0) * CFrame.new(0, 0, -radio) * cara * CFrame.new(0, -gordo(i / n) / 2, 0), eje)
	end
	for i = 1, n do
		local v = capa(anclas[i], anclas[i + 1], que, gordo((i - 1) / n), gordo(i / n), color:Lerp(color2, (i - 1) / n), color:Lerp(color2, i / n), brillo, suma)
		v.TextureLength, v.CurveSize0, v.CurveSize1, v.Segments = 1 / n, mango, mango, 10
		v:SetTextureOffset((i - 1) / n)
		lista[i] = v
	end
	return lista
end
-- Una ola de luz: el tajo que se suelta de la espada y corre por el piso, dos medias lunas cruzadas con su filo blanco al frente. A su
-- paso deja el piso cortado. No se ve antes de salir: de eso ya avisa la franja del piso.
function Pixel.ola(d: Muro)
	local colores = Pixel.tono(d.tono)
	local roca = luzDe(colores).roca
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	local k = math.sqrt(d.ancho * d.ancho + d.alto * d.alto) / 18.5
	local inclina = math.atan2(d.alto, d.ancho)
	local dura = d.recorre / d.vel
	local eje = Dibujo.parte(BLOQUE, Vector3.one * 0.2, LEJOS, colores[2], NEON, 1)
	local cintas: { { v: Beam, claro: number } } = {}
	local hojas: { { trozos: { Vfx.Trozo }, cruza: number, k: number, atras: number } } = {}
	for i, x in { { 1, 1.12 }, { -1, 0.9 } } do -- la que manda y la que la cruza
		local r, cruza = 10 * k * x[2], x[1] * inclina
		local gira = A(0, 0, cruza) * CFrame.new(0, 0, r)
		local function pon(claro: number, lista: { Beam })
			for _, v in lista do
				table.insert(cintas, { v = v, claro = claro })
			end
		end
		if not Vfx.hay("Luna") then -- sin las lunas esculpidas, con cintas
			pon(0, arco(eje, "FxCintaFilo", r * 1.09, r * 0.95, -74, 74, colores[4], colores[4], 1, 0, 0.1, gira * CFrame.new(0, 0, 0.5), true)) -- un borde hondo para que resalte
			pon(0, arco(eje, "FxCintaFilo", r * 1.05, r * 0.9, -72, 72, colores[3], colores[3], 2, 0.6, 0.4, gira, true))
			pon(0, arco(eje, "FxCintaTajo", r * 1.02, r * 0.75, -68, 68, colores[2], colores[2], 2.8, 0.8, -0.4, gira, true))
			pon(0.1, arco(eje, "FxCintaRoto", r * 1.18, r * 0.7, -62, 62, colores[2], colores[3], 2.4, 1, 0, gira, true))
			if i == 1 then -- los ecos que deja atrás le dan cuerpo
				pon(0.3, arco(eje, "FxCintaTajo", r * 0.98, r * 0.6, -66, 66, colores[3], colores[3], 2.2, 0.7, 0.2, gira * CFrame.new(0, 0, 2.4), true))
				pon(0.5, arco(eje, "FxCintaTajo", r * 0.94, r * 0.5, -62, 62, colores[4], colores[4], 2, 0.6, -0.2, gira * CFrame.new(0, 0, 4.8), true))
			end
		end
		for eco = 0, if Dibujo.cupo(10) > 4 then 2 - i else 0 do -- la de atrás, más honda, le da cuerpo
			local luna = Vfx.cuerpo("Luna", colores[2])
			Vfx.pinta(luna, if eco == 0 then BLANCO else colores[2], if eco == 0 then colores[1] else colores[3], if eco == 0 then colores[2] else colores[3], colores[4])
			table.insert(hojas, { trozos = luna, cruza = cruza, k = k * x[2] * (1 - eco * 0.05), atras = eco * 2.2 })
		end
	end
	Vfx.cola(eje, "FxCintaFilo", d.alto, colores[2], colores[4], 0.26)
	Vfx.prende(eje, CFrame.new(), "FxHalo", { cada = 9, dura = dura, color = colores[2], tam = { d.alto * 1.1, d.alto * 1.4 }, vida = { 0.16 }, alfa = { 0.45, 0.9 }, pega = true, brillo = 1.4, suma = 1 })
	Vfx.cola(eje, "FxCintaViento", d.ancho * 1.5, colores[3], colores[3], 0.34, true)
	local corte = tira("FxCintaHaz", 2.6, colores[3], colores[2], 2.2, 0.8, { largo = 14 })
	local chispas = arde(luzDe(colores).arde, colores, base, V(d.ancho * 0.8, d.alto * 0.7, 0.5), 26, dura)
	local rayas = Vfx.motas("FxRaya", base, { cada = 44, dura = dura, color = colores[3], color2 = colores[1], area = V(d.ancho * 0.7, 1, 0.5), tam = { 1.9, 1.3, 0 }, vida = { 0.2, 0.45 }, vel = { 10, 34 }, abre = 60, cae = 30, mira = RUMBO, estira = { -0.8 }, brillo = 3, suma = 1 })
	local t, chispa, grieta, puso = -d.aviso, 0, 0, -1
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t < 0 then
			return true
		end
		local va = math.min(d.vel * t, d.recorre)
		local acaba = t - dura
		if acaba > 0.6 then
			for _, x in hojas do
				Vfx.quita(x.trozos)
			end
			cortar({ corte })
			eje:Destroy()
			return false
		end
		-- nace del piso con el tajo y al final se hunde
		local sale, hunde = math.min(1, t / 0.1), math.clamp(acaba / 0.22, 0, 1)
		local late = 1 + math.sin(t * 60) * 0.05
		local frente = base * CFrame.new(0, d.alto * (0.5 * sale - hunde * 0.6), -va)
		for _, x in hojas do
			local crece = x.k * (0.55 + 0.45 * sale) * (1 - hunde)
			Vfx.colocar(x.trozos, if hunde >= 1 then LEJOS else frente * A(0, 0, x.cruza) * CFrame.new(0, 0, 10 * crece + x.atras), V(late, 1, 1) * math.max(0.02, crece))
		end
		for _, p in { eje :: BasePart, chispas, rayas } do
			table.insert(partes, p)
			table.insert(cfs, frente)
		end
		-- pegada a tu cámara se aclara: que no te tape la pelea
		local cam = workspace.CurrentCamera
		local claro = math.max(hunde, 1 - sale, if cam then math.clamp((14 - (cam.CFrame.Position - frente.Position).Magnitude) / 10, 0, 0.75) else 0)
		if math.abs(claro - puso) > 0.08 or claro == 1 and puso < 1 then
			puso = claro
			for _, x in cintas do
				x.v.Transparency = NumberSequence.new(1 - (1 - claro) * (1 - x.claro))
			end
		end
		-- la cortada del piso crece con ella y se apaga sola
		corte.a.CFrame, corte.b.CFrame = base * CFrame.new(0, PISO + 0.12, 0) * ACOSTADA, base * CFrame.new(0, PISO + 0.12, -math.max(0.2, va)) * ACOSTADA
		if acaba > 0.1 then
			corte.v.Transparency = NumberSequence.new(math.min(1, (acaba - 0.1) / 0.5))
		end
		chispa += dt
		if chispa > 0.05 and acaba <= 0 then
			chispa = 0
			local lado = if azar:NextNumber() < 0.5 then -1 else 1
			Pixel.cubos((base * CFrame.new(lado * d.ancho * 0.4, 0.8, 1 - va)).Position, 1, roca, 15, 0.9, 0.6, { hacia = (base.RightVector * lado + V(0, 1.1, 0)).Unit, abre = 0.4, material = LISO })
		end
		if va - grieta > 9 and acaba <= 0 then
			grieta = va
			Vfx.piso("FxGrietas", (base * CFrame.new(0, 0, -va)).Position, 1.5, d.ancho * 0.75, 0.75, colores[3], { entra = 0.08, brillo = 2.2, alfa = { 0, 0.2, 0.6, 1 }, giro = azar:NextNumber(0, 6) })
		end
		return true
	end)
end

-- La estela de algo que gira: arcos de luz que van detrás de sus puntas, blancos junto a ellas y delgados al final.
-- `lee` dice en cada cuadro dónde está el eje, ya girado (la punta queda hacia su frente); con nil se deshace. Gira hacia la
-- izquierda visto desde arriba (el giro positivo de Roblox). `puntas`: qué tan lejos llega cada una; van repartidas en la vuelta.
function Pixel.estela(lee: () -> CFrame?, puntas: { number }, grados: number, colores: Colores)
	local eje = Dibujo.parte(BLOQUE, Vector3.one * 0.1, LEJOS, colores[2], NEON, 1)
	local cintas: { Beam } = {}
	local hojas: { { trozos: { Vfx.Trozo }, gira: CFrame, k: number } } = {}
	local cubos = Vfx.hay("GranA4")
	for n, radio in puntas do
		local a = (n - 1) * 360 / #puntas
		if cubos then -- la media luna esculpida abarca 150 grados y su punta va adelante
			local hoja = Vfx.cuerpo("GranA4", colores[2])
			Vfx.pinta(hoja, colores[1], colores[2], colores[3], colores[4])
			table.insert(hojas, { trozos = hoja, gira = A(0, math.rad(a - 75), 0), k = radio / 10 })
			continue
		end
		local ancho = math.clamp(radio * 0.34, 3, 9)
		for _, x in {
			arco(eje, "FxCintaTajo", radio, ancho, a - grados, a, colores[3], colores[1], 2.4, 0.9, 0.45),
			arco(eje, "FxCintaFilo", radio * 0.99, ancho * 1.7, a - grados * 0.9, a, colores[4], colores[2], 1.8, 0.65, -0.45),
			arco(eje, "FxCintaRoto", radio * 1.05, ancho * 1.5, a - grados * 1.15, a - 6, colores[3], colores[2], 2, 1, 0),
		} do
			table.move(x, 1, #x, #cintas + 1, cintas)
		end
	end
	local quita = 0
	local ultimo: CFrame? = nil
	Pixel.animar(function(dt, partes, cfs)
		local va = if quita == 0 then lee() else nil
		if va then
			ultimo = va
		else -- se apaga en su lugar
			quita += dt / 0.2
			if quita >= 1 or not ultimo then
				for _, x in hojas do
					Vfx.quita(x.trozos)
				end
				eje:Destroy()
				return false
			end
			for _, v in cintas do
				v.Transparency = NumberSequence.new(quita)
			end
		end
		local donde = ultimo or LEJOS
		for _, x in hojas do
			local k = x.k * (1 - quita * 0.25)
			Vfx.colocar(x.trozos, donde * x.gira, V(k, k * 0.6 * (1 - quita), k))
		end
		table.insert(partes, eje)
		table.insert(cfs, donde)
		return true
	end)
end

-- Un rayo que barre el piso de una orilla a la otra de un abanico: `d.sentido` 1, de izquierda a derecha de quien lo lanza.
export type Barrido = { pos: Vector3, dir: Vector3, angulo: number, r0: number, r1: number, aviso: number, dura: number, sentido: number, tono: string? }
-- En qué ángulo va (contra su frente, en grados) a los `t` segundos de empezar a barrer.
function Pixel.anguloDe(d: Barrido, t: number): number
	return (math.clamp(t / d.dura, 0, 1) - 0.5) * d.angulo * d.sentido
end
-- Tan rápido que no se ve pasar: queda la media luna completa, su quemada en el piso y lo que saltó con ella.
local function tajada(d: Barrido, colores: Colores)
	local base = CFrame.lookAlong(V(d.pos.X, PISO, d.pos.Z), d.dir)
	local desde, hasta = d.angulo / 2 * d.sentido, -d.angulo / 2 * d.sentido
	local ancho = d.r1 - d.r0
	local entra = math.max(0.06, d.dura)
	Vfx.tajo(base * CFrame.new(0, 1.5, 0), d.r1, desde, hasta, ancho * 0.32, colores[2], colores[3], 0.4, { exacto = true, entra = entra, brillo = 0.62, fondo = colores[4] })
	Vfx.tajo(base * CFrame.new(0, 4.4, 0) * A(math.rad(-6), 0, math.rad(5 * d.sentido)), d.r1 * 0.66, desde, hasta, ancho * 0.24, colores[1], colores[2], 0.24, { exacto = true, entra = entra, brillo = 0.9, fondo = colores[3], grueso = 0.5 })
	Vfx.tajo(base * CFrame.new(0, 0.1, 0), d.r1 * 0.99, desde, hasta, ancho * 0.3, colores[3], colores[4], 0.95, { exacto = true, entra = entra, brillo = 0.55, fondo = colores[4]:Lerp(C("#120A10"), 0.6), quema = true })
	local n = Dibujo.cupo(math.ceil(d.angulo / 24))
	for i = 1, n do
		local f = (i - 0.5) / n
		Dibujo.espera(d.dura * f, function()
			local radio = azar:NextNumber(0.62, 0.96) * d.r1
			local hacia = base * A(0, math.rad(desde + (hasta - desde) * f), 0)
			local pie = (hacia * CFrame.new(0, 0.4, -radio)).Position
			local corre = hacia.RightVector * d.sentido
			Vfx.rachas(pie, (corre + V(0, 0.5, 0)).Unit, 4, 2.2, 46, 26, colores[2])
			if i % 2 == 0 then
				arde(luzDe(colores).arde, colores, CFrame.new(pie), V(4, 0.4, 4), 9, 0.4)
				Pixel.cubos(pie, 2, luzDe(colores).roca, 22, 1, 0.8, { hacia = (corre + V(0, 0.8, 0)).Unit, abre = 0.35, material = LISO })
			end
		end)
	end
end
function Pixel.barrido(d: Barrido)
	local colores = Pixel.tono(d.tono)
	if d.dura < 0.7 then
		if d.aviso > 0 then
			Dibujo.espera(d.aviso, function()
				tajada(d, colores)
			end)
		else
			tajada(d, colores)
		end
		return
	end
	local luz = luzDe(colores)
	local largo, medio = d.r1 - d.r0, (d.r0 + d.r1) / 2
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	local eje = Dibujo.parte(BLOQUE, Vector3.one * 0.2, LEJOS, colores[2], NEON, 1)
	-- del lado de adentro al de afuera; el lado encendido de la cortina queda en el piso
	local de, a = Dibujo.ancla(A(0, math.pi / 2, 0) * CFrame.new(-largo / 2, 0, 0), eje), Dibujo.ancla(A(0, math.pi / 2, 0) * CFrame.new(largo / 2, 0, 0), eje)
	local de2, a2 = Dibujo.ancla(A(0, math.pi / 2, 0) * CFrame.new(-largo / 2, 1.2, 0) * DE_PIE, eje), Dibujo.ancla(A(0, math.pi / 2, 0) * CFrame.new(largo / 2, 1.2, 0) * DE_PIE, eje)
	local rayos = {
		capa(de, a, luz.cinta, 3.6, 4.6, colores[3], colores[3], 1.9, 0.85, { largo = 16, corre = 3, cara = true }),
		capa(de, a, "FxCintaHaz", 1.8, 2.4, colores[1], colores[1], 3, 1, { largo = 14, corre = 4, cara = true, z = 0.3 }),
		capa(de2, a2, "FxCintaOla", 3.4, 3.4, colores[2], colores[2], 2.4, 0.95, { largo = 12, corre = 2 }),
	}
	-- lo que ya barrió queda encendido un momento
	local rastro = Instance.new("Trail")
	rastro.Attachment0, rastro.Attachment1 = Dibujo.ancla(CFrame.new(0, -0.2, largo / 2), eje), Dibujo.ancla(CFrame.new(0, -0.2, -largo / 2), eje)
	rastro.Color, rastro.Transparency = ColorSequence.new(colores[2], colores[4]), NumberSequence.new(0.35, 1)
	rastro.Lifetime, rastro.LightEmission, rastro.LightInfluence, rastro.FaceCamera, rastro.Brightness = 0.32, 0.7, 0, false, 1.4
	rastro.Enabled = false
	rastro.Parent = eje
	local chispas = Vfx.motas("FxCuadritos", base, { cada = 46, dura = d.aviso + d.dura, color = colores[3], color2 = colores[1], area = V(1, 0.4, largo), tam = { 1.6, 1.3, 0.3 }, vida = { 0.3, 0.6 }, vel = { 6, 20 }, abre = 50, cae = 44, giro = { 0, 360 }, brillo = 2.6, suma = 0.95 })
	local fuego = arde(luz.arde, colores, base, V(1, 0.4, largo), 20, d.aviso + d.dura)
	local t, salto = -d.aviso, 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t < 0 then
			table.insert(partes, chispas)
			table.insert(cfs, LEJOS)
			table.insert(partes, fuego)
			table.insert(cfs, LEJOS)
			return true
		end
		if t >= d.dura then -- el rayo se corta; lo que dejó en el aire se apaga solo
			for _, v in rayos do
				v.Enabled = false
			end
			rastro.Enabled = false
			Debris:AddItem(eje, 0.4)
			return false
		end
		local cf = base * A(0, -math.rad(Pixel.anguloDe(d, t)), 0) * CFrame.new(0, 0.7, -medio)
		for _, p in { eje :: BasePart, chispas, fuego } do
			table.insert(partes, p)
			table.insert(cfs, cf)
		end
		rastro.Enabled = t > dt * 1.5 -- no arrastra desde donde estaba guardado
		salto += dt
		if salto > 0.08 then
			salto = 0
			Pixel.cubos((cf * CFrame.new(0, 0, azar:NextNumber(-0.5, 0.5) * largo)).Position, 1, luz.roca, 13, 0.9, 0.6, { material = LISO, sube = 1.3 })
		end
		return true
	end)
end

-- Un pico que sale del piso, se queda `dura` segundos y truena.
function Pixel.pico(pos: Vector3, alto: number, ancho: number, dura: number, colores: Colores, luz: Color3, espera: number?)
	local nombre = if azar:NextNumber() < 0.5 then "PicoObsidiana1" else "PicoObsidiana2"
	local c = sacar(nombre, colores[2], if colores == Pixel.OBSIDIANA then BLANCO else colores[2])
	if not c then
		return
	end
	local mide = Vfx.mide(nombre)
	tallar(c, if c.suplente then V(ancho * 0.6, alto, ancho * 0.6) else V(ancho / mide.X, alto / mide.Y, ancho / mide.X))
	local inclina = A(math.rad(azar:NextNumber(-9, 9)), azar:NextNumber(0, math.pi * 2), math.rad(azar:NextNumber(-9, 9)))
	local t, salio = -(espera or 0), false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t < 0 then
			return true
		elseif t >= dura then
			dejar(c, partes, cfs)
			Pixel.cubos(pos + V(0, alto * 0.4, 0), 5, colores, 15, ancho * 0.4, 0.9, { material = LISO })
			Vfx.motas("FxBrillo", CFrame.new(pos + V(0, alto * 0.5, 0)), { n = 4, color = luz, area = V(ancho, alto * 0.7, ancho) * 0.7, tam = { 0.4, ancho * 0.6, 0 }, vida = { 0.18, 0.4 }, brillo = 3, z = 1 })
			return false
		end
		if not salio then
			salio = true
			Vfx.piso("FxGrietas", pos, ancho * 0.4, ancho * 1.3, dura + 0.3, luz, { entra = 0.1, brillo = 2.4, alfa = { 0, 0, 0.4, 1 }, giro = azar:NextNumber(0, 6) })
			Pixel.polvo(pos, 3, ancho * 0.35, ancho * 3)
		end
		local sube = if t < 0.1 then t / 0.1 * 1.15 elseif t < 0.18 then 1.15 - (t - 0.1) / 0.08 * 0.15 else 1
		llevar(c, CFrame.new(pos.X, (sube - 1) * alto + (if c.suplente then alto / 2 else 0), pos.Z) * inclina, partes, cfs)
		return true
	end)
end

-- ===== Golpes =====
-- Destello: reventón de púas, estrella y luz que alumbra alrededor.
function Pixel.destello(pos: Vector3, tam: number, colores: Colores, dura: number)
	if tam < 6 then
		Vfx.motas("FxEstallido", CFrame.new(pos), { n = 1, color = colores[2], tam = { tam * 1.2, tam * 1.9 }, vida = { math.max(0.16, dura) }, alfa = { 0, 0, 0.2 }, giro = { 0, 360 }, brillo = 3, suma = 0.95, z = 1.5 })
		Vfx.estrella(pos, tam * 1.7, colores[1], math.max(0.16, dura))
		return
	end
	local e = vestido[colores]
	if e then
		Vfx.halo(pos, tam * 2.6, colores[4], 0.4, 1.1)
		e.golpe(pos, Vfx.cabe(pos, tam * 1.9, 0.7), 0.45 + math.min(0.35, tam * 0.012)) -- grande, pero que deje ver alrededor
	else
		Vfx.fogonazo(pos, tam, colores[2], dura * 1.15)
	end
	Vfx.chispas(pos, ARRIBA, 6 + math.floor(tam * 0.5), 14 + tam * 3, 180, colores[1], colores[3])
end

-- Columna de luz: sube de golpe, blanca por dentro, y se adelgaza.
function Pixel.columna(pos: Vector3, lado: number, alto: number, colores: Colores, dura: number)
	local arriba = pos + V(0, alto, 0)
	local entra, queda = math.min(0.1, dura * 0.16), dura * 0.14
	local t = dura - entra - queda
	Vfx.raya(luzDe(colores).cinta, pos, arriba, lado * 2.2, colores[4], t, { entra = entra, queda = queda, veces = math.max(1, alto / (lado * 5)), corre = 2.2, brillo = 1.6, suma = 0.6 })
	Vfx.raya("FxCintaEnergia", pos, arriba, lado * 1.35, colores[3], t * 0.9, { entra = entra, queda = queda, veces = math.max(1, alto / (lado * 6)), corre = 3, brillo = 2, suma = 0.8 })
	Vfx.raya("FxCintaHaz", pos, arriba, lado * 0.7, colores[1], t * 0.8, { entra = entra, queda = queda, veces = math.max(1, alto / (lado * 4)), corre = 4, brillo = 3 })
	local e, abajo = vestido[colores], pos.Y - Vfx.suelo(pos).Y < 4
	if e and abajo then
		e.brote(pos, math.clamp(alto * 0.5, lado * 2.2, lado * 3.4), dura * 1.15, 0.6)
	end
	if lado > 3 and abajo then -- nace del piso: su marca y rachas que suben con ella
		Pixel.cuadros(pos, lado * 1.3, colores, math.max(0.45, dura * 0.8))
		Vfx.motas("FxRaya", CFrame.new(pos + ARRIBA), { n = 10 + math.floor(lado), color = colores[2], color2 = colores[1], area = V(lado * 1.6, 1, lado * 1.6), tam = { 2.6, 1.8, 0 }, vida = { 0.35, 0.8 }, vel = { 26, 64 }, abre = 4, mira = RUMBO, estira = { -1 }, brillo = 2.8, suma = 1 })
	end
end

-- Las losas del piso brincan alrededor del golpe, de adentro hacia afuera, caen chuecas con luz por debajo y luego se hunden.
function Pixel.losas(centro: Vector3, medio: number, paso: number, alto: number, colores: Colores, luz: Color3)
	local n = math.max(1, math.floor(medio / paso))
	if Dibujo.cupo(10) < 6 then
		n = math.min(n, 1)
	end
	local roca = ROCAS[colores] or ROCA
	type Losa = { c: Cuerpo, k: Vector3, pos: Vector3, espera: number, inclina: Vector3, sube: number, alto: number, gira: number }
	local lista: { Losa } = {}
	local caben = 30 / ((n * 2 + 1) ^ 2 - 1) -- nunca más de unas treinta
	for i = -n, n do
		for j = -n, n do
			local d = math.max(math.abs(i), math.abs(j))
			if d == 0 or azar:NextNumber() > caben * 1.35 or (d == n and azar:NextNumber() < 0.3) then
				continue
			end
			local nombre = "LosaRota" .. azar:NextInteger(1, 3)
			local color = colores[azar:NextInteger(1, math.min(3, #colores))]
			local c = sacar(nombre, color, color:Lerp(roca.polvo, 0.35))
			if not c then
				break
			end
			local lado = paso * azar:NextNumber(0.82, 1.08)
			local k = if c.suplente then V(lado, lado * 0.28, lado) else Vector3.one * escala(nombre, lado)
			tallar(c, k)
			table.insert(lista, {
				c = c, k = k, pos = Vfx.suelo(centro + V(i + azar:NextNumber(-0.15, 0.15), 0, j + azar:NextNumber(-0.15, 0.15)) * paso), espera = (d - 1) * 0.045, sube = alto * azar:NextNumber(0.7, 1.15) * (1 - (d - 1) / (n + 1) * 0.5),
				inclina = V(j, 0, -i) / d * math.rad(azar:NextNumber(10, 26)), alto = lado * azar:NextNumber(0.06, 0.16), gira = azar:NextInteger(0, 3) * math.pi / 2 + azar:NextNumber(-0.2, 0.2),
			})
		end
	end
	if medio > 5 then -- el piso roto, encendido por debajo
		Vfx.piso("FxGrietas", centro, medio * 0.6, medio * 1.35, 1.35, luz, { entra = 0.14, brillo = 2.6, alfa = { 0, 0.05, 0.3, 1 }, alto = PISO + 0.05, giro = azar:NextNumber(0, 6) })
	end
	local t = 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		for i = #lista, 1, -1 do
			local x = lista[i]
			local s = t - x.espera
			if s > 1.35 then
				dejar(x.c, partes, cfs)
				table.remove(lista, i)
				continue
			end
			local y, k = -1.6, 0
			if s > 0 and s < 0.42 then -- brinca
				local f = s / 0.42
				y = 4 * x.sube * f * (1 - f) + x.alto * f
				k = 0.55 + 0.75 * math.sin(f * math.pi)
			elseif s >= 0.42 and s < 0.95 then -- queda chueca
				local f = (s - 0.42) / 0.12
				y = x.alto + (if f < 1 then math.sin(f * math.pi) * 0.12 else 0)
				k = 0.55
			elseif s >= 0.95 then -- se hunde
				local f = (s - 0.95) / 0.4
				y = x.alto - f * f * 1.9
				k = 0.55
			end
			llevar(x.c, CFrame.new(x.pos + V(0, y, 0)) * A(x.inclina.X * k, 0, x.inclina.Z * k) * A(0, x.gira, 0), partes, cfs)
		end
		return #lista > 0
	end)
end

-- Golpe contra el piso: destello, marcas de luz, la corona de rachas que salta, losas que brincan y escombros por todos lados.
function Pixel.impacto(pos: Vector3, tam: number, colores: Colores, piedra: Colores?)
	local roca = piedra or luzDe(colores).roca
	local pie = Vfx.suelo(pos) + V(0, PISO, 0)
	local alto = pie + V(0, tam * 0.2, 0)
	local suya = vestido[colores]
	if suya then -- el reventón, el aro y la marca de su familia
		suya.estalla(Vfx.suelo(pos), Vfx.cabe(pie, tam * 0.6, 0.24), colores[2], colores[1], 0.8) -- que se vea grande sin tapar a quien pelea
	else
		Pixel.cuadros(pie, tam, colores, 0.62)
		local e = Vfx.cabe(alto, tam * 1.05, 0.5)
		Vfx.motas("FxEstallido", CFrame.new(alto), { n = 1, color = colores[3], color2 = colores[2], tam = { e * 0.85, e * 1.4 }, vida = { 0.3 }, alfa = { 0, 0, 0.2 }, giro = { 0, 360 }, brillo = 2.6, suma = 0.9, z = 1.5 })
		Vfx.estrella(alto, e * 1.1, colores[2], 0.26)
		Vfx.halo(alto, e, colores[4], 0.32, 1)
	end
	Dibujo.destello(alto + V(0, 2, 0), colores[3], tam * 2.6, 0.35, 0.4)
	local g = Vfx.cabe(pie, tam * 2.3, 0.85) -- la corona de rachas, siempre de pie
	Vfx.motas("FxGeiser", CFrame.new(pie + V(0, g * 0.42, 0)), { n = 1, color = colores[4], color2 = colores[2], tam = { g * 0.8, g, g * 1.06 }, vida = { 0.55 }, alfa = { 0, 0, 0.1, 0.5 }, mira = PARADA, brillo = 2.4, suma = 0.9, z = if suya then -3 else 1 })
	Vfx.raya("FxCintaHaz", pie, pie + V(0, tam * 1.7, 0), tam * 0.42, colores[3], 0.22, { entra = 0.05, queda = 0.03, veces = 1.5, corre = 4, brillo = 2.4, suma = 0.9, color2 = colores[1] })
	Pixel.losas(pie, tam * 0.78, tam * 0.27, tam * 0.2, roca, colores[3])
	Pixel.cubos(pie + V(0, 0.8, 0), math.floor(tam * (if suya then 0.8 else 1.5)), colores, tam * 1.9, tam * 0.07, 0.75, { radio = tam * 0.2 })
	Pixel.cubos(pie + V(0, 0.8, 0), math.floor(tam * 0.75), roca, tam * 1.7, tam * 0.13, 1.2, { radio = tam * 0.3, material = LISO })
	Vfx.chispas(pie + ARRIBA, ARRIBA, 6 + math.floor(tam * 0.7), tam * 5.5, 66, colores[2], colores[4])
	Pixel.polvo(pie, 5 + math.floor(tam * 0.4), tam * 0.26, tam * 2.6, { (ROCAS[roca] or ROCA).polvo })
end

-- Un bloque del templo que cae del cielo envuelto en fuego y llega justo cuando termina el aviso.
local CAIDA = 0.5
function Pixel.caer(pos: Vector3, medio: number, dura: number, tono: unknown)
	local colores = Pixel.tono(tono)
	Dibujo.espera(math.max(0, dura - CAIDA), function()
		local lado = medio * 1.2
		local luz = luzDe(colores)
		local suyo = luz.cae -- un carbón con sus llamas hacia arriba, en vez del bloque
		local bloque = sacar(suyo or "BloqueTemplo", if suyo then colores[3] else Pixel.TEMPLO[2], nil, true)
		if bloque then
			tallar(bloque, Vector3.one * (if suyo then lado / 3 else escala("BloqueTemplo", lado)))
		end
		local a, b = Dibujo.ancla(LEJOS), Dibujo.ancla(LEJOS)
		capa(a, b, luzDe(colores).cinta, lado * 1.7, lado * 0.5, colores[3], colores[4], 2.2, 0.85, { largo = 26, corre = 3, cara = true })
		capa(a, b, "FxCintaEnergia", lado * 1.1, lado * 0.2, colores[2], colores[3], 2.6, 0.95, { largo = 30, corre = 4, cara = true, z = 0.3 })
		capa(a, b, "FxCintaHaz", lado * 0.5, 0.2, colores[1], colores[2], 3, 1, { largo = 24, corre = 5, cara = true, z = 0.6 })
		local halo = Vfx.motas("FxHalo", LEJOS, { cada = 16, dura = CAIDA, color = colores[3], tam = { lado * 1.8, lado * 2.3 }, vida = { 0.14 }, alfa = { 0.3, 0.8 }, pega = true, brillo = 1.6, suma = 1 })
		local fuego = Vfx.motas("FxLlamarada", LEJOS, { cada = 24, dura = CAIDA, color = colores[3], color2 = colores[1], area = Vector3.one * lado * 0.7, tam = { lado * 0.6, lado, lado * 0.8 }, vida = { 0.25, 0.5 }, vel = { 1, 6 }, abre = 180, giro = { 0, 360 }, brillo = 2.2, suma = 0.7 })
		local eje = azar:NextUnitVector()
		local t = 0
		Pixel.animar(function(dt, partes, cfs)
			t += dt
			local f = t / CAIDA
			if f >= 1 then
				if bloque then
					dejar(bloque, partes, cfs)
				end
				a:Destroy()
				b:Destroy()
				Pixel.impacto(pos, medio * 1.45, colores, if suyo then luz.roca else Pixel.TEMPLO)
				if suyo and luz.llamas then
					Vfx.brota(luz.llamas[1], CFrame.new(pos.X, 0, pos.Z) * A(0, azar:NextNumber(0, 6), 0), medio * 0.3, { entra = 0.1, queda = 0.35, calor = 0.2, ardor = colores[2], sale = "apaga", desde = V(0.4, 0.05, 0.4) })
				end
				Dibujo.sonido(if suyo then "explosion" else "golpazo", pos, if suyo then 1.5 else 1.05, 0.9)
				Dibujo.sonido("rocas", pos, 1.1, 0.7)
				Dibujo.sacudir(0.55, pos)
				return false
			end
			local y = lado / 2 + 95 * (1 - f * f)
			local lugar = CFrame.new(pos.X, y, pos.Z)
			if bloque then
				llevar(bloque, if suyo then CFrame.new(pos.X, y - lado / 2, pos.Z) * A(0, f * 5, 0) else lugar * CFrame.fromAxisAngle(eje, (1 - f) * 3.4), partes, cfs)
			end
			a.CFrame, b.CFrame = CFrame.new(pos.X, y - lado * 0.45, pos.Z), CFrame.new(pos.X, y + math.min(46, 95 * f * f + 4), pos.Z)
			for _, p in { halo, fuego } do
				table.insert(partes, p)
				table.insert(cfs, lugar)
			end
			return true
		end)
	end)
end

-- ===== Dados de piedra con símbolos que ruedan por el piso ===== : el servidor dice cuándo chocan; mientras, cada pantalla los mueve
-- sola. Se ven del ancho de lo que pega (3.5 del centro a ti: su medio lado más el tuyo). En cada cara que cae queda un cuadro encendido.
type Pisada = { p: Part, t: number, paso: number }
type Vuelo = { trozos: { Vfx.Trozo }, losas: { Pisada }, pos: Vector3, dir: Vector3, vel: number, queda: number, anda: number, cara: number, colores: Colores }
local LADO_DADO, HUELLA = 1.7, { 0.1, 0.4, 0.66, 0.84 } -- cuánto mide por cada `tam`; qué tan apagado va quedando el cuadro
local PIEDRA_NEGRA = Color3.fromRGB(134, 140, 220) -- sobre su textura café queda pizarra oscura: así se distinguen del piso claro
local vuelos: { [number]: Vuelo } = {}
local enVuelo = 0
function Pixel.proyectil(id: number, pos: Vector3, dir: Vector3, vel: number, alcance: number, tam: number, tono: unknown)
	local colores = Pixel.tono(tono)
	local L = tam * LADO_DADO
	local k = Vector3.one * escala("OrbeTemplo", L)
	local trozos: { Vfx.Trozo } = if Vfx.hay("OrbeTemplo") then Vfx.cuerpo("OrbeTemplo", colores[3], PIEDRA_NEGRA)
		else { { p = Dibujo.parte(BLOQUE, Vector3.one, CFrame.new(pos), Pixel.TEMPLO[3], LISO), tam = Vector3.one, base = Vector3.zero, luz = false } }
	Vfx.colocar(trozos, CFrame.new(pos), k)
	local tarda = (alcance + 10) / vel
	local halo = if enVuelo > 8 then nil else Vfx.motas("FxHalo", CFrame.new(pos), { cada = 9, dura = tarda, color = colores[3], tam = { L * 1.7, L * 2 }, vida = { 0.2 }, alfa = { 0.35, 0.85 }, pega = true, brillo = 1.6, suma = 1 })
	enVuelo += 1
	local rastro = Vfx.motas("FxCuadritos", CFrame.new(pos), { cada = 14, dura = tarda, color = colores[3], color2 = colores[1], area = V(L * 0.8, 0.4, L * 0.8), tam = { 1.5, 1.2, 0.3 }, vida = { 0.3, 0.55 }, vel = { 5, 14 }, abre = 40, cae = 40, giro = { 0, 360 }, brillo = 2.4, suma = 0.9 })
	local losas: { Pisada } = {}
	for i = 1, if Dibujo.tarda() > 1 / 26 then 2 else 4 do
		losas[i] = { p = Dibujo.parte(BLOQUE, V(L * 0.92, 0.1, L * 0.92), LEJOS, colores[if i % 2 == 0 then 3 else 4], NEON, 1), t = 0, paso = #HUELLA + 1 }
	end
	local v: Vuelo = { trozos = trozos, losas = losas, pos = pos, dir = dir, vel = vel, queda = alcance + 10, anda = azar:NextNumber(0, L), cara = 0, colores = colores }
	vuelos[id] = v
	local va = true
	Pixel.animar(function(dt, partes, cfs)
		if va and (vuelos[id] ~= v or v.queda <= 0) then
			va = false
			Vfx.quita(trozos)
			enVuelo -= 1
			if halo then
				Vfx.calla(halo)
			end
			Vfx.calla(rastro)
			if vuelos[id] == v then
				vuelos[id] = nil
			end
		end
		local quedan = va
		for _, x in losas do -- se apagan a saltitos, no de corrido
			if x.paso <= #HUELLA then
				x.t += dt
				quedan = true
				local paso = math.floor(x.t / 0.13) + 1
				if paso ~= x.paso then
					x.paso = paso
					x.p.Transparency = HUELLA[paso] or 1
				end
			end
		end
		if not quedan then
			for _, x in losas do
				x.p:Destroy()
			end
			return false
		end
		if va then
			v.pos += v.dir * v.vel * dt
			v.queda -= v.vel * dt
			v.anda += v.vel * dt
			local piso = CFrame.lookAlong(V(v.pos.X, PISO - 0.2, v.pos.Z), v.dir)
			local cara = v.anda // L
			if cara ~= v.cara then -- cayó otra cara
				v.cara = cara
				local x = losas[cara % #losas + 1]
				x.t, x.paso = 0, 1
				x.p.Transparency = HUELLA[1]
				table.insert(partes, x.p)
				table.insert(cfs, piso)
			end
			local f = v.anda / L % 1 * math.pi / 2 -- rueda sobre su filo: sube al pararse de esquina y cae plano
			local lugar = piso * CFrame.new(0, (math.cos(f) + math.sin(f)) * L / 2, 0)
			local cf = lugar * A(-f - cara % 4 * math.pi / 2, 0, 0)
			for _, z in trozos do
				table.insert(partes, z.p)
				table.insert(cfs, cf * CFrame.new(z.base * k))
			end
			table.insert(partes, rastro)
			table.insert(cfs, piso)
			if halo then
				table.insert(partes, halo)
				table.insert(cfs, lugar)
			end
		end
		return true
	end)
end
-- Chocó: revienta en pedacitos. Devuelve si era uno de estos.
function Pixel.terminar(id: number): boolean
	local v = vuelos[id]
	vuelos[id] = nil
	if v then
		local e = vestido[v.colores]
		if e then
			e.golpe(v.pos, 12, 0.5)
		else
			Vfx.fogonazo(v.pos, 7, v.colores[2], 0.22)
		end
		Pixel.cubos(v.pos, 10, v.colores, 24, 0.7, 0.5)
		Pixel.cubos(v.pos, 5, Pixel.TEMPLO, 20, 1.1, 0.7, { material = LISO })
	end
	return v ~= nil
end

-- ===== Rayo =====
export type Rayo = { poner: (Vector3, Vector3, number) -> (), quitar: () -> () }
-- Se le dice en cada cuadro de dónde sale, hacia dónde va y cuánto mide. Es más ancho mientras más lejos: blanco por dentro, su color
-- alrededor, y aros que lo recorren. `quema`: si pega en el piso, hasta dónde quema alrededor; ahí hierve y gira su marca.
function Pixel.rayo(ancho0: number, ancho1: number, colores: Colores, quema: number?): Rayo
	local luz = luzDe(colores)
	local que = if luz.cuadrado then "FxMarco" else "FxAro"
	local a, b = Dibujo.ancla(LEJOS), Dibujo.ancla(LEJOS)
	local capas = {
		{ v = capa(a, b, "FxCintaEnergia", 0, 0, colores[2], colores[3], 2.4, 0.95, { largo = 16, corre = 4.5, cara = true, z = 0.2 }), k = 1.5 },
		{ v = capa(a, b, "FxCintaHaz", 0, 0, colores[1], colores[1], 3.2, 1, { largo = 13, corre = 6, cara = true, z = 0.4 }), k = 0.95 },
	}
	local grande = ancho1 > 2.5
	local aros: { Tira } = {}
	if grande then
		table.insert(capas, { v = capa(a, b, luz.cinta, 0, 0, colores[3], colores[4], 1.8, 0.8, { largo = 20, corre = 3, cara = true }), k = 2.5 })
		for i = 1, 3 do
			aros[i] = tira(que, 1, colores[2], colores[2], 2.4, 0.95)
		end
	end
	local fuente = if grande then Vfx.motas("FxHalo", LEJOS, { cada = 10, dura = 20, color = colores[2], tam = { ancho0 * 4, ancho0 * 5.5 }, vida = { 0.18 }, alfa = { 0.2, 0.8 }, pega = true, brillo = 1.8, suma = 1, z = 1 }) else nil
	-- donde pega: su marca en el piso, lo que salta y la luz que alumbra alrededor
	local disco: Part?, lampara: PointLight?, marcas: { { v: Beam, a: Attachment, b: Attachment } }, saltan: { BasePart } = nil, nil, {}, {}
	if quema then
		local p = Dibujo.parte(BLOQUE, Vector3.one * 0.2, LEJOS, colores[2], NEON, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = colores[2], 26, 0, false
		l.Parent = p
		disco, lampara = p, l
		for i, c in { colores[2], colores[4] } do
			local de, al = Dibujo.ancla(CFrame.new(), p), Dibujo.ancla(CFrame.new(), p)
			marcas[i] = { a = de, b = al, v = capa(de, al, que, 1, 1, c, c, 2.4, 0.9) }
		end
		saltan = {
			Vfx.motas("FxCuadritos", LEJOS, { cada = 34, dura = 20, color = colores[3], color2 = colores[1], area = V(quema, 0.4, quema), tam = { 1.8, 1.4, 0.3 }, vida = { 0.35, 0.7 }, vel = { 14, 34 }, abre = 48, cae = 60, giro = { 0, 360 }, gira = { -240, 240 }, brillo = 2.6, suma = 0.95 }),
			Vfx.motas("FxRaya", LEJOS, { cada = 26, dura = 20, color = colores[3], color2 = colores[1], area = V(quema * 0.6, 0.4, quema * 0.6), tam = { 2.4, 1.6, 0 }, vida = { 0.2, 0.45 }, vel = { 26, 62 }, abre = 58, freno = 2, cae = 30, mira = RUMBO, estira = { -0.9 }, brillo = 3, suma = 1 }),
			arde(luz.arde, colores, LEJOS, V(quema * 1.2, 0.4, quema * 1.2), 11, 20),
		}
	end
	local desde, dir, largo, t, crece, quita, hay = Vector3.zero, V(0, 0, -1), 0, 0, 0, 0, false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if quita > 0 then
			quita += dt / 0.2
			if quita >= 2 then
				a:Destroy()
				b:Destroy()
				cortar(aros)
				if disco then
					disco:Destroy()
				end
				return false
			end
		end
		if not hay then
			return true
		end
		crece = math.min(1, crece + dt / 0.12)
		local fuerza = crece * (if quita > 0 then 2 - quita else 1)
		local mira = CFrame.lookAt(desde, desde + dir)
		local fin = desde + dir * largo
		a.CFrame, b.CFrame = mira, mira * CFrame.new(0, 0, -largo)
		-- junto a la cámara el haz se adelgaza, y visto de punta ninguna capa mide más que una parte de lo que le falta para llegar a ella
		local fino = 1
		local tope0: number = math.huge
		local tope1: number = math.huge
		local cam = workspace.CurrentCamera
		if cam then
			local ojo = cam.CFrame.Position
			local avance = (ojo - desde):Dot(dir)
			local cerca = (ojo - (desde + dir * math.clamp(avance, 0, largo))).Magnitude
			local roza = if avance > 0 and avance < largo then 0.25 else 0.5 -- le pasa por un lado: más delgado todavía
			fino = math.clamp(cerca / 9, 0.1, 1)
			tope0 = math.min(0.4 * (ojo - desde).Magnitude, roza * cerca)
			tope1 = math.min(0.4 * (ojo - fin).Magnitude, roza * cerca)
		end
		for i, x in capas do
			local tiembla = (1 + 0.09 * math.sin(t * 47 + i * 2.3)) * fuerza * fino * x.k
			x.v.Width0, x.v.Width1 = math.max(0.02, math.min(ancho0 * tiembla, tope0)), math.max(0.02, math.min(ancho1 * tiembla, tope1))
		end
		for i, x in aros do -- corren a lo largo, atravesados
			local f = (t * 1.5 + i / 3) % 1
			local m = (ancho0 + (ancho1 - ancho0) * f) * 1.15 * math.max(0.05, fuerza * fino)
			local cf = mira * CFrame.new(0, 0, -f * largo) * A(0, 0, t * 2 + i)
			x.a.CFrame, x.b.CFrame = cf * CFrame.new(0, m, 0) * A(0, 0, -math.pi / 2), cf * CFrame.new(0, -m, 0) * A(0, 0, -math.pi / 2)
			x.v.Width0, x.v.Width1 = m * 2, m * 2
		end
		if fuente then
			table.insert(partes, fuente)
			table.insert(cfs, CFrame.new(desde))
		end
		if disco and lampara then
			table.insert(partes, disco)
			table.insert(cfs, CFrame.new(fin.X, PISO + 0.1, fin.Z))
			lampara.Brightness = (2.6 + math.sin(t * 41) * 0.6) * fuerza
			for i, x in marcas do -- la mayor llega justo hasta donde quema
				local m = (quema or 1) * (if i == 1 then 1.28 else 0.95) * (1 + 0.06 * math.sin(t * 19 + i * 2)) * math.max(0.05, fuerza)
				local gira = A(0, t * (if i == 1 then 3.4 else -2.2), 0) * CFrame.new(0, i * 0.03, 0)
				x.a.CFrame, x.b.CFrame = gira * CFrame.new(0, 0, -m) * ACOSTADA, gira * CFrame.new(0, 0, m) * ACOSTADA
				x.v.Width0, x.v.Width1 = m * 2, m * 2
			end
			for _, p in saltan do
				table.insert(partes, p)
				table.insert(cfs, CFrame.new(fin.X, PISO + 0.5, fin.Z))
			end
		end
		return true
	end)
	return {
		poner = function(de: Vector3, d: Vector3, l: number)
			desde, dir, largo, hay = de, d, l, true
		end,
		quitar = function()
			if quita == 0 then
				quita = 1
				if fuente then
					Vfx.calla(fuente)
				end
				for _, p in saltan do
					Vfx.calla(p)
				end
			end
		end,
	}
end

-- ===== Pedazos de cuerpo que caen =====
export type Trozo = { partes: { BasePart }, rel: { CFrame }, cf: CFrame, v: Vector3, w: Vector3, medio: number }
-- Cada trozo es rígido (varias piezas juntas). Rebotan, ruedan, se quedan quietos y se hunden al final.
function Pixel.trozos(lista: { Trozo }, vida: number, alCaer: ((Vector3, number) -> ())?, alFinal: (() -> ())?)
	local t = 0
	local rebotes: { [Trozo]: number } = {}
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local hunde = math.max(0, t - vida)
		for _, x in lista do
			x.v -= V(0, 95 * dt, 0)
			local pos = x.cf.Position + x.v * dt
			local ang = x.w.Magnitude
			local giro = if ang > 0.01 then CFrame.fromAxisAngle(x.w / ang, ang * dt) * x.cf.Rotation else x.cf.Rotation
			local piso = Vfx.suelo(pos).Y
			if pos.Y < piso + x.medio and hunde == 0 then
				pos = V(pos.X, piso + x.medio, pos.Z)
				if x.v.Y < -14 then
					local n = (rebotes[x] or 0) + 1
					rebotes[x] = n
					local avisa = if n <= 2 then alCaer else nil
					if avisa then
						avisa(V(pos.X, piso + PISO, pos.Z), x.medio / n)
					end
					x.v = V(x.v.X * 0.6, -x.v.Y * 0.3, x.v.Z * 0.6)
					x.w *= 0.55
				else -- ya en el piso: se frena y se acuesta parejo
					x.v = V(x.v.X * math.exp(-5 * dt), 0, x.v.Z * math.exp(-5 * dt))
					x.w *= math.exp(-7 * dt)
				end
			elseif hunde > 0 then
				pos = x.cf.Position - V(0, hunde * 9 * dt * 4, 0)
			end
			x.cf = CFrame.new(pos) * giro
			for i, p in x.partes do
				table.insert(partes, p)
				table.insert(cfs, x.cf * x.rel[i])
			end
		end
		if hunde > 0.9 then
			for _, x in lista do
				for _, p in x.partes do
					p:Destroy()
				end
			end
			if alFinal then
				alFinal()
			end
			return false
		end
		return true
	end)
end

-- ===== Partículas con dibujo =====
export type Receta = {
	hoja: string, -- nombre de la imagen (ver Compartido/Imagenes)
	colores: { Color3 }, tam: { number }, vida: NumberRange, vel: NumberRange, abre: number?, cae: number?, freno: number?, luz: number?,
	ritmo: number?, transp: { number }?, giro: boolean?,
}
local function secuencia(v: { number }): NumberSequence
	local puntos = {}
	for i, x in v do
		puntos[i] = NumberSequenceKeypoint.new((i - 1) / (#v - 1), x)
	end
	return NumberSequence.new(puntos)
end
function Pixel.emisor(padre: Instance, r: Receta): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, r.hoja)
	local tonos = {}
	for i, c in r.colores do
		tonos[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #r.colores - 1), c)
	end
	e.Color = if #tonos > 1 then ColorSequence.new(tonos) else ColorSequence.new(r.colores[1])
	e.Size = if #r.tam > 1 then secuencia(r.tam) else NumberSequence.new(r.tam[1])
	e.Transparency = if r.transp then secuencia(r.transp) else NumberSequence.new(0)
	e.Lifetime, e.Speed = r.vida, r.vel
	e.SpreadAngle = Vector2.new(r.abre or 180, r.abre or 180)
	e.Acceleration = V(0, -(r.cae or 0), 0)
	e.Drag = r.freno or 0
	e.LightEmission = r.luz or 0.8
	e.LightInfluence = if (r.luz or 0.8) > 0.4 then 0 else 1
	e.Rate = r.ritmo or 0
	e.Enabled = r.ritmo ~= nil
	if r.giro then
		e.Rotation = NumberRange.new(0, 360)
	end
	e:SetAttribute("Cuadro", true)
	e.Parent = padre
	return e
end
-- Un chorro que revienta del piso (vapor de una rejilla, fuego de una grieta): la columna, sus cuadritos y su nube.
function Pixel.chorro(pos: Vector3, lado: number, alto: number, colores: Colores)
	local s = V(pos.X, PISO, pos.Z)
	Vfx.raya("FxCintaEnergia", s, s + V(0, alto, 0), lado * 1.1, colores[2], 0.4, { entra = 0.08, queda = 0.12, veces = 2, corre = 4, brillo = 1.8, suma = 0.7, color2 = colores[1] })
	Vfx.motas("FxHumo", CFrame.new(s + ARRIBA), { n = 14, color = colores[3], color2 = colores[1], area = V(lado * 0.55, 0.6, lado * 0.55), tam = { lado * 0.4, lado * 0.85, lado * 1.1 }, vida = { 0.5, 0.95 }, vel = { alto * 1.2, alto * 2.8 }, abre = 9, freno = 3, sube = 8, brillo = 1.4, suma = 0.4, alfa = { 0.05, 0.25, 1 }, giro = { 0, 360 }, gira = { -60, 60 } })
	Vfx.motas("FxRaya", CFrame.new(s + ARRIBA), { n = 14, color = colores[2], color2 = colores[1], area = V(lado * 0.7, 0.5, lado * 0.7), tam = { 2.6, 1.8, 0 }, vida = { 0.25, 0.5 }, vel = { alto * 2, alto * 4 }, abre = 7, freno = 1.5, mira = RUMBO, estira = { -1 }, brillo = 2.4, suma = 1 })
	Vfx.piso("FxOndas", s, lado * 0.4, lado * 1.2, 0.5, colores[2], { brillo = 2, alto = PISO + 0.1 })
	Pixel.cubos(s + ARRIBA, 6, luzDe(colores).roca, alto * 1.5, lado * 0.12, 0.8, { hacia = ARRIBA, abre = 0.45, material = LISO })
	Pixel.polvo(s, 6, lado * 0.4, lado * 1.8, { colores[2] })
	-- la losa queda al rojo y escupe metal encendido
	local rojo = Pixel.BRASA
	Vfx.piso("FxGrietas", s, lado * 0.35, lado * 0.8, 1.3, rojo[3], { entra = 0.06, brillo = 2.4, alto = PISO + 0.08, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
	Vfx.motas("FxCuadritos", CFrame.new(s + ARRIBA), { n = 12, color = rojo[3], color2 = rojo[1], area = V(lado * 0.6, 0.4, lado * 0.6), tam = { 1.7, 1.3, 0.3 }, vida = { 0.6, 1.1 }, vel = { alto * 1.1, alto * 2.2 }, abre = 24, cae = 60, giro = { 0, 360 }, gira = { -240, 240 }, brillo = 2.6, suma = 0.95 })
	Dibujo.sonido("soplo", pos, 0.7, 0.8)
	Dibujo.sacudir(0.25, pos)
end
-- Nube de polvo cuadriculado a ras de piso.
function Pixel.polvo(pos: Vector3, cuantas: number, tam: number, fuerza: number, color: { Color3 }?)
	local c = if color then color[math.min(2, #color)] else TIERRA
	Vfx.motas("Polvo", CFrame.new(Vfx.suelo(pos) + V(0, PISO + tam * 0.35, 0)), { n = cuantas, color = c, area = V(tam, 0.2, tam), tam = { tam * 0.7, tam * 1.4, tam * 1.7 }, vida = { 0.45, 0.95 }, vel = { fuerza * 0.4, fuerza }, abre = 80, freno = 4, sube = 3, brillo = 1, suma = 0, alfa = { 0.15, 0.4, 1 }, giro = { 0, 360 } })
end

return Pixel
