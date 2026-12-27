-- La placa de los demás jugadores: nivel, nombre y vida; la de Roblox, apagada. Nace, cambia y se va con su cuerpo.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta = 0 end
M.sinPortada = true
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(4)
local function placa(j, de) -- la que `j` ve sobre `de`
	local r = nil
	M.lanzarEn(j, function()
		for _, g in de.Character:GetDescendants() do if g.Name == "PlacaDeJugador" and g.Parent then r = g end end
	end)
	return r
end
local function lee(g) -- texto, color, y qué parte de la barra se ve (nada: no sale)
	local t = g:FindFirstChildWhichIsA("TextLabel")
	local fondo = g:FindFirstChildWhichIsA("Frame")
	return t.Text, t.TextColor3, if fondo.Visible then fondo:FindFirstChildWhichIsA("Frame").Size.X.Scale else nil
end
local function rojo(c) return c.R > 0.9 and c.G < 0.5 end
local suya = placa(a, b)
revisar("Ana ve la placa de Beto con su nivel y su nombre", suya and lee(suya) == "Nv 1 · Beto", suya and lee(suya))
revisar("Nadie ve la suya", placa(a, a) == nil)
local quien = nil
M.lanzarEn(a, function() quien = hum(b).DisplayDistanceType end)
revisar("La de Roblox se apaga", tostring(quien):find("None") ~= nil, tostring(quien))

local eb = J.estado(b)
eb.partida.nivel = 30
M.lanzarEn("servidor", function() J.publicar(eb) end)
M.avanzar(0.5)
local t, color = lee(suya)
revisar("Sube de nivel y se entera; en el refugio no hay por qué asustar", t == "Nv 30 · Beto" and not rojo(color), t)
teletransportar(a, -40, 180) teletransportar(b, -40, 200)
M.avanzar(3)
t, color = lee(suya)
revisar("En la zona roja, quien te lleva muchos niveles sale en rojo", rojo(color), `{color.R}, {color.G}, {color.B}`)
local ta, ca = lee(placa(b, a))
revisar("Y él te ve a ti en blanco", ta == "Nv 1 · Ana" and not rojo(ca), ta)

hum(b).Health = hum(b).MaxHealth
M.avanzar(0.3)
local _, _, parte = lee(suya)
revisar("Sano: sin barra", parte == nil, parte)
hum(b).Health = hum(b).MaxHealth * 0.4
M.avanzar(0.3)
_, _, parte = lee(suya)
revisar("Herido: se ve cuánta vida le queda", parte and parte > 0.35 and parte < 0.55, parte)

-- la flechita: lo que traes en la mano contra lo suyo (Fuego le gana a Hielo; Hielo pierde contra Fuego; Espada le gana a Lanza)
local function flecha(j, de) -- 1 = gana, -1 = pierde, 0 = no sale
	local g, r = placa(j, de), 0
	for _, f in g:GetChildren() do
		if f:IsA("Frame") and f.Size.X.Offset == 11 then
			local q = f:FindFirstChildWhichIsA("ImageLabel") or f:FindFirstChildWhichIsA("TextLabel")
			r = if not f.Visible then 0 elseif q.Rotation == 180 then 1 else -1
		end
	end
	return r
end
preparar(a, 20, { "Espada|1", "Fuego|1" }, 30, 0) preparar(b, 20, { "Espada|1", "Hielo|1" }, 30, 0)
teletransportar(a, -40, 180) teletransportar(b, -40, 200)
M.avanzar(3)
local function saca(j, tipo) atacar(j, 1, tipo) M.avanzar(1.2) end
saca(a, "poder") saca(b, "poder")
revisar("Con el Fuego en la mano, a quien trae Hielo le gana", flecha(a, b) == 1, flecha(a, b))
revisar("Y quien trae Hielo ve que pierde", flecha(b, a) == -1, flecha(b, a))
saca(a, "arma")
revisar("Con la Espada contra la Espada, nada", flecha(a, b) == 0, flecha(a, b))
teletransportar(a, 0, -8) teletransportar(b, 0, 10)
M.avanzar(12)
saca(a, "poder")
revisar("En el refugio no sale", flecha(a, b) == 0, flecha(a, b))
teletransportar(b, -40, 200)
M.avanzar(2)

-- cae y vuelve: placa nueva en su cuerpo nuevo, y una sola
suya = placa(a, b)
hum(b).Health = 0
M.avanzar(0.4)
revisar("Sobre un caído no hay placa", not suya.Enabled)
M.avanzar(9)
local n = 0
M.lanzarEn(a, function() for _, g in M.workspace:GetDescendants() do if g.Name == "PlacaDeJugador" then n += 1 end end end)
local nueva = placa(a, b)
revisar("Al volver trae otra vez la suya, y nada más una", nueva ~= nil and nueva ~= suya and n == 1, n)
M.salir(b)
M.avanzar(1)
n = 0
M.lanzarEn(a, function() for _, g in M.workspace:GetDescendants() do if g.Name == "PlacaDeJugador" then n += 1 end end end)
revisar("Al irse, se va su placa", n == 0, n)
fin()
