-- Hand-maintained. Dungeon/raid maps (Map.csv IDs, strings) that exist only
-- in a seasonal ruleset; listed in the dropdown only while
-- C_Seasons.GetActiveSeason() equals the key (2 = Season of Discovery).
-- Read by TerrainWorldMap.lua (TWM_IsMapHiddenBySeason).
-- A terrain swap map (Data_Vanilla/mapdata_terrain_swaps.lua, generated) listed here is put in the list of the swaps in force
-- (TWM_ActiveSwaps) while that season is active: when a swap is on is the server's, not in the client data, so this list is where
-- it is told.
Twm_SeasonOnlyMaps = {
    [2] = {
        "2720",  -- The Searing Basin
        "2784",  -- Demon Fall Canyon
        "2789",  -- The Tainted Scar
        "2791",  -- Storm Cliffs
        "2804",  -- The Crystal Vale
        "2806",  -- Shadow Hold
        "2807",  -- Burning of Andorhal
        "2817",  -- Starfall Barrow Den
        "2832",  -- Nightmare Grove
        "2853",  -- Deadwind Pass
        "2856",  -- Scarlet Enclave
        "2868",  -- Eastern Plaguelands (Scarlet Raid Phase): a terrain swap map (Twm_TerrainSwaps), drawn in place of Azeroth's tiles
        "2875",  -- Karazhan Crypts
        "2902",  -- The Scarab Dais
        "2921",  -- Naxxramas
    },
};
