-- Armado de Armas3 (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 26bba7cd4403dc07.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.3765,
	pesa = 0.6,
	piezas = {
		{ n = "Punos", de = "Punos", centro = V(-0.1875, 0.1875, -0.875), junta = "Punos", padre = "", pivote = V(0, 0, 0), tono = C("#5B5B6F") },
		{ n = "Punos_luz2", de = "Punos", centro = V(0, 2.1875, -1.1875), luz = C("#FFD040") },
		{ n = "Punos_luz", de = "Punos", centro = V(0, 1.7508, -0.6875), luz = C("#30E0FF") },
		{ n = "PunosIzq", de = "PunosIzq", centro = V(0.1875, 0.1875, -0.875), junta = "PunosIzq", padre = "", pivote = V(0, 0, 0), tono = C("#5C5D70") },
		{ n = "PunosIzq_luz2", de = "PunosIzq", centro = V(0, 2.1875, -1.1875), luz = C("#FFD040") },
		{ n = "PunosIzq_luz", de = "PunosIzq", centro = V(0, 1.7508, -0.6875), luz = C("#30E0FF") },
		{ n = "PunosDespierta_luz2", de = "PunosDespierta", centro = V(0, 3.0625, -2.1875), luz = C("#FFD040") },
		{ n = "PunosDespierta", de = "PunosDespierta", centro = V(0, 2.375, -2.125), junta = "PunosDespierta", padre = "", pivote = V(0, 0, 0), tono = C("#F2B05B") },
		{ n = "PunosDespierta_luz", de = "PunosDespierta", centro = V(0, 1.6875, 1.6875), luz = C("#30E0FF") },
		{ n = "Jungla", de = "Jungla", centro = V(0, 0, -4.0625), junta = "Jungla", padre = "", pivote = V(0, 0, 0), tono = C("#837562") },
		{ n = "Jungla_luz", de = "Jungla", centro = V(0, -0.25, -6.5625), luz = C("#30E0FF") },
		{ n = "Jungla_luz2", de = "Jungla", centro = V(0, 0, -2.0625), luz = C("#FFD040") },
		{ n = "JunglaDespierta_luz", de = "JunglaDespierta", centro = V(0, 0, 0), luz = C("#30E0FF") },
		{ n = "JunglaDespierta", de = "JunglaDespierta", centro = V(-0, 0, -3.6875), junta = "JunglaDespierta", padre = "", pivote = V(0, 0, 0), tono = C("#A6AD90") },
		{ n = "GemaJungla", de = "GemaJungla", centro = V(-0.0625, 0.125, -0.0625), junta = "GemaJungla", padre = "", pivote = V(0, 0, 0), tono = C("#8B6058") },
		{ n = "GemaJungla_luz2", de = "GemaJungla", centro = V(0, 1.5, 0), luz = C("#FFD040") },
		{ n = "GemaJungla_luz", de = "GemaJungla", centro = V(0, -0.3125, 0), luz = C("#30E0FF") },
	},
}
