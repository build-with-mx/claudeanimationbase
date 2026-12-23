-- Lo que puede salir mal fuera de nuestras manos: Roblox no crea el personaje o alguien manda una posición imposible.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
M.fallosPersonaje = 2
local a = M.entrar("Ana")
robot(a)
M.avanzar(8)
revisar("Si Roblox no crea el personaje, se insiste hasta lograrlo", vivo(a) and M.fallosPersonaje == 0)
M.fallosPersonaje = 3
hum(a).Health = 0
M.avanzar(20)
revisar("También al reaparecer", vivo(a) and M.fallosPersonaje == 0)
M.fallosPersonaje = 1000
local b = M.entrar("Beto")
M.avanzar(4)
M.salir(b) M.avanzar(6)
local quedan = M.fallosPersonaje
M.avanzar(12)
revisar("Si se va, deja de insistir", quedan < 1000 and M.fallosPersonaje == quedan, 1000 - quedan)
M.fallosPersonaje = 0

-- posición imposible (NaN): en Roblox la manda el aparato del tramposo, porque él mueve su propio cuerpo
local usos = contarUsos()
local e = J.estado(a)
e.entidad.invulnerable = 1e9
teletransportar(a, 0, -100) M.avanzar(2.5)
local buena, energia = raiz(a).CFrame, e.energia
raiz(a).d.p.CFrame = M.CFrame.new(0 / 0, 0 / 0, 0 / 0)
for _ = 1, 4 do
	M.remoto(a, "Usar", "arma", 1, v3(0, 3, -110)) M.remoto(a, "Esquivar") M.remoto(a, "Usar", "arma", 2, v3(0 / 0, 0, 0))
	M.avanzar(0.6)
end
revisar("Con una posición imposible (NaN) no ataca ni rompe nada", usos(a) == 0 and #M.errores == 0 and J.posicion(a) == nil, `{usos(a)} ataques`)
raiz(a).d.p.CFrame = buena
M.avanzar(1)
M.pulsar(a, "Arma1") M.avanzar(0.6)
revisar("Al volver a una normal sigue jugando", usos(a) > 0 and vivo(a))

-- la piedra de regreso y el aviso contra teletransportes no se pelean aunque la conexión vaya lenta
teletransportar(a, -100, 250) M.avanzar(3)
local lejos = raiz(a).CFrame
M.lanzarEn("servidor", function() J.llevar(e, M.CFrame.new(0, 4, 30)) end)
raiz(a).CFrame = lejos -- por un momento siguen llegando posiciones viejas
M.avanzar(1.2)
raiz(a).CFrame = M.CFrame.new(0, 4, 30)
M.avanzar(4)
revisar("Un viaje permitido no se deshace por posiciones atrasadas", plano(raiz(a).Position - v3(0, 0, 30)).Magnitude < 5, raiz(a).Position)
raiz(a).CFrame = M.CFrame.new(-100, 3, 250)
M.avanzar(4)
revisar("Un teletransporte tramposo sí se deshace", plano(raiz(a).Position - v3(0, 0, 30)).Magnitude < 8, raiz(a).Position)
fin()
