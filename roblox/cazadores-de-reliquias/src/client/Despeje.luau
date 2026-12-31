--!strict
-- Que nada te tape la pelea. Lo que queda entre la cámara y tú, o entre la cámara y el rival al que le vas a pegar, se vuelve casi
-- transparente hasta que deja de estorbar: hojas, troncos, postes, columnas, lápidas. Para la cámara de Roblox lo delgado tampoco
-- existe: con un poste a la espalda se queda donde está en vez de pegarse de golpe a tu cabeza. Los muros sí la detienen, como siempre;
-- las columnas gruesas también, y sólo se aclaran cuando las tiene pegadas. En las salas de los jefes nada la detiene (ver SUELTOS y MUROS).
-- Es sólo dibujo de esta pantalla: los golpes y los choques siguen siendo los del servidor.
local CollectionService = game:GetService("CollectionService")
local Despeje = {}
local V = Vector3.new

-- Lo que tiene hojas: desde qué parte de su alto empiezan (más abajo sólo está su tronco). El pasto y las flores no llegan a estorbar.
local HOJAS: { [string]: number } = {
	ArbolA = 0.42, ArbolB = 0.45, ArbolC = 0.35, Palmera = 0.6, Platanera = 0.3, ArbolBrasa = 0.4, ArbolMuerto = 0.45, ArceRojo = 0.35, ArceChico = 0.3,
	PinoNieveA = 0.1, PinoNieveB = 0.12, PinoNieveC = 0.08, PinoSeco = 0.4,
	Bambu = 0, MataA = 0, MataB = 0, Helecho = 0, HojaGigante = 0, MataFlor = 0, Junco = 0,
}
local ANCHO, ALTO = 7, 3 -- lo delgado: hasta cuánto mide de lado a lado, y desde qué alto cuenta
local GRANDE = 28.5 -- una pieza más ancha que esto no se aclara por un pedacito que estorbe
local VELO_HOJAS, VELO_DURO = 0.82, 0.78 -- qué tan transparente se vuelve
-- Hay cosas delgadas y otras que no (una torre: sus patas y su piso). De éstas, lo delgado cuenta aparte.
local TAMBIEN: { [string]: boolean } = { Atalaya = true, Toldo = true, Pabellon = true, Tendedero = true, TorreHelada = true }
-- Lo que rodea a los campamentos: se aclara aunque sea ancho, que ahí es donde más se pelea.
local ENTERAS: { [string]: boolean } = { Reja = true, Empalizada = true, Tienda = true, EsfingeChica = true, Carreta = true, MuroHelado = true, MuroHeladoRoto = true, TiendaNieve = true, Trineo = true }
-- Las columnas gruesas de las salas de los jefes y las rocas sueltas: detienen a la cámara, pero pegadas a ella taparían media pantalla.
local GRUESAS: { [string]: boolean } = {
	Pilar = true, PilarG = true, PilarGB = true, PilarTumba = true, Columna = true, PenascoA = true, PenascoB = true, BasaltoA = true, BasaltoB = true, BasaltoC = true,
	RocaNieveA = true, RocaNieveB = true, RocaNieveC = true, EstatuaHieloA = true, EstatuaHieloB = true,
}

