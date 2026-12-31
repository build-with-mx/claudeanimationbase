-- La pestaña de pruebas dentro de Studio: todo a la mano. (En el juego publicado, sólo para quien lo hizo: pruebas/dueno.luau.)
M.studio = true
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Habilidades = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local a = M.entrar("Ana") robot(a) M.avanzar(3)
local e = J.estado(a)
local function p() return e.partida end
local function enMano() local t = a.Character and a.Character:FindFirstChildOfClass("Tool") return t and t.Name or "" end
local function abrir() M.pulsar(a, "Menu") M.avanzar(0.4) return M.tocarNombre(a, "Pruebas") end

revisar("En Studio el menú trae la pestaña Pruebas", abrir())
M.avanzar(0.4)
-- cada reliquia, tocando los botones como lo haría una persona
local bien, malas = 0, {}
for _, f in Habilidades.Orden do
	local x = Habilidades.Familias[f]
	if not a.PlayerGui.Reliquias.Enabled then M.avanzar(1) end
	M.tocarNombre(a, "Medida_" .. f) M.avanzar(0.15)
	M.tocarNombre(a, `Dame {x.corto} así`) M.avanzar(0.5)
	local lleva = if x.tipo == "arma" then p().arma else p().poder
	if lleva == f and p().reliquias[f] == 9 and p().abiertos[f] == 4 and table.concat(p().reworks[f]) == "2222" and string.find(enMano(), x.corto, 1, true) then bien += 1 else table.insert(malas, f) end
	abrir() M.avanzar(0.3)
