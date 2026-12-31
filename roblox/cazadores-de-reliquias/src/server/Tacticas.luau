--!strict
-- Las formas de atacar que comparten los enemigos: círculos y franjas que avisan en el piso, orbes, embestidas y, para
-- los jefes de cuadritos, losas marcadas, ondas que se saltan y puntos que persiguen. Aquí se decide el daño; cómo se ve
-- es cosa de cada pantalla.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Formas = require(Compartido:WaitForChild("Formas"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)

export type Enemigo = {
	tipo: string, info: Config.InfoEnemigo, raiz: BasePart, entidad: Combate.Entidad,
	casa: Vector3, pos: Vector3, mira: Vector3, vida: number, vidaMax: number, vivo: boolean,
	objetivo: Player?, paseo: Vector3, ocupado: number, -- hasta cuándo está atacando
	ataca: number, golpes: number, -- hasta cuándo le toca su turno de pegar, y cuántos lleva
	listo: number, empuje: Vector3, empujeHasta: number, vuelo: number, -- vuelo: cuándo lo levantaron por los aires
	ultima: string?, -- la última reliquia que lo golpeó
	-- jefe
	persigue: number, callado: number, -- cuánto lleva detrás de alguien sin alcanzarlo, y hasta cuándo no vuelve a gruñir
	turno: number, carga: Vector3?, cargaHasta: number, cargaTiempo: number, cargaVel: number, cargaAncho: number, cargados: { [Combate.Entidad]: boolean }, vistos: { [Player]: boolean }, vacio: number, recupera: boolean,
	fase: number, -- 2 desde que se transforma a media vida
	pelea: number, -- cambia cada vez que la pelea vuelve a empezar: lo que quedó pendiente de la anterior ya no cuenta
	altos: { [Player]: number }, -- segundos que lleva cada quien parado donde no lo alcanza
	despierta: number?, -- cuándo le toca despertar: un momento después de que se cierra su cortina
	respiro: number?, -- lo que espera de más antes de atacar, si alguien lo ve por primera vez; ya despierto, 0
	ritmo: number, base: number, desde: number, -- su propio reloj (ver Tacticas.ahora)
	sobra: number, -- qué tanto les sobra nivel a todos los que pelean con él, de 0 a 1 (ver Tacticas.sobran)
	acoso: number, huellas: { [Combate.Entidad]: Huella }, -- a quién presiona de lejos (ver Tacticas.acosa)
}
-- Por dónde anda alguien, hacia dónde va y cuánto lleva lejos del jefe.
export type Huella = { p: Vector3, va: Vector3, lejos: number }
export type Ataque = (m: Enemigo, pos: Vector3, ahora: number, furia: boolean) -> ()
-- Cómo pelea un jefe. Los ataques se usan en orden.
export type Plan = {
	calma: { Ataque },
	furia: { Ataque }, -- con menos de media vida
	alerta: ((m: Enemigo, ahora: number) -> ())?, -- al ver entrar al primero
	cambio: ((m: Enemigo, ahora: number) -> ())?, -- cómo se transforma a media vida (una vez por pelea)
	acercarse: number?, -- cuál ataque usa si el primero no te alcanza
	acercarseFuria: number?, -- …y cuál, si con menos de media vida es otro
	vuelve: ((m: Enemigo) -> ())?, -- la pelea vuelve a empezar: que no quede nada de la anterior
}

local Tacticas = {}
local azar = Random.new()
Tacticas.azar = azar

function Tacticas.plano(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local plano = Tacticas.plano

-- ===== El reloj de un jefe =====
-- Enojado, todo lo suyo va más aprisa: lo que avisa, lo que vuela, lo que camina y su muñeco en cada pantalla (cada gesto le dice a qué ritmo va).
-- Sus ataques cuentan el tiempo en ese reloj: `ahora`, `ocupado`, `listo`, lo que espera `luego` y el `dt` de `mientras`. Lo que comparte con los demás
-- (aturdido, lento, intocable, abierto, cerrado) va en el de todos, os.clock(). Con ritmo 1 los dos marcan lo mismo.
function Tacticas.ahora(m: Enemigo): number
	return m.base + (os.clock() - m.desde) * m.ritmo
end
-- Cambia de ritmo sin que la hora brinque. Sólo entre un ataque y otro: lo que ya empezó termina parejo.
function Tacticas.acelera(m: Enemigo, ritmo: number)
	if ritmo ~= m.ritmo then
		local t = os.clock()
		m.base, m.desde, m.ritmo = m.base + (t - m.desde) * m.ritmo, t, ritmo
	end
end
-- Lo que descansa entre un ataque y el que sigue. Acorralado casi no para: encadena.
function Tacticas.descanso(m: Enemigo, furia: boolean): number
	local comun = Config.Jefe.Descanso
	local suyo = (m.info.jefe and m.info.jefe.descanso) or comun
	local function entre(a: number, b: number): number -- a quienes les sobra nivel, ni el más tranquilo les da respiro
		return a + (math.min(a, b) - a) * m.sobra
	end
	return if not furia then entre(suyo.Calma, comun.Calma)
		elseif m.vida < m.vidaMax * Config.Jefe.Acorralado then entre(suyo.Final, comun.Final)
		else entre(suyo.Furia, comun.Furia)
end
-- No le entra nada durante esos segundos suyos.
function Tacticas.intocable(m: Enemigo, segundos: number)
	m.entidad.invulnerable = os.clock() + segundos / m.ritmo
end
-- Lo que sale a las pantallas va en el tiempo de todos: lo que dura se acorta y lo que corre se apura.
local DURAN, CORREN = { "dur", "dura", "aviso", "nace", "queda", "ve" }, { "vel" }
function Tacticas.efecto(m: Enemigo, tipo: string, pos: Vector3, d: { [string]: any })
	if m.ritmo ~= 1 then
		for _, campo in DURAN do
			if d[campo] then
				d[campo] /= m.ritmo
			end
		end
		for _, campo in CORREN do
			if d[campo] then
				d[campo] *= m.ritmo
			end
		end
	end
	Combate.efecto(tipo, pos, d)
end

-- ===== A quién =====
-- ¿Este jugador puede ser perseguido? No dentro del refugio; los jefes, en toda su arena y nada más;
-- los demás hasta cierta distancia de su casa, y más lejos si ya les pegó (nadie los vence de lejos sin que respondan).
function Tacticas.valido(m: Enemigo, j: Player): Vector3?
	local p = Jugadores.posicion(j)
	if not p or Config.dentro(Config.Pueblo, p) then
		return nil
	end
	local jefe = m.info.jefe
	if jefe then
		return if Config.dentro(jefe.zona, p) then p else nil
	end
	return if plano(p - m.casa).Magnitude < m.info.correa + (if m.entidad.usos[j] then 60 else 0) then p else nil
end
local valido = Tacticas.valido

function Tacticas.buscar(m: Enemigo): (Player?, Vector3?)
	local actual = m.objetivo
	if actual then
		local p = valido(m, actual)
		if p then
			return actual, p
		end
		m.objetivo = nil
	end
	-- un jefe ve a cualquiera que esté en su arena, por lejos que quede
	local mejor, mejorPos, mejorDist = nil :: Player?, nil :: Vector3?, if m.info.jefe then math.huge else m.info.alerta
	for _, j in Players:GetPlayers() do
		local p = valido(m, j)
		if p and (p - m.pos).Magnitude < mejorDist then
			mejor, mejorPos, mejorDist = j, p, (p - m.pos).Magnitude
		end
	end
	m.objetivo = mejor
	return mejor, mejorPos
end

function Tacticas.haciaJugador(m: Enemigo, pos: Vector3): Vector3
	local d = plano(pos - m.pos)
	return if d.Magnitude > 0.1 then d.Unit else m.mira
end
local haciaJugador = Tacticas.haciaJugador

-- ===== Cuentas de todos los jefes =====
function Tacticas.girado(dir: Vector3, grados: number): Vector3 -- positivo, hacia su izquierda
	return CFrame.Angles(0, math.rad(grados), 0) * dir
end
function Tacticas.derecha(dir: Vector3): Vector3
	return Vector3.new(-dir.Z, 0, dir.X)
end
function Tacticas.enRaya(p: Vector3, paso: number?): Vector3 -- acomodado a los cuadritos del piso
	local x = paso or 2
	return Vector3.new(math.round(p.X / x) * x, 0, math.round(p.Z / x) * x)
end
function Tacticas.volado(): number -- 1 o -1
	return if azar:NextNumber() < 0.5 then 1 else -1
end
-- Quiénes pelean en su arena.
function Tacticas.presentes(m: Enemigo): { Combate.Entidad }
	local lista: { Combate.Entidad } = {}
	for b in Combate.entidades do
		local j = b.jugador
		if j and valido(m, j) then
			table.insert(lista, b)
		end
	end
	return lista
end
-- Qué tanto les sobra nivel, de 0 a 1. Manda el de menos nivel de los que están adentro: con uno solo del suyo (o de menos) pelea a su paso de
-- siempre, para que nadie pague por el nivel de sus amigos.
function Tacticas.sobran(m: Enemigo): number
	local jefe, menos = m.info.jefe, math.huge
	for _, b in Tacticas.presentes(m) do
		local e = if b.jugador then Jugadores.estado(b.jugador) else nil
		if e then
			menos = math.min(menos, e.partida.nivel)
		end
	end
	return if jefe and menos < math.huge then math.clamp((menos - jefe.nivel) / Config.Jefe.Apura.Niveles, 0, 1) else 0
end
function Tacticas.alguien(m: Enemigo): Vector3?
	local lista = Tacticas.presentes(m)
	return if #lista > 0 then lista[azar:NextInteger(1, #lista)].posicion() else nil
end
-- Él se mueve solo hasta `a` en `seg` segundos.
function Tacticas.irA(m: Enemigo, a: Vector3, seg: number)
	local de, t = plano(m.pos), 0
	Tacticas.mientras(m, function(dt: number)
		t += dt
		local f = math.clamp(t / seg, 0, 1)
		local p = de:Lerp(plano(a), f * f * (3 - 2 * f))
		m.pos = Vector3.new(p.X, m.casa.Y, p.Z)
		return t < seg
	end)
end
-- Voltea poco a poco hacia quien persigue, durante `seg` segundos.
function Tacticas.voltear(m: Enemigo, seg: number)
	local t = 0
	Tacticas.mientras(m, function(dt: number)
		t += dt
		local _, p = Tacticas.buscar(m)
		if p then
			local a = haciaJugador(m, p)
			local va = m.mira:Lerp(a, 1 - math.exp(-9 * dt))
			m.mira = if va.Magnitude > 0.1 then va.Unit else Tacticas.derecha(a)
		end
		return t < seg
	end)
end

-- Avanza sin atravesar paredes: si choca, resbala a un lado.
function Tacticas.andar(m: Enemigo, dir: Vector3, distancia: number): boolean
	local altura = Vector3.new(0, 2.5, 0)
	local jefe = m.info.jefe
	for _, giro in { 0, 45, -45, 90, -90 } do
		local d = CFrame.Angles(0, math.rad(giro), 0):VectorToWorldSpace(dir)
		local choque = workspace:Raycast(m.pos + altura, d * (distancia + m.info.radio), Combate.rayos)
		if not choque then
			local nueva = m.pos + d * distancia
			if not Config.dentro(Config.Pueblo, nueva) and (not jefe or Config.dentro(jefe.zona, nueva)) then
				m.pos = nueva
				return true
			end
		end
	end
	return false
end

-- ===== Avisar =====
-- `datos`: lo que ese movimiento necesite para dibujarse (qué mano, cuánto dura…).
function Tacticas.anunciar(m: Enemigo, gesto: string, segundos: number, datos: { [string]: any }?)
	local d: { [string]: any } = datos or {}
	d.raiz, d.gesto, d.dur = m.raiz, gesto, segundos
	d.ritmo = if m.ritmo ~= 1 then m.ritmo else nil -- lo demás va en su reloj: su muñeco lleva el mismo
	Combate.efecto("gesto", m.pos, d)
end
local anunciar = Tacticas.anunciar

-- Si varias marcas salen juntas comparten esta lista, y a cada quien sólo le pega una aunque se encimen.
type Tocados = { [Combate.Entidad]: boolean }
local function primera(una: Tocados?, b: Combate.Entidad): boolean
	if not una then
		return true
	elseif una[b] then
		return false
	end
	una[b] = true
	return true
end

-- `cubo`: si es de los que vuelan como cubo con símbolo, su color.
function Tacticas.orbe(m: Enemigo, dir: Vector3, velocidad: number, dano: number, alcance: number, cubo: string?)
	Combate.proyectil(m.entidad, m.pos + Vector3.new(0, 3, 0) + dir * m.info.radio, dir, velocidad * m.ritmo, alcance, 1.5, m.info.elemento or "Hielo", 3, function(centro)
		if not cubo then
			Combate.efecto("explosion", centro, { pos = centro, familia = m.info.elemento, radio = 4, grande = false })
		end
		for _, b in Combate.enCirculo(m.entidad, centro, 3) do
			Combate.golpear(m.entidad, b, dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, centro = centro })
		end
	end, nil, cubo)
end

function Tacticas.anilloOrbes(m: Enemigo, cuantos: number, velocidad: number, cubo: string?)
	local giro = azar:NextNumber() * math.pi
	for i = 1, cuantos do
		if not m.vivo then
			return
		end
		local a = giro + i / cuantos * math.pi * 2
		Tacticas.orbe(m, Vector3.new(math.cos(a), 0, math.sin(a)), velocidad, m.info.dano * 0.6, 75, cubo)
	end
end

-- `como`: qué tan rápido, qué tan lejos y qué tan ancho; si no se dice, como un jefe.
function Tacticas.embestir(m: Enemigo, pos: Vector3, ahora: number, descanso: number, como: { vel: number, largo: number, ancho: number }?)
	anunciar(m, "carga", 0.9)
	if como then
		m.cargaVel, m.cargaTiempo, m.cargaAncho = como.vel, como.largo / como.vel, como.ancho
	end
	local dir = haciaJugador(m, pos)
	m.carga, m.mira = dir, dir
	m.cargados = {}
	m.cargaHasta = ahora + 0.9 + m.cargaTiempo
	m.ocupado = m.cargaHasta + descanso -- queda cansado: momento de atacar
	Tacticas.efecto(m, "avisoLinea", m.pos, { pos = m.pos, dir = dir, largo = if como then como.largo + m.info.radio else 65, ancho = if como then como.ancho else 16, dur = 0.9 })
end

-- ===== Lo que dura varios cuadros ===== : una onda que corre, un rayo que barre. Termina cuando la función contesta false.
local vivos: { (number) -> boolean } = {}
local sigue = false
local function seguir(f: (number) -> boolean, dt: number)
	sigue = f(dt)
end
RunService.Heartbeat:Connect(function(dt)
	for i = #vivos, 1, -1 do
		sigue = false -- si falla, se acaba
		Firme.hacer(seguir, vivos[i], math.min(dt, 0.2))
		if not sigue then
			table.remove(vivos, i)
		end
	end
end)
-- Sólo mientras siga la misma pelea. Un ataque termina al paso con que empezó, que es como se dibujó; lo que corre toda la pelea (`siempre`), al
-- que lleve el jefe.
function Tacticas.mientras(m: Enemigo, f: (number) -> boolean, siempre: boolean?)
	local pelea, suyo = m.pelea, m.ritmo
	table.insert(vivos, function(dt: number)
		return m.vivo and m.pelea == pelea and f(dt * (if siempre then m.ritmo else suyo))
	end)
end
function Tacticas.luego(m: Enemigo, segundos: number, f: () -> ())
	local pelea = m.pelea
	task.delay(segundos / m.ritmo, function()
		if m.vivo and m.pelea == pelea then
			f()
		end
	end)
end

-- Cada quien ve el golpe un instante después que el servidor, y su lugar llega otro instante tarde: lo que tarda su
-- conexión en ir y venir. Por eso a cada jugador se le revisa cuando ya llegó lo que hizo al verlo: si en su pantalla
-- alcanzó a quitarse, se salvó.
local TARDE = 0.25 -- a quien tiene peor conexión que esto ya no se le espera más
local function demora(b: Combate.Entidad): number
	local j = b.jugador
	return if j then math.clamp(j:GetNetworkPing(), 0, TARDE) else 0
end
function Tacticas.tarda(m: Enemigo, b: Combate.Entidad): number -- …contado en el reloj del jefe
	return demora(b) * m.ritmo
end
local tarda = Tacticas.tarda
local GRUESO, ALTA = 1.6, 4.9 -- de una onda o un muro bajito: llegan a medio cuerpo, con un salto normal pasan por debajo
-- `toca`: si ese lugar recibe el golpe.
export type Mas = {
	una: Tocados?, -- la lista que comparten varios golpes que salen juntos: a cada quien le pega sólo uno
	empuja: number?, -- con qué velocidad empuja o jala (55 o 50 si no se dice, durante 0.2 s)
	direccion: Vector3?, -- hacia dónde, si no es desde el centro
	tono: string?, -- color del aviso, por su nombre en Pixel; sin él, el rojo de siempre
	que: string?, -- lo que aparece ahí al golpear, si tiene su propio dibujo
}
local function pegar(m: Enemigo, toca: (Vector3) -> boolean, dano: number, efecto: any, centro: Vector3?, mas: Mas?)
	local pelea = m.pelea
	for b in Combate.entidades do
		if b.jugador then
			task.delay(demora(b), function()
				local p = b.posicion()
				if m.vivo and m.pelea == pelea and p and toca(p) and primera(mas and mas.una, b) then
					local hacia = mas and mas.direccion
					Combate.golpear(m.entidad, b, dano, {
						familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = efecto, duracion = 0.8, centro = if hacia then nil else centro, direccion = hacia, empuja = mas and mas.empuja,
					})
				end
			end)
		end
	end
end
Tacticas.pegar = pegar

-- Los enemigos chicos: marca un círculo en el suelo y golpea ahí después de `aviso` segundos. `suelto`: no pega con las manos, revienta su elemento.
function Tacticas.golpeAvisado(m: Enemigo, centro: Vector3, radio: number, aviso: number, dano: number, efecto: any, suelto: boolean?)
	Combate.efecto("aviso", centro, { pos = centro, radio = radio, dur = aviso })
	task.delay(aviso, function()
		if not m.vivo or os.clock() < m.entidad.aturdido then
			return
		end
		Combate.efecto("explosion", centro, { pos = centro, familia = m.info.elemento or "Martillo", radio = radio, grande = radio > 10, golpe = if suelto then nil else m.info.golpe, de = m.pos, dir = m.mira })
		local alto = Relieve.aplana(centro).Y
		pegar(m, function(p)
			return plano(p - centro).Magnitude <= radio + 1 and math.abs(Relieve.aplana(p).Y - alto) < 17
		end, dano, efecto, centro)
	end)
end

local function enCuadro(p: Vector3, centro: Vector3, medio: number): boolean
	return math.abs(p.X - centro.X) <= medio and math.abs(p.Z - centro.Z) <= medio and p.Y - centro.Y < 14
end

-- Marca un cuadro en el piso y golpea ahí después de `aviso` segundos. `como.cae`: cae un bloque del cielo; `como.que`: lo que
-- aparece ahí al golpear, si tiene su propio dibujo; `como.bajo`: se salta.
function Tacticas.cuadroAvisado(m: Enemigo, centro: Vector3, medio: number, aviso: number, dano: number, efecto: any, como: { cae: boolean?, brota: boolean?, color: string?, que: string?, bajo: boolean? }?)
	local bajo = como ~= nil and como.bajo == true
	Tacticas.efecto(m, "cuadro", centro, { pos = centro, medio = medio, dur = aviso, cae = como and como.cae, brota = como and como.brota, color = como and como.color, que = como and como.que, bajo = bajo })
	Tacticas.luego(m, aviso, function()
		pegar(m, function(p)
			return enCuadro(p, centro, medio) and not (bajo and p.Y - centro.Y >= ALTA)
		end, dano, efecto, centro)
	end)
end

-- Marca en el piso una forma cualquiera (ver Formas) y golpea ahí después de `aviso` segundos.
function Tacticas.zonaAvisada(m: Enemigo, f: Formas.Forma, aviso: number, dano: number, efecto: any, mas: Mas?)
	Tacticas.efecto(m, "zona", f.pos, { forma = f, dur = aviso, tono = mas and mas.tono, que = mas and mas.que })
	Tacticas.luego(m, aviso, function()
		pegar(m, function(p)
			return Formas.dentro(f, p)
		end, dano, efecto, f.pos, mas)
	end)
end

-- El piso queda ardiendo (o maldito) con esa forma: a quien esté encima le pega cada `CADA` segundos. No llega a quien salta.
local CADA = 0.6
function Tacticas.charco(m: Enemigo, f: Formas.Forma, dura: number, dano: number, tono: string?)
	Tacticas.efecto(m, "charco", f.pos, { forma = f, dur = dura, tono = tono })
	local t = 0
	local listos: { [Combate.Entidad]: number } = {}
	Tacticas.mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local p = if b.jugador and t >= (listos[b] or 0.25) then b.posicion() else nil -- el primer instante no quema: da tiempo de salir
			if p and p.Y - f.pos.Y < 4.6 and Formas.dentro(f, p) then
				listos[b] = t + CADA
				Combate.golpear(m.entidad, b, dano, { familia = m.info.elemento, rareza = 1, fuerza = 1 })
			end
		end
		return t < dura
	end)
