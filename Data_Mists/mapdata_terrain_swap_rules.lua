-- Hand-maintained. When a terrain swap (Twm_TerrainSwaps, mapdata_terrain_swaps.lua) is in force, for the maps whose World Map art
-- changes with the same phase: while C_Map.GetMapArtID(uiMap) is `art` (a UiMapXMapArt row with a PhaseID: the art the game
-- shows when that UI phase is active; see scripts/export_worldmap_art.js for the pictures of every art), the swap maps listed
-- (their Map IDs) are in force. Read by TerrainWorldMap.lua (TWM_SwapState.Rules). The art -> swap map pairs were made out by
-- eye by comparing the pictures of the arts with the swap maps' own terrain.
-- The swaps with no art of their own (Redridge, Desolace/Stonetalon bombs, Theramore, ...) are not here: by hand only
-- (the debug window's "Terrain swaps" tab, /twm swap).
Twm_TerrainSwapRules = {
    -- Vale of Eternal Blossoms (390)
    {uiMap = 390, art = 1972, swaps = {"2862"}},
    {uiMap = 390, art = 1973, swaps = {"2864"}},
    -- Mount Hyjal (198)
    {uiMap = 198, art = 227, swaps = {"719"}},
    -- Gilneas (179)
    {uiMap = 179, art = 216, swaps = {"655"}},
    {uiMap = 179, art = 220, swaps = {"656"}},
    -- The Lost Isles (174)
    {uiMap = 174, art = 225, swaps = {"661"}},
    {uiMap = 174, art = 226, swaps = {"659"}},
    -- Twilight Highlands (241)
    {uiMap = 241, art = 338, swaps = {"736"}},
    -- Uldum (249)
    {uiMap = 249, art = 289, swaps = {"746"}},
    -- Krasarang Wilds (418): Horde and Alliance beach
    {uiMap = 418, art = 499, swaps = {"1062", "1061"}},
    -- Pandaria (2473)
    {uiMap = 2473, art = 1988, swaps = {"2973"}},
}
