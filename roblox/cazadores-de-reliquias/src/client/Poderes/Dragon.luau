--!strict
-- Dragón: zarpazos de jade, las fauces que se cierran, el dragón que sube enroscado y el que sale entero de la espada.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO = Color3.new(1, 1, 1)
local JADE, HONDO, PALIDO = Color3.fromRGB(35, 225, 170), Color3.fromRGB(8, 96, 84), Color3.fromRGB(200, 255, 232)
local TIERRA = Vfx.TIERRA

-- ===== El dragón armado =====
type Sierpe = { cabeza: { Vfx.Trozo }, quijada: { Vfx.Trozo }, tramos: { { Vfx.Trozo } }, cola: { Vfx.Trozo } }
local function sierpe(n: number, luz: Color3?, velo: Color3?): Sierpe
	local tramos = {}
	for i = 1, n do
		tramos[i] = Vfx.cuerpo(if n >= 6 and (i == 2 or i == n - 2) then "DragonPata" else "DragonCuerpo", luz, nil, velo)
	end
	return { cabeza = Vfx.cuerpo("DragonCabeza", luz, nil, velo), quijada = Vfx.cuerpo("DragonQuijada", luz, nil, velo), tramos = tramos, cola = Vfx.cuerpo("DragonCola", luz, nil, velo) }
end
local function suelta(s: Sierpe)
	Vfx.quita(s.cabeza)
	Vfx.quita(s.quijada)
	Vfx.quita(s.cola)
	for _, x in s.tramos do
		Vfx.quita(x)
	end
end
-- Lo tiende sobre un camino: `camino(u)` = dónde va lo que está u studs detrás del cuello. `boca` en radianes; `talla(u)` adelgaza o esconde.
local function tiende(s: Sierpe, camino: (u: number) -> Vector3, k: number, boca: number, arriba: Vector3?, talla: ((u: number) -> number)?)
	local techo = arriba or ARRIBA
	local function marco(u: number): CFrame
		local p = camino(u)
		local hacia = if u < 0.01 then p - camino(1.5) else camino(u - 1.5) - p
		if hacia.Magnitude < 0.001 then
			hacia = V(0, 0, -1)
		end
		return CFrame.lookAt(p, p + hacia, techo)
	end
	local function tam(u: number): Vector3
		return Vector3.one * k * math.max(0.01, if talla then talla(u) else 1)
	end
	local c = marco(0)
	Vfx.colocar(s.cabeza, c, tam(0))
	Vfx.colocar(s.quijada, c * A(-boca, 0, 0), tam(0))
	local n = #s.tramos
	for i, x in s.tramos do
		local u = (3 + 4 * (i - 1)) * k
		Vfx.colocar(x, marco(u), tam(u) * (1 - 0.28 * i / n))
	end
	local u = (4 * n + 2) * k
	Vfx.colocar(s.cola, marco(u), tam(u) * 0.74)
end

