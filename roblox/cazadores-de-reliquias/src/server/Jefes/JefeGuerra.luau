--!strict
-- Señor de la Guerra: un titán con espada y escudo. Su pelea es leer el arma y la forma que deja en el piso (abanico, grietas,
-- cruz, carril). Sus propios picos de obsidiana se usan en su contra: si embiste hacia uno, se estrella y queda abierto.
-- A media vida revienta la armadura, suelta el escudo y la espada se vuelve látigo: corona, equis espectrales y juicio doble.
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)
local Formas = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Formas"))

type Enemigo = Tacticas.Enemigo
local anunciar, luego, plano, zonaAvisada, haciaJugador = Tacticas.anunciar, Tacticas.luego, Tacticas.plano, Tacticas.zonaAvisada, Tacticas.haciaJugador

-- Dónde dejó picos en esta pelea (se estrella con ellos mientras sigan en pie). Sólo hay un Señor de la Guerra a la vez:
-- cuando llega otro, o la pelea vuelve a empezar, lo anterior se olvida.
type Pico = { pos: Vector3, hasta: number }
type Suyo = { de: Enemigo?, pelea: number, picos: { Pico }, corrio: boolean? }
local suyo: Suyo = { de = nil, pelea = 0, picos = {} }
local function de(m: Enemigo): Suyo
	if suyo.de ~= m or suyo.pelea ~= m.pelea then
		suyo = { de = m, pelea = m.pelea, picos = {} }
	end
	return suyo
end

local function derecha(dir: Vector3): Vector3
	return Vector3.new(-dir.Z, 0, dir.X)
end
-- `grados` positivos: hacia su derecha.
local function girar(dir: Vector3, grados: number): Vector3
	local a = math.rad(grados)
	return dir * math.cos(a) + derecha(dir) * math.sin(a)
end
-- El jugador que tiene más cerca (no siempre es al que persigue) y a qué distancia.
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
local function encara(m: Enemigo, pos: Vector3): Vector3
	local dir = haciaJugador(m, pos)
	m.mira = dir
	return dir
end

-- Quedarse lejos no te salva: el látigo, la cruz y las grietas se alargan hasta donde estás (con un tope).
local function alcanza(m: Enemigo, pos: Vector3, corto: number, tope: number): number
	return math.clamp(plano(pos - m.pos).Magnitude + 5, corto, tope)
end

-- En calma descansa esto entre un ataque y el siguiente (un poco menos que los demás: es un titán que no suelta).
local RESPIRO = 0.45
local function enCalma(ataque: (Enemigo, Vector3, number, boolean) -> ()): (Enemigo, Vector3, number, boolean) -> ()
	return function(m, pos, ahora, furia)
		ataque(m, pos, ahora, furia)
		luego(m, m.ocupado - ahora, function()
			m.listo = math.min(m.listo, math.max(m.ocupado, Tacticas.ahora(m)) + RESPIRO)
		end)
	end
end

-- ===== Pisotón de grietas ===== : el cuadro pega al pisar y cinco grietas revientan de dentro hacia fuera, por tramos. Luego el
-- piso truena otra vez, por los huecos que dejaron: hay que volver a donde ya reventó. A quien le dio la primera, la segunda no le hace nada.
local PISA, TRAMO, ECO = 0.7, 8, 0.7
local CALLA = 0.15 -- lo que espera el eco para pintarse: que las grietas no se encimen con sus huecos
local function pisoton(m: Enemigo, pos: Vector3, ahora: number)
	local dir = encara(m, pos)
	local centro = plano(m.pos)
	local una = {}
	local tramos = math.ceil(alcanza(m, pos, 4 * TRAMO, 7 * TRAMO) / TRAMO) - 1 -- tres, o hasta seis si estás lejos
	anunciar(m, "pisoton", PISA, { tramos = tramos, eco = CALLA + ECO })
	zonaAvisada(m, { tipo = "cuadro", pos = centro, medio = 10 }, PISA, m.info.dano * 0.65, "empujar", { una = una })
	for _, grados in { -60, -30, 0, 30, 60 } do
		local d = girar(dir, grados)
		for i = 1, tramos do -- el primer tramo queda dentro del cuadro
			zonaAvisada(m, { tipo = "carril", pos = centro + d * (i * TRAMO), dir = d, largo = TRAMO, ancho = 4, junta = true }, PISA + i * 0.1, m.info.dano * 0.65, nil, { una = una })
		end
	end
	luego(m, PISA + CALLA, function()
		for _, grados in { -45, -15, 15, 45 } do
			local d = girar(dir, grados)
			zonaAvisada(m, { tipo = "carril", pos = centro + d * TRAMO, dir = d, largo = tramos * TRAMO, ancho = 4, orden = "dentro" }, ECO, m.info.dano * 0.65, nil, { una = una })
		end
	end)
	m.ocupado = ahora + PISA + 0.3 + 0.2 -- echa a andar mientras termina de enderezarse
	m.listo = m.ocupado + RESPIRO -- (cuando viene encadenado nadie más le pone el descanso)
