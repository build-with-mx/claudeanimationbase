-- Armado de PoderColoso (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 8ea870ebc8ef359e.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 16.503,
	pesa = 0.7,
	piezas = {
		{ n = "PunoColoso", de = "PunoColoso", centro = V(0.125, 0, -0.25), junta = "PunoColoso", padre = "", pivote = V(0, 0, 0), tono = C("#9B8452") },
		{ n = "PunoColoso_luz", de = "PunoColoso", centro = V(0, 0, 0.8735), luz = C("#17F2D4") },
		{ n = "CabezaColoso", de = "CabezaColoso", centro = V(-0.125, 7.875, -0.75), junta = "CabezaColoso", padre = "", pivote = V(0, 0, 0), tono = C("#93794F") },
		{ n = "CabezaColoso_luz", de = "CabezaColoso", centro = V(0, 7.625, -4.1265), luz = C("#17F2D4") },
		{ n = "MonolitoA", de = "MonolitoA", centro = V(0, 5.375, 0), junta = "MonolitoA", padre = "", pivote = V(0, 0, 0), tono = C("#867850") },
		{ n = "MonolitoA_luz", de = "MonolitoA", centro = V(0, 5.125, 0), luz = C("#17F2D4") },
		{ n = "MonolitoB", de = "MonolitoB", centro = V(0, 4.125, 0), junta = "MonolitoB", padre = "", pivote = V(0, 0, 0), tono = C("#927F54") },
		{ n = "MonolitoB_luz", de = "MonolitoB", centro = V(0, 3.125, 0), luz = C("#17F2D4") },
		{ n = "PiedraRuna", de = "PiedraRuna", centro = V(0, 0, 0), junta = "PiedraRuna", padre = "", pivote = V(0, 0, 0), tono = C("#7E8969") },
		{ n = "PiedraRuna_luz", de = "PiedraRuna", centro = V(0, 0, 0), luz = C("#17F2D4") },
	},
}
