--!strict
-- Divino: los efectos del Dios Olvidado. Luz dorada que pega alto y sombra violeta que va a ras del piso (`tono`: "DIVINO" o "ECLIPSE").
-- Aquí sólo se dibuja: lo que pega lo cuenta el servidor (server/Jefes/JefeDios y Tacticas) con estas mismas medidas y tiempos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Formas = require(Compartido:WaitForChild("Formas"))
local Config = require(Compartido:WaitForChild("Config"))
local Dibujo = require(script.Parent.Dibujo)
local Vfx = require(script.Parent.Vfx)
local Pixel = require(script.Parent.Pixel)
local Cine = require(script.Parent.Cine)
local Paisaje = require(script.Parent.Paisaje)

local Divino = {}
-- "PoderMar" y las cintas de ola son para las olas de su llanto (las dibuja Mar.marea).
Divino.usa = {
	kits = { "PoderDivino", "Golpe", "PoderMar", "PoderFenix" },
	dibujos = { "FxCintaHaz", "FxCintaEnergia", "FxLlamarada", "FxCuadritos", "FxHalo", "FxBrillo", "FxRaya", "FxHumo", "FxAro", "FxMarco", "FxCintaOla", "FxCintaMarea", "FxViento", "Humo" },
} :: Vfx.Pedido
-- Sus estampas: en luz, en sombra y (las que se tiñen con el color de otro jefe) en gris.
for _, que in { "Losa", "Banda", "SolPiso", "Aviso", "Herida", "Columna", "Sol", "Laminas", "Carga", "Voz", "Lagrima", "Mascara", "MascaraAbre", "Estrella", "Filo", "Saeta", "Raices" } do
	table.insert(Divino.usa.dibujos :: { string }, "EstDios" .. que)
end
for _, que in { "Losa", "Banda", "SolPiso", "Aviso", "Herida", "Picos", "Sol", "Laminas", "Carga", "Voz", "Lagrima", "Mascara", "MascaraAbre", "Estrella", "Filo", "Saeta" } do
	table.insert(Divino.usa.dibujos :: { string }, "EstDiosS" .. que)
end
for _, que in { "Banda", "Aviso", "Sol", "Laminas", "Carga", "Voz", "Lagrima", "Saeta" } do
	table.insert(Divino.usa.dibujos :: { string }, "EstDiosG" .. que)
end

local V, A = Vector3.new, CFrame.Angles
local PISO = 0.42
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO = Color3.new(1, 1, 1)
local NEGRO = Color3.fromRGB(10, 6, 24)
local azar = Dibujo.azar
local LEJOS = V(0, 4000, 0)
-- Los pedazos que saltan: mármol cálido de la plaza, y alguno de sus losas de noche.
local function marmol(): Color3
	return if azar:NextNumber() < 0.3 then Color3.fromRGB(52, 67, 110) else Color3.fromRGB(217, 200, 168)
end

-- El nombre de la estampa en su idioma: luz, sombra, o gris para teñir con el color de otro jefe.
local function est(que: string, tono: string?): string
	return (if tono == "DIVINO" then "EstDios" elseif tono == "ECLIPSE" then "EstDiosS" else "EstDiosG") .. que
end
-- Las grises se tiñen; las otras ya traen su color.
local function tinte(tono: string?): Color3?
	return if tono == "DIVINO" or tono == "ECLIPSE" then nil else Pixel.tono(tono)[2]
