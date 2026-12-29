-- Nada de emojis en la pantalla: cada cosa lleva su dibujo de pixeles (shared/Iconos). Los emojis del código sólo dicen qué dibujo va, o ayudan
-- mientras la lámina no llega. Revisa todos los textos del código y luego lee lo que de verdad está escrito: el menú completo, los avisos, los
-- letreros del mundo, un cofre ya abierto y vencer a otro jugador.
vestir("JefePiedra")
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Iconos = M.modulo("ReplicatedStorage/Compartido/Iconos")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")
local Runas = M.modulo("ReplicatedStorage/Compartido/Runas")

local function emoji(t) -- dónde empieza el primero (la estrella ★ y las flechas ▲ ▼ son letras)
	for p, c in utf8.codes(t) do
		if c >= 0x1F000 and c <= 0x1FAFF or c >= 0x2600 and c <= 0x27BF and c ~= 0x2605 or c >= 0x2B00 and c <= 0x2BFF or c >= 0x23E9 and c <= 0x23FA then return p end
	end
	return nil
end
local function bien(t) -- sin emojis, o con uno al principio que se vuelve dibujo
	if not emoji(t) then return true end
	local suyo, resto = Iconos.leer(t)
	return suyo ~= nil and Iconos.lugar(suyo) ~= nil and not emoji(resto)
end

local function es(x, nombre) -- ¿esa imagen es ese dibujo de la lámina?
	if x.ClassName ~= "ImageLabel" or M.imagenes[x.Image] ~= "Iconos" then return false end
	local a, b = x.ImageRectOffset, Iconos.lugar(nombre)
	return a.X == b.X and a.Y == b.Y
end

-- Los textos del código. Uno que es sólo el emoji es el de repuesto de un dibujo.
local malos, leidos = {}, 0
local function lee(nodo, camino)
	if nodo.fuente and nodo.name ~= "Iconos" then
		for linea in string.gmatch(nodo.fuente, "[^\n]+") do
			if not emoji(linea) then continue end
			linea = string.gsub(string.gsub(linea, "^%s*%-%-.*$", ""), "%s%-%-%s.*$", "")
			for _, patron in { '"([^"]*)"', "`([^`]*)`" } do
				for t in string.gmatch(linea, patron) do
					local solo = emoji(t) == 1 and not string.find(t, "[%w ]")
					leidos += if emoji(t) then 1 else 0
					if not solo and not bien(t) then table.insert(malos, `{camino}: {t}`) end
				end
			end
		end
	end
	for _, h in nodo.children or {} do lee(h, `{camino}/{h.name}`) end
