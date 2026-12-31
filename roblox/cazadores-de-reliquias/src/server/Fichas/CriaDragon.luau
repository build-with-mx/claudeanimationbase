-- Armado de CriaDragon (lo escribe herramientas/modelos.py: no se edita a mano). Modelo e36a423c1aac0967.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 4.2515,
	pesa = 0.1,
	piezas = {
		{ n = "UpperTorso", de = "UpperTorso", centro = V(0, 1.0625, 0.1875), junta = "UpperTorso", padre = "", pivote = V(0, 0.5, 0), tono = C("#3E5F5F") },
		{ n = "Head", de = "Head", centro = V(0, 2.875, -0.3125), junta = "Head", padre = "UpperTorso", pivote = V(0, 1.625, -0.125), tono = C("#507E67") },
		{ n = "Ojos_luz", de = "Ojos", centro = V(0, 2.5, -1.4375), luz = C("#B45CFF") },
		{ n = "Ojos", de = "Ojos", centro = V(0, 2.5, -1.4375), junta = "Ojos", padre = "Head", pivote = V(0, 2.5, -1.375), tono = C("#ACA2B9") },
		{ n = "Quijada", de = "Quijada", centro = V(0, 1.815, -1.5625), junta = "Quijada", padre = "Head", pivote = V(0, 1.875, -1.125), tono = C("#C0A5DE") },
		{ n = "BigoteD", de = "BigoteD", centro = V(1, 1.625, -1.5625), junta = "BigoteD", padre = "Head", pivote = V(0.5, 1.875, -1.5), tono = C("#F3CE78"), cuelga = { punta = V(0.875, -0.75, 0), tope = 35, dura = 45, atras = false } },
		{ n = "BigoteI", de = "BigoteI", centro = V(-1, 1.625, -1.5625), junta = "BigoteI", padre = "Head", pivote = V(-0.5, 1.875, -1.5), tono = C("#F3CE78"), cuelga = { punta = V(-0.875, -0.75, 0), tope = 35, dura = 45, atras = false } },
		{ n = "AlaD", de = "AlaD", centro = V(2.0625, 2.4375, 1.3125), junta = "AlaD", padre = "UpperTorso", pivote = V(0.75, 1.75, 1.25), tono = C("#8C8178") },
		{ n = "AlaI", de = "AlaI", centro = V(-2.0625, 2.4375, 1.3125), junta = "AlaI", padre = "UpperTorso", pivote = V(-0.75, 1.75, 1.25), tono = C("#8C8178") },
		{ n = "RightFoot", de = "RightFoot", centro = V(0.5, 0.375, -0.3125), junta = "RightFoot", padre = "UpperTorso", pivote = V(0.5, 0.625, 0), tono = C("#668E63") },
		{ n = "LeftFoot", de = "LeftFoot", centro = V(-0.5, 0.375, -0.3125), junta = "LeftFoot", padre = "UpperTorso", pivote = V(-0.5, 0.625, 0), tono = C("#668E63") },
		{ n = "Cola1", de = "Cola1", centro = V(-0, 1, 1.375), junta = "Cola1", padre = "UpperTorso", pivote = V(0, 0.875, 1.125), tono = C("#357B5E") },
		{ n = "Cola2", de = "Cola2", centro = V(-0, 1.19, 2.125), junta = "Cola2", padre = "Cola1", pivote = V(0, 1, 1.75), tono = C("#3C8466") },
		{ n = "Cola3", de = "Cola3", centro = V(0, 1.38, 3), junta = "Cola3", padre = "Cola2", pivote = V(0, 1.25, 2.5), tono = C("#ADBA7E") },
	},
}