end

-- Un muro (o una ola) sale del piso, espera `aviso` segundos y recorre la arena hacia `dir`. Se pasa por sus huecos, { de, a }
-- contra su línea de en medio (derecha positiva); si es bajito (`alto` menor que 5) también se salta. A cada quien le pega una vez.
export type Muro = {
	pos: Vector3, dir: Vector3, ancho: number, huecos: { { number } }, recorre: number, vel: number, alto: number, aviso: number, tono: string?,
	dano: number, efecto: any, empuja: number?,
	luz: boolean?, -- es una ola de luz (el filo de un tajo), no un muro de bloques
	mar: boolean?, -- es una ola de agua
	recta: boolean?, -- la sala es cuadrada: la ola llega hasta los rincones
	plumas: boolean?, -- es una fila de plumas de luz
	salva: ((Vector3) -> boolean)?, -- si en ese lugar algo te tapa
}
local function aLaVista(_: Vector3): boolean -- nada tapa a nadie
	return false
end
function Tacticas.muro(m: Enemigo, d: Muro)
	local pos, dir = d.pos, d.dir
	Tacticas.efecto(m, "muro", pos, { pos = pos, dir = dir, ancho = d.ancho, huecos = d.huecos, recorre = d.recorre, vel = d.vel, alto = d.alto, aviso = d.aviso, tono = d.tono, luz = d.luz, mar = d.mar, recta = d.recta, plumas = d.plumas })
	local t = -d.aviso
	local tocados: { [Combate.Entidad]: boolean } = {}
	local salta = if d.alto < 5 then ALTA else d.alto
	local salva: (Vector3) -> boolean = d.salva or aLaVista
	Tacticas.mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local p = if b.jugador and not tocados[b] then b.posicion() else nil
			if p and p.Y - pos.Y < salta then
				local q = plano(p - pos)
				local frente, derecha = q:Dot(dir), q.Z * dir.X - q.X * dir.Z
				local va = d.vel * (t - tarda(m, b)) -- por dónde va en su pantalla
				local libre = math.abs(derecha) > d.ancho / 2
				for _, h in d.huecos do
					libre = libre or (derecha > h[1] - 0.6 and derecha < h[2] + 0.6)
				end
				if not libre and va >= 0 and va <= d.recorre and frente - va <= GRUESO and va - frente <= GRUESO + d.vel * dt and not salva(p) then
					tocados[b] = true
					Combate.golpear(m.entidad, b, d.dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = d.efecto, duracion = 0.8, direccion = dir, empuja = d.empuja })
				end
			end
		end
		return d.vel * (t - TARDE * m.ritmo) < d.recorre
	end)
