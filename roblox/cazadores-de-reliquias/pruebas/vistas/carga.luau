-- La pantalla de carga: sola, llena, y cómo se abre. Datos: w, h, entrada, muesca=1.
local W, H, ENTRADA = tonumber(M.datos.w or "896"), tonumber(M.datos.h or "414"), M.datos.entrada or "Touch"
if M.datos.muesca then M.conMuesca() end
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput[ENTRADA]
if ENTRADA == "Touch" then M.servicios.UserInputService.TouchEnabled = true end
M.workspace.CurrentCamera.ViewportSize = { X = W, Y = H }
M.cargando = true
local j = M.entrar("Ana")
robot(j)
local function foto(nombre) M.foto({ nombre = nombre, gui = j }) end
M.avanzar(1.2) foto("sola")
M.llego()
M.avanzar(0.6) foto("llena")
for i = 1, 40 do
	M.avanzar(1 / 30)
	local g = j.PlayerGui:FindFirstChild("Carga")
	if g and g:GetAttribute("Abre") then break end
end
M.avanzar(0.2) foto("abre1")
M.avanzar(0.2) foto("abre2")
M.avanzar(0.2) foto("abre3")
M.avanzar(1) foto("juego")
fin()
