-- Armado de CriaGuerra (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 803fe544dab972bd.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 4.0015,
	pesa = 0.1,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 0.9375, 0), junta = "UpperTorso", padre = "", pivote = V(0, 0.625, 0), tono = C("#9B745A") },
		{ n = "Head", de = "Head", centro = V(0, 2.125, 0), junta = "Head", padre = "UpperTorso", pivote = V(0, 1, 0), tono = C("#8B6C55") },
		{ n = "Ojos", de = "Ojos", centro = V(0, 1.9375, -1), junta = "Ojos", padre = "Head", pivote = V(0, 1.9375, -1), luz = C("#FF6A14") },
		{ n = "Ojos_luz", de = "Ojos", centro = V(0.0625, 2, -1), luz = C("#FFE08A") },
		{ n = "Penacho", de = "Penacho", centro = V(-0, 3.3125, 0.375), junta = "Penacho", padre = "Head", pivote = V(0, 3.25, 0.125), tono = C("#A4261D"), cuelga = { punta = V(0, 0.875, 0.625), tope = 22, dura = 70, atras = false } },
		{ n = "RightUpperArm_luz", de = "RightUpperArm", centro = V(1.8125, 2, -0), luz = C("#FF6A14") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.6875, 1.5625, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.25, 1.125, 0), tono = C("#A79178") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.625, 0.9375, -0.3125), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.25, 1.125, 0), tono = C("#B07946") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.75, 0.375, -0.25), junta = "RightFoot", padre = "", pivote = V(0.625, 0.625, 0), tono = C("#755E68") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.75, 0.375, -0.25), junta = "LeftFoot", padre = "", pivote = V(-0.625, 0.625, 0), tono = C("#755E68") },
	},
}
