--!strict
-- El cuadro grande donde te hablan (el viejo cazador y la Herrera): quien habla asoma sobre el cuadro, sus letras salen de a poco y se pasa
-- con un toque. Abajo de lo que dice van la tarea que te da, lo que paga o lo que ya tienes; arriba del cuadro, a la derecha, los botones.
-- Mientras platicas se esconde la pantalla de juego. Aquí sólo se pinta: qué se dice y qué pasa después lo deciden Cazador y Leccion.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Kit = require(script.Parent:WaitForChild("Menu"):WaitForChild("Kit"))

local yo = Players.LocalPlayer
local Dialogo = {}
export type Ficha = { icono: string, texto: string, bien: boolean? } -- con `bien` lleva palomita (true) o tache (false)
export type Boton = { nombre: string, texto: string, estilo: string?, hacer: () -> () } -- el primero es el principal
export type Pagina = {
	t: string, animo: string?, -- "contento"
	tarea: { icono: string, texto: string }?,
	fichas: { Ficha }?,
	botones: { Boton }?,
	espera: boolean?, -- no se puede pasar: falta que conteste el servidor
}
export type Platica = {
	quien: string, nombre: string, -- su retrato (RENGLON) y lo que dice su placa
	paginas: { Pagina },
	lugar: Vector3?, -- si te alejas de ahí, se acaba
	alAcabar: (() -> ())?, -- pasaste la última página (sin esto, se cierra)
	alCerrar: (() -> ())?,
}

local RENGLON: { [string]: number } = { cazador = 0, herrera = 1 } -- el suyo en la lámina «Retratos» (modelos/retratos.py)
local CALMA, HABLA, PARPADEA, CONTENTO = 0, 1, 2, 3 -- …y cada gesto, en su columna
local CASILLA, BUSTO = 128, 128 -- pixeles de cada retrato en la lámina, y puntos que mide aquí
local ANCHO, TAM = 720, 20 -- lo más ancho del cuadro y el tamaño de su letra
local VELOZ = 48 -- letras por segundo
local LEJOS = 19

local gui = Piezas.pantalla("Charla", 3, Enum.ScreenInsets.CoreUISafeInsets)
gui.Enabled = false
local controles = Instance.new("InputContext")
controles.Name, controles.Priority, controles.Sink, controles.Enabled = "Charla", 1200, true, false
local function control(nombre: string, teclas: { Enum.KeyCode }): InputAction
	local a = Instance.new("InputAction")
	a.Name, a.Type = nombre, Enum.InputActionType.Bool
	for _, k in teclas do
		local b = Instance.new("InputBinding")
		b.KeyCode = k
		b.Parent = a
	end
	a.Parent = controles
	return a
end
local K = Enum.KeyCode
local pasar, salir = control("Sigue", { K.T, K.E, K.Return, K.Space }), control("Cierra", { K.ButtonB })
controles.Parent = yo:WaitForChild("PlayerScripts")

Imagenes.esperar("Retratos") -- pesa poco: que ya esté cuando te hablen
Imagenes.esperar("RastroOro") -- y las flechas del piso que te llevan con el cazador

local platica: Platica? = nil
local va = 1 -- en qué página
local l: Kit.Limpia? = nil -- lo de la página de ahora
local escrito, corre = true, 0 -- ¿ya salieron todas sus letras?; desde cuándo salen
local principal: TextButton? = nil
local px = Kit.px

function Dialogo.abierto(): boolean
	return platica ~= nil
end

-- ===== Medidas ===== en puntos de diseño, como el menú: un cuadrito de arte mide 2.
local function medir(): (number, number)
	local v = gui.AbsoluteSize
	local pide = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 640 else 860
	Kit.E = 0.5
	for _, e in { 3, 2.5, 2, 1.5, 1, 0.75 } do
		if v.X / e >= pide and v.Y / e >= 280 then
			Kit.E = e
			break
		end
	end
	return v.X / Kit.E, v.Y / Kit.E
