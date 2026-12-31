#!/usr/bin/env python3
"""Turns raw renders from tools/bake_sprites.gd into pixel-art sheets.

Every sheet is 6 frames wide (4 idle, fire, recover) by 8 facings tall, 128 px cells.
Steps: shared limited palette, majority-vote downsample, tinted inner lines, ink outline.
"""
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RAW = os.path.join(ROOT, "build", "sprites")
OUT = os.path.join(ROOT, "assets", "sprites")
INK = np.array([23, 18, 31])
CAST = ["hero0", "hero1", "hero2", "moth", "tick", "auntie", "raider", "rider"]


def load(name):
    return np.array(Image.open(os.path.join(RAW, name)).convert("RGBA"))


def palette_of(images, n):
    px = np.concatenate([i[i[..., 3] > 200][:, :3][::7] for i in images])
    side = int(len(px) ** 0.5)
    strip = Image.fromarray(px[: side * side].reshape(side, side, 3).astype("uint8"))
    return strip.quantize(n, method=Image.Quantize.MEDIANCUT, kmeans=2)


def vote(idx, alpha, k):
    """Most common palette index in every k x k block."""
    h, w = idx.shape[0] // k, idx.shape[1] // k
    b = idx.reshape(h, k, w, k).swapaxes(1, 2).reshape(h, w, k * k)
    a = alpha.reshape(h, k, w, k).swapaxes(1, 2).reshape(h, w, k * k)
    solid = a.mean(-1) > 0.45
    top = int(idx.max()) + 1
    votes = np.zeros((h, w, top), np.int32)
    for j in range(k * k):
        np.add.at(votes, (np.arange(h)[:, None], np.arange(w)[None], b[..., j]), a[..., j].astype(np.int32))
    return votes.argmax(-1), solid


def pixelate(rgb, ids, pal, k):
    alpha = rgb[..., 3] > 128
    q = Image.fromarray(rgb[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE)
    colors = np.array(pal.getpalette()[: 3 * 256], dtype=float)
    colors = np.resize(colors, (256, 3))
    index, solid = vote(np.array(q).astype(int), alpha, k)
    out = colors[index]
    # inner lines: darken where two sizeable parts meet
    flat = ids[..., 0].astype(int) * 65536 + ids[..., 1].astype(int) * 256 + ids[..., 2]
    _, inv = np.unique(flat, return_inverse=True)
    part, _ = vote(inv.reshape(flat.shape), alpha, k)
    area = np.bincount(part[solid].ravel(), minlength=part.max() + 1)
    big = area[part] > 26
    edge = np.zeros(solid.shape, bool)
    for ax in (0, 1):
        n = np.roll(part, 1, ax)
        edge |= (n != part) & big & (area[n] > 26) & solid & np.roll(solid, 1, ax)
    out[edge] = out[edge] * 0.45 + INK * 0.2
    # silhouette outline, one pixel, outside the shape
    grow = np.zeros_like(solid)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        grow |= np.roll(solid, (dy, dx), (0, 1))
    line = grow & ~solid
    line[[0, -1], :] = False
    line[:, [0, -1]] = False
    res = np.zeros(solid.shape + (4,), "uint8")
    res[..., :3] = np.clip(out, 0, 255)
    res[..., 3] = solid * 255
    res[line] = [*INK, 255]
    return res


def pack(name):
    raw = [(load(f"{name}_{f}_rgb.png"), load(f"{name}_{f}_id.png")) for f in range(6)]
    pal = palette_of([raw[0][0], raw[4][0]], 48)
    sheet = np.zeros((8 * 128, 6 * 128, 4), "uint8")
    for f, (rgb, ids) in enumerate(raw):
        for d in range(8):
            y, x = d // 4 * 512, d % 4 * 512
            cut = np.s_[y:y + 512, x:x + 512]
            sheet[d * 128:(d + 1) * 128, f * 128:(f + 1) * 128] = pixelate(rgb[cut], ids[cut], pal, 4)
    Image.fromarray(sheet).save(os.path.join(OUT, name + ".png"), optimize=True)
    if name != "rider":
        rgb, ids = load(f"{name}_bust_rgb.png"), load(f"{name}_bust_id.png")
        bust = pixelate(rgb, ids, palette_of([rgb], 64), 4)
        Image.fromarray(bust).save(os.path.join(OUT, name + "_bust.png"), optimize=True)
    print("packed", name)


def main():
    os.makedirs(OUT, exist_ok=True)
    with Pool() as pool:
        pool.map(pack, sys.argv[1:] or CAST, chunksize=1)


if __name__ == "__main__":
    main()
