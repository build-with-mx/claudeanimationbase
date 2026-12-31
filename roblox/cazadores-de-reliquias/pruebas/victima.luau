-- MINUTOS: 6
-- La pelea entre jugadores vista por quien recibe el golpe: el gigante de los ataques más fuertes sale detrás de quien ataca (nunca encima de
-- tu cámara), quien lo lanza lo ve donde siempre, el rival que te queda pegado a la cámara se aclara, y si te pegan por la espalda una flecha
-- dice de dónde.
--   simular.py … victima [--dato familia=Hielo,Rayo]
-- PARTES: parte=gigantes | parte=cerca
local D = M.datos
vestir("JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon")
M.iniciar(FUENTES)
M.avanzar(1)
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local J = M.modulo("ServerScriptService/Juego/Jugadores")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta = 0 end
M.sinPortada = true
local ana, beto = M.entrar("Ana"), M.entrar("Beto") -- Ana recibe, Beto ataca
robot(ana) robot(beto)
M.avanzar(4)
local ea, eb = J.estado(ana), J.estado(beto)
for _, e in { ea, eb } do e.entidad.quitarVida = function() end end
local function camara(j) local cf M.lanzarEn(j, function() cf = M.workspace.CurrentCamera.CFrame end) return cf end
local function frente(x, z, lejos) -- Ana en (x, z) y Beto a `lejos`, viéndose
	robots[ana].destino, robots[beto].destino = nil, nil
	teletransportar(ana, x, z)
	teletransportar(beto, x, z + lejos)
	mirar(ana, raiz(beto).Position)
	mirar(beto, raiz(ana).Position)
end

