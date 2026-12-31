--!strict
-- Guadaña: manda la hoja. Siegas anchísimas de filo blanco y lomo negro que sueltan almas, el corte de arriba abajo,
-- la cosecha que las aspira, la media luna que vuela girando y la segadora que sale bajo la luna negra.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V = Vector3.new
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego, corte: (s: Vector3, alto: number, ladeo: number, t: number, z: number?) -> () }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local VIOLETA, HONDO, LILA = tono(rgb(96, 26, 168), rgb(14, 96, 168)), tono(rgb(98, 18, 92), rgb(10, 60, 110)), tono(rgb(243, 184, 255), rgb(184, 250, 255))
	local NOCHE = tono(rgb(196, 150, 255), rgb(130, 196, 240))
	local PARDA = rgb(228, 206, 184) -- noche tibia: contra una violeta el Segador se pierde
	local A = CFrame.Angles
	local BRILLO = 1.12

	local E = Estampas.de("Guadana", { luz = VIOLETA, vivo = LILA, hondo = HONDO, sube = 9, derecho = true, brillo = BRILLO }, otro, mezcla)

	-- Hacia la derecha de quien mira la pantalla.
	local function derecha(dir: Vector3): Vector3
		local cam = workspace.CurrentCamera
		return if cam then cam.CFrame.RightVector else V(-dir.Z, 0, dir.X)
	end
	-- La siega: la media luna que barre por enfrente (el cuerpo se ve por el hueco). `giro` de más: 180 = barre por detrás.
	local function siega(d: Vfx.Datos, lado: number, radio: number, ladeo: number, t: number, giro: number?)
		Vfx.dibujo(E.nombre("Tajo"), Vfx.centroDe(d) + ARRIBA * radio * 0.24, radio * 2.8, t, { z = 2.4, giro = -ladeo * lado + (giro or 0), espejo = lado > 0, brillo = BRILLO * 0.96 })
	end
	-- El corte de arriba abajo, de pie en `s`: `ladeo` en grados.
	local function corte(s: Vector3, alto: number, ladeo: number, t: number, z: number?)
		Vfx.dibujo(E.nombre("Tajo2"), s + ARRIBA * alto * 0.5, alto, t, { z = z or 0.5, giro = ladeo, cabe = 0.7, espejo = ladeo < 0, brillo = BRILLO })
	end
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E, corte = corte }
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- Almas que se escapan hacia `dir`.
	local function almas(p: Vector3, dir: Vector3, n: number, fuerza: number, tam: number)
		E.bocanadas(p, dir, n, fuerza, 50, tam, 0.8)
	end
	-- Las almas de alrededor vuelan hacia quien cosecha.
	local function aspira(d: Vfx.Datos, radio: number, n: number, t: number)
		local fase = azar:NextNumber(0, 6)
		for i = 1, n do
			local a = fase + i / n * math.pi * 2
			local desde = Vfx.centroDe(d) + V(math.cos(a) * radio, azar:NextNumber(0, 3), math.sin(a) * radio)
			local f = 0
			Vfx.dibujo(E.nombre("Queda"), desde, 4.4, t, { veces = 16, z = 1, cabe = 0.14, espejo = i % 2 == 0, brillo = BRILLO, crece = { 0.5, 1, 1, 0.8, 0.3 }, sigue = function()
				return desde:Lerp(Vfx.centroDe(d) + ARRIBA, f * f)
			end })
			durante(t, function(x)
				f = x
			end)
		end
	end
	-- Lo que deja un tajo grande en el piso: el reventón bajo, la cicatriz, el aro y las almas.
	local function herida(s: Vector3, r: number, fuerza: number, z: number?)
		E.golpe(s + ARRIBA * r * 0.45, r * 1.7, 0.75, z or 1)
		E.huella(s, r * 0.9, 2.4)
		E.onda(s, r * 1.3, 0.55)
		almas(s + ARRIBA * 2, ARRIBA, 5, r * 3, r * 0.42)
		E.brasas(s + ARRIBA, r, 10, 1.2, LILA)
		sonido("filo", s, 0.6, 1.3)
		sonido("golpazo", s, 0.8, fuerza)
		sacudir(fuerza, s)
	end

	local Guadana = {}
	Guadana.usa = { kits = { "Armas", "PoderSegador" }, dibujos = E.dibujos("Tajo", "Tajo2", "Estalla", "Brota", "Aura", "Bola", "Queda", "Onda", "Sello", "Huella", "Bocanada", "Segadora", "Luna") }
	Guadana.ataques = {
		-- Siega: de un lado, del otro, de arriba abajo; el cuarto golpe lo agranda el cierre
		function(d: Vfx.Datos)
			local lado = Vfx.otroLado(d)
			local r = d.alcance * 0.95
			task.wait(0.07)
			local c = Vfx.centroDe(d)
			local enfrente = Vfx.suelo(c + d.dir * r * 0.75)
			if d.combo == 3 then -- de arriba abajo
				corte(enfrente, r * 1.7 + d.rework, 0, 0.4, 0)
				E.huella(enfrente, 4, 1.2)
				almas(enfrente + ARRIBA * 3, ARRIBA, 2 + d.rework, 16, 2.6)
				sonido("filo", d.pos, 1.3, 0.5)
			else
				siega(d, lado, r, if d.combo == 1 then 18 elseif d.combo == 2 then -12 else 30, 0.34)
				almas(c + d.dir * r * 0.8 + ARRIBA * 2, d.dir + ARRIBA * 0.6, 1 + d.rework, 14, 2.4)
			end
			Vfx.chispas(c + d.dir * r * 0.5, d.dir + V(-d.dir.Z, 0, d.dir.X) * -lado * 0.7, 5 + d.rework * 2, 44, 28, d.color2, d.color)
			sonido("tajo", d.pos, 0.85 + azar:NextNumber(0, 0.15))
			sonido("filo", d.pos, 1.2, 0.35)
		end,
		-- Cosecha: una siega por delante, otra por detrás, y las almas de alrededor vuelan hacia ella y la curan
		function(d: Vfx.Datos)
			local r = d.radio
			E.sello(Vfx.suelo(d.pos), 2, r * 0.55, 1.2, -1.5)
			E.aura(d, 10, 0.45)
			sonido("succion", d.pos, 1.1, 0.7)
			task.wait(0.15)
			local s = Vfx.suelo(Vfx.centroDe(d))
			siega(d, 1, r * 0.62, 8, 0.4)
			E.onda(s, r * 1.1, 0.5)
			sonido("filo", d.pos, 0.7)
			sacudir(0.3, s)
			aspira(d, r * 0.95, 6 + d.rework * 2, 0.5)
			task.wait(0.13)
			siega(d, -1, r * 0.7, -10, 0.42)
			E.huella(s, r * 0.7, 1.8)
			Vfx.chispas(s + ARRIBA * 2, ARRIBA, 8, 50, 80, d.color2, d.color)
			sonido("tajo", d.pos, 0.7)
			sacudir(0.4, s)
			if d.rework > 0 then -- hoces que brotan alrededor
				local a0 = math.atan2(d.dir.Z, d.dir.X)
				for i = 1, 1 + d.rework do
					local a = a0 + (i - (2 + d.rework) / 2) * 1.1
					eco().E.brote(s + V(math.cos(a), 0, math.sin(a)) * r * 0.85, 9, 0.7, 0.4)
				end
			end
			task.wait(0.34)
			-- lo cosechado la cura
			local c = Vfx.centroDe(d)
			E.brasas(c - ARRIBA * 2, 4, 8, 0.9, LILA)
			Vfx.junta(c + ARRIBA, 7, 6, LILA, 0.3)
			sonido("recoger", c, 0.8, 0.6)
		end,
		-- Media luna errante: un tajo suelta la hoja, que sale girando
		function(d: Vfx.Datos)
			E.aura(d, 9, 0.4)
			sonido("viento", d.pos, 1.5, 0.6)
			task.wait(0.25)
			local c = Vfx.centroDe(d)
			siega(d, 1, 15, 22, 0.4) -- el tajo que la suelta, de lado a lado de la pantalla
			E.onda(Vfx.suelo(c), 12, 0.4)
			almas(c + d.dir * 6 + ARRIBA * 2, d.dir + ARRIBA * 0.4, 3 + d.rework, 26, 2.6)
			Vfx.chispas(c + d.dir * 4, d.dir, 6 + d.rework * 2, 50, 30, d.color2, d.color)
			sonido("filo", d.pos, 0.75, 1.2)
			sacudir(0.35, d.pos)
		end,
		-- Luna negra: se hace de noche, sale la luna y delante de ella el Segador, que echa atrás una guadaña del tamaño de una torre y siega
		-- de lado a lado todo lo que hay donde apuntas. Con el Rework II la regresa. (Sin su cuerpo: la segadora dibujada y su tajo.)
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local der = derecha(d.dir)
			local golpe = 0.95
			local alto = 33 + d.rework * 1.5
			local foro = Vfx.foro(d, s, alto, { detras = 14 }) -- el centro de la siega
			local centro, fondo = foro.pie, foro.dir
			alto *= foro.k
			local k = alto / 24
			local largo = (34 + d.rework) * foro.k
			local lado = if Vfx.conJefe(s) or azar:NextNumber() < 0.5 then 1 else -1 -- a un jefe, del lado en que su cuerpo queda por fuera: él lo taparía
			local doble = d.rework >= 2
			local dura = if doble then 2.3 else 2.0
			local costado = V(-fondo.Z, 0, fondo.X)
			-- El Segador se planta a un costado, detrás de lo que va a segar y de frente a quien lo llamó; la guadaña gira en su hombro por un
			-- plano que da la cara a la cámara: sale de lo alto de su lado, pasa por encima de todo y muerde el piso del otro.
			local hombroEn = centro + costado * lado * 17 * foro.k + fondo * 7 + ARRIBA * 14 * k
			local frente = CFrame.lookAt(Vector3.zero, -fondo)
			local base = frente + (Vfx.suelo(hombroEn) - frente.RightVector * 6 * k)
			local function angulo(t: number): number -- grados: 0 = al cielo, 90 = tendida hacia el otro lado
				if t < golpe - 0.55 then -- sale con ella tendida hacia afuera: entera a la vista
					return -78
				elseif t < golpe - 0.2 then -- la baja y se echa atrás, despacio: pesa
					local f = (t - (golpe - 0.55)) / 0.35
					return -78 - 26 * (1 - (1 - f) ^ 2)
				elseif t < golpe then -- el latigazo: por encima de todo
					local f = (t - (golpe - 0.2)) / 0.2
					return -104 + 221 * f * f
				end
				local f = math.min(1, (t - golpe) / 0.35) -- muerde, rebota y queda clavada
				local clavada = 117 - 7 * math.sin(f * math.pi) * (1 - f)
				if doble and t > golpe + 0.4 then -- la arranca y la regresa
					local g = math.min(1, (t - golpe - 0.4) / 0.24)
					local h = math.min(1, math.max(0, t - golpe - 0.64) / 0.3)
					return clavada + (-96 - clavada) * g * g + 12 * math.sin(h * math.pi * 0.5)
				end
				return clavada
			end
			local function hombro(t: number): (CFrame, Vector3, Vector3)
				local r = math.rad(angulo(t))
				local va = ARRIBA * math.cos(r) - costado * lado * math.sin(r)
				local filo = -ARRIBA * math.sin(r) - costado * lado * math.cos(r) -- hacia donde siega
				local sale = 1 - (1 - math.clamp(t / 0.3, 0, 1)) ^ 3
				return CFrame.lookAlong(hombroEn - ARRIBA * alto * (1 - sale), va, -fondo), va, filo
			end
			-- la medida de la pieza cuenta sus luces, que salen mucho más que el asta: pedida tal cual llega de menos de la mitad
			local hoja = Espiritu.arma("Guadana", largo * 2.2, d.rework > 0, {
				vale = d.vale, dura = dura, color = VIOLETA, claro = if d.rework == 1 then eco().E.vivo else LILA, crece = 0.3,
				arde = function(t: number): number
					return if t < 0.3 then 1 elseif t < golpe - 0.14 then 0.55 elseif t < golpe + 0.1 then 0.9 else math.max(0.3, 0.9 - (t - golpe - 0.1) / 0.4) -- nunca del todo oscura: de noche se perdería
				end,
				donde = function(t: number): CFrame
					local h, va, filo = hombro(t)
					local regresa = doble and t > golpe + 0.4 and t < golpe + 0.66 -- el filo por delante, vaya o venga
					return CFrame.lookAlong(h.Position + va * 8 * k, va, if regresa then filo else -filo)
				end,
			})
			if hoja then
				local cuerpo, brazo = Vfx.cuerpo("Segador", d.color2), Vfx.cuerpo("SegadorBrazo", d.color2)
				local nace = os.clock()
				durante(dura, function(f)
					if f >= 1 then
						Vfx.quita(cuerpo)
						Vfx.quita(brazo)
						return
					end
					local t = os.clock() - nace
					local sale = 1 - (1 - math.clamp(t / 0.3, 0, 1)) ^ 3
					local talla = Vector3.one * k * math.clamp((dura - t) / 0.15, 0.02, 1)
					-- el cuerpo se va con el golpe: un poco hacia donde siega
					local carga = math.rad(math.clamp(angulo(t), -104, 117) * 0.06 * lado)
					Vfx.colocar(cuerpo, base * CFrame.new(0, -alto * (1 - sale), 0) * A(0, 0, carga), talla)
					Vfx.colocar(brazo, (hombro(t)), talla)
				end)
				local pecho = base.Position + ARRIBA * alto * 0.56
				local _ = der
				Cine.oscurecer(s, PARDA, 2.5, d.ajena)
				E.aura(d, 10, 0.5)
				E.sello(s, 2, r, 2.1, -0.6)
				Vfx.dibujo(E.nombre("Luna"), pecho + fondo * 9, alto * 1.45, dura, { veces = 9, z = -3, brillo = BRILLO, crece = { 0.3, 1, 1, 1, 1, 1, 1, 0.8 }, alfa = { 0.5, 0, 0, 0, 0, 0, 0, 0.5 } })
				Vfx.alumbra(pecho - fondo * 8, 60, LILA, 5, dura)
				sonido("magia", s, 0.6, 0.8)
				sonido("latido", s, 0.8, 1)
				task.delay(0.35, aspira, d, r, 4 + d.rework * 2, 0.4)
				task.wait(golpe - 0.1)
				sonido("tajo", s, 0.5, 1.4)
				task.wait(0.1)
				Cine.fogonazo(PARDA, 0.18, d, s)
				-- la estela de la siega a ras del piso, y lo que deja
				Vfx.dibujo(E.nombre("Tajo"), centro + ARRIBA * largo * 0.45, largo * 2.3, 0.45, { z = -2, giro = 20 * lado, espejo = lado < 0, brillo = BRILLO })
				local muerde = centro - costado * lado * 21 * foro.k
				herida(muerde + fondo * 7, r * 0.5, 1, -3) -- detrás de la hoja clavada
				if foro.ajeno then -- la siega se vio allá, junto a quien ataca: aquí, donde pega, se abre la herida
					E.golpe(s + ARRIBA * r * 0.25, r * 1.2, 0.5)
				end
				E.onda(s, r * 1.2, 0.5)
				E.huella(s, r * 0.8, 2.2)
				almas(s + ARRIBA * 2, ARRIBA, 5 + d.rework, 30, 3)
				sonido("chillido", s, 0.8, 0.6)
				Vfx.alumbra(s + ARRIBA * 6, 50, LILA, 4, 0.8)
				E.muralla(centro + fondo * 16 * foro.k, fondo, 22, 20, 6 + d.rework, 1.4)
				for i = -1, 1, 2 do
					E.brote(s + der * i * r * 0.9 - d.dir * 2, 11 + d.rework, 0.8, 0.45)
				end
				if doble then
					task.wait(0.52)
					Vfx.dibujo(E.nombre("Tajo"), centro + ARRIBA * largo * 0.45, largo * 2.3, 0.4, { z = -2, giro = -20 * lado, espejo = lado > 0, brillo = BRILLO })
					herida(s, r * 0.5, 0.8)
					E.onda(s, r * 1.3, 0.5)
					sonido("filo", s, 0.9, 1)
					sonido("tajo", s, 0.6, 1.2)
					sacudir(0.8, s)
				end
				task.wait(0.4)
				E.quedan(s, r * 0.7, 4, 1.1)
				task.wait(dura - golpe - 0.4 - (if doble then 0.52 else 0) - 0.05)
				almas(pecho, ARRIBA, 6, 26, 4) -- se deshace en almas
				return
			end
			Cine.oscurecer(s, NOCHE, 2.3, d.ajena)
			E.aura(d, 10, 0.5)
			E.sello(s, 2, r, 2.1, -0.6)
			sonido("magia", s, 0.6, 0.8)
			sonido("latido", s, 0.8, 1)
			-- la segadora al fondo y, detrás de ella, la luna encendida: su silueta negra se recorta a contraluz
			local lugar, alta = E.figura("Segadora", s + d.dir * r * 0.5, 27 + d.rework * 1.5, 1.85, { z = 0, ritmo = 1 })
			Vfx.dibujo(E.nombre("Luna"), lugar + d.dir * 3 + ARRIBA * alta * 0.56, alta * 1.3, 2.1, { veces = 9, z = -3, brillo = BRILLO, crece = { 0.3, 1, 1, 1, 1, 1, 1, 0.8 }, alfa = { 0.5, 0, 0, 0, 0, 0, 0, 0.5 } })
			task.wait(0.12)
			if d.rework > 0 then
				task.delay(0.3, function()
					local fase = azar:NextNumber(0, 6)
					for i = 1, 3 + d.rework * 2 do -- almas que acuden a ella
						local a = fase + i * 1.3
						Vfx.dibujo(eco().E.nombre("Queda"), Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * r * 0.8) + ARRIBA * 2, 4, 0.6, { veces = 16, sube = 9, brillo = BRILLO, crece = { 0.4, 1, 1, 0.5 } })
					end
				end)
			end
			task.wait(0.83 - 0.06)
			-- el tajo
			corte(s - der * r * 0.15, math.min(alta * 0.95, r * 1.5), 14, 0.5, 1.5)
			sonido("tajo", s, 0.6, 1.2)
			task.wait(0.06)
			Cine.fogonazo(NOCHE, 0.18, d, s)
			herida(s, r * 0.62, 1)
			sonido("chillido", s, 0.8, 0.6)
			Vfx.alumbra(s + ARRIBA * 6, 50, LILA, 4, 0.8)
			for i = -1, 1, 2 do -- hoces a los lados: el centro queda libre
				E.brote(s + der * i * r * 0.8 + d.dir * 2, 11 + d.rework, 0.8, 0.45)
			end
			if d.rework >= 2 then -- un segundo filo cruza la herida
				task.wait(0.22)
				eco().corte(s, r * 1.3, -55, 0.45, 1.5)
				eco().E.onda(s, r * 1.2, 0.5)
				sonido("filo", s, 0.9, 1)
			end
			task.wait(0.4)
			E.quedan(s, r * 0.7, 4, 1.1)
		end,
	}

	-- Cuarto golpe seguido: una siega enorme barre todo el frente y una hoz brota donde pega
	function Guadana.cierre(d: Vfx.Datos)
		local r = math.clamp(d.alcance, 11, 18)
		local c = Vfx.centroDe(d)
		local lado = Vfx.otroLado(d)
		siega(d, lado, r * 1.45, 4, 0.46)
		local p = Vfx.suelo(c + d.dir * r * 0.95)
		E.brote(p, 10 + d.rework, 0.7, 0.45)
		E.golpe(p + d.dir * 2 + ARRIBA * 3, 9 + d.rework, 0.5, -1)
		E.onda(p, r * 0.8, 0.45)
		E.huella(p, 5, 1.6)
		almas(p + ARRIBA * 3, ARRIBA + d.dir * 0.3, 4, 24, 3)
		Vfx.chispas(p, d.dir + ARRIBA * 0.3, 12, 70, 40, d.color2, d.color)
		sonido("golpazo", p, 1, 0.9)
		sonido("filo", p, 0.6)
		sacudir(0.4, p)
	end

	-- La media luna vuela girando, grande: nada detrás que la tape; su rastro va por el piso
	function Guadana.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
		local k = tam / 8 * (1 + rework * 0.08)
		local quita = Vfx.dibujo(E.nombre("Bola"), p.Position, 20 * k, 6, { veces = 30, z = 1.2, cabe = 0.85, brillo = BRILLO, sigue = function()
			return p.Position + ARRIBA * 2
		end })
		local desde = 6
		return {
			mueve = function(cf: CFrame, _giro: number, avance: number)
				desde += avance
				if desde > 11 then -- la cicatriz que deja y el aro que jala
					desde = 0
					local q = Vfx.suelo(cf.Position)
					E.huella(q, 4.5 * k, 1.2)
					E.onda(q, tam * 1.1, 0.4)
					almas(q + cf.RightVector * (if azar:NextNumber() < 0.5 then 5 else -5) * k + ARRIBA * 2, ARRIBA, 1 + rework, 12, 2.6)
				end
			end,
			acaba = quita,
		}
	end

	function Guadana.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
		local s = Vfx.suelo(pos)
		if grande then
			E.estalla(s, radio * 0.9, c1, c2)
			corte(s, radio * 2.2, 35, 0.4, 2)
			sonido("golpazo", pos, 1, 0.9)
			sacudir(0.5, pos)
		else
			E.golpe(pos, radio * 2.2, 0.6, 1)
			E.onda(s, radio * 1.2, 0.45)
			E.huella(s, radio * 0.7, 1.6)
			corte(s, radio * 2, 35, 0.4, 2)
			almas(pos, ARRIBA, 4, 24, 2.8)
			sacudir(0.4, pos)
		end
		Vfx.chispas(pos, ARRIBA, 10, 64, 80, c2, c1)
		sonido("filo", pos, 0.8)
	end

	-- Remate: la segadora sale detrás del vencido, abre los brazos y su tajo cae de arriba abajo
	function Guadana.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?)
		local s = Vfx.suelo(p)
		E.sello(s, 3, 12, 1.7, 1)
		sonido("latido", p, 1, 1)
		local alta = 30
		if not ya then -- si el Segador acaba de salir, sólo el tajo
			local _, mide = E.figura("Segadora", s + dir * 5 + derecha(dir) * 3.5, 30, 1.5, { z = -1, ritmo = 1 })
			alta = mide
		end
		task.wait(if ya then 0.2 else 0.62)
		corte(s - derecha(dir) * 1.5, math.min(alta * 0.9, 22), -16, 0.5, 0)
		sonido("tajo", p, 0.6, 1.2)
		task.wait(0.07)
		herida(s, 8, 0.9, -3) -- por detrás del vencido: no tapa a quien remata
		Vfx.chispas(s + ARRIBA, ARRIBA, 14, 80, 70, c2, c1)
		sonido("chillido", s, 0.8, 0.6)
		task.wait(0.5)
		E.quedan(s, 8, 4, 1)
	end

	Guadana.estampas = E
	return Guadana
end
