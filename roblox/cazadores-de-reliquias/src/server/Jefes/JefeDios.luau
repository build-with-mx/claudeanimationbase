--!strict
-- El Dios Olvidado, el último. No tiene ataques propios: recuerda los de los ocho jefes que ya venciste. La reliquia de ese jefe sube a su
-- mano alta y se enciende su pedestal en la orilla de la plaza: así se lee lo que viene. Lo dorado es luz: pega alto, y hay que quitarse.
-- Lo violeta es sombra: va a ras del piso, y se salta.
-- A media vida se le cae la máscara y llega el eclipse: a sus manos les sale sombra, y la sombra repite cada golpe un momento después.
-- Casi vencido junta los ocho recuerdos en uno solo; ahí se vacía.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)
local Jugadores = require(script.Parent.Parent.Jugadores)
local EscenarioAtrio = require(script.Parent.Parent.EscenarioAtrio)
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))

type Enemigo = Tacticas.Enemigo
type Entidad = Combate.Entidad
local anunciar, luego, mientras, plano, azar = Tacticas.anunciar, Tacticas.luego, Tacticas.mientras, Tacticas.plano, Tacticas.azar
local girado, derecha, enRaya, volado, hacia = Tacticas.girado, Tacticas.derecha, Tacticas.enRaya, Tacticas.volado, Tacticas.haciaJugador
local V = Vector3.new
-- Cuánto pega cada cosa, en veces su daño base.
local D = {
	bloque = 0.95, onda = 0.56, rueda = 0.78, latido = 0.5, filo = 0.88, palma = 1.04, mirada = 0.92, ola = 0.89, saeta = 0.6,
	juicio = 1, estrella = 0.84, lazo = 0.8, luna = 0.79, brote = 0.85, cambio = 0.7, sello = 0.81, ocho = 1.04, corona = 0.93,
}
local LUZ, SOMBRA = "DIVINO", "ECLIPSE"
local ECO = 0.8 -- lo que tarda su sombra en repetir el golpe
local Z = Config.Atrio
local CENTRO = V((Z.x0 + Z.x1) / 2, 0, (Z.z0 + Z.z1) / 2)
local PLAZA = 70 -- desde el centro hacia cada lado: hasta dónde caen sus golpes

local function enPlaza(p: Vector3, medio: number?): Vector3
	local x = medio or PLAZA
	return V(math.clamp(p.X, CENTRO.X - x, CENTRO.X + x), 0, math.clamp(p.Z, CENTRO.Z - x, CENTRO.Z + x))
end
-- ¿Hay ahí una columna, el trono u otro bloque?
local function ocupado(m: Enemigo, p: Vector3): boolean
	return workspace:Raycast(V(p.X, m.casa.Y + 40, p.Z), V(0, -38, 0), Combate.rayos) ~= nil
end
-- Lo que tapa: cualquier cosa más alta que tú, pegada a tu espalda por donde viene el golpe.
local function tapa(m: Enemigo, dir: Vector3): (Vector3) -> boolean
	return function(p)
		return workspace:Raycast(V(p.X, m.casa.Y + 5.5, p.Z), -dir * 16, Combate.rayos) ~= nil
	end
end
-- Enciende el pedestal del jefe al que recuerda.
local function recuerda(m: Enemigo, jefe: string, dura: number)
	Tacticas.efecto(m, "sello", CENTRO, { jefe = jefe, dura = dura })
end
local function objetivo(m: Enemigo, pos: Vector3): Vector3 -- dónde está ahora a quien persigue
	local _, p = Tacticas.buscar(m)
	return plano(p or pos)
end

-- ===== Lo que planta ===== : piezas que chocan de verdad, las mismas para todos; cada pantalla las viste (client/Divino). No estorban
-- hasta que ya no hay nadie adentro.
local plantadas: { [BasePart]: boolean } = {}
local function quitar(p: BasePart)
	if plantadas[p] then
		plantadas[p] = nil
		p:Destroy()
	end
end
local function plantar(m: Enemigo, que: string, lugar: Vector3, tam: Vector3, dura: number): BasePart?
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa or ocupado(m, lugar) then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = que
	p.Anchored, p.CanCollide, p.CanTouch = true, false, false
	p.Size = tam
	p.CFrame = CFrame.new(lugar.X, m.casa.Y + tam.Y / 2, lugar.Z)
	p.Color, p.Material = Color3.fromRGB(226, 208, 170), Enum.Material.Marble
	p:SetAttribute("Planta", que)
	p.Parent = mapa
	plantadas[p] = true
	Debris:AddItem(p, dura + 1) -- por si él cae antes
	mientras(m, function()
		for _, b in if plantadas[p] then Tacticas.presentes(m) else {} do
			local q = b.posicion()
			if q and math.abs(q.X - lugar.X) < tam.X / 2 + 1.6 and math.abs(q.Z - lugar.Z) < tam.Z / 2 + 1.6 and q.Y - m.casa.Y < tam.Y + 3 then
				return true
			end
		end
		p.CanCollide = true
		return false
	end)
	return p
