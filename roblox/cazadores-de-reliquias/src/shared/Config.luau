--!strict
-- Números generales del juego: aquí se ajusta la dificultad sin tocar la lógica.
local Config = {}

Config.Atributos = { "Vida", "Arma", "Poder", "Velocidad", "Energia" }
Config.InfoAtributos = {
	Vida = { icono = "❤️", nombre = "Vida", texto = "+8 de vida máxima" },
	Arma = { icono = "⚔️", nombre = "Arma", texto = "+1.5% de daño con armas" },
	Poder = { icono = "✨", nombre = "Poder", texto = "+1.5% de daño con poderes" },
	Velocidad = { icono = "👟", nombre = "Velocidad", texto = "Corres más rápido (hasta +30%)" },
	Energia = { icono = "⚡", nombre = "Energía", texto = "+2 de energía y se recupera más rápido" },
} :: { [string]: { icono: string, nombre: string, texto: string } }
Config.PuntosPorNivel = 3
Config.TopeAtributo = 50
Config.NivelMaximo = 50

-- Experiencia para pasar del nivel n al n+1.
function Config.expParaSubir(nivel: number): number
	return math.floor(50 * nivel ^ 1.5 + 0.5)
end

Config.Jugador = {
	VidaBase = 100,
	VidaPorPunto = 8,
	DanoPorPunto = 0.015,
	EnergiaBase = 100,
	EnergiaPorPunto = 2,
	EnergiaPorSegundo = 13,
	EnergiaRecuperaPorPunto = 0.15,
	CuraPorSegundo = 0.05, -- fracción de la vida máxima
	EsperaCura = 6, -- segundos sin recibir daño
	CuraPueblo = 0.2,
	Velocidad = 20,
	VelocidadPorPunto = 0.12,
	Salto = 9,
	Reaparece = 4,
}

Config.Esquivar = { Costo = 15, Espera = 0.9, Invulnerable = 0.4, Velocidad = 65, Duracion = 0.22 }

Config.PvP = {
	Dano = 0.5, -- todo el daño entre jugadores se reduce para que las peleas duren
	PesoAtributos = 0.5, -- los atributos cuentan la mitad: manda la habilidad
	InmunidadControl = 3, -- tras un aturdimiento no te pueden aturdir otra vez durante este tiempo
	PierdeMonedas = 0.15,
	TopeMonedas = 500,
	RepetirVictima = 180, -- vencer otra vez al mismo jugador antes de esto no da premio
	EnCombate = 10, -- si sales del juego peleando, cuenta como derrota
	Exp = 60,
}

-- Zonas (rectángulos vistos desde arriba)
export type Zona = { nombre: string, x0: number, x1: number, z0: number, z1: number }
Config.Pueblo = { nombre = "🏛️ Refugio (zona segura)", x0 = -90, x1 = 90, z0 = -80, z1 = 80 } :: Zona
Config.ZonaRoja = { nombre = "☠️ ZONA ROJA: otros jugadores pueden atacarte", x0 = -200, x1 = 200, z0 = 140, z1 = 460 } :: Zona
Config.Templo = { nombre = "🗿 Templo del Guardián de Piedra", x0 = -80, x1 = 80, z0 = -640, z1 = -480 } :: Zona
Config.Tumba = { nombre = "💀 Tumba del Faraón Maldito", x0 = -386, x1 = -226, z0 = -340, z1 = -180 } :: Zona
Config.Campo = { nombre = "🌑 Campo del Señor de la Guerra", x0 = 226, x1 = 386, z0 = -340, z1 = -180 } :: Zona
Config.Ruinas = { nombre = "🌿 Ruinas olvidadas", x0 = -200, x1 = 200, z0 = -480, z1 = -80 } :: Zona

function Config.dentro(z: Zona, p: Vector3): boolean
	return p.X > z.x0 and p.X < z.x1 and p.Z > z.z0 and p.Z < z.z1
end

