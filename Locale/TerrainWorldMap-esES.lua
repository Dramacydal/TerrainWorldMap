
if (GetLocale() == "esES" or GetLocale() == "esMX") then

-- One file for both Spanish clients; they differ only in the word for dungeons.
local dungeons = GetLocale() == "esMX" and "calabozos" or "mazmorras";
local Dungeons = dungeons:sub(1, 1):upper() .. dungeons:sub(2);

TWM_BUTTON_TOOLTIP1 = "TerrainWorldMap";
TWM_PLAYERJUMP = "Ir al jugador";
TWM_TOOLTIP_PLAYERJUMP = "Centra el mapa en tu personaje.";
TWM_TOOLTIP_PLAYERJUMP_FOLLOW = "Mayús+clic: activa o desactiva el modo de seguimiento (el mapa te sigue; solo en continentes). Arrastrar el mapa lo desactiva.";
TWM_TOOLTIP_CLICK_OPEN_MAP = "Clic: abrir este mapa";
TWM_TOOLTIP_CLICK_GO_TO_DESTINATION = "Clic: ir al destino";
TWM_OPTIONSBUTTON = "Opciones";
TWM_TOOLTIP_OPTIONSMENU = "Haz clic para mostrar el men\195\186.";

-- Minimap/world-map button tooltips and right-click context menu
TWM_TOOLTIP_LEFTCLICK_OPEN = "|cff40ff40Clic izquierdo|r: abrir TerrainWorldMap";
TWM_TOOLTIP_SHIFTLEFTCLICK_OPEN = "|cff40ff40Mayús + clic izquierdo|r: abrir y centrar en ti";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_ON = "|cff40ff40Clic izquierdo|r: activar la superposición del mapa";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_OFF = "|cff40ff40Clic izquierdo|r: desactivar la superposición del mapa";
TWM_TOOLTIP_RIGHTCLICK_MENU = "|cff40ff40Clic derecho|r: menú";
TWM_MENU_OPEN = "Abrir TerrainWorldMap";
TWM_MENU_SETTINGS = "Opciones";
TWM_MENU_CHILDMAP_TILES = "Dibujar teselas de los mapas secundarios";
TWM_MENU_WORLDVIEW_TILES = "Dibujar teselas en el mapa de Azeroth (mundo)";
TWM_MENU_CITYMAP_TILES = "Dibujar teselas en los mapas de ciudad";
TWM_CITYMAP_MODE_OFF = "Desactivado";
TWM_CITYMAP_MODE_TERRAIN = "Activado";
TWM_CITYMAP_MODE_BUILDINGS = "Activado + edificios";
TWM_MENU_DRAW_UNDERWATER = "Mostrar el terreno submarino";
TWM_WORLDMAP_OVERLAY_ON = "TerrainWorldMap: superposición del mapa del mundo ACTIVADA";
TWM_WORLDMAP_OVERLAY_OFF = "TerrainWorldMap: superposición del mapa del mundo DESACTIVADA";
TWM_DEBUG_TILES_ON = "TerrainWorldMap: etiquetas de depuración de teselas ACTIVADAS";
TWM_DEBUG_TILES_OFF = "TerrainWorldMap: etiquetas de depuración de teselas DESACTIVADAS";

