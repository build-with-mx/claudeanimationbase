-- Armado de PoderDragon (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 4392b2ee09bfaaef.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 6.503,
	pesa = 0.4,
	piezas = {
		{ n = "DragonCabeza", de = "DragonCabeza", centro = V(0, 2.25, -2), junta = "DragonCabeza", padre = "", pivote = V(0, 0, 0), tono = C("#9CBBAC") },
		{ n = "DragonCabeza_luz", de = "DragonCabeza", centro = V(0, 3.75, 1), luz = C("#FFF2A0") },
		{ n = "DragonQuijada", de = "DragonQuijada", centro = V(0, -1.25, -3), junta = "DragonQuijada", padre = "", pivote = V(0, 0, 0), tono = C("#81A28C") },
		{ n = "DragonCuerpo", de = "DragonCuerpo", centro = V(0, 0.75, 0), junta = "DragonCuerpo", padre = "", pivote = V(0, 0, 0), tono = C("#73977B") },
		{ n = "DragonCuerpo_luz", de = "DragonCuerpo", centro = V(0, 0, 0), luz = C("#FFF2A0") },
		{ n = "DragonPata", de = "DragonPata", centro = V(0, -0.75, -0.5), junta = "DragonPata", padre = "", pivote = V(0, 0, 0), tono = C("#8EA585") },
		{ n = "DragonCola", de = "DragonCola", centro = V(0, 0.75, 2.75), junta = "DragonCola", padre = "", pivote = V(0, 0, 0), tono = C("#83B0A6") },
		{ n = "DragonCola_luz", de = "DragonCola", centro = V(0, 2, 7), luz = C("#FFF2A0") },
	},
}
