-- Armado de Armas5 (lo escribe herramientas/modelos.py: no se edita a mano). Modelo a1a6b9b3934ab173.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.2515,
	pesa = 0.2,
	piezas = {
		{ n = "Tridente", de = "Tridente", centro = V(0, 0, -2.3125), junta = "Tridente", padre = "", pivote = V(0, 0, 0), tono = C("#D7D1E2") },
		{ n = "Tridente_luz", de = "Tridente", centro = V(0, 0, -4), luz = C("#30E0FF") },
		{ n = "Tridente_luz2", de = "Tridente", centro = V(0, 0, -5.625), luz = C("#FFD040") },
		{ n = "TridenteDespierta_luz2", de = "TridenteDespierta", centro = V(0, 0, -5.375), luz = C("#FFD040") },
		{ n = "TridenteDespierta", de = "TridenteDespierta", centro = V(0, -0.0625, -6.875), junta = "TridenteDespierta", padre = "", pivote = V(0, 0, 0), tono = C("#F3A295") },
	},
}
