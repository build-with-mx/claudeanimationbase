--!strict
-- Autómata en Ruinas: una máquina colosal y necia. Gira despacio (rodearlo se premia) y es chueco: su derecha trae el martillo
-- de pistón; su izquierda es un muñón, el flanco seguro... hasta que a media vida se arma ahí una garra de chatarra y ese lado
-- pasa a ser el peor. Las columnas de su sala tapan de verdad: cortan los engranes, el rayo del ojo, el imán y la descarga.
-- Premios: el puño se queda clavado (guardia abierta) y la garra se atora después del garrazo.
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)
local Formas = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Formas"))

type Enemigo = Tacticas.Enemigo
local anunciar, luego, plano, zonaAvisada, mientras = Tacticas.anunciar, Tacticas.luego, Tacticas.plano, Tacticas.zonaAvisada, Tacticas.mientras

-- Lo suyo en esta pelea. Sólo hay un Autómata a la vez: si la pelea vuelve a empezar, lo anterior se olvida.
type Suyo = {
	de: Enemigo?, pelea: number, frente: Vector3, -- hacia dónde mira el cuerpo de verdad (voltea despacio)
	pegado: number, lado: number, -- cuánto lleva alguien pegado a él, y de qué lado (1: el del martillo)
	estrena: boolean, sentido: number, castigo: number, -- cuándo fue el último castigo por pegársele
	cuenta: number, -- cuántos ataques lleva
}
local suyo: Suyo = { de = nil, pelea = -1, frente = Vector3.new(0, 0, 1), pegado = 0, lado = 1, estrena = true, sentido = 1, castigo = 0, cuenta = 0 }

local GIRA, GIRA_FURIA = 90, 110 -- grados por segundo: el torso, sobre el engrane de su cintura (las patas llegan después)
local CERCA, HARTO, DE_NUEVO = 15, 1.6, 7 -- a menos de esto estás pegado; tantos segundos lo aguanta, y no castiga dos veces seguidas
local ONDA, OTRA_ONDA = 1.1, 0.65 -- lo que pega la onda que levantan sus golpes contra el piso (se salta); enojado, detrás viene otra

local function derecha(dir: Vector3): Vector3
	return Vector3.new(-dir.Z, 0, dir.X)
end
-- `grados` positivos: hacia su derecha.
local function girar(dir: Vector3, grados: number): Vector3
	local a = math.rad(grados)
	return dir * math.cos(a) + derecha(dir) * math.sin(a)
end
-- Cuántos grados hay de `a` a `b` (positivo: `b` queda a la derecha).
local function entre(a: Vector3, b: Vector3): number
	return math.deg(math.atan2(b:Dot(derecha(a)), b:Dot(a)))
end
local function cercano(m: Enemigo): (Vector3?, number)
	local mejor: Vector3?, cerca = nil, math.huge
	for b in Combate.entidades do
		local j = b.jugador
		local p = if j then Tacticas.valido(m, j) else nil
		if p and plano(p - m.pos).Magnitude < cerca then
			mejor, cerca = p, plano(p - m.pos).Magnitude
		end
	end
	return mejor, cerca
end

local function de(m: Enemigo): Suyo
	if suyo.de ~= m or suyo.pelea ~= m.pelea then
		local s: Suyo = { de = m, pelea = m.pelea, frente = m.mira, pegado = 0, lado = 1, estrena = true, sentido = 1, castigo = 0, cuenta = 0 }
		suyo = s
		-- su cuerpo voltea despacio hacia quien persigue, y lleva la cuenta de quién se le pega
		mientras(m, function(dt)
			if suyo ~= s then
				return false
			end
			if os.clock() < m.ocupado or os.clock() < m.entidad.aturdido then
				s.frente = m.mira -- a media acción manda la acción
			else
				local _, pos = Tacticas.buscar(m)
				if pos then
					local falta = entre(s.frente, Tacticas.haciaJugador(m, pos))
					local paso = (if m.fase == 2 then GIRA_FURIA else GIRA) * dt
					s.frente = girar(s.frente, math.clamp(falta, -paso, paso)).Unit
				end
			end
			local p, d = cercano(m)
			if p and d < CERCA then
				s.pegado += dt
				s.lado = if plano(p - m.pos):Dot(derecha(s.frente)) >= 0 then 1 else -1
			else
				s.pegado = math.max(0, s.pegado - dt * 2)
			end
			return true
		end)
	end
	return suyo
