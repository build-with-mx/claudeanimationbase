-- Armado de CriaPiedra (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 5c39f03b51a6a6eb.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 4.2515,
	pesa = 0.1,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 2, 0), junta = "UpperTorso", padre = "", pivote = V(0, 0.5, 0), tono = C("#AF8F4D") },
		{ n = "UpperTorso_luz", de = "UpperTorso", centro = V(0, 1.875, -0.0625), luz = C("#17F2D4") },
		{ n = "Ojos_luz", de = "Ojos", centro = V(0, 1.75, -1.25), luz = C("#FFB52E") },
		{ n = "Ojos", de = "Ojos", centro = V(0.0625, 1.8125, -1.25), junta = "Ojos", padre = "UpperTorso", pivote = V(0, 1.75, -1.25), tono = C("#8E6E47") },
		{ n = "RightUpperArm_luz", de = "RightUpperArm", centro = V(2.25, 0.75, 0), luz = C("#17F2D4") },
		{ n = "RightUpperArm", de = "RightUpperArm", centro = V(1.875, 1, 0), junta = "RightUpperArm", padre = "UpperTorso", pivote = V(1.5, 1.5, 0), tono = C("#C29C58") },
		{ n = "LeftUpperArm_luz", de = "LeftUpperArm", centro = V(-2.25, 0.75, 0), luz = C("#17F2D4") },
		{ n = "LeftUpperArm", de = "LeftUpperArm", centro = V(-1.875, 1, 0), junta = "LeftUpperArm", padre = "UpperTorso", pivote = V(-1.5, 1.5, 0), tono = C("#C29C58") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.8125, 0.3125, -0.6875), junta = "RightFoot", padre = "", pivote = V(0.8125, 0.5, 0), tono = C("#BF9B60") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.8125, 0.3125, -0.6875), junta = "LeftFoot", padre = "", pivote = V(-0.8125, 0.5, 0), tono = C("#BF9B60") },
		{ n = "Brote", de = "Brote", centro = V(0.0625, 3.8125, -0), junta = "Brote", padre = "UpperTorso", pivote = V(0, 3.5, 0), tono = C("#8AAD41"), cuelga = { punta = V(0, 0.875, 0), tope = 40, dura = 45, atras = false } },
	},
}
