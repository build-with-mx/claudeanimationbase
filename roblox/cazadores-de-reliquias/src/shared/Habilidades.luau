--!strict
-- Todas las armas y poderes. La habilidad 1 es el golpe básico (tocar la pantalla, clic o R2); 2, 3 y 4 son especiales.
-- Un poder forma su propia arma en la mano (`conjuro`). Su golpe básico pega con ella si hay un rival al alcance (`cerca`);
-- si no, lanza el poder (la habilidad 1). Los golpes básicos no gastan energía.
-- forma:
--   cono       golpe enfrente           circulo    alrededor de ti
--   embestida  avanzas y golpeas        linea      todo lo que esté en una línea
--   proyectil  sale volando             area       en el punto al que apuntas
local Config = require(script.Parent:WaitForChild("Config"))

export type Forma = "cono" | "circulo" | "embestida" | "linea" | "proyectil" | "area"
export type Efecto = "quemar" | "lento" | "congelar" | "aturdir" | "elevar" | "empujar" | "atraer"

export type Habilidad = {
	nombre: string, icono: string, forma: Forma, dano: number, energia: number, espera: number,
	alcance: number, radio: number, pose: string, texto: string,
	retraso: number?, golpes: number?, intervalo: number?, velocidad: number?,
	efecto: Efecto?, duracion: number?, roba: number?,
	trae: boolean?, -- con "atraer": no lo jala un poco, se lo trae hasta quien ataca
}
export type Familia = {
	nombre: string, corto: string, icono: string, tipo: "arma" | "poder", color: Color3, color2: Color3,
	despierta: { nombre: string, color: Color3, color2: Color3 }, -- cómo se vuelve con el Rework II (ver Habilidades.colores)
	fuerteContra: string?, debilContra: string?, -- sin ninguno = equilibrada
	origen: ("jefe" | "escondida" | "pase" | "infernal")?, -- nil = sale en cofres y jefes; "infernal" = sólo en esos cofres
	tope: number, forma: string, -- su tipo: hasta qué categoría llega (4 a 8, ver Botin) y cómo se llama su forma final
	habilidades: { Habilidad },
	conjuro: string?, cerca: Habilidad?, -- sólo los poderes: su arma y el golpe que da con ella
	presume: string?, -- sólo las exclusivas: lo que se lee de ella en la tienda
}

-- Lo que una reliquia gana por ser de su tipo (los números están en Botin.Dones). Todo es una parte: 0.15 = 15%.
export type Don = {
	recarga: number, -- todo vuelve antes…
	especial: number, -- …y sus habilidades, todavía más
	energia: number, area: number, alcance: number,
	efecto: number, -- lo que duran sus efectos (frenar, congelar, aturdir…)
	jefes: number, -- daño de más a quien no se deja detener
	cura: number, -- parte del daño que te vuelve como vida
	quema: number, -- parte del daño que sigue ardiendo después
}

local Habilidades = {}

