--!strict
-- El Fénix de Ceniza. El primero que vuela: sus pasadas parten el cráter con caminos de fuego, lanza las plumas de sus alas como
-- cuchillas (las columnas bajas las detienen), levanta olas de brasas con el aleteo y hace llover brasas marcadas. Casi todo lo
-- suyo se esquiva saliendo de una franja o saltando a ritmo. Su premio es cuando se queda sin aire: después de la Estela, del
-- último aletazo del Vendaval y de la Rueda del halo.
-- A media vida parece que lo mataste: se consume y deja caer un huevo de ceniza al que se le puede pegar (hasta 10 % de su vida);
-- si se lo sacas antes de tiempo, rompe el cascarón mareado. Renace con fuego blanco-azul: lo mismo, más duro, y además las
-- Columnas de fuego blanco y la Rueda del halo.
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
	estela = 1, fuego = 0.25, cuchilla = 0.75, ola = 0.6, reventon = 0.6, brasa = 0.7, cola = 0.8,
	latido = 0.4, renacer = 1.2, columna = 1.2, onda = 0.6, rayo = 0.8,
}
local ARENA = 66 -- hasta dónde llega el piso libre, desde el centro
local ALTA = 4.9 -- lo que pasa bajito: con un salto normal no te toca (igual que en Tacticas)

local function tono(m: Enemigo): string -- su fuego: de brasa en la primera vida, blanco-azul en la segunda
	return if m.raiz:GetAttribute("Fase") == 2 then "CELESTE" else "LUMBRE"
end
local function girado(dir: Vector3, grados: number): Vector3
	return CFrame.Angles(0, math.rad(grados), 0) * dir
end
local function enRaya(p: Vector3): Vector3
	return V(math.round(p.X / 2) * 2, 0, math.round(p.Z / 2) * 2)
end
local function enCentro(p: Vector3): Vector3
	return V(math.floor(p.X / 2) * 2 + 1, 0, math.floor(p.Z / 2) * 2 + 1)
end
-- El punto más cercano a `p` que queda a no más de `radio` del centro del cráter.
local function enCrater(m: Enemigo, p: Vector3, radio: number): Vector3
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
-- Quiénes pelean en su cráter.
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
-- Se mueve solo hasta `a` en `seg` segundos (su dibujo vuela por su cuenta; esto es donde se le pega).
local function irA(m: Enemigo, a: Vector3, seg: number)
	local de, t = plano(m.pos), 0
	mientras(m, function(dt)
		t += dt
		local f = math.clamp(t / seg, 0, 1)
		llevar(m, de:Lerp(plano(a), f * f * (3 - 2 * f)))
		return t < seg
	end)
end
-- Varias ondas cuadradas que salen juntas y se cruzan: se saltan, y a cada quien le pega una sola.
local function ondas(m: Enemigo, centros: { Vector3 }, desde: number, hasta: number, vel: number, veces: number, empuja: number?, color: string)
	for _, c in centros do
		Combate.efecto("onda", c, { pos = c, desde = desde, hasta = hasta, vel = vel, color = color })
	end
	local t = 0
	local tocados: { [Entidad]: boolean } = {}
	mientras(m, function(dt)
		t += dt
		for b in Combate.entidades do
			local p = if b.jugador and not tocados[b] then b.posicion() else nil
			if p and p.Y - m.casa.Y < ALTA then
				local r = desde + vel * (t - tarda(b)) -- por dónde van en su pantalla
				for _, c in centros do
					local d = math.max(math.abs(p.X - c.X), math.abs(p.Z - c.Z))
					if r >= desde and r <= hasta and d <= r + 1.6 and d >= r - 1.6 - vel * dt then
						tocados[b] = true
						golpear(m, b, veces, { efecto = if empuja then "empujar" else nil, centro = c, empuja = empuja })
						break
					end
				end
			end
		end
		return desde + vel * (t - 0.25) < hasta
	end)
end

-- ===== Estela de ceniza ===== : despega hacia la orilla y cruza todo el cráter en una pasada rasante. La franja pasa por donde
-- estás (te sigue medio segundo y se fija): hay que salirse de lado. Queda ardiendo y parte la arena en dos. Aterriza sin aire.
local DESPEGA, SIGUE, VUELO, RAPIDO, ANCHO = 1.1, 0.5, 75, 65, 10
local PASADA = VUELO * 2 / RAPIDO -- lo que tarda en cruzar
local VUELTA, ATERRIZA, JADEA = 1, 1.1, 2.5
-- Dónde están las seis columnas bajas (las que el escenario marcó como suyas).
local bajas: { Vector3 } = {}
local buscadas = false
local function columnasBajas(): { Vector3 }
	if not buscadas then
		buscadas = true
		local mapa = workspace:FindFirstChild("Mapa")
		for _, p in if mapa then mapa:GetChildren() else {} do
			if p:IsA("BasePart") and p:GetAttribute("Suya") == "JefeFenix" then
				table.insert(bajas, plano(p.Position))
			end
		end
	end
	return bajas
