-- Armado de PoderDagas (lo escribe herramientas/modelos.py: no se edita a mano). Modelo f7854300a3477390.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 3.5015,
	pesa = 0.2,
	piezas = {
		{ n = "EscarabajoA", de = "EscarabajoA", centro = V(0, 0.125, 0), junta = "EscarabajoA", padre = "", pivote = V(0, 0, 0), tono = C("#B6B076") },
		{ n = "EscarabajoB", de = "EscarabajoB", centro = V(0, 0.25, 0), junta = "EscarabajoB", padre = "", pivote = V(0, 0, 0), tono = C("#94B392") },
		{ n = "ReinaCuerpo", de = "ReinaCuerpo", centro = V(0, 0.25, 0), junta = "ReinaCuerpo", padre = "", pivote = V(0, 0, 0), tono = C("#AC9356") },
		{ n = "ReinaCuerpo_luz", de = "ReinaCuerpo", centro = V(0, 2.6875, 0), luz = C("#2EE2CD") },
		{ n = "ReinaCuerpo_luz2", de = "ReinaCuerpo", centro = V(0, 1.25, 0), luz = C("#FFD040") },
		{ n = "ReinaAla", de = "ReinaAla", centro = V(1.5625, 0.5625, 0), junta = "ReinaAla", padre = "", pivote = V(0, 0, 0), tono = C("#9D9969") },
		{ n = "ReinaVelo_luz", de = "ReinaVelo", centro = V(1.6875, -1.625, 0), luz = C("#2EE2CD") },
		{ n = "ReinaVelo", de = "ReinaVelo", centro = V(1.6875, -1.0625, 0), junta = "ReinaVelo", padre = "", pivote = V(0, 0, 0), tono = C("#5FC0B4") },
	},
}
