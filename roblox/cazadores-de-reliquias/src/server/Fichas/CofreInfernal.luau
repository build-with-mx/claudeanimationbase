-- Armado de CofreInfernal (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 192cdfaa30dd154e.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 6.7515,
	pesa = 0.5,
	piezas = {
		{ n = "Caja", de = "Caja", centro = V(0, 1.625, -0.0625), junta = "Caja", padre = "", pivote = V(0, 0, 0), tono = C("#643D38") },
		{ n = "Caja_luz", de = "Caja", centro = V(0, 1.5, 0), luz = C("#FF581E") },
		{ n = "Tapa", de = "Tapa", centro = V(-0.0625, 4.125, -0.125), junta = "Tapa", padre = "Caja", pivote = V(0, 2.875, 2), tono = C("#65564D") },
		{ n = "Tapa_luz", de = "Tapa", centro = V(0, 3.625, -2), luz = C("#FF581E") },
		{ n = "Tesoro", de = "Tesoro", centro = V(0, 3, 0), junta = "Tesoro", padre = "Caja", pivote = V(0, 0.75, 0), tono = C("#B5893F") },
		{ n = "Tesoro_luz", de = "Tesoro", centro = V(-0.25, 3.0625, -0.7508), luz = C("#FF581E") },
		{ n = "Brasas", de = "Brasas", centro = V(0, 5.8125, -0.5), junta = "Brasas", padre = "Caja", pivote = V(0, 5.75, 0), luz = C("#FF581E"), flota = { eje = V(0, 1, 0), gira = 0.45, sube = 0.375, fase = 0 } },
	},
}
