-- Pelea entre jugadores, reglas de zona, trampas.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta = 0 end -- aquí sólo pelean Ana y Beto
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(4)
local ea, eb = J.estado(a), J.estado(b)
ea.partida.mision, eb.partida.mision = mision("fin"), mision("fin") -- que ninguna misión les pague en medio de las cuentas
local function juntar(x, z)
	teletransportar(a, x, z) teletransportar(b, x, z - 6)
	M.avanzar(2.2)
	mirar(a, raiz(b).Position)
end
juntar(20, -8)
M.remoto(a, "Usar", "Espada", 1, raiz(b).Position) M.avanzar(0.6)
revisar("En el refugio no hay daño", hum(b).Health == 100)
juntar(0, -120)
M.remoto(a, "Usar", "Espada", 1, raiz(b).Position) M.avanzar(0.6)
revisar("En las ruinas no hay daño entre jugadores", eb.entidad.peleando < 0)
juntar(-40, 165)
local antes = hum(b).Health
M.remoto(a, "Usar", "Espada", 1, raiz(b).Position) M.avanzar(0.3)
revisar("En la zona roja sí", hum(b).Health == antes - 5, antes - hum(b).Health)

-- un teletransporte con trampas se deshace
local aqui = raiz(a).Position
raiz(a).CFrame = M.CFrame.new(0, 3, -500) M.avanzar(3)
revisar("Teletransportarse con trampas te regresa", plano(raiz(a).Position - aqui).Magnitude < 5)
-- cruzar la línea en plena pelea no salva
M.avanzar(11)
teletransportar(a, -40, 145) teletransportar(b, -40, 134) M.avanzar(2.2)
local function pega(dano) M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, eb.entidad, dano, { familia = "Espada", rareza = 1, fuerza = 1 }) end) end
hum(b).Health = 100 pega(10)
revisar("En la orilla, sin haber peleado, nadie te pega", hum(b).Health == 100 and b:GetAttribute("Expuesto") == false and a:GetAttribute("Expuesto") == true, hum(b).Health)
teletransportar(b, -40, 150) M.avanzar(1.2) pega(10)
teletransportar(b, -40, 120) M.avanzar(0.3)
local huye = hum(b).Health
pega(10)
revisar("Quien huye a media pelea sigue expuesto en la orilla", hum(b).Health == huye - 5 and b:GetAttribute("Expuesto") == true, `{huye} → {hum(b).Health}`)
teletransportar(b, -40, 70) M.avanzar(0.3)
huye = hum(b).Health
pega(10)
revisar("Al llegar al refugio ya está a salvo", hum(b).Health >= huye and b:GetAttribute("Expuesto") == false, `{huye} → {hum(b).Health}`)
teletransportar(b, -40, 120) M.avanzar(11)
huye = hum(b).Health
pega(10)
revisar("Y en la orilla, tras 10 s sin golpes, también", hum(b).Health >= huye and b:GetAttribute("Expuesto") == false, `{huye} → {hum(b).Health}`)
juntar(-40, 165)

-- ventaja y desventaja de elementos
local function dano(arma, elemento)
	eb.partida.reliquias[elemento] = 1 eb.partida.poder = elemento
	eb.entidad.golpeado = M.tiempo()
	hum(b).Health = 100
	return M.lanzarEn("servidor", function() end) and (function()
		local r
		M.lanzarEn("servidor", function() r = Combate.golpear(ea.entidad, eb.entidad, 40, { familia = arma, rareza = 1, fuerza = 1 }) end)
		return r
	end)()
