--!strict
-- Los dibujos grandes a todo color de cada familia (EstFuegoEstalla, EstHieloEstalla…), puestos siempre con la misma medida y el mismo
-- ritmo para que las catorce peguen igual de claro. Cada familia pide su juego aquí y lo combina en Poderes/<Familia>.
--   Estalla  el reventón            Brota  lo que sale del piso       Tajo   la media luna del golpe    Onda  el aro que corre por el piso
--   Aura     lo que envuelve        Bola   lo que vuela               Queda  lo que se queda un rato    Sello el círculo del piso
--   Huella   el piso marcado        Bocanada, Estela  copos sueltos (éstos son partículas)
-- Aparte, cada una tiene su figura (el fénix, el ciervo de escarcha…): sale en el ataque más fuerte o en el remate.
-- Y todo eso, en dos colores: el de siempre (EstFuegoEstalla) y el del Rework II (EstFuego2Estalla, que pinta modelos/despierta.py). El
-- segundo sólo se pide cuando alguien trae la reliquia despierta; mientras llega se usa el de siempre.
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))

local azar = Dibujo.azar
local V = Vector3.new
local ARRIBA, BLANCO = Vector3.new(0, 1, 0), Color3.new(1, 1, 1)

export type Trato = {
	luz: Color3, -- el resplandor que la rodea
	vivo: Color3, -- sus chispas nacen de `vivo`…
	hondo: Color3, -- …y se apagan en `hondo`
	sube: number?, -- hacia dónde se van sus copos (def 7; menos de 0 = caen)
	derecho: boolean?, -- su reventón tiene arriba y abajo: no se voltea
	brillo: number?, -- qué tan encendidos van sus dibujos (def 1.25); los de colores claros, 1: si no, se queman de blanco
	revienta: string?, -- si su reventón es el de otra familia (el Guardián: todo lo de las runas, menos eso)
}
type Reventon = {
	dibuja: (pos: Vector3, tam: number, t: number, z: number, cabe: number) -> (),
	pos: Vector3, cuando: number, -- el último que trajo un ataque
	pos2: Vector3, cuando2: number, -- el último sobre alguien golpeado
}
local reventones: { [string]: Reventon } = {}
local juegos: { [string]: any } = {} -- el juego de cada familia; el del segundo color, con un 2 al final

-- Lo que revienta sobre tu propio cuerpo queda junto a tu cámara: ahí ocupa cuando mucho media pantalla, y menos si está más cerca de ella
-- que tú. (Lo que lanzas cae más lejos: igual que siempre.)
local function desahogo(pos: Vector3): number
	local tu, cam = Dibujo.tuCuerpo(), workspace.CurrentCamera
	if not tu or not cam then
		return 1
	end
	local ojo = cam.CFrame.Position
	local encima = math.max(0.52, 0.52 + (V(pos.X - tu.X, 0, pos.Z - tu.Z).Magnitude - 5) * 0.035)
	local cerca = (pos - ojo).Magnitude / math.max(1, (tu - ojo).Magnitude) -- 1 = tan lejos de la cámara como tú
	return math.clamp(math.min(encima, 0.36 + (cerca - 0.6) * 1.6), 0.36, 1)
end

