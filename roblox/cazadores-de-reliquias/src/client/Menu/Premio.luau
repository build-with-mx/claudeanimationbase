--!strict
-- El cofre que se compra en la tienda se abre aquí mismo: tiembla, se abre y de él sale la reliquia con su categoría. (Antes la tarjeta del
-- premio esperaba a que se cerrara el menú, y parecía que la tienda se había quedado con las monedas.)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Vista3D = require(script.Parent:WaitForChild("Vista3D"))

local Premio = {}
-- `antes`: en qué paso tenías esa reliquia (nil = no la tenías). `alAbrir` corre cuando ya se ve qué salió.
export type Lo = { clave: string, repetida: boolean, antes: number?, alAbrir: () -> (), visto: boolean }

local TIEMBLA, ABRE, SALE, LISTO = 0.8, 0.35, 0.55, 1.45 -- segundos: cuánto tiembla, cuánto tarda la tapa, cuánto la reliquia, y cuándo ya se puede leer
local azar = Random.new()

local function mando(b: GuiObject)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = b
	end
end
-- Cuadritos de luz que saltan de la boca del cofre y caen.
local function chispas(l: Kit.Limpia, nicho: Instance, x: number, y: number, color: Color3)
	local todas: { { f: Frame, vx: number, vy: number, dura: number } } = {}
	for i = 1, 22 do
		local lado = if i % 3 == 0 then 8 else 6
		local f = Kit.liso(nicho, x, y, lado, lado, if i % 2 == 0 then color else Kit.ORO_CLARO)
		f.ZIndex = 6
		table.insert(todas, { f = f, vx = azar:NextNumber(-190, 190), vy = azar:NextNumber(-330, -120), dura = azar:NextNumber(0.55, 0.95) })
	end
	local t = 0
	l.cada(function(dt)
		if t > 1 then
			return
		end
		t += dt
		for _, c in todas do
			c.f.Visible = t < c.dura
			c.f.Position = UDim2.fromOffset(Kit.px(x + c.vx * t), Kit.px(y + c.vy * t + 420 * t * t))
		end
	end)
end

