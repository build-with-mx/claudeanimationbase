-- «Reducir movimiento» (los ajustes de Roblox): la cámara no tiembla, no se abre ni voltea sola, y en la pantalla nada se desliza.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
M.sinPortada = true
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
preparar(j, 30, { "Espada|4", "Fuego|4" }, 30, 2)
M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local gui = M.servicios.GuiService
-- Lanza su ataque más fuerte en un prado y mide cuánto se abre la vista y cuánto brinca la cámara de un cuadro al otro.
local function mide()
	teletransportar(j, 118, 70) M.avanzar(1.5)
	mirar(j, v3(118, 3, 110)) M.avanzar(0.5)
	e.recargas, e.energia = {}, 1e9
	local abre, brinca, lineas, antes = 0, 0, false, nil
	atacar(j, 4, "poder")
	for _ = 1, 75 do
		M.avanzar(1 / 30)
		M.lanzarEn(j, function()
			local cam = M.workspace.CurrentCamera
			abre = math.max(abre, math.abs(cam.FieldOfView - 70))
			local p = raiz(j).CFrame:PointToObjectSpace(cam.CFrame.Position)
			if antes then brinca = math.max(brinca, (p - antes).Magnitude) end
			antes = p
			for _, x in j.PlayerGui.Cine:GetChildren() do if x.ClassName == "Frame" and x.Visible and x:FindFirstChildOfClass("UIGradient") then lineas = true end end
		end)
	end
	M.avanzar(3)
	return abre, brinca, lineas
end
local function menu() -- cuántas puertas se abren y cuántas tarjetas entran deslizándose
	M.pulsar(j, "Menu") M.avanzar(0.05)
	local puertas = 0
	for _, x in j.PlayerGui:GetDescendants() do if x.Name == "Puerta" and x.ClassName == "Frame" then puertas += 1 end end
	M.tocarNombre(j, "Reliquias") M.avanzar(0.02)
	local t = j.PlayerGui:FindFirstChild("Tarjeta_Espada", true)
	local desde = t and t.Position.Y.Offset
	M.avanzar(0.8)
	local corre = t and math.abs(t.Position.Y.Offset - desde) or -1
	M.pulsar(j, "Menu") M.avanzar(0.5)
	return puertas, corre
end
local abre, brinca, lineas = mide()
local puertas, corre = menu()
revisar("De fábrica: la vista se abre, tiembla y el menú entra deslizándose", abre > 8 and brinca > 0.15 and puertas == 2 and corre > 0, string.format("%.1f° %.2f %s, %d puertas, %.1f px", abre, brinca, tostring(lineas), puertas, corre))
gui.d.p.ReducedMotionEnabled = true
abre, brinca, lineas = mide()
puertas, corre = menu()
revisar("Con «Reducir movimiento» la cámara se queda quieta", abre < 0.01 and brinca < 0.05 and not lineas, string.format("%.2f° %.3f %s", abre, brinca, tostring(lineas)))
revisar("…y el menú aparece en su lugar", puertas == 0 and corre == 0, `{puertas} puertas, {corre} px`)
revisar("El ataque se dibuja igual", (function() e.recargas = {} atacar(j, 4, "poder") M.avanzar(1) return #dibujado(j) > 3 end)(), #dibujado(j))
gui.d.p.ReducedMotionEnabled = false
fin()
