--                                                -*- coding: utf-8 -*-
-- Translated by:
-- 2006-07-12 lulu[EasyUI]

if(GetLocale() == "zhCN") then

TWM_BUTTON_TOOLTIP1 = "地形世界地图";
TWM_PLAYERJUMP = "玩家位置";
TWM_TOOLTIP_PLAYERJUMP = "将地图居中到你的角色。";
TWM_TOOLTIP_PLAYERJUMP_FOLLOW = "Shift+点击：开启/关闭跟随模式（地图会持续跟随你；仅限大陆）。拖动地图会关闭跟随。";
TWM_TOOLTIP_CLICK_OPEN_MAP = "点击：打开此地图";
TWM_TOOLTIP_CLICK_GO_TO_DESTINATION = "点击：前往目的地";
TWM_OPTIONSBUTTON = "设定";
TWM_TOOLTIP_OPTIONSMENU = "点击打开菜单。";

-- 小地图/世界地图按钮的提示和右键菜单
TWM_TOOLTIP_LEFTCLICK_OPEN = "|cff40ff40左键|r：打开地形世界地图";
TWM_TOOLTIP_SHIFTLEFTCLICK_OPEN = "|cff40ff40Shift+左键|r：打开并以你为中心";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_ON = "|cff40ff40左键|r：启用烘焙地图叠加层";
TWM_TOOLTIP_LEFTCLICK_OVERLAY_OFF = "|cff40ff40左键|r：禁用烘焙地图叠加层";
TWM_TOOLTIP_RIGHTCLICK_MENU = "|cff40ff40右键|r：菜单";
TWM_MENU_OPEN = "打开地形世界地图";
TWM_MENU_SETTINGS = "设定";
TWM_MENU_CHILDMAP_TILES = "绘制子地图贴图";
TWM_MENU_WORLDVIEW_TILES = "在艾泽拉斯（世界）地图上绘制贴图";
TWM_MENU_CITYMAP_TILES = "在城市地图上绘制贴图";
TWM_CITYMAP_MODE_OFF = "关闭";
TWM_CITYMAP_MODE_TERRAIN = "开启";
TWM_CITYMAP_MODE_BUILDINGS = "开启 + 建筑";
TWM_MENU_DRAW_UNDERWATER = "显示水下地形";
TWM_WORLDMAP_OVERLAY_ON = "地形世界地图：世界地图叠加层 开启";
TWM_WORLDMAP_OVERLAY_OFF = "地形世界地图：世界地图叠加层 关闭";
TWM_DEBUG_TILES_ON = "地形世界地图：贴图调试标签 开启";
TWM_DEBUG_TILES_OFF = "地形世界地图：贴图调试标签 关闭";

TWM_OPTIONS_VERSION = "版本 %s";
TWM_OPTIONS_TAB_WORLDMAP = "世界地图";
TWM_OPTIONS_WORLDMAP_ZOOM_INCREASE = "提高缩放等级";
TWM_OPTIONS_WORLDMAP_ZOOM_LEVEL = "缩放等级";
TWM_OPTIONS_WORLDMAP_ZOOM_RESTORE = "打开时恢复缩放等级";
TWM_TOOLTIP_OPT_WORLDMAPZOOMINCREASE = "允许将世界地图和战场小地图放大到超过游戏默认的程度。";
TWM_TOOLTIP_OPT_WORLDMAPZOOMLEVEL = "最大缩放倍数，以整张地图恰好适合窗口时为 x1。";
TWM_TOOLTIP_OPT_WORLDMAPZOOMRESTORE = "再次打开世界地图时，恢复关闭时的缩放和位置。";
TWM_OPTIONS_TAB_BROWSER = "浏览器";
TWM_OPTIONS_TAB_INTEGRATIONS = "集成";
TWM_OPTIONS_TOMTOM_WAYPOINTS = "显示 TomTom 路径点";
TWM_TOOLTIP_OPT_TOMTOMWAYPOINTS = "在 TerrainWorldMap 地图上显示 TomTom 路径点。右键点击路径点会打开其 TomTom 菜单；按住 TomTom 的修饰键（默认为 Alt）并右键点击地图可创建路径点，与世界地图上的操作相同。";
TWM_OPTIONS_LEATRIXMAPS_CLICK = "点击图标打开副本地图";
TWM_TOOLTIP_OPT_LEATRIXMAPSCLICK = "点击 Leatrix Maps 在世界地图上显示的地下城或团队副本图标，会在 TerrainWorldMap 窗口中打开该副本的地图。如果多个副本共用一个图标，则会弹出选择列表。";
TWM_OPTIONS_ENABLEBUTTON = "开启按钮";
TWM_OPTIONS_TRACKONSHOW = "缩放至玩家可见";
TWM_OPTIONS_ALPHA = "透明度";
TWM_OPTIONS_ICONSIZE = "图标大小";
TWM_OPTIONS_RESETPOSITION = "恢复默认设置";

