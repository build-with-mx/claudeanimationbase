--!strict
-- El Dragón de Jade. Cuatro patas y sesenta studs de largo: importa por dónde lo rodeas. Delante están las zarpas; lejos llega su aliento,
-- y sólo bajo su barbilla no quema; detrás, la maza de la cola. Siembra cristales que luego su propio fuego hace estallar.
-- A media vida se le rompe la piel de estatua: vuela, suelta dragones de luz, y su perla sale a cazarte… pero es su punto débil: si le
-- pegas bastante mientras anda suelta, él se desploma.
-- Su patio tiene cuatro campanas. Si le pegas a una encendida corta lo que esté haciendo y lo deja aturdido; luego duerme un rato, y él
-- se tapa los oídos otro. Enfurecido las maldice: doblan solas, y sólo se calla la que tú hayas dormido.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)
local Jugadores = require(script.Parent.Parent.Jugadores)
local Formas = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Formas"))

type Enemigo = Tacticas.Enemigo
type Entidad = Combate.Entidad
local anunciar, luego, mientras, plano, azar = Tacticas.anunciar, Tacticas.luego, Tacticas.mientras, Tacticas.plano, Tacticas.azar
local V = Vector3.new
-- Cuánto pega cada cosa, en veces su daño base.
local D = {
	garra = 0.95, ola = 0.77, manos = 0.98, cristal = 0.9, truena = 0.73, aliento = 1.02, arde = 0.28, cola = 0.97, maza = 1.04, onda = 0.57, salto = 1.02, perla = 0.9,
	rayos = 0.67, espiritu = 0.99, caida = 1.04, filas = 0.81, pluma = 0.71, campana = 0.54, pilar = 0.77, ruge = 0.82, farol = 0.62, atras = 0.66,
}
local CERCO = 50 -- hasta dónde se aparta él del centro
local PATIO = 70 -- hasta dónde caen sus golpes

local function tono(m: Enemigo): string -- su luz: jade, y violeta enfurecido
	return if m.raiz:GetAttribute("Fase") == 2 then "DRAGON" else "JADE"
end
local function girado(dir: Vector3, grados: number): Vector3 -- positivo, hacia su izquierda
	return CFrame.Angles(0, math.rad(grados), 0) * dir
end
local function derecha(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
local function enRaya(p: Vector3, paso: number?): Vector3
	local x = paso or 2
	return V(math.round(p.X / x) * x, 0, math.round(p.Z / x) * x)
end
local GORDO = 4 -- lado de los cuadritos de sus avisos largos: con menos de 4 eran demasiadas piezas para un celular
local function volado(): number -- 1 o -1
	return if azar:NextNumber() < 0.5 then 1 else -1
end
-- El punto más cercano a `p` que queda a no más de `radio` del centro del patio.
local function enPatio(m: Enemigo, p: Vector3, radio: number): Vector3
	local c = plano(m.casa)
	local d = plano(p) - c
	return if d.Magnitude > radio then c + d.Unit * radio else c + d
end
local function llevar(m: Enemigo, a: Vector3)
	m.pos = V(a.X, m.casa.Y, a.Z)
end
local function tarda(b: Entidad): number -- lo que tarda en llegarle a cada quien (igual que en Tacticas)
	local j = b.jugador
	return if j then math.clamp(j:GetNetworkPing(), 0, 0.25) else 0
end
-- Quiénes pelean en su patio.
local function presentes(m: Enemigo): { Entidad }
	local lista: { Entidad } = {}
	for b in Combate.entidades do
		local j = b.jugador
		if j and Tacticas.valido(m, j) then
			table.insert(lista, b)
		end
	end
	return lista
end
local function alguien(m: Enemigo): Vector3?
	local lista = presentes(m)
	return if #lista > 0 then lista[azar:NextInteger(1, #lista)].posicion() else nil
end
-- Él se mueve solo hasta `a` en `seg` segundos.
local function irA(m: Enemigo, a: Vector3, seg: number)
	local de, t = plano(m.pos), 0
	mientras(m, function(dt)
		t += dt
		local f = math.clamp(t / seg, 0, 1)
		llevar(m, de:Lerp(plano(a), f * f * (3 - 2 * f)))
		return t < seg
	end)
end
-- Da unos pasos hacia `dir`, sin atravesar nada; contesta dónde va a quedar.
local function avanza(m: Enemigo, dir: Vector3, cuanto: number, seg: number): Vector3
	local de, radio = plano(m.pos), m.info.radio
	local libre = Combate.despejado(de + V(0, m.casa.Y + 2.5, 0), dir, cuanto + radio) - radio
	local a = enPatio(m, de + dir * math.clamp(cuanto, 0, math.clamp(libre, 0, 18)), CERCO)
	irA(m, a, seg)
	return a
end
-- Voltea poco a poco durante `seg` segundos: de frente a quien persigue o, con `espalda`, enseñándole la cola.
local function voltear(m: Enemigo, seg: number, espalda: boolean?)
	local t = 0
	mientras(m, function(dt)
		t += dt
		local _, p = Tacticas.buscar(m)
		if p then
			local a = Tacticas.haciaJugador(m, p) * (if espalda then -1 else 1)
			local va = m.mira:Lerp(a, 1 - math.exp(-9 * dt))
			m.mira = if va.Magnitude > 0.1 then va.Unit else derecha(a)
		end
		return t < seg
	end)
end
local function girar(m: Enemigo, grados: number, seg: number)
	local de, t = m.mira, 0
	mientras(m, function(dt)
		t += dt
		local f = math.clamp(t / seg, 0, 1)
		m.mira = girado(de, grados * f * f * (3 - 2 * f))
		return t < seg
	end)
end
-- Lo que tapa: cualquier cosa más alta que tú entre ese lugar y de donde viene el golpe.
local function tapa(m: Enemigo, viene: (Vector3) -> Vector3): (Vector3) -> boolean
	return function(p)
		local va = viene(p)
		return workspace:Raycast(V(p.X, m.casa.Y + 5.5, p.Z), -va.Unit * math.min(va.Magnitude, 16), Combate.rayos) ~= nil
	end
end
-- Algo corre por una forma desde su punto, a `vel` studs por segundo, y le pega una vez a quien encuentre dentro. `mide`: su largo.
local function corre(m: Enemigo, f: Formas.Forma, aviso: number, vel: number, mide: number, veces: number, efecto: any, tocados: { [Entidad]: boolean })
	local base, dir, largo = f.pos, f.dir or V(0, 0, 1), f.largo or 20
	local t = -aviso
	mientras(m, function(dt)
		t += dt
		for _, b in if t > 0 then presentes(m) else {} do
			local p = if tocados[b] then nil else b.posicion()
			if p and Formas.dentro(f, p) then
				local va, a = vel * (t - tarda(b)), (plano(p) - base):Dot(dir)
				if va > 0 and a <= va + 1 and a >= va - mide - vel * dt then
					tocados[b] = true
					Combate.golpear(m.entidad, b, m.info.dano * veces, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = efecto, duracion = 0.8, centro = base })
				end
			end
		end
		return vel * (t - 0.25) < largo + mide
	end)
