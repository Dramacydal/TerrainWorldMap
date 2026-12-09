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

Twm_WDTValidTiles["2868"] = {
    ["42x26"] = 139,
    ["43x26"] = 139,
    ["42x27"] = 139,
    ["43x27"] = 139,
    ["40x28"] = 139,
    ["41x28"] = 139,
    ["42x28"] = 139,
    ["43x28"] = 139,
    ["40x29"] = 139,
    ["41x29"] = 139,
    ["42x29"] = 139,
    ["43x29"] = 139,
}

Twm_WDTValidTiles["2980"] = {
    ["30x30"] = true,
    ["31x30"] = true,
    ["32x30"] = true,
    ["33x30"] = true,
    ["30x31"] = true,
    ["31x31"] = true,
    ["32x31"] = true,
    ["33x31"] = true,
    ["30x32"] = true,
    ["31x32"] = true,
    ["32x32"] = true,
    ["33x32"] = true,
    ["30x33"] = true,
    ["31x33"] = true,
    ["32x33"] = true,
    ["33x33"] = true,
}

-- FileDataID for each tile's own minimap BLP (both the regular and, if
-- present, noLiquid variant), resolved from a community listfile at
-- generation time (--listfile). Only baked in for a flavor where loading
-- by plain "World\Minimaps\..." path string doesn't work at all (WoW:
-- Forever/Camelot, confirmed by testing SetTexture with a raw path vs the
-- equivalent numeric FileDataID -- see .claude-docs/gotchas.md).
-- TWM_GetTileTexture (TerrainWorldMap.lua) prefers this table when present,
-- falling back to the old path string otherwise -- every other flavor is
-- untouched. Keyed by the same filename TWM_GetTileFileName returns.
-- Declared once, centrally, in mapdata_zones.lua -- see Twm_WDTValidTiles above.

Twm_TileFileID["2868"] = {
    ["map42_26"] = 6798275,
    ["map43_26"] = 6798271,
    ["map42_27"] = 6798273,
    ["map43_27"] = 6798277,
    ["map40_28"] = 6749376,
    ["map41_28"] = 6402502,
    ["map42_28"] = 6402504,
    ["map43_28"] = 6402500,
    ["map40_29"] = 6749356,
    ["map41_29"] = 6402506,
    ["map42_29"] = 6402510,
    ["map43_29"] = 6402508,
}

Twm_TileFileID["2980"] = {
    ["map30_30"] = 7090875,
    ["map31_30"] = 7090873,
    ["map32_30"] = 7090877,
    ["map33_30"] = 7090879,
    ["map30_31"] = 7090881,
    ["map31_31"] = 7090883,
    ["map32_31"] = 7090885,
    ["map33_31"] = 7090887,
    ["map30_32"] = 7090889,
    ["map31_32"] = 7090891,
    ["map32_32"] = 7090893,
    ["map33_32"] = 7090895,
    ["map30_33"] = 7090897,
    ["map31_33"] = 7090899,
    ["map32_33"] = 7090901,
    ["map33_33"] = 7090903,
}
