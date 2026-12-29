-- PARTES: parte=motas | parte=jefe | parte=lento y cuadros=12 | parte=lento y cuadros=60
-- Que una pelea grande no trabe un celular: los estallidos iguales comparten emisor, un jefe medio transparente no encima sus luces en la
-- pantalla, y si aun así va lento, el juego apunta a qué se le fue el tiempo.
local parte = M.datos.parte or "motas"

if parte == "motas" then
	vestir()
	M.iniciar(FUENTES)
	M.avanzar(1)
	local j = M.entrar("Ana")
	M.avanzar(6)
	local Vfx, Dibujo
	M.lanzarEn(j, function() Vfx, Dibujo = M.modulo("Players/Ana/PlayerScripts/Vfx"), M.modulo("Players/Ana/PlayerScripts/Dibujo") end)
	local mt, n = getmetatable(M.workspace), 0
	local de = mt.__newindex
	mt.__newindex = function(x, k, v)
		if type(x.d) == "table" and x.d.clase == "ParticleEmitter" and k ~= "Enabled" then n += 1 end
		return de(x, k, v)
	end
	local NARANJA, AZUL = { 1, 0.5, 0 }, { 0, 0.3, 1 }
	local function suelta(x, color, mas) -- un estallido en `x`: de qué emisor salió y cuántas cosas hubo que cambiarle
		local m = { n = 4, color = M.Color3.new(table.unpack(color)), tam = { 2, 1 }, vida = { 0.4, 0.8 }, vel = { 3, 9 }, abre = 40 }
		for k, v in mas or {} do m[k] = v end
		if m.cada then m.n = nil end
		n = 0
		local p
		M.lanzarEn(j, function() p = Vfx.motas("FxCuadritos", M.CFrame.new(x, 5, 40), m) end)
		return p, n
	end
	local function tono(p) local e = p:FindFirstChildOfClass("ParticleEmitter") return e.Color[1] end
	local a = suelta(0, NARANJA)
	M.avanzar(0.3)
	local b, cambios = suelta(12, NARANJA)
	revisar("El mismo estallido otra vez sale del mismo emisor, sin cambiarle nada", b == a and cambios == 0, `{cambios} cambios`)
	revisar("…y sale de donde toca", (b.Position - v3(12, 5, 40)).Magnitude < 0.1)
	local c = suelta(20, NARANJA)
	revisar("Dos en el mismo cuadro usan dos emisores, para que cada uno salga de su lugar", c ~= b and (b.Position - v3(12, 5, 40)).Magnitude < 0.1)
	M.avanzar(0.3)
	local d = suelta(30, AZUL)
	revisar("Uno de otro color no le toca nada a los que siguen en el aire", d ~= b and d ~= c and tono(b).B < 0.1 and tono(d).B > 0.9)
	M.avanzar(2)
	local f = suelta(0, NARANJA, { cada = 20, dura = 1.5 })
	M.avanzar(0.3)
	local g = suelta(5, NARANJA)
	revisar("El que va soltando seguido es de un solo dueño", g ~= f and (f.Position - v3(0, 5, 40)).Magnitude < 0.1)
	M.avanzar(3)
	local h = suelta(0, NARANJA, { pega = true })
	M.avanzar(0.3)
	local i = suelta(5, NARANJA, { pega = true })
	revisar("…y el que se mueve con algo, también", h ~= i)
	M.avanzar(3)
	-- con «Destellos fuertes» apagado, uno que quedó puesto con todo su brillo ya no sirve igual
	local fuerte = suelta(0, NARANJA):FindFirstChildOfClass("ParticleEmitter").Brightness
	M.lanzarEn("servidor", function() j:SetAttribute("AjusteDestellos", false) end)
	M.avanzar(2)
	local suave = suelta(0, NARANJA):FindFirstChildOfClass("ParticleEmitter").Brightness
	revisar("Al apagar «Destellos fuertes», el siguiente ya sale con menos brillo", fuerte > 1.5 and suave <= 1, `de {fuerte} a {suave}`)
	-- por más que se repita, no se juntan emisores de más
	local usados = {}
	for k = 1, 60 do
		usados[suelta(k % 7, NARANJA)] = true
		M.avanzar(0.15)
	end
	local cuantos = 0
	for _ in usados do cuantos += 1 end
	revisar("Sesenta estallidos iguales, uno tras otro, salen de uno o dos emisores", cuantos <= 2, cuantos)
	mt.__newindex = de
	-- lo que se dibuja por primera vez se cuenta una sola vez
	local Gasto, dice = nil, {}
	M.lanzarEn(j, function()
		Gasto = M.modulo("Players/Ana/PlayerScripts/Gasto")
		Gasto.corta(30) Gasto.corta(30)
		dice[1] = Gasto.estrenos()
		Vfx.motas("FxGeiser", M.CFrame.new(0, 5, 40), { n = 1, color = M.Color3.new(1, 1, 1), tam = { 1 }, vida = { 0.3 } })
		dice[2] = Gasto.estrenos()
		dice[3] = Gasto.corta(30)
		dice[4] = Gasto.corta(30)
		Vfx.motas("FxGeiser", M.CFrame.new(0, 5, 40), { n = 1, color = M.Color3.new(1, 1, 1), tam = { 1 }, vida = { 0.3 } })
		dice[5] = Gasto.corta(30)
		dice[6] = Gasto.estrenos()
	end)
	revisar("El testigo sabe qué se dibuja por primera vez, y nada más esa vez", dice[1] == "nada" and dice[2] == "1 (FxGeiser)" and dice[3] == true and dice[4] == true and dice[5] == false and dice[6] == "nada", `{dice[1]} · {dice[2]} · {dice[3]} · {dice[4]} · {dice[5]} · {dice[6]}`)
	fin()
	return
