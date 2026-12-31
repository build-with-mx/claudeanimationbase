-- Armado de Armas2 (lo escribe herramientas/modelos.py: no se edita a mano). Modelo e70350d15022df76.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.2515,
	pesa = 0.2,
	piezas = {
		{ n = "Dagas_luz", de = "Dagas", centro = V(-0, -0.5625, -4.5), luz = C("#30E0FF") },
		{ n = "Dagas", de = "Dagas", centro = V(0, 0, -2), junta = "Dagas", padre = "", pivote = V(0, 0, 0), tono = C("#AF9353") },
		{ n = "Dagas_luz2", de = "Dagas", centro = V(0, 0, -1.8125), luz = C("#FFD040") },
		{ n = "DagasDespierta_luz", de = "DagasDespierta", centro = V(0, 0, -5.1875), luz = C("#30E0FF") },
		{ n = "DagasDespierta", de = "DagasDespierta", centro = V(0, 0, -3.5625), junta = "DagasDespierta", padre = "", pivote = V(0, 0, 0), tono = C("#51ADA3") },
		{ n = "Marea_luz", de = "Marea", centro = V(0, -0.625, -5.375), luz = C("#30E0FF") },
		{ n = "Marea", de = "Marea", centro = V(0, -0.3125, -4.25), junta = "Marea", padre = "", pivote = V(0, 0, 0), tono = C("#A1AEBD") },
		{ n = "Marea_luz2", de = "Marea", centro = V(0, 0, -1.8125), luz = C("#FFD040") },
		{ n = "MareaDespierta_luz", de = "MareaDespierta", centro = V(-0, 0, -2.8125), luz = C("#30E0FF") },
		{ n = "MareaDespierta", de = "MareaDespierta", centro = V(-0, 0, -3.5625), junta = "MareaDespierta", padre = "", pivote = V(0, 0, 0), tono = C("#CC9CA8") },
		{ n = "GemaMarea", de = "GemaMarea", centro = V(0.125, -0.0625, 0.125), junta = "GemaMarea", padre = "", pivote = V(0, 0, 0), tono = C("#CBC3D2") },
		{ n = "GemaMarea_luz", de = "GemaMarea", centro = V(-0.25, -0.625, -1), luz = C("#30E0FF") },
	},
}
