-- Un robot juega desde cero: primer cofre, misiones, enemigos y cofres. Sólo usa los botones.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Robo")
local r = robot(j)
M.avanzar(3)
local e = J.estado(j)
local muertes = 0
M.lanzarEn("servidor", function() -- todas: también si cae en el camino, no sólo peleando
	local function cuenta(c)
		c:WaitForChild("Humanoid").Died:Once(function() muertes += 1 end)
	end
	j.CharacterAdded:Connect(cuenta)
	if j.Character then cuenta(j.Character) end
end)
local function mision() return Config.Misiones[e.partida.mision].id end
local function lista() return atr(j, "MisionLista") == true end
local function nivelDe(f) return atr(j, "Rel" .. f) end
local function ir(x, z, cerca, limite)
	r.destino, r.cerca = v3(x, 3, z), cerca or 4
	return M.avanzar(limite or 60, function() return vivo(j) and plano(raiz(j).Position - r.destino).Magnitude <= r.cerca + 1 end)
end
local turno = 0
local function pelear(filtro, segundos, hasta)
	local limite = M.tiempo() + segundos
	while M.tiempo() < limite and not hasta() and #M.errores == 0 do
		if vivo(j) then
			local pos = raiz(j).Position
			local x, d = enemigoCerca(pos, filtro)
			local bajo = hum(j).Health < hum(j).MaxHealth * 0.35
			if x and not bajo then
				local ancho = Config.Enemigos[x.Name].radio
				local lejos = if atr(j, "Modo") == "poder" then 26 else 6 + ancho
				r.destino, r.cerca = x.Position, lejos
				if d < lejos + 4 then
					mirar(j, x.Position)
					turno += 1
					atacar(j, if turno % 7 == 0 then 2 elseif turno % 11 == 0 then 4 elseif turno % 5 == 0 then 3 else 1)
					if turno % 40 == 0 then M.pulsar(j, "Cambiar") end
				end
			else
				r.destino, r.cerca = v3(0, 3, -20), 3 -- a curarse
				M.avanzar(1.5)
			end
		end
		M.avanzar(0.12)
	end
	return hasta()
end

local function conEl() -- camina hasta el viejo cazador, cobra y oye la que sigue
	if not ir(-6, 27, 3, 120) then teletransportar(j, -6, 27) M.avanzar(1) end
	return conElCazador(j)
