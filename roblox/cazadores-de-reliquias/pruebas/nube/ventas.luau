-- Lo que se vende con Robux: el servidor anotó el número de cada cosa, sin repetir. (Que Roblox conozca esos números lo revisa nube.py antes de
-- guardar el juego, porque desde aquí no se le puede preguntar. Y comprar de verdad sólo se puede con una persona adentro: cómo se cobra y se
-- entrega lo comprueba pruebas/robux.luau.)
local lista = game:GetService("ReplicatedStorage"):WaitForChild("Ventas", 30)
assert(lista, "el servidor no anotó lo que se vende")
local total, vistos = 0, {}
for clave, id in lista:GetAttributes() do
	local cual = `{if string.sub(clave, 1, 5) == "Pase_" then "pase" else "producto"} {id}` -- son listas aparte: ahí sí puede repetirse un número
	assert(type(id) == "number" and id > 0, `{clave} no trae un número`)
	assert(not vistos[cual], `{clave} y {vistos[cual]} traen el mismo número`)
	vistos[cual] = clave
	total += 1
end
assert(total >= 32, `sólo {total} cosas tienen número: corre herramientas/tienda.py crear`)
return `{total} cosas a la venta, cada una con su número`
