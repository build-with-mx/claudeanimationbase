-- Cómo cae un jugador según lo que lo venció, y el sonido de victoria de cada quien.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local a, b, c = M.entrar("Ana"), M.entrar("Beto"), M.entrar("Caro")
robot(a) robot(b) robot(c)
M.avanzar(4)
local ea, eb = J.estado(a), J.estado(b)
J.estado(c).entidad.invulnerable = 1e9 -- Caro sólo mira: hay un campamento a un lado, y si la vencen justo al llevarla no tiene cuerpo
local function letrero(j, t) for _, x in j.PlayerGui.Reliquias:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, t, 1, true) then return true end end return false end
local function memes(lado, desde) -- qué memes oyó cada quien
	local r = {}
	for _, s in M.ultimosSonidos do
		if s.lado == lado and s.t >= desde then for _, m in Config.Memes do if m.sonido == s.id then table.insert(r, m.id) end end end
	end
	return r
end
local function caer(familia, rework)
	teletransportar(a, -40, 165) teletransportar(b, -40, 158) teletransportar(c, -52, 160)
	M.avanzar(2.3)
	eb.entidad.invulnerable, ea.entidad.invulnerable = 0, 1e9
	local t = M.tiempo()
	M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, eb.entidad, 9000, { familia = familia, rareza = 1, fuerza = 1, rework = rework }) end)
	return t
end
-- Para `j`, el cuerpo sigue obedeciendo a sus articulaciones: Roblox las suelta al morir (trapo) y hay que devolverlas.
local function firme(cuerpo, j)
	for _, h in cuerpo.d.rig do
		local q = h.junta.d
		local mio = q.loc and q.loc[j] or {}
		if not ((mio.IsKinematic or q.p.IsKinematic) and (mio.Enabled or q.p.Enabled)) then return false end
	end
	return true
end
-- Aunque sea su primera vez en la zona roja y esté leyendo la explicación, «Venciste a…» sale en menos de un segundo y con su premio.
eb.partida.monedas = 400
teletransportar(a, -40, 165) teletransportar(b, -40, 158) teletransportar(c, -52, 160)
for _ = 1, 80 do M.avanzar(0.05) if letrero(a, "Aquí tus atributos") then break end end
revisar("Al entrar a la zona roja se explica qué cambia", letrero(a, "Aquí tus atributos"))
M.avanzar(0.1)
eb.entidad.invulnerable, ea.entidad.invulnerable = 0, 1e9
local primera = M.tiempo()
M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, eb.entidad, 9000, { familia = "Espada", rareza = 1, fuerza = 1 }) end)
local salio, premio = nil, false
for _ = 1, 40 do
	M.avanzar(0.05)
	if not salio and letrero(a, "Venciste a Beto") then salio = M.tiempo() - primera end
	premio = premio or letrero(a, "+60 monedas")
end
revisar("«Venciste a…» no espera a que termine lo que se estaba leyendo", salio ~= nil and salio < 1.2 and premio, `{salio} {premio}`)
M.avanzar(6)
local mal, invisibles, detalles = {}, {}, {}
for i, f in Hab.Orden do
	local n = (i - 1) % #Config.Memes + 1 -- hay más reliquias que sonidos de victoria
	M.lanzarEn(a, function() end)
	M.remoto(a, "Ajustar", "meme", Config.Memes[n].id) M.avanzar(0.15)
	local t = caer(f)
	local cuerpo = b.Character
	M.avanzar(0.6)
	if hum(b).Health > 0 or not raiz(b).Anchored or raiz(b).Position.Y > 4 then table.insert(mal, f) end
	if not (firme(cuerpo, a) and firme(cuerpo, b) and firme(cuerpo, c)) then table.insert(mal, f .. " cae como trapo") end
	if not letrero(b, "Te venció Ana") or not letrero(a, "Venciste a Beto") then table.insert(detalles, f .. " sin letrero") end
	local de = memes(a, t)
	local suyos = memes(b, t)
	if #de ~= 1 or de[1] ~= Config.Memes[n].id or #suyos ~= 1 or #memes(c, t) ~= 1 then table.insert(detalles, `{f}: memes {table.concat(de, ",")}`) end
	M.avanzar(3.1)
	-- al final el cuerpo ya no se ve (en la pantalla de Caro, que sólo mira)
	local ve = 0
	for _, p in cuerpo:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			local tr = p.d.loc and p.d.loc[c] and p.d.loc[c].Transparency or p.d.p.Transparency
			if tr < 0.95 then ve += 1 end
		end
	end
	if ve > 0 then table.insert(invisibles, `{f}:{ve}`) end
	M.avanzar(3)
	if not vivo(b) then table.insert(mal, f .. " no reapareció") end
