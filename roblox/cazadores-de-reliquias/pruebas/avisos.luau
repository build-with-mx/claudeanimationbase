-- MINUTOS: 8
-- Lo que avisa un enemigo manda: los dibujos que un jugador tiende en el piso (sellos, huellas y ondas) se aclaran mientras un aviso les queda encima, y
-- sólo entonces. Así tu propio ataque nunca te tapa de dónde quitarte.
-- PARTES: parte=ataques,cuales=1-7 | parte=ataques,cuales=8-14 | parte=reglas
local PARTE = M.datos.parte or "reglas"
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
local J, Hab = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Imagenes, Remotos = M.modulo("ReplicatedStorage/Compartido/Imagenes"), M.modulo("ReplicatedStorage/Compartido/Remotos")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local X, Z = 118, 110
teletransportar(j, X, Z)
mirar(j, v3(X, 3, Z - 50))
M.avanzar(1)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local Vfx, Pixel, Estampas, Efectos
M.lanzarEn(j, function()
	local function suyo(n) return M.modulo("Players/Ana/PlayerScripts/" .. n) end
	Vfx, Pixel, Estampas, Efectos = suyo("Vfx"), suyo("Pixel"), suyo("Estampas"), suyo("Efectos")
end)

-- Lo pintado que Ana tiene ahora tendido en el piso: { nombre, transparencia }
local function tendido()
	local t = {}
	for _, f in M.workspace:GetChildren() do
		if f.d.lado == j and (f.Name == "Motas" or f.Name == "Efectos") then
			for _, p in f:GetChildren() do
				local g = p:FindFirstChild("Estampa")
				if g and g.ClassName == "SurfaceGui" and g.Enabled then
					local l = g:FindFirstChildOfClass("ImageLabel")
					table.insert(t, { que = M.imagenes[l.Image] or "?", ve = l.ImageTransparency })
				end
				for _, v in p:GetChildren() do
					local que = v.ClassName == "Beam" and M.imagenes[v.Texture]
					if que and string.find(que, "^Est") and not v.FaceCamera then table.insert(t, { que = que, ve = v.Transparency[1] }) end -- va cambiando de un número a otro
				end
			end
		end
	end
	return t
end
local function avisa(medio, dura, x, z) -- como lo manda un jefe
	M.lanzarEn("servidor", function()
		M.modulo("ServerScriptService/Juego/Combate").efecto("cuadro", v3(x or X, 0, z or Z), { pos = v3(x or X, 0, z or Z), medio = medio, dur = dura })
	end)
end

