-- Collectibles.luau
-- Monedas y caramelos. La recogida la decide SOLO el servidor, midiendo la
-- distancia al personaje en un bucle (no depende de eventos Touched, que son
-- poco fiables y fueron la causa de que las monedas no reaparecieran).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Engagement = require(script.Parent.Engagement)

local Collectibles = {}

local TAG = "PetRushCollectible"

type Item = {
	Part: BasePart,
	Kind: string, -- "Coin" | "Candy"
	ZoneId: string,
	Home: Instance, -- carpeta donde vive cuando está visible
	Active: boolean,
}

local items: { Item } = {}
local combos: { [Player]: { Count: number, Last: number } } = {}
local rng = Random.new()

local function makeCoin(position: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = "Coin"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.5, 2.6, 2.6) -- el eje del cilindro es X: queda "de canto"
	part.Color = Color3.fromRGB(255, 205, 40)
	part.Material = Enum.Material.Metal
	part.Position = position
	return part
end

local function makeCandy(position: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = "Candy"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(2, 2, 2)
	part.Color = Color3.fromRGB(255, 90, 150)
	part.Material = Enum.Material.SmoothPlastic
	part.Position = position
	return part
end

local function configure(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	CollectionService:AddTag(part, TAG)
end

local function spawnItems(root: Folder)
	for _, zone in ipairs(Config.Zones) do
		local folder = Instance.new("Folder")
		folder.Name = zone.Id
		folder.Parent = root

		local function add(kind: string, count: number)
			for _ = 1, count do
				local position = Config.RandomSpawnPoint(zone, rng)
				local part = if kind == "Coin" then makeCoin(position) else makeCandy(position)
				configure(part)
				part:SetAttribute("Kind", kind)
				part.Parent = folder
				table.insert(items, {
					Part = part,
					Kind = kind,
					ZoneId = zone.Id,
					Home = folder,
					Active = true,
				})
			end
		end

		add("Coin", Config.Collect.CoinsPerZone)
		add("Candy", Config.Collect.CandiesPerZone)
	end
end

local function collect(player: Player, item: Item)
	local data = PlayerData.Get(player)
	local zone = Config.ZoneById[item.ZoneId]
	if not data or not zone then
		return
	end

	-- Sale del mundo hasta reaparecer (más barato que cambiar transparencias).
	item.Active = false
	local position = item.Part.Position
	item.Part.Parent = nil

	-- Combo.
	local now = os.clock()
	local combo = combos[player]
	if not combo then
		combo = { Count = 0, Last = 0 }
		combos[player] = combo
	end
	if now - combo.Last <= Config.Combo.WindowSeconds then
		combo.Count = math.min(combo.Count + 1, Config.Combo.MaxCombo)
	else
		combo.Count = 1
	end
	combo.Last = now
	local comboMultiplier = 1 + (combo.Count - 1) * Config.Combo.StepBonus

	-- Recompensa.
	local base = if item.Kind == "Coin" then Config.Collect.CoinValue else Config.Collect.CandyValue
	local xpBase = if item.Kind == "Coin" then Config.Collect.CoinXP else Config.Collect.CandyXP
	local total = base * zone.Multiplier * Stats.PetMultiplier(data) * comboMultiplier
	total *= Rewards.EventMultiplier(os.time()) -- +25% durante el evento navideño
	if item.Kind == "Coin" then
		total *= Stats.CoinMultiplier(data)
	end
	local amount = math.max(1, math.floor(total + 0.5))

	Economy.Add(player, if item.Kind == "Coin" then "Coins" else "Candies", amount)
	Economy.AddXP(player, math.max(1, math.floor(xpBase * zone.Multiplier + 0.5)))
	Engagement.OnCollect(player, item.Kind, combo.Count)

	Remotes.Event("Feedback"):FireClient(player, {
		Kind = item.Kind,
		Amount = amount,
		Position = position,
		Combo = combo.Count,
		ComboMultiplier = comboMultiplier,
		ComboWindow = Config.Combo.WindowSeconds,
	})

	-- Reaparición.
	local delay = rng:NextNumber(Config.Collect.RespawnMin, Config.Collect.RespawnMax)
	task.delay(delay, function()
		item.Part.Parent = item.Home
		item.Active = true
	end)
end

function Collectibles.Start(map: Folder)
	local root = map:FindFirstChild("Collectibles")
	assert(root, "El mapa no tiene carpeta Collectibles")
	spawnItems(root :: Folder)

	Players.PlayerRemoving:Connect(function(player)
		combos[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Collect.TickSeconds)

			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerData.Get(player)
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")

				if data and hrp and humanoid and humanoid.Health > 0 then
					local origin = hrp.Position
					local radius = Stats.PickupRadius(data)
					local radiusSq = radius * radius

					for _, item in ipairs(items) do
						if item.Active and data.Zones[item.ZoneId] then
							local offset = item.Part.Position - origin
							if offset.X * offset.X + offset.Y * offset.Y + offset.Z * offset.Z <= radiusSq then
								collect(player, item)
							end
						end
					end
				end
			end
		end
	end)
end

return Collectibles
