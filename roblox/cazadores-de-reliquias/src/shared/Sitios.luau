--!strict
-- Los lugares del mundo que enseña el mapa del menú (client/Menu/Mapa) y adonde sabe llevarte el rastro de luz (client/Rastro): quién vive
-- en cada uno, de qué nivel es y por dónde se llega. Aquí no están los cofres ni las armas escondidas: ésos se encuentran jugando.
local Config = require(script.Parent:WaitForChild("Config"))

local Sitios = {}
export type Sitio = {
	id: string, -- "JefePiedra", "Saqueador2", "Altar"…
	clase: string, -- "jefe", "campamento", "servicio" (los del refugio), "pelea" (el coliseo) o "zona" (un lugar apartado con sus propios campamentos)
	nombre: string, nivel: number, -- 0: no tiene
	tipo: string?, cuantos: number?, -- quién vive ahí
	marca: string?, -- la pieza del mapa hacia donde te lleva la flecha: el lugar o su puerta…
	punto: Vector3?, -- …o el punto, si no tiene pieza
	cerca: number, -- a esta distancia ya llegaste…
	zona: Config.Zona?, -- …o en cuanto entras aquí
	roja: boolean, -- está en la zona roja
	secreto: boolean, -- no se dice dónde queda hasta que venciste a su jefe
	dentro: Config.Zona?, -- está adentro de un lugar apartado: desde afuera, lo que se busca es la puerta de ese lugar
}

local LUGAR: { [string]: string } = {
	Saqueador = "Campamento de saqueadores", Centinela = "Ruedo de centinelas", Espiritu = "Cementerio de espíritus", Momia = "Arenas de las momias",
	Chacal = "Santuario del chacal", Esqueleto = "Campo de huesos", Brujo = "Guarida de los brujos",
	LoboCristal = "Guarida de los lobos", Escarchado = "Puesto de los escarchados", Alfa = "Trono del alfa",
}

local todos: { Sitio } = {}
local function agrega(s: Sitio)
	table.insert(todos, s)
end
for _, tipo in Config.OrdenJefes do
	local jefe = Config.Enemigos[tipo].jefe
	if jefe then
		local marca: string? = nil
		for nombre, z in Config.ZonaDeEntrada :: { [string]: Config.Zona } do
			marca = if z == jefe.zona then nombre else marca
		end
		-- La que no tiene puerta es la que despierta en su piedra: sólo la conoce quien ya la encontró.
		agrega({ id = tipo, clase = "jefe", nombre = Config.Enemigos[tipo].nombre, nivel = jefe.nivel, tipo = tipo, marca = marca, cerca = 14, zona = jefe.zona, roja = false, secreto = marca == nil })
	end
end
local van: { [string]: number } = {}
for _, c in Config.Campamentos do
	local n = (van[c.tipo] or 0) + 1
	van[c.tipo] = n
	local p, info = Vector3.new(c.x, 0, c.z), Config.Enemigos[c.tipo]
	agrega({ id = c.tipo .. n, clase = "campamento", nombre = LUGAR[c.tipo] or info.nombre, nivel = info.nivel or 1, tipo = c.tipo, cuantos = c.cuantos, punto = p, cerca = 24, roja = Config.dentro(Config.ZonaRoja, p), secreto = false, dentro = c.dentro })
end
agrega({ id = "Altar", clase = "servicio", nombre = "Altar de los poderes", nivel = 0, marca = "AltarPoderes", cerca = 10, roja = false, secreto = false })
agrega({ id = "Forja", clase = "servicio", nombre = "Forja del refugio", nivel = 0, marca = "Forja", cerca = 10, roja = false, secreto = false })
agrega({ id = "Valle", clase = "zona", nombre = "El Valle del Coloso Dormido", nivel = Config.Cruces.Nieve.nivel or 1, marca = "EntradaNieve", cerca = 14, zona = Config.Nieve, roja = false, secreto = false })
agrega({ id = "Coliseo", clase = "pelea", nombre = "Coliseo de la zona roja", nivel = 0, punto = Vector3.new(0, 0, 300), cerca = 56, roja = true, secreto = false })

-- En el orden en que se recorren: lo del refugio, la selva del más fácil al más difícil y, al final, la zona roja.
local function turno(s: Sitio): number
	return (if s.clase == "servicio" then 0 elseif s.roja then 200 else 100) + (if s.clase == "pelea" then 0 else s.nivel) + (if s.clase == "jefe" then 0.5 else 0)
end
local puesto: { [string]: number } = {}
for i, s in todos do
	puesto[s.id] = i
end
table.sort(todos, function(a: Sitio, b: Sitio): boolean
	local x, y = turno(a), turno(b)
	return if x ~= y then x < y else puesto[a.id] < puesto[b.id]
end)
Sitios.Todos = todos
-- Los que salen en el mapa pintado: los campamentos de un lugar apartado no caben en él; en su lugar se ve la puerta.
local enMapa: { Sitio } = {}
for _, s in todos do
	if not s.dentro then
		table.insert(enMapa, s)
	end
end
Sitios.EnMapa = enMapa
-- Con cuál sale en el mapa: él mismo o, si está adentro de un lugar apartado, ese lugar.
function Sitios.visible(s: Sitio): Sitio
	for _, z in enMapa do
		if s.dentro and z.zona == s.dentro then
			return z
		end
	end
	return s
end
-- El viejo cazador: la flecha y el rastro saben llevarte con él, pero no es un lugar del mapa pintado.
Sitios.Cazador = { id = "Cazador", clase = "servicio", nombre = "El viejo cazador", nivel = 0, marca = "Cazador", cerca = 9, roja = false, secreto = false } :: Sitio

function Sitios.de(id: string): Sitio?
	if id == Sitios.Cazador.id then
		return Sitios.Cazador
	end
	for _, s in todos do
		if s.id == id then
			return s
		end
	end
	return nil
end

-- Dónde está de verdad (nil: todavía no llega esa parte del mapa). `desde`: dónde está quien lo busca; lo que queda adentro de un lugar
-- apartado, desde afuera se busca por su puerta.
function Sitios.donde(s: Sitio, desde: Vector3?): Vector3?
	local dentro = s.dentro
	if dentro and not (desde and Config.dentro(dentro, desde)) then
		s = Sitios.visible(s)
	end
	if s.punto then
		return s.punto
	end
	local mapa = workspace:FindFirstChild("Mapa")
	if mapa and s.marca then
		local p = mapa:FindFirstChild(s.marca)
		return if p and p:IsA("BasePart") then p.Position else nil
	elseif mapa and s.tipo then
		local jefe = Config.Enemigos[s.tipo].jefe
		for _, p in mapa:GetChildren() do
			if jefe and p:IsA("BasePart") and p:GetAttribute("Escondida") == jefe.poder then
				return p.Position
			end
		end
	end
	return nil
end

-- Todas las zonas, en el orden en que se revisan: las ruinas y la orilla tocan a otras, así que van al final.
local zonas: { Config.Zona } = { Config.Pueblo, Config.ZonaRoja }
table.move(Config.Lugares, 1, #Config.Lugares, 3, zonas)
table.insert(zonas, Config.Ruinas)
table.insert(zonas, Config.Orilla)
function Sitios.zonaDe(p: Vector3): Config.Zona?
	for _, z in zonas do
		if Config.dentro(z, p) then
			return z
		end
	end
	return nil
end
-- En qué lugar apartado (de los que no se llega caminando) está ese punto.
function Sitios.aparte(p: Vector3): Config.Zona?
	for _, z in Config.Aparte do
		if Config.dentro(z, p) then
			return z
		end
	end
	return nil
end

return Sitios
