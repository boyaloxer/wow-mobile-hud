# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Draws ring.tga, the glass edge around the minimap: light from above left and below right, dark just outside. python3 tools/make_ring.py"""
import os, numpy as np
from PIL import Image
n, q = 512, 2; Y, X = (np.mgrid[0:n*q, 0:n*q] + .5) / (n*q) * 2 - 1; r = np.hypot(X, Y); a = np.arctan2(Y, X)
soft = lambda lo, hi, w: np.clip((r - lo) / w + .5, 0, 1) * np.clip((hi - r) / w + .5, 0, 1); w = .006
lit = .30 + .65 * np.abs(np.cos(a - np.pi / 4)) ** 3 # along the way the light comes
band = soft(.925, .965, w); line = soft(.958, .968, w) * lit + soft(.922, .929, w) * lit * .55
white = np.clip(band * .16 + line, 0, 1); dark = np.clip(np.exp(-((r - .972) / .016) ** 2) * (r > .966) * .55 + np.exp(-((r - .915) / .012) ** 2) * (r < .922) * .35, 0, 1) * (1 - white)
al = white + dark; c = np.where(al > 0, white / np.maximum(al, 1e-6), 0); f = lambda z: z.reshape(n, q, n, q).mean((1, 3)); A = f(al); C = np.where(A > 0, f(c * al) / np.maximum(A, 1e-6), 0)
Image.fromarray(np.dstack([C, C, C, A * 1.0]).__mul__(255).round().clip(0, 255).astype(np.uint8), "RGBA").save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ring.tga"))
