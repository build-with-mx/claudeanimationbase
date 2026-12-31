-- MINUTOS: 6
-- La pelea entre jugadores vista por quien recibe el golpe: el gigante de los ataques más fuertes sale detrás de quien ataca (nunca encima de
-- tu cámara), quien lo lanza lo ve donde siempre, el rival que te queda pegado a la cámara se aclara, y si te pegan por la espalda una flecha
-- dice de dónde. Y al revés: con el rival pegado, a quien ataca no se le viene encima su propio gigante; y contra un jefe le sale a un lado,
-- no escondido detrás de él.
--   simular.py … victima [--dato familia=Hielo,Rayo jefe=JefeDios]
-- PARTES: parte=gigantes | parte=cerca | parte=pegado | parte=jefe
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
	local GRANDES = { Segador = true, SegadorBrazo = true, HalconCuerpo = true, HalconAlaD = true, HalconAlaI = true, AgujeroNegro = true,
		ColosoBusto = true, CarceleroBusto = true, TortugaCuerpo = true, TortugaCabeza = true, CaballoMar = true }
	if D.parte == "jefe" then -- los que caen sobre el blanco: entre jugadores se miden de otro modo
		for _, x in { "BallenaCabeza", "BallenaLomo", "BallenaTalle", "FlorCaliz", "FlorPetalo" } do GRANDES[x] = true end
	end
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
	-- Con el rival a siete studs, que es como más se pelea: lo gigante tiene que caber en la pantalla del celular de quien ataca, y no pegado a
	-- su cámara.
	if D.parte == "pegado" or not D.parte then
		local cortados, pegados, vistos = {}, {}, 0
		for _, familia in Hab.Orden do
			if D.familia and not table.find(string.split(D.familia, ","), familia) then continue end
			darReliquia(beto, familia, 9, 50, 0)
			frente(-40, 190, 7) -- en la zona roja: en el prado no son rivales y el ataque apuntaría lejos
			M.avanzar(2.5)
			eb.entidad.invulnerable, ea.entidad.invulnerable, eb.energia, eb.recargas = 1e9, 1e9, 200, {}
			frente(-40, 190, 7)
			M.avanzar(0.3)
			atacar(beto, 4, Hab.Familias[familia].tipo)
			-- lo que cabe y a cuánto está, en promedio mientras se ve (la Espada, el Fénix y la Guadaña entran barriendo desde fuera de la pantalla)
			local cuadros, caben, lejos = 0, 0, 0
			for _ = 1, 18 do
				M.avanzar(0.1)
				local piezas = gigante(beto)
				if #piezas == 0 then continue end
				local n, dentro = 0, 0
				M.lanzarEn(beto, function()
					local cam = M.workspace.CurrentCamera
					local alto = math.tan(math.rad(cam.FieldOfView / 2))
					for _, p in piezas do
						if p.Position.Y > 0 then
							local q = cam.CFrame:PointToObjectSpace(p.Position)
							n += 1
							if -q.Z > 10 and math.abs(q.Y) < -q.Z * alto and math.abs(q.X) < -q.Z * alto * 2.1 then dentro += 1 end
						end
					end
				end)
				local donde = medio(piezas)
				if n > 0 and donde then
					cuadros += 1
					caben += dentro / n
					lejos += plano(donde - camara(beto).Position).Magnitude
				end
			end
			if cuadros > 0 then
				vistos += 1
				caben, lejos = caben / cuadros * 100, lejos / cuadros
				if D.dice then print(string.format("PEGADO %s: cabe el %.0f%%, a %.1f studs de la cámara (%d cuadros)", familia, caben, lejos, cuadros)) end
				if caben < 50 then table.insert(cortados, string.format("%s %.0f%%", familia, caben)) end
				if lejos < 25 then table.insert(pegados, string.format("%s a %.1f", familia, lejos)) end
			end
			M.avanzar(1.5)
		end
		revisar("Con el rival pegado, quien ataca ve entero a su gigante", vistos > 0 and #cortados == 0, table.concat(cortados, " · "))
		revisar("Y no se le viene encima a su cámara", #pegados == 0, table.concat(pegados, " · "))
	end
	-- Contra un jefe, que es más grande que casi todo: lo gigante se ve (ni fuera de la pantalla ni tapado por él).
	if D.parte == "jefe" or not D.parte then
		local tipo = D.jefe or "JefePiedra"
		local info = M.modulo("ReplicatedStorage/Compartido/Config").Enemigos[tipo]
		info.velocidad = 0
		local m
		for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == tipo then m = x end end
		local casa, hacia = m.casa, m.mira
		local lugar = casa + hacia * (info.radio + 6)
		local function espera(s) -- el jefe, quieto en su sitio
			for _ = 1, math.ceil(s * 10) do
				m.pos, m.mira, m.ocupado, m.listo, m.vida, m.vidaMax = v3(casa.X, m.pos.Y, casa.Z), hacia, 0, 1e9, 1e9, 1e9
				M.avanzar(0.1)
			end
		end
		local tapados, vistos = {}, 0
		teletransportar(ana, -52, -30)
		teletransportar(beto, lugar.X, lugar.Z)
		mirar(beto, casa)
		espera(8)
		-- qué parte de su gigante ve Beto, en promedio, si ataca viendo hacia `meta`
		local function mide(familia, meta)
			darReliquia(beto, familia, 3, 50, 0)
			teletransportar(beto, lugar.X, lugar.Z)
			mirar(beto, meta)
			espera(2.2)
			eb.energia, eb.recargas = 200, {}
			M.lanzarEn("servidor", function() M.modulo("ReplicatedStorage/Compartido/Remotos").NoSalio:FireClient(beto, familia .. 4) end) -- si ya lo había usado
			espera(0.1)
			mirar(beto, meta)
			atacar(beto, 4, Hab.Familias[familia].tipo)
			local cuadros, ve = 0, 0
			for _ = 1, 18 do
				espera(0.1)
				local n, bien = 0, 0
				local piezas = gigante(beto)
				M.lanzarEn(beto, function()
					local cam = M.workspace.CurrentCamera
					local alto = math.tan(math.rad(cam.FieldOfView / 2))
					local b = cam.CFrame:PointToObjectSpace(v3(casa.X, info.altura * 0.5, casa.Z))
					local suya = -cam.CFrame:PointToObjectSpace(raiz(beto).Position).Z -- (un jefe entre la cámara y uno se vuelve transparente)
					for _, p in piezas do
						if p.Position.Y > 0 and p.Position.Y < 200 then
							local q = cam.CFrame:PointToObjectSpace(p.Position)
							local x, y = q.X / -q.Z, q.Y / -q.Z
							n += 1
							local cabe = -q.Z > 10 and math.abs(y) < alto and math.abs(x) < alto * 2.1
							local tras = -b.Z > suya and q.Z < b.Z and math.abs(x - b.X / -b.Z) < info.radio * 1.2 / -b.Z and y < (b.Y + info.altura * 0.5) / -b.Z
							if cabe and not tras then bien += 1 end
						end
					end
				end)
				if n > 0 then
					cuadros += 1
					ve += bien / n
				end
			end
			espera(1.5)
			return if cuadros > 0 then ve / cuadros * 100 else nil
		end
		for _, familia in Hab.Orden do
			if D.familia and not table.find(string.split(D.familia, ","), familia) then continue end
			local ve = mide(familia, casa)
			if ve then
				vistos += 1
				if D.dice then print(string.format("JEFE %s: se ve el %.0f%%", familia, ve)) end
				if ve < 45 then table.insert(tapados, string.format("%s %.0f%%", familia, ve)) end
			end
		end
		revisar("Contra un jefe, tu gigante no queda escondido detrás de él", vistos > 0 and #tapados == 0, table.concat(tapados, " · "))
		-- y con el jefe a la espalda de tu cámara (huyes y le pegas), tu gigante sale enfrente, donde lo ves
		local atras = {}
		M.camaraDe[beto] = function(r) -- como la de Roblox: no voltea con el personaje, que sí se da la vuelta para pegar
			return M.CFrame.lookAt(r.Position - hacia * beto.d.zoom + v3(0, 6, 0), r.Position + v3(0, 2, 0))
		end
		for _, familia in { "Runas", "Cosmos" } do
			local ve = mide(familia, casa + hacia * 200)
			if D.dice then print(string.format("DE ESPALDAS %s: se ve el %.0f%%", familia, ve or -1)) end
			if not ve or ve < 80 then table.insert(atras, string.format("%s %.0f%%", familia, ve or -1)) end
		end
		M.camaraDe[beto] = nil
		revisar("Con el jefe a la espalda, tu gigante sale enfrente", #atras == 0, table.concat(atras, " · "))
	end
	local solo = D.parte == "pegado" or D.parte == "jefe"
	local encima, detras, suyo, salieron = {}, {}, {}, 0
	for _, familia in if solo then {} else Hab.Orden do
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
	if not solo then
	revisar("Salen los gigantes en la pantalla de quien recibe", salieron >= (if D.familia then 1 else 12), salieron)
	revisar("Ninguno le queda encima de la cámara", #encima == 0, table.concat(encima, " · "))
	revisar("Los ve detrás de quien la ataca", #detras == 0, table.concat(detras, " · "))
	revisar("Quien los lanza los ve enfrente, como siempre", #suyo == 0, table.concat(suyo, " · "))
	end
end

if D.parte == "cerca" or not D.parte then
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
