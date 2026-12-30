--!strict
-- Cofres personales: cada jugador tiene su propio tiempo de espera, nadie te roba el botín.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)

local Cofres = {}
local azar = Random.new()

local ALCANCE = 6.5 -- studs desde el centro: basta con arrimarse

local function abrir(j: Player, e: Jugadores.Estado, cofre: Mapa.Cofre)
	local info = Config.Cofres[cofre.tipo]
	local p = e.partida
	local ahora = os.time()
	local listo = p.cofres[cofre.id] or 0
	if ahora < listo or (cofre.tipo == "Elegido" and listo > 0) then
		return -- vacío: se ve abierto y con lo que le falta
	end
	local salio: Jugadores.Salio? = nil -- la reliquia que traía
	if cofre.tipo == "Elegido" then
		p.cofres[cofre.id] = 1
		j:SetAttribute("Cofre_" .. cofre.id, 1)
		local poderes = {} -- ninguno débil contra el primer jefe: sería empezar con desventaja
		for _, id in Habilidades.Orden do
			local f = Habilidades.Familias[id]
			if f.tipo == "poder" and not f.origen and f.debilContra ~= Config.Enemigos.JefePiedra.elemento then
				table.insert(poderes, id)
			end
		end
		salio = Jugadores.darObjeto(j, poderes[azar:NextInteger(1, #poderes)], 1, info.nombre)
		Jugadores.darConsumible(j, "PocionVida", 3)
		Jugadores.mision(j, "cofre")
		Jugadores.revisarMision(j) -- quien llegó aquí sin haber hablado con el cazador
	else
		p.cofres[cofre.id] = ahora + info.espera
		j:SetAttribute("Cofre_" .. cofre.id, ahora + info.espera)
		local suerte = Jugadores.suerte(j)
		local trae = Botin.trae(cofre.tipo, p.secos, suerte)
		if azar:NextNumber() * 100 < trae then
			p.secos = 0
			salio = Jugadores.sortear(j, cofre.tipo, info.nombre, suerte, trae >= 100) -- la que ya era segura, que además sea nueva
		else
			p.secos += 1
		end
		-- sin nada nuevo que estrenar, el doble de monedas
		local monedas = Jugadores.ganarMonedas(j, if salio and not salio.repetida then info.monedas else info.monedas * 2)
		if not salio then
			Jugadores.aviso(j, `🪙 +{monedas} monedas · Sin reliquia esta vez: +{Config.SubeCofre}% para el próximo cofre`, "bien", "cofre")
		end
		Jugadores.darExp(j, info.exp)
		if azar:NextNumber() * 100 < info.objeto then
			Jugadores.darConsumible(j, Config.OrdenObjetos[azar:NextInteger(1, #Config.OrdenObjetos)], if cofre.tipo == "Infernal" then 2 else 1)
		end
		if cofre.tipo == "Infernal" then
			p.infernales += 1
			j:SetAttribute("Infernales", p.infernales)
		end
		if azar:NextNumber() < (Config.EsenciaCofre[cofre.tipo] or 0) then
			Jugadores.darEsencias(j, 1)
		end
		Jugadores.mision(j, "cofres")
		Jugadores.hizo(j, "cofre")
	end
	Combate.efecto("cofre", cofre.parte.Position, {
		pos = cofre.parte.Position, tipo = cofre.tipo, quien = j.UserId, sale = if salio then salio.clave else nil, repetida = salio ~= nil and salio.repetida,
	})
end

-- Se abren con sólo llegar: ni letrero ni botón que estorbe en el celular.
local function arrimarse(j: Player, cofres: { Mapa.Cofre })
	local e, pos = Jugadores.estado(j), Jugadores.posicion(j)
	local antes = if e then e.ultimaPos else nil
	-- quien se teletransporta con trampas no alcanza a llevarse nada: todavía no pasa la revisión de `vigilar`
	if e and pos and antes and Vector3.new(pos.X - antes.X, 0, pos.Z - antes.Z).Magnitude < 90 then
		for _, cofre in cofres do
			local d = cofre.parte.Position - pos
			if d.X * d.X + d.Z * d.Z < ALCANCE * ALCANCE and math.abs(d.Y) < 7 then
				abrir(j, e, cofre)
			end
		end
	end
end
function Cofres.iniciar(mapa: Mapa.Datos)
	Firme.cada(0.15, function()
		for _, j in Players:GetPlayers() do
			Firme.hacer(arrimarse, j, mapa.cofres)
		end
	end)
end

return Cofres
