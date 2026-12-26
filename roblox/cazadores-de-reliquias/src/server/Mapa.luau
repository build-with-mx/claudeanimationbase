--!strict
-- Construye el mundo con código. Norte (-Z): ruinas y templo hundido del Guardián. Oeste (-X): tumba del Faraón.
-- Este (+X): fortaleza del Señor de la Guerra. Sur (+Z): zona roja. Cada jefe tiene su escenario en su propio archivo.
local Lighting = game:GetService("Lighting")
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Materiales = require(Compartido:WaitForChild("Materiales"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Obra = require(script.Parent.Obra)
local Campamentos = require(script.Parent.Campamentos)
local EscenarioAlba = require(script.Parent.EscenarioAlba)
local EscenarioFundicion = require(script.Parent.EscenarioFundicion)
local EscenarioNido = require(script.Parent.EscenarioNido)
local EscenarioAbismo = require(script.Parent.EscenarioAbismo)
local EscenarioCima = require(script.Parent.EscenarioCima)
local EscenarioAtrio = require(script.Parent.EscenarioAtrio)
local EscenarioSelva = require(script.Parent.EscenarioSelva)
local EscenarioTemplo = require(script.Parent.EscenarioTemplo)
local EscenarioTumba = require(script.Parent.EscenarioTumba)
local EscenarioGuerra = require(script.Parent.EscenarioGuerra)

export type Cofre = { id: string, tipo: string, parte: BasePart }
export type Puerta = { entra: BasePart, vuelta: CFrame, sale: BasePart, llegada: CFrame }
export type Datos = {
	carpeta: Folder, lomas: Folder, -- las paredes, y el piso de la selva
	cofres: { Cofre }, enemigos: { { tipo: string, pos: Vector3 } },
	altar: Vector3, escondidas: { [string]: BasePart },
	guaridas: { [string]: EscenarioAlba.Guarida }, -- de cada arma escondida que hay que vencer: dónde se pelea
	puertas: { [string]: Puerta }, -- por dónde se va y se regresa de los lugares apartados, por el clima de su zona
}

local Mapa = {}
local carpeta: Folder
local azar = Random.new(4207)

local pieza, adorno, cilindro, luz, emblema, aroSuelo = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.luz, Obra.emblema, Obra.aroSuelo
local PIEDRA, PIEDRA_OSCURA, ARENISCA = Obra.Color.Piedra, Obra.Color.PiedraOscura, Obra.Color.Arenisca
local MUSGO, ORO, QUEMADA = Obra.Color.Musgo, Obra.Color.Oro, Obra.Color.Quemada

local function columna(x: number, z: number, alto: number, color: Color3, entera: boolean)
	-- trozo caído al lado
	local giro = if entera then 0 else azar:NextNumber() * math.pi
	Obra.traje("Columna", CFrame.new(x, 0, z), Vector3.new(alto, if entera then 1 else 0, giro), nil, function()
		pieza("Base", Vector3.new(8, 2, 8), CFrame.new(x, 1, z), color, Enum.Material.Slate)
		cilindro("Columna", 5, alto, CFrame.new(x, 2 + alto / 2, z), color, Enum.Material.Limestone)
		if entera then
			pieza("Capitel", Vector3.new(8, 2, 8), CFrame.new(x, 3 + alto, z), color, Enum.Material.Slate)
		else
			cilindro("Trozo", 5, 7, CFrame.new(x + 7, 2.4, z + 3) * CFrame.Angles(0, giro, 0) * CFrame.Angles(math.rad(90), 0, 0), color, Enum.Material.Limestone)
		end
	end)
end

local function antorcha(x: number, z: number, color: Color3)
	Obra.traje("Antorcha", CFrame.new(x, 0, z), Vector3.one, nil, function()
		cilindro("Antorcha", 1.6, 8, CFrame.new(x, 4, z), PIEDRA_OSCURA, Enum.Material.Slate)
	end)
	local llama = adorno(pieza("Llama", Vector3.new(2, 2, 2), CFrame.new(x, 9, z), color, Enum.Material.Neon))
	llama.Shape = Enum.PartType.Ball
	luz(llama, color, 28, 1.6)
	Obra.fuego(llama, color, 5)
end

-- `base` mira hacia el lugar al que se entra.
local function arco(nombre: string, base: CFrame, ancho: number, color: Color3)
	Obra.traje("Arco", base, Vector3.new(ancho / 22, 1.2, 1.25), nil, function()
		for _, lado in { -1, 1 } do
			pieza("Pilar", Vector3.new(9, 30, 9), base * CFrame.new(lado * (ancho / 2 + 4.5), 15, 0), color, Enum.Material.Limestone)
		end
		pieza("Dintel", Vector3.new(ancho + 24, 6, 11), base * CFrame.new(0, 33, 0), color, Enum.Material.Slate)
	end)
	local marca = adorno(pieza(nombre, Vector3.new(ancho, 1, 4), base * CFrame.new(0, 1, 0), color, Enum.Material.Slate))
	marca.Transparency = 1
end

local function suelo(z: Config.Zona, color: Color3, material: Enum.Material, y: number)
	pieza("Suelo", Vector3.new(z.x1 - z.x0, 4, z.z1 - z.z0), CFrame.new((z.x0 + z.x1) / 2, y - 2, (z.z0 + z.z1) / 2), color, material)
end

-- Muro roto: tramos de tres bloques, unos parejos y otros en escalera. Ninguno sirve para pegarle a todos desde arriba.
local ESCALERA = { 9, 6.5, 4 }
local function muro(x: number, z: number, largo: number, giro: number, color: Color3)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	local n = math.floor(largo / 6)
	local suerte = {}
	for i = 1, n do
		suerte[i] = azar:NextNumber()
	end
	local function bloque(i: number, alto: number)
		pieza("Muro", Vector3.new(6, alto, 4), base * CFrame.new((i - n / 2) * 6 - 3, alto / 2, 0), color, Enum.Material.Cobblestone)
	end
	local i = 1
	while i <= n do
		if i + 2 <= n then
			local parejo = suerte[i] < 0.5
			local cf = base * CFrame.new((i + 1 - n / 2) * 6 - 3, 0, 0)
			Obra.traje(if parejo then "MuroA" else "MuroB", cf, Vector3.one, nil, function()
				for k = 0, 2 do
					bloque(i + k, if parejo then 12 else ESCALERA[k + 1])
				end
			end)
			i += 3
		else
			Obra.traje("MuroC", base * CFrame.new((i - n / 2) * 6 - 3, 0, 0), Vector3.one, nil, function()
				bloque(i, 5.2)
			end)
			i += 1
		end
	end
end

local function arbol(x: number, z: number, vivo: boolean)
	local alto = azar:NextNumber(14, 22)
	Obra.traje("Arbol", CFrame.new(x, 0, z), Vector3.new(alto, if vivo then 1 else 0, 0), nil, function()
		cilindro("Tronco", 3, alto, CFrame.new(x, alto / 2, z), Color3.fromRGB(92, 70, 50), Enum.Material.Wood)
		if vivo then
			for _ = 1, 3 do
				local d = azar:NextNumber(10, 15)
				local copa = adorno(pieza("Copa", Vector3.new(d, d, d), CFrame.new(x + azar:NextNumber(-4, 4), alto + azar:NextNumber(-1, 5), z + azar:NextNumber(-4, 4)), MUSGO, Enum.Material.Grass))
				copa.Shape = Enum.PartType.Ball
			end
		end
	end)
end

-- Pared de roca que cierra el mundo. `mira`: hacia donde está la gente.
local riscos = 0
local function acantilado(tam: Vector3, x: number, z: number, mira: Vector3, color: Color3)
	riscos += 1
	Obra.traje("Risco", CFrame.lookAlong(Vector3.new(x, 0, z), mira), Vector3.new(tam.Y - 2, riscos, 0), nil, function()
		pieza("Acantilado", tam, CFrame.new(x, tam.Y / 2 - 2, z), color, Enum.Material.Rock)
	end)
end

-- El cofre que se ve lo arma cada aparato (`client/Cofres`): aquí sólo hay una pieza invisible, sólida, con el frente hacia el camino.
local cofres: { Cofre } = {}
local function cofre(id: string, tipo: string, x: number, z: number, piso: number?, mira: Vector3?)
	local alto = 3.6
	local pos = Vector3.new(x, (piso or Relieve.piso(x, z)) + alto / 2, z)
	local meta = mira or Vector3.new(0, 0, if z < 0 then z + 40 else z - 40)
	local parte = pieza(if tipo == "Elegido" then "CofreElegido" else "Cofre", Vector3.new(6, alto, 4), CFrame.lookAt(pos, Vector3.new(meta.X, pos.Y, meta.Z)), Config.Cofres[tipo].color, Enum.Material.Wood)
	parte.Transparency = 1
	parte:SetAttribute("CofreId", id)
	parte:SetAttribute("CofreTipo", tipo)
	table.insert(cofres, { id = id, tipo = tipo, parte = parte } :: Cofre)
end

-- Un letrero de tecla sobre una pieza (la forja, el altar). Lo dibuja el juego: Letreros, del cliente.
local function aviso(p: BasePart, nombre: string, accion: string, titulo: string, icono: string)
	local x = Instance.new("ProximityPrompt")
	x.Name = nombre
	x.Style = Enum.ProximityPromptStyle.Custom
	x:SetAttribute("Icono", icono)
	x.ActionText = accion
	x.ObjectText = titulo
	x.MaxActivationDistance = 14
	x.RequiresLineOfSight = false
	x.KeyboardKeyCode = Enum.KeyCode.T
	x.GamepadKeyCode = Enum.KeyCode.DPadUp
	x.Parent = p
end

-- ===== Lugares secretos =====
-- La piedra donde está clavada el arma. El arma la dibuja cada cliente (sólo si ese jugador aún no la tiene).
local escondidas: { [string]: BasePart } = {}
local function piedraSecreta(id: string, cf: CFrame, color: Color3, brillo: Color3)
	Obra.traje("PiedraEspada", cf, Vector3.one, brillo, function()
		pieza("Peana", Vector3.new(11, 0.8, 11), cf * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, math.rad(45), 0), color:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Slate)
		pieza("Peana", Vector3.new(8.4, 0.8, 8.4), cf * CFrame.new(0, 1, 0), color, Enum.Material.Slate)
		local piedra = pieza("PiedraSecreta", Vector3.new(4.6, 2.6, 4.6), cf * CFrame.new(0, 2.6, 0), color, Enum.Material.Rock)
		piedra:SetAttribute("Escondida", id)
		luz(piedra, brillo, 18, 1.6)
		escondidas[id] = piedra
	end)
end

-- Cuarto con una sola entrada. `base` mira hacia adentro; la puerta queda detrás (+Z).
local function cuarto(base: CFrame, ancho: number, fondo: number, alto: number, color: Color3)
	local lado = (ancho - 8) / 2
	pieza("MuroSecreto", Vector3.new(ancho + 2, alto, 2), base * CFrame.new(0, alto / 2, -fondo / 2), color, Enum.Material.Cobblestone)
	for _, k in { -1, 1 } do
		pieza("MuroSecreto", Vector3.new(2, alto, fondo), base * CFrame.new(k * ancho / 2, alto / 2, 0), color, Enum.Material.Cobblestone)
		pieza("MuroSecreto", Vector3.new(lado, alto, 2), base * CFrame.new(k * (4 + lado / 2), alto / 2, fondo / 2), color, Enum.Material.Cobblestone)
	end
	pieza("MuroSecreto", Vector3.new(8, alto - 10, 2), base * CFrame.new(0, 5 + alto / 2, fondo / 2), color, Enum.Material.Cobblestone)
end

-- `camara`: el cuarto oculto de la tumba, que construye su propio escenario.
local function secretos(camara: CFrame)
	-- Hoja del Alba: al noroeste, pasando las ruinas. La hiedra de la puerta se atraviesa.
	local sol = Color3.fromRGB(255, 232, 170)
	local base = CFrame.new(-186, 0, -505) * CFrame.Angles(0, math.rad(90), 0)
	cuarto(base, 22, 24, 17, PIEDRA)
	for _, h in { { 0, 5, 9, 11 }, { -9, 8, 6, 13 }, { 8.6, 6, 7, 9 }, { 2, 14.2, 12, 5 } } do
		local cuelga = base * CFrame.new(h[1], h[2] - h[4] / 2, 13) * CFrame.Angles(0, math.pi, 0)
		Obra.traje("Hiedra", cuelga, Vector3.new(h[3] / 9, h[4] / 8.5, 1), nil, function()
			adorno(pieza("Hiedra", Vector3.new(h[3], h[4], 0.9), base * CFrame.new(h[1], h[2], 13.2), MUSGO, Enum.Material.Grass))
		end)
	end
	for _, k in { -1, 1 } do -- techo roto: por el hueco entra el sol
		pieza("TechoSecreto", Vector3.new(6, 1.6, 26.6), base * CFrame.new(k * 8.6, 17.6, 0) * CFrame.Angles(0, 0, math.rad(k * -5)), PIEDRA, Enum.Material.Slate)
		for i = 0, 3 do
			local mata = base * CFrame.new(k * (5.4 + i % 2 * 2.4), 0, i * 5.2 - 8)
			Obra.traje("FlorC", mata * CFrame.Angles(0, i, 0), Vector3.one, nil, function()
				local flor = adorno(pieza("Flor", Vector3.new(1, 1, 1), mata * CFrame.new(0, 0.5, 0), Color3.fromRGB(255, 250, 235), Enum.Material.Neon))
				flor.Shape = Enum.PartType.Ball
				adorno(pieza("Tallo", Vector3.new(2.6, 0.5, 2.6), mata * CFrame.new(0, 0.2, 0), MUSGO, Enum.Material.Grass))
			end)
		end
	end
	piedraSecreta("Alba", base * CFrame.new(0, 0, -3), PIEDRA, sol)
	local rayo = adorno(cilindro("RayoDeSol", 8, 46, base * CFrame.new(0, 23, -3), sol, Enum.Material.Neon))
	rayo.Transparency = 0.86
	rayo.CastShadow = false

	-- Arco de Ra: en la tumba, detrás de una puerta pintada que no es de piedra.
	piedraSecreta("Arco", camara, Color3.fromRGB(112, 88, 58), ORO)

	-- Guadaña del Olvido: la cripta sin nombre, al oeste de la zona roja.
	local luna = Color3.fromRGB(190, 90, 255)
	local negra = Color3.fromRGB(46, 38, 54)
	base = CFrame.new(-187, 0, 300) * CFrame.Angles(0, math.rad(90), 0)
	cuarto(base, 22, 24, 15, negra)
	pieza("TechoSecreto", Vector3.new(26, 2, 28), base * CFrame.new(0, 16, 0), negra, Enum.Material.Slate)
	pieza("TechoSecreto", Vector3.new(14, 3, 30), base * CFrame.new(0, 18, 0), negra, Enum.Material.Slate)
	local disco = CFrame.new(0, 9.6, -10.6) * CFrame.Angles(math.rad(90), 0, 0)
	adorno(cilindro("LunaNegra", 8, 0.4, base * disco, luna, Enum.Material.Neon))
	adorno(cilindro("LunaNegra", 7, 0.4, base * disco * CFrame.new(0.5, 0.2, 0), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic))
	piedraSecreta("Guadana", base * CFrame.new(0, 0, -3), negra, luna)
	local foco = adorno(pieza("Foco", Vector3.one, base * CFrame.new(1, 9, 4), luna, Enum.Material.SmoothPlastic))
	foco.Transparency = 1
	luz(foco, Color3.fromRGB(225, 185, 255), 24, 2.4) -- sin esto la hoja negra no se distingue
	for _, k in { -1, 1 } do
		Obra.traje("Lapida", base * CFrame.new(k * 8.6, 0, 17) * CFrame.Angles(math.rad(k * 6), math.pi, math.rad(k * 5)), Vector3.one, luna, function()
			pieza("Lapida", Vector3.new(3, 4.6, 1), base * CFrame.new(k * 8.6, 2.3, 17) * CFrame.Angles(math.rad(k * 6), 0, math.rad(k * 5)), PIEDRA_OSCURA, Enum.Material.Slate)
		end)
		local vela = adorno(cilindro("Vela", 0.7, 2, base * CFrame.new(k * 6.4, 1, 5), Color3.fromRGB(220, 210, 235), Enum.Material.SmoothPlastic))
		local llama = adorno(pieza("Llama", Vector3.new(0.5, 0.9, 0.5), vela.CFrame + Vector3.new(0, 1.4, 0), luna, Enum.Material.Neon))
		luz(llama, luna, 12, 1.4)
	end
end

-- Coliseo de la zona roja: la arena redonda donde se enfrentan los cazadores. Cuatro entradas para que nadie quede
-- acorralado, columnas rotas para cubrirse y el cofre infernal sobre el altar del centro.
local COLISEO = Vector3.new(0, 0, 300)
local RADIO_COLISEO = 62
local function coliseo()
	local brasa, brillo = Color3.fromRGB(255, 96, 40), Color3.fromRGB(255, 128, 48)
	local losa, negra, tela = Color3.fromRGB(138, 112, 102), Color3.fromRGB(94, 76, 76), Color3.fromRGB(122, 16, 22)
	local centro = CFrame.new(COLISEO)
	for i, d in { 124, 96, 56 } do -- círculos dibujados en el suelo, como un reloj de sol
		aroSuelo(COLISEO, d, 0.8, 0.05 + (i - 1) * 0.09, brillo, if i == 2 then negra else losa, Enum.Material.Cobblestone)
	end
	for i = 0, 11 do
		local giro = centro * CFrame.Angles(0, i / 12 * math.pi * 2 + math.pi / 12, 0)
		adorno(pieza("Raya", Vector3.new(0.5, 0.2, 18.6), giro * CFrame.new(0, 0.16, -38), brillo, Enum.Material.Neon))
		if i % 3 == 1 then -- las flechas largas señalan las cuatro entradas
			adorno(pieza("Raya", Vector3.new(0.7, 0.2, 40), giro * CFrame.Angles(0, math.rad(-45), 0) * CFrame.new(0, 0.26, -38), brillo, Enum.Material.Neon))
		end
	end

	-- altar casi plano (los avisos de los ataques se dibujan a 0.42 y nada los puede tapar): sólo el cofre va en alto
	local alma = Color3.fromRGB(255, 50, 30)
	for i, d in { 26, 20 } do
		cilindro("Escalon", d, 0.5, CFrame.new(COLISEO + Vector3.new(0, 0.02 + i * 0.04, 0)), if i == 2 then losa else negra, Enum.Material.Slate)
	end
	adorno(cilindro("AltarInfernal", 13, 0.1, CFrame.new(COLISEO + Vector3.new(0, 0.34, 0)), alma, Enum.Material.Neon)).Transparency = 0.35
	pieza("Peana", Vector3.new(8, 1.6, 6), CFrame.new(COLISEO + Vector3.new(0, 0.8, 0)), negra, Enum.Material.Slate)
	adorno(pieza("Peana", Vector3.new(8.3, 0.3, 6.3), CFrame.new(COLISEO + Vector3.new(0, 1.2, 0)), alma, Enum.Material.Neon))
	cofre("infernal1", "Infernal", COLISEO.X, COLISEO.Z, 1.6, COLISEO - Vector3.zAxis * 40)
	for i = 0, 3 do -- cuatro garras de piedra se cierran sobre el cofre; las entradas quedan libres
		local cf = centro * CFrame.Angles(0, math.rad(45 + i * 90), 0)
		pieza("Garra", Vector3.new(4.4, 2.2, 4.4), cf * CFrame.new(0, 1.1, -15) * CFrame.Angles(0, math.rad(45), 0), losa, Enum.Material.Slate)
		local arco = {}
		for _, q in { { -15, 1 }, { -17.6, 5.5 }, { -17, 10.5 }, { -13.6, 14.4 }, { -9, 16 }, { -5, 14.6 } } do
			table.insert(arco, (cf * CFrame.new(0, q[2], q[1])).Position)
		end
		for _, p in Obra.tubo("Garra", arco, 3.4, 0.5, negra, Enum.Material.Slate) do
			adorno(p)
			if p.Position.Y > 14 then
				p.Color, p.Material = alma, Enum.Material.Neon
			end
		end
	end
	luz(Obra.vacio("Resplandor", Vector3.one, CFrame.new(COLISEO + Vector3.new(0, 13, 0))), Color3.fromRGB(255, 110, 70), 60, 2)
	local chispas = Obra.vacio("Chispas", Vector3.new(110, 1, 110), CFrame.new(COLISEO + Vector3.new(0, 0.6, 0)))
	Obra.nube(chispas, { color = Color3.fromRGB(255, 170, 80), color2 = Color3.fromRGB(255, 60, 30), tamano = 0.5, tamano2 = 0.15, vida = 5, rapidez = 5, porSegundo = 14, brilla = 1, cae = 0.6, abre = 35 })

	local tapas: { Vector3 } = {}
	for i = 0, 15 do
		local cuarto, orden = i // 4, i % 4 -- en cada cuarto: pilar, grada, grada, pilar
		local a = math.rad(cuarto * 90 + 17 + ({ 0, 18.5, 37.5, 56 })[orden + 1])
		local dir = Vector3.new(math.sin(a), 0, -math.cos(a))
		local cf = CFrame.lookAt(COLISEO + dir * (RADIO_COLISEO + 5), COLISEO)
		if orden % 3 == 0 then -- a los lados de cada entrada: pilar alto con su estandarte
			local alto = 30 + i % 3 * 3
			Obra.traje("Pilar", cf, Vector3.new(1.12, alto + 1.4, 1.12), brillo, function()
				pieza("Pilar", Vector3.new(10, 3, 10), cf * CFrame.new(0, 1.5, 0), negra, Enum.Material.Slate)
				pieza("Pilar", Vector3.new(7, alto, 7), cf * CFrame.new(0, alto / 2, 0), losa, Enum.Material.Cobblestone)
				pieza("Pilar", Vector3.new(9.4, 2.8, 9.4), cf * CFrame.new(0, alto, 0) * CFrame.Angles(0, 0.2, math.rad(i % 3 * 3 - 3)), negra, Enum.Material.Slate)
			end)
			Obra.estandarte(cf * CFrame.new(0, alto - 11, -3.9), tela, brillo)
			table.insert(tapas, (cf * CFrame.new(0, alto - 1, 0)).Position)
		else -- entre entrada y entrada: gradas rotas y fuego
			for k = 0, 2 do -- bajas: desde la última todavía te alcanza quien pelea abajo
				local ancho, alto = 23 + k * 2 - azar:NextNumber(0, 4), 2.5 + k * 2.5
				pieza("Grada", Vector3.new(ancho, alto, 6), cf * CFrame.new(azar:NextNumber(-1, 1), alto / 2, 3 + k * 6), if k == 1 then losa else negra, Enum.Material.Cobblestone)
			end
			if orden == 1 then
				Obra.brasero(cf * CFrame.new(-11.5, 0, -6), brasa)
			end
		end
	end
	for _, k in { -1, 1 } do -- dos gigantes encapuchados vigilan desde el fondo
		local cf = CFrame.lookAt(COLISEO + Vector3.new(k * 34, 0, 86), COLISEO + Vector3.new(0, 0, 10))
		pieza("Limite", Vector3.new(15.4, 48, 11), cf * CFrame.new(0, 24, 0), negra, Enum.Material.SmoothPlastic).Transparency = 1 -- por sus pliegues no se trepa
		Obra.traje("Guardian", cf, Vector3.new(1.35, 1.55, 1.3), brillo, function()
			for i = 0, 4 do
				adorno(pieza("Estatua", Vector3.new(15 - i * 1.7, 8, 10 - i), cf * CFrame.new(0, 4 + i * 7.6, 0), negra, Enum.Material.Slate))
			end
			for _, lado in { -1, 1 } do
				adorno(pieza("Estatua", Vector3.new(4, 16, 5), cf * CFrame.new(lado * 5.6, 27, -2.5) * CFrame.Angles(math.rad(35), 0, math.rad(-lado * 14)), negra, Enum.Material.Slate))
				adorno(pieza("Ojo", Vector3.new(1, 0.45, 0.4), cf * CFrame.new(lado * 1.1, 42, -3.9), brillo, Enum.Material.Neon))
			end
			adorno(pieza("Estatua", Vector3.new(8.4, 9, 8), cf * CFrame.new(0, 42, 0), negra, Enum.Material.Slate)).Shape = Enum.PartType.Ball
			adorno(pieza("Sombra", Vector3.new(4.4, 5, 1), cf * CFrame.new(0, 41.6, -3.4), Color3.fromRGB(12, 12, 18), Enum.Material.SmoothPlastic))
			emblema(cf * CFrame.new(0, 29, -6), 2.2, brillo)
		end)
	end
	for i = 1, #tapas do -- las cadenas cuelgan sobre las gradas, no sobre las entradas
		local a, b = tapas[i], tapas[i % #tapas + 1]
		if (a - b).Magnitude > 40 then
			Obra.cadena(a, b, 9)
		end
	end
	for i = 0, 3 do -- cobertura adentro, siempre bajita para no perder de vista al rival
		local p = COLISEO + CFrame.Angles(0, math.pi / 4 + i * math.pi / 2, 0) * Vector3.new(0, 0, -33)
		Obra.traje("Pilar", CFrame.new(p) * CFrame.Angles(0, i, 0), Vector3.new(0.75, 8.6 + i % 2 * 3, 0), brillo, function()
			pieza("Base", Vector3.new(7, 1.6, 7), CFrame.new(p + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, i, 0), negra, Enum.Material.Slate)
			cilindro("Columna", 4.6, 7 + i % 2 * 3, CFrame.new(p + Vector3.new(0, 5 + i % 2 * 1.5, 0)), losa, Enum.Material.Limestone)
		end)
	end
end

-- Altar del refugio: aquí se elige qué poder vive en ti. Seis cristales, uno por poder.
local ALTAR = Vector3.new(-28, 0, 0)
local function altarPoderes()
	local magia = Color3.fromRGB(150, 110, 255)
	aroSuelo(ALTAR, 21, 0.6, 0.35, magia, PIEDRA_OSCURA, Enum.Material.Cobblestone)
	aroSuelo(ALTAR, 11, 0.5, 0.5, magia, PIEDRA_OSCURA, Enum.Material.Slate)
	local mesa = cilindro("AltarPoderes", 5, 3, CFrame.new(ALTAR + Vector3.new(0, 1.5, 0)), PIEDRA, Enum.Material.Marble)
	cilindro("AltarPoderes", 6.4, 0.7, CFrame.new(ALTAR + Vector3.new(0, 3.2, 0)), PIEDRA, Enum.Material.Marble)
	local gema = adorno(pieza("GemaAltar", Vector3.new(1.7, 1.7, 1.7), CFrame.new(ALTAR + Vector3.new(0, 6, 0)) * CFrame.Angles(math.rad(45), 0, math.rad(35)), magia, Enum.Material.Neon))
	luz(gema, magia, 26, 2)
	aviso(mesa, "Vincular", "Elegir poder", "Altar de poderes", "Altar")
	local i = 0
	for _, familia in Habilidades.Orden do
		local f = Habilidades.Familias[familia]
		if f.tipo == "poder" and f.origen ~= "pase" then
			local a = i / 6 * math.pi * 2 + math.pi / 6
			i += 1
			local pos = ALTAR + Vector3.new(math.cos(a) * 8.4, 0, math.sin(a) * 8.4)
			Obra.traje("Fuste", CFrame.new(pos) * CFrame.Angles(0, -a, 0), Vector3.new(0.3, 0.34, 0.3), f.color, function()
				pieza("Pilarcito", Vector3.new(1.8, 3.4, 1.8), CFrame.new(pos + Vector3.new(0, 1.7, 0)), PIEDRA_OSCURA, Enum.Material.Slate)
			end)
			Obra.traje("Cristal", CFrame.new(pos + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, a, 0), Vector3.one * 0.8, f.color, function()
				adorno(pieza("CristalAltar", Vector3.new(0.9, 2.2, 0.9), CFrame.new(pos + Vector3.new(0, 4.7, 0)) * CFrame.Angles(0, a, math.rad(10)), f.color, Enum.Material.Neon))
			end)
		end
	end
end

-- Estatua del primer cazador: encapuchado, con las dos manos sobre su espada clavada. Mira hacia -Z.
local function primerCazador(base: CFrame)
	local marmol, sombra, brillo = PIEDRA, PIEDRA:Lerp(Color3.new(0, 0, 0), 0.22), Color3.fromRGB(255, 215, 90)
	local MARMOL = Enum.Material.Marble
	pieza("Pedestal", Vector3.new(15, 1.4, 13), base * CFrame.new(0, 0.7, 0), PIEDRA_OSCURA, Enum.Material.Slate)
	pieza("Pedestal", Vector3.new(12, 5, 10), base * CFrame.new(0, 3.6, 0), sombra, Enum.Material.Slate)
	pieza("Pedestal", Vector3.new(13, 1, 11), base * CFrame.new(0, 6.5, 0), marmol, MARMOL)
	adorno(pieza("Inscripcion", Vector3.new(8, 0.35, 0.3), base * CFrame.new(0, 4.4, -5.05), brillo, Enum.Material.Neon))
	adorno(pieza("Inscripcion", Vector3.new(5, 0.35, 0.3), base * CFrame.new(0, 3.3, -5.05), brillo, Enum.Material.Neon))
	-- túnica que se abre hacia abajo
	for i, d in { { 7.4, 3.4, 5.4, 8.6 }, { 6.3, 3.4, 4.7, 11.9 }, { 5.3, 2.6, 4, 14.8 }, { 5.9, 3.4, 3.7, 17.6 } } do
		pieza("Estatua", Vector3.new(d[1], d[2], d[3]), base * CFrame.new(0, d[4], 0), if i == 3 then sombra else marmol, MARMOL)
	end
	for k = -2, 2 do -- pliegues
		pieza("Estatua", Vector3.new(0.7, 6.4, 0.7), base * CFrame.new(k * 1.45, 10.1, -2.5 - (k % 2) * 0.2) * CFrame.Angles(math.rad(-4), 0, math.rad(k * 3)), if k % 2 == 0 then sombra else marmol, MARMOL)
	end
	pieza("Estatua", Vector3.new(8.4, 1.5, 4.3), base * CFrame.new(0, 19.2, 0.1), marmol, MARMOL)
	pieza("Estatua", Vector3.new(8, 12.6, 0.9), base * CFrame.new(0, 13.4, 2.9) * CFrame.Angles(math.rad(6), 0, 0), sombra, MARMOL)
	-- capucha con la cara en sombra
	pieza("Estatua", Vector3.new(3.7, 3.8, 3.4), base * CFrame.new(0, 21.7, 0.2), marmol, MARMOL)
	pieza("Estatua", Vector3.new(2.7, 1.3, 3), base * CFrame.new(0, 24, 0.5) * CFrame.Angles(math.rad(12), 0, 0), marmol, MARMOL)
	adorno(pieza("Sombra", Vector3.new(2.5, 2.7, 0.5), base * CFrame.new(0, 21.5, -1.4), Color3.fromRGB(18, 18, 26), Enum.Material.SmoothPlastic))
	for _, lado in { -1, 1 } do
		adorno(pieza("Ojo", Vector3.new(0.6, 0.22, 0.2), base * CFrame.new(lado * 0.6, 21.8, -1.68) * CFrame.Angles(0, 0, math.rad(lado * 12)), brillo, Enum.Material.Neon))
		local hombro, codo, mano = base * Vector3.new(lado * 3.6, 18.6, -0.4), base * Vector3.new(lado * 3.9, 15.4, -1.9), base * Vector3.new(lado * 0.5, 15.2, -4)
		pieza("Estatua", Vector3.new(2.4, 2.2, 2.8), base * CFrame.new(lado * 3.9, 19, -0.1) * CFrame.Angles(0, 0, math.rad(-lado * 14)), sombra, MARMOL)
		Obra.barra("Estatua", hombro, codo, 1.9, marmol, MARMOL)
		Obra.barra("Estatua", codo, mano, 1.6, marmol, MARMOL)
	end
	-- la espada
	pieza("Estatua", Vector3.new(0.7, 2.8, 0.7), base * CFrame.new(0, 15, -4.1), sombra, MARMOL)
	pieza("Estatua", Vector3.new(4.4, 0.8, 1.1), base * CFrame.new(0, 13.4, -4.1), marmol, MARMOL)
	local hoja = pieza("Hoja", Vector3.new(1.2, 6.2, 0.45), base * CFrame.new(0, 10, -4.1), brillo, Enum.Material.Neon)
	luz(hoja, brillo, 26, 1.5)
end

-- Restos de colosos: se ven de lejos y sirven para ubicarse.
local function colosos()
	local L = Enum.Material.Limestone
	for _, d in { -- cuál, dónde, y hacia dónde mira
		{ "Cabeza", 38, -298, 0, -262 }, { "Mano", -62, -372, -8, -352 }, { "ArcoRoto", -122, -226, -122, -260 }, { "ArcoRoto", 112, -356, 60, -330 },
		{ "Cabeza", 142, 234, 70, 210 }, { "Mano", -146, 254, -70, 262 }, { "ArcoRoto", 2, 414, 0, 360 },
	} :: { { any } } do
		local y = Relieve.piso(d[2], d[3]) -- el arco del río nace en su fondo
		local cf = CFrame.lookAt(Vector3.new(d[2], y, d[3]), Vector3.new(d[4], y, d[5]))
		local color = if d[3] > 100 then QUEMADA else ARENISCA
		Obra.traje(d[1], cf, Vector3.one, nil, function()
			if d[1] == "Cabeza" then
				pieza("Coloso", Vector3.new(16.4, 18, 15.6), cf * CFrame.new(-0.8, 6, 0.9), color, L)
			elseif d[1] == "Mano" then
				pieza("Coloso", Vector3.new(10.4, 14, 4.4), cf * CFrame.new(0.6, 5, 0), color, L)
			else
				pieza("Coloso", Vector3.new(6, 24, 7), cf * CFrame.new(-7, 12, -0.6), color, L)
				pieza("Coloso", Vector3.new(6, 8, 7), cf * CFrame.new(7, 4, -0.6), color, L)
			end
		end)
	end
end

local function luces() -- tarde de oro; cada cliente la cambia al entrar a otra zona (Config.Climas)
	for _, x in Lighting:GetChildren() do -- Studio pone sus propios efectos al abrir el lugar: sin quitarlos se vería distinto que publicado
		if x:IsA("PostEffect") then
			x:Destroy()
		end
	end
	local c = Config.Climas.Ruinas
	Lighting.ClockTime = c.hora
	Lighting.Brightness = c.brillo
	Lighting.Ambient = c.techado
	Lighting.OutdoorAmbient = c.afuera
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.6
	local aire = Instance.new("Atmosphere")
	aire.Density = c.densidad
	aire.Color = c.aire
	aire.Decay = c.lejania
	aire.Haze = c.bruma
	aire.Glare = 0.3 -- sin esto Roblox no usa el color de la lejanía
	aire.Parent = Lighting
	local tonos = Instance.new("ColorGradingEffect")
	tonos.TonemapperPreset = Enum.TonemapperPreset.Default
	tonos.Parent = Lighting
	local brillo = Instance.new("BloomEffect") -- sólo un halo corto alrededor de lo que arde: con más, la piedra y los jefes se ven quemados
	brillo.Intensity = 0.3
	brillo.Size = 12
	brillo.Threshold = 2
	brillo.Parent = Lighting
	local color = Instance.new("ColorCorrectionEffect")
	color.Contrast = 0.08
	color.Saturation = 0.12
	color.Parent = Lighting
end

function Mapa.construir(): Datos
	local f = Instance.new("Folder")
	f.Name = "Mapa"
	f.Parent = workspace
	carpeta = f
	Obra.en(f)
	luces()

	-- Suelos. Casi a la misma altura para que pelear sea limpio, pero con 0.05 entre uno y otro: si no, parpadean.
	local pasto = Color3.fromRGB(120, 140, 80)
	pieza("Suelo", Vector3.new(440, 4, 570), CFrame.new(0, -2.05, 205), pasto, Enum.Material.Grass)
	for _, lado in { -1, 1 } do -- al pie de los acantilados
		pieza("Suelo", Vector3.new(20, 4, 590), CFrame.new(lado * 210, -2.05, -375), pasto, Enum.Material.Grass)
	end
	pieza("Suelo", Vector3.new(400, 4, 10), CFrame.new(0, -2.05, -665), pasto, Enum.Material.Grass)
	local lomas = EscenarioSelva.construir(f)
	suelo(Config.Pueblo, ARENISCA, Enum.Material.Sandstone, 0)
	suelo(Config.ZonaRoja, Materiales.lava(QUEMADA), Enum.Material.CrackedLava, 0)
	pieza("Camino", Vector3.new(18, 4, 400), CFrame.new(0, -1.95, -280), ARENISCA, Enum.Material.Cobblestone)
	pieza("Camino", Vector3.new(18, 4, 61.6), CFrame.new(0, -1.95, 110), ARENISCA, Enum.Material.Cobblestone)
	for _, lado in { -1, 1 } do -- caminos a la tumba y al campo de batalla
		pieza("Camino", Vector3.new(226, 4, 18), CFrame.new(lado * 113, -1.92, -260), ARENISCA, Enum.Material.Cobblestone)
		pieza("Suelo", Vector3.new(34, 4, 60), CFrame.new(lado * 210, -1.98, -260), PIEDRA_OSCURA, Enum.Material.Slate)
	end

	-- Acantilados que cierran el mundo
	for z = -660, 460, 40 do
		for _, lado in { -1, 1 } do
			local alto = azar:NextNumber(40, 75)
			if z ~= -260 then -- por ahí se entra a la tumba y al campo
				acantilado(Vector3.new(24, alto, 44), lado * 214, z, Vector3.xAxis * -lado, PIEDRA_OSCURA)
			end
		end
	end
	for x = -200, 200, 40 do
		for _, z in { -676, 474 } do
			local alto = azar:NextNumber(45, 80)
			acantilado(Vector3.new(44, alto, 24), x, z, if z < 0 then Vector3.zAxis else -Vector3.zAxis, if z < 0 then Color3.fromRGB(70, 82, 72) else PIEDRA_OSCURA)
		end
	end
	for _, lado in { -1, 1 } do
		for i = 0, 4 do
			local roca = if lado < 0 then Color3.fromRGB(116, 92, 64) else Color3.fromRGB(58, 46, 52) -- arenisca del Faraón, basalto quemado de la fortaleza
			for _, z in { -354, -166 } do
				local alto = azar:NextNumber(45, 80)
				acantilado(Vector3.new(44, alto, 24), lado * (232 + i * 40), z, if z < -260 then Vector3.zAxis else -Vector3.zAxis, roca)
			end
			local alto = azar:NextNumber(50, 85)
			acantilado(Vector3.new(24, alto, 44), lado * 399, -340 + i * 40, Vector3.xAxis * -lado, roca)
		end
	end
	for _, m in {
		{ Vector3.new(4, 160, 392), Vector3.new(203, 80, -478) }, { Vector3.new(4, 160, 392), Vector3.new(-203, 80, -478) },
		{ Vector3.new(4, 160, 748), Vector3.new(203, 80, 136) }, { Vector3.new(4, 160, 748), Vector3.new(-203, 80, 136) },
		{ Vector3.new(190, 160, 4), Vector3.new(296, 80, -343) }, { Vector3.new(190, 160, 4), Vector3.new(-296, 80, -343) },
		{ Vector3.new(190, 160, 4), Vector3.new(296, 80, -177) }, { Vector3.new(190, 160, 4), Vector3.new(-296, 80, -177) },
		{ Vector3.new(4, 160, 170), Vector3.new(389, 80, -260) }, { Vector3.new(4, 160, 170), Vector3.new(-389, 80, -260) },
		{ Vector3.new(420, 160, 4), Vector3.new(0, 80, -663) }, { Vector3.new(420, 160, 4), Vector3.new(0, 80, 462) },
	} do
		local limite = pieza("Limite", m[1], CFrame.new(m[2]), PIEDRA, Enum.Material.SmoothPlastic)
		limite.Transparency = 1
	end

	-- ===== Refugio =====
	local aparicion = Instance.new("SpawnLocation")
	aparicion.Name = "Aparicion"
	aparicion.Anchored = true
	aparicion.Neutral = true
	aparicion.Duration = 0
	aparicion.Size = Vector3.new(14, 1, 14)
	aparicion.CFrame = CFrame.new(0, 0.2, 40) -- mira hacia -Z, donde está el primer cofre
	aparicion.Color = Color3.fromRGB(240, 210, 130)
	aparicion.Material = Enum.Material.Sandstone
	aparicion.TopSurface = Enum.SurfaceType.Smooth
	aparicion.BottomSurface = Enum.SurfaceType.Smooth
	aparicion.Parent = carpeta
	cofre("elegido", "Elegido", 0, 5, 0, Vector3.new(0, 0, 40)) -- de cara a donde apareces
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2 + 0.31
		columna(math.cos(a) * 70, math.sin(a) * 62, if i % 3 == 0 then 12 else 22, ARENISCA, i % 3 ~= 0)
	end
	for _, x in { -30, 30 } do
		for _, z in { -40, 40 } do
			antorcha(x, z, Color3.fromRGB(255, 170, 70))
		end
	end
	arco("EntradaRuinas", CFrame.new(0, 0, -82), 30, ARENISCA)
	arco("EntradaRoja", CFrame.new(0, 0, 82), 30, QUEMADA)
	-- zona de mejoras: la forja
	pieza("PisoForja", Vector3.new(26, 0.6, 26), CFrame.new(46, 0.1, 0), PIEDRA_OSCURA, Enum.Material.Cobblestone)
	local yunque: Part
	Obra.traje("Yunque", CFrame.new(46, 0, 0), Vector3.one, nil, function()
		yunque = pieza("Forja", Vector3.new(7, 2, 3.4), CFrame.new(46, 4.6, 0), Color3.fromRGB(62, 62, 72), Enum.Material.Metal)
		pieza("Yunque", Vector3.new(3, 3, 2.4), CFrame.new(46, 2.1, 0), Color3.fromRGB(50, 50, 58), Enum.Material.Metal)
		pieza("Yunque", Vector3.new(5, 0.8, 3.4), CFrame.new(46, 0.8, 0), Color3.fromRGB(50, 50, 58), Enum.Material.Metal)
	end)
	Obra.traje("Horno", CFrame.new(57, 0, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.one, nil, function()
		pieza("Horno", Vector3.new(9, 12, 10), CFrame.new(57, 6, 0), PIEDRA_OSCURA, Enum.Material.Cobblestone)
		pieza("Horno", Vector3.new(5, 12, 5), CFrame.new(58, 18, 0), PIEDRA_OSCURA, Enum.Material.Cobblestone)
		local boca = adorno(pieza("Llama", Vector3.new(0.6, 5, 5), CFrame.new(52.4, 4, 0), Color3.fromRGB(255, 130, 40), Enum.Material.Neon))
		luz(boca, Color3.fromRGB(255, 140, 50), 34, 2.4)
		emblema(CFrame.new(55.2, 17.5, 0) * CFrame.Angles(0, math.rad(90), 0), 2.6, ORO) -- pegado a la chimenea
	end)
	aviso(yunque, "Forjar", "Mejorar", "Zona de mejoras", "Mejoras")
	altarPoderes()
	local estatua = CFrame.new(-47, 0, 0) * CFrame.Angles(0, math.rad(-90), 0)
	Obra.traje("Guardian", estatua, Vector3.new(1.15, 0.9, 1.1), Color3.fromRGB(255, 215, 90), function()
		primerCazador(estatua)
	end)

	-- ===== Lo que no se debe tapar =====
	local comunes = { { -81, -118 }, { 85, -165 }, { -144, -194 }, { 130, -250 }, { -45, -275 }, { 60, -345 }, { -150, -360 }, { 150, -420 } } -- el primero, en la cueva de la ceiba
	local raros = { { -174, -130 }, { 175, -330 } } -- el tercero está en la punta de la pirámide
	local enemigos = Campamentos.construir()
	for _, tipo in Config.OrdenJefes do
		local jefe = Config.Enemigos[tipo].jefe
		if jefe then
			table.insert(enemigos, { tipo = tipo, pos = jefe.casa or Vector3.new((jefe.zona.x0 + jefe.zona.x1) / 2, 0, (jefe.zona.z0 + jefe.zona.z1) / 2) })
		end
	end
	local libres: { Vector3 } = {}
	for _, grupo in { comunes, raros } do
		for _, c in grupo do
			table.insert(libres, Vector3.new(c[1], 0, c[2]))
		end
	end
	for i, c in comunes do
		cofre("comun" .. i, "Comun", c[1], c[2], nil, if i == 1 then Vector3.new(0, 0, c[2]) else nil)
	end
	for i, c in raros do
		cofre("raro" .. i, "Raro", c[1], c[2])
	end
	local cima = EscenarioSelva.PIRAMIDE.Position
	cofre("raro3", "Raro", cima.X, cima.Z, 16, Vector3.new(0, 0, cima.Z))

	-- ===== Zona roja: piezas al azar (siempre iguales, semilla fija) =====
	local function sembrar(cuantos: number, z0: number, z1: number, color: Color3, vivo: boolean)
		local puestos, intentos = 0, 0
		while puestos < cuantos and intentos < 600 do
			intentos += 1
			local p = Vector3.new(azar:NextNumber(-185, 185), 0, azar:NextNumber(z0, z1))
			local libre = math.abs(p.X) > 22 and (p - COLISEO).Magnitude > RADIO_COLISEO + 34
			for _, q in libres do
				libre = libre and (q - p).Magnitude > 22
			end
			for _, c in Campamentos.Lista do
				libre = libre and (Vector3.new(c.x, 0, c.z) - p).Magnitude > Campamentos.RADIO
			end
			if libre then
				puestos += 1
				table.insert(libres, p)
				local tipo = azar:NextInteger(1, 5)
				if tipo <= 2 then
					columna(p.X, p.Z, azar:NextNumber(8, 24), color, azar:NextNumber() < 0.4)
				elseif tipo == 3 then
					muro(p.X, p.Z, azar:NextNumber(18, 32), azar:NextInteger(0, 3) * 45, color)
				elseif tipo == 4 then
					arbol(p.X, p.Z, vivo)
				else
					local d = azar:NextNumber(6, 11)
					local inclina, giro = azar:NextNumber(-0.3, 0.3), azar:NextNumber(0, 3)
					Obra.traje("Roca", CFrame.new(p) * CFrame.Angles(0, giro, 0), Vector3.new(d, d * 0.7, d * 1.2), nil, function()
						pieza("Roca", Vector3.new(d, d * 0.8, d * 1.2), CFrame.new(p.X, d * 0.3, p.Z) * CFrame.Angles(inclina, giro, 0), PIEDRA_OSCURA, Enum.Material.Rock)
					end)
				end
			end
		end
	end
	for _, z in { -120, -188, -256, -392, -460 } do -- las del puente las lleva él
		antorcha(-13, z, Color3.fromRGB(255, 170, 70))
		antorcha(13, z, Color3.fromRGB(255, 170, 70))
	end

	-- ===== Los dominios: cada jefe con su propio escenario =====
	EscenarioTemplo.construir(CFrame.new(0, 0, -560))
	local camara = EscenarioTumba.construir(CFrame.new(-306, 0, -260) * CFrame.Angles(0, math.rad(90), 0))
	EscenarioGuerra.construir(CFrame.new(306, 0, -260) * CFrame.Angles(0, math.rad(-90), 0))
	local lejos = Config.Pedestal
	local alba = EscenarioAlba.construir(CFrame.new((lejos.x0 + lejos.x1) / 2, 0, (lejos.z0 + lejos.z1) / 2) * CFrame.Angles(0, math.rad(90), 0)) -- el fondo, hacia el sol

	-- ===== Zona roja =====
	local rojo = Color3.fromRGB(255, 50, 30)
	coliseo()
	for _, c in { { "infernal2", "Infernal", -165, 430 }, { "infernal3", "Infernal", 165, 430 }, { "raro4", "Raro", -160, 200 }, { "raro5", "Raro", 160, 200 } } :: { { any } } do
		cofre(c[1], c[2], c[3], c[4])
		table.insert(libres, Vector3.new(c[3], 0, c[4]))
	end
	for _, p in { Vector3.new(-187, 0, 300), Vector3.new(-168, 0, 300) } do
		table.insert(libres, p)
	end
	secretos(camara)
	sembrar(28, 175, 445, QUEMADA, false)
	colosos()
	-- ===== Los lugares apartados y sus puertas =====
	local puertas: { [string]: Puerta } = {}
	local function apartado(z: Config.Zona, giro: number): CFrame
		return CFrame.new((z.x0 + z.x1) / 2, 0, (z.z0 + z.z1) / 2) * CFrame.Angles(0, math.rad(giro), 0)
	end
	local function puerta(z: Config.Zona, adentro: Obra.Adentro, afuera: Obra.Afuera)
		afuera.entra:SetAttribute("LlevaA", z.clima) -- quien se acerca va vistiendo el lugar de una vez
		puertas[z.clima] = { entra = afuera.entra, vuelta = afuera.vuelta, sale = adentro.sale, llegada = adentro.llegada }
	end
	local mira = CFrame.Angles(0, math.rad(114), 0) -- hacia quien sale del refugio
	puerta(Config.Fundicion, EscenarioFundicion.construir(apartado(Config.Fundicion, -90)), EscenarioFundicion.entrada(CFrame.new(122, 0, -116) * mira, CFrame.new(142, 0, -86) * mira))
	puerta(Config.Nido, EscenarioNido.construir(apartado(Config.Nido, 90)), EscenarioNido.entrada(CFrame.new(158, 0, -310) * CFrame.Angles(0, math.rad(110), 0)))
	puerta(Config.Abismo, EscenarioAbismo.construir(apartado(Config.Abismo, -90)), EscenarioAbismo.entrada(CFrame.new(-146, 0, -102) * CFrame.Angles(0, math.rad(-80), 0)))
	puerta(Config.Cima, EscenarioCima.construir(apartado(Config.Cima, 0)), EscenarioCima.entrada(CFrame.new(-126, 0, -350) * CFrame.Angles(0, math.rad(-110), 0)))
	puerta(Config.Atrio, EscenarioAtrio.construir(apartado(Config.Atrio, 0)), EscenarioAtrio.entrada(CFrame.new(-150, 0, 0) * CFrame.Angles(0, math.rad(-90), 0))) -- de cara al refugio
	pieza("Camino", Vector3.new(46, 4, 18), CFrame.new(-112, -1.93, 0), ARENISCA, Enum.Material.Cobblestone)
	escondidas.Alba:SetAttribute("LlevaA", Config.Pedestal.clima)
	for x = -190, 190, 20 do -- borde bien visible
		if math.abs(x) > 12 then
			local poste = pieza("BordeRojo", Vector3.new(2, 9, 2), CFrame.new(x, 4.5, 140), rojo, Enum.Material.Neon)
			poste.CanQuery = false
		end
	end
	local raya = adorno(pieza("BordeRojo", Vector3.new(400, 0.2, 2), CFrame.new(0, 0.1, 140), rojo, Enum.Material.Neon))
	raya.Transparency = 0.2
	antorcha(-20, 135, rojo)
	antorcha(20, 135, rojo)

	f:SetAttribute("Cofres", #cofres) -- para que cada cliente sepa cuándo ya le llegaron todos
	f:SetAttribute("Trajes", Obra.trajes())
	return {
		carpeta = f, lomas = lomas, cofres = cofres, enemigos = enemigos, altar = ALTAR, escondidas = escondidas, guaridas = { Alba = alba },
		puertas = puertas,
	}
end

return Mapa