end
local ConfigP, Familias = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias
local Parejo = ConfigP.PvP.Parejo
local bien, trae = true, Parejo.Fuego
for familia, x in Parejo do
	bien = bien and Familias[familia] ~= nil and #x == 2 and math.min(x[1], x[2]) >= 0.8 and math.max(x[1], x[2]) <= 1.45
	bien = bien and ConfigP.parejo(familia, 1) == x[1] and ConfigP.parejo(familia, 4) == x[1] and math.abs(ConfigP.parejo(familia, 9) - x[2]) < 1e-9
	for paso = 5, 9 do -- va de uno a otro sin brincos: subir de categoría nunca te deja pegando menos
		local antes, luego = ConfigP.parejo(familia, paso - 1) * (1 + (M.modulo("ReplicatedStorage/Compartido/Botin").de(familia, paso - 1).dano - 1) * ConfigP.PvP.PesoRareza),
			ConfigP.parejo(familia, paso) * (1 + (M.modulo("ReplicatedStorage/Compartido/Botin").de(familia, paso).dano - 1) * ConfigP.PvP.PesoRareza)
		bien = bien and luego > antes
	end
end
revisar("Lo que empareja a las reliquias es poquito, todas existen y subir de categoría siempre pega más", bien)
Parejo.Fuego = nil -- los números de abajo, sin ese ajuste
local n, v, d = dano("Fuego", "Fuego"), dano("Fuego", Familias.Fuego.fuerteContra), dano("Fuego", Familias.Fuego.debilContra)
revisar("Fuego: contra fuego / su débil / su fuerte (entre jugadores la ventaja cuenta la mitad)", n == 20 and v == 23 and d == 18, `{n} / {v} / {d}`)
hum(b).Health = 100
local rara
M.lanzarEn("servidor", function() rara = Combate.golpear(ea.entidad, eb.entidad, 40, { familia = "Fuego", rareza = 8, fuerza = 1 }) end)
revisar("Entre jugadores lo que agrega la rareza cuenta la mitad", rara == math.floor(d * 1.45 + 0.5), `infernal {rara}, común {d}`)
local function alEnemigo(tipo)
	local r
	for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do
		if m.tipo == (tipo or "Centinela") and m.vida > 0 then
			m.vida, m.vidaMax = 1e6, 1e6
			M.lanzarEn("servidor", function() r = Combate.golpear(ea.entidad, m.entidad, 40, { familia = "Fuego", rareza = 1, fuerza = 1 }) end)
			break
		end
	end
	return r
end
revisar("…y contra un enemigo de hielo cuenta completa", alEnemigo("Espiritu") == 52, alEnemigo("Espiritu"))
local sinAjuste = alEnemigo()
Parejo.Fuego = { 1.2, 1 }
revisar("Lo que empareja a las reliquias cuenta entre jugadores…", dano("Fuego", "Fuego") == 24, dano("Fuego", "Fuego"))
revisar("…y contra los enemigos no", sinAjuste and alEnemigo() == sinAjuste, sinAjuste)
Parejo.Fuego = trae

-- aturdir en cadena no se puede
M.avanzar(4)
hum(b).Health = 100
local golpe = { familia = "Martillo", rareza = 1, fuerza = 1, efecto = "aturdir", duracion = 1 }
local function aturde() M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, eb.entidad, 1, golpe) end) end
aturde() M.avanzar(0.3)
local quieto = hum(b).WalkSpeed == 0
M.avanzar(1) aturde() M.avanzar(0.3)
revisar("Aturde una vez, luego hay inmunidad", quieto and hum(b).WalkSpeed > 0)

-- esquivar evita el golpe
M.avanzar(1) eb.energia = 100
mirar(b, raiz(a).Position)
M.remoto(b, "Esquivar") M.avanzar(0.05) aturde()
local vidaAntes = hum(b).Health
M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, eb.entidad, 30, golpe) end)
revisar("Esquivar te hace invulnerable un instante", hum(b).Health == vidaAntes)
M.avanzar(0.2)
M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, eb.entidad, 30, golpe) end)
revisar("…pero contra otra persona dura poco: hay que atinarle", hum(b).Health < vidaAntes)
M.avanzar(1)

