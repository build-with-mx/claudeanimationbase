-- Lo que sólo se nota en el Roblox de verdad: puntería con ratón, conexión lenta, avisos en fila, menú en celular,
-- botones de objetos cuando la barra de Roblox se queda chica, cámara al morir…
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local UIS, cam = M.servicios.UserInputService, M.workspace.CurrentCamera
local function aparato(x, y, cual)
	UIS.PreferredInput = M.Enum.PreferredInput[cual] -- primero: que un aparato tenga pantalla táctil no cambia a media partida
	cam.ViewportSize = { X = x, Y = y }
	M.avanzar(0.3)
end
aparato(1280, 720, "KeyboardAndMouse")
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local usos = contarUsos()
local punto -- a dónde mandó el servidor el último ataque
local ejecutar = Combate.ejecutar
Combate.ejecutar = function(ent, f, i, r, fuerza, dir, p, ...) punto = p return ejecutar(ent, f, i, r, fuerza, dir, p, ...) end
local function textos() -- todo lo que está escrito en la pantalla de juego
	local r = {}
	for _, x in j.PlayerGui.Reliquias:GetDescendants() do if x.d.clase == "TextLabel" then r[x.Text] = x end end
	return r
end
-- Un anuncio va en dos renglones, el título y el detalle: ¿está escrito este trozo?
local function dicho(t) for x in textos() do if string.find(x, t, 1, true) then return true end end return false end
local function centinela() for _, m in Enemigos.lista() do if m.tipo == "Centinela" and m.vivo and m.vida == m.vidaMax then return m end end end
local function golpe(m, dano, efecto, dur)
	M.lanzarEn("servidor", function() Combate.golpear(e.entidad, m.entidad, dano, { familia = "Lanza", rareza = 1, fuerza = 1, efecto = efecto, duracion = dur }) end)
