-- Monedas, piezas de jefe y reiniciar atributos con Robux: se entrega una sola vez pase lo que pase, sólo lo que se puede comprar, y nada al azar se paga con Robux.
local Ventas0 = { Monedas1 = 501, Monedas2 = 502, Monedas3 = 503, Reinicio = 504, Equipo_cabeza_JefePiedra = 601, Equipo_hombros_JefePiedra = 602, Equipo_espalda_JefeDios = 603, Pase_Dragon = 501 }
M.ponerVentas(Ventas0) -- (un pase puede llevar el mismo número que un producto: son listas aparte)
table.insert(M.recibos, { PurchaseId = "temprano", PlayerId = 31, ProductId = 501, CurrencySpent = 49 }) -- quedó abierto en otro servidor
local paso = false
M.workspace.ChildAdded:Connect(function() -- la primera persona llega cuando apenas se está levantando el mundo
	if not paso then
		paso = true
		M.pasarRecibos({ UserId = 31 })
	end
end)
M.iniciar(FUENTES)
local t = M.entrar("Tere", 31)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config, Ventas = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Ventas")
local a = M.entrar("Ana", 7) robot(a) M.avanzar(3)
local e = J.estado(a)
e.partida.mision = mision("fin") -- que ninguna misión le pague en medio de las cuentas
local p = e.partida
local function pide(clave) M.avanzar(1.05) M.remoto(a, "ComprarProducto", clave) M.avanzar(0.3) end
local function guardada() return M.almacen.Reliquias_v1.User_7.datos end
local dichos = {} -- los avisos que le van llegando
local function oye(j) M.lanzarEn(j, function() M.modulo("ReplicatedStorage/Compartido/Remotos").Aviso.OnClientEvent:Connect(function(t) table.insert(dichos, t) end) end) end
local function dijo(t) -- ¿se lo dijo? (y se olvida lo de antes)
	local si = false
	for _, x in dichos do si = si or string.find(x, t, 1, true) ~= nil end
	table.clear(dichos)
	return si
