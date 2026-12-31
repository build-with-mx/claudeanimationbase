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

-- Moverse. Esquivar sirve en el piso y en el aire; contra otra persona protege la mitad de tiempo: hay que atinarle.
-- `Justa`: si el golpe te iba a dar en los primeros segundos de la esquiva, recuperas esa energía y tu siguiente golpe es el remate.
Config.Esquivar = { Costo = 14, Espera = 0.7, Invulnerable = 0.4, ContraJugador = 0.2, Justa = 0.22, Velocidad = 88, Duracion = 0.22 }
-- Saltar otra vez estando en el aire. Se recuperan al pisar.
Config.SaltoAire = { Veces = 2, Costo = 10, Altura = 7.5 }
-- Paso veloz: apareces donde apuntas, siempre a la vista. No protege, y al llegar tardas un instante en poder atacar.
Config.PasoVeloz = { Nivel = 6, Costo = 10, Espera = 15, Alcance = 46, SinAtacar = 0.3 }

-- Golpe básico con un arma: si el rival queda un poco fuera de alcance, das un paso hacia él (hasta `Paso` studs, en `Tiempo`
-- segundos). Un poder no: ese, de lejos, se lanza. `Gracia`: lo que el servidor perdona de más, porque te ve un instante atrás.
-- `Adelanta`: qué tanto se adelanta lo que lanzas al que va corriendo (0 = le apunta a donde está; 1 = adonde va a estar).
Config.Golpe = { Paso = 6, Tiempo = 0.12, Gracia = 2, Adelanta = 1 }
-- Golpes seguidos: los tres primeros frenan un poco al rival y el cuarto remata: pega más, llega más lejos y lo avienta. Después
-- descansas un momento, así que en total pega lo mismo que sin combo: lo que cambia es el ritmo.
-- `Olvida`: segundos sin golpear para volver a empezar (el servidor espera un poco más, por la conexión).
Config.Combo = { Golpes = 4, Dano = 1.6, Area = 1.25, Descanso = 0.6, Empuja = 34, Frena = 0.5, Olvida = 0.75, Gracia = 0.35 }

Config.PvP = {
	Dano = 0.5, -- todo el daño entre jugadores se reduce para que las peleas duren
	PesoAtributos = 0.5, -- los atributos cuentan la mitad: manda la habilidad
	PesoRareza = 0.5, -- y lo que agrega la rareza, también
	PesoVentaja = 0.5, -- y las debilidades: con todo su peso, entre dos que juegan igual la fuerte ganaba 9 de cada 10
	InmunidadControl = 3, -- tras un aturdimiento no te pueden aturdir otra vez durante este tiempo
	PierdeMonedas = 0.15,
	TopeMonedas = 500,
	RepetirVictima = 180, -- vencer otra vez al mismo jugador antes de esto no da premio
	EnCombate = 10, -- sin golpes este tiempo, la pelea terminó. Si antes sales del juego, cuenta como derrota
	Exp = 60,
	-- Para que ninguna reliquia le gane a todas: lo que pega cada una entre jugadores (contra enemigos y jefes no cuenta), hasta el paso 4
	-- y en su forma final; en medio va cambiando poco a poco. No es lo mismo porque el don entero no vale igual en una pelea de diez
	-- segundos: con el Manantial todo se usa casi el doble, y lo último que prende la Brasa ya no alcanza a quemar. Sale de cientos de
	-- duelos entre robots: herramientas/simulador/medir_duelos.py. La que no está aquí se queda igual.
	Parejo = {
		Espada = { 1, 1.03 }, Lanza = { 0.92, 0.95 }, Martillo = { 0.88, 0.85 }, Alba = { 0.96, 1.01 }, Arco = { 1.2, 1.38 }, Guadana = { 1.09, 1.15 },
		Dragon = { 1, 0.86 }, Punos = { 1.02, 1.11 }, Tridente = { 1, 1.02 }, Dagas = { 1.08, 1.22 }, Cadenas = { 1.1, 1.18 }, Tiempo = { 1, 0.97 }, Jungla = { 1.04, 1.06 }, Marea = { 1.08, 1 }, Fuego = { 1.03, 1.06 }, Hielo = { 0.92, 0.86 }, Rayo = { 0.92, 0.92 }, Runas = { 1, 1.05 },
		Maldicion = { 1.05, 0.88 }, Sombra = { 1, 1.07 }, Cosmos = { 1, 0.91 }, Serpiente = { 1, 1 },
	} :: { [string]: { number } },
}
function Config.parejo(familia: string, paso: number): number
	local x = Config.PvP.Parejo[familia]
	return if x then x[1] + (x[2] - x[1]) * math.clamp((paso - 4) / 5, 0, 1) else 1
end

-- La fiesta (server/Fiesta): unos cuantos que van del mismo lado. Entre ellos no se hacen daño, ni en la zona roja.
Config.Fiesta = {
	Tope = 4, -- cuántos caben: con más, una sola fiesta se quedaría con la zona roja
	Invitacion = 25, -- segundos para contestar
	Llegada = 90, -- a quien llega por la invitación de un amigo se le espera más: apenas está entrando
	Cartas = 4, -- cuántas invitaciones pueden estar esperando a la misma persona
	Rechazo = 120, -- a quien le dijeron que no: cuánto espera para volver a invitar a esa persona
	Tregua = 5, -- al salir de la fiesta todavía no se hacen daño: es lo que tienen para separarse
	Regreso = 180, -- a quien se le va el internet lo esperan este tiempo
}
-- ¿Van en la misma? El servidor le pone a cada quien el número de la suya.
function Config.juntos(a: Player, b: Player): boolean
	local suya = a:GetAttribute("Fiesta")
	return suya ~= nil and suya == b:GetAttribute("Fiesta")
end
-- En qué idiomas está el juego (los mismos que primero/Lengua); lo que cada quien escoge en Ajustes se guarda con su partida.
Config.Idiomas = { es = true, en = true, pt = true } :: { [string]: boolean }
-- Quien trae nivel prestado (ver server/Pruebas) sólo pelea con quien también lo trae o con quien se lo prestó: a los demás los aplastaría.
Config.Prestamos = { 10, 25, 50 } -- los niveles que se pueden prestar; con el último, todo al máximo
function Config.desiguales(a: Player, b: Player): boolean
	local suyo, otro = a:GetAttribute("Prestado"), b:GetAttribute("Prestado")
	if (suyo ~= nil) == (otro ~= nil) then
		return false
	end
	local prueba = (if suyo ~= nil then b else a):GetAttribute("Prueba")
	return prueba ~= "todo" and prueba ~= "libre"
end
-- ¿Esos dos no se pueden pegar, estén donde estén?
function Config.enPaz(a: Player, b: Player): boolean
	return Config.juntos(a, b) or Config.desiguales(a, b)
end

-- Zonas (rectángulos vistos desde arriba)
export type Zona = { nombre: string, x0: number, x1: number, z0: number, z1: number, clima: string }
Config.Pueblo = { nombre = "🏛️ Refugio (zona segura)", x0 = -90, x1 = 90, z0 = -80, z1 = 80, clima = "Ruinas" } :: Zona
Config.ZonaRoja = { nombre = "☠️ ZONA ROJA: otros jugadores pueden atacarte", x0 = -200, x1 = 200, z0 = 140, z1 = 460, clima = "Sangre" } :: Zona
-- Franja entre la zona roja y el refugio: quien cruza la línea en plena pelea sigue expuesto aquí.
Config.Orilla = { nombre = "☠️ Orilla de la zona roja", x0 = -200, x1 = 200, z0 = 80, z1 = 150, clima = "Sangre" } :: Zona
Config.Templo = { nombre = "🗿 Templo hundido del Guardián", x0 = -80, x1 = 80, z0 = -640, z1 = -480, clima = "Selva" } :: Zona
Config.Tumba = { nombre = "💀 Tumba del Faraón Maldito", x0 = -386, x1 = -226, z0 = -340, z1 = -180, clima = "Tumba" } :: Zona
Config.Campo = { nombre = "👹 Fortaleza del Señor de la Guerra", x0 = 226, x1 = 386, z0 = -340, z1 = -180, clima = "Guerra" } :: Zona
-- La cima de una torre rota, lejísimos de todo: sólo se llega despertando a Alba en su piedra (server/Escondidas).
Config.Pedestal = { nombre = "🌅 Pedestal del Alba", x0 = -2070, x1 = -1930, z0 = -630, z1 = -490, clima = "Alba" } :: Zona
-- Una sala enorme bajo tierra: se baja en el elevador que está junto al brazo caído, en las ruinas (server/EscenarioFundicion).
Config.Fundicion = { nombre = "⚙️ La Fundición Hundida", x0 = 1930, x1 = 2070, z0 = -630, z1 = -490, clima = "Fundicion" } :: Zona
-- La boca de un volcán dormido: se llega tocando la Pluma Eterna, que arde en las ruinas (server/EscenarioNido).
Config.Nido = { nombre = "🔥 El Nido de Ceniza", x0 = 1926, x1 = 2074, z0 = 486, z1 = 634, clima = "Nido" } :: Zona
-- Un templo en el fondo del mar, dentro de una bolsa de aire: se llega por la bodega del barco encallado en la selva (server/EscenarioAbismo).
Config.Abismo = { nombre = "🌊 La Fosa del Abismo", x0 = -2082, x1 = -1918, z0 = 478, z1 = 642, clima = "Abismo" } :: Zona
-- El patio de un templo en la punta de una montaña, por encima de las nubes: se llega tocando la campana del campanario que se
-- comió la selva (server/EscenarioCima).
Config.Cima = { nombre = "🐉 La Cima del Dragón Dormido", x0 = 1918, x1 = 2082, z0 = -1802, z1 = -1598, clima = "Cima" } :: Zona
-- Una plaza que flota en el cielo: se llega por la puerta del refugio que cierran los sellos de los otros ocho jefes (server/EscenarioAtrio).
Config.Atrio = { nombre = "☀️ El Atrio del Cielo Olvidado", x0 = -2082, x1 = -1918, z0 = -1802, z1 = -1598, clima = "Atrio" } :: Zona
-- Un valle nevado entre riscos, para quien ya le quedan chicos los campamentos de las ruinas: no tiene jefe, sólo a quien duerme al fondo. Se
-- llega por la Grieta Helada, detrás del acueducto roto (server/EscenarioNieve). Su terreno: `modelos/valle.py`.
Config.Nieve = { nombre = "🏔️ El Valle del Coloso Dormido", x0 = 1880, x1 = 2120, z0 = 1500, z1 = 1760, clima = "Nieve" } :: Zona
Config.Ruinas = { nombre = "🌿 Ruinas olvidadas", x0 = -200, x1 = 200, z0 = -480, z1 = -80, clima = "Ruinas" } :: Zona
Config.Arenas = { Config.Templo, Config.Pedestal, Config.Tumba, Config.Fundicion, Config.Campo, Config.Nido, Config.Abismo, Config.Cima, Config.Atrio } -- donde hay un jefe
Config.Lugares = table.clone(Config.Arenas) -- y todo lo que tiene nombre propio
table.insert(Config.Lugares, Config.Nieve)
-- A éstas no se llega caminando. Cada pantalla las viste y trae su cielo hasta que te acercas a su entrada (client/Paisaje).
Config.Aparte = { Config.Pedestal, Config.Fundicion, Config.Nido, Config.Abismo, Config.Cima, Config.Atrio, Config.Nieve }

