-- Armado de PoderFaraon (lo escribe herramientas/modelos.py: no se edita a mano). Modelo fd81f96832672751.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 18.6707,
	pesa = 0.4,
	piezas = {
		{ n = "MascaraFaraon", de = "MascaraFaraon", centro = V(0.3333, 9, -1), junta = "MascaraFaraon", padre = "", pivote = V(0, 0, 0), tono = C("#A38568") },
		{ n = "MascaraFaraon_luz", de = "MascaraFaraon", centro = V(0.3333, 8.6667, -0.8333), luz = C("#6CFFB0") },
		{ n = "ManoMomia", de = "ManoMomia", centro = V(0.125, 4.375, -1.625), junta = "ManoMomia", padre = "", pivote = V(0, 0, 0), tono = C("#C7B993") },
		{ n = "ManoMomia_luz", de = "ManoMomia", centro = V(0.625, 4.875, -2.8765), luz = C("#6CFFB0") },
		{ n = "Calaverita", de = "Calaverita", centro = V(0, 0.1667, 0.0833), junta = "Calaverita", padre = "", pivote = V(0, 0, 0), tono = C("#D3C4A1") },
		{ n = "Calaverita_luz", de = "Calaverita", centro = V(0, 0.1667, -1.0833), luz = C("#6CFFB0") },
		{ n = "CalaveritaQuijada", de = "CalaveritaQuijada", centro = V(0, -0.9167, -0.3333), junta = "CalaveritaQuijada", padre = "", pivote = V(0, 0, 0), tono = C("#DCD0B4") },
		{ n = "EscarabajoOro", de = "EscarabajoOro", centro = V(0, 0, -0.0833), junta = "EscarabajoOro", padre = "", pivote = V(0, 0, 0), tono = C("#ABA78B") },
		{ n = "EscarabajoOro_luz", de = "EscarabajoOro", centro = V(0, 0.1667, 0.1667), luz = C("#6CFFB0") },
	},
}
