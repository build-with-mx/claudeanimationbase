--!strict
-- Lo que rodea al refugio, de acantilado a acantilado: al este, las huertas y su troje; al oeste, el camino de las ocho estelas, que lleva a
-- la puerta del último; al sur, la orilla quemada y lo que queda de su empalizada. Lo que choca lo levanta el servidor (EscenarioRefugio);
-- el suelo, lo sembrado y el pasto los pone cada pantalla (Vecindario). Lo escribe modelos/afueras.py: los cambios se hacen allá.
local Aldea = require(script.Parent:WaitForChild("Aldea"))
local Afueras = {}

-- `p` pasto   `t` tierra   `s` surcos   `q` quemado. En los espacios no hay nada suyo: son el refugio y sus calzadas.
Afueras.Plano = {
	x0 = -202, z0 = -80,
	filas = {
		"pppppppppppppppppppppppppppp                                             ppppppptttt    ppppppppppppp",
		"pppppppppppppppppppppppppppp                                             pppppppttttppppppppppppppppp",
		"pppppppppppppppppppppppppppp                                             ppppptttttpppppppppppppppppp",
		"pppppppppppppppppppppppppppp                                             ppppttttpppppppppppppppppppp",
		"pppppppppppppppppppppppppppp                                             ppppttpppppppppppppppppppppp",
		"pppppppppppppppppppppppppppt                                             pppttppppppppppppppppppppppp",
		"pppppppppppppppppppppppppptt                                             pptttppppppppppppppppppppppp",
		"pppppppppppppppppppppppppttt                                             pptttppppppppppppppppppppppp",
		"pppppppppppppppppppppppppttt                                             ttttpppppppppppppppppppppppp",
		"pppppppppppppppppppppppppttt                                             ttttpppppppppppppppppppppppp",
		"pppppppppppppppppppppppppttt                                             tttttssssssssspppppppppppppp",
		"pppppppppppppppppppppppppptt                                             tttttssssssssspppppppppppppp",
		"pppppppppppppppppppppppppptt                                             tttttssssssssspppppppppppppp",
		"pppppppppppppppppppppppppptt                                             tttttssssssssspppppppppppppp",
		"pppppppppppppppppppppppppptt                                             tptttssssssssspppppppppppppp",
		"ppppppppp        ppppppppptt                                             pptttssssssssspppppppppppppp",
		"ppppppppp        ppppppppptt                                             ppttpssssssssspppppppppppppp",
		"ppppppppp        ppppppppptt                                             ppttpppppppppppppppppppppppp",
		"ppppppppp                                                                ppttpppppppppppppppppppppppp",
		"ppppppppp                                                                ppttpssssssssspppppppppppppp",
		"ppppppppp                                                                ppttpssssssssspppppppppppppp",
		"ppppppppp                                                                ppttpssssssssspppppppppppppp",
		"ppppppppp        ppppppppptt                                             ppttpssssssssspppppppppppppp",
		"ppppppppp        ppppppppptt                                             pptttssssssssspppppppppppppp",
		"ppppppppp        ppppppppptt                                             pptttssssssssspppppppppppppp",
		"pppppppppppppppppppppppppptt                                             pptttssssssssspppppppppppppp",
		"pppppppppppppppppppppppppppt                                             ppttttttttttttttttpppppppppp",
		"pppppppppppppppppppppppppppt                                             ppttttttttttttttttpppppppppp",
		"pppppppppppppppppppppppppppt                                             pptttsssssssssppttpppppppppp",
		"pppppppppppppppppppppppppptt                                             pptttssssssssspptttppppppppp",
		"pppppppppppppppppppppppppptt                                             pptttsssssssssppttttpppppppp",
		"pppppppppppppppppppppppppptt                                             ppttpsssssssssptttttpppppppp",
		"pppppppppppppppppppppppppptt                                             ppttpsssssssssptttttpppppppp",
		"pppppppppppppppppppppppppptt                                             ppttpssssssssspttttppppppppp",
		"pppppppppppppppppppppppppptt                                             ppttpssssssssspppppppppppppp",
		"pppppppppppppppppppppppppttt                                             ppttpppppppppppppppppppppppp",
		"pppppppppppppppppppppppppttt                                             tttppppppppppppppppppppppppp",
		"pppppppppppppppppppppppppttt                                             tttppppppppppppppppppppppppp",
		"pppppppppppppppppppppppppttt                                             tttppppppppppppppppppppppppp",
		"pppppppppppppppppppppppppttt                                             tttppppppppppppppppppppppppp",
		"ppppppppppppppppppppppppppttttttpppppppppppppppp     ppppppppppppppppppppttpppppppppppppppppppppppppp",
		"ppppppppppppppppppppppppppppttttpppppppppppppppp     ppppppppppppppppppppttpppppppppppppppppppppppppp",
		"ppppppppppppppppppppppppppppppttttpppppppppppppp     pppppppppppppppppptttppppppppppppppppppppppppppp",
		"pppppppppppppppppppppppppppppppptttppppppppppppp     pppppppppppppppttttppppppppppppppppppppppppppppp",
		"pppppppppppppppppppppppppppppppppttttttttttttppp     ppppppppppppptttttpppppppppppppppppppppppppppppp",
		"pppppppppppppppppppppppppppppppppppttttttttttttt     ppppttttttttttttpppppppppppppppppppppppppppppppp",
		"pppppppppppppppppppppppppppppppppppppppppppttttt     tttttttttttttppppppppppppppppppppppppppppppppppp",
		"pppppppppppppppppppppppppppppppppppppppppppppppp     tttttttttppppppppppppppppppppppppppppppppppppppp",
		"ppppppppqqpppppppppppppppppppppppppppppppppppppp     pppppppppppppppppppppppppppppppppppppppppppppppp",
		"pppppppqqqpppppppppppppppppppppppppppppppppppppp     ppppppppppppqqppppppppppppppppppppppppppppppqqpp",
		"qqqqqqqqqqqqqpppppppppppppppppppppppppqqqppppppp     pppppppppqqqqqpppppppppqqqpppppppppqqqppppppqqqq",
		"qqqqqqqqqqqqqppppppppppqqpppppppppqqqqqqqqqqppqq     qqpppppppqqqqqppqqqqqqqqqqpppppppppqqqppqqqqqqqq",
		"qqqqqqqqqqqqqqqqpppppppqqqqqqppqqqqqqqqqqqqqqqqq     qqqqqpppqqqqppppqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq",
		"qqqqqqqqqqqqqqqqqpppppqqqqqqqppqqqqqqqqqqqqqqqqq     qqqqqqppqqqqppppqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq",
		"qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq     qqqqqqpqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq",
	},
} :: Aldea.Plano

