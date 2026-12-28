-- Todo lo que se ve (con su pieza esculpida) y todo lo que choca, con su lugar. Lo lee modelos/hundidos.py, que busca dónde te hundes en lo que
-- se ve o chocas con nada. No saca fotos. zona=Campo[+Nido…]
vestir()
M.sinPortada = true
M.iniciar(FUENTES)
M.avanzar(1)
local D = M.datos
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local j = M.entrar("Ana")
robot(j)
for _ = 1, 20 do if not J.estado(j) and #M.errores == 0 then M.avanzar(1) end end
J.estado(j).entidad.invulnerable = 1e9
for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do m.listo = 1e9 end
local function visto(d, k)
	local l = d.loc and d.loc[j]
	if l and l[k] ~= nil then return l[k] end
	return d.p[k]
end
local BASE = { Part = true, MeshPart = true, WedgePart = true, CornerWedgePart = true, TrussPart = true, UnionOperation = true }
local function n(x) return string.format("%.3f", x) end
for zona in string.gmatch(D.zona or "Campo", "%a+") do
	local z = Config[zona]
	teletransportar(j, (z.x0 + z.x1) / 2 + 3, (z.z0 + z.z1) / 2 + 3)
	M.avanzar(5)
	print("ZONA", zona, z.x0, z.x1, z.z0, z.z1)
	local function anda(x)
		for _, h in x.d.hijos do
			if BASE[h.d.clase] and (h.d.lado == nil or h.d.lado == j) then
				local cf, t = h.d.p.CFrame, h.d.p.Size
				local r = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z) / 2
				local p = cf.Position
				if p.X + r > z.x0 - 6 and p.X - r < z.x1 + 6 and p.Z + r > z.z0 - 6 and p.Z - r < z.z1 + 6 then
					local oculto = false
					for _, q in h.d.hijos do if q.d.clase == "SpecialMesh" and q.d.p.Scale and q.d.p.Scale.X == 0 then oculto = true end end
					local choca, tr = visto(h.d, "CanCollide"), visto(h.d, "Transparency") or 0
					local forma = if h.d.clase == "MeshPart" then (h.d.p.MeshId or "") elseif h.d.clase == "Part" then (h.d.p.Shape and h.d.p.Shape.Name or "Block") else h.d.clase
					local a, b, c = cf.XVector, cf.YVector, cf.ZVector
					if choca or (not oculto and tr < 0.7) then
						print("P", h.Name, if choca then 1 else 0, if not oculto and tr < 0.7 then 1 else 0, forma == "" and "Block" or forma, tostring(h.d.p.Material and h.d.p.Material.Name or "?"),
							n(p.X), n(p.Y), n(p.Z), n(a.X), n(a.Y), n(a.Z), n(b.X), n(b.Y), n(b.Z), n(c.X), n(c.Y), n(c.Z), n(t.X), n(t.Y), n(t.Z), h:GetAttribute("Cubre") and 1 or 0)
					end
				end
			end
			if h.d.clase ~= "Camera" and h.Name ~= "Efectos" and h.Name ~= "Enemigos" and h.Name ~= "Ana" and h.Name ~= "Motas" then anda(h) end
		end
	end
	anda(M.workspace)
end
fin()