-- derrota: monedas, victoria, sin abusar de la misma víctima
eb.partida.monedas, ea.partida.monedas = 1000, 0
local function rematar() M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, eb.entidad, 5000, { familia = "Espada", rareza = 1, fuerza = 1 }) end) end
rematar() M.avanzar(0.5)
revisar("Quien gana se lleva 15% de las monedas", ea.partida.monedas == 150 and eb.partida.monedas == 850 and ea.partida.victorias == 1, ea.partida.monedas)
revisar("No se pierden armas ni poderes", eb.partida.reliquias.Espada == 1 and eb.partida.reliquias.Hielo == 1)
M.avanzar(6)
revisar("Reaparece", vivo(b) and hum(b).Health == hum(b).MaxHealth)
juntar(-40, 165) rematar() M.avanzar(0.5)
revisar("Vencer otra vez al mismo no da premio", ea.partida.monedas == 150 and ea.partida.victorias == 1)

-- trampas
M.avanzar(6)
teletransportar(a, 0, -120) M.avanzar(3)
local nan = 0 / 0
local usos = contarUsos()
local u = usos(a)
for _, x in { { nan, v3() }, { 1, v3(nan, 0, 0) }, { 1, v3(math.huge, 0, 0) }, { 9, v3() }, { 0, v3() }, { "1", v3() }, { 1.5, v3() }, {}, { 1, {} }, { 1, { X = 1, Y = 1, Z = 1 } } } do
	M.remoto(a, "Usar", "Espada", x[1], x[2])
	M.remoto(a, "Usar", "Fuego", x[1], x[2])
end
for _, t in { "objeto", "", "arma", "poder", "Lanza", "Fuego", 1, nan, {}, true } do M.remoto(a, "Usar", t, 1, v3(0, 0, -200)) end
M.remoto(a, "Usar") M.remoto(a, "Usar", nil, 1, v3()) M.avanzar(0.05)
revisar("Datos falsos: ninguna habilidad se dispara", usos(a) == u, usos(a) - u)
for _ = 1, 200 do M.remoto(a, "Usar", "Espada", 1, v3(0, 0, -200)) M.remoto(a, "Usar", "Fuego", 1, v3(0, 0, -200)) end M.avanzar(0.05)
revisar("400 ataques en un instante cuentan como 1", usos(a) == u + 1, usos(a) - u)
for _, x in { "Sombra", "Dragon", "Alba", string.rep("x", 9999), 5, {} } do M.remoto(a, "Equipar", x) M.remoto(a, "Vincular", x) end M.remoto(a, "Equipar", nil)
M.avanzar(0.3)
revisar("No equipa lo que no tiene", atr(a, "Poder") == "" and atr(a, "Arma") == "Espada|1", `{atr(a, "Arma")} / {atr(a, "Poder")}`)
ea.partida.puntos = 0 -- la victoria pudo subirlo de nivel
M.remoto(a, "SubirAtributo", "Vida") M.remoto(a, "SubirAtributo", "Hack") M.remoto(a, "SubirAtributo", nan) M.avanzar(0.05)
revisar("Sin puntos no sube atributos", ea.partida.atributos.Vida == 0 and ea.partida.atributos.Hack == nil)
ea.partida.monedas = 9999
M.remoto(a, "Comprar", "CofreComun") M.avanzar(0.1)
revisar("No compra fuera del refugio", ea.partida.monedas == 9999)
local deVuelta, cofre = raiz(a).CFrame, nil
for _, c in M.workspace.Mapa:GetChildren() do if c:GetAttribute("CofreId") == "raro3" then cofre = c end end
raiz(a).CFrame = cofre.CFrame * M.CFrame.new(0, 0, -4.6) M.avanzar(0.4) -- con trampas: de golpe, sin que el servidor lo haya movido
revisar("Quien se teletransporta con trampas no alcanza a llevarse el cofre", ea.partida.cofres.raro3 == nil)
raiz(a).CFrame = deVuelta M.avanzar(0.1)
teletransportar(a, 0, 20) M.avanzar(1.2) teletransportar(a, 0, 20) M.avanzar(1.2)
M.avanzar(3)
M.remoto(a, "Comprar", "CofreComun") M.avanzar(0.1)
local gasto, cuesta = 9999 - ea.partida.monedas, M.modulo("ReplicatedStorage/Compartido/Config").Tienda.CofreComun
revisar("En el refugio sí compra", gasto == cuesta or gasto == cuesta - 10, `{gasto} de {cuesta}`) -- si le tocó repetida, se le vendió

