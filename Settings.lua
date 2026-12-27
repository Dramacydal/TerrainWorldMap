-- AddOn settings panel (Interface Options), replaces the old standalone TWMOptionFrame.
--
-- Every tab is an own canvas page (Settings.RegisterCanvasLayout[Sub]Category), built from the
-- controls Blizzard's own settings rows are made of (checkbox, minimal slider, dropdown, section
-- header), laid out like a native row: label on the left, control from the middle of the page on.
-- Not native vertical-layout rows: their frames are pooled and shared with Blizzard's own rows, and
-- a row of ours that leaves tainted state on a pooled frame makes a restricted call of a Blizzard
-- row on the same frame (Social's Discord rows) fail, blamed on this addon; the settings search
-- reads those rows, too (see gotchas.md, "Settings rows that taint the settings search").
-- A canvas page is read by neither, so the settings of this addon are not found by the search.
-- Each option is a getter/setter over TWMOption, so the saved layout (and the code that reads it)
-- is independent of the panel.

local function FrameOption()
    return TWMOption and TWMOption.Frames and TWMOption.Frames["TWMFrame"];
end

local ROW_HEIGHT = 30;
local HEADER_HEIGHT = 45;
local LABEL_X = 37;
local INDENT = 15;
local CONTROL_X = -80;           -- from the middle of the page, as in a native row
local BOTTOM_MARGIN = 16;

-- A tab: a canvas page with its category, and the rows put on it.
local tabs = {};                 -- category -> tab (also: hides the panel's "Defaults" button)
local tabList = {};

--
-- Tooltip (GameTooltip, not the settings panel's own: that one is shared with its rows)
--

local function ShowRowTooltip(owner, name, text)
    if(not text) then return; end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT", -10, 0);
    GameTooltip:SetText(name, 1, 1, 1);
    GameTooltip:AddLine(text, nil, nil, nil, true);
    GameTooltip:Show();
end

--
-- Pages and rows
--

-- A row whose getter fails must not stop the others from being set: the error is reported, the
-- rest goes on.
local function SafeCall(fn)
    local ok, err = pcall(fn);
    if(not ok) then geterrorhandler()(err); end
end

-- Every row reads its value again (the page is shown, or something was changed).
local function RefreshTab(tab)
    tab.refreshing = true;
    for _, row in ipairs(tab.rows) do
        if(row.refresh) then SafeCall(row.refresh); end
    end
    for _, row in ipairs(tab.rows) do
        if(row.update) then SafeCall(row.update); end
    end
    tab.refreshing = false;
end

local function CreateTab(name, parent)
    local tab = {name = name, rows = {}, y = -8};

    local panel = CreateFrame("Frame");
    panel.name = name;

    -- The page's title and the line under it, as the native settings list has them (its own header
    -- is not shown for a canvas page): SettingsListTemplate's Header.
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge");
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 7, -22);
    title:SetJustifyH("LEFT");
    title:SetText(name);
    local divider = panel:CreateTexture(nil, "ARTWORK");
    if(C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Options_HorizontalDivider")) then
        divider:SetAtlas("Options_HorizontalDivider", true);
        divider:SetPoint("TOP", panel, "TOP", 0, -50);
    else
        divider:SetColorTexture(0.5, 0.4, 0.2, 0.6);
        divider:SetHeight(1);
        divider:SetPoint("TOPLEFT", panel, "TOPLEFT", 7, -50);
        divider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -7, -50);
    end

    local scroll = CreateFrame("ScrollFrame", nil, panel);
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -54);
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 4);

    local content = CreateFrame("Frame", nil, scroll);
    content:SetSize(1, 1);
    scroll:SetScrollChild(content);
    scroll:SetScript("OnSizeChanged", function(_, width) content:SetWidth(width); end);

    local function Scroll(_, delta)
        local range = scroll:GetVerticalScrollRange();
        local offset = math.max(0, math.min(range, scroll:GetVerticalScroll() - delta * 40));
        scroll:SetVerticalScroll(offset);
    end
    scroll:EnableMouseWheel(true);
    scroll:SetScript("OnMouseWheel", Scroll);

    if(ScrollUtil and ScrollUtil.InitScrollFrameWithScrollBar) then
        local ok, bar = pcall(CreateFrame, "EventFrame", nil, panel, "MinimalScrollBar");
        if(ok and bar) then
            bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -4);
            bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 4);
            ScrollUtil.InitScrollFrameWithScrollBar(scroll, bar);
        end
    end

    tab.panel, tab.scroll, tab.content = panel, scroll, content;

    if(parent) then
        tab.category = Settings.RegisterCanvasLayoutSubcategory(parent.category, panel, name);
    else
        tab.category = Settings.RegisterCanvasLayoutCategory(panel, name);
        Settings.RegisterAddOnCategory(tab.category);
    end
    tabs[tab.category] = tab;
    table.insert(tabList, tab);

    -- OnRefresh is what the settings panel calls on a canvas page each time it displays it (right
    -- after Show, which does not fire OnShow for a frame whose shown flag was already set);
    -- OnShow covers the page becoming visible with the panel.
    panel.OnRefresh = function() RefreshTab(tab); end
    panel:SetScript("OnShow", function() RefreshTab(tab); end);
    return tab;
