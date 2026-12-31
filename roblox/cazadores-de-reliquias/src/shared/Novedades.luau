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
	{ -- Puños del Coloso y Selva
		{ icono = "Punos", titulo = "Puños del Coloso", texto = "Arma nueva y escondida: dos manos de piedra la cuidan en el valle nevado. Su pista está en SECRETOS." },
		{ icono = "Jungla", titulo = "Reliquia de la Selva", texto = "Poder nuevo: raíces que atrapan, flores que te curan y una flor gigante que muerde. Sale en los cofres." },
		{ icono = "Hielo", titulo = "Nuevos rivales", texto = "El Hielo ahora le gana a la Selva, la Selva al Guardián y la Guadaña a los Puños." },
	},
	{ -- Cadenas y Tiempo
		{ icono = "Cadenas", titulo = "Cadenas del Carcelero", texto = "Arma nueva: un látigo de hierro que pega de lejos y te trae al enemigo de un jalón. Sale en los cofres." },
		{ icono = "Tiempo", titulo = "Reliquia del Tiempo", texto = "Poder nuevo: frena a todos a tu alrededor y para el reloj. Sólo sale en los cofres infernales." },
		{ icono = "Martillo", titulo = "Otra vuelta a la rueda", texto = "Ahora el Martillo le gana a las Cadenas, las Cadenas a la Espada, el Eclipse al Tiempo y el Tiempo a la Marea." },
	},
	{ -- Tridente del Abismo
		{ icono = "Tridente", titulo = "Tridente del Abismo", texto = "Arma nueva y escondida: se avienta y regresa a tu mano, y llama a los caballos de espuma. Su pista está en SECRETOS." },
		{ icono = "Guadana", titulo = "Y la rueda sigue", texto = "Ahora la Guadaña le gana al Tridente y el Tridente a los Puños." },
	},
	{ -- la Serpiente Emplumada
		{ icono = "Serpiente", titulo = "Serpiente Emplumada", texto = "Poder exclusivo: vive en tus hombros, y al atacar crece, muerde y te lleva montado por el aire." },
		{ icono = "Fuerza", titulo = "Los exclusivos pegan más", texto = "Contra enemigos y jefes, 15% más que el promedio. Entre jugadores siguen igual que los demás." },
		{ icono = "Exclusivo", titulo = "Pruébatelos antes", texto = "En la Tienda, los exclusivos ya salen puestos en tu personaje para que los veas por todos lados." },
	},
}

return Novedades
