-- GENERATED FILE -- do not hand-edit, regenerate with scripts/gen_terrain_swaps.js
-- and replace this file wholesale. See scripts/README.md for details.
--
-- The maps the game uses to swap the terrain of another map (terrain phasing): the maps of Map.db2 that have a
-- ParentMapID, the base map they swap. `map` is the base map's directory, `source` the
-- swap map's directory (its key in the data tables) and `id` its Map ID. The tiles of a swap map are in mapdata_tiles_phases.lua. When a swap is active
-- the client data does not say: a swap map listed in Twm_SeasonOnlyMaps (mapdata_seasons.lua) is applied while
-- that season is active (TWM_TerrainSwapSource, TerrainWorldMap.lua).

Twm_TerrainSwaps = {
    {map = "Gilneas2", source = "Gilneas", id = "638", name = "Gilneas", baseID = "654", baseName = "Gilneas2"},
    {map = "Gilneas2", source = "GilneasPhase1", id = "655", name = "GilneasPhase1", baseID = "654", baseName = "Gilneas2"},
    {map = "Gilneas2", source = "GilneasPhase2", id = "656", name = "GilneasPhase2", baseID = "654", baseName = "Gilneas2"},
    {map = "LostIsles", source = "LostIslesPhase1", id = "659", name = "Lost Isles Volcano Eruption", baseID = "648", baseName = "LostIsles"},
    {map = "LostIsles", source = "LostIslesPhase2", id = "661", name = "Lost Isles Town in a Box", baseID = "648", baseName = "LostIsles"},
    {map = "Kalimdor", source = "MountHyjalPhase1", id = "719", name = "Mount Hyjal Phase 1", baseID = "1", baseName = "Kalimdor"},
    {map = "Kalimdor", source = "DesolaceBomb", id = "731", name = "Stonetalon Bomb", baseID = "1", baseName = "Kalimdor"},
    {map = "Azeroth", source = "TwilightHighlandsDragonmawPhase", id = "736", name = "Twilight Highlands Dragonmaw Phase", baseID = "0", baseName = "Eastern Kingdoms"},
    {map = "Kalimdor", source = "UldumPhaseOasis", id = "746", name = "Uldum Phase Oasis", baseID = "1", baseName = "Kalimdor"},
    {map = "Azeroth", source = "RedgridgeOrcBomb", id = "751", name = "Redridge - Orc Bomb", baseID = "0", baseName = "Eastern Kingdoms"},
    {map = "Kalimdor", source = "UldumPhasedEntrance", id = "759", name = "Uldum Phased Entrance", baseID = "1", baseName = "Kalimdor"},
    {map = "Azeroth", source = "TwilightHighlandsPhasedEntrance", id = "760", name = "Twilight Highlands Phased Entrance", baseID = "0", baseName = "Eastern Kingdoms"},
    {map = "Kalimdor", source = "UldumPhaseWreckedCamp", id = "764", name = "Uldum - Phase Wrecked Camp", baseID = "1", baseName = "Kalimdor"},
    {map = "HawaiiMainLand", source = "JadeForestAllianceHubPhase", id = "971", name = "Jade Forest Alliance Hub Phase", baseID = "870", baseName = "Pandaria"},
    {map = "HawaiiMainLand", source = "JadeForestBattlefieldPhase", id = "972", name = "Jade Forest Battlefield Phase", baseID = "870", baseName = "Pandaria"},
    {map = "Kalimdor", source = "RuinsOfTheramore", id = "1019", name = "Ruins of Theramore", baseID = "1", baseName = "Kalimdor"},
    {map = "HawaiiMainLand", source = "HordeBeachDailyArea", id = "1061", name = "Horde Beach Daily Area", baseID = "870", baseName = "Pandaria"},
    {map = "HawaiiMainLand", source = "AllianceBeachDailyArea", id = "1062", name = "Alliance Beach Daily Area", baseID = "870", baseName = "Pandaria"},
    {map = "Azeroth", source = "StormwindGunshipPandariaStartArea", id = "1066", name = "Stormwind Gunship Pandaria Start Area", baseID = "0", baseName = "Eastern Kingdoms"},
    {map = "Kalimdor", source = "OrgrimmarGunshipPandariaStart", id = "1074", name = "Orgrimmar Gunship Pandaria Start", baseID = "1", baseName = "Kalimdor"},
    {map = "BFTHordeScenario", source = "TheramoreScenarioPhase", id = "1075", name = "Theramore's Fall Phase", baseID = "1000", baseName = "Theramore's Fall (A)"},
    {map = "HawaiiMainLand", source = "JadeForestHordeStartingArea", id = "1076", name = "Jade Forest Horde Starting Area", baseID = "870", baseName = "Pandaria"},
    {map = "MoguIslandDailyArea", source = "ThunderKingHordeHub", id = "1120", name = "Thunder King Horde Hub", baseID = "1064", baseName = "Mogu Island Daily Area"},
    {map = "MoguIslandDailyArea", source = "ThunderIslandAllianceHub", id = "1121", name = "Thunder Island Alliance Hub", baseID = "1064", baseName = "Mogu Island Daily Area"},
    {map = "HordeHubMoguIslandProgressionScenario", source = "MoguIslandEventsHordeBase", id = "1128", name = "Mogu Island Events - Horde Base", baseID = "1126", baseName = "Mogu Island Progression Events"},
    {map = "HordeHubMoguIslandProgressionScenario", source = "MoguIslandEventsAllianceBase", id = "1129", name = "Mogu Island Events - Alliance Base", baseID = "1126", baseName = "Mogu Island Progression Events"},
    {map = "Northrend", source = "2565", id = "2565", name = "Northrend (3.0 phase)", baseID = "571", baseName = "Northrend"},
    {map = "Northrend", source = "2567", id = "2567", name = "Northrend (3.1 phase)", baseID = "571", baseName = "Northrend"},
    {map = "HawaiiMainLand", source = "2862", id = "2862", name = "Vale of Eternal Blossoms", baseID = "870", baseName = "Pandaria"},
    {map = "HawaiiMainLand", source = "2864", id = "2864", name = "Vale of Eternal Blossoms Excavation Site", baseID = "870", baseName = "Pandaria"},
    {map = "HawaiiMainLand", source = "2973", id = "2973", name = "Pandaria", baseID = "870", baseName = "Pandaria"},
}
