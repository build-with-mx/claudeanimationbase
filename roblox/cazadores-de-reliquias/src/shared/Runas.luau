--!strict
-- Runas de jefe: cada jefe suelta la suya (sólo él) y mejora a tu personaje mientras la llevas puesta.
-- Aquí están sus números: con ellos se sortea, se pelea y se escribe lo que enseña el menú.
local Config = require(script.Parent:WaitForChild("Config"))

local Runas = {}

export type Runa = {
	nombre: string,
	icono: string,
	color: Color3,
	caeBase: number, -- % de que caiga por victoria con suerte ×1
	sube: number, -- lo que sube ese % cada victoria sin que salga (al salir se reinicia)
	efectos: { [string]: { base: number, paso: number } }, -- en %: en el nivel n vale base + (n − 1) × paso
}

Runas.Maximo = 5
local ROMANOS = { "I", "II", "III", "IV", "V" }

-- Del jefe más débil al más fuerte. Sólo se enseñan y se ganan las de los jefes que ya existen (Config.OrdenJefes).
Runas.Orden = { "JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios" }
Runas.Todas = {
	JefePiedra = {
		nombre = "Runa de Roca", icono = "🪨", color = Color3.fromRGB(190, 165, 130), caeBase = 20, sube = 4,
		efectos = { vida = { base = 10, paso = 2.5 } },
	},
	JefeAlba = {
		nombre = "Runa del Filo", icono = "🗡️", color = Color3.fromRGB(255, 220, 130), caeBase = 18, sube = 3.5,
		efectos = { arma = { base = 9, paso = 2 } },
	},
	JefeFaraon = {
		nombre = "Runa del Escarabajo", icono = "🪲", color = Color3.fromRGB(70, 200, 170), caeBase = 15, sube = 3,
		efectos = { monedas = { base = 25, paso = 10 }, suerte = { base = 4, paso = 2 } },
	},
	JefeAutomata = {
		nombre = "Runa del Engranaje", icono = "⚙️", color = Color3.fromRGB(205, 170, 105), caeBase = 12, sube = 2.5,
		efectos = { energia = { base = 25, paso = 6 }, vida = { base = 5, paso = 1 } },
	},
	JefeGuerra = {
		nombre = "Runa de Guerra", icono = "⚔️", color = Color3.fromRGB(235, 90, 80), caeBase = 10, sube = 2,
		efectos = { fuerza = { base = 10, paso = 2 } },
	},
	JefeFenix = {
		nombre = "Runa de Ceniza", icono = "🔥", color = Color3.fromRGB(255, 135, 55), caeBase = 8, sube = 1.5,
		efectos = { renacer = { base = 35, paso = 5 }, vida = { base = 8, paso = 2 } },
	},
	JefeLeviatan = {
		nombre = "Runa del Abismo", icono = "🌊", color = Color3.fromRGB(80, 150, 255), caeBase = 6, sube = 1.2,
		efectos = { defensa = { base = 10, paso = 2 }, vida = { base = 10, paso = 2.5 } },
	},
	JefeDragon = {
		nombre = "Runa del Dragón", icono = "🐲", color = Color3.fromRGB(190, 105, 235), caeBase = 5, sube = 1,
		efectos = { poder = { base = 16, paso = 3 }, arma = { base = 8, paso = 2 } },
	},
	JefeDios = {
		nombre = "Runa Divina", icono = "🌞", color = Color3.fromRGB(255, 240, 170), caeBase = 4, sube = 0.8,
		efectos = { fuerza = { base = 12, paso = 3 }, vida = { base = 12, paso = 3 }, suerte = { base = 10, paso = 3 } },
	},
} :: { [string]: Runa }

-- Cómo se escribe cada efecto, en este orden.
local TEXTOS = {
	{ "renacer", "renaces con %s%% de vida (cada %s min)" },
	{ "defensa", "−%s%% de daño recibido" },
	{ "fuerza", "+%s%% de daño" },
	{ "poder", "+%s%% de daño con poderes" },
	{ "arma", "+%s%% de daño con armas" },
	{ "energia", "+%s%% de recuperación de energía" },
	{ "monedas", "+%s%% de monedas" },
	{ "vida", "+%s%% de vida" },
	{ "cura", "te curas %s%% más rápido" },
	{ "suerte", "+%s%% de suerte" },
}
-- Todo lo que da algo (una runa, una mascota), en un renglón. `valor`: cuánto da de cada cosa, en %.
function Runas.frase(valor: (campo: string) -> number): string
	local partes = {}
	for _, t in TEXTOS do
		local v = valor(t[1])
		if v > 0 then
			table.insert(partes, string.format(t[2], string.format("%g", v), Config.Renacer.Espera / 60))
		end
	end
	return table.concat(partes, " · ")
end

-- Lo que vale un efecto en ese nivel, en % (0 = esa runa no lo da, o no la tienes).
function Runas.valor(jefe: string, nivel: number, campo: string): number
	local runa = Runas.Todas[jefe]
	local efecto = if runa then runa.efectos[campo] else nil
	return if efecto and nivel > 0 then efecto.base + (nivel - 1) * efecto.paso else 0
end

function Runas.titulo(jefe: string, nivel: number): string
	return `{Runas.Todas[jefe].nombre} {ROMANOS[nivel]}`
end

function Runas.romano(nivel: number): string
	return ROMANOS[nivel] or ""
end

function Runas.texto(jefe: string, nivel: number): string
	return Runas.frase(function(campo: string): number
		return Runas.valor(jefe, nivel, campo)
	end)
end

-- % de que caiga con suerte ×1, contando las victorias que llevas sin que salga.
function Runas.cae(jefe: string, faltas: number): number
	local runa = Runas.Todas[jefe]
	return runa.caeBase + faltas * runa.sube
end

-- Cuántos lugares para runas te abre tu nivel.
function Runas.lugares(nivel: number): number
	local n = 0
	for _, pide in Config.RanurasRuna do
		if nivel >= pide then
			n += 1
		end
	end
	return n
end

-- Lo que suman las runas puestas en los lugares ya abiertos (0.1 = +10%).
function Runas.suma(nivel: number, tiene: { [string]: number }, puestas: { string }, campo: string): number
	local total = 0
	for i = 1, Runas.lugares(nivel) do
		local jefe = puestas[i]
		if jefe and jefe ~= "" then
			total += Runas.valor(jefe, tiene[jefe] or 0, campo)
		end
	end
	return total / 100
end

return Runas
