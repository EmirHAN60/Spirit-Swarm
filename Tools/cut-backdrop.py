"""Cuts EmirHAN's painting Tools/backdrop/shrine-ground.png into the layers of the parallax backdrop.

Needs numpy and opencv-python-headless. The painted bridge is left out, because the game lays bridge.png there.
Each layer is taken off the painting from front to back, and what lay behind it is filled in.
Writes full PNG files for the app and small WebP copies for the browser version.
"""
import json
from pathlib import Path

import cv2
import numpy as np

root = Path(__file__).resolve().parent.parent
assets = root / "Resources" / "Assets.xcassets"
web = root / "Web" / "src" / "backdrop"
painting = cv2.imread(str(root / "Tools" / "backdrop" / "shrine-ground.png"))
HIGH, WIDE = painting.shape[:2]
# Below this line the painting only holds the bridge and its wooden side arms.
END = 660
MIST = (173, 88, 104)  # Blue, green, red.

rows = np.arange(HIGH, dtype=np.float32)[:, None]


def area(*outlines):
    mask = np.zeros((HIGH, WIDE), np.uint8)
    for outline in outlines:
        cv2.fillPoly(mask, [np.array(outline, np.int32)], 255)
    return mask


def fade(start, end):
    """1 above `start`, 0 below `end`."""
    part = np.clip((end - rows) / (end - start), 0, 1)
    return part * part * (3 - 2 * part)


def cut(image, outline, core, rounds=6):
    """Finds the exact edge of a thing between a loose outline and a core that surely belongs to it."""
    mask = np.where(outline > 0, cv2.GC_PR_FGD, cv2.GC_BGD).astype(np.uint8)
    mask[core > 0] = cv2.GC_FGD
    cv2.setRNGSeed(1)
    cv2.grabCut(image, mask, None, np.zeros((1, 65)), np.zeros((1, 65)), rounds, cv2.GC_INIT_WITH_MASK)
    found = np.where((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD), 255, 0).astype(np.uint8)
    # Specks that belong to nothing are dropped.
    count, labels, stats, _ = cv2.connectedComponentsWithStats(found)
    for index in range(1, count):
        if stats[index, cv2.CC_STAT_AREA] < 60:
            found[labels == index] = 0
    # Petals that float in front leave no holes.
    count, labels, stats, _ = cv2.connectedComponentsWithStats(255 - found)
    for index in range(1, count):
        if stats[index, cv2.CC_STAT_AREA] < 120:
            found[labels == index] = 255
    return found


def fill(image, mask, grow=9):
    """Paints over `mask` with what surrounds it. Worked out at half size, because only small edges of it ever show."""
    wide = cv2.dilate(mask, np.ones((grow, grow), np.uint8))
    small = cv2.resize(image, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA)
    hole = cv2.resize(wide, (small.shape[1], small.shape[0]), interpolation=cv2.INTER_NEAREST)
    done = cv2.GaussianBlur(cv2.inpaint(small, hole, 5, cv2.INPAINT_TELEA), (0, 0), 3)
    done = cv2.resize(done, (WIDE, HIGH), interpolation=cv2.INTER_CUBIC)
    soft = cv2.GaussianBlur(wide, (0, 0), 1.5)[:, :, None] / 255
    return (image * (1 - soft) + done * soft).astype(np.uint8)


def write(name, image, mask, box, extra=1.0):
    left, top, right, bottom = box
    picture = image[top:bottom, left:right]
    if mask is not None:
        # A soft edge, drawn in by one pixel so no light seam stays around dark things.
        alpha = cv2.GaussianBlur(cv2.erode(mask, np.ones((3, 3), np.uint8)), (0, 0), 0.8).astype(np.float32) * extra
        picture = np.dstack([picture, alpha[top:bottom, left:right].clip(0, 255).astype(np.uint8)])
    folder = assets / f"{name}.imageset"
    folder.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(folder / f"{name}.png"), picture, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    contents = {"images": [{"filename": f"{name}.png", "idiom": "universal", "scale": "3x"}], "info": {"author": "xcode", "version": 1}}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")
    web.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(web / f"{name}.webp"), picture, [cv2.IMWRITE_WEBP_QUALITY, 82])
    print(name, picture.shape)


# The road with its curbs: never part of a layer.
curb = area([(362, 460), (336, 470), (262, 700), (300, 700)], [(576, 460), (606, 470), (680, 700), (640, 700)])
road = cv2.bitwise_or(area([(352, 484), (592, 484), (690, 720), (250, 720)]), curb)
image = painting.copy()

# 1. The two islands with their cherry trees.
left = [(0, 350), (32, 350), (60, 362), (72, 380), (104, 378), (110, 408), (136, 416), (166, 446), (150, 474), (146, 520), (116, 522), (116, 545), (150, 552),
        (182, 580), (196, 616), (226, END), (0, END)]
right = [(941, 346), (905, 346), (880, 358), (872, 380), (838, 376), (832, 408), (806, 414), (778, 446), (792, 474), (800, 522), (832, 522), (824, 545), (786, 552),
         (756, 580), (746, 616), (716, END), (941, END)]
left_core = [[(0, 375), (45, 372), (60, 400), (30, 440), (0, 440)], [(70, 440), (120, 430), (130, 450), (90, 462)], [(12, 480), (30, 480), (40, 560), (12, 560)],
             [(75, 530), (95, 530), (100, 580), (70, 580)], [(0, 590), (160, 575), (180, 640), (0, 645)], [(56, 495), (70, 495), (70, 515), (56, 515)], [(121, 486), (136, 486), (136, 510), (121, 510)]]
