--!strict
-- Sombra: orbes negros con orilla de luz, el vacío que jala y revienta en espinas, el paso por la propia sombra y el eclipse.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local LILA, NEGRO, BRUMA = Color3.fromRGB(222, 180, 255), Color3.fromRGB(20, 8, 36), Color3.fromRGB(150, 120, 214)
local PENUMBRA = Color3.fromRGB(190, 150, 255)

-- Humo negro que tapa (poco y chico: sólo para dar cuerpo).
local function tinieblas(pos: Vector3, radio: number, n: number, t: number)
	Vfx.vaho(pos, radio, n, t, NEGRO, Color3.fromRGB(70, 24, 120), 0.05, 1)
end
-- Humo claro detrás: sobre él se recorta lo negro.
local function bruma(pos: Vector3, radio: number, n: number, t: number)
	Vfx.vaho(pos, radio, n, t, BRUMA, LILA, 0.5, 1.2)
end
-- Remolino que gira en un punto, de cara a la cámara.
local function remolino(pos: Vector3, tam: number, t: number, color: Color3, encoge: boolean?)
	Vfx.motas("FxRemolino", CFrame.new(pos), { n = 1, color = color, tam = if encoge then { tam, tam * 0.7, tam * 0.1 } else { tam * 0.4, tam, tam * 1.1 }, vida = { t }, alfa = { 0.1, 0, 0.2, 1 }, giro = { 0, 360 }, gira = { 260, 320 }, brillo = 2, suma = 0.8, z = 0.5 })
end
-- Motas de luz que suben despacio.
local function luceros(pos: Vector3, radio: number, n: number, t: number, color: Color3)
	Vfx.motas("FxBrillo", CFrame.new(pos), { n = n, color = color, color2 = LILA, area = V(radio, 1, radio), tam = { 0.9, 0.7, 0 }, vida = { t * 0.5, t }, vel = { 2, 9 }, abre = 40, sube = 5, freno = 0.6, brillo = 3, suma = 1, gira = { -120, 120 } })
end
local function tentaculo(p: Vector3, giro: number, k: number, queda: number, color: Color3, alto: boolean?)
	Vfx.brota(if alto then "TentaculoB" else "TentaculoA", CFrame.new(Vfx.suelo(p)) * A(0, giro, 0), k, { entra = 0.15, queda = queda, calor = 0.3, ardor = color, color = LILA, sale = "hunde", desde = V(0.5, 0.04, 0.5) })
end
-- La flor de espinas: la corona abierta y, si cabe, el capullo del centro.
local function flor(s: Vector3, k: Vector3 | number, queda: number, color: Color3, capullo: number?)
	local giro = azar:NextNumber(0, 6)
	Vfx.brota("FlorSombraA", CFrame.new(s) * A(0, giro, 0), k, { entra = 0.15, queda = queda, calor = 0.32, ardor = color, color = LILA, trozo = "FxBrillo", brillo = LILA, desde = V(0.3, 0.05, 0.3) })
	if capullo then
		task.delay(0.07, function()
			Vfx.brota("FlorSombraB", CFrame.new(s) * A(0, giro + 0.7, 0), capullo, { entra = 0.17, queda = queda - 0.1, calor = 0.32, ardor = color, color = LILA, trozo = "FxBrillo", brillo = LILA, desde = V(0.3, 0.05, 0.3) })
		end)
	end
end
-- Reventón de sombra: destello morado, onda, grietas y humo.
local function estalla(s: Vector3, radio: number, c1: Color3)
	local p = s + ARRIBA * radio * 0.3
	Vfx.fogonazo(p, math.min(radio * 1.1, 10), c1, 0.2) -- corto y chico: en los ataques grandes nace sobre quien lo lanza
	Vfx.rayos(p, radio * 0.4, radio * 1.3, LILA, 0.26)
	Vfx.piso("FxAro", s, radio * 0.25, radio * 1.2, 0.45, LILA, { brillo = 2.2 })
	Vfx.piso("FxGrietas", s, radio * 0.4, radio * 1.05, 1.4, c1, { entra = 0.12, brillo = 2.6, alfa = { 0, 0, 0.3, 1 }, giro = azar:NextNumber(0, 6) })
	bruma(p, math.min(radio * 0.7, 6), 3, 0.9)
	tinieblas(p + ARRIBA, radio * 0.35, 3, 0.9)
	luceros(s + ARRIBA * 2, radio * 1.4, 12, 1.4, c1)