end
revisar("Cada botón entrega su reliquia en su forma final, con todo abierto y en la mano", bien == #Habilidades.Orden, table.concat(malas, ","))
local cuenta = contarUsos()
for _, f in Habilidades.Orden do
	M.remoto(a, "Probar", "reliquia", f, 8, 50, 2) M.avanzar(0.4)
	for i = 1, 4 do
		e.energia = 1000
		M.remoto(a, "Usar", f, i, a.Character.HumanoidRootPart.Position + v3(0, 0, -12)) M.avanzar(1.2)
	end
end
revisar("Todos los ataques se pueden lanzar", cuenta(a) == 4 * #Habilidades.Orden, cuenta(a))

M.remoto(a, "Probar", "reliquia", "Hielo", 8, 10, 2) M.avanzar(0.3)
revisar("Respeta los niveles de su paso: en el 8, con nivel 10, abre 2 y no despierta nada", p().abiertos.Hielo == 2 and table.concat(p().reworks.Hielo) == "0000" and atr(a, "RelHielo") == 10)
M.remoto(a, "Probar", "reliquia", "Hielo", 1, 20, 2) M.avanzar(0.3)
revisar("En el paso 1 con nivel 20: 4 ataques, Rework I en todos y II en el primero", p().abiertos.Hielo == 4 and table.concat(p().reworks.Hielo) == "2111")

-- viajes
local lejos = {}
for _, l in { "Refugio", "Altar", "Ruinas", "Roja", "JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios", "Alba", "Arco", "Guadana", "Punos", "Tridente", "Elevador", "Pluma", "Marea", "Campana", "Sellos" } do
	e.entidad.invulnerable = 1e9
	M.remoto(a, "Probar", "ir", l) M.avanzar(0.2)
	local pos = a.Character.HumanoidRootPart.Position
	local z = Config.Enemigos[l] and Config.Enemigos[l].jefe.zona
	local bueno = if z then Config.dentro(z, pos) elseif l == "Refugio" or l == "Altar" then Config.dentro(Config.Pueblo, pos) elseif l == "Ruinas" then Config.dentro(Config.Ruinas, pos) elseif l == "Roja" then Config.dentro(Config.ZonaRoja, pos) else false
	if l == "Elevador" then bueno = (M.workspace.Mapa.BajadaFundicion.Position - pos).Magnitude < 20 end
	if l == "Pluma" then bueno = (M.workspace.Mapa.SubidaNido.Position - pos).Magnitude < 20 end
	if l == "Marea" then bueno = (M.workspace.Mapa.BajadaAbismo.Position - pos).Magnitude < 24 end
	if l == "Campana" then bueno = (M.workspace.Mapa.CampanaDormida.Position - pos).Magnitude < 24 end
	if l == "Sellos" then bueno = (M.workspace.Mapa.OchoSellos.Position - pos).Magnitude < 28 end
	for _, x in M.workspace.Mapa:GetChildren() do
		if x:GetAttribute("Escondida") == l then bueno = (x.Position - pos).Magnitude < Config.Jalar.Radio - 3 end
	end
	for _, x in M.workspace.Mapa:GetDescendants() do -- que no aparezca dentro de una pared
		if x:IsA("BasePart") and x.CanCollide then
			local q, s = x.CFrame:PointToObjectSpace(v3(pos.X, 3, pos.Z)), x.Size
			if math.abs(q.X) < s.X / 2 + 1 and math.abs(q.Y) < s.Y / 2 + 1 and math.abs(q.Z) < s.Z / 2 + 1 then bueno = false print("   choca con", x.Name, l) end
		end
	end
	if not bueno then table.insert(lejos, l) end
	M.avanzar(2.4)
	if (a.Character.HumanoidRootPart.Position - pos).Magnitude > 60 then table.insert(lejos, l .. " (lo regresó)") end
end
revisar("Los viajes llegan y el vigilante de trampas no lo regresa", #lejos == 0, table.concat(lejos, ","))

-- ayudas
M.remoto(a, "Probar", "nivel") M.avanzar(0.2)
revisar("Nivel 50 con todos sus puntos", p().nivel == 50 and p().puntos == 49 * Config.PuntosPorNivel)
local antes = p().monedas
M.remoto(a, "Probar", "monedas") M.avanzar(0.2)
revisar("Monedas y esencias", p().monedas == antes + 5000 and p().esencias >= 20)
local tenia = p().consumibles.PocionVida -- en los viajes pudo tocar el cofre del refugio
M.remoto(a, "Probar", "objetos") M.avanzar(0.2)
revisar("Cinco objetos más de cada uno", p().consumibles.PocionVida == tenia + 5 and p().consumibles.PiedraRegreso >= 5, `{p().consumibles.PocionVida} pociones, tenía {tenia}`)
M.remoto(a, "Probar", "equipo") M.avanzar(0.2)
local piezas = 0 for _ in p().equipo do piezas += 1 end
revisar("Todas las piezas de equipo, ya puesto", piezas == 3 * #Config.OrdenJefes and p().puesto.espalda ~= "")
M.remoto(a, "Probar", "reliquia", "Guadana", 6, 50, 0) M.avanzar(0.3)
M.remoto(a, "Probar", "escondidas") M.avanzar(0.3)
local listas = true
for _, id in Config.OrdenEscondidas do
	listas = listas and p().reliquias[id] == nil
	for _, r in Config.Escondidas[id].requisitos do listas = listas and (Config.cumple(a, r)) end
end
revisar("Armas escondidas: cumple todo y vuelven a su piedra", listas and p().arma == "Espada" and string.find(enMano(), "Espada") ~= nil)
-- la misión no se queda pidiendo algo que ya está hecho
p().mision, p().avance = mision("subir"), 0
M.remoto(a, "Probar", "reliquia", "Lanza", 1, 9, 0) M.avanzar(0.3)
M.remoto(a, "Probar", "reliquia", "Fuego", 1, 9, 0) M.avanzar(0.3)
revisar("Las ayudas también cumplen la misión que toca", cumplio(a, "subir"), Config.Misiones[p().mision].id)
M.remoto(a, "Probar", "ir", "Alba") M.avanzar(0.4)
for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("Escondida") == "Alba" then M.letrero(a, x) end end
M.avanzar(0.6)
revisar("Y se puede empezar a jalar enseguida", atr(a, "Jalando") == "Alba")
M.remoto(a, "Jalar", false) M.avanzar(0.3)

-- no morir
M.remoto(a, "Probar", "inmortal") M.avanzar(0.8)
local vida = a.Character.Humanoid.Health
M.remoto(a, "Probar", "ir", "JefeGuerra") e.entidad.invulnerable = 0 M.avanzar(14)
revisar("Con «No puedo morir» el jefe no te quita vida", a.Character.Humanoid.Health >= vida and atr(a, "Inmortal") == true, a.Character.Humanoid.Health)
-- jefes de vuelta
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local function vivos(tipo) local n = 0 for _, m in Enemigos.lista() do if m.tipo == tipo then n += 1 end end return n end
for _, m in table.clone(Enemigos.lista()) do if m.tipo == "JefeGuerra" then M.lanzarEn("servidor", function() m.entidad.quitarVida(1e9, e.entidad, "Fuego") end) end end
M.avanzar(1)
revisar("El jefe cae", vivos("JefeGuerra") == 0)
M.remoto(a, "Probar", "jefes") M.avanzar(0.3)
revisar("Los jefes vuelven al pedirlo", vivos("JefeGuerra") == 1)
M.remoto(a, "Probar", "mitad") M.avanzar(4.5)
local fases = {}
for _, m in Enemigos.lista() do if m.info.jefe then fases[m.tipo] = m.fase end end
revisar("«Jefe a media vida» transforma al de esta arena y a ningún otro", fases.JefeGuerra == 2 and fases.JefePiedra ~= 2 and fases.JefeFaraon ~= 2, `{fases.JefeGuerra} {fases.JefePiedra} {fases.JefeFaraon}`)
M.avanzar(Config.Enemigos.JefeGuerra.reaparece + 5)
revisar("Y no se duplican cuando tocaba su regreso", vivos("JefeGuerra") == 1, vivos("JefeGuerra"))
M.remoto(a, "Probar", "inmortal") M.avanzar(0.3)
revisar("Se puede apagar", atr(a, "Inmortal") == false)
-- victoria y muerte
M.remoto(a, "Probar", "ir", "Refugio") M.avanzar(0.3)
M.remoto(a, "Probar", "victoria") M.avanzar(0.5)
local muertes, caidas = 0, {}
for _, f in { "Hielo", "Espada", "Cosmos" } do
	M.remoto(a, "Probar", "muerte", f) M.avanzar(0.3)
	if a.Character.Humanoid.Health == 0 then muertes += 1 end
	M.avanzar(Config.Jugador.Reaparece + 1.5)
	if a.Character.Humanoid.Health > 0 then table.insert(caidas, f) end
end
revisar("Muere con la animación elegida y vuelve a aparecer", muertes == 3 and #caidas == 3, muertes .. "/" .. #caidas)
-- runas: un toque sube un nivel y el otro botón las quita
abrir() M.avanzar(0.3) M.tocarNombre(a, "Runa de Roca") M.avanzar(0.3) M.tocarNombre(a, "Runa de Roca I") M.avanzar(0.3)
revisar("El botón de cada runa la da y la sube", p().runas.JefePiedra == 2, p().runas.JefePiedra)
M.tocarNombre(a, "Quitar mis runas") M.avanzar(0.3)
revisar("El otro las quita todas", next(p().runas) == nil and atr(a, "Runa_JefePiedra") == 0)
M.pulsar(a, "Menu") M.avanzar(0.3)
-- cofres y de cero
p().cofres.elegido = 1 a:SetAttribute("Cofre_elegido", 1)
M.remoto(a, "Probar", "cofres") M.avanzar(0.2)
revisar("Cofres llenos otra vez", next(p().cofres) == nil and atr(a, "Cofre_elegido") == nil)
M.remoto(a, "Probar", "cero") M.avanzar(3)
local cero = p().nivel
M.remoto(a, "Probar", "escondidas") M.avanzar(0.3)
local pide = 1 -- el nivel más alto que pide un arma escondida
for _, x in Config.Escondidas do for _, q in x.requisitos do if q.atributo == "Nivel" then pide = math.max(pide, q.valor) end end end
revisar("«Cumplir requisitos» también da los puntos de esos niveles", cero == 1 and pide >= 22 and p().nivel == pide and p().puntos == (pide - 1) * Config.PuntosPorNivel, `nivel {p().nivel}, {p().puntos} puntos`)
M.remoto(a, "Probar", "cero") M.avanzar(3)
revisar("Empezar de cero", p().nivel == 1 and p().monedas == 0 and p().poder == "" and p().reliquias.Espada == 1 and p().reliquias.Fuego == nil and a.Character.Humanoid.Health == 100 and string.find(enMano(), "Espada") ~= nil and a.leaderstats.Nivel.Value == 1)
-- basura
for _, x in { "nada", "", 5, {}, 0 / 0 } do M.remoto(a, "Probar", x) M.avanzar(0.12) end
for _, x in { { "reliquia", "Nada", 1, 1, 1 }, { "reliquia", 5 }, { "reliquia", "Fuego", 0 / 0, math.huge, -5 }, { "reliquia", "Fuego", "a", {}, "x" }, { "ir", "Luna" }, { "ir", {} }, { "muerte", "Nada" }, { "muerte" } } do
	M.remoto(a, "Probar", table.unpack(x)) M.avanzar(0.12)
end
revisar("Datos raros no rompen nada", p().reliquias.Fuego == 1 and atr(a, "RelFuego") == 1 and a.Character.Humanoid.Health > 0)
fin()
