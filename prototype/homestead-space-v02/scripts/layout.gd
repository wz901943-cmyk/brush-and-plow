extends RefCounted

# Candidate geometry ONLY: no approved physical units, unlock stages or facility list.
# House size, actor, movement, projection and default follow zoom match V1.
const SPAWN := Vector2(315, 390)
const HOME_RECT := Rect2(200, 200, 230, 125)
const GRAND_RECT := Rect2(1510, 370, 210, 115)
const HOME_YARD := [Vector2(120, 120), Vector2(780, 150), Vector2(835, 420), Vector2(825, 460), Vector2(825, 610), Vector2(800, 770), Vector2(670, 815), Vector2(560, 815), Vector2(130, 760), Vector2(90, 550), Vector2(100, 440)]
const HOME_GAPS := [3, 6]
const HOME_GATE := Vector2(615, 815)
const PRODUCTION_GATE := Vector2(825, 535)
const GRAND_YARD := [Vector2(1450, 300), Vector2(1800, 330), Vector2(1840, 600), Vector2(1770, 715), Vector2(1670, 715), Vector2(1580, 715), Vector2(1470, 650)]
const GRAND_GATE := Vector2(1625, 715)
const ANIMAL_YARD := [Vector2(960, 535), Vector2(1310, 555), Vector2(1350, 760), Vector2(1110, 790), Vector2(960, 730), Vector2(960, 655), Vector2(960, 565)]
const ANIMAL_GATE := Vector2(960, 610)
const FARM := [Vector2(950, 170), Vector2(1300, 180), Vector2(1320, 440), Vector2(940, 430)]
const MARKET := [Vector2(2040, 850), Vector2(2500, 870), Vector2(2640, 1050), Vector2(2500, 1170), Vector2(2090, 1120), Vector2(1960, 970)]
const STALL_WEST := Rect2(2090, 900, 120, 65)
const STALL_EAST := Rect2(2400, 995, 95, 70)
const RIVER_BANK := [Vector2(-400, 1120), Vector2(0, 1090), Vector2(400, 1160), Vector2(750, 1280), Vector2(1100, 1270), Vector2(1450, 1190), Vector2(1800, 1190), Vector2(2200, 1290), Vector2(2750, 1300), Vector2(3100, 1250)]
const MAIN_ROAD := [HOME_GATE, Vector2(770, 930), Vector2(980, 940), Vector2(1200, 840), Vector2(1450, 800), Vector2(1690, 860), Vector2(1960, 950), Vector2(2270, 1075), Vector2(2610, 1100)]
const DOOR_PATH := [Vector2(315, 325), Vector2(340, 480), Vector2(510, 635), HOME_GATE]
const FARM_PATH := [Vector2(680, 560), PRODUCTION_GATE, Vector2(1015, 500), Vector2(1100, 430), Vector2(1120, 340)]
const ANIMAL_PATH := [PRODUCTION_GATE, Vector2(905, 610), ANIMAL_GATE, Vector2(1100, 655)]
const GRAND_PATH := [Vector2(1615, 485), Vector2(1620, 610), GRAND_GATE, Vector2(1610, 835)]
const HOUSE_RESERVE := Rect2(460, 200, 240, 125)
const YARD_RESERVE := Rect2(-185, 240, 245, 430)
const FARM_RESERVE := Rect2(950, -30, 360, 160)
const WATER_INTERFACE := Vector2(2820, 1120)
const WORKSHOP_INTERFACE := Vector2(2800, 760)
const ROAD_WIDTH := 100.0

# Explicit paths use the production CharacterBody2D, never teleport between points.
const VILLAGE_ROUTE := [SPAWN, Vector2(340, 480), Vector2(510, 635), HOME_GATE, Vector2(770, 930), Vector2(980, 940), Vector2(1200, 840), Vector2(1450, 800), Vector2(1610, 835), GRAND_GATE, Vector2(1620, 610), Vector2(1615, 545), Vector2(1620, 610), GRAND_GATE, Vector2(1610, 835), Vector2(1690, 860), Vector2(1960, 950), Vector2(2270, 1075)]
const PRODUCTION_ROUTE := [SPAWN, Vector2(500, 450), Vector2(680, 560), PRODUCTION_GATE, Vector2(1015, 500), Vector2(1100, 430), Vector2(1120, 340), Vector2(1100, 430), Vector2(1015, 500), Vector2(905, 500), Vector2(905, 610), ANIMAL_GATE, Vector2(1100, 655), ANIMAL_GATE, Vector2(905, 610), PRODUCTION_GATE, Vector2(680, 560), Vector2(500, 450), SPAWN]
