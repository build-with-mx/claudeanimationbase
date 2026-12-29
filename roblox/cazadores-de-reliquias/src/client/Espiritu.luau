--!strict
-- Espíritus: en cada reliquia duerme uno de los jefes, o un arma gigante. Con el ataque más fuerte sale un momento, con el mismo cuerpo
-- y los mismos movimientos que en su pelea, y al terminar se vuelve luz y se deshace en cubos. No pega ni estorba: el daño lo decide el
-- servidor.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cliente = script.Parent
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Encargos = require(Cliente:WaitForChild("Encargos"))
local Gasto = require(Cliente:WaitForChild("Gasto"))
local Jefes = require(Cliente:WaitForChild("Jefes"))
local Marioneta = require(Cliente:WaitForChild("Marioneta"))
local Paisaje = require(Cliente:WaitForChild("Paisaje"))
local Pixel = require(Cliente:WaitForChild("Pixel"))
local Vfx = require(Cliente:WaitForChild("Vfx"))

local V, A = Vector3.new, CFrame.Angles
local NEON = Enum.Material.Neon
local azar = Dibujo.azar
local LEJOS = CFrame.new(0, -400, 0)
local TOPE = 3 -- a la vez en una pantalla: en una pelea de muchos, los demás salen dibujados
local cuenta: { [string]: number } = {} -- para el testigo: cuántos salieron y por qué no salieron los demás
local function anota(que: string)
	cuenta[que] = (cuenta[que] or 0) + 1
end
type Vivo = { op: { dura: number }, hasta: number, vale: number }
local vivos: { Vivo } = {}
-- ¿Hay lugar para uno que te importa `vale`? Si no, le deja el suyo uno que te importe menos: el tuyo sale siempre.
local function caben(vale: number): boolean
	local ahora = os.clock()
	local menos: Vivo? = nil
	for i = #vivos, 1, -1 do
		local x = vivos[i]
		if ahora >= x.hasta then
			table.remove(vivos, i)
		elseif x.vale < vale and (not menos or x.vale < menos.vale or (x.vale == menos.vale and x.hasta < menos.hasta)) then
			menos = x
		end
	end
	local tarda = Dibujo.tarda() -- a un aparato que ya va a tropezones no se le carga más
	local tope = if tarda > 1 / 18 then 0 elseif tarda > 1 / 26 then 1 else TOPE
	if #vivos < tope then
		return true
	elseif menos and tope > 0 then
		menos.op.dura = 0 -- se deshace en este momento
		table.remove(vivos, table.find(vivos, menos))
		return true
	end
	anota(if tope < TOPE then "lento" else "muchos")
	return false
end

local Espiritu = {}
function Espiritu.cuenta(): string
	local r = {}
	for que, n in cuenta do
		table.insert(r, `{que} {n}`)
	end
	table.sort(r)
	return table.concat(r, ", ")
end

export type Op = {
	dura: number, -- cuándo se deshace
	-- Dónde está en cada momento: en un jefe, sus pies y hacia dónde mira (puede ir de cabeza); en un arma, donde se agarra.
	donde: (number) -> CFrame,
	color: Color3, claro: Color3,
	arde: ((number) -> number)?, -- qué tanto es pura luz en cada momento, de 0 a 1 (si no, nace encendido y se le va asentando)
	crece: number?, -- en cuánto alcanza su tamaño (si no, sale ya completo)
	vale: number?, -- cuánto te importa (Dibujo.cuanto): con muchos peleando no caben todos
}
export type OpJefe = Op & {
	alto: number, -- cuánto mide, de los pies a la cabeza
	gestos: { { any } }, -- { cuándo empieza, cómo se llama, cuánto tarda en pegar, lo demás }
	fase: number?, -- 2 = como se pone a media pelea
	sin: { string }?, -- lo que no trae puesto: las piezas cuyo nombre empieza así (sus adornos de la pelea, que aquí sólo estorban)
}
export type OpArma = Op & {
	grueso: number?, -- cuántas veces más ancha que la de la mano: de lejos, un asta de tamaño justo se ve como un hilo
}
type Trozo = { p: BasePart, cf: CFrame, tam: Vector3, v: Vector3, eje: Vector3, vida: number, etapa: number, k: number }
type Cuadro = (number, { BasePart }, { CFrame }) -> boolean

