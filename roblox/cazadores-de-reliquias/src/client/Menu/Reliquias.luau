--!strict
-- Pestaña Reliquias: todas tus armas y poderes como tarjetas con el marco de su rareza (las que faltan, en silueta).
-- A la derecha, la ficha de la elegida: vista grande, nivel, sus 4 ataques y UN botón principal (equipar, unir en el altar o despertar).
-- Tocar un ataque abre su hoja: qué tan fuerte es hoy y cuánto sube cada atributo al despertarlo (antes » después).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local Vista3D = require(script.Parent:WaitForChild("Vista3D"))
local num = Datos.num

local yo = Players.LocalPlayer
local Reliquias = {}

local elegida: string? = nil -- la reliquia que enseña la ficha
local ataque: number? = nil -- el ataque con la hoja abierta
local desde: number? = nil -- el rework que tenía al apretar «Despertar»: cuando ya subió, la hoja enseña lo que ganó
local eraActual = "" -- la ficha pintada la última vez y si era la que llevabas
local GANA = Color3.fromRGB(140, 240, 150)

function Reliquias.olvidar()
	ataque, desde, eraActual = nil, nil, ""
end
-- ¿Se apretó «Despertar» y falta enseñar cuánto subió? (lo pregunta el menú al acabar la escena de la forja)
function Reliquias.esperaForja(): boolean
	return ataque ~= nil and desde ~= nil
end
function Reliquias.ayuda(): { string }
	return {
		"Llevas un arma y un poder a la vez.",
		"Cada uno sube de nivel SÓLO si lo usas: así pega más y abre sus ataques.",
		`Cada nivel da +{Config.Reliquia.DanoPorNivel * 100}% de daño.`,
		"Entre más rara es una reliquia, más fuerte pega y más niveles pide cada ataque (la tabla está en la Guía).",
		"Toca un ataque para ver qué tan fuerte es.",
		"Despertar (rework): en la forja del refugio despiertas UN ataque a la vez y le suben TODOS sus atributos.",
		`El poder se une a ti: sólo se cambia en el Altar del refugio. Cuesta {Config.Altar.Monedas} monedas y después el altar descansa {Config.Altar.Espera / 60} min.`,
		"Cada poder conserva su nivel aunque lo cambies.",
		"Si te sale una reliquia que ya tienes en mejor rareza, la tuya sube de rareza y conserva su nivel.",
	}
end

local function relacion(familia: string): string
	local f = Habilidades.Familias[familia]
	local a, b = f.fuerteContra, f.debilContra
	if not a or not b then
		return if f.tipo == "arma" then "Equilibrada: sin ventajas ni debilidades" else "Equilibrado: sin ventajas ni debilidades"
	end
	return `Fuerte contra {Habilidades.Familias[a].corto} · débil contra {Habilidades.Familias[b].corto}`
end
local function estrellas(padre: Instance, x: number, y: number, cuantas: number)
	for k = 1, cuantas do
		Kit.pieza(padre, "Estrella", x + (k - 1) * 18, y)
	end
end