end

-- Un rayo barre el piso de una orilla a la otra de un abanico, entre `r0` y `r1`: `sentido` 1, de su izquierda a su derecha.
-- Se salva quien esté más cerca, más lejos o lo salte (si `alto` es menor que 5).
export type Barrido = {
	pos: Vector3, dir: Vector3, angulo: number, r0: number, r1: number, aviso: number, dura: number, sentido: number, tono: string?,
	alto: number?, dano: number, efecto: any,
	salva: ((Vector3) -> boolean)?, -- si en ese lugar algo te tapa
}
function Tacticas.barrido(m: Enemigo, d: Barrido)
	local pos, dir = d.pos, d.dir
	local salva: (Vector3) -> boolean = d.salva or aLaVista
	Tacticas.efecto(m, "zona", pos, { forma = { tipo = "abanico", pos = pos, dir = dir, r0 = d.r0, r1 = d.r1, angulo = d.angulo, orden = if d.sentido > 0 then "izquierda" else "derecha" }, dur = d.aviso })
	Tacticas.efecto(m, "barrido", pos, { pos = pos, dir = dir, angulo = d.angulo, r0 = d.r0, r1 = d.r1, aviso = d.aviso, dura = d.dura, sentido = d.sentido, tono = d.tono })
	local t = -d.aviso
	local tocados: { [Combate.Entidad]: boolean } = {}
	Tacticas.mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local p = if b.jugador and not tocados[b] then b.posicion() else nil
			local suyo = t - tarda(m, b) -- cuándo va en su pantalla
			if p and suyo > 0 and suyo < d.dura + dt and p.Y - pos.Y < (d.alto or ALTA) then
				local q = plano(p - pos)
				local r = q.Magnitude
				if r >= d.r0 and r <= d.r1 then
					local suyoEn = math.deg(math.atan2(q.Z * dir.X - q.X * dir.Z, q:Dot(dir))) * d.sentido + d.angulo / 2
					local grueso = math.deg(1.3 / r)
					local va = suyo / d.dura * d.angulo
					if suyoEn <= va + grueso and suyoEn >= va - dt / d.dura * d.angulo - grueso and not salva(p) then
						tocados[b] = true
						Combate.golpear(m.entidad, b, d.dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = d.efecto, duracion = 0.8, centro = pos })
					end
				end
			end
		end
		return t < d.dura + TARDE * m.ritmo
	end)