end

local Sombra = {}
Sombra.usa = { kits = { "PoderSombra" }, dibujos = { "FxRemolino", "FxCintaSombra" } }
Sombra.ataques = {
	-- Esfera umbría: la sombra se junta en la mano y sale con un zarpazo de luz
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 2.8
		local lado = Vfx.otroLado(d)
		Vfx.estrella(p, 5 + d.rework * 1.5, LILA, 0.18)
		Vfx.halo(p, 6.5, d.color, 0.22)
		remolino(p, 5 + d.rework, 0.26, d.color)
		Vfx.corte(p + d.dir, 6.5 + d.rework, if lado > 0 then 25 else 115, d.color, 0.2)
		Vfx.aro(p, d.dir, 2.5 + d.rework * 0.6, LILA, 0.22)
		Vfx.tajo(Vfx.alzado(d, 50 * lado), 6.5 + d.rework * 0.5, -66 * lado, 70 * lado, 3, LILA, d.color, 0.22, { entra = 0.07, fondo = NEGRO })
		tinieblas(p, 1.6, 2, 0.4)
		sonido("soplo", d.pos, 0.8, 0.5)
		sonido("magia", d.pos, 0.7, 0.3)
	end,
	-- Orbe del vacío: abre un remolino en la mano y lo suelta
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 3 + ARRIBA * 0.5
		Vfx.piso("FxSelloSombra", d.pos, 1, 5.5, 0.7, d.color, { entra = 0.2, gira = -1.2, brillo = 1.8 })
		remolino(p, 8, 0.24, d.color, true)
		Vfx.junta(p, 8, 7, LILA, 0.2)
		sonido("succion", d.pos, 1, 0.6)
		task.wait(0.2)
		p = Vfx.centroDe(d) + d.dir * 3 + ARRIBA * 0.5
		Vfx.fogonazo(p, 8 + d.rework * 1.5, d.color, 0.3)
		Vfx.aro(p, d.dir, 4.4, LILA, 0.3)
		Vfx.aro(p + d.dir * 2.5, d.dir, 2.8, d.color, 0.26)
		remolino(p, 10, 0.4, d.color)
		bruma(p, 2.6, 3, 0.6)
		Vfx.chispas(p, d.dir, 8 + d.rework * 3, 50, 36, LILA, d.color)
		sonido("soplo", d.pos, 0.6, 0.9)
		sonido("latido", d.pos, 0.8, 0.8)
		sacudir(0.25, d.pos)
	end,
	-- Paso sombrío: se hunde en su sombra, corre por el piso y sale entre tentáculos
	function(d: Vfx.Datos)
		local s, fin = Vfx.suelo(d.pos), Vfx.suelo(d.pos + d.dir * d.largo)
		local lado = V(-d.dir.Z, 0, d.dir.X)
		-- la salida
		Vfx.piso("FxAro", s, 5, 1, 0.3, d.color, { brillo = 2, alfa = { 0.5, 0, 0.6 } })
		Vfx.fogonazo(d.pos, 6, d.color, 0.24)
		tinieblas(d.pos - ARRIBA, 2.6, 4, 0.6)
		bruma(d.pos, 3.4, 3, 0.7)
		for _, k in { -1, 1 } do
			tentaculo(s + lado * k * 3.4 - d.dir * 1.5, azar:NextNumber(0, 6), 0.55 + d.rework * 0.06, 0.5, d.color)
		end
		sonido("soplo", d.pos, 0.7)
		sonido("succion", d.pos, 1.3, 0.5)
		-- la sombra corre por el piso
		local bajo = ARRIBA * 0.7
		Vfx.raya("FxCintaSombra", s + bajo, fin + bajo, 8.5, d.color, 0.5, { entra = 0.16, veces = 2, corre = -2.5, brillo = 1.6, suma = 0.5, w0 = 0.4, color2 = NEGRO })
		Vfx.raya("FxCintaEnergia", s + bajo, fin + bajo, 1.6, LILA, 0.34, { entra = 0.16, brillo = 2.8, w0 = 0.2 })
		for i = 1, 4 do
			task.delay(i * 0.04, function()
				local p = s + d.dir * (d.largo * i / 4.6)
				Vfx.piso("FxOndas", p, 1.5, 5.5, 0.4, d.color, { brillo = 1.6, alto = 0.56 })
				tinieblas(p + ARRIBA, 2, 1, 0.5)
				if d.rework > 0 and i % 2 == 0 then -- despierta: la sombra araña a los lados
					for _, k in { -1, 1 } do
						tentaculo(p + lado * k * 4, azar:NextNumber(0, 6), 0.5 + d.rework * 0.08, 0.55, d.color)
					end
				end
			end)
		end
		task.wait(0.2)
		-- la llegada
		local r = d.radio
		Vfx.fogonazo(fin + ARRIBA * 3, 9 + d.rework * 1.5, d.color, 0.3)
		for i = 1, 3 do
			local a = i / 3 * math.pi * 2 + 0.5
			tentaculo(fin + V(math.cos(a), 0, math.sin(a)) * r * 0.75, a, 0.62 + d.rework * 0.06, 0.6 + i * 0.05, d.color, true)
		end
		Vfx.piso("FxAro", fin, 1.5, r * 1.3, 0.4, LILA, { brillo = 2.1 })
		Vfx.piso("FxGrietas", fin, 2, r * 1.1, 1.1, d.color, { entra = 0.1, brillo = 2.6, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
		remolino(fin + ARRIBA * 2.5, 9, 0.4, d.color)
		bruma(fin + ARRIBA * 2, 4, 4, 0.9)
		luceros(fin + ARRIBA, r, 8, 1.1, d.color)
		sonido("golpazo", fin, 0.9, 0.7)
		sonido("magia", fin, 0.6, 0.5)
		sacudir(0.35, fin)
	end,
	-- Eclipse: se apaga el día, sube el sol negro y en el golpe el piso se llena de espinas
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.pos), d.radio
		Cine.oscurecer(s, PENUMBRA, 2.5)
		Vfx.piso("FxSelloSombra", s, 2, r, 2.2, d.color, { entra = 0.4, gira = -1.8, brillo = 1.8, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.2, 0.78, LILA, { brillo = 1.5, alto = 0.56, alfa = { 0.8, 0.3, 0.1, 0.6 } })
		sonido("succion", s, 0.6, 1)
		sonido("latido", s, 0.7, 1)
		-- el sol negro, enfrente y arriba, de cara a quien juega
		local cielo = s + d.dir * r * 0.9 + ARRIBA * 14
		local mira = CFrame.lookAt(cielo, cielo - d.dir + ARRIBA * 0.25)
		local sol = Vfx.cuerpo("SolNegro", LILA)
		local dura = 2.3
		durante(dura, function(f)
			if f >= 1 then
				Vfx.quita(sol)
				return
			end
			local t = f * dura
			local crece = math.min(1, (t / 0.6) ^ 0.6, (dura - t) * 6)
			local late = 1 + (if t > 0.8 then 0.16 * math.max(0, 1 - (t - 0.8) * 4) else 0)
			Vfx.colocar(sol, mira * CFrame.new(0, -6 * (1 - math.min(1, t / 0.7)), 0) * A(0, 0, t * 0.9), Vector3.one * math.max(0.02, r / 18 * crece * late))
		end)
		Vfx.motas("FxHalo", CFrame.new(cielo + d.dir * 3), { n = 1, color = d.color, tam = { 20, r * 2.6, r * 2.8, r * 2 }, vida = { dura }, alfa = { 1, 0.3, 0.3, 1 }, brillo = 1.6, suma = 1, z = -4 })
		Vfx.junta(cielo, r * 1.1, 9, LILA, 0.7)
		Vfx.alumbra(s + ARRIBA * 14, 56, PENUMBRA, 5, 2.3)
		task.wait(0.8)
		-- el golpe
		estalla(s, r * 0.8, d.color)
		Vfx.rayos(cielo, r * 0.5, r * 1.6, LILA, 0.3)
		local k = r / 13.6
		flor(s, V(k, 0.5, k), 1.05, d.color)
		local inicio = azar:NextNumber(0, 360)
		Vfx.tajo(CFrame.new(s + ARRIBA * 1.5), r * 0.94, inicio, inicio + 345, 5.5, LILA, d.color, 0.36, { entra = 0.13, barre = 0.8, crece = 1.07, fondo = NEGRO })
		Vfx.piso("FxOndas", s, r * 0.3, r * 1.1, 0.6, d.color, { brillo = 1.7, alto = 0.56 })
		local n = 5 + d.rework
		for i = 1, n do -- tentáculos a media distancia; del sol baja un hilo a cada uno
			local a = i / n * math.pi * 2 + 0.3
			local p = s + V(math.cos(a), 0, math.sin(a)) * r * 0.56
			task.delay(i * 0.025, function()
				tentaculo(p, a, 0.8, 0.95, d.color, i % 2 == 0)
				Vfx.raya("FxCintaSombra", cielo, p, 3.4, d.color, 0.4, { entra = 0.07, veces = 2, brillo = 1.8, suma = 0.7, w0 = 0.3 })
			end)
		end
		sonido("explosion", s, 0.6, 1.5)
		sonido("golpazo", s, 0.7, 0.9)
		sacudir(1.1, s)
		if d.rework >= 2 then -- segunda onda: capullos en la orilla
			task.wait(0.3)
			for i = 1, 3 do
				local a = i / 3 * math.pi * 2 + 1.2
				Vfx.brota("FlorSombraB", CFrame.new(s + V(math.cos(a), 0, math.sin(a)) * r * 0.8) * A(0, a, 0), 0.55, { entra = 0.15, queda = 0.6, calor = 0.3, ardor = d.color, color = LILA, trozo = "FxBrillo", brillo = LILA })
			end
			Vfx.piso("FxAro", s, r * 0.3, r * 1.1, 0.4, d.color, { brillo = 2 })
			task.wait(0.75)
		else
			task.wait(1.05)
		end
		-- el sol se va con un último destello
		Vfx.fogonazo(cielo, r * 0.7, d.color, 0.36)
		Vfx.piso("FxAro", s, r * 0.3, r * 1.15, 0.45, LILA, { brillo = 2 })
		luceros(s + ARRIBA * 2, r * 1.5, 14, 1.3, d.color)
	end,
}

-- Garra umbría: tres zarpazos paralelos, cada golpe de otro lado
function Sombra.cerca(d: Vfx.Datos)
	local lado = Vfx.otroLado(d)
	task.wait(0.06)
	local c = Vfx.centroDe(d)
	local base = Vfx.alzado(d, 36 * lado)
	local r = d.alcance * 0.9
	Vfx.tajo(base, r, -84 * lado, 88 * lado, 5, d.color, NEGRO, 0.28, { entra = 0.08, fondo = NEGRO })
	local giro = if d.combo == 3 then 45 elseif lado > 0 then 70 else 20
	local centro = c + d.dir * 6.5 + ARRIBA * 0.6
	local sube = (workspace.CurrentCamera :: Camera).CFrame.UpVector
	local de = V(-d.dir.Z, 0, d.dir.X) * lado
	for i = -1, 1 do -- las tres uñas
		Vfx.corte(centro + (de + sube * 0.8) * i * 1.9, d.alcance * (if i == 0 then 1.15 else 0.95), giro, if i == 0 then LILA else d.color, 0.22)
	end
	tinieblas(c + d.dir * r * 0.6, 2, 2, 0.4)
	Vfx.chispas(c + d.dir * 6, d.dir + base.RightVector * -lado * 0.7, 5 + d.rework * 2, 44, 30, LILA, d.color)
	sonido("tajo", d.pos, 0.8 + azar:NextNumber(0, 0.12))
	sonido("raspar", d.pos, 1.3, 0.4)
end

-- Cuarto golpe seguido: un tentáculo revienta el piso enfrente
function Sombra.cierre(d: Vfx.Datos)
	local p = Vfx.suelo(Vfx.centroDe(d) + d.dir * math.min(d.alcance * 0.7, 12))
	tentaculo(p, azar:NextNumber(0, 6), 0.85 + d.rework * 0.08, 0.5, d.color, true)
	Vfx.fogonazo(p + ARRIBA * 3, 9, d.color, 0.28)
	Vfx.piso("FxAro", p, 1, 9, 0.36, LILA, { brillo = 2.1 })
	Vfx.piso("FxGrietas", p, 2, 7, 1, d.color, { entra = 0.1, brillo = 2.6, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
	bruma(p + ARRIBA * 2, 3, 3, 0.7)
	sonido("golpazo", p, 1, 0.8)
	sacudir(0.35, p)
end

function Sombra.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3)
	if grande then -- el vacío jala hacia dentro mientras revienta en espinas
		local s = Vfx.suelo(pos)
		Vfx.piso("FxOndas", s, radio * 1.4, radio * 0.2, 0.3, LILA, { brillo = 1.7, alto = 0.56, alfa = { 0.6, 0, 0.5 } })
		Vfx.junta(s + ARRIBA * 3, radio * 1.3, 8, LILA, 0.22)
		remolino(s + ARRIBA * 3, radio * 2.2, 0.34, c1, true)
		estalla(s, radio, c1)
		local k = radio / 12.5
		flor(s, k, 0.7, c1, k)
		sonido("succion", pos, 0.8, 0.9)
		sonido("explosion", pos, 0.7, 1.2)
		sacudir(0.6, pos)
		return
	end
	Vfx.fogonazo(pos, 6 + radio, c1, 0.26)
	remolino(pos, 6, 0.3, c1)
	tinieblas(pos, 1.8, 2, 0.5)
	Vfx.chispas(pos, ARRIBA, 6, 40, 90, LILA, c1)
	if pos.Y - Vfx.suelo(pos).Y < 7 then -- a los pies del golpeado sale un tentáculo
		tentaculo(pos, azar:NextNumber(0, 6), 0.45, 0.4, c1)
		Vfx.piso("FxAro", Vfx.suelo(pos), 1, 5 + radio, 0.32, LILA, { brillo = 1.9 })
	end
	sonido("soplo", pos, 0.7, 0.6)
	sonido("golpe", pos, 0.8, 0.5)
end

function Sombra.proyectil(p: BasePart, tam: number, rework: number, c1: Color3)
	local k = 0.62 + tam * 0.135 + rework * 0.07
	local orbe = Vfx.cuerpo("OrbeNegro", LILA)
	Vfx.cola(p, "FxCintaSombra", 3.4 * k, c1, c1, 0.34)
	Vfx.cola(p, "FxCintaSombra", 5 * k, LILA, c1, 0.2, true)
	-- resplandor detrás: sobre él se recorta el orbe
	Vfx.prende(p, CFrame.new(), "FxHalo", { cada = 9, color = c1, tam = { 6.5 * k, 7.5 * k }, vida = { 0.22 }, alfa = { 0.55, 0.5, 1 }, brillo = 1.5, suma = 1, pega = true, z = -1.5 })
	Vfx.prende(p, CFrame.new(0, 0, 0.5 * k), "FxRemolino", { cada = 5, color = c1, tam = { 5 * k, 7.5 * k }, vida = { 0.4 }, alfa = { 0.3, 0.2, 1 }, giro = { 0, 360 }, gira = { 280, 320 }, brillo = 1.8, suma = 0.8, pega = true, z = -1 })
	Vfx.prende(p, CFrame.new(0, 0, 2 * k), "FxHumo", { cada = 14, color = NEGRO, color2 = c1, tam = { 1.6 * k, 2.8 * k, 3 * k }, vida = { 0.3, 0.55 }, vel = { 0, 2 }, abre = 180, giro = { 0, 360 }, brillo = 1, suma = 0.08, alfa = { 0.3, 0.5, 1 } })
	Vfx.prende(p, CFrame.new(), "FxBrillo", { cada = 8 + rework * 5, color = c1, color2 = LILA, tam = { 0.9, 0.6, 0 }, vida = { 0.3, 0.6 }, vel = { 2, 7 }, abre = 180, brillo = 3, suma = 1 })
	return {
		mueve = function(cf: CFrame, giro: number)
			local late = 1 + math.sin(giro * 1.6) * 0.06
			Vfx.colocar(orbe, cf * A(0, 0, giro * 0.5), V(late, late, 1) * k)
		end,
		acaba = function()
			Vfx.quita(orbe)
		end,
	}
end

-- Remate: la flor de espinas se cierra sobre el vencido y revienta
function Sombra.remate(p: Vector3, c1: Color3)
	local s = Vfx.suelo(p)
	Vfx.piso("FxSelloSombra", s, 2, 13, 1.3, c1, { entra = 0.2, gira = -1.2, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	Vfx.piso("FxOndas", s, 15, 2, 0.6, LILA, { brillo = 1.6, alto = 0.56, alfa = { 0.7, 0.2, 0.5 } })
	bruma(s + ARRIBA * 3, 7, 5, 1.2)
	sonido("succion", p, 0.7, 1)
	local corona = Vfx.cuerpo("FlorSombraA", LILA)
	local giro = azar:NextNumber(0, 6)
	local cierra = 0.62
	durante(cierra, function(f)
		if f >= 1 then
			Vfx.quita(corona)
			return
		end
		local abre = math.min(1, f * 6) -- brota abierta y se va cerrando hacia arriba
		local junta = math.max(0, (f - 0.2) / 0.8) ^ 2
		Vfx.colocar(corona, CFrame.new(s) * A(0, giro + junta * 1.6, 0), V(1.05 - 0.72 * junta, (0.3 + 0.7 * abre) * (1 + junta * 0.7), 1.05 - 0.72 * junta))
	end)
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2 + giro
		task.delay(0.1 + i * 0.05, tentaculo, s + V(math.cos(a), 0, math.sin(a)) * 11, a, 0.75, 0.75 - i * 0.05, c1, i % 2 == 0)
	end
	task.wait(cierra)
	Vfx.brota("FlorSombraB", CFrame.new(s) * A(0, giro, 0), 1.05, { entra = 0.08, queda = 0.34, calor = 0.3, ardor = c1, color = LILA, trozo = "FxBrillo", brillo = LILA, desde = V(0.5, 0.7, 0.5) })
	Vfx.fogonazo(s + ARRIBA * 5, 12, c1, 0.3)
	sonido("golpazo", p, 0.8, 0.9)
	task.wait(0.42)
	estalla(s, 13, c1)
	Vfx.pilar(s, 3, 60, LILA, c1, 0.45)
	Vfx.orbitas(s + ARRIBA * 2, 4, 14, 14, 0.9, LILA, c1)
	remolino(s + ARRIBA * 5, 26, 0.5, c1)
	sonido("explosion", p, 0.6, 1.4)
end

return Sombra
