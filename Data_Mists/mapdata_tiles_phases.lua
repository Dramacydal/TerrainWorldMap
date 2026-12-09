-- GENERATED FILE -- do not hand-edit, regenerate with scripts/parse_wdt.js
-- and replace this file wholesale. See scripts/README.md for details.
--
-- Which map tiles (TerrainWorldMap grid-cell coords) have real terrain, extracted
-- from this client's own world/maps/<continent>/<continent>.wdt files
-- (MAIN/MAID chunks, rootADT field). This is ground truth: a tile is only
-- ever real if the client actually ships terrain for it, regardless of
-- what the (possibly orphaned) minimap preview texture or C_Map zone data
-- might otherwise suggest. Value is `true` if no ADT areaID could be
-- resolved for that tile (see the extracted world/maps ADT dir), otherwise the tile's own
-- majority-vote AreaID (a real, truthy number) -- resolve to a display
-- name via Twm_areadb[id]. Twm_WDTValidTiles itself is declared once,
-- centrally, in mapdata_zones.lua -- this file (and its sibling
-- mapdata_tiles_<kind>.lua split files) only assigns its own keys.

Twm_WDTValidTiles["Gilneas"] = {
    ["28x32"] = true,
    ["29x32"] = true,
    ["30x32"] = true,
    ["28x33"] = 4714,
    ["29x33"] = true,
    ["30x33"] = true,
    ["28x34"] = 4714,
    ["29x34"] = 4714,
    ["30x34"] = true,
    ["28x35"] = 4714,
    ["29x35"] = 4714,
}

Twm_WDTValidTiles["GilneasPhase1"] = {
    ["26x35"] = 4714,
    ["27x35"] = 4714,
    ["26x36"] = 4714,
    ["27x36"] = 4714,
}

Twm_WDTValidTiles["GilneasPhase2"] = {
    ["26x35"] = true,
    ["27x35"] = 4714,
    ["26x36"] = true,
    ["27x36"] = 4714,
}

Twm_WDTValidTiles["LostIslesPhase1"] = {
    ["27x28"] = 4720,
    ["28x28"] = 4720,
    ["29x28"] = 4720,
    ["30x28"] = 4720,
    ["27x29"] = 4720,
    ["28x29"] = 4720,
    ["29x29"] = 4720,
    ["30x29"] = 4720,
    ["27x30"] = 4720,
    ["28x30"] = 4720,
    ["29x30"] = 4720,
    ["30x30"] = 4720,
}

Twm_WDTValidTiles["LostIslesPhase2"] = {
    ["27x30"] = 4720,
}

Twm_WDTValidTiles["MountHyjalPhase1"] = {
    ["34x21"] = 361,
    ["34x22"] = 616,
    ["35x22"] = 616,
    ["36x22"] = 616,
    ["37x22"] = 616,
    ["34x23"] = 616,
    ["35x23"] = 616,
    ["36x23"] = 616,
    ["37x23"] = 616,
}

Twm_WDTValidTiles["DesolaceBomb"] = {
    ["28x28"] = 406,
    ["29x28"] = 406,
    ["28x29"] = 406,
    ["29x29"] = 406,
}

Twm_WDTValidTiles["TwilightHighlandsDragonmawPhase"] = {
    ["43x39"] = 4922,
    ["44x39"] = 4922,
}

Twm_WDTValidTiles["UldumPhaseOasis"] = {
    ["32x52"] = 5034,
}

Twm_WDTValidTiles["RedgridgeOrcBomb"] = {
    ["37x49"] = 44,
    ["38x49"] = 44,
    ["37x50"] = 44,
    ["38x50"] = 8,
}

Twm_WDTValidTiles["UldumPhasedEntrance"] = {
    ["35x48"] = true,
    ["36x48"] = true,
    ["35x49"] = true,
    ["36x49"] = true,
}

Twm_WDTValidTiles["TwilightHighlandsPhasedEntrance"] = {
    ["38x38"] = true,
    ["39x38"] = true,
}

Twm_WDTValidTiles["UldumPhaseWreckedCamp"] = {
    ["31x48"] = 5034,
    ["32x48"] = 5034,
    ["31x49"] = 5034,
    ["32x49"] = 5034,
}

Twm_WDTValidTiles["JadeForestAllianceHubPhase"] = {
    ["34x33"] = 5785,
}

Twm_WDTValidTiles["JadeForestBattlefieldPhase"] = {
    ["35x30"] = 5785,
}

Twm_WDTValidTiles["RuinsOfTheramore"] = {
    ["39x38"] = 15,
    ["40x38"] = 15,
    ["39x39"] = 15,
    ["40x39"] = 15,
}

Twm_WDTValidTiles["HordeBeachDailyArea"] = {
    ["27x35"] = 6134,
    ["28x35"] = 6134,
    ["27x36"] = 6134,
    ["28x36"] = 6134,
    ["27x37"] = 6134,
    ["28x37"] = 6134,
    ["27x38"] = 6134,
    ["28x38"] = 6134,
}