end

-- Un rayo recto a ras del piso. Avisa con una franja lisa (dos o tres piezas, no cuadritos: para los que salen de a muchos y en
-- cualquier dirección) y pega justo ahí. `bajo`: se salta.
export type Banda = {
	pos: Vector3, dir: Vector3, largo: number, ancho: number, aviso: number, tono: string, que: string?, -- `que`: cómo se ve al reventar
	bajo: boolean?, dano: number, efecto: any, una: Tocados?,
	salva: ((Vector3) -> boolean)?,
}
function Tacticas.banda(m: Enemigo, d: Banda)
	local pos, dir = d.pos, d.dir
	local salva: (Vector3) -> boolean = d.salva or aLaVista
	Tacticas.efecto(m, "rayo", pos, { pos = pos, dir = dir, largo = d.largo, ancho = d.ancho, aviso = d.aviso, tono = d.tono, que = d.que, bajo = d.bajo })
	Tacticas.luego(m, d.aviso, function()
		pegar(m, function(p)
			local q = plano(p - pos)
			local a = q:Dot(dir)
			return a >= 0 and a <= d.largo and math.abs(q.Z * dir.X - q.X * dir.Z) <= d.ancho / 2 and p.Y - pos.Y < (if d.bajo then ALTA else 14) and not salva(p)
		end, d.dano, d.efecto, pos, { una = d.una, direccion = dir })
	end)
