-- Invitar amigos: el botón sale sólo si Roblox dice que esa cuenta puede, abre su ventana una vez por toque y, cuando llega el invitado, se les
-- avisa a los dos. Lo que Roblox cuente de cómo llegó alguien puede venir mal o no venir: no truena ni avisa nada.
M.ponerImagenes({ "Iconos", "UiPiezas", "UiHud", "Retratos" })
M.invitan[7], M.invitan[8], M.invitan[9] = true, false, "falla"
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local function hay(j, nombre) -- ¿se ve ese botón?
	for _, x in j.PlayerGui:GetDescendants() do
		if x.Name == nombre and x.ClassName == "TextButton" then
			local y = x
			while y and y ~= j.PlayerGui do
				if y.d.p.Visible == false or (y.ClassName == "ScreenGui" and not y.Enabled) then return false end
				y = y.d.p.Parent
			end
			return true
		end
	end
	return false
end
local function hojaDeMisiones(j)
	if not hay(j, "Cerrar") then M.pulsar(j, "Menu") M.avanzar(0.3) end
	M.tocarNombre(j, "Misiones") M.avanzar(0.3)
end
local dichos = {}
local function oye(j)
	dichos[j] = {}
	M.lanzarEn(j, function() M.modulo("ReplicatedStorage/Compartido/Remotos").Aviso.OnClientEvent:Connect(function(t) table.insert(dichos[j], t) end) end)
end
local function dijo(j, t) for _, x in dichos[j] do if string.find(x, t, 1, true) then return true end end return false end

-- ===== el botón =====
local a = M.entrar("Ana", 7) robot(a) M.avanzar(3)
J.estado(a).entidad.invulnerable = 1e9
hojaDeMisiones(a)
revisar("Mientras Roblox no contesta, el botón no sale", hay(a, "Seccion_camino") and not hay(a, "Invitar"))
M.avanzar(6)
revisar("Roblox dijo que sí puede: sale solo, con la hoja ya abierta", hay(a, "Invitar"))
M.tocarNombre(a, "Invitar") M.tocarNombre(a, "Invitar") M.avanzar(0.2)
local v = M.invitaciones[1]
revisar("Lo abre una sola vez aunque le den dos toques seguidos", #M.invitaciones == 1 and v.j == a, #M.invitaciones)
revisar("…con un texto corto (si no cabe, Roblox no lo enseña)", v ~= nil and v.dice ~= nil and utf8.len(v.dice) <= 40, v and v.dice)
M.avanzar(2) M.tocarNombre(a, "Invitar") M.avanzar(0.2)
revisar("Después se puede abrir otra vez", #M.invitaciones == 2, #M.invitaciones)
M.tocarNombre(a, "Seccion_encargos") M.avanzar(0.3)
revisar("En la hoja de ENCARGOS no estorba", not hay(a, "Invitar"))
M.tocarNombre(a, "Cerrar") M.avanzar(0.3)

-- ===== el cazador, antes del primer jefe =====
local e = J.estado(a)
local function ponMision(id) e.partida.mision = mision(id) M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.3) end
ponMision("usar")
conElCazador(a, "Voy")
revisar("A quien apenas empieza el cazador no le ofrece invitar", hay(a, "Voy") and not hay(a, "Invitar"))
M.tocarNombre(a, "CerrarCharla") M.avanzar(0.3)
ponMision("jefe")
conElCazador(a, "Voy")
revisar("Antes del primer jefe sí: junto a ¡VOY!", hay(a, "Voy") and hay(a, "Invitar"))
M.avanzar(2) M.tocarNombre(a, "Invitar") M.avanzar(0.2)
revisar("…y abre la misma ventana sin cerrar la plática", #M.invitaciones == 3 and hay(a, "Voy"), #M.invitaciones)
M.tocarNombre(a, "CerrarCharla") M.avanzar(0.3)

-- ===== quien no puede, y cuando Roblox falla =====
local b, c = M.entrar("Beto", 8), M.entrar("Caro", 9) robot(b) robot(c) M.avanzar(12)
hojaDeMisiones(b) hojaDeMisiones(c)
revisar("A quien Roblox no deja invitar, no le sale", hay(b, "Seccion_camino") and not hay(b, "Invitar"))
revisar("Si Roblox no contestó, tampoco", hay(c, "Seccion_camino") and not hay(c, "Invitar"))
M.invitan[9] = true
M.avanzar(20)
revisar("…pero vuelve a preguntar más tarde y entonces sí", hay(c, "Invitar"))
M.salir(b) M.salir(c) M.avanzar(1)

-- ===== el invitado llega =====
oye(a)
M.llegadas[10] = { ReferredByPlayerId = 7 }
local d = M.entrar("Dani", 10) robot(d) oye(d) M.avanzar(4)
revisar("A quien invitó se le avisa que ya llegó su amigo", dijo(a, "Dani") and dijo(a, "Le llegó la invitación a tu fiesta"), table.concat(dichos[a], " | "))
revisar("…y al invitado, quién lo trajo", dijo(d, "Te invitó Ana"), table.concat(dichos[d], " | "))
M.avanzar(40)
revisar("…con la invitación a su fiesta, que lo espera mientras entra", hay(d, "Aceptar") and hay(d, "Rechazar"))
M.tocarNombre(d, "Aceptar") M.avanzar(0.6)
revisar("…y con un toque ya van juntos", atr(a, "Fiesta") ~= nil and atr(a, "Fiesta") == atr(d, "Fiesta") and not hay(d, "Aceptar"))
-- llega otro y en la fiesta ya no caben: a Ana no se le dice que le llegó
M.modulo("ReplicatedStorage/Compartido/Config").Fiesta.Tope = 2
table.clear(dichos[a])
M.llegadas[9] = { ReferredByPlayerId = 7 }
local f = M.entrar("Fer", 9) robot(f) M.avanzar(5)
revisar("Si ya no caben en su fiesta, sólo se le dice que llegó", dijo(a, "¡Llegó Fer!") and not dijo(a, "Le llegó la invitación") and not dijo(a, "está llena") and not hay(f, "Aceptar"), table.concat(dichos[a], " | "))
M.salir(f) M.salir(d) M.avanzar(1)
for i, raro in { 0 / 0, 1 / 0, -5, 0, "7", {}, 11 + 5, 999999 } do -- (la 6.ª persona, la 16, dice que se invitó sola)
	table.clear(dichos[a])
	M.llegadas[10 + i] = { ReferredByPlayerId = raro }
	local x = M.entrar("X" .. i, 10 + i) M.avanzar(1.2)
	M.salir(x) M.avanzar(0.2)
	if dijo(a, "invitación") then revisar(`Un dato raro ({tostring(raro)}) no avisa nada`, false) end
end
revisar("Datos raros de Roblox no avisan nada ni truenan", #M.errores == 0, M.errores[1])
fin()
