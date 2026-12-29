-- Armado de CofreComun (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 194efc0ff633df46.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 6.1265,
	pesa = 0.5,
	piezas = {
		{ n = "Caja", de = "Caja", centro = V(0, 1.4375, -0.0625), junta = "Caja", padre = "", pivote = V(0, 0, 0), tono = C("#8E6744") },
		{ n = "Caja_luz", de = "Caja", centro = V(0, 2.1875, -0.1242), luz = C("#FFD34A") },
		{ n = "Tapa", de = "Tapa", centro = V(0, 3.8125, 0), junta = "Tapa", padre = "Caja", pivote = V(0, 2.875, 2), tono = C("#705730") },
		{ n = "Tesoro_luz", de = "Tesoro", centro = V(0, 2.6875, -0.25), luz = C("#FFD34A") },
		{ n = "Tesoro", de = "Tesoro", centro = V(0, 2.9375, 0), junta = "Tesoro", padre = "Caja", pivote = V(0, 0.75, 0), tono = C("#AB8040") },
		{ n = "Luciernagas", de = "Luciernagas", centro = V(0, 5.3125, -0.625), junta = "Luciernagas", padre = "Caja", pivote = V(0, 5, 0), luz = C("#FFD34A"), flota = { eje = V(0, 1, 0), gira = 0.35, sube = 0.3125, fase = 0 } },
	},
}
