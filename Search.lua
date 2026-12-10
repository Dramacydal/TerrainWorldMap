-- Search by name: the magnifier button in the header (right of "Goto Player") opens a small
-- drop-down with an input field; under it, the first TWM_SEARCH_MAX_RESULTS matches by name (a scroll
-- bar above TWM_SEARCH_VISIBLE_ROWS of them) -- zones,
-- capitals, landmarks (the named points of interest), flight masters, dungeons and raids (their
-- entrances; maps that have none are listed as maps), boats and zeppelins (their docks). A click on
-- a result (or Enter for the selected one) centers the window on it, on its map.
--
-- The index is made from the same data the markers are (see TWM_SearchBuildIndex), when the
-- drop-down is opened: the enemy faction's flight masters and the hidden (development, season)
-- maps follow their options, and the names are the live ones, in the client's own locale.

TWM_SEARCH_MAX_RESULTS = 50; -- matches kept; the list shows TWM_SEARCH_VISIBLE_ROWS of them, a scroll bar the rest
TWM_SEARCH_VISIBLE_ROWS = 15;

local SCROLLBAR_WIDTH = 10;
local WHEEL_ROWS = 3; -- rows a notch of the mouse wheel scrolls
local ROW_HEIGHT = 20;
local POPUP_WIDTH = 270;
local PAD = 6;
local EDIT_HEIGHT = 22;
local ICON_SIZE = 16;
local ICON_DIR = "Interface\\AddOns\\TerrainWorldMap\\images\\Icons\\Icon-";

-- What a result is, in the order they are listed in when the names match equally well.
local KIND_ORDER = {capital = 1, zone = 2, instance = 3, flightmaster = 4, transport = 5, landmark = 6};

-- {texture path, filter, r, g, b}: the icons of the markers (Icon-<file>.tga of the addon).
-- (Only the addon's own icons: the game's spell_misc_warsongfocus.blp, FileDataID 136005, crashed
-- the Mists client, ACCESS_VIOLATION while reading it.)
local function MakeIcon(file, filter, r, g, b)
    return {ICON_DIR .. file, filter, r, g, b};
end

local ICON_ZONE = MakeIcon("Circle", "NEAREST", 0.2, 0.6, 1);
local ICON_CAPITAL = MakeIcon("City", "NEAREST");
local ICON_LANDMARK = MakeIcon("Exclaim", "NEAREST", 0.3, 0.8, 1);
local ICON_MAP = MakeIcon("Exit", "NEAREST");
local ICON_BATTLEGROUND = MakeIcon("Battleground", "NEAREST");
local ICON_BOAT = MakeIcon("Boat", "TRILINEAR");
local ICON_ZEPPELIN = MakeIcon("Zeppelin", "TRILINEAR");
local INSTANCE_ICONS = {Dungeon = MakeIcon("Dungeon", "NEAREST"), Raid = MakeIcon("Raid", "NEAREST")};
local FACTION_ICONS = {};

local function FlightmasterIcon(faction)
    local icon = FACTION_ICONS[faction];
    if(not icon) then
        icon = MakeIcon("Taxi-" .. faction, "NEAREST");
        FACTION_ICONS[faction] = icon;
    end
    return icon;
end

