-- Armado de CriaAlba (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 1462c59c5cdd4df1.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 4.2515,
	pesa = 0.0,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 1.8125, -0.0625), junta = "UpperTorso", padre = "", pivote = V(0, 2.25, 0), tono = C("#C8AB84") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(0, 1.0625, 0), luz = C("#FF8FA3") },
		{ n = "Ojos_luz", de = "Ojos", centro = V(-0, 2.5, -0.4375), luz = C("#FF8FA3") },
		{ n = "Ojos", de = "Ojos", centro = V(0.0625, 2.5, -0.4375), junta = "Ojos", padre = "UpperTorso", pivote = V(0, 2.5, -0.375), tono = C("#B9ACB0") },
		{ n = "AlaD", de = "AlaD", centro = V(1.5625, 3.0625, -0), junta = "AlaD", padre = "UpperTorso", pivote = V(1, 2.375, 0), tono = C("#E2C26F") },
		{ n = "AlaI", de = "AlaI", centro = V(-1.5625, 3.0625, -0), junta = "AlaI", padre = "UpperTorso", pivote = V(-1, 2.375, 0), tono = C("#E2C26F") },
		{ n = "Sol", de = "Sol", centro = V(-0, 3.9375, 0), junta = "Sol", padre = "UpperTorso", pivote = V(0, 3.875, 0), tono = C("#F5DA96"), flota = { eje = V(0, 1, 0), gira = 1.6, sube = 0.125, fase = 0 } },
		{ n = "Liston", de = "Liston", centro = V(-0, 2.6875, 0.375), junta = "Liston", padre = "UpperTorso", pivote = V(0, 3.125, 0.375), tono = C("#EC8297"), cuelga = { punta = V(0, -1, 0.125), tope = 40, dura = 40, atras = true } },
	},
}
