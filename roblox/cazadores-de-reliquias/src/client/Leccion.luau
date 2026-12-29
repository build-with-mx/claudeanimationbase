--!strict
-- La forja, la primera vez: la Herrera te explica qué es subir de categoría y qué es un rework, qué pide y qué ya traes, y te abre el menú en
-- tu reliquia (dónde tocar lo señala Senal). Cuando ya lo hiciste una vez, el yunque abre el menú sin más.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Aldea = require(Compartido:WaitForChild("Aldea"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Rumbo = require(Compartido:WaitForChild("Rumbo"))
local Dialogo = require(script.Parent:WaitForChild("Dialogo"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Menu = require(script.Parent:WaitForChild("Menu"))
local Relatos = require(script.Parent:WaitForChild("Relatos"))
local Vecinos = require(script.Parent:WaitForChild("Vecinos"))

local Leccion = {}
local ELLA = "Herrera"
local explico: { [string]: boolean } = {} -- lo que ya te contó en esta partida: la segunda vez va al grano

function Leccion.forja()
	local que = Interfaz.txt("Encargo")
	local cuenta = Relatos.Forja[que]
	local yaLoHizo = Players.LocalPlayer:GetAttribute("MisionLista") == true -- sólo le falta cobrar
	local f = if cuenta and not yaLoHizo and Interfaz.txt("Trabajo") == "" then Rumbo.forja(Interfaz.quien(), que) else nil
	if not f then
		Menu.abrir("Mejoras")
		return
	end
	local paginas: { Dialogo.Pagina } = {}
	for _, t in if explico[que] then {} else cuenta do
		table.insert(paginas, { t = t })
	end
	explico[que] = true
	local tiene, monedas = Interfaz.num("Esencias"), Interfaz.num("Monedas")
	table.insert(paginas, {
		t = `Para {if que == "evolucionar" then "evolucionar" else "hacerle un rework a"} {Habilidades.tu(f.familia)} pido esto. {if f.listo then Relatos.ForjaLista else Relatos.ForjaFalta}`,
		animo = if f.listo then "contento" else nil,
		fichas = {
			{ icono = f.familia, texto = `Nivel {math.min(f.nivel, f.pide)} de {f.pide}`, bien = f.nivel >= f.pide },
			{ icono = "Esencia", texto = `{math.min(tiene, f.esencias)} de {f.esencias}`, bien = tiene >= f.esencias },
			{ icono = "Monedas", texto = `{math.min(monedas, f.monedas)} de {f.monedas}`, bien = monedas >= f.monedas },
		},
		botones = { { nombre = "Forjar", texto = if f.listo then "¡VAMOS!" else "VER", hacer = function()
			Dialogo.cerrar()
			Menu.abrir("Mejoras", f.familia)
		end } },
	})
	local suya = Aldea.de(ELLA)
	Dialogo.abrir({
		quien = "herrera", nombre = "HERRERA", paginas = paginas, lugar = if suya then Vector3.new(suya.x, 3, suya.z) else nil,
		alCerrar = function()
			Vecinos.platicar(nil)
		end,
	})
	Vecinos.platicar(ELLA)
end

return Leccion
