"""Cuts EmirHAN's painted gates in Tools/gates into the pictures gate-air, gate-earth, gate-fire and gate-lightning-painted.

Needs numpy and opencv-python-headless. The wood and stone get a clean edge. The dark haze between them goes away,
and the light of each seal is kept as light, on a soft dark disc of its own so that it stays readable over the bridge.
Writes PNG files for the app (three times the size in the game) and small WebP copies for the browser version.
"""
import json
from pathlib import Path

import cv2
import numpy as np

root = Path(__file__).resolve().parent.parent
atlas = root / "Resources" / "Assets.xcassets" / "Game.spriteatlas"
web = root / "Web" / "src" / "gates"
# The size of each picture in the game, as in ART in Web/src/art.js.
WIDE, HIGH = 212, 172
SCALE = 3
# The feet of a gate stand this far above the lower edge.
FOOT = 14


def area(shape, *outlines):
    mask = np.zeros(shape[:2], np.uint8)
    for outline in outlines:
        cv2.fillPoly(mask, [np.array(outline, np.int32)], 255)
    return mask


def both(outline, middle):
    """An outline of the left half and its mirror image."""
    return [outline, [(2 * middle - x, y) for x, y in outline]]


def disc(shape, x, y, radius, soft):
    """1 inside, 0 outside, with a soft edge."""
    rows, columns = np.mgrid[: shape[0], : shape[1]].astype(np.float32)
    return np.clip((radius + soft - np.hypot(columns - x, rows - y)) / soft, 0, 1)


def light(image, dark):
    """What glows over the dark ground, as color and share. The dark itself becomes clear."""
    image = image.astype(np.float32)
    share = np.clip(((image - dark) / (255 - np.array(dark, np.float32))).max(axis=2), 0, 1)
    # The faint haze goes, the lines stay.
    share = np.clip((share - 0.1) / 0.75, 0, 1)
    color = image / np.maximum(image.max(axis=2, keepdims=True), 1) * 255
    return color, share


def over(top, share, below, base):
    """Lays one picture with its shares over another one."""
    total = share + base * (1 - share)
    color = (top * share[:, :, None] + below * (base * (1 - share))[:, :, None]) / np.maximum(total, 1e-4)[:, :, None]
    return color, total


def solid_of(image, outline, core):
    """The exact edge of wood, stone and blossoms inside a loose outline."""
    mask = np.where(outline > 0, cv2.GC_PR_BGD, cv2.GC_BGD).astype(np.uint8)
    # What differs from the dark ground most likely belongs to the gate.
    differs = np.abs(image.astype(np.int32) - np.array((40, 16, 16))).sum(axis=2) > 60
    mask[(outline > 0) & differs] = cv2.GC_PR_FGD
    mask[core > 0] = cv2.GC_FGD
    cv2.setRNGSeed(1)
    cv2.grabCut(image, mask, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
    found = np.where((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD), 255, 0).astype(np.uint8)
    for picture, least, value in [(found.copy(), 90, 0), (255 - found, 140, 255)]:
        count, labels, stats, _ = cv2.connectedComponentsWithStats(picture)
        for index in range(1, count):
            if stats[index, cv2.CC_STAT_AREA] < least:
                found[labels == index] = value
    return cv2.GaussianBlur(cv2.erode(found, np.ones((3, 3), np.uint8)), (0, 0), 0.8).astype(np.float32) / 255


def write(name, color, share, box):
    """`box` holds the middle, the feet and the width of the roof, and how wide the roof becomes in the game."""
    middle, feet, roof, goal = box
    grow = goal * SCALE / roof
    size = (WIDE * SCALE, HIGH * SCALE)
    move = np.array([[grow, 0, size[0] / 2 - middle * grow], [0, grow, size[1] - FOOT * SCALE - feet * grow]], np.float32)
    # Colors are weighed with their share, so nothing dark bleeds in from outside.
    whole = np.dstack([color * share[:, :, None], share * 255]).astype(np.float32)
    whole = cv2.GaussianBlur(whole, (0, 0), max(0.01, 0.45 * (1 / grow - 1)))
    small = cv2.warpAffine(whole, move, size, flags=cv2.INTER_LINEAR)
    picture = np.dstack([small[:, :, :3] / np.maximum(small[:, :, 3:] / 255, 1e-3), small[:, :, 3]]).clip(0, 255).astype(np.uint8)
    picture[picture[:, :, 3] < 6] = 0
    folder = atlas / f"{name}.imageset"
    folder.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(folder / f"{name}.png"), picture, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    contents = {"images": [{"filename": f"{name}.png", "idiom": "universal", "scale": "3x"}], "info": {"author": "xcode", "version": 1}}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")
    web.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(web / f"{name}.webp"), picture, [cv2.IMWRITE_WEBP_QUALITY, 88])
    print(name, picture.shape)


