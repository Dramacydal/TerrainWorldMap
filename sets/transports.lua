local set = {name="transports"};

-- Boat and zeppelin docks, from Twm_TransportRoutes (TaxiRoutes.lua): one marker at each stop of
-- a route. The tooltip says "Transport" and, under it, the route from this dock on ("Booty Bay to
-- Ratchet"). Hovering a marker draws its route (FlightPaths.lua); a click goes to the route's
-- other end.
function set.getpoints(name, map)
    for _, route in pairs(Twm_TransportRoutes) do
        for index, dock in ipairs(route.docks) do
            if(dock.continent == map) then
                local x, y = TWM_Big2Mini_Coord(dock.x, dock.y);
                TWMPoints_AddPoint(nil, "transports", TWM_TRANSPORT, x, y, nil, {route.id, index});
            end
        end
    end
end

-- The icon of a route's kind (TaxiRoutes.lua): the boat is a 32x32 pixel icon like the other markers,
-- drawn without smoothing; the zeppelin is 64x64, drawn smooth (shrunk to the marker's few pixels
-- the unsmoothed one would be rough).
local ICON_PATH = "Interface\\AddOns\\TerrainWorldMap\\images\\Icons\\Icon-";

function set.setuppoint(point, env, dat)
    local text, bg = point.Foreground, point.Icon;
    local iconsize = env.iconsize;
    local route = Twm_TransportRoutes[dat.userdat[1]];

    point:Show();
    point:SetOffset(dat.x, dat.y);
    text:SetText("");

    -- above the flight masters' level (+8), same as the other travel markers
    point:SetFrameLevel(point:GetParent():GetFrameLevel() + 8 + TWM_WMO_FRAME_BAND);

    bg:Show();
    bg:SetHeight(iconsize);
    bg:SetWidth(iconsize);
    if(route and route.kind == "zeppelin") then
        bg:SetTexture(ICON_PATH .. "Zeppelin", nil, nil, "TRILINEAR");
    else
        bg:SetTexture(ICON_PATH .. "Boat", nil, nil, "NEAREST");
    end
    bg:SetTexCoord(0, 1, 0, 1);
    bg:SetVertexColor(1, 1, 1, 1);
end

-- The route's next dock after this one (the other end of a two-dock route).
local function OtherDock(dat)
    local route = Twm_TransportRoutes[dat.userdat[1]];
    return route and route.docks[dat.userdat[2] % #route.docks + 1];
end

-- A click centers the map on the other end of the route, on its continent (the tooltip says so,
-- see legendhint).
function set.onclick(dat, frame)
    local dock = OtherDock(dat);
    if(not dock) then return; end
    if(frame.opt.track) then TWMFrame_StopTracking(frame); end
    if(dock.continent ~= frame.opt.Map) then
        frame:SetMap(dock.continent);
    end
    frame:CenterOnBig(dock.x, dock.y);
end

-- While the marker is hovered its route is drawn (see TWM_FlightPaths_OnPointsUpdate).
function set.onhover(dat, hovered)
    local id = dat.userdat[1];
    if(hovered) then
        if(TWM_HoveredTransportID == id) then return; end
        TWM_HoveredTransportID = id;
    else
        -- the marker of another route may have been hovered already
        if(TWM_HoveredTransportID ~= id) then return; end
        TWM_HoveredTransportID = nil;
    end
    TWM_FlightPaths_Refresh();
end

function set.setuplegend(point, env, dat)
    env.iconsize = 16;
    set.setuppoint(point, env, dat);

    point.Text:SetText(dat.name);
end

-- The lines under the name (see TWMPoints_UpdateTooltip): the route from the hovered dock, in gold,
-- and what a click does, in grey. Markers that are close together are all hovered at once: each
-- gives its lines.
set.legendhintall = true;
function set.legendhint(dat)
    local route = Twm_TransportRoutes[dat.userdat[1]];
    if(not (route and OtherDock(dat))) then return nil; end
    return {
        "|cffffd100" .. TWM_TransportRouteText(route, dat.userdat[2]) .. "|r",
        TWM_TOOLTIP_CLICK_HINT_COLOR .. TWM_TOOLTIP_CLICK_GO_TO_DESTINATION .. "|r",
    };
end

function set.configmenu(menu, name, lm)
    TWM_AddPointToggle(menu, lm, name, TWM_OPTIONS_SHOW_TRANSPORTS);
end

TWMPoints_RegisterSet(set);
