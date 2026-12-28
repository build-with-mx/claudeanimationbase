-- La cortina de aura: cuándo se cierra la entrada de un jefe, quién la cruza, quién no puede salir y cuándo se abre. Y su canción.
-- PARTES: tipo=JefePiedra | tipo=JefeFaraon | tipo=JefeGuerra | tipo=JefeAlba | tipo=JefeAutomata | tipo=JefeFenix | tipo=JefeLeviatan | tipo=JefeDragon | tipo=JefeDios
local tipo = M.datos.tipo or "JefePiedra"
vestir(tipo)
M.ponerImagenes({ "FxCortina", "FxCortinaLengua", "FxCintaHaz", "FxCuadritos", "FxSombra", "FxHalo" })
-- su canción ya está compuesta: entrada, vuelta y parte furiosa
M.ponerCanciones({ tipo, "Victoria" })
fuente("ReplicatedStorage/Compartido/Partituras").fuente = `return \{ {tipo} = \{ dura = 100, bucle = \{ 10, 50 }, furia = \{ entra = 52, bucle = \{ 60, 95 } } }, Victoria = \{ dura = 6 } }`
M.iniciar(FUENTES)
M.avanzar(1)
local J, Cortinas = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Cortinas")
local Config, Canciones = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Canciones")
local info = Config.Enemigos[tipo]
local c, zona = info.jefe.cortina, info.jefe.zona
local radio = c.radio or 0
local lado = c.adentro:Cross(v3(0, 1, 0))
local ana, beto = M.entrar("Ana"), M.entrar("Beto")
for _, j in { ana, beto } do robot(j) end
M.avanzar(3)
for _, j in { ana, beto } do preparar(j, 40, { "Espada|6", "Rayo|6" }, 30, 2) end
local function jefe() return M.workspace.Enemigos:FindFirstChild(tipo) end
local function cerrada() return jefe() ~= nil and jefe():GetAttribute("Cortina") == true end
local function d(j) return Config.alInterior(c, raiz(j).Position) end
-- a tantos pasos de la cortina (negativo = afuera), y de lado
local function punto(cuanto, deLado) return c.en + c.adentro * (radio + cuanto) + lado * (deLado or 0) end
local function poner(j, cuanto, deLado, aEscondidas)
	local p = punto(cuanto, deLado)
	teletransportar(j, p.X, p.Z, aEscondidas)
	mirar(j, p + c.adentro)
	robots[j].destino = nil
end
local function suena() -- la canción que oye Ana
	local cual, fuerte = "", 0.05
	for _, s in M.servicios.SoundService:GetChildren() do
		if (s.Name == "Musica" or s.Name == "Musica2") and s.d.lado == ana and s.Volume > fuerte then cual, fuerte = s.SoundId, s.Volume end
	end
	return cual
end
local function bocina() -- la que suena
	for _, s in M.servicios.SoundService:GetChildren() do if s.d.lado == ana and s.SoundId == (Canciones.de(tipo)) and s.Volume > 0.05 then return s end end
	return nil
end
local function cancion(nombre) return (Canciones.de(nombre)) end
local function tela(j)
	for _, f in M.workspace:GetChildren() do if f.Name == "Cortina" and f.d.lado == j then return f end end
	return nil
end
local llegadas = {} -- las veces que le avisan a cada quien que quedó encerrado
local function salidas() -- los letreros para irse de aquí
	local r = {}
	for _, x in M.workspace.Mapa:GetDescendants() do
		if x:IsA("ProximityPrompt") and Config.dentro(zona, x.Parent.Position) and (x.ObjectText == "Las ruinas" or x.ObjectText == "El refugio") then table.insert(r, x) end
	end
	return r
end
local lejana = c.tarda > 0 -- a estas arenas no se entra caminando: se llega de viaje, ya adentro