TWM_OPTIONS_VERSION = "Versión %s";
TWM_OPTIONS_TAB_WORLDMAP = "Mapa del mundo";
TWM_OPTIONS_WORLDMAP_ZOOM_INCREASE = "Aumentar el nivel de zoom";
TWM_OPTIONS_WORLDMAP_ZOOM_LEVEL = "Nivel de zoom";
TWM_OPTIONS_WORLDMAP_ZOOM_RESTORE = "Restaurar el nivel de zoom al abrir";
TWM_TOOLTIP_OPT_WORLDMAPZOOMINCREASE = "Permite acercar el mapa del mundo y el minimapa del campo de batalla más de lo que permite normalmente el juego.";
TWM_TOOLTIP_OPT_WORLDMAPZOOMLEVEL = "El zoom máximo, como múltiplo de la vista en la que todo el mapa cabe en la ventana (x1).";
TWM_TOOLTIP_OPT_WORLDMAPZOOMRESTORE = "Al volver a abrir el mapa del mundo se restaura el zoom y la posición con los que se cerró.";
TWM_OPTIONS_TAB_BROWSER = "Ventana independiente";
TWM_OPTIONS_TAB_INTEGRATIONS = "Integraciones";
TWM_OPTIONS_TOMTOM_WAYPOINTS = "Mostrar puntos de ruta de TomTom";
TWM_TOOLTIP_OPT_TOMTOMWAYPOINTS = "Muestra los puntos de ruta de TomTom en el mapa de TerrainWorldMap. Un clic derecho en un punto de ruta abre su menú de TomTom, y el modificador de TomTom (Alt por defecto) con clic derecho en el mapa crea un punto de ruta, como en el mapa del mundo.";
TWM_OPTIONS_LEATRIXMAPS_CLICK = "Abrir mapa de instancia al hacer clic";
TWM_TOOLTIP_OPT_LEATRIXMAPSCLICK = "Al hacer clic en un icono de " .. dungeons .. " o banda que Leatrix Maps muestra en el mapa del mundo, el mapa de esa instancia se abre en la ventana de TerrainWorldMap. Si varias instancias comparten un icono, aparece una lista para elegir.";
TWM_OPTIONS_ENABLEBUTTON = "Activar el botón del minimapa";
TWM_OPTIONS_TRACKONSHOW = "Centrar en el jugador al abrir";
TWM_OPTIONS_ALPHA = "Opacidad";
TWM_OPTIONS_ICONSIZE = "Tamaño de los iconos";
TWM_OPTIONS_RESETPOSITION = "Restablecer valores predeterminados";

TWM_OPTIONS_TILEFILTER = "Filtrado de teselas";
TWM_OPTIONS_TILEFILTER_LINEAR = "Suave (lineal)";
TWM_OPTIONS_TILEFILTER_LINEAR_DESC = "Mezcla los píxeles vecinos entre sí. Es el filtrado predeterminado del juego: difumina ligeramente el terreno, sobre todo al acercar.";
TWM_OPTIONS_TILEFILTER_TRILINEAR = "Suave + mipmaps (trilineal)";
TWM_OPTIONS_TILEFILTER_TRILINEAR_DESC = "La misma mezcla que Suave, con muestreo de mipmaps para un resultado más limpio al alejar.";
TWM_OPTIONS_TILEFILTER_NEAREST = "Nítido (vecino más cercano)";
TWM_OPTIONS_TILEFILTER_NEAREST_DESC = "Sin mezcla: mantiene nítidos los bordes del terreno, pero se nota la pixelación al acercar mucho.";

