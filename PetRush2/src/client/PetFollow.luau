-- PetFollow.luau
-- Dibuja y mueve las mascotas equipadas de TODOS los jugadores.
-- El servidor solo publica el atributo "EquippedPets" (ids separados por comas);
-- cada cliente construye las mascotas en local, así no cuesta nada al servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PetData = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("PetData"))
local PetModels = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("PetModels"))

local PetFollow = {}

type Entry = { Model: Model, Position: Vector3? }

local tracked: { [Player]: { Entries: { Entry } } } = {}
local folder: Folder

local function configure(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

-- Plantillas de MeshPart ya creadas (una por mascota). false = falló y se usa la bola.
local meshTemplates: { [string]: BasePart | boolean } = {}

local function meshTemplate(petId: string): BasePart?
	local cached = meshTemplates[petId]
	if cached ~= nil then
		return if typeof(cached) == "Instance" then cached else nil
	end
	local entry = PetModels.ByPet[petId]
	if not entry or entry.MeshId == "" then
		meshTemplates[petId] = false
		return nil
	end
	local ok, result = pcall(function()
		return InsertService:CreateMeshPartAsync(
			entry.MeshId,
			Enum.CollisionFidelity.Box,
			Enum.RenderFidelity.Automatic
		)
	end)
	if not ok or not result then
		warn(
			string.format("[PetRush] No se pudo cargar el modelo de %s (%s): %s", petId, entry.MeshId, tostring(result))
		)
		meshTemplates[petId] = false
		return nil
	end
	meshTemplates[petId] = result
	return result
end

local function buildMeshPet(petId: string, def: any, scale: number): Model?
	local template = meshTemplate(petId)
	if not template then
		return nil
	end
	local entry = PetModels.ByPet[petId]
	local body = template:Clone()
	body.Name = "Body"
	body.Color = def.Color
	if entry.TextureId ~= "" then
		body.TextureID = entry.TextureId
	end
	-- Ajusta el tamaño para que el modelo mida unos 2.5 studs de alto, multiplicado por la rareza.
	local height = math.max(body.Size.Y, 0.01)
	body.Size = body.Size * (2.5 / height) * scale * entry.Scale
	configure(body)
	local model = Instance.new("Model")
	model.Name = petId
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("Yaw", entry.Yaw or 0)
	if def.Rarity == "Legendary" then
		local light = Instance.new("PointLight")
		light.Color = PetData.Rarities[def.Rarity].Color
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = body
	end
	return model
end

local function buildPet(petId: string): Model
	local def = PetData.Pets[petId]
	local rarity = PetData.Rarities[def.Rarity]
	local scale = rarity.Scale

	local meshModel = buildMeshPet(petId, def, scale)
	if meshModel then
		return meshModel
	end

	local model = Instance.new("Model")
	model.Name = petId

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * 1.7 * scale
	body.Color = def.Color
	body.Material = Enum.Material.SmoothPlastic
	configure(body)
	body.Parent = model
	model.PrimaryPart = body

	for _, side in ipairs({ -1, 1 }) do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.one * 0.32 * scale
		eye.Color = Color3.fromRGB(25, 25, 35)
		eye.Material = Enum.Material.SmoothPlastic
		eye.CFrame = body.CFrame * CFrame.new(side * 0.3 * scale, 0.2 * scale, -0.68 * scale)
		configure(eye)
		eye.Parent = model
	end

	-- Las legendarias brillan.
	if def.Rarity == "Legendary" then
		local light = Instance.new("PointLight")
		light.Color = rarity.Color
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = body
	end

	return model
end

local function clear(player: Player)
	local record = tracked[player]
	if record then
		for _, entry in ipairs(record.Entries) do
			entry.Model:Destroy()
		end
		tracked[player] = nil
	end
end

local function rebuild(player: Player)
	clear(player)

	local csv = player:GetAttribute("EquippedPets")
	if type(csv) ~= "string" or csv == "" then
		return
	end

	local entries: { Entry } = {}
	for petId in string.gmatch(csv, "[^,]+") do
		if PetData.Pets[petId] then
			table.insert(entries, { Model = buildPet(petId), Position = nil })
		end
	end
	tracked[player] = { Entries = entries }
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("EquippedPets"):Connect(function()
		rebuild(player)
	end)
	rebuild(player)
end

function PetFollow.Start()
	folder = Instance.new("Folder")
	folder.Name = "PetRushPets"
	folder.Parent = Workspace

	Players.PlayerAdded:Connect(watch)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
	Players.PlayerRemoving:Connect(clear)

	RunService.RenderStepped:Connect(function(dt)
		local alpha = 1 - math.exp(-dt * 9)
		local t = os.clock()

		for player, record in pairs(tracked) do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			local count = #record.Entries

			for index, entry in ipairs(record.Entries) do
				if hrp and hrp:IsA("BasePart") then
					local side = (index - (count + 1) / 2) * 3.2
					local bob = math.sin(t * 3 + index) * 0.25
					local target = (hrp.CFrame * CFrame.new(side, -0.8 + bob, 4.5)).Position

					local position = entry.Position or target
					position = position:Lerp(target, alpha)
					entry.Position = position

					if entry.Model.Parent ~= folder then
						entry.Model.Parent = folder
					end
					entry.Model:PivotTo(
						CFrame.lookAt(position, position + hrp.CFrame.LookVector)
							* CFrame.Angles(0, math.rad(entry.Model:GetAttribute("Yaw") or 0), 0)
					)
				else
					-- Sin personaje: ocultar y recolocar al reaparecer.
					entry.Position = nil
					entry.Model.Parent = nil
				end
			end
		end
	end)
end

return PetFollow
