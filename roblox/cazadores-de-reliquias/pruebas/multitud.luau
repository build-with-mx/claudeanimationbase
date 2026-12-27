-- MINUTOS: 6
-- Siete personas peleando alrededor de Ana, vistas desde su pantalla: lo que hacen los demás cambia el mundo, no su pantalla (ni
-- pantallazos, ni blanco y negro, ni de noche a cada rato, ni la cámara vibrando), sus propios dibujos salen siempre y los golpes de otros no
-- cuentan como suyos. Sólo Ana está de verdad: de los otros siete llegan los mismos avisos que manda el servidor en una pelea.
-- PARTES: parte=cerca | parte=lejos
local D = M.datos
vestir("JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon")
-- para poder leer desde aquí cuánto tiembla la cámara
local dibujo = fuente("StarterPlayer/StarterPlayerScripts/Dibujo")
local antes = dibujo.fuente
dibujo.fuente = antes:gsub("local temblor = 0\n", "local temblor = 0\nfunction Dibujo.cuantoTiembla() return temblor end\n", 1)
assert(dibujo.fuente ~= antes, "Dibujo ya no guarda el temblor en `temblor`")
M.iniciar(FUENTES)
M.avanzar(1)
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Imagenes = M.modulo("ReplicatedStorage/Compartido/Imagenes")
local J, C = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta, x.velocidad = 0, 0 end
M.sinPortada = true
local ana = M.entrar("Ana")
robot(ana)
M.avanzar(4)
local ea = preparar(ana, 40, {}, 50, 0)
ea.entidad.quitarVida = function() end
local MIA = "Hielo" -- nadie más la trae: así se sabe cuáles dibujos son de ella
darReliquia(ana, MIA, 5, 50, 1)
ea.partida.abiertos[MIA] = 4
local X, Z = 24, 284 -- en el coliseo de la zona roja
local function sitio(x, z) robots[ana].destino = nil teletransportar(ana, x, z) mirar(ana, v3(x, 3, z + 30)) end
sitio(X, Z)
M.avanzar(4)
ea.entidad.invulnerable = 0

-- Los otros siete: uno contra Ana, los demás entre ellos, alrededor. Cada quien pega y, cada nueve segundos, suelta su ataque más fuerte.
local otros, leDan = {}, true
for i = 1, 7 do
	local a = (i - 1) / 6 * math.pi * 2 + 0.4
	local pos = if i == 1 then v3(X, 3, Z + 26) else v3(X + math.cos(a) * 38, 3, Z + math.sin(a) * 38)
	local rival = if i == 1 then v3(X, 3, Z) else v3(X + math.cos(a + 0.5) * 40, 3, Z + math.sin(a + 0.5) * 40)
	local suyas = {}
	for k, f in Hab.Orden do if f ~= MIA and k % 7 == i - 1 then table.insert(suyas, f) end end
	otros[i] = { id = 5000 + i, pos = pos, rival = rival, familias = suyas, vez = i * 3, sigue = i * 0.1, rework = i % 3 }
