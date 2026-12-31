--!strict
-- Las mascotas en pantalla: la cría que cada quien eligió camina, vuela o flota a su lado, sube escalones con él, se adelanta a pegarle a quien su
-- dueño le acaba de pegar y regresa. Nada de esto decide el juego: cuál lleva cada quien y cuándo pega lo dice el servidor (server/Mascotas).
-- No chocan con nada ni con nadie. Se dibujan la tuya y las de quienes tienes más cerca. Cómo mueven el cuerpo está en Crias.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Firme = require(Compartido:WaitForChild("Firme"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Mascotas = require(Compartido:WaitForChild("Mascotas"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Crias = require(script.Parent:WaitForChild("Crias"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))
local Paisaje = require(script.Parent:WaitForChild("Paisaje"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Titere = require(script.Parent:WaitForChild("Titere"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))

local Suyas = {}
local yo = Players.LocalPlayer
local azar = Random.new()
local V, A = Vector3.new, CFrame.Angles
local LEJOS = 100 -- studs: más allá no se dibujan
local LADO, FRENTE = 4.9, 1.3 -- su lugar: a tu izquierda (que tu brazo no la tape) y un paso adelante, que atrás la taparía la barra de tus cosas
local SUELTA, LLEGA = 2.6, 0.5 -- a cuánto de su lugar se echa a andar, y a cuánto ya llegó
local BRINCO = 42 -- si se queda más lejos que esto (te llevaron a otro lado), aparece junto a ti
local PIES = 3 -- del centro del cuerpo de su dueño a sus pies
local ENCIMA, RODEA = 1.9, 3.4 -- a cuánto está ya encima de su dueño, y desde dónde lo rodea en vez de atravesarlo
local VOLTEA, OCIO, SUENO = 2.2, 3, 45 -- segundos sin que te muevas: voltea a verte, se entretiene sola, y luego se duerme
-- La que sale de su jefe vencido: espera a que él termine de derrumbarse (antes, su cuerpo la tapa), brota de sus restos, festeja y corre contigo
-- (si tarda más que `NACE`, aparece a tu lado). Sale junto a la línea que va de tu cámara a ti: a `TAPA` studs ya no la escondes, y no se hace a un lado más de `ORILLA`.
local DERRUMBE, SALUDA, NACE = 5.4, 1.2, 9
local TARDAN: { [string]: number } = { JefeAutomata = 7, JefeGuerra = 6.4, JefeAlba = 6.4 } -- los que dejan escombros más rato (y Alba, su espada: ahí empieza otra escena)
local TAPA, ORILLA = 4, 9

-- Con qué pega cada una: lo de su jefe, en chiquito. `revienta`: lo que estalla en su rival; `lanza`: lo que le avientan las que pegan de lejos;
-- `suena`: su golpe; `voz`: cuando se entretiene o festeja (nombre, tono y volumen).
type Sonido = { cual: string, tono: number, vol: number }
type Golpe = { revienta: string, lanza: string?, colores: Pixel.Colores, suena: Sonido, voz: Sonido }
local GOLPES: { [string]: Golpe } = {
	JefePiedra = { revienta = "EstGuardianEstalla", colores = Pixel.TURQUESA, suena = { cual = "pedrusco", tono = 1.35, vol = 0.5 }, voz = { cual = "pedrusco", tono = 1.9, vol = 0.22 } },
	JefeAlba = { revienta = "EstAlbaEstalla", colores = Pixel.ALBA, suena = { cual = "filo", tono = 1.5, vol = 0.45 }, voz = { cual = "brillitos", tono = 1.35, vol = 0.3 } },
	JefeFaraon = { revienta = "EstMaldicionEstalla", lanza = "EstMaldicionBola", colores = Pixel.VENENO, suena = { cual = "encanto", tono = 1.4, vol = 0.45 }, voz = { cual = "encanto", tono = 1.8, vol = 0.25 } },
	JefeAutomata = { revienta = "EstRayoEstalla", colores = Pixel.ORO, suena = { cual = "chasquido", tono = 1.2, vol = 0.55 }, voz = { cual = "resorte", tono = 1.5, vol = 0.35 } },
	JefeGuerra = { revienta = "EstMartilloEstalla", colores = Pixel.BRASA, suena = { cual = "choque", tono = 1.35, vol = 0.5 }, voz = { cual = "acero", tono = 1.7, vol = 0.2 } },
	JefeFenix = { revienta = "EstFuegoEstalla", lanza = "EstFuegoBola", colores = Pixel.LUMBRE, suena = { cual = "soplo", tono = 1.4, vol = 0.55 }, voz = { cual = "ave2", tono = 1.35, vol = 0.4 } },
	JefeLeviatan = { revienta = "EstHieloEstalla", lanza = "EstHieloBola", colores = Pixel.MAREA, suena = { cual = "salpica", tono = 1.25, vol = 0.55 }, voz = { cual = "burbujas", tono = 1.5, vol = 0.3 } },
	JefeDragon = { revienta = "EstJadeVAstillas", lanza = "EstJadeVLlama", colores = Pixel.DRAGON, suena = { cual = "soplo", tono = 1.15, vol = 0.55 }, voz = { cual = "dragon", tono = 2.1, vol = 0.2 } },
	JefeDios = { revienta = "EstCosmosEstalla", lanza = "EstCosmosBola", colores = Pixel.CELESTE, suena = { cual = "magia", tono = 1.4, vol = 0.45 }, voz = { cual = "brillitos", tono = 1.1, vol = 0.3 } },
}
local CUERPO_A_CUERPO: { [string]: boolean } = { embiste = true, pisa = true, estocada = true }

type Lance = { -- un golpe en camino
	pos: Vector3, radio: number, -- a quién y qué tan ancho es
	de: Vector3, borde: Vector3, -- de dónde sale y hasta dónde llega (las que pegan de cerca)
	desde: number, tarda: number, salta: boolean, lanzo: boolean, pego: boolean,
}
type Cria = {
	de: Player, cual: string, nivel: number, ficha: Mascotas.Mascota, papel: Crias.Papel, alto: number,
	modelo: Model?, t: Titere.Titere?, partes: { BasePart }, pedida: boolean, -- su cuerpo, y si ya lo mandó traer
	lejos: number, toca: boolean, puesta: boolean, -- a cuánto está de tu cámara, si se dibuja y si ya tiene lugar en el mundo
	p: Vector3, v: Vector3, mira: number, voltea: boolean, -- dónde pisa, a qué velocidad va y hacia dónde ve
	antes: Vector3, va: Vector3, rumbo: number, -- dónde estaba su dueño, a qué velocidad anda y hacia dónde va
	anda: boolean, lado: number, cabe: number, palpa: number, -- de qué lado va (1: tu izquierda), cuánto cabe ahí y cuándo vuelve a tantear los muros
	piso: number, mide: number, -- la altura de lo que pisa, y cuándo la vuelve a medir
	debe: number, velo: number,
	ocio: number, proxima: number, duerme: boolean, distrae: boolean, -- cuánto lleva sin nada que hacer
	lance: Lance?,
	nace: Vector3?, desde: number, -- dónde cayó su jefe, si va a salir de ahí, y a qué hora
}
local crias: { [Player]: Cria } = {}
local restos: { [string]: { p: Vector3, t: number } } = {} -- dónde se vio por última vez a cada jefe cercano
local vencidos: { [string]: boolean } = {} -- a cuáles ya les habías ganado hace un momento

-- ===== Su cuerpo =====
-- Desde el nivel 3 va soltando cuadritos de su color; en el 5, más y dorados.
local function chispitas(c: Cria, base: BasePart)
	if c.nivel < 3 then
		return
	end
	local colores = GOLPES[c.cual].colores
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, "FxCuadritos")
	e.Color = if c.nivel >= Mascotas.Maximo then ColorSequence.new(Pixel.DIVINO[1], colores[2]) else ColorSequence.new(colores[1], colores[3])
	e.LightEmission, e.LightInfluence, e.Brightness = 0.8, 0, 1.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.3), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.7, 1.2), NumberRange.new(0.6, 1.8), 3 + (c.nivel - 3) * 2.5
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = V(0, 2, 0)
	e.Parent = base
end
local function traer(c: Cria)
	c.pedida = true
	local kit = Paisaje.recibir(c.ficha.modelo)
	if not kit or crias[c.de] ~= c then -- esta copia del juego no lo trae, o ya cambió de mascota
		return
	end
	local m, t, partes = Crias.armar(kit, c.ficha.alto, Mascotas.crece(c.nivel), c.papel.andar)
	t.reloj = azar:NextNumber(0, 4) -- que no respiren al mismo tiempo
	c.proxima = t.reloj + azar:NextNumber(4, 9)
	local base = m:FindFirstChild("UpperTorso")
	if base and base:IsA("BasePart") then
		chispitas(c, base)
	end
	c.modelo, c.t, c.partes = m, t, partes
	local como = GOLPES[c.cual]
	Vfx.pide({ dibujos = if como.lanza then { como.revienta, como.lanza } else { como.revienta } })
end
local function centro(c: Cria): Vector3
	return c.p + V(0, c.ficha.sube + c.alto * 0.5, 0)
end
local function suena(s: Sonido, donde: Vector3, mia: boolean)
	Dibujo.sonidoGolpe(s.cual, donde, s.tono, s.vol * (if mia then 1 else 0.4))
end
-- Aparece o se va: una estrella y cuatro cuadritos de su color.
local function nubecita(c: Cria)
	if c.lejos < 60 then
		local colores = GOLPES[c.cual].colores
		Pixel.destello(centro(c), 2.6, colores, 0.2)
		Pixel.cubos(centro(c), 4, colores, 12, 0.32, 0.5, nil)
	end
end
local function quitar(c: Cria)
	if c.modelo then
		if c.modelo.Parent then
			nubecita(c)
		end
		c.modelo:Destroy()
	end
	c.modelo, c.t = nil, nil
	table.clear(c.partes)
end

-- ===== Seguirte =====
local function vivo(j: Player): BasePart?
	local cuerpo = j.Character
	local r, h = cuerpo and cuerpo:FindFirstChild("HumanoidRootPart"), cuerpo and cuerpo:FindFirstChildOfClass("Humanoid")
	return if r and r:IsA("BasePart") and h and h.Health > 0 then r else nil
end
local rayos = RaycastParams.new()
rayos.FilterType = Enum.RaycastFilterType.Include
rayos.RespectCanCollide = true
local listos = false
local function alistar()
	local mapa, lomas = workspace:FindFirstChild("Mapa"), workspace:FindFirstChild("Lomas")
	if not listos and mapa and lomas then
		rayos.FilterDescendantsInstances = { mapa, lomas }
		listos = true
	end
end
-- Lo que hay debajo: escalones, puentes, lomas. `pies`: a qué altura anda su dueño, que por ahí la busca.
local function piso(p: Vector3, pies: number): number
	local choque = workspace:Raycast(V(p.X, pies + 4, p.Z), V(0, -16, 0), rayos)
	return math.max(if choque then choque.Position.Y else pies, Relieve.tapa(p.X, p.Z))
end
-- Adónde voltea la que está ociosa: a la cámara de su dueño (de los demás no se sabe dónde está: unos pasos detrás de él).
local function teVe(c: Cria, dueno: Vector3, mirada: Vector3): Vector3
	local camara = workspace.CurrentCamera
	local ojo = if c.de == yo and camara then camara.CFrame.Position else dueno - mirada * 13
	local va = V(ojo.X - c.p.X, 0, ojo.Z - c.p.Z)
	return if va.Magnitude > 3 then ojo else dueno - mirada * 13
end
local function rumboDe(v: Vector3): number
	return math.atan2(-v.X, -v.Z)
end
local function girar(de: number, a: number, f: number): number
	return de + ((a - de + math.pi) % (math.pi * 2) - math.pi) * f
end
-- Si de ese lado hay un muro se pasa al otro; en un pasillo, a tu espalda.
local function tantear(c: Cria, r: BasePart)
	local marco = A(0, c.rumbo, 0)
	for _, lado in { c.lado, -c.lado } do
		if not workspace:Raycast(r.Position, marco * V(-lado * (LADO + 1.2), 0, -FRENTE), rayos) then
			c.lado, c.cabe = lado, 1
			return
		end
	end
	c.cabe = 0.25
end
-- Su lugar junto a su dueño, a ras del piso.
local function lugar(c: Cria, dueno: Vector3): Vector3
	return V(dueno.X, 0, dueno.Z) + A(0, c.rumbo, 0) * V(-LADO * c.lado * c.cabe, 0, (1 - c.cabe) * 5 - FRENTE)
end
-- Dónde brota: en medio de los restos de su jefe o, si tu cuerpo los tapa, a un lado.
local function cuna(resto: Vector3, dueno: Vector3): Vector3
	local camara = workspace.CurrentCamera
	local ojo = if camara then camara.CFrame.Position else dueno
	local va, tuyo = V(resto.X - ojo.X, 0, resto.Z - ojo.Z), V(dueno.X - ojo.X, 0, dueno.Z - ojo.Z)
	if va.Magnitude < 6 then
		return resto
	end
	local u = va.Unit
	local izquierda, hondo = V(u.Z, 0, -u.X), u:Dot(tuyo)
	if hondo < 4 or hondo > va.Magnitude then -- tú no estás en medio
		return resto
	end
	local k, tu = va.Magnitude / hondo, izquierda:Dot(tuyo)
	local a, b = k * (tu + TAPA), k * (tu - TAPA) -- lo que hay que hacerse a la izquierda, o a la derecha
	return if a <= 0 or b >= 0 then resto else resto + izquierda * math.clamp(if a <= -b then a else b, -ORILLA, ORILLA)
end
local function colocar(c: Cria, r: BasePart)
	local dueno = r.Position
	c.rumbo = rumboDe(r.CFrame.LookVector)
	tantear(c, r)
	local p = if c.nace then cuna(c.nace, dueno) else lugar(c, dueno)
	c.piso = piso(p, dueno.Y - PIES)
	c.p, c.v, c.va, c.antes = V(p.X, c.piso, p.Z), Vector3.zero, Vector3.zero, dueno
	c.mira, c.anda, c.lance, c.puesta = c.rumbo, false, nil, true
	c.ocio, c.duerme = 0, false
	local t = c.t
	if t then
		t.antes = nil
		t.accion = nil
	end
	nubecita(c)
	if c.nace and t then -- que se note
		c.mira = rumboDe(dueno - p)
		Titere.hacer(t, c.papel.feliz, nil, 0.05)
		Pixel.destello(centro(c), 5, GOLPES[c.cual].colores, 0.3)
		Pixel.cubos(centro(c), 8, GOLPES[c.cual].colores, 20, 0.42, 0.8, nil)
		Vfx.pilar(c.p, 1.5, 18, c.ficha.color, Color3.new(1, 1, 1), 1.1)
		suena(GOLPES[c.cual].voz, centro(c), c.de == yo)
	end
end
local function seguir(c: Cria, r: BasePart, dt: number)
	local dueno = r.Position
	local anduvo = V(dueno.X - c.antes.X, 0, dueno.Z - c.antes.Z) / math.max(dt, 1 / 240)
	c.antes = dueno
	c.va = c.va:Lerp(if anduvo.Magnitude > 90 then anduvo.Unit * 90 else anduvo, 1 - math.exp(-9 * dt))
	local suya = c.va.Magnitude
	if suya > 3 then
		c.rumbo = girar(c.rumbo, rumboDe(r.CFrame.LookVector), 1 - math.exp(-5 * dt))
	end
	local falta = lugar(c, dueno) - V(c.p.X, 0, c.p.Z)
	local d = falta.Magnitude
	if c.anda then
		c.anda = d > LLEGA or suya > 3
	else
		c.anda = d > SUELTA or suya > 3 and d > 1.2
	end
	local quiere = Vector3.zero
	if c.anda then -- lo que falta, más algo de lo que corre su dueño: así va a su lado y no arrastrándose atrás
		quiere = falta * 3.4 + c.va * 0.85
		local tope = if c.nace then 26 else math.max(24, suya * 1.35) + math.max(0, d - 9) * 2
		if quiere.Magnitude > tope then
			quiere = quiere.Unit * tope
		end
	end
	-- a su dueño no lo atraviesa: le da la vuelta
	local aparte = V(c.p.X - dueno.X, 0, c.p.Z - dueno.Z)
	local cerca = aparte.Magnitude
	local fuera = if cerca > 0.05 then aparte / cerca else A(0, c.rumbo, 0) * V(-c.lado, 0, 0)
	local entra = (quiere - c.va):Dot(fuera)
	if cerca < RODEA and entra < 0 then
		local f = math.clamp((RODEA - cerca) / (RODEA - ENCIMA), 0, 1)
		local lado = V(-fuera.Z, 0, fuera.X)
		quiere -= (fuera + lado * (if falta:Dot(lado) >= 0 then 1 else -1)) * entra * f
	end
	c.v = c.v:Lerp(quiere, 1 - math.exp(-11 * dt))
	local p = V(c.p.X, 0, c.p.Z) + c.v * dt
	aparte = p - V(dueno.X, 0, dueno.Z)
	cerca = aparte.Magnitude
	if cerca < ENCIMA then
		p += (if cerca > 0.05 then aparte / cerca else fuera) * (ENCIMA - cerca) * math.min(1, 20 * dt)
	end
	c.p = V(p.X, c.p.Y, p.Z)
	-- hacia donde camina; recién parada, hacia donde ve su dueño; y si nadie tiene prisa, voltea a verte: la tuya, hacia tu cámara
	if c.v.Magnitude > 2 then
		c.mira = girar(c.mira, rumboDe(c.v), 1 - math.exp(-10 * dt))
		c.voltea = false
	else
		local mirada = r.CFrame.LookVector
		local ve = rumboDe(if c.ocio > VOLTEA then teVe(c, dueno, mirada) - c.p else mirada)
		local torcida = math.abs(girar(0, ve - c.mira, 1))
		c.voltea = if c.voltea then torcida > 0.1 else torcida > 0.7
		if c.voltea then
			c.mira = girar(c.mira, ve, 1 - math.exp(-6 * dt))
		end
	end
end

-- ===== Pegar =====
local function revienta(c: Cria, g: Lance)
	local como, mia = GOLPES[c.cual], c.de == yo
	local tam = math.clamp(5 + g.radio * 0.6, 5.5, 9) * (if mia then 1 else 0.75)
	if Vfx.llego(como.revienta) then
		Vfx.dibujo(como.revienta, g.pos, tam, 0.42, { z = g.radio + 1, cabe = 0.3, giro = azar:NextInteger(0, 1) * 90, espejo = azar:NextNumber() < 0.5, brillo = 1.1 })
	else
		Pixel.destello(g.pos, 3.4, como.colores, 0.2)
	end
	Pixel.cubos(g.pos, if mia then 4 else 2, como.colores, 17, 0.38, 0.5, nil)
	if c.ficha.ataque == "pisa" then
		Pixel.polvo(c.p, 3, 1.4, 8, nil)
	end
	suena(como.suena, g.pos, mia)
end
-- Lo que avienta: sale de su hocico o de sus manos y llega justo cuando pega.
local function lanzar(c: Cria, g: Lance, vuelo: number)
	local como = GOLPES[c.cual]
	local de = c.p + V(0, c.ficha.sube + c.alto * 0.72, 0) + A(0, c.mira, 0) * V(0, 0, -c.alto * 0.45)
	local va, desde, mide = g.pos - de, os.clock(), c.alto * 1.05
	if not como.lanza or va.Magnitude < 1 then
		return
	end
	Vfx.dibujo(como.lanza, de, mide, vuelo, {
		z = 0.8, cabe = 0.22, brillo = 1.15, veces = 16,
		lleva = function()
			local f = math.clamp((os.clock() - desde) / vuelo, 0, 1)
			return de + va * f + V(0, math.sin(f * math.pi) * 1.2, 0), mide, va.Unit
		end,
	})
end
local function pelear(c: Cria, g: Lance, dt: number)
	local va = os.clock() - g.desde
	local hacia = V(g.pos.X - c.p.X, 0, g.pos.Z - c.p.Z)
	if hacia.Magnitude > 0.5 then
		c.mira = girar(c.mira, rumboDe(hacia), 1 - math.exp(-20 * dt))
	end
	if g.salta then
		local f = math.clamp((va - 0.05) / (g.tarda - 0.05), 0, 1) ^ 1.6
		local p = g.de:Lerp(g.borde, f)
		c.v = V(p.X - c.p.X, 0, p.Z - c.p.Z) / math.max(dt, 1 / 240)
		c.p = V(p.X, c.p.Y, p.Z)
	else
		c.v = c.v:Lerp(Vector3.zero, 1 - math.exp(-14 * dt))
		c.p += c.v * dt
		local vuelo = g.tarda * 0.42
		if not g.lanzo and va >= g.tarda - vuelo then
			g.lanzo = true
			lanzar(c, g, vuelo)
		end
	end
	if not g.pego and va >= g.tarda then
		g.pego = true
		revienta(c, g)
	end
	if va > g.tarda + (if g.salta then 0.2 else 0.45) then
		c.lance, c.anda = nil, true
		c.v = Vector3.zero
	end
end
-- El servidor avisa que la mascota de `quien` se lanza: su golpe llega en `tarda` segundos.
export type Aviso = { quien: number, pos: Vector3, radio: number, tarda: number }
function Suyas.ataca(d: Aviso)
	for j, c in crias do
		local t = c.t
		if j.UserId ~= d.quien or not t or not c.puesta then
			continue
		end
		local salta = CUERPO_A_CUERPO[c.ficha.ataque] == true
		local va = V(d.pos.X - c.p.X, 0, d.pos.Z - c.p.Z)
		local lejos = va.Magnitude
		local borde = if lejos > 0.5 then c.p + va / lejos * math.max(0, lejos - d.radio - c.alto * 0.35) else c.p
		c.lance = { pos = d.pos, radio = d.radio, de = c.p, borde = borde, desde = os.clock(), tarda = math.max(0.1, d.tarda), salta = salta, lanzo = false, pego = false }
		c.ocio, c.duerme, c.distrae = 0, false, false
		-- las que avientan algo pegan con el gesto cuando sale, no cuando llega
		Titere.hacer(t, c.papel.ataca, if salta then d.tarda else d.tarda * 0.58, 0.08)
		if salta and lejos > 9 then
			Pixel.polvo(c.p, 2, 1.1, 7, nil)
		end
	end
end
-- Festeja contigo: subiste de nivel, venciste a un jefe, creció.
function Suyas.festeja(j: Player)
	local c = crias[j]
	local t = if c then c.t else nil
	if c and t and c.puesta and not c.lance then
		c.ocio, c.duerme, c.distrae = 0, false, true
		Titere.hacer(t, c.papel.feliz, nil, 0.12)
		if j == yo then
			suena(GOLPES[c.cual].voz, centro(c), true)
		end
	end
end

-- ===== Cuando no pasa nada =====
local function entretener(c: Cria, t: Titere.Titere, dt: number)
	if c.va.Magnitude > 2 or c.lance then
		c.ocio = 0
		if (c.duerme or c.distrae and c.v.Magnitude > 4) and not c.lance then
			Titere.soltar(t, 0.2)
		end
		c.duerme, c.distrae = false, c.distrae and t.accion ~= nil and c.v.Magnitude <= 4
		return
	end
	c.ocio += dt
	if c.duerme or t.accion then
		return
	elseif c.ocio > SUENO then
		c.duerme = true
		Titere.hacer(t, c.papel.duerme, nil, 0.7)
	elseif c.ocio > OCIO and t.reloj > c.proxima then
		c.proxima = t.reloj + azar:NextNumber(7, 14)
		c.distrae = true
		Titere.hacer(t, c.papel.curiosea[azar:NextInteger(1, #c.papel.curiosea)], nil, 0.15)
		if c.de == yo and azar:NextNumber() < 0.5 then
			suena(GOLPES[c.cual].voz, centro(c), true)
		end
	end
end

-- ===== Cuadro por cuadro =====
local function vivir(c: Cria, dt: number, ojo: CFrame, partes: { BasePart }, cfs: { CFrame })
	local r = vivo(c.de)
	if c.nace and not c.puesta and os.clock() > c.desde and Cine.dirigiendo() then
		c.desde = os.clock() + 0.3 -- estás viendo otra escena (al vencer a Alba sacas su espada): espera a que termine
	end
	local brota = c.nace ~= nil and os.clock() < c.desde -- su jefe apenas se está derrumbando
	if not c.toca or not r or brota then
		if brota and not c.pedida then
			task.spawn(traer, c)
		end
		if c.puesta and c.modelo then
			if c.modelo.Parent and not r then
				nubecita(c)
			end
			c.modelo.Parent = nil
		end
		c.puesta = false
		return
	elseif not c.pedida then
		task.spawn(traer, c)
	end
	local t, m = c.t, c.modelo
	if not t or not m then
		return
	end
	c.debe += dt
	local lejos = c.lejos
	if c.puesta and c.de ~= yo and c.debe < (if lejos > 16 and (c.p - ojo.Position):Dot(ojo.LookVector) < 0 then 0.2 elseif lejos > 55 then 0.06 elseif lejos > 30 then 0.03 else 0) then
		return -- de lejos, o a tu espalda, se mueve menos veces
	end
	local paso = math.min(c.debe, 0.1)
	c.debe = 0
	local dueno = r.Position
	local pies = dueno.Y - PIES
	local falta = if c.puesta then (V(dueno.X, 0, dueno.Z) - V(c.p.X, 0, c.p.Z)).Magnitude else 1e6
	if c.nace and (os.clock() - c.desde > NACE or falta < 7) then
		c.nace = nil
		if c.puesta then
			Suyas.festeja(c.de)
		end
	end
	if c.nace and not c.puesta and (V(dueno.X, 0, dueno.Z) - c.nace).Magnitude > BRINCO then
		c.nace = nil -- ya te fuiste de ahí: aparece a tu lado
	end
	if not c.puesta or falta > BRINCO and not c.lance and not c.nace or math.abs(pies - c.p.Y) > 26 then
		colocar(c, r)
	end
	local g = c.lance
	if g then
		c.antes = dueno
		pelear(c, g, paso)
	elseif c.nace and os.clock() < c.desde + SALUDA then
		c.antes, c.v = dueno, Vector3.zero
	else
		seguir(c, r, paso)
	end
	c.palpa -= paso
	if c.palpa <= 0 then
		c.palpa = 0.25
		tantear(c, r)
	end
	c.mide -= paso
	if c.mide <= 0 then
		local va, suyos = c.v.Magnitude, if g then math.max(pies, g.pos.Y - 3) else pies
		c.mide = if va > 1 then 0.08 else 0.4
		c.piso = piso(c.p, suyos)
		if va > 4 then -- el escalón que sigue: empieza a subirlo antes de topar con él
			c.piso = math.max(c.piso, piso(c.p + c.v * math.min(0.14, 3 / va), suyos))
		end
	end
	c.p = V(c.p.X, c.p.Y + (c.piso - c.p.Y) * (1 - math.exp(-16 * paso)), c.p.Z)
	entretener(c, t, paso)
	-- la cabeza: a su rival, o a ti cuando estás parado
	t.mira = if g then g.pos elseif c.duerme or c.ocio < 1 then nil elseif c.ocio > VOLTEA + 0.5 then teVe(c, dueno, r.CFrame.LookVector) else dueno + V(0, 1.5, 0)
	if m.Parent ~= Dibujo.carpeta then
		m.Parent = Dibujo.carpeta
	end
	if lejos < 22 or c.velo > 0 then
		local meta = Dibujo.pegado(ojo.Position, centro(c), c.alto * 0.4, c.alto / 2, 6)
		if c.velo ~= meta then
			c.velo = Dibujo.quitar(c.partes, c.velo, meta, paso)
		end
	end
	Titere.paso(t, CFrame.new(c.p + V(0, c.ficha.sube, 0)) * A(0, c.mira, 0), c.v.Magnitude, paso, partes, cfs)
end

-- Cuáles se dibujan: la tuya siempre; de las demás, las más cercanas que aguante tu aparato.
local turno = 0
local function escoger(ojo: Vector3)
	local lista: { Cria } = {}
	for j, c in crias do
		local r = vivo(j)
		c.lejos = if r then (r.Position - ojo).Magnitude else 1e6
		if j == yo then
			c.toca = true
		else
			table.insert(lista, c)
		end
	end
	table.sort(lista, function(a: Cria, b: Cria): boolean
		return a.lejos < b.lejos
	end)
	local tarda = Dibujo.tarda()
	local caben = if tarda > 1 / 24 then 2 elseif tarda > 1 / 40 then 4 else 7
	for i, c in lista do
		c.toca = i <= caben and c.lejos < LEJOS
	end
end
-- Dónde anda el jefe con el que peleas: si cae y su cría se va contigo, sale de ahí.
local function husmear(ojo: Vector3)
	local enemigos = workspace:FindFirstChild("Enemigos")
	for _, x in if enemigos then enemigos:GetChildren() else {} do
		if x:IsA("BasePart") and Mascotas.Todas[x.Name] and (x.Position - ojo).Magnitude < 170 then
			restos[x.Name] = { p = x.Position, t = os.clock() }
			vencidos[x.Name] = ((yo:GetAttribute("Vencido" .. x.Name) :: number?) or 0) > 0
		end
	end
end
local function mover(dt: number)
	local cam = workspace.CurrentCamera
	if not cam or cam.CFrame.X ~= cam.CFrame.X then
		return
	end
	turno -= dt
	if turno <= 0 then
		turno = 0.4
		alistar()
		husmear(cam.CFrame.Position)
		escoger(cam.CFrame.Position)
	end
	if not next(crias) then
		return
	end
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	for _, c in crias do
		local n = #partes
		if not Firme.hacer(vivir, c, dt, cam.CFrame, partes, cfs) then
			Firme.recortar(n, partes, cfs)
		end
	end
	if #partes > 0 then
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- ===== Quién lleva cuál =====
local function poner(j: Player)
	local cual, nivel = Mascotas.leer(j:GetAttribute("Mascota"))
	local antes = crias[j]
	if antes and antes.cual == cual and antes.nivel == nivel then
		return
	end
	local crecio = antes ~= nil and antes.cual == cual and nivel > antes.nivel
	if antes then
		quitar(antes)
		crias[j] = nil
	end
	if not cual or j.Parent ~= Players then
		return
	end
	local ficha = Mascotas.Todas[cual]
	local cayo = restos[cual]
	local nueva = j == yo and nivel == 1 and not vencidos[cual] and cayo ~= nil and os.clock() - cayo.t < 6
	local c: Cria = {
		de = j, cual = cual, nivel = nivel, ficha = ficha, papel = Crias.papel(ficha.modo, ficha.ataque), alto = ficha.alto * Mascotas.crece(nivel),
		modelo = nil, t = nil, partes = {}, pedida = false, lejos = if antes then antes.lejos else 0, toca = j == yo, puesta = false,
		p = Vector3.zero, v = Vector3.zero, mira = 0, voltea = false, antes = Vector3.zero, va = Vector3.zero, rumbo = 0,
		anda = false, lado = 1, cabe = 1, palpa = 0, piso = 0, mide = 0, debe = 0, velo = 0, ocio = 0, proxima = 0, duerme = false, distrae = false, lance = nil,
		nace = if nueva then V(cayo.p.X, 0, cayo.p.Z) else nil, desde = os.clock() + (TARDAN[cual] or DERRUMBE),
	}
	crias[j] = c
	turno = 0
	if crecio then
		task.delay(0.6, Suyas.festeja, j)
	end
end
local function llega(j: Player)
	poner(j)
	j.AttributeChanged:Connect(function(que: string)
		if que == "Mascota" then
			poner(j)
		elseif que == "Nivel" or que == "Victorias" or string.sub(que, 1, 7) == "Vencido" then
			Suyas.festeja(j)
		end
	end)
end

function Suyas.iniciar()
	Players.PlayerAdded:Connect(llega)
	for _, j in Players:GetPlayers() do
		task.spawn(llega, j)
	end
	Players.PlayerRemoving:Connect(function(j: Player)
		local c = crias[j]
		if c then
			quitar(c)
			crias[j] = nil
		end
	end)
	RunService.PreRender:Connect(Gasto.de("mascotas", mover))
end

return Suyas
