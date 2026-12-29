--!strict
-- El idioma de cada quien. El juego está escrito en español, y así se queda en el código y en el servidor: cada texto se traduce al pintarlo, con
-- las parejas de `Ingles` o las de `Portugues`. A quién le toca cada idioma lo dice primero/Lengua, que también lo usa la portada.
--
-- `Idioma.di(texto)` da el texto como hay que pintarlo; decirlo dos veces no hace nada. Las funciones que escriben (Kit, Piezas, Interfaz) ya lo
-- hacen: sólo quien mida un texto (letras, renglones) tiene que pasarlo por aquí antes de medirlo.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local Lengua = require(ReplicatedFirst:WaitForChild("Lengua"))

local yo = Players.LocalPlayer
local Idioma = {}

-- ===== Las parejas =====
local PAREJAS: { [string]: string } = { en = "Ingles", pt = "Portugues" } -- qué módulo trae las de cada idioma
local Y: { [string]: string } = { en = "and", pt = "e" }
local suyo = "es" -- en cuál lo ve
type Molde = { pide: string, pedazo: string, da: string, peso: number, junta: boolean } -- un texto con huecos: «Vence a {1} enemigos»
local TEXTOS: { [string]: string } = {}
local ALTOS: { [string]: string } = {} -- lo mismo, escrito en mayúsculas
local moldes: { Molde } = {}
local alistado = false

local ALTAS: { [string]: string } = {
	["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ñ"] = "Ñ", ["ü"] = "Ü",
	["à"] = "À", ["â"] = "Â", ["ê"] = "Ê", ["ô"] = "Ô", ["ã"] = "Ã", ["õ"] = "Õ", ["ç"] = "Ç",
}
local BAJAS: { [string]: string } = {}
for baja, alta in ALTAS do
	BAJAS[alta] = baja
end
-- Mayúsculas de verdad: string.upper no sube las letras con acento.
function Idioma.mayusculas(t: string): string
	return (string.gsub(string.upper(t), "[\195][\128-\191]", ALTAS))
end

