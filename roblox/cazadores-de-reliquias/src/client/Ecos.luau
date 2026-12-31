--!strict
-- Lo que se le suma a un ataque despierto. El ataque es el mismo de siempre (así cualquiera lo reconoce) y encima le salen piezas nuevas en
-- el otro color de su reliquia: con el Rework I, en el segundo; con el Rework II, que ya va entero en el segundo, en el de siempre.
-- Cada forma de ataque suma lo suyo, y nunca más allá de donde de verdad pega.
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Estampas = require(script.Parent:WaitForChild("Estampas"))

local V = Vector3.new
local ARRIBA = Vector3.new(0, 1, 0)

type Eco = Estampas.Juego
type Vuelo = { mueve: (cf: CFrame, giro: number, avance: number) -> (), acaba: () -> () }
-- Con qué dibujo se suma cada familia, si no es con los de todas (Brota, Tajo, Bola).
type Suyo = {
	cae: string?, alto: number?, -- lo que cae alrededor de un ataque a distancia, y qué tan alto es su dibujo
	vuela: string?, apunta: boolean?, -- los chicos que acompañan a un proyectil; `apunta`: la punta va por delante
	doble: boolean?, -- lo que lanza despierta ya vuela de a dos, uno de cada color
	punza: string?, -- lo que sale a los lados de una estocada
}
local SUYOS: { [string]: Suyo } = {
	Espada = { doble = true },
	Lanza = { punza = "Punzada" },
	Arco = { cae = "Cae", alto = 24, vuela = "Flecha", apunta = true },
	Dragon = { doble = true },
	Dagas = { doble = true },
	Hielo = { apunta = true },
	Rayo = { cae = "Cae", alto = 26, apunta = true },
}
local NADA: Suyo = {}
-- Una reliquia despierta también se oye distinta: a sus ataques fuertes se les suma un sonido corto (más hondo con el Rework II).
local VOCES: { [string]: { que: string, tono: number, fuerza: number } } = {
	Espada = { que = "vidrio", tono = 1.25, fuerza = 0.6 }, Lanza = { que = "encanto", tono = 0.8, fuerza = 0.8 },
	Martillo = { que = "encanto", tono = 0.6, fuerza = 0.9 }, Alba = { que = "cielo", tono = 1.2, fuerza = 0.6 },
	Arco = { que = "carillon", tono = 1.15, fuerza = 0.7 }, Guadana = { que = "chillido", tono = 0.65, fuerza = 0.6 },
	Dragon = { que = "dragon", tono = 1.35, fuerza = 0.4 }, Fuego = { que = "propulsor", tono = 1.3, fuerza = 0.7 },
	Hielo = { que = "brillitos", tono = 0.9, fuerza = 0.8 }, Rayo = { que = "zumbido", tono = 0.6, fuerza = 0.9 },
	Runas = { que = "magia", tono = 0.8, fuerza = 0.7 }, Maldicion = { que = "cadenas", tono = 0.8, fuerza = 0.7 },
	Sombra = { que = "alreves", tono = 0.9, fuerza = 0.8 }, Cosmos = { que = "cielo", tono = 0.75, fuerza = 0.8 },
	Dagas = { que = "encanto", tono = 1.5, fuerza = 0.7 }, Marea = { que = "ballena", tono = 1.3, fuerza = 0.5 },
	Tridente = { que = "oleaje", tono = 1.3, fuerza = 0.7 }, Punos = { que = "hondo", tono = 0.7, fuerza = 0.8 }, Jungla = { que = "carillon", tono = 1.4, fuerza = 0.6 },
	Cadenas = { que = "cadenas", tono = 0.6, fuerza = 0.9 }, Tiempo = { que = "campanada", tono = 1.5, fuerza = 0.5 }, Serpiente = { que = "viento", tono = 1.25, fuerza = 0.8 },
}

