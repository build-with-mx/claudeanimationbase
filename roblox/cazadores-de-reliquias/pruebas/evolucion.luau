-- Cada reliquia con su tope: los 9 pasos, los dones de cada tipo, subir en la forja, los exclusivos, el botín y la hoja del menú.
M.ponerImagenes(iconos())
M.iniciar(FUENTES)
M.avanzar(1)
local J, Combate = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local Config, Botin = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Botin")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local FINAL = Botin.FINAL
for _, x in Config.Enemigos do x.alerta = 0 end -- que nadie interrumpa
local function servidor(f) M.lanzarEn("servidor", f) end

-- ===== La tabla =====
local mal, formas, cuantas = {}, {}, {}
for _, f in Hab.Orden do
	local fam = Hab.Familias[f]
	if not Botin.Tipos[fam.tope] or fam.forma == "" or formas[fam.forma] then table.insert(mal, f .. " sin tipo o sin nombre propio") end
	formas[fam.forma] = true
	cuantas[fam.tope] = (cuantas[fam.tope] or 0) + 1
	local antes
	for paso = 1, FINAL do
		local s, patron = Botin.de(f, paso), Botin.de("Espada", paso)
		if s.dano ~= patron.dano or s.espera ~= patron.espera or s.venta ~= patron.venta then table.insert(mal, `{f} no vale lo mismo en el paso {paso}`) end
		if antes and (s.dano <= antes.dano or s.espera > antes.espera or s.venta <= antes.venta) then table.insert(mal, `{f} no mejora en el paso {paso}`) end
		if s.gema > fam.tope or s.gema ~= math.min(paso, fam.tope) then table.insert(mal, `{f} pasa de su tope`) end
		local nombre = if paso == FINAL then "Forma final" elseif paso > fam.tope then `{Botin.Rarezas[fam.tope].nombre} +{paso - fam.tope}` else Botin.Rarezas[paso].nombre
		if s.nombre ~= nombre then table.insert(mal, `{f} {paso}: {s.nombre}`) end
		if (s.don ~= nil) ~= (paso >= Botin.DESPIERTA) then table.insert(mal, `{f}: su don en el paso {paso}`) end
		antes = s
	end
	for que, n in Botin.de(f, FINAL).don do
		if math.abs(Botin.de(f, FINAL - 1).don[que] * 2 - n) > 1e-9 then table.insert(mal, `{f}: antes del final su don no es la mitad`) end
	end
	if Botin.titulo(f, FINAL) ~= fam.forma or Botin.titulo(f, FINAL - 1) ~= fam.nombre then table.insert(mal, f .. ": su nombre") end
