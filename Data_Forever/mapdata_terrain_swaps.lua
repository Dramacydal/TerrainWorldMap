-- GENERATED FILE -- do not hand-edit, regenerate with scripts/gen_terrain_swaps.js
-- and replace this file wholesale. See scripts/README.md for details.
--
-- The maps the game uses to swap the terrain of another map (terrain phasing): the maps of Map.db2 that have a
-- ParentMapID, the base map they swap. `map` is the base map's directory, `source` the
-- swap map's directory (its key in the data tables) and `id` its Map ID. The tiles of a swap map are in mapdata_tiles_phases.lua. When a swap is active
-- the client data does not say: a swap map listed in Twm_SeasonOnlyMaps (mapdata_seasons.lua) is applied while
-- that season is active (TWM_TerrainSwapSource, TerrainWorldMap.lua).

Twm_TerrainSwaps = {
    {map = "Azeroth", source = "2868", id = "2868", name = "Eastern Plaguelands (Scarlet Raid Phase)", baseID = "0", baseName = "Eastern Kingdoms"},
    {map = "Azeroth", source = "2980", id = "2980", name = "Dalaran City", baseID = "0", baseName = "Eastern Kingdoms"},
}
