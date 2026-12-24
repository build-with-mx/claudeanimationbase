-- Pegar en celular: tocar la pantalla o a un enemigo, el poder de cerca y de lejos, el paso del arma y la mirada fija.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local UIS, cam = M.servicios.UserInputService, M.workspace.CurrentCamera
UIS.PreferredInput = M.Enum.PreferredInput.Touch
cam.ViewportSize = { X = 844, Y = 390 }
for _, x in Config.Enemigos do x.alerta, x.velocidad = 0, 0 end -- que nadie se mueva: aquí se mide a quién le das
local j = M.entrar("Ana")
robot(j)
M.palanca(j)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local usos = contarUsos()
local ultimo = nil :: any -- lo último que el servidor mandó hacer
local ejecutar = Combate.ejecutar
Combate.ejecutar = function(ent, f, i, r, fuerza, dir, p, ...) ultimo = { f = f, i = i, dir = dir } return ejecutar(ent, f, i, r, fuerza, dir, p, ...) end
local cerca, bolas = nil, 0
M.lanzarEn(j, function()
	M.servicios.ReplicatedStorage.Remotos.Efecto.OnClientEvent:Connect(function(que, d)
		if que == "habilidad" and d.quien == j.UserId then cerca = d.cerca elseif que == "proyectil" then bolas += 1 end
	end)
end)
local function enPantalla(p) -- dónde se ve ese punto del mundo
	local c = j.d.camara
	local l, vp = c.CFrame:PointToObjectSpace(p), c.ViewportSize
	local t = math.tan(math.rad(c.FieldOfView) / 2)
	return (l.X / -l.Z / t / (vp.X / vp.Y) + 1) / 2 * vp.X, (1 - l.Y / -l.Z / t) / 2 * vp.Y
end
local function tocar(x, y) -- un toque corto
	e.energia, e.recargas = 200, {}
	M.avanzar(1.2)
	ultimo, cerca = nil, nil
	local d = M.dedo(j, x, y)
	M.avanzar(0.08)
	d.soltar()
	M.avanzar(0.7)
	return ultimo
end
-- Dos centinelas quietos en la explanada de las ruinas; los demás, lejos.
local function suyo(fn) local v M.lanzarEn(j, function() v = fn() end) return v end -- como lo ve su aparato
local suyos = {}
for _, m in Enemigos.lista() do
	if m.tipo == "Centinela" and #suyos < 2 then table.insert(suyos, m) else m.pos, m.casa = v3(m.pos.X, m.pos.Y, m.pos.Z - 900), v3(m.pos.X, m.pos.Y, m.pos.Z - 900) end
end
local uno, otro = suyos[1], suyos[2]
local X, Z = 118, 70 -- campo abierto
local function poner(m, x, z)
	m.pos, m.casa, m.objetivo, m.vida, m.vidaMax = v3(x, m.pos.Y, z), v3(x, m.pos.Y, z), nil, 1e6, 1e6
	m.raiz.CFrame = M.CFrame.new(x, m.info.altura / 2, z) -- lejos de todos no se mueve solo
end
-- La cámara va detrás, viendo hacia `grados` (0 = al fondo, -Z; 90 = a la derecha, +X).
local mira = 0
M.camaraDe[j] = function(r)
	local a = math.rad(mira)
	local hacia = v3(math.sin(a), 0, -math.cos(a))
	local p = r.Position - hacia * 13 + v3(0, 6, 0)
	return M.CFrame.lookAt(p, r.Position + hacia * 4 + v3(0, 1.5, 0))
end
local function yo(x, z, grados)
	teletransportar(j, x, z)
	mira = grados or 0
	local a = math.rad(mira)
	mirar(j, v3(x + math.sin(a) * 50, 3, z - math.cos(a) * 50))
	M.avanzar(0.4)
end
local function hacia(m) local r = raiz(j).Position return v3(m.pos.X - r.X, 0, m.pos.Z - r.Z).Unit end
local function apunta(d, m) return d ~= nil and d.dir:Dot(hacia(m)) > 0.97 end

