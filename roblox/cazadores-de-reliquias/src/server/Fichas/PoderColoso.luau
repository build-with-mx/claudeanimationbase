-- Armado de PoderColoso (lo escribe herramientas/modelos.py: no se edita a mano). Modelo d135642e9d5b6939.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 16.503,
	piezas = {
		{ n = "PunoColoso", de = "PunoColoso", centro = V(0.125, 0, -0.25), junta = "PunoColoso", padre = "", pivote = V(0, 0, 0), tono = C("#9B8452") },
		{ n = "PunoColoso_luz", de = "PunoColoso", centro = V(0, 0, 0.8735), luz = C("#17F2D4") },
		{ n = "CabezaColoso", de = "CabezaColoso", centro = V(-0.125, 7.875, -0.75), junta = "CabezaColoso", padre = "", pivote = V(0, 0, 0), tono = C("#937A4F") },
		{ n = "CabezaColoso_luz", de = "CabezaColoso", centro = V(0, 7.625, -4.1265), luz = C("#17F2D4") },
		{ n = "MonolitoA", de = "MonolitoA", centro = V(0, 5.375, 0), junta = "MonolitoA", padre = "", pivote = V(0, 0, 0), tono = C("#877851") },
		{ n = "MonolitoA_luz", de = "MonolitoA", centro = V(0, 5.125, 0), luz = C("#17F2D4") },
		{ n = "MonolitoB", de = "MonolitoB", centro = V(0, 4.125, 0), junta = "MonolitoB", padre = "", pivote = V(0, 0, 0), tono = C("#927F55") },
		{ n = "MonolitoB_luz", de = "MonolitoB", centro = V(0, 3.125, 0), luz = C("#17F2D4") },
		{ n = "PiedraRuna", de = "PiedraRuna", centro = V(0, 0, 0), junta = "PiedraRuna", padre = "", pivote = V(0, 0, 0), tono = C("#7E8A69") },
		{ n = "PiedraRuna_luz", de = "PiedraRuna", centro = V(0, 0, 0), luz = C("#17F2D4") },
	},
}
