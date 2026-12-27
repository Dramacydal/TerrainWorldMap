
if (GetLocale() == "deDE") then

-- Deutsche
--            lower      upper
-- a umlaut   \195\164   \195\132
-- o umlaut   \195\192   \195\150
-- u umlaut   \195\188   \195\156
-- "          \"
-- '          \'

TWM_BUTTON_TOOLTIP1 = "TerrainWorldMap";
TWM_PLAYERJUMP = "Spielerposition";
TWM_TOOLTIP_PLAYERJUMP = "Zentriert die Karte auf deinen Charakter.";
TWM_TOOLTIP_PLAYERJUMP_FOLLOW = "Umschalt+Klick: Folgemodus ein-/ausschalten (die Karte folgt dir; nur auf Kontinenten). Das Ziehen der Karte beendet ihn.";
TWM_TOOLTIP_CLICK_OPEN_MAP = "Klick: diese Karte öffnen";
TWM_TOOLTIP_CLICK_GO_TO_DESTINATION = "Klick: zum Ziel gehen";
TWM_OPTIONSBUTTON = "Optionen";
TWM_TOOLTIP_OPTIONSMENU = "Klicken, um das Men\195\188 zu \195\182ffnen.";

-- Minimap-/Weltkarten-Button: Tooltips und Rechtsklick-Kontextmen\195\188
TWM_TOOLTIP_LEFTCLICK_OPEN = "|cff40ff40Linksklick|r: TerrainWorldMap \195\182ffnen";
TWM_TOOLTIP_SHIFTLEFTCLICK_OPEN = "|cff40ff40Umschalt+Linksklick|r: \195\182ffnen und auf dich zentrieren";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_ON = "|cff40ff40Linksklick|r: gebackenes Karten-Overlay aktivieren";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_OFF = "|cff40ff40Linksklick|r: gebackenes Karten-Overlay deaktivieren";
TWM_TOOLTIP_RIGHTCLICK_MENU = "|cff40ff40Rechtsklick|r: Men\195\188";
TWM_MENU_OPEN = "TerrainWorldMap \195\182ffnen";
TWM_MENU_SETTINGS = "Optionen";
TWM_MENU_CHILDMAP_TILES = "Kindkarten-Kacheln zeichnen";
TWM_MENU_WORLDVIEW_TILES = "Kacheln auf der Azeroth-Weltkarte zeichnen";
TWM_MENU_CITYMAP_TILES = "Kacheln auf Stadtkarten zeichnen";
TWM_CITYMAP_MODE_OFF = "Aus";
TWM_CITYMAP_MODE_TERRAIN = "An";
TWM_CITYMAP_MODE_BUILDINGS = "An + Geb\195\164ude";
TWM_MENU_DRAW_UNDERWATER = "Gelände unter Wasser anzeigen";
TWM_WORLDMAP_OVERLAY_ON = "TerrainWorldMap: Weltkarten-Overlay AN";
TWM_WORLDMAP_OVERLAY_OFF = "TerrainWorldMap: Weltkarten-Overlay AUS";
TWM_DEBUG_TILES_ON = "TerrainWorldMap: Kachel-Debug-Beschriftungen AN";
TWM_DEBUG_TILES_OFF = "TerrainWorldMap: Kachel-Debug-Beschriftungen AUS";

