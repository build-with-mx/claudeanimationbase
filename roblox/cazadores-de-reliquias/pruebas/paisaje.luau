-- El mundo de pixel art: cada bloque marcado se cubre con su pieza, sigue chocando igual, el cielo cambia con la zona y, si algo
-- no llega, se queda lo de antes.
local kits = {}
for _, t in { "Plantas", "Riscos", "Ruinas", "Alborada" } do -- los campamentos no llegan, a propósito
	if fuente("ServerScriptService/Juego/Fichas/" .. t) then kits[t] = piezasDe(t) end
end
M.ponerModelos(kits)
local CARAS = { "Ft", "Bk", "Lf", "Rt", "Up", "Dn" }
local imagenes = { "Llama", "LlamaTinte", "Humo", "Polvo", "Destello", "Hoja", "Chispa", "Luciernaga", "Rombo", "Sol", "Luna", "Eclipse" }
for _, c in { "Ruinas", "Selva", "Sangre", "Guerra" } do for _, k in CARAS do table.insert(imagenes, `Cielo{c}_{k}`) end end
M.ponerImagenes(imagenes)
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local mapa, Lighting = M.workspace.Mapa, M.servicios.Lighting
local antes = #mapa:GetChildren()
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local function visto(f) local x M.lanzarEn(j, function() x = f() end) return x end
local function escondido(p) local m = p:FindFirstChildOfClass("SpecialMesh") return p.Transparency >= 0.99 or (m ~= nil and m.Scale.Magnitude == 0) end

-- ===== Marcas del servidor =====
local guias, grupos = 0, {}
for _, p in mapa:GetChildren() do
	if p:GetAttribute("Traje") then
		guias += 1
		revisar(`{p:GetAttribute("Traje")}: marca completa`, p:GetAttribute("TrajeEn") ~= nil and p:GetAttribute("TrajeMas") ~= nil and p:GetAttribute("Cubre") ~= nil)
	end
	local g = p:GetAttribute("Cubre")
	if g then grupos[g] = (grupos[g] or 0) + 1 end
end
revisar("El mapa dice cuántas cosas hay que vestir", guias > 150 and mapa:GetAttribute("Trajes") == guias, `{guias} de {mapa:GetAttribute("Trajes")}`)

-- ===== Lo que ve Ana =====
local paisaje = visto(function() return M.workspace:FindFirstChild("Paisaje") end)
revisar("Cada pantalla tiene su paisaje", paisaje ~= nil and paisaje.d.lado == j)
local n, chocan, mal = 0, 0, {}
for _, p in paisaje:GetDescendants() do
	if p:IsA("BasePart") then
		n += 1
		if p.CanCollide or p.CanQuery or p.CanTouch or not p.Anchored then chocan += 1 end
		if p.Position ~= p.Position or p.Size.Magnitude > 260 then table.insert(mal, p.Name) end
	end