TWM_OPTIONS_TILEFILTER = "贴图过滤方式";
TWM_OPTIONS_TILEFILTER_LINEAR = "平滑（线性）";
TWM_OPTIONS_TILEFILTER_LINEAR_DESC = "混合相邻像素。游戏默认的过滤方式——放大时地形会略微模糊。";
TWM_OPTIONS_TILEFILTER_TRILINEAR = "平滑+多级纹理（三线性）";
TWM_OPTIONS_TILEFILTER_TRILINEAR_DESC = "与平滑效果相同，并额外采样多级纹理，缩小时画面更干净。";
TWM_OPTIONS_TILEFILTER_NEAREST = "锐利（最近邻）";
TWM_OPTIONS_TILEFILTER_NEAREST_DESC = "不进行混合——地形边缘更锐利，但放大较多时会出现明显的像素颗粒感。";

TWM_TOOLTIP_OPT_ENABLEBUTTON = "在小地图上显示一个可拖动的地形世界地图图标。左键点击打开窗口，右键点击打开快捷菜单。";
TWM_TOOLTIP_OPT_DRAWUNDERWATER = "在沿海地形贴图上显示淹没版本（例如瓦斯琴尔、潘达利亚被淹没的海岸线），而不是原本的陆地画面。仅当此客户端的数据包含水下贴图变体时才可用。";
TWM_TOOLTIP_OPT_CHILDMAPTILES = "还会额外绘制任何在暴雪地图层级中名义上归属于某个大陆、但实际地形其实位于另一个大陆的区域——例如，德莱尼的初始区域会显示在卡利姆多地图下，而血精灵的初始区域会显示在东部王国地图下。注意：由于坐标机制的特殊性，区域贴图之间可能出现重叠，因此该功能被设为可选项。";
TWM_TOOLTIP_OPT_WORLDVIEWTILES = "在世界地图缩小后的大陆/世界视图上叠加真实地形贴图。查看该地图时可能会造成一些卡顿，因此该功能被设为可选项。";
TWM_TOOLTIP_OPT_CITYMAPTILES = "在从世界地图打开的城市地图（例如暴风城、奥格瑞玛）上叠加真实地形贴图。如果你更喜欢原版城市地图的画面，可以关闭此功能——例如，幽暗城就不太适合使用真实地形。“开启 + 建筑”还会在地形上绘制城市的建筑（预先烘焙的小地图布局）。";
TWM_TOOLTIP_OPT_TRACKONSHOW = "每次打开地形世界地图窗口时，自动将视图居中并缩放到你当前所在的位置。";
TWM_TOOLTIP_OPT_WMOTILEMANAGEMENT = "允许手动开启/关闭地图上各组WMO贴图的显示。";
TWM_TOOLTIP_OPT_SHOWDEVELOPMENTMAPS = "在地图列表中显示客户端数据中存在、但玩家无法进入的地图：未完成的、被删除的或已被新版本取代的。";
TWM_TOOLTIP_OPT_SHOWLANDMARKS = "显示子区域标记——旅店、洞穴、湖泊等类似的兴趣点。";
TWM_TOOLTIP_OPT_SHOWGRAVEYARDS = "在地图上显示墓地标记。";
TWM_TOOLTIP_OPT_SHOWCAPITALS = "在地图上显示首都标记。";
TWM_TOOLTIP_OPT_SHOWDUNGEONS = "在地图上显示地下城与团队副本入口标记。";
TWM_TOOLTIP_OPT_ALPHA = "设置地形世界地图窗口的透明度。";
TWM_OPTIONS_ALPHA_MODE = "透明度模式";
TWM_OPTIONS_ALPHA_MODE_ALWAYS = "始终";
TWM_OPTIONS_ALPHA_MODE_INACTIVE = "鼠标离开时";
TWM_TOOLTIP_OPT_ALPHAMODE = "始终：窗口始终使用上面设置的透明度。鼠标离开时：鼠标在窗口上时窗口完全不透明，鼠标离开后渐变为上面设置的透明度。打开选项菜单（齿轮按钮）时会显示淡化后的效果，方便查看滑块的作用。";
TWM_TOOLTIP_OPT_ICONSIZE = "缩放地图上所有标记点的大小。";
TWM_TOOLTIP_OPT_RESETPOSITION = "将地形世界地图窗口的位置、大小，以及此标签页上所有复选框和滑块恢复为默认值。当窗口出现问题时很有用。";
TWM_TOOLTIP_OPT_SHOWFLIGHTMASTERS = "在地图上显示飞行管理员标记，按阵营区分颜色，中立飞行管理员使用单独的图标。";
TWM_TOOLTIP_OPT_SHOWENEMYFLIGHTMASTERS = "同时显示敌对阵营的飞行管理员。关闭时只显示本阵营和中立的飞行管理员，与游戏内真实的飞行地图一致。";
TWM_TOOLTIP_OPT_TOGGLEFLIGHTPATHS = "始终在地图上绘制所有已知的飞行航线。关闭时，鼠标悬停在某个飞行管理员上才会显示从该处出发的航线（按住Alt键则显示到达该处的航线）。无论哪种模式，按住Shift键都可以查看航线真实的弯曲路径，而不是直线。在航线较多的大陆上可能会造成卡顿，按住Shift键时尤其明显。";
TWM_TOOLTIP_OPT_FLIGHTPATHTHICKNESS = "设置飞行航线的绘制粗细（以屏幕像素为单位）。";
TWM_TOOLTIP_OPT_FLIGHTPATHINTERPOLATION = "在按住Shift显示真实弯曲航线时，通过在原始点之间添加额外计算的点来平滑航线，而不是显示明显的折线。0表示禁用。仅对当前鼠标悬停的飞行管理员生效，不会应用于\"显示飞行航线\"的整个大陆视图，以免造成卡顿。";


