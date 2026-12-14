-- PetFollow.luau
-- Dibuja y mueve las mascotas equipadas de TODOS los jugadores.
-- El servidor solo publica el atributo "EquippedPets" (ids separados por comas);
-- cada cliente construye las mascotas en local, así no cuesta nada al servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PetData = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("PetData"))
local PetModels = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("PetModels"))
local PetStyle = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("PetStyle"))

local PetAccessories = require(script.Parent.PetAccessories)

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

-- Brillo sutil para que se vean: luz suave de su color y, desde Rara, chispitas del color de su rareza.
local function addGlow(body: BasePart, def: any)
	local rarity = PetData.Rarities[def.Rarity]
	local light = Instance.new("PointLight")
	light.Color = if def.Rarity == "Common" then def.Color else rarity.Color
	light.Range = if def.Rarity == "Legendary" then 12 else 8
	light.Brightness = 0.5 * PetStyle.For(def.Rarity).LightBoost
	light.Parent = body
	if PetStyle.For(def.Rarity).SparkRate > 0 then
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(rarity.Color)
		sparks.LightEmission = 1
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		sparks.Lifetime = NumberRange.new(0.8, 1.4)
		sparks.Speed = NumberRange.new(0.5, 1.5)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Rate = PetStyle.For(def.Rarity).SparkRate
		sparks.Parent = body
	end
end

-- Modelo 3D de la mascota: lo carga el servidor (ModelLoader) en ReplicatedStorage.PetRushModels.
-- Si no está (AssetId 0, aún cargando o falló), devuelve nil y se dibuja la bola de siempre.
local warnedMissing: { [string]: boolean } = {}

local function modelTemplate(petId: string): Model?
	local entry = PetModels.ByPet[petId]
	if not entry or entry.AssetId == 0 then
		return nil
	end
	local models = ReplicatedStorage:FindFirstChild("PetRushModels")
	local template = models and models:FindFirstChild(petId)
	if template and template:IsA("Model") then
		return template
	end
	-- Diagnostico: el servidor ya termino de cargar y este modelo no esta. Un solo aviso por mascota.
	if models and models:GetAttribute("Listo") and not warnedMissing[petId] then
		warnedMissing[petId] = true
		warn(
			string.format(
				"[PetRush] Mascota %s sin modelo 3D en el cliente (asset %d, FBX %s, ruta ReplicatedStorage.PetRushModels.%s): se dibuja la bola. Mira el aviso del servidor.",
				petId,
				entry.AssetId,
				tostring(entry.Fbx),
				petId
			)
		)
	end
	return nil
end

local function buildMeshPet(petId: string, def: any, scale: number): Model?
	local template = modelTemplate(petId)
	if not template then
		return nil
	end
	local entry = PetModels.ByPet[petId]
	local ok, result = pcall(function()
		local model = template:Clone()
		model.Name = petId
		-- La pieza más grande es el cuerpo principal.
		local body: BasePart? = nil
		for _, item in ipairs(model:GetDescendants()) do
			if item:IsA("BasePart") then
				configure(item)
				-- Las FBX no llevan textura: se tiñen con el color de la mascota.
				if item:IsA("MeshPart") and item.TextureID == "" then
					item.Color = def.Color
				end
				PetAccessories.Finish(item, def)
				if not body or item.Size.Magnitude > body.Size.Magnitude then
					body = item
				end
			end
		end
		if not body then
			error("el modelo no tiene piezas")
		end
		model.PrimaryPart = body
		-- Tamaño: unos 3.4 studs de alto, multiplicado por la rareza.
		local _, size = model:GetBoundingBox()
		model:ScaleTo(model:GetScale() * (3.4 / math.max(size.Y, 0.01)) * scale * entry.Scale)
		model:SetAttribute("Yaw", entry.Yaw or 0)
		addGlow(body, def)
		PetAccessories.Add(model, def)
		return model
	end)
	if not ok then
		warn(string.format("[PetRush] No se pudo usar el modelo de %s: %s", petId, tostring(result)))
		return nil
	end
	return result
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
	body.Size = Vector3.one * 2.2 * scale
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

	addGlow(body, def)
	PetAccessories.Finish(body, def)
	PetAccessories.Add(model, def)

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

	-- Cuando el servidor termina de cargar un modelo, se redibujan las mascotas para usarlo.
	task.spawn(function()
		local models = ReplicatedStorage:WaitForChild("PetRushModels", 60)
		if not models then
			return
		end
		local function rebuildAll()
			local list = {}
			for player in pairs(tracked) do
				table.insert(list, player)
			end
			for _, player in ipairs(list) do
				rebuild(player)
			end
		end
		models.ChildAdded:Connect(rebuildAll)
		-- al terminar la carga del servidor se redibuja una vez (asi salen los avisos de las que faltan)
		models:GetAttributeChangedSignal("Listo"):Connect(rebuildAll)
		rebuildAll()
	end)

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
							* CFrame.Angles(
								0,
								math.rad(entry.Model:GetAttribute("Yaw") or 0),
								math.sin(t * 2.2 + index) * 0.1
							)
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
