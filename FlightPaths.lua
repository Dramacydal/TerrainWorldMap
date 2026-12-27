-- Draws straight-line flight routes between flight masters (see
-- TaxiRoutes.lua for the Twm_TaxiNeighbors/Twm_TaxiRoutesByContinent lookup
-- tables this reads). Two modes, mutually exclusive:
--   - "Toggle Flight Paths" ON: every same-continent route drawn always.
--   - OFF (default): only the routes out of whichever flight master icon is
--     currently hovered (TWM_HoveredTaxiNodeID, set by Points.lua's
--     TWMFrameViewFrame_UpdatePointTooltip when it notices a "flightmasters"
--     point entering/leaving the mouseover tooltip) -- or, with Alt held, the
--     routes arriving at it (Twm_TaxiIncoming).
--
-- Not built on the point-icon system (TWMPoints_AddPoint) -- that's for
-- fixed-size icons at a single (x,y), not line segments between two
-- arbitrary points. Uses Frame:CreateLine's native Line UIObject (the same
-- one Blizzard's own talent tree UI draws its connector lines with) instead
-- of the older rotated-stretched-Texture trick.
--
-- Positioning is NOT recomputed per-line on every pan/zoom tick, unlike the
-- tile grid and point icons. Instead, every line is anchored ONCE (in
-- Big/Mini-coordinate-derived local units) to a single shared "world" frame
-- (see GetWorldFrame) parented to the ViewFrame; panning/zooming just
-- repositions and rescales that ONE frame (SetPoint + SetScale, O(1)
-- regardless of how many lines exist) and WoW's own anchor system carries
-- every line along for free. This works for lines specifically because
-- there are only ever a few hundred of them at most (unlike the tile grid
-- or the full POI set, which use a small reused texture/frame pool instead
-- specifically to avoid ever having a whole continent's worth of objects
-- alive at once -- that pooling approach doesn't fit this "reposition one
-- parent" trick, since the pooled objects' identity changes on every pan).
--
-- SetThickness is also in the world frame's local units, so it'd get scaled
-- by the same SetScale as everything else and render thicker/thinner with
-- zoom -- countered by re-setting every active line's thickness to
-- PX / z on every tick (UpdateLineThickness), which is still O(n) but much
-- cheaper than the position/data recompute it replaces (no Big->Mini
-- conversion, no faction/spline lookups -- just a SetThickness call per
-- already-existing Line).

local outlinePool = {};
local linePool = {};
local worldFrame;

-- The one frame whose SetPoint/SetScale stands in for every line's own
-- per-tick reposition. Lazily created since ViewFrame might not exist yet
-- at file load time.
local function GetWorldFrame(viewframe)
    if(not worldFrame) then
        worldFrame = CreateFrame("Frame", nil, viewframe);
        worldFrame:SetSize(1, 1); -- no visible content of its own, size is irrelevant
        worldFrame:SetFrameLevel(viewframe:GetFrameLevel() + 1 + TWM_WMO_FRAME_BAND);
    end
    return worldFrame;
end

-- The kinds of line: the flight in progress (see "Active flight" below) is gold, a boat or zeppelin
-- route light blue, the others white. A line's kind is `true` (the flight in progress), "transport"
-- or nil/false (the others).
local LINE_COLORS = {
    normal = {1, 1, 1, 0.6},
    active = {1, 0.82, 0, 0.95},
    transport = {0.35, 0.75, 1, 0.95},
};

local function AcquireLinePair(wf, i, kind)
    local outline, line = outlinePool[i], linePool[i];
    if(not outline) then
        outline = wf:CreateLine(nil, "ARTWORK", nil, 0);
        outline:SetColorTexture(0, 0, 0, 0.55);
        outlinePool[i] = outline;
    end
    if(not line) then
        line = wf:CreateLine(nil, "ARTWORK", nil, 1);
        line:SetColorTexture(unpack(LINE_COLORS.normal));
        linePool[i] = line;
    end
    -- pooled lines change hands between the modes: recolored only when the kind changes
    kind = kind == true and "active" or kind or "normal";
    if((line.twmKind or "normal") ~= kind) then
        line.twmKind = kind;
        line:SetColorTexture(unpack(LINE_COLORS[kind]));
    end
    return outline, line;
end

local function ReleaseLinesFrom(fromIndex)
    for i = fromIndex, #linePool do
        outlinePool[i]:Hide();
        linePool[i]:Hide();
    end
end

-- Desired constant ON-SCREEN thickness, in real pixels -- see
-- UpdateLineThickness for how this stays constant regardless of zoom.
-- Default (and Settings.lua slider's neutral value) -- outline is always
-- 2px more than the line itself, at any thickness the slider picks.
local DEFAULT_LINE_THICKNESS_PX = 2;
TWM_FLIGHTPATH_DEFAULT_THICKNESS = DEFAULT_LINE_THICKNESS_PX;

function TWM_GetFlightPathThickness()
    return TWMOption.FlightPathThickness or DEFAULT_LINE_THICKNESS_PX;
end

-- How many of the pooled line pairs (1..activeLineCount) are currently
-- actually in use -- set at the end of a rebuild, read by
-- UpdateLineThickness so it only touches lines that are actually shown.
local activeLineCount = 0;

-- Last zoom UpdateLineThickness actually ran for -- a pure pan (drag) calls
-- TWM_FlightPaths_OnPointsUpdate on every tick with an unchanged z, and
-- re-running the O(n) SetThickness loop every one of those ticks visibly
-- lagged dragging; thickness only ever needs to change when z itself does
-- (or TWM_SetFlightPathThickness forces it, by clearing this to nil).
local lastZoom;

-- Re-applies the current zoom's thickness to every active line -- called
-- every tick (even when the line SET itself didn't change) so thickness
-- stays a constant screen-pixel width instead of scaling with the world
-- frame's own SetScale(z).
local function UpdateLineThickness(z)
    local pxLine = TWM_GetFlightPathThickness();
    local lineT, outlineT = pxLine / z, (pxLine + 2) / z;
    for i = 1, activeLineCount do
        outlinePool[i]:SetThickness(outlineT);
        linePool[i]:SetThickness(lineT);
    end
end

-- Settings.lua's slider calls this on every value change -- forces
-- UpdateLineThickness to actually re-run (bypassing the lastZoom check
-- below, which otherwise assumes thickness only ever needs to change
-- when zoom does).
function TWM_SetFlightPathThickness(px)
    TWMOption.FlightPathThickness = px;
    lastZoom = nil;
    TWM_FlightPaths_Refresh();
end

-- How many extra Catmull-Rom points (Spline.lua) to add per original
-- Twm_taxipathnodes segment when Shift-curving the hover-preview routes --
-- default 5 was picked after in-game testing showed it's already plenty
-- smooth; 0 draws the raw polyline as-is, same as before this feature
-- existed. Only ever applied to the hover-preview branch of
-- TWM_FlightPaths_OnPointsUpdate, never "always show" -- see DrawRoute.
local DEFAULT_FLIGHTPATH_INTERPOLATION = 5;
TWM_FLIGHTPATH_DEFAULT_INTERPOLATION = DEFAULT_FLIGHTPATH_INTERPOLATION;

function TWM_GetFlightPathInterpolation()
    return TWMOption.FlightPathInterpolation or DEFAULT_FLIGHTPATH_INTERPOLATION;
end

-- Settings.lua's slider calls this on every value change.
function TWM_SetFlightPathInterpolation(extra)
    TWMOption.FlightPathInterpolation = extra;
    TWM_FlightPaths_Refresh();
end

-- (bigX, bigY) -> the world frame's own local anchor units. Big->Mini is
-- the usual conversion; Mini's Y needs negating because WoW's SetPoint
-- offsets treat +Y as up, while Mini's Y (like screen row/column) increases
-- downward -- see MiniToOffset's old per-tick version (Points.lua's
-- TWMP_SetOffset) for the same sign flip done the old way.
local function BigToWorldOffset(bigX, bigY)
    local mx, my = TWM_Big2Mini_Coord(bigX, bigY);
    return mx, -my;
end

local function DrawSegment(wf, idx, bigX1, bigY1, bigX2, bigY2, kind)
    local lx1, ly1 = BigToWorldOffset(bigX1, bigY1);
    local lx2, ly2 = BigToWorldOffset(bigX2, bigY2);
    local dx, dy = lx2 - lx1, ly2 - ly1;
    -- Only meant to skip a truly duplicate pair of points (e.g. adjacent
    -- identical coordinates in raw data) -- NOT a legitimately short
    -- segment. These units are Big/533.3333 (see BigToWorldOffset), so the
    -- old 0.0001 threshold was actually skipping anything under ~5.3 yards
    -- apart; harmless for raw undivided segments (routes are normally
    -- hundreds of yards long), but TWM_CatmullRomInterpolate (Spline.lua)
    -- can chop a short original segment into several pieces each well
    -- under that -- at high "Flight Path Curve Smoothing" values those
    -- pieces were silently dropped, leaving a visible gap where a short
    -- stretch of the path should be.
    if(dx*dx + dy*dy < 0.00000001) then return idx; end

    idx = idx + 1;
    local outline, line = AcquireLinePair(wf, idx, kind);

    -- No manual clipping needed here -- ViewFrame has SetClipsChildren(true)
    -- (Templates.xml's TWMFrameViewTemplate OnLoad), which also covers this
    -- nested world frame's own children, so a line stretching past the
    -- viewport's edges (e.g. to an off-screen flight master) is cut off at
    -- the GPU level automatically.
    -- Thickness is set by UpdateLineThickness (every tick, keyed off
    -- activeLineCount), not here -- see this file's header.
    outline:ClearAllPoints();
    outline:SetStartPoint("TOPLEFT", wf, lx1, ly1);
    outline:SetEndPoint("TOPLEFT", wf, lx2, ly2);
    outline:Show();

    line:ClearAllPoints();
    line:SetStartPoint("TOPLEFT", wf, lx1, ly1);
    line:SetEndPoint("TOPLEFT", wf, lx2, ly2);
    line:Show();

    return idx;
end

-- Draws the real curved TaxiPathNode spline (Twm_taxipathnodes, generated by
-- scripts/gen_poi_flightmasters.js) instead of a straight line, but only
-- while Shift is held -- TWM_FlightPaths_PollModifierKeys below keeps this in
-- sync even when nothing else about the route changed. Straight lines are
-- the default (both for "always show" and hover-preview) since a route can
-- expand into dozens of spline segments -- keeping every route curved all
-- the time multiplies how many Line children the shared world frame has,
-- and repositioning/rescaling that frame during a live pan/zoom costs the
-- client proportionally more the more children it has (see
-- .claude-docs/gotchas.md) -- noticeably laggy dragging with Shift held
-- during "always show", fine as an on-demand glance instead.
--
-- allowInterpolation additionally runs the raw spline through
-- TWM_CatmullRomInterpolate (Spline.lua, TWMOption.FlightPathInterpolation
-- slider) to smooth out the polyline -- only ever passed true for the
-- hover-preview branch below (a handful of routes at most), never for
-- "always show" (which can be hundreds of routes at once and would turn
-- the Shift-lag problem above from bad to worse).
--
-- `active`: a hop of the flight in progress -- always the real curved path (it is a handful of
-- hops at most), and in the flight's own color.
local function DrawRoute(wf, idx, fromID, toID, fromBigX, fromBigY, toBigX, toBigY, allowInterpolation, active)
    if(active or IsShiftKeyDown()) then
        local pathID = Twm_TaxiPathIDByPair and Twm_TaxiPathIDByPair[fromID .. "->" .. toID];
        local spline = pathID and Twm_taxipathnodes and Twm_taxipathnodes[pathID];
        if(spline and #spline >= 2) then
            if(allowInterpolation and TWM_GetFlightPathInterpolation() > 0) then
                spline = TWM_CatmullRomInterpolate(spline, TWM_GetFlightPathInterpolation());
            end
            for i = 1, #spline - 1 do
                idx = DrawSegment(wf, idx, spline[i][1], spline[i][2], spline[i+1][1], spline[i+1][2], active);
            end
            return idx;
        end
    end
    return DrawSegment(wf, idx, fromBigX, fromBigY, toBigX, toBigY, active);
end

-- The arrowhead at the end of a boat/zeppelin line: two short lines slanted back from its direction,
-- of a constant length on the screen (so it is drawn again when the zoom changes).
local TRANSPORT_ARROW_PX = 12;
local TRANSPORT_ARROW_ANGLE = math.rad(28);

local function DrawArrowHead(wf, idx, points, z)
    local last = #points;
    local px, py = points[last][1], points[last][2];
    -- the direction of the last stretch that is some yards long
    local qx, qy;
    for i = last - 1, 1, -1 do
        if((px - points[i][1]) ^ 2 + (py - points[i][2]) ^ 2 > 25) then
            qx, qy = points[i][1], points[i][2];
            break;
        end
    end
    if(not qx) then return idx; end

    -- (Big coordinates are Mini ones scaled the same on both axes: angles are kept.)
    local length = TRANSPORT_ARROW_PX / z * math.abs(TWM_Mini2Big_Coord(1, 0) - TWM_Mini2Big_Coord(0, 0));
    local dx, dy = qx - px, qy - py; -- back along the line
    local d = math.sqrt(dx * dx + dy * dy);
    dx, dy = dx / d * length, dy / d * length;
    local c, s = math.cos(TRANSPORT_ARROW_ANGLE), math.sin(TRANSPORT_ARROW_ANGLE);
    idx = DrawSegment(wf, idx, px, py, px + dx * c - dy * s, py + dx * s + dy * c, "transport");
    idx = DrawSegment(wf, idx, px, py, px + dx * c + dy * s, py - dx * s + dy * c, "transport");
    return idx;
end

----------------------------------------------------------------------
-- Active flight
--
-- While the player is on a taxi, the route being flown is drawn on the map whatever else is shown
-- (gold). The hooks and the way to get the route are the ones Leatrix Plus' "Show flight times" uses:
--   * hooksecurefunc("TakeTaxiNode", function(slot)): the flight map is still valid there. The
--     route to the destination slot is GetNumRoutes(slot) hops; hop i goes from
--     TaxiGetNodeSlot(slot, i, true) to TaxiGetNodeSlot(slot, i, false) (Blizzard's TaxiFrame draws
--     a route's lines the same way), so every stop of a multi-hop route is there to be had -- but
--     only at this moment, the slots mean nothing once the map has closed.
--   * UnitOnTaxi("player"): true once the flight has started, false once it is over.
-- A slot has no node ID to go with it; the node's name (TaxiNodeName, "Orgrimmar, Durotar", the
-- TaxiNodes.db2 name) is what finds it in Twm_TaxiNodeInfo. A hop whose ends are not both found
-- is left out. Each hop is a directed TaxiPath of its own, so it has its own spline.
----------------------------------------------------------------------

local activeFlight; -- {{fromID, toID}, ...} while on a taxi
local pendingFlight, pendingUntil; -- the route of a flight asked for, until it is seen to start

-- Several nodes can have one name: Everlook, Winterspring is a node of the Alliance (52) and another of
-- the Horde (53), each with its own paths. So a slot gives a list of candidate nodes, and the ones that
-- make the route are picked (BuildFlightRoute).
local nodeIDsByName;
local function NodeIDsByName(name)
    if(not nodeIDsByName) then
        nodeIDsByName = {};
        for id, info in pairs(Twm_TaxiNodeInfo) do
            if(info.name) then
                nodeIDsByName[info.name] = nodeIDsByName[info.name] or {};
                tinsert(nodeIDsByName[info.name], id);
            end
        end
        for _, ids in pairs(nodeIDsByName) do table.sort(ids); end
    end
    return nodeIDsByName[name];
end

-- Whether the player can fly from/to a node: a neutral one, or one of the player's own faction. (Not
-- TWM_IsFlightmasterVisible: that follows the "Show enemy faction Flight masters" option, and with it
-- on an enemy node would be as good as an own one -- Hyjal -> Everlook was drawn along the Alliance path
-- for a Horde player that way, the two Everlook nodes scoring the same and the lower ID winning.)
local function UsableNode(nodeID)
    local faction = Twm_TaxiNodeInfo[nodeID].faction;
    return faction == "Neutral" or faction == UnitFactionGroup("player");
end

-- The candidate nodes of a slot: the ones the player can use. (All of them if there is none, so that a
-- wrong faction in the data does not lose the hop.)
local function SlotNodeIDs(slot)
    local name = slot and TaxiNodeName(slot);
    local ids = name and NodeIDsByName(name);
    if(not ids) then return nil; end
    local usable = {};
    for _, id in ipairs(ids) do
        if(UsableNode(id)) then usable[#usable + 1] = id; end
    end
    return usable[1] and usable or ids;
end

-- How well a (from, to) pair of nodes fits a hop: only whether there is a TaxiPath between them (the hop
-- the game flies, with a spline of its own).
local function HopScore(fromID, toID)
    return Twm_TaxiPathIDByPair[fromID .. "->" .. toID] and 4 or 0;
end

-- The hops of the route to a destination slot, as pairs of node IDs. Both ends of a hop are slots and
-- the end of one hop is normally the start of the next, so the candidates are chosen for the whole route
-- at once (the best total of HopScore, plus 1 where a hop starts at the node the previous one ended at).
-- What the last BuildFlightRoute saw and picked, for /twm flight.
local debugLines = {};

function TWM_PrintFlightRouteDebug()
    if(#debugLines == 0) then print("TerrainWorldMap: no flight route seen yet (take a flight first)"); end
    for _, line in ipairs(debugLines) do print("TerrainWorldMap " .. line); end
end

local function BuildFlightRoute(destSlot)
    wipe(debugLines);
    local numHops = GetNumRoutes(destSlot);
    local pairsByHop = {}; -- hop -> {{fromID, toID, score, previousIndex}, ...}
    for hop = 1, numHops do
        local fromSlot, toSlot = TaxiGetNodeSlot(destSlot, hop, true), TaxiGetNodeSlot(destSlot, hop, false);
        local froms, tos = SlotNodeIDs(fromSlot), SlotNodeIDs(toSlot);
        debugLines[#debugLines + 1] = format("hop %d: \"%s\" -> \"%s\", candidates {%s} -> {%s}", hop,
            tostring(fromSlot and TaxiNodeName(fromSlot)), tostring(toSlot and TaxiNodeName(toSlot)),
            froms and table.concat(froms, ",") or "none", tos and table.concat(tos, ",") or "none");
        if(froms and tos) then
            local options = {};
            for _, fromID in ipairs(froms) do
                for _, toID in ipairs(tos) do
                    options[#options + 1] = {fromID, toID, HopScore(fromID, toID)};
                end
            end
            pairsByHop[#pairsByHop + 1] = options;
        end
    end

    -- best total ending in each option, hop by hop
    for hop, options in ipairs(pairsByHop) do
        for _, option in ipairs(options) do
            local best, bestIndex = 0, nil;
            if(hop > 1) then
                for index, previous in ipairs(pairsByHop[hop - 1]) do
                    local total = previous[5] + (previous[2] == option[1] and 1 or 0);
                    if(not bestIndex or total > best) then best, bestIndex = total, index; end
                end
            end
            option[5], option[4] = option[3] + best, bestIndex;
        end
    end

    local last = #pairsByHop;
    if(last == 0) then return nil; end
    local bestIndex;
    for index, option in ipairs(pairsByHop[last]) do
        if(not bestIndex or option[5] > pairsByHop[last][bestIndex][5]) then bestIndex = index; end
    end
    local hops = {};
    for hop = last, 1, -1 do
        local option = pairsByHop[hop][bestIndex];
        hops[hop] = {option[1], option[2]};
        bestIndex = option[4];
    end
    for hop, ids in ipairs(hops) do
        local from, to = Twm_TaxiNodeInfo[ids[1]], Twm_TaxiNodeInfo[ids[2]];
        debugLines[#debugLines + 1] = format("picked %d: %d (%s) -> %d (%s), path %s", hop,
            ids[1], from.faction, ids[2], to.faction, tostring(Twm_TaxiPathIDByPair[ids[1] .. "->" .. ids[2]]));
    end
    return hops;
end

local function SetActiveFlight(hops)
    if(activeFlight == hops) then return; end
    activeFlight = hops;
    TWM_FlightPaths_Refresh();
end

-- Squared distance from (px, py) to the segment (ax, ay)-(bx, by).
local function SegmentDistance2(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay;
    local len2 = dx * dx + dy * dy;
    local t = len2 > 0 and ((px - ax) * dx + (py - ay) * dy) / len2 or 0;
    t = math.max(0, math.min(1, t));
    local cx, cy = ax + t * dx, ay + t * dy;
    return (px - cx) ^ 2 + (py - cy) ^ 2;
end

-- Which hop of the flight in progress the player is on: the one whose path (the real spline, else the
-- straight line between its ends) the player's position is nearest to. In Big coordinates; nil when
-- the position is not known (not on a continent of ours).
local function CurrentHop()
    local continent, nx, ny = TWM_GetUnitContinentPosition("player");
    local area = continent and nx and Twm_mapareas[continent] and Twm_mapareas[continent][0];
    if(not area) then return nil; end
    local px, py = -nx * (area[1] - area[2]) + area[1], -ny * (area[3] - area[4]) + area[3];

    local best, bestDistance;
    for i, hop in ipairs(activeFlight) do
        local from, to = Twm_TaxiNodeInfo[hop[1]], Twm_TaxiNodeInfo[hop[2]];
        if(from and to and from.continent == continent) then
            local pathID = Twm_TaxiPathIDByPair[hop[1] .. "->" .. hop[2]];
            local spline = pathID and Twm_taxipathnodes and Twm_taxipathnodes[pathID];
            local distance;
            if(spline and #spline >= 2) then
                for k = 1, #spline - 1 do
                    local d = SegmentDistance2(px, py, spline[k][1], spline[k][2], spline[k + 1][1], spline[k + 1][2]);
                    if(not distance or d < distance) then distance = d; end
                end
            else
                distance = SegmentDistance2(px, py, from.x, from.y, to.x, to.y);
            end
            if(not bestDistance or distance < bestDistance) then best, bestDistance = i, distance; end
        end
    end
    return best;
end

-- "Request stop": the flight ends at the stop that ends the hop being flown, so the hops after it
-- are no longer drawn.
local function CutFlightAtNextStop()
    if(not activeFlight) then return; end
    local current = CurrentHop();
    if(not current or current >= #activeFlight) then return; end
    local hops = {};
    for i = 1, current do hops[i] = activeFlight[i]; end
    SetActiveFlight(hops);
end

-- Polls (4 times a second, only while a flight is asked for or in progress) whether the flight has
-- started and whether it is over.
local flightTracker = CreateFrame("Frame");
flightTracker:Hide();
local trackerElapsed = 0;
flightTracker:SetScript("OnUpdate", function(self, elapsed)
    trackerElapsed = trackerElapsed + elapsed;
    if(trackerElapsed < 0.25) then return; end
    trackerElapsed = 0;

    if(pendingFlight) then
        if(UnitOnTaxi("player")) then
            SetActiveFlight(pendingFlight);
            pendingFlight = nil;
        elseif(GetTime() > pendingUntil) then
            pendingFlight = nil; -- nothing took off (not enough gold, combat, ...)
        end
    elseif(activeFlight and not UnitOnTaxi("player")) then
        SetActiveFlight(nil);
    end
    if(not pendingFlight and not activeFlight) then self:Hide(); end
end);

if(TakeTaxiNode and TaxiNodeName and GetNumRoutes and TaxiGetNodeSlot) then
    hooksecurefunc("TakeTaxiNode", function(slot)
        local hops = BuildFlightRoute(slot);
        if(not hops) then return; end
        pendingFlight, pendingUntil = hops, GetTime() + 5;
        trackerElapsed = 0;
        flightTracker:Show();
    end);
end

if(TaxiRequestEarlyLanding) then
    hooksecurefunc("TaxiRequestEarlyLanding", CutFlightAtNextStop);
end

-- Last known Shift and Alt state; TWM_FlightPaths_PollModifierKeys (called every tick
-- from TWMFrameViewTemplate's OnUpdate, Templates.xml) forces a line
-- rebuild the instant Shift or Alt is pressed/released, instead of waiting for an
-- unrelated pan/zoom/hover event to happen to also refresh it. (Alt: the hover-
-- preview draws the routes arriving at the hovered flight master, not leaving it.)
local lastShiftDown, lastAltDown = false, false;

function TWM_FlightPaths_PollModifierKeys()
    local shift, alt = IsShiftKeyDown(), IsAltKeyDown();
    if(shift ~= lastShiftDown or alt ~= lastAltDown) then
        lastShiftDown, lastAltDown = shift, alt;
        TWM_FlightPaths_Refresh();
    end
end

-- Which flightmaster point (if any) is currently under the mouse -- set by
-- Points.lua's TWMFrameViewFrame_UpdatePointTooltip, read here.
TWM_HoveredTaxiNodeID = nil;

-- The TaxiPath ID of the boat/zeppelin route whose dock marker is under the mouse (set by
-- sets/transports.lua); its route is drawn in light blue while Shift is held.
TWM_HoveredTransportID = nil;

-- The "Show Current Flight" option (on by default: only an explicit false turns it off): whether the
-- route of the flight in progress is drawn (and has its tooltip).
function TWM_IsActiveFlightShown()
    return TWMOption.ShowActiveFlight ~= false;
end

-- Same rule sets/flightmasters.lua uses to decide whether to draw a
-- marker at all -- also applied here to every line endpoint, so a route
-- never gets drawn to a flight master that isn't itself shown (e.g. an
-- enemy-faction hub with "Show enemy faction Flight masters" off).
function TWM_IsFlightmasterVisible(faction)
    return faction == "Neutral" or faction == UnitFactionGroup("player") or TWMOption.ShowEnemyFlightmasters;
end

-- Captures every input that actually changes which lines should exist --
-- NOT pan/zoom (the world frame reposition below handles that for free).
-- Rebuilding the line set is the one part of this that's still O(n), so
-- it's skipped whenever nothing relevant has actually changed.
local lastSignature = {};

-- Called every time Points.lua redraws the point set (pan/zoom/force-update)
-- -- see the hook at the end of TWMPoints_Update. Cheap on every call
-- (just repositions/rescales the shared world frame); only rebuilds the
-- actual line set when `lastSignature` shows something relevant changed.
function TWM_FlightPaths_OnPointsUpdate(frame, x, y)
    local lm = frame:GetName();
    local viewframe = _G[lm.."ViewFrame"];
    local z = frame:GetZoom();
    local map = TWMOption.Frames[lm].Map;
    local wf = GetWorldFrame(viewframe);

    -- SetPoint offsets on a frame are interpreted in THAT FRAME'S OWN
    -- (already-scaled) coordinate space -- since wf:SetScale(z) is applied
    -- below^, passing -x*z/y*z here would double-apply the zoom factor and
    -- fling wf thousands of pixels off-screen (confirmed: that's exactly
    -- what happened -- lines invisible in every mode, not a layering bug).
    -- Passing the raw, unscaled -x/y lets wf's own scale do that
    -- multiplication for us, matching how each line's own local offset
    -- (BigToWorldOffset) is likewise expressed in pre-scale units.
    wf:SetScale(z);
    wf:ClearAllPoints();
    wf:SetPoint("TOPLEFT", viewframe, "TOPLEFT", -x, y);
    if(z ~= lastZoom) then
        lastZoom = z;
        UpdateLineThickness(z);
    end

    -- Compared field by field, not as a concatenated string: this runs on every
    -- pan tick and the string was garbage each time.
    local shift = IsShiftKeyDown() and true or false; -- straight vs. curved (DrawRoute)
    local alt = IsAltKeyDown() and true or false; -- hover-preview: arriving routes instead of leaving ones
    local showActive = TWM_IsActiveFlightShown(); -- the flight in progress: the "Show Current Flight" option
    local sig = lastSignature;
    if(sig.map == map and sig.showPaths == TWMOption.ShowFlightPaths
            and sig.showEnemy == TWMOption.ShowEnemyFlightmasters
            and sig.hovered == TWM_HoveredTaxiNodeID and sig.shift == shift and sig.alt == alt
            and sig.flight == activeFlight and sig.showActive == showActive and sig.transport == TWM_HoveredTransportID
            and sig.transportZoom == (TWM_HoveredTransportID and z or nil) -- the arrowhead's size
            and sig.interpolation == TWMOption.FlightPathInterpolation) then -- hover-only smoothing (DrawRoute)
        return;
    end
    sig.map, sig.showPaths, sig.showEnemy = map, TWMOption.ShowFlightPaths, TWMOption.ShowEnemyFlightmasters;
    sig.hovered, sig.shift, sig.alt, sig.interpolation = TWM_HoveredTaxiNodeID, shift, alt, TWMOption.FlightPathInterpolation;
    sig.flight, sig.showActive = activeFlight, showActive;
    sig.transport = TWM_HoveredTransportID;
    sig.transportZoom = TWM_HoveredTransportID and z or nil;

    local idx = 0;

    if(TWMOption.ShowFlightPaths) then
        local routes = Twm_TaxiRoutesByContinent[map];
        if(routes) then
            for _, r in ipairs(routes) do
                local fromInfo, toInfo = Twm_TaxiNodeInfo[r[5]], Twm_TaxiNodeInfo[r[6]];
                if(fromInfo and toInfo and TWM_IsFlightmasterVisible(fromInfo.faction) and TWM_IsFlightmasterVisible(toInfo.faction)) then
                    idx = DrawRoute(wf, idx, r[5], r[6], r[1], r[2], r[3], r[4], false);
                end
            end
        end
    elseif(TWM_HoveredTaxiNodeID) then
        local hovered = Twm_TaxiNodeInfo[TWM_HoveredTaxiNodeID];
        -- With Alt held: the routes that arrive at the hovered flight master (a path FROM the other
        -- one TO it, drawn -- curved too, with Shift -- as that path, not as the reverse one);
        -- otherwise every neighbor, drawn leaving it.
        local others = (alt and Twm_TaxiIncoming or Twm_TaxiNeighbors)[TWM_HoveredTaxiNodeID];
        -- The hovered marker is, by definition, already visible (you can't
        -- hover a marker that isn't shown) -- only each neighbor's own
        -- faction needs checking here.
        if(hovered and others and hovered.continent == map) then
            for _, otherID in ipairs(others) do
                local other = Twm_TaxiNodeInfo[otherID];
                if(other and other.continent == map and TWM_IsFlightmasterVisible(other.faction)) then
                    if(alt) then
                        idx = DrawRoute(wf, idx, otherID, TWM_HoveredTaxiNodeID, other.x, other.y, hovered.x, hovered.y, true);
                    else
                        idx = DrawRoute(wf, idx, TWM_HoveredTaxiNodeID, otherID, hovered.x, hovered.y, other.x, other.y, true);
                    end
                end
            end
        end
    end

    -- The route of the hovered boat/zeppelin dock, only while Shift is held: the pieces of it that are
    -- on this map (the real path, smoothed like the hover-preview flights).
    local transport = shift and TWM_HoveredTransportID and Twm_TransportRoutes[TWM_HoveredTransportID];
    if(transport) then
        local extra = TWM_GetFlightPathInterpolation();
        for _, segment in ipairs(transport.segments) do
            if(segment.continent == map) then
                local points = segment.points;
                if(extra > 0 and #points >= 2) then
                    points = TWM_CatmullRomInterpolate(points, extra);
                end
                for i = 1, #points - 1 do
                    idx = DrawSegment(wf, idx, points[i][1], points[i][2], points[i + 1][1], points[i + 1][2], "transport");
                end
                if(#points >= 2) then idx = DrawArrowHead(wf, idx, points, z); end
            end
        end
    end

    -- The flight in progress, whatever else is drawn: each hop that is on this map.
    if(activeFlight and showActive) then
        for _, hop in ipairs(activeFlight) do
            local from, to = Twm_TaxiNodeInfo[hop[1]], Twm_TaxiNodeInfo[hop[2]];
            if(from and to and from.continent == map and to.continent == map) then
                idx = DrawRoute(wf, idx, hop[1], hop[2], from.x, from.y, to.x, to.y, true, true);
            end
        end
    end

    activeLineCount = idx;
    ReleaseLinesFrom(idx + 1);
    UpdateLineThickness(z);
end

-- Redraws just the flight-path lines (e.g. right after a hover starts/stops)
-- without forcing a full point-set recompute, using whatever view
-- TWMPoints_Update last ran with (see TWMPoints_GetCurrentView, Points.lua).
function TWM_FlightPaths_Refresh()
    local frame, x, y = TWMPoints_GetCurrentView();
    if(frame and x) then
        TWM_FlightPaths_OnPointsUpdate(frame, x, y);
    end
end

----------------------------------------------------------------------
-- Tooltip of the flight in progress
--
-- A Line is a region, it has no mouse events: the view's OnUpdate asks every tick whether the cursor is
-- within ROUTE_HOVER_PX (screen pixels) of the gold route (TWM_FlightPaths_UpdateRouteTooltip), and
-- then the Blizzard GameTooltip, at the place the "Tooltip position" option says (Points.lua), lists
-- the stops of the route in order.
----------------------------------------------------------------------

local ROUTE_HOVER_PX = 8;
local routeTipOwner, routeTipFlight;

local function HideRouteTooltip()
    if(routeTipOwner) then
        if(GameTooltip:IsOwned(routeTipOwner)) then GameTooltip:Hide(); end
        routeTipOwner, routeTipFlight = nil, nil;
    end
end

-- Whether the Big point (bx, by) is within sqrt(limit2) Big units of a hop of the flight in progress
-- that is on `map` (the hop's real path, else the straight line between its ends, like CurrentHop).
local function OverActiveRoute(map, bx, by, limit2)
    for _, hop in ipairs(activeFlight) do
        local from, to = Twm_TaxiNodeInfo[hop[1]], Twm_TaxiNodeInfo[hop[2]];
        if(from and to and from.continent == map and to.continent == map) then
            local pathID = Twm_TaxiPathIDByPair[hop[1] .. "->" .. hop[2]];
            local spline = pathID and Twm_taxipathnodes and Twm_taxipathnodes[pathID];
            if(spline and #spline >= 2) then
                for k = 1, #spline - 1 do
                    if(SegmentDistance2(bx, by, spline[k][1], spline[k][2], spline[k + 1][1], spline[k + 1][2]) <= limit2) then
                        return true;
                    end
                end
            elseif(SegmentDistance2(bx, by, from.x, from.y, to.x, to.y) <= limit2) then
                return true;
            end
        end
    end
    return false;
end

-- The names of the stops of the flight in progress, in order: where it starts, the stops on the way,
-- where it ends (a hop starts where the previous one ended). Also, for each hop, the index of the
-- stop it starts at and of the stop it ends at.
local function RouteStops()
    local names, hopStart, hopEnd = {}, {}, {};
    for i, hop in ipairs(activeFlight) do
        if(i == 1 or hop[1] ~= activeFlight[i - 1][2]) then
            local from = Twm_TaxiNodeInfo[hop[1]];
            names[#names + 1] = from and from.name or "?";
        end
        hopStart[i] = #names;
        local to = Twm_TaxiNodeInfo[hop[2]];
        names[#names + 1] = to and to.name or "?";
        hopEnd[i] = #names;
    end
    return names, hopStart, hopEnd;
end

local routeTipHop; -- the hop the player was on when the tooltip was made
local routeTipMarked; -- whether the tooltip singles out a stop (a route of more than two points)

-- The tooltip: the stops in order, gold. With stops on the way (more than the start and the end), the
-- one the flight is heading for is put between "> " and " <"; a route of two points has none singled out.
local function ShowRouteTooltip(view)
    routeTipOwner, routeTipFlight = view, activeFlight;
    TWM_SetTooltipOwner(view);
    GameTooltip:SetText(TWM_FLIGHT_ROUTE, 1, 1, 1);

    local names, _, hopEnd = RouteStops();
    local nextStop;
    routeTipHop = nil;
    routeTipMarked = #names > 2;
    if(routeTipMarked) then
        routeTipHop = CurrentHop();
        nextStop = routeTipHop and hopEnd[routeTipHop];
    end
    for i, name in ipairs(names) do
        if(i == nextStop) then
            GameTooltip:AddLine(i .. ". > " .. name .. " <", 1, 0.82, 0);
        else
            GameTooltip:AddLine(i .. ". " .. name, 1, 0.82, 0);
        end
    end
    GameTooltip:Show();
end

local routeTipChecked = 0;

-- From the view's OnUpdate (Templates.xml).
function TWM_FlightPaths_UpdateRouteTooltip(view)
    local frame = view:GetParent();
    -- Not over a marker (it has its own tooltip), not while Shift shows the area's (AreaMap.lua), nor
    -- over the header and footer (their buttons have theirs).
    if(not activeFlight or not TWM_IsActiveFlightShown() or not frame.opt or view.dragme or view.inpoint or IsShiftKeyDown() or not view:IsMouseOver()
            or _G[frame:GetName() .. "Header"]:IsMouseOver() or _G[frame:GetName() .. "Footer"]:IsMouseOver()) then
        HideRouteTooltip();
        return;
    end

    local bx, by = TWM_CursorBigCoords(view);
    local bigPerPixel = math.abs(TWM_Mini2Big_Coord(1, 0) - TWM_Mini2Big_Coord(0, 0)) / frame:GetZoom();
    local limit = ROUTE_HOVER_PX * bigPerPixel;
    if(not OverActiveRoute(frame.opt.Map, bx, by, limit * limit)) then
        HideRouteTooltip();
        return;
    end

    if(routeTipOwner == view and routeTipFlight == activeFlight and GameTooltip:IsOwned(view) and GameTooltip:IsShown()) then
        TWM_PlaceTooltip(view); -- follows the cursor
        -- the marks move on as the flight goes: looked at twice a second
        local now = GetTime();
        if(routeTipMarked and now - routeTipChecked >= 0.5) then
            routeTipChecked = now;
            if(CurrentHop() ~= routeTipHop) then ShowRouteTooltip(view); end
        end
        return;
    end
    routeTipChecked = GetTime();
    ShowRouteTooltip(view);
end