end

-- Encara hacia `pos`, pero sólo lo que el cuerpo alcanza a torcer desde donde ya miraba.
local function encara(m: Enemigo, pos: Vector3, tuerce: number): Vector3
	local s = de(m)
	local dir = girar(s.frente, math.clamp(entre(s.frente, Tacticas.haciaJugador(m, pos)), -tuerce, tuerce)).Unit
	m.mira, s.frente = dir, dir
	return dir
end
-- Hasta dónde llega algo que sale de él a ras de piso antes de topar con una columna o el muro.
local function libre(m: Enemigo, desde: Vector3, dir: Vector3, largo: number): number
	local choque = workspace:Raycast(Vector3.new(desde.X, m.pos.Y + 2.5, desde.Z), dir * largo, Combate.rayos)
	return if choque then choque.Distance else largo
end
-- ¿Hay algo (una columna) entre él y ese lugar?
local function tapado(m: Enemigo, p: Vector3): boolean
	local desde = m.pos + Vector3.new(0, 2.5, 0)
	local hacia = plano(p - m.pos)
	return hacia.Magnitude > 1 and workspace:Raycast(desde, hacia, Combate.rayos) ~= nil
end
-- La onda que levanta un golpe contra el piso. Enojado son dos seguidas: dos saltos (o uno doble).
local function onda(m: Enemigo, centro: Vector3, desde: number, hasta: number, vel: number)
	Tacticas.ondaCuadrada(m, centro, desde, hasta, vel, m.info.dano * ONDA, "ORO")
	if m.fase == 2 then
		luego(m, OTRA_ONDA, function()
			Tacticas.ondaCuadrada(m, centro, desde, hasta, vel, m.info.dano * ONDA, "ORO")
		end)
	end
end
-- Lo que tarda cada quien en ver las cosas (ver Tacticas).
local function tarda(b: Combate.Entidad): number
	local j = b.jugador
	return if j then math.clamp(j:GetNetworkPing(), 0, 0.25) else 0
end

-- ===== Puño de pistón ===== : su firma. Echa el brazo atrás, apunta 0.4 s y ahí se fija: una franja de 7 hasta el blanco y un
-- cuadro de 14 donde revienta. Se queda clavado con las rejas abiertas, y al recogerlo regresa por la misma franja empujando.
local CARGA, FIJA = 1.1, 0.4
local CLAVADO, PRISA = 1.6, 0.6 -- lo que se queda clavado; con prisa (el primero de dos) casi nada
local RECOGE = 0.7 -- aviso del regreso
local LARGO_PUNO, CORTO_PUNO = 40, 13
local ONDA_PUNO = 30 -- hasta dónde corre la onda del golpe
-- Apunta a `quien` (o a quien persigue) `sigue` segundos y ahí se fija.
local function apuntarA(m: Enemigo, quien: Player?, desde: Vector3, sigue: number, alFijar: (Vector3) -> ())
	local ultimo = desde
	local t, manda = 0, 1
	Tacticas.apuntar(m, desde, "puno")
	mientras(m, function(dt)
		t += dt
		manda += dt
		local p = if quien then Tacticas.valido(m, quien) else nil
		if not p then
			local _, otro = Tacticas.buscar(m)
			p = otro
		end
		ultimo = p or ultimo
		if t >= sigue then
			alFijar(plano(ultimo))
			return false
		end
		if manda >= 0.05 then
			manda = 0
			Tacticas.apuntar(m, ultimo, "puno")
		end
		return true
	end)
