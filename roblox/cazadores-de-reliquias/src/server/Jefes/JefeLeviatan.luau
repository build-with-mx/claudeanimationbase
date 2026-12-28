--!strict
-- El Leviatán del Abismo. No camina: es un cuerpo enorme que asoma del agua por varias partes y se desliza bajo el piso del templo.
-- Avisa cada cosa en el suelo, pero rara vez una sola: mientras una ola cruza la sala, él ya está mordiendo. Su premio es la cabeza:
-- cada vez que la clava (mordida, zambullida, remolino) se queda tendida con la boca abierta y se le puede pegar en todo el cuello.
-- A media vida se le cae el bronce, la boca se le abre en cuatro y salen cuatro tentáculos donde había columnas: desde ahí pegan por
-- su cuenta a quien se les acerque.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tacticas = require(script.Parent.Parent.Tacticas)
local Combate = require(script.Parent.Parent.Combate)
local Formas = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Formas"))

type Enemigo = Tacticas.Enemigo
type Entidad = Combate.Entidad
local anunciar, luego, mientras, plano, azar = Tacticas.anunciar, Tacticas.luego, Tacticas.mientras, Tacticas.plano, Tacticas.azar
local V = Vector3.new
-- Cuánto pega cada cosa, en veces su daño base.
local D = {
	mordida = 1.1, onda = 0.5, cola = 1, chorro = 1.05, hierve = 0.25, ola = 0.95, chapuzon = 0.8, aleta = 0.7, salto = 1.15, cae = 0.8,
	azote = 0.9, suelto = 0.7, espinas = 0.85, fondo = 0.3, trago = 1.2, brota = 0.8, geiser = 0.6,
}
local ARENA = 74 -- hasta dónde llega el piso libre, desde el centro
local ORILLA = 36 -- hasta dónde se aparta su cuello del centro: por dentro de las columnas
local ALTA = 4.9 -- lo que pasa bajito: con un salto normal no te toca (igual que en Tacticas)

local function tono(m: Enemigo): string -- su luz: la del mar, y violeta enfurecido
	return if m.raiz:GetAttribute("Fase") == 2 then "ABISMO" else "MAREA"
end
local function girado(dir: Vector3, grados: number): Vector3
	return CFrame.Angles(0, math.rad(grados), 0) * dir
