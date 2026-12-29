-- El servidor de verdad arranca y se queda andando sin un solo error ni aviso (los renglones «[Testigo]» son nuestros y no cuentan).
task.wait(12)
local lineas, mal = 0, {}
for _, x in game:GetService("LogService"):GetLogHistory() do
	lineas += 1
	local feo = x.messageType == Enum.MessageType.MessageError or x.messageType == Enum.MessageType.MessageWarning
	if feo and not string.find(x.message, "[Testigo]", 1, true) then
		table.insert(mal, string.sub(x.message, 1, 300))
	end
end
assert(#mal == 0, `el servidor se quejó {#mal} veces: {table.concat(mal, " | ", 1, math.min(#mal, 5))}`)
return `sin errores ni avisos ({lineas} renglones en su registro)`
