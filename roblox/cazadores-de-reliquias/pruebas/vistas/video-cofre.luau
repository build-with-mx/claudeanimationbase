-- MINUTOS: 9
-- Una toma de video: el cazador llega a un cofre, se abre y sale su reliquia (ver video/LEEME.md).
-- datos: caso=infernal1:Fuego:8 (cofre:familia:categoría) · donde=x,z y cam=t:x,y,z>x,y,z:campo|… (en el sistema del cofre: su frente es −z)
--   de=0 a=2.4 cps=30 · ropa=JefeAlba
local D = M.datos
local function num(k, x) return tonumber(D[k]) or x end
vestir("JefeAlba")
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta = 0 end
M.workspace.CurrentCamera.ViewportSize = { X = num("ancho", 540), Y = num("alto", 960) }
local j = M.entrar("Ana", 71)
robot(j)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
preparar(j, 30, { "Espada|3" }, 20, 0)
e.partida.mision = mision("fin")
M.disfraza(j, D.ropa or "JefeAlba")
local id, familia, rareza = table.unpack(string.split(D.caso or "infernal1:Fuego:8", ":"))
local c
for _, x in M.workspace.Mapa:GetChildren() do
	if x:GetAttribute("CofreId") == id then c = x end
end
-- el cofre da lo que pide la toma
local dar = J.darObjeto
J.sortear = function(p, _, origen) return dar(p, familia, tonumber(rareza), origen) end
if id == "elegido" then J.darObjeto = function(p, _, _, origen) return dar(p, familia, tonumber(rareza), origen) end end
e.partida.reliquias[familia] = if familia == "Espada" then 1 else nil
local suelo = c.CFrame * M.CFrame.new(0, -c.Size.Y / 2, 0)
local camara, reloj = M.camino(D.cam or "0:1.5,3.4,-19>0,7.5,0:64"), 0
M.camaraDe[j] = function()
	local o, q = camara(reloj)
	return M.CFrame.lookAt(suelo * o, suelo * q)
end
local function va(x, z)
	local p = (c.CFrame * M.CFrame.new(x, 0, z)).Position
	teletransportar(j, p.X, p.Z)
	mirar(j, c.Position)
end
va(-3.4, -13)
M.avanzar(3)
M.grabando = true
M.avanzar(0.3)
local d = string.split(D.donde or "-3.4,-5.2", ",")
va(tonumber(d[1]), tonumber(d[2]))
M.avanzar(3, function()
	local v = j:GetAttribute("Cofre_" .. id)
	return v ~= nil and (v == 1 or v > M.HORA0 + M.tiempo())
end)
local de = num("de", 0)
M.avanzar(de)
M.filma(j, de, num("a", 2.4), num("cps", 30), function(t)
	reloj = t
	local o, q, campo = camara(t)
	return suelo * o, suelo * q, campo
end)
fin()
