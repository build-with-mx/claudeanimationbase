-- Armado de PoderCosmos (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 770a762c325ad4b9.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 4.2167,
	piezas = {
		{ n = "EstrellaC", de = "EstrellaC", centro = V(0, 0, 0), junta = "EstrellaC", padre = "", pivote = V(0, 0, 0) },
		{ n = "PlanetaA", de = "PlanetaA", centro = V(0, 0, 0), junta = "PlanetaA", padre = "", pivote = V(0, 0, 0) },
		{ n = "PlanetaA_luz", de = "PlanetaA", centro = V(-0.13, 0.4, -0.0894), luz = C("#DDF6FF") },
		{ n = "PlanetaB", de = "PlanetaB", centro = V(0.1222, -0.0372, -0.0368), junta = "PlanetaB", padre = "", pivote = V(0, 0, 0) },
		{ n = "PlanetaB_luz", de = "PlanetaB", centro = V(-0.5629, -0.2267, -0.4158), luz = C("#FFD0F6") },
		{ n = "AnilloSaturno", de = "AnilloSaturno", centro = V(0, 0, 0), junta = "AnilloSaturno", padre = "", pivote = V(0, 0, 0) },
		{ n = "AnilloSaturno_luz", de = "AnilloSaturno", centro = V(0, 0, 0), luz = C("#FFFFFF") },
		{ n = "AgujeroNegro", de = "AgujeroNegro", centro = V(0, 0, 0), junta = "AgujeroNegro", padre = "", pivote = V(0, 0, 0) },
		{ n = "AgujeroNegro_luz", de = "AgujeroNegro", centro = V(-0.0959, 0.2755, 0.5103), luz = C("#FFE6B0") },
	},
}
