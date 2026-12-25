-- Los 56 ataques se dibujan, normales y despertadas (reworks), sin errores y no dejan basura.
M.ponerImagenes(M.EFECTOS or {})
M.iniciar(FUENTES)
M.avanzar(1)
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
teletransportar(j, 0, -130)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local e = J.estado(j)
local usos = contarUsos()
local dibujos = M.workspace.Efectos
local function guardada(x) return x:IsA("BasePart") and x.Position.Y > 3900 end -- estacionada allá arriba para volver a usarse
local function cuantos() -- sin contar cuerpos de enemigos ni piezas guardadas
	local n, guardadas = 0, 0
	for _, x in dibujos:GetChildren() do
		if guardada(x) then guardadas += 1 elseif x.ClassName ~= "Model" then n += 1 end
	end
	return n, guardadas
end
local maximo, sinDibujo, malEquipado = 0, {}, {}
for paso, rareza in { 1, 5, 8 } do -- por rareza y rework (0, I y II), para que las recargas largas ya hayan terminado
	for _, f in Hab.Orden do
		local tipo = Hab.Familias[f].tipo
		darReliquia(j, f, rareza, 30, paso - 1)
		local clave = f .. "|" .. rareza
		if atr(j, if tipo == "arma" then "Arma" else "Poder") ~= clave or atr(j, "Modo") ~= tipo then table.insert(malEquipado, clave) end
		for i = 1, 4 do
			e.energia = 200
			e.partida.atributos.Energia = 50
			e.entidad.invulnerable = 1e9
			M.avanzar(0.3)
			local antes, van, seVio = M.instancias, usos(j), false
			atacar(j, i)
			for _ = 1, 10 do
				M.avanzar(0.25)
				maximo = math.max(maximo, cuantos())
				seVio = seVio or M.dibujos(j) > 0 -- los dibujos grandes se vuelven a usar: no crean piezas
			end
			if not (seVio or M.instancias - antes >= 3) or usos(j) ~= van + 1 then table.insert(sinDibujo, `{clave}/{i}`) end
		end
	end
end
-- cada sonido que se pide por su nombre existe (uno mal escrito no falla: sólo no se oye)
local sonidos, mudos = fuente("StarterPlayer/StarterPlayerScripts/Dibujo") or fuente("StarterPlayer/StarterPlayerScripts/Cliente/Dibujo"), {}
local function revisarSonidos(n)
	for nombre in string.gmatch(n.fuente or "", "sonido%(%s*\"([%w]+)\"") do
		if not string.find(sonidos.fuente, "%f[%w]" .. nombre .. " = { id = ") and not table.find(mudos, nombre) then table.insert(mudos, nombre) end
	end
	for _, h in n.children or {} do revisarSonidos(h) end
end
revisarSonidos(FUENTES)
revisar("Todos los sonidos que se piden existen", #mudos == 0, table.concat(mudos, " "))
revisar("Equipa las 14 reliquias en 3 rarezas", #malEquipado == 0, table.concat(malEquipado, " "))
revisar("Todas las habilidades se usan y se dibujan", #sinDibujo == 0, table.concat(sinDibujo, " "))
teletransportar(j, 0, 20) -- lejos de los espíritus, que siguen disparando
M.avanzar(6)
local queda = ""
for _, x in dibujos:GetChildren() do
	if x.ClassName ~= "Model" and not guardada(x) then queda ..= ` {x.ClassName}/{x.Material.Name}/{x.Transparency}/{x.Size}/hijos {#x:GetChildren()}` end
end
local sueltas, guardadas = cuantos()
revisar("Los efectos se borran solos", sueltas == 0, `{sueltas}{queda}`)
revisar("…y las piezas que se guardan para volver a usarse no se amontonan", guardadas <= 60, `{guardadas}`)
revisar("Piezas de efecto a la vez (una persona)", maximo < 260, maximo)
fin()