end
revisar("Todas suben los mismos 9 pasos y en cada uno valen lo mismo; cada quien cambia de color hasta su tope", #mal == 0, table.concat(mal, " · "))
local pocas = cuantas[8] ~= nil and cuantas[8] <= #Hab.Orden / 4
for tope = 4, 8 do pocas = pocas and (cuantas[tope] or 0) >= 2 end
revisar("A Infernal llega cuando mucho una de cada cuatro; los demás tipos terminan distinto", pocas, `{cuantas[8]} de {#Hab.Orden}`)
mal = {}
for id, x in Config.Escondidas do if x.rareza > Hab.Familias[id].tope then table.insert(mal, id) end end
revisar("Las armas escondidas no salen de su tope", #mal == 0, table.concat(mal, " "))
mal = {}
for _, f in Hab.Orden do
	for paso = 1, FINAL do
		if (Botin.don(f, paso) == "") ~= (paso < Botin.DESPIERTA) or (paso > 1 and Botin.ventajas(f, paso) == "") then table.insert(mal, f .. paso) end
	end
	local k, v = Botin.leer(`{f}|{FINAL}`)
	if k ~= f or v ~= FINAL or Botin.leer(f .. "|0") or Botin.leer(f .. "|10") then table.insert(mal, f .. " no se lee") end
end
revisar("El menú tiene qué decir de cada paso, y la clave se lee hasta el 9", #mal == 0, table.concat(mal, " "))

-- ===== La forja =====
local a = M.entrar("Ana") robot(a) M.avanzar(4)
local e = J.estado(a)
local p = e.partida
teletransportar(a, 20, 0) M.avanzar(1.5)
local function sube(f) M.remoto(a, "Evolucionar", f) M.avanzar(0.4) return p.reliquias[f] end
local function ponerNivel(f, n) p.experiencia[f] = Config.expHasta(n) servidor(function() J.publicar(e) end) M.avanzar(0.1) end
local function dame(monedas, esencias) p.monedas, p.esencias = monedas, esencias servidor(function() J.publicar(e) end) M.avanzar(0.1) end
local pide = Config.Reliquia.Evolucion[2]
dame(99999, 999)
ponerNivel("Espada", pide.nivel - 1)
revisar("Sin el nivel no evoluciona", sube("Espada") == 1 and p.monedas == 99999 and p.esencias == 999)
ponerNivel("Espada", pide.nivel)
dame(pide.monedas - 1, 999)
revisar("…ni sin monedas", sube("Espada") == 1 and p.monedas == pide.monedas - 1)
dame(99999, pide.esencias - 1)
revisar("…ni sin esencias", sube("Espada") == 1 and p.esencias == pide.esencias - 1)
dame(pide.monedas, pide.esencias)
teletransportar(a, 0, -200) M.avanzar(1)
revisar("…ni lejos de la forja", sube("Espada") == 1 and p.monedas == pide.monedas)
teletransportar(a, 20, 0) M.avanzar(1)
local nan = 0 / 0
for _, x in { "Hack", "", "Sombra", 5, nan, 1 / 0, true, {}, { "Espada" }, "Espada|2" } do M.remoto(a, "Evolucionar", x) M.avanzar(0.3) end
M.remoto(a, "Evolucionar") M.avanzar(0.3)
revisar("Con pedidos raros no pasa nada", p.reliquias.Espada == 1 and p.reliquias.Sombra == nil and p.monedas == pide.monedas and #M.errores == 0, table.concat(M.errores, " | "))
revisar("Con todo, sube un paso y cobra lo justo", sube("Espada") == 2 and p.monedas == 0 and p.esencias == 0 and atr(a, "Arma") == "Espada|2")
M.avanzar(4)
dame(1e6, 1e4)
ponerNivel("Espada", 50)
local gasto = { 1e6, 1e4 }
local pasos = {}
for _ = 1, 9 do table.insert(pasos, sube("Espada")) M.avanzar(0.6) end
local monedas, esencias = 0, 0
for paso, x in Config.Reliquia.Evolucion do if paso > 2 then monedas += x.monedas esencias += x.esencias end end
revisar("Con nivel 50 llega hasta su forma final y ahí para", table.concat(pasos, " ") == "3 4 5 6 7 8 9 9 9", table.concat(pasos, " "))
revisar("…habiendo pagado el camino y nada más", gasto[1] - p.monedas == monedas and gasto[2] - p.esencias == esencias, `{gasto[1] - p.monedas} monedas y {gasto[2] - p.esencias} esencias`)
M.avanzar(6)
local tool
for _, donde in { a.Backpack, a.Character } do for _, t in donde:GetChildren() do if t.ClassName == "Tool" and t:GetAttribute("Id") == "Espada" then tool = t end end end
revisar("En la barra lleva su nombre nuevo", tool ~= nil and string.find(tool.ToolTip, "Filo del Primer Rey", 1, true) ~= nil and atr(a, "Arma") == "Espada|9", if tool then tool.ToolTip else "sin arma")
-- el aviso, sólo al llegar al nivel que lo permite
local avisos = 0
M.lanzarEn(a, function()
	M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(x)
		if string.find(tostring(x), "ya puede evolucionar", 1, true) then avisos += 1 end
	end)
end)
servidor(function() J.darObjeto(a, "Lanza", 1, "p") end) M.avanzar(0.3)
servidor(function() J.darExpReliquia(a, "Lanza", Config.expHasta(2) + 1) end) M.avanzar(0.3)
local antesDe = avisos
servidor(function() J.darExpReliquia(a, "Lanza", Config.expHasta(3) - Config.expHasta(2)) end) M.avanzar(0.3)
local alLlegar = avisos
servidor(function() J.darExpReliquia(a, "Lanza", Config.expHasta(4) - Config.expHasta(3)) end) M.avanzar(0.3)
revisar("Avisa una vez, al llegar al nivel que lo permite", antesDe == 0 and alLlegar == 1 and avisos == 1, `{antesDe}, {alLlegar}, {avisos}`)

-- ===== Lo que sale en cofres y jefes nunca pasa de su tope =====
mal = {}
local cuenta, dar, deCual = {}, J.darObjeto, ""
J.darObjeto = function(_, f, paso)
	local fam = Hab.Familias[f]
	local propia = Config.Cofres[deCual] and Config.Cofres[deCual].propia -- la que sólo sale en ese cofre
	if (fam.origen and f ~= propia) or paso > fam.tope or paso < 1 then mal[`{f}|{paso}`] = true end
	cuenta[paso] = (cuenta[paso] or 0) + 1
end
local tablas = 0
servidor(function()
	for tabla in Botin.Tablas do
		tablas += 1
		deCual = tabla
		for _ = 1, 1500 do J.sortear(a, tabla, "p", 1.5) end
	end
end)
J.darObjeto = dar
local lista = {}
for k in mal do table.insert(lista, k) end
revisar("Miles de premios: ninguno pasa del tope de su reliquia, y salen de las 8 categorías", #lista == 0 and #cuenta == 8 and tablas >= 3, table.concat(lista, " ") .. ` {tablas} tablas: ` .. table.concat(cuenta, " "))

-- ===== Exclusivos =====
local z = M.entrar("Zoe") robot(z) M.avanzar(4)
teletransportar(z, 20, 0) M.avanzar(1.5)
local ez = J.estado(z)
local pz = ez.partida
servidor(function() ez.pases.Dragon = true J.darObjeto(z, "Martillo", 3, "p") J.ajustarPases(ez) end) M.avanzar(0.3)
revisar("La Katana va en el paso de tu mejor arma ganada jugando", pz.reliquias.Dragon == 3, pz.reliquias.Dragon)
pz.monedas, pz.esencias = 1e6, 1e4
pz.experiencia.Dragon = Config.expHasta(50)
M.remoto(z, "Evolucionar", "Dragon") M.avanzar(0.5)
revisar("…y no se puede empujar por delante de las demás", pz.reliquias.Dragon == 3 and pz.monedas == 1e6)
servidor(function() pz.reliquias.Martillo = FINAL J.ajustarPases(ez) J.publicar(ez) end) M.avanzar(0.3)
revisar("Con un arma en su forma final, la Katana llega a un paso de la suya", pz.reliquias.Dragon == FINAL - 1)
local pideFinal = Botin.siguiente("Dragon", FINAL - 1)
local todo = { monedas = 0, esencias = 0 }
for _, x in Config.Reliquia.Evolucion do todo.monedas += x.monedas todo.esencias += x.esencias end
revisar("Su forma final cuesta lo que todo el camino de las demás", pideFinal ~= nil and pideFinal.monedas == todo.monedas and pideFinal.esencias == todo.esencias and Botin.siguiente("Dragon", 3) == nil, if pideFinal then `{pideFinal.monedas} y {pideFinal.esencias}` else "nada")
M.remoto(z, "Evolucionar", "Dragon") M.avanzar(0.5)
revisar("La paga y es suya", pz.reliquias.Dragon == FINAL and pz.monedas == 1e6 - todo.monedas and pz.esencias == 1e4 - todo.esencias)
servidor(function() ez.pases.Dragon = nil J.ajustarPases(ez) end) M.avanzar(0.3)
local sin = pz.reliquias.Dragon
servidor(function() pz.reliquias.Martillo = 4 ez.pases.Dragon = true J.ajustarPases(ez) end) M.avanzar(0.3)
revisar("Si pierde el pase se guarda, y al volver la conserva", sin == nil and pz.reliquias.Dragon == FINAL, `{sin} → {pz.reliquias.Dragon}`)
M.salir(z) M.avanzar(3)
z = M.entrar("Zoe", z.UserId) robot(z) M.avanzar(4)
revisar("…y sigue ganada al volver a entrar", J.estado(z).partida.finales.Dragon == true)

-- ===== Con el dedo: del menú a la forja, la escena y de regreso =====
M.salir(z)
teletransportar(a, 20, 0) M.avanzar(1)
e.entidad.peleando = -1e9
servidor(function()
	p.reliquias.Lanza = 3
	p.experiencia.Lanza = Config.expHasta(50)
	p.monedas, p.esencias = 1e6, 1e4
	J.publicar(e) J.mandarInventario(e) J.rotular(e, "Lanza")
end)
M.avanzar(0.5)
local gui = a.PlayerGui.Menu
local fallas = {}
local function boton(n) return gui:FindFirstChild(n, true) end
local function toca(...)
	for _, n in { ... } do
		if not M.tocarNombre(a, n) then table.insert(fallas, n) end
		M.avanzar(0.4)
	end
end
local function dice(t)
	for _, x in gui:GetDescendants() do
		if x.ClassName == "TextLabel" and string.find(x.Text, t, 1, true) then return x end
	end
	return nil
end
M.pulsar(a, "Menu") M.avanzar(0.6)
toca("Reliquias", "Seccion_arma", "Tarjeta_Lanza", "Evolucion")
revisar("La gema de la Lanza abre su camino y el botón dice EVOLUCIONAR", dice("EVOLUCIONAR") ~= nil and dice("Categoría: Épico") ~= nil and dice("Colmillo del Gran Cazador") ~= nil, table.concat(fallas, " "))
toca("Principal")
revisar("Al tocarlo sube y el menú se quita para ver la escena", p.reliquias.Lanza == 4 and not gui.Enabled, `{p.reliquias.Lanza} {gui.Enabled}`)
M.avanzar(4)
revisar("…y al terminar regresa a la hoja: a qué evolucionó y lo que ganó", gui.Enabled and dice("¡Evolucionó a Legendario!") ~= nil and dice("Ahora: ") ~= nil, `{gui.Enabled}`)
servidor(function() p.reliquias.Lanza = FINAL - 1 J.publicar(e) J.mandarInventario(e) end) M.avanzar(0.5)
toca("Volver", "Evolucion")
revisar("En el último paso el botón anuncia la forma final", dice("FORMA FINAL") ~= nil and dice("Legendario +4") ~= nil, table.concat(fallas, " "))
toca("Principal")
M.avanzar(3.2)
local alaMitad = gui.Enabled
M.avanzar(2.6)
revisar("Su escena es más larga, y la hoja ya la llama por su nombre", not alaMitad and p.reliquias.Lanza == FINAL and gui.Enabled and dice("¡Colmillo del Gran Cazador!") ~= nil and dice("Completo") == nil and #fallas == 0, table.concat(fallas, " "))
M.pulsar(a, "Menu") M.avanzar(0.5)

fin()
