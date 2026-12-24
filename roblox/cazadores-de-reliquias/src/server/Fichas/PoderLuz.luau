-- Armado de PoderLuz (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 11290ed4a3b835e6.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 2.8532,
	piezas = {
		{ n = "SolAlba", de = "SolAlba", centro = V(0, 0, 0), junta = "SolAlba", padre = "", pivote = V(0, 0, 0) },
		{ n = "SolAlba_luz", de = "SolAlba", centro = V(0, 0, 0), luz = C("#FFF6C8") },
		{ n = "SolAlbaB", de = "SolAlbaB", centro = V(0, 0, 0), junta = "SolAlbaB", padre = "", pivote = V(0, 0, 0) },
		{ n = "SolAlbaB_luz", de = "SolAlbaB", centro = V(0, 0, 0), luz = C("#FFF6C8") },
		{ n = "FlechaRa", de = "FlechaRa", centro = V(0, -0.2667, -0.05), junta = "FlechaRa", padre = "", pivote = V(0, 0, 0) },
		{ n = "FlechaRa_luz", de = "FlechaRa", centro = V(-0, -0, 1.2), luz = C("#FFF6C8") },
		{ n = "PuntaLanza", de = "PuntaLanza", centro = V(0, -0.0047, -0.3), junta = "PuntaLanza", padre = "", pivote = V(0, 0, 0) },
		{ n = "PuntaLanza_luz", de = "PuntaLanza", centro = V(-0.0333, 0.0191, -1.1018), luz = C("#F4E4FF") },
		{ n = "Taladro", de = "Taladro", centro = V(0.1252, 0.1762, 0.15), junta = "Taladro", padre = "", pivote = V(0, 0, 0), luz = C("#FFF6C8") },
	},
}