end
local function mide(t: string, tam: number, ancho: number?): Vector2 -- con la letra al tamaño que cada quien pidió en Roblox
	return TextService:GetTextSize(t, px(Kit.tam(tam)), Enum.Font.Oswald, Vector2.new(if ancho then px(ancho) else 1e5, 1e5)) / Kit.E
end
local function altoDe(p: Pagina, w: number): number
	return math.min(math.max(mide(Idioma.di(p.t), TAM, w - 44).Y, 30), 112) + (if p.tarea or p.fichas then 46 else 0) + 34
end

-- ===== Fichas =====
-- Un dato con su dibujo («+40», «Nivel 3 de 3»). Devuelve lo que mide de ancho; sin `padre`, sólo lo mide.
local function ficha(padre: Instance?, x: number, y: number, f: Ficha): number
	local numero = string.match(f.texto, "^[%+%d]+$") ~= nil
	local letras = if numero then #f.texto * 16 else math.ceil(mide(Idioma.di(f.texto), 18).X) + 2
	local w = 36 + letras + (if f.bien ~= nil then 30 else 0) + 8
	if padre then
		local c = Kit.caja(padre, x, y, w, 36)
		c.Name = "Ficha" .. f.icono
		Kit.pieza(c, "Hueco", 0, 0, w, 36)
		Kit.icono(c, f.icono, 2, 2, 32)
		if numero then
			Kit.arcade(c, f.texto, 36, 10, letras, 16, Kit.ORO)
		else
			Kit.texto(c, f.texto, 36, 8, letras, 20, 18, if f.bien == false then Kit.CLARO else Kit.BLANCO)
		end
		if f.bien ~= nil then
			Kit.pieza(c, if f.bien then "Palomita" else "Tache", w - 32, 8)
		end
	end
	return w
end