export type InfoEnemigo = {
	nombre: string, vida: number, dano: number, velocidad: number, alerta: number, correa: number,
	alcance: number, espera: number, radio: number, altura: number, exp: number, monedas: number,
	reaparece: number, elemento: string?,
	jefe: { zona: Zona, tabla: string, poder: string, icono: string, nivel: number, mision: string, esencias: number }?,
}
Config.Enemigos = {
	Centinela = {
		nombre = "Centinela de piedra", vida = 90, dano = 12, velocidad = 12, alerta = 45, correa = 90,
		alcance = 8, espera = 1.8, radio = 3, altura = 7, exp = 18, monedas = 8, reaparece = 20, elemento = "Runas",
	},
	Espiritu = {
		nombre = "Espíritu errante", vida = 60, dano = 9, velocidad = 14, alerta = 60, correa = 100,
		alcance = 38, espera = 2.4, radio = 2.5, altura = 6, exp = 22, monedas = 10, reaparece = 25, elemento = "Hielo",
	},
	JefePiedra = {
		nombre = "Guardián de Piedra", vida = 2200, dano = 26, velocidad = 11, alerta = 85, correa = 110,
		alcance = 16, espera = 2.2, radio = 8, altura = 24, exp = 350, monedas = 200, reaparece = 120, elemento = "Runas",
		jefe = { zona = Config.Templo, tabla = "JefePiedra", poder = "Runas", icono = "🗿", nivel = 5, mision = "jefe", esencias = 2 },
	},
	JefeFaraon = {
		nombre = "Faraón Maldito", vida = 3600, dano = 32, velocidad = 12, alerta = 85, correa = 110,
		alcance = 40, espera = 2, radio = 5, altura = 21, exp = 750, monedas = 400, reaparece = 150, elemento = "Maldicion",
		jefe = { zona = Config.Tumba, tabla = "JefeFaraon", poder = "Maldicion", icono = "💀", nivel = 12, mision = "faraon", esencias = 3 },
	},
	JefeGuerra = {
		nombre = "Señor de la Guerra", vida = 6000, dano = 40, velocidad = 14, alerta = 85, correa = 110,
		alcance = 18, espera = 1.8, radio = 6, altura = 22, exp = 1500, monedas = 800, reaparece = 180, elemento = "Sombra",
		jefe = { zona = Config.Campo, tabla = "JefeGuerra", poder = "Sombra", icono = "🌑", nivel = 20, mision = "guerra", esencias = 5 },
	},
} :: { [string]: InfoEnemigo }
Config.OrdenJefes = { "JefePiedra", "JefeFaraon", "JefeGuerra" }

Config.Jefe = {
	VidaPorJugadorExtra = 0.6,
	DanoMinimoParaPremio = 0.03, -- hay que quitarle al menos 3% de su vida
	ProbabilidadPropia = 10, -- % de que suelte su propio poder
	SuertePorIntento = 5, -- % que sube cada vez que no sale
	ReinicioSinJugadores = 20,
}

Config.Cofres = {
	Comun = { nombre = "Cofre común", espera = 180, color = Color3.fromRGB(150, 100, 60), monedas = 15, exp = 10 },
	Raro = { nombre = "Cofre raro", espera = 480, color = Color3.fromRGB(60, 130, 230), monedas = 50, exp = 30 },
	Infernal = { nombre = "Cofre infernal", espera = 900, color = Color3.fromRGB(190, 30, 30), monedas = 120, exp = 70 },
	Elegido = { nombre = "Cofre del Elegido", espera = 0, color = Color3.fromRGB(240, 200, 80), monedas = 0, exp = 0 },
} :: { [string]: { nombre: string, espera: number, color: Color3, monedas: number, exp: number } }

