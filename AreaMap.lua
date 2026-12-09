-- The area (the game's own sub-zone) under a point of the map, from Twm_areagrid
-- (Data_<Flavor>/mapdata_area_grid.lua, scripts/gen_area_grid.js): the AreaID of every 33-yard terrain
-- square. Only flavors that have the file know areas; the rest simply show nothing.
--
-- The name under the cursor is shown in the footer (TWM_UpdateAreaName), left of the height slider and the
-- coordinates; TWMFrameTemplate:LayoutCoords gives it the room that is left and hides it when there is none.

local TILE_SIZE = 1600 / 3;

-- Footer text: the widest it gets, and the narrowest worth showing.
TWM_AREA_LABEL_WIDTH = 240;
TWM_AREA_LABEL_MIN_WIDTH = 80;

local UPDATE_INTERVAL = 0.05;

-- Decoded tiles (the 256 areas of a tile, index = indexY * 16 + indexX + 1), made when first needed.
local decoded = {};

-- A terrain swap map's area that is the same place as one of the map it swaps is that one: Twm_areaphase[phase AreaID] =
-- base AreaID (Data_<Flavor>/mapdata_area_grid_phases.lua, scripts/phase_alias.js: the same name in a zone of the same
-- name). Everything that reads the grid goes through this, so the two halves of a place a swap splits are one area.
local function BaseArea(area)
    return Twm_areaphase and Twm_areaphase[area] or area;
end

local function DecodeTile(text)
    local areas, n = {}, 0;
    for area, count in text:gmatch("(%d+)%*(%d+)") do
        area = BaseArea(tonumber(area));
        for _ = 1, tonumber(count) do
            n = n + 1;
            areas[n] = area;
        end
    end
    return areas;
end

-- The area grid of `map` as the game has it: where a terrain swap is on (TWM_TerrainSwapSource, TerrainWorldMap.lua)
-- the tiles the swap map has are its own (Twm_areagrid[<swap map ID>], Data_<Flavor>/mapdata_area_grid_phases.lua: the
-- same AreaIDs), the other tiles the map's. {[tile] = text}; the map's own table where no swap applies. Made once per
-- map, when first needed (the season is known by then).
local effectiveGrids = {};

local function EffectiveGrid(map)
    local grid = effectiveGrids[map];
    if(grid == nil) then
        grid = Twm_areagrid and Twm_areagrid[map] or false;
        if(grid and Twm_TerrainSwaps) then
            local own;
            for _, swap in ipairs(Twm_TerrainSwaps) do
                local swapGrid = swap.map == map and Twm_areagrid[swap.source];
                if(swapGrid) then
                    for tile, text in pairs(swapGrid) do
                        if(TWM_TerrainSwapSource(map, tile % 64, math.floor(tile / 64)) == swap.source) then
                            if(not own) then
                                own = {};
                                for t, x in pairs(grid) do own[t] = x; end
                            end
                            own[tile] = text;
                        end
                    end
                end
            end
            grid = own or grid;
        end
        effectiveGrids[map] = grid;
    end
    return grid or nil;
end

-- The AreaID at a Big coordinate point of `map`, nil where there is none (or no data).
function TWM_AreaAtBig(map, bigx, bigy)
    local grid = EffectiveGrid(map);
    if(not grid) then return nil; end

    -- bigX = (32 - col - (indexX + 0.5) / 16) * TILE_SIZE, bigY likewise: see gen_area_grid.js
    local u, v = 32 - bigx / TILE_SIZE, 32 - bigy / TILE_SIZE;
    if(u < 0 or v < 0 or u >= 64 or v >= 64) then return nil; end
    local col, row = math.floor(u), math.floor(v);
    local tile = row * 64 + col;

    local byMap = decoded[map];
    if(not byMap) then
        byMap = {};
        decoded[map] = byMap;
    end
    local areas = byMap[tile];
    if(not areas) then
        local text = grid[tile];
        if(not text) then return nil; end
        areas = DecodeTile(text);
        byMap[tile] = areas;
    end

    local area = areas[math.floor((v - row) * 16) * 16 + math.floor((u - col) * 16) + 1];
    return (area and area ~= 0) and area or nil;
end

-- The name of the zone at a Big coordinate point (needs no area data), nil where none is known.
function TWM_ZoneNameAtBig(map, bigx, bigy)
    local mx, my = TWM_Big2Mini_Coord(bigx, bigy);
    local zone = TWM_FindZoneAtBigCoord(map, bigx, bigy, format("%.2dx%.2d", math.floor(mx), math.floor(my)));
    return zone and Twm_areadb[zone];
end

-- The name of the zone an area belongs to (AreaTable's own parent, Twm_areazones), nil where the area is a zone
-- itself or has none in the data. Unlike TWM_ZoneNameAtBig it is right where two zones' tiles meet (the two
-- Dun Algaz: one in Wetlands, one in Loch Modan, on the same tile).
function TWM_ZoneNameOfArea(area)
    local zone = Twm_areazones and area and Twm_areazones[area];
    return zone and Twm_areadb[zone] or nil;
end

-- The zone of an area that is at a Big coordinate point: its own, else the one the point's tile belongs to.
function TWM_ZoneNameOfAreaAtBig(area, map, bigx, bigy)
    return TWM_ZoneNameOfArea(area) or TWM_ZoneNameAtBig(map, bigx, bigy);
end

-- The names of the area at a Big coordinate point and of its zone (nil where it is the zone itself, or no
-- zone is known); nil where there is no area.
function TWM_AreaNamesAtBig(map, bigx, bigy)
    local area = TWM_AreaAtBig(map, bigx, bigy);
    local name = area and Twm_areadb[area];
    if(not name) then return nil; end

    local zoneName = TWM_ZoneNameOfAreaAtBig(area, map, bigx, bigy);
    if(zoneName == name) then zoneName = nil; end
    return name, zoneName;
end

-- "Area, Zone" ("Area" alone where it is the zone itself, or no zone is known), nil where there is no area.
function TWM_AreaNameAtBig(map, bigx, bigy)
    local name, zoneName = TWM_AreaNamesAtBig(map, bigx, bigy);
    if(name and zoneName) then return name .. ", " .. zoneName; end
    return name;
end

-- The footer's text (made on first use).
function TWM_AreaLabel(frame)
    local label = frame.areaLabel;
    if(not label) then
        local lm = frame:GetName();
        label = _G[lm.."Footer"]:CreateFontString(lm.."AreaText", "OVERLAY", "GameFontNormalSmall");
        label:SetJustifyH("RIGHT");
        label:SetWordWrap(false);
        label:Hide();
        frame.areaLabel = label;
    end
    return label;
end

-- From OnUpdate: the name of the area under the cursor while the mouse is over the map (20 times a second,
-- the text is set only when it changed). frame.areaShown is the footer layout's say (LayoutCoords).
function TWM_UpdateAreaName(frame, elapsed)
    if(not frame.areaShown) then return; end
    frame.areaElapsed = (frame.areaElapsed or 0) + elapsed;
    if(frame.areaElapsed < UPDATE_INTERVAL) then return; end
    frame.areaElapsed = 0;

    local text = "";
    local view = _G[frame:GetName().."ViewFrame"];
    if(view:IsMouseOver() and Twm_areagrid and Twm_areagrid[frame.opt.Map]) then
        local bigx, bigy = TWM_CursorBigCoords(view);
        text = TWM_AreaNameAtBig(frame.opt.Map, bigx, bigy) or "";
    end

    if(frame.areaText ~= text) then
        frame.areaText = text;
        frame.areaLabel:SetText(text);
    end
end

----------------------------------------------------------------------------------------------------
-- The outline of an area
----------------------------------------------------------------------------------------------------
-- Drawn while Shift is held, for the area under the cursor -- or, with the cursor on a landmark (the blue
-- exclamation marks, sets/landmarks.lua), for the area that landmark names, wherever its icon stands.
--
-- The data is a grid of squares, so the border of an area is a staircase. The outline is made from it in
-- three steps, once per area (cached): the border squares are followed round into rings (an area can have
-- several pieces, and holes), the corners of each ring are rounded (a quadratic curve through each corner,
-- cutting at most MAX_CORNER_CUT squares off each side: the steps of a diagonal border join into one smooth
-- line, long straight borders keep their corners) and the points are thinned out (Douglas-Peucker, coarser
-- until at most MAX_SEGMENTS lines are left). It is drawn like the flight paths (FlightPaths.lua): pairs of
-- Line objects (a dark one under a light one) on one world frame that just follows the view.

-- The named areas (landmarks) of `map` as the game has it: Twm_poi_areas[map], where a terrain swap is on those the swap
-- map's own tiles change (Twm_poi_areas[<swap map>], Data_<Flavor>/mapdata_poi_areas_phases.lua, scripts/gen_poi_areas.js
-- --over: centres worked out over the swapped terrain, only for the areas that have a square in the swap's tiles) replace
-- the ones of the same AreaID, the new ones (New Avalon) are added, and the ones whose area the swap took away (it has
-- squares in the map's own grid, none in the swapped one: the Argent Tournament Grounds in Northrend's 3.0 phase) are
-- left out; the ones that lose only some squares to the swap (and have no centre of the swap's own) are put at the
-- centre of the squares that are left (CentresOfAreas, over the effective grid). Made once per map, when first needed.
local mergedPoiAreas = {};

-- {[AreaID] = number of squares} of a grid.
local function CountAreas(grid)
    local set = {};
    for _, text in pairs(grid) do
        for number, count in text:gmatch("(%d+)%*(%d+)") do
            number = BaseArea(tonumber(number));
            set[number] = (set[number] or 0) + tonumber(count);
        end
    end
    return set;
end

-- The centres, in Big coordinates, of the areas of `wanted` ({[AreaID] = true}) over the squares they have in a grid
-- (the squares' own centres: see TWM_AreaAtBig): {[AreaID] = {x, y}}.
local function CentresOfAreas(grid, wanted)
    local sums = {};
    for id in pairs(wanted) do sums[id] = {0, 0, 0}; end
    for tile, text in pairs(grid) do
        local col, row = tile % 64, math.floor(tile / 64);
        local index = 0; -- (indexY * 16 + indexX of the run's first square)
        for number, count in text:gmatch("(%d+)%*(%d+)") do
            count = tonumber(count);
            local sum = sums[BaseArea(tonumber(number))];
            if(sum) then
                for i = index, index + count - 1 do
                    sum[1] = sum[1] + (32 - col - (i % 16 + 0.5) / 16) * TILE_SIZE;
                    sum[2] = sum[2] + (32 - row - (math.floor(i / 16) + 0.5) / 16) * TILE_SIZE;
                end
                sum[3] = sum[3] + count;
            end
            index = index + count;
        end
    end
    local centres = {};
    for id, sum in pairs(sums) do
        if(sum[3] > 0) then centres[id] = {sum[1] / sum[3], sum[2] / sum[3]}; end
    end
    return centres;
end

function TWM_PoiAreasOfMap(map)
    local base = Twm_poi_areas[map];
    if(not (Twm_TerrainSwaps and type(base) == "table")) then return base; end

    local merged = mergedPoiAreas[map];
    if(merged == nil) then
        merged = false;
        local over, swapOn = {}, false;
        for _, swap in ipairs(Twm_TerrainSwaps) do
            local list = swap.map == map and Twm_poi_areas[swap.source];
            if(list and TWM_TerrainSwapIsOn(swap.source)) then
                swapOn = true; -- (also a swap with no landmarks of its own: it may take some away)
                for _, v in ipairs(list) do over[v[1]] = v; end
            end
        end
        if(swapOn) then
            -- the areas the swapped terrain has no square of any more
            local gone, cut = {}, {};
            local baseGrid, effective = Twm_areagrid and Twm_areagrid[map], EffectiveGrid(map);
            if(baseGrid and effective and effective ~= baseGrid) then
                local inEffective, inBase = CountAreas(effective), CountAreas(baseGrid);
                for id, count in pairs(inBase) do
                    if(not inEffective[id]) then
                        gone[id] = true;
                    elseif(inEffective[id] < count and not over[id]) then
                        cut[id] = true; -- some of its squares are under the swap: its centre is of what is left
                    end
                end
            end
            local recentred = next(cut) and CentresOfAreas(effective, cut) or {};

            merged = {};
            for _, v in ipairs(base) do
                local id = v[1];
                if(over[id]) then
                    merged[#merged + 1] = over[id];
                    over[id] = nil; -- (what is left in `over` is new)
                elseif(recentred[id]) then
                    merged[#merged + 1] = {id, v[2], recentred[id][1], recentred[id][2]};
                elseif(not gone[id]) then
                    merged[#merged + 1] = v;
                end
            end
            for _, v in pairs(over) do merged[#merged + 1] = v; end
        end
        mergedPoiAreas[map] = merged;
    end
    return merged or base;
end

-- The area whose landmark is under the mouse (sets/landmarks.lua).
TWM_HoveredAreaID = nil;

local STRIDE = 1100; -- square (gx, gy) is gy * STRIDE + gx: a map is 1024 squares across
local MAX_CORNER_CUT = 1; -- squares
local CURVE_SAMPLES = {1 / 3, 2 / 3};
local MAX_SEGMENTS = 1200;
local SIMPLIFY_START, SIMPLIFY_GROWTH, SIMPLIFY_LIMIT = 0.12, 1.6, 3; -- squares
local LINE_PX, OUTLINE_PX = 2, 4; -- on-screen thickness
local LINE_COLOR = {1, 0.85, 0.3, 0.95};
local OUTLINE_COLOR = {0, 0, 0, 0.6};

-- Which tiles an area has squares in, per map (made once, when first needed).
local areaTiles = {};

local function TilesOfArea(map, area)
    local index = areaTiles[map];
    if(not index) then
        index = {};
        for tile, text in pairs(EffectiveGrid(map)) do
            for number in text:gmatch("(%d+)%*") do
                number = BaseArea(tonumber(number));
                local list = index[number];
                if(not list) then
                    list = {};
                    index[number] = list;
                end
                if(list[#list] ~= tile) then list[#list + 1] = tile; end
            end
        end
        areaTiles[map] = index;
    end
    return index[area];
end

-- The squares of an area: {[gy * STRIDE + gx] = true} (gx = col * 16 + indexX, gy = row * 16 + indexY).
local function CellsOfArea(map, area)
    local tiles = TilesOfArea(map, area);
    if(not tiles) then return nil; end
    local cells = {};
    for _, tile in ipairs(tiles) do
        local col, row = tile % 64, math.floor(tile / 64);
        local areas = DecodeTile(EffectiveGrid(map)[tile]);
        for i = 1, 256 do
            if(areas[i] == area) then
                local gx = col * 16 + (i - 1) % 16;
                local gy = row * 16 + math.floor((i - 1) / 16);
                cells[gy * STRIDE + gx] = true;
            end
        end
    end
    return cells;
end

-- The rings of the border of a set of squares, as flat lists {x1, y1, x2, y2, ...} of the corners of the
-- squares they pass (x and y count squares, like gx and gy). Edges run with the area on their right
-- (y points down); where two pieces touch at a corner, a ring turns right, so they stay separate rings.
local function TraceRings(cells)
    local outs = {}; -- corner -> the edges that start there
    local function addEdge(x, y, dx, dy)
        local key = y * STRIDE + x;
        local list = outs[key];
        if(not list) then
            list = {};
            outs[key] = list;
        end
        list[#list + 1] = {x = x, y = y, dx = dx, dy = dy};
    end
    for key in pairs(cells) do
        local gx = key % STRIDE;
        local gy = (key - gx) / STRIDE;
        if(not cells[key - STRIDE]) then addEdge(gx, gy, 1, 0); end
        if(not cells[key + 1]) then addEdge(gx + 1, gy, 0, 1); end
        if(not cells[key + STRIDE]) then addEdge(gx + 1, gy + 1, -1, 0); end
        if(not cells[key - 1]) then addEdge(gx, gy + 1, 0, -1); end
    end

    local rings = {};
    for _, list in pairs(outs) do
        for _, start in ipairs(list) do
            if(not start.used) then
                local ring = {};
                local e = start;
                while(e) do
                    e.used = true;
                    ring[#ring + 1] = e.x;
                    ring[#ring + 1] = e.y;
                    local right, straight, left;
                    for _, c in ipairs(outs[(e.y + e.dy) * STRIDE + (e.x + e.dx)] or {}) do
                        if(not c.used or c == start) then
                            if(c.dx == -e.dy and c.dy == e.dx) then
                                right = c;
                            elseif(c.dx == e.dx and c.dy == e.dy) then
                                straight = c;
                            else
                                left = c;
                            end
                        end
                    end
                    e = right or straight or left;
                    if(e == start) then break; end
                end
                rings[#rings + 1] = ring;
            end
        end
    end
    return rings;
end

-- Only the corners of a ring (the squares' straight runs merged).
local function RingCorners(ring)
    local n = #ring / 2;
    local corners = {};
    for i = 1, n do
        local p, q = (i - 2) % n + 1, i % n + 1;
        local cx, cy = ring[2 * i - 1], ring[2 * i];
        local turn = (cx - ring[2 * p - 1]) * (ring[2 * q] - cy) - (cy - ring[2 * p]) * (ring[2 * q - 1] - cx);
        if(turn ~= 0) then
            corners[#corners + 1] = cx;
            corners[#corners + 1] = cy;
        end
    end
    return corners;
end

-- The corners rounded: the points of the ring as xs, ys.
local function RoundCorners(corners)
    local n = #corners / 2;
    local xs, ys = {}, {};
    local function push(x, y)
        local m = #xs;
        if(m > 0 and math.abs(xs[m] - x) < 1e-6 and math.abs(ys[m] - y) < 1e-6) then return; end
        xs[m + 1], ys[m + 1] = x, y;
    end
    for i = 1, n do
        local p, q = (i - 2) % n + 1, i % n + 1;
        local cx, cy = corners[2 * i - 1], corners[2 * i];
        local ax, ay = corners[2 * p - 1] - cx, corners[2 * p] - cy; -- to the previous corner
        local bx, by = corners[2 * q - 1] - cx, corners[2 * q] - cy; -- to the next one
        local la, lb = math.sqrt(ax * ax + ay * ay), math.sqrt(bx * bx + by * by);
        local d = math.min(la / 2, lb / 2, MAX_CORNER_CUT);
        local p1x, p1y = cx + ax / la * d, cy + ay / la * d;
        local p2x, p2y = cx + bx / lb * d, cy + by / lb * d;
        push(p1x, p1y);
        for _, t in ipairs(CURVE_SAMPLES) do
            local u = 1 - t;
            push(u * u * p1x + 2 * u * t * cx + t * t * p2x, u * u * p1y + 2 * u * t * cy + t * t * p2y);
        end
        push(p2x, p2y);
    end
    return xs, ys;
end

-- Douglas-Peucker on the points a..b of an open line: marks in keep[] the ones that stay.
local function ThinOut(xs, ys, a0, b0, eps, keep)
    local stack, top = {a0, b0}, 2;
    while(top > 0) do
        local b, a = stack[top], stack[top - 1];
        top = top - 2;
        local ax, ay = xs[a], ys[a];
        local dx, dy = xs[b] - ax, ys[b] - ay;
        local length = math.sqrt(dx * dx + dy * dy);
        local best, bestDistance = nil, eps;
        for i = a + 1, b - 1 do
            local distance;
            if(length < 1e-9) then
                distance = math.sqrt((xs[i] - ax) ^ 2 + (ys[i] - ay) ^ 2);
            else
                distance = math.abs((xs[i] - ax) * dy - (ys[i] - ay) * dx) / length;
            end
            if(distance > bestDistance) then best, bestDistance = i, distance; end
        end
        if(best) then
            keep[best] = true;
            stack[top + 1], stack[top + 2], stack[top + 3], stack[top + 4] = a, best, best, b;
            top = top + 4;
        end
    end
end

-- A closed ring thinned out: the new xs, ys.
local function ThinRing(xs, ys, eps)
    local n = #xs;
    if(n < 4) then return xs, ys; end

    -- the ring as an open line from point 1 round to point 1 again, split at the point farthest from it
    xs[n + 1], ys[n + 1] = xs[1], ys[1];
    local far, farDistance = 2, -1;
    for i = 2, n do
        local d = (xs[i] - xs[1]) ^ 2 + (ys[i] - ys[1]) ^ 2;
        if(d > farDistance) then far, farDistance = i, d; end
    end
    local keep = {[1] = true, [far] = true};
    ThinOut(xs, ys, 1, far, eps, keep);
    ThinOut(xs, ys, far, n + 1, eps, keep);

    local nx, ny = {}, {};
    for i = 1, n do
        if(keep[i]) then
            nx[#nx + 1], ny[#ny + 1] = xs[i], ys[i];
        end
    end
    xs[n + 1], ys[n + 1] = nil, nil;
    return nx, ny;
end

-- The outline of an area on a map: {rings = {{x1, y1, x2, y2, ...}, ...}, segments = n} in the world frame's
-- units (mini x, minus mini y: see FlightPaths.lua's BigToWorldOffset), nil when the map does not have the area.
local contourCache = {};

local function BuildContour(map, area)
    if(not (Twm_areagrid and Twm_areagrid[map])) then return nil; end
    local cells = CellsOfArea(map, area);
    if(not cells) then return nil; end

    local rounded = {};
    for _, ring in ipairs(TraceRings(cells)) do
        local xs, ys = RoundCorners(RingCorners(ring));
        rounded[#rounded + 1] = {xs, ys};
    end

    local eps, thinned, segments = SIMPLIFY_START;
    repeat
        thinned, segments = {}, 0;
        for _, r in ipairs(rounded) do
            local nx, ny = ThinRing(r[1], r[2], eps);
            thinned[#thinned + 1] = {nx, ny};
            segments = segments + #nx;
        end
        eps = eps * SIMPLIFY_GROWTH;
    until(segments <= MAX_SEGMENTS or eps > SIMPLIFY_LIMIT);

    local rings = {};
    for _, r in ipairs(thinned) do
        local flat = {};
        for i = 1, #r[1] do
            -- square corners -> Big coordinates (gen_area_grid.js's formulas) -> the world frame's units
            local mx, my = TWM_Big2Mini_Coord((32 - r[1][i] / 16) * TILE_SIZE, (32 - r[2][i] / 16) * TILE_SIZE);
            flat[2 * i - 1], flat[2 * i] = mx, -my;
        end
        rings[#rings + 1] = flat;
    end
    return {rings = rings, segments = segments};
end

function TWM_AreaContour(map, area)
    local key = map .. ":" .. area;
    local contour = contourCache[key];
    if(contour == nil) then
        contour = BuildContour(map, area) or false;
        contourCache[key] = contour;
    end
    return contour or nil;
end

-- Drawing: one world frame, anchored to the view like the flight paths' (the lines were placed once, in its
-- units; panning and zooming just move and scale it). Thickness is in its units too, so it is set again
-- when the zoom changes.
local worldFrame;
local outlineLines, lines = {}, {};
local activeLines = 0;
local lastZoom;

local function SetThickness(zoom)
    for i = 1, activeLines do
        outlineLines[i]:SetThickness(OUTLINE_PX / zoom);
        lines[i]:SetThickness(LINE_PX / zoom);
    end
end

local function PlaceWorldFrame(frame, x, y)
    local viewframe = _G[frame:GetName().."ViewFrame"];
    local zoom = frame:GetZoom();
    worldFrame:SetScale(zoom);
    worldFrame:ClearAllPoints();
    worldFrame:SetPoint("TOPLEFT", viewframe, "TOPLEFT", -x, y);
    if(zoom ~= lastZoom) then
        lastZoom = zoom;
        SetThickness(zoom);
    end
end

-- The fill (option AreaFill): WoW cannot fill a polygon, so the area is made of horizontal strips a few pixels
-- high, each as wide as the area is along its middle line (the outline's edges cut with that line, even-odd:
-- pieces and holes come out right) and drawn as a colored texture on the world frame. Only what the view shows,
-- and half a screen more above and below, is made; it is made again when the view leaves that or the zoom
-- changes (the strips' height is in pixels).
local FILL_STRIP_PX = 3;
local FILL_MAX_TEXTURES = 2500;
local FILL_BINS = 64;
local FILL_COLOR = {1, 0.82, 0, 0.22};
local fillTextures, activeFill = {}, 0;
local fillState = {}; -- the contour, the zoom and the range of world y (from < to) the strips were made for

-- The contour's edges (those that are not horizontal), sorted into FILL_BINS bands of y, so that a strip
-- only looks at the edges of its own band (made once per contour).
local function EdgeBins(contour)
    if(contour.bins) then return; end
    local ex1, ey1, ex2, ey2 = {}, {}, {}, {};
    local minY, maxY = math.huge, -math.huge;
    for _, ring in ipairs(contour.rings) do
        local count = #ring / 2;
        for i = 1, count do
            local j = i % count + 1;
            local x1, y1, x2, y2 = ring[2 * i - 1], ring[2 * i], ring[2 * j - 1], ring[2 * j];
            if(y1 ~= y2) then
                local n = #ex1 + 1;
                ex1[n], ey1[n], ex2[n], ey2[n] = x1, y1, x2, y2;
                minY, maxY = math.min(minY, y1, y2), math.max(maxY, y1, y2);
            end
        end
    end

    local bins = {};
    for b = 1, FILL_BINS do bins[b] = {}; end
    local binHeight = (maxY - minY) / FILL_BINS;
    if(binHeight > 0) then
        for n = 1, #ex1 do
            local low, high = math.min(ey1[n], ey2[n]), math.max(ey1[n], ey2[n]);
            local first = math.min(FILL_BINS, math.floor((low - minY) / binHeight) + 1);
            local last = math.min(FILL_BINS, math.floor((high - minY) / binHeight) + 1);
            for b = first, last do
                local list = bins[b];
                list[#list + 1] = n;
            end
        end
    end
    contour.ex1, contour.ey1, contour.ex2, contour.ey2 = ex1, ey1, ex2, ey2;
    contour.minY, contour.maxY, contour.binHeight, contour.bins = minY, maxY, binHeight, bins;
end

local function HideFill()
    for i = 1, activeFill do fillTextures[i]:Hide(); end
    activeFill = 0;
    fillState.contour = nil;
end

-- viewY: the view's top, in mini y (what the world frame is anchored with).
local function BuildFill(frame, contour, viewY, zoom)
    EdgeBins(contour);
    local height = _G[frame:GetName().."ViewFrame"]:GetHeight() / zoom;
    local top = -viewY;
    local from = math.max(contour.minY, top - height - height / 2);
    local to = math.min(contour.maxY, top + height / 2);
    fillState.contour, fillState.zoom, fillState.from, fillState.to = contour, zoom, from, to;

    local n = 0;
    if(to > from and contour.binHeight > 0) then
        local ex1, ey1, ex2, ey2 = contour.ex1, contour.ey1, contour.ex2, contour.ey2;
        local strip = FILL_STRIP_PX / zoom;
        for s = 0, math.ceil((to - from) / strip) - 1 do
            if(n >= FILL_MAX_TEXTURES) then break; end
            local y0 = from + s * strip;
            local middle = y0 + strip / 2;
            local band = math.min(FILL_BINS, math.max(1, math.floor((middle - contour.minY) / contour.binHeight) + 1));
            local xs = {};
            for _, e in ipairs(contour.bins[band]) do
                local ay, by = ey1[e], ey2[e];
                if((ay <= middle) ~= (by <= middle)) then
                    xs[#xs + 1] = ex1[e] + (middle - ay) * (ex2[e] - ex1[e]) / (by - ay);
                end
            end
            table.sort(xs);
            for k = 1, #xs - 1, 2 do
                n = n + 1;
                local texture = fillTextures[n];
                if(not texture) then
                    texture = worldFrame:CreateTexture(nil, "ARTWORK", nil, -1);
                    texture:SetColorTexture(unpack(FILL_COLOR));
                    fillTextures[n] = texture;
                end
                texture:ClearAllPoints();
                texture:SetPoint("TOPLEFT", worldFrame, "TOPLEFT", xs[k], y0 + strip);
                texture:SetSize(xs[k + 1] - xs[k], strip);
                texture:Show();
            end
        end
    end
    for i = n + 1, activeFill do fillTextures[i]:Hide(); end
    activeFill = n;
end

-- Hook of the points update (Points.lua, next to FlightPaths.lua's): the view moved or zoomed.
function TWM_AreaOutline_OnPointsUpdate(frame, x, y)
    if(not (worldFrame and worldFrame:IsShown())) then return; end
    PlaceWorldFrame(frame, x, y);

    local contour = fillState.contour;
    if(contour) then
        local zoom = frame:GetZoom();
        local top = -y;
        local bottom = top - _G[frame:GetName().."ViewFrame"]:GetHeight() / zoom;
        if(zoom ~= fillState.zoom
                or (top > fillState.to and fillState.to < contour.maxY)
                or (bottom < fillState.from and fillState.from > contour.minY)) then
            BuildFill(frame, contour, y, zoom);
        end
    end
end

local function ShowContour(frame, contour)
    if(not worldFrame) then
        local viewframe = _G[frame:GetName().."ViewFrame"];
        worldFrame = CreateFrame("Frame", nil, viewframe);
        worldFrame:SetSize(1, 1);
        -- above the flight paths' frame, well below the point icons'
        worldFrame:SetFrameLevel(viewframe:GetFrameLevel() + 2 + TWM_WMO_FRAME_BAND);
    end

    local n = 0;
    for _, ring in ipairs(contour.rings) do
        local count = #ring / 2;
        for i = 1, count do
            local j = i % count + 1;
            local x1, y1, x2, y2 = ring[2 * i - 1], ring[2 * i], ring[2 * j - 1], ring[2 * j];
            if((x2 - x1) ^ 2 + (y2 - y1) ^ 2 > 1e-10) then
                n = n + 1;
                if(not lines[n]) then
                    outlineLines[n] = worldFrame:CreateLine(nil, "ARTWORK", nil, 0);
                    outlineLines[n]:SetColorTexture(unpack(OUTLINE_COLOR));
                    lines[n] = worldFrame:CreateLine(nil, "ARTWORK", nil, 1);
                    lines[n]:SetColorTexture(unpack(LINE_COLOR));
                end
                for _, line in ipairs({outlineLines[n], lines[n]}) do
                    line:ClearAllPoints();
                    line:SetStartPoint("TOPLEFT", worldFrame, x1, y1);
                    line:SetEndPoint("TOPLEFT", worldFrame, x2, y2);
                    line:Show();
                end
            end
        end
    end
    for i = n + 1, activeLines do
        outlineLines[i]:Hide();
        lines[i]:Hide();
    end
    activeLines = n;

    lastZoom = nil; -- the new lines get their thickness
    -- where the view is now, as the points were last laid out for it (Points.lua)
    local _, x, y = TWMPoints_GetCurrentView();
    x, y = x or frame.viewX or frame.opt.Location[1], y or frame.viewY or frame.opt.Location[2];
    PlaceWorldFrame(frame, x, y);
    worldFrame:Show();

    if(TWMOption.AreaFill ~= false) then -- on by default: only an explicit false turns it off
        BuildFill(frame, contour, y, frame:GetZoom());
    else
        HideFill();
    end
end

-- The tooltip with the names of the area under the cursor and of its zone, shown with the outline. The
-- Blizzard GameTooltip, at the cursor, like the markers' (Points.lua; they own it while one is hovered).
local tooltipOwner, tooltipText;

local function HideAreaTooltip()
    if(tooltipOwner) then
        if(GameTooltip:IsOwned(tooltipOwner)) then GameTooltip:Hide(); end
        tooltipOwner = nil;
    end
end

local function ShowAreaTooltip(view, name, zoneName)
    local text = zoneName and (name .. "\n" .. zoneName) or name;
    if(tooltipOwner == view and tooltipText == text and GameTooltip:IsOwned(view) and GameTooltip:IsShown()) then
        return;
    end
    tooltipOwner, tooltipText = view, text;
    TWM_SetTooltipOwner(view); -- at the place the "Tooltip position" option says (Points.lua)
    GameTooltip:SetText(name, 1, 1, 1);
    if(zoneName) then GameTooltip:AddLine(zoneName, 1, 0.82, 0); end
    GameTooltip:Show();
end

-- From OnUpdate: the outline of the area under the cursor (or of the hovered landmark's) while Shift is
-- held, and the tooltip with the names of the area under the cursor; what to show is looked at 20 times a
-- second.
local shownKey;

local function HideOutline()
    if(shownKey) then
        shownKey = nil;
        worldFrame:Hide();
    end
    HideAreaTooltip();
end

function TWM_UpdateAreaOutline(frame, elapsed)
    if(not IsShiftKeyDown() or frame.searchOpen) then
        HideOutline();
        return;
    end

    -- the tooltip follows the cursor every frame (the rest is looked at 20 times a second)
    if(tooltipOwner) then TWM_PlaceTooltip(tooltipOwner); end

    frame.outlineElapsed = (frame.outlineElapsed or 0) + elapsed;
    if(shownKey and frame.outlineElapsed < UPDATE_INTERVAL) then return; end
    frame.outlineElapsed = 0;

    local lm = frame:GetName();
    local map = frame.opt.Map;
    local view = _G[lm.."ViewFrame"];
    local bigx, bigy, cursorArea;
    if(view:IsMouseOver() and Twm_areagrid and Twm_areagrid[map]) then
        bigx, bigy = TWM_CursorBigCoords(view);
        cursorArea = TWM_AreaAtBig(map, bigx, bigy);
    end
    local area = TWM_HoveredAreaID or cursorArea;

    -- a zone itself (an area with a box of its own in Twm_mapareas: the ones the zone list shows) is not
    -- outlined, only the areas in it; nor is a phase's copy of a zone (a terrain swap map has its own "Icecrown", under the
    -- zone of the same name: Twm_areazones says whose it is)
    if(area and Twm_mapareas[map]) then
        local zone = Twm_areazones and Twm_areazones[area];
        if(Twm_mapareas[map][area] or (zone and Twm_mapareas[map][zone] and Twm_areadb[area] == Twm_areadb[zone])) then
            area = nil;
        end
    end

    local contour = area and TWM_AreaContour(map, area);
    local key = contour and (map .. ":" .. area);
    if(key ~= shownKey) then
        if(contour) then
            shownKey = key;
            ShowContour(frame, contour);
        else
            shownKey = nil;
            if(worldFrame) then worldFrame:Hide(); end
        end
    end

    -- The tooltip: for the area under the cursor, while its outline is shown; not over a marker (it has
    -- its own tooltip) nor over the header and footer (their buttons have theirs).
    local markerTooltip = _G[frame.hoverTooltip];
    if(shownKey and area == cursorArea and not (markerTooltip and markerTooltip.points and markerTooltip.points[1])
            and not _G[lm.."Header"]:IsMouseOver() and not _G[lm.."Footer"]:IsMouseOver()) then
        local name, zoneName = TWM_AreaNamesAtBig(map, bigx, bigy);
        if(name) then
            ShowAreaTooltip(view, name, zoneName);
            return;
        end
    end
    HideAreaTooltip();
end

-- The list of terrain swaps in force changed (TWM_RefreshActiveSwaps, TerrainWorldMap.lua): what was made from the grid and
-- from the landmarks of a map, as the swaps had it, is made again, and the outline that is shown is dropped.
function TWM_AreaMap_ResetSwaps()
    wipe(decoded);
    wipe(effectiveGrids);
    wipe(mergedPoiAreas);
    wipe(areaTiles);
    wipe(contourCache);
    if(shownKey and worldFrame) then
        shownKey = nil;
        worldFrame:Hide();
        HideFill();
    end
end
