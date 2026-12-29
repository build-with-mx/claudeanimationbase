-- Armado de Mercader (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 526682f232d2300f.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 5.6,
	pesa = 0.2,
	piezas = {
		{ n = "Head", de = "Head", centro = V(0, 5.125, 0), junta = "Head", padre = "UpperTorso", pivote = V(0, 3.625, 0), tono = C("#765975") },
		{ n = "Head_luz", de = "Head", centro = V(0.625, 5.625, -1.3125), luz = C("#2BF0E0") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 3.9375, 0.625), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.125, 0), tono = C("#826C69") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(0, 1.8125, -0.1875), junta = "LowerTorso", padre = "", pivote = V(0, 1.75, 0), tono = C("#8C3F20") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.6875, 2.9375, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.25, 3.25, 0), tono = C("#CBBA98") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.6875, 2.9375, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.25, 3.25, 0), tono = C("#CBBA98") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.6875, 2.1875, 0), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.6875, 2.5, 0), tono = C("#B2A291") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.6875, 2.1875, 0), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.6875, 2.5, 0), tono = C("#B2A291") },
		{ n = "RightHand", de = "RightHand", centro = V(1.75, 1.375, -0.125), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.6875, 1.8125, 0), tono = C("#D8A68B") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.75, 1.375, -0.125), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.6875, 1.8125, 0), tono = C("#D8A68B") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.6875, 1.375, 0), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.625, 1.75, 0), tono = C("#A67A42") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.6875, 1.375, 0), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.625, 1.75, 0), tono = C("#A67A42") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.6875, 0.75, 0), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.625, 1, 0), tono = C("#845D34") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.6875, 0.75, 0), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.625, 1, 0), tono = C("#845D34") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.75, 0.3125, -0.1875), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.625, 0.375, 0), tono = C("#5C3C2A") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.75, 0.3125, -0.1875), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.625, 0.375, 0), tono = C("#5C3C2A") },
		{ n = "Sarten", de = "Sarten", centro = V(2, 3, 1.5), junta = "Sarten", padre = "UpperTorso", pivote = V(1.875, 4.125, 1.5), tono = C("#56555B"), cuelga = { punta = V(0, -2.125, 0), tope = 40, dura = 50, atras = false } },
		{ n = "Farol", de = "Farol", centro = V(-1.8125, 3, 1.4375), junta = "Farol", padre = "UpperTorso", pivote = V(-1.8125, 4, 1.4375), tono = C("#DAB457"), cuelga = { punta = V(0, -1.875, 0), tope = 45, dura = 40, atras = false } },
		{ n = "Farol_luz", de = "Farol", centro = V(-1.8125, 2.6875, 1.4375), luz = C("#FFD35A") },
	},
}
