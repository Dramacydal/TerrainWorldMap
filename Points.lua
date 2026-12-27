
-- Frame levels reserved above ViewFrame for the WMO overlay's per-group
-- frames (TerrainWorldMap.lua, TWM_WMOOverlay_Update): one frame per group,
-- level = ViewFrame + 1 + draw rank, so the stacking order is unlimited
-- (draw sublevels only give 16 steps). Every other ViewFrame child (point
-- markers, buttons, flight paths) is lifted above that range by this amount.
TWM_WMO_FRAME_BAND = 600;

-- The color escape of a "Click: ..." line in a marker's tooltip (a set's legendhint).
TWM_TOOLTIP_CLICK_HINT_COLOR = "|cff9d9d9d";

local sets = {};
local frames = {};

-- state function
local current_locx_xact, current_locy_xact; -- where the last full layout was done
local view_x, view_y; -- where the view is (see TWMPoints_GetCurrentView)
local current_frame, current_viewframe;
local binsert;

local nilfunc = function () end
local emptylist = {};

-- default on-map icon size in pixels at the IconSize option's neutral value (1.0)
local TWM_ICON_BASE_SIZE = 14;

-- Follow mode (TWMFrameTemplate:FollowTick) and dragging the map: icons are
-- anchored to a pan anchor frame, so small view moves cost one SetPoint
-- instead of a full icon layout. The full layout reruns once the view drifts
-- FOLLOW_REFRESH_PX from the last layout; culling uses a FOLLOW_MARGIN_PX
-- border so nothing pops in at the edges in between. The same distances are
-- used for the culled WMO tiles of a continent (TerrainWorldMap.lua).
TWM_PAN_MARGIN_PX = 192;
TWM_PAN_REFRESH_PX = 96;
local FOLLOW_MARGIN_PX = TWM_PAN_MARGIN_PX;
local FOLLOW_REFRESH_PX = TWM_PAN_REFRESH_PX;

-- The ViewFrame of the map frame named `lm`, looked up once: building the name and going through
-- _G on every call makes garbage, and this runs for every marker move.
local viewframes = {};
local function GetViewFrame(lm)
    local vf = viewframes[lm];
    if(not vf) then
        vf = _G[lm.."ViewFrame"];
        viewframes[lm] = vf;
    end
    return vf;
end

local function UsesPanning(frame)
    local vf = GetViewFrame(frame:GetName());
    return frame.followMode or vf.dragme or vf.inertia;
end

local function GetPanAnchor(vf)
    local a = vf.panAnchor;
    if(not a) then
        a = CreateFrame("Frame", nil, vf);
        a:SetSize(1, 1);
        vf.panAnchor = a;
    end
    return a;
end

-- Size of one physical screen pixel in vf's own coordinate units: the screen
-- is UIParent:GetHeight() units tall at UIParent's effective scale, physH
-- pixels tall in reality.
local function GetPixelSize(vf)
    if(not (vf and GetPhysicalScreenSize)) then return nil; end
    local _, physH = GetPhysicalScreenSize();
    local es = vf:GetEffectiveScale();
    if(not physH or physH <= 0 or es <= 0) then return nil; end
    return UIParent:GetHeight() * UIParent:GetEffectiveScale() / physH / es;
end