end

-- A row of the page: a frame of the page's width, `height` tall, put under the previous one.
local function NewRow(tab, height)
    local row = CreateFrame("Frame", nil, tab.content);
    row:SetHeight(height);
    row:SetPoint("TOPLEFT", tab.content, "TOPLEFT", 0, tab.y);
    row:SetPoint("TOPRIGHT", tab.content, "TOPRIGHT", 0, tab.y);
    tab.y = tab.y - height;
    tab.content:SetHeight(-tab.y + BOTTOM_MARGIN);
    table.insert(tab.rows, row);
    return row;
end

local function AddHeader(tab, text)
    local row = NewRow(tab, HEADER_HEIGHT);
    local ok, header = pcall(CreateFrame, "Frame", nil, row, "SettingsListSectionHeaderTemplate");
    if(ok and header and header.Init and CreateSettingsListSectionHeaderInitializer) then
        header:SetAllPoints(row);
        header:Init(CreateSettingsListSectionHeaderInitializer(text));
        return row;
    end
    local title = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge");
    title:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 7, 6);
    title:SetText(text);
    return row;
end

-- The label of a row, a hover highlight with the tooltip over the label side, and the greying out:
-- `row.parentRow` (indented) is the row whose checkbox must be on for this one to be usable.
local function PrepareRow(tab, row, name, tooltip, parentRow)
    row.parentRow = parentRow;
    local indent = parentRow and INDENT or 0;

    local label = row:CreateFontString(nil, "OVERLAY", parentRow and "GameFontNormalSmall" or "GameFontNormal");
    label:SetPoint("LEFT", row, "LEFT", LABEL_X + indent, 0);
    label:SetPoint("RIGHT", row, "CENTER", -85, 0);
    label:SetJustifyH("LEFT");
    label:SetWordWrap(false);
    label:SetText(name);
    row.label = label;

    local hover = row:CreateTexture(nil, "BACKGROUND");
    hover:SetPoint("TOPLEFT", row, "TOPLEFT", 10, 0);
    hover:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -5, 0);
    hover:SetColorTexture(1, 1, 1, 0.1);
    hover:Hide();

    local function OnEnter(self)
        hover:Show();
        ShowRowTooltip(self, name, tooltip);
    end
    local function OnLeave()
        hover:Hide();
        GameTooltip:Hide();
    end
    row.tooltipName, row.tooltipText = name, tooltip;
    row.hoverEnter, row.hoverLeave = OnEnter, OnLeave;

    local area = CreateFrame("Frame", nil, row);
    area:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0);
    area:SetPoint("BOTTOMRIGHT", row, "BOTTOM", CONTROL_X - 5, 0);
    area:SetScript("OnEnter", OnEnter);
    area:SetScript("OnLeave", OnLeave);

    function row.setUsable(usable)
        label:SetFontObject(usable and (parentRow and "GameFontNormalSmall" or "GameFontNormal") or "GameFontDisable");
        if(row.control and row.control.SetEnabled) then row.control:SetEnabled(usable); end
    end

    row.update = function()
        local usable = true;
        if(parentRow and parentRow.getValue) then usable = parentRow.getValue() and true or false; end
        row.setUsable(usable);
    end
