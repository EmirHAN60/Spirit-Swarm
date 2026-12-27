"""Cuts EmirHAN's two sheets in Tools/effects into the pictures of the game: the attacks of the four forms, and the seal with its shrine gate.

Needs numpy and opencv-python-headless. Nothing is drawn here: every pixel comes from the sheets. Both were painted on black.
What glows gets as much opacity as it is bright, so it leaves no dark edge, whether it covers what is behind it or adds its light to it.
"""
import cv2
import numpy as np

from pictures import canvas, place, root, trim, write

attacks = cv2.imread(str(root / "Tools" / "effects" / "attacks.png")).astype(np.float32)
shrine = cv2.imread(str(root / "Tools" / "effects" / "seal.png")).astype(np.float32)


def light(sheet, left, top, right, bottom, dark=14, full=215):
    """Something that glows. `dark` is the last shade that counts as black, and from `full` on it is opaque."""
    part = np.maximum(sheet[top:bottom, left:right] - dark * 0.5, 0)
    bright = part.max(2)
    share = np.clip((bright - dark * 0.5) / (full - dark), 0, 1)
    # The edge of the cut must not show, should a glow reach it.
    high, wide = share.shape
    rim = np.minimum.outer(np.minimum(np.arange(high), np.arange(high)[::-1]), np.full(wide, 1e9))
    rim = np.minimum(rim, np.minimum(np.arange(wide), np.arange(wide)[::-1])[None, :])
    share = share * np.clip(rim / 8, 0, 1)
    pure = np.minimum(part * (255 / np.maximum(bright, 1))[:, :, None], part / np.maximum(share, 1e-3)[:, :, None])
    return np.dstack([pure * share[:, :, None], share * 255]).clip(0, 255)


def turned(picture, angle):
    """Turns it to the left by `angle` degrees. Nothing is cut off."""
    high, wide = picture.shape[:2]
    side = int(np.hypot(high, wide)) + 2
    move = cv2.getRotationMatrix2D((wide / 2, high / 2), angle, 1)
    move[:, 2] += [(side - wide) / 2, (side - high) / 2]
    return trim(cv2.warpAffine(picture, move, (side, side), flags=cv2.INTER_CUBIC).clip(0, 255))


def fill(name, picture, wide, high, white=False):
    """A picture that fills its frame."""
    write(name, place(canvas((wide, high)), picture, wide / 2, high, wide=wide, high=high), white)


# Fire. What flies heads to the right, so the game can turn it to where it goes.
fill("ember", turned(light(attacks, 24, 62, 226, 258), 135), 104, 68)
fill("volley", turned(light(attacks, 650, 62, 842, 250), 135), 108, 72)
fill("crescent", light(attacks, 226, 62, 428, 256), 120, 115)
fill("scorch", light(attacks, 432, 72, 648, 262), 144, 127)

# Lightning. Both bolts run from the left edge to the right.
fill("chain", trim(turned(light(attacks, 24, 338, 232, 536), -44)), 160, 74)
fill("zigzag", trim(turned(light(attacks, 640, 350, 840, 536), -44)), 160, 58)
fill("grid", light(attacks, 232, 340, 430, 540), 100, 101)
fill("web", light(attacks, 428, 346, 652, 542), 150, 131)

# Wind. The blade cuts with its outer side ahead, which is up on the screen.
fill("gust", turned(light(attacks, 22, 626, 228, 806), 141), 180, 92)
fill("swirl", light(attacks, 238, 632, 436, 806), 110, 97)
fill("vortex", light(attacks, 450, 626, 632, 818), 96, 101)
fill("dart", turned(light(attacks, 636, 638, 838, 810), -41), 120, 54)

# Gold and stone.
fill("ward", light(attacks, 14, 906, 240, 1104, dark=20), 230, 202)
fill("orbit", light(attacks, 236, 902, 436, 1086), 130, 120)
fill("crystal", light(attacks, 436, 910, 638, 1090, dark=20, full=190), 90, 80)
fill("dome", light(attacks, 634, 920, 848, 1076), 150, 109)


def solid(left, top, right, bottom):
    """Something that is not see-through. Everything black that hangs together with the outside goes away, with its soft edge."""
    part = shrine[top:bottom, left:right]
    ground = np.pad((part.max(2) <= 13).astype(np.uint8), 1, constant_values=1)
    _, labels = cv2.connectedComponents(ground, connectivity=4)
    inside = (labels != labels[0, 0])[1:-1, 1:-1].astype(np.uint8)
    count, labels, stats, _ = cv2.connectedComponentsWithStats(inside)
    for index in range(1, count):
        if stats[index, cv2.CC_STAT_AREA] < 60:
            inside[labels == index] = 0
    share = cv2.GaussianBlur(cv2.erode(inside, np.ones((3, 3), np.uint8)).astype(np.float32), (0, 0), 0.8)
    return np.dstack([part * share[:, :, None], share * 255])