local function alLado(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
-- Hacia dónde ve la cámara, a ras de piso, y su derecha.
local function mirada(): (Vector3, Vector3)
	local cam = workspace.CurrentCamera
	local v = if cam then cam.CFrame.LookVector else V(0, 0, -1)
	local plano = V(v.X, 0, v.Z)
	local ve = if plano.Magnitude > 0.05 then plano.Unit else V(0, 0, -1)
	return ve, alLado(ve)
end
-- Un lugar alrededor de `s`: `a` = 0 al fondo, positivo a la derecha de la pantalla. Enfrente de la cámara (más de 1.6) no se pone nada.
local function lugar(s: Vector3, radio: number, a: number): Vector3
	local ve, derecha = mirada()
	return s + (ve * math.cos(a) + derecha * math.sin(a)) * radio
end

local FORMAS: { [string]: (E: Eco, suyo: Suyo, h: Habilidades.Habilidad, d: Vfx.Datos, basico: boolean) -> () } = {
	-- Un segundo tajo cruza al primero. Con el Rework II, otro sale volando hasta donde alcanza el golpe.
	cono = function(E, _suyo, h, d, basico)
		task.wait((h.retraso or 0.1) + 0.03)
		local lado, r = -Vfx.otroLado(d), d.alcance * 0.92
		E.tajo(d, lado, r * 1.06, if d.combo == 3 then 22 else 52, 0.38)
		local c = Vfx.centroDe(d)
		Vfx.chispas(c + d.dir * r * 0.9, d.dir + ARRIBA * 0.3, 6, 52, 40, E.vivo, E.luz)
		if not basico then
			E.anillo(Vfx.suelo(c + d.dir * r * 0.6), r * 0.8, 0.5)
		end
		if d.rework >= 2 then
			local desde = os.clock()
			Vfx.dibujo(E.nombre("Tajo"), c, r * 1.7, 0.42, { z = 1, giro = 14 * lado, espejo = lado < 0, brillo = E.brillo, cabe = 0.8, sigue = function()
				return c + ARRIBA * 1.5 + d.dir * r * math.min(1.15, 0.35 + (os.clock() - desde) * 3.2)
			end })
		end
	end,
	-- Dos hileras corren por los lados hasta donde llega.
	linea = function(E, suyo, h, d, basico)
		task.wait((h.retraso or 0.1) + 0.02)
		local c, costado = Vfx.centroDe(d), alLado(d.dir)
		if basico then
			for i = -1, 1, 2 do
				if suyo.punza then
					Vfx.dibujo(E.nombre(suyo.punza), Vfx.suelo(c) + costado * i * 3 + d.dir * 6 + ARRIBA * 0.8, 12 + d.rework, 0.4, { pie = true, z = 0.4, giro = 20 * i, brillo = E.brillo, ritmo = 0.8, espejo = i < 0 })
				elseif i == 1 or d.rework >= 2 then
					E.columna(c + costado * i * (d.radio + 1.2) + d.dir * d.alcance * 0.75, 6.5 + d.rework, 0.6)
				end
				Vfx.chispas(c + costado * i * 2 + d.dir * 5, d.dir, 4, 60, 20, E.vivo, E.luz)
			end
			return
		end
		local largo = math.min(d.alcance, 60)
		local n = if d.rework >= 2 then 1 else 3 -- con el Rework II el ataque ya trae mucho: nada más las del final
		Vfx.raya("FxCintaEnergia", Vfx.suelo(c) + ARRIBA, Vfx.suelo(c + d.dir * largo) + ARRIBA, 4, E.luz, 0.5, { entra = 0.16, brillo = 1.8, w0 = 0.4, color2 = E.vivo })
		for i = 1, n do
			local f = if n == 1 then 0.85 else (i - 0.45) / n
			for lado = -1, 1, 2 do
				E.columna(c + d.dir * largo * f + costado * lado * d.radio * 0.9, 7.5 + f * 6, 0.75)
			end
			task.wait(0.07)
		end
	end,
	-- Una corona en el otro color se abre después que la primera; con el Rework II, el piso da otra vuelta.
	circulo = function(E, _suyo, h, d)
		task.wait((h.retraso or 0.1) + 0.12)
		local r = d.radio
		local s = Vfx.suelo(Vfx.centroDe(d))
		E.anillo(s, r, 0.55)
		if d.rework < 2 then
			for i, a in { -1.5, 1.5, -0.75, 0.75, 0 } do
				task.delay(i * 0.03, E.columna, lugar(s, r * 0.95, a), 9 + r * 0.3, 0.75)
			end
		end
		for i = -1, 1 do
			local p = lugar(s, r * 0.55, i * 1.6)
			E.bocanadas(p + ARRIBA * 2, (p - s).Unit + ARRIBA * 0.7, 2, r * 1.8, 40, 3.6, 0.7)
		end
		Vfx.chispas(s + ARRIBA, ARRIBA, 10, 60, 85, E.vivo, E.luz)
		if d.rework >= 2 then
			task.wait(((h.golpes or 1) - 1) * (h.intervalo or 0) + 0.3)
			s = Vfx.suelo(Vfx.centroDe(d))
			E.anillo(s, r, 0.55)
			E.huella(s, r * 0.9, 1.4)
			Vfx.aro(s + ARRIBA * 2, ARRIBA, r, E.luz, 0.4)
			Vfx.chispas(s + ARRIBA, ARRIBA, 10, 70, 85, E.vivo, E.luz)
		end
	end,
	-- Caen otros dos a los lados, por delante del primero, y después del último golpe revienta otra vez en el centro.
	area = function(E, suyo, h, d)
		task.wait((h.retraso or 0.1) + 0.1)
		local s, r = Vfx.suelo(d.punto), d.radio
		for i, a in { -1.4, 1.4 } do
			task.delay(i * 0.09, function()
				local p = Vfx.suelo(lugar(s, r * 0.9, a))
				if suyo.cae then
					Vfx.dibujo(E.nombre(suyo.cae), p + ARRIBA * 0.3, suyo.alto or 20, 0.6, { pie = true, cabe = 0.7, z = 5, brillo = E.brillo, espejo = i == 1 })
				end
				if not suyo.cae or d.rework < 2 then
					E.golpe(p + ARRIBA * 4.5, 11 + r * 0.35, 0.55, 5)
				end
				E.bocanadas(p + ARRIBA, ARRIBA, 3, 24, 70, 3, 0.7)
			end)
		end
		task.wait(((h.golpes or 1) - 1) * (h.intervalo or 0) + 0.32)
		E.anillo(s, r, 0.55)
		E.golpe(s + ARRIBA * r * 0.45, r * (if d.rework >= 2 then 1.9 else 1.5), 0.7, r * 0.6 + 3)
		E.brasas(s + ARRIBA * 2, r * 1.3, 14, 1.4)
	end,
	-- Por donde pasa quedan dos rayas (y con el Rework I brotan a los dos lados), y donde termina revienta.
	embestida = function(E, _suyo, h, d)
		task.wait(h.retraso or 0)
		local costado = alLado(d.dir)
		local n = if d.rework >= 2 then 0 else 4
		local fin = d.pos + d.dir * d.largo
		Vfx.raya("FxCintaEnergia", d.pos + costado * 1.5, fin + costado * 1.5, 3, E.luz, 0.5, { entra = 0.2, brillo = 1.8, w0 = 0.3, color2 = E.vivo })
		Vfx.raya("FxCintaEnergia", d.pos - costado * 1.5, fin - costado * 1.5, 3, E.vivo, 0.5, { entra = 0.2, brillo = 1.8, w0 = 0.3, color2 = E.luz })
		for i = 1, n do
			local f = (i - 0.5) / n
			task.delay(f * 0.25 + 0.06, E.columna, d.pos + d.dir * d.largo * f + costado * (if i % 2 == 0 then 1 else -1) * d.radio * 0.85, 7.5 + d.radio * 0.3, 0.75)
		end
		task.wait(0.34)
		local s = Vfx.suelo(fin)
		E.anillo(s, d.radio * 1.5, 0.5)
		E.golpe(fin + d.dir * 5 + ARRIBA * 2, 11 + d.rework * 2, 0.5, -1)
		E.bocanadas(fin + d.dir * 3 + ARRIBA, d.dir + ARRIBA * 0.6, 5, 34, 60, 3.2, 0.7)
	end,
	-- Lo que vuela lleva lo suyo (ver `vuela` y `revienta`): aquí, sólo el anillo por el que sale.
	proyectil = function(E, _suyo, h, d, basico)
		task.wait(h.retraso or 0.1)
		local p = Vfx.centroDe(d) + d.dir * 4 + ARRIBA * 0.5
		Vfx.aro(p, d.dir, if basico then 3.2 else 6, E.luz, 0.3)
		Vfx.chispas(p, d.dir, if basico then 4 else 10, 60, 30, E.vivo, E.luz)
		if not basico then
			Vfx.aro(p + d.dir * 3, d.dir, 4, E.vivo, 0.26)
			E.bocanadas(p, d.dir, 4, 36, 46, 3.4, 0.6)
			E.anillo(Vfx.suelo(p), 10, 0.45)
		end
	end,
}

local Ecos = {}
function Ecos.ataque(E: Eco, familia: string, h: Habilidades.Habilidad, d: Vfx.Datos, basico: boolean)
	local voz, entero = VOCES[familia], d.rework >= 2
	if voz and not basico then
		task.delay((h.retraso or 0.1) + 0.05, Dibujo.sonidoGolpe, voz.que, if h.forma == "area" then d.punto else d.pos, voz.tono * (if entero then 0.85 else 1), voz.fuerza * (if entero then 1.2 else 1))
	end
	FORMAS[h.forma](E, SUYOS[familia] or NADA, h, d, basico)
end

-- Dos más chicos le dan vueltas a lo que vuela y le dejan su listón.
function Ecos.vuela(E: Eco, familia: string, de: Vuelo, p: BasePart, tam: number, rework: number): Vuelo
	local suyo = SUYOS[familia] or NADA
	if suyo.doble then
		return de
	end
	local k = 0.8 + math.min(tam, 9) * 0.07
	local mide, lejos, desde = (3.6 + rework * 0.6) * k, 2.9 * k, os.clock()
	local quitan: { () -> () } = {}
	for i = 1, 2 do
		quitan[i] = Vfx.dibujo(E.nombre(suyo.vuela or "Bola"), p.Position, mide * (if suyo.apunta then 1.5 else 1), 6, {
			veces = 20, z = 1.2, cabe = 0.35, brillo = E.brillo, cae = if suyo.apunta then p.CFrame.LookVector else nil,
			sigue = function()
				local a = (os.clock() - desde) * 11 + i * math.pi
				return (p.CFrame * CFrame.new(math.cos(a) * lejos, math.sin(a) * lejos, 1.5)).Position
			end,
		})
	end
	Vfx.cola(p, "FxCintaEnergia", 2.2 * k, E.luz, E.hondo, 0.34)
	return {
		mueve = de.mueve,
		acaba = function()
			de.acaba()
			for _, quita in quitan do
				quita()
			end
		end,
	}
end

-- Lo que vuela llegó. Lo chico revienta otra vez encima, más chico y en el otro color; a lo grande le truenan otros tres alrededor.
function Ecos.revienta(E: Eco, pos: Vector3, radio: number, grande: boolean, rework: number)
	local s = Vfx.suelo(pos)
	local abajo = pos.Y - s.Y < 7
	Vfx.chispas(pos, ARRIBA, if grande then 10 else 6, 60, 90, E.vivo, E.luz)
	if abajo then
		E.anillo(s, if grande then radio * 1.5 else 6 + radio, 0.5)
	end
	if not grande then
		task.wait(0.07)
		E.golpe(pos, (8 + radio) * 0.72, 0.45, 2)
		E.bocanadas(pos, ARRIBA, 3, 26, 90, 2.4, 0.6)
		return
	end
	if abajo then
		E.sello(s, radio * 0.4, radio * 1.1, 1.1, -1.6)
	end
	local ve, derecha = mirada()
	for i, k in { V(-1, 0.1, 0), V(1, 0.35, 0), V(0.1, 1.25, 0) } do
		task.wait(0.07)
		local p = pos + derecha * k.X * radio * 1.15 + ARRIBA * (k.Y * radio + 1.5) - ve * 2
		E.golpe(p, radio * (if rework >= 2 then 1.7 else 1.45), 0.5, radio * 0.9)
		if i < 3 then
			E.bocanadas(p, derecha * k.X + ARRIBA * 0.5, 3, 34, 60, 3.4, 0.7)
		end
	end
end

return Ecos
