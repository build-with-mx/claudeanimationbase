--!strict
-- Cuánto falta para poder entrar. Mientras se ve la portada (src/primero/Portada) la pantalla y las teclas de pelea esperan, el mundo se viste
-- con prisa y aquí se cuenta lo que ya llegó: tu personaje, la pantalla, y las ruinas, riscos y plantas del refugio. Lo demás sigue llegando
-- mientras juegas.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Imagenes = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Paisaje = require(script.Parent:WaitForChild("Paisaje"))
local Pieles = require(script.Parent:WaitForChild("Pieles"))

local Carga = {}
local PESO: { [string]: number } = { cuerpo = 0.1, pantalla = 0.15, mundo = 0.5, pieles = 0.25 } -- suman 1
local A_LA_VISTA = { "Ruinas", "Riscos", "Plantas", "Aldea", "Armas" } -- lo que rodea a quien va llegando

function Carga.iniciar(teclas: InputContext)
	local yo = Players.LocalPlayer
	local portada = yo:WaitForChild("PlayerGui"):FindFirstChild("Carga")
	if not portada then
		return -- ya se fue
	end
	Interfaz.ocultar("carga", true)
	Interfaz.despejar("carga", true)
	Paisaje.prisa(true)
	teclas.Enabled = false
	local viva, entro = true, os.clock()
	local listo: { [string]: number } = { cuerpo = 0, pantalla = 0, mundo = 0, pieles = 0 }
	local function abrir()
		if viva then
			viva = false
			local dice = {}
			for que, va in listo do
				table.insert(dice, `{que} {math.floor(va * 100)}%`)
			end
			table.sort(dice)
			warn(`[Testigo] portada: {string.format("%.1f", os.clock() - entro)} s ({table.concat(dice, ", ")})`) -- se quita antes de abrir al público
			Paisaje.prisa(false)
			teclas.Enabled = true
			Interfaz.ocultar("carga", false)
			Interfaz.despejar("carga", false)
		end
	end
	portada:GetAttributeChangedSignal("Abre"):Connect(function()
		Dibujo.sonido("losa", nil, 0.8)
		abrir()
	end)
	portada.Destroying:Connect(abrir)

	-- Pide una lista y cuenta cada cosa que llega (o que no se pudo: por una imagen no se queda nadie afuera).
	local function pedir(que: string, lista: { string })
		local van = 0
		task.spawn(function()
			if #lista > 0 then
				pcall(function()
					ContentProvider:PreloadAsync(lista :: { any }, function()
						van += 1
						listo[que] = math.min(1, van / #lista)
					end)
				end)
			end
			listo[que] = 1
		end)
	end
	local pantalla = {}
	for _, nombre in { "UiHud", "Iconos", "UiPiezas" } do
		local id = Imagenes.de(nombre)
		if id then
			table.insert(pantalla, id)
		end
	end
	pedir("pantalla", pantalla)
	task.spawn(function()
		while viva do
			local c = yo.Character
			listo.cuerpo = if c and c:FindFirstChild("HumanoidRootPart") then 1 else 0
			listo.mundo = Paisaje.vestido()
			listo.pieles = listo.mundo * Pieles.vestidas(A_LA_VISTA) -- Roblox pide cada textura al dibujar su primera pieza
			local va = 0
			for que, peso in PESO do
				va += peso * listo[que]
			end
			yo:SetAttribute("Carga", if va > 0.999 then 1 else va)
			task.wait(0.1)
		end
	end)
end

return Carga