-- arma
darReliquia(j, "Espada", 1)
poner(uno, X, Z - 9) poner(otro, X + 9, Z - 4)
yo(X, Z)
local d = tocar(420, 60)
revisar("Tocar la pantalla le pega al que tienes enfrente", apunta(d, uno) and uno.vida < 1e6 and d.i == 1, `{1e6 - uno.vida} de daño`)
local quien = uno.vida
local x, y = enPantalla(otro.raiz.Position)
d = tocar(x, y)
revisar("Tocar a otro enemigo le pega a ése", apunta(d, otro) and otro.vida < 1e6, `({math.floor(x)}, {math.floor(y)}) {1e6 - otro.vida} de daño`)
d = tocar(420, 60)
revisar("…y los siguientes toques siguen con él, no brincan al de antes", apunta(d, otro))
poner(uno, X, Z - 9) poner(otro, X + 200, Z)
M.avanzar(2)
yo(X, Z)
local alcance = Hab.Familias.Espada.habilidades[1].alcance + uno.info.radio
local lejos = alcance + 3
poner(uno, X, Z - lejos)
M.avanzar(0.3)
d = tocar(420, 60)
revisar("Si el arma se queda corta por poco, da un paso y pega", uno.vida < 1e6 and raiz(j).Position.Z < Z - 1.5, `a {math.floor(lejos)} studs, avanzó {math.floor((Z - raiz(j).Position.Z) * 10) / 10} y quitó {1e6 - uno.vida}`)
poner(uno, X, Z - alcance - 25)
yo(X, Z)
d = tocar(420, 60)
revisar("…pero si está lejos no sale volando hacia él", raiz(j).Position.Z > Z - 0.5 and uno.vida == 1e6)

-- poder
for _, f in Hab.Orden do
	local c = Hab.Familias[f].cerca
	if c then
		darReliquia(j, f, 1)
		poner(uno, X, Z - 6 - uno.info.radio) poner(otro, X + 200, Z)
		yo(X, Z)
		bolas = 0
		d = tocar(420, 60)
		local pega, con, deCerca = 1e6 - uno.vida, cerca, bolas
		poner(uno, X, Z - 30)
		yo(X, Z)
		bolas = 0
		d = tocar(420, 60)
		M.avanzar(0.6)
		revisar(`{f}: de cerca pega con su arma y de lejos lanza su poder`, con == true and pega > 0 and deCerca == 0 and cerca ~= true and uno.vida < 1e6 and apunta(d, uno), `{pega} de cerca, {1e6 - uno.vida} de lejos`)
	end
end

-- caminar de lado y lanzar: ya no sale hacia donde camina el personaje
darReliquia(j, "Fuego", 1)
poner(uno, X, Z + 300) poner(otro, X, Z + 300)
yo(X, Z)
local r = robot(j)
r.destino, r.cerca = v3(X + 60, 3, Z), 1
M.avanzar(1)
e.recargas, e.energia = {}, 200
local va = raiz(j).CFrame.LookVector
atacar(j, 1) M.avanzar(0.3)
revisar("Caminando de lado, el poder sale hacia donde ve la cámara", va.X > 0.9 and ultimo.dir.Z < -0.97, `camina hacia {va}, lanza hacia {ultimo.dir}`)

-- mirada fija
r.destino = nil
yo(X, Z)
-- El dibujo de la misión también es una mira: el botón es el de más a la derecha.
local function boton(t)
	local es = nil
	for _, q in M.foto({ gui = j, soloPantalla = true }) do
		if q.t == t and (not es or q.x > es.x) then es = q end
	end
	return es
