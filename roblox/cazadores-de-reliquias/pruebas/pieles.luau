-- Cuando la textura de un modelo no llega a la primera, sus piezas no se quedan lisas: mientras, su imagen suelta; al llegar, la buena.
M.ponerModelos({ Equipo = piezasDe("Equipo"), Plantas = piezasDe("Plantas"), Herrera = piezasDe("Herrera"), Momia = piezasDe("Momia") })
M.ponerImagenes({ "PielEquipo" })
local son = M.ponerTexturas({ "Equipo", "Plantas", "Herrera", "Momia", "Material_Grass" })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local a = M.entrar("Ana")
robot(a)
M.avanzar(3)
local e = J.estado(a)
for _, p in { "cabeza", "hombros", "espalda" } do
	e.partida.equipo[p .. "|JefeDragon"] = true
end
M.remoto(a, "Ponerse", "cabeza", "JefeDragon") M.avanzar(0.3)
M.remoto(a, "Ponerse", "espalda", "JefeDragon") M.avanzar(1.5)

-- cuántas piezas suyas tienen la textura buena, cuántas la imagen suelta y cuántas nada
local function como(tipo)
	local buenas, sueltas, lisas = 0, 0, 0
	for _, x in M.juego:GetDescendants() do
		if x:HasTag("Piel_" .. tipo) and x.d.lado == a then
			local p = x.Parent
			local pieza = if p.ClassName == "Folder" then p.Parent else p
			local ensenia = pieza.TextureContent ~= M.Content.none
			if p == pieza and not ensenia then buenas += 1 elseif p ~= pieza and ensenia then sueltas += 1 else lisas += 1 end
		end
	end
	return buenas, sueltas, lisas
end
local function dice(tipo) return string.format("%d buenas, %d sueltas, %d lisas", como(tipo)) end
local function carpetas()
	local n = 0
	for _, x in M.juego:GetDescendants() do if x.Name == "PielEnEspera" then n += 1 end end
	return n
end
-- Roblox sólo pide un paquete al dibujar una pieza que lo lleva: aquí se cuentan las que se asoman para eso (y se dibujan sin que nadie las vea)
local vistas, asomos, mal, alAsomar = {}, {}, nil, nil
local function pasa(segundos)
	for _ = 1, math.ceil(segundos) do
		M.avanzar(1)
		for _, p in M.juego.Workspace:GetChildren() do
			local tipo = string.match(p.Name, "^Muestra(%w+)")
			if tipo and not vistas[p] then
				vistas[p] = true
				asomos[tipo] = (asomos[tipo] or 0) + 1
				local piel = p:FindFirstChildWhichIsA("SurfaceAppearance")
				if not piel or p.Transparency ~= 0 or p.CanCollide or p.CanQuery or not p.Anchored or p.Position.Y > -30 or p.Size.Magnitude > 4 or piel:HasTag("Piel_" .. tipo) then
					mal = `{p.Name}: {p.Position} {p.Size} {p.Transparency} {p.CanCollide} {p.CanQuery} {p.Anchored} {piel and piel:HasTag("Piel_" .. tipo)}`
				end
				if alAsomar then alAsomar(tipo, asomos[tipo]) end
			end
		end
	end
end
local function deAna(tipo) return asomos[tipo] or 0 end

local puestas, plantas = como("Equipo"), como("Plantas")
revisar("Con todo en orden, cada pieza trae su textura", puestas > 5 and plantas > 5 and dice("Equipo") == `{puestas} buenas, 0 sueltas, 0 lisas`, `{dice("Equipo")} · plantas: {dice("Plantas")}`)

M.llega(son.Equipo, "Failure") M.avanzar(0.5)
revisar("Si falla, ninguna se queda lisa: usan su imagen suelta", select(2, como("Equipo")) == puestas and como("Equipo") == 0, dice("Equipo"))
local nitidas = 0
for _, x in M.juego:GetDescendants() do
	if x:HasTag("Piel_Equipo") and x.d.lado == a and x.Parent.ClassName == "Folder" and M.imagenes[x.Parent.Parent.TextureContent.Uri] == "PielEquipo" then nitidas += 1 end
end
revisar("Y es la agrandada, que no se ve borrosa", nitidas == puestas, nitidas)
revisar("Las de los demás modelos ni se enteran", como("Plantas") == plantas, dice("Plantas"))
M.remoto(a, "Ponerse", "hombros", "JefeDragon") M.avanzar(0.8)
local ya = select(2, como("Equipo"))
revisar("Lo que te pones mientras tanto también la usa", ya > puestas and como("Equipo") == 0 and select(3, como("Equipo")) == 0, dice("Equipo"))
revisar("Los moldes del servidor no se tocan", (function()
	for _, x in M.juego:GetDescendants() do
		if x:HasTag("Piel_Equipo") and x.d.lado == nil and x.Parent.ClassName ~= "MeshPart" then return false end
	end
	return true
end)())

