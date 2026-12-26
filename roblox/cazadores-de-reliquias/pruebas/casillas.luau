-- La casilla 1 de la barra de Roblox es siempre el arma que elegiste. (En un celular la barra sólo enseña 3: al elegir otra arma en el menú,
-- ir a tu poder y tocar la casilla 1, te regresaba a la de antes.)
local UIS = M.servicios.UserInputService
local function pantalla(tactil, ancho, alto)
	UIS.TouchEnabled = tactil
	UIS.PreferredInput = if tactil then M.Enum.PreferredInput.Touch else M.Enum.PreferredInput.KeyboardAndMouse
	M.workspace.CurrentCamera.ViewportSize = { X = ancho, Y = alto }
end
M.ponerImagenes(iconos())
M.iniciar(FUENTES)
M.avanzar(1)
pantalla(true, 896, 414)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Habilidades = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Imagenes = M.modulo("ReplicatedStorage/Compartido/Imagenes")
local Mochila = M.modulo("ServerScriptService/Juego/Mochila")

local function alistar(nombre)
	local j = M.entrar(nombre)
	robot(j)
	M.avanzar(3)
	M.lanzarEn("servidor", function()
		J.darObjeto(j, "Fuego", 2, "p")
		for _, id in { "PocionVida", "PocionEnergia", "Amuleto", "PiedraRegreso" } do J.darConsumible(j, id, 3) end
		J.darObjeto(j, "Lanza", 4, "p") J.darObjeto(j, "Martillo", 3, "p") J.darObjeto(j, "Alba", 6, "p")
	end)
	M.avanzar(0.4)
	return j, J.estado(j)
end
local function idDe(t) return t and t:GetAttribute("Id") or "nada" end
local function enMano(j) return idDe(j.Character:FindFirstChildOfClass("Tool")) end
local function barra(j) local l = {} for n = 1, 12 do local t = M.casillas(j)[n] if t then table.insert(l, idDe(t)) end end return table.concat(l, " ") end
local function toca(j, cual) M.tocarBarra(j, cual) M.avanzar(0.35) end
local function menu(j, familia) M.remoto(j, "Equipar", familia) M.avanzar(0.45) end
local function enOrden(j) -- cada casilla enseña el letrero y el dibujo de lo que de verdad es, y nada se pierde ni se repite
	local vistos, bien = {}, true
	for _, t in M.casillas(j) do
		local id = idDe(t)
		local f = Habilidades.Familias[id]
		if vistos[id] or t.TextureId ~= (Imagenes.de("Icono_" .. id) or "") or (f and not string.find(t.Name, f.corto, 1, true)) or (f and not string.find(t.ToolTip, f.nombre, 1, true)) then bien = false end
		vistos[id] = true
	end
	for familia in J.estado(j).partida.reliquias do
		if Habilidades.Familias[familia].tipo == "arma" and not vistos[familia] then bien = false end
	end
	return bien
end