if PARTE == "ataques" then
	local a, b = string.match(M.datos.cuales or "1-14", "(%d+)-(%d+)")
	local tapan, vacios, n = {}, {}, 0
	for i, familia in Hab.Orden do
		if i < tonumber(a) or i > tonumber(b) then continue end
		darReliquia(j, familia, 5, 50, 2)
		M.avanzar(1.2)
		local habia = 0
		for k = 1, 4 do
			teletransportar(j, X, Z)
			mirar(j, v3(X, 3, Z - 50))
			M.avanzar(0.6)
			e.energia, e.recargas = 200, {}
			M.lanzarEn("servidor", function() Remotos.NoSalio:FireClient(j, familia .. k) Remotos.NoSalio:FireClient(j, "Basico") end)
			avisa(150, 3.4) -- hasta donde llega el proyectil que más vuela
			local acaba = M.tiempo() + 3.2
			M.avanzar(0.2)
			atacar(j, k)
			local peor, cual = 1, ""
			while M.tiempo() < acaba do
				M.avanzar(0.1)
				for _, x in tendido() do
					habia += 1
					if x.ve < peor then peor, cual = x.ve, x.que end
				end
			end
			n += 1
			if peor < 0.6 then table.insert(tapan, `{familia}{k} ({cual} {math.floor(peor * 100) / 100})`) end
			M.avanzar(1)
		end
		if habia == 0 then table.insert(vacios, familia) end
	end
	revisar(`Con un aviso en el piso, ningún ataque lo tapa ({n})`, #tapan == 0, table.concat(tapan, ", "))
	revisar("…y sí tienden sus dibujos", #vacios == 0, table.concat(vacios, ", "))
	fin()
	return
end

-- ===== reglas =====
local TRATO = { luz = Hab.Familias.Hielo.color, vivo = Hab.Familias.Hielo.color, hondo = Hab.Familias.Hielo.color2 }
local suyo, delJefe
M.lanzarEn(j, function() suyo, delJefe = Estampas.de("Hielo", TRATO, false, false), Estampas.de("Hielo", TRATO) end)
local function pinta(de, t) M.lanzarEn(j, function() de.sello(v3(X, 0, Z), 4, 9, t, 0) de.onda(v3(X, 0, Z), 12, t) end) end
local function ve() -- lo más y lo menos transparente de lo que hay tendido
	local menos, mas, l = 1, 0, tendido()
	for _, x in l do menos, mas = math.min(menos, x.ve), math.max(mas, x.ve) end
	return menos, mas, #l
end
local function di(menos, mas, n) return `{n} dibujos, de {math.floor(menos * 100) / 100} a {math.floor(mas * 100) / 100}` end

pinta(suyo, 2)
M.avanzar(0.3)
local a1, a2, an = ve()
revisar("Sin avisos se ven enteros", an == 2 and a2 < 0.05, di(a1, a2, an))
avisa(8, 0.5)
M.avanzar(0.25)
local b1, b2, bn = ve()
revisar("Con un aviso encima se aclaran, aunque ya estuvieran", bn == 2 and b1 > 0.7, di(b1, b2, bn))
M.avanzar(0.5)
local c1, c2, cn = ve()
revisar("…y al acabar el aviso vuelven", cn == 2 and c2 < 0.05, di(c1, c2, cn))
M.avanzar(2)

pinta(suyo, 1.5)
avisa(8, 2, X + 45, Z)
M.avanzar(0.4)
c1, c2, cn = ve()
revisar("Un aviso lejos no los toca", cn == 2 and c2 < 0.05, di(c1, c2, cn))
M.avanzar(2.5)

pinta(delJefe, 1.5)
avisa(8, 1.2)
M.avanzar(0.4)
c1, c2, cn = ve()
revisar("Lo que tiende un jefe se queda igual", cn == 2 and c2 < 0.05, di(c1, c2, cn))
M.avanzar(2.5)

-- cada clase de aviso: con forma, de los enemigos chicos, y el que se quita antes de tiempo
local clases = {
	{ "un carril", function() return Pixel.zona({ tipo = "carril", pos = v3(X - 60, 0, Z), dir = v3(1, 0, 0), largo = 90, ancho = 8 }, 1.4) end, true },
	{ "un carril que pasa a un lado", function() return Pixel.zona({ tipo = "carril", pos = v3(X - 60, 0, Z + 30), dir = v3(1, 0, 0), largo = 90, ancho = 8 }, 1.4) end, false },
	{ "un carril que no llega", function() return Pixel.zona({ tipo = "carril", pos = v3(X - 90, 0, Z), dir = v3(1, 0, 0), largo = 50, ancho = 8 }, 1.4) end, false },
	{ "un carril de fuego", function() return Pixel.zona({ tipo = "carril", pos = v3(X, 0, Z - 40), dir = v3(0, 0, 1), largo = 60, ancho = 8 }, 1.4, "LUMBRE") end, true },
	{ "una corona", function() return Pixel.zona({ tipo = "corona", pos = v3(X, 0, Z), r0 = 10, r1 = 24 }, 1.4) end, true },
	{ "el círculo de un enemigo chico", function() Efectos.aviso(v3(X + 4, 0, Z), 7, 1.4) end, true },
	{ "la raya de un enemigo chico", function() Efectos.avisoLinea(v3(X, 0, Z - 30), v3(0, 0, 1), 40, 5, 1.4) end, true },
}
local mal = {}
for _, x in clases do
	pinta(suyo, 1.4)
	local quita
	M.lanzarEn(j, function() quita = x[2]() end)
	M.avanzar(0.4)
	c1, c2, cn = ve()
	if cn ~= 2 or (if x[3] then c1 < 0.7 else c2 > 0.05) then table.insert(mal, `{x[1]}: {di(c1, c2, cn)}`) end
	if quita then
		M.lanzarEn(j, quita)
		M.avanzar(0.3)
		c1, c2, cn = ve()
		if cn ~= 2 or c2 > 0.05 then table.insert(mal, `{x[1]}, ya quitado: {di(c1, c2, cn)}`) end
	end
	M.avanzar(2)
end
revisar("Vale para cualquier clase de aviso, y si se quita antes de tiempo vuelven", #mal == 0, table.concat(mal, " · "))
fin()
