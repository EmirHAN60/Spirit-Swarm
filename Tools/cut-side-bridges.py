"""Cuts the wooden side bridge out of EmirHAN's painting Tools/backdrop/shrine-ground.png, as three separate see-through layers:
the far railing, the deck, and the near railing with its posts. The game shows them on both sides, behind the stone lane.

Needs numpy and opencv-python-headless. The painting shows only one post and a half, so the bridge is carried on to the side.
All of it is mixed with the color of the mist here, so it stays softer than the lane, and the posts and the outer end dissolve.
"""
import json
from pathlib import Path

import cv2
import numpy as np

root = Path(__file__).resolve().parent.parent
assets = root / "Resources" / "Assets.xcassets"
web = root / "Web" / "src" / "backdrop"
painting = cv2.imread(str(root / "Tools" / "backdrop" / "shrine-ground.png")).astype(np.float32)
MIST = np.array([173, 88, 104], np.float32)  # Blue, green, red: the same as in cut-backdrop.py.
# The middle of the painted road, and the height where its edges would meet.
MIDDLE, MEET = 470, 246


def area(top, bottom, *outlines):
    """A mask of the left part of the painting between two heights, from outlines in pixels of the painting."""
    mask = np.zeros((bottom - top, 300), np.uint8)
    for outline in outlines:
        cv2.fillPoly(mask, [np.array(outline, np.int32) - [0, top]], 255)
    return cv2.GaussianBlur(mask, (0, 0), 0.7).astype(np.float32) / 255


def carry_on(colors, alpha, left, right, step, last):
    """Repeats a piece to the left, one post after the other, behind what is already there. Only the first copy has the post at `last`."""
    wide = right - left
    out, share = np.zeros((colors.shape[0], wide, 3), np.float32), np.zeros((colors.shape[0], wide), np.float32)
    for shift in range(0, -left + step, step):
        for x in range(last if shift else right):
            to = x - shift - left
            if 0 <= to < wide:
                add = alpha[:, x] * (1 - share[:, to])
                out[:, to] += colors[:, x] * add[:, None]
                share[:, to] += add
    return out / np.maximum(share, 1e-3)[:, :, None], share


def write(name, colors, alpha, mist, end):
    """`mist` is how much of the color is mist, `end` how many pixels the outer end takes to dissolve."""
    gray = colors.mean(axis=2, keepdims=True)
    colors = (gray + (colors - gray) * 0.8) * (1 - mist) + MIST * mist
    ramp = np.clip(np.arange(alpha.shape[1]) / end, 0, 1)
    alpha = alpha * ramp * ramp * (3 - 2 * ramp)
    picture = np.dstack([colors, alpha * 255]).clip(0, 255).astype(np.uint8)
    folder = assets / f"{name}.imageset"
    folder.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(folder / f"{name}.png"), picture, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    contents = {"images": [{"filename": f"{name}.png", "idiom": "universal", "scale": "3x"}], "info": {"author": "xcode", "version": 1}}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")
    cv2.imwrite(str(web / f"{name}.webp"), picture, [cv2.IMWRITE_WEBP_QUALITY, 82])
    print(name, picture.shape)


# 1. The far railing. Between its beams the mist of the painting is left out: only wood is more red than blue.
top, bottom = 652, 716
colors = painting[top:bottom, :300]
wood = ((colors[:, :, 2] > colors[:, :, 0] + 6) * 255).astype(np.uint8)
wood = cv2.GaussianBlur(cv2.morphologyEx(wood, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)), (0, 0), 0.7).astype(np.float32) / 255
frame = area(top, bottom, [(0, 679), (243, 679), (243, 672), (267, 672), (267, 716), (243, 716), (243, 712), (128, 712), (128, 713), (108, 713), (108, 711), (0, 711)])
caps = area(top, bottom, [(116, 657), (124, 663), (125, 679), (108, 679), (109, 663)], [(252, 653), (261, 660), (262, 679), (244, 679), (245, 660)])
alpha = np.maximum(np.minimum(wood, frame), caps)
write("side-bridge-back", *carry_on(colors, alpha, -186, 267, 136, 250), mist=0.44, end=130)

# 2. The deck. Its planks run to the vanishing point, so each row is laid out as seen from above, carried on, and narrowed again.
wide, high = 640, 96
columns = np.arange(wide, dtype=np.float32)[None, :]
rows = np.arange(high, dtype=np.float32)[:, None] / (high - 1)
# Only the rows between both railings are free.
heights = 720 + rows * (757 - 720)
# As the painting does, the far edge is 0.8 times as long as the near one. The picture starts 120 units beside the middle of the lane.
place = (120 + (wide - 1 - columns) * 480 / wide) * 0.9 / (0.8 + 0.2 * rows) * 1.35
low, long = 270, 226
turn = np.abs((place - low + long) % (2 * long) - long) + low
colors = cv2.remap(painting, (MIDDLE - turn * (heights - MEET) / 584).astype(np.float32), np.repeat(heights, wide, axis=1).astype(np.float32), cv2.INTER_LINEAR)
write("side-bridge-deck", colors, np.ones((high, wide), np.float32), mist=0.5, end=170)

# 3. The near railing, the beam below it, and the posts, which stand in the mist.
top, bottom = 757, 1020
colors = painting[top:bottom, :300]
rail = area(top, bottom, [(0, 791), (45, 791), (47, 770), (55, 765), (64, 770), (67, 791), (203, 791), (203, 770), (212, 759), (222, 770), (228, 787), (231, 832), (204, 832), (198, 858), (0, 858)])
posts = area(top, bottom, [(10, 844), (46, 844), (52, 873), (56, 873), (84, 1020), (47, 1020), (22, 873), (12, 873)],  [(83, 858), (108, 858), (72, 917), (78, 917), (77, 937), (64, 937), (62, 912)], [(138, 858), (165, 858), (189, 876), (185, 892)], [(100, 858), (116, 858), (130, 985), (96, 985), (88, 890)])
fade = 1 - np.clip((np.arange(top, bottom, dtype=np.float32)[:, None] - 862) / 140, 0, 1)
alpha = np.maximum(rail, posts * fade ** 1.3)
write("side-bridge-front", *carry_on(colors, alpha, -286, 232, 157, 208), mist=0.38, end=150)
