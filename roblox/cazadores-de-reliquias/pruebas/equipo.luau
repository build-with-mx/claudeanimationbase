-- Capas, cascos y hombreras que sueltan los jefes.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(3)
local e = J.estado(a)
local function piezas() local n = 0 for _ in e.partida.equipo do n += 1 end return n end
local function modelos(quien) -- lo que `quien` ve puesto en Ana
	local n = 0
	for _, x in a.Character:GetDescendants() do if x.d.lado == quien and x.ClassName == "Model" and string.find(x.Name, "Equipo") then n += 1 end end
	return n
end
for _, x in { { "espalda", "JefeGuerra" }, { "cabeza", "Hack" }, { "hack", "JefePiedra" }, { 5, 5 }, { "cabeza", nil }, { "cabeza", 0 / 0 }, { {}, {} } } do M.remoto(a, "Ponerse", x[1], x[2]) M.avanzar(0.2) end
revisar("No te pones lo que no tienes", atr(a, "Puesto_espalda") == "" and atr(a, "Puesto_cabeza") == "")

local victorias, primera = 0, nil
repeat
	victorias += 1
	M.lanzarEn("servidor", function() J.premioJefe(a, "JefeGuerra") end)
	if piezas() == 1 and not primera then primera = victorias end
until piezas() == 3 or victorias > 200
revisar("Un jefe acaba soltando sus tres piezas, sin repetir", piezas() == 3, `primera en {primera}, las tres en {victorias} victorias`)
M.lanzarEn("servidor", function() for _ = 1, 60 do J.premioJefe(a, "JefeGuerra") end end)
revisar("Con las tres, ya no hay más de ese jefe", piezas() == 3)
M.avanzar(0.6)
revisar("Se ponen solas si el lugar está libre", atr(a, "Puesto_cabeza") == "JefeGuerra" and atr(a, "Puesto_hombros") == "JefeGuerra" and atr(a, "Puesto_espalda") == "JefeGuerra")
revisar("Dan vida, energía y velocidad", hum(a).MaxHealth == 115 and atr(a, "EnergiaMax") == 110 and math.abs(hum(a).WalkSpeed - 20.8) < 0.01, `{hum(a).MaxHealth} / {atr(a, "EnergiaMax")} / {hum(a).WalkSpeed}`)
revisar("Ana y Beto las ven puestas", modelos(a) >= 3 and modelos(b) >= 3, `{modelos(a)} y {modelos(b)}`)
local gorra = a.Character.Gorra.Handle
revisar("El casco tapa la gorra", gorra.d.loc and gorra.d.loc[a] and gorra.d.loc[a].Transparency == 1)
-- desde el menú, como una persona
M.pulsar(a, "Menu") M.avanzar(0.2) M.tocarNombre(a, "Heroe") M.avanzar(0.2) M.tocarNombre(a, "Casilla_cabeza") M.avanzar(0.2)
M.remoto(a, "Ponerse", "cabeza", "") M.remoto(a, "Ponerse", "x", "") M.avanzar(0.6)
revisar("Se puede quitar", atr(a, "Puesto_cabeza") == "" and hum(a).MaxHealth == 100 and hum(a).Health <= 100 and (gorra.d.loc[a] == nil or gorra.d.loc[a].Transparency == 0))
M.lanzarEn("servidor", function() for _ = 1, 40 do J.premioJefe(a, "JefePiedra") end end) M.avanzar(0.6)
revisar("Las de otro jefe no te quitan las que llevas", atr(a, "Puesto_espalda") == "JefeGuerra" and atr(a, "Puesto_cabeza") == "JefePiedra")
M.remoto(a, "Ponerse", "espalda", "JefePiedra") M.avanzar(0.6)
revisar("Se cambian desde el menú", atr(a, "Puesto_espalda") == "JefePiedra")
local antes = hum(a).MaxHealth -- 115 de las piezas, y lo que le suma la cría del jefe que más ha vencido
hum(a).Health = 0 M.avanzar(7)
revisar("Al reaparecer las sigues llevando", vivo(a) and modelos(a) >= 3 and antes >= 115 and hum(a).MaxHealth == antes, `{modelos(a)}, vida {antes} y {hum(a).MaxHealth}`)
M.salir(b) M.avanzar(0.5) b = M.entrar("Beto") robot(b) M.avanzar(3)
revisar("Quien entra después también las ve", modelos(b) >= 3, modelos(b))
fin()