local Estampas = {}
-- `otro`: con su segundo color. `mezcla`: con los de siempre, pero de lo que va en fila uno sí y uno no salen en el segundo (el Rework I).
function Estampas.de(familia: string, trato: Trato, otro: boolean?, mezcla: boolean?)
	local luz, hondo, sube, brillo = trato.luz, trato.hondo, trato.sube or 7, trato.brillo or 1.25
	local suya = if otro then familia .. "2" else familia
	Vfx.brillos[suya] = brillo
	-- Cómo se llama uno de sus dibujos.
	local function nombre(que: string): string
		if otro then
			local n = `Est{suya}{que}`
			if Vfx.llego(n) then
				return n
			end
		end
		return if que == "Estalla" and trato.revienta then `Est{trato.revienta}Estalla` else `Est{familia}{que}`
	end
	local function giro(): number
		return if trato.derecho then 0 else azar:NextInteger(0, 3) * 90
	end
	local function voltea(): boolean
		return azar:NextNumber() < 0.5
	end
	local cede = otro ~= nil -- lo que tiende un jugador se aclara donde un enemigo avisa que va a pegar; lo de los jefes, no
	local E = { nombre = nombre, brillo = brillo, luz = luz, vivo = trato.vivo, hondo = hondo }
	if not mezcla then
		juegos[suya] = juegos[suya] or E -- el de los jugadores, que se arma primero; los jefes piden el suyo aparte
	end
	-- A cuál de los dos juegos le toca dibujar el número `i` de una fila.
	function E.toca(i: number): any
		return if mezcla and i % 2 == 0 then juegos[familia .. "2"] else E
	end
	-- Los nombres de sus dibujos, para pedirlos.
	function E.dibujos(...: string): { string }
		local r = {}
		for _, que in { ... } do
			table.insert(r, `Est{if que == "Estalla" and trato.revienta and not otro then trato.revienta else suya}{que}`)
		end
		return r
	end
	-- Copos que salen soplados, se hinchan y se apagan solos. `z`: menos de 0 = pasan por detrás de los dibujos.
	local function copos(pos: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, t: number, z: number)
		local cam = workspace.CurrentCamera
		if cam and (pos - cam.CFrame.Position).Magnitude < 18 then -- uno que viniera hacia tu cámara llenaría la pantalla: salen para el otro lado
			local va = dir + cam.CFrame.LookVector * V(1.2, 0, 1.2)
			dir, abre = if va.Magnitude > 0.1 then va.Unit else ARRIBA, math.min(abre, 50)
		end
		Vfx.motas(nombre("Bocanada"), Vfx.hacia(pos, dir), { n = n, color = BLANCO, tam = Vfx.apenas(pos, { tam * 0.75, tam, tam * 1.1 }, 0.2), vida = { t * 0.65, t }, vel = { fuerza * 0.35, fuerza }, abre = abre, freno = 3.2, sube = sube, giro = { -30, 30 }, alfa = { 0 }, brillo = brillo * 1.04, suma = 0, z = z })
	end
	function E.bocanadas(pos: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, t: number)
		copos(pos, dir, n, fuerza, abre, tam, t, 0)
	end
	-- Cuadritos encendidos que flotan regados por ahí.
	function E.brasas(pos: Vector3, radio: number, n: number, t: number, color: Color3?)
		Vfx.motas("FxCuadritos", CFrame.new(pos), { n = n, color = hondo, color2 = color or trato.vivo, area = V(radio, 1, radio), tam = { 1, 0.8, 0 }, vida = { t * 0.5, t }, vel = { 4, 16 }, abre = 35, sube = math.max(2, sube), freno = 0.6, brillo = 2.1, suma = 0.6, giro = { 0, 90 }, gira = { -120, 120 } })
	end
	-- El reventón solo, en el aire. `z`: qué tanto se viene hacia la cámara.
	local function revienta(pos: Vector3, tam: number, t: number, z: number, cabe: number)
		Vfx.dibujo(nombre("Estalla"), pos, tam, t, { z = z, cabe = cabe, giro = giro(), espejo = voltea(), brillo = brillo })
	end
	local mio: Reventon = reventones[suya] or { dibuja = revienta, pos = Vector3.zero, cuando = 0, pos2 = Vector3.zero, cuando2 = 0 }
	reventones[suya] = mio -- uno por familia y color, lo use quien lo use: así ninguno revienta dos veces en el mismo lugar
	function E.golpe(pos: Vector3, tam: number, t: number, z: number?)
		mio.pos, mio.cuando = pos, os.clock()
		revienta(pos, tam, t, z or 0.6, desahogo(pos))
	end
	-- Lo que sale de golpe del piso. `parte`: qué tanto de la pantalla puede ocupar si queda cerca de la cámara.
	function E.brote(pos: Vector3, alto: number, t: number, parte: number)
		local s = Vfx.suelo(pos)
		Vfx.halo(s + ARRIBA * alto * 0.4, alto * 1.1, luz, t * 0.6, 1)
		Vfx.dibujo(nombre("Brota"), s + ARRIBA * 0.4, alto, t, { pie = true, cabe = parte, espejo = voltea(), brillo = brillo })
	end
	function E.columna(pos: Vector3, alto: number, t: number)
		E.brote(pos, alto, t, 0.55)
	end
	-- Un reguero de brotes que corre por el piso de `a` a `b` en `t` segundos, cada vez más altos.
	function E.camino(a: Vector3, b: Vector3, t: number, alto: number)
		local va = V(b.X - a.X, 0, b.Z - a.Z)
		local n = math.clamp(math.floor(va.Magnitude / 4.5), 1, 9)
		local costado = if va.Magnitude > 0.1 then V(-va.Z, 0, va.X).Unit else V(1, 0, 0)
		for i = 1, n do
			local f, x = i / (n + 1), E.toca(i)
			Dibujo.espera(f * t, function()
				local s = Vfx.suelo(a + va * f + costado * (if i % 2 == 0 then 1.6 else -1.6))
				Vfx.dibujo(x.nombre("Brota"), s + ARRIBA * 0.3, alto * (0.55 + 0.45 * f), 0.75, { pie = true, cabe = 0.3, espejo = i % 2 == 0, brillo = x.brillo })
				Vfx.piso(x.nombre("Huella"), s, 2, 4.2, 1.6, BLANCO, { entra = 0.1, brillo = x.brillo, suma = 0, alfa = { 0, 0, 0, 0.3, 1 }, giro = i * 1.3, alto = 0.3, cede = cede })
			end)
		end
	end
	-- El pasillo: dos hileras de brotes que corren por los lados desde quien ataca hasta `b`. Enmarcan la escena y dejan libre el centro,
	-- que es donde está el blanco.
	function E.pasillo(a: Vector3, b: Vector3, t: number, alto: number, dura: number)
		local va = V(b.X - a.X, 0, b.Z - a.Z)
		local largo = va.Magnitude
		if largo < 8 then
			return -- pegado a quien ataca no hay camino que marcar
		end
		local n = math.clamp(math.floor(largo / 7), 2, 4)
		local dir = va.Unit
		local costado = V(-dir.Z, 0, dir.X)
		for i = 1, n do
			local f = (i - 0.35) / n
			Dibujo.espera(f * t, function()
				for lado = -1, 1, 2 do
					local s = Vfx.suelo(a + dir * (largo * f) + costado * lado * (10 + 7 * f + azar:NextNumber(-1, 1)))
					E.toca(if lado < 0 then i else i + 1).brote(s, alto * (0.6 + 0.4 * f) * azar:NextNumber(0.9, 1.1), dura - f * t * 0.5, 0.4)
				end
			end)
		end
	end
	-- La muralla de atrás: media rueda de brotes al fondo de `s`, más altos en medio. `dir`: hacia dónde ve quien ataca.
	function E.muralla(s: Vector3, dir: Vector3, radio: number, alto: number, n: number, t: number, tarda: number?)
		local base = math.atan2(dir.Z, dir.X)
		for i = 1, n do
			local k = (i - (n + 1) / 2) / ((n + 1) / 2)
			Dibujo.espera(math.abs(k) * (tarda or 0.35), function()
				local a = base + k * 1.75
				E.toca(i).brote(s + V(math.cos(a), 0, math.sin(a)) * radio, alto * (1 - math.abs(k) * 0.4) * azar:NextNumber(0.88, 1.12), t, 0.7)
			end)
		end
	end
	-- Lo que se queda vivo un rato, regado.
	function E.quedan(s: Vector3, radio: number, n: number, t: number)
		local a0 = azar:NextNumber(0, 6)
		for i = 1, n do
			local x = E.toca(i)
			local a, r = a0 + i / n * math.pi * 2, radio * azar:NextNumber(0.45, 0.95)
			task.delay(azar:NextNumber(0, 0.25), function()
				Vfx.dibujo(x.nombre("Queda"), Vfx.suelo(s + V(math.cos(a) * r, 0, math.sin(a) * r)) + ARRIBA * 0.4, azar:NextNumber(3.6, 6), t * azar:NextNumber(0.7, 1), { pie = true, crece = { 0.4, 1, 1, 0.9, 0.2 }, espejo = i % 2 == 0, brillo = x.brillo })
			end)
		end
	end
	-- El piso marcado y el círculo que se enciende: los dos van debajo de los avisos rojos, que nunca se tapan (y se aclaran si hay uno).
	function E.huella(s: Vector3, radio: number, t: number)
		Vfx.piso(nombre("Huella"), s, radio * 0.5, radio, t, BLANCO, { entra = 0.12, brillo = brillo, suma = 0, alfa = { 0, 0, 0, 0, 0.25, 1 }, giro = azar:NextNumber(0, 6), alto = 0.3, cede = cede })
	end
	function E.sello(s: Vector3, r0: number, r1: number, t: number, gira: number)
		Vfx.piso(nombre("Sello"), s, r0, r1, t, BLANCO, { entra = 0.2, gira = gira, brillo = brillo, suma = 0, alfa = { 0, 0, 0, 0, 0.2, 1 }, alto = 0.36, cede = cede })
	end
	-- El aro que corre por el piso hasta `radio`.
	function E.onda(s: Vector3, radio: number, t: number)
		Vfx.tendida(nombre("Onda"), s, radio, t, { brillo = brillo, cede = cede })
	end
	-- La misma onda, ya abierta: para sumarse a otra sin taparle lo de en medio.
	function E.anillo(s: Vector3, radio: number, t: number)
		Vfx.tendida(nombre("Onda"), s, radio, t, { brillo = brillo, salta = 3, cede = cede })
	end
	-- La media luna del golpe: barre por enfrente, y el cuerpo se ve por el hueco. `lado` 1 o -1 (Vfx.otroLado); `ladeo` en grados.
	-- `que`: otro dibujo de golpe que tenga la familia (Tajo2…).
	function E.tajo(d: Vfx.Datos, lado: number, radio: number, ladeo: number, t: number, que: string?)
		Vfx.dibujo(nombre(que or "Tajo"), Vfx.centroDe(d) + ARRIBA * radio * 0.24, radio * 2.8, t, { z = 2.4, giro = -ladeo * lado, espejo = lado > 0, brillo = brillo * 0.96 })
	end
	-- El gesto al soltar el golpe básico: la media luna de la familia, cada golpe del combo de otro lado (el tercero de arriba abajo, el cuarto
	-- las dos). `radio` def 6.
	function E.gesto(d: Vfx.Datos, radio: number?, t: number?)
		local r, dura = (radio or 6) + d.rework * 0.4, t or 0.3
		if d.combo == 4 then
			E.tajo(d, 1, r + 0.5, 15, dura)
			E.tajo(d, -1, r + 0.5, 15, dura)
		else
			E.tajo(d, Vfx.otroLado(d), r, if d.combo == 3 then 80 else 15, dura)
		end
	end
	-- El cuarto golpe seguido pega más fuerte: se apunta cuando sale (`sale`) y se recuerda hasta que revienta (`fuerte`: cuántas veces más grande).
	local cuarto = 0
	function E.sale(combo: number?)
		if combo == 4 then
			cuarto = os.clock()
		end
	end
	function E.fuerte(): number
		return if os.clock() - cuarto < 1.6 then 1.4 else 1
	end
	-- Lo que envuelve a quien ataca mientras junta fuerza: va detrás de él.
	function E.aura(d: Vfx.Datos, tam: number, t: number)
		Vfx.dibujo(nombre("Aura"), d.pos, tam, t, { z = -1.2, crece = { 0.3, 1, 1.05, 1.05, 1, 0.45 }, pie = true, brillo = brillo, sigue = function()
			return Vfx.centroDe(d) - ARRIBA * 3.2
		end })
	end
	-- El golpe grande en el piso: resplandor, reventón, aro, copos y la marca que deja.
	function E.estalla(s: Vector3, radio: number, c1: Color3, c2: Color3, t: number?)
		local dura = t or 0.95
		local p = V(s.X, math.max(s.Y, Vfx.suelo(s).Y), s.Z) + ARRIBA * radio * 0.68
		Vfx.halo(p, radio * 4.4, luz, dura * 0.7, 1.5)
		E.golpe(p, radio * 2.45, dura, radio * 0.45)
		E.huella(s, radio * 0.95, 2.6)
		E.onda(s, radio * 1.5, 0.6)
		Vfx.piso("FxAro", s, radio * 0.35, radio * 1.45, 0.42, c1, { brillo = 1.8, alto = 0.56 })
		copos(p - ARRIBA * radio * 0.3, ARRIBA, 7, radio * 4.2, 82, radio * 0.62, 0.95, if trato.derecho then -radio * 1.2 else 0) -- si tiene cara, no se la tapan
		E.brasas(s + ARRIBA * 2, radio * 1.5, 18, 1.6, c2)
	end
	-- La figura de la familia, de pie en `s`, tan grande como quepa en la pantalla (hasta `alto`). Devuelve dónde quedó y cuánto mide.
	function E.figura(sufijo: string, s: Vector3, alto: number, t: number, op: Vfx.Estampa?): (Vector3, number)
		local o: Vfx.Estampa = if op then table.clone(op) else {}
		local cubre = o.cubre or 1
		local lugar, mide = Vfx.encuadra(Vfx.suelo(s), alto * cubre)
		mide /= cubre
		o.pie, o.brillo = true, o.brillo or brillo
		Vfx.motas("FxHalo", CFrame.new(lugar + ARRIBA * mide * 0.5), { n = 1, color = luz, tam = { mide, mide * 1.9, mide * 1.7 }, vida = { t * 0.7 }, alfa = { 0.3, 0.45, 1 }, brillo = 1, suma = 1, z = -4 }) -- resplandor, por detrás
		Vfx.dibujo(nombre(sufijo), lugar, mide, t, o)
		return lugar, mide
	end
	-- Lo que vuela: el dibujo sigue a `p` y deja su cola de copos. Devuelve cómo quitarlo.
	function E.vuela(p: BasePart, tam: number, cada: number, apunta: boolean?): () -> ()
		local mide = tam * Vfx.talla
		Vfx.prende(p, CFrame.new(0, 0, mide * 0.2), nombre("Estela"), { cada = cada, color = BLANCO, tam = { mide * 0.62, mide * 0.7, mide * 0.5 }, vida = { 0.2, 0.42 }, vel = { 0, 4 }, abre = 180, giro = { 0, 360 }, alfa = { 0 }, brillo = brillo * 1.04, suma = 0, z = -1 })
		return Vfx.dibujo(nombre("Bola"), p.Position, mide, 6, { veces = 20, z = 0.8, cabe = 0.5 * Vfx.talla, brillo = brillo, cae = if apunta then p.CFrame.LookVector else nil, sigue = function()
			return p.Position
		end })
	end
	return E
