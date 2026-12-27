
local set = {name="players", internal = {}};
local eventframe;
local unitlocations = {};

-- The name to show for a unit. In WoW: Forever (Twm_UnitSurnames, Data_Forever/mapdata_poi.lua)
-- a character has a surname and UnitName returns it as the second value (name, surname) -- in
-- the other flavors that value is the realm, which is not shown --, so the name is put
-- together the way the game's own UI does it (NameUtil.FormatUnitNameForDisplay).
local function UnitDisplayName(unit)
    local name, surname = UnitName(unit);
    if(Twm_UnitSurnames and name and surname and surname ~= "") then
        if(NameUtil and NameUtil.FormatUnitNameForDisplay) then
            return NameUtil.FormatUnitNameForDisplay(unit);
        end
        return name .. " " .. surname;
    end
    return name;
end

-- The icons the game's own World Map draws for a unit (GroupMembersDataProvider.lua and
-- UnitPositionFrameTemplates.lua of its UI): the texture (an atlas where `atlas` is set), the size in
-- pixels -- drawn as is, not scaled by the Icon size option --, and whether it is colored by the unit's
-- class. These are the Classic clients'; WoW: Forever's are Twm_UnitIcons (Data_Forever/mapdata_poi.lua).
local DEFAULT_UNIT_ICONS = {
    -- the game's own map draws the arrow at 16; it is 27 here, as in WoW: Forever, where it looked right
    player = {texture = "Interface\\WorldMap\\WorldMapArrow", size = 27},
    party = {texture = "Interface\\WorldMap\\WorldMapPartyIcon", size = 16},
    raid = {texture = "Interface\\WorldMap\\WorldMapPartyIcon", size = 16},
};

local unitclasses = {};
local unitoptions = {}; -- unit -> the options table of its point (fixedsize is changed, SetRaidUnitStyle)
local unitstyles = {}; -- unit -> "party" or "raid": the style a raid unit is drawn in at present
local playerfacing;
local positiontime = 0;
local PLAYER_POSITION_INTERVAL = 1/30; -- same as TWM_FOLLOW_INTERVAL (TerrainWorldMap.lua)
local playermoving = false; -- the character was moving at the last of those updates

-- Whether the character is moving (on foot, mounted, flying, in a vehicle). A speed the game hides counts as
-- moving. (Also used by the coordinates in the footer, TWMFrameTemplate:UpdateCoords.)
function TWM_IsPlayerMoving()
    local speed = GetUnitSpeed("player");
    if(not speed) then return false; end
    if(issecretvalue and issecretvalue(speed)) then return true; end
    return speed > 0;
end

local function UnitIcon(unit)
    return (Twm_UnitIcons or DEFAULT_UNIT_ICONS)[unit:match("^%a+")];
end

local addpoint = function(name, unit)
    local icon = UnitIcon(unit);
    local options = {fixedsize = icon.size, smooth = unit == "player"};
    unitoptions[unit] = options;
    unitstyles[unit] = nil;
    TWMPoints_AddMobilePoint(nil, name, unit, options, nil);

    TWMPoints_SetupMobilePointF(nil, name, unit, "Icon", icon.atlas and "SetAtlas" or "SetTexture", icon.texture);
    TWMPoints_SetupMobilePointF(nil, name, unit, "Icon","SetVertexColor",1,1,1,1);
    TWMPoints_SetupMobilePointF(nil, name, unit, "Icon","Show");
    unitclasses[unit] = nil;

    -- the player's arrow is made already turned the way the character faces
    if(unit == "player") then
        playerfacing = GetPlayerFacing();
        if(playerfacing) then
            TWMPoints_SetupMobilePointF(nil, name, unit, "Icon","SetRotation", playerfacing);
        end
    end
end

-- Colors the unit's icon by its class, where the game's own icon for it is.
local function SetUnitIconColor(unit)
    local class = select(2, UnitClass(unit));
    if(unitclasses[unit] == class) then return; end
    unitclasses[unit] = class;

    local color = UnitIcon(unit).classColor and class and RAID_CLASS_COLORS[class];
    if(color) then
        TWMPoints_SetupMobilePoint("players", unit, "Icon","SetVertexColor", color.r, color.g, color.b, 1);
    else
        TWMPoints_SetupMobilePoint("players", unit, "Icon","SetVertexColor", 1, 1, 1, 1);
    end