TWM_OPTIONS_VERSION = "Version %s";
TWM_OPTIONS_TAB_WORLDMAP = "Weltkarte";
TWM_OPTIONS_WORLDMAP_ZOOM_INCREASE = "Zoomstufe erh\195\182hen";
TWM_OPTIONS_WORLDMAP_ZOOM_LEVEL = "Zoomstufe";
TWM_OPTIONS_WORLDMAP_ZOOM_RESTORE = "Zoomstufe beim \195\150ffnen wiederherstellen";
TWM_TOOLTIP_OPT_WORLDMAPZOOMINCREASE = "Erlaubt es, die Weltkarte und die Schlachtfeld-Minikarte weiter heranzuzoomen, als es das Spiel normalerweise zul\195\164sst.";
TWM_TOOLTIP_OPT_WORLDMAPZOOMLEVEL = "Der maximale Zoom als Vielfaches der Ansicht, in der die ganze Karte ins Fenster passt (x1).";
TWM_TOOLTIP_OPT_WORLDMAPZOOMRESTORE = "Beim erneuten \195\150ffnen der Weltkarte werden Zoom und Position wiederhergestellt, mit denen sie geschlossen wurde.";
TWM_OPTIONS_TAB_BROWSER = "Browser";
TWM_OPTIONS_TAB_INTEGRATIONS = "Integrationen";
TWM_OPTIONS_TOMTOM_WAYPOINTS = "TomTom-Wegpunkte anzeigen";
TWM_TOOLTIP_OPT_TOMTOMWAYPOINTS = "Zeigt die TomTom-Wegpunkte auf der TerrainWorldMap-Karte an. Ein Rechtsklick auf einen Wegpunkt \195\182ffnet sein TomTom-Men\195\188, und die TomTom-Modifikatortaste (standardm\195\164\195\159ig Alt) mit Rechtsklick auf die Karte erstellt einen Wegpunkt, wie auf der Weltkarte.";
TWM_OPTIONS_LEATRIXMAPS_CLICK = "Instanzkarte per Klick \195\182ffnen";
TWM_TOOLTIP_OPT_LEATRIXMAPSCLICK = "Ein Klick auf ein Dungeon- oder Schlachtzugssymbol, das Leatrix Maps auf der Weltkarte anzeigt, \195\182ffnet die Karte dieser Instanz im TerrainWorldMap-Fenster. Geh\195\182ren mehrere Instanzen zu einem Symbol, erscheint eine Auswahlliste.";
TWM_OPTIONS_ENABLEBUTTON = "Aktiviere Minimap-Icon";
TWM_OPTIONS_TRACKONSHOW = "Beim \195\150ffnen zum Spieler zoomen";
TWM_OPTIONS_ALPHA = "Deckkraft";
TWM_OPTIONS_ICONSIZE = "Icon Gr\195\182\195\159e";
TWM_OPTIONS_RESETPOSITION = "Auf Standard zur\195\188cksetzen";

TWM_OPTIONS_TILEFILTER = "Kachelfilterung";
TWM_OPTIONS_TILEFILTER_LINEAR = "Weich (Linear)";
TWM_OPTIONS_TILEFILTER_LINEAR_DESC = "Vermischt benachbarte Pixel. Die Standardfilterung des Spiels - verwischt das Gel\195\164nde leicht, besonders beim Heranzoomen.";
TWM_OPTIONS_TILEFILTER_TRILINEAR = "Weich + Mipmaps (Trilinear)";
TWM_OPTIONS_TILEFILTER_TRILINEAR_DESC = "Die gleiche Weichzeichnung wie bei \"Weich\", zus\195\164tzlich mit Mipmap-Sampling f\195\188r sauberere Ergebnisse beim Herauszoomen.";
TWM_OPTIONS_TILEFILTER_NEAREST = "Scharf (Nearest)";
TWM_OPTIONS_TILEFILTER_NEAREST_DESC = "Keine Weichzeichnung - h\195\164lt die Gel\195\164ndekanten scharf, zeigt aber sichtbare Pixelierung beim starken Heranzoomen.";

