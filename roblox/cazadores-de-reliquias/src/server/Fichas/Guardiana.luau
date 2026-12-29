-- Armado de Guardiana (lo escribe herramientas/modelos.py: no se edita a mano). Modelo b0e4470a4d7e08e2.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 5.5,
	pesa = 0.2,
	piezas = {
		{ n = "Head", de = "Head", centro = V(0, 4.75, 0.25), junta = "Head", padre = "UpperTorso", pivote = V(0, 3.625, 0), tono = C("#9C9193") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 2.875, 0.1875), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.25, 0), tono = C("#826469") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(0, 3.375, -1.1875), luz = C("#2BF0E0") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(0, 1.8125, -0.0625), junta = "LowerTorso", padre = "", pivote = V(0, 1.875, 0), tono = C("#9E7854") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.3125, 3, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1, 3.375, 0), tono = C("#5E3C8E") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.3125, 3, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1, 3.375, 0), tono = C("#5E3C8E") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.375, 2.3125, 0), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.375, 2.625, 0), tono = C("#704B74") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.375, 2.3125, 0), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.375, 2.625, 0), tono = C("#704B74") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.375, 1.625, -0.125), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.375, 1.9375, 0), tono = C("#B7855D") },
		{ n = "RightHand", de = "RightHand", centro = V(1.6875, 3.3125, -0.125), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.375, 1.9375, 0), tono = C("#B38957") },
		{ n = "RightHand_luz", de = "RightHand", centro = V(2, 6.3125, -0.125), luz = C("#B46CFF") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.5625, 1.4375, -0.0625), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.5, 1.875, 0), tono = C("#5A3C87") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.5625, 1.4375, -0.0625), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.5, 1.875, 0), tono = C("#5A3C87") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.625, 0.8125, 0), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.5, 1.0625, 0), tono = C("#876667") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.625, 0.8125, 0), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.5, 1.0625, 0), tono = C("#876667") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.5625, 0.3125, -0.125), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.5, 0.375, 0), tono = C("#2D1B4B") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.5625, 0.3125, -0.125), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.5, 0.375, 0), tono = C("#2D1B4B") },
		{ n = "Trenza", de = "Trenza", centro = V(-1.25, 2.875, -1.25), junta = "Trenza", padre = "Head", pivote = V(-1.1875, 3.875, -1.125), tono = C("#B1B1B9"), cuelga = { punta = V(0, -1.875, -0.125), tope = 35, dura = 55, atras = false } },
		{ n = "Cristales", de = "Cristales", centro = V(0, 7.0625, -0.4375), junta = "Cristales", padre = "UpperTorso", pivote = V(0, 7, 0), luz = C("#B46CFF"), flota = { eje = V(0, 1, 0), gira = 1.1, sube = 0.125, fase = 0 } },
	},
}
