-- Nivel de cada reliquia: se gana peleando, desbloquea ataques y el rework se siente (daño, área y remate).
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
local usos = contarUsos()
teletransportar(j, 0, -100) M.avanzar(1.5)
e.entidad.invulnerable = 1e9
local function avisoCon(t) for _, x in j.PlayerGui.Reliquias:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, t, 1, true) and x.Visible then return true end end return false end

revisar("Una espada nueva sólo tiene su primer ataque", atr(j, "RelEspada") == 1)
for i = 2, 4 do M.pulsar(j, "Arma" .. i) M.avanzar(0.35) end
revisar("Los demás están cerrados y lo dice", usos(j) == 0 and avisoCon("se desbloquea con Espada en nivel"))
for i = 2, 4 do M.remoto(j, "Usar", "arma", i, v3(0, 0, -200)) M.avanzar(0.35) end
revisar("El servidor tampoco los deja (trampas)", usos(j) == 0)

-- se sube peleando: la experiencia sale del daño hecho de verdad
local x = enemigoCerca(raiz(j).Position)
teletransportar(j, x.Position.X, x.Position.Z + 7) mirar(j, x.Position) M.avanzar(0.2)
local vida = x:GetAttribute("Vida")
mirar(j, x.Position) M.pulsar(j, "Arma1") M.avanzar(0.5)
local hecho = vida - x:GetAttribute("Vida")
revisar("Pegar da experiencia a la reliquia", hecho > 0 and atr(j, "RelExpEspada") == math.floor(hecho * Config.Reliquia.ExpPorDano + 1e-6), `{hecho} de daño, {atr(j, "RelExpEspada")} exp`)
local niveles = {}
for _, meta in { 2, 5, 9 } do
	local falta = Config.expHasta(meta) - (e.partida.experiencia.Espada or 0)
	M.lanzarEn("servidor", function() J.darExpReliquia(j, "Espada", falta) end)
	M.avanzar(0.4)
	table.insert(niveles, `{atr(j, "RelEspada")}`)
	local cual = ({ [2] = 2, [5] = 3, [9] = 4 })[meta]
	revisar(`Nivel {meta}: se abre el ataque {cual} y avisa`, atr(j, "RelEspada") == meta and avisoCon(Hab.Familias.Espada.habilidades[cual].nombre))
	e.energia = 100
	local antes = usos(j)
	M.pulsar(j, "Arma" .. cual) M.avanzar(1.2)
	revisar(`…y se puede usar`, usos(j) == antes + 1)
	M.avanzar(3)
end
M.lanzarEn("servidor", function() J.darExpReliquia(j, "Espada", 1e6) end) M.avanzar(0.2)
revisar("Se detiene en el nivel 30", atr(j, "RelEspada") == 30 and atr(j, "RelPideEspada") == 0 and e.partida.experiencia.Espada == Config.expHasta(30))
M.lanzarEn("servidor", function() J.darExpReliquia(j, "Fuego", 1e6) end) M.avanzar(0.2)
revisar("Una reliquia que no tienes no sube", (e.partida.experiencia.Fuego or 0) == 0)

-- el rework cambia el daño, el área y agrega un remate
local blanco = Combate.nueva({
	nombre = "Blanco", jugador = nil, radio = 1, pesado = false, elemento = function() return nil end, arma = function() return nil end, curar = function() end,
	posicion = function() return M.blanco end, quitarVida = function(c) M.recibido = (M.recibido or 0) + c M.veces = (M.veces or 0) + 1 return c end,
})
teletransportar(j, 0, 130) M.avanzar(1)
local base = raiz(j).Position
local function pegar(familia, i, rework, lejos)
	teletransportar(j, base.X, base.Z) -- las embestidas lo mueven
	M.avanzar(0.1)
	M.recibido, M.veces = 0, 0
	M.blanco = base + v3(0, 0, -lejos)
	M.lanzarEn("servidor", function() Combate.ejecutar(e.entidad, familia, i, 1, 1 + Config.danoRework(rework), v3(0, 0, -1), base + v3(0, 0, -math.min(lejos, Hab.Familias[familia].habilidades[i].alcance)), rework) end)
	M.avanzar(4)
	return M.recibido, M.veces
end
local n0, g0 = pegar("Martillo", 2, 0, 8)
local n1, g1 = pegar("Martillo", 2, 1, 8)
local n2, g2 = pegar("Martillo", 2, 2, 8)
revisar("Rework I pega 10% más; Rework II, 20% y un remate", n1 > n0 and math.abs(n1 / n0 - 1.1) < 0.03 and g1 == g0 and g2 == g0 + 1 and n2 > n0 * 1.4, `{n0} / {n1} / {n2} en {g0}/{g1}/{g2} golpes`)
local h = Hab.Familias.Martillo.habilidades[2]
local borde = h.radio + 1 + h.radio * 0.05 -- fuera del ataque normal, dentro del Rework I
revisar("Con rework el área crece 10%", pegar("Martillo", 2, 0, borde) == 0 and pegar("Martillo", 2, 1, borde) > 0)
local sin = {}
for _, f in Hab.Orden do for i = 2, 4 do
	local d = Hab.Familias[f].habilidades[i]
	local lejos = if d.forma == "circulo" then 6 elseif d.forma == "cono" then 6 else math.min(20, d.alcance)
	local _, g = pegar(f, i, 2, lejos)
	if g < (d.golpes or 1) + 1 then table.insert(sin, `{f}{i}:{g}`) end
end end
revisar("Los 42 ataques especiales rematan con Rework II", #sin == 0, table.concat(sin, " "))
Combate.quitar(blanco)
fin()
