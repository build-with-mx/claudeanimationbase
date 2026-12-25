-- Si algo de un jefe falla (su modelo llega incompleto o su guion tropieza), sigue con su cuerpo de bloques y el juego no se detiene.
local guion = fuente("StarterPlayer/StarterPlayerScripts/Jefes/JefePiedra") or fuente("StarterPlayer/StarterPlayerScripts/Cliente/Jefes/JefePiedra")
local veces = 0
guion.fuente, veces = string.gsub(guion.fuente, "\n(return Guion)", "\nlocal bien, llamadas = Guion.reposo, 0\nGuion.reposo = function(j, C, dt)\n\tllamadas += 1\n\tif llamadas > 150 then error('a propósito') end\n\tbien(j, C, dt)\nend\n%1", 1)
local fichas = fuente("ServerScriptService/Juego/Fichas")
for i = #fichas.children, 1, -1 do if fichas.children[i].name == "JefeGuerra" then table.remove(fichas.children, i) end end
table.insert(fichas.children, { name = "JefeGuerra", className = "ModuleScript", props = {}, children = {},
	fuente = 'local V = Vector3.new\nreturn { alto = 10, piezas = { { n = "A", de = "A", centro = V(0, 5, 0), junta = "A", padre = "", pivote = V(0, 5, 0) }, { n = "B", de = "A", centro = V(0, 8, 0) } } }' })
M.ponerModelos({ JefePiedra = piezasDe("JefePiedra"), JefeGuerra = { "A" } })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
revisar("La falla a propósito quedó puesta", veces == 1)
J.estado(j).entidad.invulnerable = 1e9
local carpeta = M.servicios.ReplicatedStorage:FindFirstChild("Cuerpos")
revisar("Un modelo incompleto no se usa", carpeta:FindFirstChild("JefePiedra") ~= nil and carpeta:FindFirstChild("JefeGuerra") == nil)
teletransportar(j, 306, -230) M.avanzar(1.5)
local general = cuerpoDe(j, "JefeGuerra")
revisar("…y ese jefe sale con su cuerpo de bloques", general ~= nil and #general:GetDescendants() > 5)
teletransportar(j, 0, -526) M.avanzar(11) -- la escena de entrada, y luego su reposo hasta que tropieza
local cuerpo = cuerpoDe(j, "JefePiedra")
revisar("Si su guion tropieza, sigue con cuerpo de bloques", cuerpo ~= nil and cuerpo:FindFirstChild("PalmaD", true) == nil and #cuerpo:GetDescendants() > 5)
local cuantos = 0
for _, a in M.avisos do if string.find(a, "[jefe] JefePiedra", 1, true) then cuantos += 1 end end
revisar("…avisa una sola vez", cuantos == 1, cuantos)
local uno = J.estado(j)
uno.entidad.invulnerable = 0
local cayo = peleaDeJefe("JefePiedra", (function() preparar(j, 12, { "Martillo|3", "Rayo|3" }, 11, 0) return { j } end)(), 200)
revisar("…y se le puede vencer igual", cayo)
M.avisos = {}
fin()
