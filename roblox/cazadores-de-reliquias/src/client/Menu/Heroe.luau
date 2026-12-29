--!strict
-- Pestaña Héroe: tu personaje en 3D sobre un pedestal, con lo que lleva (arma, poder, 3 piezas de equipo y 3 runas) en casillas
-- a su lado. Tocar una casilla enseña sus opciones; si no, a la derecha están tus cinco atributos y los puntos por repartir.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local Vista3D = require(script.Parent:WaitForChild("Vista3D"))
local num, txt = Datos.num, Datos.txt

local Heroe = {}

local elegida: string? = nil -- la casilla abierta: "arma", "poder", "cabeza"…, "runa1"…
local vuelta = 0 -- sube cuando hay que volver a copiar al personaje (cambió lo que lleva puesto)
local llevaba: string? = nil -- lo que llevaba la última vez que se pintó (para destellar lo nuevo)

function Heroe.ayuda(): { string }
	local lineas = {
		"Toca una casilla para cambiar lo que llevas.",
		"Abajo está tu misión de ahora y, junto al héroe, los objetos que llevas: toca uno para usarlo.",
		"Gira a tu héroe con el dedo (o con la palanca derecha).",
		`Cada nivel te da {Config.PuntosPorNivel} puntos. Repártelos con el botón +.`,
	}
	for _, nombre in Config.Atributos do
		local info = Config.InfoAtributos[nombre]
		table.insert(lineas, `{info.nombre}: {info.texto}.`)
	end
	table.insert(lineas, "Equipo: cada jefe suelta piezas suyas. Las del mismo lugar dan lo mismo: elige la que más te guste.")
	table.insert(lineas, "Runas: cada jefe suelta la suya, y sólo él. Sólo cuentan las que llevas puestas.")
	table.insert(lineas, `Una runa repetida sube de nivel (hasta V). Lugares: 1 al empezar, otro en nivel {Config.RanurasRuna[2]} y otro en nivel {Config.RanurasRuna[3]}.`)
	table.insert(lineas, "El poder sólo se cambia en el Altar del refugio.")
	return lineas
end

local function puesto(): string -- todo lo que se ve puesto, en un texto
	local t = { txt("Arma"), txt("Poder") }
	for _, p in Config.Puestos do
		table.insert(t, txt("Puesto_" .. p))
	end
	return table.concat(t, "/")
end

-- Una casilla: hueco de piedra, marco del color de lo que lleva y su dibujo.
type Casilla = { icono: string, color: Color3?, modo: string?, nivel: string?, familia: string?, paso: number?, pie: string? } -- familia y paso: qué reliquia es, para su gema
local function casilla(f: Frame, id: string, x: number, y: number, lado: number, c: Casilla, alTocar: () -> ()): TextButton
	local b = Kit.zona(f, x, y, lado, lado, alTocar)
	b.Name = "Casilla_" .. id
	Kit.pieza(b, "Hueco", 0, 0, lado, lado)
	if c.color then
		Kit.pieza(b, "TarjetaFilo", 0, 0, lado, lado, c.color)
	end
	if c.pie then -- con letrero abajo: el dibujo más chico, arriba
		Kit.icono(b, c.icono, (lado - 40) / 2, 3, 40, c.modo)
	elseif c.modo == "vacio" then -- un lugar libre: la silueta de lo que va ahí y un «+»
		local i = Kit.icono(b, c.icono, (lado - 48) / 2, (lado - 48) / 2, 48, "apagado")
		if i:IsA("ImageLabel") then
			i.ImageTransparency = 0.55
		end
		Kit.pieza(b, "Mas", lado - 28, lado - 26)
	else
		Kit.icono(b, c.icono, (lado - 64) / 2, (lado - 64) / 2 - (if c.nivel then 8 else 0), 64, c.modo)
	end
	if c.familia and c.paso then -- qué es, para no confundir el arma con el poder, y su categoría
		Kit.texto(b, if Habilidades.Familias[c.familia].tipo == "arma" then "Arma" else "Poder", 7, 3, 44, 18, 15, Kit.CLARO)
		Kit.categoria(b, c.familia, c.paso, lado - 36, 4, 32, nil, true)
	end
	if c.nivel then
		Kit.arcade(b, c.nivel, 0, lado - 24, lado, 16, Kit.ORO_CLARO, "centro")
	end
	if c.pie then
		Kit.texto(b, c.pie, 0, lado - 24, lado, 20, 14, Kit.CLARO, "centro")
	end
	if elegida == id then
		Kit.pieza(b, "Eleccion", -4, -4, lado + 8, lado + 8, Kit.ORO)
	end
	return b
