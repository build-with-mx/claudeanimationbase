-- La torre de Alba: como se llega (con el sol a la espalda), hacia el sol, las espadas hincadas, la puerta de regreso y la planta.
escenario("JefeAlba", function(toma)
	toma("llegada", v3(3, 9, -54), v3(0, 14, 0))
	toma("sol", v3(0, 8, 30), v3(0, 16, -90))
	toma("espadas", v3(-24, 7, -14), v3(-50, 8, -40))
	toma("pedestal", v3(10, 8, -14), v3(0, 1, 0))
	toma("puerta", v3(0, 8, 18), v3(0, 9, 66))
	toma("afuera", v3(70, 60, 130), v3(0, 0, 0))
end)
