-- Huecos que encontró una revisión independiente del código: cada uno se cerró y aquí se vigila que no vuelva.
-- PARTES: parte=premio | parte=lejos | parte=despierta | parte=victima | parte=dedos | parte=campanas
-- MINUTOS: 4
local parte = M.datos.parte or "premio"
if parte == "premio" or parte == "despierta" then vestir("JefeAlba", "JefeDragon", "JefeDios", table.unpack(CHICOS)) end
M.iniciar(FUENTES)
M.avanzar(1)
local J, C = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local Config, Hab = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Cort = M.modulo("ServerScriptService/Juego/Cortinas")
local a, b = M.entrar("Ana", 1), M.entrar("Beto", 2)
M.avanzar(3)
local ea, eb = J.estado(a), J.estado(b)
ea.partida.mision, eb.partida.mision = mision("fin"), mision("fin") -- que ninguna misión les pague en medio de las cuentas
local function enemigo(tipo) for x in C.entidades do if x.nombre == tipo then return x end end return nil end
local function pega(e, a_quien, cuanto) M.lanzarEn("servidor", function() C.golpear(e.entidad, a_quien, cuanto, { familia = "Espada", rareza = 1, fuerza = 1 }) end) end
local function ir(j, p) teletransportar(j, p.X, p.Z) end
local function entera(tipo) return M.workspace.Enemigos:FindFirstChild(tipo):GetAttribute("VidaMax") end

if parte == "premio" then
	-- ===== El premio de un jefe es para quien peleó ESA pelea =====
	local cor = Config.Enemigos.JefeAlba.jefe.cortina
	ir(a, cor.en + cor.adentro * 3) M.avanzar(0.2)
	pega(ea, enemigo("JefeAlba"), entera("JefeAlba") * 0.05)
	M.avanzar(0.4)
	revisar("(la entrada seguía abierta)", not Cort.cerrada("JefeAlba"))
	teletransportar(a, 0, 30) -- le pegó una vez y se fue
	M.avanzar(40)
	local g = M.workspace.Enemigos:FindFirstChild("JefeAlba")
	revisar("Sola, Alba se cura completa", g:GetAttribute("Vida") == g:GetAttribute("VidaMax"))
	revisar("…y se olvida de quien le pegó y se fue", next(enemigo("JefeAlba").usos) == nil)
	local antes = { ea.partida.vencidos.JefeAlba or 0, ea.partida.esencias, ea.partida.monedas }
	local deBeto = eb.partida.vencidos.JefeAlba or 0
	ir(b, cor.en + cor.adentro * 20) M.avanzar(6)
	eb.entidad.invulnerable = 1e9
	local function vencer(e) for _ = 1, 20 do local x = enemigo("JefeAlba") if not x then break end pega(e, x, 1e6) M.avanzar(1) end end
	vencer(eb) M.avanzar(2)
	revisar("Cuando otro la vence, quien no peleó no cobra", (ea.partida.vencidos.JefeAlba or 0) == antes[1] and ea.partida.esencias == antes[2] and ea.partida.monedas == antes[3])
	revisar("…y quien sí la venció, cobra", (eb.partida.vencidos.JefeAlba or 0) == deBeto + 1)
	-- quien pega, cae y vuelve al refugio mientras los demás siguen, sí peleó
	M.avanzar(Config.Enemigos.JefeAlba.reaparece + 20, function() return enemigo("JefeAlba") ~= nil end)
	teletransportar(b, 0, 40) M.avanzar(3)
	ir(a, cor.en + cor.adentro * 18) ir(b, cor.en + cor.adentro * 22) M.avanzar(4)
	ea.entidad.invulnerable, eb.entidad.invulnerable = 1e9, 1e9
	pega(ea, enemigo("JefeAlba"), entera("JefeAlba") * 0.3) M.avanzar(1)
	hum(a).Health = 0 M.avanzar(8)
	antes[1] = ea.partida.vencidos.JefeAlba or 0
	vencer(eb) M.avanzar(2)
	revisar("Quien cayó peleando también recibe su parte", (ea.partida.vencidos.JefeAlba or 0) == antes[1] + 1)
