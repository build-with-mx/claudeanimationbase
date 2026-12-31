-- Armado de Armas6 (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 73ebf9289f05e089.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.2515,
	pesa = 0.1,
	piezas = {
		{ n = "Serpiente", de = "Serpiente", centro = V(0, 0.125, -3.5625), junta = "Serpiente", padre = "", pivote = V(0, 0, 0), tono = C("#919A7E") },
		{ n = "Serpiente_luz", de = "Serpiente", centro = V(-0, 0.125, -6), luz = C("#30E0FF") },
		{ n = "Serpiente_luz2", de = "Serpiente", centro = V(-0, 0, 2), luz = C("#FFD040") },
		{ n = "SerpienteDespierta", de = "SerpienteDespierta", centro = V(-0, 2.125, 0.125), junta = "SerpienteDespierta", padre = "", pivote = V(0, 0, 0), tono = C("#A99188") },
		{ n = "SerpienteDespierta_luz", de = "SerpienteDespierta", centro = V(-0, 0, -6), luz = C("#30E0FF") },
		{ n = "GemaSerpiente", de = "GemaSerpiente", centro = V(0, 0, 0), junta = "GemaSerpiente", padre = "", pivote = V(0, 0, 0), tono = C("#699083") },
		{ n = "GemaSerpiente_luz2", de = "GemaSerpiente", centro = V(0, 0.4375, -0.625), luz = C("#FFD040") },
	},
}
