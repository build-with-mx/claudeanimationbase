-- Armado de CriaLeviatan (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 05f6b67666283003.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.0015,
	pesa = 0.1,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 1.375, 0.5625), junta = "UpperTorso", padre = "", pivote = V(0, 0.5, 0.5), tono = C("#4F7278") },
		{ n = "Head", de = "Head", centro = V(0, 1.6875, -0.9375), junta = "Head", padre = "UpperTorso", pivote = V(0, 1.125, 0.125), tono = C("#686A65") },
		{ n = "Ojos_luz", de = "Ojos", centro = V(0, 1.3125, -1.8125), luz = C("#2BD9FF") },
		{ n = "Ojos", de = "Ojos", centro = V(0, 1.25, -1.8125), junta = "Ojos", padre = "Head", pivote = V(0, 1.25, -1.75), tono = C("#95A8AE") },
		{ n = "Quijada", de = "Quijada", centro = V(0, 0.69, -1.6875), junta = "Quijada", padre = "Head", pivote = V(0, 0.75, -1), tono = C("#B5B2A4") },
		{ n = "AlaD", de = "AlaD", centro = V(1.9375, 1.375, -0.125), junta = "AlaD", padre = "Head", pivote = V(1.25, 1.25, -0.125), tono = C("#669399") },
		{ n = "AlaI", de = "AlaI", centro = V(-1.9375, 1.375, -0.125), junta = "AlaI", padre = "Head", pivote = V(-1.25, 1.25, -0.125), tono = C("#669399") },
		{ n = "Alga", de = "Alga", centro = V(0.875, 1.9375, -0.75), junta = "Alga", padre = "Head", pivote = V(1, 2.625, -0.625), tono = C("#909D4C"), cuelga = { punta = V(0.125, -1.375, 0), tope = 35, dura = 40, atras = false } },
		{ n = "Cola1", de = "Cola1", centro = V(0, 1.3775, 1.4375), junta = "Cola1", padre = "UpperTorso", pivote = V(0, 1.125, 1.125), tono = C("#4C696F") },
		{ n = "Cola2", de = "Cola2", centro = V(0, 1.38, 2.1875), junta = "Cola2", padre = "Cola1", pivote = V(0, 1.125, 1.875), tono = C("#537479") },
		{ n = "Cola3", de = "Cola3", centro = V(0, 1.3825, 2.875), junta = "Cola3", padre = "Cola2", pivote = V(0, 1.125, 2.625), tono = C("#51767F") },
		{ n = "Cola4", de = "Cola4", centro = V(-0, 1.26, 3.8125), junta = "Cola4", padre = "Cola3", pivote = V(0, 1.125, 3.25), tono = C("#98ADA7") },
	},
}