end

local function decir(m: Enemigo, texto: string)
	for _, b in Tacticas.presentes(m) do
		local j = b.jugador
		if j then
			Jugadores.aviso(j, texto, "bien")
		end
	end
end
local dichos: { [string]: boolean } = {} -- lo que ya explicó en esta pelea: cada truco se dice una vez
local function explicar(m: Enemigo, truco: string, texto: string)
	if not dichos[truco] then
		dichos[truco] = true
		decir(m, texto)
	end
end

-- ===== Los bloques del Guardián ===== : caen donde estén hasta tres de ustedes, y cuatro en equis alrededor de uno; de ahí sale una onda
-- que se salta. Los cuatro se quedan un rato, y tapan la rueda y los rayos. Si él se acerca, los rompe.
local CAEN, MEDIO, EQUIS, QUEDAN = 1.1, 5, 14, 13
local function bloque(m: Enemigo, lugar: Vector3)
	local p = plantar(m, "BloqueSello", lugar, V(8, 8, 8), QUEDAN)
	if p then
		local suyo: BasePart, t = p, 0
		mientras(m, function(dt)
			t += dt
			if t >= QUEDAN or plano(m.pos - lugar).Magnitude < 14 then
				quitar(suyo)
			end
			return plantadas[suyo] ~= nil
		end)
	end
end
local function tanda(m: Enemigo, pos: Vector3, color: string, equis: boolean)
	local c = objetivo(m, pos)
	local sitios = { c }
	for _, b in Tacticas.presentes(m) do -- y a otros dos, si no están juntos
		local p = b.posicion()
		if p and #sitios < 3 and (plano(p) - c).Magnitude > 12 then
			table.insert(sitios, plano(p))
		end
	end
	local encima = #sitios
	for i = 0, if equis then 3 else -1 do
		table.insert(sitios, c + girado(V(1, 0, 1).Unit, i * 90) * EQUIS)
	end
	for i, s in sitios do
		local a = enRaya(enPlaza(s))
		Tacticas.cuadroAvisado(m, a, MEDIO, CAEN, m.info.dano * D.bloque, "empujar", { color = color, que = "bloque", bajo = color == SOMBRA })
		if i > encima then -- los que caen sobre alguien se hacen pedazos
			luego(m, CAEN, function()
				bloque(m, a)
			end)
		end
	end
	luego(m, CAEN, function()
		Tacticas.ondaCuadrada(m, enRaya(enPlaza(c)), MEDIO, 36, 26, m.info.dano * D.onda, color)
	end)
