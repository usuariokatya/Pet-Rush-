-- Remotes.luau
-- Acceso centralizado a los RemoteEvent/RemoteFunction.
-- El servidor los crea con Remotes.Init(); el cliente los espera con WaitForChild.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FOLDER_NAME = "PetRushRemotes"

local EVENTS = {
	"StateUpdated", -- servidor -> cliente: instantánea de datos
	"Feedback", -- servidor -> cliente: recogida (número flotante, combo)
	"LevelUp", -- servidor -> cliente
	"Notify", -- servidor -> cliente: mensaje corto
	"HatchResult", -- servidor -> cliente: mascota obtenida
}

local FUNCTIONS = {
	"GetState", -- cliente -> servidor: pide la instantánea
	"Purchase", -- cliente -> servidor: (kind, id) -> {ok, message}
	"PetAction", -- cliente -> servidor: (action, petId) -> {ok, message}
	"Engage", -- cliente -> servidor: (action, arg) -> {ok, message, ...} recompensa diaria, misiones, ruleta, ajustes
}

local folder: Folder? = nil

-- Solo servidor.
function Remotes.Init()
	assert(RunService:IsServer(), "Remotes.Init solo se llama desde el servidor")
	if folder then
		return
	end

	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing then
		existing:Destroy()
	end

	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME

	for _, name in ipairs(EVENTS) do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in ipairs(FUNCTIONS) do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
	end

	folder.Parent = ReplicatedStorage
end

local function getFolder(): Folder
	if folder then
		return folder
	end
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
	return folder
end

function Remotes.Event(name: string): RemoteEvent
	return getFolder():WaitForChild(name) :: RemoteEvent
end

function Remotes.Function(name: string): RemoteFunction
	return getFolder():WaitForChild(name) :: RemoteFunction
end

return Remotes