end
-- La línea que pasa por `por` lo más parecida a `dir` que no se lleve una columna baja ni roce la pared de lado.
-- Devuelve su punto más cercano al centro, su rumbo y la mitad de lo que mide dentro del cráter.
local function franja(m: Enemigo, por: Vector3, dir: Vector3, conColumnas: boolean): (Vector3, Vector3, number)
	local c = plano(m.casa)
	local mejor, cuanto = dir, -1
	for paso = 0, 15 do
		for _, lado in { 1, -1 } do
			local d = girado(dir, paso * 6 * lado)
			local o = por - d * (por - c):Dot(d)
			local libre = 99
			if conColumnas then
				for _, col in columnasBajas() do
					local q = col - por
					libre = math.min(libre, math.abs(q.Z * d.X - q.X * d.Z))
				end
			end
			local vale = math.min(libre, 9) - math.max(0, (o - c).Magnitude - 34) * 0.5
			if vale > cuanto then
				mejor, cuanto = d, vale
			end
			if vale >= 9 then
				break
			end
		end
		if cuanto >= 9 then
			break
		end
	end
	local o = por - mejor * (por - c):Dot(mejor)
	local lejos = math.min((o - c).Magnitude, ARENA - 8)
	return o, mejor, math.sqrt((ARENA + 2) ^ 2 - lejos ^ 2)
end
-- Una pasada: empieza en `espera` segundos. Avisa la franja, pega al pasar y deja el fuego por tramos, detrás de él.
local function pasada(m: Enemigo, o: Vector3, d: Vector3, medio: number, espera: number, arde: number)
	local color = tono(m)
	local carril: Formas.Forma = { tipo = "carril", pos = o - d * medio, dir = d, largo = medio * 2, ancho = ANCHO }
	Combate.efecto("zona", carril.pos, { forma = carril, dur = espera, tono = color })
	local t, puesto = -espera, -medio
	local tocados: { [Entidad]: boolean } = {}
	mientras(m, function(dt)
		t += dt
		if t < 0 then
			return true
		end
		local va = -VUELO + RAPIDO * t
		llevar(m, o + d * math.clamp(va, -(medio - 10), medio - 10))
		m.mira = d
		while puesto < medio and puesto < va do -- el fuego, a su paso
			local largo = math.min(15, medio - puesto)
			Tacticas.charco(m, { tipo = "carril", pos = o + d * puesto, dir = d, largo = largo, ancho = ANCHO, alto = 4.6 }, arde, m.info.dano * D.fuego, color)
			puesto += largo
		end
		for b in Combate.entidades do
			local p = if b.jugador and not tocados[b] then b.posicion() else nil
			if p and p.Y - m.casa.Y < 14 and Formas.dentro(carril, p) then
				local q = plano(p) - o
				local frente, lado = q:Dot(d), q.Z * d.X - q.X * d.Z
				local suyo = va - RAPIDO * tarda(b) -- por dónde va en su pantalla
				if suyo >= frente - 3 and suyo <= frente + 3 + RAPIDO * dt then
					tocados[b] = true
					local fuera = V(-d.Z, 0, d.X) * (if lado >= 0 then 1 else -1) -- lo avienta de lado, fuera del fuego
					golpear(m, b, D.estela, { efecto = "empujar", direccion = fuera, empuja = 50 })
				end
			end
		end
		return t < PASADA
	end)
end
-- Dónde se posa y hacia dónde queda viendo: sobre su franja, un poco más allá de donde estaba a quien persiguió y de cara a
-- él; si ahí no cabe (estaba junto a la pared), un poco antes. Nunca encima.
local function posadero(o: Vector3, d: Vector3, medio: number, fijo: Vector3): (Vector3, Vector3)
	local suyo = (fijo - o):Dot(d)
	if suyo + 17 <= medio - 16 then
		return o + d * (suyo + 17), -d
	end
	return o + d * math.max(suyo - 17, -(medio - 16)), d
