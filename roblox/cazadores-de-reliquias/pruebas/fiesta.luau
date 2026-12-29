-- La fiesta: invitar, aceptar, no hacerse daño, salir, y que se te vaya el internet.
-- PARTES: parte=reglas | parte=regreso | parte=basura | parte=pantalla | parte=mapa | parte=aparatos,cuales=2-9 | parte=aparatos,cuales=1-1,letra=9,idioma=en | parte=aparatos,cuales=2-9,letra=9,idioma=en | parte=aparatos,cuales=2-9,letra=9,idioma=pt
if M.datos.cuales == "1-1" then M.conMuesca() end -- el primer aparato trae muesca: va solo, que eso no cambia a media partida
if M.datos.letra then M.letra = tonumber(M.datos.letra) end
M.invitan.todos = true
M.amigos["71|72"], M.amigos["71|74"] = true, true -- Ana es amiga de Beto y de Dani, no de Cata
M.iniciar(FUENTES)
M.avanzar(1)
local parte = M.datos.parte or "reglas"
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local F = Config.Fiesta
for _, x in Config.Enemigos do x.alerta = 0 end -- aquí sólo pelean ellos
local quienes, dicho = {}, {}
local function entra(nombre, id)
	local j = M.entrar(nombre, id)
	robot(j)
	dicho[j] = {}
	M.lanzarEn(j, function()
		M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(t) table.insert(dicho[j], t) end)
	end)
	return j
end
local function dijo(j, algo) -- ¿le salió un anuncio con eso?
	for _, t in dicho[j] do
		if string.find(t, algo, 1, true) then return true end
	end
	return false
end
local function callar() for j in dicho do dicho[j] = {} end end
local function pide(j, que, a) M.remoto(j, "Fiesta", que, a and a.UserId) M.avanzar(0.35) end
local function de(j) return atr(j, "Fiesta") end
local function juntos(a, b) return de(a) ~= nil and de(a) == de(b) end
local function pega(a, b, dano)
	hum(b).Health = hum(b).MaxHealth
	J.estado(b).entidad.golpeado = M.tiempo()
	local r
	M.lanzarEn("servidor", function() r = Combate.golpear(J.estado(a).entidad, J.estado(b).entidad, dano or 40, { familia = "Espada", rareza = 1, fuerza = 1 }) end)
	return r
end
local a, b, c = entra("Ana", 71), entra("Beto", 72), entra("Cata", 73)
M.avanzar(4)
local function alaRoja(...)
	for i, j in { ... } do teletransportar(j, -40 + i * 7, 180) end
	M.avanzar(2.2)
end
alaRoja(a, b, c)

