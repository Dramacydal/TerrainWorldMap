local _;

-- metadata magic
TWM_TITLE = C_AddOns.GetAddOnMetadata("TerrainWorldMap", "Title") or "Y";
TWM_VERSION = C_AddOns.GetAddOnMetadata("TerrainWorldMap","Version") or "???";

-- localize from this point on as needed
TWM_BUTTON_TOOLTIP1 = "TerrainWorldMap";
TWM_PLAYERJUMP = "Goto Player";
TWM_TOOLTIP_PLAYERJUMP = "Centers the map on your character.";
TWM_TOOLTIP_PLAYERJUMP_FOLLOW = "Shift+Click: toggle follow mode (the map keeps following you; continents only). Dragging the map turns it off.";
TWM_TOOLTIP_CLICK_OPEN_MAP = "Click: open this map";
TWM_TOOLTIP_CLICK_GO_TO_DESTINATION = "Click: go to the destination";
TWM_OPTIONSBUTTON = "Options";
TWM_TOOLTIP_OPTIONSMENU = "Click to show the menu.";

-- Minimap/world-map button tooltips and right-click context menu
TWM_TOOLTIP_LEFTCLICK_OPEN = "|cff40ff40Left-click|r: open TerrainWorldMap";
TWM_TOOLTIP_SHIFTLEFTCLICK_OPEN = "|cff40ff40Shift-left-click|r: open and center on you";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_ON = "|cff40ff40Left-click|r: enable baked map overlay";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_OFF = "|cff40ff40Left-click|r: disable baked map overlay";
TWM_TOOLTIP_RIGHTCLICK_MENU = "|cff40ff40Right-click|r: menu";
TWM_MENU_OPEN = "Open TerrainWorldMap";
TWM_MENU_SETTINGS = "Options";
TWM_MENU_CHILDMAP_TILES = "Draw child-map tiles";
TWM_MENU_WORLDVIEW_TILES = "Draw tiles on Azeroth (world) map";
TWM_MENU_CITYMAP_TILES = "Draw tiles on city maps";
TWM_CITYMAP_MODE_OFF = "Off";
TWM_CITYMAP_MODE_TERRAIN = "On";
TWM_CITYMAP_MODE_BUILDINGS = "On + Buildings";
TWM_MENU_DRAW_UNDERWATER = "Show underwater terrain";
TWM_WORLDMAP_OVERLAY_ON = "TerrainWorldMap: world map overlay ON";
TWM_WORLDMAP_OVERLAY_OFF = "TerrainWorldMap: world map overlay OFF";
TWM_DEBUG_TILES_ON = "TerrainWorldMap: tile debug labels ON";
TWM_DEBUG_TILES_OFF = "TerrainWorldMap: tile debug labels OFF";

TWM_OPTIONS_VERSION = "Version %s";
TWM_OPTIONS_TAB_WORLDMAP = "World Map";
TWM_OPTIONS_WORLDMAP_ZOOM_INCREASE = "Increase zoom level";
TWM_OPTIONS_WORLDMAP_ZOOM_LEVEL = "Zoom level";
TWM_OPTIONS_WORLDMAP_ZOOM_RESTORE = "Restore zoom level at open";
TWM_TOOLTIP_OPT_WORLDMAPZOOMINCREASE = "Lets you zoom the world map and the battlefield minimap in further than the game normally allows.";
TWM_TOOLTIP_OPT_WORLDMAPZOOMLEVEL = "The maximum zoom, as a multiple of the zoom at which the whole map fits the window (x1).";
TWM_TOOLTIP_OPT_WORLDMAPZOOMRESTORE = "When the world map is opened again, it comes back with the zoom and position it was closed with.";
TWM_OPTIONS_TAB_BROWSER = "Browser";
TWM_OPTIONS_TAB_INTEGRATIONS = "Integrations";
TWM_OPTIONS_TOMTOM_WAYPOINTS = "Show TomTom waypoints";
TWM_TOOLTIP_OPT_TOMTOMWAYPOINTS = "Shows the TomTom waypoints on the TerrainWorldMap map. A right click on a waypoint opens its TomTom menu, and TomTom's modifier (Alt by default) with a right click on the map creates a waypoint, as on the World Map.";
TWM_OPTIONS_LEATRIXMAPS_CLICK = "Open instance map on icon click";
TWM_TOOLTIP_OPT_LEATRIXMAPSCLICK = "Clicking a dungeon or raid icon that Leatrix Maps puts on the World Map opens that instance's map in the TerrainWorldMap window. When several instances share an icon, a list to pick from appears.";
TWM_OPTIONS_ENABLEBUTTON = "Enable Minimap Button";
TWM_OPTIONS_TRACKONSHOW = "Zoom to Player on Show";
TWM_OPTIONS_ALPHA = "Opacity";
TWM_OPTIONS_ICONSIZE = "Icon Size";
TWM_OPTIONS_RESETPOSITION = "Reset to Defaults";

