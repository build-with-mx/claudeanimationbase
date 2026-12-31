-- Armado de PoderPunos (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 28e728c695e38620.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 11.3765,
	pesa = 0.4,
	piezas = {
		{ n = "ColosoBusto", de = "ColosoBusto", centro = V(0, 5.6875, -0.1875), junta = "ColosoBusto", padre = "", pivote = V(0, 0, 0), tono = C("#5C657D") },
		{ n = "ColosoBusto_luz", de = "ColosoBusto", centro = V(0, 4.625, -2.3125), luz = C("#FFC24A") },
		{ n = "ColosoBrazo", de = "ColosoBrazo", centro = V(0, -2.1875, 0), junta = "ColosoBrazo", padre = "", pivote = V(0, 0, 0), tono = C("#555C72") },
		{ n = "ColosoMano", de = "ColosoMano", centro = V(0, -3.125, -0.1875), junta = "ColosoMano", padre = "", pivote = V(0, 0, 0), tono = C("#565A70") },
		{ n = "PunoGigante", de = "PunoGigante", centro = V(0, 0.0625, -0.875), junta = "PunoGigante", padre = "", pivote = V(0, 0, 0), tono = C("#4F5369") },
		{ n = "PunoGigante_luz", de = "PunoGigante", centro = V(0, 0.75, 0.0617), luz = C("#FFC24A") },
	},
}