-- ===== Lo que tienen todos =====
-- La orilla y el baño de luz de su color, y un farol del lado de quien mira: el cielo se oscurece en estos ataques y a él se le tiene
-- que ver. Hasta recién encendido se le notan los cuadritos: si fuera pura luz, un gigante se vería como una mancha recortada.
local BRASA = 0.34
-- El de una pelea ajena que te queda cerca llenaría tu pantalla, o taparía a tu rival, sin tener que ver contigo: a menos de dos veces su
-- tamaño se va volviendo fantasma.
local FANTASMA = 0.72
local function vestir(m: Model, op: Op, tam: number): ((number, CFrame, { BasePart }, { CFrame }, number) -> (), () -> number)
	local velo = 0
	local luz = Instance.new("Highlight")
	luz.DepthMode = Enum.HighlightDepthMode.Occluded
	luz.FillColor, luz.OutlineColor = op.claro, op.claro
	luz.FillTransparency, luz.OutlineTransparency = BRASA, 0
	luz.Parent = m
	local tono = op.color:Lerp(op.claro, 0.4)
	local farol = Instance.new("PointLight")
	farol.Color, farol.Brightness, farol.Range, farol.Shadows = op.claro, 4, math.min(60, tam * 2.2), false
	local lampara = Dibujo.parte(Enum.PartType.Block, Vector3.one * 0.2, op.donde(0), op.claro, NEON, 1)
	lampara.Parent = m
	farol.Parent = lampara
	local crece = op.crece or 0
	return function(t, centro, partes, cfs, dentro) -- `dentro`: de 0 a 1, qué tan metida quedó tu cámara en él
		local nace = if op.arde then 1 - math.clamp(op.arde(t), 0, 1) else math.clamp((t - crece * 0.6 - 0.06) / 0.3, 0, 1)
		local camara = workspace.CurrentCamera
		local hacia = if camara then camara.CFrame.Position - centro.Position else V(0, 1, 0)
		-- con la cámara metida en él, su baño de luz pintaría la pantalla entera: se va quitando
		local pegado = math.clamp((tam * 0.75 - hacia.Magnitude) / (tam * 0.25), 0, 1)
		local cubre = BRASA + (0.75 - BRASA) * nace
		velo = if op.vale == 0 then FANTASMA * math.clamp((2 - hacia.Magnitude / tam) / 0.7, 0, 1) else 0
		pegado = math.max(pegado, velo, dentro)
		luz.FillTransparency, luz.FillColor = cubre + (1 - cubre) * pegado, op.claro:Lerp(tono, math.max(nace, 0.35))
		luz.OutlineTransparency = pegado
		table.insert(partes, lampara)
		table.insert(cfs, CFrame.new(centro.Position + V(0, tam * 0.15, 0) + hacia.Unit * math.min(tam * 0.8, hacia.Magnitude * 0.6)))
	end, function(): number
		return velo
	end
end

-- Se vuelve luz y sale en pedazos que se achican a saltos. Son lisos: junto a tu cámara uno grande sería una pared de color, así que ahí
-- salen chicos.
local PARTE = 0.45 -- lo más que mide un pedazo, en partes de lo que le falta para llegar a tu cámara
local function cabe(cf: CFrame, tam: Vector3): number
	local cam = workspace.CurrentCamera
	local hondo = if cam then (cf.Position - cam.CFrame.Position):Dot(cam.CFrame.LookVector) else 100
	return math.max(1, math.floor(math.clamp(hondo * PARTE / math.max(tam.X, tam.Y, tam.Z), 0, 1) * 8 + 0.5)) / 8
