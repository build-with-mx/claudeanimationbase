--!strict
-- Lo que se hace desde el menú y en el refugio: atributos, forja (mejoras y reworks), tienda, altar de poderes,
-- equipo de jefes y ajustes. El cliente sólo pide; aquí se revisa y se cobra.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Novedades = require(Compartido:WaitForChild("Novedades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)
local Mochila = require(script.Parent.Mochila)

local Refugio = {}
local altar = Vector3.zero

local function subirAtributo(j: Player, nombre: unknown)
	local e = Jugadores.estado(j)
	if not e or type(nombre) ~= "string" or not Jugadores.permitir(e, "Atributo", 0.05) then
		return
	end
	local p = e.partida
	local actual = p.atributos[nombre]
	if not actual or p.puntos < 1 or actual >= Config.TopeAtributo then
		return
	end
	p.atributos[nombre] = actual + 1
	p.puntos -= 1
	if nombre == "Vida" then
		Jugadores.ajustarVida(e, Config.Jugador.VidaPorPunto * (if e.enRoja then Config.PvP.PesoAtributos else 1)) -- cura lo mismo que sube
	end
	Jugadores.publicar(e)
	Jugadores.mision(j, "punto")
end

-- Zona de mejoras: despierta (rework) el ataque `que`, de 1 a 4. El nivel que pide sólo se gana usando la reliquia.
-- `visto`: el rework que tenía en su pantalla al tocar el botón. Con la conexión lenta, un segundo toque no compra también el que sigue.
local function mejorar(j: Player, familia: unknown, que: unknown, visto: unknown)
	local e = Jugadores.activo(j)
	local pos = Jugadores.posicion(j)
	if not e or not pos or type(familia) ~= "string" or type(que) ~= "number" or not Jugadores.permitir(e, "Mejorar", 0.25) then
		return
	end
	local f, p = Habilidades.Familias[familia], e.partida
	if not f or not p.reliquias[familia] or not f.habilidades[que] then
		return
	end
	if not Config.dentro(Config.Pueblo, pos) then
		Jugadores.aviso(j, "Las mejoras se hacen en la forja del refugio", "mal")
		return
	end
	local h = f.habilidades[que]
	local rework = p.reworks[familia][que]
	local r = Config.Reliquia.Rework[rework + 1]
	if not r or (visto ~= nil and visto ~= rework) then
		return
	end
	local pide = Config.nivelQuePide(p.reliquias[familia], que, rework + 1)
	if Config.nivelReliquia(p.experiencia[familia] or 0) < pide then
		Jugadores.aviso(j, `Usa más {f.corto}: hace falta nivel {pide}`, "mal")
		return
	elseif p.monedas < r.monedas or p.esencias < r.esencias then
		Jugadores.aviso(j, `Necesitas {r.monedas} monedas y {r.esencias} esencias (las sueltan los jefes)`, "mal")
		return
	end
	Jugadores.gastar(p, r.monedas)
	p.esencias -= r.esencias
	p.reworks[familia][que] = rework + 1
	Jugadores.publicar(e)
	Jugadores.rotular(e, familia)
	Jugadores.aviso(j, `🌟 ¡{h.nombre} despertó! {r.nombre}: sube todo y {if rework + 1 < Habilidades.CAMBIA then "se le suma" else "va entero en"} «{Habilidades.Familias[familia].despierta.nombre}»`, "nivel")
	Combate.efecto("despertar", pos, { quien = j.UserId, pos = pos, familia = familia, rework = rework + 1 })
	Jugadores.mision(j, "rework")
end

-- La forja también sube de categoría a una reliquia entera, un paso cada vez. En el último toma su forma final.
-- `visto`: el paso que tenía en su pantalla, como en `mejorar`.
local function evolucionar(j: Player, familia: unknown, visto: unknown)
	local e = Jugadores.activo(j)
	local pos = Jugadores.posicion(j)
	if not e or not pos or type(familia) ~= "string" or not Jugadores.permitir(e, "Mejorar", 0.25) then
		return
	end
	local f, p = Habilidades.Familias[familia], e.partida
	local paso = if f then p.reliquias[familia] else nil
	local pide = if paso then Botin.siguiente(familia, paso) else nil
	if not paso or not pide or (visto ~= nil and visto ~= paso) then
		return
	end
	if not Config.dentro(Config.Pueblo, pos) then
		Jugadores.aviso(j, "Las mejoras se hacen en la forja del refugio", "mal")
		return
	elseif Config.nivelReliquia(p.experiencia[familia] or 0) < pide.nivel then
		Jugadores.aviso(j, `Usa más {f.corto}: hace falta nivel {pide.nivel}`, "mal")
		return
	elseif p.monedas < pide.monedas or p.esencias < pide.esencias then
		Jugadores.aviso(j, `Necesitas {pide.monedas} monedas y {pide.esencias} esencias (las sueltan los jefes)`, "mal")
		return
	end
	Jugadores.gastar(p, pide.monedas)
	p.esencias -= pide.esencias
	local suya = Botin.de(familia, paso + 1)
	p.reliquias[familia] = paso + 1
	p.evoluciones += 1
	if f.origen == "pase" then -- su único paso propio es el último
		p.finales[familia] = true
	end
	Jugadores.ajustarPases(e)
	Jugadores.publicar(e)
	Jugadores.mandarInventario(e)
	Jugadores.rotular(e, familia)
	if suya.final then
		for _, otro in Players:GetPlayers() do
			Jugadores.aviso(otro, if otro == j then `⭐ ¡{f.corto} tomó su forma final! {f.forma}` else `⭐ {j.DisplayName} · {f.corto} tomó su forma final: {f.forma}`, "nivel")
		end
	else
		Jugadores.aviso(j, `💎 ¡{f.nombre} evolucionó! Ahora es {suya.nombre}`, "nivel")
	end
	Combate.efecto("evoluciona", pos, { quien = j.UserId, pos = pos, familia = familia, rareza = paso + 1, despierta = Config.despertar(table.concat(p.reworks[familia])) })
	Jugadores.mision(j, "evolucionar")
end

local function comprar(j: Player, que: unknown)
	local e = Jugadores.activo(j)
	local pos = Jugadores.posicion(j)
	if not e or not pos or not Jugadores.permitir(e, "Comprar", 0.2) then
		return
	end
	local objeto = if type(que) == "string" then Config.Objetos[que] else nil
	if que ~= "CofreComun" and que ~= "ReiniciarPuntos" and not objeto then
		return
	end
	if not Config.dentro(Config.Pueblo, pos) then
		Jugadores.aviso(j, "La tienda sólo funciona dentro del refugio", "mal")
		return
	end
	local p = e.partida
	if objeto and (p.consumibles[que :: string] or 0) >= Config.TopeObjetos then
		Jugadores.aviso(j, "Ya no te caben más", "mal")
		return
	end
	if que == "ReiniciarPuntos" then
		if not Jugadores.repartio(p) then
			Jugadores.aviso(j, "Todavía no has repartido puntos", "mal")
			return
		elseif p.reinicios > 0 then -- tiene uno que ya pagó con Robux: ése se usa primero
			p.reinicios -= 1
			Jugadores.reiniciarAtributos(e)
			return
		end
	end
	local precio = if objeto then objeto.precio elseif que == "CofreComun" then Config.Tienda.CofreComun else Config.precioReinicio(p.nivel)
	-- Lo que sale al azar no se paga con monedas compradas: sería venderlo por Robux.
	local alAzar = que == "CofreComun"
	if p.monedas < precio then
		Jugadores.aviso(j, "Te faltan monedas", "mal")
		return
	elseif alAzar and Jugadores.ganadas(p) < precio then
		Jugadores.aviso(j, `Los cofres sólo se pagan con monedas ganadas jugando: llevas {Jugadores.ganadas(p)}`, "mal")
		return
	end
	Jugadores.gastar(p, precio, alAzar)
	if objeto then
		Jugadores.publicar(e)
		Jugadores.darConsumible(j, que :: string, 1)
	elseif que == "CofreComun" then
		Jugadores.sortear(j, "Comun", "Cofre comprado")
	else
		Jugadores.reiniciarAtributos(e)
	end
end

-- El poder se une a ti en el altar: cuesta monedas y después hay que esperar para volver a cambiar.
local function vincular(j: Player, familia: unknown)
	local e = Jugadores.activo(j)
	local pos = Jugadores.posicion(j)
	if not e or not pos or type(familia) ~= "string" or not Jugadores.permitir(e, "Vincular", 0.5) then
		return
	end
	local p, f = e.partida, Habilidades.Familias[familia]
	if not f or f.tipo ~= "poder" or not p.reliquias[familia] or p.poder == familia then
		return
	end
	if (pos - altar).Magnitude > Config.Altar.Radio then
		Jugadores.aviso(j, "Los poderes sólo se cambian en el Altar del refugio", "mal")
		return
	end
	-- Un exclusivo recién comprado se une la primera vez sin pagar monedas ni esperar.
	local estrena = Config.Pases[familia] ~= nil and (p.experiencia[familia] or 0) == 0
	if p.poder ~= "" and not estrena then
		local falta = p.proximoCambio - os.time()
		if falta > 0 then
			Jugadores.aviso(j, `El altar descansa: podrás cambiar de poder en {math.ceil(falta / 60)} min`, "mal")
			return
		elseif p.monedas < Config.Altar.Monedas then
			Jugadores.aviso(j, `Cambiar de poder cuesta {Config.Altar.Monedas} monedas`, "mal")
			return
		end
		Jugadores.gastar(p, Config.Altar.Monedas)
	end
	if p.poder ~= "" then
		p.proximoCambio = if p.prueba == "todo" or p.prueba == "prestado" then 0 else os.time() + Config.Altar.Espera
		Mochila.poner(j, p.poder, 0)
	end
	p.poder = familia
	Jugadores.rotular(e, familia)
	Jugadores.publicar(e)
	Mochila.empunar(j, familia)
	e.quieto = os.clock() + 1.6 -- lo que dura el ritual
	Jugadores.aviso(j, `🔮 {f.nombre} ahora vive en ti`, "nivel")
	Combate.efecto("vincular", pos, { quien = j.UserId, familia = familia, rareza = p.reliquias[familia], pos = altar, despierta = Config.despertar(table.concat(p.reworks[familia])) })
end

-- Capas, cascos y hombreras de jefe: jefe = "" se lo quita.
local function ponerse(j: Player, puesto: unknown, jefe: unknown)
	local e = Jugadores.estado(j)
	if not e or type(puesto) ~= "string" or type(jefe) ~= "string" or not Jugadores.permitir(e, "Ponerse", 0.15) then
		return
	end
	local p = e.partida
	if not p.puesto[puesto] or (jefe ~= "" and not p.equipo[puesto .. "|" .. jefe]) then
		return
	end
	p.puesto[puesto] = jefe
	Jugadores.ajustarVida(e)
	Jugadores.publicar(e)
end

-- Runas de jefe: pone la de `jefe` en ese lugar ("" lo deja vacío). No puede quedar la misma en dos: si estaba en otro, cambian de sitio.
local function ponerRuna(j: Player, ranura: unknown, jefe: unknown)
	local e = Jugadores.estado(j)
	if not e or type(ranura) ~= "number" or type(jefe) ~= "string" or not Jugadores.permitir(e, "Runa", 0.15) then
		return
	end
	local p = e.partida
	if not math.isfinite(ranura) or ranura % 1 ~= 0 or ranura < 1 or ranura > Runas.lugares(p.nivel) then
		return
	end
	local ya = if jefe ~= "" then table.find(p.ranuras, jefe) else nil
	if p.ranuras[ranura] == jefe or (jefe ~= "" and not p.runas[jefe]) then
		return
	end
	if os.clock() - e.entidad.peleando < Config.PvP.EnCombate then -- como las armas
		Jugadores.aviso(j, "No puedes cambiar de runa peleando con otro jugador", "mal")
		return
	end
	if ya then
		p.ranuras[ya] = p.ranuras[ranura]
	end
	p.ranuras[ranura] = jefe
	Jugadores.cambiaronRunas(e)
end

local function ajustar(j: Player, ajuste: unknown, valor: unknown)
	local e = Jugadores.estado(j)
	if not e or not Jugadores.permitir(e, "Ajustar", 0.1) then
		return
	end
	local a = e.partida.ajustes
	if ajuste == "meme" and type(valor) == "string" and (valor == "sorpresa" or Config.meme(valor)) then
		a.meme = valor
	elseif ajuste == "idioma" and type(valor) == "string" and Config.Idiomas[valor] then
		a.idioma = valor
	elseif ajuste == "novedades" and valor == #Novedades then
		e.partida.novedades = #Novedades
		if e.partida.antes then -- está probando: que tampoco le salga en la suya
			e.partida.antes.novedades = #Novedades
		end
	elseif type(valor) == "boolean" then
		if ajuste == "musica" then
			a.musica = valor
		elseif ajuste == "destellos" then
			a.destellos = valor
		elseif ajuste == "oirMemes" then
			a.oirMemes = valor
		end
	end
	Jugadores.publicar(e)
end

function Refugio.iniciar(mapa: Mapa.Datos)
	altar = mapa.altar
	Remotos.SubirAtributo.OnServerEvent:Connect(subirAtributo)
	Remotos.Mejorar.OnServerEvent:Connect(mejorar)
	Remotos.Evolucionar.OnServerEvent:Connect(evolucionar)
	Remotos.Comprar.OnServerEvent:Connect(comprar)
	Remotos.Vincular.OnServerEvent:Connect(vincular)
	Remotos.Ponerse.OnServerEvent:Connect(ponerse)
	Remotos.Runa.OnServerEvent:Connect(ponerRuna)
	Remotos.Ajustar.OnServerEvent:Connect(ajustar)
end

return Refugio
