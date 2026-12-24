-- Las formas de golpe que comparten los jefes de cuadritos: pegan justo donde se ven, se pueden esquivar y no se quedan dibujadas.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Formas = M.modulo("ReplicatedStorage/Compartido/Formas")
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
local equipo = { M.entrar("Ana"), M.entrar("Beto") }
local uno, dos = equipo[1], equipo[2]
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do preparar(j, 10, if i == 1 then { "Martillo|2", "Rayo|2" } else { "Lanza|2", "Hielo|2" }, 9, 0) end
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefePiedra" then m = x end end
local C = v3(0, 0, -560)
Config.Enemigos.JefePiedra.velocidad = 0
local function servidor(f) M.lanzarEn("servidor", f) end
local function quieto() m.pos, m.mira, m.ocupado, m.carga, m.listo = C, v3(0, 0, 1), 0, nil, 1e9 end
local function sitio(j, x, z) robots[j].destino = nil teletransportar(j, C.X + x, C.Z + z) end
local golpes, pega = {}, Combate.golpear
Combate.golpear = function(a, b, dano, golpe)
	if b.jugador and a == m.entidad then table.insert(golpes, { j = b.jugador, t = M.tiempo(), dano = dano }) end
	return pega(a, b, dano, golpe)
end
local function cuantos(j) local n = 0 for _, g in golpes do if g.j == j then n += 1 end end return n end
local function sanos() for _, j in equipo do hum(j).Health = hum(j).MaxHealth end golpes = {} end
-- piezas de luz tendidas en el piso, en la pantalla de uno
local function tendidas()
	local n = 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == uno then
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") and p.Material == M.Enum.Material.Neon and p.Transparency < 1 and math.abs(p.Position.Y - 0.42) < 0.02 and plano(p.Position - C).Magnitude < 90 then n += 1 end
			end
		end
	end
	return n
end
quieto() sitio(uno, 0, 40) sitio(dos, 10, 40)
M.avanzar(3)

-- ===== lo que se dibuja es lo que pega =====
local lista = {
	{ "abanico", { tipo = "abanico", pos = C + v3(1.3, 0, 2.2), dir = v3(0.3, 0, 1), r0 = 7, r1 = 26, angulo = 150 }, { 3, 20 }, { 1, 5 } },
	{ "carril", { tipo = "carril", pos = C, dir = v3(1, 0, 0.4), largo = 46, ancho = 12 }, { 30, 12 }, { 0, 30 } },
	{ "carril con hueco", { tipo = "carril", pos = C, dir = v3(0, 0, 1), largo = 40, ancho = 30, huecos = { { -4, 4 } } }, { 9, 30 }, { 0, 30 } },
	{ "cruz", { tipo = "cruz", pos = C, dir = v3(1, 0, 1), ancho = 6, frente = 34, lados = 34, atras = 34 }, { 18, 18 }, { 0, 24 } },
	{ "corona", { tipo = "corona", pos = C, r0 = 10, r1 = 32 }, { 0, 25 }, { 0, 36 } },
	{ "tablero", { tipo = "tablero", pos = C, dir = v3(0, 0, 1), medio = 32, casilla = 8, turno = 0 }, { 4, 12 }, { 4, 20 } },
	{ "marco", { tipo = "marco", pos = C, medio = 14, ancho = 3 }, { 0, 12.5 }, { 0, 6 } },
}
for _, x in lista do
	local nombre, f, dentro, fuera = x[1], x[2], x[3], x[4]
	local area, malos = 0, 0
	for _, r in Formas.renglones(f, 4) do
		for a = r.x - r.ancho / 2 + 0.5, r.x + r.ancho / 2 - 0.4 do
			for b = r.z - r.fondo / 2 + 0.5, r.z + r.fondo / 2 - 0.4 do
				area += 1
				if not Formas.dentro(f, v3(a, 3, b)) then malos += 1 end
			end
		end
	end
	local suma = 0
	for a = -60.5, 60.5 do for b = -60.5, 60.5 do if Formas.dentro(f, C + v3(a, 3, b)) then suma += 1 end end end
	sanos() sitio(uno, dentro[1], dentro[2]) sitio(dos, fuera[1], fuera[2])
	M.avanzar(0.2)
	servidor(function() Tacticas.zonaAvisada(m, f, 0.6, 10) end)
	M.avanzar(0.3)
	local dibujo = tendidas()
	local antes = #golpes
	M.avanzar(0.45)
	revisar(`{nombre}: pega justo donde se ve, y sólo al terminar el aviso`, malos == 0 and area == suma and dibujo > 5 and dibujo < 165 and antes == 0 and cuantos(uno) == 1 and cuantos(dos) == 0,
		`{area} cuadritos vistos, {suma} que pegan, {dibujo} piezas, golpes {cuantos(uno)} y {cuantos(dos)}`)
	M.avanzar(0.5)
	revisar(`{nombre}: no deja nada en el piso`, tendidas() == 0, tendidas())
