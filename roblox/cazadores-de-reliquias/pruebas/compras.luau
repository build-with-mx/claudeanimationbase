-- Lo que se compra y se mejora: el cofre se abre dentro del menú, nada se cobra dos veces ni se cobra por nada, y las probabilidades dicen la verdad.
-- MINUTOS: 4
vestir("CofreComun")
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config, Botin = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Botin")
local a = M.entrar("Ana", 1)
robot(a)
M.avanzar(3)
local ea = J.estado(a)
local p = ea.partida
local gui = a.PlayerGui.Menu
local function publica() M.lanzarEn("servidor", function() J.publicar(ea) J.mandarInventario(ea) end) M.avanzar(0.3) end
local function menu(f) M.lanzarEn(a, function() f(M.modulo("Players/Ana/PlayerScripts/Menu")) end) end
local function dice(t) -- ¿se lee en la pantalla?
	for _, x in a.PlayerGui:GetDescendants() do
		if x.ClassName == "TextLabel" and string.find(x.Text, t, 1, true) then
			local y, ve = x, true
			while y and y ~= a.PlayerGui do
				if y:IsA("ScreenGui") then ve = ve and y.Enabled elseif y:IsA("GuiObject") then ve = ve and y.Visible end
				y = y.Parent
			end
			if ve then return true end
		end
	end
	return false
end
local function escena() return gui:FindFirstChild("Premio", true) end
local function trae(familia, rareza) M.lanzarEn("servidor", function() J.darObjeto(a, familia, rareza, "Cofre comprado") end) end
local COFRE, REINICIAR = Config.Tienda.CofreComun, Config.precioReinicio(5)

-- ===== 1. El cofre =====
p.monedas = 3000 publica()
menu(function(m) m.abrir("Tienda") end) M.avanzar(1)
M.tocarNombre(a, "Comprar_CofreComun") M.avanzar(0.1) M.tocarNombre(a, "Comprar_CofreComun") -- con el dedo nervioso
M.avanzar(0.4)
revisar("El cofre comprado se abre dentro del menú", escena() ~= nil and dice("Toca para abrirlo ya"))
revisar("Con su cofre esculpido", escena() ~= nil and escena():FindFirstChild("Vista", true) ~= nil)
revisar("Dos toques seguidos compran uno", p.monedas < 3000 and p.monedas >= 3000 - COFRE and p.monedas <= 3000 - COFRE + 6000, tostring(p.monedas))
M.avanzar(2)
local nombre = false
for _, r in Botin.Rarezas do nombre = nombre or dice(r.nombre) end
revisar("…y dice qué salió", nombre and gui:FindFirstChild("SeguirPremio", true) ~= nil)
M.tocarNombre(a, "SeguirPremio") M.avanzar(0.4)
revisar("SEGUIR regresa a la tienda", escena() == nil and gui:FindFirstChild("Comprar_CofreComun", true) ~= nil and gui.Raiz.Pagina.Visible)
-- cada caso, y dos juntos: el segundo espera su turno
for f in p.reliquias do if f ~= "Espada" then p.reliquias[f] = nil end end -- el primer cofre dio algo al azar (y si fue un poder, se lo puso)
p.poder, p.reliquias.Fuego = "", 2
publica()
trae("Lanza", 3) trae("Fuego", 4) M.avanzar(0.3)
revisar("Con el dedo se adelanta", M.tocarNombre(a, "AbrirYa") ~= nil)
M.avanzar(0.3)
revisar("Una nueva", dice("Lanza del Cazador") and dice("¡Es nueva!") and dice("Épico"))
M.tocarNombre(a, "SeguirPremio") M.avanzar(2)
revisar("La que ya tenías, mejor", dice("Reliquia de Fuego") and dice("¡La tuya subió!") and dice("Legendario"))
local monedas = p.monedas
M.tocarNombre(a, "SeguirPremio") M.avanzar(0.3)
trae("Fuego", 1) M.avanzar(2)
revisar("La repetida dice cuánto te dio", dice(`Ya la tenías: +{Botin.Rarezas[1].venta} monedas`) and p.monedas == monedas + Botin.Rarezas[1].venta and gui:FindFirstChild("VerPremio", true) == nil)
M.tocarNombre(a, "SeguirPremio") M.avanzar(0.3)
trae("Martillo", 2) M.avanzar(2)
M.tocarNombre(a, "VerPremio") M.avanzar(0.6)
revisar("VERLA abre su ficha", escena() == nil and dice(Config and "Martillo") and gui.Raiz:FindFirstChild("Cabecera") ~= nil)
-- si no se queda a ver, no se pierde: sale la tarjeta de siempre
menu(function(m) m.abrir("Tienda") end) M.avanzar(0.6)
trae("Hielo", 3) M.avanzar(0.3)
menu(function(m) m.cerrar() end) M.avanzar(1.2)
revisar("Si cierra el menú antes, sale la tarjeta de siempre", escena() == nil and dice("Épico") and dice("Hielo"))
M.avanzar(6)
trae("Rayo", 2) M.avanzar(1.2)
revisar("Con el menú cerrado, también", escena() == nil and dice("Raro"))
M.avanzar(6)
menu(function(m) m.abrir("Tienda") end) M.avanzar(0.6)
trae("Runas", 2) M.avanzar(0.2)
M.tocarNombre(a, "Jefes") M.avanzar(0.5)
revisar("Cambiar de pestaña quita el cofre", escena() == nil and gui.Raiz.Pagina.Visible)
trae("Runas", 3) M.avanzar(0.3)
M.pulsar(a, "Menu") M.avanzar(0.3)
revisar("La tecla del menú primero lo abre", escena() ~= nil and gui:FindFirstChild("SeguirPremio", true) ~= nil)
M.pulsar(a, "Menu") M.avanzar(0.3)
revisar("…luego regresa", escena() == nil and gui:FindFirstChild("Raiz") ~= nil)
M.pulsar(a, "Menu") M.avanzar(0.6)
revisar("…y luego cierra, sin dejar nada", gui:FindFirstChild("Raiz") == nil and (gui:GetAttribute("Vivos") or 0) == 0 and (gui:GetAttribute("Copias") or 0) == 0, `{gui:GetAttribute("Vivos")} vivos, {gui:GetAttribute("Copias")} copias`)
M.avanzar(8)

