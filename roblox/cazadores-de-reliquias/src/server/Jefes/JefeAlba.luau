--!strict
-- Alba, la Espada Viviente. Es un arma, no un cuerpo con manos: pelea cayendo de punta, girando acostada y cortando con luz, y
-- con las seis espadas de los vencidos que la rodean. Cada tanto cierra el ojo: ahí no le entra nada, y si le pegas te lo
-- devuelve. Su premio es cuando se queda clavada (Picada y Juicio): ahí tiene la guardia abierta.
-- A media vida aparece el caballero de luz que la empuña: lo mismo, más rápido, y además el abanico de olas, el Juicio y las Alas.
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)
local Formas = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Formas"))

type Enemigo = Tacticas.Enemigo
local anunciar, luego, mientras, plano, azar = Tacticas.anunciar, Tacticas.luego, Tacticas.mientras, Tacticas.plano, Tacticas.azar
local V = Vector3.new
local TONO = "ALBA"
-- Cuánto pega cada cosa, en veces su daño base. Ninguna pasa de 2: ni el golpe más fuerte llega a 42 % de la vida de alguien de su nivel.
local D = { picada = 2, onda = 1.3, trompo = 1.6, lluvia = 1.6, ola = 2, contra = 1, juicio = 2, marca = 1.5, grieta = 0.3, ala = 1.7 }

-- Lo suyo de cada pelea va en atributos de su pieza: cuándo vuelve a cerrar el ojo y si ya contestó un golpe con él cerrado.
local function proximoOjo(m: Enemigo, ahora: number): number
	if m.raiz:GetAttribute("OjoPelea") ~= m.pelea then
		m.raiz:SetAttribute("OjoPelea", m.pelea)
		m.raiz:SetAttribute("OjoEn", ahora + azar:NextNumber(7, 9))
		m.raiz:SetAttribute("OjoContesto", false)
	end
	return m.raiz:GetAttribute("OjoEn") :: number
end
local function ojoHasta(m: Enemigo, ahora: number, cuando: number)
	proximoOjo(m, ahora)
	m.raiz:SetAttribute("OjoEn", cuando)
end
local function contesto(m: Enemigo): boolean
	return m.raiz:GetAttribute("OjoContesto") == true
end

-- Quiénes están en su arena, por su lugar en el piso.
local function presentes(m: Enemigo): { Vector3 }
	local lista: { Vector3 } = {}
	for b in Combate.entidades do
		local j = b.jugador
		local p = if j then Tacticas.valido(m, j) else nil
		if p then
			table.insert(lista, plano(p))
		end
	end
	return lista
end
-- A la rejilla de los avisos (cuadritos de 2): en una raya entre cuadritos, o en el centro de uno. Así el cuadro que se ve queda parejo.
local function enRaya(p: Vector3): Vector3
	return V(math.round(p.X / 2) * 2, 0, math.round(p.Z / 2) * 2)
end
local function enCentro(p: Vector3): Vector3
	return V(math.floor(p.X / 2) * 2 + 1, 0, math.floor(p.Z / 2) * 2 + 1)
end
-- El punto más cercano que queda dentro de su torre, a `margen` de la orilla.
local function enArena(m: Enemigo, p: Vector3, margen: number): Vector3
	local jefe = m.info.jefe
	if not jefe then
		return plano(p)
	end
	local z = jefe.zona
	return V(math.clamp(p.X, z.x0 + margen, z.x1 - margen), 0, math.clamp(p.Z, z.z0 + margen, z.z1 - margen))
end
local function girado(dir: Vector3, grados: number): Vector3
	return CFrame.Angles(0, math.rad(grados), 0) * dir
end
local function llevar(m: Enemigo, a: Vector3) -- vuela: su altura no cambia
	m.pos = V(a.X, m.pos.Y, a.Z)
end

-- Sube y vuela hasta quedar encima de alguien; a los `sigue` segundos se detiene (ahí se marca el piso) y ya no se mueve de ese lugar.
local function ponerseEncima(m: Enemigo, pos: Vector3, sigue: number, alFijar: (Vector3) -> ())
	local t, fijo = 0, nil :: Vector3?
	mientras(m, function(dt)
		t += dt
		local _, p = Tacticas.buscar(m)
		local meta = fijo or enArena(m, p or pos, 10)
		local va = meta - plano(m.pos)
		if va.Magnitude > 0.05 then
			llevar(m, plano(m.pos) + va.Unit * math.min(va.Magnitude, 85 * dt))
			m.mira = if va.Magnitude > 2 then va.Unit else m.mira
		end
		if not fijo and t >= sigue then
			local lugar = enRaya(meta)
			fijo = lugar
			alFijar(lugar)
		end
		return t < sigue + 0.6
	end)
