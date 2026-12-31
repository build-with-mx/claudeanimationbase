-- Un ataque cuadro a cuadro, como lo ve quien juega. Para retocar una familia sin esperar a las demás:
--   simular.py … poder --vista --dato familia=Hielo --dato cual=2,4 [--dato rework=1] [--dato cam=atras|sigue|lado|arriba|lejos|alta] [--dato punto=30 (a qué distancia apunta)] [--dato blanco=Momia (un enemigo quieto ahí, para ver qué pasa al pegar)] [--dato t=0.1,0.3,0.6]
-- `cual`: 1 a 4 = sus ataques · combo = los cuatro golpes seguidos · cerca = el golpe de cerca de un poder · remate = el final del Rework II.
local D = M.datos
local familia, rework = D.familia or "Hielo", tonumber(D.rework) or 0
local ancho = tonumber(D.ancho) or 480
vestir("JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", D.blanco)
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
M.workspace.CurrentCamera.ViewportSize = { X = ancho, Y = tonumber(D.alto) or ancho * 5 // 8 }
local e = J.estado(j)
e.entidad.invulnerable = 1e9
darReliquia(j, familia, if rework > 0 then 5 else 1, 30, rework)
local f = Hab.Familias[familia]
local X, Z = 110, -48 -- un claro de verdad: 60 studs libres por delante
-- el paisaje que quedó delante (copas, matas grandes) se quita: aquí se mira el ataque
M.avanzar(6)
M.lanzarEn(j, function()
	local paisaje = M.workspace:FindFirstChild("Paisaje")
	for _, p in if paisaje then paisaje:GetChildren() else {} do
		if p:IsA("BasePart") and p.Size.Y > 2.6 and p.Position.X > X - 24 and p.Position.X < X + 78 and math.abs(p.Position.Z - Z) < 26 then
			p:Destroy()
		end
	end
end)
local CAMARAS = {
	lado = { X - 8, 9, Z + 21, X + 12, 4, Z - 2 },
	arriba = { X + 4, 46, Z + 12, X + 14, 0, Z },
	lejos = { X - 26, 20, Z + 24, X + 14, 7, Z - 2 },
	atras = { X - 17, 9, Z + 5, X + 14, 4, Z - 1 },
	alta = { X - 22, 17, Z + 9, X + 18, 5, Z - 1 },
}
do -- sin misión no hay rastro dorado en el piso
	local J2 = M.modulo("ServerScriptService/Juego/Jugadores")
	for _, e in J2.todos() do
		e.partida.mision = mision("fin")
		J2.publicar(e)
	end
	M.avanzar(1.5)
end
local APUNTA = tonumber(D.punto) or 60
if D.blanco then
	local info = M.modulo("ReplicatedStorage/Compartido/Config").Enemigos[D.blanco]
	info.velocidad, info.alerta = 0, 0
	for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do
		if m.tipo == D.blanco then
			local p = v3(X + APUNTA, m.pos.Y, Z)
			M.lanzarEn("servidor", function() m.casa, m.pos, m.vida, m.vidaMax = p, p, 1e9, 1e9 end)
			break
		end
	end
end
if (D.cam or "atras") == "sigue" then -- la cámara del juego va donde la foto: así se aclara lo que estorba
	M.camaraDe[j] = function(r)
		local p = r.Position + r:VectorToWorldSpace(hum(j).CameraOffset)
		return M.CFrame.lookAt(v3(p.X - 14, 11 + p.Y - r.Position.Y, p.Z + 2), v3(p.X + 4, 4.5 + p.Y - r.Position.Y, p.Z))
	end
end
local function foto(nombre)
	M.foto({ nombre = nombre, de = j, cam = CAMARAS[D.cam or "atras"], fijo = D.fijo }) -- «sigue»: la del juego, con sus giros y su acercamiento
end
for _, cual in string.split(D.cual or "1,2,3,4", ",") do
	M.grabando = false
	teletransportar(j, X, Z)
	mirar(j, v3(X + 60, 3, Z))
	M.avanzar(2)
	M.grabando = true
	M.avanzar(0.4)
	e.energia, e.recargas = 200, {}
	mirar(j, v3(X + APUNTA, 3, Z))
	local i = tonumber(cual)
	local h = if i then f.habilidades[i] else f.cerca or f.habilidades[1]
	local r, dura = h.retraso or 0, (h.golpes or 1) * (h.intervalo or 0)
	local t = { r * 0.6 + 0.05, r + 0.05, r + 0.12, r + 0.25, r + 0.5, r + 0.5 + dura * 0.6, r + 1 + dura }
	local PASO = math.max(0.5, h.espera + 0.04) -- cada cuánto pega en el combo: lo que de verdad tarda su golpe
	if cual == "combo" then
		t = {}
		for n = 0, 3 do
			table.insert(t, n * PASO + r + 0.04)
			table.insert(t, n * PASO + r + 0.12)
		end
		for _, x in { 0.22, 0.4, 0.7 } do table.insert(t, 3 * PASO + r + x) end
	elseif cual == "remate" then t = { 0.05, 0.15, 0.3, 0.45, 0.6, 0.9, 1.15, 1.4 } end
	if D.t then
		t = {}
		for _, x in string.split(D.t, ",") do table.insert(t, tonumber(x)) end
	elseif D.cada then
		t = {}
		for k = 0, (tonumber(D.hasta) or 2) // tonumber(D.cada) do t[k + 1] = (k + 1) * tonumber(D.cada) end
	end
	if i then
		atacar(j, i, f.tipo)
	elseif cual ~= "combo" then
		M.lanzarEn(j, function()
			local Efectos = M.modulo("Players/Ana/PlayerScripts/Efectos")
			local p = raiz(j).Position
			if cual == "cerca" then
				Efectos.habilidad(familia, 1, if rework > 0 then 5 else 1, p, v3(1, 0, 0), p + v3(10, 0, 0), 0, j.Character, rework, true, true, 1)
			else
				Efectos.remate(familia, if rework > 0 then 5 else 1, p + v3(14, 0, 0), v3(1, 0, 0))
			end
		end)
	end
	local hecho, golpe = 0, 0
	for k, cuando in t do
		while cual == "combo" and golpe < 4 and cuando >= golpe * PASO do -- los cuatro golpes seguidos
			M.avanzar(math.max(0, golpe * PASO - hecho))
			hecho = math.max(hecho, golpe * PASO)
			golpe += 1
			mirar(j, v3(X + 60, 3, Z))
			atacar(j, 1, f.tipo)
		end
		M.avanzar(math.max(0, cuando - hecho))
		hecho = math.max(hecho, cuando)
		foto(string.format("%s%sr%d-%02d", familia, cual, rework, k))
	end
	M.avanzar(3)
end
fin()
