--!strict
-- Faraón Maldito: un busto que flota y manda desde lejos. Con la máscara puesta enseña a leer el piso (sal del carril, cambia
-- de casilla, cruza por el hueco, deja el sello); con el cráneo afuera suma el rayo que barre, el corral que se cierra y la cobra.
-- Su premio es el corazón: después del Muro y los Sellos (y del Cerco y el Juicio) se queda sin aire y abre las costillas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Formas = require(Compartido:WaitForChild("Formas"))
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)

type Enemigo = Tacticas.Enemigo
local anunciar, luego, plano, azar = Tacticas.anunciar, Tacticas.luego, Tacticas.plano, Tacticas.azar
local V = Vector3.new
local TONO, ALTA = "VENENO", 4.9 -- lo que se salta pasa por debajo de esta altura (como las ondas)
-- Cuánto pega cada cosa, en veces su daño base: lo que se ve venir de frente (el gancho, el mayal), más; lo que te busca de lejos (la plaga, el
-- muro, la cobra), menos. Ninguna, ni sumada al charco (0.3), llega a media vida de alguien de su nivel.
local D = { gancho = 2.3, mayal = 2.2, onda = 1.3, plaga = 1.1, muro = 1.2, sello = 1.8, charco = 0.3, juicio = 1.9, vaso = 1.7, cerco = 1.4, mordida = 0.9 }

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
-- Al cuadrito más cercano: así el aviso y el golpe caen parejos en la rejilla.
local function rejilla(p: Vector3, paso: number): Vector3
	return V(math.round(p.X / paso) * paso, 0, math.round(p.Z / paso) * paso)
end
-- Cada vez le toca a otro (en los jefes nadie más usa `golpes`).
local function siguiente(m: Enemigo): number
	m.golpes += 1
	return m.golpes
end
local function libre(m: Enemigo, desde: Vector3, hacia: Vector3): boolean
	local jefe = m.info.jefe
	local d = hacia - desde
	return (not jefe or Config.dentro(jefe.zona, hacia)) and (d.Magnitude < 0.5 or workspace:Raycast(desde + V(0, 2.5, 0), d, Combate.rayos) == nil)
end

-- ===== Mordida de la cobra ===== : un cuadro chico y rápido que deja veneno.
-- Con el cráneo afuera la cobra pelea por su cuenta: cada tanto le tira a quien esté más cerca, haga él lo que haga. Sólo descansa
-- cuando él se queda sin aire. Pega poco, pero no deja quedarse quieto.
local MORDIDA, CADA = 0.6, 2
local function morder(m: Enemigo, pos: Vector3)
	local d = plano(pos - m.pos)
	local punto = rejilla(plano(m.pos) + (if d.Magnitude > 26 then d.Unit * 26 else d), 2)
	anunciar(m, "mordida", MORDIDA, { punto = punto })
	Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = punto, medio = 2 }, MORDIDA, m.info.dano * D.mordida, "quemar", { tono = TONO })
end
-- En la raíz: `Cobra`, cuándo vuelve a morder; `CobraCerca`, hasta cuándo sólo alcanza a los que están pegados a él.
local function despertar(m: Enemigo, espera: number)
	m.raiz:SetAttribute("Cobra", Tacticas.ahora(m) + espera)
	m.raiz:SetAttribute("CobraCerca", 0)
	Tacticas.mientras(m, function()
		local ahora = Tacticas.ahora(m)
		local sigue = m.raiz:GetAttribute("Cobra")
		if m.fase ~= 2 or type(sigue) ~= "number" then
			return false
		elseif os.clock() < (m.entidad.abierto or 0) then
			if sigue < ahora + 1 then
				m.raiz:SetAttribute("Cobra", ahora + 1)
			end
		elseif ahora >= sigue then
			m.raiz:SetAttribute("Cobra", ahora + CADA)
			local cual: Vector3?, cerca = nil, if ahora < ((m.raiz:GetAttribute("CobraCerca") :: number?) or 0) then 9.5 else 40
			for _, p in presentes(m) do
				local d = plano(p - m.pos).Magnitude
				if d < cerca then
					cual, cerca = p, d
				end
			end
			if cual then
				morder(m, cual)
			end
		end
		return true
	end)