end

local function HookRowTooltip(row, frame)
    frame:HookScript("OnEnter", row.hoverEnter);
    frame:HookScript("OnLeave", row.hoverLeave);
end

-- Every control in a row gets the row's tooltip; its own native tooltip (SettingsTooltip) is not used.
local function ClearScripts(frame)
    frame:SetScript("OnEnter", nil);
    frame:SetScript("OnLeave", nil);
end

-- A checkbox: `getValue()` -> boolean, `setValue(boolean)`; `parentRow`: indented under this checkbox's row.
local function AddCheckbox(tab, name, tooltip, default, getValue, setValue, parentRow)
    local row = NewRow(tab, ROW_HEIGHT);
    PrepareRow(tab, row, name, tooltip, parentRow);
    row.default, row.getValue, row.setValue = default, getValue, setValue;

    local ok, check = pcall(CreateFrame, "CheckButton", nil, row, "SettingsCheckboxTemplate");
    if(not (ok and check)) then
        check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate");
    end
    ClearScripts(check);
    check:SetPoint("LEFT", row, "CENTER", CONTROL_X, 0);
    HookRowTooltip(row, check);
    row.control = check;

    check:SetScript("OnClick", function(self)
        local value = self:GetChecked() and true or false;
        PlaySound(value and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
        setValue(value);
        RefreshTab(tab);
    end);
    row.refresh = function() check:SetChecked(getValue() and true or false); end
    row.reset = function() setValue(default); end
    return row;
end

-- A slider: `getValue()` -> number, `setValue(number)`; `decimals`: digits of the value text.
local function AddSlider(tab, name, tooltip, default, minValue, maxValue, step, decimals, getValue, setValue, parentRow)
    local row = NewRow(tab, ROW_HEIGHT);
    PrepareRow(tab, row, name, tooltip, parentRow);
    row.default, row.getValue, row.setValue = default, getValue, setValue;

    local slider = CreateFrame("Frame", nil, row, "MinimalSliderWithSteppersTemplate");
    slider:SetWidth(250);
    slider:SetPoint("LEFT", row, "CENTER", CONTROL_X, 3);
    local formatters = {};
    formatters[MinimalSliderWithSteppersMixin.Label.Right] = CreateMinimalSliderFormatter(
        MinimalSliderWithSteppersMixin.Label.Right,
        function(value) return string.format("%." .. decimals .. "f", value); end);
    -- (the value is read when the page is shown, RefreshTab)
    slider:Init(default, minValue, maxValue, (maxValue - minValue) / step, formatters);
    slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
        if(tab.refreshing) then return; end
        -- The slider hands over floating point values (0.30000000000000004).
        setValue(math.floor(value / step + 0.5) * step);
        RefreshTab(tab);
    end, row);
    HookRowTooltip(row, slider);
    if(slider.Slider) then HookRowTooltip(row, slider.Slider); end
    row.control = slider;

    row.refresh = function() slider:SetValue(getValue() or default); end
    row.reset = function() setValue(default); end
    return row;
end

-- A choice of a few values: `choices` = {{value, label, description}, ...}.
local function AddDropdown(tab, name, tooltip, default, choices, getValue, setValue, parentRow)
    local row = NewRow(tab, ROW_HEIGHT);
    PrepareRow(tab, row, name, tooltip, parentRow);
    row.default, row.getValue, row.setValue = default, getValue, setValue;

    local dropdown = CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate");
    dropdown:SetPoint("LEFT", row, "CENTER", CONTROL_X, 3);
    dropdown:SetWidth(220);
    dropdown:SetupMenu(function(_, root)
        for _, choice in ipairs(choices) do
            local value = choice[1];
            local radio = root:CreateRadio(choice[2],
                function() return getValue() == value; end,
                function() setValue(value); RefreshTab(tab); end);
            if(choice[3]) then
                radio:SetTooltip(function(tooltipFrame)
                    GameTooltip_SetTitle(tooltipFrame, choice[2]);
                    GameTooltip_AddNormalLine(tooltipFrame, choice[3]);
                end);
            end
        end
    end);
    HookRowTooltip(row, dropdown);
    row.control = dropdown;

    row.refresh = function() dropdown:GenerateMenu(); end
    row.reset = function() setValue(default); end
    return row;