-- Zona de mejoras: cada arma y cada poder sube hasta nivel 10 y se puede despertar dos veces (rework).
Config.Mejora = {
	Tope = 10,
	DanoPorNivel = 0.03,
	Rework = {
		{ nombre = "Rework I", nivel = 5, esencias = 4, monedas = 500, dano = 0.08, area = 0.1, texto = "+8% daño, +10% área, animaciones y efectos nuevos" },
		{ nombre = "Rework II", nivel = 10, esencias = 10, monedas = 2000, dano = 0.18, area = 0.2, texto = "+18% daño, +20% área y cada habilidad termina con un remate" },
	},
	Remate = 0.3, -- fracción del daño que hace el golpe final del Rework II
	RadioRemate = 11,
}
function Config.precioMejora(nivel: number): number
	return math.floor((60 * (nivel + 1) ^ 1.3) / 10 + 0.5) * 10
end
-- Cuánto suman la mejora y el rework al daño.
function Config.danoMejora(nivel: number, rework: number): number
	local r = Config.Mejora.Rework[rework]
	return nivel * Config.Mejora.DanoPorNivel + (if r then r.dano else 0)
end
function Config.areaMejora(rework: number): number
	local r = Config.Mejora.Rework[rework]
	return 1 + (if r then r.area else 0)
end
Config.EsenciaCofre = { Raro = 0.35, Infernal = 1 } :: { [string]: number } -- probabilidad de una esencia antigua

-- Objetos que se usan desde la barra de Roblox
Config.OrdenObjetos = { "PocionVida", "PocionEnergia", "Amuleto", "PiedraRegreso" }
Config.Objetos = {
	PocionVida = { icono = "🧪", nombre = "Poción de vida", texto = "Cura 40% de tu vida (20% peleando con otro jugador)", precio = 40, color = Color3.fromRGB(230, 50, 60) },
	PocionEnergia = { icono = "🔋", nombre = "Poción de energía", texto = "Recupera 60 de energía", precio = 40, color = Color3.fromRGB(70, 150, 255) },
	Amuleto = { icono = "🛡️", nombre = "Amuleto de piedra", texto = "Recibes 30% menos daño durante 10 segundos", precio = 70, color = Color3.fromRGB(255, 190, 80) },
	PiedraRegreso = { icono = "🌀", nombre = "Piedra de regreso", texto = "Vuelves al refugio en 3 segundos si nadie te golpea", precio = 60, color = Color3.fromRGB(120, 255, 200) },
} :: { [string]: { icono: string, nombre: string, texto: string, precio: number, color: Color3 } }
Config.TopeObjetos = 20 -- de cada uno
Config.EsperaObjeto = 6 -- segundos entre un objeto y otro
Config.CaeObjeto = 0.15 -- probabilidad de que un enemigo normal suelte uno

Config.Tienda = { CofreComun = 250, ReiniciarPuntos = 100 }

Config.Misiones = {
	{ id = "cofre", texto = "Abre el Cofre del Elegido y recibe tu primer poder", objetivo = "CofreElegido" },
	{ id = "cambiar", texto = "Usa un ataque de tu PODER (Z, X, C o sus botones)" },
	{ id = "cazar", texto = "Vence a 3 enemigos en las ruinas", objetivo = "EntradaRuinas", meta = 3 },
	{ id = "punto", texto = "Abre el menú (M o 🎒) y reparte un punto de atributo" },
	{ id = "mejora", texto = "Mejora tu arma o tu poder en la forja del refugio", objetivo = "Forja" },
	{ id = "cofres", texto = "Abre 2 cofres escondidos en las ruinas", meta = 2 },
	{ id = "jefe", texto = "Nivel 5: derrota al Guardián de Piedra en su templo", objetivo = "EntradaTemplo" },
	{ id = "faraon", texto = "Nivel 12: derrota al Faraón Maldito en su tumba", objetivo = "EntradaTumba" },
	{ id = "rework", texto = "Despierta una reliquia: Rework I en la forja (nivel 5 de mejora)", objetivo = "Forja" },
	{ id = "guerra", texto = "Nivel 20: derrota al Señor de la Guerra", objetivo = "EntradaCampo" },
	{ id = "fin", texto = "Caza reliquias mejores… o entra a la zona roja ☠️" },
} :: { { id: string, texto: string, objetivo: string?, meta: number? } }

return Config