end
-- La siguiente mordida sale en `espera` segundos; durante `pegados`, sólo a quien esté junto a él.
local function azuzar(m: Enemigo, espera: number, pegados: number?)
	if m.raiz:GetAttribute("Cobra") then
		m.raiz:SetAttribute("Cobra", Tacticas.ahora(m) + espera)
		m.raiz:SetAttribute("CobraCerca", Tacticas.ahora(m) + (pegados or 0))
	end
end

-- ===== Gancho del pastor ===== : el cayado cae al final del carril y lo recorre hacia él, arrastrando a quien siga dentro.
-- Un segundo después azota con el mayal frente al pecho: a quien jaló le da tiempo de quitarse (con el cráneo afuera, lo remata la cobra).
local GANCHO, MAYAL = 0.9, 0.95
local CERCA, MEDIO = 14, 23 -- desde su centro: más cerca que esto no jala; entre los dos, la mitad
local function enganchar(m: Enemigo, pos: Vector3, aviso: number, remata: boolean)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local centro = plano(m.pos)
	local lejos = math.clamp(plano(pos - m.pos).Magnitude + 6, 20, 32)
	local f: Formas.Forma = { tipo = "carril", pos = centro + dir * 5, dir = dir, largo = lejos - 5, ancho = 4, orden = "fuera" }
	anunciar(m, "gancho", aviso, { lejos = lejos, remata = remata })
	Tacticas.efecto(m, "zona", f.pos, { forma = f, dur = aviso, tono = TONO })
	luego(m, aviso, function()
		local una = {}
		for _, x in { { 0, CERCA, 0 }, { CERCA, MEDIO, 45 }, { MEDIO, 99, 90 } } do -- todos quedan frente a él, nadie lo atraviesa
			Tacticas.pegar(m, function(p)
				local r = plano(p - centro).Magnitude
				return r >= x[1] and r < x[2] and Formas.dentro(f, p)
			end, m.info.dano * D.gancho, if x[3] > 0 then "atraer" else nil, centro, { una = una, empuja = x[3] })
		end
	end)
	if remata then
		luego(m, aviso - 0.1, function() -- se ve desde antes de que el gancho llegue
			Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = centro + dir * 10, dir = dir, medio = 5 }, MAYAL + 0.1, m.info.dano * D.mayal, nil, { tono = TONO })
		end)
		luego(m, aviso + MAYAL, function() -- el azote levanta el piso: se salta
			Tacticas.ondaCuadrada(m, centro + dir * 10, 5, 26, 30, m.info.dano * D.onda, TONO)
		end)
	end
