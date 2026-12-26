--!strict
-- Lo que el menú sabe del jugador y las cuentas que comparten varias pestañas (las mismas que hace el servidor).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Sitios = require(Compartido:WaitForChild("Sitios"))
local Interfaz = require(script.Parent.Parent:WaitForChild("Interfaz"))

local yo = Players.LocalPlayer
local Datos = {}
Datos.reliquias = {} :: { [string]: number } -- familia -> en qué paso va (1 a 9: ver Botin)
Datos.equipo = {} :: { [string]: boolean } -- "cabeza|JefePiedra"

function Datos.num(nombre: string): number
	local v = yo:GetAttribute(nombre)
	return if type(v) == "number" then v else 0
end
function Datos.txt(nombre: string): string
	local v = yo:GetAttribute(nombre)
	return if type(v) == "string" then v else ""
end
local num, txt = Datos.num, Datos.txt

-- Un % con las cifras justas: 70, 3.5, 0.005.
function Datos.pct(p: number): string
	return string.format("%.3g%%", p)
end
function Datos.corto(n: number): string -- 14.30 -> "14.3", 6.00 -> "6"
	return (string.gsub(string.format(if n < 1 then "%.2f" else "%.1f", n), "%.?0+$", ""))
end

-- La misión de ahora, con el botón de tu aparato en vez de [poder], [golpe] o [menu] (las mismas pistas que el letrero de la pantalla de juego).
local PISTAS: { [string]: { [string]: string } } = {
	pc = { poder = "(tecla 2 o F)", golpe = "haz clic para golpear", menu = "(tecla M)" },
	tactil = { poder = "(tócalo en la barra de abajo)", golpe = "toca la pantalla para golpear", menu = "(botón Menú)" },
	mando = { poder = "(L1/R1)", golpe = "aprieta R2 para golpear", menu = "(cruceta abajo)" },
}
function Datos.mision(): string
	local p = UserInputService.PreferredInput
	local pistas = PISTAS[if p == Enum.PreferredInput.Touch then "tactil" elseif p == Enum.PreferredInput.Gamepad then "mando" else "pc"]
	local t = string.gsub(Datos.txt("Mision"), "%[(%a+)%]", pistas)
	return (string.gsub(t, "^[\128-\255%s]+", "")) -- sin el emoji del principio: aquí lleva su dibujo
end
-- Cuántos llevas de ese objeto.
function Datos.objetos(id: string): number
	return Datos.num("Obj_" .. id)
end

-- Las armas (o los poderes) de tu colección, en orden: primero las tuyas, después las que faltan.
-- Las exclusivas que no tienes no salen como «te falta»: viven en la Tienda.
function Datos.todas(tipo: string): { string }
	local lista = {}
	for _, tengo in { true, false } do
		for _, familia in Habilidades.Orden do
			local fam = Habilidades.Familias[familia]
			if fam.tipo == tipo and (Datos.reliquias[familia] ~= nil) == tengo and (tengo or fam.origen ~= "pase") then
				table.insert(lista, familia)
			end
		end
	end
	return lista
end
function Datos.mias(tipo: string?): { string }
	local lista = {}
	for _, familia in Habilidades.Orden do
		if Datos.reliquias[familia] and (tipo == nil or Habilidades.Familias[familia].tipo == tipo) then
			table.insert(lista, familia)
		end
	end
	return lista
end
function Datos.esActual(familia: string): boolean
	return Interfaz.equipada("arma") == familia or Interfaz.equipada("poder") == familia
end
function Datos.equipada(tipo: string): (string?, number)
	return Interfaz.equipada(tipo)
end

-- De dónde sale una reliquia que no tienes.
function Datos.deDonde(familia: string): string
	for _, tipo in Config.OrdenJefes do
		local jefe = Config.Enemigos[tipo].jefe
		if jefe and jefe.poder == familia then
			return `Sólo lo suelta: {Config.Enemigos[tipo].nombre}`
		end
	end
	local origen = Habilidades.Familias[familia].origen
	return if origen == "pase" then "Exclusivo: está en la Tienda" elseif origen == "escondida" then "Arma escondida: mira Mapa → Secretos" else "Sale en cofres y jefes"
end

-- ¿Estoy junto al altar del refugio?
function Datos.junto(): boolean
	local mapa, c = workspace:FindFirstChild("Mapa"), yo.Character
	local a = mapa and mapa:FindFirstChild("AltarPoderes")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return a ~= nil and r ~= nil and a:IsA("BasePart") and r:IsA("BasePart") and (a.Position - r.Position).Magnitude <= Config.Altar.Radio