-- después de una derrota empiezas limpio, y lo que ya terminó no se cobra
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local function golpe(de, para, dano) M.lanzarEn("servidor", function() Combate.golpear(de.entidad, para.entidad, dano, { familia = "Espada", rareza = 1, fuerza = 1 }) end) end
Config.PvP.RepetirVictima = 0 -- aquí cada victoria cuenta como la primera
local function solos() eb.partida.monedas, ea.partida.monedas = 1000, 1000 eb.partida.victorias, ea.partida.victorias = 0, 0 end
M.avanzar(11) juntar(-40, 165) solos()
golpe(eb, ea, 10) golpe(ea, eb, 5000) M.avanzar(1) -- se pegan los dos; gana Ana
local cobro = ea.partida.monedas
golpe({ entidad = nil }, ea, 5000) -- y enseguida a Ana la vence un enemigo
M.avanzar(1)
revisar("Quien ganó y cae poco después no le paga a quien venció", cobro == 1150 and ea.partida.monedas == 1150 and eb.partida.victorias == 0 and ea.partida.victorias == 1, `Ana {cobro} → {ea.partida.monedas}, Beto {eb.partida.monedas}`)
M.avanzar(Config.Jugador.Reaparece + 0.6)
revisar("Al reaparecer ya no cuentas como «peleando»", vivo(a) and vivo(b) and M.tiempo() - eb.entidad.peleando > Config.PvP.EnCombate and M.tiempo() - ea.entidad.peleando > Config.PvP.EnCombate)
-- un golpe de hace rato no cobra: Beto le pega a Ana, pasan 12 s, Ana le pega a un tercero y la vence un enemigo
juntar(-40, 165) solos()
golpe(eb, ea, 10) M.avanzar(12)
ea.entidad.peleando = M.tiempo() -- acaba de pegarle a otra persona
golpe({ entidad = nil }, ea, 5000) M.avanzar(1)
revisar("Quien te pegó hace rato no se queda con tus monedas", ea.partida.monedas == 1000 and eb.partida.victorias == 0, ea.partida.monedas)
M.avanzar(Config.Jugador.Reaparece + 0.6)
-- la piedra de regreso no sirve para pegar y desaparecer
M.lanzarEn("servidor", function() J.darConsumible(a, "PiedraRegreso", 1) end)
M.avanzar(11) juntar(-40, 165)
M.tocarBarra(a, "Piedra de regreso") M.avanzar(0.2) M.usarHerramienta(a) M.avanzar(1)
golpe(ea, eb, 5) M.avanzar(3)
revisar("Atacar mientras usas la piedra de regreso la cancela", raiz(a).Position.Z > 150 and ea.partida.consumibles.PiedraRegreso == 1, raiz(a).Position.Z)
M.avanzar(11)

-- salirse peleando cuenta como perder
M.avanzar(1)
eb.partida.monedas, ea.partida.monedas = 1000, 1000
juntar(-40, 165) M.avanzar(3) juntar(-40, 165)
M.lanzarEn("servidor", function() Combate.golpear(eb.entidad, ea.entidad, 4, { familia = "Espada", rareza = 1, fuerza = 1 }) end)
revisar("(la pelea empezó)", ea.agresor == b)
M.salir(a) M.avanzar(1)
revisar("Desconectarse en plena pelea cuenta como derrota", eb.partida.monedas == 1150, eb.partida.monedas)
fin()