end
local OTRO = 0.75 -- el segundo gancho avisa menos: ya lo conoces
local function gancho(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	enganchar(m, pos, GANCHO, not furia)
	if furia then
		azuzar(m, GANCHO + 0.25)
		m.ocupado = ahora + GANCHO + 0.25 + MORDIDA + 0.2
	else
		local segundo = GANCHO + MAYAL + 0.35
		luego(m, segundo, function()
			local _, p = Tacticas.buscar(m)
			enganchar(m, p or pos, OTRO, true)
		end)
		m.ocupado = ahora + segundo + OTRO + MAYAL + 0.5
	end
end

-- ===== Plaga de escarabajos ===== : un tablero bajo cada quien; caen en unas casillas y luego en las otras.
local PLAGA, OLA = 1.1, 0.7
local TABLERO, CASILLA = 24, 8
local function plaga(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	-- a cada 16 studs: dos tableros vecinos casan casilla con casilla
	local centros: { Vector3 } = {}
	for _, p in presentes(m) do
		local c = rejilla(p, CASILLA * 2)
		if #centros < 3 and not table.find(centros, c) then
			table.insert(centros, c)
		end
	end
	if #centros == 0 then
		centros[1] = rejilla(plano(pos), CASILLA * 2)
	end
	local olas = if furia then 5 else 4
	anunciar(m, "plaga", PLAGA, { centros = centros, medio = TABLERO, casilla = CASILLA, ola = OLA, olas = olas })
	for i = 0, olas - 1 do
		luego(m, if i == 0 then 0 else PLAGA + (i - 1) * OLA, function()
			local una = {}
			for _, c in centros do
				Tacticas.zonaAvisada(m, { tipo = "tablero", pos = c, medio = TABLERO, casilla = CASILLA, turno = i % 2 }, if i == 0 then PLAGA else OLA, m.info.dano * D.plaga, nil, { una = una, tono = TONO })
			end
		end)
	end
	m.ocupado = ahora + PLAGA + (olas - 1) * OLA - 0.6 -- las últimas caen mientras él ya prepara otra cosa
end

-- ===== Muro de arena ===== : cruza la arena hacia quien mira; se pasa por dos huecos que nunca están donde la vez pasada.
local MURO, ANCHO, HUECO = 1.2, 60, 7
local function levantar(m: Enemigo, pos: Vector3)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local derecha = V(-dir.Z, 0, dir.X)
	local desde = plano(pos)
	local lado = if siguiente(m) % 2 == 0 then 1 else -1
	-- uno a unos pasos de a quien mira (del lado que no esté tapado) y otro más lejos, del otro lado
	local cerca, lejos = azar:NextNumber(6.5, 10.5), azar:NextNumber(14, 21)
	local uno, otro = 0, -lado * lejos
	for _, x in { lado * cerca, -lado * cerca } do
		if libre(m, desde, desde + derecha * x) then
			uno = x
			break
		end
	end
	if uno ~= 0 then
		otro = if uno > 0 then -lejos else lejos
	end
	local huecos = { { uno - HUECO / 2, uno + HUECO / 2 }, { otro - HUECO / 2, otro + HUECO / 2 } }
	anunciar(m, "muro", MURO)
	Tacticas.muro(m, {
		pos = plano(m.pos) + dir * 8, dir = dir, ancho = ANCHO, huecos = huecos, recorre = 42, vel = 22, alto = 12, aviso = MURO, tono = "ARENA",
		dano = m.info.dano * D.muro, efecto = "empujar", empuja = 70,
	})
end
local function muro(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	levantar(m, pos)
	if furia then -- con el cráneo afuera son dos, con los huecos en otro lado
		luego(m, MURO + 0.2, function()
			local _, p = Tacticas.buscar(m)
			levantar(m, p or pos)
		end)
		m.ocupado = ahora + MURO * 2 + 0.2 + 0.4
	else -- empujarlo lo deja sin aire
		luego(m, MURO + 0.45, function()
			Tacticas.abrir(m, 2)
		end)
		m.ocupado = ahora + MURO + 0.45 + 2
	end
end

-- ===== Sellos del juicio ===== : tres tandas. En cada una, un sello bajo cada quien (y a veces otros en cruz alrededor de a quien
-- mira); estallan uno tras otro y dejan el piso maldito un momento. Quien se queda parado o corre derecho, cae.
local SELLOS, OTROS, ENTRE, SELLO = 1.3, 1.1, 0.2, 4
local CRUZ = { V(0, 0, -13), V(13, 0, 0), V(0, 0, 13), V(-13, 0, 0), V(13, 0, -13), V(13, 0, 13), V(-13, 0, 13), V(-13, 0, -13) }
local function sellar(m: Enemigo, pos: Vector3, aviso: number, cruz: { Vector3 }, primera: boolean)
	local jefe = m.info.jefe
	local puntos: { Vector3 }, esperas: { number } = {}, {}
	local function sello(p: Vector3, espera: number)
		if #puntos < 12 and not table.find(puntos, p) and (not jefe or Config.dentro(jefe.zona, p)) then
			table.insert(puntos, p)
			table.insert(esperas, espera)
		end
	end
	for _, p in presentes(m) do
		sello(rejilla(p, 2), 0)
	end
	local centro = rejilla(plano(pos), 2)
	sello(centro, 0)
	for i, d in cruz do
		sello(centro + d, i * ENTRE)
	end
	anunciar(m, if primera then "sellos" else "sello", aviso, { puntos = puntos, esperas = esperas, medio = SELLO })
	local una = {}
	for i, p in puntos do
		local f: Formas.Forma = { tipo = "cuadro", pos = p, medio = SELLO }
		Tacticas.zonaAvisada(m, f, aviso + esperas[i], m.info.dano * D.sello, nil, { una = una, tono = TONO })
		luego(m, aviso + esperas[i], function()
			Tacticas.charco(m, f, 1.4, m.info.dano * D.charco, TONO)
		end)
	end
end
local function sellos(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
	-- cada tanda empieza a estallar cuando la anterior ya acabó: nunca truenan dos sellos a la vez
	local ejes, puntas = { CRUZ[1], CRUZ[2], CRUZ[3], CRUZ[4] }, { CRUZ[5], CRUZ[6], CRUZ[7], CRUZ[8] }
	local tandas = if furia then { ejes, puntas, {} } else { ejes, {}, {} }
	local cuando = 0
	for i, cruz in tandas do
		local aviso = if i == 1 then SELLOS else OTROS
		luego(m, cuando, function()
			local _, p = Tacticas.buscar(m)
			sellar(m, p or pos, aviso, cruz, i == 1)
		end)
		cuando += aviso + #cruz * ENTRE + (if i < #tandas then ENTRE - OTROS else 0)
	end
	if furia then
		m.ocupado = ahora + cuando + 0.3
	else
		luego(m, cuando + 0.3, function()
			Tacticas.abrir(m, 2)
		end)
		m.ocupado = ahora + cuando + 0.3 + 2
	end
end

-- ===== Juicio del cráneo ===== : se aleja flotando y el rayo de la boca barre un cuarto de vuelta. Se libra pegado a él,
-- lejos o saliendo del arco.
local RETIRO, JUICIO, BARRE = 0.7, 1, 1.6
local function juicio(m: Enemigo, pos: Vector3, ahora: number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	-- hasta dónde puede echarse atrás sin salirse ni chocar
	local inicio, fin = m.pos, m.pos
	for _, d in { 14, 10, 6 } do
		if libre(m, m.pos, m.pos - dir * (d + m.info.radio)) then
			fin = m.pos - dir * d
			break
		end
	end
	local t = 0
	Tacticas.mientras(m, function(dt)
		t += dt
		local f = math.min(1, t / RETIRO)
		m.pos = inicio:Lerp(fin, f * f * (3 - 2 * f))
		return f < 1
	end)
	local centro = plano(fin)
	local sentido = if siguiente(m) % 2 == 0 then 1 else -1
	-- lo mismo que cuenta el barrido: con esto el guion pone el rayo justo donde quema
	anunciar(m, "juicio", RETIRO + JUICIO, { pos = centro, dir = dir, angulo = 90, r0 = 12, r1 = 34, aviso = JUICIO, dura = BARRE, sentido = sentido })
	luego(m, RETIRO, function()
		Tacticas.barrido(m, { pos = centro, dir = dir, angulo = 90, r0 = 12, r1 = 34, aviso = JUICIO, dura = BARRE, sentido = sentido, tono = TONO, alto = 14, dano = m.info.dano * D.juicio, efecto = nil })
	end)
	azuzar(m, RETIRO + JUICIO + 0.1, RETIRO + JUICIO + BARRE + 0.2) -- pegado a él no llega el rayo, pero sí la cobra
	local acaba = RETIRO + JUICIO + BARRE
	luego(m, acaba + 0.3, function() -- se vació
		Tacticas.abrir(m, 2)
	end)
	m.ocupado = ahora + acaba + 0.3 + 2
end

-- ===== Cerco de los cuatro ===== : los vasos caen en las esquinas de un cuadro alrededor de alguien, se unen con rayos y el
-- corral se cierra arrastrándolos al centro. El rayo va a la altura de la rodilla: se salta.
local CERCO, QUIETO, CIERRA = 1.2, 0.8, 1.5
local LADO, JUNTOS, GRUESO = 14, 3, 0.9
local function corral(m: Enemigo, centro: Vector3, dano: number, tocados: { [Combate.Entidad]: boolean })
	local vel = (LADO - JUNTOS) / CIERRA
	local t = -QUIETO
	Tacticas.mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local j = b.jugador
			local p = if j and not tocados[b] then b.posicion() else nil
			if j and p and p.Y - centro.Y < ALTA then
				local suyo = t - math.clamp(j:GetNetworkPing(), 0, 0.25) -- por dónde va en su pantalla
				local r = LADO - vel * math.max(0, suyo)
				local d = math.max(math.abs(p.X - centro.X), math.abs(p.Z - centro.Z))
				local barre = if suyo > 0 then vel * dt else 0
				-- al juntarse los vasos, lo de en medio truena de una vez
				if suyo > -QUIETO + 0.1 and d <= r + GRUESO + barre and (d >= r - GRUESO or r <= JUNTOS) then
					tocados[b] = true
					Combate.golpear(m.entidad, b, dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, centro = centro })
				end
			end
		end
		return t < CIERRA + 0.25
	end)
end
local function cerco(m: Enemigo, pos: Vector3, ahora: number)
	m.mira = Tacticas.haciaJugador(m, pos)
	local quienes = presentes(m)
	local centro = rejilla(if #quienes > 0 then quienes[siguiente(m) % #quienes + 1] else plano(pos), 2)
	anunciar(m, "cerco", CERCO, { centro = centro, medio = LADO, quieto = QUIETO, cierra = CIERRA, juntos = JUNTOS })
	local una = {} -- de todo el cerco, a cada quien le toca un solo golpe
	for _, e in { V(1, 0, -1), V(1, 0, 1), V(-1, 0, 1), V(-1, 0, -1) } do
		Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = centro + e * LADO, medio = 4 }, CERCO, m.info.dano * D.vaso, "empujar", { una = una, tono = TONO })
	end
	Tacticas.zonaAvisada(m, { tipo = "marco", pos = centro, medio = LADO, ancho = 2, alto = 4.6 }, CERCO, m.info.dano * D.cerco, nil, { una = una, tono = TONO })
	luego(m, CERCO, function() -- el rayo ya quema desde que se enciende, aunque todavía no se mueva
		corral(m, centro, m.info.dano * D.cerco, una)
	end)
	local acaba = CERCO + QUIETO + CIERRA
	luego(m, acaba, function() -- los vasos chocan en medio y el golpe sale hacia fuera: se salta
		Tacticas.ondaCuadrada(m, centro, JUNTOS, 30, 30, m.info.dano * D.onda, TONO)
	end)
	luego(m, acaba + 0.2, function() -- sin sus vasos queda indefenso
		Tacticas.abrir(m, 2)
	end)
	m.ocupado = ahora + acaba + 0.2 + 2
end

-- La máscara se parte: silencio, se abre de golpe (aparta a los de cerca sin lastimar) y, ya con el cráneo afuera, ruge.
local SILENCIO, RUGE, TOTAL = 1.2, 1.9, 3.4
local Plan: Tacticas.Plan = {
	alerta = function(m, ahora)
		local _, pos = Tacticas.buscar(m)
		if pos then
			m.mira = Tacticas.haciaJugador(m, pos)
		end
		anunciar(m, "alerta", 0.8)
		m.ocupado = ahora + 1.8
	end,
	calma = { gancho, plaga, muro, gancho, sellos },
	-- dos de presión y uno que lo deja abierto, dos veces
	furia = {
		gancho,
		plaga,
		function(m, pos, ahora)
			cerco(m, pos, ahora)
		end,
		sellos,
		muro,
		function(m, pos, ahora)
			juicio(m, pos, ahora)
		end,
	},
	acercarse = 2,
	cambio = function(m, ahora)
		anunciar(m, "fase", SILENCIO, { ruge = RUGE })
		m.ocupado = ahora + TOTAL
		Tacticas.intocable(m, TOTAL)
		luego(m, SILENCIO, function()
			m.raiz:SetAttribute("Fase", 2)
			local centro = plano(m.pos)
			Tacticas.pegar(m, function(p)
				return plano(p - centro).Magnitude < 24
			end, 1, "empujar", centro, { empuja = 60 })
		end)
		luego(m, SILENCIO + RUGE, function()
			Tacticas.ondaCuadrada(m, plano(m.pos), 8, 56, 32, m.info.dano * D.onda, TONO)
		end)
		despertar(m, TOTAL + 1.5)
	end,
}
return Plan
