-- Cada juego de piezas llega cuando Roblox lo entrega, en cualquier orden. Nada se puede quedar sin un pedazo porque su compañero llegó tarde: el
-- mundo, con las salas de los jefes, tiene que quedar completo lleguen como lleguen.
-- PARTES: orden=derecho | orden=reves | orden=puertas | orden=salteado
local ORDEN = M.datos.orden or "derecho"
vestir()
do -- las salas apartadas se arman al acercarse: aquí, todas desde el principio, conforme les llega lo suyo
	local f = fuente("StarterPlayer/StarterPlayerScripts/Paisaje")
	local n
	f.fuente, n = string.gsub(f.fuente, "pedido = false, visto = 0", "pedido = true, visto = 0")
	assert(n == 1, "cambió cómo se apuntan las salas apartadas")
	f.fuente, n = string.gsub(f.fuente, "\nreturn Paisaje%s*$", "\nfunction Paisaje.carpetas() local l = { carpeta } for _, a in apartes do table.insert(l, a.f) end return l end\nreturn Paisaje\n")
	assert(n == 1, "cambió el final de Paisaje")
end
local kits = {}
for _, tipo in M.kitDe do table.insert(kits, tipo) end
table.sort(kits)
for i, tipo in kits do
	M.tardaKit[tipo] = if ORDEN == "derecho" then 0.5 + i * 0.15
		elseif ORDEN == "reves" then 0.5 + (#kits - i) * 0.15
		elseif ORDEN == "puertas" then (if tipo == "Puertas" then 14 else 0.5)
		else 0.5 + (i * 37 % #kits) * 0.15
end
M.sinPortada = true
M.iniciar(FUENTES)
local a = M.entrar("Ana")
robot(a)
local J, Config = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Config")
M.avanzar(40, function() return J.estado(a) ~= nil end)
J.estado(a).entidad.invulnerable = 1e9
local vestido, faltaron = 0, {}
M.avanzar(18) -- ya llegó hasta el último
for _ = 1, 30 do
	M.avanzar(2)
	M.lanzarEn(a, function()
		local P = M.modulo("Players/Ana/PlayerScripts/Paisaje")
		vestido = P.vestido()
		for n in P.faltaron or {} do faltaron[n] = true end
	end)
	if vestido >= 1 then break end
end
M.avanzar(6)
revisar(`{ORDEN}: el mundo se termina de armar`, vestido >= 1, vestido)
local lista = {}
for n in faltaron do table.insert(lista, n) end
table.sort(lista)
revisar(`{ORDEN}: nada se quiso poner antes de que llegara`, #lista == 0, table.concat(lista, ", "))
-- Los emblemas de los ocho sellos están tres veces: en su estela del refugio, en la puerta y en el pedestal de la plaza.
local cuenta = {}
local function busca(x)
	for _, p in x:GetDescendants() do
		if p:IsA("MeshPart") then
			local que = string.match(p.d.p.MeshId or "", "/(Emblema%a+)$")
			if que then cuenta[que] = (cuenta[que] or 0) + 1 end
		end
	end
end
M.lanzarEn(a, function()
	local P = M.modulo("Players/Ana/PlayerScripts/Paisaje")
	for _, f in P.carpetas() do busca(f) end
end)
local mal = {}
for _, s in Config.Sellos do
	local que = "Emblema" .. string.sub(s.jefe, 5)
	if cuenta[que] ~= 3 then table.insert(mal, `{que}: {cuenta[que] or 0}`) end
end
revisar(`{ORDEN}: los ocho emblemas están en su estela, en la puerta y en la plaza`, #mal == 0, table.concat(mal, ", "))
fin()
