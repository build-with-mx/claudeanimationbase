--!strict
-- Mascotas: la cría de cada jefe que ya venciste. La que llevas contigo camina (o vuela) a tu lado, mejora a tu personaje y pega contigo.
-- No se compran ni salen al azar: es tuya desde la primera vez que vences a su jefe, y crece cada vez que lo vuelves a vencer. Su nivel no
-- se guarda aparte: sale de cuántas victorias llevas sobre él.
local Config = require(script.Parent:WaitForChild("Config"))
local Runas = require(script.Parent:WaitForChild("Runas"))

local Mascotas = {}

export type Modo = "camina" | "vuela" | "nada" | "flota"
export type Ataque = "embiste" | "pisa" | "estocada" | "sopla" | "hechiza"
export type Mascota = {
	nombre: string,
	modelo: string, -- cómo se llama su cuerpo en ReplicatedStorage.Cuerpos
	color: Color3,
	modo: Modo, -- cómo se mueve…
	ataque: Ataque, -- …y cómo pega (ver client/Crias)
	alto: number, -- studs que mide recién ganada
	sube: number, -- a qué altura del piso va
	efectos: { [string]: { base: number, paso: number } }, -- en %, como los de las runas: en el nivel n vale base + (n − 1) × paso
}

-- Cuántas veces hay que vencer a su jefe para cada nivel.
Mascotas.Victorias = { 1, 3, 6, 10, 15 }
Mascotas.Maximo = #Mascotas.Victorias

-- Del jefe más fácil al más difícil.
Mascotas.Todas = {
	JefePiedra = {
		nombre = "Guardiancito", modelo = "CriaPiedra", color = Color3.fromRGB(255, 200, 80), modo = "camina", ataque = "pisa", alto = 2.6, sube = 0,
		efectos = { vida = { base = 4, paso = 1 } },
	},
	JefeAlba = {
		nombre = "Albita", modelo = "CriaAlba", color = Color3.fromRGB(255, 160, 190), modo = "flota", ataque = "estocada", alto = 3.1, sube = 0.7,
		efectos = { arma = { base = 3, paso = 1 } },
	},
	JefeFaraon = {
		nombre = "Faraoncito", modelo = "CriaFaraon", color = Color3.fromRGB(70, 210, 170), modo = "flota", ataque = "hechiza", alto = 2.7, sube = 0.5,
		efectos = { monedas = { base = 10, paso = 5 } },
	},
	JefeAutomata = {
		nombre = "Tuerca", modelo = "CriaAutomata", color = Color3.fromRGB(90, 200, 230), modo = "camina", ataque = "embiste", alto = 2.7, sube = 0,
		efectos = { energia = { base = 8, paso = 4 } },
	},
	JefeGuerra = {
		nombre = "Guerrerito", modelo = "CriaGuerra", color = Color3.fromRGB(235, 80, 80), modo = "camina", ataque = "embiste", alto = 2.7, sube = 0,
		efectos = { fuerza = { base = 3, paso = 1 } },
	},
	JefeFenix = {
		nombre = "Polluelo de Ceniza", modelo = "CriaFenix", color = Color3.fromRGB(255, 135, 55), modo = "camina", ataque = "sopla", alto = 2.4, sube = 0,
		efectos = { cura = { base = 20, paso = 10 } },
	},
	JefeLeviatan = {
		nombre = "Leviatancito", modelo = "CriaLeviatan", color = Color3.fromRGB(80, 160, 255), modo = "nada", ataque = "sopla", alto = 2.2, sube = 1.1,
		efectos = { defensa = { base = 3, paso = 1 } },
	},
	JefeDragon = {
		nombre = "Dragoncito de Jade", modelo = "CriaDragon", color = Color3.fromRGB(80, 220, 160), modo = "vuela", ataque = "sopla", alto = 2.6, sube = 1,
		efectos = { poder = { base = 5, paso = 1.5 } },
	},
	JefeDios = {
		nombre = "Diosecito Olvidado", modelo = "CriaDios", color = Color3.fromRGB(255, 225, 130), modo = "flota", ataque = "hechiza", alto = 2.9, sube = 0.5,
		efectos = { fuerza = { base = 3, paso = 0.5 }, vida = { base = 3, paso = 0.5 }, suerte = { base = 5, paso = 1 } },
	},
} :: { [string]: Mascota }

