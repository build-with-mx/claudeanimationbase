-- Armado de Herrera (lo escribe herramientas/modelos.py: no se edita a mano). Modelo c1a36d0cd995f2c3.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 6.1,
	piezas = {
		{ n = "Head", de = "Head", centro = V(0, 5.25, 0.0625), junta = "Head", padre = "UpperTorso", pivote = V(0, 3.875, 0), tono = C("#8C5A38") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(-0.6875, 3.3125, -1.1875), luz = C("#2BF0E0") },
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 3.125, -0.0625), junta = "UpperTorso", padre = "LowerTorso", pivote = V(0, 2.375, 0), tono = C("#A48B6C") },
		{ n = "LowerTorso", de = "LowerTorso", centro = V(0, 1.9375, -0.25), junta = "LowerTorso", padre = "", pivote = V(0, 2, 0), tono = C("#665548") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.75, 3.25, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.25, 3.5, 0), tono = C("#AB9073") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.75, 3.25, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.25, 3.5, 0), tono = C("#AB9073") },
		{ n = "RightLowerArm", de = "RightLowerArm", centro = V(1.8125, 2.3125, 0), junta = "RightLowerArm", padre = "RightUpperArm", pivote = V(1.6875, 2.6875, 0), tono = C("#80593B") },
		{ n = "LeftLowerArm", de = "LeftLowerArm", centro = V(-1.8125, 2.3125, 0), junta = "LeftLowerArm", padre = "LeftUpperArm", pivote = V(-1.6875, 2.6875, 0), tono = C("#80593B") },
		{ n = "RightHand", de = "RightHand", centro = V(1.75, 1.5, -0.125), junta = "RightHand", padre = "RightLowerArm", pivote = V(1.6875, 1.9375, 0), tono = C("#574335") },
		{ n = "LeftHand", de = "LeftHand", centro = V(-1.75, 1.5, -0.125), junta = "LeftHand", padre = "LeftLowerArm", pivote = V(-1.6875, 1.9375, 0), tono = C("#574335") },
		{ n = "RightUpperLeg", de = "RightUpperLeg", centro = V(0.6875, 1.5625, -0.0625), junta = "RightUpperLeg", padre = "LowerTorso", pivote = V(0.625, 2, 0), tono = C("#414049") },
		{ n = "LeftUpperLeg", de = "LeftUpperLeg", centro = V(-0.6875, 1.5625, -0.0625), junta = "LeftUpperLeg", padre = "LowerTorso", pivote = V(-0.625, 2, 0), tono = C("#414049") },
		{ n = "RightLowerLeg", de = "RightLowerLeg", centro = V(0.6875, 0.75, -0.125), junta = "RightLowerLeg", padre = "RightUpperLeg", pivote = V(0.625, 1.125, 0), tono = C("#53443A") },
		{ n = "LeftLowerLeg", de = "LeftLowerLeg", centro = V(-0.6875, 0.75, -0.125), junta = "LeftLowerLeg", padre = "LeftUpperLeg", pivote = V(-0.625, 1.125, 0), tono = C("#53443A") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.6875, 0.3125, -0.3125), junta = "RightFoot", padre = "RightLowerLeg", pivote = V(0.625, 0.375, 0), tono = C("#3A383B") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.6875, 0.3125, -0.3125), junta = "LeftFoot", padre = "LeftLowerLeg", pivote = V(-0.625, 0.375, 0), tono = C("#3A383B") },
		{ n = "Arma", de = "Arma", centro = V(1.6875, 1.6875, -1), junta = "Arma", padre = "RightHand", pivote = V(1.6875, 1.6375, 0), tono = C("#9F8568") },
		{ n = "Arma_luz", de = "Arma", centro = V(1.6875, 0.8125, -2.8125), luz = C("#FF7A1E") },
		{ n = "Paliacate", de = "Paliacate", centro = V(0.75, 4.8125, 1.5625), junta = "Paliacate", padre = "Head", pivote = V(0.75, 5.5, 1.375), tono = C("#ED8E3C"), cuelga = { punta = V(0, -1.25, 0.125), tope = 55, dura = 45, atras = true } },
	},
}