end

-- ===== Su cuerpo ===== : se le puede pegar en todo lo largo, hasta la punta de lo que tenga tendido.
local DELANTE, ATRAS, AGACHADO = 14, 20, 25
local frente = DELANTE -- hasta dónde llega por delante: más, con la cabeza en el piso
local clavada: Vector3? = nil -- dónde tiene hundida la maza
local vuela = false
-- Tirado, cansado, clavado o transformándose: ese rato es de quien pelea, y ni sus faroles ni sus campanas se meten.
local function tregua(m: Enemigo): boolean
	local ahora = os.clock()
	return (m.entidad.abierto or 0) > ahora or m.entidad.invulnerable > ahora
end
local function suCuerpo(m: Enemigo)
	mientras(m, function()
		if vuela then
			m.entidad.cuerpo = nil
			return true
		end
		local dentro = enPatio(m, m.pos, CERCO + 6)
		if (dentro - plano(m.pos)).Magnitude > 0.05 then
			llevar(m, dentro)
		end
		local c = V(m.pos.X, m.casa.Y + 3, m.pos.Z)
		m.entidad.cuerpo = { c + m.mira * frente, c, if clavada then V(clavada.X, c.Y, clavada.Z) else c - m.mira * ATRAS }
		return true
	end)
end

-- ===== Zarpazos ===== : una mano barre un lado, la otra el otro y suelta su filo volando; remata con las dos a la vez. Enfurecido, del
-- remate salen otros tres filos.
local ZARPA, OTRA, ALCANZA, ABRE, LADEA = 0.75, 0.6, 30, 110, 35
local REMATA, MANOS = 0.65, 10
local FILO, VUELO = 62, 55 -- hasta dónde vuela el filo, y qué tan rápido
local function filo(m: Enemigo, base: Vector3, dir: Vector3, ancho: number, aviso: number)
	local sale = base + dir * 20
	Combate.efecto("zona", sale, { forma = { tipo = "carril", pos = sale, dir = dir, largo = FILO, ancho = ancho + 2, orden = "dentro", paso = GORDO }, dur = aviso, tono = tono(m) })
	luego(m, aviso, function()
		Tacticas.muro(m, {
			pos = sale, dir = dir, ancho = ancho, huecos = {}, recorre = FILO, vel = VUELO, alto = 8, aviso = 0, tono = tono(m), dano = m.info.dano * D.ola, efecto = "empujar", empuja = 60, luz = true,
			salva = tapa(m, function()
				return dir * 16
			end),
		})
	end)