if D.parte ~= "cerca" then
	-- las piezas de los gigantes que se ven en la pantalla de `j` (los espíritus, y lo que la Guadaña, el Arco, el Cosmos y la Lanza ponen sueltos)
	local GRANDES = { Segador = true, SegadorBrazo = true, HalconCuerpo = true, HalconAlaD = true, HalconAlaI = true, AgujeroNegro = true }
	local function gigante(j)
		local r = {}
		for _, f in M.workspace:GetChildren() do
			if f.Name == "Efectos" and f.d.lado == j then
				for _, m in f:GetChildren() do
					if m.Name == "Espiritu" then
						for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.95 then table.insert(r, p) end end
					elseif GRANDES[m.Name] and m.Transparency < 0.95 then
						table.insert(r, m)
					end
				end
			end
		end
		return r
	end
	-- dónde está la mayor parte de él (lo que le sobra a cada cuerpo se guarda lejos: el promedio engañaría)
	local function medio(piezas)
		local x, z = {}, {}
		for _, p in piezas do
			if math.abs(p.Position.Y) < 200 then
				table.insert(x, p.Position.X)
				table.insert(z, p.Position.Z)
			end
		end
		if #x == 0 then return nil end
		table.sort(x) table.sort(z)
		return v3(x[#x // 2 + 1], 0, z[#z // 2 + 1])
	end
	local encima, detras, suyo, salieron = {}, {}, {}, 0
	for _, familia in Hab.Orden do
		if D.familia and not table.find(string.split(D.familia, ","), familia) then continue end
		local h = Hab.Familias[familia].habilidades[4]
		darReliquia(beto, familia, 9, 50, 1)
		local lejos = if h.forma == "circulo" then h.radio * 0.7 else math.min(h.alcance * 0.5, 26)
		frente(118, 60, lejos)
		M.avanzar(2.5)
		eb.entidad.invulnerable, ea.entidad.invulnerable, eb.energia, eb.recargas = 1e9, 1e9, 200, {}
		frente(118, 60, lejos)
		M.avanzar(0.3)
		atacar(beto, 4, Hab.Familias[familia].tipo)
		local peor, atras, n, mal = 1e9, 0, 0, 0
		for _ = 1, 22 do
			M.avanzar(0.1)
			local ojo, piezas = camara(ana), gigante(ana)
			M.lanzarEn(ana, function() -- lo que de verdad se ve: cerca de la cámara todo se aclara
				for _, p in piezas do
					if p.Position.Y > 0 and (1 - p.Transparency) * (1 - p.LocalTransparencyModifier) > 0.5 then peor = math.min(peor, (p.Position - ojo.Position).Magnitude) end
				end
			end)
			local donde = medio(piezas)
			if donde then
				n += 1
				local va = plano(donde - ojo.Position)
				local rival = plano(raiz(beto).Position - ojo.Position)
				if va.Unit:Dot(plano(ojo.LookVector).Unit) > 0.6 and va.Magnitude > rival.Magnitude - 4 then atras += 1 end
			end
			-- quien lo lanza: enfrente de él
			local ojoB, dondeB = camara(beto), medio(gigante(beto))
			if dondeB and plano(dondeB - ojoB.Position).Unit:Dot(plano(raiz(ana).Position - raiz(beto).Position).Unit) < 0.5 then mal += 1 end
		end
		if n > 0 then salieron += 1 end
		if peor < 6 then table.insert(encima, string.format("%s a %.1f", familia, peor)) end
		-- la mayor parte del tiempo: el ave del Fuego llega volando de lado y pasa sobre ti antes de pararse atrás de él
		if n > 0 and atras < n * 0.55 then table.insert(detras, `{familia}: {atras} de {n}`) end
		if mal > 3 then table.insert(suyo, `{familia}: {mal}`) end
		M.avanzar(1.5)
	end
	revisar("Salen los gigantes en la pantalla de quien recibe", salieron >= (if D.familia then 1 else 12), salieron)
	revisar("Ninguno le queda encima de la cámara", #encima == 0, table.concat(encima, " · "))
	revisar("Los ve detrás de quien la ataca", #detras == 0, table.concat(detras, " · "))
	revisar("Quien los lanza los ve enfrente, como siempre", #suyo == 0, table.concat(suyo, " · "))
end

if D.parte ~= "gigantes" then
	local function velo(quien, de) -- qué tan claro ve `quien` el cuerpo de `de`
		local mas = 0
		M.lanzarEn(quien, function()
			for _, p in de.Character:GetDescendants() do if p:IsA("BasePart") then mas = math.max(mas, p.LocalTransparencyModifier) end end
		end)
		return mas
	end
	-- Beto acaba a la espalda de Ana, junto a su cámara (como después de embestirla)
	frente(118, 60, 20)
	M.avanzar(2)
	revisar("De frente, el rival se ve entero", velo(ana, beto) == 0, velo(ana, beto))
	local ojo = camara(ana).Position
	raiz(beto).CFrame = M.CFrame.new(ojo.X, raiz(ana).Position.Y, ojo.Z + 2)
	M.avanzar(0.6)
	revisar("Pegado a tu cámara, se ve a través de él", velo(ana, beto) > 0.6 and velo(ana, beto) < 0.9, velo(ana, beto))
	revisar("Tu propio cuerpo no lo toca nadie", velo(ana, ana) == 0, velo(ana, ana))
	local medio = (ojo + raiz(ana).Position) * 0.5
	raiz(beto).CFrame = M.CFrame.new(medio.X, raiz(ana).Position.Y, medio.Z)
	M.avanzar(0.6)
	revisar("En medio de tu cámara y tú, también", velo(ana, beto) > 0.6, velo(ana, beto))
	raiz(beto).d.p.CFrame = M.CFrame.new(0 / 0, 0 / 0, 0 / 0) -- un tramposo
	M.avanzar(0.3)
	frente(118, 60, 20)
	M.avanzar(1)
	revisar("Al irse vuelve a verse entero", velo(ana, beto) == 0, velo(ana, beto))

	-- El remate del Rework II: quien lo recibe revienta, y la figura le sale detrás de quien ataca
	local vio = {} -- [quién] = dónde se lo dibujaron
	for n, j in { Ana = ana, Beto = beto } do
		M.lanzarEn(j, function()
			local P = M.modulo(`Players/{n}/PlayerScripts/Poderes`)
			local x = P.de("Espada", 2) -- el de su segundo color, que es el que sale
			local suyo = x.remate
			x.remate = function(p, c1, c2, dir, ya)
				vio[n] = p
				return suyo(p, c1, c2, dir, ya)
			end
		end)
	end
	local function lanza(i, lejos)
		vio = {}
		frente(118, 60, lejos)
		M.avanzar(3)
		eb.entidad.invulnerable, ea.entidad.invulnerable, eb.energia, eb.recargas = 1e9, 1e9, 200, {}
		atacar(beto, i, "arma")
		M.avanzar(2.2)
		return vio.Ana, vio.Beto, camara(ana)
	end
	darReliquia(beto, "Espada", 9, 50, 2)
	local suya, delOtro, vista = lanza(2, 14)
	local rival = raiz(beto).Position
	revisar("Remate: quien lo recibe ve la figura detrás de quien ataca", suya and plano(suya - vista.Position).Magnitude > plano(rival - vista.Position).Magnitude + 6
		and plano(suya - vista.Position).Unit:Dot(plano(vista.LookVector).Unit) > 0.8, suya and plano(suya - vista.Position).Magnitude)
	revisar("Y quien lo lanza, sobre su rival", delOtro and plano(delOtro - raiz(ana).Position).Magnitude < 10, delOtro and plano(delOtro - raiz(ana).Position).Magnitude)
	suya, delOtro, vista = lanza(3, 14) -- la embestida lo deja a la espalda de Ana, junto a su cámara
	revisar("Tras embestirte, la figura no sale pegada a tu cámara", suya and plano(suya - vista.Position).Magnitude > 20, suya and plano(suya - vista.Position).Magnitude)

	-- De dónde vino el golpe
	local C = M.modulo("ServerScriptService/Juego/Combate")
	local function flecha()
		for _, g in ana.PlayerGui:GetDescendants() do if g.Name == "GolpeDe" then return g end end
		return nil
	end
	local function pega()
		ea.entidad.invulnerable, ea.entidad.rodando = 0, 0
		M.lanzarEn("servidor", function() C.golpear(eb.entidad, ea.entidad, 10, { familia = "Espada", rareza = 1, fuerza = 1 }) end)
		M.avanzar(0.15)
	end
	frente(-40, 180, 14)
	M.avanzar(3)
	pega()
	revisar("Te pegan de frente: no hace falta flecha", flecha() and not flecha().Visible)
	teletransportar(beto, -40, 180 - 30) -- a su espalda, detrás de la cámara
	mirar(ana, v3(-40, 3, 260))
	M.avanzar(3)
	pega()
	local f = flecha()
	local punta = f:FindFirstChildWhichIsA("ImageLabel", true)
	revisar("Por la espalda: la flecha apunta hacia abajo", f.Visible and f.Position.Y.Scale > 0.62 and math.abs(f.Position.X.Scale - 0.5) < 0.1 and math.abs((punta.Rotation + 180) % 360 - 180) < 25, `{f.Position.X.Scale}, {f.Position.Y.Scale}, {punta.Rotation}`)
	M.avanzar(1.4)
	revisar("Y se quita sola", not f.Visible)
	pega()
	mirar(ana, raiz(beto).Position)
	M.avanzar(0.8)
	revisar("O en cuanto lo ves", not f.Visible)
end
fin()
