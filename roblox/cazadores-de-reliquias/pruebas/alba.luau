-- Alba, la Espada Viviente: su torre, la pelea contra dos robots de nivel 9, cómo se entrega a quien la vence por primera vez y
-- la revancha. Con su modelo puesto. (Despertarla y volver por ella: escondidas.)
M.ponerModelos({ JefeAlba = piezasDe("JefeAlba"), Armas = piezasDe("Armas") })
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, Combate = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local base, mapa, info = BASES.JefeAlba, M.workspace.Mapa, Config.Enemigos.JefeAlba
local ana, beto = M.entrar("Ana"), M.entrar("Beto")
for _, j in { ana, beto } do robot(j) end
M.avanzar(3)
for i, j in { ana, beto } do preparar(j, 9, if i == 1 then { "Martillo|2", "Rayo|2" } else { "Lanza|2", "Hielo|2" }, 10, 0) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeAlba") end
local function camara(j) return j.d.camara.CameraType.Name end

-- ===== Su torre =====
local filtro = { FilterDescendantsInstances = { mapa } }
local malos, alto = 0, 0
for x = -54, 54, 6 do
	for z = -54, 54, 6 do
		if x * x + z * z > 8 * 8 then -- en medio está el pedestal
			local t = M.workspace:Raycast(base * v3(x, 30, z), v3(0, -40, 0), filtro)
			if t and t.Instance.Name == "EspadaVencida" then continue end -- las espadas grandes sí estorban, a propósito: tapan
			if not t or t.Position.Y > 0.42 or t.Position.Y < -0.3 then malos += 1 end
			if t then alto = math.max(alto, t.Position.Y) end
		end
	end
end
revisar("El piso de su torre está libre y parejo", malos == 0, `{malos} puntos tapados, lo más alto {math.floor(alto * 100) / 100}`)
local huecos = 0
for g = 0, 355, 5 do
	local d, tapado = v3(math.sin(math.rad(g)), 0, math.cos(math.rad(g))), true
	for _, y in { 2, 9.5, 25, 50 } do tapado = tapado and M.workspace:Raycast(base * v3(0, y, 0), base:VectorToWorldSpace(d) * 128, filtro) ~= nil end
	if not tapado then huecos += 1 end
end
revisar("No hay por dónde caerse", huecos == 0, `{huecos} direcciones abiertas`)

-- ===== Te acepta ===== : la primera vez se entrega siempre, de uno en uno, sobre su pedestal
local Enemigos, Tacticas = M.modulo("ServerScriptService/Juego/Enemigos"), M.modulo("ServerScriptService/Juego/Tacticas")
local function deAlba()
	for _, x in Enemigos.lista() do if x.tipo == "JefeAlba" then return x end end
	return nil
end
local function tumbar(...) -- a puros golpes, sin pelea: aquí importa lo que pasa después
	local m = deAlba()
	m.entidad.aturdido = 1e9
	for i, j in { ... } do teletransportar(j, base.X + i * 10 - 15, base.Z + 20) end
	M.avanzar(1)
	local quienes = { ... }
	M.lanzarEn("servidor", function()
		for _ = 1, 40 do
			for _, j in quienes do if m.vivo then Combate.golpear(J.estado(j).entidad, m.entidad, 300, { familia = "Lanza", rareza = 1, fuerza = 1 }) end end
		end
	end)
	M.avanzar(0.4)
end
tumbar(ana, beto)
revisar("Mientras cae su cuerpo sigue en pantalla", jefe() == nil or cuerpoDe(ana, "JefeAlba") ~= nil)
local esencias = 0
for _, j in { ana, beto } do
	local p = J.estado(j).partida
	esencias += p.esencias
	revisar(`{j.Name}: la primera vez se entrega siempre`, (p.reliquias.Alba or 0) >= Config.Escondidas.Alba.rareza and p.vencidos.JefeAlba == 1, `rareza {p.reliquias.Alba}, {p.esencias} esencias`)
end
revisar("El mejor de la ronda recibe una esencia más", esencias == 2 * info.jefe.esencias + 1, esencias)
local pantallas, juntos, listos = { [ana] = 0, [beto] = 0 }, 0, 0
local clavada, tirado = nil, nil -- su final: a los 4.4 s ya está chica sobre el pedestal; a los 5.2 s su cuerpo ya se quitó
for paso = 1, 125 do
	M.avanzar(0.2)
	if paso == 20 then
		local c = cuerpoDe(ana, "JefeAlba")
		local hoja = c and c:FindFirstChild("Espada", true)
		clavada = hoja ~= nil and plano(hoja.Position - base.Position).Magnitude < 2 and hoja.Position.Y < 12
	elseif paso == 24 then
		tirado = cuerpoDe(ana, "JefeAlba") ~= nil
	end
	local a, b = camara(ana) == "Scriptable", camara(beto) == "Scriptable"
	if a then pantallas[ana] += 0.2 end
	if b then pantallas[beto] += 0.2 end
	if a and b then juntos += 1 end
end
revisar("Su final termina clavada y chica sobre el pedestal, y se quita antes de que empiece la entrega", clavada == true and tirado == false, `clavada {clavada}, sigue su cuerpo {tirado}`)
revisar("Cada quien ve la suya: primero uno y luego el otro", pantallas[ana] > 5 and pantallas[beto] > 5 and juntos == 0, `{math.floor(pantallas[ana])} s y {math.floor(pantallas[beto])} s, {juntos} ratos encimados`)
for _, j in { ana, beto } do
	local t = j.Character:FindFirstChildOfClass("Tool")
	if camara(j) == "Custom" and hum(j).WalkSpeed > 0 and j.PlayerGui.Reliquias.Enabled and string.find(atr(j, "Arma"), "^Alba") and t and string.find(t.Name, "Alba") then listos += 1 end
