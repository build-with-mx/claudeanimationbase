-- Los finales son distintos pero igual de fuertes. Primero la cuenta: cinco minutos seguidos contra un jefe con cada una de las reliquias, con el
-- don de su tipo y sin él, usando siempre lo más fuerte que tenga listo. Lo que cura cuenta como fuerza: quien pierde menos vida aguanta
-- más tiempo pegando. Luego, golpeando de verdad, que cada don haga lo que dice.
local PIERDE = 0.1 -- vidas por segundo que le quita un jefe a alguien de su nivel (sale de medir_jefes.py)
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Hab, Botin = M.modulo("ReplicatedStorage/Compartido/Habilidades"), M.modulo("ReplicatedStorage/Compartido/Botin")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local FINAL = Botin.FINAL
local NADA = {}
for k in Botin.Tipos[4].numeros do NADA[k] = 0 end

-- ===== La cuenta =====
local PASO, DURA, SUBE = 1 / 30, 300, Config.Jugador.EnergiaPorSegundo
local function pelea(familia, suyo)
	local suya, f = Botin.de(familia, FINAL), Hab.Familias[familia]
	local antes = suya.don
	suya.don = suyo
	local gasta, vuelve, pega, listo = {}, {}, {}, { 0, 0, 0, 0 }
	for i = 1, 4 do
		local h = Botin.con(familia, if i == 1 and f.cerca then f.cerca else f.habilidades[i], FINAL, 2)
		gasta[i], vuelve[i], pega[i] = h.energia, h.espera * suya.espera, h.dano * (h.golpes or 1)
	end
	suya.don = antes
	local dano, energia, libre = 0, 100, 0
	for paso = 0, DURA / PASO do
		local t = paso * PASO
		energia = math.min(100, energia + SUBE * PASO)
		for i = 4, 1, -1 do
			if t >= listo[i] and energia >= gasta[i] and (i == 1 or t >= libre) then
				if i > 1 then libre = t + 0.5 end -- las habilidades, de una en una
				energia -= gasta[i]
				listo[i] = math.max(listo[i], t - PASO) + vuelve[i]
				dano += pega[i]
			end
		end
	end
	local cura = if suyo.cura > 0 then Config.Reliquia.TopeCura else 0
	return dano * (1 + suyo.jefes) * (1 + suyo.quema) / (1 - cura / PIERDE)
end
local fallas, menor, mayor, como = {}, 9, 0, {}
for familia, f in Hab.Familias do
	local gana = pelea(familia, Botin.Tipos[f.tope].numeros) / pelea(familia, NADA)
	menor, mayor = math.min(menor, gana), math.max(mayor, gana)
	table.insert(como, string.format("%s %+.0f%%", f.corto, (gana - 1) * 100))
	if gana < 1.09 or gana > 1.2 then table.insert(fallas, familia) end