end

-- In a raid the game draws a member of the player's own subgroup in the party style (the party size
-- and, where the data has it, a dot in the middle: `inRaid` of Twm_UnitIcons.party) and the others in
-- the raid style (UnitPositionFrameMixin: UnitInSubgroup). In a battleground raid the subgroup is the
-- player's own party (LE_PARTY_CATEGORY_HOME).
local function RaidUnitStyle(unit)
    local homeParty = LE_PARTY_CATEGORY_HOME;
    local category = homeParty and C_PvP and C_PvP.IsActiveBattlefield and C_PvP.IsActiveBattlefield()
        and IsInRaid() and IsInGroup(homeParty) and homeParty or nil;
    local inSubgroup = UnitInSubgroup and IsInRaid() and UnitInSubgroup(unit, category);
    if(issecretvalue and issecretvalue(inSubgroup)) then return "raid"; end
    return inSubgroup and "party" or "raid";
end

local function SetRaidUnitStyle(unit)
    local party = Twm_UnitIcons and Twm_UnitIcons.party;
    local partyTexture = party and party.inRaid;
    if(not partyTexture or not UnitInSubgroup or string.sub(unit, 1, 4) ~= "raid") then return; end
    if(C_Texture and C_Texture.GetAtlasInfo and not C_Texture.GetAtlasInfo(partyTexture)) then return; end

    local style = RaidUnitStyle(unit);
    if(unitstyles[unit] == style) then return; end
    unitstyles[unit] = style;

    local icon = Twm_UnitIcons[style];
    unitoptions[unit].fixedsize = icon.size;
    TWMPoints_SetupMobilePoint("players", unit, "Icon", "SetAtlas", style == "party" and partyTexture or icon.texture);
end

-- The player's arrow points the way the character faces.
local function SetPlayerRotation()
    local facing = GetPlayerFacing();
    if(not facing or facing == playerfacing) then return; end
    playerfacing = facing;
    TWMPoints_SetupMobilePoint("players", "player", "Icon","SetRotation", facing);
end

--
-- Battlegrounds where the game gives Lua no positions (Alterac Valley): the units are drawn by the
-- client itself, on a UnitPositionFrame of ours stretched over the map's box (not protected; only
-- unit tokens go in, no positions come out, so there is no "Goto Player" there).
--

local engineFrame;
local engineOn = false;
local engineDirty = false; -- the group changed: the frame has to be filled again
local engineHover = {}; -- unit -> a frame of ours that stands for it in the markers' tooltip
local engineElapsed, engineTooltipElapsed = 0, 0;
local engineX, engineY, engineWidth, engineHeight; -- as last placed

-- The "Show players on battlegrounds" option: off, nobody is drawn on a battleground's map.
local function ShownOnMap(map)
    return TWMOption.ShowBattlegroundPlayers ~= false
        or not (Twm_BattlegroundMapID and Twm_BattlegroundMapID[map]);
end

-- nil for a value the game hides from addons
local function Plain(value)
    if(issecretvalue and issecretvalue(value)) then return nil; end
    return value;
end

-- The battleground the window shows, if the units on it have to be drawn by the client.
local function EngineMap(frame)
    local map = frame.opt and frame.opt.Map;
    if(not (map and Twm_BattlegroundMapID and Twm_BattlegroundMapID[map])) then return nil; end
    local cfg = TWMOption.Frames[frame:GetName()].PointCfg;
    if((cfg and cfg[set.name]) or not ShownOnMap(map)) then return nil; end
    local unitMap, x = TWM_GetUnitContinentPosition("player");
    if(unitMap ~= map or x) then return nil; end
    return map;
end

local function AddEngineUnit(unit, icon, texture, sublayer, showFacing)
    local r, g, b = 1, 1, 1;
    if(icon.classColor) then
        local class = Plain(select(2, UnitClass(unit)));
        local color = class and RAID_CLASS_COLORS[class];
        if(color) then r, g, b = color.r, color.g, color.b; end
    end
    engineFrame:AddUnit(unit, texture, icon.size, icon.size, r, g, b, 1, sublayer, showFacing);