-- Cómo se cruza a cada lugar apartado, por el clima de su zona. `por`: qué viaje es (cada uno se ve distinto, ver Cliente); `a`: adónde regresa.
Config.Cruces = {
	Fundicion = { jefe = "JefeAutomata", va = "Bajar", que = "La Fundición Hundida", regresa = "Subir", por = "Elevador" },
	Nido = { jefe = "JefeFenix", va = "Tocar", que = "La Pluma Eterna", regresa = "Volver", por = "Pluma" },
	Abismo = { jefe = "JefeLeviatan", va = "Sumergirte", que = "El Barco Encallado", regresa = "Salir a flote", por = "Marea" },
	Cima = { jefe = "JefeDragon", va = "Tocarla", que = "La Campana Dormida", regresa = "Bajar a la selva", por = "Campana" },
	Atrio = { jefe = "JefeDios", va = "Cruzar", que = "La Puerta de los Ocho Sellos", regresa = "Volver", por = "Sellos", a = "El refugio" },
	Nieve = { nivel = 20, icono = "Valle", va = "Entrar", que = "La Grieta Helada", regresa = "Volver", por = "Ventisca" },
} :: { [string]: { jefe: string?, nivel: number?, icono: string?, va: string, que: string, regresa: string, por: string, a: string? } } -- sin jefe: para qué nivel es, y su dibujo

-- Luz, cielo, niebla y música de cada lugar. Al entrar a una zona se pasa poco a poco a la suya.
-- `hora` siempre entre 12 y 23.9: así el sol nunca da la vuelta entera al cambiar de una a otra.
export type Clima = {
	musica: string, -- (shared/Canciones). La de un jefe empieza cuando se cierra su cortina
	hora: number, brillo: number, -- sol o luna
	techado: Color3, afuera: Color3, -- luz base bajo techo y a cielo abierto (`techado` nunca más claro que `afuera`)
	aire: Color3, lejania: Color3, densidad: number, bruma: number, -- niebla y tono del cielo
	tinte: Color3,
	-- Cielo pintado (imágenes Cielo<nombre>_Ft…), cuánto se gira para que su luz quede del lado del sol, y qué astro se ve. Sin las
	-- imágenes queda el cielo de Roblox.
	cielo: string, giro: Vector3, astro: string?, tamAstro: number?,
	furia: string?, -- a qué otro clima pasa cuando su jefe se transforma
}
Config.Climas = {
	Ruinas = { -- tarde de oro: sol bajo, sombras azules largas
		musica = "Ruinas", hora = 16, brillo = 3.1, techado = Color3.fromRGB(82, 86, 114), afuera = Color3.fromRGB(94, 102, 142),
		aire = Color3.fromRGB(206, 190, 160), lejania = Color3.fromRGB(104, 96, 124), densidad = 0.3, bruma = 1.4, tinte = Color3.fromRGB(255, 255, 255),
		cielo = "Ruinas", giro = Vector3.new(0, 141, 0), astro = "Sol", tamAstro = 16,
	},
	Sangre = { -- zona roja: atardecer rojizo
		musica = "Roja", hora = 18.2, brillo = 2.8, techado = Color3.fromRGB(176, 146, 156), afuera = Color3.fromRGB(212, 174, 184), -- clara: aquí hay que ver venir al rival
		aire = Color3.fromRGB(170, 92, 98), lejania = Color3.fromRGB(80, 30, 50), densidad = 0.32, bruma = 1.8, tinte = Color3.fromRGB(255, 240, 238),
		cielo = "Sangre", giro = Vector3.new(0, 138, 0), astro = "Sol", tamAstro = 20,
	},
	Selva = { -- Guardián: noche azul con la luna alta (así alumbra el patio y no sólo los muros) y cielo claro para que se recorten los árboles
		musica = "JefePiedra", hora = 21.5, brillo = 4.6, techado = Color3.fromRGB(142, 142, 144), afuera = Color3.fromRGB(172, 174, 178),
		aire = Color3.fromRGB(84, 138, 196), lejania = Color3.fromRGB(36, 84, 146), densidad = 0.33, bruma = 2.2, tinte = Color3.fromRGB(255, 250, 238),
		cielo = "Selva", giro = Vector3.new(0, 12, 0), astro = "Luna", tamAstro = 24,
	},
	Tumba = { -- Faraón: encierro oscuro con luz de oro
		musica = "JefeFaraon", hora = 12.6, brillo = 2.8, techado = Color3.fromRGB(154, 142, 146), afuera = Color3.fromRGB(164, 152, 152),
		aire = Color3.fromRGB(214, 180, 130), lejania = Color3.fromRGB(120, 84, 60), densidad = 0.28, bruma = 1.4, tinte = Color3.fromRGB(255, 246, 228),
		cielo = "Ruinas", giro = Vector3.zero, astro = "Sol", tamAstro = 16,
	},
	Guerra = { -- Señor de la Guerra: noche morada de eclipse, con humo y brasas
		musica = "JefeGuerra", hora = 18.3, brillo = 2.7, techado = Color3.fromRGB(172, 150, 176), afuera = Color3.fromRGB(212, 186, 222),
		aire = Color3.fromRGB(164, 92, 108), lejania = Color3.fromRGB(56, 32, 92), densidad = 0.3, bruma = 2.2, tinte = Color3.fromRGB(255, 240, 234),
		cielo = "Guerra", giro = Vector3.zero, astro = "Eclipse", tamAstro = 30,
	},
	Alba = { -- la Espada Viviente: amanecer por encima de las nubes, con el sol a sus espaldas
		musica = "JefeAlba", hora = 17.1, brillo = 2.6, techado = Color3.fromRGB(128, 108, 140), afuera = Color3.fromRGB(158, 132, 164),
		aire = Color3.fromRGB(255, 196, 176), lejania = Color3.fromRGB(150, 98, 146), densidad = 0.2, bruma = 0.35, tinte = Color3.fromRGB(255, 246, 240),
		cielo = "Alba", giro = Vector3.new(0, 139, 0), astro = "Sol", tamAstro = 20,
	},
	Fundicion = { -- el Autómata: bajo tierra; un chorro de sol entra por el techo roto y el resto lo alumbra el metal fundido
		musica = "JefeAutomata", hora = 14, brillo = 3, techado = Color3.fromRGB(104, 100, 116), afuera = Color3.fromRGB(122, 118, 136),
		aire = Color3.fromRGB(214, 160, 104), lejania = Color3.fromRGB(56, 60, 84), densidad = 0.26, bruma = 1.2, tinte = Color3.fromRGB(255, 246, 232),
		cielo = "Fundicion", giro = Vector3.new(0, 153, 0),
	},
	Nido = { -- el Fénix: noche de humo sobre el volcán. Luz fría y pareja (el basalto es casi negro), para que lo que arde resalte
		musica = "JefeFenix", hora = 21.5, brillo = 6, techado = Color3.fromRGB(184, 172, 198), afuera = Color3.fromRGB(226, 212, 240),
		aire = Color3.fromRGB(150, 96, 104), lejania = Color3.fromRGB(44, 34, 66), densidad = 0.28, bruma = 1.5, tinte = Color3.fromRGB(255, 246, 240),
		cielo = "Nido", giro = Vector3.new(0, -142, 0), -- el cometa queda arriba del Fénix para quien va llegando
	},
	Abismo = { -- el Leviatán: el sol visto desde el fondo del mar. Luz fría que baja de lado; lo que se aleja se pierde en el azul
		musica = "JefeLeviatan", hora = 14, brillo = 2.6, techado = Color3.fromRGB(110, 140, 160), afuera = Color3.fromRGB(134, 168, 188),
		aire = Color3.fromRGB(70, 160, 186), lejania = Color3.fromRGB(14, 48, 78), densidad = 0.36, bruma = 2, tinte = Color3.fromRGB(238, 250, 255),
		cielo = "Abismo", giro = Vector3.new(0, -97, 0),
	},
	Cima = { -- el Dragón de Jade: noche clara sobre un mar de nubes; la luna gigante está pintada detrás de su puerta redonda
		musica = "JefeDragon", hora = 20, brillo = 4.4, techado = Color3.fromRGB(138, 134, 168), afuera = Color3.fromRGB(170, 166, 204),
		aire = Color3.fromRGB(150, 146, 206), lejania = Color3.fromRGB(66, 58, 122), densidad = 0.24, bruma = 1, tinte = Color3.fromRGB(255, 250, 246),
		cielo = "Cima", giro = Vector3.zero,
	},
	Nieve = { -- el valle del coloso: noche clara de aurora. La nieve devuelve la luz, así que todo se ve; lo lejano se va al azul sin perderse
		musica = "Nieve", hora = 21.4, brillo = 3.2, techado = Color3.fromRGB(150, 164, 200), afuera = Color3.fromRGB(176, 190, 224),
		aire = Color3.fromRGB(110, 178, 200), lejania = Color3.fromRGB(34, 58, 116), densidad = 0.24, bruma = 1, tinte = Color3.fromRGB(250, 252, 255),
		cielo = "Nieve", giro = Vector3.zero,
	},
	Atrio = { -- el Dios Olvidado: mediodía por encima de todo; su sol está pintado detrás del hueco redondo de su trono
		musica = "JefeDios", hora = 13.5, brillo = 2.8, techado = Color3.fromRGB(112, 112, 128), afuera = Color3.fromRGB(140, 140, 160),
		aire = Color3.fromRGB(244, 222, 184), lejania = Color3.fromRGB(120, 140, 190), densidad = 0.2, bruma = 0.5, tinte = Color3.fromRGB(255, 250, 240),
		cielo = "Atrio", giro = Vector3.zero, furia = "Eclipse",
	},
	Eclipse = { -- y cuando se le parte la máscara, algo le tapa el sol: se hace de noche de golpe
		musica = "JefeDios", hora = 21, brillo = 4, techado = Color3.fromRGB(128, 112, 176), afuera = Color3.fromRGB(160, 142, 214),
		aire = Color3.fromRGB(120, 80, 190), lejania = Color3.fromRGB(34, 18, 84), densidad = 0.24, bruma = 1, tinte = Color3.fromRGB(246, 240, 255),
		cielo = "Eclipse", giro = Vector3.zero,
	},
} :: { [string]: Clima }

