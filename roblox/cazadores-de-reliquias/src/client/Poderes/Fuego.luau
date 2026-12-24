--!strict
-- Fuego: bolas con cola de llamas, flores de lumbre que revientan el piso, el anillo que se abre y el meteoro que cae del cielo rojo.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local ROJO, CLARO, ARDOR = Color3.fromRGB(214, 44, 12), Color3.fromRGB(255, 246, 200), Color3.fromRGB(255, 176, 64)
local HOLLIN, LAVA = Color3.fromRGB(70, 26, 14), Color3.fromRGB(96, 52, 40)
local OCASO = Color3.fromRGB(255, 150, 110)
local PEDAZOS = { "MeteoroPedazo" }

-- Lenguas de lumbre que salen y suben.
local function llamas(pos: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, c2: Color3?)
	Vfx.motas("FxLlamarada", Vfx.hacia(pos, dir), { n = n, color = ROJO, color2 = c2 or CLARO, tam = { tam * 0.6, tam, tam * 1.15 }, vida = { 0.35, 0.7 }, vel = { fuerza * 0.3, fuerza }, abre = abre, freno = 3, sube = 9, giro = { -25, 25 }, brillo = 2.2, suma = 0.7 })
end
-- Brasas que flotan hacia arriba.
local function brasas(pos: Vector3, radio: number, n: number, t: number, color: Color3)
	Vfx.motas("FxBrillo", CFrame.new(pos), { n = n, color = ROJO, color2 = color, area = V(radio, 1, radio), tam = { 0.9, 0.7, 0 }, vida = { t * 0.5, t }, vel = { 3, 12 }, abre = 35, sube = 7, freno = 0.6, brillo = 3, suma = 1, giro = { 0, 90 }, gira = { -120, 120 } })
end
-- Humo espeso que da fondo a lo que brilla.
local function hollin(pos: Vector3, radio: number, n: number, t: number)
	Vfx.vaho(pos, radio, n, t, HOLLIN, ROJO, 0.14, 1)
end
-- Una forma de lumbre que brota del piso y se consume.
local function lumbre(nombre: string, p: Vector3, giro: number, k: Vector3 | number, queda: number, entra: number?)
	Vfx.brota(nombre, CFrame.new(Vfx.suelo(p)) * A(0, giro, 0), k, { entra = entra or 0.13, queda = queda, calor = 0.28, ardor = ARDOR, sale = "apaga", desde = V(0.3, 0.05, 0.3) })
end
-- La flor: la corona abierta y, dentro, las llamas altas.
local function flor(s: Vector3, k: number, queda: number)
	local giro = azar:NextNumber(0, 6)
	lumbre("FlorFuegoA", s, giro, k, queda, 0.14)
	task.delay(0.07, lumbre, "FlorFuegoB", s, giro + 0.6, k, queda - 0.12, 0.17)
end
-- Reventón: fogonazo, onda, grietas de lava, llamas y humo.
local function estalla(s: Vector3, radio: number, c1: Color3, c2: Color3)
	local p = s + ARRIBA * radio * 0.3
	Vfx.fogonazo(p, radio * 1.15, c2, 0.38)
	Vfx.rayos(p, radio * 0.4, radio * 1.3, c1, 0.28)
	Vfx.piso("FxAro", s, radio * 0.25, radio * 1.2, 0.45, c2, { brillo = 2.3 })
	Vfx.piso("FxOndas", s, radio * 0.3, radio * 1.1, 0.6, c1, { brillo = 1.5, alto = 0.56 })
	Vfx.piso("FxGrietas", s, radio * 0.4, radio * 1.05, 1.5, c1, { entra = 0.12, brillo = 2.8, alfa = { 0, 0, 0.3, 1 }, giro = azar:NextNumber(0, 6) })
	hollin(p + ARRIBA * radio * 0.2, radio * 0.7, 6, 1.3)
	llamas(p, ARRIBA, 10, radio * 2.2, 70, radio * 0.42)
	Vfx.chispas(p, ARRIBA, 14, radio * 5, 75, c2, c1)
	brasas(s + ARRIBA * 2, radio * 1.4, 14, 1.5, c2)
end

