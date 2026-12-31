# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Draws wide.tga and hairline.tga: the round ends of the tracker's bars, 296 x 16 and 296 x 4, stretched to the sizes the game wants. python3 tools/make_wide.py"""
import os, numpy as np
from PIL import Image
for name, w, h in (("wide", 296, 16), ("hairline", 296, 4)):
    W, H, q = 512, 32, 8; Y, X = np.mgrid[0:H * q, 0:W * q] + .5; x, y, r = X / (W * q) * w, Y / (H * q) * h, h / 2
    d = np.hypot(np.maximum(np.abs(x - w / 2) - (w / 2 - r), 0), y - r) - r; a = np.clip(.5 - d * 2, 0, 1).reshape(H, q, W, q).mean((1, 3)); a[:, 0] = a[:, -1] = 0
    Image.fromarray(np.dstack([np.full((H, W, 3), 255, np.uint8), (a * 255).round().astype(np.uint8)]), "RGBA").save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", name + ".tga"))