function Config.dentro(z: Zona, p: Vector3): boolean
	return p.X > z.x0 and p.X < z.x1 and p.Z > z.z0 and p.Z < z.z1
end

-- La cortina de aura que cierra la entrada de un jefe mientras se pelea con él (la cierra server/Cortinas, la dibuja client/Cortina).
export type Cortina = {
	en: Vector3, adentro: Vector3, -- la mitad de la puerta, en el piso, y hacia dónde queda la arena
	ancho: number, alto: number, -- lo que tapa
	radio: number?, -- si en vez de plana es redonda: rodea lo que te saca de ahí
	tarda: number, -- a los lugares apartados se llega con la pantalla tapada: se espera a que la veas cerrarse
	tono: string, furia: string, -- su color (los de client/Pixel) y el que toma cuando el jefe se transforma
	sello: string, -- el sello que gira detrás de su cara
}
Config.Cortina = {
	Dentro = 8, -- se cierra cuando alguien ya entró todo esto…
	Duda = 1.6, -- …o lleva este tiempo en la puerta sin decidirse
	Alerta = 0.9, -- luego despierta el jefe
	Cuida = 2.6, -- a quien se le acaba de cerrar no le pasa nada durante esto
	Escena = 2.5, Mete = 1.15, -- la primera vez con cada jefe, la cámara enseña la puerta y luego a él
	Respiro = 1, -- …y él tarda esto de más en atacar: que alcances a ver dónde estás
	Sola = 3, -- se abre si no queda nadie vivo adentro
	Fuga = 0.6, -- a quien aparece del otro lado se le regresa después de esto
}
-- Cuánto le falta a `p` para tocar la cortina desde el lado de la pelea. Negativo: está del otro lado.
function Config.alInterior(c: Cortina, p: Vector3): number
	local d = Vector3.new(p.X - c.en.X, 0, p.Z - c.en.Z)
	return if c.radio then d.Magnitude - c.radio else d:Dot(c.adentro)
end

