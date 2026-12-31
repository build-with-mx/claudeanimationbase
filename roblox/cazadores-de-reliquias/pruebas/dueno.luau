-- Quien hizo el juego entra (en el juego publicado) con todo al máximo y con la pestaña Pruebas; los demás ni la ven ni pueden usarla.
-- Su partida normal espera aparte y se puede volver a ella.
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Habilidades = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local C = M.modulo("ServerScriptService/Juego/Cortinas")
local guardado = "User_" .. M.DUENO
-- lo que llevaba jugado
M.almacen.Reliquias_v1 = M.almacen.Reliquias_v1 or {}
M.almacen.Reliquias_v1[guardado] = { datos = {
	version = 5, novedades = 99, nivel = 7, exp = 30, monedas = 321, esencias = 4, mision = 10, avance = 0, victorias = 2, -- (la nota de lo nuevo ya la leyó)
	atributos = { Vida = 6, Arma = 5, Poder = 4 }, reliquias = { Espada = 3, Rayo = 2, Lanza = 1 }, arma = "Lanza", poder = "Rayo",
	experiencia = { Espada = Config.expHasta(12), Rayo = Config.expHasta(4) }, abiertos = { Espada = 3, Rayo = 2 }, reworks = { Espada = { 1, 0, 0, 0 } },
	vencidos = { JefePiedra = 1 }, intentos = { JefePiedra = 2 }, consumibles = { PocionVida = 3 }, equipo = { ["cabeza|JefePiedra"] = true }, puesto = { cabeza = "JefePiedra" },
	runas = { JefePiedra = 2 }, ranuras = { "JefePiedra", "", "" }, cofres = { CofreElegido = M.HORA0 + 600 }, ajustes = { meme = "sorpresa", musica = false },
} }

local a = M.entrar("Duena", M.DUENO) robot(a) M.avanzar(4)
local e = J.estado(a)
local function p() return e.partida end
local function completa(x)
	local faltan = {}
	for _, n in Config.Atributos do if x.atributos[n] ~= Config.TopeAtributo then table.insert(faltan, n) end end
	for _, f in Habilidades.Orden do
		if x.reliquias[f] ~= Botin.FINAL or x.abiertos[f] ~= 4 or table.concat(x.reworks[f]) ~= "2222" or Config.nivelReliquia(x.experiencia[f]) ~= 50 then table.insert(faltan, f) end
	end
	for _, jefe in Config.OrdenJefes do
		for _, q in Config.Puestos do if not x.equipo[q .. "|" .. jefe] then table.insert(faltan, q .. jefe) end end
		if x.runas[jefe] ~= 5 then table.insert(faltan, "runa " .. jefe) end
	end
	for _, id in Config.OrdenObjetos do if x.consumibles[id] ~= Config.TopeObjetos then table.insert(faltan, id) end end
	if x.nivel ~= Config.NivelMaximo or x.monedas < 50000 or x.esencias < 500 then table.insert(faltan, "nivel o monedas") end
	return #faltan == 0, table.concat(faltan, ", ")