alAsomar = function(tipo, n) if tipo == "Equipo" and n == 1 then M.llega(son.Equipo, "Success") end end
pasa(8)
revisar("Se vuelve a dibujar una pieza para pedirla y, al llegar, todas recuperan la buena", como("Equipo") == ya and select(2, como("Equipo")) == 0 and carpetas() == 0 and deAna("Equipo") == 1, `{dice("Equipo")} · asomada {deAna("Equipo")} veces`)
alAsomar = nil
pasa(100)
revisar("Y ya no se pide más", deAna("Equipo") == 1, deAna("Equipo"))

-- el paquete ya llegó, pero esa pieza se había dibujado antes: Roblox sólo lo dice en la consola
local AVISO = "Failed to load Workspace.Ana.Equipo.CascoDragon.SurfaceAppearance. PBR textures may not be visible in game."
M.consola(a, AVISO) M.avanzar(0.5)
revisar("Oye el aviso de Roblox aunque el paquete diga que está", select(2, como("Equipo")) == ya, dice("Equipo"))
pasa(5)
revisar("Y se la vuelve a poner", como("Equipo") == ya and carpetas() == 0, dice("Equipo"))
M.consola(a, "Failed to load algo.SurfaceAppearance") M.consola(a, "%d+ (.-)") M.consola(a, "Failed to load .SurfaceAppearance. PBR") M.consola(a, "Failed to load Workspace.MuestraEquipo.SurfaceAppearance. PBR textures may not be visible in game.") M.avanzar(0.5)
revisar("Otros avisos no la confunden", como("Equipo") == ya)
M.consola(a, AVISO) pasa(5)
M.consola(a, AVISO) pasa(5)
local antes = deAna("Equipo")
pasa(120)
revisar("Si falla una y otra vez, se queda con la suelta y deja de insistir", select(2, como("Equipo")) == ya and deAna("Equipo") == antes, `{dice("Equipo")} · asomada {antes} y luego {deAna("Equipo")}`)
M.llega(son.Equipo, "Success") M.avanzar(1)
revisar("Aunque el paquete vuelva a decir que llegó", select(2, como("Equipo")) == ya, dice("Equipo"))

-- en una partida real, la cabeza de una vecina dio por perdidos a los siete enemigos chicos: todos tienen una pieza «Head»
local function sueltas()
	local r = "?"
	M.lanzarEn(a, function() r = table.concat(M.modulo("Players/Ana/PlayerScripts/Pieles").sueltas(), ",") end)
	return r
end
M.consola(a, "Failed to load Workspace.Efectos.Herrera.Head.SurfaceAppearance. PBR textures may not be visible in game.") M.avanzar(0.5)
revisar("Un aviso sólo le toca a su dueño", sueltas() == "Equipo,Herrera", sueltas())
M.consola(a, "Failed to load Workspace.Enemigos.CuerpoMomia.Head.SurfaceAppearance. PBR textures may not be visible in game.") M.avanzar(0.5)
revisar("Y a los enemigos, el suyo", sueltas() == "Equipo,Herrera,Momia", sueltas())
M.consola(a, "Failed to load Workspace.Quien.Head.SurfaceAppearance. PBR textures may not be visible in game.") M.avanzar(0.5)
M.llega(son.Herrera, "Success") M.llega(son.Momia, "Success") M.avanzar(0.5)
revisar("Si no se sabe de quién es, a nadie", sueltas() == "Equipo", sueltas())

revisar("Nadie pide de más lo que no ha visto", deAna("Plantas") == 0, deAna("Plantas"))
M.entrar("Bruno", M.DUENO)
pasa(60)
revisar("Quien hizo el juego asoma una vez lo que falta, para que Roblox lo vaya preparando", deAna("Plantas") == 1 and deAna("Equipo") == antes, `{deAna("Plantas")} · {deAna("Equipo")} de {antes}`)
revisar("Lo que se asoma va enterrado, chiquito y sin estorbar", mal == nil, mal)
local quedan = 0
for _, p in M.juego.Workspace:GetChildren() do if string.find(p.Name, "^Muestra") then quedan += 1 end end
revisar("Y no se queda ahí", quedan == 0, quedan)
-- así se perdieron 35 texturas buenas en una partida real: PreloadAsync no sabe de paquetes
local pedidos = 0
for _, id in son do pedidos += M.pedidos[id] or 0 end
revisar("Ningún paquete se pide con PreloadAsync", pedidos == 0, pedidos)

local dijo = false
for _, x in M.avisos do dijo = dijo or string.find(x, "con su imagen suelta: 1 (Equipo)", 1, true) ~= nil end
revisar("El testigo lo cuenta", dijo)
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