-- Jade que salta: chispas largas y humo hondo detrás para que resalten.
local function salpica(p: Vector3, dir: Vector3, n: number, fuerza: number, c1: Color3, c2: Color3)
	Vfx.chispas(p, dir, n, fuerza, 40, c1, c2)
	Vfx.motas("FxBrillo", Vfx.hacia(p, dir), { n = math.max(2, n // 3), color = c1, color2 = BLANCO, tam = { 0.6, 1.6, 0 }, vida = { 0.3, 0.6 }, vel = { fuerza * 0.2, fuerza * 0.6 }, abre = 70, freno = 3, brillo = 3, suma = 1, gira = { -200, 200 } })
end
local function bruma(p: Vector3, radio: number, n: number, t: number)
	Vfx.vaho(p, radio, n, t, HONDO, JADE, 0.3, 1.2)
end
-- Las fauces: aparecen abiertas, muerden y se apagan. `cf` = el cuello, mirando a −Z.
local function fauces(cf: () -> CFrame, k: number, abre: number, muerde: number, t: number, alMorder: () -> ())
	local mordio = false
	local function boca(f: number): number
		local s = f * t
		return if s < abre then 0.75 * math.min(1, s / (abre * 0.6)) elseif s < muerde then 0.75 * (1 - ((s - abre) / (muerde - abre)) ^ 2) else 0
	end
	local function crece(f: number): number
		return math.min(1, f * t / 0.07) * math.clamp((1 - f) * t / 0.12, 0, 1)
	end
	Vfx.mueve("DragonCabeza", t, function(f)
		if not mordio and f * t >= muerde then
			mordio = true
			task.spawn(alMorder)
		end
		return cf() * A(boca(f) * 0.35, 0, 0), k * crece(f)
	end, { velo = JADE, claro = 0.62 })
	Vfx.mueve("DragonQuijada", t, function(f)
		return cf() * A(-boca(f), 0, 0), k * crece(f)
	end, { velo = JADE, claro = 0.62 })
end

local Dragon = {}
Dragon.usa = { kits = { "PoderDragon" }, dibujos = { "FxCintaEnergia", "FxCintaViento" } }
Dragon.ataques = {
	-- Garra de dragón: tres zarpazos paralelos, cada golpe desde otro lado
	function(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		local ladeo = if d.combo == 3 then 6 elseif d.combo >= 4 then 62 else 36
		task.wait(0.04)
		local base = Vfx.alzado(d, ladeo * lado)
		local r = d.alcance * 0.92
		for i = -1, 1 do
			local puntos = {}
			for j = 0, 5 do
				local a = math.rad((-88 + j * 35) * lado)
				puntos[j + 1] = base * (A(0, a, 0) * V(0, i * 1.7, -r * (1 - math.abs(i) * 0.07)))
			end
			Vfx.cinta("FxCintaFilo", puntos, if i == 0 then 3 else 2.3, if i == 0 then PALIDO else d.color, 0.2, { entra = 0.07 + math.abs(i) * 0.012, brillo = 2.8, color2 = d.color2, queda = 0.03, z = 0.2 })
		end
		local c = Vfx.centroDe(d)
		local frente = base * (A(0, math.rad(20 * lado), 0) * V(0, 0, -r))
		task.wait(0.06)
		Vfx.motas("FxViento", Vfx.hacia(c + d.dir * r * 0.5, d.dir), { n = 2, color = d.color, tam = { 5, 8, 9 }, vida = { 0.2, 0.3 }, vel = { 18, 26 }, abre = 14, freno = 4, alfa = { 0.3, 0.5, 1 }, giro = { 0, 360 }, brillo = 1.5, suma = 0.7 })
		Vfx.estrella(frente, 4.5 + d.rework, PALIDO, 0.16)
		Vfx.halo(c + d.dir * r * 0.7, 9, d.color, 0.2, 1.1)
		salpica(c + d.dir * r * 0.7, d.dir + base.RightVector * lado * 0.6, 6 + d.rework * 2, 44, d.color, d.color2)
		if d.rework > 0 then -- despierta: las garras dejan su marca en el aire
			local cam = workspace.CurrentCamera
			local der, sube = if cam then cam.CFrame.RightVector else V(-d.dir.Z, 0, d.dir.X), if cam then cam.CFrame.UpVector else ARRIBA
			local centro = c + d.dir * r * 0.75 + ARRIBA
			local largo, va = (der * -lado + sube * 0.8).Unit, (der * lado * 0.8 + sube).Unit
			for i = -1, 1 do
				local p = centro + va * i * (1.5 + d.rework * 0.3)
				Vfx.raya("FxCintaFilo", p - largo * (4 + d.rework), p + largo * (4 + d.rework), 1.5, BLANCO, 0.2, { entra = 0.05, brillo = 3, color2 = d.color, w0 = 0.2, queda = 0.05 })
			end
		end
		sonido("tajo", d.pos, 1.2 + azar:NextNumber(0, 0.2))
		if d.combo % 2 == 0 then
			sonido("raspar", d.pos, 1.7, 0.35)
		end
	end,
	-- Colmillo: la cabeza del dragón la lleva, su cuerpo queda por el camino y las fauces se cierran al llegar
	function(d: Vfx.Datos)
		local s, fin = Vfx.suelo(d.pos), d.pos + d.dir * d.largo
		local k = 0.85 + d.rework * 0.07
		Vfx.fogonazo(d.pos + ARRIBA, 5, d.color, 0.2)
		Vfx.polvo(d.pos, 6, 4)
		sonido("rugido", d.pos, 1.5, 0.7)
		sonido("soplo", d.pos, 1.2)
		fauces(function()
			local c = Vfx.centroDe(d)
			return CFrame.lookAt(c, c + d.dir) * CFrame.new(0, 1.6, -1.5)
		end, k, 0.17, 0.24, 0.85, function()
			local q = Vfx.suelo(fin)
			local p = Vfx.centroDe(d) + d.dir * 5 * k
			Vfx.fogonazo(p, 10 + d.rework * 2, d.color, 0.3)
			Vfx.corte(p, d.radio * 2.6, 20, PALIDO, 0.24)
			Vfx.corte(p, d.radio * 2.6, 110, d.color, 0.26)
			Vfx.piso("FxAro", q, 2, d.radio * 1.2, 0.4, d.color, { brillo = 2 })
			Vfx.piso("FxGrietas", q + d.dir * 3, 2, d.radio, 1, d.color, { entra = 0.1, brillo = 2.6, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
			salpica(p, d.dir + ARRIBA * 0.4, 14, 60, d.color, d.color2)
			bruma(q + ARRIBA * 2, 4, 4, 0.9)
			sonido("golpazo", fin, 1.3, 0.8)
			sonido("acero", fin, 0.8, 0.6)
			sacudir(0.4, fin)
		end)
		Vfx.raya("FxCintaEnergia", d.pos + ARRIBA, fin + ARRIBA, 6.5, d.color, 0.45, { entra = 0.18, veces = 2, corre = -3, brillo = 2, w0 = 0.3, color2 = d.color2 })
		Vfx.raya("FxCintaViento", d.pos - d.dir * 3, fin, 9, PALIDO, 0.4, { entra = 0.16, veces = 1.5, corre = -2.5, brillo = 1.6, w0 = 0.4 })
		local n = 5 + d.rework
		for i = 1, n do -- el cuerpo de luz que deja
			task.delay(0.02 + i / n * 0.1, function()
				local p = s + d.dir * (d.largo * (i - 0.9) / n) + ARRIBA * (2.2 + math.sin(i * 1.3) * 0.9)
				Vfx.brota(if i == 2 then "DragonPata" else "DragonCuerpo", CFrame.lookAt(p, p + d.dir), k * (0.6 + 0.3 * i / n), { entra = 0.07, queda = 0.42 - i * 0.03, calor = 0.1, sale = "rompe", trozo = "FxBrillo", brillo = d.color, desde = V(0.3, 0.3, 0.6) })
				Vfx.aro(p, d.dir, 3 + i * 0.4, if i % 2 == 0 then d.color else d.color2, 0.3, 1.6)
			end)
		end
	end,
	-- Espiral ascendente: el dragón sale del piso y sube enroscado; pega al subir y al abrirse
	function(d: Vfx.Datos)
		local r = d.radio
		local pie = Vfx.suelo(d.pos)
		local k = 0.6 + d.rework * 0.05
		local n = 11
		Vfx.piso("FxSelloDragon", pie, 2, r * 0.78, 1.05, d.color, { entra = 0.18, gira = -2.6, brillo = 1.3 })
		Vfx.halo(pie + ARRIBA, 8, d.color, 0.24)
		bruma(pie + ARRIBA, r * 0.4, 5, 1)
		sonido("rugido", d.pos, 1.2, 0.9)
		sonido("viento", d.pos, 1.3, 0.8)
		local dragon = sierpe(n)
		local radio, a0, dura = r * 0.5, math.atan2(d.dir.Z, d.dir.X) + 2.4, 0.98
		local largo = (4 * n + 8) * k
		local centro = pie
		durante(dura, function(f)
			if f >= 1 then
				suelta(dragon)
				return
			end
			centro = Vfx.suelo(Vfx.centroDe(d))
			local t = f * dura
			local cabeza = 14 + (largo + 52) * (1 - (1 - f) ^ 2.2)
			local abre = 1 + math.clamp((t - 0.38) / 0.22, 0, 1) ^ 0.6 * 0.75
			tiende(dragon, function(u)
				local x = cabeza - u
				local a = a0 + x / (radio * abre)
				return centro + V(math.cos(a) * radio * abre, x * 0.3 - 1.5, math.sin(a) * radio * abre)
			end, k, 0.35 + math.clamp((t - 0.3) / 0.12, 0, 1) * 0.4, nil, function()
				return math.clamp((1 - f) * dura / 0.14, 0, 1)
			end)
		end)
		task.wait(0.12)
		for golpe = 1, 2 do
			local c = Vfx.suelo(Vfx.centroDe(d))
			Vfx.piso("FxOndas", c, r * 0.3, r * 1.1, 0.5, d.color, { brillo = 1.1, alto = 0.56, giro = golpe })
			Vfx.piso("FxAro", c, r * 0.3, r * 1.12, 0.36, d.color2, { brillo = 1.4 })
			Vfx.espiral("FxCintaViento", c + ARRIBA * 0.5, r * (0.35 + golpe * 0.25), r * (0.5 + golpe * 0.22), 9 + golpe * 4, 1.1, 2 + math.min(1, d.rework), 3.4, d.color, d.color2, 0.3, { entra = 0.2, brillo = 1.3, corre = -2 })
			for i = 1, 5 do
				local fuera = A(0, i / 5 * math.pi * 2 + golpe, 0).LookVector
				Vfx.rachas(c + fuera * r * 0.6 + ARRIBA * 2, fuera + ARRIBA * 0.7, 1, 7, 32, 12, d.color)
			end
			Vfx.polvo(c, 7, r * 0.5)
			sonido("filo", d.pos, 0.8 + golpe * 0.25, 0.8)
			sacudir(0.25 + golpe * 0.15, c)
			if golpe == 2 then -- se abre: ruge arriba y suelta jade
				local alto = c + ARRIBA * 13
				Vfx.halo(alto, r * 0.7, d.color, 0.34, 1.2)
				Vfx.estrella(alto, r * 0.4, PALIDO, 0.24)
				salpica(alto, ARRIBA, 16 + d.rework * 4, 60, d.color, d.color2)
				Vfx.orbitas(c + ARRIBA * 2, 2 + d.rework, r * 0.95, 14, 0.7, d.color, d.color2)
				sonido("rugido", d.pos, 0.9, 1.2)
			end
			task.wait(0.25)
		end
		task.wait(0.3)
		Vfx.quiebra(CFrame.new(centro + ARRIBA * 15), V(r, 8, r), "FxBrillo", d.color, 16)
		bruma(centro + ARRIBA * 14, r * 0.4, 5, 0.8)
	end,
	-- Dragón celeste: junta jade en la hoja y lo suelta (el dragón es lo que vuela)
	function(d: Vfx.Datos)
		Vfx.piso("FxSelloDragon", d.pos, 8, 4.5, 0.6, d.color, { entra = 0.3, gira = 2.6, brillo = 1.9, alfa = { 0.5, 0.1, 0.2, 1 } })
		Vfx.junta(d.pos + ARRIBA * 2, 10, 9, d.color, 0.3)
		Vfx.halo(d.pos + ARRIBA * 2, 10, d.color2, 0.3, 1.3)
		sonido("succion", d.pos, 1.5, 0.6)
		task.wait(0.28)
		local c = Vfx.centroDe(d)
		local boca = c + d.dir * 4 + ARRIBA * 2
		Vfx.fogonazo(boca, 13 + d.rework * 2, d.color, 0.32)
		for i = 0, 2 do
			Vfx.aro(boca + d.dir * i * 3, d.dir, 5 + i * 2.2, if i == 1 then PALIDO else d.color, 0.3 + i * 0.05)
		end
		Vfx.tajo(Vfx.alzado(d, 58), 10, -96, 100, 5, d.color, d.color2, 0.3, { entra = 0.08, brillo = 1.1 })
		Vfx.rachas(c + d.dir * 5, d.dir, 4, 9, 50, 30, d.color)
		salpica(boca, d.dir, 14, 80, d.color, d.color2)
		Vfx.polvo(c, 8, 5)
		sonido("rugido", d.pos, 0.85, 1.5)
		sonido("filo", d.pos, 0.7, 1)
		sacudir(0.5, d.pos)
	end,
}

-- Cuarto golpe seguido: las fauces de luz se cierran sobre lo que hay enfrente
function Dragon.cierre(d: Vfx.Datos)
	local r = math.clamp(d.alcance, 9, 15)
	local k = r / 13
	local c = Vfx.centroDe(d)
	local cuello = CFrame.lookAt(c + d.dir * (r * 0.72 - 6 * k) + ARRIBA * 1.2, c + d.dir * 40)
	sonido("rugido", d.pos, 1.6, 0.7)
	fauces(function()
		return cuello
	end, k, 0.06, 0.13, 0.42, function()
		local p = c + d.dir * r * 0.72
		Vfx.fogonazo(p, r * 0.8, d.color, 0.28)
		Vfx.corte(p, r * 1.4, 20, PALIDO, 0.26)
		Vfx.corte(p, r * 1.4, 110, d.color, 0.28)
		Vfx.crater(p, 3.6, d.color, TIERRA, 0.7)
		salpica(p, d.dir + ARRIBA * 0.4, 14, 66, d.color, d.color2)
		bruma(p, 3.5, 3, 0.8)
		sonido("golpazo", p, 1.2, 0.9)
		sonido("acero", p, 0.9, 0.6)
		sacudir(0.35, p)
	end)
end

-- El dragón entero: ondula tras su cabeza, con melena de chispas, y va partiendo el piso
function Dragon.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = tam / 6.6 * (1 + rework * 0.08)
	local dragon = sierpe(10)
	Vfx.cola(p, "FxCintaEnergia", 8 * k, c1, c2, 0.45)
	Vfx.cola(p, "FxCintaViento", 13 * k, PALIDO, c1, 0.3, true)
	Vfx.prende(p, CFrame.new(0, 2 * k, 2), "FxRaya", { cada = 34, color = c2, color2 = PALIDO, tam = { 1.8, 1.3, 0 }, vida = { 0.25, 0.5 }, vel = { 8, 26 }, abre = 180, cae = 8, mira = Enum.ParticleOrientation.VelocityParallel, estira = { -0.8 }, brillo = 3, suma = 1 })
	Vfx.prende(p, CFrame.new(0, 2 * k, 6), "FxHumo", { cada = 16, color = HONDO, color2 = c1, tam = { 3 * k, 5.5 * k, 6 * k }, vida = { 0.4, 0.7 }, vel = { 0, 3 }, abre = 180, brillo = 1.2, suma = 0.3, alfa = { 0.3, 0.55, 1 }, giro = { 0, 360 } })
	local lleva, desde = 0, 0
	return {
		mueve = function(cf: CFrame, giro: number, avance: number)
			lleva += avance
			desde += avance
			tiende(dragon, function(u)
				local x, fuerza = lleva - u, math.min(1, 0.2 + u / (14 * k))
				return cf * V(math.sin(x * 0.11) * 3.4 * k * fuerza, (2.6 + math.sin(x * 0.15 + 1) * 3.2 * fuerza) * k, u)
			end, k, 0.3 + math.sin(giro * 0.8) * 0.22, nil, function(u)
				return if u > lleva + 2 then 0.01 else 1
			end)
			if desde > 8 then
				desde = 0
				local q = cf.Position + cf.RightVector * azar:NextNumber(-3, 3)
				if q.Y < 9 then
					Vfx.piso("FxGrietas", q, 2, 5.5 * k, 0.9, c1, { entra = 0.08, brillo = 2.6, alfa = { 0, 0.2, 0.6, 1 }, giro = azar:NextNumber(0, 6) })
					Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, Vfx.suelo(q) + ARRIBA * 0.5, 2, 5, 0.45, 0.5, { tinte = TIERRA })
					Vfx.polvo(q, 3, 3)
				end
			end
		end,
		acaba = function()
			suelta(dragon)
		end,
	}
end

-- Revienta en un remolino de jade
function Dragon.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	local s = Vfx.suelo(pos)
	if not grande then
		Vfx.fogonazo(pos, 6 + radio, c1, 0.28)
		Vfx.corte(pos, radio * 3, 30, PALIDO, 0.24)
		salpica(pos, ARRIBA, 8, 40, c1, c2)
		sonido("golpe", pos, 1.3, 0.7)
		return
	end
	local alto = pos + ARRIBA * 2
	Vfx.fogonazo(alto, radio * 1.5, c1, 0.4)
	Vfx.rayos(alto, radio * 0.5, radio * 1.6, PALIDO, 0.3)
	Vfx.espiral("FxCintaEnergia", s + ARRIBA * 0.5, radio * 0.25, radio * 1.05, 15, 1.5, 3, 4.2, c1, c2, 0.4, { entra = 0.2, brillo = 2.2, queda = 0.1 })
	Vfx.espiral("FxCintaViento", s + ARRIBA * 0.5, radio * 0.9, radio * 0.4, 20, 1.2, 2, 5, PALIDO, c1, 0.34, { entra = 0.24, brillo = 1.6 })
	Vfx.piso("FxSelloDragon", s, radio * 0.3, radio * 1.1, 0.9, c1, { entra = 0.16, gira = -3, brillo = 2 })
	Vfx.piso("FxAro", s, 2, radio * 1.3, 0.45, PALIDO, { brillo = 2.2 })
	Vfx.crater(s, radio * 0.7, c1, TIERRA, 0.9)
	Vfx.vuelan({ "DragonCuerpo" }, alto, 4, radio * 0.9, 0.5, 0.7)
	salpica(alto, ARRIBA, 20, 80, c1, c2)
	bruma(alto, radio * 0.5, 6, 1.1)
	Vfx.orbitas(s + ARRIBA * 2, 4, radio * 1.1, 14, 0.8, c1, c2)
	sonido("explosion", pos, 1.1, 1)
	sonido("rugido", pos, 0.8, 1.2)
	sacudir(0.7, pos)
end

-- Remate: el dragón cae en picada sobre el vencido y se hunde en el piso
function Dragon.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	local k = 1.15
	local de = s + ARRIBA * 52 - dir * 22
	local baja = (s - ARRIBA * 3 - de).Unit
	local lado = baja:Cross(dir).Unit
	local hasta, dura = (s - de).Magnitude, 0.85
	local llega = 0.32
	local dragon = sierpe(10)
	Vfx.piso("FxSelloDragon", s, 3, 13, 1.5, c1, { entra = 0.2, gira = 1.4, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	Vfx.raya("FxCintaEnergia", de, s, 9, c1, 0.4, { entra = llega, veces = 2, corre = 3, brillo = 2, w0 = 0.2, color2 = c2 })
	sonido("rugido", p, 1, 1.4)
	durante(dura, function(f)
		if f >= 1 then
			suelta(dragon)
			return
		end
		local cabeza = hasta * f * dura / llega
		tiende(dragon, function(u)
			local x = cabeza - u
			local suelto = math.clamp((hasta - x) / 30, 0, 1)
			return de + baja * x + (lado * math.sin(x * 0.16) + dir * math.cos(x * 0.16)) * 3.4 * suelto
		end, k, 0.6, dir, function(u)
			return if cabeza - u > hasta + 1 or cabeza - u < 0 then 0.01 else 1
		end)
	end)
	task.wait(llega)
	Vfx.pilar(s, 3.2, 60, c1, c2, 0.5)
	Vfx.fogonazo(s + ARRIBA * 4, 17, c1, 0.42)
	Vfx.crater(s, 10, c1, TIERRA, 1)
	Vfx.piso("FxAro", s, 4, 19, 0.5, PALIDO, { brillo = 2.2 })
	Vfx.espiral("FxCintaEnergia", s + ARRIBA * 0.5, 4, 13, 16, 1.4, 3, 4.5, c1, c2, 0.4, { entra = 0.22, brillo = 2.2, queda = 0.15 })
	salpica(s + ARRIBA * 2, ARRIBA, 22, 90, c1, c2)
	bruma(s + ARRIBA * 2, 7, 6, 1.2)
	Vfx.polvo(s, 10, 8)
	sonido("golpazo", s, 0.7, 1.4)
	sonido("derrumbe", s, 1.2, 0.7)
	sacudir(0.9, s)
	task.wait(0.5)
	Vfx.orbitas(s + ARRIBA * 2, 5, 14, 16, 0.8, c1, c2)
	Vfx.piso("FxOndas", s, 4, 16, 0.6, c1, { brillo = 1.6, alto = 0.56 })
end

return Dragon