elseif parte == "lejos" then
	-- ===== Pegar desde donde nadie te alcanza (el cuerpo aparece junto a la víctima un instante y regresa) =====
	teletransportar(b, 0, 300) eb.partida.monedas = 1000
	teletransportar(a, 0, 30) M.avanzar(4)
	local casa = raiz(a).CFrame
	local function salta(cual) raiz(a).CFrame = if cual then M.CFrame.new(0, raiz(b).Position.Y, 304) else casa end
	eb.entidad.invulnerable = 0
	local llena = hum(b).Health
	local pegados = 0
	for _ = 1, 30 do
		salta(true)
		M.remoto(a, "Usar", "Espada", 1, raiz(b).Position, 1)
		M.avanzar(0.14)
		salta(false)
		M.avanzar(0.5)
		if hum(b).Health < llena then pegados += 1 end
	end
	revisar("Aparecer, pegar y regresar al refugio no sirve", pegados <= 2 and hum(b).Health > 0 and ea.partida.monedas < 100, `vida {math.floor(hum(b).Health)} de {math.floor(llena)}, pegó en {pegados}`)
	-- lo mismo desde cerca: a la orilla de la zona, donde un solo salto todavía cabía en el margen
	teletransportar(a, 0, 40) teletransportar(b, 0, 200) M.avanzar(6)
	casa = raiz(a).CFrame
	hum(b).Health, eb.entidad.invulnerable = hum(b).MaxHealth, 0
	llena, pegados = hum(b).Health, 0
	for _ = 1, 40 do
		local antes = hum(b).Health
		raiz(a).CFrame = M.CFrame.new(0, raiz(b).Position.Y, 204)
		M.remoto(a, "Usar", "Espada", 1, raiz(b).Position, 1)
		M.avanzar(0.14)
		raiz(a).CFrame = casa
		M.avanzar(0.36)
		if hum(b).Health < antes then pegados += 1 end
	end
	revisar("Ni desde la orilla, a 160 pasos", pegados == 0, `pegó {pegados} veces`)
	-- empezar el ataque en casa y aparecer justo cuando pega
	preparar(a, 20, { "Martillo|3" }, 40, 0)
	teletransportar(a, 0, 30) teletransportar(b, 0, 300) M.avanzar(4)
	casa = raiz(a).CFrame
	hum(b).Health, eb.entidad.invulnerable = hum(b).MaxHealth, 0
	llena = hum(b).Health
	local h = Hab.Familias.Martillo.habilidades[2]
	revisar("(ese ataque tarda en pegar)", h.forma == "circulo" and h.retraso >= 0.3)
	for _ = 1, 3 do
		ea.energia = 100
		M.remoto(a, "Usar", "Martillo", 2, casa.Position + v3(0, 0, 8), 1)
		M.avanzar(h.retraso - 0.1)
		salta(true)
		M.avanzar(0.25)
		salta(false)
		M.avanzar(h.espera + 1)
	end
	revisar("Empezarlo lejos y aparecer cuando pega tampoco", hum(b).Health == llena, `{math.floor(hum(b).Health)} de {math.floor(llena)}`)
	-- quien de verdad está ahí sí pega, también corriendo y con su paso veloz
	teletransportar(a, 0, 150) teletransportar(b, 0, 200) M.avanzar(3)
	hum(b).Health, eb.entidad.invulnerable, ea.energia = hum(b).MaxHealth, 0, 100
	llena = hum(b).Health
	for i = 1, 10 do -- embistió, esquivó y corrió: 47 pasos en medio segundo
		raiz(a).CFrame = M.CFrame.new(0, raiz(b).Position.Y, 150 + i * 4.7)
		M.avanzar(0.05)
	end
	M.remoto(a, "Usar", "Martillo", 1, raiz(b).Position, 1) M.avanzar(1)
	revisar("Quien llega volando pero de verdad, sí pega", hum(b).Health < llena, `{math.floor(hum(b).Health)} de {math.floor(llena)}`)
	hum(b).Health = hum(b).MaxHealth
	teletransportar(b, 0, 300) M.avanzar(1)
	llena = hum(b).Health
	teletransportar(a, 0, 304) M.avanzar(3)
	eb.entidad.invulnerable = 0
	ea.energia = 100
	M.remoto(a, "Usar", "Martillo", 2, raiz(b).Position, 1) M.avanzar(1)
	revisar("De frente sí pega", hum(b).Health < llena)
	teletransportar(a, 0, 262) M.avanzar(12)
	hum(b).Health, eb.entidad.invulnerable, ea.energia = hum(b).MaxHealth, 0, 100
	M.remoto(a, "Usar", "Martillo", 2, raiz(b).Position, 1)
	M.avanzar(0.1)
	M.remoto(a, "PasoVeloz", raiz(b).Position) M.avanzar(1)
	revisar("Y si llega con su paso veloz a medio ataque, también", hum(b).Health < hum(b).MaxHealth, `a {math.floor((raiz(a).Position - raiz(b).Position).Magnitude)} de distancia`)
