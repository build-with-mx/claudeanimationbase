--!strict
-- Estado de cada jugador: nivel, atributos, inventario, energía, misiones y PvP.
-- El cliente ve su información por atributos del Player; aquí se decide todo.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Mascotas = require(Compartido:WaitForChild("Mascotas"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Trabajos = require(Compartido:WaitForChild("Trabajos"))
local Datos = require(script.Parent.Datos)
local Combate = require(script.Parent.Combate)
local Mochila = require(script.Parent.Mochila)

export type Estado = {
	jugador: Player,
	partida: Datos.Partida,
	puedeGuardar: boolean,
	entidad: Combate.Entidad,
	energia: number,
	modo: string, -- lo que lleva en la mano: "arma", "poder", "objeto" o "" (nada)
	enMano: string, -- objeto en la mano
	pocas: boolean, -- su barra sólo enseña 3 casillas (celular)
	recargas: { [string]: number }, -- "Espada2" (o "Basico") -> os.clock() en que vuelve a estar lista
	combo: { familia: string, van: number, hasta: number }, -- golpes seguidos: con qué, cuántos y hasta cuándo sigue la cadena
	contra: number, -- hasta cuándo su siguiente golpe es directamente el remate (hizo una esquiva justa)
	ultima: { [string]: number }, -- límite de frecuencia por acción
	agresor: Player?, -- quién fue el último que le pegó, y a qué hora
	agresorHora: number,
	ultimoGolpe: string?, -- familia del último daño recibido: decide la animación de muerte
	quieto: number, -- hasta cuándo no puede moverse ni atacar (ritual del altar, arma escondida)
	sueltos: { [string]: number }, -- experiencia de reliquia que aún no llega a un punto entero
	pases: { [string]: boolean }, -- exclusivos que sí compró
	preguntas: { [string]: number }, -- cuántas veces se ha preguntado por cada uno (ver Pases)
	avisadas: { [string]: boolean }, -- armas escondidas que ya sabe que puede sacar
	ultimaPos: Vector3?,
	sospechas: number,
	sinGuardar: number, -- veces seguidas que Roblox no recibió su partida
	guardando: boolean,
	margen: number, -- cuánto se puede mover de golpe sin que sea trampa: se rellena con el tiempo
	huellas: { { hora: number, pos: Vector3 } }, -- por dónde anduvo en el último medio segundo (ver `estaAhi`)
	pisa: number, -- desde cuándo se vuelven a apuntar
	viajes: number, -- cuántas veces lo ha movido el juego (así se sabe si alguien salió de una arena cerrada con permiso)
	muerto: boolean,
	enRoja: boolean, -- otros jugadores pueden pegarle: está en la zona roja, o en su orilla sin haber terminado de pelear
	avisoOrilla: number,
	sabeRoja: boolean, -- ya se le explicó cómo se pelea ahí
	renace: number, -- os.clock() desde el que la runa de Ceniza vuelve a levantarte
	quiereReinicio: number?, -- os.clock() en que pidió pagar con Robux el reinicio de sus atributos (ver Compras)
}

local Jugadores = {}
Jugadores.alAbrir = nil :: ((j: Player, partida: Datos.Partida) -> Datos.Partida)? -- lo conecta Pruebas: la partida recién abierta, antes de usarla
Jugadores.alCargar = nil :: ((j: Player) -> ())? -- lo conecta Pases
Jugadores.alHacer = nil :: ((e: Estado, que: string, tipo: string?, usos: { [string]: number }?) -> ())? -- lo conecta Misiones
Jugadores.topar = nil :: ((j: Player, desde: Vector3, hasta: Vector3) -> Vector3)? -- lo conecta Cortinas: hasta dónde puede llegar
local estados: { [Player]: Estado } = {}
local azar = Random.new()

function Jugadores.estado(j: Player): Estado?
	return estados[j]
end
function Jugadores.todos(): { [Player]: Estado }
	return estados
end
-- Salen de uno en uno. Uno nuevo del mismo `grupo` cambia al que estaba formado (subiste a 4 y luego a 5: basta con el 5).
function Jugadores.aviso(j: Player, texto: string, tipo: string?, grupo: string?)
	Remotos.Aviso:FireClient(j, texto, tipo or "bien", grupo)
end

-- Freno: una misma acción no se acepta más seguido que `espera` segundos.
function Jugadores.permitir(e: Estado, accion: string, espera: number): boolean
	local ahora = os.clock()
	if ahora < (e.ultima[accion] or 0) then
		return false
	end
	e.ultima[accion] = ahora + espera
	return true
end

local function humanoide(j: Player): Humanoid?
	local c = j.Character
	return if c then c:FindFirstChildOfClass("Humanoid") else nil
end

-- ¿Es un punto de este mundo? Un tramposo puede mandar NaN, infinito o números tan grandes que se desbordan al medirlos.
local function deVerdad(p: Vector3): boolean
	return math.isfinite(p.X + p.Y + p.Z) and math.max(math.abs(p.X), math.abs(p.Y), math.abs(p.Z)) < 1e5
end

local function raizViva(j: Player): BasePart?
	local e, c, h = estados[j], j.Character, humanoide(j)
	local r = if c then c:FindFirstChild("HumanoidRootPart") else nil
	return if e and not e.muerto and h and h.Health > 0 and r and r:IsA("BasePart") then r else nil
end
-- Está vivo, aunque su cuerpo ande en una posición imposible.
function Jugadores.vivo(j: Player): boolean
	return raizViva(j) ~= nil
end
function Jugadores.posicion(j: Player): Vector3?
	local r = raizViva(j)
	return if r and deVerdad(r.Position) then r.Position else nil
end

local MARGEN = 200 -- lo más que alguien se puede mover de golpe (ver `vigilar`)
local ATRASO = 0.4 -- lo que tarda su aparato en enterarse de que el juego lo movió
-- Único modo permitido de mover a alguien lejos de golpe. Por la conexión, su aparato puede seguir mandando un momento la
-- posición de antes: como la buena ya quedó anotada, `vigilar` no lo regresa.
function Jugadores.llevar(e: Estado, cf: CFrame)
	local c = e.jugador.Character
	if c then
		e.ultimaPos = cf.Position
		e.sospechas = 0
		e.margen = 0 -- si no, la posición atrasada se daría por buena y la de verdad parecería trampa
		table.clear(e.huellas)
		e.pisa = os.clock() + ATRASO
		e.viajes += 1
		c:PivotTo(cf)
	end
end

-- Lo que suma el equipo de jefes que llevas puesto.
local function bono(p: Datos.Partida, campo: "vida" | "energia" | "velocidad"): number
	local suma = 0
	for _, puesto in Config.Puestos do
		if p.puesto[puesto] ~= "" then
			local info = Config.InfoPuestos[puesto]
			suma += if campo == "vida" then info.vida elseif campo == "energia" then info.energia else info.velocidad
		end
	end
	return suma
end
-- En la zona roja los atributos (y lo de pelea de las runas) cuentan la mitad: manda la habilidad.
local function peso(e: Estado): number
	return if e.enRoja then Config.PvP.PesoAtributos else 1
end
local function puntosEn(e: Estado, atributo: string): number
	return e.partida.atributos[atributo] * peso(e)
end
-- Lo que suman tus runas puestas y la mascota que llevas (0.1 = +10%).
local function runa(e: Estado, campo: string): number
	local p = e.partida
	return Runas.suma(p.nivel, p.runas, p.ranuras, campo) + Mascotas.suma(p.mascota, p.vencidos[p.mascota] or 0, campo)
end
-- Por cuánto multiplica sus ataques con esa reliquia. La runa de fuerza y la de ese tipo se suman antes de multiplicar. En la zona roja las
-- parte `Combate.golpear`.
local function fuerzaDe(e: Estado, familia: string, rework: number): number
	local p, tipo = e.partida, Habilidades.Familias[familia].tipo
	local atributo = if tipo == "arma" then p.atributos.Arma else p.atributos.Poder
	return Config.fuerza(atributo, Config.nivelReliquia(p.experiencia[familia] or 0), rework) * (1 + runa(e, "fuerza") + runa(e, tipo))
end
-- Cuánto daño por segundo hace golpeando con lo que trae en la mano, sin contar sus demás ataques (de ahí sale lo que pega su mascota).
function Jugadores.porSegundo(e: Estado): number
	local p = e.partida
	local familia = if e.modo == "poder" and p.poder ~= "" then p.poder else p.arma
	local rareza, rework = p.reliquias[familia] or 1, p.reworks[familia][1]
	local h, r = Botin.con(familia, Habilidades.Familias[familia].habilidades[1], rareza, rework), Botin.de(familia, rareza)
	return h.dano * (h.golpes or 1) * r.dano * fuerzaDe(e, familia, rework) / (h.espera * r.espera)
end
local function vidaMaxima(e: Estado): number
	local base = Config.Jugador.VidaBase + puntosEn(e, "Vida") * Config.Jugador.VidaPorPunto + bono(e.partida, "vida")
	return math.floor(base * (1 + runa(e, "vida") * peso(e)) + 0.5)
end
local function energiaMaxima(e: Estado): number
	return Config.Jugador.EnergiaBase + puntosEn(e, "Energia") * Config.Jugador.EnergiaPorPunto + bono(e.partida, "energia")
end
-- Tras cambiar atributos o equipo: nueva vida máxima, sin curar de regalo.
function Jugadores.ajustarVida(e: Estado, cura: number?)
	local h = humanoide(e.jugador)
	if h and h.Health > 0 then
		h.MaxHealth = vidaMaxima(e)
		h.Health = math.min(h.MaxHealth, h.Health + (cura or 0))
	end
end
-- Nueva vida máxima conservando la misma parte de tu vida (entrar a la zona roja, cambiar de runa).
local function conservarParte(e: Estado)
	local h = humanoide(e.jugador)
	if h and h.Health > 0 then
		local parte = h.Health / h.MaxHealth
		h.MaxHealth = vidaMaxima(e)
		h.Health = parte * h.MaxHealth
	end
end

-- Los 4 reworks de una reliquia en cifras: "0120".
local function cifras(p: Datos.Partida, familia: string): string
	return table.concat(p.reworks[familia])
end
local function estrellas(p: Datos.Partida, familia: string): number
	return Config.despertar(cifras(p, familia))
end
local function clave(p: Datos.Partida, familia: string): string
	return if familia == "" then "" else Botin.clave(familia, p.reliquias[familia])
end

-- Las armas escondidas no dicen dónde están, pero sí avisan cuando ya puedes sacarlas.
local function revisarSecretos(e: Estado)
	for _, id in Config.OrdenEscondidas do
		if not e.avisadas[id] and not e.partida.reliquias[id] then
			local lista = true
			for _, r in Config.Escondidas[id].requisitos do
				lista = lista and Config.cumple(e.jugador, r)
			end
			if lista then
				e.avisadas[id] = true
				Jugadores.aviso(e.jugador, "🗝️ Ya eres digno de un arma escondida: lee su pista en el menú → Mapa → Secretos", "nivel")
			end
		end
	end
end

local function publicarReliquia(e: Estado, familia: string)
	local p, j = e.partida, e.jugador
	local nivel, lleva, pide = Config.nivelReliquia(p.experiencia[familia] or 0)
	j:SetAttribute("Rel" .. familia, nivel)
	j:SetAttribute("RelExp" .. familia, lleva)
	j:SetAttribute("RelPide" .. familia, pide)
	j:SetAttribute("Abre" .. familia, p.abiertos[familia] or 1)
	j:SetAttribute("Rework" .. familia, cifras(p, familia))
end

local DE_JEFE: { [string]: string } = {} -- la misión de cada jefe -> cuál es (se llena más abajo)
-- La misión de ahora ya está hecha y sólo falta ir por su premio con el cazador.
local function lista(p: Datos.Partida): boolean
	local m = Config.Misiones[p.mision]
	return m.regresa == true and p.avance >= (m.meta or 1)
end
Jugadores.lista = lista

local function publicar(e: Estado)
	local p, j = e.partida, e.jugador
	j:SetAttribute("Nivel", p.nivel)
	j:SetAttribute("Exp", p.exp)
	j:SetAttribute("ExpSubir", if p.nivel < Config.NivelMaximo then Config.expParaSubir(p.nivel) else 0)
	j:SetAttribute("Puntos", p.puntos)
	j:SetAttribute("Monedas", p.monedas)
	j:SetAttribute("Compradas", p.compradas)
	j:SetAttribute("Reinicios", p.reinicios)
	j:SetAttribute("Arma", clave(p, p.arma))
	j:SetAttribute("Poder", clave(p, p.poder))
	j:SetAttribute("CambioPoder", p.proximoCambio)
	j:SetAttribute("Modo", e.modo)
	j:SetAttribute("EnMano", e.enMano)
	j:SetAttribute("EnergiaMax", energiaMaxima(e))
	j:SetAttribute("Esencias", p.esencias)
	for _, id in Config.OrdenObjetos do
		j:SetAttribute("Obj_" .. id, p.consumibles[id] or 0)
	end
	for _, familia in Habilidades.Orden do
		publicarReliquia(e, familia)
	end
	for _, jefe in Config.OrdenJefes do
		j:SetAttribute("Intentos" .. jefe, p.intentos[jefe] or 0)
		j:SetAttribute("Vencido" .. jefe, p.vencidos[jefe] or 0)
	end
	for _, jefe in Runas.Orden do
		j:SetAttribute("Runa_" .. jefe, p.runas[jefe] or 0)
		j:SetAttribute("Faltas" .. jefe, p.faltas[jefe] or 0)
	end
	for i, jefe in p.ranuras do
		j:SetAttribute("Ranura" .. i, jefe)
	end
	j:SetAttribute("Mascota", Mascotas.clave(p.mascota, p.vencidos[p.mascota] or 0)) -- la que va con él: con esto la dibujan todos
	j:SetAttribute("SuerteRunas", runa(e, "suerte"))
	j:SetAttribute("Infernales", p.infernales)
	j:SetAttribute("Secos", p.secos)
	for _, puesto in Config.Puestos do
		j:SetAttribute("Puesto_" .. puesto, p.puesto[puesto])
	end
	for _, familia in Config.OrdenPases do
		j:SetAttribute("Pase" .. familia, e.pases[familia] == true)
	end
	j:SetAttribute("AjusteMeme", p.ajustes.meme)
	j:SetAttribute("AjusteMusica", p.ajustes.musica)
	j:SetAttribute("AjusteDestellos", p.ajustes.destellos)
	j:SetAttribute("AjusteOirMemes", p.ajustes.oirMemes)
	j:SetAttribute("AjusteIdioma", p.ajustes.idioma)
	j:SetAttribute("Novedades", p.novedades)
	for _, a in Config.Atributos do
		j:SetAttribute("Atr" .. a, p.atributos[a])
	end
	local m, hecha = Config.Misiones[p.mision], lista(p)
	local avance = if m.meta then " (" .. p.avance .. "/" .. m.meta .. ")" else ""
	j:SetAttribute("Encargo", m.id) -- con esto y tu nivel, tu pantalla dice qué te conviene y pone la flecha (shared/Rumbo)
	j:SetAttribute("MisionVa", p.avance)
	j:SetAttribute("MisionLista", hecha)
	j:SetAttribute("Mision", if hecha then "Regresa con el viejo cazador por tu premio" else m.texto .. avance)
	j:SetAttribute("TrabajoVa", p.trabajoVa)
	j:SetAttribute("Trabajo", p.trabajo)
	j:SetAttribute("Hechos", p.hechos)
	j:SetAttribute("Diario", Trabajos.deHoy(os.time(), p.diario)) -- de qué día es el encargo del día que le falta (nil: ya lo cobró)
	j:SetAttribute("Victorias", p.victorias) -- con esto y su nivel, cada aparato llena la lista de jugadores (client/Marcador)
	revisarSecretos(e)
end
Jugadores.publicar = publicar

-- Tras poner, quitar o mejorar una runa, o cambiar de mascota.
function Jugadores.cambiaronRunas(e: Estado)
	conservarParte(e)
	publicar(e)
end

local function mandarInventario(e: Estado)
	local equipo = {}
	for id in e.partida.equipo do
		table.insert(equipo, id)
	end
	Remotos.Inventario:FireClient(e.jugador, e.partida.reliquias, equipo)
end
Jugadores.mandarInventario = mandarInventario

-- El sonido de victoria que eligió, o uno al azar si dejó «sorpresa».
function Jugadores.memeDe(e: Estado): string
	local meme = e.partida.ajustes.meme
	return if Config.meme(meme) then meme else Config.Memes[azar:NextInteger(1, #Config.Memes)].id
end

-- Vuelve a poner el letrero (rareza y estrellas) de una reliquia en la barra, o la saca si ya no va ahí.
function Jugadores.rotular(e: Estado, familia: string)
	local p = e.partida
	local va = p.reliquias[familia] ~= nil and (Habilidades.Familias[familia].tipo == "arma" or p.poder == familia)
	Mochila.poner(e.jugador, familia, if va then p.reliquias[familia] else 0, estrellas(p, familia))
end

function Jugadores.darExp(j: Player, cantidad: number)
	local e = estados[j]
	if not e then
		return
	end
	local p = e.partida
	local antes = p.nivel
	p.exp += cantidad
	local subio = false
	while p.nivel < Config.NivelMaximo and p.exp >= Config.expParaSubir(p.nivel) do
		p.exp -= Config.expParaSubir(p.nivel)
		p.nivel += 1
		p.puntos += Config.PuntosPorNivel
		subio = true
	end
	if p.nivel >= Config.NivelMaximo then
		p.exp = 0
	end
	if subio then
		local h = humanoide(j)
		if h and h.Health > 0 then
			h.Health = h.MaxHealth
		end
		Jugadores.aviso(j, `⭐ ¡Nivel {p.nivel}! {p.puntos} puntos por repartir en el menú`, "nivel", "nivel")
		local reta = DE_JEFE[Config.Misiones[p.mision].id] -- el jefe de tu misión ya no te queda grande
		local jefe = if reta then Config.Enemigos[reta].jefe else nil
		if reta and jefe and antes < jefe.nivel and p.nivel >= jefe.nivel then
			Jugadores.aviso(j, `🎯 ¡Ya puedes retar {Config.alJefe(reta)}! · Sigue la flecha dorada`, "nivel", "mision")
		end
		local pos = Jugadores.posicion(j)
		if pos then
			Combate.efecto("nivel", pos, { quien = j.UserId, pos = pos })
		end
	end
	publicar(e)
end

function Jugadores.darMonedas(j: Player, cantidad: number)
	local e = estados[j]
	if e then
		e.partida.monedas = math.max(0, e.partida.monedas + cantidad)
		publicar(e)
	end
end
-- Las monedas compradas con Robux van junto con las demás, pero se cuentan (`compradas`, nunca más que `monedas`): lo que sale al azar sólo se
-- paga con las ganadas, y en la zona roja sólo se pierden de ésas. En todo lo demás se gastan primero las compradas.
function Jugadores.ganadas(p: Datos.Partida): number
	return p.monedas - p.compradas
end
function Jugadores.gastar(p: Datos.Partida, cuanto: number, deLasGanadas: boolean?)
	p.monedas -= cuanto
	if not deLasGanadas then
		p.compradas = math.max(0, p.compradas - cuanto)
	end
end
function Jugadores.abonar(p: Datos.Partida, cuanto: number) -- las que acaba de comprar
	local cabe = math.min(cuanto, Datos.TOPE_MONEDAS - p.monedas)
	p.monedas += cabe
	p.compradas += cabe
end
-- Las de enemigos, jefes y cofres: ahí cuenta tu runa (no en las de vender ni en las de otro jugador).
function Jugadores.ganarMonedas(j: Player, cantidad: number): number
	local e = estados[j]
	local son = math.floor(cantidad * (1 + (if e then runa(e, "monedas") else 0)) + 0.5)
	Jugadores.darMonedas(j, son)
	return son
end

-- ¿Tiene algún punto de atributo repartido?
function Jugadores.repartio(p: Datos.Partida): boolean
	return p.puntos < Datos.puntosEnTotal(p)
end
-- Le devuelve todos para que los reparta otra vez. Cobrar le toca a quien lo llame.
function Jugadores.reiniciarAtributos(e: Estado)
	local p = e.partida
	p.atributos = Datos.sinPuntos()
	p.puntos = Datos.puntosEnTotal(p)
	Jugadores.ajustarVida(e)
	publicar(e)
	Jugadores.aviso(e.jugador, `¡Listo! Tienes {p.puntos} puntos para repartir otra vez`, "bien")
end

-- El nivel más alto entre tus armas (o entre tus poderes).
local function mejorNivel(p: Datos.Partida, tipo: string): number
	local mejor = 1
	for familia in p.reliquias do
		if Habilidades.Familias[familia].tipo == tipo then
			mejor = math.max(mejor, (Config.nivelReliquia(p.experiencia[familia] or 0)))
		end
	end
	return mejor
end

-- Misiones que quizá ya cumpliste antes de que te tocaran.
local function traePoder(p: Datos.Partida): boolean
	return p.poder ~= ""
end
local CUMPLIDA: { [string]: (p: Datos.Partida) -> boolean } = {
	hablar = traePoder, -- pasó de largo y fue derecho al cofre dorado: no se le pide regresar
	cofre = traePoder,
	cambiar = function(p) -- ya le pegó a alguien con uno
		return mejorNivel(p, "poder") >= 2 or (p.experiencia[p.poder] or 0) > 0
	end,
	cazar = function(p)
		return p.nivel >= 4
	end,
	punto = function(p) -- ya repartió alguno
		return Jugadores.repartio(p)
	end,
	-- Las lecciones no detienen a nadie: quien ya creció por su cuenta (sólo con su arma, por ejemplo) sigue adelante.
	usar = function(p)
		return mejorNivel(p, "poder") >= 2 or p.nivel >= 5
	end,
	cofres = function(p)
		return p.nivel >= 6
	end,
	subir = function(p)
		return math.max(mejorNivel(p, "arma"), mejorNivel(p, "poder")) >= 4
	end,
	evolucionar = function(p)
		if p.evoluciones > 0 then
			return true
		end
		for familia, paso in p.reliquias do
			if Botin.siguiente(familia, paso) then
				return false
			end
		end
		return next(p.reliquias) ~= nil -- todo lo que trae ya llegó a su tope
	end,
	rework = function(p)
		for familia in p.reworks do
			if cifras(p, familia) ~= "0000" then
				return true
			end
		end
		return false
	end,
	secreta = function(p)
		for _, id in Config.OrdenEscondidas do
			if p.reliquias[id] then
				return true
			end
		end
		return false
	end,
}
-- La de un jefe se cumple venciéndolo (la de Alba no es suya: vale cualquier arma escondida).
for tipo, info in Config.Enemigos do
	if info.jefe and not CUMPLIDA[info.jefe.mision] then
		DE_JEFE[info.jefe.mision] = tipo
		CUMPLIDA[info.jefe.mision] = function(p)
			return (p.vencidos[tipo] or 0) > 0
		end
	end
end

-- Un arma o un poder sólo sube así: quitando vida con él. Subir da daño, abre ataques y permite despertarlos.
-- Los niveles que pide dependen de su rareza. Lo que ya se abrió no se cierra aunque después suba de rareza.
function Jugadores.darExpReliquia(j: Player, familia: string, cantidad: number)
	local e = estados[j]
	if not e or not e.partida.reliquias[familia] then
		return
	end
	local suma = (e.sueltos[familia] or 0) + cantidad
	local entera = math.floor(suma)
	e.sueltos[familia] = suma - entera
	if entera < 1 then
		return
	end
	local p = e.partida
	local total = p.experiencia[familia] or 0
	local antes = Config.nivelReliquia(total)
	total = math.min(total + entera, Config.expHasta(Config.Reliquia.NivelMaximo))
	p.experiencia[familia] = total
	local nivel, rareza = Config.nivelReliquia(total), p.reliquias[familia]
	local abiertos = p.abiertos[familia] or 1
	p.abiertos[familia] = math.max(abiertos, Config.ataquesAbiertos(rareza, nivel))
	publicarReliquia(e, familia)
	if nivel == antes then
		return
	end
	local f = Habilidades.Familias[familia]
	local nuevo = false
	for i = abiertos + 1, p.abiertos[familia] do
		nuevo = true
		Jugadores.aviso(j, `🔓 {f.corto} nivel {nivel}: ¡nuevo ataque! {f.habilidades[i].nombre}`, "nivel")
	end
	for i, hecho in p.reworks[familia] do
		local r = Config.Reliquia.Rework[hecho + 1]
		if r then
			local pide = Config.nivelQuePide(rareza, i, hecho + 1)
			if pide > antes and pide <= nivel then
				nuevo = true
				Jugadores.aviso(j, `🌟 {f.corto} nivel {nivel}: {f.habilidades[i].nombre} ya puede tener su {r.nombre} en la forja`, "nivel")
			end
		end
	end
	local sigue = Botin.siguiente(familia, rareza)
	if sigue and sigue.nivel > antes and sigue.nivel <= nivel then
		nuevo = true
		Jugadores.aviso(j, `💎 {f.corto} nivel {nivel}: ya puede evolucionar en la forja ({Botin.de(familia, rareza + 1).nombre})`, "nivel")
	end
	if not nuevo then
		Jugadores.aviso(j, `{f.icono} {f.corto} sube a nivel {nivel}`, "bien", "sube" .. familia)
	end
	local pos = Jugadores.posicion(j)
	if pos then
		Combate.efecto("reliquia", pos, { quien = j.UserId, pos = pos, familia = familia, nuevo = nuevo })
	end
	revisarSecretos(e)
	Jugadores.revisarMision(j)
end

-- Vencer a alguien también enseña, pero sólo a lo que usaste contra él: cada reliquia recibe según la vida que quitó.
function Jugadores.expVictoria(j: Player, cantidad: number, usos: { [string]: number }?)
	local total = 0
	for familia, vida in usos or {} do
		total += if familia == Combate.MASCOTA then 0 else vida
	end
	for familia, vida in usos or {} do
		if familia ~= Combate.MASCOTA then
			Jugadores.darExpReliquia(j, familia, cantidad * vida / total)
		end
	end
end

-- Paga la misión de ahora y pasa a la que sigue. `callado`: el premio ya lo enseña el cazador al entregarlo.
local function premiar(e: Estado, callado: boolean)
	local p, j = e.partida, e.jugador
	local m = Config.Misiones[p.mision]
	p.mision = math.min(p.mision + 1, #Config.Misiones)
	p.avance = 0
	p.monedas = math.min(Datos.TOPE_MONEDAS, p.monedas + m.monedas)
	if m.exp > 0 and not callado then
		Jugadores.aviso(j, `🎯 ¡Misión cumplida! · +{m.exp} de experiencia y +{m.monedas} monedas`, "bien")
	end
	for id, n in m.objetos or {} do
		Jugadores.darConsumible(j, id, n)
	end
	Jugadores.darExp(j, m.exp) -- también publica
	Jugadores.revisarMision(j)
end

-- Hizo una vez (o `veces`) lo que pide esa misión. Si es la suya y ya la completó, se cobra sola o queda lista para ir con el cazador.
function Jugadores.mision(j: Player, id: string, veces: number?)
	local e = estados[j]
	local m = e and Config.Misiones[e.partida.mision]
	if not e or not m or m.id ~= id or id == "fin" or lista(e.partida) then
		return
	end
	local p, meta = e.partida, m.meta or 1
	p.avance = math.min(meta, p.avance + (veces or 1))
	if p.avance < meta then
		publicar(e)
	elseif m.regresa then
		publicar(e)
		Jugadores.aviso(j, "🎯 ¡Misión cumplida! · Regresa con el viejo cazador por tu premio", "nivel", "mision")
	else
		premiar(e, false)
	end
end
-- El cazador le entrega el premio de la misión que ya hizo. Dónde está parado lo revisa quien llama (ver Misiones).
function Jugadores.cobrarMision(e: Estado): boolean
	if not lista(e.partida) then
		return false
	end
	premiar(e, true)
	return true
end
-- ¿Lo que pide la misión de ahora ya está hecho?
function Jugadores.revisarMision(j: Player)
	local e = estados[j]
	if not e then
		return
	end
	local p = e.partida
	for i, x in Config.Misiones do -- ningún jefe se queda atrás: si se agregó después de que pasaste por ahí, regresas a su misión
		if i >= p.mision then
			break
		elseif DE_JEFE[x.id] and not CUMPLIDA[x.id](p) then
			p.mision, p.avance = i, 0
			publicar(e)
			return
		end
	end
	local m = Config.Misiones[p.mision]
	local ya = CUMPLIDA[m.id]
	if ya and not lista(p) and ya(p) then
		Jugadores.mision(j, m.id, m.meta)
	end
end
-- Algo que puede contar para el encargo que tomó: "vence" (a quién, y con qué le pegó), "cofre" o "esquiva".
function Jugadores.hizo(j: Player, que: string, tipo: string?, usos: { [string]: number }?)
	local e, f = estados[j], Jugadores.alHacer
	if e and f then
		f(e, que, tipo, usos)
	end
end

-- Los exclusivos no traen ventaja: van en el mismo paso que tu mejor arma (o poder) ganada jugando. Su forma final también se gana
-- jugando, y cuesta lo que todo el camino de las demás (ver Botin.siguiente).
-- Si el pase ya no es tuyo, se guardan aparte (conservan su nivel y su forma final por si vuelve).
function Jugadores.ajustarPases(e: Estado)
	local p = e.partida
	for _, familia in Config.OrdenPases do
		local tipo = Habilidades.Familias[familia].tipo
		local antes = p.reliquias[familia]
		local rareza: number? = nil
		if e.pases[familia] then
			local mejor = 1
			for otra, r in p.reliquias do
				local f = Habilidades.Familias[otra]
				if f.tipo == tipo and f.origen ~= "pase" then
					mejor = math.max(mejor, r)
				end
			end
			rareza = if p.finales[familia] then Botin.FINAL else math.min(mejor, Botin.FINAL - 1)
		end
		p.reliquias[familia] = rareza :: any
		if not rareza then
			if p.arma == familia then
				p.arma = "Espada"
			elseif p.poder == familia then
				p.poder = ""
			end
		end
		if rareza ~= antes then
			Jugadores.rotular(e, familia)
		end
	end
end

-- Una reliquia nueva (o la misma en un paso más alto: la tuya sube y conserva nivel y ataques). Si ya la tenías igual o mejor, se vende.
-- Devuelve qué salió y si ya la tenía, para la escena del cofre.
export type Salio = { clave: string, repetida: boolean }
function Jugadores.darObjeto(j: Player, familia: string, rareza: number, origen: string): Salio?
	local e = estados[j]
	if not e then
		return nil
	end
	local p, f = e.partida, Habilidades.Familias[familia]
	local repetida = rareza <= (p.reliquias[familia] or 0)
	if repetida then
		p.monedas += Botin.de(familia, rareza).venta
	else
		local lleva = 0
		for _ in p.reliquias do
			lleva += 1
		end
		warn(`[Testigo] reliquia {familia}|{rareza} de {origen}: nivel {p.nivel}, tenía {lleva}, antes {p.reliquias[familia] or 0}`)
		p.reliquias[familia] = rareza
		if p.poder == "" and f.tipo == "poder" then
			p.poder = familia -- el primero se une solo
		end
		Jugadores.rotular(e, familia)
		Jugadores.ajustarPases(e)
	end
	publicar(e)
	mandarInventario(e)
	-- Un exclusivo llega ya con la rareza de lo mejor que tienes: que la tarjeta diga esa.
	local salio: Salio = { clave = Botin.clave(familia, if repetida then rareza else p.reliquias[familia] or rareza), repetida = repetida }
	Remotos.Botin:FireClient(j, salio.clave, repetida, origen)
	if (rareza >= 5 or f.origen == "escondida") and not repetida then
		local suya = Botin.de(familia, rareza)
		for _, otro in Players:GetPlayers() do
			if otro ~= j then -- a quien la consiguió ya se lo dice su tarjeta
				Jugadores.aviso(otro, `{suya.icono} {j.DisplayName} consiguió {f.nombre} ({suya.nombre})`, "nivel")
			end
		end
	end
	return salio
end

-- Una pieza de equipo es suya. Si no lleva nada en ese lugar, se la pone.
function Jugadores.ponerPieza(p: Datos.Partida, puesto: string, jefe: string)
	p.equipo[puesto .. "|" .. jefe] = true
	if p.puesto[puesto] == "" then
		p.puesto[puesto] = jefe
	end
end

-- Equipo de jefe: una pieza al azar de las que todavía no tienes.
function Jugadores.darEquipo(j: Player, jefe: string)
	local e = estados[j]
	if not e then
		return
	end
	local p = e.partida
	local faltan = {}
	for _, puesto in Config.Puestos do
		if not p.equipo[puesto .. "|" .. jefe] then
			table.insert(faltan, puesto)
		end
	end
	if #faltan == 0 then
		return
	end
	local puesto = faltan[azar:NextInteger(1, #faltan)]
	Jugadores.ponerPieza(p, puesto, jefe)
	Jugadores.ajustarVida(e)
	publicar(e)
	mandarInventario(e)
	Remotos.Botin:FireClient(j, puesto .. "|" .. jefe, false, Config.Enemigos[jefe].nombre)
end

local function ponerObjetos(e: Estado, id: string, cuantos: number)
	e.partida.consumibles[id] = cuantos
	e.jugador:SetAttribute("Obj_" .. id, cuantos)
	Mochila.poner(e.jugador, id, cuantos)
end
function Jugadores.darConsumible(j: Player, id: string, cantidad: number)
	local e = estados[j]
	local info = Config.Objetos[id]
	if not e or not info then
		return
	end
	local tiene = e.partida.consumibles[id] or 0
	local nuevos = math.min(Config.TopeObjetos, tiene + cantidad)
	ponerObjetos(e, id, nuevos)
	Jugadores.aviso(j, if nuevos > tiene then `{info.icono} +{nuevos - tiene} {info.nombre}` else `{info.icono} Ya no caben más ({info.nombre})`, if nuevos > tiene then "bien" else "mal")
end

function Jugadores.darEsencias(j: Player, cantidad: number)
	local e = estados[j]
	if e then
		e.partida.esencias += cantidad
		publicar(e)
		Jugadores.aviso(j, `💠 +{cantidad} esencia{if cantidad > 1 then "s" else ""} antigua{if cantidad > 1 then "s" else ""} (sirven para los reworks)`, "nivel")
	end
end

-- La suerte de tu botín: lo que hiciste en la pelea (`merito`, sólo contra jefes) por lo que te sumen tus runas.
function Jugadores.suerte(j: Player, merito: number?): number
	local e = estados[j]
	return (merito or 1) * (1 + (if e then runa(e, "suerte") else 0))
end

-- Reliquia al azar de una tabla de probabilidades (cofres y jefes). `estrena`: de las que no tiene, mientras le falte alguna.
function Jugadores.sortear(j: Player, tabla: string, origen: string, suerte: number?, estrena: boolean?): Salio?
	local e = estados[j]
	local rareza = Botin.sortear(tabla, azar:NextNumber(), suerte or Jugadores.suerte(j))
	local opciones = Botin.salen(rareza) -- primero la categoría; luego cuál, entre las que llegan a ella
	local faltan = true -- le falta alguna de ésas
	if estrena and e then
		local nuevas = {}
		for _, familia in opciones do
			if not e.partida.reliquias[familia] then
				table.insert(nuevas, familia)
			end
		end
		faltan = #nuevas > 0
		opciones = if faltan then nuevas else opciones
	end
	local propia = if Config.Cofres[tabla] then Config.Cofres[tabla].propia else nil -- la que sólo guarda ese cofre
	local ya = estrena and e and propia and e.partida.reliquias[propia]
	if propia and not ya and Habilidades.Familias[propia].tope >= rareza and (not faltan or azar:NextNumber() < Config.PartePropia) then
		return Jugadores.darObjeto(j, propia, rareza, origen)
	end
	return Jugadores.darObjeto(j, opciones[azar:NextInteger(1, #opciones)], rareza, origen)
end

-- La runa de un jefe: la primera vez en I; repetida, la tuya sube un nivel (hasta V).
function Jugadores.darRuna(j: Player, jefe: string)
	local e = estados[j]
	local info = Runas.Todas[jefe]
	if not e or not info then
		return
	end
	local p = e.partida
	local nivel = (p.runas[jefe] or 0) + 1
	if nivel > Runas.Maximo then
		return
	end
	local estrena = next(p.runas) == nil
	p.runas[jefe] = nivel
	p.faltas[jefe] = 0
	Jugadores.cambiaronRunas(e)
	local de = Config.Enemigos[jefe]
	Remotos.Botin:FireClient(j, `runa|{jefe}|{nivel}`, false, if de then de.nombre else "")
	if estrena then
		Jugadores.aviso(j, "Póntela en el menú → Héroe", "nivel")
	end
	if nivel == 1 then
		for _, otro in Players:GetPlayers() do
			if otro ~= j then -- a quien la consiguió ya se lo dice su tarjeta
				Jugadores.aviso(otro, `{info.icono} {j.DisplayName} consiguió la {info.nombre}`, "nivel")
			end
		end
	end
end

local function leFaltaEquipo(p: Datos.Partida, jefe: string): boolean
	for _, puesto in Config.Puestos do
		if Config.Equipo[jefe] and not p.equipo[puesto .. "|" .. jefe] then
			return true
		end
	end
	return false
end

-- Un objeto al azar de los que todavía le caben. Con todos al tope, el precio de uno en monedas: nunca manos vacías. A quien compra con Robux
-- le entran como compradas: si no, llenando los bolsillos con ésas sacaría monedas para los cofres al azar.
local function darObjetoAlAzar(j: Player, p: Datos.Partida)
	local caben = {}
	for _, id in Config.OrdenObjetos do
		if (p.consumibles[id] or 0) < Config.TopeObjetos then
			table.insert(caben, id)
		end
	end
	if #caben > 0 then
		Jugadores.darConsumible(j, caben[azar:NextInteger(1, #caben)], 1)
	else
		local precio = Config.Objetos[Config.OrdenObjetos[azar:NextInteger(1, #Config.OrdenObjetos)]].precio
		if #p.compras > 0 then
			Jugadores.abonar(p, precio)
		else
			p.monedas += precio
		end
		Jugadores.aviso(j, `🎒 Ya no te caben objetos: +{precio} monedas`)
	end
end

-- El botín de un jefe para una persona: cada cosa con su propio sorteo (nunca suelta todo) y siempre sus esencias.
-- `merito` sale del daño que hizo y `mejor` es quien más hizo del grupo.
Jugadores.alGanarArma = nil :: ((j: Player, id: string, rareza: number) -> ())? -- la escena de empuñar un arma que era un jefe (Escondidas)
-- Su cría: la primera vez que lo vences es tuya y sale a acompañarte (si escogiste no llevar ninguna, se queda guardada); después, crece.
local function criar(e: Estado, jefe: string)
	local suya, p, j = Mascotas.Todas[jefe], e.partida, e.jugador
	local van = p.vencidos[jefe] or 0
	local nivel = Mascotas.nivel(van)
	if not suya or nivel == Mascotas.nivel(van - 1) then
		return
	end
	if nivel == 1 then
		local primera = true
		for otro, veces in p.vencidos do
			primera = primera and (otro == jefe or veces < 1)
		end
		if primera or p.mascota ~= "" then
			p.mascota = jefe
		end
		warn(`[Testigo] mascota {jefe}: nivel {p.nivel}`)
		Remotos.Botin:FireClient(j, `mascota|{jefe}|1`, false, Config.Enemigos[jefe].nombre)
	else
		Jugadores.aviso(j, `🐾 {suya.nombre} creció a nivel {nivel} · {Mascotas.texto(jefe, nivel)}`, "nivel")
	end
	Jugadores.cambiaronRunas(e)
end
function Jugadores.premioJefe(j: Player, tipo: string, merito: number?, mejor: boolean?)
	local e = estados[j]
	local info = Config.Enemigos[tipo]
	local jefe = info.jefe
	if not e or not jefe then
		return
	end
	local p = e.partida
	p.vencidos[tipo] = (p.vencidos[tipo] or 0) + 1
	local suerte = Jugadores.suerte(j, merito)
	local intentos, faltas = p.intentos[tipo] or 0, p.faltas[tipo] or 0
	local secreta = Config.Escondidas[jefe.poder]
	local ganada = secreta ~= nil and p.reliquias[jefe.poder] == nil
	local tiradas = Botin.tiradas(tipo, suerte, intentos, faltas, p.runas[tipo] or 0, leFaltaEquipo(p, tipo), ganada)
	local toca = Botin.repartir(tiradas, function()
		return azar:NextNumber()
	end)
	if toca.runa then
		Jugadores.darRuna(j, tipo)
	elseif tiradas.runa > 0 then
		p.faltas[tipo] = faltas + 1
	end
	if toca.poder then
		p.intentos[tipo] = 0
		local rareza = Botin.sortear(jefe.tabla, azar:NextNumber(), suerte)
		if ganada then
			rareza = math.max(rareza, secreta.rareza)
		end
		Jugadores.darObjeto(j, jefe.poder, rareza, info.nombre)
		if ganada and Jugadores.alGanarArma then
			Jugadores.alGanarArma(j, jefe.poder, rareza)
		end
	else
		p.intentos[tipo] = intentos + 1
	end
	if toca.equipo then
		Jugadores.darEquipo(j, tipo)
	end
	if toca.reliquia then
		Jugadores.sortear(j, jefe.tabla, info.nombre, suerte)
	end
	if toca.objeto then
		darObjetoAlAzar(j, p)
	end
	Jugadores.darEsencias(j, jefe.esencias + (if mejor then Config.Jefe.EsenciasDelMejor else 0))
	criar(e, tipo)
	Jugadores.mision(j, jefe.mision)
end

-- ===== PvP =====
-- Ya van del mismo lado: lo que se hayan pegado antes no cuenta para saber quién venció a quién.
function Jugadores.paz(a: Player, b: Player)
	local ea, eb = estados[a], estados[b]
	if ea and ea.agresor == b then
		ea.agresor = nil
	end
	if eb and eb.agresor == a then
		eb.agresor = nil
	end
end
-- Quien vence dos veces seguidas a la misma persona sólo cobra una. Se guarda por cuenta y no en su partida: salir y volver a entrar no lo borra.
local cobradas: { [number]: { [number]: number } } = {}
local function derrotaPvP(e: Estado)
	local agresor = e.agresor
	e.agresor = nil
	if not agresor or agresor == e.jugador or os.clock() - e.agresorHora > Config.PvP.EnCombate then
		return
	end
	local g = estados[agresor]
	if not g then
		return
	end
	if g.agresor == e.jugador then -- esta pelea ya terminó: si después cae o se va quien ganó, no le paga a quien venció
		g.agresor = nil
	end
	local id = e.jugador.UserId
	local c = e.jugador.Character
	local r = if c then c:FindFirstChild("HumanoidRootPart") else nil
	if r and r:IsA("BasePart") then -- el sonido de victoria lo elige quien vence
		Combate.efecto("victoria", r.Position, { quien = agresor.UserId, victima = id, nombre = e.jugador.DisplayName, pos = r.Position, meme = Jugadores.memeDe(g) })
	end
	if Datos.probando(e.partida) or Datos.probando(g.partida) then -- quien hizo el juego está probando: ni sus monedas ni su nivel son de verdad
		Jugadores.aviso(agresor, `⚔️ Venciste a {e.jugador.DisplayName} · pelea de prueba: no cuenta`, "nivel", "victoria")
		Jugadores.aviso(e.jugador, `💀 Te venció {agresor.DisplayName} · pelea de prueba: no pierdes nada`, "mal", "derrota")
		return
	end
	local suyas: { [number]: number } = {}
	for quien, cuando in cobradas[agresor.UserId] or {} do
		if os.clock() - cuando < Config.PvP.RepetirVictima then
			suyas[quien] = cuando
		end
	end
	cobradas[agresor.UserId] = suyas
	if suyas[id] then
		Jugadores.aviso(agresor, `⚔️ Venciste a {e.jugador.DisplayName} · fue hace poco: sin premio`, "nivel", "victoria")
		return
	end
	suyas[id] = os.clock()
	local botin = math.min(Config.PvP.TopeMonedas, math.floor(Jugadores.ganadas(e.partida) * Config.PvP.PierdeMonedas))
	Jugadores.gastar(e.partida, botin, true)
	publicar(e)
	g.partida.victorias += 1
	g.partida.monedas += botin
	Jugadores.aviso(agresor, `⚔️ Venciste a {e.jugador.DisplayName} · +{botin} monedas`, "nivel", "victoria")
	Jugadores.aviso(e.jugador, `💀 Te venció {agresor.DisplayName} · −{botin} monedas`, "mal", "derrota")
	Jugadores.darExp(agresor, Config.PvP.Exp)
	Jugadores.expVictoria(agresor, Config.Reliquia.ExpPorJugador, e.entidad.usos[agresor])
end

-- El cuerpo vencido se queda de pie en el suelo y quieto: cada cliente dibuja ahí su animación de muerte.
local function detener(h: Humanoid, r: BasePart)
	local alto = if h.RigType == Enum.HumanoidRigType.R6 then 3 else h.HipHeight + r.Size.Y / 2
	local choque = workspace:Raycast(r.Position, Vector3.new(0, -80, 0), Combate.pisos)
	local frente = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
	frente = if frente.Magnitude > 0.05 then frente.Unit else Vector3.new(0, 0, -1)
	local pos = if choque then choque.Position + Vector3.new(0, alto, 0) else r.Position
	r.Anchored = true
	r.CFrame = CFrame.lookAt(pos, pos + frente)
end

-- Roblox convierte en trapo el cuerpo de quien muere: se le devuelven las articulaciones para su animación de muerte.
local function firme(personaje: Model)
	for _, d in personaje:GetDescendants() do
		if d:IsA("AnimationConstraint") then
			d.IsKinematic = true
			d.Enabled = true
		end
	end
end

local function caer(e: Estado, personaje: Model, h: Humanoid)
	local r = personaje:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") and deVerdad(r.Position) then
		detener(h, r)
		local rework = if e.ultimoGolpe and e.ultimoGolpe == e.entidad.despierto then Habilidades.CAMBIA else 0
		Combate.efecto("caida", r.Position, { quien = e.jugador.UserId, familia = e.ultimoGolpe, pos = r.Position, rework = rework })
	end
	firme(personaje)
	task.delay(0.1, firme, personaje) -- por si Roblox suelta el cuerpo después de avisar
end

-- ===== Aparecer =====
-- Runa de Ceniza: si un enemigo o el fuego te iba a vencer (nunca otro jugador), te levantas en vez de caer.
local function renacer(e: Estado, h: Humanoid, atacante: Combate.Entidad?): boolean
	local parte, ahora, pos = runa(e, "renacer"), os.clock(), Jugadores.posicion(e.jugador)
	if parte <= 0 or (atacante and atacante.jugador) or not pos or ahora < e.renace or Combate.expuesto(e.entidad, pos) then
		return false
	end
	e.renace = ahora + Config.Renacer.Espera
	h.Health = h.MaxHealth * math.min(1, parte)
	e.entidad.invulnerable = ahora + Config.Renacer.Invulnerable
	e.entidad.arde = 0
	table.clear(e.entidad.brasas)
	Combate.efecto("despertar", pos, { quien = e.jugador.UserId, pos = pos, familia = "Fuego" })
	for _, otro in Players:GetPlayers() do
		local texto = if otro == e.jugador then "🔥 ¡Renaciste de tus cenizas!" else `🔥 {e.jugador.DisplayName} renació de sus cenizas`
		Jugadores.aviso(otro, texto, "nivel", "renacer")
	end
	return true
end

-- Crea el personaje. Si Roblox falla, insiste: sin esto el jugador se quedaría mirando su cuerpo para siempre.
-- Todos los movimientos del juego son para el cuerpo R15: a quien use el viejo (R6) Roblox le arma el suyo en R15.
local EN_R15 = { AvatarRules = { AvatarBodyRules = { AvatarType = Enum.GameAvatarType.R15 } } }
local function crearPersonaje(j: Player)
	local antes, espera = j.Character, 1
	while j.Parent and j.Character == antes do
		local ok, err = pcall(function()
			j:LoadCharacterAsync()
			local h = if j.Character then j.Character:FindFirstChildOfClass("Humanoid") else nil
			if h and h.RigType == Enum.HumanoidRigType.R6 then
				j:LoadCharacterWithAvatarRulesAsync(EN_R15)
			end
		end)
		if ok then
			return
		end
		warn("[Jugadores] No se pudo crear el personaje:", err)
		task.wait(espera)
		espera = math.min(espera + 1, 5)
	end
end
Jugadores.crearPersonaje = crearPersonaje

-- Entre jugadores no se choca: a la rapidez de una embestida el que recibía el topetón salía volando, y nadie debe poder empujar a otro fuera
-- del refugio. Con el mapa y las puertas sí.
local GENTE = "Jugadores"
PhysicsService:RegisterCollisionGroup(GENTE)
PhysicsService:CollisionGroupSetCollidable(GENTE, GENTE, false)
local function sinTopetones(personaje: Model)
	local function marca(x: Instance)
		if x:IsA("BasePart") then
			x.CollisionGroup = GENTE
		end
	end
	for _, x in personaje:GetDescendants() do
		marca(x)
	end
	personaje.DescendantAdded:Connect(marca) -- el avatar termina de vestirse después
end

local function alAparecer(e: Estado, personaje: Model)
	sinTopetones(personaje)
	local h = personaje:WaitForChild("Humanoid", 10)
	if not (h and h:IsA("Humanoid")) then
		if estados[e.jugador] == e and e.jugador.Character == personaje then
			crearPersonaje(e.jugador) -- llegó sin cuerpo: otro
		end
		return
	end
	e.muerto = false
	e.ultimaPos = nil
	table.clear(e.huellas)
	e.agresor = nil
	e.ultimoGolpe = nil
	e.quieto = 0
	local ent = e.entidad
	ent.arde, ent.lento, ent.aturdido, ent.golpeado, ent.peleando, ent.despierto = 0, 0, 0, -100, -100, nil
	ent.usos = {}
	table.clear(ent.brasas)
	ent.invulnerable = os.clock() + 2
	e.enRoja = false
	e.jugador:SetAttribute("Expuesto", false)
	h.MaxHealth = vidaMaxima(e)
	h.Health = h.MaxHealth
	h.UseJumpPower = false
	h.BreakJointsOnDeath = false -- el cuerpo se queda entero para su animación de muerte
	h.WalkSpeed = Config.Jugador.Velocidad
	h.JumpHeight = Config.Jugador.Salto
	e.energia = energiaMaxima(e)
	ent.escudo = 0
	e.modo, e.enMano = "", ""
	task.spawn(function() -- la barra se llena cuando el personaje ya está en el mundo
		while not personaje:IsDescendantOf(workspace) do
			if e.jugador.Character ~= personaje then
				return
			end
			task.wait()
		end
		if e.jugador:WaitForChild("Backpack", 10) and e.jugador.Character == personaje then
			Mochila.vigilar(e.jugador, personaje)
			Mochila.llenar(e.jugador, e.partida.arma, e.partida.poder, e.partida.reliquias, e.partida.consumibles, function(familia)
				return estrellas(e.partida, familia)
			end)
			Mochila.empunar(e.jugador, e.partida.arma)
		end
	end)
	h.Died:Once(function()
		e.muerto = true
		Firme.hacer(caer, e, personaje, h) -- falle lo que falle, al rato reaparece
		Firme.hacer(derrotaPvP, e)
		task.wait(Config.Jugador.Reaparece)
		local j = e.jugador
		if estados[j] == e and j.Character == personaje then
			crearPersonaje(j)
		end
	end)
end

local function alEntrar(j: Player)
	if estados[j] then
		return
	end
	j:SetAttribute("Abriendo", "roblox") -- la portada no se abre sin su partida, y si tarda se lo explica
	local partida, puedeGuardar, porque = Datos.cargar(j.UserId, function()
		return j.Parent ~= nil
	end, function(que)
		j:SetAttribute("Abriendo", que)
	end)
	j:SetAttribute("Abriendo", nil)
	if not j.Parent then
		-- Se fue mientras cargaba: se suelta su partida, salvo que ya haya vuelto a entrar aquí mismo (la está usando). Lo que se cargó no se
		-- escribe: si esta carga tardó tanto que entre tanto volvió, jugó y se fue, sería regresarlo a su partida vieja.
		if puedeGuardar and not Players:GetPlayerByUserId(j.UserId) then
			Datos.abrir(j.UserId)
			Datos.guardar(j.UserId, nil, true)
		end
		return
	end
	if puedeGuardar then
		Datos.abrir(j.UserId)
	elseif not RunService:IsStudio() then
		-- Dejarlo jugar en blanco sería peor: perdería todo lo que haga. En Studio sí se puede, para probar sin publicar.
		-- (Va en los dos idiomas: el servidor no sabe cuál habla.)
		j:Kick(
			if porque == "atrasado"
				then "Este servidor todavía tiene la versión anterior del juego. Tu partida está a salvo: vuelve a entrar para ir a uno nuevo.\n\nThis server still runs the previous version of the game. Your progress is safe: join again to get a new one."
				elseif porque == "fila" then "Roblox está tardando en guardar lo último que jugaste, y seguimos intentando. Espera unos 5 minutos y vuelve a entrar.\n\nRoblox is taking a while to save your latest progress, and we're still trying. Wait about 5 minutes and join again."
				else "No pudimos abrir tu partida guardada. Está a salvo: espera unos 5 minutos y vuelve a entrar.\n\nWe couldn't open your saved game. It's safe: wait about 5 minutes and join again."
		)
		return
	end
	if Jugadores.alAbrir then
		partida = Jugadores.alAbrir(j, partida)
	end
	local e: Estado = nil :: any -- se llena abajo; las funciones de la entidad lo usan después
	local entidad = Combate.nueva({
		nombre = j.Name, jugador = j, radio = 2, pesado = false,
		posicion = function()
			return Jugadores.posicion(j)
		end,
		elemento = function()
			return if e.partida.poder ~= "" then e.partida.poder else nil
		end,
		arma = function()
			return e.partida.arma
		end,
		quitarVida = function(cantidad, atacante, familia, con)
			local h = humanoide(j)
			if not h or h.Health <= 0 or (cantidad >= h.Health and renacer(e, h, atacante)) then
				return
			end
			if atacante and atacante.jugador then
				e.agresor, e.agresorHora = atacante.jugador, os.clock()
			end
			e.ultimoGolpe = familia
			local quitada = math.min(cantidad, h.Health)
			Combate.anotar(e.entidad, atacante, con or familia, quitada)
			h.Health -= quitada
		end,
		curar = function(cantidad)
			local h = humanoide(j)
			if h and h.Health > 0 then
				h.Health = math.min(h.MaxHealth, h.Health + cantidad)
			end
		end,
		mover = function(velocidad, duracion)
			Remotos.Impulso:FireClient(j, velocidad, duracion)
		end,
		defensa = function()
			return runa(e, "defensa") * peso(e)
		end,
		nivel = function()
			return e.partida.nivel
		end,
	})
	e = {
		jugador = j, partida = partida, puedeGuardar = puedeGuardar, entidad = entidad, energia = 100, modo = "", enMano = "", pocas = false,
		recargas = {}, combo = { familia = "", van = 0, hasta = 0 }, contra = 0, ultima = {}, agresor = nil, agresorHora = -100, ultimoGolpe = nil, quieto = 0, sueltos = {}, pases = {}, preguntas = {}, avisadas = {},
		ultimaPos = nil, sospechas = 0, sinGuardar = 0, guardando = false, margen = MARGEN, huellas = {}, pisa = 0, viajes = 0, muerto = true, enRoja = false, avisoOrilla = 0, sabeRoja = false,
		renace = 0,
	} :: Estado
	for _, familia in Config.OrdenPases do -- se respeta lo guardado hasta que Pases lo confirme con Roblox
		e.pases[familia] = partida.reliquias[familia] ~= nil
	end
	estados[j] = e
	j.DevEnableMouseLock = false -- Shift se usa para esquivar

	publicar(e)
	for id, hora in partida.cofres do
		j:SetAttribute("Cofre_" .. id, hora)
	end
	j:SetAttribute("Guardado", puedeGuardar)
	mandarInventario(e)
	j.CharacterAdded:Connect(function(personaje)
		alAparecer(e, personaje)
	end)
	crearPersonaje(j)
	Jugadores.revisarMision(j)
	if Jugadores.alCargar then
		Jugadores.alCargar(j)
	end
	if not puedeGuardar then
		Jugadores.aviso(j, "🧪 Prueba en Studio: aquí el progreso no se guarda", "bien")
	end
end

local function alSalir(j: Player)
	local e = estados[j]
	if not e then
		return
	end
	if not e.muerto then
		derrotaPvP(e) -- salirse en plena pelea cuenta como perder
	end
	estados[j] = nil
	Combate.quitar(e.entidad)
	if e.puedeGuardar then
		Datos.guardar(j.UserId, e.partida, true)
	end
end

-- El guardado de cada rato. Si Roblox lleva dos sin recibirlo, se le dice: que nadie se salga sin saber que perdería lo último.
local function guardarSeguido(j: Player, e: Estado)
	if e.guardando then
		return -- el anterior sigue esperando a Roblox, y escribirá lo que haya en ese momento
	end
	e.guardando = true
	local sinError, bien, ajena = pcall(Datos.guardar, j.UserId, e.partida, false)
	e.guardando = false
	if estados[j] ~= e then
		return -- ya se fue: lo último se guarda aparte
	end
	if sinError and ajena then -- lo que hiciera aquí ya no se guardaría nunca
		j:Kick("Tu partida se abrió en otro servidor. Vuelve a entrar para seguir donde ibas.\n\nYour save was opened in another server. Join again to continue where you left off.")
		return
	end
	if sinError and bien then
		if e.sinGuardar >= 2 then
			Jugadores.aviso(j, "✅ Tu partida ya quedó guardada", "bien")
		end
		e.sinGuardar = 0
	else
		e.sinGuardar += 1
		if e.sinGuardar == 2 then
			Jugadores.aviso(j, "⏳ Roblox tarda en guardar tu partida: no te salgas todavía", "mal")
		end
	end
end

-- ===== Acciones que pide el cliente =====
-- El estado del jugador sólo si puede actuar: vivo, sin aturdir y sin estar en un ritual.
function Jugadores.activo(j: Player): Estado?
	local e = estados[j]
	if e and Jugadores.posicion(j) and os.clock() >= math.max(e.entidad.aturdido, e.quieto) then
		return e
	end
	return nil
end

-- Peleando con otro jugador no se cambia de arma.
local function puedeTomar(e: Estado, id: string): boolean
	local p = e.partida
	if id ~= p.arma and id ~= p.poder and os.clock() - e.entidad.peleando < Config.PvP.EnCombate then
		Jugadores.aviso(e.jugador, "No puedes cambiar de arma peleando con otro jugador", "mal")
		return false
	end
	return true
end

-- Empuña la reliquia que eligió en el menú (o que acaba de ganar): si es un arma, la casilla 1 de su barra pasa a ser esa.
function Jugadores.tomar(j: Player, id: string)
	local e = estados[j]
	if e and not e.muerto and puedeTomar(e, id) then
		Mochila.elegir(j, id)
	end
end

-- Lo que lleva en la mano cambió (desde la barra de Roblox, un botón de ataque o el menú).
local function alEmpunar(j: Player, id: string?)
	local e = estados[j]
	if not e or e.muerto then
		return
	end
	local p = e.partida
	e.enMano = ""
	if not id then
		e.modo = ""
	elseif Config.Objetos[id] then
		e.modo, e.enMano = "objeto", id
	else
		if not p.reliquias[id] then
			return
		end
		if not puedeTomar(e, id) then
			Mochila.empunar(j, p.arma)
			return
		end
		e.modo = Habilidades.Familias[id].tipo
		if e.modo == "arma" then
			p.arma = id -- el poder no: sólo se cambia en el altar
			if e.pocas then
				Mochila.elegir(j, id) -- la tomó de la lista de Roblox: que también quede en la casilla 1
			end
		end
	end
	publicar(e)
end

-- Un objeto de la barra (se equipa y se hace clic o se toca la pantalla).
local function usarObjeto(j: Player, id: string)
	local e = Jugadores.activo(j)
	local h = humanoide(j)
	local pos = Jugadores.posicion(j)
	local info = Config.Objetos[id]
	if not e or not h or not pos or not info or (e.partida.consumibles[id] or 0) < 1 then
		return
	end
	local ahora, ent = os.clock(), e.entidad
	if ahora < (e.ultima.Objeto or 0) then
		Jugadores.aviso(j, `Espera {math.ceil(e.ultima.Objeto - ahora)} s para usar otro objeto`, "mal")
		return
	end
	local peleando = ahora - ent.peleando < Config.PvP.EnCombate
	if id == "PocionVida" then
		if h.Health >= h.MaxHealth then
			Jugadores.aviso(j, "Ya tienes toda la vida", "mal")
			return
		end
		ent.curar(h.MaxHealth * (if peleando then 0.2 else 0.4))
	elseif id == "PocionEnergia" then
		if e.energia >= energiaMaxima(e) - 1 then
			Jugadores.aviso(j, "Ya tienes toda la energía", "mal")
			return
		end
		e.energia = math.min(energiaMaxima(e), e.energia + 60)
	elseif id == "Amuleto" then
		ent.escudo = ahora + 10
	elseif id == "PiedraRegreso" then
		if peleando then
			Jugadores.aviso(j, "No puedes huir peleando con otro jugador", "mal")
			return
		end
		e.ultima.Objeto = ahora + Config.EsperaObjeto
		Combate.efecto("objeto", pos, { quien = j.UserId, pos = pos, objeto = id })
		task.wait(3)
		if estados[j] ~= e or e.muerto or not j.Character or ent.golpeado > ahora or ent.peleando > ahora or (e.partida.consumibles[id] or 0) < 1 then
			Jugadores.aviso(j, "Hubo golpes: la piedra no funcionó", "mal")
			return
		end
		Jugadores.llevar(e, CFrame.new(0, 4, 30))
	end
	ponerObjetos(e, id, e.partida.consumibles[id] - 1)
	if id ~= "PiedraRegreso" then -- la espera y el efecto (que arranca la sombra del botón) van siempre juntos
		e.ultima.Objeto = ahora + Config.EsperaObjeto
		Combate.efecto("objeto", pos, { quien = j.UserId, pos = pos, objeto = id })
	end
end

-- Cuánto se movió desde que se revisó dónde estaba (cada segundo: `vigilar`).
local BRINCO = 60 -- en un segundo, corriendo, esquivando y embistiendo, nadie pasa de aquí
local function brinco(e: Estado, pos: Vector3): number
	local antes = e.ultimaPos
	return if antes then Vector3.new(pos.X - antes.X, 0, pos.Z - antes.Z).Magnitude else 0
end
-- ¿De verdad está ahí? Un aparato con trampas puede poner su cuerpo junto a alguien, pegar y regresarlo a donde nadie lo alcanza antes de que
-- toque revisar. Por eso no pega quien hace medio segundo estaba lejísimos (embistiendo, esquivando y corriendo no se pasa de 65), y además
-- cada ataque cuenta: un salto grande gasta el margen, y sin margen no pega.
local RECUERDA, LEJISIMOS = 0.5, 75
local function estaAhi(e: Estado, pos: Vector3): boolean
	local ahora = os.clock()
	for _, x in e.huellas do
		if ahora - x.hora <= RECUERDA and Vector3.new(pos.X - x.pos.X, 0, pos.Z - x.pos.Z).Magnitude > LEJISIMOS then
			return false
		end
	end
	local salto = brinco(e, pos)
	if salto > math.max(BRINCO, e.margen) then
		return false
	end
	if salto > BRINCO then
		e.margen -= salto
		e.ultimaPos = pos
	end
	return true
end
-- Un ataque puede llegar un poquito antes de tiempo si la conexión tiembla. Se acepta, pero lo adelantado se descuenta
-- del siguiente: nadie ataca más rápido por eso.
local TEMBLOR = 0.15
local function usar(j: Player, familia: unknown, indice: unknown, apunta: unknown, paso: unknown)
	local e = estados[j]
	if not e or type(familia) ~= "string" or type(indice) ~= "number" or indice % 1 ~= 0 or indice < 1 or indice > 4 or typeof(apunta) ~= "Vector3" then
		return
	end
	if not deVerdad(apunta) then
		return
	end
	local p = e.partida
	local rareza = p.reliquias[familia]
	if not rareza then
		return
	end
	-- El golpe básico lleva un solo ritmo, traigas lo que traigas en la mano: cambiar entre arma y poder no da golpes de más.
	local id = if indice == 1 then "Basico" else familia .. indice
	local function noSalio()
		if Jugadores.permitir(e, "NoSalio" .. id, 0.05) then -- un freno por ataque: tras un atorón llegan varios juntos
			Remotos.NoSalio:FireClient(j, id)
		end
	end
	-- Se ataca con tu arma en uso o con el poder unido a ti. Si acabas de sacar otra arma de la barra, el golpe puede llegar antes
	-- que el aviso de que cambiaste: se cambia aquí mismo.
	local tipo = Habilidades.Familias[familia].tipo
	if tipo == "arma" and familia ~= p.arma and Mochila.enMano(j) == familia then
		alEmpunar(j, familia)
	end
	if familia ~= (if tipo == "arma" then p.arma else p.poder) then
		noSalio()
		return
	end
	local pos = Jugadores.posicion(j)
	if not pos or not Jugadores.activo(j) or not estaAhi(e, pos) then
		noSalio()
		return
	end
	local rework = p.reworks[familia][indice]
	local h = Botin.con(familia, Habilidades.Familias[familia].habilidades[indice], rareza, rework)
	local ahora = os.clock()
	if indice > (p.abiertos[familia] or 1) then
		if Jugadores.permitir(e, "Cerrado", 1) then
			Jugadores.aviso(j, `🔒 {h.nombre} se desbloquea con {Habilidades.Familias[familia].corto} en nivel {Config.nivelQuePide(rareza, indice, 0)}`, "mal")
		end
		return
	end
	local lista, ritmo = e.recargas[id] or 0, e.ultima.Ritmo or 0
	if ahora < lista - TEMBLOR or ahora < ritmo - TEMBLOR then
		noSalio()
		return
	end
	if e.energia < h.energia then
		noSalio()
		Jugadores.aviso(j, "⚡ Sin energía", "mal")
		return
	end
	e.energia -= h.energia
	if e.modo ~= tipo then -- con las manos vacías, atacar saca el arma sola
		e.modo, e.enMano = tipo, ""
		publicar(e)
		Mochila.empunar(j, if tipo == "arma" then p.arma else p.poder)
	end
	if tipo == "poder" then
		Jugadores.mision(j, "cambiar")
	end
	-- Golpes seguidos: la cuenta se lleva aquí. A su aparato sólo se le cree que empieza de nuevo (nunca da ventaja) y que ya se
	-- enteró de su esquiva justa.
	local espera, combo = h.espera * Botin.de(familia, rareza).espera, 0
	if indice == 1 then
		local C, cadena = Config.Combo, e.combo
		if ahora < e.contra and paso == C.Golpes then
			combo, e.contra = C.Golpes, 0
		elseif paso ~= 1 and cadena.familia == familia and ahora < cadena.hasta then
			combo = cadena.van % C.Golpes + 1
		else
			combo = 1
		end
		espera *= if combo == C.Golpes then 1 + C.Descanso else 1
		cadena.familia, cadena.van, cadena.hasta = familia, combo, math.max(ahora, lista) + espera + C.Olvida + C.Gracia
	end
	e.recargas[id] = math.max(ahora, lista) + espera
	e.ultima.Ritmo = math.max(ahora, ritmo) + 0.25 -- no se pueden soltar todas las habilidades a la vez
	j:SetAttribute("Energia", math.floor(e.energia))

	local hacia = Vector3.new(apunta.X - pos.X, 0, apunta.Z - pos.Z)
	local dir = if hacia.Magnitude > 0.1 then hacia.Unit else Vector3.new(0, 0, -1)
	local punto = pos
	if h.forma == "area" then
		local lejos = Combate.despejado(pos, dir, math.min(hacia.Magnitude, h.alcance))
		punto = Relieve.avanza(pos, dir * lejos)
	end
	Combate.ejecutar(e.entidad, familia, indice, rareza, fuerzaDe(e, familia, rework), dir, punto, rework, combo)
end

-- ===== Moverse =====
local function gastar(e: Estado, cuanta: number)
	e.energia -= cuanta
	e.jugador:SetAttribute("Energia", math.floor(e.energia))
end
local MOVIMIENTOS = { Esquivar = true, EsquivarAtras = true, EsquivarDer = true, EsquivarIzq = true, EsquivarAire = true }
local function esquivar(j: Player, como: unknown)
	local e = Jugadores.activo(j)
	local E = Config.Esquivar
	if not e or e.energia < E.Costo or not Jugadores.permitir(e, "Esquivar", E.Espera - 0.05) then
		return
	end
	gastar(e, E.Costo)
	local ahora, ent = os.clock(), e.entidad
	ent.rueda, ent.ruedaJ, ent.justa = ahora + E.Invulnerable, ahora + E.ContraJugador, ahora + E.Justa
	local pos = Jugadores.posicion(j)
	if pos then
		Combate.efecto("esquivar", pos, { quien = j.UserId, pos = pos, como = if type(como) == "string" and MOVIMIENTOS[como] then como else "Esquivar" })
	end
end
-- Se quitó justo a tiempo: la esquiva sale gratis y el siguiente golpe es el remate.
local function esquivaJusta(j: Player, de: Combate.Entidad)
	local e, pos = Jugadores.activo(j), Jugadores.posicion(j)
	if e and pos then
		if not de.jugador then
			Jugadores.hizo(j, "esquiva")
		end
		e.energia = math.min(energiaMaxima(e), e.energia + Config.Esquivar.Costo)
		e.contra = os.clock() + 2 + Config.Combo.Gracia
		Combate.efecto("justa", pos, { quien = j.UserId, pos = pos })
	end
end

local function saltar(j: Player)
	local e, pos = Jugadores.activo(j), Jugadores.posicion(j)
	local S = Config.SaltoAire
	if e and pos and e.energia >= S.Costo and Jugadores.permitir(e, "Saltar", 0.15) then
		gastar(e, S.Costo)
		Combate.efecto("saltar", pos, { quien = j.UserId, pos = pos })
	end
end

-- El piso donde se puede aparecer yendo de `pos` hacia `punto`: a la vista, sin pasar paredes, con espacio para estar de pie.
-- Si ahí no se puede, un poco antes.
local function aterrizar(pos: Vector3, punto: Vector3): Vector3?
	local va = Relieve.aplana(punto) - Relieve.aplana(pos)
	local lejos = math.min(va.Magnitude, Config.PasoVeloz.Alcance + 4) -- 4: con la conexión, aquí se le ve un instante atrás
	if lejos < 3 then
		return nil
	end
	local dir = va.Unit
	local ojos = pos + Vector3.new(0, 1.5, 0)
	local choque, cara = Combate.pared(ojos, dir, lejos)
	if choque and cara and cara.Y < 0.6 then -- una pared: justo antes de ella
		lejos = math.min(lejos, choque - 2.5)
	end
	for intento = 0, 3 do
		local aqui = Relieve.avanza(pos, dir * (lejos - intento * 4))
		if lejos - intento * 4 < 3 then
			return nil
		end
		local suelo = workspace:Raycast(aqui + Vector3.new(0, 4, 0), Vector3.new(0, -20, 0), Combate.pisos)
		if suelo and suelo.Normal.Y > 0.6 and suelo.Instance.CanCollide then
			local pies = suelo.Position
			local tapa = workspace:Raycast(ojos, pies + Vector3.new(0, 3, 0) - ojos, Combate.rayos)
			if not tapa and not workspace:Raycast(pies + Vector3.new(0, 0.3, 0), Vector3.new(0, 5.4, 0), Combate.rayos) then
				return pies
			end
		end
	end
	return nil
end
local function pasoVeloz(j: Player, punto: unknown)
	local e, pos, h = estados[j], Jugadores.posicion(j), humanoide(j)
	local P = Config.PasoVeloz
	if not e or not pos or not h or typeof(punto) ~= "Vector3" or not deVerdad(punto) or e.partida.nivel < P.Nivel then
		return
	end
	local ahora = os.clock()
	local puede = ahora >= math.max(e.ultima.PasoVeloz or 0, e.quieto, e.entidad.aturdido) and e.energia >= P.Costo
		and estaAhi(e, pos) -- si no, un teletransporte con trampas pasaría por bueno
	local topar = Jugadores.topar
	local pies = if puede then aterrizar(pos, if topar then topar(j, pos, punto) else punto) else nil
	if not pies then
		if Jugadores.permitir(e, "NoSalioPaso", 0.05) then
			Remotos.NoSalio:FireClient(j, "PasoVeloz")
		end
		return
	end
	e.ultima.PasoVeloz = ahora + P.Espera - 0.1
	e.ultima.Ritmo = math.max(e.ultima.Ritmo or 0, ahora + P.SinAtacar)
	gastar(e, P.Costo)
	local c = j.Character :: Model
	local raiz = c:FindFirstChild("HumanoidRootPart") :: BasePart
	local alto = if h.RigType == Enum.HumanoidRigType.R6 then 3 else h.HipHeight + raiz.Size.Y / 2
	local llega = pies + Vector3.new(0, alto + 0.1, 0)
	local dir = Vector3.new(llega.X - pos.X, 0, llega.Z - pos.Z)
	Jugadores.llevar(e, CFrame.lookAlong(llega, if dir.Magnitude > 0.1 then dir.Unit else raiz.CFrame.LookVector))
	Combate.efecto("paso", pos, { quien = j.UserId, pos = pos, a = llega })
end

local function cambiar(j: Player)
	local e = estados[j]
	if not e or os.clock() < e.quieto or not Jugadores.permitir(e, "Cambiar", 0.3) then
		return
	end
	if e.modo ~= "poder" and e.partida.poder == "" then
		Jugadores.aviso(j, "Aún no tienes poderes: abre cofres o vence jefes", "mal")
		return
	end
	Mochila.empunar(j, if e.modo == "poder" then e.partida.arma else e.partida.poder)
end

local function equipar(j: Player, familia: unknown)
	local e = estados[j]
	if not e or os.clock() < e.quieto or type(familia) ~= "string" or not e.partida.reliquias[familia] or not Jugadores.permitir(e, "Equipar", 0.3) then
		return
	end
	if Habilidades.Familias[familia].tipo == "arma" or familia == e.partida.poder then
		Jugadores.tomar(j, familia)
	else
		Jugadores.aviso(j, "Los poderes se cambian en el Altar del refugio", "mal")
	end
end

-- ===== Bucles =====
local function ticRapido(e: Estado, dt: number)
	local h, pos = humanoide(e.jugador), Jugadores.posicion(e.jugador)
	if not h or not pos then
		return
	end
	local ahora, ent, p = os.clock(), e.entidad, e.partida
	if ahora >= e.pisa then
		table.insert(e.huellas, { hora = ahora, pos = pos })
	end
	while e.huellas[1] and ahora - e.huellas[1].hora > RECUERDA do
		table.remove(e.huellas, 1)
	end
	local roja = Combate.expuesto(ent, pos)
	if roja and ahora > e.avisoOrilla and not Config.dentro(Config.ZonaRoja, pos) then
		e.avisoOrilla = ahora + 20
		Jugadores.aviso(e.jugador, "☠️ Cruzar la línea no te salva en plena pelea: ¡llega al refugio!", "mal")
	end
	if roja ~= e.enRoja then -- al entrar o salir, conservas la misma parte de tu vida
		e.enRoja = roja
		e.jugador:SetAttribute("Expuesto", roja)
		conservarParte(e)
		e.energia = math.min(e.energia, energiaMaxima(e))
		publicar(e)
		if roja and not e.sabeRoja then
			e.sabeRoja = true
			task.delay(2.2, function() -- primero, que lea dónde se metió
				if e.enRoja then
					Jugadores.aviso(e.jugador, "☠️ Aquí tus atributos, nivel y categoría cuentan la mitad: manda la habilidad", "nivel")
				else
					e.sabeRoja = false -- ya se había salido: la próxima
				end
			end)
		end
	end
	local quieto = ahora < ent.aturdido or ahora < e.quieto
	local extra = bono(p, "velocidad") + puntosEn(e, "Velocidad") * Config.Jugador.VelocidadPorPunto
	local velocidad = if quieto then 0 else (Config.Jugador.Velocidad + extra) * (if ahora < ent.lento then 0.55 else 1)
	if h.WalkSpeed ~= velocidad then
		h.WalkSpeed = velocidad
	end
	local salto = if quieto then 0 else Config.Jugador.Salto
	if h.JumpHeight ~= salto then
		h.JumpHeight = salto
	end
	local porSegundo = Config.Jugador.EnergiaPorSegundo + puntosEn(e, "Energia") * Config.Jugador.EnergiaRecuperaPorPunto
	porSegundo *= 1 + runa(e, "energia") * peso(e)
	e.energia = math.min(energiaMaxima(e), e.energia + porSegundo * dt)
	local mostrada = math.floor(e.energia)
	if e.jugador:GetAttribute("Energia") ~= mostrada then
		e.jugador:SetAttribute("Energia", mostrada)
	end
	if h.Health < h.MaxHealth then
		if Config.dentro(Config.Pueblo, pos) then
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * Config.Jugador.CuraPueblo * dt)
		elseif ahora - ent.golpeado > Config.Jugador.EsperaCura then
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * Config.Jugador.CuraPorSegundo * (1 + runa(e, "cura") * peso(e)) * dt)
		end
	end
end

-- Si alguien se teletransporta con trampas, vuelve a donde estaba. Corriendo, esquivando y embistiendo no se pasa de 60 por
-- segundo: cada segundo se ganan 70 de margen y se juntan hasta 200. Así se perdona una conexión que se congela 7 segundos,
-- pero nadie viaja a saltos.
local PERDIDO = 4 -- segundos
local function vigilar(e: Estado)
	local pos = Jugadores.posicion(e.jugador)
	local antes = e.ultimaPos
	if not pos then
		-- No ha caído, pero su cuerpo no está en ningún lado: se le rompió, o hace trampa para que nadie le pegue. Cae y reaparece.
		if not e.muerto then
			e.sospechas += 1
			if e.sospechas >= PERDIDO then
				e.sospechas = 0
				local h = humanoide(e.jugador)
				if h and h.Health > 0 then
					h.Health = 0
				else
					e.muerto = true
					task.spawn(crearPersonaje, e.jugador)
				end
			end
		end
		return
	end
	e.margen = math.min(MARGEN, e.margen + 70)
	local salto = brinco(e, pos)
	if antes and salto > e.margen then
		e.sospechas += 1
		if e.sospechas >= 2 then
			Jugadores.llevar(e, CFrame.new(antes))
		end
		return
	end
	e.margen -= salto
	e.sospechas = 0
	e.ultimaPos = pos
	if pos.Y < -40 then -- cayó fuera del mapa
		local h = humanoide(e.jugador)
		if h then
			h.Health = 0
		end
	end
end

function Jugadores.iniciar()
	Players.CharacterAutoLoads = false
	Mochila.alEmpunar = alEmpunar
	Mochila.alActivar = usarObjeto
	Combate.alDanar = function(j: Player, familia: string, vida: number)
		Jugadores.darExpReliquia(j, familia, vida * Config.Reliquia.ExpPorDano)
		if Habilidades.Familias[familia].tipo == "poder" then
			Jugadores.mision(j, "usar")
		end
	end
	Players.PlayerAdded:Connect(alEntrar)
	Players.PlayerRemoving:Connect(alSalir)
	for _, j in Players:GetPlayers() do
		task.spawn(alEntrar, j)
	end
	Remotos.Usar.OnServerEvent:Connect(usar)
	Remotos.Esquivar.OnServerEvent:Connect(esquivar)
	Remotos.Saltar.OnServerEvent:Connect(saltar)
	Remotos.PasoVeloz.OnServerEvent:Connect(pasoVeloz)
	Combate.alEsquivar = esquivaJusta
	Remotos.Cambiar.OnServerEvent:Connect(cambiar)
	Remotos.Equipar.OnServerEvent:Connect(equipar)
	Remotos.Casillas.OnServerEvent:Connect(function(j: Player, pocas: unknown)
		local e = estados[j]
		if e and type(pocas) == "boolean" and Jugadores.permitir(e, "Casillas", 0.2) then
			e.pocas = pocas
		end
	end)
	Remotos.UsarObjeto.OnServerEvent:Connect(function(j: Player, id: unknown)
		local e = estados[j]
		if e and type(id) == "string" and Config.Objetos[id] and Jugadores.permitir(e, "UsarObjeto", 0.2) then
			usarObjeto(j, id)
		end
	end)

	Firme.cada(0.1, function(dt)
		for _, e in estados do
			Firme.hacer(ticRapido, e, dt)
		end
	end)
	Firme.cada(1, function()
		for _, e in estados do
			Firme.hacer(vigilar, e)
		end
	end)
	local vuelta = 0
	Firme.cada(30, function() -- cada 90 s; a quien Roblox no le recibió la última, cada 30
		vuelta += 1
		for j, e in estados do
			if e.puedeGuardar and (vuelta % 3 == 0 or e.sinGuardar > 0) then
				task.spawn(guardarSeguido, j, e)
			end
		end
	end)
	game:BindToClose(function()
		for j, e in table.clone(estados) do
			if e.puedeGuardar then
				task.spawn(Datos.guardar, j.UserId, e.partida, true)
			end
		end
		Datos.esperarPendientes(28)
	end)
end

return Jugadores
