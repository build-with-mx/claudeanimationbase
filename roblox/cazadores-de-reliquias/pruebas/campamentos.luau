-- Qué tan duro es cada campamento para alguien de su nivel. Un robot solo, con sus puntos repartidos y una reliquia de su edad, caza ahí
-- jugando como una persona en su celular: a cierto ritmo, fallando algunos golpes y esquivando sólo una parte de los que ve venir.
-- Aquí van unos cuantos, para que la misión nunca mande a cazar a donde tumban a cada rato. Para medirlos todos:
--   simular.py roblox/<juego> campamentos --todo --dato casos=Momia-8+Momia-10 --dato modo=novato --dato seg=120
-- modo=normal (esquiva la mitad y usa sus ataques) o novato (casi puro golpe básico, falla uno de cada tres y casi no esquiva).
-- MINUTOS: 9
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local MIDE = M.datos.casos ~= nil
local novato, seg = M.datos.modo == "novato", tonumber(M.datos.seg) or 45
local RITMO = tonumber(M.datos.ritmo) or (if novato then 1.1 else 0.7) -- segundos entre un golpe y otro
local FALLA = tonumber(M.datos.falla) or (if novato then 0.35 else 0.2) -- de cada golpe
local ESQUIVA = tonumber(M.datos.esquiva) or (if novato then 0.15 else 0.5) -- de los golpes que ve venir

local s = (tonumber(M.datos.semilla) or 1) * 7919 % 53125
local function azar() -- siempre el mismo para la misma semilla
	s = (s * 171 + 11213) % 53125
	return s / 53125
end

local function caza(tipo, nivel)
	local j = M.entrar("Ana" .. tipo .. nivel)
	local r = robot(j)
	M.avanzar(3)
	local rareza = tonumber(M.datos.rareza) or (if nivel < 5 then 1 elseif nivel < 14 then 2 elseif nivel < 22 then 3 elseif nivel < 32 then 4 else 5)
	local e = preparar(j, nivel, { "Espada|" .. rareza, "Hielo|" .. rareza }, nivel + 2, if nivel >= 8 then 1 else 0)
	e.partida.mision, e.partida.avance = mision("fin"), 0
	e.partida.consumibles.PocionVida = 0
	M.lanzarEn("servidor", function() J.publicar(e) end)
	local campo = nil
	for _, c in Config.Campamentos do if c.tipo == tipo and not campo then campo = M.v3(c.x, 0, c.z) end end
	local x = { exp = 0, vence = 0, cae = 0, vivo = 0, quien = {} }
	local dar, quita = J.darExp, e.entidad.quitarVida
	J.darExp = function(quien, n, ...) -- se cuenta, pero no sube de nivel a media medida
		if quien ~= j then return dar(quien, n, ...) end
		x.exp += n
		x.vence += 1
		return
	end
	e.entidad.quitarVida = function(n, de, ...)
		local t = "otro"
		for _, m in Enemigos.lista() do if m.entidad == de then t = m.tipo end end
		x.quien[t] = (x.quien[t] or 0) + 1
		return quita(n, de, ...)
	end
	local function llega() teletransportar(j, campo.X + 26, campo.Z + 6) M.avanzar(0.4) end
	llega()
	local ini, puesto, golpe, pega, brinca, vio = M.tiempo(), M.tiempo(), 0, 0, 0, {}
	while M.tiempo() - ini < seg and #M.errores == 0 do
		if not vivo(j) then
			x.cae += 1
			x.primera = x.primera or M.tiempo() - ini
			x.vivo += M.tiempo() - puesto
			M.avanzar(8, function() return vivo(j) end) M.avanzar(0.4)
			llega()
			puesto = M.tiempo()
		end
		local pos = raiz(j) and raiz(j).Position
		if pos and vivo(j) then
			local b, d, viene = nil, 80, nil
			for _, m in Enemigos.lista() do
				local lejos = plano(m.pos - pos).Magnitude
				if m.vivo and m.tipo == tipo and lejos < d and plano(m.casa - campo).Magnitude < 30 then b, d = m, lejos end
				if m.vivo and not m.info.jefe and not m.info.orbes and lejos < 11 and m.ocupado > M.tiempo() then viene = m end
			end
			r.destino, r.cerca = if b then b.pos else campo, if b then 7 else 5
			if viene and vio[viene] ~= viene.golpes then
				vio[viene] = viene.golpes
				if azar() < ESQUIVA then brinca = M.tiempo() + 0.2 + azar() * 0.2 end
			end
			if brinca > 0 and M.tiempo() >= brinca then
				brinca = 0
				local fuera = if b then plano(pos - b.pos) else M.v3(1, 0, 0)
				hum(j).MoveDirection = (if fuera.Magnitude > 0.1 then fuera else M.v3(1, 0, 0)).Unit
				M.pulsar(j, "Esquivar")
			elseif b and d < 10 and M.tiempo() >= pega then
				pega = M.tiempo() + RITMO * (0.7 + azar() * 0.6)
				local hacia = b.pos - pos
				mirar(j, if azar() < FALLA then pos + M.v3(-hacia.Z, 0, hacia.X) else b.pos)
				golpe += 1
				atacar(j, if novato then 1 elseif golpe % 5 == 2 then 2 elseif golpe % 11 == 6 then 3 else 1, "arma")
			end
		end
		M.avanzar(0.12)
	end
	x.vivo += if vivo(j) then M.tiempo() - puesto else 0
	x.vida = if hum(j) then hum(j).MaxHealth else 0
	J.darExp = dar
	M.salir(j)
	M.avanzar(2)
	local quien = {}
	for t, n in x.quien do table.insert(quien, `{t} {n}`) end
	x.dice = string.format("%s, nivel %d: cae %.1f por minuto (la primera a los %s s), vence %.1f, sube de nivel en %.1f min; vida %d; golpes: %s", tipo, nivel,
		x.cae / seg * 60, if x.primera then tostring(math.floor(x.primera)) else "-", x.vence / seg * 60, Config.expParaSubir(nivel) / math.max(x.exp / seg * 60, 0.1), x.vida, table.concat(quien, ", "))
	return x
