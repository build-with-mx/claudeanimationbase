--!strict
-- Pestaña Guía: cómo se pelea, la tabla de rarezas y todo lo que existe con sus ataques. Es el libro de consulta: aquí sí hay texto.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Mascotas = require(Compartido:WaitForChild("Mascotas"))
local Novedades = require(Compartido:WaitForChild("Novedades"))
local Idioma = require(script.Parent.Parent:WaitForChild("Idioma"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Datos = require(script.Parent:WaitForChild("Datos"))
local num = Datos.num

local Guia = {}

function Guia.ayuda(): { string }
	return {
		"Aquí está todo explicado con calma.",
		"Desliza hacia abajo para ver la tabla de rarezas y todos los ataques.",
	}
end

function Guia.pintar(ctx: Kit.Ctx)
	ctx.seccion(0, 0, ctx.w, ctx.h, function()
		local t = {}
		for _, familia in Habilidades.Orden do
			table.insert(t, tostring(Datos.reliquias[familia] or 0) .. "." .. num("Abre" .. familia))
		end
		return table.concat(t, "|")
	end, function(f, _, w, h)
		Kit.pieza(f, "Losa", 0, 0, w, h)
		local ancho = w - 44
		local lienzo = Kit.lista(f, 16, 16, w - 26, h - 32, 10)
		local y = 8
		local function titulo(t: string)
			y += 4
			Kit.texto(lienzo, t, 0, y, ancho, 22, 20, Kit.ORO)
			Kit.pieza(lienzo, "Linea", 0, y + 23, ancho, 10)
			y += 36
		end
		local function parrafo(icono: string?, t: string, color: Color3?)
			local x = if icono then 38 else 0
			local n = Kit.renglones(t, ancho - x, 17)
			if icono then
				Kit.icono(lienzo, icono, 0, y + math.max(0, (n * 18 - 32) / 2) - 2, 32)
			end
			Kit.texto(lienzo, t, x, y, ancho - x, n * 18, 17, color or Kit.CLARO, nil, true)
			y += math.max(n * 18, if icono then 30 else 0) + 7
		end
		titulo("Lo nuevo")
		for i = #Novedades, math.max(1, #Novedades - 1), -1 do -- las dos últimas actualizaciones
			for _, x in Novedades[i] do
				local n = Kit.renglones(x.texto, ancho - 38, 17)
				Kit.icono(lienzo, x.icono, 0, y + (n * 18 - 12) / 2, 32)
				Kit.texto(lienzo, x.titulo, 38, y, ancho - 38, 20, 18, Kit.BLANCO)
				Kit.texto(lienzo, x.texto, 38, y + 20, ancho - 38, n * 18, 17, Kit.CLARO, nil, true)
				y += 20 + n * 18 + 9
			end
		end
		titulo("A dónde ir")
		parrafo("Mision", "¿No sabes qué sigue? Habla con el viejo cazador, en la plaza del refugio: te da misiones y te paga al terminarlas. En el menú, en Misiones, GUÍAME te lleva.")
		parrafo("Secretos", "En Mapa está el mundo entero, con el nivel de cada lugar. Toca uno y luego GUÍAME: sigue las flechas de luz del piso.")
		parrafo("Pelea", "Para practicar, el patio del refugio: pégale a los muñecos y el tablero te dice cuánto daño haces por segundo. No dan experiencia.")
		parrafo("Amigos", "¿Quieres jugar con alguien más? En el menú, en Misiones, INVITAR AMIGOS abre la ventana de Roblox para mandarle el aviso.")
		titulo("Cómo se pelea")
		parrafo("Fuerza", "Toca la pantalla (clic en PC, R2 con mando) para dar tu golpe básico; déjala presionada para seguir golpeando.")
		parrafo("Poder", "Los 3 botones son las habilidades de lo que llevas en la mano, arma o poder. Tócalo en la barra de abajo para sacarlo (F en PC, L1/R1 con mando).")
		parrafo("Altar", "Con el poder en la mano, de lejos lanzas tu poder y de cerca pegas con su propia arma.")
		parrafo("Fijar", "Fija la mirada (Ctrl en PC, cruceta derecha con mando): tu personaje ve siempre hacia donde apunta la cámara, aunque camines de lado, y ahí salen tus ataques.")
		titulo("La zona roja")
		parrafo("Pelea", `Al sur, otros jugadores sí pueden atacarte. Si te derrotan dejas {math.floor(Config.PvP.PierdeMonedas * 100 + 0.5)}% de tus monedas ({Config.PvP.TopeMonedas} como mucho); tus reliquias, nunca. Una pelea termina al llegar al refugio o tras {Config.PvP.EnCombate} segundos sin golpes.`)
		parrafo("Nivel", "Sobre cada jugador ves su nivel y su vida; en rojo, te lleva muchos niveles. La flechita dice quién le gana a quién: verde si lo que traes en la mano le gana a lo suyo, roja si pierde.")
		parrafo("Fuego", "El río de lava quema, y más entre más vida tengas: crúzalo por los puentes, por la espada caída o brincando de costra en costra.")
		parrafo("Cofre", "Hay un cofre infernal en el centro del coliseo y otro en cada fortín.")
		titulo("Runas y jefes")
		parrafo("RunaPiedra", `Cada jefe suelta su runa, y sólo él. Póntelas en Héroe: 1 lugar al empezar, otro en nivel {Config.RanurasRuna[2]} y otro en nivel {Config.RanurasRuna[3]}.`)
		parrafo("Pelea", "En la zona roja la fuerza de las runas cuenta la mitad. Nunca se pierden al morir.")
		parrafo("Exclusivo", `Contra un jefe entre varios, cada quien recibe lo suyo. Quien más daño hace es el mejor de la ronda: suerte ×{Config.Jefe.Grupo.Mejor} y una esencia más.`)
		titulo("Mascotas")
		parrafo("Huella", "Cada jefe tiene su cría. La primera vez que lo vences se va contigo: siempre, sin sorteos. En el menú, en MASCOTAS, escoges cuál te acompaña.")
		parrafo("CriaPiedra", `Te mejora en algo y le pega a quien tú golpeas. Si vuelves a vencer a su jefe, crece: con {Mascotas.Victorias[Mascotas.Maximo]} victorias llega al nivel {Mascotas.Maximo}.`)
		parrafo("Pelea", "En la zona roja no ataca a nadie y lo que te mejora vale la mitad.")
		titulo("Categorías")
		parrafo(nil, `Todas las armas y los poderes suben los mismos {Botin.FINAL} pasos, y en cada paso todos valen lo mismo. Suben con suerte (si te sale uno mejor) o en la forja, con esencias y monedas.`)
		parrafo(nil, "Lo que cambia es su tipo: hasta qué categoría llega cada uno. Después sigue como +1, +2… y en el último paso toma su forma final, con su propio nombre. Todos terminan igual de fuertes, cada uno con el don de su tipo:")
		for tope = #Botin.Rarezas, 1, -1 do
			local tipo = Botin.Tipos[tope]
			if tipo then
				local r, suyas = Botin.Rarezas[tope], {}
				for _, familia in Habilidades.Orden do
					if Habilidades.Familias[familia].tope == tope then
						table.insert(suyas, familia)
					end
				end
				Kit.pieza(lienzo, "Hueco", 0, y, ancho, 44)
				Kit.gema(lienzo, tope, 6, y + 6, 32)
				local dibujos = #suyas * 36
				Kit.texto(lienzo, `{r.nombre} · {tipo.don}`, 46, y + 3, ancho - 56 - dibujos, 20, 18, r.color)
				Kit.texto(lienzo, tipo.texto .. ".", 46, y + 23, ancho - 56 - dibujos, 17, 14, Kit.CLARO)
				for k, familia in suyas do
					Kit.icono(lienzo, familia, ancho - 4 - dibujos + (k - 1) * 36, y + 6, 32)
				end
				y += 47
			end
		end
		y += 6
		parrafo(nil, "Entre más alto el paso, más fuerte pega… y más niveles pide para abrir sus ataques y hacerles rework:")
		local anchos = { 0.22, 0.11, 0.12, 0.12, 0.12, 0.155, 0.155 }
		local function fila(celdas: { string }, color: Color3?, rareza: number?)
			if rareza then
				Kit.pieza(lienzo, "Hueco", 0, y, ancho, 30)
				Kit.gema(lienzo, rareza, 2, y - 1, 32)
			end
			local x = 4
			for i, celda in celdas do
				local mueve = if rareza and i == 1 then 32 else 0
				Kit.texto(lienzo, celda, x + mueve, y + 6, anchos[i] * ancho - 4 - mueve, 18, 15, if i == 1 and color then color elseif rareza then Kit.BLANCO else Kit.ORO, if i == 1 then nil else "centro")
				x += anchos[i] * ancho
			end
			y += if rareza then 32 else 26
		end
		fila({ "Paso", "Daño", "Ataque 2", "Ataque 3", "Ataque 4", "Rework I", "Rework II" })
		for r, info in Botin.Rarezas do
			local n = Config.Reliquia.Niveles[r]
			fila({ info.nombre, `+{math.floor((info.dano - 1) * 100 + 0.5)}%`, `Nv {n[1][2]}`, `Nv {n[1][3]}`, `Nv {n[1][4]}`, `Nv {n[2][1]} a {n[2][4]}`, `Nv {n[3][1]} a {n[3][4]}` }, info.color, r)
		end
		y += 6
		parrafo(nil, "Armas y poderes sólo suben de nivel si los usas (+1% de daño por nivel). El primer ataque siempre está abierto y lo que ya abriste no se cierra.")
		parrafo("Rework", "El rework se hace en la forja del refugio, un ataque a la vez. Pide tres cosas: que tu reliquia llegue a cierto nivel (sube usándola), esencias (las sueltan los jefes) y monedas.")
		parrafo(nil, "Le sube todo a ese ataque y le da el segundo color de su reliquia: con el Rework I se le suma al golpe; con el Rework II va entero en él y remata.")
		parrafo(nil, `Desde el paso {Botin.DESPIERTA} recargan más rápido y despierta la mitad de su don. En la forma final, el don entero y +{math.floor((Botin.de("Espada", Botin.FINAL).dano - 1) * 100 + 0.5)}% de daño.`)
		parrafo(nil, "En la zona roja, categoría, nivel y atributos suman la mitad: manda la habilidad.")
		titulo("Todo lo que existe")
		for _, familia in Habilidades.Orden do
			local fam = Habilidades.Familias[familia]
			local cerca = fam.cerca
			local r = Datos.reliquias[familia]
			Kit.icono(lienzo, familia, 0, y - 4, 32)
			Kit.texto(lienzo, fam.nombre, 38, y, ancho - 40, 20, 19, fam.color)
			y += 22
			local a, b = fam.fuerteContra, fam.debilContra
			Kit.texto(lienzo, (if a and b then `Fuerte contra {Habilidades.Familias[a].corto} · débil contra {Habilidades.Familias[b].corto}` else "Sin ventajas ni debilidades") .. " · " .. Datos.deDonde(familia), 38, y, ancho - 40, 17, 14, Kit.TENUE)
			y += 17
			Kit.texto(lienzo, `Llega a {Botin.Rarezas[fam.tope].nombre} · don: {Botin.Tipos[fam.tope].don} · forma final: «{fam.forma}»`, 38, y, ancho - 40, 17, 14, Botin.Rarezas[fam.tope].color)
			y += 22
			for i, hab in fam.habilidades do
				local recarga = if i == 1 then "básico" else `{hab.espera} s`
				local marca = if not r then "" elseif i <= num("Abre" .. familia) then "" else `Se abre en nivel {Config.nivelQuePide(r, i, 0)} · `
				local t = `{hab.nombre} ({recarga}): {marca}{hab.texto}`
				local n = Kit.renglones(t, ancho - 48, 16)
				Kit.icono(lienzo, if i == 1 then familia else familia .. i, 10, y - 6, 32, if r and i > num("Abre" .. familia) then "apagado" else nil)
				Kit.texto(lienzo, t, 48, y, ancho - 48, n * 17, 16, Kit.CLARO, nil, true)
				y += math.max(26, n * 17 + 6)
			end
			if cerca and fam.conjuro then
				local t = Idioma.ya(`{Idioma.di("De cerca")} · {Idioma.di(fam.conjuro)}: {string.lower(Idioma.di(cerca.texto))}`)
				local n = Kit.renglones(t, ancho - 48, 16)
				Kit.texto(lienzo, t, 48, y, ancho - 48, n * 17, 16, Kit.TENUE, nil, true)
				y += n * 17 + 6
			end
			y += 10
		end
		lienzo.CanvasSize = UDim2.fromOffset(0, Kit.px(y + 8))
	end)
end

return Guia
