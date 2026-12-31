-- Ayudas para las pruebas: robots que caminan y pelean con los mismos botones que una persona.
M.letra = tonumber(M.datos.letra) or 0 -- cuánto agrandó las letras el jugador en los ajustes de Roblox
local v3 = M.v3
local function revisar(nombre, ok, detalle)
	print((if ok then "ok     " else "FALLA  ") .. nombre .. (if detalle ~= nil then "  →  " .. tostring(detalle) else ""))
end
local faltaIdioma = nil -- con `--dato idioma=en` o `idioma=pt` (ver más abajo, después de `fuente`)
local function fin()
	if faltaIdioma then faltaIdioma() end
	for _, e in M.errores do
		print("FALLA  error al ejecutar: " .. e)
	end
	for i, a in M.avisos do
		if i <= 5 then print("aviso  " .. a) end
	end
	print(string.format("LISTO  %.0f s simulados, peor cuadro %.1f ms (%s)", M.tiempo(), M.peorPaso * 1000, M.peorDonde or ""))
end
local robots = {}
local rayos = {}
local function raiz(j)
	local c = j.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function hum(j)
	local c = j.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function vivo(j)
	local h = hum(j)
	return h ~= nil and h.Health > 0
end
local function plano(v) return v3(v.X, 0, v.Z) end
local function pared(pos, dir, d)
	return M.workspace:Raycast(pos + v3(0, -0.5, 0), dir * d, { FilterDescendantsInstances = { M.workspace.Mapa } }) ~= nil
end
-- Aprieta el botón de saltar como lo hacen los controles de Roblox (`Jump` prendido mientras está oprimido). Desde el piso sube y
-- cae con la gravedad; en el aire, lo que pase depende del juego.
local GRAVEDAD, AIRE, FIRME = 196.2, M.Enum.Material.Air, M.Enum.Material.Plastic
-- Qué tan alto está el terreno ahí (las lomas de la selva).
local relieve = nil
local function tierra(x, z)
	relieve = relieve or M.modulo("ReplicatedStorage/Compartido/Relieve")
	return relieve.piso(x, z)
end
local function saltar(j)
	local h, rz, r = hum(j), raiz(j), robots[j]
	h.Jump, r.boton = true, 3
	if h.FloorMaterial ~= AIRE then
		h.FloorMaterial, r.vuela = AIRE, true
		rz.AssemblyLinearVelocity = v3(0, math.sqrt(2 * GRAVEDAD * h.JumpHeight), 0)
	end
end
local function volar(r, rz, h, dt)
	if r.boton then
		r.boton -= 1
		if r.boton == 0 then h.Jump, r.boton = false, nil end
	end
	if not r.vuela then return end
	local imp, v = rz:FindFirstChild("Impulso"), rz.AssemblyLinearVelocity
	local sube = if imp then imp.VectorVelocity.Y else v.Y - GRAVEDAD * dt
	rz.AssemblyLinearVelocity = v3(v.X, sube, v.Z)
	local y = rz.Position.Y + sube * dt
	local piso = M.workspace:Raycast(rz.Position + v3(0, 1, 0), v3(0, -300, 0), { FilterDescendantsInstances = { M.workspace.Mapa } })
	local pies = math.max(if piso then piso.Position.Y else 0, tierra(rz.Position.X, rz.Position.Z)) + h.HipHeight + rz.Size.Y / 2
	if sube < 0 and y <= pies then
		y, r.vuela, h.FloorMaterial = pies, nil, FIRME
		rz.AssemblyLinearVelocity = v3()
	end
	rz.CFrame = rz.CFrame + v3(0, y - rz.Position.Y, 0)
end
-- Mueve a cada robot hacia su destino a la velocidad de su personaje, sin atravesar paredes.
table.insert(M.fisica, function(dt)
	for j, r in robots do
		local rz, h = raiz(j), hum(j)
		if rz and h and h.Health > 0 and rz.Position.X == rz.Position.X then
			local antes = rz.Position
			local suelo = tierra(antes.X, antes.Z)
			local enPie = not r.vuela and math.abs(antes.Y - 3 - suelo) < 0.4 -- parado en el terreno (y no en un muro, donde lo puso una prueba)
			volar(r, rz, h, dt)
			local imp = rz:FindFirstChild("Impulso")
			if imp then
				local v = plano(imp.VectorVelocity)
				if v.Magnitude > 0.1 and not pared(rz.Position, v.Unit, v.Magnitude * dt + 1.5) then
					rz.CFrame = rz.CFrame + v * dt
				end
			end
			h.MoveDirection = v3()
			local fija = M.ajustesDe(j).RotationType == M.Enum.RotationType.CameraRelative -- mirada fija: el cuerpo ve hacia donde ve la cámara
			if fija then
				local vista = plano(j.d.camara.CFrame.LookVector)
				rz.CFrame = M.CFrame.lookAt(rz.Position, rz.Position + vista)
			end
			if r.destino then
				local hacia = plano(r.destino - rz.Position)
				if hacia.Magnitude > (r.cerca or 3) and h.WalkSpeed > 0 then
					r.lado = r.lado or 1
					for _, g in { 0, 40, -40, 80, -80, 120, -120 } do
						local d = M.CFrame.Angles(0, math.rad(g * r.lado), 0):VectorToWorldSpace(hacia.Unit)
						if not pared(rz.Position, d, 3.5) then
							h.MoveDirection = d
							local sigue = rz.Position + d * h.WalkSpeed * dt
							rz.CFrame = M.CFrame.lookAt(sigue, sigue + (if fija then rz.CFrame.LookVector else d))
							break
						end
					end
				end
			end
			local sube = if enPie and not r.vuela then tierra(rz.Position.X, rz.Position.Z) - suelo else 0
			if sube ~= 0 then rz.CFrame = rz.CFrame + v3(0, sube, 0) end -- los escalones de la selva se suben caminando
			local v = plano(rz.Position - antes) / dt -- la velocidad que lleva: con ella se inclina el cuerpo y vuela la capa
			rz.AssemblyLinearVelocity = v3(v.X, rz.AssemblyLinearVelocity.Y, v.Z)
		end
	end
end)
local function robot(j) robots[j] = {} return robots[j] end
-- La prueba mueve a la gente a propósito: se avisa a la protección contra teletransportes.
local function teletransportar(j, x, z, aEscondidas)
	raiz(j).CFrame = M.CFrame.new(x, 3 + tierra(x, z), z)
	local e = M.modulo("ServerScriptService/Juego/Jugadores").estado(j)
	e.ultimaPos = nil
	if not aEscondidas then -- como si lo llevara el juego: así también sale de una arena cerrada, y no se toma por un salto con trampa
		e.viajes += 1
		if e.huellas then table.clear(e.huellas) end
	end