end

local function FillEngineUnits()
    local icons = Twm_UnitIcons or DEFAULT_UNIT_ICONS;
    engineFrame:ClearUnits();
    AddEngineUnit("player", icons.player, icons.player.texture, 7, true);

    local raid = IsInRaid();
    local base = raid and "raid" or "party";
    for h = 1, (raid and 40 or 4) do
        local unit = base..h;
        if(UnitExists(unit) and not Plain(UnitIsUnit(unit, "player"))) then
            local style = raid and RaidUnitStyle(unit) or "party";
            local icon = icons[style];
            local texture = raid and style == "party" and icon.inRaid or icon.texture;
            AddEngineUnit(unit, icon, texture, 6, false);
        end
    end
    engineFrame:FinalizeUnits();
end

-- The frame covers the map's box, wherever the view has it. True when it was moved or resized: the
-- client places the units when the frame is filled, so it has to be filled again then.
local function PlaceEngineFrame(frame, view)
    local box = Twm_mapareas[frame.opt.Map][0];
    local left, top = TWM_Big2Mini_Coord(box[1], box[3]);
    local right, bottom = TWM_Big2Mini_Coord(box[2], box[4]);
    local zoom = frame:GetZoom();
    local x = (left - (frame.viewX or frame.opt.Location[1])) * zoom;
    local y = ((frame.viewY or frame.opt.Location[2]) - top) * zoom;
    local width, height = (right - left) * zoom, (bottom - top) * zoom;
    if(x == engineX and y == engineY and width == engineWidth and height == engineHeight) then return false; end
    engineX, engineY, engineWidth, engineHeight = x, y, width, height;
    engineFrame:SetSize(width, height);
    engineFrame:ClearAllPoints();
    engineFrame:SetPoint("TOPLEFT", view, "TOPLEFT", x, y);
    return true;
end

-- From TWMFrameTemplate:SetLocation: the units move in the same frame as the tiles (a smooth zoom,
-- a drag).
function TWM_EngineUnits_OnMove(frame)
    if(not engineOn or engineFrame.map ~= frame.opt.Map) then return; end
    local view = _G[frame:GetName().."ViewFrame"];
    if(PlaceEngineFrame(frame, view)) then FillEngineUnits(); end
end

-- The units under the cursor are rows of the markers' own tooltip (Points.lua), so they look like
-- the player markers elsewhere and share it with any marker there. `units`: a set, nil for none.
local function SetEngineHover(frame, units)
    local tooltip = _G[frame.hoverTooltip];
    for unit, proxy in pairs(engineHover) do
        if(proxy.intooltip and not (units and units[unit])) then
            TWMPoints_UpdateTooltip(frame, tooltip, proxy, "remove");
        end
    end
    for unit in pairs(units or {}) do
        local proxy = engineHover[unit];
        if(not proxy) then
            proxy = CreateFrame("Frame", nil, engineFrame);
            proxy.dat = {setname = set.name, name = unit};
            engineHover[unit] = proxy;
        end
        if(not proxy.intooltip) then
            TWMPoints_UpdateTooltip(frame, tooltip, proxy, "add");
        end
    end
end

local function UpdateEngineHover(frame, view)
    local units = {};
    if(view:IsMouseOver() and not view.dragme
            and not _G[frame:GetName().."Header"]:IsMouseOver() and not _G[frame:GetName().."Footer"]:IsMouseOver()) then
        for _, unit in ipairs({engineFrame:GetMouseOverUnits()}) do
            if(Plain(UnitName(unit))) then units[unit] = true; end
        end
    end
    SetEngineHover(frame, units);
end

