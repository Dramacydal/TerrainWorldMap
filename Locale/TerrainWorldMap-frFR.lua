
if (GetLocale() == "frFR") then

TWM_BUTTON_TOOLTIP1 = "TerrainWorldMap";
TWM_PLAYERJUMP = "Aller au joueur";
TWM_TOOLTIP_PLAYERJUMP = "Centre la carte sur votre personnage.";
TWM_TOOLTIP_PLAYERJUMP_FOLLOW = "Maj+clic : activer/désactiver le mode suivi (la carte vous suit ; continents uniquement). Déplacer la carte le désactive.";
TWM_TOOLTIP_CLICK_OPEN_MAP = "Clic : ouvrir cette carte";
TWM_TOOLTIP_CLICK_GO_TO_DESTINATION = "Clic : aller à la destination";
TWM_OPTIONSBUTTON = "Options";
TWM_TOOLTIP_OPTIONSMENU = "Cliquez pour afficher le menu.";

-- Minimap/world-map button tooltips and right-click context menu
TWM_TOOLTIP_LEFTCLICK_OPEN = "|cff40ff40Clic gauche|r : ouvrir TerrainWorldMap";
TWM_TOOLTIP_SHIFTLEFTCLICK_OPEN = "|cff40ff40Maj + clic gauche|r : ouvrir et centrer sur vous";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_ON = "|cff40ff40Clic gauche|r : activer la superposition de carte";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_OFF = "|cff40ff40Clic gauche|r : désactiver la superposition de carte";
TWM_TOOLTIP_RIGHTCLICK_MENU = "|cff40ff40Clic droit|r : menu";
TWM_MENU_OPEN = "Ouvrir TerrainWorldMap";
TWM_MENU_SETTINGS = "Options";
TWM_MENU_CHILDMAP_TILES = "Afficher les tuiles des sous-cartes";
TWM_MENU_WORLDVIEW_TILES = "Afficher les tuiles sur la carte d'Azeroth (monde)";
TWM_MENU_CITYMAP_TILES = "Afficher les tuiles sur les cartes de ville";
TWM_CITYMAP_MODE_OFF = "Désactivé";
TWM_CITYMAP_MODE_TERRAIN = "Activé";
TWM_CITYMAP_MODE_BUILDINGS = "Activé + bâtiments";
TWM_MENU_DRAW_UNDERWATER = "Afficher le relief sous-marin";
TWM_WORLDMAP_OVERLAY_ON = "TerrainWorldMap : superposition sur la carte du monde ACTIVÉE";
TWM_WORLDMAP_OVERLAY_OFF = "TerrainWorldMap : superposition sur la carte du monde DÉSACTIVÉE";
TWM_DEBUG_TILES_ON = "TerrainWorldMap : étiquettes de débogage des tuiles ACTIVÉES";
TWM_DEBUG_TILES_OFF = "TerrainWorldMap : étiquettes de débogage des tuiles DÉSACTIVÉES";

