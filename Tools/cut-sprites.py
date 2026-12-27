"""Cuts EmirHAN's sprite sheet in Tools/sprites/sheet.png into the pictures of the game.

Needs numpy and opencv-python-headless. Nothing is drawn here: every pixel comes from the sheet. The soft light around the sprites goes away,
fences and railings are turned so that they can stand across the bridge or run along its sides.
Writes PNG files for the app (three times the size in the game) and small WebP copies for the browser version.
"""
import json
from pathlib import Path

import cv2
import numpy as np

root = Path(__file__).resolve().parent.parent
atlas = root / "Resources" / "Assets.xcassets" / "Game.spriteatlas"
web = root / "Web" / "src" / "sprites"
SCALE = 3
sheet = cv2.imread(str(root / "Tools" / "sprites" / "sheet.png"), cv2.IMREAD_UNCHANGED).astype(np.float32)


def cut(left, top, right, bottom, halo=0.6, least=30, outline=None, only=False):
    """One sprite with clean edges. Everything fainter than `halo` is light around it, and specks below `least` pixels go too."""
    part = sheet[top:bottom, left:right].copy()
    share = np.clip((part[:, :, 3] / 255 - halo) / (1 - halo), 0, 1)
    if outline:
        mask = np.zeros(share.shape, np.uint8)
        cv2.fillPoly(mask, [np.array([(x - left, y - top) for x, y in outline], np.int32)], 1)
        share *= mask
    count, labels, stats, _ = cv2.connectedComponentsWithStats((share > 0.05).astype(np.uint8))
    largest = max(range(1, count), key=lambda index: stats[index, cv2.CC_STAT_AREA])
    for index in range(1, count):
        if stats[index, cv2.CC_STAT_AREA] < least or (only and index != largest):
            share[labels == index] = 0
    return trim(np.dstack([part[:, :, :3] * share[:, :, None], share * 255]))


def trim(picture):
    """Colors are weighed with their share from here on, so nothing bleeds in from outside."""
    rows, columns = np.where(picture[:, :, 3] > 8)
    return picture[rows.min() : rows.max() + 1, columns.min() : columns.max() + 1]


def straighten(picture, slope):
    """Takes out the slope of a fence that was painted at an angle. Posts stay upright."""
    high, wide = picture.shape[:2]
    more = int(abs(slope) * wide) + 1
    move = np.array([[1, 0, 0], [slope, 1, more if slope < 0 else 0]], np.float32)
    return trim(cv2.warpAffine(picture, move, (wide, high + more), flags=cv2.INTER_CUBIC).clip(0, 255))


def canvas(size):
    return np.zeros((round(size[1] * SCALE), round(size[0] * SCALE), 4), np.float32)


def place(below, picture, x, foot, wide=None, high=None, flip=False):
    """Lays a sprite on a canvas, in units of the game: its middle at `x` from the left, its lower edge at `foot` from the top."""
    grow = (wide * SCALE / picture.shape[1]) if wide else high * SCALE / picture.shape[0]
    size = (max(1, round(picture.shape[1] * grow)), max(1, round((high * SCALE) if high else picture.shape[0] * grow)))
    top = cv2.resize(picture, size, interpolation=cv2.INTER_AREA if grow < 1 else cv2.INTER_CUBIC).clip(0, 255)
    if flip:
        top = top[:, ::-1]
    left, upper = round(x * SCALE - size[0] / 2), round(foot * SCALE - size[1])
    x0, y0, x1, y1 = max(0, left), max(0, upper), min(below.shape[1], left + size[0]), min(below.shape[0], upper + size[1])
    top = top[y0 - upper : y1 - upper, x0 - left : x1 - left]
    under = below[y0:y1, x0:x1]
    below[y0:y1, x0:x1] = top + under * (1 - top[:, :, 3:] / 255)
    return below


def write(name, picture, white=False):
    share = picture[:, :, 3]
    colors = picture[:, :, :3] / np.maximum(share[:, :, None] / 255, 1e-3)
    out = np.dstack([colors, share]).clip(0, 255).astype(np.uint8)
    out[out[:, :, 3] < 6] = 0
    folder = atlas / f"{name}.imageset"
    folder.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(folder / f"{name}.png"), out, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    contents = {"images": [{"filename": f"{name}.png", "idiom": "universal", "scale": "3x"}], "info": {"author": "xcode", "version": 1}}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")
    if not name.startswith("white-"):
        web.mkdir(parents=True, exist_ok=True)
        cv2.imwrite(str(web / f"{name}.webp"), out, [cv2.IMWRITE_WEBP_QUALITY, 86])
        sizes[name] = [out.shape[1] / SCALE, out.shape[0] / SCALE]
    if white:
        # The shape that lights up for a moment when something is hit.
        write("white-" + name, np.dstack([share, share, share, share]))


def single(name, picture, size, foot, high, white=False, x=None):
    write(name, place(canvas(size), picture, size[0] / 2 if x is None else x, foot, high=high), white)


sizes = {}