end
local function zarpazo(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local lado = volado() -- con qué mano empieza: 1, la izquierda
	local base = avanza(m, dir, plano(pos - m.pos).Magnitude - 17, ZARPA * 0.85)
	local function mano(l: number, aviso: number)
		Tacticas.zonaAvisada(m, { tipo = "abanico", pos = base, dir = girado(dir, l * LADEA), r0 = 0, r1 = ALCANZA, angulo = ABRE, orden = if l > 0 then "izquierda" else "derecha" }, aviso, m.info.dano * D.garra, "empujar", { tono = tono(m) })
	end
	local function hacia(): Vector3 -- a dónde estés ahora, mientras no sea a su espalda
		local _, p = Tacticas.buscar(m)
		local va = plano((p or pos) - base)
		return if va.Magnitude > 4 and va.Unit:Dot(dir) > 0.3 then va.Unit else dir
	end
	anunciar(m, "zarpazo", ZARPA, { lado = lado, otra = OTRA, remata = REMATA })
	mano(lado, ZARPA)
	luego(m, ZARPA, function()
		mano(-lado, OTRA)
		filo(m, base, hacia(), 18, OTRA)
	end)
	luego(m, ZARPA + OTRA, function()
		local va = hacia()
		m.mira = va
		Tacticas.cuadroAvisado(m, enRaya(base + va * 14), MANOS, REMATA, m.info.dano * D.manos, "empujar", { color = tono(m) })
		for i = -1, if furia then 1 else -2 do
			filo(m, base, girado(va, i * 30), 13, REMATA)
		end
	end)
	return ZARPA + OTRA + REMATA + 0.45, 0
end

-- ===== Cristales ===== : pisa y brotan en filas que corren hacia ti; pisa otra vez, y más. Se quedan clavados: al rato truenan, o antes si
-- los toca su aliento.
local PISA, PISA_OTRA, FILA, BROTAN, GROSOR = 0.9, 0.75, 66, 60, 7
local QUEDAN, TRUENA, TRONIDO = 6.5, 0.7, 11 -- cuánto se quedan; cuánto parpadean antes de tronar; qué tan ancho truenan
type Fila = { id: number, pos: Vector3, dir: Vector3 }
local filas: { Fila } = {}
local serie = 0
local function truena(m: Enemigo, f: Fila, una: any)
	local i = table.find(filas, f)
	if not i then
		return
	end
	table.remove(filas, i)
	Combate.efecto("rompe", f.pos, { id = f.id, dur = TRUENA })
	Tacticas.zonaAvisada(m, { tipo = "carril", pos = f.pos, dir = f.dir, largo = FILA, ancho = TRONIDO, orden = "dentro", paso = GORDO }, TRUENA, m.info.dano * D.truena, nil, { una = una, tono = tono(m) })
end
local function siembra(m: Enemigo, sale: Vector3, dir: Vector3, largo: number, aviso: number, queda: number): Fila
	serie += 1
	local f = { id = serie, pos = sale, dir = dir }
	Combate.efecto("cristales", sale, { id = f.id, pos = sale, dir = dir, largo = largo, vel = BROTAN, aviso = aviso, queda = queda, tono = tono(m) })
	return f
end
local function tanda(m: Enemigo, dir: Vector3, n: number, abre: number, aviso: number)
	local tocados, una = {}, {}
	local nuevas: { Fila } = {}
	m.mira = dir
	for i = 1, n do
		local d = girado(dir, (i - (n + 1) / 2) * abre)
		local carril: Formas.Forma = { tipo = "carril", pos = plano(m.pos) + dir * 4 + d * 8, dir = d, largo = FILA, ancho = GROSOR, orden = "dentro", alto = 9, paso = GORDO }
		local f = siembra(m, carril.pos, d, FILA, aviso, QUEDAN)
		table.insert(filas, f)
		nuevas[i] = f
		Combate.efecto("zona", carril.pos, { forma = carril, dur = aviso, tono = tono(m) })
		corre(m, carril, aviso, BROTAN, 3, D.cristal, "elevar", tocados)
	end
	luego(m, aviso + QUEDAN, function()
		for _, f in nuevas do
			truena(m, f, una)
		end
	end)
end
local function cristales(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	anunciar(m, "cristales", PISA, { lado = volado(), otra = PISA_OTRA })
	tanda(m, Tacticas.haciaJugador(m, pos), if furia then 5 else 4, if furia then 22 else 26, PISA)
	luego(m, PISA + 0.1, function() -- y con la otra pata, a donde estés ahora
		local _, p = Tacticas.buscar(m)
		tanda(m, Tacticas.haciaJugador(m, p or pos), if furia then 4 else 3, 22, PISA_OTRA)
	end)
	return PISA + 0.1 + PISA_OTRA + 0.5, 0
end

-- ===== Aliento ===== : agacha el cuello, sopla y barre medio patio; lo que toca queda ardiendo. Se salva quien se mete bajo su
-- barbilla o detrás de un pilar. Acaba jadeando, con la cabeza en el piso. Enfurecido lo regresa.
local INHALA, SOPLA, REGRESO, DESDE, HASTA, MEDIO_PATIO, ARDE, JADEA = 1.1, 1.5, 0.6, 18, 62, 104, 3, 1.7
local TROZOS = 5
local function aliento(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local base, lado, veces = plano(m.pos), volado(), if furia then 2 else 1
	anunciar(m, "aliento", INHALA, { sentido = lado, sopla = SOPLA, angulo = MEDIO_PATIO, veces = veces, regreso = REGRESO, desde = DESDE, hasta = HASTA, jadea = JADEA })
	local t = 0
	for i = 1, veces do
		local aviso, sentido = if i == 1 then INHALA else REGRESO, if i == 1 then lado else -lado
		luego(m, t, function()
			Tacticas.barrido(m, {
				pos = base, dir = dir, angulo = MEDIO_PATIO, r0 = DESDE, r1 = HASTA, aviso = aviso, dura = SOPLA, sentido = sentido, tono = tono(m), alto = 14, dano = m.info.dano * D.aliento, efecto = nil,
				salva = tapa(m, function(x)
					return plano(x) - base
				end),
			})
			for k = 1, TROZOS do
				luego(m, aviso + SOPLA * k / TROZOS, function()
					local suyo = girado(dir, sentido * MEDIO_PATIO * (0.5 - (k - 0.5) / TROZOS))
					Tacticas.charco(m, { tipo = "abanico", pos = base, dir = suyo, r0 = DESDE, r1 = HASTA - 4, angulo = MEDIO_PATIO / TROZOS, alto = 4.6 }, ARDE, m.info.dano * D.arde, tono(m))
				end)
			end
			for _, f in filas do -- los cristales truenan cuando el fuego pasa por ellos
				local q = f.pos + f.dir * FILA / 2 - base
				local x = math.deg(math.atan2(q:Dot(derecha(dir)), q:Dot(dir))) * sentido + MEDIO_PATIO / 2
				if x > 0 and x < MEDIO_PATIO and q.Magnitude > 12 then
					luego(m, aviso + SOPLA * x / MEDIO_PATIO, function()
						truena(m, f, nil)
					end)
				end
			end
		end)
		t += aviso + SOPLA
	end
	luego(m, t, function()
		frente = AGACHADO
		Tacticas.abrir(m, JADEA)
		luego(m, JADEA, function()
			frente = DELANTE
		end)
	end)
	return t, JADEA
end

-- ===== Coletazo y mazazo ===== : gira y la cola pasa a ras del piso por un lado (se salta); luego la alza, te sigue y la clava.
local ENROSCA, BARRE, REGRESA, JUNTO, LEJOS, VUELTA = 1, 0.55, 0.65, 11, 43, 220
local SIGUE, CAE, MAZA, CLAVADA = 0.55, 0.6, 7, 1.9
local function coletazo(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local base, lado, veces = plano(m.pos), volado(), if furia then 2 else 1 -- lado 1: la cola sale por su derecha
	anunciar(m, "coletazo", ENROSCA, { lado = lado, veces = veces, barre = BARRE, regresa = REGRESA, mano = "C", sigue = SIGUE, cae = CAE, clavada = CLAVADA })
	local t = 0
	for i = 1, veces do
		local aviso, va = if i == 1 then ENROSCA else REGRESA, if i == 1 then lado else -lado
		luego(m, t, function()
			Tacticas.barrido(m, {
				pos = base, dir = girado(dir, -lado * (90 - (VUELTA - 180) / 2)), angulo = VUELTA, r0 = JUNTO, r1 = LEJOS, aviso = aviso, dura = BARRE, sentido = -va, tono = tono(m), dano = m.info.dano * D.cola, efecto = "empujar",
			})
		end)
		luego(m, t + aviso, function()
			girar(m, va * 180, BARRE)
		end)
		t += aviso + BARRE
	end
	luego(m, t, function()
		voltear(m, SIGUE, true)
		Tacticas.seguir(m, pos, SIGUE, function(fijo)
			local d = fijo - plano(m.pos)
			local hacia = if d.Magnitude > 1 then d.Unit else -m.mira
			local a = enRaya(enPatio(m, plano(m.pos) + hacia * math.clamp(d.Magnitude, 22, 38), PATIO))
			Tacticas.apuntar(m, a, "C")
			voltear(m, 0.3, true)
			Tacticas.cuadroAvisado(m, a, MAZA, CAE, m.info.dano * D.maza, nil, { color = tono(m) })
			luego(m, CAE, function()
				Tacticas.ondaCuadrada(m, a, MAZA, 42, 28, m.info.dano * D.onda, tono(m))
				clavada = a
				Tacticas.abrir(m, CLAVADA)
				luego(m, CLAVADA, function()
					clavada = nil
				end)
			end)
		end, "C")
	end)
	return t + SIGUE + CAE, CLAVADA
end

-- ===== Salto ===== : se agacha, te sigue con la mirada y te cae encima con las cuatro patas. Y otra vez.
local AGACHA, MIDE, BRINCA, PATAS = 1.25, 0.7, 0.5, 9
local function brinco(m: Enemigo, pos: Vector3, aviso: number)
	local mide = aviso - (AGACHA - MIDE)
	anunciar(m, "salto", aviso, { mano = "S", sigue = mide, brinca = BRINCA })
	voltear(m, mide)
	Tacticas.seguir(m, pos, mide, function(fijo)
		local de = plano(m.pos)
		local d = fijo - de
		local hacia = if d.Magnitude > 1 then d.Unit else m.mira
		local a = enRaya(enPatio(m, de + hacia * math.clamp(d.Magnitude, 8, 48), CERCO + 6))
		Tacticas.apuntar(m, a, "S")
		m.mira = hacia
		Tacticas.cuadroAvisado(m, a, PATAS, AGACHA - MIDE, m.info.dano * D.salto, "empujar", { color = tono(m) })
		luego(m, AGACHA - MIDE - BRINCA, function()
			irA(m, a - hacia * 5, BRINCA)
		end)
		luego(m, AGACHA - MIDE, function()
			Tacticas.ondaCuadrada(m, a, PATAS, 34, 28, m.info.dano * D.onda, tono(m))
		end)
	end, "S")
end
local function salto(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	brinco(m, pos, AGACHA)
	if furia then
		return AGACHA + 0.5, 0
	end
	luego(m, AGACHA + 0.35, function() -- en calma brinca dos veces
		local _, p = Tacticas.buscar(m)
		brinco(m, p or pos, AGACHA - 0.25)
	end)
	return AGACHA * 2 + 0.6, 0
end

-- ===== La perla cazadora ===== (enfurecido): sale de su pecho y te sigue, más lenta que tú; cada tanto se para y descarga una columna y
-- cuatro rayos en cruz. Mientras caza, él sigue peleando. Lo que le quites a ella se lo quitas a él, y de más: si le pegas bastante se
-- raja, y él se desploma.
local SUELTA, PERSIGUE, SE_PARA, DESCARGAS, COLUMNA, BRAZO = 0.8, 1.7, 0.65, 3, 4.5, 30
local RAJA, DESPLOME = 0.055, 4 -- qué parte de la vida de él hay que quitarle a ella en una cacería; cuánto se queda tirado
type Perla = { e: Entidad?, pos: Vector3, dano: number }
local perla: Perla? = nil
local tumbar: (m: Enemigo, segundos: number, gesto: string) -> ()
local function recoger(m: Enemigo)
	local p = perla
	if p then
		perla = nil
		if p.e then
			Combate.quitar(p.e)
		end
		m.raiz:SetAttribute("Caza", nil)
	end
end
local function cazadora(m: Enemigo, pos: Vector3): (number, number)
	recoger(m)
	m.mira = Tacticas.haciaJugador(m, pos)
	anunciar(m, "perla", SUELTA, { mano = "P" })
	luego(m, SUELTA * 0.6, function()
		local jefe = m.info.jefe
		local suya: Perla = { pos = plano(m.pos) + m.mira * 14, dano = 0 }
		perla = suya
		local e = Combate.nueva({
			nombre = "Perla", jugador = nil, radio = 4, pesado = true, arena = if jefe then jefe.zona else nil,
			posicion = function()
				return if perla == suya and m.vivo then suya.pos + V(0, m.casa.Y + 4.5, 0) else nil
			end,
			elemento = function()
				return m.info.elemento
			end,
			arma = function()
				return nil
			end,
			quitarVida = function(cantidad, atacante, familia, con)
				suya.dano += cantidad
				m.entidad.quitarVida(cantidad, atacante, familia, con)
				if m.vivo and perla == suya and suya.dano >= m.vidaMax * RAJA then
					tumbar(m, DESPLOME, "desplome")
				end
			end,
			curar = function() end,
		})
		e.abierto = math.huge
		suya.e = e
		m.raiz:SetAttribute("Caza", true)
		Tacticas.apuntar(m, suya.pos, "P")
		local t, manda, vel, van, parada = 0, 0, Vector3.zero, 0, false
		mientras(m, function(dt)
			if perla ~= suya then
				return false
			end
			t += dt
			manda += dt
			if t < PERSIGUE then
				local _, p = Tacticas.buscar(m)
				local va = if p then plano(p) - suya.pos else Vector3.zero
				vel = vel:Lerp(if va.Magnitude > 1 then va.Unit * (17 + van) else Vector3.zero, 1 - math.exp(-4 * dt))
				suya.pos = enPatio(m, suya.pos + vel * dt, PATIO)
			elseif not parada then -- se para: ahí descarga
				vel, parada = Vector3.zero, true
				local a = enRaya(suya.pos)
				suya.pos = a
				van += 1
				Tacticas.cuadroAvisado(m, a, COLUMNA, SE_PARA, m.info.dano * D.perla, nil, { color = tono(m), que = "columna" })
				local una = {}
				for _, x in if van == DESCARGAS then { 0, 45 } else { if van % 2 == 0 then 45 else 0 } do -- la última, en ocho
					Tacticas.zonaAvisada(m, { tipo = "cruz", pos = a, dir = girado(V(0, 0, 1), x), frente = BRAZO, lados = BRAZO, atras = BRAZO, ancho = 5, paso = 2 }, SE_PARA + 0.12, m.info.dano * D.rayos, nil, { tono = tono(m), una = una })
				end
			elseif t >= PERSIGUE + SE_PARA + 0.35 then
				t, parada = 0, false
				if van >= DESCARGAS then
					recoger(m)
					return false
				end
			end
			if manda >= 0.05 then
				manda = 0
				Tacticas.apuntar(m, suya.pos, "P")
			end
			return true
		end)
	end)
	return SUELTA + 0.2, 0
end

-- ===== El espíritu del dragón ===== (enfurecido): dos dragones de luz salen de su boca trenzándose. Se pasa por los ojos de la trenza, o
-- por fuera. Y enseguida otros dos, a donde estés entonces.
local EXHALA, CAMINO, CUERPO, SERPEA, TRENZA, NADA, MIDEN, OTROS = 1.15, 112, 10, 14, 64, 52, 24, 0.95
local function trenza(m: Enemigo, pos: Vector3)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local sale, tocados = plano(m.pos) + dir * 18, {}
	for i = 0, 1 do
		local f: Formas.Forma = { tipo = "sierpe", pos = sale, dir = dir, largo = CAMINO, ancho = CUERPO, onda = SERPEA, vuelta = TRENZA, fase = i * math.pi, alto = 9 }
		Combate.efecto("espiritu", sale, { forma = f, vel = NADA, aviso = EXHALA, mide = MIDEN, tono = tono(m) })
		corre(m, f, EXHALA, NADA, MIDEN, D.espiritu, "empujar", tocados)
	end
end
local function espiritu(m: Enemigo, pos: Vector3): (number, number)
	anunciar(m, "espiritu", EXHALA, { otros = OTROS })
	trenza(m, pos)
	luego(m, OTROS, function()
		local _, p = Tacticas.buscar(m)
		trenza(m, p or pos)
	end)
	return OTROS + EXHALA + 0.7, 0
end

-- ===== Caída del cielo ===== (enfurecido): despega, su sombra te sigue, se fija y cae a plomo: dos ondas que se saltan y cristales en
-- cruz. Se queda hundido: su descanso más largo.
local DESPEGA, SOMBRA, FIJA, PLOMO, OTRA_ONDA, HUNDIDO = 0.9, 1.5, 0.75, 12, 0.65, 3
local BROTE, BRAZOS = 0.6, 44
local function caida(m: Enemigo, pos: Vector3): (number, number)
	anunciar(m, "caida", DESPEGA, { mano = "V", sigue = SOMBRA, fija = FIJA, hundido = HUNDIDO, medio = PLOMO })
	m.entidad.invulnerable = os.clock() + DESPEGA + SOMBRA + FIJA
	luego(m, DESPEGA, function()
		vuela = true
		m.raiz:SetAttribute("Vuela", true)
		voltear(m, SOMBRA)
		local punto = plano(m.pos)
		local t = 0
		mientras(m, function(dt)
			t += dt
			local _, p = Tacticas.buscar(m)
			if p then
				punto = punto:Lerp(plano(p), 1 - math.exp(-7 * dt))
			end
			llevar(m, enPatio(m, punto, CERCO + 6))
			return t < SOMBRA
		end)
		Tacticas.seguir(m, pos, SOMBRA, function(fijo)
			local a = enRaya(enPatio(m, fijo, CERCO + 6), GORDO)
			Tacticas.apuntar(m, a, "V")
			irA(m, a, FIJA * 0.5)
			Tacticas.cuadroAvisado(m, a, PLOMO, FIJA, m.info.dano * D.caida, "elevar", { color = tono(m) })
			luego(m, FIJA, function()
				vuela = false
				m.raiz:SetAttribute("Vuela", nil)
				Tacticas.abrir(m, HUNDIDO)
				Tacticas.ondaCuadrada(m, a, PLOMO, 66, 30, m.info.dano * D.onda, tono(m))
				luego(m, OTRA_ONDA, function()
					Tacticas.ondaCuadrada(m, a, PLOMO, 66, 30, m.info.dano * D.onda, tono(m))
				end)
				local norte = girado(V(0, 0, 1), azar:NextInteger(0, 1) * 45)
				Tacticas.zonaAvisada(m, { tipo = "cruz", pos = a, dir = norte, frente = BRAZOS, lados = BRAZOS, atras = BRAZOS, ancho = 8, paso = GORDO }, BROTE, m.info.dano * D.filas, "elevar", { tono = tono(m) })
				for i = 0, 3 do
					local d = girado(norte, i * 90)
					siembra(m, a + d * 10, d, BRAZOS - 8, BROTE, 0.7)
				end
			end)
		end, "V")
	end)
	return DESPEGA + SOMBRA + FIJA, HUNDIDO
end

-- ===== Vendaval de plumas ===== (enfurecido): bate las alas: un viento que te aleja y cuatro filas de plumas con huecos. A su espalda, o
-- detrás de un pilar, no llega nada.
local ALAS, TANDAS, ENTRE, ANCHAS, VIENEN, HUECO, SOPLO = 1.2, 4, 0.8, 92, 40, 9, 8
local function vendaval(m: Enemigo, pos: Vector3): (number, number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local base = plano(m.pos)
	anunciar(m, "vendaval", ALAS, { tandas = TANDAS, entre = ENTRE })
	luego(m, ALAS * 0.7, function()
		Combate.efecto("corriente", base, { pos = base, dir = dir, radio = 124, ancho = ANCHAS, vel = SOPLO, gira = 0, dura = TANDAS * ENTRE + 1, raiz = m.raiz, tono = tono(m) })
	end)
	for i = 1, TANDAS do
		luego(m, (i - 1) * ENTRE, function()
			local _, p = Tacticas.buscar(m)
			local suyo, lado = (plano(p or pos) - base):Dot(derecha(dir)), volado()
			local huecos: { { number } } = {}
			for _, x in { suyo + lado * azar:NextNumber(8, 13), suyo - lado * azar:NextNumber(18, 26), suyo + lado * azar:NextNumber(30, 40) } do -- a los lados de alguien, no donde está
				table.insert(huecos, { x - HUECO / 2, x + HUECO / 2 })
			end
			Tacticas.muro(m, {
				pos = base + dir * 12, dir = dir, ancho = ANCHAS, huecos = huecos, recorre = 116, vel = VIENEN, alto = 8, aviso = ALAS, tono = tono(m), dano = m.info.dano * D.pluma, efecto = nil, plumas = true,
				salva = tapa(m, function()
					return dir * 16
				end),
			})
		end)
	end
	return ALAS + (TANDAS - 1) * ENTRE + 0.8, 0
end

-- ===== Las campanas =====
local ATURDE, LLEGA, DUERME, SORDO = 2.6, 0.35, 45, 20 -- cuánto lo aturde; lo que tarda el toque en llegarle; cuánto duerme la que tocaste; y las demás
local DOBLAN, TANE, HASTA_DONDE = 7, 1.2, 60 -- malditas: cada cuánto dobla una, cuánto avisa, hasta dónde llega su onda
type Campana = { p: BasePart, lugar: Vector3, duerme: number, sono: number }
local campanas: { Campana } = {}
local suyo: Enemigo? = nil -- el dragón de esta pelea
local sordo = 0 -- hasta cuándo no lo aturde otra
local function dormir(c: Campana, segundos: number)
	c.duerme = math.max(c.duerme, os.clock() + segundos)
	c.p:SetAttribute("Dormida", true)
	task.delay(segundos + 0.05, function()
		if os.clock() >= c.duerme then
			c.p:SetAttribute("Dormida", nil)
		end
	end)
end
local function despertarlas()
	sordo = 0
	for _, c in campanas do
		c.duerme = 0
		c.p:SetAttribute("Dormida", nil)
	end
end
local function tocar(c: Campana, a: Entidad)
	local ahora = os.clock()
	if ahora - c.sono < 0.6 then
		return
	end
	c.sono = ahora
	local m, desde = suyo, a.posicion()
	local despierta = ahora >= c.duerme
	local sirve = despierta and m ~= nil and m.vivo and ahora >= sordo and ahora >= m.entidad.invulnerable
	Combate.efecto("campana", c.lugar, { pos = c.lugar, hacia = if desde then plano(c.lugar - desde) else nil, sorda = not despierta, sirve = sirve })
	if not sirve or not m then
		return
	end
	sordo = ahora + SORDO
	for _, x in campanas do
		dormir(x, if x == c then DUERME else SORDO)
	end
	local el: Enemigo = m
	luego(el, LLEGA, function()
		if os.clock() < el.entidad.invulnerable then -- justo empezó a transformarse: no la oye (y no se gasta)
			despertarlas()
		else
			tumbar(el, ATURDE, "aturdido")
		end
	end)
end
local function buscarCampanas(m: Enemigo)
	local mapa, jefe = workspace:FindFirstChild("Mapa"), m.info.jefe
	if #campanas > 0 or not mapa then
		return
	end
	for _, p in mapa:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Campana") == "JefeDragon" then
			local c: Campana = { p = p, lugar = p.Position, duerme = 0, sono = 0 }
			table.insert(campanas, c)
			local e = Combate.nueva({
				nombre = "Campana", jugador = nil, radio = 4.5, pesado = true, arena = if jefe then jefe.zona else nil,
				posicion = function()
					return c.lugar
				end,
				elemento = function()
					return nil
				end,
				arma = function()
					return nil
				end,
				quitarVida = function() end, curar = function() end,
			})
			e.alTocar = function(a)
				tocar(c, a)
			end
		end
	end
end
local function malditas(m: Enemigo)
	local t = DOBLAN / 2
	mientras(m, function(dt)
		local ahora = os.clock()
		if m.raiz:GetAttribute("Fase") ~= 2 then
			return true
		end
		t += if tregua(m) then 0 else dt
		if t < DOBLAN then
			return true
		end
		local p = alguien(m)
		local cual: Campana?, cuanto = nil, math.huge
		for _, c in if p then campanas else {} do
			local d = plano(c.lugar - (p or c.lugar)).Magnitude
			if ahora >= c.duerme and d < cuanto then
				cual, cuanto = c, d
			end
		end
		t = 0
		if cual then
			local c: Campana = cual
			Combate.efecto("campana", c.lugar, { pos = c.lugar, maldita = true, aviso = TANE, tono = tono(m) })
			luego(m, TANE, function()
				if os.clock() >= c.duerme then
					Tacticas.ondaCuadrada(m, enRaya(plano(c.lugar)), 4, HASTA_DONDE, 28, m.info.dano * D.campana, tono(m))
				end
			end)
		end
		return true
	end)
end

-- ===== Los faroles ===== : su rugido descuelga los que flotan en el cielo; caen donde haya alguien, también entre ataque y ataque.
local CAEN, BAJA, FAROL = 2, 1.15, 4.5
local function faroles(m: Enemigo)
	local t = -(m.respiro or 0)
	mientras(m, function(dt)
		t += if tregua(m) then 0 else dt
		if t >= CAEN then
			t = 0
			local p = alguien(m)
			for i = 1, if m.raiz:GetAttribute("Fase") == 2 then 2 else 1 do -- enfurecido, de dos en dos: uno a ti y otro a tu lado
				if p then
					local a = if i == 1 then p else p + girado(Tacticas.haciaJugador(m, p), volado() * azar:NextNumber(50, 130)) * 11
					Tacticas.cuadroAvisado(m, enRaya(enPatio(m, a, PATIO + 6)), FAROL, BAJA, m.info.dano * D.farol, nil, { cae = true, color = tono(m) })
				end
			end
		end
		return true
	end)
end

-- Lo que corre toda la pelea. Se vuelve a encender cada vez que algo la corta.
local function siempre(m: Enemigo)
	suCuerpo(m)
	faroles(m)
	malditas(m)
end
local function limpiar(m: Enemigo) -- que no quede nada a medias
	recoger(m)
	for _, f in filas do
		Combate.efecto("rompe", f.pos, { id = f.id, dur = 0 })
	end
	table.clear(filas)
	frente, clavada, vuela = DELANTE, nil, false
	m.raiz:SetAttribute("Vuela", nil)
end
-- Lo que estuviera haciendo se corta: los golpes que faltaban ya no llegan, y queda tirado con la guardia abierta.
function tumbar(m: Enemigo, segundos: number, gesto: string)
	m.pelea += 1
	limpiar(m)
	Combate.efecto("corta", m.pos, { raiz = m.raiz })
	siempre(m)
	anunciar(m, gesto, segundos)
	frente = AGACHADO
	luego(m, segundos, function()
		frente = DELANTE
	end)
	Tacticas.abrir(m, segundos)
	m.ocupado = os.clock() + segundos + 0.3
	m.listo = m.ocupado + 0.3
end

-- ===== El orden ===== : cada ataque dice cuánto dura y cuánto queda después tendido; aquí se le suma (o se le quita) descanso.
type Suyo = (m: Enemigo, pos: Vector3, ahora: number, furia: boolean) -> (number, number)
-- Los de lejos no sirven con alguien debajo de su barbilla: entonces bate las alas y brinca hacia atrás, y de ahí ataca.
local ENCIMA, ALETEA, ATRASADO, BRINCO, CADA = 20, 0.65, 0.4, 20, 11
local brincara = 0 -- desde cuándo puede volver a hacerlo: que no se la pase huyendo
local function haciaAtras(m: Enemigo, pos: Vector3): Vector3?
	local dir, de = Tacticas.haciaJugador(m, pos), plano(m.pos)
	local mejor: Vector3?, cuanto = nil, 9
	for _, grados in { 180, 145, -145 } do
		local va = girado(dir, grados)
		local libre = Combate.despejado(de + V(0, m.casa.Y + 2.5, 0), va, BRINCO + m.info.radio) - m.info.radio
		local a = enPatio(m, de + va * math.clamp(libre, 0, BRINCO), CERCO)
		local d = (a - de).Magnitude + (if grados == 180 then 4 else 0)
		if d > cuanto then
			mejor, cuanto = a, d
		end
	end
	return mejor
end
local function turno(ataque: Suyo, descanso: number, lejos: boolean?): Tacticas.Ataque
	local function hacer(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
		local dura, tendido = ataque(m, pos, ahora, furia)
		m.ocupado = ahora + dura + tendido + descanso
	end
	return function(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
		local a = if lejos and ahora > brincara and plano(pos - m.pos).Magnitude < ENCIMA then haciaAtras(m, pos) else nil
		if not a then
			hacer(m, pos, ahora, furia)
			return
		end
		brincara = ahora + CADA
		m.mira = Tacticas.haciaJugador(m, pos)
		anunciar(m, "atras", ALETEA, { brinca = ATRASADO })
		Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = enRaya(plano(m.pos) + m.mira * 7), medio = 11, paso = 2 }, ALETEA, m.info.dano * D.atras, "empujar", { tono = tono(m), empuja = 60 })
		luego(m, ALETEA, function()
			irA(m, a, ATRASADO)
		end)
		m.ocupado = ahora + 9 -- mientras: ya con su ataque se sabe cuánto
		luego(m, ALETEA + ATRASADO, function()
			local _, p = Tacticas.buscar(m)
			hacer(m, p or pos, os.clock(), furia)
			m.listo = m.ocupado + (if furia then 0.5 else 1.1)
		end)
	end
end

local CAMBIA, ROMPE, RUGE = 3.8, 0.9, 2.8 -- cuánto tarda en transformarse; cuándo se le cae la piel de estatua; cuándo ruge
local Plan: Tacticas.Plan = {
	alerta = function(m: Enemigo, ahora: number)
		local _, pos = Tacticas.buscar(m)
		if pos then
			m.mira = Tacticas.haciaJugador(m, pos)
		end
		suyo = m
		m.raiz:SetAttribute("Despierto", true)
		limpiar(m)
		buscarCampanas(m)
		anunciar(m, "alerta", 1.6)
		m.ocupado = ahora + 2.6
		siempre(m)
		luego(m, 2.6, function()
			for _, b in presentes(m) do
				local j = b.jugador
				if j then
					Jugadores.aviso(j, "🔔 Pégale a una campana encendida y lo dejas aturdido", "bien")
				end
			end
		end)
	end,
	calma = { turno(zarpazo, -0.35), turno(cristales, -0.35, true), turno(aliento, -0.3, true), turno(coletazo, -0.3), turno(salto, -0.35) },
	furia = {
		turno(zarpazo, -0.15), turno(cazadora, -0.15), turno(salto, -0.15), turno(cristales, -0.15, true), turno(aliento, 0, true), turno(coletazo, 0), turno(espiritu, -0.15, true),
		turno(caida, 0), turno(vendaval, -0.15, true),
	},
	acercarse = 2,
	cambio = function(m: Enemigo, ahora: number)
		limpiar(m)
		m.entidad.invulnerable = ahora + CAMBIA
		m.ocupado = ahora + CAMBIA + 0.3
		anunciar(m, "fase", CAMBIA, { rompe = ROMPE, ruge = RUGE })
		irA(m, enPatio(m, m.pos, 22), 1)
		luego(m, ROMPE, function()
			m.raiz:SetAttribute("Fase", 2)
		end)
		local mapa = workspace:FindFirstChild("Mapa")
		for _, p in if mapa then mapa:GetDescendants() else {} do -- al romperse sacude el patio: los dos pilares del fondo se vienen abajo
			if p:IsA("BasePart") and p.Name == "Pilar" and p:GetAttribute("Suya") == "JefeDragon" then
				Tacticas.cuadroAvisado(m, enRaya(plano(p.Position)), 9, 1.4, m.info.dano * D.pilar, "empujar", { color = "JADE" })
			end
		end
		luego(m, RUGE - 0.9, function()
			Tacticas.zonaAvisada(m, { tipo = "corona", pos = plano(m.pos), r0 = 0, r1 = 28, paso = 2, orden = "dentro" }, 0.9, m.info.dano * D.ruge, "empujar", { tono = "DRAGON", empuja = 100 })
		end)
	end,
	vuelve = function(m: Enemigo)
		limpiar(m)
		m.raiz:SetAttribute("Despierto", nil)
		m.entidad.cuerpo = nil
		suyo = nil -- dormido no las oye
		despertarlas()
	end,
}
return Plan