end

-- El botón principal de una reliquia: qué dice, de qué color y si sirve apretarlo.
export type Accion = { texto: string, estilo: string, sirve: boolean, monedas: number?, nota: string? }
function Datos.accion(familia: string): Accion
	local f = Habilidades.Familias[familia]
	if not Datos.reliquias[familia] then
		return { texto = "NO LA TIENES", estilo = "Apagado", sirve = false, nota = Datos.deDonde(familia) }
	end
	if f.tipo == "arma" then
		if Datos.equipada("arma") == familia then
			return { texto = "EQUIPADA", estilo = "Verde", sirve = false }
		end
		return { texto = "EQUIPAR", estilo = "Oro", sirve = true }
	end
	-- Un poder vive en ti: sólo se cambia en el altar, cuesta y el altar descansa. Cada poder conserva su nivel.
	local actual = Datos.equipada("poder")
	local falta = num("CambioPoder") - workspace:GetServerTimeNow()
	local estrena = Config.Pases[familia] ~= nil and num("Rel" .. familia) <= 1 and num("RelExp" .. familia) == 0
	if familia == actual then
		return { texto = "UNIDO A TI", estilo = "Verde", sirve = false }
	elseif not Datos.junto() then
		return { texto = "VE AL ALTAR", estilo = "Apagado", sirve = true, nota = "El poder se cambia en el Altar del refugio" }
	elseif actual and estrena then
		return { texto = "UNIR GRATIS", estilo = "Turq", sirve = true }
	elseif actual and falta > 0 then
		return { texto = `ESPERA {math.ceil(falta / 60)} MIN`, estilo = "Apagado", sirve = true, nota = "El altar está descansando" }
	elseif actual then
		return { texto = "UNIR", estilo = "Turq", sirve = true, monedas = Config.Altar.Monedas }
	end
	return { texto = "UNIR", estilo = "Turq", sirve = true }
end

-- ===== Ataques =====
-- Lo que suman tus runas puestas, con la misma cuenta que hace el servidor.
local function conRunas(campo: string): number
	local tiene: { [string]: number }, puestas: { string } = {}, {}
	for i = 1, #Config.RanurasRuna do
		local jefe = txt("Ranura" .. i)
		puestas[i], tiene[jefe] = jefe, num("Runa_" .. jefe)
	end
	return Runas.suma(num("Nivel"), tiene, puestas, campo)
end
local QUE_HACE: { [string]: string } = { quemar = "Quema", lento = "Frena", congelar = "Congela", aturdir = "Aturde", elevar = "Levanta" }
export type Dato = { icono: string, nombre: string, valor: number, texto: string }
-- Qué tan fuerte es un ataque con ese rework.
function Datos.ataque(familia: string, i: number, rework: number): { Dato }
	local f, paso = Habilidades.Familias[familia], Datos.reliquias[familia] or 1
	local r = Botin.de(familia, paso)
	local h = Botin.con(familia, f.habilidades[i], paso, rework)
	local lista: { Dato } = {}
	local function pon(icono: string, nombre: string, valor: number, t: string)
		table.insert(lista, { icono = icono, nombre = nombre, valor = valor, texto = t })
	end
	local dano = h.dano * r.dano * Config.fuerza(num(if f.tipo == "arma" then "AtrArma" else "AtrPoder"), num("Rel" .. familia), rework)
		* (1 + conRunas("fuerza") + conRunas(f.tipo))
	pon("Fuerza", "Daño", dano, tostring(math.floor(dano + 0.5)) .. (if h.golpes then ` x{h.golpes}` else ""))
	local area = if h.forma == "cono" then h.alcance else h.radio
	pon("Poder", "Área", area, Datos.corto(area))
	if h.alcance > 0 and h.forma ~= "cono" then
		pon("Fijar", "Alcance", h.alcance, Datos.corto(h.alcance))
	end
	local hace, dura = if h.efecto then QUE_HACE[h.efecto] else nil, h.duracion
	if hace and dura then
		pon(familia, hace, dura, `{Datos.corto(dura)} s`)
	end
	local espera = h.espera * r.espera
	pon("Velocidad", if i == 1 then "Entre golpes" else "Recarga", espera, `{Datos.corto(espera)} s`)
	if h.energia > 0 then
		pon("Energia", "Energía", h.energia, tostring(h.energia))
	end
	return lista
