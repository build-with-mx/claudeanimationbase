--!strict
-- Rarezas y probabilidades. Los mismos números que se usan para sortear se muestran al jugador.
local Botin = {}

export type Rareza = {
	nombre: string, icono: string, color: Color3,
	dano: number, -- multiplicador de daño
	espera: number, -- multiplicador del tiempo de recarga
	robaVida: number, -- fracción del daño que te cura
	quema: number, -- daño extra por segundo durante 3 s
	venta: number, -- monedas si te sale repetida
	extra: string,
}

Botin.Rarezas = {
	{ nombre = "Común", icono = "⚪", color = Color3.fromRGB(200, 200, 200), dano = 1, espera = 1, robaVida = 0, quema = 0, venta = 10, extra = "" },
	{ nombre = "Raro", icono = "🔵", color = Color3.fromRGB(70, 140, 255), dano = 1.1, espera = 1, robaVida = 0, quema = 0, venta = 25, extra = "+10% de daño" },
	{ nombre = "Épico", icono = "🟣", color = Color3.fromRGB(170, 80, 255), dano = 1.2, espera = 1, robaVida = 0, quema = 0, venta = 70, extra = "+20% de daño" },
	{ nombre = "Legendario", icono = "🟡", color = Color3.fromRGB(255, 200, 40), dano = 1.32, espera = 0.95, robaVida = 0, quema = 0, venta = 200, extra = "+32% de daño · recarga 5% antes" },
	{ nombre = "Mítico", icono = "🔴", color = Color3.fromRGB(255, 70, 110), dano = 1.45, espera = 0.9, robaVida = 0, quema = 0, venta = 600, extra = "+45% de daño · recarga 10% antes" },
	{ nombre = "Secreto", icono = "🟢", color = Color3.fromRGB(60, 255, 200), dano = 1.6, espera = 0.9, robaVida = 0.05, quema = 0, venta = 1500, extra = "+60% de daño · recarga 10% antes · te cura al golpear" },
	{ nombre = "Divino", icono = "🌟", color = Color3.fromRGB(255, 250, 200), dano = 1.75, espera = 0.88, robaVida = 0.09, quema = 0, venta = 3000, extra = "+75% de daño · recarga 12% antes · te cura más al golpear" },
	{ nombre = "Infernal", icono = "🔥", color = Color3.fromRGB(255, 60, 0), dano = 1.9, espera = 0.85, robaVida = 0, quema = 3, venta = 6000, extra = "+90% de daño · recarga 15% antes · quema lo que golpea" },
} :: { Rareza }

-- Porcentajes en el orden de Rarezas. Cada fila suma 100.
Botin.Tablas = {
	Comun = { 70, 24, 5, 0.85, 0.1, 0.03, 0.015, 0.005 },
	Raro = { 35, 43, 17, 3.9, 0.8, 0.2, 0.07, 0.03 },
	Infernal = { 0, 45, 35, 15, 3.5, 1, 0.3, 0.2 },
	JefePiedra = { 0, 50, 32, 13, 3.5, 1, 0.3, 0.2 },
	JefeFaraon = { 0, 30, 40, 21, 6.5, 1.8, 0.45, 0.25 },
	JefeGuerra = { 0, 12, 40, 32, 11, 3.6, 0.9, 0.5 },
} :: { [string]: { number } }

-- `azar` es un número en [0, 1).
function Botin.sortear(tabla: string, azar: number): number
	local filas = Botin.Tablas[tabla]
	local resto = azar * 100
	local ultima = 1
	for i, p in filas do
		if p > 0 then
			ultima = i
			if resto < p then
				return i
			end
			resto -= p
		end
	end
	return ultima
end

-- Un objeto se guarda como "Espada|3" (familia y número de rareza): así no se puede duplicar.
function Botin.clave(familia: string, rareza: number): string
	return familia .. "|" .. rareza
end

function Botin.leer(clave: string): (string?, number)
	local familia, r = string.match(clave, "^(%a+)|(%d)$")
	local n = tonumber(r)
	if familia and n and Botin.Rarezas[n] then
		return familia, n
	end
	return nil, 0
end

return Botin
