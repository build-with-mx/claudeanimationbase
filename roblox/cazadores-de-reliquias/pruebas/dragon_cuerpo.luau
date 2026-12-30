-- El Dragón de Jade: lo que se ve en el aparato de quien pelea coincide con lo que el servidor dice que pasa. Donde pega es donde
-- se ve, y donde se ve es donde le pegan.
M.ponerModelos({ JefeDragon = piezasDe("JefeDragon") })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeDragon
local uno = M.entrar("Ana")
robot(uno)
M.avanzar(3)
local info = Config.Enemigos.JefeDragon
local VEL = info.velocidad
info.velocidad = 0
local C = v3(BASES.JefeDragon.X, 0, BASES.JefeDragon.Z)
local function servidor(f) M.lanzarEn("servidor", f) end
-- `a`: cuánto al frente de él (mira hacia +Z al empezar); `l`: cuánto a su derecha
local function en(a, l) return v3(C.X - l, 0, C.Z + a) end
local function sitio(a, l) local p = en(a, l) robots[uno].destino = nil teletransportar(uno, p.X, p.Z) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeDragon") end
local function seg(x) return string.format("%.2f", x) end
local function cuerpo() return M.workspace.Efectos:FindFirstChild("CuerpoJefeDragon") end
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

revisar("Sin nadie en su patio es la estatua dormida", jefe():GetAttribute("Despierto") ~= true)
sitio(50, 0)
M.avanzar(2.5) -- primero se cierra su cortina
J.estado(uno).entidad.invulnerable = 1e9
revisar("Al entrar alguien, despierta", jefe():GetAttribute("Despierto") == true)
M.avanzar(6) -- hasta que acabe de levantarse
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeDragon" then m = x end end
local piso = m.casa.Y
local function quieto() m.pos, m.mira, m.ocupado, m.listo = v3(C.X, m.pos.Y, C.Z), v3(0, 0, 1), 0, 1e9 end
local t0 = 0
local function lanzar(lista, i, furia)
	quieto()
	M.avanzar(2.5)
	servidor(function()
		t0 = M.tiempo()
		Plan[lista][i](m, J.posicion(uno), Tacticas.ahora(m), furia or false) -- la hora de él: su reloj va más aprisa
		m.listo = 1e9
	end)
end
local function gesto(nombre, segundos)
	quieto()
	M.avanzar(2.5)
	servidor(function()
		t0 = M.tiempo()
		Tacticas.anunciar(m, nombre, segundos)
		m.ocupado, m.listo = Tacticas.ahora(m) + segundos + 1, 1e9
	end)
end
local function hasta(t) M.avanzar(math.max(0, t0 + t / m.ritmo - M.tiempo())) m.listo = 1e9 end -- `t`: en su reloj, que va más aprisa
local function descansa() M.avanzar(7) m.listo = 1e9 end
-- la cabeza tendida al alcance de una espada: a 25 por delante de su centro y pegada al piso
local function tendida()
	local p = pieza("Cabeza")
	if not p then return false, "sin cabeza" end
	local frente = plano(p.Position - m.pos):Dot(m.mira)
	return math.abs(frente - 25) <= 4 and p.Position.Y - piso < 7, `a {seg(frente)} y {seg(p.Position.Y - piso)} de alto`
end

