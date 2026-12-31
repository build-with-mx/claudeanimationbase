--!strict
-- Dragón: manda la hoja. Zarpazos de tres garras de jade, el rasguño de arriba abajo, las fauces que se cierran,
-- el dragón que sube enroscado entre nubes y el que sale entero de la espada; donde revienta, su cabeza ruge.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe
local V = Vector3.new
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO = Color3.new(1, 1, 1)

type Lado = { E: Estampas.Juego, colmillos: (s: Vector3, dir: Vector3, radio: number, n: number, alto: number, abre: number) -> (), dragon: (mide: number, dura: number, hacia: Vector3, espejo: boolean, z: number, camino: (f: number) -> Vector3) -> () }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local JADE, HONDO, PALIDO = tono(rgb(12, 128, 112), rgb(206, 72, 16)), tono(rgb(17, 84, 147), rgb(150, 30, 22)), tono(rgb(170, 255, 224), rgb(255, 236, 160))
	local NOCHE = tono(rgb(222, 176, 150), rgb(160, 166, 220)) -- tibia: en una noche verde el dragón de jade se pierde
	local BRILLO = 1

	local E = Estampas.de("Dragon", { luz = JADE, vivo = PALIDO, hondo = HONDO, sube = 5, brillo = BRILLO }, otro, mezcla)

	-- Hacia la derecha de quien mira la pantalla.
	local function derecha(dir: Vector3): Vector3
		local cam = workspace.CurrentCamera
		return if cam then cam.CFrame.RightVector else V(-dir.Z, 0, dir.X)
	end
	-- El rasguño de arriba abajo, de pie en `s`: `ladeo` en grados.
	local function rasguno(s: Vector3, alto: number, ladeo: number, t: number, z: number?)
		Vfx.dibujo(E.nombre("Tajo2"), s + ARRIBA * alto * 0.5, alto, t, { z = z or 0.5, giro = ladeo, cabe = 0.7, espejo = ladeo < 0, brillo = BRILLO })
	end
	-- Nubes de templo que salen sopladas.
	local function nubes(p: Vector3, dir: Vector3, n: number, fuerza: number, tam: number)
		E.bocanadas(p, dir, n, fuerza, 60, tam, 0.8)
	end
	-- Colmillos de jade que brotan en arco alrededor de `s`, hacia `dir`.
	local function colmillos(s: Vector3, dir: Vector3, radio: number, n: number, alto: number, abre: number)
		local a0 = math.atan2(dir.Z, dir.X)
		for i = 1, n do
			local a = a0 + (if n > 1 then (i - 1) / (n - 1) - 0.5 else 0) * abre
			task.delay((i - 1) * 0.03, function()
				E.toca(i).brote(s + V(math.cos(a), 0, math.sin(a)) * radio, alto * (if i % 2 == 0 then 1.15 else 0.92), 0.75, 0.4)
			end)
		end
	end

	-- El dragón entero, visto por el lomo, con la cabeza hacia `hacia`; `camino(f)` = dónde va su centro, f de 0 a 1.
	local function dragon(mide: number, dura: number, hacia: Vector3, espejo: boolean, z: number, camino: (f: number) -> Vector3)
		local nace = os.clock()
		Vfx.dibujo(E.nombre("Bola"), camino(0), mide, dura, { veces = 20, z = z, cabe = 0.95, brillo = BRILLO, espejo = espejo, cae = hacia, sigue = function()
			return camino(math.clamp((os.clock() - nace) / dura, 0, 1))
		end })
	end
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E, colmillos = colmillos, dragon = dragon }
	end
	local function eco(): Lado
		return lados[not otro]
	end

	-- La mordida: fauces de luz que se cierran de golpe en `p` a los 0.14 s; `alMorder` corre en ese instante.
	local function mordida(p: Vector3, tam: number, alMorder: () -> ())
		Vfx.dibujo(E.nombre("Muerde"), p, tam, 0.7, { z = -0.5, cabe = 0.8, brillo = BRILLO })
		task.delay(0.14, alMorder)
	end

	local Dragon = { duerme = "JefeDragon" }
	-- Cuándo salió el último Dragón de verdad: lo que vuela entonces no lleva sus dragones dibujados (son para cuando él no puede).
	local salio = -9
	Dragon.usa = { dibujos = E.dibujos("Tajo", "Tajo2", "Estalla", "Brota", "Aura", "Queda", "Onda", "Sello", "Huella", "Bocanada", "Cabeza", "Muerde", "Melena", "Bola") }
	table.insert(Dragon.usa.dibujos, "FxCuadritos")
	Dragon.ataques = {
		-- Garra de dragón: tres garras de un lado, del otro, y el rasguño de arriba abajo; el cuarto golpe lo cierran las fauces
		function(d: Vfx.Datos)
			local lado = Vfx.otroLado(d)
			local r = d.alcance * 1.05
			task.wait(0.04)
			local c = Vfx.centroDe(d)
			local enfrente = Vfx.suelo(c + d.dir * r * 0.8)
			if d.combo == 3 then
				rasguno(enfrente, r * 1.7 + d.rework, 0, 0.36, 0)
				E.huella(enfrente, 3.6, 1.1)
				sonido("raspar", d.pos, 1.7, 0.35)
			else
				E.tajo(d, lado, r, if d.combo == 1 then 30 elseif d.combo == 2 then -16 else 48, 0.3)
			end
			nubes(c + d.dir * r * 0.8 + ARRIBA * 2, d.dir + ARRIBA * 0.4, 1 + d.rework, 14, 2.4)
			Vfx.chispas(c + d.dir * r * 0.6, d.dir + V(-d.dir.Z, 0, d.dir.X) * lado * 0.6, 6 + d.rework * 2, 44, 40, d.color2, d.color)
			sonido("tajo", d.pos, 1.2 + azar:NextNumber(0, 0.2))
		end,
		-- Colmillo: embiste dentro de la melena del dragón (se ve por la nuca), deja zarpazos por el camino y las fauces se cierran al llegar
		function(d: Vfx.Datos)
			local s, fin = Vfx.suelo(d.pos), d.pos + d.dir * d.largo
			Vfx.polvo(d.pos, 6, 4)
			sonido("rugido", d.pos, 1.5, 0.7)
			sonido("soplo", d.pos, 1.2)
			Vfx.dibujo(E.nombre("Melena"), d.pos, 15 + d.rework, 0.34, { veces = 24, z = 0.6, cabe = 0.95, brillo = BRILLO, crece = { 0.5, 1, 1, 1, 1, 0.7 }, sigue = function()
				return Vfx.centroDe(d) + ARRIBA * 0.8
			end })
			local n = math.max(2, math.floor(d.largo / 9))
			local lado = derecha(d.dir)
			for i = 1, n do -- los zarpazos del camino, a un lado y al otro
				task.delay(0.03 + i / n * 0.12, function()
					local p = Vfx.suelo(s + d.dir * (d.largo * (i - 0.2) / n) + lado * (if i % 2 == 0 then 4.5 else -4.5))
					E.huella(p, 3.4, 1.3)
					nubes(p + ARRIBA * 1.5, lado * (if i % 2 == 0 then 1 else -1) + ARRIBA, 1, 10, 2.6)
				end)
			end
			task.wait(0.1)
			local q = Vfx.suelo(fin)
			local p = Vfx.suelo(q + d.dir * (d.radio * 0.6 + 10))
			mordida(p + ARRIBA * 9, d.radio * 4.6 + d.rework * 2, function() -- fauces del ancho de media pantalla
				E.muralla(p + d.dir * 7, d.dir, d.radio * 2.6, 16 + d.rework * 2, 5, 0.8)
				E.onda(q, d.radio * 1.3, 0.5)
				E.huella(p, d.radio * 0.7, 1.8)
				nubes(p + ARRIBA * 2, d.dir + ARRIBA * 0.6, 4, 30, 3)
				Vfx.chispas(p + ARRIBA * 3, d.dir + ARRIBA * 0.4, 14, 60, 40, d.color2, d.color)
				if d.rework > 0 then
					eco().colmillos(q, d.dir, d.radio * 1.6 + 5, 1 + d.rework, 8, 2.6)
				end
				sonido("golpazo", fin, 1.3, 0.8)
				sonido("acero", fin, 0.8, 0.6)
				sacudir(0.4, fin)
			end)
		end,
		-- Espiral ascendente: el dragón sale del piso y sube culebreando detrás de ti; pega al subir y al abrirse. Despierto suben dos, cruzados.
		function(d: Vfx.Datos)
			local r = d.radio
			local pie = Vfx.suelo(d.pos)
			E.sello(pie, 2, r * 0.6, 1.1, -2.6)
			E.aura(d, 10, 0.5)
			sonido("rugido", d.pos, 1.2, 0.9)
			sonido("viento", d.pos, 1.3, 0.8)
			local lado = derecha(d.dir)
			local fondo = ARRIBA:Cross(lado)
			local mide = 25 + d.rework
			for i = 1, if d.rework > 0 then 2 else 1 do
				local signo = if i == 1 then 1 else -1
				local sube = if i == 1 then dragon else eco().dragon
				sube(mide * (if i == 1 then 1 else 0.9), 0.98, ARRIBA + lado * signo * 0.25, i == 2, -1 - i, function(f: number)
					local a = f * math.pi * 2.1
					return Vfx.suelo(Vfx.centroDe(d)) + lado * signo * math.sin(a) * r * 0.62 + fondo * (3 + i) + ARRIBA * (mide * (f * 1.75 - 0.42))
				end)
			end
			task.wait(0.12)
			for golpe = 1, 2 do
				local c = Vfx.suelo(Vfx.centroDe(d))
				E.onda(c, r * (0.9 + golpe * 0.12), 0.5)
				E.tajo(d, if golpe == 1 then 1 else -1, r * 0.62, 10, 0.34)
				nubes(c + ARRIBA * 2, ARRIBA, 2 + golpe, 44, 3)
				sonido("filo", d.pos, 0.8 + golpe * 0.25, 0.8)
				sacudir(0.25 + golpe * 0.15, c)
				if golpe == 2 then -- se abre: ruge arriba y suelta jade
					E.golpe(c + ARRIBA * 7 + fondo * 4, r * 1.35, 0.7, -5)
					E.brasas(c + ARRIBA * 6, r * 0.8, 12 + d.rework * 4, 1.2, PALIDO)
					Vfx.chispas(c + ARRIBA * 8, ARRIBA, 12, 60, 80, d.color2, d.color)
					E.huella(c, r * 0.6, 1.8)
					colmillos(c, d.dir, r * 0.85, 2 + d.rework, 9, 2.4)
					sonido("rugido", d.pos, 0.9, 1.2)
				end
				task.wait(0.25)
			end
			task.wait(0.3)
			nubes(Vfx.suelo(Vfx.centroDe(d)) + ARRIBA * 12, ARRIBA, 4, 20, 3.4)
		end,
		-- Dragón celeste: cae la noche, el Dragón de Jade sale del piso a un costado, se enrosca juntando luz y lanza la cabeza al frente en
		-- el instante en que quien ataca da el zarpazo: de su rugido sale el dragón que vuela. (Sin su cuerpo: sólo el zarpazo y lo que vuela.)
		function(d: Vfx.Datos)
			local s = Vfx.suelo(d.pos)
			local lado = if azar:NextNumber() < 0.5 then 1 else -1
			local alto = 38 + d.rework * 1.5
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * 36 + V(-d.dir.Z, 0, d.dir.X) * lado * 5), alto, { detras = 18, ancho = 10 }) -- detrás del blanco, casi al centro
			local sitio, fondo = foro.pie, foro.dir
			alto *= foro.k
			local mira = (-fondo - V(-fondo.Z, 0, fondo.X) * lado * 0.3).Unit -- de frente, apenas girado: el cuello viene a la cámara y las alas quedan detrás
			local sale = 0.24
			local vivo = Espiritu.llama("JefeDragon", {
				vale = d.vale, alto = alto, dura = 2.3, color = JADE, claro = if d.rework == 1 then eco().E.vivo else PALIDO, fase = if d.rework >= 2 then 2 else 1, crece = 0.2,
				gestos = { { 0, "alerta", 0.6 }, { 0.05, "espiritu", 0.25 } }, -- despierta de golpe (sin llegar a su rugido de estatua) y lanza la cabeza: así avienta él a su espíritu
				arde = function(t: number): number
					return if t < sale then 1 else 0.75 - (t - sale) / 0.3
				end,
				donde = function(t: number): CFrame -- brota del piso
					local p = sitio - ARRIBA * alto * 0.4 * (1 - math.min(1, t / sale)) ^ 2
					return CFrame.lookAt(p, p + mira)
				end,
			})
			if vivo then
				salio = os.clock()
			end
			Cine.oscurecer(s, NOCHE, if vivo then 2.8 else 1.9, d.ajena) -- de noche el dragón se ve hasta donde llega
			E.sello(s, 6, 3.5, 0.6, 2.6)
			E.aura(d, 10, 0.42)
			sonido("succion", d.pos, 1.5, 0.6)
			if vivo then
				E.huella(sitio, 10, 2.4)
				nubes(sitio + ARRIBA * 2, ARRIBA, 4, 30, 3.4)
				sonido("derrumbe", sitio, 0.9, 0.9)
			end
			task.wait(0.28)
			local c = Vfx.centroDe(d)
			local boca = c + d.dir * 9 + ARRIBA * 2.5
			if not vivo then -- delante de su cabeza no se dibuja nada grande
				E.tajo(d, 1, 7, 44, 0.24)
				E.golpe(boca, 7 + d.rework, 0.45, -1)
			end
			nubes(c + d.dir * 5 + ARRIBA, d.dir, 3, 30, 2.6)
			Vfx.chispas(boca, d.dir, 14, 80, 40, d.color2, d.color)
			sonido("rugido", d.pos, 0.85, 1.5)
			sonido("filo", d.pos, 0.7, 1)
			sacudir(if vivo then 0.9 else 0.5, d.pos)
			if vivo then -- su soplido abre un pasillo de colmillos por donde vuela el otro
				E.estalla(sitio + fondo * 9 + ARRIBA * 3, 10 + d.rework, d.color, d.color2, 1) -- detrás de él
				E.muralla(sitio + fondo * 4, fondo, 22, 20, 6 + d.rework, 1.5)
				E.onda(Vfx.suelo(sitio - fondo * 12), 14, 0.5)
				E.pasillo(s + d.dir * 6, s + d.dir * 24, 0.4, 7 + d.rework * 2, 1.4)
				Cine.fogonazo(NOCHE, 0.1, d, s)
				sonido("rugido", sitio, 0.6, 1.6)
			end
		end,
	}

	-- Cuarto golpe seguido: las fauces de luz se cierran sobre lo que hay enfrente
	function Dragon.cierre(d: Vfx.Datos)
		local r = math.clamp(d.alcance, 9, 15)
		local c = Vfx.centroDe(d)
		local p = c + d.dir * r * 0.9
		sonido("rugido", d.pos, 1.6, 0.7)
		mordida(p + ARRIBA * 2.5, r * 1.6 + d.rework * 1.5, function()
			local q = Vfx.suelo(p)
			E.onda(q, r * 0.8, 0.45)
			E.huella(q, 4.5, 1.5)
			nubes(p + ARRIBA, d.dir + ARRIBA * 0.5, 3, 24, 2.8)
			Vfx.chispas(p, d.dir + ARRIBA * 0.4, 14, 66, 40, d.color2, d.color)
			sonido("golpazo", p, 1.2, 0.9)
			sonido("acero", p, 0.9, 0.6)
			sacudir(0.35, p)
		end)
	end

	-- El dragón entero, visto por el lomo: ondula hacia donde vuela, entre aliento de jade, y va rasgando el piso. Despierto son dos que se cruzan.
	function Dragon.proyectil(p: BasePart, _tam: number, rework: number, c1: Color3, c2: Color3)
		local k = 1 + rework * 0.06
		local dir = p.CFrame.LookVector
		local lado = V(-dir.Z, 0, dir.X)
		local lleva = 0
		local function vuela(mide: number, espejo: boolean, z: number): () -> ()
			return Vfx.dibujo((if espejo then eco().E else E).nombre("Bola"), p.Position, mide, 6, { veces = 20, z = z, cabe = 0.75, brillo = BRILLO, espejo = espejo, cae = dir, sigue = function()
				local cruza = if rework > 0 then math.sin(lleva * 0.09) * (if espejo then -5.5 else 5.5) else 0
				local cam = workspace.CurrentCamera
				local tam = math.min(mide, if cam then (cam.CFrame.Position - p.Position).Magnitude * 0.75 else mide)
				return p.Position - dir * tam * 0.2 + lado * cruza + ARRIBA * tam * 0.22
			end })
		end
		local solo = os.clock() - salio > 0.8
		local quita = if solo then vuela(33 * k, false, 1.5) else function() end
		local otra = if rework > 0 and solo then vuela(28 * k, true, 0.5) else nil
		Vfx.prende(p, CFrame.new(0, 3, -3), E.nombre("Bocanada"), { cada = 9 + rework * 2, color = BLANCO, area = V(13, 6, 2), tam = { 2.4 * k, 3.6 * k, 4 * k }, vida = { 0.45, 0.8 }, vel = { 1, 5 }, abre = 180, alfa = { 0 }, brillo = BRILLO, suma = 0, z = -1 })
		Vfx.prende(p, CFrame.new(0, 2, 2), "FxCuadritos", { cada = 24, color = c2, color2 = c1, area = V(9, 5, 2), tam = { 0.9, 0.7, 0 }, vida = { 0.3, 0.6 }, vel = { 4, 14 }, abre = 180, brillo = 2, suma = 0.5 })
		local desde = 0
		return {
			mueve = function(cf: CFrame, _giro: number, avance: number)
				lleva += avance
				desde += avance
				if desde > 9 then
					desde = 0
					local q = cf.Position + lado * azar:NextNumber(-4, 4)
					if q.Y - Vfx.suelo(q).Y < 9 then
						E.huella(Vfx.suelo(q), 4 * k, 1.2)
					end
				end
			end,
			acaba = function()
				quita()
				if otra then
					otra()
				end
			end,
		}
	end

	-- Donde revienta, la cabeza del dragón sale entre nubes y ruge; abajo, el remolino de jade
	function Dragon.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
		local s = Vfx.suelo(pos)
		if not grande then
			E.golpe(pos, 6 + radio * 1.6, 0.5, 1)
			nubes(pos, ARRIBA, 3, 24, 2.6)
			Vfx.chispas(pos, ARRIBA, 8, 40, 80, c2, c1)
			sonido("golpe", pos, 1.3, 0.7)
			return
		end
		E.figura("Cabeza", s, radio * 2.9, 1.2, { z = -1, ritmo = 0.8 })
		E.golpe(s + ARRIBA * radio * 0.3, radio * 1.7, 0.6, 3) -- bajo: la cabeza queda encima
		E.onda(s, radio * 1.4, 0.55)
		E.huella(s, radio * 0.9, 2.4)
		nubes(s + ARRIBA * 2, ARRIBA, 6, radio * 4, radio * 0.45)
		E.brasas(s + ARRIBA * 2, radio * 1.3, 14, 1.4, PALIDO)
		Vfx.chispas(s + ARRIBA * 2, ARRIBA, 16, 80, 80, c2, c1)
		Vfx.alumbra(s + ARRIBA * 6, 44, PALIDO, 3, 0.7)
		sonido("explosion", pos, 1.1, 1)
		sonido("rugido", pos, 0.8, 1.2)
		sacudir(0.7, pos)
		task.wait(0.9)
		E.quedan(s, radio * 0.8, 3, 1)
	end

	-- Remate: el dragón cae en picada y se clava en el piso sobre el vencido; detrás, su cabeza sale entre nubes y ruge
	function Dragon.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?)
		local s = Vfx.suelo(p)
		local der = derecha(dir)
		local de = s + ARRIBA * 44 - der * 26
		local baja = (s - de).Unit
		local mide, llega = 34, 0.3
		E.sello(s, 3, 12, 1.6, 1.4)
		sonido("rugido", p, 1, 1.4)
		if not ya then -- si acaba de salir el de verdad, sólo el golpe
			dragon(mide, 0.62, baja, false, 0, function(f)
				return de + baja * ((s - de).Magnitude * f * 0.62 / llega - mide * 0.45)
			end)
		end
		task.wait(llega)
		E.golpe(s + ARRIBA * 3, 16, 0.75, -3) -- por detrás del vencido: no tapa a quien remata
		E.onda(s, 15, 0.55)
		E.huella(s, 9, 2.6)
		for i = -1, 1, 2 do
			E.brote(s + der * i * 8 + dir * 2, 10, 0.8, 0.4)
		end
		nubes(s + ARRIBA * 2, ARRIBA, 6, 40, 3.4)
		Vfx.chispas(s + ARRIBA * 2, ARRIBA, 22, 90, 80, c2, c1)
		sonido("golpazo", s, 0.7, 1.4)
		sonido("derrumbe", s, 1.2, 0.7)
		sacudir(0.9, s)
		task.wait(0.34)
		if not ya then
			E.figura("Cabeza", s + dir * 5, 32, 1.35, { z = -2, ritmo = 0.85 })
		end
		task.wait(0.5)
		sonido("rugido", p, 0.75, 1.5)
		E.onda(s, 13, 0.5)
		E.brasas(s + ARRIBA * 3, 11, 14, 1.3, PALIDO)
		task.wait(0.6)
		E.quedan(s, 8, 4, 1)
	end

	Dragon.estampas = E
	return Dragon
end
