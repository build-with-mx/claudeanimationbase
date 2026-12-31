-- Armado de PoderTiempo (lo escribe herramientas/modelos.py: no se edita a mano). Modelo ed5dcba6afdfcc35.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 10.5015,
	pesa = 1.0,
	piezas = {
		{ n = "TortugaCuerpo", de = "TortugaCuerpo", centro = V(0, 5.25, -0.0625), junta = "TortugaCuerpo", padre = "", pivote = V(0, 0, 0), tono = C("#71678A") },
		{ n = "TortugaCabeza", de = "TortugaCabeza", centro = V(0, 1, -2.625), junta = "TortugaCabeza", padre = "", pivote = V(0, 0, 0), tono = C("#646CAF") },
		{ n = "TortugaCabeza_luz", de = "TortugaCabeza", centro = V(0, 1.4375, -4.6875), luz = C("#FFE2B0") },
		{ n = "TortugaPata", de = "TortugaPata", centro = V(0, -2.625, -0.4375), junta = "TortugaPata", padre = "", pivote = V(0, 0, 0), tono = C("#8C8DC8") },
		{ n = "ManecillaLarga", de = "ManecillaLarga", centro = V(0, 1.75, 0), junta = "ManecillaLarga", padre = "", pivote = V(0, 0, 0), tono = C("#FEE3D0") },
		{ n = "ManecillaLarga_luz", de = "ManecillaLarga", centro = V(0, 1.625, 0), luz = C("#FFE2B0") },
		{ n = "ManecillaCorta", de = "ManecillaCorta", centro = V(0, 1.0625, 0), junta = "ManecillaCorta", padre = "", pivote = V(0, 0, 0), tono = C("#FDDDC7") },
		{ n = "ManecillaCorta_luz", de = "ManecillaCorta", centro = V(0, 0.9375, 0), luz = C("#FFE2B0") },
		{ n = "RelojArena", de = "RelojArena", centro = V(0, 0, 0), junta = "RelojArena", padre = "", pivote = V(0, 0, 0), tono = C("#D9B5BB") },
		{ n = "RelojArena_luz", de = "RelojArena", centro = V(0, -0.9375, 0), luz = C("#FFB08C") },
		{ n = "Engrane", de = "Engrane", centro = V(0, -0, 0), junta = "Engrane", padre = "", pivote = V(0, 0, 0), tono = C("#E5BBA6") },
		{ n = "AgujaTiempo", de = "AgujaTiempo", centro = V(-0, 0, 0), junta = "AgujaTiempo", padre = "", pivote = V(0, 0, 0), tono = C("#F8D1BA") },
	},
}