end
local function unPuno(m: Enemigo, pos: Vector3, quien: Player?, clavado: number, ultimo: boolean)
	local s = de(m)
	local desde = plano(m.pos)
	anunciar(m, "puno", CARGA, { mano = "puno", clavado = clavado, recoge = 0.45, ultimo = ultimo })
	local franja: Formas.Forma = { tipo = "carril", pos = desde }
	apuntarA(m, quien, plano(pos), FIJA, function(fijo)
		-- el brazo sale de su derecha: hacia allá alcanza más que hacia el muñón
		local dir = girar(s.frente, math.clamp(entre(s.frente, Tacticas.haciaJugador(m, fijo)), -50, 75)).Unit
		local d = math.clamp(plano(fijo - desde).Magnitude, CORTO_PUNO, LARGO_PUNO)
		d = math.max(CORTO_PUNO, math.min(d, libre(m, desde, dir, d + 7) - 7)) -- no revienta dentro de una columna
		local blanco = desde + dir * d
		s.frente = girar(s.frente, math.clamp(entre(s.frente, dir), -25, 25)).Unit -- el cuerpo acompaña un poco al brazo
		m.mira = s.frente
		Tacticas.apuntar(m, blanco, "puno")
		-- la franja va del hombro del martillo al blanco: por ahí pasan el puño y su cadena
		local hombro = desde + derecha(s.frente) * 10 + s.frente * 3
		local tiro = (blanco - hombro).Unit
		local largo = (blanco - hombro).Magnitude
		local una = {}
		franja.pos, franja.dir, franja.largo, franja.ancho = hombro + tiro * 3, tiro, math.max(2, largo - 10), 7
		zonaAvisada(m, franja, CARGA - FIJA, m.info.dano * 1.5, "empujar", { una = una, direccion = derecha(tiro) })
		zonaAvisada(m, { tipo = "cuadro", pos = blanco, dir = tiro, medio = 7, orden = "fuera" }, CARGA - FIJA, m.info.dano * 1.5, "empujar", { una = una })
		luego(m, CARGA - FIJA, function()
			if ultimo then
				Tacticas.abrir(m, clavado)
			end
			-- donde revienta levanta una onda en el piso: se salta
			onda(m, blanco, 7, ONDA_PUNO, 30)
		end)
		-- de regreso arrastra: pega poco y jala hacia él
		luego(m, CARGA - FIJA + clavado - RECOGE, function()
			zonaAvisada(m, { tipo = "carril", pos = franja.pos, dir = franja.dir, largo = (franja.largo or 2) + 10, ancho = 7, orden = "fuera" }, RECOGE, m.info.dano * 0.5, "empujar", { direccion = -(franja.dir or dir), empuja = 60, tono = "ORO" })
		end)
	end)
end
local function puno(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	if furia then -- dos seguidos, a dos blancos: el segundo al que esté más lejos del primero
		unPuno(m, pos, nil, PRISA + RECOGE * 0.5, false)
		local espera = CARGA + PRISA + RECOGE * 0.5 + 0.5
		luego(m, espera, function()
			local otro: Vector3?, quien: Player?, lejos = nil, nil, -1
			for b in Combate.entidades do
				local j = b.jugador
				local p = if j then Tacticas.valido(m, j) else nil
				if p and plano(p - pos).Magnitude > lejos then
					otro, quien, lejos = p, j, plano(p - pos).Magnitude
				end
			end
			unPuno(m, otro or pos, quien, CLAVADO, true)
		end)
		m.ocupado = ahora + espera + CARGA + CLAVADO + 0.35
	else
		unPuno(m, pos, nil, CLAVADO, true)
		m.ocupado = ahora + CARGA + CLAVADO + 0.35
	end
end

-- ===== Engranes rodantes ===== : se arranca engranes y los echa a rodar de canto por carriles en abanico, y luego otra tanda por
-- los huecos que dejó la primera: hay que pasarse de hueco. Se rompen contra lo primero que topan (una columna, el muro). Son más
-- altos que un salto: se esquivan entre carriles o detrás de una columna.
local ARRANCA, RUEDA, CARRIL, SALE = 0.9, 28, 4, 8
local OTRA_TANDA = 0.75 -- aviso de la segunda
local function tanda(m: Enemigo, desde: Vector3, dir: Vector3, rumbos: { number }, aviso: number)
	local carriles: { { any } } = {}
	local mayor = 0
	for i, grados in rumbos do
		local d = girar(dir, grados)
		local largo = math.max(4, libre(m, desde + d * SALE, d, 110) - 1.5)
		carriles[i] = { d, largo }
		mayor = math.max(mayor, largo)
		Combate.efecto("zona", desde, { forma = { tipo = "carril", pos = desde + d * SALE, dir = d, largo = largo, ancho = CARRIL, orden = "dentro" }, dur = aviso, tono = "BRASA" })
	end
	anunciar(m, "engranes", aviso, { carriles = carriles, vel = RUEDA, sale = SALE })
	local t = -aviso
	local tocados: { [Combate.Entidad]: boolean } = {}
	mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local p = if b.jugador and not tocados[b] then b.posicion() else nil
			if p and p.Y - m.pos.Y < 12 then
				local q = plano(p) - desde
				local va = RUEDA * (t - tarda(b)) -- por dónde van en su pantalla
				for _, c in carriles do
					local d: Vector3, largo: number = c[1], c[2]
					local a, l = q:Dot(d) - SALE, q:Dot(derecha(d))
					if va >= 0 and va <= largo and math.abs(l) <= CARRIL / 2 + 0.3 and a - va <= 2.4 and va - a <= 2.4 + RUEDA * dt then
						tocados[b] = true
						Combate.golpear(m.entidad, b, m.info.dano * 1.4, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = "empujar", duracion = 0.8, direccion = (d + derecha(d) * (if l >= 0 then 0.8 else -0.8)).Unit })
						break
					end
				end
			end
		end
		return RUEDA * (t - 0.25) < mayor
	end)