-- ===== Las salas de los jefes =====
-- Ahí la cámara va lejos de ti y la pelea te arrincona: si cada columna y cada muro la detuvieran, brincaría a tu nuca a cada rato (en la
-- Fundición, el Nido y la Fosa pasaba en una de cada cinco miradas). Así que lo atraviesa todo.
-- Lo suelto se aclara si queda en medio o pegado a ella, choque o no:
local SUELTOS: { [string]: boolean } = {
	ColumnaAlba = true, ColumnaRotaAlba = true, OfrendaAlbaA = true, OfrendaAlbaB = true, OfrendaAlbaC = true, CaballeroAlbaA = true, CaballeroAlbaB = true, -- Alba
	EspadonAlbaA = true, EspadonAlbaB = true, EspadonAlbaC = true, EspadonAlbaD = true, EspadonAlbaE = true,
	PilarTumba = true, AnubisT = true, AtaudT = true, CofreT = true, VasosT = true, TapaFaraon = true, MontonA = true, MontonB = true, -- el Faraón
	ColumnaF = true, ColumnaRota = true, ChatarraA = true, ChatarraB = true, Crisol = true, Gancho = true, JaulaF = true, -- el Autómata
	ArmasF = true, ParapetoF = true, Catapulta = true, TorreAsedio = true, Arcos = true, EstandarteF = true, EspadaGigante = true, -- el Señor de la Guerra
	ColumnaN = true, ColumnaNRota = true, NidoGrande = true, PlumaPetrea = true, MontonCeniza = true, HuevoFosil = true, PlumaEterna = true, -- el Fénix
	ColumnaMar = true, ColumnaMarRota = true, AnclaMar = true, CostillasMar = true, CoralRojo = true, CoralAbanico = true, FarolMar = true, TesoroMar = true, GaleonRoto = true, -- el Leviatán
	PilarDragon = true, PilarDragonRoto = true, LeonRoto = true, CampanaMarco = true, FarolPiedra = true, Pabellon = true, -- el Dragón
	ColumnaCielo = true, ColumnaCieloRota = true, EsquinaCielo = true, CaraCaida = true, ManoCaida = true, ArcoRegreso = true, Pedestal = true, BraseroCielo = true, -- el Dios Olvidado
}
local DE_CONJUNTO: { [string]: boolean } = { TapaFaraon = true, AtaudT = true } -- las que pone una sala armada con muchas piezas: cada una cuenta por su lado
-- Los muros, y lo que cuelga de ellos, sólo tienen cara hacia la sala (su -Z): en cuanto la cámara les queda detrás dejan de dibujarse. El
-- número: a cuántos studs del centro de la pieza está esa cara; lo que sale más allá es relieve.
local CARA = 3.5
local MUROS: { [string]: number } = {
	MuroAlbaA = CARA, MuroAlbaB = CARA, AlaAlbaA = CARA, AlaAlbaB = CARA, PuertaAlba = 5.2, Umbral = CARA,
	ParedTumba = CARA, -- (la Tumba es un cuarto cerrado: sus muros sí detienen a la cámara, y sus relieves nunca se quitan)
	ParedA = CARA, ParedB = CARA, TuboF = CARA, EngraneMayor = CARA, EngraneMedio = CARA,
	TorreGuerra = CARA, MurallaGuerra = CARA, MurallaF = CARA, MurallaFB = CARA, TorreF = CARA, TorreFTramo = CARA, Ciudadela = -1.5, BocaLava = CARA, CaidaLava = CARA, Pendon = CARA,
	CraterA = CARA, CraterB = CARA, Colada = CARA, MuroMarA = CARA, MuroMarB = CARA, Cascada = CARA, MuroJadeA = CARA, MuroJadeB = CARA, PuertaLuna = CARA, EstandarteJade = CARA,
	BarandalCielo = CARA, BarandalRoto = CARA, Trono = CARA,
	PiedraTridente = -3.9, -- la almeja de la gruta: su valva está parada atrás, y si volteas a la salida la cámara se le va a la espalda
}

type Caja = { cf: CFrame, medio: Vector3 }
-- `gruesa`: detiene a la cámara; sólo se aclara si la tiene pegada. `ancho`: lo que más mide de lado, que es lo que puede llegar a tapar.
-- `suelto`: es de una sala de jefe, y la cámara se le puede meter adentro.
type Estorbo = { partes: { BasePart }, velos: number, velo: number, centro: Vector3, radio: number, medio: number, ancho: number, cajas: { Caja }?, gruesa: boolean?, suelto: boolean? }
local estorbos: { Estorbo } = {}
local deQuien: { [BasePart]: { Estorbo } } = {} -- un árbol cuenta dos veces: por su copa y por su tronco
local function apuntar(x: Estorbo)
	table.insert(estorbos, x)
	for _, p in x.partes do
		local suyos = deQuien[p] or {}
		table.insert(suyos, x)
		deQuien[p] = suyos
	end
end
-- Cada pieza queda como diga el que más la aclara: que la copa ya no estorbe no quita que el tronco siga estorbando. Lo encendido se apaga
-- todavía más: el símbolo de una columna ya aclarada seguía brillando encima de ti.
local function pintar(x: Estorbo)
	for _, p in x.partes do
		local velo = 0
		for _, y in deQuien[p] do
			velo = math.max(velo, y.velo)
		end
		p.LocalTransparencyModifier = if p.Material == Enum.Material.Neon then velo * (1.9 - 0.9 * velo) else velo
	end
end

