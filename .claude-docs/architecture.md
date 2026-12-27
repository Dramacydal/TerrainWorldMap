---
tags: [memory/repo, architecture]
---

# Architecture

## Two halves: offline generation (`scripts/`) vs runtime addon

`scripts/*.js`/`.ps1` never ship to players — the WoW addon loader ignores
non-`.lua`/`.xml` files, and they aren't listed in any `.toc`. They're a
separate, standalone Node.js/PowerShell pipeline you run by hand (or in CI)
to regenerate the `Data_<Flavor>/mapdata_*.lua` files, which are the actual
runtime data the addon loads. See `scripts/README.md` for the full pipeline
(fetch client data → zone boxes → tile validity → POI areas → graveyards →
dungeon/raid entrances → flight masters + routes).

## Coordinate systems

- **World coordinates**: raw game engine X/Y, what DB2 tables like
  `AreaTrigger.Pos_0/Pos_1` store directly.
- **"Big" coordinates**: this addon's own system, `Big-X = world-Y`,
  `Big-Y = world-X`, no offset/scale (see `gen_mapareas.js`'s header
  comment). All `Data_<Flavor>/mapdata_*.lua` data is in Big coordinates.
- **"Mini" coordinates**: the on-screen minimap-style rendering coordinate
  used by `TWM_Big2Mini_Coord`/`TWM_Mini2Big_Coord` (`TerrainWorldMap.lua`).
  Every `set.getpoints` converts Big → Mini right before calling
  `TWMPoints_AddPoint`.
- **Zone-relative percentages** (0-100): used by external sources this addon
  borrows from (Wowhead's `g_mapperData`) — converted to Big via
  `bigX = x1 - (x/100)*(x1-x2)`, `bigY = y1 - (y/100)*(y1-y2)` against a
  zone's own `Twm_mapareas` box `{x1, x2, y1, y2}` = `{maxX, minX, maxY, minY}`.

## The point-set system (`Points.lua` + `sets/*.lua`)

Every category of map marker (landmarks/sub-areas, graveyards, capitals,
dungeons/raids, flight masters, live players) is a **"set"**: a small Lua table registered
via `TWMPoints_RegisterSet(set)`, loaded via `sets/index.xml`. A set
implements some subset of:

- `set.getpoints(name, map)` — called once per map change; reads a
  `Twm_*` global table for the current `map` (continent name) and calls
  `TWMPoints_AddPoint(frame, setname, name, x, y, options, userdat)` for each
  marker. `userdat` is a free-form table for anything the set's own
  `setuppoint` needs (e.g. `sets/dungeons.lua` stashes `{type}` there to pick
  `Icon-Dungeon` vs `Icon-Raid`).
- `set.setuppoint(point, env, dat)` — called whenever a point becomes visible
  in the current viewport; sets the icon texture/size/color. Icons should
  always call `SetVertexColor` explicitly even with no real tint (see
  gotchas.md) — the underlying frame is pooled/reused across different
  point types.
- `set.setuplegend(point, env, dat)` — same as `setuppoint` but also shows
  the text label, for the "Show Points" legend/tooltip.
- `set.configmenu(name, lm)` — adds this set's on/off checkbox to the
  in-frame dropdown menu (gear button in the control strip: its menu is "Options" plus one checkbox per point set, `TWM_ShowOptionsMenu`, Points.lua).
  Every set that defines this gets the toggle "for free" — no need to touch
  `Points.lua` itself.
- `set.getmobilepoints(name)` / `set.OnUpdate` — only `sets/players.lua`
  uses these, for live-tracked units (player/party/raid) instead of static
  map data. Those markers use the icons of the game's own World Map: the table `DEFAULT_UNIT_ICONS` in
  `sets/players.lua` is the Classic clients' (textures, 16 px as in the game's own map except the player's arrow, 27 px as in Forever -- 16 looked too small --, no class color); Forever overrides it with
  `Twm_UnitIcons` (Data_Forever/mapdata_poi.lua: atlases, 27/22/16.5 px, party and raid colored by class).
  In a raid a member of the player's own subgroup (`UnitInSubgroup`, as in the game's `UnitPositionFrameMixin`) is
  drawn in the party style, the party size with a dot in the middle (`Twm_UnitIcons.party.inRaid`), the others in
  the raid style (`SetRaidUnitStyle`, sets/players.lua; it changes the point's `fixedsize` and atlas). Only the
  `raidN` units are drawn in a raid, the `partyN` ones are hidden (see gotchas.md, "In a raid `UnitInParty`...").
  In a battleground that gives Lua no positions (Alterac Valley) these markers stay hidden and the client draws the units
  itself on a `UnitPositionFrame` over the map (`UpdateEngineUnits`, gotchas.md "Alterac Valley gives Lua no unit
  positions"). The "Show players on battlegrounds" option (`TWMOption.ShowBattlegroundPlayers`, Browser tab, on by
  default) switches both kinds off on battleground maps (`ShownOnMap`).
  The size goes in as the point option `fixedsize` -- pixels, not scaled by the Icon size
  option (`PointIconSize` / `TWM_GetIconSize`, Points.lua); the player's arrow is rotated by `GetPlayerFacing()`, polled every frame from
  the set's own event frame (there is no event for turning; the set's `OnUpdate` only runs twice a second).
  That frame is a child of the map window (`set.getmobilepoints(name, frame)` gets the window), so it runs
  only while the window is shown, and from the very first frame of it -- not from the window's first tick,
  up to 0.5 s later, when the arrow would still point up. The arrow is also created already turned
  (`addpoint`), and the cached facing is dropped whenever the window is shown (`OnShow`). The same frame moves the player's marker 30 times a
  second (`OnWorldMapUpdateUnit("player", true)`); `TWMPoints_Mobile_SetLocation` leaves a followed point to
  `FollowTick`. The player's point has the option `smooth`: `TWMP_SetOffset` does not round its offset to
  whole physical pixels and its icon is drawn without `SetSnapToPixelGrid` / texel snapping
  (`SetPointSmooth`, Points.lua) -- with the rounding a slow drift along one axis showed as a 1 px jump every
  few frames. (In follow mode the map itself still scrolls in whole pixels, `FollowTick`.) A point has a single `TOPLEFT` anchor, so `TWMP_SetOffset` does not `ClearAllPoints` first
  (`SetPoint` replaces the anchor of the same point).

Visibility of a static point is controlled by `TWMOption.Frames[lm].PointCfg[setname]`
(`true` = hidden, absence = shown — i.e. **shown by default**). The in-frame
dropdown and the `Settings.lua` "Browser" tab checkboxes both just flip this
same table entry and call `TWMPoints_ForceUpdate(TWMFrame)`.

The battleground objectives (`sets/bgpoi.lua`, `PointCfg.bgpoi`) are not generated data: they are the game's
area POIs (`C_AreaPoiInfo`), asked for at each layout and laid out again on `AREA_POIS_UPDATED`.
Flags (the `bgflags` set in the same file, same checkbox) are mobile markers polled from
`C_PvP.GetBattlefieldFlagPosition` ten times a second.