end
local function derecha(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
local function enRaya(p: Vector3): Vector3
	return V(math.round(p.X / 2) * 2, 0, math.round(p.Z / 2) * 2)
end
-- El punto más cercano a `p` que queda a no más de `radio` del centro de la fosa.
local function enFosa(m: Enemigo, p: Vector3, radio: number): Vector3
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
-- Quiénes pelean en su fosa.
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
type Golpe = { efecto: any?, centro: Vector3?, direccion: Vector3?, empuja: number? }
local function golpear(m: Enemigo, b: Entidad, veces: number, g: Golpe?)
	Combate.golpear(m.entidad, b, m.info.dano * veces, {
		familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = if g then g.efecto else nil, duracion = 0.8,
		centro = if g then g.centro else nil, direccion = if g then g.direccion else nil, empuja = if g then g.empuja else nil,
	})
end
-- El cuello se desliza solo hasta `a` en `seg` segundos.
local function irA(m: Enemigo, a: Vector3, seg: number)
	local de, t = plano(m.pos), 0
	mientras(m, function(dt)
		t += dt
		local f = math.clamp(t / seg, 0, 1)
		llevar(m, de:Lerp(plano(a), f * f * (3 - 2 * f)))
		return t < seg
	end)
end
-- Voltea hacia quien persigue durante `seg` segundos.
local function mirar(m: Enemigo, seg: number)
	local t = 0
	mientras(m, function(dt)
		t += dt
		local _, p = Tacticas.buscar(m)
		if p then
			m.mira = Tacticas.haciaJugador(m, p)
		end
		return t < seg
	end)
end
-- Lo que tapa: cualquier cosa más alta que tú entre ese lugar y de donde viene el agua.
local function tapa(m: Enemigo, viene: (Vector3) -> Vector3): (Vector3) -> boolean
	return function(p)
		local va = viene(p)
		return workspace:Raycast(V(p.X, m.casa.Y + 5.5, p.Z), -va.Unit * math.min(va.Magnitude, 16), Combate.rayos) ~= nil
	end
end

-- La cabeza queda tendida en `a` con la boca abierta: se le puede pegar ahí, en el cuello y en todo lo que hay en medio.
local function levantar(m: Enemigo)
	m.entidad.cuerpo = nil
	m.raiz:SetAttribute("Cabeza", nil)
end
local function clavar(m: Enemigo, a: Vector3, segundos: number)
	local y = m.casa.Y + 3
	local tramo = { V(m.pos.X, y, m.pos.Z), V(a.X, y, a.Z) }
	m.entidad.cuerpo = tramo
	m.raiz:SetAttribute("Cabeza", V(a.X, 0.4, a.Z))
	Tacticas.abrir(m, segundos)
	task.delay(segundos, function()
		if m.entidad.cuerpo == tramo then
			levantar(m)
		end
	end)
end

-- ===== Mordida del abismo ===== : la sombra de su boca te sigue y se fija; ahí cae la cabeza con todo su peso y sale una onda que se
-- salta. Se queda clavada. Enfurecido muerde dos veces: la segunda, a donde estés entonces.
local MUERDE, SIGUE, BOCA, CLAVADA = 1.1, 0.65, 7, 2
local OTRA, OTRA_SIGUE = 1, 0.55
local CORTO, LARGO_CUELLO = 19, 32 -- a qué distancia del cuello puede caer la cabeza
local function desdeDonde(m: Enemigo, a: Vector3): Vector3
	local d = plano(m.pos) - a
	local dir = if d.Magnitude > 1 then d.Unit else -m.mira
	return enFosa(m, a + dir * math.clamp(d.Magnitude, CORTO, LARGO_CUELLO), ORILLA)
end
local function bocado(m: Enemigo, pos: Vector3, aviso: number, sigue: number, ultima: boolean)
	anunciar(m, "mordida", aviso, { mano = "M", sigue = sigue, ultima = ultima, clavada = CLAVADA })
	mirar(m, sigue)
	Tacticas.seguir(m, pos, sigue, function(fijo)
		local a = enRaya(enFosa(m, fijo, ARENA - 6))
		Tacticas.apuntar(m, a, "M")
		local base = desdeDonde(m, a)
		irA(m, base, aviso - sigue)
		local hacia = a - base
		m.mira = if hacia.Magnitude > 1 then hacia.Unit else m.mira
		Tacticas.cuadroAvisado(m, a, BOCA, aviso - sigue, m.info.dano * D.mordida, nil, { color = tono(m) })
		luego(m, aviso - sigue, function()
			Tacticas.ondaCuadrada(m, a, BOCA, 23, 26, m.info.dano * D.onda, tono(m))
			if ultima then
				clavar(m, a, CLAVADA)
			end
		end)
	end, "M")
end
local function mordida(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	bocado(m, pos, MUERDE, SIGUE, not furia)
	if not furia then
		return MUERDE, CLAVADA
	end
	luego(m, MUERDE + 0.15, function()
		local _, p = Tacticas.buscar(m)
		bocado(m, p or pos, OTRA, OTRA_SIGUE, true)
	end)
	return MUERDE + 0.15 + OTRA, CLAVADA
end

-- ===== Coletazo ===== : la cola se hunde y sale junto al cuello; barre medio círculo a ras del piso. Se salta cuando pasa, o te
-- pegas a él. Enfurecido la regresa.
local COLA, BARRE, REGRESA, CERCA, LEJOS, ABRE = 1, 0.5, 0.6, 8, 46, 150
local function coletazo(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local dir = Tacticas.haciaJugador(m, pos)
	m.mira = dir
	local sentido = if azar:NextNumber() < 0.5 then 1 else -1
	local veces = if furia then 2 else 1
	anunciar(m, "coletazo", COLA, { dir = dir, sentido = sentido, veces = veces, barre = BARRE, regresa = REGRESA, cerca = CERCA, lejos = LEJOS, abre = ABRE })
	for i = 1, veces do
		luego(m, if i == 1 then 0 else COLA + BARRE, function()
			Tacticas.barrido(m, {
				pos = plano(m.pos), dir = dir, angulo = ABRE, r0 = CERCA, r1 = LEJOS, aviso = if i == 1 then COLA else REGRESA, dura = BARRE,
				sentido = if i == 1 then sentido else -sentido, tono = tono(m), dano = m.info.dano * D.cola, efecto = "empujar",
			})
		end)
	end
	return COLA + BARRE + (veces - 1) * (REGRESA + BARRE) + 0.4, 0
end

-- ===== Chorro a presión ===== : alza la cabeza, fija una franja y la recorre un chorro que deja el agua hirviendo. Lo detiene
-- cualquier columna. Enfurecido, al llegar al final barre hacia donde estés: corre en ese sentido, tápate o pégate a él.
local APUNTA, FIJA, CHORRO, ANCHO, CORRE, QUEDA = 1.2, 0.8, 68, 7, 44, 3
local GIRA, GRADOS = 2.1, 62
local function chorro(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local serie = ((m.raiz:GetAttribute("Chorros") :: number?) or 0) + 1
	m.raiz:SetAttribute("Chorros", serie)
	anunciar(m, "chorro", APUNTA, { mano = "C", serie = serie, fija = FIJA, corre = CORRE, alcance = CHORRO, barre = if furia then GIRA else nil, grados = GRADOS })
	mirar(m, FIJA)
	Tacticas.seguir(m, pos, FIJA, function(fijo)
		local base = plano(m.pos)
		local va = fijo - base
		local dir = if va.Magnitude > 1 then va.Unit else m.mira
		m.mira = dir
		local largo = math.max(12, Combate.despejado(base + V(0, m.casa.Y + 5.5, 0), dir, CHORRO))
		m.raiz:SetAttribute("ChorroD", V(dir.X * largo, serie, dir.Z * largo))
		local color = tono(m)
		local carril: Formas.Forma = { tipo = "carril", pos = base + dir * 5, dir = dir, largo = largo - 5, ancho = ANCHO, orden = "dentro" }
		Combate.efecto("zona", base, { forma = carril, dur = APUNTA - FIJA, tono = color })
		local t, puesto = -(APUNTA - FIJA), 5
		local tocados: { [Entidad]: boolean } = {}
		mientras(m, function(dt)
			t += dt
			if t < 0 then
				return true
			end
			local llega = 5 + CORRE * t
			while puesto < largo and puesto < llega do -- el agua que deja, a su paso
				local pedazo = math.min(14, largo - puesto)
				Tacticas.charco(m, { tipo = "carril", pos = base + dir * puesto, dir = dir, largo = pedazo, ancho = ANCHO, alto = 4.6 }, QUEDA, m.info.dano * D.hierve, color)
				puesto += pedazo
			end
			for b in Combate.entidades do
				local p = if b.jugador and not tocados[b] then b.posicion() else nil
				if p and p.Y - m.casa.Y < 14 and Formas.dentro(carril, p) then
					local frente = (plano(p) - base):Dot(dir)
					if llega - CORRE * tarda(b) >= frente then
						tocados[b] = true
						golpear(m, b, D.chorro, { efecto = "empujar", direccion = dir, empuja = 60 })
					end
				end
			end
			return llega < largo + CORRE * 0.25
		end)
		if furia then
			local cruza = CHORRO / CORRE -- siempre el mismo tiempo, aunque algo lo detenga antes
			luego(m, APUNTA - FIJA + cruza - 0.7, function() -- hacia dónde estés cuando está por acabar
				local _, p = Tacticas.buscar(m)
				local q = plano(p or fijo) - base
				local lado = if q:Dot(derecha(dir)) >= 0 then 1 else -1
				m.raiz:SetAttribute("ChorroG", V(lado, serie, 0))
				Tacticas.barrido(m, {
					pos = base, dir = girado(dir, -lado * GRADOS / 2), angulo = GRADOS, r0 = 9, r1 = CHORRO, aviso = 0.7, dura = GIRA, sentido = lado, tono = color, alto = 14,
					dano = m.info.dano * D.chorro, efecto = "empujar",
					salva = tapa(m, function(x)
						return plano(x) - base
					end),
				})
			end)
		end
	end, "C")
	return APUNTA + CHORRO / CORRE + (if furia then GIRA else 0) + 0.3, 0
end

-- ===== Marejada ===== : una pared de agua cruza toda la sala; se pasa por sus dos huecos o detrás de algo alto. Enseguida viene una
-- bajita de otro lado, que se salta. Enfurecido, una tercera, alta, de regreso. No las espera: sigue peleando mientras cruzan.
local MAREA, ENTRE, RAPIDA, HUECO = 1.3, 1.5, 25, 9
local function ola(m: Enemigo, dir: Vector3, alta: boolean, pos: Vector3)
	local c = plano(m.casa)
	local huecos: { { number } } = {}
	if alta then -- los huecos quedan a los lados de alguien, no donde está parado
		local _, p = Tacticas.buscar(m)
		local suyo = (plano(p or pos) - c):Dot(derecha(dir))
		local lado = if azar:NextNumber() < 0.5 then 1 else -1
		for _, x in { suyo + lado * azar:NextNumber(10, 15), suyo - lado * azar:NextNumber(24, 36) } do
			local medio = math.clamp(x, -56, 56)
			table.insert(huecos, { medio - HUECO / 2, medio + HUECO / 2 })
		end
	end
	Tacticas.muro(m, {
		pos = c - dir * (ARENA - 2), dir = dir, ancho = ARENA * 2, huecos = huecos, recorre = ARENA * 2 - 4, vel = RAPIDA, alto = if alta then 9 else 2.5, aviso = MAREA, tono = tono(m),
		dano = m.info.dano * D.ola, efecto = "empujar", empuja = 70, mar = true,
		salva = if alta then tapa(m, function()
			return dir * 16
		end) else nil,
	})
end
local function marejada(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local dir = Tacticas.haciaJugador(m, pos) -- la primera viene de detrás de él: la ves llegar
	m.mira = dir
	local n = if furia then 3 else 2
	anunciar(m, "marejada", MAREA, { dir = dir, olas = n, entre = ENTRE })
	ola(m, dir, true, pos)
	local cruza = if azar:NextNumber() < 0.5 then derecha(dir) else -derecha(dir)
	luego(m, ENTRE, function()
		ola(m, cruza, false, pos)
	end)
	if furia then
		luego(m, ENTRE * 2, function()
			ola(m, -dir, true, pos)
		end)
	end
	return MAREA + (n - 1) * ENTRE * 0.6, 0
end

-- ===== Zambullida ===== : se clava de cabeza y desaparece. Su aleta te persigue como la de un tiburón, cada vez más rápida, pero le
-- cuesta dar la vuelta (se salta, y mientras tanto se le puede pegar). Luego se hunde, su sombra te alcanza y sale de una mordida
-- desde el piso; con el impulso cae tendido.
local BRINCA, CAZA, SOMBRA, MARCA, CAIDA, VARADO = 0.9, 3.4, 0.5, 0.6, 0.9, 2.2
local function sale(m: Enemigo, pos: Vector3)
	m.entidad.invulnerable = os.clock() + SOMBRA + MARCA
	anunciar(m, "salto", SOMBRA + MARCA, { mano = "Z", sigue = SOMBRA, cae = CAIDA, varado = VARADO })
	Tacticas.seguir(m, pos, SOMBRA, function(fijo)
		local a = enRaya(enFosa(m, fijo, ORILLA + 14))
		Tacticas.apuntar(m, a, "Z")
		irA(m, a, MARCA)
		Tacticas.cuadroAvisado(m, a, 8, MARCA, m.info.dano * D.salto, "elevar", { color = tono(m) })
		luego(m, MARCA, function()
			m.raiz:SetAttribute("Hundido", nil)
			llevar(m, a)
			Tacticas.ondaCuadrada(m, a, 8, 26, 26, m.info.dano * D.onda, tono(m))
			local _, p = Tacticas.buscar(m)
			local hacia = Tacticas.haciaJugador(m, p or fijo)
			local cae = enRaya(enFosa(m, a + hacia * 21, ARENA - 8))
			local d = cae - a
			m.mira = if d.Magnitude > 1 then d.Unit else hacia
			m.raiz:SetAttribute("CaeEn", cae)
			Tacticas.cuadroAvisado(m, cae, 6, CAIDA, m.info.dano * D.cae, nil, { color = tono(m) })
			luego(m, CAIDA, function()
				clavar(m, cae, VARADO)
			end)
		end)
	end, "Z")
end
local function zambullida(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local caza = if furia then CAZA + 0.8 else CAZA
	anunciar(m, "zambullida", BRINCA, { caza = caza })
	mirar(m, BRINCA * 0.6)
	local cae = enRaya(plano(m.pos))
	Tacticas.cuadroAvisado(m, cae, 10, BRINCA, m.info.dano * D.chapuzon, "empujar", { color = tono(m) })
	luego(m, BRINCA, function()
		m.raiz:SetAttribute("Hundido", true)
		local punto, vel = plano(m.pos), m.mira * 14
		local t = 0
		local antes: { { t: number, p: Vector3 } } = {} -- por dónde pasó, para quien lo ve tarde
		local tocados: { [Entidad]: number } = {}
		mientras(m, function(dt)
			t += dt
			local _, p = Tacticas.buscar(m)
			if t >= caza then
				sale(m, p or punto)
				return false
			end
			if p then
				local va = plano(p) - punto
				local rapido = 16 + (if furia then 15 else 12) * t / caza
				vel = vel:Lerp(if va.Magnitude > 0.5 then va.Unit * rapido else vel, 1 - math.exp(-2.6 * dt))
			end
			punto = enFosa(m, punto + vel * dt, ARENA - 5)
			llevar(m, punto)
			if vel.Magnitude > 1 then
				m.mira = vel.Unit
			end
			table.insert(antes, { t = t, p = punto })
			while #antes > 2 and antes[2].t < t - 0.4 do
				table.remove(antes, 1)
			end
			for _, b in presentes(m) do
				local q = b.posicion()
				if q and q.Y - m.casa.Y < ALTA and t > (tocados[b] or 0.2) then
					local visto, lugar = t - tarda(b) - 0.06, antes[1].p
					for _, x in antes do
						if x.t <= visto then
							lugar = x.p
						end
					end
					local d = plano(q) - lugar
					if d.Magnitude < 5 then
						tocados[b] = t + 0.9
						local fuera = derecha(m.mira) * (if d:Dot(derecha(m.mira)) >= 0 then 1 else -1)
						golpear(m, b, D.aleta, { efecto = "empujar", direccion = fuera, empuja = 50 })
					end
				end
			end
			return true
		end)
	end)
	return BRINCA + caza + SOMBRA + MARCA + CAIDA, VARADO
end

-- ===== El templo hace agua ===== : el mar empuja por las juntas del piso y revienta bajo alguien, también entre ataque y ataque.
-- Con él tendido se calma: ese rato es el premio.
local EMPUJA, HIERVE, GEISER = 2, 1.1, 5 -- cada cuánto; cuánto hierve antes; medio lado
local function haceAgua(m: Enemigo)
	local t = -(m.respiro or 0)
	mientras(m, function(dt)
		t += if (m.entidad.abierto or 0) > os.clock() or (m.entidad.invulnerable or 0) > os.clock() then 0 else dt
		if t >= EMPUJA then
			t = 0
			local lista = presentes(m)
			local p = if #lista > 0 then lista[azar:NextInteger(1, #lista)].posicion() else nil
			if p then
				Tacticas.cuadroAvisado(m, enRaya(enFosa(m, p, ARENA - 6)), GEISER, HIERVE, m.info.dano * D.geiser, nil, { brota = true, color = tono(m) })
			end
		end
		return true
	end)
end

-- ===== Los tentáculos ===== (enfurecido): cada uno vive donde rompió una columna y azota a quien se le acerca.
type Tentaculo = { casa: Vector3, libre: number }
local brazos: { Tentaculo } = {}
local TENTACULO, TENDIDO = 30, 1.1 -- hasta dónde pega; cuánto se queda tendido
local function azota(m: Enemigo, i: number, desde: Vector3, dir: Vector3, aviso: number, veces: number, una: any)
	brazos[i].libre = os.clock() + aviso + TENDIDO + 0.6
	anunciar(m, "tentaculo", aviso, { i = i, desde = desde, dir = dir, largo = TENTACULO, tendido = TENDIDO, casa = brazos[i].casa })
	Tacticas.zonaAvisada(m, { tipo = "carril", pos = desde, dir = dir, largo = TENTACULO, ancho = 5, orden = "dentro" }, aviso, m.info.dano * veces, nil, { una = una, tono = "ABISMO" })
end
-- Las cuatro columnas que el escenario marcó como suyas.
local function casas(m: Enemigo): { Vector3 }
	local lista: { Vector3 } = {}
	local mapa = workspace:FindFirstChild("Mapa")
	for _, p in if mapa then mapa:GetChildren() else {} do
		if p:IsA("BasePart") and p.Name == "Columna" and p:GetAttribute("Suya") == "JefeLeviatan" then
			table.insert(lista, plano(p.Position))
		end
	end
	local c = plano(m.casa)
	for i = #lista + 1, 4 do -- sin escenario (en una prueba): en las cuatro esquinas
		lista[i] = c + girado(V(0, 0, 40), i * 90 + 45)
	end
	return lista
end
local CADA = 1.8
local function sueltos(m: Enemigo)
	local t = 0
	mientras(m, function(dt)
		if m.raiz:GetAttribute("Fase") ~= 2 then
			return true
		end
		t += if (m.entidad.abierto or 0) > os.clock() then 0 else dt -- mientras él está tendido no molestan: ese rato es el premio
		if t >= CADA then
			local cual, dir, cuanto = 0, Vector3.zero, TENTACULO + 4
			for i, x in brazos do
				if os.clock() > x.libre then
					for _, b in presentes(m) do
						local p = b.posicion()
						local d = if p then plano(p) - x.casa else nil
						if d and d.Magnitude < cuanto and d.Magnitude > 1 then
							cual, dir, cuanto = i, d.Unit, d.Magnitude
						end
					end
				end
			end
			if cual > 0 then
				t = 0
				azota(m, cual, brazos[cual].casa, dir, 1, D.suelto, nil)
			end
		end
		return true
	end)
end

-- ===== Azote ===== (enfurecido): los cuatro se hunden, salen en cruz alrededor de quien esté más lejos y pegan uno tras otro hacia el
-- centro. Se sale por una diagonal. Y otra vez, con la cruz girada.
local AZOTE, UNO_TRAS_OTRO, VUELVEN = 0.95, 0.22, 1.7
local function cruz(m: Enemigo, pos: Vector3, giro: number)
	local lejos, cuanto = plano(pos), -1
	for _, b in presentes(m) do
		local p = b.posicion()
		if p and (plano(p) - m.pos).Magnitude > cuanto then
			lejos, cuanto = plano(p), (plano(p) - m.pos).Magnitude
		end
	end
	local centro = enRaya(enFosa(m, lejos, 52))
	local una, dos = {}, {} -- los dos de cada línea se encuentran en medio: a cada quien le pega uno solo
	for i = 1, 4 do
		luego(m, (i - 1) * UNO_TRAS_OTRO, function()
			local d = girado(V(0, 0, 1), giro + i * 90)
			azota(m, i, centro + d * 18, -d, AZOTE, D.azote, if i % 2 == 0 then dos else una)
		end)
	end
end
local function azote(m: Enemigo, pos: Vector3): (number, number)
	m.mira = Tacticas.haciaJugador(m, pos)
	local giro = azar:NextInteger(0, 1) * 45
	anunciar(m, "azote", AZOTE, { otra = VUELVEN + AZOTE })
	cruz(m, pos, giro)
	luego(m, VUELVEN, function()
		local _, p = Tacticas.buscar(m)
		cruz(m, p or pos, giro + 45)
	end)
	return VUELVEN + AZOTE + 3 * UNO_TRAS_OTRO + 0.4, 0
end

-- ===== Rugido de espinas ===== (enfurecido): el piso entero se vuelve un tablero; brotan espinas de unas casillas y enseguida de las
-- otras. Se cambia de casilla en cuanto truenan.
local RUGE, LUEGO, CASILLA = 1.3, 0.85, 16
local function rugido(m: Enemigo, pos: Vector3): (number, number)
	m.mira = Tacticas.haciaJugador(m, pos)
	local c = V(math.round(m.casa.X / CASILLA) * CASILLA, 0, math.round(m.casa.Z / CASILLA) * CASILLA)
	anunciar(m, "rugido", RUGE, { luego = LUEGO, veces = 3 })
	for i = 0, 2 do
		luego(m, if i == 0 then 0 else RUGE + (i - 1) * LUEGO, function()
			Tacticas.zonaAvisada(m, { tipo = "tablero", pos = c, medio = CASILLA * 4, casilla = CASILLA, paso = CASILLA, turno = i % 2 }, if i == 0 then RUGE else LUEGO, m.info.dano * D.espinas, nil, { tono = "ABISMO" })
		end)
	end
	return RUGE + 2 * LUEGO + 0.4, 0
end

-- ===== Remolino ===== (enfurecido): el agua gira y jala a todos hacia el sello; en el fondo quema. Hay que correr hacia fuera desde el
-- principio. Al final clava ahí la boca abierta en cuatro: su descanso más largo.
local JUNTA, TRAGA, JALA_A, JALA, AVISA, FONDO, TRAGO = 1.2, 3.4, 38, 9, 1, 10, 2.8
local function remolino(m: Enemigo): (number, number)
	local c = plano(m.casa)
	local d = plano(m.pos) - c
	local fuera = if d.Magnitude > 2 then d.Unit else -m.mira
	anunciar(m, "remolino", JUNTA, { centro = c, radio = JALA_A, fondo = FONDO, traga = TRAGA, clavada = TRAGO })
	irA(m, c + fuera * 24, JUNTA)
	m.mira = -fuera
	Combate.efecto("zona", c, { forma = { tipo = "corona", pos = c, r0 = FONDO + 4, r1 = JALA_A, orden = "fuera" }, dur = JUNTA, tono = "ABISMO" })
	luego(m, JUNTA, function()
		Combate.efecto("corriente", c, { pos = c, radio = JALA_A, vel = JALA, gira = 5, dura = TRAGA, raiz = m.raiz })
		Tacticas.charco(m, { tipo = "cuadro", pos = c, medio = FONDO, alto = 4.6 }, TRAGA, m.info.dano * D.fondo, "ABISMO")
	end)
	luego(m, JUNTA + TRAGA - AVISA, function()
		Tacticas.cuadroAvisado(m, c, FONDO + 2, AVISA, m.info.dano * D.trago, nil, { color = "ABISMO" })
	end)
	luego(m, JUNTA + TRAGA, function()
		Tacticas.ondaCuadrada(m, c, FONDO + 2, 34, 28, m.info.dano * D.onda, "ABISMO")
		clavar(m, c, TRAGO)
	end)
	return JUNTA + TRAGA, TRAGO
end

-- ===== El orden ===== : cada ataque dice cuánto dura y cuánto queda después tendido; aquí se le suma el descanso.
type Suyo = (m: Enemigo, pos: Vector3, ahora: number, furia: boolean) -> (number, number)
local function turno(ataque: Suyo, descanso: number): Tacticas.Ataque
	return function(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
		local dura, tendido = ataque(m, pos, ahora, furia)
		m.ocupado = ahora + dura + tendido + descanso
	end
end
-- Que su cuello no se salga de entre las columnas (bajo el agua sí va por donde quiere).
local function enSuSitio(m: Enemigo)
	mientras(m, function()
		if m.raiz:GetAttribute("Hundido") ~= true then
			local dentro = enFosa(m, m.pos, ORILLA + 14)
			if (dentro - plano(m.pos)).Magnitude > 0.05 then
				llevar(m, dentro)
			end
		end
		return true
	end)
end

local CAMBIA, ROMPE, BROTAN = 3.6, 1.2, 2.7 -- cuánto tarda en transformarse; cuándo se le cae el bronce; cuándo salen los tentáculos
local Plan: Tacticas.Plan = {
	alerta = function(m: Enemigo, ahora: number) -- hasta que alguien entra, sólo hay agua
		local _, pos = Tacticas.buscar(m)
		if pos then
			m.mira = Tacticas.haciaJugador(m, pos)
		end
		m.raiz:SetAttribute("Despierto", true)
		anunciar(m, "alerta", 1.6)
		m.ocupado = ahora + 2.8
		enSuSitio(m)
		haceAgua(m)
	end,
	calma = { turno(mordida, 0.15), turno(coletazo, 0.15), turno(chorro, 0.15), turno(marejada, 0), turno(mordida, 0.15), turno(zambullida, 0.15) },
	furia = {
		turno(mordida, 0.1), turno(azote, 0.1), turno(chorro, 0.1), turno(rugido, 0.1), turno(zambullida, 0.1), turno(marejada, 0), turno(coletazo, 0.1), turno(remolino, 0.1),
	},
	acercarse = 3,
	cambio = function(m: Enemigo, ahora: number)
		levantar(m)
		m.raiz:SetAttribute("Hundido", nil)
		m.entidad.invulnerable = ahora + CAMBIA
		m.ocupado = ahora + CAMBIA + 0.3
		brazos = {}
		for i, p in casas(m) do
			brazos[i] = { casa = p, libre = ahora + CAMBIA + 1 + i * 0.4 }
			m.raiz:SetAttribute("Tentaculo" .. i, p)
		end
		anunciar(m, "fase", CAMBIA, { rompe = ROMPE, brotan = BROTAN })
		irA(m, enFosa(m, m.pos, 20), 1)
		luego(m, ROMPE, function()
			m.raiz:SetAttribute("Fase", 2)
			sueltos(m)
		end)
		local una = {}
		for i, x in brazos do -- cada columna revienta al salir el suyo
			luego(m, BROTAN - 1.2 + (i - 1) * 0.15, function()
				Tacticas.cuadroAvisado(m, enRaya(x.casa), 8, 1.2, m.info.dano * D.brota, "empujar", { color = "ABISMO" })
			end)
		end
		luego(m, CAMBIA - 0.9, function()
			Tacticas.zonaAvisada(m, { tipo = "corona", pos = plano(m.pos), r0 = 0, r1 = 24, paso = 2, orden = "dentro" }, 0.9, m.info.dano * D.brota, "empujar", { tono = "ABISMO", empuja = 100, una = una })
		end)
	end,
	vuelve = function(m: Enemigo)
		levantar(m)
		for _, nombre in { "Despierto", "Hundido", "CaeEn" } do
			m.raiz:SetAttribute(nombre, nil)
		end
	end,
}
return Plan