right_core = [[(941, 370), (890, 366), (880, 400), (910, 440), (941, 440)], [(866, 436), (820, 430), (808, 446), (850, 458)], [(925, 480), (905, 490), (900, 545), (925, 540)],
              [(836, 535), (858, 535), (862, 580), (832, 580)], [(941, 590), (785, 580), (765, 640), (941, 645)], [(875, 492), (888, 492), (888, 512), (875, 512)], [(810, 482), (826, 482), (826, 508), (810, 508)]]
layers = []
trees = np.zeros((HIGH, WIDE), np.uint8)
for name, outline, core, box in [("backdrop-sakura-left", left, left_core, (0, 340, 236, END)), ("backdrop-sakura-right", right, right_core, (706, 336, WIDE, END))]:
    mask = cut(painting, area(outline), area(*core))
    trees |= mask
    layers.append((name, painting, mask, box, fade(600, 654)))
image = fill(image, trees)

# 2. The shrine on its rock, without the road.
shrine_outline = area([(372, 196), (384, 184), (400, 190), (398, 212), (448, 212), (458, 190), (484, 190), (494, 212), (548, 212), (546, 184), (560, 184), (574, 210), (570, 234), (604, 254),
                       (634, 250), (640, 260), (664, 250), (674, 276), (656, 296), (652, 356), (632, 362), (690, 352), (720, 378), (732, 408), (752, 420), (760, 484), (742, 500), (736, 560),
                       (716, 626), (650, 626), (592, 484), (352, 484), (294, 626), (226, 626), (212, 560), (198, 500), (184, 484), (190, 420), (212, 396), (222, 376), (256, 352), (300, 362),
                       (292, 356), (290, 296), (268, 276), (270, 250), (306, 262), (308, 250), (340, 252), (372, 232)])
shrine_core = area([(385, 222), (556, 222), (570, 250), (650, 282), (590, 305), (590, 410), (735, 440), (740, 478), (690, 520), (640, 520), (594, 480), (350, 480), (306, 520), (250, 520),
                    (200, 478), (205, 440), (355, 410), (350, 305), (290, 282), (370, 250)],
                   [(384, 188), (391, 193), (386, 201), (388, 212), (398, 214), (378, 218), (380, 200)], [(558, 188), (551, 193), (556, 201), (554, 212), (546, 214), (564, 218), (562, 200)])
mask = cut(image, shrine_outline, shrine_core)
mask[road > 0] = 0
layers.append(("backdrop-shrine", painting, mask, (180, 180, 764, 630), fade(520, 622)))
image = fill(image, cv2.bitwise_or(shrine_outline, road))

# 3. The great torii with its stairs and wooded hills.
torii_outline = area([(330, 214), (338, 190), (364, 168), (376, 150), (396, 152), (424, 168), (424, 132), (404, 130), (404, 118), (420, 112), (400, 104), (388, 84), (554, 84), (544, 104), (522, 112),
                      (538, 118), (538, 132), (518, 132), (520, 166), (546, 154), (580, 156), (604, 172), (632, 196), (640, 216), (640, 260), (326, 260)])
torii_core = area([(402, 95), (540, 95), (534, 103), (408, 103)], [(427, 110), (434, 110), (434, 176), (428, 176)], [(508, 110), (514, 110), (516, 176), (509, 176)],
                  [(410, 121), (532, 121), (532, 127), (410, 127)], [(440, 186), (500, 186), (510, 250), (430, 250)], [(372, 172), (420, 182), (420, 250), (345, 250), (350, 205)],
                  [(560, 172), (520, 184), (520, 250), (620, 250), (600, 200)])
mask = cut(image, torii_outline, torii_core)
layers.append(("backdrop-torii", image, mask, (322, 78, 646, 262), fade(205, 258)))
image = fill(image, torii_outline)

# 4. The dark woods with their lantern houses and the pagoda.
woods_outline = area([(0, 228), (24, 230), (44, 238), (56, 212), (80, 204), (102, 208), (118, 228), (132, 262), (152, 270), (166, 296), (176, 320), (212, 342), (222, 370), (226, 420), (226, 560), (0, 560)],
                     [(832, 150), (842, 150), (846, 196), (874, 216), (878, 262), (872, 272), (900, 246), (926, 242), (941, 252), (941, 560), (720, 560), (716, 420), (724, 330), (748, 310), (772, 284), (800, 272), (792, 262), (800, 214), (828, 196)])
woods_core = area([(0, 245), (45, 250), (70, 225), (100, 225), (125, 300), (170, 340), (200, 375), (190, 450), (0, 450)],
                  [(941, 265), (900, 268), (870, 285), (800, 290), (770, 305), (745, 330), (755, 440), (941, 440)], [(808, 222), (864, 222), (858, 270), (812, 270)], [(836, 155), (838, 155), (842, 205), (832, 205)])
mask = cut(image, woods_outline, woods_core)
layers.append(("backdrop-woods", image, mask, (0, 146, WIDE, 560), fade(420, 555)))
image = fill(image, woods_outline, 7)

# 5. Sky, clouds and far mountains. They dissolve into even mist, which goes on below them.
keep = fade(330, 520)[:, :, None]
image = (image * keep + np.array(MIST, np.float32) * (1 - keep)).astype(np.uint8)

for layer in layers:
    write(*layer)
write("backdrop-sky", image, None, (0, 0, WIDE, 560))
