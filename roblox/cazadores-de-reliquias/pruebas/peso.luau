-- Cuánto pesa cada ataque para un celular, sin rework y con los dos: piezas, cintas, partículas y dibujos grandes vivos al mismo tiempo, y que a los
-- pocos segundos no quede nada. De paso, que cada rework salga con sus colores.
--   simular.py … peso [--dato familia=Hielo] [--dato lista=1 (enseña todos)]
-- PARTES: familia=Espada | familia=Lanza | familia=Martillo | familia=Dagas | familia=Punos | familia=Tridente | familia=Cadenas | familia=Alba | familia=Arco | familia=Guadana | familia=Dragon | familia=Fuego | familia=Hielo | familia=Marea | familia=Jungla | familia=Rayo | familia=Runas | familia=Maldicion | familia=Sombra | familia=Tiempo | familia=Cosmos
local D = M.datos
vestir("JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon") -- salen como espíritus en el ataque más fuerte
M.iniciar(FUENTES)
M.avanzar(1)
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local vecinos = {}
for _, v in M.modulo("ReplicatedStorage/Compartido/Aldea").Vecinos do vecinos[v.id] = true end
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local X, Z = 118, 70 -- un prado sin nadie cerca
teletransportar(j, X, Z)
M.avanzar(1)
M.grabando = true -- así las partículas de verdad nacen y mueren

local function cuenta()
	local piezas, cintas = 0, 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, h in f:GetChildren() do
				if vecinos[h.Name] then continue end -- la gente del refugio va en la misma carpeta y no es de ningún ataque
				local todo = h:GetDescendants()
				table.insert(todo, h)
				for _, x in todo do
					if x:IsA("BasePart") then
						if x.Transparency < 0.98 and x.Position.Y < 3000 and x.Position.Y > -40 then piezas += 1 end
					elseif x.ClassName == "Beam" then
						if math.max(x.Width0, x.Width1) > 0.02 then cintas += 1 end
					end
				end
			end
		end
	end
	for _, x in M.workspace.Terrain:GetDescendants() do
		if x.ClassName == "Beam" and math.max(x.Width0, x.Width1) > 0.02 then cintas += 1 end
	end
	local motas, emisores, quienes = 0, 0, {}
	for em, vivas in M.nacidas do
		if #vivas > 0 then
			local camino, de, ajeno = em.Name, em.Parent, false
			while de and de ~= M.workspace do -- el paisaje, los cofres y las armas escondidas sueltan sus propias motas: no cuentan
				ajeno = ajeno or de.Name == "Mapa" or de.Name == "Paisaje" or de.Name == "CofreDibujado" or (de.Name == "EnMano" and de.Parent.Name ~= "Ana")
				camino, de = `{de.Name}/{camino}`, de.Parent
			end
			if de and not ajeno then
				motas += #vivas
				emisores += 1
				table.insert(quienes, `{camino}={#vivas}`)
			end
		end
	end
	return piezas, cintas, motas, emisores, quienes, M.dibujos(j)
end
-- Qué dibujos de esa familia salen: cuántos distintos de los de siempre y cuántos de su segundo color (EstFuego2Estalla).
local vistos = {}
local function mira()
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Motas" and f.d.lado == j then
			for _, p in f:GetChildren() do
				local g = p:FindFirstChild("Estampa")
				local l = g and g.Enabled and g:FindFirstChildOfClass("ImageLabel")
				if l then vistos[M.imagenes[l.Image] or "sin imagen"] = true end
			end
		end
	end
end
local colores = {}
local function revisaColores(nombre, familia, rework)
	local uno, dos = 0, 0
	for n in vistos do
		if string.find(n, `^Est{familia}2%u`) then dos += 1 elseif string.find(n, `^Est{familia}%u`) or familia == "Runas" and n == "EstGuardianEstalla" then uno += 1 end
	end
	local bien = if rework == 0 then uno > 0 and dos == 0 elseif rework == 1 then uno > 0 and dos > 0 else dos > 0 and dos >= uno
	if not bien or vistos["sin imagen"] then table.insert(colores, `{nombre}: {uno} de siempre, {dos} del segundo{if vistos["sin imagen"] then ", uno sin imagen" else ""}`) end
end
-- Lo que ya había antes de atacar: el brillo de la reliquia en la mano y del relicario. Lo más que llega a haber en segundo y medio.
local p0, c0, m0, e0 = 0, 0, 0, 0
local function enCalma()
	M.avanzar(2.5)
	p0, c0, m0, e0 = 0, 0, 0, 0
	for _ = 1, 15 do
		M.avanzar(0.1)
		local p, c, m, em = cuenta()
		p0, c0, m0, e0 = math.max(p0, p), math.max(c0, c), math.max(m0, m), math.max(e0, em)
	end
