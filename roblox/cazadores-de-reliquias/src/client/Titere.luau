--!strict
-- Títere: un cuerpo de piezas sueltas (mallas de Blender o personajes de Roblox) movido con animaciones completas.
-- Vive sólo en la pantalla de cada quien. Cuándo pega lo decide el servidor: aquí la preparación se estira hasta ese
-- momento y el golpe sale a su velocidad natural. Las medidas van desde el piso, justo debajo del cuerpo; el frente es -Z.
local Titere = {}

-- e: cómo se llega a este cuadro. nil = parejo, "g" = rápido y frena, "s" = suave, "a" = acelera.
export type Cuadro = { t: number, a: { [string]: CFrame }, e: string? }
-- `carga`: cuándo termina de tomar vuelo. `golpe`: cuándo pega. `vel`: studs por segundo a los que no patina.
-- Las distancias de un clip (`vel`, `avance` y lo que se desplaza) son para un cuerpo con la cadera a 2 studs del piso.
export type Clip = { largo: number, bucle: boolean, golpe: number?, carga: number?, vel: number?, avance: number?, cuadros: { Cuadro } }
-- Lo que cuelga (capas, vendas) se queda atrás y rebota: `punta` va de su articulación a la orilla libre, `tope` son los grados que se abre.
-- Lo que flota (piedras, brasas) gira alrededor de su articulación y sube y baja.
export type Colgante = { punta: Vector3, tope: number, dura: number, atras: boolean }
export type Flotante = { eje: Vector3, gira: number, sube: number, fase: number }
export type Junta = { nombre: string, hijo: string, padre: string, lugar: CFrame, vuelta: CFrame, cuelga: Colgante?, flota: Flotante? }
export type Pieza = { p: BasePart, de: string, base: CFrame }
export type Andar = { quieto: Clip, camina: Clip, corre: Clip? }
-- Todo lo que sabe hacer un enemigo (lo arman Actores y Fieras). `gestos`: varias maneras del mismo aviso, que se van turnando. `flota`: qué tan alto
-- va del piso. `desdeCorrer` / `desdeCaminar`: el mismo movimiento arrancando desde esa postura. `fiera`: anda en cuatro patas.
export type Papel = {
	andar: Andar, gestos: { [string]: { Clip } }, cae: Clip, aterriza: Clip, flota: number?,
	desdeCorrer: { [Clip]: Clip }?, desdeCaminar: { [Clip]: Clip }?, fiera: boolean?,
}
type Cuelga = { punta: Vector3, largo: number, tope: number, dura: number, atras: boolean, q: Vector3?, v: Vector3 }
type Flota = { eje: Vector3, gira: number, sube: number, fase: number }
export type Titere = {
	juntas: { Junta }, piezas: { Pieza }, alto: number, escala: number, marcos: { [string]: CFrame },
	andar: Andar, fase: number, anda: number, reloj: number,
	accion: Clip?, inicio: number, real: number?, ritmo: number, queda: boolean,
	postura: { [string]: CFrame }, desde: { [string]: CFrame }, cambio: number, dura: number,
	cuelgan: { [string]: Cuelga }, flotan: { [string]: Flota },
	sacude: Vector3, sacudeV: Vector3, mira: Vector3?, atiende: boolean, cuello: Vector3, antes: CFrame?, inclina: Vector3, fiera: boolean,
	huellas: { Vector3 }, -- las patas de una fiera, como descansan en su modelo
}

