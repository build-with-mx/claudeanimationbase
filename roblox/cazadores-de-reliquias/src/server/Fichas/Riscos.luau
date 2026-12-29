-- Armado de Riscos (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 483cb2c05c000f88.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 35.2515,
	pesa = 3.9,
	piezas = {
		{ n = "RiscoA", de = "RiscoA", centro = V(0, 11.375, -0.875), junta = "RiscoA", padre = "", pivote = V(0, 0, 0), tono = C("#797A65") },
		{ n = "RiscoA_luz", de = "RiscoA", centro = V(0, 6.1875, -4.0825), luz = C("#17F2D4") },
		{ n = "RiscoB", de = "RiscoB", centro = V(0, 10.375, -0.875), junta = "RiscoB", padre = "", pivote = V(0, 0, 0), tono = C("#757863") },
		{ n = "RiscoB_luz", de = "RiscoB", centro = V(0.375, 4.1875, -5.02), luz = C("#17F2D4") },
		{ n = "RiscoC", de = "RiscoC", centro = V(0, 12.1875, -0.875), junta = "RiscoC", padre = "", pivote = V(0, 0, 0), tono = C("#7A7A66") },
		{ n = "RiscoC_luz", de = "RiscoC", centro = V(0.4375, 7, -3.395), luz = C("#17F2D4") },
		{ n = "RiscoCara", de = "RiscoCara", centro = V(0, 11.375, -0.3125), junta = "RiscoCara", padre = "", pivote = V(0, 0, 0), tono = C("#858063") },
		{ n = "RiscoCara_luz", de = "RiscoCara", centro = V(0, 12.25, -2.02), luz = C("#17F2D4") },
		{ n = "RiscoAlto", de = "RiscoAlto", centro = V(-0.3125, 17.625, -1.0625), junta = "RiscoAlto", padre = "", pivote = V(0, 0, 0), tono = C("#727462") },
		{ n = "RiscoAlto_luz", de = "RiscoAlto", centro = V(-0.0625, 21.8125, -2.8325), luz = C("#17F2D4") },
		{ n = "IslaA", de = "IslaA", centro = V(0.0625, 9.875, 0.125), junta = "IslaA", padre = "", pivote = V(0, 0, 0), tono = C("#758057") },
		{ n = "IslaA_luz", de = "IslaA", centro = V(5.25, 15.3125, -2.9375), luz = C("#17F2D4") },
		{ n = "IslaB", de = "IslaB", centro = V(0.3125, 5.375, 0.5625), junta = "IslaB", padre = "", pivote = V(0, 0, 0), tono = C("#727854") },
		{ n = "IslaB_luz", de = "IslaB", centro = V(-1.6875, 9.25, 0), luz = C("#17F2D4") },
		{ n = "PenascoA", de = "PenascoA", centro = V(0, 1.75, -0.125), junta = "PenascoA", padre = "", pivote = V(0, 0, 0), tono = C("#69814C") },
		{ n = "PenascoB", de = "PenascoB", centro = V(0, 1.125, -0.125), junta = "PenascoB", padre = "", pivote = V(0, 0, 0), tono = C("#6D8A4D") },
	},
}
