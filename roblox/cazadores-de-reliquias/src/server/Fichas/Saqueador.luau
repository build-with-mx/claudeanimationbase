-- Armado de Saqueador (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 42247d3ada2837fc.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 6,
	pesa = 0.4,
	piezas = {
		{ n = "Head", de = "Head", centro = V(-0.1875, 5.3125, 0.25), junta = "Head", padre = "UpperTorso", pivote = V(0, 4.125, 0), tono = C("#8E3B23") },
		{ n = "Head_luz", de = "Head", centro = V(0, 5.25, -0.4375), luz = C("#FFD23A") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(-0.25, 3.9375, 0.5625), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.5, 0), tono = C("#8D6C3F") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(-0.3117, 4.875, 0.3133), luz = C("#17F2D4") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(-0.125, 2.0625, -0.0625), junta = "LowerTorso", padre = "", pivote = V(0, 2.125, 0), tono = C("#8C5C40") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.625, 3.375, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.125, 3.75, 0), tono = C("#B09770") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.625, 3.375, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.125, 3.75, 0), tono = C("#B09770") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.625, 2.625, 0), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.625, 2.9375, 0), tono = C("#573E23") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.625, 2.625, 0), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.625, 2.9375, 0), tono = C("#573E23") },
		{ n = "RightHand", de = "RightHand", centro = V(1.75, 1.75, -0.1875), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.625, 2.125, 0), tono = C("#725336") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.75, 1.75, -0.1875), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.625, 2.125, 0), tono = C("#725336") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.6875, 1.625, 0), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.5625, 2.125, 0), tono = C("#A0845E") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.6875, 1.625, 0), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.5625, 2.125, 0), tono = C("#A0845E") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.625, 0.875, 0), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.5625, 1.1875, 0), tono = C("#816747") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.625, 0.875, 0), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.5625, 1.1875, 0), tono = C("#816747") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.5625, 0.5625, -0.5625), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.5625, 0.375, 0), tono = C("#81552F") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.5625, 0.5625, -0.5625), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.5625, 0.375, 0), tono = C("#81552F") },
		{ n = "Arma", de = "Arma", centro = V(1.625, 2.0625, -1.75), junta = "Arma", padre = "RightHand", pivote = V(1.625, 1.8062, 0), tono = C("#B7A897") },
		{ n = "BufandaA", de = "BufandaA", centro = V(-1.4375, 3.5625, 1), junta = "BufandaA", padre = "Head", pivote = V(-1.375, 4.375, 1), tono = C("#BA2816"), cuelga = { punta = V(0, -1.625, 0.0625), tope = 60, dura = 45, atras = true } },
		{ n = "BufandaA2", de = "BufandaA2", centro = V(-1.4375, 2, 1), junta = "BufandaA2", padre = "BufandaA", pivote = V(-1.4375, 2.875, 1), tono = C("#BC583D"), cuelga = { punta = V(0, -1.625, 0.0625), tope = 55, dura = 35, atras = false } },
		{ n = "BufandaB", de = "BufandaB", centro = V(-0.6875, 3.3125, 1.25), junta = "BufandaB", padre = "Head", pivote = V(-0.75, 4.375, 1.25), tono = C("#B52817"), cuelga = { punta = V(0, -2.125, 0.125), tope = 65, dura = 38, atras = true } },
	},
}
