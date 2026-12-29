--!strict
-- En qué idioma ve el juego cada quien, y los textos de la portada en inglés. Vive en ReplicatedFirst porque la portada sale antes de que llegue
-- lo demás; client/Idioma, que traduce todo lo otro, usa la misma regla: quien tiene su Roblox en español lo ve en español, los demás en inglés,
-- y lo que se escoja en menú → Ajustes manda sobre eso.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")

local yo = Players.LocalPlayer
local Lengua = {}

-- El idioma de su cuenta de Roblox: «es», «en», «pt»…
function Lengua.deRoblox(): string
	for _, dice in { yo.LocaleId, LocalizationService.RobloxLocaleId, LocalizationService.SystemLocaleId } do
		if dice ~= "" then
			return string.sub(string.lower(dice), 1, 2)
		end
	end
	return "es"
end
function Lengua.enIngles(): boolean
	local escogio = yo:GetAttribute("AjusteIdioma")
	return if escogio == "es" or escogio == "en" then escogio == "en" else Lengua.deRoblox() ~= "es"
end
-- Roblox también puede traducir solo lo que sale en pantalla, a quien lo tenga prendido en su cuenta. En español e inglés no hace falta y
-- echaría a perder lo nuestro; en los demás idiomas se deja.
function Lengua.propio(g: GuiBase2d)
	local suya = Lengua.deRoblox()
	if suya == "es" or suya == "en" then
		g.AutoLocalize = false
	end
end

Lengua.Portada = {
	["Buscando el camino"] = "Finding the way",
	["Levantando las ruinas"] = "Raising the ruins",
	["Encendiendo antorchas"] = "Lighting the torches",
	["Afilando tu espada"] = "Sharpening your sword",
	["La primera vez tarda más: están bajando los dibujos. Después entras en segundos."] = "The first time takes longer: the art is downloading. After that it loads in seconds.",
	["Pega 4 veces seguidas: el último golpe es un remate."] = "Hit 4 times in a row: the last hit is a finisher.",
	["Esquiva justo antes de que te peguen y tu siguiente golpe será un remate."] = "Dodge right before they hit you and your next hit will be a finisher.",
	["Las armas y los poderes suben de nivel usándolos."] = "Weapons and powers level up as you use them.",
	["Si tu daño sale con una flecha verde, tu reliquia le gana a la suya."] = "If your damage shows a green arrow, your relic beats theirs.",
	["El poder se cambia en el altar del refugio; las mejoras se hacen en la forja."] = "Powers are switched at the refuge's altar; upgrades are done at the forge.",
	["Quien más daño le hace a un jefe saca los mejores premios."] = "Whoever does the most damage to a boss gets the best rewards.",
	["Fija la mirada para moverte de lado sin perder de vista al enemigo."] = "Lock your aim to move sideways without losing sight of the enemy.",
	["En la zona roja hay otros cazadores: ahí sí se pelea entre jugadores."] = "There are other hunters in the Red Zone: that's where players fight each other.",
	["Hay tres armas clavadas en las ruinas, esperando a alguien digno."] = "There are three weapons stuck in the ruins, waiting for someone worthy.",
	["Cada jefe guarda una runa que nadie más suelta."] = "Each boss guards a rune that nobody else drops.",
	["A los jefes puedes ir con amigos: cada quien se lleva lo suyo."] = "You can take on bosses with friends: everyone gets their own loot.",
	["El juego está en beta: si algo falla, dilo en ese momento en menú → Ajustes."] = "The game is in beta: if something breaks, report it right away in menu → Settings.",
	["Toca para entrar"] = "Tap to enter",
	["Pulsa para entrar"] = "Press to enter",
} :: { [string]: string }
function Lengua.portada(t: string): string
	return if Lengua.enIngles() then Lengua.Portada[t] or t else t
end

return Lengua
