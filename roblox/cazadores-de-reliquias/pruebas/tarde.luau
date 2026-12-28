-- Quien llega a media pelea ve al jefe igual que quien ya estaba: despierto, en su segunda fase y con la puerta cerrada; y ve a los demás con
-- lo que traen puesto. Ana pelea desde el principio, Beto entra al juego a media pelea y Caro andaba en el refugio y va a ayudar.
-- Y si todos se van, el jefe se vuelve a dormir: a la siguiente despierta otra vez como la primera.
--   tipo=JefeX   espera=n (segundos entre que el jefe cambia de fase y llega el otro)
-- PARTES: tipo=JefeAlba | tipo=JefeAutomata | tipo=JefeFenix | tipo=JefeFenix,espera=3
local tipo = M.datos.tipo or "JefeAlba"
vestir(tipo)
M.sinPortada = true
M.iniciar(FUENTES)
M.avanzar(1)
local J, Config = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Config")
local Enemigos, Plan = M.modulo("ServerScriptService/Juego/Enemigos"), M.modulo("ServerScriptService/Juego/Jefes")
local a = M.entrar("Ana") robot(a) M.avanzar(4)
local lejos = M.entrar("Caro") robot(lejos) M.avanzar(4)
preparar(a, 40, { "Espada|3", "Hielo|3" }, 30, 1)
M.avanzar(1)
J.estado(a).entidad.invulnerable = 1e9

-- Lo que enseña el aparato de `j` de cada pieza del jefe: qué tan transparente, de qué color y de qué tamaño.
local function ve(j, tipo)
	local r = {}
	M.lanzarEn(j, function()
		local c = cuerpoDe(j, tipo)
		if not c then return end
		for _, p in c:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "Vaho" and not string.find(p.Name, "^Arco%d") then -- el vapor y las chispas salen cuando salen
				local i = 1
				while r[`{p.Name}#{i}`] do i += 1 end
				local guardada = p.Position.Y > 2900 or p.Position.Y < -60
				r[`{p.Name}#{i}`] = { t = if guardada then 1 else 1 - (1 - p.Transparency) * (1 - (p.LocalTransparencyModifier or 0)), c = p.Color, s = p.Size.Magnitude }
			end
		end
	end)
	return r
end
-- Lo que late (luces, grietas) va cada quien a su ritmo: se junta lo más encendido y lo más visible de unos segundos.
local function junta(ven, veces, cada)
	for _ = 1, veces do
		for j, r in ven do
			for q, x in ve(j, tipo) do
				local y = r[q]
				if y then
					y.t, y.s = math.min(y.t, x.t), math.max(y.s, x.s)
					if x.c.R + x.c.G + x.c.B > y.c.R + y.c.G + y.c.B then y.c = x.c end
				else
					r[q] = x
				end
			end
		end
		cada()
	end
	return ven
end
local function distinto(uno, otro) -- cuántas piezas compara y cuáles no se ven igual
	local n, raras = 0, {}
	for q, x in uno do
		n += 1
		local y = otro[q]
		if not y then table.insert(raras, q .. " no está")
		elseif math.abs(x.t - y.t) > 0.25 then table.insert(raras, string.format("%s se ve %.2f / %.2f", q, 1 - x.t, 1 - y.t))
		elseif x.t < 0.9 and math.abs(x.c.R - y.c.R) + math.abs(x.c.G - y.c.G) + math.abs(x.c.B - y.c.B) > 0.45 then
			table.insert(raras, string.format("%s %.2f,%.2f,%.2f / %.2f,%.2f,%.2f", q, x.c.R, x.c.G, x.c.B, y.c.R, y.c.G, y.c.B))
		elseif x.t < 0.9 and math.abs(x.s - y.s) > 0.2 * math.max(x.s, y.s) then table.insert(raras, string.format("%s mide %.1f / %.1f", q, x.s, y.s)) end
	end
	table.sort(raras)
	return n, raras
end
local function di(n, raras) return `{n} piezas: {table.concat(raras, " · ", 1, math.min(12, #raras))}` end

local z = Config.Enemigos[tipo].jefe.zona
local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
local m
for _, x in Enemigos.lista() do if x.tipo == tipo then m = x end end
local function llega() -- lo que ve al llegar, antes de que el jefe despierte; y luego espera a que despierte
	teletransportar(a, cx, cz + 27) M.avanzar(0.3)
	local dormido = junta({ [a] = {} }, 4, function() M.avanzar(0.2) end)[a]
	local ya = m.raiz:GetAttribute("Despierto") == true
	M.avanzar(4)
	return dormido, ya
end
if not M.datos.espera then
	local antes, ya = llega()
	revisar(`{tipo} duerme hasta que alguien llega`, not ya and m.raiz:GetAttribute("Despierto") == true)
	local despierto = junta({ [a] = {} }, 6, function() m.listo = 1e9 M.avanzar(0.25) end)[a]
	local _, cambia = distinto(antes, despierto)
	teletransportar(a, 0, 30)
	M.avanzar(Config.Jefe.ReinicioSinJugadores + 4)
	local luego, seguia = llega()
	local n, raras = distinto(antes, luego)
	revisar(`{tipo}: si se queda solo se vuelve a dormir, y a la siguiente despierta como la primera vez`, #cambia > 0 and not seguia and #raras == 0, di(n, raras))
else
	llega()
end
M.lanzarEn("servidor", function()
	m.vida, m.fase = m.vidaMax * 0.45, 2
	Plan[tipo].cambio(m, M.tiempo())
end)
local hasta = M.tiempo() + (tonumber(M.datos.espera) or if tipo == "JefeFenix" then 18 else 9)
while M.tiempo() < hasta do m.listo = 1e9 M.avanzar(0.2) end -- sin atacar: si no, despertaría al ver el siguiente golpe
local b = M.entrar("Beto") robot(b) M.avanzar(4)
J.estado(b).entidad.invulnerable = 1e9
teletransportar(b, cx + 6, cz + 27)
teletransportar(lejos, cx - 6, cz + 27)
J.estado(lejos).entidad.invulnerable = 1e9
m.listo = 1e9
M.avanzar(if M.datos.espera then 1.5 else 4)
local fase = m.raiz:GetAttribute("Fase")
local ven = junta({ [a] = {}, [b] = {}, [lejos] = {} }, 16, function() m.listo = 1e9 M.avanzar(0.25) end)
for que, j in { ["quien entra al juego a media pelea"] = b, ["quien andaba en el refugio"] = lejos } do
	local n, raras = distinto(ven[a], ven[j])
	revisar(`{tipo} (fase {fase}): {que} lo ve igual`, n > 20 and #raras == 0, di(n, raras))
	local pared = false
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Cortina" and f.d.lado == j and f:FindFirstChild("Pared", true) then pared = true end
	end
	revisar(`{tipo}: y con la puerta cerrada`, pared)
end
local function mano(j) -- cuántas piezas dibuja su aparato del arma de quien ya estaba
	local x = 0
	M.lanzarEn(j, function()
		for _, p in a.Character:GetDescendants() do if p.Name == "EnMano" and p.d.lado == j then x += #p:GetDescendants() end end
	end)
	return x
end
if atr(a, "Modo") ~= "arma" then M.tocarBarra(a, 1) M.avanzar(1) end
revisar("Ve a quien ya estaba con su arma en la mano", mano(a) > 0 and mano(b) == mano(a), `{mano(a)} y {mano(b)}`)
fin()
