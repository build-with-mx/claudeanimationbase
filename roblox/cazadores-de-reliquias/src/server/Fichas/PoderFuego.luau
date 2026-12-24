-- Armado de PoderFuego (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 40cbbab224d144ef.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 13.3498,
	piezas = {
		{ n = "LenguaA", de = "LenguaA", centro = V(0.1567, 2.9785, -0.7432), junta = "LenguaA", padre = "", pivote = V(0, 0, 0) },
		{ n = "LenguaA_luz", de = "LenguaA", centro = V(-0.2491, 1.4199, -0.6497), luz = C("#FFF2A8") },
		{ n = "LenguaB", de = "LenguaB", centro = V(0.6915, 4.3868, -1.1875), junta = "LenguaB", padre = "", pivote = V(0, 0, 0) },
		{ n = "LenguaB_luz", de = "LenguaB", centro = V(0.3198, 1.8689, -1.1393), luz = C("#FFF2A8") },
		{ n = "LenguaC", de = "LenguaC", centro = V(0.6406, 6.0369, -2.1539), junta = "LenguaC", padre = "", pivote = V(0, 0, 0) },
		{ n = "LenguaC_luz", de = "LenguaC", centro = V(-0.356, 2.8199, -0.4574), luz = C("#FFF2A8") },
		{ n = "AnilloFuego", de = "AnilloFuego", centro = V(-1.3111, 3.1034, 0.3653), junta = "AnilloFuego", padre = "", pivote = V(0, 0, 0) },
		{ n = "AnilloFuego_luz", de = "AnilloFuego", centro = V(-1.2625, 1.7132, -0.4314), luz = C("#FFF2A8") },
		{ n = "FlorFuegoA", de = "FlorFuegoA", centro = V(0.014, 2.3881, 0.1427), junta = "FlorFuegoA", padre = "", pivote = V(0, 0, 0) },
		{ n = "FlorFuegoA_luz", de = "FlorFuegoA", centro = V(0.0829, 0.9724, 0.0761), luz = C("#FFF2A8") },
		{ n = "FlorFuegoB", de = "FlorFuegoB", centro = V(0.1395, 6.2685, 0.2198), junta = "FlorFuegoB", padre = "", pivote = V(0, 0, 0) },
		{ n = "FlorFuegoB_luz", de = "FlorFuegoB", centro = V(-0.1526, 2.7445, 0.4259), luz = C("#FFF2A8") },
		{ n = "BolaFuego", de = "BolaFuego", centro = V(-0.0069, 0.0615, 1.5901), junta = "BolaFuego", padre = "", pivote = V(0, 0, 0) },
		{ n = "BolaFuego_luz", de = "BolaFuego", centro = V(-0.0279, 0.0079, 0.4579), luz = C("#FFF2A8") },
		{ n = "Meteoro", de = "Meteoro", centro = V(0.4722, 0.6325, 0.3516), junta = "Meteoro", padre = "", pivote = V(0, 0, 0) },
		{ n = "Meteoro_luz", de = "Meteoro", centro = V(-1.4407, 0.1086, -0.516), luz = C("#FFB43C") },
		{ n = "MeteoroPedazo", de = "MeteoroPedazo", centro = V(0.022, 0.036, -0.0469), junta = "MeteoroPedazo", padre = "", pivote = V(0, 0, 0) },
		{ n = "MeteoroPedazo_luz", de = "MeteoroPedazo", centro = V(-0.136, 0.0746, -0.209), luz = C("#FFB43C") },
	},
}
