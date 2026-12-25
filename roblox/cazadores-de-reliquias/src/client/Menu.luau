--!strict
-- Menú: reliquias, mejoras, poderes (altar), equipo de jefes, secretos, exclusivos, tienda, botín, guía y ajustes.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Efectos = require(script.Parent:WaitForChild("Efectos"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local num, txt = Piezas.num, Piezas.txt
local redondo, borde, marco, texto, boton, relleno = Piezas.redondo, Piezas.borde, Piezas.marco, Piezas.texto, Piezas.boton, Piezas.relleno
local BLANCO, FONDO, PANEL, ORO, GRIS, CLARO, VERDE = Piezas.BLANCO, Piezas.FONDO, Piezas.PANEL, Piezas.ORO, Piezas.GRIS, Piezas.CLARO, Piezas.VERDE

local yo = Players.LocalPlayer
local Menu = {}
local reliquias: { [string]: number } = {} -- familia -> rareza
local equipo: { [string]: boolean } = {} -- "cabeza|JefePiedra"
local ANCHO, ALTO, W = 860, 470, 664
local ALTO_MINIMO = 340 -- lo que se necesita para que la pestaña abierta enseñe algo

local menu = marco(Interfaz.lienzo, UDim2.fromOffset(ANCHO, ALTO), UDim2.fromScale(0.5, 0.5), FONDO, 0.03)
menu.AnchorPoint = Vector2.new(0.5, 0.5)
redondo(menu, 18)
borde(menu, ORO, 3)
menu.Active = true
menu.Visible = false
menu.ZIndex = 5
local propia = Instance.new("UIScale")
propia.Parent = menu

local cerrar = boton(menu, "X", UDim2.fromOffset(40, 40), UDim2.new(1, -30, 0, -10), Piezas.ROJO)
relleno(cerrar, 0.18)
local contenido = Instance.new("ScrollingFrame")
contenido.Size = UDim2.new(0, W + 14, 1, -28)
contenido.Position = UDim2.fromOffset(172, 14)
contenido.BackgroundTransparency = 1
contenido.BorderSizePixel = 0
contenido.ScrollBarThickness = 8
contenido.CanvasSize = UDim2.new()
contenido.Parent = menu
local pestana = "Reliquias"
local pintar: () -> ()
local repintar: () -> ()

-- Un icono cuadrado. `falta`: todavía no es tuyo, sale su silueta (o `falta` mismo, si no hay dibujos).
local function icono(padre: Instance, nombre: string, emoji: string, x: number, y: number, lado: number, falta: string?): GuiObject
	local d = Piezas.dibujo(padre, nombre, falta or emoji, UDim2.fromOffset(lado, lado), UDim2.fromOffset(x, y))
	if falta then
		Piezas.silueta(d)
	end
	return d
end
local function gema(padre: Instance, rareza: number, x: number, y: number, lado: number)
	icono(padre, Iconos.rareza(rareza), Botin.Rarezas[rareza].icono, x, y, lado)
end
-- Lo que cuesta algo: la moneda (y la esencia) con su número, centrados en un pedazo del botón.
local function precio(padre: Instance, x: number, y: number, ancho: number, alto: number, monedas: number, esencias: number?)
	local cosas = { { "Monedas", "🪙", tostring(monedas) } }
	if esencias then
		table.insert(cosas, { "Esencia", "💠", tostring(esencias) })
	end
	local total = (#cosas - 1) * 8
	for _, c in cosas do
		total += alto + 3 + #c[3] * alto * 0.62
	end
	x += (ancho - total) / 2
	for _, c in cosas do
		icono(padre, c[1], c[2], x, y, alto)
		texto(padre, c[3], UDim2.fromOffset(#c[3] * alto * 0.62, alto), UDim2.fromOffset(x + alto + 3, y), true)
		x += alto + 11 + #c[3] * alto * 0.62
	end
end
-- Un párrafo: ocupa los renglones que haga falta para que la letra no se achique. Devuelve dónde sigue lo demás.
-- Si empieza con un emoji que tiene dibujo, el dibujo va a la izquierda.
local RENGLON, POR_RENGLON = 20, 70
local function linea(entero: string, y: number, color: Color3?): number
	local nombre: string?, t = nil, entero
	if Iconos.lamina() then
		nombre, t = Iconos.leer(entero)
	end
	local x = if nombre then 34 else 4
	local alto = math.ceil((utf8.len(t) or #t) / (POR_RENGLON - x // 9)) * RENGLON
	local l = texto(contenido, t, UDim2.fromOffset(W - 4 - x, alto), UDim2.fromOffset(x, y), true)
	if nombre then
		icono(contenido, nombre, "", 0, y + (alto - 28) / 2, 28)
	end
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.TextColor3 = color or CLARO
	return y + alto + 5
end
local function caja(alto: number, y: number, x: number?, ancho: number?): Frame
	local f = marco(contenido, UDim2.fromOffset(ancho or W, alto), UDim2.fromOffset(x or 0, y), PANEL)
	redondo(f, 12)
	return f
end
local function alPulsar(b: GuiButton, f: () -> ())
	b.Activated:Connect(function()
		Efectos.sonido("boton")
		f()
	end)
end
local olvidarFicha: () -> ()
local function ir(a: string)
	olvidarFicha()
	pestana = a
	contenido.CanvasPosition = Vector2.zero
	pintar()
end
-- Reliquias que tengo, ordenadas: primero las armas y lo más raro.
local function mias(tipo: string?): { string }
	local lista = {}
	for _, familia in Habilidades.Orden do
		if reliquias[familia] and (tipo == nil or Habilidades.Familias[familia].tipo == tipo) then
			table.insert(lista, familia)
		end
	end
	return lista
end
local function esActual(familia: string): boolean
	return Interfaz.equipada("arma") == familia or Interfaz.equipada("poder") == familia
end

local PINTORES: { [string]: () -> number } = {}

function PINTORES.Reliquias(): number
	local y = linea("Llevas un arma y un poder a la vez. Cada uno sube de nivel SÓLO si lo usas: así pega más y abre sus ataques.", 0)
	y = linea("Entre más rara es una reliquia, más fuerte pega y más niveles pide cada ataque (la tabla está en la Guía).", y, ORO) + 3
	local lista = mias("arma")
	for _, familia in mias("poder") do
		table.insert(lista, familia)
	end
	for i, familia in lista do
		local f, r = Habilidades.Familias[familia], Botin.Rarezas[reliquias[familia]]
		local puesta = esActual(familia)
		local b = boton(contenido, "", UDim2.fromOffset(160, 134), UDim2.fromOffset(((i - 1) % 4) * 168, y + math.floor((i - 1) / 4) * 144), if puesta then Color3.fromRGB(70, 95, 60) else PANEL)
		borde(b, r.color, if puesta then 4 else 2)
		icono(b, familia, f.icono, 52, 0, 56)
		gema(b, reliquias[familia], 126, 4, 28)
		texto(b, f.nombre, UDim2.new(1, -12, 0, 19), UDim2.fromOffset(6, 53))
		texto(b, r.nombre, UDim2.new(1, -12, 0, 17), UDim2.fromOffset(6, 73)).TextColor3 = r.color
		local pide = num("RelPide" .. familia)
		texto(b, `Nivel {num("Rel" .. familia)}`, UDim2.fromOffset(62, 15), UDim2.fromOffset(10, 92), true)
		Piezas.barra(b, UDim2.fromOffset(74, 8), UDim2.fromOffset(76, 96), f.color, if pide > 0 then num("RelExp" .. familia) / pide else 1)
		texto(b, if puesta then "✅ La llevas" elseif f.tipo == "arma" then "Tocar para equipar" else "Se cambia en el altar", UDim2.new(1, -12, 0, 14), UDim2.fromOffset(6, 113)).TextColor3 = CLARO
		alPulsar(b, function()
			if f.tipo == "arma" then
				Remotos.Equipar:FireServer(familia)
			else
				ir("Poderes")
			end
		end)
	end
	return y + 6 + math.ceil(#lista / 4) * 144
end

-- ===== Ficha de un ataque =====
-- Qué tan fuerte es hoy y cuánto sube cada uno de sus atributos al despertarlo (rework). `desde`: el rework que tenía al apretar el
-- botón; cuando ya subió, la ficha enseña lo que ganó.
local ficha: { familia: string, i: number, desde: number? }? = nil
function olvidarFicha()
	ficha = nil
end
local GANA = Color3.fromRGB(140, 240, 150)
local QUE_HACE: { [string]: string } = { quemar = "Quema", lento = "Frena", congelar = "Congela", aturdir = "Aturde", elevar = "Levanta" }
type Dato = { icono: string, emoji: string, nombre: string, valor: number, texto: string }
local function corto(n: number): string -- 14.30 -> "14.3", 6.00 -> "6"
	return (string.gsub(string.format(if n < 1 then "%.2f" else "%.1f", n), "%.?0+$", ""))
end
-- Lo que suman tus runas puestas, con la misma cuenta que hace el servidor.
local function conRunas(campo: string): number
	local tiene: { [string]: number }, puestas: { string } = {}, {}
	for i = 1, #Config.RanurasRuna do
		local jefe = txt("Ranura" .. i)
		puestas[i], tiene[jefe] = jefe, num("Runa_" .. jefe)
	end
	return Runas.suma(num("Nivel"), tiene, puestas, campo)
end
local function datosDe(familia: string, i: number, rework: number): { Dato }
	local f, r = Habilidades.Familias[familia], Botin.Rarezas[reliquias[familia]]
	local h = Habilidades.con(f.habilidades[i], rework)
	local lista: { Dato } = {}
	local function pon(nombreIcono: string, emoji: string, nombre: string, valor: number, t: string)
		table.insert(lista, { icono = nombreIcono, emoji = emoji, nombre = nombre, valor = valor, texto = t })
	end
	local dano = h.dano * r.dano * Config.fuerza(num(if f.tipo == "arma" then "AtrArma" else "AtrPoder"), num("Rel" .. familia), rework)
		* (1 + conRunas("fuerza") + conRunas(f.tipo))
	pon("Fuerza", "⚔️", "Daño", dano, tostring(math.floor(dano + 0.5)) .. (if h.golpes then ` x{h.golpes}` else ""))
	local area = if h.forma == "cono" then h.alcance else h.radio
	pon("Poder", "✨", "Área", area, corto(area))
	if h.alcance > 0 and h.forma ~= "cono" then
		pon("Fijar", "🎯", "Alcance", h.alcance, corto(h.alcance))
	end
	local hace, dura = if h.efecto then QUE_HACE[h.efecto] else nil, h.duracion
	if hace and dura then
		pon(familia, f.icono, hace, dura, `{corto(dura)} s`)
	end
	local espera = h.espera * r.espera
	pon("Velocidad", "⏱️", if i == 1 then "Entre golpes" else "Recarga", espera, `{corto(espera)} s`)
	if h.energia > 0 then
		pon("Energia", "⚡", "Energía", h.energia, tostring(h.energia))
	end
	return lista
end
local function pintarFicha(familia: string, i: number, desde: number?): number
	local f = Habilidades.Familias[familia]
	local h, nivel, rareza = f.habilidades[i], num("Rel" .. familia), reliquias[familia]
	local rework = Config.reworkDe(yo:GetAttribute("Rework" .. familia), i)
	local listo = desde ~= nil and rework > desde -- acaba de despertar
	local sig = Config.Reliquia.Rework[rework + 1]
	-- qué se compara: lo de antes con lo que ganó, lo de hoy con lo que viene o, ya al máximo, lo normal con lo suyo
	local a = if listo and desde then desde elseif sig then rework else 0
	local b = if listo then rework elseif sig then rework + 1 else rework
	local paso = Config.Reliquia.Rework[b]

	local volver = boton(contenido, "« Volver", UDim2.fromOffset(112, 44), UDim2.fromOffset(0, 4), GRIS)
	relleno(volver, 0.24)
	alPulsar(volver, function()
		ficha = nil
		pintar()
	end)
	icono(contenido, if i == 1 then familia else familia .. i, h.icono, 124, 0, 52)
	texto(contenido, `{h.nombre} {string.rep("★", rework)}`, UDim2.fromOffset(W - 190, 28), UDim2.fromOffset(184, 0), true).TextColor3 = f.color
	texto(contenido, if listo then `¡Despertó! Así subieron sus atributos con el {paso.nombre}` elseif sig then `Con el {paso.nombre} suben todos sus atributos` else "Despierto al máximo: así subió desde el principio",
		UDim2.fromOffset(W - 190, 20), UDim2.fromOffset(184, 30), true).TextColor3 = if listo then GANA else CLARO

	local y = 60
	local antes, luego = datosDe(familia, i, a), datosDe(familia, i, b)
	for k, q in antes do
		local z = luego[k]
		local c = caja(56, y + (k - 1) // 2 * 62, (k - 1) % 2 * 336, 328)
		icono(c, q.icono, q.emoji, 7, 7, 42)
		texto(c, q.nombre, UDim2.fromOffset(150, 17), UDim2.fromOffset(58, 5), true).TextColor3 = CLARO
		texto(c, q.texto, UDim2.fromOffset(74, 26), UDim2.fromOffset(58, 24), true)
		texto(c, "»", UDim2.fromOffset(18, 26), UDim2.fromOffset(134, 23)).TextColor3 = CLARO
		texto(c, z.texto, UDim2.fromOffset(92, 30), UDim2.fromOffset(158, 21), true).TextColor3 = GANA
		local cambio = math.floor((z.valor / q.valor - 1) * 100 + 0.5)
		texto(c, `{if cambio > 0 then "+" else ""}{cambio}%`, UDim2.fromOffset(66, 24), UDim2.fromOffset(256, 16)).TextColor3 = GANA
	end
	y += math.ceil(#antes / 2) * 62 + 2
	y = linea(`🌟 Además: {paso.texto}.`, y, ORO) + 2
	if listo or not sig then
		if listo and sig then
			local otra = boton(contenido, `Ver lo que da el {sig.nombre}`, UDim2.fromOffset(W, 48), UDim2.fromOffset(0, y), PANEL)
			relleno(otra, 0.24)
			alPulsar(otra, function()
				ficha = { familia = familia, i = i }
				pintar()
			end)
			y += 54
		end
		return y
	end
	local pide = Config.nivelQuePide(rareza, i, rework + 1)
	local falta = if i > num("Abre" .. familia) then `Primero ábrelo: nivel {Config.nivelQuePide(rareza, i, 0)} de {f.corto}`
		elseif nivel < pide then `Pide nivel {pide} de {f.corto} (vas en el {nivel}): úsalo más`
		elseif num("Esencias") < sig.esencias then "Te faltan esencias: las sueltan los jefes"
		elseif num("Monedas") < sig.monedas then "Te faltan monedas"
		else nil
	local w = boton(contenido, "", UDim2.fromOffset(W, 60), UDim2.fromOffset(0, y), if falta then GRIS else Color3.fromRGB(190, 130, 40))
	icono(w, if falta then "Candado" else "Rework", if falta then "🔒" else "🌟", 14, 7, 46)
	texto(w, `Despertar: {sig.nombre}`, UDim2.fromOffset(330, if falta then 27 else 34), UDim2.fromOffset(74, if falta then 6 else 13), true)
	if falta then
		texto(w, falta, UDim2.fromOffset(350, 19), UDim2.fromOffset(74, 35), true)
	end
	precio(w, W - 220, 15, 210, 30, sig.monedas, sig.esencias)
	alPulsar(w, function()
		ficha = { familia = familia, i = i, desde = rework }
		Remotos.Mejorar:FireServer(familia, i)
	end)
	return y + 66
end

-- Zona de mejoras: atributos con puntos de nivel, el nivel de cada arma y poder, y el rework de cada ataque.
function PINTORES.Mejoras(): number
	if ficha and reliquias[ficha.familia] then
		return pintarFicha(ficha.familia, ficha.i, ficha.desde)
	end
	local function dato(nombre: string, emoji: string, t: string, x: number)
		icono(contenido, nombre, emoji, x, -2, 30)
		texto(contenido, t, UDim2.fromOffset(150, 26), UDim2.fromOffset(x + 34, 0), true).TextColor3 = ORO
	end
	dato("Nivel", "⭐", `Puntos: {num("Puntos")}`, 2)
	dato("Monedas", "🪙", tostring(num("Monedas")), W - 330)
	dato("Esencia", "💠", `{num("Esencias")} esencias`, W - 180)
	local y = 32
	for i, nombre in Config.Atributos do
		local info = Config.InfoAtributos[nombre]
		local f = caja(56, y + math.floor((i - 1) / 2) * 62, ((i - 1) % 2) * 336, 328)
		local valor = num("Atr" .. nombre)
		icono(f, if nombre == "Arma" then "Fuerza" else nombre, info.icono, 6, 6, 44)
		texto(f, `{info.nombre}  {valor}/{Config.TopeAtributo}`, UDim2.fromOffset(196, 26), UDim2.fromOffset(56, 4), true)
		texto(f, info.texto, UDim2.fromOffset(204, 17), UDim2.fromOffset(57, 33), true).TextColor3 = CLARO
		local puede = num("Puntos") > 0 and valor < Config.TopeAtributo
		local b = boton(f, "+", UDim2.fromOffset(56, 44), UDim2.new(1, -62, 0, 6), if puede then VERDE else GRIS)
		b.Activated:Connect(function()
			Efectos.sonido("boton", nil, 1.2)
			Remotos.SubirAtributo:FireServer(nombre)
		end)
	end
	y += math.ceil(#Config.Atributos / 2) * 62 + 6
	y = linea(`⬆️ Armas y poderes sólo suben de nivel si los usas. Cada nivel da +{Config.Reliquia.DanoPorNivel * 100}% de daño y va abriendo sus ataques.`, y, ORO)
	y = linea("🌟 Rework: en la forja del refugio despiertas UN ataque a la vez y le suben TODOS sus atributos. Toca un ataque para ver cuánto.", y) + 4
	local lista = mias()
	table.sort(lista, function(a, b) -- primero las que llevas puestas
		local pa, pb = esActual(a), esActual(b)
		if pa ~= pb then
			return pa
		end
		return (table.find(Habilidades.Orden, a) or 0) < (table.find(Habilidades.Orden, b) or 0)
	end)
	for _, familia in lista do
		local f = Habilidades.Familias[familia]
		local nivel, rareza = num("Rel" .. familia), reliquias[familia]
		local lleva, pide = num("RelExp" .. familia), num("RelPide" .. familia)
		local c = caja(124, y)
		borde(c, f.color, if esActual(familia) then 3 else 1)
		icono(c, familia, f.icono, 6, 0, 40)
		gema(c, rareza, 46, 5, 28)
		texto(c, `{f.nombre} · Nivel {nivel}`, UDim2.fromOffset(266, 26), UDim2.fromOffset(78, 6), true).TextColor3 = f.color
		texto(c, `+{math.floor(Config.danoNivel(nivel) * 100 + 0.5)}% de daño`, UDim2.fromOffset(110, 20), UDim2.fromOffset(352, 10), true)
		Piezas.barra(c, UDim2.fromOffset(180, 12), UDim2.fromOffset(W - 192, 9), f.color, if pide > 0 then lleva / pide else 1)
		texto(c, if pide > 0 then `{lleva} / {pide} para el nivel {nivel + 1}` else "Nivel máximo", UDim2.fromOffset(180, 16), UDim2.fromOffset(W - 192, 25), true).TextColor3 = CLARO
		for i, h in f.habilidades do
			local x = 8 + (i - 1) * 164
			local abierto = i <= num("Abre" .. familia)
			local rework = Config.reworkDe(yo:GetAttribute("Rework" .. familia), i)
			local sig = Config.Reliquia.Rework[rework + 1]
			local toca = abierto and sig ~= nil and nivel >= Config.nivelQuePide(rareza, i, rework + 1) -- ya puede despertar
			local puede = toca and num("Monedas") >= sig.monedas and num("Esencias") >= sig.esencias
			local w = boton(c, "", UDim2.fromOffset(160, 74), UDim2.fromOffset(x - 4, 43), if puede then Color3.fromRGB(190, 130, 40) else Color3.fromRGB(74, 61, 52))
			icono(w, if not abierto then "Candado" elseif i == 1 then familia else familia .. i, if abierto then h.icono else "🔒", 4, 3, 32)
			texto(w, `{h.nombre} {string.rep("★", rework)}`, UDim2.fromOffset(118, 19), UDim2.fromOffset(38, 9), true)
			if toca then
				texto(w, sig.nombre, UDim2.fromOffset(152, 17), UDim2.fromOffset(4, 36)).TextColor3 = if puede then BLANCO else CLARO
				precio(w, 0, 54, 160, 17, sig.monedas, sig.esencias)
			else
				texto(w, if not abierto then `Se abre en nivel {Config.nivelQuePide(rareza, i, 0)}` elseif sig then `{sig.nombre} en nivel {Config.nivelQuePide(rareza, i, rework + 1)}` else "Despierto al máximo",
					UDim2.fromOffset(148, 17), UDim2.fromOffset(6, 44)).TextColor3 = if sig then CLARO else ORO
			end
			alPulsar(w, function()
				ficha = { familia = familia, i = i }
				contenido.CanvasPosition = Vector2.zero
				pintar()
			end)
		end
		y += 132
	end
	return y
end

local function deDonde(familia: string): string
	for _, tipo in Config.OrdenJefes do
		local jefe = Config.Enemigos[tipo].jefe
		if jefe and jefe.poder == familia then
			return `Sólo lo suelta: {Config.Enemigos[tipo].nombre}`
		end
	end
	return if Habilidades.Familias[familia].origen == "pase" then "Exclusivo" else "Sale en cofres y jefes"
end
local function junto(): boolean -- ¿estoy en el altar?
	local mapa, c = workspace:FindFirstChild("Mapa"), yo.Character
	local a = mapa and mapa:FindFirstChild("AltarPoderes")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return a ~= nil and r ~= nil and a:IsA("BasePart") and r:IsA("BasePart") and (a.Position - r.Position).Magnitude <= Config.Altar.Radio
end
-- Altar: el poder vive en ti. Cambiarlo cuesta y tiene espera; cada poder conserva su nivel.
function PINTORES.Poderes(): number
	local falta = num("CambioPoder") - workspace:GetServerTimeNow()
	local actual, cerca = Interfaz.equipada("poder"), junto()
	local y = linea(`El poder se une a ti: sólo se cambia en el Altar del refugio. Cuesta {Config.Altar.Monedas} monedas y después el altar descansa {Config.Altar.Espera / 60} min.`, 0) + 3
	local lista = {}
	for _, con in { true, false } do
		for _, familia in Habilidades.Orden do
			if Habilidades.Familias[familia].tipo == "poder" and (reliquias[familia] ~= nil) == con then
				table.insert(lista, familia)
			end
		end
	end
	for _, familia in lista do
		local f, rareza = Habilidades.Familias[familia], reliquias[familia]
		local c = caja(76, y)
		icono(c, familia, f.icono, 6, 7, 62, if rareza then nil else "❔")
		local titulo = texto(c, f.nombre .. (if rareza then ` · Nivel {num("Rel" .. familia)}` else ""), UDim2.fromOffset(if rareza then 370 else 400, 25), UDim2.fromOffset(if rareza then 106 else 76, 7), true)
		titulo.TextColor3 = if rareza then f.color else GRIS:Lerp(BLANCO, 0.4)
		texto(c, Habilidades.relacion(familia), UDim2.fromOffset(200, 18), UDim2.fromOffset(77, 43), true).TextColor3 = CLARO
		if rareza then
			gema(c, rareza, 74, 5, 29)
			icono(c, familia .. "4", f.habilidades[4].icono, 284, 35, 34)
		end
		texto(c, if rareza then f.habilidades[4].nombre else deDonde(familia), UDim2.fromOffset(if rareza then 180 else 216, 18), UDim2.fromOffset(if rareza then 322 else 284, 43), true).TextColor3 = CLARO
		if rareza then
			borde(c, f.color, if familia == actual then 3 else 1)
			local t, color, sirve, cuesta = "Unir", Color3.fromRGB(110, 80, 190), true, false
			local estrena = Config.Pases[familia] ~= nil and num("Rel" .. familia) <= 1 and num("RelExp" .. familia) == 0
			if familia == actual then
				t, color, sirve = "✅ Unido a ti", VERDE, false
			elseif not cerca then
				t, color = "Ve al altar", GRIS
			elseif actual and estrena then
				t = "Unir gratis"
			elseif actual and falta > 0 then
				t, color = `⏳ {math.ceil(falta / 60)} min`, GRIS
			elseif actual then
				t, cuesta = "", true
			end
			local b = boton(c, t, UDim2.fromOffset(150, 48), UDim2.new(1, -160, 0, 14), color)
			if cuesta then
				texto(b, "Unir", UDim2.fromOffset(52, 28), UDim2.fromOffset(12, 10))
				precio(b, 64, 11, 84, 26, Config.Altar.Monedas)
			else
				relleno(b, 0.2)
			end
			if sirve then
				alPulsar(b, function()
					Remotos.Vincular:FireServer(familia)
				end)
			end
		end
		y += 84
	end
	return y
end

-- Un % con las cifras justas: 70, 3.5, 0.005.
local function pct(p: number): string
	return string.format("%.3g%%", p)
end
local function puestaEn(jefe: string): number -- en qué lugar la llevas (0 = en ninguno)
	for i = 1, #Config.RanurasRuna do
		if txt("Ranura" .. i) == jefe then
			return i
		end
	end
	return 0
end
-- Tocar una runa: si la llevas, te la quitas; si no, va al primer lugar libre y, sin ninguno, sustituye al último.
local function tocarRuna(jefe: string)
	local donde = puestaEn(jefe)
	if donde > 0 then
		Remotos.Runa:FireServer(donde, "")
		return
	end
	local abiertos = Runas.lugares(num("Nivel"))
	local va = abiertos
	for i = abiertos, 1, -1 do
		if txt("Ranura" .. i) == "" then
			va = i
		end
	end
	Remotos.Runa:FireServer(va, jefe)
end

-- Tus lugares para runas: los cerrados dicen a qué nivel se abren; tocar uno lleno lo vacía.
local function pintarLugares(y: number): number
	local abiertos = Runas.lugares(num("Nivel"))
	for i, pide in Config.RanurasRuna do
		local jefe = txt("Ranura" .. i)
		local runa = if i <= abiertos then Runas.Todas[jefe] else nil
		local b = boton(contenido, "", UDim2.fromOffset(214, 60), UDim2.fromOffset((i - 1) * 224, y), if runa then Color3.fromRGB(70, 95, 60) else PANEL)
		borde(b, if runa then runa.color else GRIS, if runa then 3 else 1)
		if runa then
			icono(b, Iconos.runa(jefe), runa.icono, 5, 7, 46)
		elseif i > abiertos then
			icono(b, "Candado", "🔒", 6, 8, 44)
		else -- un hueco donde cabe una
			local hueco = marco(b, UDim2.fromOffset(38, 38), UDim2.fromOffset(9, 11), FONDO, 0.2)
			redondo(hueco, 6)
			borde(hueco, GRIS, 2)
			texto(hueco, "+", UDim2.fromScale(1, 1), UDim2.new()).TextColor3 = CLARO
		end
		texto(b, if runa then Runas.titulo(jefe, num("Runa_" .. jefe)) elseif i > abiertos then `Lugar {i}` else "Lugar libre", UDim2.fromOffset(154, 24), UDim2.fromOffset(54, 8), true)
		texto(b, if runa then "Tocar para quitarla" elseif i > abiertos then `Se abre en nivel {pide}` else "Toca una de abajo", UDim2.fromOffset(154, 18), UDim2.fromOffset(54, 34), true).TextColor3 = CLARO
		alPulsar(b, function()
			if runa then
				Remotos.Runa:FireServer(i, "")
			end
		end)
	end
	return y + 68
end

-- Una tarjeta por cada runa que se puede ganar: qué hace, qué hará al subir y con qué % te puede caer.
local function pintarRuna(jefe: string, y: number): number
	local runa, nivel = Runas.Todas[jefe], num("Runa_" .. jefe)
	local puesta = puestaEn(jefe) > 0
	local renglones = {}
	if nivel == 0 then
		table.insert(renglones, `Con ella: {Runas.texto(jefe, 1)}`)
	else
		table.insert(renglones, `Ahora: {Runas.texto(jefe, nivel)}`)
		table.insert(renglones, if nivel < Runas.Maximo then `Al subir a {Runas.romano(nivel + 1)}: {Runas.texto(jefe, nivel + 1)}` else "Está al máximo: ya no vuelve a salir")
	end
	if nivel < Runas.Maximo then
		local ahora = Botin.tiradas(jefe, 1 + num("SuerteRunas"), 0, num("Faltas" .. jefe), nivel, false).runa
		table.insert(renglones, `Cae {pct(runa.caeBase)} por victoria · si no sale, sube {pct(runa.sube)} · ahora {pct(ahora)}`)
	end
	local alto = 36 + #renglones * 23
	local b = boton(contenido, "", UDim2.fromOffset(W, alto), UDim2.fromOffset(0, y), if puesta then Color3.fromRGB(70, 95, 60) else PANEL)
	borde(b, if nivel > 0 then runa.color else GRIS, if puesta then 4 else 2)
	local piedra = icono(b, Iconos.runa(jefe), if nivel > 0 then runa.icono else "🔒", 6, 6, 52)
	if nivel == 0 then
		Piezas.apagado(piedra)
	end
	texto(b, if nivel > 0 then Runas.titulo(jefe, nivel) else runa.nombre, UDim2.fromOffset(330, 24), UDim2.fromOffset(64, 6), true).TextColor3 = if nivel > 0 then runa.color else BLANCO
	local quien = Config.Enemigos[jefe].nombre
	texto(b, if puesta then "✅ Puesta (tocar para quitar)" elseif nivel > 0 then "Tocar para ponértela" else `La suelta: {quien}`, UDim2.fromOffset(250, 20), UDim2.fromOffset(W - 258, 8)).TextColor3 = if puesta then ORO else CLARO
	for i, t in renglones do
		texto(b, t, UDim2.fromOffset(W - 72, 20), UDim2.fromOffset(64, 10 + i * 23), true).TextColor3 = if i == 1 then BLANCO else CLARO
	end
	alPulsar(b, function()
		if nivel > 0 then
			tocarRuna(jefe)
		end
	end)
	return y + alto + 8
end

-- ¿Es un arma viva que todavía no es tuya? La primera vez que la vences te la quedas.
local function porGanar(tipo: string): boolean
	local jefe = Config.Enemigos[tipo].jefe
	return jefe ~= nil and Config.Escondidas[jefe.poder] ~= nil and reliquias[jefe.poder] == nil
end
-- Tus % de hoy contra ese jefe peleando solo, y si te falta alguna pieza suya. Los enseñan Equipo y Botín.
local function realesDe(tipo: string, suerte: number): ({ [string]: number }, boolean)
	local falta = false
	for _, puesto in Config.Puestos do
		falta = falta or (Config.Equipo[tipo] ~= nil and not equipo[puesto .. "|" .. tipo])
	end
	return Botin.reales(Botin.tiradas(tipo, suerte, num("Intentos" .. tipo), num("Faltas" .. tipo), num("Runa_" .. tipo), falta, porGanar(tipo))), falta
end

function PINTORES.Equipo(): number
	local y = linea("🔷 Runas de jefe: cada jefe suelta la suya, y sólo él. Sólo cuentan las que llevas puestas; repetida, la tuya sube de nivel (hasta V).", 0, ORO) + 2
	y = pintarLugares(y)
	for _, jefe in Config.OrdenJefes do
		if Runas.Todas[jefe] then
			y = pintarRuna(jefe, y)
		end
	end
	y = linea("Cada jefe suelta una pieza suya que te falte (junto a su nombre, tu % de hoy peleando solo). Todas las del mismo lugar dan lo mismo: elige la que más te guste.", y + 6) + 2
	for _, tipo in Config.OrdenJefes do
		local info = Config.Enemigos[tipo]
		local color = if info.elemento then Habilidades.Familias[info.elemento].color else ORO
		local reales, falta = realesDe(tipo, 1 + num("SuerteRunas"))
		icono(contenido, tipo, if info.jefe then info.jefe.icono else "", 0, y - 8, 34)
		local quien = texto(contenido, `{info.nombre} · {if falta then "pieza: " .. pct(reales.equipo) .. " por victoria" else "ya tienes sus piezas"}`, UDim2.fromOffset(W - 48, 20), UDim2.fromOffset(40, y), true)
		quien.TextColor3 = color
		for i, puesto in Config.Puestos do
			local ip = Config.InfoPuestos[puesto]
			local tengo = equipo[puesto .. "|" .. tipo]
			local puesta = txt("Puesto_" .. puesto) == tipo
			local b = boton(contenido, "", UDim2.fromOffset(214, 92), UDim2.fromOffset((i - 1) * 224, y + 26), if puesta then Color3.fromRGB(70, 95, 60) else PANEL)
			borde(b, if tengo then color else GRIS, if puesta then 4 else 2)
			icono(b, ip.nombre, ip.icono, 5, 7, 50, if tengo then nil else "🔒")
			texto(b, Config.Equipo[tipo][puesto], UDim2.fromOffset(150, 24), UDim2.fromOffset(58, 10), true)
			texto(b, ip.texto, UDim2.fromOffset(150, 18), UDim2.fromOffset(58, 38), true).TextColor3 = CLARO
			texto(b, if puesta then "✅ Puesto (tocar para quitar)" elseif tengo then "Tocar para ponértelo" else "Aún no la tienes", UDim2.fromOffset(196, 17), UDim2.fromOffset(9, 66), true).TextColor3 = if puesta then ORO else CLARO
			alPulsar(b, function()
				if tengo then
					Remotos.Ponerse:FireServer(puesto, if puesta then "" else tipo)
				end
			end)
		end
		y += 130
	end
	return y
end

function PINTORES.Secretos(): number
	local y = linea("Hay armas clavadas en lugares secretos. No salen en cofres: hay que encontrarlas, ser digno y sacarlas a jalones. Una está viva: despierta y hay que vencerla.", 0) + 3
	for _, id in Config.OrdenEscondidas do
		local info, f = Config.Escondidas[id], Habilidades.Familias[id]
		local tengo = reliquias[id] ~= nil
		local r = Botin.Rarezas[info.rareza]
		local c = caja(134, y)
		borde(c, if tengo then f.color else r.color, if tengo then 3 else 1)
		icono(c, id, f.icono, 8, 6, 78, if tengo then nil else "❔")
		gema(c, info.rareza, 4, 86, 24)
		texto(c, r.nombre, UDim2.fromOffset(62, 18), UDim2.fromOffset(28, 89), true).TextColor3 = r.color
		texto(c, if tengo then `{f.nombre} · ya es tuya` else "Arma escondida", UDim2.fromOffset(330, 25), UDim2.fromOffset(94, 8), true).TextColor3 = if tengo then f.color else ORO
		local pista = texto(c, `«{info.pista}»`, UDim2.fromOffset(320, 84), UDim2.fromOffset(94, 38), true)
		pista.TextWrapped = true
		pista.TextYAlignment = Enum.TextYAlignment.Top
		pista.TextColor3 = CLARO
		Piezas.tope(pista, 19)
		for i, q in info.requisitos do
			local ya, tiene = Config.cumple(yo, q)
			texto(c, `{if ya then "✅" else "❌"} {q.texto}{if ya or q.valor == 1 then "" else ` ({tiene})`}`, UDim2.fromOffset(226, 22), UDim2.fromOffset(430, 6 + i * 27), true)
		end
		texto(c, "Pide:", UDim2.fromOffset(200, 18), UDim2.fromOffset(430, 9), true).TextColor3 = ORO
		y += 142
	end
	return y
end

local precios: { [string]: string } = {}
function PINTORES.Exclusivos(): number
	local y = linea("Se compran una sola vez con Robux y son para siempre. No son más fuertes: tienen la misma rareza que tu mejor arma (o poder) ganada jugando, empiezan en nivel 1 y sólo suben si los usas, como los demás.", 0) + 5
	for _, familia in Config.OrdenPases do
		local f, id = Habilidades.Familias[familia], Config.Pases[familia].id
		local suyo = yo:GetAttribute("Pase" .. familia) == true
		local c = caja(202, y)
		borde(c, f.color, 2)
		icono(c, familia, f.icono, 6, 8, 90)
		texto(c, `{f.nombre} · {if f.tipo == "arma" then "arma" else "poder"} exclusiv{if f.tipo == "arma" then "a" else "o"}`, UDim2.fromOffset(390, 28), UDim2.fromOffset(102, 8), true).TextColor3 = f.color
		for i, h in f.habilidades do
			icono(c, if i == 1 then familia else familia .. i, h.icono, 102, 37 + i * 26, 27)
			texto(c, `{h.nombre}: {h.texto}`, UDim2.fromOffset(518, 21), UDim2.fromOffset(134, 40 + i * 26), true).TextColor3 = CLARO
		end
		texto(c, if f.tipo == "arma" then "Equilibrada: sin ventajas ni debilidades" else "Equilibrado: sin ventajas ni debilidades. Se une a ti en el Altar: la primera vez es gratis", UDim2.fromOffset(580, 19), UDim2.fromOffset(104, 173), true)
		if id ~= 0 and not precios[familia] then
			precios[familia] = "…"
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.GamePass)
				end)
				precios[familia] = if ok and type(info) == "table" and info.PriceInRobux then `R$ {info.PriceInRobux}` else "Ver precio"
				if pestana == "Exclusivos" then
					repintar()
				end
			end)
		end
		local b = boton(c, if suyo then "✅ Ya es tuyo" elseif id ~= 0 then precios[familia] or "…" elseif RunService:IsStudio() then "Probar (Studio)" else "Próximamente", UDim2.fromOffset(150, 48), UDim2.new(1, -160, 0, 10), if suyo then VERDE elseif id == 0 and not RunService:IsStudio() then GRIS else Color3.fromRGB(60, 130, 200))
		relleno(b, 0.2)
		if not suyo then
			alPulsar(b, function()
				Remotos.ComprarPase:FireServer(familia)
			end)
		end
		y += 210
	end
	return y
end

function PINTORES.Tienda(): number
	linea(`🪙 {num("Monedas")} monedas · sólo funciona dentro del refugio`, 4, ORO)
	local cosas: { { id: string, dibujo: string, emoji: string, nombre: string, texto: string, precio: number } } = {}
	for _, id in Config.OrdenObjetos do
		local o = Config.Objetos[id]
		table.insert(cosas, { id = id, dibujo = id, emoji = o.icono, nombre = o.nombre, texto = o.texto, precio = o.precio })
	end
	table.insert(cosas, { id = "CofreComun", dibujo = "Cofre", emoji = "📦", nombre = "Cofre común", texto = "Una reliquia al azar (mira la pestaña Botín)", precio = Config.Tienda.CofreComun })
	table.insert(cosas, { id = "ReiniciarPuntos", dibujo = "Nivel", emoji = "🔄", nombre = "Reiniciar atributos", texto = "Te devuelve todos los puntos para repartirlos otra vez", precio = Config.Tienda.ReiniciarPuntos })
	for i, x in cosas do
		local f = caja(58, 34 + (i - 1) * 65)
		icono(f, x.dibujo, x.emoji, 6, 4, 50)
		texto(f, x.nombre, UDim2.fromOffset(400, 28), UDim2.fromOffset(64, 4), true)
		texto(f, x.texto, UDim2.fromOffset(450, 18), UDim2.fromOffset(65, 35), true).TextColor3 = CLARO
		local b = boton(f, "", UDim2.fromOffset(120, 42), UDim2.new(1, -132, 0, 8), if num("Monedas") >= x.precio then VERDE else GRIS)
		precio(b, 0, 7, 120, 28, x.precio)
		alPulsar(b, function()
			Remotos.Comprar:FireServer(x.id)
		end)
	end
	return 40 + #cosas * 65
end

-- Todo lo que puede soltar un jefe, con los % que te tocan peleando solo (entre varios, la suerte cambia con tu daño).
local function cajaJefe(tipo: string, y: number, suerte: number): number
	local info = Config.Enemigos[tipo]
	local jefe = info.jefe
	if not jefe then
		return y
	end
	local f, runa = Habilidades.Familias[jefe.poder], Runas.Todas[tipo]
	local reales, falta = realesDe(tipo, suerte)
	local nivel = num("Runa_" .. tipo)
	local c = caja(190, y)
	borde(c, f.color, 2)
	icono(c, tipo, jefe.icono, 4, 0, 50)
	texto(c, `{info.nombre} · nivel {jefe.nivel}`, UDim2.fromOffset(W - 80, 26), UDim2.fromOffset(60, 10), true).TextColor3 = f.color
	-- Una casilla por cada cosa que puede soltar: qué es y con qué % te toca.
	local va = 8
	local function casilla(dibujo: string, emoji: string, nombre: string, cuanto: string)
		local q = marco(c, UDim2.fromOffset(126, 54), UDim2.fromOffset(va, 52), FONDO, 0.35)
		redondo(q, 8)
		icono(q, dibujo, emoji, 2, 5, 44)
		texto(q, nombre, UDim2.fromOffset(76, 18), UDim2.fromOffset(47, 5), true).TextColor3 = CLARO
		texto(q, cuanto, UDim2.fromOffset(76, 23), UDim2.fromOffset(47, 25), true)
		va += 131
	end
	if runa then
		casilla(Iconos.runa(tipo), runa.icono, runa.nombre, if nivel < Runas.Maximo then pct(reales.runa) else "ya en V")
	end
	casilla(jefe.poder, f.icono, if f.tipo == "arma" then "Ella misma" else f.corto, if porGanar(tipo) then "¡segura!" else pct(reales.poder))
	casilla("Cofre", "📦", "Reliquia", pct(reales.reliquia))
	casilla("Cabeza", "🧥", "Equipo", if falta then pct(reales.equipo) else "completo")
	casilla("PocionVida", "🧪", "Objeto", pct(reales.objeto))
	local que = if f.tipo == "arma" then "Ella y la reliquia salen de esta rareza" else "Su poder y la reliquia salen de esta rareza"
	texto(c, que .. (if porGanar(tipo) then " (la primera vez que la vences, ella es segura):" else ":"), UDim2.fromOffset(W - 20, 18), UDim2.fromOffset(10, 112), true).TextColor3 = CLARO
	for i, p in Botin.conSuerte(jefe.tabla, suerte) do
		gema(c, i, 8 + (i - 1) * 81, 133, 24)
		texto(c, if p > 0 then pct(p) else "–", UDim2.fromOffset(50, 19), UDim2.fromOffset(34 + (i - 1) * 81, 135), true).TextColor3 = Botin.Rarezas[i].color
	end
	icono(c, "Esencia", "💠", 8, 159, 26)
	texto(c, `{jefe.esencias} esencias seguras (+{Config.Jefe.EsenciasDelMejor} si eres el mejor de la ronda), monedas y experiencia`, UDim2.fromOffset(W - 50, 19), UDim2.fromOffset(38, 162), true).TextColor3 = CLARO
	return y + 198
end

function PINTORES.Probabilidades(): number
	local suerte = 1 + num("SuerteRunas")
	local columnas = { { "Comun", "Cofre común" }, { "Raro", "Cofre raro" }, { "Infernal", "Cofre infernal" } }
	for c, col in columnas do
		local t = texto(contenido, col[2], UDim2.fromOffset(170, 24), UDim2.fromOffset(142 + (c - 1) * 174, 0))
		t.TextColor3 = ORO
		Piezas.tope(t, 15)
	end
	local filas: { Frame } = {}
	for i, r in Botin.Rarezas do
		filas[i] = caja(26, 26 + (i - 1) * 29)
		gema(filas[i], i, 5, 0, 26)
		texto(filas[i], r.nombre, UDim2.fromOffset(104, 20), UDim2.fromOffset(35, 3), true).TextColor3 = r.color
	end
	for c, col in columnas do
		for i, p in Botin.conSuerte(col[1], suerte) do
			texto(filas[i], if p > 0 then pct(p) else "–", UDim2.fromOffset(170, 20), UDim2.fromOffset(142 + (c - 1) * 174, 3))
		end
	end
	local y = 264
	if suerte > 1 then
		y = linea(`🔷 Todos estos % ya cuentan la suerte de tus runas (×{math.floor(suerte * 100 + 0.5) / 100}).`, y, ORO)
	end
	local salen: { string } = {}
	for _, familia in Habilidades.Orden do
		if not Habilidades.Familias[familia].origen then
			table.insert(salen, Habilidades.Familias[familia].corto)
		end
	end
	y = linea(`Primero sale la rareza y luego cuál reliquia es: {table.concat(salen, ", ")}. Las {#salen} salen igual de seguido: {math.floor(1000 / #salen + 0.5) / 10}% cada una.`, y, ORO) + 4
	for _, tipo in Config.OrdenJefes do
		y = cajaJefe(tipo, y, suerte)
	end
	local g = Config.Jefe.Grupo
	for _, t in {
		`🏆 Entre varios, cada quien sortea lo suyo y pesa su daño: el mejor de la ronda tiene suerte ×{g.Mejor}; los demás, de ×{g.Piso} a ×{g.Techo}; solo, ×1. Hay que quitarle al menos {Config.Jefe.DanoMinimoParaPremio * 100}% de su vida.`,
		`De runa, poder, equipo y reliquia salen a lo más {Config.Jefe.TopePremios} por victoria. Si no sale ninguno, te toca un objeto seguro (si ya no te caben, su precio en monedas).`,
		`Si le sacas más de {Config.Jefe.NivelDeMas} niveles a un jefe, tu suerte no pasa de ×1 y no cuentas como el mejor de la ronda.`,
		`Cada vez que un jefe no suelta su poder, esa probabilidad sube {Config.Jefe.SuertePorIntento}%. La de su runa sube lo que dice su tarjeta en Equipo.`,
		"Si te sale una reliquia que ya tienes en mejor rareza, la tuya sube de rareza y conserva su nivel y los ataques que ya abrió. Si es igual o peor, se vende sola.",
		`Cofre raro: {Config.EsenciaCofre.Raro * 100}% de una esencia. Cofre infernal: siempre una. Los cofres del mapa también dan un objeto.`,
		`Los enemigos sueltan un objeto {Config.CaeObjeto * 100}% de las veces.`,
		"Los cofres se ganan jugando: nunca se venden por Robux.",
	} do
		y = linea(t, y)
	end
	return y + 4
end

function PINTORES.Guia(): number
	local y = linea("Cómo se pelea:", 0, ORO)
	y = linea("👊 Toca la pantalla (clic en PC, R2 con mando) para dar tu golpe básico; déjala presionada para seguir golpeando. Los 3 botones son las habilidades de lo que llevas en la mano, arma o poder: tócalo en la barra de abajo para sacarlo (F en PC, L1/R1 con mando).", y)
	y = linea("✨ Con el poder en la mano, de lejos lanzas tu poder y de cerca pegas con su propia arma.", y)
	y = linea("👁️ Fija la mirada (Ctrl en PC, cruceta derecha con mando): tu personaje ve siempre hacia donde apunta la cámara, aunque camines de lado, y ahí salen tus ataques.", y) + 4
	y = linea(`🔷 Runas: cada jefe suelta la suya, y sólo él. Póntelas en Equipo: 1 lugar al empezar, otro en nivel {Config.RanurasRuna[2]} y otro en nivel {Config.RanurasRuna[3]}. En la zona roja su fuerza cuenta la mitad y nunca se pierden al morir.`, y, ORO)
	y = linea(`🏆 Contra un jefe entre varios, cada quien recibe lo suyo. Quien más daño hace es el mejor de la ronda: suerte ×{Config.Jefe.Grupo.Mejor} y una esencia más.`, y) + 4
	y = linea("Entre más rara es un arma o un poder, más fuerte pega… y más niveles pide para abrir y despertar sus ataques:", y, ORO)
	local anchos = { 126, 74, 84, 84, 84, 100, 100 }
	local function fila(f: GuiObject, dy: number, celdas: { string }, color: Color3?)
		local x = 8
		for i, celda in celdas do
			local mueve = if color and i == 1 then 27 else 0 -- deja lugar para la gema
			local t = texto(f, celda, UDim2.fromOffset(anchos[i] - 4 - mueve, 20), UDim2.fromOffset(x + mueve, dy), i == 1)
			t.TextColor3 = if color and i == 1 then color elseif color then BLANCO else ORO
			Piezas.tope(t, 16)
			x += anchos[i]
		end
	end
	fila(contenido, y, { "Rareza", "Daño", "Ataque 2", "Ataque 3", "Ataque 4", "Rework I", "Rework II" })
	for r, info in Botin.Rarezas do
		local n = Config.Reliquia.Niveles[r]
		local f = caja(26, y + 22 + (r - 1) * 29)
		gema(f, r, 5, 0, 26)
		fila(f, 3, {
			info.nombre, `+{math.floor((info.dano - 1) * 100 + 0.5)}%`, `Nv {n[1][2]}`, `Nv {n[1][3]}`, `Nv {n[1][4]}`, `Nv {n[2][1]} a {n[2][4]}`, `Nv {n[3][1]} a {n[3][4]}`,
		}, info.color)
	end
	y += 28 + #Botin.Rarezas * 29
	y = linea("Armas y poderes sólo suben de nivel si los usas (+1% de daño por nivel). El primer ataque siempre está abierto y lo que ya abriste no se cierra. Desde Legendario recargan más rápido, Secreto y Divino te curan al golpear e Infernal quema. En la zona roja, rareza, nivel y atributos suman la mitad: manda la habilidad.", y) + 4
	y = linea("Todo lo que existe:", y, ORO)
	for _, familia in Habilidades.Orden do
		local f = Habilidades.Familias[familia]
		local cerca = f.cerca
		local alto = if cerca then 160 else 136
		local c = caja(alto, y)
		local donde = if f.origen == "escondida" then "Arma escondida" else deDonde(familia)
		icono(c, familia, f.icono, 6, 0, 36)
		texto(c, `{f.nombre}   {Habilidades.relacion(familia)}   · {donde}`, UDim2.fromOffset(W - 60, 24), UDim2.fromOffset(46, 6), true).TextColor3 = f.color
		for i, h in f.habilidades do
			local recarga = if i == 1 then "básico" else `{h.espera} s`
			local r = reliquias[familia]
			local marca = if not r then "" elseif i <= num("Abre" .. familia) then "✅ " else `🔒 Nv {Config.nivelQuePide(r, i, 0)} · `
			icono(c, if i == 1 then familia else familia .. i, h.icono, 16, 8 + i * 24, 25)
			texto(c, `{marca}{h.nombre} ({recarga}): {h.texto}`, UDim2.fromOffset(W - 62, 21), UDim2.fromOffset(46, 10 + i * 24), true)
		end
		if cerca and f.conjuro then
			texto(c, `De cerca · {f.conjuro}: {string.lower(cerca.texto)}`, UDim2.fromOffset(W - 30, 21), UDim2.fromOffset(16, 130), true).TextColor3 = CLARO
		end
		y += alto + 10
	end
	return y
end

function PINTORES.Ajustes(): number
	local y = 0
	for i, a in {
		{ "musica", "AjusteMusica", "🎵 Música" }, { "destellos", "AjusteDestellos", "⚡ Destellos fuertes" }, { "oirMemes", "AjusteOirMemes", "😂 Oír sonidos de victoria" },
	} do
		local si = yo:GetAttribute(a[2]) ~= false
		local b = boton(contenido, `{a[3]}: {if si then "sí" else "no"}`, UDim2.fromOffset(214, 48), UDim2.fromOffset((i - 1) * 224, y), if si then VERDE else GRIS)
		relleno(b, 0.2)
		alPulsar(b, function()
			Remotos.Ajustar:FireServer(a[1], not si)
		end)
	end
	y = linea("Si te molestan las luces rápidas, apaga los destellos fuertes.", 54) + 4
	y = linea("🏆 Sonido que se oye cuando vences a otro jugador (toca uno para escucharlo y elegirlo):", y, ORO) + 2
	local elegido = txt("AjusteMeme")
	local lista = { { id = "sorpresa", nombre = "🎲 Sorpresa" } }
	for _, m in Config.Memes do
		table.insert(lista, { id = m.id, nombre = m.nombre })
	end
	for i, m in lista do
		local b = boton(contenido, m.nombre, UDim2.fromOffset(214, 42), UDim2.fromOffset(((i - 1) % 3) * 224, y + math.floor((i - 1) / 3) * 50), if m.id == elegido then VERDE else PANEL)
		relleno(b, 0.2)
		b.Activated:Connect(function()
			Efectos.meme(m.id)
			Remotos.Ajustar:FireServer("meme", m.id)
		end)
	end
	return y + math.ceil(#lista / 3) * 50
end

-- Sólo dentro de Roblox Studio: ver cualquier cosa sin jugar horas. El servidor ignora todo esto en el juego publicado.
local prueba = { familia = "Fuego", rareza = 8, nivel = 50, rework = 2 }
function PINTORES.Pruebas(): number
	local function pedir(accion: string, ...: any)
		if Remotos.Probar then
			Remotos.Probar:FireServer(accion, ...)
		end
	end
	-- Un botón en una cuadrícula de `columnas`; devuelve el botón ya con su margen.
	local function celda(t: string, i: number, columnas: number, y: number, alto: number, color: Color3, f: () -> ()): TextButton
		local paso = (W + 6) / columnas
		local b = boton(contenido, t, UDim2.fromOffset(paso - 6, alto), UDim2.fromOffset(((i - 1) % columnas) * paso, y + math.floor((i - 1) / columnas) * (alto + 5)), color)
		relleno(b, 0.2)
		alPulsar(b, f)
		return b
	end
	local function elegir(campo: string, valor: any): () -> ()
		return function()
			(prueba :: any)[campo] = valor
			pintar()
		end
	end
	local f = Habilidades.Familias[prueba.familia]
	local y = linea("Sólo existe dentro de Roblox Studio, para que tú pruebes. Tus jugadores nunca verán esta pestaña.", 0)
	y = linea("1. Elige una reliquia, su rareza, su nivel y su rework:", y, ORO)
	for i, familia in Habilidades.Orden do
		local x = Habilidades.Familias[familia]
		celda(`{x.icono} {x.corto}`, i, 7, y, 34, if familia == prueba.familia then VERDE else PANEL, elegir("familia", familia))
	end
	for i, r in Botin.Rarezas do
		celda(`{r.icono} {r.nombre}`, i, 8, y + 82, 32, if i == prueba.rareza then VERDE else PANEL, elegir("rareza", i)).TextColor3 = if i == prueba.rareza then BLANCO else r.color
	end
	for i, nivel in { 1, 10, 20, 30, 50 } do
		celda(`Nivel {nivel}`, i, 8, y + 120, 32, if nivel == prueba.nivel then VERDE else PANEL, elegir("nivel", nivel))
	end
	for i, t in { "Sin rework", "Rework I", "Rework II" } do
		celda(t, i + 5, 8, y + 120, 32, if i - 1 == prueba.rework then VERDE else PANEL, elegir("rework", i - 1))
	end
	local despiertos = { 0, 0 }
	for i = 1, 4 do
		for r = 1, prueba.rework do
			despiertos[r] += if prueba.nivel >= Config.nivelQuePide(prueba.rareza, i, r) then 1 else 0
		end
	end
	y = linea(`Con ese nivel abre {Config.ataquesAbiertos(prueba.rareza, prueba.nivel)} de 4 ataques; Rework I en {despiertos[1]} y Rework II en {despiertos[2]}.`, y + 158)
	celda(`🎁 Dame {f.icono} {f.corto} así`, 1, 2, y, 42, Color3.fromRGB(180, 95, 35), function()
		pedir("reliquia", prueba.familia, prueba.rareza, prueba.nivel, prueba.rework)
		Menu.cerrar()
	end)
	celda(`💀 Ver cómo mueres con {f.corto}`, 2, 2, y, 42, Color3.fromRGB(120, 45, 60), function()
		pedir("muerte", prueba.familia)
		Menu.cerrar()
	end)
	y = linea("2. Viaja al instante:", y + 52, ORO)
	local lugares = {
		{ "Refugio", "🏛️ Refugio" }, { "Altar", "🔮 Altar" }, { "Ruinas", "🌿 Ruinas" }, { "Roja", "☠️ Zona roja" }, { "JefePiedra", "🗿 Guardián" },
		{ "JefeAlba", "⚔️ Alba viva" }, { "JefeFaraon", "💀 Faraón" }, { "JefeAutomata", "⚙️ Autómata" }, { "JefeGuerra", "👹 Guerra" }, { "JefeFenix", "🔥 Fénix" }, { "JefeLeviatan", "🌊 Leviatán" },
		{ "Alba", "🌅 Hoja del Alba" }, { "Arco", "🏹 Arco de Ra" }, { "Guadana", "🌘 Guadaña" }, { "Elevador", "⛓️ Elevador" }, { "Pluma", "🪶 Pluma Eterna" }, { "Marea", "⚓ Barco encallado" },
	}
	for i, l in lugares do
		celda(l[2], i, 5, y, 36, PANEL, function()
			pedir("ir", l[1])
			Menu.cerrar()
		end)
	end
	y = linea("3. Más ayudas:", y + math.ceil(#lugares / 5) * 41 + 8, ORO)
	local inmortal = yo:GetAttribute("Inmortal") == true
	for i, a in {
		{ "nivel", "⭐ Nivel 50 y todos los puntos" }, { "monedas", "🪙 +5000 y 💠 +20 esencias" }, { "objetos", "🧪 5 objetos de cada uno" },
		{ "equipo", "🧥 Todo el equipo de jefes" }, { "escondidas", "🗝️ Preparar armas escondidas" }, { "altar", "🔮 Altar sin espera" },
		{ "cofres", "📦 Rellenar los cofres" }, { "jefes", "👹 Que vuelvan los jefes" }, { "mitad", "💔 Jefe a media vida" }, { "victoria", "🏆 Ver una victoria PvP" },
		{ "inmortal", if inmortal then "❤️ No puedo morir: sí" else "❤️ No puedo morir: no" }, { "cero", "🔄 Empezar de cero" },
	} do
		celda(a[2], i, 3, y, 38, if a[1] == "inmortal" and inmortal then VERDE elseif a[1] == "cero" then Piezas.ROJO else PANEL, function()
			pedir(a[1])
			if a[1] == "victoria" or a[1] == "cero" or a[1] == "mitad" then
				Menu.cerrar()
			end
		end)
	end
	y = linea("4. Runas de jefe (cada toque sube un nivel):", y + 4 * 43, ORO)
	local n = 0
	for _, jefe in Config.OrdenJefes do
		local runa = Runas.Todas[jefe]
		if runa then
			n += 1
			celda(`{runa.icono} {runa.nombre} {Runas.romano(num("Runa_" .. jefe))}`, n, 3, y, 38, PANEL, function()
				pedir("runa", jefe)
			end)
		end
	end
	celda("🧹 Quitar mis runas", n + 1, 3, y, 38, Piezas.ROJO, function()
		pedir("sinRunas")
	end)
	return y + math.ceil((n + 1) / 3) * 43
end

local PESTANAS = { -- cuál, cómo se llama, su dibujo y su emoji
	{ "Reliquias", "Reliquias", "Fuerza", "🗡️" }, { "Mejoras", "Mejoras", "Mejoras", "🔨" }, { "Poderes", "Poderes", "Altar", "🔮" }, { "Equipo", "Equipo", "Cabeza", "🧥" },
	{ "Secretos", "Secretos", "Secretos", "🗝️" }, { "Exclusivos", "Exclusivos", "Exclusivo", "💎" }, { "Tienda", "Tienda", "Tienda", "🛒" }, { "Probabilidades", "Botín", "Cofre", "🎲" },
	{ "Guia", "Guía", "Guia", "📖" }, { "Ajustes", "Ajustes", "Ajustes", "⚙️" },
}
if Remotos.Probar then
	table.insert(PESTANAS, { "Pruebas", "Pruebas", "PocionEnergia", "🧪" })
end
local pestanas: { [string]: TextButton } = {}
local rotulos: { [string]: { dibujo: GuiObject, letras: TextLabel } } = {}
local columna = marco(menu, UDim2.new(), UDim2.fromOffset(12, 14))
for _, p in PESTANAS do
	local b = boton(columna, "", UDim2.new(), UDim2.new(), PANEL)
	local letras = texto(b, p[2], UDim2.new(), UDim2.new())
	letras.TextScaled = false
	pestanas[p[1]] = b
	rotulos[p[1]] = { dibujo = Piezas.dibujo(b, p[3], p[4], UDim2.new(), UDim2.new()), letras = letras }
	alPulsar(b, function()
		ir(p[1])
	end)
end
-- En pantallas chicas el menú crece hasta casi llenarlas y se hace más bajito (lo demás se desliza): así la letra queda más grande.
-- Las pestañas van en una columna; si quedarían demasiado bajitas para el dedo, en dos (y el menú, un poco más ancho).
local general = Interfaz.escala
local function ajustar()
	local v = Interfaz.gui.AbsoluteSize -- lo que queda libre: sin la barra de Roblox ni la muesca del celular
	if v.Y <= 0 then
		return
	end
	local function medir(ancho: number): (number, number) -- escala y alto del menú si mide eso de ancho
		local s = math.min((v.X - 70) / ancho, (v.Y - 26) / ALTO_MINIMO, 1.35)
		return s, math.min(ALTO, (v.Y - 26) / s)
	end
	local n, extra = 1, 0 :: number
	local s, alto = medir(ANCHO)
	if UserInputService.TouchEnabled and (alto - 25) / #PESTANAS * s < 38 then
		s, alto = medir(ANCHO + 60)
		n = 2
		extra = math.clamp((v.X - 70) / s - ANCHO, 60, 110)
	end
	menu.Size = UDim2.fromOffset(ANCHO + extra, alto)
	propia.Scale = s / general.Scale
	columna.Size = UDim2.new(0, 148 + extra, 1, -25)
	contenido.Position = UDim2.fromOffset(172 + extra, 14)
	local filas = math.ceil(#PESTANAS / n)
	-- La letra va a la medida: con TextScaled, Roblox parte las palabras largas («Exclusivo-s») para usar una más grande.
	-- La más larga, «Exclusivos», mide 4.3 veces el tamaño de la letra. En una columna el dibujo va a la izquierda; en dos, arriba.
	local mide, grueso = (148 + extra) / n - 3, (alto - 25) / filas - 5.5
	local lado = if n == 2 then grueso * 0.6 else math.min(grueso * 0.9, 38)
	local letra = if n == 2 then math.min((mide - 10) / 4.3, grueso * 0.32) else math.min((mide - lado - 18) / 4.3, grueso * 0.6)
	for i, p in PESTANAS do
		local b, r = pestanas[p[1]], rotulos[p[1]]
		b.Size = UDim2.new(1 / n, if n == 2 then -3 else 0, 1 / filas, -5.5)
		b.Position = UDim2.new((i - 1) % n / n, (i - 1) % n * 3, math.floor((i - 1) / n) / filas, 0)
		r.letras.TextSize = letra
		r.letras.TextXAlignment = if n == 2 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		if n == 2 then
			r.dibujo.Size, r.dibujo.Position = UDim2.new(1, 0, 0, lado), UDim2.fromOffset(0, grueso * 0.04)
			r.letras.Size, r.letras.Position = UDim2.new(1, 0, 0, grueso * 0.34), UDim2.fromOffset(0, grueso * 0.63)
		else
			r.dibujo.Size, r.dibujo.Position = UDim2.fromOffset(lado, lado), UDim2.new(0, 6, 0.5, -lado / 2)
			r.letras.Size, r.letras.Position = UDim2.new(1, -lado - 14, 1, 0), UDim2.fromOffset(lado + 12, 0)
		end
	end
end
ajustar()
Interfaz.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
general:GetPropertyChangedSignal("Scale"):Connect(ajustar)

-- Botones de la pestaña abierta, en el orden en que se pintan.
local function botones(): { Instance }
	local lista: { Instance } = {}
	for _, d in contenido:GetDescendants() do
		if d:IsA("GuiButton") then
			table.insert(lista, d)
		end
	end
	return lista
end
function pintar()
	if not menu.Visible then
		return
	end
	-- Con mando, el botón elegido se borra al repintar: después se elige el que quede en su lugar.
	local elegido = GuiService.SelectedObject
	local lugar = if elegido then table.find(botones(), elegido) else nil
	contenido:ClearAllChildren()
	for nombre, b in pestanas do
		b.BackgroundColor3 = if nombre == pestana then Color3.fromRGB(150, 100, 50) else PANEL
	end
	contenido.CanvasSize = UDim2.fromOffset(0, PINTORES[pestana]())
	if lugar then
		local nuevos = botones()
		GuiService.SelectedObject = (nuevos[math.min(lugar, #nuevos)] or pestanas[pestana]) :: GuiObject
	end
end

function Menu.abierto(): boolean
	return menu.Visible
end
function Menu.cerrar()
	menu.Visible = false
	cerrar.Modal = false -- apagado a mano: escondido, Roblox a veces lo sigue contando y la cámara deja de girar
	Interfaz.despejar("menu", false)
	Interfaz.acciones.Visible = true
	GuiService.SelectedObject = nil
end
local function mostrar()
	menu.Visible = true
	cerrar.Modal = true -- en primera persona suelta el ratón
	Interfaz.despejar("menu", true)
	Interfaz.acciones.Visible = false -- en celular el menú tapa los ataques
	pintar()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = pestanas[pestana]
	end
end
function Menu.abrir(a: string?)
	olvidarFicha()
	if a then
		pestana = a
		contenido.CanvasPosition = Vector2.zero
	elseif num("Puntos") > 0 then
		pestana = "Mejoras"
	end
	mostrar()
end
-- Terminó la escena de la forja: si no te has ido, la ficha enseña cuánto subió el ataque.
function Menu.gano()
	local personaje = yo.Character
	if ficha and ficha.desde and pestana == "Mejoras" and not menu.Visible and personaje and Config.dentro(Config.Pueblo, personaje:GetPivot().Position) then
		contenido.CanvasPosition = Vector2.zero
		mostrar()
	end
end
function Menu.alternar()
	if menu.Visible then
		Menu.cerrar()
	else
		Menu.abrir()
	end
end
cerrar.Activated:Connect(Menu.cerrar)

function Menu.inventario(nuevas: { [string]: number }, piezas: { string })
	reliquias = nuevas
	table.clear(equipo)
	for _, id in piezas do
		equipo[id] = true
	end
	repintar()
end

-- Vuelve a pintar cuando cambia algo que se ve en el menú (varios cambios juntos = un solo repintado).
-- Mientras hay un dedo o el ratón apretando se espera: repintar borra el botón y ese toque se perdería.
local apretado = 0 -- desde cuándo (0 = nada)
local function esToque(x: InputObject): boolean
	return x.UserInputType == Enum.UserInputType.MouseButton1 or x.UserInputType == Enum.UserInputType.Touch
end
UserInputService.InputBegan:Connect(function(x)
	apretado = if esToque(x) then os.clock() else apretado
end)
UserInputService.InputEnded:Connect(function(x)
	apretado = if esToque(x) then 0 else apretado
end)
local pendiente = false
function repintar()
	if not menu.Visible or pendiente then
		return
	end
	pendiente = true
	task.spawn(function()
		repeat
			task.wait()
		until apretado == 0 or os.clock() - apretado > 0.6
		pendiente = false
		pintar()
	end)
end
local MIRA: { [string]: boolean } = { Arma = true, Poder = true, Puntos = true, Monedas = true, Esencias = true, CambioPoder = true, Nivel = true, SuerteRunas = true }
yo.AttributeChanged:Connect(function(nombre)
	local si = MIRA[nombre] or false
	for _, inicio in { "Atr", "Rework", "Puesto_", "Pase", "Ajuste", "Vencido", "Inmortal", "Runa_", "Ranura", "Faltas", "Intentos" } do
		si = si or string.sub(nombre, 1, #inicio) == inicio
	end
	if si then
		repintar()
	end
end)

return Menu
