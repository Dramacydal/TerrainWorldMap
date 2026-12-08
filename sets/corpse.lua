local set = {name="corpse"};

-- The player's corpse while there is one (a ghost's run back to it): a marker where the game says
-- it lies, on the continent or battleground it is on. C_DeathInfo.GetCorpseMapPosition is the call
-- of the game's own world map (Blizzard_SharedMapDataProviders/DeathMapDataProvider.lua), in all
-- four flavors; it is given the uiMapID of the map shown and answers with a position on it, which
-- the box of the whole map (Twm_mapareas[map][0]) turns into Big coordinates, as the player's
-- own position is (TWM_GetUnitContinentPosition).
function set.getpoints(name, map)
    local uiMapID = TWM_GetTopLevelMapUiMapID(map);
    local box = Twm_mapareas[map] and Twm_mapareas[map][0];
    if(not (uiMapID and box and C_DeathInfo and C_DeathInfo.GetCorpseMapPosition)) then return; end

    local position = C_DeathInfo.GetCorpseMapPosition(uiMapID);
    if(not position) then return; end

    local nx, ny = position:GetXY();
    local x, y = TWM_Big2Mini_Coord(-nx * (box[1] - box[2]) + box[1], -ny * (box[3] - box[4]) + box[3]);
    TWMPoints_AddPoint(nil, "corpse", CORPSE_RED or "Corpse", x, y, nil, nil);
end

function set.setuppoint(point, env, dat)
    local text, bg = point.Foreground, point.Icon;
    local iconsize = env.iconsize;

    point:Show();
    point:SetOffset(dat.x, dat.y);
    text:SetText("");

    -- above every other marker: it is what a ghost looks for
    point:SetFrameLevel(point:GetParent():GetFrameLevel() + 11 + TWM_WMO_FRAME_BAND);

    bg:Show();
    bg:SetHeight(iconsize);
    bg:SetWidth(iconsize);
    bg:SetTexture("Interface\\AddOns\\TerrainWorldMap\\images\\Icons\\Icon-Corpse", nil, nil, "TRILINEAR");
    bg:SetTexCoord(0, 1, 0, 1);
    bg:SetVertexColor(1, 1, 1, 1);
end

function set.setuplegend(point, env, dat)
    env.iconsize = 16;
    set.setuppoint(point, env, dat);

    point.Text:SetText(dat.name);
end

TWMPoints_RegisterSet(set);

-- The corpse appears when the player dies and releases, and goes when they are alive again.
local events = {"PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_ENTERING_WORLD", "CORPSE_POSITION_UPDATE"};
local eventFrame = CreateFrame("Frame");
for _, event in ipairs(events) do
    -- (a client rejects an event it does not have)
    if(not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(event)) then
        eventFrame:RegisterEvent(event);
    end
end
eventFrame:SetScript("OnEvent", function() TWMPoints_RefreshLater(); end);
