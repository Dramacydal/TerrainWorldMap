# TerrainWorldMap

TerrainWorldMap overlays the game's own minimap terrain tiles onto the World Map, so you see the actual landscape instead of Blizzard's stylized map illustration. It also adds a standalone, resizable map window for browsing the whole world outside the World Map UI.

Currently supports **WoW: Forever**, **Classic Era (Vanilla)**, **Classic Anniversary (TBC)** and **Mists of Pandaria Classic**  — all in one addon.

**Lightweight** — it draws the terrain from the minimap images already stored in your game client instead of bundling its own map art, so it adds almost nothing to your addon folder's size or your loading screens.

## Features

- **Real terrain overlay on the World Map** — for continents and battlegrounds alike.
- **More zoom on the World Map and the Battlefield Minimap (Shift+M)** — mouse wheel zoom on the World Map in the Classic clients, where the game switches it off; a higher maximum zoom, adjustable from 3 to 30 in the settings; and an option to reopen the World Map with the zoom and position it was closed with.
- **Standalone browser window** — a movable, resizable, zoomable minimap-style view. The map fills the window under a semi-transparent header (map selectors, Goto Player, options) and footer (zoom, terrain and WMO toggles), with a category-organized map selector (Continents/Battlegrounds/Dungeons/Raids/Scenarios/Arenas), adjustable opacity and icon size. Shift+Click on Goto Player turns on follow mode (continents only).
- **Battlegrounds** — Alterac Valley, Warsong Gulch, Arathi Basin, Eye of the Storm (plus Wintergrasp and Battle for Tol Barad on Mists, Darkspear Islands on WoW: Forever), each with real terrain, named landmarks.
- **Instance maps in the standalone window** — dungeons, raids, scenarios and arenas, with their real layouts (WMO tiles). Show Terrain / Show WMO Layers toggles, a height cutoff slider and a WMO Tile Management menu control what is drawn.
- **Dungeon and raid portals** — in the standalone window, click an entrance marker to open that dungeon's map. Inside, exit markers lead back outdoors and links to other instances (e.g. Blackrock Depths to Molten Core) are marked as well.
- **Inaccessible maps** (optional) — a "Show Inaccessible Maps" option lists maps that exist in the client data but players can't reach (unfinished, cut or replaced ones).
- **Underwater terrain toggle** (Mists of Pandaria) — shows the underwater terrain where possible, by default. Useful for Vashj'ir, but some zones at Pandaria's coastline also have this data (that seems to be erroneous).
- **Search by name** in the browser window: zones, capitals, landmarks, flight masters, dungeons, raids, battlegrounds and boat/zeppelin docks as you type; a click on a result opens its map and centers it, with gold rings closing in on the spot so you see where it is.
- **Areas under the cursor** — the browser window's footer shows the name of the area under the mouse ("Area, Zone"). Hold Shift to see the area's smooth outline and a tooltip with its name and its zone's (also for a landmark's area, with the mouse on the landmark); an option fills the outlined area with a translucent color. Continents only.
- **Phased terrain** — where the game changes a zone's terrain (Tyr's Hand and New Avalon on Season of Discovery realms; on Mists the zones whose World Map picture changes with the phase, such as Gilneas, Mount Hyjal, the Lost Isles, Twilight Highlands, Uldum, Krasarang Wilds, the Vale of Eternal Blossoms and Pandaria) the relief, areas and landmarks follow it.
- **Player, party and raid tracking** on the map, with class-colored names and class icons in the tooltips. Your corpse is marked (a skull) while you run back to it as a ghost.
- **Map markers**, each independently toggleable: Landmarks (points of interest), Graveyards, Capitals, Dungeons & Raids, Flight Masters (color-coded by faction) and boat and zeppelin docks (hold Shift and hover for the route, click to go to its other end) — all shown with mouseover tooltips, and all displayed in whatever language you're playing in.
- **Flight path lines** between flight masters — hover over one to see its own routes (hold Alt for the routes arriving at it instead), or show every known route on the continent at once; hold Shift to see the real curved flight path instead of a straight line (showing every route at once can be laggy on continents with a lot of routes, especially with Shift held). An adjustable smoothing slider can further curve a hovered flight master's own routes. The flight you are on is drawn in gold, the whole route with all its stops.
- **Minimap button and World Map button**, each with a right-click menu for quick access to settings and toggles.
- **Localized**: English, German, Chinese (Simplified), Russian, French and Spanish (Spain and Latin America) currently.

## Usage

- Can be used together with your favorite World Map addon.
- World Map button — left-click to toggle the terrain overlay, right-click for a menu.
- Minimap button — left-click to toggle the window, Shift + left-click to open it centered on you, right-click for a menu.
- `/twm` — toggle the standalone map window; `/twm show` / `/twm hide` show or hide it.
- `/twm center` — show the window and center it on your character; `/twm follow on|off` — follow your character.
- `/twm reset` — reset the window position and size, `/twm reset all` — also all settings; `/twm options` — open the settings.

## Integrations

- **Leatrix Maps** — click a dungeon or raid icon that Leatrix Maps puts on the World Map to open that instance's map in the standalone window. Can be switched off in the "Integrations" settings tab, which appears only when Leatrix Maps is installed and enabled.

- **TomTom** — the TomTom waypoints are shown in the standalone window and work as on the World Map: a right click on a waypoint opens its TomTom menu, and TomTom's modifier (Alt by default) with a right click on the map creates a waypoint. On by default; can be switched off in the "Integrations" settings tab, which appears only when TomTom is installed and enabled.

## Supported clients

- **WoW: Forever**
- **Classic Era** (Vanilla)
- **Anniversary** (TBC)
- **Mists of Pandaria Classic**

## Credits

TerrainWorldMap was greatly inspired by, and started life as, **Yatlas** —
Yatlas was the original starting point for this addon's development.
