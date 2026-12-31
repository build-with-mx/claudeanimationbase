-- Armado de CriaFaraon (lo escribe herramientas/modelos.py: no se edita a mano). Modelo f1842188593b608a.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.8765,
	pesa = 0.1,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 0.875, 0), junta = "UpperTorso", padre = "", pivote = V(0, 0.875, 0), tono = C("#BBA886") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(0, 1.5, -0.5), luz = C("#4DFF5A") },
		{ n = "Head", de = "Head", centro = V(0, 2.4375, -0.125), junta = "Head", padre = "UpperTorso", pivote = V(0, 1.5, 0), tono = C("#A58073") },
		{ n = "Ojos_luz", de = "Ojos", centro = V(0, 2.1875, -0.9375), luz = C("#4DFF5A") },
		{ n = "Ojos", de = "Ojos", centro = V(0, 2.125, -0.9375), junta = "Ojos", padre = "Head", pivote = V(0, 2.125, -0.875), tono = C("#97AC99") },
		{ n = "Barba", de = "Barba", centro = V(-0, 1.125, -0.875), junta = "Barba", padre = "Head", pivote = V(0, 1.5, -0.875), tono = C("#B6A2A3"), cuelga = { punta = V(0, -0.75, 0), tope = 40, dura = 45, atras = false } },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.75, 1.6875, -0.1875), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.375, 1.5, 0), tono = C("#C7A87D") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.8125, 0.9375, -0.0625), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.375, 1.5, 0), tono = C("#CFAF74") },
		{ n = "Venda", de = "Venda", centro = V(0.4375, 0.5, 0.6875), junta = "Venda", padre = "UpperTorso", pivote = V(0.375, 1, 0.625), tono = C("#DFD1B1"), cuelga = { punta = V(0.125, -0.875, 0.125), tope = 50, dura = 35, atras = true } },
	},
}