local function molde(es: string, en: string): Molde
	local pide, pedazo, peso, desde = "^", "", 0, 1
	while true do
		local a, b = string.find(es, "{#?%d}", desde)
		local fijo = string.sub(es, desde, if a then a - 1 else #es)
		pide ..= (string.gsub(fijo, "%p", "%%%0"))
		peso += #fijo
		if #fijo > #pedazo then
			pedazo = fijo
		end
		if not (a and b) then
			break
		end
		pide ..= if b - a == 3 then "([%d.,:]+)" elseif b == #es then "(.+)" else "(..-)"
		desde = b + 1
	end
	return { pide = pide .. "$", pedazo = pedazo, da = en, peso = peso, junta = string.find(es, " · ", 1, true) ~= nil }
end
-- Los huecos se numeran como salen en el otro idioma: aquí se guarda en qué orden vienen en el español.
local function ordenar(es: string, en: string): string
	local orden, n = {}, 0
	for cual in string.gmatch(es, "{#?(%d)}") do
		n += 1
		orden[cual] = n
	end
	local function pon(tal: string, cual: string): string
		return `\{{tal}{orden[cual] or 0}}`
	end
	return (string.gsub(en, "{(=?)(%d)}", pon :: any))
end
local function alistar()
	alistado = true
	local parejas = (require :: any)(script.Parent:WaitForChild(PAREJAS[suyo] or PAREJAS.en)) :: { [string]: string }
	for es, en in parejas do
		if string.find(es, "{", 1, true) then
			table.insert(moldes, molde(es, ordenar(es, en)))
		else
			TEXTOS[es] = en
			if #es <= 40 then
				ALTOS[Idioma.mayusculas(es)] = Idioma.mayusculas(en)
			end
		end
	end
	table.sort(moldes, function(a: Molde, b: Molde): boolean -- el que más dice, primero
		return if a.peso == b.peso then a.pide < b.pide else a.peso > b.peso
	end)
end

-- ===== Traducir =====
type Hecho = { en: string, bien: boolean }
local hechos: { [string]: Hecho } = {} -- lo ya traducido: casi todo se vuelve a pintar muchas veces
local cuantos = 0
local TOPE = 1500
local traducir: (string) -> (string, boolean)

local function deMolde(m: Molde, t: string): (string?, boolean)
	local huecos = { string.match(t, m.pide) }
	if #huecos == 0 then
		return nil, false
	end
	local bien = true
	local function pon(tal: string, cual: string): string
		local suyo = tostring(huecos[tonumber(cual) or 0] or "")
		if tal == "=" then
			return suyo
		end
		local dice, si = traducir(suyo)
		bien = bien and si
		return dice
	end
	local en = string.gsub(m.da, "{(=?)(%d)}", pon :: any)
	return en, bien
end
-- Tal cual, o con el molde que más diga.
local function buscar(t: string): (string?, boolean)
	local ya = TEXTOS[t]
	if ya then
		return ya, true
	end
	local casi: string? = nil
	local junta = string.find(t, " · ", 1, true) ~= nil -- son dos cosas: un hueco no se traga el punto que las separa
	for _, m in moldes do
		if (m.junta or not junta) and string.find(t, m.pedazo, 1, true) then
			local en, bien = deMolde(m, t)
			if en and bien then
				return en, true
			end
			casi = casi or en
		end
	end
	return casi, false
end
-- «vence a 8 momias» es «Vence a 8 momias» con minúscula: la primera letra se cambia, y en el inglés también.
local function otraLetra(t: string): string?
	local dos = string.sub(t, 1, 2)
	local con: string? = ALTAS[dos] or BAJAS[dos]
	if con then
		return con .. string.sub(t, 3)
	end
	local una = string.sub(t, 1, 1)
	local alta, baja = string.upper(una), string.lower(una)
	return if alta == baja then nil else (if una == baja then alta else baja) .. string.sub(t, 2)
end
-- Cuántos bytes de adelante son un emoji o espacios.
local function adorno(t: string): number
	local n = 0
	while n < #t do
		local largo = utf8.len(t, n + 1, n + 1)
		if not largo then
			break
		end
		local c = utf8.codepoint(t, n + 1)
		if c == 32 or c == 0xFE0F or c == 0x200D or (c >= 0x2190 and c ~= 0x2212) then
			n += #utf8.char(c)
		else
			break
		end
	end
	return n
end
-- «Raro · +12% de daño · recarga 5% antes»: cada pedazo por su lado (o de dos en dos, si así vienen en las parejas).
local function pedazos(t: string, junta: string): (string, boolean)
	local partes, dice, bien, i = string.split(t, junta), {}, true, 1
	while i <= #partes do
		local dos, si = nil, false
		if i < #partes and #partes > 2 then
			dos, si = buscar(partes[i] .. junta .. partes[i + 1])
		end
		if dos and si then
			table.insert(dice, dos)
			i += 2
		else
			local uno, tambien = traducir(partes[i])
			bien = bien and tambien
			table.insert(dice, uno)
			i += 1
		end
	end
	return table.concat(dice, junta), bien
end
-- Por dónde más se puede partir un texto: con qué termina la primera parte.
local CORTES = { ":", ".", "!", "?", "…" }
local function armar(t: string): (string, boolean)
	local en, bien = buscar(t)
	if en and bien then
		return en, true
	end
	local casi = en
	local function sirve(dice: string, si: boolean): boolean
		if si then
			casi = dice
			return true
		end
		if not casi and dice ~= t then
			casi = dice
		end
		return false
	end
	local otra = otraLetra(t)
	if otra then
		local q, si = buscar(otra)
		if q and sirve(otraLetra(q) or q, si) then
			return casi :: string, true
		end
	end
	if #t <= 60 and not string.find(t, "%l") and ALTOS[t] then -- (sin minúsculas)
		return ALTOS[t], true
	end
	local n = adorno(t)
	if n > 0 then
		local q, si = traducir(string.sub(t, n + 1))
		if sirve(string.sub(t, 1, n) .. q, si) then
			return casi :: string, true
		end
	end
	-- entre signos
	for _, s in { { "^«(.+)»$", '"', '"' }, { "^«(.+)»%.$", '"', '".' }, { "^¡(.+)!$", "", "!" }, { "^¿(.+)%?$", "", "?" }, { "^%((.+)%)$", "(", ")" }, { "^(.+)%.$", "", "." }, { "^(.+)!$", "", "!" }, { "^(.+):$", "", ":" }, { "^(.+)%s+$", "", " " } } do
		local dentro = string.match(t, s[1])
		if dentro then
			local q, si = traducir(dentro)
			if sirve(s[2] .. q .. s[3], si) then
				return casi :: string, true
			end
		end
	end
	-- con un número por delante o por detrás: «3 monedas», «Runa de Roca II», «Poción de vida x3», «… (2/5)»
	local cuenta, resto = string.match(t, "^([+−×]*%d[%d.,:/]*%%?%s?)(.+)$")
	if cuenta and resto then
		local q, si = traducir(resto)
		if sirve(cuenta .. q, si) then
			return casi :: string, true
		end
	end
	for _, forma in { "^(.-)(%s%([%d%s/.,]+%))$", "^(.-)(%s[IVX]+)$", "^(.-)(%s[x×+]?%d[%d.,:/]*%%?)$" } do
		local antes, cola = string.match(t, forma)
		if antes and cola and antes ~= "" then
			local q, si = traducir(antes)
			if sirve(q .. cola, si) then
				return casi :: string, true
			end
		end
	end
	local fuera, dentro = string.match(t, "^(.-)%s%(([^()]+)%)$")
	if fuera and dentro and fuera ~= "" then
		local a, si = traducir(fuera)
		local b, tambien = traducir(dentro)
		if sirve(`{a} ({b})`, si and tambien) then
			return casi :: string, true
		end
	end
	-- una lista: «Espada, Lanza, Martillo», «Secreto y Divino»
	if string.find(t, ", ", 2, true) then
		local dice, todas = {}, true
		for _, x in string.split(t, ", ") do
			local q, si = traducir(x)
			todas = todas and si
			table.insert(dice, q)
		end
		if todas then
			return table.concat(dice, ", "), true
		end
	end
	local uno, otro = string.match(t, "^(.-) y (.+)$")
	if uno and otro and uno ~= "" then
		local a, si = traducir(uno)
		local b, tambien = traducir(otro)
		if si and tambien then
			return `{a} {Y[suyo] or Y.en} {b}`, true
		end
	end
	-- por partes
	for _, junta in { "\n", " · ", " → ", "  " } do
		if string.find(t, junta, 2, true) then
			local q, si = pedazos(t, junta)
			sirve(q, si)
			return casi or t, si
		end
	end
	for _, corte in CORTES do
		local a, b = string.find(t, corte .. " ", 1, true)
		while a and b and b < #t do
			local q, si = traducir(string.sub(t, 1, b - 1))
			if si or q ~= string.sub(t, 1, b - 1) then
				local r, tambien = traducir(string.sub(t, b + 1))
				if sirve(q .. " " .. r, si and tambien) then
					return casi :: string, true
				end
			end
			a, b = string.find(t, corte .. " ", b + 1, true)
		end
	end
	return casi or t, false
end
function traducir(t: string): (string, boolean)
	-- números, signos, una tecla («E», «0.3 s»), «III» (de lo que no trae dos letras juntas, sólo «c/u» quiere decir algo)
	if (not string.find(t, "[%a\195][%a\128-\195]") and not string.find(t, "c/u", 1, true)) or string.find(t, "^[IVX]+$") then
		return t, true
	end
	local ya = hechos[t]
	if ya then
		return ya.en, ya.bien
	end
	if cuantos >= TOPE then
		table.clear(hechos)
		cuantos = 0
	end
	local en, bien = armar(t)
	hechos[t] = { en = en, bien = bien }
	cuantos += 1
	return en, bien
end

-- ===== De quién es cada idioma =====
Idioma.propio = Lengua.propio -- quien haga un ScreenGui, un BillboardGui o un SurfaceGui con letras lo pasa por aquí
function Idioma.cual(): string
	return suyo
end
function Idioma.di(t: string): string
	if suyo == "es" or t == "" then
		return t
	end
	if not alistado then
		alistar()
	end
	local en = traducir(t)
	if en ~= t then
		Idioma.ya(en)
	end
	return en
end
-- Esto ya está como hay que pintarlo (lo armó el código con pedazos traducidos).
function Idioma.ya(t: string): string
	if suyo ~= "es" and not hechos[t] and not TEXTOS[t] then
		hechos[t] = { en = t, bien = true }
		cuantos += 1
	end
	return t
end
-- Para lo que se queda mucho rato en pantalla o en el mundo: si se cambia de idioma, se vuelve a escribir solo.
function Idioma.pon(l: TextLabel | TextButton, t: string)
	l.Text = Idioma.di(t)
	if string.find(t, "[%a\195]") then
		l:SetAttribute("Es", t)
	elseif l:GetAttribute("Es") ~= nil then
		l:SetAttribute("Es", nil)
	end
end
-- ¿Está completo en su idioma? (para las pruebas; quien lo ve en español, contra el inglés)
function Idioma.completo(t: string): (boolean, string)
	if not alistado then
		alistar()
	end
	local en, bien = traducir(t)
	return bien, en
end

-- Lo que dice cada cosa de la barra de Roblox al pasarle el ratón por encima lo escribe el servidor, en español.
local function herramienta(t: Instance)
	if not t:IsA("Tool") or t:GetAttribute("Es") ~= nil then
		return
	end
	local function pon()
		local dice = Idioma.di(t.ToolTip)
		if dice ~= t.ToolTip or t:GetAttribute("Es") == nil then
			t:SetAttribute("Es", t.ToolTip)
			t.ToolTip = dice
		end
	end
	pon()
	t:GetPropertyChangedSignal("ToolTip"):Connect(pon)
end
local function vigila(donde: Instance) -- la mochila, o tu cuerpo: lo que llevas en la mano
	for _, t in donde:GetChildren() do
		herramienta(t)
	end
	donde.ChildAdded:Connect(herramienta)
end
function Idioma.iniciar()
	local function mochila(x: Instance)
		if x:IsA("Backpack") then
			vigila(x)
		end
	end
	yo.ChildAdded:Connect(mochila) -- cada vez que reapareces es otra
	for _, x in yo:GetChildren() do
		mochila(x)
	end
	yo.CharacterAdded:Connect(vigila)
	if yo.Character then
		vigila(yo.Character)
	end
end

local alCambiar: { () -> () } = {}
function Idioma.alCambiar(f: () -> ())
	table.insert(alCambiar, f)
end
local function revisar()
	local ahora = Lengua.cual()
	if ahora == suyo then
		return
	end
	suyo, alistado, cuantos = ahora, false, 0
	table.clear(TEXTOS)
	table.clear(ALTOS)
	table.clear(moldes)
	table.clear(hechos)
	for _, donde in { yo:FindFirstChildOfClass("Backpack") :: Instance?, yo.Character :: Instance? } do
		for _, t in if donde then donde:GetChildren() else {} do
			local es = t:GetAttribute("Es")
			if t:IsA("Tool") and type(es) == "string" then
				t.ToolTip = es -- al cambiar se traduce solo
			end
		end
	end
	for _, donde in { yo:FindFirstChildOfClass("PlayerGui") :: Instance?, workspace :: Instance? } do
		if donde then
			for _, x in donde:GetDescendants() do
				if x:IsA("TextLabel") or x:IsA("TextButton") then
					local es = x:GetAttribute("Es")
					if type(es) == "string" then
						x.Text = Idioma.di(es)
					end
				end
			end
		end
	end
	for _, f in alCambiar do
		task.spawn(f)
	end
end
suyo = Lengua.cual()
yo:GetAttributeChangedSignal("AjusteIdioma"):Connect(revisar)
yo:GetPropertyChangedSignal("LocaleId"):Connect(revisar)

return Idioma