Habilidades.Familias = {
	-- ===== ARMAS: Espada > Lanza > Dagas > Martillo > Cadenas > Espada =====
	Espada = {
		nombre = "Espada del Guardián", corto = "Espada", icono = "🗡️", tipo = "arma",
		color = Color3.fromRGB(255, 214, 130), color2 = Color3.fromRGB(255, 110, 30),
		despierta = { nombre = "Zafiro", color = Color3.fromRGB(120, 196, 255), color2 = Color3.fromRGB(36, 104, 255) },
		tope = 4, forma = "Filo del Primer Rey",
		fuerteContra = "Lanza", debilContra = "Cadenas",
		habilidades = {
			{ nombre = "Tajo", icono = "🗡️", forma = "cono", dano = 10, energia = 0, espera = 0.42, alcance = 10, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Combo rápido" },
			{ nombre = "Corte giratorio", icono = "🌀", forma = "circulo", dano = 13, energia = 20, espera = 6, alcance = 0, radio = 13, pose = "Giro", retraso = 0.12, golpes = 2, intervalo = 0.22, efecto = "empujar", texto = "Giras golpeando dos veces a tu alrededor" },
			{ nombre = "Estocada veloz", icono = "💨", forma = "embestida", dano = 24, energia = 20, espera = 7, alcance = 34, radio = 6, pose = "Estocada", texto = "Te vuelves luz: los cortes llegan después" },
			{ nombre = "Luna cortante", icono = "🌙", forma = "proyectil", dano = 34, energia = 32, espera = 11, alcance = 90, radio = 6, pose = "TajoFuerte", retraso = 0.25, velocidad = 85, efecto = "lento", duracion = 1.5, texto = "Una luna de luz que rompe el piso y frena" },
		},
	},
	Lanza = {
		nombre = "Lanza del Cazador", corto = "Lanza", icono = "🔱", tipo = "arma",
		color = Color3.fromRGB(255, 226, 160), color2 = Color3.fromRGB(125, 90, 235),
		despierta = { nombre = "Rubí", color = Color3.fromRGB(255, 112, 126), color2 = Color3.fromRGB(255, 206, 96) },
		tope = 4, forma = "Colmillo del Gran Cazador",
		fuerteContra = "Dagas", debilContra = "Espada",
		habilidades = {
			{ nombre = "Punzada", icono = "🔱", forma = "linea", dano = 12, energia = 0, espera = 0.52, alcance = 15, radio = 3, pose = "Punzada", retraso = 0.12, texto = "Golpe de largo alcance" },
			{ nombre = "Barrido", icono = "🌪️", forma = "circulo", dano = 24, energia = 20, espera = 7, alcance = 0, radio = 17, pose = "Giro", retraso = 0.18, efecto = "empujar", texto = "Aleja a todos los que te rodean" },
			{ nombre = "Salto del cazador", icono = "🦅", forma = "embestida", dano = 28, energia = 24, espera = 9, alcance = 42, radio = 7, pose = "Salto", efecto = "elevar", duracion = 0.6, texto = "Caes con una corona de lanzas y los levantas" },
			{ nombre = "Lluvia de lanzas", icono = "☄️", forma = "area", dano = 10, energia = 35, espera = 13, alcance = 55, radio = 14, pose = "Alzar", retraso = 0.5, golpes = 5, intervalo = 0.25, efecto = "lento", duracion = 0.8, texto = "Caen lanzas donde apuntas; la última, gigante" },
		},
	},
	Martillo = {
		nombre = "Martillo del Titán", corto = "Martillo", icono = "🔨", tipo = "arma",
		color = Color3.fromRGB(255, 180, 80), color2 = Color3.fromRGB(235, 90, 20),
		despierta = { nombre = "Amatista", color = Color3.fromRGB(192, 124, 255), color2 = Color3.fromRGB(118, 48, 236) },
		tope = 5, forma = "Puño del Titán",
		fuerteContra = "Cadenas", debilContra = "Dagas",
		habilidades = {
			{ nombre = "Mazazo", icono = "🔨", forma = "cono", dano = 20, energia = 0, espera = 0.85, alcance = 11, radio = 0, pose = "Mazazo", retraso = 0.22, efecto = "empujar", texto = "Lento pero muy fuerte" },
			{ nombre = "Terremoto", icono = "💥", forma = "circulo", dano = 26, energia = 28, espera = 10, alcance = 0, radio = 16, pose = "GolpeSuelo", retraso = 0.35, efecto = "aturdir", duracion = 1.1, texto = "Brota una flor de roca que aturde a todos" },
			{ nombre = "Golpe ascendente", icono = "⬆️", forma = "cono", dano = 30, energia = 22, espera = 8, alcance = 13, radio = 0, pose = "Ascendente", retraso = 0.15, efecto = "elevar", duracion = 0.8, texto = "Columnas de roca los lanzan por los aires" },
			{ nombre = "Juicio del Titán", icono = "🗿", forma = "area", dano = 48, energia = 40, espera = 15, alcance = 45, radio = 15, pose = "Alzar", retraso = 0.9, efecto = "empujar", texto = "Cae un martillo gigante y revienta el piso" },
		},
	},
	Dagas = {
		nombre = "Dagas del Escarabajo", corto = "Dagas", icono = "🐞", tipo = "arma",
		color = Color3.fromRGB(46, 226, 205), color2 = Color3.fromRGB(255, 206, 84),
		despierta = { nombre = "Tornasol", color = Color3.fromRGB(168, 96, 255), color2 = Color3.fromRGB(96, 255, 226) },
		tope = 7, forma = "Enjambre Eterno",
		fuerteContra = "Martillo", debilContra = "Lanza",
		habilidades = {
			{ nombre = "Doble tajo", icono = "🐞", forma = "cono", dano = 7.3, energia = 0, espera = 0.31, alcance = 8.5, radio = 0, pose = "Daga", retraso = 0.08, texto = "Una daga en cada mano: el combo más veloz" },
			{ nombre = "Danza de filos", icono = "🌀", forma = "circulo", dano = 6.5, energia = 20, espera = 7, alcance = 0, radio = 12, pose = "Danza", retraso = 0.1, golpes = 4, intervalo = 0.12, texto = "Giras como trompo y cortas cuatro veces" },
			{ nombre = "Vuelo del escarabajo", icono = "💨", forma = "embestida", dano = 22, energia = 18, espera = 5.5, alcance = 40, radio = 6, pose = "Vuelo", texto = "Abres las alas y cruzas cortando a los lados" },
			{ nombre = "Mil escarabajos", icono = "👑", forma = "area", dano = 7, energia = 40, espera = 15, alcance = 45, radio = 13, pose = "Alzar", retraso = 0.55, golpes = 7, intervalo = 0.13, efecto = "lento", duracion = 0.6, texto = "La reina suelta su enjambre y ella da el último corte" },
		},
	},
	Cadenas = {
		nombre = "Cadenas del Carcelero", corto = "Cadenas", icono = "⛓️", tipo = "arma",
		color = Color3.fromRGB(255, 78, 104), color2 = Color3.fromRGB(214, 220, 238),
		despierta = { nombre = "Oro macizo", color = Color3.fromRGB(255, 208, 70), color2 = Color3.fromRGB(255, 246, 220) },
		tope = 8, forma = "Cadena Perpetua",
		fuerteContra = "Espada", debilContra = "Martillo",
		habilidades = {
			{ nombre = "Latigazo", icono = "⛓️", forma = "cono", dano = 11.5, energia = 0, espera = 0.52, alcance = 16, radio = 0, pose = "Latigo", retraso = 0.13, texto = "La cadena se estira y pega más lejos que una lanza" },
			{ nombre = "Ven para acá", icono = "🧲", forma = "linea", dano = 24, energia = 22, espera = 8, alcance = 40, radio = 4, pose = "Gancho", retraso = 0.22, efecto = "atraer", trae = true, texto = "El candado los engancha y te los trae" },
			{ nombre = "Torbellino de hierro", icono = "🌀", forma = "circulo", dano = 9, energia = 22, espera = 8, alcance = 0, radio = 15, pose = "Boleo", retraso = 0.15, golpes = 3, intervalo = 0.2, efecto = "lento", duracion = 0.9, texto = "La cadena gira a tu alrededor y los deja pesados" },
			{ nombre = "Bajo llave", icono = "🔐", forma = "area", dano = 48, energia = 42, espera = 16, alcance = 45, radio = 14, pose = "Encierra", retraso = 0.95, efecto = "aturdir", duracion = 0.8, texto = "El carcelero les deja caer una celda y le echa llave" },
		},
	},
	-- ===== ARMAS ESCONDIDAS: Alba > Guadaña > Tridente > Puños > Arco > Alba =====
	Alba = {
		nombre = "Hoja del Alba", corto = "Alba", icono = "🌅", tipo = "arma", origen = "escondida",
		color = Color3.fromRGB(255, 234, 165), color2 = Color3.fromRGB(255, 180, 50),
		despierta = { nombre = "Cielo abierto", color = Color3.fromRGB(176, 220, 255), color2 = Color3.fromRGB(255, 206, 96) },
		tope = 7, forma = "Amanecer Eterno",
		fuerteContra = "Guadana", debilContra = "Arco",
		habilidades = {
			{ nombre = "Filo del alba", icono = "🌅", forma = "cono", dano = 10, energia = 0, espera = 0.42, alcance = 11, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Combo de luz" },
			{ nombre = "Paso de luz", icono = "🕊️", forma = "embestida", dano = 23, energia = 20, espera = 7, alcance = 38, radio = 6, pose = "Estocada", texto = "Cruzas el campo dejando plumas de luz" },
			{ nombre = "Corona solar", icono = "☀️", forma = "circulo", dano = 24, energia = 22, espera = 8, alcance = 0, radio = 15, pose = "Ascendente", retraso = 0.3, efecto = "elevar", duracion = 0.7, texto = "El sol sale bajo tus pies y levanta a todos" },
			{ nombre = "Juicio del amanecer", icono = "🌄", forma = "linea", dano = 42, energia = 38, espera = 14, alcance = 75, radio = 8, pose = "Cargar", retraso = 0.95, efecto = "aturdir", duracion = 0.7, texto = "Un rayo de sol que llega al horizonte" },
		},
	},
	Arco = {
		nombre = "Arco de Ra", corto = "Arco", icono = "🏹", tipo = "arma", origen = "escondida",
		color = Color3.fromRGB(255, 205, 80), color2 = Color3.fromRGB(60, 200, 215),
		despierta = { nombre = "Luna llena", color = Color3.fromRGB(206, 220, 255), color2 = Color3.fromRGB(158, 98, 255) },
		tope = 7, forma = "Ojo de Ra",
		fuerteContra = "Alba", debilContra = "Punos",
		habilidades = {
			{ nombre = "Flecha de luz", icono = "🏹", forma = "proyectil", dano = 11, energia = 0, espera = 0.56, alcance = 85, radio = 2.5, pose = "Disparar", retraso = 0.16, velocidad = 180, texto = "La única arma que pega de lejos" },
			{ nombre = "Flecha perforante", icono = "🎯", forma = "linea", dano = 25, energia = 22, espera = 8, alcance = 80, radio = 3.5, pose = "Perforar", retraso = 0.32, efecto = "lento", duracion = 1.2, texto = "Atraviesa a todos los que estén en fila" },
			{ nombre = "Vuelo del halcón", icono = "🦅", forma = "embestida", dano = 20, energia = 18, espera = 7, alcance = 34, radio = 7, pose = "Salto", efecto = "empujar", texto = "Saltas con alas de oro y apartas a los rivales" },
			{ nombre = "Lluvia de Ra", icono = "☀️", forma = "area", dano = 8, energia = 38, espera = 14, alcance = 75, radio = 15, pose = "Alzar", retraso = 0.6, golpes = 6, intervalo = 0.22, efecto = "quemar", duracion = 2, texto = "El sol dispara sus flechas donde apuntas" },
		},
	},
	Guadana = {
		nombre = "Guadaña del Olvido", corto = "Guadaña", icono = "🌘", tipo = "arma", origen = "escondida",
		color = Color3.fromRGB(190, 90, 255), color2 = Color3.fromRGB(255, 70, 150),
		despierta = { nombre = "Fuego de almas", color = Color3.fromRGB(64, 206, 244), color2 = Color3.fromRGB(130, 250, 240) },
		tope = 8, forma = "Última Cosecha",
		fuerteContra = "Tridente", debilContra = "Alba",
		habilidades = {
			{ nombre = "Siega", icono = "🌘", forma = "cono", dano = 12.5, energia = 0, espera = 0.55, alcance = 13, radio = 0, pose = "Tajo", retraso = 0.12, texto = "Cortes muy anchos" },
			{ nombre = "Cosecha", icono = "🌀", forma = "circulo", dano = 22, energia = 22, espera = 8, alcance = 0, radio = 16, pose = "Giro", retraso = 0.18, roba = 0.25, texto = "Giras y te curas parte del daño" },
			{ nombre = "Media luna errante", icono = "🌙", forma = "proyectil", dano = 23, energia = 22, espera = 8, alcance = 65, radio = 8, pose = "TajoFuerte", retraso = 0.28, velocidad = 75, efecto = "atraer", texto = "La hoja sale volando y arrastra a los rivales" },
			{ nombre = "Luna negra", icono = "🌒", forma = "area", dano = 42, energia = 40, espera = 15, alcance = 50, radio = 15, pose = "Alzar", retraso = 0.95, efecto = "lento", duracion = 2, texto = "Una guadaña gigante baja de la luna" },
		},
	},
	Punos = {
		nombre = "Puños del Coloso", corto = "Puños", icono = "🥊", tipo = "arma", origen = "escondida",
		color = Color3.fromRGB(128, 176, 255), color2 = Color3.fromRGB(255, 194, 74),
		despierta = { nombre = "Corazón encendido", color = Color3.fromRGB(255, 172, 52), color2 = Color3.fromRGB(150, 206, 255) },
		tope = 8, forma = "Corazón de la Montaña",
		fuerteContra = "Arco", debilContra = "Tridente",
		habilidades = {
			{ nombre = "Uno, dos", icono = "🥊", forma = "cono", dano = 12, energia = 0, espera = 0.48, alcance = 8.5, radio = 0, pose = "Boxeo", retraso = 0.11, texto = "Derecha, izquierda, gancho y los dos juntos" },
			{ nombre = "Ráfaga de montaña", icono = "💥", forma = "linea", dano = 4.7, energia = 22, espera = 8, alcance = 26, radio = 6, pose = "Rafaga", retraso = 0.12, golpes = 6, intervalo = 0.1, efecto = "lento", duracion = 0.6, texto = "Seis puños de piedra salen volando de los tuyos" },
			{ nombre = "Avalancha", icono = "🏔️", forma = "embestida", dano = 24, energia = 22, espera = 8.5, alcance = 36, radio = 8, pose = "Salto", efecto = "elevar", duracion = 0.6, texto = "Saltas y caes con la nieve de toda la montaña" },
			{ nombre = "Furia del gigante", icono = "🗿", forma = "area", dano = 46, energia = 42, espera = 16, alcance = 45, radio = 15, pose = "Furia", retraso = 0.9, efecto = "aturdir", duracion = 0.7, texto = "El coloso del valle despierta y golpea contigo" },
		},
	},
	Tridente = {
		nombre = "Tridente del Abismo", corto = "Tridente", icono = "🪸", tipo = "arma", origen = "escondida",
		color = Color3.fromRGB(222, 238, 255), color2 = Color3.fromRGB(255, 120, 104),
		despierta = { nombre = "Arrecife vivo", color = Color3.fromRGB(255, 132, 112), color2 = Color3.fromRGB(120, 240, 255) },
		tope = 7, forma = "Siete Mares",
		fuerteContra = "Punos", debilContra = "Guadana",
		habilidades = {
			{ nombre = "Tres puntas", icono = "🪸", forma = "cono", dano = 12, energia = 0, espera = 0.5, alcance = 12.5, radio = 0, pose = "Arpon", retraso = 0.13, texto = "Cada piquete son tres, y el agua sigue de largo" },
			{ nombre = "Ida y vuelta", icono = "🪃", forma = "linea", dano = 13, energia = 22, espera = 7.5, alcance = 44, radio = 5, pose = "Aventar", retraso = 0.22, golpes = 2, intervalo = 0.42, efecto = "lento", duracion = 1, texto = "Lo avientas, y regresa a tu mano con el mar atrás" },
			{ nombre = "Remolque", icono = "🐬", forma = "embestida", dano = 23, energia = 22, espera = 8, alcance = 40, radio = 7, pose = "Remolque", efecto = "empujar", texto = "Lo avientas sin soltarlo: te lleva de las manos" },
			{ nombre = "Estampida del mar", icono = "🐎", forma = "area", dano = 46, energia = 42, espera = 16, alcance = 45, radio = 15, pose = "Estampida", retraso = 0.95, efecto = "elevar", duracion = 0.8, texto = "Tres caballos de espuma les pasan encima" },
		},
	},
	-- ===== EXCLUSIVA CON PASE (equilibrada: sin ventajas ni debilidades) =====
	Dragon = {
		nombre = "Katana del Dragón", corto = "Dragón", icono = "🐉", tipo = "arma", origen = "pase",
		color = Color3.fromRGB(35, 225, 170), color2 = Color3.fromRGB(40, 130, 255),
		despierta = { nombre = "Dragón de oro", color = Color3.fromRGB(255, 186, 56), color2 = Color3.fromRGB(240, 76, 30) },
		tope = 6, forma = "Garra del Dragón Celeste",
		presume = "Sus tajos dejan una estela de jade. En el último ataque, un dragón entero sale de la espada.",
		habilidades = {
			{ nombre = "Garra de dragón", icono = "🐉", forma = "cono", dano = 9, energia = 0, espera = 0.42, alcance = 10, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Combo de tajos con estela de jade" },
			{ nombre = "Colmillo", icono = "🦷", forma = "embestida", dano = 26, energia = 20, espera = 7, alcance = 36, radio = 6, pose = "Estocada", texto = "Las fauces del dragón se cierran al final" },
			{ nombre = "Espiral ascendente", icono = "🌪️", forma = "circulo", dano = 13, energia = 22, espera = 8, alcance = 0, radio = 14, pose = "Giro", retraso = 0.15, golpes = 2, intervalo = 0.25, efecto = "elevar", duracion = 0.5, texto = "El dragón sube enroscado a tu alrededor" },
			{ nombre = "Dragón celeste", icono = "🐲", forma = "proyectil", dano = 40, energia = 36, espera = 13, alcance = 90, radio = 9, pose = "TajoFuerte", retraso = 0.3, velocidad = 65, texto = "Un dragón entero sale de tu espada" },
		},
	},
	-- ===== PODERES: Fuego > Hielo > Jungla (Selva) > Runas > Rayo > Maldicion > Sombra (Eclipse) > Tiempo > Marea > Fuego =====
	Fuego = {
		nombre = "Reliquia de Fuego", corto = "Fuego", icono = "🔥", tipo = "poder",
		color = Color3.fromRGB(255, 130, 30), color2 = Color3.fromRGB(255, 220, 80),
		despierta = { nombre = "Fuego azul", color = Color3.fromRGB(60, 150, 255), color2 = Color3.fromRGB(160, 236, 255) },
		tope = 8, forma = "Sol Enterrado",
		fuerteContra = "Hielo", debilContra = "Marea",
		habilidades = {
			{ nombre = "Brasa", icono = "🔥", forma = "proyectil", dano = 8, energia = 0, espera = 0.5, alcance = 70, radio = 2.5, pose = "Soltar", retraso = 0.08, velocidad = 95, texto = "Bola de fuego pequeña" },
			{ nombre = "Bola ígnea", icono = "☄️", forma = "proyectil", dano = 28, energia = 24, espera = 6, alcance = 90, radio = 7, pose = "Soltar", retraso = 0.2, velocidad = 75, efecto = "quemar", duracion = 3, texto = "Explota y deja ardiendo" },
			{ nombre = "Anillo de llamas", icono = "⭕", forma = "circulo", dano = 20, energia = 26, espera = 9, alcance = 0, radio = 17, pose = "Explosion", retraso = 0.2, efecto = "quemar", duracion = 3, texto = "Una ola de fuego te rodea" },
			{ nombre = "Meteoro", icono = "🌋", forma = "area", dano = 46, energia = 42, espera = 15, alcance = 65, radio = 16, pose = "Alzar", retraso = 0.95, efecto = "quemar", duracion = 3, texto = "Cae un meteoro donde apuntas" },
		},
		conjuro = "Espada de brasas",
		cerca = { nombre = "Corte de brasas", icono = "🔥", forma = "cono", dano = 11, energia = 0, espera = 0.5, alcance = 11, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Tajos de fuego" },
	},
	Hielo = {
		nombre = "Reliquia de Hielo", corto = "Hielo", icono = "❄️", tipo = "poder",
		color = Color3.fromRGB(140, 225, 255), color2 = Color3.fromRGB(240, 252, 255),
		despierta = { nombre = "Aurora", color = Color3.fromRGB(240, 146, 248), color2 = Color3.fromRGB(206, 250, 255) },
		tope = 5, forma = "Invierno sin Fin",
		fuerteContra = "Jungla", debilContra = "Fuego",
		habilidades = {
			{ nombre = "Esquirla", icono = "❄️", forma = "proyectil", dano = 7, energia = 0, espera = 0.45, alcance = 70, radio = 2.5, pose = "Soltar", retraso = 0.08, velocidad = 110, texto = "Esquirla veloz" },
			{ nombre = "Picos de hielo", icono = "🧊", forma = "linea", dano = 24, energia = 24, espera = 8, alcance = 42, radio = 5, pose = "GolpeSuelo", retraso = 0.25, efecto = "congelar", duracion = 1.2, texto = "Cristales cada vez más altos que congelan" },
			{ nombre = "Paso helado", icono = "⛸️", forma = "embestida", dano = 16, energia = 18, espera = 7, alcance = 38, radio = 7, pose = "Deslizar", efecto = "lento", duracion = 2, texto = "Te deslizas y frenas a los rivales" },
			{ nombre = "Ventisca", icono = "🌨️", forma = "area", dano = 8, energia = 40, espera = 15, alcance = 55, radio = 18, pose = "Alzar", retraso = 0.4, golpes = 6, intervalo = 0.4, efecto = "lento", duracion = 1, texto = "Nevada que frena y acaba en flor de cristal" },
		},
		conjuro = "Lanza de escarcha",
		cerca = { nombre = "Punzada helada", icono = "❄️", forma = "linea", dano = 10, energia = 0, espera = 0.45, alcance = 14, radio = 3, pose = "Punzada", retraso = 0.12, texto = "Punzadas de cristal" },
	},
	Jungla = {
		nombre = "Reliquia de la Selva", corto = "Selva", icono = "🌺", tipo = "poder",
		color = Color3.fromRGB(96, 214, 84), color2 = Color3.fromRGB(255, 92, 170),
		despierta = { nombre = "Primavera", color = Color3.fromRGB(255, 140, 200), color2 = Color3.fromRGB(255, 226, 140) },
		tope = 5, forma = "Primavera Eterna",
		fuerteContra = "Runas", debilContra = "Hielo",
		habilidades = {
			{ nombre = "Espina viva", icono = "🌺", forma = "proyectil", dano = 8, energia = 0, espera = 0.5, alcance = 70, radio = 2.5, pose = "Soltar", retraso = 0.08, velocidad = 105, texto = "Una espina que vuela derecho" },
			{ nombre = "Raíces hambrientas", icono = "🌿", forma = "area", dano = 24, energia = 24, espera = 8, alcance = 55, radio = 10, pose = "Invocar", retraso = 0.4, efecto = "aturdir", duracion = 1, texto = "Brotan del piso y no los dejan moverse" },
			{ nombre = "Flor de vida", icono = "🌸", forma = "circulo", dano = 18, energia = 22, espera = 9, alcance = 0, radio = 15, pose = "Florecer", retraso = 0.25, roba = 0.5, texto = "Florece todo a tu alrededor y te cura" },
			{ nombre = "Flor devoradora", icono = "🌷", forma = "area", dano = 46, energia = 42, espera = 16, alcance = 55, radio = 14, pose = "Alzar", retraso = 0.95, efecto = "lento", duracion = 2, texto = "Una flor gigante se abre bajo ellos y se cierra de un mordisco" },
		},
		conjuro = "Hoja de la selva",
		cerca = { nombre = "Tajo de hoja", icono = "🌺", forma = "cono", dano = 10.5, energia = 0, espera = 0.5, alcance = 12, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Tajos con una hoja gigante" },
	},
	Marea = {
		nombre = "Reliquia de la Marea", corto = "Marea", icono = "🐚", tipo = "poder",
		color = Color3.fromRGB(34, 150, 232), color2 = Color3.fromRGB(150, 240, 255),
		despierta = { nombre = "Abismo", color = Color3.fromRGB(64, 246, 184), color2 = Color3.fromRGB(146, 108, 255) },
		tope = 6, forma = "Mar sin Orillas",
		fuerteContra = "Fuego", debilContra = "Tiempo",
		habilidades = {
			{ nombre = "Gota viva", icono = "🐚", forma = "proyectil", dano = 8, energia = 0, espera = 0.5, alcance = 70, radio = 2.5, pose = "Soltar", retraso = 0.08, velocidad = 100, texto = "Una bola de agua que salpica al reventar" },
			{ nombre = "Remolino", icono = "🌀", forma = "area", dano = 7, energia = 24, espera = 8, alcance = 55, radio = 11, pose = "Invocar", retraso = 0.35, golpes = 4, intervalo = 0.28, efecto = "atraer", texto = "El agua gira y los jala hasta el centro" },
			{ nombre = "Cabalgar la ola", icono = "🏄", forma = "embestida", dano = 19, energia = 20, espera = 7, alcance = 42, radio = 7, pose = "Deslizar", efecto = "empujar", texto = "Una ola te levanta y barre a quien encuentre" },
			{ nombre = "Maremoto", icono = "🐋", forma = "linea", dano = 42, energia = 42, espera = 16, alcance = 62, radio = 12, pose = "Alzar", retraso = 0.85, efecto = "empujar", texto = "Una ballena de agua salta de la ola y les cae encima" },
		},
		conjuro = "Filo de marea",
		cerca = { nombre = "Corte de ola", icono = "🐚", forma = "cono", dano = 10.5, energia = 0, espera = 0.5, alcance = 12, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Tajos de agua viva" },
	},
	Tiempo = {
		nombre = "Reliquia del Tiempo", corto = "Tiempo", icono = "🕰️", tipo = "poder", origen = "infernal",
		color = Color3.fromRGB(255, 176, 140), color2 = Color3.fromRGB(142, 138, 255),
		despierta = { nombre = "Medianoche", color = Color3.fromRGB(122, 118, 255), color2 = Color3.fromRGB(255, 226, 160) },
		tope = 7, forma = "Instante Eterno",
		fuerteContra = "Marea", debilContra = "Sombra",
		habilidades = {
			{ nombre = "Segundero", icono = "🕰️", forma = "proyectil", dano = 8, energia = 0, espera = 0.5, alcance = 70, radio = 2.5, pose = "Soltar", retraso = 0.08, velocidad = 105, texto = "Una aguja de reloj que vuela derecho" },
			{ nombre = "Arenas lentas", icono = "⌛", forma = "circulo", dano = 8, energia = 24, espera = 7.8, alcance = 0, radio = 17, pose = "Relojero", retraso = 0.3, golpes = 3, intervalo = 0.4, efecto = "lento", duracion = 1.6, texto = "Volteas el reloj de arena y todos a tu alrededor van despacio" },
			{ nombre = "Segundo robado", icono = "⏱️", forma = "embestida", dano = 21, energia = 20, espera = 7.2, alcance = 40, radio = 6, pose = "Deslizar", efecto = "congelar", duracion = 0.6, texto = "Cruzas entre un segundo y otro: ellos se quedan quietos" },
			{ nombre = "Hora detenida", icono = "🐢", forma = "area", dano = 46, energia = 42, espera = 15.5, alcance = 55, radio = 15, pose = "Alzar", retraso = 0.95, efecto = "congelar", duracion = 1, texto = "La tortuga del tiempo para su reloj y deja caer las patas" },
		},
		conjuro = "Minutero gigante",
		cerca = { nombre = "Corte de minutero", icono = "🕰️", forma = "cono", dano = 10.5, energia = 0, espera = 0.5, alcance = 12, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Tajos con la manecilla de un reloj gigante" },
	},
	Rayo = {
		nombre = "Reliquia de Rayo", corto = "Rayo", icono = "⚡", tipo = "poder", origen = "jefe",
		color = Color3.fromRGB(125, 125, 255), color2 = Color3.fromRGB(255, 215, 120),
		despierta = { nombre = "Rayo rojo", color = Color3.fromRGB(255, 84, 98), color2 = Color3.fromRGB(255, 214, 196) },
		tope = 7, forma = "Juicio del Cielo",
		fuerteContra = "Maldicion", debilContra = "Runas",
		habilidades = {
			{ nombre = "Chispa", icono = "⚡", forma = "proyectil", dano = 6, energia = 0, espera = 0.36, alcance = 60, radio = 2.5, pose = "Soltar", retraso = 0.05, velocidad = 150, texto = "Muy rápida" },
			{ nombre = "Relámpago", icono = "🌩️", forma = "area", dano = 27, energia = 24, espera = 7, alcance = 60, radio = 8, pose = "Alzar", retraso = 0.35, efecto = "aturdir", duracion = 0.6, texto = "Un rayo cae del cielo" },
			{ nombre = "Parpadeo", icono = "✨", forma = "embestida", dano = 18, energia = 20, espera = 6, alcance = 45, radio = 5, pose = "Estocada", texto = "Cruzas el campo hecho un rayo" },
			{ nombre = "Tormenta", icono = "⛈️", forma = "circulo", dano = 10, energia = 42, espera = 16, alcance = 0, radio = 22, pose = "Explosion", retraso = 0.4, golpes = 5, intervalo = 0.35, efecto = "lento", duracion = 0.5, texto = "Caen rayos a tu alrededor" },
		},
		conjuro = "Jabalina del trueno",
		cerca = { nombre = "Descarga", icono = "⚡", forma = "linea", dano = 8, energia = 0, espera = 0.36, alcance = 13, radio = 3, pose = "Punzada", retraso = 0.08, texto = "Golpes rapidísimos" },
	},
	Runas = {
		nombre = "Reliquia del Guardián", corto = "Runas", icono = "🔶", tipo = "poder", origen = "jefe",
		color = Color3.fromRGB(255, 190, 70), color2 = Color3.fromRGB(255, 120, 30),
		despierta = { nombre = "Turquesa", color = Color3.fromRGB(64, 232, 212), color2 = Color3.fromRGB(20, 166, 172) },
		tope = 5, forma = "Corazón del Coloso",
		fuerteContra = "Rayo", debilContra = "Jungla",
		habilidades = {
			{ nombre = "Fragmento rúnico", icono = "🔶", forma = "proyectil", dano = 9, energia = 0, espera = 0.55, alcance = 65, radio = 3, pose = "Soltar", retraso = 0.08, velocidad = 85, texto = "Lanza una piedra con runas" },
			{ nombre = "Círculo rúnico", icono = "🔆", forma = "area", dano = 26, energia = 24, espera = 8, alcance = 55, radio = 10, pose = "Alzar", retraso = 0.5, efecto = "elevar", duracion = 0.7, texto = "Un sello de luz levanta a los rivales" },
			{ nombre = "Salto del coloso", icono = "🪨", forma = "embestida", dano = 24, energia = 22, espera = 9, alcance = 36, radio = 8, pose = "Salto", efecto = "aturdir", duracion = 0.6, texto = "Caes como una roca y aturdes" },
			{ nombre = "Despertar del coloso", icono = "🗿", forma = "circulo", dano = 15, energia = 42, espera = 16, alcance = 0, radio = 21, pose = "GolpeSuelo", retraso = 0.4, golpes = 3, intervalo = 0.4, efecto = "empujar", texto = "El coloso asoma del suelo en tres oleadas" },
		},
		conjuro = "Puño del Guardián",
		cerca = { nombre = "Puñetazo de roca", icono = "👊", forma = "cono", dano = 13, energia = 0, espera = 0.55, alcance = 10, radio = 0, pose = "Puno", retraso = 0.14, texto = "Puñetazos que parten piedra" },
	},
	Maldicion = {
		nombre = "Reliquia del Faraón", corto = "Maldición", icono = "💀", tipo = "poder", origen = "jefe",
		color = Color3.fromRGB(150, 235, 90), color2 = Color3.fromRGB(255, 210, 90),
		despierta = { nombre = "Llama púrpura", color = Color3.fromRGB(178, 92, 255), color2 = Color3.fromRGB(255, 210, 90) },
		tope = 6, forma = "Ira de las Arenas",
		fuerteContra = "Sombra", debilContra = "Rayo",
		habilidades = {
			{ nombre = "Calavera espectral", icono = "💀", forma = "proyectil", dano = 9, energia = 0, espera = 0.55, alcance = 75, radio = 3, pose = "Soltar", retraso = 0.08, velocidad = 80, texto = "Un cráneo en llamas verdes" },
			{ nombre = "Plaga de arena", icono = "🏜️", forma = "area", dano = 7, energia = 25, espera = 9, alcance = 55, radio = 13, pose = "Alzar", retraso = 0.3, golpes = 5, intervalo = 0.3, efecto = "lento", duracion = 0.8, texto = "Un tornado de arena y escarabajos que frena" },
			{ nombre = "Paso de la momia", icono = "🧟", forma = "embestida", dano = 20, energia = 20, espera = 8, alcance = 38, radio = 6, pose = "Deslizar", roba = 0.4, texto = "Te cura parte del daño" },
			{ nombre = "Juicio del faraón", icono = "⚱️", forma = "area", dano = 42, energia = 42, espera = 16, alcance = 55, radio = 15, pose = "Alzar", retraso = 0.9, efecto = "congelar", duracion = 1.1, texto = "La máscara del faraón los mira y los atrapa" },
		},
		conjuro = "Khopesh maldito",
		cerca = { nombre = "Tajo maldito", icono = "💀", forma = "cono", dano = 12, energia = 0, espera = 0.55, alcance = 11, radio = 0, pose = "Tajo", retraso = 0.11, texto = "Cortes con fuego verde" },
	},
	Sombra = {
		nombre = "Reliquia del Eclipse", corto = "Eclipse", icono = "🌑", tipo = "poder", origen = "jefe",
		color = Color3.fromRGB(150, 60, 255), color2 = Color3.fromRGB(40, 10, 70),
		despierta = { nombre = "Corona de sol", color = Color3.fromRGB(255, 156, 44), color2 = Color3.fromRGB(84, 26, 8) },
		tope = 8, forma = "Eclipse Total",
		fuerteContra = "Tiempo", debilContra = "Maldicion",
		habilidades = {
			{ nombre = "Esfera umbría", icono = "🌑", forma = "proyectil", dano = 7, energia = 0, espera = 0.45, alcance = 65, radio = 2.5, pose = "Soltar", retraso = 0.08, velocidad = 90, texto = "Una esfera de sombra" },
			{ nombre = "Orbe del vacío", icono = "🔮", forma = "proyectil", dano = 22, energia = 24, espera = 8, alcance = 75, radio = 9, pose = "Soltar", retraso = 0.2, velocidad = 55, efecto = "atraer", texto = "Los atrae y revienta en una flor de espinas" },
			{ nombre = "Paso sombrío", icono = "👤", forma = "embestida", dano = 18, energia = 20, espera = 7, alcance = 40, radio = 6, pose = "Deslizar", roba = 0.4, texto = "Te cura parte del daño" },
			{ nombre = "Eclipse", icono = "🌚", forma = "circulo", dano = 38, energia = 45, espera = 17, alcance = 0, radio = 22, pose = "Explosion", retraso = 0.8, efecto = "aturdir", duracion = 1, texto = "Un sol negro lo apaga todo, explota y aturde" },
		},
		conjuro = "Garras del vacío",
		cerca = { nombre = "Garra umbría", icono = "😈", forma = "cono", dano = 10, energia = 0, espera = 0.45, alcance = 12, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Zarpazos de sombra" },
	},
	-- ===== EXCLUSIVO CON PASE (equilibrado) =====
	Cosmos = {
		nombre = "Reliquia del Cosmos", corto = "Cosmos", icono = "🌌", tipo = "poder", origen = "pase",
		color = Color3.fromRGB(90, 220, 255), color2 = Color3.fromRGB(255, 90, 220),
		despierta = { nombre = "Supernova", color = Color3.fromRGB(255, 120, 92), color2 = Color3.fromRGB(255, 220, 120) },
		tope = 6, forma = "Corazón de Galaxia",
		presume = "Avientas estrellas y viajas como una de ellas. En el último ataque abres un agujero negro que se traga todo.",
		habilidades = {
			{ nombre = "Polvo estelar", icono = "✨", forma = "proyectil", dano = 8, energia = 0, espera = 0.5, alcance = 70, radio = 2.5, pose = "Soltar", retraso = 0.08, velocidad = 100, texto = "Una estrella pequeña" },
			{ nombre = "Anillos de Saturno", icono = "🪐", forma = "circulo", dano = 25, energia = 24, espera = 8, alcance = 0, radio = 16, pose = "Explosion", retraso = 0.25, efecto = "empujar", texto = "Anillos de colores que se abren de golpe" },
			{ nombre = "Salto estelar", icono = "🌠", forma = "embestida", dano = 19, energia = 20, espera = 6.5, alcance = 44, radio = 6, pose = "Deslizar", texto = "Viajas como una estrella fugaz" },
			{ nombre = "Agujero negro", icono = "🕳️", forma = "area", dano = 9, energia = 42, espera = 16, alcance = 60, radio = 17, pose = "Invocar", retraso = 0.75, golpes = 5, intervalo = 0.32, efecto = "atraer", texto = "Todo cae dentro… y luego explota en una estrella" },
		},
		conjuro = "Disco de Saturno",
		cerca = { nombre = "Corte orbital", icono = "🪐", forma = "cono", dano = 10.5, energia = 0, espera = 0.5, alcance = 11, radio = 0, pose = "Tajo", retraso = 0.1, texto = "El disco gira y corta" },
	},
	Serpiente = { -- la llevas viva en los hombros (ver Estola); al atacar, crece
		nombre = "Serpiente Emplumada", corto = "Serpiente", icono = "🐍", tipo = "poder", origen = "pase",
		color = Color3.fromRGB(46, 214, 220), color2 = Color3.fromRGB(255, 122, 104),
		despierta = { nombre = "Guacamaya", color = Color3.fromRGB(255, 96, 66), color2 = Color3.fromRGB(255, 214, 74) },
		tope = 7, forma = "Viento del Quinto Sol",
		presume = "Va viva en tus hombros. Al atacar crece: muerde de lejos, te lleva de pie en su cabeza y se levanta como cobra gigante.",
		habilidades = {
			{ nombre = "Pluma de viento", icono = "🪶", forma = "proyectil", dano = 8, energia = 0, espera = 0.5, alcance = 70, radio = 2.5, pose = "Soltar", retraso = 0.08, velocidad = 105, texto = "Una pluma que vuela girando" },
			{ nombre = "Mordida relámpago", icono = "🐍", forma = "linea", dano = 24, energia = 22, espera = 7.6, alcance = 46, radio = 6, pose = "Muerde", retraso = 0.3, efecto = "aturdir", duracion = 0.7, texto = "La serpiente crece, salta de tu hombro y los atonta de una mordida" },
			{ nombre = "Montar el viento", icono = "💨", forma = "embestida", dano = 20, energia = 20, espera = 7.2, alcance = 42, radio = 7, pose = "Monta", efecto = "empujar", texto = "Te lleva de pie en su cabeza y aparta a quien se cruce" },
			{ nombre = "Vuelo de la serpiente", icono = "🌤️", forma = "area", dano = 45, energia = 42, espera = 15.5, alcance = 55, radio = 15, pose = "Cabalga", retraso = 0.95, efecto = "elevar", duracion = 0.9, texto = "Te subes en ella, se levanta como cobra gigante y les cae encima con la boca abierta" },
		},
		conjuro = "Pluma Real",
		cerca = { nombre = "Corte de pluma", icono = "🪶", forma = "cono", dano = 10.5, energia = 0, espera = 0.5, alcance = 12, radio = 0, pose = "Tajo", retraso = 0.1, texto = "Una pluma larga que corta como espada" },
	},
} :: { [string]: Familia }

Habilidades.Orden = {
	"Espada", "Lanza", "Martillo", "Dagas", "Cadenas", "Alba", "Arco", "Guadana", "Punos", "Tridente", "Dragon",
	"Fuego", "Hielo", "Jungla", "Marea", "Rayo", "Runas", "Maldicion", "Sombra", "Tiempo", "Cosmos", "Serpiente",
}

-- Los números de un ataque con su rework y con el don de su reliquia (lo da `Botin.con`): sube todo lo que tenga. En un golpe en cono,
-- su alcance ES su área. El daño no está aquí: lo multiplica `Config.fuerza`. Se guardan hechos, porque se preguntan en cada golpe y
-- en cada cuadro de la barra.
local SIN_DON: Don = { recarga = 0, especial = 0, energia = 0, area = 0, alcance = 0, efecto = 0, jefes = 0, cura = 0, quema = 0 }
local NADA = { area = 0, alcance = 0, recarga = 0, energia = 0, efecto = 0 }
local hechos: { [Habilidad]: { [Don]: { [number]: Habilidad } } } = {}
function Habilidades.con(h: Habilidad, rework: number, don: Don?): Habilidad
	local r = Config.Reliquia.Rework[rework]
	if not r and not don then
		return h
	end
	local d = don or SIN_DON
	local suyos = hechos[h] or {}
	hechos[h] = suyos
	local estos = suyos[d] or {}
	suyos[d] = estos
	local x = estos[rework]
	if not x then
		local k = r or NADA
		x = table.clone(h)
		x.radio *= (1 + k.area) * (1 + d.area)
		x.alcance *= if h.forma == "cono" then (1 + k.area) * (1 + d.area + d.alcance) else (1 + k.alcance) * (1 + d.alcance)
		x.espera *= (1 - k.recarga) * (1 - d.recarga) * (if h.energia > 0 then 1 - d.especial else 1)
		x.energia = math.floor(h.energia * (1 - k.energia) * (1 - d.energia) + 0.5)
		if h.velocidad then -- vuela más lejos en el mismo tiempo: también es más difícil de esquivar
			x.velocidad = h.velocidad * (1 + k.alcance) * (1 + d.alcance)
		end
		if h.duracion then
			x.duracion = h.duracion * (1 + k.efecto) * (1 + d.efecto)
		end
		estos[rework] = x
	end
	return x
end

-- Desde qué rework un ataque entero se ve con el segundo color de su familia. Con el Rework I sólo lo lleva lo que se le suma.
Habilidades.CAMBIA = 2
-- Cómo se le habla a alguien de una reliquia suya: «tu Espada», «tus Runas».
local TU: { [string]: string } = { Alba = "tu Hoja del Alba", Dragon = "tu Katana del Dragón", Dagas = "tus Dagas", Punos = "tus Puños", Cadenas = "tus Cadenas", Runas = "tus Runas" }
function Habilidades.tu(familia: string): string
	return TU[familia] or "tu " .. Habilidades.Familias[familia].corto
end
function Habilidades.colores(familia: string, rework: number?): (Color3, Color3)
	local f = Habilidades.Familias[familia]
	if rework and rework >= Habilidades.CAMBIA then
		return f.despierta.color, f.despierta.color2
	end
	return f.color, f.color2
end
-- Lo que se le nota al ataque `i` cuando despierta, para contarlo.
function Habilidades.loNuevo(familia: string, i: number, rework: number): string
	local color = Habilidades.Familias[familia].despierta.nombre
	if rework < Habilidades.CAMBIA then
		return `se le suma su segundo color, «{color}»`
	end
	return `va entero en «{color}» y remata {if i == 1 then "en el cuarto golpe seguido" else "al final"}`
end

-- De qué color se ve lo de un enemigo: el suyo propio o, si no, el de su elemento.
function Habilidades.colorDe(info: Config.InfoEnemigo): Color3?
	local f = if info.elemento then Habilidades.Familias[info.elemento] else nil
	return info.color or (if f then f.color else nil)
end

-- Qué tan cerca de alguien tiene que pasar lo que vuela para reventar: lo chico, a lo que mide su chispazo; lo grande (una luna, un dragón
-- entero), a la mitad de lo que mide su explosión. En la pantalla se ve todavía más ancho: si te lo dibujan encima, te da.
function Habilidades.roza(h: Habilidad): number
	return if h.radio > 4 then h.radio * 0.5 else h.radio
end

-- 1 = normal, >1 = ventaja, <1 = desventaja
function Habilidades.ventaja(atacante: string, defensor: string?): number
	local f = Habilidades.Familias[atacante]
	if f and defensor then
		if f.fuerteContra == defensor then
			return if f.tipo == "arma" then 1.15 else 1.3
		elseif f.debilContra == defensor then
			return if f.tipo == "arma" then 0.87 else 0.77
		end
	end
	return 1
end

return Habilidades