end

-- ===== Picada ===== : se eleva, se pone encima y cae de punta. Sal del cuadro y salta la onda; se queda clavada con la guardia abierta.
local SUBE, CAE, CLAVADA = 0.55, 1, 1.6
local function picada(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	local aviso = if furia then 0.85 else CAE
	anunciar(m, "picada", SUBE + aviso, { clava = CLAVADA })
	ponerseEncima(m, pos, SUBE, function(lugar)
		Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = lugar, medio = 6, orden = "fuera" }, aviso, m.info.dano * D.picada, "empujar", { tono = TONO })
		luego(m, aviso, function()
			llevar(m, lugar)
			Tacticas.ondaCuadrada(m, lugar, 6, 26, 30, m.info.dano * D.onda, TONO)
			Tacticas.abrir(m, CLAVADA)
		end)
	end)
	m.ocupado = ahora + SUBE + aviso + CLAVADA - 1.3
end

-- ===== Trompo ===== : se acuesta y recorre una franja girando. Lo que pega es el cuadro de 26 que viaja con ella: hay que salirse
-- de la franja. A quien brinca no lo toca mientras esté en el aire. Sale mareada.
local GIRA, RADIO, MAREO = 1.5, 13, 1.4
local function pasada(m: Enemigo, pos: Vector3, aviso: number, rapidez: number, dura: number, datos: { [string]: any })
	local dir = Tacticas.haciaJugador(m, pos)
	local desde = plano(m.pos)
	m.mira = dir
	local largo = 0 -- hasta donde llega sin salirse de la torre
	while largo < rapidez * dura do
		local p = desde + dir * (largo + 2)
		if (enArena(m, p, RADIO - 3) - p).Magnitude > 0.1 then
			break
		end
		largo += 2
	end
	dura = math.max(largo / rapidez, 0.6) -- si la pared no la deja avanzar, gira en su lugar
	datos.dura, datos.rapidez = dura, rapidez
	anunciar(m, "trompo", aviso, datos)
	local franja: Formas.Forma = { tipo = "carril", pos = desde - dir * RADIO, dir = dir, largo = largo + RADIO * 2, ancho = RADIO * 2, paso = 4, alto = 4.6 }
	Tacticas.efecto(m, "zona", desde, { forma = franja, dur = aviso, tono = TONO })
	local t, tocados = -aviso, {} :: { [Combate.Entidad]: boolean }
	mientras(m, function(dt)
		t += dt
		if t < 0 then
			return true
		end
		local va = math.min(t * rapidez, largo)
		llevar(m, desde + dir * va)
		for b in Combate.entidades do
			local p = if b.jugador and not tocados[b] then b.posicion() else nil
			if p and p.Y - m.pos.Y < 4.6 then
				local q = plano(p) - desde
				local frente, lado = q:Dot(dir), q.Z * dir.X - q.X * dir.Z
				local suyo = math.max(0, va - rapidez * Tacticas.tarda(m, b)) -- por dónde va en su pantalla
				if math.abs(lado) <= RADIO and math.abs(frente - suyo) <= RADIO and Formas.dentro(franja, p) then -- sólo donde está pintado
					tocados[b] = true
					Combate.golpear(m.entidad, b, m.info.dano * D.trompo, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = "empujar", duracion = 0.8, centro = desde + dir * suyo, empuja = 70 })
				end
			end
		end
		return t < dura
	end)
	return aviso + dura
