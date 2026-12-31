-- Armado de CriaDios (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 742c623bf83429ef.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.7515,
	pesa = 0.1,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 0.6875, -0.0625), junta = "UpperTorso", padre = "", pivote = V(0, 0.625, 0), tono = C("#8C6C48") },
		{ n = "Head", de = "Head", centro = V(0, 2.5, -0.125), junta = "Head", padre = "UpperTorso", pivote = V(0, 1.375, 0), tono = C("#A2824D") },
		{ n = "Ojos_luz", de = "Ojos", centro = V(0, 2.125, -0.9375), luz = C("#7FE8FF") },
		{ n = "Ojos", de = "Ojos", centro = V(0, 2.1875, -0.9375), junta = "Ojos", padre = "Head", pivote = V(0, 2.125, -0.875), tono = C("#93A4AA") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.75, 0.875, -0.125), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.375, 1.625, 0), tono = C("#A78E6E") },
		{ n = "RightUpperArm_luz", de = "RightUpperArm", centro = V(1.8125, 0.9375, -0.25), luz = C("#7FE8FF") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.75, 0.875, -0.125), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.375, 1.625, 0), tono = C("#A78E6E") },
		{ n = "LeftUpperArm_luz", de = "LeftUpperArm", centro = V(-1.8125, 0.9375, -0.25), luz = C("#7FE8FF") },
		{ n = "TablillaD", de = "TablillaD", centro = V(1.8125, 2.5625, 0), junta = "TablillaD", padre = "UpperTorso", pivote = V(0, 2.5, 0), tono = C("#CB9B4B"), flota = { eje = V(0, 1, 0), gira = 1.1, sube = 0.1875, fase = 0 } },
		{ n = "TablillaI", de = "TablillaI", centro = V(-1.8125, 2.5625, 0), junta = "TablillaI", padre = "UpperTorso", pivote = V(0, 2.5, 0), tono = C("#CB9B4B"), flota = { eje = V(0, 1, 0), gira = 1.1, sube = 0.1875, fase = 3.14 } },
	},
}
