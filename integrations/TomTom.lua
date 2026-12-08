-- TomTom integration: the TomTom waypoints are shown on the browser map and work as they do on
-- the World Map: a right click on one opens TomTom's own menu, and TomTom's modifier (Alt by
-- default) with a right click on the map creates a waypoint. Only waypoints on a zone or
-- continent map of ours are shown (not those inside an instance).
--
-- TomTom's pins are private, so what it has on them is followed through hooks of its public
-- methods (its README names them as the hook points) and the waypoints themselves are its uids:
-- {uiMapID, x, y, title = ..., ...} (README "Waypoint").

local set = {name = "tomtom"};

-- uid -> {world = the waypoint asks for a world map pin, hidden = TomTom hid it, callbacks = its
-- world map callbacks}: the waypoints TomTom has active.
local active = {};

local function TomTomAvailable()
    return type(TomTom) == "table" and type(TomTom.AddWaypoint) == "function";
end

local function Enabled()
    return TomTomAvailable() and TWMOption ~= nil and TWMOption.TomTomWaypoints ~= false;
end

local function WorldMapSettings()
    return TomTom.db and TomTom.db.profile and TomTom.db.profile.worldmap;
end

-- The points of the window are made again, once for any number of changes in a row; a window
-- that is closed does it when it opens.
local refreshQueued, refreshDue;

local function Refresh()
    refreshQueued = false;
    if(not TWMFrame) then return; end
    if(TWMFrame:IsShown()) then
        TWMPoints_ForceUpdate(TWMFrame);
    else
        refreshDue = true;
    end
end

function TWM_TomTom_Refresh()
    if(refreshQueued) then return; end
    refreshQueued = true;
    C_Timer.After(0, Refresh);
end

--
-- The waypoint markers
--

-- TomTom's text for `key` (it falls back to the key itself).
local function TomTomText(key)
    return TomTom.L and TomTom.L[key] or key;
end

local function DotTexture()
    local settings = WorldMapSettings();
    return TomTom.waypointThemeRegistry:GetThemeDotTexture(settings and settings.theme);
end

-- Same as TomTom's world map pin: the waypoint's own icon, else the theme's dot.
local function ApplyIcon(point, uid, size)
    local icon = point.Icon;
    icon:Show();
    icon:SetSize(size, size);
    if(uid.worldmap_displayID and SetPortraitTextureFromCreatureDisplayID) then
        SetPortraitTextureFromCreatureDisplayID(icon, uid.worldmap_displayID);
    else
        icon:SetTexture(uid.worldmap_icon or DotTexture());
        icon:SetTexCoord(0, 1, 0, 1);
    end
    icon:SetVertexColor(1, 1, 1, 1);
end

function set.getpoints(name, map)
    if(not Enabled()) then return; end

    local settings = WorldMapSettings();
    for uid, state in pairs(active) do
        if(state.world and not state.hidden) then
            local continent, bx, by = TWM_UiMapPositionToBig(uid[1], uid[2], uid[3], true);
            if(continent == map) then
                local x, y = TWM_Big2Mini_Coord(bx, by);
                TWMPoints_AddPoint(nil, "tomtom", uid.title or TomTomText("Unknown waypoint"), x, y,
                    {fixedsize = uid.worldmap_icon_size or (settings and settings.default_iconsize) or 16}, uid);
            end
        end
    end
end

function set.setuppoint(point, env, dat)
    local size = TWM_GetIconSize(env.current_lm, dat.options.fixedsize);

    point:Show();
    point:SetSize(size, size);
    point:SetOffset(dat.x, dat.y);
    point.Foreground:SetText("");

    -- above the flight masters (+8), which are above every other marker
    point:SetFrameLevel(point:GetParent():GetFrameLevel() + 9 + TWM_WMO_FRAME_BAND);

    ApplyIcon(point, dat.userdat, size);
end

-- A right click opens TomTom's menu, as on its own pin (the left button does nothing there).
function set.onrightclick(dat, frame, point)
    local state = active[dat.userdat];
    local callbacks = state and state.callbacks;
    if(callbacks and callbacks.onclick) then
        xpcall(callbacks.onclick, geterrorhandler(), "onclick", dat.userdat, point, "RightButton");
    end
end

-- The color of a tooltip line that gives none (a GameTooltip's default).
local TOOLTIP_GOLD = {1, 0.82, 0};

local function ColorText(text, color)
    return string.format("|cff%02x%02x%02x%s|r",
        math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5), math.floor(color[3] * 255 + 0.5), text);
end

local ignoreCall = function() end;

