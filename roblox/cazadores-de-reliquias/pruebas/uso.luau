-- Un arma o un poder sólo sube de nivel si lo usas: ni por llevarlo puesto, ni con monedas, premios o nivel de jugador.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(4)
local ea, eb = J.estado(a), J.estado(b)
ea.entidad.invulnerable = 1e9
M.lanzarEn("servidor", function() for _, f in { "Fuego", "Hielo", "Lanza" } do J.darObjeto(a, f, 1, "p") end end) M.avanzar(0.3)
ponerPoder(a, "Fuego") M.avanzar(0.3)
local function exp(e, f) return (e.partida.experiencia[f] or 0) + (e.sueltos[f] or 0) end
local function casi(x, y) return math.abs(x - y) < 1e-6 end
local function golpe(victima, de, familia, dano, rareza) M.lanzarEn("servidor", function() Combate.golpear(de, victima, dano, { familia = familia, rareza = rareza or 1, fuerza = 1 }) end) end
local function centinela() for _, m in Enemigos.lista() do if m.tipo == "Centinela" and m.vida == m.vidaMax then return m end end end
local info = Config.Enemigos.Centinela
local premio = info.exp * Config.Reliquia.ExpPorVictoria

-- con los botones de verdad
teletransportar(a, 0, -100) M.avanzar(1.5)
local x = enemigoCerca(raiz(a).Position)
for i = 0, 11 do -- a 12 pasos de él, donde nada estorbe
	local va = M.CFrame.Angles(0, i * math.pi / 6, 0):VectorToWorldSpace(v3(0, 0, 12))
	if not Combate.pared(x.Position, va.Unit, 13, true) then
		teletransportar(a, x.Position.X + va.X, x.Position.Z + va.Z)
		break
	end
end
mirar(a, x.Position) M.avanzar(0.2)
local function quitada() local t = 0 for _, m in M.workspace.Enemigos:GetChildren() do t += m:GetAttribute("VidaMax") - m:GetAttribute("Vida") end return t end -- van en grupo: un tajo alcanza a varios
local function barrita() -- color de la experiencia de lo que lleva en la mano
	for _, t in a.PlayerGui.Reliquias:GetDescendants() do
		if t.ClassName == "TextLabel" and string.find(t.Text, "Fuego", 1, true) and string.find(t.Text, " Nv ", 1, true) then
			for _, m in t.Parent:GetChildren() do
				local r = m:IsA("Frame") and m.Size.Y.Offset == 6 and m:FindFirstChildOfClass("Frame")
				local c = r and r.BackgroundColor3
				if c then return string.format("%.2f %.2f %.2f", c.R, c.G, c.B) end
			end
		end
	end
end
M.remoto(a, "Equipar", "Fuego") M.avanzar(1)
local color = barrita()
for _ = 1, 4 do
	if atr(a, "RelExpFuego") > 0 then break end
	mirar(a, x.Position) atacar(a, 1, "poder") M.avanzar(0.6, function() return atr(a, "RelExpFuego") > 0 end)
end
M.avanzar(0.06)
revisar("Al aprender, la barrita de tu reliquia brilla", color ~= nil and barrita() ~= color, `{color} → {barrita()}`)
M.avanzar(1)
revisar("…y vuelve a su color", barrita() == color)
local hecho = quitada()
revisar("Pegar con el poder sube al poder y no a la espada", hecho > 0 and casi(exp(ea, "Fuego"), hecho * Config.Reliquia.ExpPorDano) and exp(ea, "Espada") == 0, `{hecho} de daño: fuego {exp(ea, "Fuego")}, espada {exp(ea, "Espada")}`)

-- vencer sólo con una cosa: la otra no aprende aunque la lleves
local fuego = exp(ea, "Fuego")
golpe(centinela().entidad, ea.entidad, "Espada", 1e4) M.avanzar(0.1)
revisar("Vencer sólo con la espada no sube el poder que llevas", casi(exp(ea, "Espada"), info.vida * Config.Reliquia.ExpPorDano + premio) and exp(ea, "Fuego") == fuego, `espada {exp(ea, "Espada")}, fuego {exp(ea, "Fuego")}`)
local espada = exp(ea, "Espada")
golpe(centinela().entidad, ea.entidad, "Fuego", 1e4) M.avanzar(0.1)
revisar("Vencer sólo con el poder no sube la espada", exp(ea, "Espada") == espada and casi(exp(ea, "Fuego"), fuego + info.vida * Config.Reliquia.ExpPorDano + premio))
revisar("Lo que tienes guardado tampoco sube", exp(ea, "Hielo") == 0 and exp(ea, "Lanza") == 0)

-- con las dos: cada una según la vida que quitó
espada, fuego = exp(ea, "Espada"), exp(ea, "Fuego")
local m = centinela()
golpe(m.entidad, ea.entidad, "Fuego", 30)
local quito = m.vidaMax - m.vida
golpe(m.entidad, ea.entidad, "Espada", 1e4) M.avanzar(0.1)
local parte = quito / info.vida
revisar("Con las dos se reparte según lo que hizo cada una", quito > 0 and casi(exp(ea, "Fuego") - fuego, quito * Config.Reliquia.ExpPorDano + premio * parte) and casi(exp(ea, "Espada") - espada, (info.vida - quito) * Config.Reliquia.ExpPorDano + premio * (1 - parte)), string.format("fuego quitó %d%%", parte * 100))