end

if parte == "jefe" then
	vestir("JefePiedra", "JefeLeviatan")
	M.iniciar(FUENTES)
	M.avanzar(1)
	M.sinPortada = true
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(4)
	local e = J.estado(j)
	e.entidad.invulnerable = 1e9
	e.partida.mision = mision("fin")
	for _, tipo in { "JefePiedra", "JefeLeviatan" } do
		local base = BASES[tipo]
		local p = base * v3(0, 0, 26)
		teletransportar(j, p.X, p.Z)
		mirar(j, base * v3(0, 3, 0))
		M.avanzar(9)
		local m
		for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == tipo then m = x end end
		m.info.dano, m.info.velocidad = 0, 0 -- quieto donde está
		local function mide() -- cuántas luces se ven, y lo menos quitado que va lo que está pegado a la cámara
			local luces, cerca, pegadas, menos, piezas = 0, 1, 0, 1, 0
			M.lanzarEn(j, function()
				local ojo = M.workspace.CurrentCamera.CFrame.Position
				for _, q in cuerpoDe(j, tipo):GetDescendants() do
					if q:IsA("BasePart") and q.Transparency < 1 then
						local v = q.LocalTransparencyModifier or 0
						piezas += 1
						menos = math.min(menos, v)
						if string.find(q.Name, "_luz", 1, true) and v < 1 then luces += 1 end
						local l, s = q.CFrame:PointToObjectSpace(ojo), q.Size / 2
						if math.max(math.abs(l.X) - s.X, math.abs(l.Y) - s.Y, math.abs(l.Z) - s.Z) < 3.5 then
							cerca, pegadas = math.min(cerca, v), pegadas + 1
						end
					end
				end
			end)
			return luces, cerca, pegadas, menos, piezas
		end
		M.lanzarEn("servidor", function() m.listo = 1e9 end)
		M.avanzar(1.5)
		local luces, _, _, menos, piezas = mide()
		revisar(`{tipo}: de frente se ve entero, con sus luces`, luces > 3 and menos == 0 and piezas > 15, `{luces} luces de {piezas} piezas`)
		-- le das la espalda, pegado a él: queda entre la cámara y tú
		local yo = m.pos + base:VectorToWorldSpace(v3(0, 0, 11))
		teletransportar(j, yo.X, yo.Z)
		mirar(j, yo + base:VectorToWorldSpace(v3(0, 0, 40)))
		local peorCerca, vistas, masLuces, minimo = 1, 0, 0, 1
		M.avanzar(1.2)
		for _ = 1, 12 do
			M.avanzar(0.1)
			local l, c, n, x = mide()
			masLuces, peorCerca, vistas, minimo = math.max(masLuces, l), math.min(peorCerca, c), vistas + n, math.min(minimo, x)
		end
		revisar(`{tipo}: cuando te tapa, se aclara y sus luces no se dibujan`, minimo > 0.7 and masLuces == 0, `lo menos aclarado, {minimo}; luces a la vista, {masLuces}`)
		if vistas > 0 then
			revisar(`{tipo}: …y lo que está pegado a la cámara se quita entero`, peorCerca == 1, `{vistas} piezas; la que menos, {peorCerca}`)
		end
		p = m.pos + base:VectorToWorldSpace(v3(0, 0, 26))
		teletransportar(j, p.X, p.Z)
		mirar(j, m.pos)
		M.avanzar(2)
		luces, _, _, menos = mide()
		revisar(`{tipo}: al volver enfrente, todo regresa`, luces > 3 and menos == 0, `{luces} luces, {menos}`)
	end
	fin()
	return
