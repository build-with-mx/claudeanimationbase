--!strict
-- Runas: la piedra tallada que vuela, el círculo de monolitos, el salto que cae como roca y el coloso que despierta bajo el piso.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO = Color3.new(1, 1, 1)
local TURQUESA, CLARO, BRASA = Color3.fromRGB(23, 242, 212), Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 96, 22)
local TIERRA = Color3.fromRGB(196, 170, 128)
local ROCAS = { "Roca1", "Roca2", "Roca3" }

-- Símbolos que flotan hacia `dir`.
local function glifos(p: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, color: Color3, area: Vector3?)
	Vfx.motas("FxGlifos", Vfx.hacia(p, dir), { n = n, color = color, color2 = BLANCO, area = area, tam = { tam * 0.5, tam, tam * 0.9 }, vida = { 0.55, 1 }, vel = { fuerza * 0.4, fuerza }, abre = abre, freno = 2, alfa = { 0, 0, 0.2, 1 }, brillo = 2.6, suma = 1 })
end
-- Piedra que revienta: pedazos, polvo y esquirlas.
local function pedrada(p: Vector3, radio: number, n: number)
	Vfx.vuelan(ROCAS, p, n, radio, 0.3 + radio * 0.05, 0.7, { tinte = TIERRA })
	Vfx.polvo(p, 4 + n, radio * 0.6, TIERRA)
	Vfx.motas("FxRoca", CFrame.new(p), { n = n + 2, color = TIERRA, tam = { 1.1, 0.9, 0 }, vida = { 0.4, 0.8 }, vel = { radio * 1.5, radio * 4 }, abre = 180, sube = 10, cae = 50, freno = 1, giro = { 0, 360 }, gira = { -300, 300 }, brillo = 1.4, suma = 0 })
end
-- Losa que revienta el piso al rojo vivo.
local function losa(nombre: string, p: Vector3, hacia: Vector3, k: Vector3 | number, queda: number)
	Vfx.brota(nombre, CFrame.lookAt(Vfx.suelo(p), Vfx.suelo(p) + hacia), k, { entra = 0.12, queda = queda, calor = 0.1, ardor = BRASA, sale = "rompe", trozo = "FxRoca", brillo = TIERRA, pedazos = ROCAS, desde = V(0.5, 0.05, 0.4) })
end
-- El puño del coloso cae del cielo con los nudillos por delante.
local function puno(s: Vector3, k: number, dir: Vector3, alto: number, t: number, queda: number, color: Color3, alLlegar: () -> ())
	local fin = s + ARRIBA * 6 * k
	Vfx.raya("FxCintaEnergia", fin + ARRIBA * (alto + 8), fin, 8 * k, color, 0.3, { entra = t, veces = 1.5, corre = 3, brillo = 1.8, w0 = 0.15 })
	Vfx.lanza("PunoColoso", CFrame.lookAlong(fin + ARRIBA * alto, -ARRIBA, dir), CFrame.lookAlong(fin, -ARRIBA, dir), k, t, { queda = queda, alLlegar = alLlegar })
end
-- Lo que deja un golpe de piedra contra el piso.
local function impacto(s: Vector3, r: number, c1: Color3, c2: Color3, fuerza: number, sinOndas: boolean?)
	if sinOndas then
		Vfx.halo(s + ARRIBA * 2, 9, c1, 0.3, 1.2)
	else
		Vfx.fogonazo(s + ARRIBA * 2, math.min(r * 0.9, 10), c1, 0.32)
	end
	Vfx.piso("FxAro", s, r * 0.2, r * 1.1, 0.4, CLARO, { brillo = if sinOndas then 1.3 else 2.2 })
	if not sinOndas then
		Vfx.piso("FxOndas", s, r * 0.3, r * 1.1, 0.6, c1, { brillo = 1.5, alto = 0.56 })
	end
	Vfx.piso("FxGrietas", s, r * 0.3, r, 1.3, c2, { entra = 0.1, brillo = if sinOndas then 1.6 else 2.8, alfa = { 0, 0, 0.4, 1 }, giro = azar:NextNumber(0, 6) })
	pedrada(s + ARRIBA, r * 0.8, math.floor(r * 0.6))
	glifos(s + ARRIBA, ARRIBA, math.floor(3 + r * 0.3), 16, 50, 2, TURQUESA, V(r, 0.5, r))
	sonido("rocas", s, 0.9, 1)
	sonido("golpazo", s, 0.8 + azar:NextNumber(0, 0.2), fuerza)
	sacudir(fuerza, s)