end
local dijo = conEl()
revisar("El viejo cazador lo recibe y le da su primera misión", mision() == "cofre" and #dijo >= 2, `{#dijo} renglones; {mision()}`)
ir(0, 12, 3)
abrirCofre(j, "elegido") M.avanzar(0.5)
revisar("El primer cofre da un poder y avanza la misión", atr(j, "Poder") ~= "" and mision() == "cambiar", `{atr(j, "Poder")} a los {math.floor(M.tiempo())} s`)
abrirCofre(j, "elegido") M.avanzar(0.5)
revisar("El Cofre del Elegido regala 3 pociones", e.partida.consumibles.PocionVida == 3)
M.pulsar(j, "Cambiar") M.avanzar(0.4) atacar(j, 1) M.avanzar(0.5)
revisar("Saca el poder y lo usa con el mismo golpe", atr(j, "Modo") == "poder" and mision() == "cazar", `{atr(j, "Modo")} {mision()}`)
M.pulsar(j, "Cambiar") M.avanzar(0.4)
revisar("F vuelve al arma", atr(j, "Modo") == "arma")
ir(0, -95, 5)
local normal = function(x) return string.sub(x.Name, 1, 4) ~= "Jefe" and x.Position.Z < 0 end
revisar("Vence a 3 enemigos", pelear(normal, 240, function() return mision() ~= "cazar" or lista() end), `{math.floor(M.tiempo())} s, {muertes} muertes, nivel {e.partida.nivel}`)
revisar("Sube de nivel y puede repartir puntos", e.partida.puntos > 0, e.partida.puntos)
local function repartir()
	local i = 0
	while e.partida.puntos > 0 and i < 200 do
		i += 1
		M.remoto(j, "SubirAtributo", ({ "Vida", "Arma", "Poder", "Velocidad", "Energia" })[i % 5 + 1])
		M.avanzar(0.1)
	end
end
conEl()
revisar("Vuelve por su premio y le toca repartir su punto", mision() == "punto", mision())
repartir()
revisar("Misión de atributos", mision() == "usar" or mision() == "cofres", mision())
local function niveles() return `espada nivel {nivelDe("Espada")}, poder nivel {nivelDe(e.partida.poder)}` end
revisar("Pega con su poder las veces que le piden", pelear(normal, 240, function() return mision() ~= "usar" end), `{math.floor(M.tiempo())} s, {niveles()}`)
-- El de adentro de la ceiba y el del claro; los otros dos, por si peleando pasó junto a uno: se abren solos y tardan en volverse a llenar.
local abiertos, vacios = {}, {}
for _, c in { { "comun1", -70, -118 }, { "comun2", 85, -157 }, { "comun3", -144, -186 }, { "comun4", 130, -242 } } do
	if #abiertos == 2 then break end
	if (atr(j, "Cofre_" .. c[1]) or 0) > M.HORA0 + M.tiempo() then
		table.insert(vacios, c[1])
		continue
	end
	local llego = ir(c[2], c[3], 5, 90)
	if not llego then teletransportar(j, c[2], c[3]) M.avanzar(2.5) end
	r.destino = nil -- si no, se vuelve a alejar antes de que se abra
	abrirCofre(j, c[1]) M.avanzar(0.5)
	table.insert(abiertos, c[1])
end
revisar("Abre 2 cofres", mision() == "subir" or mision() == "jefe", `{mision()}; abrió {table.concat(abiertos, ", ")}; vacíos {table.concat(vacios, ", ")}`)
local antes = e.partida.monedas
abrirCofre(j, abiertos[#abiertos]) M.avanzar(0.3)
revisar("El cofre no se abre dos veces seguidas", e.partida.monedas == antes)
revisar("Usándolos, uno llega a nivel 4", pelear(normal, 600, function() return mision() ~= "subir" or lista() end), `{math.floor(M.tiempo() / 60)} min, {niveles()}`)
local traia = e.partida.consumibles.PocionVida or 0
conEl()
revisar("Vuelve otra vez: le da 3 pociones y lo manda con el primer jefe", mision() == "jefe" and (e.partida.consumibles.PocionVida or 0) == math.min(20, traia + 3), `{mision()}, {traia} → {e.partida.consumibles.PocionVida}`)
pelear(normal, 1500, function() if e.partida.puntos > 0 then repartir() end return e.partida.nivel >= 7 end)
revisar("Llega a nivel 7", e.partida.nivel >= 7, `{math.floor(M.tiempo() / 60)} min, {muertes} muertes, {e.partida.monedas} monedas, {niveles()}`)
-- El testigo de la beta: una línea por misión y otra por caída, sin el nombre de nadie
local nuevas, premios, repetida, cayo, vistas = 0, 0, false, 0, {}
for _, x in M.avisos do
	if string.find(x, "[Testigo] misión nueva", 1, true) then
		local cual = string.match(x, "«.*»")
		if string.find(cual, "Regresa con", 1, true) then -- ya la hizo y le falta cobrarla
			premios += 1
		else
			nuevas += 1
			repetida = repetida or vistas[cual] ~= nil
			vistas[cual] = true
		end
	elseif string.find(x, "[Testigo] cayó", 1, true) then cayo += 1 end
	if string.find(x, "Robo", 1, true) then repetida = true end
end
revisar("El registro dice por dónde va: una línea por misión y una por caída", nuevas == e.partida.mision and premios == 2 and not repetida and cayo == muertes, `{nuevas} de {e.partida.mision} misiones, {premios} premios, {cayo} de {muertes} caídas`)
fin()
