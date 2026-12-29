--!strict
-- Lo que cuenta el viejo cazador al dar y al pagar cada misión, y lo que enseña la Herrera en su forja. Cada renglón es una página del
-- cuadro grande (Dialogo): dos o tres renglones en el celular. A quien juega se le habla de tú y sin suponer si es él o ella.
-- [poder], [golpe] y [menu] se cambian por el botón o la tecla de su aparato (Interfaz.pista).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))

local Relatos = {}

Relatos.Saludo = {
	"¡Por fin llegas! Soy el viejo cazador. Llevo cuarenta años tras las reliquias de estas ruinas.",
	"Las guardan nueve jefes que no las sueltan por las buenas. Tú se las vas a quitar, y yo te voy a enseñar cómo.",
}
-- Lo que grita cuando todavía no hablas con él.
Relatos.Llamados = { "¡Ey! ¡Por acá! Ven, te estaba esperando.", "¡Tú, sí, tú! Acércate, que no muerdo.", "¡Por aquí! Antes de salir, habla conmigo." }

local DA: { [string]: string } = {
	cofre = "Primero, lo tuyo: ese cofre dorado de la plaza guarda tu primer PODER. Acércate y ábrelo.",
	cambiar = "Llevas dos cosas: tu arma y tu poder. Se usan de una en una. Saca tu poder [poder] y [golpe].",
	cazar = "Toca estrenarlo. Al norte están las ruinas: vence a tres enemigos y regresa a contarme.",
	punto = "Cada nivel te da puntos para ponerte más fuerte. Abre el menú [menu], entra a HÉROE y reparte uno.",
	usar = "Un secreto: las armas y los poderes sólo suben de nivel si los USAS. Pega ocho veces con tu poder.",
	cofres = "En las ruinas hay cofres escondidos con monedas y, con suerte, otra reliquia. Encuentra dos.",
	subir = "Con el uso, tu arma y tu poder abren ataques nuevos. Escoge tu favorito y llévalo al nivel 4.",
	jefe = "Ya es hora. En el templo del norte duerme el Guardián de Piedra, y guarda algo que te hace falta. Si puedes, lleva compañía.",
	evolucionar = "¿Viste lo que soltó el Guardián? Son esencias. Con ellas, la Herrera hace que tu reliquia SUBA DE CATEGORÍA.",
	rework = "Ahora lo mejor: el REWORK. La Herrera rehace uno de tus ataques: pega más, llega más lejos y gana otro color.",
	faraon = "Al oeste, en su tumba, despertó el Faraón Maldito. Dicen que todavía cobra impuestos… en reliquias.",
	automata = "La Fundición Hundida volvió a echar humo. Allá abajo hay un Autómata que nadie ha apagado en mil años.",
	guerra = "En la fortaleza del este manda el Señor de la Guerra. Dice que nunca ha perdido. Todavía no te conoce.",
	fenix = "Hay una pluma en el suelo que no se apaga. Tócala: lleva al nido del Fénix de Ceniza. Arde, cae y se levanta.",
	leviatan = "Hay un barco encallado donde ya no hay mar. Entra: abajo está la fosa, y en la fosa, el Leviatán.",
	dragon = "Una campana lleva siglos dormida. Tócala y te oirá el Dragón de Jade. No suele despertar de buenas.",
	dios = "Queda una puerta, la de los Ocho Sellos. Detrás está el Dios Olvidado. De mi generación, nadie volvió de ahí.",
	secreta = "Hay armas que ningún cofre suelta. El Abuelo de la fogata sabe dónde duermen: párate a escucharlo.",
	fin = "Ya no tengo nada que enseñarte. Busca mejores reliquias, toma un encargo… o ve a la zona roja y que te conozcan.",
}
local PAGA: { [string]: string } = {
	cazar = "¡Tres menos! Así se empieza: pegar, esquivar y volver a casa en una pieza. Esto es tuyo.",
	subir = "¡Eso ya corta! Y toma estas pociones: para lo que sigue las vas a querer.",
	jefe = "¡Tumbaste al Guardián! A mí me costó tres años y un tobillo. Toma, te lo ganaste.",
	rework = "¡Mira nomás qué golpe! Cada ataque tiene dos reworks. Ya sabes el camino: usarlo, esencias y a la forja.",
	faraon = "Se acabaron los impuestos del Faraón. Ésta va por todos los que le debíamos.",
	automata = "¡Lo apagaste! Mil años prendido, y sólo hacía falta alguien con buena mano.",
	guerra = "Así que sí se podía. Voy a tener que cambiar la historia que cuento en la fogata.",
	fenix = "¿Ceniza hasta en las botas? Buena señal. Ése ya no se levanta… por un rato.",
	leviatan = "Hueles a mar y el Leviatán ya no huele a nada. Buen cambio.",
	dragon = "Cuarenta años esperando ver esto. No estoy llorando: se me metió jade en el ojo.",
	dios = "Los ocho sellos, la puerta y el Dios Olvidado. Desde hoy, soy yo quien te pide consejo.",
	secreta = "¡La encontraste! Yo la busqué treinta años… junto a la piedra equivocada.",
}
Relatos.Encargos = "Desde hoy tengo ENCARGOS para ti: trabajos cortos con buena paga. Por cada cinco, te regalo un cofre."
Relatos.EncargoDelDia = "Hoy tengo un ENCARGO ESPECIAL, el de la orilla dorada. Si me lo cumples, además de la paga te llevas un cofre."
Relatos.EncargoAMedias = "Traes un encargo a medias. Cúmplelo y se te paga solo, donde quiera que estés."

-- Las páginas con que explica una misión: de qué se trata y, si es un jefe, un consejo para ganarle.
function Relatos.da(mision: string): { string }
	local paginas = { DA[mision] or DA.fin }
	for _, tipo in Config.OrdenJefes do
		local jefe = Config.Enemigos[tipo].jefe
		local trucos = Config.TrucosJefe[tipo]
		if jefe and jefe.mision == mision and mision ~= "secreta" and trucos then
			table.insert(paginas, `Un consejo contra él. {trucos[1]}`)
		end
	end
	return paginas
end
function Relatos.paga(mision: string): string
	return PAGA[mision] or "¡Buen trabajo! Toma, te lo ganaste."
end

-- ===== La Herrera =====
Relatos.Forja = {
	evolucionar = { "Aquí tu reliquia SUBE DE CATEGORÍA: de común a rara, de rara a épica… Cada paso pega más, hasta su forma final." },
	rework = {
		"Un REWORK rehace UN ataque: le suben el daño, el área y el alcance, y gana un segundo color.",
		"Cada ataque tiene dos reworks. Yo pido tres cosas: que uses mucho tu reliquia, una esencia y monedas.",
	},
} :: { [string]: { string } }
Relatos.ForjaLista = "¡Y ya traes todo! Vamos: yo te digo dónde tocar."
Relatos.ForjaFalta = "Todavía te falta algo. Júntalo y regresa: lo hacemos en un momento."

return Relatos