end

local Runas = {}
Runas.usa = { kits = { "PoderColoso", "PoderRoca" }, dibujos = { "FxGlifos", "FxRoca" } }
Runas.ataques = {
	-- Fragmento rúnico: un círculo de runas se abre frente a la mano y de ahí sale la piedra
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 3
		Vfx.lamina("FxSelloRunas", Vfx.hacia(p, d.dir), 1.5, 7 + d.rework * 0.8, 0.4, d.color, { entra = 0.1, gira = 1.5, brillo = 2.2, alfa = { 0, 0, 0.3, 1 } })
		Vfx.estrella(p, 5 + d.rework * 1.5, CLARO, 0.2)
		Vfx.halo(p, 6, d.color, 0.2)
		glifos(p, d.dir, 3 + d.rework * 2, 14, 60, 1.4, TURQUESA)
		Vfx.motas("FxRoca", Vfx.hacia(p, d.dir), { n = 3, color = TIERRA, tam = { 0.8, 0.6, 0 }, vida = { 0.3, 0.5 }, vel = { 10, 24 }, abre = 50, cae = 40, giro = { 0, 360 }, gira = { -300, 300 }, brillo = 1.3, suma = 0 })
		sonido("rocas", d.pos, 1.7, 0.5)
		sonido("magia", d.pos, 1.5, 0.3)
	end,
	-- Círculo rúnico: el sello avisa, brotan los monolitos en círculo y sube el pilar de glifos
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		Vfx.piso("FxSelloRunas", s, 2, r, 1.7, d.color, { entra = 0.4, gira = 1.2, brillo = 1.9, alto = 0.5, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.25, 0.45, TURQUESA, { brillo = 1.4, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		glifos(s + ARRIBA, ARRIBA, 6, 6, 20, 1.6, TURQUESA, V(r * 1.4, 0.5, r * 1.4))
		sonido("magia", s, 0.9, 0.7)
		sonido("retumbo", s, 1.2, 0.6)
		task.wait(0.47)
		local n = 5 + math.min(1, d.rework)
		local giro = azar:NextNumber(0, 6)
		for i = 1, n do
			local a = giro + i / n * math.pi * 2
			local fuera = V(math.cos(a), 0, math.sin(a))
			task.delay(azar:NextNumber(0, 0.03), function()
				Vfx.brota(if i % 2 == 0 then "MonolitoA" else "MonolitoB", CFrame.lookAt(s + fuera * r * 0.82, s), r / 10 * (1 + d.rework * 0.06), { entra = 0.12, queda = 0.95, calor = 0.3, ardor = TURQUESA, sale = "hunde", desde = V(0.8, 0.05, 0.8) })
				Vfx.polvo(s + fuera * r * 0.82, 2, 2.5, TIERRA)
			end)
		end
		if d.rework >= 2 then
			losa("ColumnaRoca", s, d.dir, r / 16, 0.8)
		end
		Vfx.pilar(s, r * 0.3, 46, d.color, d.color2, 0.55)
		Vfx.motas("FxGlifos", CFrame.new(s + ARRIBA), { cada = 26, dura = 0.6, color = TURQUESA, color2 = BLANCO, area = V(r * 0.7, 0.5, r * 0.7), tam = { 1.4, 2.4, 2 }, vida = { 0.6, 0.9 }, vel = { 20, 34 }, abre = 4, alfa = { 0, 0, 0.3, 1 }, brillo = 2.6, suma = 1 })
		impacto(s, r, d.color, d.color2, 0.6)
		Vfx.rayos(s + ARRIBA * 3, r * 0.4, r * 1.3, CLARO, 0.3)
		Vfx.motas("FxRoca", CFrame.new(s + ARRIBA), { n = 9, color = TIERRA, area = V(r * 1.3, 0.5, r * 1.3), tam = { 1.2, 1.5, 0.8 }, vida = { 0.7, 1 }, vel = { 14, 22 }, abre = 6, freno = 2.4, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 1.4, suma = 0 })
		sonido("ascenso", s, 1.2, 0.6)
		task.wait(0.5)
		Vfx.orbitas(s + ARRIBA * 2, 2 + d.rework, r, 13, 0.6, TURQUESA, d.color)
	end,
	-- Salto del coloso: cae como una roca; el puño de piedra aplasta con ella y el piso se abre en losas
	function(d: Vfx.Datos)
		local fin = Vfx.suelo(d.pos + d.dir * d.largo)
		local r = d.radio
		Vfx.fogonazo(d.pos, 6, d.color, 0.24)
		Vfx.polvo(d.pos, 8, 5, TIERRA)
		Vfx.piso("FxAro", d.pos, 1, 6, 0.3, d.color, { brillo = 1.8 })
		Vfx.raya("FxCintaEnergia", d.pos, fin + ARRIBA * 3, 6, d.color, 0.4, { entra = 0.17, veces = 2, corre = -3, brillo = 1.9, w0 = 0.3, color2 = d.color2 })
		Vfx.piso("FxSelloRunas", fin, r * 1.1, r * 0.5, 0.24, TURQUESA, { brillo = 1.8, alfa = { 0.6, 0.1, 0.3 } })
		sonido("soplo", d.pos, 0.9)
		task.wait(0.07)
		puno(fin + d.dir * 7, r / 8 * (0.7 + d.rework * 0.05), d.dir, 30, 0.13, 0.22, d.color, function()
			impacto(fin, r, d.color, d.color2, 0.7)
			Vfx.crater(fin, r * 0.75, d.color2, TIERRA, 1)
			local n = 4 + d.rework
			for i = 1, n do
				local a = i / n * math.pi * 2 + 0.6
				local fuera = V(math.cos(a), 0, math.sin(a))
				losa(if i % 2 == 0 then "OlaRoca2" else "OlaRoca1", fin + fuera * r * 0.72, fuera, r / 8 * 0.8, 0.7 + i * 0.04)
			end
			sonido("derrumbe", fin, 1.3, 0.6)
		end)
	end,
	-- Despertar del coloso: un puño cae a la izquierda, otro a la derecha, y al final asoma la cabeza y todo el piso revienta
	function(d: Vfx.Datos)
		local r = d.radio
		local k = r / 21
		local pie = Vfx.suelo(d.pos)
		local lado = V(-d.dir.Z, 0, d.dir.X)
		Vfx.piso("FxSelloRunas", pie, 3, r, 2.2, d.color, { entra = 0.38, gira = -1.2, brillo = 1.7, alto = 0.5, alfa = { 0, 0.15, 0.2, 0.25, 1 } })
		glifos(pie + ARRIBA, ARRIBA, 8, 8, 20, 2, TURQUESA, V(r * 1.3, 0.5, r * 1.3))
		Vfx.polvo(pie, 8, r * 0.4, TIERRA)
		sonido("retumbo", pie, 0.7, 1.2)
		sonido("magia", pie, 0.7, 0.6)
		sacudir(0.3, pie)
		local cae = 0.15
		for golpe = 1, 2 do
			task.delay(0.4 * golpe - cae, function()
				local c = Vfx.suelo(Vfx.centroDe(d))
				local s = c + lado * (if golpe == 1 then -1 else 1) * r * 0.55 + d.dir * r * 0.5
				puno(s, k * (1.1 + d.rework * 0.1), d.dir, 44, cae, 0.42, d.color, function()
					impacto(s, r * 0.5, d.color, d.color2, 0.7)
					Vfx.crater(s, 7 * k, d.color2, TIERRA, 0.9)
					Vfx.piso("FxOndas", c, r * 0.3, r * 1.1, 0.6, d.color, { brillo = 1.5, alto = 0.56, giro = golpe })
					Vfx.piso("FxAro", c, r * 0.3, r * 1.1, 0.4, d.color2, { brillo = 1.9 })
					for i = 1, 3, 2 do
						local a = math.atan2(d.dir.Z, d.dir.X) + (i - 2) * 1.2 + (if golpe == 1 then -1.2 else 1.2)
						local fuera = V(math.cos(a), 0, math.sin(a))
						losa(if i == 2 then "OlaRoca3" else "OlaRoca2", s + fuera * 9 * k, fuera, k * 0.95, 0.6)
					end
				end)
			end)
		end
		-- la cabeza asoma enfrente, de cara a quien la despertó
		task.wait(1.2 - 0.2)
		local c = Vfx.suelo(Vfx.centroDe(d))
		local frente = c + d.dir * r * 0.62
		Vfx.brota("CabezaColoso", CFrame.lookAt(frente, c), k * (1.15 + d.rework * 0.08), { entra = 0.2, queda = 1.05, calor = 0, sale = "hunde", desde = V(0.9, 0.04, 0.9) })
		Vfx.alumbra(frente - d.dir * 8 + ARRIBA * 10, 50, TURQUESA, 4, 1.2)
		sonido("derrumbe", c, 0.7, 1.2)
		task.wait(0.2)
		for _, i in { -3, -2, 2, 3 } do -- losas a los lados: atrás y al centro queda libre la vista
			local a = math.atan2(d.dir.Z, d.dir.X) + i * 0.6
			local fuera = V(math.cos(a), 0, math.sin(a))
			losa(if i % 2 == 0 then "OlaRoca3" else "OlaRoca2", c + fuera * r * 0.85, fuera, k * 0.95, 0.7 + math.abs(i) * 0.05)
		end
		Vfx.brota("FlorRoca", CFrame.new(c + d.dir * r * 0.5) * A(0, azar:NextNumber(0, 6), 0), V(r / 15.5 * 0.55, 0.6, r / 15.5 * 0.55), { entra = 0.14, queda = 0.85, calor = 0.1, ardor = BRASA, sale = "rompe", trozo = "FxRoca", brillo = TIERRA, pedazos = ROCAS, desde = V(0.3, 0.05, 0.3) })
		impacto(c, r, d.color, d.color2, 1.1, true)
		Vfx.pilar(frente + d.dir * 6, 1.8, 60, TURQUESA, d.color, 0.4)
		Vfx.motas("FxGlifos", CFrame.new(c + ARRIBA), { n = 8, color = TURQUESA, color2 = BLANCO, area = V(r * 1.5, 0.5, r * 1.5), tam = { 1.6, 2.8, 2.2 }, vida = { 0.7, 1.1 }, vel = { 10, 24 }, abre = 8, alfa = { 0, 0, 0.3, 1 }, brillo = 2.6, suma = 1 })
		Vfx.orbitas(c + ARRIBA * 2, 3 + d.rework * 2, r, 14, 0.9, d.color, TURQUESA)
		sonido("explosion", c, 0.7, 1)
		sonido("leon", frente, 0.6, 0.8)
	end,
}

-- Puñetazo de roca: un puño de piedra sale del brazo y revienta enfrente
function Runas.cerca(d: Vfx.Datos)
	local lado = Vfx.otroLado(d)
	task.wait(0.06)
	local c = Vfx.centroDe(d)
	local der = V(-d.dir.Z, 0, d.dir.X) * lado * 1.2
	local k = 0.55 + d.rework * 0.05 + (if d.combo >= 4 then 0.12 else 0)
	local fin = c + d.dir * (d.alcance - 6 * k) + der * 0.4
	Vfx.lamina("FxSelloRunas", Vfx.hacia(c + d.dir * 2.5 + der, d.dir), 0.8, 3.4 + d.rework * 0.6, 0.3, d.color, { entra = 0.08, gira = lado * 1.5, brillo = 2.2, alfa = { 0, 0, 0.3, 1 } })
	Vfx.raya("FxCintaEnergia", c + d.dir + der, fin, 9 * k, d.color, 0.24, { entra = 0.07, brillo = 2, w0 = 0.3, color2 = d.color2 })
	Vfx.lanza("PunoColoso", CFrame.lookAt(c + d.dir * 2 + der, fin), CFrame.lookAt(fin, fin + d.dir), k, 0.08, {
		sentido = Enum.EasingDirection.Out, queda = 0.12,
		alLlegar = function()
			local p = fin + d.dir * 5 * k
			Vfx.fogonazo(p, 6 + d.rework, d.color, 0.24)
			Vfx.aro(p, d.dir, 4 + d.rework * 0.6, CLARO, 0.26)
			Vfx.corte(p, d.alcance * 0.9, if lado > 0 then 90 else 0, d.color, 0.22)
			pedrada(p, 4, 3 + d.rework)
			glifos(p, d.dir, 2 + d.rework, 12, 60, 1.3, TURQUESA)
		end,
	})
	sonido("golpe", d.pos, 0.8 + azar:NextNumber(0, 0.15))
	sonido("rocas", d.pos, 1.5, 0.4)
end

-- Cuarto golpe seguido: de cerca, un puño enorme cae del cielo; de lejos, el círculo de runas se abre en grande
function Runas.cierre(d: Vfx.Datos)
	local c = Vfx.centroDe(d)
	if d.alcance > 30 then
		local p = c + d.dir * 3.5
		Vfx.lamina("FxSelloRunas", Vfx.hacia(p, d.dir), 1.5, 7, 0.45, TURQUESA, { entra = 0.12, gira = -2, brillo = 2.2, alfa = { 0, 0, 0.3, 1 } })
		Vfx.aro(p + d.dir * 2, d.dir, 5, d.color, 0.3)
		glifos(p, d.dir, 8, 26, 50, 1.8, TURQUESA)
		Vfx.estrella(p, 9, CLARO, 0.24)
		return
	end
	local s = Vfx.suelo(c + d.dir * d.alcance * 0.62)
	puno(s, 0.8, d.dir, 30, 0.1, 0.3, d.color, function()
		impacto(s, 6.5, d.color, d.color2, 0.5)
		Vfx.crater(s, 4, d.color2, TIERRA, 0.8)
		for _, lado in { -1, 1 } do
			local fuera = (d.dir * 0.5 + V(-d.dir.Z, 0, d.dir.X) * lado).Unit
			losa("OlaRoca1", s + fuera * 5.5, fuera, 0.9, 0.55)
		end
	end)
end

-- La piedra tallada vuela girando, con sus runas encendidas
function Runas.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = 0.8 + tam * 0.1 + rework * 0.1
	local piedra = Vfx.cuerpo("PiedraRuna")
	local chicas = {}
	for i = 1, rework * 2 do
		chicas[i] = Vfx.cuerpo("PiedraRuna")
	end
	Vfx.cola(p, "FxCintaEnergia", 3 * k, c1, c2, 0.3)
	Vfx.prende(p, CFrame.new(), "FxGlifos", { cada = 13, color = TURQUESA, color2 = BLANCO, tam = { 0.8, 1.5, 1.2 }, vida = { 0.4, 0.7 }, vel = { 1, 5 }, abre = 180, alfa = { 0, 0, 0.3, 1 }, brillo = 2.6, suma = 1 })
	Vfx.prende(p, CFrame.new(), "FxHalo", { cada = 12, color = c1, tam = { 4 * k, 3 * k }, vida = { 0.12, 0.16 }, alfa = { 0.4, 1 }, brillo = 1.4, suma = 1, pega = true })
	Vfx.prende(p, CFrame.new(), "FxRoca", { cada = 10, color = TIERRA, tam = { 0.7, 0.5, 0 }, vida = { 0.3, 0.5 }, vel = { 2, 8 }, abre = 180, cae = 30, giro = { 0, 360 }, gira = { -300, 300 }, brillo = 1.3, suma = 0 })
	return {
		mueve = function(cf: CFrame, giro: number)
			Vfx.colocar(piedra, cf * A(giro * 0.9, giro * 0.5, 0), Vector3.one * k)
			for i, x in chicas do
				local a = giro * 0.8 + i / #chicas * math.pi * 2
				Vfx.colocar(x, cf * CFrame.new(math.cos(a) * 2.6 * k, math.sin(a) * 2.6 * k, 1.2) * A(giro, 0, giro), Vector3.one * k * 0.4)
			end
		end,
		acaba = function()
			Vfx.quita(piedra)
			for _, x in chicas do
				Vfx.quita(x)
			end
		end,
	}
end

function Runas.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	local s = Vfx.suelo(pos)
	if grande then
		impacto(s, radio, c1, c2, 0.6)
		losa("FlorRoca", s, V(1, 0, 0), V(radio / 15.5, 0.6, radio / 15.5), 0.6)
		return
	end
	Vfx.fogonazo(pos, 6 + radio, c1, 0.28)
	Vfx.corte(pos, 7 + radio, 45, CLARO, 0.26)
	Vfx.corte(pos, 7 + radio, -45, c1, 0.3)
	Vfx.motas("FxRayos", CFrame.new(pos), { n = 1, color = TURQUESA, tam = { 4, 9 + radio }, vida = { 0.22 }, giro = { 0, 360 }, brillo = 2.2, z = 1 })
	pedrada(pos, 4, 4)
	glifos(pos, ARRIBA, 4, 14, 90, 1.5, TURQUESA)
	if pos.Y - s.Y < 7 then -- a los pies del golpeado brota una losa
		losa("OlaRoca1", s, V(azar:NextNumber(-1, 1), 0, azar:NextNumber(-1, 1) + 0.01), 0.9, 0.45)
		Vfx.piso("FxAro", s, 1, 5 + radio, 0.34, c1, { brillo = 1.8 })
	end
	sonido("rocas", pos, 1.2, 0.8)
	sonido("golpe", pos, 0.8, 0.6)
end

-- Remate: los dos puños del coloso aplastan al vencido, uno tras otro, y el piso revienta
function Runas.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	local lado = V(-dir.Z, 0, dir.X)
	Vfx.piso("FxSelloRunas", s, 3, 13, 1.6, c1, { entra = 0.2, gira = 1, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	glifos(s + ARRIBA, ARRIBA, 8, 10, 20, 2, TURQUESA, V(14, 0.5, 14))
	sonido("retumbo", p, 0.8, 1.2)
	task.wait(0.1)
	puno(s - lado * 4.5, 1.15, dir, 46, 0.14, 0.75, c1, function()
		impacto(s - lado * 4, 9, c1, c2, 0.7)
		Vfx.crater(s - lado * 4, 6, c2, TIERRA, 1)
	end)
	task.wait(0.2)
	puno(s + lado * 4.5, 1.15, dir, 46, 0.14, 0.55, c1, function()
		impacto(s + lado * 4, 12, c1, c2, 1)
		Vfx.brota("FlorRoca", CFrame.new(s), V(0.8, 0.75, 0.8), { entra = 0.14, queda = 0.7, calor = 0.34, ardor = BRASA, sale = "rompe", trozo = "FxRoca", brillo = TIERRA, pedazos = ROCAS, desde = V(0.3, 0.05, 0.3) })
		Vfx.pilar(s, 3, 60, TURQUESA, c1, 0.5)
		Vfx.rayos(s + ARRIBA * 4, 5, 18, CLARO, 0.3)
		Vfx.orbitas(s + ARRIBA * 2, 4, 14, 14, 0.9, c1, TURQUESA)
		sonido("derrumbe", s, 1, 0.9)
	end)
end

return Runas
