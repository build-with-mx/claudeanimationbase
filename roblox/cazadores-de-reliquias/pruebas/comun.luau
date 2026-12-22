-- Ayudas para las pruebas: robots que caminan y pelean con los mismos botones que una persona.
local v3 = M.v3
local function revisar(nombre, ok, detalle)
	print((if ok then "ok     " else "FALLA  ") .. nombre .. (if detalle ~= nil then "  →  " .. tostring(detalle) else ""))
end
local function fin()
	for _, e in M.errores do
		print("FALLA  error al ejecutar: " .. e)
	end
	for i, a in M.avisos do
		if i <= 5 then print("aviso  " .. a) end
	end
	print(string.format("LISTO  %.0f s simulados, peor cuadro %.1f ms", M.tiempo(), M.peorPaso * 1000))
end
local robots = {}
local rayos = {}
local function raiz(j)
	local c = j.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function hum(j)
	local c = j.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function vivo(j)
	local h = hum(j)
	return h ~= nil and h.Health > 0
end
local function plano(v) return v3(v.X, 0, v.Z) end
local function pared(pos, dir, d)
	return M.workspace:Raycast(pos + v3(0, -0.5, 0), dir * d, { FilterDescendantsInstances = { M.workspace.Mapa } }) ~= nil
end
-- Mueve a cada robot hacia su destino a la velocidad de su personaje, sin atravesar paredes.
table.insert(M.fisica, function(dt)
	for j, r in robots do
		local rz, h = raiz(j), hum(j)
		if rz and h and h.Health > 0 then
			local imp = rz:FindFirstChild("Impulso")
			if imp then
				local v = plano(imp.VectorVelocity)
				if v.Magnitude > 0.1 and not pared(rz.Position, v.Unit, v.Magnitude * dt + 1.5) then
					rz.CFrame = rz.CFrame + v * dt
				end
			end
			h.MoveDirection = v3()
			if r.destino then
				local hacia = plano(r.destino - rz.Position)
				if hacia.Magnitude > (r.cerca or 3) and h.WalkSpeed > 0 then
					r.lado = r.lado or 1
					for _, g in { 0, 40, -40, 80, -80, 120, -120 } do
						local d = M.CFrame.Angles(0, math.rad(g * r.lado), 0):VectorToWorldSpace(hacia.Unit)
						if not pared(rz.Position, d, 3.5) then
							h.MoveDirection = d
							rz.CFrame = M.CFrame.lookAt(rz.Position + d * h.WalkSpeed * dt, rz.Position + d * h.WalkSpeed * dt + d)
							break
						end
					end
				end
			end
		end
	end
end)
local function robot(j) robots[j] = {} return robots[j] end
-- La prueba mueve a la gente a propósito: se avisa a la protección contra teletransportes.
local function teletransportar(j, x, z)
	raiz(j).CFrame = M.CFrame.new(x, 3, z)
	M.modulo("ServerScriptService/Juego/Jugadores").estado(j).ultimaPos = nil
end
local function mirar(j, p)
	local r = raiz(j)
	r.CFrame = M.CFrame.lookAt(r.Position, v3(p.X, r.Position.Y, p.Z))
end
local function atr(j, n) return j:GetAttribute(n) end
local function enemigoCerca(pos, filtro)
	local mejor, d = nil, 1e9
	for _, e in M.workspace.Enemigos:GetChildren() do
		local x = plano(e.Position - pos).Magnitude
		if x < d and (not filtro or filtro(e)) then mejor, d = e, x end
	end
	return mejor, d
end
local function abrirCofre(j, id)
	for _, c in M.workspace.Mapa:GetChildren() do
		if c:GetAttribute("CofreId") == id then
			M.lanzarEn("servidor", function() c:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(j) end)
			return c
		end
	end
end
