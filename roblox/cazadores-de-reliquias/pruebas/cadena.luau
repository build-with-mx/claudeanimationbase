-- PARTES: cuadros=60 | cuadros=30 | cuadros=12
-- La cadena de las Cadenas del Carcelero: cuelga con su propio peso, no se estira ni se mete al piso, te sigue a donde te lleven, llega hasta
-- donde diga el ataque y no deja nada tirado al guardarla. En un aparato rápido y en uno que va a tropezones.
M.ponerModelos({ Armas4 = piezasDe("Armas4") })
M.iniciar(FUENTES)
M.avanzar(1)
local J, Modelos = M.modulo("ServerScriptService/Juego/Jugadores"), nil
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta = 0 end
local j = M.entrar("Ana")
robot(j)
M.avanzar(6)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
e.partida.nivel = 45
darReliquia(j, "Cadenas", 3, 45, 0)
local X, Z = 118, 110
teletransportar(j, X, Z)
mirar(j, v3(X + 60, 3, Z))
M.avanzar(2)

local Cadena, Dibujo
M.lanzarEn(j, function()
	Cadena, Dibujo = M.modulo("Players/Ana/PlayerScripts/Cadena"), M.modulo("Players/Ana/PlayerScripts/Dibujo")
	Modelos = M.modulo("Players/Ana/PlayerScripts/Modelos")
end)
local CUADRO = 1 / (tonumber(M.datos.cuadros) or 30)
local PASO = Modelos.PASO_ESLABON

-- Las piezas que trae en la mano, como las ve ella: dónde va cada eslabón, en orden, y el candado.
local function piezas()
	local mano, lista, candado = j.Character:FindFirstChild("RightHand"), {}, nil
	for _, p in j.Character:GetDescendants() do
		if p.ClassName == "MeshPart" or p.ClassName == "Part" then
			local w = p:FindFirstChildOfClass("Weld")
			if w and w.Part0 == mano then
				local lugar = mano.CFrame * w.C0
				if string.find(p.Name, "^CadenasEslabon") then
					table.insert(lista, lugar)
				elseif string.find(p.Name, "^CadenasCandado") and not candado then
					candado = lugar
				end
			end
		end
	end
	return lista, candado, mano
end
local function sueltas() -- los eslabones de más que se ven y los que hay
	local ven, hay = 0, 0
	for _, p in Dibujo.carpeta:GetChildren() do
		if string.find(p.Name, "^CadenasEslabon") then
			hay += 1
			if p.CFrame.Position.Y > -50 then ven += 1 end
		end
	end
	return ven, hay
end
-- Lo más largo y lo más corto entre un eslabón y el que sigue, lo más hondo que llega y lo más lejos del aro.
local peor
local function limpia() peor = { largo = 0, corto = 9, hondo = 9, lejos = 0, cuadros = 0, suelta = 0 } end
local function mide()
	local lista, candado, mano = piezas()
	if #lista == 0 or not candado then return end
	peor.cuadros += 1
	local aro = Cadena.aro(j.Character)
	peor.suelta = math.max(peor.suelta, (lista[1].Position - aro).Magnitude)
	for i = 2, #lista do
		local d = (lista[i].Position - lista[i - 1].Position).Magnitude
		peor.largo, peor.corto = math.max(peor.largo, d), math.min(peor.corto, d)
	end
	local pies = raiz(j).Position.Y - 3
	for _, cf in lista do peor.hondo = math.min(peor.hondo, cf.Position.Y - pies) end
	local centro = candado.Position + candado.LookVector * 1.2
	peor.hondo = math.min(peor.hondo, centro.Y - pies)
	peor.lejos = math.max(peor.lejos, (centro - aro).Magnitude)
end
local function corre(seg)
	for _ = 1, math.ceil(seg / CUADRO) do
		M.avanzar(CUADRO - 1e-4)
		mide()
	end
end
local function cuenta() return `{peor.cuadros} cuadros: entre eslabones de {string.format("%.2f", peor.corto)} a {string.format("%.2f", peor.largo)}, lo más hondo {string.format("%.2f", peor.hondo)}, el candado a {string.format("%.1f", peor.lejos)}` end

