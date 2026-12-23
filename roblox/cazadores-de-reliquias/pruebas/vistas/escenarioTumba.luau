-- La tumba del Faraón, con tomas de cerca: pilar, sarcófago, chacal, oro, la puerta que no es de piedra, el cuarto del Arco,
-- la planta sin techo y cómo se ve desde afuera, con la luz de las ruinas.
escenario("JefeFaraon", function(toma, base, j, ir)
	toma("sarcofago", v3(0, 13, -30), v3(0, 23, -78), 62)
	toma("pilar", v3(16, 8, 17), v3(33, 11, 0), 62)
	toma("chacal", v3(-7, 8, -42), v3(-28, 16, -72), 62)
	toma("oro", v3(30, 9, 50), v3(56, 6, 24), 62)
	toma("pasillo", v3(-43, 9, 58), v3(-48, 9, -60))
	toma("puerta-secreta", v3(-44, 7, -40), v3(-58, 6, -58), 62)
	toma("cuarto", v3(-70, 7, -53), v3(-72, 7, -76))
	toma("cuarto-puerta", v3(-79, 7, -70), v3(-60, 5, -56))
	local techos = {}
	for _, x in M.workspace.Mapa:GetChildren() do
		local q = base:PointToObjectSpace(x.Position)
		if x:IsA("BasePart") and q.Y > 30 and math.abs(q.X) < 90 and math.abs(q.Z) < 104 and x.Name ~= "Acantilado" and x.Name ~= "Limite" then techos[x] = x.Transparency x.Transparency = 1 end
	end
	toma("planta", v3(0, 150, 1), v3(0, 0, 0), 60)
	for x, t in techos do x.Transparency = t end
	ir(0, 210, 0, 0) -- desde afuera manda la luz de las ruinas
	M.avanzar(2.5)
	toma("fachada", v3(9, 7, 150), v3(-2, 20, 100))
	-- desde el camino de las ruinas; la pirámide queda más lejos de lo que alcanzan las demás tomas
	local a, b = base * v3(14, 9, 262), base * v3(-10, 66, -20)
	M.foto({ nombre = "lejos", de = j, cam = { a.X, a.Y, a.Z, b.X, b.Y, b.Z }, lejos = 700 })
	ir(0, 40, 0, 0)
	M.avanzar(2.5)
end)
