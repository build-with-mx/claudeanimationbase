-- Armado de PoderAlas (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 080cb2d99ee00b7e.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 14.004,
	pesa = 0.3,
	piezas = {
		{ n = "HalconCuerpo", de = "HalconCuerpo", centro = V(0, 0, 0.25), junta = "HalconCuerpo", padre = "", pivote = V(0, 0, 0), tono = C("#99AB96") },
		{ n = "HalconCuerpo_luz", de = "HalconCuerpo", centro = V(0, 0.75, -3.5), luz = C("#FFF2A0") },
		{ n = "HalconAlaD", de = "HalconAlaD", centro = V(5.75, 0.5, 3.25), junta = "HalconAlaD", padre = "", pivote = V(0, 0, 0), tono = C("#A8AE8C") },
		{ n = "HalconAlaD_luz", de = "HalconAlaD", centro = V(9.25, 0.7485, 3.75), luz = C("#FFF2A0") },
		{ n = "HalconAlaI", de = "HalconAlaI", centro = V(-5.75, 0.5, 3.25), junta = "HalconAlaI", padre = "", pivote = V(0, 0, 0), tono = C("#A8AE8C") },
		{ n = "HalconAlaI_luz", de = "HalconAlaI", centro = V(-9.25, 0.7485, 3.75), luz = C("#FFF2A0") },
		{ n = "AveCuerpo_luz", de = "AveCuerpo", centro = V(0, 1, 1.75), luz = C("#FFE66A") },
		{ n = "AveCuerpo", de = "AveCuerpo", centro = V(0, 0.5, 0.375), junta = "AveCuerpo", padre = "", pivote = V(0, 0, 0), tono = C("#E58E34") },
		{ n = "AveAlaD", de = "AveAlaD", centro = V(6, 0.5, 4), junta = "AveAlaD", padre = "", pivote = V(0, 0, 0), tono = C("#E7913F") },
		{ n = "AveAlaD_luz", de = "AveAlaD", centro = V(5.875, 0.5, -0.125), luz = C("#FFE66A") },
		{ n = "AveAlaI", de = "AveAlaI", centro = V(-6, 0.5, 4), junta = "AveAlaI", padre = "", pivote = V(0, 0, 0), tono = C("#E7913F") },
		{ n = "AveAlaI_luz", de = "AveAlaI", centro = V(-5.875, 0.5, -0.125), luz = C("#FFE66A") },
		{ n = "AlaLuzD", de = "AlaLuzD", centro = V(4.3333, 6, -0), junta = "AlaLuzD", padre = "", pivote = V(0, 0, 0), tono = C("#DECFB8") },
		{ n = "AlaLuzD_luz", de = "AlaLuzD", centro = V(5.3333, 6, 0), luz = C("#FFF8D8") },
		{ n = "AlaLuzI", de = "AlaLuzI", centro = V(-4.3333, 6, -0), junta = "AlaLuzI", padre = "", pivote = V(0, 0, 0), tono = C("#DECFB8") },
		{ n = "AlaLuzI_luz", de = "AlaLuzI", centro = V(-5.3333, 6, 0), luz = C("#FFF8D8") },
	},
}
