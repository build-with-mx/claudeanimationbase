-- Un mono: toca botones al azar, golpea, usa letreros, viaja, compra, cae, gira el celular, se sale y vuelve a entrar… y a cada rato se calma
-- y se revisa que nada se quedó atorado: que se vea la pantalla, que la cámara regrese, que se pueda caminar y golpear. Lo que un jugador
-- reportaría como «me trabé».
-- semilla=n  minutos=n (del juego)  gente=n (cuántos monos a la vez)  dueno=1 (el primero, con todo al máximo)  aparato=celular|tableta|pc
-- donde=valle (sin salir del valle nevado)
-- red=lenta (aparato nuevo: los dibujos tardan 25 s y las texturas 90) o red=mala (nunca llegan)  datos=1 (a ratos no se puede guardar)
-- historia=1 (cuenta todo lo que hicieron)  botones=1 (qué botones alcanzaron a tocar)
-- PARTES: semilla=1,minutos=3 | semilla=2,dueno=1,minutos=3 | semilla=3,aparato=tableta,datos=1,minutos=3 | semilla=4,aparato=pc,ping=0.2,minutos=3 | semilla=5,gente=3,minutos=2 | semilla=6,red=lenta,minutos=2 | semilla=7,idioma=en,minutos=2 | semilla=8,idioma=pt,minutos=2 | semilla=9,gente=3,donde=valle,minutos=2
-- MINUTOS: 9
local D = M.datos
local MINUTOS, GENTE, aparato = tonumber(D.minutos) or 5, tonumber(D.gente) or 1, D.aparato or "celular"
local s = (tonumber(D.semilla) or 1) * 7919 % 53125
local function suerte() s = (s * 171 + 11213) % 53125 return s / 53125 end -- 0…1
local function uno(l) return l[math.floor(suerte() * #l) + 1] end

M.ponerVentas({ Monedas1 = 501, Monedas2 = 502, Monedas3 = 503, Pase_Dragon = 601, Pase_Cosmos = 602 })
local deQuien = if D.red then vestirNuevo() else nil
M.sinPortada = D.red == nil
M.iniciar(FUENTES)
M.avanzar(1)
if deQuien then M.internet = internet(deQuien, if D.red == "lenta" then { imagen = 25, paquete = 90, malla = 6, sonido = 20 } else { imagen = -1, paquete = -1, malla = 6, sonido = -1 }) end
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local TAMANOS = { celular = { { 896, 414 }, { 667, 375 }, { 568, 320 } }, tableta = { { 1180, 820 }, { 1024, 768 } }, pc = { { 1920, 1080 }, { 1280, 720 } } }
local function pantalla(t) M.workspace.CurrentCamera.ViewportSize = { X = t[1], Y = t[2] } end
M.servicios.UserInputService.PreferredInput = if aparato == "pc" then M.Enum.PreferredInput.KeyboardAndMouse else M.Enum.PreferredInput.Touch
pantalla(TAMANOS[aparato][1])
local usos = contarUsos()
local hecho, veces, tocados = {}, {}, {}
-- Cada mono: j (quién), r (sus piernas), id.
local monos = {}
local function entra(m)
	m.j = M.entrar(m.nombre, m.id)
	m.r = robot(m.j)
end
for i = 1, GENTE do
	local m = { nombre = ({ "Ana", "Beto", "Caro", "Dani", "Eva" })[i], id = if i == 1 and D.dueno then M.DUENO else 900 + i }
	entra(m)
	monos[i] = m
end
M.avanzar(12)
if D.dueno then M.remoto(monos[1].j, "Probar", "todo") M.avanzar(3) end
local function anota(m, que)
	table.insert(hecho, string.format("%6.1f %s %s", M.tiempo(), m.nombre, que))
	local clase = string.match(que, "^%S+")
	veces[clase] = (veces[clase] or 0) + 1
end
local function enElla(m, f) local x M.lanzarEn(m.j, function() x = f(function(modulo) return M.modulo(`Players/{m.nombre}/PlayerScripts/{modulo}`) end) end) return x end
local function menuAbierto(m) return enElla(m, function(de) return de("Menu").abierto() end) end

local function sigue(m) -- si el juego lo sacó (no se pudo abrir su partida), vuelve a entrar cuando se pueda
	local n = 0
	while not m.j.Parent and n < 5 do
		n += 1
		anota(m, "lo sacaron")
		M.avanzar(math.max(2, M.datosCaidos - M.tiempo() + 2))
		entra(m)
		M.avanzar(4)
	end
end

-- ===== Lo que hace =====
local VALLE = { { 2000, 1720 }, { 2000, 1690 }, { 1942, 1690 }, { 1942, 1606 }, { 2062, 1684 }, { 2060, 1606 }, { 2000, 1566 }, { 1912, 1612 }, { 2094, 1633 }, { 2044, 1556 }, { 1993, 1625 } }
local SITIOS = {
	{ 0, 20 }, { -28, 14 }, { 20, 0 }, { 60, -40 }, { -150, 0 }, { 110, -48 }, -- el refugio
	{ -50, -174 }, { 48, -146 }, { -52, -324 }, { -126, -306 }, { 118, -314 }, { 0, -470 }, { -216, -260 }, { 216, -260 }, -- las ruinas
	{ 0, 120 }, { 82, 192 }, { 0, 300 }, { 60, 240 }, { 0, 280 }, { 10, 290 }, -- la zona roja
	{ 0, -540 }, { -300, -260 }, { 300, -260 }, { -1985, -560 }, { 1985, -560 }, { 2030, 560 }, { -2030, 560 }, { 2000, -1660 }, { -2000, -1660 }, -- con los jefes
	{ 158, -466 }, { 2000, 1720 }, { 1942, 1690 }, { 2000, 1566 }, -- la grieta y el valle nevado
}
if D.donde == "valle" then SITIOS = VALLE end
local function botones(m)
	local l, vp = {}, M.workspace.CurrentCamera.ViewportSize
	for _, q in M.foto({ gui = m.j, soloPantalla = true }) do
		local x, y = q.x + q.w / 2, q.y + q.h / 2
		if (q.clase == "TextButton" or q.clase == "ImageButton") and x > 0 and y > 0 and x < vp.X and y < vp.Y then table.insert(l, q) end
	end
	return l
end
local function toque(m, x, y, que)
	local d = M.dedo(m.j, x, y)
	M.avanzar(0.05)
	d.soltar()
	anota(m, que .. if d.boton then ` → {d.boton.Name}` else "")
	if d.boton then tocados[d.boton.Name] = (tocados[d.boton.Name] or 0) + 1 end
end
local function boton(m)
	local q = uno(botones(m))
	if q and (q.nombre ~= "Cerrar" or suerte() < 0.3) then
		toque(m, q.x + q.w / 2, q.y + q.h / 2, `botón {q.nombre or ""} «{string.sub(q.t or "", 1, 18)}»`)
	end
end
local ACCIONES = {
	{ 30, boton },
	{ 6, function(m) anota(m, "menú") M.pulsar(m.j, "Menu") end },
	{ 6, function(m) -- se mete al menú y le pica a todo
		if not menuAbierto(m) then M.pulsar(m.j, "Menu") M.avanzar(0.6) end
		anota(m, "explora")
		for _ = 1, 14 do
			if #M.errores > 0 then break end
			boton(m)
			M.avanzar(0.3)
		end
	end },
	{ 14, function(m)
		local vp = M.workspace.CurrentCamera.ViewportSize
		toque(m, vp.X * (0.45 + 0.3 * suerte()), vp.Y * (0.3 + 0.3 * suerte()), "toque")
	end },
	{ 8, function(m) local c = uno({ "Habilidad2", "Habilidad3", "Habilidad4", "Esquivar", "Cambiar", "Fijar", "PasoVeloz" }) if pcall(M.pulsar, m.j, c) then anota(m, "control " .. c) end end },
	{ 9, function(m) local c = M.casillas(m.j) local i = math.floor(suerte() * 9) + 1 if c[i] and vivo(m.j) then M.tocarBarra(m.j, i) anota(m, `casilla {i} {c[i].Name}`) end end },
	{ 10, function(m)
		if vivo(m.j) then
			local a, d = suerte() * 6.28, 6 + suerte() * 26
			m.r.destino, m.r.cerca = plano(raiz(m.j).Position) + v3(math.cos(a) * d, 0, math.sin(a) * d), 2
			anota(m, `camina a {math.floor(m.r.destino.X)}, {math.floor(m.r.destino.Z)}`)
		end
	end },
	{ 4, function(m)
		if vivo(m.j) then
			local p = uno(SITIOS)
			m.r.destino = nil
			teletransportar(m.j, p[1], p[2])
			anota(m, `viaja a {p[1]}, {p[2]}`)
		end
	end },
	{ 10, function(m) if M.enfrente[m.j] then anota(m, `letrero {M.enfrente[m.j].ActionText}`) M.usar(m.j) end end },
	{ if GENTE > 1 then 8 else 0, function(m) -- le cae encima a otro
		local o = uno(monos)
		if o ~= m and vivo(m.j) and vivo(o.j) then
			local p = raiz(o.j).Position
			teletransportar(m.j, p.X + 5, p.Z)
			mirar(m.j, p)
			anota(m, "persigue a " .. o.nombre)
		end
	end },
	{ 2, function(m)
		local e = J.estado(m.j)
		if e and vivo(m.j) then anota(m, "cae") M.lanzarEn("servidor", function() e.entidad.invulnerable = 0 e.entidad.quitarVida(1e6, nil, nil) end) end
	end },
	{ if D.dueno then 0 else 1, function(m) -- se sale y al rato (o en seguida) vuelve
		anota(m, "sale")
		M.salir(m.j)
		M.avanzar(suerte() * 6)
		entra(m)
		M.avanzar(3)
		anota(m, "vuelve")
	end },
	{ if D.datos then 2 else 0, function(m) M.datosCaidos = M.tiempo() + 5 + suerte() * 25 anota(m, "datos caídos un rato") end },
	{ 2, function(m) local t = uno(TAMANOS[aparato]) pantalla(t) anota(m, `pantalla {t[1]}×{t[2]}`) end },
	{ 1, function(m) if J.estado(m.j) then M.lanzarEn("servidor", function() J.darMonedas(m.j, 900) J.darEsencias(m.j, 3) J.darExp(m.j, 800) end) anota(m, "regalo") end end },
}
local peso = 0
for _, a in ACCIONES do peso += a[1] end
local function algo(m)
	sigue(m)
	local x = suerte() * peso
	for _, a in ACCIONES do
		x -= a[1]
		if x < 0 then a[2](m) break end
	end
	-- las ventanas de compra de Roblox: a veces acepta y a veces la cierra
	for _, c in M.compras do
		if c.j.Parent then
			local si = suerte() < 0.5
			anota(m, `compra {c.pase or c.producto} {if si then "sí" else "no"}`)
			if c.pase then M.terminarCompra(c.j, c.pase, si) elseif si then M.cobrar(c.j, c.producto) end
		end
	end
	table.clear(M.compras)
	M.avanzar((0.1 + suerte() * 0.9) / GENTE)
end

-- ===== Y cómo queda =====
local revisadas, malas = 0, 0
local function mal(m, ok, que, detalle)
	revisadas += 1
	if ok then return end
	malas += 1
	if malas <= 6 then
		revisar(`{que} ({m.nombre})`, false, `{detalle or ""} a los {math.floor(M.tiempo())} s`)
		for i = math.max(1, #hecho - 24 * GENTE), #hecho do print("      " .. hecho[i]) end
	end
end
local PRADO = { { 118, 70 }, { 118, 110 }, { 124, -50 } }
local function calma()
	for _, m in monos do
		sigue(m)
		m.r.destino = nil
		if menuAbierto(m) then
			M.avanzar(1.5)
			local d = M.tocarNombre(m.j, "Cerrar")
			M.avanzar(1.5)
			mal(m, not menuAbierto(m), "La tacha cierra el menú", if d then "la tocó" else "no se ve")
			if menuAbierto(m) then M.pulsar(m.j, "Menu") M.avanzar(1.5) end
		end
	end
	for i, m in monos do
		M.avanzar(20, function() return vivo(m.j) end)
		mal(m, vivo(m.j), "Siempre vuelve a salir", `cuerpo {tostring(m.j.Character)}`)
		if vivo(m.j) then
			J.estado(m.j).entidad.invulnerable = M.tiempo() + 30
			teletransportar(m.j, PRADO[i][1], PRADO[i][2]) -- un prado tranquilo
		end
	end
	M.avanzar(13)
	local vp = M.workspace.CurrentCamera.ViewportSize
	for _, m in monos do
		local j = m.j
		if not vivo(j) then continue end
		mal(m, not menuAbierto(m), "El menú no se abre solo")
		mal(m, enElla(m, function(de) return de("Interfaz").gui.Enabled end), "La pantalla del juego está puesta")
		mal(m, enElla(m, function() return M.servicios.ProximityPromptService.Enabled end), "Los letreros de «usar» están prendidos")
		mal(m, not enElla(m, function(de) return de("Cine").dirigiendo() or de("Cine").viajando() end), "Ninguna escena se quedó con la cámara")
		local cam = enElla(m, function() local c = M.workspace.CurrentCamera return { c.CameraType.Name, c.FieldOfView } end)
		mal(m, cam[1] == "Custom" and math.abs(cam[2] - 70) < 0.5, "La cámara volvió a lo normal", `{cam[1]} {cam[2]}`)
		mal(m, j.CameraMaxZoomDistance > 100 or j.CameraMinZoomDistance < 1, "El zoom es libre", `{j.CameraMinZoomDistance}…{j.CameraMaxZoomDistance}`)
		mal(m, hum(j).WalkSpeed > 10 and not raiz(j).Anchored, "Puede caminar", `velocidad {hum(j).WalkSpeed}, anclado {tostring(raiz(j).Anchored)}`)
		local tapa = nil
		for _, q in M.foto({ gui = j, soloPantalla = true }) do
			if q.w * q.h > vp.X * vp.Y * 0.4 and q.bg and (q.bg[4] or 1) > 0.05 then tapa = `{q.nombre or q.clase} {math.floor(q.w)}×{math.floor(q.h)} {q.bg[4]}` end
		end
		mal(m, tapa == nil, "Nada tapa la pantalla", tapa)
		if atr(j, "Modo") ~= "arma" and atr(j, "Modo") ~= "poder" then M.tocarBarra(j, 1) M.avanzar(0.6) end
		local van = usos(j)
		for _ = 1, 3 do
			toque(m, vp.X * 0.55, vp.Y * 0.45, "golpe")
			M.avanzar(0.8)
		end
		mal(m, usos(j) > van, "Puede golpear", `modo {tostring(atr(j, "Modo"))}, arma {tostring(atr(j, "Arma"))}`)
	end
end

local hasta, vueltas = M.tiempo() + MINUTOS * 60, 0
while M.tiempo() < hasta and #M.errores == 0 and malas < 6 do
	for _ = 1, 50 * GENTE do
		algo(uno(monos))
		if #M.errores > 0 then break end
	end
	if #M.errores > 0 then break end
	calma()
	vueltas += 1
end
if #M.errores > 0 then
	print("   LO ÚLTIMO QUE HIZO:")
	for i = math.max(1, #hecho - 30), #hecho do print("      " .. hecho[i]) end
end
if D.historia then for _, x in hecho do print("   " .. x) end end
local l, nombres = {}, {}
for k, n in veces do table.insert(l, `{k} {n}`) end
for k in tocados do table.insert(nombres, k) end
table.sort(l)
table.sort(nombres)
if D.botones then print("   " .. table.concat(nombres, " ")) end
print(`   {vueltas} vueltas, {#hecho} cosas ({table.concat(l, ", ")}), {#nombres} botones distintos`)
revisar("El mono no encontró nada atorado", malas == 0 and vueltas > 0, `{revisadas} revisiones, {malas} mal`)
fin()