-- Rounds an offset to whole physical pixels. Icons are placed at fractional
-- offsets, and the client's pixel snapping then rounds their edges differently
-- from position to position, so an icon's size jitters by 1px while the map
-- moves; on a pixel-aligned position the rounding is always the same.
-- `origin` (the view's own screen coordinate on that axis) makes the result
-- land on the screen's pixel grid, not just the view's: the view's edge itself
-- is usually between two pixels. Without it the offset is only rounded to a
-- pixel multiple (the pan anchor, which must keep the icons' alignment).
local function SnapToPixel(v, pixel, origin)
    if(not pixel) then return v; end
    origin = origin or 0;
    return math.floor((origin + v) / pixel + 0.5) * pixel - origin;
end

function TWM_GetPixelSize(vf)
    return GetPixelSize(vf);
end

-- Places `point` (size iconsz) at the exact center of the view, pixel-aligned.
-- Used for the followed unit's marker, which must not move relative to the
-- screen while the map scrolls under it.
function TWMP_CenterOnView(point, vf, iconsz)
    local pixel = GetPixelSize(vf);
    -- no ClearAllPoints: a point has only this one anchor, and SetPoint replaces it
    point:SetPoint("TOPLEFT", vf, "TOPLEFT",
        SnapToPixel(vf:GetWidth()/2 - iconsz/2, pixel, vf:GetLeft()),
        SnapToPixel(-(vf:GetHeight()/2 - iconsz/2), pixel, vf:GetTop()));end

-- Icon size in view units, a whole number of physical pixels so both edges
-- of an icon sit on the pixel grid (see SnapToPixel).
-- `fixed`: a size in pixels that the IconSize option does not scale (a point's `fixedsize` option).
function TWM_GetIconSize(lm, fixed)
    local size = fixed or TWM_ICON_BASE_SIZE * (TWMOption.Frames[lm].IconSize or 1);
    local pixel = GetPixelSize(GetViewFrame(lm));
    if(not pixel) then return size; end
    return math.max(pixel, SnapToPixel(size, pixel));
end

local function PointIconSize(point, lm)
    local options = point.dat and point.dat.options;
    return TWM_GetIconSize(lm, options and options.fixedsize);
end

-- A point with the `smooth` option moves in steps smaller than a screen pixel (a marker that moves
-- all the time, the player's arrow): it is placed at its exact position instead of one rounded to
-- whole pixels (a slow drift along one axis would otherwise show as a jump every few frames), and
-- its icon is drawn without the client's snapping of textures to the pixel grid.
local function IsSmoothPoint(point)
    local options = point.dat and point.dat.options;
    return options and options.smooth or false;
end

local function SetPointSmooth(point, smooth)
    point.twmSmooth = smooth;
    local icon = point.Icon;
    if(not icon.SetSnapToPixelGrid) then return; end
    if(smooth) then
        if(point.twmSnap == nil) then
            point.twmSnap, point.twmSnapBias = icon:IsSnappingToPixelGrid(), icon:GetTexelSnappingBias();
        end
        icon:SetSnapToPixelGrid(false);
        icon:SetTexelSnappingBias(0);
    elseif(point.twmSnap ~= nil) then
        icon:SetSnapToPixelGrid(point.twmSnap);
        icon:SetTexelSnappingBias(point.twmSnapBias);
    end
end

function TWMPoints_RegisterSet(set)
    sets[set.name] = set;
end

-- Makes the points of TWMFrame again (for a set whose points follow something that changes, like the
-- TomTom waypoints or the corpse): once however many calls come in a row, and a closed window does
-- it when it is opened next.
local refreshQueued, refreshDue, refreshHooked;

function TWMPoints_RefreshLater()
    if(refreshQueued) then return; end
    refreshQueued = true;
    C_Timer.After(0, function()
        refreshQueued = false;
        if(not TWMFrame) then return; end
        if(not refreshHooked) then
            refreshHooked = true;
            TWMFrame:HookScript("OnShow", function()
                if(refreshDue) then
                    refreshDue = false;
                    TWMPoints_ForceUpdate(TWMFrame);
                end
            end);
        end
        if(TWMFrame:IsShown()) then
            TWMPoints_ForceUpdate(TWMFrame);
        else
            refreshDue = true;
        end
    end);
end

function TWMPoints_RegisterFrame(a)
    frames[a] = 0;
end

function TWMPoints_ForceUpdate(frame)
    if( not frame) then
        for h,v in pairs(frames) do
            TWMPoints_OnMapChange(_G[h]);
        end
    else
        TWMPoints_OnMapChange(frame);
    end
end

function TWMPoints_OnMapChange(frame)
    local lm = frame:GetName();

    -- clear all points
    local h = 1;
    while h > 0 do
        local point = _G[lm.."Point"..h];
        if(point) then
            point:Clear();
            h = h + 1;
        else
            h = 0;
        end
    end

    local pd_resetlist = _G[frame.TWM_PD_ResetList];
    if(pd_resetlist) then pd_resetlist(); end

    -- store all points for this map
    frame.points = {};
    current_frame = frame;
    for h,v in pairs(sets) do
        if(v.getpoints) then
            v.getpoints(h, TWMOption.Frames[lm].Map);
        end
    end

    -- handle mobile points here to.
    -- Keep in mind, mobile points shouldn't be updated here specifically,
    -- but it gets the job done.
    frame.mobilepoints = {};
    frame.nextmobilepoint = 1;
    if(frame.mobilepointframes == nil) then frame.mobilepointframes = {} end
    for h,v in pairs(sets) do
        if(v.getmobilepoints) then
            v.getmobilepoints(h, frame);
        end
    end

    -- Hide mobile points left over on a different map (e.g. a raid member
    -- who isn't on the map currently being shown) -- comparing against the
    -- map actually being displayed, not the point's own last-known map.
    for id,mp in pairs(frame.mobilepoints) do
        if(mp.locmap ~= TWMOption.Frames[lm].Map) then
            mp:Hide();
        end
    end

    -- force update
    frame.yap_lastx = nil;
    TWMPoints_OnMove(frame, unpack(TWMOption.Frames[lm].Location));
end

-- Moves the pan anchor to the view's offset from the last full layout
-- (frame.yap_lastx/y); false when the drift is too large and a full
-- TWMPoints_Update is due.
function TWMPoints_Pan(frame, x, y)
    local z = frame:GetZoom();
    local dx, dy = (x - frame.yap_lastx) * z, (y - frame.yap_lasty) * z;
    if(math.abs(dx) > FOLLOW_REFRESH_PX or math.abs(dy) > FOLLOW_REFRESH_PX) then
        return false;
    end

    local vf = GetViewFrame(frame:GetName());
    local pixel = GetPixelSize(vf);
    local pa = GetPanAnchor(vf);
    pa:ClearAllPoints();
    pa:SetPoint("TOPLEFT", vf, "TOPLEFT", SnapToPixel(-dx, pixel), SnapToPixel(dy, pixel));

    if(TWM_FlightPaths_OnPointsUpdate) then
        TWM_FlightPaths_OnPointsUpdate(frame, x, y);
    end
    if(TWM_AreaOutline_OnPointsUpdate) then
        TWM_AreaOutline_OnPointsUpdate(frame, x, y);
    end
    return true;
end

function TWMPoints_OnMove(frame, x, y, forceupdate)
    local lm = frame:GetName();

    if(frames[lm] == 0) then
        frames[lm] = 1;
        return TWMPoints_OnMapChange(frame);
    end

    view_x, view_y = x, y;

    -- if we have run at this x, y coord recently, don't do it again --
    -- unless forceupdate is set (e.g. a window resize: the map center (x,y)
    -- doesn't change, but the viewport's own pixel size did, which changes
    -- which points actually fall inside it -- see TWMPoints_Update's own
    -- viewport-bounds culling).
    if(not forceupdate and frame.yap_lastx == x and frame.yap_lasty == y) then
        -- no change
        return;
    end

    if(UsesPanning(frame) and not forceupdate and frame.yap_lastx and TWMPoints_Pan(frame, x, y)) then
        return;
    end

    -- update normal points and unit points
    TWMPoints_Update(frame, x, y);
--    TWMPoints_UpdateP(frame);

    -- hide/update mobile points as needed
    for id,mp in pairs(frame.mobilepoints) do
        if(mp:IsShown()) then
            mp:Update(frame);
        end
    end

    frame.yap_lasty = y;
    frame.yap_lastx = x;
end

function TWMPoints_OnUpdate(frame, ela) 
    local lm = frame:GetName();

    for h,v in pairs(sets) do
        if(v.OnUpdate) then
            v.OnUpdate(h, frame, ela);
        end
    end
end

function TWMPoints_Update(frame, x, y)
    local lm = frame:GetName();
    local flr,cei=math.floor,math.ceil;
    local z = frame:GetZoom();
    local hpoint = 1;
    local legend = {};
    
    if(x == nil) then
        x = TWMOption.Frames[lm].Location[1];
        y = TWMOption.Frames[lm].Location[2];
    end
    current_locx_xact = x;
    current_locy_xact = y;
    view_x, view_y = x, y;

    current_frame = frame;
    current_viewframe = GetViewFrame(lm);

    -- ensure that we have loaded the points already
    if(frame.points == nil) then
        return TWMPoints_OnMapChange(frame);
    end

    -- clear all points
    for h, point in ipairs(frame.pointframes) do
        if(point and point:IsShown()) then
            point:Clear();
        end
    end

    -- init vispoints
    frame.vispoints = {};
    for h,v in pairs(sets) do
        frame.vispoints[h] = {};
    end

    -- every icon is positioned relative to the pan anchor, reset to the view origin here
    local pa = GetPanAnchor(current_viewframe);
    pa:ClearAllPoints();
    pa:SetPoint("TOPLEFT", current_viewframe, "TOPLEFT", 0, 0);

    -- fill vispoints
    local mg = UsesPanning(frame) and FOLLOW_MARGIN_PX/z or 0;
    local minx, miny = x - mg, y - mg;
    local maxx = x + current_viewframe:GetWidth()/z + mg;
    local maxy = y + current_viewframe:GetHeight()/z + mg;
    for xv = flr(minx),cei(maxx),1 do
        if(frame.points[xv] ~= nil) then
            for yv = flr(miny),cei(maxy),1 do
                if(frame.points[xv][yv] ~= nil) then
                    for k,vv in pairs(frame.points[xv][yv]) do
                        if(vv.x > minx and vv.y > miny and
                                vv.x < maxx and vv.y < maxy) then
                            binsert(frame.vispoints[vv.setname], vv);
                        end
                    end
                end
            end
        end
    end

    local env = {
        current_lm = lm,
        current_frame = current_frame,
        zoom = z,
        iconsize = TWM_GetIconSize(lm)
    };

    -- draw visible points
    frame._common_pd = {};
    local id = 1;
    for hset,set in pairs(frame.vispoints) do
        local showornotfunc = sets[hset].showme;
        local pointfunc = sets[hset].setuppoint;
        local legendfunc = sets[hset].setuplegend;

        for hval,val in pairs(set) do
            local point = TWMPoints_GetPoint(frame, hpoint);
            local showmemaybe = 
                (not showornotfunc and not TWMOption.Frames[lm].PointCfg[val.setsubname]) or
                (showornotfunc and showornotfunc(val, lm) );
            

            if(point and showmemaybe) then

                if(not val.options.commonpd) then
                    val.id = id;
                    id = id + 1;
                end

                point:Clear();
                point:Show();

                -- this gets changed around a lot
                env.iconsize = TWM_GetIconSize(lm);

                -- point's own hit-test area must track the icon size too --
                -- it's created at a fixed 16x16 (see TWMPoints_GetPoint) and
                -- each set's setuppoint only resizes the child Icon texture,
                -- so a bigger-than-default icon size left the mouseover/
                -- tooltip area stuck at the icon's original top-left corner.
                point:SetWidth(env.iconsize);
                point:SetHeight(env.iconsize);

                -- call functions
                point.dat = val;
                if(pointfunc) then
                    pointfunc(point, env, val);
                end
            elseif(point) then
                hpoint = hpoint-1;
            end

            hpoint = hpoint + 1;
        end
    end

    -- Optional hook (FlightPaths.lua) -- not every build/config has it, so
    -- only call if it's actually loaded.
    if(TWM_FlightPaths_OnPointsUpdate) then
        TWM_FlightPaths_OnPointsUpdate(frame, x, y);
    end
    if(TWM_AreaOutline_OnPointsUpdate) then
        TWM_AreaOutline_OnPointsUpdate(frame, x, y);
    end
end

-- Exposes the view as it is NOW -- (frame, viewport-topleft-x, viewport-topleft-y), as last given to
-- TWMPoints_OnMove or TWMPoints_Update -- so FlightPaths.lua can redraw just the flight-path
-- lines (e.g. on hover start/stop) without forcing a full point recompute. Not
-- current_locx_xact: that is where the last FULL layout was done, and while the view pans (a drag,
-- follow mode: TWMPoints_Pan) it can be up to FOLLOW_REFRESH_PX behind the view, which put the lines
-- that far from where they belong until the next pan tick.
function TWMPoints_GetCurrentView()
    return current_frame, view_x, view_y;
end

function TWMPoints_GetPoint(frame, id)
    -- does point exist??
    if(frame.pointframes[id]) then
        return frame.pointframes[id];
    end

    if(id > 4096) then
        -- this is too big by far
        return;
    end

    -- create
    local viewframe = _G[frame:GetName().."ViewFrame"];
    local f = CreateFrame("Button");

    f:SetHeight(16);
    f:SetWidth(16);
    f:SetParent(viewframe);
    f:EnableMouse(true);
    TWMP_EnableDragThrough(f, viewframe);

    f.Icon = f:CreateTexture(nil, "OVERLAY");
    f.Icon:SetPoint("TOPLEFT", f);

    f.Foreground = f:CreateFontString(nil, "ARTWORK");
    f.Foreground:SetFontObject(GameFontHighlight);
    f.Foreground:SetTextColor(0, 0, 0);
    f.Foreground:SetShadowOffset(-1, 0);
    f.Foreground:SetPoint("TOPLEFT", f);

    f:SetFrameLevel(f:GetFrameLevel() + 4 + TWM_WMO_FRAME_BAND);
    f.Clear = TWMP_Clear;
    f.SetOffset = TWMP_SetOffset;

    f:SetScript("OnEnter", TWMP_OnEnter);
    f:SetScript("OnLeave", TWMP_OnLeave);

    frame.pointframes[id] = f;
    return f;
end

function TWMPoints_AllocMobilePoint(frame, id)
    -- does point exist??
    if(frame.mobilepointframes[id]) then
        return frame.mobilepointframes[id];
    end

    if(id > 1024) then
        -- this is too big by far
        return;
    end

    -- create
    local viewframe = _G[frame:GetName().."ViewFrame"];
    local f = CreateFrame("Button");

    f:SetHeight(16);
    f:SetWidth(16);
    f:SetParent(viewframe);
    f:EnableMouse(true);
    TWMP_EnableDragThrough(f, viewframe);

    f.Icon = f:CreateTexture(nil, "OVERLAY");
    f.Icon:SetPoint("TOPLEFT", f);

    f.Foreground = f:CreateFontString(nil, "ARTWORK");
    f.Foreground:SetFontObject(GameFontHighlight);
    f.Foreground:SetTextColor(0, 0, 0);
    f.Foreground:SetShadowOffset(-1, 0);
    f.Foreground:SetPoint("TOPLEFT", f);

    f:SetFrameLevel(f:GetFrameLevel() + 4 + TWM_WMO_FRAME_BAND);
    f.Clear = TWMP_Clear;
    f.SetOffset = TWMP_SetOffset;
    f.Update = TWMMP_Update;

    f:SetScript("OnEnter", TWMP_OnEnter);
    f:SetScript("OnLeave", TWMP_OnLeave);

    frame.mobilepointframes[id] = f;
    return f;
end

-- The markers' tooltip is the game's own GameTooltip, at the cursor. The sets' legend functions still fill
-- the rows of the (never shown) TWMTooltip frame -- the icon, the text -- and ShowMarkerTooltip copies them
-- into GameTooltip: the text with a blank inline texture in front (the room of the icon column), and the
-- icon as a texture of ours laid over that room (an inline texture could not be tinted or cropped).
local TOOLTIP_SPACER_PATH = "|TInterface\\AddOns\\TerrainWorldMap\\images\\Icons\\Icon-Blank:16:";
local TOOLTIP_SPACER_WIDTH = 22;
local tooltipIcons, tooltipIconFrame = {}, nil;

-- The inline texture is not the same width in every font (the header line's was wider than the other lines'
-- by a third: the names did not line up). So the width the escape is given is worked out for each font from
-- what the font really makes of it: two widths measured, a straight line through them.
local spacerMeasurer;
local spacerEscapes = {};

local function SpacerEscape(fontObject)
    local key = fontObject or false;
    local escape = spacerEscapes[key];
    if(escape) then return escape; end

    local width = TOOLTIP_SPACER_WIDTH;
    if(fontObject) then
        spacerMeasurer = spacerMeasurer or UIParent:CreateFontString(nil, "ARTWORK");
        spacerMeasurer:SetFontObject(fontObject);
        spacerMeasurer:SetText(TOOLTIP_SPACER_PATH .. "22|t");
        local wide = spacerMeasurer:GetStringWidth();
        spacerMeasurer:SetText(TOOLTIP_SPACER_PATH .. "11|t");
        local narrow = spacerMeasurer:GetStringWidth();
        local slope = (wide - narrow) / 11;
        if(slope > 0.1) then
            width = (TOOLTIP_SPACER_WIDTH - (wide - slope * 22)) / slope;
            width = math.min(60, math.max(1, math.floor(width * 10 + 0.5) / 10));
        end
    end
    escape = TOOLTIP_SPACER_PATH .. width .. "|t";
    spacerEscapes[key] = escape;
    return escape;
end

-- The lines given the title font (every marker name but the first, which SetText makes a title); the body
-- font is put back when the tooltip is cleared, so another tooltip's line does not keep ours.
local titleLines = {};

local function HideTooltipIcons()
    for _, texture in ipairs(tooltipIcons) do texture:Hide(); end
    for i = #titleLines, 1, -1 do
        _G["GameTooltipTextLeft" .. titleLines[i]]:SetFontObject(GameTooltipText);
        titleLines[i] = nil;
    end
end

local function TooltipIcon(i)
    if(not tooltipIconFrame) then
        tooltipIconFrame = CreateFrame("Frame", nil, GameTooltip);
        GameTooltip:HookScript("OnTooltipCleared", HideTooltipIcons);
    end
    local texture = tooltipIcons[i];
    if(not texture) then
        texture = tooltipIconFrame:CreateTexture(nil, "OVERLAY");
        tooltipIcons[i] = texture;
    end
    return texture;
end

-- Copies what a row's Icon shows (a texture file or an atlas, its crop and tint) to `texture`; false where it
-- shows nothing (a hint row).
local function CopyRowIcon(texture, icon)
    local atlas = icon.GetAtlas and icon:GetAtlas();
    if(atlas) then
        texture:SetAtlas(atlas, false);
    else
        local file = icon:GetTexture();
        if(not file) then return false; end
        texture:SetTexture(file);
        texture:SetTexCoord(icon:GetTexCoord());
    end
    texture:SetVertexColor(icon:GetVertexColor());
    texture:SetSize(icon:GetWidth(), icon:GetHeight());
    return true;
end

local function HideMarkerTooltip(tooltip)
    local owner = tooltip.tipOwner;
    tooltip.tipOwner = nil;
    if(owner and GameTooltip:IsOwned(owner)) then GameTooltip:Hide(); end
end

-- Where the tooltip is drawn (the option "Tooltip position"): the corner of the tooltip that is held at a
-- distance from the cursor, and which way that distance goes. "CURSOR" (above the cursor) is the game's own
-- ANCHOR_CURSOR, which follows the cursor itself; the others are placed from here, every tick.
TWM_TOOLTIP_POSITION_DEFAULT = "TOPLEFT";
local TOOLTIP_CORNERS = {
    -- (the pointer's arrow is to the right of and below its tip: to the right the tooltip is kept clear of it)
    TOPLEFT = {"BOTTOMRIGHT", -4, 4},
    TOPRIGHT = {"BOTTOMLEFT", 4, 4},
    BOTTOMLEFT = {"TOPRIGHT", -4, -4},
    BOTTOMRIGHT = {"TOPLEFT", 24, -24},
};

local function TooltipCorner()
    return TOOLTIP_CORNERS[TWMOption and TWMOption.TooltipPosition or TWM_TOOLTIP_POSITION_DEFAULT];
end

-- Placing a cursor tooltip (the markers', and the area tooltip's in AreaMap.lua): TWM_PlaceTooltip is also
-- called every tick while one is shown, the corner positions follow the cursor from there.
function TWM_PlaceTooltip(owner)
    local corner = TooltipCorner();
    if(not corner or not owner or not GameTooltip:IsOwned(owner)) then return; end
    local scale = UIParent:GetEffectiveScale();
    local cx, cy = GetCursorPosition();
    GameTooltip:ClearAllPoints();
    GameTooltip:SetPoint(corner[1], UIParent, "BOTTOMLEFT", cx / scale + corner[2], cy / scale + corner[3]);
end

function TWM_SetTooltipOwner(owner)
    GameTooltip:SetOwner(owner, TooltipCorner() and "ANCHOR_NONE" or "ANCHOR_CURSOR");
    TWM_PlaceTooltip(owner);
end

local function ShowMarkerTooltip(tooltip)
    local owner = tooltip.points[1];
    TWM_SetTooltipOwner(owner);
    tooltip.tipOwner = owner;

    local icons = 0;
    for i = 1, tooltip.nextfree - 1 do
        local row = tooltip.lines[i];
        local text = row.Text:GetText() or "";
        if(i == 1) then
            GameTooltip:SetText(SpacerEscape(GameTooltipHeaderText) .. text, 1, 1, 1);
        elseif(i <= tooltip.nameRows) then
            -- the name of another marker under the cursor: a title as well
            GameTooltip:AddLine(SpacerEscape(GameTooltipHeaderText) .. text, 1, 1, 1);
            local lineIndex = GameTooltip:NumLines();
            _G["GameTooltipTextLeft" .. lineIndex]:SetFontObject(GameTooltipHeaderText);
            titleLines[#titleLines + 1] = lineIndex;
        else
            GameTooltip:AddLine(SpacerEscape(GameTooltipText) .. text, 1, 1, 1);
        end

        local texture = TooltipIcon(icons + 1);
        if(CopyRowIcon(texture, row.Icon)) then
            icons = icons + 1;
            texture:ClearAllPoints();
            texture:SetPoint("LEFT", _G["GameTooltipTextLeft" .. GameTooltip:NumLines()], "LEFT", (16 - texture:GetWidth()) / 2, 0);
            texture:Show();
        end
    end
    for i = icons + 1, #tooltipIcons do tooltipIcons[i]:Hide(); end
    GameTooltip:Show();
end

function TWMPoints_UpdateTooltip(frame, tooltip, point, op)
    local dat = point.dat;
    local lm = frame:GetName();

    if(not tooltip.points) then
        tooltip.points = {};
    end
    if(not tooltip.hideHooked) then
        -- the window going takes its tooltip with it
        tooltip.hideHooked = true;
        frame:HookScript("OnHide", function() HideMarkerTooltip(tooltip); end);
    end

    if(op == "add") then
        if(point.intooltip == nil) then
            tinsert(tooltip.points, point);

            point.intooltip = 1;
        end
    elseif(op == "remove") then
        for h,v in ipairs(tooltip.points) do
            if(v == point) then
                tremove(tooltip.points, h);
                break;
            end
        end

        point.intooltip = nil;
    else
        -- ???
    end

    local env = {
        current_lm = lm,
        current_frame = frame,
        zoom = frame:GetZoom(),
 	iconsize = 14,
        islegend = true,
    };

    if(tooltip.points[1]) then
        local vf = GetViewFrame(lm);
        tooltip:Clear();
        tooltip.nameRows = 0; -- the rows that are marker names (the rest are hints), see ShowMarkerTooltip
        for h,point in ipairs(tooltip.points) do
            local legendfunc = sets[point.dat.setname].setuplegend;
            if(legendfunc) then
                local legend = tooltip:GetNext();
                legendfunc(legend, env, point.dat);
                tooltip.nameRows = tooltip.nameRows + 1;
            end
            -- tooltip:AddDataPoint(point.dat.name);
        end

        -- The hint rows (a set's optional legendhint(dat)) under the legend, aligned with the
        -- names, for the first point that has one. A string is one row in gold; a list of
        -- strings is a row each, with the colors they carry. The color is an escape, not
        -- SetTextColor, because legend rows are pooled.
        -- (A set with `legendhintall` gives its hint for every one of its points that is in the
        -- tooltip, e.g. several routes' markers close together; the others only for the first.)
        local hinted;
        for _, point in ipairs(tooltip.points) do
            local set = sets[point.dat.setname];
            local hint = set.legendhint and (set.legendhintall or not hinted) and set.legendhint(point.dat);
            if(hint) then
                if(type(hint) ~= "table") then hint = {"|cffffd100" .. hint .. "|r"}; end
                for _, text in ipairs(hint) do
                    local row = tooltip:GetNext();
                    if(not row) then break; end
                    row.Icon:SetTexture(nil);
                    row.Foreground:SetText("");
                    row.Text:SetText(text);
                    row:Show();
                end
                if(not set.legendhintall) then hinted = true; end
            end
        end
        ShowMarkerTooltip(tooltip);
    else
        HideMarkerTooltip(tooltip);
    end
end

function TWMPoints_showmeornot(frame, val)
    local showornotfunc = sets[val.setname].showme;

    if(type(frame) ~= "string") then
        frame = frame:GetName();
    end

    return
        (not showornotfunc and not TWMOption.Frames[frame].PointCfg[val.setsubname]) or
         (showornotfunc and showornotfunc(val, frame) );
end

---
--- point OO implementation
---

-- Point icons are mouse-enabled Buttons (needed for TWMP_OnEnter's hover
-- tooltip) sitting on top of the ViewFrame at a higher frame level -- so a
-- drag that starts with the cursor over an icon never reaches the
-- ViewFrame's own OnDragStart (TWMFrameViewTemplate in Templates.xml),
-- meaning the map silently failed to pan whenever a click-drag happened to
-- start on a marker.
--
-- Deliberately does NOT use RegisterForDrag/OnDragStart/OnDragStop on the
-- icon itself: point icons are pooled and get recycled (TWMP_Clear, which
-- calls :Hide()) for a different point mid-pan as the view moves -- and WoW
-- silently cancels an in-progress drag gesture the moment the frame that
-- started it gets hidden. That produced exactly the observed bug: one
-- pixel of movement (the first OnUpdate tick), then nothing for the rest of
-- the hold, because the icon got recycled out from under the still-held
-- gesture. Starting on plain OnMouseDown instead, with the stop condition
-- polled from the ViewFrame's own OnUpdate (see TWMFrameViewFrame_OnDrag)
-- rather than an OnDragStop tied to this specific icon, makes the drag's
-- lifetime independent of whether this icon frame still exists.
--
-- A click that did not move (TWM_CLICK_MAX_MOVE screen pixels) is passed to the set's
-- optional onclick(dat, frame) (left button) or onrightclick(dat, frame, point) (right button).
TWM_CLICK_MAX_MOVE = 4;

function TWMP_EnableDragThrough(point, viewframe)
    point:SetScript("OnMouseDown", function(self, button)
        if(button == "LeftButton" or button == "RightButton") then
            viewframe.dragme = true;
            viewframe.inertia = nil; -- a new grip stops the map still gliding (TWMFrameViewFrame_OnInertia)
            twm_lastdragx = nil;
            twm_lastdragy = nil;
            self.downX, self.downY = GetCursorPosition();
            self.downButton = button;
        end
    end);
    point:SetScript("OnMouseUp", function(self, button)
        local dx, dy, downButton = self.downX, self.downY, self.downButton;
        self.downX, self.downY, self.downButton = nil, nil, nil;
        if(button ~= downButton or not dx or not self.dat) then return; end

        local x, y = GetCursorPosition();
        if(math.abs(x - dx) > TWM_CLICK_MAX_MOVE or math.abs(y - dy) > TWM_CLICK_MAX_MOVE) then return; end

        local set = sets[self.dat.setname];
        if(not set) then return; end
        if(button == "LeftButton" and set.onclick) then
            set.onclick(self.dat, viewframe:GetParent());
        elseif(button == "RightButton" and set.onrightclick) then
            set.onrightclick(self.dat, viewframe:GetParent(), self);
        end
    end);
end

function TWMP_Clear(point)
    point.hovered = nil;
    point:Hide();
    point:ClearAllPoints();
    point:SetPoint("TOPLEFT", point:GetParent());
    point.Icon:SetTexture(nil);
    point.Icon:SetTexCoord(0, 1, 0, 1);
    point.Foreground:SetText("");

    -- Resets back to the same baseline TWMPoints_GetPoint/TWMPoints_AllocMobilePoint
    -- set at creation -- pooled icon frames are reused across different
    -- point types redraw to redraw, so a set that bumps this higher (e.g.
    -- sets/flightmasters.lua, to always draw above every other marker type)
    -- must not leave that raised level stuck on the frame the next time
    -- it's recycled for some other, non-elevated point type.
    point:SetFrameLevel(point:GetParent():GetFrameLevel() + 4 + TWM_WMO_FRAME_BAND);
end

function TWMP_SetOffset(point, x, y) 
    local z = current_frame:GetZoom();
    local lm = current_frame:GetName();
    local iconsz = PointIconSize(point, lm);

    -- a smooth point is placed exactly, see SetPointSmooth
    local pixel = not IsSmoothPoint(point) and GetPixelSize(current_viewframe) or nil;
    -- no ClearAllPoints: a point has only this one anchor, and SetPoint replaces it
    point:SetPoint("TOPLEFT", GetPanAnchor(current_viewframe), "TOPLEFT",
           SnapToPixel(-(current_locx_xact - x)*z - iconsz/2, pixel, current_viewframe:GetLeft()),
           SnapToPixel((current_locy_xact - y)*z + iconsz/2, pixel, current_viewframe:GetTop()));
end

-- WoW: Forever (patch 12.1.5) removed the old global MouseIsOver(frame)
-- entirely (along with several other legacy convenience globals) -- every
-- client this addon supports, Forever included, has always had the
-- equivalent Region:IsMouseOver() method, so that's tried first; the
-- global is only a fallback in case some future/older client turns out to
-- be missing the method instead (belt and suspenders, same guarded-API
-- pattern as Templates.xml's SetClipsChildren check).
local function TWM_IsMouseOverFrame(frame)
    if(frame.IsMouseOver) then
        return frame:IsMouseOver();
    end
    return MouseIsOver(frame);
end

function TWMP_OnEnter(self)
    local vf = self:GetParent();
    local f = vf:GetParent();
    local tp = _G[f.hoverTooltip];

    self.hovered = true;
    vf.inpoint = true;
    if(tp and tp.knownshownlines == nil) then
        tp.knownshownlines = 0;
    end

end

function TWMP_OnLeave(self)
    self.hovered = nil;
end

-- The client's own hit test (OnEnter/OnLeave) and Region:IsMouseOver()
-- can disagree by a pixel at the icon's edge. Polling on IsMouseOver alone
-- then found "nothing hovered" right after OnEnter, dropped vf.inpoint and
-- stopped polling, so the tooltip never appeared until the cursor left and
-- re-entered. `hovered` (set by OnEnter, cleared by OnLeave) counts too.
local function TWM_IsPointHovered(point)
    return TWM_IsMouseOverFrame(point) or (point.hovered and point:IsShown());
end


function TWMFrameViewFrame_UpdatePointTooltip(self)
    local f = self:GetParent();
    local tp = _G[f.hoverTooltip];

    for h,v in pairs(f.pointframes) do
        if(v.intooltip and not TWM_IsPointHovered(v)) then
            TWMPoints_UpdateTooltip(f, tp, v, "remove");
            tp.knownshownlines = tp.knownshownlines - 1;

            -- Hovering off a flight master's icon stops the hover-preview
            -- flight-path lines (see FlightPaths.lua) it was showing.
            if(v.dat and v.dat.setname == "flightmasters" and TWM_HoveredTaxiNodeID == v.dat.userdat[1]) then
                TWM_HoveredTaxiNodeID = nil;
                if(TWM_FlightPaths_Refresh) then TWM_FlightPaths_Refresh(); end
            end
            -- a set's optional onhover(dat, hovered)
            local hoverSet = v.dat and sets[v.dat.setname];
            if(hoverSet and hoverSet.onhover) then hoverSet.onhover(v.dat, false); end
        elseif(not v.intooltip and TWM_IsPointHovered(v)) then
            TWMPoints_UpdateTooltip(f, tp, v, "add");
            tp.knownshownlines = tp.knownshownlines + 1;

            -- Hovering a flight master's icon starts the hover-preview
            -- flight-path lines to its known neighbors (see FlightPaths.lua;
            -- no-op when "Toggle Flight Paths" already shows everything).
            if(v.dat and v.dat.setname == "flightmasters") then
                TWM_HoveredTaxiNodeID = v.dat.userdat[1];
                if(TWM_FlightPaths_Refresh) then TWM_FlightPaths_Refresh(); end
            end
            local hoverSet = v.dat and sets[v.dat.setname];
            if(hoverSet and hoverSet.onhover) then hoverSet.onhover(v.dat, true); end
        end
    end

    for h,v in pairs(f.mobilepointframes) do
        if(v.intooltip and not TWM_IsPointHovered(v)) then
            TWMPoints_UpdateTooltip(f, tp, v, "remove");
            tp.knownshownlines = tp.knownshownlines - 1;
        elseif(not v.intooltip and TWM_IsPointHovered(v) and v:IsShown()) then
            TWMPoints_UpdateTooltip(f, tp, v, "add");
            tp.knownshownlines = tp.knownshownlines + 1;
        end
    end

    if(tp.knownshownlines == 0) then
        self.inpoint = nil;
    else
        TWM_PlaceTooltip(tp.tipOwner);
    end
end

---
---
---

function TWMPoints_AddPoint(frame, setname, name, x, y, options, userdat)
    local tab = {
        setname = setname,
        name = name,
        x = x, y = y,
        options = options,
        userdat = userdat
    };

    if(tab.options == nil) then
        tab.options = emptylist;
    end

    if(options and options.setsubname) then
        tab.setsubname = options.setsubname;
    else
        tab.setsubname = tab.setname;
    end

    if(type(frame) ~= "table") then
        frame = current_frame;
    end

    local fx = math.floor(x);
    local fy = math.floor(y);

    if(frame.points[fx] == nil) then frame.points[fx] = {}; end
    if(frame.points[fx][fy] == nil) then frame.points[fx][fy] = {}; end

    tinsert(frame.points[fx][fy], tab);
end

function TWMPoints_AddMobilePoint(frame, setname, name, opt, userdat) 
    local tab = {
        setname = setname,
        name = name,
        options = opt,
        userdat = userdat
    };

    if(tab.options == nil) then
        tab.options = emptylist;
    end

    if(options and options.setsubname) then
        tab.setsubname = options.setsubname;
    else
        tab.setsubname = tab.setname;
    end

    if(type(frame) ~= "table") then
        frame = current_frame;
    end

    point = TWMPoints_AllocMobilePoint(frame, frame.nextmobilepoint);
    point.dat = tab; 
    frame.nextmobilepoint = frame.nextmobilepoint + 1;

    frame.mobilepoints[setname..":"..name] = point;
    return #frame.mobilepoints;
end

function TWMPoints_Mobile_SetLocation(setname, name, map, x, y) 
    for framename,v in pairs(frames) do
        local frame = _G[framename];
        if(frame:IsVisible()) then
            local d = frame.mobilepoints[setname..":"..name];
            d.locx = x;
            d.locy = y;
            d.locmap = map;
            -- the followed point is placed by TWMFrameTemplate:FollowTick
            if(not (frame.followMode and frame.opt.track == name)) then
                d:Update(frame);
            end
        end
    end
end

function TWMPoints_SetupMobilePoint(setname, name, itahm, prop, ...)
    local whut;
    
    for framename,v in pairs(frames) do
        local frame = _G[framename];
        -- a frame whose map has not been loaded yet has no mobile points
        local point = frame.mobilepoints and frame.mobilepoints[setname..":"..name];
        if(point) then
            whut = point[itahm];
            whut[prop](whut, ...);
        end
    end
end

function TWMPoints_SetupMobilePointF(frame, setname, name, itahm, prop, ...)
    local whut;

    if(type(frame) ~= "table") then
        frame = current_frame;
    end

    whut = frame.mobilepoints[setname..":"..name][itahm];
    whut[prop](whut, ...);
end

function TWMPoints_HideMobile(setname, name) 
    for framename,v in pairs(frames) do
        local frame = _G[framename];
        local d = frame.mobilepoints[setname..":"..name];
        if(d) then
            -- Also on a frame that is not shown (the party was left while it was closed): the
            -- point must not come back at its last place when the frame is opened.
            d.locmap = nil;
            if(frame:IsVisible()) then
                d:Update(frame);
            else
                d:Hide();
            end
        end
    end
end

function TWMMP_Update(point, frame)
    local zoom = frame:GetZoom();
    local vf = GetViewFrame(frame:GetName());
    local map = frame:GetMap();
    local minx, miny = frame:GetLocation();
    local maxx, maxy = minx + vf:GetWidth()/zoom, miny + vf:GetHeight()/zoom;

    if(map == point.locmap and
            point.locx > minx and point.locx < maxx and
            point.locy > miny and point.locy < maxy) then
        local iconsz = PointIconSize(point, frame:GetName());
        if(point.twmSize ~= iconsz) then
            point.twmSize = iconsz;
            point.Icon:SetWidth(iconsz);
            point.Icon:SetHeight(iconsz);
            -- point's own hit-test area must track the icon size too -- see the
            -- same fix/comment in TWMPoints_Update for the fixed-point case.
            point:SetWidth(iconsz);
            point:SetHeight(iconsz);
        end
        local smooth = IsSmoothPoint(point);
        if(point.twmSmooth ~= smooth) then SetPointSmooth(point, smooth); end
        if(frame.followMode and point.dat and point.dat.name == frame.opt.track) then
            TWMP_CenterOnView(point, vf, iconsz);
        else
            point:SetOffset(point.locx, point.locy);
        end
        point:Show();
    else
        point:Hide();
    end
end


---
--- Options menu (the gear button of the control strip): Options, then
--- one checkbox per point set to control what is shown.
---

-- Called by a set's configmenu: one checkbox that shows/hides the set `name`.
-- PointCfg[name] means "hidden"; the checkbox means "shown".
function TWM_AddPointToggle(menu, lm, name, text)
    menu:CreateCheckbox(text,
        function()
            local cfg = TWMOption.Frames[lm].PointCfg;
            return not (cfg and cfg[name]);
        end,
        function()
            local cfg = TWMOption.Frames[lm].PointCfg;
            cfg[name] = not cfg[name];
            TWMPoints_ForceUpdate(_G[lm]);
        end);
end

-- One row of the menu: the label, the bar, the value (the template's own layout is a 250x40
-- block with the value outside its frame and the steppers on both sides).
local TWM_MENU_SLIDER_WIDTH = 250;
local TWM_MENU_SLIDER_HEIGHT = 24;
local TWM_MENU_SLIDER_VALUE_WIDTH = 36;

-- The window opacity slider (the same value as the Settings slider): Blizzard's own
-- slider template as a menu element.
local function TWM_AddAlphaSlider(root, frame)
    local steps = (TWM_FRAME_ALPHA_MAX - TWM_FRAME_ALPHA_MIN) / TWM_FRAME_ALPHA_STEP;
    local labels = MinimalSliderWithSteppersMixin.Label;
    local sliderOwner = {};

    -- (a menu frame cannot create regions of its own: the template's left and right labels are used)
    root:CreateTemplate("MinimalSliderWithSteppersTemplate"):AddInitializer(function(slider)
        slider.Back:Hide();
        slider.Forward:Hide();
        slider.LeftText:ClearAllPoints();
        slider.LeftText:SetPoint("LEFT");
        slider.RightText:ClearAllPoints();
        slider.RightText:SetPoint("RIGHT");
        slider.Slider:ClearAllPoints();
        slider.Slider:SetPoint("LEFT", slider.LeftText, "RIGHT", 10, 0);
        slider.Slider:SetPoint("RIGHT", slider, "RIGHT", -TWM_MENU_SLIDER_VALUE_WIDTH, 0);

        slider:Init(frame.opt.Alpha, TWM_FRAME_ALPHA_MIN, TWM_FRAME_ALPHA_MAX, steps, {
            [labels.Left] = function() return TWM_OPTIONS_ALPHA; end,
            [labels.Right] = function(value) return string.format("%.2f", value); end,
        });
        -- one callback per frame (the same owner replaces the previous one)
        slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
            frame.opt.Alpha = math.floor(value * 100 + 0.5) / 100;
            frame:ApplyAlpha();
        end, sliderOwner);

        return TWM_MENU_SLIDER_WIDTH, TWM_MENU_SLIDER_HEIGHT;
    end);
end

-- The gear button's tooltip, not shown while its menu is open.
function TWM_ShowOptionsButtonTooltip(self)
    local frame = self;
    while(frame and not frame.SetLocation) do
        frame = frame:GetParent();
    end
    if(frame and frame.optionsMenuOpen) then return; end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM");
    GameTooltip:SetText(TWM_OPTIONSBUTTON);
    GameTooltip:AddLine(TWM_TOOLTIP_OPTIONSMENU, 1, 1, 1, true);
    GameTooltip:Show();
end

function TWM_ShowOptionsMenu(self)
    -- A second click on the button closes the menu: the press has closed it already (a click outside of
    -- a menu does), so this click must not open it again. Told by the two having happened together --
    -- nothing is remembered for a later click.
    if(self.menuPressedAt and self.menuClosedAt and math.abs(self.menuPressedAt - self.menuClosedAt) < 0.1) then
        self.menuPressedAt = nil;
        return;
    end
    local frame = self;
    while(frame and not frame.SetLocation) do
        frame = frame:GetParent();
    end
    local lm = frame:GetName();

    local menu = MenuUtil.CreateContextMenu(self, function(owner, root)
        root:CreateButton(TWM_OPTIONSBUTTON, TWMOption_Toggle);

        if(not (TWMOption.Frames and TWMOption.Frames[lm])) then return; end
        root:CreateDivider();

        local names = {};
        for h, v in pairs(sets) do
            if(v.configmenu) then tinsert(names, h); end
        end
        table.sort(names);
        for _, h in ipairs(names) do
            sets[h].configmenu(root, h, lm);
        end

        -- Only for flavors with underwater tile variants (same as the map button's menu).
        if(TWM_HasNoLiquidData()) then
            root:CreateCheckbox(TWM_MENU_DRAW_UNDERWATER,
                TWM_IsDrawUnderwaterEnabled,
                function() TWM_SetDrawUnderwater(not TWM_IsDrawUnderwaterEnabled()); end);
        end

        root:CreateDivider();
        TWM_AddAlphaSlider(root, frame);
    end);

    -- While the menu is open the window shows its faded look (TWMFrameTemplate:UpdateControlsFade).
    if(menu) then
        frame.optionsMenuOpen = true;
        if(GameTooltip:IsOwned(self)) then GameTooltip:Hide(); end
        menu:SetClosedCallback(function()
            frame.optionsMenuOpen = false;
            self.menuClosedAt = GetTime();
        end);
    end
end

---
--- misc
---

-- based on code by ???
binsert = function( t, val)
    local iStart, iEnd, iMid, iState =  1, #t, 1, 0

    -- Get Insertposition
    while iStart <= iEnd do
            
            -- calculate middle
            iMid = math.floor( ( iStart + iEnd )/2 )

            -- compare
            if val.name <= t[iMid].name then
                    iEnd = iMid - 1
                    iState = 0
            else
                    iStart = iMid + 1
                    iState = 1
            end
    end

    table.insert( t, ( iMid+iState ), val )
end