end
local function derecha(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
local function ojo(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else V(0, 20, 0)
end
-- Lo alto que queda entre la cámara y quien juega le taparía la pantalla: ahí lo que se levanta del piso sale chico. `cuanto`: lo que puede
-- medir, en veces su distancia a la cámara, cuando no estorba.
local function sitio(s: Vector3, cuanto: number): number
	local cam, yo = workspace.CurrentCamera, Players.LocalPlayer
	local cuerpo = yo and yo.Character
	local raiz = cuerpo and cuerpo:FindFirstChild("HumanoidRootPart")
	if not (cam and raiz and raiz:IsA("BasePart")) then
		return cuanto
	end
	local cerca = (raiz.Position - s):Dot(cam.CFrame.LookVector) -- cuánto más cerca de la cámara que su personaje
	return cuanto + (math.min(cuanto, 0.42) - cuanto) * math.clamp((cerca + 4) / 6, 0, 1)
end
local function losa(tam: Vector3, cf: CFrame, color: Color3, claro: number): BasePart
	return Dibujo.parte(Enum.PartType.Block, tam, cf, color, Enum.Material.Neon, claro)
end

-- Lo que dura o viene en camino (las aspas, las máscaras, lo que cae): si lo cortan a medio ataque, se deshace. Contesta dónde iba, si
-- vale la pena que ahí se vea deshacerse.
local vivos: { [number]: () -> Vector3? } = {}
local turno = 0
local function apunta(deshace: () -> Vector3?): number
	turno += 1
	vivos[turno] = deshace
	return turno
end

-- Una banda con dibujo que se repite a lo largo, tendida o de pie. La pieza queda a la mitad; `cf` mira hacia donde corre.
-- Las estampas van a su color (sin sumarse: el oro claro se quema solo).
type Banda = { p: BasePart, v: Beam, ancho: number }
local function banda(que: string, ancho: number, largo: number, corre: number, sombra: boolean, color: Color3?): Banda
	local p, v = Vfx.banda(que, ancho, largo, color or BLANCO, color or BLANCO, math.max(1, largo / ancho), corre, 0)
	-- los avisos, a su color tal cual: sumados, de día se deslavan
	Dibujo.encender(v, if sombra then 1 else 1.1, if sombra or string.find(que, "Aviso") then 0 else 0.25)
	return { p = p, v = v, ancho = ancho }
end
-- La deja de `de` a `a` studs por delante de `base` (su dibujo no se estira: se repite las veces que quepa).
local function tiende(b: Banda, base: CFrame, de: number, a: number, alto: number, dePie: boolean)
	local largo = math.max(0.05, a - de)
	local v = b.v
	local at0, at1 = v.Attachment0 :: Attachment, v.Attachment1 :: Attachment
	at0.Position, at1.Position = V(0, 0, largo / 2), V(0, 0, -largo / 2)
	v.TextureLength = math.max(0.25, largo / b.ancho)
	b.p.CFrame = base * CFrame.new(0, alto, -(de + a) / 2) * (if dePie then A(0, 0, math.pi / 2) else CFrame.identity)
end
local function claro(b: Banda, x: number)
	b.v.Transparency = NumberSequence.new(x)
end

-- Picos chicos de cubos que laten sobre un aviso de sombra: dicen «salta».
local function saltos(lugares: { Vector3 }, c: Pixel.Colores): ({ BasePart }, (number) -> ())
	local piezas: { BasePart } = {}
	for _, s in lugares do
		table.insert(piezas, losa(V(0.9, 0.9, 0.9), CFrame.new(s + ARRIBA * 0.9), c[3], 0.1))
		table.insert(piezas, losa(V(0.45, 0.7, 0.45), CFrame.new(s + ARRIBA * 1.6), c[1], 0))
	end
	return piezas, function(t: number)
		for i, p in piezas do
			local late = 0.5 + 0.5 * math.sin(t * 9 + i // 2)
			local s = lugares[(i + 1) // 2]
			p.CFrame = CFrame.new(s + ARRIBA * ((if i % 2 == 1 then 0.9 else 1.6) + late * 0.8))
		end
	end
end

-- El aviso de un carril: orilla continua y encendida, y un relleno con dibujo que avanza de donde sale y llega al final justo al golpe.
-- Contesta cómo borrarlo. `alLlegar` no se llama si lo cortan.
local function carril(base: CFrame, largo: number, ancho: number, aviso: number, tono: string, sombra: boolean, alLlegar: () -> ()): () -> ()
	local c = Pixel.tono(tono)
	local gris = tono ~= "DIVINO" and tono ~= "ECLIPSE"
	local orilla = if sombra then c[3] else c[2]
	local piezas: { BasePart } = {
		losa(V(0.35, 0.16, largo), base * CFrame.new(-ancho / 2, 0.05, -largo / 2), orilla, 0.05),
		losa(V(0.35, 0.16, largo), base * CFrame.new(ancho / 2, 0.05, -largo / 2), orilla, 0.05),
		losa(V(ancho, 0.16, 0.35), base * CFrame.new(0, 0.05, -largo), orilla, 0.05),
	}
	local fondo: BasePart? = nil
	if sombra then -- la tinta: el piso se pone negro antes de que brote
		fondo = Dibujo.parte(Enum.PartType.Block, V(ancho, 0.06, largo), base * CFrame.new(0, 0, -largo / 2), NEGRO, Enum.Material.SmoothPlastic, 0.45)
	end
	local llena = banda(est("Aviso", if gris then nil else tono), ancho, largo, 0, sombra, if gris then c[2] else nil)
	local late: ((number) -> ())? = nil
	if sombra then
		local lugares: { Vector3 } = {}
		local n = math.clamp(math.floor(largo / 14), 2, 5)
		for i = 1, n do
			table.insert(lugares, (base * CFrame.new(if i % 2 == 0 then ancho * 0.22 else -ancho * 0.22, 0, -largo * (i - 0.5) / n)).Position)
		end
		local picos, mueve = saltos(lugares, c)
		late = mueve
		for _, p in picos do
			table.insert(piezas, p)
		end
	end
	local t, corta = 0, false
	local function quita()
		if corta then
			return
		end
		corta = true
		for _, p in piezas do
			p:Destroy()
		end
		if fondo then
			fondo:Destroy()
		end
		llena.p:Destroy()
	end
	tiende(llena, base, 0, 0.1, 0.08, false)
	Pixel.animar(function(dt)
		t += dt
		if corta then
			return false
		end
		if t < aviso then
			tiende(llena, base, 0, largo * t / aviso, 0.08, false)
			if late then
				late(t)
			end
			local urge = t > aviso - 0.25 -- el último cuarto de segundo, la orilla en blanco
			for i = 1, 3 do
				piezas[i].Color = if urge then c[1] else orilla
			end
			return true
		end
		quita()
		alLlegar()
		return false
	end)
	return quita
end

-- ===== Lo que pide su guion (client/Jefes/JefeDios) =====
-- Lo que se mueve con él se lleva cuadro a cuadro con `poner` y se acaba con `quitar`; lo demás se borra solo. Aquí `tono` también puede ser
-- el de un jefe recordado (Config.Sellos).
export type Carga = { poner: (pos: Vector3, f: number) -> (), quitar: () -> () }
export type Hilo = { poner: (de: Vector3, a: Vector3, f: number) -> (), quitar: () -> () }
-- Luz que se junta: en la mano que aprieta la reliquia, en la estrella del pecho, en una media luna. `f`: de 0 a 1, qué tan llena.
function Divino.carga(tono: string): Carga
	local c = Pixel.tono(tono)
	local aqui, mide = LEJOS, 1
	local apaga = Vfx.dibujo(est("Carga", tono), aqui, 1, 60, {
		z = 1.5, brillo = 1, veces = 14, cabe = 0.7, color = tinte(tono),
		lleva = function()
			return aqui, mide, ARRIBA * -1
		end,
	})
	local reloj = 0
	return {
		poner = function(pos: Vector3, f: number)
			-- crece con `f` y, ya llena, late
			aqui, mide = pos, (4 + 10 * f) * (if f > 0.8 then 1 + 0.1 * math.sin(os.clock() * 36) else 1)
			if f > 0.5 and os.clock() - reloj > 0.3 then
				reloj = os.clock()
				Vfx.chispas(pos, ARRIBA, 2, 16 + 20 * f, 180, c[1], c[2])
			end
		end,
		quitar = function()
			apaga()
		end,
	}
end
-- Un hilo de luz de un lugar a otro: del dedo que señala al piso, de una media luna a donde empieza su rayo. `f`: 0 apenas se ve, 1 quema.
function Divino.hilo(tono: string): Hilo
	local c = Pixel.tono(tono)
	local sombra = tono == "ECLIPSE"
	local fuera = losa(Vector3.one, CFrame.new(LEJOS), if sombra then NEGRO else c[3], 0.4)
	local dentro = losa(Vector3.one, CFrame.new(LEJOS), c[1], 0.1)
	local nudo = losa(Vector3.one * 0.6, CFrame.new(LEJOS), c[2], 0) -- un cuadrito que corre por el hilo: se ve hacia dónde va
	local corre = 0
	return {
		poner = function(de: Vector3, a: Vector3, f: number)
			local l = (a - de).Magnitude
			if l > 0.1 then
				local g = 0.4 + 1.1 * f
				local cf = CFrame.lookAt(de, a)
				corre = (corre + 0.045 + 0.05 * f) % 1
				fuera.Size, fuera.CFrame, fuera.Transparency = V(g, g, l), cf * CFrame.new(0, 0, -l / 2), 0.55 - 0.4 * f
				dentro.Size, dentro.CFrame, dentro.Transparency = V(g * 0.4, g * 0.4, l), cf * CFrame.new(0, 0, -l / 2), 0.5 - 0.5 * f
				nudo.Size, nudo.CFrame = Vector3.one * (g * 1.8), cf * CFrame.new(0, 0, -l * corre)
			end
		end,
		quitar = function()
			fuera:Destroy()
			dentro:Destroy()
			nudo:Destroy()
		end,
	}
end
-- Un golpe seco suyo: una mano que cae, una reliquia que truena entre los dedos, la máscara que se estrella, el disco que se parte.
function Divino.toque(pos: Vector3, fuerza: number, tono: string)
	local c = Pixel.tono(tono)
	local tam = 7 + 12 * fuerza
	Vfx.dibujo(est("Laminas", tono), pos - ARRIBA * tam * 0.4, tam, 0.5, { z = 1, brillo = 1, cabe = 0.8, color = tinte(tono) })
	if fuerza > 0.45 then
		Vfx.dibujo(est("Sol", tono), pos, tam * 1.1, 0.4, { z = 0.5, brillo = 1, cabe = 0.8, color = tinte(tono) })
		Dibujo.sacudir(0.25 * fuerza, pos)
	end
	Vfx.chispas(pos, ARRIBA, math.floor(3 + 6 * fuerza), 30 + 30 * fuerza, 140, c[1], c[2])
	Vfx.alumbra(pos, 14 + 14 * fuerza, c[2], 2, 0.3)
end
-- Su voz: un canto grave que sale de la boca en aros y empuja el aire.
function Divino.voz(pos: Vector3, dir: Vector3, radio: number, tono: string)
	local va = if dir.Magnitude > 0.01 then dir.Unit else V(0, 0, 1)
	-- los aros salen hacia ARRIBA de su dibujo: se le da la vuelta para que vayan por delante
	local baja = (va - ARRIBA * 0.45).Unit -- desde su altura, hacia quien pelea
	Vfx.dibujo(est("Voz", tono), pos + baja * radio * 0.35, radio * 1.1, 0.8, { z = 0.5, brillo = 1, cabe = 0.35, color = tinte(tono), cae = -baja })
	Vfx.rachas(pos, va, 3, radio * 0.3, radio * 1.2, 30, Pixel.tono(tono)[2])
	Dibujo.sonido("hondo", pos, 0.8, 1)
end
-- Las lágrimas de su cara triste, mientras llora: caen de un ojo al piso y salpican. `f`: qué tanto llora.
function Divino.llora(tono: string): Carga
	local c = Pixel.tono(tono)
	local aqui, cuanto = LEJOS, 0
	local vivo, falta = true, 0
	Pixel.animar(function(dt)
		if not vivo then
			return false
		end
		falta -= dt
		if falta <= 0 and cuanto > 0.05 and aqui.Y < 1000 then
			falta = 0.42 - 0.22 * cuanto
			local de = aqui + V(azar:NextNumber(-0.6, 0.6), 0, azar:NextNumber(-0.6, 0.6))
			local piso = V(de.X, PISO, de.Z)
			local cae = math.clamp(math.sqrt(math.max(1, de.Y)) * 0.13, 0.3, 0.7)
			local t0 = os.clock()
			Vfx.dibujo(est("Lagrima", tono), de, 2.2, cae, {
				z = 0.8, brillo = 1, veces = 12, cabe = 0.5, color = tinte(tono),
				lleva = function()
					local q = math.min(1, (os.clock() - t0) / cae)
					return de:Lerp(piso, q * q), 3.5 + 2 * cuanto, ARRIBA * -1
				end,
			})
			task.delay(cae, function()
				if vivo then
					Vfx.chispas(piso, ARRIBA, 3, 18, 60, c[1], c[2])
					Vfx.piso(est("SolPiso", if tono == "ECLIPSE" then tono else "DIVINO"), piso, 1, 4.5, 0.35, tinte(tono) or BLANCO, { brillo = 1, suma = 0.2 })
				end
			end)
		end
		return true
	end)
	return {
		poner = function(pos: Vector3, f: number)
			aqui, cuanto = pos, f
		end,
		quitar = function()
			vivo = false
		end,
	}
end

-- ===== Lo que manda el servidor =====
-- Algo cae (o brota) en el cuadro ya marcado y llega justo al acabar `dur`. `que`: "bloque", "estrella" o "semilla".
-- `bajo`: es sombra, se salta: al caer se riega a ras del piso en vez de levantarse.
export type Cuadro = { pos: Vector3, medio: number, dur: number, que: string, color: string, bajo: boolean? }
function Divino.cuadro(d: Cuadro)
	local c, s = Pixel.tono(d.color), V(d.pos.X, 0, d.pos.Z)
	local sombra = d.bajo == true
	local tono = if sombra then "ECLIPSE" else "DIVINO"
	local cortado = false
	local id = 0
	id = apunta(function()
		vivos[id] = nil
		cortado = true
		return nil
	end)
	local function llega(f: () -> ())
		task.delay(d.dur, function()
			vivos[id] = nil
			if not cortado then
				f()
			end
		end)
	end
	if d.que == "bloque" then
		-- su sombra crece en el piso mientras baja
		local mancha = Dibujo.parte(Enum.PartType.Block, V(1, 0.05, 1), CFrame.new(s + ARRIBA * (PISO + 0.02)), NEGRO, Enum.Material.SmoothPlastic, 0.7)
		Dibujo.animar(mancha, d.dur, { Size = V(d.medio * 2, 0.05, d.medio * 2), Transparency = 0.25 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local CAE = math.min(0.32, d.dur * 0.5)
		task.delay(d.dur - CAE, function()
			if cortado then
				mancha:Destroy()
				return
			end
			local escala = d.medio * 2 / 8
			Vfx.lanza("BloqueSello", CFrame.new(s + ARRIBA * 52), CFrame.new(s + ARRIBA * PISO), escala, CAE, {
				color = c[2], tinte = if sombra then Color3.fromRGB(70, 50, 120) else nil, velo = if sombra then c[3] else c[2], claro = 0.8,
				estilo = Enum.EasingStyle.Quad, sentido = Enum.EasingDirection.In, queda = 0.08, sale = 0, -- lo reemplaza el que se queda, o sus pedazos
			})
			Vfx.raya(if sombra then "FxCintaEnergia" else "FxCintaHaz", s + ARRIBA * 54, s + ARRIBA * 3, d.medio * 1.6, c[2], CAE + 0.1, { entra = CAE * 0.8, veces = 2, corre = 4, brillo = 1.3, suma = 0.6 })
		end)
		llega(function()
			mancha:Destroy()
			if sombra then
				Vfx.dibujo("EstDiosSPicos", s + ARRIBA * 0.2, d.medio * 3.6, 0.6, { pie = true, z = 1, brillo = 1, cabe = 1.2 })
				Vfx.piso("EstDiosSSolPiso", s, d.medio * 0.6, d.medio * 1.9, 0.6, BLANCO, { brillo = 1, suma = 0 })
			else
				Vfx.dibujo("EstDiosLaminas", s + ARRIBA * 0.2, d.medio * 3.4, 0.55, { pie = true, z = 1.5, brillo = 1, cabe = 1.1 })
				Vfx.piso("EstDiosSolPiso", s, d.medio * 0.6, d.medio * 2.1, 0.45, BLANCO, { brillo = 1.1, suma = 0.3 })
				Vfx.vuelan({ "PedazoMarmol" }, s + ARRIBA * 2, 3, d.medio * 1.6, 0.4, 0.9, { piso = PISO, tinte = marmol() })
			end
			Vfx.polvo(s, 4, d.medio * 1.2, Color3.fromRGB(190, 184, 176))
			Vfx.alumbra(s + ARRIBA * 3, d.medio * 4, c[2], 2.4, 0.3)
			Dibujo.sacudir(0.5, s)
			Dibujo.sonido("losa", s, if sombra then 0.7 else 0.9, 1)
		end)
	elseif d.que == "estrella" then
		-- baja de lado, con su cola
		local VUELA = math.min(0.5, d.dur * 0.6)
		local de = s + V(azar:NextNumber(-1, 1) * 10, 44, 16)
		local hasta = s + ARRIBA * (if sombra then 1 else 2)
		task.delay(d.dur - VUELA, function()
			if cortado then
				return
			end
			local t0 = os.clock()
			Vfx.dibujo(est("Estrella", tono), de, 7, VUELA, {
				z = 0.6, brillo = 1, veces = 16, cabe = 0.7,
				lleva = function()
					local q = math.min(1, (os.clock() - t0) / VUELA)
					return de:Lerp(hasta, q), 7, (hasta - de).Unit
				end,
			})
		end)
		llega(function()
			if sombra then
				Vfx.piso("EstDiosSSolPiso", s, d.medio * 0.5, d.medio * 1.7, 0.8, BLANCO, { brillo = 1, suma = 0 })
				Vfx.dibujo("EstDiosSPicos", s + ARRIBA * 0.2, d.medio * 3, 0.5, { pie = true, z = 1, brillo = 1, cabe = 1 })
			else
				Vfx.dibujo("EstDiosSol", hasta + ARRIBA * 2, d.medio * 4.2, 0.45, { z = 1, brillo = 1, cabe = 1 })
				Vfx.piso("EstDiosSolPiso", s, d.medio * 0.5, d.medio * 1.6, 0.4, BLANCO, { brillo = 1.1, suma = 0.3 })
			end
			Vfx.chispas(hasta, ARRIBA, 4, 50, 120, c[1], c[2])
			Vfx.alumbra(hasta, d.medio * 5, c[2], 2, 0.25)
			Dibujo.sonido("magia", s, if sombra then 0.8 else 1.2, 0.7)
		end)
	else
		-- la semilla: raíces de jade que rompen el piso
		llega(function()
			Vfx.dibujo("EstDiosRaices", s + ARRIBA * 0.2, d.medio * 3, 0.7, { pie = true, z = 1.5, brillo = 1, cabe = 1.1, ritmo = 0.7 })
			Vfx.vuelan({ "PedazoMarmol" }, s + ARRIBA * 2, 3, d.medio * 1.4, 0.4, 0.9, { piso = PISO, tinte = marmol() })
			Vfx.polvo(s, 4, d.medio, Color3.fromRGB(170, 190, 176))
			Vfx.alumbra(s + ARRIBA * 3, d.medio * 4, c[2], 2, 0.4)
			Dibujo.sacudir(0.4, s)
			Dibujo.sonido("rocas", s, 1, 0.9)
		end)
	end
end

export type Rayo = { pos: Vector3, dir: Vector3, largo: number, ancho: number, aviso: number, tono: string, que: string, bajo: boolean? }

-- La firma: media plaza revienta. Las losas se encienden por franjas desde la raya de mármol hacia la orilla, y la última llega con el golpe.
local FRANJAS = 4
local function juicio(d: Rayo): () -> ()
	local c = Pixel.tono(d.tono)
	local sombra = d.bajo == true
	local base = CFrame.lookAlong(V(d.pos.X, PISO, d.pos.Z), d.dir)
	-- de qué lado queda la raya de mármol: del centro de la plaza
	local Z = Config.Atrio
	local centro = V((Z.x0 + Z.x1) / 2, PISO, (Z.z0 + Z.z1) / 2)
	local lado = if base:PointToObjectSpace(centro).X > 0 then 1 else -1 -- hacia la raya
	local paso = d.ancho / FRANJAS
	local franjas: { Banda } = {}
	for i = 1, FRANJAS do
		local b = banda(if sombra then "EstDiosSLosa" else "EstDiosLosa", paso, d.largo, if sombra then 0 else 0.25, sombra)
		tiende(b, base * CFrame.new(lado * (d.ancho / 2 - (i - 0.5) * paso), 0, 0), 0, d.largo, 0.06 + 0.01 * i, false)
		claro(b, 1)
		franjas[i] = b
	end
	local orilla = if sombra then c[3] else c[2]
	local piezas: { BasePart } = {
		losa(V(0.5, 0.2, d.largo), base * CFrame.new(-d.ancho / 2, 0.06, -d.largo / 2), orilla, 0),
		losa(V(0.5, 0.2, d.largo), base * CFrame.new(d.ancho / 2, 0.06, -d.largo / 2), orilla, 0),
		losa(V(d.ancho, 0.2, 0.5), base * CFrame.new(0, 0.06, 0), orilla, 0),
		losa(V(d.ancho, 0.2, 0.5), base * CFrame.new(0, 0.06, -d.largo), orilla, 0),
	}
	local late: ((number) -> ())? = nil
	-- dónde revienta: una rejilla de lugares en toda la mitad, un poco movidos
	local lugares: { Vector3 } = {}
	for fila = 1, 12 do
		for col = 1, 6 do
			local x = (col - 3.5) * d.ancho / 6 + (if fila % 2 == 0 then 3 else -3)
			table.insert(lugares, (base * CFrame.new(x, 0, -(fila - 0.5) * d.largo / 12 + azar:NextNumber(-3, 3))).Position)
		end
	end
	-- primero lo que queda delante de quien juega, de cerca a lejos
	local function ordena(lista: { Vector3 })
		local cam = workspace.CurrentCamera
		local o = ojo()
		local mira = if cam then cam.CFrame.LookVector else V(0, 0, -1)
		local function lejos(p: Vector3): number
			local va = p - o
			return va.Magnitude + (if va:Dot(mira) < 0 then 200 else 0)
		end
		table.sort(lista, function(a: Vector3, b: Vector3)
			return lejos(a) < lejos(b)
		end)
	end
	if sombra then
		local cerca = table.clone(lugares)
		ordena(cerca)
		local picos, mueve = saltos({ cerca[1], cerca[2], cerca[3], cerca[4], cerca[5], cerca[6], cerca[7], cerca[8] }, c)
		late = mueve
		for _, p in picos do
			table.insert(piezas, p)
		end
	end
	local t, corta = 0, false
	local function quita()
		if corta then
			return
		end
		corta = true
		for _, p in piezas do
			p:Destroy()
		end
		for _, b in franjas do
			b.p:Destroy()
		end
	end
	local function revienta()
		local o = ojo()
		ordena(lugares)
		local raya = base * CFrame.new(lado * d.ancho / 2, 0, 0)
		if sombra then
			-- oleaje de picos bajos: brota primero junto a la raya
			local n = 0
			for _, s in lugares do
				if n >= 16 then
					break
				end
				if (s - o).Magnitude > 6 then
					n += 1
					local espejo = n % 2 == 0
					local lejos = math.abs(raya:PointToObjectSpace(s).X)
					task.delay(lejos / d.ancho * 0.14, function()
						Vfx.dibujo("EstDiosSPicos", s + ARRIBA * 0.1, 26, 0.5, { pie = true, z = 0.5, brillo = 1, cabe = 1.6, espejo = espejo })
					end)
				end
			end
			for i = 1, 4 do
				Vfx.piso("EstDiosSSolPiso", lugares[i + 1], 3, 9, 0.5, BLANCO, { brillo = 1, suma = 0 })
			end
			local tinta = Dibujo.parte(Enum.PartType.Block, V(d.ancho, 0.08, d.largo), base * CFrame.new(0, 0.04, -d.largo / 2), NEGRO, Enum.Material.SmoothPlastic, 0.2)
			Dibujo.desvanecer(tinta, 0.5)
			Dibujo.sonido("hondo", o, 0.7, 1)
		else
			-- bosque de columnas: de estampa las de cerca (a quien juega no le caen encima de la cámara), esculpidas las de más lejos
			local n, m = 0, 0
			for _, s in lugares do
				local lejos = (s - o).Magnitude
				if n < 16 and lejos > 8 then
					n += 1
					Vfx.dibujo("EstDiosColumna", s + ARRIBA * 0.1, 17, 0.5, { pie = true, z = 0.5, brillo = 1, cabe = sitio(s, 1.5), espejo = n % 2 == 0 })
				elseif m < 8 and lejos > 8 then
					m += 1
					Vfx.brota("ColumnaSol", CFrame.new(s), 1, { entra = 0.1, queda = 0.2, calor = 0.2, sale = "apaga", color = c[2] })
				end
			end
			for i = 1, 5 do
				Vfx.piso("EstDiosSolPiso", lugares[i], 3, 10, 0.45, BLANCO, { brillo = 1.1, suma = 0.3 })
			end
			-- el muro de oro en la raya
			local muro = banda("EstDiosBanda", 11, d.largo, 3, false)
			tiende(muro, raya, 0, d.largo, 5.5, true)
			Dibujo.durante(0.5, function(f)
				claro(muro, f * f)
			end)
			task.delay(0.55, function()
				muro.p:Destroy()
			end)
			local luz = losa(V(d.ancho, 0.1, d.largo), base * CFrame.new(0, 0.1, -d.largo / 2), c[3], 0.5)
			Dibujo.desvanecer(luz, 0.35)
			Dibujo.sonido("cielo", o, 0.9, 1)
		end
		Vfx.alumbra(lugares[1] + ARRIBA * 6, 60, c[2], 3, 0.35)
		Dibujo.sacudir(0.9, lugares[1])
		Dibujo.sonido("retumbo", o, if sombra then 0.7 else 1, 1)
	end
	Pixel.animar(function(dt)
		t += dt
		if corta then
			return false
		end
		if t < d.aviso then
			-- cada franja se enciende a su turno; la última, con el golpe
			local f = t / d.aviso * FRANJAS
			for i, b in franjas do
				local q = math.clamp(f - (i - 1), 0, 1)
				claro(b, 1 - q * (if t > d.aviso - 0.2 then 1 else 0.75))
			end
			if late then
				late(t)
			end
			local urge = t > d.aviso - 0.25
			for i = 1, 4 do
				piezas[i].Color = if urge then c[1] else orilla
			end
			return true
		end
		quita()
		revienta()
		return false
	end)
	return quita
end

-- Lo que revienta en cada carril al acabar su aviso.
local function espada(d: Rayo, base: CFrame, c: Pixel.Colores, sombra: boolean)
	local n = math.max(2, math.floor(d.largo / 15 + 0.5))
	local cam = workspace.CurrentCamera
	local avanza = cam ~= nil and cam.CFrame.RightVector:Dot(d.dir) < 0 -- las hojas se inclinan hacia donde corre el corte
	for i = 1, n do
		local s = (base * CFrame.new(0, 0, -d.largo * (i - 0.5) / n)).Position
		task.delay((i - 1) * 0.015, function() -- el corte corre de punta a punta en un parpadeo
			Vfx.dibujo(est("Filo", d.tono), s + ARRIBA * 0.1, if sombra then 17 else 18, 0.45, { pie = true, z = 0.5, brillo = 1, cabe = if sombra then 1.3 else sitio(s, 1.3), espejo = avanza })
		end)
	end
	-- la herida encendida que deja en las losas
	local herida = banda(est("Herida", d.tono), 3.2, d.largo, 0, sombra)
	tiende(herida, base, 0, d.largo, 0.1, false)
	Dibujo.durante(1.1, function(f)
		claro(herida, f * f)
	end)
	task.delay(1.15, function()
		herida.p:Destroy()
	end)
	local medio = (base * CFrame.new(0, 3, -d.largo / 2)).Position
	Vfx.alumbra(medio, d.largo * 0.6, c[2], 2.4, 0.25)
	Dibujo.sonido("acero", medio, if sombra then 0.7 else 1.1, 0.8)
end

local function palmada(d: Rayo, base: CFrame, c: Pixel.Colores, sombra: boolean)
	local medio = (base * CFrame.new(0, 0, -d.largo / 2)).Position
	local alto = if sombra then 1.2 else 0
	if sombra then -- nada alto: se riega en picos y en un charco
		Vfx.dibujo("EstDiosSPicos", medio + ARRIBA * 0.1, 24, 0.5, { pie = true, z = 0.5, brillo = 1, cabe = 1.3 })
		Vfx.piso("EstDiosSSolPiso", medio, 3, 9, 0.5, BLANCO, { brillo = 1, suma = 0 })
	else
		Vfx.dibujo("EstDiosLaminas", medio + ARRIBA * 0.2, 16, 0.5, { pie = true, z = 1, brillo = 1, cabe = 1.1 })
		Vfx.dibujo("EstDiosSol", medio + ARRIBA * 6, 16, 0.4, { z = 0.5, brillo = 1, cabe = 1 })
	end
	local lado = derecha(d.dir)
	for _, s in { -1, 1 } do -- el aire sale disparado por los lados
		Vfx.rachas(medio + ARRIBA * (2 + alto), lado * s, 3, 4, 46, 20, c[2])
		Vfx.chispas(medio + ARRIBA * (2 + alto), lado * s, 4, 60, 30, c[1], c[2])
	end
	Vfx.polvo(medio, 5, 5, Color3.fromRGB(196, 190, 182))
	Vfx.alumbra(medio + ARRIBA * 4, 30, c[2], 2.4, 0.25)
	Dibujo.sacudir(0.6, medio)
	Dibujo.sonido("choque", medio, if sombra then 0.7 else 0.95, 1)
end
-- Las dos palmas se ven venir desde las puntas del carril durante el aviso y se cierran justo al golpe.
local function palmas(d: Rayo, base: CFrame, c: Pixel.Colores, sombra: boolean): () -> ()
	local manos = { Vfx.cuerpo("ManoLuz", if sombra then c[3] else c[2]), Vfx.cuerpo("ManoLuz", if sombra then c[3] else c[2]) }
	for _, m in manos do
		if sombra then
			Vfx.pinta(m, c[1], c[3], NEGRO, NEGRO)
		else
			Vfx.pinta(m, c[1], c[2], c[3], c[4])
		end
	end
	local t, vivo = 0, true
	local escala = if sombra then 0.7 else 0.9
	Pixel.animar(function(dt)
		t += dt
		if not vivo then
			return false
		end
		local f = math.clamp(t / d.aviso, 0, 1)
		-- se abren despacio y se cierran de golpe al final
		local abre = if f < 0.8 then 1 + 0.25 * math.sin(f / 0.8 * math.pi) else 1 - ((f - 0.8) / 0.2) ^ 2 * 0.97
		for i, m in manos do
			local s = if i == 1 then 1 else -1
			local z = -d.largo / 2 + s * d.largo / 2 * abre
			local cf = base * CFrame.new(0, 0.2, z) * A(0, if s > 0 then math.pi else 0, 0)
			if sombra then -- acostadas, a ras del piso
				cf = cf * CFrame.new(0, 1, 0) * A(-math.pi / 2, 0, 0) * CFrame.new(0, -6 * escala, 0)
			end
			Vfx.colocar(m, cf, V(escala, escala, escala * 2.2)) -- gordas: de canto también se ven
		end
		return true
	end)
	return function()
		vivo = false
		for _, m in manos do
			Vfx.quita(m)
		end
	end
end

local function lazo(d: Rayo, base: CFrame, c: Pixel.Colores, sombra: boolean)
	local alto = if sombra then 1 else 3
	local de, a = (base * CFrame.new(0, alto, 0)).Position, (base * CFrame.new(0, alto, -d.largo)).Position
	Vfx.raya(if sombra then "FxCintaEnergia" else "FxCintaHaz", de, a, if sombra then 3 else 6, c[2], 0.3, { entra = 0.05, veces = math.max(1, d.largo / 12), corre = 5, brillo = if sombra then 1.2 else 1.5, suma = 0.7, w0 = 1 })
	local nucleo = losa(V(0.7, 0.7, d.largo), CFrame.lookAt(de, a) * CFrame.new(0, 0, -d.largo / 2), c[1], 0)
	Dibujo.desvanecer(nucleo, 0.3, { Size = V(0.1, 0.1, d.largo) })
	local medio = de:Lerp(a, 0.5)
	Vfx.dibujo(if sombra then "EstDiosSPicos" else "EstDiosSol", if sombra then V(medio.X, 0.4, medio.Z) else medio, if sombra then 16 else 11, 0.4, { pie = sombra, z = 0.5, brillo = 1, cabe = 0.9 })
	Vfx.chispas(de, ARRIBA, 3, 40, 100, c[1], c[2])
	Vfx.chispas(a, ARRIBA, 3, 40, 100, c[1], c[2])
	Dibujo.sonido("tajo", medio, if sombra then 0.8 else 1.3, 0.6)
end

-- Algo que cruza el carril de punta a punta: la saeta, lo que dispara un sello.
local function cruza(d: Rayo, base: CFrame, c: Pixel.Colores, sombra: boolean, tam: number, dura: number)
	local alto = if sombra then 1.3 else 3.5
	local de, a = (base * CFrame.new(0, alto, 0)).Position, (base * CFrame.new(0, alto, -d.largo)).Position
	local t0 = os.clock()
	local id = 0
	local apaga = Vfx.dibujo(est("Saeta", d.tono), de, tam, dura, {
		z = 0.5, brillo = 1, veces = 16, cabe = 1, color = tinte(d.tono),
		lleva = function()
			return de:Lerp(a, math.min(1, (os.clock() - t0) / dura)), tam, d.dir
		end,
	})
	id = apunta(function()
		vivos[id] = nil
		apaga()
		return de:Lerp(a, math.min(1, (os.clock() - t0) / dura))
	end)
	task.delay(dura, function()
		vivos[id] = nil
	end)
	Vfx.raya(if sombra then "FxCintaEnergia" else "FxCintaHaz", de, a, tam * 0.5, c[2], dura + 0.15, { entra = dura, veces = math.max(1, d.largo / 14), corre = 5, brillo = 1.3, suma = 0.6 })
	Vfx.alumbra(de:Lerp(a, 0.5), d.largo * 0.5, c[2], 2, dura + 0.1)
end

-- Una franja recta avisa `aviso` segundos y revienta. `que`: "espada", "saeta", "mano", "juicio" (media plaza), "lazo" o "sello".
-- `bajo`: es sombra, se salta. Contesta cómo borrar el aviso si lo cortan.
function Divino.rayo(d: Rayo): () -> ()
	if d.que == "juicio" then
		return juicio(d)
	end
	local c = Pixel.tono(d.tono)
	local sombra = d.bajo == true
	local base = CFrame.lookAlong(V(d.pos.X, PISO, d.pos.Z), d.dir)
	local otros: (() -> ())? = nil
	local hilo: Hilo? = nil
	if d.que == "mano" then
		otros = palmas(d, base, c, sombra)
	elseif d.que == "lazo" then
		-- el hilo que une las estrellas, cada vez más tenso
		local h = Divino.hilo(d.tono)
		local alto = if sombra then 1 else 3
		local t0 = os.clock()
		hilo = h
		Pixel.animar(function()
			if hilo == nil then
				return false
			end
			h.poner((base * CFrame.new(0, alto, 0)).Position, (base * CFrame.new(0, alto, -d.largo)).Position, math.min(1, (os.clock() - t0) / d.aviso))
			return true
		end)
	end
	local function limpia()
		if otros then
			otros()
			otros = nil
		end
		if hilo then
			hilo.quitar()
			hilo = nil
		end
	end
	local quita = carril(base, d.largo, d.ancho, d.aviso, d.tono, sombra, function()
		if d.que == "mano" then
			task.delay(0.12, limpia)
			palmada(d, base, c, sombra)
			return
		end
		limpia()
		if d.que == "espada" then
			espada(d, base, c, sombra)
		elseif d.que == "lazo" then
			lazo(d, base, c, sombra)
		elseif d.que == "sello" then
			-- lo que dispara un pedestal: el mismo dibujo gris teñido de su jefe, con el corazón blanco
			local muro = banda("EstDiosGBanda", 6, d.largo, 4, true, c[3])
			tiende(muro, base, 0, d.largo, 3.2, true)
			local nucleo = losa(V(0.9, 0.9, d.largo), base * CFrame.new(0, 3.2, -d.largo / 2), BLANCO, 0)
			Dibujo.desvanecer(nucleo, 0.4, { Size = V(0.1, 0.1, d.largo) })
			Dibujo.durante(0.45, function(f)
				claro(muro, f * f)
			end)
			task.delay(0.5, function()
				muro.p:Destroy()
			end)
			cruza(d, base, c, false, 10, 0.3)
			Dibujo.sonido("magia", ojo(), 0.9, 0.7)
		else
			cruza(d, base, c, sombra, if sombra then 7 else 9, 0.22)
			Dibujo.sonido("tajo", d.pos, if sombra then 0.8 else 1.2, 0.6)
		end
	end)
	return function()
		quita()
		limpia()
	end
end

-- Lo que revienta en una zona ya marcada (Pixel.zona), al acabar `dur`. `que`: "corona".
function Divino.zona(d: { forma: Formas.Forma, dur: number, tono: string?, que: string })
	local c, f = Pixel.tono(d.tono), d.forma
	local radio = f.r1 or 20
	local s = V(f.pos.X, 0, f.pos.Z)
	task.delay(d.dur, function()
		-- el sol escalonado se abre en el piso y sube
		Vfx.piso("EstDiosSolPiso", s, radio * 0.3, radio * 1.15, 0.7, BLANCO, { brillo = 1.1, suma = 0.3, gira = 0.5, entra = 0.3 })
		Vfx.dibujo("EstDiosSol", s + ARRIBA * 9, radio * 1.3, 0.6, { z = 2, brillo = 1, cabe = 1.6 })
		local n = 7
		for i = 1, n do
			local a = i / n * math.pi * 2 + 0.3
			local lugar = s + V(math.cos(a), 0, math.sin(a)) * radio * 0.72
			Vfx.dibujo("EstDiosColumna", lugar + ARRIBA * 0.1, 15, 0.5, { pie = true, z = 0.5, brillo = 1, cabe = sitio(lugar, 1.4), espejo = i % 2 == 0 })
		end
		Vfx.alumbra(s + ARRIBA * 8, radio * 3, c[2], 3, 0.4)
		Dibujo.sacudir(0.7, s)
		Dibujo.sonido("cielo", s, 1, 1)
	end)
end

-- Rayos que giran como aspas (los datos de Tacticas.aspas). De regreso, si van bajos, se vuelven de sombra.
export type Aspa = { a: number, vel: number, tramos: { { number } }, alto: number, tono: string }
export type Aspas = { pos: Vector3, dir: Vector3, aspas: { Aspa }, aviso: number, dura: number, regreso: Formas.Regreso? }
local ANCHO_ASPA = 3.8
type Tramo = { x: Aspa, s: { number }, piso: Banda, muro: Banda, pisoS: Banda?, muroS: Banda?, engranes: { { Vfx.Trozo } } }
function Divino.aspas(d: Aspas)
	local regreso = d.regreso
	local cambia = regreso ~= nil and regreso.bajo == true
	local rueda = #d.aspas == 5 -- la rueda del Autómata: falta el sexto rayo, y ahí se cabe
	local tramos: { Tramo } = {}
	for _, x in d.aspas do
		local sombra = x.alto < 5
		local c = Pixel.tono(x.tono)
		for _, s in x.tramos do
			local largo = s[2] - s[1]
			local tr: Tramo = {
				x = x, s = s,
				piso = banda(est("Aviso", x.tono), ANCHO_ASPA, largo, 0, sombra),
				muro = banda(est("Banda", x.tono), if sombra then 2.2 else 6, largo, if sombra then 1.5 else 3, sombra),
				engranes = {},
			}
			claro(tr.muro, 1)
			if cambia and not sombra then
				local pisoS, muroS = banda("EstDiosSAviso", ANCHO_ASPA, largo, 0, true), banda("EstDiosSBanda", 2.2, largo, 1.5, true)
				claro(pisoS, 1)
				claro(muroS, 1)
				tr.pisoS, tr.muroS = pisoS, muroS
			end
			if rueda and not sombra then
				for _ = 1, 2 do
					local e = Vfx.cuerpo("RayoEngrane", c[2])
					Vfx.pinta(e, c[1], c[2], c[3], c[4])
					Vfx.colocar(e, CFrame.new(LEJOS), Vector3.one)
					table.insert(tr.engranes, e)
				end
			end
			table.insert(tramos, tr)
		end
	end
	-- el sol del hueco: camina con el lugar donde falta el rayo
	local sol: BasePart? = nil
	if rueda then
		sol = (Vfx.disco("EstDiosSolPiso", 7, BLANCO, 1.1, 0.3))
	end
	local base = CFrame.lookAlong(V(d.pos.X, PISO, d.pos.Z), d.dir)
	local t = -d.aviso
	local id = 0
	local chispa = 0
	local function acaba(): Vector3?
		vivos[id] = nil
		t = math.huge
		for _, r in tramos do
			r.piso.p:Destroy()
			r.muro.p:Destroy()
			if r.pisoS then
				r.pisoS.p:Destroy()
			end
			if r.muroS then
				r.muroS.p:Destroy()
			end
			for _, e in r.engranes do
				Vfx.quita(e)
			end
		end
		if sol then
			sol:Destroy()
		end
		return nil
	end
	id = apunta(acaba)
	local vel0 = d.aspas[1].vel
	Pixel.animar(function(dt)
		if t == math.huge then
			return false
		end
		t += dt
		if t >= d.dura then
			acaba()
			return false
		end
		local ya = math.max(0, t)
		local vuelve = regreso ~= nil and cambia and t > regreso.en
		local parado = regreso ~= nil and t > regreso.en and t < regreso.en + regreso.para
		chispa += dt
		local suelta = chispa > 0.2
		if suelta then
			chispa = 0
		end
		for i, r in tramos do
			local x = r.x
			local giro = base * A(0, math.rad(Formas.aspa(x.a, x.vel, ya, regreso)), 0)
			local sombra = x.alto < 5
			local c = Pixel.tono(if vuelve then "ECLIPSE" else x.tono)
			local s1, s2 = r.s[1], r.s[2]
			if t < 0 then
				-- el aviso: la franja del piso se llena hacia afuera y llega a la punta justo cuando empiezan a girar
				tiende(r.piso, giro, s1, s1 + (s2 - s1) * (1 + t / d.aviso), 0.06, false)
			else
				local muro, piso = r.muro, r.piso
				if vuelve and r.muroS and r.pisoS then
					claro(muro, 1)
					claro(piso, 1)
					muro, piso = r.muroS, r.pisoS
					sombra = true
				end
				local alto = if sombra then 2.2 else 6
				-- al pararse antes de volver, el muro se hunde y parpadea
				local hunde = if parado and regreso then math.clamp((t - regreso.en) / regreso.para, 0, 1) else 0
				tiende(piso, giro, s1, s2, 0.06, false)
				tiende(muro, giro, s1, s2, alto / 2 * (1 - hunde * 0.8), true)
				claro(piso, 0)
				claro(muro, if parado then 0.2 + 0.6 * hunde else if t < 0.12 then 1 - t / 0.12 else 0)
				for k, e in r.engranes do
					if vuelve or parado then
						Vfx.colocar(e, CFrame.new(LEJOS), Vector3.one)
					else
						-- los engranes corren hacia afuera, uno detrás del otro
						local f = (ya * 0.55 + k * 0.5 + i * 0.13) % 1
						Vfx.colocar(e, giro * CFrame.new(0, 3, -(s1 + 6 + (s2 - s1 - 12) * f)), V(1.7, 1.7, 1.2))
					end
				end
				if suelta and (i + math.floor(ya * 5)) % 3 == 0 then
					local punta = (giro * CFrame.new(0, if sombra then 0.6 else 3, -s2)).Position
					Vfx.chispas(punta, ARRIBA, 2, if sombra then 14 else 34, 80, c[1], c[2])
				end
			end
		end
		if sol then
			-- el hueco está donde iría el sexto rayo (a 0 grados de su frente)
			local hueco = base * A(0, math.rad(Formas.aspa(0, vel0, ya, regreso)), 0) * CFrame.new(0, 0.12, -30) * A(0, ya * 0.8, 0)
			sol.CFrame = hueco -- de oro también cuando vuelven en sombra: ahí se sigue cabiendo
		end
		return true
	end)
	Dibujo.sonido("campana", d.pos, 0.7, 0.8)
end

-- Las máscaras que abren los ojos: a quien las esté viendo entonces, durante `ve` segundos, lo marcan.
export type Rostro = { pos: Vector3, dir: Vector3, aviso: number, tono: string }
local ALTO_MASCARA = 12 -- el cuadro entero; lo pintado mide unos 11
function Divino.mirada(d: { rostros: { Rostro }, ve: number })
	local ultimo = 0
	for _, r in d.rostros do
		ultimo = math.max(ultimo, r.aviso)
	end
	Cine.oscurecer(d.rostros[1].pos, if #d.rostros > 1 then Color3.fromRGB(168, 150, 216) else Color3.fromRGB(196, 178, 214), ultimo + d.ve) -- sólo se ve bien la máscara
	for _, r in d.rostros do
		local c = Pixel.tono(r.tono)
		local sombra = r.tono == "ECLIPSE"
		local centro = V(r.pos.X, PISO + ALTO_MASCARA / 2 + 2.5, r.pos.Z)
		local ojos = centro - ARRIBA * 0.4
		local vivo = true
		local id = 0
		local apaga = Vfx.dibujo(est("Mascara", r.tono), centro, ALTO_MASCARA, r.aviso + 0.05, { z = 0, brillo = 1, cabe = 1.6, ritmo = 0.55 })
		id = apunta(function()
			vivos[id] = nil
			vivo = false
			apaga()
			return centro
		end)
		-- la rendija de luz late cada vez más rápido
		local t, falta = 0, r.aviso * 0.35
		Pixel.animar(function(dt)
			t += dt
			if not vivo or t >= r.aviso then
				return false
			end
			falta -= dt
			if falta <= 0 then
				falta = math.max(0.1, 0.5 * (1 - t / r.aviso))
				Vfx.estrella(ojos + (ojo() - ojos).Unit * 1.5, 3 + 4 * t / r.aviso, c[1], 0.12, 0)
				Dibujo.sonido("latido", centro, 1 + t / r.aviso, 0.5)
			end
			return true
		end)
		task.delay(r.aviso, function()
			if not vivo then
				return
			end
			apaga()
			apaga = Vfx.dibujo(est("MascaraAbre", r.tono), centro, ALTO_MASCARA, d.ve + 0.35, { z = 0, brillo = 1, cabe = 1.6, ritmo = 0.8 })
			-- de cada ojo sale un chorro de luz: se clava en quien la está viendo, y a quien le dio la espalda le pasa por los lados
			local suelo = est("SolPiso", if sombra then "ECLIPSE" else "DIVINO")
			Vfx.piso(suelo, r.pos, 4, 16, 0.5, BLANCO, { brillo = 1.1, suma = if sombra then 0 else 0.3 })
			local cuerpo = Players.LocalPlayer and Players.LocalPlayer.Character
			local raiz = cuerpo and cuerpo:FindFirstChild("HumanoidRootPart")
			if raiz and raiz:IsA("BasePart") then
				local yo = raiz.Position
				local va = V(r.pos.X - yo.X, 0, r.pos.Z - yo.Z)
				if va.Magnitude > 1 and va.Magnitude < 120 then
					local hacia = va.Unit
					local ve = V(raiz.CFrame.LookVector.X, 0, raiz.CFrame.LookVector.Z):Dot(hacia) > 0.25
					local lado = V(-hacia.Z, 0, hacia.X)
					for _, s in { -1, 1 } do
						local de = ojos + lado * s * 2.2 - hacia * 1.5
						local a = if ve then yo + lado * s * 0.8 else V(yo.X, 0.6, yo.Z) + lado * s * 9 - hacia * 10
						Vfx.raya(if sombra then "FxCintaEnergia" else "FxCintaHaz", de, a, 3.4, c[2], d.ve + 0.15, { entra = 0.07, veces = 3, corre = 6, brillo = 1.5, suma = 0.6, w0 = 1.2 })
						Vfx.raya("FxCintaHaz", de, a, 1.1, c[1], d.ve + 0.05, { entra = 0.07, veces = 2, corre = 8, brillo = 1.8, suma = 0.8, w0 = 0.6 })
						Vfx.chispas(a, hacia, 4, 40, 70, c[1], c[2])
					end
					Vfx.piso(suelo, V(yo.X, 0, yo.Z) - hacia * (if ve then 0 else 10), 3, if ve then 11 else 8, 0.5, BLANCO, { brillo = 1.2, suma = if sombra then 0 else 0.3 })
				end
			end
			Vfx.alumbra(centro, 60, c[2], 3.5, 0.4)
			Dibujo.sonido("angel", centro, if sombra then 0.7 else 1, 0.9)
		end)
		task.delay(r.aviso + d.ve + 0.35, function()
			vivos[id] = nil
		end)
	end
end

-- El cristal maduró: hebras de jade que se le meten al pecho.
function Divino.cura(d: { pos: Vector3, raiz: BasePart?, tono: string })
	local c, a = Pixel.tono(d.tono), d.raiz
	if a and a.Parent then
		local pecho = a.Position + ARRIBA * 2
		for i = 1, 3 do
			local de = d.pos + V((i - 2) * 2.5, 4 + i * 3, 0)
			Vfx.raya("FxCintaEnergia", de, pecho, 2.2, c[2], 0.9, { entra = 0.25 + 0.12 * i, veces = 3, corre = 4, brillo = 1.5, suma = 0.7 })
		end
		local hasta = os.clock() + 1
		Vfx.dibujo("EstDiosGCarga", pecho, 9, 1, { z = 2, brillo = 1, veces = 14, cabe = 0.8, color = c[2], sigue = function()
			return if a.Parent and os.clock() < hasta then a.Position + ARRIBA * 2 else pecho
		end })
		Vfx.alumbra(pecho, 30, c[2], 2.5, 0.9)
	end
	Vfx.dibujo("EstDiosGSol", d.pos + ARRIBA * 6, 14, 0.5, { z = 1, brillo = 1, cabe = 0.9, color = c[2] })
	Dibujo.sonido("encanto", d.pos, 1, 1)
end

-- ===== Lo que planta en la plaza ===== : bloques y cristales son piezas del servidor (chocan igual para todos); aquí se visten.
type Vestida = { trozos: { Vfx.Trozo }, que: string, cf: CFrame, grietas: { BasePart }, rayo: { BasePart }, vivo: boolean, lazo: RBXScriptConnection? }
local vestidas: { [Instance]: Vestida } = {}
local DURA_BLOQUE, MADURA, LATE = 13, 9, 1.5
-- Una grieta: tres trazos negros quebrados pegados a una cara.
local function grieta(x: Vestida, cara: number, alto: number, medio: number)
	local giro = x.cf * A(0, cara * math.pi / 2, 0)
	local y = alto * azar:NextNumber(0.25, 0.8)
	local u = azar:NextNumber(-medio * 0.5, medio * 0.5)
	for i = 1, 3 do
		local largo = alto * azar:NextNumber(0.12, 0.22)
		local p = Dibujo.parte(Enum.PartType.Block, V(0.3, largo, 0.12), giro * CFrame.new(u, y, -medio - 0.05) * A(0, 0, (i - 2) * 0.7), NEGRO, Enum.Material.SmoothPlastic, 0)
		y -= largo * 0.7
		u += (i - 2) * 0.5
		table.insert(x.grietas, p)
	end
end
local function vestir(p: Instance)
	local que = p:GetAttribute("Planta")
	if type(que) ~= "string" or not p:IsA("BasePart") or vestidas[p] then
		return
	end
	local pie = p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)
	local cristal = que == "CristalJadeDios"
	local c = Pixel.tono(if cristal then "JADE" else "DIVINO")
	local x: Vestida = { trozos = {}, que = que, cf = pie, grietas = {}, rayo = {}, vivo = true, lazo = nil }
	vestidas[p] = x
	if not Vfx.hay(que) then
		return
	end
	Paisaje.ocultar(p, true)
	local medio, alto = math.max(p.Size.X, p.Size.Z) / 2, p.Size.Y
	if not cristal then
		-- el bloque: llega entero y se agrieta al final de su tiempo
		x.trozos = Vfx.brota(que, pie, 1, { entra = 0.1, queda = 60, calor = 0.3, color = c[2] })
		for i, cuando in { 0.62, 0.74, 0.84, 0.92 } do
			task.delay(DURA_BLOQUE * cuando, function()
				if x.vivo then
					grieta(x, i, alto, medio)
					Pixel.cubos(pie.Position + ARRIBA * alto * 0.6, 3, Pixel.tono("ARENA"), 8, 0.5, 0.6)
				end
			end)
		end
		return
	end
	-- el cristal: crece hasta madurar, late verde y se raja según lo que le quede; su rayo se ve desde cualquier lado de la plaza y engorda
	-- conforme madura
	x.trozos = Vfx.cuerpo(que, c[2])
	local RAYO = 70
	local fuera, dentro = losa(V(1, RAYO, 1), pie * CFrame.new(0, RAYO / 2, 0), c[3], 0.72), losa(V(0.6, RAYO, 0.6), pie * CFrame.new(0, RAYO / 2, 0), c[1], 0.3)
	x.rayo = { fuera, dentro }
	local t, late = 0, 0
	local entero = 1
	x.lazo = p:GetAttributeChangedSignal("Entero"):Connect(function()
		local queda = p:GetAttribute("Entero")
		if type(queda) == "number" and queda < entero - 0.01 then
			-- cada cuarto que pierde, una grieta más
			for _ = math.floor((1 - entero) * 4) + 1, math.floor((1 - queda) * 4) do
				grieta(x, #x.grietas // 3, alto * math.clamp(t / MADURA, 0.4, 1), medio * 0.35)
			end
			entero = queda
			Pixel.cubos(pie.Position + ARRIBA * 4, 4, c, 16, 0.5, 0.5)
			Vfx.chispas(pie.Position + ARRIBA * 4, ARRIBA, 3, 30, 120, c[1], c[2])
		end
	end)
	Pixel.animar(function(dt)
		if not x.vivo then
			return false
		end
		t += dt
		late += dt
		local crece = 0.4 + 0.6 * math.clamp(t / MADURA, 0, 1)
		local pulso = if late < 0.25 then 1 + 0.06 * math.sin(late / 0.25 * math.pi) else 1
		Vfx.colocar(x.trozos, pie, V(crece * pulso, crece, crece * pulso))
		local gordo = (1.6 + 3 * math.clamp(t / MADURA, 0, 1)) * (if late < 0.25 then 1.5 else 1) * math.min(1, t * 5)
		fuera.Size, dentro.Size = V(gordo, RAYO, gordo), V(gordo * 0.35, RAYO, gordo * 0.35)
		if late >= LATE then
			late = 0
			local s = pie.Position + ARRIBA * alto * crece * 0.5
			Vfx.halo(s, 9 + 6 * crece, c[2], 0.35, 1.2)
			Vfx.alumbra(s, 22, c[2], 2, 0.35)
			Vfx.chispas(s, ARRIBA, 2, 20, 180, c[1], c[2])
		end
		return true
	end)
end
local function desvestir(p: Instance)
	local x = vestidas[p]
	if not x then
		return
	end
	vestidas[p] = nil
	x.vivo = false
	if x.lazo then
		x.lazo:Disconnect()
	end
	Vfx.quita(x.trozos)
	for _, g in x.grietas do
		g:Destroy()
	end
	for _, r in x.rayo do
		Dibujo.animar(r, 0.25, { Size = V(0.1, r.Size.Y, 0.1), Transparency = 1 })
		Dibujo.luego(0.25, r, 0.05)
	end
	local s = x.cf.Position
	if x.que == "CristalJadeDios" then
		local c = Pixel.tono("JADE")
		Pixel.cubos(s + ARRIBA * 5, 12, c, 26, 0.9, 0.8)
		Vfx.dibujo("EstDiosGSol", s + ARRIBA * 5, 14, 0.45, { z = 1, brillo = 1, cabe = 0.9, color = c[2] })
		Dibujo.sonido("hielo", s, 1, 0.8)
	else
		Vfx.brota("BloqueRoto", x.cf, 1, { entra = 0.05, queda = 0.5, calor = 0, sale = "hunde" })
		Vfx.vuelan({ "PedazoMarmol" }, s + ARRIBA * 4, 4, 6, 0.45, 1, { piso = PISO, tinte = marmol() })
		Vfx.dibujo("EstDiosLaminas", s + ARRIBA * 0.2, 16, 0.55, { pie = true, z = 1.5, brillo = 1, cabe = 1 })
		Vfx.polvo(s, 4, 5, Color3.fromRGB(196, 190, 182))
		Dibujo.sonido("rocas", s, 1, 0.8)
	end
end

-- Lo que venía en camino se deshace en láminas y humo.
function Divino.corta()
	local n = 0
	for _, deshace in table.clone(vivos) do
		local donde = deshace()
		if donde and n < 4 then
			n += 1
			Vfx.dibujo("EstDiosLaminas", donde - ARRIBA * 4, 12, 0.5, { z = 1, brillo = 1, cabe = 0.9 })
			Vfx.vaho(donde, 4, 3, 0.6, Color3.fromRGB(90, 70, 50), Color3.fromRGB(255, 224, 138), 0.2, 1)
		end
	end
end

function Divino.iniciar()
	local mapa = workspace:WaitForChild("Mapa", 60)
	if mapa then
		mapa.ChildAdded:Connect(vestir)
		mapa.ChildRemoved:Connect(desvestir)
		for _, p in mapa:GetChildren() do
			vestir(p)
		end
	end
end

return Divino
