-- Armado de PoderSegador (lo escribe herramientas/modelos.py: no se edita a mano). Modelo c71be5873545f429.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 24.004,
	pesa = 0.3,
	piezas = {
		{ n = "Segador_luz", de = "Segador", centro = V(0.3333, 8.6667, 0), luz = C("#FF4AE8") },
		{ n = "Segador", de = "Segador", centro = V(0, 12, 1.3333), junta = "Segador", padre = "", pivote = V(0, 0, 0), tono = C("#47225C") },
		{ n = "SegadorBrazo", de = "SegadorBrazo", centro = V(0, -0.8333, -4), junta = "SegadorBrazo", padre = "", pivote = V(0, 0, 0), tono = C("#816778") },
		{ n = "SegadorBrazo_luz", de = "SegadorBrazo", centro = V(0, -3.8333, -4), luz = C("#FF4AE8") },
		{ n = "LunaNegra", de = "LunaNegra", centro = V(-1, 0, -0), junta = "LunaNegra", padre = "", pivote = V(0, 0, 0), tono = C("#57497F") },
		{ n = "LunaNegra_luz", de = "LunaNegra", centro = V(1.3333, 0.3333, -0), luz = C("#F2E8FF") },
	},
}