end

local function AddButton(tab, text, tooltip, onClick)
    local row = NewRow(tab, ROW_HEIGHT + 10);
    local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate");
    button:SetSize(200, 26);
    button:SetPoint("LEFT", row, "LEFT", LABEL_X, 0);
    button:SetText(text);
    button:SetScript("OnClick", onClick);
    if(tooltip) then
        button:SetScript("OnEnter", function(self) ShowRowTooltip(self, text, tooltip); end);
        button:SetScript("OnLeave", function() GameTooltip:Hide(); end);
    end
    return row;
end

local function ResetTab(tab)
    for _, row in ipairs(tab.rows) do
        if(row.reset) then row.reset(); end
    end
    RefreshTab(tab);
end

local function GlobalOptionGetter(key, default)
    return function()
        local value = TWMOption and TWMOption[key];
        if(value == nil) then return default; end
        return value;
    end
end

--
-- Main tab: what applies to the addon as a whole.
--

local mainTab = CreateTab(TWM_TITLE);

AddHeader(mainTab, string.format(TWM_OPTIONS_VERSION, TWM_VERSION));

AddCheckbox(mainTab, TWM_OPTIONS_ENABLEBUTTON, TWM_TOOLTIP_OPT_ENABLEBUTTON, true,
    GlobalOptionGetter("ShowButton", true),
    function(value)
        TWMOption.ShowButton = value;
        TWMButton_Update();
    end);

AddDropdown(mainTab, TWM_OPTIONS_TILEFILTER, nil, "NEAREST", {
        {"LINEAR", TWM_OPTIONS_TILEFILTER_LINEAR, TWM_OPTIONS_TILEFILTER_LINEAR_DESC},
        {"TRILINEAR", TWM_OPTIONS_TILEFILTER_TRILINEAR, TWM_OPTIONS_TILEFILTER_TRILINEAR_DESC},
        {"NEAREST", TWM_OPTIONS_TILEFILTER_NEAREST, TWM_OPTIONS_TILEFILTER_NEAREST_DESC},
    },
    function() return TWM_GetTileFilter(); end,
    function(value) TWM_SetTileFilter(value); end);

-- Only exists for flavors whose data was actually generated with a minimaps
-- dir and found at least one noLiquid tile (see TWM_HasNoLiquidData() in
-- TerrainWorldMap.lua) -- e.g. not TBC/Vanilla, which never got this data.
if(TWM_HasNoLiquidData()) then
    AddCheckbox(mainTab, TWM_MENU_DRAW_UNDERWATER, TWM_TOOLTIP_OPT_DRAWUNDERWATER, true,
        GlobalOptionGetter("DrawUnderwater", true),
        function(value) TWM_SetDrawUnderwater(value); end);
end

TWMSettingsCategory = mainTab.category;

--
-- "World Map" tab: the WorldMapFrame tile-overlay toggles.
--

local worldMapTab = CreateTab(TWM_OPTIONS_TAB_WORLDMAP, mainTab);

-- Zoom of the World Map and of the Battlefield Minimap (WorldMapZoom.lua).
local zoomIncreaseRow = AddCheckbox(worldMapTab, TWM_OPTIONS_WORLDMAP_ZOOM_INCREASE,
    TWM_TOOLTIP_OPT_WORLDMAPZOOMINCREASE, true,
    TWM_IsWorldMapZoomIncreased,
    function(value) TWM_SetWorldMapZoomIncrease(value); end);

-- Only matters while the extra zoom is on (indented under it, greyed out otherwise).
AddSlider(worldMapTab, TWM_OPTIONS_WORLDMAP_ZOOM_LEVEL, TWM_TOOLTIP_OPT_WORLDMAPZOOMLEVEL, 8, 3, 30, 1, 0,
    TWM_GetWorldMapZoomLevel,
    function(value) TWM_SetWorldMapZoomLevel(value); end,
    zoomIncreaseRow);

