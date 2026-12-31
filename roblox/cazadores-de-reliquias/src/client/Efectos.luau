--!strict
-- Puerta de entrada a los efectos: junta los ataques, los números de daño, los avisos de estado,
-- las subidas de nivel, los sonidos de meme y la música.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Ataques = require(script.Parent:WaitForChild("Ataques"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Estampas = require(script.Parent:WaitForChild("Estampas"))
local Poderes = require(script.Parent:WaitForChild("Poderes"))
local Musica = require(script.Parent:WaitForChild("Musica"))
local Letra = require(script.Parent:WaitForChild("Letra"))
local Modelos = require(script.Parent:WaitForChild("Modelos"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))

local azar, parte, animar, desvanecer = Dibujo.azar, Dibujo.parte, Dibujo.animar, Dibujo.desvanecer
local particulas, sonido, sacudir = Dibujo.particulas, Dibujo.sonido, Dibujo.sacudir
local BLANCO = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local ARRIBA = Vector3.new(0, 1, 0)
local BOLA = Enum.PartType.Ball
local yo = Players.LocalPlayer

local Efectos = {}
Efectos.sonido, Efectos.sacudir, Efectos.particulas = sonido, Dibujo.sacudir, particulas
Efectos.sonidoGolpe = Dibujo.sonidoGolpe
Efectos.aviso, Efectos.avisoLinea, Efectos.explosion = Ataques.aviso, Ataques.avisoLinea, Ataques.explosion
Efectos.habilidad, Efectos.proyectil, Efectos.terminar, Efectos.remate = Ataques.habilidad, Ataques.proyectil, Ataques.terminar, Ataques.remate

-- El sonido que eliges para cuando vences a alguien. Sin `donde` suena sólo para ti (para probarlo en el menú).
function Efectos.meme(id: string, donde: Vector3?)
	if donde and yo:GetAttribute("AjusteOirMemes") == false then
		return
	end
	local m = Config.meme(id) or Config.Memes[azar:NextInteger(1, #Config.Memes)]
	Dibujo.sonar(m.sonido, 0.8, m.tono, 7, donde)
end

-- ===== Piezas de estas escenas =====
local V = Vector3.new
local ORO, ORO_CLARO = Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 240, 170)
-- Dibujo tendido a la altura que sea (los pies de alguien que puede estar en una plataforma).
local function tendido(que: string, pies: Vector3, r0: number, r1: number, t: number, color: Color3, op: Vfx.Piso?)
	Vfx.lamina(que, CFrame.new(pies), r0, r1, t, color, op)
end
-- Columna de luz desde los pies.
local function columna(pies: Vector3, ancho: number, alto: number, color: Color3, color2: Color3, t: number)
	Vfx.raya("FxCintaEnergia", pies, pies + ARRIBA * alto, ancho * 2, color, t, { entra = 0.1, veces = 2, corre = 2.4, brillo = 1.3, suma = 0.7, color2 = color2, queda = 0.12 })
	Vfx.raya("FxCintaEnergia", pies, pies + ARRIBA * alto, ancho * 0.6, color2, t * 0.8, { entra = 0.08, veces = 1.5, corre = 3.4, brillo = 1.7, queda = 0.1 })
end
-- Luces que suben despacio alrededor.
local function subenLuces(que: string, pies: Vector3, radio: number, n: number, t: number, color: Color3, color2: Color3)
	Vfx.motas(que, CFrame.new(pies + ARRIBA), { n = n, color = color, color2 = color2, area = V(radio * 2, 1, radio * 2), tam = { 0, 1.3, 1.1, 0 }, vida = { t * 0.6, t }, vel = { 4, 11 }, abre = 12, freno = 0.8, giro = { 0, 360 }, gira = { -90, 90 }, brillo = 2.6, suma = 1 })
end
-- Color claro de una familia (el segundo de algunas es casi negro).
local function claro(familia: string, rework: number?): Color3
	local c1, c2 = Habilidades.colores(familia, rework)
	return if c2.R + c2.G + c2.B < 1.2 then c1:Lerp(BLANCO, 0.6) else c2
end

-- ===== Números de daño =====
-- `abierto`: el jefe tenía la guardia abierta y el golpe entró más fuerte. `fuerte`: era el cuarto golpe seguido.
-- El número del daño, en letra de pixeles (`em` = lo que mide cada una): sale en blanco y más grande, y al instante se queda en su color. La
-- flecha dice si ese golpe entró más fuerte (arriba) o más flojo por quién le gana a quién: verde si te conviene, roja si no.
-- `aparte`: lo que sigue ardiendo sale abajo y a un lado del golpe; en el mismo renglón, un «36» y un «5» se leían «365».
local function numero(pos: Vector3, texto: string, em: number, color: Color3, ventaja: number, aMi: boolean, palido: number?, aparte: boolean?)
	local corre = if aparte then Vector3.zero else Vector3.new(azar:NextNumber(-1.5, 1.5), 0, azar:NextNumber(-1.5, 1.5))
	local ancla = parte(BOLA, Vector3.one, CFrame.new(pos + corre), BLANCO, NEON, 1)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(em * (#texto + 4), em * 2)
	b.AlwaysOnTop = true
	b.Parent = ancla
	local t = Piezas.arcade(b, texto, em * 1.5, UDim2.fromScale(1, 1), UDim2.new())
	local orilla = Piezas.contorno(t, em / 8)
	t.TextTransparency, orilla.Transparency = palido or 0, palido or 0
	task.delay(0.07, function()
		t.TextColor3 = color
		Letra.fija(t, em * 1.75)
	end)
	local desde = if aparte then Vector3.new(2.6, -3.4, 0) else Vector3.zero
	b.StudsOffset = desde
	animar(b, 0.75, { StudsOffset = desde + Vector3.new(0, if aparte then 1.6 else 4, 0) })
	animar(t, 0.75, { TextTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	animar(orilla, 0.75, { Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	if ventaja ~= 1 then
		local sitio = Piezas.marco(b, UDim2.fromOffset(em, em), UDim2.new(0.5, em * (#texto / 2 + 0.15), 0.5, -em / 2))
		local q = Piezas.flecha(sitio, if (ventaja > 1) ~= aMi then Piezas.GANA else Piezas.PIERDE)
		q.Rotation = if ventaja > 1 then 180 else 0
		if q:IsA("ImageLabel") then
			animar(q, 0.75, { ImageTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		end
	end
	Debris:AddItem(ancla, 0.8)
end
export type Dano = {
	pos: Vector3, -- arriba de quien lo recibe
	cantidad: number, ventaja: number, familia: string?,
	abierto: boolean?, fuerte: boolean?, -- con la guardia abierta; el cuarto golpe del combo
	radio: number?, -- lo que mide de ancho quien lo recibe
	brasa: boolean?, -- no fue un golpe: sigue ardiendo
	rework: number?, -- el del ataque que lo dio
	mascota: boolean?, -- lo dio una mascota
}
-- `ajeno`: ni lo diste tú ni te lo dieron. El número sale chiquito y pálido, y sin más: los tuyos son los que cuentan.
function Efectos.dano(d: Dano, aMi: boolean, ajeno: boolean?)
	local pos, cantidad, ventaja, abierto, fuerte = d.pos, d.cantidad, d.ventaja, d.abierto, d.fuerte
	if d.mascota then -- chiquito y turquesa: los que cuentan son los tuyos
		numero(pos, tostring(math.floor(cantidad)), if ajeno then 8 else 12, Color3.fromRGB(150, 240, 222), 1, false, if ajeno then 0.5 else 0.1)
		return
	end
	local grande = ventaja > 1 or cantidad >= 40 or abierto == true or fuerte == true
	local f = if d.familia then Habilidades.Familias[d.familia] else nil
	local suyo, suyo2 = BLANCO, BLANCO -- los colores del ataque
	if d.familia and f then
		suyo = Habilidades.colores(d.familia, d.rework)
		suyo2 = claro(d.familia, d.rework)
	end
	local color = if aMi then Color3.fromRGB(255, 84, 72) elseif abierto then Color3.fromRGB(255, 214, 74) elseif f then suyo:Lerp(BLANCO, 0.3) else BLANCO
	if d.brasa then
		numero(pos, tostring(math.floor(cantidad)), if ajeno then 8 else 12, color, 1, aMi, if ajeno then 0.5 else 0.1, true)
	elseif ajeno then
		numero(pos, tostring(math.floor(cantidad)), 9, color, 1, aMi, 0.35)
	else
		numero(pos, tostring(math.floor(cantidad)) .. (if abierto then "!" else ""), if grande then 24 else 16, color, ventaja, aMi)
	end
	if not f or cantidad < 5 then
		return
	end
	local donde = pos - ARRIBA * 2
	-- el reventón de su familia sobre el cuerpo: más grande si el golpe es bueno o si el rival es un gigante
	local radio, revento = d.radio or 2, false
	if d.familia and not d.brasa then
		-- sobre ti, chico: que te sigas viendo. Los de otros, un poco más chicos que los tuyos
		local mide = (if fuerte then 14 elseif grande then 11 else 8.5) * (if aMi then 0.65 else math.clamp(radio / 2.6, 1, 1.5) * (if ajeno then 0.75 else 1))
		revento = Estampas.conecta(d.familia, pos - ARRIBA * (radio * 0.65 + 2), mide, if fuerte then 0.52 else 0.4, radio + 1, d.rework ~= nil and d.rework >= Habilidades.CAMBIA)
	end
	if fuerte then -- estalla: reventón de púas, estrella y chispas por todos lados
		if not revento then
			Vfx.motas("FxEstallido", CFrame.new(donde), { n = 1, color = suyo, tam = { 6, 12 }, vida = { 0.26 }, alfa = { 0, 0, 0.3 }, giro = { 0, 360 }, brillo = 2.6, suma = 0.95, z = 1.5 })
		end
		Vfx.estrella(donde, 8, BLANCO, 0.2)
		Vfx.chispas(donde, ARRIBA, 10, 54, 180, suyo2, suyo)
		Dibujo.sonidoGolpe("golpazo", pos, 1.45, 0.8)
		return
	end
	-- la chispa del golpe: unas chispas y, si no hubo reventón, un corte de luz cruzado
	if not revento then
		Vfx.corte(donde, if grande then 7.5 else 5, azar:NextNumber(0, 180), suyo:Lerp(BLANCO, 0.25), 0.16)
	end
	Vfx.chispas(donde, ARRIBA, if grande then 6 else 3, if grande then 44 else 30, 180, suyo2, suyo)
	if grande then
		Vfx.estrella(donde, 5.5, suyo2, 0.16)
	end
end

-- ===== Los enemigos chicos =====
-- Cada uno pega con su propio dibujo (`golpe` en Config.Enemigos), entre él y tú: detrás de ti, que te sigas viendo. El reventón de su
-- elemento sale abajo y chico, para no tapar el golpe. Devuelve false si no hay dibujo: que reviente como siempre.
local CHICOS = Estampas.de("Chicos", { luz = Color3.fromRGB(214, 84, 30), vivo = Color3.fromRGB(240, 120, 60), hondo = Color3.fromRGB(150, 30, 24), brillo = 1.15 })
type Golpe = { tam: number, alto: number, z: number, t: number, luz: Color3, tono: number, suena: string?, lejos: number? } -- z: cuánto se viene hacia la cámara; lejos: a cuánto del que pega
local GOLPES: { [string]: Golpe } = {
	Sable = { tam = 16, alto = 4.8, z = 3.2, t = 0.42, luz = Color3.fromRGB(214, 60, 22), tono = 1.25 },
	Puno = { tam = 12, alto = 6.8, z = 2, t = 0.55, luz = Color3.fromRGB(230, 140, 30), tono = 0.75 },
	Vendas = { tam = 14.5, alto = 5.8, z = 3, t = 0.6, luz = Color3.fromRGB(56, 180, 36), tono = 0.95 },
	Hacha = { tam = 17, alto = 6, z = 3.2, t = 0.5, luz = Color3.fromRGB(230, 84, 14), tono = 0.85 },
	Colmillos = { tam = 14, alto = 4.6, z = 3, t = 0.5, luz = Color3.fromRGB(53, 196, 196), tono = 1.2, suena = "chasquido", lejos = 3.4 },
	Garra = { tam = 18, alto = 6.4, z = 3.2, t = 0.5, luz = Color3.fromRGB(138, 82, 224), tono = 0.8, suena = "tajo", lejos = 4.5 },
	Mazo = { tam = 17, alto = 7.2, z = 2, t = 0.7, luz = Color3.fromRGB(78, 159, 220), tono = 0.85, suena = "golpazo", lejos = 6 },
}
function Efectos.golpeChico(cual: string, familia: string, de: Vector3, dir: Vector3, centro: Vector3): boolean
	local g, cam = GOLPES[cual], workspace.CurrentCamera
	if not (g and cam and Imagenes.de(`EstChicos{cual}`)) then
		return false
	end
	local pos = de + dir * (g.lejos or 2.6) + ARRIBA * g.alto
	local suDerecha = dir:Cross(ARRIBA):Dot(cam.CFrame.RightVector) > 0 -- el arma va en su derecha: el dibujo sale de ese lado
	Vfx.halo(pos, g.tam * 0.8, g.luz, g.t * 0.6, 0.7)
	Vfx.dibujo(`EstChicos{cual}`, pos, g.tam, g.t, { z = g.z, cabe = 0.8, espejo = not suDerecha, brillo = 1.15 })
	Vfx.alumbra(centro + ARRIBA, 20, g.luz, 3, 0.25)
	if cual == "Sable" then -- sin elemento: arena y astillas
		CHICOS.golpe(centro + ARRIBA * 2.4, 8, 0.45, -0.6)
	else
		Poderes.preparar(familia)
		Estampas.conecta(familia, centro + ARRIBA * 1.6, 10.5, 0.45, -1)
		Vfx.tendida(`Est{familia}Onda`, Vfx.suelo(centro), 7.5, 0.42, { brillo = Vfx.brillos[familia] })
	end
	Vfx.chispas(centro + ARRIBA, ARRIBA, 6, 38, 70, Color3.fromRGB(251, 224, 166), g.luz)
	sonido(g.suena or "choque", centro, g.tono, 0.7)
	return true
end

-- Un golpe que no entra: chispas doradas y sonido de metal.
local ultimoRebote = 0
function Efectos.rebote(pos: Vector3)
	if os.clock() - ultimoRebote < 0.12 then
		return
	end
	ultimoRebote = os.clock()
	local donde = pos - ARRIBA * 3
	Vfx.corte(donde, 5.5, azar:NextNumber(0, 180), BLANCO, 0.14)
	Vfx.estrella(donde, 4, ORO_CLARO, 0.14)
	Vfx.chispas(donde, ARRIBA, 7, 46, 180, BLANCO, ORO)
	sonido("acero", pos, 1.3, 0.9)
end

function Efectos.estado(pos: Vector3, efecto: string, dur: number, familia: string?, rework: number?)
	if efecto == "congelar" and familia == "Tiempo" then -- el tiempo se le para: la carátula a sus pies, dos engranes trabados y la arena quieta en el aire
		local pie = Vfx.suelo(pos)
		local c1, c2 = Habilidades.colores(familia, rework)
		Vfx.piso("FxSelloTiempo", pie, 1, 5, dur, c1, { entra = 0.1, brillo = 1.7 })
		Vfx.motas("FxCuadritos", CFrame.new(pie + ARRIBA * 3.4), { n = 9, color = c1, color2 = c2, area = Vector3.new(6, 6, 6), tam = { 0, 0.6, 0.6, 0.6, 0 }, vida = { dur, dur }, vel = { 0 }, brillo = 1.6, suma = 0.4 })
		if Vfx.hay("Engrane") then
			for i = -1, 1, 2 do
				Vfx.brota("Engrane", CFrame.new(pie + Vector3.new(i * 2.3, 2.4 + i * 0.7, 0)) * CFrame.Angles(math.rad(74), i * 0.5, 0), 0.52, { entra = 0.1, queda = math.max(0.1, dur - 0.1), calor = 0, color = c2, desde = Vector3.one * 0.3 })
			end
		end
		sonido("campanada", pos, 1.7, 0.5)
		task.delay(dur, function()
			sonido("chasquido", pos, 1.6, 0.8)
		end)
	elseif efecto == "congelar" then
		local pie, frio = Vfx.suelo(pos), Color3.fromRGB(130, 214, 255)
		for i = 1, 5 do -- los cristales lo agarran hasta el pecho; al soltarlo se hacen pedazos
			local a = i / 5 * math.pi * 2
			Vfx.brota("RacimoC", CFrame.new(pie + Vector3.new(math.cos(a), 0, math.sin(a)) * 2) * CFrame.Angles(0, a * 2, 0), Vector3.new(0.85, 1.25, 0.85), { queda = math.max(0.1, dur - 0.13), color = BLANCO, brillo = frio })
		end
		Vfx.piso("FxSelloHielo", pie, 1, 4.6, dur, frio, { entra = 0.15, gira = 0.6, brillo = 1.6 })
		task.delay(dur, function()
			sonido("chasquido", pos, 1.1)
		end)
	elseif efecto == "elevar" then -- un remolino de viento que lo sube
		local pies = pos - ARRIBA * 2.6
		Vfx.espiral(pies, 2.2, 4, 9, 2, 2, Color3.fromRGB(112, 176, 236), Color3.fromRGB(58, 92, 170), 0.4, { entra = 0.35 })
		Vfx.rachas(pies + ARRIBA, ARRIBA, 3, 4, 26, 16, BLANCO)
		tendido("FxAro", pies, 1, 5, 0.34, BLANCO, { brillo = 1.6 })
		Vfx.polvo(pos, 5, 3)
	elseif efecto == "aturdir" then -- estrellas dando vueltas sobre la cabeza
		local lista = {}
		for i = 1, 3 do
			lista[i] = Vfx.motas("FxBrillo", CFrame.new(pos + ARRIBA * 3.9), { n = 1, color = if i == 2 then BLANCO else Color3.fromRGB(255, 226, 90), tam = { 0, 2.5, 2.5, 2.5, 0 }, vida = { dur }, alfa = { 0 }, gira = { 150, 220 }, brillo = 2.6, suma = 1, pega = true, z = 1 })
		end
		Dibujo.durante(dur, function(f)
			for i, p in lista do
				local a = f * dur * 7 + i / 3 * math.pi * 2
				p.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 2.1, 3.9 + math.sin(a * 2) * 0.25, math.sin(a) * 2.1))
			end
		end)
	end
end

-- ===== Mejoras =====
-- Subiste de nivel: columna dorada, cintas que suben y estrellas.
-- `callado`: ya está sonando su tonada.
function Efectos.nivel(pos: Vector3, callado: boolean?)
	local pies = pos - ARRIBA * 2.7
	tendido("FxAro", pies, 1, 6, 0.5, ORO, { brillo = 2.1 })
	tendido("FxOndas", pies, 1.5, 5, 0.7, ORO_CLARO, { brillo = 1.5 })
	columna(pies, 2.2, 30, ORO, ORO_CLARO, 0.55)
	Vfx.espiral(pies, 2.2, 2.8, 8, 2, 1.5, ORO_CLARO, ORO, 0.4, { entra = 0.4 })
	Vfx.estrella(pos + ARRIBA * 4, 7, ORO_CLARO, 0.34)
	subenLuces("FxEstrellitas", pies, 3, 10, 1.1, ORO, BLANCO)
	if not callado then
		sonido("victoria", pos, 1.3, 0.7)
	end
end
-- Subió de nivel una reliquia; `nuevo` = desbloqueó un ataque o un rework.
function Efectos.reliquia(familia: string, pos: Vector3, nuevo: boolean, callado: boolean?)
	local f = Habilidades.Familias[familia]
	local c2 = claro(familia)
	local pies = pos - ARRIBA * 2.7
	Vfx.espiral(pies, 2.6, 3.4, 8, 2, 1.7, f.color, c2, 0.4, { entra = 0.34 })
	tendido("FxAro", pies, 1, 7, 0.45, f.color, { brillo = 2.1 })
	Vfx.halo(pos, 9, f.color, 0.4, 1.2)
	subenLuces("FxBrillo", pies, 3, 9, 0.9, f.color, c2)
	sonido("recoger", pos, 1.3, 0.8)
	if nuevo then
		Vfx.pide({ dibujos = { "FxSello" .. familia } })
		tendido("FxSello" .. familia, pies + ARRIBA * 0.1, 2, 8, 1.1, f.color, { entra = 0.24, gira = 1.6, brillo = 1.9 })
		columna(pies, 2.4, 34, f.color, c2, 0.6)
		Vfx.estrella(pos + ARRIBA * 4, 9, c2, 0.36)
		Vfx.orbitas(pies, 3, 5, 8, 0.7, c2, f.color)
		if not callado then
			sonido("victoria", pos, 1.1, 0.8)
		end
	end
end
-- Un ataque despierta en la forja (rework): el sello de la familia, piedras que flotan, un tornado de cintas, su remate y la columna;
-- después queda brillando un momento. `tono`: el color de la categoría a la que sube, si está evolucionando.
-- `ajena`: le pasa a otro. `rework`: a cuál llegó. La escena va en su segundo color, el que se le acaba de despertar.
function Efectos.despertar(familia: string, pos: Vector3, tono: Color3?, ajena: boolean?, rework: number?)
	local visto = if rework and rework > 0 then Habilidades.CAMBIA else 0
	local c1 = Habilidades.colores(familia, visto)
	local c2 = tono or claro(familia, visto)
	Poderes.preparar(familia, visto)
	local pies = pos - ARRIBA * 2.7
	Vfx.pide({ dibujos = { "FxSello" .. familia } })
	tendido("FxSello" .. familia, pies + ARRIBA * 0.1, 3, 13, 3, c1, { entra = 0.4, gira = 3.4, brillo = 1.9, alfa = { 0, 0.05, 0.1, 0.1, 0.15, 1 } })
	tendido("FxOndas", pies + ARRIBA * 0.16, 15, 2, 0.72, c2, { brillo = 1.6, alfa = { 0.8, 0.3, 0.1, 0.6 } })
	Vfx.junta(pos, 13, 10, c2, 0.7)
	Vfx.halo(pos, 10, c1, 0.75, 1.1)
	sonido("ascenso", pos, 1.1)
	-- piedras que se despegan del piso y flotan
	local rocas = {}
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2 + azar:NextNumber(0, 0.5)
		rocas[i] = { trozos = Vfx.cuerpo(`Roca{i % 3 + 1}`, nil, Vfx.TIERRA), a = a, r = azar:NextNumber(5, 10.5), alto = azar:NextNumber(3, 8.5), k = azar:NextNumber(0.5, 1), eje = azar:NextUnitVector() }
	end
	Dibujo.durante(0.78, function(avance)
		for _, x in rocas do
			if avance >= 1 then
				Vfx.quita(x.trozos)
			else
				local sube = 1 - (1 - avance) ^ 2
				local a = x.a + avance * 0.9
				Vfx.colocar(x.trozos, CFrame.new(pies + V(math.cos(a) * x.r, x.alto * sube, math.sin(a) * x.r)) * CFrame.fromAxisAngle(x.eje, avance * 3), Vector3.one * x.k * math.min(1, avance * 6))
			end
		end
	end)
	Vfx.espiral(pies, 3, 6.5, 13, 3, 2.4, c1, c2, 0.5, { entra = 0.6 })
	Vfx.espiral(pies, 4.5, 8, 10, 2, 3.4, c2, c1, 0.4, { entra = 0.6 })
	task.wait(0.75)
	Ataques.remate(familia, 1, pos, Vector3.new(0, 0, -1), nil, nil, nil, nil, ajena, visto)
	columna(pies, 2.6, 90, c1, c2, 1.1)
	tendido("FxAro", pies + ARRIBA * 0.2, 3, 17, 0.5, c2, { brillo = 2.2 })
	Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, pies + ARRIBA * 4, 7, 12, 0.7, 0.8, { tinte = Vfx.TIERRA })
	sonido("victoria", pos, 0.8)
	-- lo que queda vivo: luz, motas que suben y cintas que dan vueltas
	Vfx.alumbra(pos + ARRIBA * 3, 40, c1, 4, 1.9)
	Vfx.motas("FxBrillo", CFrame.new(pies + ARRIBA), { cada = 12, dura = 1.5, color = c1, color2 = c2, area = V(13, 1, 13), tam = { 0, 1.3, 1.1, 0 }, vida = { 0.7, 1.2 }, vel = { 4, 10 }, abre = 10, gira = { -90, 90 }, brillo = 2.6, suma = 1 })
	for i = 0, 2 do
		task.delay(0.25 + i * 0.5, function()
			Vfx.orbitas(pies + ARRIBA, 3, 7 + i * 2, 9, 0.7, c2, c1)
			tendido("FxOndas", pies + ARRIBA * 0.16, 2, 12, 0.6, c1, { brillo = 1.4, giro = i })
		end)
	end
end

-- Cómo termina cada tipo al tomar su forma final: lo que brota alrededor (c1, el color de la reliquia; c2, el de su categoría).
local SOL = Color3.fromRGB(255, 160, 48) -- el dorado de lo divino: el de su categoría es casi blanco y encendido se quema
-- Dibujos de pie en media rueda, vistos desde la cámara de cada quien: al fondo y a los lados, nunca tapando a quien evoluciona.
local function ronda(que: string, pies: Vector3, radio: number, alto: number, n: number, t: number, brillo: number?)
	local camara = workspace.CurrentCamera
	local mira = if camara then camara.CFrame.LookVector else V(0, 0, -1)
	local base = math.atan2(mira.Z, mira.X)
	for i = 1, n do
		local k = (i - (n + 1) / 2) / n
		task.delay(math.abs(k) * 0.5, function()
			local a = base + k * 4.4
			Vfx.dibujo(que, pies + V(math.cos(a) * radio, 0.3, math.sin(a) * radio), alto * (1 - math.abs(k) * 0.55), t, { pie = true, cabe = 0.5, espejo = k < 0, brillo = brillo })
		end)
	end
end
local FINALES: { [number]: (Vector3, Color3, Color3, string) -> () } = {
	[4] = function(pies, c1, c2, familia) -- Maestría: tres anillos de filos de luz que salen disparados, uno detrás del otro
		ronda(`Est{familia}Brota`, pies, 9, 13, 7, 1.5, Vfx.brillos[familia])
		for vuelta = 0, 2 do
			task.delay(vuelta * 0.28, function()
				for i = 1, 9 do
					local a = (i + vuelta / 3) / 9 * math.pi * 2
					Vfx.rachas(pies + ARRIBA * (2.5 + vuelta * 2.5), V(math.cos(a), 0.1 + vuelta * 0.12, math.sin(a)), 3, 8, 90, 7, if i % 2 == 0 then c1 else c2)
				end
				tendido("FxAro", pies + ARRIBA * (0.2 + vuelta * 0.06), 3, 20 - vuelta * 4, 0.55, c2, { brillo = 1.8 })
			end)
		end
		Vfx.motas("FxEstrellitas", CFrame.new(pies + ARRIBA * 2), { cada = 26, dura = 1.1, color = c1, color2 = c2, tam = { 0, 2.6, 1.8, 0 }, vida = { 0.8, 1.6 }, vel = { 22, 46 }, abre = 75, cae = 20, freno = 1.6, gira = { -160, 160 }, brillo = 2.1, suma = 0.9 })
	end,
	[5] = function(pies, c1, c2, familia) -- Coloso: el piso se levanta y los bloques se quedan flotando a su alrededor
		ronda(`Est{familia}Brota`, pies, 8.5, 12, 7, 1.7, Vfx.brillos[familia])
		task.delay(0.35, ronda, `Est{familia}Brota`, pies, 15, 21, 8, 1.7, Vfx.brillos[familia])
		Vfx.crater(pies, 13, c1, Vfx.TIERRA, 2.6)
		Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, pies + ARRIBA * 2, 9, 16, 1.5, 1.4, { tinte = Vfx.TIERRA })
		Vfx.motas("FxCuadritos", CFrame.new(pies + ARRIBA), { n = 40, color = c2, color2 = c1, area = V(20, 1, 20), tam = { 1.8, 1.5, 0 }, vida = { 0.9, 1.8 }, vel = { 20, 44 }, abre = 16, cae = 46, gira = { -120, 120 }, brillo = 1.7, suma = 0.5 })
		tendido("FxOndas", pies + ARRIBA * 0.2, 3, 22, 0.8, c1, { brillo = 1.6 })
		sacudir(1.1, pies)
	end,
	[6] = function(pies, c1, c2, familia) -- Manantial: un chorro de energía que sube y vuelve a caer
		ronda(`Est{familia}Brota`, pies, 10, 14, 7, 1.6, Vfx.brillos[familia])
		Vfx.espiral(pies, 2, 7, 22, 4, 3.4, c2, c1, 1.6, { entra = 0.4 })
		Vfx.motas("FxSalpica", CFrame.new(pies + ARRIBA * 2), { cada = 34, dura = 1.7, color = c2, color2 = c1, tam = { 0.8, 2.4, 1.6, 0 }, vida = { 1, 1.7 }, vel = { 36, 56 }, abre = 18, cae = 54, brillo = 1.9, suma = 0.8 })
		for i = 0, 3 do
			task.delay(i * 0.32, function()
				tendido("FxOndas", pies + ARRIBA * (0.2 + i * 0.05), 2, 19, 0.95, if i % 2 == 0 then c2 else c1, { brillo = 1.5 })
			end)
		end
	end,
	[7] = function(pies, c1, c2, familia) -- Bendición: un sol de luz se abre en el cielo y bajan plumas
		tendido("FxSelloSol", pies + ARRIBA * 14, 3, 12, 2.6, SOL, { entra = 0.4, gira = 0.8, brillo = 1.25 })
		Vfx.pilar(pies, 4, 46, SOL, c1, 1.7)
		ronda(`Est{familia}Brota`, pies, 10, 14, 7, 1.6, Vfx.brillos[familia])
		tendido("FxOndas", pies + ARRIBA * 0.2, 14, 3, 1.1, SOL, { brillo = 1.4 })
		Vfx.motas("FxPluma", CFrame.new(pies + ARRIBA * 13), { cada = 18, dura = 1.7, color = c2, color2 = SOL, area = V(20, 2, 20), tam = { 0, 2, 2, 0 }, vida = { 1.5, 2.2 }, vel = { 0.5, 2 }, abre = 180, cae = 8, freno = 0.6, giro = { 0, 360 }, gira = { -70, 70 }, brillo = 1.7, suma = 0.5 })
	end,
	[8] = function(pies, c1, c2) -- Brasa eterna: un anillo de fuego que se queda ardiendo
		ronda("EstFuegoQueda", pies, 7.5, 6.5, 9, 2.6)
		ronda("EstFuegoBrota", pies, 13, 17, 7, 1.7)
		Vfx.motas("FxCuadritos", CFrame.new(pies + ARRIBA), { cada = 26, dura = 1.7, color = c2, color2 = c1, area = V(20, 1, 20), tam = { 1.2, 0.9, 0 }, vida = { 0.9, 1.7 }, vel = { 8, 20 }, abre = 20, sube = 9, gira = { -120, 120 }, brillo = 2, suma = 0.6 })
		tendido("FxGrietas", pies + ARRIBA * 0.12, 3, 13, 2.8, c2, { brillo = 1.9, entra = 0.2 })
		sacudir(0.8, pies)
	end,
}
-- Una reliquia sube de categoría en la forja: la misma escena, con el color de la que alcanza. En su forma final se hace de noche y,
-- cuando termina el despertar, brota lo de su tipo. `despierta`: qué tan despierta la tiene (Config.despertar); ya casi toda en el
-- Rework II, la escena va en su segundo color, igual que sus ataques.
function Efectos.evoluciona(familia: string, paso: number, pos: Vector3, ajena: boolean?, despierta: number?)
	local f, suya = Habilidades.Familias[familia], Botin.de(familia, paso)
	local visto = if despierta == 2 then Habilidades.CAMBIA else 0
	if not suya.final then
		Efectos.despertar(familia, pos, suya.color, ajena, visto)
		return
	end
	local color = Habilidades.colores(familia, visto)
	Vfx.pide({ dibujos = { `Est{familia}Brota`, if f.tope == 8 then "EstFuegoQueda" else "FxPluma", if f.tope == 8 then "EstFuegoBrota" else "FxSelloSol", "FxGrietas", "FxSalpica", "FxCuadritos", "FxEstrellitas" } })
	local noche = color:Lerp(BLANCO, 0.5):Lerp(Color3.new(), 0.12)
	Cine.oscurecer(pos, noche, if ajena then 5 else 4, ajena)
	task.spawn(function()
		Efectos.despertar(familia, pos, suya.color, ajena, visto)
	end)
	task.wait(2.05)
	Cine.oscurecer(pos, noche, 2.9, ajena) -- el remate del despertar trae su propia noche y al terminar la quita: sigue la de esta escena
	local pies = pos - ARRIBA * 2.7
	Cine.impacto(pos, suya.color, { ajena = ajena, radio = 14 })
	Vfx.halo(pos + ARRIBA * 2, 16, suya.color, 0.5, 1.3)
	Vfx.alumbra(pos + ARRIBA * 4, 55, suya.color, 5, 2.4)
	FINALES[f.tope](pies, color, suya.color, if visto > 0 and Vfx.llego(`Est{familia}2Brota`) then familia .. "2" else familia)
	sonido("ascenso", pos, 0.8)
end

function Efectos.objeto(pos: Vector3, objeto: string, color: Color3)
	task.wait(0.3)
	local pies = pos - ARRIBA * 2.7
	Vfx.espiral(pies, 2.4, 3, 7, 2, 1.5, color, BLANCO, 0.4, { entra = 0.3 })
	tendido("FxAro", pies, 1, 6, 0.5, color, { brillo = 2 })
	Vfx.halo(pos, 8, color, 0.4, 1.2)
	subenLuces("FxBrillo", pies, 3, 12, 1, color, BLANCO)
	if objeto == "Amuleto" then -- un escudo de luz que se abre
		Vfx.aro(pos, ARRIBA, 3.4, color, 0.6)
		Vfx.aro(pos, V(1, 0, 0), 3.4, BLANCO, 0.7)
		Vfx.halo(pos, 13, color, 0.9, 1.3)
	elseif objeto == "PiedraRegreso" then -- el piso queda marcado mientras te lleva
		tendido("FxOndas", pies + ARRIBA * 0.1, 1.5, 6, 2.5, color, { entra = 0.3, gira = 4, brillo = 1.7, alfa = { 0, 0.1, 0.1, 0.2, 1 } })
		tendido("FxRayos", pies + ARRIBA * 0.16, 1, 5, 2.5, BLANCO, { entra = 0.3, gira = -3, brillo = 1.6, alfa = { 0.2, 0.3, 0.3, 0.4, 1 } })
		columna(pies, 1.6, 26, color, BLANCO, 0.9)
	end
	sonido(if objeto == "Amuleto" then "resorte" else "recoger", pos, 0.9)
end

local LUZ_COFRE = { Comun = Color3.fromRGB(255, 206, 110), Raro = Color3.fromRGB(96, 196, 255), Infernal = Color3.fromRGB(255, 88, 30), Elegido = Color3.fromRGB(255, 226, 130) }
-- `trae`: viene saliendo una reliquia (Efectos.tesoro), y es ella la que brilla.
function Efectos.cofre(pos: Vector3, tipo: string, trae: boolean)
	local color = LUZ_COFRE[tipo]
	local centro = pos + ARRIBA * 2
	tendido("FxAro", pos + ARRIBA * 0.3, 1, 8, 0.45, color, { brillo = 2 })
	if not trae then
		Vfx.estrella(centro, 6, color, 0.36)
		Vfx.chispas(centro, ARRIBA, 12, 52, 60, BLANCO, color)
	end
	Vfx.motas("FxBrillo", CFrame.new(centro), { n = 12, color = color, color2 = BLANCO, tam = { 1.3, 1, 0 }, vida = { 0.7, 1.2 }, vel = { 12, 26 }, abre = 50, cae = 30, gira = { -120, 120 }, brillo = 2.6, suma = 1 })
	sonido("chasquido", pos, 0.7)
	sonido("recoger", pos, 0.8)
	if tipo == "Infernal" then
		sonido("cadenas", pos, 0.8, 0.8)
	elseif tipo == "Elegido" then
		sonido("angel", pos, 1.1, 0.7)
	end
end

-- La reliquia que traía el cofre: se levanta de él dando una vuelta, se queda de perfil hacia tu cámara con la luz de su categoría por detrás y
-- se va con quien lo abrió (`a`). La que ya tenía se deshace en monedas. Tu primer poder (el del cofre dorado) sale con su propio color.
local LEJOS_TESORO = 90 -- studs: la de otro, más allá no se dibuja
local LARGO = 8 -- studs: lo que mide la reliquia a la vista (bajo un techo, lo que quepa)
-- A qué altura sobre el cofre hay techo (una gruta, un arco): hasta 14 studs.
local function techo(pos: Vector3): number
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa then
		return 14
	end
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = { mapa }
	local r = workspace:Raycast(pos + ARRIBA * 3, ARRIBA * 11, filtro)
	return if r then r.Position.Y - pos.Y else 14
end
local ESPERA, SUBE, LUCE, VUELA = 0.18, 0.55, 1.15, 0.36 -- segundos: lo que tarda la tapa, en subir, a la vista y en irse
function Efectos.tesoro(pos: Vector3, tipo: string, clave: string, repetida: boolean, a: Model?, propio: boolean)
	local familia, rareza = Botin.leer(clave)
	local cam = workspace.CurrentCamera
	if not familia or not cam or (not propio and (cam.CFrame.Position - pos).Magnitude > LEJOS_TESORO) then
		return
	end
	local primero = tipo == "Elegido"
	local color = if primero then Habilidades.colores(familia) else Botin.de(familia, rareza).color
	local vale = if primero then 4 else rareza -- entre mejor, más luz
	local vueltas = if Dibujo.quieta() then 0 else 1 -- con «Reducir movimiento» sube sin girar
	local velo = if propio then 0 else 0.4 -- la de otro no te tapa la vista
	task.wait(ESPERA)
	local hacia = (cam.CFrame.Position - pos) * V(1, 0, 1)
	hacia = if hacia.Magnitude > 1 then hacia.Unit else V(0, 0, 1)
	local cabe = techo(pos)
	local largo = math.clamp(cabe - 2.2, 4, LARGO)
	local boca, arriba = pos + ARRIBA * 1.2, pos + ARRIBA * math.min(6.8, cabe - largo * 0.45) + hacia * (3 + (LARGO - largo) * 0.4) -- entre el cofre y tú: por delante de su tapa y de las plantas
	local base = parte(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(boca), BLANCO, NEON, 1)
	local m = Modelos.reliquia(base, CFrame.identity, familia, rareza, 0)
	m.Parent = base.Parent
	local centro = Modelos.ajustar(m, largo)
	local function poner(p: Vector3, giro: number) -- de perfil para quien mira, con la punta hacia arriba
		local ve = cam.CFrame.LookVector
		base.CFrame = CFrame.new(p) * CFrame.Angles(0, math.atan2(-ve.X, -ve.Z) + giro, 0) * CFrame.Angles(0, 0, math.rad(48)) * CFrame.Angles(0, math.rad(-90), 0) * CFrame.new(-centro)
	end
	local dura = SUBE + LUCE
	local fondo = (10 + math.min(vale, 6) * 0.8) * largo / LARGO
	local atras = CFrame.new(arriba - hacia * 0.7)
	Vfx.motas("FxHalo", atras, { n = 1, color = color, tam = { fondo * 0.3, fondo, fondo * 0.94, fondo }, vida = { dura }, alfa = { 0.5 + velo, 0.05 + velo, 0.1 + velo, 1 }, brillo = 1.6, suma = 0.55, z = -0.3 })
	Vfx.motas("FxRayos", atras, { n = 1, color = color, tam = { fondo * 0.4, fondo * 1.35, fondo * 1.3, fondo * 1.35 }, vida = { dura }, alfa = { 0.4 + velo, 0.15 + velo, 0.2 + velo, 1 }, giro = { 0, 360 }, gira = { 28 * vueltas, 28 * vueltas }, brillo = 1.8, suma = 0.6, z = -0.3 })
	Vfx.motas("FxCuadritos", CFrame.new(arriba), { cada = 8 + vale * 3, dura = dura - 0.4, color = color, area = V(4, 3, 4), tam = { 0, 0.5, 0.4, 0 }, vida = { 0.6, 1 }, vel = { 1, 3 }, sube = 3, abre = 20, giro = { 0, 90 }, brillo = 1.3, suma = 0.5 })
	local lampara = parte(BOLA, Vector3.one * 0.2, CFrame.new(arriba + hacia * 4.5 + ARRIBA * 1.5), BLANCO, NEON, 1)
	local foco = Instance.new("PointLight") -- de tu lado: con la luz de atrás sola, se vería a contraluz
	foco.Color, foco.Range, foco.Brightness, foco.Shadows = BLANCO:Lerp(color, 0.25), 12, 2.4, false
	foco.Parent = lampara
	Debris:AddItem(lampara, dura + VUELA)
	tendido("FxOndas", pos - ARRIBA * 0.6, 2, 5 + vale * 0.4, dura, color, { entra = 0.25, gira = 1.5, brillo = 1.4, alfa = { 0, 0.15, 0.25, 1 } })
	sonido("encanto", pos, 0.85 + vale * 0.05, 0.8)
	if vale >= 4 then
		task.delay(SUBE * 0.8, function() -- al llegar arriba, un golpe de luz
			Vfx.estrella(arriba, 5 + vale * 0.5, color, 0.3)
			Vfx.aro(arriba, cam.CFrame.LookVector, 4 + vale * 0.3, color, 0.45)
		end)
		if not primero then -- el dorado ya trae su coro
			sonido("angel", pos, 1.05, 0.7)
		end
	end
	Dibujo.durante(SUBE, function(f)
		local x = f - 1
		poner(boca:Lerp(arriba, 1 + 2.2 * x ^ 3 + 1.2 * x ^ 2), (1 - f) ^ 2 * 7 * vueltas) -- se pasa un poco y se asienta
	end)
	task.wait(SUBE)
	Dibujo.durante(LUCE, function(f)
		poner(arriba + ARRIBA * math.sin(f * math.pi * 2) * 0.2 * vueltas, math.sin(f * math.pi * 2) * 0.35 * vueltas)
	end)
	task.wait(LUCE)
	if repetida then
		m:Destroy()
		Vfx.motas("FxCuadritos", CFrame.new(arriba), { n = 18, color = ORO, color2 = ORO_CLARO, tam = { 0.9, 0.8, 0.5 }, vida = { 0.6, 1 }, vel = { 8, 15 }, abre = 70, cae = 46, giro = { 0, 90 }, gira = { -220, 220 }, brillo = 1.3 })
		sonido("recoger", arriba, 1.15)
	else
		Dibujo.durante(VUELA, function(f)
			local r = if a then a:FindFirstChild("HumanoidRootPart") else nil
			poner(arriba:Lerp(if r and r:IsA("BasePart") then r.Position else pos, f * f), f * f * 5 * vueltas)
		end)
		task.wait(VUELA)
		local fin = base.Position
		m:Destroy()
		Vfx.halo(fin, 6, color, 0.35, 1.1)
		Vfx.aro(fin, ARRIBA, 3.4, color, 0.4)
		sonido("ascenso", fin, 1.25, 0.6)
	end
	base:Destroy()
end

-- ===== Moverse =====
-- Figura de bloques que se queda atrás un instante y se apaga: así se ve la rapidez.
local FIGURA = { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local AZUL, CIELO, HONDO = Color3.fromRGB(96, 214, 255), Color3.fromRGB(190, 240, 255), Color3.fromRGB(52, 120, 255)
function Efectos.figura(personaje: Model, color: Color3, dura: number)
	if Dibujo.cupo(10) < 5 then
		return -- ya hay demasiado en pantalla
	end
	for _, nombre in FIGURA do
		local p = personaje:FindFirstChild(nombre)
		if p and p:IsA("BasePart") then
			desvanecer(parte(Enum.PartType.Block, p.Size * 0.98, p.CFrame, color, NEON, 0.45), dura, { Size = p.Size * 0.86 })
		end
	end
end
-- El rastro de una esquiva: polvo, rachas y tres figuras en lo que dura el impulso.
function Efectos.esquivar(pos: Vector3, personaje: Model?)
	Vfx.polvo(pos, 5, 2.6)
	Vfx.rachas(pos, ARRIBA, 2, 4.5, 8, 180, CIELO)
	sonido("soplo", pos, 1.2, 0.6)
	if personaje then
		for i = 0, 2 do
			task.delay(i * 0.07, Efectos.figura, personaje, HONDO:Lerp(AZUL, i / 2), 0.28)
		end
	end
end
-- Un salto más, ya en el aire: un aro de luz bajo los pies y chispas que caen.
function Efectos.saltar(pos: Vector3)
	local pies = pos - ARRIBA * 3
	tendido("FxAro", pies, 1, 4.8, 0.28, CIELO, { brillo = 2.2 })
	tendido("FxOndas", pies, 0.6, 3, 0.24, BLANCO, { brillo = 1.6 })
	Vfx.chispas(pies, -ARRIBA, 6, 30, 40, BLANCO, AZUL)
	sonido("soplo", pos, 1.7, 0.7)
end
-- Paso veloz: un destello donde estaba, la raya de luz y otro destello donde aparece.
function Efectos.paso(desde: Vector3, hasta: Vector3, personaje: Model?)
	local va = hasta - desde
	Vfx.estrella(desde, 6, CIELO, 0.2)
	Vfx.chispas(desde, ARRIBA, 6, 34, 180, BLANCO, AZUL)
	if va.Magnitude > 1 then
		Vfx.raya("FxCintaViento", desde, hasta, 6, AZUL, 0.3, { entra = 0.05, veces = 1.5, corre = -3, brillo = 1.8, w0 = 0.3 })
		Vfx.raya("FxCintaEnergia", desde, hasta, 2.6, CIELO, 0.26, { entra = 0.05, brillo = 2.4, w0 = 0.2 })
		Vfx.raya("FxCintaFilo", desde, hasta, 1, BLANCO, 0.2, { entra = 0.05, brillo = 3, w0 = 0.2 })
		Vfx.aro(desde:Lerp(hasta, 0.5), va.Unit, 3, CIELO, 0.26)
	end
	Vfx.estrella(hasta, 7.5, BLANCO, 0.24)
	Vfx.halo(hasta, 8, AZUL, 0.26)
	tendido("FxAro", hasta - ARRIBA * 2.7, 1, 7, 0.32, AZUL, { brillo = 2.1 })
	Vfx.chispas(hasta - ARRIBA * 2, ARRIBA, 7, 36, 70, BLANCO, CIELO)
	sonido("propulsor", desde, 1.7, 0.6)
	sonido("chasquido", hasta, 1.5, 0.9)
	if personaje then
		Efectos.figura(personaje, AZUL, 0.4)
	end
end
-- Esquiva justa: se quitó en el último instante. Oro alrededor, y su siguiente golpe es el remate.
function Efectos.justa(pos: Vector3, personaje: Model?, propio: boolean)
	local pies = pos - ARRIBA * 2.6
	Vfx.estrella(pos, 12, ORO_CLARO, 0.3)
	Vfx.rayos(pos, 3, 9, ORO, 0.3)
	tendido("FxAro", pies, 1.5, 10, 0.4, ORO, { brillo = 2.2 })
	Vfx.orbitas(pies, 3, 4.5, 7, 0.5, ORO_CLARO, ORO)
	Vfx.chispas(pos, ARRIBA, 9, 46, 60, BLANCO, ORO)
	sonido("filo", pos, 1.9, 0.9)
	sonido("magia", pos, 1.7, 0.7)
	if personaje then
		Efectos.figura(personaje, ORO, 0.5)
	end
	if propio then
		Cine.impacto(pos, ORO)
		Cine.tiron(-7)
	end
end

function Efectos.iniciar()
	Dibujo.iniciar()
	Vfx.iniciar()
	Vfx.pide({ dibujos = { "FxEstrellitas" } })
	Ataques.iniciar()
	Cine.iniciar()
	Musica.iniciar()
	local otros: { number } = {}
	for _, m in Config.Memes do
		table.insert(otros, m.sonido)
	end
	Dibujo.precargar(otros)
end

return Efectos
