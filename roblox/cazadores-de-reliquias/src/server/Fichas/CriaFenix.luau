-- Armado de CriaFenix (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 79002fac258c373d.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 4.2515,
	pesa = 0.1,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 0.875, 0.0625), junta = "UpperTorso", padre = "", pivote = V(0, 0.375, 0), tono = C("#4E413F") },
		{ n = "Head", de = "Head", centro = V(0, 2.25, -0.1875), junta = "Head", padre = "UpperTorso", pivote = V(0, 1.5, 0), tono = C("#A5391E") },
		{ n = "Ojos", de = "Ojos", centro = V(-0.125, 2.0625, -1), junta = "Ojos", padre = "Head", pivote = V(0, 2.0625, -1), tono = C("#696155") },
		{ n = "Quijada", de = "Quijada", centro = V(-0, 1.75, -1.0625), junta = "Quijada", padre = "Head", pivote = V(0, 1.8125, -1), tono = C("#956017") },
		{ n = "Copete", de = "Copete", centro = V(0, 3.5, 0.3125), junta = "Copete", padre = "Head", pivote = V(0, 3.125, 0.125), tono = C("#CD6324"), cuelga = { punta = V(0, 1, 0.375), tope = 30, dura = 55, atras = false } },
		{ n = "Copete_luz", de = "Copete", centro = V(0.0625, 4.0625, 0.5), luz = C("#FF7A14") },
		{ n = "AlaD", de = "AlaD", centro = V(1.3125, 1.1875, 0.0625), junta = "AlaD", padre = "UpperTorso", pivote = V(0.75, 1.5, 0.125), tono = C("#D1652A") },
		{ n = "AlaI", de = "AlaI", centro = V(-1.3125, 1.1875, 0.0625), junta = "AlaI", padre = "UpperTorso", pivote = V(-0.75, 1.5, 0.125), tono = C("#D1652A") },
		{ n = "Cola1", de = "Cola1", centro = V(0, 1.5625, 1.25), junta = "Cola1", padre = "UpperTorso", pivote = V(0, 0.875, 0.625), tono = C("#E58536") },
		{ n = "Cola1_luz", de = "Cola1", centro = V(0, 2, 1.5625), luz = C("#FF7A14") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.5625, 0.25, -0.375), junta = "RightFoot", padre = "", pivote = V(0.5, 0.375, 0), tono = C("#B07A26") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.5625, 0.25, -0.375), junta = "LeftFoot", padre = "", pivote = V(-0.5, 0.375, 0), tono = C("#B07A26") },
	},
}