if parte == "reglas" then
	revisar("Sin fiesta, en la zona roja sí se hacen daño", pega(a, b) > 0)
	pide(a, "invitar", b)
	revisar("Invitar no mete a nadie: falta que acepte", de(a) == nil and de(b) == nil and pega(a, b) > 0)
	revisar("A quien invita se le dice que ya se mandó", dijo(a, "Invitaste a Beto"))
	pide(c, "aceptar", a)
	revisar("Nadie entra con la invitación de otro", de(c) == nil and dijo(c, "ya se venció"))
	callar()
	pide(b, "aceptar", a)
	revisar("Al aceptar ya van juntos", juntos(a, b) and dijo(a, "Beto entró a tu fiesta") and dijo(b, "la fiesta de Ana"), `{de(a)}, {de(b)}`)
	revisar("Y no se hacen daño ni en la zona roja", pega(a, b) == 0 and pega(b, a) == 0)
	-- un ataque de verdad, y lo que ya venía ardiendo
	hum(b).Health = hum(b).MaxHealth
	mirar(a, raiz(b).Position)
	for _ = 1, 3 do M.remoto(a, "Usar", "Espada", 1, raiz(b).Position) M.avanzar(0.6) end
	revisar("Un ataque de verdad tampoco le quita vida", hum(b).Health == hum(b).MaxHealth, hum(b).Health)
	J.estado(b).entidad.arde, J.estado(b).entidad.ardeDano, J.estado(b).entidad.ardeDe = M.tiempo() + 3, 5, J.estado(a).entidad
	M.avanzar(2)
	revisar("Ni el fuego que ya traía de su compañero", hum(b).Health == hum(b).MaxHealth, hum(b).Health)
	revisar("A los demás sí les pegan, y ellos a cualquiera de la fiesta", pega(a, c) > 0 and pega(c, a) > 0 and pega(c, b) > 0)

	-- caben los que caben
	local d, e = entra("Dani", 74), entra("Eli", 75)
	M.avanzar(4)
	pide(b, "invitar", c) pide(c, "aceptar", b)
	revisar("Cualquiera de la fiesta puede invitar", juntos(a, c) and pega(c, a) == 0)
	pide(a, "invitar", d) pide(a, "invitar", e)
	pide(d, "aceptar", a)
	revisar("Con cuatro ya está llena", F.Tope == 4 and juntos(a, d))
	callar()
	pide(e, "aceptar", a)
	revisar("El quinto ya no cabe, y se le dice", de(e) == nil and dijo(e, "ya se llenó"))
	callar()
	pide(a, "invitar", e)
	revisar("Ni se le puede invitar", dijo(a, "ya está llena"))

	-- salir
	callar()
	pide(d, "salir")
	revisar("Salir te saca sólo a ti", de(d) == nil and juntos(a, b) and juntos(a, c) and dijo(a, "Dani salió") and dijo(d, "Saliste"))
	teletransportar(d, -20, 190) M.avanzar(1)
	revisar("Recién salido hay unos segundos de paz para separarse", pega(d, a) == 0 and pega(a, d) == 0)
	M.avanzar(F.Tregua + 0.5)
	revisar("Y luego ya se pueden hacer daño", pega(d, a) > 0 and pega(a, d) > 0)
	pide(c, "salir")
	callar()
	pide(b, "salir")
	revisar("De uno no es fiesta: al quedarse solo se acaba", de(a) == nil and dijo(a, "La fiesta se acabó"))

	-- decir que no, y las que se vencen
	M.avanzar(F.Tregua + 1)
	callar()
	pide(a, "invitar", e) pide(e, "no", a)
	revisar("Si dice que no, se le avisa a quien invitó", dijo(a, "Eli dijo que por ahora no") and de(e) == nil)
	callar()
	pide(a, "invitar", e)
	revisar("Y no lo puede estar molestando", dijo(a, "Prueba más tarde"))
	pide(d, "invitar", e)
	callar()
	pide(d, "invitar", e)
	revisar("Mientras no conteste, no le llega otra", dijo(d, "Espera su respuesta"))
	M.avanzar(F.Invitacion + 1.5)
	callar()
	pide(e, "aceptar", d)
	revisar("Una invitación vieja ya no sirve", de(e) == nil and dijo(e, "ya se venció"))
	-- los dos se invitan a la vez
	pide(b, "invitar", c) pide(c, "invitar", b)
	revisar("Si los dos se invitan, ya está", juntos(b, c))
	callar()
	pide(b, "invitar", d) pide(d, "invitar", b)
	revisar("Quien invita a alguien que ya lo invitó entra a su fiesta", juntos(b, d) and juntos(c, d))
	callar()
	pide(a, "invitar", b)
	revisar("A quien ya tiene fiesta no se le invita", dijo(a, "ya está en otra fiesta"))
	-- las paces: quien venció por el golpe de antes no cobra
	pide(c, "salir") M.avanzar(F.Tregua + 1)
	pega(c, a) pide(c, "invitar", a) pide(a, "aceptar", c)
	revisar("Al hacer las paces, el golpe de antes ya no cuenta", J.estado(a).agresor == nil and juntos(a, c))
elseif parte == "regreso" then
	pide(a, "invitar", b) pide(b, "aceptar", a)
	pide(a, "invitar", c) pide(c, "aceptar", a)
	callar()
	M.salir(c)
	M.avanzar(1)
	revisar("Si a uno se le va el internet, los demás siguen juntos", juntos(a, b) and dijo(a, "Cata se fue del juego"))
	c = entra("Cata", 73)
	M.avanzar(5)
	revisar("Al volver a entrar regresa solo a su fiesta", juntos(a, c) and dijo(a, "Cata regresó"), `{de(a)}, {de(c)}`)
	pide(c, "salir")
	M.salir(b)
	M.avanzar(1)
	revisar("Eran dos y uno se fue: el otro se queda sin fiesta", de(a) == nil)
	b = entra("Beto", 72)
	M.avanzar(5)
	revisar("Y cuando vuelve, otra vez van juntos", juntos(a, b))
	-- mientras tanto, el otro se fue con alguien más
	M.salir(b)
	M.avanzar(1)
	pide(a, "invitar", c) pide(c, "aceptar", a)
	b = entra("Beto", 72)
	M.avanzar(5)
	revisar("Si ya se fue con otros, no se mete a la fiesta de nadie", de(b) == nil and juntos(a, c))
	pide(b, "invitar", c)
	M.salir(b)
	M.avanzar(1)
	callar()
	pide(c, "aceptar", b)
	revisar("La invitación de quien ya no está no sirve", juntos(a, c))
	pide(a, "salir")
	M.avanzar(F.Tregua + 2)
	b = entra("Beto", 72)
	M.avanzar(5)
	pide(a, "invitar", b) pide(b, "aceptar", a)
	M.salir(b)
	M.avanzar(F.Regreso + 2)
	b = entra("Beto", 72)
	M.avanzar(5)
	revisar("Si tarda mucho en volver, ya no", de(a) == nil and de(b) == nil)
