-- Los lugares: luz y música propias, el escenario que reacciona, la lava, los límites de cada arena y el coliseo.
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, Combate = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local Guerra = M.modulo("ServerScriptService/Juego/EscenarioGuerra")
local Lighting, mapa = M.servicios.Lighting, M.workspace.Mapa
local j = M.entrar("Ana")
local r = robot(j)
M.avanzar(3)
local e = J.estado(j)
e.partida.nivel = 30
local function musica() -- la bocina que se oye: hay dos y se turnan
	local cual = M.servicios.SoundService:FindFirstChild("Musica")
	for _, s in M.servicios.SoundService:GetChildren() do if s.Name == "Musica2" and s.Volume > cual.Volume then cual = s end end
	return cual
end
local function visto(f) local x M.lanzarEn(j, function() x = f() end) return x end -- lo que ve Ana en su pantalla
local function igual(a, b) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02 end

-- ===== Luz, cielo y música de cada zona =====
local pistas = {}
for _, z in { { "Pueblo", 0, 30 }, { "Ruinas", 0, -150 }, { "Templo", 0, -500 }, { "Tumba", -246, -260 }, { "Campo", 246, -260 }, { "Fundicion", 1967, -560 }, { "Nido", 2045, 560 }, { "Abismo", -2045, 560 }, { "ZonaRoja", 0, 170 }, { "Pueblo", 0, 30 } } do
	e.entidad.invulnerable = 1e9
	teletransportar(j, z[2], z[3]) M.avanzar(4)
	local c = Config.Climas[Config[z[1]].clima]
	revisar(`{Config[z[1]].nombre}: su propia luz y cielo`, visto(function()
		local aire = Lighting:FindFirstChildOfClass("Atmosphere")
		return math.abs(Lighting.ClockTime - c.hora) < 0.05 and math.abs(Lighting.Brightness - c.brillo) < 0.05 and igual(aire.Color, c.aire) and math.abs(aire.Haze - c.bruma) < 0.05
	end), visto(function() return `hora {Lighting.ClockTime}, brillo {Lighting.Brightness}` end))
	local suena = false
	for _, s in M.ultimosSonidos do suena = suena or "rbxassetid://" .. s.id == musica().SoundId end
	revisar("…y suena su música", suena and musica().Volume > 0.1, musica().SoundId)
	pistas[c.musica] = musica().SoundId
	-- la luz de los techos no puede ganarle a la de afuera: Roblox dejaría de distinguir adentro y afuera
	revisar("…con sombras posibles", c.techado.R <= c.afuera.R + 0.001 and c.techado.G <= c.afuera.G + 0.001 and c.techado.B <= c.afuera.B + 0.001)
end
local distintas = {}
for _, p in pistas do distintas[p] = true end
local n = 0
for _ in distintas do n += 1 end
revisar("Ocho músicas distintas", n == 8, n)