end

-- Rayos que giran alrededor de un punto como las aspas de un molino (ver Formas.aspa). Cada uno pega en sus `tramos`, { de, a } studs del
-- centro, a quien no pase de `alto`; lo que haya en medio te tapa.
export type Aspa = { a: number, vel: number, tramos: { { number } }, alto: number, tono: string }
export type Aspas = { pos: Vector3, dir: Vector3, aspas: { Aspa }, aviso: number, dura: number, regreso: Formas.Regreso?, dano: number, efecto: any }
local MEDIA, GRACIA = 1.9, 0.7 -- la mitad de su grueso; cuánto tardan en volver a pegarte
function Tacticas.aspas(m: Enemigo, d: Aspas)
	local pos = plano(d.pos)
	local giran: { Aspa } = {} -- como se ven en las pantallas, en el tiempo de todos
	for i, x in d.aspas do
		giran[i] = { a = x.a, vel = x.vel * m.ritmo, tramos = x.tramos, alto = x.alto, tono = x.tono }
	end
	local r = d.regreso
	Tacticas.efecto(m, "aspas", pos, {
		pos = pos, dir = d.dir, aspas = giran, aviso = d.aviso, dura = d.dura,
		regreso = if r then { en = r.en / m.ritmo, para = r.para / m.ritmo, vel = r.vel, bajo = r.bajo } else nil,
	})
	local t = -d.aviso
	local listos: { [Combate.Entidad]: number } = {}
	Tacticas.mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local p, suyo = if b.jugador and t >= (listos[b] or 0) then b.posicion() else nil, t - tarda(m, b) -- cuándo va en su pantalla
			if p and suyo > 0 and suyo <= d.dura then
				local q = plano(p) - pos
				local r = q.Magnitude
				local regreso = d.regreso
				local vuelve = regreso ~= nil and regreso.bajo == true and suyo > regreso.en
				for _, x in d.aspas do
					local va = Tacticas.girado(d.dir, Formas.aspa(x.a, x.vel, suyo, d.regreso))
					local toca = false
					if p.Y - m.casa.Y < (if vuelve then ALTA else x.alto) and q:Dot(va) > 0 and math.abs(q:Dot(Tacticas.derecha(va))) <= MEDIA + math.rad(math.abs(x.vel)) * r * dt / 2 then
						for _, s in x.tramos do
							toca = toca or (r >= s[1] and r <= s[2])
						end
					end
					if toca and Combate.despejado(pos + Vector3.new(0, m.casa.Y + 3, 0), q.Unit, r) >= r then
						if Combate.golpear(m.entidad, b, d.dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = d.efecto, duracion = 0.8, centro = pos }) > 0 then
							listos[b] = t + GRACIA
						end
						break
					end
				end
			end
		end
		return t < d.dura + TARDE * m.ritmo
	end)