TWM_OPTIONS_TILEFILTER = "Tile Filtering";
TWM_OPTIONS_TILEFILTER_LINEAR = "Smooth (Linear)";
TWM_OPTIONS_TILEFILTER_LINEAR_DESC = "Blends neighboring pixels together. The game's default filtering - slightly blurs the terrain, especially when zoomed in.";
TWM_OPTIONS_TILEFILTER_TRILINEAR = "Smooth + Mipmaps (Trilinear)";
TWM_OPTIONS_TILEFILTER_TRILINEAR_DESC = "Same blending as Smooth, plus mipmap sampling for cleaner results when zoomed out.";
TWM_OPTIONS_TILEFILTER_NEAREST = "Sharp (Nearest)";
TWM_OPTIONS_TILEFILTER_NEAREST_DESC = "No blending - keeps terrain edges crisp, but shows visible pixelation when zoomed in far.";

TWM_TOOLTIP_OPT_ENABLEBUTTON = "Shows a draggable TerrainWorldMap icon on the minimap. Left-click opens the window, right-click opens a quick-access menu.";
TWM_TOOLTIP_OPT_DRAWUNDERWATER = "Draws the submerged version of coastal terrain tiles (e.g. Vashj'ir, Pandaria's flooded coastline) instead of the dry-land art underneath. Only available where this client's data includes underwater tile variants.";
TWM_TOOLTIP_OPT_CHILDMAPTILES = "Also draws any zone that Blizzard's map hierarchy nominally files under one continent, even though its real terrain lives on a different one - for example, the Draenei starting zones (Azuremyst Isle, Bloodmyst Isle) show up here under Kalimdor, and the Blood Elf starting zones (Eversong Woods, Ghostlands, Isle of Quel'Danas) under Eastern Kingdoms. Note: overlapping zone tiles can occur due to how their coordinates work, which is why this is made an optional toggle.";
TWM_TOOLTIP_OPT_WORLDVIEWTILES = "Overlays real terrain tiles on the zoomed-out continent/world view of the World Map. This can cause some stuttering while viewing that map, which is why it's made optional.";
TWM_TOOLTIP_OPT_CITYMAPTILES = "Overlays real terrain tiles on city maps (e.g. Stormwind, Orgrimmar) opened from the World Map. Turn this off if you'd rather see the original city map artwork - for example, the real terrain doesn't suit Undercity well. \"On + Buildings\" also draws the city's buildings (their baked minimap layout) over the terrain.";
TWM_TOOLTIP_OPT_TRACKONSHOW = "Automatically centers and zooms the TerrainWorldMap window on your current position every time it's opened.";
TWM_TOOLTIP_OPT_WMOTILEMANAGEMENT = "Lets you manually show or hide groups of baked WMO minimap tiles on the map.";
TWM_TOOLTIP_OPT_SHOWDEVELOPMENTMAPS = "Shows maps in the map list that exist in the client data but are not accessible to players: unfinished, cut, or replaced by newer versions.";
TWM_TOOLTIP_OPT_SHOWLANDMARKS = "Toggles sub-zone markers - inns, caves, lakes, and similar points of interest - shown on the map.";
TWM_TOOLTIP_OPT_SHOWGRAVEYARDS = "Toggles graveyard markers on the map.";
TWM_TOOLTIP_OPT_SHOWCAPITALS = "Toggles capital city markers on the map.";
TWM_TOOLTIP_OPT_SHOWDUNGEONS = "Toggles dungeon and raid entrance markers on the map.";
TWM_TOOLTIP_OPT_ALPHA = "Sets the opacity of the TerrainWorldMap window.";
TWM_OPTIONS_ALPHA_MODE = "Opacity mode";
TWM_OPTIONS_ALPHA_MODE_ALWAYS = "Always";
TWM_OPTIONS_ALPHA_MODE_INACTIVE = "When the mouse is away";
TWM_TOOLTIP_OPT_ALPHAMODE = "Always: the window always has the opacity set above. When the mouse is away: the window is fully opaque while the mouse is over it, and fades to that opacity after the mouse has left. While the options menu (gear button) is open the faded look is shown, so the effect of the slider is visible.";
TWM_TOOLTIP_OPT_ICONSIZE = "Scales the size of all point markers shown on the map.";
TWM_TOOLTIP_OPT_RESETPOSITION = "Resets the TerrainWorldMap window's position and size, and every checkbox/slider on this tab, back to their default values. Useful if something went wrong with the window (e.g. it became stuck off-screen or unusably sized).";
TWM_TOOLTIP_OPT_SHOWFLIGHTMASTERS = "Toggles flight master markers on the map, color-coded by faction, with a separate icon for neutral ones.";
TWM_TOOLTIP_OPT_SHOWENEMYFLIGHTMASTERS = "Also shows flight masters belonging to the opposing faction. Without this, only your own faction's flight masters and neutral ones are shown, same as the real in-game flight map.";
TWM_TOOLTIP_OPT_TOGGLEFLIGHTPATHS = "Always draws every known flight route on the map. When off, hovering over a flight master instead shows only the routes leaving from that one (hold Alt for the routes arriving at it instead). Either way, hold Shift to see a route's real curved flight path instead of a straight line. Can be laggy on continents with a lot of routes, especially while Shift is held.";
TWM_TOOLTIP_OPT_FLIGHTPATHTHICKNESS = "Sets how thick flight path lines are drawn, in screen pixels.";
TWM_TOOLTIP_OPT_FLIGHTPATHINTERPOLATION = "Smooths a route's real curved flight path (Shift held) by adding extra calculated points between its original ones, instead of a visibly jagged polyline. 0 disables it. Only applied to whichever flight master you're currently hovering over, never to \"Toggle Flight Paths\"' full continent view, to keep it from getting laggy.";