end
revisar("Los sonidos se bajan al entrar, no en el primer golpe", M.precargados > 30, M.precargados)
do -- con el puro número Roblox contesta «Asset type does not match requested type» y no baja nada (visto en su registro, 28 de diciembre)
	local Canciones, mal, bien = M.modulo("ReplicatedStorage/Compartido/Canciones"), {}, 0
	for nombre in Canciones.Todas do
		local como = M.pedidoComo[(Canciones.de(nombre))]
		if como == "texto" then table.insert(mal, nombre) elseif como == "Sound" then bien += 1 end
	end
	revisar("Las canciones se piden con una bocina: con el puro número Roblox no las baja", #mal == 0 and bien >= 3, `{table.concat(mal, ", ")} | bien: {bien}`)
end
local listos = M.servicios.SoundService:FindFirstChild("SonidosListos")
revisar("…y se quedan listos toda la partida", listos ~= nil and #listos:GetChildren() > 30, listos and #listos:GetChildren())

-- puntería con ratón: el clic sobre el cuerpo cuenta como ese enemigo, no como el suelo de atrás
darReliquia(j, "Fuego", 1)
local area
for i, h in Hab.Familias.Fuego.habilidades do if h.forma == "area" then area = i end end
local function enPantalla(p)
	local c = j.d.camara
	local l, vp = c.CFrame:PointToObjectSpace(p), c.ViewportSize
	local t = math.tan(math.rad(c.FieldOfView) / 2)
	return (l.X / -l.Z / t / (vp.X / vp.Y) + 1) / 2 * vp.X, (1 - l.Y / -l.Z / t) / 2 * vp.Y
end
local function apuntarA(p)
	local x, y = enPantalla(p)
	M.raton = M.v2(x, y)
	e.recargas, e.energia, punto = {}, 200, nil
	atacar(j, area) M.avanzar(0.25)
	return punto
end
teletransportar(j, 0, -100) M.avanzar(1.2)
local m = centinela()
local sitio = v3(0, m.pos.Y - tierra(m.pos.X, m.pos.Z), -130) -- en medio del camino, sin nada que lo tape
teletransportar(j, sitio.X, sitio.Z + 20) mirar(j, sitio) M.avanzar(0.3)
m.pos, m.casa, m.objetivo = sitio, sitio, nil
M.avanzar(0.1)
local estaba = m.raiz.Position
local cabeza = apuntarA(estaba + v3(0, 2, 0))
revisar("Apuntar con el ratón al cuerpo de un enemigo cae sobre él", cabeza ~= nil and plano(cabeza - estaba).Magnitude < 3, cabeza and `a {math.floor(plano(cabeza - estaba).Magnitude * 10) / 10}`)
M.avanzar(Hab.Familias.Fuego.habilidades[area].espera + 0.5)
teletransportar(j, sitio.X, sitio.Z + 20) mirar(j, sitio) M.avanzar(0.3)
local suelo = raiz(j).Position + v3(7, -3, -9)
m.pos, m.objetivo = sitio + v3(0, 0, -30), nil -- que no esté parado justo en medio
M.avanzar(0.05)
local libre = apuntarA(suelo)
revisar("…y apuntar al suelo cae en el suelo", libre ~= nil and plano(libre - suelo).Magnitude < 3, libre and `a {math.floor(plano(libre - suelo).Magnitude * 10) / 10}`)

-- huyendo de un jefe pegado a la espalda: la cámara queda dentro de su cuerpo y aun así se apunta a donde señala el ratón
local grande
for _, x in Enemigos.lista() do if x.tipo == "JefePiedra" then grande = x end end
M.avanzar(Hab.Familias.Fuego.habilidades[area].espera + 0.5)
M.modulo("ServerScriptService/Juego/Cortinas").conoce(j, "JefePiedra") -- sin la escena de entrada
teletransportar(j, 0, -540) mirar(j, v3(0, 3, -500))
grande.pos, grande.ocupado = v3(0, grande.pos.Y, -550), M.tiempo() + 2
M.camaraDe[j] = function(r) return M.CFrame.lookAt(r.Position - r.LookVector * 10 + v3(0, 6, 0), r.Position + v3(0, 2, 0)) end -- metida en su cuerpo
M.avanzar(0.1)
local alFrente = v3(5, 0.3, -520)
local huida = apuntarA(alFrente)
M.camaraDe[j] = nil
revisar("Con un jefe pegado a la espalda apuntas a donde señala el ratón", huida ~= nil and plano(huida - alFrente).Magnitude < 4, huida and `a {math.floor(plano(huida - alFrente).Magnitude * 10) / 10}`)

-- en primera persona la cámara también queda dentro de su cuerpo, pero lo tienes enfrente: cuenta él
M.avanzar(Hab.Familias.Fuego.habilidades[area].espera + 0.5)
M.lanzarEn("servidor", function() grande.entidad.aturdido = 1e9 end) -- que no embista a media medición
M.avanzar(2)
teletransportar(j, 0, -540) mirar(j, v3(0, 3, -548))
grande.pos = v3(0, grande.pos.Y, -547)
j.d.zoom = 0.5
M.avanzar(0.2)
local pegado = apuntarA(v3(0, 5, -547))
j.d.zoom = 13
M.lanzarEn("servidor", function() grande.entidad.aturdido = 0 end)
revisar("En primera persona y pegado a un jefe, le apuntas a él", pegado ~= nil and plano(pegado - v3(0, 0, -547)).Magnitude < 5, pegado and `a {math.floor(plano(pegado - v3(0, 0, -547)).Magnitude * 10) / 10}`)

-- desde el refugio no se pega
teletransportar(j, 0, -78.5) M.avanzar(0.5)
m = centinela()
m.pos, m.casa = v3(0, m.pos.Y, -100), v3(0, m.pos.Y, -100) M.avanzar(0.1)
local antes = m.vida
golpe(m, 50) M.avanzar(1.1)
revisar("Desde el refugio no se hace daño, y se explica por qué", m.vida == antes and dicho("Desde el refugio no puedes atacar") and dicho("Sal a pelear"))
teletransportar(j, 0, -90) M.avanzar(0.3)
golpe(m, 5) M.avanzar(0.1)
revisar("…afuera sí", m.vida < antes)

-- levantar a un enemigo
m = centinela()
teletransportar(j, m.pos.X, m.pos.Z + 12) M.avanzar(0.5)
local base, alto = m.raiz.Position.Y, 0
golpe(m, 1, "elevar", 0.6)
for _ = 1, 12 do M.avanzar(0.05) alto = math.max(alto, m.raiz.Position.Y - base) end
M.avanzar(0.6)
revisar("Los ataques que levantan de verdad levantan al enemigo, y vuelve a caer", alto > 6 and math.abs(m.raiz.Position.Y - base) < 0.5, `sube {math.floor(alto * 10) / 10}`)

-- Rework II del golpe básico: el cuarto golpe seguido trae además su remate
darReliquia(j, "Lanza", 1, 30, 2)
m = centinela()
m.vida, m.vidaMax = 1e6, 1e6
local quitado = {}
for i = 1, 8 do
	teletransportar(j, m.pos.X, m.pos.Z + 5) mirar(j, m.pos)
	e.recargas, e.energia = {}, 200
	local v = m.vida
	M.raton = M.v2(enPantalla(m.raiz.Position))
	atacar(j, 1) M.avanzar(1)
	quitado[i] = v - m.vida
end
revisar("El básico con Rework II remata en el cuarto golpe seguido", quitado[1] > 0 and quitado[4] > quitado[1] * Config.Combo.Dano * 1.25 and math.abs(quitado[8] - quitado[4]) < 1 and math.abs(quitado[5] - quitado[1]) < 1 and math.abs(quitado[3] - quitado[1]) < 1, table.concat(quitado, " "))
m.vida, m.vidaMax = m.info.vida, m.info.vida

-- pegado a una pared, el disparo no la atraviesa
darReliquia(j, "Fuego", 1)
local muro
for _, x in M.workspace.Mapa:GetChildren() do
	if x.Name == "Estela" and Config.dentro(Config.Ruinas, x.Position) then
		local a, b = x.CFrame * M.CFrame.new(0, 0, 4), x.CFrame * M.CFrame.new(0, 0, -5)
		if not pared(v3(a.X, 3.5, a.Z), (x.CFrame.LookVector * -1), 6) and not pared(v3(b.X, 3.5, b.Z), x.CFrame.LookVector, 4) then muro = x break end
	end
end
if muro then
	local aqui, alla = muro.CFrame * M.CFrame.new(0, 0, 3.4), muro.CFrame * M.CFrame.new(0, 0, -5)
	m = centinela()
	teletransportar(j, aqui.X, aqui.Z)
	m.pos, m.casa = v3(alla.X, m.pos.Y, alla.Z), v3(alla.X, m.pos.Y, alla.Z)
	m.entidad.aturdido = M.tiempo() + 4 -- que no le dé la vuelta a la piedra
	M.avanzar(0.2)
	antes = m.vida
	e.recargas, e.energia = {}, 200
	M.remoto(j, "Usar", "Fuego", 1, m.pos) M.avanzar(1.2)
	revisar("Un disparo pegado a la pared no la atraviesa", m.vida == antes, `{antes} → {m.vida}`)
else
	revisar("Hay un muro donde probar el disparo", false)
end

-- zona roja: la vida extra de los atributos también cuenta la mitad
teletransportar(j, 0, 20) M.avanzar(0.5)
e.partida.puntos, e.partida.atributos.Vida = 10, 0
for _ = 1, 10 do M.remoto(j, "SubirAtributo", "Vida") M.avanzar(0.07) end
M.avanzar(0.3)
local h = hum(j)
teletransportar(j, 0, 100) M.avanzar(0.3)
e.entidad.golpeado = M.tiempo() + 30 -- que no se cure mientras se mide
h.Health = h.MaxHealth / 2
local lleno = h.MaxHealth
local vistos, AVISO = 0, "Aquí tus atributos, nivel y categoría cuentan la mitad"
M.lanzarEn(j, function()
	M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(t) if string.find(t, AVISO, 1, true) then vistos += 1 end end)
end)
M.lanzarEn("servidor", function() for i = 1, 3 do J.aviso(j, `Cosa {i}`, "bien") end end)
M.avanzar(0.1)
teletransportar(j, -40, 165) M.avanzar(0.4)
local entro, primero, luego = M.tiempo() - 0.4, nil, nil
revisar("En la zona roja la vida de los atributos cuenta la mitad y conservas la misma parte", lleno == 180 and h.MaxHealth == 140 and math.abs(h.Health - 70) < 1, `{lleno} → {h.MaxHealth}, vida {h.Health}`)
for _ = 1, 60 do
	primero = primero or (dicho("ZONA ROJA") and dicho("Otros jugadores pueden atacarte") and M.tiempo() - entro) or nil
	luego = luego or (dicho(AVISO) and M.tiempo() - entro) or nil
	M.avanzar(0.1)
end
revisar("Al entrar, antes que nada dice que otros te pueden atacar, aunque haya anuncios formados; luego, cómo se pelea ahí", primero ~= nil and luego ~= nil and primero < 1.6 and luego > primero + 0.8, `{primero} → {luego}`)
e.partida.puntos = 5
for _ = 1, 5 do M.remoto(j, "SubirAtributo", "Vida") M.avanzar(0.07) end
revisar("Ahí, subir Vida no cura de regalo", h.MaxHealth == 160 and math.abs(h.Health - 90) < 1, `{h.Health} de {h.MaxHealth}`)
teletransportar(j, 0, 100) M.avanzar(5)
revisar("Al salir la recuperas", h.MaxHealth == 220 and math.abs(h.Health - 123.75) < 1, `{h.Health} de {h.MaxHealth}`)
teletransportar(j, -40, 165) M.avanzar(4)
revisar("Se explica una sola vez", vistos == 1, vistos)
e.entidad.golpeado = 0

-- anuncios: de uno en uno, hasta arriba, y ninguno se pierde
teletransportar(j, 0, 20) M.avanzar(6)
local yaVi, juntos, orden = {}, false, {}
M.lanzarEn("servidor", function() for i = 1, 7 do J.aviso(j, `Aviso de prueba {i}`, "bien") end end)
for _ = 1, 65 do
	M.avanzar(0.2)
	local n = 0
	for t in textos() do if string.find(t, "Aviso de prueba", 1, true) then if not yaVi[t] then table.insert(orden, string.sub(t, -1)) end yaVi[t] = true n += 1 end end
	juntos = juntos or n > 1
end
revisar("Siete anuncios juntos: se ven todos, de uno en uno y en orden", table.concat(orden) == "1234567" and not juntos, table.concat(orden))
do
	-- subir varios niveles seguidos no hace fila: el nuevo cambia al anterior
	M.lanzarEn("servidor", function() J.aviso(j, "Otra cosa", "bien") for i = 2, 9 do J.aviso(j, `⭐ ¡Nivel {i}!`, "nivel", "nivel") end end)
	local niveles = {}
	for _ = 1, 30 do M.avanzar(0.2) for t in textos() do if string.find(t, "¡Nivel", 1, true) then niveles[t] = true end end end
	local n, cual = 0, "" for t in niveles do n += 1 cual = t end
	revisar("Subir ocho niveles de golpe es un solo anuncio", n == 1 and cual == "⭐ ¡Nivel 9!", `{n}: {cual}`)
	-- un «no se puede» pasa al frente de la fila; la misión vuelve cuando no hay nada que anunciar
	M.lanzarEn("servidor", function() for i = 1, 4 do J.aviso(j, `En fila {i}`, "bien") end end) M.avanzar(0.4)
	M.lanzarEn("servidor", function() J.aviso(j, "No se puede", "mal") end)
	local cuando
	for i = 1, 20 do M.avanzar(0.1) if textos()["No se puede"] then cuando = cuando or i / 10 end end
	revisar("Un «no se puede» pasa primero", cuando ~= nil and cuando < 1.6, cuando)
	M.avanzar(9)
	local hay = false for t in textos() do hay = hay or string.find(t, "🎯", 1, true) ~= nil end
	revisar("Al terminar los anuncios vuelve la misión", hay)
end
local pantalla = j.PlayerGui.Reliquias
M.lanzarEn(j, function() pantalla.Enabled = false end)
M.lanzarEn("servidor", function() J.aviso(j, "Premio en plena escena", "bien") J.aviso(j, "Te faltan monedas", "mal") end)
M.avanzar(6)
local durante = textos()["Premio en plena escena"]
M.lanzarEn(j, function() pantalla.Enabled = true end) M.avanzar(0.2)
M.avanzar(0.2)
revisar("En una escena esperan a que termine; los «no se puede» viejos ya no salen", durante == nil and textos()["Premio en plena escena"] ~= nil and textos()["Te faltan monedas"] == nil)

-- conexión lenta: el botón de un ataque rechazado vuelve enseguida
teletransportar(j, 118, 70) M.avanzar(1)
darReliquia(j, "Espada", 1)
local largo, espera = 1, 0
for i, x in Hab.Familias.Espada.habilidades do if x.espera > espera then largo, espera = i, x.espera end end
e.recargas, e.energia = {}, 200
M.avanzar(espera + 1)
van = usos(j)
e.entidad.aturdido = M.tiempo() + 0.5 -- el golpe que lo aturde y su botón se cruzan en el camino
atacar(j, largo) M.avanzar(1)
local fallo = usos(j) == van
atacar(j, largo) M.avanzar(0.3)
revisar("Si te aturden justo al atacar, no pierdes la recarga", fallo and usos(j) == van + 1 and espera > 3, `{espera} s de recarga`)
-- tras un atorón llegan varios juntos: cada uno rechazado avisa por su cuenta
M.avanzar(1)
e.recargas, e.energia = {}, 200
local rebotados = {}
M.lanzarEn(j, function() M.servicios.ReplicatedStorage.Remotos.NoSalio.OnClientEvent:Connect(function(id) rebotados[id] = true end) end)
for _, i in { 1, 1, largo } do M.remoto(j, "Usar", "Espada", i, raiz(j).Position + v3(0, 0, -5)) end
M.avanzar(0.3)
revisar("Si varios ataques llegan juntos, cada uno que no salió avisa", rebotados.Basico and rebotados["Espada" .. largo] == true)
-- y si tiembla, llega un poco antes y se acepta… pero sin atacar más rápido
local cada = Hab.Familias.Espada.habilidades[1].espera * (1 + Config.Combo.Descanso / Config.Combo.Golpes) -- con su descanso cada cuatro
M.avanzar(2)
van = usos(j)
local inicio = M.tiempo()
while M.tiempo() - inicio < 20 do
	e.energia = 200
	M.remoto(j, "Usar", "Espada", 1, raiz(j).Position + v3(0, 0, -5))
	M.avanzar(0.05)
end
local hechos = usos(j) - van
revisar("Machacar el botón no ataca más rápido que la recarga", hechos <= 20 / cada + 2 and hechos >= 20 / cada - 3, `{hechos} golpes en 20 s, lo justo son {math.floor(20 / cada)}`)
van = usos(j)
M.avanzar(1.5)
M.remoto(j, "Usar", "Espada", 1, raiz(j).Position + v3(0, 0, -5)) M.avanzar(cada - 0.1)
M.remoto(j, "Usar", "Espada", 1, raiz(j).Position + v3(0, 0, -5)) M.avanzar(0.3)
revisar("Un golpe que llega una décima antes no se pierde", usos(j) == van + 2, usos(j) - van)

-- objetos en pantallas angostas: la barra de Roblox sólo enseña 3 casillas
teletransportar(j, 0, 60) M.avanzar(0.5)
e.partida.consumibles = {}
M.lanzarEn("servidor", function()
	for _, id in Config.OrdenObjetos do M.modulo("ServerScriptService/Juego/Mochila").poner(j, id, 0) end -- también lo que haya soltado un enemigo
	J.publicar(e)
end)
M.lanzarEn("servidor", function() J.darConsumible(j, "PocionVida", 3) J.darConsumible(j, "Amuleto", 1) end)
local function ficha(id)
	return j.PlayerGui.Reliquias:FindFirstChild(id, true)
end
local function sale(id) -- se ve de verdad, con su cuenta
	local x = ficha(id)
	while x and x.d.clase ~= "ScreenGui" do
		if not x.Visible then return false end
		x = x.Parent
	end
	return x ~= nil
end
aparato(812, 375, "Touch")
revisar("En celular los objetos van guardados en un solo botón", sale("Bolsa") and not sale("PocionVida") and not sale("Amuleto"))
M.tocarNombre(j, "Bolsa") M.avanzar(0.3)
revisar("…al tocarlo sale cada uno de los que tienes", sale("PocionVida") and sale("Amuleto") and not sale("PocionEnergia"))
local choca, chico = M.medirPantalla(j)
revisar("Los botones de objetos no tapan nada", #choca == 0 and chico >= 40, if #choca == 0 then `{math.floor(chico)} px` else table.concat(choca, "; "))
M.avanzar(5)
revisar("…y se guardan solos", sale("Bolsa") and not sale("PocionVida") and not sale("Amuleto"))
e.entidad.golpeado = M.tiempo() + 60
hum(j).Health = 40
M.avanzar(0.2)
revisar("Con poca vida la poción se asoma sola", sale("PocionVida") and not sale("Amuleto"))
local function tocarFicha(id) M.lanzarEn(j, function() ficha(id).Activated:Fire() end) M.avanzar(0.3) end
tocarFicha("PocionVida")
revisar("…y con un toque se usa, sin sacarlo de la barra", hum(j).Health > 100 and e.partida.consumibles.PocionVida == 2 and atr(j, "Modo") ~= "objeto", `{hum(j).Health} de vida`)
hum(j).Health = 40
tocarFicha("PocionVida")
revisar("…pero no dos veces seguidas", hum(j).Health < 60 and e.partida.consumibles.PocionVida == 2)
for _, x in { "", "Hack", 5, {}, 0 / 0 } do M.remoto(j, "UsarObjeto", x) M.avanzar(0.25) end M.remoto(j, "UsarObjeto", nil)
revisar("Objetos inventados no hacen nada", e.partida.consumibles.PocionVida == 2)
aparato(1280, 720, "KeyboardAndMouse")
revisar("En pantallas anchas está la barra completa: esos botones se esconden", not sale("PocionVida") and not sale("Bolsa"))
aparato(900, 600, "KeyboardAndMouse")
revisar("…y en una ventana chica de PC también: sin pantalla táctil Roblox enseña las 10 casillas", not sale("PocionVida") and not sale("Bolsa"))
aparato(1280, 720, "KeyboardAndMouse")
e.entidad.golpeado = 0

-- la misión dice el botón de cada aparato
e.partida.mision = mision("cambiar")
M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.2)
local function dice(t) for x in textos() do if string.find(x, t, 1, true) then return true end end return false end
local pc = dice("(tecla 2 o F)") and dice("haz clic")
aparato(812, 375, "Touch")
local cel = dice("(tócalo en la barra de abajo)") and dice("toca la pantalla") and not dice("tecla")
aparato(1920, 1080, "Gamepad")
revisar("La misión nombra el botón de tu aparato", pc and cel and dice("L1/R1") and dice("R2") and not dice("[poder]") and not dice("[golpe]"))
local function dibujosDeMando()
	local n = 0
	for _, x in j.PlayerGui.Reliquias:GetDescendants() do if x.d.clase == "ImageLabel" and x.Image ~= "" then n += 1 end end
	return n
end
local conMando = dibujosDeMando()
aparato(1920, 1080, "KeyboardAndMouse")
local enPC = dibujosDeMando()
aparato(1920, 1080, "Gamepad") aparato(812, 375, "Touch")
revisar("Al dejar el mando se borran los dibujos de sus botones", conMando == 7 and enPC == 0 and dibujosDeMando() == 0, `{conMando} → {enPC} y {dibujosDeMando()}`)

-- menú en celular
aparato(812, 375, "Touch")
M.pulsar(j, "Menu") M.avanzar(0.4)
local afuera, letra = {}, 1e9
for _, t in { "Heroe", "Casilla_arma", "Casilla_runa1", "Reliquias", "Ataque1", "Jefes", "Tarjeta_Cofres", "Mapa", "Lugar_JefePiedra", "Seccion_secretos", "Tienda", "Guia", "Ajustes", "Ayuda" } do
	if not M.tocarNombre(j, t) then table.insert(afuera, "no hay " .. t) end
	M.avanzar(0.4)
	for _, q in M.foto({ gui = j, soloPantalla = true }) do
		if q.clase == "TextButton" and not q.clip and (q.y < 0 or q.y + q.h > 375 or q.x < 0 or q.x + q.w > 812) then table.insert(afuera, `{t}: {q.t}`) end
		if q.clase == "TextButton" and not q.clip then letra = math.min(letra, q.h) end
	end
end
revisar("El menú cabe entero en un celular y sus pestañas se pueden tocar", #afuera == 0 and letra >= 32, if #afuera == 0 then `pestañas de {math.floor(letra)} px` else table.concat(afuera, "; "))
local function modal() for _, x in j.PlayerGui.Menu:GetDescendants() do if x.d.clase == "TextButton" and x.Modal then return true end end return false end
revisar("El menú suelta el ratón en primera persona", modal())
-- apretar «+» justo cuando algo cambia: el botón no desaparece debajo del dedo
M.tocarNombre(j, "CerrarAyuda") M.tocarNombre(j, "Heroe") M.avanzar(0.3)
e.partida.puntos = 5
M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.4)
local function mas() for _, x in j.PlayerGui.Menu:GetDescendants() do if x.d.clase == "TextButton" and x.Text == "+" then return x end end end
local b = mas()
local dedo = { UserInputType = M.Enum.UserInputType.Touch, KeyCode = M.Enum.KeyCode.Unknown }
M.lanzarEn(j, function() UIS.InputBegan:FireAqui(dedo, true) end)
e.partida.puntos = 6 -- ahora sólo se repinta el tablero que cambió: llega otro punto
M.lanzarEn("servidor", function() J.darMonedas(j, 10) J.publicar(e) J.mandarInventario(e) end) M.avanzar(0.3)
local sigue = b ~= nil and b.Parent ~= nil
M.lanzarEn(j, function() UIS.InputEnded:FireAqui(dedo, true) end) M.avanzar(0.3)
revisar("Mientras aprietas un botón del menú no se redibuja; al soltar sí", sigue and b.Parent == nil and mas() ~= nil)
M.pulsar(j, "Menu") M.avanzar(0.3)
revisar("…y al cerrarlo lo devuelve", not modal())
aparato(1280, 720, "KeyboardAndMouse")

-- apretar un ataque mientras mantienes el golpe básico: no se pierde
teletransportar(j, 118, 70) M.avanzar(1)
darReliquia(j, "Espada", 1)
local salieron = 0
for k = 1, 10 do
	e.recargas, e.energia = {}, 200
	local z = j.PlayerScripts.Combate.Basico
	M.lanzarEn(j, function() z.Pressed:Fire() end)
	M.avanzar(0.45 + k * 0.04)
	M.lanzarEn(j, function() j.PlayerScripts.Combate.Ataque2.Pressed:Fire() end)
	local _, ult
	for _ = 1, 10 do M.avanzar(0.05) _, ult = usos(j) if ult == "Espada2" then salieron += 1 break end end
	M.lanzarEn(j, function() z.Released:Fire() end)
	M.avanzar(Hab.Familias.Espada.habilidades[2].espera + 0.3)
end
revisar("Un ataque apretado en medio del golpe básico siempre sale", salieron == 10, `{salieron} de 10`)

-- y con clics rápidos tampoco: el siguiente golpe básico no le quita su lugar
darReliquia(j, "Fuego", 1)
M.remoto(j, "Equipar", "Espada") M.avanzar(0.4)
salieron = 0
for k = 1, 20 do
	e.recargas, e.energia = {}, 200
	local quiero = if k % 2 == 0 then "Espada2" else "Fuego2" -- con el arma y con el poder
	local basico, especial = j.PlayerScripts.Combate.Basico, j.PlayerScripts.Combate.Ataque2
	M.remoto(j, "Equipar", string.sub(quiero, 1, -2)) M.avanzar(0.4)
	local function clic()
		M.lanzarEn(j, function() basico.Pressed:Fire() end) M.avanzar(0.05)
		M.lanzarEn(j, function() basico.Released:Fire() end) M.avanzar(0.05)
	end
	clic() M.avanzar(k * 0.012)
	M.lanzarEn(j, function() especial.Pressed:Fire() especial.Released:Fire() end) M.avanzar(0.02)
	local salio = false
	for _ = 1, 6 do clic() local _, ult = usos(j) salio = salio or ult == quiero end
	salieron += if salio then 1 else 0
	M.avanzar(5)
end
revisar("…y dando clics rápidos también sale siempre", salieron == 20, `{salieron} de 20`)

-- a saltos cortos tampoco se viaja con trampas
teletransportar(j, 0, -90) M.avanzar(1.5)
for k = 1, 8 do raiz(j).CFrame = M.CFrame.new(0, 3, raiz(j).Position.Z - 150) M.avanzar(1) if raiz(j).Position.Z > -200 then break end end
revisar("Viajar a saltos de 150 no sirve", raiz(j).Position.Z > -420, raiz(j).Position.Z)
-- y a quien se le congela la conexión 7 s corriendo no se le regresa
teletransportar(j, -100, -90) M.avanzar(5)
raiz(j).CFrame = M.CFrame.new(85, 3, -90) M.avanzar(3)
revisar("Una conexión congelada 7 s se perdona", math.abs(raiz(j).Position.X - 85) < 1, raiz(j).Position.X)

-- cámara al morir y al volver
local suya = j.d.camara
local r0, h0 = raiz(j), hum(j)
h0.Health = 0 M.avanzar(1)
revisar("Al morir la cámara se queda contigo, no con la cabeza que rueda", suya.CameraSubject == r0)
M.avanzar(7)
revisar("Al volver sigue al cuerpo nuevo", vivo(j) and hum(j) ~= h0 and suya.CameraSubject == hum(j))
local function escondidas() -- partes de su cuerpo que él mismo no ve
	local n = 0
	M.lanzarEn(j, function() for _, x in j.Character:GetDescendants() do if x:IsA("BasePart") and x.LocalTransparencyModifier > 0 then n += 1 end end end)
	return n
end
local function limites() local t M.lanzarEn(j, function() t = `{j.CameraMinZoomDistance} a {j.CameraMaxZoomDistance}` end) return t end
M.camaraDe[j] = nil
j.d.zoom = 0.5 M.avanzar(0.3)
local antes1a = escondidas()
hum(j).Health = 0 M.avanzar(1)
revisar("En primera persona, al morir la cámara se aleja y ves tu derrota", antes1a > 10 and j.d.zoom >= 12 and escondidas() == 0, `escondidas {antes1a} → {escondidas()}, a {j.d.zoom}`)
M.avanzar(7)
revisar("…y al volver sigues en primera persona, sin quedarte fijo ahí", vivo(j) and j.d.zoom < 1 and escondidas() > 10 and limites() == "0.5 a 70", `a {j.d.zoom}, límites {limites()}`)
j.d.zoom = 13 M.avanzar(0.2)

-- con un jefe la cámara se aleja sola para que quepa, y no se queda fija ahí
e.entidad.invulnerable = 1e9
teletransportar(j, 0, -500) M.avanzar(1.4)
local conJefe, sueltas = j.d.zoom, limites()
teletransportar(j, 0, -300) M.avanzar(1.6)
revisar("Al entrar con un jefe la cámara se aleja y al salir vuelve", conJefe == 22 and sueltas == "0.5 a 70" and math.abs(j.d.zoom - 13) < 1 and limites() == "0.5 a 70", `{conJefe} → {j.d.zoom}, límites {limites()}`)
teletransportar(j, 0, -500) M.avanzar(1.4)
j.d.zoom = 40 M.avanzar(0.2)
teletransportar(j, 0, -300) M.avanzar(1.6)
local suya2 = j.d.zoom
j.d.zoom = 0.5 M.avanzar(0.2)
teletransportar(j, 0, -500) M.avanzar(1.4)
local primera = j.d.zoom
teletransportar(j, 0, -300) M.avanzar(1.6)
revisar("…pero si la moviste tú, o juegas en primera persona, se respeta", suya2 == 40 and primera == 0.5 and j.d.zoom == 0.5, `{suya2}, {primera}, {j.d.zoom}`)
j.d.zoom = 13 e.entidad.invulnerable = 0
teletransportar(j, 0, 40) M.avanzar(1)

-- el Cofre del Elegido nunca da un poder débil contra el primer jefe
local dio, darObjeto = {}, J.darObjeto
J.darObjeto = function(quien, familia, ...) dio[familia] = (dio[familia] or 0) + 1 return darObjeto(quien, familia, ...) end
teletransportar(j, 0, 12) M.avanzar(1)
for _ = 1, 40 do e.partida.cofres.elegido = 0 abrirCofre(j, "elegido") end
J.darObjeto = darObjeto
do -- los que salen en cofres y no son débiles contra el primer jefe, todos; y ninguno más
	local Hab, faltan, sobran = M.modulo("ReplicatedStorage/Compartido/Habilidades"), {}, {}
	local primero = M.modulo("ReplicatedStorage/Compartido/Config").Enemigos.JefePiedra.elemento
	for _, id in Hab.Orden do
		local f = Hab.Familias[id]
		local puede = f.tipo == "poder" and not f.origen and f.debilContra ~= primero
		if puede and (dio[id] or 0) < 3 then table.insert(faltan, `{id} {dio[id] or 0}`) end
		if not puede and dio[id] then table.insert(sobran, id) end
	end
	revisar("El Cofre del Elegido da cualquiera de los poderes que le sirven a quien empieza, y ninguno más", #faltan == 0 and #sobran == 0 and dio.Fuego ~= nil and dio.Rayo == nil,
		`casi no salen: {table.concat(faltan, ", ")}; no deberían: {table.concat(sobran, ", ")}`)
end

-- en una escena tu cuerpo se ve aunque juegues en primera persona
local piedra
for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("Escondida") == "Alba" then piedra = x end end
e.partida.nivel, e.partida.vencidos, e.partida.experiencia.Espada = 25, { JefePiedra = 1 }, Config.expHasta(9)
M.lanzarEn("servidor", function() J.publicar(e) end)
teletransportar(j, piedra.Position.X, piedra.Position.Z + 9) mirar(j, piedra.Position) M.avanzar(1)
j.d.zoom = 0.5 M.avanzar(0.3)
local antes2a = escondidas()
M.letrero(j, piedra) M.avanzar(0.6)
revisar("En una escena tu cuerpo se ve aunque juegues en primera persona", atr(j, "Jalando") ~= nil and antes2a > 10 and escondidas() == 0, `{antes2a} → {escondidas()} partes invisibles`)
M.remoto(j, "Jalar", false) M.avanzar(0.6)
revisar("…y si la dejas, tu vista vuelve a ser la de antes", atr(j, "Jalando") == nil and escondidas() > 10, `{escondidas()} partes invisibles`)
j.d.zoom = 13
M.avanzar(1) M.letrero(j, piedra) M.avanzar(1)
local jalaba, r1 = atr(j, "Jalando") ~= nil, raiz(j)
hum(j).Health = 0 M.avanzar(1)
revisar("Si caes mientras jalas un arma, la cámara tampoco sigue a tu cabeza", jalaba and j.d.camara.CameraSubject == r1)
fin()