# Row 1: what runs along both sides of the bridge. A panel is the part between two posts, turned until its beams lie flat.
def panel(name, left, right, slope, outline, high):
    part = straighten(cut(left, 60, right, 320, outline=outline, least=60), slope)
    size = (72, high)
    write(name, place(canvas(size), part, size[0] / 2, size[1], wide=size[0], high=size[1]))


panel("panel", 91, 206, 0.49, [(91, 172), (206, 112), (206, 236), (91, 305)], 46)
# Its lowest board also runs along the edge of the floor.
boards = trim(straighten(cut(91, 60, 206, 320, outline=[(91, 172), (206, 112), (206, 236), (91, 305)], least=60), 0.49))
low, across = boards.shape[:2]
write("beam", place(canvas((72, 12)), boards[round(low * 0.66) : round(low * 0.84), 2 : across - 2], 36, 12, wide=72, high=12))
stones = trim(straighten(cut(330, 60, 446, 320, outline=[(330, 180), (446, 128), (446, 240), (330, 292)], least=60), 0.47))
low, across = stones.shape[:2]
write("beam-stone", place(canvas((72, 12)), stones[round(low * 0.74) : round(low * 0.94), 2 : across - 2], 36, 12, wide=72, high=12))
panel("panel-stone", 330, 446, 0.47, [(330, 180), (446, 128), (446, 240), (330, 292)], 46)
panel("panel-broken", 563, 680, 0.5, [(563, 150), (680, 90), (680, 250), (563, 302)], 50)
single("lantern", cut(755, 110, 838, 280, halo=0.75), (44, 80), 77, 74, x=17)
single("post", cut(755, 110, 838, 280, halo=0.75, only=True, outline=[(760, 110), (792, 110), (792, 280), (760, 280)]), (22, 80), 77, 74)
single("post-stone", cut(270, 128, 346, 310, outline=[(270, 128), (342, 128), (342, 176), (331, 182), (331, 262), (344, 268), (344, 292), (310, 310), (270, 300)]), (38, 82), 79, 78)

# Row 2: what lies across the bridge, and the stones that break out of it.
bamboo = straighten(cut(45, 375, 232, 575), 0.42)
bolts = straighten(cut(650, 385, 828, 572, halo=0.5), 0.42)
logs = cut(434, 440, 632, 570, halo=0.62)
size = (330, 74)
row = canvas(size)
for index in range(4):
    place(row, bamboo, 42 + index * 82, 70, wide=92, high=66)
write("cord", row)
# A cut row keeps its lower ends.
stubs = row.copy()
high, wide = stubs.shape[:2]
for column in range(wide):
    stubs[: int(high * 0.68 + abs((column // 7 * 37) % 50 - 25) * 0.5), column] = 0
count, labels, stats, _ = cv2.connectedComponentsWithStats((stubs[:, :, 3] > 8).astype(np.uint8))
for index in range(1, count):
    if stats[index, cv2.CC_STAT_AREA] < 400:
        stubs[labels == index] = 0
write("cordcut", stubs)
size = (330, 130)
for name, pieces in [("wall0", "fff"), ("wall1", "flf"), ("wall2", "lfl"), ("wallbroken", "l.l")]:
    wall = canvas(size)
    for index, piece in enumerate(pieces):
        if piece == "f":
            place(wall, bolts, 57 + index * 108, 104, wide=122, high=100)
        if piece == "l":
            place(wall, logs, 57 + index * 108, 106, wide=126, flip=index == 2)
    write(name, wall, white=name != "wallbroken")
stone = [(250, 400), (333, 400), (336, 500), (346, 520), (346, 548), (318, 570), (250, 570)]
single("slab", cut(250, 400, 352, 572, outline=stone), (46, 68), 63, 60)
single("slab-low", cut(336, 430, 412, 572, outline=[(344, 436), (400, 436), (400, 530), (376, 545), (336, 536)]), (46, 68), 63, 48)

# Row 3: the spirits. The swarm without a form wears the pale one from the group.
for name, left, right in [("air", 40, 172), ("earth", 200, 326), ("fire", 360, 488), ("lightning", 516, 650)]:
    single(f"spirit-wisp-{name}", cut(left, 650, right, 806, halo=0.72, least=14), (48, 48), 40, 40)
group = cut(674, 655, 828, 806, halo=0.72, least=14)
single("spirit-wisp-none", cut(738, 696, 826, 806, halo=0.72, only=True, outline=[(782, 694), (828, 694), (828, 806), (738, 806), (738, 774), (764, 776), (765, 738), (772, 722)]), (48, 48), 40, 38)
single("spirit-group", group, (96, 96), 92, 88)

# Row 4: samurai, oni, hooded wraith and masked imp.
single("brute", cut(28, 858, 268, 1116), (128, 132), 126, 124, True, x=70)
single("oni", cut(290, 858, 466, 1116), (100, 140), 134, 132, True)
single("hexer", cut(510, 900, 660, 1122, halo=0.7), (62, 86), 82, 80, True)
single("imp", cut(686, 960, 794, 1114), (44, 56), 53, 51, True)
print(sizes)
