-- MINUTOS: 20
-- Una pelea de verdad contra un jefe furioso, vista con la cámara y la pantalla de quien juega, cuadro por cuadro: con ella
-- herramientas/simulador/medir_destellos.py cuenta los destellos por segundo.
-- datos: tipo (JefePiedra…), familia (Rayo…), dur en segundos, amigos=3 (otros tantos pegándole al jefe), escena=fase|muerte (en vez de la
-- pelea, cómo se transforma o cómo cae)
local D = M.datos
local function num(k, x) return tonumber(D[k]) or x end
local tipo, familia, CPS = D.tipo or "JefePiedra", D.familia or "Rayo", 30
vestir(tipo, "JefePiedra", "JefeFenix", "JefeDragon")
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J, C = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
M.workspace.CurrentCamera.ViewportSize = { X = num("ancho", 448), Y = num("alto", 207) }
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
e.partida.mision = mision("fin")
darReliquia(j, "Espada", 6, 50, 2)
darReliquia(j, familia, 6, 50, 2)
M.lanzarEn("servidor", function() J.publicar(e) end)
local base = BASES[tipo]
do
	local p = base * v3(3, 0, 26)
	teletransportar(j, p.X, p.Z)
	mirar(j, base * v3(0, 6, 0))
end
M.avanzar(9)
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == tipo then m = x end end
m.entidad.invulnerable = 0
local function acercate()
	robots[j].destino, robots[j].cerca = v3(m.pos.X, 0, m.pos.Z), 26
	mirar(j, v3(m.pos.X, 3, m.pos.Z))
end
-- a menos de media vida se enfurece él solo, con todo y su cambio
M.lanzarEn("servidor", function() m.vida, m.vidaMax = 0.49e9, 1e9 end)
for _ = 1, 900 do
	if m.fase == 2 and (D.escena == "fase" or m.raiz:GetAttribute("Fase") == 2 and m.ocupado < M.tiempo() + 0.3) then break end
	if vivo(j) then acercate() end
	M.avanzar(1 / 30)
end
revisar("Está furioso", m.fase == 2)
M.grabando = true

-- la cámara voltea hacia el jefe con suavidad, como la de una persona
local function haciaEl() local d = m.pos - raiz(j).Position return v3(d.X, 0, d.Z) end
local rumbo = haciaEl().Unit
M.camaraDe[j] = function(r)
	local lejos = j.d.zoom or 13
	return M.CFrame.lookAt(r.Position - rumbo * lejos + v3(0, lejos * 0.46, 0), r.Position + rumbo * 10 + v3(0, 2, 0))
end
-- los amigos, alrededor del jefe: llegan los mismos avisos que manda el servidor en una pelea
local otros, pendientes = {}, {}
for i = 1, num("amigos", 0) do
	otros[i] = { id = 5000 + i, giro = i / (num("amigos", 0) + 1) * math.pi * 2, familia = ({ "Espada", "Hielo", "Martillo", "Rayo" })[(i - 1) % 4 + 1], vez = i * 3, sigue = M.tiempo() + i * 0.13 }
end
local function amigos()
	for _, o in otros do
		if M.tiempo() < o.sigue then continue end
		o.sigue = M.tiempo() + 0.6
		o.vez += 1
		local cual = if o.vez % 12 == 0 then 4 elseif o.vez % 4 == 0 then 2 + o.vez // 4 % 2 else 1
		local h = Hab.Familias[o.familia].habilidades[cual]
		local atras = raiz(j).Position - m.pos
		local a = math.atan2(atras.Z, atras.X) + o.giro
		local rival = v3(m.pos.X, 3, m.pos.Z)
		local pos = rival + v3(math.cos(a), 0, math.sin(a)) * 18
		M.lanzarEn("servidor", function()
			C.efecto("habilidad", pos, { quien = o.id, familia = o.familia, indice = cual, rareza = 5, pos = pos, dir = (rival - pos).Unit, punto = rival, largo = h.alcance, rework = 2, combo = if cual == 1 then o.vez % 4 + 1 else nil })
		end)
		for g = 1, h.golpes or 1 do table.insert(pendientes, { M.tiempo() + (h.retraso or 0.1) + (g - 1) * (h.intervalo or 0), o }) end
	end
	for i = #pendientes, 1, -1 do
		if M.tiempo() >= pendientes[i][1] then
			local o = table.remove(pendientes, i)[2]
			M.lanzarEn("servidor", function()
				m.entidad.quitarVida(5, nil, o.familia)
				C.efecto("dano", m.pos, { pos = m.pos + v3(0, 8, 0), cantidad = 18, ventaja = 1, familia = o.familia, radio = 5, quien = 0, de = o.id })
			end)
		end
	end
end

local turno, k = 0, if D.escena == "fase" then 0 else -45
while k < num("dur", 7) * CPS do
	if haciaEl().Magnitude > 4 then
		local q = rumbo:Lerp(haciaEl().Unit, 0.1)
		if q.Magnitude > 0.05 then rumbo = v3(q.X, 0, q.Z).Unit end
	end
	if k % 4 == 0 and vivo(j) then
		turno += 1
		acercate()
		robots[j].cerca = if turno % 60 < 30 then 26 else 15
		if not D.escena and haciaEl().Magnitude < 40 then
			e.energia = 200
			if turno % 2 == 1 then atacar(j, (turno % 6 + 3) / 2, "poder") end
			atacar(j, 1, "poder")
		end
		if turno % 21 == 0 then M.pulsar(j, "Esquivar") end
	end
	amigos()
	if D.escena == "muerte" and k == 6 then
		M.lanzarEn("servidor", function() m.entidad.quitarVida(1e12, e.entidad, familia) end)
		M.camaraDe[j] = nil -- de aquí en adelante manda la escena del juego
	end
	if k >= 0 then M.foto({ nombre = string.format("%04d", k), gui = j, lejos = 300, fijo = "pelea" }) end
	k += 1
	M.avanzar(1 / CPS - 1e-4)
end
fin()