end

-- Se le abre la guardia: se cansó, se atoró, se le rompió la armadura. Mientras dura recibe más daño (Config.Jefe.Abierto) y
-- todas las pantallas lo enseñan.
function Tacticas.abrir(m: Enemigo, segundos: number)
	local dura = segundos / m.ritmo
	m.entidad.abierto = math.max(m.entidad.abierto or 0, os.clock() + dura)
	m.raiz:SetAttribute("Abierto", true)
	task.delay(dura + 0.02, function()
		if os.clock() >= (m.entidad.abierto or 0) then
			m.raiz:SetAttribute("Abierto", nil)
		end
	end)
end

-- Se cubre: mientras dure no le entra nada. `alGolpe`: qué hace la primera vez que le pegan así.
function Tacticas.cerrar(m: Enemigo, segundos: number, alGolpe: ((a: Combate.Entidad) -> ())?)
	local e, dura = m.entidad, segundos / m.ritmo
	local hasta = os.clock() + dura
	e.cerrado = hasta
	e.alCerrado = if alGolpe then function(a: Combate.Entidad)
		e.alCerrado = nil
		alGolpe(a)
	end else nil
	m.raiz:SetAttribute("Cerrado", true)
	task.delay(dura + 0.02, function()
		if e.cerrado == hasta then
			Tacticas.descubrir(m)
		end
	end)
