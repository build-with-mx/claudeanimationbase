-- Armado de PoderCadenas (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 0857adb7c710d0de.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 11.7515,
	pesa = 1.4,
	piezas = {
		{ n = "CarceleroBusto", de = "CarceleroBusto", centro = V(0, 5.875, 0), junta = "CarceleroBusto", padre = "", pivote = V(0, 0, 0), tono = C("#635757") },
		{ n = "CarceleroBusto_luz", de = "CarceleroBusto", centro = V(0, 6.6875, -2.0625), luz = C("#FF4664") },
		{ n = "CarceleroBrazo", de = "CarceleroBrazo", centro = V(0, -2.25, 0), junta = "CarceleroBrazo", padre = "", pivote = V(0, 0, 0), tono = C("#534F62") },
		{ n = "CarceleroMano", de = "CarceleroMano", centro = V(0, -3.1875, -0.5625), junta = "CarceleroMano", padre = "", pivote = V(0, 0, 0), tono = C("#5A5157") },
		{ n = "Celda", de = "Celda", centro = V(0, 5.625, 0), junta = "Celda", padre = "", pivote = V(0, 0, 0), tono = C("#6D697D") },
		{ n = "CandadoCuerpo_luz", de = "CandadoCuerpo", centro = V(0, -2.625, 0), luz = C("#FF4664") },
		{ n = "CandadoCuerpo", de = "CandadoCuerpo", centro = V(0, -2.3125, 0), junta = "CandadoCuerpo", padre = "", pivote = V(0, 0, 0), tono = C("#63523C") },
		{ n = "CandadoArco", de = "CandadoArco", centro = V(0, 1.6875, -0), junta = "CandadoArco", padre = "", pivote = V(0, 0, 0), tono = C("#8F8C9F") },
		{ n = "EslabonGrande", de = "EslabonGrande", centro = V(0, -0, 0), junta = "EslabonGrande", padre = "", pivote = V(0, 0, 0), tono = C("#817E91") },
		{ n = "Llave", de = "Llave", centro = V(0, 0, 0), junta = "Llave", padre = "", pivote = V(0, 0, 0), tono = C("#D2AF64") },
	},
}