-- Qué, dónde (x, z), hacia dónde da su frente (grados) y de qué tamaño.
Afueras.Cosas = {
	{ "ArbolA", 186, -62, 20, 1 }, { "ArbolB", 172, -70, 80, 0.95 }, { "ArbolC", 158, -60, 200, 0.9 }, { "ArbolA", 126, -58, 140, 0.9 },
	{ "ArbolB", 194, -34, 0, 0.9 }, { "ArbolC", 192, 18, 45, 0.95 }, { "ArbolA", 192, 88, 100, 1 }, { "ArbolB", 174, 98, 0, 0.9 },
	{ "Palmera", 152, 86, 30, 1 }, { "ArbolC", 128, 78, 250, 0.9 }, { "ArbolB", 112, 96, 190, 0.85 }, { "ArbolC", 95, 4, 60, 0.8 },
	{ "Palmera", 95, 44, 160, 0.85 }, { "ArbolA", -176, -54, 40, 1 }, { "ArbolB", -156, -44, 200, 0.95 }, { "ArbolC", -186, -34, 0, 0.9 },
	{ "ArbolA", -112, -50, 280, 0.95 }, { "Palmera", -132, -66, 0, 1 }, { "ArbolB", -109, -30, 100, 0.85 }, { "ArbolC", -128, -30, 30, 0.85 },
	{ "ArbolA", -184, 42, 300, 1 }, { "ArbolB", -168, 98, 60, 0.95 }, { "ArbolC", -116, 32, 150, 0.85 }, { "ArbolA", -128, 84, 220, 0.95 },
	{ "ArbolB", -112, 58, 10, 0.9 }, { "Palmera", -186, 88, 90, 0.95 }, { "ArbolSeco", 34, 118, 0, 0.9 }, { "ArbolSeco", -30, 116, 130, 0.85 },
	{ "ArbolSeco", 86, 122, 60, 1 }, { "ArbolSeco", -92, 124, 200, 1 }, { "ArbolSeco", 140, 118, 300, 0.9 }, { "ArbolSeco", -146, 120, 20, 0.95 },
	{ "ArbolMuerto", 176, 124, 40, 0.8 }, { "ArbolMuerto", -188, 122, 160, 0.75 }, { "PenascoA", 195, -50, 30, 1 }, { "PenascoB", 184, 66, 100, 1 },
	{ "PenascoA", -192, 66, 200, 1 }, { "PenascoB", -140, -34, 60, 1 }, { "PenascoB", -90, 108, 20, 0.9 }, { "PenascoA", 60, 122, 140, 0.9 },
	{ "Valla", 109, -36, 90, 1 }, { "Valla", 109, -28, 90, 1 }, { "Valla", 109, -16, 90, 1 }, { "Valla", 109, 0, 90, 1 }, { "Valla", 109, 8, 90, 1 },
	{ "Valla", 109, 20, 90, 1 }, { "Valla", 109, 36, 90, 1 }, { "Valla", 109, 44, 90, 1 }, { "Valla", 109, 56, 90, 1 },
	{ "CasaA", 176, 52, 90, 1 },
	{ "Carreta", 154, 68, -30, 1 },
	{ "Costales", 165, 64, 150, 1 },
	{ "Empalizada", 22, 128, 0, 1 }, { "Empalizada", 30, 128, 0, 1 }, { "Empalizada", 38, 128, 0, 1 }, { "Empalizada", 70, 129, 0, 1 },
	{ "Empalizada", 78, 129, 0, 1 }, { "Empalizada", 108, 128, 0, 1 }, { "Empalizada", 116, 128, 0, 1 }, { "Empalizada", 156, 129, 0, 1 },
	{ "Empalizada", -22, 128, 0, 1 }, { "Empalizada", -30, 128, 0, 1 }, { "Empalizada", -38, 128, 0, 1 }, { "Empalizada", -66, 129, 0, 1 },
	{ "Empalizada", -74, 129, 0, 1 }, { "Empalizada", -110, 128, 0, 1 }, { "Empalizada", -118, 128, 0, 1 }, { "Empalizada", -162, 129, 0, 1 },
	{ "Barricada", 17, 118, -60, 1 }, { "Barricada", -17, 114, 55, 1 }, { "Barricada", 52, 130, 12, 1 }, { "Barricada", -52, 131, -10, 1 },
	{ "CraneoBestia", -62, 114, 150, 0.7 },
	{ "Estandarte", 15.5, 126, 0, 1 }, { "Estandarte", -15.5, 126, 0, 1 },
	{ "Platanera", 158, -34, 0, 0.9 }, { "Platanera", 170, -34, 77, 1 }, { "Platanera", 161, -21.5, 231, 0.9 }, { "Platanera", 173, -21.5, 308, 1 },
	{ "Platanera", 158, -9, 102, 0.9 }, { "Platanera", 170, -9, 179, 1 }, { "Platanera", 182, -9, 256, 1 }, { "Platanera", 173, 3.5, 50, 1 },
	{ "Platanera", 185, 3.5, 127, 1 }, { "Platanera", 170, 16, 281, 1 },
} :: { { any } }

-- Una por cada jefe que abre la puerta, en el orden de Config.Sellos: de dos en dos, desde el refugio. x, z.
Afueras.Estelas = { { -101, -13.5 }, { -101, 13.5 }, { -111, -13.5 }, { -111, 13.5 }, { -121, -13.5 }, { -121, 13.5 }, { -131, -13.5 }, { -131, 13.5 } }

-- `paso`: entre planta y planta. `surco`: entre renglón y renglón.
export type Campo = { x0: number, z0: number, x1: number, z1: number, que: string, paso: number, surco: number }
Afueras.Campos = {
	{ x0 = 110, z0 = -40, x1 = 146, z1 = -12, que = "FlorA", paso = 3.4, surco = 4 },
	{ x0 = 110, z0 = -4, x1 = 146, z1 = 24, que = "Junco", paso = 3.7, surco = 4 },
	{ x0 = 110, z0 = 32, x1 = 146, z1 = 60, que = "FlorB", paso = 3.4, surco = 4 },
} :: { Campo }

return Afueras
