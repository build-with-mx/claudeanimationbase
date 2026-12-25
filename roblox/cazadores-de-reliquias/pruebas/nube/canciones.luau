-- La música propia llegó completa al juego publicado y Roblox deja oírla. Una que siga en revisión no detiene nada: el juego toca su respaldo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local lista = ReplicatedStorage:WaitForChild("Canciones", 20)
assert(lista, "no llegaron los números de las canciones")
local suenan, tardan, total = {}, {}, 0
local prueba = {}
for nombre, id in lista:GetAttributes() do
	total += 1
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = id, 0
	s.Parent = SoundService
	s:Play()
	prueba[nombre] = s
end
assert(total >= 15, `sólo llegaron {total} canciones`)
local fin = os.clock() + 25
repeat
	task.wait(0.5)
	local faltan = false
	for nombre, s in prueba do
		if s.IsLoaded and s.TimeLength > 1 then
			table.insert(suenan, nombre)
			prueba[nombre] = nil
			s:Destroy()
		else
			faltan = true
		end
	end
until not faltan or os.clock() > fin
for nombre, s in prueba do
	table.insert(tardan, nombre)
	s:Destroy()
end
table.sort(suenan)
return `{#suenan} de {total} canciones cargan` .. (if #tardan > 0 then ` (no cargaron: {table.concat(tardan, ", ")})` else "")