TWM_TOOLTIP_OPT_ENABLEBUTTON = "Zeigt ein verschiebbares TerrainWorldMap-Symbol auf der Minikarte. Linksklick \195\182ffnet das Fenster, Rechtsklick \195\182ffnet ein Schnellzugriffsmen\195\188.";
TWM_TOOLTIP_OPT_DRAWUNDERWATER = "Zeichnet die untergetauchte Variante k\195\188stennaher Gel\195\164ndekacheln (z. B. Vashj'ir, die \195\188berflutete K\195\188ste Pandarias) anstelle der Landvariante. Nur verf\195\188gbar, wenn die Daten dieses Clients Unterwasser-Kachelvarianten enthalten.";
TWM_TOOLTIP_OPT_CHILDMAPTILES = "Zeichnet zus\195\164tzlich jede Zone, die in Blizzards Kartenhierarchie zwar einem Kontinent zugeordnet ist, deren echtes Gel\195\164nde aber auf einem anderen liegt - z. B. erscheinen die Startgebiete der Draenei hier unter Kalimdor und die der Blutelfen unter den \195\150stlichen K\195\182nigreichen. Hinweis: Durch die Eigenheiten ihrer Koordinaten k\195\182nnen sich Zonenkacheln \195\188berlappen, weshalb diese Funktion optional ist.";
TWM_TOOLTIP_OPT_WORLDVIEWTILES = "Zeichnet echte Gel\195\164ndekacheln auf der herausgezoomten Kontinent-/Weltansicht der Weltkarte. Dies kann beim Betrachten dieser Karte zu Rucklern f\195\188hren, weshalb die Funktion optional ist.";
TWM_TOOLTIP_OPT_CITYMAPTILES = "Zeichnet echte Gel\195\164ndekacheln auf Stadtkarten (z. B. Sturmwind, Orgrimmar), die von der Weltkarte ge\195\182ffnet werden. Deaktiviere dies, wenn du lieber die originale Stadtkarten-Grafik sehen m\195\182chtest - f\195\188r Unterstadt z. B. passt das echte Gel\195\164nde nicht gut. \"An + Geb\195\164ude\" zeichnet zus\195\164tzlich die Geb\195\164ude der Stadt (ihr gebackener Minimap-Grundriss) \195\188ber das Gel\195\164nde.";
TWM_TOOLTIP_OPT_TRACKONSHOW = "Zentriert und zoomt das TerrainWorldMap-Fenster bei jedem \195\150ffnen automatisch auf deine aktuelle Position.";
TWM_TOOLTIP_OPT_WMOTILEMANAGEMENT = "Erm\195\182glicht es, Gruppen gebackener WMO-Minikartenkacheln auf der Karte manuell ein- oder auszublenden.";
TWM_TOOLTIP_OPT_SHOWDEVELOPMENTMAPS = "Zeigt Karten in der Kartenliste an, die in den Clientdaten vorhanden, f\195\188r Spieler aber nicht zug\195\164nglich sind: unfertige, entfernte oder durch neuere Versionen ersetzte.";
TWM_TOOLTIP_OPT_SHOWLANDMARKS = "Zeigt Unterzonen-Markierungen - Gasth\195\164user, H\195\182hlen, Seen und \195\164hnliche Orte von Interesse - auf der Karte.";
TWM_TOOLTIP_OPT_SHOWGRAVEYARDS = "Zeigt Friedhof-Markierungen auf der Karte.";
TWM_TOOLTIP_OPT_SHOWCAPITALS = "Zeigt Hauptstadt-Markierungen auf der Karte.";
TWM_TOOLTIP_OPT_SHOWDUNGEONS = "Zeigt Markierungen f\195\188r Dungeon- und Schlachtzugseing\195\164nge auf der Karte.";
TWM_TOOLTIP_OPT_ALPHA = "Legt die Deckkraft des TerrainWorldMap-Fensters fest.";
TWM_OPTIONS_ALPHA_MODE = "Deckkraftmodus";
TWM_OPTIONS_ALPHA_MODE_ALWAYS = "Immer";
TWM_OPTIONS_ALPHA_MODE_INACTIVE = "Wenn die Maus nicht im Fenster ist";
TWM_TOOLTIP_OPT_ALPHAMODE = "Immer: Das Fenster hat stets die oben eingestellte Deckkraft. Wenn die Maus nicht im Fenster ist: Das Fenster ist undurchsichtig, solange die Maus dar\195\188ber ist, und blendet nach dem Verlassen auf diese Deckkraft aus. Bei ge\195\182ffnetem Optionsmen\195\188 (Zahnrad-Schaltfl\195\164che) wird die ausgeblendete Darstellung gezeigt, sodass die Wirkung des Reglers sichtbar ist.";
TWM_TOOLTIP_OPT_ICONSIZE = "Skaliert die Gr\195\182\195\159e aller Markierungen auf der Karte.";
TWM_TOOLTIP_OPT_RESETPOSITION = "Setzt Position und Gr\195\182\195\159e des TerrainWorldMap-Fensters sowie alle Kontrollk\195\164stchen und Schieberegler auf dieser Registerkarte auf ihre Standardwerte zur\195\188ck. N\195\188tzlich, wenn mit dem Fenster etwas schiefgelaufen ist.";
TWM_TOOLTIP_OPT_SHOWFLIGHTMASTERS = "Zeigt Flugmeister-Markierungen auf der Karte, farblich nach Fraktion sortiert, mit einem eigenen Symbol f\195\188r neutrale.";
TWM_TOOLTIP_OPT_SHOWENEMYFLIGHTMASTERS = "Zeigt auch Flugmeister der gegnerischen Fraktion. Ohne diese Option werden nur die Flugmeister der eigenen Fraktion und neutrale angezeigt, genau wie auf der echten Flugkarte im Spiel.";
TWM_TOOLTIP_OPT_TOGGLEFLIGHTPATHS = "Zeichnet immer alle bekannten Flugrouten auf der Karte. Wenn deaktiviert, werden beim \195\156berfahren eines Flugmeisters stattdessen nur die von dort abgehenden Routen angezeigt (mit gedr\195\188ckter Alt-Taste stattdessen die dort ankommenden). Halte in beiden F\195\164llen die Umschalttaste (Shift) gedr\195\188ckt, um den echten, gekr\195\188mmten Flugverlauf statt einer geraden Linie zu sehen. Kann auf Kontinenten mit vielen Routen zu Rucklern f\195\188hren, besonders bei gedr\195\188ckter Umschalttaste.";
TWM_TOOLTIP_OPT_FLIGHTPATHTHICKNESS = "Legt fest, wie dick die Flugroutenlinien gezeichnet werden, in Bildschirmpixeln.";
TWM_TOOLTIP_OPT_FLIGHTPATHINTERPOLATION = "Glättet die echte, gekrümmte Flugroute (Umschalt gedrückt) durch zusätzliche berechnete Punkte zwischen den ursprünglichen, statt eines sichtbar eckigen Streckenzugs. 0 deaktiviert dies. Wird nur auf den gerade überfahrenen Flugmeister angewendet, nie auf die Gesamtansicht von \"Flugrouten umschalten\", um Ruckler zu vermeiden.";