end
table.sort(como)
revisar("El don de todas vale parecido: ninguna termina mejor que otra", #fallas == 0 and mayor / menor < 1.09, table.concat(como, " · "))

-- ===== Golpeando de verdad: la misma persona cambia de reliquia =====
for _, x in Config.Enemigos do x.alerta = 0 end -- que nadie se meta
Config.Jugador.EnergiaPorSegundo = 0 -- para ver cuánta gasta cada ataque; cada golpe empieza con la barra llena
local X, Z = -20, 180
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(4)
local ea, eb = J.estado(a), J.estado(b)
eb.entidad.pesado = true -- como un jefe
local suma, curado = 0, 0
local quitar, curar = eb.entidad.quitarVida, ea.entidad.curar
eb.entidad.quitarVida = function(n, de, ...)
	if de == ea.entidad then suma += n end
	return quitar(n, de, ...)
end
ea.entidad.curar = function(n) curado += n return curar(n) end
-- Un golpe con el ataque `i`, con el don de su tipo o sin él: lo que pega al instante, lo que suma al terminar de arder, lo que se cura y lo que gasta.
local function golpe(familia, i, don)
	Botin.de(familia, FINAL).don = don
	M.lanzarEn(a, function() M.modulo("ReplicatedStorage/Compartido/Botin").de(familia, FINAL).don = don end)
	eb.entidad.invulnerable, ea.entidad.invulnerable = 0, 1e9
	teletransportar(b, X, Z)
	teletransportar(a, X + 6, Z)
	hum(b).MaxHealth = 1e6
	hum(b).Health = 5e5
	M.avanzar(0.3)
	mirar(a, raiz(b).Position)
	hum(a).Health = hum(a).MaxHealth * 0.3
	ea.energia, suma, curado = 100, 0, 0
	atacar(a, i)
	M.avanzar(1 / 30) -- lo que tarda en llegarle al servidor
	local r = { gasto = 100 - ea.energia }
	M.avanzar(1)
	r.golpe = suma
	M.avanzar(3.4)
	r.total, r.cura = suma, curado / hum(a).MaxHealth
	return r
end
local sin, con = {}, {}
for _, familia in { "Espada", "Martillo", "Dragon", "Alba", "Guadana" } do
	local tope = Hab.Familias[familia].tope
	darReliquia(a, familia, FINAL, 50, 2)
	M.avanzar(0.5)
	sin[tope] = golpe(familia, 1, NADA)
	con[tope] = golpe(familia, 1, Botin.Tipos[tope].numeros)
end
local function veces(tope, campo) return con[tope][campo] / math.max(sin[tope][campo], 1e-6) end
local function es(x, y) return math.abs(x - y) < 0.02 end
local mal = {}
for tope, r in sin do if r.golpe <= 0 or con[tope].golpe <= 0 then table.insert(mal, tope) end end
revisar("Todos pegaron", #mal == 0, table.concat(mal, " "))
revisar("Mítico: a los jefes les pega más", es(veces(5, "golpe"), 1 + Botin.Tipos[5].numeros.jefes), string.format("x%.2f", veces(5, "golpe")))
revisar("Divino: se cura, y sin pasarse", con[7].cura > 0.002 and con[7].cura <= Config.Reliquia.TopeCura * 5 and sin[7].cura == 0 and es(veces(7, "total"), 1), string.format("%.2f%% de su vida", con[7].cura * 100))
revisar("Infernal: lo que golpeó sigue ardiendo", math.abs(veces(8, "total") - 1 - Botin.Tipos[8].numeros.quema) < 0.03 and con[8].total > con[8].golpe, string.format("x%.2f al terminar de arder", veces(8, "total")))
revisar("Los otros dos no cambian el golpe", es(veces(4, "total"), 1) and es(veces(6, "total"), 1), string.format("x%.2f x%.2f", veces(4, "total"), veces(6, "total")))
darReliquia(a, "Dragon", FINAL, 50, 2)
M.avanzar(0.5)
sin[6], con[6] = golpe("Dragon", 2, NADA), nil
M.avanzar(6)
con[6] = golpe("Dragon", 2, Botin.Tipos[6].numeros)
revisar("Secreto: sus habilidades gastan menos energía", sin[6].gasto > 5 and es(veces(6, "gasto"), 1 - Botin.Tipos[6].numeros.energia), string.format("x%.2f (de %.0f a %.0f)", veces(6, "gasto"), sin[6].gasto, con[6].gasto))
local h = Hab.Familias.Espada.habilidades[3]
Botin.de("Espada", FINAL).don = Botin.Tipos[4].numeros
local suyo, comun = Botin.con("Espada", h, FINAL, 2), Hab.con(h, 2)
revisar("Legendario: todo vuelve antes y llega más lejos", suyo.espera < comun.espera * 0.9 and suyo.alcance > comun.alcance * 1.1, string.format("%.1f s en vez de %.1f, %.0f de alcance en vez de %.0f", suyo.espera, comun.espera, suyo.alcance, comun.alcance))
revisar("Sin errores", #M.errores == 0, table.concat(M.errores, " | "))
fin()
