-- Armado de Maestra (lo escribe herramientas/modelos.py: no se edita a mano). Modelo d9771cf3e10066fb.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 5.9,
	piezas = {
		{ n = "Head", de = "Head", centro = V(0, 4.9375, 0.25), junta = "Head", padre = "UpperTorso", pivote = V(0, 4, 0), tono = C("#443430") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0.1875, 3.3125, 0.0625), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.5, 0), tono = C("#7E6745") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(-0.5625, 3.3125, -1.0625), luz = C("#2BF0E0") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(0, 2.0625, -0.0625), junta = "LowerTorso", padre = "", pivote = V(0, 2.125, 0), tono = C("#515B34") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.5, 3.25, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.125, 3.625, 0), tono = C("#705B49") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.5, 3.25, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.125, 3.625, 0), tono = C("#705B49") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.5, 2.4375, 0), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.5, 2.8125, 0), tono = C("#846042") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.5, 2.4375, 0), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.5, 2.8125, 0), tono = C("#846042") },
		{ n = "RightHand", de = "RightHand", centro = V(1.5, 1.625, -0.125), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.5, 2.0625, 0), tono = C("#8C7864") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.5, 1.625, -0.125), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.5, 2.0625, 0), tono = C("#8C7864") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.5625, 1.6875, 0), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.5625, 2.125, 0), tono = C("#493A2E") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.5625, 1.6875, 0), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.5625, 2.125, 0), tono = C("#493A2E") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.625, 0.875, -0.0625), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.5625, 1.1875, 0), tono = C("#775234") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.625, 0.875, -0.0625), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.5625, 1.1875, 0), tono = C("#775234") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.625, 0.3125, -0.1875), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.5625, 0.375, 0), tono = C("#714C33") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.625, 0.3125, -0.1875), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.5625, 0.375, 0), tono = C("#714C33") },
		{ n = "Faja", de = "Faja", centro = V(-1.1875, 1.6875, -0.1875), junta = "Faja", padre = "LowerTorso", pivote = V(-1.1875, 2.5, -0.1875), tono = C("#749A53"), cuelga = { punta = V(0, -1.5, 0), tope = 45, dura = 45, atras = false } },
	},
}