end
local function trompo(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	local total = pasada(m, pos, 0.9, if furia then 27 else 24, GIRA, {})
	if furia then -- con el caballero no se marea a la primera: da la vuelta y regresa por quien quede
		local espera = total + 0.25
		total = espera + 0.7 + 1.5
		luego(m, espera, function()
			local _, p = Tacticas.buscar(m)
			pasada(m, p or pos, 0.7, 27, 1.5, { otra = true })
		end)
	end
	luego(m, total, function() -- mareada: es el momento de pegarle
		Tacticas.abrir(m, MAREO)
	end)
	m.ocupado = ahora + total + MAREO - 1.3
end

-- ===== Lluvia de espadas ===== : las seis suben y caen una por una, unas donde está alguien en ese momento y otras
-- adelante de hacia donde corre. No hay que quedarse quieto. Se quedan clavadas un rato y regresan.
local LLUVIA, ENTRE, QUEDAN = 0.75, 0.36, 3
local function lluvia(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	local aviso, entre = if furia then 0.65 else LLUVIA, if furia then 0.3 else ENTRE
	m.mira = Tacticas.haciaJugador(m, pos)
	local serie = ((m.raiz:GetAttribute("Lluvias") :: number?) or 0) + 1
	m.raiz:SetAttribute("Lluvias", serie)
	anunciar(m, "lluvia", aviso, { entre = entre, quedan = QUEDAN, serie = serie })
	local puntos: { Vector3 } = {}
	local unas = { {}, {}, {} } -- van de dos en dos, y de cada par sólo una le pega a alguien: tres golpes a lo más
	local vistos: { { p: Vector3, t: number } } = {}
	for n, q in presentes(m) do
		vistos[n] = { p = q, t = os.clock() }
	end
	for i = 1, 6 do
		luego(m, (i - 1) * entre, function()
			local gente = presentes(m)
			local quien = (i - 1) % math.max(#gente, 1) + 1
			local p = gente[quien] or plano(pos)
			local antes = vistos[quien]
			if i % 2 == 0 and antes then -- las pares caen adelante de donde va: correr derecho no salva
				local va = (p - antes.p) / math.max(os.clock() - antes.t, 0.05)
				if va.Magnitude > 4 then
					p += va.Unit * math.min(va.Magnitude, 22) * aviso / m.ritmo
				end
			end
			for n, q in gente do
				vistos[n] = { p = q, t = os.clock() }
			end
			p = enCentro(enArena(m, p, 6))
			for _ = 1, 8 do -- no dos en el mismo lugar: ahí ya hay una espada clavada
				local libre = (plano(m.pos) - p).Magnitude > 6
				for _, q in puntos do
					libre = libre and (q - p).Magnitude > 5
				end
				if libre then
					break
				end
				local a = azar:NextNumber(0, math.pi * 2)
				p = enCentro(enArena(m, p + V(math.cos(a), 0, math.sin(a)) * 6, 6))
			end
			puntos[i] = p
			m.raiz:SetAttribute("PuntoL" .. i, V(p.X, serie, p.Z)) -- el guion manda ahí a la espada
			Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = p, medio = 3 }, aviso, m.info.dano * D.lluvia, nil, { tono = TONO, una = unas[(i + 1) // 2] })
		end)
	end
	luego(m, aviso, function() -- sin sus espadas no tiene quién la cubra
		Tacticas.abrir(m, 5 * entre + 1.6)
	end)
	m.ocupado = ahora + aviso + 1.5 * entre -- no espera a que caigan todas: su siguiente ataque llega con las últimas en el aire
end

-- ===== Ola de luz ===== : un tajo de arriba abajo y una franja de luz que corre por el piso; enseguida el revés, con otra.
-- Paso de lado dos veces. Con el caballero la primera sale en abanico de tres.
local OLA, OTRA = 0.8, 0.55
local function tajo(m: Enemigo, pos: Vector3, aviso: number, grados: { number })
	local dir = Tacticas.haciaJugador(m, pos)
	local desde = plano(m.pos)
	m.mira = dir
	anunciar(m, "ola", aviso, { tres = #grados > 1 })
	for _, g in grados do
		local d = girado(dir, g)
		local nace = desde + d * 4
		Tacticas.efecto(m, "zona", nace, { forma = { tipo = "carril", pos = nace, dir = d, largo = 60, ancho = 7 }, dur = aviso, tono = TONO })
		Tacticas.muro(m, { pos = nace, dir = d, ancho = 7, huecos = {}, recorre = 60, vel = 70, alto = 8, aviso = aviso, tono = TONO, luz = true, dano = m.info.dano * D.ola, efecto = "empujar", empuja = 40 })
	end
end
local function ola(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	tajo(m, pos, OLA, if furia then { 0, -24, 24 } else { 0 })
	luego(m, OLA + 0.15, function() -- el revés: otra, a donde estés ahora
		local _, p = Tacticas.buscar(m)
		tajo(m, p or pos, OTRA, { 0 })
	end)
	m.ocupado = ahora + OLA + 0.15 + OTRA - 0.6
end

-- ===== El ojo cerrado y el Contragolpe ===== : baja los tres párpados y se pasea a tu alrededor, apagada. Si le pegas así, abre el ojo
-- y da un giro completo que barre el cuadro de 20 a su alrededor. No pegarle; si ya pasó, salir del cuadro.
local CIERRA, CERRADO, CONTRA = 0.3, 2.5, 0.6
local function contragolpe(m: Enemigo)
	local ahora = Tacticas.ahora(m)
	if contesto(m) then
		return
	end
	m.raiz:SetAttribute("OjoContesto", true)
	local centro = enRaya(plano(m.pos))
	anunciar(m, "contragolpe", CONTRA)
	Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = centro, medio = 10, orden = "fuera" }, CONTRA, m.info.dano * D.contra, "empujar", { tono = TONO, empuja = 70 })
	luego(m, CONTRA, function()
		Tacticas.descubrir(m)
	end)
	m.ocupado = math.max(m.ocupado, ahora + CONTRA + 0.9)
	m.listo = math.max(m.listo, m.ocupado + 0.4)
end
local function ojo(m: Enemigo, ahora: number, furia: boolean)
	local sentido = if m.raiz:GetAttribute("OjoLado") == 1 then -1 else 1
	m.raiz:SetAttribute("OjoLado", sentido)
	m.raiz:SetAttribute("OjoContesto", false)
	ojoHasta(m, ahora, ahora + azar:NextNumber(9, 11))
	anunciar(m, "ojo", CIERRA, { dura = CERRADO })
	luego(m, CIERRA, function()
		Tacticas.cerrar(m, CERRADO, function()
			contragolpe(m)
		end)
	end)
	local t = 0
	mientras(m, function(dt) -- no se queda parada: te rodea despacio, tentándote
		t += dt
		local _, p = Tacticas.buscar(m)
		if contesto(m) or t > CIERRA + CERRADO then
			return false
		elseif p and t > CIERRA then
			local hacia = plano(p - m.pos)
			local d = hacia.Magnitude
			if d > 0.5 then
				m.mira = hacia.Unit
				local lado = V(hacia.Z, 0, -hacia.X).Unit * sentido
				Tacticas.andar(m, if d > 17 then (hacia.Unit + lado * 0.5).Unit else lado, (if d > 17 then 9 else 6) * dt)
			end
		end
		return true
	end)
	-- su siguiente ataque empieza justo cuando lo abre
	m.ocupado = ahora + CIERRA + CERRADO + 0.1 - Tacticas.descanso(m, furia)
end
-- Cuando ya le toca cerrar el ojo, lo cierra antes de su siguiente ataque (que queda para después).
local function turno(ataque: Tacticas.Ataque): Tacticas.Ataque
	return function(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
		if ahora >= proximoOjo(m, ahora) then
			m.turno -= 1
			ojo(m, ahora, furia)
		else
			ataque(m, pos, ahora, furia)
		end
	end
end

-- ===== Juicio del alba ===== : el caballero la levanta y la clava. Cuadro grande, dos ondas para saltar, las seis espadas en dos
-- tandas alrededor y grietas de luz que queman. Después queda clavada, con la guardia abierta.
local ALZA, JUICIO, CLAVADA2, TANDA = 0.6, 1.3, 2, 0.4
local RUEDA = 13 -- a qué distancia del golpe caen las seis espadas (el guion las pone igual)
local function juicio(m: Enemigo, pos: Vector3, ahora: number)
	m.raiz:SetAttribute("PuntoJ", nil) -- todavía no se sabe dónde va a caer
	anunciar(m, "juicio", ALZA + JUICIO, { clava = CLAVADA2, rueda = RUEDA, tanda = TANDA })
	ponerseEncima(m, pos, ALZA, function(lugar)
		Tacticas.apuntar(m, lugar, "J")
		local una = {}
		Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = lugar, medio = 8, orden = "fuera" }, JUICIO, m.info.dano * D.juicio, "empujar", { tono = TONO, una = una })
		for i = 0, 5 do
			local a = math.rad(i * 60 + 30)
			local p = enCentro(lugar + V(math.sin(a), 0, math.cos(a)) * RUEDA)
			Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = p, medio = 3 }, JUICIO + 0.15 + (i % 2) * TANDA, m.info.dano * D.marca, nil, { tono = TONO, una = una })
		end
		luego(m, JUICIO, function()
			llevar(m, lugar)
			Tacticas.abrir(m, CLAVADA2)
			Tacticas.ondaCuadrada(m, lugar, 8, 23, 30, m.info.dano * D.onda, TONO)
			for _, g in { 0, 45 } do -- las grietas: una cruz y otra girada
				Tacticas.charco(m, { tipo = "cruz", pos = lugar, dir = girado(V(0, 0, -1), g), ancho = 2, frente = 16, lados = 16, atras = 16, alto = 4.6 }, 1.8, m.info.dano * D.grieta, TONO)
			end
		end)
		luego(m, JUICIO + 0.5, function()
			Tacticas.ondaCuadrada(m, lugar, 8, 23, 30, m.info.dano * D.onda, TONO)
		end)
	end)
	m.ocupado = ahora + ALZA + JUICIO + CLAVADA2 + 0.6
end

-- ===== Alas de espadas ===== : las seis, abiertas a su espalda, salen una por una como flechas: unas a donde estás y otras
-- adelante de hacia donde corres. Cada raya avisa antes; hay que cambiar de rumbo. Mientras regresan se queda sin alas.
local ALA, CADA, VUELA = 0.7, 0.3, 64
local function alas(m: Enemigo, pos: Vector3, ahora: number)
	local desde = plano(m.pos)
	m.mira = Tacticas.haciaJugador(m, pos)
	local serie = ((m.raiz:GetAttribute("Aleteos") :: number?) or 0) + 1
	m.raiz:SetAttribute("Aleteos", serie)
	anunciar(m, "alas", ALA, { entre = CADA, largo = VUELA, serie = serie })
	local unas = { {}, {} } -- a nadie le pegan más de dos
	local antes: Vector3?, cuando = nil, 0
	for i = 1, 6 do
		luego(m, (i - 1) * CADA, function()
			local _, visto = Tacticas.buscar(m)
			local p = plano(visto or pos)
			local meta = p
			if i % 2 == 0 and antes then
				local va = (p - antes) / math.max(os.clock() - cuando, 0.05)
				if va.Magnitude > 4 then
					meta += va.Unit * math.min(va.Magnitude, 22) * ALA / m.ritmo
				end
			end
			antes, cuando = p, os.clock()
			local hacia = meta - desde
			local d = if hacia.Magnitude > 1 then hacia.Unit else m.mira
			m.mira = d
			m.raiz:SetAttribute("PuntoA" .. i, V(d.X, serie, d.Z)) -- el guion dispara la espada hacia allá
			Tacticas.zonaAvisada(m, { tipo = "carril", pos = desde + d * 6, dir = d, largo = VUELA, ancho = 4 }, ALA, m.info.dano * D.ala, nil, { tono = TONO, una = if i <= 3 then unas[1] else unas[2] })
		end)
	end
	luego(m, ALA, function() -- mientras regresan se queda sin alas
		Tacticas.abrir(m, 5 * CADA + 1)
	end)
	m.ocupado = ahora + ALA + 5 * CADA + 0.4
end

-- ===== A media vida ===== : suelta la roca y las cadenas, se enciende y aparece quien la empuña. Mientras, no le entra nada.
local FASE = 2.8 -- hasta que abre el ojo y estalla
local Plan: Tacticas.Plan = {
	alerta = function(m, ahora)
		local _, pos = Tacticas.buscar(m)
		if pos then
			m.mira = Tacticas.haciaJugador(m, pos)
		end
		anunciar(m, "alerta", 1.4)
		m.ocupado = ahora + 1.9
		ojoHasta(m, ahora, ahora + 1.9 + azar:NextNumber(7, 9))
	end,
	calma = { turno(ola), turno(lluvia), turno(trompo), turno(picada) },
	furia = { turno(ola), turno(alas), turno(picada), turno(lluvia), turno(trompo), turno(juicio) },
	cambio = function(m, ahora)
		Tacticas.descubrir(m)
		anunciar(m, "fase", FASE)
		m.ocupado = ahora + FASE + 0.9
		Tacticas.intocable(m, FASE + 0.4)
		ojoHasta(m, ahora, ahora + FASE + azar:NextNumber(8, 10))
		luego(m, 1, function()
			m.raiz:SetAttribute("Fase", 2)
		end)
		luego(m, FASE, function() -- el estallido empuja sin lastimar
			local centro = plano(m.pos)
			Tacticas.pegar(m, function(p)
				return math.max(math.abs(p.X - centro.X), math.abs(p.Z - centro.Z)) <= 22 and p.Y - centro.Y < 14
			end, 1, "empujar", centro, { empuja = 90 })
		end)
	end,
}
return Plan
