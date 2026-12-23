--!strict
-- Medidas de los jefes hechos en Blender (generado por herramientas/modelos.py: no se edita a mano).
-- Desde el piso, con el frente en -Z. `luz`: pieza que brilla sola.
export type Pieza = { n: string, de: string, centro: Vector3, junta: string?, padre: string?, pivote: Vector3?, luz: Color3? }
export type Ficha = { alto: number, piezas: { Pieza } }

local Fichas: { [string]: Ficha } = {}

return Fichas
