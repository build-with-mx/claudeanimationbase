--!strict
-- Números y listas del juego en un solo lugar, para ajustar la dificultad sin tocar la lógica.
-- Escala: un jugador mide ~5 studs. Todo lo de la casa es gigante a su lado.

export type Material = "Clips" | "Botones" | "Pelusa" | "Hilo" | "Mandibula" | "PataSaltamontes"

export type InfoMaterial = {
	id: Material,
	nombre: string,
	icono: string,
	color: Color3,
	trofeo: boolean?, -- trofeos de subjefes y jefes: no se ven en la barra ni se pueden robar
}

export type Receta = {
	id: string,
	nombre: string,
	icono: string,
	descripcion: string,
	nivel: number, -- nivel mínimo para fabricarla
	costo: { [string]: number }, -- material -> cantidad
	tipo: "arma" | "curacion" | "escondite" | "equipo",
	-- armas
	dano: number?,
	espera: number?, -- segundos entre golpes
	alcance: number?,
	empuje: number?,
	-- curación
	cura: number?,
	-- equipo (se lleva puesto, no ocupa la barra)
	bloqueo: number?, -- fracción del daño que detiene al bloquear de frente
	salto: number?, -- altura de salto con este equipo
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
	{ id = "Mandibula", nombre = "Mandíbula de capitana", icono = "🦷", color = Color3.fromRGB(120, 40, 30), trofeo = true },
	{ id = "PataSaltamontes", nombre = "Pata de saltamontes", icono = "🦵", color = Color3.fromRGB(90, 160, 60), trofeo = true },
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
		id = "Escudo",
		nombre = "Escudo de botón",
		icono = "🛡️",
		descripcion = "Al bloquear detienes casi todo el daño.",
		nivel = 2,
		costo = { Botones = 4, Hilo = 2 },
		tipo = "equipo",
		bloqueo = 0.8,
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
		id = "Lanza",
		nombre = "Lanza de mandíbula",
		icono = "🔱",
		descripcion = "Trofeo de la Capitana Hormiga. Largo alcance.",
		nivel = 4,
		costo = { Mandibula = 1, Clips = 3, Hilo = 2 },
		tipo = "arma",
		dano = 18,
		espera = 0.5,
		alcance = 12,
		empuje = 25,
	},
	{
		id = "Ancas",
		nombre = "Ancas de saltamontes",
		icono = "🦗",
		descripcion = "Trofeo del Saltamontes Tronador. Saltas mucho más alto.",
		nivel = 5,
		costo = { PataSaltamontes = 1, Hilo = 3, Botones = 5 },
		tipo = "equipo",
		salto = 13,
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
	Acaro = 15,
	Pececillo = 10,
	Rey = 120,
	Pulga = 4,
	Arana = 12,
	Escarabajo = 20,
	HormigaSoldado = 15,
	Capitana = 150,
	Saltamontes = 250,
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

-- Bloquear y esquivar
Config.Defensa = {
	BloqueoSinEscudo = 0.5, -- fracción del daño que detienes bloqueando sin escudo
	VelocidadBloqueando = 8,
	EsquivarEspera = 0.9, -- segundos entre esquivas
	EsquivarInvulnerable = 0.45, -- segundos en que nada te daña al rodar
	EsquivarEnergia = 5,
	EsquivarVelocidad = 70, -- studs por segundo durante el rodar
	EsquivarDuracion = 0.22,
}

export type InfoEnemigo = {
	Vida: number,
	Dano: number,
	EsperaGolpe: number,
	Velocidad: number,
	RadioAlerta: number,
	RadioCorrea: number, -- si se aleja tanto de su casa, vuelve
	Reaparece: number,
	ProbMigaja: number,
	Radio: number, -- tamaño para recibir golpes
}

Config.Enemigos = {
	-- débil, lenta: siempre puedes huir
	Hormiga = {
		Vida = 30,
		Dano = 8,
		EsperaGolpe = 1.2,
		Velocidad = 11,
		RadioAlerta = 45,
		RadioCorrea = 90,
		Reaparece = 20,
		ProbMigaja = 0.7,
		Radio = 3,
	},
	-- se agacha (❗) y salta hacia donde estabas: esquiva o bloquea, y pégale al aterrizar
	Acaro = {
		Vida = 20,
		Dano = 12,
		EsperaGolpe = 1.6, -- descanso después de cada salto
		Velocidad = 9,
		RadioAlerta = 32,
		RadioCorrea = 80,
		Reaparece = 25,
		ProbMigaja = 0.5,
		Radio = 2.5,
	},
	-- rápido: te roba un material y huye. Corre (Shift) para alcanzarlo
	Pececillo = {
		Vida = 15,
		Dano = 0,
		EsperaGolpe = 3,
		Velocidad = 20, -- más rápido que caminar (16), más lento que correr (24)
		RadioAlerta = 40,
		RadioCorrea = 120,
		Reaparece = 30,
		ProbMigaja = 0.3,
		Radio = 3,
	},
	-- salta en grupos, muy rápida y en zigzag
	Pulga = {
		Vida = 8,
		Dano = 4,
		EsperaGolpe = 0.8,
		Velocidad = 19,
		RadioAlerta = 35,
		RadioCorrea = 70,
		Reaparece = 25,
		ProbMigaja = 0.15,
		Radio = 1.5,
	},
	-- se queda lejos y lanza telaraña (❗) que te frena
	Arana = {
		Vida = 28,
		Dano = 6,
		EsperaGolpe = 3, -- entre disparos
		Velocidad = 12,
		RadioAlerta = 50,
		RadioCorrea = 90,
		Reaparece = 30,
		ProbMigaja = 0.5,
		Radio = 2.5,
	},
	-- coraza al frente; embiste (❗). Pégale por los lados o por detrás
	Escarabajo = {
		Vida = 90,
		Dano = 20,
		EsperaGolpe = 1.5, -- descanso tras embestir
		Velocidad = 7,
		RadioAlerta = 40,
		RadioCorrea = 90,
		Reaparece = 40,
		ProbMigaja = 0.8,
		Radio = 3.5,
	},
	-- escolta de la Capitana Hormiga
	HormigaSoldado = {
		Vida = 45,
		Dano = 10,
		EsperaGolpe = 1.0,
		Velocidad = 13,
		RadioAlerta = 45,
		RadioCorrea = 80,
		Reaparece = 30,
		ProbMigaja = 0.4,
		Radio = 3.5,
	},
} :: { [string]: InfoEnemigo }

Config.Arana = {
	DistanciaIdeal = 24, -- se mantiene a esta distancia
	Apuntar = 0.7, -- aviso antes de disparar
	VelocidadTela = 45,
	RadioTela = 4.5,
	Lento = 3, -- segundos frenado
}

Config.Escarabajo = {
	Apuntar = 0.8,
	VelocidadCarga = 34,
	DuracionCarga = 1.2,
	CorazaFrente = 0.15, -- daño que recibe por delante
	Espalda = 1.3, -- daño que recibe por los lados o detrás
}

Config.Lento = {
	Factor = 0.5, -- velocidad al estar enredado en telaraña
}

-- Subjefe de la Sala: Capitana Hormiga, en el hormiguero bajo la maceta
Config.Capitana = {
	VidaBase = 900,
	VidaPorJugadorExtra = 350,
	DanoMordida = 15,
	DanoCarga = 28,
	DanoAcido = 7, -- por segundo dentro del charco
	Velocidad = 12,
	VelocidadCarga = 42,
	Apuntar = 0.8,
	DuracionCarga = 1.0,
	Aturdida = 2.2,
	MultiplicadorNormal = 0.5,
	MultiplicadorAturdida = 1.6,
	RadioCorrea = 75, -- no se aleja más de su hormiguero
	Escolta = 2, -- hormigas soldado que siempre la acompañan
	EscoltaMax = 5,
	Charco = 6, -- segundos que dura el ácido
	RadioCharco = 7,
	Reaparece = 240,
	PremioBotones = 25,
}

-- Jefe errante: Saltamontes Tronador (aparece con el tiempo, entra por la ventana)
Config.Saltamontes = {
	VidaBase = 1800,
	VidaPorJugadorExtra = 600,
	DanoAplastar = 45, -- si te cae encima
	DanoOnda = 28, -- onda de choque por el suelo (sáltala)
	DanoChirrido = 26,
	DanoPatada = 32,
	RadioAplastar = 9,
	RadioOnda = 26,
	AlcanceChirrido = 42,
	Velocidad = 10,
	AireSalto = 1.4, -- segundos en el aire (su sombra marca dónde cae)
	AlturaSalto = 55,
	DistanciaSalto = 70,
	SaltosAntesDeCansarse = 3,
	Cansado = 4,
	MultiplicadorNormal = 0.5,
	MultiplicadorCansado = 1.5,
	Furioso = 0.4, -- con menos de esta fracción de vida salta dos veces seguidas
	RadioPelea = 160, -- sólo ataca a jugadores a esta distancia
	Duracion = 6 * 60, -- si nadie lo vence, se va
	PrimeraVez = 8 * 60,
	PrimeraVezEnStudio = 90,
	IntervaloMin = 12 * 60,
	IntervaloMax = 18 * 60,
	Aviso = 60, -- segundos de aviso antes de llegar
	PremioBotones = 60,
}

Config.Acaro = {
	Agacharse = 0.6, -- aviso antes de saltar
	DuracionSalto = 0.7,
	AlturaSalto = 10,
	DistanciaSalto = 30,
	RadioImpacto = 5,
}

Config.Pececillo = {
	TiempoHuida = 7, -- si no lo alcanzas en este tiempo, se escapa con tu material
	VelocidadHuida = 21,
}

Config.Rey = {
	VidaBase = 600,
	VidaPorJugadorExtra = 300, -- con más gente peleando tiene más vida
	DanoBola = 22,
	DanoContacto = 10,
	VelocidadCaminar = 8,
	VelocidadBola = 46,
	VelocidadBolaFurioso = 60, -- con menos de la mitad de vida
	PreparaBola = 1.0, -- aviso (❗) antes de rodar
	Mareado = 3.5, -- segundos vulnerable tras chocar contra el muro
	MareadoFurioso = 2.6,
	MultiplicadorMareado = 1.5, -- daño que recibe mareado
	MultiplicadorNormal = 0.35, -- daño que recibe de pie (la bola rebota: 0)
	Polvo = 7, -- segundos que dura la nube de polvo
	RadioPolvo = 38,
	EsbirrosMax = 5,
	Reaparece = 60,
	PremioBotones = 30,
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
	{ id = "estanteria", texto = "Sube a lo alto de la estantería y mira la Lente", objetivo = "CimaEstanteria" },
	{ id = "nivel3", texto = "Llega a nivel 3 y fabrica el martillo de botón" },
	{ id = "rey", texto = "Vence al Rey Ácaro: esquiva su bola y pégale cuando quede mareado", objetivo = "CastilloRey" },
	{ id = "fin", texto = "¡Tienes la Lente! 🔍 Pieza 1 de 8 del rayo. El Baño llega pronto…" },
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