end
local si, falta = completa(p())
revisar("Entra con todo al máximo", si, falta)
revisar("…y así lo ve su pantalla", atr(a, "Nivel") == 50 and atr(a, "AtrVida") == 50 and atr(a, "AtrEnergia") == 50 and atr(a, "Puntos") == 0 and atr(a, "Prueba") == "todo" and atr(a, "Rework" .. "Hielo") == "2222" and atr(a, "PaseDragon") == true and atr(a, "PaseCosmos") == true)
local esperada = Config.Jugador.VidaBase + 50 * Config.Jugador.VidaPorPunto
revisar("Su vida ya cuenta los 50 puntos, el equipo y las runas", hum(a).MaxHealth > esperada and hum(a).Health == hum(a).MaxHealth, hum(a).MaxHealth)
local lugares, repetidas = {}, false
for i = 1, 3 do local r = p().ranuras[i] repetidas = repetidas or r == "" or lugares[r] == true lugares[r] = true end
revisar("Lleva 3 runas distintas y respeta la que ya tenía puesta", not repetidas and p().ranuras[1] == "JefePiedra", table.concat(p().ranuras, " "))
revisar("Respeta el arma, el poder, el casco y los ajustes que ya tenía", p().arma == "Lanza" and p().poder == "Rayo" and p().puesto.cabeza == "JefePiedra" and p().puesto.espalda ~= "" and p().ajustes.musica == false)
local bolsa = {}
for _, lugar in { a.Character, a:FindFirstChildOfClass("Backpack") } do for _, t in lugar:GetChildren() do if t:IsA("Tool") then bolsa[t:GetAttribute("Id")] = true end end end
local armas = 0
for _, f in Habilidades.Orden do if Habilidades.Familias[f].tipo == "arma" then armas += if bolsa[f] then 1 else -100 end end
revisar("En su barra están todas las armas, su poder y los 4 objetos", armas >= 7 and bolsa.Rayo and bolsa.PocionVida and bolsa.PocionEnergia and bolsa.Amuleto and bolsa.PiedraRegreso, armas)
revisar("Su partida normal quedó aparte, tal cual", p().antes ~= nil and p().antes.nivel == 7 and p().antes.monedas == 321 and p().antes.reliquias.Lanza == 1 and p().antes.reliquias.Hielo == nil and p().antes.atributos.Vida == 6 and p().antes.puntos == 3 and p().antes.antes == nil)

-- la pestaña
local function abrir() if not a.PlayerGui.Menu.Enabled then M.pulsar(a, "Menu") M.avanzar(0.4) end return M.tocarNombre(a, "Pruebas") end
revisar("Su menú trae la pestaña Pruebas", abrir() ~= nil)
M.avanzar(0.4)
local malas = {}
for _, f in Habilidades.Orden do
	abrir() M.avanzar(0.3)
	M.tocarNombre(a, "Lleva_" .. f) M.avanzar(0.5)
	local t = a.Character:FindFirstChildOfClass("Tool")
	local lleva = if Habilidades.Familias[f].tipo == "arma" then p().arma else p().poder
	if lleva ~= f or not t or t:GetAttribute("Id") ~= f or a.PlayerGui.Menu.Enabled then table.insert(malas, f) end