end

function Heroe.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	local vistos: { [string]: number } = {} -- cuánto valía cada atributo la última vez que se pintó
	elegida = nil -- al volver a la pestaña se ven los atributos, no la casilla que dejaste abierta
	local anchoDer = math.clamp(math.floor(w * 0.38), 240, 300)
	local anchoIzq = w - anchoDer - 2
	local sono = 0 -- cuándo sonó el último punto
	local aqui = true
	ctx.l.al(function()
		aqui = false
	end)
	-- Mientras no levantes el dedo se reparte un punto tras otro. La hoja se vuelve a pintar con cada uno, así que se mira el dedo y no el botón.
	local function seguir(nombre: string, dedo: InputObject)
		local suelto = false
		local oye = UserInputService.InputEnded:Connect(function(i)
			suelto = suelto or i == dedo or (i.UserInputType == dedo.UserInputType and i.UserInputType == Enum.UserInputType.MouseButton1)
		end)
		task.wait(0.4)
		while aqui and not suelto and dedo.UserInputState ~= Enum.UserInputState.End and dedo.UserInputState ~= Enum.UserInputState.Cancel
			and num("Puntos") > 0 and num("Atr" .. nombre) < Config.TopeAtributo do
			Remotos.SubirAtributo:FireServer(nombre)
			task.wait(0.08)
		end
		oye:Disconnect()
	end
	local function elegir(id: string?)
		elegida = if elegida == id then nil else id
		ctx.refrescar()
	end

	-- ===== El héroe y sus casillas =====
	ctx.seccion(0, 0, anchoIzq, h, function()
		local t = { puesto(), elegida or "", tostring(vuelta), tostring(num("Nivel")) }
		for i = 1, #Config.RanurasRuna do
			local jefe = txt("Ranura" .. i)
			table.insert(t, jefe .. num("Runa_" .. jefe))
		end
		table.insert(t, Datos.mision())
		for _, id in Config.OrdenObjetos do
			table.insert(t, tostring(Datos.objetos(id)))
		end
		local arma, poder = Datos.equipada("arma"), Datos.equipada("poder")
		table.insert(t, tostring(if arma then num("Rel" .. arma) else 0) .. "/" .. tostring(if poder then num("Rel" .. poder) else 0))
		return table.concat(t, "|")
	end, function(f, l, sw, alto)
		local sh = alto
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local pie = 46 -- abajo, la misión de ahora
		local grande = if sh - pie < 276 then 88 else 98
		local y0 = math.max(20, (sh - pie - grande - 140) / 2)
		-- arma y poder
		local nuevo = puesto()
		local cambio = llevaba ~= nil and llevaba ~= nuevo
		for i, tipo in { "arma", "poder" } do
			local familia, rareza = Datos.equipada(tipo)
			local fam = if familia then Habilidades.Familias[familia] else nil
			local b = casilla(f, tipo, 16 + (i - 1) * 102, y0, grande, {
				icono = familia or (if tipo == "arma" then "Fuerza" else "Altar"), modo = if familia then nil else "apagado",
				color = if familia then Kit.colorDe(familia, rareza) else nil, familia = familia, paso = rareza,
				nivel = if familia then `Nv {num("Rel" .. familia)}` else nil,
			}, function()
				elegir(tipo)
			end)
			if cambio and fam and not string.find(llevaba or "", txt(if tipo == "arma" then "Arma" else "Poder"), 1, true) then
				Kit.destello(b, fam.color) -- acabas de cambiarla
				Kit.sonido(if tipo == "arma" then "acero" else "magia")
			end
		end
		-- equipo
		for i, p in Config.Puestos do
			local jefe = txt("Puesto_" .. p)
			local info = Config.Enemigos[jefe]
			local color = if info then Habilidades.colorDe(info) else nil
			casilla(f, p, 16 + (i - 1) * 68, y0 + grande + 6, 64, {
				icono = if info then Iconos.equipo(Config.InfoPuestos[p].nombre, jefe) else Config.InfoPuestos[p].nombre, modo = if jefe == "" then "apagado" else nil, color = if jefe == "" then nil else color or Kit.ORO,
			}, function()
				elegir(p)
			end)
		end
		-- runas
		local abiertos = Runas.lugares(num("Nivel"))
		for i in Config.RanurasRuna do
			local jefe = txt("Ranura" .. i)
			local runa = if i <= abiertos then Runas.Todas[jefe] else nil
			casilla(f, "runa" .. i, 16 + (i - 1) * 68, y0 + grande + 74, 64, {
				icono = if runa then Iconos.runa(jefe) elseif i > abiertos then "Candado" else "RunaPiedra",
				modo = if runa then nil elseif i > abiertos then nil else "vacio", color = if runa then runa.color else nil,
				nivel = if runa then Runas.romano(num("Runa_" .. jefe)) else nil, pie = if i > abiertos then `Nivel {Config.RanurasRuna[i]}` else nil,
			}, function()
				elegir("runa" .. i)
			end)
		end
		llevaba = nuevo
		-- el nicho con el héroe
		-- lo que llevas en la bolsa: tocar uno dice qué hace y deja usarlo
		for i, id in Config.OrdenObjetos do
			local tengo = Datos.objetos(id)
			local b = Kit.zona(f, sw - 16 - 48, 16 + (i - 1) * 52, 48, 48, function()
				elegir("obj_" .. id)
			end)
			b.Name = "Casilla_obj_" .. id
			Kit.pieza(b, "Hueco", 0, 0, 48, 48)
			Kit.icono(b, id, 8, 4, 32, if tengo > 0 then nil else "apagado")
			Kit.arcade(b, tostring(tengo), 0, 29, 46, 16, if tengo > 0 then Kit.BLANCO else Kit.TENUE, "der")
			if elegida == "obj_" .. id then
				Kit.pieza(b, "Eleccion", -4, -4, 56, 56, Kit.ORO)
			end
		end
		-- la misión, entera
		local mision = Datos.mision()
		Kit.pieza(f, "Hueco", 16, sh - 14 - pie + 4, sw - 32, pie - 4)
		Kit.icono(f, "Mision", 22, sh - 14 - pie + 9, 32)
		Kit.texto(f, if mision == "" then "Sin misión por ahora" else mision, 60, sh - 14 - pie + 7, sw - 32 - 52, 36, 15, if mision == "" then Kit.TENUE else Kit.BLANCO, nil, true).Name = "Mision"
		local ax, aw = 230, sw - 230 - 16 - 54
		sh -= pie -- el nicho llega hasta la misión
		if aw >= 80 then
			local nicho = Kit.caja(f, ax, 14, aw, sh - 28)
			Kit.pieza(nicho, "Arco", 0, 0, aw, sh - 28)
			local luz = Kit.pieza(nicho, "Halo", aw / 2 - 72, sh - 28 - 190, 144, 144, Kit.TURQUESA)
			luz.ImageTransparency = 0.45
			local glifos: { ImageLabel } = {}
			for i, g in { { 14, 44 }, { aw - 34, 70 }, { 16, 118 }, { aw - 36, 26 } } do
				if aw >= 130 then
					local p = Kit.pieza(nicho, "Glifo" .. ({ 1, 2, 3, 6 })[i], g[1], g[2], nil, nil, Kit.TURQUESA)
					table.insert(glifos, p)
				end
			end
			l.cada(function(_, ahora) -- los símbolos se encienden y se apagan, cada uno a su ritmo
				for i, p in glifos do
					p.ImageTransparency = if math.sin(ahora * 1.3 + i * 1.7) > 0.25 then 0.1 else 0.6
				end
			end)
			Kit.pieza(nicho, "Pedestal", aw / 2 - 72, sh - 28 - 66)
			local vista = Vista3D.heroe(l, nicho, 4, 6, aw - 8, sh - 28 - 46, 17)
			if not vista then -- todavía no hay personaje: su dibujo
				Kit.icono(nicho, "Cabeza", aw / 2 - 32, sh - 28 - 124, 64)
			end
		end
		if cambio then -- el modelo nuevo tarda un instante en llegar a tu personaje: se vuelve a copiar
			task.delay(0.6, function()
				vuelta += 1
				ctx.refrescar()
			end)
		end
	end)

	-- ===== A la derecha: atributos, o las opciones de la casilla abierta =====
	ctx.seccion(anchoIzq + 2, 0, anchoDer, h, function()
		local e = elegida
		if not e then
			local t = { "atr", tostring(num("Puntos")) }
			for _, nombre in Config.Atributos do
				table.insert(t, tostring(num("Atr" .. nombre)))
			end
			return table.concat(t, "|")
		end
		local t = { e, puesto(), tostring(num("Nivel")), tostring(num("Monedas") >= Config.Altar.Monedas), tostring(math.ceil(math.max(0, num("CambioPoder") - workspace:GetServerTimeNow()) / 60)), tostring(Datos.junto()) }
		for _, id in Config.OrdenObjetos do
			table.insert(t, tostring(Datos.objetos(id)))
		end
		for familia, rareza in Datos.reliquias do
			table.insert(t, familia .. rareza .. "." .. num("Rel" .. familia))
		end
		table.sort(t)
		for i = 1, #Config.RanurasRuna do
			table.insert(t, txt("Ranura" .. i))
		end
		for _, jefe in Config.OrdenJefes do
			table.insert(t, tostring(num("Runa_" .. jefe)))
			for _, p in Config.Puestos do
				table.insert(t, if Datos.equipo[p .. "|" .. jefe] then "1" else "0")
			end
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local e = elegida
		if not e then
			-- Atributos
			local puntos = num("Puntos")
			local baja = if puntos >= 6 then 8 else 0 -- lo que le hace lugar al consejo de arriba
			if baja > 0 then
				Kit.texto(f, "Deja apretado el + para ir más rápido", 20, 13, sw - 40, 15, 13, Kit.TENUE)
			end
			Kit.arcade(f, "PUNTOS", 20, 22 + baja, 110, 16, Kit.CLARO)
			Kit.arcade(f, tostring(puntos), sw - 120, 22 + baja, 100, 16, if puntos > 0 then Kit.ORO else Kit.TENUE, "der")
			local alto = math.min(58, math.floor((sh - 46 - baja - 16) / #Config.Atributos))
			local primera = next(vistos) == nil -- los botones sólo entran bailando al llegar, no con cada punto
			for i, nombre in Config.Atributos do
				local info = Config.InfoAtributos[nombre]
				local y = 46 + baja + (i - 1) * alto
				local valor = num("Atr" .. nombre)
				local fondo = Kit.pieza(f, "Hueco", 14, y, sw - 28, alto - 4)
				if vistos[nombre] and valor > vistos[nombre] then -- acaba de subir
					Kit.destello(fondo, Kit.VERDE)
					if os.clock() - sono > 0.18 then
						sono = os.clock()
						Kit.sonido("ascenso", 1.5)
					end
				end
				vistos[nombre] = valor
				Kit.icono(f, if nombre == "Arma" then "Fuerza" else nombre, 18, y + (alto - 4 - 32) / 2, 32)
				Kit.texto(f, info.nombre, 56, y + (alto - 4) / 2 - 20, 90, 20, 20, Kit.BLANCO)
				-- lo corto; la explicación entera está en la ayuda «?»
				local corto = string.gsub(string.gsub(info.texto, "%s*%(.*", ""), " y .*", "")
				Kit.texto(f, corto, 56, y + (alto - 4) / 2 + 1, sw - 28 - 56 - 60, 17, 14, Kit.TENUE)
				Kit.arcade(f, tostring(valor), sw - 14 - 58 - 70, y + (alto - 4) / 2 - 17, 64, 16, Kit.ORO_CLARO, "der")
				local puede = puntos > 0 and valor < Config.TopeAtributo
				local grueso = math.min(46, alto) -- (que no pise al de junto)
				local b = Kit.boton(f, if puede then "Verde" else "Apagado", sw - 14 - 56, y + (alto - 4 - grueso) / 2, 54, grueso, function()
					Remotos.SubirAtributo:FireServer(nombre)
				end, 1.2)
				b.Name = "Mas" .. nombre
				if puede then -- dejarlo apretado sigue sumando: con muchos puntos, de uno en uno cansa
					b.InputBegan:Connect(function(i)
						if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
							seguir(nombre, i)
						end
					end)
				end
				b.Text = "+" -- no se ve: lo tapa su dibujo (para lectores de pantalla y las pruebas)
				b.TextTransparency = 1
				Kit.pieza(b, "Mas", 16, 10).ImageTransparency = if puede then 0 else 0.5
				if primera then
					Kit.cascada(b, i)
				end
			end
			return
		end

		-- Opciones de una casilla
		local volver = Kit.boton(f, "Piedra", 14, 14, 50, 44, function()
			elegir(nil)
		end)
		volver.Name = "Volver"
		Kit.pieza(volver, "Volver", 13, 9)
		local titulo, sub = "", ""
		type Opcion = { icono: string, modo: string?, nombre: string, texto: string, color: Color3?, marca: boolean, tocar: (() -> ())? }
		local opciones: { Opcion } = {}
		if e == "arma" or e == "poder" then
			titulo, sub = if e == "arma" then "Tu arma" else "Tu poder", if e == "arma" then "Toca otra para empuñarla" else "Se cambia en el Altar"
			for _, familia in Datos.mias(e) do
				local a = Datos.accion(familia)
				local suya = Botin.de(familia, Datos.reliquias[familia])
				local detalle = if e == "arma" then `{suya.nombre} · Nivel {num("Rel" .. familia)}`
					elseif a.monedas then `Unir: {a.monedas} monedas`
					elseif a.nota then a.nota
					else `{suya.nombre} · Nivel {num("Rel" .. familia)}`
				table.insert(opciones, {
					icono = familia, nombre = Botin.titulo(familia, Datos.reliquias[familia]), texto = detalle, color = suya.color, marca = Datos.esActual(familia),
					tocar = if not a.sirve then nil elseif e == "arma" then function()
						Remotos.Equipar:FireServer(familia)
					end else function()
						Remotos.Vincular:FireServer(familia)
					end,
				})
			end
			table.insert(opciones, { icono = "Fuerza", nombre = "Ver todas", texto = "Niveles, ataques y rework", marca = false, tocar = function()
				ctx.ir("Reliquias", e)
			end })
		elseif string.sub(e, 1, 4) == "runa" then
			local i = tonumber(string.sub(e, 5)) or 1
			local abiertos = Runas.lugares(num("Nivel"))
			titulo = `Runa · lugar {i}`
			if i > abiertos then
				sub = `Se abre en nivel {Config.RanurasRuna[i]}`
			else
				sub = "Toca una para ponértela aquí"
				for _, jefe in Config.OrdenJefes do
					local runa = Runas.Todas[jefe]
					if runa then
						local nivel, donde = num("Runa_" .. jefe), Datos.runaPuestaEn(jefe)
						table.insert(opciones, {
							icono = Iconos.runa(jefe), modo = if nivel > 0 then nil else "apagado", color = if nivel > 0 then runa.color else nil, marca = donde == i,
							nombre = if nivel > 0 then Runas.titulo(jefe, nivel) else runa.nombre,
							texto = if nivel == 0 then `La suelta: {Config.Enemigos[jefe].nombre}` elseif donde == i then "Puesta · toca para quitarla" elseif donde > 0 then `En el lugar {donde} · {Runas.texto(jefe, nivel)}` else Runas.texto(jefe, nivel),
							tocar = if nivel == 0 then nil else function()
								Remotos.Runa:FireServer(i, if donde == i then "" else jefe) -- la quitas, o viene aquí (si estaba en otro lugar, cambian)
							end,
						})
					end
				end
			end
		elseif string.sub(e, 1, 4) == "obj_" then
			local id = string.sub(e, 5)
			local o = Config.Objetos[id]
			local tengo = Datos.objetos(id)
			titulo, sub = o.nombre, o.texto
			table.insert(opciones, {
				icono = id, modo = if tengo > 0 then nil else "apagado", color = if tengo > 0 then o.color else nil, marca = false,
				nombre = if tengo > 0 then "Usar ahora" else "No llevas ninguno",
				texto = if tengo > 0 then `Llevas {tengo} de {Config.TopeObjetos}` else "Se compran en la Tienda o los sueltan los enemigos",
				tocar = if tengo > 0 then function()
					Remotos.UsarObjeto:FireServer(id)
					if id == "Amuleto" or id == "PiedraRegreso" then
						ctx.cerrar() -- lo que hacen se ve en el mundo
					end
				end else nil,
			})
		else
			local ip = Config.InfoPuestos[e]
			titulo, sub = ip.nombre, ip.texto .. " (todas dan lo mismo)"
			for _, tipo in Config.OrdenJefes do
				local info = Config.Enemigos[tipo]
				local tengo, puesta = Datos.equipo[e .. "|" .. tipo] == true, txt("Puesto_" .. e) == tipo
				local color = Habilidades.colorDe(info) or Kit.ORO
				table.insert(opciones, {
					icono = Iconos.equipo(ip.nombre, tipo), modo = if tengo then nil else "silueta", color = if tengo then color else nil, marca = puesta,
					nombre = Config.Equipo[tipo][e],
					texto = if puesta then "Puesto · toca para quitar" elseif tengo then "Toca para ponértelo" else `La suelta: {info.nombre}`,
					tocar = if tengo then function()
						Remotos.Ponerse:FireServer(e, if puesta then "" else tipo)
					end else nil,
				})
			end
		end
		Kit.texto(f, titulo, 72, 14, sw - 90, 24, 22, Kit.ORO)
		local largo = Kit.renglones(sub, sw - 90, 15) > 1 -- lo que hace un objeto ocupa dos o tres renglones
		local renglones = if largo then math.min(3, Kit.renglones(sub, sw - 90, 15)) else 1
		Kit.texto(f, sub, 72, 38, sw - 90, renglones * 18, 15, Kit.TENUE, nil, largo)
		local fila = 56
		local arriba = 46 + renglones * 18
		local lista = Kit.lista(f, 14, arriba, sw - 28, sh - arriba - 16, #opciones * fila)
		local primero: TextButton? = nil
		for i, o in opciones do
			local b = Kit.zona(lista, 0, (i - 1) * fila, sw - 38, fila - 4, o.tocar)
			b.Name = "Opcion" .. i
			Kit.pieza(b, "Hueco", 0, 0, sw - 38, fila - 4)
			if o.color then
				Kit.liso(b, 2, 4, 4, fila - 12, o.color)
			end
			Kit.icono(b, o.icono, 10, (fila - 4 - 32) / 2, 32, o.modo)
			Kit.texto(b, o.nombre, 48, 5, sw - 38 - 48 - (if o.marca then 34 else 6), 20, 19, if o.tocar or o.marca then Kit.BLANCO else Kit.TENUE)
			Kit.texto(b, o.texto, 48, 26, sw - 38 - 54, 18, 14, Kit.TENUE)
			if o.marca then
				Kit.pieza(b, "Palomita", sw - 38 - 30, 6)
			end
			Kit.cascada(b, i)
			primero = primero or b
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = primero or volver
		end
	end)
end

return Heroe
