-- Todos los ataques se dibujan, normales y despertados (reworks), sin errores y no dejan basura.
M.ponerImagenes(M.EFECTOS or {})
M.iniciar(FUENTES)
M.avanzar(1)
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
teletransportar(j, 0, -130)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local e = J.estado(j)
local usos = contarUsos()
local dibujos = M.workspace.Efectos
local function guardada(x) return x:IsA("BasePart") and x.Position.Y > 3900 end -- estacionada allá arriba para volver a usarse
local function cuantos() -- sin contar cuerpos de enemigos ni piezas guardadas
	local n, guardadas = 0, 0
	for _, x in dibujos:GetChildren() do
		if guardada(x) then guardadas += 1 elseif x.ClassName ~= "Model" and x.Name ~= "Rastro" then n += 1 end -- (las flechas del piso, hacia la misión, sí se quedan)
	end
	return n, guardadas
end
-- ¿Se te ve el cuerpo? De espaldas a un muro la cámara se te mete en la nuca, y ahí no se dibuja nada.
local function seTeVe()
	local si = false
	M.lanzarEn(j, function() si = M.modulo("Players/Ana/PlayerScripts/Dibujo").tuCuerpo() ~= nil end)
	return si
end
local maximo, sinDibujo, malEquipado = 0, {}, {}
for paso, rareza in { 1, 5, 8 } do -- por rareza y rework (0, I y II), para que las recargas largas ya hayan terminado
	for _, f in Hab.Orden do
		local tipo = Hab.Familias[f].tipo
		darReliquia(j, f, rareza, 30, paso - 1)
		local clave = f .. "|" .. rareza
		if atr(j, if tipo == "arma" then "Arma" else "Poder") ~= clave or atr(j, "Modo") ~= tipo then table.insert(malEquipado, clave) end
		for i = 1, 4 do
			e.energia = 200
			e.partida.atributos.Energia = 50
			e.entidad.invulnerable = 1e9
			M.avanzar(0.3)
			if not seTeVe() then -- con las embestidas va a dar a cualquier rincón
				teletransportar(j, 0, -130)
				M.avanzar(0.5)
			end
			local antes, van, seVio, donde = M.instancias, usos(j), false, raiz(j).Position
			atacar(j, i)
			for _ = 1, 10 do
				M.avanzar(0.25)
				maximo = math.max(maximo, cuantos())
				seVio = seVio or M.dibujos(j) > 0 -- los dibujos grandes se vuelven a usar: no crean piezas
			end
			if not (seVio or M.instancias - antes >= 3) or usos(j) ~= van + 1 then table.insert(sinDibujo, `{clave}/{i} ({if usos(j) ~= van + 1 then "no se usó" else "no se vio"}, en {donde})`) end
		end
	end
end
-- con la espalda en un muro la cámara se te pega: tu golpe sale más chico, no desaparece
local function golpe(x, z, grados) -- cuánto mide lo más grande que se dibuja junto a ti, cuánto llena la pantalla, y a cuánto está la cámara
	local a, mide, llena = math.rad(grados), 0, 0
	teletransportar(j, x, z)
	M.avanzar(0.4)
	mirar(j, raiz(j).Position + v3(math.cos(a) * 20, 0, math.sin(a) * 20))
	M.avanzar(0.8)
	e.energia = 200
	local cam = (j.d.camara.CFrame.Position - raiz(j).Position).Magnitude
	atacar(j, 1)
	for _ = 1, 4 do
		M.avanzar(0.1)
		for _, m in M.workspace:GetChildren() do
			for _, p in if m.Name == "Motas" and m.d.lado == j then m:GetChildren() else {} do
				local g = p:FindFirstChild("Estampa")
				if g and g.ClassName == "BillboardGui" and g.Enabled and (p.Position - raiz(j).Position).Magnitude < 6 then
					mide = math.max(mide, g.Size.X.Scale)
					llena = math.max(llena, g.Size.X.Scale / (j.d.camara.CFrame.Position - p.Position).Magnitude)
				end
			end
		end
	end
	M.avanzar(0.8)
	return mide, llena, cam
end
local pegado, cerca, libre = {}, 0, 0
for _, f in Hab.Orden do
	darReliquia(j, f, 5, 30, 1)
	local mide, llena, cam = golpe(197.5, -40, 180) -- contra el risco del refugio, donde no hay a quién apuntarle
	cerca = math.max(cerca, cam)
	if not (mide > 1 and llena < 1.6) then table.insert(pegado, `{f} mide {math.round(mide * 10) / 10} y llena {math.round(llena * 10) / 10}`) end
