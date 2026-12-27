-- Se publicó una versión nueva: los servidores que se quedaron en la anterior avisan a todos cuánto falta y al cerrar guardan lo de cada quien.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local ana, beto = M.entrar("Ana", 41), M.entrar("Beto", 42)
robot(ana)
robot(beto)
M.avanzar(5)
local oidos = {} -- lo que se le va avisando a cada quien
local function oye(j)
	oidos[j] = {}
	M.lanzarEn(j, function()
		M.modulo("ReplicatedStorage/Compartido/Remotos").Aviso.OnClientEvent:Connect(function(t)
			if string.find(t, "actualiza") or string.find(t, "reinicia") then table.insert(oidos[j], { t = t, a = M.tiempo() }) end
		end)
	end)
end
oye(ana)
oye(beto)
M.avanzar(20)
revisar("Mientras no hay versión nueva no se dice nada", #oidos[ana] == 0)

local desde = M.tiempo()
M.avisarReinicio(300)
M.avanzar(1)
revisar("Al publicarse una versión nueva, todos se enteran de cuánto falta", #oidos[ana] == 1 and #oidos[beto] == 1 and string.find(oidos[ana][1].t, "El juego se actualiza en 5 minutos", 1, true) ~= nil, oidos[ana][1] and oidos[ana][1].t)
revisar("…y de que su progreso no se pierde", string.find(oidos[ana][1].t, "tu progreso se guarda", 1, true) ~= nil)
local visto = false
M.avanzar(6, function()
	for _, x in ana.PlayerGui:GetDescendants() do
		if x:IsA("TextLabel") and string.find(x.Text, "El juego se actualiza en 5 minutos", 1, true) then visto = true end
	end
	return visto
end)
revisar("Sale en su pantalla, arriba, como los demás anuncios", visto)
M.avanzar(100)
revisar("No insiste a cada rato", #oidos[ana] == 1, #oidos[ana])
-- quien entra a medio aviso (siguió a un amigo) también se entera
local caro = M.entrar("Caro", 43)
oye(caro)
M.avanzar(6)
revisar("Quien entra después también se entera", #oidos[caro] == 1 and string.find(oidos[caro][1].t, "en 3 minutos", 1, true) ~= nil, oidos[caro][1] and oidos[caro][1].t)
M.avanzar(desde + 302 - M.tiempo())
local como = {}
for _, x in oidos[ana] do table.insert(como, string.format("faltando %d s: %s", desde + 300 - x.a + 0.5, x.t)) end
revisar("Avisa otra vez al faltar un minuto y al faltar unos segundos", #oidos[ana] == 3 and string.find(oidos[ana][2].t, "en 1 minuto", 1, true) ~= nil and string.find(oidos[ana][3].t, "en unos segundos", 1, true) ~= nil, table.concat(como, " | "))
J.estado(ana).partida.monedas, J.estado(beto).partida.monedas, J.estado(caro).partida.monedas = 501, 502, 503
revisar("El servidor cierra bien", M.cerrar())
local g = M.almacen.Reliquias_v1
revisar("…y a cada quien le queda guardado lo suyo, listo para abrirse en el nuevo", g.User_41.datos.monedas == 501 and g.User_42.datos.monedas == 502 and g.User_43.datos.monedas == 503 and g.User_41.candado == nil and g.User_42.candado == nil and g.User_43.candado == nil)

-- cuando el que reinicia es Roblox, no se promete una actualización
table.clear(oidos[ana])
M.avisarReinicio(600, M.Enum.CloseReason.RobloxMaintenance)
M.avanzar(1)
revisar("Si es mantenimiento de Roblox, lo dice así", #oidos[ana] == 1 and string.find(oidos[ana][1].t, "Este servidor se reinicia en 10 minutos", 1, true) ~= nil, oidos[ana][1] and oidos[ana][1].t)
-- la versión, a la vista de quien reporte un error
M.pulsar(ana, "Menu") M.avanzar(1)
M.tocarNombre(ana, "Ajustes") M.avanzar(1)
local v = nil
for _, x in ana.PlayerGui:GetDescendants() do if x.Name == "Version" and x:IsA("TextLabel") then v = x end end
revisar("En Ajustes se ve qué versión es", v ~= nil and string.find(v.Text, tostring(M.juego.PlaceVersion), 1, true) ~= nil, v and v.Text)
fin()
