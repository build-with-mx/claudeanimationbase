--!strict
-- Jade: los efectos del Dragón. Cristales que brotan en fila y truenan, su aliento, el filo que sale volando de sus garras, los dragones
-- de luz, las plumas, la columna de su perla y el toque de las campanas. `tono`: "JADE" (en calma) o "DRAGON" (enfurecido, violeta).
-- Aquí sólo se dibuja: lo que pega lo cuenta el servidor (server/Jefes/JefeDragon) con estas mismas medidas y tiempos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Formas = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Formas"))
local Dibujo = require(script.Parent.Dibujo)
local Vfx = require(script.Parent.Vfx)
local Pixel = require(script.Parent.Pixel)
local Paisaje = require(script.Parent.Paisaje)

local Jade = {}
Jade.usa = {
	kits = { "PoderJade", "Golpe", "PoderFenix" },
	dibujos = { "FxCintaEnergia", "FxLlamarada", "FxCuadritos", "FxOndas", "FxHalo", "FxBrillo", "FxRaya", "FxHumo", "FxAro" },
} :: Vfx.Pedido
-- Sus estampas, en jade y en violeta.
for _, que in { "Espiritu", "EspirituF", "Llama", "Arde", "Charco", "Carga", "Astillas", "Zarpa", "Garra", "Losas", "Pisa", "Rafaga", "Pluma", "Perla", "Columna", "Ruge", "Tane" } do
	table.insert(Jade.usa.dibujos :: { string }, "EstJade" .. que)
	table.insert(Jade.usa.dibujos :: { string }, "EstJadeV" .. que)
end
table.insert(Jade.usa.dibujos :: { string }, "EstJadeSombra")

export type Soplo = { poner: (boca: Vector3, hasta: Vector3) -> (), quitar: () -> () }
export type Carga = { poner: (pos: Vector3, f: number) -> (), quitar: () -> () }
export type Sombra = { poner: (pos: Vector3, medio: number, claro: number) -> (), quitar: () -> () }

local V, A = Vector3.new, CFrame.Angles
local PISO = 0.42
local ARRIBA = Vector3.new(0, 1, 0)
local azar = Dibujo.azar
local BRILLO = 1.15 -- las estampas, un poco encendidas: es fuego

-- El nombre de la estampa en su tono: jade en calma, violeta enfurecido.
local function est(que: string, tono: string?): string
	return (if tono == "DRAGON" then "EstJadeV" else "EstJade") .. que
