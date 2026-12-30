-- El Dios Olvidado: lo que se ve en el aparato de quien pelea coincide con lo que el servidor dice que pasa. La estrella sale a donde
-- se le puede pegar, las manos pegadas están donde dice, la reliquia del recuerdo está en la mano alta, y cada fase enseña lo suyo.
-- PARTES: parte=calma | parte=furia | parte=fin
local PARTE = M.datos.parte
vestir("JefeDios")
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeDios
local efectos, efecto = {}, Combate.efecto
Combate.efecto = function(tipo, cerca, d)
	table.insert(efectos, { tipo = tipo, t = M.tiempo(), d = d })
	return efecto(tipo, cerca, d)
end
local uno = M.entrar("Ana")
robot(uno)
M.avanzar(3)
local info = Config.Enemigos.JefeDios
info.velocidad = 0
local base = BASES.JefeDios
local function servidor(f) M.lanzarEn("servidor", f) end
local function sitio(a, l) local p = base * v3(-l, 0, a) robots[uno].destino = nil teletransportar(uno, p.X, p.Z) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeDios") end
local function seg(x) return string.format("%.2f", x) end
local function cuerpo() return M.workspace.Efectos:FindFirstChild("CuerpoJefeDios") end
local function vistas(patron) -- las piezas suyas con ese nombre que se ven
	local lista = {}
	local c = cuerpo()
	for _, p in if c then c:GetDescendants() else {} do
		if p:IsA("BasePart") and string.find(p.Name, patron) and p.Transparency < 0.99 and math.max(p.Size.X, p.Size.Y, p.Size.Z) > 0.5 then table.insert(lista, p) end
	end
	return lista
end
local function pieza(nombre) return vistas("^" .. nombre .. "$")[1] end
local function ninguna(lista) local n = 0 for _, x in lista do n += #vistas(x) end return n end
local function plano(v) return v3(v.X, 0, v.Z) end
local MARMOL = { "^Torso$", "^Cabeza$", "^Regazo$", "^MantoMedio$", "^MantoBajo$", "^Mascara$" }

-- los ataques sólo cuando se piden
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
for lista, ataques in suyos do
	for i in ataques do Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end
end
revisar("Sin nadie en su plaza está dormido", jefe():GetAttribute("Despierto") ~= true)
sitio(30, 0)
M.avanzar(3)
J.estado(uno).entidad.invulnerable = 1e9
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeDios" then m = x end end
servidor(function() Plan.alerta(m, M.tiempo()) m.listo = 1e9 end)
M.avanzar(5)
local piso = m.casa.Y
local function quieto()
	local p = base * v3(0, 0, 0)
	m.pos, m.mira, m.ocupado, m.listo = v3(p.X, m.pos.Y, p.Z), base:VectorToWorldSpace(v3(0, 0, 1)), 0, 1e9
end
local t0 = 0
local function lanzar(lista, i)
	servidor(quieto)
	sitio(26, 3)
	M.avanzar(2.5)
	servidor(function()
		t0 = M.tiempo()
		suyos[lista][i](m, J.posicion(uno), M.modulo("ServerScriptService/Juego/Tacticas").ahora(m), lista == "furia")
		m.listo = 1e9
	end)
end
local function gesto(nombre, segundos)
	servidor(quieto)
	M.avanzar(2.5)
	servidor(function()
		t0 = M.tiempo()
		Tacticas.anunciar(m, nombre, segundos)
		m.ocupado, m.listo = M.tiempo() + segundos + 1, 1e9
	end)
end
local function hasta(t) M.avanzar(math.max(0, t0 + t - M.tiempo())) m.listo = 1e9 end
local function descansa(s) M.avanzar(s or 4) m.listo = 1e9 end
local function salio(tipo) for i = #efectos, 1, -1 do if efectos[i].tipo == tipo and efectos[i].t >= t0 then return efectos[i] end end return nil end
-- la estrella afuera: a menos de 5 de alto y a 10 (±3) por delante de su centro
local function estrella()
	local p = pieza("Nucleo")
	if not p then return false, "sin estrella" end
	local frente = plano(p.Position - m.pos):Dot(m.mira)
	return p.Position.Y - piso < 5 and math.abs(frente - 10) <= 3, `a {seg(frente)} al frente y {seg(p.Position.Y - piso)} de alto`