TWM_CATEGORY_CONTINENTS = "大陆";
TWM_CATEGORY_DUNGEONS = "地下城";
TWM_CATEGORY_RAIDS = "团队副本";
TWM_CATEGORY_SCENARIOS = "情境战役";
TWM_CATEGORY_BATTLEGROUNDS = "战场";
TWM_CATEGORY_ARENAS = "竞技场";

-- 名称取自客户端自身的Achievement_Category数据（并非猜测的翻译）。
TWM_EXPANSION_0 = "经典旧世";
TWM_EXPANSION_1 = "燃烧的远征";
TWM_EXPANSION_2 = "巫妖王之怒";
TWM_EXPANSION_3 = "大地的裂变";
TWM_EXPANSION_4 = "熊猫人之谜";
TWM_POINTS_GRAVEYARDS = "墓地";

TWM_OPTIONS_SHOW_TERRAIN = "显示地形";
TWM_OPTIONS_SHOW_WMO_OVERLAY = "显示WMO图层";
TWM_OPTIONS_WMO_TILE_MANAGEMENT = "WMO贴图管理";
TWM_OPTIONS_WMO_SHOW_ALL = "全部显示";
TWM_OPTIONS_WMO_GROUP_BY_NAME = "按名称归类分组";
TWM_TOOLTIP_OPT_WMOGROUPBYNAME = "在WMO贴图管理菜单中，将同名的WMO分组归为一项。关闭后为平铺列表，每个分组前带有WMO ID和分组编号。";
TWM_OPTIONS_SHOW_DEVELOPMENT_MAPS = "显示无法进入的地图";
TWM_OPTIONS_AREA_FILL = "填充区域";
TWM_TOOLTIP_OPT_AREAFILL = "按住 Shift 时，除轮廓外还填充该区域（轮廓始终绘制）。";
TWM_OPTIONS_TOOLTIP_POSITION = "提示位置";
TWM_TOOLTIP_OPT_TOOLTIPPOSITION = "地图标记的提示框相对于鼠标指针的显示位置。";
TWM_OPTIONS_TOOLTIP_POS_TOPLEFT = "左上";
TWM_OPTIONS_TOOLTIP_POS_TOPRIGHT = "右上";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMLEFT = "左下";
TWM_OPTIONS_TOOLTIP_POS_BOTTOMRIGHT = "右下";
TWM_OPTIONS_TOOLTIP_POS_CURSOR = "指针上方";
TWM_OPTIONS_MAP_INERTIA = "地图惯性";
TWM_TOOLTIP_OPT_MAPINERTIA = "快速拖动后，地图会继续滑动一小段并自行减速。";
TWM_OPTIONS_SHOW_COORDINATES = "显示坐标";
TWM_TOOLTIP_OPT_SHOWCOORDINATES = "在窗口底栏右端显示坐标：你所在区域内的坐标；鼠标位于地图上时，紧随其后显示光标下的坐标（金色）。窗口过窄时会隐藏。";
TWM_OPTIONS_AUTOHIDE_CONTROLS = "鼠标离开时淡出窗口控件";
TWM_TOOLTIP_OPT_AUTOHIDECONTROLS = "当鼠标离开 TerrainWorldMap 窗口时，顶部栏、底部栏和所有按钮会渐隐；鼠标回来后重新显示。";
TWM_OPTIONS_GROUP_WINDOW = "窗口";
TWM_OPTIONS_GROUP_MARKERS = "地图标记";
TWM_OPTIONS_GROUP_FLIGHTPATHS = "飞行路线";
TWM_OPTIONS_GROUP_EXTRAS = "其他";
TWM_WMO_HEIGHT_CUTOFF = "高度上限";
TWM_OPTIONS_SHOW_LANDMARKS = "显示地名";
TWM_OPTIONS_SHOW_GRAVEYARDS = "显示墓地";
TWM_OPTIONS_SHOW_CAPITALS = "显示首都";
TWM_OPTIONS_SHOW_DUNGEONS = "显示地下城";
TWM_OPTIONS_SHOW_FLIGHTMASTERS = "显示飞行管理员";
TWM_OPTIONS_SHOW_ENEMY_FLIGHTMASTERS = "显示敌对阵营飞行管理员";
TWM_TRANSPORT = "交通工具";
TWM_TRANSPORT_ROUTE = "%s 到 %s";
TWM_SEARCH = "搜索";
TWM_TOOLTIP_SEARCH = "按名称查找区域、地标、飞行管理员、地下城、团队副本、船或飞艇，并将地图居中到该位置。";
TWM_SEARCH_HINT = "输入名称...";
TWM_SEARCH_NO_RESULTS = "未找到";
TWM_OPTIONS_SHOW_ACTIVE_FLIGHT = "显示当前飞行";
TWM_TOOLTIP_OPT_SHOWACTIVEFLIGHT = "在地图上以金色线条绘制当前飞行的路线。鼠标悬停时显示途经的停靠点。";
TWM_OPTIONS_SHOW_BG_PLAYERS = "在战场上显示玩家";
TWM_TOOLTIP_OPT_SHOWBGPLAYERS = "在战场地图上显示你和你的队伍。";
TWM_FLAG = "旗帜";
TWM_OPTIONS_SHOW_BG_OBJECTIVES = "显示战场目标";
TWM_TOOLTIP_OPT_SHOWBGOBJECTIVES = "战场上的塔楼、墓地和其他目标点及其当前归属。";
TWM_OPTIONS_SHOW_TRANSPORTS = "显示交通工具";
TWM_TOOLTIP_OPT_SHOWTRANSPORTS = "在地图上显示船只和飞艇码头的标记。按住 Shift 并将鼠标悬停时显示其路线，点击会跳转到路线的另一端。";
TWM_OPTIONS_TOGGLE_FLIGHTPATHS = "显示飞行航线";
TWM_FLIGHT_ROUTE = "飞行路线";
TWM_OPTIONS_FLIGHTPATH_THICKNESS = "飞行航线粗细";
TWM_OPTIONS_FLIGHTPATH_INTERPOLATION = "飞行航线平滑度";


TWM_ZOOMIN =     "+";
TWM_ZOOMOUT =     "-";

BINDING_NAME_TWM_TOGGLE = "正常地形世界地图";
BINDING_HEADER_TWM = TWM_TITLE;

end