export type InfoEnemigo = {
	nombre: string, vida: number, dano: number, velocidad: number, alerta: number, correa: number,
	alcance: number, espera: number, radio: number, altura: number, exp: number, monedas: number,
	reaparece: number, elemento: string?,
	nivel: number?, -- los chicos: para qué nivel de jugador están hechos (sale en su letrero)
	-- Cómo pelea un enemigo chico. De cerca: qué tan ancho pega, cuánto avisa antes y qué te deja. De lejos: cuántos orbes suelta
	-- a la vez, y si además enciende el suelo bajo tus pies.
	barrido: number?, tarda: number?, efecto: string?, orbes: number?, suelo: boolean?,
	golpe: string?, -- con qué dibujo pega de cerca (EstChicos…)
	salta: number?, -- cuánto se avienta hacia ti al morder
	trucos: { string }?, -- lo que hace en cada ataque, por turnos: "golpe", "carga" (embiste) o "aullido" (llama a los suyos y escarcha alrededor)
	lanza: string?, -- con qué le tira a quien se le trepa (tono de client/Pixel); si no, una piedra
	-- mira: hacia dónde queda su entrada · cubre: lo que dice su barra cuando no le entra nada · lema: lo que dice su letrero al entrar
	-- cerca: a qué distancia deja de acercarse (12) · prisa: cuántas veces más rápido camina enfurecido · casa: dónde espera, si no es en medio
	-- ritmo: qué tan aprisa corre su reloj, tranquilo y enojado, si no es el de todos (Config.Jefe.Ritmo) · descanso: cuánto para entre ataques, igual
	-- acosa: lo que le revienta a quien pelea de lejos (server/Tacticas): cada cuántos segundos, tranquilo y enojado (sin número, no lo hace), cuántas
	-- veces su daño, de qué color y si cae del cielo
	jefe: { zona: Zona, mira: Vector3, tabla: string, poder: string, icono: string, nivel: number, mision: string, esencias: number, cubre: string?, cerca: number?, prisa: number?, casa: Vector3?, lema: string, cortina: Cortina, ritmo: { Calma: number, Furia: number }?, descanso: { Calma: number, Furia: number, Final: number }?, acosa: { calma: number?, furia: number?, veces: number, tono: string, enojado: string?, cae: boolean? }? }?,
	color: Color3?, -- de qué color se ve lo suyo, si no es el de su elemento
}
Config.Enemigos = {
	-- Los campamentos: a alguien de su nivel que esquiva la mitad de los golpes casi no lo tumban, y quien no esquiva ninguno tiene tiempo de
	-- darse cuenta (`pruebas/campamentos.luau` lo mide con robots que juegan como en un celular). `correa`: hasta dónde te siguen si no les has
	-- pegado; corta, para que los del campamento de junto no se metan a tu pelea.
	-- Ruinas: para empezar
	Saqueador = {
		nombre = "Saqueador", nivel = 1, vida = 48, dano = 5, velocidad = 15, alerta = 34, correa = 43,
		alcance = 7.5, espera = 1.9, radio = 2.5, altura = 6, exp = 12, monedas = 5, reaparece = 12, barrido = 5, tarda = 0.6, golpe = "Sable",
	},
	Centinela = {
		nombre = "Centinela de piedra", nivel = 3, vida = 90, dano = 8, velocidad = 12, alerta = 40, correa = 48,
		alcance = 8, espera = 1.9, radio = 2.8, altura = 6.8, exp = 24, monedas = 8, reaparece = 15, elemento = "Runas", barrido = 6, tarda = 0.6, golpe = "Puno",
	},
	Espiritu = {
		nombre = "Espíritu errante", nivel = 5, vida = 66, dano = 7, velocidad = 14, alerta = 50, correa = 54,
		alcance = 38, espera = 2.6, radio = 2.5, altura = 6.4, exp = 28, monedas = 9, reaparece = 15, elemento = "Hielo", orbes = 1,
	},
	-- Camino a la tumba del Faraón
	Momia = {
		nombre = "Momia guardiana", nivel = 8, vida = 165, dano = 9, velocidad = 13, alerta = 42, correa = 56,
		alcance = 8, espera = 1.9, radio = 2.6, altura = 6.6, exp = 58, monedas = 14, reaparece = 18, elemento = "Maldicion", barrido = 6, tarda = 0.6, golpe = "Vendas", efecto = "lento",
	},
	Chacal = {
		nombre = "Sacerdote chacal", nivel = 10, vida = 125, dano = 6, velocidad = 14, alerta = 50, correa = 60,
		alcance = 38, espera = 2.8, radio = 2.6, altura = 7, exp = 72, monedas = 16, reaparece = 20, elemento = "Maldicion", orbes = 3,
	},
	-- Camino a la fortaleza del Señor de la Guerra, y en la zona roja
	Esqueleto = {
		nombre = "Esqueleto de guerra", nivel = 15, vida = 290, dano = 11, velocidad = 14, alerta = 44, correa = 48,
		alcance = 9, espera = 2.1, radio = 2.8, altura = 7, exp = 125, monedas = 24, reaparece = 20, elemento = "Fuego", barrido = 7, tarda = 0.7, golpe = "Hacha", efecto = "empujar",
	},
	Brujo = {
		nombre = "Brujo de brasas", nivel = 17, vida = 210, dano = 9, velocidad = 14, alerta = 52, correa = 48,
		alcance = 38, espera = 2.8, radio = 2.6, altura = 7, exp = 145, monedas = 27, reaparece = 22, elemento = "Fuego", orbes = 1, suelo = true,
	},
	-- El Valle del Coloso Dormido, para los que ya vencieron a los del este
	LoboCristal = {
		nombre = "Lobo de cristal", nivel = 22, vida = 430, dano = 14, velocidad = 19, alerta = 44, correa = 48,
		alcance = 12, espera = 1.9, radio = 3, altura = 5.6, exp = 160, monedas = 32, reaparece = 22, elemento = "Hielo", barrido = 5.5, tarda = 0.55, golpe = "Colmillos", salta = 6, lanza = "TURQUESA",
	},
	Escarchado = {
		nombre = "Guerrero escarchado", nivel = 32, vida = 720, dano = 18, velocidad = 11, alerta = 44, correa = 50,
		alcance = 10, espera = 2.4, radio = 3, altura = 7.4, exp = 380, monedas = 50, reaparece = 24, elemento = "Hielo", barrido = 7.5, tarda = 0.85, golpe = "Mazo", efecto = "lento", lanza = "CELESTE",
	},
	Alfa = { -- el más fuerte de los chicos: uno solo, con su manada
		nombre = "Lobo alfa", nivel = 40, vida = 1500, dano = 23, velocidad = 17, alerta = 50, correa = 60,
		alcance = 14, espera = 2.1, radio = 4.4, altura = 9, exp = 700, monedas = 80, reaparece = 45, elemento = "Hielo", barrido = 7, tarda = 0.65, golpe = "Garra", salta = 8, lanza = "ESPECTRO",
		trucos = { "golpe", "golpe", "carga", "golpe", "aullido" }, color = Color3.fromRGB(185, 140, 255),
	},
	-- Los jefes van en escalera: cada uno es más difícil que el anterior PARA alguien de su nivel recomendado (que también creció).
	-- pruebas/escalera.luau lo mide con un robot. Al agregar uno, va en su lugar de OrdenJefes y se ajusta hasta que pase.
	JefePiedra = {
		nombre = "Guardián de Piedra", vida = 1700, dano = 18, velocidad = 11, alerta = 85, correa = 110,
		alcance = 16, espera = 2.2, radio = 8, altura = 24, exp = 350, monedas = 200, reaparece = 120, elemento = "Runas",
		jefe = { zona = Config.Templo, mira = Vector3.new(0, 0, 1), tabla = "JefePiedra", poder = "Runas", icono = "🗿", nivel = 5, mision = "jefe", esencias = 2, lema = "Nadie ha cruzado su templo",
			ritmo = { Calma = 1, Furia = 1.1 }, descanso = { Calma = 1.1, Furia = 0.5, Final = 0.3 }, acosa = { furia = 3.6, veces = 0.9, tono = "NUCLEO", cae = true },
			cortina = { en = Vector3.new(0, 0, -480.2), adentro = Vector3.new(0, 0, -1), ancho = 26, alto = 27, tarda = 0, tono = "ORO", furia = "BRASA", sello = "FxSelloRunas" },
		},
	},
	JefeAlba = {
		nombre = "Alba, la Espada Viviente", vida = 2500, dano = 21, velocidad = 14, alerta = 85, correa = 110,
		alcance = 20, espera = 2.1, radio = 5, altura = 25, exp = 520, monedas = 290, reaparece = 135, elemento = "Alba",
		jefe = { zona = Config.Pedestal, mira = Vector3.new(-1, 0, 0), tabla = "JefeAlba", poder = "Alba", icono = "🌅", nivel = 8, mision = "secreta", esencias = 3, cubre = "Tiene el ojo cerrado: ¡no le pegues!", lema = "Una espada sin dueño",
			ritmo = { Calma = 1.05, Furia = 1.15 }, acosa = { calma = 4, furia = 3, veces = 1.4, tono = "ALBA" },
			cortina = { en = Vector3.new(-1940.8, 0, -560), adentro = Vector3.new(-1, 0, 0), ancho = 19, alto = 23, tarda = 1.2, tono = "ALBA", furia = "ORO", sello = "FxSelloAlba" },
		},
	},
	JefeFaraon = {
		nombre = "Faraón Maldito", vida = 3400, dano = 26, velocidad = 12, alerta = 85, correa = 110,
		alcance = 40, espera = 2, radio = 5, altura = 21, exp = 750, monedas = 400, reaparece = 150, elemento = "Maldicion",
		jefe = { zona = Config.Tumba, mira = Vector3.new(1, 0, 0), tabla = "JefeFaraon", poder = "Maldicion", icono = "💀", nivel = 12, mision = "faraon", esencias = 4, lema = "Mil años sin dormir",
			ritmo = { Calma = 1.05, Furia = 1.15 }, acosa = { calma = 5, furia = 3.6, veces = 1, tono = "VENENO" },
			cortina = { en = Vector3.new(-225.8, 0, -260), adentro = Vector3.new(-1, 0, 0), ancho = 24.6, alto = 20, tarda = 0, tono = "VENENO", furia = "VENENO", sello = "FxSelloMaldicion" },
		},
	},
	JefeAutomata = {
		nombre = "Autómata en Ruinas", vida = 5500, dano = 36, velocidad = 8, alerta = 85, correa = 110,
		alcance = 22, espera = 1.9, radio = 7, altura = 24, exp = 1080, monedas = 570, reaparece = 165, elemento = "Rayo",
		jefe = { zona = Config.Fundicion, mira = Vector3.new(-1, 0, 0), tabla = "JefeAutomata", poder = "Rayo", icono = "⚙️", nivel = 16, mision = "automata", esencias = 5, lema = "Aún cumple su última orden",
			ritmo = { Calma = 1.05, Furia = 1.15 }, acosa = { calma = 3.4, furia = 2.6, veces = 0.9, tono = "ORO" },
			cortina = { en = Vector3.new(1950, 0, -560), adentro = Vector3.new(1, 0, 0), ancho = 24, alto = 24, radio = 12.6, tarda = 1.2, tono = "CELESTE", furia = "BRASA", sello = "FxSelloEngrane" },
		},
	},
	JefeGuerra = {
		nombre = "Señor de la Guerra", vida = 7200, dano = 43, velocidad = 10, alerta = 85, correa = 110,
		alcance = 18, espera = 1.8, radio = 6, altura = 22, exp = 1500, monedas = 800, reaparece = 180, elemento = "Sombra",
		jefe = { zona = Config.Campo, mira = Vector3.new(-1, 0, 0), tabla = "JefeGuerra", poder = "Sombra", icono = "👹", nivel = 20, mision = "guerra", esencias = 6, lema = "El último de su ejército",
			ritmo = { Calma = 1.2, Furia = 1.3 }, acosa = { calma = 1.8, furia = 1.3, veces = 1.1, tono = "BRASA", enojado = "ESPECTRO" },
			cortina = { en = Vector3.new(226.1, 0, -260), adentro = Vector3.new(1, 0, 0), ancho = 38.6, alto = 34, tarda = 0, tono = "SANGRE", furia = "ESPECTRO", sello = "FxSelloGuerra" },
		},
	},
	JefeFenix = {
		nombre = "Fénix de Ceniza", vida = 9700, dano = 57, velocidad = 16, alerta = 85, correa = 110,
		alcance = 24, espera = 1.8, radio = 6, altura = 24.3, exp = 2150, monedas = 1100, reaparece = 195, elemento = "Fuego",
		jefe = { zona = Config.Nido, mira = Vector3.new(1, 0, 0), tabla = "JefeFenix", poder = "Fuego", icono = "🔥", nivel = 25, mision = "fenix", esencias = 7, lema = "Morir es sólo el principio",
			acosa = { calma = 3, veces = 0.8, tono = "LUMBRE", cae = true }, -- renacido, su cráter escupe brasas él solo
			cortina = { en = Vector3.new(2060, 0, 560), adentro = Vector3.new(-1, 0, 0), ancho = 16, alto = 24, radio = 8.4, tarda = 1.2, tono = "LUMBRE", furia = "CELESTE", sello = "FxSelloFenix" },
		},
	},
	JefeLeviatan = { -- su altura es la de sus aletas; mira desde 26
		nombre = "Leviatán del Abismo", vida = 15000, dano = 80, velocidad = 9, alerta = 85, correa = 110,
		alcance = 34, espera = 1.7, radio = 7, altura = 38.8, exp = 3000, monedas = 1500, reaparece = 210, elemento = "Hielo",
		jefe = { zona = Config.Abismo, mira = Vector3.new(-1, 0, 0), tabla = "JefeLeviatan", poder = "Hielo", icono = "🌊", nivel = 30, mision = "leviatan", esencias = 8, lema = "Lo que el mar escondió",
			cortina = { en = Vector3.new(-2066, 0, 560), adentro = Vector3.new(1, 0, 0), ancho = 16, alto = 26, radio = 8.4, tarda = 1.2, tono = "MAREA", furia = "ABISMO", sello = "FxSelloAbismo" },
		},
	},
	JefeDragon = { -- su altura es la de sus cuernos; mira desde 27
		nombre = "Dragón de Jade", vida = 25000, dano = 100, velocidad = 10, alerta = 85, correa = 110,
		alcance = 30, espera = 1.6, radio = 8, altura = 39.6, exp = 4200, monedas = 2000, reaparece = 225, elemento = "Dragon",
		jefe = { zona = Config.Cima, mira = Vector3.new(0, 0, 1), tabla = "JefeDragon", poder = "Lanza", icono = "🐉", nivel = 36, mision = "dragon", esencias = 9, cerca = 19, prisa = 1.3, lema = "Tú lo despertaste",
			ritmo = { Calma = 1.12, Furia = 1.22 },
			cortina = { en = Vector3.new(2000, 0, -1620.4), adentro = Vector3.new(0, 0, -1), ancho = 28, alto = 26, tarda = 1.2, tono = "JADE", furia = "DRAGON", sello = "FxSelloDragon" },
		},
	},
	JefeDios = { -- flota sentado: su altura es la de su disco
		nombre = "El Dios Olvidado", vida = 35000, dano = 115, velocidad = 9, alerta = 85, correa = 110,
		alcance = 34, espera = 1.6, radio = 8.5, altura = 30.2, exp = 6000, monedas = 2800, reaparece = 240, elemento = "Cosmos", color = Color3.fromRGB(255, 214, 110),
		jefe = { zona = Config.Atrio, mira = Vector3.new(0, 0, 1), tabla = "JefeDios", poder = "Espada", icono = "🌞", nivel = 45, mision = "dios", esencias = 12, cerca = 20, prisa = 1.3, casa = Vector3.new(-2000, 0, -1746), cubre = "El último recuerdo: ¡aguanta!", lema = "Nadie recuerda su nombre",
			ritmo = { Calma = 1.12, Furia = 1.25 },
			cortina = { en = Vector3.new(-2000, 0, -1625.5), adentro = Vector3.new(0, 0, -1), ancho = 14, alto = 18, tarda = 1.2, tono = "DIVINO", furia = "ECLIPSE", sello = "FxSelloSol" },
		},
	},
} :: { [string]: InfoEnemigo }
-- Dónde viven los chicos. Entre más lejos del refugio, más fuertes. Al oeste, los del Faraón; al este, los del Señor de la Guerra.
-- Los construye server/Campamentos y los enseña el mapa del menú. `giro`: hacia dónde da su frente: los senderos entran por el frente o por
-- los lados, y su espalda queda libre para lo grande.
-- `dentro`: el lugar apartado donde está (primero hay que cruzar su puerta). `con`: a quién más trae, además de los suyos.
export type Campamento = { tipo: string, x: number, z: number, cuantos: number, giro: number, dentro: Zona?, con: { tipo: string, cuantos: number }? }
Config.Campamentos = {
	{ tipo = "Saqueador", x = -50, z = -174, cuantos = 4, giro = -170 },
	{ tipo = "Saqueador", x = 48, z = -146, cuantos = 4, giro = -175 },
	{ tipo = "Centinela", x = 56, z = -219, cuantos = 3, giro = 0 },
	{ tipo = "Centinela", x = -114, z = -160, cuantos = 3, giro = -21 },
	{ tipo = "Centinela", x = 127, z = -196, cuantos = 3, giro = 58 },
	{ tipo = "Espiritu", x = -52, z = -324, cuantos = 3, giro = 20 },
	{ tipo = "Espiritu", x = 50, z = -406, cuantos = 3, giro = -15 },
	{ tipo = "Centinela", x = -48, z = -412, cuantos = 3, giro = -31 },
	{ tipo = "Momia", x = -126, z = -306, cuantos = 4, giro = -31 },
	{ tipo = "Chacal", x = -154, z = -416, cuantos = 3, giro = -109 },
	{ tipo = "Esqueleto", x = 118, z = -314, cuantos = 4, giro = -106 },
	{ tipo = "Brujo", x = 148, z = -376, cuantos = 3, giro = 76 },
	-- zona roja
	{ tipo = "Saqueador", x = 82, z = 192, cuantos = 3, giro = 32 },
	{ tipo = "Centinela", x = -84, z = 192, cuantos = 3, giro = -58 },
	{ tipo = "Esqueleto", x = -116, z = 384, cuantos = 4, giro = -54 },
	{ tipo = "Brujo", x = 116, z = 386, cuantos = 3, giro = 53 },
	-- el valle nevado (los mismos lugares que en modelos/valle.py)
	{ tipo = "LoboCristal", x = 1942, z = 1696, cuantos = 4, giro = -90, dentro = Config.Nieve },
	{ tipo = "LoboCristal", x = 1942, z = 1600, cuantos = 4, giro = -90, dentro = Config.Nieve },
	{ tipo = "Escarchado", x = 2062, z = 1690, cuantos = 3, giro = 90, dentro = Config.Nieve },
	{ tipo = "Escarchado", x = 2060, z = 1600, cuantos = 3, giro = 90, dentro = Config.Nieve },
	{ tipo = "Alfa", x = 2000, z = 1554, cuantos = 1, giro = 180, dentro = Config.Nieve, con = { tipo = "LoboCristal", cuantos = 3 } },
} :: { Campamento }