end

-- ===== Tajo de media luna ===== : barre de su derecha a su izquierda. Pegado a sus botas no llega... pero si después del tajo
-- sigues cerca, encadena el pisotón sin descansar. Con el látigo no pisa: el látigo regresa por donde vino (el revés).
local SIGUE, REVES, CERCA = 0.4, 0.65, 24 -- cerca: hasta donde todavía te alcanzan bien las grietas
local function tajo(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	local dir = encara(m, pos)
	local aviso = if furia then 0.75 else 0.85
	local largo = if furia then alcanza(m, pos, 32, 58) else 26
	anunciar(m, "tajo", aviso, { latigo = furia, largo = largo })
	zonaAvisada(m, { tipo = "abanico", pos = plano(m.pos), dir = dir, r0 = 7, r1 = largo, angulo = 150, orden = "derecha", paso = 2 }, aviso, m.info.dano * 1.05, "empujar")
	if furia then
		luego(m, aviso + 0.1, function()
			anunciar(m, "reves", REVES, { largo = largo })
			zonaAvisada(m, { tipo = "abanico", pos = plano(m.pos), dir = dir, r0 = 7, r1 = largo, angulo = 150, orden = "izquierda", paso = 2 }, REVES, m.info.dano, "empujar")
		end)
		m.ocupado = ahora + aviso + 0.1 + REVES + 0.7
	else
		luego(m, aviso + SIGUE, function()
			local p, d = cercano(m)
			if p and d < CERCA then
				pisoton(m, p, Tacticas.ahora(m))
			end
		end)
		m.ocupado = ahora + aviso + SIGUE + 0.2 -- lo que le falta para enderezarse si no pisa
	end
end

-- ===== Juicio de obsidiana ===== : clava la espada y brota una cruz de picos; la espada queda atorada y él, abierto.
-- Con el látigo la cruz sale primero recta y luego en equis.
local CLAVA, ATORADA, OTRA = 1.2, 1.35, 0.8
local FRENTE, LADOS, ATRAS, ANCHO = 27, 21, 15, 6
local AL_FRENTE = 11 -- a qué distancia de él la clava
local DURAN = 6 -- los picos, de estorbo
local function juicio(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	local dir = encara(m, pos)
	local punto = plano(m.pos) + dir * AL_FRENTE + derecha(dir) * 2 -- el brazo largo de la cruz pasa por donde estabas…
	local frente = alcanza(m, pos, FRENTE + AL_FRENTE, 58) - AL_FRENTE -- …y llega hasta ahí
	local abierto = ATORADA + (if furia then OTRA else 0)
	anunciar(m, "juicio", CLAVA, { punto = punto, dir = dir, doble = furia, atorada = abierto, frente = frente, lados = LADOS, atras = ATRAS, ancho = ANCHO, duran = DURAN })
	local una = {} -- a quien le dio la primera cruz, la equis ya no le hace nada
	zonaAvisada(m, { tipo = "cruz", pos = punto, dir = dir, ancho = ANCHO, frente = frente, lados = LADOS, atras = ATRAS }, CLAVA, m.info.dano * 1.25, if furia then "empujar" else "elevar", { una = una })
	luego(m, CLAVA, function()
		Tacticas.abrir(m, abierto)
		local s = de(m)
		local hasta = Tacticas.ahora(m) + DURAN
		for _, brazo in { { dir, frente }, { derecha(dir), LADOS }, { -derecha(dir), LADOS }, { -dir, ATRAS } } :: { { any } } do
			for i = 1, math.floor((brazo[2] + ANCHO / 2) / ANCHO) do
				table.insert(s.picos, { pos = punto + brazo[1] * (i * ANCHO), hasta = hasta })
			end
		end
		if furia then
			zonaAvisada(m, { tipo = "cruz", pos = punto, dir = girar(dir, 45), ancho = ANCHO, frente = LADOS, lados = LADOS, atras = LADOS }, OTRA, m.info.dano * 1.15, "elevar", { una = una })
		end
	end)
	m.ocupado = ahora + CLAVA + abierto + 0.55
end

-- ===== Ariete del escudo ===== : carrera de verdad por un carril. Si en el carril quedó un pico, se estrella con él: lo rompe
-- y queda aturdido con la guardia abierta. El carril se dibuja sólo hasta donde va a llegar.
local TOMA, CARRIL, MEDIO_CARRIL, RAPIDO = 1, 46, 6, 46 / 0.7
local PATIO = 55 -- hasta dónde llega corriendo, desde el centro de su arena: no se sale a la lava
local ATURDIDO = 2.5
local CORTO = 18 -- con menos carril que esto no embiste
local VUELO, DE_LLENO = 13, 4 -- lo menos que corre antes de un pico para estrellarse con él, y qué tan centrado le da
local function ariete(m: Enemigo, pos: Vector3, ahora: number)
	local dir = encara(m, pos)
	local desde = plano(m.pos)
	-- hasta dónde cabe la carrera
	local largo = CARRIL
	local fuera = plano(desde - m.casa)
	local b, c = fuera:Dot(dir), fuera:Dot(fuera) - PATIO * PATIO
	if c < 0 then
		largo = math.min(largo, -b + math.sqrt(b * b - c))
	else
		largo = 12
	end
	local pared = workspace:Raycast(m.pos + Vector3.new(0, 2.5, 0), dir * (largo + m.info.radio), Combate.rayos)
	if pared then
		largo = math.max(8, pared.Distance - m.info.radio)
	end
	if largo < CORTO then -- arrinconado contra la orilla no hay carrera que valga: pisa
		pisoton(m, pos, ahora)
		return
	end
	-- ¿hay un pico en el camino que siga en pie cuando llegue?
	local s = de(m)
	local choca: Pico?, donde = nil, largo
	for _, p in s.picos do
		local r = p.pos - desde
		local a, d = r:Dot(dir), r:Dot(derecha(dir))
		-- los que tiene pegados los atropella sin sentirlos, y a los de la orilla los roza: para estrellarse necesita venir con
		-- vuelo y darle de lleno. (La cruz nace a un lado de donde te apuntó: hay que acomodarse detrás de ella a propósito.)
		if a > VUELO and a - 5 < donde and math.abs(d) < DE_LLENO and p.hasta > Tacticas.ahora(m) + TOMA + (a - 5) / RAPIDO then
			choca, donde = p, a - 5
		end
	end
	local corre = donde / RAPIDO
	local carril: Formas.Forma = { tipo = "carril", pos = desde, dir = dir, largo = donde + (if choca then 5 else 0), ancho = MEDIO_CARRIL * 2 }
	anunciar(m, "ariete", TOMA, { corre = corre, pico = choca and choca.pos, largo = donde })
	Tacticas.efecto(m, "zona", desde, { forma = carril, dur = TOMA })
	local una = {}
	local fin = desde + dir * donde
	luego(m, TOMA, function()
		local va = 0
		Tacticas.mientras(m, function(dt)
			local antes = va
			va = math.min(donde, va + RAPIDO * dt)
			m.pos = Vector3.new(desde.X, m.pos.Y, desde.Z) + dir * va
			for i = #s.picos, 1, -1 do
				local r = s.picos[i].pos - desde
				if s.picos[i] ~= choca and r:Dot(dir) < va + 6 and r:Dot(dir) > -4 and math.abs(r:Dot(derecha(dir))) < MEDIO_CARRIL + 1.5 then
					table.remove(s.picos, i)
				end
			end
			-- el escudo va por delante: pega a quien alcanza en este paso
			Tacticas.pegar(m, function(q)
				local r = plano(q) - desde
				local a = r:Dot(dir)
				return a >= antes - 2 and a <= va + 6 and math.abs(r:Dot(derecha(dir))) <= MEDIO_CARRIL and Formas.dentro(carril, q)
			end, m.info.dano * 1.25, "empujar", nil, { una = una, direccion = (dir + derecha(dir) * 0.5).Unit, empuja = 70 })
			return va < donde
		end)
	end)
	if choca then
		local pico = choca
		luego(m, TOMA + corre - 0.1, function()
			anunciar(m, "choque", 0.1, { pico = pico.pos, dura = ATURDIDO })
		end)
		luego(m, TOMA + corre, function()
			Tacticas.abrir(m, ATURDIDO)
			for i = #s.picos, 1, -1 do
				if (s.picos[i].pos - pico.pos).Magnitude < 4 then
					table.remove(s.picos, i)
				end
			end
		end)
		m.ocupado = ahora + TOMA + corre + ATURDIDO + 0.6
	else
		-- remata con el canto del escudo donde termina
		local remate = math.max(0.6, corre + 0.25)
		luego(m, TOMA + corre + 0.25 - remate, function()
			zonaAvisada(m, { tipo = "cuadro", pos = fin + dir * 4, medio = 8 }, remate, m.info.dano * 1.1, "empujar", { una = una })
		end)
		m.ocupado = ahora + TOMA + corre + 0.25 + 0.45
	end
end

-- ===== Látigo en círculo ===== : una vuelta completa a ras del piso (se salta, o se espera pegado a él) y luego lo recoge
-- hacia adentro. La corona va en ocho gajos que pegan conforme pasa el látigo: empieza atrás y sigue por su derecha.
local GIRA, VUELTA, RECOGE, ENREDADO = 1.1, 0.56, 0.5, 1.2
local function circulo(m: Enemigo, pos: Vector3, ahora: number)
	local dir = encara(m, pos)
	local centro = plano(m.pos)
	local una = {}
	anunciar(m, "circulo", GIRA, { vuelta = VUELTA, recoge = RECOGE, enredado = ENREDADO })
	for i = 0, 7 do -- (46 y no 45 grados: que entre dos gajos no quede una rendija)
		zonaAvisada(m, { tipo = "abanico", pos = centro, dir = girar(dir, 157.5 - i * 45), r0 = 10, r1 = 32, angulo = 46, orden = "derecha", alto = 4.6 }, GIRA + (i + 0.5) * VUELTA / 8, m.info.dano * 1.15, "empujar", { una = una })
	end
	local aviso = 0.9
	luego(m, GIRA + VUELTA + RECOGE - aviso, function()
		zonaAvisada(m, { tipo = "corona", pos = centro, r0 = 0, r1 = 14, orden = "fuera" }, aviso, m.info.dano, nil)
	end)
	luego(m, GIRA + VUELTA + RECOGE, function()
		Tacticas.abrir(m, ENREDADO)
	end)
	m.ocupado = ahora + GIRA + VUELTA + RECOGE + ENREDADO + 0.3
end

-- ===== Tijera espectral ===== : sus brazos de sombra cortan en equis sobre el más lejano y, medio segundo después, en cruz
-- en el mismo lugar. Mientras tanto el cuerpo sigue caminando. Con varios jugadores marca también al que le sigue.
local CORTE, SEGUNDO = 0.9, 0.5
local EQUIS, RECTA = Vector3.new(1, 0, -1).Unit, Vector3.new(0, 0, -1)
local function tijera(m: Enemigo, ahora: number)
	local lejos: { { p: Vector3, d: number } } = {}
	for b in Combate.entidades do
		local j = b.jugador
		local p = if j then Tacticas.valido(m, j) else nil
		if p then
			table.insert(lejos, { p = plano(p), d = plano(p - m.pos).Magnitude })
		end
	end
	table.sort(lejos, function(a: { p: Vector3, d: number }, b: { p: Vector3, d: number })
		return a.d > b.d
	end)
	local puntos: { Vector3 } = {}
	for i = 1, math.min(#lejos, 2) do
		local x = lejos[i]
		-- sus sombras no llegan más lejos que esto
		table.insert(puntos, if x.d > 45 then plano(m.pos) + (x.p - plano(m.pos)).Unit * 45 else x.p)
	end
	if #puntos == 0 then
		return
	end
	anunciar(m, "tijera", CORTE, { puntos = puntos, otra = SEGUNDO })
	local unaEquis, unaRecta = {}, {}
	for _, c in puntos do
		zonaAvisada(m, { tipo = "cruz", pos = c, dir = EQUIS, ancho = 6, frente = 17, lados = 17, atras = 17 }, CORTE, m.info.dano * 1.1, nil, { una = unaEquis, tono = "ESPECTRO" })
	end
	local aviso = 0.6
	luego(m, CORTE + SEGUNDO - aviso, function()
		for _, c in puntos do
			zonaAvisada(m, { tipo = "cruz", pos = c, dir = RECTA, ancho = 6, frente = 17, lados = 17, atras = 17 }, aviso, m.info.dano * 1.1, nil, { una = unaRecta, tono = "ESPECTRO" })
		end
	end)
	m.ocupado = ahora + 0.55 -- sólo se detiene a mandarlas (y lo que siga no cae junto con la cruz)
end

local DE_PIE = 1.4 -- cuándo revienta la armadura, dentro de sus 3.2 s de transformación
local CAMBIO = 3.2
local Plan: Tacticas.Plan = {
	-- si al empezar su ronda estás lejos, en calma embiste y con la espada encima; el látigo no lo necesita: se alarga hasta donde estás
	acercarse = 2,
	acercarseFuria = 1,
	alerta = function(m, ahora)
		local _, pos = Tacticas.buscar(m)
		if pos then
			encara(m, pos)
		end
		anunciar(m, "alerta", 0.5)
		m.ocupado = ahora + 1.6
	end,
	-- presión (tajo y, si no te alejas, pisotón), el ariete que cruza la arena (y otro tajo al llegar, si venía de lejos) y el juicio, que lo deja atorado. Quien después
	-- del juicio se aleja detrás de los picos lo hace embestir contra ellos.
	calma = {
		enCalma(tajo),
		enCalma(function(m, pos, ahora)
			de(m).corrio = plano(pos - m.pos).Magnitude > 30
			ariete(m, pos, ahora)
		end),
		enCalma(function(m, pos, ahora, furia)
			if de(m).corrio then -- tuvo que cruzar la arena por ti: llega con el tajo
				tajo(m, pos, ahora, furia)
			else
				m.turno = 4
				juicio(m, pos, ahora, furia)
			end
		end),
		enCalma(juicio),
	},
	furia = {
		tajo,
		function(m, pos, ahora, furia)
			tijera(m, ahora)
			if m.vida < m.vidaMax * 0.3 then -- al final la tijera se encima con el tajo
				luego(m, 0.35, function()
					local _, p = Tacticas.buscar(m)
					tajo(m, p or pos, Tacticas.ahora(m), furia)
				end)
				m.ocupado = ahora + 0.35 + 0.8 + 0.1 + REVES + 0.7
			end
		end,
		juicio,
		function(m, pos, ahora)
			local _, d = cercano(m)
			if d < 14 then
				circulo(m, pos, ahora)
			else
				pisoton(m, pos, ahora)
			end
		end,
	},
	cambio = function(m, ahora)
		anunciar(m, "fase", DE_PIE, { sigue = CAMBIO - DE_PIE })
		m.ocupado = ahora + CAMBIO + 0.2
		Tacticas.intocable(m, CAMBIO - 0.3)
		de(m).picos = {}
		luego(m, DE_PIE, function()
			m.raiz:SetAttribute("Fase", 2)
			-- la armadura revienta: empuja, casi sin daño
			local centro = plano(m.pos)
			Tacticas.pegar(m, function(q)
				return plano(q - centro).Magnitude < 30
			end, 1, "empujar", centro, { empuja = 60 })
		end)
	end,
}
return Plan
