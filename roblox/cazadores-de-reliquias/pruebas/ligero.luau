-- Lo que el juego ocupa en la memoria de un aparato. En pixel art Roblox guarda completa la textura de cada juego de piezas mientras alguna esté en
-- el mundo; a un celular de 2 a 4 GB no le caben todas. Por eso cada quien carga sólo con lo que ve: al entrar, el mapa; la sala de un jefe apartado
-- y el cielo de una zona, hasta que llega ahí.
-- PARTES: aparato=celular | aparato=pc
local CELULAR = M.datos.aparato ~= "pc"
M.CIELOS = { "Abismo", "Alba", "Atrio", "Cima", "Eclipse", "Fundicion", "Guerra", "Nido", "Ruinas", "Sangre", "Selva" }
local deQuien = vestirNuevo()
M.servicios.UserInputService.TouchEnabled = CELULAR
M.iniciar(FUENTES)
M.avanzar(1)
M.internet = internet(deQuien, { imagen = 0.2, paquete = 0.2, malla = 0.1, sonido = 0.1 })
M.sinPortada = true
local mapa = M.workspace.Mapa
local a = M.entrar("Ana")
robot(a)
local J, Config = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Config")

local function bajo() -- los juegos de piezas y los cielos que ya bajaron, y lo que ocupan
	local kits, cielos, mb = {}, {}, 0
	for id in M.pidieron do
		if deQuien[id] then
			kits[deQuien[id]] = true
			mb += M.modulo("ServerScriptService/Juego/Fichas/" .. deQuien[id]).pesa
		end
		local cielo = string.match(M.imagenes[id] or "", "^Cielo(%a+)_")
		if cielo then cielos[cielo] = true end
	end
	return kits, cielos, mb
end
local function lista(t) local l = {} for n in t do table.insert(l, n) end table.sort(l) return table.concat(l, ", ") end

M.avanzar(40, function() return J.estado(a) ~= nil end)
J.estado(a).entidad.invulnerable = 1e9
M.avanzar(40)
local kits, cielos, mb = bajo()
revisar("Recién llegado, las texturas del mundo ocupan menos de 70 MB", mb > 20 and mb < 70, string.format("%.0f MB: %s", mb, lista(kits)))
local salas = {}
for _, z in Config.Aparte do
	local kit = if z.clima == "Alba" then "Alborada" else z.clima
	if kits[kit] then salas[kit] = true end
end
revisar("En el refugio nadie carga con las salas de los jefes apartados", next(salas) == nil, lista(salas))
revisar("Pero sus puertas sí se ven", kits.Puertas == true)
if CELULAR then
	revisar("En el celular, del cielo sólo baja el de aquí", cielos.Ruinas and lista(cielos) == "Ruinas", lista(cielos))
else
	revisar("En la computadora ya están los cuatro cielos del mapa", lista(cielos) == "Guerra, Ruinas, Sangre, Selva", lista(cielos))
	fin()
	return
end

-- ===== De un viaje, sin haberse acercado =====
-- El cielo de allá todavía no baja: sigue el de antes, y cambia en cuanto llega.
local function puesto()
	local que
	M.lanzarEn(a, function()
		for _, x in M.servicios.Lighting:GetChildren() do
			if x:IsA("Sky") then que = string.match(M.imagenes[x.SkyboxFt] or "", "^Cielo(%a+)_") end
		end
	end)
	return que
end
local function clima(que)
	M.lanzarEn(a, function() M.modulo("Players/Ana/PlayerScripts/Cine").clima(Config.Climas[que], 0) end)
end
local aqui = puesto()
M.internet = internet(deQuien, { imagen = 3, paquete = 0.2, malla = 0.1, sonido = 0.1 })
clima("Guerra") M.avanzar(1)
revisar("De viaje a donde el cielo no ha bajado, sigue el de antes", aqui == "Ruinas" and puesto() == "Ruinas", `{aqui} → {puesto()}`)
M.avanzar(12)
revisar("Y en cuanto baja, cambia", puesto() == "Guerra", puesto())
clima("Ruinas") M.avanzar(0.2)
revisar("El que ya bajó se pone de inmediato", puesto() == "Ruinas", puesto())
M.internet = internet(deQuien, { imagen = 0.2, paquete = 0.2, malla = 0.1, sonido = 0.1 })

-- ===== Conforme llega =====
teletransportar(a, 0, 62) M.avanzar(3) -- antes de salir del refugio
kits, cielos = bajo()
revisar("El cielo de la zona roja baja al acercarse, sin haber entrado", cielos.Sangre and not cielos.Selva, lista(cielos))
teletransportar(a, 0, -462) M.avanzar(3)
kits, cielos = bajo()
revisar("Y el del templo, junto a su puerta", cielos.Selva == true, lista(cielos))
for _, q in { { "Fundicion", "EntradaFundicion" }, { "Nido", "EntradaNido" }, { "Abismo", "EntradaAbismo" }, { "Cima", "EntradaCima" } } do
	local p = mapa[q[2]].Position
	teletransportar(a, p.X * 0.94, p.Z * 0.94)
	M.avanzar(6)
	kits, cielos = bajo()
	revisar(`Junto a la puerta de {q[1]} ya bajan su sala y su cielo`, kits[q[1]] == true and cielos[q[1]] == true, lista(cielos))
end
revisar("La del último jefe no baja mientras no tengas sus ocho sellos", not kits.Atrio and not cielos.Atrio, lista(kits))
_, _, mb = bajo()
revisar("Ni recorriendo el mapa entero pasan de 110 MB", mb < 110, string.format("%.0f MB", mb))
fin()
