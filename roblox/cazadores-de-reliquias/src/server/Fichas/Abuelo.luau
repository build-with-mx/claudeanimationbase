-- Armado de Abuelo (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 99683ae6734ba359.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 5.4,
	pesa = 0.1,
	piezas = {
		{ n = "Head", de = "Head", centro = V(0, 4.8125, -0.0625), junta = "Head", padre = "UpperTorso", pivote = V(0, 3.5, 0), tono = C("#9E7266") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 2.875, 0), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.125, 0), tono = C("#9A5D54") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(0.6875, 3.4375, -1.1875), luz = C("#2BF0E0") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(0, 1.8125, 0), junta = "LowerTorso", padre = "", pivote = V(0, 1.75, 0), tono = C("#645039") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.375, 2.75, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1, 3.125, 0), tono = C("#904338") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.375, 2.75, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1, 3.125, 0), tono = C("#904338") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.375, 2.125, 0), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.375, 2.375, 0), tono = C("#B5AA8F") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.375, 2.125, 0), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.375, 2.375, 0), tono = C("#B5AA8F") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.375, 1.375, -0.125), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.375, 1.6875, 0), tono = C("#A56D4D") },
		{ n = "RightHand", de = "RightHand", centro = V(1.5, 1.25, -0.375), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.375, 1.6875, 0), tono = C("#9F6641") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.5625, 1.375, 0), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.5, 1.75, 0), tono = C("#6F6345") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.5625, 1.375, 0), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.5, 1.75, 0), tono = C("#6F6345") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.625, 0.75, 0), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.5, 1, 0), tono = C("#70583D") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.625, 0.75, 0), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.5, 1, 0), tono = C("#70583D") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.625, 0.375, -0.1875), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.5, 0.375, 0), tono = C("#704731") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.625, 0.375, -0.1875), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.5, 0.375, 0), tono = C("#704731") },
		{ n = "Barba", de = "Barba", centro = V(0, 2.6875, -1.0625), junta = "Barba", padre = "Head", pivote = V(0, 3.5, -1), tono = C("#D1D4D9"), cuelga = { punta = V(0, -1.75, 0), tope = 30, dura = 60, atras = false } },
	},
}