end
oye(a)
revisar("Un recibo que llega mientras el servidor enciende no se pierde: se entrega en cuanto se puede", #M.perdidos == 0 and #M.recibos == 0 and J.estado(t).partida.monedas == 1500, `perdidos {#M.perdidos}, abiertos {#M.recibos}`)
M.salir(t) M.avanzar(1)

-- ===== La lista =====
local malas, vistos = {}, {}
for _, clave in Ventas.Orden do
	local v = Ventas.Todas[clave]
	if vistos[v.nombre] or #v.nombre < 3 or #v.nombre > 50 or #v.texto > 1000 or #v.texto < 20 or v.robux < 1 or v.robux % 1 ~= 0 or string.find(v.texto, "nil") or (v.jefe and not string.find(v.texto, if v.jefe == "JefeAlba" then "vencer a Alba, la" else "vencer al [^E]")) then table.insert(malas, clave) end
	vistos[v.nombre] = true
end
revisar("Lo que se vende: 3 paquetes de monedas, reiniciar atributos, 27 piezas de jefe y los exclusivos, cada uno con su nombre, su texto y su precio",
	#Ventas.Orden == 3 + 1 + #Config.OrdenJefes * #Config.Puestos + #Config.OrdenPases and #malas == 0, table.concat(malas, ", "))
local rinde, mejor = 0, true
for _, clave in Ventas.Monedas do
	local v = Ventas.Todas[clave]
	mejor = mejor and v.monedas / v.robux > rinde
	rinde = v.monedas / v.robux
	revisar(`{v.nombre}: el nombre dice las que trae`, v.nombre == Ventas.miles(v.monedas) .. " monedas" and tonumber((string.gsub(string.match(v.nombre, "^[%d,]+"), ",", ""))) == v.monedas)
end
revisar("El paquete más grande rinde más por Robux", mejor)
if M.datos.lista then -- lo que da de alta herramientas/tienda.py
	for _, clave in Ventas.Orden do
		local v = Ventas.Todas[clave]
		print(`VENTA\t{clave}\t{v.clase}\t{v.robux}\t{v.nombre}\t{v.texto}`)
	end
	fin()
	return
end

-- ===== Monedas =====
p.monedas = 100
pide("Monedas1")
revisar("Pedir monedas abre la ventana de Roblox y todavía no da nada", #M.compras == 1 and M.compras[1].producto == 501 and M.compras[1].j == a and p.monedas == 100)
local r1 = M.cobrar(a, 501) M.avanzar(1)
revisar("Cuando Roblox cobra, llegan", p.monedas == 1600 and p.compradas == 1500 and atr(a, "Monedas") == 1600 and atr(a, "Compradas") == 1500, `{p.monedas} {p.compradas}`)
revisar("…quedan guardadas antes de contestarle a Roblox, con su recibo", #M.recibos == 0 and guardada().monedas == 1600 and guardada().compradas == 1500 and guardada().compras[1] == r1)
revisar("…y se le avisa", dijo("+1,500 monedas"))
-- el mismo recibo, dos veces a la vez y otra vez más después
M.dobles = true
M.cobrar(a, 501) M.avanzar(1)
revisar("Si Roblox pasa el mismo recibo dos veces a la vez, se entrega una", p.monedas == 3100 and #p.compras == 2 and #M.recibos == 0, `{p.monedas}`)
M.dobles, M.sinRegistrar = false, 1
M.cobrar(a, 502) M.avanzar(1)
revisar("Roblox no registró la respuesta: el recibo sigue abierto", #M.recibos == 1 and p.monedas == 8100)
pide("Monedas1") M.avanzar(1)
revisar("…vuelve a pasar con la siguiente compra y no se entrega otra vez", #M.recibos == 0 and p.monedas == 8100 and p.compradas == 8000)

-- ===== Cofres al azar, gastar y perder =====
teletransportar(a, 0, 30) M.avanzar(1)
p.monedas, p.compradas = 5000 + 249, 5000
M.remoto(a, "Comprar", "CofreComun") M.avanzar(0.4)
revisar("Con monedas compradas no se paga un cofre al azar", p.monedas == 5249 and dijo("ganadas jugando"), p.monedas)
p.monedas += 1
M.remoto(a, "Comprar", "CofreComun") M.avanzar(0.4)
revisar("Con las ganadas sí, y sólo se van de ésas", p.compradas == 5000 and p.monedas >= 5000 and p.monedas < 5250 + 1)
p.monedas = 6000
M.remoto(a, "Comprar", "PocionVida") M.avanzar(0.4)
local precio = Config.Objetos.PocionVida.precio
revisar("En lo demás se gastan primero las compradas: las ganadas se quedan para los cofres", p.monedas == 6000 - precio and p.compradas == 5000 - precio)
p.monedas, p.compradas = 30 + precio, 10
M.remoto(a, "Comprar", "PocionVida") M.avanzar(0.4)
revisar("Nunca quedan más compradas que monedas", p.monedas == 30 and p.compradas == 0)

-- ===== Piezas de un jefe =====
M.compras = {}
pide("Equipo_cabeza_JefePiedra")
revisar("Sin haber vencido al jefe no se vende su equipo", #M.compras == 0 and dijo("Primero vence"))
p.vencidos.JefePiedra = 1
pide("Equipo_cabeza_JefePiedra")
revisar("Vencido, abre la ventana", #M.compras == 1 and M.compras[1].producto == 601)
M.cobrar(a, 601) M.avanzar(1)
revisar("La recibe y se la pone si no llevaba nada", p.equipo["cabeza|JefePiedra"] == true and p.puesto.cabeza == "JefePiedra" and guardada().equipo["cabeza|JefePiedra"] == true and #M.recibos == 0)
revisar("…y da lo mismo que cualquiera: +15 de vida", hum(a).MaxHealth == Config.vidaMaxima and true or hum(a).MaxHealth >= 115, hum(a).MaxHealth)
M.compras = {}
pide("Equipo_cabeza_JefePiedra")
revisar("La que ya tiene no se vuelve a vender", #M.compras == 0 and dijo("Ya tienes"))
p.puesto.hombros = "JefeGuerra"
p.equipo["hombros|JefeGuerra"] = true
M.cobrar(a, 602) M.avanzar(1)
revisar("Si ya llevaba otra puesta, se la respeta", p.equipo["hombros|JefePiedra"] == true and p.puesto.hombros == "JefeGuerra")
local antes = p.monedas
M.cobrar(a, 602, 39) M.avanzar(1)
revisar("Pagó una que ya era suya (se la soltó el jefe mientras tanto): se le da en monedas", p.monedas - antes == math.ceil(39 * 5000 / 149) and p.compradas == p.monedas - antes and #M.recibos == 0, p.monedas - antes)
M.cobrar(a, 603) M.avanzar(1)
revisar("Pagó la de un jefe que no ha vencido: se le entrega igual", p.equipo["espalda|JefeDios"] == true)

-- ===== Reiniciar atributos =====
M.compras = {}
p.nivel, p.puntos = 10, 9 * Config.PuntosPorNivel
for _, n in Config.Atributos do p.atributos[n] = 0 end
local function reparte(n) p.atributos.Vida, p.puntos = n, 9 * Config.PuntosPorNivel - n M.lanzarEn("servidor", function() J.ajustarVida(e) J.publicar(e) end) M.avanzar(0.2) end
local function hoja() return p.atributos.Vida, p.puntos, p.reinicios end
reparte(0) dijo("")
pide("Reinicio")
revisar("Sin puntos repartidos no se vende el reinicio", #M.compras == 0 and dijo("Todavía no has repartido puntos"))
reparte(20)
local vidaCon = hum(a).MaxHealth
teletransportar(a, 0, -120) M.avanzar(1)
pide("Reinicio")
revisar("Fuera del refugio tampoco", #M.compras == 0 and dijo("dentro del refugio"))
teletransportar(a, 0, 30) M.avanzar(1)
antes = p.monedas
pide("Reinicio")
revisar("En el refugio abre la ventana de Roblox, y todavía no pasa nada", #M.compras == 1 and M.compras[1].producto == 504 and p.atributos.Vida == 20)
M.cobrar(a, 504) M.avanzar(1)
revisar("Al pagar se te devuelven los puntos en ese momento, sin cobrar monedas", p.atributos.Vida == 0 and p.puntos == 27 and p.reinicios == 0 and p.monedas == antes and atr(a, "Puntos") == 27 and dijo("27 puntos"), `{p.atributos.Vida} {p.puntos} {p.reinicios}`)
revisar("…baja la vida que daban", hum(a).MaxHealth == vidaCon - 20 * Config.Jugador.VidaPorPunto, `{vidaCon} → {hum(a).MaxHealth}`)
revisar("…y queda guardado, con su recibo", #M.recibos == 0 and guardada().atributos.Vida == 0 and guardada().reinicios == 0)
reparte(12)
pide("Reinicio")
teletransportar(a, 0, -120) M.avanzar(1) -- se salió con la ventana abierta
M.cobrar(a, 504) M.avanzar(1)
revisar("Si al pagar ya andaba afuera, se le guarda: nadie pierde de repente sus puntos", p.atributos.Vida == 12 and p.reinicios == 1 and guardada().reinicios == 1 and atr(a, "Reinicios") == 1 and #M.recibos == 0 and dijo("úsalo cuando quieras"))
M.compras = {}
teletransportar(a, 0, 30) M.avanzar(1)
pide("Reinicio")
revisar("Con uno pagado no se le vuelve a cobrar", #M.compras == 0 and p.reinicios == 1 and dijo("Ya tienes un reinicio pagado"))
antes = p.monedas
M.remoto(a, "Comprar", "ReiniciarPuntos") M.avanzar(0.4)
revisar("…y al usarlo no cuesta monedas", p.atributos.Vida == 0 and p.puntos == 27 and p.reinicios == 0 and p.monedas == antes)
M.remoto(a, "Comprar", "ReiniciarPuntos") M.avanzar(0.4)
revisar("Sin puntos repartidos no se gasta nada", p.monedas == antes)
M.cobrar(a, 504) M.avanzar(1)
revisar("Un pago que llega sin haberlo pedido aquí (de otro día) se guarda", p.reinicios == 1 and p.puntos == 27)
M.dobles = true
M.cobrar(a, 504) M.avanzar(1)
M.dobles = false
revisar("El mismo recibo dos veces a la vez cuenta una", p.reinicios == 2 and #M.recibos == 0, p.reinicios)
p.reinicios = 0

-- ===== Datos falsos =====
M.compras = {}
antes = p.monedas
for _, x in { "", "Monedas9", 501, 0 / 0, {}, true, "Pase_Dragon", "Equipo_espalda_JefeFaraon" } do pide(x) end
M.avanzar(1.1) M.remoto(a, "ComprarProducto", nil) M.avanzar(0.2)
revisar("Datos falsos, un exclusivo por este lado o lo de un jefe sin vencer no abren nada", #M.compras == 0 and p.monedas == antes)
for _ = 1, 20 do M.remoto(a, "ComprarProducto", "Monedas1") end M.avanzar(0.2)
revisar("Veinte toques seguidos abren una sola ventana", #M.compras <= 1, #M.compras)
M.cobrar(a, 999) M.avanzar(1)
revisar("Un recibo de algo que no conoce no se da por entregado", #M.recibos == 1 and p.monedas == antes)
M.recibos = {}

-- ===== Roblox no deja guardar =====
M.fallosDatos = 100
antes = p.monedas
M.cobrar(a, 503) M.avanzar(5)
revisar("Con el guardado caído ya las tiene, pero a Roblox no se le dice que quedó", p.monedas == antes + 12000 and #M.recibos == 1)
M.avanzar(120)
revisar("…el recibo se queda abierto", #M.recibos == 1)
M.fallosDatos = 0
M.salir(a) M.avanzar(3)
revisar("Al salir se guardan", guardada().monedas == antes + 12000 and #guardada().compras == #p.compras)
a = M.entrar("Ana", 7) robot(a) M.avanzar(6)
e = J.estado(a) p = e.partida
revisar("Al volver se cierra el recibo sin entregarlo otra vez", #M.recibos == 0 and p.monedas == antes + 12000 and p.compradas <= p.monedas, `{#M.recibos} {p.monedas - antes}`)
-- el servidor se cae sin guardar: la compra no se pierde
M.fallosDatos = 1000
M.cobrar(a, 501) M.avanzar(1)
M.salir(a) M.avanzar(185) -- (lo último se insiste casi tres minutos)
M.fallosDatos = 0
M.almacen.Reliquias_v1.User_7.candado = nil
revisar("(se cayó sin guardar)", guardada().monedas == antes + 12000 and #M.recibos == 1)
a = M.entrar("Ana", 7) robot(a) M.avanzar(6)
e = J.estado(a) p = e.partida
revisar("Si el servidor se cayó antes de guardar, la compra llega al volver", p.monedas == antes + 13500 and #M.recibos == 0 and guardada().monedas == p.monedas, p.monedas - antes)
-- compró y se fue antes de que terminara de entrar
M.salir(a) M.avanzar(3)
table.insert(M.recibos, { PurchaseId = "afuera", PlayerId = 7, ProductId = 501, CurrencySpent = 49 })
a = M.entrar("Ana", 7) M.avanzar(0.05) M.salir(a) M.avanzar(12)
revisar("Entró y se fue enseguida: el recibo espera", #M.recibos == 1 and guardada().monedas == antes + 13500)
a = M.entrar("Ana", 7) robot(a) M.avanzar(6)
e = J.estado(a) p = e.partida
revisar("…y se le entrega cuando sí entra", #M.recibos == 0 and p.monedas == antes + 15000)
-- otro servidor tiene su partida: no se contesta que quedó
M.almacen.Reliquias_v1.User_7.candado = { servidor = "otro", hora = M.HORA0 + M.tiempo() }
M.cobrar(a, 501) M.avanzar(3)
revisar("Si otro servidor tiene su partida, aquí no se da por entregado", #M.recibos == 1)
M.almacen.Reliquias_v1.User_7.candado = nil
M.avanzar(40)
revisar("…en cuanto se puede guardar, se cierra", #M.recibos == 0 and guardada().monedas == antes + 16500, #M.recibos)
-- sólo se recuerdan los últimos recibos, y sobreviven al guardado
for i = 1, 130 do table.insert(p.compras, "viejo" .. i) end
M.cobrar(a, 501) M.avanzar(1)
M.salir(a) M.avanzar(3)
revisar("Se recuerdan los últimos 100 recibos", #guardada().compras == 100 and guardada().compras[99] == "viejo130")
-- lo guardado con basura
M.almacen.Reliquias_v1.User_21 = { datos = { monedas = 50, compradas = 900, compras = { 5, {}, "bueno", string.rep("x", 900) }, reinicios = -3 } }
local b = M.entrar("Beto", 21) robot(b) M.avanzar(4)
local pb = J.estado(b).partida
revisar("Lo guardado se revisa: nunca más compradas que monedas, ni recibos que no son texto", pb.monedas == 50 and pb.compradas == 50 and #pb.compras == 1 and pb.compras[1] == "bueno" and pb.reinicios == 0)

-- ===== En la zona roja =====
local c = M.entrar("Caro", 22) robot(c) M.avanzar(4)
local pc = J.estado(c).partida
pb.monedas, pb.compradas, pc.monedas = 2000, 1800, 0
teletransportar(b, 60, 240) teletransportar(c, 60, 246) M.avanzar(1) -- lejos del cofre del centro, que también da monedas
M.lanzarEn("servidor", function() J.estado(b).entidad.quitarVida(1e6, J.estado(c).entidad, "Espada") end)
M.avanzar(1)
revisar("Si te derrotan sólo pierdes de las que ganaste jugando", pb.monedas == 2000 - 30 and pb.compradas == 1800 and pc.monedas == 30 and pc.compradas == 0, `{pb.monedas} {pb.compradas} {pc.monedas}`)

-- ===== Con los bolsillos llenos =====
-- El objeto que suelta un jefe y ya no cabe se vuelve monedas. Si a quien compra le entraran como ganadas, llenándolos con las compradas
-- acabaría pagando cofres al azar.
local function llenoYVence(quien, suya): number
	for _, id in Config.OrdenObjetos do suya.consumibles[id] = Config.TopeObjetos end
	suya.monedas, suya.compradas = 0, 0
	M.lanzarEn("servidor", function() for _ = 1, 40 do J.premioJefe(quien, "JefePiedra") end end)
	return suya.compradas
end
revisar("A quien compra con Robux, lo que ya no le cabe le entra como comprado", llenoYVence(b, pb) > 0 and pb.monedas >= pb.compradas, `{pb.compradas} de {pb.monedas}`)
revisar("…y a quien nunca ha comprado, como ganado", llenoYVence(c, pc) == 0 and pc.monedas > 0, `{pc.compradas} de {pc.monedas}`)

-- ===== El recibo que seguía esperando =====
-- Los datos de Roblox fallan, el recibo espera para volver a intentarlo, y mientras tanto el jugador sale y vuelve a este mismo servidor.
local x = M.entrar("Xime", 44) M.avanzar(4)
M.fallosDatos = 1000
M.cobrar(x, 501) M.avanzar(26)
M.fallosDatos = 0
M.salir(x) M.avanzar(1)
table.clear(M.recibos)
local y = M.entrar("Xime", 44) M.avanzar(2)
local py = J.estado(y).partida
local traia = py.monedas
py.monedas, py.nivel = 5000, 9
M.lanzarEn("servidor", function() M.modulo("ServerScriptService/Juego/Datos").guardar(44, py, false) end) M.avanzar(0.5)
M.avanzar(12)
local suya = M.almacen.Reliquias_v1.User_44.datos
revisar("Un recibo que se quedó esperando no regresa la partida a como estaba", traia == 1500 and suya.monedas == 5000 and suya.nivel == 9, `volvió con {traia}; guardado: {suya.monedas} monedas, nivel {suya.nivel}`)
M.salir(y) M.avanzar(2)

-- Los datos vuelven cuando lo último de quien compró y se salió todavía se está insistiendo: ahí va su compra, y no se le da otra vez.
local z = M.entrar("Zaira", 45) robot(z) M.avanzar(4)
M.fallosDatos = 1000
M.cobrar(z, 501) M.avanzar(1)
M.salir(z) M.avanzar(60)
revisar("(todavía no se guarda, y el recibo espera)", (M.almacen.Reliquias_v1.User_45.datos or {}).monedas ~= 1500 and #M.recibos == 1)
M.fallosDatos = 0
z = M.entrar("Zaira", 45) robot(z) M.avanzar(16)
local pz = J.estado(z).partida
revisar("Si los datos vuelven a tiempo, la compra se guarda con lo último y el recibo se cierra sin darla dos veces", pz.monedas == 1500 and pz.compradas == 1500 and #M.recibos == 0 and M.almacen.Reliquias_v1.User_45.datos.monedas == 1500, `{pz.monedas} monedas, {#M.recibos} recibos`)
M.salir(z) M.avanzar(2)

-- ===== Quien hizo el juego, probando con todo al máximo =====
local d = M.entrar("Duna", M.DUENO) robot(d) oye(d) M.avanzar(4)
local ed = J.estado(d)
revisar("(entra con todo al máximo)", ed.partida.prueba == "todo" and ed.partida.antes ~= nil)
local suyas = ed.partida.monedas
M.cobrar(d, 501) M.avanzar(1)
revisar("Lo que compra mientras prueba le espera en su partida normal", ed.partida.monedas == suyas and ed.partida.antes.monedas == 1500 and #M.recibos == 0 and dijo("partida normal"))
local tenia = ed.partida.puntos
teletransportar(d, 0, 30) M.avanzar(1)
M.remoto(d, "ComprarProducto", "Reinicio") M.avanzar(0.3)
M.cobrar(d, 504) M.avanzar(1)
revisar("…también un reinicio: no toca los atributos de prueba", ed.partida.puntos == tenia and ed.partida.reinicios == 0 and ed.partida.antes.reinicios == 1)
M.remoto(d, "Probar", "volver") M.avanzar(2)
revisar("…y ahí está al volver", ed.partida.monedas == 1500 and ed.partida.compradas == 1500 and ed.partida.prueba == "no" and ed.partida.reinicios == 1)
fin()