-- las brasas de un arma infernal cuentan para el arma que las encendió, no para el poder de fuego
M.lanzarEn("servidor", function() J.darObjeto(a, "Guadana", 1, "p") end) M.avanzar(0.3)
local guadana
guadana, fuego = exp(ea, "Guadana"), exp(ea, "Fuego")
m = centinela()
golpe(m.entidad, ea.entidad, "Guadana", 10, 8)
local tras = exp(ea, "Guadana")
M.avanzar(3.5)
revisar("Las brasas de una guadaña infernal suben a la guadaña", tras > guadana and exp(ea, "Guadana") > tras and exp(ea, "Fuego") == fuego, `{tras - guadana} del golpe y {exp(ea, "Guadana") - tras} de las brasas`)

-- monedas, premios, cofres y nivel de jugador no suben reliquias
espada, fuego = exp(ea, "Espada"), exp(ea, "Fuego")
ea.partida.monedas, ea.partida.esencias = 1e5, 50
teletransportar(a, 40, 0) M.avanzar(0.6)
for _, que in { 0, 1, 2, 3, 4 } do M.remoto(a, "Mejorar", "Fuego", que) M.avanzar(0.3) end
revisar("Con monedas y esencias no se sube nada", ea.partida.monedas == 1e5 and ea.partida.esencias == 50 and exp(ea, "Fuego") == fuego and atr(a, "ReworkFuego") == "0000", ea.partida.monedas)
M.lanzarEn("servidor", function() J.darExp(a, 1e5) J.darObjeto(a, "Fuego", 1, "p") J.darObjeto(a, "Fuego", 6, "p") end) M.avanzar(0.3)
revisar("Ni subiendo tú de nivel, ni con repetidas o más raras", ea.partida.nivel > 5 and ea.partida.reliquias.Fuego == 6 and exp(ea, "Fuego") == fuego and exp(ea, "Espada") == espada)
abrirCofre(a, "elegido") M.avanzar(0.3)
revisar("Ni abriendo cofres", exp(ea, "Fuego") == fuego and exp(ea, "Espada") == espada)

-- el nivel pega más fuerte
local fuerzas, original = {}, Combate.ejecutar
Combate.ejecutar = function(ent, familia, i, rareza, fuerza, ...) table.insert(fuerzas, fuerza) return original(ent, familia, i, rareza, fuerza, ...) end
teletransportar(a, 0, -100) M.avanzar(1)
for _, nivel in { 1, 11, 50 } do
	ea.partida.experiencia.Espada = Config.expHasta(nivel)
	M.remoto(a, "Usar", "Espada", 1, v3(0, 0, -200)) M.avanzar(1)
end
revisar("Cada nivel de la reliquia da +1% de daño", #fuerzas == 3 and casi(fuerzas[1], 1) and casi(fuerzas[2], 1.1) and casi(fuerzas[3], 1.49), table.concat(fuerzas, " / "))

-- entre jugadores, igual
ea.entidad.invulnerable = 0
ea.partida.atributos.Vida = 0
M.lanzarEn("servidor", function() J.ajustarVida(ea) J.darObjeto(b, "Rayo", 1, "p") end)
teletransportar(a, -40, 165) teletransportar(b, -40, 158) M.avanzar(3)
golpe(ea.entidad, eb.entidad, "Espada", 40)
local antes = exp(eb, "Espada")
revisar("(la pelea empezó)", antes > 0 and exp(eb, "Rayo") == 0)
M.avanzar(12) -- otra pelea: la espada ya no cuenta
hum(a).Health = hum(a).MaxHealth
local maximo = hum(a).MaxHealth
golpe(ea.entidad, eb.entidad, "Rayo", 1e4) M.avanzar(0.5)
revisar("Vencer a otro jugador con el poder sube sólo al poder", casi(exp(eb, "Rayo"), maximo * Config.Reliquia.ExpPorDano + Config.Reliquia.ExpPorJugador) and exp(eb, "Espada") == antes, `rayo {exp(eb, "Rayo")}, espada {exp(eb, "Espada")}`)

-- y el menú lo explica, sin botón para pagar
M.avanzar(6)
teletransportar(a, 40, 0) M.avanzar(1)
M.pulsar(a, "Menu") M.avanzar(0.3) M.tocarNombre(a, "Reliquias") M.avanzar(0.3) M.tocarNombre(a, "Ayuda") M.avanzar(0.3)
local dice, paga = false, false
for _, t in a.PlayerGui.Menu:GetDescendants() do
	if t.ClassName == "TextLabel" or t.ClassName == "TextButton" then
		dice = dice or string.find(t.Text, "sube de nivel SÓLO si lo usas", 1, true) ~= nil
		paga = paga or string.find(string.lower(t.Text), "subir", 1, true) ~= nil
	end
end
revisar("El menú lo explica y no ofrece subir con monedas", dice and not paga)
fin()
