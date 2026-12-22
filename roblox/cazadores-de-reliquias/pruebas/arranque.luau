-- Reglas puras, mapa y pantalla.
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
for i = 2, 8 do bien = bien and math.abs((cuenta[i] or 0) / n * 100 - Botin.Tablas.JefePiedra[i]) < 0.25 end
revisar("Lo que sale coincide con los porcentajes mostrados (400 mil sorteos)", bien)
revisar("Sorteo en los extremos", Botin.sortear("Infernal", 0) == 2 and Botin.sortear("Comun", 0.99999999) == 8)
local total = 0
for f, x in Hab.Familias do
	total += #x.habilidades
	local a, b = Hab.Familias[x.fuerteContra], Hab.Familias[x.debilContra]
	revisar(f .. ": 4 habilidades y ventajas que cuadran", #x.habilidades == 4 and a.debilContra == f and b.fuerteContra == f and a.tipo == x.tipo)
end
revisar("Habilidades en total", total == 36, total)

local basura = Datos.normalizar({ nivel = 0 / 0, exp = -5, monedas = "hola", atributos = { Vida = 9999 }, objetos = { ["Espada|9"] = true, ["Hack|1"] = true, ["Fuego|3"] = true }, arma = "Fuego|3", poder = "Sombra|8", mision = 99 })
revisar("Una partida dañada se repara", basura.nivel == 1 and basura.monedas == 0 and basura.atributos.Vida == 0 and basura.objetos["Fuego|3"] and not basura.objetos["Espada|9"] and not basura.objetos["Hack|1"] and basura.arma == "Espada|1" and basura.poder == "" and basura.mision == #Config.Misiones)

-- mapa: nada tapa la aparición, los cofres ni los enemigos
local partes, mal = 0, {}
local puntos = { { "aparición", v3(0, 3, 40) } }
for _, c in M.workspace.Mapa:GetDescendants() do
	if c:IsA("BasePart") then partes += 1 end
	if c:GetAttribute("CofreId") then table.insert(puntos, { c:GetAttribute("CofreId"), c.Position + v3(0, 1.5, 7) }) end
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
revisar("Piezas del mapa razonables para celular", partes < 2500, partes)

-- pantalla: entra un jugador y abre todas las pestañas
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
revisar("Aparece con vida y espada", vivo(j) and atr(j, "Arma") == "Espada|1" and hum(j).Health == 100)
revisar("Lleva el arma en la mano", j.Character:FindFirstChild("EnMano") ~= nil)
M.pulsar(j, "Menu")
M.avanzar(0.2)
local gui = j.PlayerGui:FindFirstChild("Reliquias")
local abiertas = 0
for _, b in gui:GetDescendants() do
	if b.ClassName == "TextButton" then
		for _, t in { "Reliquias", "Habilidades", "Mejoras", "Botín", "Tienda" } do
			if string.find(b.Text, t, 1, true) then
				M.lanzarEn(j, function() b.Activated:Fire() end)
				M.avanzar(0.1)
				abiertas += 1
			end
		end
	end
end
revisar("Se abren las 5 pestañas del menú", abiertas == 5, abiertas)
for _, modo in { "Gamepad", "KeyboardAndMouse", "Touch" } do
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput[modo]
	M.avanzar(0.2)
end
fin()
