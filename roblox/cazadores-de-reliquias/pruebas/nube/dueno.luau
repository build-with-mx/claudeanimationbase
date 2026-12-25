-- La pestaña de pruebas necesita saber quién hizo el juego: Roblox tiene que decirlo en un servidor de verdad.
assert(game.CreatorType == Enum.CreatorType.User, `el juego es de {game.CreatorType}: nadie vería la pestaña de pruebas`)
assert(game.CreatorId > 0, "Roblox no dice de quién es el juego")
assert(not game:GetService("RunService"):IsStudio(), "aquí cualquiera podría usar las ayudas de prueba")
assert(game:GetService("ReplicatedStorage").Remotos:FindFirstChild("Probar"), "falta el canal de las ayudas de prueba")
return "Roblox sabe de quién es el juego"