# The gate of the shrine behind the seal, closed and open. The light through the open one is the bridge itself.
for name, left in [("shrine", 578), ("shrinefree", 954)]:
    gate = trim(solid(left, 36, left + 368, 368))
    write(name, place(canvas((240, 218)), gate, 120, 216, wide=238))

# The seal: posts and rope stay, the golden light between them cracks and is gone in the end.
whole = solid(30, 412, 526, 732)
part = shrine[412:732, 30:526]
# The glow above the rope and below the light would be a dark edge.
between = np.zeros(part.shape[:2], bool)
between[: 500 - 412, 98 - 30 : 460 - 30] = True
hazy = cv2.GaussianBlur(((part.max(2) < 58) & between).astype(np.float32), (0, 0), 0.6)
reach = 484 - 412 - 27 * ((np.arange(part.shape[1]) - 257) / 190.0) ** 2
hazy *= np.arange(part.shape[0])[:, None] < reach[None, :]
hazy[714 - 412 :, 98 - 30 : 460 - 30] = 1
whole *= 1 - hazy[:, :, None]
# The cracked light was painted a little wider beside it, without its left end. There the whole light goes on.
move = np.array([[1 / 1.058, 0, -419.5 / 1.058 - 30], [0, 1, -412]], np.float32)
lights = cv2.warpAffine(shrine, move, (part.shape[1], part.shape[0]), flags=cv2.INTER_CUBIC).clip(0, 255)
known = np.clip((np.arange(part.shape[1]) - (131 - 30)) / 8, 0, 1)[None, :, None]
cracks = part.copy()
cracks[478 - 412 : 711 - 412] = (lights * known + part * (1 - known))[478 - 412 : 711 - 412]
# The rope, its papers and the posts hang in front of it.
low, high = part.min(2), part.max(2)
paper = ((low > 150) & (high - low < 70)).astype(np.uint8)
paper[: 484 - 412] = 0
paper[546 - 412 :] = 0
paper = cv2.dilate(cv2.morphologyEx(paper, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)), np.ones((5, 5), np.uint8))
front = np.zeros(part.shape[:2], np.uint8)
columns = np.arange(part.shape[1])
sag = 498 - 412 - 27 * ((columns - 257) / 190.0) ** 2
front[np.arange(part.shape[0])[:, None] < sag[None, :]] = 1
front[:, : 92 - 30] = 1
front[:, 466 - 30 :] = 1
front = cv2.GaussianBlur(np.maximum(front, paper).astype(np.float32), (0, 0), 0.8)


def seal(name, cracked):
    """`cracked` says for every pixel how much of the cracked light is there."""
    colors = part * (1 - cracked[:, :, None]) + cracks * cracked[:, :, None]
    colors = part * front[:, :, None] + colors * (1 - front[:, :, None])
    # The light is see-through, more so where it is dim. What was painted black in it is a hole.
    through = np.clip(0.2 + colors.max(2) / 210, 0, 0.94)
    share = whole[:, :, 3] / 255 * (front + (1 - front) * through)
    write(name, place(canvas((330, 210)), np.dstack([colors * share[:, :, None], share * 255]), 165, 208, wide=330), white=True)


rows, columns = np.mgrid[0 : part.shape[0], 0 : part.shape[1]]
seal("seal0", np.zeros(part.shape[:2], np.float32))
# The first cracks are only around the middle of the wheel.
seal("seal1", np.clip((104 - np.hypot(rows - (600 - 412), columns - (287 - 30))) / 14, 0, 1).astype(np.float32))
seal("seal2", np.ones(part.shape[:2], np.float32))
posts = whole.copy()
posts[:, 93 - 30 : 465 - 30] = 0
posts[:, 60 - 30 : 465 - 30][62:300] *= np.where((np.arange(60 - 30, 465 - 30) < 91 - 30) | (np.arange(60 - 30, 465 - 30) > 466 - 30), 1, 0)[None, :, None]
write("sealbroken", place(canvas((330, 210)), posts, 165, 208, wide=330))
fill("shard", light(shrine, 982, 492, 1034, 536, dark=10, full=170), 32, 27)
fill("sealburst", light(shrine, 940, 420, 1330, 750, dark=10), 330, 279)