end
revisar("Las 16 muertes: el cuerpo se queda en el suelo y reaparece", #mal == 0, table.concat(mal, " "))
revisar("El cuerpo desaparece al final de cada una", #invisibles == 0, table.concat(invisibles, " "))
revisar("Letreros y el sonido que eligió quien venció, para todos", #detalles == 0, table.concat(detalles, "; "))

-- El que cae, jugador o enemigo, lo hace del color del golpe que lo venció: con Rework II, el segundo de esa reliquia. Lo ve igual quien sólo mira.
local pintado = {}
M.lanzarEn(c, function()
	local Vfx = M.modulo("Players/Caro/PlayerScripts/Vfx")
	for _, nombre in { "corte", "tajo" } do
		local era = Vfx[nombre]
		Vfx[nombre] = function(...)
			for i = 1, select("#", ...) do
				local x = select(i, ...)
				if M.tipoDe(x) == "Color3" then pintado[string.format("%.2f %.2f %.2f", x.R, x.G, x.B)] = true end
			end
			return era(...)
		end
	end
end)
local function sale(color) return pintado[string.format("%.2f %.2f %.2f", color.R, color.G, color.B)] == true end
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local rotos = {}
for _, rework in { 0, 1, 2 } do
	local suyo, otro = Hab.colores("Espada", 0), Hab.colores("Espada", 2)
	if rework == 2 then suyo, otro = otro, suyo end
	pintado = {}
	caer("Espada", rework) M.avanzar(0.5)
	if not sale(suyo) or sale(otro) then table.insert(rotos, `jugador con rework {rework}`) end
	M.avanzar(6.5)
	local presa for _, m in Enemigos.lista() do if m.tipo == "Saqueador" and m.vivo then presa = m break end end
	teletransportar(a, presa.pos.X + 6, presa.pos.Z) teletransportar(c, presa.pos.X + 14, presa.pos.Z + 6) M.avanzar(1.5)
	pintado = {}
	M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, presa.entidad, 9000, { familia = "Espada", rareza = 1, fuerza = 1, rework = rework }) end)
	M.avanzar(0.6)
	if presa.vivo or not sale(suyo) or sale(otro) then table.insert(rotos, `enemigo con rework {rework}`) end
end
revisar("Cae del color del golpe que lo venció (con Rework II, el segundo de la reliquia)", #rotos == 0, table.concat(rotos, "; "))

-- ajustes
M.remoto(c, "Ajustar", "oirMemes", false) M.avanzar(0.3)
M.remoto(a, "Ajustar", "meme", "cabra") M.avanzar(0.3)
local t = caer("Espada") M.avanzar(1)
revisar("Quien los apaga no los oye", #memes(c, t) == 0 and memes(b, t)[1] == "cabra")
M.avanzar(6)
for _, x in { "hack", 5, {}, 0 / 0, true } do M.remoto(a, "Ajustar", "meme", x) M.avanzar(0.12) end
M.remoto(a, "Ajustar", "oirMemes", "no") M.remoto(a, "Ajustar", {}, {}) M.remoto(a, "Ajustar", nil, nil) M.avanzar(0.2)
revisar("Ajustes falsos no cambian nada", atr(a, "AjusteMeme") == "cabra" and atr(a, "AjusteOirMemes") == true)
M.remoto(a, "Ajustar", "meme", "sorpresa") M.avanzar(0.3)
local vistos = {}
for _ = 1, 6 do t = caer("Espada") M.avanzar(1) vistos[memes(b, t)[1] or "nada"] = true M.avanzar(6) end
local n = 0 for k in vistos do n += 1 end
revisar("Sorpresa: sale uno distinto cada vez", n >= 3 and not vistos.nada, n)
-- probar un sonido desde el menú
M.pulsar(a, "Menu") M.avanzar(0.2) M.tocarNombre(a, "Ajustes") M.avanzar(0.2)
t = M.tiempo() M.tocarNombre(a, "Meme_patito") M.avanzar(0.4)
revisar("En Ajustes se escuchan y se eligen", memes(a, t)[1] == "patito" and #memes(b, t) == 0 and atr(a, "AjusteMeme") == "patito")
M.pulsar(a, "Menu")
-- caer sin que te venza nadie
teletransportar(b, 0, -100) M.avanzar(1.5)
t = M.tiempo() hum(b).Health = 0 M.avanzar(0.5)
revisar("Caer solo: sin meme ni culpable", letrero(b, "Caíste") and #memes(b, t) == 0)
M.avanzar(6)
revisar("Los colores vuelven al reaparecer", vivo(b) and (function() for _, x in M.servicios.Lighting:GetChildren() do if x.d.lado == b and x.Name == "Luto" and math.abs(x.d.p.Saturation) > 0.01 then return false end end return true end)())
-- cuerpos de otra estatura: piernas cortas y largas (Roblox deja que cada quien elija la suya)
M.piernas = { Dina = 0.6, Elsa = 1.45 }
for _, nombre in { "Dina", "Elsa" } do
	local d = M.entrar(nombre)
	robot(d)
	M.avanzar(4)
	local ed, suelo = J.estado(d), hum(d).HipHeight + 1
	local function aqui(x, z) teletransportar(d, x, z) raiz(d).CFrame = M.CFrame.new(x, suelo, z) end
	aqui(-100, 60) M.avanzar(1)
	M.pulsar(d, "Esquivar")
	local bajo = 1e9
	for _ = 1, 25 do M.avanzar(0.02) bajo = math.min(bajo, d.Character.Head.Position.Y - 0.6) end
	revisar(`{nombre}: al rodar, su cabeza no toca el piso`, bajo > 0.1, math.floor(bajo * 100) / 100)
	local function cae(familia, espera)
		aqui(-40, 165) teletransportar(a, -40, 172) M.avanzar(2.3)
		ed.entidad.invulnerable = 0
		local pie = raiz(d).Position
		M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, ed.entidad, 9000, { familia = familia, rareza = 1, fuerza = 1 }) end)
		M.avanzar(espera)
		return d.Character, pie
	end
	local cuerpo, pie = cae("Lanza", 2)
	local lejos = plano(cuerpo.LowerTorso.Position - pie).Magnitude
	revisar(`{nombre}: vuela hasta donde se dibuja el golpe`, math.abs(lejos - 9.4) < 1, math.floor(lejos * 10) / 10)
	M.avanzar(6)
	cuerpo = cae("Sombra", 2.6)
	local arriba = -1e9
	for _, x in cuerpo:GetDescendants() do if x.ClassName == "MeshPart" and x.Name ~= "Handle" then arriba = math.max(arriba, x.Position.Y) end end
	revisar(`{nombre}: la oscuridad se lo traga entero`, arriba < 0, math.floor(arriba * 10) / 10)
	M.avanzar(6)
	M.salir(d)
end
teletransportar(b, 0, 30) teletransportar(c, 0, 30) teletransportar(a, 0, 30) M.avanzar(4)
revisar("No quedan restos", #dibujado(a) + #dibujado(b) + #dibujado(c) == 0, `{#dibujado(a)}, {#dibujado(b)} y {#dibujado(c)}`)
fin()
