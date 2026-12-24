--!strict
-- Guadaña: siegas anchísimas que sueltan almas, la cosecha que las aspira, la hoja que vuela girando y el segador que baja de la luna negra.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO = Color3.new(1, 1, 1)
local NEGRO, HONDO, LILA = Color3.fromRGB(14, 4, 26), Color3.fromRGB(58, 18, 96), Color3.fromRGB(236, 206, 255)
local NOCHE = Color3.fromRGB(196, 150, 255)
local TIERRA = Color3.fromRGB(120, 96, 140)

-- Almas que se escapan hacia `dir`.
local function almas(p: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, c1: Color3, area: Vector3?)
	Vfx.motas("FxAlma", Vfx.hacia(p, dir), { n = n, color = c1, color2 = LILA, area = area, tam = { tam * 0.6, tam, tam * 0.8 }, vida = { 0.5, 0.95 }, vel = { fuerza * 0.5, fuerza }, abre = abre, freno = 1.6, sube = 7, alfa = { 0.1, 0, 0.3, 1 }, giro = { -20, 20 }, brillo = 2.2, suma = 0.85 })
end
-- Humo oscuro que da contraste a la luz.
local function tiniebla(p: Vector3, radio: number, n: number, t: number)
	Vfx.vaho(p, radio, n, t, NEGRO, HONDO, 0.12, 1)
end
-- Media luna de sombra detrás de un tajo: su lado oscuro.
local function sombra(base: CFrame, r: number, desde: number, hasta: number, ancho: number, t: number, entra: number)
	local puntos = {}
	for i = 0, 6 do
		puntos[i + 1] = base * (A(0, math.rad(desde + (hasta - desde) * i / 6), 0) * V(0, 0, -r))
	end
	Vfx.cinta("FxCintaSombra", puntos, ancho, HONDO, t, { entra = entra, brillo = 1, suma = 0.1, color2 = NEGRO, queda = 0.05, z = -0.4 })
end
-- Las almas de alrededor vuelan hacia el centro.
local function aspira(centro: Vector3, radio: number, n: number, t: number, c1: Color3, c2: Color3)
	local fase = azar:NextNumber(0, 6)
	for i = 1, n do
		local a = fase + i / n * math.pi * 2
		local p = centro + V(math.cos(a) * radio, azar:NextNumber(0, 3), math.sin(a) * radio)
		local hacia = (centro - p).Unit
		Vfx.motas("FxAlma", Vfx.hacia(p, hacia), { n = 1, color = c2, color2 = LILA, tam = { 3.2, 2.4, 0.8 }, vida = { t }, vel = { radio / t }, alfa = { 0.6, 0, 0, 0.5 }, brillo = 2.4, suma = 0.85 })
		Vfx.raya("FxRaya", p, centro + hacia * -1.5, 1.1, c1, t * 0.5, { entra = t * 0.7, w0 = 0.2, brillo = 2.4 })
	end
end
-- La grieta morada que abre un tajo del segador.
local function grieta(s: Vector3, dir: Vector3, r: number, c1: Color3, c2: Color3)
	local medio = s + ARRIBA * r * 0.45
	Vfx.fogonazo(medio, r * 0.9, c2, 0.4)
	Vfx.corte(medio, r * 2.6, 45, LILA, 0.34)
	Vfx.corte(medio, r * 2.2, 45, c2, 0.42)
	Vfx.raya("FxCintaEnergia", s - dir * r + ARRIBA * 0.7, s + dir * r + ARRIBA * 0.7, r * 0.34, c2, 0.9, { entra = 0.08, veces = 2, corre = 1.5, brillo = 2.4, queda = 0.35, color2 = c1 })
	Vfx.raya("FxCintaFilo", s - dir * r + ARRIBA * 0.8, s + dir * r + ARRIBA * 0.8, r * 0.1, BLANCO, 0.6, { entra = 0.06, brillo = 3, queda = 0.3 })
	Vfx.piso("FxGrietas", s, r * 0.4, r * 1.05, 1.5, c2, { entra = 0.12, brillo = 2.8, alfa = { 0, 0, 0.3, 1 }, giro = azar:NextNumber(0, 6) })
	Vfx.piso("FxAro", s, r * 0.2, r * 1.15, 0.5, c1, { brillo = 2.2 })
	Vfx.piso("FxOndas", s, r * 0.3, r * 1.1, 0.7, c1, { brillo = 1.5, alto = 0.56 })
	Vfx.crater(s, math.min(8, r * 0.5), c2, TIERRA, 1.1)
	almas(s + ARRIBA * 2, ARRIBA, 10, 26, 50, 3.4, c2, V(r * 1.2, 1, r * 1.2))
	tiniebla(s + ARRIBA * 2, r * 0.5, 6, 1.2)
	Vfx.chispas(s + ARRIBA, ARRIBA, 16, 80, 70, c2, c1)
	sonido("filo", s, 0.6, 1.5)
	sonido("golpazo", s, 0.8, 1.2)
	sonido("chillido", s, 0.8, 0.6)
	sacudir(1, s)