**Adding a new marker category**: copy `sets/capitals.lua` or
`sets/dungeons.lua` as a template, register it in `sets/index.xml`, add a
`TWM_POINTS_<NAME>`/`TWM_OPTIONS_SHOW_<NAME>` locale string per
`Locale/TerrainWorldMap-*.lua`, and (if it should also live in
`Settings.lua`'s Browser tab, not just the in-frame dropdown) add an
`AddMarkerCheckbox("<name>", ...)` call there (bound to `PointCfg["<name>"]`).

All settings tabs (main, World Map, Browser, Integrations) are own canvas pages built by
`CreateTab` in `Settings.lua` (`Settings.RegisterCanvasLayout[Sub]Category`, a scrolling page
with the rows laid out like Blizzard's native ones). Each option is a row (`AddCheckbox`/
`AddSlider`/`AddDropdown`/`AddButton`, getter/setter over `TWMOption`; a child row
is greyed out while its parent checkbox is off); the values are read again when a page is shown
and after every change (`RefreshTab`). The Browser tab has four groups (Window, Map Markers,
Flight Paths, Extras). The panel's global "Defaults" button, which offers to reset all game
settings, is hidden for these pages (`hooksecurefunc` on `SettingsPanel.DisplayCategory`).
Not native vertical-layout rows: those share pooled frames with Blizzard's own rows and a
dropdown, button or child row of ours leaves them tainted (gotchas.md, "Settings rows that taint
the settings search"). The pages are not read by the settings search.

**Follow mode** (Goto Player toggled on, view on a continent; `TWMFrameTemplate:FollowTick`
in `TerrainWorldMap.lua`): every 1/30s the view is re-centered on the unit.
Tiles go through the normal `SetLocation`. Icons are anchored to `vf.panAnchor`
(`GetPanAnchor`, `Points.lua`), not to the ViewFrame itself, so a small view
move is one `SetPoint` on the anchor (`TWMPoints_Pan`) instead of a full
`TWMPoints_Update`. The full layout reruns when the view drifts more than
`FOLLOW_REFRESH_PX` from the last layout, and it culls with a
`FOLLOW_MARGIN_PX` border so nothing pops in at the edges meanwhile. Zoom/resize
pass `forceupdate`, which always takes the full layout (the pan anchor is only
valid for the zoom it was laid out at). The unit's own marker is updated in
the follow tick (the 0.5s `players` set update would visibly lag); the zone
dropdown refreshes once a second. Dragging the map cancels tracking. The same pan shortcut is used while the map is being
dragged with the mouse (`UsesPanning` in `Points.lua`: follow mode or `ViewFrame.dragme`); when the drag ends
`TWMFrame_RelayoutPoints` does one full icon layout at the final position.

**Tile grid cost while panning** (`SetLocation`): a tile (col, row) always lives in pooled texture
`(col % wzoom_real, row % hzoom_real)`, so crossing a tile border re-textures only the entering column/row (`tex.twmPath`
tracks what a texture shows; `TWM_GetCachedTilePath` caches tile -> texture per map, cleared by `TWM_RefreshFrameTiles`).
Only the first and last slot per axis are cropped; the whole-tile slots in between are anchored to `self.tileAnchor` (moved
by one `SetPoint` per pan) and re-anchored only when their slot number or the zoom changes (`twmInner/twmK/twmJ`). `SetZoom`
resets this per-texture bookkeeping. `/twm debug` uses the plain slot order and the old per-tile passes. The WMO overlay has
the same shortcut (`TWM_WMOOverlay_Pan`).
Non-continent maps keep the old "re-center when the unit leaves the view" logic
in `OnWorldMapUpdateU`. Inside a dungeon/raid/scenario that is in our lists (`TWM_GetPlayerInstanceMap`: `GetInstanceInfo()`'s
instanceID against the lists' `.mapID`) Goto Player only switches to that instance's map (`SelectMap`), no positioning; this
is checked before the continent lookup because `C_Map`'s parent walk can return the outdoor continent for an instance.
Clicking a dungeon/raid entrance marker on a continent opens that instance's map: `Points.lua` calls a set's optional
`onclick(dat, frame)` on a left click that moved less than 4 screen pixels (`TWMP_EnableDragThrough`); `sets/dungeons.lua`'s
`onclick` -> `TWM_OpenPortalTarget` (target Map.csv ID -> list key, hidden/dev maps are not opened; else the outdoor
continent by Directory; then `CenterOnBig` on the arrival point). The same markers exist INSIDE dungeon/raid maps (exits,
links such as Blackrock Depths -> Molten Core, Blackrock Spire -> Blackwing Lair): `Twm_instances[<map key>]` entries are
`{kind, target MapID, name, x, y [, target Directory, tx, ty]}`, kind "Exit" = to an outdoor map. Generated by
`gen_poi_instances.js`; trigger and teleport coordinates are world coordinates (X north, Y west) and every marker uses
Big = (world Y, world X), continents and instance maps alike. The tiles of the WMO-only instance maps (no ADT; the root WMO
is the global placement (0,0,0) in the WDT) are NOT in that system today (they sit around (O - X, O - Y), O = MAP_ORIGIN),
so markers on those maps are off by the offset of the root WMO until `gen_wmo_tiles.js` places them in world coordinates.

**Frame chrome** (`TerrainWorldMap.xml`): no title/portrait. `TWMFrameViewFrame` fills the frame with a 4px inset (flat 1px
backdrop border from `TWMFrame_OnLoadExtra`). Controls (two dropdowns, Goto Player, Settings, Lock, Close) live in
`TWMFrameHeader`, a 32px strip overlaid on the top of the map (frame level above `TWM_WMO_FRAME_BAND`); it is also the drag
handle for moving the frame (forwards to `TWMFrame`'s own `OnDragStart/OnDragStop`) and forwards the mouse wheel to zoom. The
`TWMFrameFooter` is the mirror strip along the bottom (same look, drag handle, wheel zoom): it holds the zoom-popup
button, the Show Terrain / Show WMO Layers checkboxes (placed after the zoom button by `TWM_LayoutFooterChecks`: each
visible one follows the previous visible one, so a hidden one leaves no gap) and the WMO height-cutoff slider (anchored to
its right end, left of the resize grip; its name is a hover tooltip). The WMO group list hangs from the ViewFrame's
top-right below the header. The resize grip is offset to stay clear of the strips.

**Narrow window** (`TWM_LayoutHeader`, run on every size change): the header is one row (35px, `TWMFrameHeaderRow` centers the
icon, first dropdown and right-hand buttons on it) while everything fits. Narrower: both dropdowns shrink to
`TWM_HEADER_DROPDOWN_MIN_WIDTH`; narrower still: the second dropdown (and Goto Player, anchored to it) moves to a second
row (header height 61) and both dropdowns get their full width back, shrinking again as the window narrows. The left/right extents of the first row are measured from the real frames. The resize
bounds follow what is visible (`TWM_UpdateMinSize`: header minimum, plus the footer's checkboxes/slider widths, floored by
`TWM_FRAME_MIN_WIDTH`/`TWM_FRAME_MIN_HEIGHT`), so nothing overlaps; the window is widened if a map change makes the
footer need more room.

**The two header dropdowns** (`TerrainWorldMap.lua`; Blizzard_Menu `DropdownButton`s, see gotchas.md): the left one is a category tree (Continents / Dungeons > expansion /
Raids / Scenarios / Battlegrounds / Arenas). For a continent the right one lists its zones (`zonepulldowns`) and shows the
zone under the view center (`UpdateDropDown2`). For any other map `TWM_GetMapGroup(map)` (set in `SetMap` as
`frame.mapGroupText`/`frame.mapGroup`) makes the left one read "Dungeons: Vanilla" (just "Dungeons" when the flavor has
one expansion) and the right one list that group's maps; picking one calls `TWM_PickMap` (`SelectMap`; the menu closes itself).
`UpdateDropDown2` runs from `SetLocation` AFTER `opt.Location` is stored (it reads it).

## Live name resolution — don't bake locale into generated data

`Data_<Flavor>/mapdata_poi_areas.lua`/`mapdata_poi_instances.lua` are
generated once (usually from an `enUS` DB2/Wowhead export) and store a name
string as a **fallback only**. At render time:

- `sets/landmarks.lua`/`sets/capitals.lua` resolve the real label via
  `Twm_areadb[areaID]` (`mapdata_zones.lua`'s `C_Map.GetAreaInfo`-backed
  cache table) — falls back to the baked name if the AreaID doesn't resolve
  on this build.
- `sets/dungeons.lua` resolves via `GetRealZoneText(mapID)` — confirmed this
  global accepts the same `Map.ID` used as `target_map` in
  `gen_poi_instances.js` (e.g. `GetRealZoneText(530) == "Outland"`, `530` =
  `Map.ID` for `Expansion01`).

This means Landmarks/Capitals/Dungeons all display in whatever locale the
*player's own client* is running, regardless of what locale the data was
generated in. Graveyards have no per-point name at all (just the generic
localized `TWM_POINTS_GRAVEYARDS` string), so there's nothing to resolve.

**Flight masters and arenas are the exception** — neither has an
AreaID/MapID (flight masters) or a live uiMapID (arenas) for anything like
`Twm_areadb`/`GetRealZoneText`/`C_Map.GetMapInfo` to resolve, so their
generators (`scripts/gen_poi_flightmasters.js`, `scripts/gen_arenas.js`)
bake in every supported client locale's name at generation time instead
(`Twm_flightmasters[continent][n].name` / `Twm_ArenaNames[n].name`, keyed by
locale — fetched once per locale from `TaxiNodes.db2` / `Map.db2`, see
`scripts/README.md`'s steps 7 and 9). `TaxiRoutes.lua`'s
`TWM_ResolveLocaleName` (a generic `{locale: name}` resolver despite living
in that file) picks the current client's own locale out of that table once,
at load time, falling back to `enUS` if that locale's data is missing (or
for `enGB`/`ptPT` clients, aliased to `enUS`/`ptBR` since wago.tools doesn't
export those separately).

## Flight paths (`FlightPaths.lua`, `TaxiRoutes.lua`) — the one thing that isn't a point icon

Flight master markers themselves are a normal set (`sets/flightmasters.lua`,
icon `Icon-Taxi-<Faction>`; the game's own flight map icons were tried and looked worse), but the routes *between* them are line
segments, not icons — `TWMPoints_AddPoint` only ever places a single
fixed-size icon at one `(x,y)`, so this needed its own small rendering
primitive instead of fitting into the point-set system.

**Data**: `scripts/gen_poi_flightmasters.js` (step 7 of the generation
pipeline, see `scripts/README.md`) produces three tables per flavor into
`Data_<Flavor>/mapdata_poi_flightmasters.lua` — `Twm_flightmasters[continent]`
(marker position + faction, TaxiNode ID first), `Twm_taxipaths` (raw
`TaxiPath.db2` rows, deliberately undeduped/uncategorized), and
`Twm_taxipathnodes[pathID]` (the real curved route as `TaxiPathNode.db2`'s
spline points, ordered by `NodeIndex`). `TaxiRoutes.lua` runs once at load
time and joins these into the tables everything else actually reads:
`Twm_TaxiNodeInfo[nodeID]` (position/faction/continent),
`Twm_TaxiNeighbors[nodeID]` (deduped adjacency list, for hover-preview),
`Twm_TaxiIncoming[nodeID]` (the nodes with a path *to* it, for the hover-preview
with Alt held),
`Twm_TaxiRoutesByContinent[continent]` (deduped straight-line segments —
each entry keeps both endpoints' node IDs, not just coordinates, for
`TWM_IsFlightmasterVisible` re-checks below), and `Twm_TaxiPathIDByPair`
(exact directed node-pair → `TaxiPath.ID`, used to look up that pair's
`Twm_taxipathnodes` entry).

**Rendering** (`FlightPaths.lua`): each segment is drawn as a pair of
`Frame:CreateLine` `Line` objects (the same native UI object Blizzard's own
talent tree connectors use) — a thicker black outline underneath, a
thinner white line on top, faking an outline `Line` has no built-in border
for. Position is **not** recomputed per-line on every pan/zoom tick like
tiles/point icons are: every line is anchored once, in Big/Mini-derived
local units, to a single shared "world" frame (`GetWorldFrame`) parented to
the ViewFrame; panning/zooming only repositions/rescales that ONE frame
(`SetPoint` + `SetScale`, O(1) regardless of line count) and WoW's anchor
system carries every line along for free. This only works for lines
specifically — there are at most a few hundred of them — unlike the tile
grid or point-icon system, which pool/reuse a small fixed set of
objects specifically to avoid ever having a whole continent's worth of them
alive at once; that pooling approach doesn't fit the "reposition one
parent" trick, since a pooled object's *identity* (which point/tile it
represents) changes every pan.

**Curve smoothing** (`Spline.lua`): the WoW UI API has no native curve/spline
primitive at all -- `Frame:CreateLine` only draws straight segments (same as
Blizzard's own talent-tree connectors), and there's no known community
library for this either. `TWM_CatmullRomInterpolate(points, maxExtraPerSegment)`
is this addon's own tiny Catmull-Rom implementation, adding extra calculated
points between each pair of `Twm_taxipathnodes` points before `DrawRoute`
turns them into `Line` segments -- purely cosmetic smoothing on top of the
already-real curved data, not a replacement for it. How many extra points a
given segment gets scales with that segment's own length relative to the
longest segment in the same path (`TWMOption.FlightPathInterpolation`,
Settings.lua slider, only caps the longest one), so a long open-world leg
gets proportionally more subdivision than a short hop near a hub instead of
both getting the same flat count. **Deliberately hover-preview-only** --
`DrawRoute`'s `allowInterpolation` parameter is `true` only for the
currently-hovered flight master's own routes (at most a handful), and
always `false` for "Toggle Flight Paths"' full-continent view (which can
already be hundreds of routes) -- since more points per route means more
`Line` children on the shared world frame, and that's precisely the cost
that already makes Shift-curved "always show" laggy (see below).

Two costs that don't come for free with this trick:
- `SetThickness` is also in the world frame's local units, so it'd get
  scaled by the same `SetScale` and render thicker/thinner with zoom —
  countered by re-setting every active line's thickness to `PX / z`, but
  only when `z` actually changed (`lastZoom` check) — a pure pan doesn't
  touch it, only a zoom does. `TWMOption.FlightPathThickness` (Settings.lua
  slider, Browser tab) picks the on-screen `PX`.
- Rebuilding *which* lines exist (as opposed to just repositioning the
  existing ones) is still `O(n)` — gated behind a `lastSignature` string
  (map + display mode + faction-visibility options + hovered node + Shift
  state) so it only runs when something that actually changes the line SET
  changed, not on every pan/zoom tick.

**Display modes**, both reading `TWMOption.ShowFlightPaths`: **on** draws
every same-continent route in `Twm_TaxiRoutesByContinent` unconditionally;
**off** (default) draws only `Twm_TaxiNeighbors` of whichever flight master
is currently hovered (`TWM_HoveredTaxiNodeID`, set/cleared from `Points.lua`'s
`TWMFrameViewFrame_UpdatePointTooltip` — the same per-tick `MouseIsOver` loop
that drives the custom tooltip — right where it detects a `"flightmasters"`
point entering/leaving hover, then calls `TWM_FlightPaths_Refresh()` to
redraw just the lines using `TWMPoints_GetCurrentView()`'s last-known view
state, without forcing a full point recompute; that is the view as last given to `TWMPoints_OnMove`,
NOT `current_locx_xact`, the place of the last full layout -- while the view pans (a drag, follow mode,
`TWMPoints_Pan`) the two differ by up to `FOLLOW_REFRESH_PX`, and using the layout's put every line that far
off, for a frame, whenever a hover or a key press redrew them). With **Alt** held the hover
preview draws the routes *arriving* at the hovered flight master instead
(`Twm_TaxiIncoming`, each drawn from the other node to the hovered one, so with
Shift it is that directed path's own spline, not the reverse one's; the "always
show" mode is not affected).

**Straight vs. curved**: every route draws as a straight line by default;
holding **Shift** switches it to the real curved `Twm_taxipathnodes` spline
instead (`TWMFrameViewTemplate`'s `OnUpdate`, Templates.xml, polls
`IsShiftKeyDown()` / `IsAltKeyDown()` every tick via `TWM_FlightPaths_PollModifierKeys`
and forces a rebuild the instant either changes). Deliberately not the always-on default —
a route can expand into dozens of spline segments, and the world frame's
per-tick reposition/rescale costs the client proportionally more the more
`Line` children it has (see `.claude-docs/gotchas.md`), so curving every
route all the time visibly lags dragging with "always show" on; as an
on-demand glance it's fine.

**Active flight** (`FlightPaths.lua`, "Active flight"): while the player is on a taxi the route being flown
is drawn on the map in gold, whatever else is shown and always as the real curved path (`DrawRoute`'s `active`
argument; it is a handful of hops). The way to get the route is the one Leatrix Plus' "Show flight times"
uses: `hooksecurefunc("TakeTaxiNode", function(slot))` -- the flight map is still valid inside it, and only
then -- and `UnitOnTaxi("player")`. A route to the destination slot is `GetNumRoutes(slot)` hops, hop *i* going
from `TaxiGetNodeSlot(slot, i, true)` to `TaxiGetNodeSlot(slot, i, false)` (Blizzard's `TaxiFrame.lua` draws a
route's lines from those too), so every stop of a multi-hop route can be had; each hop is a directed
`TaxiPath` of its own (`Twm_TaxiPathIDByPair`), hence its own spline. A slot has no node ID: the node's name
(`TaxiNodeName`, the TaxiNodes.db2 name, as in `Twm_TaxiNodeInfo`) finds it; a hop whose ends are not both
found is left out. One name can belong to several nodes (Everlook, Winterspring is node 52 of the Alliance
and node 53 of the Horde, each with its own paths: taking the first one found drew the Valormok -> Everlook
hop as a straight line, there being no path from Valormok to the Alliance node), so a slot gives all its
candidates and `BuildFlightRoute` picks them for the whole route at once, by a best-total search over the
hops: a `TaxiPath` between the two ends scores most, and a hop starting at the node the previous one ended at
gets a point. The candidates of a slot are only the nodes the player can use (`UsableNode`: neutral or the
player's own faction by `UnitFactionGroup`; all of them if none is, so a wrong faction in the data does not
lose a hop). Not `TWM_IsFlightmasterVisible`: that follows the "Show enemy faction Flight masters" option, and
with it on the two Everlooks scored alike and the lower ID, the Alliance's, won. `/twm flight` prints what `BuildFlightRoute` saw for the last
flight (the slot names of each hop, their candidate node IDs, the nodes picked and the path ID of each hop). A small frame (hidden unless a flight is asked for or in progress) polls 4 times a
second: `UnitOnTaxi` true within 5 s of the hook = the flight began (otherwise nothing took off), false
again = landed. The route is part of `lastSignature` (`sig.flight`), so starting and ending a flight
redraws the lines. "Request stop" (`hooksecurefunc("TaxiRequestEarlyLanding")`, `CutFlightAtNextStop`): the
flight ends at the stop that ends the hop being flown, so the hops after it are dropped from the route. The
hop being flown is found from the player's position (`TWM_GetUnitContinentPosition("player")` in Big
coordinates): the hop whose path -- the real spline, else the straight line -- is nearest (`CurrentHop`),
not from the clock (Leatrix Plus counts time). Not handled: a `/reload` in mid-flight (the route is not
saved), a flight on a continent other than the displayed one (nothing is drawn there).
Hovering the gold line shows a tooltip with the stops of the route in order (start, stops on the way,
destination; `TWM_FlightPaths_UpdateRouteTooltip`, called from the ViewFrame's OnUpdate in Templates.xml). A `Line`
has no mouse events, so each tick the cursor (`TWM_CursorBigCoords`) is measured against the active hops' paths
(`OverActiveRoute`, `ROUTE_HOVER_PX` screen pixels); it is the Blizzard `GameTooltip` at the "Tooltip position"
corner like the markers' and the area's, and yields to a marker tooltip, to Shift (the area tooltip), a drag and the
header/footer. The stops are listed in gold; a route of two points has none singled out, with stops on the way the
one the flight is heading for (the end of `CurrentHop()`'s hop) is written "3. > Name <" (looked at twice a second;
none while the position is not known). No check marks, arrows or colors: the tooltip's font has no such characters,
texture escapes looked bad, and white or another color did not suit the white title.
The "Show Current Flight" option (Browser tab, Map Markers, before "Show Transports"; `TWMOption.ShowActiveFlight`,
on by default, only an explicit `false` turns it off, `TWM_IsActiveFlightShown`) turns the gold route and its tooltip
off: the flight is still tracked (`activeFlight`), only not drawn; the option is part of `lastSignature`
(`sig.showActive`), so switching it redraws the lines at once.

`TWM_IsFlightmasterVisible(faction)` (`FlightPaths.lua`) is the single
source of truth for "should this faction's flight masters be shown right
now" (Neutral, or matches the player's own faction, or
`TWMOption.ShowEnemyFlightmasters` is on) — both `sets/flightmasters.lua`
(whether to place the marker at all) and `FlightPaths.lua` (whether to draw
a route to/from that marker) call it.

Flight master icons always draw above every other marker type
(`sets/flightmasters.lua`'s `setuppoint` bumps its pooled frame's level to
parent + 8, vs. the shared parent + 4 baseline every other set gets at
creation; both plus `TWM_WMO_FRAME_BAND`, see the WMO overlay section) — `Points.lua`'s `TWMP_Clear` resets that back to the baseline
every time a pooled frame is cleared, so the raised level doesn't stick once
that same physical frame gets recycled for some other, non-elevated point
type on a later redraw.

## Arenas — no `UiMapAssignment` at all, and the WMO minimap-tile overlay

Arena maps (`Map.csv` `InstanceType=4`, `dbc_enums.js`'s `INSTANCE_TYPE_ARENA`)
have **zero `UiMapAssignment` rows** on every checked flavor — no box, no
`UiMapID`, no `C_Map.GetPlayerMapPosition`/`GetMapInfo` at all, unlike
continents/battlegrounds/dungeons. `scripts/gen_arenas.js` derives each
arena's `Twm_mapareas` box from its own WDT valid-tile extent
(`Twm_WDTValidTiles`, already generated by `parse_wdt.js`) instead of any
DB2 row, and there is no `Twm_ArenaMapID` table — arenas are display-only
(`TWM_ARENAS`, built at load from `Twm_ArenaNames`), never position-tracked.

**WMO minimap-tile overlay** (`TWM_WMOOverlay_Update`, `TerrainWorldMap.lua`;
data in `Twm_WMOTiles`, `Data_<Flavor>/mapdata_wmo_tiles_{dungeons,raids,arenas}.lua`,
generated by `scripts/gen_wmo_tiles.js`). Used by arenas, dungeons and raids.
Some maps have real ADT terrain but no baked minimap art for it (Dalaran
Sewers), pure-WMO instances have no terrain at all; the only real minimap art
is the placed WMO's own baked group tiles. A map can have both (Orgrimmar
Arena) — they are generated independently.

`Twm_WMOTiles[map]` is an array of groups,
`{group_id = "<WMOID>-<GroupNum>", group_name, box = {c1x,c1y .. c4x,c4y}, tiles = {...}}`
(`box` = the group's own MOGP bounding box, 4 Big corners; `/twm debug` draws it as 4 solid lines in the color of the group's tile
borders, thicker, `TWM_WMODebugGroupBox`); each tile is
`{fileID, cx, cy, width, height, yawDeg, z, c1x,c1y, c2x,c2y, c3x,c3y, c4x,c4y}`
(Big coordinates; `z` = placement `MODF.position[1]` + the group's lowest
bbox Z, the same key wow.export orders by; the corners are the real, possibly
rotated outline). A pitched or rolled tile has a 16th field (1): it is a
parallelogram, and `TWM_WMOTile_SetQuad` moves the texture's vertices onto its
corners (`SetVertexOffset`, no `SetRotation`). Textures are pooled, so
`TWM_WMOTile_SetVertexOffsets(tex, nil)` puts the vertices back before reuse.
Tiles are plain `Texture`s (`SetTexture(fileID)`, raw
FileDataID), anchored to `<frame>ViewFrame` (clipped/panned like the base
tiles and point icons), positioned with the mini-coordinate formula
`Points.lua`'s `TWMP_SetOffset` uses: for a mini-coord point `(mx,my)` the
offset from the viewframe's TOPLEFT is `((mx-Lx)*z, (Ly-my)*z)`, with
`(Lx,Ly) = frame.opt.Location` and `z = frame:GetZoom()`. Refreshed from the
same hook `TWMPoints_OnMove` uses (`TWMFrameTemplate:SetLocation`).

**Stacking order.** Groups overlap heavily (real dungeons stack 30+ of them),
and a texture only has 16 draw sublevels, so ordering by sublevel is not
possible. Instead every enabled group is ranked by `z` ascending (ties keep
data order) and gets its own child frame of ViewFrame with frame level
`ViewFrame + 1 + rank`; its tiles are that frame's textures (tiles of one
group never overlap). Frame levels are global within a strata, so everything
else on ViewFrame is lifted above that range by `TWM_WMO_FRAME_BAND`
(`Points.lua`): point markers, flight masters, the flight path frame, and the
zoom/terrain/WMO buttons. The debug borders/labels (`/twm debug`) sit on a
dedicated frame just above the groups. See gotchas.md, "WMO overlay stacking".
`/twm debug` opens a window (`TWMDebugFrame`, `TWM_EnsureDebugWindow`: frameless, flat
background, drag by the window, close button, resize grip; the checkboxes flow into as many columns
as the width holds, the height keeps at least what the rows need; size and position are saved in
`TWMOption.DebugWindow`) with one checkbox per debug feature (`TWM_DEBUG_FEATURES`: ADT tile borders and zone labels, WMO tile
borders, WMO tile labels, group boxes, group labels (the group_id at the center of the group's
box, `TWM_WMODebugGroupLabel`), hover blink/list, cursor coordinates, the group menu on
continents, the Leatrix click log); all on at the start, runtime only. `TWM_DebugTiles` is true
while the window is open; code asks `TWM_DebugOn(key)` (window open and the box ticked) or
`TWM_DebugAnyWMO()`; `TWM_DebugRefresh()` re-lays the map out after a change. The title row also shows the addon's memory (`Memory: x.xx MB`, `TWM_DebugUpdateMemory`: `UpdateAddOnMemoryUsage` + `GetAddOnMemoryUsage("TerrainWorldMap")`, run from the window's `OnUpdate` once a second while it is open; it goes through every addon, so it is not run anywhere else; the figure includes garbage not collected yet).
The window has tabs along the top (`TWM_DEBUG_TABS`, one pane each, the open one saved in
`TWMOption.DebugTab`): "Settings" (the checkboxes), "Tile toggle", "Tile move", "Export".
"Tile toggle": two trees (group -> tiles, check boxes, "+" lists the tiles). Left: the groups with at
least one tile on the screen (`TWMFrame.wmoDrawnGroups`, filled by every layout while the window is
open: tile corners' box in the view, below the height cutoff, not moved right; the group menu must
show the group), each with all its tiles; a tile is drawn
while its box is ticked (unticking hides it, session only, `tileOffLeft`). `>` moves a group or one
tile to the right tree, the saved `TWMOption.TileToggle` (nodes `{maps = {...}, group, name, tiles =
{{tile, hidden}}}`, a node is made when its first tile is moved and belongs to every map that has
the group, `TWM_TileToggleMapsOf`; nodes saved before maps were recorded get theirs on load,
`TWM_TileToggleMigrate`; the right tree lists only the nodes of the map open now; the tick boxes
are shared by the maps of a node, the left boxes are per map): there a ticked tile (default) is NOT
drawn on those maps; `<` moves back. The box of a group only sets the boxes of its tiles (ticked while all are);
drawing depends on a tile's own box (`TWM_TileToggleHidesTile`), in TWMFrame
(`TWM_WMOOverlay_Update`) and on the World Map overlay (`DrawCityWMOTiles`), also when the window
is closed. The list is prepared in the window and then made code: the "Export" tab writes the
saved lists (every tile in them, whatever the boxes) as the text of `Data_<Flavor>/mapdata_wmo_tile_toggle.lua`
(`Twm_TileToggleVersion` = the date and time of the export, `Twm_TileToggle`, warnings for entries
that no longer fit the data), to copy and paste whole. On load `TWM_TileToggleSync`: when the
version differs from the saved `TWMOption.TileToggleVersion` (none = 0, so the shipped 0 leaves a
saved list alone), the saved list is replaced by the shipped one (the old one is not kept).
"Tile move": the same two trees and boxes (`f.moveView`; the open tab's trees are filled by
`TWM_TileToggleRefreshLists`, `f.toggleView` for the first tab), but its OWN saved list, the tiles
to move (`TWMOption.TileMove`), independent of the toggle list: a tile in one is not in the other.
The boxes of both lists are only visual (ticked = not drawn here and now, `toggleHiddenTiles`
takes the ticks of both lists); the lists are what is exported, every tile of them, whatever the
boxes. `>` adds to the list of the open tab (`TWM_TileListAdd`: ticked on "Tile toggle", unticked
on "Tile move", as those tiles are there to be dragged), `<` removes (`TWM_TileListRemove`; a
placed tile of the move list goes back to its own place). A click on a row of the right tree
selects that group or tile (`tileMoveSelection`, a second click clears it). While a selection
exists and this tab is open, a left drag that starts on a selected tile, in TWMFrame's
view, moves tiles instead of panning (hooks in the ViewFrame's `OnDragStart/OnDragStop/OnUpdate`,
Templates.xml; `TWM_TileMoveDragStart/Update/Stop`): a selected group moves all its drawn tiles
(not ticked) by the same amount, a selected tile only itself. With Shift held at the start of the
drag the selection is turned instead, as a rigid body about its center of mass (the tile centers
weighted by tile area; one tile about its own center), by the angle the cursor goes round that point, snapped so that the
first tile's yaw is a whole degree. `yawDeg` (`tile[6]`) is the direction of the side c1 -> c2 in
Big coordinates (atan2), so a turn by an angle in Big coordinates adds that angle to it. Moving a
tile changes its tuple in `Twm_WMOTiles` itself (`TWM_TileMovePlace`: center `[2],[3]`, yaw `[6]`
and corners `[8..15]`, the data's corners turned about the data's center and taken to the new
one; the original numbers are kept in `tileOrigin`), the tuples being shared with
`Twm_CityWMOTiles` the World Map overlay follows. The move list has a node per map and group
(`{maps = {map}, group, name, tiles = {{tile, hidden, cx, cy, yaw}}}`); the FINAL center cx, cy
(Big coordinates, two decimals) and, only for a turned tile, yaw are set by the drag and applied at
load (`TWM_TileMoveApplyAll` from `TWM_TileToggleLoad`); a tile only listed has none. Leaving the tab or closing the window ends the drag mode (selection
cleared, `TWM_TileMoveEnd`). The shipped list `Twm_TileMove` (`{map, group, name, tiles =
{{FileDataID, cx, cy}}}`, `{FileDataID}` for a tile not placed yet) has no version of its own:
`TWM_TileToggleSync` replaces both saved lists when `Twm_TileToggleVersion` differs (the tiles
come unticked in the move list, ticked in the toggle list). The "Export" tab writes both lists
under one version.
A drag that starts on a point icon (Points.lua's `TWMP_EnableDragThrough`) still pans.
With the hover feature on, the tiles under the cursor blink and the label next to the cursor
lists them (`TWM_WMODebugHover`, `TerrainWorldMap.lua`): the tiles drawn by the
last layout (`frame.wmoDebugTiles`, textures carrying `tex.wmoTile`) are matched
against the cursor by their own real corners (`tile[8..15]`, so a turned tile is
hit as drawn); every tile under the cursor is listed and blinks, the one whose
center is nearest first. A blinking tile is
drawn once more as a copy on its own frame (`frame.wmoHoverFrame`, one level below
the debug frame, above every group frame), so it shows over all other tiles whatever
their stacking; its border dims instead. `/twm tile <FileDataID> [...]`
(`TWM_PinWMOTiles`) finds those tiles on the current map, centers the view on the
first and keeps them blinking (`frame.wmoPinned`) wherever the cursor is in the view.
The WMO tiles that are never drawn are the Tile toggle list (see the Tile toggle tab above,
`Data_<Flavor>/mapdata_wmo_tile_toggle.lua`); the generator's own skip list is
`scripts/skip_lists.js` (`skipWmoGroups`).

**Controls.** The "Show Terrain"/"Show WMO Layers" checkbox pair
(`TWMFrameShowTerrainButton`/`TWMFrameShowWMOOverlayButton`, in the footer strip) appears only for a map that has BOTH ADT terrain and `Twm_WMOTiles`
(`TWM_UpdateOverlayButtons`); a map with only one of them always draws it. When
the tiles span more than one height a horizontal height-cutoff `Slider` is
shown (lazily built, `TWM_WMOOverlay_EnsureHeightSlider`); `frame.wmoOverlayHeightCutoff`
(runtime-only) hides any tile whose `z` is above it. With the "WMO Tile
Management" option (Settings, Browser tab) on, a scrolling dropdown at the view's top-right lets the
user hide single groups (`TWM_EnsureWMOGroupDropdown`, Blizzard_Menu checkboxes): a "Show all" item first
(derived: checked while every group is enabled; click enables all, or disables all when checked), then the groups:
a name shared by several groups is ONE checkbox that is also a submenu (it toggles all of them; checked while all are on;
the submenu has a checkbox per group, labeled by group_id), a name with one group is a plain checkbox. Blizzard_Menu
supports a checkbox with children (it gets the submenu arrow). The choice is runtime-only (`frame.wmoGroupEnabled`) and resets on every map change and when the frame is reopened.

**Coordinates** (full derivation and the reusable lessons in gotchas.md,
"WMO-tile world position"): `local.X = box.min[0] + blockX*128` against the
group's own MOGP bbox (no swap), the model's local Y is mirrored about local
0, local coordinates get a fixed 90° clockwise rotation (a real property of
Blizzard's WMO-minimap baking), and the placement is
`Big = (MAP_ORIGIN - MODF.position[x,z]) + rotateOnly(y, x)` with the yaw
applied (`MAP_ORIGIN = 32*(1600/3)`). All of it lives in `gen_wmo_tiles.js`;
`TWM_WMOOverlay_Update` has no rotation/flip logic beyond `SetRotation` for
the texture itself. The one thing that is Lua-only is the texture-CONTENT
rotation (`TWM_WMOOverlay_EnsureTexture`'s `SetTexCoord(0,1, 1,1, 0,0, 1,0)`,
the 8-param form). Only yaw is supported: a placement with pitch/roll is
skipped by the generator with a warning. A tile whose BLP is not in the
client is skipped too.

**Which maps are listed.** The dungeon/raid/scenario dropdown lists
(`TWM_DUNGEONS`/`TWM_RAIDS`/`TWM_SCENARIOS`, built from
`Twm_DungeonNames`/`Twm_RaidNames`/`Twm_ScenarioNames`) are filtered by
`TWM_IsMapHidden(mapID)`: `Twm_DevelopmentMaps` (`mapdata_development.lua`, all
flavors) are hidden unless the "Show Development Maps" option is on, and
`Twm_SeasonOnlyMaps` (`Data_Vanilla`/`Data_Forever` `mapdata_seasons.lua`) are
shown only while `C_Seasons.GetActiveSeason()` equals the listed season (where
`C_Seasons` does not exist, e.g. Forever, they stay hidden). When only one
expansion is left in a category the expansion submenu level is skipped.

## Window opacity and the controls' fade (`TWMFrameTemplate:UpdateControlsFade`)

`opt.Alpha` (per frame, `TWM_FRAME_OPTION_DEFAULTS`) and `opt.AlphaMode` (`ALWAYS`/`INACTIVE`, the default is `INACTIVE`; a saved value is kept) are set
only in Settings (the mode) and in Settings and the gear button's menu (the slider); both write through
`TWMFrameTemplate:ApplyAlpha`, the only place that calls `SetAlpha` on `TWMFrame`. In `INACTIVE` mode
the alpha runs between `opt.Alpha` (idle) and 1 (`windowActivity`), driven by the same idle timer
(`controlsIdle`, `TWM_CONTROLS_HIDE_DELAY`/`TWM_CONTROLS_FADE_TIME`) as the controls' fade
(`TWMOption.AutoHideControls`, `controlsAlpha`); the two fades are independent, the controls are
children of the window so they get both. The gear button's context menu sets `frame.optionsMenuOpen`
(cleared by the menu's `SetClosedCallback`): while it is open the window is shown faded even if the
mouse is over it (the menu overlaps the window, so `IsMouseOver` stays true), which previews the slider.

The slider in that menu (`TWM_AddAlphaSlider`, `Points.lua`) is Blizzard's `MinimalSliderWithSteppersTemplate`
as a `rootDescription:CreateTemplate` element (same API on Forever, Mists, Anniversary and Era; `Init`
and the `OnValueChanged` callback registered with a fixed owner, the menu reuses the frame). It is the last
entry of the menu and one compact row (the initializer returns its size): the template's own layout (250x40,
value label outside the frame, steppers) is re-anchored in the initializer, the steppers are hidden, and
the caption is the template's own `LeftText`: the menu's compositor forbids `CreateFontString`/`CreateTexture`
on a menu frame ("Use of function 'CreateFontString' is disallowed").

## Overlay on the stock map frames (`WorldMapOverlay.lua`)

The terrain mosaic is drawn over Blizzard's own map art on two `MapCanvas` frames: the
World Map (`WorldMapFrame`, M) and the Battlefield Minimap (`BattlefieldMapFrame`, Shift+M,
the small zoomable map of the current zone or battleground). One "instance" per frame
(`instances`): its own overlay frame (on `frame:GetCanvas()`), backdrop, tile pool and city
group frames; the module locals `mapFrame/overlay/backdrop/texturePool/cityGroupFrames`
belong to the instance `Activate(inst)` was last called with, so `RefreshInstance(inst)`
and the draw functions take no frame argument. The frame redraws on `OnMapChanged` and
`OnShow`. While tiles are drawn on a frame, Blizzard's own art (the canvas' detail layers,
`mapFrame.detailLayerPool`) is hidden (`inst.artHidden`, `ApplyBlizzardArt`, re-applied by a hook
on `RefreshDetailLayers`, which shows the layers again on every map change), so it does not
show through the overlay when the frame's opacity is lowered; the overlay's own alpha follows
the canvas' global alpha (a hook on `SetGlobalAlpha`). All instances share the options and the on/off switch (`WorldMapOverlay`); the
Battlefield Minimap's addon (`Blizzard_BattlefieldMap`) is load-on-demand, so its instance is
added at login if `BattlefieldMapFrame` exists, else on that addon's `ADDON_LOADED`.

## Extra zoom of the World Map and the Battlefield Minimap (`WorldMapZoom.lua`)

Hooks `CreateZoomLevels` of `WorldMapFrame.ScrollContainer` and `BattlefieldMapFrame.ScrollContainer`
(hooked at login, or when the frame appears: `ADDON_LOADED`) and appends zoom levels after Blizzard's
last one, up to a chosen multiple of the zoom at which the whole map fits the window (`baseScale`),
with the same step ratio as Blizzard's last step (at most 30 extra levels). Settings ("World Map"
tab, first three entries): `WorldMapZoomIncrease` (default on), `WorldMapZoomLevel` (3..30, default
8, only meaningful while the first is on -- greyed out otherwise), `WorldMapZoomRestore` (default on,
independent: the World Map reopens at the zoom and position it was closed with, saved on `OnHide`,
applied on `OnShow` and again from `ResetZoom` for half a second, since a resize right after opening
resets the zoom; the pan is set exactly after `InstantPanAndZoom`: the Classic clients' version has no
4th "ignore scale ratio" argument and blends the pan with the current scroll, which made the map drift
a little with every reopen). The levels are appended a frame after `CreateZoomLevels` (`QueueExtend`,
not synchronously in the hook -- see gotchas.md, "Zoom levels appended during the map opening taint it"),
and a change of a setting cuts the appended levels off and appends them again in place
(`ExtendZoomLevels`; no Blizzard method is called from our code for it). Formerly the separate
WorldMapZoomMax addon, which must not be loaded together with this (both would extend the levels).

The Classic clients (Era, Anniversary, Mists) switch the World Map's mouse wheel off in
`Blizzard_WorldMap.xml` (the scroll container's `OnMouseWheel` is `nop`, "Disable mouse wheel
scrolling"; Forever's XML has no such override), although the maps have zoom levels (art style 1:
x1..x2.14, 4 levels, `UiMapArtStyleLayer`). `SetupWheelZoom` wraps the container's wheel script: the
original runs, and one frame later (`C_Timer.After(0)`), if neither `targetScale` nor `currentScale`
changed meanwhile, the map goes one zoom level in/out at the cursor (`GetCurrentZoomRange` +
`InstantPanAndZoom`). The delay is what keeps a notch from being taken twice: Leatrix Maps zooms the
same way from its own hook on this script (it runs after the wrapped script, in the same dispatch),
and the stock handler of Forever moves `targetScale`; by the next frame every one of them has
run, and only a notch nobody handled is handled here. The Battlefield Minimap's wheel is not
touched (stock).

## Capital-city WMO tiles on the world map (`Twm_CityWMOTiles`)

The "Draw tiles on city maps" option has three modes (`TWM_GetCityMapTilesMode`,
saved as `WorldMapOverlayCityMode`; the menus show it as a checkbox -- Off <-> On +
Buildings on click -- with the modes as its submenu, the Settings tab as a dropdown):
Off, On (terrain only), On + Buildings. In the last one, on a capital's world map
(`Twm_CityMapIDs`) `WorldMapOverlay.lua` draws the city's WMO minimap tiles over its terrain
(`DrawCityWMOTiles`: one child frame per WMO group, frame level = rank by height,
tiles positioned/rotated like `TWM_WMOOverlay_Update`'s, mapped to the overlay's
pixels through the zone box like the terrain). Data:
`Data_<Flavor>/mapdata_wmo_tiles_cities.lua`, `Twm_CityWMOTiles[<uiMapID>]`, from
`gen_wmo_tiles.js --city-boxes-file` (see `scripts/README.md`: only the WMOs and
tiles that intersect the city's zone box are unpacked). The standalone window draws
the same tiles on the continent's map: at load, `TerrainWorldMap.lua` merges the
cities' groups into `Twm_WMOTiles[<continent>]` (a list marked `cull`, groups shared
with `Twm_CityWMOTiles`) so the regular `TWM_WMOOverlay_Update` machinery applies.
The terrain stays always on there; "Show WMO Layers" (alone, no Show Terrain) is
offered only while WMO tiles are in view and the footer has room for it
(`TWM_UpdateOverlayChecks`, `frame.wmoInView`/`wmoChecksActive`; the window is not
widened for it, unlike on instance maps). A `cull` list lays out only tiles in
the view (plus `TWM_PAN_MARGIN_PX`) and only from `TWM_WMO_CULL_MIN_ZOOM` up -- a
continent holds ~1000 city tiles/groups, one frame each -- and `TWM_WMOOverlay_Pan`
redoes the layout (and the "tiles in view" check behind the checkbox) once the view
has moved `TWM_PAN_REFRESH_PX`, the same distances as the icons' pan anchor in
`Points.lua`; its group list dropdown and height slider are not offered. A city's WMOs are placed on the
continent (per-ADT MODF, ADT coordinates), unlike a pure-WMO instance.

## Zoom steps and the zoom anchor (`TWMFrameTemplate:ZoomBy`, `SetZoom`)

The zoom is pixels per tile. The wheel and the + / - buttons call `ZoomBy(steps, atCursor)` (the view's and the
header's and footer's `OnMouseWheel`, and `TWMZoomTemplate`): a step is a ratio, `TWM_ZOOM_STEP` (1.25), not +-24
pixels as it was (that was +37% a notch zoomed out and +5% zoomed in, and ~50 notches from end to end); the result is
rounded to whole pixels per tile and always differs by at least one. `SetZoom(z, nocenter, skipPointsRefresh,
anchorX, anchorY)` keeps the anchor point of the view (pixels from its top left) where it is on the map, the middle
unless given; `ZoomBy` gives the cursor's position for the wheel (`atCursor`, when the mouse is over the view),
the buttons zoom about the middle.

The limits (`SetZoom`, clamped in one go): least `TWM_ZOOM_MIN` (16) pixels per tile, raised for a big window so that
the view never needs more than `TWM_ZOOM_MAX_TILES` (3600) textures (the pool makes one per tile that fits the view,
terrain or not: `sqrt(width * height / 3600)`; Azeroth is ~58 tiles tall); most `TWM_ZOOM_MAX_VIEWS` (3) times the
view's smaller side (it was 2; one minimap texel is ~2 yards, so far in, the tiles are blocks).

The zoom runs to its size instead of jumping (`TWM_ZOOM_SMOOTH`, 16 a second; 0 turns it off). `ZoomBy` only sets
`frame.zoomTarget` (steps in a row add up, clamped by `GetZoomLimits`) and the anchor, and flags the view
(`vf.zoomAnim`); the view's `OnUpdate` calls `TWMFrameViewFrame_OnZoom` every frame: the zoom moves a share of the
way to the target in the ratio of sizes (`log` space, so every step looks alike), through `SetZoom` (the `zoomStepping`
flag keeps `SetZoom` from taking its own call for an outside one: any other `SetZoom` -- a fit, a new map, a resize
-- ends the run), and snaps to the target when within 0.4%. `SetLocation` leaves the zone drop-down alone while
`zoomTarget` is set; it is updated at the end. Each frame is a full re-layout of tiles and markers, so one that takes
longer than `TWM_ZOOM_SLOW_MS` (40 ms), `TWM_ZOOM_SLOW_FRAMES` (2) in a row, the first frame of a run not counted (it makes the
textures), sends the zoom to its end at once (the inertia has no such guard: its frames are cheap -- no re-layout, the
markers ride the pan anchor). In follow mode the
wheel zooms about the middle of the view, where the player is kept (about the cursor, the follow tick -- 30 a second --
would pull the view back and jerk).

## Map inertia (option `MapInertia`)

A drag let go while the map is still moving fast goes on by itself and slows down (Settings, Browser tab, on by
default: only an explicit `false` turns it off). `TWMFrameViewFrame_OnDrag` (`TerrainWorldMap.lua`) keeps the drag's speed in map units a second (what
`AdjustLocation` takes), smoothed with the last frame's (`TWM_INERTIA_SMOOTHING`): a mouse held still before it is
let go leaves none. `TWMFrameViewFrame_EndDrag` (both ends of a drag: the view's `OnDragStop` and the polled release
in `OnDrag`) calls `TWMFrameViewFrame_StartInertia`, which sets `vf.inertia = {vx, vy, map}` when the speed is at
least `TWM_INERTIA_MIN_START` pixels a second (capped at `TWM_INERTIA_MAX_SPEED`); otherwise the drag is settled as
before (`UpdateDropDown2`, `TWMFrame_RelayoutPoints`). The view's `OnUpdate` then calls
`TWMFrameViewFrame_OnInertia`: the speed falls by `e^(-TWM_INERTIA_FRICTION * elapsed)` and the way gone in a frame is
its exact integral, so it does not depend on the frame rate; below `TWM_INERTIA_MIN_SPEED` pixels a second it ends
(`TWMFrameViewFrame_EndInertia` settles the view). A new grip (`OnDragStart`, or `TWMP_EnableDragThrough`'s
`OnMouseDown`), follow mode, a change of map and hiding the window stop it. While it runs `vf.inertia` is checked
where `vf.dragme` is: `TWMFrameTemplate:SetLocation` leaves the zone drop-down alone and `Points.lua`'s `UsesPanning`
keeps the markers in the cheap panning mode.

## The markers' tooltip (`TWMTooltip` rows -> `GameTooltip`)

What is shown is the Blizzard `GameTooltip` (owned by the first hovered marker; the area tooltip of `AreaMap.lua` is
the same one, placed by the same rule: `TWM_SetTooltipOwner`/`TWM_PlaceTooltip`, which `AreaMap.lua` calls too, every
frame while its tooltip is shown). Where it is drawn is the global option `TWMOption.TooltipPosition` (Settings,
Browser tab, last of the Map Markers; `TWM_TOOLTIP_POSITION_DEFAULT` = `TOPLEFT`): `TOPLEFT`/`TOPRIGHT`/`BOTTOMLEFT`/
`BOTTOMRIGHT` put one corner of the tooltip 4 px from the cursor (24 right and 24 down for `BOTTOMRIGHT`, clear of the pointer's arrow) (`TOOLTIP_CORNERS`, `ANCHOR_NONE`, placed by `PlaceMarkerTooltip` when shown and on every tick of
`TWMFrameViewFrame_UpdatePointTooltip`), `CURSOR` is the game's own `ANCHOR_CURSOR` (above the cursor), which follows it
by itself. It used to be a custom frame, which looked unlike
the rest of the game's tooltips. The sets' legend functions (`setuplegend`, `legendhint`) are unchanged: they still
fill the pooled rows of `TWMTooltip` (`TWMTooltipTemplate`, `TerrainWorldMap.lua`: a row has an `Icon` texture and a
`Text`), a frame that is **never shown** now and only holds them. `TWMPoints_UpdateTooltip` (`Points.lua`) then
`ShowMarkerTooltip`s the rows: the first one with `SetText` (the header font, as the area tooltip's name), the others
with `AddLine`; each text gets a blank inline texture (`Icon-Blank.tga`, 22 x 16) in front that makes
the room of the icon column and keeps the gold zone line and the hint rows aligned with the names. The inline
texture came out a third wider in the header font than in the body font (names did not line up), so `SpacerEscape`
measures it in each font (`GameTooltipHeaderText`, `GameTooltipText`; two widths, a straight line) and gives the escape
the width that makes 22 there. Every marker name is a title (the first through `SetText`, the others `AddLine`d and
given `GameTooltipHeaderText`, put back to `GameTooltipText` on `OnTooltipCleared`: `tooltip.nameRows` counts the
name rows, the rest are hints in the body font); the row's icon is
copied (`CopyRowIcon`: file or atlas, crop, tint, size) to a texture of ours laid over that room, anchored to the
line's `GameTooltipTextLeftN` (an inline `|T|t` could not be tinted -- the landmark icons are -- nor cropped). The
icon textures are children of `GameTooltip` and are hidden on its `OnTooltipCleared`. `tooltip.tipOwner` is the owner
it was shown with: only a tooltip we own is hidden (the area tooltip's owner is the ViewFrame, so the two do not hide
each other), and the window's `OnHide` takes it away. The area tooltip is not shown while a marker is hovered
(`tooltip.points[1]`). The rows must still never call `EnableMouse(true)` (see gotchas.md).

## Leatrix Maps integration (`integrations/LeatrixMaps.lua`)

Leatrix's dungeon/raid icons on the World Map carry no map ID, only a
localized name, a description and a position on the zone map. A left click
(hooks on `LeaMapsGlobalPinMixin`'s `OnAcquired`/`OnMouseUp`, installed once
the mixin exists, on `PLAYER_ENTERING_WORLD`) looks the instances of
`Twm_instances` up, one per target map, among the instances reachable from the
icon's continent (its own entrance list, then the lists of the instances it
enters, like Blackwing Lair from Blackrock Spire; never through an "Exit", so a
name from another continent, e.g. Coilfang on Outland, does not match an icon
in the Eastern Kingdoms). Only when none of those matches by name, the
selector's maps no entrance marker leads to are tried
(`TWM_LeatrixMarkerlessGroup`: new maps whose entrances are not in the data;
found by name only, opened like the others, never the maps still in
development): used as extra candidates they would join a match already made
(the old Scholomance next to the one the marker leads to). By name, in
tiers (case-insensitive through the game's own `string.lower`, which lowers
Cyrillic too -- unlike plain Lua's, checked in game with `/dump
string.lower("ПРИвет!")`; the icon's name has
color codes -- Leatrix's level color is malformed, `|cffffff 0` -- the level and
"(...)" notes removed): the first tier with a hit wins. The names compared are
`GetRealZoneText` of the Map ID, the name our map selector shows and its
`alias` names (generated: dungeon finder and top-level area names, e.g. "The
Black Morass" for "Opening of the Dark Portal"; see scripts/README.md, Step
11). An icon Leatrix names so that no locale matches ours is pinned to its Map ID in
`TWM_LEATRIX_NAME_FIXES` (matched as the first tier; "The Ruins of Lordaeron" in
Forever's Leatrix, which has no translation of it at all; remove the entry when
Leatrix is fixed). Tiers: the icon's name equals the instance's; equals one of its
":"-separated parts ("Auchindoun: Mana-Tombs"); the instance's name is in the
icon's description (an icon for
a whole complex such as Blackrock Mountain, "Ahn'Qiraj"; there the entrances
around the nearest one are added, and it counts as a complex whenever the
description lists two or more names). When no name matches, by position: the
click is converted to Big coordinates (same math as
`TWM_GetUnitContinentPosition`) and the entrances within
`TWM_LEATRIX_MATCH_RADIUS` of the zone's larger side are taken, only those of
the icon's own kind (its `atlasName`, "Dungeon" or "Raid": a raid icon does not
take the dungeons next to it; not for a complex's icon, which has both); if there are
none, the single nearest one within `TWM_LEATRIX_FAR_RADIUS`. One instance
opens in `TWMFrame` through `TWM_OpenPortalTarget` without an arrival point
(the map is fitted to the window, like a pick from the list); several -- a
context menu at the cursor with our entrance icons. `/twm debug` prints what
was compared for each click.

The file lives in `integrations/` (one file per other addon). The feature has an
option, `TWMOption.LeatrixMapsClick` (default on, `TWM_LeatrixClickEnabled`),
in the "Integrations" settings tab (`Settings.lua`), a tab that is created only
when Leatrix_Maps is loaded (`IsAddOnLoaded`, so an installed but disabled one
does not count), which is checked on `PLAYER_LOGIN`, after every addon has
loaded. (`GetAddOnEnableState(name, UnitName("player"))` at file load was not
reliable: the tab was still created for a disabled addon.) Off: the icons behave as
without TerrainWorldMap.

Two kinds of Leatrix Maps exist. The Classic Era (1.15.x), Anniversary (2.5.x)
and Mists (5.1.x) one makes its icons map
pins (`LeaMapsGlobalPinMixin`, hooked as above). The Forever one (1.60.x) has no
mixin: it draws plain frames on the map's canvas (`isLeaMapsPin`, data in
`pin.data` = `{kind, x%, y%, name, description, atlas, minLevel, maxLevel}`) that
take no mouse input and finds the icon under the cursor itself by their
footprint. For that one `TWM_LeatrixInstallCanvasClicks` adds a canvas click
handler (`WorldMapFrame:AddCanvasClickHandler`, called for a real click only,
not a drag) and repeats that hit test (`TWM_LEATRIX_HIT_SCALE`). The handler
returns true when it took the click: that stops the map's own handling, which
would otherwise navigate to the zone under the cursor (an icon near the edge of
the map, like Uldaman's in Forever, is over the neighbouring zone as well).
The data is turned into the same `info`
table (`TWM_LeatrixInfoFromData`), so everything below is shared. Its icons
cannot be told from the other kind's by anything but these two paths.

The result is worked out once per map, for all of its dungeon/raid icons
together (`TWM_LeatrixAssign`, on the first click on that map; Leatrix's icon
data is private to its addon and its icons are all created at once when a map is
shown, so they are read from the pin pool), and cached by map and icon
position. An instance an icon matched by name (the first two tiers) belongs to
that icon: other icons of the map do not take it by position. Without that, the
Frozen Halls icon, which stands next to Icecrown Citadel's, got the Citadel into
its list.

## TomTom integration (`integrations/TomTom.lua`)

The TomTom waypoints are a point set (`tomtom`, registered always, empty without TomTom or with
`TWMOption.TomTomWaypoints` off). TomTom's own pins are private, so what it has active is followed with
`hooksecurefunc` on its public `SetWaypoint`/`ClearWaypoint`/`HideWaypoint`/`ShowWaypoint` (its README
names them as the hook points), installed at `PLAYER_LOGIN` (TomTom sets its saved waypoints at its own,
later one; the ones set before the hooks are read from `TomTom.waypoints`). A uid is
`{uiMapID, x, y, title = ..., callbacks = ...}`; only those on a zone or continent map of ours are shown
(`TWM_UiMapPositionToBig` with `strict`: a map that is neither would be taken as part of the continent above
it, wrong for an instance or a city's sub-map). Every change makes the window's points again, once per frame
(`TWM_TomTom_Refresh`; a closed window does it when it opens). The marker uses TomTom's icon and size
(`worldmap.theme`, `default_iconsize`, the waypoint's own `worldmap_icon`/`worldmap_icon_size`); a change of
those two in TomTom's settings is caught through its `TOMTOM_SETTING_CHANGED` message (private, not in its
README, so it is registered only when `RegisterMessage` exists and a rename only costs the instant update:
the icons then change at the next layout).

The tooltip is TomTom's own: its `callbacks.world.tooltip_show` is called with a small object that collects
`SetText`/`AddLine` (other calls ignored), the first line is the legend row (with the icon) and the rest are
`legendhint` rows, so text, order and colors are TomTom's (and follow its "mouseover tooltips" setting); the
distance is as of the moment the tooltip is built, it is not updated while it stays (`tooltip_update` is not
used). `legendhint` may return a list of lines (a string is one gold row, as before).

Clicks follow TomTom's own pin: a right click without moving calls the waypoint's `callbacks.world.onclick`
(`set.onrightclick`, new in `Points.lua`; the point is the menu's owner), the left button does nothing.
A right click without moving on the ViewFrame itself (`HookScript` on its mouse scripts) with TomTom's
`worldmap.create_modifier` (exactly those modifiers) and `worldmap.clickcreate` on adds a waypoint:
`TWM_CursorBigCoords` -> `TWM_BigToUiMapPosition` (the zone under the cursor by the tile's area, else the
continent's own map) -> `TomTom:AddWaypoint`. Markers on the map take the click first, so it does not
create a waypoint over one, as on the World Map. The setting is in the "Integrations" tab, which has a
section per addon that is loaded.

## Boat and zeppelin routes (`Twm_transports`, `sets/transports.lua`)

Not in a game-object table: the client has no transports in `GameObjects.db2`, and `TransportAnimation.db2` is
only the local motion of elevators and trams. The route of a boat or zeppelin is a `TaxiPath` of its own (the
server gives the object its TaxiPath ID in the first data field of its template, type 15; elevators are type 11
with none -- the client caches the template in `Cache/WDB/<locale>/gameobjectcache.wdb`, only for the objects the
character has seen). `gen_poi_flightmasters.js` finds them in the DB2 data alone: a path that is NOT between two
real flight points and whose nodes have stops (TaxiPathNode flag 2, a pause at a dock) at two or more places
(`docks`, stops within 100 yards are one), every stop lasting 30 seconds or more (`TaxiPathNode.Delay`:
a boat or zeppelin waits 60, a scripted quest ship or vehicle a few seconds or at more places: Mists has 66
paths with stops that are no flight between flight points, 22 pass, 14 after the replaced ones are skipped); a quest flight has no stops at all, so
none of those, nor `Test SP1`/`Programmer Isle` or `Development Land`, come in.
`skipTransportPaths` in `skip_lists.js` drops a path found in game to be a replaced, test or unused one. Height tells a boat from a zeppelin (`TaxiPathNode.Loc_2`: 0 on the water, 50+ in
the air; `kind = "boat"|"zeppelin"` in the data, `TRANSPORT_AIR_MIN_HEIGHT`) and the marker's icon follows it
(`images/Icons/Icon-Boat.tga` and `Icon-Zeppelin.tga`, both 64x64 and drawn smooth, `TRILINEAR`: shrunk to the
marker's size with the `NEAREST` of the 32x32 pixel icons they would be rough). The route is cut where the node's continent changes and after a teleport node
(TaxiPathNode flag 1: the transport jumps to the next node, also on one continent, as the Undercity -
Grom'gol zeppelin does; joining them drew a line across the whole continent) into `segments`. A loop on one
continent has its first 1-3 nodes again at its end (Moa'ki - Unu'pe: nodes 26-28 = 0-2, the spline of the
server wraps round them); the generator drops the repeat and closes the loop at the first node, otherwise the
start is drawn twice, a little apart (the smoothing of the first and the last piece differs). The data has no names (the taxi node names of the old paths are technical, "Transport,
Orgrimmar Zepplins", and the newer paths have no node at all): the tooltip says "Transport" (`TWM_TRANSPORT`)
and "A to B" (`TWM_TRANSPORT_ROUTE`, `TWM_TransportRouteText` in `TaxiRoutes.lua`), with A the dock hovered
and B the other one (more than two docks: all of them in route order, joined by " - "). A dock is named after
the town of a flight master of ours within 600 yards ("Ratchet" of "Ratchet, The Barrens"), else after the
nearest named area (`Twm_poi_areas`, "The Forgotten Coast"), else after its continent; worked out at first
use because the game's area names are not there at load.

`TaxiRoutes.lua` makes `Twm_TransportRoutes[id]`. `sets/transports.lua` puts a marker at each dock of each
route (a boat or a zeppelin icon, level above the flight masters), never one for several routes: the docks
of two routes can be some tens of yards apart (the Orgrimmar zeppelins) and are no one place. The hovered one
(`set.onhover`, a generic hook in `Points.lua`) sets `TWM_HoveredTransportID`, which `FlightPaths.lua` draws,
only while Shift is held (`sig.shift` makes pressing and releasing it redraw), in light blue (the line kind "transport", the real path smoothed like a hovered flight's, an arrowhead of two
short lines at the end of each piece, `DrawArrowHead`, of a constant size on the screen: the line set is
drawn again when the zoom changes while a route is hovered); a click
(`set.onclick`) goes to the route's next dock, on its continent (`SetMap` then `CenterOnBig`). When markers
lie so close that the mouse is on several, the tooltip has a "Transport" row for each (under it the route
in gold and a grey "Click: go to the destination", `TWM_TOOLTIP_CLICK_GO_TO_DESTINATION`), and
`legendhintall = true` makes `TWMPoints_UpdateTooltip` give every one of them its route line (otherwise a
set's hint is given for the first point that has one only). All four flavors' data files have the table (a
flavor generated before it was added has none and no docks).

## Corpse marker (`sets/corpse.lua`)

While the player has a corpse (a ghost's run back to it) a marker shows where it lies, on the continent or
battleground the window shows. The call is `C_DeathInfo.GetCorpseMapPosition(uiMapID)` of the game's own world
map (`DeathMapDataProvider.lua`, the same in all four flavors' UI): it is given the map shown
(`TWM_GetTopLevelMapUiMapID`) and returns a position on it or nil, which the map's box
(`Twm_mapareas[map][0]`) turns into Big coordinates, as the player's own position is. Nothing is shown inside
an instance map (no uiMapID of ours). The points are made again by `TWMPoints_RefreshLater` (`Points.lua`, also
used by the TomTom waypoints: once per frame, a closed window does it on opening) on `PLAYER_DEAD`/`PLAYER_ALIVE`/
`PLAYER_UNGHOST`/`PLAYER_ENTERING_WORLD`/`CORPSE_POSITION_UPDATE` (registered only where the client has the event).
The icon `images/Icons/Icon-Corpse.tga` (32x32) is the skull of the game's own `skull_bones-icon` atlas entry
(`Interface\Widgets\WorldStateUITextures.blp`), cut to its content; the tooltip is the game's `CORPSE_RED`. The
marker is above every other one and has no toggle (it only exists while there is a corpse).

## Coordinates in the footer (option `ShowCoordinates`)

A text at the right end of the footer (`<name>CoordsText`, a FontString of the Footer made on first use by
`TWM_CoordsLabel`, right-justified, 24 px from the Footer's right edge to clear the resize grip). It shows the
player's position in the zone they are in, white (`TWM_PlayerCoordsText`: `C_Map.GetBestMapForUnit` +
`GetPlayerMapPosition`; nil where the game gives none, e.g. in an instance, and for a secret value), and, while the
mouse is over the map (`ViewFrame:IsMouseOver()`, not an OnEnter flag: the markers over the map take the mouse and
would make it flicker), right after it the point under the cursor in gold (a colour escape in the same string):
`TWM_CursorBigCoords` -> `TWM_BigToUiMapPosition` (the zone there and the point on its own map in percent, the same
numbers a zone's own map gives; nothing where there is no such map). `TWMFrameTemplate:UpdateCoords` runs from
`OnUpdate` 20 times a second (`TWM_COORDS_INTERVAL`) and sets the text only when it changed (`self.coordsText`).

The room is worked out by `TWMFrameTemplate:LayoutCoords` (called from `TWM_LayoutHeader`, i.e. on every resize,
from `TWM_UpdateMinSize`, i.e. when the footer's checkboxes or the WMO height slider appear or go, and by
`TWM_RefreshCoordinates` when the option is switched): the window's width less the footer's left part (zoom button
and visible checkboxes: `TWM_FooterLeftWidth`), the height slider if shown and the grip. Room for two pairs
(`TWM_COORDS_WIDTH`, 130): both; for one (`TWM_COORDS_PAIR_WIDTH`, 68): the player's only (the cursor's where there
are none of the player's, so a ghost in an instance still sees the cursor); less: the label is hidden
(`self.coordsPairs` = 2/1/0). So the text never widens the window's least width, it is hidden instead. The WMO height
slider is anchored to the left of the label while it is shown and to the Footer's right edge otherwise. The label
keeps its width whichever part is shown (the layout does not move when the mouse enters the map). Off by default
(Settings, Browser tab). Note: `TerrainWorldMap.lua` is near Lua's limit of 200 local variables in a chunk (about 179
now): new helpers there are better made fields of `TWMFrameTemplate` or of a table.

## Search by name (`Search.lua`)

The magnifier button `TWMFrameSearchButton` (header, right of `TWMFramePlayerJumpButton`; `TWM_LayoutHeader` counts its
width in the one-row dropdown width) calls `TWM_SearchToggle`, which builds the popup `TWMFrameSearchFrame` on first
use: a child of the window in the DIALOG strata (not a Blizzard_Menu: a menu cannot keep an input field with the
keyboard focus), an `InputBoxTemplate` EditBox and a list of up to `TWM_SEARCH_MAX_RESULTS` (50) results, `TWM_SEARCH_VISIBLE_ROWS` (15)
high. `popup.selected` is an index into all of them (the arrow keys move it, wrapping round, and scroll to keep it in
view). The list is the game's own `WowScrollBoxList` with a `MinimalScrollBar` (`CreateNativeList`: a data provider of
`{entry, index}`, rows made by an element initializer of `BuildRow`/`FillRow`: marker icon + name; the bar hides itself
and the list widens by `ScrollUtil.AddManagedScrollBarVisibilityBehavior`; the wheel and the thumb are the game's), made
under `pcall` and only if every API is there. Otherwise (`CreateFallbackList`) 15 rows of ours show the results from
`popup.offset` + 1 on (`ShowRows`) with a plain `Slider` at their right, shown above 15 results, and the mouse wheel over
the popup scrolls (`WHEEL_ROWS` = 3). Both go through the same `BuildRow`.
`frame.searchOpen` (set by the popup's OnShow/OnHide) keeps the controls and the window from fading
(`TWM_MouseWanted`); the popup ignores the parent's alpha. It closes on Escape, a choice, the button, and a click
elsewhere (`GLOBAL_MOUSE_DOWN`, registered under pcall: not in every client).

The index (`TWM_SearchBuildIndex`) is rebuilt every time the popup opens, from the data the markers use, so the live
names (`Twm_areadb`, `GetRealZoneText`, `TWM_ResolveLocaleName`) and the options (enemy flight masters, hidden maps) are
current: capitals (`TWM_CapitalPosition`, shared with `sets/capitals.lua`), zones (`Twm_mapareas` box centers),
landmarks (`Twm_poi_areas`; an AreaID is listed once: capital > zone > landmark), flight masters, dungeon/raid
entrances (`Twm_instances`; a dungeon or raid without one is listed as its map, as are scenarios, battlegrounds and
arenas: `MAP_LISTS`), and a dock per transport route (named with `TWM_TransportRouteText`). Graveyards have no name and
are not searched. `TWM_SearchFind` matches the query as a substring of the entry's lower-cased name (`string.lower`
handles Cyrillic and Latin-1 in this client, checked in game with ruRU; accents are not stripped: "u" does not find
"ü"); places that share a name are told apart in brackets: `label` = the name and, first, the continent
(`TWM_MAPS`' own display name) when the places are on more than one ("South Seas (Kalimdor)"), then, among those of one
continent, the zone when they are in more than one ("Dun Algaz (Wetlands)" / "Dun Algaz (Loch Modan)"; both:
"(Continent, Zone)"): a landmark's zone is its area's own (`TWM_ZoneNameOfAreaAtBig`), the others' by position. Entries
are one per place -- the dedupe key has the rounded coordinates, it merged the two Dun Algaz before -- and the row shows
`label`, matching uses `lower`. The list is ordered by how well the name matches (equal, prefix, word start, inside), then kind, then name. A choice (`GoTo`): stops tracking, `SetMap` if the map differs, `CenterOnBig` (the zoom stays); a map
entry is opened with `SelectMap`.

After a choice that centers (not a map entry, nor a zone: too big to point at) `StartPulse` (Search.lua) shows where the result is: a pulse frame (a child of the ViewFrame, above the markers and below the header, `TWM_WMO_FRAME_BAND + 20`) with two
tinted copies of `images/Icons/Icon-Ring.tga` (a gold ring on a dark one: generated, 128 px white ring with soft edges)
that close in on the point, `PULSE_COUNT` (3) times of `PULSE_PERIOD` (0.8 s), from `PULSE_FROM` (150) to `PULSE_TO`
(30) pixels across, the alpha rising and falling on the way. Its `OnUpdate` places it every frame from `viewX`/`viewY`
and the zoom (the offset of a point from the ViewFrame's top left is `((mx - viewX) * zoom, (viewY - my) * zoom)`), so it
stays on the point while the map is dragged; it ends with the time, a change of map, or the window hiding.

## Areas under the cursor (`AreaMap.lua`, `Twm_areagrid`)

`Data_<Flavor>/mapdata_area_grid.lua` (`scripts/gen_area_grid.js`, README step 4b) holds the raw AreaID of every 33-yard
terrain square of each continent, per tile as `"area*count,..."` (the format and the formulas are in the file's header
and in the script's). Every flavor has it (listed in each `.toc` after `mapdata_poi_areas.lua`; 230-640 KB of Lua
by flavor, 635 KB for Mists with its many continent-like maps); where `Twm_areagrid[map]` is missing (an instance map)
every function below returns nil. The idea and the format follow Leatrix Maps' `MinimapAreaGrid` (its _forever_
version); what we do with it is our own. The area names are live (`Twm_areadb` -> `C_Map.GetAreaInfo`), so the data
has no names and no locale.

`TWM_AreaAtBig(map, bigx, bigy)` finds the tile (`row * 64 + col`, `u = 32 - bigx / (1600/3)`), decodes it on first use
(cached, 256 areas) and picks the square. `TWM_AreaNameAtBig` gives "Area, Zone": the area's `Twm_areadb` name, plus
its zone (not repeated when it is the same name): `TWM_ZoneNameOfArea`, from `Twm_areazones` (the end of the same data
file: each area's top-level zone, AreaTable's `ParentAreaID` walked up by the generator), else, for an area with no
entry, `TWM_ZoneNameAtBig`, i.e. the zone `TWM_FindZoneAtBigCoord` finds at the point. The lookup by position alone is
wrong where two zones' areas share a tile (it takes the tile's majority zone from `Twm_WDTValidTiles`): the two
"Dun Algaz" (836 in Wetlands, 837 in Loch Modan) both came out as Wetlands. `TWM_ZoneNameOfAreaAtBig` is that
"own zone, else by position" for a landmark too (`sets/landmarks.lua`: its userdata has the AreaID).
`TWM_UpdateAreaName` (from `OnUpdate`, 20 Hz) sets the footer text while the mouse is over the map. The text
(`<name>AreaText`, made by `TWM_AreaLabel`) sits at the footer's right, left of the WMO height slider and the
coordinates; `TWMFrameTemplate:LayoutCoords` gives it the room that is left (up to `TWM_AREA_LABEL_WIDTH`, none below
`TWM_AREA_LABEL_MIN_WIDTH`), so it never widens the window's least width. It has no option of its own.

Terrain swaps (Season of Discovery's map 2868, see gotchas.md; the swaps in force are the list `TWM_ActiveSwaps`, made when the
player has loaded in and changed by `/twm swap` or the debug window's "Terrain swaps" tab): where a swap is on (`TWM_TerrainSwapSource`) the tiles of the
swap map replace the map's own in the area data too. `EffectiveGrid(map)` (`AreaMap.lua`) is the map's `Twm_areagrid` with the
swap map's tiles put over it (a copy only where a swap applies), used by `TWM_AreaAtBig`, the tile index of an area and the
contours; `TWM_PoiAreasOfMap(map)` is `Twm_poi_areas[map]` with the swap map's entries of the same AreaID put in the place of
them and the new ones added. The swap map's data are separate files (`mapdata_area_grid_phases.lua`,
`mapdata_poi_areas_phases.lua`; `Twm_areazones` is added to, not assigned), so the base tables stay as generated.

## The outline of an area (Shift, `AreaMap.lua`)

While Shift is held (and the search popup is not open) `TWM_UpdateAreaOutline` (from `OnUpdate`) outlines the area under
the cursor, or, with the cursor on a landmark (the blue exclamation mark, `sets/landmarks.lua`: its `onhover` sets
`TWM_HoveredAreaID`, its userdata carries the AreaID), that landmark's area wherever the icon stands. A zone itself
(an area that has a box of its own in `Twm_mapareas`, the ones the zone list shows) is not outlined, only the areas in it;
areas with no parent that are not in the zone list (Gilneas, Gillijim's Isle, ...) are outlined like any other.

`TWM_AreaContour(map, area)` makes the outline once per area (cached): the area's squares are collected from its tiles
(`CellsOfArea`), `TraceRings` follows the border squares round into rings (several pieces and holes come out as several
rings; edges run with the area on their right and a ring turns right where two pieces touch at a corner), `RingCorners`
keeps the corners, `RoundCorners` rounds each one with a quadratic curve cutting at most `MAX_CORNER_CUT` (1) square off
each side (the steps of a diagonal border join into one smooth line, long straight borders keep their corners), and
`ThinRing` (Douglas-Peucker) thins the points out, coarser until at most `MAX_SEGMENTS` (1200) lines are left. The
result is in the world frame's units (mini x, minus mini y), like `FlightPaths.lua`'s.

Drawing follows `FlightPaths.lua`: pairs of Line objects (a dark one under a light one) on one world frame
(`worldFrame`, above the flight paths' frame, well below the point icons') that is anchored to the ViewFrame and scaled
with the zoom, so panning and zooming only move that one frame (`TWM_AreaOutline_OnPointsUpdate`, called from both
places of `Points.lua` that call the flight paths' hook; `TWMPoints_GetCurrentView` gives the view for a new
outline); the thickness is on-screen pixels, set again when the zoom changes. Lines are pooled.

With the outline shown, a `GameTooltip` at the cursor (placed by the "Tooltip position" option, as the markers' are) names the area (white) and its zone (gold,
`TWM_AreaNamesAtBig`; left out when it has the same name). It is not shown over a marker (`TWMTooltip` is visible: the
marker has its own), nor over the header and the footer (their buttons have theirs). The landmark's own tooltip gets the
zone as a second gold line from the set's `legendhint` (`TWM_ZoneNameOfAreaAtBig`: the area's own zone from
`Twm_areazones`, else the position's, `TWM_ZoneNameAtBig`, which needs no area data).

The fill (option `AreaFill`, Settings, Browser tab, on by default (only an explicit `false` turns it off), offered only where `Twm_areagrid` exists): WoW cannot
fill a polygon, so `BuildFill` makes the area of horizontal strips `FILL_STRIP_PX` (3) pixels high, each as wide as the
area is along its middle line (the contour's edges cut with that line, even-odd, so pieces and holes come out right; the
edges are sorted into 64 bands of y once per contour, `EdgeBins`, so a strip only looks at its own band) and drawn as a
colored texture on the same world frame (pooled, at most `FILL_MAX_TEXTURES`). Only what the view shows and half a
screen more above and below is made; `TWM_AreaOutline_OnPointsUpdate` makes it again when the view leaves that range or
the zoom changes (the strip height is in pixels). Checked off-line on rings with a hole and a second piece (the filled
area was exact).
