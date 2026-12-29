-- Armado de CofreRaro (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 267df73eee69c1eb.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 6.6265,
	pesa = 0.6,
	piezas = {
		{ n = "Caja_luz", de = "Caja", centro = V(0, 1.8125, -0.1875), luz = C("#60C4FF") },
		{ n = "Caja", de = "Caja", centro = V(0, 1.4375, -0.1875), junta = "Caja", padre = "", pivote = V(0, 0, 0), tono = C("#47567C") },
		{ n = "Tapa_luz", de = "Tapa", centro = V(0.0625, 4.625, -0.25), luz = C("#60C4FF") },
		{ n = "Tapa", de = "Tapa", centro = V(0, 4.4375, -0.0625), junta = "Tapa", padre = "Caja", pivote = V(0, 2.875, 2), tono = C("#4E5B7A") },
		{ n = "Tesoro", de = "Tesoro", centro = V(0, 2.8125, 0), junta = "Tesoro", padre = "Caja", pivote = V(0, 0.75, 0), tono = C("#80899A") },
		{ n = "Tesoro_luz", de = "Tesoro", centro = V(-0.0008, 3.2492, -0.4375), luz = C("#60C4FF") },
		{ n = "Cristales_luz", de = "Cristales", centro = V(-0.125, 6.0625, -0.25), luz = C("#60C4FF") },
		{ n = "Cristales", de = "Cristales", centro = V(-0.125, 5.75, -0.25), junta = "Cristales", padre = "Caja", pivote = V(0, 5.75, 0), tono = C("#4696D2"), flota = { eje = V(0, 1, 0), gira = 0.5, sube = 0.25, fase = 0 } },
	},
}
