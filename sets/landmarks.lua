
local set = {name="landmarks"};

function set.getpoints(name, map)
    -- Sub-area/POI labels, generated from AreaTable's own zone hierarchy
    -- (see scripts/gen_poi_areas.js). Entries are {AreaID, Name, x, y} --
    -- Name is only a fallback for a build where the AreaID no longer
    -- resolves; Twm_areadb (mapdata_zones.lua) resolves it live via
    -- C_Map.GetAreaInfo so the label always matches the client's own
    -- current locale instead of whatever locale this data was generated in.
    -- (TWM_PoiAreasOfMap: with a terrain swap on, the swap's changes too: New Avalon, the new Tyr's Hand)
    local areas = TWM_PoiAreasOfMap(map);
    if(type(areas) == "table") then
        for h,v in ipairs(areas) do
            local x,y = TWM_Big2Mini_Coord(v[3],v[4]);

            -- {nil, nil, nil, nil, kind (-4: a settlement's exclamation mark), the AreaID, map, Big x, Big y}
            TWMPoints_AddPoint(nil, "landmarks", Twm_areadb[v[1]] or v[2], x, y, nil, {nil, nil, nil, nil, -4, v[1], map, v[3], v[4]});
        end
    end
end

-- The tooltip's second line, in gold: the name of the zone the landmark is in (as the area tooltip has,
-- AreaMap.lua), unless it is the landmark's own name.
function set.legendhint(dat)
    local u = dat.userdat;
    if(not u[7]) then return nil; end
    local zoneName = TWM_ZoneNameOfAreaAtBig(u[6], u[7], u[8], u[9]);
    if(zoneName and zoneName ~= dat.name) then return zoneName; end
end

-- With Shift held, a hovered landmark has its area outlined (AreaMap.lua), wherever the icon stands in it.
function set.onhover(dat, hovered)
    local area = dat.userdat[6];
    if(not area) then return; end
    if(hovered) then
        TWM_HoveredAreaID = area;
    elseif(TWM_HoveredAreaID == area) then
        TWM_HoveredAreaID = nil;
    end
end

function set.setuppoint(point, env, dat)
    local text, bg = point.Foreground, point.Icon;
    local iconsize = env.iconsize;
    local kind = dat.userdat[5];

    local r, g, b = 0.2, 0.6, 1;
    local bgtextname = "Interface\\AddOns\\TerrainWorldMap\\images\\Icons\\Icon-Circle";

    if(kind == -4) then
        r, g, b = 0.3, 0.8, 1;
        bgtextname = "Interface\\AddOns\\TerrainWorldMap\\images\\Icons\\Icon-Exclaim";
    end

    point:Show();
    point:SetOffset(dat.x, dat.y);
    text:SetText("");

    bg:Show();
    bg:SetHeight(iconsize);
    bg:SetWidth(iconsize);
    bg:SetTexture(bgtextname, nil, nil, "NEAREST");
    bg:SetTexCoord(0, 1, 0, 1);
    bg:SetVertexColor(r, g, b, 1);
end

function set.setuplegend(point, env, dat)
    env.iconsize = 16;
    set.setuppoint(point, env, dat);

    point.Text:SetText(dat.name);
end

function set.configmenu(menu, name, lm)
    TWM_AddPointToggle(menu, lm, name, TWM_OPTIONS_SHOW_LANDMARKS);
end

TWMPoints_RegisterSet(set);
