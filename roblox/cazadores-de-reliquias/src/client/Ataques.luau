--!strict
-- Reparte los ataques: cada familia se dibuja sola (Poderes/). Aquí va lo de todas: preparar sus datos, la cámara de quien ataca, el cuarto
-- golpe, el remate del Rework II, lo que vuela, lo que revienta y los avisos en el piso de los enemigos chicos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Firme = require(Compartido:WaitForChild("Firme"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Estampas = require(script.Parent:WaitForChild("Estampas"))
local Poderes = require(script.Parent:WaitForChild("Poderes"))
local Ecos = require(script.Parent:WaitForChild("Ecos"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local parte, animar, sonido, sacudir = Dibujo.parte, Dibujo.animar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe
local BLOQUE, NEON = Enum.PartType.Block, Enum.Material.Neon
local BLANCO, ROJO = Color3.new(1, 1, 1), Color3.fromRGB(255, 50, 40)
local ARRIBA = Vector3.new(0, 1, 0)

local Ataques = {}

-- ===== Avisos en el piso =====
-- Aquí va a caer algo: se llena desde el centro y termina justo en el golpe. Va a la altura de lo más alto que toque, para que se vea completo.
function Ataques.aviso(pos: Vector3, radio: number, t: number, color: Color3?)
	local c = color or ROJO
	local en = CFrame.new(pos.X, Relieve.cima(pos.X, pos.Z, radio) + 0.42, pos.Z)
	local fondo, mide = Vfx.plato(radio)
	local crece = Vfx.plato(radio)
	local k = radio / mide
	for _, x in fondo do
		x.p.Color, x.p.Transparency = c, if x.tono == 1 then 0.25 else 0.75 -- la orilla dice hasta dónde
	end
	for _, x in crece do
		x.p.Color, x.p.Transparency = c, 0.5
	end
	Vfx.colocar(fondo, en, Vector3.new(k, 0.3, k))
	Vfx.avisa(pos, radio, t)
	Dibujo.durante(t, function(f)
		if f >= 1 then
			Vfx.quita(fondo)
			Vfx.quita(crece)
			return
		end
		Vfx.colocar(crece, en, Vector3.new(k * math.max(0.05, f), 0.4, k * math.max(0.05, f)))
	end)
end
function Ataques.avisoLinea(pos: Vector3, dir: Vector3, largo: number, ancho: number, t: number)
	local medio = pos + dir * largo / 2
	local centro = Vector3.new(medio.X, Relieve.cima(medio.X, medio.Z, largo / 2) + 0.42, medio.Z)
	local cf = CFrame.lookAt(centro, centro + dir)
	local p = parte(BLOQUE, Vector3.new(ancho, 0.15, largo), cf, ROJO, NEON, 0.8)
	animar(p, t, { Transparency = 0.45 })
	Debris:AddItem(p, t)
	Vfx.avisa(pos, ancho / 2, t, dir, largo)
end

-- ===== Lo que revienta =====
local ROCAS = { "Roca1", "Roca2", "Roca3" }
-- Un golpe sin elemento (o de una familia que no lanza nada): destello, tierra y piedras.
local function golpazo(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	local s = Vfx.suelo(pos)
	Vfx.fogonazo(pos, 5 + radio, c2, 0.24)
	Vfx.chispas(pos, ARRIBA, if grande then 14 else 7, 56, 80, c1, c2)
	if pos.Y - s.Y < 7 then
		Vfx.piso("FxAro", s, 1, 4 + radio, 0.32, c1, { brillo = 1.8 })
		Vfx.vuelan(ROCAS, s + ARRIBA, if grande then 8 else 4, radio, 0.45, 0.6, { tinte = Vfx.TIERRA })
		Vfx.polvo(s, if grande then 8 else 4, radio * 0.6)
		if grande then
			Vfx.crater(s, radio * 0.7, c2, Vfx.TIERRA, 0.9)
		end
	end
	sonido(if grande then "golpazo" else "choque", pos, if grande then 1 else 0.6)
	if grande then
		sacudir(0.5, pos)
	end
end
function Ataques.explosion(familia: string?, pos: Vector3, radio: number, grande: boolean, rework: number?)
	local c1, c2 = BLANCO, BLANCO
	if familia and Habilidades.Familias[familia] then
		c1, c2 = Habilidades.colores(familia, rework)
	end
	local suyo = if familia then Poderes.de(familia, rework) else nil
	local revienta = suyo and suyo.explosion
	if familia then
		Poderes.preparar(familia, rework)
	end
	Vfx.alumbra(pos + ARRIBA, radio * 3 + 8, c1, 4, 0.3)
	if revienta then
		revienta(pos, radio, grande, c1, c2)
	else
		golpazo(pos, radio, grande, c1, c2)
	end
	if suyo and familia and rework and rework > 0 then
		Ecos.revienta(Estampas.eco(familia, rework >= Habilidades.CAMBIA), pos, radio, grande, rework)
	end
end

-- ===== Los ataques =====
local function colores(familia: string, rareza: number, rework: number?): (Color3, Color3)
	local c1, c2 = Habilidades.colores(familia, rework)
	-- de Mítico para arriba, su categoría cambia el color del efecto
	local suya = Botin.de(familia, rareza)
	return c1, if suya.gema >= 5 then suya.color else c2
end

-- Hasta dónde llega contra ti lo que lanzó `quien`. Lo de alguien de tu fiesta no te hace nada: ni te sacude ni se dibuja como si te cayera.
local function contraTi(quien: Model?, radio: number): number
	local j = if quien then Players:GetPlayerFromCharacter(quien) else nil
	return if j and Config.enPaz(Players.LocalPlayer, j) then -math.huge else radio
end

-- El remate del Rework II: cada familia termina a su manera sobre lo que venció. `sobre`: el golpe es alrededor de quien lo lanzó;
-- entonces se dibuja un poco adelante, para que no le caiga encima y se vea. `cual`: de qué ataque viene; después del más fuerte su
-- figura ya salió, y no se vuelve a dibujar. `frente`: una embestida dejó atrás a quien venció; ése revienta y la figura sale aquí.
-- `ajena`: lo lanzó otro (`quien`). En la pantalla de quien lo recibe, el que revienta es él y la figura sale detrás de quien ataca. A un
-- jefe le cae en un costado: encima quedaría dentro de él.
function Ataques.remate(familia: string, rareza: number, pos: Vector3, dir: Vector3, sobre: boolean?, cual: number?, frente: Vector3?, quien: Model?, ajena: boolean?, rework: number?)
	local suyo = Poderes.de(familia, rework)
	if suyo then
		local c1, c2 = colores(familia, rareza, rework)
		local suelo = Vfx.suelo(pos) + ARRIBA * 0.6
		local alcanza = Config.Reliquia.RadioRemate
		local llega = contraTi(quien, alcanza)
		local de: Cine.DeOtro = { ajena = ajena, radio = llega, vale = if not ajena then 2 elseif Dibujo.ajeno(suelo, suelo, 2.5, 26, familia, suelo, llega) then 1 else 0 }
		Cine.impacto(suelo, c1, de)
		Vfx.alumbra(suelo + ARRIBA * 3, 45, c1, 5, 0.5)
		Vfx.piso("FxOndas", suelo, 2, alcanza, 0.6, c1, { brillo = 1.8 }) -- hasta aquí alcanza a los demás
		local aqui = if frente then Vfx.suelo(frente) + ARRIBA * 0.6 elseif sobre then suelo + dir * 8 else suelo
		local foro = Vfx.foro({ pos = pos, dir = dir, quien = quien, ajena = ajena }, aqui, 30, { detras = 10, flanco = true })
		if frente or foro.ajeno then
			task.spawn(function()
				Ataques.explosion(familia, pos, 7, false, rework)
			end)
		end
		suyo.remate(if foro.ajeno then foro.pie + ARRIBA * 0.6 else aqui, c1, c2, foro.dir, cual == 4, de)
		sacudir(0.9, suelo)
	end
end

-- `cerca`: es el golpe básico de un poder con su arma. `combo`: qué golpe seguido es (1 a 4).
function Ataques.habilidad(familia: string, indice: number, rareza: number, pos: Vector3, dir: Vector3, punto: Vector3, largo: number, quien: Model?, rework: number, propio: boolean, cerca: boolean?, combo: number?)
	local f, suyo = Habilidades.Familias[familia], Poderes.de(familia, rework)
	local fn = if suyo then (if cerca then suyo.cerca else suyo.ataques[indice]) else nil
	if not f or not suyo or not fn then
		return
	end
	Poderes.preparar(familia, rework)
	local h = Botin.con(familia, if cerca and f.cerca then f.cerca else f.habilidades[indice], rareza, rework)
	local color, color2 = colores(familia, rareza, rework)
	local retraso = h.retraso or 0.1
	if indice == 4 or (rework > 0 and indice > 1) then -- cámara de cine sólo para quien ataca
		Cine.cargar(propio, color, retraso, indice == 4)
		if indice == 4 then
			Cine.enfoca(propio, (if h.forma == "area" then Vector3.new(punto.X, pos.Y, punto.Z) else pos + dir * 18) + ARRIBA * 9, retraso + 2 + (h.golpes or 1) * (h.intervalo or 0))
		end
		if indice == 4 and h.forma ~= "proyectil" and familia ~= "Cosmos" then
			task.delay(retraso, function()
				Cine.impacto(if h.forma == "area" then punto elseif h.forma == "linea" then Cine.masCerca(pos, pos + dir * h.alcance) else pos, color, { ajena = not propio, radio = contraTi(quien, h.radio) })
			end)
		end
	end
	local fuerte = combo == Config.Combo.Golpes
	local crece = if fuerte then Config.Combo.Area else 1
	local llega = if h.forma == "circulo" then pos elseif h.forma == "area" then punto else pos + dir * h.alcance
	local d: Vfx.Datos = {
		pos = pos, dir = dir, punto = Vfx.suelo(punto) + ARRIBA * 0.5, largo = largo, color = color, color2 = color2,
		radio = h.radio * crece, alcance = if h.forma == "cono" then h.alcance * crece else h.alcance, quien = quien, rework = rework, combo = combo or 1,
		ajena = not propio, vale = 2,
	}
	local dura, ancho = retraso + (h.golpes or 1) * (h.intervalo or 0) + 2.5, if indice == 4 then 42 else 26 -- el más fuerte levanta su muralla atrás
	if propio then
		Dibujo.mio(pos, llega, dura, ancho, familia)
	else
		d.vale = if Dibujo.ajeno(pos, llega, dura, ancho, familia, if h.forma == "area" then punto else pos, contraTi(quien, h.radio)) then 1 else 0
	end
	if rework > 0 and indice > 1 then -- despierta: su sello bajo los pies
		local suma = Estampas.eco(familia, rework >= Habilidades.CAMBIA)
		Vfx.despierta(d, suma.nombre("Sello"), suma.brillo, "FxSello" .. familia, suma.luz, suma.vivo, h.forma ~= "embestida")
	elseif rareza >= 5 and indice > 1 then
		Vfx.piso("FxAro", pos, 1.5, 9, 0.45, color2, { brillo = 1.6 })
	end
	task.spawn(fn, d)
	if rework > 0 then
		task.spawn(function()
			Ecos.ataque(Estampas.eco(familia, rework >= Habilidades.CAMBIA), familia, h, d, indice == 1)
		end)
	end
	if fuerte then
		task.delay(math.max(0, retraso - 0.03), suyo.cierre, d)
	end
end

-- ===== Proyectiles =====
-- `cuerpo` es una pieza invisible con luz que viaja; lo que se ve lo mueve su familia.
type Vuelo = { cuerpo: BasePart, va: Relieve.Vuelo, dir: Vector3, velocidad: number, queda: number, giro: number, suyo: Poderes.Vuelo }
local vuelos: { [number]: Vuelo } = {}

-- Bola de luz, para lo que no tiene forma propia.
local function bola(p: BasePart, tam: number, c1: Color3, c2: Color3): Poderes.Vuelo
	Vfx.cola(p, "FxCintaEnergia", 2 + tam * 0.4, c1, c2, 0.3)
	Vfx.prende(p, CFrame.new(), "FxHalo", { cada = 14, color = c1, color2 = BLANCO, tam = { 3 + tam, 2 }, vida = { 0.14, 0.2 }, alfa = { 0.1, 1 }, brillo = 2, suma = 1, pega = true })
	return { mueve = function() end, acaba = function() end }
end

function Ataques.proyectil(id: number, familia: string, pos: Vector3, dir: Vector3, velocidad: number, alcance: number, tam: number, rework: number, combo: number, deEnemigo: boolean?)
	local suyo = Poderes.de(familia, rework)
	if not Habilidades.Familias[familia] then
		return
	end
	Poderes.preparar(familia, rework)
	local c1, c2 = Habilidades.colores(familia, rework)
	local base = parte(BLOQUE, Vector3.one * 0.2, CFrame.lookAt(pos, pos + dir), c1, NEON, 1)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = c1, 14 + tam, 3
	l.Parent = base
	local forma = suyo and suyo.proyectil
	local dibujo: Poderes.Vuelo = { mueve = function() end, acaba = function() end }
	Vfx.talla = if deEnemigo then 0.55 else 1 -- viene hacia ti: del tamaño del de un jugador taparía la pantalla
	Firme.hacer(function()
		dibujo = if forma then forma(base, tam, rework, c1, c2, combo) else bola(base, tam, c1, c2)
		if suyo and rework > 0 then
			dibujo = Ecos.vuela(Estampas.eco(familia, rework >= Habilidades.CAMBIA), familia, dibujo, base, tam, rework)
		end
	end)
	Vfx.talla = 1
	vuelos[id] = { cuerpo = base, va = Relieve.despega(pos), dir = dir, velocidad = velocidad, queda = alcance + 10, giro = 0, suyo = dibujo }
end

function Ataques.terminar(id: number)
	local v = vuelos[id]
	if v then
		vuelos[id] = nil
		v.suyo.acaba() -- la forma se va de golpe; su estela y lo que soltó terminan de apagarse
		for _, x in v.cuerpo:GetDescendants() do
			if x:IsA("ParticleEmitter") or x:IsA("PointLight") then
				x.Enabled = false
			end
		end
		Debris:AddItem(v.cuerpo, 0.8)
	end
end

local function volar(v: Vuelo, dt: number)
	local avance = v.velocidad * dt
	v.queda -= avance
	v.giro += dt * 14
	local pos = Relieve.vuela(v.va, v.dir, avance)
	local cf = CFrame.lookAt(pos, pos + v.dir)
	v.cuerpo.CFrame = cf
	v.suyo.mueve(cf, v.giro, avance)
end
function Ataques.iniciar()
	RunService.PreRender:Connect(Gasto.de("disparos", function(dt)
		for id, v in vuelos do
			if not Firme.hacer(volar, v, dt) or v.queda <= 0 then
				Firme.hacer(Ataques.terminar, id)
			end
		end
	end))
end

return Ataques
