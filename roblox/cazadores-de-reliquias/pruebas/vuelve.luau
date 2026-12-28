-- Un jefe vencido tarda unos minutos en regresar. A quien llega a su sala vacía se le dice cuánto falta: ahí mismo, en el letrero de su puerta, en
-- el menú y en el mapa. Y cuando regresa, todo vuelve a su lugar.
-- PARTES: tipo=JefePiedra | tipo=JefeFenix
local tipo = M.datos.tipo or "JefePiedra"
vestir(tipo)
M.sinPortada = true
M.iniciar(FUENTES)
M.avanzar(1)
local J, Config = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Config")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local info = Config.Enemigos[tipo]
info.reaparece = 60
local a = M.entrar("Ana") robot(a) M.avanzar(4)
preparar(a, 40, { "Espada|3", "Hielo|3" }, 30, 1)
J.estado(a).entidad.invulnerable = 1e9
local s = a.PlayerGui.Reliquias:FindFirstChildWhichIsA("UIScale", true).Scale

local function jefe() for _, m in Enemigos.lista() do if m.tipo == tipo then return m end end return nil end
local function reloj(t) local m, seg = string.match(t or "", "^Vuelve en (%d+):(%d%d)$") return m and tonumber(m) * 60 + tonumber(seg) end
local function letrero(raiz, t) -- el primer texto a la vista que se parezca
	for _, x in raiz:GetDescendants() do
		if x.ClassName == "TextLabel" and string.find(x.Text, t) then
			local p, ve = x, true
			while p and p ~= raiz do if p:IsA("GuiObject") and not p.Visible then ve = false end p = p.Parent end
			if ve then return x end
		end
	end
	return nil
end
local function barra(t) -- dónde queda la barra que dice eso
	for _, q in M.foto({ gui = a, soloPantalla = true }) do if string.find(q.t or "", t) then return q end end
	return nil
end
local function mision() return a.PlayerGui.Reliquias:FindFirstChild("Mision", true).Visible end

local z = info.jefe.zona
local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
revisar("Con el jefe en su lugar no hay cuenta", M.workspace.Enemigos:GetAttribute("Vuelve_" .. tipo) == nil)
teletransportar(a, cx, cz + 27) M.avanzar(8) -- que se presente
local DE_VIDA = info.nombre .. "  %d" -- «Fénix de Ceniza  9300»: su tarjeta de presentación sólo dice el nombre
local suya = barra(DE_VIDA)
M.lanzarEn("servidor", function() jefe().entidad.quitarVida(1e7, J.estado(a).entidad, "Espada") end)
M.avanzar(3)
local uno = letrero(a.PlayerGui.Reliquias, "^Vuelve en")
local t1 = reloj(uno and uno.Text)
M.avanzar(5)
local t2 = reloj(uno and uno.Text)
revisar("En su sala vacía dice cuánto falta, y va bajando", t1 ~= nil and t2 ~= nil and t1 > 50 and t1 <= 60 and math.abs(t1 - t2 - 5) <= 1, `{t1} → {t2}`)
M.avanzar(14) -- que acaben los premios
local espera = barra("^Vuelve en")
revisar("…más abajo que en la pelea y sin quitarle su lugar a la misión", suya ~= nil and espera ~= nil and espera.y > suya.y + 20 * s and mision(), `{suya and math.floor(suya.y)} y {espera and math.floor(espera.y)}`)

-- su puerta, si tiene
local puerta
for _, p in M.workspace:GetDescendants() do if p.ClassName == "ProximityPrompt" and p:GetAttribute("Jefe") == tipo then puerta = p end end
local de = nil
for _, c in Config.Cruces do if c.jefe == tipo then de = c.que end end
revisar("Las puertas saben de qué jefe son", (puerta ~= nil) == (de ~= nil))
if puerta then
	local q = puerta.Parent.Position
	local donde = v3(q.X, 0, q.Z) + (v3(0, 0, 0) - v3(q.X, 0, q.Z)).Unit * 7
	teletransportar(a, donde.X, donde.Z) M.avanzar(2)
	local x = a.PlayerGui.Letreros and letrero(a.PlayerGui.Letreros, "^Vuelve en")
	local t3 = reloj(x and x.Text)
	M.avanzar(3)
	revisar("El letrero de su puerta también lo dice, antes de hacer el viaje", t3 ~= nil and reloj(x.Text) < t3, x and x.Text or "no salió")
end
M.pulsar(a, "Menu") M.avanzar(1.5)
M.tocarNombre(a, "Jefes") M.avanzar(1)
M.tocarNombre(a, "Tarjeta_" .. tipo) M.avanzar(1)
local enMenu = a.PlayerGui.Menu:FindFirstChild("Vuelve", true)
revisar("Y en el menú, en su ficha", enMenu ~= nil and reloj(enMenu.Text) ~= nil, enMenu and enMenu.Text)
M.tocarNombre(a, "Mapa") M.avanzar(1)
M.tocarNombre(a, "Lugar_" .. tipo) M.avanzar(0.6)
local enMapa = a.PlayerGui.Menu:FindFirstChild("Vuelve", true)
revisar("…y en el mapa, antes de tocar GUÍAME", enMapa ~= nil and reloj(enMapa.Text) ~= nil, enMapa and enMapa.Text)
M.tocarNombre(a, "Cerrar") M.avanzar(1)

teletransportar(a, cx, cz + 27)
M.avanzar(60, function() return jefe() ~= nil end)
M.avanzar(1.5)
revisar("Cuando regresa, la barra vuelve a ser la de su vida", jefe() ~= nil and M.workspace.Enemigos:GetAttribute("Vuelve_" .. tipo) == nil and barra("^Vuelve en") == nil and barra(DE_VIDA) ~= nil)
if puerta then
	local q = puerta.Parent.Position
	local donde = v3(q.X, 0, q.Z) + (v3(0, 0, 0) - v3(q.X, 0, q.Z)).Unit * 7
	teletransportar(a, donde.X, donde.Z) M.avanzar(2)
	revisar("…y su puerta dice otra vez a dónde lleva", letrero(a.PlayerGui.Letreros, de) ~= nil)
end
fin()