-- ===== de estatua =====
revisar("Su cuerpo se dibuja", cuerpo() ~= nil and pieza("Cabeza") ~= nil)
revisar("En calma no trae cristales, grietas, plumas de luz ni el aro de la perla", ninguna({ "^Cristal", "^Grieta", "^AlaLuz", "^AroPerla" }) == 0, ninguna({ "^Cristal", "^Grieta", "^AlaLuz", "^AroPerla" }))
revisar("…y sí su peto, sus tejas y sus estandartes", #vistas("^PlacaPecho") > 0 and #vistas("^Teja") >= 3 and #vistas("^Estandarte") >= 6)

-- ===== camina: las patas pisan =====
do
	local PATAS = { "GarraI", "GarraD", "PataI", "PataD" }
	local function seguir(segundos)
		local traza = {}
		for _, n in PATAS do traza[n] = {} end
		for _ = 1, segundos // 0.04 do
			M.avanzar(0.04)
			m.listo = 1e9
			for _, n in PATAS do local p = pieza(n) if p then table.insert(traza[n], p.Position) end end
		end
		local peor, pasos, flota = 0, 1e9, 0
		for _, n in PATAS do
			local lista = traza[n]
			local bajo = 1e9
			for _, p in lista do bajo = math.min(bajo, p.Y) end
			local ancla, dados = nil, 0
			for _, p in lista do
				if p.Y < bajo + 0.12 then
					if not ancla then ancla = p dados += 1 end
					peor = math.max(peor, plano(p - ancla).Magnitude)
				else
					ancla = nil
				end
			end
			pasos = math.min(pasos, dados)
			flota = math.max(flota, math.abs(bajo - piso - (if string.find(n, "Garra") then 1.25 else 2.56)))
		end
		return peor, pasos, flota
	end
	sitio(70, 0)
	m.pos, m.mira = v3(C.X, m.pos.Y, C.Z - 40), v3(0, 0, 1)
	M.avanzar(3)
	local de = m.pos
	info.velocidad = VEL
	M.avanzar(0.6)
	local peor, pasos, flota = seguir(4)
	info.velocidad = 0
	revisar("Caminando avanza de verdad", plano(m.pos - de).Magnitude > 25, seg(plano(m.pos - de).Magnitude))
	revisar("Cada pata da sus pasos (3 o más en 4 s)", pasos >= 3, pasos)
	revisar("Mientras pisa, ninguna pata patina más de 1.5 studs", peor <= 1.5, seg(peor))
	revisar("Y pisan en el piso: ni flotan ni lo atraviesan", flota <= 0.4, seg(flota))
	quieto()
	M.avanzar(2)
	sitio(4, 44) -- gira en su lugar casi un cuarto de vuelta, a mirar a quien se le fue al costado
	peor, pasos = seguir(2.5)
	revisar("Al girar en su lugar también da pasos, sin patinar", pasos >= 2 and peor <= 1.5, `{pasos} pasos, patina {seg(peor)}`)
end
descansa()

-- ===== el aliento: acaba jadeando con la cabeza en el piso =====
sitio(44, 4)
lanzar("calma", 3)
hasta(1.1 + 1.5 + 0.9)
do
	local bien, como = tendida()
	revisar("Jadeando tras el aliento, la cabeza está en el piso a 25 por delante", bien, como)
end
descansa()

-- ===== una campana: aturdido =====
sitio(40, 0)
gesto("aturdido", 2.6)
hasta(1.9)
do
	local bien, como = tendida()
	revisar("Aturdido, la cabeza está en el piso a 25 por delante", bien, como)
end
descansa()

-- ===== la maza clavada =====
sitio(30, 4)
lanzar("calma", 4)
hasta(1 + 0.55 + 0.55 + 0.6 + 0.5)
do
	local a, p = jefe():GetAttribute("PuntoC"), pieza("Cola5")
	local lejos = if a and p then plano(p.Position - a).Magnitude else 99
	revisar("La maza está clavada donde dice el servidor (a 3 o menos)", lejos <= 3 and p.Position.Y - piso < 6, `a {seg(lejos)}, alto {p and seg(p.Position.Y - piso)}`)
end
descansa()

-- ===== el salto: cae con las cuatro patas =====
sitio(40, 0)
lanzar("calma", 5)
hasta(1.25 + 0.2)
do
	local peor = 0
	for _, n in { "GarraI", "GarraD", "PataI", "PataD" } do
		local p = pieza(n)
		peor = math.max(peor, math.abs(p.Position.Y - piso - (if string.find(n, "Garra") then 1.25 else 2.56)))
	end
	revisar("Al caer del salto las cuatro patas pisan (a 1 o menos del piso)", peor <= 1, seg(peor))
end
descansa()
M.avanzar(3)

-- ===== enfurecido =====
servidor(function() m.fase = 2 Plan.cambio(m, Tacticas.ahora(m)) m.listo = 1e9 end)
M.avanzar(8)
m.listo = 1e9
revisar("Enfurecido ya no trae peto, tejas ni estandartes", ninguna({ "^PlacaPecho", "^Teja", "^Estandarte" }) == 0, ninguna({ "^PlacaPecho", "^Teja", "^Estandarte" }))
revisar("…y sí cristales, grietas, plumas de luz y el aro de la perla", #vistas("^Cristal") > 0 and #vistas("^Grieta") > 0 and #vistas("^AlaLuz") >= 6 and #vistas("^AroPerla") > 0,
	`{#vistas("^Cristal")} {#vistas("^Grieta")} {#vistas("^AlaLuz")} {#vistas("^AroPerla")}`)

-- ===== la perla cazadora =====
sitio(34, 6)
lanzar("furia", 2, true)
hasta(0.8 + 1.1)
do
	local a, p = jefe():GetAttribute("PuntoP"), pieza("Perla")
	local lejos = if a and p then plano(p.Position - a).Magnitude else 99
	revisar("La perla suelta anda donde dice el servidor (a 2 o menos)", jefe():GetAttribute("Caza") == true and lejos <= 2, seg(lejos))
	-- quien la huye se mueve: si se le queda encima sin moverse, la perla no vuelve a descargar
	for i = 1, 60 do if jefe():GetAttribute("Caza") ~= true then break end if i % 3 == 0 then sitio(34, if i % 6 == 0 then 12 else -12) end M.avanzar(0.5) m.listo = 1e9 end
	M.avanzar(1.2)
	local pecho = pieza("Cuello1")
	p = pieza("Perla")
	revisar("Al acabar de cazar regresa a su pecho", jefe():GetAttribute("Caza") ~= true and (p.Position - pecho.Position).Magnitude < 10, seg((p.Position - pecho.Position).Magnitude))
end
descansa()

-- ===== la caída del cielo =====
sitio(34, 0)
lanzar("furia", 8, true)
hasta(0.9 + 1.2)
do
	local bajo = 1e9
	for _, p in vistas(".") do bajo = math.min(bajo, p.Position.Y - piso) end
	revisar("Mientras vuela no se le ve el cuerpo", jefe():GetAttribute("Vuela") == true and bajo > 200, seg(bajo))
	hasta(0.9 + 2.25 + 1)
	local p = pieza("Cadera")
	revisar("Y cae: queda hundido en el piso", jefe():GetAttribute("Vuela") ~= true and p.Position.Y - piso < 12, seg(p.Position.Y - piso))
end
descansa()

-- ===== su final =====
servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e7, J.estado(uno).entidad, "Lanza") end)
M.avanzar(10)
local sobra = 0
for _, p in M.workspace.Efectos:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 0.99 and plano(p.Position - C).Magnitude < 90 and p.Position.Y > -40 and p.Position.Y < 3000 then sobra += 1 end
end
revisar("Muerto no queda nada suyo", cuerpo() == nil and sobra == 0, `{sobra} piezas`)
local quejas = {}
for _, x in M.avisos do if string.find(tostring(x), "[jefe]", 1, true) then table.insert(quejas, tostring(x)) end end
revisar("Su guion no dejó quejas en la consola", #quejas == 0, quejas[1])
fin()
