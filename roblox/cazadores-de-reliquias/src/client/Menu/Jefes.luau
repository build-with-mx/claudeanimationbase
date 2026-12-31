--!strict
-- Pestaña Jefes: un álbum. Cada jefe con su retrato (en sombra si no lo has vencido), su nivel y dónde está; su runa con tu nivel y la
-- probabilidad de hoy; su cría; cómo se le gana; lo que suelta, con las probabilidades a la vista. La última tarjeta son los cofres.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Mascotas = require(Compartido:WaitForChild("Mascotas"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Idioma = require(script.Parent.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent.Parent:WaitForChild("Interfaz"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local num, pct = Datos.num, Datos.pct

local Jefes = {}
local elegido = Config.OrdenJefes[1] -- un jefe o "Cofres"

function Jefes.ayuda(): { string }
	local g = Config.Jefe.Grupo
	local salen: { string } = {} -- qué reliquias salen en cada categoría, juntando las que son iguales
	local anterior, primera = "", 1
	for r = 1, #Botin.Rarezas + 1 do
		local nombres = {}
		for _, familia in if r <= #Botin.Rarezas then Botin.salen(r) else {} do
			table.insert(nombres, Habilidades.Familias[familia].corto)
		end
		local esta = table.concat(nombres, ", ")
		if esta ~= anterior then
			if anterior ~= "" then
				table.insert(salen, `{if primera == 1 then "hasta " .. Botin.Rarezas[r - 1].nombre elseif primera == r - 1 then Botin.Rarezas[primera].nombre else `{Botin.Rarezas[primera].nombre} y {Botin.Rarezas[r - 1].nombre}`}: {anterior}`)
			end
			anterior, primera = esta, r
		end
	end
	local lineas = {
		"Los % son los que te tocan hoy peleando solo.",
		`Entre varios, cada quien sortea lo suyo y pesa su daño: el mejor de la ronda tiene suerte ×{g.Mejor}; los demás, de ×{g.Piso} a ×{g.Techo}.`,
		`Hay que quitarle al jefe al menos {Config.Jefe.DanoMinimoParaPremio * 100}% de su vida.`,
		"Si llegas con más nivel que un jefe, contra ti aguanta más y pega más fuerte, y te paga más. Se mide a cada quien: tu nivel no se los pone más difícil a tus amigos.",
		`Con cada amigo que pelea, el jefe aguanta {Config.Jefe.VidaPorJugadorExtra * 100}% más si tiene el nivel que pide, y menos mientras más le falte.`,
		`De runa, poder, equipo y reliquia salen a lo más {Config.Jefe.TopePremios} por victoria. Si no sale ninguno, te toca un objeto seguro (si ya no te caben, su precio en monedas).`,
		`Si le sacas más de {Config.Jefe.NivelDeMas} niveles a un jefe, tu suerte no pasa de ×1 y no cuentas como el mejor de la ronda.`,
		`Cada vez que un jefe no suelta su poder, esa probabilidad sube {Config.Jefe.SuertePorIntento}%. La de su runa sube lo que dice su ficha.`,
		`Primero sale la categoría y luego cuál reliquia es, entre las que llegan a ella (todas igual de seguido). {table.concat(salen, " · ")}.`,
		`La {Habilidades.Familias.Tiempo.nombre} sólo sale en los cofres infernales: es una de cada {math.floor(1 / Config.PartePropia + 0.5)} reliquias que dan.`,
		"El arma o el poder propio de un jefe sube los pasos que diga la categoría, aunque pasen de su tope: por ejemplo, Legendario +2.",
		"Si te sale una reliquia que ya tienes en mejor categoría, la tuya sube y conserva su nivel y sus ataques. Si es igual o peor, se vende sola.",
		`Un cofre del mapa no siempre trae reliquia. Si no trae, te deja el doble de monedas y la probabilidad del siguiente sube {Config.SubeCofre}%. Si ya era segura, será una que no tengas.`,
		`Cofre raro: {Config.EsenciaCofre.Raro * 100}% de una esencia. Cofre infernal: siempre una. Los cofres del mapa a veces dan también un objeto.`,
		`Los enemigos sueltan un objeto {Config.CaeObjeto * 100}% de las veces.`,
		"Los cofres se ganan jugando: nunca se venden por Robux.",
	}
	local suerte = Datos.suerte()
	if suerte > 1 then
		table.insert(lineas, 2, `Todos los % ya cuentan la suerte de tus runas (×{math.floor(suerte * 100 + 0.5) / 100}).`)
	end
	return lineas
end

local function colorDe(tipo: string): Color3
	local info = Config.Enemigos[tipo]
	return if info then Habilidades.colorDe(info) or Kit.ORO else Kit.ORO
end

function Jefes.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	if ctx.dato == "Cofres" or (type(ctx.dato) == "string" and Config.Enemigos[ctx.dato]) then
		elegido = ctx.dato
	end
	local anchoDer = math.clamp(math.floor(w * 0.46), 300, 372)
	local anchoIzq = w - anchoDer - 2

	-- ===== El álbum =====
	ctx.seccion(0, 0, anchoIzq, h, function()
		local t = { elegido }
		for _, tipo in Config.OrdenJefes do
			table.insert(t, if Datos.vencido(tipo) then "1" else "0")
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local tipos = table.clone(Config.OrdenJefes)
		table.insert(tipos, "Cofres")
		local columnas = math.max(3, math.floor((sw - 36 + 4) / 92))
		local paso = (sw - 36) / columnas
		local alto = math.max(132, math.floor((sh - 32) / 2) - 4)
		local lienzo = Kit.lista(f, 14, 14, sw - 28, sh - 28, math.ceil(#tipos / columnas) * (alto + 4) + 4)
		for k, tipo in tipos do
			local info = Config.Enemigos[tipo]
			local jefe = if info then info.jefe else nil
			local vencido = jefe == nil or Datos.vencido(tipo)
			local x, y = ((k - 1) % columnas) * paso + (paso - 88) / 2, 4 + ((k - 1) // columnas) * (alto + 4)
			local t = Kit.tarjeta(l, lienzo, x, y, 88, alto, if not vencido then nil elseif jefe then colorDe(tipo) else Kit.ORO, 0, function()
				elegido = tipo
				ctx.refrescar()
			end)
			t.boton.Name = "Tarjeta_" .. tipo
			Kit.icono(t.boton, if jefe then tipo else "Cofre", 12, 6, 64, if vencido then nil else "silueta")
			Kit.texto(t.boton, if info then info.nombre else "Cofres", 6, 72, 76, 32, 15, if vencido then Kit.BLANCO else Kit.TENUE, "centro", true)
			if jefe then
				Kit.arcade(t.boton, `Nv{jefe.nivel}`, 0, alto - 26, 88, 16, if vencido then Kit.ORO_CLARO else Kit.TENUE, "centro")
			end
			if tipo == elegido then
				Kit.pieza(t.boton, "Eleccion", -4, -4, 96, alto + 8, Kit.ORO)
			end
			Kit.cascada(t.boton, k)
		end
	end)

	-- ===== La ficha =====
	ctx.seccion(anchoIzq + 2, 0, anchoDer, h, function()
		local t = { elegido, tostring(Datos.suerte()), tostring(num("Secos")), tostring(num("Nivel")) }
		if Config.Enemigos[elegido] then
			table.insert(t, tostring(num("Runa_" .. elegido)) .. "." .. num("Faltas" .. elegido) .. "." .. num("Intentos" .. elegido) .. "." .. num("Vencido" .. elegido) .. "." .. tostring(Datos.porGanar(elegido)) .. "." .. Datos.runaPuestaEn(elegido))
			for _, p in Config.Puestos do
				table.insert(t, if Datos.equipo[p .. "|" .. elegido] then "1" else "0")
			end
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local ancho = sw - 36
		local suerte = Datos.suerte()
		local info = Config.Enemigos[elegido]
		local jefe = if info then info.jefe else nil
		local lienzo = Kit.lista(f, 14, 14, sw - 24, sh - 28, 10)
		local y = 2
		local function titulo(t: string)
			Kit.pieza(lienzo, "Linea", 0, y + 6, ancho, 10)
			y += 18
			Kit.texto(lienzo, t, 2, y, ancho, 18, 16, Kit.ORO)
			y += 21
		end
		-- Una fila: dibujo, qué es y, a la derecha, cuánto.
		local function fila(icono: string, nombre: string, valor: string, color: Color3?, modo: string?)
			local c = Kit.caja(lienzo, 0, y, ancho, 36)
			c.Name = "Fila"
			Kit.pieza(c, "Hueco", 0, 0, ancho, 36)
			Kit.icono(c, icono, 4, 2, 32, modo)
			Kit.texto(c, nombre, 42, 8, ancho - 42 - Kit.largo(valor) - 12, 20, 18, Kit.BLANCO)
			Kit.arcade(c, valor, ancho - Kit.largo(valor) - 8, 10, Kit.largo(valor), 16, color or Kit.ORO_CLARO, "der")
			y += 39
		end
		-- `minimo`: la categoría de la que no baja (lo que saldría menos cuenta como esa).
		local function tabla(nombreTabla: string, minimo: number?)
			local lista = Botin.conSuerte(nombreTabla, suerte)
			for i = 1, (minimo or 1) - 1 do
				lista[minimo :: number] += lista[i]
				lista[i] = 0
			end
			local col = ancho / 4
			local tam = math.clamp(math.floor((col - 31) / 3.1), 12, 16) -- que «0.005%» quepa en un renglón
			for i, p in lista do
				local x, yy = ((i - 1) % 4) * col, y + ((i - 1) // 4) * 36
				Kit.gema(lienzo, i, x, yy, 32)
				Kit.texto(lienzo, if p > 0 then pct(p) else "–", x + 30, yy + 7, col - 28, 18, tam, Botin.Rarezas[i].color).TextTruncate = Enum.TextTruncate.None
			end
			y += math.ceil(#lista / 4) * 36 + 2
		end
		if info and jefe then
			local fam, runa = Habilidades.Familias[jefe.poder], Runas.Todas[elegido]
			local reales, falta = Datos.reales(elegido)
			local nivel = num("Runa_" .. elegido)
			local vencido = Datos.vencido(elegido)
			Kit.icono(lienzo, elegido, 0, y, 64, if vencido then nil else "silueta")
			Kit.texto(lienzo, info.nombre, 70, y + 2, ancho - 72, 24, 21, colorDe(elegido))
			Kit.texto(lienzo, `Nivel {jefe.nivel} · {Kit.sinEmoji(jefe.zona.nombre)}`, 70, y + 26, ancho - 72, 18, 15, Kit.CLARO)
			Kit.pieza(lienzo, if vencido then "Palomita" else "Tache", 70, y + 46)
			Kit.texto(lienzo, if vencido then "Ya lo venciste" else "Aún no lo vences", 98, y + 46, ancho - 100, 18, 15, if vencido then Kit.VERDE else Kit.TENUE)
			local vuelve = Kit.texto(lienzo, "", 98, y + 46, ancho - 100, 18, 15, Kit.ORO_CLARO, "der") -- si alguien lo acaba de vencer
			vuelve.Name = "Vuelve"
			l.cada(function()
				local falta = Interfaz.vuelve(elegido)
				vuelve.Text = if falta then Idioma.di(`Vuelve en {Interfaz.reloj(falta)}`) else ""
			end)
			y += 68
			local pega = Config.crece(elegido, num("Nivel"), "dano")
			if pega >= 1.05 then -- le llevas nivel: que se sepa antes de entrar
				Kit.texto(lienzo, `Tu nivel lo hace más fuerte: aguanta ×{Datos.corto(Config.crece(elegido, num("Nivel"), "vida"))} y pega ×{Datos.corto(pega)}`, 2, y, ancho, 18, 15, Kit.ORO_CLARO).Name = "Crece"
				y += 21
			end
			local function trucos()
				titulo("Cómo se le gana")
				for _, t in Config.TrucosJefe[elegido] do
					local alto = if (utf8.len(Idioma.di(t)) or 0) * 4.4 > ancho - 20 then 38 else 20 -- cabe en un renglón, o en dos
					Kit.liso(lienzo, 4, y + 7, 6, 6, colorDe(elegido)).Name = "Truco"
					Kit.texto(lienzo, t, 18, y, ancho - 20, alto, 15, Kit.CLARO, nil, true)
					y += alto + 3
				end
			end
			if not vencido then
				trucos()
			end
			if runa then
				titulo("Su runa")
				local c = Kit.caja(lienzo, 0, y, ancho, 62)
				c.Name = "Fila"
				Kit.pieza(c, "Hueco", 0, 0, ancho, 62)
				Kit.icono(c, Iconos.runa(elegido), 4, 4, 32, if nivel > 0 then nil else "apagado")
				Kit.texto(c, if nivel > 0 then Runas.titulo(elegido, nivel) else runa.nombre, 42, 3, ancho - 140, 20, 18, if nivel > 0 then runa.color else Kit.BLANCO)
				Kit.arcade(c, if nivel < Runas.Maximo then pct(reales.runa) else "MAX", ancho - 104, 6, 96, 16, Kit.ORO_CLARO, "der")
				Kit.texto(c, (if nivel > 0 then "Ahora: " else "Con ella: ") .. Runas.texto(elegido, math.max(1, nivel)), 42, 23, ancho - 48, 17, 14, Kit.CLARO)
				Kit.texto(c, if nivel >= Runas.Maximo then "Está al máximo: ya no vuelve a salir"
					elseif nivel == 0 then `Cae {pct(runa.caeBase)} por victoria · si no sale, sube {pct(runa.sube)}`
					else `Al subir a {Runas.romano(nivel + 1)}: {Runas.texto(elegido, nivel + 1)}`, 42, 41, ancho - 48, 17, 14, Kit.TENUE)
				y += 65
				if nivel > 0 and nivel < Runas.Maximo then
					Kit.texto(lienzo, `Cae {pct(runa.caeBase)} por victoria · si no sale, sube {pct(runa.sube)}`, 2, y, ancho, 17, 14, Kit.TENUE)
					y += 19
				end
			end
			local cria = Mascotas.Todas[elegido]
			if cria then
				titulo("Su cría")
				local suya = Mascotas.nivel(num("Vencido" .. elegido))
				local c = Kit.zona(lienzo, 0, y, ancho, 48, function()
					ctx.ir("Mascotas", elegido)
				end)
				c.Name = "SuMascota"
				local valor = if suya > 0 then `Nv{suya}` else "SEGURA"
				Kit.pieza(c, "Hueco", 0, 0, ancho, 48)
				Kit.icono(c, cria.modelo, 4, 8, 32, if suya > 0 then nil else "silueta")
				Kit.texto(c, if suya > 0 then cria.nombre else "Se va contigo si lo vences", 42, 4, ancho - 42 - Kit.largo(valor) - 12, 20, 17, if suya > 0 then cria.color else Kit.BLANCO)
				Kit.arcade(c, valor, ancho - Kit.largo(valor) - 8, 7, Kit.largo(valor), 16, if suya > 0 then Kit.ORO_CLARO else Kit.VERDE, "der")
				Kit.texto(c, (if suya > 0 then "Te mejora: " else "Con ella: ") .. Mascotas.texto(elegido, math.max(1, suya)), 42, 26, ancho - 48, 17, 14, Kit.CLARO)
				y += 51
			end
			titulo("Lo que suelta (tu % de hoy)")
			fila(jefe.poder, if Config.Escondidas[jefe.poder] then "Ella misma" else fam.nombre, if Datos.porGanar(elegido) then "SEGURA" else pct(reales.poder), fam.color)
			fila("Cofre", "Una reliquia", pct(reales.reliquia))
			fila("Cabeza", "Una pieza de equipo", if falta then pct(reales.equipo) else "YA", if falta then nil else Kit.VERDE)
			fila("PocionVida", "Un objeto", pct(reales.objeto))
			fila("Esencia", "Esencias seguras", tostring(jefe.esencias), Kit.MORADO)
			Kit.texto(lienzo, `+{Config.Jefe.EsenciasDelMejor} esencia si eres el mejor de la ronda. También monedas y experiencia.`, 2, y, ancho, 34, 14, Kit.TENUE, nil, true)
			y += 36
			local secreta = Config.Escondidas[jefe.poder]
			if secreta and not Datos.reliquias[jefe.poder] then -- la primera vez llega con la categoría de un arma escondida, o mejor
				titulo(`Categoría de ella (la primera vez, mínimo {Botin.Rarezas[secreta.rareza].nombre})`)
				tabla(jefe.tabla, secreta.rareza)
				y += 6
			end
			titulo(if secreta and not Datos.reliquias[jefe.poder] then "Categoría de la reliquia" elseif secreta then "Categoría de ella y de la reliquia" elseif fam.tipo == "arma" then "Categoría de su arma y de la reliquia" else "Categoría de su poder y de la reliquia")
			tabla(jefe.tabla)
			if fam.tope < #Botin.Rarezas then
				Kit.texto(lienzo, `{fam.corto} llega a {Botin.Rarezas[fam.tope].nombre}: si sale algo más alto, son pasos de más (+1, +2…).`, 2, y, ancho, 34, 14, Kit.TENUE, nil, true)
				y += 36
			end
			if Config.Equipo[elegido] then
				titulo("Su equipo")
				for _, p in Config.Puestos do
					local tengo = Datos.equipo[p .. "|" .. elegido] == true
					Kit.pieza(lienzo, "Hueco", 0, y, ancho, 36)
					Kit.icono(lienzo, Iconos.equipo(Config.InfoPuestos[p].nombre, elegido), 4, y + 2, 32, if tengo then nil else "silueta")
					Kit.texto(lienzo, Config.Equipo[elegido][p], 42, y + 2, ancho - 80, 18, 16, if tengo then Kit.BLANCO else Kit.TENUE)
					Kit.texto(lienzo, Config.InfoPuestos[p].texto, 42, y + 18, ancho - 80, 16, 13, Kit.TENUE)
					Kit.pieza(lienzo, if tengo then "Palomita" else "Tache", ancho - 28, y + 9)
					y += 39
				end
			end
			if vencido then -- ya sabe ganarle: va al final
				trucos()
			end
		else
			Kit.icono(lienzo, "Cofre", 0, y, 64)
			Kit.texto(lienzo, "Cofres", 70, y + 6, ancho - 72, 24, 21, Kit.ORO)
			Kit.texto(lienzo, "Lo que trae cada uno (tu % de hoy)", 70, y + 30, ancho - 72, 18, 15, Kit.CLARO)
			y += 68
			Kit.texto(lienzo, `Con cada cofre del mapa sin reliquia, la probabilidad del siguiente sube {Config.SubeCofre}%.`, 2, y, ancho, 34, 14, Kit.TENUE, nil, true)
			y += 36
			for _, tipo in { "Comun", "Raro", "Infernal" } do
				local trae = Botin.trae(tipo, num("Secos"), suerte)
				titulo(Config.Cofres[tipo].nombre)
				fila("Cofre", "Una reliquia", if trae >= 100 then "SEGURA" else pct(trae))
				local propia = Config.Cofres[tipo].propia
				if propia then
					Kit.pieza(lienzo, "Hueco", 0, y, ancho, 40)
					Kit.icono(lienzo, propia, 4, y + 4, 32)
					Kit.texto(lienzo, `De cada {math.floor(1 / Config.PartePropia + 0.5)} reliquias que da, una es la {Habilidades.Familias[propia].nombre}: sólo sale aquí.`, 42, y + 2, ancho - 48, 36, 14, Kit.CLARO, nil, true)
					y += 43
				end
				Kit.texto(lienzo, "Y su categoría:", 2, y, ancho, 17, 14, Kit.TENUE)
				y += 19
				tabla(tipo)
			end
			Kit.texto(lienzo, "El cofre de la Tienda y el que regala el cazador siempre traen una.", 2, y + 4, ancho, 34, 14, Kit.TENUE, nil, true)
			y += 36
			Kit.texto(lienzo, "Los cofres se ganan jugando: nunca se venden por Robux.", 2, y + 4, ancho, 34, 14, Kit.TENUE, nil, true)
			y += 40
		end
		lienzo.CanvasSize = UDim2.fromOffset(0, Kit.px(y + 6))
	end)
end

return Jefes