end
function Tacticas.descubrir(m: Enemigo)
	m.entidad.cerrado, m.entidad.alCerrado = nil, nil
	m.raiz:SetAttribute("Cerrado", nil)
end

-- Onda cuadrada que corre por el piso desde un golpe: se salta. A cada quien le pega una vez. La que sale de un golpe primero se levanta
-- `NACE` segundos en su orilla: a quien apenas se quitó del cuadro le llegaría en una décima, sin tiempo de verla. Las que nacen casi en un
-- punto (un latido, una campana: menos de `DE_GOLPE` studs) ya dan tiempo de sobra.
local NACE, DE_GOLPE = 0.3, 5
function Tacticas.ondaCuadrada(m: Enemigo, centro: Vector3, desde: number, hasta: number, vel: number, dano: number, color: string?)
	local nace = if desde >= DE_GOLPE then NACE else 0
	Tacticas.efecto(m, "onda", centro, { pos = centro, desde = desde, hasta = hasta, vel = vel, color = color, nace = nace })
	local t = -nace
	local tocados: { [Combate.Entidad]: boolean } = {}
	Tacticas.mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local p = if b.jugador and not tocados[b] then b.posicion() else nil
			if p and p.Y - centro.Y < ALTA then
				local r = desde + vel * (t - tarda(m, b)) -- por dónde va la onda en su pantalla
				local d = math.max(math.abs(p.X - centro.X), math.abs(p.Z - centro.Z))
				if r <= hasta and d <= r + GRUESO and d >= r - GRUESO - vel * dt and r >= desde then
					tocados[b] = true
					Combate.golpear(m.entidad, b, dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, centro = centro })
				end
			end
		end
		return desde + vel * (t - TARDE * m.ritmo) < hasta
	end)
end

-- El punto al que apunta: viaja con el jefe, y cada pantalla lo suaviza. `clave`: si lleva varios a la vez, de cuál golpe es
-- (lo mismo que ese movimiento manda como `mano`).
function Tacticas.apuntar(m: Enemigo, punto: Vector3, clave: string?)
	m.raiz:SetAttribute("Punto" .. (clave or ""), Vector3.new(punto.X, 0.4, punto.Z))
end

-- Un puño (o lo que sea) persigue a alguien `sigue` segundos y ahí se queda. Al fijarse llama a `alFijar` con el lugar.
function Tacticas.seguir(m: Enemigo, desde: Vector3, sigue: number, alFijar: (Vector3) -> (), clave: string?)
	local ultimo = desde
	local t, manda = 0, 1
	Tacticas.apuntar(m, desde, clave)
	Tacticas.mientras(m, function(dt)
		t += dt
		manda += dt
		local _, p = Tacticas.buscar(m)
		if p then
			ultimo = p
		end
		if t >= sigue then
			local fijo = Vector3.new(ultimo.X, 0, ultimo.Z)
			Tacticas.apuntar(m, fijo, clave)
			alFijar(fijo)
			return false
		end
		if manda >= 0.05 then
			manda = 0
			Tacticas.apuntar(m, ultimo, clave)
		end
		return true
	end)
end

