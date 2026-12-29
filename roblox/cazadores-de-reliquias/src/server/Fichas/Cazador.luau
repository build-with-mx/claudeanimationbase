-- Armado de Cazador (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 3cdf0a47dd7b57ca.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 6.3,
	piezas = {
		{ n = "Head", de = "Head", centro = V(0, 5.0625, 0.3125), junta = "Head", padre = "UpperTorso", pivote = V(0, 4.25, 0), tono = C("#5B6D69") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(-0.8125, 3.125, -1.0625), luz = C("#2BF0E0") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 3.4375, 0.125), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.625, 0), tono = C("#656F60") },
		{ n = "Espada", de = "Espada", centro = V(1.4007, 4.2866, 1.5625), junta = "Espada", padre = "UpperTorso", pivote = V(2, 5.5, 1.375), tono = C("#B0A179") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(0, 2.0625, -0.125), junta = "LowerTorso", padre = "", pivote = V(0, 2.25, 0), tono = C("#7D6D52") },
		{ n = "LowerTorso_luz", de = "LowerTorso", centro = V(0.75, 1.875, -1.1875), luz = C("#2BF0E0") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.75, 3.5, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.25, 3.875, 0), tono = C("#6B7763") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.75, 3.5, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.25, 3.875, 0), tono = C("#6B7763") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.8125, 2.625, 0), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.6875, 3, 0), tono = C("#785739") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.8125, 2.625, 0), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.6875, 3, 0), tono = C("#785739") },
		{ n = "RightHand", de = "RightHand", centro = V(1.8125, 1.875, -0.125), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.6875, 2.1875, 0), tono = C("#BD8B63") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.8125, 1.875, -0.125), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.6875, 2.1875, 0), tono = C("#BD8B63") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.6875, 1.75, 0), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.625, 2.25, 0), tono = C("#514033") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.6875, 1.75, 0), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.625, 2.25, 0), tono = C("#514033") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.6875, 0.875, 0), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.625, 1.25, 0), tono = C("#704D2D") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.6875, 0.875, 0), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.625, 1.25, 0), tono = C("#704D2D") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.6875, 0.3125, -0.25), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.625, 0.375, 0), tono = C("#5B3B25") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.6875, 0.3125, -0.25), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.625, 0.375, 0), tono = C("#5B3B25") },
		{ n = "Capa", de = "Capa", centro = V(0, 3, 0.875), junta = "Capa", padre = "UpperTorso", pivote = V(0, 3.5, 0.875), tono = C("#125B5F"), cuelga = { punta = V(0, -1.125, 0), tope = 22, dura = 90, atras = true } },
		{ n = "Capa2", de = "Capa2", centro = V(0, 1.6875, 0.875), junta = "Capa2", padre = "Capa", pivote = V(0, 2.5, 0.875), tono = C("#5D715D"), cuelga = { punta = V(0, -1.625, 0), tope = 30, dura = 70, atras = true } },
	},
}
