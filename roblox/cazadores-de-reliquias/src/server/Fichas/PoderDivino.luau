-- Armado de PoderDivino (lo escribe herramientas/modelos.py: no se edita a mano). Modelo ee8042a7c64cfd5c.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 16.006,
	pesa = 0.0,
	piezas = {
		{ n = "BloqueSello", de = "BloqueSello", centro = V(0, 4, 0), junta = "BloqueSello", padre = "", pivote = V(0, 0, 0), tono = C("#887B6E") },
		{ n = "BloqueSello_luz", de = "BloqueSello", centro = V(0, 5.512, 0), luz = C("#BEBEBF") },
		{ n = "BloqueRoto", de = "BloqueRoto", centro = V(0, 1.25, 0), junta = "BloqueRoto", padre = "", pivote = V(0, 0, 0), tono = C("#989495") },
		{ n = "BloqueRoto_luz", de = "BloqueRoto", centro = V(-0, 1.25, -0.262), luz = C("#BEBEBF") },
		{ n = "RayoEngrane", de = "RayoEngrane", centro = V(-0, -0, -0.5), junta = "RayoEngrane", padre = "", pivote = V(0, 0, 0), luz = C("#7F7F80") },
		{ n = "RayoEngrane_luz", de = "RayoEngrane", centro = V(-0, -0, 0), luz = C("#FEFEFF") },
		{ n = "ColumnaSol", de = "ColumnaSol", centro = V(0, 6.75, 0), junta = "ColumnaSol", padre = "", pivote = V(0, 0, 0), luz = C("#404041") },
		{ n = "ColumnaSol_luz", de = "ColumnaSol", centro = V(0, 7.503, 0), luz = C("#FEFEFF") },
		{ n = "ColumnaSol_luz2", de = "ColumnaSol", centro = V(0, 8, 0), luz = C("#7F7F80") },
		{ n = "CristalJadeDios", de = "CristalJadeDios", centro = V(0, 6.5, 0), junta = "CristalJadeDios", padre = "", pivote = V(0, 0, 0), tono = C("#999370") },
		{ n = "CristalJadeDios_luz", de = "CristalJadeDios", centro = V(0, 5.238, -0.012), luz = C("#BEBEBF") },
		{ n = "ManoLuz", de = "ManoLuz", centro = V(0.5, 6, 0), junta = "ManoLuz", padre = "", pivote = V(0, 0, 0), luz = C("#7F7F80") },
		{ n = "ManoLuz_luz", de = "ManoLuz", centro = V(0.5, 5.5, -0), luz = C("#FEFEFF") },
		{ n = "ManoLuz_luz2", de = "ManoLuz", centro = V(-0.5, 4.5, -0), luz = C("#404041") },
		{ n = "PedazoMarmol", de = "PedazoMarmol", centro = V(-0, 1, -0), junta = "PedazoMarmol", padre = "", pivote = V(0, 0, 0), tono = C("#A4A09A") },
	},
}
