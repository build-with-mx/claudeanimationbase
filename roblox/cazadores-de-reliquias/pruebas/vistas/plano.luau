-- El mundo entero visto desde arriba, sin techos ni niebla, para dibujarle los nombres encima.
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local L = M.game:GetService("Lighting")
for _, x in L:GetDescendants() do
	if x:IsA("Atmosphere") then x.Density, x.Haze = 0, 0 end
	if x:IsA("ColorCorrectionEffect") or x:IsA("BloomEffect") then x.Enabled = false end
end
L.ClockTime, L.Brightness = 14, 2.4
L.Ambient, L.OutdoorAmbient = M.Color3.fromRGB(120, 120, 130), M.Color3.fromRGB(150, 150, 160)
local quitadas = 0
for _, p in M.workspace.Mapa:GetDescendants() do
	if p:IsA("BasePart") then
		local cf, s = p.CFrame, p.Size
		local alto = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
		local abajo = cf.Position.Y - alto / 2
		local ancha = s.X * s.Y * s.Z / math.max(alto, 0.1) > 60
		if string.find(p.Name, "Techo") or p.Name == "Rayo" or (abajo > 13 and ancha) then p:Destroy() quitadas += 1 end
	end
end
print("ok techos quitados " .. quitadas)
-- los escondites no salen en el mapa
for _, x in M.workspace.Mapa:GetChildren() do
	if x:GetAttribute("Escondida") then
		local c = x.Position
		for _, p in M.workspace.Mapa:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "Suelo" and p.Name ~= "Acantilado" and p.Name ~= "Limite" and p.Size.Magnitude < 60 then
				local d = p.Position - c
				if math.abs(d.X) < 19 and math.abs(d.Z) < 19 then p:Destroy() end
			end
		end
	end
end
M.workspace.CurrentCamera.ViewportSize = { X = 1200, Y = 1700 }
M.foto({ nombre = "plano", plano = true, de = j, campo = 43.3, lejos = 6000, cam = { 0, 1500, -100.9, 0, 0, -101 } })
fin()
