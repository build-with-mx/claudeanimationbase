--!strict
-- Pestaña Pruebas: ver cualquier cosa sin jugar horas. Sólo le sale a quien hizo el juego (y a cualquiera dentro de Studio); aunque
-- alguien más mandara estos pedidos, el servidor no le hace caso.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local num = Datos.num

local yo = Players.LocalPlayer
local Pruebas = {}
local PRESTA = "Préstale nivel a alguien de tu partida. Al salir del juego regresa a lo suyo:"
local prueba = { familia = "Fuego", rareza = Botin.FINAL, nivel = 50, rework = 2 }

function Pruebas.ayuda(): { string }
	if yo:GetAttribute("Prestado") then
		return { "Tu partida de verdad está guardada aparte: nada de lo que hagas con nivel prestado la cambia." }
	end
	return {
		"Esta pestaña sólo te sale a ti, que hiciste el juego.",
		"Mientras pruebas, tu partida normal está guardada aparte: nada de lo que hagas aquí la cambia.",
		"«Volver a mi partida» te regresa a ella tal como estaba. Cuando quieras probar otra vez, vuelve a esta pestaña.",
		"Puedes prestarle nivel a alguien que esté jugando contigo, para probar algo juntos. Lo que gane así no se queda, y no puede pelear con quien no lo tiene.",
		"Con todo al máximo los jefes caen muy rápido. Para sentir qué tan difíciles son, juega en tu partida normal.",
	}
end

local function pedir(accion: string, ...: any)
	Remotos.Probar:FireServer(accion, ...)
end

-- Lo que ve alguien a quien le prestaron nivel: de quién es la idea y cómo regresar.
local function pintarPrestado(ctx: Kit.Ctx)
	ctx.seccion(0, 0, ctx.w, ctx.h, function()
		return tostring(yo:GetAttribute("Prestado"))
	end, function(f, _, w, h)
		Kit.pieza(f, "Losa", 0, 0, w, h)
		local ancho = math.min(w - 48, 560)
		local x = (w - ancho) / 2
		local dice = "Úsalo para probar armas, poderes y jefes. Lo que ganes así no se queda: tu partida de verdad está guardada, tal como estaba, y regresas a ella al salir del juego o con este botón."
		local n = Kit.renglones(dice, ancho, 18)
		local y = math.max(24, (h - 64 - 34 - n * 20 - 70) / 2)
		Kit.icono(f, "Nivel", (w - 64) / 2, y, 64)
		Kit.titulo(f, `Nivel {yo:GetAttribute("Prestado")} prestado`, 0, y + 72, w, Kit.ORO)
		Kit.texto(f, dice, x, y + 100, ancho, n * 20, 18, Kit.CLARO, "centro", true)
		local b = Kit.boton(f, "Oro", (w - 260) / 2, y + 112 + n * 20, 260, 50, function()
			pedir("devolver")
			ctx.cerrar()
		end)
		b.Name = "Devolver"
		Kit.rotuloChico(b, "Volver a mi partida", 19, Kit.TINTA)
	end)
end

