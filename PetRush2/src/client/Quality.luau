-- Quality.luau
-- Ajusta cuánta nieve se dibuja para cuidar el rendimiento (sobre todo en móvil y portátiles).
-- Solo cambia la cantidad de partículas del cliente; el mapa es el mismo para todos.

local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Quality = {}

-- Niveles que ve el jugador en Ajustes. "Auto" elige según el dispositivo.
Quality.Levels = {
	{ Id = "Auto", Name = "Automática", Factor = nil },
	{ Id = "High", Name = "Alta", Factor = 1 },
	{ Id = "Medium", Name = "Media", Factor = 0.5 },
	{ Id = "Low", Name = "Baja", Factor = 0.2 },
}

local current = "Auto"
local baseRates: { [ParticleEmitter]: number } = {}

local function factorFor(levelId: string): number
	if levelId == "Auto" then
		return if UserInputService.TouchEnabled then 0.5 else 1
	end
	for _, level in ipairs(Quality.Levels) do
		if level.Id == levelId then
			return level.Factor or 1
		end
	end
	return 1
end

function Quality.Apply()
	local map = Workspace:FindFirstChild("PetRushMap")
	local snow = map and map:FindFirstChild("Nieve")
	if not snow then
		return
	end
	local factor = factorFor(current)
	for _, descendant in ipairs(snow:GetDescendants()) do
		if descendant:IsA("ParticleEmitter") then
			if not baseRates[descendant] then
				baseRates[descendant] = descendant.Rate
			end
			descendant.Rate = baseRates[descendant] * factor
		end
	end
end

function Quality.Set(levelId: string)
	current = levelId
	Quality.Apply()
end

function Quality.Get(): string
	return current
end

function Quality.Start()
	task.spawn(function()
		-- El mapa lo crea el servidor: espera a que llegue al cliente.
		Workspace:WaitForChild("PetRushMap", 30)
		task.wait(1)
		Quality.Apply()
	end)
end

return Quality