-- ===== Cada arena: se entra caminando, no se sale trepando y todos los rincones donde se pelea tienen piso =====
local bajos = 0
for _, p in mapa:GetDescendants() do if p:IsA("BasePart") then bajos += 1 end end
revisar("El mundo entero cabe en un celular", bajos < 4100, `{bajos} piezas`)
local filtro = { FilterDescendantsInstances = { mapa } }
for tipo, entrada in { JefePiedra = "EntradaTemplo", JefeFaraon = "EntradaTumba", JefeGuerra = "EntradaCampo" } do
	local base, zona = BASES[tipo], Config.Enemigos[tipo].jefe.zona
	revisar(`{tipo}: la flecha de la misión tiene a dónde apuntar`, mapa:FindFirstChild(entrada) ~= nil)
	-- entra caminando desde afuera y llega al centro
	local afuera, centro = base * v3(0, 0, 112), base * v3(0, 0, 14)
	e.entidad.invulnerable = 1e9
	teletransportar(j, afuera.X, afuera.Z)
	r.destino, r.cerca = centro, 5
	M.avanzar(9)
	r.destino = nil
	revisar("…se entra caminando", plano(raiz(j).Position - centro).Magnitude < 9, `a {math.floor(plano(raiz(j).Position - centro).Magnitude)} del centro`)
	-- piso parejo en todo el lugar de la pelea (con un tope para saltar escalones)
	local malos, alto = 0, 0
	for x = -54, 54, 6 do
		for z = -54, 54, 6 do
			if (tipo ~= "JefeFaraon" or math.abs(x) < 24) and x * x + z * z < 54 * 54 then
				local p = base * v3(x, 30, z)
				local t = M.workspace:Raycast(p, v3(0, -40, 0), filtro)
				if not t or t.Position.Y > 0.42 or t.Position.Y < -0.3 then malos += 1 end
				if t then alto = math.max(alto, t.Position.Y) end
			end
		end
	end
	revisar("…el piso de la pelea está libre y parejo", malos == 0, `{malos} puntos tapados, lo más alto {math.floor(alto * 100) / 100}`)
	-- desde el centro hacia cualquier lado hay una pared que no se salta, salvo la entrada
	local huecos = 0
	for g = 0, 355, 5 do
		local d = v3(math.sin(math.rad(g)), 0, math.cos(math.rad(g)))
		local tapado = false
		for _, y in { 9.5, 12 } do -- más alto que un salto parado en el piso
			tapado = tapado or M.workspace:Raycast(base * v3(0, y, 0), base:VectorToWorldSpace(d) * 128, filtro) ~= nil
		end
		if not tapado and math.abs(math.sin(math.rad(g)) * 90) > 16 or (not tapado and math.cos(math.rad(g)) < 0) then huecos += 1 end
	end
	revisar("…no hay por dónde salirse", huecos == 0, `{huecos} direcciones abiertas`)
	-- el jefe siempre cabe: nace sin nada encima y la embestida no lo deja adentro de una pared
	local choca = M.workspace:Raycast(base * v3(0, 40, 0), v3(0, -36, 0), filtro)
	revisar("…el jefe cabe parado en el centro", choca == nil)

	-- ===== Se enfurece y el lugar cambia =====
	local marcadas, antes = {}, {}
	for _, p in mapa:GetChildren() do
		if p:GetAttribute("Furia_" .. tipo) then table.insert(marcadas, p) antes[p] = p.Color end
	end
	local function quitar(cuanto)
		M.lanzarEn("servidor", function()
			for x in Combate.entidades do if x.nombre == tipo then x.quitarVida(cuanto) end end
		end)
	end
	if #marcadas > 0 then
		local function como(quiero)
			return visto(function()
				local bien = 0
				for _, p in marcadas do if igual(p.Color, quiero(p)) then bien += 1 end end
				return bien == #marcadas
			end)
		end
		local furioso = function(p) return p:GetAttribute("Furia_" .. tipo) end
		local normal = function(p) return antes[p] end
		quitar(Config.Enemigos[tipo].vida * 0.3) M.avanzar(2)
		revisar("…con más de media vida sigue en calma", como(normal))
		quitar(Config.Enemigos[tipo].vida * 0.3) M.avanzar(2)
		revisar("…a menos de media vida cambia el escenario", como(furioso), `{#marcadas} piezas`)
		-- quien se va de la arena la encuentra en calma al volver, aunque el jefe se haya curado sin él
		teletransportar(j, 0, 30) M.avanzar(1)
		revisar("…desde lejos sigue furioso mientras el jefe siga malherido", como(furioso))
		M.lanzarEn("servidor", function()
			local d = M.workspace.Enemigos:FindFirstChild(tipo)
			d:SetAttribute("Vida", d:GetAttribute("VidaMax"))
		end)
		M.avanzar(2)
		revisar("…y si se cura mientras no estás, no se queda furioso", como(normal))
		teletransportar(j, centro.X, centro.Z)
		quitar(1e6) M.avanzar(2.5)
		revisar("…y al caer el jefe se calma", como(normal))
	else
		print("aviso  " .. tipo .. " todavía no tiene piezas que reaccionen")
		quitar(1e6) M.avanzar(1)
	end