end
-- Abre la entrada de un jefe, como si su pelea hubiera terminado (si queda alguien adentro, al rato se vuelve a cerrar).
local function abrirCortina(tipo)
	M.modulo("ServerScriptService/Juego/Cortinas").abrir(tipo)
	local g = M.workspace.Enemigos:FindFirstChild(tipo)
	if g then g:SetAttribute("Cortina", nil) end
end
local function mirar(j, p)
	local r = raiz(j)
	r.CFrame = M.CFrame.lookAt(r.Position, v3(p.X, r.Position.Y, p.Z))
end
local function atr(j, n) return j:GetAttribute(n) end
-- Un archivo del juego dentro de FUENTES, por su camino. Para cambiarlo antes de M.iniciar (una versión con falla a propósito).
local function fuente(camino)
	local n = FUENTES
	for _, parte in string.split(camino, "/") do
		local sigue = nil
		for _, h in n.children do if h.name == parte then sigue = h end end
		if not sigue then return nil end
		n = sigue
	end
	return n
end
-- Con `--dato idioma=en` todos juegan en inglés (con `pt`, en portugués). Al terminar se revisa cada texto que se pintó: si trae una palabra que no
-- está en las parejas de ese idioma (ni es el nombre de alguien), es que se quedó en español.
local PAREJAS = { en = { "Ingles", "inglés" }, pt = { "Portugues", "portugués" } }
if PAREJAS[M.datos.idioma] then
	local modulo, comoSeDice = PAREJAS[M.datos.idioma][1], PAREJAS[M.datos.idioma][2]
	M.textos = setmetatable({}, { __newindex = function(t, k, v) -- quien escoge otro en Ajustes ya no lo ve en éste: ése no cuenta
		local j = M.lado()
		local escogio = if type(j) == "table" then j:GetAttribute("AjusteIdioma") or "" else ""
		if escogio == "" or escogio == M.datos.idioma then rawset(t, k, v) end
	end })
	local sabe = {}
	local LISAS = { ["Á"] = "A", ["É"] = "E", ["Í"] = "I", ["Ó"] = "O", ["Ú"] = "U", ["Ã"] = "A", ["Õ"] = "O", ["Â"] = "A", ["Ê"] = "E", ["Ô"] = "O", ["À"] = "A" }
	for alta, lisa in table.clone(LISAS) do LISAS[string.char(195, string.byte(alta, 2) + 32)] = string.lower(lisa) end
	local function palabras(t, f)
		t = string.gsub(string.lower(t), "[\194\196-\244][\128-\191]+", " ") -- fuera guiones, comillas y emojis
		for x in string.gmatch(t, "[%a\195\128-\191]+") do if #x > 1 then f(x) end end
	end
	local portada = fuente("ReplicatedFirst/Lengua").fuente
	portada = string.sub(portada, (string.find(portada, `Lengua.Portada.{M.datos.idioma} = `, 1, true)) :: number)
	for _, de in { fuente("StarterPlayer/StarterPlayerScripts/" .. modulo).fuente, string.sub(portada, 1, (string.find(portada, "\n}", 1, true))) } do
		for en in string.gmatch(de, '%] = "([^\n]*)",\n') do
			palabras(string.gsub(en, "\\n", " "), function(x)
				sabe[x] = true
				sabe[(string.gsub(x, "\195[\128-\191]", LISAS))] = true -- los títulos se escriben sin acento (la tilde se pinta aparte: Kit.titulo)
			end)
		end
	end
	local igual = { CAZADORES = true, DE = true, RELIQUIAS = true, ["Español"] = true, English = true, ["Português"] = true } -- el título del juego y los botones de cada idioma
	local entrar = M.entrar
	M.entrar = function(nombre, ...)
		palabras(nombre, function(x) sabe[x] = true end)
		return entrar(nombre, ...)
	end
	faltaIdioma = function()
		local lista = {}
		for t, donde in M.textos do
			local rara = nil
			if not igual[t] then palabras(t, function(x) rara = rara or (not sabe[x] and not string.find(x, "^[ivx]+$") and x) or nil end) end -- («III»)
			if rara then table.insert(lista, (string.gsub(`{t}  ({donde}: «{rara}»)`, "\n", "\\n"))) end
		end
		table.sort(lista)
		if M.conFotos then print(`en {comoSeDice}, faltan`, #lista) else revisar("Todo lo que salió en pantalla está en " .. comoSeDice, #lista == 0, #lista) end
		for _, x in lista do print(`  sin {comoSeDice}: {x}`) end
	end
end
-- Las piezas de un modelo propio, según su armado (src/server/Fichas).
local function piezasDe(tipo)
	local lista = {}
	for n in string.gmatch(fuente("ServerScriptService/Juego/Fichas/" .. tipo).fuente, '{ n = "([%w_]+)"') do table.insert(lista, n) end
	return lista
end
-- Su cuerpo tal como lo tiene dibujado la pantalla de `j`.
local function cuerpoDe(j, tipo)
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			local m = f:FindFirstChild("Cuerpo" .. tipo)
			if m then return m end
		end
	end
	return nil
end
-- Aprieta el golpe básico (1) o una de las habilidades (2 a 4) de lo que lleve en la mano. Con `tipo` ("arma" o "poder") lo saca antes.
local function atacar(j, i, tipo)
	if tipo then
		local familia = string.match(atr(j, if tipo == "arma" then "Arma" else "Poder"), "^%a+")
		for _, t in M.barra(j) do
			if t:GetAttribute("Id") == familia and t.Parent ~= j.Character then
				M.lanzarEn("servidor", function() hum(j):EquipTool(t) end)
			end
		end
	end
	return M.pulsar(j, if i == 1 then "Basico" else "Ataque" .. i)
end
local function enemigoCerca(pos, filtro)
	local mejor, d = nil, 1e9
	for _, e in M.workspace.Enemigos:GetChildren() do
		local x = plano(e.Position - pos).Magnitude
		if x < d and (not filtro or filtro(e)) then mejor, d = e, x end
	end
	return mejor, d
end
-- Los cofres se abren con llegar: pone a la persona pegada al frente, y ella espera ahí un momento.
local function abrirCofre(j, id)
	for _, c in M.workspace.Mapa:GetChildren() do
		if c:GetAttribute("CofreId") == id then
			local p = (c.CFrame * M.CFrame.new(0, 0, -4.6)).Position
			raiz(j).CFrame = M.CFrame.lookAt(v3(p.X, c.Position.Y + 1.2, p.Z), v3(c.Position.X, c.Position.Y + 1.2, c.Position.Z))
			M.modulo("ServerScriptService/Juego/Jugadores").estado(j).ultimaPos = raiz(j).Position
			M.avanzar(0.3)
			return c
		end
	end
end
-- Cuenta las habilidades que el servidor de verdad ejecuta, por persona.
local function contarUsos()
	local C = M.modulo("ServerScriptService/Juego/Combate")
	local original, usos = C.ejecutar, {}
	C.ejecutar = function(ent, familia, indice, ...)
		if ent.jugador then
			usos[ent.jugador] = (usos[ent.jugador] or 0) + 1
			usos.ultima = familia .. indice
		end
		return original(ent, familia, indice, ...)
	end
	return function(j) return usos[j] or 0, usos.ultima end
end
-- Robots con nivel y reliquias dados pelean contra un jefe hasta vencerlo. Devuelve segundos y muertes.
local function peleaDeJefe(tipo, equipo, limite)
	local Config = M.modulo("ReplicatedStorage/Compartido/Config")
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	local zona = Config.Enemigos[tipo].jefe.zona
	local cx, cz = (zona.x0 + zona.x1) / 2, (zona.z0 + zona.z1) / 2
	local function jefe() return M.workspace.Enemigos:FindFirstChild(tipo) end
	for i, j in equipo do teletransportar(j, cx + i * 8 - 8, cz + 25) end
	M.avanzar(1.5)
	local inicio, muertes, turno, antes = M.tiempo(), 0, 0, {}
	while jefe() and M.tiempo() - inicio < limite and #M.errores == 0 do
		for i, j in equipo do
			local b = jefe()
			if b and vivo(j) then
				antes[j] = true
				if not Config.dentro(zona, raiz(j).Position) then teletransportar(j, cx + i * 8 - 8, cz + 25) end
				local pos = raiz(j).Position
				local d = plano(b.Position - pos).Magnitude
				local lejos = if turno % 60 < 30 then 26 else 12
				robots[j].destino, robots[j].cerca = b.Position, lejos
				turno += 1
				if d < 34 then
					mirar(j, b.Position)
					local tipo = if d < 18 and atr(j, "Arma") ~= "" then "arma" else "poder" -- de cerca con el arma, de lejos con el poder
					local k = turno % 6
					if k % 2 == 1 then atacar(j, (k + 3) / 2, tipo) end
					atacar(j, 1, tipo)
				end
				if hum(j).Health < hum(j).MaxHealth * 0.4 and (J.estado(j).partida.consumibles.PocionVida or 0) > 0 and turno % 5 == 0 then
					M.tocarBarra(j, "Poción de vida")
					M.avanzar(0.07)
					M.usarHerramienta(j)
				end
				if turno % 13 == 0 then
					local lado = (b.Position - pos):Cross(v3(0, 1, 0)) -- justo debajo del jefe no hay hacia dónde
					hum(j).MoveDirection = if lado.Magnitude > 0.1 then lado.Unit else v3(1, 0, 0)
					M.pulsar(j, "Esquivar")
				end
			elseif antes[j] then
				antes[j] = false
				muertes += 1
			end
		end
		M.avanzar(0.12)
	end
	return jefe() == nil, math.floor(M.tiempo() - inicio), muertes
end
-- Une un poder sin pasar por el altar (para preparar pruebas).
local function ponerPoder(j, familia)
	local J, Mo = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Mochila")
	local e = J.estado(j)
	M.lanzarEn("servidor", function()
		if e.partida.poder ~= "" and e.partida.poder ~= familia then Mo.poner(j, e.partida.poder, 0) end
		e.partida.poder = familia
		J.rotular(e, familia)
		J.publicar(e)
	end)
end
-- Da una reliquia con su nivel, sus 4 ataques abiertos y rework (el mismo en los 4) y la pone en uso.
local function darReliquia(j, familia, rareza, nivel, rework)
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	local Config, Hab = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
	local e = J.estado(j)
	local p, w = e.partida, rework or 0
	p.experiencia[familia], p.abiertos[familia] = Config.expHasta(nivel or 30), 4
	p.reworks[familia] = { w, w, w, w }
	if Config.Pases[familia] then e.pases[familia], p.finales[familia] = true, if rareza == 9 then true else nil end
	M.lanzarEn("servidor", function()
		J.darObjeto(j, familia, rareza, "prueba")
		p.reliquias[familia] = rareza -- los exclusivos copian la rareza de los demás: aquí se fuerza
		J.rotular(e, familia)
		J.publicar(e)
	end)
	M.avanzar(0.4)
	if Hab.Familias[familia].tipo == "poder" then ponerPoder(j, familia) end
	e.entidad.peleando = -1e9 -- preparar la prueba no es pelear: si no, el juego no deja cambiar de arma
	M.remoto(j, "Equipar", familia)
	M.avanzar(0.4)
	if e.partida[Hab.Familias[familia].tipo] ~= familia then error("El robot no pudo equipar " .. familia) end
end
-- Prepara un robot: nivel (con sus puntos repartidos) y reliquias "Familia|rareza" en cierto nivel y rework.
-- Sólo tiene abiertos y despiertos los ataques que ese nivel permite a esa rareza, como una persona.
local function preparar(j, nivel, reliquias, nivelRel, rework)
	local J, Config = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Config")
	local e = J.estado(j)
	e.partida.nivel, e.partida.puntos = nivel, (nivel - 1) * 3
	local i = 0
	while e.partida.puntos > 0 and i < 400 do
		i += 1
		M.remoto(j, "SubirAtributo", ({ "Vida", "Arma", "Poder", "Velocidad", "Energia", "Vida", "Poder" })[i % 7 + 1])
		M.avanzar(0.07)
	end
	for _, x in reliquias do
		local f, r = string.match(x, "(%a+)|(%d)")
		r = tonumber(r)
		darReliquia(j, f, r, nivelRel, 0)
		e.partida.abiertos[f] = Config.ataquesAbiertos(r, nivelRel)
		for a = 1, 4 do
			local w = rework
			while w > 0 and nivelRel < Config.nivelQuePide(r, a, w) do w -= 1 end
			e.partida.reworks[f][a] = w
		end
	end
	M.lanzarEn("servidor", function() J.publicar(e) end)
	M.lanzarEn("servidor", function() J.darConsumible(j, "PocionVida", 5) end)
	return e
end
-- Número de una misión por su nombre.
-- Cambia números de Config para medirlos antes de escribirlos: --dato config=Jefe.Ritmo.Calma:1.1+Enemigos.JefePiedra.vida:1900
function M.ajustar()
	local Config = M.modulo("ReplicatedStorage/Compartido/Config")
	for donde, n in string.gmatch(M.datos.config or "", "([%w%.]+):([%d%.]+)") do
		local t, partes = Config, string.split(donde, ".")
		for i = 1, #partes - 1 do t = t[partes[i]] end
		assert(type(t[partes[#partes]]) == "number", donde)
		t[partes[#partes]] = tonumber(n)
	end
end
-- Para mirar los ataques de un jefe uno por uno. `sinAcoso`: no le revienta nada a quien está parado lejos esperando su turno. `sinPrisa`: además
-- va al paso con que está escrito su guion (que el paso y el acoso de verdad funcionen lo cuida `medida`).
function M.sinAcoso()
	for _, info in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do
		if info.jefe then info.jefe.acosa = nil end
	end
end
function M.sinPrisa()
	M.sinAcoso()
	local apura = M.modulo("ReplicatedStorage/Compartido/Config").Jefe.Apura
	apura.Calma, apura.Furia = 1, 1
	for _, info in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do
		if info.jefe then info.jefe.ritmo = { Calma = 1, Furia = 1 } end
	end
end
local function mision(id)
	for i, m in M.modulo("ReplicatedStorage/Compartido/Config").Misiones do if m.id == id then return i end end
	error("No existe la misión " .. id)
end
-- ¿Está platicando en el cuadro grande (con el viejo cazador o la Herrera)?
local function charla(j)
	local g = j.PlayerGui:FindFirstChild("Charla")
	return g ~= nil and g.Enabled
end
-- Lee todo lo que le dicen y aprieta el botón principal de cada página, como quien juega. Devuelve las páginas que leyó; con `hasta`, se
-- detiene en la que tiene ese botón.
local function platicar(j, hasta)
	local leyo = {}
	for _ = 1, 60 do
		if not charla(j) then break end
		local g = j.PlayerGui.Charla
		local l, b = g:FindFirstChild("Dice", true), nil
		for _, n in { "Recibir", "Voy", "Forjar" } do b = b or g:FindFirstChild(n, true) end
		if l and l.Text ~= "" and leyo[#leyo] ~= l.Text then table.insert(leyo, l.Text) end
		if b and b.Name == hasta then break end
		M.tocarNombre(j, if b then b.Name else "Seguir")
		M.avanzar(0.25)
	end
	return leyo
end
-- Va con el viejo cazador, platica y vuelve a lo suyo.
local function conElCazador(j, hasta)
	teletransportar(j, -7.5, 29) M.avanzar(0.6)
	if not charla(j) then
		for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("Vecino") == "Cazador" then M.letrero(j, x) end end
		M.avanzar(0.3)
	end
	return platicar(j, hasta)
end
-- ¿Ya hizo lo que pide esa misión? (la cobró, o le falta ir con el viejo cazador por su premio)
local function cumplio(j, id)
	local p = M.modulo("ServerScriptService/Juego/Jugadores").estado(j).partida
	return p.mision > mision(id) or (p.mision == mision(id) and atr(j, "MisionLista") == true)
end
-- Lo que cada cliente tiene dibujado ahora mismo (sin cuerpos de enemigos, ni las armas clavadas en su piedra, ni el rastro del piso que lleva
-- a la misión).
local function dibujado(j)
	local lista = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetChildren() do
				local guardada = x:IsA("BasePart") and x.Position.Y > 3000 -- los cubos y placas que se reutilizan esperan allá arriba
				if x.ClassName ~= "Model" and x.Name ~= "Rastro" and not guardada and not x:FindFirstChildOfClass("Model") then table.insert(lista, x) end
			end
		end
	end
	return lista
end
local function iconos() -- la lámina y el dibujo suelto de cada arma y poder (los de la barra)
	local r = { "Iconos" }
	for _, n in { "Espada", "Lanza", "Martillo", "Dagas", "Cadenas", "Punos", "Tridente", "Alba", "Arco", "Guadana", "Dragon", "Fuego", "Hielo", "Marea", "Jungla", "Rayo", "Runas", "Maldicion", "Sombra", "Tiempo", "Cosmos",
		"PocionVida", "PocionEnergia", "PiedraRegreso", "Amuleto" } do table.insert(r, "Icono_" .. n) end
	return r
end
-- Todo lo esculpido y lo pintado, como lo ve el jugador cuando ya cargó (con `CHICOS`, también los diez enemigos chicos).
local CHICOS = { "Saqueador", "Centinela", "Espiritu", "Momia", "Chacal", "Esqueleto", "Brujo", "LoboCristal", "Escarchado", "Alfa" }
local function vestir(...)
	local kits, imagenes = {}, { "Llama", "LlamaTinte", "Humo", "Chispa", "Luciernaga", "Sol", "Luna", "Eclipse", "Olas", "Caida", "Burbuja" }
	for _, t in { "Plantas", "Selva", "Aldea", "Herrera", "Mercader", "Guardiana", "Maestra", "Cartografo", "Hortelana", "Abuelo", "Cazador", "Hitos", "Rio", "Roja", "Gigantes", "Tumba", "Fortaleza", "Suelos", "Templo", "Alborada", "Riscos", "Ruinas", "Campamento", "Fundicion", "Nido", "Abismo", "Cima", "Atrio", "Puertas", "Glaciar", "Nieve", "Armas", "Armas2", "Armas3", "Armas4", "Armas5", "Armas6", "ManosColoso", "Gruta", "Equipo", "Hielo", "Golpe", "Escombros",
		"PoderAlas", "PoderCadenas", "PoderColoso", "PoderCosmos", "PoderDagas", "PoderDivino", "PoderDragon", "PoderFaraon", "PoderFenix", "PoderFuego", "PoderJade", "PoderJungla", "PoderLuz", "PoderMar", "PoderMarea", "PoderPunos", "PoderRayo", "PoderRoca", "PoderSegador", "PoderSerpiente", "PoderSombra", "PoderTiempo", "PoderTridente", ... } do
		if fuente("ServerScriptService/Juego/Fichas/" .. t) then kits[t] = piezasDe(t) end
	end
	for _, c in M.CIELOS or {} do
		for _, q in { "Ft", "Bk", "Lf", "Rt", "Up", "Dn" } do table.insert(imagenes, `Cielo{c}_{q}`) end
	end
	for _, n in { "UiPiezas", "UiMuro", "UiPuerta", "UiCanto", "UiHud", "Portada", "PortadaTitulo", "MapaMundo", "MapaMundoB", "UiMapa", "Retratos", "Rastro", "RastroOro", "Lava1", "Lava2", "Lava3", "Lava4", "LavaCae1", "LavaCae2", "LavaCae3", "LavaCae4", "Agua1", "Agua2", "Agua3", "Agua4", "AguaCae1", "AguaCae2", "AguaCae3", "AguaCae4" } do table.insert(imagenes, n) end -- las pantallas, la lava y el agua
	for _, n in iconos() do table.insert(imagenes, n) end
	table.move(M.EFECTOS or {}, 1, #(M.EFECTOS or {}), #imagenes + 1, imagenes)
	M.ponerModelos(kits)
	M.ponerImagenes(imagenes)
end
-- Lo mismo, pero en un aparato que nunca ha entrado: con sus paquetes de textura y sus imágenes sueltas, para que todo tenga que bajar. Regresa de
-- qué modelo es cada paquete. Ya encendido el servidor: M.internet = internet({ … }), con los segundos que tarda cada cosa (-1: no llega).
local function vestirNuevo()
	vestir()
	local tipos, deQuien, mas = {}, {}, {}
	for _, h in fuente("ServerScriptService/Juego/Fichas").children do table.insert(tipos, h.name) end
	for tipo, id in M.ponerTexturas(tipos) do deQuien[id] = tipo end
	for i, tipo in tipos do
		table.insert(mas, `"Piel{tipo}":{750000 + i}`)
		M.imagenes[`rbxassetid://{750000 + i}`] = "Piel" .. tipo
	end
	local nota = M.servicios.ServerStorage:FindFirstChild("Imagenes")
	nota.Value = string.sub(nota.Value, 1, -2) .. "," .. table.concat(mas, ",") .. "}"
	return deQuien
end
local function internet(deQuien, d)
	return { juntos = d.juntos or 200, tarda = function(id)
		local t = if deQuien[id] then d.paquete or 90 elseif M.imagenes[id] then d.imagen or 25 elseif string.sub(id, 1, 6) == "malla:" then d.malla or 6 else d.sonido or 6
		return if t < 0 then nil else t
	end }
end
-- Para las vistas: `j` usa cada ataque de esas familias y se toman fotos en momentos clave.
-- `pedidos`: { { familia, ataque, rework } }. La cámara se pone de lado y un poco atrás.
local function fotosDeAtaques(j, pedidos, x, z, momentos)
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
	local e = J.estado(j)
	e.entidad.invulnerable = 1e9
	local ultima, usado = nil, {}
	for _, q in pedidos do
		local f, i, rework = q[1], q[2], q[3] or 0
		local h = Hab.Familias[f].habilidades[i]
		if ultima ~= f .. rework then darReliquia(j, f, if rework > 0 then 5 else 1, 30, rework) end
		ultima = f .. rework
		M.grabando = false
		M.avanzar(math.max(0, (usado[f .. i] or 0) - M.tiempo())) -- que termine su recarga
		teletransportar(j, x, z)
		mirar(j, v3(x + 60, 3, z))
		M.avanzar(1.5)
		M.grabando = true
		M.avanzar(0.6)
		e.energia, e.recargas = 200, {}
		mirar(j, v3(x + 60, 3, z))
		atacar(j, i, Hab.Familias[f].tipo)
		local r, dura = h.retraso or 0, (h.golpes or 1) * (h.intervalo or 0)
		local lejos = if h.forma == "area" or h.radio > 13 or h.alcance > 50 then 1.5 else 0.85
		local hecho = 0
		for k, t in momentos or { r * 0.6 + 0.05, r + 0.07, r + 0.22, r + 0.5 + dura * 0.6 } do
			M.avanzar(t - hecho)
			hecho = t
			-- los reworks se ven con la cámara de quien ataca
			M.foto({ nombre = `{f}{i}r{rework}-{k}`, de = j, cam = if rework > 0 then nil else { x - 9 * lejos, 3 + 6 * lejos, z + 13 * lejos, x + 9 * lejos, 3 + 1.5 * lejos, z - 1 } })
		end
		usado[f .. i] = M.tiempo() + h.espera + 1
	end
end
-- Los 4 ataques de cada familia con ese rework (0, 1 o 2). Van en varias escenas para que corran a la vez.
local function escenaDeAtaques(familias, clase)
	vestir()
	M.iniciar(FUENTES)
	M.avanzar(1)
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(3)
	M.workspace.CurrentCamera.ViewportSize = { X = 400, Y = 250 }
	local pedidos = {}
	for _, f in familias do
		for i = 1, 4 do table.insert(pedidos, { f, i, clase }) end
	end
	fotosDeAtaques(j, pedidos, 118, 70)
	fin()
end
-- Una persona cumple los requisitos, encuentra el arma y la saca. Fotos con su propia cámara y su pantalla.
local function sacarEscondida(id)
	vestir()
	M.iniciar(FUENTES)
	M.avanzar(1)
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	local Config = M.modulo("ReplicatedStorage/Compartido/Config")
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(3)
	M.workspace.CurrentCamera.ViewportSize = { X = 640, Y = 360 }
	local piedra
	for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("Escondida") == id then piedra = x end end
	local e = J.estado(j)
	local p = piedra.Position
	local frente = -piedra.CFrame.LookVector * 9 -- la del Tridente está de cara a la boca de su cueva
	if piedra:GetAttribute("Respaldo") then teletransportar(j, p.X + frente.X, p.Z + frente.Z) else teletransportar(j, p.X, p.Z + 9) end
	mirar(j, p) M.avanzar(1)
	M.letrero(j, piedra) M.avanzar(0.5)
	M.foto({ nombre = "falta", gui = j })
	e.partida.nivel, e.partida.infernales = 30, 2
	e.partida.vencidos = { JefePiedra = 1, JefeFaraon = 1, JefeGuerra = 1, JefeFenix = 1 }
	for _, f in { "Espada", "Lanza", "Martillo" } do e.partida.reliquias[f], e.partida.experiencia[f] = 3, Config.expHasta(12) end
	for _, r in Config.Escondidas[id].requisitos do -- y lo que ésta pida de más
		local jefe = string.match(r.atributo, "^Vencido(.+)$")
		if jefe then e.partida.vencidos[jefe] = r.valor elseif r.atributo == "Nivel" then e.partida.nivel = math.max(e.partida.nivel, r.valor) end
	end
	M.lanzarEn("servidor", function() J.publicar(e) end)
	M.avanzar(8)
	M.grabando = true
	M.letrero(j, piedra) M.avanzar(0.9)
	M.foto({ nombre = "agarra", gui = j })
	for k = 1, 60 do
		if atr(j, "Jalando") == nil then break end
		M.tecla(j, "Space") M.avanzar(0.12)
		if k == 9 or k == 20 then M.foto({ nombre = "jala" .. k, gui = j }) end
	end
	local hecho = 0
	-- la que está viva no se entrega: despierta, se va y te lleva con ella
	for _, t in if Config.Escondidas[id].guarda then { 0.12, 0.4, 0.8, 1.1, 1.3, 1.7, 2.2, 2.6, 2.85, 3.05, 3.3, 4.2, 5.2 } else { 0.12, 0.6, 1.2, 1.7, 2.4, 3.05, 3.25, 3.5, 4.2, 5.05, 5.6, 7, 8.2, 9.3 } do
		M.avanzar(t - hecho)
		hecho = t
		M.foto({ nombre = "t" .. t, gui = j })
	end
	fin()
end
local function pantallas(ancho, alto, entrada)
	vestir(table.unpack(CHICOS))
	M.iniciar(FUENTES)
	M.avanzar(1)
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	local Config = M.modulo("ReplicatedStorage/Compartido/Config")
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput[entrada]
	M.workspace.CurrentCamera.ViewportSize = { X = ancho, Y = alto }
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(3)
	local e = J.estado(j)
	e.entidad.invulnerable = 1e9
	e.partida.nivel, e.partida.monedas, e.partida.esencias, e.partida.puntos = 16, 2640, 5, 4
	e.partida.vencidos = { JefePiedra = 4, JefeFaraon = 1 }
	for f, r in { Lanza = 4, Espada = 5, Fuego = 3, Rayo = 6, Runas = 5 } do e.partida.reliquias[f] = r end
	e.partida.experiencia.Espada, e.partida.experiencia.Rayo, e.partida.experiencia.Fuego = Config.expHasta(18) + 60, Config.expHasta(8) + 90, Config.expHasta(4)
	e.partida.reworks.Espada = { 1, 1, 0, 0 }
	for f, r in e.partida.reliquias do e.partida.abiertos[f] = Config.ataquesAbiertos(r, (Config.nivelReliquia(e.partida.experiencia[f] or 0))) end
	e.partida.arma, e.partida.poder = "Espada", "Rayo"
	e.partida.equipo = { ["cabeza|JefePiedra"] = true, ["espalda|JefePiedra"] = true, ["espalda|JefeFaraon"] = true }
	M.lanzarEn("servidor", function()
		J.publicar(e)
		J.mandarInventario(e)
		for _, f in { "Espada", "Rayo", "Lanza" } do J.rotular(e, f) end
		J.darConsumible(j, "PocionVida", 3)
		J.darConsumible(j, "PiedraRegreso", 1)
	end)
	M.avanzar(6)
	teletransportar(j, 0, -100) M.avanzar(2)
	local g = enemigoCerca(raiz(j).Position)
	teletransportar(j, g.Position.X, g.Position.Z + 14) mirar(j, g.Position) M.avanzar(0.6)
	M.foto({ nombre = "guardado", gui = j })
	M.grabando = true
	atacar(j, 2) M.avanzar(0.3)
	M.foto({ nombre = "peleando", gui = j })
	teletransportar(j, 0, 30) M.avanzar(5)
	M.pulsar(j, "Menu") M.avanzar(0.5)
	-- Cada pestaña y, dentro de ella, lo que se abre al tocar: { foto, botones que se tocan antes (por su nombre) }
	for _, paso in {
		{ "heroe" }, { "heroe-arma", "Casilla_arma" }, { "heroe-equipo", "Casilla_cabeza" }, { "heroe-runa", "Casilla_runa1" },
		{ "reliquias", "Reliquias" }, { "reliquias-ataque", "Ataque2" }, { "reliquias-poder", "Volver", "Seccion_poder", "Tarjeta_Rayo" }, { "reliquias-falta", "Seccion_arma", "Tarjeta_Martillo" },
		{ "jefes", "Jefes" }, { "jefes-otro", "Tarjeta_JefeFaraon" }, { "jefes-cofres", "Tarjeta_Cofres" },
		{ "mapa", "Mapa" }, { "mapa-jefe", "Lugar_JefeFaraon" }, { "secretos", "Seccion_secretos" }, { "tienda", "Tienda" }, { "tienda-monedas", "Seccion_monedas" }, { "tienda-equipo", "Seccion_equipo" }, { "tienda-exclusivos", "Seccion_exclusivos" }, { "guia", "Guia" }, { "ajustes", "Ajustes" }, { "ayuda", "Heroe", "Ayuda" },
	} do
		for i = 2, #paso do
			if not M.tocarNombre(j, paso[i]) then print("FALLA  no hay botón " .. paso[i]) end
			M.avanzar(0.5)
		end
		M.foto({ nombre = "menu-" .. paso[1], gui = j })
	end
	fin()
end
-- Un escenario de jefe visto de todas las formas que importan. Medidas del propio escenario: +Z es la entrada, -Z el fondo.
local BASES = {
	JefePiedra = M.CFrame.new(0, 0, -560),
	JefeFaraon = M.CFrame.new(-306, 0, -260) * M.CFrame.Angles(0, math.rad(90), 0),
	JefeGuerra = M.CFrame.new(306, 0, -260) * M.CFrame.Angles(0, math.rad(-90), 0),
	JefeAlba = M.CFrame.new(-2000, 0, -560) * M.CFrame.Angles(0, math.rad(90), 0),
	JefeAutomata = M.CFrame.new(2000, 0, -560) * M.CFrame.Angles(0, math.rad(-90), 0),
	JefeFenix = M.CFrame.new(2000, 0, 560) * M.CFrame.Angles(0, math.rad(90), 0),
	JefeLeviatan = M.CFrame.new(-2000, 0, 560) * M.CFrame.Angles(0, math.rad(-90), 0),
	JefeDragon = M.CFrame.new(2000, 0, -1700),
	JefeDios = M.CFrame.new(-2000, 0, -1700),
}
local function escenario(tipo, extras)
	vestir(tipo)
	M.iniciar(FUENTES)
	M.avanzar(1)
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	local base = BASES[tipo]
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(3)
	M.workspace.CurrentCamera.ViewportSize = { X = 960, Y = 540 }
	J.estado(j).entidad.invulnerable = 1e9
	local function ir(x, z, haciaX, haciaZ)
		local p, q = base * v3(x, 0, z), base * v3(haciaX, 0, haciaZ)
		teletransportar(j, p.X, p.Z)
		mirar(j, q)
	end
	local function toma(nombre, desde, hacia, campo)
		local a, b = base * desde, base * hacia
		M.foto({ nombre = nombre, de = j, cam = { a.X, a.Y, a.Z, b.X, b.Y, b.Z }, lejos = 420, campo = campo })
	end
	local C = M.modulo("ServerScriptService/Juego/Combate")
	local function quieto(hasta) for x in C.entidades do if x.nombre == tipo then x.aturdido = hasta end end end
	quieto(1e9) -- que no ataque mientras se toman las fotos del lugar
	ir(0, 40, 0, 0)
	M.avanzar(2.5) -- el cielo cambia al de este lugar
	-- el jefe estorba en las fotos del lugar: se le aparta un momento
	local function sinJefe(f)
		local g, paisaje = M.workspace.Enemigos:FindFirstChild(tipo), M.workspace:FindFirstChild("Paisaje")
		local vis, luces = {}, {}
		for _, x in M.workspace:GetDescendants() do
			if x:IsA("BasePart") and g and (x.Position - g.Position).Magnitude < 26 and not x:IsDescendantOf(M.workspace.Mapa) and not x:IsDescendantOf(j.Character) and not (paisaje and x:IsDescendantOf(paisaje)) then
				vis[x] = x.Transparency x.Transparency = 1
				for _, y in x:GetChildren() do -- su fuego y su luz tampoco
					if (y:IsA("Light") or y:IsA("ParticleEmitter") or y:IsA("Fire")) and y.Enabled then luces[y] = true y.Enabled = false end
				end
			end
		end
		f()
		for x, t in vis do x.Transparency = t end
		for x in luces do x.Enabled = true end
	end
	sinJefe(function()
		toma("puerta", v3(0, 9, 146), v3(0, 12, 90))
		toma("entrada", v3(0, 9, 78), v3(0, 16, -80))
		toma("fondo", v3(0, 10, 10), v3(0, 22, -90))
		toma("izquierda", v3(14, 9, 6), v3(-80, 12, -14))
		toma("derecha", v3(-14, 9, 6), v3(80, 12, -14))
		toma("salida", v3(0, 9, -56), v3(0, 14, 80))
		toma("rincon", v3(-22, 9, -22), v3(-72, 10, -72))
		toma("piso", v3(0, 46, 34), v3(0, 0, -4))
		toma("aereo", v3(0, 128, 112), v3(0, 0, -8))
		if extras then extras(toma, base, j, ir) end
	end)
	-- con el jefe, desde la cámara del jugador
	quieto(0)
	local atras = if tipo == "JefeAlba" then 38 elseif tipo == "JefeAutomata" then 36 elseif tipo == "JefeFenix" then 44 else 52 -- su torre es más chica; en la Fundición más atrás está la jaula
	ir(6, atras, 0, 0)
	M.avanzar(1)
	M.foto({ nombre = "jugador", gui = j })
	local hechas = 0
	for _ = 1, 200 do
		if hechas >= 3 then break end
		M.avanzar(0.1)
		local aviso = false
		for _, t in M.mandadosHasta() do aviso = aviso or t == "aviso" or t == "avisoLinea" end
		if aviso then
			hechas += 1
			M.avanzar(0.4)
			M.foto({ nombre = "ataque" .. hechas, gui = j })
			M.avanzar(1.6)
			M.mandadosHasta()
		end
	end
	-- a menos de media vida el lugar reacciona
	quieto(1e9)
	M.avanzar(1.5)
	M.lanzarEn("servidor", function()
		for x in C.entidades do if x.nombre == tipo then x.quitarVida(M.modulo("ReplicatedStorage/Compartido/Config").Enemigos[tipo].vida * 0.6) end end
	end)
	ir(0, 40, 0, 0)
	M.avanzar(if tipo == "JefeDios" then 6 else 2) -- su eclipse tarda en cerrarse
	sinJefe(function() toma("furia", v3(0, 9, atras + 14), v3(0, 16, -80)) end)
	fin()
end

-- ===== Para filmar (pruebas/vistas/video-*.luau; se usan desde video/filma.py) =====
-- La cámara de una toma: "t:x,y,z>x,y,z:campo|t:…" = en qué segundo, dónde está, a dónde mira y cuánto abarca. Devuelve f(t) → ojo, mira, campo.
function M.camino(texto)
	local claves = {}
	for _, x in string.split(texto, "|") do
		local t, ojo, mira, campo = string.match(x, "^([^:]+):([^>]+)>([^:]+):(.+)$")
		local a, b = string.split(ojo, ","), string.split(mira, ",")
		table.insert(claves, {
			t = tonumber(t), campo = tonumber(campo),
			ojo = v3(tonumber(a[1]), tonumber(a[2]), tonumber(a[3])), mira = v3(tonumber(b[1]), tonumber(b[2]), tonumber(b[3])),
		})
	end
	return function(t)
		local a, b = claves[1], claves[1]
		for i, c in claves do
			if t >= c.t then a, b = c, claves[i + 1] or c end
		end
		local f = if b.t > a.t then math.clamp((t - a.t) / (b.t - a.t), 0, 1) else 0
		f = f * f * (3 - 2 * f)
		return a.ojo:Lerp(b.ojo, f), a.mira:Lerp(b.mira, f), a.campo + (b.campo - a.campo) * f
	end
end
-- Viste a un robot de cazador: el equipo de un jefe, y piel y ropa de colores ({ r, g, b }).
function M.disfraza(j, ropa, piel, tela)
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	local e = J.estado(j)
	M.lanzarEn("servidor", function()
		for _, p in { "cabeza", "hombros", "espalda" } do
			J.ponerPieza(e.partida, p, ropa)
			e.partida.puesto[p] = ropa
		end
		J.publicar(e)
	end)
	M.avanzar(1)
	piel, tela = piel or { 226, 178, 142 }, tela or { 44, 40, 84 }
	for _, p in j.Character:GetChildren() do
		if p:IsA("BasePart") then
			local suya = p.Name == "Head" or string.find(p.Name, "Hand") ~= nil
			local c = if suya then piel else tela
			local k = if suya or p.Name == "UpperTorso" or string.find(p.Name, "Arm") then 1 else 0.8
			p.Color = M.Color3.fromRGB(c[1] * k, c[2] * k, c[3] * k)
		end
	end
end
-- Toma los cuadros de una toma, uno por uno. `camara(t)` → ojo, mira, campo en el mundo; `paso(dt)` adelanta el juego (por defecto, M.avanzar).
function M.filma(j, de, a, cps, camara, paso)
	for k = 0, math.floor((a - de) * cps + 0.5) - 1 do
		local o, q, campo = camara(k / cps)
		M.foto({ nombre = string.format("%03d", k), de = j, cam = { o.X, o.Y, o.Z, q.X, q.Y, q.Z }, campo = campo, lejos = 420, fijo = "video" })
		if paso then paso(1 / cps) else M.avanzar(1 / cps - 1e-4) end -- (justo un cuadro: 1/30 a secas a veces adelanta dos)
	end
end
