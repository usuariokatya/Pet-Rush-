-- modelos_server_test.luau
-- Prueba de server/ModelLoader.luau con una API de Roblox simulada: carga correcta, LoadAsset que falla,
-- asset sin piezas, un solo aviso por mascota, resumen final (atributos Listo/Cargados/Total) y aviso de lugar
-- sin publicar. No sustituye la prueba en Studio: aqui no se puede saber si Roblox deja cargar un asset de verdad.

local passes, failures = 0, 0
local function check(name, cond, detail)
	if cond then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

-- API simulada ------------------------------------------------------------------------------------------------
local function newInstance(className, name)
	local inst = { ClassName = className, Name = name or className, Children = {}, Attributes = {}, Parent = nil }
	function inst:GetChildren()
		local list = {}
		for _, c in ipairs(self.Children) do
			table.insert(list, c)
		end
		return list
	end
	function inst:GetDescendants()
		local list = {}
		local function walk(node)
			for _, c in ipairs(node.Children) do
				table.insert(list, c)
				walk(c)
			end
		end
		walk(self)
		return list
	end
	function inst:IsA(class)
		if class == "BasePart" then
			return self.ClassName == "MeshPart" or self.ClassName == "Part"
		end
		if class == "BaseScript" then
			return self.ClassName == "Script" or self.ClassName == "LocalScript"
		end
		return self.ClassName == class
	end
	function inst:FindFirstChildWhichIsA(class)
		for _, d in ipairs(self:GetDescendants()) do
			if d:IsA(class) then
				return d
			end
		end
		return nil
	end
	function inst:FindFirstChild(n)
		for _, c in ipairs(self.Children) do
			if c.Name == n then
				return c
			end
		end
		return nil
	end
	function inst:SetAttribute(k, v)
		self.Attributes[k] = v
	end
	function inst:GetAttribute(k)
		return self.Attributes[k]
	end
	function inst:Destroy()
		self.Parent = nil
		self.Destroyed = true
	end
	return setmetatable(inst, {
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent")
				if old then
					for i, c in ipairs(old.Children) do
						if c == t then
							table.remove(old.Children, i)
							break
						end
					end
				end
				rawset(t, "_parent", v)
				if v then
					table.insert(v.Children, t)
				end
				return
			end
			rawset(t, k, v)
		end,
		__index = function(t, k)
			if k == "Parent" then
				return rawget(t, "_parent")
			end
			return nil
		end,
	})
end

Instance = {
	new = function(className)
		return newInstance(className)
	end,
}

local warnings, prints = {}, {}
warn = function(msg)
	table.insert(warnings, msg)
end
print_ = print
print = function(msg)
	table.insert(prints, msg)
end
task = {
	spawn = function(f, ...)
		f(...)
	end,
}

-- Mascotas de prueba: A carga, B falla, C viene vacio, D no tiene id (no se intenta)
local FAKE = {
	ByPet = {
		A = { Fbx = "a.fbx", AssetId = 11 },
		B = { Fbx = "b.fbx", AssetId = 22 },
		C = { Fbx = "c.fbx", AssetId = 33 },
		D = { Fbx = "d.fbx", AssetId = 0 },
	},
}

local calls = {}
local InsertService = {
	LoadAsset = function(_, id)
		calls[id] = (calls[id] or 0) + 1
		if id == 22 then
			error("User is not authorized to access Asset")
		end
		local container = newInstance("Model", "Container")
		if id == 11 then
			local mesh = newInstance("MeshPart", "Cuerpo")
			mesh.Parent = container
			local bad = newInstance("Script", "Malo")
			bad.Parent = container
		end
		return container
	end,
}

local function scenario(placeId, creatorId)
	warnings, prints, calls = {}, {}, {}
	local rs = newInstance("ReplicatedStorage", "ReplicatedStorage")
	local shared = {
		WaitForChild = function(_, n)
			return if n == "PetModels" then FAKE else nil
		end,
	}
	rs.WaitForChild = function(_, n)
		return if n == "PetRush" then shared else nil
	end
	game = {
		PlaceId = placeId,
		CreatorId = creatorId,
		GetService = function(_, n)
			if n == "InsertService" then
				return InsertService
			end
			return rs
		end,
	}
	require = function(m)
		return m
	end
	local ML = loadmod("server/ModelLoader.luau")()
	ML.Start()
	return ML, rs:FindFirstChild("PetRushModels")
end

print_("== ModelLoader ==")
local ML, folder = scenario(123, 954)
check("crea ReplicatedStorage.PetRushModels", folder ~= nil)
check("la mascota que carga queda en la carpeta con su nombre", folder:FindFirstChild("A") ~= nil)
check(
	"se quitan los scripts del asset",
	folder:FindFirstChild("A") and folder:FindFirstChild("A"):FindFirstChild("Malo") == nil
)
check("las que fallan no quedan en la carpeta", folder:FindFirstChild("B") == nil and folder:FindFirstChild("C") == nil)
check("sin id no se intenta cargar", calls[0] == nil and folder:FindFirstChild("D") == nil)
check("cada asset se pide una sola vez", calls[11] == 1 and calls[22] == 1 and calls[33] == 1)
check(
	"resumen: Listo, 1 de 3 cargados",
	folder:GetAttribute("Listo") == true and folder:GetAttribute("Cargados") == 1 and folder:GetAttribute("Total") == 3
)
local wB, wC = nil, nil
for _, w in ipairs(warnings) do
	if string.find(w, "Modelo 3D de B", 1, true) then
		wB = w
	end
	if string.find(w, "Modelo 3D de C", 1, true) then
		wC = w
	end
end
check(
	"el aviso de B lleva id, FBX, ruta y el error",
	wB ~= nil
		and string.find(wB, "asset 22", 1, true) ~= nil
		and string.find(wB, "b.fbx", 1, true) ~= nil
		and string.find(wB, "ReplicatedStorage.PetRushModels.B", 1, true) ~= nil
		and string.find(wB, "not authorized", 1, true) ~= nil,
	wB
)
check("el aviso de C dice que no tiene piezas", wC ~= nil and string.find(wC, "no tiene piezas", 1, true) ~= nil, wC)
check("dos avisos de mascotas (uno por cada una que falla)", #warnings == 2, #warnings)
check("ML.Failed guarda las que fallan", ML.Failed.B ~= nil and ML.Failed.C ~= nil and ML.Failed.A == nil)
local summary = false
for _, p in ipairs(prints) do
	if p == "[PetRush] modelos 3D: 1 de 3 cargados" then
		summary = true
	end
end
check("imprime el resumen", summary)

local _, folder2 = scenario(0, 0)
local unpublished = false
for _, w in ipairs(warnings) do
	if string.find(w, "no esta publicado", 1, true) then
		unpublished = true
	end
end
check("avisa si el lugar no esta publicado (PlaceId 0)", unpublished)
check("el respaldo no cambia: sigue cargando lo que puede", folder2:FindFirstChild("A") ~= nil)

print_(string.format("%d comprobaciones correctas, %d fallos", passes, failures))
if failures > 0 then
	error("modelos_server_test falló")
end