end
revisar("Al terminar los dos la llevan en la mano y pueden moverse", listos == 2, listos)
M.avanzar(4)
revisar("No queda nada suyo tirado", cuerpoDe(ana, "JefeAlba") == nil and #dibujado(ana) == 0, #dibujado(ana))

-- ===== La revancha ===== : regresa sola, y ahora sí a pelear
local piedra
for _, x in mapa:GetChildren() do if x:GetAttribute("Escondida") == "Alba" then piedra = x end end
teletransportar(ana, piedra.Position.X, piedra.Position.Z + 9) M.avanzar(1.5)
local letra
M.lanzarEn(ana, function() letra = piedra:FindFirstChildOfClass("ProximityPrompt").ActionText end)
revisar("Su piedra ofrece retarla otra vez", letra == "Retarla otra vez", letra)
revisar("Pedirlo antes de tiempo no la adelanta", M.letrero(ana, piedra) and (function() M.avanzar(1.5) return Config.dentro(Config.Pedestal, raiz(ana).Position) and jefe() == nil end)())
for _, j in { ana, beto } do teletransportar(j, 0, 30) end
M.avanzar(info.reaparece)
revisar("Regresa sola", jefe() ~= nil)
revisar("Espera viendo hacia donde se llega", jefe() ~= nil and jefe().CFrame.LookVector:Dot(info.jefe.mira) > 0.99)
for _, j in { ana, beto } do preparar(j, 9, if j == ana then { "Martillo|2", "Rayo|2" } else { "Lanza|2", "Hielo|2" }, 10, 0) end
local gestos, efecto = {}, Combate.efecto
Combate.efecto = function(tipo, pos, d)
	if tipo == "gesto" and d and d.gesto then gestos[d.gesto] = (gestos[d.gesto] or 0) + 1 end
	return efecto(tipo, pos, d)
end
local antes = J.estado(ana).partida.reliquias.Alba
local cayo, segundos, muertes = peleaDeJefe("JefeAlba", { ana, beto }, 300)
revisar("Cae ante 2 jugadores", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
local cuantos, lista = 0, {}
for g, n in gestos do cuantos += 1 table.insert(lista, `{g} {n}`) end
revisar("Usó varios ataques distintos", cuantos >= 3, table.concat(lista, ", "))
revisar("Avisó al despertar, usó sus cuatro ataques y cerró el ojo", (gestos.alerta or 0) >= 1 and (gestos.picada or 0) >= 1 and (gestos.trompo or 0) >= 1 and (gestos.lluvia or 0) >= 1 and (gestos.ola or 0) >= 1 and (gestos.ojo or 0) >= 1, table.concat(lista, ", "))
revisar("A media vida se transformó (una vez) y sacó lo del caballero", gestos.fase == 1 and (gestos.juicio or 0) + (gestos.alas or 0) >= 1, `fase {gestos.fase}, juicio {gestos.juicio}, alas {gestos.alas}`)
for _, j in { ana, beto } do robots[j].destino = nil end
local otra = 0
for _ = 1, 60 do M.avanzar(0.2) if camara(ana) == "Scriptable" or camara(beto) == "Scriptable" then otra += 1 end end
revisar("La segunda vez ya no se repite la escena", otra == 0 and J.estado(ana).partida.reliquias.Alba >= antes, otra)
M.salir(beto)
M.avanzar(info.reaparece)
cayo, segundos, muertes = peleaDeJefe("JefeAlba", { ana }, 300)
revisar("También se puede vencer solo", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
robots[ana].destino = nil

-- ===== El ojo cerrado =====
M.avanzar(info.reaparece)
local m = deAlba()
m.entidad.aturdido = 1e9 -- quieta: aquí sólo se le pega
teletransportar(ana, base.X, base.Z + 24) M.avanzar(1.5)
local function pegarle(n)
	local e = J.estado(ana).entidad
	e.invulnerable = 0
	local v = jefe():GetAttribute("Vida")
	M.lanzarEn("servidor", function() for _ = 1, n do Combate.golpear(e, m.entidad, 40, { familia = "Lanza", rareza = 1, fuerza = 1 }) end end)
	M.avanzar(0.3)
	return v - jefe():GetAttribute("Vida")
end
local normal, veces = pegarle(1), 0
M.lanzarEn("servidor", function() Tacticas.cerrar(m, 2.5, function() veces += 1 end) end)
M.avanzar(0.4) -- la barra del jefe se refresca cuatro veces por segundo
local aviso = false
for _, x in ana.PlayerGui.Reliquias:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, "ojo cerrado") then aviso = true end end
local cerrado = pegarle(3)
revisar("Con el ojo cerrado no le entra nada, y contesta una sola vez", normal > 0 and cerrado == 0 and veces == 1, `{normal} → {cerrado}, contestó {veces}`)
revisar("La pantalla lo avisa", aviso)
M.avanzar(2.6)
revisar("Al abrirlo vuelve a doler", pegarle(1) > 0)
local quejas = 0
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then quejas += 1 end end
revisar("Su guion no dejó quejas en la consola", quejas == 0, quejas)
fin()
