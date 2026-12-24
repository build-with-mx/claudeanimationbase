-- Armado de PoderRayo (lo escribe herramientas/modelos.py: no se edita a mano). Modelo d9c08db7c169df5a.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 30.8933,
	piezas = {
		{ n = "RayoA", de = "RayoA", centro = V(-1.3172, 15.1878, 0.9973), junta = "RayoA", padre = "", pivote = V(0, 0, 0), luz = C("#FFFDF0") },
		{ n = "RayoAFuera", de = "RayoAFuera", centro = V(-0.5926, 15.3756, 0.9973), junta = "RayoAFuera", padre = "", pivote = V(0, 0, 0), luz = C("#FFD23A") },
		{ n = "RayoB", de = "RayoB", centro = V(-4.4195, 15.1832, -2.6023), junta = "RayoB", padre = "", pivote = V(0, 0, 0), luz = C("#FFFDF0") },
		{ n = "RayoBFuera", de = "RayoBFuera", centro = V(-4.4195, 15.3664, -2.0312), junta = "RayoBFuera", padre = "", pivote = V(0, 0, 0), luz = C("#FFD23A") },
		{ n = "Centella", de = "Centella", centro = V(0.0998, -0.1284, 0.0149), junta = "Centella", padre = "", pivote = V(0, 0, 0), luz = C("#FFFDF0") },
		{ n = "CoronaRayo", de = "CoronaRayo", centro = V(-0.171, 4.4154, 0.2225), junta = "CoronaRayo", padre = "", pivote = V(0, 0, 0), luz = C("#FFFDF0") },
		{ n = "NubeTrueno", de = "NubeTrueno", centro = V(-0.0356, 0.0398, -0.5373), junta = "NubeTrueno", padre = "", pivote = V(0, 0, 0) },
		{ n = "NubeTrueno_luz", de = "NubeTrueno", centro = V(2.0767, -3.2797, -0.2704), luz = C("#E8E4FF") },
	},
}