end
revisar("Hay paisaje, y no estorba a nadie", n > 700 and chocan == 0, `{n} piezas, {chocan} estorban`)
revisar("Ninguna pieza sale gigante ni perdida", #mal == 0, table.concat(mal, " "))
revisar("Cabe en un celular", n < 4200, n)
local sinTapar, tapados = {}, 0
for _, p in mapa:GetChildren() do
	local lider = p:GetAttribute("Traje")
	if lider == "Risco" or lider == "Roca" or lider == "Arbol" or lider == "Hiedra" or lider == "FlorC" then
		if visto(function() return escondido(p) end) then tapados += 1 else table.insert(sinTapar, lider) end
		if p.Name == "Acantilado" or p.Name == "Roca" then revisar(`{lider}: el bloque sigue chocando y tapando la cámara`, p.CanCollide and p.CanQuery and p.Transparency < 0.25) end
	end
end
revisar("Los bloques de abajo ya no se ven", #sinTapar == 0 and tapados > 60, `{tapados} tapados, a la vista: {table.concat(sinTapar, " ")}`)
local tiendas, tapadas = 0, 0
for _, p in mapa:GetChildren() do
	if p:GetAttribute("Traje") == "Tienda" then
		tiendas += 1
		if visto(function() return escondido(p) end) then tapadas += 1 end
	end
end
revisar("Si unas piezas no llegan, se quedan sus bloques", tiendas == 3 and tapadas == 0, `{tapadas} de {tiendas}`)
revisar("El servidor no pierde ni una pieza del mapa", #mapa:GetChildren() == antes, `{antes} → {#mapa:GetChildren()}`)

-- ===== Los lugares apartados: sólo se cargan cuando vas =====
local function cuelga(cual) return visto(function() local f = paisaje:FindFirstChild(cual) return f and #f:GetChildren() or 0 end) end
revisar("Los lugares apartados no pesan mientras estás lejos", cuelga("Alba") + cuelga("Fundicion") + cuelga("Nido") + cuelga("Abismo") == 0, `Alba {cuelga("Alba")}, Fundición {cuelga("Fundicion")}, Nido {cuelga("Nido")}, Abismo {cuelga("Abismo")}`)
teletransportar(j, -176, -470) M.avanzar(3)
local torre = cuelga("Alba")
revisar("Al acercarte a la piedra de Alba, su cima se va vistiendo", torre > 60, torre)
revisar("…y sólo la suya", cuelga("Fundicion") + cuelga("Nido") + cuelga("Abismo") == 0)
teletransportar(j, 0, 30) M.avanzar(12)
revisar("Si te alejas un momento, sigue ahí", cuelga("Alba") == torre)
M.avanzar(14)
revisar("Al rato de irte, se guarda", cuelga("Alba") == 0)
teletransportar(j, -176, -470) M.avanzar(1)
revisar("Al volver, sale entera otra vez", cuelga("Alba") == torre, `{cuelga("Alba")} de {torre}`)
teletransportar(j, 0, 30) M.avanzar(1)

-- ===== Cielo y aire de cada zona =====
local function cielo() return visto(function() local s = Lighting:FindFirstChildOfClass("Sky") return s and s.Name, #Lighting:GetChildren() end) end
for _, z in { { "Pueblo", 0, 30 }, { "Templo", 0, -500 }, { "Tumba", -246, -260 }, { "Campo", 246, -260 }, { "ZonaRoja", 0, 170 }, { "Ruinas", 0, -150 } } do
	e.entidad.invulnerable = 1e9
	teletransportar(j, z[2], z[3]) M.avanzar(4)
	local c = Config.Climas[Config[z[1]].clima]
	revisar(`{Config[z[1]].nombre}: su cielo pintado`, cielo() == "Cielo" .. c.cielo, cielo())
	revisar("…uno solo a la vez", visto(function() local k = 0 for _, x in Lighting:GetChildren() do if x:IsA("Sky") then k += 1 end end return k end) == 1)
	revisar("…y su color queda en su lugar después del parpadeo", visto(function()
		for _, x in Lighting:GetDescendants() do
			if x:IsA("ColorCorrectionEffect") and x.Enabled and math.abs(x.TintColor.R - c.tinte.R) + math.abs(x.TintColor.B - c.tinte.B) < 0.03 then return true end
		end
		return false
	end))
end
-- cruzar varias puertas seguidas no deja un cielo equivocado
for _, z in { { 0, -500 }, { 0, 170 }, { 0, 30 } } do teletransportar(j, z[1], z[2]) M.avanzar(0.35) end
M.avanzar(4)
revisar("Entrar y salir rápido deja el cielo correcto", cielo() == "CieloRuinas", cielo())
local aire = paisaje:FindFirstChild("Aire")
local soltando = 0
for _, x in aire:GetChildren() do if x:IsA("ParticleEmitter") and x.Enabled then soltando += 1 end end
revisar("Flotan hojas y polvo alrededor de ti", soltando == 2 and (aire.Position - raiz(j).Position).Magnitude < 14, soltando)
M.avanzar(10)
local viejas = 0
for _, x in aire:GetChildren() do if x:IsA("ParticleEmitter") and not x.Enabled then viejas += 1 end end
revisar("…y las de otras zonas no se amontonan", viejas == 0, viejas)

-- ===== Fuego de pixel art =====
local llamas, dePixel = 0, 0
for _, p in mapa:GetDescendants() do
	if p:IsA("ParticleEmitter") and p:GetAttribute("Tono") ~= nil or p:IsA("Fire") then
		llamas += 1
		if p:IsA("ParticleEmitter") then dePixel += 1 end
	end
end
revisar("Todo el fuego del mapa es el de cuadritos", llamas > 20 and dePixel == llamas, `{dePixel} de {llamas}`)
fin()
