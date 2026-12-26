--!strict
-- Los dibujos grandes a todo color de cada familia (EstFuegoEstalla, EstHieloEstalla…), puestos siempre con la misma medida y el mismo
-- ritmo para que las catorce peguen igual de claro. Cada familia pide su juego aquí y lo combina en Poderes/<Familia>.
--   Estalla  el reventón            Brota  lo que sale del piso       Tajo   la media luna del golpe    Onda  el aro que corre por el piso
--   Aura     lo que envuelve        Bola   lo que vuela               Queda  lo que se queda un rato    Sello el círculo del piso
--   Huella   el piso marcado        Bocanada, Estela  copos sueltos (éstos son partículas)
-- Aparte, cada una tiene su figura (el fénix, el ciervo de escarcha…): sale en el ataque más fuerte o en el remate.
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
local Estampas = {}
function Estampas.de(familia: string, trato: Trato)
	local luz, hondo, sube, brillo = trato.luz, trato.hondo, trato.sube or 7, trato.brillo or 1.25
	Vfx.brillos[familia] = brillo
	local function giro(): number
		return if trato.derecho then 0 else azar:NextInteger(0, 3) * 90
	end
	local function voltea(): boolean
		return azar:NextNumber() < 0.5
	end
	local E = {}
	-- Copos que salen soplados, se hinchan y se apagan solos. `z`: menos de 0 = pasan por detrás de los dibujos.
	local function copos(pos: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, t: number, z: number)
		Vfx.motas(`Est{familia}Bocanada`, Vfx.hacia(pos, dir), { n = n, color = BLANCO, tam = { tam * 0.75, tam, tam * 1.1 }, vida = { t * 0.65, t }, vel = { fuerza * 0.35, fuerza }, abre = abre, freno = 3.2, sube = sube, giro = { -30, 30 }, alfa = { 0 }, brillo = brillo * 1.04, suma = 0, z = z })
	end
	function E.bocanadas(pos: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, t: number)
		copos(pos, dir, n, fuerza, abre, tam, t, 0)
	end
	-- Cuadritos encendidos que flotan regados por ahí.
	function E.brasas(pos: Vector3, radio: number, n: number, t: number, color: Color3?)
		Vfx.motas("FxCuadritos", CFrame.new(pos), { n = n, color = hondo, color2 = color or trato.vivo, area = V(radio, 1, radio), tam = { 1, 0.8, 0 }, vida = { t * 0.5, t }, vel = { 4, 16 }, abre = 35, sube = math.max(2, sube), freno = 0.6, brillo = 2.1, suma = 0.6, giro = { 0, 90 }, gira = { -120, 120 } })
	end
	-- El reventón solo, en el aire. `z`: qué tanto se viene hacia la cámara.
	function E.golpe(pos: Vector3, tam: number, t: number, z: number?)
		Vfx.dibujo(`Est{trato.revienta or familia}Estalla`, pos, tam, t, { z = z or 0.6, giro = giro(), espejo = voltea(), brillo = brillo })
	end
	-- Lo que sale de golpe del piso. `parte`: qué tanto de la pantalla puede ocupar si queda cerca de la cámara.
	function E.brote(pos: Vector3, alto: number, t: number, parte: number)
		local s = Vfx.suelo(pos)
		Vfx.halo(s + ARRIBA * alto * 0.4, alto * 1.1, luz, t * 0.6, 1)
		Vfx.dibujo(`Est{familia}Brota`, s + ARRIBA * 0.4, alto, t, { pie = true, cabe = parte, espejo = voltea(), brillo = brillo })
	end
	function E.columna(pos: Vector3, alto: number, t: number)
		E.brote(pos, alto, t, 0.55)
	end
	-- Lo que se queda vivo un rato, regado.
	function E.quedan(s: Vector3, radio: number, n: number, t: number)
		local a0 = azar:NextNumber(0, 6)
		for i = 1, n do
			local a, r = a0 + i / n * math.pi * 2, radio * azar:NextNumber(0.45, 0.95)
			task.delay(azar:NextNumber(0, 0.25), function()
				Vfx.dibujo(`Est{familia}Queda`, s + V(math.cos(a) * r, 0.4, math.sin(a) * r), azar:NextNumber(3.6, 6), t * azar:NextNumber(0.7, 1), { pie = true, crece = { 0.4, 1, 1, 0.9, 0.2 }, espejo = i % 2 == 0, brillo = brillo })
			end)
		end
	end
	-- El piso marcado y el círculo que se enciende: los dos van debajo de los avisos rojos, que nunca se tapan.
	function E.huella(s: Vector3, radio: number, t: number)
		Vfx.piso(`Est{familia}Huella`, s, radio * 0.5, radio, t, BLANCO, { entra = 0.12, brillo = brillo, suma = 0, alfa = { 0, 0, 0, 0, 0.25, 1 }, giro = azar:NextNumber(0, 6), alto = 0.3 })
	end
	function E.sello(s: Vector3, r0: number, r1: number, t: number, gira: number)
		Vfx.piso(`Est{familia}Sello`, s, r0, r1, t, BLANCO, { entra = 0.2, gira = gira, brillo = brillo, suma = 0, alfa = { 0, 0, 0, 0, 0.2, 1 }, alto = 0.36 })
	end
	-- El aro que corre por el piso hasta `radio`.
	function E.onda(s: Vector3, radio: number, t: number)
		Vfx.tendida(`Est{familia}Onda`, s, radio, t, { brillo = brillo })
	end
	-- La media luna del golpe: barre por enfrente, y el cuerpo se ve por el hueco. `lado` 1 o -1 (Vfx.otroLado); `ladeo` en grados.
	-- `que`: otro dibujo de golpe que tenga la familia (Tajo2…).
	function E.tajo(d: Vfx.Datos, lado: number, radio: number, ladeo: number, t: number, que: string?)
		Vfx.dibujo(`Est{familia}{que or "Tajo"}`, Vfx.centroDe(d) + ARRIBA * radio * 0.24, radio * 2.8, t, { z = 2.4, giro = -ladeo * lado, espejo = lado > 0, brillo = brillo * 0.96 })
	end
	-- Lo que envuelve a quien ataca mientras junta fuerza: va detrás de él.
	function E.aura(d: Vfx.Datos, tam: number, t: number)
		Vfx.dibujo(`Est{familia}Aura`, d.pos, tam, t, { z = -1.2, crece = { 0.3, 1, 1.05, 1.05, 1, 0.45 }, pie = true, brillo = brillo, sigue = function()
			return Vfx.centroDe(d) - ARRIBA * 3.2
		end })
	end
	-- El golpe grande en el piso: resplandor, reventón, aro, copos y la marca que deja.
	function E.estalla(s: Vector3, radio: number, c1: Color3, c2: Color3, t: number?)
		local dura = t or 0.95
		local p = s + ARRIBA * radio * 0.68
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
		local lugar, mide = Vfx.encuadra(s, alto * cubre)
		mide /= cubre
		o.pie, o.brillo = true, o.brillo or brillo
		Vfx.motas("FxHalo", CFrame.new(lugar + ARRIBA * mide * 0.5), { n = 1, color = luz, tam = { mide, mide * 1.9, mide * 1.7 }, vida = { t * 0.7 }, alfa = { 0.3, 0.45, 1 }, brillo = 1, suma = 1, z = -4 }) -- resplandor, por detrás
		Vfx.dibujo(`Est{familia}{sufijo}`, lugar, mide, t, o)
		return lugar, mide
	end
	-- Lo que vuela: el dibujo sigue a `p` y deja su cola de copos. Devuelve cómo quitarlo.
	function E.vuela(p: BasePart, mide: number, cada: number, apunta: boolean?): () -> ()
		Vfx.prende(p, CFrame.new(0, 0, mide * 0.2), `Est{familia}Estela`, { cada = cada, color = BLANCO, tam = { mide * 0.62, mide * 0.7, mide * 0.5 }, vida = { 0.2, 0.42 }, vel = { 0, 4 }, abre = 180, giro = { 0, 360 }, alfa = { 0 }, brillo = brillo * 1.04, suma = 0, z = -1 })
		return Vfx.dibujo(`Est{familia}Bola`, p.Position, mide, 6, { veces = 20, z = 0.8, cabe = 0.5, brillo = brillo, cae = if apunta then p.CFrame.LookVector else nil, sigue = function()
			return p.Position
		end })
	end
	return E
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