-- En qué nivel va con esas victorias sobre su jefe (0 = todavía no es tuya).
function Mascotas.nivel(victorias: number): number
	local n = 0
	for _, pide in Mascotas.Victorias do
		if victorias >= pide then
			n += 1
		end
	end
	return n
end
-- Con cuántas victorias crece (nil: ya no crece más).
function Mascotas.sigue(victorias: number): number?
	return Mascotas.Victorias[Mascotas.nivel(victorias) + 1]
end
-- Lo que mide respecto a recién ganada: del nivel 1 al 5 crece un tercio.
function Mascotas.crece(nivel: number): number
	return 1 + (math.clamp(nivel, 1, Mascotas.Maximo) - 1) / 12
end

-- Lo que suma la que llevas (0.1 = +10%).
function Mascotas.suma(cual: string, victorias: number, campo: string): number
	local m = Mascotas.Todas[cual]
	local efecto = if m then m.efectos[campo] else nil
	local nivel = Mascotas.nivel(victorias)
	return if efecto and nivel > 0 then (efecto.base + (nivel - 1) * efecto.paso) / 100 else 0
end
-- Lo que mejora en ese nivel, escrito.
function Mascotas.texto(cual: string, nivel: number): string
	return Runas.frase(function(campo: string): number
		local efecto = Mascotas.Todas[cual].efectos[campo]
		return if efecto and nivel > 0 then efecto.base + (nivel - 1) * efecto.paso else 0
	end)
end

-- Lo que publica el servidor en cada jugador para que todos la vean: «JefePiedra|3» («» si no lleva ninguna).
function Mascotas.clave(cual: string, victorias: number): string
	return if Mascotas.Todas[cual] and victorias > 0 then `{cual}|{Mascotas.nivel(victorias)}` else ""
end
function Mascotas.leer(clave: unknown): (string?, number)
	if type(clave) ~= "string" then
		return nil, 0
	end
	local cual, nivel = string.match(clave, "^(%w+)|(%d)$")
	if not cual or not Mascotas.Todas[cual] then
		return nil, 0
	end
	return cual, math.clamp(tonumber(nivel) or 1, 1, Mascotas.Maximo)
end

-- La del jefe más difícil que ya venció (nil: ninguna). Es la que sale la primera vez a quien ya jugaba antes de que hubiera mascotas.
function Mascotas.mejor(vencidos: { [string]: number }): string?
	local mejor: string? = nil
	for _, jefe in Config.OrdenJefes do
		if Mascotas.Todas[jefe] and (vencidos[jefe] or 0) > 0 then
			mejor = jefe
		end
	end
	return mejor
end

-- Cómo pelea: va contra quien le acabas de pegar, y sólo contra enemigos (nunca contra otros jugadores).
Mascotas.Pelea = {
	Olvida = 4, -- segundos sin que le pegues y deja de atacarlo
	Alcance = 46, -- studs entre tú y él
	Espera = { 3.6, 3.4, 3.2, 3, 2.8 }, -- segundos entre un golpe y otro, según su nivel
	Tarda = 0.5, -- lo que tarda en llegarle desde que se lanza
	Parte = { 0.06, 0.068, 0.076, 0.084, 0.092 }, -- su daño por segundo contra el tuyo golpeando sin parar, según su nivel. Medido con `persona`: de cada 100 de daño, ella pone de 5 a 11 en nivel 1 y de 7 a 17 en nivel 5 (más si peleas de cerca, porque pegas menos)
}

return Mascotas
