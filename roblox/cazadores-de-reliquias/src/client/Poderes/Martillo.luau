--!strict
-- Martillo: pesa. Cada golpe raja el piso y saca roca con la brasa por dentro; el último es el martillo del titán, al rojo, que cae del cielo.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe
local V = Vector3.new
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego, blande: (s: Vector3, dir: Vector3, costado: Vector3, largo: number, despierta: boolean, tarda: number, dura: number, vale: number?) -> (boolean, () -> ()) }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local BRASA, ORO, ROJO = tono(rgb(255, 96, 22), rgb(150, 64, 255)), tono(rgb(255, 196, 84), rgb(224, 176, 255)), tono(rgb(206, 52, 16), rgb(104, 28, 200))
	local NOCHE = tono(rgb(168, 156, 214), rgb(214, 186, 150))
	local VIVO = tono(rgb(255, 150, 44), rgb(184, 110, 255)) -- el martillo gigante, al rojo vivo: con luz clara su piedra parecía madera
	local TIERRA = Vfx.TIERRA
	local ROCAS = { "Roca1", "Roca2", "Roca3" }
	local BRILLO = 1.1

	local E = Estampas.de("Martillo", { luz = BRASA, vivo = ORO, hondo = ROJO, sube = 2, brillo = BRILLO }, otro, mezcla)

	local Martillo = {}
	Martillo.usa = { kits = { "PoderRoca", "Armas" }, dibujos = E.dibujos("Estalla", "Brota", "Brota2", "Tajo", "Tajo2", "Aura", "Queda", "Onda", "Sello", "Huella", "Bocanada", "Titan") }

	local function alLado(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end
	-- El mazazo de arriba abajo: baja por enfrente y acaba en el piso.
	local function mazazo(d: Vfx.Datos, lado: number, alto: number, t: number)
		local s = Vfx.suelo(Vfx.centroDe(d) + d.dir * alto * 0.2)
		Vfx.dibujo(E.nombre("Tajo2"), s, alto, t, { pie = true, z = 2.2, espejo = lado < 0, brillo = BRILLO, cabe = 0.8 })
	end
	-- Piedras de verdad que brincan del golpe.
	local function cascajo(s: Vector3, n: number, radio: number, hacia: Vector3?)
		Vfx.vuelan(ROCAS, s + ARRIBA, n, radio, 0.42, 0.8, { hacia = hacia, tinte = TIERRA })
	end
	-- El martillo del titán: se encuadra la cabeza y un tramo del mango; lo demás se pierde en el cielo. Devuelve dónde pega y cuánto mide.
	local function titan(s: Vector3, alto: number, t: number, z: number): (Vector3, number)
		local lugar, cabe = Vfx.encuadra(s, alto)
		local mide = math.min(alto, cabe * 1.25)
		Vfx.halo(lugar + ARRIBA * mide * 0.3, mide * 1.5, BRASA, t * 0.6, 1.2)
		Vfx.dibujo(E.nombre("Titan"), lugar, mide, t, { pie = true, z = z, brillo = BRILLO })
		return lugar, mide
	end
	-- El de verdad, al rojo vivo, que alguien invisible deja caer en `s`: su puño queda hacia `costado`, en alto y un poco al fondo, para que se
	-- le vean el mango y dos caras de la cabeza (de perfil y acostado parecía una caja). `largo` = del puño a la cabeza; `tarda` = cuándo pega.
	-- Contesta si pudo salir, y con qué romperlo antes de tiempo.
	local QUEDA = math.rad(26) -- lo que sube el mango, ya clavado
	local function blande(s: Vector3, dir: Vector3, costado: Vector3, largo: number, despierta: boolean, tarda: number, dura: number, vale: number?): (boolean, () -> ())
		local lado = (costado + dir * 0.5).Unit
		local puno = s + (lado * (0.2 + 0.74 * math.cos(QUEDA)) + ARRIBA * (0.17 + 0.74 * math.sin(QUEDA))) * largo -- del puño a la cabeza hay 0.74
		local function empuna(f: number): CFrame -- 0 = en alto, 1 = clavado en el piso
			local a = math.rad(116) - (QUEDA + math.rad(116)) * f
			return CFrame.lookAlong(puno, ARRIBA * math.sin(a) - lado * math.cos(a), lado * math.sin(a) + ARRIBA * math.cos(a))
		end
		local sube, baja = tarda - 0.3, 0.3
		local op: Espiritu.OpArma = {
			vale = vale, dura = dura, color = ROJO, claro = VIVO, crece = math.min(0.3, tarda * 0.6),
			arde = function(t: number): number -- al rojo vivo todo el tiempo; al pegar, un fogonazo
				return if t < tarda then 0.85 - 0.35 * math.min(1, t / tarda) else math.max(0.5, 1 - (t - tarda) / 0.4)
			end,
			donde = function(t: number): CFrame
				if t < sube then
					return empuna(0.12 - 0.16 * math.sin(t / sube * math.pi / 2)) -- lo levanta un poco más
				elseif t < tarda then
					local f = (t - sube) / baja
					return empuna(-0.04 + 1.04 * f * f * f)
				end
				local f = math.min(1, (t - tarda) / 0.4)
				return empuna(1 - 0.035 * math.sin(f * math.pi) * (1 - f)) -- rebota apenas
			end,
		}
		return Espiritu.arma("Martillo", largo * 1.15, despierta, op), function()
			op.dura = 0
		end
	end
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E, blande = blande }
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- Corona de picos de roca: salen uno tras otro, alternando el racimo alto y el bajo.
	local function corona(s: Vector3, radio: number, n: number, alto: number, t: number, giro: number, parte: number)
		for i = 1, n do
			local a = giro + i / n * math.pi * 2
			local p = Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * radio)
			if i % 2 == 0 then
				E.toca(i).brote(p, alto, t, parte)
			else -- el racimo bajo y ancho
				Vfx.dibujo(E.nombre("Brota2"), p + ARRIBA * 0.4, alto * 1.1, t, { pie = true, cabe = parte, espejo = i % 4 == 1, brillo = BRILLO })
			end
			task.wait(0.015)
		end
	end

	Martillo.ataques = {
		-- Mazazo: de un lado, del otro y de arriba abajo; cada uno raja un poco más el piso
		function(d: Vfx.Datos)
			local paso = (d.combo - 1) % 3 + 1
			local lado = if paso == 2 then -1 else 1
			local r = d.alcance * 0.6
			local c = Vfx.centroDe(d)
			task.wait(0.1)
			if paso == 3 then
				mazazo(d, 1, d.alcance * 1.25, 0.42)
			else
				E.tajo(d, lado, r, if paso == 1 then 14 else 26, 0.42)
			end
			task.wait(0.1)
			local p = Vfx.suelo(c + d.dir * d.alcance * (if paso == 3 then 0.5 else 0.62) + alLado(d.dir) * (if paso == 3 then 0 else lado * 2.4))
			E.golpe(p + ARRIBA * 3, (if paso == 3 then 12 else 9.5) + d.rework, 0.55, 1)
			E.bocanadas(p + ARRIBA, ARRIBA + d.dir * 0.6, 3 + d.rework, 20, 60, 3.2, 0.7)
			Vfx.chispas(p + ARRIBA, d.dir + ARRIBA * 0.8, 6, 50, 44, d.color, d.color2)
			cascajo(p, 2 + paso, 3)
			if paso == 3 then -- el de arriba deja el piso abierto y saca un pico
				E.huella(p, 5.5 + d.rework * 0.6, 1.8)
				E.onda(p, 7 + d.rework, 0.4)
				E.brote(p + d.dir * 2.6, 8 + d.rework * 1.5, 0.8, 0.3)
			elseif d.rework > 0 then
				eco().E.brote(p + d.dir * 2.2 + alLado(d.dir) * lado * 1.6, 5.5 + d.rework * 1.5, 0.7, 0.3)
			end
			sonido("golpazo", p, 1.3 - paso * 0.1 + azar:NextNumber(0, 0.1), 0.8 + paso * 0.1)
			sonido("rocas", p, 1.3, 0.4)
			sacudir(0.2 + paso * 0.08, p)
		end,
		-- Terremoto: el piso se levanta en dos coronas de roca, la de adentro primero, y queda ardiendo
		function(d: Vfx.Datos)
			local r = d.radio
			E.aura(d, 10, 0.5)
			E.sello(Vfx.suelo(d.pos), 2, r * 0.62, 0.95, 0.9)
			Vfx.junta(d.pos + ARRIBA, 8, 7, d.color, 0.26)
			sonido("retumbo", d.pos, 1.2, 0.8)
			task.wait(0.31)
			local s = Vfx.suelo(Vfx.centroDe(d))
			local giro = azar:NextNumber(0, 6)
			E.huella(s, r * 0.82, 2.2)
			E.onda(s, r * 1.05, 0.55)
			Vfx.halo(s + ARRIBA * 4, r * 2.4, BRASA, 0.4, 1.4)
			E.brasas(s + ARRIBA * 2, r, 14 + d.rework * 4, 1.5)
			cascajo(s, 7 + d.rework, r * 0.6)
			sonido("golpazo", s, 0.75, 1.3)
			sonido("derrumbe", s, 1.1, 0.9)
			sacudir(0.8, s)
			corona(s, r * 0.42, 5, 9 + d.rework, 0.9, giro, 0.3)
			for i = 1, 4 do
				E.bocanadas(s + V(math.cos(giro + i * 1.57), 0.2, math.sin(giro + i * 1.57)) * r * 0.7, ARRIBA, 2, 16, 70, 3.4, 0.8)
			end
			corona(s, r * 0.82, 7 + d.rework, 14 + d.rework * 1.5, 1.05, giro + 0.4, 0.34)
			E.quedan(s, r * 0.8, 3, 1.5)
		end,
		-- Golpe ascendente: el martillo sube y la roca le sigue en columnas
		function(d: Vfx.Datos)
			local lado = Vfx.otroLado(d)
			task.wait(0.06)
			local c = Vfx.centroDe(d)
			E.tajo(d, lado, d.alcance * 0.56, 58, 0.4)
			task.wait(0.07)
			local s = Vfx.suelo(c + d.dir * d.alcance * 0.62)
			local ancho = alLado(d.dir)
			E.brote(s, 21 + d.rework * 2, 1.0, 0.62)
			E.golpe(s + ARRIBA * 3, 9, 0.5, 1.5)
			E.huella(s, 6.5, 2)
			E.onda(s, 9, 0.45)
			E.bocanadas(s + ARRIBA * 2, ARRIBA, 4, 34, 40, 3.2, 0.8)
			Vfx.vuelan(ROCAS, s + ARRIBA * 2, 6 + d.rework, 5, 0.46, 1, { hacia = ARRIBA * 1.5, tinte = TIERRA })
			Vfx.chispas(s + ARRIBA * 2, ARRIBA, 12, 84, 24, d.color, d.color2)
			E.brasas(s + ARRIBA * 6, 5, 8, 1.3)
			sonido("golpazo", s, 1, 1)
			sonido("rocas", s, 1, 0.8)
			sacudir(0.5, s)
			for i = 1, 2 + d.rework do -- las de los lados, abriéndose
				local k = (i + 1) // 2
				task.wait(0.04)
				E.toca(i).brote(s + ancho * (if i % 2 == 0 then 1 else -1) * (3.6 + k * 2.6) + d.dir * (1.5 - k * 2.4), 13 - k * 2.5 + d.rework, 0.9, 0.34)
			end
		end,
		-- Juicio del Titán: cae la noche, su martillo de verdad se levanta a un lado, del tamaño de un templo, y cae al rojo sobre el blanco
		function(d: Vfx.Datos)
			local r, s = d.radio, Vfx.suelo(d.punto)
			local k = r / 15
			Cine.oscurecer(s, NOCHE, 3, d.ajena)
			E.aura(d, 11, 0.8)
			E.sello(s, r * 0.4, r * 0.95, 2.4, 0.6)
			E.camino(d.pos + d.dir * 3, s, 0.8, 6)
			E.pasillo(d.pos + d.dir * 2, s, 0.8, 12 * k, 1.9)
			Vfx.piso("FxAro", s, r * 1.7, r * 0.5, 0.4, d.color, { entra = 0.5, brillo = 2.2, alfa = { 0.7, 0.2, 0.1, 1 }, alto = 0.56 })
			E.brasas(s + ARRIBA, r, 10, 1.2)
			sonido("retumbo", s, 0.8)
			sonido("ascenso", s, 0.8, 0.7)
			local largo = (37 + d.rework * 3) * k -- del puño a la cabeza
			local foro = Vfx.foro(d, s, largo, { fondo = 10, ancho = 13 * k })
			local yunque, fondo = foro.pie, foro.dir -- donde se ve caer
			largo *= foro.k
			local costado = alLado(fondo) * (if azar:NextNumber() < 0.5 then 1 else -1)
			if foro.ajeno and not d.ajena and costado:Dot(yunque - s) < 0 then
				costado = -costado -- junto a un jefe: viene de afuera, no a través de él
			end
			task.wait(0.1)
			local si, romper = blande(yunque, fondo, costado, largo, d.rework > 0, 0.8, 2.6, d.vale)
			Vfx.halo(yunque + costado * largo * 0.9 + ARRIBA * largo, 30 * k * foro.k, BRASA, 0.7, 1.4)
			sonido("golpazo", s, 1.5, 0.5)
			if not si then
				task.wait(0.4)
				titan(yunque, (r * 2.6 + d.rework * 2) * foro.k, 2, 1.5)
				task.wait(0.4)
			else
				task.wait(0.8)
			end
			-- el golpe
			local atras = Vfx.suelo(yunque + fondo * 7 * k) -- lo que revienta queda detrás del martillo
			Cine.fogonazo(NOCHE, 0.2, d, s)
			if foro.ajeno then -- el martillo se vio caer junto a quien ataca: su reventón allá, y el que pega, en su lugar
				E.golpe(atras + ARRIBA * 8 * k, 26 * k * foro.k, 0.8, -4)
				atras = Vfx.suelo(s + fondo * 4)
			end
			E.estalla(atras, r, d.color, d.color2, 1.2)
			E.huella(s, r * 1.1, 3)
			E.onda(s, r * 1.7, 0.65)
			Vfx.piso("FxAro", s, 4, r * 1.8, 0.5, d.color, { brillo = 2.2, alto = 0.56 })
			cascajo(s, 12 + d.rework * 2, r)
			Vfx.chispas(s + ARRIBA, ARRIBA, 20, 96, 66, d.color, d.color2)
			E.brasas(s + ARRIBA * 3, r * 1.3, 20, 1.8)
			sonido("golpazo", s, 0.6, 1.6)
			sonido("derrumbe", s, 0.8, 1.2)
			sonido("explosion", s, 0.8, 0.8)
			sacudir(1.2, s)
			E.muralla(yunque, fondo, r * 1.8, 25 * k * foro.k, 8 + d.rework, 1.7)
			for i = 1, 4 do
				E.bocanadas(s + V(math.cos(i * 1.57), 0.2, math.sin(i * 1.57)) * r * 0.6, ARRIBA, 2, 20, 70, 4, 0.9)
			end
			if d.rework > 0 then -- despierta: el piso da otro tumbo; con el Rework II cae el de la otra mano y revienta al primero
				if d.rework > 1 and si and eco().blande(yunque, fondo, -costado, largo, true, 0.45, 1.8, d.vale) then
					task.wait(0.45)
					romper() -- los dos clavados, uno contra otro, parecían una casita
					eco().E.golpe(yunque + ARRIBA * 8 * k * foro.k, 26 * k * foro.k, 0.8, -4)
					cascajo(s, 10, r)
					sonido("golpazo", s, 0.7, 1.4)
					sacudir(1, s)
				else
					task.wait(0.4)
					sacudir(0.5, s)
				end
				eco().E.onda(s, r * 2, 0.6)
			end
			E.quedan(s, r * 0.9, 5, 1.8)
		end,
	}

	-- Cuarto golpe seguido: el mazazo grande; la grieta corre hacia adelante sacando picos cada vez más altos
	function Martillo.cierre(d: Vfx.Datos)
		local c = Vfx.centroDe(d)
		local ancho = alLado(d.dir)
		mazazo(d, -1, d.alcance * 1.7, 0.5)
		task.wait(0.1)
		local p = Vfx.suelo(c + d.dir * d.alcance * 0.55)
		E.golpe(p + ARRIBA * 4, 14 + d.rework * 1.5, 0.7, 1.5)
		E.huella(p, 9, 2.2)
		E.onda(p, 13, 0.5)
		Vfx.halo(p + ARRIBA * 3, 22, BRASA, 0.35, 1.4)
		E.bocanadas(p + ARRIBA * 2, ARRIBA + d.dir * 0.5, 4, 26, 70, 3.6, 0.8)
		cascajo(p, 7, 6, d.dir)
		Vfx.chispas(p + ARRIBA, d.dir + ARRIBA, 14, 78, 50, d.color, d.color2)
		E.brasas(p + ARRIBA * 2, 7, 10, 1.3)
		sonido("golpazo", p, 0.85, 1.2)
		sonido("derrumbe", p, 1.3, 0.7)
		sacudir(0.6, p)
		for i = 1, 4 do -- en zigzag, para que no se tapen
			task.wait(0.045)
			E.toca(i).brote(p + d.dir * (i * 3.4 - 1) + ancho * (if i % 2 == 0 then 1 else -1) * (if i == 4 then 0 else 4.4), 7 + i * 3.4 + d.rework, 0.9, 0.36)
		end
	end

	-- Remate: el martillo del titán cae sobre el que queda, y el piso se abre en corona
	function Martillo.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		E.sello(s, 3, 13, 2, 0.8)
		sonido("ascenso", s, 0.9, 0.6)
		if ya then
			E.golpe(s + ARRIBA * 9, 28, 0.8, -3)
		else
			local lugar, mide = Vfx.encuadra(s, 30) -- tan grande como quepa en la pantalla, con el mango del lado contrario al arma de quien ataca
			if not blande(s, dir, -alLado(dir), mide * 1.3, false, 0.34, 1.7, if de then de.vale else nil) then
				lugar, mide = titan(s, 30, 1.7, 1)
			end
			task.wait(0.34)
			E.golpe(lugar + dir * 4 + ARRIBA * mide * 0.3, mide, 0.8, -3)
		end
		E.huella(s, 11, 2.6)
		E.onda(s, 16, 0.6)
		Vfx.piso("FxAro", s, 3, 17, 0.5, c1, { brillo = 2.2, alto = 0.56 })
		cascajo(s, 8, 8)
		Vfx.chispas(s + ARRIBA, ARRIBA, 16, 90, 66, c1, c2)
		E.brasas(s + ARRIBA * 3, 12, 18, 1.6)
		sonido("golpazo", s, 0.7, 1.5)
		sonido("derrumbe", s, 0.9, 1)
		sacudir(0.9, s)
		local ancho = alLado(dir)
		for i, x in { -10, 10, -15, 15 } do -- picos a los dos lados
			task.wait(0.04)
			E.brote(s + ancho * x + dir * (i // 3 * 3), 13 - i, 1.1, 0.3)
		end
	end

	Martillo.estampas = E
	return Martillo
end
