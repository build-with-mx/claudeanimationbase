--!strict
-- Cómo está armado cada modelo del taller de pixel art: un módulo por modelo, escrito por herramientas/modelos.py.
-- Desde el piso, con el frente en -Z. `luz`: pieza que brilla sola. `tono`: el color promedio de su textura. `fase`: sólo se ve en esa fase del
-- jefe.
-- `cuelga`: capas y vendas (punta = de su articulación a la orilla libre, tope en grados). `flota`: piedras y brasas que giran.
export type Colgante = { punta: Vector3, tope: number, dura: number, atras: boolean }
export type Flotante = { eje: Vector3, gira: number, sube: number, fase: number }
export type Pieza = {
	n: string, de: string, centro: Vector3, junta: string?, padre: string?, pivote: Vector3?, luz: Color3?, tono: Color3?,
	fase: number?,
	cuelga: Colgante?, flota: Flotante?,
}
export type Ficha = { alto: number, piezas: { Pieza } }

local Fichas: { [string]: Ficha } = {}
for _, m in script:GetChildren() do
	if m:IsA("ModuleScript") then
		Fichas[m.Name] = (require :: any)(m) :: Ficha
	end
end

return Fichas
