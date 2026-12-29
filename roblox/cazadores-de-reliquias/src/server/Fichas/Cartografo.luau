-- Armado de Cartografo (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 86df549c4c3ea214.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 6.2,
	pesa = 0.1,
	piezas = {
		{ n = "Head", de = "Head", centro = V(0.0625, 5.375, 0.0625), junta = "Head", padre = "UpperTorso", pivote = V(0, 4.25, 0), tono = C("#966539") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0.25, 3.875, 0.5), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.75, 0), tono = C("#8F7254") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(-0.5625, 3.5625, -0.9375), luz = C("#2BF0E0") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(0.0625, 2.25, -0.125), junta = "LowerTorso", padre = "", pivote = V(0, 2.375, 0), tono = C("#978160") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.1875, 3.4375, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(0.875, 3.875, 0), tono = C("#A29677") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.1875, 3.4375, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-0.875, 3.875, 0), tono = C("#A29677") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.25, 2.6875, 0.0625), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.25, 3, 0), tono = C("#9F8063") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.25, 2.6875, 0.0625), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.25, 3, 0), tono = C("#9F8063") },
		{ n = "RightHand", de = "RightHand", centro = V(1.25, 1.875, -0.125), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.25, 2.1875, 0), tono = C("#BD8C64") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.25, 2.125, -0.75), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.25, 2.1875, 0), tono = C("#C0A07A") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.5, 1.8125, -0.0625), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.4375, 2.375, 0), tono = C("#5A525F") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.5, 1.8125, -0.0625), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.4375, 2.375, 0), tono = C("#5A525F") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.5625, 0.875, -0.0625), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.4375, 1.3125, 0), tono = C("#706155") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.5625, 0.875, -0.0625), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.4375, 1.3125, 0), tono = C("#706155") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.625, 0.3125, -0.1875), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.4375, 0.375, 0), tono = C("#5D422D") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.625, 0.3125, -0.1875), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.4375, 0.375, 0), tono = C("#5D422D") },
		{ n = "Bufanda", de = "Bufanda", centro = V(-0.5, 3.3125, 0.875), junta = "Bufanda", padre = "UpperTorso", pivote = V(-0.5, 4.25, 0.875), tono = C("#CE8264"), cuelga = { punta = V(0, -1.875, 0.125), tope = 50, dura = 45, atras = true } },
	},
}
