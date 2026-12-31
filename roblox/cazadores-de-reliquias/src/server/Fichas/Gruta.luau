-- Armado de Gruta (lo escribe herramientas/modelos.py: no se edita a mano). Modelo af6cb96dde16ddcb.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 13.0015,
	pesa = 0.6,
	piezas = {
		{ n = "PenaGruta", de = "PenaGruta", centro = V(0, 6.5, -0.625), junta = "PenaGruta", padre = "", pivote = V(0, 0, 0), tono = C("#887B56") },
		{ n = "PiedraTridente", de = "PiedraTridente", centro = V(0, 1.8875, -0.0625), junta = "PiedraTridente", padre = "", pivote = V(0, 0, 0), tono = C("#A18A8C") },
		{ n = "PiedraTridente_luz", de = "PiedraTridente", centro = V(0, 0.7625, -0.1875), luz = C("#D8F4FF") },
		{ n = "ConchaLuz", de = "ConchaLuz", centro = V(-0, -0.0625, -0.125), junta = "ConchaLuz", padre = "", pivote = V(0, 0, 0), tono = C("#DEE0EB") },
		{ n = "ConchaLuz_luz", de = "ConchaLuz", centro = V(-0, -0.0625, -0.3125), luz = C("#D8F4FF") },
	},
}