end
-- El brazo del segador (con o sin su cuerpo) alza la guadaña y da el tajo sobre `s` justo a los `golpe` segundos.
local function segador(s: Vector3, dir: Vector3, k: number, entero: boolean, golpe: number, c1: Color3, c2: Color3, alPegar: () -> ())
	local frente = CFrame.lookAt(s + dir * 19 * k, s)
	local base = frente * CFrame.new(-6 * k, 0, 0)
	local cuerpo = if entero then Vfx.cuerpo("Segador", c2) else nil
	local velo = if entero then nil else LILA -- suelto, el brazo va aclarado para que se lea
	local brazo, hoja = Vfx.cuerpo("SegadorBrazo", c2, nil, velo, 0.55), Vfx.cuerpo("Guadana", c2, nil, velo, 0.55)
	local dura, pego = golpe + 0.7, false
	local alto = 24 * k
	if entero then -- resplandor detrás: que su silueta se lea
		Vfx.motas("FxHalo", CFrame.new(frente.Position + dir * 4 + ARRIBA * alto * 0.55), { n = 1, color = c1, tam = { alto * 0.6, alto * 1.7, alto * 1.5 }, vida = { dura }, alfa = { 1, 0.35, 0.3, 0.4, 1 }, brillo = 1.3, suma = 1, z = -2 })
		Vfx.alumbra(frente.Position - dir * 8 + ARRIBA * alto * 0.6, 60, LILA, 5, dura)
		Vfx.motas("FxHumo", CFrame.new(frente.Position + ARRIBA * 2), { cada = 14, dura = dura - 0.3, color = HONDO, color2 = c1, area = V(16 * k, 1, 8 * k), tam = { 5, 8, 9 }, vida = { 0.6, 1 }, vel = { 2, 6 }, abre = 30, brillo = 1.2, suma = 0.35, alfa = { 0.3, 0.5, 1 }, giro = { 0, 360 } })
	else
		Vfx.lamina("FxSelloGuadana", Vfx.hacia(frente.Position + ARRIBA * 14 * k, -dir), 2, 9 * k, dura, c1, { entra = 0.16, gira = 2, brillo = 2.2, alfa = { 0, 0.1, 0.15, 1 } })
		Vfx.halo(frente.Position + ARRIBA * 14 * k, 22 * k, c2, dura * 0.8, 1.2)
	end
	task.delay(golpe - 0.1, function() -- la estela del tajo, de arriba abajo
		local plano = frente * CFrame.new(0, 13 * k, 0) * A(0, 0, math.pi / 2)
		Vfx.tajo(plano, 21 * k, -100, 62, 8 * k, LILA, c2, 0.4, { entra = 0.1, brillo = 1.3, fondo = HONDO, grueso = 0.7, barre = 0.9 })
		sombra(plano, 19 * k, -100, 62, 11 * k, 0.4, 0.1)
		sonido("tajo", s, 0.6, 1.2)
	end)
	durante(dura, function(f)
		if f >= 1 then
			Vfx.quita(brazo)
			Vfx.quita(hoja)
			if cuerpo then
				Vfx.quita(cuerpo)
			end
			return
		end
		local t = f * dura
		local sale = 1 - (1 - math.clamp(t / math.min(0.4, golpe * 0.5), 0, 1)) ^ 3
		local y = if entero then -alto * (1 - sale) else 0
		local ang
		if t < golpe - 0.1 then -- alza
			local e = math.clamp((t - (golpe - 0.45)) / 0.3, 0, 1)
			ang = math.rad(-5 + 95 * (1 - (1 - e) ^ 2))
		elseif t < golpe then -- tajo
			ang = math.rad(90 - 172 * ((t - (golpe - 0.1)) / 0.1) ^ 2)
		else
			ang = math.rad(-82 + math.min(1, (t - golpe) / 0.3) * 7)
		end
		local talla = k * (if entero then 1 else sale) * math.clamp((dura - t) / 0.12, 0.02, 1)
		if cuerpo then
			Vfx.colocar(cuerpo, base * CFrame.new(0, y, 0), Vector3.one * talla)
		end
		local hombro = base * CFrame.new(6 * k, 14 * k + y, 0) * A(ang, 0, 0)
		Vfx.colocar(brazo, hombro, Vector3.one * talla)
		Vfx.colocar(hoja, hombro * CFrame.new(0, 0, -8 * talla) * A(math.pi / 2, 0, 0), Vector3.one * talla * 1.5)
		if not pego and t >= golpe then
			pego = true
			task.spawn(alPegar)
		end
	end)
	-- se deshace en almas
	local medio = frente.Position + ARRIBA * (if entero then alto * 0.5 else 14 * k)
	Vfx.quiebra(CFrame.new(medio), if entero then V(14 * k, alto * 0.8, 6 * k) else V(6, 6, 10) * k, "FxAlma", c2, if entero then 18 else 8)
	almas(medio, ARRIBA, if entero then 8 else 4, 22, 40, 3.6 * k, c1, V(12 * k, alto * 0.5, 4))
	tiniebla(medio, 6 * k, 5, 1)
