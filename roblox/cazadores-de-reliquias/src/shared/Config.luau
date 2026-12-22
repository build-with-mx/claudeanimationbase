--!strict
-- Números generales del juego: aquí se ajusta la dificultad sin tocar la lógica.
local Config = {}

Config.Atributos = { "Vida", "Arma", "Poder", "Energia" }
Config.InfoAtributos = {
	Vida = { icono = "❤️", nombre = "Vida", texto = "+8 de vida máxima" },
	Arma = { icono = "⚔️", nombre = "Arma", texto = "+1.5% de daño con armas" },
	Poder = { icono = "✨", nombre = "Poder", texto = "+1.5% de daño con poderes" },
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

export type InfoEnemigo = {
	nombre: string, vida: number, dano: number, velocidad: number, alerta: number, correa: number,
	alcance: number, espera: number, radio: number, altura: number, exp: number, monedas: number,
	reaparece: number, elemento: string?,
}
Config.Enemigos = {
	Guardian = {
		nombre = "Guardián de piedra", vida = 90, dano = 12, velocidad = 12, alerta = 45, correa = 90,
		alcance = 8, espera = 1.8, radio = 3, altura = 7, exp = 18, monedas = 8, reaparece = 20, elemento = "Rayo",
	},
	Espiritu = {
		nombre = "Espíritu errante", vida = 60, dano = 9, velocidad = 14, alerta = 60, correa = 100,
		alcance = 38, espera = 2.4, radio = 2.5, altura = 6, exp = 22, monedas = 10, reaparece = 25, elemento = "Hielo",
	},
	Coloso = {
		nombre = "Coloso del Eclipse", vida = 2200, dano = 26, velocidad = 11, alerta = 85, correa = 100,
		alcance = 16, espera = 2.2, radio = 8, altura = 22, exp = 350, monedas = 200, reaparece = 120, elemento = "Sombra",
	},
} :: { [string]: InfoEnemigo }

Config.Jefe = {
	VidaPorJugadorExtra = 0.6,
	DanoMinimoParaPremio = 0.03, -- hay que quitarle al menos 3% de su vida
	PoderPropio = "Sombra",
	ProbabilidadPropia = 10, -- %
	SuertePorIntento = 5, -- % que sube cada vez que no sale
	ReinicioSinJugadores = 20,
}

Config.Cofres = {
	Comun = { nombre = "Cofre común", espera = 180, color = Color3.fromRGB(150, 100, 60), monedas = 15, exp = 10 },
	Raro = { nombre = "Cofre raro", espera = 480, color = Color3.fromRGB(60, 130, 230), monedas = 50, exp = 30 },
	Infernal = { nombre = "Cofre infernal", espera = 900, color = Color3.fromRGB(190, 30, 30), monedas = 120, exp = 70 },
	Elegido = { nombre = "Cofre del Elegido", espera = 0, color = Color3.fromRGB(240, 200, 80), monedas = 0, exp = 0 },
} :: { [string]: { nombre: string, espera: number, color: Color3, monedas: number, exp: number } }

Config.Tienda = { CofreComun = 250, ReiniciarPuntos = 100 }

-- Zonas (rectángulos vistos desde arriba)
export type Zona = { nombre: string, x0: number, x1: number, z0: number, z1: number }
Config.Pueblo = { nombre = "🏛️ Refugio (zona segura)", x0 = -90, x1 = 90, z0 = -80, z1 = 80 } :: Zona
Config.ZonaRoja = { nombre = "☠️ ZONA ROJA: otros jugadores pueden atacarte", x0 = -200, x1 = 200, z0 = 140, z1 = 460 } :: Zona
Config.Templo = { nombre = "🌑 Templo del Eclipse", x0 = -80, x1 = 80, z0 = -640, z1 = -480 } :: Zona
Config.Ruinas = { nombre = "🌿 Ruinas olvidadas", x0 = -200, x1 = 200, z0 = -480, z1 = -80 } :: Zona

function Config.dentro(z: Zona, p: Vector3): boolean
	return p.X > z.x0 and p.X < z.x1 and p.Z > z.z0 and p.Z < z.z1
end

Config.Misiones = {
	{ id = "cofre", texto = "Abre el Cofre del Elegido y recibe tu primer poder", objetivo = "CofreElegido" },
	{ id = "cambiar", texto = "Cambia de arma a poder (F o 🔄)" },
	{ id = "cazar", texto = "Vence a 3 enemigos en las ruinas", objetivo = "EntradaRuinas", meta = 3 },
	{ id = "punto", texto = "Abre el menú (M o 🎒) y reparte un punto de atributo" },
	{ id = "cofres", texto = "Abre 2 cofres escondidos en las ruinas", meta = 2 },
	{ id = "jefe", texto = "Derrota al Coloso en el Templo del Eclipse", objetivo = "EntradaTemplo" },
	{ id = "fin", texto = "Caza reliquias mejores… o entra a la zona roja ☠️" },
} :: { { id: string, texto: string, objetivo: string?, meta: number? } }

return Config
