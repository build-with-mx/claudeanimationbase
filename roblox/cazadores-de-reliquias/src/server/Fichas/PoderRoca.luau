-- Armado de PoderRoca (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 3452ca2ce4f7205e.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 14.503,
	pesa = 0.4,
	piezas = {
		{ n = "OlaRoca1", de = "OlaRoca1", centro = V(0, 1.5, -0.75), junta = "OlaRoca1", padre = "", pivote = V(0, 0, 0), tono = C("#857D74") },
		{ n = "OlaRoca1_luz", de = "OlaRoca1", centro = V(0.25, 1.119, -0.25), luz = C("#FFE2A0") },
		{ n = "OlaRoca2", de = "OlaRoca2", centro = V(-0.5, 2.75, -1.25), junta = "OlaRoca2", padre = "", pivote = V(0, 0, 0), tono = C("#857D74") },
		{ n = "OlaRoca2_luz", de = "OlaRoca2", centro = V(-0.381, 1.494, -0.75), luz = C("#FFE2A0") },
		{ n = "OlaRoca3", de = "OlaRoca3", centro = V(0.25, 4.25, -2), junta = "OlaRoca3", padre = "", pivote = V(0, 0, 0), tono = C("#807970") },
		{ n = "OlaRoca3_luz", de = "OlaRoca3", centro = V(0.25, 2.494, -0.75), luz = C("#FFE2A0") },
		{ n = "OlaRoca4", de = "OlaRoca4", centro = V(0, 5.4, -2.7), junta = "OlaRoca4", padre = "", pivote = V(0, 0, 0), tono = C("#837C73") },
		{ n = "OlaRoca4_luz", de = "OlaRoca4", centro = V(0.0108, 3.15, -1.1142), luz = C("#FFE2A0") },
		{ n = "FlorRoca", de = "FlorRoca", centro = V(-0.5, 3.5, -1.5), junta = "FlorRoca", padre = "", pivote = V(0, 0, 0), tono = C("#827A71") },
		{ n = "FlorRoca_luz", de = "FlorRoca", centro = V(-0.512, 2.262, 0), luz = C("#FFE2A0") },
		{ n = "ColumnaRoca", de = "ColumnaRoca", centro = V(0, 6.75, 0), junta = "ColumnaRoca", padre = "", pivote = V(0, 0, 0), tono = C("#7B7269") },
		{ n = "ColumnaRoca_luz", de = "ColumnaRoca", centro = V(0.131, 5.244, 0.25), luz = C("#FFE2A0") },
	},
}
