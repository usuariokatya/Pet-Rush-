-- ModelLoader.luau (servidor)
-- Carga los modelos 3D de las mascotas con InsertService:LoadAsset (solo funciona en el servidor)
-- y los deja en ReplicatedStorage.PetRushModels/<IdMascota> para que los clientes los clonen.
-- Si un modelo no carga, se avisa con warn() y esa mascota se queda como bola de color.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetModels = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("PetModels"))

local ModelLoader = {}

local function load(folder: Folder, petId: string, assetId: number)
	local ok, result = pcall(function()
		return InsertService:LoadAsset(assetId)
	end)
	if not ok or not result then
		warn(
			string.format(
				"[PetRush] No se pudo cargar el modelo de %s (asset %d): %s",
				petId,
				assetId,
				tostring(result)
			)
		)
		return
	end

	-- Todo el contenido del asset va a un Model con el nombre de la mascota (sin scripts).
	local model = Instance.new("Model")
	model.Name = petId
	for _, child in ipairs(result:GetChildren()) do
		child.Parent = model
	end
	result:Destroy()
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BaseScript") then
			item:Destroy()
		end
	end

	if not model:FindFirstChildWhichIsA("BasePart", true) then
		warn(string.format("[PetRush] El modelo de %s (asset %d) no tiene piezas; se usa la bola.", petId, assetId))
		model:Destroy()
		return
	end
	model.Parent = folder
	print(string.format("[PetRush] modelo 3D cargado: %s", petId))
end

function ModelLoader.Start()
	local folder = Instance.new("Folder")
	folder.Name = "PetRushModels"
	folder.Parent = ReplicatedStorage

	for petId, entry in pairs(PetModels.ByPet) do
		if type(entry.AssetId) == "number" and entry.AssetId > 0 then
			task.spawn(load, folder, petId, entry.AssetId)
		end
	end
end

return ModelLoader
