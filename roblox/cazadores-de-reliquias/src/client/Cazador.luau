--!strict
-- El viejo cazador: te llama en cuanto llegas, te explica la misión que toca, te paga las que ya hiciste y, vencido el primer jefe, te da
-- encargos. Sobre su cabeza flota un «!» si tiene algo para ti, o un pergamino con palomita si hay un premio esperándote. Quien decide qué
-- toca y qué paga es el servidor (Misiones); aquí sólo se platica.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Trabajos = require(Compartido:WaitForChild("Trabajos"))
local Dialogo = require(script.Parent:WaitForChild("Dialogo"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Invita = require(script.Parent:WaitForChild("Invita"))
local Kit = require(script.Parent:WaitForChild("Menu"):WaitForChild("Kit"))
local Menu = require(script.Parent:WaitForChild("Menu"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Rastro = require(script.Parent:WaitForChild("Rastro"))
local Relatos = require(script.Parent:WaitForChild("Relatos"))
local Vecinos = require(script.Parent:WaitForChild("Vecinos"))
local txt, num = Interfaz.txt, Interfaz.num

local yo = Players.LocalPlayer
local Cazador = {}
local EL = Config.Cazador.Vecino
local LLAMA, CADA = 40, 7 -- desde qué tan lejos te llama, y cada cuántos segundos
local SALUDA, COBRA = 9, 7 -- a esta distancia te habla sin que toques nada: la primera vez, y con un premio pendiente

local function lista(): boolean
	return yo:GetAttribute("MisionLista") == true
end
local function conEncargos(): boolean
	return Trabajos.abiertos(function(jefe: string): boolean
		return num("Vencido" .. jefe) > 0
	end)
end

-- Lo que paga una misión.
local function pagos(m: Config.Mision): { Dialogo.Ficha }
	local fichas: { Dialogo.Ficha } = {}
	if m.exp > 0 then
		table.insert(fichas, { icono = "Nivel", texto = "+" .. m.exp })
	end
	if m.monedas > 0 then
		table.insert(fichas, { icono = "Monedas", texto = "+" .. m.monedas })
	end
	for id, cuantos in m.objetos or {} do
		table.insert(fichas, { icono = id, texto = "+" .. cuantos })
	end
	return fichas
end
local function vamos()
	Rastro.seguir(true)
	Dialogo.cerrar()
end
local deHoy = 0 -- el encargo del día del que ya te contó: una vez basta
local function verEncargos()
	Dialogo.cerrar()
	Menu.abrir("Misiones", "encargos")
end

-- La misión que toca, explicada. `antes`: lo que dice primero.
local function explicar(antes: { string }?): { Dialogo.Pagina }
	local m = Config.mision(txt("Encargo")) or Config.Misiones[#Config.Misiones]
	local paginas: { Dialogo.Pagina } = {}
	for _, t in antes or {} do
		table.insert(paginas, { t = Interfaz.pista(t) })
	end
	local botones: { Dialogo.Boton } = { { nombre = "Voy", texto = "¡VOY!", hacer = vamos } }
	if conEncargos() then
		table.insert(botones, { nombre = "VerEncargos", texto = "ENCARGOS", hacer = verEncargos })
	elseif m.id == Config.Encargos.Mision and Invita.puede() then -- el primer jefe: entre varios es más fácil
		table.insert(botones, { nombre = "Invitar", texto = "INVITAR", estilo = "Turq", hacer = Invita.abrir })
	end
	local t = Trabajos.leer(txt("Trabajo"))
	if t then -- lo que trae entre manos va primero
		table.insert(paginas, { t = Relatos.EncargoAMedias, tarea = { icono = t.icono, texto = Interfaz.encargo() }, botones = botones })
		return paginas
	end
	if num("Diario") > 0 and num("Diario") ~= deHoy and conEncargos() then
		deHoy = num("Diario")
		table.insert(paginas, { t = Relatos.EncargoDelDia, animo = "contento" })
	end
	for _, x in Relatos.da(m.id) do
		table.insert(paginas, { t = Interfaz.pista(x) })
	end
	local ultima = paginas[#paginas]
	ultima.tarea, ultima.fichas, ultima.botones = { icono = m.icono, texto = Interfaz.encargo() }, pagos(m), botones
	return paginas
end

-- Cuando el servidor conteste (cambia la misión) sigue platicando. Si no contesta (internet muy lento), `nada`.
local function alContestar(encargo: string, sigue: () -> (), nada: () -> ())
	local desde, cual = os.clock(), Dialogo.cual()
	while Dialogo.abierto() and Dialogo.cual() == cual and os.clock() - desde < 5 do
		if txt("Encargo") ~= encargo then
			sigue()
			return
		end
		task.wait()
	end
	if Dialogo.abierto() and Dialogo.cual() == cual then
		nada()
	end
end
-- Hay premio: te lo da y explica la que sigue.
local function pago(): { Dialogo.Pagina }
	local id = txt("Encargo")
	local m = Config.mision(id)
	if not m then
		return explicar()
	end
	local pagina: Dialogo.Pagina = { t = Relatos.paga(id), animo = "contento", fichas = pagos(m) }
	pagina.botones = { { nombre = "Recibir", texto = "¡GRACIAS!", hacer = function()
		Dialogo.poner({ { t = pagina.t, animo = "contento", fichas = pagina.fichas, espera = true } })
		Remotos.Mision:FireServer("hablar")
		alContestar(id, function()
			Kit.sonido("ascenso", 1.1)
			-- puede que la siguiente también estuviera hecha
			Dialogo.poner(if lista() then pago() else explicar(if id == Config.Encargos.Mision then { Relatos.Encargos } else nil))
		end, function()
			Dialogo.poner(pago())
		end)
	end } }
	return { pagina }
end
local function saludo(): { Dialogo.Pagina }
	local paginas: { Dialogo.Pagina } = {}
	for i, t in Relatos.Saludo do
		paginas[i] = { t = t, animo = if i == 1 then "contento" else nil }
	end
	return paginas
end

local hablo = "" -- la misión de la que ya te habló sin que tocaras nada: si cierras, no insiste
-- ¿Tiene algo que no puede esperar?
local function urge(): boolean
	return hablo ~= txt("Encargo") and (lista() or txt("Encargo") == "hablar")
end
function Cazador.hablar()
	local raiz, id = Vecinos.donde(EL), txt("Encargo")
	if id == "" then
		return -- todavía no llega tu partida
	end
	hablo = id
	local primera = id == "hablar"
	if primera then
		Remotos.Mision:FireServer("hablar") -- ya hablaste con él: la que sigue llega mientras te saluda
	end
	Dialogo.abrir({
		quien = "cazador", nombre = "CAZADOR", paginas = if primera then saludo() elseif lista() then pago() else explicar(),
		lugar = if raiz then raiz.Position else nil,
		alAcabar = if primera then function()
			alContestar("hablar", function()
				Dialogo.poner(explicar())
			end, Dialogo.cerrar)
		end else nil,
		alCerrar = function()
			Vecinos.platicar(nil)
		end,
	})
	Vecinos.platicar(EL)
end
Vecinos.alHablar[EL] = function(solo: boolean): boolean
	if not solo then
		Cazador.hablar()
		return true
	end
	return urge() -- ya te va a hablar en grande: que no suelte también su globo
end

-- ===== El letrero sobre su cabeza =====
local function colgar(raiz: BasePart, alto: number)
	local g = Instance.new("BillboardGui")
	g.Name = "Llamado"
	g.Size = UDim2.new(2.2, 22, 2.2, 22) -- de cerca crece como cualquier cosa del mundo; de lejos nunca se pierde
	g.AlwaysOnTop, g.LightInfluence, g.MaxDistance, g.ResetOnSpawn = true, 0, 230, false
	local d = Piezas.dibujo(g, "Llamado", "❗", UDim2.fromScale(1, 1), UDim2.new())
	g.Adornee, g.Enabled = raiz, false
	g.Parent = yo:WaitForChild("PlayerGui")
	local sube, dibujado, revisa = alto - raiz.Size.Y / 2 + 1.9, "", 0
	RunService.Heartbeat:Connect(function()
		local ahora = os.clock()
		if ahora > revisa then
			revisa = ahora + 0.25
			local que = if lista() then "Cumplida" elseif txt("Encargo") == "hablar" or (conEncargos() and txt("Trabajo") == "") then "Llamado" else ""
			g.Enabled = que ~= "" and Interfaz.gui.Enabled and Vecinos.quien() ~= EL -- con su globo abierto se encimarían
			if que ~= "" and que ~= dibujado then
				dibujado = que
				Piezas.cambiar(d, que, Iconos.emoji(que) or "❗")
			end
		end
		if g.Enabled then
			g.StudsOffsetWorldSpace = Vector3.new(0, sube + (if GuiService.ReducedMotionEnabled then 0 else math.floor(math.sin(ahora * 3.2) * 3 + 0.5) * 0.12), 0)
		end
	end)
end

-- Hasta vencer al primer jefe, el rastro dorado del piso te lleva solo de misión en misión; después, sólo si lo pides.
local function novato(): boolean
	for _, m in Config.Misiones do
		if m.id == txt("Encargo") then
			return true
		elseif m.id == Config.Encargos.Mision then
			return false
		end
	end
	return false
end

local function esperarlo(): (BasePart, number) -- hasta que llegue esa parte del mapa
	while true do
		local raiz, alto = Vecinos.donde(EL)
		if raiz then
			return raiz, alto
		end
		task.wait(0.5)
	end
end
function Cazador.iniciar()
	task.spawn(function()
		local raiz, alto = esperarlo()
		colgar(raiz, alto)
		local grito, turno = 0, 0
		while true do
			task.wait(0.4)
			local c = yo.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local d = if r and r:IsA("BasePart") then (r.Position - raiz.Position).Magnitude else math.huge
			local id, ahora = txt("Encargo"), os.clock()
			if not Interfaz.gui.Enabled then
				grito = math.max(grito, ahora + 1.5)
			elseif urge() and d < (if id == "hablar" then SALUDA else COBRA) then
				Cazador.hablar()
			elseif id == "hablar" and d < LLAMA and ahora > grito then
				grito = ahora + CADA
				Vecinos.llamar(EL, Relatos.Llamados[turno % #Relatos.Llamados + 1])
				turno += 1
			end
		end
	end)
	local antes = ""
	local function guiar()
		if txt("Encargo") ~= antes then
			antes = txt("Encargo")
			Rastro.seguir(novato())
		end
	end
	yo:GetAttributeChangedSignal("Encargo"):Connect(guiar)
	guiar()
	-- al entrar, y a medianoche si sigues jugando: hay encargo del día
	local anuncio = 0
	local function anunciar()
		local dia = num("Diario")
		if dia > 0 and dia ~= anuncio and conEncargos() and txt("Trabajo") == "" then
			anuncio = dia
			Interfaz.anunciar({ titulo = "Hay encargo del día", sub = "Cúmplelo y el viejo cazador te regala un cofre", color = Color3.fromRGB(255, 205, 80), dura = 3, icono = "Encargos", grupo = "diario" })
		end
	end
	yo:GetAttributeChangedSignal("Diario"):Connect(anunciar)
	anunciar()
end

return Cazador
