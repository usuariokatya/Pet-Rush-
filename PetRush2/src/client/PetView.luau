-- PetView.luau
-- Dibuja una mascota dentro de un menú: el modelo 3D real en un ViewportFrame.
-- Nunca deja un recuadro en blanco:
--   * Mientras el modelo no está (aún carga): círculo de color + "Cargando..." y espera a que llegue.
--   * Si no hay modelo (sin AssetId, o falló la carga): círculo de color (el mismo de siempre) y un
--     aviso warn() UNA sola vez por mascota con el nombre del modelo que falta.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local PetData = require(Shared:WaitForChild("PetData"))
local PetModels = require(Shared:WaitForChild("PetModels"))

local UI = require(script.Parent.UI)
local PetAccessories = require(script.Parent.PetAccessories)

local PetView = {}

PetView.LoadWaitSeconds = 10 -- cuánto se espera al modelo antes de dejar el círculo de color

local warned: { [string]: boolean } = {}

local function warnOnce(petId: string, reason: string)
	if warned[petId] then
		return
	end
	warned[petId] = true
	local entry = PetModels.ByPet[petId]
	warn(
		string.format(
			"[PetRush] Mascota '%s' sin modelo 3D (%s; FBX '%s', AssetId %s): se muestra un círculo de color.",
			petId,
			reason,
			entry and tostring(entry.Fbx) or "?",
			entry and tostring(entry.AssetId) or "?"
		)
	)
end

local function findTemplate(petId: string): Model?
	local models = ReplicatedStorage:FindFirstChild("PetRushModels")
	local template = models and models:FindFirstChild(petId)
	if template and template:IsA("Model") then
		return template
	end
	return nil
end

-- Pone el modelo dentro del ViewportFrame y coloca la cámara. Devuelve true si salió bien.
local function fillViewport(viewport: ViewportFrame, template: Model, def, silhouette: boolean?): boolean
	local ok, err = pcall(function()
		local model = template:Clone()
		for _, item in ipairs(model:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Anchored = true
				if silhouette then
					-- Bloqueada: silueta oscura, sin detalles.
					item.Color = Color3.fromRGB(14, 18, 40)
					item.Material = Enum.Material.SmoothPlastic
				elseif item:IsA("MeshPart") and item.TextureID == "" then
					item.Color = def.Color -- las FBX no llevan textura
				end
			elseif item:IsA("Script") or item:IsA("LocalScript") then
				item:Destroy()
			end
		end
		if not silhouette then
			for _, item in ipairs(model:GetDescendants()) do
				if item:IsA("BasePart") then
					PetAccessories.Finish(item, def)
				end
			end
			PetAccessories.Add(model, def)
		end
		model.Parent = viewport
		local cf, size = model:GetBoundingBox()
		local camera = Instance.new("Camera")
		local distance = math.max(size.X, size.Y, size.Z, 0.5) * 1.9
		camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0.7, 0.45, 1).Unit * distance, cf.Position)
		camera.Parent = viewport
		viewport.CurrentCamera = camera
	end)
	if not ok then
		warn("[PetRush] PetView: no se pudo dibujar el modelo: " .. tostring(err))
	end
	return ok
end

-- Crea el visor dentro de `parent`. `props` admite Position, AnchorPoint, Size, ZIndex y Silhouette
-- (true = mascota bloqueada: silueta oscura con "?", sin revelar su color).
-- Devuelve el Frame contenedor.
function PetView.Create(parent: Instance, petId: string, props): Frame
	local def = PetData.Pets[petId]
	local rarity = def and PetData.Rarities[def.Rarity]
	local holder = UI.Create("Frame", {
		Name = "PetView",
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		BackgroundTransparency = 1,
		ZIndex = props.ZIndex or 1,
		Parent = parent,
	})
	if not def then
		return holder
	end

	-- Círculo de color: es el aspecto de reserva y lo que se ve mientras carga.
	local circle = UI.Create("Frame", {
		Name = "Placeholder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.9),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = if props.Silhouette then UI.Colors.Panel else def.Color,
		ZIndex = (props.ZIndex or 1),
		Parent = holder,
	}, {
		UI.Corner(100),
		UI.Stroke(if props.Silhouette then UI.Colors.Disabled else (rarity and rarity.Color or def.Color), 4),
	})
	if props.Silhouette then
		UI.Label({
			Text = "?",
			TextSize = 22,
			TextColor3 = UI.Colors.Disabled,
			Size = UDim2.fromScale(1, 1),
			ZIndex = (props.ZIndex or 1) + 1,
			Parent = circle,
		})
	end

	local entry = PetModels.ByPet[petId]
	if not entry or not PetModels.HasMesh(petId) then
		warnOnce(petId, "no tiene AssetId")
		return holder
	end

	local function show(template: Model)
		local viewport = Instance.new("ViewportFrame")
		viewport.Name = "Viewport"
		viewport.BackgroundTransparency = 1
		viewport.Size = UDim2.fromScale(1, 1)
		viewport.ZIndex = (props.ZIndex or 1) + 1
		viewport.Ambient = if props.Silhouette then Color3.new(0, 0, 0) else Color3.fromRGB(170, 170, 185)
		viewport.LightColor = Color3.fromRGB(255, 250, 240)
		viewport.LightDirection = Vector3.new(-0.5, -1, -0.8)
		viewport.Parent = holder
		if fillViewport(viewport, template, def, props.Silhouette) then
			circle.Visible = false
		else
			viewport:Destroy()
			warnOnce(petId, "el modelo no se pudo dibujar")
		end
	end

	local template = findTemplate(petId)
	if template then
		show(template)
		return holder
	end

	-- Todavía no está: "Cargando..." y esperar a que el servidor lo suba a PetRushModels.
	local loading = UI.Label({
		Text = if props.Silhouette then "" else "Cargando...",
		TextSize = 14,
		Size = UDim2.fromScale(1, 0.25),
		Position = UDim2.fromScale(0, 0.375),
		ZIndex = (props.ZIndex or 1) + 2,
		Parent = holder,
	})
	task.spawn(function()
		local models = ReplicatedStorage:WaitForChild("PetRushModels", PetView.LoadWaitSeconds)
		local found: Model? = nil
		if models then
			local candidate = models:WaitForChild(petId, PetView.LoadWaitSeconds)
			if candidate and candidate:IsA("Model") then
				found = candidate
			end
		end
		if not holder.Parent then
			return -- el menú se cerró mientras tanto
		end
		loading:Destroy()
		if found then
			show(found)
		else
			warnOnce(petId, "el modelo no llegó en " .. PetView.LoadWaitSeconds .. " s")
		end
	end)
	return holder
end

return PetView
