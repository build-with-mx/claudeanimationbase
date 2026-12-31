-- El arma que se avienta (el Tridente): sale de la mano mientras vuela, vuelve a ella y no deja copias tiradas, en tu pantalla y en la de quien
-- te ve. A quien cae mientras vuela ya no le vuelve, que su cuerpo se está deshaciendo; y si se va del juego no queda nada.
M.ponerModelos({ Armas5 = piezasDe("Armas5") })
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta = 0 end
local a, b = M.entrar("Ana", 71), M.entrar("Beto", 72)
robot(a) robot(b)
M.avanzar(12, function() return J.estado(a) ~= nil and J.estado(b) ~= nil end)
M.avanzar(3)
darReliquia(a, "Tridente", 6, 45, 0)
local X, Z = 118, 110
local function listos()
	teletransportar(a, X, Z) teletransportar(b, X - 8, Z + 6)
	mirar(a, v3(X + 60, 3, Z)) mirar(b, v3(X + 30, 3, Z))
	M.avanzar(2)
end
listos()
local carpetas = {}
for _, j in { a, b } do M.lanzarEn(j, function() carpetas[j] = M.modulo("Players/" .. j.Name .. "/PlayerScripts/Dibujo").carpeta end) end

-- Lo que `ve` tiene pintado: las piezas del arma en la mano de Ana que se ven, y las copias que van por el aire.
local function pinta(ve)
	local mano, vuela = 0, 0
	for _, p in a.Character and a.Character:GetDescendants() or {} do
		if p.d.lado == ve and p.Parent and p.Parent.Name == "EnMano" and p:IsA("BasePart") and p.Transparency < 1 then mano += 1 end
	end
	for _, p in carpetas[ve]:GetChildren() do
		if p:IsA("BasePart") and string.find(p.Name, "^Tridente") and not string.find(p.Name, "^TridenteGrande") then vuela += 1 end
	end
	return mano, vuela
end
local function como() local m1, v1 = pinta(a) local m2, v2 = pinta(b) return m1, v1, m2, v2, `Ana: {m1} en la mano y {v1} volando; Beto: {m2} y {v2}` end

local m1, v1, m2, v2, dice = como()
revisar("Antes de aventarlo lo trae en la mano", m1 > 0 and m2 > 0 and v1 + v2 == 0, dice)
local eran = m1
atacar(a, 2, "arma")
M.avanzar(0.33)
m1, v1, m2, v2, dice = como()
revisar("Mientras vuela no está también en la mano", m1 == 0 and m2 == 0 and v1 > 0 and v2 > 0, dice)
M.avanzar(1)
m1, v1, m2, v2, dice = como()
revisar("Vuelve a la mano, entero, y no deja copias", m1 == eran and m2 == eran and v1 + v2 == 0, dice)

M.avanzar(9)
listos()
atacar(a, 2, "arma")
M.avanzar(0.33)
_, v1, _, v2, dice = como()
revisar("Otra vez por el aire", v1 > 0 and v2 > 0, dice)
M.lanzarEn("servidor", function() J.estado(a).entidad.quitarVida(1e7, J.estado(b).entidad, "Espada") end)
M.avanzar(1.2)
m1, v1, m2, v2, dice = como()
revisar("A quien cae mientras vuela ya no le vuelve a la mano", hum(a) == nil or hum(a).Health <= 0, "sigue de pie")
revisar("…ni queda nada en el aire", m1 + m2 == 0 and v1 + v2 == 0, dice)
M.avanzar(12, function() return vivo(a) and hum(a).Health > 0 end)
M.avanzar(3)
listos()
m1, v1, m2, v2, dice = como()
revisar("Al reaparecer lo trae otra vez", m1 == eran and m2 == eran and v1 + v2 == 0, dice)

M.avanzar(3)
atacar(a, 2, "arma")
M.avanzar(0.33)
M.salir(a)
M.avanzar(1.5)
local _, queda = pinta(b)
revisar("Si se va del juego a media lanzada no queda nada", queda == 0, queda)
fin()