end

for _, caso in string.split(M.datos.casos or "Centinela-3+Momia-8+Esqueleto-15", "+") do
	local partes = string.split(caso, "-")
	local x = caza(partes[1], tonumber(partes[2]))
	if MIDE then print("CASO " .. x.dice) else revisar(`En el campamento de su nivel no lo tumban a cada rato ({partes[1]})`, x.cae <= 1 and x.vence >= 3, x.dice) end
end

-- Los de junto no se meten a la pelea de quien no les ha pegado: la correa no llega al campamento vecino.
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
if not MIDE then
	local a = M.entrar("Beto")
	robot(a) M.avanzar(3)
	J.estado(a).entidad.invulnerable = 1e9
	local seMeten = {}
	for _, c in Config.Campamentos do
		for _, d in { { 8, 0 }, { -8, 0 }, { 0, 8 }, { 0, -8 } } do
			teletransportar(a, c.x + d[1], c.z + d[2]) M.avanzar(0.1)
			for _, m in Enemigos.lista() do
				local suyo = c.con and m.tipo == c.con.tipo and plano(m.casa - v3(c.x, 0, c.z)).Magnitude < 20 -- la manada del alfa es del mismo campamento
				if not m.info.jefe and m.tipo ~= c.tipo and not suyo and Tacticas.valido(m, a) then table.insert(seMeten, `{m.tipo} al de {c.tipo} ({math.floor(plano(m.casa - raiz(a).Position).Magnitude)})`) end
			end
		end
	end
	revisar("Los del campamento de junto no se meten a tu pelea", #seMeten == 0, table.concat(seMeten, ", "))
	local suyo = nil
	for _, m in Enemigos.lista() do if m.tipo == "Espiritu" and m.vivo then suyo = m end end
	teletransportar(a, suyo.casa.X, suyo.casa.Z + 90) M.avanzar(0.2)
	local antes = Tacticas.valido(suyo, a) ~= nil
	suyo.entidad.usos[a] = { Hielo = 1 }
	revisar("…pero si les pegaste, te siguen mucho más lejos", not antes and Tacticas.valido(suyo, a) ~= nil)
end
fin()
