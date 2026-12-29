-- Armado de PoderFuego (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 8e424a1c774e0b56.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 13.503,
	pesa = 0.5,
	piezas = {
		{ n = "LenguaA", de = "LenguaA", centro = V(0, 2.75, -0.75), junta = "LenguaA", padre = "", pivote = V(0, 0, 0), tono = C("#CA6C36") },
		{ n = "LenguaA_luz", de = "LenguaA", centro = V(-0.25, 1.369, -0.506), luz = C("#FFF2A8") },
		{ n = "LenguaB", de = "LenguaB", centro = V(0.5, 4.5, -1.25), junta = "LenguaB", padre = "", pivote = V(0, 0, 0), tono = C("#CB7238") },
		{ n = "LenguaB_luz", de = "LenguaB", centro = V(0.375, 1.869, -1.119), luz = C("#FFF2A8") },
		{ n = "LenguaC", de = "LenguaC", centro = V(0.25, 6.25, -2.25), junta = "LenguaC", padre = "", pivote = V(0, 0, 0), tono = C("#CA7339") },
		{ n = "LenguaC_luz", de = "LenguaC", centro = V(-0.494, 2.75, -0.381), luz = C("#FFF2A8") },
		{ n = "AnilloFuego", de = "AnilloFuego", centro = V(-1.5, 3.375, 0.375), junta = "AnilloFuego", padre = "", pivote = V(0, 0, 0), tono = C("#CC7138") },
		{ n = "AnilloFuego_luz", de = "AnilloFuego", centro = V(-1.125, 1.6785, -0.375), luz = C("#FFF2A8") },
		{ n = "FlorFuegoA", de = "FlorFuegoA", centro = V(0, 2.625, 0), junta = "FlorFuegoA", padre = "", pivote = V(0, 0, 0), tono = C("#C9753A") },
		{ n = "FlorFuegoA_luz", de = "FlorFuegoA", centro = V(0, 1.125, 0), luz = C("#FFF2A8") },
		{ n = "FlorFuegoB", de = "FlorFuegoB", centro = V(-0.3, 6, 0), junta = "FlorFuegoB", padre = "", pivote = V(0, 0, 0), tono = C("#C46930") },
		{ n = "FlorFuegoB_luz", de = "FlorFuegoB", centro = V(0, 2.7, 0.4428), luz = C("#FFF2A8") },
		{ n = "BolaFuego", de = "BolaFuego", centro = V(0, 0, 1.75), junta = "BolaFuego", padre = "", pivote = V(0, 0, 0), tono = C("#C6662F") },
		{ n = "BolaFuego_luz", de = "BolaFuego", centro = V(-0, -0, -0.125), luz = C("#FFF2A8") },
		{ n = "Meteoro", de = "Meteoro", centro = V(0.5, 0.75, 0.25), junta = "Meteoro", padre = "", pivote = V(0, 0, 0), tono = C("#5F3320") },
		{ n = "Meteoro_luz", de = "Meteoro", centro = V(-1.25, 0.25, -0.381), luz = C("#FFB43C") },
		{ n = "MeteoroPedazo", de = "MeteoroPedazo", centro = V(0.125, 0, -0.125), junta = "MeteoroPedazo", padre = "", pivote = V(0, 0, 0), tono = C("#703923") },
		{ n = "MeteoroPedazo_luz", de = "MeteoroPedazo", centro = V(-0.125, 0, -0.1905), luz = C("#FFB43C") },
	},
}