TWM_CATEGORY_CONTINENTS = "Kontinente";
TWM_CATEGORY_DUNGEONS = "Dungeons";
TWM_CATEGORY_RAIDS = "Schlachtzüge";
TWM_CATEGORY_SCENARIOS = "Szenarien";
TWM_CATEGORY_BATTLEGROUNDS = "Schlachtfelder";
TWM_CATEGORY_ARENAS = "Arenen";

-- Blizzard's own deDE client keeps these untranslated (confirmed via
-- Achievement_Category game data, not guessed) -- same English titles as enUS.
TWM_EXPANSION_0 = "Classic";
TWM_EXPANSION_1 = "The Burning Crusade";
TWM_EXPANSION_2 = "Wrath of the Lich King";
TWM_EXPANSION_3 = "Cataclysm";
TWM_EXPANSION_4 = "Mists of Pandaria";
-- Landmarks would tranlsate to "Landmarken", "wichtige Orte" would be translated to English: "important places"
TWM_POINTS_GRAVEYARDS = "Friedh\195\182fe";

TWM_OPTIONS_SHOW_TERRAIN = "Zeige Gel\195\164nde";
TWM_OPTIONS_SHOW_WMO_OVERLAY = "Zeige WMO-Ebenen";
TWM_OPTIONS_WMO_TILE_MANAGEMENT = "WMO-Kachelverwaltung";
TWM_OPTIONS_WMO_SHOW_ALL = "Alle anzeigen";
TWM_OPTIONS_WMO_GROUP_BY_NAME = "Gruppen nach Namen zusammenfassen";
TWM_TOOLTIP_OPT_WMOGROUPBYNAME = "Fasst in der WMO-Kachelverwaltung Gruppen mit gleichem Namen zusammen. Ausgeschaltet: flache Liste, jede Gruppe mit WMO-ID und Gruppennummer davor.";
TWM_OPTIONS_SHOW_DEVELOPMENT_MAPS = "Unzug\195\164ngliche Karten anzeigen";
TWM_OPTIONS_AREA_FILL = "Gebiet ausf\195\188llen";
TWM_TOOLTIP_OPT_AREAFILL = "F\195\188llt das mit gedr\195\188ckter Umschalttaste umrandete Gebiet zus\195\164tzlich aus (der Rand wird immer gezeichnet).";
TWM_OPTIONS_TOOLTIP_POSITION = "Position des Tooltips";
TWM_TOOLTIP_OPT_TOOLTIPPOSITION = "Wo der Tooltip einer Kartenmarkierung relativ zum Mauszeiger angezeigt wird.";
TWM_OPTIONS_TOOLTIP_POS_TOPLEFT = "Links oben";
TWM_OPTIONS_TOOLTIP_POS_TOPRIGHT = "Rechts oben";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMLEFT = "Links unten";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMRIGHT = "Rechts unten";
TWM_OPTIONS_TOOLTIP_POS_CURSOR = "\195\156ber dem Mauszeiger";
TWM_OPTIONS_MAP_INERTIA = "Karten-Tr\195\164gheit";
TWM_TOOLTIP_OPT_MAPINERTIA = "Nach einem schnellen Ziehen gleitet die Karte noch kurz weiter und wird von selbst langsamer.";
TWM_OPTIONS_SHOW_COORDINATES = "Koordinaten anzeigen";
TWM_TOOLTIP_OPT_SHOWCOORDINATES = "Zeigt Koordinaten am rechten Ende der Fu\195\159leiste des Fensters: Ihre in der aktuellen Zone und, solange die Maus \195\188ber der Karte ist, direkt danach die unter dem Mauszeiger (in Gold). Bei zu schmalem Fenster ausgeblendet.";
TWM_OPTIONS_AUTOHIDE_CONTROLS = "Bedienelemente ausblenden, wenn die Maus nicht im Fenster ist";
TWM_TOOLTIP_OPT_AUTOHIDECONTROLS = "Blendet Kopf- und Fu\195\159leiste samt allen Schaltfl\195\164chen sanft aus, sobald die Maus das TerrainWorldMap-Fenster verl\195\164sst, und wieder ein, wenn sie zur\195\188ckkehrt.";
TWM_OPTIONS_GROUP_WINDOW = "Fenster";
TWM_OPTIONS_GROUP_MARKERS = "Kartenmarkierungen";
TWM_OPTIONS_GROUP_FLIGHTPATHS = "Flugrouten";
TWM_OPTIONS_GROUP_EXTRAS = "Extras";
TWM_WMO_HEIGHT_CUTOFF = "H\195\182hengrenze";
TWM_OPTIONS_SHOW_LANDMARKS = "Zeige wichtige Orte";
TWM_OPTIONS_SHOW_GRAVEYARDS = "Zeige Friedh\195\182fe";
TWM_OPTIONS_SHOW_CAPITALS = "Zeige Hauptst\195\164dte";
TWM_OPTIONS_SHOW_DUNGEONS = "Zeige Dungeons";
TWM_OPTIONS_SHOW_FLIGHTMASTERS = "Zeige Flugmeister";
TWM_OPTIONS_SHOW_ENEMY_FLIGHTMASTERS = "Zeige gegnerische Flugmeister";
TWM_TRANSPORT = "Transport";
TWM_TRANSPORT_ROUTE = "%s nach %s";
TWM_SEARCH = "Suche";
TWM_TOOLTIP_SEARCH = "Sucht nach dem Namen eine Zone, einen Ort, Flugmeister, Dungeon, Schlachtzug, ein Schiff oder Luftschiff und zentriert die Karte darauf.";
TWM_SEARCH_HINT = "Namen eingeben...";
TWM_SEARCH_NO_RESULTS = "Nichts gefunden";
TWM_OPTIONS_SHOW_ACTIVE_FLIGHT = "Aktuellen Flug anzeigen";
TWM_TOOLTIP_OPT_SHOWACTIVEFLIGHT = "Zeichnet die Route des laufenden Flugs als goldene Linie auf der Karte. Mit der Maus dar\195\188ber zeigt sie die Zwischenstopps.";
TWM_OPTIONS_SHOW_BG_PLAYERS = "Spieler auf Schlachtfeldern anzeigen";
TWM_TOOLTIP_OPT_SHOWBGPLAYERS = "Zeigt dich und dein Team auf Schlachtfeldkarten an.";
TWM_FLAG = "Flagge";
TWM_OPTIONS_SHOW_BG_OBJECTIVES = "Schlachtfeldziele anzeigen";
TWM_TOOLTIP_OPT_SHOWBGOBJECTIVES = "T\195\188rme, Friedh\195\182fe und andere Punkte eines Schlachtfelds mit ihrem aktuellen Besitzer.";
TWM_OPTIONS_SHOW_TRANSPORTS = "Zeige Transporte";
TWM_TOOLTIP_OPT_SHOWTRANSPORTS = "Schaltet die Markierungen der Anlegestellen von Schiffen und Zeppelinen auf der Karte um. Mit der Maus bei gehaltener Umschalttaste dar\195\188ber gefahren zeigt sie die Route, ein Klick f\195\188hrt zum anderen Ende der Route.";
TWM_OPTIONS_TOGGLE_FLIGHTPATHS = "Flugrouten anzeigen";
TWM_FLIGHT_ROUTE = "Flugroute";
TWM_OPTIONS_FLIGHTPATH_THICKNESS = "Flugroutendicke";
TWM_OPTIONS_FLIGHTPATH_INTERPOLATION = "Flugrouten-Glättung";



BINDING_NAME_TWM_TOGGLE = "Ein- und Ausblenden des TerrainWorldMap-Fensters";
BINDING_HEADER_TWM = TWM_TITLE;

end