end
local filas, quedan = {}, {}
local function mide(nombre, dispara, dura, grande)
	local maxP, maxC, maxM, maxE, maxD = 0, 0, 0, 0, 0
	vistos = {}
	dispara()
	for _ = 1, math.ceil(dura * 12) do
		M.avanzar(1 / 12)
		local p, c, m, em, _, dib = cuenta()
		mira()
		maxP, maxC, maxM, maxE, maxD = math.max(maxP, p - p0), math.max(maxC, c - c0), math.max(maxM, m - m0), math.max(maxE, em - e0), math.max(maxD, dib)
	end
	M.avanzar(1.7)
	local p, c, m, _, quienes, dib = cuenta()
	if D.lista then print(nombre, "en calma", m0, "al final", m, table.concat(quienes, " ")) end
	if p > p0 + 1 or c > c0 + 1 or m > m0 + 14 or dib > 0 then table.insert(quedan, `{nombre} ({p - p0} piezas, {c - c0} cintas, {m - m0} motas, {dib} dibujos)`) end
	table.insert(filas, { nombre = nombre, p = maxP, c = maxC, m = maxM, e = maxE, d = maxD, grande = grande == true })
end
for _, familia in if D.familia then string.split(D.familia, ",") else Hab.Orden do
	local f = Hab.Familias[familia]
	for _, rework in { 0, 1, 2 } do
		darReliquia(j, familia, if rework > 0 then 5 else 1, 30, rework)
		enCalma()
		for i = 1, 4 do
			local h = f.habilidades[i]
			e.energia, e.recargas = 200, {}
			teletransportar(j, X, Z)
			mirar(j, v3(X + 34, 3, Z))
			M.avanzar(0.4)
			mide(`{familia} {i} rework {rework}`, function() atacar(j, i, f.tipo) end, (h.retraso or 0) + (h.golpes or 1) * (h.intervalo or 0) + (if h.velocidad then h.alcance * 1.2 / h.velocidad else 0) + (if i == 4 then 2.6 else 1.6), i == 4) -- lo que vuela revienta hasta el final; el espíritu se queda un rato
			revisaColores(`{familia} {i} rework {rework}`, familia, rework)
		end
		if rework == 2 then
			mide(`{familia} remate`, function()
				M.lanzarEn(j, function()
					M.modulo("Players/Ana/PlayerScripts/Efectos").remate(familia, 5, raiz(j).Position + v3(14, 0, 0), v3(1, 0, 0))
				end)
			end, 2, true)
			if f.habilidades[2].forma == "embestida" or f.habilidades[3].forma == "embestida" then -- pasó de largo: el vencido revienta atrás y la figura sale enfrente
				M.avanzar(0.5)
				mide(`{familia} remate tras embestir`, function()
					M.lanzarEn(j, function()
						local yo = raiz(j).Position
						M.modulo("Players/Ana/PlayerScripts/Efectos").remate(familia, 5, yo - v3(20, 0, 0), v3(1, 0, 0), nil, 3, yo + v3(9, 0, 0))
					end)
				end, 2, true)
			end
		end
	end
end
local function peor(campo, tope, grande)
	local suyas = {}
	for _, x in filas do if x.grande == grande then table.insert(suyas, x) end end
	table.sort(suyas, function(a, b) return a[campo] > b[campo] end)
	local lista = {}
	for k = 1, math.min(3, #suyas) do table.insert(lista, `{suyas[k].nombre} {suyas[k][campo]}`) end
	return suyas[1][campo] <= tope, table.concat(lista, " · ")
end
if D.lista then
	for _, x in filas do revisar(string.format("%-24s %3d piezas %3d cintas %4d motas %2d emisores %2d dibujos", x.nombre, x.p, x.c, x.m, x.e, x.d), true) end
end
-- El más fuerte y el remate traen a un jefe entero o un arma gigante: sale uno cada muchos segundos, y puede pesar más.
for _, x in { { "p", 110, "piezas", 260 }, { "c", 90, "cintas", 90 }, { "m", 330, "motas", 330 }, { "e", 50, "emisores", 50 }, { "d", 26, "dibujos", 34 } } do
	local bien, lista = peor(x[1], x[2], false)
	revisar(`Ningún ataque pasa de {x[2]} {x[3]} a la vez`, bien, lista)
	bien, lista = peor(x[1], x[4], true)
	revisar(`…ni el más fuerte de {x[4]}`, bien, lista)
end
revisar("Cada rework se nota: el I suma su segundo color y el II va entero en él", #colores == 0, table.concat(colores, " · "))
revisar("Pasados unos segundos no queda nada vivo", #quedan == 0, table.concat(quedan, " · "))
fin()
