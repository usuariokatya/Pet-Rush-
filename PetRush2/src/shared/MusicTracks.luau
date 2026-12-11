-- MusicTracks.luau
-- LISTA DE CANCIONES DEL JUEGO (la única tabla que tienes que tocar para añadir música).
--
-- Cada canción:
--   Key    = nombre corto sin espacios (letras, números y _). Se guarda en los datos del jugador: no lo cambies después.
--   Name   = nombre que ve el jugador en el menú de música.
--   Audio  = nombre del audio en AssetIds.Audio (lo rellena herramientas/subir_assets.py al subir tus .ogg).
--   Id     = (alternativa a Audio) número del asset de audio a mano. 0 = hueco libre, no suena ni se muestra.
--   Volume = (opcional) 0..1, para igualar canciones que suenan más fuertes que otras.
--
-- REGLA DE DERECHOS: solo música propia o con licencia clara y gratuita (Creator Store con permiso de uso).
-- Nunca canciones comerciales. Mira docs/MUSICA.md ("Cómo conseguir más canciones").
--
-- Las canciones "Audio = ..." son originales de este proyecto (herramientas/generar_musica.py).
-- Mientras una canción no esté subida y aprobada, simplemente se ignora: el juego nunca falla por ello.

local MusicTracks = {
	Tracks = {
		-- Canciones propias (creadas con generar_musica.py)
		{ Key = "navidad_alegre", Name = "Navidad alegre", Audio = "navidad_alegre", Volume = 0.8 },
		{ Key = "noche_de_nieve", Name = "Noche de nieve", Audio = "noche_de_nieve", Volume = 1 },
		{ Key = "trineo_veloz", Name = "Trineo veloz", Audio = "trineo_veloz", Volume = 1 },
		{ Key = "villancico_suave", Name = "Villancico suave", Audio = "villancico_suave", Volume = 1 },
		{ Key = "fiesta_de_duendes", Name = "Fiesta de duendes", Audio = "fiesta_de_duendes", Volume = 1 },

		-- HUECOS LIBRES: pon aquí el número (Id) de una canción con derechos claros y cambia el Name.
		-- TODO(Katya): hueco 1
		{ Key = "extra_1", Name = "Canción extra 1", Id = 0, Volume = 0.8 },
		-- TODO(Katya): hueco 2
		{ Key = "extra_2", Name = "Canción extra 2", Id = 0, Volume = 0.8 },
		-- TODO(Katya): hueco 3
		{ Key = "extra_3", Name = "Canción extra 3", Id = 0, Volume = 0.8 },
		-- TODO(Katya): hueco 4
		{ Key = "extra_4", Name = "Canción extra 4", Id = 0, Volume = 0.8 },
		-- TODO(Katya): hueco 5
		{ Key = "extra_5", Name = "Canción extra 5", Id = 0, Volume = 0.8 },
	},

	-- Valores iniciales de las preferencias del jugador (se guardan en su perfil).
	Defaults = { Muted = false, Volume = 0.25, Track = "" },
}

return MusicTracks