# The blue and the gold gate have the same shape, 924 pixels apart, on an even dark ground.
pair = cv2.imread(str(root / "Tools" / "gates" / "gates-blue-gold.png"), cv2.IMREAD_UNCHANGED)[:, :, :3]
DARK = (40, 16, 16)  # Blue, green, red.
outline = both([(500, 20), (440, 50), (400, 96), (404, 122), (300, 136), (180, 116), (104, 92), (112, 160), (150, 184), (164, 226), (250, 226), (252, 240), (236, 256),
                (162, 256), (162, 314), (252, 314), (246, 420), (200, 396), (120, 450), (112, 505), (186, 500), (196, 508), (140, 552), (140, 580), (168, 590), (160, 640),
                (124, 660), (124, 690), (84, 740), (100, 760), (260, 758), (500, 756)], 500)
door = area((pair.shape[0], 996), [(332, 226), (468, 226), (468, 262), (400, 262), (340, 244)], [(532, 226), (668, 226), (660, 244), (600, 262), (532, 262)],
            [(330, 312), (352, 312), (358, 356), (394, 356), (408, 330), (430, 380), (436, 316), (488, 316), (500, 352), (512, 316), (564, 316), (572, 380), (590, 330), (606, 356), (642, 356),
             (648, 312), (672, 312), (676, 640), (674, 686), (328, 686), (326, 640)])
core = both([(262, 330), (318, 330), (314, 620), (246, 620)], 500) + both([(240, 650), (316, 650), (316, 730), (180, 730), (190, 706), (240, 706)], 500)
core += both([(500, 80), (440, 124), (300, 150), (130, 128), (175, 200), (500, 208)], 500) + both([(180, 272), (330, 270), (330, 300), (180, 300)], 500)
core += both([(180, 540), (200, 526), (240, 562), (226, 610), (222, 660), (190, 660), (180, 610), (160, 566)], 500) + both([(168, 452), (200, 470), (246, 500), (244, 510), (196, 478), (166, 458)], 500) + [[(330, 696), (670, 696), (690, 738), (310, 738)]]
for name, left in [("gate-air", 0), ("gate-earth", 924)]:
    image = pair[:, left : left + 996]
    shape = image.shape
    loose = area(shape, *outline)
    solid = solid_of(image, cv2.bitwise_and(loose, cv2.bitwise_not(cv2.erode(door, np.ones((5, 5), np.uint8)))), area(shape, *core))
    glow, share = light(image, DARK)
    # Only what shines inside the doorway counts as light.
    share = share * cv2.GaussianBlur(door, (0, 0), 2).astype(np.float32) / 255
    shade = disc(shape, 500, 500, 118, 40) * 0.62
    color, total = over(glow, share, np.full(shape, DARK, np.float32), shade)
    color, total = over(image.astype(np.float32), solid, color, total)
    write(name, color, total, (500, 744, 784, 154))

# The red one already has clean edges. Only its seal sits on a blocky dark patch.
image = cv2.imread(str(root / "Tools" / "gates" / "gate-red.png"), cv2.IMREAD_UNCHANGED)
share = np.clip((image[:, :, 3].astype(np.float32) - 24) / 200, 0, 1)
image = image[:, :, :3]
seal = area(image.shape, [(534, 420), (606, 420), (612, 462), (640, 462), (652, 392), (880, 392), (896, 462), (922, 462), (930, 420), (1002, 420), (1012, 800), (524, 800)])
glow, shine = light(image, (10, 26, 90))
shade = disc(image.shape, 770, 578, 158, 44) * 0.62
part = cv2.GaussianBlur(seal, (0, 0), 3).astype(np.float32) / 255
color, total = over(glow, shine * np.maximum(share, 0), np.full(image.shape, (14, 14, 44), np.float32), shade)
color = color * part[:, :, None] + image * (1 - part)[:, :, None]
write("gate-fire", color, total * part + share * (1 - part), (768, 965, 1155, 165))

# The purple one has clean edges too. It goes beside the drawn gate-lightning, which stays as it is.
image = cv2.imread(str(root / "Tools" / "gates" / "gate-purple.png"), cv2.IMREAD_UNCHANGED)
share = np.clip((image[:, :, 3].astype(np.float32) - 24) / 200, 0, 1)
write("gate-lightning-painted", image[:, :, :3], share, (680, 1100, 1147, 154))