local NADA = CFrame.new()
local PIERNAS = { Root = true, LeftHip = true, LeftKnee = true, LeftAnkle = true, RightHip = true, RightKnee = true, RightAnkle = true }
local PATAS = table.clone(PIERNAS) -- de una fiera: también las de adelante, y el lomo que las lleva
for _, nombre in { "Waist", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist" } do
	PATAS[nombre] = true
end

-- Lee un cuerpo ya preparado por el servidor (Plantillas): cada pieza dice de qué parte cuelga y dónde descansa.
function Titere.leer(m: Model): ({ Junta }, { Pieza })
	local sueltas: { Junta }, piezas: { Pieza } = {}, {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local base, junta = p:GetAttribute("Base"), p:GetAttribute("Junta")
			if typeof(base) ~= "CFrame" then
				continue
			end
			local de = p:GetAttribute("De")
			table.insert(piezas, { p = p, de = if type(de) == "string" then de else p.Name, base = base })
			local pivote, padre = p:GetAttribute("Pivote"), p:GetAttribute("Padre")
			if type(junta) == "string" and typeof(pivote) == "Vector3" then
				local lugar = CFrame.new(pivote)
				-- lo escribe Plantillas: (tope, dura, atrás) de lo que cuelga y (gira, sube, fase) de lo que flota
				local punta, blando = p:GetAttribute("Cuelga"), p:GetAttribute("Blando")
				local eje, vaiven = p:GetAttribute("Flota"), p:GetAttribute("Vaiven")
				table.insert(sueltas, {
					nombre = junta, hijo = p.Name, padre = if type(padre) == "string" then padre else "", lugar = lugar, vuelta = lugar:Inverse(),
					cuelga = if typeof(punta) == "Vector3" and typeof(blando) == "Vector3" then { punta = punta, tope = blando.X, dura = blando.Y, atras = blando.Z > 0 } else nil,
					flota = if typeof(eje) == "Vector3" and typeof(vaiven) == "Vector3" then { eje = eje, gira = vaiven.X, sube = vaiven.Y, fase = vaiven.Z } else nil,
				})
			end
		end
	end
	-- cada quien después de aquello de lo que cuelga
	local orden: { Junta }, puestas: { [string]: boolean } = {}, { [""] = true }
	repeat
		local quedaban = #sueltas
		for i = #sueltas, 1, -1 do
			local j = sueltas[i]
			if puestas[j.padre] then
				puestas[j.hijo] = true
				table.insert(orden, j)
				table.remove(sueltas, i)
			end
		end
	until #sueltas == 0 or #sueltas == quedaban
	return orden, piezas
end

-- `alto`: lo que mide el cuerpo ya agrandado.
function Titere.nuevo(juntas: { Junta }, piezas: { Pieza }, alto: number, andar: Andar): Titere
	local cadera = alto * 0.4
	for _, j in juntas do
		if j.nombre == "LeftHip" then
			cadera = j.lugar.Y
		end
	end
	local t: Titere = {
		juntas = juntas, piezas = piezas, alto = alto, escala = cadera / 2, marcos = {}, andar = andar, fase = 0, anda = 0, reloj = 0,
		accion = nil, inicio = 0, real = nil, ritmo = 1, queda = false, postura = {}, desde = {}, cambio = -1, dura = 0.1,
		cuelgan = {}, flotan = {}, sacude = Vector3.zero, sacudeV = Vector3.zero, mira = nil, atiende = false, cuello = Vector3.zero, antes = nil, inclina = Vector3.zero,
		fiera = false, huellas = {},
	}
	for _, j in juntas do
		local cu, fl = j.cuelga, j.flota
		if cu then
			Titere.colgar(t, j.hijo, cu.punta, cu.tope, cu.dura, cu.atras)
		elseif fl then
			Titere.flotar(t, j.hijo, fl.eje, fl.gira, fl.sube, fl.fase)
		end
	end
	return t
end

-- Una pieza que cuelga: `punta` es a dónde apunta en reposo (desde su articulación). `atras`: no se mete en el cuerpo.
function Titere.colgar(t: Titere, hijo: string, punta: Vector3, tope: number, dura: number, atras: boolean)
	t.cuelgan[hijo] = { punta = punta, largo = math.max(0.1, punta.Magnitude), tope = math.rad(tope), dura = dura, atras = atras, q = nil, v = Vector3.zero }
end

function Titere.flotar(t: Titere, hijo: string, eje: Vector3, gira: number, sube: number, fase: number)
	t.flotan[hijo] = { eje = eje.Unit, gira = gira, sube = sube, fase = fase }
end

local function guardarPostura(t: Titere, dura: number)
	t.desde = table.clone(t.postura)
	t.cambio, t.dura = t.reloj, dura
end

-- Hace una acción completa. `real`: en cuántos segundos ocurre de verdad el golpe. `queda`: se congela en el último cuadro.
function Titere.hacer(t: Titere, clip: Clip, real: number?, entra: number?, ritmo: number?, queda: boolean?)
	guardarPostura(t, entra or 0.12)
	t.accion, t.inicio, t.real, t.ritmo, t.queda = clip, t.reloj, real, ritmo or 1, queda == true
end

function Titere.soltar(t: Titere, sale: number?)
	if t.accion then
		guardarPostura(t, sale or 0.25)
		t.accion = nil
	end
end

-- Golpe recibido: el cuerpo se dobla hacia donde lo empujan y regresa.
function Titere.sacudir(t: Titere, haciaDonde: Vector3, fuerza: number)
	local m = t.antes
	local d = if m then m:VectorToObjectSpace(haciaDonde) else haciaDonde
	t.sacudeV += Vector3.new(d.Z, 0, -d.X) * fuerza
end

-- En qué momento del clip vamos: el vuelo se estira, el golpe no.
local function momento(t: Titere, c: Clip, e: number): number
	local g, real = c.golpe, t.real
	if not g or not real then
		return e * t.ritmo
	end
	local carga = math.min(c.carga or g * 0.7, g - 0.03)
	local filo = math.min(g - carga, real * 0.45)
	local prepara = real - filo
	if e < prepara then
		return carga * (1 - (1 - e / prepara) ^ 1.4) -- toma la postura pronto y espera tenso
	elseif e < real then
		return carga + (e - prepara) / filo * (g - carga)
	end
	return g + (e - real) * t.ritmo
end
Titere.momento = momento

local function buscar(c: Clip, t: number): (Cuadro, Cuadro, number)
	local cs = c.cuadros
	local n = #cs
	if t <= cs[1].t then
		return cs[1], cs[1], 0
	elseif t >= cs[n].t then
		return cs[n], cs[n], 0
	end
	local a, b = 1, n
	while b - a > 1 do
		local m = (a + b) // 2
		if cs[m].t <= t then
			a = m
		else
			b = m
		end
	end
	local f = (t - cs[a].t) / math.max(1e-4, cs[b].t - cs[a].t)
	local e = cs[b].e
	if e == "g" then
		f = 1 - (1 - f) * (1 - f)
	elseif e == "s" then
		f = f * f * (3 - 2 * f)
	elseif e == "a" then
		f = f * f
	end
	return cs[a], cs[b], f
end

local function poner(c: Clip, t: number, junta: string): CFrame
	local a, b, f = buscar(c, t)
	local x, y = a.a[junta] or NADA, b.a[junta] or NADA
	return if f <= 0 then x elseif f >= 1 then y else x:Lerp(y, f)
end
Titere.poner = poner

local function copia(c: Clip, cuadros: { Cuadro }): Clip
	return { largo = c.largo, bucle = c.bucle, golpe = c.golpe, carga = c.carga, vel = c.vel, avance = c.avance, cuadros = cuadros }
end
-- Un clip nuevo con las piernas de uno y el cuerpo de otro (correr con los brazos de una momia, por ejemplo).
function Titere.combinar(piernas: Clip, arriba: Clip): Clip
	local cuadros: { Cuadro } = {}
	for _, q in piernas.cuadros do
		local a: { [string]: CFrame } = {}
		local cuando = q.t / piernas.largo * arriba.largo
		for junta in arriba.cuadros[1].a do
			a[junta] = poner(arriba, cuando, junta)
		end
		for junta in PIERNAS do
			a[junta] = q.a[junta]
		end
		table.insert(cuadros, { t = q.t, a = a, e = q.e })
	end
	return copia(piernas, cuadros)
end
-- El mismo clip con un giro fijo en algunas articulaciones: `antes` gira desde el lado del cuerpo; `despues`, desde la pieza que mueve.
function Titere.ajustar(c: Clip, antes: { [string]: CFrame }?, despues: { [string]: CFrame }?): Clip
	local cuadros: { Cuadro } = {}
	for _, q in c.cuadros do
		local a = table.clone(q.a)
		for junta, g in antes or {} do
			a[junta] = g * (a[junta] or NADA)
		end
		for junta, g in despues or {} do
			a[junta] = (a[junta] or NADA) * g
		end
		table.insert(cuadros, { t = q.t, a = a, e = q.e })
	end
	return copia(c, cuadros)
end
-- Sólo un pedazo: de `desde` a `hasta`. Con `golpe` y `carga` se dice qué golpe de una serie es (en la hora del clip completo).
function Titere.tramo(c: Clip, desde: number, hasta: number, carga: number?, golpe: number?): Clip
	local cuadros: { Cuadro } = {}
	local function en(t: number)
		local a: { [string]: CFrame } = {}
		for junta in c.cuadros[1].a do
			a[junta] = poner(c, t, junta)
		end
		table.insert(cuadros, { t = t - desde, a = a })
	end
	en(desde)
	for _, q in c.cuadros do
		if q.t > desde + 0.005 and q.t < hasta - 0.005 then
			table.insert(cuadros, { t = q.t - desde, a = q.a, e = q.e })
		end
	end
	en(hasta)
	local g, k = golpe or c.golpe, carga or c.carga
	return {
		largo = hasta - desde, bucle = false, golpe = if g then g - desde else nil, carga = if k then k - desde else nil, vel = c.vel, avance = c.avance,
		cuadros = cuadros,
	}
end

-- Uno tras otro; el golpe es el del segundo y todo lo de antes es preparación.
function Titere.unir(a: Clip, b: Clip): Clip
	local cuadros = table.clone(a.cuadros)
	for i, q in b.cuadros do
		if i > 1 then
			table.insert(cuadros, { t = a.largo + q.t, a = q.a, e = q.e })
		end
	end
	return {
		largo = a.largo + b.largo, bucle = false, golpe = if b.golpe then a.largo + b.golpe else nil, carga = a.largo + (b.carga or 0), vel = nil,
		avance = b.avance, cuadros = cuadros,
	}
end

local function entre(a: Vector3, b: Vector3, tope: number): CFrame -- giro que lleva a hasta b, sin pasar de `tope`
	local eje = a:Cross(b)
	local seno, coseno = eje.Magnitude, a:Dot(b)
	if seno < 1e-5 then
		return NADA
	end
	return CFrame.fromAxisAngle(eje.Unit, math.min(math.atan2(seno, coseno), tope))
end

-- Un cuadro: calcula dónde va cada pieza y lo agrega a `partes` y `cfs`. `suelo`: el punto del piso bajo el cuerpo.
function Titere.paso(t: Titere, suelo: CFrame, velocidad: number, dt: number, partes: { BasePart }, cfs: { CFrame })
	local paso = math.min(dt, 0.1)
	t.reloj += paso
	local s, an = t.escala, t.andar
	local antes = t.antes
	local salto = antes ~= nil and (antes.Position - suelo.Position).Magnitude > 12 + velocidad * paso * 2 -- apareció en otro lado

	-- caminar: la fase avanza con la distancia para que los pies no patinen
	local camina, corre = an.camina, an.corre
	local vC, vR = (camina.vel or 5) * s, if corre then (corre.vel or 12) * s else 1e9
	local aCorrer = if corre then math.clamp((velocidad - vC * 1.25) / math.max(0.1, vR * 0.85 - vC * 1.25), 0, 1) else 0
	local zancada = vC * camina.largo
	if corre then
		zancada += (vR * corre.largo - zancada) * aCorrer
	end
	t.fase = (t.fase + velocidad * paso / math.max(0.1, zancada)) % 1
	t.anda += (math.clamp(velocidad / (vC * 0.45), 0, 1) - t.anda) * (1 - math.exp(-9 * paso))
	local anda = if t.anda < 0.01 then 0 elseif t.anda > 0.99 then 1 else t.anda

	-- acción
	local accion, cuando = t.accion, 0
	if accion then
		cuando = momento(t, accion, t.reloj - t.inicio)
		if cuando >= accion.largo then
			if accion.bucle then
				cuando %= accion.largo
			elseif t.queda then
				cuando = accion.largo
			else
				Titere.soltar(t, 0.3)
				accion = nil
			end
		end
	end
	local pega = if accion then accion.golpe else nil
	local libera = if pega and cuando > pega + 0.12 then math.clamp((cuando - pega - 0.12) / 0.25, 0, 1) * anda else 0 -- ya pegó y avanza: sueltan las piernas
	local mezcla = if t.dura > 0 then math.clamp((t.reloj - t.cambio) / t.dura, 0, 1) else 1
	mezcla = mezcla * mezcla * (3 - 2 * mezcla)

	-- golpe recibido e inclinación al arrancar, frenar y girar. El resorte avanza de a poquito: de una décima de segundo en una décima (un
	-- enemigo lejano, en un celular a 30 cuadros) el sacudón crecía en vez de pasarse, hasta dejarlo sin torso
	local k, v, veces = t.sacude, t.sacudeV, math.ceil(paso / 0.034)
	for _ = 1, veces do
		v += (k * -190 - v * 15) * (paso / veces)
		k += v * (paso / veces)
	end
	t.sacude, t.sacudeV = k, v
	if antes and not salto and paso > 0 then
		local va = suelo:VectorToObjectSpace(suelo.Position - antes.Position) / paso / math.max(1, vC)
		local giro = antes.LookVector:Cross(suelo.LookVector).Y / paso
		local quiere = Vector3.new(math.clamp(va.Z, -1.4, 1.4) * 0.07, 0, math.clamp(giro * 0.05, -0.16, 0.16))
		t.inclina = t.inclina:Lerp(quiere, 1 - math.exp(-7 * paso))
	end

	-- la cabeza sigue a quien tiene enfrente
	local quiereCuello = Vector3.zero
	local mira = t.mira
	if mira and (not accion or t.atiende) then -- `atiende`: aunque esté haciendo algo (platicando)
		local d = suelo:PointToObjectSpace(mira) - Vector3.new(0, t.alto * 0.88, 0)
		local lado = math.atan2(-d.X, -d.Z)
		if math.abs(lado) < 1.75 then
			quiereCuello = Vector3.new(math.clamp(math.atan2(d.Y, math.max(1, Vector2.new(d.X, d.Z).Magnitude)), -0.5, 0.35), math.clamp(lado, -0.95, 0.95), 0)
		end
	end
	t.cuello = t.cuello:Lerp(quiereCuello, 1 - math.exp(-5 * paso))

	local marcos, postura = t.marcos, t.postura
	local fiera = t.fiera
	local sueltan = if fiera then PATAS else PIERNAS
	marcos[""] = suelo
	local quieto = an.quieto
	local tQuieto = t.reloj % quieto.largo
	for _, j in t.juntas do
		local nombre = j.nombre
		local T = poner(quieto, tQuieto, nombre)
		if anda > 0 then
			local c = poner(camina, t.fase * camina.largo, nombre)
			if corre and aCorrer > 0 then
				c = c:Lerp(poner(corre, t.fase * corre.largo, nombre), aCorrer)
			end
			T = T:Lerp(c, anda)
		end
		if accion then
			local a = poner(accion, cuando, nombre)
			T = if libera > 0 and sueltan[nombre] then a:Lerp(T, libera) else a
		end
		if mezcla < 1 then
			T = (t.desde[nombre] or T):Lerp(T, mezcla)
		end
		postura[nombre] = T
		if fiera then -- en cuatro patas se dobla el cuello; el cuerpo sólo se ladea, para que las de adelante no se despeguen
			if nombre == "Root" then
				T *= CFrame.Angles(t.sacude.X * 0.3 + t.inclina.X * 0.5, 0, t.sacude.Z * 0.45 + t.inclina.Z * 0.7)
			elseif nombre == "Cuello" then
				T = CFrame.Angles(t.sacude.X + t.cuello.X * 0.4, t.cuello.Y * 0.45, t.sacude.Z) * T
			elseif nombre == "Neck" then
				T = CFrame.Angles(t.sacude.X * 0.6 + t.cuello.X * 0.6, t.cuello.Y * 0.4, t.sacude.Z * 0.5) * T
			end
		elseif nombre == "Waist" then
			T = CFrame.Angles(t.sacude.X + t.inclina.X, t.cuello.Y * 0.25, t.sacude.Z + t.inclina.Z) * T
		elseif nombre == "Neck" then
			T = CFrame.Angles(t.sacude.X * 0.7 + t.cuello.X, t.cuello.Y * 0.75, t.sacude.Z * 0.7) * T
		end
		local d = T.Position
		if d.X ~= 0 or d.Y ~= 0 or d.Z ~= 0 then -- lo que se desplaza va con el tamaño del cuerpo
			T = CFrame.new(d * s) * T.Rotation
		end
		local padre = marcos[j.padre] or suelo
		local M = padre * j.lugar * T * j.vuelta
		local cu, fl = t.cuelgan[j.hijo], t.flotan[j.hijo]
		if cu then
			local pivote = (padre * j.lugar).Position
			local natural = padre:VectorToWorldSpace(cu.punta)
			local meta = pivote + (natural * 0.55 + Vector3.new(0, -cu.largo, 0) * 0.45).Unit * cu.largo -- el peso la endereza
			local q = cu.q
			if not q or salto or (q - pivote).Magnitude > cu.largo * 4 then
				q, cu.v = meta, Vector3.zero
			end
			local punta = q :: Vector3
			for _ = 1, if paso > 0.02 then 2 else 1 do
				local h = if paso > 0.02 then paso / 2 else paso
				cu.v += ((meta - punta) * cu.dura - cu.v * (cu.dura ^ 0.5 * 0.9)) * h
				punta += cu.v * h
			end
			local mueve = padre:VectorToObjectSpace(punta - pivote)
			if cu.atras and mueve.Z < cu.punta.Z then
				mueve = Vector3.new(mueve.X, mueve.Y, cu.punta.Z)
			end
			local hacia = padre:VectorToWorldSpace(mueve).Unit
			cu.q = pivote + hacia * cu.largo
			M = CFrame.new(pivote) * entre(natural.Unit, hacia, cu.tope) * CFrame.new(-pivote) * padre
		elseif fl then
			local giro = CFrame.fromAxisAngle(fl.eje, t.reloj * fl.gira + fl.fase)
			M = padre * j.lugar * CFrame.new(0, math.sin(t.reloj * 1.7 + fl.fase) * fl.sube, 0) * T * giro * j.vuelta
		end
		marcos[j.hijo] = M
	end
	t.antes = suelo
	for _, z in t.piezas do
		table.insert(partes, z.p)
		table.insert(cfs, (marcos[z.de] or suelo) * z.base)
	end
end

-- Dónde está ahora un punto de una pieza (para fuego en la espada, brillo en los ojos…).
function Titere.punto(t: Titere, hijo: string, p: Vector3): Vector3
	local m = t.marcos[hijo]
	return if m then m:PointToWorldSpace(p) else p
end

-- Dónde tenía cada pata una fiera en el último cuadro: primero las dos de adelante. nil si todavía no da ni un paso.
local HUELLAS = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }
function Titere.patas(t: Titere): { Vector3 }?
	if #t.huellas == 0 then
		for _, nombre in HUELLAS do
			for _, z in t.piezas do
				if z.de == nombre then
					table.insert(t.huellas, z.base.Position)
					break
				end
			end
		end
	end
	if not t.antes or #t.huellas ~= #HUELLAS then
		return nil
	end
	local estan = table.create(#HUELLAS, Vector3.zero)
	for i, en in t.huellas do
		estan[i] = Titere.punto(t, HUELLAS[i], en)
	end
	return estan
end

return Titere
