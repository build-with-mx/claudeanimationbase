local kits = {}
for _, t in { "Plantas", "Riscos", "Ruinas", "Campamento" } do if fuente("ServerScriptService/Juego/Fichas/" .. t) then kits[t] = piezasDe(t) end end
M.ponerModelos(kits)
escenario("JefePiedra", function(toma, _, _, ir)
	toma("rostro", v3(0, 14, -24), v3(0, 34, -90))
	toma("mano", v3(16, 9, -36), v3(42, 14, -72)) -- la mano con su cuenco de fuego y la cascada
	toma("altar", v3(-30, 12, 24), v3(-86, 18, 6)) -- lado izquierdo: ídolo, estandartes y pirámide
	toma("derrumbe", v3(30, 12, 24), v3(86, 18, 6)) -- lado derecho: el dintel partido
	toma("esquina", v3(60, 30, 66), v3(-20, 8, -40)) -- casi todo el lugar de un vistazo
	toma("estanque", v3(-38, 8, 30), v3(-72, 6, 78)) -- nenúfares y raíces junto a la entrada
	toma("costado", v3(-160, 24, 96), v3(-90, 16, 10)) -- por fuera también se ve terminado
	-- el jefe persigue a Ana hasta el fondo: así las tomas de pelea lo ven venir de frente y no pegado a la cámara
	ir(0, -60, 0, 0)
	M.avanzar(6)
	M.mandadosHasta()
end)