-- ===== Celular: lo que reportó el dueño =====
local j, e = alistar("Ana")
revisar("Empieza con la espada en la casilla 1 y el poder en la 2", idDe(M.casillas(j)[1]) == "Espada" and idDe(M.casillas(j)[2]) == "Fuego", barra(j))
local antes = j.Character:FindFirstChild("EnMano")
menu(j, "Martillo")
revisar("Eliges otra arma en el menú: queda en tu mano y en la casilla 1", enMano(j) == "Martillo" and idDe(M.casillas(j)[1]) == "Martillo" and atr(j, "Arma") == "Martillo|3", `{enMano(j)} / {barra(j)}`)
revisar("…y se ve en la mano la nueva, no la de antes", j.Character:FindFirstChild("EnMano") ~= nil and j.Character:FindFirstChild("EnMano") ~= antes)
toca(j, 2)
revisar("Vas a tu poder", enMano(j) == "Fuego" and atr(j, "Modo") == "poder")
toca(j, 1)
revisar("La casilla 1 te regresa al arma que elegiste, no a la anterior", enMano(j) == "Martillo" and atr(j, "Modo") == "arma" and atr(j, "Arma") == "Martillo|3", `{enMano(j)} / {barra(j)}`)
toca(j, 1)
revisar("Tocarla otra vez la guarda", enMano(j) == "nada" and atr(j, "Modo") == "")
menu(j, "Lanza")
revisar("Con las manos vacías también funciona", enMano(j) == "Lanza" and idDe(M.casillas(j)[1]) == "Lanza", barra(j))
revisar("Cada casilla dice lo que es y no se pierde ninguna arma", enOrden(j), barra(j))
menu(j, "Fuego") menu(j, "Alba") menu(j, "Fuego") toca(j, 1)
revisar("Estando en tu poder, eliges arma, vuelves al poder y la casilla 1 es la nueva", enMano(j) == "Alba", barra(j))
-- la lista completa de Roblox (lo que no cabe en las 3 casillas)
toca(j, "Martillo")
revisar("Un arma tomada de la lista de Roblox también pasa a la casilla 1", enMano(j) == "Martillo" and idDe(M.casillas(j)[1]) == "Martillo" and atr(j, "Arma") == "Martillo|3", `{enMano(j)} / {barra(j)}`)
toca(j, 2) toca(j, 1)
revisar("…y sigue ahí al volver del poder", enMano(j) == "Martillo", barra(j))
revisar("Después de tantos cambios todo sigue en orden", enOrden(j) and idDe(M.casillas(j)[2]) == "Fuego", barra(j))
M.pulsar(j, "Basico") M.avanzar(0.6)
revisar("Se pelea con la que ves", atr(j, "Arma") == "Martillo|3" and e.combo.familia == "Martillo", e.combo.familia)
-- peleando con otro jugador no se cambia
e.entidad.peleando = M.tiempo()
menu(j, "Lanza")
revisar("Peleando con otro jugador, el menú no cambia tu arma ni tu casilla 1", enMano(j) == "Martillo" and idDe(M.casillas(j)[1]) == "Martillo", barra(j))
e.entidad.peleando = M.tiempo()
toca(j, "Lanza")
revisar("…ni la lista de Roblox", enMano(j) == "Martillo" and idDe(M.casillas(j)[1]) == "Martillo" and atr(j, "Arma") == "Martillo|3", `{enMano(j)} / {barra(j)}`)
e.entidad.peleando = -1e9
-- morir
hum(j).Health = 0 M.avanzar(7)
revisar("Al reaparecer, la casilla 1 es la última que elegiste", vivo(j) and enMano(j) == "Martillo" and idDe(M.casillas(j)[1]) == "Martillo" and idDe(M.casillas(j)[2]) == "Fuego", barra(j))
menu(j, "Alba") toca(j, 2) toca(j, 1)
revisar("…y sigue funcionando después", enMano(j) == "Alba" and enOrden(j), barra(j))
-- se queda sin el arma de la casilla 1 (pasa al regresar de la partida de prueba)
M.lanzarEn("servidor", function() e.partida.reliquias.Alba = nil e.partida.arma = "Lanza" J.rotular(e, "Alba") J.tomar(j, "Lanza") end) M.avanzar(0.4)
revisar("Si esa arma se va, la casilla 1 no queda vacía", enMano(j) == "Lanza" and idDe(M.casillas(j)[1]) == "Lanza" and enOrden(j), barra(j))
for _, x in { 5, "Hack", {}, 0 / 0 } do M.remoto(j, "Casillas", x) M.avanzar(0.3) end
revisar("Datos falsos no cambian nada", J.estado(j).pocas == true)
M.salir(j) M.avanzar(1)

-- ===== Computadora: las 10 casillas se ven, así que cada tecla conserva su arma =====
pantalla(false, 1920, 1080)
local k = alistar("Beto")
local orden = barra(k)
local cual for n, t in M.casillas(k) do if idDe(t) == "Lanza" then cual = n end end
toca(k, cual) toca(k, 2) toca(k, cual)
revisar("En computadora la tecla de cada arma no cambia", enMano(k) == "Lanza" and barra(k) == orden and atr(k, "Arma") == "Lanza|4", barra(k))
M.pulsar(k, "Cambiar") M.avanzar(0.4) M.pulsar(k, "Cambiar") M.avanzar(0.4)
revisar("…y F va y vuelve entre tu poder y esa arma", enMano(k) == "Lanza" and barra(k) == orden, `{enMano(k)} / {barra(k)}`)
menu(k, "Martillo") toca(k, 2) toca(k, 1)
revisar("Desde el menú, la casilla 1 también es la que elegiste", enMano(k) == "Martillo" and enOrden(k), barra(k))
fin()
