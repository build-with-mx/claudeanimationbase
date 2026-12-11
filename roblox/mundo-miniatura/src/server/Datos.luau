--!strict
-- Guardado automático con "candado de sesión": mientras un servidor tiene tu partida abierta,
-- ningún otro puede sobrescribirla. Así no se pierde nada si cambias de servidor rápido.
-- Siempre con UpdateAsync que mira el valor anterior (nunca SetAsync a ciegas).
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Datos = {}

export type Partida = {
	version: number,
	nivel: number,
	exp: number,
	materiales: { [string]: number },
	objetos: { [string]: boolean },
	vendas: number,
	mision: number,
	energia: number,
	escondites: { { number } }, -- posiciones {x, y, z}, la última es la más nueva
	encargo: number, -- índice del encargo de Rita (más que el total = todos hechos)
	encargoAceptado: boolean,
	encargoProgreso: number,
	habilidades: { string }, -- aprendidas
	equipadas: { string }, -- 2 casillas ("" = vacía)
}

local VERSION = 1
local CANDADO_VENCE = 15 * 60 -- un candado sin renovar en 15 min se considera abandonado

local almacen: DataStore? = nil
do
	local ok, resultado = pcall(function()
		return DataStoreService:GetDataStore("MundoMiniatura_v1")
	end)
	if ok then
		almacen = resultado
	else
		warn("[Datos] Sin DataStore:", resultado)
	end
end

function Datos.nueva(): Partida
	return {
		version = VERSION,
		nivel = 1,
		exp = 0,
		materiales = { Clips = 0, Botones = 0, Pelusa = 0, Hilo = 0, Mandibula = 0, PataSaltamontes = 0, LlaveCuerda = 0 },
		objetos = {},
		vendas = 0,
		mision = 1,
		energia = 100,
		escondites = {},
		encargo = 1,
		encargoAceptado = false,
		encargoProgreso = 0,
		habilidades = {},
		equipadas = { "", "" },
	}
end

local function numero(v: any, defecto: number, minimo: number, maximo: number): number
	if type(v) ~= "number" or v ~= v or not math.isfinite(v) then
		return defecto
	end
	return math.clamp(v, minimo, maximo)
end

-- Convierte lo que venga guardado en una Partida válida (rellena lo que falte).
local function normalizar(crudo: any): Partida
	local p = Datos.nueva()
	if type(crudo) ~= "table" then
		return p
	end
	p.nivel = math.floor(numero(crudo.nivel, 1, 1, 1000))
	p.exp = numero(crudo.exp, 0, 0, 1e9)
	p.vendas = math.floor(numero(crudo.vendas, 0, 0, 999))
	p.mision = math.floor(numero(crudo.mision, 1, 1, 1000))
	p.energia = numero(crudo.energia, 100, 0, 100)
	p.encargo = math.floor(numero(crudo.encargo, 1, 1, 1000))
	p.encargoAceptado = crudo.encargoAceptado == true
	p.encargoProgreso = math.floor(numero(crudo.encargoProgreso, 0, 0, 1e6))
	if type(crudo.habilidades) == "table" then
		for _, id in crudo.habilidades do
			if type(id) == "string" and #id < 40 and not table.find(p.habilidades, id) and #p.habilidades < 50 then
				table.insert(p.habilidades, id)
			end
		end
	end
	if type(crudo.equipadas) == "table" then
		for i = 1, 2 do
			local id = crudo.equipadas[i]
			if type(id) == "string" and table.find(p.habilidades, id) then
				p.equipadas[i] = id
			end
		end
	end
	if type(crudo.materiales) == "table" then
		for clave in p.materiales do
			p.materiales[clave] = math.floor(numero(crudo.materiales[clave], 0, 0, 1e6))
		end
	end
	if type(crudo.objetos) == "table" then
		for clave, valor in crudo.objetos do
			if type(clave) == "string" and valor == true then
				p.objetos[clave] = true
			end
		end
	end
	if type(crudo.escondites) == "table" then
		for _, e in crudo.escondites do
			if type(e) == "table" and #p.escondites < 3 then
				local x, y, z = numero(e[1], 0, -1e4, 1e4), numero(e[2], 0, -1e4, 1e4), numero(e[3], 0, -1e4, 1e4)
				table.insert(p.escondites, { x, y, z })
			end
		end
	end
	return p
end

local function clave(userId: number): string
	return "jugador_" .. userId
end

-- Devuelve la partida y si se podrá guardar (false = se juega sin guardar esta vez).
function Datos.cargar(userId: number): (Partida, boolean)
	local store = almacen
	if not store then
		return Datos.nueva(), false
	end
	local intentos = if RunService:IsStudio() then 1 else 5
	for intento = 1, intentos do
		local ocupada = false
		local ok, resultado = pcall(function()
			return store:UpdateAsync(clave(userId), function(viejo: any)
				local registro = if type(viejo) == "table" then viejo else {}
				local candado = registro.candado
				if
					type(candado) == "table"
					and candado.servidor ~= game.JobId
					and type(candado.hora) == "number"
					and os.time() - candado.hora < CANDADO_VENCE
				then
					ocupada = true
					return nil -- otro servidor la tiene abierta: no tocar
				end
				ocupada = false
				registro.candado = { servidor = game.JobId, hora = os.time() }
				return registro
			end)
		end)
		if ok and not ocupada then
			local registro = resultado :: any
			return normalizar(if type(registro) == "table" then registro.datos else nil), true
		end
		if not ok then
			warn("[Datos] No se pudo cargar:", resultado)
		end
		if intento < intentos then
			task.wait(intento * 2)
		end
	end
	return Datos.nueva(), false
end

-- soltar = true al salir del juego: libera el candado para el siguiente servidor.
function Datos.guardar(userId: number, partida: Partida, soltar: boolean): boolean
	local store = almacen
	if not store then
		return false
	end
	local ok, err = pcall(function()
		store:UpdateAsync(clave(userId), function(viejo: any)
			local registro = if type(viejo) == "table" then viejo else {}
			local candado = registro.candado
			if type(candado) == "table" and candado.servidor ~= game.JobId then
				return nil -- otro servidor se quedó con la partida: no la pisamos
			end
			registro.datos = partida
			registro.candado = if soltar then nil else { servidor = game.JobId, hora = os.time() }
			return registro
		end)
	end)
	if not ok then
		warn("[Datos] No se pudo guardar:", err)
	end
	return ok
end

return Datos
