--!strict
-- Alba: tajos que son alas y sueltan plumas, el vuelo de luz que deja hojas aladas detrás, el sol que sale del piso, el rayo del
-- amanecer y, de remate, la Hoja del Alba que abre las alas con el sol a la espalda.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir
local V = Vector3.new
local ARRIBA, BLANCO = Vector3.new(0, 1, 0), Color3.new(1, 1, 1)
local CLARO, ROSA, LUMBRE = Color3.fromRGB(255, 240, 200), Color3.fromRGB(255, 130, 98), Color3.fromRGB(222, 92, 70)
local TARDE = Color3.fromRGB(240, 204, 190)

local E = Estampas.de("Alba", { luz = LUMBRE, vivo = CLARO, hondo = ROSA, sube = -3, brillo = 1 })

-- El sol tallado. `alza`: qué tan arriba del piso queda su centro (0 = la mitad se esconde en el piso: apenas está saliendo).
local function sol(donde: () -> Vector3, tam: number, t: number, z: number)
	Vfx.halo(donde(), tam * 1.3, LUMBRE, t * 0.7, 1.1)
	Vfx.dibujo("EstAlbaSol", donde(), tam, t, { z = z, cabe = 1.1, brillo = 1, ritmo = 0.9, sigue = donde })
end
-- Las alas en la espalda de quien ataca, de punta a punta más anchas que lo que envuelve a las otras armas.
local function alas(d: Vfx.Datos, tam: number, t: number)
	Vfx.dibujo("EstAlbaAura", d.pos, tam, t, { z = -1.2, crece = { 0.3, 1, 1.05, 1.05, 1, 0.45 }, pie = true, brillo = 1, cabe = 1.34, sigue = function()
		return Vfx.centroDe(d) - ARRIBA * 3.2
	end })
end
-- Plumas que salen y bajan flotando.
local function plumas(p: Vector3, dir: Vector3, n: number, fuerza: number, abre: number)
	E.bocanadas(p, dir, n, fuerza, abre, 3, 1.1)
end

