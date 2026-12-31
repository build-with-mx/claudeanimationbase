--!strict
-- Lo nuevo de cada actualización, en tandas de la más vieja a la más nueva. Quien ya había jugado ve una sola vez las que le faltan, al entrar
-- (client/Novedades), y se pueden volver a leer en el menú, en Guía. Para anunciar algo, agrega otra tanda al final: con cuatro renglones o
-- menos se lee de un vistazo. No quites tandas viejas: cada partida guarda cuántas ha visto.
export type Novedad = { icono: string, titulo: string, texto: string }

local Novedades: { { Novedad } } = {
	{ -- la fiesta
		{ icono = "Amigos", titulo = "Arma tu fiesta", texto = "En Menú → Mapa → AMIGOS invitas a quien quieras. Ves su vida en tu pantalla y no se hacen daño." },
		{ icono = "Secretos", titulo = "Tus amigos, en el mapa", texto = "Mira por dónde andan y toca GUÍAME: las flechas del piso te llevan con ellos." },
		{ icono = "Encargos", titulo = "El viejo cazador", texto = "En la plaza del refugio te da misiones y encargos, te paga y te enseña a hacer rework." },
		{ icono = "Ajustes", titulo = "En español, inglés y portugués", texto = "El juego sale en el idioma de tu Roblox. Si quieres otro, cámbialo en Ajustes." },
	},
	{ -- reliquias más difíciles
		{ icono = "Cofre", titulo = "Las reliquias valen más", texto = "Ya no todos los cofres traen una. Si no trae, te da más monedas y más suerte para el siguiente." },
		{ icono = "Rayo", titulo = "El Rayo tiene dueño", texto = "Ahora sólo lo suelta el Autómata en Ruinas. Si ya lo tenías, sigue siendo tuyo." },
	},
	{ -- el encargo del día
		{ icono = "Encargos", titulo = "Encargo del día", texto = "El viejo cazador tiene uno especial cada día. Si lo cumples, te regala un cofre." },
	},
	{ -- el valle nevado
		{ icono = "Valle", titulo = "El Valle del Coloso Dormido", texto = "Una zona nueva para los niveles 20 a 45. Se entra por una grieta de hielo, al fondo de las ruinas." },
		{ icono = "Alfa", titulo = "Los que viven en la nieve", texto = "Lobos de cristal con su alfa y guerreros escarchados. Dan mucha más experiencia que los de las ruinas." },
		{ icono = "Cofre", titulo = "Tres cofres nuevos", texto = "Dos raros y uno infernal esperan en el hielo. ¿Los encuentras?" },
	},
	{ -- jefes y cofres más difíciles
		{ icono = "JefePiedra", titulo = "Los jefes despertaron de malas", texto = "Atacan más seguido, encadenan golpes al enojarse y ya no dejan en paz a quien les pelea de lejos." },
		{ icono = "Nivel", titulo = "Ahora miden tu nivel", texto = "Si llegas con más nivel que un jefe, contra ti aguanta más y pega más fuerte. También te paga más." },
		{ icono = "Cofre", titulo = "Cofres más difíciles", texto = "Las reliquias salen mucho menos y cada cofre tarda más en llenarse otra vez. Lo raro ahora sí es raro." },
	},
	{ -- las mascotas
		{ icono = "Huella", titulo = "Ya hay mascotas", texto = "Vence a un jefe y su cría se va contigo. Las de los jefes que ya venciste te esperan en el menú." },
		{ icono = "CriaFenix", titulo = "Te mejoran y pelean contigo", texto = "Cada una te sube algo distinto y le pega al enemigo que tú golpeas. Escoge la tuya en MASCOTAS." },
		{ icono = "CriaDragon", titulo = "Crecen", texto = "Vuelve a vencer a su jefe y tu mascota sube de nivel: más grande y más fuerte, hasta el nivel 5." },
	},
	{ -- Dagas y Marea
		{ icono = "Dagas", titulo = "Dagas del Escarabajo", texto = "Arma nueva: una hoja en cada mano y el combo más rápido de todos. Sale en los cofres." },
		{ icono = "Marea", titulo = "Reliquia de la Marea", texto = "Poder nuevo: un remolino, una ola que montas y una ballena de agua. Sale en los cofres." },
		{ icono = "Sombra", titulo = "Cambia quién le gana a quién", texto = "La Marea le gana al Fuego y al Fénix. El Eclipse ahora le gana a la Marea, ya no al Fuego." },
	},
}

return Novedades