end
local function deshacer(piezas: { BasePart }, corazon: Vector3, tam: number, op: Op): Cuadro
	local lista: { Trozo } = {}
	for _, p in piezas do
		if p.Transparency >= 1 or not p:IsDescendantOf(workspace) then
			continue
		end
		for _, x in p:GetChildren() do
			if x:IsA("SurfaceAppearance") then
				x:Destroy()
			end
		end
		if p:IsA("MeshPart") then
			p.TextureContent = Content.none
		end
		p.Material, p.Color = NEON, if azar:NextNumber() < 0.45 then op.claro else op.color
		local d = p.Position - corazon
		d = if d.Magnitude > 0.5 then d.Unit else azar:NextUnitVector()
		local entero = p.Size
		local k = cabe(p.CFrame, entero)
		if k < 1 then
			p.Size = entero * k
		end
		table.insert(lista, {
			p = p, cf = p.CFrame, tam = entero, v = (d + azar:NextUnitVector() * 0.5) * tam * azar:NextNumber(0.5, 1.5) + V(0, tam * azar:NextNumber(0.4, 1.2), 0),
			eje = azar:NextUnitVector() * azar:NextNumber(2, 7), vida = azar:NextNumber(0.35, 0.75), etapa = 0, k = k,
		})
	end
	Vfx.halo(corazon, tam * 1.5, op.color, 0.4, 1.4)
	Vfx.motas("FxCuadritos", CFrame.new(corazon), { n = 26, color = op.color, color2 = op.claro, area = Vector3.one * tam * 0.7, tam = { 1.4, 1.2, 0 }, vida = { 0.6, 1.3 }, vel = { 4, tam * 1.2 }, abre = 180, sube = 10, freno = 1.4, brillo = 2, suma = 0.7 })
	local t = 0
	return function(dt, partes, cfs)
		t += dt
		local queda = false
		for _, x in lista do
			local f = t / x.vida
			local etapa = if f >= 1 then 4 elseif f > 0.75 then 3 elseif f > 0.5 then 2 elseif f > 0.25 then 1 else 0
			local k = if etapa < 4 then cabe(x.cf, x.tam) else x.k
			if etapa ~= x.etapa or k ~= x.k then
				x.etapa, x.k = etapa, k
				if etapa == 4 then
					x.p.Transparency = 1
				else
					x.p.Size = x.tam * (1 - etapa * 0.27) * k
				end
			end
			if etapa < 4 then
				queda = true
				x.v -= V(0, 42 * dt, 0)
				x.cf = CFrame.new(x.cf.Position + x.v * dt) * A(x.eje.X * dt, x.eje.Y * dt, x.eje.Z * dt) * x.cf.Rotation
				table.insert(partes, x.p)
				table.insert(cfs, x.cf)
			end
		end
		return queda
	end
end

-- Un arma es una sola pieza: hecha luz sería una silueta lisa que se achica. Da un destello y se rompe en cubos a todo su largo, con más
-- en la punta, donde va lo ancho (las armas van a lo largo de Z, con la punta hacia −Z).
local DESTELLO = 0.07
local REPARTO = { { z = -0.42, n = 12 }, { z = -0.28, n = 12 }, { z = -0.1, n = 8 }, { z = 0.12, n = 5 }, { z = 0.36, n = 4 } }
local function quebrar(piezas: { BasePart }, _: Vector3, tam: number, op: Op): Cuadro
	local cf = LEJOS
	local largo = 0
	local ancho = 0
	for _, p in piezas do
		if p.Transparency >= 1 or not p:IsDescendantOf(workspace) then
			continue
		end
		if p.Size.Z > largo then
			cf = p.CFrame
			largo = p.Size.Z
			ancho = math.min(p.Size.X, p.Size.Y)
		end
		for _, x in p:GetChildren() do
			if x:IsA("SurfaceAppearance") then
				x:Destroy()
			end
		end
		if p:IsA("MeshPart") then
			p.TextureContent = Content.none
		end
		p.Material, p.Color = NEON, op.claro
	end
	local t = 0
	return function(dt)
		t += dt
		if t < DESTELLO then
			return true
		end
		if largo > 0 then
			local colores = { op.claro, op.claro:Lerp(op.color, 0.5), op.color, op.color:Lerp(Color3.new(), 0.45) }
			for _, r in REPARTO do
				Pixel.cubos((cf * CFrame.new(0, 0, largo * r.z)).Position, r.n, colores, tam * 0.5, tam * 0.056, 0.85, { radio = ancho * 0.5, cae = 60 })
			end
			Vfx.halo(cf.Position, tam * 1.2, op.color, 0.35, 1.2)
		end
		return false
	end
