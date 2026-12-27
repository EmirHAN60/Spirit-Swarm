"""What the scripts share that cut sprites out of EmirHAN's sheets: small steps on pictures, and saving them for both versions."""
import json
from pathlib import Path

import cv2
import numpy as np

root = Path(__file__).resolve().parent.parent
atlas = root / "Resources" / "Assets.xcassets" / "Game.spriteatlas"
web = root / "Web" / "src" / "sprites"
SCALE = 3


def trim(picture):
    """Colors are weighed with their share from here on, so nothing bleeds in from outside."""
    rows, columns = np.where(picture[:, :, 3] > 8)
    return picture[rows.min() : rows.max() + 1, columns.min() : columns.max() + 1]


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
    if white:
        # The shape that lights up for a moment when something is hit.
        write("white-" + name, np.dstack([share, share, share, share]))