Twm_WDTValidTiles["AllianceBeachDailyArea"] = {
    ["33x33"] = 6134,
    ["34x33"] = 5785,
    ["33x34"] = 6134,
    ["34x34"] = 6134,
}

Twm_WDTValidTiles["StormwindGunshipPandariaStartArea"] = {
    ["29x46"] = 1519,
}

Twm_WDTValidTiles["OrgrimmarGunshipPandariaStart"] = {
    ["42x28"] = 16,
}

Twm_WDTValidTiles["TheramoreScenarioPhase"] = {
    ["39x38"] = 6040,
    ["40x38"] = 6040,
    ["39x39"] = 6040,
    ["40x39"] = 6040,
}

Twm_WDTValidTiles["JadeForestHordeStartingArea"] = {
    ["32x25"] = 5785,
    ["33x25"] = 5785,
    ["32x26"] = 5785,
    ["33x26"] = 5785,
}

Twm_WDTValidTiles["ThunderKingHordeHub"] = {
    ["20x18"] = 6507,
    ["19x19"] = 6507,
}

Twm_WDTValidTiles["ThunderIslandAllianceHub"] = {
    ["22x20"] = 6507,
    ["20x21"] = 6507,
}

Twm_WDTValidTiles["MoguIslandEventsHordeBase"] = {
    ["20x18"] = 6677,
}

Twm_WDTValidTiles["MoguIslandEventsAllianceBase"] = {
    ["22x20"] = 6677,
}

Twm_WDTValidTiles["2565"] = {
    ["28x15"] = 210,
    ["29x15"] = 210,
    ["30x15"] = 210,
    ["31x15"] = 67,
    ["28x16"] = 210,
    ["29x16"] = 210,
    ["30x16"] = 210,
    ["31x16"] = 67,
}

Twm_WDTValidTiles["2567"] = {
    ["28x15"] = 210,
    ["29x15"] = 210,
    ["30x15"] = 210,
    ["31x15"] = 67,
    ["28x16"] = 210,
    ["29x16"] = 210,
    ["30x16"] = 210,
    ["31x16"] = 67,
}

Twm_WDTValidTiles["2862"] = {
    ["27x28"] = 5842,
    ["28x28"] = 5841,
    ["29x28"] = 5841,
    ["30x28"] = 5841,
    ["31x28"] = 5841,
    ["32x28"] = 5785,
    ["27x29"] = 5842,
    ["28x29"] = 5840,
    ["29x29"] = 5840,
    ["30x29"] = 5840,
    ["31x29"] = 5840,
    ["32x29"] = 6006,
    ["27x30"] = 6138,
    ["28x30"] = 5840,
    ["29x30"] = 5840,
    ["30x30"] = 5840,
    ["31x30"] = 5840,
    ["32x30"] = 6006,
    ["27x31"] = 6138,
    ["28x31"] = 5805,
    ["29x31"] = 5805,
    ["30x31"] = 5805,
    ["31x31"] = 5805,
    ["32x31"] = 5805,
}

Twm_WDTValidTiles["2864"] = {
    ["27x28"] = 5842,
    ["28x28"] = 5841,
    ["29x28"] = 5841,
    ["30x28"] = 5841,
    ["31x28"] = 5841,
    ["32x28"] = 5785,
    ["27x29"] = 5842,
    ["28x29"] = 5840,
    ["29x29"] = 5840,
    ["30x29"] = 5840,
    ["31x29"] = 5840,
    ["32x29"] = 6006,
    ["27x30"] = 6138,
    ["28x30"] = 5840,
    ["29x30"] = 5840,
    ["30x30"] = 5840,
    ["31x30"] = 5840,
    ["32x30"] = 6006,
    ["27x31"] = 6138,
    ["28x31"] = 5805,
    ["29x31"] = 5805,
    ["30x31"] = 5805,
    ["31x31"] = 5805,
    ["32x31"] = 5805,
}

Twm_WDTValidTiles["2973"] = {
    ["40x31"] = true,
    ["41x31"] = true,
    ["42x31"] = true,
    ["43x31"] = true,
    ["40x32"] = true,
    ["41x32"] = true,
    ["42x32"] = true,
    ["43x32"] = true,
    ["40x33"] = true,
    ["41x33"] = true,
    ["42x33"] = true,
    ["43x33"] = true,
    ["40x34"] = true,
    ["41x34"] = true,
    ["42x34"] = true,
    ["43x34"] = true,
}

-- Tiles that additionally have a noLiquid_mapXX_YY.blp minimap variant --
-- the client swaps to this when IsSubmerged() (see Settings.lua's "Draw
-- underwater" option). TerrainWorldMap.lua feature-detects the
-- underwater-texture option/menu-entry on whether this table is non-empty
-- (declared once, centrally, in mapdata_zones.lua -- see Twm_WDTValidTiles above).
