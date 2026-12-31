-- Armado de PoderMarea (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 242ae1852989301c.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 2.1265,
	pesa = 0.3,
	piezas = {
		{ n = "BallenaCabeza", de = "BallenaCabeza", centro = V(0, 0.125, -2.625), junta = "BallenaCabeza", padre = "", pivote = V(0, 0, 0), tono = C("#529AB9") },
		{ n = "BallenaCabeza_luz", de = "BallenaCabeza", centro = V(0, 0.4375, -1.4375), luz = C("#7FE2F5") },
		{ n = "BallenaLomo", de = "BallenaLomo", centro = V(0, 0.125, 1.75), junta = "BallenaLomo", padre = "", pivote = V(0, 0, 0), tono = C("#4F9AB9") },
		{ n = "BallenaTalle", de = "BallenaTalle", centro = V(0, 0.0625, 1.25), junta = "BallenaTalle", padre = "", pivote = V(0, 0, 0), tono = C("#529DBB") },
		{ n = "BallenaCola", de = "BallenaCola", centro = V(0, 0.1875, 1.3125), junta = "BallenaCola", padre = "", pivote = V(0, 0, 0), tono = C("#418AB4") },
		{ n = "BallenaAleta", de = "BallenaAleta", centro = V(1.875, -0, 0.625), junta = "BallenaAleta", padre = "", pivote = V(0, 0, 0), tono = C("#85B7D1") },
	},
}