-- Every frame while the window is shown.
local function UpdateEngineUnits(frame, elapsed)
    local view = _G[frame:GetName().."ViewFrame"];

    engineElapsed = engineElapsed + elapsed;
    if(engineElapsed >= 0.5 or (engineOn and engineFrame.map ~= frame.opt.Map)) then
        engineElapsed = 0;
        local map = EngineMap(frame);
        if(map and not (engineOn and engineFrame.map == map)) then
            if(not engineFrame) then
                engineFrame = CreateFrame("UnitPositionFrame", nil, view);
                engineFrame:SetFrameLevel(view:GetFrameLevel() + 9 + TWM_WMO_FRAME_BAND);
            end
            engineFrame.map = map;
            engineFrame:SetUiMapID(Twm_BattlegroundMapID[map]);
            engineFrame:Show();
            engineOn, engineDirty = true, true;
        elseif(not map and engineOn) then
            SetEngineHover(frame, nil);
            engineFrame:Hide();
            engineOn = false;
        end
    end
    if(not engineOn) then return; end

    if(PlaceEngineFrame(frame, view) or engineDirty) then
        engineDirty = false;
        -- the unit tokens may stand for other players now: the tooltip is made again
        SetEngineHover(frame, nil);
        FillEngineUnits();
    end

    engineTooltipElapsed = engineTooltipElapsed + elapsed;
    if(engineTooltipElapsed >= 0.1) then
        engineTooltipElapsed = 0;
        UpdateEngineHover(frame, view);
    end
    local tooltip = _G[frame.hoverTooltip];
    if(tooltip.tipOwner) then TWM_PlaceTooltip(tooltip.tipOwner); end
end

function set.getmobilepoints(name, frame)
    if(eventframe == nil) then
        set.internal.CreateEventFrame(frame);
    end

    addpoint(name, "player");
    for h = 1,40 do
        addpoint(name, "raid"..h);
    end
    for h = 1,5 do
        addpoint(name, "party"..h);
    end
end

function set.OnUpdate(name, frame, elapsed)
    set.internal.OnWorldMapUpdate()
end

function set.internal.OnWorldMapUpdate()
    set.internal.OnWorldMapUpdateUnit("player");
    if(IsInRaid()) then
        for h = 1,GetNumGroupMembers() do
            set.internal.OnWorldMapUpdateUnit("raid"..h);
        end
        -- in a raid the party units are the same players as the raid units: this hides them
        for h = 1,4 do
            set.internal.OnWorldMapUpdateUnit("party"..h);
        end
    else
        for h = 1,GetNumGroupMembers() do
            set.internal.OnWorldMapUpdateUnit("party"..h);
        end
    end
end

