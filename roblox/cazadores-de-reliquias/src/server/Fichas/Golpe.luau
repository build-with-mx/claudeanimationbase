-- Armado de Golpe (lo escribe herramientas/modelos.py: no se edita a mano). Modelo cc36134282713ea6.
local V, C = Vector3.new, Color3.fromHex
return {
	alto = 7.6384,
	piezas = {
		{ n = "Luna1", de = "Luna1", centro = V(0, 0, -5.8658), junta = "Luna1", padre = "", pivote = V(0, 0, 0), luz = C("#FF7A1E") },
		{ n = "Luna2", de = "Luna2", centro = V(0, 0, -5.7974), junta = "Luna2", padre = "", pivote = V(0, 0, 0), luz = C("#FFD682") },
		{ n = "Luna3", de = "Luna3", centro = V(-0.0862, 0, -6.2497), junta = "Luna3", padre = "", pivote = V(0, 0, 0), luz = C("#FFFFFF") },
		{ n = "Roca1", de = "Roca1", centro = V(-0.0084, 0.05, 0.2726), junta = "Roca1", padre = "", pivote = V(0, 0, 0) },
		{ n = "Roca2", de = "Roca2", centro = V(-0.0868, 0.05, -0.4291), junta = "Roca2", padre = "", pivote = V(0, 0, 0) },
		{ n = "Roca3", de = "Roca3", centro = V(0.266, 0.05, -0.132), junta = "Roca3", padre = "", pivote = V(0, 0, 0) },
		{ n = "Crater", de = "Crater", centro = V(-0.1829, 0.74, -0.2234), junta = "Crater", padre = "", pivote = V(0, 0, 0) },
		{ n = "CraterChico", de = "CraterChico", centro = V(0.0815, 0.4309, -0.0803), junta = "CraterChico", padre = "", pivote = V(0, 0, 0) },
		{ n = "Espolon", de = "Espolon", centro = V(-0.1648, 3.5092, -1.1107), junta = "Espolon", padre = "", pivote = V(0, 0, 0) },
	},
}
