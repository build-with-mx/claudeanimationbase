-- Armado de PoderRayo (lo escribe herramientas/modelos.py: no se edita a mano). Modelo af3802f2ba2430c3.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 31.506,
	pesa = 0.1,
	piezas = {
		{ n = "RayoA", de = "RayoA", centro = V(-0.75, 15.5, 0.25), junta = "RayoA", padre = "", pivote = V(0, 0, 0), luz = C("#FEFEFF") },
		{ n = "RayoA_luz", de = "RayoA", centro = V(-0.75, 15.5, 0.25), luz = C("#7F7F80") },
		{ n = "RayoB", de = "RayoB", centro = V(0.75, 15.5, -0.75), junta = "RayoB", padre = "", pivote = V(0, 0, 0), luz = C("#FEFEFF") },
		{ n = "RayoB_luz", de = "RayoB", centro = V(0.75, 15.5, -0.75), luz = C("#7F7F80") },
		{ n = "Centella", de = "Centella", centro = V(-0.42, -0, 0.21), junta = "Centella", padre = "", pivote = V(0, 0, 0), luz = C("#FEFEFF") },
		{ n = "Centella_luz", de = "Centella", centro = V(-0.42, 0, 0.21), luz = C("#7F7F80") },
		{ n = "Centella_luz2", de = "Centella", centro = V(-0.42, 0, 0.21), luz = C("#383839") },
		{ n = "NubeTrueno", de = "NubeTrueno", centro = V(0, 0, -0.375), junta = "NubeTrueno", padre = "", pivote = V(0, 0, 0), tono = C("#554B91") },
		{ n = "NubeTrueno_luz", de = "NubeTrueno", centro = V(1.3035, -2.4465, -0.384), luz = C("#E8E4FF") },
	},
}
