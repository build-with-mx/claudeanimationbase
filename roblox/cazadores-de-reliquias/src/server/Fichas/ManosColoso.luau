-- Armado de ManosColoso (lo escribe herramientas/modelos.py: no se edita a mano). Modelo d8ab2994a4332d53.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 12.5015,
	pesa = 0.4,
	piezas = {
		{ n = "ManoColoso", de = "ManoColoso", centro = V(1.625, 6.25, -0.125), junta = "ManoColoso", padre = "", pivote = V(0, 0, 0), tono = C("#7F8BA1") },
		{ n = "ManoColoso_luz", de = "ManoColoso", centro = V(0.125, 4.3125, -1), luz = C("#FFC24A") },
		{ n = "ManoColosoIzq", de = "ManoColosoIzq", centro = V(-1.625, 6.25, -0.125), junta = "ManoColosoIzq", padre = "", pivote = V(0, 0, 0), tono = C("#7F8BA1") },
		{ n = "ManoColosoIzq_luz", de = "ManoColosoIzq", centro = V(-0.125, 4.3125, -1), luz = C("#FFC24A") },
		{ n = "PiedraPunos_luz", de = "PiedraPunos", centro = V(0.5625, 2.375, 0.8125), luz = C("#FFC24A") },
		{ n = "PiedraPunos", de = "PiedraPunos", centro = V(0, 2, 0), junta = "PiedraPunos", padre = "", pivote = V(0, 0, 0), tono = C("#767D89") },
	},
}