Config.OrdenJefes = { "JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios" }

-- Los sellos que cierran la puerta del último: uno por cada otro jefe, en el orden de su disco. `tono`: de qué color brilla lo suyo (client/Pixel).
Config.Sellos = {
	{ jefe = "JefePiedra", color = Color3.fromRGB(43, 240, 224), tono = "TURQUESA" },
	{ jefe = "JefeAlba", color = Color3.fromRGB(255, 233, 160), tono = "ALBA" },
	{ jefe = "JefeFaraon", color = Color3.fromRGB(255, 182, 41), tono = "ARENA" },
	{ jefe = "JefeAutomata", color = Color3.fromRGB(255, 138, 30), tono = "CELESTE" },
	{ jefe = "JefeGuerra", color = Color3.fromRGB(255, 74, 58), tono = "SANGRE" },
	{ jefe = "JefeFenix", color = Color3.fromRGB(255, 106, 20), tono = "LUMBRE" },
	{ jefe = "JefeLeviatan", color = Color3.fromRGB(63, 168, 255), tono = "MAREA" },
	{ jefe = "JefeDragon", color = Color3.fromRGB(107, 255, 184), tono = "JADE" },
}
-- ¿Este jugador ya encendió ése? Quien hizo el juego, mientras lo prueba, los ve todos encendidos.
function Config.sello(j: Player, jefe: string): boolean
	local vez, prueba = j:GetAttribute("Vencido" .. jefe), j:GetAttribute("Prueba")
	return type(vez) == "number" and vez > 0 or prueba == "todo" or prueba == "libre"
end
-- Cómo se le gana a cada uno: sale al caer ante él y en su ficha del menú. Un renglón cada truco, y que sea verdad (ver server/Jefes).
Config.TrucosJefe = {
	JefePiedra = { "Cuando su puño se detenga en el aire, sal del cuadro y salta la onda.", "Con el ojo abierto, su rayo te persigue: no te quedes quieto." },
	JefeAlba = { "Con el ojo cerrado devuelve los golpes: espera a que lo abra.", "Cuando se queda clavada en el piso no puede cubrirse: pégale ahí." },
	JefeFaraon = { "Su muro de arena siempre trae huecos: cruza por ahí.", "Cuando abre las costillas se le ve el corazón: ése es el momento." },
	JefeAutomata = { "Las columnas de su sala detienen los engranes y el rayo: cúbrete.", "Gira despacio: rodéalo, y pégale cuando su puño se quede clavado." },
	JefeGuerra = { "Ponte detrás de sus picos: si embiste y choca con uno, queda abierto.", "Lo que su espada dibuja en el piso es por donde va a pegar." },
	JefeFenix = { "Cuando aterriza se queda sin aire: pégale ahí.", "Las columnas bajas detienen sus plumas.", "Si se vuelve huevo, pégale: roto a tiempo, renace mareado." },
	JefeLeviatan = { "Cada vez que clava la cabeza queda tendido: pégale en todo el cuello.", "Enfurecido le salen tentáculos: no pelees junto a ellos." },
	JefeDragon = { "Pégale a una campana encendida: corta su ataque y lo aturde.", "Su perla es su punto débil: pégale mientras ande suelta.", "Justo debajo de su barbilla no quema el aliento." },
	JefeDios = { "Lo dorado pega alto: quítate. Lo violeta va por el piso: sáltalo.", "El pedestal encendido dice de qué jefe es el ataque que viene.", "Enfurecido, su sombra repite cada golpe un momento después." },
} :: { [string]: { string } }
-- Para decir «vence al Guardián de Piedra», «vence a Alba, la Espada Viviente», «vence al Dios Olvidado».
function Config.alJefe(jefe: string): string
	local nombre = Config.Enemigos[jefe].nombre
	return if jefe == "JefeAlba" then "a " .. nombre else "al " .. string.gsub(nombre, "^El ", "")
end
function Config.elJefe(jefe: string): string -- «el Guardián de Piedra», «Alba, la Espada Viviente»
	local nombre = Config.Enemigos[jefe].nombre
	return if jefe == "JefeAlba" then nombre else "el " .. string.gsub(nombre, "^El ", "")
end

