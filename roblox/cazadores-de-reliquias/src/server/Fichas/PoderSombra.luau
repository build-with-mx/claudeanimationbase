-- Armado de PoderSombra (lo escribe herramientas/modelos.py: no se edita a mano). Modelo b53140f2050ab401.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 14.003,
	piezas = {
		{ n = "OrbeNegro", de = "OrbeNegro", centro = V(0, 0, -0.525), junta = "OrbeNegro", padre = "", pivote = V(0, 0, 0), tono = C("#351C5F") },
		{ n = "OrbeNegro_luz", de = "OrbeNegro", centro = V(0.175, 0.175, -0.7), luz = C("#C98BFF") },
		{ n = "FlorSombraA", de = "FlorSombraA", centro = V(0.375, 2.25, -0.375), junta = "FlorSombraA", padre = "", pivote = V(0, 0, 0), tono = C("#361D60") },
		{ n = "FlorSombraA_luz", de = "FlorSombraA", centro = V(0.375, 2.625, -0.375), luz = C("#C98BFF") },
		{ n = "FlorSombraB", de = "FlorSombraB", centro = V(0.5, 5.75, 0), junta = "FlorSombraB", padre = "", pivote = V(0, 0, 0), tono = C("#2E1754") },
		{ n = "FlorSombraB_luz", de = "FlorSombraB", centro = V(0, 6.375, -0.5), luz = C("#C98BFF") },
		{ n = "TentaculoA", de = "TentaculoA", centro = V(0.25, 4, 0), junta = "TentaculoA", padre = "", pivote = V(0, 0, 0), tono = C("#321B5A") },
		{ n = "TentaculoA_luz", de = "TentaculoA", centro = V(0.5, 4.631, -0.131), luz = C("#C98BFF") },
		{ n = "TentaculoB", de = "TentaculoB", centro = V(0, 6.25, -1), junta = "TentaculoB", padre = "", pivote = V(0, 0, 0), tono = C("#2E1754") },
		{ n = "TentaculoB_luz", de = "TentaculoB", centro = V(0.131, 7.5, -0.75), luz = C("#C98BFF") },
		{ n = "SolNegro", de = "SolNegro", centro = V(0, 0, 0), junta = "SolNegro", padre = "", pivote = V(0, 0, 0), tono = C("#1B0D36") },
		{ n = "SolNegro_luz", de = "SolNegro", centro = V(0, 0, 0), luz = C("#C98BFF") },
	},
}