-- Cuánto mide de lado a lado. Lo que está de pie, por sus propios lados: girado sobre sí mismo no engorda. (Medido por los del mundo, un
-- árbol a 45° parecía demasiado ancho, y ni él ni el campanario se aclaraban.) Lo acostado, por lo que ocupa.
local function abarca(cf: CFrame, t: Vector3): Vector3
	if math.abs(cf.YVector.Y) > 0.7 then
		return t
	end
	local a, b, c = cf.XVector * t.X, cf.YVector * t.Y, cf.ZVector * t.Z
	return V(math.abs(a.X) + math.abs(b.X) + math.abs(c.X), math.abs(a.Y) + math.abs(b.Y) + math.abs(c.Y), math.abs(a.Z) + math.abs(b.Z) + math.abs(c.Z))
end

-- Una planta que alguien acaba de poner. `que`: cuál es.
function Despeje.hojas(que: string, partes: { BasePart })
	local desde = HOJAS[que]
	local p = partes[1]
	if not desde or not p then
		return
	end
	local alto = p.Size.Y
	apuntar({
		partes = partes, velos = VELO_HOJAS, velo = 0, cajas = nil,
		centro = p.Position + V(0, alto * desde / 2, 0), radio = math.max(p.Size.X, p.Size.Z) / 2, medio = alto * (1 - desde) / 2, ancho = 0,
	})
end

-- Una pieza que se acaba de poner. Si es un muro de las salas, desde dónde se le ve la cara.
type Muro = { partes: { BasePart }, cara: Vector3, adentro: Vector3, velo: number, dibujado: boolean }
local muros: { Muro } = {}
function Despeje.pieza(que: string, partes: { BasePart })
	local p, sale = partes[1], MUROS[que]
	if not p then
		return
	elseif DE_CONJUNTO[que] then
		Despeje.solido(que, {}, partes)
	elseif sale then
		local adentro = p.CFrame.LookVector
		local hasta = -1e9
		for _, q in partes do
			hasta = math.max(hasta, (q.Position - p.Position):Dot(adentro) + q.Size.Z / 2)
		end
		table.insert(muros, { partes = partes, cara = p.Position + adentro * math.min(hasta, sale), adentro = adentro, velo = 0, dibujado = false })
	end
end
-- Las cascadas de lava de la fortaleza las pone el servidor, y su dibujo va aparte (ver Mosaicos).
local function cascada(p: Instance)
	if p.Name == "CaidaLava" and p:IsA("BasePart") then
		Despeje.pieza(p.Name, { p })
		muros[#muros].dibujado = true
	elseif p.Name == "CortinaGruta" and p:IsA("BasePart") then -- al revés: se quita cuando ya la pasaste y la cámara se quedó afuera
		table.insert(muros, { partes = { p }, cara = p.Position, adentro = -p.CFrame.LookVector, velo = 0, dibujado = true })
	end
end

-- Algo del mapa que ya se vistió: `bloques` son los que chocan (y que ya no se ven) y `partes` lo que se ve en su lugar. Devuelve los
-- bloques que la cámara debe pasar por alto.
function Despeje.solido(que: string, bloques: { BasePart }, partes: { BasePart }): { [BasePart]: boolean }
	local pasan: { [BasePart]: boolean } = {}
	local delgados: { BasePart }, todos = {}, true
	local gruesos: { BasePart } = {}
	local suelto = SUELTOS[que]
	for _, b in bloques do
		if b.CanCollide then
			local t = abarca(b.CFrame, b.Size)
			if MUROS[que] then
				pasan[b] = true
			elseif t.Y < ALTO then
				continue -- una base o un escalón no estorban
			elseif (suelto or ENTERAS[que] or t.X <= ANCHO and t.Z <= ANCHO) and not b:FindFirstChildWhichIsA("Decal") then
				table.insert(delgados, b)
			else
				todos = false
				table.insert(gruesos, b)
			end
		end
	end
	if MUROS[que] then
		return pasan
	end
	if suelto and #delgados == 0 then -- se atraviesa: cuenta lo que se ve
		for _, p in partes do
			if abarca(p.CFrame, p.Size).Y >= ALTO then
				table.insert(delgados, p)
			end
		end
	end
	local gruesa = not (todos or TAMBIEN[que])
	if gruesa then
		if not GRUESAS[que] then
			return pasan
		end
		table.move(gruesos, 1, #gruesos, #delgados + 1, delgados)
	end
	if #delgados == 0 or #partes == 0 then
		return pasan
	end
	local centro, cajas: { Caja } = Vector3.zero, {}
	for _, p in partes do
		local t = abarca(p.CFrame, p.Size)
		if math.max(t.X, t.Z) > GRANDE and not suelto then
			return pasan
		end
	end
	for _, b in delgados do
		if not gruesa then
			pasan[b] = true
		end
		centro += b.Position / #delgados
		table.insert(cajas, { cf = b.CFrame, medio = b.Size / 2 })
	end
	local radio, ancho = 0, 0
	for _, b in delgados do
		local t = abarca(b.CFrame, b.Size)
		radio = math.max(radio, (b.Position - centro).Magnitude + b.Size.Magnitude / 2)
		ancho = math.max(ancho, t.X, t.Z)
	end
	if suelto then -- una espada clavada o el marco de una campana chocan mucho menos de lo que se ven
		for _, p in partes do
			local t = abarca(p.CFrame, p.Size)
			ancho = math.max(ancho, t.X, t.Z)
		end
	end
	apuntar({ partes = partes, velos = VELO_DURO, velo = 0, cajas = cajas, centro = centro, radio = radio, medio = radio, ancho = ancho, gruesa = gruesa, suelto = suelto })
	return pasan
end

-- ¿Se atraviesa en la línea que va del ojo (`ojo`) hasta `ojo + va`? De cerca tapa más: ahí basta con que le pase junto.
local NADA, UNO = V(1e-5, 1e-5, 1e-5), Vector3.one
local function tapa(x: Estorbo, ojo: Vector3, va: Vector3, largo: number): boolean
	local lejos = x.centro - ojo
	local k = math.clamp(lejos:Dot(va) / largo, 0, 1)
	local p = ojo + va * k - x.centro
	local aire = 1.5 * (1 - k)
	if not x.cajas then
		return math.abs(p.Y) < x.medio + 0.6 + aire and p.X * p.X + p.Z * p.Z < (x.radio * 0.9 + aire) ^ 2
	end
	if p:Dot(p) > (x.radio + 2) ^ 2 then
		return false
	end
	for _, c in x.cajas do
		local o, d, medio = c.cf:PointToObjectSpace(ojo), c.cf:VectorToObjectSpace(va) + NADA, c.medio + UNO * (0.25 + aire)
		local a, b = (-medio - o) / d, (medio - o) / d
		local entra = math.max(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z))
		local sale = math.min(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z))
		if entra <= sale and sale > 0 and entra < 0.97 then
			return true
		end
	end
	return false
