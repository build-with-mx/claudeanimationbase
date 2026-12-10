--!strict
-- Números y listas del juego en un solo lugar, para ajustar la dificultad sin tocar la lógica.
-- Escala: un jugador mide ~5 studs. Todo lo de la casa es gigante a su lado.

export type Material = "Clips" | "Botones" | "Pelusa" | "Hilo"

export type InfoMaterial = {
	id: Material,
	nombre: string,
	icono: string,
	color: Color3,
}

export type Receta = {
	id: string,
	nombre: string,
	icono: string,
	descripcion: string,
	nivel: number, -- nivel mínimo para fabricarla
	costo: { [string]: number }, -- material -> cantidad
	tipo: "arma" | "curacion" | "escondite",
	-- armas
	dano: number?,
	espera: number?, -- segundos entre golpes
	alcance: number?,
	empuje: number?,
	-- curación
	cura: number?,
}

export type Mision = {
	id: string,
	texto: string,
	objetivo: string?, -- nombre de una pieza del mapa a señalar con la flecha
}

local Config = {}

Config.Materiales = {
	{ id = "Clips", nombre = "Clips", icono = "📎", color = Color3.fromRGB(190, 200, 215) },
	{ id = "Botones", nombre = "Botones", icono = "🔘", color = Color3.fromRGB(230, 90, 90) },
	{ id = "Pelusa", nombre = "Pelusa", icono = "☁️", color = Color3.fromRGB(205, 205, 215) },
	{ id = "Hilo", nombre = "Hilo", icono = "🧵", color = Color3.fromRGB(90, 140, 240) },
} :: { InfoMaterial }

local recetas: { Receta } = {
	{
		id = "Espada",
		nombre = "Espada de clip",
		icono = "🗡️",
		descripcion = "Rápida. Tu primera arma.",
		nivel = 1,
		costo = { Clips = 1 },
		tipo = "arma",
		dano = 10,
		espera = 0.45,
		alcance = 8,
		empuje = 20,
	},
	{
		id = "Vendas",
		nombre = "Vendas de pelusa",
		icono = "🩹",
		descripcion = "Úsala para curarte 40 de vida.",
		nivel = 1,
		costo = { Pelusa = 3, Hilo = 1 },
		tipo = "curacion",
		cura = 40,
	},
	{
		id = "Martillo",
		nombre = "Martillo de botón",
		icono = "🔨",
		descripcion = "Lento pero fuerte. Empuja lejos.",
		nivel = 3,
		costo = { Clips = 2, Botones = 3, Hilo = 1 },
		tipo = "arma",
		dano = 22,
		espera = 0.9,
		alcance = 9,
		empuje = 60,
	},
	{
		id = "Nido",
		nombre = "Nido de pelusa",
		icono = "🪺",
		descripcion = "Escondite: reapareces aquí y descansas.",
		nivel = 1,
		costo = { Pelusa = 10, Hilo = 3 },
		tipo = "escondite",
	},
}
Config.Recetas = recetas

function Config.receta(id: string): Receta?
	for _, r in recetas do
		if r.id == id then
			return r
		end
	end
	return nil
end

-- Experiencia total necesaria para llegar a cada nivel (índice = nivel).
Config.ExpPorNivel = { 0, 40, 110, 220, 380 } :: { number }
Config.NivelMaximo = #Config.ExpPorNivel
Config.VidaBase = 100
Config.VidaPorNivel = 10

Config.Exp = {
	Material = 1,
	Fabricar = 5,
	Hormiga = 12,
	Mision = 15,
}

Config.Energia = {
	Maxima = 100,
	PerdidaQuieto = 0.05, -- por segundo
	PerdidaCaminando = 0.25,
	PerdidaCorriendo = 0.9,
	Migaja = 30,
	DescansoPorSegundo = 4, -- dentro de un escondite o del campamento
}

Config.Velocidad = {
	Normal = 16,
	Corriendo = 24,
	SinEnergia = 10,
}

Config.Vida = {
	RegeneracionPorSegundo = 1.5, -- sólo si tienes energía
	EsperaTrasGolpe = 5, -- segundos sin recibir daño para empezar a regenerar
	DescansoPorSegundo = 6,
}

Config.Escondites = {
	Maximo = 3,
	RadioDescanso = 12,
	SinPeleaSegundos = 8, -- no se construye si te golpearon hace menos de esto
	DistanciaMinimaCampamento = 60,
}

Config.Hormiga = {
	Vida = 30,
	Dano = 8,
	EsperaGolpe = 1.2,
	Velocidad = 11, -- más lenta que el jugador: siempre puedes huir
	RadioAlerta = 45,
	RadioCorrea = 90, -- si se aleja tanto de su casa, vuelve
	Reaparece = 20,
	ProbMigaja = 0.7,
}

Config.Recoger = {
	Radio = 7,
	ReapareceMaterial = 45, -- segundos
}

local misiones: { Mision } = {
	{ id = "clip", texto = "Recoge el clip brillante", objetivo = "ClipInicial" },
	{ id = "espada", texto = "Pulsa 🔨 Fabricar y crea la espada de clip" },
	{ id = "hormiga", texto = "¡Una hormiga! Atácala con tu espada (clic o ⚔️)", objetivo = "HormigaInicial" },
	{ id = "migaja", texto = "Come la migaja para recuperar energía", objetivo = "MigajaInicial" },
	{ id = "salir", texto = "Sal de debajo del sofá", objetivo = "SalidaSofa" },
	{ id = "materiales", texto = "Junta 10 pelusas ☁️ y 3 hilos 🧵" },
	{ id = "nido", texto = "Construye tu primer escondite (🪺 Nido)" },
	{ id = "estanteria", texto = "Sube a lo alto de la estantería, libro por libro", objetivo = "CimaEstanteria" },
	{ id = "nivel3", texto = "Llega a nivel 3 y fabrica el martillo de botón" },
	{ id = "fin", texto = "El Rey Ácaro guarda la Lente… (llega en la próxima versión)" },
}
Config.Misiones = misiones

Config.ZonaSegura = {
	-- campamento bajo el sofá: no hay enemigos dentro
	Centro = Vector3.new(0, 0, -320),
	Tamano = Vector3.new(272, 60, 144),
}

function Config.enZonaSegura(p: Vector3): boolean
	local c, t = Config.ZonaSegura.Centro, Config.ZonaSegura.Tamano
	return math.abs(p.X - c.X) < t.X / 2 and math.abs(p.Z - c.Z) < t.Z / 2 and p.Y < c.Y + t.Y / 2
end

return Config
