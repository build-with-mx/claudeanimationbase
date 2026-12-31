--!strict
-- Tridente del Abismo: el mar abierto con puntería. Todo va en tres hilos paralelos de espuma blanca: tres chorros, el tridente que sale
-- volando y regresa, el remolque con sus delfines y la estampida de tres caballos de mar.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))
local Modelos = require(Cliente:WaitForChild("Modelos"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO = Color3.new(1, 1, 1)

type Lado = { E: Estampas.Juego, espuma: Color3, orilla: Color3, hondo: Color3, chispa: Color3 }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- Un número que va pasando por esos nudos { momento, valor }, suave entre uno y otro.
local function pasa(t: number, nudos: { { number } }): number
	if t <= nudos[1][1] then
		return nudos[1][2]
	end
	for i = 2, #nudos do
		local a, b = nudos[i - 1], nudos[i]
		if t <= b[1] then
			local x = (t - a[1]) / math.max(0.001, b[1] - a[1])
			return a[2] + (b[2] - a[2]) * x * x * (3 - 2 * x)
		end
	end
	return nudos[#nudos][2]
end
local function suave(f: number): number
	local x = math.clamp(f, 0, 1)
	return x * x * (3 - 2 * x)
end
-- La zancada del galope, según su fase (0 = cae con las patas de enfrente): cuánto va en el aire, y el hombro y la rodilla de una pata.
local HOMBRO = { { 0, 6 }, { 0.2, -34 }, { 0.46, 34 }, { 0.72, 64 }, { 0.92, 22 }, { 1, 6 } }
local RODILLA = { { 0, -4 }, { 0.2, -28 }, { 0.46, -98 }, { 0.72, -52 }, { 0.92, -8 }, { 1, -4 } }
local function aire(u: number): number
	return math.sin(math.pi * math.clamp((u - 0.14) / 0.78, 0, 1))
end

-- `otro`: con su segundo color, el del Rework II. `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	-- nácar; despierto, mar de atardecer: durazno arriba y violeta abajo (roja, el agua parecería sangre)
	local ESPUMA, ORILLA = tono(rgb(255, 255, 255), rgb(255, 236, 222)), tono(rgb(188, 208, 244), rgb(255, 178, 168))
	local HONDO = tono(rgb(43, 54, 116), rgb(62, 38, 112))
	local CHISPA = tono(rgb(255, 120, 104), rgb(120, 240, 255)) -- coral (despierto, agua marina): sólo en el centro del golpe, nunca en el piso
	local NOCHE = tono(rgb(158, 164, 206), rgb(158, 176, 200)) -- noche de luna: lo blanco se ve de plata y la crin sigue azul
	local TINTE, VELO = tono(rgb(150, 174, 250), rgb(158, 140, 240)), tono(rgb(70, 104, 236), rgb(116, 84, 226)) -- con qué se tiñe lo que se queda en el piso, para que no se pierda entre tanta espuma
	local GOTAS = { "GotaMarA", "GotaMarB", "GotaMarC" }
	local ARRECIFE = { "CoralAlto", "CoralBajo", "CoralAlto", "CoralBajo", "CoralBajo" }

	local E = Estampas.de("Tridente", { luz = ORILLA, vivo = ESPUMA, hondo = HONDO, sube = -8, brillo = 1 }, otro, mezcla)
	local yo: Lado = { E = E, espuma = ESPUMA, orilla = ORILLA, hondo = HONDO, chispa = CHISPA }
	if not mezcla then
		lados[otro] = yo
	end
	local function eco(): Lado
		return lados[not otro]
	end

	-- El agua esculpida, vuelta espuma: su velo blanco casi la tapa (debajo es turquesa, que es de la Marea).
	local function agua(nombre: string, l: Lado?, claro: number?): { Vfx.Trozo }
		local x = l or yo
		return Vfx.cuerpo(nombre, x.orilla, BLANCO, x.espuma, claro or 0.34)
	end
	-- Lo esculpido en nácar (el caballo, el tridente gigante): un velo casi invisible, que se le vean la crin azul, las vetas y la perla.
	local function nacar(nombre: string, l: Lado?): { Vfx.Trozo }
		local x = l or yo
		return Vfx.cuerpo(nombre, x.orilla, BLANCO, x.espuma, 0.94)
	end
	-- Una cresta de espuma que corre sola por el piso de `a` a `b`.
	local function cresta(a: Vector3, b: Vector3, tam: number, t: number, juego: Estampas.Juego?)
		local x, nace = juego or E, os.clock()
		Vfx.dibujo(x.nombre("Galope"), Vfx.suelo(a), tam, t, { pie = true, brillo = x.brillo, cabe = 0.5, sigue = function()
			local f = math.clamp((os.clock() - nace) / t, 0, 1)
			return Vfx.suelo(a:Lerp(b, 1 - (1 - f) ^ 1.6)) + ARRIBA * 0.2
		end })
	end
	-- Agua que brinca y cae.
	local function salpica(p: Vector3, n: number, radio: number, tam: number)
		Vfx.vuelan(GOTAS, p, n, radio, tam, 0.8, { color = ORILLA, tinte = BLANCO })
	end
	-- Tres chorros paralelos que salen de `de` hacia `dir` y revientan a la vez. `abre`: grados entre uno y otro (0 = paralelos);
	-- `sube`: cuánto se levantan. Devuelve dónde revienta el de en medio.
	local function chorros(de: Vector3, dir: Vector3, largo: number, abre: number, sube: number, grueso: number, d: Vfx.Datos, l: Lado?): Vector3
		local x = l or yo
		local costado = V(-dir.Z, 0, dir.X)
		local medio = de
		for i = -1, 1 do
			local a = math.rad(abre * i)
			local rumbo = (dir * math.cos(a) + costado * math.sin(a) + ARRIBA * sube).Unit
			local sale = de + costado * i * 1.25
			local fin = sale + rumbo * largo * (if i == 0 then 1 else 0.9)
			Vfx.raya("FxCintaFilo", sale, fin, grueso * (if i == 0 then 1.15 else 1), x.espuma, 0.2, { entra = 0.07, color2 = x.orilla, brillo = 2.4, w0 = 0.45 })
			Dibujo.espera(0.07, function()
				x.E.bocanadas(fin, rumbo, 2, 14, 60, grueso * 1.5, 0.34)
			end)
			if i == 0 then
				medio = fin
			end
		end
		Dibujo.espera(0.07, function()
			x.E.golpe(medio, grueso * 4.6, 0.36, 0)
			Vfx.chispas(medio, dir, 3, 26, 50, x.chispa, d.color2)
		end)
		return medio
	end
	-- El caballo de mar: cuerpo, dos patas y dos cascos, armado bisagra por bisagra. `pie`: el piso bajo su pecho; `mira`: hacia dónde
	-- galopa; `u`: la fase de su zancada (0 = cae con las patas de enfrente); `hunde` 0..1: se deshace en el piso.
	type Caballo = { poner: (pie: Vector3, mira: Vector3, k: number, u: number, hunde: number) -> (), quitar: () -> () }
	local function caballo(l: Lado): Caballo
		local cuerpo = nacar("CaballoMar", l)
		local patas, cascos = { nacar("CaballoPata", l), nacar("CaballoPata", l) }, { nacar("CaballoCasco", l), nacar("CaballoCasco", l) }
		return {
			poner = function(pie: Vector3, mira: Vector3, k: number, u: number, hunde: number)
				local kk = Vector3.one * math.max(0.01, k)
				local vuela = aire(u)
				local panza = (5.5 + 3.4 * vuela - 7 * hunde) * k
				local cf = CFrame.lookAlong(pie + ARRIBA * panza, mira) * A(math.rad(-9 + 27 * vuela), 0, 0)
				Vfx.colocar(cuerpo, cf, kk)
				for i, lado in { -1, 1 } do
					local uu = (u - (if i == 1 then 0 else 0.07)) % 1 -- una pata va tantito detrás de la otra
					local hombro = cf * CFrame.new(1.5 * lado * k, 1.0 * k, -0.75 * k) * A(math.rad(pasa(uu, HOMBRO)), 0, 0)
					Vfx.colocar(patas[i], hombro, kk)
					Vfx.colocar(cascos[i], hombro * CFrame.new(0, -3 * k, 0) * A(math.rad(pasa(uu, RODILLA)), 0, 0), kk)
				end
			end,
			quitar = function()
				Vfx.quita(cuerpo)
				for i = 1, 2 do
					Vfx.quita(patas[i])
					Vfx.quita(cascos[i])
				end
			end,
		}
	end
	-- El arrecife que brota donde pisaron: corales de nácar alrededor de `s` y perlas que brillan; se hunde solo.
	local function arrecife(s: Vector3, radio: number, n: number, k: number, queda: number, hueco: number)
		if not Vfx.hay("CoralAlto") then
			E.quedan(s, radio, 4, queda)
			return
		end
		local ramas: { { trozos: { Vfx.Trozo }, cf: CFrame, k: number, tarda: number } } = {}
		for i = 1, n do
			local a = i / n * math.pi * 2 + azar:NextNumber(-0.3, 0.3)
			local lejos = hueco + (radio - hueco) * (if i % 2 == 0 then 1 else 0.55)
			local q = Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * lejos)
			if Vfx.estorba(q) then
				continue
			end
			-- teñido del color del mar: el coral vivo, en el piso, se vería rojo
			table.insert(ramas, { trozos = Vfx.cuerpo(ARRECIFE[i % #ARRECIFE + 1], HONDO, TINTE, VELO, 0.72), cf = CFrame.new(q) * A(0, azar:NextNumber(0, 6), 0), k = k * azar:NextNumber(0.8, 1.2), tarda = i / n * 0.12 })
			if i % 2 == 0 and Vfx.hay("Perla") then
				local p = Vfx.suelo(s + V(math.cos(a + 0.5), 0, math.sin(a + 0.5)) * lejos * 0.8) + ARRIBA * 0.7 * k
				Vfx.brota("Perla", CFrame.new(p), k * 0.9, { entra = 0.26, queda = queda - 0.1, calor = 0.4, ardor = ESPUMA, sale = "hunde", color = ORILLA })
				Vfx.halo(p, 4 * k, ORILLA, 0.5, 1.2)
			end
		end
		local total = 0.3 + queda + 0.3
		durante(total, function(f)
			local t = f * total
			for _, x in ramas do
				if f >= 1 then
					Vfx.quita(x.trozos)
				else
					local sube = math.clamp((t - x.tarda) / 0.18, 0, 1)
					local crece = (1 - (1 - sube) ^ 3) * (1 + 0.18 * math.sin(sube * math.pi)) * (1 - suave((t - total + 0.3) / 0.3))
					Vfx.colocar(x.trozos, x.cf, V(x.k * (0.6 + 0.4 * sube), x.k * math.max(0.02, crece), x.k * (0.6 + 0.4 * sube)))
				end
			end
		end)
	end

	local Tridente = {}
	Tridente.usa = { kits = { "Armas5", "PoderTridente", "PoderMar" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Sello", "Huella", "Bocanada", "Estela", "Punta", "Delfin", "Galope") }
	Tridente.ataques = {
		-- Tres puntas: de cada punta sale un chorro blanco que sigue de largo, y los tres revientan a la vez
		function(d: Vfx.Datos)
			local r = d.alcance
			local lado = Vfx.otroLado(d)
			task.wait(0.07)
			local c = Vfx.centroDe(d)
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local boca = c + d.dir * 3.4 + ARRIBA * 0.3 -- donde quedan las puntas
			local grueso = 1.2 + d.rework * 0.1
			if d.combo == 2 then -- de regreso, del otro lado: en abanico cerrado
				boca += costado * lado * 0.8
				Vfx.dibujo(E.nombre("Tajo"), c + d.dir * 4.6 + ARRIBA * 0.4, 8.5 + d.rework * 0.5, 0.26, { espejo = lado < 0, brillo = E.brillo, giro = 8 * lado })
				chorros(boca, d.dir, r - 3.4, 7, 0, grueso, d)
			elseif d.combo == 3 then -- por abajo: los chorros suben y una cresta corre por el piso
				boca -= ARRIBA * 1.7
				chorros(boca, d.dir, r - 3.4, 0, 0.2, grueso, d)
				cresta(c + d.dir * 3, c + d.dir * r, 6.5 + d.rework * 0.5, 0.36)
				E.brote(Vfx.suelo(c + d.dir * (r - 1)), 9 + d.rework, 0.5, 0.4)
			else -- estocada recta
				chorros(boca, d.dir, r - 3.4, 0, 0, grueso, d)
			end
			-- los tres chorros dibujados junto a las puntas: también se ven con la espalda en un muro
			Vfx.dibujo(E.nombre("Punta"), boca + d.dir * 3 + ARRIBA * (if d.combo == 3 then 1 else 0), 7 + d.rework * 0.4, 0.26, { cae = d.dir, brillo = E.brillo })
			E.huella(Vfx.suelo(c + d.dir * (r - 1.5)), 3.2, 1)
			sonido("filo", d.pos, 1.3, 0.6)
			sonido("chorro", d.pos, 1.5, 0.5)
		end,
		-- Ida y vuelta: el tridente sale volando de la mano, abre el mar en dos orillas, da la vuelta sobre un remolino y regresa
		function(d: Vfx.Datos)
			local c0 = Vfx.centroDe(d)
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local SALE, LLEGA, GIRA, VUELVE = 0.2, 0.4, 0.48, 0.6
			local k = 1.8 + math.min(2, d.rework) * 0.1
			local function mano(): Vector3
				return Vfx.centroDe(d) + d.dir * 1.8 + costado * 0.9 + ARRIBA * 0.9
			end
			local sale = mano()
			local fin = c0 + d.dir * (d.largo - 4) + ARRIBA * 2.2
			local pisoFin = Vfx.suelo(fin)
			Vfx.aro(sale, d.dir, 1.8, ESPUMA, 0.2, 2)
			task.wait(SALE)
			sale = mano()
			local suelto = Modelos.suelta(d.quien, VUELVE - SALE + 0.06)
			local grande: { Vfx.Trozo }? = if not suelto and Vfx.hay("TridenteGrande") then nacar("TridenteGrande") else nil
			local total = VUELVE - SALE
			durante(total, function(f)
				local t = SALE + f * total
				if f >= 1 then
					if suelto then
						suelto.acaba()
					end
					if grande then
						Vfx.quita(grande)
					end
					return
				end
				local ida = 1 - (1 - math.clamp((t - SALE) / (LLEGA - SALE), 0, 1)) ^ 1.5
				local vuelta = math.clamp((t - GIRA) / (VUELVE - GIRA), 0, 1) ^ 1.3
				local p = if t < GIRA then sale:Lerp(fin, ida) else fin:Lerp(mano(), vuelta)
				-- va girando como búmeran: así de lejos se le ve todo el largo (derecho, sería un puntito); sale y vuelve a la mano de punta
				local gira = suave((t - SALE) / (GIRA - SALE)) * math.pi * 4 + suave((t - GIRA) / (VUELVE - GIRA)) * math.pi * 2
				local cf = CFrame.lookAlong(p, d.dir) * A(0, gira, 0) * A(0, 0, math.pi / 2) -- acostado: se le ve el abanico entero
				if suelto then
					suelto.lleva(cf, k) -- girando mide lo que el carril: lo que toca es lo que pega
				elseif grande then
					Vfx.colocar(grande, cf * CFrame.new(0, 0, -5.2 * k * 0.5), Vector3.one * k * 0.5)
				end
			end)
			-- las dos orillas de espuma, a los lados del carril
			Vfx.aro(sale, d.dir, 2.6, ESPUMA, 0.2, 2)
			for lado = -1, 1, 2 do
				local a = Vfx.suelo(c0 + d.dir * 4 + costado * lado * 2.6) + ARRIBA * 0.5
				Vfx.raya("FxCintaMarea", a, pisoFin + costado * lado * 2.6 + ARRIBA * 0.5, 4, ESPUMA, 0.34, { entra = LLEGA - SALE, color2 = ORILLA, brillo = 2.2, w0 = 0.5 })
			end
			sonido("filo", d.pos, 1.1, 0.8)
			sonido("chorro", d.pos, 1.1, 0.8)
			local pasos = 4
			for i = 1, pasos do
				local q = Vfx.suelo(c0 + d.dir * (5 + (d.largo - 12) * (i - 0.5) / pasos))
				for lado = -1, 1, 2 do
					E.toca(i).brote(q + costado * lado * 3.8, 4.4 + i * 0.7, 0.5, 0.3)
				end
				E.huella(q, 3, 1.2)
				task.wait((LLEGA - SALE) / pasos)
			end
			-- allá da la vuelta: un remolino chico y un anillo de agua
			if Vfx.hay("AnilloMar") then
				Vfx.brota("AnilloMar", CFrame.new(pisoFin), 0.8, { entra = 0.1, queda = 0.22, calor = 0, sale = "hunde", color = ORILLA, tinte = BLANCO })
			end
			Vfx.aro(fin, ARRIBA, 4.5, ESPUMA, 0.26, 2)
			E.onda(pisoFin, 7.5 + d.rework, 0.42)
			E.bocanadas(fin, ARRIBA, 4, 18, 120, 2.2, 0.4)
			salpica(fin, 4, 5, 0.6)
			if d.rework >= 1 then
				eco().E.anillo(pisoFin, 10, 0.45)
			end
			sonido("vortice", fin, 1.6, 0.7)
			sonido("salpica", fin, 1.2, 0.8)
			task.wait(GIRA - LLEGA)
			-- de regreso: una sola raya blanca que viene hacia ti
			Vfx.raya("FxCintaFilo", fin, mano(), 3.6, ESPUMA, 0.16, { entra = VUELVE - GIRA, color2 = ORILLA, brillo = 2.4, w0 = 0.3 })
			cresta(pisoFin, c0 + d.dir * 6, 8 + d.rework * 0.5, VUELVE - GIRA + 0.1) -- el mar se cierra detrás de él
			task.wait(VUELVE - GIRA)
			-- lo cacha
			local m = mano()
			Vfx.aro(m, d.dir, 2.2, ESPUMA, 0.18, 2)
			E.bocanadas(m + d.dir, -d.dir + ARRIBA * 0.5, 3, 16, 70, 1.8, 0.35)
			Vfx.chispas(m, -d.dir + ARRIBA, 3, 24, 60, CHISPA, d.color2)
			E.onda(Vfx.suelo(m), 5, 0.35)
			sonido("acero", m, 1.3, 0.6)
			sonido("salpica", m, 1.5, 0.6)
			if d.rework >= 2 then
				eco().E.brote(Vfx.suelo(m + d.dir * 5), 8, 0.5, 0.3)
			end
		end,
		-- Remolque: el tridente te jala como a un esquiador; proa de agua en V, estela blanca y dos delfines de espuma
		function(d: Vfx.Datos)
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local fin = d.pos + d.dir * d.largo
			local corre, total = 0.25, 0.7
			E.onda(Vfx.suelo(d.pos), 8, 0.4)
			local proa = if Vfx.hay("EstelaMar") then agua("EstelaMar") else nil
			durante(total, function(f)
				local t = f * total
				if f >= 1 then
					if proa then
						Vfx.quita(proa)
					end
					return
				end
				local c = Vfx.centroDe(d)
				if proa then -- la V nace delante de las puntas y le pasa por los dos lados, bajita
					local k = math.max(0.02, math.min(1, f * 12, (corre + 0.1 - t) * 9))
					Vfx.colocar(proa, CFrame.lookAlong(Vfx.suelo(c + d.dir * 6.5), d.dir), V(0.62, 0.3 * k, 1.35 * k))
				end
			end)
			-- la estela: dos rayas blancas largas, una a cada lado
			for lado = -1, 1, 2 do
				local a = Vfx.suelo(d.pos + costado * lado * 2.4) + ARRIBA * 0.4
				Vfx.raya("FxCintaMarea", a, Vfx.suelo(fin + costado * lado * 2.4) + ARRIBA * 0.4, 4, ESPUMA, 0.5, { entra = corre, color2 = ORILLA, brillo = 2.2, w0 = 0.5 })
			end
			-- los delfines: uno a cada lado, más adelante que tú; brincan hacia adentro y van contigo
			for lado = -1, 1, 2 do
				local juego = if lado > 0 and d.rework >= 1 then eco().E else E
				Vfx.dibujo(juego.nombre("Delfin"), Vfx.suelo(d.pos + d.dir * 8 + costado * lado * 7.5), 14 + d.rework * 0.5, 0.56, { pie = true, espejo = lado > 0, brillo = juego.brillo, cabe = 0.5, sigue = function()
					return Vfx.suelo(Vfx.centroDe(d) + d.dir * 8 + costado * lado * 7.5) + ARRIBA * 0.2
				end })
			end
			sonido("oleaje", d.pos, 1.4, 0.9)
			sonido("soplo", d.pos, 1.2, 0.7)
			sonido("zambullida", d.pos, 1.2, 0.6)
			for i = 1, 4 do
				local p = Vfx.suelo(d.pos + d.dir * (d.largo * (i - 0.4) / 4))
				E.huella(p, 4.5, 1.4)
				for lado = -1, 1, 2 do
					E.bocanadas(p + costado * lado * 3 + ARRIBA, ARRIBA + costado * lado * 0.6, 2, 16, 50, 2, 0.4)
				end
				task.wait(corre / 4)
			end
			-- al frenar, la ola sigue sola y revienta más adelante
			cresta(fin + d.dir * 4, fin + d.dir * 13, 13 + d.rework, 0.34)
			task.wait(0.32)
			local q = Vfx.suelo(fin + d.dir * 13)
			E.golpe(q + ARRIBA * 3.5, 14 + d.rework * 1.5, 0.5, 0)
			E.onda(q, d.radio * 1.5, 0.5)
			E.huella(q, d.radio * 0.8, 1.6)
			for i = -1, 1 do
				E.toca(i + 1).columna(q + costado * i * 4, (if i == 0 then 11 else 8) + d.rework, 0.7)
			end
			salpica(q + ARRIBA * 2, 5 + d.rework, 8, 0.7)
			sonido("salpica", q, 0.9, 1.2)
			sacudir(0.35, q)
		end,
		-- Estampida del mar: el agua se levanta detrás del blanco y de ella salen tres caballos blancos que galopan hacia ti y le caen encima
		function(d: Vfx.Datos)
			local s = Vfx.suelo(d.pos)
			local blanco = Vfx.suelo(d.punto)
			local LLAMA, PEGA, ZANCADA = 0.3, 0.95, 0.285
			local SALEN = PEGA - 2 * ZANCADA -- dos zancadas completas antes de caer
			local total = PEGA + 0.6
			Cine.oscurecer(blanco, NOCHE, 2.5, d.ajena)
			E.aura(d, 6, 0.5)
			E.sello(s, 2, 8, 1.3, 2)
			local foro = Vfx.foro(d, blanco, 30, { detras = 16, fondo = 13, ancho = 14 })
			local pie, fondo = foro.pie, foro.dir
			local lado = V(-fondo.Z, 0, fondo.X)
			local k = (2.15 + math.min(2, d.rework) * 0.05) * foro.k
			-- Galopan en diagonal, de un lado al otro del blanco: así se les ven la crin, el pecho y las patas (de frente son tres columnas),
			-- y al seguirse de largo no le caen encima a quien ataca.
			local pegado = not foro.ajeno and foro.k < 0.98 -- el blanco está junto a quien ataca: que no se le vengan encima a su cámara
			local rumbo = (lado * (if azar:NextInteger(0, 1) == 0 then 1 else -1) * 0.84 - fondo * (if pegado then 0.24 else 0.54)).Unit
			local lejos, sigue = 30 * foro.k, (if pegado then 8 else 13) * foro.k -- desde dónde vienen y cuánto corren todavía después de caer
			-- el lugar del caballo `i` cuando al de en medio le faltan `falta` studs para caer en el blanco: los otros, más al fondo, uno atrás y otro adelante
			local PUESTOS = { { -23, 5 }, { 0, 0 }, { 17, 15 } }
			local function lugar(i: number, falta: number): Vector3
				return Vfx.suelo(pie + rumbo * (PUESTOS[i][1] * foro.k - falta) + fondo * PUESTOS[i][2] * foro.k)
			end
			-- la ola de donde salen: tres tramos hombro con hombro, de cara a ti
			local muro: { { Vfx.Trozo } } = {}
			if Vfx.hay("OlaMarA") then
				for i = 1, 3 do
					muro[i] = agua(if i == 2 then "OlaMarA" else "OlaMarB", nil, 0.42)
				end
			end
			Vfx.alumbra(pie + ARRIBA * 12 - fondo * 10, 60, ESPUMA, 3.4, total)
			local tres: { Caballo } = {}
			local hay = Vfx.hay("CaballoMar")
			if hay then
				tres = { caballo(yo), caballo(if d.rework >= 1 then eco() else yo), caballo(yo) }
			end
			durante(total, function(f)
				local t = f * total
				if f >= 1 then
					for _, x in muro do
						Vfx.quita(x)
					end
					for _, x in tres do
						x.quitar()
					end
					return
				end
				local sube = suave((t - LLAMA) / 0.14) * (1 - suave((t - SALEN - 0.12) / 0.4))
				for i, x in muro do
					local p = lugar(i, lejos + 3)
					Vfx.colocar(x, CFrame.lookAlong(p - ARRIBA * (1 - sube) * 8, fondo), V(foro.k, 0.8 * math.max(0.02, sube) * foro.k, foro.k))
				end
				local antes = math.clamp((t - SALEN) / (PEGA - SALEN), 0, 1)
				local despues = math.clamp((t - PEGA) / 0.5, 0, 1)
				local u = if t < PEGA then ((t - SALEN) / ZANCADA) % 1 else ((t - PEGA) / (ZANCADA * 1.2)) % 1
				local falta = lejos * (1 - antes) - sigue * (1 - (1 - despues) ^ 2) -- (después de caer, ya se pasó)
				local nace = math.clamp((t - SALEN + 0.04) / 0.14, 0, 1)
				local hunde = despues ^ 1.6
				for i, x in tres do
					local medio = i == 2
					local kk = k * (if medio then 1 else 0.88) * (if t < SALEN - 0.04 then 0.01 else 0.35 + 0.65 * nace) * (1 - 0.45 * hunde)
					-- los de los lados van a otro paso: tres iguales a la vez parecerían copias
					x.poner(lugar(i, falta), rumbo, kk, if medio or t > PEGA - 0.06 then u else (u + 0.22 * i) % 1, hunde)
				end
			end)
			-- la llama: pega el piso con la caracola y el mar contesta
			task.wait(LLAMA)
			E.onda(s, 7, 0.4)
			sonido("hondo", s, 1.1, 0.9)
			sonido("oleaje", blanco, 0.9, 1.3)
			task.wait(SALEN - LLAMA)
			sonido("galope", pie, 1, 1.4)
			-- cada vez que caen: espuma en los cascos
			local function pisan(lejosAhora: number, tam: number)
				for i = -1, 1 do
					local juego = if i == 0 and d.rework >= 1 then eco().E else E
					local p = lugar(i + 2, lejosAhora) - fondo * foro.k
					Vfx.dibujo(juego.nombre("Galope"), p + ARRIBA * 0.3, tam * (if i == 0 then 1 else 0.8), 0.45, { pie = true, brillo = juego.brillo, cabe = 0.5 })
				end
			end
			pisan(lejos, 14 * foro.k)
			task.wait(ZANCADA)
			pisan(lejos * 0.5, 17 * foro.k)
			sacudir(0.25, blanco)
			task.wait(ZANCADA)
			-- caen sobre el blanco: corona de agua y la ola que corre hasta el radio exacto
			Cine.fogonazo(ESPUMA, 0.14, d, blanco)
			pisan(0, 22 * foro.k)
			if Vfx.hay("CoronaMar") then
				Vfx.brota("CoronaMar", CFrame.new(blanco) * A(0, azar:NextNumber(0, 6), 0), d.radio / 10 * (if pegado then 0.55 else 1), { entra = 0.14, queda = 0.4, calor = 0.2, ardor = ESPUMA, sale = "hunde", color = ORILLA, tinte = BLANCO, desde = V(0.3, 0.1, 0.3) })
			end
			E.estalla(blanco, d.radio, d.color, ESPUMA, 1)
			E.onda(blanco, d.radio, 0.5)
			salpica(blanco + ARRIBA * 3, 10, d.radio * 1.2, 1)
			Vfx.chispas(blanco + ARRIBA * 2, ARRIBA, 6, 50, 80, CHISPA, d.color2)
			sonido("golpazo", blanco, 0.8, 1.5)
			sonido("zambullida", blanco, 0.8, 1.4)
			sacudir(1, blanco)
			if d.rework >= 2 then
				eco().E.onda(blanco, d.radio * 1.3, 0.7)
				eco().E.muralla(blanco, d.dir, d.radio * 0.9, 16, 5, 0.9, 0.12)
			end
			-- se deshacen en espuma…
			task.wait(0.2)
			pisan(-sigue * 0.6, 15 * foro.k)
			-- …y donde pisaron queda un arrecife que brilla y se hunde
			arrecife(blanco, d.radio * 0.62, 7 + math.min(2, d.rework) * 2, 1.5, 0.85, 3.5)
			E.quedan(blanco, d.radio * 0.6, 4, 1)
			sonido("brillitos", blanco, 1, 0.8)
			task.wait(0.2)
			pisan(-sigue, 11 * foro.k)
		end,
	}

	-- Cuarto golpe seguido: lo clava enfrente y salen tres géiseres en fila, el de en medio más alto
	function Tridente.cierre(d: Vfx.Datos)
		local c, costado = Vfx.centroDe(d), V(-d.dir.Z, 0, d.dir.X)
		local p = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.7, 9))
		task.wait(0.12)
		E.golpe(p + ARRIBA * 2.5, 12 + d.rework, 0.5, 0)
		E.onda(p, 10, 0.45)
		E.huella(p, 6, 1.6)
		salpica(p + ARRIBA, 5, 7, 0.6)
		sonido("salpica", p, 1, 1)
		sonido("chorro", p, 0.9, 1)
		sacudir(0.4, p)
		for _, i in { 0, -1, 1 } do
			E.toca(i + 1).columna(p + costado * i * 4.4, (if i == 0 then 15 else 10) + d.rework * 1.5, 0.8)
			task.wait(0.04)
		end
	end

	-- Remate: el tridente gigante cae del cielo y se clava, ladeado, junto al vencido; tres géiseres y un arrecife que crece
	function Tridente.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cuando = if ya then 0.4 else 0.55
		local lado = V(-dir.Z, 0, dir.X)
		local donde = Vfx.suelo(s + dir * 2.5 - lado * 3)
		local queda = 1.5
		E.sello(s, 3, 10, cuando + queda, 1)
		sonido("viento", p, 1.3, 0.8)
		if Vfx.hay("TridenteGrande") then
			local suyo = Vfx.cuerpo("TridenteGrande", HONDO, TINTE, VELO, 0.72)
			local k = 1.65
			local abajo = (-ARRIBA + lado * 0.38).Unit -- ladeado unos 20 grados, con el palo hacia el lado contrario del que trae en la mano: que no se tapen
			local total = cuando + queda
			Vfx.alumbra(donde + ARRIBA * 10 - dir * 8, 40, ORILLA, 0.9, total)
			durante(total, function(f)
				local t = f * total
				if f >= 1 then
					Vfx.quita(suyo)
					return
				end
				local cae = math.clamp((t - cuando + 0.16) / 0.16, 0, 1) ^ 1.6
				local sale = math.clamp((total - t) / 0.25, 0, 1)
				local tiembla = if t > cuando and t < cuando + 0.25 then math.sin((t - cuando) * 70) * 0.03 * (1 - (t - cuando) / 0.25) else 0
				local punta = donde + abajo * (1.1 * k - 6 * k * (1 - sale)) - abajo * 60 * (1 - cae)
				Vfx.colocar(suyo, CFrame.lookAlong(punta, abajo, lado) * A(tiembla, 0, 0), Vector3.one * (if t < cuando - 0.2 then 0.01 else k))
			end)
			Vfx.raya("FxCintaFilo", donde + ARRIBA * 50, donde, 3, ESPUMA, 0.2, { entra = cuando, color2 = ORILLA, brillo = 2, w0 = 0.2 })
		end
		task.wait(cuando)
		Cine.fogonazo(ESPUMA, 0.1, de, p)
		E.golpe(donde + ARRIBA * 1.5, 10, 0.45, 0)
		E.onda(s, 13, 0.5)
		E.huella(s, 9, 2.2)
		salpica(donde + ARRIBA * 2, 8, 10, 0.9)
		Vfx.chispas(donde + ARRIBA * 2, ARRIBA, 6, 50, 80, CHISPA, c2)
		sonido("golpazo", s, 0.9, 1.3)
		sonido("zambullida", s, 0.9, 1.2)
		sacudir(0.7, s)
		-- tres géiseres en fila, detrás de él: que no lo tapen
		for _, i in { 0, -1, 1 } do
			E.toca(i + 1).columna(Vfx.suelo(donde + dir * 6 + lado * i * 6.5), if i == 0 then 16 else 11, 0.9)
			task.wait(0.05)
		end
		task.wait(0.15)
		arrecife(donde, 8, 8, 1.2, queda - 0.55, 3)
		E.quedan(s, 9, 4, 1.1)
		sonido("brillitos", s, 1, 0.9)
		sonido("burbujas", s, 1, 0.8)
	end

	Tridente.estampas = E
	return Tridente
end