-- The lists of the maps without a place in the world (the left dropdown's categories); the
-- entrance of a dungeon or a raid, where there is one, is listed instead of its map.
local MAP_LISTS = {
    {list = "TWM_DUNGEONS", names = "TWM_GetSortedDungeonNames", icon = INSTANCE_ICONS.Dungeon, entranceInstead = true},
    {list = "TWM_RAIDS", names = "TWM_GetSortedRaidNames", icon = INSTANCE_ICONS.Raid, entranceInstead = true},
    {list = "TWM_SCENARIOS", names = "TWM_GetSortedScenarioNames", icon = ICON_MAP},
    {list = "TWM_BATTLEGROUNDS", names = "TWM_GetSortedBattlegroundNames", icon = ICON_BATTLEGROUND},
    {list = "TWM_ARENAS", names = "TWM_GetSortedArenaNames", icon = ICON_BATTLEGROUND},
};

local index = {};

-- Entries: {kind, name, lower, icon, map, x, y} (a place on a continent, Big coordinates) or
-- {kind, name, lower, icon, key} (a map to open); `lower` is the name in lower case, for matching;
-- `label` (only where places share a name) is the name with the continent and/or zone in brackets, as shown.
function TWM_SearchBuildIndex()
    wipe(index);
    local seen, areaDone, covered = {}, {}, {};

    local function add(entry)
        -- (one entry per place: the same name at another place, e.g. the two Dun Algaz, is another entry)
        local key = entry.kind .. "|" .. (entry.map or entry.key) .. "|" .. entry.name;
        if(entry.map) then key = key .. string.format("|%.0f|%.0f", entry.x, entry.y); end
        if(seen[key]) then return; end
        seen[key] = true;
        -- (the client's lower() handles the UTF-8 letters too: Cyrillic, Latin-1)
        entry.lower = entry.name:lower();
        index[#index + 1] = entry;
    end

    -- an entrance of a dungeon or a raid (on a continent, or on the map of another instance)
    local function AddInstanceMarker(map, v)
        local icon = INSTANCE_ICONS[v[1]];
        if(not icon) then return; end
        local name = GetRealZoneText(v[2]);
        if(not name or name == "") then name = v[3]; end
        add({kind = "instance", name = name, icon = icon, map = map, x = v[4], y = v[5]});
        local target = TWM_GetPortalTargetMap(v[2], v[6]);
        if(target) then covered[target] = true; end
    end

    local continents = {};
    for _, e in pairs(TWM_MAPS) do continents[#continents + 1] = e[1]; end
    table.sort(continents);

    -- an area is listed once: as a capital, else a zone, else a landmark
    for _, map in ipairs(continents) do
        for areaID, capitalName in pairs(Twm_CapitalAreaIDs) do
            local x, y = TWM_CapitalPosition(map, areaID);
            if(x ~= nil and not areaDone[areaID]) then
                areaDone[areaID] = true;
                add({kind = "capital", name = Twm_areadb[areaID] or capitalName, icon = ICON_CAPITAL, map = map, x = x, y = y});
            end
        end
    end

    for _, map in ipairs(continents) do
        for areaID, box in pairs(Twm_mapareas[map] or {}) do
            local name = areaID ~= 0 and type(box) == "table" and Twm_areadb[areaID];
            if(name and not areaDone[areaID]) then
                areaDone[areaID] = true;
                add({kind = "zone", name = name, icon = ICON_ZONE, map = map, x = (box[1] + box[2]) / 2, y = (box[3] + box[4]) / 2});
            end
        end
    end

    for _, map in ipairs(continents) do
        for _, v in ipairs(TWM_PoiAreasOfMap(map) or {}) do
            if(not areaDone[v[1]]) then
                areaDone[v[1]] = true;
                add({kind = "landmark", name = Twm_areadb[v[1]] or v[2], icon = ICON_LANDMARK, map = map, x = v[3], y = v[4], area = v[1]});
            end
        end

        for _, v in ipairs(Twm_flightmasters[map] or {}) do
            if(TWM_IsFlightmasterVisible(v.faction)) then
                add({kind = "flightmaster", name = TWM_ResolveLocaleName(v.name), icon = FlightmasterIcon(v.faction),
                    map = map, x = v.x, y = v.y});
            end
        end

        for _, v in ipairs(Twm_instances and Twm_instances[map] or {}) do
            AddInstanceMarker(map, v);
        end
    end

    -- The entrances that stand on the map of a dungeon or a raid (a link from one instance to another, e.g.
    -- Blackmaw Hold to The Barrow Deeps): the result opens that instance's map.
    local instanceNames = {};
    for _, def in ipairs(MAP_LISTS) do
        local list = def.entranceInstead and _G[def.list];
        if(list) then
            for _, name in ipairs(_G[def.names]()) do
                instanceNames[list[name][1]] = TWM_VisibleName(list, name);
            end
        end
    end
    local instanceKeys = {};
    for key in pairs(instanceNames) do
        if(Twm_instances and Twm_instances[key]) then instanceKeys[#instanceKeys + 1] = key; end
    end
    table.sort(instanceKeys);
    for _, key in ipairs(instanceKeys) do
        for _, v in ipairs(Twm_instances[key]) do
            AddInstanceMarker(key, v);
        end
    end

    for _, route in pairs(Twm_TransportRoutes) do
        for dockIndex, dock in ipairs(route.docks) do
            add({kind = "transport", name = TWM_TransportRouteText(route, dockIndex),
                icon = route.kind == "zeppelin" and ICON_ZEPPELIN or ICON_BOAT, map = dock.continent, x = dock.x, y = dock.y});
        end
    end

    for _, def in ipairs(MAP_LISTS) do
        local list = _G[def.list];
        if(list) then
            for _, name in ipairs(_G[def.names]()) do
                local key = list[name][1];
                if(not (def.entranceInstead and covered[key])) then
                    add({kind = "instance", name = TWM_VisibleName(list, name), icon = def.icon, key = key});
                end
            end
        end
    end

    -- Places that share a name are told apart in brackets (`label` is what the row shows, the name itself is
    -- what is matched): first by the continent, when the places are on more than one; then, among those of
    -- one continent, by the zone, when they are in more than one ("Dun Algaz (Wetlands)", "Dun Algaz (Loch
    -- Modan)"; "(Eastern Kingdoms, Wetlands)" where both are needed). A place on the map of an instance
    -- (an entrance from another instance) is told by that instance's name alone.
    local continentNames, groups = {}, {};
    for name, e in pairs(TWM_MAPS) do continentNames[e[1]] = name; end
    for _, entry in ipairs(index) do
        if(entry.map) then
            local group = groups[entry.lower];
            if(not group) then
                group = {continents = {}, count = 0, continentCount = 0};
                groups[entry.lower] = group;
            end
            local list = group.continents[entry.map];
            if(not list) then
                list = {};
                group.continents[entry.map] = list;
                group.count = group.count + 1;
                if(continentNames[entry.map]) then group.continentCount = group.continentCount + 1; end
            end
            list[#list + 1] = entry;
        end
    end

    for _, group in pairs(groups) do
        for map, list in pairs(group.continents) do
            local zones, zoneCount = {}, 0;
            if(#list > 1) then
                for _, entry in ipairs(list) do
                    -- (a landmark's own zone from its area, the others' by position)
                    if(entry.kind ~= "zone" and TWM_ZoneNameOfAreaAtBig) then
                        entry.zoneName = TWM_ZoneNameOfAreaAtBig(entry.area, entry.map, entry.x, entry.y);
                    end
                    local zone = entry.zoneName or false;
                    if(not zones[zone]) then
                        zones[zone] = true;
                        zoneCount = zoneCount + 1;
                    end
                end
            end

            for _, entry in ipairs(list) do
                local parts = {};
                if(instanceNames[map]) then
                    -- (an entrance on an instance's map: that instance tells it from the others)
                    if(group.count > 1) then parts[1] = instanceNames[map]; end
                else
                    if(group.continentCount > 1 and continentNames[map]) then parts[#parts + 1] = continentNames[map]; end
                    if(zoneCount > 1 and entry.zoneName) then parts[#parts + 1] = entry.zoneName; end
                end
                if(#parts > 0) then
                    entry.label = entry.name .. " (" .. table.concat(parts, ", ") .. ")";
                end
            end
        end
    end
end

-- The first TWM_SEARCH_MAX_RESULTS entries whose name contains `query`: the names that are the query
-- go first, then those that start with it, then those with a word that does, then the rest; each
-- by the kind, then by the name.
function TWM_SearchFind(query)
    local results = {};
    query = strtrim(query or ""):lower();
    if(query == "") then return results; end

    local matches = {};
    for position, entry in ipairs(index) do
        local from = entry.lower:find(query, 1, true);
        if(from) then
            local tier = 3;
            if(from == 1) then
                tier = (#entry.lower == #query) and 0 or 1;
            elseif(entry.lower:sub(from - 1, from - 1):find("[%s%p]")) then
                tier = 2;
            end
            matches[#matches + 1] = {entry = entry, tier = tier, order = KIND_ORDER[entry.kind], position = position};
        end
    end
    table.sort(matches, function(a, b)
        if(a.tier ~= b.tier) then return a.tier < b.tier; end
        if(a.order ~= b.order) then return a.order < b.order; end
        if(a.entry.lower ~= b.entry.lower) then return a.entry.lower < b.entry.lower; end
        return a.position < b.position;
    end);

    for i = 1, math.min(#matches, TWM_SEARCH_MAX_RESULTS) do
        results[i] = matches[i].entry;
    end
    return results;
end

-- Where the result is: PULSE_COUNT gold rings close in on it one after another, from PULSE_FROM down to
-- PULSE_TO pixels across, each fading in and out on the way (the ring is Icon-Ring.tga, tinted). It follows
-- the point if the map is dragged meanwhile, and stops with the window or a change of map.
local PULSE_COUNT, PULSE_PERIOD = 3, 0.8;
local PULSE_FROM, PULSE_TO = 150, 30;
local PULSE_COLOR = {1, 0.85, 0.3};
local pulse;

local function CreatePulse(frame)
    local viewframe = _G[frame:GetName().."ViewFrame"];
    pulse = CreateFrame("Frame", nil, viewframe);
    pulse:SetSize(1, 1);
    -- above the markers, below the header and the footer
    pulse:SetFrameLevel(viewframe:GetFrameLevel() + TWM_WMO_FRAME_BAND + 20);
    pulse:Hide();

    -- a dark ring under the gold one, so it shows on bright terrain too
    pulse.halo = pulse:CreateTexture(nil, "ARTWORK", nil, 0);
    pulse.halo:SetTexture(ICON_DIR .. "Ring.tga");
    pulse.halo:SetVertexColor(0, 0, 0, 0.6);
    pulse.halo:SetPoint("CENTER");
    pulse.ring = pulse:CreateTexture(nil, "ARTWORK", nil, 1);
    pulse.ring:SetTexture(ICON_DIR .. "Ring.tga");
    pulse.ring:SetVertexColor(PULSE_COLOR[1], PULSE_COLOR[2], PULSE_COLOR[3], 1);
    pulse.ring:SetPoint("CENTER");

    pulse:SetScript("OnHide", function(self) self:Hide(); end); -- also when the window goes: no resuming later
    pulse:SetScript("OnUpdate", function(self, elapsed)
        self.time = self.time + elapsed;
        local window = self.window;
        if(self.time >= PULSE_COUNT * PULSE_PERIOD or window.opt.Map ~= self.map) then
            self:Hide();
            return;
        end

        local t = (self.time % PULSE_PERIOD) / PULSE_PERIOD;
        local size = PULSE_TO + (PULSE_FROM - PULSE_TO) * (1 - t) ^ 2;
        self.halo:SetSize(size, size);
        self.ring:SetSize(size, size);
        self:SetAlpha(math.min(t / 0.2, 1) * (1 - t) ^ 0.7);

        local zoom = window:GetZoom();
        local viewX, viewY = window.viewX or window.opt.Location[1], window.viewY or window.opt.Location[2];
        self:ClearAllPoints();
        self:SetPoint("CENTER", self.viewframe, "TOPLEFT", (self.mx - viewX) * zoom, (viewY - self.my) * zoom);
    end);
end

local function StartPulse(frame, bigx, bigy)
    if(not pulse) then CreatePulse(frame); end
    pulse.window, pulse.viewframe = frame, _G[frame:GetName().."ViewFrame"];
    pulse.map = frame.opt.Map;
    pulse.mx, pulse.my = TWM_Big2Mini_Coord(bigx, bigy);
    pulse.time = 0;
    pulse:SetAlpha(0);
    pulse:Show();
end

-- Takes the window to a result: its map (the zoom stays), centered on it.
local function GoTo(frame, entry)
    if(frame.opt.track) then TWMFrame_StopTracking(frame); end
    if(entry.key) then
        frame:SelectMap(entry.key);
        return;
    end
    if(entry.map ~= frame.opt.Map) then
        frame:SetMap(entry.map);
    end
    frame:CenterOnBig(entry.x, entry.y);
    -- a zone is too big to point at
    if(entry.kind ~= "zone") then
        StartPulse(frame, entry.x, entry.y);
    end
end

-- `popup.selected` is the index into all the results. Where the client has it, the list is the game's own
-- scroll box with its scroll bar (WowScrollBoxList and MinimalScrollBar, `popup.scrollBox`: what the
-- Blizzard menus and panels have); else TWM_SEARCH_VISIBLE_ROWS rows of ours show the results from
-- `popup.offset` + 1 on, and a plain Slider scrolls them (the fallback below).

local function UpdateSelection(popup)
    if(popup.scrollBox) then
        popup.scrollBox:ForEachFrame(function(row)
            row.selection:SetShown(row.index == popup.selected);
        end);
        return;
    end
    for i, row in ipairs(popup.rows) do
        row.selection:SetShown(popup.offset + i == popup.selected and row:IsShown());
    end
end

local function FillRow(row, entry)
    row.entry = entry;
    local icon = entry.icon;
    row.icon:SetTexture(icon[1], nil, nil, icon[2]);
    row.icon:SetVertexColor(icon[3] or 1, icon[4] or 1, icon[5] or 1, 1);
    row.text:SetText(entry.label or entry.name);
end

-- Gives the rows (the scroll box's, made by its initializer, or the fallback's) what is under them.
local function ShowRows(popup)
    local total = #popup.results;

    if(popup.scrollBox) then
        local data = {};
        for i, entry in ipairs(popup.results) do data[i] = {entry = entry, index = i}; end
        popup.scrollBox:SetHeight(math.max(1, math.min(total, TWM_SEARCH_VISIBLE_ROWS) * ROW_HEIGHT));
        popup.scrollBox:SetDataProvider(CreateDataProvider(data)); -- (the rows pick up the selection themselves)
        return;
    end

    local scrollable = total > TWM_SEARCH_VISIBLE_ROWS;
    for i, row in ipairs(popup.rows) do
        local entry = popup.results[popup.offset + i];
        row.entry, row.index = entry, popup.offset + i;
        row:SetShown(entry ~= nil);
        row:SetWidth(POPUP_WIDTH - 2 * PAD - (scrollable and (SCROLLBAR_WIDTH + 4) or 0));
        if(entry) then FillRow(row, entry); end
    end

    local slider = popup.slider;
    if(scrollable) then
        local trackHeight = TWM_SEARCH_VISIBLE_ROWS * ROW_HEIGHT;
        slider.updating = true; -- (so that setting the value here is not taken for a drag)
        slider:SetMinMaxValues(0, total - TWM_SEARCH_VISIBLE_ROWS);
        slider:SetValue(popup.offset);
        slider.thumb:SetHeight(math.max(16, trackHeight * TWM_SEARCH_VISIBLE_ROWS / total));
        slider.updating = false;
        slider:Show();
    else
        slider:Hide();
    end

    UpdateSelection(popup);
end

-- (the fallback) Scrolls the rows by `delta` (negative: up), as far as there is more.
local function Scroll(popup, delta)
    local maxOffset = math.max(0, #popup.results - TWM_SEARCH_VISIBLE_ROWS);
    local offset = math.min(maxOffset, math.max(0, popup.offset + delta));
    if(offset == popup.offset) then return; end
    popup.offset = offset;
    ShowRows(popup);
end

-- Redoes the result rows for what is typed in the field.
local function UpdateResults(popup)
    local text = popup.edit:GetText();
    popup.edit.hint:SetShown(text == "");

    local results = TWM_SearchFind(text);
    popup.results = results;
    popup.selected = #results > 0 and 1 or nil;
    popup.offset = 0;
    popup.keyCursorX = nil;
    ShowRows(popup);

    local empty = strtrim(text) ~= "" and #results == 0;
    popup.empty:SetShown(empty);
    local lines = math.min(#results, TWM_SEARCH_VISIBLE_ROWS) + (empty and 1 or 0);
    popup:SetHeight(2 * PAD + EDIT_HEIGHT + (lines > 0 and (4 + lines * ROW_HEIGHT) or 0));
end

local function Choose(popup, entry)
    if(not entry) then return; end
    popup:Hide();
    GoTo(popup.frame, entry);
end

-- What a row is made of: the selection's background, the icon, the name; the mouse selects it, a click
-- chooses it. (`row.index` and `row.entry` are set when it is given a result.)
local function BuildRow(row, popup)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD");

    row.selection = row:CreateTexture(nil, "BACKGROUND");
    row.selection:SetAllPoints();
    row.selection:SetColorTexture(1, 1, 1, 0.12);

    row.icon = row:CreateTexture(nil, "ARTWORK");
    row.icon:SetSize(ICON_SIZE, ICON_SIZE);
    row.icon:SetPoint("LEFT", row, "LEFT", 2, 0);

    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall");
    row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0);
    row.text:SetPoint("RIGHT", row, "RIGHT", -2, 0);
    row.text:SetJustifyH("LEFT");
    row.text:SetWordWrap(false);

    row:SetScript("OnEnter", function(self)
        -- Scrolling with the arrow keys moves the rows under a mouse that stands still, and each one that
        -- comes under it "enters" it: that must not take the selection away from the key. It is the mouse
        -- moving that selects (Move notes where the cursor stood).
        if(popup.keyCursorX) then
            local x, y = GetCursorPosition();
            if(x == popup.keyCursorX and y == popup.keyCursorY) then return; end
            popup.keyCursorX = nil;
        end
        popup.selected = self.index;
        UpdateSelection(popup);
    end);
    row:SetScript("OnClick", function(self) Choose(popup, self.entry); end);
end

local function Move(popup, step)
    local count = #popup.results;
    if(count == 0) then return; end
    popup.selected = ((popup.selected or 1) - 1 + step) % count + 1;
    popup.keyCursorX, popup.keyCursorY = GetCursorPosition();

    if(popup.scrollBox) then
        -- the selected row stays in view
        -- (ScrollToElementDataIndex(dataIndex, alignment, offset, noInterpolation): the offset is a number)
        popup.scrollBox:ScrollToElementDataIndex(popup.selected, ScrollBoxConstants and ScrollBoxConstants.AlignNearest, 0, true);
        UpdateSelection(popup);
        return;
    end

    if(popup.selected <= popup.offset) then
        popup.offset = popup.selected - 1;
    elseif(popup.selected > popup.offset + TWM_SEARCH_VISIBLE_ROWS) then
        popup.offset = popup.selected - TWM_SEARCH_VISIBLE_ROWS;
    end
    ShowRows(popup);
end

-- The game's own list and scroll bar under the field (see UpdateSelection). Sets popup.scrollBox, only when
-- all of it could be made (a client without these gets the fallback, CreateFallbackList).
local SCROLLBAR_ROOM = 14; -- what the scroll bar takes at the right of the list, when it is shown

local function CreateNativeList(popup)
    if(not (ScrollUtil and ScrollUtil.InitScrollBoxListWithScrollBar and ScrollUtil.AddManagedScrollBarVisibilityBehavior
            and CreateScrollBoxListLinearView and CreateDataProvider and CreateAnchor)) then
        return;
    end

    local top = -(PAD + EDIT_HEIGHT + 4);
    local scrollBox, scrollBar;
    local ok = pcall(function()
        scrollBox = CreateFrame("Frame", nil, popup, "WowScrollBoxList");
        scrollBox:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD, top);
        scrollBox:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -PAD, top);
        scrollBox:SetHeight(ROW_HEIGHT);

        scrollBar = CreateFrame("EventFrame", nil, popup, "MinimalScrollBar");
        scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 3, 0);
        scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 3, 0);

        local view = CreateScrollBoxListLinearView();
        view:SetElementExtent(ROW_HEIGHT);
        view:SetElementInitializer("Button", function(row, data)
            if(not row.selection) then BuildRow(row, popup); end
            row.index = data.index;
            FillRow(row, data.entry);
            row.selection:SetShown(data.index == popup.selected);
        end);
        ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view);

        -- the list is narrower while the scroll bar is shown
        ScrollUtil.AddManagedScrollBarVisibilityBehavior(scrollBox, scrollBar,
            {CreateAnchor("TOPLEFT", popup, "TOPLEFT", PAD, top), CreateAnchor("TOPRIGHT", popup, "TOPRIGHT", -(PAD + SCROLLBAR_ROOM), top)},
            {CreateAnchor("TOPLEFT", popup, "TOPLEFT", PAD, top), CreateAnchor("TOPRIGHT", popup, "TOPRIGHT", -PAD, top)});
    end);

    if(ok) then
        popup.scrollBox = scrollBox;
    else
        if(scrollBox) then scrollBox:Hide(); end
        if(scrollBar) then scrollBar:Hide(); end
    end
end

-- The fallback: rows of ours and a plain Slider (the Blizzard scroll bar templates differ from client to
-- client), shown only when there are more results than rows; the mouse wheel scrolls too.
local function CreateFallbackList(popup)
    for i = 1, TWM_SEARCH_VISIBLE_ROWS do
        local row = CreateFrame("Button", nil, popup);
        row:SetSize(POPUP_WIDTH - 2 * PAD, ROW_HEIGHT);
        row:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD, -(PAD + EDIT_HEIGHT + 4 + (i - 1) * ROW_HEIGHT));
        BuildRow(row, popup);
        popup.rows[i] = row;
    end

    local slider = CreateFrame("Slider", nil, popup);
    slider:SetOrientation("VERTICAL");
    slider:SetSize(SCROLLBAR_WIDTH, TWM_SEARCH_VISIBLE_ROWS * ROW_HEIGHT);
    slider:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -(PAD + 1), -(PAD + EDIT_HEIGHT + 4));
    slider:SetValueStep(1);
    if(slider.SetObeyStepOnDrag) then slider:SetObeyStepOnDrag(true); end
    slider:SetMinMaxValues(0, 1);
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8");
    slider.thumb = slider:GetThumbTexture();
    slider.thumb:SetSize(SCROLLBAR_WIDTH, 24);
    slider.thumb:SetVertexColor(0.6, 0.6, 0.6, 0.9);
    slider.track = slider:CreateTexture(nil, "BACKGROUND");
    slider.track:SetAllPoints();
    slider.track:SetColorTexture(1, 1, 1, 0.08);
    slider:SetScript("OnValueChanged", function(self, value)
        if(self.updating) then return; end
        popup.offset = math.floor(value + 0.5);
        ShowRows(popup);
    end);
    slider:Hide();
    popup.slider = slider;

    popup:EnableMouseWheel(true);
    popup:SetScript("OnMouseWheel", function(self, delta)
        Scroll(self, delta > 0 and -WHEEL_ROWS or WHEEL_ROWS);
    end);
end

local function CreatePopup(button)
    local frame = button:GetParent():GetParent();
    local popup = CreateFrame("Frame", "TWMFrameSearchFrame", frame, "BackdropTemplate");
    popup.frame, popup.button = frame, button;
    popup:SetWidth(POPUP_WIDTH);
    popup:SetFrameStrata("DIALOG");
    popup:SetClampedToScreen(true);
    popup:EnableMouse(true);
    popup:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = {left = 3, right = 3, top = 3, bottom = 3},
    });
    popup:SetBackdropColor(0, 0, 0, 0.92);
    popup:SetBackdropBorderColor(0.6, 0.6, 0.6, 1);
    popup:SetPoint("TOPLEFT", button, "BOTTOMLEFT", -2, -2);
    -- stays fully visible while the window is faded
    if(popup.SetIgnoreParentAlpha) then popup:SetIgnoreParentAlpha(true); end

    local edit = CreateFrame("EditBox", "TWMFrameSearchEdit", popup, "InputBoxTemplate");
    edit:SetAutoFocus(false);
    edit:SetSize(POPUP_WIDTH - 2 * PAD - 8, EDIT_HEIGHT);
    edit:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD + 5, -PAD);
    edit:SetMaxLetters(60);
    -- the arrow keys select a result (OnArrowPressed). With the alt arrow key mode on, the field would
    -- take them only with Alt held and pass the plain ones to the game: the character would walk.
    edit:SetAltArrowKeyMode(false);
    edit.hint = edit:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall");
    edit.hint:SetPoint("LEFT", edit, "LEFT", 1, 0);
    edit.hint:SetText(TWM_SEARCH_HINT);
    popup.edit = edit;

    popup.empty = popup:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall");
    popup.empty:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD + 4, -(PAD + EDIT_HEIGHT + 4 + 4));
    popup.empty:SetText(TWM_SEARCH_NO_RESULTS);

    popup.rows, popup.results, popup.offset = {}, {}, 0;
    CreateNativeList(popup);
    if(not popup.scrollBox) then CreateFallbackList(popup); end

    edit:SetScript("OnTextChanged", function() UpdateResults(popup); end);
    edit:SetScript("OnEscapePressed", function() popup:Hide(); end);
    edit:SetScript("OnEnterPressed", function()
        Choose(popup, popup.selected and popup.results[popup.selected]);
    end);
    edit:SetScript("OnArrowPressed", function(self, key)
        if(key == "UP") then Move(popup, -1); elseif(key == "DOWN") then Move(popup, 1); end
    end);

    -- a click anywhere else closes it (the event is not in every client: then Escape, the
    -- button and a choice close it)
    popup:SetScript("OnEvent", function(self)
        if(not (self:IsMouseOver() or self.button:IsMouseOver())) then self:Hide(); end
    end);
    popup:SetScript("OnShow", function(self)
        self.frame.searchOpen = true;
        pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN");
    end);
    popup:SetScript("OnHide", function(self)
        self.frame.searchOpen = nil;
        self:UnregisterEvent("GLOBAL_MOUSE_DOWN");
        self.edit:ClearFocus();
    end);
    popup:Hide();
    return popup;
end

-- The button's click.
function TWM_SearchToggle(button)
    local popup = _G["TWMFrameSearchFrame"] or CreatePopup(button);
    if(popup:IsShown()) then
        popup:Hide();
        return;
    end

    TWM_SearchBuildIndex();
    popup:Show();
    UpdateResults(popup);
    popup.edit:SetFocus();
    popup.edit:HighlightText();
end
