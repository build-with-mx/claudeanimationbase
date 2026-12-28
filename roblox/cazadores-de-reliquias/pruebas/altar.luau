-- El altar: los poderes no se cambian como si nada.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j, b = M.entrar("Ana"), M.entrar("Beto")
robot(j) robot(b)
M.avanzar(3)
local e = J.estado(j)
local altar
for _, x in M.workspace.Mapa:GetChildren() do if x.Name == "AltarPoderes" and x:FindFirstChild("Vincular") then altar = x end end
revisar("Hay un altar en el refugio", altar ~= nil and Config.dentro(Config.Pueblo, altar.Position))
M.lanzarEn("servidor", function() J.darObjeto(j, "Fuego", 2, "p") J.darObjeto(j, "Hielo", 4, "p") J.darObjeto(j, "Rayo", 1, "p") end) M.avanzar(0.4)
revisar("El primer poder se une solo; los demás esperan en tu colección", atr(j, "Poder") == "Fuego|2")
local function pedir(f) M.remoto(j, "Vincular", f) M.avanzar(0.6) return atr(j, "Poder") end
e.partida.monedas = 1000
M.remoto(j, "Equipar", "Hielo") M.avanzar(0.4)
revisar("No se cambia desde la mochila", atr(j, "Poder") == "Fuego|2")
teletransportar(j, 0, -100) M.avanzar(1)
revisar("No se cambia lejos del altar", pedir("Hielo") == "Fuego|2" and e.partida.monedas == 1000)
teletransportar(j, altar.Position.X, altar.Position.Z + 10) M.avanzar(1)
e.partida.monedas = 149
revisar("Cuesta 150 monedas", pedir("Hielo") == "Fuego|2" and e.partida.monedas == 149)
for _, x in { "Sombra", "Espada", "Hack", 5, {}, 0 / 0, "" } do pedir(x) end
revisar("Datos falsos no hacen nada", atr(j, "Poder") == "Fuego|2" and e.partida.monedas == 149)
e.partida.monedas = 1000

-- como una persona: letrero del altar → sus poderes → toca el que quiere → botón Unir
local letrero = M.letrero(j, altar) M.avanzar(0.3)
M.tocarNombre(j, "Tarjeta_Hielo") M.avanzar(0.3)
local boton = M.tocarNombre(j, "Principal")
M.avanzar(0.5)
revisar("Con el letrero del altar y el botón Unir", letrero and boton ~= nil and atr(j, "Poder") == "Hielo|4" and e.partida.monedas == 850, atr(j, "Poder"))
revisar("El ritual te deja quieto un momento", hum(j).WalkSpeed == 0)
revisar("Los demás también ven el ritual", #dibujado(b) > 3, #dibujado(b))
local tarjeta = false
for _ = 1, 20 do M.avanzar(0.1) for _, x in j.PlayerGui.Cine:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, "PODER UNIDO") then tarjeta = true end end end
revisar("Sale la tarjeta con el nombre del poder", tarjeta)
revisar("Después puede moverse", hum(j).WalkSpeed > 0)
local nombres = {} for _, t in M.barra(j) do table.insert(nombres, t.Name) end
local barra = table.concat(nombres, " | ")
revisar("En la barra sólo queda el poder unido", string.find(barra, "Hielo") ~= nil and not string.find(barra, "Fuego"), barra)

-- espera
revisar("Luego el altar descansa 10 minutos", pedir("Rayo") == "Hielo|4" and e.partida.monedas == 850 and e.partida.proximoCambio > M.HORA0 + M.tiempo() + 500)
e.partida.experiencia.Hielo = Config.expHasta(8)
e.partida.proximoCambio = M.HORA0 + math.floor(M.tiempo()) -- como si ya hubieran pasado
revisar("Pasado ese tiempo se puede otra vez", pedir("Fuego") == "Fuego|2" and e.partida.monedas == 700)
M.avanzar(2)
revisar("El poder que dejas conserva su nivel", atr(j, "RelHielo") == 8)

-- el poder exclusivo se estrena gratis y sin esperar, una sola vez
e.partida.reliquias.Cosmos, e.pases.Cosmos, e.partida.monedas = 1, true, 0
M.lanzarEn("servidor", function() J.publicar(e) J.mandarInventario(e) end) M.avanzar(0.3)
M.pulsar(j, "Menu") M.avanzar(0.3) M.tocarNombre(j, "Reliquias") M.avanzar(0.3) M.tocarNombre(j, "Tarjeta_Cosmos") M.avanzar(0.3)
local gratis = M.tocar(j, "UNIR GRATIS") M.avanzar(2.5)
revisar("El poder exclusivo se estrena gratis y sin esperar", gratis ~= nil and atr(j, "Poder") == "Cosmos|1" and e.partida.monedas == 0, atr(j, "Poder"))
e.partida.proximoCambio, e.partida.monedas = 0, 1000
pedir("Fuego") M.avanzar(2)
e.partida.experiencia.Cosmos = 5 -- ya lo usó
e.partida.proximoCambio, e.partida.monedas = 0, 100
revisar("…después cuesta como los demás", pedir("Cosmos") == "Fuego|2" and e.partida.monedas == 100)

-- La ceremonia va del color de la reliquia, y en su segundo color cuando ya está despierta: así la ve también quien está cerca.
local H = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local function orbe(quien, color)
	local claro, visto = color:Lerp(M.Color3.new(1, 1, 1), 0.5), false
	for _ = 1, 24 do
		M.avanzar(0.05)
		for _, x in dibujado(quien) do
			if x:IsA("BasePart") and x.Shape == M.Enum.PartType.Ball and (math.abs(x.Color.R - claro.R) + math.abs(x.Color.G - claro.G) + math.abs(x.Color.B - claro.B)) < 0.02 then visto = true end
		end
	end
	return visto
end
for _, caso in { { "Hielo", { 0, 0, 0, 0 }, 0, "de su color de siempre" }, { "Rayo", { 2, 2, 2, 2 }, 2, "en su segundo color" } } do
	local familia, reworks, rework, como = table.unpack(caso)
	e.partida.reworks[familia], e.partida.proximoCambio, e.partida.monedas = reworks, 0, 1000
	M.avanzar(3)
	M.remoto(j, "Vincular", familia)
	local salio = orbe(b, (H.colores(familia, rework)))
	revisar(`{familia}: la ceremonia va {como}`, salio and string.find(atr(j, "Poder"), familia) ~= nil, atr(j, "Poder"))
end
fin()