end

-- Lo lleva cuadro a cuadro hasta que se deshace. `mueve` contesta dónde quedó su centro (nada = tropezó y se va).
local function vivir(m: Model, piezas: () -> { BasePart }, tam: number, op: Op, romper: ({ BasePart }, Vector3, number, Op) -> Cuadro, mueve: (number, number, { BasePart }, { CFrame }) -> CFrame?)
	table.insert(vivos, { op = op, hasta = os.clock() + op.dura + 0.8, vale = op.vale or 0 })
	local alumbra, velo = vestir(m, op, tam)
	local t = 0
	local rompe: Cuadro? = nil
	m.Name = "Espiritu"
	m.Parent = Dibujo.carpeta
	local dentro = Dibujo.gigante(m, piezas(), velo)
	Pixel.animar(function(dt, partes, cfs)
		local sigue: boolean
		if rompe then
			sigue = rompe(dt, partes, cfs)
		else
			t += dt
			local centro = mueve(t, dt, partes, cfs)
			sigue = centro ~= nil
			if centro then
				alumbra(t, centro, partes, cfs, dentro())
				if t >= op.dura then
					local luz = m:FindFirstChildOfClass("Highlight")
					if luz then
						luz:Destroy()
					end
					rompe = romper(piezas(), centro.Position, tam, op)
				end
			end
		end
		if not sigue then
			m:Destroy()
		end
		return sigue
	end)
end

-- ===== Los jefes =====
local pedidos: { [string]: boolean } = {}
-- Alguien trae la reliquia donde duerme: que vaya llegando su cuerpo.
function Espiritu.pide(tipo: string)
	if pedidos[tipo] then
		return
	end
	pedidos[tipo] = true
	task.spawn(function()
		local m = Paisaje.recibir(tipo)
		if m then
			Encargos.pide(Encargos.MUSICA, function() -- pesa mucho y sólo sale en el ataque más fuerte
				pcall(function()
					ContentProvider:PreloadAsync({ m })
				end)
			end)
		end
	end)
end