end
revisar("En el aire te salvas si el golpe es bajo", not Formas.dentro({ tipo = "cuadro", pos = C, medio = 9, alto = 4.6 }, C + v3(0, 6, 0)) and Formas.dentro({ tipo = "cuadro", pos = C, medio = 9 }, C + v3(0, 6, 0)))

-- ===== varias juntas pegan una vez =====
sanos() sitio(uno, 0, 14) sitio(dos, 40, 40)
servidor(function()
	local mas = { una = {} }
	for _, d in { v3(0, 0, 1), v3(0.2, 0, 1), v3(-0.2, 0, 1) } do Tacticas.zonaAvisada(m, { tipo = "carril", pos = C, dir = d, largo = 32, ancho = 8 }, 0.5, 10, nil, mas) end
end)
M.avanzar(1)
revisar("Tres franjas encimadas pegan una sola vez", cuantos(uno) == 1, cuantos(uno))

-- ===== jalar =====
sanos() sitio(uno, 0, 30) M.avanzar(0.2)
servidor(function() Tacticas.zonaAvisada(m, { tipo = "carril", pos = C, dir = v3(0, 0, 1), largo = 34, ancho = 5 }, 0.4, 5, "atraer", { empuja = 90 }) end)
M.avanzar(1)
local jalado = 30 - (raiz(uno).Position.Z - C.Z)
revisar("Un gancho jala lo que se le pide (18)", math.abs(jalado - 18) < 4, string.format("%.1f", jalado))

-- ===== muro con huecos =====
sanos() quieto() sitio(uno, 5, 10) sitio(dos, -12, 10)
local function muro(alto, huecos)
	servidor(function() Tacticas.muro(m, { pos = C + v3(0, 0, -14), dir = v3(0, 0, 1), ancho = 60, huecos = huecos, recorre = 50, vel = 22, alto = alto, aviso = 0.7, dano = 10, efecto = "empujar", tono = "ARENA" }) end)