TWM_OPTIONS_VERSION = "Version %s";
TWM_OPTIONS_TAB_WORLDMAP = "Carte du monde";
TWM_OPTIONS_WORLDMAP_ZOOM_INCREASE = "Augmenter le niveau de zoom";
TWM_OPTIONS_WORLDMAP_ZOOM_LEVEL = "Niveau de zoom";
TWM_OPTIONS_WORLDMAP_ZOOM_RESTORE = "Restaurer le niveau de zoom à l'ouverture";
TWM_TOOLTIP_OPT_WORLDMAPZOOMINCREASE = "Permet de zoomer sur la carte du monde et sur la mini-carte du champ de bataille plus loin que ne le permet normalement le jeu.";
TWM_TOOLTIP_OPT_WORLDMAPZOOMLEVEL = "Le zoom maximal, en multiple de la vue où la carte entière tient dans la fenêtre (x1).";
TWM_TOOLTIP_OPT_WORLDMAPZOOMRESTORE = "À la réouverture de la carte du monde, le zoom et la position qu'elle avait à sa fermeture sont rétablis.";
TWM_OPTIONS_TAB_BROWSER = "Fenêtre autonome";
TWM_OPTIONS_TAB_INTEGRATIONS = "Intégrations";
TWM_OPTIONS_TOMTOM_WAYPOINTS = "Afficher les points de passage TomTom";
TWM_TOOLTIP_OPT_TOMTOMWAYPOINTS = "Affiche les points de passage de TomTom sur la carte de TerrainWorldMap. Un clic droit sur un point de passage ouvre son menu TomTom, et la touche de modification de TomTom (Alt par défaut) avec un clic droit sur la carte crée un point de passage, comme sur la carte du monde.";
TWM_OPTIONS_LEATRIXMAPS_CLICK = "Ouvrir la carte de l'instance au clic";
TWM_TOOLTIP_OPT_LEATRIXMAPSCLICK = "Un clic sur une icône de donjon ou de raid affichée par Leatrix Maps sur la carte du monde ouvre la carte de cette instance dans la fenêtre TerrainWorldMap. Si plusieurs instances partagent une icône, une liste de choix apparaît.";
TWM_OPTIONS_ENABLEBUTTON = "Activer le bouton sur la minicarte";
TWM_OPTIONS_TRACKONSHOW = "Centrer sur le joueur à l'ouverture";
TWM_OPTIONS_ALPHA = "Opacité";
TWM_OPTIONS_ICONSIZE = "Taille des icônes";
TWM_OPTIONS_RESETPOSITION = "Réinitialiser aux valeurs par défaut";

TWM_OPTIONS_TILEFILTER = "Filtrage des tuiles";
TWM_OPTIONS_TILEFILTER_LINEAR = "Doux (linéaire)";
TWM_OPTIONS_TILEFILTER_LINEAR_DESC = "Mélange les pixels voisins entre eux. Filtrage par défaut du jeu - adoucit légèrement le terrain, surtout en zoomant.";
TWM_OPTIONS_TILEFILTER_TRILINEAR = "Doux + Mipmaps (trilinéaire)";
TWM_OPTIONS_TILEFILTER_TRILINEAR_DESC = "Le même mélange que Doux, avec en plus un échantillonnage mipmap pour un rendu plus propre en dézoomant.";
TWM_OPTIONS_TILEFILTER_NEAREST = "Net (plus proche voisin)";
TWM_OPTIONS_TILEFILTER_NEAREST_DESC = "Aucun mélange - garde les contours du terrain nets, mais montre une pixellisation visible en zoomant beaucoup.";