end
export type Juego = typeof(Estampas.de("", { luz = Color3.new(), vivo = Color3.new(), hondo = Color3.new() }))
-- El otro juego de esa familia: si `otro`, el de siempre; si no, el del segundo color. Para lo que se suma al ataque despierto, que va en
-- el color que el ataque no lleva.
function Estampas.eco(familia: string, otro: boolean): Juego
	return juegos[if otro then familia else familia .. "2"]
end
-- Lo que se ve de un proyectil no va montado en el cuerpo que mueve el juego (iría escondido detrás de quien lo lanza): sale por fuera, a un
-- lado o por arriba según el golpe del combo, hace su curva y se le junta a los pocos pasos. Devuelve la guía, cómo llevarla y cómo soltarla.
function Estampas.guia(p: BasePart, combo: number): (BasePart, (cf: CFrame, avance: number) -> CFrame, () -> ())
	local g = p:Clone()
	g:ClearAllChildren()
	g.Parent = p.Parent
	local fuera = if combo == 3 then V(0, 1, 0) elseif combo % 2 == 1 then V(1, 0.3, 0) else V(-1, 0.3, 0)
	local x = 0
	return g, function(cf: CFrame, avance: number): CFrame
		x += avance
		local f = x / 5
		local r = cf * CFrame.new(fuera * 4.4 * f * math.exp(1 - f))
		g.CFrame = r
		return r
	end, function()
		for _, e in g:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false
			end
		end
		task.delay(0.8, g.Destroy, g)
	end
