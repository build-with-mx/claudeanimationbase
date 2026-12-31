--!strict
-- Selva: la espina que florece, la jaula de raíces, la flor que cura y la flor devoradora, que se traga al blanco y revienta en pétalos.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local rad = math.rad

-- La flor esculpida: cáliz y cinco pétalos con bisagra. `abre`: 0 = capullo, 96 = tendida. `ancho`: engorda (al tragar).
type Flor = { poner: (pie: CFrame, k: number, abre: number, ancho: number) -> (), quitar: () -> () }
type Lado = { E: Estampas.Juego, flor: () -> Flor, tinte: Color3, luz: Color3 }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

local function suave(a: number, b: number, x: number): number
	local f = math.clamp((x - a) / (b - a), 0, 1)
	return f * f * (3 - 2 * f)
end

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local FUCSIA, ROSA = tono(rgb(255, 79, 163), rgb(255, 184, 76)), tono(rgb(255, 196, 226), rgb(255, 240, 200))
	local HOJA, HONDO = tono(rgb(120, 226, 84), rgb(255, 140, 200)), tono(rgb(20, 96, 62), rgb(138, 34, 100))
	local MADERA, TINTE_RAIZ = tono(rgb(255, 150, 70), rgb(255, 214, 232)), tono(rgb(255, 255, 255), rgb(255, 184, 214)) -- despierta: cerezo en flor
	local ORO = tono(rgb(255, 224, 102), rgb(255, 250, 214))
	-- el baño de las piezas: en primavera la flor se dora y la hoja se vuelve cerezo
	local TINTE_FLOR, TINTE_HOJA = tono(rgb(255, 255, 255), rgb(255, 214, 120)), tono(rgb(255, 255, 255), rgb(255, 150, 215))
	-- la flor grande: su dibujo manda y el velo apenas la enciende; en primavera, cerezo y crema sobre la textura sin teñir
	local BANO_FLOR, VELO_FLOR, CLARO_FLOR = tono(rgb(255, 255, 255), rgb(255, 244, 236)), tono(rgb(255, 79, 163), rgb(255, 196, 226)), if otro then 0.6 else 0.76
	local NOCHE = tono(rgb(150, 172, 204), rgb(176, 160, 206)) -- fría: la flor es fucsia y oro
	local SUELTAS = { "FlorChica", "HojaSelva", "FlorChica" }

	local E = Estampas.de("Jungla", { luz = FUCSIA, vivo = ROSA, hondo = HONDO, sube = -8, brillo = 1 }, otro, mezcla)
	-- Lo verde (hojas, lianas, raíces) y lo de la flor: encendidos por dentro, que de noche no se vean negros.
	local function verde(nombre: string, claro: number?): { Vfx.Trozo }
		return Vfx.cuerpo(nombre, ORO, TINTE_HOJA, HOJA, claro or 0.8)
	end
	local function flor(): Flor
		local caliz = Vfx.cuerpo("FlorCaliz", ORO, TINTE_HOJA, HOJA, 0.8)
		local petalos: { { Vfx.Trozo } } = {}
		for i = 1, 5 do
			petalos[i] = Vfx.cuerpo("FlorPetalo", ORO, BANO_FLOR, VELO_FLOR, CLARO_FLOR)
		end
		return {
			poner = function(pie: CFrame, k: number, abre: number, ancho: number)
				local e = V(k * ancho, k, k * ancho)
				Vfx.colocar(caliz, pie, e)
				for i, x in petalos do
					Vfx.colocar(x, pie * A(0, rad(36 + 72 * (i - 1)), 0) * CFrame.new(0, 2.5 * k, 1.625 * k * ancho) * A(rad(abre), 0, 0), e)
				end
			end,
			quitar = function()
				Vfx.quita(caliz)
				for _, x in petalos do
					Vfx.quita(x)
				end
			end,
		}
	end
	local yo: Lado = { E = E, flor = flor, tinte = TINTE_FLOR, luz = FUCSIA }
	if not mezcla then
		lados[otro] = yo
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- Pétalos y hojas que saltan y caen.
	local function deshoja(p: Vector3, n: number, radio: number, tam: number, t: number?)
		Vfx.vuelan(SUELTAS, p, n, radio, tam, t or 0.9, { color = ORO, tinte = TINTE_FLOR, cae = 34 })
		Vfx.motas("FxPetalo", CFrame.new(p), { n = 5 + n, color = FUCSIA, color2 = ROSA, area = V(radio * 0.5, 1, radio * 0.5), tam = Vfx.apenas(p, { 0.9, 1.5, 1 }, 0.1), vida = { 0.7, 1.3 }, vel = { radio * 0.6, radio * 1.6 }, abre = 180, sube = radio * 0.5, cae = 12, freno = 1.5, giro = { 0, 360 }, gira = { -240, 240 }, brillo = 1.3, suma = 0.2 })
	end
	-- Una liana de pie: tramos en cadena que se retuercen, con su punta enroscada. `quieta(f)`: de 1 (baila) a 0 (tiesa hacia `hacia`).
	local function liana(pie: Vector3, hacia: Vector3, k: number, tramos: number, t: number, sale: number, azota: number)
		local cam = workspace.CurrentCamera
		if not Vfx.hay("LianaTramo") or (cam and ((cam.CFrame.Position - pie) * V(1, 0, 1)).Magnitude < 22) then
			return -- pegada a la cámara de alguien sería un poste que le tapa la pelea
		end
		local piezas: { { Vfx.Trozo } } = {}
		for i = 1, tramos do
			piezas[i] = verde("LianaTramo")
		end
		local punta = verde("LianaPunta")
		local fase = azar:NextNumber(0, 6)
		durante(t, function(f)
			if f >= 1 then
				for _, x in piezas do
					Vfx.quita(x)
				end
				Vfx.quita(punta)
				return
			end
			local s = f * t
			local crece = math.min(suave(0, sale, s), 1 - suave(t - 0.35, t, s)) -- sale del piso y al final se hunde
			local golpe = suave(azota - 0.1, azota, s) * (1 - suave(azota + 0.25, azota + 0.7, s)) -- el latigazo hacia el blanco
			local antes = pie - ARRIBA * (1 - crece) * tramos * 3 * k
			local ultima = hacia
			for i = 1, tramos do
				local mece = math.sin(s * 7 + fase + i * 0.9) * 0.22 * (1 - golpe) + golpe * 0.5 * (i / tramos)
				local otra = math.cos(s * 5 + fase + i * 1.3) * 0.16 * (1 - golpe)
				local dir = (ARRIBA + hacia * mece * i * 0.55 + V(-hacia.Z, 0, hacia.X) * otra * i * 0.5).Unit
				local sigue = antes + dir * 3 * k
				Vfx.llevar(piezas[i], CFrame.lookAlong(sigue, dir, -hacia), V(k * 1.7, k * 1.7, k)) -- junto a la cámara de alguien se achica
				antes, ultima = sigue, dir
			end
			Vfx.llevar(punta, CFrame.lookAlong(antes, ultima, -hacia), Vector3.one * k * 2)
		end)
	end
	-- Hojas que se levantan del piso en rueda, echadas hacia afuera.
	local function hojarasca(s: Vector3, radio: number, n: number, k: number, queda: number)
		if not Vfx.hay("HojaSelva") then
			return
		end
		local giro = azar:NextNumber(0, 6)
		for i = 1, n do
			local a = giro + i / n * math.pi * 2
			local p = Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * radio)
			Vfx.brota("HojaSelva", CFrame.lookAt(p, V(s.X, p.Y, s.Z)) * A(0, math.pi, 0) * A(rad(azar:NextNumber(48, 70)), 0, 0), k * azar:NextNumber(0.8, 1.2), { entra = 0.16 + i % 3 * 0.04, queda = queda, calor = 0.2, ardor = ROSA, sale = "hunde", color = ORO, tinte = TINTE_HOJA, desde = V(0.5, 0.5, 0.1) })
		end
	end
	-- La flor que muerde, en su tallo. Sube en capullo detrás del blanco, abre entera de cara a la cámara (`mira` = hacia el fondo), se echa
	-- atrás, se clava de boca sobre `blanco` y cierra los cinco pétalos en `muerde`; traga y revienta. `k`: su tamaño abierta; `alto`: a qué
	-- altura queda el cáliz. Devuelve cuándo revienta.
	local function devora(de: Lado, blanco: Vector3, mira: Vector3, k: number, alto: number, muerde: number): number
		local total = muerde + 0.4
		if not (Vfx.hay("FlorPetalo") and Vfx.hay("FlorCaliz")) then -- sin la escultura: la flor pintada brota y abre en el mismo momento
			Vfx.dibujo(de.E.nombre("Brota"), blanco + ARRIBA * 0.3, k * 17, total + 0.5, { pie = true, brillo = de.E.brillo, ritmo = 0.9 })
			return total
		end
		local x = de.flor()
		local lado = V(-mira.Z, 0, mira.X)
		local pie = Vfx.suelo(blanco + mira * k * 5.5)
		local a, b, c, e = muerde * 0.26, muerde * 0.58, muerde * 0.76, muerde * 0.9 -- ya subió, ya abrió, se echa atrás, se lanza
		local kb = k * 1.25 -- al morder crece
		local tramos: { { Vfx.Trozo } } = {}
		for i = 1, if Vfx.hay("LianaTramo") then 5 else 0 do
			tramos[i] = verde("LianaTramo", 0.82)
		end
		-- de noche: una luz clara por delante y otra de oro en la garganta
		Vfx.alumbra(pie - mira * k * 8 + ARRIBA * (alto + k * 3), k * 22, rgb(255, 236, 244), 2.4, total)
		Vfx.alumbra(pie - mira * k * 2 + ARRIBA * alto, k * 9, ORO, 2, total)
		durante(total, function(f)
			if f >= 1 then
				x.quitar()
				for _, t in tramos do
					Vfx.quita(t)
				end
				return
			end
			local s = f * total
			local nace, abierta, atras, lanza = suave(0, a, s), suave(a * 0.9, b, s), suave(c, e, s), suave(e, muerde, s)
			local cierra = suave(muerde - 0.07, muerde, s)
			local despues = suave(muerde + 0.06, total, s)
			-- cuánto se echa hacia la cámara: 0 = boca al cielo, 82 = de cara, 165 = boca al piso
			local echa = rad(82 * abierta - 30 * atras + 113 * lanza - 30 * despues)
			local eje = ARRIBA * math.cos(echa) - mira * math.sin(echa)
			local parada = pie + ARRIBA * alto * (0.15 + 0.85 * nace) + (mira * k * 1.6 + ARRIBA * k * 1.8) * atras
			local sobre = blanco + ARRIBA * kb * (9.6 + 2.5 * despues) + mira * kb * 2.7
			local caliz = parada:Lerp(sobre, lanza * lanza)
			local late = math.sin(s * 15) * abierta * (1 - atras)
			local traga = math.sin(math.pi * math.clamp((s - muerde - 0.05) / 0.22, 0, 1)) -- el bocado en la flor…
			local hincha = suave(total - 0.08, total, s)
			local tam = (k * (1.12 - 0.12 * abierta) * (0.2 + 0.8 * nace) * (1 + late * 0.03) + (kb - k) * lanza) * (1 + hincha * 0.2)
			local abre = (70 * abierta + late * 3 + 5 * atras) * (1 - cierra) + hincha * 14
			x.poner(CFrame.lookAlong(caliz, eje:Cross(lado), eje), tam, abre, 1 + traga * 0.22 + cierra * 0.04)
			-- el tallo: una curva del piso al cáliz, que le entra por abajo
			local n = #tramos
			local largo = (caliz - pie).Magnitude
			local p1, p2 = pie + ARRIBA * largo * 0.55 + mira * k * 1.5 * (1 - lanza), caliz - eje * largo * 0.4
			local antes = pie
			for i, t in tramos do
				local u = i / n
				local v = 1 - u
				local q = pie * (v * v * v) + p1 * (3 * v * v * u) + p2 * (3 * v * u * u) + caliz * (u * u * u)
				local bulto = math.exp(-((u - (1.15 - despues * 1.6)) / 0.22) ^ 2) -- …y luego baja por el tallo
				local grueso = k * 1.5 * (0.3 + 0.7 * nace) * (1 + bulto * 0.7)
				Vfx.colocar(t, CFrame.lookAlong(q, q - antes, lado), V(grueso, grueso * 2.2, math.max(0.05, (q - antes).Magnitude / 3)))
				antes = q
			end
		end)
		return total
	end

	local Jungla = {}
	Jungla.usa = { kits = { "Armas3", "PoderJungla" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Lluvia") }
	table.move({ "FxPetalo", "Hoja" }, 1, 2, #Jungla.usa.dibujos + 1, Jungla.usa.dibujos)
	-- La ráfaga de pétalos que cruza la pantalla por detrás del blanco.
	local function rafaga(juego: Estampas.Juego, centro: Vector3, ancho: number, t: number, espejo: boolean, z: number, cabe: number?)
		Vfx.dibujo(juego.nombre("Lluvia"), centro, ancho, t, { espejo = espejo, z = z, brillo = juego.brillo, cabe = cabe or 1.5, ritmo = 0.9 })
	end

	Jungla.ataques = {
		-- Espina viva: la suelta con un manotazo de hojas
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3
			E.gesto(d)
			Vfx.halo(p, 6, FUCSIA, 0.2, 1)
			Vfx.aro(p, d.dir, 2.4 + d.rework * 0.6, d.color, 0.24)
			E.bocanadas(p + d.dir, d.dir, 2 + d.rework, 20, 36, 2.2, 0.5)
			sonido("soplo", d.pos, 1.5, 0.6)
		end,
		-- Raíces hambrientas: el piso se abre, siete raíces salen en rueda echadas hacia atrás, se cierran en jaula justo al golpe,
		-- aprietan mientras dura el aturdimiento y se hunden; una liana da vueltas alrededor y se ciñe
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local cierra, aprieta = 0.4, 1 -- cuándo pega y cuánto los tiene presos
			local total = cierra + aprieta + 0.4
			E.aura(d, 9, 0.45)
			E.sello(s, 2, r * 1.05, total, 3)
			E.huella(s, r * 1.05, total + 0.6)
			sonido("raspar", s, 0.8, 1.2)
			sonido("rocas", s, 1.2, 0.8)
			local n = 7
			local _, cabe = Vfx.aparta(s, 0) -- con el blanco pegado, la jaula sale más baja
			local k = (r / 10) * (2.5 - d.rework * 0.12) * (0.4 + 0.6 * cabe) -- ya crece con su radio
			local giro = azar:NextNumber(0, 6)
			if Vfx.hay("RaizGarfio") then
				local raices: { [number]: { Vfx.Trozo } } = {}
				for i = 1, n do
					local a = giro + i / n * math.pi * 2
					if not Vfx.estorba(s + V(math.cos(a), 0, math.sin(a)) * r) then -- las que saldrían entre la cámara y su dueño, no
						raices[i] = Vfx.cuerpo("RaizGarfio", ORO, TINTE_RAIZ, MADERA, if otro then 0.9 else 0.78) -- madera tibia: verde sobre pasto se perdería
					end
				end
				durante(total, function(f)
					local t = f * total
					local sube = suave(0, 0.26, t) * (1 - suave(total - 0.36, total, t))
					local dobla = -34 * (1 - suave(cierra - 0.12, cierra, t)) -- echadas hacia afuera… y de golpe hacia adentro
					local pulso = if t > cierra and t < cierra + aprieta then math.abs(math.sin((t - cierra) * math.pi * 3)) else 0
					for i, x in raices do
						if f >= 1 then
							Vfx.quita(x)
							continue
						end
						local a = giro + i / n * math.pi * 2
						local fuera = V(math.cos(a), 0, math.sin(a))
						local p = Vfx.suelo(s + fuera * r * (0.98 - pulso * 0.07))
						local alto = k * (1.3 + (i % 3) * 0.12)
						-- la punta ve al centro; al apretar se doblan otro poco
						Vfx.colocar(x, CFrame.lookAlong(p - ARRIBA * (1 - sube) * alto * 6, -fuera) * A(rad(-dobla - 6 - pulso * 9), 0, 0), V(k * (1.35 + pulso * 0.15), alto, k * 0.98))
					end
				end)
			end
			-- la liana: una rueda de tramos que gira y se ciñe a la jaula (con el blanco pegado sólo se verían dos pedazos sueltos a un lado)
			if Vfx.hay("LianaTramo") and cabe > 0.75 then
				local m = 9
				local tramos: { { Vfx.Trozo } } = {}
				for i = 1, m do
					tramos[i] = verde("LianaTramo")
				end
				durante(total, function(f)
					local t = f * total
					local radio = r * (1.5 - 0.45 * suave(0.1, cierra, t))
					local vuelta = giro + t * 7 * (1 - suave(cierra - 0.1, cierra + 0.2, t) * 0.86)
					local alto = k * 3 * suave(0, 0.3, t) * (1 - suave(total - 0.36, total, t))
					for i, x in tramos do
						if f >= 1 then
							Vfx.quita(x)
							continue
						end
						local a = vuelta + i / m * math.pi * 2
						local p = s + V(math.cos(a), 0, math.sin(a)) * radio + ARRIBA * (0.4 + alto * (1 + 0.25 * math.sin(a * 2 + t * 3)))
						local mide = if Vfx.estorba(p, 7) then 0.02 else math.min(1, t * 6 + 0.05) -- al pasar frente a la cámara no se ve
						Vfx.colocar(x, CFrame.lookAlong(p, V(-math.sin(a), 0, math.cos(a))), V(0.95, 0.95, 1) * radio * 2 * math.pi / m / 3 * mide)
					end
				end)
			end
			hojarasca(s, r * 1.25, 6, 1.7, cierra + aprieta)
			task.wait(cierra)
			E.golpe(s + ARRIBA * (k * 3.4), r * 1.7, 0.6, 2)
			E.onda(s, r * 1.2, 0.45)
			for i = 1, n do -- entre raíz y raíz, lo que brota
				local a = giro + (i + 0.5) / n * math.pi * 2
				local p = Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * r * 0.98)
				if not Vfx.estorba(p) then
					E.toca(i).columna(p, 7 + d.rework * 1.5 + i % 2 * 2, aprieta * 0.9)
				end
			end
			deshoja(s + ARRIBA * 3, 5 + d.rework * 2, r, 0.9)
			sonido("huesos", s, 0.9, 1.3)
			sonido("golpazo", s, 1.1, 1)
			sacudir(0.7, s)
			if d.rework >= 2 then -- despierta: sobre la jaula abre una flor del otro color y la corona
				local alto = Vfx.suelo(s) + ARRIBA * k * 4.6
				local x = eco().flor()
				durante(aprieta + 0.3, function(f)
					if f >= 1 then
						x.quitar()
						eco().E.golpe(alto + ARRIBA * 3, r * 1.3, 0.6, 2)
						return
					end
					x.poner(CFrame.new(alto) * A(0, f * 2, 0), k * 0.5 * math.min(1, f * 6), 96 * suave(0, 0.3, f) - 60 * suave(0.85, 1, f), 1)
				end)
				eco().E.anillo(s, r * 1.6, 0.6)
			end
			task.wait(aprieta)
			E.quedan(s, r * 0.8, 4 + d.rework, 1.3)
			E.bocanadas(s + ARRIBA * 2, ARRIBA, 3, 14, 80, 2.4, 0.6)
		end,
		-- Flor de vida: quien ataca es el centro de la flor. Ocho pétalos gigantes se abren tendidos desde sus pies, brota la rueda de
		-- flores justo en el borde y la luz que juntan regresa a él
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.pos), d.radio
			local abre = 0.25
			sonido("magia", s, 1.2, 0.8)
			sonido("ascenso", s, 1.3, 0.6)
			E.sello(s, 2, r * 0.42, 1.7, 2)
			local giro = azar:NextNumber(0, 6)
			if Vfx.hay("FlorPetalo") then
				local n = 8
				local petalos: { { Vfx.Trozo } } = {}
				for i = 1, n do
					local de = if mezcla and i % 2 == 0 then eco() else yo -- en el Rework I, uno sí y uno no del otro color
					petalos[i] = Vfx.cuerpo("FlorPetalo", ORO, de.tinte, de.luz, 0.72)
				end
				local total = 1.45
				durante(total, function(f)
					local t = f * total
					local tiende = suave(0, abre, t)
					local late = math.sin(math.max(0, t - abre) * 9) * math.exp(-(math.max(0, t - abre)) * 2.5) -- rebota al abrir
					local largo = (r - 2.6) / 8 * (0.25 + 0.75 * tiende) * (1 - suave(total - 0.3, total, t))
					for i, x in petalos do
						if f >= 1 then
							Vfx.quita(x)
							continue
						end
						local a = giro + i / n * math.pi * 2
						-- la bisagra a un paso de los pies; el pétalo se tiende hacia afuera y nunca sube más que las rodillas
						Vfx.colocar(x, CFrame.new(s + ARRIBA * 0.5) * A(0, a, 0) * CFrame.new(0, 0, 2.4) * A(rad(60 + 25 * tiende - math.abs(late) * 7), 0, 0), V(largo * 1.05, largo, 0.55))
					end
				end)
			end
			E.onda(s, r, abre + 0.1)
			task.wait(abre)
			-- la rueda de flores, en el borde justo
			local m = 12
			for i = 1, m do
				local a = giro + (i + 0.5) / m * math.pi * 2
				local p = Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * r)
				if i % 2 == 0 then
					E.toca(i // 2).columna(p, 7 + d.rework * 1.5, 0.95)
				elseif Vfx.hay("FlorChica") then
					Vfx.brota("FlorChica", CFrame.new(p) * A(0, a, 0), 2.4 + d.rework * 0.3, { entra = 0.14, queda = 0.9, calor = 0.2, ardor = ROSA, sale = "hunde", color = ORO, tinte = TINTE_FLOR })
				end
			end
			sonido("carillon", s, 1, 1)
			sacudir(0.3, s)
			if d.rework >= 2 then
				eco().E.anillo(s, r * 1.25, 0.6)
				hojarasca(s, r * 1.12, 8, 1.6, 0.8)
			end
			task.wait(0.22)
			-- lo que cura: de cada flor sale una luz que vuelve a quien ataca, y él se enciende de oro
			for i = 1, m do
				local a = giro + (i + 0.5) / m * math.pi * 2
				local de = Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * r) + ARRIBA * 3.5
				local c = Vfx.centroDe(d)
				Vfx.raya("FxRaya", de, c + (de - c).Unit * 1.6, 2.4, if i % 2 == 0 then ORO else HOJA, 0.32, { entra = 0.05 + i % 4 * 0.05, w0 = 0.5, brillo = 2.6 })
			end
			task.wait(0.3)
			local c = Vfx.centroDe(d)
			Vfx.halo(c, 9, ORO, 0.45, 1)
			Vfx.aro(c - ARRIBA * 2, ARRIBA, 4.5, ORO, 0.4)
			Vfx.aro(c + ARRIBA * 0.5, ARRIBA, 3.4, HOJA, 0.55)
			E.brasas(c, 3.5, 8 + d.rework * 2, 0.9, ORO)
			Vfx.motas("FxPetalo", CFrame.new(c - ARRIBA * 2), { n = 10 + d.rework * 3, color = ORO, color2 = ROSA, area = V(4.5, 0.5, 4.5), tam = { 0.5, 0.9, 0.3 }, vida = { 0.6, 1 }, vel = { 5, 9 }, abre = 8, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 2, suma = 0.7 })
			sonido("recoger", c, 1.2, 0.9)
		end,
		-- Flor devoradora: se hace de noche, el piso se levanta en hojas, sube el capullo gigante, abre de frente enseñando los colmillos
		-- entre dos lianas, muerde con el blanco adentro, traga y revienta en pétalos que cruzan la pantalla
		function(d: Vfx.Datos)
			local blanco = Vfx.suelo(d.punto)
			local muerde = 0.95
			Cine.oscurecer(blanco, NOCHE, 2.6, d.ajena)
			E.aura(d, 11, 0.8)
			E.sello(blanco, 2, d.radio, muerde + 0.4, 2)
			sonido("rocas", blanco, 1, 0.9)
			sonido("rugido", blanco, 1.3, 0.7)
			hojarasca(blanco, d.radio * 0.95, 9, 2, muerde)
			local foro = Vfx.foro(d, blanco, 30, { ancho = 11 })
			local k = (1.72 + d.rework * 0.04) * foro.k
			local lado = V(-foro.dir.Z, 0, foro.dir.X)
			local total = devora(yo, foro.pie, foro.dir, k, 12 * foro.k, muerde)
			for i = -1, 1, 2 do
				liana(Vfx.suelo(foro.pie + (lado * i * (d.radio * 1.1 + 2) + foro.dir * 6) * foro.k), -lado * i, k * 1.5, 4, total + 0.5, 0.35, muerde)
			end
			if d.rework >= 2 then -- despierta: dos flores del otro color la flanquean y muerden con ella
				for i = -1, 1, 2 do
					devora(eco(), Vfx.suelo(foro.pie + (lado * i * d.radio * 1.15 - foro.dir * 2) * foro.k), (foro.dir - lado * i * 0.35).Unit, k * 0.55, 7 * foro.k, muerde)
				end
			elseif d.rework == 1 then
				for i = -1, 1, 2 do
					eco().E.columna(Vfx.suelo(blanco + lado * i * d.radio * 1.5), 12, muerde)
				end
			end
			task.wait(0.3)
			sonido("ascenso", blanco, 0.8, 1)
			task.wait(muerde - 0.3)
			-- el mordisco
			Cine.fogonazo(NOCHE, 0.14, d, blanco)
			E.onda(blanco, d.radio * 1.15, 0.4)
			E.bocanadas(foro.pie + ARRIBA * 4, ARRIBA, 4, 26, 70, 3, 0.5)
			sonido("huesos", blanco, 1.2, 0.8)
			sonido("golpazo", blanco, 0.75, 1.5)
			sacudir(1.1, blanco)
			task.wait(total - muerde)
			-- revienta: pétalos por toda la pantalla
			local medio = foro.pie + ARRIBA * 13 * foro.k
			E.estalla(blanco, d.radio * 1.05, d.color, ROSA, 1.1)
			Vfx.dibujo(E.nombre("Estalla"), medio, 60 * foro.k, 1, { z = 4, cabe = 1.5, brillo = E.brillo }) -- la flor pintada, grande: es lo que queda en la retina
			rafaga(E, medio - foro.dir * 2, 76 * foro.k, 1.2, false, 2)
			-- y otra más acá, pasando por delante de quien ataca (él queda de este lado): ésa llena la pantalla
			local aca = Vfx.centroDe(d) + d.dir * 10 + ARRIBA * 15
			rafaga(if d.rework >= 1 then eco().E else E, aca, 64, 1.3, true, 0, 2.6)
			Vfx.motas("FxPetalo", CFrame.new(medio), { n = 44, color = FUCSIA, color2 = ROSA, area = V(26, 12, 26) * foro.k, tam = { 1.1, 1.9, 1.2 }, vida = { 0.9, 1.6 }, vel = { 14, 30 }, abre = 180, sube = 6, cae = 10, freno = 1.2, giro = { 0, 360 }, gira = { -260, 260 }, brillo = 1.4, suma = 0.2 })
			deshoja(medio, 14 + d.rework * 3, d.radio * 1.8, 1.5, 1.2)
			E.huella(blanco, d.radio, 2)
			E.quedan(blanco, d.radio * 0.85, 5 + d.rework, 1.6)
			sonido("explosion", blanco, 0.9, 1.2)
			sonido("soplo", blanco, 0.7, 1.4)
			sacudir(0.8, blanco)
			if d.rework >= 2 then
				eco().E.onda(blanco, d.radio * 1.9, 0.7)
				rafaga(eco().E, medio - ARRIBA * 4, 64 * foro.k, 1.4, false, 0)
			end
		end,
	}

	-- Tajo de hoja: una hoja de plátano que barre y deja pétalos
	function Jungla.cerca(d: Vfx.Datos)
		task.wait(0.06)
		local r, c = d.alcance * 0.95, Vfx.centroDe(d)
		E.tajo(d, Vfx.otroLado(d), r, if d.combo == 3 then 66 else 18, 0.4)
		local p = c + d.dir * r * 0.9
		E.golpe(p, 10 + d.rework * 1.2, 0.45, 0)
		deshoja(p, 2 + d.rework, 5, 0.5, 0.7)
		if d.combo == 3 then
			E.columna(Vfx.suelo(p), 8 + d.rework, 0.6)
		end
		E.huella(Vfx.suelo(p), 4, 1.1)
		sonido("tajo", c, 1.2, 0.8)
	end

	-- El cuarto golpe seguido: un ramo que brota donde pega y revienta
	function Jungla.cierre(d: Vfx.Datos)
		local p = Vfx.suelo(d.punto)
		local lado = V(-d.dir.Z, 0, d.dir.X)
		E.huella(p, 6.5, 1.6)
		E.onda(p, 12, 0.5)
		for i = -1, 1 do
			E.toca(i + 1).columna(p + lado * i * 5 + d.dir * (3 - math.abs(i) * 2), (if i == 0 then 15 else 11) + d.rework * 1.5, 0.75)
		end
		task.wait(0.32)
		E.golpe(p + ARRIBA * 9, 18 + d.rework * 1.5, 0.65, 1)
		deshoja(p + ARRIBA * 8, 8 + d.rework * 2, 11, 0.9)
		sonido("soplo", p, 0.9, 1.2)
		sacudir(0.5, p)
	end

	function Jungla.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3)
		local s = Vfx.suelo(pos)
		if grande then
			E.estalla(s, radio * 1.2, c1, ROSA)
			deshoja(s + ARRIBA * 2, 8, radio * 1.4, 0.9)
			sonido("soplo", s, 0.8, 1.3)
			sacudir(0.5, pos)
			return
		end
		-- donde pega la espina revienta una flor y se deshoja
		local m = E.fuerte()
		Vfx.halo(pos, (9 + radio) * m, FUCSIA, 0.24, 1)
		E.golpe(pos, (16 + radio) * m, 0.5, 1)
		E.bocanadas(pos, ARRIBA, 3, 18, 90, 2.3, 0.55)
		deshoja(pos, 2 + math.floor(m), 5 * m, 0.55, 0.7)
		if pos.Y - s.Y < 7 then
			E.onda(s, (6 + radio) * m, 0.4)
			E.huella(s, (3 + radio * 0.6) * m, 1.1)
		end
		if m > 1 then
			E.columna(s, 9 + radio * 0.6, 0.7)
		end
		sonido("soplo", pos, 1.4, 0.7)
	end

	-- Lo que vuela: la espina gira con dos hojas en espiral. El segundo golpe son dos trenzadas; el tercero, una más grande con su liana
	function Jungla.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, _c2: Color3, combo: number?)
		local golpe = combo or 1
		local k = 0.62 + tam * 0.115 + rework * 0.07
		local g, lleva, suelta = Estampas.guia(p, golpe)
		E.sale(combo)
		local quita = E.vuela(g, 11 * k, 22 + tam * 2, true)
		local espinas: { { Vfx.Trozo } } = {}
		for i = 1, if golpe == 2 then 2 else 1 do
			espinas[i] = Vfx.cuerpo("EspinaSelva", ORO, TINTE_HOJA, HOJA, 0.7)
		end
		local hojas: { { Vfx.Trozo } } = {}
		for i = 1, 2 do
			hojas[i] = verde(if golpe == 3 then "LianaPunta" else "HojaSelva", 0.7)
		end
		local gorda = if golpe == 3 then 1.45 else 1
		Vfx.cola(g, "FxCintaViento", 3.4 * k, c1, ROSA, 0.3)
		return {
			mueve = function(aqui: CFrame, giro: number, avance: number)
				local cf = lleva(aqui, avance)
				for i, x in espinas do
					local a = giro * 1.4 + i * math.pi
					local fuera = if #espinas > 1 then 1.1 * k else 0
					Vfx.llevar(x, cf * CFrame.new(math.cos(a) * fuera, math.sin(a) * fuera, -1.5 * k) * A(0, 0, a), Vector3.one * 1.5 * k * gorda)
				end
				for i, x in hojas do
					local a = giro * 0.9 + i * math.pi
					Vfx.llevar(x, cf * CFrame.new(math.cos(a) * 1.7 * k * gorda, math.sin(a) * 1.7 * k * gorda, 0.4) * A(0, 0, a - math.pi / 2) * A(rad(-25), 0, 0), Vector3.one * (if golpe == 3 then 1.5 else 0.72) * k)
				end
			end,
			acaba = function()
				quita()
				suelta()
				for _, x in espinas do
					Vfx.quita(x)
				end
				for _, x in hojas do
					Vfx.quita(x)
				end
			end,
		}
	end

	-- Remate: una flor mediana se cierra sobre el vencido y, al reventar, sólo quedan pétalos
	function Jungla.remate(p: Vector3, c1: Color3, _: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cuando = if ya then 0.4 else 0.72
		E.sello(s, 2, 12, 2, -1.6)
		hojarasca(s, 8, 6, 1.6, cuando)
		sonido("rocas", p, 1.3, 0.7)
		local total = cuando
		if not ya then
			total = devora(yo, s, dir, 0.85, 6, cuando)
			task.wait(cuando)
			E.onda(s, 12, 0.4)
			sonido("huesos", s, 1.2, 0.8)
			sacudir(0.6, s)
			task.wait(total - cuando)
		else
			task.wait(cuando)
		end
		Cine.fogonazo(ROSA, 0.12, de, p)
		E.estalla(s, 11, c1, ROSA, 0.9)
		rafaga(E, s + ARRIBA * 7 - dir * 2, 36, 1.1, false, 1)
		deshoja(s + ARRIBA * 5, 10, 14, 1, 1.1)
		E.onda(s, 18, 0.6)
		E.quedan(s, 10, 5, 1.4)
		sonido("soplo", s, 0.8, 1.2)
		sonido("golpazo", s, 0.8, 1.2)
		sacudir(0.7, s)
	end

	Jungla.estampas = E
	return Jungla
end