end
libre = golpe(150, -40, 180)
revisar("Con la espalda en un muro tu golpe básico se dibuja y no te tapa la pantalla", cerca > 4 and cerca < 6 and #pegado == 0 and libre > 8, `cámara a {math.round(cerca * 10) / 10}, en campo abierto mide {math.round(libre)}; mal: {table.concat(pegado, ", ")}`)
-- lo que avienta un enemigo es más chico que lo tuyo, y lo esculpido se achica al pasar junto a la cámara: nada tapa la pantalla
local mide, lejos, cerquita, talla, larga = {}, 0, 0, 0, {}
M.lanzarEn(j, function()
	local Vfx, Ataques = M.modulo("Players/Ana/PlayerScripts/Vfx"), M.modulo("Players/Ana/PlayerScripts/Ataques")
	local dibujo, aqui = Vfx.dibujo, j.Character.HumanoidRootPart.Position
	Vfx.dibujo = function(que, pos, tam, ...)
		if string.find(que, "Bola$") then table.insert(mide, tam) end
		return dibujo(que, pos, tam, ...)
	end
	for i, f in { "Maldicion", "Hielo", "Fuego" } do -- los tres que avientan los enemigos chicos
		Ataques.proyectil(-i, f, aqui, v3(0, 0, -1), 60, 30, 3, 0, 1)
		Ataques.proyectil(-i - 10, f, aqui, v3(0, 0, -1), 60, 30, 3, 0, 1, true)
	end
	Vfx.dibujo, talla = dibujo, Vfx.talla
	local camara = j.d.camara.CFrame.Position
	local pieza = Vfx.cuerpo("EscarabajoOro")
	Vfx.llevar(pieza, M.CFrame.new(camara + v3(0, 0, -40)), v3(1, 1, 1))
	lejos = pieza[1].p.Size.X
	Vfx.llevar(pieza, M.CFrame.new(camara + v3(0, 0, -3)), v3(1, 1, 1))
	cerquita = pieza[1].p.Size.X
	for i, d in { 40, 16, 10 } do -- una de 16 studs de largo: con la cámara a 10 (la espalda en un muro) su punta llegaría hasta ella
		Vfx.llevar(pieza, M.CFrame.new(camara + v3(0, 0, -d)), v3(1, 1, 16 / pieza[1].tam.Z))
		larga[i] = pieza[1].p.Size.Z
	end
	Vfx.quita(pieza)
end)
revisar("Lo que avienta un enemigo se ve más chico que lo tuyo", #mide == 6 and mide[2] < mide[1] * 0.7 and mide[4] < mide[3] * 0.7 and mide[6] < mide[5] * 0.7 and talla == 1, `{#mide} dibujos, talla {talla}`)
revisar("Lo que pasa junto a la cámara se achica", cerquita < lejos * 0.2, `{cerquita} contra {lejos}`)
revisar("Con la cámara de siempre, una pieza larga sale entera", math.abs(larga[1] - 16) < 0.1 and math.abs(larga[2] - 16) < 0.1, `{larga[2]} contra {larga[1]}`)
revisar("Y pegada a un muro, su punta no se le acerca", 10 - larga[3] / 2 > 5.5, `llega a {10 - larga[3] / 2}`)
M.avanzar(3)
-- cada sonido que se pide por su nombre existe (uno mal escrito no falla: sólo no se oye)
local sonidos, mudos = fuente("StarterPlayer/StarterPlayerScripts/Dibujo") or fuente("StarterPlayer/StarterPlayerScripts/Cliente/Dibujo"), {}
local function revisarSonidos(n)
	for letra, sigue in string.gmatch(n.fuente or "", "sonido%(%s*\"([%w]+)\"(%s*%.*)") do
		local nombre = if string.find(sigue, "..", 1, true) then letra .. "1" else letra -- "ave" .. número: al menos el primero
		if not string.find(sonidos.fuente, "%f[%w]" .. nombre .. " = { id = ") and not table.find(mudos, nombre) then table.insert(mudos, nombre) end
	end
	for _, h in n.children or {} do revisarSonidos(h) end
end
revisarSonidos(FUENTES)
revisar("Todos los sonidos que se piden existen", #mudos == 0, table.concat(mudos, " "))
revisar("Equipa todas las reliquias en 3 rarezas", #malEquipado == 0, table.concat(malEquipado, " "))
revisar("Todas las habilidades se usan y se dibujan", #sinDibujo == 0, table.concat(sinDibujo, " "))
teletransportar(j, 0, 20) -- lejos de los espíritus, que siguen disparando
M.avanzar(6)
local queda = ""
for _, x in dibujos:GetChildren() do
	if x.ClassName ~= "Model" and x.Name ~= "Rastro" and not guardada(x) then queda ..= ` {x.ClassName}/{x.Material.Name}/{x.Transparency}/{x.Size}/hijos {#x:GetChildren()}` end
end
local sueltas, guardadas = cuantos()
revisar("Los efectos se borran solos", sueltas == 0, `{sueltas}{queda}`)
revisar("…y las piezas que se guardan para volver a usarse no se amontonan", guardadas <= 60, `{guardadas}`)
revisar("Piezas de efecto a la vez (una persona)", maximo < 260, maximo)
fin()
