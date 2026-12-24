--!strict
-- Rayo: centellas, el relámpago que baja de su nube, el paso hecho rayo y la tormenta que descarga alrededor.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante, animar = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante, Dibujo.animar
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO, HONDO, PLOMO = Color3.new(1, 1, 1), Color3.fromRGB(64, 40, 190), Color3.fromRGB(52, 46, 92)
local NOCHE = Color3.fromRGB(170, 160, 255)
local LEJOS = CFrame.new(0, -80, 0)

-- Arcos eléctricos que chisporrotean en un lugar.
local function arcos(pos: Vector3, radio: number, n: number, t: number, color: Color3)
	Vfx.motas("FxArcos", CFrame.new(pos), { n = n, color = color, color2 = BLANCO, area = Vector3.one * radio, tam = { radio * 0.5, radio * 0.75, radio * 0.6 }, vida = { t * 0.5, t }, alfa = { 0, 0, 0.5 }, giro = { 0, 360 }, brillo = 3, suma = 1, z = 1 })
end
-- Humo de tormenta: fondo oscuro para que el rayo resalte.
local function nublado(pos: Vector3, radio: number, n: number, t: number)
	Vfx.vaho(pos, radio, n, t, PLOMO, HONDO, 0.2, 1)
end
-- Cinta quebrada de un punto a otro.
local function quebrada(de: Vector3, a: Vector3, ancho: number, color: Color3, t: number, entra: number, desvio: number)
	local n = math.max(3, math.floor((a - de).Magnitude / 7))
	local puntos, anchos = { de }, { 0.5 }
	for i = 1, n - 1 do
		puntos[i + 1] = de:Lerp(a, i / n) + azar:NextUnitVector() * V(1, 0.5, 1) * desvio
		anchos[i + 1] = 1
	end
	puntos[n + 1], anchos[n + 1] = a, 0.7
	Vfx.cinta("FxCintaRayo", puntos, ancho, color, t, { entra = entra, brillo = 2.6, anchos = anchos, veces = math.max(1, n / 3) })
end
-- Lo que deja un rayo donde toca: corona de chispas, aro, grietas y arcos.
local function toque(s: Vector3, k: number, c1: Color3, c2: Color3)
	Vfx.fogonazo(s + ARRIBA * 2 * k, 8 * k, c2, 0.26)
	local a0 = azar:NextNumber(0, 6)
	for i = 1, 3 do -- arcos cortos que saltan del punto
		local a = a0 + i * 2.1
		local pie = s + ARRIBA * 0.8
		quebrada(pie, pie + V(math.cos(a), azar:NextNumber(0.1, 0.5), math.sin(a)) * (4 + 3 * k), 1.6 + k, c2, 0.2, 0.06, 0.9 + k * 0.5)
	end
	Vfx.rayos(s + ARRIBA * 1.5, 2 * k, 7 * k, c2, 0.2)
	Vfx.piso("FxAro", s, k * 2, k * 11, 0.34, c1, { brillo = 2.3 })
	Vfx.piso("FxGrietas", s, k * 3, k * 8.4, 1.1, c1, { entra = 0.08, brillo = 2.6, alfa = { 0, 0, 0.4, 1 }, giro = azar:NextNumber(0, 6) })
	arcos(s + ARRIBA * 2.5 * k, 7 * k, 3, 0.34, c1)
	Vfx.chispas(s + ARRIBA, ARRIBA, math.floor(6 + 6 * k), 60 * k, 70, c2, c1)