-- Hace salir a un jefe. Contesta `false` si no se puede (todavía no llega su cuerpo, o ya hay muchos): que quien llama lo dibuje de
-- otro modo.
function Espiritu.llama(tipo: string, op: OpJefe): boolean
	if not caben(op.vale or 0) then
		return false
	end
	Gasto.estrena("Espiritu" .. tipo)
	local plantilla = Marioneta.plantilla(tipo)
	local guion = if plantilla then Jefes.de(tipo) else nil
	local mide = if plantilla then plantilla:GetAttribute("Mide") else nil
	if not plantilla or not guion or type(mide) ~= "number" then
		anota("sin cuerpo")
		return false
	end
	local m = plantilla:Clone()
	m:SetAttribute("Talla", op.alto / Config.Enemigos[tipo].altura)
	local bien, j = pcall(Marioneta.nuevo, tipo, guion, m, op.alto, mide)
	if not bien then
		m:Destroy()
		warn(`[espiritu] {tipo}: {j}`)
		return false
	end
	anota("salieron")
	j.callado = true
	local suyo = j.propio
	if type(suyo) == "table" and suyo.busca ~= nil then
		suyo.busca = math.huge -- que no pregunte por el jefe de verdad
	end
	if op.fase then
		Marioneta.fase(j, op.fase)
	end
	local fuera: { [BasePart]: boolean } = {}
	for _, z in j.piezas do
		z.p.CastShadow = false
		for _, nombre in op.sin or {} do
			if string.sub(z.p.Name, 1, #nombre) == nombre then
				fuera[z.p] = true
			end
		end
	end
	local van, crece = 1, op.crece or 0
	local antes = op.donde(0).Position
	local rumbo = V(0, 0, -1)
	local function recto(cf: CFrame): CFrame -- de pie, mirando a donde va
		local plano = cf.LookVector * V(1, 0, 1)
		if plano.Magnitude > 0.05 then
			rumbo = plano.Unit
		end
		return CFrame.lookAt(cf.Position, cf.Position + rumbo)
	end
	vivir(m, function()
		local r: { BasePart } = {}
		for _, z in j.piezas do
			if not fuera[z.p] then
				table.insert(r, z.p)
			end
		end
		return r
	end, op.alto, op, deshacer, function(t, dt, partes, cfs)
		while op.gestos[van] and t >= op.gestos[van][1] do
			local g = op.gestos[van]
			van += 1
			Marioneta.gesto(j, g[2], g[3], g[4])
		end
		local cf = op.donde(t)
		local pie = recto(cf)
		local centro = pie * CFrame.new(0, op.alto / 2, 0)
		j.suelo = pie
		if crece > 0 and t < crece + 0.1 then
			j.hacia, j.todo = pie.Position, 0.25 + 0.75 * Marioneta.Curva.frena(math.min(1, t / crece))
		end
		local desde = #partes
		local va = if dt > 0 then ((cf.Position - antes) * V(1, 0, 1)).Magnitude / dt else 0
		antes = cf.Position
		local ok, por = pcall(Marioneta.paso, j, centro, va, dt, partes, cfs)
		if not ok then
			for i = #partes, desde + 1, -1 do
				partes[i], cfs[i] = nil, nil
			end
			warn(`[espiritu] {tipo}: {por}`)
			return nil
		end
		local vuelta = CFrame.new(centro.Position) * cf.Rotation * pie.Rotation:Inverse() * CFrame.new(-centro.Position)
		for i = desde + 1, #cfs do
			cfs[i] = if fuera[partes[i]] then LEJOS else vuelta * cfs[i]
		end
		return vuelta * centro
	end)
	return true
end

-- ===== Las armas =====
-- El arma de esa familia, gigante: mide `largo` de punta a punta. `despierta` = con sus adornos de Rework.
function Espiritu.arma(familia: string, largo: number, despierta: boolean, op: OpArma): boolean
	if not caben(op.vale or 0) then
		return false
	elseif not Vfx.hay(familia) then
		anota("sin cuerpo")
		return false
	end
	anota("salieron")
	local m = Instance.new("Model")
	local trozos = Vfx.cuerpo(familia, op.claro)
	if despierta and Vfx.hay(familia .. "Despierta") then
		table.move(Vfx.cuerpo(familia .. "Despierta", op.claro), 1, 99, #trozos + 1, trozos)
	end
	local tam, medio = Vfx.mide(familia)
	local talla = largo / math.max(tam.X, tam.Y, tam.Z)
	local ancha = V(op.grueso or 1, op.grueso or 1, 1) -- las armas van a lo largo de Z
	local crece, puesta = op.crece or 0, 0
	for _, x in trozos do
		x.p.Parent = m
	end
	vivir(m, function()
		local r: { BasePart } = {}
		for i, x in trozos do
			r[i] = x.p
		end
		return r
	end, largo, op, quebrar, function(t, _, partes, cfs)
		local k = talla * (if t < crece then 0.2 + 0.8 * Marioneta.Curva.pasa(t / crece) else 1)
		local cf = op.donde(t)
		for _, x in trozos do
			if k ~= puesta then
				x.p.Size = x.tam * ancha * k
			end
			table.insert(partes, x.p)
			table.insert(cfs, cf * CFrame.new(x.base * ancha * k))
		end
		puesta = k
		return cf * CFrame.new(medio * k)
	end)
	return true
end

return Espiritu