end
revisar("Con un toque cambia a cualquiera, sin altar, y el menú se quita", #malas == 0, table.concat(malas, ", "))
revisar("…y sigue con todo al máximo", (completa(p())))
-- el altar no la hace esperar
teletransportar(a, M.workspace.Mapa.AltarPoderes.Position.X, M.workspace.Mapa.AltarPoderes.Position.Z + 8) M.avanzar(0.6)
local cambios = 0
for _, f in { "Fuego", "Hielo", "Rayo" } do M.remoto(a, "Vincular", f) M.avanzar(2.2) if p().poder == f then cambios += 1 end end
revisar("El altar de verdad la deja cambiar tres veces seguidas", cambios == 3 and p().proximoCambio == 0, cambios)

-- salir y volver: se guarda y otra vez llena lo que gastó
p().consumibles.PocionVida, p().monedas, p().reliquias.Arco = 1, 12, nil
M.salir(a) M.avanzar(3)
local g = M.almacen.Reliquias_v1[guardado].datos
revisar("Se guarda con su partida normal aparte", g.prueba == "todo" and g.antes.monedas == 321 and g.monedas == 12)
a = M.entrar("Duena", M.DUENO) robot(a) M.avanzar(4) e = J.estado(a)
si, falta = completa(p())
revisar("Al volver a entrar sigue todo al máximo (y repone lo que gastó)", si, falta)
revisar("…y la partida normal que espera es la misma", p().antes.nivel == 7 and p().antes.monedas == 321 and p().antes.reliquias.Espada == 3)
M.avanzar(4)
revisar("Los exclusivos no se le van aunque el pase todavía no exista", p().reliquias.Dragon == Botin.FINAL and p().reliquias.Cosmos == Botin.FINAL and atr(a, "PaseDragon") == true)

-- encerrada con un jefe, pide volver a su partida
abrirCortina("JefePiedra")
M.remoto(a, "Probar", "inmortal") M.avanzar(0.7)
M.remoto(a, "Probar", "ir", "JefePiedra") M.avanzar(6)
local dentro = Config.dentro(Config.Templo, raiz(a).Position)
abrir() M.avanzar(0.3)
-- La tienda: como ya lo tiene todo, le dice a cuánto se vende en su país
local numeros = M.servicios.ReplicatedStorage.Ventas
local CADA = { Pase_Dragon = 701, Pase_Cosmos = 702, Equipo_cabeza_JefePiedra = 601, Equipo_cabeza_JefeDios = 602 }
M.precios = { [701] = 299, [702] = 299, [601] = 39, [602] = 79 }
M.lanzarEn("servidor", function() for clave, id in CADA do numeros:SetAttribute(clave, id) end end)
local function lee(t)
	for _, x in a.PlayerGui.Menu:GetDescendants() do if x.d.clase == "TextLabel" and string.find(x.Text, t, 1, true) then return true end end
	return false
end
abrir() M.tocarNombre(a, "Tienda") M.avanzar(0.4)
M.tocarNombre(a, "Seccion_equipo") M.avanzar(0.3) M.tocarNombre(a, "Jefe_JefeDios") M.avanzar(0.6)
local delDios = lee("Ya son tuyas por estar probando. En tu país: 79 Robux.")
M.tocarNombre(a, "Jefe_JefePiedra") M.avanzar(0.6)
revisar("Probando con todo, la tienda le dice a cuánto se vende el equipo de cada jefe", delDios and lee("En tu país: 39 Robux."))
M.tocarNombre(a, "Seccion_exclusivos") M.avanzar(0.6) M.tocarNombre(a, "Exclusivo_Dragon") M.avanzar(0.6)
revisar("…y los exclusivos", lee("Ya es tuya por estar probando. En tu país: 299 Robux, una sola vez."))
M.lanzarEn("servidor", function() for clave in CADA do numeros:SetAttribute(clave, nil) end end)
M.precios = {}
abrir() M.avanzar(0.4)
revisar("Hay un botón para volver a su partida", M.tocarNombre(a, "Volver a mi partida") ~= nil)
M.avanzar(4)
local x = p()
revisar("Regresa a su partida tal como estaba", x.nivel == 7 and x.exp == 30 and x.monedas == 321 and x.esencias == 4 and x.reliquias.Espada == 3 and x.reliquias.Lanza == 1 and x.reliquias.Hielo == nil and x.reliquias.Dragon == nil
	and x.arma == "Lanza" and x.poder == "Rayo" and x.atributos.Vida == 6 and x.atributos.Poder == 4 and x.puntos == 3 and table.concat(x.reworks.Espada) == "1000" and x.consumibles.PocionVida == 3
	and x.runas.JefePiedra == 2 and x.runas.JefeAlba == nil and x.vencidos.JefePiedra == 1 and x.intentos.JefePiedra == 2 and x.antes == nil and x.prueba == "no", `{x.nivel} {x.monedas} {x.arma} {x.poder} {x.prueba}`)
revisar("…y también lo que ve", atr(a, "Nivel") == 7 and atr(a, "Prueba") == "no" and atr(a, "PaseDragon") == false and atr(a, "Cofre_CofreElegido") == M.HORA0 + 600 and vivo(a))
revisar("…y ya puede morir otra vez", atr(a, "Inmortal") == nil)
revisar("Salió de la pelea sin que la cortina la regrese", dentro and Config.dentro(Config.Pueblo, raiz(a).Position), tostring(raiz(a).Position))
bolsa = {}
for _, lugar in { a.Character, a:FindFirstChildOfClass("Backpack") } do for _, t in lugar:GetChildren() do if t:IsA("Tool") then bolsa[t:GetAttribute("Id")] = true end end end
revisar("Su barra vuelve a tener sólo lo suyo", bolsa.Lanza and bolsa.Espada and bolsa.Rayo and bolsa.PocionVida and not bolsa.Martillo and not bolsa.Dragon and not bolsa.Amuleto)
M.salir(a) M.avanzar(3)
a = M.entrar("Duena", M.DUENO) robot(a) M.avanzar(4) e = J.estado(a)
revisar("Si volvió a su partida, no se vuelve a llenar sola al entrar", p().nivel == 7 and p().monedas == 321 and atr(a, "Prueba") == "no")
-- desde su partida normal, una ayuda cualquiera la pone aparte antes de tocar nada
M.remoto(a, "Probar", "ir", "Ruinas") M.avanzar(0.3)
revisar("Viajar no cambia nada: sigue en su partida", p().prueba == "no" and p().antes == nil)
M.remoto(a, "Probar", "monedas") M.avanzar(0.3)
revisar("Pedir monedas ya es probar: su partida se guarda aparte sin las monedas", p().prueba == "libre" and p().monedas == 5321 and p().antes.monedas == 321 and atr(a, "Prueba") == "libre")
M.remoto(a, "Probar", "cero") M.avanzar(4)
revisar("Empezar de cero no borra la normal", p().nivel == 1 and p().antes.monedas == 321 and p().prueba == "libre")
M.salir(a) M.avanzar(3)
a = M.entrar("Duena", M.DUENO) robot(a) M.avanzar(4) e = J.estado(a)
revisar("…ni al salir y volver", p().nivel == 1 and p().antes.monedas == 321)
M.remoto(a, "Probar", "todo") M.avanzar(4)
si, falta = completa(p())
revisar("Con un botón vuelve a tener todo", si and p().antes.monedas == 321 and vivo(a), falta)
for i = 1, 4 do M.remoto(a, "Usar", p().poder, i, raiz(a).Position + v3(0, 0, -12)) M.avanzar(1.3) end
revisar("Sus 4 ataques salen", (e.recargas.Basico or 0) > 0 and (e.recargas[p().poder .. "2"] or 0) > 0 and (e.recargas[p().poder .. "3"] or 0) > 0 and (e.recargas[p().poder .. "4"] or 0) > 0)

-- los demás
local b = M.entrar("Beto") robot(b) M.avanzar(4)
local eb = J.estado(b)
revisar("Otro jugador empieza como siempre", eb.partida.nivel == 1 and eb.partida.prueba == "" and eb.partida.antes == nil and atr(b, "Prueba") == nil)
M.pulsar(b, "Menu") M.avanzar(0.4)
revisar("…no ve la pestaña", M.tocarNombre(b, "Pruebas") == nil)
M.pulsar(b, "Menu") M.avanzar(0.3)
local antes = raiz(b).Position
for _, q in { { "todo" }, { "monedas" }, { "nivel" }, { "reliquia", "Hielo", 8, 50, 2 }, { "lleva", "Hielo" }, { "ir", "JefeLeviatan" }, { "inmortal" }, { "cero" }, { "volver" }, { "jefes" } } do
	M.remoto(b, "Probar", table.unpack(q)) M.avanzar(0.15)
end
b:SetAttribute("Prueba", "todo") -- aunque lo escriba en su aparato
M.remoto(b, "Probar", "todo") M.avanzar(0.5)
revisar("…y aunque un tramposo mande los pedidos, no pasa nada", eb.partida.nivel == 1 and eb.partida.monedas < 100 and eb.partida.reliquias.Hielo == nil and eb.partida.prueba == "" and atr(b, "Inmortal") == nil and (raiz(b).Position - antes).Magnitude < 5)
-- si el juego pasa a otro dueño, el de antes sigue con lo que ganó jugando
M.salir(a) M.avanzar(3)
M.juego.CreatorId = 5
a = M.entrar("Duena", M.DUENO) robot(a) M.avanzar(4) e = J.estado(a)
revisar("Quien deja de ser dueño vuelve a su partida normal", p().nivel == 7 and p().monedas == 321 and p().antes == nil and atr(a, "Prueba") == nil)
M.juego.CreatorId = M.DUENO
-- la partida normal que quedó aparte es de cuando había un jefe menos: su misión se recorre una vez, ni más ni menos
M.salir(a) M.avanzar(3)
local suya = { version = 5, novedades = 99, nivel = 34, monedas = 99, mision = 15, vencidos = { JefePiedra = 1, JefeFaraon = 1, JefeAutomata = 1, JefeGuerra = 1, JefeFenix = 1, JefeLeviatan = 1 } }
M.almacen.Reliquias_v1[guardado] = { datos = { version = 5, novedades = 99, nivel = 50, mision = 15, prueba = "todo", antes = suya } }
local function idMision(x) return Config.Misiones[x.mision].id end
a = M.entrar("Duena", M.DUENO) robot(a) M.avanzar(4) e = J.estado(a)
revisar("La partida que espera aparte sigue en su misión, que ahora es una más allá", idMision(p().antes) == "secreta" and p().antes.monedas == 99, idMision(p().antes))
M.salir(a) M.avanzar(3)
a = M.entrar("Duena", M.DUENO) robot(a) M.avanzar(4) e = J.estado(a)
revisar("…y no se recorre otra vez cada que entra", idMision(p().antes) == "secreta", idMision(p().antes))
M.remoto(a, "Probar", "volver") M.avanzar(4)
revisar("Al volver a ella le toca primero el jefe nuevo", p().prueba == "no" and p().nivel == 34 and idMision(p()) == "dragon", idMision(p()))
-- En la zona roja, una pelea contra quien está probando no mueve nada: ni sus monedas ni su nivel son de verdad.
M.remoto(a, "Probar", "todo") M.avanzar(4)
local b = M.entrar("Beto", 77) robot(b) M.avanzar(4)
local eb = J.estado(b)
local dichos = {}
M.lanzarEn(b, function() M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(t) table.insert(dichos, t) end) end)
local function dijo(t) for _, d in dichos do if string.find(d, t, 1, true) then return true end end return false end
eb.partida.monedas = 4000
local function juntos() teletransportar(b, 60, 240) teletransportar(a, 60, 246) M.avanzar(1) eb.entidad.invulnerable, e.entidad.invulnerable = 0, 0 end
juntos()
local bolsa, exp, gana = p().monedas, eb.partida.exp, eb.partida.victorias
M.lanzarEn("servidor", function() eb.entidad.quitarVida(1e6, e.entidad, "Espada") end) M.avanzar(1)
revisar("Si te vence quien está probando, no pierdes monedas", p().prueba == "todo" and not vivo(b) and eb.partida.monedas == 4000 and p().monedas == bolsa and dijo("pelea de prueba: no pierdes nada"), `{eb.partida.monedas} y {p().monedas - bolsa}`)
M.avanzar(12)
juntos()
M.lanzarEn("servidor", function() e.entidad.quitarVida(1e7, eb.entidad, "Espada") end) M.avanzar(1)
revisar("…y si lo vences, tampoco ganas de las suyas", not vivo(a) and eb.partida.monedas == 4000 and eb.partida.exp == exp and eb.partida.victorias == gana and p().monedas == bolsa and dijo("pelea de prueba: no cuenta"), `{eb.partida.monedas}, {eb.partida.victorias} victorias`)
fin()