elseif parte == "basura" then
	local malos = { "", "invitar ", "sacar", 0, -1, 1 / 0, 0 / 0, true, "72", { 72 }, a, M.v3(1, 2, 3) }
	for _, que in { "invitar", "aceptar", "no", "salir", "otra cosa", 5, true } do
		for _, x in malos do
			M.remoto(a, "Fiesta", que, x)
			M.avanzar(0.27)
		end
		M.remoto(a, "Fiesta", que)
		M.avanzar(0.27)
	end
	M.remoto(a, "Fiesta")
	pide(a, "invitar", a) pide(a, "aceptar", a)
	revisar("La basura no hace nada ni rompe nada", de(a) == nil and de(b) == nil and #M.errores == 0, M.errores[1])
	-- a la carrera: nadie se mete dos veces ni deja a nadie a medias
	pide(a, "invitar", b)
	for _ = 1, 6 do M.remoto(b, "Fiesta", "aceptar", a.UserId) end
	M.avanzar(1)
	revisar("Aceptar muchas veces es aceptar una", juntos(a, b) and #M.modulo("ServerScriptService/Juego/Fiesta").de(a) == 2)
	for _ = 1, 20 do M.remoto(a, "Fiesta", "invitar", c.UserId) end
	M.avanzar(0.5)
	local n = 0
	for _, t in dicho[a] do if string.find(t, "Invitaste a Cata", 1, true) then n += 1 end end
	revisar("Invitar veinte veces es invitar una", n == 1, n)
	M.salir(a)
	M.salir(b)
	M.avanzar(2)
	revisar("Se van los dos a la vez y no queda nada colgado", de(c) == nil and #M.modulo("ServerScriptService/Juego/Fiesta").de(c) == 0)
end
-- ===== Lo que se ve y se toca =====
local UIS = M.servicios.UserInputService
local function ve(j, nombre) -- eso, si se está viendo en su pantalla
	for _, x in j.PlayerGui:GetDescendants() do
		if x.Name == nombre then
			local y, si = x, true
			while y and y ~= j.PlayerGui do
				if y.d.p.Visible == false or (y.ClassName == "ScreenGui" and not y.Enabled) then si = false break end
				y = y.Parent
			end
			if si then return x end
		end
	end
	return nil
end
local function filas(j) -- los compañeros que ve en su pantalla
	local r = {}
	for _, x in j.PlayerGui.Reliquias:GetDescendants() do
		if x.Name == "Companero" and x.Visible then table.insert(r, x.Nombre.Text) end
	end
	table.sort(r)
	return table.concat(r, " ")
end
local function fila(j, quien)
	for _, x in j.PlayerGui.Reliquias:GetDescendants() do
		if x.Name == "Companero" and x.Visible and x.Nombre.Text == quien then return x end
	end
	return nil
end
local function vidaDe(f) -- cuánto lleva su barra (el rastro de lo perdido va detrás)
	local van = {}
	for _, x in f.Vida:GetDescendants() do if x.ClassName == "Frame" and x.Size.Y.Scale == 1 and x.Size.X.Scale > 0 and x.Size.X.Scale <= 1 and x.Size.X.Offset == 0 then table.insert(van, x.Size.X.Scale) end end
	return math.min(1, table.unpack(van))
end
local function hoja(j, ...) -- abre el menú en el mapa
	if not ve(j, "Cerrar") then M.pulsar(j, "Menu") M.avanzar(0.5) end
	for _, x in { "Mapa", ... } do M.tocarNombre(j, x) M.avanzar(0.5) end
end
local function cierra(j) if ve(j, "Cerrar") then M.tocarNombre(j, "Cerrar") M.avanzar(0.5) end end
local function enCliente(j, modulo, f) M.lanzarEn(j, function() f(M.modulo(`Players/{j.Name}/PlayerScripts/{modulo}`)) end) end
-- (lejos del cazador: si no, platica con ellos y la pantalla se guarda)
local function alRefugio(...) for i, j in { ... } do teletransportar(j, -52 + i * 7, -30) end M.avanzar(2.2) end

if parte == "pantalla" then
	alRefugio(a, b, c)
	callar()
	pide(b, "invitar", a)
	local t = ve(a, "Invitacion")
	revisar("A quien invitan le sale una tarjeta con su nombre y dos botones", t ~= nil and t.Quien.Text == "Beto" and ve(a, "Aceptar") ~= nil and ve(a, "Rechazar") ~= nil and ve(c, "Invitacion") == nil)
	M.tocarNombre(a, "Aceptar") M.avanzar(0.7)
	revisar("Un toque y ya van juntos: la tarjeta se quita y cada quien ve al otro", juntos(a, b) and ve(a, "Invitacion") == nil and filas(a) == "Beto" and filas(b) == "Ana" and filas(c) == "", `{filas(a)} / {filas(b)}`)
	hum(b).Health = hum(b).MaxHealth * 0.4 M.avanzar(0.4) -- (en el refugio se va curando)
	revisar("Con su vida, al momento", hum(b).Health < hum(b).MaxHealth * 0.6 and math.abs(vidaDe(fila(a, "Beto")) - hum(b).Health / hum(b).MaxHealth) < 0.04, vidaDe(fila(a, "Beto")))
	-- dos a la vez: de una en una
	pide(b, "invitar", c) M.avanzar(3)
	pide(a, "invitar", c) M.avanzar(0.4)
	local cuantas = 0
	for _, x in c.PlayerGui.Reliquias:GetDescendants() do if x.Name == "Invitacion" then cuantas += 1 end end
	revisar("Dos invitaciones salen de una en una, primero la que llegó antes", cuantas == 1 and ve(c, "Invitacion").Quien.Text == "Beto", cuantas)
	M.tocarNombre(c, "Aceptar") M.avanzar(0.7)
	revisar("Al aceptar una, las demás ya no estorban", juntos(c, a) and ve(c, "Invitacion") == nil and filas(a) == "Beto Cata" and filas(c) == "Ana Beto", filas(c))
	-- las placas
	local placas = {}
	for _, x in M.workspace:GetDescendants() do
		if x.ClassName == "BillboardGui" and x.d.lado == a and x.AlwaysOnTop then
			for _, l in x:GetDescendants() do if l.ClassName == "TextLabel" and (string.find(l.Text, "Beto", 1, true) or string.find(l.Text, "Cata", 1, true)) then table.insert(placas, l) end end
		end
	end
	revisar("Sus nombres se ven turquesa y a través de los muros", #placas == 2 and placas[1].TextColor3.B > placas[1].TextColor3.R + 0.3 and placas[2].TextColor3.B > placas[2].TextColor3.R + 0.3, #placas)
	-- cae y regresa; se va
	M.lanzarEn("servidor", function() J.estado(b).entidad.quitarVida(1e6) end) M.avanzar(0.5)
	local f = fila(a, "Beto")
	revisar("Si cae, su renglón se apaga", f ~= nil and f.Nombre.TextColor3.B < 0.8, f and tostring(f.Nombre.TextColor3))
	M.avanzar(7)
	revisar("…y al volver se prende", fila(a, "Beto").Nombre.TextColor3.B > 0.8 and vidaDe(fila(a, "Beto")) > 0.95)
	M.salir(b) M.avanzar(1)
	revisar("Si se va del juego, su renglón también", filas(a) == "Cata" and filas(c) == "Ana", filas(a))
	pide(c, "salir") M.avanzar(0.5)
	revisar("Sin fiesta no queda nada en la pantalla", filas(a) == "" and filas(c) == "")

	-- decir que no, y la que nadie contesta
	M.avanzar(F.Tregua + 1) callar()
	pide(a, "invitar", c) M.tocarNombre(c, "Rechazar") M.avanzar(0.5)
	revisar("La cruz dice que no", ve(c, "Invitacion") == nil and de(c) == nil and dijo(a, "dijo que por ahora no"))
	b = entra("Beto", 72) M.avanzar(4) alRefugio(a, b, c)
	pide(b, "invitar", c)
	revisar("(le salió otra)", ve(c, "Invitacion") ~= nil)
	M.avanzar(F.Invitacion + 1.5)
	revisar("La que nadie contesta se quita sola", ve(c, "Invitacion") == nil and de(c) == nil)

	-- con el teclado; y si está escribiendo en el chat, la «y» es una letra
	UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
	M.avanzar(0.3)
	local caja = M.servicios.TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	M.tecla(c, "Y") M.avanzar(0.3)
	pide(a, "invitar", b)
	M.lanzarEn(b, function() caja.IsFocused = true end)
	M.tecla(b, "Y") M.tecla(b, "N") M.avanzar(0.5)
	revisar("Escribir en el chat no contesta la invitación", ve(b, "Invitacion") ~= nil and de(b) == nil)
	M.lanzarEn(b, function() caja.IsFocused = false end)
	M.tecla(b, "Y") M.avanzar(0.6)
	revisar("Con la tecla Y se acepta", juntos(a, b))
	pide(b, "salir") M.avanzar(F.Tregua + 1) callar()
	pide(b, "invitar", a) M.tecla(a, "N") M.avanzar(0.5)
	revisar("Con la N, no", de(a) == nil and dijo(b, "dijo que por ahora no") and ve(a, "Invitacion") == nil)
	M.tecla(a, "Y") M.tecla(a, "N") M.avanzar(0.5)
	revisar("Sin tarjeta esas teclas no hacen nada", de(a) == nil and #M.errores == 0, M.errores[1])

	-- con el mando: el botón del menú lleva a contestar
	UIS.PreferredInput = M.Enum.PreferredInput.Gamepad
	M.avanzar(0.3)
	pide(b, "invitar", c)
	revisar("Con el mando la tarjeta no enseña botones que no se pueden tocar", ve(c, "Invitacion") ~= nil and ve(c, "Aceptar") == nil)
	UIS.PreferredInput = M.Enum.PreferredInput.Touch M.avanzar(0.5)
	revisar("Si suelta el mando y toca la pantalla, le salen", ve(c, "Aceptar") ~= nil and ve(c, "Rechazar") ~= nil)
	UIS.PreferredInput = M.Enum.PreferredInput.Gamepad M.avanzar(0.5)
	M.pulsar(c, "MandoMenu") M.avanzar(0.6)
	revisar("…y el botón del menú abre AMIGOS, con la invitación hasta arriba", ve(c, "Aceptar_72") ~= nil and ve(c, "No_72") ~= nil)
	M.tocarNombre(c, "Aceptar_72") M.avanzar(0.8)
	revisar("…donde se acepta", juntos(b, c) and ve(c, "Aceptar_72") == nil and ve(c, "SalirDeLaFiesta") ~= nil)
	cierra(c)
	pide(c, "salir") M.avanzar(F.Tregua + 1)

	-- con el menú abierto no sale encima: avisa, y pone su punto en el mapa
	UIS.PreferredInput = M.Enum.PreferredInput.Touch
	M.avanzar(0.3)
	M.pulsar(c, "Menu") M.avanzar(0.5) M.tocarNombre(c, "Tienda") M.avanzar(0.5)
	pide(b, "invitar", c) M.avanzar(0.4)
	local avisa = false
	for _, x in c.PlayerGui.Menu:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, "Beto te invita a su fiesta", 1, true) then avisa = true end end
	revisar("Con el menú abierto, el aviso sale en el menú", avisa and ve(c, "Invitacion") == nil)
	M.tocarNombre(c, "Mapa") M.avanzar(0.5)
	revisar("…y el mapa abre directo en AMIGOS", ve(c, "Aceptar_72") ~= nil)
	cierra(c)
	revisar("Al cerrar el menú la tarjeta sigue ahí, si queda tiempo", ve(c, "Invitacion") ~= nil)
	M.tocarNombre(c, "Rechazar") M.avanzar(0.4)
	-- le hablan todo ese rato (o hay una escena): no la vio, pero se entera
	local salio = {}
	enCliente(a, "Interfaz", function(I) local antes = I.avisar I.avisar = function(t, ...) table.insert(salio, t) return antes(t, ...) end I.ocultar("prueba", true) end)
	pide(c, "invitar", a) M.avanzar(F.Invitacion + 2)
	enCliente(a, "Interfaz", function(I) I.ocultar("prueba", false) end) M.avanzar(0.5)
	local avisos = table.concat(salio, " | ")
	revisar("La que se venció sin que la viera se le avisa, una vez", select(2, string.gsub(avisos, "Cata te invitó a su fiesta", "")) == 1 and ve(a, "Invitacion") == nil, avisos)
	salio = {}
	pide(c, "invitar", a) M.avanzar(1)
	revisar("(ahora sí la ve)", ve(a, "Invitacion") ~= nil)
	M.avanzar(F.Invitacion + 2)
	revisar("La que sí vio no se le repite", not string.find(table.concat(salio, " | "), "te invitó", 1, true), table.concat(salio, " | "))
elseif parte == "mapa" then
	local d = entra("Dani", 74)
	M.avanzar(4)
	alRefugio(a, b, c)
	teletransportar(d, 40, -60) M.avanzar(2)
	-- la hoja
	hoja(a, "Seccion_amigos") M.avanzar(1)
	revisar("AMIGOS enseña a todos los que están, primero tus amigos", ve(a, "Persona_72") ~= nil and ve(a, "Persona_73") ~= nil and ve(a, "Persona_74") ~= nil
		and ve(a, "Persona_72").Position.Y.Offset < ve(a, "Persona_73").Position.Y.Offset and ve(a, "Persona_74").Position.Y.Offset < ve(a, "Persona_73").Position.Y.Offset)
	revisar("«Guíame» sólo con tus amigos (y tu fiesta), no con cualquiera", ve(a, "Guiame_72") ~= nil and ve(a, "Guiame_74") ~= nil and ve(a, "Guiame_73") == nil)
	revisar("Dice su nivel y por dónde anda", string.find(ve(a, "Persona_74").Anda.Text, "Nv 1 · Refugio", 1, true) ~= nil, ve(a, "Persona_74").Anda.Text)
	-- de quien no conoces no se dice que anda en la zona roja, ni se puede adivinar
	teletransportar(c, -100, 240) M.avanzar(2.5)
	local enRoja = ve(a, "Persona_73").Anda.Text
	teletransportar(c, 0, -200) M.avanzar(2.5)
	revisar("La hoja no delata a un desconocido en la zona roja", string.find(enRoja, "Explorando", 1, true) ~= nil and ve(a, "Persona_73").Anda.Text == enRoja, `{enRoja} / {ve(a, "Persona_73").Anda.Text}`)
	alRefugio(a, b, c) M.avanzar(1)
	revisar("…y en el refugio sí lo dice", string.find(ve(a, "Persona_73").Anda.Text, "Refugio", 1, true) ~= nil, ve(a, "Persona_73").Anda.Text)
	-- si la lista se repinta, se queda donde ibas
	local bajo
	M.lanzarEn(a, function() ve(a, "Gente").CanvasPosition = M.v2(0, 60) end) M.avanzar(0.2)
	local otro = M.entrar("Otro", 78) M.avanzar(2.5)
	M.lanzarEn(a, function() bajo = ve(a, "Gente").CanvasPosition.Y end)
	revisar("Llega alguien y la lista no se regresa hasta arriba", ve(a, "Persona_78") ~= nil and bajo == 60, bajo)
	M.salir(otro) M.avanzar(1)
	M.tocarNombre(a, "Invitar_73") M.avanzar(1)
	revisar("Invitar desde ahí: el botón se vuelve «Esperando…»", ve(a, "Invitar_73") == nil and ve(c, "Invitacion") ~= nil)
	M.tocarNombre(c, "Aceptar") M.avanzar(1)
	revisar("…y al aceptar, la hoja lo pone en tu fiesta sin cerrarla", ve(a, "SalirDeLaFiesta") ~= nil and ve(a, "Guiame_73") ~= nil and ve(a, "Persona_73").Position.Y.Offset < ve(a, "Persona_72").Position.Y.Offset)
	revisar("Abajo, invitar a los que no están aquí", ve(a, "InvitarAmigos") ~= nil)
	-- el mapa pintado
	M.tocarNombre(a, "Seccion_mundo") M.avanzar(1)
	revisar("En el mapa salen tu compañero y tus amigos", ve(a, "Amigo_72") ~= nil and ve(a, "Amigo_73") ~= nil and ve(a, "Amigo_74") ~= nil)
	revisar("…turquesa los de tu fiesta y dorados tus amigos", ve(a, "Amigo_73").ImageColor3.B > ve(a, "Amigo_73").ImageColor3.R and ve(a, "Amigo_72").ImageColor3.R > ve(a, "Amigo_72").ImageColor3.B)
	teletransportar(b, 100, 240) teletransportar(c, -100, 240) M.avanzar(2.5)
	revisar("En la zona roja sólo ves a los de tu fiesta: a tu amigo no lo delata", ve(a, "Amigo_73") ~= nil and ve(a, "Amigo_72") == nil)
	M.tocarNombre(a, "Seccion_amigos") M.avanzar(1)
	revisar("…ni te lleva con él", ve(a, "Guiame_72") == nil and ve(a, "Guiame_73") ~= nil and not string.find(ve(a, "Persona_72").Anda.Text, "Zona roja", 1, true) and string.find(ve(a, "Persona_73").Anda.Text, "Zona roja", 1, true) ~= nil, `{ve(a, "Persona_72").Anda.Text} / {ve(a, "Persona_73").Anda.Text}`)
	-- que te lleve
	callar()
	local dichos = {}
	enCliente(a, "Interfaz", function(I) local antes = I.avisar I.avisar = function(t, ...) table.insert(dichos, t) return antes(t, ...) end end)
	local function avisado(algo) for _, x in dichos do if string.find(x, algo, 1, true) then return true end end return false end
	local quien
	local function aQuien() enCliente(a, "Rastro", function(R) quien = R.quien() end) return quien end
	M.tocarNombre(a, "Guiame_74") M.avanzar(1.5)
	revisar("«Guíame» cierra el menú y te lleva con él", ve(a, "Cerrar") == nil and aQuien() == 74, aQuien())
	hoja(a, "Seccion_amigos")
	revisar("…y su botón ahora dice DEJAR", ve(a, "Dejar_74") ~= nil and ve(a, "Guiame_74") == nil)
	cierra(a)
	teletransportar(d, 70, -60) M.avanzar(3)
	revisar("Si se mueve, lo sigue", aQuien() == 74)
	robots[a].destino, robots[a].cerca = raiz(d).Position, 6
	M.avanzar(20, function() return aQuien() == nil end)
	robots[a].destino = nil
	revisar("Al llegar te lo dice y se quita", aQuien() == nil and avisado("¡Llegaste con Dani!"), table.concat(dichos, " | "))
	teletransportar(a, -60, 40) M.avanzar(1.5)
	enCliente(a, "Rastro", function(R) R.con(74) end) M.avanzar(1)
	table.clear(dichos)
	teletransportar(d, 60, 240) M.avanzar(2.5)
	revisar("Si tu amigo entra a la zona roja, deja de llevarte", aQuien() == nil and avisado("Dani entró a la zona roja"), table.concat(dichos, " | "))
	enCliente(a, "Rastro", function(R) R.con(73) end) M.avanzar(1.5)
	revisar("A uno de tu fiesta sí lo puedes seguir ahí", aQuien() == 73)
	-- en una arena lejana: hasta su puerta
	teletransportar(c, 2000, -1700) M.avanzar(2)
	revisar("Si anda en un lugar lejano, te lleva a la puerta", aQuien() == 73 and #M.errores == 0, M.errores[1])
	-- sale de la fiesta y no es tu amiga: se acaba, sin decir dónde anda
	table.clear(dichos)
	pide(c, "salir") M.avanzar(1)
	revisar("Si sale de tu fiesta te lo dice, sin inventar que entró a la zona roja", aQuien() == nil and avisado("Cata ya no va en tu fiesta") and not avisado("zona roja"), table.concat(dichos, " | "))
	M.avanzar(1) pide(a, "invitar", c) pide(c, "aceptar", a)
	enCliente(a, "Rastro", function(R) R.con(73) end) M.avanzar(1.5)
	table.clear(dichos)
	M.salir(c) M.avanzar(1)
	revisar("Si se va del juego, te avisa y se quita", aQuien() == nil and avisado("Se fue del juego"), table.concat(dichos, " | "))
	enCliente(a, "Rastro", function(R) R.con(0 / 0) end) M.avanzar(0.5)
	enCliente(a, "Rastro", function(R) R.con(99999) end) M.avanzar(0.5)
	revisar("Seguir a quien no existe no rompe nada", aQuien() == nil and #M.errores == 0, M.errores[1])
elseif parte == "aparatos" then
	-- lo mismo en cada pantalla: nada se encima, nada se sale y los botones son del tamaño de un dedo
	local d, e = entra("Constantino_Relics", 74), entra("Maximiliano_Valderra", 75) -- en Roblox un nombre mide hasta 20 letras
	M.avanzar(4)
	alRefugio(a, b, c, d, e)
	local cam, Fiesta = M.workspace.CurrentCamera, M.modulo("ServerScriptService/Juego/Fiesta")
	local desde, hasta = string.match(M.datos.cuales or "1-9", "(%d+)-(%d+)")
	local APARATOS = { { "celular", 896, 414, "Touch", true }, { "celularchico", 640, 320, "Touch", false, 32 }, { "celularviejo", 568, 320, "Touch", false, 32 }, { "tablet", 1180, 820, "Touch" }, { "tabletcuadrada", 1024, 768, "Touch" },
		{ "PC", 1366, 768, "KeyboardAndMouse" }, { "PCchico", 1024, 600, "KeyboardAndMouse" }, { "monitor", 1920, 1080, "KeyboardAndMouse" }, { "consola", 1920, 1080, "Gamepad" } }
	local function toca(p, q) return p and q and p.x < q.x + q.w - 1 and q.x < p.x + p.w - 1 and p.y < q.y + q.h - 1 and q.y < p.y + p.h - 1 end
	local function pon(x)
		if not x[5] then M.muesca, M.deRoblox = 0, 164 end
		UIS.PreferredInput = M.Enum.PreferredInput[x[4]]
		cam.ViewportSize = { X = x[2], Y = x[3] }
		M.avanzar(0.6)
	end
	local function laHoja(x, mal) -- AMIGOS: botones del tamaño de un dedo, sin encimarse, y lo escrito cabe
		M.pulsar(a, if x[4] == "Gamepad" then "MandoMenu" else "Menu") M.avanzar(0.5)
		if not ve(a, "Seccion_amigos") then M.tocarNombre(a, "Mapa") M.avanzar(0.4) end
		M.tocarNombre(a, "Seccion_amigos") M.avanzar(0.8)
		local minimo, vistos = x[6] or (if x[4] == "Touch" then 44 else 30), {}
		for _, q in M.foto({ gui = a, soloPantalla = true }) do
			if q.clase == "TextButton" and not q.roblox and not q.clip then
				if math.min(q.w, q.h) < minimo then table.insert(mal, `{q.nombre} mide {math.floor(q.w)}×{math.floor(q.h)}`) end
				if q.x < -0.5 or q.y < -0.5 or q.x + q.w > x[2] + 0.5 or q.y + q.h > x[3] + 0.5 then table.insert(mal, q.nombre .. " se sale") end
				for _, o in vistos do if toca(q, o) then table.insert(mal, `{q.nombre} encima de {o.nombre}`) end end
				table.insert(vistos, q)
			end
		end
		for _, l in a.PlayerGui.Menu:GetDescendants() do -- los nombres largos sí se pueden cortar con «…»
			if l.ClassName == "TextLabel" and l.Font == M.Enum.Font.Oswald and not l.TextScaled and not l.TextWrapped and l.Text ~= "" and l.Name ~= "Nombre" then
				local ancho, caja = M.ancho(l.Text, l.Font, M.tamano(l)), l.Size.X.Offset
				if caja > 0 and ancho > caja * 1.02 + 1 then table.insert(mal, `«{l.Text}» mide {math.floor(ancho)} y cabe {math.floor(caja)}`) end
			end
		end
		return #vistos
	end
	-- con fiesta
	for _, j in { b, c, d } do pide(a, "invitar", j) pide(j, "aceptar", a) end -- los más que caben: tres renglones
	M.avanzar(14) -- que pasen los anuncios
	for i, x in APARATOS do
		if i < tonumber(desde) or i > tonumber(hasta) then continue end
		pon(x)
		local mal = {}
		for _, q in (M.medirPantalla(a)) do table.insert(mal, q) end
		local menu, mision, son = nil, nil, {}
		for _, q in M.foto({ gui = a, soloPantalla = true }) do
			if q.nombre == "Nombre" and (q.t == "Beto" or q.t == "Cata" or q.t == "Constantino_Relics") then table.insert(son, q)
			elseif q.nombre == "Menu" and q.clase == "TextButton" then menu = q
			elseif q.nombre == "Mision" and q.clase == "TextButton" then mision = q end
		end
		for _, r in son do
			local caja = { x = r.x - r.h * 1.8, y = r.y, w = r.h * 11, h = r.h * 1.7 }
			if toca(caja, menu) then table.insert(mal, r.t .. " sobre el menú") end
			if toca(caja, mision) then table.insert(mal, r.t .. " sobre la misión") end
			if r.h < (if x[4] == "Touch" and x[3] > 500 then 20 else 13) then table.insert(mal, `{r.t} mide {math.floor(r.h)} de alto`) end
			if caja.x < 0 or caja.y + caja.h > x[3] then table.insert(mal, r.t .. " se sale") end
		end
		revisar(`Los de tu fiesta se ven y no estorban a nada en {x[1]}`, #son == 3 and menu ~= nil and #mal == 0, `{#son} renglones; {table.concat(mal, "; ")}`)
		mal = {}
		local vistos = laHoja(x, mal)
		revisar(`…y la hoja cabe con tu fiesta en {x[1]}`, #mal == 0 and vistos > 6 and ve(a, "SalirDeLaFiesta") ~= nil, table.concat(mal, "; "))
		cierra(a)
	end
	pide(a, "salir")
	-- con quien te invita, el del nombre más largo
	M.avanzar(6)
	for i, x in APARATOS do
		if i < tonumber(desde) or i > tonumber(hasta) then continue end
		pon(x)
		M.lanzarEn("servidor", function() Fiesta.invitar(d, a, 5) end) M.avanzar(0.6)
		local mal, botones, menu, mision, quien, suya = {}, {}, nil, nil, nil, nil
		for _, q in (M.medirPantalla(a)) do table.insert(mal, q) end
		local todo = M.foto({ gui = a, soloPantalla = true })
		for _, q in todo do if q.nombre == "Quien" then quien = q end end
		for _, q in todo do -- la tarjeta: la placa más chica en la que va su nombre
			if quien and q.clase == "Frame" and q.x <= quien.x and q.x + q.w >= quien.x + quien.w and q.y <= quien.y and q.y + q.h >= quien.y + quien.h and (not suya or q.w < suya.w) then suya = q end
		end
		for _, q in todo do
			if q.nombre == "Aceptar" or q.nombre == "Rechazar" then table.insert(botones, q)
			elseif q.nombre == "Menu" and q.clase == "TextButton" then menu = q
			elseif q.nombre == "Mision" and q.clase == "TextButton" then mision = q end
		end
		if not suya or not menu then table.insert(mal, "no se ve") elseif toca(suya, menu) then table.insert(mal, "encima del menú") end
		if #botones ~= (if x[4] == "Gamepad" then 0 else 2) then table.insert(mal, #botones .. " botones") end
		for _, q in botones do
			if math.min(q.w, q.h) < (if x[4] == "Touch" then 44 else 30) then table.insert(mal, `{q.nombre} mide {math.floor(q.w)}×{math.floor(q.h)}`) end
			if toca(q, menu) or toca(q, mision) then table.insert(mal, q.nombre .. " encima de algo") end
		end
		revisar(`La tarjeta cabe y no tapa ningún botón en {x[1]}`, #mal == 0 and ve(a, "Invitacion") ~= nil, table.concat(mal, "; "))
		mal = {}
		laHoja(x, mal)
		revisar(`…y se puede contestar en la hoja en {x[1]}`, #mal == 0 and ve(a, "Aceptar_74") ~= nil and ve(a, "No_74") ~= nil, table.concat(mal, "; "))
		cierra(a)
		M.avanzar(3.5) -- se vence
	end
end
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
