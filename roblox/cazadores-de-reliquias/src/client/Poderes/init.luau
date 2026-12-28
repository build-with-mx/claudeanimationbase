--!strict
-- Cómo se ve cada familia de ataques: un módulo por familia, con sus cuatro ataques, su golpe de cerca (los poderes), lo que vuela, cómo
-- revienta y su remate del Rework II. Quién ataca, con qué fuerza y cuándo lo arma Ataques.
-- Cada módulo arma a su familia tres veces: con los colores de siempre, con los dos mezclados (Rework I) y con el segundo (Rework II).
local Habilidades = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Habilidades"))
local Estampas = require(script.Parent:WaitForChild("Estampas"))
local Espiritu = require(script.Parent:WaitForChild("Espiritu"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Cine = require(script.Parent:WaitForChild("Cine"))

-- Lo que hace un proyectil mientras viaja. `giro` crece con el tiempo; `avance` = studs de este cuadro.
export type Vuelo = { mueve: (cf: CFrame, giro: number, avance: number) -> (), acaba: () -> () }
export type Poder = {
	usa: Vfx.Pedido, -- formas y dibujos que necesita (los de todos ya vienen)
	estampas: Estampas.Juego,
	duerme: string?, -- el jefe que vive en ella y sale en su ataque más fuerte (ver Espiritu)
	ataques: { (Vfx.Datos) -> () },
	cerca: ((Vfx.Datos) -> ())?,
	cierre: (Vfx.Datos) -> (), -- lo que se suma en el cuarto golpe seguido
	proyectil: ((p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3, combo: number) -> Vuelo)?, -- combo: qué golpe seguido es
	explosion: ((pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3) -> ())?,
	remate: (p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?) -> (), -- ya: su figura acaba de salir (Rework II del más fuerte); de: quién lo lanzó
}

local todos: { [string]: Poder } = {}
local mezclados: { [string]: Poder } = {}
local despiertos: { [string]: Poder } = {}
for _, m in script:GetChildren() do
	if m:IsA("ModuleScript") then
		local arma = (require :: any)(m) :: (otro: boolean, mezcla: boolean) -> Poder
		todos[m.Name], despiertos[m.Name] = arma(false, false), arma(true, false)
		mezclados[m.Name] = arma(false, true)
	end
end

local Poderes = {}
function Poderes.de(familia: string, rework: number?): Poder?
	if not rework or rework < 1 then
		return todos[familia]
	end
	return if rework >= Habilidades.CAMBIA then despiertos[familia] else mezclados[familia]
end
-- Alguien sacó una reliquia de esa familia: que vayan llegando sus formas y dibujos. Los del segundo color, sólo si tiene algún rework.
function Poderes.preparar(familia: string, rework: number?)
	local p = todos[familia]
	if p then
		Vfx.pide(p.usa)
		Vfx.pide({ dibujos = { "FxSello" .. familia } })
		if p.duerme then
			Espiritu.pide(p.duerme)
		end
		if rework and rework > 0 then
			Vfx.pide(despiertos[familia].usa)
		end
	end
end

return Poderes
