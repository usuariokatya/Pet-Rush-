-- State.luau
-- Copia local (solo lectura) de los datos que manda el servidor.
-- El cliente NUNCA decide monedas, XP ni mascotas: solo las muestra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("Remotes"))

local State = {}

State.Data = nil

local listeners: { (any) -> () } = {}

local function set(snapshot)
	State.Data = snapshot
	for _, listener in ipairs(listeners) do
		task.spawn(listener, snapshot)
	end
end

-- Se llama de inmediato si ya hay datos, y luego en cada actualización.
function State.Subscribe(listener: (any) -> ())
	table.insert(listeners, listener)
	if State.Data then
		task.spawn(listener, State.Data)
	end
end

function State.Start()
	Remotes.Event("StateUpdated").OnClientEvent:Connect(set)

	task.spawn(function()
		local ok, snapshot = pcall(function()
			return Remotes.Function("GetState"):InvokeServer()
		end)
		-- Si ya llegó una actualización más reciente por el evento, no la pisamos.
		if ok and snapshot and not State.Data then
			set(snapshot)
		end
	end)
end

return State