-- ===== La página =====
local function pintar(entra: boolean)
	local q, viejo = platica, l
	if viejo then
		viejo.tirar()
	end
	gui:ClearAllChildren()
	principal = nil
	if not q then
		l = nil
		return
	end
	local suya = Kit.limpia()
	l = suya
	local p = q.paginas[va]
	local vw, vh = medir()
	local w = math.min(vw - 12, ANCHO)
	local h = 0
	for _, x in q.paginas do -- la misma altura en toda la plática: que el cuadro no brinque al pasar de página
		h = math.max(h, altoDe(x, w))
	end
	local x0, y0 = (vw - w) / 2, vh - h - 4
	local raiz = Kit.caja(gui, 0, 0, vw, vh)
	raiz.Size = UDim2.fromScale(1, 1)
	raiz.Name = "Raiz"

	-- Un toque en donde sea la pasa; también deja libre el ratón de quien juega en primera persona.
	local fondo = Kit.zona(raiz, 0, 0, vw, vh, nil)
	fondo.Name, fondo.Modal, fondo.Size = "Seguir", true, UDim2.fromScale(1, 1)
	fondo.SelectionImageObject = Instance.new("Frame")

	-- Quien habla: asoma detrás de la orilla del cuadro.
	local todo = Kit.caja(raiz, 0, 0, vw, vh)
	todo.Name = "Todo"
	local cara: ImageLabel? = nil
	local hoja = if Imagenes.tarda("Retratos") then nil else Imagenes.de("Retratos")
	if hoja then
		local i = Instance.new("ImageLabel")
		i.Name, i.BackgroundTransparency = "Retrato", 1
		Kit.lugar(i, x0 + 14, y0 - BUSTO + 6, BUSTO, BUSTO)
		i.Image, i.ImageRectSize = hoja, Vector2.new(CASILLA, CASILLA)
		i.ResampleMode = Enum.ResamplerMode.Pixelated
		i.Parent = todo
		cara = i
	end
	local caja = Kit.caja(todo, x0, y0, w, h)
	caja.Name, caja.ZIndex = "Cuadro", 2
	Kit.pieza(caja, "Losa", 0, 0, w, h)
	local dice, nombre = Idioma.di(p.t), Idioma.di(q.nombre)
	local placa = Kit.largo(nombre) + 28
	local titulo = Kit.caja(todo, x0 + (if hoja then BUSTO + 20 else 14), y0 - 16, placa, 32)
	titulo.Name, titulo.ZIndex = "Quien", 3
	Kit.pieza(titulo, "LosaLisa", 0, 0, placa, 32)
	Kit.titulo(titulo, nombre, 0, 9, placa, Kit.ORO)

	local conFichas = p.tarea ~= nil or p.fichas ~= nil
	local letras = Kit.texto(caja, dice, 22, 20, w - 44, h - 34 - (if conFichas then 46 else 0), TAM, Kit.BLANCO, nil, true)
	letras.Name = "Dice"
	if conFichas then
		local y, derecha = h - 52, w - 20
		local fichas = p.fichas or {}
		if p.tarea then -- la tarea a la izquierda y lo que paga, a la derecha
			for i = #fichas, 1, -1 do
				derecha -= ficha(nil, 0, 0, fichas[i])
				ficha(caja, derecha, y, fichas[i])
				derecha -= 4
			end
			local c = Kit.caja(caja, 20, y, derecha - 20, 36)
			c.Name = "Tarea"
			Kit.pieza(c, "Hueco", 0, 0, derecha - 20, 36)
			Kit.icono(c, p.tarea.icono, 2, 2, 32)
			Kit.texto(c, p.tarea.texto, 40, 8, derecha - 20 - 46, 20, 18, Kit.ORO)
		else
			local x = 20
			for i, f in fichas do
				if x + ficha(nil, 0, 0, f) > w - 16 then
					break
				end
				local antes = #caja:GetChildren()
				x += ficha(caja, x, y, f) + 6
				local puesta = caja:GetChildren()[antes + 1]
				if entra and puesta and puesta:IsA("GuiObject") then
					Kit.cascada(puesta, i)
				end
			end
		end
	end

	-- Botones: el principal, a la derecha, donde queda el pulgar.
	local xb = x0 + w - 6
	for i, b in p.botones or {} do
		local rotulo = Idioma.di(b.texto)
		local ancho = math.max(112, (utf8.len(rotulo) or #rotulo) * 16 + 34)
		xb -= ancho
		local estilo = b.estilo or (if i == 1 then "Oro" else "Piedra")
		local boton = Kit.boton(todo, estilo, xb, y0 - 54, ancho, 50, b.hacer)
		boton.Name, boton.ZIndex = b.nombre, 3
		Kit.rotulo(boton, rotulo, if estilo == "Oro" or estilo == "Turq" then Kit.TINTA else Kit.BLANCO)
		xb -= 6
		if i == 1 then
			principal = boton
		end
	end
	local cerrar = Kit.boton(raiz, "Rojo", vw - 58, 4, 54, 48, Dialogo.cerrar)
	cerrar.Name, cerrar.ZIndex = "CerrarCharla", 4
	Kit.pieza(cerrar, "Equis", 15, 9)
	local sigue = Kit.pieza(caja, "Sigue", w - 48, h - 34, nil, nil, Kit.ORO)
	sigue.Name, sigue.Visible = "HayMas", false

	-- Las letras, la boca y el parpadeo.
	local n = utf8.len(dice) or #dice
	local quieto = GuiService.ReducedMotionEnabled
	corre, escrito = os.clock(), quieto
	letras.MaxVisibleGraphemes = if quieto then -1 else 0
	local alegre, renglon, puesto = p.animo == "contento", RENGLON[q.quien] or 0, -1
	suya.cada(function(_, ahora)
		local t = ahora - corre
		if not escrito then
			letras.MaxVisibleGraphemes = math.floor(t * VELOZ)
			escrito = t * VELOZ >= n
		elseif letras.MaxVisibleGraphemes ~= -1 then
			letras.MaxVisibleGraphemes = -1
		end
		local g = if alegre then CONTENTO else CALMA
		if not escrito and t % 0.24 < 0.13 then
			g = HABLA
		elseif escrito and not quieto and (ahora + 1.3) % 3.4 < 0.13 then
			g = PARPADEA
		end
		if cara and g ~= puesto then
			puesto = g
			cara.ImageRectOffset = Vector2.new(g, renglon) * CASILLA
		end
		sigue.Visible = escrito and not p.botones and not p.espera
		if sigue.Visible and not quieto then
			sigue.Position = UDim2.fromOffset(px(w - 48 + (if ahora % 0.8 < 0.4 then 0 else 4)), px(h - 34))
		end
		local c = yo.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if q.lugar and not (r and r:IsA("BasePart") and (r.Position - q.lugar).Magnitude <= LEJOS) then
			Dialogo.cerrar() -- te fuiste caminando, o caíste
		end
	end)
	fondo.Activated:Connect(function()
		Dialogo.sigue(false)
	end)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = principal or fondo
	end
	if entra and not quieto then -- sube de abajo
		todo.Position = UDim2.fromOffset(0, px(36))
		TweenService:Create(todo, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new() }):Play()
	end
end

-- ===== Abrir, pasar y cerrar =====
local cuantas = 0
function Dialogo.cual(): number -- cambia con cada plática
	return cuantas
end
function Dialogo.abrir(q: Platica)
	cuantas += 1
	local estaba = platica
	platica, va = nil, 1
	if estaba and estaba.alCerrar then
		estaba.alCerrar()
	end
	platica = q
	Interfaz.ocultar("charla", true)
	Interfaz.despejar("charla", true)
	Interfaz.acciones.Visible = false
	gui.Enabled, controles.Enabled = true, true
	Kit.sonido("boton", 0.8)
	pintar(true)
end
-- Lo que sigue diciendo la misma persona.
function Dialogo.poner(paginas: { Pagina }, alAcabar: (() -> ())?)
	local q = platica
	if q then
		q.paginas, q.alAcabar, va = paginas, alAcabar, 1
		pintar(false)
	end
end
function Dialogo.cerrar()
	local q = platica
	if not q then
		return
	end
	platica = nil
	pintar(false)
	gui.Enabled, controles.Enabled = false, false
	GuiService.SelectedObject = nil
	Interfaz.ocultar("charla", false)
	Interfaz.despejar("charla", false)
	Interfaz.acciones.Visible = true
	if q.alCerrar then
		q.alCerrar()
	end
end
-- Un toque (o una tecla): primero salen todas las letras; después pasa la página. Donde hay botones, el dedo tiene que tocarlos; las teclas
-- aprietan el principal.
function Dialogo.sigue(tecla: boolean)
	local q = platica
	local p = if q then q.paginas[va] else nil
	if not q or not p or p.espera then
		return
	elseif not escrito then
		escrito = true
	elseif p.botones then
		local b = p.botones[1]
		if tecla and b then
			Kit.sonido("boton")
			b.hacer()
		elseif principal then
			Kit.destello(principal)
		end
	elseif va < #q.paginas then
		va += 1
		Kit.sonido("boton", 1.2, 0.6)
		pintar(false)
	elseif q.alAcabar then
		q.alAcabar()
	else
		Dialogo.cerrar()
	end
end

pasar.Pressed:Connect(function()
	if not UserInputService:GetFocusedTextBox() then
		Dialogo.sigue(true)
	end
end)
salir.Pressed:Connect(Dialogo.cerrar)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() -- giraron el aparato o cambió la ventana
	if platica then
		pintar(false)
	end
end)

return Dialogo
