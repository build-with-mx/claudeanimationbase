-- La reliquia que sale de un cofre: la escena enseña la que es, sin tapar nada ni dejar nada tirado, y el menú dice de dónde sale cada una.
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Habilidades = M.modulo("ReplicatedStorage/Compartido/Habilidades")
for _, x in Config.Enemigos do x.alerta = 0 end
local function cofreDe(id) for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("CofreId") == id then return x end end end
local a = M.entrar("Ana", 71)
robot(a)
M.avanzar(4)
local p = J.estado(a).partida
p.mision = mision("fin")

local D
M.lanzarEn(a, function() D = M.modulo("Players/Ana/PlayerScripts/Menu/Datos") end)
local mal = {}
for _, id in Habilidades.Orden do
	local dice, origen = nil, Habilidades.Familias[id].origen
	M.lanzarEn(a, function() dice = D.deDonde(id) end)
	if (string.find(dice, "Sólo lo suelta", 1, true) ~= nil) ~= (origen == "jefe") or (string.find(dice, "cofres", 1, true) ~= nil) ~= (origen == nil) then table.insert(mal, `{id} ({origen or "cofres"}): {dice}`) end
end
revisar("Cada reliquia dice de dónde sale de verdad", #mal == 0, table.concat(mal, " / "))

-- ===== La escena =====
M.avanzar(6)
local darObjeto, sortear = J.darObjeto, J.sortear
local function trozos(j) -- lo que hay dibujado de la reliquia: las piezas del modelo que sube
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetChildren() do if x.Name == "EnMano" then return x end end
		end
	end
end
local function cuenta(j) -- las piezas sueltas de efectos (los cuerpos de vecinos y enemigos van y vienen solos)
	local n = 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetChildren() do if x.Name == "Part" or x.Name == "EnMano" then n += 1 + #x:GetDescendants() end end
		end
	end
	return n
end
local function caso(id, familia, rareza, repetida, mientras)
	p.reliquias, p.poder = { Espada = 1 }, ""
	if repetida then p.reliquias[familia] = rareza end
	p.cofres[id] = nil
	J.sortear = function(j, _, origen) return darObjeto(j, familia, rareza, origen) end
	J.darObjeto = function(j, _, _, origen) return darObjeto(j, familia, rareza, origen) end
	local c = cofreDe(id)
	local lejos = (c.CFrame * M.CFrame.new(1.5, 0, -14)).Position
	teletransportar(a, lejos.X, lejos.Z) M.avanzar(1.5)
	local antes = cuenta(a)
	abrirCofre(a, id)
	mirar(a, c.Position)
	local vio = { alto = -1e9, cuando = nil, fin = nil }
	local t0 = M.tiempo()
	for _ = 1, 110 do
		M.avanzar(1 / 30)
		local m = trozos(a)
		if m then
			vio.cuando = vio.cuando or M.tiempo() - t0
			for _, x in m:GetDescendants() do
				if x.ClassName == "Weld" and x.Part1.Transparency < 0.9 then -- el simulador sólo mueve lo soldado en las fotos: se saca de la base
					vio.alto = math.max(vio.alto, (x.Part0.CFrame * x.C0).Position.Y - c.Position.Y)
				end
			end
		elseif vio.cuando and not vio.fin then
			vio.fin = M.tiempo() - t0
		end
		if mientras then mientras(M.tiempo() - t0) end
	end
	M.avanzar(2.5)
	J.sortear, J.darObjeto = sortear, darObjeto
	return vio, antes, cuenta(a), c
end
for _, q in { { "elegido", "Hielo", 1 }, { "raro1", "Martillo", 3 }, { "infernal1", "Fuego", 8 }, { "comun2", "Lanza", 1, true } } do
	local id, familia, rareza, repetida = table.unpack(q)
	J.estado(a).entidad.invulnerable = 1e9
	local vio, antes, luego = caso(id, familia, rareza, repetida)
	revisar(`{id}: la reliquia sale del cofre, se ve y se va`, vio.cuando ~= nil and vio.cuando < 0.6 and vio.fin ~= nil and vio.fin > 1.5 and vio.fin < 3, `sale a los {vio.cuando}, se va a los {vio.fin}`)
	revisar("…sin subirse de la pantalla ni dejar nada tirado", vio.alto > 4 and vio.alto < 12 and luego <= antes, string.format("sube a %.1f; %d piezas antes y %d después", vio.alto, antes, luego))
end
-- bajo techo cabe
local vio = caso("comun1", "Lanza", 1)
revisar("En la gruta no atraviesa el techo", vio.cuando ~= nil and vio.alto > 2 and vio.alto < 9, string.format("sube a %.1f", vio.alto))
-- el que abre se va del juego a media escena, y otro lo estaba viendo
local b = M.entrar("Beto", 72)
robot(b)
M.avanzar(12, function() return J.estado(b) ~= nil end)
M.avanzar(3)
J.estado(b).entidad.invulnerable = 1e9
local cb = cofreDe("raro2")
local lado = (cb.CFrame * M.CFrame.new(6, 0, -16)).Position
teletransportar(b, lado.X, lado.Z) M.avanzar(1)
local previas = cuenta(b)
local visto = false
caso("raro2", "Hielo", 2, false, function(t)
	if trozos(b) then visto = true end
end)
revisar("Quien anda cerca también la ve", visto)
p.reliquias, p.poder = { Espada = 1 }, ""
p.cofres.raro2 = nil
J.sortear = function(j, _, origen) return darObjeto(j, "Fuego", 2, origen) end
abrirCofre(a, "raro2") M.avanzar(0.7)
revisar("(a media escena)", trozos(b) ~= nil)
M.salir(a)
M.avanzar(5)
J.sortear = sortear
revisar("Si quien lo abrió se va, la escena acaba bien para los demás", trozos(b) == nil and cuenta(b) <= previas and #M.errores == 0, `{previas} → {cuenta(b)}; {#M.errores} errores`)
fin()
