-- Armado de Suelos (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 6b3d6eefc5b0e90b.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 0.275,
	pesa = 2.1,
	piezas = {
		{ n = "SueloF", de = "SueloF", centro = V(0, 0.125, -0.5), junta = "SueloF", padre = "", pivote = V(0, 0, 0), tono = C("#75627B") },
		{ n = "SueloF_luz", de = "SueloF", centro = V(-1, 0.275, -0.75), luz = C("#B23A14") },
		{ n = "SueloG", de = "SueloG", centro = V(-0, 0.0475, 3.5), junta = "SueloG", padre = "", pivote = V(0, 0, 0), tono = C("#9C8459") },
		{ n = "SueloG_luz", de = "SueloG", centro = V(0, 0.13, 4.125), luz = C("#22E6D2") },
		{ n = "SueloG_luz2", de = "SueloG", centro = V(0, 0.13, 0), luz = C("#FFC64A") },
		{ n = "SueloG_luz3", de = "SueloG", centro = V(0, 0.13, 0), luz = C("#FFF0B4") },
	},
}