end
-- ¿Lo tiene la cámara pegado? Un poste a tres pasos ocupa media pantalla aunque no esté en medio, y una columna gruesa, a diez. Así que cuenta
-- desde vez y media lo que mide de ancho, sin pasar de `tope`: lo que ya te queda más cerca a ti que a ella no se toca.
local PEGADO, DE_ANCHO, DE_LEJOS, MAXIMO = 4.5, 1.5, 0.55, 16
local function encima(x: Estorbo, ojo: Vector3, tope: number): boolean
	local lejos = x.centro - ojo
	if not x.cajas then
		local aire = 1 + (tope - PEGADO) / 2
		return math.abs(lejos.Y) < x.medio + aire and lejos.X * lejos.X + lejos.Z * lejos.Z < (x.radio * 0.8 + 0.5 + aire) ^ 2
	end
	local cerca = math.clamp(x.ancho * DE_ANCHO, PEGADO, tope)
	if lejos:Dot(lejos) > (x.radio + cerca) ^ 2 then
		return false
	end
	for _, c in x.cajas do
		local va = c.cf * c.cf:PointToObjectSpace(ojo):Max(-c.medio):Min(c.medio) - ojo -- a lo más cercano de la caja
		if va:Dot(va) < cerca * cerca then
			return true
		end
	end
	return false
end

-- ¿Se le está metiendo la cámara? 1: ya está adentro; 0: le falta más de un paso. Vista por dentro es una reja de color que pinta toda la
-- pantalla (la Pluma Eterna, al llegar con el Fénix).
local PASO = 2.5
local function metida(x: Estorbo, ojo: Vector3): number
	local mas = 0
	for _, p in x.partes do
		local o, medio = p.CFrame:PointToObjectSpace(ojo), p.Size / 2
		mas = math.max(mas, math.clamp(1 - math.max(math.abs(o.X) - medio.X, math.abs(o.Y) - medio.Y, math.abs(o.Z) - medio.Z) / PASO, 0, 1))
	end
	return mas
end

-- A quién le vas a pegar (la flecha del celular, o el enemigo más a la mano en PC). nil: a nadie.
local rival: BasePart? = nil
function Despeje.rival(p: BasePart?)
	rival = p
end