-- ===== A quien pelea de lejos =====
-- Nadie le gana gratis desde la otra orilla. A quien lleva un rato fuera de su alcance le revienta algo justo donde está o, si va corriendo, adonde
-- va a llegar: hay que frenar, dar la vuelta o esquivar. Con la guardia abierta (tu premio), cubierto o transformándose se calma, y no empieza
-- antes que su primer ataque. Sólo lo hacen los que traen `acosa` en su ficha: los demás ya tienen lo suyo (géiseres, faroles, saetas).
local AVISO_LEJOS, MEDIO_LEJOS, CORRE, ENTRE_UNO_Y_OTRO = 0.95, 5, 24, 0.6
function Tacticas.acosa(m: Enemigo, dt: number)
	local jefe = m.info.jefe
	local como = if jefe then jefe.acosa else nil
	if not jefe or not como or dt <= 0 then
		return
	elseif not next(m.vistos) then -- nadie en su arena
		if next(m.huellas) then
			m.huellas = {}
		end
		return
	end
	local e, hora = m.entidad, os.clock()
	local cada = if m.fase == 2 then como.furia else como.calma
	local calla = cada == nil or m.turno == 0 or hora < math.max(e.invulnerable, e.aturdido, e.abierto or 0, e.cerrado or 0)
	local a, lleva = nil :: Huella?, cada or 0
	local siguen: { [Combate.Entidad]: Huella } = {}
	for _, b in Tacticas.presentes(m) do
		local aqui = b.posicion()
		if not aqui then
			continue
		end
		local p = plano(aqui)
		local x = m.huellas[b] or { p = p, va = Vector3.zero, lejos = 0 }
		siguen[b] = x
		x.va = x.va:Lerp((p - x.p) / dt, 1 - math.exp(-10 * dt))
		x.p = p
		local lejos = plano(p - m.pos).Magnitude - m.info.radio > Config.Jefe.Lejos
		x.lejos = if m.turno == 0 then 0 elseif calla then x.lejos elseif lejos then x.lejos + dt * m.ritmo else math.max(0, x.lejos - dt * 2)
		if x.lejos >= lleva then
			a, lleva = x, x.lejos
		end
	end
	m.huellas = siguen -- quien se fue o cayó empieza de cero al volver
	if not a then
		return
	elseif calla or hora < m.acoso then
		return
	end
	m.acoso = hora + ENTRE_UNO_Y_OTRO
	a.lejos = 0
	local va = a.va.Magnitude
	local meta = a.p + (if va > 4 then a.va.Unit * math.min(va, CORRE) * AVISO_LEJOS / m.ritmo else Vector3.zero)
	local z = jefe.zona
	meta = Vector3.new( -- parejo con los cuadritos del piso
		math.floor(math.clamp(meta.X, z.x0 + MEDIO_LEJOS, z.x1 - MEDIO_LEJOS) / 2) * 2 + 1, 0,
		math.floor(math.clamp(meta.Z, z.z0 + MEDIO_LEJOS, z.z1 - MEDIO_LEJOS) / 2) * 2 + 1)
	local tono = if m.fase == 2 then como.enojado or como.tono else como.tono
	if como.cae then
		Tacticas.cuadroAvisado(m, meta, MEDIO_LEJOS, AVISO_LEJOS, m.info.dano * como.veces, nil, { cae = true, color = tono })
	else
		Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = meta, medio = MEDIO_LEJOS, orden = "fuera" }, AVISO_LEJOS, m.info.dano * como.veces, nil, { tono = tono })
	end
end

-- Un rayo quema el piso persiguiendo a alguien: es más lento que tú al principio y no puede dar vueltas cerradas.
function Tacticas.rayoQuePersigue(m: Enemigo, desde: Vector3, dura: number, radio: number, dano: number)
	local jefe = m.info.jefe
	local punto, vel = plano(desde), Vector3.zero
	local t, manda = 0, 1
	local antes: { { t: number, p: Vector3 } } = {} -- por dónde pasó, para quien lo ve tarde
	local quemado: { [Combate.Entidad]: number } = {}
	Tacticas.apuntar(m, punto)
	Tacticas.mientras(m, function(dt)
		t += dt
		manda += dt
		if t >= dura then
			return false
		end
		local _, p = Tacticas.buscar(m)
		if p then
			local va = plano(p) - punto
			local rapido = 13 + 9 * t / dura
			vel = vel:Lerp(if va.Magnitude > 0.5 then va.Unit * rapido else Vector3.zero, 1 - math.exp(-3.2 * dt))
		end
		local nuevo = punto + vel * dt
		if not jefe or Config.dentro(jefe.zona, nuevo) then
			punto = nuevo
		end
		m.mira = haciaJugador(m, punto)
		if manda >= 0.05 then
			manda = 0
			Tacticas.apuntar(m, punto)
		end
		table.insert(antes, { t = t, p = punto })
		while #antes > 2 and antes[2].t < t - TARDE * m.ritmo - 0.15 do
			table.remove(antes, 1)
		end
		for b in Combate.entidades do
			local q = if b.jugador and t > (quemado[b] or 0) then b.posicion() else nil
			if q then
				local visto = t - tarda(m, b) - 0.06 -- lo que además tarda su pantalla en suavizarlo
				local donde = antes[1].p
				for _, x in antes do
					if x.t <= visto then
						donde = x.p
					end
				end
				if visto > 0 and plano(q - donde).Magnitude <= radio and q.Y < 12 then
					quemado[b] = t + 0.4
					Combate.golpear(m.entidad, b, dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, centro = donde })
				end
			end
		end
		return true
	end)
end

return Tacticas