end
local function bloques(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	recuerda(m, "JefePiedra", CAEN + 1)
	m.mira = hacia(m, pos)
	anunciar(m, "bloques", CAEN, { eco = if furia then ECO else nil })
	tanda(m, pos, LUZ, true)
	if furia then
		luego(m, ECO, function()
			tanda(m, pos, SOMBRA, false)
		end)
	end
	return CAEN + (if furia then ECO else 0) + 0.3, 0
end

-- ===== La rueda del Autómata ===== : cinco rayos giran como aspas; falta uno, y en ese hueco cabes. Late a sus pies, para que nadie se le
-- quede pegado. Los bloques y las columnas tapan. Acaba rendido. Enfurecido regresa, a ras del piso.
local PREPARA, VUELTA, GIRA, LARGA, LATE, RENDIDO = 1.4, 22, 5, 68, 1.5, 3
local PARA, REGRESA, DE_VUELTA = 0.6, 3, 30
local function rueda(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local dura = GIRA + (if furia then PARA + REGRESA else 0)
	recuerda(m, "JefeAutomata", PREPARA + dura)
	Tacticas.irA(m, CENTRO, 1.1)
	local va = objetivo(m, pos) - CENTRO
	local lado, sentido = volado(), volado()
	local hueco = girado(if va.Magnitude > 1 then va.Unit else m.mira, lado * 65) -- a un paso de ti, no donde ya estás
	local aspas: { Tacticas.Aspa } = {}
	for i = 1, 5 do
		aspas[i] = { a = i * 60, vel = sentido * VUELTA, tramos = { { 6, LARGA } }, alto = 14, tono = LUZ }
	end
	anunciar(m, "rueda", PREPARA, { dura = dura, sentido = sentido, para = if furia then GIRA else nil, dir = hueco })
	Tacticas.voltear(m, PREPARA)
	Tacticas.aspas(m, {
		pos = CENTRO, dir = hueco, aspas = aspas, aviso = PREPARA, dura = dura, dano = m.info.dano * D.rueda, efecto = nil,
		regreso = if furia then { en = GIRA, para = PARA, vel = -DE_VUELTA / VUELTA, bajo = true } else nil,
	})
	for i = 1, math.floor(dura / LATE) do
		luego(m, PREPARA + i * LATE - 0.4, function()
			Tacticas.ondaCuadrada(m, CENTRO, 3, 17, 15, m.info.dano * D.latido, LUZ)
		end)
	end
	luego(m, PREPARA + dura, function()
		anunciar(m, "rendido", RENDIDO)
		Tacticas.abrir(m, RENDIDO)
	end)
	return PREPARA + dura, RENDIDO
end

-- ===== El filo de Alba ===== : tres espadas de luz cortan carriles hacia ti; enseguida otros tres, atravesados. Se cabe entre ellos.
-- Enfurecido, la sombra corta otra vez, en diagonal.
local CORTA, LARGO, ANCHO, ENTRE, SIGUE = 1, 76, 8, 17, 0.75
local function corte(m: Enemigo, centro: Vector3, dir: Vector3, color: string)
	local una = {}
	for i = -1, 1 do
		Tacticas.banda(m, {
			pos = centro + derecha(dir) * i * ENTRE - dir * LARGO / 2, dir = dir, largo = LARGO, ancho = ANCHO, aviso = CORTA, tono = color, que = "espada", bajo = color == SOMBRA,
			dano = m.info.dano * D.filo, efecto = nil, una = una,
		})
	end
end
local function filo(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	recuerda(m, "JefeAlba", CORTA + SIGUE * 2)
	local dir = hacia(m, pos)
	m.mira = dir
	anunciar(m, "filo", CORTA, { sigue = SIGUE, cortes = if furia then 3 else 2 })
	corte(m, plano(pos), dir, LUZ)
	luego(m, SIGUE, function()
		corte(m, objetivo(m, pos), derecha(dir), LUZ)
	end)
	if furia then
		luego(m, SIGUE * 2, function()
			corte(m, objetivo(m, pos), girado(dir, volado() * 45), SOMBRA)
		end)
	end
	return CORTA + SIGUE * (if furia then 2 else 1) + 0.4, 0
end

-- ===== La palmada del Señor de la Guerra ===== : dos manos te siguen, una a cada lado, se fijan y aplastan. Se quedan pegadas: lo que les
-- quites a ellas se lo quitas a él. Enfurecido, las de sombra aplastan otra vez, atravesadas.
local JUNTA, CLAVA, TRECHO, GROSOR, PEGADAS = 0.95, 0.6, 32, 9, 2.6
local pegadas: { [Entidad]: boolean } = {}
local function despegar()
	for e in pegadas do
		Combate.quitar(e)
	end
	table.clear(pegadas)
end
-- Algo suyo a lo que se le puede pegar. `recibe`: además de lo que ya le quita a él.
local function blanco(m: Enemigo, nombre: string, lugar: Vector3, radio: number, recibe: ((number) -> ())?): Entidad
	local jefe = m.info.jefe
	local vive = { si = true }
	local e = Combate.nueva({
		nombre = nombre, jugador = nil, radio = radio, pesado = true, jefe = m.tipo, arena = if jefe then jefe.zona else nil,
		posicion = function()
			return if vive.si and m.vivo then V(lugar.X, m.casa.Y + 3.5, lugar.Z) else nil
		end,
		elemento = function()
			return m.info.elemento
		end,
		arma = function()
			return nil
		end,
		quitarVida = function(cantidad, atacante, familia, con)
			m.entidad.quitarVida(cantidad, atacante, familia, con)
			if m.vivo and recibe then
				recibe(cantidad)
			end
		end,
		curar = function() end,
	})
	return e
end
local function aplasta(m: Enemigo, fijo: Vector3, dir: Vector3, color: string)
	Tacticas.banda(m, {
		pos = fijo - dir * TRECHO / 2, dir = dir, largo = TRECHO, ancho = GROSOR, aviso = CLAVA, tono = color, que = "mano", bajo = color == SOMBRA,
		dano = m.info.dano * D.palma, efecto = "lento",
	})
end
local function palmada(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	recuerda(m, "JefeGuerra", JUNTA + CLAVA + PEGADAS)
	m.mira = hacia(m, pos)
	anunciar(m, "palmada", JUNTA + CLAVA, { mano = "M", sigue = JUNTA, eco = if furia then ECO else nil, pegadas = PEGADAS })
	Tacticas.voltear(m, JUNTA)
	Tacticas.seguir(m, pos, JUNTA, function(fijo)
		local lugar = enPlaza(fijo)
		m.mira = hacia(m, lugar)
		local dir = derecha(m.mira)
		Tacticas.apuntar(m, lugar, "M")
		aplasta(m, lugar, dir, LUZ)
		if furia then
			luego(m, ECO, function() -- donde estés ahora, y al través
				local otro = enPlaza(objetivo(m, pos))
				Tacticas.apuntar(m, otro, "N")
				aplasta(m, otro, girado(dir, 90), SOMBRA)
			end)
		end
		luego(m, CLAVA, function()
			local e = blanco(m, "Manos", lugar, 5)
			e.abierto = math.huge
			pegadas[e] = true
			luego(m, PEGADAS, function()
				if pegadas[e] then
					pegadas[e] = nil
					Combate.quitar(e)
				end
			end)
			Tacticas.abrir(m, PEGADAS)
		end)
	end, "M")
	return JUNTA + CLAVA, PEGADAS
end

-- ===== La mirada del Faraón ===== : la máscara crece y abre los ojos; quien la esté viendo queda marcado. Hay que darle la espalda, o
-- meterse detrás de algo. Enfurecido, otra máscara, de sombra, abre los ojos a tu espalda.
local ABRE, VE, ENTRE_OJOS = 1.6, 0.45, 1.25
local function loVe(b: Entidad, rostro: Vector3): boolean
	local j, p = b.jugador, b.posicion()
	local c = if j then j.Character else nil
	local r = if c then c:FindFirstChild("HumanoidRootPart") else nil
	if not p or not r or not r:IsA("BasePart") then
		return false
	end
	local va = plano(rostro - p)
	if va.Magnitude < 1 then
		return true
	end
	return plano(r.CFrame.LookVector):Dot(va.Unit) > 0.25 and Combate.despejado(p, va.Unit, va.Magnitude) >= va.Magnitude
end
local function ojos(m: Enemigo, rostro: Vector3, aviso: number)
	local vistos: { [Entidad]: boolean } = {}
	for i = 0, 2 do -- media mirada: no basta con voltearse un instante
		luego(m, aviso + i * VE / 2, function()
			for _, b in Tacticas.presentes(m) do
				luego(m, Tacticas.tarda(m, b), function()
					if not vistos[b] and loVe(b, rostro) then
						vistos[b] = true
						Combate.golpear(m.entidad, b, m.info.dano * D.mirada, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = "lento", duracion = 2, centro = rostro })
					end
				end)
			end
		end)
	end
end
local function mirada(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	recuerda(m, "JefeFaraon", ABRE + VE + (if furia then ENTRE_OJOS else 0))
	if furia then
		explicar(m, "espalda", "🎭 ¡Ahora hay otra máscara detrás de ti: voltéate a tiempo!")
	else
		explicar(m, "mirada", "🎭 ¡No mires la máscara! Dale la espalda antes de que abra los ojos")
	end
	local dir = hacia(m, pos)
	m.mira = dir
	local rostro = plano(m.pos) + dir * 13
	local rostros = { { pos = rostro, dir = dir, aviso = ABRE / m.ritmo, tono = LUZ } }
	ojos(m, rostro, ABRE)
	if furia then
		local otro = enPlaza(plano(pos) + dir * 26)
		table.insert(rostros, { pos = otro, dir = -dir, aviso = (ABRE + ENTRE_OJOS) / m.ritmo, tono = SOMBRA })
		ojos(m, otro, ABRE + ENTRE_OJOS)
	end
	anunciar(m, "mirada", ABRE, { ve = VE, otra = if furia then ENTRE_OJOS else nil })
	Tacticas.efecto(m, "mirada", rostro, { rostros = rostros, ve = VE })
	return ABRE + VE + (if furia then ENTRE_OJOS else 0) + 0.3, 0
end

-- ===== El llanto del Leviatán ===== : enseña su cara triste y el mar cruza la plaza de orilla a orilla, en olas con dos huecos.
-- Enfurecido vienen de dos lados a la vez.
local LLORA, OLAS, CADA_OLA, HUECO, CORREN = 1.3, 3, 1.7, 12, 36
local function ola(m: Enemigo, pos: Vector3, dir: Vector3, aviso: number)
	local suyo, lado = (objetivo(m, pos) - CENTRO):Dot(derecha(dir)), volado()
	local huecos: { { number } } = {}
	for _, x in { suyo + lado * azar:NextNumber(11, 16), suyo - lado * azar:NextNumber(24, 36) } do -- a los lados de alguien, no donde está
		local medio = math.clamp(x, -64, 64)
		table.insert(huecos, { medio - HUECO / 2, medio + HUECO / 2 })
	end
	Tacticas.muro(m, {
		pos = CENTRO - dir * 76, dir = dir, ancho = 152, huecos = huecos, recorre = 150, vel = CORREN, alto = 9, aviso = aviso, tono = "MAREA", mar = true, recta = true,
		dano = m.info.dano * D.ola, efecto = "empujar", empuja = 60, salva = tapa(m, dir),
	})
end
local function llanto(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local tandas = if furia then 2 else OLAS
	local dura = LLORA + (tandas - 1) * CADA_OLA * (if furia then 1.5 else 1)
	recuerda(m, "JefeLeviatan", dura + 1)
	m.mira = hacia(m, pos)
	local de = V(0, 0, 1) -- la primera sale del trono
	anunciar(m, "llanto", LLORA, { dura = dura, olas = tandas })
	for i = 1, tandas do
		luego(m, dura - LLORA - (tandas - i) * CADA_OLA * (if furia then 1.5 else 1), function()
			local dir = if furia then girado(de, (i - 1) * 180) else de
			ola(m, pos, dir, LLORA)
			if furia then
				ola(m, pos, derecha(dir), LLORA)
			end
		end)
	end
	return dura + 1.6, 0
end

-- ===== Juicio ===== (enfurecido): la raya de mármol parte la plaza en dos, luz y sombra, y las dos mitades revientan por turnos. Cruza la
-- raya. Acaba vacío.
local PARTE, TURNOS, CAIDO = 1.6, { 1.6, 1.05, 0.95, 0.85 }, 3
local callado = 0 -- hasta cuándo no dispara saetas: en los ataques que ya llenan la plaza
local function juicio(m: Enemigo, pos: Vector3): (number, number)
	Tacticas.irA(m, CENTRO + V(0, 0, -30), 1.2)
	m.mira = V(0, 0, 1)
	local lado = if objetivo(m, pos).X >= CENTRO.X then 1 else -1 -- la primera es la tuya
	anunciar(m, "juicio", PARTE, { lado = lado, turnos = TURNOS })
	local t = 0
	for i, aviso in TURNOS do
		local luz = i % 2 == 1
		luego(m, t, function()
			Tacticas.banda(m, {
				pos = CENTRO + V(38 * (if luz then lado else -lado), 0, -76), dir = V(0, 0, 1), largo = 152, ancho = 76, aviso = aviso, tono = if luz then LUZ else SOMBRA, que = "juicio", bajo = not luz,
				dano = m.info.dano * D.juicio, efecto = nil,
			})
		end)
		t += aviso
	end
	callado = os.clock() + t / m.ritmo
	luego(m, t + 0.2, function()
		anunciar(m, "rendido", CAIDO)
		Tacticas.abrir(m, CAIDO)
	end)
	return t + 0.2, CAIDO
end

-- ===== La constelación del Fénix ===== (enfurecido): caen siete estrellas en forma de pájaro y luego revienta el trazo que las une.
-- Enseguida otra, de sombra.
local BAJAN, TRAZA, OTRA = 1.05, 0.9, 1.7
local PAJARO = { V(-38, 0, -2), V(-25, 0, -16), V(-11, 0, -7), V(0, 0, 0), V(11, 0, -7), V(25, 0, -16), V(38, 0, -2) }
local function pajaro(m: Enemigo, c: Vector3, dir: Vector3, color: string)
	local una, puntos = {}, {}
	for i, x in PAJARO do
		local a = enPlaza(c + derecha(dir) * x.X + dir * x.Z)
		puntos[i] = a
		Tacticas.cuadroAvisado(m, a, 3.5, BAJAN + i * 0.08, m.info.dano * D.estrella, nil, { color = color, que = "estrella", bajo = color == SOMBRA })
	end
	luego(m, BAJAN, function()
		for i = 2, #puntos do
			local de, va = puntos[i - 1], puntos[i] - puntos[i - 1]
			if va.Magnitude > 4 then
				Tacticas.banda(m, { pos = de, dir = va.Unit, largo = va.Magnitude, ancho = 7, aviso = TRAZA, tono = color, que = "lazo", bajo = color == SOMBRA, dano = m.info.dano * D.lazo, efecto = nil, una = una })
			end
		end
	end)
end
local function constelacion(m: Enemigo, pos: Vector3): (number, number)
	recuerda(m, "JefeFenix", BAJAN + TRAZA + OTRA)
	local dir = hacia(m, pos)
	m.mira = dir
	anunciar(m, "constelacion", BAJAN, { traza = TRAZA, otra = OTRA })
	pajaro(m, objetivo(m, pos), dir, LUZ)
	luego(m, OTRA, function()
		local p = objetivo(m, pos)
		pajaro(m, p, -hacia(m, p), SOMBRA)
	end)
	return OTRA + BAJAN + TRAZA + 0.3, 0
end

-- ===== La semilla del Dragón ===== (enfurecido): clava lejos de ti un cristal de jade que late y, si madura, lo cura. Él sigue peleando.
-- Si lo rompes, lo que esté haciendo se corta y queda aturdido.
local SIEMBRA, APARTE, AGUANTA, CADA_LATIDO, MADURA, CURA, ROTO = 1, 32, 0.022, 1.5, 9, 0.04, 3.2
local tumbar: (m: Enemigo, segundos: number, gesto: string) -> ()
local cristal: Entidad? = nil
local function arrancar()
	local e = cristal
	if e then
		cristal = nil
		Combate.quitar(e)
	end
end
local function semilla(m: Enemigo, pos: Vector3): (number, number)
	recuerda(m, "JefeDragon", SIEMBRA + MADURA)
	explicar(m, "semilla", "💎 ¡Rompe el cristal de jade antes de que madure, o él se cura!")
	arrancar()
	m.mira = hacia(m, pos)
	local lugar, cuanto = enRaya(enPlaza(plano(m.pos) - m.mira * APARTE, 60)), -1
	local desde, suyo = plano(pos), plano(m.pos)
	for i = 0, 7 do
		local a = enRaya(enPlaza(suyo + girado(m.mira, i * 45 + 22) * APARTE, 60))
		local va = a - desde
		local d = va.Magnitude
		if d > 1 then -- lejos, pero no detrás de él: que se vea dónde nació
			local f = math.clamp((suyo - desde):Dot(va.Unit), 0, d)
			if (desde + va.Unit * f - suyo).Magnitude < 15 then
				d *= 0.5
			end
		end
		if d > cuanto and (a - plano(m.pos)).Magnitude > 20 and not ocupado(m, a) then
			lugar, cuanto = a, d
		end
	end
	anunciar(m, "semilla", SIEMBRA, { lugar = lugar })
	Tacticas.cuadroAvisado(m, lugar, 6, SIEMBRA, m.info.dano * D.brote, "empujar", { color = "JADE", que = "semilla" })
	luego(m, SIEMBRA, function()
		local p = plantar(m, "CristalJadeDios", lugar, V(6, 12, 6), MADURA)
		if not p then
			return
		end
		local suyo: BasePart = p
		local entera = m.vidaMax * AGUANTA
		local queda, t, late = entera, 0, CADA_LATIDO * 0.6
		local e = blanco(m, "Cristal", lugar, 3.5, function(cantidad)
			queda -= cantidad
			suyo:SetAttribute("Entero", math.clamp(queda / entera, 0, 1))
			if queda <= 0 and cristal then
				arrancar()
				tumbar(m, ROTO, "aturdido")
			end
		end)
		cristal = e
		suyo:SetAttribute("Entero", 1)
		mientras(m, function(dt)
			if cristal ~= e then
				return false
			end
			t += dt
			late += dt
			if late >= CADA_LATIDO then
				late = 0
				Tacticas.ondaCuadrada(m, lugar, 3, 24, 20, m.info.dano * D.latido, "JADE")
			end
			if t < MADURA then
				return true
			end
			arrancar()
			quitar(suyo)
			m.vida = math.min(m.vidaMax, m.vida + m.vidaMax * CURA)
			m.raiz:SetAttribute("Vida", math.ceil(m.vida))
			Combate.efecto("cura", lugar, { pos = lugar, raiz = m.raiz, tono = "JADE" })
			return false
		end)
	end)
	return SIEMBRA + 0.4, 0
end

-- ===== Medias lunas ===== (enfurecido): dos rayos de luz a trazos y dos de sombra a ras del piso giran al revés unos de otros. Los
-- dorados te pasan por un hueco; los violetas se saltan. Donde se cruzan hay que hacer las dos cosas.
local ALISTA, CRUZAN, LUNA = 1.4, 5.4, 33
local TRAZOS = { { 8, 19 }, { 27, 38 }, { 46, 57 }, { 65, 76 } }
local function lunas(m: Enemigo, pos: Vector3): (number, number)
	Tacticas.irA(m, CENTRO, 1.1)
	local va = objetivo(m, pos) - CENTRO
	local dir = if va.Magnitude > 1 then va.Unit else m.mira
	local sentido = volado()
	local aspas: { Tacticas.Aspa } = {}
	for i = 0, 1 do
		table.insert(aspas, { a = -sentido * 80 + i * 180, vel = sentido * LUNA, tramos = TRAZOS, alto = 14, tono = LUZ })
		table.insert(aspas, { a = sentido * 80 + i * 180, vel = -sentido * LUNA, tramos = { { 8, 76 } }, alto = 4.9, tono = SOMBRA })
	end
	anunciar(m, "lunas", ALISTA, { dura = CRUZAN, sentido = sentido, dir = dir })
	Tacticas.voltear(m, ALISTA)
	Tacticas.aspas(m, { pos = CENTRO, dir = dir, aspas = aspas, aviso = ALISTA, dura = CRUZAN, dano = m.info.dano * D.luna, efecto = nil })
	return ALISTA + CRUZAN + 0.2, 0
end

-- ===== Las saetas ===== : entre ataque y ataque, y también en medio, señala a alguien y le dispara. Enfurecido, su sombra dispara después.
local CADA_SAETA, SALE, LARGO_SAETA, ATRAS = 2.6, 0.9, 52, 0.55
local function tregua(m: Enemigo): boolean -- rendido, cubierto o transformándose: ese rato es de quien pelea
	local ahora = os.clock()
	return (m.entidad.abierto or 0) > ahora or (m.entidad.cerrado or 0) > ahora or m.entidad.invulnerable > ahora or callado > ahora
end
local function saeta(m: Enemigo, color: string)
	local p = Tacticas.alguien(m)
	if p and not tregua(m) then
		local dir = hacia(m, p)
		anunciar(m, "saeta", SALE, { dir = dir, sombra = color == SOMBRA })
		Tacticas.banda(m, {
			pos = plano(m.pos) + dir * 6, dir = dir, largo = LARGO_SAETA, ancho = 7, aviso = SALE, tono = color, que = "saeta", bajo = color == SOMBRA,
			dano = m.info.dano * D.saeta, efecto = nil, salva = tapa(m, dir),
		})
	end
end
local function saetas(m: Enemigo)
	local t = -(m.respiro or 0)
	mientras(m, function(dt)
		t += if tregua(m) then 0 else dt
		if t >= CADA_SAETA then
			t = 0
			saeta(m, LUZ)
			if m.fase == 2 then
				luego(m, ATRAS, function()
					saeta(m, SOMBRA)
				end)
			end
		end
		return true
	end, true)
end

-- ===== Cortarlo =====
local ultimo: (m: Enemigo) -> ()
local ULTIMO = 0.12 -- con esta parte de su vida junta los ocho recuerdos
local acabado = false -- ya lo hizo en esta pelea
-- Lo que corre toda la pelea. Se vuelve a encender cada vez que algo la corta.
local function siempre(m: Enemigo)
	saetas(m)
	mientras(m, function()
		if not acabado and m.fase == 2 and m.vida <= m.vidaMax * ULTIMO and os.clock() >= m.entidad.invulnerable then
			acabado = true
			ultimo(m)
		end
		return not acabado
	end)
end
local function limpiar() -- que no quede nada a medias
	despegar()
	arrancar()
	for p in plantadas do
		p:Destroy()
	end
	table.clear(plantadas)
	callado = 0
end
-- Lo que estuviera haciendo se corta: los golpes que faltaban ya no llegan.
local function cortar(m: Enemigo)
	m.pelea += 1
	limpiar()
	Combate.efecto("corta", m.pos, { raiz = m.raiz })
	siempre(m)
end
function tumbar(m: Enemigo, segundos: number, gesto: string)
	cortar(m)
	anunciar(m, gesto, segundos)
	Tacticas.abrir(m, segundos)
	m.ocupado = Tacticas.ahora(m) + segundos + 0.3
	m.listo = m.ocupado + 0.3
end

-- ===== El último recuerdo ===== : se cubre en medio de la plaza; los ocho pedestales se encienden uno por uno y cada uno te dispara; al final,
-- los ocho a la vez. Quien aguanta lo encuentra vacío.
local JUNTAN, CADA_SELLO, APUNTA, TODOS, CORONA, VACIO = 1.4, 0.6, 1.05, 1.6, 20, 6
local function dispara(m: Enemigo, i: number, a: Vector3, aviso: number, veces: number, una: any)
	local x = EscenarioAtrio.Pedestales[i]
	local sale = CENTRO + V(x[1], 0, x[2])
	local va = plano(a) - sale
	if va.Magnitude > 1 then
		Tacticas.banda(m, {
			pos = sale, dir = va.Unit, largo = 150, ancho = 8, aviso = aviso, tono = Config.Sellos[i].tono, que = "sello", dano = m.info.dano * veces, efecto = nil, una = una, salva = tapa(m, va.Unit),
		})
	end
end
function ultimo(m: Enemigo)
	cortar(m)
	local todos = JUNTAN + #Config.Sellos * CADA_SELLO + 0.5 -- cuándo avisan los ocho juntos
	local dura = todos + TODOS + 0.2
	m.ocupado = Tacticas.ahora(m) + dura + VACIO + 0.3
	m.listo = m.ocupado + 0.3
	Tacticas.cerrar(m, dura)
	anunciar(m, "recuerdo", dura, { junta = JUNTAN, cada = CADA_SELLO, todos = todos + TODOS })
	Tacticas.irA(m, CENTRO, JUNTAN * 0.9)
	Tacticas.voltear(m, dura)
	for i, s in Config.Sellos do
		luego(m, JUNTAN + (i - 1) * CADA_SELLO, function()
			recuerda(m, s.jefe, dura - JUNTAN - (i - 1) * CADA_SELLO)
			local p = Tacticas.alguien(m)
			if p then
				dispara(m, i, p, APUNTA, D.sello, nil)
			end
		end)
	end
	luego(m, todos, function()
		local una, p = {}, Tacticas.alguien(m)
		for i = 1, if p then #Config.Sellos else 0 do
			dispara(m, i, p or CENTRO, TODOS, D.ocho, una)
		end
		Tacticas.zonaAvisada(m, { tipo = "corona", pos = CENTRO, r0 = 0, r1 = CORONA, paso = 4, orden = "dentro" }, TODOS, m.info.dano * D.corona, "empujar", { tono = LUZ, una = una, que = "corona" })
	end)
	luego(m, dura, function()
		anunciar(m, "vacio", VACIO)
		Tacticas.abrir(m, VACIO)
	end)
end

-- ===== El orden ===== : cada ataque dice cuánto dura y cuánto queda después tendido; aquí se le suma (o se le quita) descanso.
type Suyo = (m: Enemigo, pos: Vector3, ahora: number, furia: boolean) -> (number, number)
local function turno(ataque: Suyo, descanso: number): Tacticas.Ataque
	return function(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
		local dura, tendido = ataque(m, pos, ahora, furia)
		m.ocupado = ahora + dura + tendido + descanso
	end
end
local CAMBIA, CAE_MASCARA, SE_PARTE, OSCURECE = 4, 0.8, 2, 3.2 -- cuánto tarda en transformarse; cuándo se le cae la máscara; cuándo se parte su disco; cuándo llega el eclipse
local Plan: Tacticas.Plan = {
	alerta = function(m: Enemigo, ahora: number)
		local _, pos = Tacticas.buscar(m)
		if pos then
			m.mira = hacia(m, pos)
		end
		acabado = false
		table.clear(dichos)
		m.raiz:SetAttribute("Despierto", true)
		limpiar()
		anunciar(m, "alerta", 1.6)
		m.ocupado = ahora + 2.6
		siempre(m)
		luego(m, 2.6, function()
			decir(m, "🌞 Mira qué pedestal se enciende: así pelea ese jefe")
		end)
	end,
	calma = { turno(bloques, -0.3), turno(rueda, -0.2), turno(filo, -0.3), turno(palmada, -0.2), turno(mirada, -0.3), turno(llanto, -0.3) },
	furia = {
		turno(juicio, -0.1), turno(constelacion, -0.15), turno(palmada, -0.1), turno(semilla, 0), turno(lunas, -0.1), turno(bloques, -0.15), turno(rueda, -0.1), turno(filo, -0.15),
		turno(mirada, -0.15), turno(llanto, -0.15),
	},
	cambio = function(m: Enemigo, ahora: number)
		limpiar()
		Tacticas.intocable(m, CAMBIA)
		m.ocupado = ahora + CAMBIA + 0.3
		anunciar(m, "fase", CAMBIA, { cae = CAE_MASCARA, parte = SE_PARTE, oscurece = OSCURECE })
		Tacticas.irA(m, enPlaza(m.pos, 24), 1)
		luego(m, CAE_MASCARA + 0.4, function()
			m.raiz:SetAttribute("Fase", 2)
		end)
		luego(m, SE_PARTE - 1, function()
			Tacticas.zonaAvisada(m, { tipo = "corona", pos = plano(m.pos), r0 = 0, r1 = 28, paso = 4, orden = "dentro" }, 1, m.info.dano * D.cambio, "empujar", { tono = LUZ, empuja = 90 })
		end)
		luego(m, OSCURECE, function()
			m.raiz:SetAttribute("Noche", true)
			decir(m, "🌘 Lo violeta es su sombra: va a ras del piso, ¡sáltalo!")
		end)
	end,
	vuelve = function(m: Enemigo)
		limpiar()
		acabado = false
		m.raiz:SetAttribute("Despierto", nil)
		m.raiz:SetAttribute("Noche", nil)
	end,
}
return Plan
