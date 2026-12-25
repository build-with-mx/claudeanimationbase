--!strict
-- Rayo: bolas de plasma, el relámpago que baja de su nube, el paso hecho rayo, la tormenta y el león del trueno.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir
local V = Vector3.new
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO, ORO, LILA = Color3.new(1, 1, 1), Color3.fromRGB(255, 222, 84), Color3.fromRGB(150, 140, 255)
local VIOLETA, HONDO = Color3.fromRGB(84, 58, 235), Color3.fromRGB(64, 40, 190)
local NOCHE = Color3.fromRGB(186, 180, 236)

local E = Estampas.de("Rayo", { luz = VIOLETA, vivo = ORO, hondo = LILA, sube = 3, brillo = 1 })

-- Cinta quebrada de un punto a otro.
local function quebrada(de: Vector3, a: Vector3, ancho: number, color: Color3, t: number, entra: number, desvio: number)
	local n = math.max(3, math.floor((a - de).Magnitude / 6))
	local puntos, anchos = { de }, { 0.5 }
	for i = 1, n - 1 do
		puntos[i + 1] = de:Lerp(a, i / n) + azar:NextUnitVector() * V(1, 0.5, 1) * desvio
		anchos[i + 1] = 1
	end
	puntos[n + 1], anchos[n + 1] = a, 0.6
	Vfx.cinta("FxCintaRayo", puntos, ancho, color, t, { entra = entra, brillo = 2.2, anchos = anchos, veces = math.max(1, n / 3) })
end
-- Nube de tormenta: se hincha, relampaguea por dentro y le cuelgan rayos.
local function nube(pos: Vector3, tam: number, t: number, z: number)
	Vfx.dibujo("EstRayoNube", pos, tam, t, { z = z, veces = 12, crece = { 0.2, 1.06, 1, 1, 1, 0.94, 0.3 }, espejo = azar:NextNumber() < 0.5, brillo = 1 })
end
-- Hasta dónde alcanza a ver la cámara por arriba de `s`: ahí se cuelgan las nubes.
local function techo(s: Vector3): number
	local _, alto = Vfx.encuadra(s, 34, 0)
	return alto
end
-- El rayo: viene de más arriba de la pantalla, truena y deja su marca. `k` = qué tan grande es lo que hace abajo; `solo` = sin aro ni
-- quemadura (cuando además revienta, los pone el reventón).
local function cae(s: Vector3, alto: number, k: number, t: number, z: number?, solo: boolean?)
	Vfx.halo(s + ARRIBA * 5 * k, 24 * k, VIOLETA, t * 0.7, 1.4)
	Vfx.dibujo("EstRayoCae", s + ARRIBA * 0.3, alto, t, { pie = true, z = z or 0.5, espejo = azar:NextNumber() < 0.5, brillo = 1.1 })
	if not solo then
		E.huella(s, 6.5 * k, 2.2)
		E.onda(s, 9.5 * k, 0.45)
	end
	Vfx.chispas(s + ARRIBA, ARRIBA, math.floor(5 + 5 * k), 58 * k, 72, ORO, LILA)
	sonido("trueno", s, 1.25 - k * 0.2 + azar:NextNumber(0, 0.15), 0.5 + k * 0.4)
end

