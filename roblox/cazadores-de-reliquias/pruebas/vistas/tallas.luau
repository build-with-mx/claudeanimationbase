-- El mismo equipo en cuerpos distintos: de bloques, alto, delgado y encorvado (medidos en Roblox). Datos: cuerpos=encorvado,alto jefes=Dragon,Piedra
local function lista(dato, todos)
	return if M.datos[dato] then string.split(M.datos[dato], ",") else todos
end
local CUERPOS = lista("cuerpos", { "clasico", "alto", "delgado", "encorvado" })
for _, c in CUERPOS do M.cuerpo[c] = c end
M.ponerModelos({ Armas = piezasDe("Armas"), Equipo = piezasDe("Equipo") })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local todos = {}
for _, tipo in M.modulo("ReplicatedStorage/Compartido/Config").OrdenJefes do table.insert(todos, (string.gsub(tipo, "Jefe", ""))) end
M.workspace.CurrentCamera.ViewportSize = { X = 300, Y = 420 }
for i, c in CUERPOS do
	local j = M.entrar(c)
	robot(j)
	M.avanzar(3)
	local x = 60 + i * 24
	teletransportar(j, x, 70) mirar(j, v3(x, 3, 200))
	local puestos = J.estado(j).partida.equipo
	for _, corto in lista("jefes", todos) do
		for _, puesto in { "cabeza", "hombros", "espalda" } do
			puestos[puesto .. "|Jefe" .. corto] = true
			M.remoto(j, "Ponerse", puesto, "Jefe" .. corto) M.avanzar(0.25)
		end
		M.avanzar(1.5)
		local p = raiz(j).Position
		for nombre, d in { frente = v3(0.5, 1.3, 5.6), tres = v3(3.8, 1.7, 4.2), lado = v3(5.7, 1.3, 0.3), atras = v3(-2.8, 1.9, -4.9) } do
			M.foto({ nombre = `{corto}-{c}-{nombre}`, de = j, cam = { p.X + d.X, p.Y + d.Y, p.Z + d.Z, p.X, p.Y + 0.35, p.Z } })
		end
	end
	M.salir(j) M.avanzar(0.5)
end
fin()