-- ===== 2. Reiniciar los atributos =====
revisar("Reiniciar cuesta más mientras más has crecido, y quien va empezando sí puede", Config.precioReinicio(1) == 100 and Config.precioReinicio(10) == 1000 and Config.precioReinicio(Config.NivelMaximo) == 5000)
p.nivel, p.monedas, p.puntos = 5, 1000, 4 * Config.PuntosPorNivel
for _, n in Config.Atributos do p.atributos[n] = 0 end
publica()
M.remoto(a, "Comprar", "ReiniciarPuntos") M.avanzar(0.3)
revisar("Sin puntos repartidos no cobra", p.monedas == 1000 and p.puntos == 4 * Config.PuntosPorNivel, tostring(p.monedas))
M.remoto(a, "SubirAtributo", Config.Atributos[1]) M.avanzar(0.3)
revisar("(repartió uno)", p.puntos == 4 * Config.PuntosPorNivel - 1)
M.remoto(a, "Comprar", "ReiniciarPuntos") M.avanzar(0.3)
revisar("Con puntos repartidos cobra y los devuelve", p.monedas == 1000 - REINICIAR and p.puntos == 4 * Config.PuntosPorNivel and p.atributos[Config.Atributos[1]] == 0, `{p.monedas}, {p.puntos}`)
p.monedas = REINICIAR - 1
M.remoto(a, "SubirAtributo", Config.Atributos[2]) M.avanzar(0.3)
M.remoto(a, "Comprar", "ReiniciarPuntos") M.avanzar(0.3)
revisar("Si te falta una moneda no se hace", p.monedas == REINICIAR - 1 and p.atributos[Config.Atributos[2]] == 1, `{p.monedas}`)

-- ===== 3. La forja: un segundo toque atrasado no compra el paso que sigue =====
p.monedas, p.esencias, p.reliquias.Espada, p.experiencia.Espada = 1e5, 100, 1, 1e5
p.reworks.Espada = { 0, 0, 0, 0 }
publica()
M.remoto(a, "Evolucionar", "Espada", 1) M.avanzar(0.4) M.remoto(a, "Evolucionar", "Espada", 1) M.avanzar(0.4)
revisar("Evolucionar dos veces desde la misma pantalla sube un paso", p.reliquias.Espada == 2, tostring(p.reliquias.Espada))
M.remoto(a, "Evolucionar", "Espada", 2) M.avanzar(0.4)
revisar("…y viendo el nuevo, el que sigue", p.reliquias.Espada == 3, tostring(p.reliquias.Espada))
M.remoto(a, "Mejorar", "Espada", 1, 0) M.avanzar(0.4) M.remoto(a, "Mejorar", "Espada", 1, 0) M.avanzar(0.4)
revisar("Despertar, igual", p.reworks.Espada[1] == 1, tostring(p.reworks.Espada[1]))
M.remoto(a, "Mejorar", "Espada", 1, 1) M.avanzar(0.4)
revisar("…y el siguiente", p.reworks.Espada[1] == 2, tostring(p.reworks.Espada[1]))
for _, x in { 0 / 0, math.huge, "1", {}, -1, true } do M.remoto(a, "Evolucionar", "Espada", x) M.avanzar(0.3) M.remoto(a, "Mejorar", "Espada", 1, x) M.avanzar(0.3) end
revisar("La basura no compra nada", p.reliquias.Espada == 3 and p.reworks.Espada[1] == 2 and #M.errores == 0)

-- ===== 4. Las probabilidades de Alba =====
local minima = Botin.Rarezas[Config.Escondidas.Alba.rareza].nombre
p.reliquias.Alba = nil publica()
menu(function(m) m.abrir("Jefes", "JefeAlba") end) M.avanzar(0.8)
revisar("La primera vez se dice de qué categoría no baja", dice(`mínimo {minima}`) and dice("Categoría de la reliquia"))
p.reliquias.Alba = 4 publica()
M.avanzar(0.6)
revisar("Cuando ya es tuya, la tabla es una", not dice(`mínimo {minima}`) and dice("Categoría de ella y de la reliquia"))
fin()
