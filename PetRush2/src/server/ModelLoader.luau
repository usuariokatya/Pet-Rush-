-- ModelLoader.luau (servidor)
-- Carga los modelos 3D de las mascotas con InsertService:LoadAsset (solo funciona en el servidor)
-- y los deja en ReplicatedStorage.PetRushModels/<IdMascota> para que los clientes los clonen.
-- Si un modelo no carga, se avisa con warn() y esa mascota se queda como bola de color.
--
-- Diagnostico (solo avisos, el respaldo no cambia):
--   * un warn por mascota que falla, con la mascota, el AssetId, el FBX, la ruta donde deberia quedar y el error;
--   * al terminar, un resumen "modelos 3D: X de N cargados" y el atributo Listo = true en PetRushModels
--     (el cliente lo usa para avisar una sola vez de las mascotas que se quedan como bola);
--   * si el lugar no esta publicado (PlaceId 0) o no tiene creador, se avisa: LoadAsset solo carga modelos del
--     creador del lugar, asi que en un .rbxl abierto desde archivo los modelos privados no cargan.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetModels = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("PetModels"))

local ModelLoader = {}

ModelLoader.Failed = {} -- petId -> texto del error (para el resumen y las pruebas)

local function fail(petId: string, assetId: number, reason: string)
	if ModelLoader.Failed[petId] then
		return -- un solo aviso por mascota
	end
	ModelLoader.Failed[petId] = reason
	local entry = PetModels.ByPet[petId]
	warn(
		string.format(
			"[PetRush] Modelo 3D de %s NO cargado (asset %d, FBX %s, ruta ReplicatedStorage.PetRushModels.%s): %s. Se usa la bola.",
			petId,
			assetId,
			entry and tostring(entry.Fbx) or "?",
			petId,
			reason
		)
	)
end

-- Devuelve true si el modelo quedo en la carpeta.
local function load(folder: Folder, petId: string, assetId: number): boolean
	local ok, result = pcall(function()
		return InsertService:LoadAsset(assetId)
	end)
	if not ok or not result then
		fail(petId, assetId, "LoadAsset: " .. tostring(result))
		return false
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
		fail(petId, assetId, "el asset no tiene piezas")
		model:Destroy()
		return false
	end
	model.Parent = folder
	print(string.format("[PetRush] modelo 3D cargado: %s", petId))
	return true
end

function ModelLoader.Start()
	local folder = Instance.new("Folder")
	folder.Name = "PetRushModels"
	folder.Parent = ReplicatedStorage

	if game.PlaceId == 0 or game.CreatorId == 0 then
		warn(
			string.format(
				"[PetRush] Este lugar no esta publicado (PlaceId %d, CreatorId %d): LoadAsset solo carga modelos del creador del lugar, asi que las mascotas 3D privadas pueden salir como bola.",
				game.PlaceId,
				game.CreatorId
			)
		)
	end

	local list = {}
	for petId, entry in pairs(PetModels.ByPet) do
		if type(entry.AssetId) == "number" and entry.AssetId > 0 then
			table.insert(list, { petId, entry.AssetId })
		end
	end
	local total, pending, loaded = #list, #list, 0
	local function finished()
		folder:SetAttribute("Cargados", loaded)
		folder:SetAttribute("Total", total)
		folder:SetAttribute("Listo", true)
		print(string.format("[PetRush] modelos 3D: %d de %d cargados", loaded, total))
	end
	if total == 0 then
		finished()
		return
	end
	for _, item in ipairs(list) do
		task.spawn(function()
			local petId, assetId = item[1], item[2]
			local ok, good = pcall(load, folder, petId, assetId)
			if not ok then
				fail(petId, assetId, "error inesperado: " .. tostring(good))
			elseif good then
				loaded += 1
			end
			pending -= 1
			if pending == 0 then
				finished()
			end
		end)
	end
end

return ModelLoader
