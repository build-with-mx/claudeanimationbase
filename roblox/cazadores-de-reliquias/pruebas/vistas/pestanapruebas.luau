-- La pestaña Pruebas (sólo Studio) en computadora y en celular.
M.studio = true
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
for _, q in { { 1280, 720, "KeyboardAndMouse", "pc" }, { 844, 390, "Touch", "cel" } } do
	M.workspace.CurrentCamera.ViewportSize = { X = q[1], Y = q[2] }
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput[q[3]]
	M.avanzar(0.5)
	M.pulsar(j, "Menu") M.avanzar(0.4)
	M.tocar(j, "🧪 Pruebas") M.avanzar(0.4)
	M.foto({ nombre = q[4], gui = j })
	local lista = nil
	for _, x in j.PlayerGui:GetDescendants() do if x:IsA("ScrollingFrame") and x.CanvasSize.Y.Offset > 0 then lista = x end end
	if lista then lista.CanvasPosition = M.v2(0, 160) M.avanzar(0.2) M.foto({ nombre = q[4] .. "-abajo", gui = j }) end
	M.pulsar(j, "Menu") M.avanzar(0.3)
end
fin()