-- Devuelve lo que hace «seguir»: la primera vez adelanta hasta que se ve el premio; ya visto, se va.
function Premio.pintar(l: Kit.Limpia, f: Frame, w: number, h: number, lo: Lo, ver: (familia: string) -> (), irse: () -> ()): () -> ()
	local familia, rareza = Botin.leer(lo.clave)
	if not familia then
		return irse
	end
	local fam, suya = Habilidades.Familias[familia], Botin.de(familia, rareza)
	Kit.pieza(f, "Losa", 0, 0, w, h)

	-- ===== A la izquierda, el cofre en su nicho =====
	local aw, ah = math.floor(w * 0.48), h - 32
	local nicho = Kit.caja(f, 16, 16, aw, ah)
	Kit.pieza(nicho, "Arco", 0, 0, aw, ah)
	local cx = aw / 2
	local luz = Kit.pieza(nicho, "Halo", cx - 96, ah / 2 - 126, 192, 192, suya.color)
	luz.ImageTransparency = 0.9
	Kit.pieza(nicho, "Pedestal", cx - 72, ah - 66)
	local alto = 180
	local cofre = Vista3D.cofre(l, nicho, 6, ah - 40 - alto, aw - 12, alto, "Comun", suya.color)
	local dibujo: GuiObject? = nil
	if not cofre then -- su modelo todavía no llega: su dibujo
		dibujo = Kit.icono(nicho, "Cofre", cx - 64, ah - 170, 128)
	end
	-- lo que sale de él, encima; crece mientras sube
	local ancho, largo = math.min(aw - 16, 290), 190
	local caja = Kit.caja(nicho, 0, 0, aw, ah)
	caja.Visible = false
	caja.ZIndex = 5
	local vista = Vista3D.reliquia(l, caja, 0, 0, ancho, largo, familia, rareza, 0)
	local suelto: GuiObject = if vista then vista.marco else Kit.icono(caja, familia, 0, 0, 128)
	local sw0, sh0 = if vista then ancho else 128, if vista then largo else 128
	local function subir(k: number)
		local crece = 0.35 + 0.65 * k
		local sw, sh = sw0 * crece, sh0 * crece
		Kit.lugar(suelto, cx - sw / 2, (ah - 128) + (74 - (ah - 128)) * k - sh / 2, sw, sh)
	end

	-- ===== A la derecha, qué salió =====
	local x, sw = 16 + aw + 16, w - aw - 48
	Kit.titulo(f, "Cofre común", x, 28, sw, Kit.ORO)
	Kit.pieza(f, "Linea", x + sw / 2 - 60, 52, 120, 10)
	local espera = Kit.texto(f, "Toca para abrirlo ya", x, h / 2 - 10, sw, 22, 18, Kit.TENUE, "centro")
	local visto = false
	local function ensenar()
		espera:Destroy()
		Kit.categoria(f, familia, rareza, x, 70, 64)
		Kit.cascada(Kit.texto(f, suya.nombre, x + 72, 76, sw - 72, 30, 28, suya.color), 0)
		Kit.cascada(Kit.texto(f, if fam.tipo == "arma" then "Arma" else "Poder", x + 72, 106, sw - 72, 20, 17, Kit.TENUE), 1)
		Kit.cascada(Kit.texto(f, Botin.titulo(familia, rareza), x, 142, sw, 30, 26, Kit.BLANCO), 2)
		local antes = lo.antes
		local que = if lo.repetida then `Ya la tenías: +{suya.venta} monedas` elseif antes then `¡La tuya subió! Conserva su nivel` else "¡Es nueva!"
		Kit.cascada(Kit.texto(f, que, x, 176, sw, 24, 20, if lo.repetida then Kit.ORO else Kit.VERDE), 3)
		if not lo.repetida then -- lo que sabe hacer
			for k = 1, 4 do
				local b = Kit.pieza(f, "Hueco", x + (k - 1) * 46, 206, 40, 40)
				Kit.icono(b, if k == 1 then familia else familia .. k, 4, 4, 32)
				Kit.cascada(b, 3 + k)
			end
		end
		local seguir: TextButton
		local y = h - 16 - 6 - 48
		if lo.repetida then
			seguir = Kit.boton(f, "Oro", x, y, sw, 48, irse)
		else
			local cada = (sw - 8) / 2
			local b = Kit.boton(f, "Turq", x, y, cada, 48, function()
				ver(familia)
			end)
			b.Name = "VerPremio"
			Kit.rotulo(b, "VERLA", Kit.TINTA)
			seguir = Kit.boton(f, "Oro", x + cada + 8, y, cada, 48, irse)
		end
		seguir.Name = "SeguirPremio"
		Kit.rotulo(seguir, "SEGUIR", Kit.TINTA)
		mando(seguir)
	end

	-- ===== La escena =====
	local t, sono, abrio = 0, 0, false
	local saltar: TextButton
	local function abrir()
		abrio = true
		lo.visto = true
		caja.Visible = true
		Kit.destello(nicho, suya.color)
		Kit.sonido("chasquido", 0.7)
		Kit.sonido("recoger", 0.8)
		if rareza >= 4 and not lo.repetida then
			Kit.sonido("angel", 1.1)
		end
		chispas(l, nicho, cx, ah - 128, suya.color)
		if dibujo then
			dibujo.Position += UDim2.fromOffset(0, Kit.px(14))
		end
		lo.alAbrir()
	end
	l.cada(function(dt, ahora)
		t += dt
		local tiembla = if abrio then 0 else math.clamp(t / TIEMBLA, 0.15, 1)
		if t >= sono and t < TIEMBLA then -- cada vez más seguido
			sono = t + 0.26 - 0.16 * tiembla
			Kit.sonido("cadenas", 1.2 + tiembla * 0.5, 0.5)
		end
		if t >= TIEMBLA and not abrio then
			abrir()
		end
		local tapa = math.clamp((t - TIEMBLA) / ABRE, 0, 1) - 1
		local sube = math.clamp((t - TIEMBLA - ABRE * 0.4) / SALE, 0, 1)
		if cofre then
			cofre(tiembla, if abrio then 1 + 2.4 * tapa ^ 3 + 1.4 * tapa ^ 2 else 0, ahora) -- la tapa se pasa un poco y regresa
		elseif dibujo and not abrio then
			dibujo.Rotation = math.sin(ahora * 45) * 7 * tiembla
		elseif dibujo then
			dibujo.Rotation = 0
		end
		if abrio then
			subir(1 - (1 - sube) ^ 3)
		end
		luz.ImageTransparency = if abrio then 0.25 + math.sin(ahora * 2.4) * 0.1 else 0.9 - 0.4 * tiembla
		if t >= LISTO and not visto then
			visto = true
			saltar:Destroy()
			ensenar()
		end
	end)
	saltar = Kit.zona(f, 0, 0, w, h, function()
		t = math.max(t, LISTO - 0.05)
	end)
	saltar.Name = "AbrirYa"
	saltar.ZIndex = 9
	mando(saltar)
	return function()
		if visto then
			irse()
		else
			t = math.max(t, LISTO - 0.05)
		end
	end
end

return Premio
