--!strict
-- Lo que dicen los vecinos del refugio. Cada renglón mira cómo vas y devuelve qué decir, o nada si no viene al caso: primero van los que te
-- sirven ahora mismo. Los precios salen de Config, así que nunca mienten. A quien juega se le habla de tú y sin suponer si es él o ella.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Sitios = require(Compartido:WaitForChild("Sitios"))
local Datos = require(script.Parent:WaitForChild("Menu"):WaitForChild("Datos"))
local num = Datos.num

local Charlas = {}
type Renglon = () -> string?

local function fijo(t: string): Renglon
	return function()
		return t
	end
end
-- ¿Hay algún ataque que ya se pueda despertar?
local function porDespertar(): boolean
	for _, familia in Datos.mias() do
		for i = 1, 4 do
			if Config.Reliquia.Rework[Datos.rework(familia, i) + 1] and Datos.faltaParaDespertar(familia, i) == nil then
				return true
			end
		end
	end
	return false
end
-- Una pista de cada arma escondida que todavía no tengas.
local function pista(familia: string): Renglon
	return function()
		return if Datos.reliquias[familia] then nil else "Escucha bien. " .. Config.Escondidas[familia].pista
	end
end

local TODAS: { [string]: { Renglon } } = {
	Herrera = {
		function()
			local n = num("Puntos")
			return if n > 0 then `Traes {n} {if n == 1 then "punto" else "puntos"} sin repartir. Abre el menú, entra a Héroe y ponte más fuerte.` else nil
		end,
		function()
			return if porDespertar() then "¡Uno de tus ataques ya puede tener su rework! Acércate a mi yunque y lo dejamos como nuevo." else nil
		end,
		fijo("Armas y poderes suben solos con el uso. Yo hago el rework de sus ataques: para eso quiero esencias."),
		fijo("Las esencias las sueltan los jefes. Tráeme una y verás de qué está hecho ese filo."),
		fijo("¿El ruido? Es música. Cuando dejo de martillar, el refugio se preocupa."),
	},
	Mercader = {
		function()
			return if num("Monedas") >= Config.Objetos.PocionVida.precio and Datos.objetos("PocionVida") == 0
				then `¿Vas a salir sin pociones? La de vida cuesta {Config.Objetos.PocionVida.precio} monedas.` else nil
		end,
		fijo(`El cofre que vendo cuesta {Config.Tienda.CofreComun} monedas y siempre trae una reliquia. Cuál te toca, eso ya es suerte.`),
		fijo("La piedra de regreso te trae al refugio en 3 segundos. La inventó alguien con mucho miedo."),
		fijo("El amuleto te ahorra casi un tercio del daño por diez segundos. Guárdalo para cuando el jefe se enoje."),
		fijo("Dicen que los saqueadores revenden mis pociones. Gánales: a veces se les cae una."),
	},
	Guardiana = {
		function()
			return if Datos.txt("Poder") == "" then "El cofre dorado de la plaza guarda tu primer poder. Ábrelo: lleva siglos esperándote." else nil
		end,
		fijo(`En ti sólo cabe un poder a la vez. Cambiarlo cuesta {Config.Altar.Monedas} monedas y el altar descansa {Config.Altar.Espera // 60} minutos.`),
		fijo("Cada poder guarda su propio nivel. Ninguno se ofende si regresas con él."),
		fijo("Cada cristal del altar es un poder distinto. Los que te faltan andan allá afuera, en cofres y jefes."),
	},
	Maestra = {
		fijo("Pégales sin miedo: son de paja. El tablero te dice cuánto daño haces por segundo."),
		fijo("La marca del piso es donde va a caer el golpe. Sal de ahí y pega después."),
		fijo("Esquiva justo antes de que te toquen: por un instante nada te da."),
		fijo("Los muñecos no dan experiencia. Tu arma sólo aprende peleando de verdad."),
		fijo("Fija la mirada con el botón del ojo: caminas de lado y tus golpes salen hacia donde ves."),
	},
	Cartografo = {
		function()
			local s = Sitios.de(Datos.conviene())
			return if s then `A tu nivel le queda bien: {s.nombre}. Tócalo en el mapa y aprieta GUÍAME.` else nil
		end,
		fijo("Todo el mundo está en este tablero, menos lo que alguien escondió a propósito."),
		fijo("Perdí un mapa en el río. El río también sale en el mapa, así que técnicamente lo encontré."),
		fijo("Hay jefes que viven tan lejos que no caben en la hoja. A ésos se llega por su puerta."),
	},
	Hortelana = {
		fijo("Las capibaras llegaron solas. Nadie las invitó y nadie las va a correr."),
		fijo("Aquí adentro nadie te puede lastimar. Respira: la vida se recupera sola."),
		fijo("El maíz crece chueco desde que despertó el dragón. Sabe igual."),
		fijo("Al este están las huertas grandes. Las flores azules brillan solitas; las doradas nomás presumen."),
		fijo("Le hablo a las calabazas todas las mañanas. Un día de éstos me contestan."),
	},
	Cazador = {
		function()
			if not Datos.vencido(Config.Encargos.Abre) or Datos.txt("Trabajo") ~= "" then
				return nil
			end
			return if num("Diario") > 0 then "Hoy tengo un encargo especial. Quien me lo cumpla se lleva un cofre." else "Tengo encargos en mi tablero. Háblame y escoge uno: pagan bien."
		end,
		fijo("¿No sabes por dónde seguir? En el menú, en Misiones, aprieta GUÍAME y sigue el rastro dorado."),
		fijo("Cuatro golpes seguidos, y el último pega más fuerte. Cuéntalos."),
		fijo("Con los jefes no hay prisa: sal de la marca roja y pega después."),
		fijo("Empecé con una espada vieja, igual que tú. Es ésta misma."),
	},
	Abuelo = {
		pista("Alba"),
		pista("Arco"),
		pista("Guadana"),
		pista("Punos"),
		pista("Tridente"),
		fijo("Ocho sellos cierran la puerta del oeste. Cada jefe que vences enciende el suyo."),
		fijo("En el camino del oeste hay una estela por cada jefe. Acércate a leerla y sabrás dónde buscarlo."),
		fijo("El chocolate se toma despacio. A los jefes también: mira primero, pega después."),
		fijo("Antes había una ciudad aquí. Nosotros nomás barremos lo que quedó."),
	},
}
Charlas.Todas = TODAS

local va: { [string]: number } = {} -- por cuál va cada quien
function Charlas.siguiente(id: string): string?
	local suyas = TODAS[id]
	if not suyas then
		return nil
	end
	for _ = 1, #suyas do
		local i = (va[id] or 0) % #suyas + 1
		va[id] = i
		local t = suyas[i]()
		if t then
			return t
		end
	end
	return nil
end

return Charlas