AddCheckbox(worldMapTab, TWM_OPTIONS_WORLDMAP_ZOOM_RESTORE, TWM_TOOLTIP_OPT_WORLDMAPZOOMRESTORE, true,
    TWM_IsWorldMapZoomRestored,
    function(value) TWM_SetWorldMapZoomRestore(value); end);

AddCheckbox(worldMapTab, TWM_MENU_CHILDMAP_TILES, TWM_TOOLTIP_OPT_CHILDMAPTILES, true,
    GlobalOptionGetter("WorldMapOverlayChildMaps", true),
    function(value) TWM_SetChildMapTiles(value); end);

AddCheckbox(worldMapTab, TWM_MENU_WORLDVIEW_TILES, TWM_TOOLTIP_OPT_WORLDVIEWTILES, false,
    GlobalOptionGetter("WorldMapOverlayWorldView", false),
    function(value) TWM_SetWorldViewTiles(value); end);

AddDropdown(worldMapTab, TWM_MENU_CITYMAP_TILES, TWM_TOOLTIP_OPT_CITYMAPTILES, TWM_CITY_MAP_BUILDINGS, {
        {TWM_CITY_MAP_OFF, TWM_CITYMAP_MODE_OFF},
        {TWM_CITY_MAP_TERRAIN, TWM_CITYMAP_MODE_TERRAIN},
        {TWM_CITY_MAP_BUILDINGS, TWM_CITYMAP_MODE_BUILDINGS},
    },
    function() return TWM_GetCityMapTilesMode(); end,
    function(value) TWM_SetCityMapTilesMode(value); end);

--
-- "Browser" tab: the TerrainWorldMap window itself.
--

local browserTab = CreateTab(TWM_OPTIONS_TAB_BROWSER, mainTab);

-- A point set is shown unless PointCfg[key] says otherwise.
local function MarkerGetter(key)
    return function()
        local opt = FrameOption();
        return not (opt and opt.PointCfg and opt.PointCfg[key]);
    end
end

local function MarkerSetter(key)
    return function(value)
        local opt = FrameOption();
        if(not opt) then return; end
        opt.PointCfg = opt.PointCfg or {};
        opt.PointCfg[key] = not value;
        if(TWMFrame) then TWMPoints_ForceUpdate(TWMFrame); end
    end
end

local function AddMarkerCheckbox(key, name, tooltip)
    return AddCheckbox(browserTab, name, tooltip, true, MarkerGetter(key), MarkerSetter(key));
end

-- Window

AddHeader(browserTab, TWM_OPTIONS_GROUP_WINDOW);

AddCheckbox(browserTab, TWM_OPTIONS_TRACKONSHOW, TWM_TOOLTIP_OPT_TRACKONSHOW, false,
    function()
        local _, opt = next(TWMOption and TWMOption.Frames or {});
        return opt ~= nil and opt.trackonshow ~= nil;
    end,
    function(value)
        for _, opt in pairs(TWMOption.Frames) do
            opt.trackonshow = value and "player" or nil;
        end
    end);

AddCheckbox(browserTab, TWM_OPTIONS_AUTOHIDE_CONTROLS, TWM_TOOLTIP_OPT_AUTOHIDECONTROLS, true,
    GlobalOptionGetter("AutoHideControls", true),
    function(value) TWMOption.AutoHideControls = value; end);

-- (the drag that is let go while the map is still moving goes on by itself: TWMFrameViewFrame_StartInertia)
AddCheckbox(browserTab, TWM_OPTIONS_MAP_INERTIA, TWM_TOOLTIP_OPT_MAPINERTIA, true,
    GlobalOptionGetter("MapInertia", true),
    function(value) TWMOption.MapInertia = value; end);

AddCheckbox(browserTab, TWM_OPTIONS_SHOW_COORDINATES, TWM_TOOLTIP_OPT_SHOWCOORDINATES, false,
    GlobalOptionGetter("ShowCoordinates", false),
    function(value)
        TWMOption.ShowCoordinates = value;
        if(TWMFrame) then TWM_RefreshCoordinates(TWMFrame); end
    end);

