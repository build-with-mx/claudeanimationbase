-- Los cuerpos de pixel art de los enemigos chicos: llegan completos, se mueven, reciben golpes, caen y sustituyen a los de bloques aunque lleguen tarde.
M.tardaCuerpos = 6 -- Roblox contesta tarde: primero salen los de bloques
do
	local modelos = {}
	for _, tipo in { "Saqueador", "Centinela", "Espiritu", "Momia", "Chacal", "Esqueleto", "Brujo", "LoboCristal", "Escarchado", "Alfa" } do modelos[tipo] = piezasDe(tipo) end
	M.ponerModelos(modelos)
end
M.iniciar(FUENTES)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Ana")
robot(j)
M.avanzar(1.5)
local function cuerpos(tipo)
	local r = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, m in f:GetChildren() do
				if m.Name == "Cuerpo" .. tipo then table.insert(r, m) end
			end
		end
	end
	return r
end
local function deTipo(tipo)
	for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if m.tipo == tipo then return m end end
end
local carpeta = M.servicios.ReplicatedStorage:FindFirstChild("Cuerpos")
local chicos = { "Saqueador", "Centinela", "Espiritu", "Momia", "Chacal", "Esqueleto", "Brujo", "LoboCristal", "Escarchado", "Alfa" }
M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
local s = deTipo("Saqueador")
teletransportar(j, s.pos.X, s.pos.Z + 16) M.avanzar(0.5)
local antes = cuerpos("Saqueador")[1]
revisar("Mientras Roblox no contesta, salen con el cuerpo de bloques", #carpeta:GetChildren() == 0 and antes ~= nil and antes:FindFirstChild("UpperTorso") == nil)
M.avanzar(20)
local faltan = {}
for _, t in chicos do
	local m = carpeta:FindFirstChild(t)
	if not m or #m:GetChildren() ~= m:GetAttribute("Piezas") or #m:GetChildren() < 16 then table.insert(faltan, t) end
end
revisar("Los 10 cuerpos llegan completos", #faltan == 0, table.concat(faltan, ", "))
local viejos = 0
for _, t in chicos do for _, m in cuerpos(t) do if not m:FindFirstChild("UpperTorso") then viejos += 1 end end end
revisar("…y sustituyen a los de bloques que ya andaban por ahí", viejos == 0 and #cuerpos("Saqueador") > 0, viejos)

for _, tipo in chicos do
	local e = deTipo(tipo)
	Config.Enemigos[tipo].velocidad = 0
	local info = Config.Enemigos[tipo]
	teletransportar(j, e.pos.X, e.pos.Z + 13) M.avanzar(1.2)
	local m, mejor = nil, 1e9
	for _, x in cuerpos(tipo) do
		local d = (x:FindFirstChild("LowerTorso").Position - e.raiz.Position).Magnitude
		if d < mejor then m, mejor = x, d end
	end
	if not m then revisar(`{tipo}: tiene cuerpo`, false) continue end
	-- de pie: pies en el piso, de su tamaño y en su lugar (el que flota, arriba)
	local bajo, alto, lejos, bien
	local piso = e.casa.Y
	for _ = 1, 10 do -- si justo estaba agachado o a medio ataque, se le espera
		bajo, alto, lejos = 1e9, -1e9, 0
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "Arma" and p.Name ~= "Adorno" then
				bajo, alto = math.min(bajo, p.Position.Y), math.max(alto, p.Position.Y)
				lejos = math.max(lejos, (p.Position - e.raiz.Position).Magnitude)
			end
		end
		bien = mejor < info.altura and bajo > piso - 0.3 and bajo < piso + info.altura * 0.6 and alto - bajo > info.altura * 0.3 and alto - piso < info.altura * 1.7 and lejos < info.altura * 1.6
		if bien then break end
		M.avanzar(0.35)
	end
	revisar(`{tipo}: de su tamaño y en su lugar`, bien,
		string.format("de %.1f a %.1f sobre el piso, mide %.1f", bajo - piso, alto - piso, info.altura))
	-- respira: algo se mueve aunque esté quieto; y al golpear, se mueve mucho más
	local mano = m:FindFirstChild(if m:FindFirstChild("Quijada") then "Head" else "RightHand") -- las fieras tienen las manos bien plantadas: se les ve en la cabeza
	local function recorre(segundos, antesDe)
		local suma, previo = 0, mano.Position
		if antesDe then antesDe() end
		for _ = 1, math.floor(segundos * 30) do
			M.avanzar(1 / 30)
			suma += (mano.Position - previo).Magnitude
			previo = mano.Position
		end
		return suma
	end
	Config.Enemigos[tipo].alerta = 0
	e.objetivo, e.listo = nil, 1e9
	M.avanzar(2.5) -- que termine el ataque que ya hubiera empezado…
	local quieto = 1e9
	for _ = 1, 4 do quieto = math.min(quieto, recorre(0.8)) end -- a veces, parado, juega con su arma: cuenta el rato más tranquilo
	local gesto = if info.alcance > 20 then "orbes" else "golpe"
	local pega = recorre(0.8, function() M.modulo("ServerScriptService/Juego/Combate").efecto("gesto", e.pos, { raiz = e.raiz, gesto = gesto, dur = 0.6 }) end)
	revisar(`{tipo}: quieto respira y al atacar se nota`, quieto > 0.001 and pega > quieto + 1.5, string.format("%.2f → %.2f studs", quieto, pega))
	-- golpe recibido: destello con borde negro que se quita, y se dobla
	M.lanzarEn("servidor", function() e.entidad.quitarVida(1, M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad, "Espada") end)
	M.avanzar(0.05)
	local brilla = m:FindFirstChildOfClass("Highlight") ~= nil
	M.avanzar(0.4)
	revisar(`{tipo}: destello al recibir un golpe`, brilla and m:FindFirstChildOfClass("Highlight") == nil)
	-- al caer se tiñe: no le queda el dibujo pegado
	M.lanzarEn("servidor", function() e.entidad.quitarVida(1e9, M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad, "Fuego") end)
	M.avanzar(0.6)
	local pintado = false
	for _, x in M.workspace:GetDescendants() do
		if x:IsA("MeshPart") and x.d.lado == j and x.Name == "UpperTorso" and x.TextureID == "" then pintado = true end
	end
	revisar(`{tipo}: cae con su efecto`, pintado)
	M.avanzar(2.5)
	local queda = 0
	for _, x in cuerpos(tipo) do if x == m then queda += 1 end end
	revisar(`{tipo}: no deja su cuerpo tirado`, queda == 0)
end
fin()
