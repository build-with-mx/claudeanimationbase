--!strict
-- Cadenas del Carcelero: hierro que pesa. La protagonista es la cadena de la mano, que se estira eslabón por eslabón: látigo que truena en
-- la punta, anzuelo que trae al rival, disco que gira, y el Carcelero, que deja caer su celda y le echa llave.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))
local Cadena = require(Cliente:WaitForChild("Cadena"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego, acero: Color3, hierro: Color3, brasa: Color3, bano: Color3 }
local VELO = 0.86 -- el velo de lo esculpido: que se le sigan viendo los remaches
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- Un número que va pasando por esos nudos { segundo, valor }, suave entre uno y otro.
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

-- `otro`: con su segundo color, el del Rework II. `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local ACERO, HIERRO = tono(rgb(214, 222, 242), rgb(255, 226, 150)), tono(rgb(40, 48, 78), rgb(110, 58, 8))
	local BRASA = tono(rgb(255, 78, 104), rgb(255, 246, 220)) -- el ojo de la llave y la chispa del golpe
	local BANO = tono(rgb(236, 240, 255), rgb(255, 214, 120))
	local NOCHE = tono(rgb(168, 150, 216), rgb(150, 168, 214)) -- la contraria a su color

	local E = Estampas.de("Cadenas", { luz = ACERO, vivo = ACERO, hondo = HIERRO, sube = -6, brillo = 1 }, otro, mezcla)
	local yo: Lado = { E = E, acero = ACERO, hierro = HIERRO, brasa = BRASA, bano = BANO }
	if not mezcla then
		lados[otro] = yo
	end
	local function eco(): Lado
		return lados[not otro]
	end

	-- Un látigo: la cadena barre en un plano y cada tramo va un poco más atrasado entre más lejos, así la curva viaja y truena en la punta.
	-- `alto`: nil = el plano va de pie (ángulo 90 = arriba); si no, acostado (ángulo 90 = a la derecha) y la punta acaba a esa altura del piso.
	-- Devuelve por dónde va el tramo `s` (0 la mano, 1 la punta) en el segundo `t`.
	type Curva = (t: number, s: number, aro: Vector3) -> Vector3
	local function curva(d: Vfx.Datos, alto: number?, atraso: number, angulos: { { number } }, radios: { { number } }, desvio: number?): Curva
		local costado = V(-d.dir.Z, 0, d.dir.X)
		local frente = (d.dir + costado * math.tan(math.rad(desvio or 0))).Unit -- `desvio`: grados que el plano de pie se va a un lado, para que se le vea el largo
		return function(t: number, s: number, aro: Vector3): Vector3
			local a, r = math.rad(pasa(t - atraso * s, angulos)), pasa(t - atraso * s * 0.5, radios) * s
			local piso = Vfx.suelo(aro).Y
			if alto then
				return aro + (d.dir * math.cos(a) + costado * math.sin(a)) * r + ARRIBA * (piso + alto - aro.Y) * s ^ 1.4
			end
			local q = aro + (frente * math.cos(a) + ARRIBA * math.sin(a)) * r
			return if q.Y < piso + 0.3 then V(q.X, piso + 0.3, q.Z) else q
		end
	end
	local TRAMOS = 14
	local function latiga(d: Vfx.Datos, dura: number, k: number, c: Curva): boolean
		return Cadena.estira(d.quien, dura, function(f: number, aro: Vector3)
			local linea = { aro }
			for i = 1, TRAMOS do
				linea[i + 1] = c(f * dura, i / TRAMOS, aro)
			end
			return linea
		end, k)
	end
	local function mano(d: Vfx.Datos): Vector3
		return Cadena.aro(d.quien) or Vfx.centroDe(d) + ARRIBA * 0.8
	end
	-- El trueno de la punta: chispa de fragua con el centro carmesí.
	local function truena(p: Vector3, dir: Vector3, tam: number, d: Vfx.Datos, x: Lado?)
		local l = x or yo
		l.E.golpe(p, tam, 0.3, 0.5)
		Vfx.fogonazo(p, tam * 0.5, l.brasa, 0.1)
		Vfx.chispas(p, dir + ARRIBA * 0.4, 5, 46, 70, l.brasa, d.color2)
	end

	local PLANO = V(1, 0, 1)
	local function esculpe(nombre: string, l: Lado)
		return Vfx.cuerpo(nombre, l.brasa, l.bano, l.acero, VELO)
	end
	-- Fierros que saltan: eslabones grandes que vuelan y caen.
	local function fierros(p: Vector3, n: number, radio: number, tam: number, t: number, l: Lado?)
		if Vfx.hay("EslabonGrande") then
			Vfx.vuelan({ "EslabonGrande" }, p, n, radio, tam, t, { tinte = (l or yo).bano })
		end
	end

	-- El Carcelero: busto, dos brazos y dos manos, armados en sus bisagras.
	-- agarra: adónde lleva cada mano (la de su derecha y la de su izquierda); cuanto: qué tanto obedece a eso en vez de a los ángulos
	type Postura = { cintura: CFrame, k: number, brazo: number, abre: number, mano: number, junta: number, suelta: number?, agarra: { Vector3 }?, cuanto: number? }
	type Carcelero = { poner: (p: Postura) -> (), quitar: () -> () }
	local function carcelero(l: Lado): Carcelero
		local busto = esculpe("CarceleroBusto", l)
		local brazos = { esculpe("CarceleroBrazo", l), esculpe("CarceleroBrazo", l) }
		local manos = { esculpe("CarceleroMano", l), esculpe("CarceleroMano", l) }
		return {
			poner = function(p: Postura)
				local k, kk = p.k, Vector3.one * math.max(0.01, p.k)
				local cae = p.suelta or 0 -- al deshacerse se le caen los brazos
				Vfx.colocar(busto, p.cintura * A(cae * 0.3, 0, 0), kk * (1 - 0.6 * cae))
				for i, lado in { 1, -1 } do
					local hombro = p.cintura * CFrame.new(7.25 * lado * k, (5.75 - 12 * cae * cae) * k, 0) * A(math.rad(p.brazo), 0, math.rad(p.abre * lado) + cae * lado)
					local mano = CFrame.new((hombro * CFrame.new(0, -5 * k, 0)).Position) * p.cintura.Rotation * A(math.rad(p.mano), 0, math.rad(p.junta * lado))
					local cuanto = (p.cuanto or 0) * (1 - cae)
					if p.agarra and cuanto > 0 then -- el brazo se dobla lo justo para que la mano llegue a donde agarra
						local de, a = hombro.Position, p.agarra[i]
						local largo1, largo2 = 5 * k, 6.4 * k
						local va = a - de
						local lejos = math.clamp(va.Magnitude, math.abs(largo1 - largo2) + 0.1, largo1 + largo2 - 0.05)
						local rumbo = if va.Magnitude > 0.01 then va.Unit else -ARRIBA
						local x = (largo1 * largo1 - largo2 * largo2 + lejos * lejos) / (2 * lejos) -- qué tan lejos del hombro queda el codo, sobre la línea
						local afuera = p.cintura.RightVector * lado * 0.5 - ARRIBA -- los codos, hacia abajo y un poco afuera
						afuera = afuera - rumbo * afuera:Dot(rumbo)
						afuera = if afuera.Magnitude > 0.01 then afuera.Unit else p.cintura.RightVector * lado
						local codo = de + rumbo * x + afuera * math.sqrt(math.max(0, largo1 * largo1 - x * x))
						local adentro = -p.cintura.RightVector * lado -- la mano abre hacia la celda
						local function colgando(desde: Vector3, hasta: Vector3): CFrame
							local y = (desde - hasta).Unit
							local z = adentro - y * adentro:Dot(y)
							z = if z.Magnitude > 0.01 then -z.Unit else p.cintura.LookVector
							return CFrame.lookAlong(desde, -z, y)
						end
						hombro = hombro:Lerp(colgando(de, codo), cuanto)
						mano = mano:Lerp(colgando(codo, de + rumbo * lejos), cuanto)
					end
					Vfx.colocar(brazos[i], hombro, kk * (1 - 0.5 * cae))
					Vfx.colocar(manos[i], mano, kk * (1 - 0.5 * cae))
				end
			end,
			quitar = function()
				for _, x in { busto, brazos[1], brazos[2], manos[1], manos[2] } do
					Vfx.quita(x)
				end
			end,
		}
	end
	-- El candado gigante, de frente a `mira`: `abre` 1 = con el arco levantado y girado; `llave` 0..1 = la llave entra y da su cuarto de vuelta.
	type Candado = { poner: (centro: Vector3, mira: Vector3, k: number, abre: number, llave: number) -> (), quitar: () -> () }
	local function candado(l: Lado): Candado
		local cuerpo, arco, llave = esculpe("CandadoCuerpo", l), esculpe("CandadoArco", l), esculpe("Llave", l)
		return {
			poner = function(centro: Vector3, mira: Vector3, k: number, abre: number, gira: number)
				local kk = Vector3.one * math.max(0.01, k)
				local cf = CFrame.lookAlong(centro + ARRIBA * 2.3 * k, -mira) -- su origen va arriba, al centro
				Vfx.colocar(cuerpo, cf, kk)
				Vfx.colocar(arco, cf * CFrame.new(0, (-1.2 + 1.6 * abre) * k, 0) * A(0, math.rad(55) * abre, 0), kk)
				if gira > 0 then -- la llave: entra de punta por el ojo y da su cuarto de vuelta
					local entra = math.clamp(gira / 0.45, 0, 1)
					local ojo = cf * CFrame.new(0, -2.6 * k, (1.1 + 3.4 * (1 - entra)) * k)
					Vfx.colocar(llave, ojo * A(0, 0, math.rad(90) * math.clamp((gira - 0.5) / 0.4, 0, 1)), kk * 1.1)
				else
					Vfx.colocar(llave, CFrame.new(centro - ARRIBA * 80), kk)
				end
			end,
			quitar = function()
				for _, x in { cuerpo, arco, llave } do
					Vfx.quita(x)
				end
			end,
		}
	end

	local Cadenas = {}
	Cadenas.usa = { kits = { "Armas4", "PoderCadenas" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Tajo", "Onda", "Queda", "Sello", "Huella", "Bocanada", "Estela", "Clac", "Tira") }
	Cadenas.ataques = {
		-- Latigazo: de derecha a izquierda, de regreso más bajo, por arriba, y el cuarto es el candado hecho mazo
		function(d: Vfx.Datos)
			local r = d.alcance
			local cc = Vfx.centroDe(d)
			local c: Curva
			local pega, dura, k = 0.12, 0.42, 2.1 + d.rework * 0.05
			if d.combo == 2 then
				c = curva(d, 1.3, 0.05, { { 0, -125 }, { 0.07, -4 }, { 0.26, 30 }, { 0.42, 44 } }, { { 0, r * 0.3 }, { 0.08, r }, { 0.26, r }, { 0.42, r * 0.5 } })
				Dibujo.espera(0.04, Vfx.tajo, CFrame.lookAlong(cc - ARRIBA * 1.6, d.dir), r, 70, -30, 2.8, ACERO, HIERRO, 0.24, { entra = 0.09, brillo = 2.2 })
			elseif d.combo == 3 then
				pega, dura, k = 0.13, 0.44, 2.2 + d.rework * 0.05
				c = curva(d, nil, 0.05, { { 0, 112 }, { 0.08, -20 }, { 0.44, -20 } }, { { 0, r * 0.45 }, { 0.08, r * 0.92 }, { 0.34, r * 0.92 }, { 0.44, r * 0.6 } }, 23)
			elseif d.combo == 4 then -- una vuelta por arriba, como lazo, y cae de mazo
				pega, dura, k = 0.15, 0.5, 2.5 + d.rework * 0.05
				local cae = curva(d, nil, 0.03, { { 0, 100 }, { 0.12, -20 }, { 0.5, -20 } }, { { 0, r * 0.5 }, { 0.12, r * 0.8 }, { 0.4, r * 0.8 }, { 0.5, r * 0.5 } }, -23)
				local costado = V(-d.dir.Z, 0, d.dir.X)
				c = function(t: number, s: number, aro: Vector3): Vector3
					local a = math.rad(pasa(t - 0.03 * s, { { 0, -100 }, { 0.1, 270 } }))
					local lazo = aro + ARRIBA * 5.5 * s ^ 0.6 + (d.dir * math.cos(a) + costado * math.sin(a)) * 5.5 * s
					return lazo:Lerp(cae(t, s, aro), suave((t - 0.07 - 0.02 * s) / 0.05))
				end
			else
				c = curva(d, 3.4, 0.05, { { 0, 125 }, { 0.07, 4 }, { 0.26, -30 }, { 0.42, -44 } }, { { 0, r * 0.3 }, { 0.08, r }, { 0.26, r }, { 0.42, r * 0.5 } })
				Dibujo.espera(0.04, Vfx.tajo, CFrame.lookAlong(cc + ARRIBA * 0.4, d.dir), r, -70, 30, 2.8, ACERO, HIERRO, 0.24, { entra = 0.09, brillo = 2.2 })
			end
			do -- la media luna de acero, delante de ti (nunca encima): también se ve con la espalda en un muro
				local lado = if d.combo == 2 then -1 else 1
				Dibujo.espera(0.04, Vfx.dibujo, E.nombre("Tajo"), cc + d.dir * 4.2 + ARRIBA * 0.8, 8 + d.rework * 0.4, 0.24, { giro = if d.combo >= 3 then -80 * lado else -15 * lado, espejo = lado > 0, brillo = E.brillo })
			end
			if not latiga(d, dura, k, c) then -- sin la cadena en la mano: una raya de acero
				Dibujo.espera(pega - 0.05, function()
					Vfx.raya("FxCintaFilo", mano(d), c(pega, 1, mano(d)), 1.4, ACERO, 0.16, { entra = 0.05, color2 = HIERRO })
				end)
			end
			task.wait(pega)
			local p = c(pega, 1, mano(d))
			truena(p, d.dir, (if d.combo == 4 then 9.5 else 7.5) + d.rework * 0.4, d)
			Vfx.aro(p, d.dir, 3, ACERO, 0.16, 1.8)
			sonido("chasquido", p, 1 + azar:NextNumber(0, 0.15), 0.9)
			sonido("cadenas", d.pos, 1.2, 0.5)
			if d.combo >= 3 then -- raja el piso
				local s = Vfx.suelo(p)
				E.huella(s, if d.combo == 4 then 8 else 6, 1.8)
				Vfx.piso("FxGrietas", s, 2, if d.combo == 4 then 11 else 8, 1, ACERO, { entra = 0.06, brillo = 2.8, alfa = { 0, 0, 0.3, 1 }, giro = azar:NextNumber(0, 6) })
				if d.combo == 3 then
					E.brote(s, 6.5 + d.rework * 0.4, 0.5, 0.4)
				end
				Vfx.polvo(s, 6, 4)
				sonido("losa", s, 1.1, 0.7)
				sacudir(0.16, p)
			else
				sacudir(0.08, p)
			end
		end,
		-- Ven para acá: el candado sale como anzuelo, se cierra donde apuntas (¡clac!), la cadena se tensa y te lo trae
		function(d: Vfx.Datos)
			local c0 = Vfx.centroDe(d)
			local toca = Vfx.primero(d, d.radio)
			local lejos = if toca then math.clamp(((toca - c0) * PLANO).Magnitude, 8, d.largo) else d.largo -- sin a quién jalar, hasta el final
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local LLEGA, TENSA, VUELVE, DURA = 0.22, 0.28, 0.5, 0.64
			local inicio = os.clock()
			local function punta(t: number, aro: Vector3): Vector3
				local l = pasa(t, { { 0, 1.5 }, { LLEGA, lejos }, { TENSA, lejos }, { VUELVE, 6 }, { DURA, 4 } })
				local piso = Vfx.suelo(aro + d.dir * l).Y
				local f = math.clamp(t / LLEGA, 0, 1)
				return V(aro.X, 0, aro.Z) + d.dir * l + ARRIBA * (aro.Y + (piso + 2 - aro.Y) * f + math.sin(math.pi * f) * 2.2)
			end
			local function ahora(): Vector3
				return punta(os.clock() - inicio, mano(d))
			end
			local suya = Cadena.estira(d.quien, DURA, function(f: number, aro: Vector3)
				local t = f * DURA
				local fin = punta(t, aro)
				local comba = pasa(t, { { 0, 1 }, { LLEGA, 1.6 }, { TENSA, 0 }, { VUELVE, -0.6 }, { DURA, -1.5 } }) -- vuela arqueada, se tensa, y afloja al volver
				local vibra = if t > LLEGA then math.sin(t * 110) * 0.55 * math.max(0, 1 - (t - LLEGA) / 0.14) else 0
				local linea = { aro }
				for i = 1, 12 do
					local s = i / 12
					linea[i + 1] = aro:Lerp(fin, s) + ARRIBA * (comba * math.sin(math.pi * s) + math.sin(s * 9 - t * 40) * 0.35 * (1 - math.min(1, t / LLEGA))) + costado * vibra * math.sin(math.pi * s * 3)
				end
				return linea
			end, 1.9 + d.rework * 0.05)
			sonido("cadenas", d.pos, 1.1, 0.9)
			sonido("resorte", d.pos, 1.3, 0.5)
			if not suya then
				Vfx.raya("FxCintaFilo", mano(d), punta(LLEGA, mano(d)), 1.6, ACERO, 0.3, { entra = LLEGA, color2 = HIERRO, queda = 0.1 })
			end
			-- el candado abierto viaja en la punta y se cierra justo al llegar
			Dibujo.espera(0.03, function()
				Vfx.dibujo(E.nombre("Clac"), ahora(), 7 + d.rework * 0.4, 0.52, { z = 1.2, cabe = 0.45, brillo = E.brillo, sigue = ahora })
			end)
			task.wait(LLEGA)
			local p = ahora()
			local s = Vfx.suelo(p)
			truena(p, -d.dir, 8 + d.rework * 0.5, d)
			Vfx.aro(p, d.dir, 4, ACERO, 0.25, 1.6)
			E.onda(s, 7, 0.4)
			if d.rework >= 2 then
				eco().E.anillo(s, 10, 0.45)
			end
			sonido("choque", p, 1.5, 0.9)
			sonido("chasquido", p, 0.8, 1)
			sacudir(0.3, p)
			task.wait(TENSA - LLEGA)
			-- el tirón: polvo arrancado del piso en todo el camino y anillos que vienen hacia ti
			sonido("cadenas", d.pos, 0.9, 1)
			sonido("raspar", s, 1.2, 0.8)
			for _, lado in { 1, -1 } do -- los dos surcos que deja en el piso, de allá hasta ti
				Vfx.raya("FxCintaFilo", s + costado * lado * 1.3 + ARRIBA * 0.3, Vfx.suelo(c0 + d.dir * 5) + costado * lado * 1.3 + ARRIBA * 0.3, 2.6, ACERO, 0.2, { entra = VUELVE - TENSA, brillo = 2.2, w0 = 0.3 })
			end
			local n = 5
			for i = 1, n do
				local q = Vfx.suelo(c0 + d.dir * (6 + (lejos - 6) * (1 - i / (n + 1))))
				Vfx.polvo(q, 7, 4.5)
				Vfx.polvo(q + d.dir * (lejos - 6) / (n + 1) * 0.5, 5, 3.5)
				E.bocanadas(q + ARRIBA, ARRIBA - d.dir * 0.6, 3, 18, 40, 2, 0.45)
				Vfx.rachas(q + ARRIBA * 2, -d.dir, 3, 4.5, 60, 12, ACERO)
				for j, lado in { 1, -1 } do -- rayas que vienen hacia ti, a los dos lados del carril
					local de = q + ARRIBA * (if (i + j) % 2 == 0 then 0.7 else 4.2) + costado * lado * (3.2 + i % 3 * 0.9) + d.dir * 8
					Vfx.raya("FxCintaFilo", de, de - d.dir * 14, 2.4, ACERO, 0.24, { entra = 0.08, brillo = 2.6, w0 = 0.2 })
				end
				Vfx.dibujo(E.toca(i).nombre("Tira"), q + ARRIBA * 2.6, 16 - i * 0.5, 0.34, { brillo = E.brillo, cabe = 0.5 })
				task.wait((VUELVE - TENSA) / n)
			end
			local aqui = Vfx.suelo(Vfx.centroDe(d) + d.dir * 6)
			Vfx.chispas(aqui + ARRIBA * 2, ARRIBA - d.dir, 5, 40, 70, BRASA, d.color2)
			E.huella(aqui, 4.5, 1.6)
			Vfx.polvo(aqui, 6, 4)
			sonido("acero", aqui, 1, 0.7)
			sacudir(0.2, aqui)
		end,
		-- Torbellino de hierro: tres vueltas de lanzador de martillo; la cadena estirada hasta el radio hace un disco, con tres pulsos
		function(d: Vfx.Datos)
			local R, DURA = d.radio, 0.8
			local antes: number? = nil
			local sentido = 1
			local ultima = Vfx.centroDe(d)
			local suya = Cadena.estira(d.quien, DURA, function(f: number, aro: Vector3)
				local c, t = Vfx.centroDe(d), f * DURA
				local rel = (aro - c) * PLANO
				local a0, r0 = math.atan2(rel.Z, rel.X), rel.Magnitude
				if antes then
					local dif = (a0 - antes + math.pi) % (2 * math.pi) - math.pi
					if math.abs(dif) > 0.02 then
						sentido = math.sign(dif)
					end
				end
				antes = a0
				local crece = pasa(t, { { 0, 0.3 }, { 0.13, 1 }, { 0.62, 1 }, { DURA, 0.4 } })
				local piso = Vfx.suelo(c).Y
				local linea = { aro }
				for i = 1, TRAMOS do
					local s = i / TRAMOS
					local a = a0 - sentido * 1.2 * s ^ 1.3 -- la punta viene atrás de la mano: así se curva
					local r = r0 + (R * crece - r0) * s
					linea[i + 1] = V(c.X + math.cos(a) * r, aro.Y + (piso + 1.8 - aro.Y) * s ^ 0.8, c.Z + math.sin(a) * r)
				end
				ultima = linea[#linea]
				return linea
			end, 2 + d.rework * 0.05)
			E.aura(d, 8, 0.75)
			sonido("cadenas", d.pos, 0.9, 1)
			sonido("viento", d.pos, 1.2, 0.6)
			task.wait(0.15)
			for i = 1, 3 do
				local s = Vfx.suelo(Vfx.centroDe(d))
				local x = E.toca(i)
				x.onda(s, R * 1.04, 0.36)
				Vfx.piso("FxAro", s, R * 0.55, R, 0.26, ACERO, { brillo = 1.5, alto = 0.5 })
				Vfx.tajo(CFrame.new(s + ARRIBA * 1.8) * A(0, i * 2.1, 0), R, -150, 150, 1.5, ACERO, HIERRO, 0.2, { entra = 0.12, brillo = 1.5 })
				local p = if suya then ultima else s + d.dir * R
				truena(p, ARRIBA, 5.5, d, if mezcla and i % 2 == 0 then eco() else nil)
				for j = 1, 4 do
					local a = i * 1.3 + j * math.pi / 2
					Vfx.polvo(s + V(math.cos(a), 0, math.sin(a)) * R * 0.85, 3, 3)
				end
				sonido("filo", s, 0.8 + i * 0.12, 0.9)
				sacudir(0.14 + i * 0.03, s)
				if i == 3 and d.rework >= 2 then
					eco().E.anillo(s, R * 1.25, 0.5)
				end
				if i < 3 then
					task.wait(0.2)
				end
			end
		end,
		-- Bajo llave: avientas la cadena al cielo, el Carcelero se levanta detrás del blanco y entre los dos bajan la celda; el candado
		-- gigante se cierra, la llave gira, la celda se llena de luz y revienta
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local PEGA, CLAC, LUZ, REVIENTA = 0.95, 1.15, 1.35, 1.55
			local total = REVIENTA + 0.5
			Cine.oscurecer(s, NOCHE, 2.5, d.ajena)
			E.aura(d, 9, 0.8)
			E.sello(s, 3, r * 0.95, REVIENTA, 0.8)
			sonido("cadenas", d.pos, 0.8, 1)
			sonido("hondo", s, 0.8, 0.9)
			-- la cadena de la mano sube y se pierde en el cielo; al final, el jalón
			Cadena.estira(d.quien, 1.1, function(f: number, aro: Vector3)
				local t = f * 1.1
				local alto = pasa(t, { { 0, 2 }, { 0.3, 4 }, { 0.5, 38 }, { 0.8, 42 }, { 0.95, 34 }, { 1.1, 26 } })
				local echa = pasa(t, { { 0, 0.5 }, { 0.5, 0.25 }, { 0.95, 0.5 } })
				local linea = { aro }
				for i = 1, 10 do
					local q = i / 10
					linea[i + 1] = aro + (ARRIBA + d.dir * echa).Unit * alto * q + d.dir * math.sin(q * 7 - t * 16) * 0.5 * (1 - q * 0.5) * math.max(0, 1 - t / 0.9)
				end
				return linea
			end, 2.2)
			local _, cabe = Vfx.aparta(s, 0) -- con el blanco pegado, todo más chico: que la celda no lo encierre a él ni le tape la pantalla
			if d.ajena then
				cabe = 1
			end
			local kc = 1.55 * cabe -- la celda: 16 de ancho y 17 de alto; el círculo entero lo marcan las ondas y la huella
			local k0 = (2.4 + math.min(2, d.rework) * 0.05) * cabe
			local ATRAS = 5 * kc + 2.4 * k0 + 0.6 -- el Carcelero va justo detrás de ella
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * ATRAS), 12 * k0, { detras = ATRAS + 11, ancho = 13, cima = 15 * k0 }) -- (la celda cae delante de él: que no encierre a quien ataca)
			local k = k0 * foro.k
			local pie, fondo = foro.pie, foro.dir
			-- a un jefe, que lo taparía, el Carcelero se la avienta desde un lado; si no (o si a un compañero de quien ataca le caería encima), la
			-- azota delante de él
			local avienta = foro.afuera ~= nil and not (d.ajena and Vfx.estorba(s, 9))
			local manos = if foro.ajeno then Vfx.suelo(pie - fondo * ATRAS * foro.k) else s -- donde la recibe
			local donde = if avienta then s else manos -- donde se ve caer la celda
			local mira = if avienta and not d.ajena then d.dir else fondo
			local km = kc * foro.k -- lo que mide en sus manos
			kc = if avienta then 2 else km
			if Vfx.hay("CarceleroBusto") and Vfx.hay("Celda") then
				local suyo, celda, cierre = carcelero(yo), esculpe("Celda", yo), candado(if mezcla then eco() else yo)
				local cuelga: { { Vfx.Trozo } } = {}
				for i = 1, 7 do
					cuelga[i] = esculpe("EslabonGrande", yo)
				end
				Vfx.alumbra(pie + ARRIBA * 9 * k - fondo * 9 * k, 26 * k, BANO, 4.5, total - 0.2) -- luz fría por delante: de noche se le ven los remaches
				Vfx.alumbra(donde + ARRIBA * 12 - fondo * 10, 30, BANO, 3, total - 0.4)
				E.huella(pie, 6 * k, 2.2)
				durante(total, function(f)
					local t = f * total
					if f >= 1 then
						suyo.quitar()
						cierre.quitar()
						Vfx.quita(celda)
						for _, x in cuelga do
							Vfx.quita(x)
						end
						return
					end
					local sale = 1 - (1 - math.min(1, t / 0.36)) ^ 3
					local alza = suave((t - 0.4) / 0.3) -- sube las manos a recibir la celda…
					local azota = math.clamp((t - 0.8) / (PEGA - 0.8), 0, 1) ^ 2 -- …y la azota
					local vuela = if avienta then math.clamp((t - 0.72) / (PEGA - 0.72), 0, 1) else 0 -- …o la avienta
					local suelta = suave(vuela * 2.5)
					local luz = suave((t - LUZ) / 0.12) -- con la luz echa el cuerpo atrás
					local rompe = math.clamp((t - REVIENTA) / 0.45, 0, 1)
					local respira = math.sin(t * 7) * 0.012
					local alto = (-11 * (1 - sale) + 2.6 * alza - 1.2 * azota + 0.8 * luz + respira * 8 - 12 * rompe * rompe) * k
					local echa = math.rad(-8 * alza + 16 * azota - 22 * luz)
					local cintura = CFrame.lookAlong(pie + ARRIBA * alto, -fondo) * A(-echa, 0, 0)
					-- la celda: baja del cielo a sus manos y cae con ellas; toca el piso justo al pegar; luego tiembla con la luz y revienta
					local arriba = pasa(t, { { 0.42, 64 }, { 0.76, 9.5 }, { 0.8, 10 } }) * (1 - azota)
					local tiembla = if t > LUZ and t < REVIENTA then math.sin(t * 90) * 0.2 else 0
					local base = manos:Lerp(donde, vuela) + ARRIBA * (arriba * (1 - vuela) + 13 * math.sin(vuela * math.pi)) + fondo * tiembla
					local kv = km + (kc - km) * vuela
					local agarra = {}
					for i, lado in { 1, -1 } do -- los postes de adelante, a media altura
						agarra[i] = base + cintura.RightVector * lado * 5.3 * kv - fondo * 4.4 * kv + ARRIBA * 7.5 * kv
					end
					suyo.poner({
						cintura = cintura, k = k * (1 + respira),
						brazo = 25 + 130 * alza - 90 * suelta, abre = 34 - 20 * alza,
						mano = 70 + 100 * alza, junta = 15 - 10 * alza,
						suelta = rompe, agarra = agarra, cuanto = suave((t - 0.5) / 0.22) * (1 - 0.3 * luz) * (1 - suelta),
					})
					local hincha = if t > REVIENTA then 1 + 0.5 * rompe else 1
					local mide = if t < 0.42 or t > REVIENTA + 0.12 then 0.01 else kv * hincha
					Vfx.colocar(celda, CFrame.lookAlong(base, -mira), Vector3.one * mide)
					for i, x in cuelga do -- cuelga de eslabones, hasta que toca el piso
						local ke = if t < 0.42 or t > PEGA + 0.12 then 0.01 else kv
						Vfx.colocar(x, CFrame.new(base + ARRIBA * (11.25 * kv + (i - 0.3) * 1.45 * kv)) * A(math.pi / 2, if i % 2 == 0 then math.pi / 2 else 0, 0), Vector3.one * ke)
					end
					-- el candado: baja abierto al frente, se cierra y la llave da su cuarto de vuelta
					local llega = suave((t - PEGA - 0.02) / 0.14)
					local kl = if t < PEGA or t > REVIENTA then 0.01 else kc * 0.9 * (if t > CLAC and t < CLAC + 0.08 then 1.12 else 1)
					cierre.poner(donde - mira * 5.6 * kc + ARRIBA * (2.2 * kc + 14 * (1 - llega)), -mira, kl, if t < CLAC then 1 else 0, math.clamp((t - CLAC - 0.03) / (LUZ - CLAC), 0, 1))
				end)
			else
				Dibujo.espera(PEGA - 0.37 * 1.3, function()
					Vfx.dibujo(E.nombre("Clac"), donde + ARRIBA * 10, 28, 1.3, { z = -2, brillo = E.brillo })
				end)
			end
			task.wait(PEGA)
			-- la celda toca el piso: el golpe
			Cine.fogonazo(NOCHE, 0.14, d, s)
			E.huella(s, r, 2.8)
			E.onda(s, r * 1.45, 0.55)
			Vfx.piso("FxAro", s, r * 0.5, r * 1.3, 0.4, ACERO, { brillo = 1.8, alto = 0.56 })
			Vfx.crater(s, r * 0.6, ACERO, HIERRO, 1.1)
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2 + 0.4
				local q = s + V(math.cos(a), 0, math.sin(a)) * r * 0.95
				Vfx.polvo(q, 5, 4)
				Vfx.chispas(q + ARRIBA, ARRIBA + (q - s).Unit, 3, 50, 60, ACERO, d.color2)
			end
			E.bocanadas(s + ARRIBA * 2, ARRIBA, 6, 34, 80, 3, 0.6)
			sonido("golpazo", s, 0.75, 1.3)
			sonido("campanada", s, 0.7, 1)
			sacudir(1, s)
			task.wait(CLAC - PEGA)
			-- ¡clac!
			local frente = donde - mira * 6 * kc + ARRIBA * 4.4 * kc
			truena(frente, -mira, 9, d)
			sonido("choque", s, 1.2, 1.2)
			sonido("chasquido", s, 0.6, 1.2)
			sacudir(0.4, s)
			task.wait(LUZ - CLAC)
			-- la luz carmesí llena la celda por dentro
			Vfx.alumbra(donde + ARRIBA * 8, 44, BRASA, 5, REVIENTA - LUZ + 0.25)
			Vfx.halo(donde + ARRIBA * 8, 22, BRASA, REVIENTA - LUZ + 0.1, 1.6)
			Vfx.pilar(donde, 3, 24, BRASA, ACERO, REVIENTA - LUZ + 0.1)
			sonido("encanto", s, 1.4, 0.8)
			task.wait(REVIENTA - LUZ)
			-- revienta en barrotes y eslabones; el Carcelero se deshace en cadenas
			Cine.fogonazo(BRASA, 0.12, d, s)
			E.golpe(donde + ARRIBA * 9, r * 2, 0.9, 2)
			E.onda(s, r * 1.7, 0.6)
			E.brasas(s + ARRIBA * 3, r, 16, 1.5, BRASA)
			fierros(donde + ARRIBA * 9, 14, r * 1.3, 2.6, 1.1)
			fierros(pie + ARRIBA * 8 * k, 9, 9 * k, 2.2, 1, if mezcla then eco() else yo)
			for i = 1, 3 do
				local a = i * 2.1 + 0.5
				E.toca(i).brote(s + V(math.cos(a), 0, math.sin(a)) * r * 0.7, 11 + d.rework, 0.7, 0.5)
			end
			Vfx.alumbra(s + ARRIBA * 8, 46, BRASA, 3.6, 0.6)
			sonido("golpazo", s, 1, 1.2)
			sonido("cadenas", s, 0.7, 1.3)
			sacudir(0.8, s)
			if d.rework >= 2 then -- despierta: el piso contesta en el otro color
				task.wait(0.14)
				eco().E.onda(s, r * 1.9, 0.6)
				eco().E.muralla(s, d.dir, r * 0.95, 11, 5, 0.8, 0.1)
			end
		end,
	}

	-- Cuarto golpe seguido: el candado se estrella como mazo: losas, fierros y un aro de eslabones
	function Cadenas.cierre(d: Vfx.Datos)
		local c = Vfx.centroDe(d)
		local s = Vfx.suelo(c + d.dir * d.alcance * 0.8)
		task.wait(0.15)
		E.onda(s, 9, 0.45)
		for lado = -1, 1, 2 do
			E.toca(if lado < 0 then 1 else 2).brote(s + V(-d.dir.Z, 0, d.dir.X) * lado * 4 + d.dir * 1.5, 7 + d.rework, 0.6, 0.4)
		end
		fierros(s + ARRIBA * 1.5, 5, 7, 1.1, 0.8)
		if d.rework > 0 then
			eco().E.anillo(s, 11, 0.5)
		end
		E.bocanadas(s + ARRIBA, ARRIBA + d.dir * 0.4, 5, 24, 70, 2.4, 0.5)
		sonido("golpazo", s, 1.2, 0.8)
		sonido("losa", s, 0.9, 0.8)
		sacudir(0.4, s)
	end

	-- Remate: el candado gigante cae abierto sobre el vencido y se cierra de golpe; la llave gira y todo estalla en eslabones
	function Cadenas.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cuando = if ya then 0.4 else 0.5
		local total = cuando + 0.75
		E.sello(s, 3, 10, total + 0.6, 1)
		sonido("cadenas", p, 0.8, 1)
		if Vfx.hay("CandadoCuerpo") then
			local suyo = candado(yo)
			Vfx.alumbra(s + ARRIBA * 9 - dir * 8, 30, BANO, 4, total)
			durante(total, function(f)
				local t = f * total
				if f >= 1 then
					suyo.quitar()
					return
				end
				local cae = math.clamp(t / (cuando - 0.05), 0, 1) ^ 2.2
				local bota = if t > cuando then 0.12 * math.max(0, 1 - (t - cuando) / 0.1) else 0
				local sale = math.clamp((total - t) / 0.08, 0, 1)
				suyo.poner(s + ARRIBA * (3.4 + 34 * (1 - cae)), -dir, 3 * (1 + bota) * math.max(0.02, sale), if t < cuando then 1 else 0, math.clamp((t - cuando - 0.04) / 0.36, 0, 1))
			end)
		else
			Dibujo.espera(math.max(0, cuando - 0.37 * 0.9), function()
				Vfx.dibujo(E.nombre("Clac"), s + ARRIBA * 7, 20, 0.9, { z = 1, brillo = E.brillo })
			end)
		end
		task.wait(cuando)
		Cine.fogonazo(ACERO, 0.1, de, p)
		truena(s + ARRIBA * 7 - dir * 4, -dir, 12, { pos = p, dir = dir, punto = p, largo = 0, color = c1, color2 = c2, radio = 0, alcance = 0, rework = 0, combo = 1 })
		E.onda(s, 13, 0.5)
		E.huella(s, 9, 2.4)
		Vfx.crater(s, 6, ACERO, HIERRO, 1)
		sonido("choque", s, 1, 1.3)
		sonido("chasquido", s, 0.6, 1.2)
		sacudir(0.6, s)
		task.wait(0.42)
		Vfx.piso("FxSelloCadenas", s + ARRIBA * 0.9, 5, 11, 1.6, ACERO, { entra = 0.08, brillo = 2.6, alfa = { 0, 0, 0, 0.3, 1 }, alto = 1.2 }) -- el sello, en acero: en el piso nada va rojo
		Vfx.alumbra(s + ARRIBA * 6, 36, BRASA, 4, 0.5)
		task.wait(0.3)
		E.golpe(s + ARRIBA * 6, 22, 0.8, 2)
		E.onda(s, 17, 0.6)
		E.muralla(s, dir, 10, 10, 5, 0.8, 0.1)
		E.brasas(s + ARRIBA * 2, 10, 12, 1.4, c2)
		fierros(s + ARRIBA * 6, 12, 14, 2.2, 1.1)
		Vfx.chispas(s + ARRIBA * 5, ARRIBA, 10, 60, 80, BRASA, c2)
		sonido("golpazo", s, 0.9, 1.3)
		sonido("cadenas", s, 0.7, 1.2)
		sacudir(0.8, s)
	end

	Cadenas.estampas = E
	return Cadenas
end
