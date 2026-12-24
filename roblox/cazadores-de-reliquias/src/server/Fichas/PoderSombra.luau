-- Armado de PoderSombra (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 0bb2746d09ad7731.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 14.25,
	piezas = {
		{ n = "OrbeNegro", de = "OrbeNegro", centro = V(0.0539, 0.1139, -0.7623), junta = "OrbeNegro", padre = "", pivote = V(0, 0, 0) },
		{ n = "OrbeNegro_luz", de = "OrbeNegro", centro = V(0.2989, 0.2735, -0.8392), luz = C("#C98BFF") },
		{ n = "FlorSombraA", de = "FlorSombraA", centro = V(0.2798, 2.3955, -0.2225), junta = "FlorSombraA", padre = "", pivote = V(0, 0, 0) },
		{ n = "FlorSombraA_luz", de = "FlorSombraA", centro = V(0.2758, 2.7327, -0.2195), luz = C("#C98BFF") },
		{ n = "FlorSombraB", de = "FlorSombraB", centro = V(0.3132, 5.9995, -0.0057), junta = "FlorSombraB", padre = "", pivote = V(0, 0, 0) },
		{ n = "FlorSombraB_luz", de = "FlorSombraB", centro = V(0.0713, 6.3483, -0.3145), luz = C("#C98BFF") },
		{ n = "TentaculoA", de = "TentaculoA", centro = V(-0.0162, 4.3208, 0.2721), junta = "TentaculoA", padre = "", pivote = V(0, 0, 0) },
		{ n = "TentaculoA_luz", de = "TentaculoA", centro = V(0.4772, 4.6162, 0.0038), luz = C("#C98BFF") },
		{ n = "TentaculoB", de = "TentaculoB", centro = V(0.3307, 6.467, -0.6861), junta = "TentaculoB", padre = "", pivote = V(0, 0, 0) },
		{ n = "TentaculoB_luz", de = "TentaculoB", centro = V(0.1206, 7.4088, -0.7769), luz = C("#C98BFF") },
		{ n = "SolNegro", de = "SolNegro", centro = V(0, 0, 0), junta = "SolNegro", padre = "", pivote = V(0, 0, 0) },
		{ n = "SolNegro_luz", de = "SolNegro", centro = V(0.2457, -0.5689, 0.006), luz = C("#C98BFF") },
	},
}
