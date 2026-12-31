-- Reglas puras, mapa y pantalla. Aquí Roblox no contesta cuando se le piden los cuerpos: los enemigos salen con el de bloques.
M.sinCuerpos = true
M.iniciar(FUENTES)
M.avanzar(1)
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Datos = M.modulo("ServerScriptService/Juego/Datos")
for nombre, t in Botin.Tablas do
	local s = 0
	for _, p in t do s += p end
	revisar("La tabla " .. nombre .. " suma 100 y tiene 8 rarezas", math.abs(s - 100) < 1e-9 and #t == 8, s)
end
local n, cuenta = 400000, {}
for _ = 1, n do local r = Botin.sortear("JefePiedra", math.random()) cuenta[r] = (cuenta[r] or 0) + 1 end
local bien = cuenta[1] == nil
local salio = {}
for i = 2, 8 do
	local p, r = Botin.Tablas.JefePiedra[i] / 100, (cuenta[i] or 0) / n
	bien = bien and math.abs(r - p) < 5 * math.sqrt(p * (1 - p) / n) -- cinco desviaciones: por pura suerte fallaría una vez en 250 mil
	table.insert(salio, string.format("%.3f de %.3f", r * 100, p * 100))
end
revisar("Lo que sale coincide con los porcentajes mostrados (400 mil sorteos)", bien, table.concat(salio, " · "))
revisar("Sorteo en los extremos", Botin.sortear("Infernal", 0) == 2 and Botin.sortear("Comun", 0.99999999) == 8)
local total = 0
for f, x in Hab.Familias do
	total += #x.habilidades
	local a, b = Hab.Familias[x.fuerteContra or ""], Hab.Familias[x.debilContra or ""]
	revisar(f .. ": 4 habilidades y ventajas que cuadran", #x.habilidades == 4 and (if x.origen == "pase" then a == nil and b == nil else a and b and a.debilContra == f and b.fuerteContra == f and a.tipo == x.tipo))
end
-- daño por segundo en papel (sin suerte de por medio): entre jugadores, lo que se compra no puede pegar más que lo que se gana
local porSegundo, sumas, cuantas = {}, { arma = 0, poder = 0 }, { arma = 0, poder = 0 }
for f, x in Hab.Familias do
	porSegundo[f] = 0
	for _, h in x.habilidades do porSegundo[f] += h.dano * (h.golpes or 1) / h.espera end
	sumas[x.tipo] += porSegundo[f]
	cuantas[x.tipo] += 1
end
for f, x in Hab.Familias do
	if x.origen == "pase" then
		local r = porSegundo[f] / (sumas[x.tipo] / cuantas[x.tipo])
		revisar(f .. " (de pago) no pega más que el promedio entre jugadores", r <= 1, string.format("%.0f%%", r * 100))
	end
end
local deMas = 0
for f, m in Config.PegaMas do deMas += if Hab.Familias[f] and Hab.Familias[f].origen == "pase" and m > 1 and m <= 1.35 then 1 else -99 end
revisar("Contra enemigos, los de pago (y sólo ellos) pegan de más", deMas == #Config.OrdenPases, deMas)
revisar("Cuatro ataques por reliquia, y casi tantas armas como poderes", total == 4 * #Hab.Orden and math.abs(cuantas.arma - cuantas.poder) <= 2, `{total} ataques de {#Hab.Orden} reliquias`)
local poses = {}
for f, x in Hab.Familias do for i, h in x.habilidades do if not h.pose then table.insert(poses, f .. i) end end end
revisar("Cada ataque tiene su animación", #poses == 0, table.concat(poses, " "))

-- lo que Roblox pone mal de fábrica si el archivo del lugar no lo dice
local sv = M.servicios
revisar("El lugar tiene sombras, chat nuevo y cámara con tope", sv.Lighting.GlobalShadows and sv.Lighting.LightingStyle == M.Enum.LightingStyle.Realistic and sv.TextChatService.ChatVersion == M.Enum.ChatVersion.TextChatService and sv.StarterPlayer.CameraMaxZoomDistance <= 100)
revisar("El lugar no activa el bloqueo de cámara con Shift (esa tecla esquiva) ni aparece a nadie antes de tiempo", sv.StarterPlayer.EnableMouseLockOption == false and sv.Players.CharacterAutoLoads == false)

-- niveles de reliquia: desbloqueos, reworks y su aspecto
revisar("Nivel de reliquia: 1 al empezar y 50 al tope", Config.nivelReliquia(0) == 1 and Config.nivelReliquia(1e9) == 50 and Config.nivelReliquia(Config.expHasta(9)) == 9 and Config.nivelReliquia(Config.expHasta(9) - 1) == 8)
revisar("Reworks en cifras", Config.reworkDe("0120", 3) == 2 and Config.reworkDe(nil, 1) == 0 and Config.despertar("0000") == 0 and Config.despertar("0100") == 1 and Config.despertar("2220") == 2)

local nivel20 = Config.expHasta(20)
local basura = Datos.normalizar({
	nivel = 0 / 0, exp = -5, monedas = "hola", atributos = { Vida = 9999 }, reliquias = { Espada = 9, Hack = 1, Fuego = 3, Dragon = 2 }, arma = "Fuego", poder = "Sombra", mision = 99,
	experiencia = { Fuego = nivel20, Espada = 1 / 0 }, reworks = { Fuego = { 2, 2, 2, 2 }, Espada = { 1, 1, 1, 1 }, Hielo = "x" }, abiertos = { Espada = 99, Fuego = 0 / 0, Lanza = "4" }, equipo = { ["cabeza|JefePiedra"] = true, ["cabeza|Hack"] = true },
	puesto = { cabeza = "JefePiedra", espalda = "JefeGuerra" }, ajustes = { meme = "hackeado", musica = false }, proximoCambio = 9e18,
})
local rf = table.concat(basura.reworks.Fuego)
revisar("Una partida dañada se repara", basura.nivel == 1 and basura.monedas == 0 and basura.atributos.Vida == 0 and basura.reliquias.Fuego == 3 and basura.reliquias.Hack == nil and basura.arma == "Espada" and basura.poder == "" and basura.mision == #Config.Misiones, `espada {basura.reliquias.Espada}`)
revisar("Los reworks guardados sólo valen con el nivel que piden", rf == "2111" and table.concat(basura.reworks.Espada) == "0000", rf)
revisar("Los ataques abiertos también", basura.abiertos.Espada == 1 and basura.abiertos.Fuego == 4 and basura.abiertos.Lanza == 1, `{basura.abiertos.Espada} {basura.abiertos.Fuego} {basura.abiertos.Lanza}`)
revisar("Equipo y ajustes dañados se reparan", basura.equipo["cabeza|JefePiedra"] and not basura.equipo["cabeza|Hack"] and basura.puesto.cabeza == "JefePiedra" and basura.puesto.espalda == "" and basura.ajustes.meme == "sorpresa" and basura.ajustes.musica == false)
revisar("La espera del altar no puede quedar eterna", basura.proximoCambio <= M.HORA0 + M.tiempo() + Config.Altar.Espera + 1)

-- los avisos rojos de los jefes se dibujan a 0.42: ningún piso de sus arenas puede taparlos
local tapan = {}
for _, tipo in Config.OrdenJefes do
	local z = Config.Enemigos[tipo].jefe.zona
	local medio = v3((z.x0 + z.x1) / 2, 0, (z.z0 + z.z1) / 2)
	for _, c in M.workspace.Mapa:GetDescendants() do
		if c:IsA("BasePart") and c.Transparency < 1 and (v3(c.Position.X, 0, c.Position.Z) - medio).Magnitude < 62 then
			local s = c.CFrame:VectorToObjectSpace(v3(0, 1, 0))
			local alto = math.abs(s.X) * c.Size.X + math.abs(s.Y) * c.Size.Y + math.abs(s.Z) * c.Size.Z
			local arriba = c.Position.Y + alto / 2
			if alto < 1 and arriba > 0.345 and arriba < 1 and c.Size.X * c.Size.Y * c.Size.Z / alto > 20 then table.insert(tapan, `{c.Name} {arriba}`) end
		end
	end
end
revisar("El piso de las arenas no tapa los avisos de los jefes", #tapan == 0, table.concat(tapan, ", "))

-- mapa: nada tapa la aparición, los cofres ni los enemigos
local partes, mal = 0, {}
local puntos = { { "aparición", v3(0, 3, 40) } }
for _, c in M.workspace.Mapa:GetDescendants() do
	if c:IsA("BasePart") then partes += 1 end
	if c:GetAttribute("CofreId") then table.insert(puntos, { c:GetAttribute("CofreId"), (c.CFrame * M.CFrame.new(0, 1.5, -7)).Position }) end
end
for _, e in M.workspace.Enemigos:GetChildren() do table.insert(puntos, { e.Name, v3(e.Position.X, 3, e.Position.Z) }) end
for _, p in puntos do
	for _, c in M.workspace.Mapa:GetDescendants() do
		if c:IsA("BasePart") and c.CanCollide then
			local l = c.CFrame:PointToObjectSpace(p[2])
			local s = c.Size
			if math.abs(l.X) < s.X / 2 + 1 and math.abs(l.Y) < s.Y / 2 and math.abs(l.Z) < s.Z / 2 + 1 then table.insert(mal, p[1] .. " en " .. c.Name) end
		end
	end
end
revisar("Nada tapa apariciones, cofres ni enemigos", #mal == 0, table.concat(mal, "; "))
revisar("Piezas del mapa razonables para celular", partes < 5100, partes) -- con 4633, en un celular de verdad: 59 cuadros por segundo

-- pantalla: entra un jugador y abre todas las pestañas
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
revisar("Aparece con vida y espada", vivo(j) and atr(j, "Arma") == "Espada|1" and hum(j).Health == 100)
revisar("Lleva el arma en la mano", j.Character:FindFirstChild("EnMano") ~= nil)
-- cada quien dibuja a los enemigos: su cuerpo tiene que estar donde está el enemigo, aunque quede lejísimos
local function sueltos()
	local mal, cuantos = {}, 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, m in f:GetChildren() do
				local tipo = m.ClassName == "Model" and string.match(m.Name, "^Cuerpo(.+)")
				if tipo then
					cuantos += 1
					for _, x in m:GetDescendants() do
						local cerca = 1e9
						if x:IsA("BasePart") then
							for _, e in M.workspace.Enemigos:GetChildren() do
								if e.Name == tipo then cerca = math.min(cerca, (e.Position - x.Position).Magnitude) end
							end
							if cerca > Config.Enemigos[tipo].altura * 2 + 6 then table.insert(mal, `{tipo} a {math.floor(cerca)}`) break end
						end
					end
				end
			end
		end
	end
	return mal, cuantos
end
local mal2, cuantos = sueltos()
revisar("Desde el refugio sólo se dibuja a los enemigos que alcanzas a ver", #mal2 == 0 and cuantos < 7 and #M.workspace.Enemigos:GetChildren() > 40, `{cuantos} cuerpos; {table.concat(mal2, ", ")}`)
do -- y cuando un jefe vuelve a aparecer lejos de ti
	local Enemigos, J = M.modulo("ServerScriptService/Juego/Enemigos"), M.modulo("ServerScriptService/Juego/Jugadores")
	for _, m in table.clone(Enemigos.lista()) do
		if m.tipo == "JefeGuerra" then M.lanzarEn("servidor", function() m.entidad.quitarVida(1e9, J.estado(j).entidad, "Espada") end) end
	end
	M.avanzar(2)
	local sin = M.workspace.Enemigos:FindFirstChild("JefeGuerra") == nil
	M.avanzar(Config.Enemigos.JefeGuerra.reaparece + 2)
	local m3 = sueltos()
	revisar("…tampoco al reaparecer un jefe", sin and M.workspace.Enemigos:FindFirstChild("JefeGuerra") ~= nil and #m3 == 0, table.concat(m3, ", "))
end
do -- al acercarse, los de cada campamento salen en su lugar: completos de cerca y sin los detalles finos de lejos
	local antes = raiz(j).Position
	teletransportar(j, 0, -250) M.avanzar(1.5)
	local m4, n = sueltos()
	local ojo, cerca = nil, 0
	M.lanzarEn(j, function() ojo = M.workspace.CurrentCamera.CFrame.Position end)
	for _, e in M.workspace.Enemigos:GetChildren() do if (e.Position - ojo).Magnitude < 145 then cerca += 1 end end
	local completos, simples, raros = 0, 0, 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, m in f:GetChildren() do
				local tipo = m.ClassName == "Model" and string.match(m.Name, "^Cuerpo(.+)")
				if tipo and not Config.Enemigos[tipo].jefe then
					local p = m:FindFirstChildWhichIsA("BasePart")
					local d = (p.Position - ojo).Magnitude
					if m:FindFirstChild("Detalles") then completos += 1 raros += if d > 85 then 1 else 0 else simples += 1 raros += if d < 55 then 1 else 0 end
				end
			end
		end
	end
	revisar("En las ruinas se ve a los que están cerca, cada uno en su lugar", #m4 == 0 and n >= cerca and cerca > 12, `{n} cuerpos, {cerca} cerca; {table.concat(m4, ", ")}`)
	revisar("…completos los de junto y sencillos los de lejos", completos > 0 and simples > 5 and raros == 0, `{completos} completos, {simples} sencillos, {raros} al revés`)
	teletransportar(j, antes.X, antes.Z) M.avanzar(1)
end
M.pulsar(j, "Menu")
M.avanzar(0.2)
local abiertas = {}
for _, t in { "Heroe", "Reliquias", "Jefes", "Mapa", "Tienda", "Guia", "Ajustes" } do
	if M.tocarNombre(j, t) and j.PlayerGui.Menu.Raiz.Pagina:FindFirstChildWhichIsA("GuiObject") then table.insert(abiertas, t) end
	M.avanzar(0.1)
end
revisar("Se abren todas las pestañas del menú", #abiertas == 7, table.concat(abiertas, ", "))
revisar("En el juego publicado un jugador no ve la pestaña de pruebas", M.tocarNombre(j, "Pruebas") == nil and atr(j, "Prueba") == nil)
M.pulsar(j, "Menu")
for _, modo in { "Gamepad", "KeyboardAndMouse", "Touch" } do
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput[modo]
	M.avanzar(0.2)
end
fin()