end
local function engranes(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	-- brotan del piso bajo sus patas: ruedan hacia donde está el blanco aunque el cuerpo no haya acabado de voltear
	local antes = de(m).frente
	encara(m, pos, 40)
	local dir = girar(antes, math.clamp(entre(antes, Tacticas.haciaJugador(m, pos)), -110, 110)).Unit
	local desde = plano(m.pos)
	local lados = if furia then { -50, -25, 0, 25, 50 } else { -25, 0, 25 }
	tanda(m, desde, dir, lados, ARRANCA)
	-- la otra tanda va hacia donde estés ahora, pero por los huecos de la primera: lo que era seguro ya no, y el carril que acaba
	-- de pasar sí
	luego(m, ARRANCA + 0.2, function()
		local _, p = Tacticas.buscar(m)
		local ahi = if p then entre(dir, Tacticas.haciaJugador(m, p)) else 0
		local hueco = math.floor(ahi / 25) * 25 + 12.5
		local otros = {}
		for i, g in lados do
			otros[i] = hueco + g
		end
		tanda(m, desde, dir, otros, OTRA_TANDA)
	end)
	m.ocupado = ahora + ARRANCA + 0.2 + OTRA_TANDA + 0.15
end

-- ===== Vapor en abanico ===== : toma aire y suelta un chorro por la boca: 100 grados, 27 de largo. Primero avienta y luego
-- escalda a quien se quede dentro. Se esquiva por un lado o pegado a su espalda; termina jadeando.
local TOMA_AIRE, SOPLA, JADEA, SOPLIDO = 1, 1.3, 1, 100
local function vapor(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	local dir = encara(m, pos, 30)
	local centro = plano(m.pos)
	local abanico: Formas.Forma = { tipo = "abanico", pos = centro, dir = dir, r0 = 5, r1 = 27, angulo = SOPLIDO, orden = "dentro" }
	anunciar(m, "vapor", TOMA_AIRE, { sopla = SOPLA, jadea = JADEA, angulo = SOPLIDO })
	zonaAvisada(m, abanico, TOMA_AIRE, m.info.dano * 1.3, "empujar", { empuja = 40 })
	luego(m, TOMA_AIRE + 0.15, function()
		Tacticas.charco(m, abanico, SOPLA - 0.15, m.info.dano * 0.35, "ARENA")
	end)
	m.ocupado = ahora + TOMA_AIRE + SOPLA + (if furia then JADEA * 0.6 else JADEA)
end

-- ===== Rayo del ojo ===== : el ojo corre a un extremo de su riel y barre media sala de lado a lado. Se salta, se espera pegado
-- a él, a su espalda o detrás de una columna (lo corta de verdad).
local PARPADEA = 0.6 -- aviso de la barrida de regreso
local DESTELLA, BARRE, ARCO, R0, R1 = 1.1, 1.7, 180, 7, 46
local function barrida(m: Enemigo, dir: Vector3, aviso: number, barre: number)
	local s = de(m)
	local centro = plano(m.pos)
	s.sentido = -s.sentido
	local sentido = s.sentido
	anunciar(m, "ojo", aviso, { dura = barre, arco = ARCO, r0 = R0, r1 = R1, sentido = sentido, dir = dir })
	Combate.efecto("zona", centro, { forma = { tipo = "abanico", pos = centro, dir = dir, r0 = R0, r1 = R1, angulo = ARCO, orden = if sentido > 0 then "izquierda" else "derecha" }, dur = aviso })
	local t = -aviso
	local tocados: { [Combate.Entidad]: boolean } = {}
	mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local p = if b.jugador and not tocados[b] then b.posicion() else nil
			local va = t - tarda(b)
			if p and va > 0 and va < barre + dt and p.Y - centro.Y < 4.9 then
				local q = plano(p - centro)
				local r = q.Magnitude
				if r >= R0 and r <= R1 then
					local suyoEn = entre(dir, q) * sentido + ARCO / 2
					local grueso = math.deg(1.3 / r)
					local por = va / barre * ARCO
					if suyoEn <= por + grueso and suyoEn >= por - dt / barre * ARCO - grueso and not tapado(m, p) then
						tocados[b] = true
						Combate.golpear(m.entidad, b, m.info.dano * 1.5, { familia = m.info.elemento, rareza = 1, fuerza = 1, duracion = 0.8, centro = centro })
					end
				end
			end
		end
		return t < barre + 0.25
	end)
end
-- Barre una vez; enojado, tras un parpadeo, barre también de regreso: dos saltos.
local function rayo(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	-- el cuerpo tuerce poco, pero la cabeza gira sola sobre el cuello: sólo a su espalda no llega el ojo
	local antes = de(m).frente
	encara(m, pos, 45)
	local dir = girar(antes, math.clamp(entre(antes, Tacticas.haciaJugador(m, pos)), -125, 125)).Unit
	local barre = if furia then BARRE * 0.85 else BARRE
	barrida(m, dir, DESTELLA, barre)
	if not furia then
		m.ocupado = ahora + DESTELLA + barre + 0.4
		return
	end
	luego(m, DESTELLA + barre + 0.1, function()
		barrida(m, dir, PARPADEA, barre)
	end)
	m.ocupado = ahora + DESTELLA + barre + 0.1 + PARPADEA + barre + 0.4
end

-- ===== Azote ===== : a quien se le queda pegado por el lado del martillo le deja caer el martillo de costado. El lado del muñón es
-- el flanco seguro... hasta que le llega la garra: entonces de ese lado espera el garrazo.
local ALZA = 0.75
local function azote(m: Enemigo, ahora: number)
	local s = de(m)
	local dir = s.frente
	m.mira = dir
	anunciar(m, "azote", ALZA)
	local centro = plano(m.pos)
	zonaAvisada(m, { tipo = "abanico", pos = centro, dir = girar(dir, 55), r0 = 0, r1 = 18, angulo = 150, orden = "dentro" }, ALZA, m.info.dano * 1.5, "empujar")
	-- y el martillazo levanta una onda que corre por el piso: se salta
	luego(m, ALZA, function()
		onda(m, centro, 9, 25, 28)
	end)
	m.ocupado = ahora + ALZA + 0.9
end

-- ===== Garrazo ===== : la garra cae en un cuadro de 12 frente a él (un poco hacia su izquierda) y se queda atorada en el piso.
local ATORADA = 1.8
local function zarpa(m: Enemigo, dir: Vector3): Vector3
	return plano(m.pos) + dir * 13 - derecha(dir) * 7
end
local DE_LADO = math.deg(math.atan2(7, 13)) -- la garra cae a la izquierda de su frente: tuerce de más para que caiga donde estás
local PERSIGUE = 0.35 -- con la garra en alto todavía voltea hacia ti; luego se fija
local function garrazo(m: Enemigo, aviso: number)
	local s = de(m)
	anunciar(m, "garrazo", aviso, { atorada = ATORADA })
	local t = 0
	mientras(m, function(dt)
		t += dt
		local _, pos = Tacticas.buscar(m)
		if pos then
			local falta = entre(s.frente, girar(Tacticas.haciaJugador(m, pos), DE_LADO))
			s.frente = girar(s.frente, math.clamp(falta, -GIRA_FURIA * dt, GIRA_FURIA * dt)).Unit
			m.mira = s.frente
		end
		if t < PERSIGUE then
			return true
		end
		local dir = s.frente
		local cae = zarpa(m, dir)
		zonaAvisada(m, { tipo = "cuadro", pos = cae, dir = dir, medio = 6.5, orden = "fuera" }, aviso - t, m.info.dano * 1.55, "aturdir")
		luego(m, aviso - t, function()
			Tacticas.abrir(m, ATORADA)
			onda(m, cae, 6.5, 24, 28) -- la onda del zarpazo: se salta
		end)
		return false
	end)
end

-- ===== Imán de chatarra ===== : alza la garra abierta y jala a todos hacia él mientras le llega chatarra volando. A quien
-- lo tapa una columna no lo jala. Termina con el garrazo, y la garra se le atora.
local ALZA_GARRA, JALA, TIRON, CADA = 1.2, 2.2, 15, 0.5 -- entre tirón y tirón se puede caminar (y dos muy juntos contarían como uno)
local function iman(m: Enemigo, pos: Vector3, ahora: number)
	encara(m, pos, 40)
	anunciar(m, "iman", ALZA_GARRA, { jala = JALA })
	luego(m, ALZA_GARRA, function()
		local t, toca = 0, 0
		mientras(m, function(dt)
			t += dt
			toca -= dt
			if toca <= 0 then
				toca = CADA
				for b in Combate.entidades do
					local j = b.jugador
					local p = if j then Tacticas.valido(m, j) else nil
					if p and plano(p - m.pos).Magnitude > 9 and not tapado(m, p) then
						Combate.golpear(m.entidad, b, 1, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = "atraer", centro = m.pos, empuja = TIRON })
					end
				end
			end
			return t < JALA
		end)
	end)
	local aviso = 1.05
	luego(m, ALZA_GARRA + JALA - aviso, function()
		garrazo(m, aviso)
	end)
	m.ocupado = ahora + ALZA_GARRA + JALA + ATORADA + 0.5
end

-- ===== Descarga de la garra ===== : apunta el cañón de la palma y dispara tres veces, cada una a donde estés, por un rectángulo
-- de 6 de ancho (lo corta una columna). Deja cuadros electrizados unos segundos.
local APUNTA, REAPUNTA, TIROS, ALCANCE, QUEDAN = 1.2, 0.7, 3, 55, 3
local function tiro(m: Enemigo, pos: Vector3, aviso: number, otra: boolean)
	local frente = encara(m, pos, 55)
	-- sale de la garra, que queda a su izquierda: desde ahí apunta
	local desde = plano(m.pos) + frente * 7 - derecha(frente) * 9
	local dir = girar(frente, math.clamp(entre(frente, plano(pos) - desde), -12, 40)).Unit
	local largo = math.max(6, libre(m, desde, dir, ALCANCE))
	anunciar(m, "descarga", aviso, { largo = largo, dir = dir, desde = desde, otra = otra })
	zonaAvisada(m, { tipo = "carril", pos = desde, dir = dir, largo = largo, ancho = 6, orden = "dentro" }, aviso, m.info.dano * 1.5, "empujar", { direccion = derecha(dir) })
	luego(m, aviso + 0.1, function()
		for i = 1, 2 do
			local a = i * 16 - 2
			if a + 4 <= largo + 5 then
				local lado = if i % 2 == 0 then 4 else -4
				Tacticas.charco(m, { tipo = "cuadro", pos = desde + dir * a + derecha(dir) * lado, dir = dir, medio = 4 }, QUEDAN, m.info.dano * 0.4, "ORO")
			end
		end
	end)
end
local function descarga(m: Enemigo, pos: Vector3, ahora: number)
	tiro(m, pos, APUNTA, false)
	for i = 1, TIROS - 1 do
		luego(m, APUNTA + 0.25 + (i - 1) * (REAPUNTA + 0.25), function()
			local _, p = Tacticas.buscar(m)
			tiro(m, p or pos, REAPUNTA, true)
		end)
	end
	m.ocupado = ahora + APUNTA + (TIROS - 1) * (REAPUNTA + 0.25) + 0.7
end

-- ===== La fundición también pelea ===== : cada dos ataques (enojado, en todos) se calienta la losa donde estés parado (el piso
-- son losas de 14) y le revienta un chorro de vapor: no te quedes quieto. Nunca mientras jala con el imán.
local LOSA, CALIENTA = 14, 1.15
local function chorros(m: Enemigo)
	local z = m.info.jefe and m.info.jefe.zona
	if not z then
		return
	end
	local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
	local una: { [Combate.Entidad]: boolean } = {}
	local hechas: { [string]: boolean } = {}
	for b in Combate.entidades do
		local j = b.jugador
		local p = if j then Tacticas.valido(m, j) else nil
		if p then
			local c = Vector3.new(cx + (math.floor((p.X - cx) / LOSA) + 0.5) * LOSA, 0, cz + (math.floor((p.Z - cz) / LOSA) + 0.5) * LOSA)
			local clave = `{c.X},{c.Z}`
			if not hechas[clave] then
				hechas[clave] = true
				zonaAvisada(m, { tipo = "cuadro", pos = c, dir = Vector3.zAxis, medio = 6.6, orden = "fuera" }, CALIENTA, m.info.dano, nil, { una = una, tono = "BRASA" })
				luego(m, CALIENTA, function()
					Combate.efecto("chorro", c, { pos = c, lado = 9, alto = 20, tono = "VAPOR" })
				end)
			end
		end
	end
end

local RESPIRO, RESPIRO_FURIA = 0.15, 0.05
-- Antes de cada ataque: ¿alguien lleva rato pegado? Entonces le toca el castigo, y la ronda sigue donde iba.
local function con(ataque: Tacticas.Ataque): Tacticas.Ataque
	return function(m, pos, ahora, furia)
		local s = de(m)
		if s.estrena then
			-- el primero de la pelea se puede saltar desde donde sea: quien acaba de bajar del elevador tiene salida
			s.estrena = false
			m.turno -= 1
			rayo(m, pos, ahora, furia)
		elseif s.pegado > HARTO and ahora - s.castigo > DE_NUEVO and (s.lado > 0 or furia) then
			s.pegado, s.castigo = 0, ahora
			m.turno -= 1
			if furia and s.lado < 0 then
				garrazo(m, 1)
				m.ocupado = ahora + 1 + ATORADA + 0.4
			else
				azote(m, ahora)
			end
		else
			ataque(m, pos, ahora, furia)
			s.cuenta += 1
			if ataque ~= iman and (furia or s.cuenta % 2 == 0) then
				luego(m, 0.3, function()
					chorros(m)
				end)
			end
		end
		-- descansa poco entre un ataque y el siguiente (el reloj común le daría 1.1 s y 0.5 s)
		luego(m, m.ocupado - ahora, function()
			m.listo = math.min(m.listo, math.max(m.ocupado, os.clock()) + (if furia then RESPIRO_FURIA else RESPIRO))
		end)
	end
end
-- El vapor sólo sirve de cerca: de lejos manda el rayo.
local function vaporORayo(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	if plano(pos - m.pos).Magnitude < 24 then
		vapor(m, pos, ahora, furia)
	else
		rayo(m, pos, ahora, furia)
	end
end

local CERRADURA, CAMBIO = 2.8, 3.2 -- cuándo ruge, y cuánto dura todo
local Plan: Tacticas.Plan = {
	acercarse = 2, -- de lejos empieza la ronda con los engranes, que cruzan toda la sala
	alerta = function(m, ahora)
		local s = de(m)
		local _, pos = Tacticas.buscar(m)
		if pos then
			m.mira = Tacticas.haciaJugador(m, pos)
			s.frente = m.mira
		end
		anunciar(m, "alerta", 1.7)
		m.ocupado = ahora + 2
	end,
	calma = { con(puno), con(engranes), con(vaporORayo), con(puno), con(rayo) },
	furia = { con(puno), con(iman), con(engranes), con(descarga), con(vaporORayo), con(puno), con(rayo), con(iman) },
	cambio = function(m, ahora)
		local s = de(m)
		s.pegado, s.estrena = 0, false
		anunciar(m, "fase", CERRADURA, { sigue = CAMBIO - CERRADURA })
		m.ocupado = ahora + CAMBIO + 0.3
		m.entidad.invulnerable = ahora + CAMBIO - 0.2
		luego(m, 1, function()
			m.raiz:SetAttribute("Fase", 2)
		end)
		-- el rugido: un anillo de vapor que empuja, casi sin daño
		luego(m, CERRADURA - 1, function()
			zonaAvisada(m, { tipo = "corona", pos = plano(m.pos), r0 = 0, r1 = 22, orden = "dentro" }, 1, 1, "empujar", { empuja = 70, tono = "ARENA" })
		end)
	end,
}
return Plan