end
local function estela(m: Enemigo, pos: Vector3, ahora: number, furia: boolean): (number, number)
	local dos = furia and m.raiz:GetAttribute("Fase") == 2
	local serie = ((m.raiz:GetAttribute("Estelas") :: number?) or 0) + 1
	m.raiz:SetAttribute("Estelas", serie)
	local de = plano(m.pos)
	local rumbo = Tacticas.haciaJugador(m, pos)
	m.mira = rumbo
	local arde = if dos then 7 else 5
	local total = DESPEGA + PASADA + (if dos then VUELTA + PASADA else 0)
	anunciar(m, "estela", DESPEGA, { mano = "E", serie = serie, de = de, dos = dos, vuelta = VUELTA, baja = ATERRIZA, vuelo = VUELO, rapido = RAPIDO, jadea = JADEA })
	local o1: Vector3, d1: Vector3, medio1: number = de, rumbo, 60
	local posa, mira = de, -rumbo
	Tacticas.seguir(m, pos, SIGUE, function(fijo)
		o1, d1, medio1 = franja(m, fijo, rumbo, not dos)
		posa, mira = posadero(o1, d1, medio1, fijo)
		m.raiz:SetAttribute("EstelaP", posa)
		m.raiz:SetAttribute("EstelaM", mira)
		m.raiz:SetAttribute("EstelaO1", V(o1.X, medio1, o1.Z))
		m.raiz:SetAttribute("EstelaD1", V(d1.X, serie, d1.Z))
		pasada(m, o1, d1, medio1, DESPEGA - SIGUE, arde)
		irA(m, o1 - d1 * (medio1 - 10), DESPEGA - SIGUE)
	end, "E")
	if dos then -- la segunda cruza a la primera: se avisa cuando empieza la primera, por donde estés entonces
		luego(m, DESPEGA, function()
			local _, p = Tacticas.buscar(m)
			Tacticas.seguir(m, p or pos, SIGUE, function(fijo)
				local cruza = V(-d1.Z, 0, d1.X)
				if (fijo - o1):Dot(d1) < 0 then -- viene de regreso: entra por el lado en que acabó la primera
					cruza = girado(cruza, 25)
				else
					cruza = girado(cruza, -25)
				end
				local o2, d2, medio2 = franja(m, fijo, cruza, false)
				m.raiz:SetAttribute("EstelaO2", V(o2.X, medio2, o2.Z))
				m.raiz:SetAttribute("EstelaD2", V(d2.X, serie, d2.Z))
				pasada(m, o2, d2, medio2, PASADA - SIGUE + VUELTA, arde)
				luego(m, PASADA - SIGUE, function()
					irA(m, o2 - d2 * (medio2 - 10), VUELTA)
				end)
				posa, mira = posadero(o2, d2, medio2, fijo)
				m.raiz:SetAttribute("EstelaP", posa)
				m.raiz:SetAttribute("EstelaM", mira)
			end, "E")
		end)
	end
	luego(m, total, function() -- da la vuelta allá arriba y baja a posarse sobre su propia franja, de cara al centro
		irA(m, posa, ATERRIZA)
		m.mira = mira
	end)
	luego(m, total + ATERRIZA, function() -- cae con todo su peso: una onda que se salta, y se queda sin aire
		m.mira = mira
		ondas(m, { plano(posa) }, 4, 22, 22, D.onda, nil, tono(m))
		Tacticas.abrir(m, JADEA)
	end)
	return total + ATERRIZA, JADEA
end

-- ===== Abanico de cuchillas ===== : echa atrás un ala y barre: siete plumas salen por carriles con huecos entre ellas. Enseguida
-- la otra ala, corrida medio hueco. Las columnas bajas las detienen; pegado a él no llegan.
local ABANICO, ENTRE, CERCA, LEJOS, ABRE, FILO = 0.9, 0.7, 8, 46, 100, 80
-- A cuántos grados de su frente sale cada cuchilla de esa tanda (el guion hace la misma cuenta).
local function carriles(tanda: number): { number }
	local lista = {}
	local n = if tanda % 2 == 1 then 7 else 6
	for i = 1, n do
		lista[i] = (i - (n + 1) / 2) * ABRE / 6
	end
	return lista