end

local Guadana = {}
Guadana.usa = { kits = { "PoderSegador", "PoderSombra" }, dibujos = { "FxAlma", "FxCintaSombra", "FxRemolino" } }
Guadana.ataques = {
	-- Siega: un corte anchísimo con su lado de sombra; cada golpe sale de otro lado y suelta almas
	function(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		local ladeo = if d.combo == 3 then -46 elseif d.combo >= 4 then 66 else 24
		task.wait(0.07)
		local base = Vfx.alzado(d, ladeo * lado)
		local r = d.alcance * 0.95
		sombra(base, r * 0.9, -108 * lado, 112 * lado, 8, 0.3, 0.1)
		Vfx.tajo(base, r, -106 * lado, 110 * lado, 5.6, LILA:Lerp(d.color2, 0.45), d.color, 0.3, { entra = 0.09, fondo = HONDO, grueso = 0.6 })
		if d.rework > 0 then -- despierta: un segundo corte la cruza
			task.delay(0.07, function()
				Vfx.tajo(Vfx.mirando(d, -34 * lado), r * 1.02, 96 * lado, -100 * lado, 2.6 + d.rework * 0.6, BLANCO, d.color2, 0.24, { entra = 0.08 })
			end)
		end
		local c = Vfx.centroDe(d)
		local punta = base * (A(0, math.rad(60 * lado), 0) * V(0, 0, -r * 0.9))
		Vfx.corte(c + d.dir * r * 0.55, r * 1.2, if d.combo == 3 then 45 elseif lado > 0 then 90 else 0, d.color2, 0.24)
		Vfx.estrella(punta, 3.6 + d.rework, d.color2, 0.18)
		almas(punta, ARRIBA + d.dir * 0.5, 2 + d.rework, 14, 34, 2.2, d.color2)
		Vfx.chispas(c + d.dir * r * 0.5, d.dir + base.RightVector * -lado * 0.7, 5 + d.rework * 2, 44, 28, d.color2, d.color)
		sonido("tajo", d.pos, 0.85 + azar:NextNumber(0, 0.15))
		sonido("filo", d.pos, 1.2, 0.35)
	end,
	-- Cosecha: dos giros de sombra y las almas de alrededor vuelan hacia ella
	function(d: Vfx.Datos)
		local r = d.radio
		Vfx.piso("FxSelloGuadana", d.pos, 2, r * 0.8, 1.1, d.color, { entra = 0.2, gira = -2, brillo = 1.7 })
		tiniebla(d.pos, r * 0.3, 4, 0.9)
		sonido("succion", d.pos, 1.1, 0.7)
		task.wait(0.12)
		local guadanas = {}
		for i = 1, 2 + math.min(1, d.rework) do
			guadanas[i] = Vfx.cuerpo("Guadana", d.color2, nil, d.color, 0.6)
		end
		durante(0.56, function(f)
			local c = CFrame.new(Vfx.centroDe(d))
			local crece = math.min(1, f * 6, (1 - f) * 5) * r / 15
			for i, x in guadanas do
				Vfx.colocar(x, c * A(0, -f * 11 + i / #guadanas * math.pi * 2, 0) * CFrame.new(0, 0.6, -3 * crece) * A(0, 0, -math.pi / 2), Vector3.one * math.max(0.02, crece))
				if f >= 1 then
					Vfx.quita(x)
				end
			end
		end)
		task.wait(0.06)
		for i = 0, 1 do
			local c = Vfx.centroDe(d)
			local s = Vfx.suelo(c)
			local inicio = azar:NextNumber(0, 360)
			local plano = Vfx.mirando(d, if i == 0 then 10 else -12)
			sombra(plano, r * (0.8 + i * 0.08), inicio, inicio - 345, 8, 0.34, 0.17)
			Vfx.tajo(plano, r * (0.88 + i * 0.1), inicio, inicio - 345, 4.6 + i, LILA:Lerp(d.color2, 0.5), d.color, 0.34, { entra = 0.16, barre = 0.8, crece = 1.1, fondo = HONDO })
			Vfx.piso("FxAro", s, r * 0.3, r * 1.1, 0.36, d.color2, { brillo = 2 })
			Vfx.piso("FxOndas", s, r * 1.15, r * 0.3, 0.5, d.color, { brillo = 1.4, alto = 0.56, alfa = { 0.6, 0.1, 0.4, 1 } })
			Vfx.polvo(s, 6, r * 0.45, TIERRA)
			sonido("filo", d.pos, 0.7 + i * 0.2)
			sacudir(0.25 + i * 0.15, s)
			if i == 0 then
				aspira(c + ARRIBA * 0.5, r * 0.95, 6 + d.rework, 0.42, d.color, d.color2)
			end
			task.wait(0.22)
		end
		-- lo cosechado la cura
		local c = Vfx.centroDe(d)
		Vfx.halo(c, 11, d.color2, 0.4, 1.6)
		Vfx.estrella(c + ARRIBA, 7, LILA, 0.3)
		Vfx.motas("FxBrillo", CFrame.new(c - ARRIBA * 2), { n = 7, color = d.color2, color2 = BLANCO, area = V(4, 1, 4), tam = { 0.6, 1.5, 0 }, vida = { 0.5, 0.9 }, vel = { 6, 12 }, abre = 10, brillo = 3, suma = 1 })
		sonido("recoger", c, 0.8, 0.6)
	end,
	-- Media luna errante: arroja la guadaña (lo que vuela es la hoja)
	function(d: Vfx.Datos)
		Vfx.piso("FxSelloGuadana", d.pos, 7, 4, 0.5, d.color, { entra = 0.26, gira = 2.4, brillo = 1.8, alfa = { 0.5, 0.1, 0.2, 1 } })
		Vfx.junta(d.pos + ARRIBA * 2, 9, 7, d.color2, 0.28)
		task.wait(0.26)
		local c = Vfx.centroDe(d)
		local base = Vfx.alzado(d, 20)
		sombra(base, 9, -100, 104, 8, 0.3, 0.1)
		Vfx.tajo(base, 10, -100, 104, 5.5, LILA:Lerp(d.color2, 0.4), d.color, 0.32, { entra = 0.09, fondo = HONDO })
		Vfx.halo(c + d.dir * 6, 9 + d.rework * 2, d.color2, 0.28, 1.2)
		Vfx.estrella(c + d.dir * 6, 5, LILA, 0.2)
		Vfx.aro(c + d.dir * 5, d.dir, 5, d.color, 0.3)
		almas(c + d.dir * 4, d.dir + ARRIBA * 0.4, 3 + d.rework, 20, 40, 2.4, d.color2)
		Vfx.rachas(c + d.dir * 5, d.dir, 3, 8, 44, 30, d.color)
		sonido("filo", d.pos, 0.75, 1.2)
		sonido("viento", d.pos, 1.5, 0.6)
		sacudir(0.35, d.pos)
	end,
	-- Luna negra: se hace de noche, sale la luna y el segador gigante da su tajo donde apuntas
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local k = r / 15
		local golpe = 0.95
		Cine.oscurecer(s, NOCHE, 2.3)
		Vfx.piso("FxSelloGuadana", s, 2, r, 1.9, d.color, { entra = 0.34, gira = -1.6, brillo = 1.8, alto = 0.5, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.25, 0.5, d.color2, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		sonido("magia", s, 0.6, 0.8)
		sonido("latido", s, 0.8, 1)
		local cielo = s + d.dir * (19 * k + 9) + ARRIBA * 25 * k + V(-d.dir.Z, 0, d.dir.X) * 9 * k
		local mira = CFrame.lookAt(cielo, cielo - d.dir)
		Vfx.motas("FxHalo", CFrame.new(cielo + d.dir * 3), { n = 1, color = d.color, tam = { 14 * k, 44 * k, 40 * k }, vida = { 2.1 }, alfa = { 1, 0.3, 0.3, 0.4, 1 }, brillo = 1.5, suma = 1, z = -3 })
		Vfx.mueve("LunaNegra", 2.1, function(f)
			local sube = 1 - (1 - math.min(1, f * 2.1 / 0.6)) ^ 3
			return mira * CFrame.new(0, -22 * k * (1 - sube), 0) * A(0, 0, -0.35), 1.5 * k * math.clamp((1 - f) * 2.1 / 0.2, 0.02, 1)
		end, { color = LILA })
		task.delay(0.5, aspira, s + ARRIBA * 2, r, 5 + d.rework * 2, 0.4, d.color, d.color2)
		segador(s, d.dir, k * 1.02, true, golpe, d.color, d.color2, function()
			grieta(s, d.dir, r, d.color, d.color2)
			Vfx.pilar(s, r * 0.14, 50, d.color2, d.color, 0.4)
			if d.rework > 0 then
				Vfx.orbitas(s + ARRIBA * 2, 2 + d.rework * 2, r * 1.1, 16, 0.9, d.color2, d.color)
			end
		end)
	end,
}

-- Cuarto golpe seguido: una guadaña gigante de luz barre todo el frente
function Guadana.cierre(d: Vfx.Datos)
	local r = math.clamp(d.alcance, 11, 18)
	local c = Vfx.centroDe(d)
	local lado = Vfx.otroLado(d)
	local k = r / 13
	Vfx.mueve("Guadana", 0.3, function(f)
		local barre = 1 - (1 - math.min(1, f / 0.55)) ^ 2
		return CFrame.new(Vfx.centroDe(d)) * CFrame.lookAt(Vector3.zero, d.dir) * A(0, math.rad((110 - 220 * barre) * lado), 0) * CFrame.new(0, 0.5, -1.5 * k) * A(0, 0, math.pi / 2 * lado), k * math.clamp((1 - f) / 0.3, 0.02, 1)
	end, { color = d.color2, velo = d.color, claro = 0.6 })
	local base = Vfx.mirando(d, 8 * lado)
	sombra(base, r * 0.92, 110 * lado, -110 * lado, 10, 0.36, 0.12)
	Vfx.tajo(base, r, 110 * lado, -110 * lado, 7, LILA, d.color2, 0.36, { entra = 0.1, brillo = 1.2, crece = 1.14, fondo = HONDO })
	local p = c + d.dir * r * 0.7
	Vfx.corte(p, r * 1.5, 0, d.color2, 0.28)
	Vfx.corte(p, r * 1.5, 90, LILA, 0.3)
	Vfx.estrella(p, r * 0.8, d.color2, 0.24)
	Vfx.crater(p, 3.6, d.color2, TIERRA, 0.7)
	almas(p, ARRIBA, 5, 20, 60, 2.8, d.color2, V(r, 1, r * 0.5))
	Vfx.chispas(p, d.dir + ARRIBA * 0.3, 12, 70, 40, d.color2, d.color)
	sonido("golpazo", p, 1, 0.9)
	sonido("filo", p, 0.6)
	sacudir(0.4, p)
end

-- La guadaña vuela girando acostada, con dos medias lunas de sombra y un remolino que jala
function Guadana.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = tam / 8 * (1 + rework * 0.08)
	local hoja = Vfx.cuerpo("Guadana", c2, nil, c1, 0.6)
	local lunas = { Vfx.cuerpo("Luna2", NEGRO), Vfx.cuerpo("Luna1", c1), Vfx.cuerpo("Luna3", c2) }
	Vfx.cola(p, "FxCintaSombra", 15 * k, HONDO, NEGRO, 0.36, true)
	Vfx.cola(p, "FxCintaFilo", 9 * k, c2, c1, 0.22, true)
	Vfx.prende(p, CFrame.new(0, 0, 2), "FxAlma", { cada = 9 + rework * 3, color = c2, color2 = LILA, tam = { 1.6, 2.6, 2 }, vida = { 0.5, 0.9 }, vel = { 2, 7 }, abre = 180, alfa = { 0.1, 0, 0.3, 1 }, brillo = 2.2, suma = 0.85 })
	Vfx.prende(p, CFrame.new(), "FxHumo", { cada = 16, color = NEGRO, color2 = HONDO, tam = { 3 * k, 5 * k, 6 * k }, vida = { 0.3, 0.6 }, vel = { 0, 3 }, abre = 180, brillo = 1, suma = 0.1, alfa = { 0.3, 0.5, 1 }, giro = { 0, 360 } })
	local desde = 0
	return {
		mueve = function(cf: CFrame, giro: number, avance: number)
			local plano = cf * A(math.rad(-16), 0, math.rad(14)) * A(0, -giro * 1.5, 0)
			Vfx.colocar(hoja, plano * CFrame.new(0, 0, 1.5 * k) * A(0, 0, math.pi / 2), Vector3.one * k * 0.9)
			for i, x in lunas do
				Vfx.colocar(x, plano * A(0, math.pi + (i - 1) * 0.5, 0) * CFrame.new(0, (i - 2) * 0.2, 2.5 * k), V(1, 1, 1 + i * 0.12) * k * (1.02 - i * 0.1))
			end
			desde += avance
			if desde > 9 then -- el remolino que jala
				desde = 0
				local q = cf.Position
				Vfx.piso("FxOndas", q, tam * 1.5, tam * 0.3, 0.4, c1, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.2, 0.6, 1 }, giro = giro })
				Vfx.aro(q, cf.LookVector, tam * 0.7, c2, 0.3, 1.5)
			end
		end,
		acaba = function()
			Vfx.quita(hoja)
			for _, x in lunas do
				Vfx.quita(x)
			end
		end,
	}
end

function Guadana.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	local s = Vfx.suelo(pos)
	Vfx.fogonazo(pos, radio * 1.4, c2, 0.34)
	Vfx.corte(pos, radio * 3.2, 0, LILA, 0.3)
	Vfx.corte(pos, radio * 3.2, 90, c2, 0.36)
	tiniebla(pos, radio * 0.5, if grande then 7 else 4, 1)
	almas(pos, ARRIBA, if grande then 8 else 4, 22, 70, 2.8, c2, V(radio, 1, radio))
	Vfx.chispas(pos, ARRIBA, 12, 64, 80, c2, c1)
	Vfx.piso("FxAro", s, 2, radio * 1.3, 0.4, c1, { brillo = 2 })
	if grande then
		Vfx.espiral("FxCintaSombra", s + ARRIBA * 0.5, radio * 1.1, radio * 0.3, 11, 1.2, 3, 5, c1, HONDO, 0.34, { entra = 0.2, brillo = 1.3, suma = 0.5 })
		Vfx.piso("FxGrietas", s, radio * 0.4, radio * 1.1, 1.1, c2, { entra = 0.1, brillo = 2.6, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
		Vfx.crater(s, radio * 0.6, c2, TIERRA, 0.8)
	end
	sonido("filo", pos, 0.8)
	sonido("golpazo", pos, 1, 0.9)
	sacudir(0.5, pos)
end

-- Remate: sólo el brazo del segador sale de un sello y da un tajo de arriba abajo
function Guadana.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	Vfx.piso("FxSelloGuadana", s, 3, 13, 1.5, c1, { entra = 0.2, gira = 1, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	sonido("latido", p, 1, 1)
	segador(s, dir, 1.45, false, 0.42, c1, c2, function()
		grieta(s, dir, 12, c1, c2)
		Vfx.pilar(s, 2.4, 60, c2, c1, 0.45)
	end)
end

return Guadana