end

-- ===== La lava =====
local pozas, seguros = {}, 0
for x = 228, 384, 3 do
	for z = -338, -182, 3 do
		local p = v3(x, 0, z)
		if Guerra.lava(p) then
			local t = M.workspace:Raycast(p + v3(0, 60, 0), v3(0, -70, 0), filtro)
			if t and t.Position.Y < 1 then table.insert(pozas, p) end
		else
			seguros += 1
		end
	end
end
revisar("Hay lava y hay dónde pelear", #pozas > 30 and seguros > 600, `{#pozas} de lava, {seguros} seguros`)
local base = BASES.JefeGuerra
local function vidaTras(p, segundos, alto)
	e.entidad.invulnerable = 0
	M.lanzarEn("servidor", function() e.entidad.arde = 0 hum(j).Health = hum(j).MaxHealth end)
	local antes = hum(j).Health
	for _ = 1, segundos / 0.1 do
		raiz(j).CFrame = M.CFrame.new(p.X, alto or 3, p.Z)
		J.estado(j).ultimaPos = nil
		M.avanzar(0.1)
	end
	return antes - hum(j).Health
end
if #pozas > 0 then
	-- que el jefe (si volvió) no estorbe la medida
	local arde = vidaTras(pozas[math.ceil(#pozas / 2)], 3)
	revisar("Pisar la lava quema", arde > 15 and arde < hum(j).MaxHealth * 0.6, `{math.floor(arde)} de vida en 3 s`)
	M.lanzarEn("servidor", function() hum(j).Health = hum(j).MaxHealth end)
	M.avanzar(3)
	revisar("Volando por encima no", vidaTras(pozas[math.ceil(#pozas / 2)], 2, 9) < 1)
end
local fuera = base * v3(0, 0, 70)
revisar("En el puente de la entrada tampoco", vidaTras(fuera, 2) < 1 and not Guerra.lava(fuera))
local quema = 0
for x = -56, 56, 4 do
	for z = -56, 56, 4 do
		if x * x + z * z < 56 * 56 and Guerra.lava(base * v3(x, 0, z)) then quema += 1 end
	end
end
revisar("En el círculo de la pelea no hay lava", quema == 0, quema)

-- ===== Un jefe que embiste contra una pared se estrella =====
teletransportar(j, 0, 30) M.avanzar(2)
local function jefePiedra() return M.workspace.Enemigos:FindFirstChild("JefePiedra") end
M.avanzar(Config.Enemigos.JefePiedra.reaparece * 0.6)
for _ = 1, 40 do if jefePiedra() then break end M.avanzar(5) end
revisar("El Guardián vuelve", jefePiedra() ~= nil)
local muro
M.lanzarEn("servidor", function()
	muro = M.crear("Part")
	muro.Anchored, muro.Size, muro.CFrame, muro.Name = true, v3(60, 20, 4), M.CFrame.new(0, 10, -538), "MuroDePrueba"
	muro.Parent = mapa
	M.mapaCambio()
end)
e.entidad.invulnerable = 1e9
teletransportar(j, 0, -505) mirar(j, v3(0, 3, -560))
local choques, paso = 0, false
M.mandadosHasta()
for _ = 1, 120 do
	M.avanzar(0.1)
	teletransportar(j, 0, -505)
	for _, t in M.mandadosHasta() do if t == "explosion" then choques += 1 end end
	local g = jefePiedra()
	if g and g.Position.Z > -536 then paso = true end
	if choques > 0 then break end
end
revisar("Al embestir contra una pared se estrella", choques > 0 and not paso, `{choques} choques`)
local donde = jefePiedra().Position
M.avanzar(1)
revisar("…y queda aturdido un momento", (jefePiedra().Position - donde).Magnitude < 1)
muro:Destroy()
M.mapaCambio()

-- ===== Un jefe entre la cámara y tú no te tapa =====
local function solidez()
	return visto(function()
		for _, f in M.workspace:GetChildren() do
			local m = f.Name == "Efectos" and f.d.lado == j and f:FindFirstChild("CuerpoJefePiedra")
			if m then return m:FindFirstChildWhichIsA("BasePart").LocalTransparencyModifier end
		end
	end)
end
M.lanzarEn("servidor", function() for x in Combate.entidades do if x.nombre == "JefePiedra" then x.aturdido = 1e9 end end end)
local g = jefePiedra().Position
teletransportar(j, g.X, g.Z + 22) mirar(j, v3(g.X, 3, g.Z)) M.avanzar(0.8)
revisar("El jefe se ve completo cuando lo tienes enfrente", solidez() == 0, solidez())
mirar(j, v3(g.X, 3, g.Z + 60)) M.avanzar(0.8) -- ahora la cámara queda del lado del jefe
teletransportar(j, g.X, g.Z + 7) mirar(j, v3(g.X, 3, g.Z + 60)) M.avanzar(0.8)
revisar("…y se aclara cuando queda entre la cámara y tú", (solidez() or 0) > 0.7, solidez())
teletransportar(j, g.X, g.Z + 40) M.avanzar(0.8)
revisar("…y vuelve a verse completo", solidez() == 0, solidez())
teletransportar(j, g.X, g.Z + 6) mirar(j, v3(g.X, 3, g.Z)) M.avanzar(0.8)
revisar("Pegado a él y viéndolo de frente también se ve completo", solidez() == 0, solidez())

-- ===== El fuego siempre sube =====
local acostados = 0
for _, x in mapa:GetDescendants() do
	if x:IsA("Fire") then
		local de = x.Parent
		local arriba = if de:IsA("Attachment") then (de.Parent.CFrame * de.CFrame).UpVector else de.CFrame.UpVector
		if arriba.Y < 0.99 then acostados += 1 end
	elseif x:IsA("ParticleEmitter") and x.Parent:IsA("Part") and x.Parent.Shape.Name == "Cylinder" then
		if x.Parent.CFrame:VectorToWorldSpace(M.Vector3.FromNormalId(x.EmissionDirection)).Y < 0.7 then acostados += 1 end
	end
end
revisar("Ningún fuego ni humo sale acostado", acostados == 0, acostados)

-- ===== El coliseo =====
do
	local malos, alto = 0, 0
	for x = -58, 58, 2 do
		for z = -58, 58, 2 do
			if x * x + z * z < 58 * 58 then
				local t = M.workspace:Raycast(v3(x, 30, 300 + z), v3(0, -40, 0), filtro)
				if not t or t.Position.Y > 0.42 then malos += 1 end
				if t and t.Position.Y <= 0.42 then alto = math.max(alto, t.Position.Y) end
			end
		end
	end
	-- sólo sobresalen el cofre, los colmillos del altar y las cuatro columnas: el resto deja ver los avisos de los ataques
	revisar("En el coliseo el piso no tapa los avisos de los ataques", malos < 130, `{malos} de {math.floor(math.pi * 29 * 29)} puntos tapados, lo más alto {math.floor(alto * 100) / 100}`)
end
local cofreRojo
for _, c in mapa:GetChildren() do if c:GetAttribute("CofreId") == "infernal1" then cofreRojo = c end end
for _, d in { { "norte", 0, 205 }, { "sur", 0, 392 }, { "este", 92, 300 }, { "oeste", -92, 300 } } do
	e.entidad.invulnerable = 1e9
	teletransportar(j, d[2], d[3])
	r.destino, r.cerca = v3(0, 0, 300), 5
	M.avanzar(6)
	r.destino = nil
	local cerca = plano(raiz(j).Position - cofreRojo.Position).Magnitude
	revisar(`Al coliseo se entra por el {d[1]} y se alcanza el cofre`, cerca < 6.5, `a {math.floor(cerca * 10) / 10}`)
end
fin()
