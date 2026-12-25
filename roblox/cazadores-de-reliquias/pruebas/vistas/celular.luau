-- La pantalla de juego en un celular con muesca (896 × 414, como un iPhone): qué tanto estorba lo que ponemos encima.
M.conMuesca()
vestir(table.unpack(CHICOS))
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.Touch
M.workspace.CurrentCamera.ViewportSize = { X = 896, Y = 414 }
local j = M.entrar("Ana")
robot(j)
M.avanzar(2)
local e = J.estado(j)
local p = e.partida
p.nivel, p.monedas, p.puntos = 8, 1820, 0
p.vencidos = { JefePiedra = 1, JefeAlba = 1 }
p.reliquias.Lanza, p.reliquias.Hielo = 2, 2
p.experiencia.Lanza, p.experiencia.Hielo = Config.expHasta(8), Config.expHasta(8)
for f, r in p.reliquias do p.abiertos[f] = Config.ataquesAbiertos(r, (Config.nivelReliquia(p.experiencia[f] or 0))) end
p.arma, p.poder = "Lanza", "Hielo"
p.mision, p.avance = mision("faraon"), 0
M.lanzarEn("servidor", function()
	J.publicar(e)
	J.mandarInventario(e)
	for _, f in { "Lanza", "Hielo" } do J.rotular(e, f) end
	for id, n in { PocionVida = 2, PocionEnergia = 9, Amuleto = 9, PiedraRegreso = 6 } do J.darConsumible(j, id, n) end
end)
M.avanzar(5)
-- en medio del campamento con más enemigos
local mejor, cuantos = nil, 0
for _, a in M.workspace.Enemigos:GetChildren() do
	if not Config.Enemigos[a.Name].jefe then
		local n = 0
		for _, b in M.workspace.Enemigos:GetChildren() do if (b.Position - a.Position).Magnitude < 32 then n += 1 end end
		if n > cuantos then mejor, cuantos = a, n end
	end
end
e.entidad.invulnerable = 1e9
teletransportar(j, mejor.Position.X + 4, mejor.Position.Z + 22) mirar(j, mejor.Position) M.avanzar(1.2)
M.tocarBarra(j, "Lanza") M.avanzar(0.5)
M.avanzar(9)
teletransportar(j, mejor.Position.X + 4, mejor.Position.Z + 22) mirar(j, mejor.Position)
M.tocarNombre(j, "Mision") M.avanzar(0.8)
M.foto({ nombre = "mision", gui = j })
M.avanzar(9)
teletransportar(j, mejor.Position.X + 4, mejor.Position.Z + 22) mirar(j, mejor.Position) M.avanzar(0.8)
M.foto({ nombre = "guardada", gui = j })
M.tocarNombre(j, "Bolsa") M.avanzar(0.4)
M.foto({ nombre = "bolsa", gui = j })
M.avanzar(6)
teletransportar(j, mejor.Position.X + 4, mejor.Position.Z + 22) mirar(j, mejor.Position)
hum(j).Health = hum(j).MaxHealth * 0.3
M.avanzar(0.6)
M.foto({ nombre = "pocavida", gui = j })
hum(j).Health = hum(j).MaxHealth
M.lanzarEn("servidor", function() J.aviso(j, "⭐ ¡Nivel 9! 3 puntos por repartir en el menú", "nivel", "nivel") end)
M.avanzar(0.8)
M.foto({ nombre = "aviso", gui = j })
M.avanzar(5)
M.pulsar(j, "Menu") M.avanzar(0.6)
M.foto({ nombre = "menu", gui = j })
M.tocarNombre(j, "Reliquias") M.avanzar(0.6)
M.foto({ nombre = "menu-reliquias", gui = j })
M.tocarNombre(j, "Jefes") M.avanzar(0.6)
M.foto({ nombre = "menu-jefes", gui = j })
M.tocarNombre(j, "Tienda") M.avanzar(0.6)
M.foto({ nombre = "menu-tienda", gui = j })
fin()