function Reliquias.pintar(ctx: Kit.Ctx)
	local w, h = ctx.w, ctx.h
	local anchoDer = math.clamp(math.floor(w * 0.42), 270, 330)
	local anchoIzq = w - anchoDer - 2
	-- Con qué se abre: lo que pidieron (la forja, tu arma; el altar, tu poder) o lo que llevas en la mano.
	local dato = ctx.dato
	if type(dato) == "string" then
		local pedida = if dato == "arma" or dato == "poder" then (Datos.equipada(dato)) or Datos.mias(dato)[1] else dato
		if pedida and Habilidades.Familias[pedida] then
			elegida = pedida
		end
	end
	if not elegida or not Habilidades.Familias[elegida] then
		elegida = (Datos.equipada("arma")) or Datos.todas()[1]
	end

	local function firmaDe(familia: string): string
		return table.concat({
			familia, tostring(Datos.reliquias[familia] or 0), tostring(num("Rel" .. familia)), tostring(num("RelExp" .. familia)), tostring(num("Abre" .. familia)),
			tostring(yo:GetAttribute("Rework" .. familia) or 0), tostring(Datos.esActual(familia)),
		}, ".")
	end

	-- ===== Izquierda: las tarjetas, o la hoja del ataque abierto =====
	ctx.seccion(0, 0, anchoIzq, h, function()
		local e, i = elegida, ataque
		if e and i and Datos.reliquias[e] then
			return table.concat({ "hoja", firmaDe(e), tostring(i), tostring(desde or -1), tostring(num("AtrArma")), tostring(num("AtrPoder")), tostring(num("Nivel")), Datos.txt("Ranura1"), Datos.txt("Ranura2"), Datos.txt("Ranura3") }, "|")
		end
		local t = { "lista", e or "" }
		for _, familia in Habilidades.Orden do
			table.insert(t, table.concat({ tostring(Datos.reliquias[familia] or 0), tostring(num("Rel" .. familia)), tostring(Datos.esActual(familia)), tostring(math.floor(10 * num("RelExp" .. familia) / math.max(1, num("RelPide" .. familia)))) }, "."))
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local e, i = elegida, ataque
		if e and i and Datos.reliquias[e] then
			-- ----- Hoja de un ataque -----
			local fam = Habilidades.Familias[e]
			local hab = fam.habilidades[i]
			local rework = Datos.rework(e, i)
			local listo = desde ~= nil and rework > desde -- acaba de despertar
			local sig = Config.Reliquia.Rework[rework + 1]
			-- qué se compara: lo de antes con lo que ganó, lo de hoy con lo que viene o, ya al máximo, lo normal con lo suyo
			local a = if listo and desde then desde elseif sig then rework else 0
			local b = if listo then rework elseif sig then rework + 1 else rework
			local paso = Config.Reliquia.Rework[b]
			f = Kit.caja(f, 0, 12, sw, sh - 12) -- debajo de la placa del título
			sh -= 12
			local volver = Kit.boton(f, "Piedra", 16, 16, 50, 46, function()
				ataque, desde = nil, nil
				ctx.refrescar()
			end)
			volver.Name = "Volver"
			Kit.pieza(volver, "Volver", 13, 9)
			Kit.icono(f, if i == 1 then e else e .. i, 72, 6, 64)
			Kit.texto(f, hab.nombre, 140, 14, sw - 160 - rework * 18, 24, 22, fam.color)
			estrellas(f, math.min(sw - 20 - rework * 18, 146 + (utf8.len(hab.nombre) or 10) * 9.5), 16, rework)
			local arriba = Kit.texto(f, if listo then `¡Despertó! Así subió con el {paso.nombre}` elseif sig and paso then `Con el {paso.nombre} sube todo` elseif paso then "Despierto al máximo: así subió" else "",
				140, 40, sw - 156, 18, 16, if listo then GANA else Kit.TENUE)
			if listo then
				Kit.destello(f, fam.color)
				Kit.sonido("angel", 1.3)
				arriba.TextColor3 = GANA
			end
			local antes, luego = Datos.ataque(e, i, a), Datos.ataque(e, i, b)
			local columnas = if sw >= 400 then 2 else 1
			local ancho = (sw - 32 - (columnas - 1) * 6) / columnas
			local filas = math.ceil(#antes / columnas)
			local alto = math.min(50, math.floor((sh - 70 - 16 - 40) / filas))
			for k, q in antes do
				local z = luego[k]
				local x, y = 16 + ((k - 1) % columnas) * (ancho + 6), 72 + ((k - 1) // columnas) * alto
				local c = Kit.caja(f, x, y, ancho, alto - 4)
				Kit.pieza(c, "Hueco", 0, 0, ancho, alto - 4)
				Kit.icono(c, q.icono, 6, (alto - 4 - 32) / 2, 32)
				Kit.texto(c, q.nombre, 44, 3, 110, 16, 14, Kit.TENUE)
				local mitad = (alto - 4) / 2
				Kit.texto(c, q.texto, 44, mitad - 2, 64, 22, 20, Kit.BLANCO)
				if z.texto ~= q.texto then
					Kit.pieza(c, "Sigue", 44 + 58, mitad + 1)
					Kit.texto(c, z.texto, 44 + 86, mitad - 2, 70, 22, 20, GANA)
					local cambio = math.floor((z.valor / q.valor - 1) * 100 + 0.5)
					Kit.texto(c, `{if cambio > 0 then "+" else ""}{cambio}%`, ancho - 62, 3, 56, 16, 15, GANA, "der")
				end
				Kit.cascada(c, k)
			end
			if paso then
				local y = 72 + filas * alto + 2
				Kit.pieza(f, "Estrella", 18, y + 1)
				Kit.texto(f, `Además: {paso.texto}.`, 40, y, sw - 58, 34, 16, Kit.ORO, nil, true)
			end
			return
		end
		-- ----- Las tarjetas -----
		local lista = Datos.todas()
		local columnas = math.max(3, math.floor((sw - 28 - 8 + 4) / 92))
		local paso = (sw - 28 - 8) / columnas
		local lienzo = Kit.lista(f, 14, 14, sw - 28, sh - 28, math.ceil(#lista / columnas) * 112 + 4)
		for k, familia in lista do
			local fam, rareza = Habilidades.Familias[familia], Datos.reliquias[familia]
			local x, y = ((k - 1) % columnas) * paso + (paso - 88) / 2, 4 + ((k - 1) // columnas) * 112
			local t = Kit.tarjeta(l, lienzo, x, y, 88, 108, Kit.colorRareza(rareza), rareza or 0, function()
				elegida, ataque, desde = familia, nil, nil
				ctx.refrescar()
			end)
			t.boton.Name = "Tarjeta_" .. familia
			Kit.icono(t.boton, familia, 12, 4, 64, if rareza then nil else "silueta")
			if rareza then
				Kit.gema(t.boton, rareza, 56, 0, 32)
				Kit.arcade(t.boton, `Nv{num("Rel" .. familia)}`, 0, 70, 88, 16, Kit.BLANCO, "centro")
				local pide = num("RelPide" .. familia)
				Kit.barra(t.boton, 10, 90, 68, 8, fam.color, if pide > 0 then num("RelExp" .. familia) / pide else 1)
				if Datos.esActual(familia) then
					Kit.pieza(t.boton, "Palomita", 6, 6)
				end
			else
				Kit.pieza(t.boton, "Duda", 35, 76, nil, nil, Kit.APAGADO)
			end
			if familia == elegida then
				Kit.pieza(t.boton, "Eleccion", -4, -4, 96, 116, Kit.ORO)
			end
			Kit.cascada(t.boton, k)
		end
	end)

	-- ===== Derecha: la ficha de la elegida =====
	ctx.seccion(anchoIzq + 2, 0, anchoDer, h, function()
		local e = elegida or ""
		local a = Datos.accion(e)
		local t = { firmaDe(e), tostring(ataque or 0), tostring(desde or -1), a.texto, tostring(a.monedas or 0) }
		local i = ataque
		if i then
			table.insert(t, Datos.faltaParaDespertar(e, i) or "ya")
		end
		for k = 1, 4 do -- ¿cuáles ya se pueden despertar?
			table.insert(t, if Datos.reliquias[e] and Datos.faltaParaDespertar(e, k) == nil then "1" else "0")
		end
		return table.concat(t, "|")
	end, function(f, l, sw, sh)
		Kit.pieza(f, "Losa", 0, 0, sw, sh)
		local e = elegida
		if not e then
			return
		end
		local fam, rareza = Habilidades.Familias[e], Datos.reliquias[e]
		local r = if rareza then Botin.Rarezas[rareza] else nil
		local nivel = num("Rel" .. e)
		-- la vista grande
		local altoVista = 80 + math.max(0, sh - 317)
		Kit.pieza(f, "Hueco", 16, 16, sw - 32, altoVista)
		local luz = Kit.pieza(f, "Halo", sw / 2 - 48, 16 + altoVista / 2 - 48, nil, nil, if r then r.color else Kit.APAGADO)
		luz.ImageTransparency = 0.4
		if eraActual == e .. "0" and Datos.esActual(e) then -- la acabas de equipar o de unir
			Kit.destello(f, fam.color)
			Kit.sonido(if fam.tipo == "arma" then "acero" else "magia")
		end
		eraActual = e .. (if Datos.esActual(e) then "1" else "0")
		local vista = if rareza and fam.tipo == "arma" then Vista3D.reliquia(l, f, 18, 18, sw - 36, altoVista - 4, e, rareza, Config.despertar(yo:GetAttribute("Rework" .. e))) else nil
		if not vista then
			Kit.icono(f, e, sw / 2 - 32, 16 + altoVista / 2 - 32, 64, if rareza then nil else "silueta")
		end
		if rareza then
			Kit.gema(f, rareza, 20, 18, 32)
			Kit.arcade(f, `Nv {nivel}`, sw - 124, 24, 100, 16, Kit.ORO_CLARO, "der")
		end
		local y = 16 + altoVista + 4
		Kit.texto(f, fam.nombre, 18, y, sw - 36, 24, 22, if rareza then fam.color else Kit.TENUE)
		Kit.texto(f, if r then r.nombre .. (if r.dano > 1 then ` · +{math.floor((r.dano - 1) * 100 + 0.5)}% de daño` else "") else Datos.deDonde(e), 18, y + 23, sw - 36, 17, 15, if r then r.color else Kit.CLARO)
		if rareza then
			local lleva, pide = num("RelExp" .. e), num("RelPide" .. e)
			Kit.barra(f, 18, y + 44, sw - 36, 10, fam.color, if pide > 0 then lleva / pide else 1)
			local suma = math.floor(Config.danoNivel(nivel) * 100 + 0.5)
			Kit.texto(f, (if pide > 0 then `{lleva} / {pide} para el nivel {nivel + 1}` else "Nivel máximo") .. (if suma > 0 then ` · su nivel suma +{suma}%` else ""), 18, y + 55, sw - 36, 15, 13, Kit.TENUE)
		else
			Kit.texto(f, relacion(e), 18, y + 44, sw - 36, 17, 14, Kit.TENUE)
		end
		-- sus 4 ataques
		local ya = y + 72
		local ancho = (sw - 32 - 9) / 4
		for i, hab in fam.habilidades do
			local abierto = rareza ~= nil and i <= num("Abre" .. e)
			local rework = Datos.rework(e, i)
			local puede = rareza ~= nil and Config.Reliquia.Rework[rework + 1] ~= nil and Datos.faltaParaDespertar(e, i) == nil
			local b = Kit.zona(f, 16 + (i - 1) * (ancho + 3), ya, ancho, 52, if rareza then function()
				if ataque ~= i then
					desde = nil
				end
				ataque = if ataque == i then nil else i
				ctx.refrescar()
			end else nil)
			b.Name = "Ataque" .. i
			Kit.pieza(b, "Hueco", 0, 0, ancho, 52)
			if puede then
				Kit.pieza(b, "TarjetaFilo", 0, 0, ancho, 52, Kit.ORO)
			end
			Kit.icono(b, if i == 1 then e else e .. i, (ancho - 32) / 2, 2, 32, if abierto then nil else "apagado")
			if not abierto then
				Kit.icono(b, "Candado", ancho - 34, 0, 32)
				if rareza then
					Kit.texto(b, `Nv {Config.nivelQuePide(rareza, i, 0)}`, 0, 34, ancho, 16, 14, Kit.TENUE, "centro")
				end
			elseif rework > 0 then
				estrellas(b, (ancho - rework * 18) / 2 + 1, 33, rework)
			elseif puede then
				Kit.pieza(b, "Arriba", (ancho - 20) / 2, 33)
			end
			if ataque == i then
				Kit.pieza(b, "Eleccion", -3, -3, ancho + 6, 58, Kit.ORO)
			end
		end
		-- el botón principal (y arriba de él, lo que cuesta o lo que falta)
		local by = sh - 16 - 50
		local i = ataque
		local function nota(t: string, color: Color3?)
			Kit.texto(f, t, 18, by - 21, sw - 36, 18, 15, color or Kit.TENUE, "centro")
		end
		if rareza and i then
			local rework = Datos.rework(e, i)
			local sig = Config.Reliquia.Rework[rework + 1]
			local listo = desde ~= nil and rework > desde
			if listo and sig then
				local b = Kit.boton(f, "Piedra", 16, by, sw - 32, 50, function()
					desde = nil
					ctx.refrescar()
				end)
				b.Name = "Principal"
				Kit.rotuloChico(b, `Ver lo que da el {sig.nombre}`, 20)
			elseif not sig then
				local b = Kit.boton(f, "Apagado", 16, by, sw - 32, 50)
				b.Name = "Principal"
				Kit.rotuloChico(b, "Despierto al máximo", 20, Kit.ORO)
			else
				local falta = Datos.faltaParaDespertar(e, i)
				local b = Kit.boton(f, if falta then "Apagado" else "Oro", 16, by, sw - 32, 50, function()
					desde = rework
					Remotos.Mejorar:FireServer(e, i)
				end)
				b.Name = "Principal"
				Kit.rotulo(b, "DESPERTAR", if falta then Kit.CLARO else Kit.TINTA)
				if falta then
					nota(falta, Kit.ROJO)
				else
					Kit.texto(f, sig.nombre .. ":", 18, by - 22, 90, 18, 16, Kit.ORO)
					Kit.precio(f, 100, by - 21, sw - 118, sig.monedas, sig.esencias, Kit.ORO)
				end
			end
		else
			local a = Datos.accion(e)
			local b = Kit.boton(f, a.estilo, 16, by, sw - 32, 50, if a.sirve then function()
				if fam.tipo == "arma" then
					Remotos.Equipar:FireServer(e)
				else
					Remotos.Vincular:FireServer(e)
				end
			end else nil)
			b.Name = "Principal"
			Kit.rotulo(b, a.texto, if a.estilo == "Oro" then Kit.TINTA else Kit.BLANCO)
			if a.monedas then
				Kit.texto(f, "Cuesta:", 18, by - 22, 60, 18, 16, Kit.TENUE)
				Kit.precio(f, 70, by - 21, sw - 88, a.monedas, nil, Kit.ORO)
			elseif a.nota and rareza then
				nota(a.nota)
			elseif rareza then
				nota(relacion(e))
			end
		end
	end)
end

return Reliquias
