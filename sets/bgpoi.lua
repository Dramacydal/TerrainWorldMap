local set = {name="bgpoi"};

-- The objectives of a battleground (towers, graveyards, mines ...) as they are now: the area POIs of
-- the game's own World Map (Blizzard_SharedMapDataProviders/AreaPOIDataProvider.lua), with their
-- icons, which change as a point is taken.
local ICON_SIZE = 22;

function set.getpoints(name, map)
    local uiMapID = Twm_BattlegroundMapID and Twm_BattlegroundMapID[map];
    local box = uiMapID and Twm_mapareas[map] and Twm_mapareas[map][0];
    if(not (box and C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap)) then return; end

    for _, poiID in ipairs(C_AreaPoiInfo.GetAreaPOIForMap(uiMapID) or {}) do
        local info = C_AreaPoiInfo.GetAreaPOIInfo(uiMapID, poiID);
        if(info and info.position) then
            local nx, ny = info.position:GetXY();
            local x, y = TWM_Big2Mini_Coord(-nx * (box[1] - box[2]) + box[1], -ny * (box[3] - box[4]) + box[3]);
            TWMPoints_AddPoint(nil, "bgpoi", info.name or "", x, y, {fixedsize = ICON_SIZE}, info);
        end
    end
end

-- The POI's atlas, else its cell of the game's POI icon sheet.
local function ApplyIcon(icon, info)
    local getCoords = C_Minimap and C_Minimap.GetPOITextureCoords or GetPOITextureCoords;
    if(info.atlasName) then
        local atlas = info.textureKit and (info.textureKit .. "-" .. info.atlasName) or info.atlasName;
        icon:SetAtlas(atlas);
    elseif(info.textureIndex and getCoords) then
        icon:SetTexture("Interface\\Minimap\\POIIcons");
        icon:SetTexCoord(getCoords(info.textureIndex));
    end
    icon:SetVertexColor(1, 1, 1, 1);
end

local function Setup(point, size, dat)
    point:Show();
    point:SetSize(size, size);
    point.Foreground:SetText("");
    point.Icon:Show();
    point.Icon:SetSize(size, size);
    ApplyIcon(point.Icon, dat.userdat);
end

function set.setuppoint(point, env, dat)
    Setup(point, TWM_GetIconSize(env.current_lm, dat.options.fixedsize), dat);
    point:SetOffset(dat.x, dat.y);
    -- above the landmarks
    point:SetFrameLevel(point:GetParent():GetFrameLevel() + 5 + TWM_WMO_FRAME_BAND);
end

function set.setuplegend(point, env, dat)
    Setup(point, 16, dat);
    point.Text:SetText(dat.name);
    point.Text:Show();
end

-- Its state, as the game describes it ("Alliance controlled").
function set.legendhint(dat)
    local description = dat.userdat.description;
    if(not description or description == "") then return nil; end
    return description;
end

function set.configmenu(menu, name, lm)
    TWM_AddPointToggle(menu, lm, name, TWM_OPTIONS_SHOW_BG_OBJECTIVES);
end

TWMPoints_RegisterSet(set);

local eventFrame = CreateFrame("Frame");
for _, event in ipairs({"AREA_POIS_UPDATED", "PLAYER_ENTERING_WORLD"}) do
    -- (a client rejects an event it does not have)
    if(not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(event)) then
        eventFrame:RegisterEvent(event);
    end
end
eventFrame:SetScript("OnEvent", function() TWMPoints_RefreshLater(); end);

--
-- The flags of a battleground (Warsong Gulch): mobile markers where the game's own World Map has
-- them (Blizzard_SharedMapDataProviders/BattlefieldFlagDataProvider.lua). Switched by the same
-- checkbox as the objectives above.
--

local flags = {name = "bgflags"};
local FLAG_COUNT = 2;
local FLAG_SIZE = 24;
local FLAG_INTERVAL = 0.1; -- a flag moves with its carrier

local flagTextures = {}; -- key -> the texture of a flag that is shown, nil for a hidden one
local flagFrame;

local function HideFlag(key)
    if(not flagTextures[key]) then return; end
    flagTextures[key] = nil;
    TWMPoints_HideMobile("bgflags", key);
end

local function UpdateFlags(frame)
    local map = frame.opt and frame.opt.Map;
    local uiMapID = map and Twm_BattlegroundMapID and Twm_BattlegroundMapID[map];
    local box = uiMapID and Twm_mapareas[map] and Twm_mapareas[map][0];
    local cfg = box and TWMOption.Frames[frame:GetName()].PointCfg;
    local count = 0;
    if(box and not (cfg and cfg[set.name]) and GetNumBattlefieldFlagPositions
            and C_PvP and C_PvP.GetBattlefieldFlagPosition) then
        count = GetNumBattlefieldFlagPositions();
    end

    for i = 1, FLAG_COUNT do
        local key = "flag"..i;
        local nx, ny, texture;
        if(i <= count) then
            nx, ny, texture = C_PvP.GetBattlefieldFlagPosition(i, uiMapID);
        end
        if(nx and texture and not (issecretvalue and issecretvalue(nx)) and (nx ~= 0 or ny ~= 0)) then
            if(flagTextures[key] ~= texture) then
                flagTextures[key] = texture;
                TWMPoints_SetupMobilePoint("bgflags", key, "Icon", "SetTexture", texture);
                TWMPoints_SetupMobilePoint("bgflags", key, "Icon", "Show");
            end
            local x, y = TWM_Big2Mini_Coord(-nx * (box[1] - box[2]) + box[1], -ny * (box[3] - box[4]) + box[3]);
            TWMPoints_Mobile_SetLocation("bgflags", key, map, x, y);
        else
            HideFlag(key);
        end
    end
end

function flags.getmobilepoints(name, frame)
    for i = 1, FLAG_COUNT do
        local key = "flag"..i;
        TWMPoints_AddMobilePoint(nil, name, key, {fixedsize = FLAG_SIZE}, nil);
        flagTextures[key] = nil;
        -- above the players, the carrier among them
        local point = frame.mobilepoints[name..":"..key];
        point.locmap = nil; -- a pooled frame may keep the place of its last use
        point:Hide();
        point:SetFrameLevel(point:GetParent():GetFrameLevel() + 10 + TWM_WMO_FRAME_BAND);
    end

    if(flagFrame) then return; end
    -- a child of the window: it runs only while the window is shown
    flagFrame = CreateFrame("Frame", nil, frame);
    local elapsedTotal = FLAG_INTERVAL;
    flagFrame:SetScript("OnUpdate", function(_, elapsed)
        elapsedTotal = elapsedTotal + elapsed;
        if(elapsedTotal < FLAG_INTERVAL) then return; end
        elapsedTotal = 0;
        UpdateFlags(frame);
    end);
end

function flags.setuplegend(point, env, dat)
    point:Show();
    point.Icon:SetTexture(flagTextures[dat.name]);
    point.Icon:SetVertexColor(1, 1, 1, 1);
    point.Icon:SetSize(16, 16);
    point.Icon:Show();
    point.Text:SetText(TWM_FLAG);
    point.Text:Show();
end

TWMPoints_RegisterSet(flags);