-- The lines of TomTom's own tooltip for a waypoint, with their colors as escapes. Its
-- `tooltip_show` callback writes them into the tooltip it is given, so the text and its order
-- are TomTom's (and those of another addon's callback); nil when it shows none (TomTom's
-- "mouseover tooltips" setting is off).
local function TooltipLines(uid)
    local state = active[uid];
    local callbacks = state and state.callbacks;
    if(not (callbacks and callbacks.tooltip_show)) then return nil; end

    local lines = {};
    local function Add(text, r, g, b)
        if(text == nil) then return; end
        lines[#lines + 1] = ColorText(tostring(text), {r or TOOLTIP_GOLD[1], g or TOOLTIP_GOLD[2], b or TOOLTIP_GOLD[3]});
    end

    -- the tooltip methods TomTom's callbacks use; any other call is ignored
    local tooltip = setmetatable({}, {__index = function() return ignoreCall; end});
    function tooltip.SetText(_, text, r, g, b)
        wipe(lines);
        Add(text, r, g, b);
    end
    function tooltip.AddLine(_, text, r, g, b)
        Add(text, r, g, b);
    end

    local dist = TomTom.GetDistanceToWaypoint and TomTom:GetDistanceToWaypoint(uid);
    local ok, result = xpcall(callbacks.tooltip_show, geterrorhandler(), "tooltip_show", tooltip, uid, dist);
    if(not ok or result == false or #lines == 0) then return nil; end
    return lines;
end

-- The title is the legend row; the other lines (distance, zone and position, who made it) are
-- the hint rows under it (see TWMPoints_UpdateTooltip).
function set.setuplegend(point, env, dat)
    local lines = TooltipLines(dat.userdat);
    point:Show();
    ApplyIcon(point, dat.userdat, 16);
    point.Text:SetText(lines and lines[1] or ColorText(dat.name, TOOLTIP_GOLD));
    point.Text:Show();
end

function set.legendhint(dat)
    local lines = TooltipLines(dat.userdat);
    if(not lines or #lines < 2) then return nil; end
    return {unpack(lines, 2)};
end

TWMPoints_RegisterSet(set);

--
-- Creating a waypoint: TomTom's modifier + right click on the map
--

-- TomTom's own rule: exactly the modifiers of the setting ("A", "C", "S", "AC", ...).
local function ModifierMatches(modifier)
    if(type(modifier) ~= "string" or not modifier:match("^A?C?S?$") or modifier == "") then return false; end
    return IsAltKeyDown() == (modifier:find("A", 1, true) ~= nil)
        and IsControlKeyDown() == (modifier:find("C", 1, true) ~= nil)
        and IsShiftKeyDown() == (modifier:find("S", 1, true) ~= nil);
end

local function AddWaypointAtCursor(view)
    local settings = Enabled() and WorldMapSettings();
    if(not (settings and settings.clickcreate and ModifierMatches(settings.create_modifier))) then return; end

    local bx, by = TWM_CursorBigCoords(view);
    local uiMapID, x, y = TWM_BigToUiMapPosition(view:GetParent().opt.Map, bx, by);
    if(not uiMapID) then return; end

    TomTom:AddWaypoint(uiMapID, x, y, {title = TomTomText("TomTom waypoint"), from = "TomTom/wm"});
end

local rightDownX, rightDownY;

local function HookViewFrame()
    local view = TWMFrameViewFrame;
    view:HookScript("OnMouseDown", function(self, button)
        if(button == "RightButton") then
            rightDownX, rightDownY = GetCursorPosition();
        end
    end);
    -- a right click that did not move (a drag of the map is not one)
    view:HookScript("OnMouseUp", function(self, button)
        local dx, dy = rightDownX, rightDownY;
        rightDownX, rightDownY = nil, nil;
        if(button ~= "RightButton" or not dx) then return; end

        local x, y = GetCursorPosition();
        if(math.abs(x - dx) > TWM_CLICK_MAX_MOVE or math.abs(y - dy) > TWM_CLICK_MAX_MOVE) then return; end
        AddWaypointAtCursor(self);
    end);
end

--
-- Following TomTom
--

local function Changed()
    if(Enabled()) then TWM_TomTom_Refresh(); end
end

local function HookTomTom()
    hooksecurefunc(TomTom, "SetWaypoint", function(_, uid, callbacks, _, world)
        active[uid] = {world = not not world, callbacks = callbacks and callbacks.world};
        Changed();
    end);
    hooksecurefunc(TomTom, "ClearWaypoint", function(_, uid)
        active[uid] = nil;
        Changed();
    end);
    -- the pins stay hidden until ShowWaypoint
    hooksecurefunc(TomTom, "HideWaypoint", function(_, uid, _, worldmap)
        local state = active[uid];
        if(state and worldmap) then
            state.hidden = true;
            Changed();
        end
    end);
    hooksecurefunc(TomTom, "ShowWaypoint", function(_, uid)
        local state = active[uid];
        if(state) then
            state.hidden = nil;
            Changed();
        end
    end);

    -- A change of the icon theme or size in TomTom's settings has no public event, so its own
    -- message is used (guarded: without it the icons change at the next layout).
    if(type(TomTom.RegisterMessage) == "function") then
        TomTom:RegisterMessage("TOMTOM_SETTING_CHANGED", function(_, namespace, key)
            if(namespace == "worldmap" and (key == "theme" or key == "default_iconsize")) then
                Changed();
            end
        end);
    end

    -- the waypoints that were set before the hooks
    for _, entries in pairs(TomTom.waypoints or {}) do
        for _, uid in pairs(entries) do
            if(not active[uid]) then
                active[uid] = {world = uid.world ~= false, callbacks = uid.callbacks and uid.callbacks.world};
            end
        end
    end
end

-- Hooks go in at PLAYER_LOGIN: every addon has run its files by then, and TomTom sets its
-- saved waypoints at its own PLAYER_LOGIN.
local loginFrame = CreateFrame("Frame");
loginFrame:RegisterEvent("PLAYER_LOGIN");
loginFrame:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents();
    if(not TomTomAvailable()) then return; end

    HookTomTom();
    HookViewFrame();
    TWMFrame:HookScript("OnShow", function()
        if(refreshDue) then
            refreshDue = false;
            TWMPoints_ForceUpdate(TWMFrame);
        end
    end);
    TWM_TomTom_Refresh();
end);