-- Las llamas de antorchas y braseros siempre te dan la cara: con la cámara a un paso, una sola llena media pantalla. La que ocupe casi la
-- mitad del alto de tu vista se empieza a aclarar, y a un paso ya casi no se ve.
type Llama = { lado: number, velo: number }
local llamas: { [ParticleEmitter]: Llama } = {}
local LLENA, TODA, VELO_LLAMA = 0.45, 0.8, 0.985
local function llama(e: Instance)
	if e:IsA("ParticleEmitter") then
		local lado = e:GetAttribute("Lado")
		llamas[e] = { lado = if type(lado) == "number" then lado else 6, velo = 0 }
	end
end
CollectionService:GetInstanceAddedSignal("Llama"):Connect(llama)
for _, e in CollectionService:GetTagged("Llama") do
	llama(e)
end
CollectionService:GetInstanceAddedSignal("Mosaico"):Connect(cascada)
for _, p in CollectionService:GetTagged("Mosaico") do
	cascada(p)
end
local function suelta(p: Instance) -- (ver Obra.muro)
	if p:IsA("BasePart") then
		Despeje.pieza(p.Name, { p })
	end
end
CollectionService:GetInstanceAddedSignal("Muro"):Connect(suelta)
for _, p in CollectionService:GetTagged("Muro") do
	suelta(p)
end
local function mirarLlamas(ojo: Vector3, campo: number, paso: number)
	local alto = 2 * math.tan(math.rad(campo / 2)) -- lo que cabe a lo alto, a un stud de la cámara
	for e, x in llamas do
		local base = e.Parent
		if not base then
			llamas[e] = nil -- se apagó para siempre
		elseif base:IsA("Attachment") then
			local ocupa = x.lado / (alto * math.max(0.5, (base.WorldPosition - ojo).Magnitude))
			local meta = math.clamp((ocupa - LLENA) / (TODA - LLENA), 0, 1) * VELO_LLAMA
			if x.velo ~= meta then
				x.velo = if math.abs(x.velo - meta) < 0.03 then meta else x.velo + (meta - x.velo) * paso
				e.Transparency = NumberSequence.new(x.velo)
			end
		end
	end
end

local SALA, EN_FILA = 150, -3 -- hasta dónde cuentan los muros (lo que mide una sala), y quien se mete en el hueco entre dos sigue dentro
local mirado = 0
-- `yo`: dónde está tu cuerpo.
function Despeje.mirar(yo: Vector3?, dt: number)
	mirado += dt
	if mirado < 0.08 then
		return
	end
	local paso = math.min(1, mirado * 7)
	mirado = 0
	local cam = workspace.CurrentCamera
	if not cam or not yo then
		return
	end
	local ojo = cam.CFrame.Position
	mirarLlamas(ojo, cam.FieldOfView, paso)
	local va = yo + V(0, 1.5, 0) - ojo
	local largo = math.max(0.01, va:Dot(va))
	local otro: Vector3? = nil
	local otroLargo: number = 1
	if rival and rival.Parent then
		local w = rival.Position - ojo
		otro = w
		otroLargo = math.max(0.01, w:Dot(w))
	end
	local alcance = math.sqrt(math.max(largo, otroLargo)) + 3
	local cerca = math.clamp(math.sqrt(largo) * DE_LEJOS, PEGADO, MAXIMO)
	for _, x in estorbos do
		local meta = 0
		local lejos = x.centro - ojo
		if math.abs(lejos.X) < x.radio + alcance and math.abs(lejos.Z) < x.radio + alcance and (encima(x, ojo, cerca) or not x.gruesa and (tapa(x, ojo, va, largo) or (otro and tapa(x, ojo, otro, otroLargo)))) then
			meta = if x.suelto then x.velos + (1 - x.velos) * metida(x, ojo) else x.velos
		end
		if x.velo ~= meta then
			x.velo = if math.abs(x.velo - meta) < 0.03 then meta else x.velo + (meta - x.velo) * paso
			pintar(x)
		end
	end
	for _, x in muros do
		local va2 = yo - x.cara
		local meta = if math.abs(va2.X) < SALA and math.abs(va2.Z) < SALA and va2:Dot(x.adentro) > EN_FILA and (ojo - x.cara):Dot(x.adentro) < 0.6 then 1 else 0
		if x.velo ~= meta then
			x.velo = if math.abs(x.velo - meta) < 0.05 then meta else x.velo + (meta - x.velo) * math.min(1, paso * 1.6)
			for _, p in x.partes do
				p.LocalTransparencyModifier = x.velo
				if x.dibujado then
					for _, t in p:GetChildren() do
						if t:IsA("Decal") then
							t.LocalTransparencyModifier = x.velo
						end
					end
				end
			end
		end
	end
end

return Despeje