end
local function abanico(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local dir = Tacticas.haciaJugador(m, pos)
	local desde = plano(m.pos)
	m.mira = dir
	local tandas = if furia then 4 else 3
	local color = tono(m)
	-- hasta dónde llega cada una: lo que haya en medio (una columna, el nido) la detiene
	local largos: { { number } } = {}
	for k = 1, tandas do
		largos[k] = {}
		for i, g in carriles(k) do
			local d = girado(dir, g)
			local choque = workspace:Raycast(desde + V(0, m.casa.Y + 4, 0), d * LEJOS, Combate.rayos)
			largos[k][i] = math.floor(if choque then (plano(choque.Position) - desde).Magnitude else LEJOS)
		end
	end
	anunciar(m, "abanico", ABANICO, { tandas = tandas, entre = ENTRE, largos = largos, cerca = CERCA, abre = ABRE, filo = FILO })
	for k = 1, tandas do
		local aviso = if k == 1 then ABANICO else ENTRE
		luego(m, if k == 1 then 0 else ABANICO + (k - 2) * ENTRE, function()
			local formas: { Formas.Forma } = {}
			for i, g in carriles(k) do
				local d = girado(dir, g)
				if largos[k][i] > CERCA + 2 then
					local f: Formas.Forma = { tipo = "carril", pos = desde + d * CERCA, dir = d, largo = largos[k][i] - CERCA, ancho = 4 }
					table.insert(formas, f)
					Combate.efecto("zona", f.pos, { forma = f, dur = aviso, tono = color })
				end
			end
			local t = -aviso
			local tocados: { [Entidad]: boolean } = {}
			mientras(m, function(dt) -- vuelan: a cada quien le llega la suya cuando la ve llegar
				t += dt
				if t < 0 then
					return true
				end
				for b in Combate.entidades do
					local p = if b.jugador and not tocados[b] then b.posicion() else nil
					if p then
						local lejos = (plano(p) - desde).Magnitude
						if CERCA + FILO * (t - tarda(b)) >= lejos then
							for _, f in formas do
								if Formas.dentro(f, p) then
									tocados[b] = true
									golpear(m, b, D.cuchilla, { direccion = f.dir })
									break
								end
							end
						end
					end
				end
				return CERCA + FILO * (t - 0.25) < LEJOS
			end)
		end)
	end
	return ABANICO + (tandas - 1) * ENTRE + 0.5, 0
end

-- ===== Vendaval ===== : se alza y da aletazos; cada uno manda una ola bajita de brasas que se salta. El primero además revienta
-- el cuadro bajo su cuerpo. La última del renacido es alta y sólo se pasa por su hueco. Al acabar se queda sin aire.
local VENDAVAL, ALETEO, SIN_AIRE, SALE, CORRE = 1, 0.7, 2, 11, 26
local function vendaval(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	local dir = Tacticas.haciaJugador(m, pos)
	local desde = enRaya(plano(m.pos))
	m.mira = dir
	local n = if furia then 5 else 4
	local color = tono(m)
	local nace = desde + dir * SALE
	local c = plano(m.casa)
	local hasta = 20 -- hasta la pared
	while hasta < 110 and (nace + dir * (hasta + 2) - c).Magnitude < ARENA + 2 do
		hasta += 2
	end
	anunciar(m, "vendaval", VENDAVAL, { aleteos = n, entre = ALETEO, cansa = SIN_AIRE })
	Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = desde, medio = 10, orden = "fuera" }, VENDAVAL, m.info.dano * D.reventon, "empujar", { tono = color, empuja = 60 })
	for i = 1, n do
		local aviso = if i == 1 then VENDAVAL else ALETEO
		luego(m, VENDAVAL + (i - 1) * ALETEO - aviso, function()
			local alta = furia and i == n
			local huecos: { { number } } = {}
			if alta then -- el hueco queda cerca de alguien, pero no donde está parado
				local _, p = Tacticas.buscar(m)
				local q = plano(p or pos) - nace
				local suyo = q.Z * dir.X - q.X * dir.Z
				local medio = math.clamp(suyo + (if azar:NextNumber() < 0.5 then -1 else 1) * azar:NextNumber(8, 12), -26, 26)
				huecos = { { medio - 4, medio + 4 } }
			end
			Tacticas.muro(m, {
				pos = nace, dir = dir, ancho = 64, huecos = huecos, recorre = hasta, vel = CORRE, alto = if alta then 12 else 2, aviso = aviso, tono = color,
				dano = m.info.dano * D.ola, efecto = "empujar", empuja = 80,
			})
		end)
	end
	local total = VENDAVAL + (n - 1) * ALETEO + 0.35
	luego(m, total, function()
		Tacticas.abrir(m, SIN_AIRE)
	end)
	return total, SIN_AIRE
end