-- ===== La puerta abierta =====
revisar("El jefe espera con la puerta abierta", jefe() ~= nil and not cerrada() and not Cortinas.cerrada(tipo))
revisar(if lejana then "Se puede uno regresar por donde llegó" else "Se entra caminando", if lejana then #salidas() == 1 and salidas()[1].Enabled else #salidas() == 0)
if not lejana then
	poner(ana, -14)
	M.avanzar(2)
	revisar("Desde afuera no se cierra", not cerrada())
	revisar("…y ya se ve el umbral", tela(ana) ~= nil and not tela(ana).Pared.CanCollide)
	robots[ana].destino, robots[ana].cerca = punto(30), 2
else
	poner(ana, 5)
end
local antes = jefe().Position
local va = 0
local avisa = nil -- cuándo le anuncian el primer ataque
M.lanzarEn(ana, function()
	M.servicios.ReplicatedStorage.Remotos.Efecto.OnClientEvent:Connect(function(que)
		if table.find({ "cuadro", "zona", "aviso", "onda", "rayo", "proyectil" }, que) then avisa = avisa or M.tiempo() end
	end)
end)
while not cerrada() and va < 6 do M.avanzar(1 / 30 - 1e-4) va += 1 / 30 end
local cerro = M.tiempo()
avisa = nil
print(string.format("   se cerró a los %.1f s, con ella %.1f adentro", va, d(ana)))
revisar("Al entrar se cierra", cerrada() and Cortinas.con(ana) == tipo and va < 5)
revisar("…y el jefe no se movió mientras estaba abierta", (jefe().Position - antes).Magnitude < 1)
revisar("…y arranca su canción en ese instante", suena() == cancion(tipo), suena())
revisar("…desde el principio, con su propia vuelta", bocina() ~= nil and bocina().Looped and bocina().PlaybackRegionsEnabled and bocina().LoopRegion.Min == 10 and bocina().LoopRegion.Max == 50 and bocina().TimePosition < 1)
local e = J.estado(ana)
revisar("La primera vez la cámara lo presenta: nadie le pega ni la mueve", e.quieto > M.tiempo() + 1.5)
for _, x in salidas() do revisar("El letrero de salida se apagó", not x.Enabled) end
robots[ana].destino = nil
M.avanzar(1.5)
revisar("…y queda bien adentro", d(ana) > 11, string.format("%.1f", d(ana)))
M.avanzar(1.3)
revisar("Su pared ya la detiene", tela(ana) ~= nil and tela(ana).Pared.CanCollide)
M.avanzar(0.6)
revisar("Al terminar la escena le da un respiro antes de atacar", not avisa or avisa - cerro > Config.Cortina.Escena + 0.9, avisa and string.format("avisa a los %.2f s", avisa - cerro) or "todavía no")
local pide = math.clamp(22 + (info.altura - 25) * 0.6, 22, 30) -- de los normales a los gigantes
revisar("La cámara se aleja lo que pide su tamaño", math.abs(ana.d.zoom - pide) < 0.1, `{ana.d.zoom}, pide {pide}`)
revisar("…y la de Beto, que está lejos, ni existe", tela(beto) == nil)
do -- la cámara lejos: la tela no puede quedar entre ella y tú
	local function clara() -- lo menos transparente que se ve de ella
		local menos = 1
		for _, x in tela(ana):GetDescendants() do
			local t = x.ClassName == "Beam" and x.Enabled ~= false and x.Transparency[1]
			for _, k in if type(t) == "table" then t elseif t then { { 0, t } } else {} do menos = math.min(menos, k[2]) end
		end
		return menos
	end
	local lejos = 2 * (c.radio or 0) + 11
	M.camaraDe[ana] = function(r) return M.CFrame.lookAt(punto(-lejos) + v3(0, 9, 0), r.Position + v3(0, 2, 0)) end
	M.avanzar(1)
	revisar("Con la cámara del otro lado, la tela se hace casi transparente", clara() > 0.5, string.format("%.2f", clara()))
	M.camaraDe[ana] = function(r) return M.CFrame.lookAt(r.Position + c.adentro * 16 + v3(0, 9, 0), r.Position + v3(0, 2, 0)) end
	M.avanzar(1)
	revisar("…y mirándola desde adentro se ve entera", clara() < 0.3, string.format("%.2f", clara()))
	M.camaraDe[ana] = nil
	M.avanzar(0.5)
end

-- ===== Nadie se sale =====
e.entidad.invulnerable = 1e9
poner(ana, -12, 0, true)
M.avanzar(0.3)
revisar("Si se sale con trampas…", d(ana) < 0)
M.avanzar(1)
revisar("…regresa adentro", d(ana) > 4 and cerrada(), string.format("%.1f", d(ana)))
poner(ana, 10)
M.avanzar(0.3)
e.energia, e.ultima.PasoVeloz = 200, nil
M.remoto(ana, "PasoVeloz", punto(-20) + v3(0, 3, 0))
M.avanzar(0.5)
revisar("El paso veloz no cruza la cortina", d(ana) > 1.5, string.format("%.1f", d(ana)))
e.energia, e.ultima.PasoVeloz = 200, nil
M.avanzar(0.5)
local estaba = d(ana)
M.remoto(ana, "PasoVeloz", punto(40) + v3(0, 3, 0))
M.avanzar(0.5)
revisar("…pero hacia adentro sirve igual", d(ana) > estaba + 8, string.format("%.1f → %.1f", estaba, d(ana)))

-- ===== Llega ayuda =====
if not lejana then
	J.estado(beto).entidad.invulnerable = 1e9
	poner(beto, -6)
	M.avanzar(0.3)
	robots[beto].destino, robots[beto].cerca = punto(20), 2
	M.avanzar(2.5)
	revisar("Quien viene a ayudar sí la cruza", d(beto) > 10 and Cortinas.con(beto) == tipo and cerrada(), string.format("%.1f", d(beto)))
	revisar("…sin escena que lo detenga", J.estado(beto).quieto <= M.tiempo())
else
	J.estado(beto).entidad.invulnerable = 1e9
	poner(beto, 6)
	M.avanzar(0.5)
	revisar("Quien llega a ayudar también queda adentro", Cortinas.con(beto) == tipo)
end

-- ===== Con permiso sí =====
J.llevar(J.estado(beto), M.CFrame.new(0, 4, 30))
M.avanzar(1.5)
revisar("La Piedra de Regreso sí te saca", Cortinas.con(beto) == nil and Config.dentro(Config.Pueblo, raiz(beto).Position))
revisar("…y la pelea sigue cerrada para quien se quedó", cerrada())
e.entidad.invulnerable = 0
hum(ana).Health = 0
M.avanzar(1)
revisar("Quien cae queda libre", Cortinas.con(ana) == nil)
M.avanzar(3.5)
revisar("Sin nadie adentro, se abre", not cerrada() and not Cortinas.cerrada(tipo))
for _, x in salidas() do revisar("…y vuelve su letrero de salida", x.Enabled) end
M.avanzar(4)
revisar("Quien cayó revive en el refugio, con la música de ahí", Config.dentro(Config.Pueblo, raiz(ana).Position) and suena() == cancion("Refugio"), suena())

-- ===== La segunda vez, y la victoria =====
e.entidad.invulnerable = 1e9
poner(ana, 9)
va = 0
while not cerrada() and va < 6 do M.avanzar(1 / 30 - 1e-4) va += 1 / 30 end
revisar("Al volver se cierra otra vez, ya sin escena", cerrada() and e.quieto <= M.tiempo())
M.avanzar(1)
jefe():SetAttribute("Fase", 2)
M.avanzar(0.6)
local b = bocina()
revisar("Si se enfurece, su canción se funde con la parte furiosa", suena() == cancion(tipo) and b.TimePosition == 52 and b.LoopRegion.Min == 60 and b.LoopRegion.Max == 95, b and `{b.Name} en {b.TimePosition}, volumen {b.Volume}`)
local x = nil
for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if m.tipo == tipo then x = m end end
x.entidad.cerrado = 0
x.vida = 1
local tope = 0
while jefe() and not jefe():GetAttribute("Caida") and tope < 12 do -- un golpe cualquiera lo termina
	x.entidad.quitarVida(5000, e.entidad, "Espada")
	M.avanzar(0.25)
	tope += 0.25
end
revisar("Al vencerlo se abre de inmediato", not Cortinas.cerrada(tipo) and Cortinas.con(ana) == nil)
M.avanzar(0.3)
local triunfo = false
for _, s in M.ultimosSonidos do triunfo = triunfo or `rbxassetid://{s.id}` == cancion("Victoria") end
revisar("…y suena la tonada de la victoria", triunfo)
revisar("…y a ella ya no la detiene nada", tela(ana) == nil or not tela(ana).Pared.CanCollide)
M.avanzar(2.5)
revisar("…y la tela desaparece", tela(ana) == nil)
revisar("…y vuelve la música de las ruinas", suena() == cancion("Ruinas"), suena())
fin()