function Pruebas.pintar(ctx: Kit.Ctx)
	if yo:GetAttribute("Prestado") and not yo:GetAttribute("Prueba") then
		pintarPrestado(ctx)
		return
	end
	local function otros(): { Player }
		local r = {}
		for _, j in Players:GetPlayers() do
			if j ~= yo then
				table.insert(r, j)
			end
		end
		table.sort(r, function(a: Player, b: Player)
			return a.UserId < b.UserId
		end)
		return r
	end
	local revisa, baja = 0, 0
	ctx.l.cada(function(_, ahora)
		if ahora > revisa then -- alguien llegó, se fue o ya trae otro nivel
			revisa = ahora + 0.5
			ctx.refrescar()
		end
	end)
	ctx.seccion(0, 0, ctx.w, ctx.h, function()
		local t = { prueba.familia, tostring(prueba.rareza), tostring(prueba.nivel), tostring(prueba.rework), tostring(yo:GetAttribute("Inmortal") == true) }
		table.insert(t, `{yo:GetAttribute("Prueba")} {yo:GetAttribute("Arma")} {yo:GetAttribute("Poder")}`)
		for _, jefe in Config.OrdenJefes do
			table.insert(t, tostring(num("Runa_" .. jefe)))
		end
		for _, j in otros() do
			table.insert(t, `{j.UserId} {j:GetAttribute("Nivel")} {j:GetAttribute("Prestado")}`)
		end
		return table.concat(t, "|")
	end, function(f, _, w, h)
		Kit.pieza(f, "Losa", 0, 0, w, h)
		local ancho = w - 46
		local lienzo = Kit.lista(f, 16, 16, w - 26, h - 32, 10)
		local y = 0
		local function titulo(t: string)
			Kit.texto(lienzo, t, 0, y, ancho, 20, 17, Kit.ORO)
			y += 24
		end
		-- Una cuadrícula de botones; cada uno: { texto, estilo, qué hace, nombre si no es el texto }.
		local function rejilla(columnas: number, celdas: { { any } })
			local paso = (ancho + 4) / columnas
			for i, c in celdas do
				local b = Kit.boton(lienzo, c[2], ((i - 1) % columnas) * paso, y + ((i - 1) // columnas) * 50, paso - 4, 46, c[3])
				b.Name = c[4] or c[1]
				Kit.rotuloChico(b, c[1], if columnas >= 7 then 14 else 16, if c[2] == "Oro" then Kit.TINTA else nil)
			end
			y += math.ceil(#celdas / columnas) * 50 + 6
		end
		local function elegir(campo: string, valor: any): () -> ()
			return function()
				(prueba :: any)[campo] = valor
				ctx.refrescar()
			end
		end
		local celdas: { { any } } = {}
		local modo = yo:GetAttribute("Prueba")
		local probando = modo == "todo" or modo == "libre"
		titulo(if probando then "Estás probando: tu partida normal te espera guardada aparte." else "Ésta es tu partida normal. Si pruebas algo, se guarda aparte.")
		table.insert(celdas, { if modo == "todo" then "Otra vez todo al máximo" else "Dame TODO al máximo", "Oro", function()
			pedir("todo")
			ctx.cerrar()
		end })
		if probando then
			table.insert(celdas, { "Volver a mi partida", "Rojo", function()
				pedir("volver")
				ctx.cerrar()
			end })
		end
		rejilla(2, celdas)
		local gente = otros()
		if #gente > 0 then
			titulo(PRESTA)
			for _, j in gente do
				local trae, nivel = j:GetAttribute("Prestado"), j:GetAttribute("Nivel")
				Kit.pieza(lienzo, "Hueco", 0, y, ancho, 48)
				local xb = ancho - 4 - #Config.Prestamos * 62 - 92
				local quien = Kit.texto(lienzo, "", 12, y + 4, xb - 20, 21, 19, Kit.BLANCO)
				quien.Name, quien.Text = "Nombre", j.DisplayName -- su nombre, tal cual
				Kit.texto(lienzo, if trae then `Nivel {trae} prestado` else `Nivel {nivel or 1}`, 12, y + 26, xb - 20, 16, 15, if trae then Kit.ORO else Kit.CLARO)
				for i, n in Config.Prestamos do
					local b = Kit.boton(lienzo, if trae == n then "Verde" else "Piedra", xb + (i - 1) * 62, y + 1, 58, 46, function()
						pedir("prestar", j.UserId, n)
					end)
					b.Name = `Prestar_{j.UserId}_{n}`
					Kit.rotulo(b, tostring(n))
				end
				local quita = Kit.boton(lienzo, if trae then "Rojo" else "Apagado", ancho - 4 - 88, y + 1, 88, 46, if trae then function()
					pedir("quitar", j.UserId)
				end else nil)
				quita.Name = "Quitar_" .. j.UserId
				Kit.rotuloChico(quita, "Quitar", 16)
				y += 52
			end
			y += 6
		end
		local paso = (ancho + 4) / 7
		for _, tipo in { "arma", "poder" } do
			titulo(if tipo == "arma" then "1. ARMAS: toca una y sal a probarla" else "PODERES: toca uno y sal a probarlo (aquí no hace falta el altar)")
			local i = 0
			for _, familia in Habilidades.Orden do
				if Habilidades.Familias[familia].tipo ~= tipo then
					continue
				end
				local mia = Datos.reliquias[familia] ~= nil
				local b = Kit.boton(lienzo, if Datos.equipada(tipo) == familia then "Verde" else "Piedra", (i % 7) * paso, y + (i // 7) * 90, paso - 4, 86, if mia then function()
					pedir("lleva", familia)
					ctx.cerrar()
				end else nil)
				b.Name = "Lleva_" .. familia
				Kit.icono(b, familia, (paso - 4 - 64) / 2, 1, 64, if mia then nil else "silueta")
				Kit.texto(b, Habilidades.Familias[familia].corto, 0, 62, paso - 4, 17, 15, Kit.BLANCO, "centro")
				i += 1
			end
			y += math.ceil(i / 7) * 90 + 6
		end
		titulo("2. Viaja al instante:")
		celdas = {}
		for _, lugar in {
			{ "Refugio", "Refugio" }, { "Altar", "Altar" }, { "Ruinas", "Ruinas" }, { "Roja", "Zona roja" }, { "JefePiedra", "Guardián" },
			{ "JefeAlba", "Alba viva" }, { "JefeFaraon", "Faraón" }, { "JefeAutomata", "Autómata" }, { "JefeGuerra", "Guerra" }, { "JefeFenix", "Fénix" }, { "JefeLeviatan", "Leviatán" }, { "JefeDragon", "Dragón" }, { "JefeDios", "Dios" },
			{ "Alba", "Hoja del Alba" }, { "Arco", "Arco de Ra" }, { "Guadana", "Guadaña" }, { "Punos", "Puños" }, { "Tridente", "Tridente" }, { "Elevador", "Elevador" }, { "Pluma", "Pluma Eterna" }, { "Marea", "Barco encallado" }, { "Campana", "Campanario" }, { "Sellos", "Ocho Sellos" },
		} do
			table.insert(celdas, { lugar[2], "Piedra", function()
				pedir("ir", lugar[1])
				ctx.cerrar()
			end })
		end
		rejilla(5, celdas)
		titulo("3. Más ayudas:")
		local inmortal = yo:GetAttribute("Inmortal") == true
		celdas = {}
		for _, a in {
			{ "nivel", "Nivel 50 y todos los puntos" }, { "monedas", "+5000 monedas y +20 esencias" }, { "objetos", "5 objetos de cada uno" },
			{ "equipo", "Todo el equipo de jefes" }, { "escondidas", "Preparar armas escondidas" }, { "altar", "Altar sin espera" },
			{ "cofres", "Rellenar los cofres" }, { "jefes", "Que vuelvan los jefes" }, { "mitad", "Jefe a media vida" }, { "victoria", "Ver una victoria PvP" },
			{ "inmortal", if inmortal then "No puedo morir: sí" else "No puedo morir: no" }, { "cero", "Empezar de cero" },
		} do
			table.insert(celdas, { a[2], if a[1] == "inmortal" and inmortal then "Verde" elseif a[1] == "cero" then "Rojo" else "Piedra", function()
				pedir(a[1])
				if a[1] == "victoria" or a[1] == "cero" or a[1] == "mitad" then
					ctx.cerrar()
				end
			end })
		end
		rejilla(3, celdas)
		local fam = Habilidades.Familias[prueba.familia]
		titulo("4. Una reliquia a la medida (más débil, de otra categoría, sin despertar):")
		celdas = {}
		for _, familia in Habilidades.Orden do
			table.insert(celdas, { Habilidades.Familias[familia].corto, if familia == prueba.familia then "Verde" else "Piedra", elegir("familia", familia), "Medida_" .. familia })
		end
		rejilla(7, celdas)
		celdas = {}
		for i = 1, Botin.FINAL do
			table.insert(celdas, { `{i}. {Botin.de(prueba.familia, i).nombre}`, if i == prueba.rareza then "Verde" else "Piedra", elegir("rareza", i), "Paso_" .. i })
		end
		rejilla(5, celdas)
		celdas = {}
		for _, nivel in { 1, 10, 20, 30, 50 } do
			table.insert(celdas, { `Nivel {nivel}`, if nivel == prueba.nivel then "Verde" else "Piedra", elegir("nivel", nivel) })
		end
		for i, t in { "Sin rework", "Rework I", "Rework II" } do
			table.insert(celdas, { t, if i - 1 == prueba.rework then "Verde" else "Piedra", elegir("rework", i - 1) })
		end
		rejilla(8, celdas)
		local despiertos = { 0, 0 }
		for i = 1, 4 do
			for r = 1, prueba.rework do
				despiertos[r] += if prueba.nivel >= Config.nivelQuePide(prueba.rareza, i, r) then 1 else 0
			end
		end
		Kit.texto(lienzo, `Con ese nivel abre {Config.ataquesAbiertos(prueba.rareza, prueba.nivel)} de 4 ataques; Rework I en {despiertos[1]} y Rework II en {despiertos[2]}.`, 0, y, ancho, 18, 15, Kit.CLARO)
		y += 24
		rejilla(2, {
			{ `Dame {fam.corto} así`, "Oro", function()
				pedir("reliquia", prueba.familia, prueba.rareza, prueba.nivel, prueba.rework)
				ctx.cerrar()
			end },
			{ `Ver cómo mueres con {fam.corto}`, "Rojo", function()
				pedir("muerte", prueba.familia)
				ctx.cerrar()
			end },
		})
		titulo("5. Runas de jefe (cada toque sube un nivel):")
		celdas = {}
		for _, jefe in Config.OrdenJefes do
			local runa = Runas.Todas[jefe]
			if runa then
				local nivel = num("Runa_" .. jefe)
				table.insert(celdas, { if nivel > 0 then `{runa.nombre} {Runas.romano(nivel)}` else runa.nombre, "Piedra", function()
					pedir("runa", jefe)
				end })
			end
		end
		table.insert(celdas, { "Quitar mis runas", "Rojo", function()
			pedir("sinRunas")
		end })
		rejilla(3, celdas)
		lienzo.CanvasSize = UDim2.fromOffset(0, Kit.px(y + 6))
		lienzo.CanvasPosition = Vector2.new(0, baja) -- si se repinta, se queda donde ibas
		lienzo:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			baja = lienzo.CanvasPosition.Y
		end)
	end)
end

return Pruebas
