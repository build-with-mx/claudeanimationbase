-- Exclusivos con Robux: sólo se entregan si Roblox confirma el pase, y no son más fuertes.
M.iniciar(FUENTES)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
-- con id 0 (aún no existe el pase)
local z = M.entrar("Zoe", 90) robot(z) M.avanzar(3)
M.remoto(z, "ComprarPase", "Dragon") M.avanzar(0.3)
revisar("Sin pase creado dice Próximamente y no regala nada", atr(z, "PaseDragon") == false and J.estado(z).partida.reliquias.Dragon == nil and #M.compras == 0)
M.studio = true
M.avanzar(1) M.remoto(z, "ComprarPase", "Dragon") M.avanzar(0.3)
revisar("En Studio se puede probar gratis", atr(z, "PaseDragon") == true and J.estado(z).partida.reliquias.Dragon == 1)
M.studio = false
M.salir(z) M.avanzar(1)

M.lanzarEn("servidor", function() -- ya existen en Roblox
	local numeros = M.servicios.ReplicatedStorage.Ventas
	numeros:SetAttribute("Pase_Dragon", 111) numeros:SetAttribute("Pase_Cosmos", 222)
end)
M.pases[7] = { [111] = true }
local a = M.entrar("Ana", 7) robot(a) M.avanzar(3)
local e = J.estado(a)
revisar("Quien ya lo compró lo recibe al entrar", atr(a, "PaseDragon") == true and e.partida.reliquias.Dragon == 1 and atr(a, "PaseCosmos") == false and e.partida.reliquias.Cosmos == nil)
revisar("Empieza en nivel 1 y con la rareza de tu mejor arma", atr(a, "RelDragon") == 1 and e.partida.reliquias.Dragon == 1)
M.lanzarEn("servidor", function() J.darObjeto(a, "Martillo", 5, "p") end) M.avanzar(0.3)
revisar("Si consigues un arma mejor, el exclusivo la iguala", e.partida.reliquias.Dragon == 5)
-- comprar
M.remoto(a, "ComprarPase", "Cosmos") M.avanzar(0.3)
revisar("Abre la ventana de Roblox", #M.compras == 1 and M.compras[1].pase == 222 and M.compras[1].j == a)
M.terminarCompra(a, 222, false) M.avanzar(0.5)
revisar("Si cancela no recibe nada", e.partida.reliquias.Cosmos == nil)
M.avanzar(1) M.remoto(a, "ComprarPase", "Cosmos") M.avanzar(0.3)
M.lanzarEn("servidor", function() M.servicios.MarketplaceService.PromptGamePassPurchaseFinished:Fire(a, 222, true) end) M.avanzar(0.5)
revisar("Un aviso falso de compra no sirve: se le pregunta a Roblox", e.partida.reliquias.Cosmos == nil)
M.terminarCompra(a, 222, true) M.avanzar(0.5)
revisar("Al comprar lo recibe", atr(a, "PaseCosmos") == true and e.partida.reliquias.Cosmos == 1 and atr(a, "Poder") == "Cosmos|1")
M.avanzar(1) M.remoto(a, "ComprarPase", "Cosmos") M.avanzar(0.3)
revisar("No deja comprarlo dos veces", #M.compras == 2)
for _, x in { "Fuego", "", 5, {}, 0 / 0 } do M.avanzar(1.1) M.remoto(a, "ComprarPase", x) end M.remoto(a, "ComprarPase", nil)
revisar("Datos falsos no abren nada", #M.compras == 2)
e.partida.experiencia.Dragon = Config.expHasta(6)
M.remoto(a, "Equipar", "Dragon") M.avanzar(0.4)
revisar("Se equipa como cualquier arma", atr(a, "Arma") == "Dragon|5")
M.salir(a) M.avanzar(2)
-- Roblox no contesta justo después de cobrar: se sigue preguntando y, si tarda, se le dice
local b = M.entrar("Beto", 8) robot(b) M.avanzar(3)
local dicho = {}
M.lanzarEn(b, function()
	M.modulo("ReplicatedStorage/Compartido/Remotos").Aviso.OnClientEvent:Connect(function(t) table.insert(dicho, t) end)
end)
M.avanzar(0.2) M.remoto(b, "ComprarPase", "Dragon") M.avanzar(0.3)
M.pasesCaidos = 5
M.terminarCompra(b, 111, true) M.avanzar(14)
local avisado = false
for _, t in dicho do avisado = avisado or string.find(t, "tarda en confirmar", 1, true) ~= nil end
revisar("Si Roblox tarda en confirmar el pago, se le avisa", avisado and J.estado(b).partida.reliquias.Dragon == nil, #dicho)
M.avanzar(30)
revisar("…y le llega en cuanto contesta, sin volver a entrar", J.estado(b).partida.reliquias.Dragon ~= nil and atr(b, "PaseDragon") == true)
M.salir(b) M.avanzar(2)
-- Lo compró en la página del juego estando dentro: al tocar «comprar» Roblox cierra la ventana diciendo que ya es suyo
local c = M.entrar("Cata", 9) robot(c) M.avanzar(3)
M.remoto(c, "ComprarPase", "Dragon") M.avanzar(0.3)
M.pases[9] = { [111] = true }
M.terminarCompra(c, 111, false) M.avanzar(0.5)
revisar("Si lo compró en la página estando dentro, le llega sin salir", J.estado(c).partida.reliquias.Dragon ~= nil and atr(c, "PaseDragon") == true)
M.salir(c) M.avanzar(2)
-- Roblox no contesta: se respeta lo guardado
M.pasesCaidos = 100
a = M.entrar("Ana", 7) robot(a) M.avanzar(20)
e = J.estado(a)
revisar("Si Roblox no contesta, conservas lo comprado", e.partida.reliquias.Dragon == 5 and atr(a, "PaseDragon") == true and atr(a, "Arma") == "Dragon|5" and atr(a, "RelDragon") == 6)
M.salir(a) M.avanzar(2)
-- devolución del pase
M.pasesCaidos = 0
M.pases[7] = {}
a = M.entrar("Ana", 7) robot(a) M.avanzar(3)
e = J.estado(a)
revisar("Si el pase se devuelve, el arma se va y vuelves a la espada", e.partida.reliquias.Dragon == nil and atr(a, "Arma") == "Espada|1" and atr(a, "Poder") == "" and vivo(a))
M.pulsar(a, "Menu") M.avanzar(0.3) M.tocarNombre(a, "Reliquias") M.avanzar(0.3)
local sale = {}
for _, x in a.PlayerGui.Menu:GetDescendants() do if x.d.clase == "TextButton" then sale[x.Name] = true end end
revisar("…y también se va de tu colección en el menú", sale.Tarjeta_Martillo ~= nil and sale.Tarjeta_Espada ~= nil and sale.Tarjeta_Dragon == nil)
M.salir(a) M.avanzar(2)
M.pases[7] = { [111] = true }
a = M.entrar("Ana", 7) robot(a) M.avanzar(3)
revisar("Si vuelve, conserva su nivel", atr(a, "RelDragon") == 6 and J.estado(a).partida.reliquias.Dragon == 5)
revisar("Un exclusivo pide los mismos niveles que su rareza (mítico: 6, 12 y 18)", atr(a, "AbreDragon") == 2, atr(a, "AbreDragon"))
fin()
