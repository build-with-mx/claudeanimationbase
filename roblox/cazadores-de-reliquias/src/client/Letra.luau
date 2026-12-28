--!strict
-- El tamaño de las letras. Cada quien las puede agrandar en los ajustes de Roblox («Tamaño del texto»): a todo texto de tamaño fijo se le suman unos
-- puntos, quepa o no; así salió cortado «+1.5% de daño con…» en una tableta. (A los que van con TextScaled no les pasa.)
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

local Letra = {}
local LARGO = string.rep("Reliquias", 12) -- un texto largo: Roblox redondea lo que mide
local GRANDE = 1e5

-- Cuántos puntos le suma Roblox a cada texto de este jugador (0: no las agrandó).
local suman: { [Enum.PreferredTextSize]: number } = {}
function Letra.mas(): number
	local pide = GuiService.PreferredTextSize
	if pide == Enum.PreferredTextSize.Medium then
		return 0
	end
	local ya = suman[pide]
	if ya then
		return ya
	end
	-- el ancho crece parejo con el tamaño: de lo que mide a 20 y a 60 sale lo que le suman
	local a = TextService:GetTextSize(LARGO, 20, Enum.Font.Oswald, Vector2.new(GRANDE, GRANDE)).X
	local b = TextService:GetTextSize(LARGO, 60, Enum.Font.Oswald, Vector2.new(GRANDE, GRANDE)).X
	local mas = if b > a then math.clamp(math.round((60 * a - 20 * b) / (b - a) * 10) / 10, 0, 40) else 0
	suman[pide] = mas
	return mas
end

-- De ese tamaño y no crece (o sólo hasta `tope`): la letra de pixeles, que agrandada a medias sale dispareja, y lo que va justo en su lugar.
function Letra.fija(l: TextLabel, tam: number, tope: number?)
	l.TextSize = tam
	local c = l:FindFirstChildOfClass("UITextSizeConstraint")
	if not c then
		local n = Instance.new("UITextSizeConstraint")
		n.Name = "Fija"
		n.Parent = l
		c = n
	end
	(c :: UITextSizeConstraint).MaxTextSize = math.clamp(if tope then math.floor(tope) else math.ceil(tam), 1, 100)
end

-- Que quepa en w × h pixeles: con las letras agrandadas crece hasta donde haya lugar, y si ni así cabe se achica un poco antes que salir cortado.
-- Con varios renglones, su caja se alarga lo que haga falta: el renglón que no cabe entero, Roblox no lo pinta.
local MENOS = 0.8 -- lo más chica que puede quedar, contra como se pidió
function Letra.quepa(l: TextLabel, w: number, h: number)
	local mas, tam = Letra.mas(), l.TextSize
	local function ajustar()
		local cabe = tam + mas
		if l.TextWrapped then
			-- el último renglón puede salirse un poco: abajo la letra trae aire
			while cabe > tam * MENOS and TextService:GetTextSize(l.Text, math.floor(cabe - mas + 0.5), l.Font, Vector2.new(w, GRANDE)).Y > h + cabe * 0.2 do
				cabe -= 1
			end
		else
			local mide = TextService:GetTextSize(l.Text, math.floor(tam), l.Font, Vector2.new(GRANDE, GRANDE)).X
			if mide > w then
				cabe *= (w - 0.5) / mide
			end
		end
		cabe = math.max(cabe, tam * MENOS)
		if mas > 0 then
			Letra.fija(l, math.min(tam, cabe), cabe)
		else
			l.TextSize = math.min(tam, cabe)
		end
		if l.TextWrapped then
			local sale = if mas > 0 then math.floor(cabe) else l.TextSize -- de ese tamaño queda
			local alto = TextService:GetTextSize(l.Text, math.ceil(sale - mas), l.Font, Vector2.new(w, GRANDE)).Y
			l.Size = UDim2.fromOffset(w, math.max(h, alto + 1))
		end
	end
	ajustar()
	l:GetPropertyChangedSignal("Text"):Connect(ajustar)
end

-- Lo que mide de ancho su texto a ese tamaño. En `dos` renglones, partido por donde quedan más parejos: con un ancho cualquiera, la última
-- palabra se queda sola abajo y la caja sale más grande de lo que hace falta.
function Letra.ancho(l: TextLabel, tam: number, dos: boolean): number
	local puntos = math.max(math.ceil(tam - Letra.mas()), 1)
	local function mide(t: string): number
		return TextService:GetTextSize(t, puntos, l.Font, Vector2.new(GRANDE, GRANDE)).X
	end
	local palabras, ancho = string.split(l.Text, " "), mide(l.Text)
	for i = 1, if dos then #palabras - 1 else 0 do
		ancho = math.min(ancho, math.max(mide(table.concat(palabras, " ", 1, i)), mide(table.concat(palabras, " ", i + 1))))
	end
	return ancho
end

return Letra
