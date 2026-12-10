-- HAND-KEPT, not generated. Loaded right after mapdata_poi_instances.lua (which
-- copy_poi_instances.js rewrites wholesale from Vanilla's table and so knows
-- nothing of the dungeons that exist only in Forever): their entrance markers,
-- found in game, appended to Twm_instances. Same entry shapes as there:
--   continent:     {"Dungeon", MapID, "Name", x, y, "<instance key>", arrivalX, arrivalY}
--   instance map:  {"Exit", contMapID, "<continent name>", x, y, "<continent key>", arrivalX, arrivalY}
-- x, y are Big coordinates (x = the game's Y, y = the game's X). The exit marker
-- inside each instance sits where one arrives on entering (the portals are close
-- to it), and its arrival point is the entrance outside.

local function add(map, entry)
    Twm_instances[map] = Twm_instances[map] or {};
    tinsert(Twm_instances[map], entry);
end

-- The Hall of Thanes (Ironforge): outside X -4822 Y -933 Z 401, inside X -102 Y 0 Z 514
add("Azeroth", {"Dungeon", 3065, "The Hall of Thanes", -933.00, -4822.00, "3065", 0.00, -102.00});
add("3065", {"Exit", 0, "Eastern Kingdoms", 0.00, -102.00, "Azeroth", -933.00, -4822.00});

-- Excavation Site: Wetlands: outside and inside X -3703 Y -2371 Z 170
add("Azeroth", {"Dungeon", 2998, "Excavation Site: Wetlands", -2371.00, -3703.00, "2998", -2371.00, -3703.00});
add("2998", {"Exit", 0, "Eastern Kingdoms", -2371.00, -3703.00, "Azeroth", -2371.00, -3703.00});

-- Ruins of Lordaeron: outside X 1805 Y 175 Z 73, inside X 1805 Y 155 Z 73
add("Azeroth", {"Dungeon", 2999, "Ruins of Lordaeron", 175.00, 1805.00, "2999", 155.00, 1805.00});
add("2999", {"Exit", 0, "Eastern Kingdoms", 155.00, 1805.00, "Azeroth", 175.00, 1805.00});

-- City of Dalaran: outside and inside X 377 Y 524 Z 45
add("Azeroth", {"Dungeon", 2959, "City of Dalaran", 524.00, 377.00, "2959", 524.00, 377.00});
add("2959", {"Exit", 0, "Eastern Kingdoms", 524.00, 377.00, "Azeroth", 524.00, 377.00});

-- The Drowned City (Eastern Kingdoms): outside X -12354 Y 853 Z -74, inside X -13288 Y 2193 Z -47
add("Azeroth", {"Dungeon", 2970, "The Drowned City", 853.00, -12354.00, "2970", 2193.00, -13288.00});
add("2970", {"Exit", 0, "Eastern Kingdoms", 2193.00, -13288.00, "Azeroth", 853.00, -12354.00});

-- Alcaz Prison (Kalimdor): outside X -2527 Y -4927 Z 24, inside X -8797 Y 2848 Z 28
add("Kalimdor", {"Dungeon", 2994, "Alcaz Prison", -4927.00, -2527.00, "2994", 2848.00, -8797.00});
add("2994", {"Exit", 1, "Kalimdor", 2848.00, -8797.00, "Kalimdor", -4927.00, -2527.00});

-- Blackmaw Hold (Kalimdor): outside X 4551 Y -5054 Z 168, inside X 3376 Y 3786 Z 310
add("Kalimdor", {"Dungeon", 2974, "Blackmaw Hold", -5054.00, 4551.00, "2974", 3786.00, 3376.00});
add("2974", {"Exit", 1, "Kalimdor", 3786.00, 3376.00, "Kalimdor", -5054.00, 4551.00});

-- The Shaper's Terrace (Kalimdor): outside X -6102 Y -1250 Z -140, inside X -5924 Y -970 Z 66
add("Kalimdor", {"Dungeon", 3001, "The Shaper's Terrace", -1250.00, -6102.00, "3001", -970.00, -5924.00});
add("3001", {"Exit", 1, "Kalimdor", -970.00, -5924.00, "Kalimdor", -1250.00, -6102.00});

-- Krol'dok Stronghold (Eastern Kingdoms): outside and inside X -7671 Y -3708 Z 160
add("Azeroth", {"Dungeon", 3039, "Krol'dok Stronghold", -3708.00, -7671.00, "3039", -3708.00, -7671.00});
add("3039", {"Exit", 0, "Eastern Kingdoms", -3708.00, -7671.00, "Azeroth", -3708.00, -7671.00});

-- Hyjal Summit (Kalimdor, Mount Hyjal; a raid): outside and inside as Big x, y from the debug view (outside -3880.3, 5539.5; inside 5130.7, -5040.9)
add("Kalimdor", {"Raid", 2981, "Hyjal Summit", -3880.30, 5539.50, "2981", 5130.70, -5040.90});
add("2981", {"Exit", 1, "Kalimdor", 5130.70, -5040.90, "Kalimdor", -3880.30, 5539.50});

-- The Barrow Deeps (Kalimdor, Mount Hyjal; a raid): outside and inside as Big x, y from the debug view (outside -3892.0, 5971.0; inside 532.8, 622.4)
add("Kalimdor", {"Raid", 3052, "The Barrow Deeps", -3892.00, 5971.00, "3052", 532.80, 622.40});
add("3052", {"Exit", 1, "Kalimdor", 532.80, 622.40, "Kalimdor", -3892.00, 5971.00});
-- the second entrance (outside -3378.0, 4868.0; inside 777, 1192)
add("Kalimdor", {"Raid", 3052, "The Barrow Deeps", -3378.00, 4868.00, "3052", 777.00, 1192.00});
add("3052", {"Exit", 1, "Kalimdor", 777.00, 1192.00, "Kalimdor", -3378.00, 4868.00});
-- the third entrance is inside Blackmaw Hold (outside, on its map 2974: 3041.0, 3515.0; inside 173.0, 176.0), a link between two instances
add("2974", {"Raid", 3052, "The Barrow Deeps", 3041.00, 3515.00, "3052", 173.00, 176.00});
add("3052", {"Exit", 2974, "Blackmaw Hold", 173.00, 176.00, "2974", 3041.00, 3515.00});
