# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Draws halo.tga: the ring around a combo point when all five are there. 26 dots wide around a drop of 18. python3 tools/make_halo.py"""
import os, numpy as np
from PIL import Image
n, q = 64, 8; Y, X = ((np.mgrid[0:n * q, 0:n * q] + .5) / (n * q) - .5) * 26; r = np.hypot(X, Y)
a = np.clip((r - 9.1) / .5, 0, 1) * np.clip((11 - r) / .5, 0, 1); a = np.maximum(a, np.exp(-np.maximum(r - 10.6, 0) / .8) * .5 * (r > 10) * np.clip((13 - r) / 1.2, 0, 1))
a = a.reshape(n, q, n, q).mean((1, 3)); Image.fromarray(np.dstack([np.full((n, n, 3), 255, np.uint8), (a * 255).round().astype(np.uint8)]), "RGBA").save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "halo.tga"))