end

-- ===== Lo que apunta cuando va lento =====
local cuadros = tonumber(M.datos.cuadros) or 60
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(45)
local lentos, medios = {}, nil
for _, a in M.avisos do
	medios = string.match(tostring(a), "%[Testigo%] medios segundos .+") or medios
	local van = string.match(tostring(a), "%[Testigo%] lento: (%d+) cuadros")
	if van then table.insert(lentos, { tonumber(van), a, tonumber(string.match(a, "a los (%d+) s")) }) end
end
local malosCon, con, malosSin, sin = string.match(medios or "", "cuadros: (%d+) de (%d+) con algo recién estrenado, (%d+) de (%d+) sin nada nuevo")
malosCon, con, malosSin, sin = tonumber(malosCon) or -1, tonumber(con) or -1, tonumber(malosSin) or -1, tonumber(sin) or -1
local todos = con + sin
revisar("Al rato dice cuántos medios segundos fueron lentos, con y sin algo recién estrenado", todos >= 30 and todos <= 45 and (if cuadros == 12 then malosCon == con and malosSin == sin else malosCon + malosSin == 0), medios)
if cuadros >= 28 then
	revisar("Un aparato que va bien no apunta nada", #lentos == 0, #lentos)
else
	local uno = lentos[1]
	revisar("Uno lento lo apunta, con sus cuadros por segundo", uno ~= nil and math.abs(uno[1] - cuadros) <= 1, uno and uno[2])
	revisar("…a qué se le fue el tiempo y en qué lugar", uno ~= nil and string.find(uno[2], "tarjeta %d") and string.find(uno[2], "programas: ") and string.find(uno[2], "dibujos con ") and string.find(uno[2], "s en Ruinas: ") and string.find(uno[2], "estrenó ") and string.find(uno[2], "texturas %d"), uno and uno[2])
	local junto = math.huge
	for i = 2, #lentos do junto = math.min(junto, lentos[i][3] - lentos[i - 1][3]) end
	revisar("…sin llenar la bitácora: no antes de los 20 segundos, ni más seguido que cada 4", #lentos >= 2 and lentos[1][3] >= 20 and junto >= 4 and #lentos <= 15, `{#lentos} veces; la primera a los {uno and uno[3]} s; entre una y otra, {junto} s`)
end
fin()
