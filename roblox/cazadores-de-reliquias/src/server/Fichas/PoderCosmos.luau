-- Armado de PoderCosmos (lo escribe herramientas/modelos.py: no se edita a mano). Modelo bbbd724aa76fc586.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.1521,
	piezas = {
		{ n = "EstrellaC", de = "EstrellaC", centro = V(0, 0, 0), junta = "EstrellaC", padre = "", pivote = V(0, 0, 0), tono = C("#C6ABE4") },
		{ n = "PlanetaA", de = "PlanetaA", centro = V(0, 0, 0), junta = "PlanetaA", padre = "", pivote = V(0, 0, 0), tono = C("#5871BC") },
		{ n = "PlanetaA_luz", de = "PlanetaA", centro = V(0, 0.4333, 0), luz = C("#DDF6FF") },
		{ n = "PlanetaB", de = "PlanetaB", centro = V(0, 0, 0), junta = "PlanetaB", padre = "", pivote = V(0, 0, 0), tono = C("#A74AA4") },
		{ n = "PlanetaB_luz", de = "PlanetaB", centro = V(-0.525, -0.175, -0.35), luz = C("#FFD0F6") },
		{ n = "AnilloSaturno", de = "AnilloSaturno", centro = V(0, -0, 0), junta = "AnilloSaturno", padre = "", pivote = V(0, 0, 0), tono = C("#4C62A5") },
		{ n = "AnilloSaturno_luz", de = "AnilloSaturno", centro = V(0, -0, 0), luz = C("#FFFFFF") },
		{ n = "AgujeroNegro", de = "AgujeroNegro", centro = V(0, 0, 0), junta = "AgujeroNegro", padre = "", pivote = V(0, 0, 0), tono = C("#0C061A") },
		{ n = "AgujeroNegro_luz", de = "AgujeroNegro", centro = V(0.25, -0, -1), luz = C("#7F7F80") },
		{ n = "AgujeroNegro_luz2", de = "AgujeroNegro", centro = V(-1, -0, 0), luz = C("#404041") },
		{ n = "AgujeroNegro_luz3", de = "AgujeroNegro", centro = V(0.75, -0, -1), luz = C("#BEBEBF") },
		{ n = "AgujeroNegro_luz4", de = "AgujeroNegro", centro = V(-1, -0, 0.5), luz = C("#FEFEFF") },
	},
}
