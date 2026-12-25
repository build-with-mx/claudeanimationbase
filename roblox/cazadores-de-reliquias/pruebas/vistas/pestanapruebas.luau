-- La pestaña Pruebas como la ve quien hizo el juego: en computadora y en celular (con muesca), de arriba a abajo.
M.conMuesca()
M.ponerImagenes(iconos())
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Duena", M.DUENO)
robot(j)
M.avanzar(4)
for _, q in { { 1280, 720, "KeyboardAndMouse", "pc" }, { 896, 414, "Touch", "cel" } } do
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput[q[3]]
	M.workspace.CurrentCamera.ViewportSize = { X = q[1], Y = q[2] }
	M.avanzar(0.5)
	M.pulsar(j, "Menu") M.avanzar(0.4)
	M.tocarNombre(j, "Pruebas") M.avanzar(0.4)
	local lista = nil
	for _, x in j.PlayerGui.Menu:GetDescendants() do if x:IsA("ScrollingFrame") and x.CanvasSize.Y.Offset > 0 then lista = x end end
	for i, y in { 0, 240, 480, 720 } do
		if lista then lista.CanvasPosition = M.v2(0, y) end
		M.avanzar(0.2)
		M.foto({ nombre = q[4] .. i, gui = j })
	end
	M.pulsar(j, "Menu") M.avanzar(0.3)
end
fin()