TWM_CATEGORY_CONTINENTS = "Continents";
TWM_CATEGORY_DUNGEONS = "Dungeons";
TWM_CATEGORY_RAIDS = "Raids";
TWM_CATEGORY_SCENARIOS = "Scenarios";
TWM_CATEGORY_BATTLEGROUNDS = "Battlegrounds";
TWM_CATEGORY_ARENAS = "Arenas";

-- Expansion names for the Dungeons/Raids submenu, indexed by Map.db2's own
-- ExpansionID (0 = Classic). Sourced from this client's own Achievement_Category
-- data (ruRU/deDE genuinely keep these untranslated -- Blizzard's own
-- convention, confirmed via game data, not guessed).
TWM_EXPANSION_0 = "Classic";
TWM_EXPANSION_1 = "The Burning Crusade";
TWM_EXPANSION_2 = "Wrath of the Lich King";
TWM_EXPANSION_3 = "Cataclysm";
TWM_EXPANSION_4 = "Mists of Pandaria";
TWM_POINTS_GRAVEYARDS = "Graveyards";

TWM_OPTIONS_SHOW_TERRAIN = "Show Terrain";
TWM_OPTIONS_SHOW_WMO_OVERLAY = "Show WMO Layers";
TWM_OPTIONS_WMO_TILE_MANAGEMENT = "WMO Tile Management";
TWM_OPTIONS_WMO_SHOW_ALL = "Show all";
TWM_OPTIONS_WMO_GROUP_BY_NAME = "Group groups by name";
TWM_TOOLTIP_OPT_WMOGROUPBYNAME = "Groups the WMO groups of the same name under one entry in the WMO Tile Management menu. Off: a flat list, every group with its WMO ID and group number in front.";
TWM_OPTIONS_SHOW_DEVELOPMENT_MAPS = "Show Inaccessible Maps";
TWM_OPTIONS_AREA_FILL = "Fill the area outline";
TWM_TOOLTIP_OPT_AREAFILL = "Also fills the area outlined while Shift is held (the outline itself is always drawn).";
TWM_OPTIONS_TOOLTIP_POSITION = "Tooltip position";
TWM_TOOLTIP_OPT_TOOLTIPPOSITION = "Where the tooltip of a map marker is drawn, relative to the mouse cursor.";
TWM_OPTIONS_TOOLTIP_POS_TOPLEFT = "Top left";
TWM_OPTIONS_TOOLTIP_POS_TOPRIGHT = "Top right";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMLEFT = "Bottom left";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMRIGHT = "Bottom right";
TWM_OPTIONS_TOOLTIP_POS_CURSOR = "Above the cursor";
TWM_OPTIONS_MAP_INERTIA = "Map inertia";
TWM_TOOLTIP_OPT_MAPINERTIA = "After a quick drag the map keeps gliding for a moment and slows down by itself.";
TWM_OPTIONS_SHOW_COORDINATES = "Show coordinates";
TWM_TOOLTIP_OPT_SHOWCOORDINATES = "Shows coordinates at the right end of the window's footer: yours in the zone you are in and, while the mouse is over the map, right after them those under the cursor (in gold). Hidden when the window is too narrow for them.";
TWM_OPTIONS_AUTOHIDE_CONTROLS = "Fade out window controls when the mouse is away";
TWM_TOOLTIP_OPT_AUTOHIDECONTROLS = "Fades out the header, footer and all buttons when the mouse leaves the TerrainWorldMap window, and shows them again when it comes back.";
TWM_OPTIONS_GROUP_WINDOW = "Window";
TWM_OPTIONS_GROUP_MARKERS = "Map Markers";
TWM_OPTIONS_GROUP_FLIGHTPATHS = "Flight Paths";
TWM_OPTIONS_GROUP_EXTRAS = "Extras";
TWM_WMO_HEIGHT_CUTOFF = "Height Cutoff";
TWM_OPTIONS_SHOW_LANDMARKS = "Show Landmarks";
TWM_OPTIONS_SHOW_GRAVEYARDS = "Show Graveyards";
TWM_OPTIONS_SHOW_CAPITALS = "Show Capitals";
TWM_OPTIONS_SHOW_DUNGEONS = "Show Dungeons";
TWM_OPTIONS_SHOW_FLIGHTMASTERS = "Show Flight Masters";
TWM_OPTIONS_SHOW_ENEMY_FLIGHTMASTERS = "Show enemy faction Flight Masters";
TWM_TRANSPORT = "Transport";
TWM_TRANSPORT_ROUTE = "%s to %s";
TWM_SEARCH = "Search";
TWM_TOOLTIP_SEARCH = "Finds a zone, landmark, flight master, dungeon, raid, boat or zeppelin by name and centers the map on it.";
TWM_SEARCH_HINT = "Type a name...";
TWM_SEARCH_NO_RESULTS = "Nothing found";
TWM_OPTIONS_SHOW_ACTIVE_FLIGHT = "Show Current Flight";
TWM_TOOLTIP_OPT_SHOWACTIVEFLIGHT = "Draws the route of the flight you are on as a gold line on the map. Hover over it to see its stops.";
TWM_OPTIONS_SHOW_BG_PLAYERS = "Show players on battlegrounds";
TWM_TOOLTIP_OPT_SHOWBGPLAYERS = "Shows you and your team on battleground maps.";
TWM_FLAG = "Flag";
TWM_OPTIONS_SHOW_BG_OBJECTIVES = "Show battleground objectives";
TWM_TOOLTIP_OPT_SHOWBGOBJECTIVES = "Towers, graveyards and other points of a battleground, as they are held now.";
TWM_OPTIONS_SHOW_TRANSPORTS = "Show Transports";
TWM_TOOLTIP_OPT_SHOWTRANSPORTS = "Toggles the markers of the boat and zeppelin docks on the map. Hold Shift and hover over one to see its route, click it to go to the other end of the route.";
TWM_OPTIONS_TOGGLE_FLIGHTPATHS = "Toggle Flight Paths";
TWM_FLIGHT_ROUTE = "Flight route";
TWM_OPTIONS_FLIGHTPATH_THICKNESS = "Flight Path Thickness";
TWM_OPTIONS_FLIGHTPATH_INTERPOLATION = "Flight Path Curve Smoothing";


TWM_ZOOMIN =     "+";
TWM_ZOOMOUT =     "-";

BINDING_NAME_TWM_TOGGLE = "Toggle TerrainWorldMap Frame";
BINDING_HEADER_TWM = TWM_TITLE;

