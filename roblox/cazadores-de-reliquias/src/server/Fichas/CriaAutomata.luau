-- Armado de CriaAutomata (lo escribe herramientas/modelos.py: no se edita a mano). Modelo ae53047f509bc4e1.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 4.1265,
	pesa = 0.1,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 1.125, 0.0625), junta = "UpperTorso", padre = "", pivote = V(0, 0.625, 0), tono = C("#816235") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(0, 1.125, -0.75), luz = C("#FFB629") },
		{ n = "Head", de = "Head", centro = V(0, 2.5, 0.0625), junta = "Head", padre = "UpperTorso", pivote = V(0, 1.75, 0), tono = C("#6A6346") },
		{ n = "Head_luz", de = "Head", centro = V(-0.5625, 2.4375, -1), luz = C("#7FE3FF") },
		{ n = "Ojos_luz", de = "Ojos", centro = V(0.5, 2.5, -0.875), luz = C("#FFB629") },
		{ n = "Ojos", de = "Ojos", centro = V(0.5625, 2.5625, -0.875), junta = "Ojos", padre = "Head", pivote = V(0, 2.625, -0.875), tono = C("#A58E58") },
		{ n = "Antena_luz", de = "Antena", centro = V(-0.625, 3.9375, -0), luz = C("#FFB629") },
		{ n = "Antena", de = "Antena", centro = V(-0.625, 3.5, -0), junta = "Antena", padre = "Head", pivote = V(-0.625, 3.375, 0), tono = C("#A37629"), cuelga = { punta = V(0, 0.875, 0), tope = 35, dura = 40, atras = false } },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.5625, 0.875, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1, 1.5, 0), tono = C("#7A6845") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.0625, 0.9375, -0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1, 1.5, 0), tono = C("#B08940") },
		{ n = "Llave", de = "Llave", centro = V(0, 1.125, 1.25), junta = "Llave", padre = "UpperTorso", pivote = V(0, 1.125, 1.375), tono = C("#AE873E"), flota = { eje = V(0, 0, 1), gira = 2.2, sube = 0, fase = 0 } },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.5625, 0.3125, -0.3125), junta = "RightFoot", padre = "", pivote = V(0.5625, 0.5, 0), tono = C("#967548") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.5625, 0.3125, -0.3125), junta = "LeftFoot", padre = "", pivote = V(-0.5625, 0.5, 0), tono = C("#967548") },
	},
}