elseif parte == "despierta" then
	-- ===== El primero cae antes de que el jefe despierte: el que sigue lo encuentra entero =====
	for _, tipo in { "JefeDragon", "JefeDios" } do
		local cor = Config.Enemigos[tipo].jefe.cortina
		local despertares = 0
		local Jefes = M.modulo("ServerScriptService/Juego/Jefes")
		local plan = Jefes[tipo]
		local original = plan.alerta
		plan.alerta = function(...) despertares += 1 return original(...) end
		ir(a, cor.en + cor.adentro * 12)
		M.avanzar(10, function() return Cort.cerrada(tipo) end)
		revisar(`{tipo}: se cierra`, Cort.cerrada(tipo) and despertares == 0)
		hum(a).Health = 0 -- «Reiniciar» de Roblox
		M.avanzar(9)
		revisar(`{tipo}: no despierta sin nadie`, despertares == 0, tostring(despertares))
		ir(a, cor.en + cor.adentro * 12)
		ea.entidad.invulnerable = 1e9
		M.avanzar(12)
		revisar(`{tipo}: despierta con el que vuelve`, Cort.cerrada(tipo) and despertares == 1, `{despertares} veces`)
		teletransportar(a, 0, 30) M.avanzar(4)
		ir(a, cor.en + cor.adentro * 12) M.avanzar(8)
		revisar(`{tipo}: y a media pelea no vuelve a despertar`, despertares == 1, `{despertares} veces`)
		teletransportar(a, 0, 30) M.avanzar(30)
		ir(a, cor.en + cor.adentro * 12) M.avanzar(8)
		revisar(`{tipo}: en la pelea siguiente, sí`, despertares == 2, `{despertares} veces`)
		plan.alerta = original
		teletransportar(a, 0, 30) M.avanzar(3)
	end
elseif parte == "victima" then
	-- ===== Vencer dos veces a la misma persona sólo paga una, aunque salga y vuelva a entrar =====
	local function vence(e, x)
		teletransportar(e.jugador, 0, 296) teletransportar(x.jugador, 0, 302) M.avanzar(3)
		x.entidad.invulnerable = 0
		x.partida.monedas = 1000
		local antes = e.partida.monedas
		pega(e, x.entidad, 1e6) M.avanzar(8)
		return e.partida.monedas - antes
	end
	revisar("La primera paga", vence(ea, eb) == 150)
	revisar("La segunda, no", vence(ea, eb) == 0)
	local id = a.UserId
	M.salir(a) M.avanzar(3)
	a = M.entrar("Ana", id) M.avanzar(4)
	ea = J.estado(a)
	revisar("Ni saliendo y volviendo a entrar", vence(ea, eb) == 0)
	revisar("A la otra persona sí le paga", vence(eb, ea) == 150)
	M.avanzar(Config.PvP.RepetirVictima)
	revisar("Y un rato después vuelve a pagar", vence(ea, eb) == 150)
elseif parte == "campanas" then
	-- ===== Las campanas del Dragón sólo sirven en su pelea, y no lo dejan a medio transformar =====
	local E = M.modulo("ServerScriptService/Juego/Enemigos")
	local function suyo() for _, x in E.lista() do if x.tipo == "JefeDragon" then return x end end return nil end
	local faroles = 0
	local efecto = C.efecto
	C.efecto = function(tipo, cerca, d)
		if tipo == "cuadro" and d.medio == 4.5 and d.cae then faroles += 1 end -- uno que cae
		return efecto(tipo, cerca, d)
	end
	local function contar() -- quieto: sólo lo que corre solo
		faroles = 0
		for _ = 1, 60 do ea.entidad.invulnerable, suyo().entidad.aturdido = 1e18, 1e18 M.avanzar(0.2) end
		return faroles
	end
	local cor = Config.Enemigos.JefeDragon.jefe.cortina
	local function campana() for x in C.entidades do if x.nombre == "Campana" then return x end end return nil end
	ea.entidad.invulnerable = 1e18
	ir(a, cor.en + cor.adentro * 60) M.avanzar(5)
	local normal = contar()
	teletransportar(a, 0, 0) M.avanzar(27)
	revisar("(se fue: volvió a dormirse)", suyo().raiz:GetAttribute("Despierto") == nil and campana() ~= nil)
	ir(a, cor.en - cor.adentro * 10) M.avanzar(2)
	pega(ea, campana(), 5) M.avanzar(2)
	revisar("Dormido no oye la campana", suyo().raiz:GetAttribute("Abierto") == nil and suyo().raiz:GetAttribute("Despierto") == nil)
	revisar("…ni suelta faroles", contar() == 0, tostring(faroles))
	ir(a, cor.en + cor.adentro * 60) M.avanzar(5)
	local despues = contar()
	revisar("La pelea que sigue es igual a la primera", normal > 0 and math.abs(despues - normal) <= 2, `{normal} y {despues} faroles`)
	-- la tocan justo cuando empieza a transformarse
	local m = suyo()
	m.entidad.aturdido = 1e18 M.avanzar(14)
	m.vida = m.vidaMax * 0.4
	M.lanzarEn("servidor", function() m.listo, m.ocupado, m.entidad.aturdido = 0, 0, 0 end)
	pega(ea, campana(), 5)
	for _ = 1, 30 do ea.entidad.invulnerable = 1e18 M.avanzar(0.25) end
	revisar("Una campana tocada en ese instante no lo deja a medias", m.fase == 2 and m.raiz:GetAttribute("Fase") == 2, `fase {m.fase}, {m.raiz:GetAttribute("Fase")}`)
	C.efecto = efecto