end
function Datos.rework(familia: string, i: number): number
	return Config.reworkDe(yo:GetAttribute("Rework" .. familia), i)
end
-- Por qué todavía no se puede despertar ese ataque (nil = ya se puede).
function Datos.faltaParaDespertar(familia: string, i: number): string?
	local f, rareza = Habilidades.Familias[familia], Datos.reliquias[familia]
	local rework = Datos.rework(familia, i)
	local sig = Config.Reliquia.Rework[rework + 1]
	if not rareza or not sig then
		return nil
	end
	local nivel, pide = num("Rel" .. familia), Config.nivelQuePide(rareza, i, rework + 1)
	return if i > num("Abre" .. familia) then `Primero ábrelo: nivel {Config.nivelQuePide(rareza, i, 0)} de {f.corto}`
		elseif nivel < pide then `Pide nivel {pide} de {f.corto} (vas en el {nivel}): úsalo más`
		elseif num("Esencias") < sig.esencias then "Te faltan esencias: las sueltan los jefes"
		elseif num("Monedas") < sig.monedas then "Te faltan monedas"
		else nil
end

-- Por qué todavía no puede subir de categoría en la forja (nil = ya puede).
function Datos.faltaParaEvolucionar(familia: string): string?
	local f, paso = Habilidades.Familias[familia], Datos.reliquias[familia]
	if not paso then
		return "Todavía no la tienes"
	end
	local pide, nivel = Botin.siguiente(familia, paso), num("Rel" .. familia)
	if not pide then
		return if paso >= Botin.FINAL then "Ya está en su forma final" elseif f.tipo == "arma" then "Sube sola, con tu mejor arma ganada jugando" else "Sube solo, con tu mejor poder ganado jugando"
	end
	return if nivel < pide.nivel then `Pide nivel {pide.nivel} de {f.corto} (vas en el {nivel}): úsalo más`
		elseif num("Esencias") < pide.esencias then "Te faltan esencias: las sueltan los jefes"
		elseif num("Monedas") < pide.monedas then "Te faltan monedas"
		else nil
end

-- ===== Jefes y runas =====
-- ¿Es un arma viva que todavía no es tuya? La primera vez que la vences te la quedas.
function Datos.porGanar(tipo: string): boolean
	local jefe = Config.Enemigos[tipo].jefe
	return jefe ~= nil and Config.Escondidas[jefe.poder] ~= nil and Datos.reliquias[jefe.poder] == nil
end
function Datos.suerte(): number
	return 1 + num("SuerteRunas")
end
-- Tus % de hoy contra ese jefe peleando solo, y si te falta alguna pieza suya.
function Datos.reales(tipo: string): ({ [string]: number }, boolean)
	local falta = false
	for _, puesto in Config.Puestos do
		falta = falta or (Config.Equipo[tipo] ~= nil and not Datos.equipo[puesto .. "|" .. tipo])
	end
	return Botin.reales(Botin.tiradas(tipo, Datos.suerte(), num("Intentos" .. tipo), num("Faltas" .. tipo), num("Runa_" .. tipo), falta, Datos.porGanar(tipo))), falta
end
function Datos.runaAhora(jefe: string): number -- % de que hoy te caiga su runa
	return Botin.tiradas(jefe, Datos.suerte(), 0, num("Faltas" .. jefe), num("Runa_" .. jefe), false).runa
end
function Datos.runaPuestaEn(jefe: string): number -- en qué lugar la llevas (0 = en ninguno)
	for i = 1, #Config.RanurasRuna do
		if txt("Ranura" .. i) == jefe then
			return i
		end
	end
	return 0
end
function Datos.vencido(tipo: string): boolean
	return num("Vencido" .. tipo) > 0
end

-- ¿Ya sabes que ese lugar existe?
function Datos.conocido(s: Sitios.Sitio): boolean
	return not s.secreto or (s.tipo ~= nil and Datos.vencido(s.tipo))
end
-- El lugar que más te conviene hoy: el siguiente jefe que te falta vencer, si ya tienes su nivel; si no, el campamento más fuerte que puedas.
function Datos.conviene(): string
	local nivel = num("Nivel")
	local campo = Sitios.Todos[1].id
	for _, s in Sitios.Todos do
		if s.nivel > 0 and s.nivel <= nivel and not s.roja then
			if s.clase == "campamento" then
				campo = s.id
			elseif s.clase == "jefe" and Datos.conocido(s) and s.tipo and not Datos.vencido(s.tipo) then
				return s.id
			end
		end
	end
	return campo
end

return Datos