TWM_TOOLTIP_OPT_ENABLEBUTTON = "Muestra un icono de TerrainWorldMap movible en el minimapa. El clic izquierdo abre la ventana y el clic derecho abre un menú de acceso rápido.";
TWM_TOOLTIP_OPT_DRAWUNDERWATER = "Dibuja la versión sumergida de las teselas de terreno costeras (p. ej., Vashj'ir, la costa inundada de Pandaria) en lugar del dibujo de tierra firme. Solo disponible si los datos de este cliente incluyen variantes submarinas de las teselas.";
TWM_TOOLTIP_OPT_CHILDMAPTILES = "Dibuja también cualquier zona que la jerarquía de mapas de Blizzard asigna nominalmente a un continente aunque su terreno real esté en otro; por ejemplo, las zonas iniciales de los draenei (Isla Azur, Isla Bruma de Sangre) aparecen aquí bajo Kalimdor, y las de los elfos de sangre (Bosque de Canción Eterna, Tierras Fantasma, Isla de Quel'Danas) bajo los Reinos del Este. Nota: pueden aparecer teselas de zonas superpuestas por cómo funcionan sus coordenadas, por eso es una opción.";
TWM_TOOLTIP_OPT_WORLDVIEWTILES = "Superpone teselas de terreno reales en la vista alejada de continentes y mundo del mapa del mundo. Puede provocar algunos tirones al ver ese mapa, por eso es opcional.";
TWM_TOOLTIP_OPT_CITYMAPTILES = "Superpone teselas de terreno reales en los mapas de ciudad (p. ej., Ventormenta, Orgrimmar) abiertos desde el mapa del mundo. Desactívalo si prefieres ver el dibujo original del mapa de la ciudad; por ejemplo, el terreno real no encaja bien en Entrañas. «Activado + edificios» dibuja además los edificios de la ciudad (su plano de minimapa precalculado) sobre el terreno.";
TWM_TOOLTIP_OPT_TRACKONSHOW = "Centra y acerca automáticamente la ventana de TerrainWorldMap a tu posición actual cada vez que se abre.";
TWM_TOOLTIP_OPT_WMOTILEMANAGEMENT = "Permite mostrar u ocultar manualmente grupos de teselas de minimapa WMO precalculadas en el mapa.";
TWM_TOOLTIP_OPT_SHOWDEVELOPMENTMAPS = "Muestra en la lista de mapas los que existen en los datos del cliente pero no son accesibles para los jugadores: inacabados, eliminados o sustituidos por versiones más recientes.";
TWM_TOOLTIP_OPT_SHOWLANDMARKS = "Activa o desactiva los marcadores de subzonas (posadas, cuevas, lagos y otros puntos de interés similares) en el mapa.";
TWM_TOOLTIP_OPT_SHOWGRAVEYARDS = "Activa o desactiva los marcadores de cementerios en el mapa.";
TWM_TOOLTIP_OPT_SHOWCAPITALS = "Activa o desactiva los marcadores de capitales en el mapa.";
TWM_TOOLTIP_OPT_SHOWDUNGEONS = "Activa o desactiva los marcadores de entrada de " .. dungeons .. " y bandas en el mapa.";
TWM_TOOLTIP_OPT_ALPHA = "Define la opacidad de la ventana de TerrainWorldMap.";
TWM_OPTIONS_ALPHA_MODE = "Modo de opacidad";
TWM_OPTIONS_ALPHA_MODE_ALWAYS = "Siempre";
TWM_OPTIONS_ALPHA_MODE_INACTIVE = "Cuando el ratón está fuera de la ventana";
TWM_TOOLTIP_OPT_ALPHAMODE = "Siempre: la ventana mantiene siempre la opacidad indicada arriba. Cuando el ratón está fuera de la ventana: la ventana es totalmente opaca mientras el ratón está sobre ella y se desvanece hasta esa opacidad cuando el ratón se va. Con el menú de opciones (botón del engranaje) abierto se muestra el aspecto atenuado, para ver el efecto del control deslizante.";
TWM_TOOLTIP_OPT_ICONSIZE = "Cambia el tamaño de todos los marcadores que se muestran en el mapa.";
TWM_TOOLTIP_OPT_RESETPOSITION = "Restablece la posición y el tamaño de la ventana de TerrainWorldMap, así como todas las casillas y deslizadores de esta pestaña, a sus valores predeterminados. Útil si algo ha fallado con la ventana (p. ej., se ha quedado fuera de la pantalla o con un tamaño inutilizable).";
TWM_TOOLTIP_OPT_SHOWFLIGHTMASTERS = "Activa o desactiva los marcadores de maestros de vuelo en el mapa, coloreados según la facción, con un icono distinto para los neutrales.";
TWM_TOOLTIP_OPT_SHOWENEMYFLIGHTMASTERS = "Muestra también los maestros de vuelo de la facción contraria. Sin esta opción solo se muestran los maestros de vuelo de tu facción y los neutrales, igual que en el mapa de vuelo real del juego.";
TWM_TOOLTIP_OPT_TOGGLEFLIGHTPATHS = "Dibuja siempre todas las rutas de vuelo conocidas en el mapa. Si está desactivado, al pasar el cursor sobre un maestro de vuelo solo se muestran las rutas que salen de él (con Alt pulsado, las que llegan a él). En ambos casos, mantén Mayús pulsado para ver el trazado curvo real de una ruta en lugar de una línea recta. Puede ralentizar el juego en continentes con muchas rutas, sobre todo con Mayús pulsado.";
TWM_TOOLTIP_OPT_FLIGHTPATHTHICKNESS = "Define el grosor de las líneas de las rutas de vuelo, en píxeles de pantalla.";
TWM_TOOLTIP_OPT_FLIGHTPATHINTERPOLATION = "Suaviza el trazado curvo real de una ruta de vuelo (con Mayús pulsado) añadiendo puntos calculados entre los originales, en lugar de una línea quebrada con ángulos visibles. 0 lo desactiva. Solo se aplica al maestro de vuelo sobre el que tienes el cursor, nunca a la vista completa del continente de \"Alternar rutas de vuelo\", para evitar ralentizaciones.";