end
local function derecha(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
-- Lo que va en camino (dragones de luz, filos, plumas): si lo cortan a medio ataque, se deshace.
local enCamino: { [number]: () -> Vector3? } = {}
local turno = 0
local function apunta(deshace: () -> Vector3?): number
	turno += 1
	enCamino[turno] = deshace
	return turno
end
local function ojo(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else V(0, 20, 0)
end
-- Una luz que se lleva de un lado a otro (alumbra el piso bajo lo que vuela o arde).
local function farol(color: Color3, rango: number, brillo: number): (BasePart, PointLight)
	local p = Dibujo.parte(Enum.PartType.Ball, Vector3.one * 0.2, CFrame.new(0, 4000, 0), color, Enum.Material.Neon, 1)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, rango, brillo, false
	l.Parent = p
	return p, l
end

-- ===== Lo que pide su guion (client/Jefes/JefeDragon) =====
-- Lo que se mueve con él se lleva cuadro a cuadro con `poner` y se acaba con `quitar`; lo demás se borra solo.
-- El chorro de su aliento, de la boca al punto del piso donde pega.
function Jade.soplo(tono: string): Soplo
	local c = Pixel.tono(tono)
	local boca, hasta = V(0, 4000, 0), V(0, 3990, 0)
	local luz = farol(c[2], 30, 2.4)
	-- El chorro: llamaradas que viajan una tras otra de la boca al piso, encimadas. (Un solo dibujo estirado a 40 studs sale en bloques gordos.)
	local LLAMAS, VIAJE = 7, 0.5
	local corre = 0
	local apagan: { () -> () } = {}
	for i = 1, LLAMAS do
		table.insert(apagan, Vfx.dibujo(est("Llama", tono), boca, 4, 60, {
			z = if i % 2 == 0 then 0.4 else 0.7, brillo = 1, veces = 16, cabe = 0.95,
			color = if i % 2 == 0 then Color3.new(0.74, 0.74, 0.82) else nil, -- una sí y una no, más honda: se lee el volumen
			lleva = function()
				local f = (corre / VIAJE + i / LLAMAS) % 1
				local p = boca:Lerp(hasta, f)
				local rumbo = hasta - boca
				if (p - ojo()).Magnitude < 9 or rumbo.Magnitude < 0.5 then -- pegada a la cámara taparía todo
					return V(0, 4000, 0), 1, ARRIBA * -1
				end
				return p, 3.5 + 9 * f ^ 0.8, rumbo.Unit
			end,
		}))
	end
	table.insert(apagan, Vfx.dibujo(est("Carga", tono), boca, 6, 60, { z = 1.2, brillo = BRILLO, veces = 16, cabe = 0.8, lleva = function()
		return boca, 6, ARRIBA * -1
	end }))
	table.insert(apagan, Vfx.dibujo(est("Arde", tono), hasta, 15, 60, { pie = true, z = 1, brillo = BRILLO, veces = 16, cabe = 0.9, sigue = function()
		return V(hasta.X, 0.3, hasta.Z)
	end }))
	local function apaga()
		for _, quita in apagan do
			quita()
		end
	end
	local reloj, vivo = 0, true
	Pixel.animar(function(dt)
		if not vivo then
			return false
		end
		reloj += dt
		corre += dt
		luz.CFrame = CFrame.new(hasta + ARRIBA * 3)
		if reloj > 0.09 and hasta.Y < 1000 then -- donde pega: chispas que saltan
			reloj = 0
			Vfx.chispas(hasta + ARRIBA, ARRIBA, 3, 46, 70, c[1], c[2])
		end
		return true
	end)
	return {
		poner = function(de: Vector3, a: Vector3)
			boca, hasta = de, a
		end,
		quitar = function()
			vivo = false
			apaga()
			luz:Destroy()
		end,
	}
end
-- Fuego que se junta en su boca o en su garganta. `f`: de 0 a 1.
function Jade.carga(tono: string): Carga
	local c = Pixel.tono(tono)
	local aqui, mide = V(0, 4000, 0), 1
	local luz, foco = farol(c[2], 18, 0)
	local apaga = Vfx.dibujo(est("Carga", tono), aqui, 1, 60, {
		z = 2, brillo = BRILLO, veces = 16, cabe = 0.8,
		lleva = function()
			return aqui, mide, ARRIBA * -1
		end,
	})
	local reloj = 0
	return {
		poner = function(pos: Vector3, f: number)
			-- crece con `f` y al final late
			aqui, mide = pos, (4 + 12 * f) * (if f > 0.8 then 1 + 0.12 * math.sin(os.clock() * 40) else 1)
			luz.CFrame, foco.Brightness = CFrame.new(pos), 4 * f
			if os.clock() - reloj > 0.16 then
				reloj = os.clock()
				Vfx.junta(pos, 5 + 6 * f, 3, c[1], 0.22)
			end
		end,
		quitar = function()
			apaga()
			luz:Destroy()
		end,
	}
end
-- El aura de la perla cuando anda suelta. `f`: 0 persiguiendo … 1 a punto de descargar.
function Jade.perla(tono: string): Carga
	local c = Pixel.tono(tono)
	local aura = Vfx.cuerpo("PerlaAura", c[2])
	local aqui, mide = V(0, 4000, 0), 10
	local luz = farol(c[2], 22, 2)
	local apaga = Vfx.dibujo(est("Perla", tono), aqui, mide, 60, {
		z = -1.5, brillo = BRILLO, veces = 16, cabe = 0.9,
		lleva = function()
			return aqui, mide, ARRIBA * -1
		end,
	})
	return {
		poner = function(pos: Vector3, f: number)
			aqui, mide = pos, 13 - 3 * f + (if f > 0.85 then math.sin(os.clock() * 36) * 0.8 else 0)
			luz.CFrame = CFrame.new(pos)
			Vfx.colocar(aura, CFrame.new(pos) * A(0, os.clock() * (3 + 9 * f), 0), Vector3.one * (1 - 0.2 * f))
		end,
		quitar = function()
			apaga()
			luz:Destroy()
			Vfx.quita(aura)
		end,
	}
end
-- Su sombra en el piso cuando vuela. `medio`: qué tan grande; `claro`: 0 se ve … 1 no se ve.
function Jade.sombra(): Sombra
	local p: BasePart?, cinta: Beam? = nil, nil
	local antes: Vector3? = nil
	local rumbo = V(0, 0, 1)
	return {
		poner = function(pos: Vector3, medio: number, claro: number)
			local aqui = V(pos.X, 0.46, pos.Z)
			if antes and (aqui - antes).Magnitude > 0.05 then -- mira hacia donde vuela
				rumbo = rumbo:Lerp((aqui - antes).Unit, 0.2)
			end
			antes = aqui
			if not p then -- las alas pasan de lo que pega: lo que pega es el cuerpo
				p, cinta = Vfx.disco("EstJadeSombra", medio * 1.5, Color3.new(1, 1, 1), 1, 0)
			end
			if p and cinta then
				p.CFrame = CFrame.lookAlong(aqui, rumbo)
				cinta.Transparency = NumberSequence.new(0.06 + 0.94 * claro * claro)
			end
		end,
		quitar = function()
			if p then
				p:Destroy()
			end
		end,
	}
end
-- El arañazo: tres medias lunas que siguen a la mano. `lado`: 1 la izquierda, que cruza de su izquierda a su derecha; -1 al revés.
-- `pos` y `dir`: el centro del abanico que pega.
function Jade.zarpa(pos: Vector3, dir: Vector3, lado: number, radio: number, angulo: number, tono: string)
	local c = Pixel.tono(tono)
	local s = V(pos.X, 0, pos.Z)
	-- la marca exacta en el piso, y encima las tres garras
	Vfx.tajo(CFrame.lookAlong(s + ARRIBA * 1.2, dir), radio, lado * angulo / 2, -lado * angulo / 2, 7, c[2], c[3], 0.5, { exacto = true, quema = true, fondo = c[4], brillo = 0.7 })
	local enfrente = dir:Dot(ojo() - s) > 0 -- a quien lo tiene enfrente, la media luna le abre hacia el fondo
	Vfx.dibujo(est("Zarpa", tono), s + dir * radio * 0.5 + ARRIBA * 2, radio * 1.5, 0.28, { z = 0.5, brillo = 1, giro = if enfrente then 180 else 0, espejo = (lado > 0) == enfrente, ritmo = 0.8, cabe = 0.95 })
	Vfx.halo(s + dir * radio * 0.5 + ARRIBA * 5, radio, c[3], 0.3, 1)
	Vfx.chispas(s + dir * radio * 0.7 + ARRIBA * 2, dir, 10, 70, 60, c[1], c[2])
	Dibujo.sonido("tajo", pos, 0.7, 1)
	Dibujo.sacudir(0.3, pos)
end
-- Una pata que pisa: losas rotas, tierra y lumbre. `fuerza`: 0.3 al caminar, 0.7 al pisar para sembrar cristales, 1 al caer del cielo.
function Jade.pisa(pos: Vector3, fuerza: number, tono: string)
	local c = Pixel.tono(tono)
	local s = V(pos.X, 0, pos.Z)
	local radio = 4 + 10 * fuerza
	Vfx.piso(est("Losas", tono), s, radio * 0.6, radio, 0.9 + 1.5 * fuerza, Color3.new(1, 1, 1), { entra = 0.1, brillo = 1, suma = 0, alfa = { 0, 0, 0, 0, 0.25, 1 }, giro = azar:NextNumber(0, 6), alto = 0.3 })
	Vfx.dibujo(est("Pisa", tono), s + ARRIBA * 0.3, 7 + 13 * fuerza, 0.5 + 0.3 * fuerza, { pie = true, z = 1, brillo = 1, cabe = 0.7, espejo = azar:NextNumber() < 0.5 })
	Vfx.polvo(s + ARRIBA, math.floor(3 + 6 * fuerza), radio * 0.8)
	if fuerza >= 0.6 then
		Pixel.losas(s, radio * 0.7, 3.4, 3 * fuerza, Pixel.LOSETA, c[3])
	end
	if fuerza >= 1 then -- cae del cielo: grietas de lumbre y todo tiembla
		Vfx.tendida(est("Tane", tono), s, radio * 2.2, 0.6, { brillo = 1 })
		Vfx.alumbra(s + ARRIBA * 5, 50, c[2], 4, 0.8)
		Vfx.halo(s + ARRIBA * 4, radio * 3, c[3], 0.4, 1.2)
		Vfx.chispas(s + ARRIBA, ARRIBA, 16, 90, 70, c[1], c[2])
	end
	Dibujo.sacudir(0.6 * fuerza, pos)
	Dibujo.sonido("golpazo", pos, 1.2 - 0.4 * fuerza, 0.3 + 0.6 * fuerza)
end
-- La maza clavada en el piso: lo mismo, más picudo, y cristales que truenan alrededor.
function Jade.maza(pos: Vector3, tono: string)
	local c = Pixel.tono(tono)
	local s = V(pos.X, 0, pos.Z)
	Vfx.piso(est("Losas", tono), s, 6, 10, 2, Color3.new(1, 1, 1), { entra = 0.1, brillo = 1, suma = 0, alfa = { 0, 0, 0, 0, 0.25, 1 }, giro = azar:NextNumber(0, 6), alto = 0.3 })
	Vfx.dibujo(est("Pisa", tono), s + ARRIBA * 0.3, 18, 0.7, { pie = true, z = 1, brillo = 1, cabe = 0.7 })
	local giro = azar:NextNumber(0, 6)
	for i = 1, 5 do
		local a = giro + i / 5 * math.pi * 2
		Vfx.dibujo(est("Astillas", tono), s + V(math.cos(a), 0, math.sin(a)) * 8 + ARRIBA * 4, 13, 0.5, { z = 1.5, brillo = BRILLO, giro = azar:NextNumber(0, 360) })
	end
	Pixel.cubos(s + ARRIBA * 3, 10, c, 34, 0.9, 0.7)
	Vfx.halo(s + ARRIBA * 4, 14, c[3], 0.32, 1)
	Vfx.alumbra(s + ARRIBA * 5, 40, c[2], 3.5, 0.6)
	Dibujo.sacudir(0.6, pos)
	Dibujo.sonido("vidrio", pos, 0.8, 0.8)
end
-- Un aletazo desde `pos` hacia `dir`: dos ráfagas que se abren, polvo abajo. `fuerza`: de 0.3 a 1.
function Jade.bate(pos: Vector3, dir: Vector3, fuerza: number, tono: string)
	local c = Pixel.tono(tono)
	local lado = derecha(dir)
	for _, k in { -1, 1 } do
		Vfx.dibujo(est("Rafaga", tono), pos + dir * (5 + 5 * fuerza) + lado * k * (4 + 5 * fuerza), 12 + 18 * fuerza, 0.45, { z = 1, brillo = 1, espejo = k > 0, giro = k * 28, cabe = 1.2, alfa = { 0.1, 0.1, 0.5, 1 } })
	end
	Vfx.rachas(pos, dir, math.floor(3 + 5 * fuerza), 3, 60 * fuerza + 20, 40, c[1])
	Vfx.polvo(V(pos.X, 1, pos.Z) + dir * 8, math.floor(2 + 4 * fuerza), 8)
	Dibujo.sonido("aleteo", pos, 1.1 - 0.3 * fuerza, 0.4 + 0.5 * fuerza)
end
-- Ruge: de `pos` hacia `dir`; la sacudida llega a `radio`.
function Jade.ruge(pos: Vector3, dir: Vector3, radio: number, tono: string)
	local c = Pixel.tono(tono)
	for i = 0, 2 do -- los aros de sonido, cada uno más grande y más lejos de la boca
		task.delay(i * 0.16, function()
			Vfx.dibujo(est("Ruge", tono), pos + dir * (3 + i * 5), 16 + i * 12, 0.7, { z = 1, brillo = BRILLO, cabe = 1.4, giro = i * 40 })
		end)
	end
	Pixel.onda(V(pos.X, PISO, pos.Z), 4, radio, 60, c)
	Vfx.polvo(V(pos.X, 1, pos.Z) + dir * 6, 8, radio * 0.5)
	Vfx.rachas(pos, dir, 8, 3, 90, 50, c[1])
	Dibujo.sacudir(0.7, pos)
	Dibujo.sonido("dragon", pos, 0.8, 1)
end

-- ===== Lo que manda el servidor =====

-- Cristales que brotan en fila: uno cada 6 studs, el frente corre a `vel` cuando acaba el `aviso`. Se quedan `queda` segundos, o hasta
-- que llegue su «rompe».
export type Cristales = { id: number, pos: Vector3, dir: Vector3, largo: number, vel: number, aviso: number, queda: number, tono: string }
type Cristal = { x: { Vfx.Trozo }, cf: CFrame, nace: number, k: number, mide: number, hondo: number?, salio: boolean?, paso: number? } -- `hondo`: cuánto está bajo el piso; `paso`: qué tan encendido va al irse a tronar
type Fila = { t: number, fin: number, rompe: number?, dur: number, trozos: { Cristal } }
-- Brotan enteros; ya clavados se hunden hasta quedar bajitos, que no te tapen ni a ti ni al Dragón, y al irse a tronar vuelven a crecer.
local ENTERO, BAJITO, SE_HUNDE = 0.7, 0.36, 0.5
local filas: { [number]: Fila } = {}
function Jade.cristales(d: Cristales)
	local colores = Pixel.tono(d.tono)
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	local fila: Fila = { t = 0, fin = d.aviso + d.largo / d.vel + d.queda + 0.8, dur = 0, trozos = {} }
	local jade = colores[2]:Lerp(colores[1], 0.3) -- la textura es casi blanca: con esto se ve de jade y no de yeso
	for i = 0, math.floor(d.largo / 10) - 1 do -- uno cada 10: son piezas de verdad y hay varias filas a la vez
		local a = 5 + i * 10
		local nombre = if i % 3 == 0 then "CristalJadeB" elseif i % 3 == 1 then "CristalJadeA" else "CristalJadeC"
		local k = Dibujo.azar:NextNumber(0.8, 1)
		table.insert(fila.trozos, {
			x = Vfx.cuerpo(nombre, colores[2], jade), k = k, mide = Vfx.mide(nombre).Y * k, nace = d.aviso + a / d.vel,
			cf = base * CFrame.new(Dibujo.azar:NextNumber(-1, 1), 0, -a) * A(0, Dibujo.azar:NextNumber(-0.4, 0.4), 0),
		})
	end
	filas[d.id] = fila
	Pixel.animar(function(dt)
		fila.t += dt
		local rompe = fila.rompe
		if rompe and fila.t >= rompe or fila.t >= fila.fin then
			for i, c in fila.trozos do
				if c.nace <= fila.t and rompe and fila.t < fila.fin then
					Pixel.cubos(c.cf.Position + V(0, 3, 0), 3, colores, 22, 0.9, 0.6)
					if i % 3 == 1 then
						Vfx.dibujo(est("Astillas", d.tono), c.cf.Position + ARRIBA * 5, 15, 0.5, { z = 1.5, brillo = BRILLO, giro = azar:NextNumber(0, 360), cabe = 0.9 })
					end
				end
				Vfx.quita(c.x)
			end
			if rompe and fila.t < fila.fin then
				Dibujo.sonido("vidrio", d.pos + d.dir * d.largo / 2, azar:NextNumber(0.8, 1.1), 0.8)
			end
			filas[d.id] = nil
			return false
		end
		local crece = if rompe then math.clamp(1 - (rompe - fila.t) / math.max(fila.dur, 0.01) * 1.5, 0, 1) else 0 -- en el primer tercio avisa bajito
		for i, c in fila.trozos do
			local q = fila.t - c.nace
			local f = math.clamp(q / 0.12, 0, 1)
			if f > 0 and not c.salio then -- al reventar el piso, su salpicón de losas
				c.salio = true
				if i % 2 == 1 then
					Vfx.dibujo(est("Pisa", d.tono), c.cf.Position + ARRIBA * 0.3, 11, 0.45, { pie = true, z = 1.5, brillo = 1, cabe = 0.4, espejo = i % 4 == 1 })
				end
			end
			-- se mete al piso en vez de aplastarse: así sus cuadritos no se deforman
			local asoma = f * (1 - (1 - BAJITO) * math.clamp((q - ENTERO) / SE_HUNDE, 0, 1) ^ 2)
			asoma += (1 - asoma) * crece
			local hondo = if f <= 0 then -4000 else math.floor((1 - asoma) * c.mide * 8 + 0.5) / 8
			if hondo ~= c.hondo or rompe then -- quieto no cuesta
				c.hondo = hondo
				Vfx.colocar(c.x, c.cf * CFrame.new(if rompe then math.sin(fila.t * 60 + i) * 0.16 else 0, -hondo, 0), V(c.k, c.k, c.k))
			end
			if rompe then -- se va encendiendo a escalones (prender y apagar varias filas a la vez sería un parpadeo)
				local paso = math.floor(math.clamp(1 - (rompe - fila.t) / math.max(fila.dur, 0.01), 0, 1) * 5) / 5
				if paso ~= c.paso then
					c.paso = paso
					for _, p in c.x do
						if p.luz then
							p.p.Color = colores[2]:Lerp(colores[1], paso)
						end
					end
				end
			end
		end
		return true
	end)
end
-- La fila `id` se enciende `dur` segundos y truena (0 = se deshace ya, sin tronar).
function Jade.rompe(d: { id: number, dur: number })
	local fila = filas[d.id]
	if fila then
		fila.rompe, fila.dur = fila.t + d.dur, d.dur
	end
end

-- Donde descarga la perla: al acabar `dur` cae la columna.
function Jade.columna(d: { pos: Vector3, medio: number, dur: number, color: string })
	local c = Pixel.tono(d.color)
	local s = V(d.pos.X, 0, d.pos.Z)
	task.delay(d.dur, function()
		Vfx.dibujo(est("Columna", d.color), s + ARRIBA * 0.3, d.medio * 6.4, 0.6, { pie = true, z = 1, brillo = BRILLO, cabe = 2 })
		Vfx.tendida(est("Tane", d.color), s, d.medio * 2.6, 0.5, { brillo = 1 })
		Vfx.alumbra(s + ARRIBA * 6, 44, c[2], 5, 0.5)
		Vfx.chispas(s + ARRIBA, ARRIBA, 12, 80, 70, c[1], c[2])
		Dibujo.sacudir(0.5, s)
		Dibujo.sonido("trueno", s, 1.1, 0.9)
	end)
end

-- Un dragón de luz nada por una sierpe: sale al acabar `aviso`, a `vel` studs por segundo.
export type Espiritu = { forma: Formas.Forma, vel: number, aviso: number, mide: number, tono: string }
function Jade.espiritu(d: Espiritu)
	local f, c = d.forma, Pixel.tono(d.tono)
	local dir = (f.dir or V(0, 0, -1)).Unit
	local lado, largo = derecha(dir), f.largo or 100
	local sale = V(f.pos.X, 0, f.pos.Z)
	-- El aviso: una losa roja por tramo, tendida por donde va a nadar. (En cuadritos serían cientos de piezas: el camino mide el patio entero.)
	do
		local TRAMO = 5
		local n = math.ceil(largo / TRAMO)
		local losas: { BasePart } = {}
		for i = 1, n do
			local a = (i - 0.5) * largo / n
			local x, cruza = Formas.sierpe(f, a)
			local tuerce = math.sqrt(1 + cruza * cruza)
			local p = Dibujo.parte(Enum.PartType.Block, V((f.ancho or 8) / tuerce, 0.1, largo / n * tuerce + 0.3),
				CFrame.lookAlong(sale + dir * a + lado * x + ARRIBA * PISO, dir + lado * cruza), Pixel.PELIGRO[3], Enum.Material.Neon, 1)
			losas[i] = p
		end
		local t, van, blanco = 0, 0, false
		Pixel.animar(function(dt)
			t += dt
			if t >= d.aviso then
				for _, p in losas do
					p:Destroy()
				end
				return false
			end
			local toca = math.min(n, math.ceil(t / (d.aviso * 0.5) * n)) -- se enciende de la boca hacia el fondo
			for i = van + 1, toca do
				losas[i].Transparency = 0.45
			end
			van = math.max(van, toca)
			if not blanco and t > d.aviso - 0.13 then -- «¡ya!»
				blanco = true
				for _, p in losas do
					p.Color = Pixel.PELIGRO[1]
				end
			end
			return true
		end)
	end
	-- Dónde va y hacia dónde apunta a `a` studs de donde salió.
	local function punto(a: number): (Vector3, Vector3)
		local x, cruza = Formas.sierpe(f, math.clamp(a, 0, largo))
		return sale + dir * a + lado * x, (dir + lado * cruza).Unit
	end
	task.delay(d.aviso, function()
		local dura = (largo + d.mide * 0.4) / d.vel
		local t = 0
		-- Si viene hacia quien mira, se le ve la cara; si no, el lomo.
		local viene = dir:Dot((ojo() - sale) * V(1, 0, 1)) > 0
		local luz = farol(c[2], 34, 3)
		local aqui, rumbo = punto(0)
		local apaga = Vfx.dibujo(est(if viene then "EspirituF" else "Espiritu", d.tono), aqui, d.mide * 1.25, dura + 0.1, {
			z = 1.5, brillo = 1, veces = 16, cabe = 0.95, crece = { 0.25, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.9, 0.3 },
			lleva = function() -- de frente casi no se ladea: una cara acostada no se lee
				return aqui + ARRIBA * 4, d.mide * 1.25, if viene then (dir + (rumbo - dir) * 0.35).Unit else rumbo
			end,
		})
		Dibujo.sonido("dragon", sale, 1.3, 0.7)
		local dejo = 0
		local cortado = false
		local id = apunta(function()
			cortado = true
			return aqui + ARRIBA * 4
		end)
		Pixel.animar(function(dt)
			t += dt
			if cortado then
				apaga()
				luz:Destroy()
				return false
			elseif t >= dura then
				enCamino[id] = nil
				apaga()
				luz:Destroy()
				Vfx.chispas(aqui + ARRIBA * 3, rumbo, 12, 60, 80, c[1], c[2])
				return false
			end
			local cabeza = t * d.vel
			aqui, rumbo = punto(cabeza - d.mide * 0.5)
			luz.CFrame = CFrame.new(aqui + ARRIBA * 3)
			if cabeza - dejo > 9 and cabeza < largo then -- la estela: lumbre que se queda donde pasó la cola
				dejo = cabeza
				local cola = punto(cabeza - d.mide)
				if cabeza > d.mide then
					Vfx.dibujo(est("Arde", d.tono), cola + ARRIBA * 0.3, 8, 0.5, { pie = true, brillo = BRILLO, crece = { 0.6, 1, 0.9, 0.3 }, espejo = azar:NextNumber() < 0.5 })
				end
				Vfx.chispas(aqui + ARRIBA * 2, -rumbo, 3, 30, 60, c[1], c[2])
			end
			return true
		end)
	end)
end

-- El filo que sale volando del zarpazo (los datos de Tacticas.muro).
function Jade.garra(d: Pixel.Muro)
	Jade.fila(d, "Garra", 15, false)
end
-- Una fila de plumas con huecos (los datos de Tacticas.muro).
function Jade.plumas(d: Pixel.Muro)
	Jade.fila(d, "Pluma", 10, true)
end
-- Lo que tienen en común: una fila de estampas, una cada `cada` studs, que sale al acabar el aviso y corre hasta `recorre`. Los huecos
-- quedan marcados con dos postes de luz dorada: por ahí se pasa.
function Jade.fila(d: Pixel.Muro, que: string, cada: number, apuntan: boolean)
	local c = Pixel.tono(d.tono)
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	local tramos, postes = Pixel.partir(d)
	local t, dura = 0, d.aviso + d.recorre / d.vel
	local avance = 0
	local apagan: { () -> () } = {}
	local alto = if apuntan then 3.6 else 0.3
	for _, tr in tramos do
		local n = math.max(1, math.floor((tr[2] - tr[1]) / cada + 0.5))
		local ancho = (tr[2] - tr[1]) / n
		for i = 1, n do
			local x = tr[1] + (i - 0.5) * ancho
			local function donde(): Vector3
				return (base * CFrame.new(x, alto, -avance)).Position
			end
			local tam = if apuntan then cada else math.min(ancho * 1.12, d.alto * 1.5)
			table.insert(apagan, Vfx.dibujo(est(que, d.tono), donde(), tam, dura + 0.05, {
				pie = not apuntan, z = 0.6, brillo = BRILLO, veces = 14, cabe = 0.9, espejo = i % 2 == 0, crece = { 0.2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 },
				lleva = if apuntan then function()
					return donde(), tam, d.dir
				end else nil,
				sigue = if apuntan then nil else donde,
			}))
		end
	end
	local cortado = false
	local function acaba()
		for _, f in apagan do
			f()
		end
		Pixel.arrancar(postes)
	end
	local id = apunta(function()
		cortado = true
		return (base * CFrame.new(0, 3, -avance)).Position
	end)
	Dibujo.sonido(if apuntan then "aleteo" else "tajo", d.pos, 0.9, 0.8)
	local chispa = 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if cortado or t >= dura then
			enCamino[id] = nil
			acaba()
			return false
		end
		avance = math.max(0, t - d.aviso) * d.vel
		Pixel.plantar(postes, base, -avance, math.max(0, 1 - t / 0.35) ^ 2 * (d.alto + 3), partes, cfs)
		chispa += dt
		if chispa > 0.12 and t > d.aviso then
			chispa = 0
			Vfx.chispas((base * CFrame.new(azar:NextNumber(-d.ancho / 2, d.ancho / 2), 1, -avance)).Position, -d.dir, 2, 30, 50, c[1], c[2])
		end
		return true
	end)
end
-- El viento que aleja: ráfagas que cruzan el patio hacia `dir`, a todo lo ancho, durante `dura`.
function Jade.viento(d: { pos: Vector3, dir: Vector3, ancho: number, dura: number, radio: number?, tono: string? })
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	local t, sale = 0, 0
	local tono = d.tono or "JADE"
	local c = Pixel.tono(tono)
	Dibujo.sonido("viento", d.pos, 0.9, 0.8)
	Pixel.animar(function(dt)
		t += dt
		sale -= dt
		if t >= d.dura then
			return false
		end
		if sale <= 0 then
			sale = 0.3
			-- cerca de quien mira (el patio es enorme), pero sin salirse de la franja que empuja
			local yo = base:PointToObjectSpace(ojo())
			local x = math.clamp(yo.X + azar:NextNumber(-32, 32), -d.ancho / 2, d.ancho / 2)
			local a = math.clamp(-yo.Z + azar:NextNumber(-44, 4), 6, d.radio or 100)
			local p = (base * CFrame.new(x, azar:NextNumber(3, 9), -a)).Position
			Vfx.dibujo(est("Rafaga", tono), p, azar:NextNumber(16, 24), 0.55, { z = 1, brillo = 1, espejo = azar:NextNumber() < 0.5, giro = azar:NextNumber(-20, 20), cabe = 0.8, alfa = { 0.25, 0.2, 0.5, 1 } })
			Vfx.rachas(p, d.dir, 3, 3, 60, 20, c[1])
		end
		return true
	end)
end

-- Su aliento barriendo el piso o, si dura menos de 0.7, su cola (los datos de Tacticas.barrido).
function Jade.barre(d: Pixel.Barrido)
	local c = Pixel.tono(d.tono)
	local base = CFrame.lookAlong(V(d.pos.X, 0, d.pos.Z), d.dir)
	if d.dura < 0.7 then -- la cola: el arco exacto y, por donde va pasando, tierra, losas y viento
		Pixel.barrido(d)
		local t, hecho = -d.aviso, -1
		Pixel.animar(function(dt)
			t += dt
			if t < 0 then
				return true
			elseif t > d.dura then
				return false
			end
			local paso = math.floor(t / d.dura * d.angulo / 28)
			if paso > hecho then
				hecho = paso
				local hacia = (base * A(0, -math.rad(Pixel.anguloDe(d, t)), 0)).LookVector
				local p = base.Position + hacia * (d.r0 + (d.r1 - d.r0) * 0.7)
				Vfx.dibujo(est("Pisa", d.tono), p + ARRIBA * 0.3, 10, 0.45, { pie = true, z = 1, brillo = 1, cabe = 0.4, espejo = paso % 2 == 0 })
				Vfx.dibujo(est("Rafaga", d.tono), base.Position + hacia * d.r1 * 0.5 + ARRIBA * 4, 22, 0.35, { z = 1, brillo = 1, cabe = 0.8, espejo = d.sentido < 0, alfa = { 0.2, 0.2, 0.6, 1 } })
				Vfx.polvo(p + ARRIBA, 2, 5)
				if paso % 3 == 0 then
					Pixel.losas(p, 5, 3, 2, Pixel.LOSETA, c[3])
				end
			end
			return true
		end)
		Dibujo.sonido("viento", d.pos, 1.3, 0.7)
		return
	end
	local t, hecho = -d.aviso, -1
	local PASO = 10 -- cada cuántos grados se levanta otra tanda de llamas
	local luz = farol(c[2], 40, 0)
	Pixel.animar(function(dt)
		t += dt
		if t < 0 then
			return true
		elseif t > d.dura then
			luz:Destroy()
			return false
		end
		local ang = Pixel.anguloDe(d, t)
		local hacia = (base * A(0, -math.rad(ang), 0)).LookVector
		luz.CFrame = CFrame.new(base.Position + hacia * (d.r0 + d.r1) / 2 + ARRIBA * 4)
		local paso = math.floor(t / d.dura * d.angulo / PASO)
		if paso > hecho then
			hecho = paso
			for i = paso % 2, 2, 2 do -- la cortina (salteada: cuentan como dibujos): llamas altas que se levantan por donde va pasando
				local r = d.r0 + (d.r1 - d.r0) * ((i + 0.5 + ((paso + i) % 2) * 0.3 - 0.15) / 3)
				local p = base.Position + hacia * r
				Vfx.dibujo(est("Arde", d.tono), p + ARRIBA * 0.3, 17 + i * 2, 0.5, { pie = true, brillo = BRILLO, veces = 18, crece = { 0.45, 1, 1.05, 0.9, 0.4 }, espejo = (paso + i) % 2 == 0, cabe = 0.9 })
			end
			Vfx.chispas(base.Position + hacia * azar:NextNumber(d.r0, d.r1) + ARRIBA, ARRIBA, 4, 50, 60, c[1], c[2])
			if paso % 3 == 0 then
				Dibujo.sonido("soplo", base.Position + hacia * d.r0, azar:NextNumber(0.8, 1), 0.6)
			end
		end
		return true
	end)
end
-- Lo que queda ardiendo: charcos de lumbre que hierven y unas llamas que se van apagando.
function Jade.arde(f: Formas.Forma, dura: number, tono: string)
	local dir = (f.dir or V(0, 0, -1)).Unit
	local sale = V(f.pos.X, 0, f.pos.Z)
	local sitios: { { Vector3 | number } } = {}
	if f.tipo == "abanico" then
		local r0, r1 = f.r0 or 0, f.r1 or 20
		local ancho = math.rad(f.angulo or 30)
		-- un charco por gajo (los gajos van pegados: entre todos llenan lo barrido); dos serían demasiados dibujos con dos alientos seguidos
		local r = r0 + (r1 - r0) * 0.52
		table.insert(sitios, { sale + dir * r, math.min(r * ancho * 0.85, (r1 - r0) * 0.4) })
	else
		table.insert(sitios, { sale, f.medio or (f.ancho or 8) / 2 })
	end
	for i, x in sitios do
		local p, radio = x[1] :: Vector3, x[2] :: number
		Vfx.tendida(est("Charco", tono), p, radio, dura, { brillo = 1, veces = 9, crece = { 0.5, 1, 1, 1, 1, 1, 0.9, 0.5 }, alfa = { 0.15, 0.1, 0.1, 0.1, 0.3, 1 }, giro = azar:NextNumber(0, 360) })
		Vfx.dibujo(est("Arde", tono), p + dir * azar:NextNumber(-1, 1) * radio * 0.8 + ARRIBA * 0.3, 5 + radio * 0.35, dura * 0.8, { pie = true, brillo = BRILLO, veces = 12, crece = { 1.3, 1, 0.9, 0.75, 0.6, 0.3 }, espejo = i % 2 == 0 })
	end
end

-- Suena una campana. `hacia`: para dónde la empujó el golpe. `sirve`: lo aturde; `sorda`: está dormida, sólo hace «tuc».
-- `maldita`: dobla sola; al acabar `aviso` sale su onda.
export type Toque = { pos: Vector3, hacia: Vector3?, sirve: boolean?, sorda: boolean?, maldita: boolean?, aviso: number?, tono: string? }
function Jade.campana(d: Toque)
	Paisaje.tocar(d.pos, d.hacia)
	local s = V(d.pos.X, 0, d.pos.Z)
	if d.sorda then -- dormida: sólo polvito
		Vfx.polvo(d.pos - ARRIBA * 2, 3, 3)
		Dibujo.sonido("acero", d.pos, 0.7, 0.6)
		return
	end
	Dibujo.sonido("campana", d.pos, if d.maldita then 0.6 else 0.9, 1)
	if d.maldita then -- dobla sola: violeta y sucio, late mientras avisa
		local c = Pixel.DRAGON
		local dura = d.aviso or 1
		for i = 0, 2 do
			task.delay(i * dura / 3, function()
				Vfx.tendida("EstJadeVTane", s, 9 + i * 3, 0.5, { brillo = 0.9, alfa = { 0.3, 0.3, 0.6, 1 } })
				Vfx.vaho(d.pos - ARRIBA * 2, 4, 3, 0.7, c[4], c[3], 0.3)
			end)
		end
		Vfx.alumbra(d.pos, 26, c[3], 2.5, dura)
		return
	end
	local c = Pixel.ORO
	Vfx.tendida("EstJadeTane", s, 30, 0.75, { brillo = 1.1 })
	Vfx.dibujo("EstJadeTane", d.pos, 20, 0.6, { z = 1, brillo = BRILLO, cabe = 0.9 })
	Vfx.halo(d.pos, 22, c[2], 0.4, 1.2)
	Vfx.chispas(d.pos, d.hacia or ARRIBA, 10, 60, 90, c[1], c[2])
	Vfx.alumbra(d.pos, 40, c[2], 3, 0.6)
end

-- Lo cortaron a medio ataque: lo que venía en camino se deshace.
function Jade.corta()
	for id, deshace in enCamino do
		enCamino[id] = nil
		local p = deshace()
		if p then
			Vfx.vaho(p, 6, 5, 0.6, Pixel.DRAGON[3], Pixel.DRAGON[4], 0.4)
		end
	end
end

return Jade