Config.Jefe = {
	VidaPorJugadorExtra = 0.8, -- los números de cada jefe son para quien va solo; con un amigo de su nivel aguanta más y dura parecido (si le falta nivel, suma menos)
	DanoMinimoParaPremio = 0.03, -- hay que quitarle al menos 3% de su vida
	ProbabilidadPropia = 10, -- % de que suelte su propio poder
	SuertePorIntento = 5, -- % que sube cada vez que no sale
	ReinicioSinJugadores = 20,
	EsperaCura = 4, -- sin nadie en su arena durante este tiempo empieza a recuperarse: salir a curarse no da ventaja
	CuraPorSegundo = 0.05, -- fracción de su vida máxima
	ProbabilidadReliquia = 35, -- % de una reliquia normal si no salió su poder
	ProbabilidadObjeto = 40, -- % de un objeto además de lo demás (si no salió nada más, es seguro)
	TopePremios = 2, -- nunca suelta todo: de runa, poder, equipo y reliquia, a lo más estos
	TopeProbabilidad = 95, -- ni con toda la suerte del mundo algo es seguro
	-- En grupo la suerte sale del daño que hiciste: el mejor de la ronda, `Mejor`; quien hizo su parte justa, ×1.
	Grupo = { Mejor = 2, Piso = 0.75, Techo = 1.25 },
	Abierto = 1.5, -- cuánto más se le pega mientras tiene la guardia abierta: cansado, atorado o con la armadura rota
	EsenciasDelMejor = 1, -- de más para el mejor de la ronda
	NivelDeMas = 15, -- quien le lleva más niveles que esto al jefe no pasa de ×1 ni es «el mejor de la ronda»
	Crece = { Vida = 0.8, Dano = 0.7, MasVida = 0.003, MasDano = 0.005 }, -- contra quien le lleva nivel, qué tanto de lo que esa persona ganó gana también él, y cuánto más por cada nivel que le lleve (ver Config.crece)
	PremioCrece = true, -- …y paga de más lo mismo que aguanta de más
	Ritmo = { Calma = 1.1, Furia = 1.2 }, -- a qué ritmo corre su reloj (ver Tacticas.ahora), si en su ficha no dice otro
	Apura = { Niveles = 25, Calma = 1.15, Furia = 1.25 }, -- si a todos los que están adentro les sobran tantos niveles, el que iba más tranquilo corre a este paso (con menos, a medio camino)
	Descanso = { Calma = 0.8, Furia = 0.3, Final = 0.05 }, -- segundos entre un ataque y el que sigue: tranquilo, enojado y acorralado
	Acorralado = 0.25, -- con menos de esta parte de su vida ya casi no para
	Lejos = 20, -- a cuántos studs de su cuerpo ya se pelea «de lejos» (ver Tacticas.acosa)
}
-- Un jefe mide a cada quien por separado. A quien llega con más nivel del que pide le aguanta más y le pega más fuerte, como si el jefe también
-- hubiera subido, pero menos que esa persona: ser más fuerte siempre conviene. A quien pelea a su lado con menos nivel no le cambia nada.
-- Contesta cuántas veces más vale eso suyo (`campo`) contra alguien de ese nivel; 1 = lo de siempre.
export type Campo = "vida" | "dano" | "exp" | "monedas"
-- Cuánta vida tiene y cuántas veces pega lo de un principiante alguien de ese nivel, con el equipo, las runas y la categoría que suele traer.
local function suVida(nivel: number): number
	return 85 + 8.9 * nivel
end
local function suGolpe(nivel: number): number
	return 0.75 + 0.066 * nivel + 0.0006 * nivel * nivel
end
function Config.crece(jefe: string, nivel: number, campo: Campo): number
	local info = Config.Enemigos[jefe]
	local suyo = if info and info.jefe then info.jefe.nivel else nil
	if not suyo or nivel <= suyo then
		return 1
	end
	local c, lleva = Config.Jefe.Crece, nivel - suyo
	if campo == "dano" then
		return (suVida(nivel) / suVida(suyo)) ^ math.min(1, c.Dano + lleva * c.MasDano)
	end
	return (suGolpe(nivel) / suGolpe(suyo)) ^ math.min(1, c.Vida + lleva * c.MasVida)
end

-- Runas de jefe (cuáles hay y qué dan: Runas.luau).
Config.RanurasRuna = { 1, 15, 30 } -- nivel al que se abre cada lugar para llevar una
Config.TopeDefensa = 0.4 -- lo más que le quitan al daño que recibes las runas y el amuleto juntos
Config.Renacer = { Espera = 300, Invulnerable = 2.5 } -- la runa de Ceniza

-- La lava de la fortaleza: cuánto quita por segundo y desde qué altura ya no alcanza (para poder saltarla).
-- Vida que quita por segundo (en la zona roja, al menos esa parte de la tuya: si no, a un veterano no le importaría), y hasta qué altura está
-- tu pecho si tienes los pies en ella: en la fortaleza, y sobre la de la zona roja.
Config.Lava = { Dano = 12, Parte = 0.06, Altura = 4.6, Hondo = 2.7 }

-- `reliquia`: cada cuántas veces (en %) trae una. Si no trae, deja el doble de monedas y la probabilidad del siguiente sube `SubeCofre`, hasta que
-- salga una y vuelva a empezar (la misma regla que el poder de un jefe). Con eso, de cada 100 traen: unos 9 comunes, 13 raros y 27 infernales.
-- `espera`: segundos en volver a llenarse. `objeto`: cada cuántas veces (en %) trae además una poción o algo así.
Config.Cofres = {
	Comun = { nombre = "Cofre común", espera = 600, color = Color3.fromRGB(150, 100, 60), monedas = 15, exp = 10, reliquia = 2, objeto = 35 },
	Raro = { nombre = "Cofre raro", espera = 1800, color = Color3.fromRGB(60, 130, 230), monedas = 50, exp = 30, reliquia = 8, objeto = 60 },
	Infernal = { nombre = "Cofre infernal", espera = 3600, color = Color3.fromRGB(190, 30, 30), monedas = 120, exp = 70, reliquia = 25, objeto = 100, propia = "Tiempo" },
	Elegido = { nombre = "Cofre del Elegido", espera = 0, color = Color3.fromRGB(240, 200, 80), monedas = 0, exp = 0, reliquia = 100, objeto = 100 },
} :: { [string]: { nombre: string, espera: number, color: Color3, monedas: number, exp: number, reliquia: number, objeto: number, propia: string? } }
Config.PartePropia = 0.25 -- `propia`: la reliquia que sólo sale en ese cofre; de cada cuatro que da, una es ésa
Config.SubeCofre = 1
Config.PrimerCofre = 98 -- quien empieza llega como si ya llevara tantos cofres vacíos: el primero que abre en su vida trae reliquia segura