end
local function pega(o)
	o.vez += 1
	local familia = o.familias[o.vez // 12 % #o.familias + 1]
	local cual = if o.vez % 12 == 0 then 4 elseif o.vez % 4 == 0 then 2 + o.vez // 4 % 2 else 1
	local h = Hab.Familias[familia].habilidades[cual]
	local va = o.rival - o.pos
	C.efecto("habilidad", o.pos, {
		quien = o.id, familia = familia, indice = cual, rareza = 5, pos = o.pos, dir = va.Unit, punto = o.rival,
		largo = h.alcance, rework = o.rework, combo = if cual == 1 then o.vez % 4 + 1 else nil,
	})
	local cae = if h.forma == "circulo" then o.pos else o.rival
	for g = 1, h.golpes or 1 do
		M.despues((h.retraso or 0.1) + (g - 1) * (h.intervalo or 0), function()
			C.efecto("dano", o.rival, { pos = o.rival + v3(0, 4, 0), cantidad = 18, ventaja = 1, familia = familia, radio = 2, quien = if o.id == 5001 and leDan then ana.UserId else o.id + 100, de = o.id, fuerte = cual == 1 and o.vez % 4 == 3 })
		end)
	end
	if o.rework == 2 and cual > 1 then
		M.despues((h.retraso or 0.1) + 0.35, function() C.efecto("remate", cae, { pos = cae, familia = familia, rareza = 5, dir = va.Unit, cual = cual, quien = o.id }) end)
	end
end

-- Lo que le pasa a la pantalla de Ana en este instante
local velo, tiembla
M.lanzarEn(ana, function()
	tiembla = M.modulo("Players/Ana/PlayerScripts/Dibujo").cuantoTiembla
	for _, g in ana.PlayerGui.Cine:GetChildren() do
		if g:IsA("Frame") and g.ZIndex == 9 then velo = g end
	end
end)
local function mira()
	local r = {}
	M.lanzarEn(ana, function()
		local L = M.servicios.Lighting
		r.velo, r.gris, r.noche, r.tiembla, r.vista = 1 - velo.BackgroundTransparency, L.Golpe.Saturation < -0.5, L.ClockTime > 23, tiembla(), M.workspace.CurrentCamera.FieldOfView
	end)
	return r
end
-- Los sonidos que tiene en el oído, cerca o lejos
local function suenan()
	local n = 0
	for _, a in M.workspace.Terrain:GetChildren() do
		if a.d.lado == ana and a:FindFirstChildOfClass("Sound") then n += 1 end
	end
	return n
end
-- Los dibujos de su familia que tiene a la vista
local esSuya = {}
for _, nombre in Imagenes.todas("Est" .. MIA) do esSuya[Imagenes.de(nombre)] = true end
assert(next(esSuya), "no hay dibujos de " .. MIA)
local function suyos()
	local n = 0
	for _, carpeta in M.workspace:GetChildren() do
		if carpeta.Name == "Motas" and carpeta.d.lado == ana then
			for _, p in carpeta:GetChildren() do
				local g = p:FindFirstChild("Estampa")
				local l = g and g.Enabled and g:FindFirstChildOfClass("ImageLabel")
				if l and esSuya[l.Image] then n += 1 end
			end
		end
	end
	return n
end
-- Pelean `t` segundos; llama a `cada` veinte veces por segundo.
local pendientes, callados = {}, false
function M.despues(t, f) table.insert(pendientes, { M.tiempo() + t, f }) end
local function pelean(t, cada)
	local hasta = M.tiempo() + t
	while M.tiempo() < hasta - 0.01 do
		for _, o in otros do
			if M.tiempo() >= o.sigue and not callados then
				o.sigue = M.tiempo() + 0.75
				pega(o)
			end
		end
		for i = #pendientes, 1, -1 do
			if M.tiempo() >= pendientes[i][1] then table.remove(pendientes, i)[2]() end
		end
		M.avanzar(0.05)
		cada(mira())
	end
end
local function resumen(t)
	local s = { velos = 0, fuerte = 0, grises = 0, noche = 0, tiembla = 0, n = 0, vista = 0, lleno = 0, suenan = 0 }
	local a, vista0 = { velo = 0, gris = false }, mira().vista
	pelean(t, function(r)
		s.n += 1
		if r.velo > a.velo + 0.03 then
			s.velos += 1
			s.fuerte = math.max(s.fuerte, r.velo)
		end
		s.grises += if r.gris and not a.gris then 1 else 0
		s.noche += if r.noche then 1 else 0
		s.tiembla += r.tiembla
		s.vista = math.max(s.vista, math.abs(r.vista - vista0))
		s.lleno, s.suenan = math.max(s.lleno, M.dibujos(ana)), math.max(s.suenan, suenan())
		a = r
	end)
	s.noche, s.tiembla = s.noche / s.n, s.tiembla / s.n
	return s
end
local function texto(s) return string.format("%d pantallazos (el más fuerte %.2f), %d en blanco y negro, de noche %.0f%% del tiempo, temblor medio %.2f, vista %.1f°, hasta %d dibujos", s.velos, s.fuerte, s.grises, s.noche * 100, s.tiembla, s.vista, s.lleno) end

if D.parte ~= "lejos" then
	local LAPSO = 14
	local s = resumen(LAPSO)
	revisar("En medio de la pelea ajena, la pantalla nunca se llena de color", s.fuerte <= 0.4, texto(s))
	revisar("…ni parpadea: a lo mucho un velo suave cada segundo y medio", s.velos <= LAPSO / 1.5, texto(s))
	revisar("…el blanco y negro, sólo cuando a ella le cae el ataque más fuerte", s.grises <= 3, texto(s))
	revisar("…no se queda de noche", s.noche <= 0.5, texto(s))
	revisar("…y la cámara no vibra todo el tiempo", s.tiembla <= 0.12, texto(s))
	revisar("…ni suenan doscientas cosas al mismo tiempo", s.suenan <= 165, `hasta {s.suenan}`)
	-- los golpes de otros no cuentan como suyos: le sigue enseñando a pegar
	local enemigo = enemigoCerca(raiz(ana).Position)
	sitio(enemigo.Position.X, enemigo.Position.Z + 12)
	mirar(ana, enemigo.Position)
	pelean(1, function() end)
	local letrero = false
	for _, l in ana.PlayerGui:GetDescendants() do
		if l:IsA("TextLabel") and l.Visible and string.find(l.Text, "golpear", 1, true) then letrero = true end
	end
	revisar("Los golpes de otros no cuentan como de Ana: le sigue saliendo cómo se golpea", letrero)
	-- ella ataca con la pantalla llena: le salen casi tantos dibujos como si estuviera sola
	local lleno, usos = 0, contarUsos()
	local Remotos = M.modulo("ReplicatedStorage/Compartido/Remotos")
	local function cuantos()
		local r = {}
		for cual = 1, 4 do
			sitio(X, Z)
			ea.energia, ea.recargas = 200, {}
			M.lanzarEn("servidor", function() Remotos.NoSalio:FireClient(ana, MIA .. cual) end) -- que su pantalla también lo dé por recargado
			pelean(1.2, function() end)
			local van, suma = usos(ana), 0
			atacar(ana, cual, Hab.Familias[MIA].tipo)
			pelean(2, function() suma, lleno = suma + suyos(), math.max(lleno, M.dibujos(ana)) end)
			assert(usos(ana) > van, "no salió el ataque " .. cual)
			r[cual] = suma
		end
		return r
	end
	callados = true
	pelean(4, function() end) -- que se apague lo de los demás
	local solos = cuantos()
	callados, lleno = false, 0
	pelean(3, function() end)
	local juntos = cuantos()
	local peor, lista = 1, {}
	for cual = 1, 4 do
		local k = juntos[cual] / solos[cual]
		peor = math.min(peor, k)
		table.insert(lista, string.format("%d: %.0f%%", cual, k * 100))
	end
	revisar("Los ataques de Ana salen con sus dibujos aunque la pantalla esté llena de los de otros", peor >= 0.8 and lleno >= 40, `{table.concat(lista, " · ")} (hasta {lleno} dibujos a la vez)`)
	-- ni los de Ana ni los de otros le quitan sus dibujos a un jefe: son los que avisan
	callados = true
	sitio(X, Z)
	pelean(4, function() end)
	local quedan, hubo = 0, 0
	M.lanzarEn(ana, function()
		local Vfx = M.modulo("Players/Ana/PlayerScripts/Vfx")
		for i = 1, 6 do Vfx.dibujo("EstDiosSPicos", v3(X - 25 + i * 8, 1, Z + 40), 12, 3, { pie = true, cabe = 1 }) end
	end)
	local picos = Imagenes.de("EstDiosSPicos")
	local function delJefe()
		local n = 0
		for _, carpeta in M.workspace:GetChildren() do
			if carpeta.Name == "Motas" and carpeta.d.lado == ana then
				for _, p in carpeta:GetChildren() do
					local g = p:FindFirstChild("Estampa")
					local l = g and g.Enabled and g:FindFirstChildOfClass("ImageLabel")
					if l and l.Image == picos then n += 1 end
				end
			end
		end
		return n
	end
	pelean(0.1, function() end)
	hubo = delJefe()
	for i, o in otros do o.vez, o.sigue = 11, 0 end -- todos sueltan el más fuerte
	callados = false
	pelean(1.4, function() lleno = math.max(lleno, M.dibujos(ana)) end)
	quedan = delJefe()
	revisar("Con todos atacando a la vez, los dibujos de un jefe se quedan", hubo == 6 and quedan == 6, `quedan {quedan} de {hubo}`)
	-- con tres gigantes ajenos en la pantalla (no caben más), el suyo sale igual
	callados = true
	sitio(X, Z)
	pelean(4, function() end)
	local function salieron()
		local n = 0
		M.lanzarEn(ana, function() n = tonumber(string.match(M.modulo("Players/Ana/PlayerScripts/Espiritu").cuenta(), "salieron (%d+)")) or 0 end)
		return n
	end
	local cero = salieron()
	for i, familia in { "Dragon", "Rayo", "Runas" } do
		local o = otros[i + 1]
		o.familias, o.vez = { familia }, 11
		pega(o)
	end
	pelean(0.6, function() end)
	local ajenos = salieron() - cero
	ea.energia, ea.recargas = 200, {}
	M.lanzarEn("servidor", function() Remotos.NoSalio:FireClient(ana, MIA .. 4) end)
	atacar(ana, 4, Hab.Familias[MIA].tipo)
	pelean(0.5, function() end)
	revisar("Con tres gigantes ajenos en la pantalla, el de Ana sale igual", ajenos == 3 and salieron() - cero == 4, `{ajenos} ajenos, y luego {salieron() - cero - ajenos} suyo`)
	-- el gigante de una pelea ajena, a un lado de Ana, no le tapa la suya: se le ve a través. El de ella, entero
	local function queTanClaro() -- en promedio, el de cada gigante que hay
		local r = {}
		M.lanzarEn(ana, function()
			for _, f in M.workspace:GetChildren() do
				if f.Name == "Efectos" and f.d.lado == ana then
					for _, m in f:GetChildren() do
						if m.Name == "Espiritu" then
							local suma, n = 0, 0
							for _, p in m:GetDescendants() do
								if p:IsA("BasePart") and p.Transparency < 0.9 then suma += p.LocalTransparencyModifier n += 1 end
							end
							if n > 0 then table.insert(r, suma / n) end
						end
					end
				end
			end
		end)
		return r
	end
	callados = true
	sitio(X, Z)
	pelean(4, function() end)
	otros[2].pos, otros[2].rival, otros[2].familias, otros[2].vez = v3(X + 24, 3, Z + 6), v3(X + 60, 3, Z + 6), { "Dragon" }, 11
	pega(otros[2])
	pelean(1.2, function() end)
	local suyo = queTanClaro()
	revisar("El gigante de una pelea ajena, junto a Ana, se vuelve fantasma", #suyo == 1 and suyo[1] > 0.3, table.concat(suyo, " "))
	pelean(3, function() end)
	ea.energia, ea.recargas = 200, {}
	M.lanzarEn("servidor", function() Remotos.NoSalio:FireClient(ana, MIA .. 4) end)
	atacar(ana, 4, Hab.Familias[MIA].tipo)
	pelean(1.4, function() end)
	suyo = queTanClaro()
	revisar("…y el de ella se ve entero", #suyo == 1 and suyo[1] < 0.15, table.concat(suyo, " "))
end

if D.parte ~= "cerca" then
	-- desde la plaza, a 200 studs: le llegan los avisos, pero no le tocan la pantalla
	leDan = false
	sitio(24, 84)
	M.avanzar(6)
	local s = resumen(9)
	revisar("Desde el refugio, una pelea lejana no le toca la pantalla a nadie", s.velos == 0 and s.grises == 0 and s.noche == 0 and s.tiembla < 0.02, texto(s))
	-- otro sube su reliquia de categoría: a su lado se ve de noche; de lejos no; y a nadie más se le mueve la vista
	for _, x in { { "junto a él", 14, true }, { "a 100 studs", 100, false } } do
		sitio(-60, 20)
		M.avanzar(7)
		local p = raiz(ana).Position + v3(x[2], 0, 0)
		local vista0, noche, movio, veces = mira().vista, false, 0, 0
		C.efecto("evoluciona", p, { quien = 5003, pos = p, familia = "Espada", rareza = 9 })
		local antes_ = false
		for _ = 1, 100 do
			M.avanzar(0.05)
			local r = mira()
			veces += if r.noche and not antes_ then 1 else 0
			noche, movio, antes_ = noche or r.noche, math.max(movio, math.abs(r.vista - vista0)), r.noche
		end
		revisar(`Otro toma su forma final {x[1]}: {if x[3] then "se hace de noche una sola vez" else "aquí sigue de día"}, y a Ana no se le mueve la vista`, noche == x[3] and veces <= 1 and movio < 0.5, `anocheció {veces} veces, la vista se movió {movio}°`)
	end
end
fin()
