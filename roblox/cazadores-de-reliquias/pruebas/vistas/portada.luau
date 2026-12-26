-- Las portadas y el icono del juego: el cazador frente a un jefe, en su escenario. Dato: escena=guardian | dragon | leviatan | poder | icono | carga.
-- Se toman al doble (ESCALA=2) y modelos/pases.py las deja en imagenes/ a su medida.
local ESCENAS = {
	guardian = { jefe = "JefePiedra", que = "quieto", t = 1.2, donde = { 4.2, 36 }, cam = { 12, 4, 47 }, mira = { -18, 7.5, 0 }, campo = 50, reliquia = "Espada", equipo = "JefeAlba" },
	dragon = { jefe = "JefeDragon", que = "fase", t = 0.74, donde = { 6, 31 }, cam = { 12, 2.6, 42.5 }, mira = { -6, 16.5, 0 }, campo = 60, reliquia = "Espada", equipo = "JefeAlba" },
	leviatan = { jefe = "JefeLeviatan", que = "fase", t = 0.7, donde = { 5, 33 }, cam = { 12, 3, 45 }, mira = { -6, 13, 0 }, campo = 58, reliquia = "Fuego", equipo = "JefeFaraon" },
	icono = { jefe = "JefePiedra", que = "furia1", t = 0.42, donde = { 26, 44 }, cam = { -10, 6, 41 }, mira = { 0, 16.5, 0 }, campo = 40, reliquia = "Espada", equipo = "JefeAlba", ancho = 512, alto = 512 },
	-- el fondo de la pantalla de carga: el cazador más a la derecha, para que a la izquierda quepa el título
	carga = { jefe = "JefePiedra", que = "quieto", t = 1.2, donde = { 5.2, 35.3 }, cam = { 12, 4, 47 }, mira = { -23.2, 7.5, 0 }, campo = 50, reliquia = "Espada", equipo = "JefeAlba", ancho = 1024, alto = 576 },
	poder = { jefe = "JefeFenix", reliquia = "Hielo", equipo = "JefeDragon", t = 1.7, campo = 62 }, -- en la zona roja: el Hielo llama al Leviatán
}
local nombre = M.datos.escena or "guardian"
local E = ESCENAS[nombre]
vestir(E.jefe, "JefeLeviatan")
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local function servidor(f) M.lanzarEn("servidor", f) end
-- Ropa de viaje, para que no salga con los colores de prueba.
local ROPA = {
	Torso = { 70, 58, 96 }, UpperArm = { 86, 70, 112 }, LowerArm = { 122, 84, 58 }, Hand = { 92, 62, 46 },
	UpperLeg = { 58, 50, 78 }, LowerLeg = { 104, 72, 52 }, Foot = { 70, 48, 42 },
}
local function cazador(quien, reliquia, equipo)
	local j = M.entrar(quien)
	robot(j)
	M.avanzar(3)
	J.estado(j).entidad.invulnerable = 1e9
	darReliquia(j, reliquia, 6, 50, 2)
	servidor(function() for _ = 1, 60 do J.premioJefe(j, equipo) end end)
	for _, puesto in { "cabeza", "hombros", "espalda" } do M.remoto(j, "Ponerse", puesto, equipo) M.avanzar(0.3) end
	for _, q in j.Character:GetChildren() do
		if q:IsA("BasePart") then
			for parte, c in ROPA do if string.find(q.Name, parte) then q.Color = M.Color3.fromRGB(c[1], c[2], c[3]) end end
		end
	end
	return j
end
local j = cazador("Ana", E.reliquia, E.equipo)
M.workspace.CurrentCamera.ViewportSize = { X = E.ancho or 960, Y = E.alto or 540 }
local function foto(a, b)
	M.foto({ nombre = nombre, de = j, campo = E.campo, lejos = 420, cam = { a.X, a.Y, a.Z, b.X, b.Y, b.Z } })
end

if nombre == "poder" then
	local b = cazador("Beto", "Fuego", "JefeFenix")
	teletransportar(j, 2, 342) teletransportar(b, -1, 314)
	mirar(j, v3(-1, 3, 314)) mirar(b, v3(2, 3, 342))
	M.avanzar(3)
	for _, x in { j, b } do local e = J.estado(x) e.energia, e.recargas = 200, {} end
	mirar(j, v3(-1, 3, 314)) mirar(b, v3(2, 3, 342))
	M.grabando = true
	atacar(j, 4, "poder") atacar(b, 1, "poder")
	M.avanzar(E.t)
	foto(v3(-6, 3.2, 352), v3(6, 11, 312))
else
	local base, m = BASES[E.jefe], nil
	local Plan, Tacticas = M.modulo("ServerScriptService/Juego/Jefes")[E.jefe], M.modulo("ServerScriptService/Juego/Tacticas")
	Config.Enemigos[E.jefe].velocidad = 0
	for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == E.jefe then m = x end end
	local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
	for l, ataques in suyos do for i in ataques do Plan[l][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end end -- que espere
	Plan.alerta = function() end
	local p = base * v3(E.donde[1], 0, E.donde[2])
	teletransportar(j, p.X, p.Z) mirar(j, base * v3(0, 8, 0))
	M.avanzar(3)
	local l, i = string.match(E.que, "^(%a+)(%d*)$")
	servidor(function()
		if l == "furia" then m.fase = 2 m.raiz:SetAttribute("Fase", 2) end
		local c = base * v3(0, 0, 0)
		m.pos, m.mira = v3(c.X, m.pos.Y, c.Z), base:VectorToWorldSpace((v3(E.donde[1], 0, E.donde[2])).Unit)
		m.ocupado, m.carga, m.listo = 0, nil, 1e9
	end)
	teletransportar(j, p.X, p.Z) mirar(j, base * v3(0, 8, 0))
	M.avanzar(1.6)
	M.grabando = true
	M.avanzar(0.4)
	servidor(function()
		if suyos[l] then
			suyos[l][tonumber(i)](m, J.posicion(j), M.tiempo(), l == "furia")
		elseif l ~= "quieto" then
			Tacticas.anunciar(m, l, 2, { dir = base:VectorToWorldSpace(v3(0, 0, 1)) })
		end
		m.listo = 1e9
	end)
	M.avanzar(E.t)
	foto(base * v3(E.cam[1], E.cam[2], E.cam[3]), base * v3(E.mira[1], E.mira[2], E.mira[3]))
end
fin()
