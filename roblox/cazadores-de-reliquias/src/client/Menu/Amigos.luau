--!strict
-- La mitad AMIGOS de la pestaña Mapa: quién está jugando en tu partida y dónde anda; tu fiesta, a quién invitas y el botón que te lleva con él.
-- Primero quien te invitó, luego tu fiesta, tus amigos de Roblox y los demás.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Sitios = require(Compartido:WaitForChild("Sitios"))
local Fiesta = require(script.Parent.Parent:WaitForChild("Fiesta"))
local Idioma = require(script.Parent.Parent:WaitForChild("Idioma"))
local Invita = require(script.Parent.Parent:WaitForChild("Invita"))
local Mano = require(script.Parent.Parent:WaitForChild("Mano"))
local Rastro = require(script.Parent.Parent:WaitForChild("Rastro"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local yo = Players.LocalPlayer
local Amigos = {}
local ALTO = 58 -- cada renglón, con su aire

-- "invita" (te invitó), "mio" (va en tu fiesta), "otra" (ya trae la suya), "espera" (falta que conteste), "llena" (ya no caben) o "libre"
local function estado(j: Player): string
	local id = j.UserId
	return if Fiesta.meInvita(id) then "invita"
		elseif Config.juntos(yo, j) then "mio"
		elseif j:GetAttribute("Fiesta") ~= nil then "otra"
		elseif Fiesta.espera(id) then "espera"
		elseif Fiesta.somos() >= Config.Fiesta.Tope then "llena"
		else "libre"
end
local TURNO: { [string]: number } = { invita = 0, mio = 1 }
local function gente(): { Player }
	local lista, turno = {}, {} :: { [Player]: number }
	for _, j in Players:GetPlayers() do
		if j ~= yo then
			table.insert(lista, j)
			turno[j] = TURNO[estado(j)] or (if Fiesta.amigo(j.UserId) then 2 else 3)
		end
	end
	table.sort(lista, function(a: Player, b: Player): boolean
		return if turno[a] ~= turno[b] then turno[a] < turno[b] else a.UserId < b.UserId
	end)
	return lista
end
-- Por dónde anda, sin delatar a nadie: que está en la zona roja (o saliendo de una pelea ahí) sólo se dice de los de tu fiesta. A quien no
-- conoces tampoco se le dicen las ruinas ni la orilla: si se dijeran, «Explorando» querría decir zona roja.
local function dondeAnda(j: Player): string
	local r = if j.Character then j.Character:FindFirstChild("HumanoidRootPart") else nil
	if not r or not r:IsA("BasePart") then
		return "Reapareciendo"
	end
	local z, mio = Sitios.zonaDe(r.Position), Config.juntos(yo, j)
	if not z or (not mio and (z == Config.ZonaRoja or j:GetAttribute("Expuesto") == true)) then
		return "Explorando"
	elseif (z == Config.Ruinas or z == Config.Orilla) and not mio and not Fiesta.amigo(j.UserId) then
		return "Explorando"
	end
	return if z == Config.Pueblo then "Refugio" elseif z == Config.ZonaRoja then "Zona roja" else Kit.sinEmoji(z.nombre)
end

function Amigos.firma(): string
	local t = { `amigos {Fiesta.somos()} {Invita.puede()} {Rastro.quien()}` }
	for _, j in gente() do
		table.insert(t, `{j.UserId} {estado(j)} {Fiesta.amigo(j.UserId)} {Fiesta.seVe(j)}`)
	end
	return table.concat(t, "|")
end

local function renglon(ctx: Kit.Ctx, s: Instance, l: Kit.Limpia, y: number, w: number, j: Player)
	local id, va, amigo = j.UserId, estado(j), Fiesta.amigo(j.UserId)
	local c = Kit.caja(s, 0, y, w, ALTO - 4)
	c.Name = "Persona_" .. id
	Kit.pieza(c, "Tarjeta", 0, 0, w, ALTO - 4)
	if va == "mio" or va == "invita" then
		Kit.pieza(c, "TarjetaFilo", 0, 0, w, ALTO - 4, if va == "mio" then Kit.TURQUESA else Kit.ORO)
	end
	local _, familia = Mano.enUso(j)
	Kit.icono(c, familia or "Espada", 8, 11, 32)
	local x = w - 5
	local function boton(nombre: string, estilo: string, t: string, f: () -> ()) -- de la orilla derecha hacia adentro
		local ancho = (utf8.len(Idioma.di(t)) or 0) * 16 + 20
		x -= ancho
		local b = Kit.boton(c, estilo, x, 5, ancho, 44, f)
		b.Name = `{nombre}_{id}`
		Kit.titulo(b, t, 0, 11, ancho, if estilo == "Oro" then Kit.TINTA else Kit.BLANCO)
		x -= 6
	end
	local function nota(t: string)
		x -= 118
		Kit.texto(c, t, x, 18, 112, 18, 16, Kit.TENUE, "der")
	end
	if va == "invita" then
		boton("No", "Piedra", "NO", function()
			Fiesta.contestar(id, false)
			ctx.refrescar()
		end)
		boton("Aceptar", "Verde", "ACEPTAR", function()
			Fiesta.contestar(id, true)
			ctx.refrescar()
		end)
	else
		if va == "libre" then
			boton("Invitar", "Oro", "INVITAR", function()
				Fiesta.invitar(id)
			end)
		elseif va == "espera" then
			nota("Esperando…")
		elseif va == "otra" then
			nota("En otra fiesta")
		end
		if Fiesta.seVe(j) then
			if Rastro.quien() == id then
				boton("Dejar", "Rojo", "DEJAR", function()
					Rastro.guiar(nil)
					ctx.refrescar()
				end)
			else
				boton("Guiame", "Piedra", "GUÍAME", function()
					Rastro.con(id)
					ctx.cerrar() -- a caminar: el rastro ya está en el piso
				end)
			end
		end
	end
	local nombre = Kit.texto(c, "", 48, 7, x - 50, 23, 20, if va == "mio" then Kit.TURQUESA else Kit.BLANCO)
	nombre.Text, nombre.Name = j.DisplayName, "Nombre" -- su nombre, tal cual
	local debajo = Kit.texto(c, "", 48, 30, x - 50, 18, 15, Kit.CLARO)
	debajo.Name = "Anda"
	local revisa = 0
	l.cada(function(_, ahora)
		if ahora > revisa then
			revisa = ahora + 0.4
			local nivel = j:GetAttribute("Nivel")
			local dice = `Nv {if type(nivel) == "number" then nivel else 1} · {dondeAnda(j)}`
			debajo.Text = Idioma.di(if va == "invita" then "Te invita a su fiesta" elseif amigo then "Amigo · " .. dice else dice)
		end
	end)
end

-- `bajada`: cuánto has bajado la lista; si se repinta (alguien llegó o se fue), se queda donde ibas.
export type Bajada = { baja: number }
function Amigos.dibujar(ctx: Kit.Ctx, f: Frame, l: Kit.Limpia, w: number, h: number, bajada: Bajada)
	Kit.pieza(f, "Losa", 0, 0, w, h)
	local somos, lista = Fiesta.somos(), gente()
	local y = 42
	if somos > 0 then
		Kit.icono(f, "Amigos", 12, y, 32)
		local letras = (utf8.len(Idioma.di("TU FIESTA")) or 0) * 16
		Kit.arcade(f, "TU FIESTA", 52, y + 9, letras, 16, Kit.TURQUESA)
		Kit.texto(f, `{somos} de {Config.Fiesta.Tope}`, 52 + letras + 14, y + 7, 80, 20, 18, Kit.CLARO).Name = "Cuantos"
		local ancho = (utf8.len(Idioma.di("SALIR")) or 0) * 16 + 24
		local b = Kit.boton(f, "Rojo", w - 14 - ancho, y - 4, ancho, 44, function()
			Fiesta.salir()
		end)
		b.Name = "SalirDeLaFiesta"
		Kit.rotulo(b, "SALIR", Kit.BLANCO)
	else
		Kit.texto(f, "Invita a alguien a tu fiesta: entre ustedes no se hacen daño, ni en la zona roja, y en el mapa ves por dónde anda cada quien.", 14, y - 2, w - 28, 42, 17, Kit.CLARO, nil, true)
	end
	y += 46
	local puede = Invita.puede()
	local alto = #lista * ALTO + (if #lista == 0 then 44 else 0) + (if puede then 60 else 0)
	local s = Kit.lista(f, 12, y, w - 24, h - y - 12, alto)
	s.Name = "Gente"
	local ancho = w - 24 - 10
	local van = 0
	if #lista == 0 then
		Kit.texto(s, "No hay nadie más en esta partida.", 0, 10, ancho, 24, 18, Kit.TENUE, "centro")
		van = 44
	end
	for _, j in lista do
		renglon(ctx, s, l, van, ancho, j)
		van += ALTO
	end
	if puede then -- a los que no están aquí
		local letras = (utf8.len(Idioma.di("INVITAR AMIGOS")) or 0) * 16 + 28
		local b = Kit.boton(s, "Turq", (ancho - letras) / 2, van + 4, letras, 50, Invita.abrir)
		b.Name = "InvitarAmigos"
		Kit.rotulo(b, "INVITAR AMIGOS", Kit.TINTA)
	end
	s.CanvasPosition = Vector2.new(0, bajada.baja)
	l.con(s:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		bajada.baja = s.CanvasPosition.Y
	end))
end

return Amigos
