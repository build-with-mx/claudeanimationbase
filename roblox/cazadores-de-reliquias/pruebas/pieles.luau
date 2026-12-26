-- Cuando la textura de un modelo no llega a la primera, sus piezas no se quedan lisas: mientras, su imagen suelta; al llegar, la buena.
M.ponerModelos({ Equipo = piezasDe("Equipo"), Plantas = piezasDe("Plantas") })
local son = M.ponerTexturas({ "Equipo", "Plantas", "Material_Grass" })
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
local puestas, plantas = como("Equipo"), como("Plantas")
revisar("Con todo en orden, cada pieza trae su textura", puestas > 5 and plantas > 5 and dice("Equipo") == `{puestas} buenas, 0 sueltas, 0 lisas`, `{dice("Equipo")} · plantas: {dice("Plantas")}`)

M.llega(son.Equipo, "Failure") M.avanzar(0.5)
revisar("Si falla, ninguna se queda lisa: usan su imagen suelta", select(2, como("Equipo")) == puestas and como("Equipo") == 0, dice("Equipo"))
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

M.alPedir = function(x, n) if x == son.Equipo and n == 2 then M.llega(x, "Success") end end
M.avanzar(9)
revisar("Se vuelve a pedir sola y, al llegar, todas recuperan la buena", como("Equipo") == ya and select(2, como("Equipo")) == 0 and carpetas() == 0, `{dice("Equipo")} · pedida {M.pedidos[son.Equipo]} veces`)
M.avanzar(20)
revisar("Y ya no se pide más", M.pedidos[son.Equipo] == 2, M.pedidos[son.Equipo])

-- el paquete ya llegó, pero esa pieza se había dibujado antes: Roblox sólo lo dice en la consola
M.alPedir = nil
local AVISO = "Failed to load Workspace.Ana.Equipo.CascoDragon.SurfaceAppearance. PBR textures may not be visible in game."
M.consola(a, AVISO) M.avanzar(0.5)
revisar("Oye el aviso de Roblox aunque el paquete diga que está", select(2, como("Equipo")) == ya, dice("Equipo"))
M.avanzar(4)
revisar("Y se la vuelve a poner", como("Equipo") == ya and carpetas() == 0, dice("Equipo"))
M.consola(a, "Failed to load algo.SurfaceAppearance") M.consola(a, "%d+ (.-)") M.consola(a, "Failed to load .SurfaceAppearance. PBR") M.avanzar(0.5)
revisar("Otros avisos no la confunden", como("Equipo") == ya)
M.consola(a, AVISO) M.avanzar(5)
M.consola(a, AVISO) M.avanzar(5)
local pedidas = M.pedidos[son.Equipo]
M.avanzar(120)
revisar("Si falla una y otra vez, se queda con la suelta y deja de insistir", select(2, como("Equipo")) == ya and M.pedidos[son.Equipo] == pedidas, `{dice("Equipo")} · pedida {pedidas} y luego {M.pedidos[son.Equipo]}`)
M.llega(son.Equipo, "Success") M.avanzar(1)
revisar("Aunque el paquete vuelva a decir que llegó", select(2, como("Equipo")) == ya, dice("Equipo"))

revisar("Nadie pide de más lo que no ha visto", (M.pedidos[son.Plantas] or 0) == 0, M.pedidos[son.Plantas])
M.entrar("Bruno", M.DUENO)
M.avanzar(34)
revisar("Quien hizo el juego los pide todos al entrar, una vez, para que Roblox los vaya preparando", M.pedidos[son.Plantas] == 1 and M.pedidos[son.Equipo] == pedidas and not M.pedidos[son.Material_Grass], `{M.pedidos[son.Plantas]} · {M.pedidos[son.Equipo]} de {pedidas} · {M.pedidos[son.Material_Grass]}`)

local dijo = false
for _, x in M.avisos do dijo = dijo or string.find(x, "con su imagen suelta: 1 (Equipo)", 1, true) ~= nil end
revisar("El testigo lo cuenta", dijo)
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
