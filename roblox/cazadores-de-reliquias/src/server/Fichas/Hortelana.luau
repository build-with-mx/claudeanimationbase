-- Armado de Hortelana (lo escribe herramientas/modelos.py: no se edita a mano). Modelo cc8c2c40883de9bf.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 5.6,
	pesa = 0.1,
	piezas = {
		{ n = "Head", de = "Head", centro = V(0, 4.75, 0), junta = "Head", padre = "UpperTorso", pivote = V(0, 3.75, 0), tono = C("#AC814A") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 3.0625, -0.1875), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.375, 0), tono = C("#7A8042") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(-0.5625, 3.6875, -0.875), luz = C("#2BF0E0") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(0.1875, 2.1875, 0), junta = "LowerTorso", padre = "", pivote = V(0, 2, 0), tono = C("#5D7841") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.375, 3.0625, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1, 3.375, 0), tono = C("#AF854A") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.375, 3.0625, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1, 3.375, 0), tono = C("#AF854A") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.375, 2.3125, 0), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.375, 2.625, 0), tono = C("#C09977") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.375, 2.3125, 0), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.375, 2.625, 0), tono = C("#C09977") },
		{ n = "RightHand", de = "RightHand", centro = V(1.375, 1.625, -0.125), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.375, 1.9375, 0), tono = C("#534029") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.375, 1.625, -0.125), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.375, 1.9375, 0), tono = C("#534029") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.625, 1.5625, 0), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.5, 2, 0), tono = C("#4E7E40") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.625, 1.5625, 0), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.5, 2, 0), tono = C("#4E7E40") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.6875, 0.8125, 0), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.5, 1.125, 0), tono = C("#5D6E3B") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.6875, 0.8125, 0), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.5, 1.125, 0), tono = C("#5D6E3B") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.625, 0.375, -0.1875), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.5, 0.375, 0), tono = C("#4C3B27") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.625, 0.375, -0.1875), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.5, 0.375, 0), tono = C("#4C3B27") },
		{ n = "Arma", de = "Arma", centro = V(1.5, 1.25, -1), junta = "Arma", padre = "RightHand", pivote = V(1.375, 1.6375, 0), tono = C("#758B90") },
	},
}