end
-- la reliquia del recuerdo, en la mano alta
local function enLaMano(cual)
	local r, mano = pieza("Reliquia" .. cual), pieza("ManoAltaD")
	if not r or not mano then return false, "falta" end
	local d = (r.Position - mano.Position).Magnitude
	return d <= 6.5, `a {seg(d)}`
end
local function aFase2()
	servidor(function() m.fase = 2 m.raiz:SetAttribute("Fase", 2) m.raiz:SetAttribute("Noche", true) m.listo = 1e9 end)
	M.avanzar(2)
end

revisar("Su cuerpo se dibuja", cuerpo() ~= nil and pieza("Cabeza") ~= nil and pieza("ManoAltaD") ~= nil)
revisar("En calma no se ve nada de la noche ni las manos de sombra", ninguna({ "^Noche", "^Sombra" }) == 0, ninguna({ "^Noche", "^Sombra" }))
revisar("…y sí su máscara y su mármol", ninguna(MARMOL) >= 6, ninguna(MARMOL))

if PARTE == "calma" or not PARTE then
	lanzar("calma", 1)
	hasta(1.1 - 0.06)
	do local bien, como = enLaMano("Cubo") revisar("Bloques: al pegar, el cubo está en la mano alta", bien, como) end
	descansa()

	lanzar("calma", 2)
	hasta(1.4 - 0.06)
	do local bien, como = enLaMano("Engrane") revisar("Rueda: al empezar, el engrane está en la mano alta", bien, como) end
	do
		local a = salio("aspas")
		local peor = 0
		for _, t in { 2.2, 3.4, 4.6, 5.8 } do
			hasta(t)
			local luna = pieza("LunaD")
			if a and luna then
				local va = M.CFrame.Angles(0, math.rad(a.d.aspas[1].vel * (t - 1.4)), 0) * a.d.dir
				local suya = plano(luna.CFrame.UpVector)
				local grados = if suya.Magnitude > 0.5 then math.deg(math.acos(math.clamp(suya.Unit:Dot(va), -1, 1))) else 180
				peor = math.max(peor, grados)
			else
				peor = 999
			end
		end
		revisar("Rueda: la costura del anillo señala el hueco de los rayos (±6°)", peor <= 6, seg(peor))
		local luna = pieza("LunaD")
		revisar("…y el anillo va acostado alrededor del manto", luna ~= nil and math.abs(luna.CFrame.LookVector.Y) > 0.9, luna and seg(luna.CFrame.LookVector.Y))
	end
	hasta(1.4 + 5 + 1.6)
	do local bien, como = estrella() revisar("Rendido tras la rueda: la estrella sale a donde se le pega", bien, como) end
	descansa(4.5)

	lanzar("calma", 3)
	hasta(1 - 0.06)
	do local bien, como = enLaMano("Espada") revisar("Filo: al cortar, la espada está en la mano alta", bien, como) end
	descansa()

	lanzar("calma", 4)
	do
		local peor = 0
		for _, t in { 1.55 + 0.4, 1.55 + 1.3, 1.55 + 2.2 } do
			hasta(t)
			local a = jefe():GetAttribute("PuntoM")
			for _, n in { "ManoMediaD", "ManoMediaI" } do
				local p = pieza(n)
				peor = math.max(peor, if a and p then plano(p.Position - a).Magnitude else 99)
			end
		end
		revisar("Palmada: las manos pegadas están donde dice el servidor (a 5 o menos)", peor <= 5, seg(peor))
	end
	descansa(5)

	gesto("aturdido", 3.2)
	hasta(2)
	do local bien, como = estrella() revisar("Aturdido: la estrella sale a donde se le pega", bien, como) end
	descansa(5)
end

