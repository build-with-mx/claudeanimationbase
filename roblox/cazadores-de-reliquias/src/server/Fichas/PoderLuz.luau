-- Armado de PoderLuz (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 45d35853ef041e9c.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.006,
	piezas = {
		{ n = "SolAlba", de = "SolAlba", centro = V(0, -0, 0), junta = "SolAlba", padre = "", pivote = V(0, 0, 0), tono = C("#C19346") },
		{ n = "SolAlba_luz", de = "SolAlba", centro = V(0, -0, 0), luz = C("#FEFEFF") },
		{ n = "SolAlbaB", de = "SolAlbaB", centro = V(0, -0, 0), junta = "SolAlbaB", padre = "", pivote = V(0, 0, 0), tono = C("#BB8B3D") },
		{ n = "SolAlbaB_luz", de = "SolAlbaB", centro = V(0, -0, 0), luz = C("#FEFEFF") },
		{ n = "FlechaRa", de = "FlechaRa", centro = V(0, 0, 0), junta = "FlechaRa", padre = "", pivote = V(0, 0, 0), tono = C("#BFC7A1") },
		{ n = "FlechaRa_luz", de = "FlechaRa", centro = V(0, 0, 1.3742), luz = C("#FEFEFF") },
		{ n = "FlechaRa_luz2", de = "FlechaRa", centro = V(0, 0, -2.753), luz = C("#FEFEFF") },
		{ n = "PuntaLanza", de = "PuntaLanza", centro = V(0, 0, -0.175), junta = "PuntaLanza", padre = "", pivote = V(0, 0, 0), tono = C("#C8A3AC") },
		{ n = "PuntaLanza_luz", de = "PuntaLanza", centro = V(-0, 0, -2.1042), luz = C("#FEFEFF") },
		{ n = "Taladro", de = "Taladro", centro = V(0, 0, 0), junta = "Taladro", padre = "", pivote = V(0, 0, 0), luz = C("#FEFEFF") },
		{ n = "Taladro_luz", de = "Taladro", centro = V(-0.25, -0.25, 1.5), luz = C("#BEBEBF") },
		{ n = "Taladro_luz2", de = "Taladro", centro = V(-0.25, 0, 2), luz = C("#7F7F80") },
	},
}