local Alba = {}
Alba.usa = { dibujos = Estampas.dibujos("Alba", "Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Sello", "Huella", "Bocanada", "Estela", "Sol", "Alada", "Haz", "Amanece") }
Alba.ataques = {
	-- Filo del alba: un tajo que es un ala; al final de cada uno, un sol chiquito y plumas
	function(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		local alto = d.combo == 3
		task.wait(0.05)
		local r, c = d.alcance * 0.88, Vfx.centroDe(d)
		E.tajo(d, lado, r, if alto then 62 else 14, 0.44)
		if d.rework > 0 then -- despierta: la otra ala cruza detrás
			task.delay(0.08, function()
				E.tajo(d, -lado, r * 1.08, if alto then 18 else 46, 0.4)
			end)
		end
		task.wait(0.05)
		local p = c + d.dir * r * 0.95
		E.golpe(p + ARRIBA * 0.6, 7.5 + d.rework * 1.2 + (if alto then 2 else 0), 0.38, -0.5)
		plumas(p, d.dir + ARRIBA * 0.6, 2 + d.rework, 24, 60)
		Vfx.chispas(p, d.dir + ARRIBA * 0.2, 4 + d.rework * 2, 44, 34, d.color, d.color2)
		sonido("tajo", d.pos, 1.2 + azar:NextNumber(0, 0.15))
		sonido("angel", d.pos, 1.9 + d.combo * 0.12, 0.18)
	end,
	-- Paso de luz: abre las alas, cruza volando y detrás brotan hojas aladas a un lado y al otro
	function(d: Vfx.Datos)
		local fin = d.pos + d.dir * d.largo
		local costado = V(-d.dir.Z, 0, d.dir.X)
		alas(d, 22 + d.rework * 2, 0.75)
		E.golpe(d.pos - d.dir * 1.5, 10, 0.4, -2)
		E.onda(Vfx.suelo(d.pos), 9, 0.42)
		Vfx.raya("FxCintaTajo", d.pos - d.dir * 2, fin, 8, LUMBRE, 0.44, { entra = 0.16, brillo = 1.6, w0 = 0.15 })
		Vfx.raya("FxCintaFilo", d.pos, fin + d.dir * 3, 3, BLANCO, 0.36, { entra = 0.16, brillo = 2.6, w0 = 0.2 })
		sonido("soplo", d.pos, 1.5)
		sonido("angel", d.pos, 1.4, 0.35)
		task.wait(0.19)
		local n = 4 + d.rework
		for i = 1, n do
			local s = Vfx.suelo(d.pos + d.dir * (d.largo * i / n) + costado * (if i % 2 == 0 then 1 else -1) * d.radio * 0.95)
			E.brote(s, 9 + i * 0.8 + d.rework, 0.8, 0.34)
			plumas(s + ARRIBA * 3, ARRIBA, 2, 20, 70)
			sonido("filo", s, 1.2 + i * 0.09, 0.5)
			task.wait(0.03)
		end
		local s = Vfx.suelo(fin)
		E.golpe(fin + d.dir * 4 + ARRIBA * 2, 17 + d.rework * 2, 0.7, -1)
		E.huella(s + d.dir * 2, d.radio * 1.2, 1.8)
		E.onda(s, d.radio * 1.8, 0.45)
		plumas(fin + d.dir * 3 + ARRIBA * 2, d.dir + ARRIBA, 5 + d.rework, 38, 80)
		Vfx.chispas(fin, ARRIBA, 8, 60, 70, d.color, d.color2)
		sonido("golpazo", fin, 1.4, 0.6)
		sacudir(0.35, fin)
	end,
	-- Corona solar: el sol sale del piso con quien ataca adentro y alrededor brota un cerco de hojas aladas
	function(d: Vfx.Datos)
		local r = d.radio
		local s = Vfx.suelo(d.pos)
		E.sello(s, r * 0.2, r * 0.82, 1.6, 1.2)
		Vfx.junta(d.pos + ARRIBA, r * 0.8, 8, d.color, 0.26)
		local t0 = os.clock()
		sol(function() -- va subiendo detrás de quien ataca
			local f = math.clamp((os.clock() - t0) / 0.9, 0, 1)
			return Vfx.suelo(Vfx.centroDe(d)) + ARRIBA * (1 + 10 * f * (2 - f))
		end, r * 1.75 + d.rework * 2, 1.35, -5)
		sonido("ascenso", d.pos, 1.3, 0.8)
		task.wait(0.28)
		s = Vfx.suelo(Vfx.centroDe(d))
		Cine.fogonazo(CLARO, 0.1)
		E.onda(s, r * 1.3, 0.6)
		E.huella(s, r * 0.9, 2)
		local n = 6 + d.rework
		local giro = azar:NextNumber(0, 1)
		for i = 1, n do
			local a = giro + i / n * math.pi * 2
			local fuera = V(math.cos(a), 0, math.sin(a))
			task.delay(i * 0.012, E.columna, s + fuera * r * 0.92, 11 + (i % 2) * 2 + d.rework, 0.9)
		end
		plumas(s + ARRIBA * 4, ARRIBA, 6 + d.rework, 42, 90)
		E.brasas(s + ARRIBA, r * 1.5, 14, 1.3, d.color)
		if d.rework > 0 then -- despierta: sube con las alas abiertas
			alas(d, 23 + d.rework * 2, 0.95)
		end
		sonido("explosion", s, 1.4, 0.6)
		sonido("angel", s, 1, 0.7)
		sacudir(0.55, s)
	end,
	-- Juicio del amanecer: el sol se abre en lo alto y su rayo barre el piso hasta el horizonte
	function(d: Vfx.Datos)
		local c0 = Vfx.centroDe(d)
		local costado = CFrame.lookAt(c0, c0 + d.dir).RightVector
		local r, largo = d.radio, d.alcance
		local s = Vfx.suelo(c0)
		local soles = { c0 + d.dir * 17 - costado * 13 + ARRIBA * 11 }
		if d.rework > 1 then -- Rework II: dos soles, dos rayos que se cruzan
			table.insert(soles, c0 + d.dir * 17 + costado * 13 + ARRIBA * 11)
		end
		Cine.oscurecer(c0, TARDE, 2.3)
		E.sello(s, 2, 10, 2, 1.4)
		for _, centro in soles do
			sol(function()
				return centro
			end, 23 + d.rework, 2.1, -1)
		end
		alas(d, 20 + d.rework * 2, 1.9) -- dispara con las alas abiertas
		Vfx.alumbra(soles[1], 60, d.color, 5, 1.8)
		sonido("ascenso", c0, 0.9)
		sonido("succion", c0, 0.9, 0.7)
		for i = 1, 3 do -- la luz se junta en el sol
			task.delay(i * 0.2, Vfx.junta, soles[(i - 1) % #soles + 1], 15 - i, 7, if i % 2 == 0 then CLARO else d.color, 0.26)
		end
		task.wait(0.62)
		-- la raya fina que avisa por dónde va a pasar
		Vfx.raya("FxCintaFilo", s + d.dir * 5 + ARRIBA, s + d.dir * largo + ARRIBA, 2.2, CLARO, 0.3, { entra = 0.14, brillo = 2.6 })
		task.wait(0.31)
		Cine.fogonazo(CLARO, 0.12)
		sonido("explosion", c0, 1.1, 1)
		sonido("angel", c0, 0.8, 0.9)
		sacudir(0.9, c0)
		local n = 5
		for i = 1, n do -- el rayo barre de cerca a lejos; por donde pasa revientan soles y brotan hojas a un lado y al otro
			local p = Vfx.suelo(c0 + d.dir * (13 + (largo - 15) * ((i - 1) / (n - 1)) ^ 1.25))
			local k = if i % 2 == 0 then 1 else -1
			for _, centro in soles do
				Vfx.haz("EstAlbaHaz", centro, p + ARRIBA * 1.5, if i == n then 0.85 else 0.36, { z = 1 + i * 0.2, ritmo = 0.75, brillo = 1 }, 0.16)
			end
			E.huella(p, r * 1.05, 1.9)
			E.columna(p + costado * k * (r + 3), 12 + i * 0.8 + d.rework, 0.95)
			if i <= 2 then
				E.golpe(p + ARRIBA * 3, r * 2.1, 0.55, -1)
				E.onda(p, r * 1.5, 0.45)
			end
			plumas(p + ARRIBA * 2, ARRIBA, 2, 30, 80)
			Vfx.chispas(p, d.dir + ARRIBA * 0.7, 4, 70, 50, d.color, d.color2)
			task.wait(0.055)
		end
		sonido("golpazo", c0, 0.9, 0.8)
		sacudir(0.5, c0)
	end,
}

-- Cuarto golpe seguido: baja el ala entera y del piso sale medio sol
function Alba.cierre(d: Vfx.Datos)
	local c = Vfx.centroDe(d)
	local r = math.clamp(d.alcance * 1.05, 10, 16)
	local costado = V(-d.dir.Z, 0, d.dir.X)
	local p = c + d.dir * r * 0.95
	local s = Vfx.suelo(p)
	alas(d, 20 + d.rework * 2, 0.6)
	E.tajo(d, 1, r * 0.9, 70, 0.46)
	Vfx.halo(s + ARRIBA * 3, r * 2.4, LUMBRE, 0.5, 1.2)
	Vfx.dibujo("EstAlbaAmanece", s + d.dir * 1.5, r * 2.5 + d.rework * 2, 0.95, { pie = true, z = 0.5, cabe = 1.35, brillo = 1 })
	E.huella(s, 7, 1.6)
	E.onda(s, 13, 0.45)
	if d.rework > 0 then -- despierta: brota una hoja alada a cada lado
		for i = -1, 1, 2 do
			E.columna(s + costado * i * 8 + d.dir * 1.5, 10 + d.rework * 1.5, 0.85)
		end
	end
	plumas(p + ARRIBA * 2, d.dir + ARRIBA, 6 + d.rework, 40, 80)
	Vfx.chispas(p, d.dir + ARRIBA * 0.4, 10, 72, 46, d.color, d.color2)
	sonido("golpazo", p, 1.4, 0.7)
	sonido("angel", p, 1.5, 0.5)
	sacudir(0.38, p)
end

-- Remate: revienta un sol, cae la Hoja del Alba, abre las alas y amanece detrás de ella
function Alba.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	E.sello(s, 3, 13, 2.4, 0.8)
	E.golpe(s + ARRIBA * 5, 17, 0.55, 1)
	Vfx.junta(s + ARRIBA * 5, 15, 8, c1, 0.3)
	sonido("ascenso", s, 1, 0.8)
	task.wait(0.28)
	local lugar, mide = E.figura("Alada", s + dir, 38, 2.1, { z = 2.5, ritmo = 0.85, cubre = 0.57 })
	task.wait(0.18)
	Cine.fogonazo(CLARO, 0.12)
	E.golpe(lugar + ARRIBA * mide * 0.26, mide * 1.05, 0.8, -4)
	E.onda(s, 20, 0.6)
	E.huella(s, 11, 2.2)
	Vfx.alumbra(s + ARRIBA * 8, 50, CLARO, 4, 1)
	E.brasas(s + ARRIBA * 2, 15, 14, 1.6, c2)
	Vfx.chispas(s + ARRIBA, ARRIBA, 16, 90, 66, c1, c2)
	sonido("golpazo", s, 0.8, 1.2)
	sonido("angel", s, 0.8, 1)
	sacudir(0.8, s)
	for i = 1, 3 do -- llueven plumas mientras las alas están abiertas
		task.wait(0.22)
		plumas(lugar + V(0, mide * 0.6, 0) - dir * 2, ARRIBA + V(azar:NextNumber(-1, 1), 0, azar:NextNumber(-1, 1)), 4, 26, 110)
	end
end

return Alba