-- `fast`: the 30 Hz update of the player's place (see CreateEventFrame), which leaves out what only
-- changes with the group.
function set.internal.OnWorldMapUpdateUnit(u, fast)
    local map, x, y = TWM_GetUnitContinentPosition(u);
    local ux, uy;

    if(map == nil or not ShownOnMap(map)) then
        if(unitlocations[u]) then
            unitlocations[u] = nil;
            TWMPoints_HideMobile("players", u);
        end
        return;
    end

    -- In a raid only the raid units are drawn (UnitInParty is true for every raid member, it does not
    -- single out the player's own group).
    if(UnitIsUnit(u, "player") and u ~= "player") or
            (IsInRaid() and string.sub(u, 1, 5) == "party") then
        -- hide other representations of units
        if(unitlocations[u]) then
            unitlocations[u] = nil;
            TWMPoints_HideMobile("players", u);
        end
        return;
    end

    if(Twm_mapareas[map] == nil) then
        return;
    end

    -- Map identified but no live position on it (e.g. Alterac Valley) --
    -- nothing to plot; treat like unit not found so a stale pin gets
    -- cleared instead of erroring on the arithmetic below.
    if(x == nil) then
        if(unitlocations[u]) then
            unitlocations[u] = nil;
            TWMPoints_HideMobile("players", u);
        end
        return;
    end

    local x1,x2,y1,y2;
    if(Twm_mapareas[map][0] ~= nil) then
        x1 = Twm_mapareas[map][0][1];
        x2 = Twm_mapareas[map][0][2];
        y1 = Twm_mapareas[map][0][3];
        y2 = Twm_mapareas[map][0][4];
    else
        local _,va = next(Twm_mapareas[map]);  
        x1 = va[1];
        x2 = va[2];
        y1 = va[3];
        y2 = va[4];
    end
    
    ux, uy = TWM_Big2Mini_Coord((-x*(x1-x2) + x1), (-y*(y1-y2) + y1))
    local location = unitlocations[u];
    if(location) then
        location[1], location[2], location[3] = map, ux, uy;
    else
        unitlocations[u] = { map, ux, uy};
    end
    if(not fast) then
        SetRaidUnitStyle(u); -- before the point is placed: its size is read then
        SetUnitIconColor(u);
    end
    if(u == "player") then SetPlayerRotation(); end
    TWMPoints_Mobile_SetLocation("players", u, map, ux, uy);
end

function set.internal.CreateEventFrame(frame)
    if(eventframe ~= nil) then
        return;
    end

    eventframe = CreateFrame("frame", nil, frame);

    -- The game has no event for the character turning, and the markers are updated twice a second
    -- (TWMFrameTemplate:OnUpdate), too slowly for the arrow: it is turned every frame while the map
    -- window is open. This frame is the window's child, so it only runs while the window is shown --
    -- from the first frame of it being shown, before the window's own first tick.
    -- Whenever the window is shown the arrow is turned again, whatever was cached.
    eventframe:SetScript("OnShow", function()
        playerfacing = nil;
        engineElapsed, engineDirty = 0.5, true; -- the client-drawn units are looked at again at once
    end);
    eventframe:SetScript("OnHide", function()
        if(engineOn) then SetEngineHover(frame, nil); end
    end);
    eventframe:SetScript("OnUpdate", function(self, elapsed)
        SetPlayerRotation();
        UpdateEngineUnits(frame, elapsed);

        -- and the player's place on the map, 30 times a second while the character moves (once more when it
        -- has stopped). Not while it stands: the position does not change, and every C_Map.GetPlayerMapPosition
        -- call makes the client build a table (about 1.9 KB: 56 KB a second at this rate); a jump to another
        -- place is caught by the update twice a second (set.OnUpdate).
        if(unitlocations.player) then
            positiontime = positiontime + elapsed;
            if(positiontime >= PLAYER_POSITION_INTERVAL) then
                positiontime = 0;
                local moving = TWM_IsPlayerMoving();
                if(moving or playermoving) then
                    playermoving = moving;
                    set.internal.OnWorldMapUpdateUnit("player", true);
                end
            end
        end
    end);

    eventframe:SetScript("OnEvent", function(self, event, ...)
        engineDirty = true;
        if(event == "GROUP_ROSTER_UPDATE") then
            local q = {};
            for h,v in pairs(unitlocations) do
                if(not UnitExists(h)) then
                    tinsert(q,h);
                end
            end

            for h,v in ipairs(q) do
                unitlocations[v] = nil;
                TWMPoints_HideMobile("players", v);
            end
        end
    end)

    eventframe:RegisterEvent("GROUP_ROSTER_UPDATE");
    eventframe:RegisterEvent("UNIT_NAME_UPDATE"); -- a name or class that arrives late
end

-- Class icon from the client's class-icon atlas, else the class icon sheet.
local function SetClassIcon(icon, class)
    local atlas = "classicon-" .. class:lower();
    if(C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)) then
        icon:SetAtlas(atlas);
        return true;
    end

    local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class];
    if(coords) then
        icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES");
        icon:SetTexCoord(unpack(coords));
        return true;
    end
    return false;
end

-- The unit's name in its class color plus its class icon; plain name and no
-- icon when the class is unknown.
function set.setuplegend(point, env, dat)
    local name = UnitDisplayName(dat.name);
    local class = Plain(select(2, UnitClass(dat.name)));
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class];

    point:Show();
    if(color and name) then
        name = string.format("|cff%02x%02x%02x%s|r",
            math.floor(color.r * 255 + 0.5), math.floor(color.g * 255 + 0.5), math.floor(color.b * 255 + 0.5), name);
    end
    point.Text:SetText(name);
    point.Icon:SetTexture(nil);
    if(class) then
        SetClassIcon(point.Icon, class);
    end
    point.Text:Show();
    point.Icon:SetHeight(env.iconsize);
    point.Icon:SetWidth(env.iconsize);
end

TWMPoints_RegisterSet(set);
