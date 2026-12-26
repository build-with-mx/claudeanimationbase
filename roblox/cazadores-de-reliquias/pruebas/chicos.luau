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
fin()