end
-- El rayo: baja de golpe con su resplandor alrededor, parpadea y se apaga. `k` lo engorda, `alto` = de dónde cae.
local function descarga(s: Vector3, k: number, alto: number, c1: Color3, c2: Color3, parpadea: boolean)
	local nombre = if azar:NextNumber() < 0.5 then "RayoA" else "RayoB"
	local cf = CFrame.new(s) * A(0, azar:NextNumber(0, 6), 0)
	local tam = V(k, alto / 30.5, k)
	local dentro, fuera = Vfx.cuerpo(nombre, BLANCO), Vfx.cuerpo(nombre .. "Fuera", c1)
	for _, x in fuera do
		x.p.Transparency = 0.5
	end
	Vfx.colocar(dentro, cf, tam)
	Vfx.colocar(fuera, cf, tam)
	Vfx.raya("FxCintaRayo", s + ARRIBA * alto, s, 9 * k, c1, 0.3, { entra = 0.04, veces = 2, brillo = 2.2, color2 = HONDO })
	nublado(s + ARRIBA * alto * 0.4, 5 * k, 3, 0.7)
	toque(s, k, c1, c2)
	sonido("trueno", s, 1.2 - k * 0.2 + azar:NextNumber(0, 0.15), 0.5 + k * 0.4)
	local doble = parpadea and Dibujo.destellos()
	if doble then
		task.delay(0.07, function()
			Vfx.colocar(dentro, LEJOS, tam)
			Vfx.colocar(fuera, LEJOS, tam)
		end)
		task.delay(0.14, function() -- vuelve por otro camino
			local otra = cf * A(0, 2.3, 0)
			Vfx.colocar(dentro, otra, tam * V(0.8, 1, 0.8))
			Vfx.colocar(fuera, otra, tam * V(0.8, 1, 0.8))
			arcos(s + ARRIBA * 3 * k, 6 * k, 2, 0.24, c2)
		end)
	end
	task.delay(if doble then 0.22 else 0.1, function()
		for _, x in dentro do
			animar(x.p, 0.14, { Transparency = 1 })
		end
		for _, x in fuera do
			animar(x.p, 0.2, { Transparency = 1 })
		end
		task.wait(0.22)
		Vfx.quita(dentro)
		Vfx.quita(fuera)
	end)
end

