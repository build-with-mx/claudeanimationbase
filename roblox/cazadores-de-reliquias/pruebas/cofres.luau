-- Cofres con modelo propio: se usa cuando llega (aunque sea tarde), abre su tapa, esconde el tesoro, se apaga vacío y se vuelve a llenar.
-- Los que no tienen modelo siguen con el de bloques.
local fichas = fuente("ServerScriptService/Juego/Fichas")
for i = #fichas.children, 1, -1 do if string.find(fichas.children[i].name, "^Cofre") then table.remove(fichas.children, i) end end
table.insert(fichas.children, { name = "CofreComun", className = "ModuleScript", props = {}, children = {}, fuente = [[
local V, C = Vector3.new, Color3.fromHex
return { alto = 4.5, piezas = {
	{ n = "Caja", de = "Caja", centro = V(0, 1.5, 0), junta = "Caja", padre = "", pivote = V(0, 0, 0) },
	{ n = "Caja_luz0", de = "Caja", centro = V(0, 1.5, -2), luz = C("#FFCC33") },
	{ n = "Tapa", de = "Tapa", centro = V(0, 3.75, 0), junta = "Tapa", padre = "Caja", pivote = V(0, 3, 2) },
	{ n = "Tesoro", de = "Tesoro", centro = V(0, 2.5, 0), junta = "Tesoro", padre = "Caja", pivote = V(0, 1, 0) },
	{ n = "Joya", de = "Joya", centro = V(0, 6, 0), junta = "Joya", padre = "Caja", pivote = V(0, 6, 0) },
} }]] })
M.ponerModelos({ CofreComun = { "Caja", "Caja_luz0", "Tapa", "Tesoro", "Joya" } })
M.tardaCuerpos = 6
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
M.modulo("ReplicatedStorage/Compartido/Config").Cofres.Comun.espera = 20 -- de verdad tarda mucho más: aquí sólo importa que se vuelva a llenar
local j = M.entrar("Ana")
robot(j)
M.avanzar(2)
J.estado(j).entidad.invulnerable = 1e9
local function cofre(id) for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("CofreId") == id then return x end end end
local function dibujo(c)
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetChildren() do
				if x.Name == "CofreDibujado" and (x:FindFirstChildWhichIsA("BasePart").Position - c.Position).Magnitude < 9 then return x end
			end
		end
	end
end
local function acercar(c)
	local p = (c.CFrame * M.CFrame.new(0, 0, -14)).Position
	teletransportar(j, p.X, p.Z) M.avanzar(0.8)
end
local c = cofre("comun1")
acercar(c)
local antes = dibujo(c)
revisar("Mientras no llega su modelo, sale el de bloques", antes ~= nil and antes:FindFirstChild("Tapa") == nil and #antes:GetChildren() > 20, antes and #antes:GetChildren())
M.avanzar(12)
local m = dibujo(c)
revisar("Al llegar, lo sustituye y no quedan dos", m ~= nil and m ~= antes and m:FindFirstChild("Tapa") ~= nil and antes.Parent == nil)
local pie = c.CFrame * M.CFrame.new(0, -c.Size.Y / 2, 0)
local function donde(pieza) return pie:PointToObjectSpace(m:FindFirstChild(pieza).Position) end
local t0 = donde("Tapa")
revisar("Cerrado: cada pieza en su lugar, con luz y sin tesoro a la vista", (donde("Caja") - v3(0, 1.5, 0)).Magnitude < 0.01 and (t0 - v3(0, 3.75, 0)).Magnitude < 0.01 and m:FindFirstChild("Tesoro") == nil and m:FindFirstChild("Caja_luz0").Material == M.Enum.Material.Neon, t0)
local j1 = donde("Joya") M.avanzar(0.7)
revisar("Su adorno flota", (donde("Joya") - j1).Magnitude > 0.005 and (donde("Joya") - v3(0, 6, 0)).Magnitude < 0.4, (donde("Joya") - j1).Magnitude)
local monedas = J.estado(j).partida.monedas
abrirCofre(j, "comun1") M.avanzar(0.6)
local t1 = donde("Tapa")
revisar("Al abrirlo salta la tapa hacia atrás y se ve el tesoro", J.estado(j).partida.monedas > monedas and t1.Y > 4 and t1.Z > 2 and m:FindFirstChild("Tesoro") ~= nil, t1)
M.avanzar(1.5)
revisar("…luego queda vacío, abierto y apagado", m:FindFirstChild("Tesoro") == nil and donde("Tapa").Z > 2 and m:FindFirstChild("Caja_luz0").Material ~= M.Enum.Material.Neon)
acercar(c)
M.avanzar(21)
acercar(c) M.avanzar(1)
revisar("Cuando le toca otra vez, se cierra y se enciende", (donde("Tapa") - v3(0, 3.75, 0)).Magnitude < 0.02 and m:FindFirstChild("Caja_luz0").Material == M.Enum.Material.Neon)
local r = cofre("raro1")
acercar(r)
local otro = dibujo(r)
revisar("El que no tiene modelo sigue con el de bloques", otro ~= nil and otro:FindFirstChild("Tapa") == nil and #otro:GetChildren() > 20)
fin()