-- (only where the flavor has the area data: Twm_areagrid, Data_<Flavor>/mapdata_area_grid.lua)
if(Twm_areagrid) then
    AddCheckbox(browserTab, TWM_OPTIONS_AREA_FILL, TWM_TOOLTIP_OPT_AREAFILL, true,
        GlobalOptionGetter("AreaFill", true),
        function(value) TWMOption.AreaFill = value; end);
end

AddSlider(browserTab, TWM_OPTIONS_ALPHA, TWM_TOOLTIP_OPT_ALPHA, TWM_FRAME_OPTION_DEFAULTS.Alpha,
    TWM_FRAME_ALPHA_MIN, TWM_FRAME_ALPHA_MAX, TWM_FRAME_ALPHA_STEP, 2,
    function()
        local opt = FrameOption();
        return opt and opt.Alpha or TWM_FRAME_OPTION_DEFAULTS.Alpha;
    end,
    function(value)
        local opt = FrameOption();
        if(not opt) then return; end
        opt.Alpha = value;
        if(TWMFrame) then TWMFrame:ApplyAlpha(); end
    end);

AddDropdown(browserTab, TWM_OPTIONS_ALPHA_MODE, TWM_TOOLTIP_OPT_ALPHAMODE, TWM_FRAME_OPTION_DEFAULTS.AlphaMode, {
        {TWM_ALPHA_MODE_ALWAYS, TWM_OPTIONS_ALPHA_MODE_ALWAYS},
        {TWM_ALPHA_MODE_INACTIVE, TWM_OPTIONS_ALPHA_MODE_INACTIVE},
    },
    function()
        local opt = FrameOption();
        return opt and opt.AlphaMode or TWM_FRAME_OPTION_DEFAULTS.AlphaMode;
    end,
    function(value)
        local opt = FrameOption();
        if(not opt) then return; end
        opt.AlphaMode = value;
        if(TWMFrame) then TWMFrame:ApplyAlpha(); end
    end);

-- Map markers

AddHeader(browserTab, TWM_OPTIONS_GROUP_MARKERS);

AddMarkerCheckbox("landmarks", TWM_OPTIONS_SHOW_LANDMARKS, TWM_TOOLTIP_OPT_SHOWLANDMARKS);
AddMarkerCheckbox("graveyards", TWM_OPTIONS_SHOW_GRAVEYARDS, TWM_TOOLTIP_OPT_SHOWGRAVEYARDS);
AddMarkerCheckbox("capitals", TWM_OPTIONS_SHOW_CAPITALS, TWM_TOOLTIP_OPT_SHOWCAPITALS);
AddMarkerCheckbox("dungeons", TWM_OPTIONS_SHOW_DUNGEONS, TWM_TOOLTIP_OPT_SHOWDUNGEONS);

local flightmastersRow =
    AddMarkerCheckbox("flightmasters", TWM_OPTIONS_SHOW_FLIGHTMASTERS, TWM_TOOLTIP_OPT_SHOWFLIGHTMASTERS);

-- Only matters while the flight masters are shown (indented under them, greyed out otherwise).
AddCheckbox(browserTab, TWM_OPTIONS_SHOW_ENEMY_FLIGHTMASTERS, TWM_TOOLTIP_OPT_SHOWENEMYFLIGHTMASTERS, false,
    GlobalOptionGetter("ShowEnemyFlightmasters", false),
    function(value)
        TWMOption.ShowEnemyFlightmasters = value;
        if(TWMFrame) then TWMPoints_ForceUpdate(TWMFrame); end
    end,
    flightmastersRow);

AddCheckbox(browserTab, TWM_OPTIONS_SHOW_ACTIVE_FLIGHT, TWM_TOOLTIP_OPT_SHOWACTIVEFLIGHT, true,
    TWM_IsActiveFlightShown,
    function(value)
        TWMOption.ShowActiveFlight = value;
        TWM_FlightPaths_Refresh();
    end);