end
-- El reventón sobre quien recibe el golpe: así todo lo que conecta se ve. No sale si el ataque ya trajo el suyo ahí mismo, ni hay más de
-- cinco a la vez. Devuelve false si no se pudo: quien llama pone entonces su chispa de siempre.
local puestos = 0
function Estampas.conecta(familia: string, pos: Vector3, tam: number, t: number, z: number, otro: boolean?): boolean
	local x, ahora = reventones[if otro then familia .. "2" else familia], os.clock()
	if not x then
		return false
	elseif (ahora - x.cuando < 0.2 and (x.pos - pos).Magnitude < 10) or (ahora - x.cuando2 < 0.12 and (x.pos2 - pos).Magnitude < 4) then
		return true
	elseif puestos >= 5 then
		return false
	end
	puestos += 1
	task.delay(t, function()
		puestos -= 1
	end)
	x.pos2, x.cuando2 = pos, ahora
	x.dibuja(pos, tam, t, z, 0.42)
	return true
end
-- Los nombres de los dibujos de una familia, para pedirlos: dibujos("Fuego", "Estalla", "Tajo").
function Estampas.dibujos(familia: string, ...: string): { string }
	local r = {}
	for _, sufijo in { ... } do
		table.insert(r, `Est{familia}{sufijo}`)
	end
	return r
end
return Estampas