TWM_TOOLTIP_OPT_ENABLEBUTTON = "Affiche une icône TerrainWorldMap déplaçable sur la minicarte. Clic gauche pour ouvrir la fenêtre, clic droit pour un menu d'accès rapide.";
TWM_TOOLTIP_OPT_DRAWUNDERWATER = "Affiche la version immergée des tuiles de terrain côtières (par ex. Vashj'ir, le littoral inondé de Pandarie) au lieu du décor terrestre en dessous. Disponible uniquement là où les données de ce client incluent des variantes de tuiles sous-marines.";
TWM_TOOLTIP_OPT_CHILDMAPTILES = "Affiche aussi toute zone que la hiérarchie des cartes de Blizzard classe nominalement sous un continent, alors que son terrain réel se trouve sur un autre - par exemple, les zones de départ Draeneï (Île d'Azuremyst, Île de Bloodmyst) apparaissent ici sous Kalimdor, et les zones de départ Elfe de sang (Bois d'Eversong, Landes fantômes, Île de Quel'Danas) sous Royaume de l'Est. Remarque : des tuiles de zones qui se chevauchent peuvent apparaître à cause de la façon dont leurs coordonnées fonctionnent, c'est pourquoi cette option est facultative.";
TWM_TOOLTIP_OPT_WORLDVIEWTILES = "Superpose le vrai terrain sur la vue continent/monde dézoomée de la carte du monde. Cela peut provoquer quelques saccades en consultant cette carte, c'est pourquoi c'est rendu facultatif.";
TWM_TOOLTIP_OPT_CITYMAPTILES = "Superpose le vrai terrain sur les cartes de ville (par ex. Hurlevent, Orgrimmar) ouvertes depuis la carte du monde. Désactivez ceci si vous préférez le décor de ville original - par exemple, le vrai terrain ne convient pas bien à Fossoyeuse. « Activé + bâtiments » affiche en plus les bâtiments de la ville (leur plan de minicarte pré-calculé) par-dessus le terrain.";
TWM_TOOLTIP_OPT_TRACKONSHOW = "Centre et zoome automatiquement la fenêtre TerrainWorldMap sur votre position actuelle à chaque ouverture.";
TWM_TOOLTIP_OPT_WMOTILEMANAGEMENT = "Permet d'afficher ou de masquer manuellement des groupes de tuiles de minicarte WMO pré-calculées sur la carte.";
TWM_TOOLTIP_OPT_SHOWDEVELOPMENTMAPS = "Affiche dans la liste des cartes celles qui existent dans les données du client mais ne sont pas accessibles aux joueurs : inachevées, supprimées ou remplacées par des versions plus récentes.";
TWM_TOOLTIP_OPT_SHOWLANDMARKS ="Active/désactive les marqueurs de sous-zones - auberges, grottes, lacs et autres points d'intérêt similaires - affichés sur la carte.";
TWM_TOOLTIP_OPT_SHOWGRAVEYARDS = "Active/désactive les marqueurs de cimetières sur la carte.";
TWM_TOOLTIP_OPT_SHOWCAPITALS = "Active/désactive les marqueurs de capitales sur la carte.";
TWM_TOOLTIP_OPT_SHOWDUNGEONS = "Active/désactive les marqueurs d'entrée de donjons et de raids sur la carte.";
TWM_TOOLTIP_OPT_ALPHA = "Définit l'opacité de la fenêtre TerrainWorldMap.";
TWM_OPTIONS_ALPHA_MODE = "Mode d'opacité";
TWM_OPTIONS_ALPHA_MODE_ALWAYS = "Toujours";
TWM_OPTIONS_ALPHA_MODE_INACTIVE = "Quand la souris est hors de la fenêtre";
TWM_TOOLTIP_OPT_ALPHAMODE = "Toujours : la fenêtre a en permanence l'opacité définie ci-dessus. Quand la souris est hors de la fenêtre : la fenêtre est totalement opaque tant que la souris est dessus, puis s'estompe jusqu'à cette opacité quand la souris la quitte. Tant que le menu des options (bouton en forme de roue dentée) est ouvert, l'aspect estompé est affiché, pour voir l'effet du curseur.";
TWM_TOOLTIP_OPT_ICONSIZE = "Change la taille de tous les marqueurs de points affichés sur la carte.";
TWM_TOOLTIP_OPT_RESETPOSITION = "Réinitialise la position et la taille de la fenêtre TerrainWorldMap, ainsi que chaque case et curseur de cet onglet, à leurs valeurs par défaut. Utile si quelque chose s'est mal passé avec la fenêtre (par ex. coincée hors écran ou d'une taille inutilisable).";
TWM_TOOLTIP_OPT_SHOWFLIGHTMASTERS = "Active/désactive les marqueurs de maîtres du vol sur la carte, colorés selon la faction, avec une icône distincte pour les neutres.";
TWM_TOOLTIP_OPT_SHOWENEMYFLIGHTMASTERS = "Affiche aussi les maîtres du vol de la faction adverse. Sans cela, seuls les maîtres du vol de votre propre faction et les neutres sont affichés, comme sur la vraie carte des vols en jeu.";
TWM_TOOLTIP_OPT_TOGGLEFLIGHTPATHS = "Affiche en permanence toutes les routes de vol connues sur la carte. Si désactivé, survoler un maître du vol affiche uniquement les routes partant de celui-ci (avec Alt enfoncée, celles qui y arrivent). Dans les deux cas, maintenez Maj pour voir le vrai tracé courbe d'une route au lieu d'une ligne droite. Peut ralentir le jeu sur les continents avec beaucoup de routes, surtout avec Maj enfoncée.";
TWM_TOOLTIP_OPT_FLIGHTPATHTHICKNESS = "Définit l'épaisseur des lignes de routes de vol, en pixels à l'écran.";
TWM_TOOLTIP_OPT_FLIGHTPATHINTERPOLATION = "Adoucit le vrai tracé courbe d'une route de vol (Maj enfoncée) en ajoutant des points calculés entre les points d'origine, au lieu d'une ligne brisée visiblement anguleuse. 0 désactive cet effet. Appliqué uniquement au maître du vol actuellement survolé, jamais à la vue complète du continent de \"Basculer les routes de vol\", afin d'éviter les ralentissements.";