if PARTE == "furia" or not PARTE then
	aFase2()
	revisar("Enfurecido no se ve la máscara ni el mármol", ninguna(MARMOL) == 0, ninguna(MARMOL))
	revisar("…y sí la noche y las seis manos de sombra", #vistas("^Noche") >= 5 and #vistas("^Sombra%a+$") >= 6, `{#vistas("^Noche")} y {#vistas("^Sombra%a+$")}`)

	lanzar("furia", 3) -- la palmada con eco
	hasta(1.55 + 0.8 + 0.05)
	do
		local a = jefe():GetAttribute("PuntoN")
		local peor = 0
		for _, n in { "SombraMediaD", "SombraMediaI" } do
			local p = pieza(n)
			peor = math.max(peor, if a and p then plano(p.Position - a).Magnitude else 99)
		end
		revisar("Palmada enfurecida: las manos de sombra aplastan donde dice el servidor (a 5 o menos)", peor <= 5, seg(peor))
	end
	descansa(5)

	lanzar("furia", 2)
	hasta(1.05 - 0.06)
	do local bien, como = enLaMano("Pluma") revisar("Constelación: al caer las estrellas, la pluma está en la mano alta", bien, como) end
	descansa(5)

	lanzar("furia", 4) -- la semilla
	hasta(1 + 1.5)
	do
		local hay = false
		for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("Planta") == "CristalJadeDios" then hay = true end end
		revisar("Semilla: con el cristal plantado, el jade no anda en su vuelta", (not hay) or pieza("ReliquiaJade") == nil, `cristal {hay}, jade {pieza("ReliquiaJade") ~= nil}`)
		revisar("…y sí hay cristal plantado para probarlo", hay)
	end
	descansa(3)

	-- vuelve a empezar: todo como al principio
	servidor(function() Plan.vuelve(m) m.fase = 1 m.raiz:SetAttribute("Fase", 1) m.listo = 1e9 end)
	M.avanzar(3)
	revisar("Al volver a empezar regresan la máscara y el mármol, y se va la noche", ninguna(MARMOL) >= 6 and ninguna({ "^Noche", "^Sombra" }) == 0, `{ninguna(MARMOL)} y {ninguna({ "^Noche", "^Sombra" })}`)
	do
		local a, b = pieza("LunaD"), pieza("LunaI")
		revisar("…y el disco está otra vez entero", a ~= nil and b ~= nil and (a.Position - b.Position).Magnitude < 13, a and b and seg((a.Position - b.Position).Magnitude))
	end
end

if PARTE == "fin" or not PARTE then
	servidor(function() Plan.alerta(m, M.tiempo()) m.listo = 1e9 end)
	M.avanzar(3)
	aFase2()
	servidor(quieto)
	M.avanzar(1)
	servidor(function() t0 = M.tiempo() m.vida = m.vidaMax * 0.11 end)
	M.avanzar(0.3)
	do
		local peor, veces = 99, 0
		for _, t in { 2.4, 4, 5.6, 7.2, 8 } do
			hasta(t)
			local n, estrellaP = 0, pieza("Nucleo")
			for _, p in vistas("^Mano%a+$") do
				-- tapar = estar por delante de ella (a 9 o menos) y, vista de frente, a 9 o menos de su centro
				local d = if estrellaP then p.Position - estrellaP.Position else v3(99, 99, 99)
				local frente = plano(d):Dot(m.mira)
				if frente > 0 and frente <= 9 and (d - m.mira * frente).Magnitude <= 9 then n += 1 end
			end
			peor = math.min(peor, n)
			veces += 1
		end
		revisar("Último recuerdo: las manos tapan la estrella hasta el final (4 o más, por delante)", peor >= 4, `{peor} en {veces} miradas`)
	end
	hasta(8.5 + 2.5)
	do local bien, como = estrella() revisar("Vacío: la estrella sale a donde se le pega", bien, como) end
	servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end)
	M.avanzar(7)
	revisar("Al morir no queda nada suyo", cuerpo() == nil)
end
fin()
