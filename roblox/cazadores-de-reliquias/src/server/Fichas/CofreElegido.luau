-- Armado de CofreElegido (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 8f441997e688c716.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 7.3765,
	pesa = 0.5,
	piezas = {
		{ n = "Caja", de = "Caja", centro = V(0, 3.125, 0), junta = "Caja", padre = "", pivote = V(0, 0, 0), tono = C("#ADA3AE") },
		{ n = "Caja_luz", de = "Caja", centro = V(0, 2.125, -0.1867), luz = C("#FFE282") },
		{ n = "Tapa", de = "Tapa", centro = V(0, 4, -0.0625), junta = "Tapa", padre = "Caja", pivote = V(0, 2.875, 2), tono = C("#B79F88") },
		{ n = "Tapa_luz", de = "Tapa", centro = V(0.0625, 3.5, -2.125), luz = C("#FFE282") },
		{ n = "Tesoro", de = "Tesoro", centro = V(0, 3, 0), junta = "Tesoro", padre = "Caja", pivote = V(0, 0.75, 0), tono = C("#B98E51") },
		{ n = "Tesoro_luz", de = "Tesoro", centro = V(0, 3.125, -0.0625), luz = C("#FFE282") },
		{ n = "Sol", de = "Sol", centro = V(0.0625, 6.4375, 0.0625), junta = "Sol", padre = "Caja", pivote = V(0, 6.375, 0), tono = C("#FBE39B"), flota = { eje = V(0, 1, 0), gira = 0.7, sube = 0.1875, fase = 0 } },
		{ n = "Sol_luz", de = "Sol", centro = V(0.0625, 6.4375, 0.0625), luz = C("#FFE282") },
	},
}