local Fuego = {}
Fuego.usa = { kits = { "PoderFuego", "PoderAlas" }, dibujos = { "FxLlamarada", "FxCintaLlama" } }
Fuego.ataques = {
	-- Brasa: la bola se enciende en la mano
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 2.8
		Vfx.estrella(p, 5.5 + d.rework * 1.5, d.color2, 0.18)
		Vfx.halo(p, 6, d.color, 0.22)
		Vfx.aro(p, d.dir, 2.4 + d.rework * 0.7, d.color, 0.24)
		llamas(p, d.dir, 3 + d.rework, 18, 30, 2.6)
		local lado = Vfx.otroLado(d) -- un arco de lumbre de frente, cada vez de otro lado
		Vfx.tajo(Vfx.alzado(d, 50 * lado), 6.5 + d.rework * 0.5, -70 * lado, 74 * lado, 3.2, d.color2, ROJO, 0.22, { entra = 0.07, fondo = ROJO })
		Vfx.chispas(p, d.dir, 4 + d.rework * 2, 40, 30, d.color2, d.color)
		sonido("soplo", d.pos, 1.5, 0.6)
	end,
	-- Bola ígnea: junta lumbre en la mano y la suelta con un fogonazo
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 3 + ARRIBA * 0.5
		Vfx.piso("FxSelloFuego", d.pos, 1, 5.5, 0.7, d.color, { entra = 0.2, gira = 1.2, brillo = 1.8 })
		Vfx.junta(p, 8, 7, d.color2, 0.2)
		Vfx.halo(p, 7, d.color, 0.24, 1.3)
		sonido("succion", d.pos, 1.5, 0.5)
		task.wait(0.2)
		p = Vfx.centroDe(d) + d.dir * 3 + ARRIBA * 0.5
		Vfx.fogonazo(p, 8 + d.rework * 1.5, d.color2, 0.3)
		Vfx.aro(p, d.dir, 4, d.color, 0.3)
		Vfx.aro(p + d.dir * 2.5, d.dir, 2.6, d.color2, 0.26)
		llamas(p, d.dir, 6, 30, 38, 4.4)
		hollin(p - d.dir, 3, 3, 0.7)
		Vfx.chispas(p, d.dir, 10 + d.rework * 3, 60, 34, d.color2, d.color)
		sonido("explosion", d.pos, 1.5, 0.6)
		sonido("rugido", d.pos, 1.6, 0.4)
		sacudir(0.25, d.pos)
	end,
	-- Anillo de llamas: una corona de lumbre se abre alrededor y deja el piso ardiendo
	function(d: Vfx.Datos)
		local r = d.radio
		local s = Vfx.suelo(d.pos)
		Vfx.piso("FxSelloFuego", s, 1.5, r * 0.5, 0.9, d.color, { entra = 0.2, gira = 1.4, brillo = 1.7 })
		Vfx.piso("FxOndas", s, r * 0.7, r * 0.15, 0.22, d.color2, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		Vfx.halo(d.pos, 8, d.color2, 0.22, 1.3)
		sonido("succion", d.pos, 1.3, 0.5)
		task.wait(0.07)
		s = Vfx.suelo(Vfx.centroDe(d))
		local k = r / 13.4
		local giro = azar:NextNumber(0, 6)
		-- nace chico y alcanza su tamaño justo en el golpe
		Vfx.brota("AnilloFuego", CFrame.new(s) * A(0, giro, 0), V(k, 0.72, k), { entra = 0.15, queda = 0.85, calor = 0.3, ardor = ARDOR, sale = "apaga", desde = V(0.18, 0.3, 0.18) })
		task.delay(0.09, function()
			Vfx.brota("AnilloFuego", CFrame.new(s) * A(0, giro + 1.9, 0), V(k * 0.56, 0.56, k * 0.56), { entra = 0.15, queda = 0.6, calor = 0.3, ardor = ARDOR, sale = "apaga", desde = V(0.2, 0.3, 0.2) })
		end)
		local inicio = azar:NextNumber(0, 360)
		Vfx.tajo(CFrame.new(s + ARRIBA * 1.6), r * 0.93, inicio, inicio + 345, 5.5, d.color2, ROJO, 0.36, { entra = 0.14, barre = 0.8, crece = 1.07, fondo = ROJO })
		task.wait(0.11)
		Vfx.fogonazo(s + ARRIBA * 2.5, 9, d.color2, 0.26)
		Vfx.piso("FxAro", s, r * 0.3, r * 1.08, 0.4, d.color2, { brillo = 2.3 })
		Vfx.piso("FxOndas", s, r * 0.35, r * 1.1, 0.6, d.color, { brillo = 1.6, alto = 0.56 })
		Vfx.piso("FxGrietas", s, r * 0.4, r, 1.5, d.color, { entra = 0.14, brillo = 2.6, alfa = { 0, 0, 0.3, 1 }, giro = giro })
		for i = 1, 6 do -- la lumbre brinca sobre la corona
			local fuera = A(0, giro + i / 6 * math.pi * 2, 0).LookVector
			llamas(s + fuera * r * 0.9 + ARRIBA * 1.5, ARRIBA + fuera * 0.5, 2, 16, 20, 5)
			if d.rework > 0 and i % 2 == 0 then -- despierta: hogueras entre las llamas
				lumbre(if d.rework > 1 then "LenguaB" else "LenguaA", s + fuera * r * 0.78, azar:NextNumber(0, 6), 0.8, 0.7)
			end
		end
		hollin(s + ARRIBA * 2, r * 0.5, 5, 1.1)
		brasas(s + ARRIBA, r * 1.6, 16, 1.4, d.color2)
		Vfx.chispas(s + ARRIBA, ARRIBA, 12, 70, 80, d.color2, d.color)
		sonido("explosion", s, 1.1, 1)
		sonido("rugido", s, 1.3, 0.6)
		sacudir(0.45, s)
		if d.rework >= 2 then -- segunda ola
			task.wait(0.28)
			Vfx.tajo(CFrame.new(s + ARRIBA * 1.2), r * 0.9, inicio + 180, inicio - 165, 4.5, CLARO, d.color, 0.32, { entra = 0.16, barre = 0.8, crece = 1.1, fondo = ROJO })
			Vfx.piso("FxAro", s, r * 0.2, r * 1.1, 0.45, d.color, { brillo = 2 })
			Vfx.orbitas(s + ARRIBA, 4, r * 0.9, 5, 0.7, d.color2, ROJO)
			llamas(s + ARRIBA * 2, ARRIBA, 6, r * 1.6, 85, 5)
			sonido("soplo", s, 0.9, 0.8)
		end
	end,
	-- Meteoro: el cielo enrojece, la roca baja girando con su cola y abre un cráter de lava
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local k = r / 16
		Cine.oscurecer(s, OCASO, 2.3)
		Vfx.piso("FxSelloFuego", s, 2, r, 1.05, d.color, { entra = 0.3, gira = 1.6, brillo = 1.8, alfa = { 0, 0.1, 0.15, 0.25, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.2, 0.9, d.color2, { brillo = 1.5, alto = 0.56, alfa = { 0.8, 0.3, 0.1, 0.6 } })
		sonido("rugido", s, 0.8, 0.9)
		sonido("ascenso", s, 0.7, 0.5)
		local lado = V(-d.dir.Z, 0, d.dir.X)
		local cielo = s + ARRIBA * 54 + d.dir * 30 + lado * 14
		Vfx.halo(cielo, 60, ROJO, 0.9, 1.4)
		Vfx.estrella(cielo, 26, d.color2, 0.3)
		task.wait(0.3)
		local cae, baja = 0.65, (s - cielo).Unit
		local roca = Vfx.cuerpo("Meteoro")
		local eje, antes = azar:NextUnitVector(), cielo
		local fuego = Vfx.motas("FxLlamarada", CFrame.new(cielo), { cada = 44, dura = cae, color = ROJO, color2 = CLARO, tam = { 9 * k, 13 * k, 8 * k }, vida = { 0.3, 0.55 }, vel = { 2, 8 }, abre = 180, giro = { 0, 360 }, brillo = 2.3, suma = 0.75 })
		local humo = Vfx.motas("FxHumo", CFrame.new(cielo), { cada = 22, dura = cae, color = HOLLIN, color2 = ROJO, tam = { 6 * k, 11 * k, 13 * k }, vida = { 0.5, 0.9 }, vel = { 1, 5 }, abre = 180, giro = { 0, 360 }, brillo = 1, suma = 0.15, alfa = { 0.2, 0.4, 1 } })
		local tramo = 0
		durante(cae, function(f)
			if f >= 1 then
				Vfx.quita(roca)
				return
			end
			local p = cielo:Lerp(s + ARRIBA * 4 * k, f * (0.55 + 0.45 * f)) -- agarra vuelo
			Vfx.colocar(roca, CFrame.new(p) * CFrame.fromAxisAngle(eje, f * 7), Vector3.one * 2.5 * k)
			fuego.CFrame, humo.CFrame = CFrame.new(p - baja * 4), CFrame.new(p - baja * 9)
			if f * cae >= tramo then -- la cola, a tramos
				tramo += 0.065
				Vfx.raya("FxCintaLlama", antes - baja * 8, p, 19 * k, d.color, 0.75, { entra = 0.03, brillo = 2.2, w0 = 0.35, color2 = ROJO })
				Vfx.raya("FxCintaEnergia", antes - baja * 3, p, 5 * k, CLARO, 0.2, { entra = 0.03, brillo = 2.8, w0 = 0.3, corre = 3 })
				antes = p
			end
		end)
		for i = 1, d.rework * 2 do -- despierta: piedras encendidas caen antes
			local a = i / (d.rework * 2) * math.pi * 2 + 0.6
			local fin = s + V(math.cos(a), 0, math.sin(a)) * r * 0.7
			task.delay(0.12 + i * 0.09, function()
				Vfx.raya("FxCintaLlama", fin - baja * 30, fin, 4.5, d.color, 0.3, { entra = 0.1, brillo = 2.2, w0 = 0.3 })
				Vfx.lanza("MeteoroPedazo", CFrame.new(fin - baja * 30), CFrame.new(fin + ARRIBA), 1.9, 0.11, {
					estilo = Enum.EasingStyle.Linear,
					alLlegar = function()
						Vfx.fogonazo(fin + ARRIBA * 2, 6, d.color2, 0.24)
						lumbre("LenguaA", fin, azar:NextNumber(0, 6), 0.9, 0.5)
						Vfx.piso("FxAro", fin, 1, 6, 0.3, d.color, { brillo = 2 })
						sonido("choque", fin, 1.3, 0.5)
					end,
				})
			end)
		end
		task.wait(cae)
		-- el golpe
		Cine.fogonazo(OCASO, 0.22)
		estalla(s, r, d.color, d.color2)
		Vfx.crater(s, r * 0.62, d.color, LAVA, 1.5)
		flor(s, k * 1.05, 1.25)
		Vfx.pilar(s, r * 0.2, 46, d.color2, ROJO, 0.4)
		Vfx.vuelan(PEDAZOS, s + ARRIBA * 2, 7, r * 1.25, 1.5 * k, 0.9, { cae = 70 })
		Vfx.alumbra(s + ARRIBA * 10, 54, CLARO, 5, 1.9)
		Vfx.motas("FxLlamarada", CFrame.new(s + ARRIBA * 3), { cada = 12, dura = 1.1, color = ROJO, color2 = CLARO, area = V(r * 0.9, 1, r * 0.9), tam = { 4 * k, 7 * k, 6 * k }, vida = { 0.4, 0.7 }, vel = { 4, 12 }, abre = 25, sube = 8, giro = { -20, 20 }, brillo = 2.2, suma = 0.7 })
		for i = 1, 5 do -- hogueras en la orilla
			local a = i / 5 * math.pi * 2 + 0.4
			lumbre(if i % 2 == 0 then "LenguaB" else "LenguaC", s + V(math.cos(a), 0, math.sin(a)) * r * 0.74, a, 0.62 * k, 0.9 + i * 0.05)
		end
		sonido("explosion", s, 0.7, 1.8)
		sonido("derrumbe", s, 1, 0.9)
		sacudir(1.2, s)
		if d.rework >= 2 then -- la onda de fuego se abre
			task.wait(0.12)
			Vfx.brota("AnilloFuego", CFrame.new(s), V(r / 13.4, 0.8, r / 13.4), { entra = 0.2, queda = 0.6, calor = 0.3, ardor = ARDOR, sale = "apaga", desde = V(0.3, 0.3, 0.3) })
		end
		task.wait(0.75)
		brasas(s + ARRIBA * 3, r * 1.4, 12, 1.4, d.color2)
		hollin(s + ARRIBA * 5, r * 0.5, 4, 1.2)
	end,
}

-- Corte de brasas: un tajo de llama ancha, cada golpe de otro lado
function Fuego.cerca(d: Vfx.Datos)
	local lado = Vfx.otroLado(d)
	local ladeo = if d.combo == 3 then 12 else 38
	task.wait(0.06)
	local base = Vfx.alzado(d, ladeo * lado)
	local r = d.alcance * 0.9
	Vfx.tajo(base, r, -90 * lado, 94 * lado, 6, d.color2, d.color, 0.3, { entra = 0.08, fondo = ROJO })
	local c = Vfx.centroDe(d)
	local puntos: { Vector3 } = {}
	for i = 0, 6 do -- la llama corre por el filo
		puntos[i + 1] = base * (A(0, math.rad((-80 + i * 28) * lado), 0) * V(0, 0, -r * 1.02))
	end
	Vfx.cinta("FxCintaLlama", puntos, 4.5 + d.rework, d.color, 0.3, { entra = 0.09, brillo = 2.2, color2 = ROJO, veces = 1.5 })
	Vfx.corte(c + d.dir * 6.5, d.alcance * 1.1, if d.combo == 3 then 45 elseif lado > 0 then 90 else 0, d.color2, 0.22)
	llamas(c + d.dir * r * 0.7, d.dir + ARRIBA * 0.4, 3 + d.rework, 22, 40, 3.6)
	Vfx.chispas(c + d.dir * 6, d.dir + base.RightVector * -lado * 0.7, 6 + d.rework * 2, 46, 30, d.color2, d.color)
	sonido("tajo", d.pos, 0.95 + azar:NextNumber(0, 0.15))
	sonido("soplo", d.pos, 1.6, 0.5)
end

-- Cuarto golpe seguido: una hoguera revienta enfrente
function Fuego.cierre(d: Vfx.Datos)
	local p = Vfx.suelo(Vfx.centroDe(d) + d.dir * math.min(d.alcance * 0.7, 12))
	lumbre("LenguaB", p, math.atan2(-d.dir.X, -d.dir.Z), 1.05 + d.rework * 0.1, 0.5)
	Vfx.fogonazo(p + ARRIBA * 3, 9, d.color2, 0.28)
	Vfx.piso("FxAro", p, 1, 9, 0.36, d.color, { brillo = 2.2 })
	Vfx.piso("FxGrietas", p, 2, 7, 1, d.color, { entra = 0.1, brillo = 2.6, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
	llamas(p + ARRIBA * 2, ARRIBA, 5, 24, 50, 4)
	hollin(p + ARRIBA * 3, 3, 3, 0.8)
	sonido("explosion", p, 1.4, 0.8)
	sacudir(0.35, p)
end

function Fuego.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	if grande then
		local s = Vfx.suelo(pos)
		estalla(s, radio, c1, c2)
		flor(s, radio / 11, 0.8)
		Vfx.vuelan(PEDAZOS, s + ARRIBA * 2, 4, radio * 1.2, 0.9, 0.7, { cae = 70 })
		sonido("explosion", pos, 1, 1.3)
		sacudir(0.6, pos)
		return
	end
	Vfx.fogonazo(pos, 6 + radio, c2, 0.26)
	llamas(pos, ARRIBA, 6, 26, 85, 4.2)
	Vfx.chispas(pos, ARRIBA, 10, 50, 90, c2, c1)
	Vfx.aro(pos, ARRIBA, 3.4, c1, 0.3)
	hollin(pos, 2.4, 2, 0.6)
	if pos.Y - Vfx.suelo(pos).Y < 7 then
		Vfx.piso("FxAro", Vfx.suelo(pos), 1, 5 + radio, 0.32, c1, { brillo = 2 })
	end
	sonido("explosion", pos, 1.7, 0.6)
end

function Fuego.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = 0.62 + tam * 0.115 + rework * 0.07
	local bola = Vfx.cuerpo("BolaFuego")
	local chicas = {}
	for i = 1, rework do
		chicas[i] = Vfx.cuerpo("MeteoroPedazo")
	end
	Vfx.cola(p, "FxCintaLlama", 4.6 * k, c2, ROJO, 0.6)
	Vfx.cola(p, "FxCintaLlama", 7 * k, c1, ROJO, 0.85, true)
	Vfx.prende(p, CFrame.new(0, 0, 1.5 * k), "FxLlamarada", { cada = 20 + tam * 2, color = ROJO, color2 = CLARO, tam = { 2.2 * k, 3.2 * k, 2.4 * k }, vida = { 0.25, 0.45 }, vel = { 0, 3 }, abre = 180, giro = { 0, 360 }, brillo = 2.2, suma = 0.75 })
	Vfx.prende(p, CFrame.new(0, 0, 3 * k), "FxHumo", { cada = 12, color = HOLLIN, color2 = ROJO, tam = { 1.6 * k, 3 * k, 3.4 * k }, vida = { 0.3, 0.55 }, vel = { 0, 2 }, abre = 180, giro = { 0, 360 }, brillo = 1, suma = 0.15, alfa = { 0.3, 0.5, 1 } })
	Vfx.prende(p, CFrame.new(), "FxBrillo", { cada = 22, color = ROJO, color2 = c2, tam = { 1, 0.7, 0 }, vida = { 0.6, 1.1 }, vel = { 2, 8 }, abre = 180, sube = 6, brillo = 3, suma = 1 })
	return {
		mueve = function(cf: CFrame, giro: number)
			local late = 1 + math.sin(giro * 2.2) * 0.07
			Vfx.colocar(bola, cf * A(0, 0, giro * 0.6), V(late, late, 1) * k)
			for i, x in chicas do
				local a = giro * 0.9 + i / #chicas * math.pi * 2
				Vfx.colocar(x, cf * CFrame.new(math.cos(a) * 2.6 * k, math.sin(a) * 2.6 * k, 1.5) * A(giro, giro * 0.7, 0), Vector3.one * 0.6 * k)
			end
		end,
		acaba = function()
			Vfx.quita(bola)
			for _, x in chicas do
				Vfx.quita(x)
			end
		end,
	}
end

-- Remate: el ave de fuego nace del punto y sube aleteando
function Fuego.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	Vfx.piso("FxSelloFuego", s, 2, 13, 1.6, c1, { entra = 0.2, gira = 1.2, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	estalla(s, 11, c1, c2)
	flor(s, 0.62, 0.9)
	Vfx.espiral("FxCintaLlama", s, 2, 6, 24, 1.5, 3, 2.6, c2, ROJO, 0.5, { entra = 0.5, brillo = 2.2 })
	sonido("rugido", p, 1.1, 1)
	sonido("chillido", p, 0.9, 0.8)
	task.wait(0.16)
	local lado = V(-dir.Z, 0, dir.X)
	local function camino(f: number): Vector3
		local a = f * 5.2
		return s + ARRIBA * (2 + 27 * f * (0.45 + 0.55 * f)) + (dir * math.sin(a) + lado * math.cos(a)) * (2 + 7 * math.sin(f * math.pi))
	end
	local rastro = Vfx.motas("FxLlamarada", CFrame.new(s), { cada = 30, dura = 1.2, color = ROJO, color2 = CLARO, tam = { 5, 8, 6 }, vida = { 0.3, 0.6 }, vel = { 1, 5 }, abre = 180, giro = { 0, 360 }, brillo = 2.2, suma = 0.75 })
	Vfx.ave("Ave", 1.25, 5, function(f: number)
		local aqui, luego = camino(f), camino(f + 0.03)
		rastro.CFrame = CFrame.new(aqui)
		return CFrame.lookAt(aqui, luego), (0.3 + 0.75 * math.min(1, f * 3)) * math.min(1, (1 - f) * 7)
	end, {
		velo = c1, claro = 0.62,
		acaba = function()
			local alto = camino(1)
			Vfx.fogonazo(alto, 18, c2, 0.4)
			Vfx.rayos(alto, 6, 20, c1, 0.3)
			llamas(alto, ARRIBA, 8, 30, 180, 7)
			brasas(alto, 14, 16, 1.4, c2)
			sonido("explosion", alto, 1.3, 0.8)
		end,
	})
	for i = 1, 4 do -- alas de calor que deja al subir
		task.delay(i * 0.24, function()
			local aqui = camino(i * 0.2)
			Vfx.aro(aqui, ARRIBA, 5 + i, c1, 0.4)
			brasas(aqui, 6, 5, 1, c2)
		end)
	end
end

return Fuego