export type Evolucion = { nivel: number, esencias: number, monedas: number }
-- Nivel de cada arma y cada poder: sube SÓLO al usarlo (nada de monedas ni por llevarlo puesto).
-- Cada nivel pega un poco más, desbloquea sus ataques y, después, el rework de cada uno.
Config.Reliquia = {
	NivelMaximo = 50,
	DanoPorNivel = 0.01,
	ExpPorDano = 0.1,
	-- Al vencer: parte de la experiencia del enemigo (o 40 si era otro jugador). Se reparte entre lo que usaste contra él.
	ExpPorVictoria = 0.5,
	ExpPorJugador = 40,
	-- Nivel que pide cada uno de los 4 ataques. Entre más rara es la reliquia, más fuerte pega y más cuesta abrirla.
	Niveles = {
		-- abrir el ataque   Rework I             Rework II
		{ { 1, 2, 5, 9 }, { 7, 11, 14, 17 }, { 20, 22, 25, 28 } }, -- común
		{ { 1, 3, 6, 11 }, { 8, 12, 16, 19 }, { 22, 24, 28, 31 } }, -- raro
		{ { 1, 4, 8, 13 }, { 9, 13, 17, 21 }, { 24, 26, 30, 33 } }, -- épico
		{ { 1, 5, 10, 15 }, { 10, 14, 18, 22 }, { 26, 28, 32, 36 } }, -- legendario
		{ { 1, 6, 12, 18 }, { 11, 15, 20, 24 }, { 28, 31, 35, 39 } }, -- mítico
		{ { 1, 7, 14, 21 }, { 12, 16, 21, 26 }, { 30, 33, 38, 42 } }, -- secreto
		{ { 1, 8, 16, 24 }, { 13, 17, 23, 28 }, { 32, 36, 40, 45 } }, -- divino
		{ { 1, 9, 18, 27 }, { 14, 19, 25, 30 }, { 35, 39, 43, 48 } }, -- infernal
	} :: { { { number } } },
	-- Con cada rework suben TODOS los atributos de ese ataque (0.15 = +15%): pega más, abarca más, llega más lejos, su efecto dura más,
	-- vuelve antes y gasta menos. Quien aplica las cuentas es `Habilidades.con` (y `Config.fuerza` para el daño).
	Rework = {
		{ nombre = "Rework I", esencias = 1, monedas = 250, dano = 0.15, area = 0.1, alcance = 0.08, efecto = 0.15, recarga = 0.08, energia = 0.1 },
		{ nombre = "Rework II", esencias = 3, monedas = 800, dano = 0.3, area = 0.2, alcance = 0.15, efecto = 0.3, recarga = 0.15, energia = 0.2 },
	},
	Remate = 0.3, -- fracción del daño que hace el golpe final del Rework II
	RadioRemate = 11,
	-- Subir de categoría en la forja: lo que pide llegar a cada paso (el 9 es la forma final). Es igual para todas: lo que cambia entre
	-- una y otra es su tipo (ver Botin). El nivel sólo se gana usándola.
	Evolucion = {
		[2] = { nivel = 3, esencias = 1, monedas = 100 },
		[3] = { nivel = 8, esencias = 2, monedas = 300 },
		[4] = { nivel = 15, esencias = 4, monedas = 800 },
		[5] = { nivel = 22, esencias = 7, monedas = 1800 },
		[6] = { nivel = 29, esencias = 11, monedas = 3500 },
		[7] = { nivel = 36, esencias = 16, monedas = 6000 },
		[8] = { nivel = 43, esencias = 22, monedas = 9000 },
		[9] = { nivel = 50, esencias = 27, monedas = 12000 },
	} :: { [number]: Evolucion },
	TopeCura = 0.01, -- lo que cura el don Divino, como mucho, por segundo: parte de tu vida (a los jefes se les pega muchísimo más que eso)
	ArdeDon = 3, -- segundos que tarda en quemar el don Infernal
}
-- Nivel que pide el ataque `i`: rework 0 = abrirlo, 1 y 2 = despertarlo.
function Config.nivelQuePide(rareza: number, i: number, rework: number): number
	return Config.Reliquia.Niveles[math.min(rareza, #Config.Reliquia.Niveles)][rework + 1][i] -- la forma final pide lo mismo que el paso 8
end
-- Cuántos ataques abre ese nivel.
function Config.ataquesAbiertos(rareza: number, nivel: number): number
	local n = 1
	while n < 4 and nivel >= Config.nivelQuePide(rareza, n + 1, 0) do
		n += 1
	end
	return n
end
function Config.expReliquia(nivel: number): number
	return math.floor(20 * nivel ^ 1.35 + 0.5)
end
-- De la experiencia total guardada saca: nivel, lo que llevas de ese nivel y lo que pide el siguiente (0 = al máximo).
function Config.nivelReliquia(total: number): (number, number, number)
	local nivel, resto = 1, total
	while nivel < Config.Reliquia.NivelMaximo do
		local pide = Config.expReliquia(nivel)
		if resto < pide then
			return nivel, resto, pide
		end
		resto -= pide
		nivel += 1
	end
	return nivel, 0, 0
end
-- Experiencia total que hace falta para llegar a un nivel.
function Config.expHasta(nivel: number): number
	local total = 0
	for n = 1, math.min(nivel, Config.Reliquia.NivelMaximo) - 1 do
		total += Config.expReliquia(n)
	end
	return total
end
-- Los reworks de una reliquia viajan como 4 cifras, una por ataque: "0120".
function Config.reworkDe(cifras: unknown, indice: number): number
	return if type(cifras) == "string" then tonumber(string.sub(cifras, indice, indice)) or 0 else 0
end
-- Qué tan despierta se ve la reliquia en la mano: 0 normal, 1 algún rework, 2 casi todos al máximo.
function Config.despertar(cifras: unknown): number
	local suma = 0
	for i = 1, 4 do
		suma += Config.reworkDe(cifras, i)
	end
	return if suma >= 6 then 2 elseif suma >= 1 then 1 else 0
end
-- Daño extra que da el nivel de la reliquia (0.17 = +17%).
function Config.danoNivel(nivel: number): number
	return (nivel - 1) * Config.Reliquia.DanoPorNivel
end
function Config.danoRework(rework: number): number
	local r = Config.Reliquia.Rework[rework]
	return if r then r.dano else 0
end
-- Por cuánto se multiplica el daño de un ataque. Tus puntos y el nivel de la reliquia se suman; el rework multiplica todo lo que ya
-- traes: así se nota igual en nivel 15 que en nivel 50.
function Config.fuerza(puntos: number, nivel: number, rework: number): number
	return (1 + puntos * Config.Jugador.DanoPorPunto + Config.danoNivel(nivel)) * (1 + Config.danoRework(rework))
end

-- Altar del refugio: el poder queda unido a ti; para cambiarlo hay que venir, pagar y esperar.
Config.Altar = { Monedas = 150, Espera = 600, Radio = 18 }

-- Armas escondidas: una sola de cada una por jugador, sin azar. Se sacan cumpliendo los requisitos.
export type Requisito = { atributo: string, valor: number, texto: string }
Config.OrdenEscondidas = { "Alba", "Arco", "Guadana", "Punos", "Tridente" }
Config.Escondidas = {
	Alba = {
		rareza = 4, guarda = "JefeAlba", pista = "Donde terminan las ruinas del noroeste, la hiedra guarda una puerta que no lo parece.",
		requisitos = {
			{ atributo = "Nivel", valor = 8, texto = "Ser nivel 8" },
			{ atributo = "VencidoJefePiedra", valor = 1, texto = "Vencer al Guardián de Piedra" },
			{ atributo = "RelEspada", valor = 5, texto = "Espada del Guardián en nivel 5" },
		},
	},
	Arco = {
		rareza = 5, pista = "En la tumba del Faraón hay muchas puertas pintadas. Una no es de piedra: detrás, el sol dejó su arco.",
		requisitos = {
			{ atributo = "Nivel", valor = 14, texto = "Ser nivel 14" },
			{ atributo = "VencidoJefeFaraon", valor = 1, texto = "Vencer al Faraón Maldito" },
			{ atributo = "RelLanza", valor = 7, texto = "Lanza del Cazador en nivel 7" },
		},
	},
	Guadana = {
		rareza = 6, pista = "Al oeste de la zona roja hay una cripta sin nombre. La luna negra duerme dentro.",
		requisitos = {
			{ atributo = "Nivel", valor = 22, texto = "Ser nivel 22" },
			{ atributo = "VencidoJefeGuerra", valor = 1, texto = "Vencer al Señor de la Guerra" },
			{ atributo = "Infernales", valor = 2, texto = "Abrir 2 cofres infernales" },
		},
	},
	Punos = {
		rareza = 6, pista = "Al fondo del valle nevado, detrás del hielo amontonado, dos manos de piedra guardan algo que no sueltan.",
		requisitos = {
			{ atributo = "Nivel", valor = 28, texto = "Ser nivel 28" },
			{ atributo = "VencidoJefeFenix", valor = 1, texto = "Vencer al Fénix de Ceniza" },
			{ atributo = "RelMartillo", valor = 10, texto = "Martillo del Titán en nivel 10" },
		},
	},
	Tridente = {
		rareza = 6, pista = "Un barco encalló en plena selva. Detrás de la cascada de su laguna quedó algo que el mar no se llevó.",
		requisitos = {
			{ atributo = "Nivel", valor = 34, texto = "Ser nivel 34" },
			{ atributo = "VencidoJefeLeviatan", valor = 1, texto = "Vencer al Leviatán del Abismo" },
			{ atributo = "RelLanza", valor = 12, texto = "Lanza del Cazador en nivel 12" },
		},
	},
} :: { [string]: { rareza: number, pista: string, requisitos: { Requisito }, guarda: string? } } -- guarda: el jefe en que se convierte; es tuya si lo vences
-- «¡JALA!»: hay que tocar rápido; la barra baja sola. Escena = segundos que dura la animación al sacarla; Huye = los que tarda en
-- escaparse la que tiene guarda; Acepta = los que pasan desde que la vences hasta que se deja empuñar.
Config.Jalar = { Toques = 24, Baja = 0.08, MaxPorSegundo = 11, Limite = 25, Radio = 14, Escena = 9, Huye = 3.6, Acepta = 5.5 }
function Config.cumple(j: Player, r: Requisito): (boolean, number)
	local v = j:GetAttribute(r.atributo)
	local n = if type(v) == "number" then v else 0
	return n >= r.valor, n
end

-- Equipo que sueltan los jefes. Todos los de un mismo lugar dan lo mismo: elige el que más te guste.
Config.Puestos = { "cabeza", "hombros", "espalda" }
Config.InfoPuestos = {
	cabeza = { icono = "👑", nombre = "Cabeza", texto = "+15 de vida", vida = 15, energia = 0, velocidad = 0 },
	hombros = { icono = "🛡️", nombre = "Hombros", texto = "+10 de energía", vida = 0, energia = 10, velocidad = 0 },
	espalda = { icono = "🧥", nombre = "Espalda", texto = "+0.8 de velocidad", vida = 0, energia = 0, velocidad = 0.8 },
} :: { [string]: { icono: string, nombre: string, texto: string, vida: number, energia: number, velocidad: number } }
Config.Equipo = {
	JefePiedra = { cabeza = "Casco del Guardián", hombros = "Hombreras de Roca", espalda = "Manto del Guardián" },
	JefeAlba = { cabeza = "Yelmo del Alba", hombros = "Hombreras del Alba", espalda = "Capa del Alba" },
	JefeFaraon = { cabeza = "Corona Maldita", hombros = "Collar del Faraón", espalda = "Capa de las Arenas" },
	JefeAutomata = { cabeza = "Casco de Caldera", hombros = "Hombreras de Engranes", espalda = "Capa de Placas" },
	JefeGuerra = { cabeza = "Yelmo del Eclipse", hombros = "Hombreras de Guerra", espalda = "Capa del Eclipse" },
	JefeFenix = { cabeza = "Diadema de Ceniza", hombros = "Hombreras de Plumas", espalda = "Alas de Ceniza" },
	JefeLeviatan = { cabeza = "Yelmo del Abismo", hombros = "Hombreras de Coral", espalda = "Capa de las Mareas" },
	JefeDragon = { cabeza = "Corona del Dragón", hombros = "Hombreras de Jade", espalda = "Lomo del Dragón" },
	JefeDios = { cabeza = "Halo Olvidado", hombros = "Hombreras del Cielo", espalda = "Manto del Firmamento" },
} :: { [string]: { [string]: string } }
Config.ProbabilidadEquipo = 30 -- % de que un jefe suelte una pieza suya que te falte

-- Exclusivos con Robux (pases de juego). Su rareza iguala a tu mejor arma (o tu mejor poder) ganada jugando y empiezan en nivel 1.
-- Lo que cuestan, junto con lo demás que se vende, está en Ventas.
Config.OrdenPases = { "Dragon", "Cosmos", "Serpiente" }
Config.Pases = { Dragon = true, Cosmos = true, Serpiente = true } :: { [string]: boolean }
-- Contra enemigos, jefes y muñecos pegan más que las que se ganan jugando (lo decidió el dueño): ese tanto por ciento arriba del promedio de
-- su tipo. `PegaMas` es por cuánto se multiplica cada una para quedar ahí; lo mide la prueba `balance`. Entre jugadores no cuenta: en la
-- zona roja manda PvP.Parejo y todas quedan iguales, para que nadie gane por haber pagado.
Config.MasQueElPromedio = 15
Config.PegaMas = { Dragon = 1.28, Cosmos = 1.21, Serpiente = 1.22 } :: { [string]: number }

-- Sonido que se oye cuando vences a otro jugador (lo elige cada quien). Todos son de Pro Sound Effects,
-- con licencia para cualquier juego de Roblox. Para agregar uno tuyo basta otra línea con su id.
Config.Memes = {
	{ id = "bocina", nombre = "Bocina", sonido = 9114402205, tono = 1 },
	{ id = "kazoo", nombre = "Fanfarria de kazoo", sonido = 9114898840, tono = 1 },
	{ id = "risas", nombre = "Risas del público", sonido = 9114011832, tono = 1 },
	{ id = "abucheo", nombre = "Público decepcionado", sonido = 9114010280, tono = 1.25 },
	{ id = "resbalon", nombre = "Resbalón", sonido = 9119198473, tono = 1 },
	{ id = "boing", nombre = "Boing", sonido = 9113854528, tono = 1 },
	{ id = "cabra", nombre = "Cabra", sonido = 9113443288, tono = 1 },
	{ id = "patito", nombre = "Patito de hule", sonido = 9118742154, tono = 1 },
	{ id = "villano", nombre = "Risa de villano", sonido = 9116239130, tono = 1 },
	{ id = "caja", nombre = "Caja registradora", sonido = 9113728049, tono = 1 },
	{ id = "gong", nombre = "Gong", sonido = 9125585526, tono = 1 },
	{ id = "disco", nombre = "Disco rayado", sonido = 9118086936, tono = 1 },
	{ id = "pastelazo", nombre = "Pastelazo", sonido = 9113663566, tono = 1 },
	{ id = "tren", nombre = "Tren", sonido = 9120249534, tono = 1.1 },
	{ id = "cerdito", nombre = "Cerdito", sonido = 9117369876, tono = 1.1 },
	{ id = "corneta", nombre = "Corneta de fiesta", sonido = 9117240781, tono = 1 },
} :: { { id: string, nombre: string, sonido: number, tono: number } }
function Config.meme(id: unknown): { id: string, nombre: string, sonido: number, tono: number }?
	for _, m in Config.Memes do
		if m.id == id then
			return m
		end
	end
	return nil
end

Config.EsenciaCofre = { Raro = 0.35, Infernal = 1 } :: { [string]: number } -- probabilidad de una esencia antigua

-- Objetos que se usan desde la barra de Roblox
Config.OrdenObjetos = { "PocionVida", "PocionEnergia", "Amuleto", "PiedraRegreso" }
Config.Objetos = {
	PocionVida = { icono = "🧪", nombre = "Poción de vida", texto = "Cura 40% de tu vida (20% peleando con otro jugador)", precio = 40, color = Color3.fromRGB(230, 50, 60) },
	PocionEnergia = { icono = "🔋", nombre = "Poción de energía", texto = "Recupera 60 de energía", precio = 40, color = Color3.fromRGB(70, 150, 255) },
	Amuleto = { icono = "🛡️", nombre = "Amuleto de piedra", texto = "Recibes 30% menos daño durante 10 segundos", precio = 70, color = Color3.fromRGB(255, 190, 80) },
	PiedraRegreso = { icono = "🌀", nombre = "Piedra de regreso", texto = "Vuelves al refugio en 3 segundos si nadie te golpea ni atacas a otro jugador", precio = 60, color = Color3.fromRGB(120, 255, 200) },
} :: { [string]: { icono: string, nombre: string, texto: string, precio: number, color: Color3 } }
Config.TopeObjetos = 20 -- de cada uno
Config.EsperaObjeto = 6 -- segundos entre un objeto y otro
Config.CaeObjeto = 0.15 -- probabilidad de que un enemigo normal suelte uno

Config.Tienda = { CofreComun = 2500, ReiniciarPorNivel = 100 }
-- Repartir otra vez tus puntos de atributo: más caro mientras más has crecido, y al alcance de quien va empezando y se equivocó.
function Config.precioReinicio(nivel: number): number
	return Config.Tienda.ReiniciarPorNivel * nivel
end

-- El viejo cazador, en la plaza del refugio: da las misiones, entrega sus premios y, desde que vences al primer jefe, encargos (ver Trabajos).
Config.Cazador = { Vecino = "Cazador", Alcance = 20 } -- quién es en Aldea.Vecinos; desde qué tan lejos se le cobra
-- Con quién se abren y en qué misión; cada cuántos regala un cofre, y de cuáles.
Config.Encargos = { Abre = "JefePiedra", Mision = "jefe", Sellos = 10, Cofre = "Raro" }

export type Mision = {
	id: string, nombre: string, texto: string, icono: string,
	objetivo: string?, meta: number?, -- a dónde va la flecha; cuántas veces
	exp: number, monedas: number, objetos: { [string]: number }?, -- lo que paga. Nunca experiencia de armas ni poderes: ésa sólo se gana usándolos
	regresa: boolean?, -- su premio lo entrega el cazador: al cumplirla hay que volver con él
}
-- [poder], [golpe] y [menu]: cada quien lee la tecla o el botón de su aparato (PISTAS, en Interfaz).
Config.Misiones = {
	{ id = "hablar", nombre = "El viejo cazador", texto = "Habla con el viejo cazador", icono = "Llamado", objetivo = "Cazador", exp = 0, monedas = 0 },
	{ id = "cofre", nombre = "Tu primer poder", texto = "Toca el cofre dorado del Elegido: guarda tu primer poder", icono = "Cofre", objetivo = "CofreElegido", exp = 40, monedas = 25 },
	{ id = "cambiar", nombre = "Suelta tu poder", texto = "Saca tu PODER [poder] y [golpe]", icono = "Poder", exp = 40, monedas = 25 },
	{ id = "cazar", nombre = "Primera cacería", texto = "Vence a 3 enemigos en las ruinas", icono = "Saqueador", objetivo = "EntradaRuinas", meta = 3, exp = 50, monedas = 30, regresa = true },
	{ id = "punto", nombre = "Más fuerte", texto = "Abre el menú [menu] y reparte un punto de atributo", icono = "Fuerza", exp = 30, monedas = 20 },
	{ id = "usar", nombre = "Golpes con poder", texto = "Pega 8 veces con tu PODER [poder]: sólo sube si lo usas", icono = "Altar", meta = 8, exp = 40, monedas = 30 },
	{ id = "cofres", nombre = "Cofres escondidos", texto = "Abre 2 cofres escondidos en las ruinas", icono = "Secretos", meta = 2, exp = 60, monedas = 50 },
	{ id = "subir", nombre = "Nivel 4", texto = "Sube tu arma o tu poder a nivel 4: así abren más ataques", icono = "Mejoras", exp = 80, monedas = 60, objetos = { PocionVida = 3 }, regresa = true },
	{ id = "jefe", nombre = "El primer jefe", texto = "Nivel 5: derrota al Guardián de Piedra en su templo", icono = "JefePiedra", objetivo = "EntradaTemplo", exp = 200, monedas = 150, regresa = true },
	{ id = "evolucionar", nombre = "La primera mejora", texto = "Evoluciona tu arma o tu poder en la forja", icono = "Mejoras", objetivo = "Forja", exp = 100, monedas = 100 },
	{ id = "rework", nombre = "Tu primer rework", texto = "Usa mucho tu arma o tu poder y haz el rework de un ataque en la forja", icono = "Rework", objetivo = "Forja", exp = 250, monedas = 250, regresa = true },
	{ id = "faraon", nombre = "La tumba del Faraón", texto = "Nivel 12: derrota al Faraón Maldito en su tumba", icono = "JefeFaraon", objetivo = "EntradaTumba", exp = 300, monedas = 200, regresa = true },
	{ id = "automata", nombre = "La Fundición Hundida", texto = "Nivel 16: baja a la Fundición Hundida y derrota al Autómata", icono = "JefeAutomata", objetivo = "EntradaFundicion", exp = 450, monedas = 300, regresa = true },
	{ id = "guerra", nombre = "La fortaleza", texto = "Nivel 20: derrota al Señor de la Guerra", icono = "JefeGuerra", objetivo = "EntradaCampo", exp = 600, monedas = 400, regresa = true },
	{ id = "fenix", nombre = "El Nido de Ceniza", texto = "Nivel 25: toca la Pluma Eterna y derrota al Fénix de Ceniza", icono = "JefeFenix", objetivo = "EntradaNido", exp = 850, monedas = 550, regresa = true },
	{ id = "leviatan", nombre = "La Fosa del Abismo", texto = "Nivel 30: entra al barco encallado y derrota al Leviatán", icono = "JefeLeviatan", objetivo = "EntradaAbismo", exp = 1200, monedas = 750, regresa = true },
	{ id = "dragon", nombre = "La campana dormida", texto = "Nivel 36: toca la campana dormida y derrota al Dragón de Jade", icono = "JefeDragon", objetivo = "EntradaCima", exp = 1700, monedas = 1000, regresa = true },
	{ id = "dios", nombre = "Los ocho sellos", texto = "Nivel 45: abre la Puerta de los Ocho Sellos y derrota al Dios Olvidado", icono = "JefeDios", objetivo = "EntradaAtrio", exp = 2400, monedas = 1400, regresa = true },
	{ id = "secreta", nombre = "Un arma escondida", texto = "Encuentra un arma escondida (menú → Mapa → Secretos)", icono = "Secretos", exp = 500, monedas = 400, regresa = true },
	{ id = "fin", nombre = "Leyenda viva", texto = "Caza reliquias mejores, toma un encargo… o entra a la zona roja", icono = "Exclusivo", exp = 0, monedas = 0 },
} :: { Mision }
function Config.mision(id: string): Mision?
	for _, m in Config.Misiones do
		if m.id == id then
			return m
		end
	end
	return nil
end
-- Al llegar a la zona, la flecha ya no hace falta (si no, señalaría hacia atrás: a la entrada).
Config.ZonaDeEntrada = { EntradaRuinas = Config.Ruinas, EntradaTemplo = Config.Templo, EntradaTumba = Config.Tumba, EntradaFundicion = Config.Fundicion, EntradaCampo = Config.Campo, EntradaNido = Config.Nido, EntradaAbismo = Config.Abismo, EntradaCima = Config.Cima, EntradaAtrio = Config.Atrio, EntradaNieve = Config.Nieve }

return Config
