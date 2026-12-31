-- Armado de Armas4 (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 14fd57e0a1883b74.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 2.8765,
	pesa = 0.2,
	piezas = {
		{ n = "CadenasMango", de = "CadenasMango", centro = V(0, 0, -0.6875), junta = "CadenasMango", padre = "", pivote = V(0, 0, 0), tono = C("#82726D") },
		{ n = "CadenasEslabon", de = "CadenasEslabon", centro = V(0, 0, 0), junta = "CadenasEslabon", padre = "", pivote = V(0, 0, 0), tono = C("#8D8B9D") },
		{ n = "CadenasCandado", de = "CadenasCandado", centro = V(0, 0, -1.75), junta = "CadenasCandado", padre = "", pivote = V(0, 0, 0), tono = C("#70635D") },
		{ n = "CadenasCandado_luz", de = "CadenasCandado", centro = V(0, 0, -2.5625), luz = C("#30E0FF") },
		{ n = "CadenasDespierta", de = "CadenasDespierta", centro = V(0, 0, -3.9375), junta = "CadenasDespierta", padre = "", pivote = V(0, 0, 0), tono = C("#E2BD6D") },
		{ n = "CadenasDespierta_luz2", de = "CadenasDespierta", centro = V(0, 0, -2.125), luz = C("#FFD040") },
		{ n = "CadenasMangoOro", de = "CadenasMangoOro", centro = V(0, 0, -0.6875), junta = "CadenasMangoOro", padre = "", pivote = V(0, 0, 0), tono = C("#C2A268") },
		{ n = "CadenasEslabonOro", de = "CadenasEslabonOro", centro = V(0, 0, 0), junta = "CadenasEslabonOro", padre = "", pivote = V(0, 0, 0), tono = C("#F7CE76") },
		{ n = "CadenasCandadoOro", de = "CadenasCandadoOro", centro = V(0, 0, -1.75), junta = "CadenasCandadoOro", padre = "", pivote = V(0, 0, 0), tono = C("#C4985A") },
		{ n = "CadenasCandadoOro_luz", de = "CadenasCandadoOro", centro = V(0, 0, -2.5625), luz = C("#30E0FF") },
		{ n = "Tiempo_luz", de = "Tiempo", centro = V(0, 0, -6.3125), luz = C("#30E0FF") },
		{ n = "Tiempo", de = "Tiempo", centro = V(0, 0, -4.4375), junta = "Tiempo", padre = "", pivote = V(0, 0, 0), tono = C("#D9A893") },
		{ n = "Tiempo_luz2", de = "Tiempo", centro = V(0, 0, -1.3125), luz = C("#FFD040") },
		{ n = "TiempoDespierta_luz", de = "TiempoDespierta", centro = V(0, 2.375, -4.875), luz = C("#30E0FF") },
		{ n = "TiempoDespierta_luz2", de = "TiempoDespierta", centro = V(0, 0.9375, -7.875), luz = C("#FFD040") },
		{ n = "TiempoDespierta", de = "TiempoDespierta", centro = V(0, 1.75, -3.625), junta = "TiempoDespierta", padre = "", pivote = V(0, 0, 0), tono = C("#FEE0CC") },
		{ n = "GemaTiempo", de = "GemaTiempo", centro = V(0, 0, 0), junta = "GemaTiempo", padre = "", pivote = V(0, 0, 0), tono = C("#DDC1C6") },
		{ n = "GemaTiempo_luz", de = "GemaTiempo", centro = V(0, -0.375, 0), luz = C("#30E0FF") },
	},
}