end
local b = boton("🎯")
local dedo = M.dedo(j, b.x + b.w / 2, b.y + b.h / 2) M.avanzar(0.05) dedo.soltar() M.avanzar(0.4)
revisar("El botón 🎯 fija la mirada y pone una mira en el centro", M.ajustesDe(j).RotationType == M.Enum.RotationType.CameraRelative and j.PlayerGui.Mira:GetChildren()[1].Visible)
r.destino = v3(X + 60, 3, Z)
M.avanzar(1)
va = raiz(j).CFrame.LookVector
local avanza = raiz(j).Position.X - X
revisar("Con la mirada fija caminas de lado sin voltear", va.Z < -0.99 and avanza > 5, `camina {math.floor(avanza)} studs a la derecha viendo hacia {va}`)
e.recargas, e.energia = {}, 200
atacar(j, 1) M.avanzar(0.3)
revisar("…y el poder sale hacia el centro de la pantalla", ultimo.dir.Z < -0.99, tostring(ultimo.dir))
r.destino = nil
-- hay uno pegado a tu derecha, pero tú ves al fondo
yo(X, Z)
poner(uno, X + 8, Z) M.avanzar(0.2)
d = tocar(420, 60)
revisar("Con la mirada fija mandas tú: no se va solo con el de al lado", d.dir.Z < -0.97, tostring(d.dir))
poner(uno, X + 1.5, Z - 28) M.avanzar(0.2)
d = tocar(420, 60)
revisar("…y si lo tienes casi en la mira, sí le atina", apunta(d, uno) and uno.vida < 1e6)
hum(j).Health = 0
M.avanzar(7)
revisar("Al reaparecer la mirada sigue fija y la cámara a un lado", vivo(j) and M.ajustesDe(j).RotationType == M.Enum.RotationType.CameraRelative and suyo(function() return hum(j).CameraOffset.X end) > 1)
dedo = M.dedo(j, b.x + b.w / 2, b.y + b.h / 2) M.avanzar(0.05) dedo.soltar() M.avanzar(0.4)
revisar("Otra vez 🎯 y todo vuelve a la normalidad", M.ajustesDe(j).RotationType == M.Enum.RotationType.MovementRelative and suyo(function() return hum(j).CameraOffset.X end) == 0 and not j.PlayerGui.Mira:GetChildren()[1].Visible)
-- en PC, además, el ratón se queda en el centro
UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
cam.ViewportSize = { X = 1280, Y = 720 }
M.avanzar(0.3)
M.tecla(j, "LeftControl") M.avanzar(0.3)
revisar("En PC, Ctrl fija la mirada y centra el ratón", suyo(function() return UIS.MouseBehavior end) == M.Enum.MouseBehavior.LockCenter and not suyo(function() return UIS.MouseIconEnabled end))
M.pulsar(j, "Menu") M.avanzar(0.3)
revisar("…al abrir el menú se vuelve a ver el ratón", suyo(function() return UIS.MouseIconEnabled end))
M.pulsar(j, "Menu") M.avanzar(0.3)
M.tecla(j, "LeftControl") M.avanzar(0.3)
revisar("…y otra vez Ctrl lo suelta", suyo(function() return UIS.MouseBehavior end) == M.Enum.MouseBehavior.Default and suyo(function() return UIS.MouseIconEnabled end))

-- letreros
UIS.PreferredInput = M.Enum.PreferredInput.Touch
cam.ViewportSize = { X = 844, Y = 390 }
poner(uno, X, Z - 9)
yo(X, Z)
M.avanzar(0.3)
revisar("Una flecha señala a quien le vas a pegar", j.PlayerGui.Marca.Enabled and j.PlayerGui.Marca.Adornee == uno.raiz)
local nuevo = M.entrar("Beto")
robot(nuevo)
M.palanca(nuevo)
M.avanzar(3)
teletransportar(nuevo, X, Z) M.avanzar(0.5)
local function lee(k, t) for _, q in M.foto({ gui = k, soloPantalla = true }) do if string.find(q.t, t, 1, true) then return true end end return false end
revisar("Al primer enemigo cercano, un letrero enseña a golpear", lee(nuevo, "Toca la pantalla para golpear") and not lee(j, "Toca la pantalla para golpear"))
fin()
