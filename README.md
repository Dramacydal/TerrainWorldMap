# TerrainWorldMap

Overlays the real minimap terrain tiles onto WoW's own World Map, and provides
an movable/resizable minimap-style map window.

Single addon for any version - Vanilla (classic_era), TBC (anniversary), MoP Classic (classic), WoW: Forever (forever)

Lightweight by design — it reuses the terrain images already present in
your game client instead of shipping its own map art, so it adds almost
nothing to your addon folder's size or your loading screens.

## Features

- **Terrain overlay on the World Map** — real minimap tiles instead of
  Blizzard's painted map art, toggleable per zone/world view/city map; on
  capital city maps the city's buildings can be drawn over the terrain too
  (Off / On / On + Buildings); the standalone window shows them on
  continent maps too, when zoomed in.
- **More zoom on the World Map and the Battlefield Minimap** (Shift+M) — a
  higher maximum zoom, adjustable from 3 to 30 in the settings; mouse wheel
  zoom on the World Map in the Classic clients, where the game switches it
  off; and an option to reopen the World Map with the zoom and position it
  was closed with.
- **Standalone map window** — movable, resizable, zoomable; the map fills
  the window under a semi-transparent header (map selectors, Goto Player,
  options) and footer (zoom, terrain/WMO toggles). Jump to any zone or to
  your own position, or turn on follow mode (Shift+Click Goto Player,
  continents only). An optional coordinates text in the footer shows yours
  and, while the mouse is over the map, those under the cursor after them. Opacity (always, or only while the mouse is away)
  and icon size are both adjustable.
- **Search by name** — the magnifier button in the standalone window's
  header finds zones, capitals, landmarks, flight masters, dungeons, raids,
  battlegrounds and boat/zeppelin docks as you type (case doesn't matter);
  a click on a result opens its map and centers it, with gold rings closing
  in on the spot so you see where it is.
- **Areas under the cursor** — the standalone window's footer shows the name
  of the area under the mouse ("Area, Zone"). Hold Shift to see the area's
  smooth outline and a tooltip with its name and its zone's (also for a
  landmark's area, with the mouse on the landmark); an option fills the
  outlined area with a translucent color. Continents only.
- **Phased terrain** — where the game changes a zone's terrain (Tyr's Hand
  and New Avalon on Season of Discovery realms; on Mists the zones whose
  World Map picture changes with the phase, such as Gilneas, Mount Hyjal,
  the Lost Isles, Twilight Highlands, Uldum, Krasarang Wilds, the Vale of
  Eternal Blossoms and Pandaria) the relief, areas and landmarks follow it.
- **Instance maps in the standalone window** — battlegrounds, dungeons,
  raids, scenarios and arenas, with their real layouts (WMO tiles). Show
  Terrain / Show WMO Layers toggles, a height cutoff slider and a WMO Tile
  Management menu control what is drawn.
- **Dungeon and raid portals** — in the standalone window, click an
  entrance marker to open that dungeon's map. Inside, exit markers lead
  back outdoors and links to other instances (e.g. Blackrock Depths to
  Molten Core) are marked too.
- **Leatrix Maps** — click a dungeon or raid icon that Leatrix Maps puts on
  the World Map to open that instance's map in the standalone window. An
  icon that stands for several instances (Blackrock Mountain, Caverns of
  Time, ...) shows a list of them to pick from. Can be switched off in
  the "Integrations" settings tab, which appears only when Leatrix Maps is
  installed and enabled.
- **TomTom** — the TomTom waypoints are shown on the standalone window's
  map and work as on the World Map: a right click on a waypoint opens its
  TomTom menu, and TomTom's modifier (Alt by default) with a right click on
  the map creates a waypoint. On by default; can be switched off in the
  "Integrations" settings tab, which appears only when TomTom is installed
  and enabled.
- **Map markers**, each independently toggleable (gear menu) — shown by
  default: Landmarks (named points of interest), Graveyards, Capitals,
  Dungeons & Raids (one toggle for both), and Flight Masters (color-coded
  by faction), plus boat and zeppelin docks: hold
  Shift and hover over one to see its route in light blue, click it to go to the other end
  of the route. All show up correctly in whatever language the game itself
  is running.
- **Inaccessible maps** (optional) — shows maps that exist in the client
  data but players can't reach (unfinished, cut or replaced ones).
- **Flight path lines** between flight masters — hover over one to see
  its own routes (hold Alt for the routes arriving at it instead), or show
  every known route on the continent at once; hold Shift to see the real curved flight path instead of a straight
  line (showing every route at once can be laggy on continents with a lot
  of routes, especially with Shift held). An adjustable smoothing slider
  can further curve a hovered flight master's own routes. The flight you
  are on is drawn in gold, the whole route with all its stops.
- **Player/party/raid tracking** on the map, with class-colored names and
  class icons in the tooltips. Your corpse is marked (a skull) while you run
  back to it as a ghost.
- **Minimap button** and a **World Map button**, both with a right-click menu.
- **Native settings panel** (Esc → Options → AddOns → TerrainWorldMap).
- Covers whichever continents the running client's flavor data has been
  generated for.
- Localized: enUS, deDE, zhCN, ruRU, frFR, esES, esMX.

## Usage

- Minimap button — left-click to toggle the window, Shift + left-click to open it centered on you, right-click for a menu.
- World Map button — left-click to toggle the terrain overlay, right-click
  for a menu.
- `/twm` — toggle the map window; `/twm show`, `/twm hide` — show or hide it.
- `/twm center` — show the window and center it on your character.
- `/twm follow on|off` — turn following your character on or off.
- `/twm reset` — reset the window position and size; `/twm reset all` — also all settings.
- `/twm options` — open the settings.
- `/twm overlay on|off` — terrain overlay on the World Map; `/twm debug` — tile debug labels.

## Contributing

See `scripts/README.md` for the developer tools that regenerate map data
from this client's own DBC/WDT files.

## Credits

TerrainWorldMap was greatly inspired by, and started life as, **Yatlas** —
Yatlas was the original starting point for this addon's development.
