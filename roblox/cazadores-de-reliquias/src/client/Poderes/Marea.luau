--!strict
-- Marea: gotas vivas, el remolino que se traga a todos, la ola que se cabalga y el maremoto, del que salta una ballena de agua.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local VIVA, HONDA = tono(rgb(34, 150, 232), rgb(40, 214, 168)), tono(rgb(10, 62, 134), rgb(72, 42, 168))
	local ESPUMA, TINTE = tono(rgb(214, 246, 255), rgb(222, 255, 242)), tono(rgb(255, 255, 255), rgb(196, 255, 226))
	local NOCHE = tono(rgb(186, 162, 140), rgb(178, 150, 176)) -- cálida: contra una noche azul el agua se pierde
	local CLARA = VIVA:Lerp(ESPUMA, 0.4)
	local GOTAS = { "GotaMarA", "GotaMarB", "GotaMarC" }

	local E = Estampas.de("Marea", { luz = VIVA, vivo = ESPUMA, hondo = HONDA, sube = -10, brillo = 1 }, otro, mezcla)
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E }
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- Agua que brinca y cae.
	local function salpica(p: Vector3, n: number, radio: number, tam: number)
		Vfx.vuelan(GOTAS, p, n, radio, tam, 0.8, { color = VIVA, tinte = TINTE })
		Vfx.motas("FxSalpica", CFrame.new(p), { n = 3, color = VIVA, color2 = ESPUMA, area = V(radio * 0.6, 0.4, radio * 0.6), tam = Vfx.apenas(p, { radio * 0.3, radio * 0.7, radio * 0.55 }, 0.24), vida = { 0.3, 0.5 }, vel = { 3, 9 }, abre = 40, giro = { -20, 20 }, brillo = 1.5, suma = 0.35 })
	end
	-- El agua esculpida, encendida por dentro: sin su velo, de noche se ve negra.
	local function agua(nombre: string, velo: Color3?, claro: number?): { Vfx.Trozo }
		return Vfx.cuerpo(nombre, ESPUMA, TINTE, velo or VIVA, claro or 0.62)
	end
	-- La ballena: seis piezas en cadena. `nariz`: dónde va la punta del hocico; `mira`: hacia dónde nada; `dobla`: cuánto se arquea cada
	-- unión (radianes, hacia abajo); `ladea`: cuánto enseña la panza.
	type Ballena = { poner: (nariz: Vector3, mira: Vector3, k: number, dobla: number, ladea: number) -> (), quitar: () -> () }
	local function ballena(velo: Color3?): Ballena
		local p = {}
		for _, n in { "BallenaCabeza", "BallenaLomo", "BallenaTalle", "BallenaCola", "BallenaAleta" } do
			p[n] = agua(n, velo or CLARA, 0.72)
		end
		local otraAleta = agua("BallenaAleta", velo or CLARA, 0.72)
		return {
			poner = function(nariz: Vector3, mira: Vector3, k: number, dobla: number, ladea: number)
				local kk = Vector3.one * math.max(0.01, k)
				local function en(x: number, y: number, z: number): CFrame
					return CFrame.new(V(x, y, z) * k)
				end
				local cf = CFrame.lookAlong(nariz - mira * 5.6 * k, mira) * A(0, 0, ladea)
				Vfx.colocar(p.BallenaCabeza, cf * A(-dobla * 0.5, 0, 0), kk)
				local lomo = cf * A(dobla * 0.5, 0, 0)
				Vfx.colocar(p.BallenaLomo, lomo, kk)
				local talle = lomo * en(0, 0, 4.25) * A(dobla, 0, 0)
				Vfx.colocar(p.BallenaTalle, talle, kk)
				Vfx.colocar(p.BallenaCola, talle * en(0, 0.125, 3) * A(dobla, 0, 0), kk)
				Vfx.colocar(p.BallenaAleta, lomo * en(1.875, -1, 1) * A(0, 0, -0.5), kk)
				Vfx.colocar(otraAleta, lomo * en(-1.875, -1, 1) * A(0, 0, math.pi + 0.5), kk)
			end,
			quitar = function()
				for _, x in p do
					Vfx.quita(x)
				end
				Vfx.quita(otraAleta)
			end,
		}
	end
	-- El salto: sale del piso a `ancho` studs a un lado de `centro`, cruza en arco (se le ve de perfil) y clava el hocico en `centro` justo
	-- en `cae`; luego se hunde, la cola al último. `lado`: hacia dónde cruza.
	local function salta(centro: Vector3, lado: Vector3, k: number, ancho: number, alto: number, sale: number, cae: number, velo: Color3?)
		local suya = ballena(velo)
		local total = cae + 0.42
		local function va(g: number): Vector3
			return centro + lado * ancho * (g - 1) + ARRIBA * alto * 4 * g * (1 - g)
		end
		durante(total, function(f)
			local t = f * total
			if f >= 1 then
				suya.quitar()
				return
			end
			local g = math.max(-0.15, (t - sale) / (cae - sale))
			if g > 1 then
				g = 1 + (g - 1) * 0.3 -- ya clavada, se hunde despacio: la cola queda un momento al aire
			end
			local p = va(g)
			local crece = if t < sale then 0.01 else k * math.min(1, (t - sale) * 9, (1 - f) * 7)
			suya.poner(p, (va(g + 0.02) - p).Unit, crece, 0.1 + 0.2 * math.sin(math.clamp(g, 0, 1) * math.pi), -0.7)
		end)
	end
	-- La ola dibujada (la figura), parada en `pie`; `espejo`: con el rizo hacia la izquierda.
	local function ola(juego: Estampas.Juego, pie: Vector3, alto: number, t: number, espejo: boolean, op: Vfx.Estampa?)
		local o: Vfx.Estampa = if op then table.clone(op) else {}
		o.pie, o.espejo, o.brillo = true, espejo, juego.brillo
		Vfx.dibujo(juego.nombre("Ola"), pie + ARRIBA * 0.3, alto, t, o)
	end

	local Marea = {}
	Marea.usa = { kits = { "Armas2", "PoderMar", "PoderMarea" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Tromba", "Ola") }
	table.move({ "FxSalpica", "Burbuja", "FxCintaMarea", "FxOndas" }, 1, 4, #Marea.usa.dibujos + 1, Marea.usa.dibujos)
	Marea.ataques = {
		-- Gota viva: la avienta con un latigazo de agua
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3
			E.gesto(d)
			Vfx.halo(p, 7, VIVA, 0.2, 1.1)
			Vfx.aro(p, d.dir, 2.6 + d.rework * 0.6, d.color, 0.24)
			E.bocanadas(p + d.dir, d.dir, 2 + d.rework, 22, 34, 2.2, 0.45)
			sonido("salpica", d.pos, 1.6, 0.6)
		end,
		-- Remolino: el piso se abre en agua que gira, la tromba se levanta en medio y los jala; al final escupe todo hacia arriba
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local ultimo = 0.35 + 3 * 0.28
			local alto = math.min(r * 2.4, 25) + d.rework * 1.5
			E.aura(d, 9, 0.5)
			E.sello(s, 2, r * 1.1, ultimo + 0.6, -5)
			Vfx.piso("FxOndas", s, r * 1.2, r * 0.3, 0.4, d.color, { brillo = 1.6, alto = 0.5, alfa = { 0.7, 0.1, 0.5 } })
			sonido("vortice", s, 1.1, 1.2)
			-- la pared: seis brazos de agua que giran, bajitos: por encima se ve el pie de la tromba
			local brazos = {}
			for i = 1, 3 do
				brazos[i] = agua("RemolinoMar")
				brazos[i + 3] = agua("RemolinoMarB")
			end
			local total = ultimo + 0.45
			durante(total, function(f)
				local t = f * total
				for i, x in brazos do
					if f >= 1 then
						Vfx.quita(x)
						continue
					end
					local fuera = i <= 3
					local nace = math.min(1, t / 0.28) * math.min(1, (1 - f) * 6)
					local k = (if fuera then r / 30 else r / 22) * math.max(0.02, nace)
					Vfx.colocar(x, CFrame.new(s + ARRIBA * 0.1) * A(0, -t * (if fuera then 6 else 9) + i * math.pi * 2 / 3, 0), V(k, (if fuera then 0.95 + 0.5 * f else 0.8) * math.max(0.02, nace), k))
				end
			end)
			-- la tromba: el embudo que gira en medio, del ancho del golpe
			Vfx.dibujo(E.nombre("Tromba"), s + ARRIBA * 0.3, alto, total, { pie = true, veces = 20, z = 1, cabe = 0.9, brillo = E.brillo, crece = { 0.1, 0.75, 0.95, 1, 1, 1.04, 1.1, 0.4 } })
			if d.rework >= 2 then -- despierta: dos trombas del otro color le dan la vuelta
				local nace = os.clock()
				for i = 0, 1 do
					Vfx.dibujo(eco().E.nombre("Tromba"), s, alto * 0.55, total, { pie = true, veces = 20, cabe = 0.5, brillo = eco().E.brillo, crece = { 0.1, 1, 1, 1, 0.3 }, sigue = function()
						local a = (os.clock() - nace) * 4.5 + i * math.pi
						return s + V(math.cos(a), 0, math.sin(a)) * r * 0.95 + ARRIBA * 0.3
					end })
				end
			end
			task.wait(0.35)
			for i = 1, 4 do
				local a = i * 2.2 + d.pos.X
				E.toca(i).onda(s, r * 1.05, 0.45)
				E.toca(i).columna(s + V(math.cos(a), 0, math.sin(a)) * r * 0.9, 7 + i + d.rework, 0.55)
				if d.rework >= 1 then
					E.toca(i + 1).columna(s - V(math.cos(a), 0, math.sin(a)) * r * 0.9, 6 + i, 0.55)
				end
				salpica(s + ARRIBA, 3 + d.rework, r * 0.8, 0.6)
				Vfx.junta(s + ARRIBA * 2, r, 6, ESPUMA, 0.22)
				sonido("salpica", s, 0.9 + i * 0.1, 0.8)
				sacudir(0.2, s)
				if i < 4 then
					task.wait(0.28)
				end
			end
			E.brote(s, alto * 1.3, 0.9, 0.75) -- y escupe todo hacia arriba
			E.golpe(s + ARRIBA * alto * 0.5, r * 1.7, 0.55, 3)
			E.onda(s, r * 1.5, 0.5)
			salpica(s + ARRIBA * 2, 8, r * 1.1, 0.9)
			E.huella(s, r * 0.9, 2)
			sonido("chorro", s, 1, 1.1)
			sacudir(0.5, s)
		end,
		-- Cabalgar la ola: la ola va por delante y por debajo de sus pies, con la estela baja atrás; donde se detiene, sigue sola y revienta
		function(d: Vfx.Datos)
			local fin = d.pos + d.dir * d.largo
			local costado = V(-d.dir.Z, 0, d.dir.X)
			E.onda(Vfx.suelo(d.pos), 9, 0.4)
			local cresta, estela = agua("OlaMarA"), agua("EstelaMar")
			local corre = 0.25 -- lo que dura la embestida
			durante(0.66, function(f)
				if f >= 1 then
					Vfx.quita(cresta)
					Vfx.quita(estela)
					return
				end
				local t = f * 0.66
				local c = Vfx.centroDe(d)
				local pasa = math.max(0, t - corre) * 30 -- ya se detuvo: la ola se le adelanta
				local s = Vfx.suelo(c + d.dir * (5.2 + pasa))
				local k = math.max(0.02, math.min(1, f * 9, (1 - f) * 5))
				-- la cresta, siempre más allá de su cuerpo: nunca entre él y la cámara
				Vfx.colocar(cresta, CFrame.lookAlong(s - ARRIBA * 0.5, d.dir), V(d.radio / 6.4, (0.4 + math.min(0.32, pasa * 0.05)) * k, 0.6 * k))
				-- la estela: una V bajita que se abre detrás de sus pies
				Vfx.colocar(estela, CFrame.lookAlong(Vfx.suelo(c + d.dir * 1.5), d.dir), V(1.1, 0.34 * k, 1.2 * math.max(0.02, math.min(1, f * 5, (corre + 0.12 - t) * 8))))
			end)
			Vfx.raya("FxCintaMarea", d.pos, fin, 6, d.color, 0.5, { entra = 0.16, brillo = 1.6, w0 = 0.3 })
			sonido("oleaje", d.pos, 1.3, 1)
			sonido("soplo", d.pos, 1.2, 0.7)
			for i = 1, 4 do
				local p = Vfx.suelo(d.pos + d.dir * (d.largo * (i - 0.4) / 4))
				E.huella(p, 5.5, 1.6)
				for lado = -1, 1, 2 do
					E.toca(i).columna(p + costado * lado * d.radio * 0.95, azar:NextNumber(5, 7.5) + d.rework, 0.8)
				end
				task.wait(0.05)
			end
			task.wait(0.05)
			-- la ola sigue sola: se riza y revienta más adelante
			local q = Vfx.suelo(fin + d.dir * 9)
			local nace = os.clock()
			ola(E, q, 15 + d.rework * 1.5, 0.62, Vfx.otroLado(d) > 0, { salta = 2, z = 0.5, sigue = function()
				return Vfx.suelo(fin + d.dir * (5 + math.min(1, (os.clock() - nace) / 0.4) * 4)) + ARRIBA * 0.3
			end })
			if d.rework >= 2 then
				ola(eco().E, Vfx.suelo(q + d.dir * 3), 12, 0.62, Vfx.otroLado(d) < 0, { salta = 2, z = -1 })
			end
			task.wait(0.3)
			E.golpe(q + ARRIBA * 4, 17 + d.rework * 2, 0.6, 1)
			E.onda(q, d.radio * 1.7, 0.5)
			E.huella(q, d.radio, 1.8)
			salpica(q + ARRIBA * 2, 7 + d.rework, 10, 0.8)
			sonido("salpica", q, 0.8, 1.3)
			sacudir(0.4, q)
		end,
		-- Maremoto: el mar se levanta a los lados de quien ataca y corre el carril; de él salta la ballena, cruza de perfil y cae de hocico
		function(d: Vfx.Datos)
			local s = Vfx.suelo(d.pos)
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local largo = d.alcance
			local cae = 0.85 -- cuando pega
			-- le cae al primero que se le atraviese; si no hay nadie, a medio carril
			local toca = Vfx.primero(d, d.radio)
			local blanco = Vfx.suelo(s + d.dir * (if toca then math.clamp((toca - s):Dot(d.dir), 6, largo) else largo * 0.62))
			Cine.oscurecer(blanco, NOCHE, 2.4, d.ajena)
			E.aura(d, 11, 0.8)
			E.sello(s, 2, 9, 1.2, 2)
			sonido("oleaje", s, 0.8, 1.4)
			sonido("ballena", s, 1, 1)
			-- la ola: tres tramos hombro con hombro; los de los lados nacen junto a quien ataca, el de en medio ya delante de él
			local tramos = {}
			for i = -1, 1 do
				tramos[i + 2] = agua(if i == 0 then "OlaMarA" else "OlaMarB")
			end
			local corre = 1.25
			local function avance(f: number): number
				return (f ^ 1.3) * (largo + 6) - 4
			end
			durante(corre, function(f)
				local va = avance(f)
				for i, x in tramos do
					if f >= 1 then
						Vfx.quita(x)
						continue
					end
					local k = math.max(0.02, math.min(1, f * 5, (1 - f) * 4))
					if i == 2 then
						k *= math.clamp((va - 5) / 5, 0.02, 1) -- la de en medio no le pasa por encima
					end
					local p = Vfx.suelo(s + d.dir * math.max(va, if i == 2 then 6 else -4) + costado * (i - 2) * d.radio * 0.86)
					Vfx.colocar(x, CFrame.lookAlong(p - ARRIBA * (1 - k) * 4, d.dir), V(d.radio * 0.06, 1.25 * k, 0.95))
				end
			end)
			-- y sus dos puntas dibujadas, con el rizo hacia afuera: corren con ella y revientan al final
			local nace = os.clock()
			for lado = -1, 1, 2 do
				local juego = if lado > 0 and d.rework >= 1 then eco().E else E
				ola(juego, s + costado * lado * 15, 19 + d.rework, corre, lado < 0, { cabe = 0.75, z = -1, ritmo = 0.8, sigue = function()
					local f = math.min(1, (os.clock() - nace) / corre)
					return Vfx.suelo(s + d.dir * (avance(f) + 3) + costado * lado * (d.radio * 1.3 + 4 + 3 * f)) + ARRIBA * 0.3
				end })
			end
			E.pasillo(d.pos + d.dir * 3, blanco, 0.6, 12 + d.rework * 2, 1.7)
			-- la ballena
			local foro = Vfx.foro(d, blanco, 24, { ancho = 10 })
			local k = (3 + d.rework * 0.2) * foro.k
			local lado = V(-foro.dir.Z, 0, foro.dir.X)
			local brinco = 36
			if foro.afuera then -- junto a un jefe entra por afuera, que por adentro le pasaría por detrás, y de más cerca: que quepa
				lado *= if foro.afuera:Dot(lado) > 0 then -1 else 1
				brinco = 26
			end
			local sale = 0.24
			local ancho, alto = brinco * foro.k, 14 * foro.k
			local de = Vfx.suelo(foro.pie - lado * ancho)
			salta(foro.pie, lado, k, ancho, alto, sale, cae)
			if d.rework >= 2 then -- despierta: otra, del otro color, le sale al encuentro
				salta(foro.pie, -lado, k * 0.72, ancho * 0.8, alto * 0.75, sale + 0.08, cae + 0.1, eco().E.luz)
			end
			task.wait(sale)
			-- el mar entero se levanta al fondo, detrás del blanco: la ballena le cruza por delante y él revienta después del golpe
			ola(if d.rework >= 2 then eco().E else E, Vfx.suelo(foro.pie + foro.dir * 10), (26 + d.rework) * foro.k, 1.25, false, { z = -3, ritmo = 0.85 })
			E.golpe(de + ARRIBA * 5, 16, 0.5, 1)
			E.columna(de, 13, 0.7)
			salpica(de + ARRIBA * 3, 6, 9, 0.8)
			sonido("salpica", de, 1, 1.1)
			task.wait(cae - sale)
			Cine.fogonazo(NOCHE, 0.18, d, blanco)
			local a = foro.pie
			Vfx.brota("CoronaMar", CFrame.new(a) * A(0, azar:NextNumber(0, 6), 0), 1.3 * foro.k, { entra = 0.12, queda = 0.55, calor = 0, sale = "hunde", color = ESPUMA, tinte = TINTE, desde = V(0.3, 0.1, 0.3) })
			Vfx.brota("CoronaMarB", CFrame.new(a) * A(0, azar:NextNumber(0, 6), 0), 1.5 * foro.k, { entra = 0.16, queda = 0.4, calor = 0, sale = "hunde", color = ESPUMA, tinte = TINTE, desde = V(0.4, 0.1, 0.4) })
			E.estalla(blanco, d.radio * 1.05, d.color, ESPUMA, 1.1)
			E.muralla(blanco, d.dir, d.radio * 1.2, 20 + d.rework * 2, 6, 1, 0.18)
			salpica(blanco + ARRIBA * 3, 12, d.radio * 1.4, 1.1)
			sonido("golpazo", blanco, 0.7, 1.5)
			sonido("salpica", blanco, 0.6, 1.6)
			sacudir(1.1, blanco)
			if d.rework >= 2 then
				eco().E.onda(blanco, d.radio * 1.9, 0.7)
				eco().E.golpe(blanco + ARRIBA * 9, d.radio * 2, 0.9, 4)
			end
		end,
	}

	-- Corte de ola: un tajo de agua que revienta en la punta
	function Marea.cerca(d: Vfx.Datos)
		task.wait(0.06)
		local r, c = d.alcance * 0.95, Vfx.centroDe(d)
		E.tajo(d, Vfx.otroLado(d), r, if d.combo == 3 then 66 else 18, 0.4)
		local p = c + d.dir * r * 0.9
		E.golpe(p, 11 + d.rework * 1.2, 0.4, 0)
		salpica(p, 3 + d.rework, 5, 0.5)
		if d.combo == 3 then
			E.columna(Vfx.suelo(p), 8 + d.rework, 0.6)
		end
		E.huella(Vfx.suelo(p), 4, 1.1)
		sonido("tajo", d.pos, 1, 0.7)
		sonido("salpica", d.pos, 1.3, 0.8)
	end

	-- Cuarto golpe seguido: tres chorros revientan enfrente
	function Marea.cierre(d: Vfx.Datos)
		local c, lado = Vfx.centroDe(d), V(-d.dir.Z, 0, d.dir.X)
		local p = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.7, 12))
		E.golpe(p + ARRIBA * 4.5, 18 + d.rework * 1.5, 0.65, 1)
		E.huella(p, 6.5, 1.6)
		E.onda(p, 12, 0.5)
		salpica(p + ARRIBA, 6, 8, 0.7)
		sonido("salpica", p, 0.9, 1.1)
		sacudir(0.4, p)
		for i = -1, 1 do
			E.toca(i + 1).columna(p + lado * i * 5.5 + d.dir * (3 - math.abs(i) * 2), (if i == 0 then 15 else 11) + d.rework * 1.5, 0.8)
			task.wait(0.05)
		end
	end

	function Marea.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3)
		local s = Vfx.suelo(pos)
		if grande then
			E.estalla(s, radio * 1.2, c1, ESPUMA)
			salpica(s + ARRIBA * 2, 8, radio * 1.4, 0.9)
			sonido("salpica", s, 0.7, 1.4)
			sacudir(0.5, pos)
			return
		end
		local m = E.fuerte()
		Vfx.halo(pos, (10 + radio) * m, VIVA, 0.26, 1.1)
		E.golpe(pos, (17 + radio) * m, 0.45, 1)
		E.bocanadas(pos, ARRIBA, 3, 20, 90, 2.4, 0.5)
		salpica(pos, 3, 5 * m, 0.55)
		if pos.Y - s.Y < 7 then
			E.onda(s, (6 + radio) * m, 0.4)
			E.huella(s, (3 + radio * 0.6) * m, 1.1)
		end
		if m > 1 then
			E.columna(s, 9 + radio * 0.6, 0.7)
		end
		sonido("salpica", pos, 1.3, 0.8)
	end

	function Marea.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, _c2: Color3, combo: number?)
		local k = 0.62 + tam * 0.115 + rework * 0.07
		local g, lleva, suelta = Estampas.guia(p, combo or 1)
		E.sale(combo)
		local quita = E.vuela(g, 12 * k, 24 + tam * 2, true)
		local gotas = {}
		for i = 1, 2 + rework do
			gotas[i] = Vfx.cuerpo(GOTAS[i % 3 + 1], ESPUMA, TINTE)
		end
		Vfx.cola(g, "FxCintaMarea", 4 * k, c1, HONDA, 0.32)
		return {
			mueve = function(aqui: CFrame, giro: number, avance: number)
				local cf = lleva(aqui, avance)
				for i, x in gotas do
					local a = giro * 0.8 + i / #gotas * math.pi * 2
					Vfx.llevar(x, cf * CFrame.new(math.cos(a) * 1.9 * k, math.sin(a) * 1.9 * k, 0.6 + i * 0.3) * A(0, a, 0), Vector3.one * 0.6 * k)
				end
			end,
			acaba = function()
				quita()
				suelta()
				for _, x in gotas do
					Vfx.quita(x)
				end
			end,
		}
	end

	-- Remate: una ola se levanta detrás del vencido y la ballena chica salta de perfil y le cae encima
	function Marea.remate(p: Vector3, c1: Color3, _: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cuando = if ya then 0.4 else 0.72
		E.sello(s, 2, 13, 2.2, -1.6)
		Vfx.brota("AnilloMar", CFrame.new(s), 1.2, { entra = 0.2, queda = cuando, calor = 0, sale = "hunde", color = ESPUMA, tinte = TINTE })
		sonido("vortice", p, 1.4, 0.7)
		if not ya then
			local lado = V(-dir.Z, 0, dir.X)
			local lugar, mide = Vfx.encuadra(Vfx.suelo(s + dir * 3), 24)
			ola(E, Vfx.suelo(lugar + dir * 5), mide * 0.8, cuando + 0.45, false, { z = -2, ritmo = 0.8 })
			salta(lugar, lado, mide / 13.5 * 0.9, mide * 0.85, mide * 0.5, 0.08, cuando)
			sonido("ballena", p, 1.15, 0.9)
		end
		task.wait(cuando)
		Cine.fogonazo(ESPUMA, 0.12, de, p)
		E.estalla(s, 11, c1, ESPUMA, 0.9)
		Vfx.brota("CoronaMar", CFrame.new(s) * A(0, azar:NextNumber(0, 6), 0), 1.2, { entra = 0.12, queda = 0.6, calor = 0, sale = "hunde", color = ESPUMA, tinte = TINTE, desde = V(0.3, 0.1, 0.3) })
		salpica(s + ARRIBA * 3, 10, 16, 1)
		E.onda(s, 18, 0.6)
		E.quedan(s, 11, 4, 1.2)
		sonido("golpazo", s, 0.8, 1.2)
		sonido("salpica", s, 0.7, 1.4)
		sacudir(0.8, s)
	end

	Marea.estampas = E
	return Marea
end
