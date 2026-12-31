-- Armado de PoderJungla (lo escribe herramientas/modelos.py: no se edita a mano). Modelo 1c1c558f6bc3e853.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 8.0015,
	pesa = 0.3,
	piezas = {
		{ n = "FlorCaliz", de = "FlorCaliz", centro = V(0, 1.4375, 0.375), junta = "FlorCaliz", padre = "", pivote = V(0, 0, 0), tono = C("#5D8146") },
		{ n = "FlorCaliz_luz", de = "FlorCaliz", centro = V(0, 2.125, 0), luz = C("#FFE066") },
		{ n = "FlorPetalo", de = "FlorPetalo", centro = V(0, 4, -0.625), junta = "FlorPetalo", padre = "", pivote = V(0, 0, 0), tono = C("#CA7E9A") },
		{ n = "RaizGarfio", de = "RaizGarfio", centro = V(0, 3, -1.25), junta = "RaizGarfio", padre = "", pivote = V(0, 0, 0), tono = C("#6F6C51") },
		{ n = "LianaTramo", de = "LianaTramo", centro = V(0, 0.0625, 1.5), junta = "LianaTramo", padre = "", pivote = V(0, 0, 0), tono = C("#5C7B37") },
		{ n = "LianaPunta", de = "LianaPunta", centro = V(-0, 0.4375, -0.875), junta = "LianaPunta", padre = "", pivote = V(0, 0, 0), tono = C("#728439") },
		{ n = "HojaSelva", de = "HojaSelva", centro = V(0, 0.125, -1.9375), junta = "HojaSelva", padre = "", pivote = V(0, 0, 0), tono = C("#449243") },
		{ n = "EspinaSelva", de = "EspinaSelva", centro = V(0, -0, -1.125), junta = "EspinaSelva", padre = "", pivote = V(0, 0, 0), tono = C("#9BA887") },
		{ n = "FlorChica", de = "FlorChica", centro = V(0, 0.1875, 0), junta = "FlorChica", padre = "", pivote = V(0, 0, 0), tono = C("#F9A9C2") },
	},
}
