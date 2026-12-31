--!strict
-- En qué idioma ve el juego cada quien, y los textos de la portada en cada uno. Vive en ReplicatedFirst porque la portada sale antes de que llegue
-- lo demás; client/Idioma, que traduce todo lo otro, usa la misma regla: español, inglés o portugués, el que tenga en su Roblox; los demás lo ven
-- en inglés, y lo que se escoja en menú → Ajustes manda sobre eso.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")

local yo = Players.LocalPlayer
local Lengua = {}
Lengua.Hay = { es = true, en = true, pt = true } :: { [string]: boolean } -- (los mismos que Config.Idiomas)

-- El idioma de su cuenta de Roblox: «es», «en», «pt»…
function Lengua.deRoblox(): string
	for _, dice in { yo.LocaleId, LocalizationService.RobloxLocaleId, LocalizationService.SystemLocaleId } do
		if dice ~= "" then
			return string.sub(string.lower(dice), 1, 2)
		end
	end
	return "es"
end
function Lengua.cual(): string
	local escogio = yo:GetAttribute("AjusteIdioma")
	if type(escogio) == "string" and Lengua.Hay[escogio] then
		return escogio
	end
	local suya = Lengua.deRoblox()
	return if Lengua.Hay[suya] then suya else "en"
end
-- Roblox también puede traducir solo lo que sale en pantalla, a quien lo tenga prendido en su cuenta. En los idiomas que ya tenemos no hace falta
-- y echaría a perder lo nuestro; en los demás se deja.
function Lengua.propio(g: GuiBase2d)
	if Lengua.Hay[Lengua.deRoblox()] then
		g.AutoLocalize = false
	end
end

Lengua.Portada = {}
Lengua.Portada.en = {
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
	["Hay cinco armas clavadas en lugares escondidos, esperando a alguien digno."] = "Five weapons are stuck in hidden places, waiting for someone worthy.",
	["Cada jefe guarda una runa que nadie más suelta."] = "Each boss guards a rune that nobody else drops.",
	["A los jefes puedes ir con amigos: cada quien se lleva lo suyo."] = "You can take on bosses with friends: everyone gets their own loot.",
	["El juego está en beta: si algo falla, dilo en ese momento en menú → Ajustes."] = "The game is in beta: if something breaks, report it right away in menu → Settings.",
	["Toca para entrar"] = "Tap to enter",
	["Ya puedes entrar: lo que falta llega mientras juegas."] = "You can enter now: the rest arrives while you play.",
	["Pulsa para entrar"] = "Press to enter",
	["Abriendo tu partida"] = "Opening your save",
	["Roblox tarda en entregar tu partida. Está a salvo: no te salgas, seguimos intentando."] = "Roblox is slow to hand over your save. It's safe: don't leave, we're still trying.",
	["Tu partida sigue abierta en otro lado. En cuanto se cierre allá, entras aquí."] = "Your save is still open somewhere else. As soon as it closes there, you're in.",
} :: { [string]: string }
Lengua.Portada.pt = {
	["Buscando el camino"] = "Procurando o caminho",
	["Levantando las ruinas"] = "Erguendo as ruínas",
	["Encendiendo antorchas"] = "Acendendo tochas",
	["Afilando tu espada"] = "Afiando sua espada",
	["La primera vez tarda más: están bajando los dibujos. Después entras en segundos."] = "A primeira vez demora mais: as imagens estão sendo baixadas. Depois você entra em segundos.",
	["Pega 4 veces seguidas: el último golpe es un remate."] = "Bata 4 vezes seguidas: a última é um golpe final.",
	["Esquiva justo antes de que te peguen y tu siguiente golpe será un remate."] = "Esquive logo antes de levar o golpe e seu próximo ataque será um golpe final.",
	["Las armas y los poderes suben de nivel usándolos."] = "As armas e os poderes sobem de nível com o uso.",
	["Si tu daño sale con una flecha verde, tu reliquia le gana a la suya."] = "Se o seu dano sair com uma seta verde, sua relíquia ganha da dele.",
	["El poder se cambia en el altar del refugio; las mejoras se hacen en la forja."] = "O poder é trocado no altar do refúgio; as melhorias são feitas na forja.",
	["Quien más daño le hace a un jefe saca los mejores premios."] = "Quem causa mais dano a um chefe leva os melhores prêmios.",
	["Fija la mirada para moverte de lado sin perder de vista al enemigo."] = "Trave a mira para andar de lado sem perder o inimigo de vista.",
	["En la zona roja hay otros cazadores: ahí sí se pelea entre jugadores."] = "Na Zona Vermelha há outros caçadores: lá, sim, jogadores lutam entre si.",
	["Hay cinco armas clavadas en lugares escondidos, esperando a alguien digno."] = "Há cinco armas cravadas em lugares escondidos, esperando por quem as mereça.",
	["Cada jefe guarda una runa que nadie más suelta."] = "Cada chefe guarda uma runa que mais ninguém solta.",
	["A los jefes puedes ir con amigos: cada quien se lleva lo suyo."] = "Você pode enfrentar os chefes com amigos: cada um leva o seu.",
	["El juego está en beta: si algo falla, dilo en ese momento en menú → Ajustes."] = "O jogo está em beta: se algo falhar, avise na hora em menu → Ajustes.",
	["Toca para entrar"] = "Toque para entrar",
	["Ya puedes entrar: lo que falta llega mientras juegas."] = "Você já pode entrar: o resto chega enquanto você joga.",
	["Pulsa para entrar"] = "Aperte para entrar",
	["Abriendo tu partida"] = "Abrindo seu progresso",
	["Roblox tarda en entregar tu partida. Está a salvo: no te salgas, seguimos intentando."] = "O Roblox está demorando para entregar seu progresso. Ele está salvo: não saia, seguimos tentando.",
	["Tu partida sigue abierta en otro lado. En cuanto se cierre allá, entras aquí."] = "Seu progresso ainda está aberto em outro lugar. Assim que fechar lá, você entra aqui.",
} :: { [string]: string }
function Lengua.portada(t: string): string
	local suyas = Lengua.Portada[Lengua.cual()]
	return if suyas then suyas[t] or t else t
end

return Lengua