TWM_CATEGORY_CONTINENTS = "Continentes";
TWM_CATEGORY_DUNGEONS = Dungeons;
TWM_CATEGORY_RAIDS = "Bandas";
TWM_CATEGORY_SCENARIOS = "Escenarios";
TWM_CATEGORY_BATTLEGROUNDS = "Campos de batalla";
TWM_CATEGORY_ARENAS = "Arenas";

-- Same titles as the esES/esMX clients' own EXPANSION_NAME<N> strings (Classic: "World of Warcraft: Clásico").
TWM_EXPANSION_0 = "Clásico";
TWM_EXPANSION_1 = "The Burning Crusade";
TWM_EXPANSION_2 = "Wrath of the Lich King";
TWM_EXPANSION_3 = "Cataclysm";
TWM_EXPANSION_4 = "Mists of Pandaria";
TWM_POINTS_GRAVEYARDS = "Cementerios";

TWM_OPTIONS_SHOW_TERRAIN = "Mostrar terreno";
TWM_OPTIONS_SHOW_WMO_OVERLAY = "Mostrar capas WMO";
TWM_OPTIONS_WMO_TILE_MANAGEMENT = "Gestión de teselas WMO";
TWM_OPTIONS_WMO_SHOW_ALL = "Mostrar todo";
TWM_OPTIONS_WMO_GROUP_BY_NAME = "Agrupar los grupos por nombre";
TWM_TOOLTIP_OPT_WMOGROUPBYNAME = "Agrupa por nombre los grupos de la gestión de teselas WMO. Desactivado: lista plana, cada grupo con su ID de WMO y su número de grupo delante.";
TWM_OPTIONS_SHOW_DEVELOPMENT_MAPS = "Mostrar mapas inaccesibles";
TWM_OPTIONS_AREA_FILL = "Rellenar el área";
TWM_TOOLTIP_OPT_AREAFILL = "Rellena también el área resaltada mientras se mantiene Mayús (el contorno se dibuja siempre).";
TWM_OPTIONS_TOOLTIP_POSITION = "Posición del tooltip";
TWM_TOOLTIP_OPT_TOOLTIPPOSITION = "Dónde se muestra el tooltip de un marcador del mapa respecto al cursor del ratón.";
TWM_OPTIONS_TOOLTIP_POS_TOPLEFT = "Arriba a la izquierda";
TWM_OPTIONS_TOOLTIP_POS_TOPRIGHT = "Arriba a la derecha";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMLEFT = "Abajo a la izquierda";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMRIGHT = "Abajo a la derecha";
TWM_OPTIONS_TOOLTIP_POS_CURSOR = "Encima del cursor";
TWM_OPTIONS_MAP_INERTIA = "Inercia del mapa";
TWM_TOOLTIP_OPT_MAPINERTIA = "Tras arrastrar rápido, el mapa sigue deslizándose un momento y se detiene solo.";
TWM_OPTIONS_SHOW_COORDINATES = "Mostrar coordenadas";
TWM_TOOLTIP_OPT_SHOWCOORDINATES = "Muestra las coordenadas en el extremo derecho del pie de la ventana: las tuyas en la zona en la que estás y, mientras el ratón está sobre el mapa, justo después las del cursor (en dorado). Se ocultan si la ventana es demasiado estrecha.";
TWM_OPTIONS_AUTOHIDE_CONTROLS = "Atenuar los controles cuando el ratón está fuera de la ventana";
TWM_TOOLTIP_OPT_AUTOHIDECONTROLS = "Desvanece el encabezado, el pie y todos los botones cuando el ratón sale de la ventana de TerrainWorldMap, y los vuelve a mostrar cuando regresa.";
TWM_OPTIONS_GROUP_WINDOW = "Ventana";
TWM_OPTIONS_GROUP_MARKERS = "Marcadores del mapa";
TWM_OPTIONS_GROUP_FLIGHTPATHS = "Rutas de vuelo";
TWM_OPTIONS_GROUP_EXTRAS = "Extras";
TWM_WMO_HEIGHT_CUTOFF = "Límite de altura";
TWM_OPTIONS_SHOW_LANDMARKS = "Mostrar puntos de interés";
TWM_OPTIONS_SHOW_GRAVEYARDS = "Mostrar cementerios";
TWM_OPTIONS_SHOW_CAPITALS = "Mostrar capitales";
TWM_OPTIONS_SHOW_DUNGEONS = "Mostrar " .. dungeons;
TWM_OPTIONS_SHOW_FLIGHTMASTERS = "Mostrar maestros de vuelo";
TWM_OPTIONS_SHOW_ENEMY_FLIGHTMASTERS = "Mostrar maestros de vuelo de la facción contraria";
TWM_TRANSPORT = "Transporte";
TWM_TRANSPORT_ROUTE = "%s a %s";
TWM_SEARCH = "Buscar";
TWM_TOOLTIP_SEARCH = "Busca por nombre una zona, un punto de interés, un maestro de vuelo, una mazmorra, una banda, un barco o un zepelín y centra el mapa en él.";
TWM_SEARCH_HINT = "Escribe un nombre...";
TWM_SEARCH_NO_RESULTS = "Sin resultados";
TWM_OPTIONS_SHOW_ACTIVE_FLIGHT = "Mostrar el vuelo actual";
TWM_TOOLTIP_OPT_SHOWACTIVEFLIGHT = "Dibuja en el mapa la ruta del vuelo en curso como una línea dorada. Al pasar el ratón por encima se muestran sus paradas.";
TWM_OPTIONS_SHOW_BG_PLAYERS = "Mostrar jugadores en campos de batalla";
TWM_TOOLTIP_OPT_SHOWBGPLAYERS = "Muestra a ti y a tu equipo en los mapas de campos de batalla.";
TWM_FLAG = "Bandera";
TWM_OPTIONS_SHOW_BG_OBJECTIVES = "Mostrar objetivos del campo de batalla";
TWM_TOOLTIP_OPT_SHOWBGOBJECTIVES = "Torres, cementerios y otros puntos del campo de batalla, con su due\195\177o actual.";
TWM_OPTIONS_SHOW_TRANSPORTS = "Mostrar transportes";
TWM_TOOLTIP_OPT_SHOWTRANSPORTS = "Activa o desactiva los marcadores de los muelles de barcos y zepelines en el mapa. Al pasar el ratón por uno con Mayús pulsada se muestra su ruta; al hacer clic se va al otro extremo de la ruta.";
TWM_OPTIONS_TOGGLE_FLIGHTPATHS = "Alternar rutas de vuelo";
TWM_FLIGHT_ROUTE = "Ruta de vuelo";
TWM_OPTIONS_FLIGHTPATH_THICKNESS = "Grosor de las rutas de vuelo";
TWM_OPTIONS_FLIGHTPATH_INTERPOLATION = "Suavizado de las rutas de vuelo";


BINDING_NAME_TWM_TOGGLE = "Mostrar u ocultar la ventana de TerrainWorldMap";
BINDING_HEADER_TWM = TWM_TITLE;

end