TWM_CATEGORY_CONTINENTS = "Continents";
TWM_CATEGORY_DUNGEONS = "Donjons";
TWM_CATEGORY_RAIDS = "Raids";
TWM_CATEGORY_SCENARIOS = "Scénarios";
TWM_CATEGORY_BATTLEGROUNDS = "Champs de bataille";
TWM_CATEGORY_ARENAS = "Arènes";

-- Same titles as the frFR client's own Achievement_Category data: only Classic is translated.
TWM_EXPANSION_0 = "Classique";
TWM_EXPANSION_1 = "The Burning Crusade";
TWM_EXPANSION_2 = "Wrath of the Lich King";
TWM_EXPANSION_3 = "Cataclysm";
TWM_EXPANSION_4 = "Mists of Pandaria";
TWM_POINTS_GRAVEYARDS = "Cimetières";

TWM_OPTIONS_SHOW_TERRAIN = "Afficher le terrain";
TWM_OPTIONS_SHOW_WMO_OVERLAY = "Afficher les couches WMO";
TWM_OPTIONS_WMO_TILE_MANAGEMENT = "Gestion des tuiles WMO";
TWM_OPTIONS_WMO_SHOW_ALL = "Tout afficher";
TWM_OPTIONS_WMO_GROUP_BY_NAME = "Regrouper les groupes par nom";
TWM_TOOLTIP_OPT_WMOGROUPBYNAME = "Regroupe par nom les groupes de la gestion des tuiles WMO. Désactivé : liste simple, chaque groupe précédé de l'ID WMO et du numéro de groupe.";
TWM_OPTIONS_SHOW_DEVELOPMENT_MAPS = "Afficher les cartes inaccessibles";
TWM_OPTIONS_AREA_FILL = "Remplir le secteur";
TWM_TOOLTIP_OPT_AREAFILL = "Remplit aussi le secteur entouré tant que Maj est maintenu (le contour est toujours tracé).";
TWM_OPTIONS_TOOLTIP_POSITION = "Position de l'infobulle";
TWM_TOOLTIP_OPT_TOOLTIPPOSITION = "Où l'infobulle d'un marqueur de la carte est affichée par rapport au curseur de la souris.";
TWM_OPTIONS_TOOLTIP_POS_TOPLEFT = "En haut à gauche";
TWM_OPTIONS_TOOLTIP_POS_TOPRIGHT = "En haut à droite";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMLEFT = "En bas à gauche";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMRIGHT = "En bas à droite";
TWM_OPTIONS_TOOLTIP_POS_CURSOR = "Au-dessus du curseur";
TWM_OPTIONS_MAP_INERTIA = "Inertie de la carte";
TWM_TOOLTIP_OPT_MAPINERTIA = "Après un glissement rapide, la carte continue un instant et ralentit d'elle-même.";
TWM_OPTIONS_SHOW_COORDINATES = "Afficher les coordonnées";
TWM_TOOLTIP_OPT_SHOWCOORDINATES = "Affiche les coordonnées à l'extrémité droite du bas de la fenêtre : les vôtres dans la zone où vous êtes et, tant que la souris est sur la carte, juste après celles sous le curseur (en doré). Masquées si la fenêtre est trop étroite.";
TWM_OPTIONS_AUTOHIDE_CONTROLS = "Estomper les commandes quand la souris est hors de la fenêtre";
TWM_TOOLTIP_OPT_AUTOHIDECONTROLS = "Fait disparaître en fondu l'en-tête, le pied de page et tous les boutons quand la souris quitte la fenêtre TerrainWorldMap, et les fait réapparaître à son retour.";
TWM_OPTIONS_GROUP_WINDOW = "Fenêtre";
TWM_OPTIONS_GROUP_MARKERS = "Marqueurs de la carte";
TWM_OPTIONS_GROUP_FLIGHTPATHS = "Routes de vol";
TWM_OPTIONS_GROUP_EXTRAS = "Divers";
TWM_WMO_HEIGHT_CUTOFF = "Limite de hauteur";
TWM_OPTIONS_SHOW_LANDMARKS = "Afficher les points de repère";
TWM_OPTIONS_SHOW_GRAVEYARDS = "Afficher les cimetières";
TWM_OPTIONS_SHOW_CAPITALS = "Afficher les capitales";
TWM_OPTIONS_SHOW_DUNGEONS = "Afficher les donjons";
TWM_OPTIONS_SHOW_FLIGHTMASTERS = "Afficher les maîtres du vol";
TWM_OPTIONS_SHOW_ENEMY_FLIGHTMASTERS = "Afficher les maîtres du vol de la faction adverse";
TWM_TRANSPORT = "Transport";
TWM_TRANSPORT_ROUTE = "%s vers %s";
TWM_SEARCH = "Rechercher";
TWM_TOOLTIP_SEARCH = "Trouve par son nom une zone, un lieu remarquable, un maître du vol, un donjon, un raid, un bateau ou un zeppelin et centre la carte dessus.";
TWM_SEARCH_HINT = "Saisissez un nom...";
TWM_SEARCH_NO_RESULTS = "Aucun résultat";
TWM_OPTIONS_SHOW_ACTIVE_FLIGHT = "Afficher le vol en cours";
TWM_TOOLTIP_OPT_SHOWACTIVEFLIGHT = "Dessine sur la carte la route du vol en cours sous forme d'une ligne dorée. Survolez-la pour voir ses escales.";
TWM_OPTIONS_SHOW_BG_PLAYERS = "Afficher les joueurs sur les champs de bataille";
TWM_TOOLTIP_OPT_SHOWBGPLAYERS = "Affiche votre personnage et votre équipe sur les cartes des champs de bataille.";
TWM_FLAG = "Drapeau";
TWM_OPTIONS_SHOW_BG_OBJECTIVES = "Afficher les objectifs des champs de bataille";
TWM_TOOLTIP_OPT_SHOWBGOBJECTIVES = "Tours, cimetières et autres points d'un champ de bataille, avec leur détenteur actuel.";
TWM_OPTIONS_SHOW_TRANSPORTS = "Afficher les transports";
TWM_TOOLTIP_OPT_SHOWTRANSPORTS = "Active/désactive les marqueurs des quais de bateaux et de zeppelins sur la carte. Maintenez Maj et survolez-en un pour voir sa route, cliquez dessus pour aller à l'autre bout de la route.";
TWM_OPTIONS_TOGGLE_FLIGHTPATHS = "Basculer les routes de vol";
TWM_FLIGHT_ROUTE = "Itinéraire de vol";
TWM_OPTIONS_FLIGHTPATH_THICKNESS = "Épaisseur des routes de vol";
TWM_OPTIONS_FLIGHTPATH_INTERPOLATION = "Lissage des routes de vol";


BINDING_NAME_TWM_TOGGLE = "Afficher/masquer la fenêtre TerrainWorldMap";
BINDING_HEADER_TWM = TWM_TITLE;

end