end
-- mirando hacia +Z su derecha es −X: el hueco de 8 a 16 queda en x = −12
muro(12, { { 8, 16 } })
M.avanzar(0.6)
revisar("El muro no pega mientras sale del piso", #golpes == 0, #golpes)
M.avanzar(2.6)
revisar("Quien está en el hueco se salva; al otro le pega una vez", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)
revisar("El muro pega cuando llega", golpes[1] ~= nil)
M.avanzar(1.2)
-- bajito: se salta
sanos() sitio(uno, 0, 10) sitio(dos, 12, 10)
muro(4, {})
M.avanzar(0.7 + 23.2 / 22 - 0.1)
raiz(dos).CFrame = raiz(dos).CFrame + v3(0, 3.4, 0)
M.avanzar(0.35)
raiz(dos).CFrame = raiz(dos).CFrame - v3(0, 3.4, 0)
M.avanzar(1.5)
revisar("Una ola bajita se salta", cuantos(uno) == 1 and cuantos(dos) == 0, `{cuantos(uno)} y {cuantos(dos)}`)

-- ===== barrido =====
sanos() quieto() sitio(uno, 0, 24) sitio(dos, 0, 40)
local empieza = M.tiempo()
servidor(function() Tacticas.barrido(m, { pos = C, dir = v3(0, 0, 1), angulo = 90, r0 = 12, r1 = 34, aviso = 0.6, dura = 1, sentido = 1, dano = 10, tono = "VENENO" }) end)
M.avanzar(2.2)
revisar("El rayo que barre pega una vez, a media pasada, y no más lejos de lo que llega", cuantos(uno) == 1 and cuantos(dos) == 0 and math.abs(golpes[1].t - empieza - 1.1) < 0.12, golpes[1] and string.format("a los %.2f s", golpes[1].t - empieza))
sanos() sitio(uno, 14, 20) sitio(dos, -14, 20) -- mirando a +Z, su izquierda es +X: le llega antes a uno
empieza = M.tiempo()
servidor(function() Tacticas.barrido(m, { pos = C, dir = v3(0, 0, 1), angulo = 90, r0 = 12, r1 = 34, aviso = 0.6, dura = 1, sentido = 1, dano = 10 }) end)
M.avanzar(2.2)
revisar("…y barre hacia el lado que se dibuja", #golpes == 2 and golpes[1].j == uno and golpes[2].j == dos, #golpes)
sanos() sitio(uno, 0, 7) sitio(dos, 0, 20)
servidor(function() Tacticas.barrido(m, { pos = C, dir = v3(0, 0, 1), angulo = 90, r0 = 12, r1 = 34, aviso = 0.6, dura = 1, sentido = -1, dano = 10 }) end)
M.avanzar(1)
raiz(dos).CFrame = raiz(dos).CFrame + v3(0, 3.4, 0)
M.avanzar(0.3)
raiz(dos).CFrame = raiz(dos).CFrame - v3(0, 3.4, 0)
M.avanzar(1)
revisar("Pegado al jefe o saltando, te salvas del barrido", #golpes == 0, #golpes)

-- ===== piso ardiendo =====
sanos() sitio(uno, 0, 20) sitio(dos, 0, 40)
servidor(function() Tacticas.charco(m, { tipo = "cuadro", pos = C + v3(0, 0, 20), medio = 8 }, 2, 4, "BRASA") end)
M.avanzar(0.15)
revisar("El piso que arde da un instante para salir", #golpes == 0, #golpes)
M.avanzar(2)
revisar("…y luego quema cada tanto, no a cada cuadro", cuantos(uno) == 3 and cuantos(dos) == 0, cuantos(uno))
M.avanzar(0.5)
revisar("…y al final se apaga", tendidas() == 0, tendidas())

-- ===== guardia abierta =====
local de = J.estado(uno).entidad
local function herir() local v = m.vida servidor(function() pega(de, m.entidad, 100, { familia = "Lanza", rareza = 1, fuerza = 1 }) end) M.avanzar(0.1) return v - m.vida end
sitio(uno, 0, 20) M.avanzar(0.3)
local normal = herir()
servidor(function() Tacticas.abrir(m, 1) end)
M.avanzar(0.1)
local fuerte = herir()
revisar("Con la guardia abierta los golpes entran ×1.5", normal > 0 and math.abs(fuerte / normal - 1.5) < 0.03, `{normal} → {fuerte}`)
revisar("…y la pantalla lo dice", m.raiz:GetAttribute("Abierto") == true)
servidor(function() Tacticas.abrir(m, 1) end) M.avanzar(0.95)
revisar("Si se abre dos veces, dura hasta la última", m.raiz:GetAttribute("Abierto") == true)
M.avanzar(0.4)
revisar("…y se cierra solo", m.raiz:GetAttribute("Abierto") == nil and math.abs(herir() - normal) <= 1)

-- ===== si la pelea se reinicia, lo pendiente ya no pega =====
sanos() sitio(uno, 0, 20)
servidor(function() Tacticas.zonaAvisada(m, { tipo = "corona", pos = C, r0 = 4, r1 = 30 }, 0.6, 10) m.pelea += 1 end)
M.avanzar(1.2)
revisar("Lo que quedó pendiente de otra pelea no pega", #golpes == 0, #golpes)
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
