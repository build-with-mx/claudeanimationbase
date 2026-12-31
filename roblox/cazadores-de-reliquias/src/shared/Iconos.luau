--!strict
-- Iconos de pixel art de la pantalla: una sola lámina («Iconos») y en qué casilla está cada dibujo.
-- Se piden con Piezas.dibujo; si la lámina no está, en su lugar sale el emoji.
local Imagenes = require(script.Parent.Imagenes)

local COLUMNAS, LADO = 16, 64 -- cada casilla: 32 × 32 pixeles de dibujo, guardados al doble
local ORDEN = {
	-- los ataques 2, 3 y 4 de cada familia
	"Espada2", "Espada3", "Espada4", "Lanza2", "Lanza3", "Lanza4", "Martillo2", "Martillo3", "Martillo4", "Alba2", "Alba3",
	"Alba4", "Arco2", "Arco3", "Arco4", "Guadana2", "Guadana3", "Guadana4", "Dragon2", "Dragon3", "Dragon4", "Fuego2", "Fuego3",
	"Fuego4", "Hielo2", "Hielo3", "Hielo4", "Rayo2", "Rayo3", "Rayo4", "Runas2", "Runas3", "Runas4", "Maldicion2", "Maldicion3",
	"Maldicion4", "Sombra2", "Sombra3", "Sombra4", "Cosmos2", "Cosmos3", "Cosmos4",
	-- botones
	"Esquivar", "PasoVeloz", "Fijar", "Candado", "Menu",
	-- armas y poderes
	"Espada", "Lanza", "Martillo", "Alba", "Arco", "Guadana", "Dragon", "Fuego", "Hielo", "Rayo", "Runas", "Maldicion", "Sombra",
	"Cosmos",
	-- objetos
	"PocionVida", "PocionEnergia", "Amuleto", "PiedraRegreso",
	-- datos
	"Vida", "Fuerza", "Poder", "Velocidad", "Energia", "Monedas", "Esencia", "Nivel", "Mision",
	-- equipo
	"Cabeza", "Hombros", "Espalda",
	-- jefes
	"JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios",
	-- runas de jefe
	"RunaPiedra", "RunaAlba", "RunaFaraon", "RunaAutomata", "RunaGuerra", "RunaFenix", "RunaLeviatan", "RunaDragon", "RunaDios",
	-- categorías
	"Comun", "Raro", "Epico", "Legendario", "Mitico", "Secreto", "Divino", "Infernal",
	-- menú
	"Cofre", "Altar", "Tienda", "Secretos", "Guia", "Exclusivo", "Ajustes", "Mejoras", "Pelea", "Rework",
	-- el equipo de cada jefe: su casco, sus hombreras y su capa
	"CabezaPiedra", "HombrosPiedra", "EspaldaPiedra", "CabezaAlba", "HombrosAlba", "EspaldaAlba", "CabezaFaraon", "HombrosFaraon", "EspaldaFaraon",
	"CabezaAutomata", "HombrosAutomata", "EspaldaAutomata", "CabezaGuerra", "HombrosGuerra", "EspaldaGuerra", "CabezaFenix", "HombrosFenix", "EspaldaFenix",
	"CabezaLeviatan", "HombrosLeviatan", "EspaldaLeviatan", "CabezaDragon", "HombrosDragon", "EspaldaDragon", "CabezaDios", "HombrosDios", "EspaldaDios",
	-- los paquetes de monedas de la tienda
	"Monedas1", "Monedas2", "Monedas3",
	-- los sonidos de victoria (Config.Memes)
	"MemeBocina", "MemeKazoo", "MemeRisas", "MemeAbucheo", "MemeResbalon", "MemeBoing", "MemeCabra", "MemePatito", "MemeVillano",
	"MemeCaja", "MemeGong", "MemeDisco", "MemePastelazo", "MemeTren", "MemeCerdito", "MemeCorneta", "MemeSorpresa",
	-- avisos
	"Espera", "Campana", "Refugio", "Reinicio",
	-- los enemigos chicos, y lo del cazador: te llama, hay premio que cobrar y sus encargos
	"Saqueador", "Centinela", "Espiritu", "Momia", "Chacal", "Esqueleto", "Brujo", "Llamado", "Cumplida", "Encargos",
	-- jugar con otros, y lo nuevo de cada versión
	"Amigos", "Novedades",
	-- el valle nevado y los suyos
	"Valle", "LoboCristal", "Alfa", "Escarchado",
	-- las mascotas: la cría de cada jefe
	"CriaPiedra", "CriaAlba", "CriaFaraon", "CriaAutomata", "CriaGuerra", "CriaFenix", "CriaLeviatan", "CriaDragon", "CriaDios", "Huella",
	-- reliquias nuevas, cada una con sus ataques 2, 3 y 4
	"Dagas", "Dagas2", "Dagas3", "Dagas4", "Marea", "Marea2", "Marea3", "Marea4",
	"Punos", "Punos2", "Punos3", "Punos4", "Jungla", "Jungla2", "Jungla3", "Jungla4",
	"Cadenas", "Cadenas2", "Cadenas3", "Cadenas4", "Tiempo", "Tiempo2", "Tiempo3", "Tiempo4",
	"Tridente", "Tridente2", "Tridente3", "Tridente4",
	"Serpiente", "Serpiente2", "Serpiente3", "Serpiente4",
}
local LUGAR: { [string]: Vector2 } = {}
for i, nombre in ORDEN do
	LUGAR[nombre] = Vector2.new((i - 1) % COLUMNAS, (i - 1) // COLUMNAS) * LADO
end

local Iconos = { Lado = Vector2.new(LADO, LADO), Orden = ORDEN }
function Iconos.lamina(): string?
	return if Imagenes.tarda("Iconos") then nil else Imagenes.de("Iconos")
end
function Iconos.lugar(nombre: string): Vector2?
	return LUGAR[nombre]
end

-- La runa de un jefe: JefePiedra -> RunaPiedra.
function Iconos.runa(jefe: string): string
	return "Runa" .. string.sub(jefe, 5)
end

-- Una pieza del equipo de un jefe: «Cabeza» de JefeAlba -> CabezaAlba.
function Iconos.equipo(puesto: string, jefe: string): string
	return puesto .. string.sub(jefe, 5)
end

-- El dibujo de un sonido de victoria: «cabra» -> MemeCabra.
function Iconos.meme(id: string): string
	return "Meme" .. string.upper(string.sub(id, 1, 1)) .. string.sub(id, 2)
end

-- La gema de una categoría, por su número (ver Botin.Rarezas).
local GEMAS = { "Comun", "Raro", "Epico", "Legendario", "Mitico", "Secreto", "Divino", "Infernal" }
function Iconos.rareza(n: number): string
	return GEMAS[n]
end

-- Los textos que manda el servidor empiezan con un emoji: qué dibujo le toca a cada uno.
local EMOJIS: { { string } } = {
	{ "🗡️", "Espada" }, { "🔱", "Lanza" }, { "🔨", "Martillo" }, { "🌅", "Alba" }, { "🏹", "Arco" }, { "🌘", "Guadana" }, { "🌑", "Sombra" }, { "🐉", "Dragon" },
	{ "🔥", "Fuego" }, { "❄️", "Hielo" }, { "⚡", "Rayo" }, { "🔶", "Runas" }, { "💀", "Maldicion" }, { "🌌", "Cosmos" }, { "🐍", "Serpiente" }, { "🐞", "Dagas" }, { "🐚", "Marea" }, { "🥊", "Punos" }, { "🌺", "Jungla" }, { "⛓️", "Cadenas" }, { "🕰️", "Tiempo" }, { "🪸", "Tridente" },
	{ "🔓", "Rework" }, { "🔒", "Candado" }, { "⭐", "Nivel" }, { "🪙", "Monedas" }, { "💠", "Esencia" }, { "📦", "Cofre" }, { "🗝️", "Secretos" }, { "🐾", "Huella" },
	{ "🔮", "Altar" }, { "☠️", "Pelea" }, { "🧪", "PocionVida" }, { "🔋", "PocionEnergia" }, { "🛡️", "Amuleto" }, { "🌀", "PiedraRegreso" }, { "🎯", "Mision" }, { "🏆", "Exclusivo" },
	{ "🗿", "JefePiedra" }, { "👹", "JefeGuerra" }, { "🪨", "RunaPiedra" }, { "🪲", "RunaFaraon" }, { "⚔️", "Fuerza" }, { "👑", "Cabeza" }, { "🧥", "Espalda" }, { "🌟", "Rework" }, { "⬆️", "Mejoras" }, { "🔷", "RunaPiedra" }, { "✨", "Poder" }, { "👊", "Fuerza" }, { "💫", "PasoVeloz" }, { "👁️", "Fijar" }, { "🎖️", "Nivel" }, { "🎒", "Menu" },
	{ "⚪", "Comun" }, { "🔵", "Raro" }, { "🟣", "Epico" }, { "🟡", "Legendario" }, { "🔴", "Mitico" }, { "🟢", "Secreto" }, { "💎", "Mejoras" },
	{ "⚙️", "RunaAutomata" }, { "🌊", "RunaLeviatan" }, { "🐲", "RunaDragon" }, { "🌞", "RunaDios" }, { "🎭", "JefeDios" }, { "🔔", "Campana" }, { "🏠", "Refugio" },
	{ "🏛️", "Refugio" }, { "⏳", "Espera" }, { "🔄", "PiedraRegreso" }, { "☀️", "JefeDios" }, { "🌿", "Secretos" },
	{ "📜", "Encargos" }, { "❗", "Llamado" }, { "✅", "Cumplida" }, { "👥", "Amigos" }, { "📣", "Novedades" }, { "🏔️", "Valle" },
}
-- Y los que nunca empiezan un texto.
local OTROS: { [string]: string } = {
	Vida = "❤️", Velocidad = "👟", Energia = "⚡", Hombros = "🎽", Tienda = "💰", Guia = "📖", Ajustes = "⚙️", Divino = "🌟", Infernal = "🔥",
	JefeAlba = "🌅", JefeFaraon = "⚱️", JefeAutomata = "🤖", JefeFenix = "🐦", JefeLeviatan = "🌊", JefeDragon = "🐉",
	RunaAlba = "🌅", RunaGuerra = "👹", RunaFenix = "🐦",
	Saqueador = "🤠", Centinela = "🗿", Espiritu = "👻", Momia = "🤕", Chacal = "🐺", Esqueleto = "💀", Brujo = "🧙", LoboCristal = "🐺", Alfa = "🐺", Escarchado = "🧊",
	CriaPiedra = "🗿", CriaAlba = "🌅", CriaFaraon = "⚱️", CriaAutomata = "🤖", CriaGuerra = "👹", CriaFenix = "🐥", CriaLeviatan = "🐳", CriaDragon = "🐲", CriaDios = "🎭",
	MemeBocina = "📢", MemeKazoo = "🎺", MemeRisas = "😂", MemeAbucheo = "👎", MemeResbalon = "🍌", MemeBoing = "🌀", MemeCabra = "🐐", MemePatito = "🦆", MemeVillano = "😈",
	MemeCaja = "💰", MemeGong = "🛎️", MemeDisco = "💿", MemePastelazo = "🎂", MemeTren = "🚂", MemeCerdito = "🐷", MemeCorneta = "🥳", MemeSorpresa = "🎁",
}
-- El emoji de un dibujo, para cuando la lámina no ha llegado.
function Iconos.emoji(nombre: string): string?
	nombre = string.match(nombre, "^(Cabeza)%u") or string.match(nombre, "^(Hombros)%u") or string.match(nombre, "^(Espalda)%u") or string.match(nombre, "^(Monedas)%d") or nombre -- las de un jefe usan el de su lugar
	for _, e in EMOJIS do
		if e[2] == nombre then
			return e[1]
		end
	end
	return OTROS[nombre]
end
-- El dibujo con que empieza un texto y lo que queda sin su emoji.
function Iconos.leer(t: string): (string?, string)
	for _, e in EMOJIS do
		local n = #e[1]
		if string.sub(t, 1, n) == e[1] then
			return e[2], (string.gsub(string.sub(t, n + 1), "^%s+", ""))
		end
	end
	return nil, t
end

return Iconos
