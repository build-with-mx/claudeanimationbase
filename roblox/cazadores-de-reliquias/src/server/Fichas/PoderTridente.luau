-- Armado de PoderTridente (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 7a2b9f092d565c99.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 11.1265,
	pesa = 0.7,
	piezas = {
		{ n = "CaballoMar", de = "CaballoMar", centro = V(0, 5.5625, 0.125), junta = "CaballoMar", padre = "", pivote = V(0, 0, 0), tono = C("#ABBDD0") },
		{ n = "CaballoMar_luz", de = "CaballoMar", centro = V(0, 8.1875, -4.0625), luz = C("#B8F0FF") },
		{ n = "CaballoPata", de = "CaballoPata", centro = V(0, -1.5, 0), junta = "CaballoPata", padre = "", pivote = V(0, 0, 0), tono = C("#E6EEFA") },
		{ n = "CaballoCasco", de = "CaballoCasco", centro = V(0, -1.5, 0.0625), junta = "CaballoCasco", padre = "", pivote = V(0, 0, 0), tono = C("#D3D7E0") },
		{ n = "TridenteGrande", de = "TridenteGrande", centro = V(0, 0, 8), junta = "TridenteGrande", padre = "", pivote = V(0, 0, 0), tono = C("#DDDDEC") },
		{ n = "TridenteGrande_luz", de = "TridenteGrande", centro = V(0, 0, 3.625), luz = C("#B8F0FF") },
		{ n = "CoralAlto", de = "CoralAlto", centro = V(0, 2.5, 0.125), junta = "CoralAlto", padre = "", pivote = V(0, 0, 0), tono = C("#E08D84") },
		{ n = "CoralBajo", de = "CoralBajo", centro = V(0, 1.1875, -0.0625), junta = "CoralBajo", padre = "", pivote = V(0, 0, 0), tono = C("#DA7E77") },
		{ n = "Perla", de = "Perla", centro = V(0, 0, 0), junta = "Perla", padre = "", pivote = V(0, 0, 0), tono = C("#E6DBE8") },
	},
}