elseif parte == "dedos" then
	-- ===== La pantalla =====
	M.palanca(a)
	teletransportar(a, 110, -48) M.avanzar(2)
	local usos = contarUsos()
	local quieto = M.dedo(a, 560, 150) M.avanzar(1.2)
	local van = usos(a)
	revisar("Un dedo quieto golpea sin parar", van >= 2, tostring(van))
	local otro = M.dedo(a, 700, 200) M.avanzar(0.1) otro.soltar() -- señala a otro lado con el segundo dedo
	van = usos(a)
	M.avanzar(1.6)
	revisar("…aunque toques con otro dedo", usos(a) >= van + 2, `{usos(a) - van} más`)
	quieto.soltar() M.avanzar(0.6)
	van = usos(a) M.avanzar(1.6)
	revisar("…y para al levantarlo", usos(a) == van)
	local uno, dos = M.dedo(a, 560, 150), M.dedo(a, 700, 200)
	M.avanzar(1) uno.soltar() M.avanzar(0.4) dos.soltar() M.avanzar(0.6)
	van = usos(a) M.avanzar(1.6)
	revisar("Con dos quietos, para al levantar los dos", usos(a) == van)
	quieto = M.dedo(a, 560, 150) M.avanzar(0.8)
	M.lanzarEn(a, function() M.servicios.UserInputService.WindowFocusReleased:FireAqui() end)
	M.avanzar(0.6) van = usos(a) M.avanzar(1.6)
	revisar("Al cambiar de aplicación también para", usos(a) == van)
	-- con mando: el gatillo apretado sigue golpeando aunque toques la pantalla
	local r2 = { KeyCode = M.Enum.KeyCode.ButtonR2, UserInputType = M.Enum.UserInputType.Gamepad1 }
	local function gatillo(tipo) M.lanzarEn(a, function() M.servicios.UserInputService[tipo]:FireAqui(r2, false) end) end
	gatillo("InputBegan") M.avanzar(1.2)
	otro = M.dedo(a, 700, 200) M.avanzar(0.1) otro.soltar()
	van = usos(a) M.avanzar(1.6)
	revisar("El gatillo apretado no se suelta por un toque en la pantalla", usos(a) >= van + 2, `{usos(a) - van} más`)
	gatillo("InputEnded") M.avanzar(0.6) van = usos(a) M.avanzar(1.6)
	revisar("…y para al soltarlo", usos(a) == van)
	-- esquivar con el menú abierto
	local rodo = ea.entidad.rueda
	M.pulsar(a, "Esquivar") M.avanzar(1)
	revisar("Se esquiva", ea.entidad.rueda > rodo)
	rodo = ea.entidad.rueda
	M.pulsar(a, "Menu") M.avanzar(0.6)
	M.pulsar(a, "Esquivar") M.avanzar(0.3)
	revisar("Con el menú abierto no", ea.entidad.rueda == rodo)
	local function abierto() local si = false M.lanzarEn(a, function() si = M.modulo("Players/Ana/PlayerScripts/Menu").abierto() end) return si end
	revisar("(sigue abierto)", abierto())
	-- la escena de sacar un arma cierra el menú
	local piedra = nil
	for _, x in M.workspace.Mapa:GetDescendants() do if x:GetAttribute("Escondida") == "Alba" and x:IsA("BasePart") then piedra = x end end
	M.lanzarEn("servidor", function() M.modulo("ReplicatedStorage/Compartido/Remotos").Efecto:FireClient(a, "sacar", { quien = a.UserId, familia = "Alba", rareza = 5, piedra = piedra }) end)
	M.avanzar(0.4)
	revisar("Al sacar un arma se cierra el menú: la escena se ve", not abierto())
	M.avanzar(11)
end
fin()