local Rayo = {}
Rayo.usa = { kits = { "PoderRayo" }, dibujos = Estampas.dibujos("Rayo", "Estalla", "Cae", "Brota", "Aura", "Queda", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Nube", "Leon") }
table.insert(Rayo.usa.dibujos, "FxCintaRayo")
Rayo.ataques = {
	-- Chispa: truena en la mano y sale la bola de plasma
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 3
		E.golpe(p, 8 + d.rework, 0.32)
		Vfx.halo(p, 9, VIOLETA, 0.22, 1.4)
		Vfx.aro(p, d.dir, 2.6 + d.rework * 0.6, d.color, 0.22)
		E.bocanadas(p + d.dir, d.dir, 1 + d.rework, 22, 30, 2.2, 0.4)
		Vfx.chispas(p, d.dir, 5 + d.rework * 2, 60, 28, ORO, LILA)
		sonido("zumbido", d.pos, 1.7, 0.5)
		sonido("chasquido", d.pos, 1.9, 0.5)
	end,
	-- Relámpago: se cierra la nube sobre el blanco y el rayo cae del cielo
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local k = r / 8
		E.aura(d, 10, 0.5)
		E.sello(s, 2, r * 1.05, 1.6, 1.4)
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.2, 0.34, d.color, { brillo = 1.6, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		nube(s + ARRIBA * (techo(s) - 2.5), 36 * k, 1.25, -2)
		E.quedan(s, r, 3, 0.4)
		Vfx.junta(s + ARRIBA * 10, r, 8, LILA, 0.3)
		sonido("zumbido", s, 0.8, 0.7)
		task.wait(0.35)
		cae(s, 40, k * 1.2, 0.7, 6, true)
		E.estalla(s, r * 1.1, d.color, ORO, 0.8)
		Vfx.alumbra(s + ARRIBA * 8, 40, LILA, 4, 0.5)
		sonido("explosion", s, 1.5, 0.6)
		sacudir(0.6, s)
		for i = 1, d.rework do -- despierta: rayos menores a los lados
			local a = azar:NextNumber(0, 6) + i * 3.1
			task.delay(0.12 + i * 0.12, function()
				cae(s + V(math.cos(a), 0, math.sin(a)) * r * 0.8, 26, k * 0.62, 0.5)
			end)
		end
		task.wait(0.3)
		E.quedan(s, r, 4, 1)
	end,
	-- Parpadeo: cruzas hecho rayo; el camino queda chisporroteando y otro rayo te recibe al llegar
	function(d: Vfx.Datos)
		local s = Vfx.suelo(d.pos)
		local alto = ARRIBA * 0.6
		local de, fin = d.pos + alto, d.pos + d.dir * d.largo + alto
		local lado = V(-d.dir.Z, 0, d.dir.X)
		E.golpe(d.pos + ARRIBA, 12, 0.36)
		E.aura(d, 10.5, 0.55)
		sonido("trueno", d.pos, 1.5, 0.7)
		sonido("soplo", d.pos, 1.5)
		quebrada(de + d.dir * 5, fin, 7, d.color, 0.42, 0.13, 2.6)
		quebrada(de + d.dir * 5, fin, 2.8, ORO, 0.34, 0.13, 1.8)
		local n = 5
		for i = 1, n do
			task.delay(i * 0.034, function()
				local p = s + d.dir * (d.largo * (i - 0.1) / n)
				local zig = if i % 2 == 0 then 1 else -1
				E.huella(p, 6, 2)
				E.columna(p + lado * zig * azar:NextNumber(4.6, 6), 5.5 + i + d.rework, 0.55)
				if i % 2 == 0 then
					E.bocanadas(p + ARRIBA * 2, ARRIBA - d.dir * 0.4, 2, 14, 50, 3, 0.6)
				end
				if d.rework > 0 and i % 2 == 1 then -- despierta: el camino descarga
					cae(p - lado * zig * 6, 24, 0.45 + d.rework * 0.1, 0.42)
				end
			end)
		end
		task.wait(0.2)
		local q = Vfx.suelo(fin)
		cae(q + d.dir * 4, 30, d.radio / 6, 0.55)
		E.golpe(q + ARRIBA * 4, 15 + d.rework * 2, 0.6, -0.5)
		E.bocanadas(q + ARRIBA * 2, ARRIBA, 4, 26, 80, 3.6, 0.7)
		E.quedan(q, d.radio * 1.2, 4 + d.rework, 1)
		sacudir(0.4, q)
	end,
	-- Tormenta: anochece, el frente de nubes se cierra y descarga cuatro veces alrededor; el último rayo, enorme, al centro
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.pos), d.radio
		local lado = V(-d.dir.Z, 0, d.dir.X)
		Cine.oscurecer(s, NOCHE, 2.9)
		E.aura(d, 11.5, 0.75)
		E.sello(s, 2, r * 1.05, 2.8, -2)
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.25, 0.4, d.color, { brillo = 1.6, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		sonido("viento", s, 0.8, 1.2)
		sonido("zumbido", s, 0.7, 0.8)
		local arriba = techo(s + d.dir * r) - 2.5
		for i, x in { 0, -1, 1 } do -- el frente de tormenta, al fondo: encima de quien la llama no se vería
			task.delay((i - 1) * 0.07, nube, s + d.dir * (r * (1.05 - math.abs(x) * 0.12)) + lado * x * r + ARRIBA * (arriba - math.abs(x)), 36 - math.abs(x) * 5, 2.5, -2)
		end
		Vfx.junta(s + ARRIBA * 6, r, 12, LILA, 0.36)
		Vfx.alumbra(s + ARRIBA * 14, 56, NOCHE, 4, 2.5)
		task.wait(0.4)
		local a0 = math.atan2(d.dir.Z, d.dir.X)
		local donde = { 0.75, -0.75, 1.7, -1.7 } -- a los lados y adelante: nunca entre la cámara y quien la llama
		local primero = azar:NextInteger(1, 4)
		for golpe = 1, 4 do
			local a = a0 + donde[(golpe + primero) % 4 + 1] + azar:NextNumber(-0.2, 0.2)
			local p = s + V(math.cos(a), 0, math.sin(a)) * r * 0.62
			cae(p, 32, 0.95, 0.55)
			E.golpe(p + ARRIBA * 4, 15, 0.5)
			E.quedan(p, 5, 2, 0.9)
			for i = 1, d.rework do -- despierta: más rayos menores
				local b = a0 + donde[(golpe + primero + i) % 4 + 1] * 0.6 + azar:NextNumber(-0.2, 0.2)
				task.delay(0.12 * i, function()
					cae(s + V(math.cos(b), 0, math.sin(b)) * r * 0.9, 26, 0.55, 0.45)
				end)
			end
			E.onda(s, r * (0.8 + golpe * 0.06), 0.45)
			sacudir(0.35, s)
			task.wait(0.35)
		end
		-- el mayor
		local frente = s + d.dir * 9 -- delante de quien la llama, para no taparlo
		Cine.fogonazo(NOCHE, 0.18)
		cae(frente, 46, 1.6, 0.85, 0.5, true)
		E.estalla(frente, r * 0.72, d.color, ORO, 0.95)
		for i = 1, 6 + d.rework do -- corona de rayos en la orilla
			local a = a0 + (i / (6 + d.rework) - 0.58) * 4.4
			task.delay(i * 0.025, E.columna, s + V(math.cos(a), 0, math.sin(a)) * r * 0.88, azar:NextNumber(12, 16), 0.8)
		end
		sonido("explosion", s, 0.9, 1.4)
		sacudir(1.2, s)
		task.wait(0.25)
		E.quedan(s, r * 0.9, 6, 1.1)
	end,
}

-- Descarga: la jabalina de luz sale recta y truena en la punta
function Rayo.cerca(d: Vfx.Datos)
	task.wait(0.05)
	local c = Vfx.centroDe(d)
	local fin = c + d.dir * d.alcance
	local k = 1 + d.rework * 0.12
	Vfx.lanza("Centella", CFrame.lookAt(c + d.dir * 2, fin), CFrame.lookAt(fin - d.dir * 3, fin + d.dir), V(1.2, 1.2, 1.7) * k, 0.06, {
		color = LILA, sentido = Enum.EasingDirection.Out, queda = 0.05,
		alLlegar = function()
			E.golpe(fin - d.dir, 12 + d.rework * 1.2, 0.4)
			Vfx.halo(fin, 13, VIOLETA, 0.24, 1.3)
			E.bocanadas(fin, d.dir, 1 + d.rework, 20, 50, 2.4, 0.4)
			Vfx.chispas(fin, d.dir, 6 + d.rework * 2, 50, 50, ORO, LILA)
		end,
	})
	quebrada(c + d.dir, fin, 4.4, d.color, 0.24, 0.05, 1.4)
	quebrada(c + d.dir, fin, 1.8, ORO, 0.2, 0.05, 1)
	Vfx.aro(c + d.dir * d.alcance * 0.5, d.dir, 2.8 + d.rework * 0.5, d.color, 0.24)
	sonido("zumbido", d.pos, 1.8, 0.5)
	sonido("chasquido", d.pos, 1.7, 0.7)
end

-- Cuarto golpe seguido: un rayo cae enfrente y le brota su corona
function Rayo.cierre(d: Vfx.Datos)
	local lado = V(-d.dir.Z, 0, d.dir.X)
	local p = Vfx.suelo(Vfx.centroDe(d) + d.dir * math.min(d.alcance * 0.75, 12))
	cae(p, 27 + d.rework * 2, 1 + d.rework * 0.1, 0.6)
	E.golpe(p + ARRIBA * 4.5, 16 + d.rework * 1.5, 0.6, 1)
	E.bocanadas(p + ARRIBA * 2, ARRIBA, 4, 26, 70, 3.4, 0.7)
	sacudir(0.4, p)
	task.wait(0.06)
	for _, x in { -1, 1 } do
		E.columna(p + lado * x * 6.5, 10 + d.rework, 0.6)
	end
end

function Rayo.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3)
	local s = Vfx.suelo(pos)
	if grande then
		cae(s, 34, radio / 7, 0.65, 0.5, true)
		E.estalla(s, radio * 1.15, c1, ORO, 0.8)
		E.quedan(s, radio, 4, 1.1)
		sacudir(0.6, pos)
		return
	end
	Vfx.halo(pos, 11 + radio, VIOLETA, 0.26, 1.4)
	E.golpe(pos, 9 + radio, 0.46, 1)
	E.bocanadas(pos, ARRIBA, 2, 22, 90, 2.4, 0.5)
	Vfx.chispas(pos, ARRIBA, 7, 50, 90, ORO, LILA)
	if pos.Y - s.Y < 7 then -- a los pies del golpeado salta una corona de rayos
		E.columna(s, 6.5 + radio * 0.6, 0.55)
		E.onda(s, 6 + radio, 0.36)
	end
	sonido("chasquido", pos, 1.6, 0.6)
	sonido("zumbido", pos, 1.9, 0.4)
end

function Rayo.proyectil(p: BasePart, tam: number, rework: number, c1: Color3)
	local k = 0.68 + tam * 0.115 + rework * 0.07
	local quita = E.vuela(p, 9.5 * k, 26 + tam * 2, true)
	Vfx.cola(p, "FxCintaRayo", 3.6 * k, c1, HONDO, 0.24)
	Vfx.cola(p, "FxCintaRayo", 1.6 * k, BLANCO, ORO, 0.16)
	return {
		mueve = function() end,
		acaba = quita,
	}
end

-- Remate: tres rayos seguidos, cada uno mayor; del último sale el león del trueno y ruge
function Rayo.remate(p: Vector3, c1: Color3, _: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	local lado = V(-dir.Z, 0, dir.X)
	E.sello(s, 2, 14, 2.7, -1.4)
	nube(s + dir * 4 + ARRIBA * (techo(s + dir * 4) - 2.5), 36, 1, -2)
	sonido("zumbido", s, 0.7, 0.8)
	for i, x in { -7, 7 } do
		task.delay(0.08 + (i - 1) * 0.3, function()
			cae(s + lado * x, 32, 0.8 + i * 0.12, 0.5)
			E.golpe(s + lado * x + ARRIBA * 3.5, 13, 0.45)
			sacudir(0.2 + i * 0.15, s)
		end)
	end
	task.wait(0.7)
	cae(s, 42, 1.4, 0.6, 0.5, true)
	E.estalla(s, 10, c1, ORO, 0.7)
	sonido("explosion", s, 0.8, 1.3)
	sacudir(0.8, s)
	task.wait(0.1)
	E.figura("Leon", s, 27, 1.9, { z = 2, ritmo = 0.85 })
	Vfx.alumbra(s + ARRIBA * 9, 40, LILA, 4, 1.4)
	task.wait(0.42)
	sonido("leon", s, 0.85, 1.6)
	sacudir(0.7, s)
	for i = 1, 3 do -- el rugido corre por el piso
		task.delay((i - 1) * 0.16, E.onda, s, 12 + i * 3, 0.5)
	end
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2 + 0.6
		local fuera = V(math.cos(a), 0, math.sin(a))
		E.columna(s + fuera * 12, 9, 0.7)
	end
	task.wait(0.75)
	E.brasas(s + ARRIBA * 9, 14, 18, 1, ORO)
	sonido("trueno", s, 1.2, 0.8)
end

return Rayo