local Rayo = {}
Rayo.usa = { kits = { "PoderRayo" }, dibujos = { "FxArcos", "FxCintaRayo" } }
Rayo.ataques = {
	-- Chispa: un chasquido en la mano, cada vez cruzado de otro lado
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 2.8
		local lado = Vfx.otroLado(d)
		Vfx.estrella(p, 5.5 + d.rework * 1.5, d.color2, 0.16)
		Vfx.halo(p, 5.5, d.color, 0.2)
		Vfx.corte(p + d.dir, 6.5 + d.rework, if lado > 0 then 20 else 110, d.color, 0.18)
		Vfx.aro(p, d.dir, 2.4 + d.rework * 0.6, d.color2, 0.2)
		Vfx.tajo(Vfx.alzado(d, 55 * lado), 6.5 + d.rework * 0.5, -66 * lado, 70 * lado, 2.8, d.color2, d.color, 0.2, { entra = 0.06, fondo = HONDO })
		arcos(p, 3.4, 2 + d.rework, 0.22, d.color)
		Vfx.chispas(p, d.dir, 4 + d.rework * 2, 60, 26, d.color2, d.color)
		sonido("zumbido", d.pos, 1.7, 0.5)
		sonido("chasquido", d.pos, 1.9, 0.5)
	end,
	-- Relámpago: se forma la nube y el rayo cae donde apuntas
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local k, alto = r / 8, 30
		Vfx.piso("FxSelloRayo", s, 1.5, r, 0.9, d.color, { entra = 0.2, gira = 1.4, brillo = 1.9, alfa = { 0, 0.1, 0.3, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.2, 0.34, d.color2, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		local cielo = s + ARRIBA * alto
		Vfx.brota("NubeTrueno", CFrame.new(cielo + ARRIBA * 2.5) * A(0, azar:NextNumber(0, 6), 0), V(k * 0.95, 1, k * 0.95), { entra = 0.24, queda = 0.75, calor = 0.3, ardor = d.color, sale = "apaga", color = d.color2, desde = V(0.15, 0.3, 0.15) })
		nublado(cielo + ARRIBA * 3, r * 0.9, 5, 1.1)
		arcos(cielo, r, 3, 0.34, d.color2)
		Vfx.junta(cielo, r * 1.2, 6, d.color, 0.3)
		sonido("zumbido", s, 0.8, 0.7)
		task.wait(0.35)
		descarga(s, k, alto, d.color, d.color2, true)
		Vfx.pilar(s, r * 0.14, alto, d.color2, d.color, 0.3)
		Vfx.piso("FxOndas", s, r * 0.3, r * 1.1, 0.5, d.color, { brillo = 1.6, alto = 0.56 })
		Vfx.alumbra(s + ARRIBA * 8, 40, d.color2, 4, 0.5)
		sonido("explosion", s, 1.5, 0.6)
		sacudir(0.6, s)
		for i = 1, d.rework do -- despierta: rayos menores a los lados
			local a = azar:NextNumber(0, 6) + i * 3.1
			task.delay(0.1 + i * 0.12, descarga, s + V(math.cos(a), 0, math.sin(a)) * r * 0.72, k * 0.5, alto, d.color, d.color2, false)
		end
		task.wait(0.3)
		arcos(s + ARRIBA * 2, r * 1.3, 4, 0.5, d.color)
	end,
	-- Parpadeo: cruzas hecho rayo; queda el trazo tendido en el aire y truena al llegar
	function(d: Vfx.Datos)
		local alto = ARRIBA * 0.6
		local de, fin = d.pos + alto, d.pos + d.dir * d.largo + alto
		Vfx.fogonazo(d.pos, 7, d.color2, 0.24)
		Vfx.aro(d.pos + d.dir * 2, d.dir, 4.4, d.color, 0.3)
		arcos(d.pos, 5, 3, 0.3, d.color)
		sonido("trueno", d.pos, 1.5, 0.7)
		sonido("soplo", d.pos, 1.5)
		-- el trazo esculpido acostado a lo largo del camino
		local tendido = Vfx.hacia(de + d.dir * 9, d.dir) * A(0, azar:NextNumber(0, 6), 0) -- empieza adelante: pegado a la cámara la taparía
		local tam = V(0.26, math.max(4, d.largo - 9) / 30.5, 0.26)
		local dentro, fuera = Vfx.cuerpo("RayoA", BLANCO), Vfx.cuerpo("RayoAFuera", d.color)
		for _, x in fuera do
			x.p.Transparency = 0.72
		end
		durante(0.42, function(f)
			if f >= 1 then
				Vfx.quita(dentro)
				Vfx.quita(fuera)
				return
			end
			local crece = math.min(1, f * 3.2) -- se tiende detrás de quien corre
			local flaco = if f > 0.55 then math.max(0.03, 1 - (f - 0.55) / 0.45) else 1
			Vfx.colocar(dentro, tendido, tam * V(flaco, crece, flaco))
			Vfx.colocar(fuera, tendido, tam * V(flaco, crece, flaco))
		end)
		quebrada(de, fin, 6.5, d.color, 0.4, 0.13, 2.4)
		quebrada(de, fin, 2.6, d.color2, 0.3, 0.13, 1.6)
		for i = 1, 4 do
			task.delay(i * 0.035, function()
				local p = d.pos + d.dir * (d.largo * i / 4.5)
				Vfx.aro(p, d.dir, 3 + i * 0.5, if i % 2 == 0 then d.color else d.color2, 0.3)
				arcos(p, 4.5, 1, 0.3, d.color)
				if d.rework > 0 and i % 2 == 0 then -- despierta: el camino descarga al piso
					descarga(Vfx.suelo(p), 0.3 + d.rework * 0.08, 14, d.color, d.color2, false)
				end
			end)
		end
		task.wait(0.2)
		local q = Vfx.suelo(fin)
		toque(q, d.radio / 8.4, d.color, d.color2)
		Vfx.rayos(q + ARRIBA * 2, 3, d.radio * 1.5, d.color2, 0.26)
		nublado(q + ARRIBA * 2, 3.5, 3, 0.7)
		sonido("trueno", q, 1.1, 0.9)
		sacudir(0.35, q)
	end,
	-- Tormenta: anochece, gira la nube y descarga cuatro veces alrededor; la última, enorme, al centro
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.pos), d.radio
		local alto = 30
		Cine.oscurecer(s, NOCHE, 2.7)
		Vfx.piso("FxSelloRayo", s, 2, r, 2.5, d.color, { entra = 0.34, gira = -2, brillo = 1.6, alfa = { 0.6, 0.7, 0.7, 0.72, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.25, 0.4, d.color2, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		sonido("viento", s, 0.8, 1.2)
		sonido("zumbido", s, 0.7, 0.8)
		local cielo = s + ARRIBA * (alto + 3)
		local nube = Vfx.cuerpo("NubeTrueno", d.color2)
		local kn = r / 9.5
		durante(2.5, function(f)
			if f >= 1 then
				Vfx.quita(nube)
				return
			end
			local crece = math.min(1, f * 7, (1 - f) * 9)
			Vfx.colocar(nube, CFrame.new(cielo) * A(0, f * 4.5, 0), V(kn, 1.5, kn) * math.max(0.02, crece))
		end)
		Vfx.motas("FxHumo", CFrame.new(cielo + ARRIBA * 2), { cada = 10, dura = 2.2, color = PLOMO, color2 = HONDO, area = V(r * 1.5, 2, r * 1.5), tam = { 8, 13, 15 }, vida = { 0.7, 1.1 }, vel = { 1, 4 }, abre = 90, brillo = 1.1, suma = 0.25, alfa = { 0.2, 0.35, 1 }, giro = { 0, 360 } })
		Vfx.motas("FxArcos", CFrame.new(cielo - ARRIBA * 2), { cada = 7, dura = 2.2, color = d.color, color2 = BLANCO, area = V(r * 1.4, 1, r * 1.4), tam = { 5, 8, 6 }, vida = { 0.2, 0.36 }, alfa = { 0, 0, 0.5 }, giro = { 0, 360 }, brillo = 3, suma = 1 })
		Vfx.alumbra(s + ARRIBA * 14, 56, NOCHE, 4, 2.5)
		task.wait(0.4)
		local a0 = math.atan2(d.dir.Z, d.dir.X)
		local donde = { 0.9, -0.9, 2, -2 } -- a los lados y adelante: nunca entre la cámara y quien la llama
		local primero = azar:NextInteger(1, 4)
		for golpe = 1, 5 do
			Vfx.piso("FxOndas", s, r * 0.3, r * 1.1, 0.5, d.color, { brillo = 1.6, alto = 0.56, giro = golpe })
			if golpe < 5 then
				local a = a0 + donde[(golpe + primero) % 4 + 1] + azar:NextNumber(-0.25, 0.25)
				descarga(s + V(math.cos(a), 0, math.sin(a)) * r * 0.62, 0.8, alto, d.color, d.color2, false)
				for i = 1, d.rework do -- despierta: más rayos menores
					local b = a0 + donde[(golpe + primero + i) % 4 + 1] * 0.55 + azar:NextNumber(-0.2, 0.2)
					task.delay(0.12 * i, descarga, s + V(math.cos(b), 0, math.sin(b)) * r * 0.85, 0.42, alto, d.color, d.color2, false)
				end
				Vfx.piso("FxAro", s, r * 0.5, r * 1.05, 0.34, d.color, { brillo = 1.6 })
				sacudir(0.35, s)
				task.wait(0.35)
			end
		end
		-- la mayor
		local frente = s + d.dir * 9 -- delante de quien la llama, para no taparlo
		descarga(frente, 1.1, alto, d.color, d.color2, true)
		for i = 1, 4 do -- la descarga corre por el piso hacia la orilla de enfrente (atrás taparía a quien la llama)
			local a = a0 + (i - 2.5) * 0.62
			local fuera = V(math.cos(a), 0, math.sin(a))
			quebrada(frente + ARRIBA * 0.8, s + ARRIBA * 0.8 + fuera * r, 1.5, d.color, 0.26, 0.12, 1.4)
		end
		Vfx.piso("FxAro", s, r * 0.5, r, 0.4, d.color, { brillo = 1.2 })
		sonido("explosion", s, 0.9, 1.4)
		sacudir(1.1, s)
	end,
}

-- Descarga: la jabalina de luz sale recta y chasquea en la punta
function Rayo.cerca(d: Vfx.Datos)
	task.wait(0.05)
	local c = Vfx.centroDe(d)
	local lado = Vfx.otroLado(d)
	local fin = c + d.dir * d.alcance
	local k = 1 + d.rework * 0.12
	Vfx.lanza("Centella", CFrame.lookAt(c + d.dir * 2, fin), CFrame.lookAt(fin - d.dir * 3, fin + d.dir), V(1.2, 1.2, 1.7) * k, 0.06, {
		color = d.color2, sentido = Enum.EasingDirection.Out, queda = 0.05,
		alLlegar = function()
			Vfx.fogonazo(fin - d.dir, 5.5 + d.rework, d.color2, 0.22)
			arcos(fin, 5, 2 + d.rework, 0.26, d.color)
			Vfx.chispas(fin, d.dir, 6 + d.rework * 2, 50, 50, d.color2, d.color)
		end,
	})
	quebrada(c + d.dir, fin, 4.2, d.color, 0.24, 0.05, 1.3)
	Vfx.raya("FxCintaEnergia", c + d.dir, fin, 1.4, BLANCO, 0.18, { entra = 0.05, brillo = 3, w0 = 0.2 })
	Vfx.corte(c + d.dir * d.alcance * 0.6, d.radio * 3.4, if lado > 0 then 15 else 105, d.color2, 0.2)
	Vfx.aro(c + d.dir * d.alcance * 0.5, d.dir, 2.8 + d.rework * 0.5, d.color, 0.24)
	sonido("zumbido", d.pos, 1.8, 0.5)
	sonido("chasquido", d.pos, 1.7, 0.7)
end

-- Cuarto golpe seguido: un rayo cae enfrente
function Rayo.cierre(d: Vfx.Datos)
	local p = Vfx.suelo(Vfx.centroDe(d) + d.dir * math.min(d.alcance * 0.75, 12))
	descarga(p, 0.7 + d.rework * 0.1, 26, d.color, d.color2, false)
	sacudir(0.35, p)
end

function Rayo.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	if grande then
		descarga(Vfx.suelo(pos), radio / 8, 28, c1, c2, true)
		sacudir(0.5, pos)
		return
	end
	Vfx.fogonazo(pos, 5.5 + radio, c2, 0.22)
	arcos(pos, 5, 3, 0.28, c1)
	Vfx.chispas(pos, ARRIBA, 7, 50, 90, c2, c1)
	Vfx.corte(pos, 7, azar:NextNumber(0, 180), c1, 0.18)
	if pos.Y - Vfx.suelo(pos).Y < 7 then -- a los pies del golpeado salta una corona de chispas
		Vfx.rayos(pos, 1.5, 6, c2, 0.2)
		Vfx.piso("FxAro", Vfx.suelo(pos), 1, 5 + radio, 0.3, c1, { brillo = 2 })
	end
	sonido("chasquido", pos, 1.6, 0.6)
	sonido("zumbido", pos, 1.9, 0.4)
end

function Rayo.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = 0.75 + tam * 0.07 + rework * 0.1
	local centella, halo = Vfx.cuerpo("Centella", BLANCO), Vfx.cuerpo("Centella", c1)
	for _, x in halo do
		x.p.Transparency = 0.55
	end
	Vfx.cola(p, "FxCintaRayo", 3.4 * k, c2, c1, 0.2)
	Vfx.cola(p, "FxCintaRayo", 5 * k, c1, HONDO, 0.3, true)
	Vfx.prende(p, CFrame.new(0, 0, 1), "FxArcos", { cada = 16 + rework * 6, color = c1, color2 = BLANCO, tam = { 2.2 * k, 3.4 * k, 2.6 * k }, vida = { 0.14, 0.26 }, alfa = { 0, 0, 0.5 }, vel = { 0, 3 }, abre = 180, giro = { 0, 360 }, brillo = 3, suma = 1 })
	Vfx.prende(p, CFrame.new(), "FxRaya", { cada = 22, color = c1, color2 = c2, tam = { 1.4, 1, 0 }, vida = { 0.15, 0.3 }, vel = { 8, 22 }, abre = 180, mira = Enum.ParticleOrientation.VelocityParallel, estira = { -0.8 }, brillo = 3, suma = 1 })
	local salto, quiebre = 0, CFrame.new()
	return {
		mueve = function(cf: CFrame, giro: number)
			if giro > salto then -- tiembla: cambia de postura unas veces por segundo
				salto = giro + 1.1
				quiebre = A(0, 0, azar:NextNumber(0, 6)) * A(azar:NextNumber(-0.2, 0.2), azar:NextNumber(-0.2, 0.2), 0)
			end
			Vfx.colocar(centella, cf * quiebre, V(1, 1, 1.5) * k)
			Vfx.colocar(halo, cf * quiebre, V(1.7, 1.7, 1.75) * k)
		end,
		acaba = function()
			Vfx.quita(centella)
			Vfx.quita(halo)
		end,
	}
end

-- Remate: tres rayos seguidos en el mismo punto, cada uno mayor
function Rayo.remate(p: Vector3, c1: Color3, c2: Color3)
	local s = Vfx.suelo(p)
	Vfx.piso("FxSelloRayo", s, 2, 13, 1.5, c1, { entra = 0.2, gira = -1.4, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	Vfx.brota("NubeTrueno", CFrame.new(s + ARRIBA * 33), V(1.3, 1.2, 1.3), { entra = 0.2, queda = 1.1, calor = 0.3, ardor = c1, sale = "apaga", color = c2, desde = V(0.15, 0.3, 0.15) })
	nublado(s + ARRIBA * 34, 12, 5, 1.4)
	for i = 1, 3 do
		task.delay(0.1 + (i - 1) * 0.36, function()
			descarga(s, 0.7 + i * 0.45, 31, c1, c2, false)
			sacudir(0.3 + i * 0.25, s)
		end)
	end
	task.wait(0.82)
	Vfx.pilar(s, 3, 64, c2, c1, 0.45)
	Vfx.rayos(s + ARRIBA * 3, 5, 20, c1, 0.3)
	Vfx.piso("FxAro", s, 3, 19, 0.5, c2, { brillo = 2.3 })
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local fuera = V(math.cos(a), 0, math.sin(a))
		quebrada(s + ARRIBA * 0.8 + fuera * 3, s + ARRIBA * 0.8 + fuera * 16, 3.2, c2, 0.34, 0.12, 1.5)
	end
	Vfx.orbitas(s + ARRIBA * 2, 4, 13, 10, 0.8, c2, c1)
	sonido("explosion", s, 0.8, 1.4)
end

return Rayo