AddCheckbox(browserTab, TWM_OPTIONS_SHOW_BG_PLAYERS, TWM_TOOLTIP_OPT_SHOWBGPLAYERS, true,
    GlobalOptionGetter("ShowBattlegroundPlayers", true),
    function(value) TWMOption.ShowBattlegroundPlayers = value; end);

AddMarkerCheckbox("bgpoi", TWM_OPTIONS_SHOW_BG_OBJECTIVES, TWM_TOOLTIP_OPT_SHOWBGOBJECTIVES);

AddMarkerCheckbox("transports", TWM_OPTIONS_SHOW_TRANSPORTS, TWM_TOOLTIP_OPT_SHOWTRANSPORTS);

AddSlider(browserTab, TWM_OPTIONS_ICONSIZE, TWM_TOOLTIP_OPT_ICONSIZE, TWM_FRAME_OPTION_DEFAULTS.IconSize, 0.5, 3.0, 0.1, 1,
    function()
        local opt = FrameOption();
        return opt and opt.IconSize or TWM_FRAME_OPTION_DEFAULTS.IconSize;
    end,
    function(value)
        local opt = FrameOption();
        if(not opt or opt.IconSize == value) then return; end
        opt.IconSize = value;
        if(TWMFrame) then TWMPoints_Update(TWMFrame); end
    end);

-- where a marker's tooltip (and the area tooltip) is drawn, relative to the cursor (TOOLTIP_CORNERS, Points.lua)
AddDropdown(browserTab, TWM_OPTIONS_TOOLTIP_POSITION, TWM_TOOLTIP_OPT_TOOLTIPPOSITION, TWM_TOOLTIP_POSITION_DEFAULT, {
        {"TOPLEFT", TWM_OPTIONS_TOOLTIP_POS_TOPLEFT},
        {"TOPRIGHT", TWM_OPTIONS_TOOLTIP_POS_TOPRIGHT},
        {"BOTTOMLEFT", TWM_OPTIONS_TOOLTIP_POS_BOTTOMLEFT},
        {"BOTTOMRIGHT", TWM_OPTIONS_TOOLTIP_POS_BOTTOMRIGHT},
        {"CURSOR", TWM_OPTIONS_TOOLTIP_POS_CURSOR},
    },
    GlobalOptionGetter("TooltipPosition", TWM_TOOLTIP_POSITION_DEFAULT),
    function(value) TWMOption.TooltipPosition = value; end);

-- Flight paths

AddHeader(browserTab, TWM_OPTIONS_GROUP_FLIGHTPATHS);

AddSlider(browserTab, TWM_OPTIONS_FLIGHTPATH_THICKNESS, TWM_TOOLTIP_OPT_FLIGHTPATHTHICKNESS,
    TWM_FLIGHTPATH_DEFAULT_THICKNESS, 1, 4, 0.5, 1,
    TWM_GetFlightPathThickness, TWM_SetFlightPathThickness);

AddSlider(browserTab, TWM_OPTIONS_FLIGHTPATH_INTERPOLATION, TWM_TOOLTIP_OPT_FLIGHTPATHINTERPOLATION,
    TWM_FLIGHTPATH_DEFAULT_INTERPOLATION, 0, 10, 1, 0,
    TWM_GetFlightPathInterpolation, TWM_SetFlightPathInterpolation);

AddCheckbox(browserTab, TWM_OPTIONS_TOGGLE_FLIGHTPATHS, TWM_TOOLTIP_OPT_TOGGLEFLIGHTPATHS, false,
    GlobalOptionGetter("ShowFlightPaths", false),
    function(value)
        TWMOption.ShowFlightPaths = value;
        TWM_FlightPaths_Refresh();
    end);

-- Extras

AddHeader(browserTab, TWM_OPTIONS_GROUP_EXTRAS);

local wmoTileManagementRow = AddCheckbox(browserTab, TWM_OPTIONS_WMO_TILE_MANAGEMENT,
    TWM_TOOLTIP_OPT_WMOTILEMANAGEMENT, false,
    GlobalOptionGetter("WMOTileManagement", false),
    function(value)
        TWMOption.WMOTileManagement = value;
        if(TWMFrame) then TWM_UpdateOverlayButtons(TWMFrame); end
    end);