-- ===== Lluvia de brasas ===== : grita al cielo y la cresta escupe brasas. Cada marca persigue a alguien, se fija y le cae la
-- suya; donde cae queda un charco. No hay que dejar de moverse ni regresar sobre tus marcas. Entre varios se reparten.
local GRITA, PERSIGUE, CAE, CADA, QUEMA = 0.8, 0.7, 0.6, 0.35, 3
local function lluvia(m: Enemigo, pos: Vector3, _: number, furia: boolean): (number, number)
	m.mira = Tacticas.haciaJugador(m, pos)
	local n = if furia then 14 else 10
	local serie = ((m.raiz:GetAttribute("Lluvias") :: number?) or 0) + 1
	m.raiz:SetAttribute("Lluvias", serie)
	local color = tono(m)
	anunciar(m, "lluvia", GRITA, { n = n, entre = CADA, sigue = PERSIGUE, cae = CAE, serie = serie, antes = GRITA - 0.3 })
	for i = 1, n do
		luego(m, 0.3 + (i - 1) * CADA, function()
			local gente = presentes(m)
			local quien = gente[(i - 1) % math.max(#gente, 1) + 1]
			local ultimo = plano(pos)
			local t, manda = 0, 1
			mientras(m, function(dt)
				t += dt
				manda += dt
				local p = if quien then quien.posicion() else nil
				if p then
					ultimo = plano(p)
				end
				if t >= PERSIGUE then
					local fijo = enCentro(enCrater(m, ultimo, ARENA - 4))
					m.raiz:SetAttribute("PuntoL" .. i, V(fijo.X, -serie, fijo.Z)) -- ya se fijó: ahí cae
					Tacticas.cuadroAvisado(m, fijo, 3, CAE, m.info.dano * D.brasa, nil, { cae = true, color = color })
					luego(m, CAE, function()
						Tacticas.charco(m, { tipo = "cuadro", pos = fijo, medio = 3, alto = 4.6 }, QUEMA, m.info.dano * D.fuego, color)
					end)
					return false
				end
				if manda >= 0.05 then
					manda = 0
					m.raiz:SetAttribute("PuntoL" .. i, V(ultimo.X, serie, ultimo.Z))
				end
				return true
			end)
		end)
	end
	return GRITA + (n - 1) * CADA * 0.5, 0 -- no espera a que caigan todas: lo siguiente llega con las últimas en el aire
end

-- ===== Coletazo ===== : a quien se le queda pegado por detrás mientras ataca. En vez de voltear a verlo le da la espalda del
-- todo y suelta un latigazo de la cola entera: medio círculo hacia él.
local COLA, LARGA, AGUANTA = 0.75, 20, 1.5
-- Lleva la cuenta de cuánto lleva alguien pegado a su espalda (con la guardia abierta no cuenta: ahí es su premio).
-- La cuenta va en un atributo, por pasos, para que no viaje a cada cuadro.
local function vigilar(m: Enemigo)
	local t, dicho = 0, 0
	m.raiz:SetAttribute("Pegado", 0)
	mientras(m, function(dt)
		if m.raiz:GetAttribute("Pegado") == 0 and dicho > 0 then -- ya dio el coletazo
			t, dicho = 0, 0
		end
		local hay = false
		if (m.entidad.abierto or 0) <= os.clock() and m.raiz:GetAttribute("Fase") ~= 3 then
			for _, b in presentes(m) do
				local p = b.posicion()
				local q = if p then plano(p - m.pos) else nil
				hay = hay or (q ~= nil and q.Magnitude < 14 and q:Dot(m.mira) < q.Magnitude * 0.2)
			end
		end
		t = if hay then t + dt else math.max(0, t - dt * 0.5)
		local paso = math.floor(t * 2) / 2
		if paso ~= dicho then
			dicho = paso
			m.raiz:SetAttribute("Pegado", paso)
		end
		return true
	end)
end
local function coletazo(m: Enemigo, hacia: Vector3): (number, number)
	local desde = plano(m.pos)
	m.mira = -hacia
	anunciar(m, "coletazo", COLA)
	Tacticas.zonaAvisada(m, { tipo = "abanico", pos = desde, dir = hacia, r0 = 0, r1 = LARGA, angulo = 200, paso = 2, orden = "derecha" }, COLA, m.info.dano * D.cola, "empujar", { tono = tono(m), empuja = 70 })
	return COLA + 0.7, 0
end
-- ¿A quién le toca el coletazo? Hacia dónde está el que tiene más cerca.
local function pegado(m: Enemigo): Vector3?
	if ((m.raiz:GetAttribute("Pegado") :: number?) or 0) < AGUANTA then
		return nil
	end
	local mejor: Vector3? = nil
	for _, b in presentes(m) do
		local p = b.posicion()
		local q = if p then plano(p - m.pos) else nil
		if q and q.Magnitude > 0.5 and q.Magnitude < LARGA and (not mejor or q.Magnitude < mejor.Magnitude) then
			mejor = q
		end
	end
	m.raiz:SetAttribute("Pegado", 0)
	return if mejor then mejor.Unit else nil
end

-- ===== Columnas de fuego blanco ===== (renacido): se cierra con las alas; un cuadro celeste persigue a cada quien y se fija, y
-- otros dos caen cerca de él. Abre las alas y de cada uno sube una columna; enseguida, de cada una sale una onda: se cruzan.
local CIERRA, CUADRO, ONDA, DOBLE, OTRA = 1.1, 0.6, 0.3, 0.55, 1.5
local function tandaDeColumnas(m: Enemigo, pos: Vector3)
	m.mira = Tacticas.haciaJugador(m, pos)
	local serie = ((m.raiz:GetAttribute("Columnas") :: number?) or 0) + 1
	m.raiz:SetAttribute("Columnas", serie)
	local gente = presentes(m)
	local cuantas = math.min(#gente, 4) + 2
	anunciar(m, "columnas", CIERRA, { n = cuantas, serie = serie, onda = ONDA })
	local una = {}
	local centros: { Vector3 } = {}
	local function marcar(i: number, p: Vector3, aviso: number)
		local fijo = enRaya(enCrater(m, p, ARENA - 8))
		centros[i] = fijo
		m.raiz:SetAttribute("PuntoC" .. i, V(fijo.X, -serie, fijo.Z))
		Tacticas.zonaAvisada(m, { tipo = "cuadro", pos = fijo, medio = 6, orden = "fuera" }, aviso, m.info.dano * D.columna, nil, { tono = "CELESTE", una = una })
	end
	local giro = azar:NextNumber(0, math.pi * 2)
	for i = 1, cuantas do
		local quien = gente[i]
		if i > cuantas - 2 then -- las dos sueltas, a los lados de él
			local a = giro + (i - cuantas) * math.pi
			marcar(i, plano(m.pos) + V(math.cos(a), 0, math.sin(a)) * 14, CIERRA)
		else
			local ultimo = plano(pos)
			local t, manda = 0, 1
			mientras(m, function(dt)
				t += dt
				manda += dt
				local p = quien.posicion()
				if p then
					ultimo = plano(p)
				end
				if t >= CUADRO then
					marcar(i, ultimo, CIERRA - CUADRO)
					return false
				end
				if manda >= 0.05 then
					manda = 0
					m.raiz:SetAttribute("PuntoC" .. i, V(ultimo.X, serie, ultimo.Z))
				end
				return true
			end)
		end
	end
	luego(m, CIERRA + ONDA, function()
		local lista: { Vector3 } = {}
		for _, c in centros do
			table.insert(lista, c)
		end
		ondas(m, lista, 6, 20, 22, D.onda, nil, "CELESTE")
		luego(m, DOBLE, function() -- y otra detrás: hay que saltar dos veces
			ondas(m, lista, 6, 20, 22, D.onda, nil, "CELESTE")
		end)
	end)
end
-- Dos tandas: la segunda vuelve a apuntar cuando la primera apenas sube.
local function columnas(m: Enemigo, pos: Vector3): (number, number)
	tandaDeColumnas(m, pos)
	luego(m, OTRA, function()
		local _, p = Tacticas.buscar(m)
		tandaDeColumnas(m, p or pos)
	end)
	return OTRA + CIERRA + ONDA + DOBLE + 0.6, 0
end

-- ===== Rueda del halo ===== (renacido): vuela al centro, el halo se suelta de su espalda y baja acostado; de sus cuatro plumas
-- largas salen cuatro rayos bajos que barren el cráter. A media vuelta destella, se detiene y gira al revés. Se saltan.
local SUELTA, GIRA, PARA, GRADOS, RESPIRA = 1.3, 6, 0.5, 45, 3
-- Cuántos grados lleva girados a los `t` segundos (el guion hace la misma cuenta).
local function girados(t: number): number
	local ida = (GIRA - PARA) / 2
	return GRADOS * (if t < ida then t elseif t < ida + PARA then ida else ida - (t - ida - PARA))
end
local function rueda(m: Enemigo, pos: Vector3): (number, number)
	local c = plano(m.casa)
	local hacia = plano(pos) - c
	local dir = girado(if hacia.Magnitude > 1 then hacia.Unit else m.mira, 45) -- empieza con alguien justo entre dos rayos
	local sentido = if azar:NextNumber() < 0.5 then 1 else -1
	anunciar(m, "rueda", SUELTA, { dir = dir, sentido = sentido, gira = GIRA, para = PARA, grados = GRADOS, centro = c, respira = RESPIRA })
	irA(m, c, SUELTA - 0.4)
	Combate.efecto("zona", c, { forma = { tipo = "cruz", pos = c, dir = dir, ancho = 4, frente = ARENA, lados = ARENA, atras = ARENA, paso = 2, orden = "dentro" }, dur = SUELTA, tono = "CELESTE" })
	local t = -SUELTA
	local listos: { [Entidad]: { number } } = {}
	local a0 = math.deg(math.atan2(dir.X, dir.Z))
	mientras(m, function(dt)
		t += dt
		if t < 0 then
			return true
		end
		for b in Combate.entidades do
			local p = if b.jugador then b.posicion() else nil
			local suyo = t - (if p then tarda(b) else 0) -- cuándo va en su pantalla
			if p and suyo > 0 and suyo < GIRA and p.Y - m.casa.Y < ALTA then
				local q = plano(p) - c
				local r = q.Magnitude
				if r > 5 and r < ARENA + 6 then
					local va, antes = girados(suyo) * sentido, girados(math.max(0, suyo - dt)) * sentido
					local suyoEn = math.deg(math.atan2(q.X, q.Z)) - a0
					local grueso = math.deg(1.3 / r) + math.abs(va - antes)
					for i = 0, 3 do
						local falta = (suyoEn - va - i * 90 + 180) % 360 - 180
						local lista = listos[b] or { 0, 0, 0, 0 }
						listos[b] = lista
						if math.abs(falta) <= grueso and t >= lista[i + 1] then
							lista[i + 1] = t + 1 -- el mismo rayo no te vuelve a pegar enseguida
							golpear(m, b, D.rayo, { centro = c })
						end
					end
				end
			end
		end
		return t < GIRA + 0.25
	end)
	luego(m, SUELTA + GIRA, function()
		Tacticas.abrir(m, RESPIRA)
	end)
	return SUELTA + GIRA, RESPIRA
end

-- ===== El orden ===== : cada ataque dice cuánto dura y cuánto queda después sin aire; aquí se le suma el descanso. Con muy
-- poca vida encadena dos sin descanso. Si alguien se le quedó pegado a la espalda, primero el coletazo.
type Suyo = (m: Enemigo, pos: Vector3, ahora: number, furia: boolean) -> (number, number)
local Plan: Tacticas.Plan
local function turno(ataque: Suyo, descanso: number): Tacticas.Ataque
	return function(m: Enemigo, pos: Vector3, ahora: number, furia: boolean)
		local atras = pegado(m)
		if atras then
			m.turno -= 1
			m.ocupado = ahora + coletazo(m, atras)
			return
		end
		local dura, cansado = ataque(m, pos, ahora, furia)
		m.ocupado = ahora + dura + cansado + descanso
		if furia and m.vida < m.vidaMax * 0.2 and m.raiz:GetAttribute("Seguido") ~= true then
			m.raiz:SetAttribute("Seguido", true) -- el que sigue ya no encadena otro
			luego(m, dura + cansado, function()
				local _, p = Tacticas.buscar(m)
				m.turno = m.turno % #Plan.furia + 1
				Plan.furia[m.turno](m, p or pos, os.clock(), true)
				m.listo = m.ocupado + 0.5
				m.raiz:SetAttribute("Seguido", nil)
			end)
			m.ocupado = ahora + dura + cansado + 0.6 -- el encadenado pone el suyo cuando empieza
		end
	end
end

-- ===== A media vida ===== : la muerte falsa, el huevo y el renacer.
local MUERE = 2.9 -- hasta que el huevo golpea el piso
local HUEVO, LATE, ROMPE, SE_ABRE, MAREO = 7, 1.4, 1.2, 1.4, 1.5
local QUITA = 0.1 -- lo más que puede perder mientras es huevo, de toda su vida
-- Renacido, el cráter entero arde con él: cada tanto escupe una brasa bajo alguien, también entre ataque y ataque.
-- Mientras tiene la guardia abierta se calma: ese rato es el premio.
local ESCUPE, AVISA = 1.5, 0.9
local function craterVivo(m: Enemigo)
	local t, turnoDe = 0, 0
	mientras(m, function(dt)
		if m.raiz:GetAttribute("Fase") ~= 2 then
			return false
		end
		t += if (m.entidad.abierto or 0) > os.clock() then 0 else dt
		if t >= ESCUPE then
			t = 0
			local gente = presentes(m)
			turnoDe += 1
			local quien = gente[(turnoDe - 1) % math.max(#gente, 1) + 1]
			local p = if quien then quien.posicion() else nil
			if p then
				local fijo = enCentro(enCrater(m, plano(p), ARENA - 4))
				Tacticas.cuadroAvisado(m, fijo, 3, AVISA, m.info.dano * D.brasa, nil, { cae = true, color = "CELESTE" })
				luego(m, AVISA, function()
					Tacticas.charco(m, { tipo = "cuadro", pos = fijo, medio = 3, alto = 4.6 }, 3, m.info.dano * D.fuego, "CELESTE")
				end)
			end
		end
		return true
	end)
end
local function renacer(m: Enemigo, mareado: boolean)
	local ahora = os.clock()
	local centro = plano(m.pos)
	anunciar(m, "renace", ROMPE, { mareado = mareado, abre = SE_ABRE, mareo = MAREO })
	Tacticas.zonaAvisada(m, { tipo = "corona", pos = centro, r0 = 0, r1 = 26, paso = 2, orden = "dentro" }, ROMPE, m.info.dano * D.renacer, "empujar", { tono = "CELESTE", empuja = 100 })
	m.ocupado = ahora + ROMPE + SE_ABRE + (if mareado then MAREO else 0.3)
	m.listo = m.ocupado + 0.4
	luego(m, ROMPE, function()
		m.entidad.invulnerable = os.clock() + SE_ABRE -- no le entra nada hasta que termina de abrirse
		m.entidad.abierto = 0
		m.raiz:SetAttribute("Abierto", nil)
		m.raiz:SetAttribute("Fase", 2)
		craterVivo(m)
	end)
	if mareado then -- el premio de quien se arriesgó a romperlo
		luego(m, ROMPE + SE_ABRE, function()
			Tacticas.abrir(m, MAREO)
		end)
	end
end
local function huevo(m: Enemigo)
	local centro = plano(m.pos)
	local pelea = m.pelea
	local queda = m.vida / m.vidaMax - QUITA -- de aquí no baja, aunque llegue más gente y tenga más vida
	local roto = false
	-- Lo que le entra de más no cuenta: el huevo no se muere.
	local quitar = m.entidad.quitarVida
	m.entidad.quitarVida = function(cantidad, atacante, familia, con)
		if m.pelea ~= pelea or m.raiz:GetAttribute("Fase") ~= 3 then
			m.entidad.quitarVida = quitar
			return quitar(cantidad, atacante, familia, con)
		end
		local cabe = m.vida - queda * m.vidaMax
		if cabe > 0.5 then
			quitar(math.min(cantidad, cabe), atacante, familia, con)
		end
	end
	Tacticas.abrir(m, HUEVO + ROMPE)
	local t, latidos = 0, 0
	mientras(m, function(dt)
		t += dt
		if roto then
			return false
		end
		if m.vida <= queda * m.vidaMax + 1 then -- se lo sacaron: se rompe antes y ya no hay más ondas
			roto = true
			renacer(m, true)
			return false
		elseif t >= HUEVO then
			roto = true
			renacer(m, false)
			return false
		end
		if t >= (latidos + 1) * LATE - 0.3 and latidos < 4 then -- late, y 0.3 s después suelta la onda
			latidos += 1
			anunciar(m, "late", 0.3, { n = latidos })
			luego(m, 0.3, function()
				if not roto then
					ondas(m, { centro }, 4.5, 22, 20, D.latido, 40, if latidos >= 3 then "CELESTE" else "LUMBRE")
				end
			end)
		end
		return true
	end)
end

Plan = {
	alerta = function(m: Enemigo, ahora: number)
		local _, pos = Tacticas.buscar(m)
		if pos then
			m.mira = Tacticas.haciaJugador(m, pos)
		end
		anunciar(m, "alerta", 1.5)
		m.ocupado = ahora + 2.3
		vigilar(m)
	end,
	calma = { turno(abanico, 0.25), turno(estela, 0.25), turno(lluvia, 0.25), turno(vendaval, 0.25) },
	furia = { turno(abanico, 0.25), turno(estela, 0.25), turno(columnas, 0.25), turno(lluvia, 0.25), turno(vendaval, 0.25), turno(rueda, 0.25) },
	acercarse = 2,
	cambio = function(m: Enemigo, ahora: number)
		m.raiz:SetAttribute("Seguido", nil)
		anunciar(m, "fase", MUERE)
		m.entidad.invulnerable = ahora + MUERE
		m.ocupado = ahora + MUERE + HUEVO + ROMPE + SE_ABRE + 0.3
		irA(m, enCrater(m, m.pos, 24), 0.9) -- el huevo cae por dentro del anillo de columnas
		luego(m, MUERE - 0.5, function()
			m.raiz:SetAttribute("Fase", 3)
		end)
		luego(m, MUERE, function()
			huevo(m)
		end)
	end,
}
return Plan
