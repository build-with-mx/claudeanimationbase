-- Las 36 habilidades se dibujan, normales y despertadas (reworks), sin errores y no dejan basura.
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
local function cuantos() -- sin contar cuerpos de enemigos
	local n = 0
	for _, x in dibujos:GetChildren() do if x.ClassName ~= "Model" then n += 1 end end
	return n
end
local maximo, sinDibujo = 0, {}
for paso, rareza in { 1, 5, 8 } do -- por rareza, para que las recargas largas ya hayan terminado
	for _, f in Hab.Orden do
		local clave = f .. "|" .. rareza
		e.partida.mejoras[f], e.partida.reworks[f] = (paso - 1) * 5, paso - 1
		M.lanzarEn("servidor", function() J.darObjeto(j, f, rareza, "prueba") end)
		M.avanzar(0.5)
		M.remoto(j, "Equipar", clave)
		M.avanzar(0.5)
		revisar("Equipa " .. clave, atr(j, if Hab.Familias[f].tipo == "arma" then "Arma" else "Poder") == clave and atr(j, "Modo") == Hab.Familias[f].tipo)
		for i = 1, 4 do
			e.energia = 200
			e.partida.atributos.Energia = 50
			e.entidad.invulnerable = 1e9
			M.avanzar(0.3)
			local antes, van = M.instancias, usos(j)
			M.pulsar(j, (if Hab.Familias[f].tipo == "arma" then "Arma" else "Poder") .. i)
			for _ = 1, 10 do
				M.avanzar(0.25)
				maximo = math.max(maximo, cuantos())
			end
			if M.instancias - antes < 3 or usos(j) ~= van + 1 then table.insert(sinDibujo, clave .. "/" .. i) end
		end
	end
end
revisar("Todas las habilidades se usan y se dibujan", #sinDibujo == 0, table.concat(sinDibujo, " "))
teletransportar(j, 0, 20) -- lejos de los espíritus, que siguen disparando
M.avanzar(6)
local queda = ""
for _, x in dibujos:GetChildren() do
	if x.ClassName ~= "Model" then queda ..= ` {x.ClassName}/{x.Material.Name}/{x.Transparency}/{x.Size}/hijos {#x:GetChildren()}` end
end
revisar("Los efectos se borran solos", cuantos() == 0, `{cuantos()}{queda}`)
revisar("Piezas de efecto a la vez (una persona)", maximo < 260, maximo)
fin()