-- Only matters while the menu is on (indented under it, greyed out otherwise, like the
-- enemy faction flight masters under the flight masters). The menu is generated again on
-- every open, so nothing to refresh here.
AddCheckbox(browserTab, TWM_OPTIONS_WMO_GROUP_BY_NAME, TWM_TOOLTIP_OPT_WMOGROUPBYNAME, true,
    GlobalOptionGetter("WMOGroupByName", true),
    function(value)
        TWMOption.WMOGroupByName = value;
    end,
    wmoTileManagementRow);

AddCheckbox(browserTab, TWM_OPTIONS_SHOW_DEVELOPMENT_MAPS, TWM_TOOLTIP_OPT_SHOWDEVELOPMENTMAPS, false,
    GlobalOptionGetter("ShowDevelopmentMaps", false),
    function(value)
        TWMOption.ShowDevelopmentMaps = value;
        -- The dropdown lists hold the visible maps; recompute what was cached.
        if(TWMFrame) then
            TWMFrame:UpdateMapGroup();
            TWMFrame:UpdateDropDown2();
        end
    end);

AddButton(browserTab, TWM_OPTIONS_RESETPOSITION, TWM_TOOLTIP_OPT_RESETPOSITION, function()
    TWM_ResetFramePosition();
    ResetTab(browserTab);
end);

--
-- "Integrations" tab: other addons TerrainWorldMap works with (integrations/).
-- Exists only when one of them is loaded, i.e. installed and enabled: that is
-- known only once every addon has loaded, hence PLAYER_LOGIN. Each addon has its
-- own section, there only when that addon is loaded.
--

local function AddOnLoaded(name)
    return (C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded)(name);
end

local integrationsFrame = CreateFrame("Frame");
integrationsFrame:RegisterEvent("PLAYER_LOGIN");
integrationsFrame:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents();
    -- The saved variables are here now: the pages show them already when they are first displayed.
    for _, tab in ipairs(tabList) do RefreshTab(tab); end

    local leatrix, tomtom = AddOnLoaded("Leatrix_Maps"), AddOnLoaded("TomTom");
    if(not (leatrix or tomtom)) then return; end

    local integrationsTab = CreateTab(TWM_OPTIONS_TAB_INTEGRATIONS, mainTab);

    if(leatrix) then
        AddHeader(integrationsTab, "Leatrix Maps");

        AddCheckbox(integrationsTab, TWM_OPTIONS_LEATRIXMAPS_CLICK, TWM_TOOLTIP_OPT_LEATRIXMAPSCLICK, true,
            GlobalOptionGetter("LeatrixMapsClick", true),
            function(value) TWMOption.LeatrixMapsClick = value; end);
    end

    if(tomtom) then
        AddHeader(integrationsTab, "TomTom");

        AddCheckbox(integrationsTab, TWM_OPTIONS_TOMTOM_WAYPOINTS, TWM_TOOLTIP_OPT_TOMTOMWAYPOINTS, true,
            GlobalOptionGetter("TomTomWaypoints", true),
            function(value)
                TWMOption.TomTomWaypoints = value;
                TWM_TomTom_Refresh();
            end);
    end

    RefreshTab(integrationsTab);
end);

-- The panel's own "Defaults" button offers to reset every interface setting of
-- the game, far more than these tabs need (the Browser tab has its own reset
-- button): hidden while one of them is shown.
if(SettingsPanel and SettingsPanel.DisplayCategory) then
    hooksecurefunc(SettingsPanel, "DisplayCategory", function(panel, displayed)
        local list = panel:GetSettingsList();
        local button = list and list.Header and list.Header.DefaultsButton;
        if(button) then button:SetShown(not tabs[displayed]); end
    end);
end

-- Every setting of every tab back to its default (/twm reset all).
function TWM_ResetSettings()
    for _, tab in ipairs(tabList) do
        ResetTab(tab);
    end
end

function TWMOption_Toggle()
    Settings.OpenToCategory(TWMSettingsCategory:GetID());
end
