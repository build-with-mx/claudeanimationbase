--!strict
-- Lo escribe modelos/estampas.py --medidas: de cada estampa animada, cuántos puntos mide un cuadro en su hoja de 4×4 y si da vueltas
-- (ciclo) o pasa una sola vez. Los copos (Bocanada, Estela) son partículas y lo que va fijo en el piso no se anima: no salen aquí.
local Hojas: { [string]: { lado: number, ciclo: boolean } } = {
	EstFuegoAura = { lado = 96, ciclo = true },
	EstFuegoBola = { lado = 96, ciclo = true },
	EstFuegoBrota = { lado = 128, ciclo = false },
	EstFuegoCometa = { lado = 128, ciclo = true },
	EstFuegoEstalla = { lado = 128, ciclo = false },
	EstFuegoFenix = { lado = 96, ciclo = true },
	EstFuegoOnda = { lado = 128, ciclo = false },
	EstFuegoQueda = { lado = 96, ciclo = true },
	EstFuegoTajo = { lado = 128, ciclo = false },
	EstHieloAura = { lado = 96, ciclo = true },
	EstHieloBola = { lado = 96, ciclo = true },
	EstHieloBrota = { lado = 128, ciclo = false },
	EstHieloCiervo = { lado = 96, ciclo = false },
	EstHieloEstalla = { lado = 128, ciclo = false },
	EstHieloOnda = { lado = 128, ciclo = false },
	EstHieloQueda = { lado = 96, ciclo = true },
	EstHieloVentisca = { lado = 96, ciclo = true },
}
return Hojas
