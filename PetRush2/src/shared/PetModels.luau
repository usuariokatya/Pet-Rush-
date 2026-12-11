-- PetModels.luau
-- Modelos 3D de las mascotas. Cada mascota puede tener un AssetId: el ID del Model que devuelve la
-- subida con Open Cloud (tools/subir_assets.py). El servidor (ModelLoader) lo carga con LoadAsset y el
-- cliente (PetFollow) lo clona. Mientras AssetId sea 0 la mascota se dibuja como una bola de color con
-- dos ojos (Parts), igual que antes. Si el modelo no carga, también se usa la bola.
-- (MeshId, TextureId: campos antiguos, ya no se usan; se dejan para no romper nada.)
--
-- Para añadir un modelo: sube la FBX, copia su assetId y pégalo en AssetId de la mascota.
--
-- Cómo rellenarlo (ver docs/MODELOS_MASCOTAS.md):
--   1. Bulk Import de la FBX en Studio.
--   2. Selecciona el MeshPart importado y copia su propiedad MeshId ("rbxassetid://123...").
--   3. Pégalo en el campo MeshId de la mascota que corresponde (tabla de abajo).
--   TextureId es opcional (la FBX no lleva textura; el color sale de PetData.Color).
--   Yaw = giro en grados (0, 90, 180 o -90) si la mascota mira hacia un lado en Play.
--   Scale = multiplicador de tamaño por si el modelo sale grande o pequeño en Play.
--
-- Las FBX que sobran (otras especies/rarezas, regalo, baston) están en Extras para usarlas más adelante.

local PetModels = {}

PetModels.ByPet = {
	-- Mascotas navideñas (pets_navidad.py)
	MunecoNieve = { Fbx = "muneco_comun.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	RenoRojo = { Fbx = "reno_rara.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	GatoElfo = { Fbx = "gato_elfo_epica.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	BolaNavidad = { Fbx = "bola_legendaria.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	RenoDorado = { Fbx = "reno_legendaria.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	-- Mascotas dulces originales (pets_dulces.py)
	Gominola = { Fbx = "gominola.fbx", AssetId = 130820435172907, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	Piruleta = { Fbx = "piruleta.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	Galletita = { Fbx = "galletita.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	Nubecita = { Fbx = "nubecita.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	ConejoMenta = { Fbx = "conejo_menta.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	GatitoFresa = { Fbx = "gatito_fresa.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	OsitoChoco = { Fbx = "osito_choco.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	UnicornioDulce = { Fbx = "unicornio_dulce.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	PinguinoHielo = { Fbx = "pinguino_hielo.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	DragonCaramelo = { Fbx = "dragon_caramelo.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
	FenixMiel = { Fbx = "fenix_miel.fbx", AssetId = 0, MeshId = "", TextureId = "", Scale = 1, Yaw = 0 },
}

-- FBX generadas que todavía no son ninguna mascota del juego (sin uso en el código).
PetModels.Extras = {
	"muneco_rara.fbx",
	"muneco_epica.fbx",
	"muneco_legendaria.fbx",
	"reno_comun.fbx",
	"reno_epica.fbx",
	"gato_elfo_comun.fbx",
	"gato_elfo_rara.fbx",
	"gato_elfo_legendaria.fbx",
	"bola_comun.fbx",
	"bola_rara.fbx",
	"bola_epica.fbx",
	"regalo.fbx",
	"baston.fbx",
}

-- Modelos ya subidos que todavía no corresponden a ninguna mascota (anotados, sin uso).
PetModels.Unused = {
	reno_comun = 111527699960428,
}

function PetModels.HasMesh(petId: string): boolean
	local entry = PetModels.ByPet[petId]
	return entry ~= nil and type(entry.AssetId) == "number" and entry.AssetId > 0
end

return PetModels
