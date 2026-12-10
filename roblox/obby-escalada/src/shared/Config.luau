-- Configuración del juego. Cambia números aquí y el mapa se reconstruye solo
-- la próxima vez que le des Play en Roblox Studio.

local Config = {}

Config.NombreJuego = "Obby Escalada"
Config.AlturaInicial = 40 -- altura (en studs) del primer checkpoint
Config.TiempoReaparicion = 1.5 -- segundos para reaparecer tras caer
Config.GuardarProgreso = true -- guarda etapa y victorias (requiere publicar el juego)
Config.NombreDataStore = "ObbyEscalada_v1"
Config.HuecoAntesDeCheckpoint = 4 -- salto final de cada etapa hacia su checkpoint

--[[
	Cada etapa es una lista de "tramos" que se construyen uno detrás de otro.
	Tipos de tramo disponibles (ver GeneradorMapa):

	  Saltos      { cantidad, hueco, tamano, ancho?, subida?, zigzag? }
	  Lava        { largo, franjas }                 pasarela con franjas mortales
	  Escalera    { altura }                         escalera de mano (truss) para trepar
	  Desaparece  { cantidad, hueco, tamano }        baldosas que se desvanecen al pisarlas
	  Movil       { cantidad, hueco, periodo }       plataformas que van y vienen
	  Giratorio   { barras, velocidad }              barras mortales que giran
	  Trampolin   { cantidad, subida, fuerza }       te lanzan hacia arriba
]]
-- Un tramo tiene `tipo` y los campos que use ese tipo (los demás quedan vacíos).
export type Tramo = {
	tipo: string,
	cantidad: number?,
	hueco: number?,
	tamano: number?,
	ancho: number?,
	subida: number?,
	zigzag: boolean?,
	largo: number?,
	franjas: number?,
	altura: number?,
	periodo: number?,
	barras: number?,
	velocidad: number?,
	fuerza: number?,
}
export type Etapa = { nombre: string, tramos: { Tramo } }

local etapas: { Etapa } = {
	{
		nombre = "Calentamiento",
		tramos = {
			{ tipo = "Saltos", cantidad = 5, hueco = 4, tamano = 6, subida = 1 },
		},
	},
	{
		nombre = "Suelo de lava",
		tramos = {
			{ tipo = "Lava", largo = 44, franjas = 5 },
		},
	},
	{
		nombre = "A trepar",
		tramos = {
			{ tipo = "Escalera", altura = 20 },
			{ tipo = "Saltos", cantidad = 3, hueco = 5, tamano = 5 },
		},
	},
	{
		nombre = "Baldosas traicioneras",
		tramos = {
			{ tipo = "Desaparece", cantidad = 7, hueco = 3, tamano = 5 },
		},
	},
	{
		nombre = "Plataformas móviles",
		tramos = {
			{ tipo = "Movil", cantidad = 2, hueco = 20, periodo = 3 },
		},
	},
	{
		nombre = "El molino",
		tramos = {
			{ tipo = "Giratorio", barras = 1, velocidad = 1.6 },
		},
	},
	{
		nombre = "Vigas finas",
		tramos = {
			{ tipo = "Saltos", cantidad = 6, hueco = 3, tamano = 3, ancho = 2, subida = 0.5, zigzag = true },
		},
	},
	{
		nombre = "Trampolines",
		tramos = {
			{ tipo = "Trampolin", cantidad = 2, subida = 14, fuerza = 85 },
		},
	},
	{
		nombre = "Todo junto",
		tramos = {
			{ tipo = "Movil", cantidad = 1, hueco = 22, periodo = 2.5 },
			{ tipo = "Lava", largo = 32, franjas = 4 },
			{ tipo = "Desaparece", cantidad = 4, hueco = 3, tamano = 4 },
		},
	},
	{
		nombre = "La última prueba",
		tramos = {
			{ tipo = "Giratorio", barras = 2, velocidad = 2.4 },
			{ tipo = "Saltos", cantidad = 3, hueco = 5, tamano = 3, subida = 2 },
		},
	},
}
Config.Etapas = etapas

return Config
