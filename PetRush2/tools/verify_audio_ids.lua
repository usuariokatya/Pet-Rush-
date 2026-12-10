-- verify_audio_ids.lua
-- Pegar en la Command Bar de Roblox Studio.
-- Verifica IDs de audio antes de usarlos en el juego (público infantil).
-- NO inventa IDs: usa solo los que Katya elija de la Creator Store.

local MarketplaceService = game:GetService("MarketplaceService")

-- RELLENA esta lista con IDs numéricos (number) o strings "rbxassetid://..."
local AUDIO_IDS = {
	-- 1234567890,
	-- "rbxassetid://1234567890",
}

local function normalizeId(entry)
	if typeof(entry) == "number" then
		return entry
	end
	if typeof(entry) == "string" then
		local digits = string.match(entry, "%d+")
		if digits then
			return tonumber(digits)
		end
	end
	return nil
end

local function boolText(v)
	return v and "SI" or "NO"
end

print("===== VERIFICACION DE AUDIO IDS =====")
if #AUDIO_IDS == 0 then
	warn("La lista AUDIO_IDS está vacía. Añade IDs y vuelve a ejecutar.")
end

for _, entry in ipairs(AUDIO_IDS) do
	local id = normalizeId(entry)
	if not id then
		warn("[INVALIDO] Entrada no reconocida:", tostring(entry))
		continue
	end

	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
	end)

	if not ok then
		warn(string.format("[ERROR] id=%d no se pudo consultar: %s", id, tostring(info)))
		continue
	end

	local assetTypeId = info.AssetTypeId
	local isAudio = assetTypeId == 3 -- Enum.AssetType.Audio
	local name = info.Name or "(sin nombre)"
	local creator = "(desconocido)"
	if typeof(info.Creator) == "table" then
		creator = info.Creator.Name or info.Creator.CreatorTargetId and tostring(info.Creator.CreatorTargetId) or creator
	end
	local forSale = info.IsForSale
	local isPublicDomain = info.IsPublicDomain

	print(string.format(
		"[AUDIO] id=%d | audio=%s (AssetTypeId=%s) | nombre=\"%s\" | creador=\"%s\" | IsForSale=%s | IsPublicDomain=%s | url=https://create.roblox.com/store/asset/%d",
		id,
		boolText(isAudio),
		tostring(assetTypeId),
		name,
		creator,
		tostring(forSale),
		tostring(isPublicDomain),
		id
	))

	if not isAudio then
		warn(string.format("  -> RECHAZAR: id=%d NO es Audio (AssetTypeId=%s)", id, tostring(assetTypeId)))
	end
end

print("===== FIN VERIFICACION =====")
