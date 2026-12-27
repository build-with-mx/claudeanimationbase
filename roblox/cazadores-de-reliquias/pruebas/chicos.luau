-- Los enemigos chicos que pegan de cerca dan su golpe con su propio dibujo (sable, puño de piedra, mano vendada, hacha en llamas),
-- justo cuando el golpe llega, y sin dibujo revienta como siempre.
vestir(table.unpack(CHICOS))
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Hojas = M.modulo("ReplicatedStorage/Compartido/Hojas")
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)

local cerca, sin = {}, {}
for tipo, info in Config.Enemigos do
	if not info.jefe and info.barrido then
		table.insert(cerca, tipo)
		if not (info.golpe and Hojas["EstChicos" .. info.golpe]) then table.insert(sin, tipo) end
	end
end
table.sort(cerca)
revisar("Los que pegan de cerca tienen cada uno su dibujo", #cerca == 4 and #sin == 0, `{table.concat(cerca, " ")}; sin dibujo: {table.concat(sin, " ")}`)

local function veo(nombre) -- ¿lo tengo en pantalla?
	local id
	M.lanzarEn(j, function() id = M.modulo("ReplicatedStorage/Compartido/Imagenes").de(nombre) end)
	local n = 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Motas" and f.d.lado == j then
			for _, p in f:GetChildren() do
				local g = p:FindFirstChild("Estampa")
				local i = g and g.Enabled and g:FindFirstChildOfClass("ImageLabel")
				if i and id and i.Image == id then n += 1 end
			end
		end
	end
	return n
end

for _, tipo in cerca do
	local info, suyo = Config.Enemigos[tipo], nil
	for _, m in Enemigos.lista() do if m.tipo == tipo and m.vida > 0 then suyo = suyo or m end end
	e.entidad.invulnerable = 0
	hum(j).MaxHealth, hum(j).Health = 1e6, 1e6
	teletransportar(j, suyo.pos.X, suyo.pos.Z + 5) mirar(j, suyo.pos)
	local salio, dolio = nil, nil
	for _ = 1, 260 do
		M.avanzar(1 / 30)
		hum(j).MaxHealth = 1e6
		if raiz(j).Position.Y > 0 then teletransportar(j, suyo.pos.X, suyo.pos.Z + 5) end
		if not dolio and hum(j).Health < 1e6 - 1 then dolio = M.tiempo() end
		if not salio and veo("EstChicos" .. info.golpe) > 0 then salio = M.tiempo() end
		if salio and dolio then break end
	end
	revisar(`{info.nombre}: su golpe es {info.golpe} y sale justo cuando duele`, salio ~= nil and dolio ~= nil and math.abs(salio - dolio) < 0.12, salio and dolio and `{math.floor((salio - dolio) * 1000)} ms` or `dibujo {salio}, daño {dolio}`)
	e.entidad.invulnerable = 1e9
	hum(j).Health = 1e6
	M.avanzar(1.5)
end
teletransportar(j, 0, 40) M.avanzar(1.5)
local queda = 0
for _, tipo in cerca do queda += veo("EstChicos" .. Config.Enemigos[tipo].golpe) end
revisar("Al irte no queda ningún golpe pintado", queda == 0, queda)
local con, sinel
M.lanzarEn(j, function()
	local E, aqui = M.modulo("Players/Ana/PlayerScripts/Efectos"), raiz(j).Position
	con = E.golpeChico("Sable", "Espada", aqui - v3(0, 0, 12), v3(0, 0, 1), aqui - v3(0, 0, 8))
	sinel = E.golpeChico("NoExiste", "Espada", aqui - v3(0, 0, 12), v3(0, 0, 1), aqui - v3(0, 0, 8))
end)
revisar("Con dibujo sale el suyo y sin dibujo se avisa para que reviente como siempre", con == true and sinel == false, `{con} {sinel}`)

-- ===== conexión lenta: si en tu pantalla ya te habías quitado, no te pega =====
local Tacticas = M.modulo("ServerScriptService/Juego/Tacticas")
local uno
for _, m in Enemigos.lista() do if m.tipo == cerca[1] and m.vida > 0 then uno = uno or m end end
for _, m in Enemigos.lista() do m.listo = 1e9 end -- los demás no atacan
local function golpe(ping, sale) -- `sale`: cuánto antes de que se llene el círculo en su pantalla da el paso (nil: ahí se queda)
	local x, z = 0, -120
	M.red, M.ping = ping > 0, ping
	teletransportar(j, x, z)
	M.avanzar(1.5)
	hum(j).MaxHealth, hum(j).Health = 1e6, 1e6
	e.entidad.invulnerable = 0
	local antes = hum(j).Health
	local centro = v3(x, raiz(j).Position.Y - 3, z)
	M.lanzarEn("servidor", function() Tacticas.golpeAvisado(uno, centro, 6, 0.6, 10) end)
	M.avanzar(0.6 + ping / 2 - (sale or 0))
	if sale then raiz(j).CFrame = raiz(j).CFrame + v3(9, 0, 0) end
	M.avanzar(0.6)
	M.red, M.ping = false, 0
	e.entidad.invulnerable = 1e9
	return hum(j).Health < antes - 1
end
revisar("Quien se queda en el círculo recibe el golpe, con buena o con mala conexión", golpe(0) and golpe(0.2))
revisar("Quien en su pantalla se quitó a tiempo se salva, con buena o con mala conexión", not golpe(0, 0.07) and not golpe(0.2, 0.07))
fin()