local lista, candado = piezas()
revisar("Trae seis eslabones y su candado en la mano", #lista == 6 and candado ~= nil, `{#lista}`)
limpia()
corre(1.5)
revisar("Quieto, cuelga: ni se estira ni se mete al piso", peor.cuadros > 5 and peor.largo < PASO * 1.12 and peor.corto > PASO * 0.6 and peor.hondo > -0.15, cuenta())
local _, colgado, mano = piezas()
revisar("Y cuelga hacia abajo", (colgado.Position - mano.Position).Y < -1.5, `{string.format("%.1f", (colgado.Position - mano.Position).Y)}`)

limpia()
robots[j].destino, robots[j].cerca = v3(X + 60, 3, Z), 1
corre(1)
robots[j].destino = v3(X - 20, 3, Z)
corre(1)
saltar(j)
corre(1)
robots[j].destino = nil
revisar("Corriendo, dando la vuelta y brincando, tampoco", peor.largo < PASO * 1.3 and peor.lejos < 6 * PASO + 2.6 and peor.suelta < PASO, `{cuenta()}; el primero a {string.format("%.2f", peor.suelta)} del aro`)

-- te llevan a otro lado
teletransportar(j, X, Z + 260)
M.avanzar(CUADRO)
limpia()
corre(0.2)
revisar("Si te llevan lejos se va contigo", peor.lejos < 6 * PASO + 2.6 and peor.largo < PASO * 1.6, cuenta())
teletransportar(j, X, Z)
mirar(j, v3(X + 60, 3, Z))
corre(1.5)

-- un ataque la estira
local punta = nil
local estira = false
M.lanzarEn(j, function()
	estira = Cadena.estira(j.Character, 0.5, function(f, aro)
		local lejos = aro + v3(16, 0, 0) * math.min(1, f * 4)
		return { aro, aro:Lerp(lejos, 0.5) + v3(0, 1, 0), lejos }
	end, 1.6)
end)
corre(0.3)
local suyos, cerrojo = piezas()
local ven, hay = sueltas()
punta = cerrojo.Position + cerrojo.LookVector * 2
revisar("Un ataque la estira hasta donde diga, con más eslabones", estira and (punta - Cadena.aro(j.Character)).Magnitude > 14 and ven >= 6 and ven <= 40, `la punta a {string.format("%.1f", (punta - Cadena.aro(j.Character)).Magnitude)} studs, {ven} de más`)
limpia()
corre(0.5)
local ven2 = sueltas()
revisar("Al terminar regresa a su tamaño y los de más se guardan", ven2 == 0, `{ven2} a la vista de {hay}`)
corre(1.2)
limpia()
corre(0.3)
revisar("Y vuelve a colgar", peor.largo < PASO * 1.12 and peor.hondo > -0.15 and peor.lejos < 6 * PASO + 1.6, cuenta())

-- tamaño de las piezas, como al principio
local talla = 0
for _, p in j.Character:GetDescendants() do
	if string.find(p.Name, "^CadenasEslabon") then talla = math.max(talla, p.Size.Z) end
end
-- guardarla
darReliquia(j, "Espada", 3, 45, 0)
M.avanzar(1)
local ven3, hay3 = sueltas()
revisar("Al cambiar de arma no queda nada tirado", #piezas() == 0 and hay3 == 0 and Cadena.aro(j.Character) == nil, `{hay3} sueltos`)
darReliquia(j, "Cadenas", 3, 45, 0)
M.avanzar(1)
local otra = 0
for _, p in j.Character:GetDescendants() do
	if string.find(p.Name, "^CadenasEslabon") then otra = math.max(otra, p.Size.Z) end
end
revisar("Los eslabones quedaron de su tamaño después de estirarla", math.abs(otra - talla) < 0.01, `{string.format("%.2f", talla)} y {string.format("%.2f", otra)}`)
revisar("Quien no la trae, no estira nada", (function()
	local si = true
	M.lanzarEn(j, function() si = Cadena.estira(nil, 1, function(_, a) return { a, a } end) end)
	return si == false
end)())
fin()
