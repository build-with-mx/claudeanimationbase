-- Armado de PoderSerpiente (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 0ebc70abc5d34731.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 4.6265,
	pesa = 0.9,
	piezas = {
		{ n = "SerpienteCabeza", de = "SerpienteCabeza", centro = V(0.0625, 1.8125, -1.5), junta = "SerpienteCabeza", padre = "", pivote = V(0, 0, 0), tono = C("#99967D") },
		{ n = "SerpienteCabeza_luz", de = "SerpienteCabeza", centro = V(0, 0.9375, -2.8125), luz = C("#FFB43C") },
		{ n = "SerpienteMandibula", de = "SerpienteMandibula", centro = V(0, -0.625, -2.5), junta = "SerpienteMandibula", padre = "", pivote = V(0, -0.375, -0.25), tono = C("#C99768") },
		{ n = "SerpienteTramo", de = "SerpienteTramo", centro = V(0, 0.0625, 0), junta = "SerpienteTramo", padre = "", pivote = V(0, 0, 0), tono = C("#688364") },
		{ n = "SerpienteCola", de = "SerpienteCola", centro = V(-0.0625, 0.125, 2.8125), junta = "SerpienteCola", padre = "", pivote = V(0, 0, -1.75), tono = C("#879779") },
		{ n = "PlumaGrande", de = "PlumaGrande", centro = V(0, 0.1875, 0), junta = "PlumaGrande", padre = "", pivote = V(0, 0.1875, 0), tono = C("#B2AF91") },
		{ n = "SerpienteCabezaRoja", de = "SerpienteCabezaRoja", centro = V(0.0625, 1.8125, -1.5), junta = "SerpienteCabezaRoja", padre = "", pivote = V(0, 0, 0), tono = C("#B68E77") },
		{ n = "SerpienteCabezaRoja_luz", de = "SerpienteCabezaRoja", centro = V(0, 0.9375, -2.8125), luz = C("#5CF0D8") },
		{ n = "SerpienteMandibulaRoja", de = "SerpienteMandibulaRoja", centro = V(0, -0.625, -2.5), junta = "SerpienteMandibulaRoja", padre = "", pivote = V(0, -0.375, -0.25), tono = C("#B88275") },
		{ n = "SerpienteTramoRojo", de = "SerpienteTramoRojo", centro = V(0, 0.0625, 0), junta = "SerpienteTramoRojo", padre = "", pivote = V(0, 0, 0), tono = C("#986F5F") },
		{ n = "SerpienteColaRoja", de = "SerpienteColaRoja", centro = V(-0.0625, 0.125, 2.8125), junta = "SerpienteColaRoja", padre = "", pivote = V(0, 0, -1.75), tono = C("#AF8D7C") },
		{ n = "PlumaGrandeRoja", de = "PlumaGrandeRoja", centro = V(0, 0.1875, 0), junta = "PlumaGrandeRoja", padre = "", pivote = V(0, 0.1875, 0), tono = C("#D0AE8F") },
	},
}