end
lee(FUENTES, "")
revisar("Todo texto del código con emoji tiene su dibujo", leidos > 100 and #malos == 0, `{leidos} leídos{if #malos > 0 then ": " else ""}{table.concat(malos, " · ")}`)

-- Los que se arman con el emoji de una reliquia, un objeto, una categoría o una runa («🔥 Fuego sube a nivel 5»).
local sueltos = {}
local function mira(que, t) if not bien(`{t} x`) or not Iconos.leer(`{t} x`) then table.insert(sueltos, `{que} {t}`) end end
for f, d in Hab.Familias do mira(f, d.icono) end
for id, d in Config.Objetos do mira(id, d.icono) end
for i, d in Botin.Rarezas do mira(`categoría {i}`, d.icono) end
for jefe, d in Runas.Todas or Runas.Lista or {} do mira(`runa de {jefe}`, d.icono) end
revisar("Y lo que se avisa de cada reliquia, objeto, categoría y runa, también", #sueltos == 0, table.concat(sueltos, " · "))
local sin = {}
for _, m in Config.Memes do if not Iconos.lugar(Iconos.meme(m.id)) or emoji(m.nombre) then table.insert(sin, m.id) end end
revisar("Cada sonido de victoria tiene su dibujo", #sin == 0 and Iconos.lugar("MemeSorpresa") ~= nil, table.concat(sin, " "))

-- Lo que se ve
M.sinPortada = true
local j, b = M.entrar("Ana"), M.entrar("Beto")
robot(j) robot(b)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local vistos, cuantos = {}, 0
local function escrito(raizDe, donde)
	for _, x in raizDe:GetDescendants() do
		if (x.ClassName == "TextLabel" or x.ClassName == "TextButton") and x.Text ~= "" then
			cuantos += 1
			if emoji(x.Text) then vistos[`{donde}: {x.Text}`] = true end
		end
	end
end
local function pasa(t, donde) for _ = 1, math.ceil(t / 0.25) do M.avanzar(0.25) escrito(j.PlayerGui, donde) end end
local function limpio(nombre, minimo)
	local r = {}
	for t in vistos do table.insert(r, t) end
	revisar(nombre, cuantos >= minimo and #r == 0, `{cuantos} letreros{if #r > 0 then ": " else ""}{table.concat(r, " · ")}`)
	vistos, cuantos = {}, 0
end
for i, f in Hab.Orden do darReliquia(j, f, 1 + (i - 1) % 8, 5 + i, if i % 3 == 0 then 1 else 0) end
M.lanzarEn("servidor", function()
	e.partida.vencidos = { JefePiedra = 4, JefeFaraon = 1, JefeAutomata = 1, JefeLeviatan = 2 }
	for _, id in Config.OrdenObjetos do J.darConsumible(j, id, 2) end
	J.publicar(e)
	J.mandarInventario(e)
end)
teletransportar(j, 40, 0)
pasa(3, "pantalla")
M.pulsar(j, "Menu")
pasa(0.75, "menú")
for _, ruta in { "Heroe", "Reliquias", "Reliquias+Tarjeta_Fuego", "Ataque2", "Jefes", "Jefes+Tarjeta_JefePiedra", "Mapa", "Tienda", "Tienda+Seccion_monedas", "Tienda+Seccion_equipo", "Tienda+Seccion_exclusivos", "Guia", "Ajustes" } do
	for _, n in string.split(ruta, "+") do M.tocarNombre(j, n) end
	pasa(0.5, ruta)
end
limpio("En todo el menú no hay ni uno", 400)
M.tocarNombre(j, "Meme_cabra") M.avanzar(0.4)
revisar("Y al elegir un sonido de victoria se ve su dibujo", (function()
	for _, x in j.PlayerGui.Menu:GetDescendants() do if x.Name == "MemeCabra" and x.ClassName == "ImageLabel" and x.Parent.Name == "Meme_cabra" then return true end end
	return false
end)() and atr(j, "AjusteMeme") == "cabra", atr(j, "AjusteMeme"))
M.pulsar(j, "Menu")
pasa(0.5, "pantalla")

-- avisos del servidor, uno por uno, y las zonas
for _, t in { "🔔 Pégale a una campana encendida y lo dejas aturdido", "🎭 ¡No mires la máscara! Dale la espalda antes de que abra los ojos", "🌞 Mira qué pedestal se enciende: así pelea ese jefe", "🔄 Empiezas de cero",
	"🏠 De vuelta en tu partida normal", "🐲 Beto consiguió la Runa del Dragón", "⚙️ Beto consiguió la Runa del Autómata", "🌊 Beto consiguió la Runa del Leviatán", "🔒 Meteoro se desbloquea con Fuego en nivel 9" } do
	M.lanzarEn("servidor", function() J.aviso(j, t, "nivel") end)
	pasa(1.5, "aviso")
end
for _, q in { { 0, 110 }, { 0, -110 }, { 0, 0 } } do teletransportar(j, q[1], q[2]) pasa(3, "zona") end
limpio("Ni en la pantalla de juego, ni en los avisos, ni al cambiar de zona", 100)

-- un cofre recién abierto, y lo escrito en el mundo
teletransportar(j, 85, -150)
M.avanzar(1)
M.lanzarEn("servidor", function() j:SetAttribute("Cofre_comun2", M.HORA0 + math.floor(M.tiempo()) + 300) end)
M.avanzar(3.2) -- primero lo que salió; luego, cuánto falta
local reloj, espera
for _, x in M.workspace:GetDescendants() do
	if x.Name == "CofreDibujado" and x.d.lado == j then
		for _, l in x:GetDescendants() do if l.ClassName == "TextLabel" and string.find(l.Text, "^%d+:%d%d$") then espera, reloj = l, l.Parent:FindFirstChildOfClass("ImageLabel") end end
	end
end
revisar("Un cofre abierto enseña su reloj de arena y cuánto falta", espera and reloj and reloj.Visible and es(reloj, "Espera"), espera and espera.Text)
escrito(M.workspace, "mundo")

-- vencer a otro
teletransportar(j, 60, 240) teletransportar(b, 66, 240)
M.avanzar(3)
M.lanzarEn("servidor", function() J.estado(b).entidad.quitarVida(1e6, e.entidad, "Espada") end)
local salta, cartel
for _ = 1, 16 do
	M.avanzar(0.1)
	escrito(j.PlayerGui, "victoria")
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetDescendants() do if es(x, "MemeCabra") then salta = true end end
		end
	end
	for _, x in j.PlayerGui.Reliquias:GetDescendants() do if es(x, "MemeCabra") and x.Visible then cartel = true end end
end
revisar("Al vencer a otro salta el dibujo de tu sonido, y va en el aviso", salta and cartel, `{salta} {cartel}`)
limpio("Tampoco en los letreros del mundo ni al vencer a otro", 50)
fin()
